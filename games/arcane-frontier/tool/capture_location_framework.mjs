// Same-source browser proof for every authored Conservatory topology.
import { spawn } from 'node:child_process';
import { mkdtemp, mkdir, readFile, writeFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import path from 'node:path';

const [baseUrl, outputDirectory] = process.argv.slice(2);
if (!baseUrl || !outputDirectory) {
  throw new Error('Expected preview URL and output directory');
}
const output = path.resolve(outputDirectory);
await mkdir(output, { recursive: true });
const profile = await mkdtemp(path.join(tmpdir(), 'arcane-location-browser-'));
const browser = spawn('chromium', [
  '--headless=new', '--no-sandbox', '--disable-gpu', '--disable-dev-shm-usage',
  '--no-first-run', '--no-default-browser-check', '--remote-debugging-port=0',
  `--user-data-dir=${profile}`, 'about:blank',
], { stdio: 'ignore', detached: true });
const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
let socket;
let endpoint;
let pageId;
let sequence = 0;
const pending = new Map();
const runtimeErrors = [];

async function command(method, params = {}) {
  const id = ++sequence;
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => {
      pending.delete(id);
      reject(new Error(`Timeout: ${method}`));
    }, 20000);
    pending.set(id, { resolve, reject, timer });
    socket.send(JSON.stringify({ id, method, params }));
  });
}

async function evaluate(expression) {
  const result = await command('Runtime.evaluate', {
    expression, returnByValue: true, awaitPromise: true,
  });
  if (result.exceptionDetails) throw new Error(JSON.stringify(result.exceptionDetails));
  return result.result.value;
}

async function semantics() {
  return evaluate("Array.from(document.querySelectorAll('[role=button], [aria-label]')).map(e=>{const r=e.getBoundingClientRect();return {label:e.getAttribute('aria-label')||e.innerText,role:e.getAttribute('role'),x:r.x,y:r.y,width:r.width,height:r.height}})");
}

async function tap(target) {
  const point = {
    x: target.x + target.width / 2,
    y: target.y + target.height / 2,
    button: 'left', clickCount: 1,
  };
  await command('Input.dispatchMouseEvent', { type: 'mousePressed', ...point });
  await command('Input.dispatchMouseEvent', { type: 'mouseReleased', ...point });
  await sleep(250);
}

async function tapLabel(label) {
  for (let attempt = 0; attempt < 30; attempt++) {
    const target = (await semantics()).find((node) => node.label === label);
    if (target && target.width >= 47.9 && target.height >= 47.9) {
      await tap(target);
      return target;
    }
    await sleep(100);
  }
  throw new Error(`Missing or undersized control: ${label}`);
}

async function requireText(text, item) {
  const body = await evaluate('document.body.innerText');
  if (!body.includes(text)) {
    throw new Error(`Expected ${JSON.stringify(text)} in ${item.name}: ${body}`);
  }
}

function fixtureTargets(nodes, item, expected = 2) {
  const targets = nodes.filter((node) => node.label.startsWith('Inspect fixture-'));
  const expectedCount = item.view === 'finalView' ? expected : 0;
  if (expectedCount !== null && targets.length !== expectedCount) {
    throw new Error(`Unexpected fixture target count: ${item.name}`);
  }
  if (expectedCount === null) return targets;
  for (const target of targets) {
    if (target.width < 47.9 || target.width > 48.1 ||
        target.height < 47.9 || target.height > 48.1 ||
        target.x < 0 || target.y < 0 ||
        target.x + target.width > item.width ||
        target.y + target.height > item.height) {
      throw new Error(`Invalid fixture target: ${item.name}: ${JSON.stringify(target)}`);
    }
  }
  if (targets.length === 2) {
    const [a, b] = targets;
    if (a.x < b.x + b.width && b.x < a.x + a.width &&
        a.y < b.y + b.height && b.y < a.y + a.height) {
      throw new Error(`Overlapping fixture targets: ${item.name}`);
    }
  }
  return targets;
}

async function waitForFixtureTargets(item, expected = 2) {
  let nodes;
  for (let attempt = 0; attempt < 30; attempt++) {
    nodes = await semantics();
    const targets = nodes.filter((node) => node.label.startsWith('Inspect fixture-'));
    if (targets.length === (item.view === 'finalView' ? expected : 0)) {
      return fixtureTargets(nodes, item, expected);
    }
    await sleep(100);
  }
  throw new Error(
    `Fixture targets did not settle: ${item.name}: ${JSON.stringify(nodes)}`,
  );
}

