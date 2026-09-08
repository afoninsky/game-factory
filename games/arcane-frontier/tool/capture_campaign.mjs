// Same-source phone capture and semantic-control proof for the first expedition.
import { spawn } from 'node:child_process';
import { mkdtemp, mkdir, readFile, writeFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import path from 'node:path';

const [baseUrl, outputDirectory, requestedSite = 'glasshouse'] = process.argv.slice(2);
if (!baseUrl || !outputDirectory || !['glasshouse', 'service-court'].includes(requestedSite)) {
  throw new Error('Expected preview URL, output directory and glasshouse|service-court');
}
const output = path.resolve(outputDirectory);
await mkdir(output, { recursive: true });
const profile = await mkdtemp(path.join(tmpdir(), 'arcane-campaign-browser-'));
const browser = spawn('chromium', [
  '--headless=new', '--no-sandbox', '--disable-gpu', '--disable-dev-shm-usage',
  '--no-first-run', '--no-default-browser-check', '--remote-debugging-port=0',
  `--unsafely-treat-insecure-origin-as-secure=${new URL(baseUrl).origin}`,
  `--user-data-dir=${profile}`, 'about:blank',
], { stdio: 'ignore', detached: true });
const sleep = (milliseconds) => new Promise((resolve) => setTimeout(resolve, milliseconds));
let socket;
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

async function semanticControls() {
  return evaluate("Array.from(document.querySelectorAll('[role=button], [aria-label]')).map(e=>{const r=e.getBoundingClientRect();return {label:(e.getAttribute('aria-label')||e.innerText||'').trim(),role:e.getAttribute('role'),x:r.x,y:r.y,width:r.width,height:r.height}}).filter(e=>e.width>0&&e.height>0)");
}

async function tap(control) {
  const point = {
    x: control.x + control.width / 2,
    y: control.y + control.height / 2,
    button: 'left', clickCount: 1,
  };
  await command('Input.dispatchMouseEvent', { type: 'mousePressed', ...point });
  await command('Input.dispatchMouseEvent', { type: 'mouseReleased', ...point });
  await sleep(300);
}

async function tapLabel(label) {
  for (let attempt = 0; attempt < 60; attempt++) {
    const controls = await semanticControls();
    const control = controls.find((candidate) => candidate.label === label);
    if (control) {
      const clicked = await evaluate(`(()=>{const e=Array.from(document.querySelectorAll('[role=button], [aria-label]')).find(e=>(e.getAttribute('aria-label')||e.innerText||'').trim()===${JSON.stringify(label)});if(!e)return false;let t=e;while(t&&t.getAttribute('role')!=='button')t=t.parentElement;(t||e).click();return true})()`);
      if (!clicked) await tap(control);
      await sleep(300);
      return control;
    }
    await sleep(100);
  }
  throw new Error(`Missing control ${JSON.stringify(label)}`);
}

async function tapFirstLabel(label) {
  for (let attempt = 0; attempt < 60; attempt++) {
    const control = (await semanticControls()).find(
      (candidate) => candidate.label === label,
    );
    if (control) {
      const clicked = await evaluate(`(()=>{const e=Array.from(document.querySelectorAll('[role=button], [aria-label]')).find(e=>(e.getAttribute('aria-label')||e.innerText||'').trim()===${JSON.stringify(label)});if(!e)return false;let t=e;while(t&&t.getAttribute('role')!=='button')t=t.parentElement;(t||e).click();return true})()`);
      if (!clicked) await tap(control);
      await sleep(300);
      return control;
    }
    await sleep(100);
  }
  throw new Error(`Missing first control ${JSON.stringify(label)}`);
}

async function waitForText(text) {
  for (let attempt = 0; attempt < 120; attempt++) {
    await evaluate("document.querySelector('flt-semantics-placeholder')?.click()");
    const visibleText = await evaluate("[document.body.innerText,...Array.from(document.querySelectorAll('[aria-label]')).map(e=>e.getAttribute('aria-label')),...Array.from(document.querySelectorAll('flt-semantics *')).map(e=>e.textContent)].filter(Boolean).join('\\n')");
    if (visibleText.includes(text)) return;
    await sleep(100);
  }
  throw new Error(`Missing text ${JSON.stringify(text)}`);
}

async function waitForArtwork() {
  for (let attempt = 0; attempt < 600; attempt++) {
    const visibleText = await evaluate("[document.body.innerText,...Array.from(document.querySelectorAll('[aria-label]')).map(e=>e.getAttribute('aria-label')),...Array.from(document.querySelectorAll('flt-semantics *')).map(e=>e.textContent)].filter(Boolean).join('\\n')");
    if (visibleText.includes('The field artwork could not load')) {
      throw new Error('Production artwork failed to load');
    }
    if (!visibleText.includes('Loading field artwork')) return;
    await sleep(100);
  }
  throw new Error('Production artwork did not finish loading');
}

async function scrollLabelIntoView(label) {
  await evaluate(`(()=>{const e=Array.from(document.querySelectorAll('[role=button], [aria-label]')).find(e=>(e.getAttribute('aria-label')||e.innerText||'').trim()===${JSON.stringify(label)});if(!e)return false;let t=e;while(t&&t.getAttribute('role')!=='button')t=t.parentElement;(t||e).scrollIntoView({block:'center'});return true})()`);
  await sleep(300);
}

async function capture(name) {
  const result = await command('Page.captureScreenshot', {
    format: 'png', captureBeyondViewport: false,
  });
  await writeFile(path.join(output, `${name}.png`), Buffer.from(result.data, 'base64'));
}

try {
  let endpoint;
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
  const page = targets.find((target) => target.type === 'page');
  socket = new WebSocket(page.webSocketDebuggerUrl);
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
  await command('Page.enable');
  await command('Runtime.enable');
  await command('Emulation.setDeviceMetricsOverride', {
    width: 390, height: 844, deviceScaleFactor: 1, mobile: true,
  });
  await command('Page.navigate', { url: baseUrl });
  await waitForText('Arcane Frontier');
  await capture('01-menu-phone');
  await tapLabel('Begin a new expedition');
  await waitForText('Begin the first expedition');
  await capture('02-begin-phone');
  await tapFirstLabel('Begin');
  await waitForText('FIELD REFUGE');
  await waitForArtwork();
  await capture('03-refuge-phone');
  const destination = requestedSite === 'glasshouse'
    ? ['Glasshouse', 'Buried glasshouse', 'BURIED GLASSHOUSE']
    : ['Service court', 'Breached service court', 'BREACHED SERVICE COURT'];
  await tapFirstLabel(destination[0]);
  await waitForText(`Depart for ${destination[1]}`);
  await capture('04-departure-preview-phone');
  await tapFirstLabel('Confirm');
  await waitForText(destination[2]);
  await waitForArtwork();
  await capture('05-site-overview-phone');
  await tapFirstLabel('Wait');
  await waitForText('Wait one opportunity');
  await scrollLabelIntoView('Confirm');
  await capture('06-action-preview-phone');
  await tapFirstLabel('Confirm');
  await waitForText(destination[2]);
  await capture('07-post-turn-phone');
  const saveBeforeReload = await evaluate(
    "localStorage.getItem('arcane_frontier.campaign.v1')",
  );
  if (!saveBeforeReload) throw new Error('Campaign save was not persisted');
  await command('Page.navigate', { url: baseUrl });
  await waitForText('Arcane Frontier');
  await tapLabel('Continue the saved expedition');
  await waitForText(destination[2]);
  await waitForArtwork();
  const saveAfterReload = await evaluate(
    "localStorage.getItem('arcane_frontier.campaign.v1')",
  );
  if (saveAfterReload !== saveBeforeReload) {
    throw new Error('Campaign save changed during cold browser reload');
  }
  await capture('08-continued-phone');

  const browserCapabilities = await evaluate(
    "({secureContext:isSecureContext,webLocks:Boolean(navigator.locks)})",
  );

  const controls = await semanticControls();
  const undersized = controls.filter(
    (control) => control.role === 'button' && control.x >= 0 && control.y >= 0 &&
      control.x + control.width <= 390 && control.y + control.height <= 844 &&
      (control.width < 47.9 || control.height < 47.9),
  );
  await writeFile(path.join(output, 'browser-check.json'), `${JSON.stringify({
    source: 'same Flutter campaign preview',
    viewport: { width: 390, height: 844, deviceScaleFactor: 1 },
    site: requestedSite,
    capturedStates: [
      'menu', 'begin', 'refuge', 'departure-preview', 'site-overview',
      'action-preview', 'post-turn', 'continued-after-reload',
    ],
    browserCapabilities,
    saveRoundTrip: saveAfterReload === saveBeforeReload,
    semanticControlCount: controls.length,
    undersizedSemanticControls: undersized,
    runtimeErrors,
  }, null, 2)}\n`);
  if (!browserCapabilities.secureContext || !browserCapabilities.webLocks ||
      saveAfterReload !== saveBeforeReload || runtimeErrors.length || undersized.length) {
    throw new Error(`Review failed: ${runtimeErrors.length} runtime errors, ${undersized.length} undersized controls`);
  }
} finally {
  if (socket?.readyState === WebSocket.OPEN) {
    await Promise.race([command('Browser.close').catch(() => {}), sleep(1000)]);
  }
  socket?.close();
  if (browser.exitCode === null) browser.kill('SIGTERM');
  await sleep(500);
  await rm(profile, { recursive: true, force: true });
}
