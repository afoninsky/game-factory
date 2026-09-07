// Local browser evidence for the same-source Flutter asset review surface.
import { spawn } from 'node:child_process';
import { mkdtemp, mkdir, readFile, writeFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import path from 'node:path';

const [baseUrl, outputDirectory, family = 'outdoors'] = process.argv.slice(2);
if (!baseUrl || !outputDirectory) throw new Error('Expected preview URL and output directory');
if (!['outdoors', 'interiors'].includes(family)) throw new Error('Expected outdoors or interiors');
const output = path.resolve(outputDirectory);
await mkdir(output, { recursive: true });
const profile = await mkdtemp(path.join(tmpdir(), 'arcane-art-browser-'));
const browser = spawn('chromium', [
  '--headless=new', '--no-sandbox', '--disable-gpu', '--disable-dev-shm-usage',
  '--no-first-run', '--no-default-browser-check',
  '--remote-debugging-port=0', `--user-data-dir=${profile}`, 'about:blank',
], { stdio: 'ignore', detached: true });
const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
let socket;
let endpoint;
let pageId;
const pending = new Map();
const errors = [];
let sequence = 0;
async function command(method, params = {}) {
  const id = ++sequence;
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => { pending.delete(id); reject(new Error(`Timeout: ${method}`)); }, 20000);
    pending.set(id, { resolve, reject, timer });
    socket.send(JSON.stringify({ id, method, params }));
  });
}
async function evaluate(expression) {
  const result = await command('Runtime.evaluate', { expression, returnByValue: true, awaitPromise: true });
  if (result.exceptionDetails) throw new Error(JSON.stringify(result.exceptionDetails));
  return result.result.value;
}
async function tap(rect) {
  const params = { x: rect.x + rect.width / 2, y: rect.y + rect.height / 2, button: 'left', clickCount: 1 };
  await command('Input.dispatchMouseEvent', { type: 'mousePressed', ...params });
  await command('Input.dispatchMouseEvent', { type: 'mouseReleased', ...params });
  await sleep(250);
}
try {
  let targets;
  for (let i = 0; i < 40; i++) {
    try {
      const port = (await readFile(path.join(profile, 'DevToolsActivePort'), 'utf8')).split('\n')[0];
      endpoint = `http://127.0.0.1:${port}`;
      targets = await (await fetch(`${endpoint}/json/list`)).json();
      break;
    } catch { await sleep(250); }
  }
  if (!targets) throw new Error('Chromium did not start');
  async function connectPage(target) {
    const previousPage = pageId;
    socket?.close();
    pageId = target.id;
    socket = new WebSocket(target.webSocketDebuggerUrl);
    await new Promise((resolve, reject) => { socket.onopen = resolve; socket.onerror = reject; });
    socket.onmessage = ({ data }) => {
      const message = JSON.parse(data);
      if (message.id) {
        const request = pending.get(message.id);
        if (!request) return;
        clearTimeout(request.timer); pending.delete(message.id);
        if (message.error) request.reject(new Error(JSON.stringify(message.error)));
        else request.resolve(message.result);
      } else if (message.method === 'Runtime.exceptionThrown') errors.push(message.params.exceptionDetails);
      else if (message.method === 'Runtime.consoleAPICalled') {
        const text = message.params.args.map((arg) => arg.value ?? arg.description ?? '').join(' ');
        if (message.params.type === 'error' || /EXCEPTION CAUGHT|overflowed by/.test(text)) errors.push({ console: text });
      }
    };
    if (previousPage) await fetch(`${endpoint}/json/close/${previousPage}`);
    await command('Page.enable');
    await command('Runtime.enable');
  }
  await connectPage(targets.find((target) => target.type === 'page'));
  const cases = family === 'interiors' ? [
    { name: 'buried-conservatory-phone', biome: 'buriedConservatory', seed: 41, width: 390, height: 960 },
    { name: 'flooded-archive-phone', biome: 'floodedArchiveVault', seed: 41, width: 390, height: 960 },
    { name: 'breached-service-hall-phone', biome: 'breachedServiceHall', seed: 41, width: 390, height: 960 },
    { name: 'buried-conservatory-variant', biome: 'buriedConservatory', seed: 42, width: 390, height: 960 },
    { name: 'flooded-archive-variant', biome: 'floodedArchiveVault', seed: 42, width: 390, height: 960 },
    { name: 'breached-service-hall-variant', biome: 'breachedServiceHall', seed: 42, width: 390, height: 960 },
    { name: 'buried-conservatory-structure', biome: 'buriedConservatory', seed: 41, terrain: 1, width: 390, height: 960 },
    { name: 'flooded-archive-structure', biome: 'floodedArchiveVault', seed: 41, terrain: 1, width: 390, height: 960 },
    { name: 'breached-service-hall-structure', biome: 'breachedServiceHall', seed: 41, terrain: 1, width: 390, height: 960 },
    { name: 'buried-conservatory-environment', biome: 'buriedConservatory', seed: 41, environment: 1, width: 390, height: 960 },
    { name: 'flooded-archive-environment', biome: 'floodedArchiveVault', seed: 41, environment: 1, width: 390, height: 960 },
    { name: 'breached-service-hall-environment', biome: 'breachedServiceHall', seed: 41, environment: 1, width: 390, height: 960 },
    { name: 'buried-conservatory-grayscale', biome: 'buriedConservatory', seed: 41, gray: 1, width: 390, height: 960 },
    { name: 'flooded-archive-grayscale', biome: 'floodedArchiveVault', seed: 41, gray: 1, width: 390, height: 960 },
    { name: 'breached-service-hall-grayscale', biome: 'breachedServiceHall', seed: 41, gray: 1, width: 390, height: 960 },
    { name: 'buried-conservatory-landscape', biome: 'buriedConservatory', seed: 41, width: 960, height: 540 },
    { name: 'buried-conservatory-small-phone', biome: 'buriedConservatory', seed: 41, width: 360, height: 800 },
    { name: 'outdoor-regression', biome: 'glasshouse', seed: 41, width: 390, height: 960 },
  ] : [
    { name: 'glasshouse-phone', biome: 'glasshouse', seed: 41, width: 390, height: 960 },
    { name: 'reed-archive-phone', biome: 'reedArchive', seed: 41, width: 390, height: 960 },
    { name: 'kiln-orchard-phone', biome: 'kilnOrchard', seed: 41, width: 390, height: 960 },
    { name: 'glasshouse-variant-phone', biome: 'glasshouse', seed: 42, width: 390, height: 960 },
    { name: 'glasshouse-terrain', biome: 'glasshouse', seed: 41, terrain: 1, width: 390, height: 960 },
    { name: 'glasshouse-grayscale', biome: 'glasshouse', seed: 41, gray: 1, width: 390, height: 960 },
    { name: 'glasshouse-landscape', biome: 'glasshouse', seed: 41, width: 960, height: 540 },
    { name: 'glasshouse-small-phone', biome: 'glasshouse', seed: 41, width: 360, height: 800 },
  ];
  const results = [];
  for (const item of cases) {
    // Release the prior Flutter/CanvasKit instance between independent captures.
    if (results.length) {
      const target = await (await fetch(`${endpoint}/json/new?about:blank`, { method: 'PUT' })).json();
      await connectPage(target);
    }
    const url = new URL(baseUrl);
    url.search = new URLSearchParams({ biome: item.biome, seed: item.seed, terrain: item.terrain ?? 0, environment: item.environment ?? 0, gray: item.gray ?? 0 }).toString();
    url.hash = '/art-study';
    await command('Emulation.setDeviceMetricsOverride', { width: item.width, height: item.height, deviceScaleFactor: 1, mobile: true });
    await command('Page.navigate', { url: url.href });
    let loaded = false;
    for (let i = 0; i < 120; i++) {
      await sleep(250);
      await evaluate("document.querySelector('flt-semantics-placeholder')?.click()");
      loaded = await evaluate("document.body.innerText.includes('New layout') && !document.body.innerText.includes('could not be loaded')");
      if (loaded) break;
    }
    if (!loaded) throw new Error(`Review surface failed to load: ${item.name}`);
    await sleep(300);
    const semantics = await evaluate("Array.from(document.querySelectorAll('[role=button], [aria-label]')).map(e=>{const r=e.getBoundingClientRect();return {label:e.getAttribute('aria-label')||e.innerText,role:e.getAttribute('role'),x:r.x,y:r.y,width:r.width,height:r.height}})");
    await writeFile(path.join(output, `${item.name}-semantics.json`), JSON.stringify(semantics, null, 2) + '\n');
    const worldTargets = semantics.filter((node) => node.label.includes('Inspect '));
    const indoor = ['buriedConservatory', 'floodedArchiveVault', 'breachedServiceHall'].includes(item.biome);
    const expectedTargets = item.terrain || item.environment ? 0 : indoor ? 3 : 6;
    if (worldTargets.length !== expectedTargets) throw new Error(`Unexpected object target count: ${item.name}`);
    if (worldTargets.some((node) => node.width < 47.9 || node.height < 47.9)) throw new Error(`Undersized world target: ${item.name}`);
    for (const label of ['Back', 'About this art study']) {
      const target = semantics.find((node) => node.label === label);
      if (!target || target.width < 47.9 || target.height < 47.9) throw new Error(`Undersized ${label} control: ${item.name}`);
    }
    for (let i = 0; i < worldTargets.length; i++) {
      for (const other of worldTargets.slice(i + 1)) {
        const target = worldTargets[i];
        if (target.x < other.x + other.width && target.x + target.width > other.x && target.y < other.y + other.height && target.y + target.height > other.y) {
          throw new Error(`Overlapping object targets: ${item.name}`);
        }
      }
    }
    const screen = await command('Page.captureScreenshot', { format: 'png', captureBeyondViewport: false });
    await writeFile(path.join(output, `${item.name}.png`), Buffer.from(screen.data, 'base64'));
    const interactions = {};
    if (item === cases[0]) {
      const target = worldTargets[0];
      // Indoor cues mark the localized control center; outdoor diamonds sit below the sprite.
      await tap(indoor ? target : { x: target.x + target.width / 2, y: target.y + target.height - 17 * item.width / 900, width: 0, height: 0 });
      interactions.inspect = await evaluate("!document.body.innerText.includes('Tap a marked object in the landscape')");
      if (!interactions.inspect) throw new Error('Visible diamond tap did not update the inspector');
      interactions.diamondTap = true;
      const selected = await command('Page.captureScreenshot', { format: 'png', captureBeyondViewport: false });
      await writeFile(path.join(output, family === 'interiors' ? 'buried-conservatory-selected.png' : 'glasshouse-selected-phone.png'), Buffer.from(selected.data, 'base64'));
      const next = semantics.find((node) => node.label === 'New layout');
      if (!next || next.height < 47.9) throw new Error('New layout target is missing or too small');
      await tap(next);
      interactions.newLayout = await evaluate("document.body.innerText.includes('Layout 42')");
      if (!interactions.newLayout) throw new Error('New layout did not change the seed');
      const terrain = semantics.find((node) => node.label === (family === 'interiors' ? 'Structure only' : 'Terrain only'));
      if (!terrain || terrain.height < 47.9) throw new Error('Terrain control is smaller than 48 logical pixels');
      await tap(terrain);
      interactions.terrainToggle = await evaluate("!Array.from(document.querySelectorAll('[aria-label]')).some(e=>(e.getAttribute('aria-label')||'').includes('Inspect '))");
      if (!interactions.terrainToggle) throw new Error('Terrain view retained object hit targets');
      await tap(terrain);
      if (indoor) {
        const environment = semantics.find((node) => node.label === 'Environment only');
        if (!environment || environment.height < 47.9) throw new Error('Environment control is missing or too small');
        await tap(environment);
        interactions.environmentToggle = await evaluate("!Array.from(document.querySelectorAll('[aria-label]')).some(e=>(e.getAttribute('aria-label')||'').includes('Inspect '))");
        if (!interactions.environmentToggle) throw new Error('Environment view retained object targets');
        await tap(environment);
      }
      const gray = semantics.find((node) => node.label === 'Grayscale');
      if (!gray || gray.height < 47.9) throw new Error('Grayscale control is smaller than 48 logical pixels');
      await tap(gray);
      interactions.grayscaleToggle = await evaluate("Array.from(document.querySelectorAll('[aria-label]')).some(e=>e.getAttribute('aria-label')==='Grayscale' && e.getAttribute('aria-checked')==='true')");
      if (!interactions.grayscaleToggle) throw new Error('Grayscale control did not toggle');
      await command('Input.dispatchMouseEvent', { type: 'mouseWheel', x: 195, y: 720, deltaX: 0, deltaY: 650 });
      await sleep(400);
      const scrolled = await evaluate("Array.from(document.querySelectorAll('[role=button], [role=checkbox]')).map(e=>({label:e.getAttribute('aria-label')||e.innerText,y:e.getBoundingClientRect().y,h:e.getBoundingClientRect().height}))");
      const objectLabels = worldTargets.map((node) => node.label.replace(/^Inspect /, ''));
      interactions.scroll = objectLabels.every((label) => scrolled.some((node) => node.label === label && node.y >= 0 && node.y + node.h <= item.height));
      if (!interactions.scroll) throw new Error('Last object control is not reachable by scrolling');
      if (family === 'interiors') {
        await command('Input.dispatchMouseEvent', { type: 'mouseWheel', x: 195, y: 400, deltaX: 0, deltaY: -1500 });
        await sleep(350);
        for (const [label, landscape] of [
          ['Archive', 'Archive vault landscape'],
          ['Service hall', 'Service hall landscape'],
          ['Conservatory', 'Conservatory landscape'],
          ['Outdoors', 'Glasshouse landscape'],
          ['Interiors', 'Conservatory landscape'],
        ]) {
          const rect = await evaluate(`(() => { const e = Array.from(document.querySelectorAll('[aria-label]')).find(e=>e.getAttribute('aria-label')===${JSON.stringify(label)}); if(!e)return null; const r=e.getBoundingClientRect();return {x:r.x,y:r.y,width:r.width,height:r.height}; })()`);
          if (!rect || rect.height < 47.9 || rect.y < 0 || rect.y + rect.height > item.height) throw new Error(`Unreachable biome control: ${label}`);
          await tap(rect);
          const changed = await evaluate(`Array.from(document.querySelectorAll('[aria-label]')).some(e=>e.getAttribute('aria-label')===${JSON.stringify(landscape)})`);
          if (!changed) throw new Error(`Biome control did not show ${landscape}`);
        }
        interactions.biomeAndFamilyControls = true;
      }
    }
    results.push({ ...item, url: url.href, loaded, semantics, interactions });
    process.stdout.write(`${item.name}: captured\n`);
  }
  await writeFile(path.join(output, 'browser-check.json'), JSON.stringify({ family, renderer: 'Flutter web in Chromium; software GPU, not Android performance evidence', results, runtimeErrors: errors }, null, 2) + '\n');
  if (errors.length) throw new Error(`${errors.length} browser runtime errors`);
} finally {
  if (socket?.readyState === WebSocket.OPEN) {
    await Promise.race([command('Browser.close').catch(() => {}), sleep(1000)]);
  }
  socket?.close();
  if (browser.exitCode === null) browser.kill('SIGTERM');
  await sleep(500);
  await rm(profile, { recursive: true, force: true });
}