async function exportRecord(family, item) {
  await tapLabel('Inspect generation record');
  let encoded;
  for (let attempt = 0; attempt < 40; attempt++) {
    encoded = await evaluate("Array.from(document.querySelectorAll('[aria-label], span')).flatMap(e=>[e.getAttribute('aria-label'),e.textContent]).find(s=>s?.startsWith('{\"grid\":'))");
    if (encoded) break;
    await sleep(100);
  }
  if (!encoded) throw new Error(`Generation record unavailable: ${item.name}`);
  const record = JSON.parse(encoded);
  const familyDirectory = path.join(output, family);
  await mkdir(familyDirectory, { recursive: true });
  await writeFile(
    path.join(familyDirectory, 'generation-record.json'),
    `${JSON.stringify(record, null, 2)}\n`,
  );
  await tapLabel('Close');
  return record;
}

async function gridGeometry(family, record, item) {
  const nodes = await semantics();
  const targets = fixtureTargets(nodes, item, record.grid.fixtures.length);
  const map = nodes.find(
    (node) => node.label === `conservatory ${family} finalView grid`,
  );
  if (!map || targets.length < 2) throw new Error(`Missing map geometry: ${item.name}`);
  const points = targets.map((target) => {
    const fixture = record.grid.fixtures.find(
      (candidate) => `Inspect ${candidate.id}` === target.label,
    );
    if (!fixture) throw new Error(`Unknown fixture target: ${target.label}`);
    return {
      screenX: target.x + target.width / 2,
      screenY: target.y + target.height / 2,
      gridX: fixture.cell[0] + .5,
      gridY: fixture.cell[1] + .5,
    };
  });
  const [a, b] = points;
  const candidates = [];
  if (a.gridX !== b.gridX) candidates.push((a.screenX - b.screenX) / (a.gridX - b.gridX));
  if (a.gridY !== b.gridY) candidates.push((a.screenY - b.screenY) / (a.gridY - b.gridY));
  if (!candidates.length || candidates.some((value) => value <= 0)) {
    throw new Error(`Cannot derive positive grid scale: ${item.name}`);
  }
  const unit = candidates.reduce((sum, value) => sum + value, 0) / candidates.length;
  if (candidates.some((value) => Math.abs(value - unit) > .1)) {
    throw new Error(`Nonuniform grid scale: ${item.name}: ${candidates}`);
  }
  return {
    originX: a.screenX - a.gridX * unit,
    originY: a.screenY - a.gridY * unit,
    unit,
    map,
    targets,
  };
}

async function tapCell(family, record, item, cell) {
  const geometry = await gridGeometry(family, record, item);
  const point = {
    x: geometry.originX + (cell[0] + .5) * geometry.unit,
    y: geometry.originY + (cell[1] + .5) * geometry.unit,
    width: 0,
    height: 0,
  };
  const contains = (rect) => point.x > rect.x && point.x < rect.x + rect.width &&
    point.y > rect.y && point.y < rect.y + rect.height;
  if (!contains(geometry.map) || geometry.targets.some(contains)) {
    throw new Error(`Cell ${cell} is clipped or intercepted: ${item.name}`);
  }
  await tap(point);
  return { cell, point: [point.x, point.y], unit: geometry.unit };
}

async function checkInput(family, record, item) {
  const first = record.grid.fixtures[0];
  const walkCell = first.approach;
  const blockedCell = record.grid.obstacles[0].cells[0];
  const walk = await tapCell(family, record, item, walkCell);
  await requireText(`Position ${walkCell.join(',')} · followed`, item);
  const blocked = await tapCell(family, record, item, blockedCell);
  await requireText(
    `Blocked cell ${blockedCell.join(',')}. Position ${walkCell.join(',')} is unchanged.`,
    item,
  );
  return { walk, blocked, passed: true };
}

