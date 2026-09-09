// Exercises only player-facing controls; storage is read for assertions, never injected.
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const { chromium } = require(process.env.PLAYWRIGHT_MODULE || '/home/codex/.local/lib/node_modules/@playwright/cli/node_modules/playwright');
const output = path.resolve(process.argv[2] || '.gf/browser');
const policyFile = path.resolve(process.argv[3] || '.gf/policy-report.json');
const url = process.argv[4] || 'http://192.168.1.110:43198/';
const keys = {'move:0,1':'ArrowDown','move:0,-1':'ArrowUp','move:1,0':'ArrowRight','move:-1,0':'ArrowLeft',guard:'Space',pulse:'q',heal:'h',interact:'e'};
const upgrades = {damage:'Grave Edge',hp:'Deep Breath',pulse:'Clear Tone',guard:'Iron Refrain',healing:'Rich Salve',pressure:'Stillness Room'};
let browser;
(async()=>{
fs.mkdirSync(output,{recursive:true});
browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});
const page=await browser.newPage({viewport:{width:412,height:892},deviceScaleFactor:1});
const errors=[];page.on('pageerror',e=>errors.push(e.message));
const results={kind:'knellburrow-browser-smoke',date:new Date().toISOString(),url,viewport:{width:412,height:892},scenarios:[],screenshots:[],errors};
const capture=async name=>{await page.screenshot({path:path.join(output,name+'.png')});results.screenshots.push(name+'.png');};
const save=()=>page.evaluate(()=>JSON.parse(localStorage.getItem('knellburrow.save.v1')));
const click=async name=>{await page.getByRole('button',{name,exact:true}).click();await page.waitForTimeout(120);};
await page.goto(url);await page.waitForTimeout(1400);
if(await page.locator('flt-semantics-placeholder').count()) await page.locator('flt-semantics-placeholder').evaluate(el=>el.click());
await capture('title');await click('Follow a chart');await page.getByRole('textbox').fill('1');await click('Begin chart');await click('Return');
assert.equal((await save()).run.seed,1);assert.equal((await save()).run.turn,0);await capture('start');
results.scenarios.push('title-chart-first-run-guide-start');
const policy=JSON.parse(fs.readFileSync(policyFile,'utf8')).skilled.find(p=>p.seed===1&&p.status==='won');assert.ok(policy,'winning seed1 policy required');
let steps=0;const capturedThreats=new Set();
for(const action of policy.actions){
 if(action.startsWith('upgrade:')) {await capture('upgrade-'+(await save()).run.depth);await page.getByRole('button',{name:new RegExp('^'+upgrades[action.split(':')[1]])}).click();}
 else {await page.keyboard.press(keys[action]);}
 await page.waitForTimeout(40);steps++;
 const current=(await save()).run;
 if(!capturedThreats.has(current.depth)&&current.floor.enemies.some(e=>e.intent)){await capture('threat-depth-'+current.depth);capturedThreats.add(current.depth);}
 if(steps===30) {await capture('combat');}
 if(steps===45){
  const before=(await save()).run;
  await click('Pause expedition');await page.keyboard.press('Space');assert.deepEqual((await save()).run,before);
  await capture('paused');await click('Resume expedition');await page.reload();await page.waitForTimeout(700);
  if(await page.locator('flt-semantics-placeholder').count()) await page.locator('flt-semantics-placeholder').evaluate(el=>el.click());
  await click('Continue · depth '+before.depth);assert.deepEqual((await save()).run,before);await capture('cold-resumed');
  results.scenarios.push('pause-rejects-input-and-cold-reload-preserves-exact-turn');
 }
}
await page.waitForTimeout(150);const victory=(await save()).run;assert.equal(victory.status,'won');assert.equal(victory.turn,policy.turns);await capture('victory');
results.scenarios.push('four-depths-three-upgrades-bellheart-victory-through-normal-controls');results.victory={seed:1,turns:victory.turn,stats:victory.stats};
await click('Retry this chart');assert.equal((await save()).run.turn,0);assert.equal((await save()).run.seed,1);
for(let i=0;i<300&&(await save()).run.status==='playing';i++){await page.keyboard.press('Space');await page.waitForTimeout(8);}
assert.equal((await save()).run.status,'lost');await capture('defeat');results.scenarios.push('permadeath-pressure-loss-and-same-chart-retry');
await click('Next expedition');assert.equal((await save()).run.status,'playing');assert.equal((await save()).run.turn,0);
await click('Pause expedition');await click('Settings');
const sound=page.getByRole('switch',{name:'Sound effects'});await sound.click();await click('Return');await click('Save and return to title');
await page.reload();await page.waitForTimeout(700);if(await page.locator('flt-semantics-placeholder').count()) await page.locator('flt-semantics-placeholder').evaluate(el=>el.click());
assert.equal((await save()).settings.sound,false);results.scenarios.push('settings-persist-across-cold-reload');
await click('Continue · depth 1');
for(const size of [{width:320,height:568},{width:800,height:360}]){
 await page.setViewportSize(size);await page.waitForTimeout(180);await capture('layout-'+size.width+'x'+size.height);
}
assert.deepEqual(errors,[]);fs.writeFileSync(path.join(output,'browser-report.json'),JSON.stringify(results,null,2)+'\n');
console.log(JSON.stringify({passed:true,scenarios:results.scenarios,victory:results.victory,screenshots:results.screenshots},null,2));await browser.close();
})().catch(async e=>{console.error(e);if(browser) await browser.close();process.exitCode=1;});
