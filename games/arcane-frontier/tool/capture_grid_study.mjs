// Local browser evidence for the same-source Flutter asset review surface.
import { spawn } from 'node:child_process';
import { mkdtemp, mkdir, readFile, writeFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import path from 'node:path';

const [baseUrl, outputDirectory] = process.argv.slice(2);
if (!baseUrl || !outputDirectory) throw new Error('Expected preview URL and output directory');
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
  const families = ['branching', 'loop', 'spine'];
  const views = ['topology', 'sockets', 'walkability', 'collision', 'structure', 'environment', 'finalView'];
  const cases = families.flatMap((family) => views.map((view) => ({
    name: `${family}-${view}`, family, view, seed: 41, width: 720, height: 1120,
  })));
  cases.push(...families.map((family) => ({name: `${family}-phone`, family, view: 'finalView', seed: 41, width: 360, height: 800})));
  cases.push({name:'kit',family:'branching',view:'kit',seed:41,width:720,height:1120});
  cases.push({name:'landscape',family:'loop',view:'finalView',seed:42,width:960,height:540});
  const results=[];
  for (const item of cases) {
    if (results.length) {
      const target = await (await fetch(`${endpoint}/json/new?about:blank`, {method:'PUT'})).json();
      await connectPage(target);
    }
    const url=new URL(baseUrl);
    url.search=new URLSearchParams({family:item.family,view:item.view,seed:item.seed}).toString();
    url.hash='/art-study';
    await command('Emulation.setDeviceMetricsOverride',{width:item.width,height:item.height,deviceScaleFactor:1,mobile:true});
    await command('Page.navigate',{url:url.href});
    let loaded=false;
    for(let i=0;i<120;i++) {
      await sleep(250);
      await evaluate("document.querySelector('flt-semantics-placeholder')?.click()");
      loaded=await evaluate("document.body.innerText.includes('walk cells')");
      if(loaded)break;
    }
    if(!loaded)throw new Error(`Grid failed to load: ${item.name}`);
    await sleep(300);
    const semantics=await evaluate("Array.from(document.querySelectorAll('[role=button], [aria-label]')).map(e=>{const r=e.getBoundingClientRect();return {label:e.getAttribute('aria-label')||e.innerText,role:e.getAttribute('role'),x:r.x,y:r.y,width:r.width,height:r.height}})");
    const targets=semantics.filter(n=>n.label.startsWith('Inspect fixture-'));
    if(targets.length!==(item.view==='finalView'?2:0))throw new Error(`Unexpected fixtures: ${item.name}`);
    for(const target of targets) {
      if(target.width<47.9||target.height<47.9||target.x<0||target.y<0||target.x+target.width>item.width||target.y+target.height>item.height)throw new Error(`Bad phone target: ${item.name}`);
    }
    if(targets.length===2) {
      const [a,b]=targets;
      if(a.x<b.x+b.width&&b.x<a.x+a.width&&a.y<b.y+b.height&&b.y<a.y+a.height)throw new Error(`Overlapping targets: ${item.name}`);
    }
    const shot=await command('Page.captureScreenshot',{format:'png',captureBeyondViewport:false});
    await writeFile(path.join(output,`${item.name}.png`),Buffer.from(shot.data,'base64'));
    const checks={};
    if(item.view==='finalView') {
      await tap(targets[0]);
      checks.inspect=await evaluate("document.body.innerText.includes('mounted at') && document.body.innerText.includes('Route ')");
      if(!checks.inspect)throw new Error(`Fixture approach failed: ${item.name}`);
      const exit=semantics.find(n=>n.label==='Follow route to exit');
      if(!exit||exit.height<47.9)throw new Error(`Exit control missing: ${item.name}`);
      await tap(exit);
      checks.navigate=await evaluate("document.body.innerText.includes('followed') && document.body.innerText.includes('reachable cells')");
      if(!checks.navigate)throw new Error(`Navigation failed: ${item.name}`);
      if(item.width===720) {
        const dataButton=semantics.find(n=>n.label==='Inspect grid data');
        await tap(dataButton);
        await sleep(500);
        let gridText;
        for (let attempt=0; attempt<40; attempt++) {
          gridText=await evaluate(`(() => {
          const candidates = [document.body.innerText, ...Array.from(document.querySelectorAll('[aria-label], input, textarea, flt-semantics, span')).flatMap(e=>[e.getAttribute('aria-label'), e.value, e.textContent])];
          for (const text of candidates) {
            if (!text) continue;
            const start=text.indexOf('{'), end=text.lastIndexOf('}');
            if(start<0||end<start)continue;
            try { const data=JSON.parse(text.slice(start,end+1)); if(data.family)return text.slice(start,end+1); } catch {}
          }
          return null;
          })()`);
          if(gridText)break;
          await sleep(250);
        }
        if(!gridText) {
          await writeFile(path.join(output,'export-debug.html'),await evaluate('document.body.innerHTML'));
          throw new Error('Grid JSON is not exposed by semantics');
        }
        const grid=JSON.parse(gridText);
        await writeFile(path.join(output,`${item.family}-grid.json`),JSON.stringify(grid,null,2)+'\n');
        checks.exportedGrid=true;
      }
    }
    results.push({...item,url:url.href,semantics,checks});
    process.stdout.write(`${item.name}: passed\n`);
  }
  await writeFile(path.join(output,'browser-check.json'),JSON.stringify({renderer:'same-source Flutter; neutral cell kit',results,runtimeErrors:errors},null,2)+'\n');
  if(errors.length)throw new Error(`${errors.length} runtime errors`);
} finally {
  if (socket?.readyState === WebSocket.OPEN) {
    await Promise.race([command('Browser.close').catch(() => {}), sleep(1000)]);
  }
  socket?.close();
  if (browser.exitCode === null) browser.kill('SIGTERM');
  await sleep(500);
  await rm(profile, { recursive: true, force: true });
}