try {
  let targets;
  for (let attempt = 0; attempt < 40; attempt++) {
    try {
      const port = (await readFile(path.join(profile, 'DevToolsActivePort'), 'utf8')).split('\n')[0];
      endpoint = `http://127.0.0.1:${port}`;
      targets = await (await fetch(`${endpoint}/json/list`)).json();
      break;
    } catch {
      await sleep(250);
    }
  }
  if (!targets) throw new Error('Chromium did not start');

  async function connectPage(target) {
    const previousPage = pageId;
    socket?.close();
    pageId = target.id;
    socket = new WebSocket(target.webSocketDebuggerUrl);
    await new Promise((resolve, reject) => {
      socket.onopen = resolve;
      socket.onerror = reject;
    });
    socket.onmessage = ({ data }) => {
      const message = JSON.parse(data);
      if (message.id) {
        const request = pending.get(message.id);
        if (!request) return;
        clearTimeout(request.timer);
        pending.delete(message.id);
        if (message.error) request.reject(new Error(JSON.stringify(message.error)));
        else request.resolve(message.result);
      } else if (message.method === 'Runtime.exceptionThrown') {
        runtimeErrors.push(message.params.exceptionDetails);
      } else if (message.method === 'Runtime.consoleAPICalled') {
        const text = message.params.args.map((arg) => arg.value ?? arg.description ?? '').join(' ');
        if (message.params.type === 'error' || /EXCEPTION CAUGHT|overflowed by/.test(text)) {
          runtimeErrors.push({ console: text });
        }
      }
    };
    if (previousPage) await fetch(`${endpoint}/json/close/${previousPage}`);
    await command('Page.enable');
    await command('Runtime.enable');
  }

  await connectPage(targets.find((target) => target.type === 'page'));
  const cases = [];
  for (const family of ['branching', 'loop', 'spine']) {
    for (const view of ['structure', 'environment', 'finalView']) {
      cases.push({ family, name: `${family}-${view}`, view, width: 720, height: 1120 });
    }
    cases.push({ family, name: `${family}-phone`, view: 'finalView', width: 360, height: 800 });
    cases.push({ family, name: `${family}-phone-detail`, view: 'finalView', detail: true, width: 360, height: 800 });
  }

  const results = [];
  for (const item of cases) {
    if (results.length) {
      const target = await (await fetch(`${endpoint}/json/new?about:blank`, { method: 'PUT' })).json();
      await connectPage(target);
    }
    const url = new URL(baseUrl);
    url.search = new URLSearchParams({
      family: item.family,
      seed: '41',
      view: item.view,
      ...(item.detail ? { detail: '1' } : {}),
    }).toString();
    url.hash = '/conservatory-study';
    await command('Emulation.setDeviceMetricsOverride', {
      width: item.width, height: item.height, deviceScaleFactor: 1, mobile: true,
    });
    await command('Page.navigate', { url: url.href });
    let loaded = false;
    for (let attempt = 0; attempt < 120; attempt++) {
      await sleep(250);
      await evaluate("document.querySelector('flt-semantics-placeholder')?.click()");
      loaded = await evaluate("['Stonework, joined','Connected roots, irrigation','Explore the open floor'].some(text=>document.body.innerText.includes(text))");
      if (loaded) break;
    }
    if (!loaded) throw new Error(`Location failed to load: ${item.name}`);
    await sleep(300);
    const nodes = await semantics();
    fixtureTargets(nodes, item, item.detail ? null : 2);
    for (const label of ['Branch', 'Loop', 'Spine']) {
      const control = nodes.find((node) => node.label === label);
      if (!control || control.height < 47.9) {
        throw new Error(`Missing family control ${label}: ${item.name}`);
      }
    }
    const familyDirectory = path.join(output, item.family);
    await mkdir(familyDirectory, { recursive: true });
    const screenshot = await command('Page.captureScreenshot', {
      format: 'png', captureBeyondViewport: false,
    });
    const fileName = item.name.replace(`${item.family}-`, '');
    await writeFile(
      path.join(familyDirectory, `${fileName}.png`),
      Buffer.from(screenshot.data, 'base64'),
    );

    const checks = {};
    if (item.view === 'finalView') {
      const record = await exportRecord(item.family, item);
      checks.family = record.grid.family;
      checks.seed = record.grid.seed;
      checks.fixtureTargets = item.detail
        ? fixtureTargets(await semantics(), item, null)
        : await waitForFixtureTargets(item, record.grid.fixtures.length);
      if (!item.detail) {
        // Exercise coordinate-derived floor and obstacle taps in the uncropped
        // overview. Phone proofs still exercise both fixtures and route
        // navigation through their guaranteed-visible semantic controls.
        if (item.width >= 720) {
          checks.floorInput = await checkInput(item.family, record, item);
        }
        checks.inspect = [];
        for (const fixture of record.grid.fixtures) {
          await tapLabel(`Inspect ${fixture.id}`);
          await requireText(
            `${fixture.id}: reachable approach ${fixture.approach.join(',')}; mounted at ${fixture.mount.join(',')}. Route `,
            item,
          );
          checks.inspect.push({ id: fixture.id, approach: fixture.approach, passed: true });
        }
        await tapLabel('Follow route to exit');
        await requireText(`Position ${record.grid.exit.join(',')} · followed`, item);
        checks.navigate = { exit: record.grid.exit, passed: true };
      }
    }
    results.push({ ...item, url: url.href, checks });
    process.stdout.write(`${item.name}: passed\n`);
  }

  await writeFile(
    path.join(output, 'browser-check.json'),
    `${JSON.stringify({
      renderer: 'same-source Flutter; shared Buried Conservatory cell atlas and planner',
      families: ['branching', 'loop', 'spine'],
      results,
      runtimeErrors,
    }, null, 2)}\n`,
  );
  if (runtimeErrors.length) throw new Error(`${runtimeErrors.length} runtime errors`);
} finally {
  if (socket?.readyState === WebSocket.OPEN) {
    await Promise.race([command('Browser.close').catch(() => {}), sleep(1000)]);
  }
  socket?.close();
  if (browser.exitCode === null) browser.kill('SIGTERM');
  await sleep(500);
  await rm(profile, { recursive: true, force: true });
}
