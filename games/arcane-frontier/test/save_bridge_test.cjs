const {test} = require('node:test');
const assert = require('node:assert/strict');
const {readFileSync} = require('node:fs');
const {resolve} = require('node:path');
const vm = require('node:vm');

const source = readFileSync(resolve(__dirname, '../web/field_atlas.js'), 'utf8');

function browser(shared = {storage: new Map(), locks: new Set()}) {
  const window = {};
  const navigator = {locks: {
    async request(name, _, callback) {
      if (shared.locks.has(name)) return callback(null);
      shared.locks.add(name);
      try { return await callback({name}); }
      finally { shared.locks.delete(name); }
    },
  }};
  const localStorage = {
    getItem: key => shared.storage.get(key) ?? null,
    setItem: (key, value) => shared.storage.set(key, value),
  };
  vm.runInNewContext(source, {window, navigator, localStorage, Map, Promise});
  return {window, navigator, shared};
}

test('training storage is independent of legacy import and writer ownership', async () => {
  const first = browser();
  const second = browser(first.shared);
  first.shared.storage.set('arcane_frontier.p0.2.v1', 'older-study');
  assert.equal(await first.window.atlasBridge.acquire(), 'ready');
  first.window.atlasBridge.write('current-study');
  assert.equal(await first.window.trainingBridge.acquire(), 'ready');
  assert.equal(first.window.trainingBridge.read(), null);
  first.window.trainingBridge.write('annex');
  assert.equal(first.window.atlasBridge.read(), 'current-study');
  assert.equal(first.window.atlasBridge.legacy(), 'older-study');
  assert.equal(await second.window.trainingBridge.acquire(), 'elsewhere');
  assert.throws(() => second.window.trainingBridge.write('wrong'), /ownership/);
  first.window.trainingBridge.release();
  await new Promise(setImmediate);
  assert.equal(await second.window.trainingBridge.acquire(), 'ready');
  assert.equal(second.window.trainingBridge.read(), 'annex');
  assert.equal(await second.window.atlasBridge.acquire(), 'elsewhere');
  first.window.atlasBridge.release();
  second.window.trainingBridge.release();
});

test('unsupported locks fail closed without altering either save', async () => {
  const tab = browser();
  delete tab.navigator.locks;
  for (const bridge of [tab.window.atlasBridge, tab.window.trainingBridge]) {
    assert.equal(await bridge.acquire(), 'unsupported');
    assert.throws(() => bridge.read(), /ownership/);
    assert.throws(() => bridge.write('bad'), /ownership/);
  }
  assert.equal(tab.shared.storage.size, 0);
});
