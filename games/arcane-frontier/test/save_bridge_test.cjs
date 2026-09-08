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
  vm.runInNewContext(source, {
    window,
    navigator,
    localStorage,
    Map,
    Promise,
    setTimeout,
  });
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

test('ordered training uses a separate versioned slot and writer lease', async () => {
  const first = browser();
  const second = browser(first.shared);
  const preserved = new Map([
    ['arcane_frontier.training.v1', '{"observations":["original annex finding"]}\n'],
    ['arcane_frontier.p0.3.v1', '{"observations":["original study finding"]}\n'],
    ['arcane_frontier.presentation.v1', '{"sound":false}'],
  ]);
  for (const [key, value] of preserved) first.shared.storage.set(key, value);
  assert.equal(await first.window.trainingBridge.acquire(), 'ready');
  assert.equal(await first.window.trainingV2Bridge.acquire(), 'ready');
  assert.equal(first.window.trainingV2Bridge.read(), null);
  first.window.trainingV2Bridge.write('ordered-annex');
  assert.equal(first.shared.storage.get('arcane_frontier.training.v2'), 'ordered-annex');
  for (const [key, value] of preserved) assert.equal(first.shared.storage.get(key), value);
  assert.equal(await second.window.trainingV2Bridge.acquire(), 'elsewhere');
  assert.throws(() => second.window.trainingV2Bridge.write('wrong'), /ownership/);
  first.window.trainingV2Bridge.release();
  await new Promise(setImmediate);
  assert.equal(await second.window.trainingV2Bridge.acquire(), 'ready');
  assert.equal(second.window.trainingV2Bridge.read(), 'ordered-annex');
  assert.equal(first.window.trainingBridge.read(), preserved.get('arcane_frontier.training.v1'));
  first.window.trainingBridge.release();
  second.window.trainingV2Bridge.release();
});

test('corrupt ordered slot is read verbatim without importing old training', async () => {
  const tab = browser();
  tab.shared.storage.set('arcane_frontier.training.v1', 'old-annex');
  tab.shared.storage.set('arcane_frontier.training.v2', '{broken');
  assert.equal(await tab.window.trainingV2Bridge.acquire(), 'ready');
  assert.equal(tab.window.trainingV2Bridge.read(), '{broken');
  assert.equal(tab.shared.storage.get('arcane_frontier.training.v1'), 'old-annex');
  assert.equal(tab.shared.storage.get('arcane_frontier.training.v2'), '{broken');
  tab.window.trainingV2Bridge.release();
});

test('campaign save has independent bytes and exclusive writer ownership', async () => {
  const first = browser();
  const second = browser(first.shared);
  first.shared.storage.set('arcane_frontier.training.v2', 'ordered-annex');
  assert.equal(await first.window.campaignBridge.acquire(), 'ready');
  assert.equal(first.window.campaignBridge.read(), null);
  first.window.campaignBridge.write('first-expedition');
  assert.equal(first.shared.storage.get('arcane_frontier.training.v2'), 'ordered-annex');
  assert.equal(await second.window.campaignBridge.acquire(), 'elsewhere');
  assert.throws(() => second.window.campaignBridge.write('duplicate'), /ownership/);
  first.window.campaignBridge.release();
  await new Promise(setImmediate);
  assert.equal(await second.window.campaignBridge.acquire(), 'ready');
  assert.equal(second.window.campaignBridge.read(), 'first-expedition');
  second.window.campaignBridge.release();
});

test('campaign ownership tolerates a transient same-tab reload race', async () => {
  const tab = browser();
  tab.shared.locks.add('arcane_frontier.campaign.writer');
  setTimeout(
    () => tab.shared.locks.delete('arcane_frontier.campaign.writer'),
    25,
  );

  assert.equal(await tab.window.campaignBridge.acquire(), 'ready');
  tab.window.campaignBridge.write('reloaded-expedition');
  assert.equal(tab.window.campaignBridge.read(), 'reloaded-expedition');
  tab.window.campaignBridge.release();
});

test('unsupported locks fail closed without altering any save', async () => {
  const tab = browser();
  delete tab.navigator.locks;
  for (const bridge of [
    tab.window.atlasBridge,
    tab.window.trainingBridge,
    tab.window.trainingV2Bridge,
    tab.window.campaignBridge,
  ]) {
    assert.equal(await bridge.acquire(), 'unsupported');
    assert.throws(() => bridge.read(), /ownership/);
    assert.throws(() => bridge.write('bad'), /ownership/);
  }
  assert.equal(tab.shared.storage.size, 0);
});
