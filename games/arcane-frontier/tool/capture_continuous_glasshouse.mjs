// Production phone captures and label-guided input proof for the first expedition.
import { spawn } from 'node:child_process';
import { mkdtemp, mkdir, readFile, writeFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import path from 'node:path';

const [baseUrl, outputDirectory] = process.argv.slice(2);
if (!baseUrl || !outputDirectory) throw new Error('Expected preview URL and output directory');
const output = path.resolve(outputDirectory);
const states = JSON.parse(await readFile(new URL('../docs/evidence/glasshouse-gameplay-slice/capture-states.json', import.meta.url),'utf8'));
const results = [];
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
      await tap(control);
      await sleep(300);
      return control;
    }
    await sleep(100);
  }
  throw new Error(`Missing control ${JSON.stringify(label)}`);
}

async function waitForText(text) {
  for (let attempt = 0; attempt < 600; attempt++) {
    await evaluate("document.querySelector('flt-semantics-placeholder')?.click()");
    const visibleText = await evaluate("[document.body.innerText,...Array.from(document.querySelectorAll('[aria-label]')).map(e=>e.getAttribute('aria-label')),...Array.from(document.querySelectorAll('flt-semantics *')).map(e=>e.textContent)].filter(Boolean).join('\\n')");
    if (visibleText.includes('The field artwork could not load')) throw Error('Production artwork failed to load');
    if (visibleText.includes(text)) return;
    await sleep(100);
  }
  throw new Error(`Missing text ${JSON.stringify(text)}`);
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
  await command('Page.navigate', {url:baseUrl});
  await waitForText('Arcane Frontier');
  const scenario = states.exploration;
  for (const [stage, label] of [['base','A-base-materials'], ['architecture','B-connected-architecture'], ['complete','C-production']]) {
    await evaluate(`localStorage.setItem('arcane_frontier.campaign.v1',${JSON.stringify(JSON.stringify(scenario.state))})`);
    const url = new URL(baseUrl);
    url.searchParams.set('glasshouse-stage', stage);
    await command('Page.navigate', {url:url.href});
    await sleep(2500);
    await waitForText('Arcane Frontier');
    await tapLabel('Continue the saved expedition');
    await waitForText(stage === 'complete' ? 'BURIED GLASSHOUSE' : 'Glasshouse environment diagnostic ready');
    await sleep(30000);
    const loaded = await evaluate("JSON.parse(localStorage.getItem('arcane_frontier.campaign.v1'))");
    if (JSON.stringify(loaded) !== JSON.stringify(scenario.state)) throw Error('Capture changed authoritative campaign state');
    await capture(label);
    results.push({filename:label+'.png',stage,revision:loaded.revision,player:loaded.player,trace:scenario.trace,semantics:await semanticControls()});
    console.log(`Captured ${label}`);
  }
  if(runtimeErrors.length) throw Error(JSON.stringify(runtimeErrors));
  await writeFile(path.join(output,'capture-report.json'), JSON.stringify({viewport:{width:390,height:844},sourceState:'exploration',results,runtimeErrors},null,2)+'\n');

} catch (error) {
  await capture('failure').catch(()=>{});
  await writeFile(path.join(output,'failure-controls.json'),JSON.stringify(await semanticControls(),null,2));
  throw error;
} finally {
  if(socket?.readyState===WebSocket.OPEN) await command('Browser.close').catch(()=>{});
  socket?.close();
  try {process.kill(-browser.pid,'SIGTERM');} catch {}
  await rm(profile,{recursive:true,force:true,maxRetries:10,retryDelay:100});
}
