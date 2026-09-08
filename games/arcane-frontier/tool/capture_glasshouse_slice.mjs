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
  for (let attempt = 0; attempt < 120; attempt++) {
    await evaluate("document.querySelector('flt-semantics-placeholder')?.click()");
    const visibleText = await evaluate("[document.body.innerText,...Array.from(document.querySelectorAll('[aria-label]')).map(e=>e.getAttribute('aria-label')),...Array.from(document.querySelectorAll('flt-semantics *')).map(e=>e.textContent)].filter(Boolean).join('\\n')");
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
  async function loadState(name) {
    const scenario=states[name];
    await evaluate(`localStorage.setItem('arcane_frontier.campaign.v1',${JSON.stringify(JSON.stringify(scenario.state))})`);
    await command('Page.reload');
    await sleep(2500);
    await waitForText('Arcane Frontier');
    await tapLabel('Continue the saved expedition');
    await waitForText('BURIED GLASSHOUSE');
    await sleep(30000);
    const loaded=await evaluate("JSON.parse(localStorage.getItem('arcane_frontier.campaign.v1'))");
    if(loaded.revision!==scenario.state.revision||JSON.stringify(loaded.player)!==JSON.stringify(scenario.state.player))throw Error('Save loading changed source state');
    return scenario;
  }
  function cellPoint(scenario, cell) {
    return {x:195+(cell[0]-scenario.state.player[0])*48,
      y:362+(cell[1]-scenario.state.player[1])*48,width:0,height:0};
  }
  async function saveFrame(filename, name) {
    await sleep(350);
    await capture(filename);
    results.push({filename:filename+'.png',scenario:name,
      revision:states[name].state.revision,player:states[name].state.player,
      trace:states[name].trace,semantics:await semanticControls()});
  }
  const exploration=await loadState('exploration');
  await saveFrame('01-exploration','exploration');
  await tap(cellPoint(exploration,[exploration.state.player[0],exploration.state.player[1]-2]));
  await waitForText('Move one step');
  await saveFrame('03-movement-preview','exploration');
  const preMove=await evaluate("JSON.parse(localStorage.getItem('arcane_frontier.campaign.v1'))");
  await tapLabel('Step');
  await sleep(600);
  const postMove=await evaluate("JSON.parse(localStorage.getItem('arcane_frontier.campaign.v1'))");
  if(postMove.revision!==preMove.revision+1||postMove.player[0]!==preMove.player[0]||postMove.player[1]!==preMove.player[1]-1)throw Error('Move did not commit exactly one authoritative step');
  await capture('07-move-follow');
  // Free pan and zoom must not commit a campaign action.
  const before=await evaluate("localStorage.getItem('arcane_frontier.campaign.v1')");
  await command('Input.dispatchMouseEvent', {type:'mousePressed',x:205,y:435,button:'left',buttons:1,clickCount:1});
  for(const x of [225,245,265,285]) {
    await command('Input.dispatchMouseEvent', {type:'mouseMoved',x,y:435,button:'left',buttons:1});
    await sleep(40);
  }
  await command('Input.dispatchMouseEvent', {type:'mouseReleased',x:285,y:435,button:'left',buttons:0,clickCount:1});
  await tapLabel('Zoom in');
  await capture('08-manual-camera');
  await tapLabel('Recenter on researcher');
  const after=await evaluate("localStorage.getItem('arcane_frontier.campaign.v1')");
  if(before!==after)throw Error('Camera controls mutated campaign');
  const interaction=await loadState('interaction');
  await tap(cellPoint(interaction,interaction.target));
  await waitForText('Speak');
  await saveFrame('02-nearby-interaction','interaction');
  const spell=await loadState('spell');
  await tapLabel('Prepare Cool · Touch, 1 Focus');
  await tap(cellPoint(spell,spell.target));
  await waitForText('Water will freeze into ice.');
  await saveFrame('04-spell-preview','spell');
  const preCast=await evaluate("JSON.parse(localStorage.getItem('arcane_frontier.campaign.v1'))");
  await tapLabel('Cast · 1 Focus');
  await sleep(1000);
  const postCast=await evaluate("JSON.parse(localStorage.getItem('arcane_frontier.campaign.v1'))");
  if(postCast.revision!==preCast.revision+1||postCast.focus!==preCast.focus-1||!postCast.frozenWater.includes('water-hearth-0'))throw Error('Cast did not commit exact forecast');
  await capture('06-cast-result');
  await loadState('hostile');
  await saveFrame('05-hostile-intention','hostile');
  await writeFile(path.join(output,'browser-review.json'),JSON.stringify({
    source:'production Flutter/Flame; campaign saves reached solely through retained authoritative reducer traces and loaded through Continue',
    viewport:{width:390,height:844,deviceScaleFactor:1},results,
    cameraDidNotMutateSave:before===after,movementCommittedExactlyOneStep:true,castCommittedExactlyOnce:true,runtimeErrors
  },null,2)+'\n');
  if(runtimeErrors.length)throw Error(`${runtimeErrors.length} runtime errors`);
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
