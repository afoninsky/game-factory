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
async function readSemantics() {
  return evaluate("Array.from(document.querySelectorAll('[role=button], [aria-label]')).map(e=>{const r=e.getBoundingClientRect();return {label:e.getAttribute('aria-label')||e.innerText,role:e.getAttribute('role'),x:r.x,y:r.y,width:r.width,height:r.height}})");
}
async function tapLabel(label) {
  for (let attempt = 0; attempt < 20; attempt++) {
    const target = (await readSemantics()).find(node => node.label === label);
    if (target && target.width >= 47.9 && target.height >= 47.9) {
      await tap(target);
      return;
    }
    await sleep(100);
  }
  throw new Error(`Missing or undersized control: ${label}`);
}
function fixtureTargets(semantics, item) {
  const targets = semantics.filter(node => node.label.startsWith('Inspect fixture-'));
  if (targets.length !== (item.view === 'finalView' ? 2 : 0)) {
    throw new Error(`Unexpected fixtures: ${item.name}`);
  }
  for (const target of targets) {
    if (target.width < 47.9 || target.width > 48.1 ||
        target.height < 47.9 || target.height > 48.1 ||
        target.x < 0 || target.y < 0 ||
        target.x + target.width > item.width || target.y + target.height > item.height) {
      throw new Error(`Bad screen target: ${item.name}: ${JSON.stringify(target)}`);
    }
  }
  if (targets.length === 2) {
    const [a, b] = targets;
    if (a.x < b.x + b.width && b.x < a.x + a.width &&
        a.y < b.y + b.height && b.y < a.y + a.height) {
      throw new Error(`Overlapping targets: ${item.name}`);
    }
  }
  return targets;
}
async function gridGeometry(item) {
  const semantics = await readSemantics();
  const targets = fixtureTargets(semantics, item);
  const a = targets.find(node => node.label === 'Inspect fixture-0');
  const b = targets.find(node => node.label === 'Inspect fixture-1');
  const map = semantics.find(node => node.label === 'conservatory finalView grid');
  if (!a || !b || !map) throw new Error(`Missing grid geometry: ${item.name}`);
  // Accepted fixture cells are (6,20) and (13,23). Derive the transform from
  // rendered semantic centers rather than reproducing the camera implementation.
  const ax = a.x + a.width / 2, ay = a.y + a.height / 2;
  const unitX = (b.x + b.width / 2 - ax) / 7;
  const unitY = (b.y + b.height / 2 - ay) / 3;
  if (unitX <= 0 || Math.abs(unitX - unitY) > .1) {
    throw new Error(`Nonuniform grid scale: ${item.name}: ${unitX},${unitY}`);
  }
  return {
    originX: ax - 6.5 * unitX,
    originY: ay - 20.5 * unitY,
    unitX, unitY, zoom: unitX / (map.width / 23), map, targets,
  };
}
async function tapCell(item, x, y) {
  const geometry = await gridGeometry(item);
  const point = {
    x: geometry.originX + (x + .5) * geometry.unitX,
    y: geometry.originY + (y + .5) * geometry.unitY,
    width: 0, height: 0,
  };
  const {map, targets} = geometry;
  const contains = rect => point.x > rect.x && point.x < rect.x + rect.width &&
    point.y > rect.y && point.y < rect.y + rect.height;
  if (!contains(map) || targets.some(contains)) {
    throw new Error(`Cell ${x},${y} is clipped or intercepted: ${item.name}`);
  }
  await tap(point);
  return {cell: [x, y], point: [point.x, point.y], zoom: geometry.zoom};
}
async function requireMessage(text, item) {
  const body = await evaluate('document.body.innerText');
  if (!body.includes(text)) throw new Error(`Expected ${JSON.stringify(text)}: ${item.name}: ${body}`);
}
async function checkFloorInput(item) {
  // These cells are respectively walkable and occupied in the accepted grid.
  const walk = await tapCell(item, 10, 19);
  await requireMessage('Position 10,19 · followed', item);
  const blocked = await tapCell(item, 9, 22);
  await requireMessage('Blocked cell 9,22. Position 10,19 is unchanged.', item);
  return {walk, blocked, finalPosition: [10, 19], passed: true};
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
  const cases = [
    ...['structure','environment','finalView'].map(view=>({name:view,view,width:720,height:1120})),
    {name:'phone',view:'finalView',width:360,height:800},
    {name:'phone-detail',view:'finalView',detail:true,width:360,height:800},
    {name:'landscape',view:'finalView',width:960,height:540},
    {name:'tile-catalog',view:'atlas',width:1024,height:1440},
  ];
  const results=[];
  for (const item of cases) {
    if (results.length) {
      const target = await (await fetch(`${endpoint}/json/new?about:blank`, {method:'PUT'})).json();
      await connectPage(target);
    }
    const url=new URL(baseUrl);
    url.search=new URLSearchParams({view:item.view,...(item.detail?{detail:'1'}:{})}).toString();
    url.hash='/conservatory-study';
    await command('Emulation.setDeviceMetricsOverride',{width:item.width,height:item.height,deviceScaleFactor:1,mobile:true});
    await command('Page.navigate',{url:url.href});
    let loaded=false;
    for(let i=0;i<120;i++) {
      await sleep(250);
      await evaluate("document.querySelector('flt-semantics-placeholder')?.click()");
      loaded=await evaluate("['Stonework, joined','Connected roots, irrigation','Explore the open floor','Reusable tiles'].some(text=>document.body.innerText.includes(text))");
      if(loaded)break;
    }
    if(!loaded) {
      const shot=await command('Page.captureScreenshot',{format:'png'});
      await writeFile(path.join(output,'load-failure.png'),Buffer.from(shot.data,'base64'));
      await writeFile(path.join(output,'load-failure.html'),await evaluate('document.body.innerHTML'));
      throw new Error(`Grid failed to load: ${item.name}: ${await evaluate('document.body.innerText')}`);
    }
    await sleep(300);
    const semantics=await readSemantics();
    fixtureTargets(semantics,item);
    const shot=await command('Page.captureScreenshot',{format:'png',captureBeyondViewport:false});
    await writeFile(path.join(output,`${item.name}.png`),Buffer.from(shot.data,'base64'));
    const checks={};
    if(item.view==='finalView') {
      const initialGeometry=await gridGeometry(item);
      if(Math.abs(initialGeometry.zoom-(item.detail?2:1))>.01) {
        throw new Error(`Wrong initial zoom: ${item.name}: ${initialGeometry.zoom}`);
      }
      checks.floorInput=await checkFloorInput(item);
      if(item.width===360) {
        checks.camera=[];
        for(const [label,expectedZoom] of [['Overview',1],['Detail',2],['Overview',1]]) {
          await tapLabel(label);
          await requireMessage('Position 10,19 is unchanged.',item);
          const geometry=await gridGeometry(item);
          if(Math.abs(geometry.zoom-expectedZoom)>.01) {
            throw new Error(`Camera scale mismatch: ${item.name}: ${label}: ${geometry.zoom}`);
          }
          const floorInput=await checkFloorInput(item);
          checks.camera.push({label,zoom:geometry.zoom,targets:geometry.targets,floorInput});
        }
        if(item.detail) await tapLabel('Detail');
      }
      checks.inspect=[];
      for(const [id,approach,mount] of [
        ['fixture-0','6,19','6,21'],['fixture-1','12,23','14,23'],
      ]) {
        fixtureTargets(await readSemantics(),item);
        await tapLabel(`Inspect ${id}`);
        await requireMessage(`${id}: reachable approach ${approach}; mounted at ${mount}. Route `,item);
        checks.inspect.push({id,approach,mount,passed:true});
      }
      await tapLabel('Follow route to exit');
      await requireMessage('Position 18,25 · followed',item);
      checks.navigate={exit:[18,25],passed:true};
      if(item.width===720) {
        await tapLabel('Inspect generation record');
        let record;
        for(let attempt=0;attempt<40;attempt++) {
          record=await evaluate(`Array.from(document.querySelectorAll('[aria-label], span')).flatMap(e=>[e.getAttribute('aria-label'),e.textContent]).find(s=>s?.startsWith('{"grid":'))`);
          if(record)break;
          await sleep(250);
        }
        if(!record)throw new Error('Generation record was not exposed');
        const data=JSON.parse(record);
        await writeFile(path.join(output,'generation-record.json'),JSON.stringify(data,null,2)+'\n');
        await writeFile(path.join(output,'tile-manifest.json'),JSON.stringify(data.atlasManifest,null,2)+'\n');
        await tapLabel('Close');
        await tapLabel('Export tile atlas');
        let png;
        for(let attempt=0;attempt<80;attempt++) {
          png=await evaluate(`Array.from(document.querySelectorAll('[aria-label], span')).flatMap(e=>[e.getAttribute('aria-label'),e.textContent]).find(s=>s?.startsWith('iVBOR'))`);
          if(png)break;
          await sleep(250);
        }
        if(!png)throw new Error('RGBA atlas was not exported');
        await writeFile(path.join(output,'tile-atlas.png'),Buffer.from(png,'base64'));
        checks.exportedGrid=true;
        checks.exportedRgbaAtlas=true;
      }
    }
    results.push({...item,url:url.href,semantics,checks});
    process.stdout.write(`${item.name}: passed\n`);
  }
  await writeFile(path.join(output,'browser-check.json'),JSON.stringify({renderer:'same-source Flutter; Buried Conservatory cell atlas',results,runtimeErrors:errors},null,2)+'\n');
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
