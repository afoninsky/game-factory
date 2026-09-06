// Re-renders static direction evidence. No game implementation is executed.
const {chromium}=require('/tmp/gf-playwright-play-console/node_modules/playwright-core');
const fs=require('fs'),crypto=require('crypto'),path=require('path');
const root=__dirname;
(async()=>{
 const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-proxy-server','--disable-dev-shm-usage']});
 const page=await browser.newPage({viewport:{width:1500,height:1100},deviceScaleFactor:1});
 const errors=[];page.on('pageerror',e=>errors.push(e.message));page.on('response',r=>{if(r.status()>=400)errors.push(`${r.status()} ${r.url()}`)});
 const url=require('url').pathToFileURL(path.join(root,'index.html')).href;
 await page.goto(url);await page.evaluate(()=>document.fonts.ready);await page.waitForTimeout(300);
 const images=await page.locator('img').evaluateAll(imgs=>imgs.map(i=>({src:i.getAttribute('src'),loaded:i.complete&&i.naturalWidth>0})));
 if(images.some(i=>!i.loaded))throw Error('Missing images');
 const phoneCaptures=[];
 async function capturePhone(selector,name){
  const phone=page.locator(selector);await phone.scrollIntoViewIfNeeded();
  const b=await phone.boundingBox();
  // Locator screenshots round fractional layout origins outward. An explicit
  // integer clip keeps the exported phone at its exact design dimensions.
  const clip={x:Math.round(b.x),y:Math.round(b.y),width:390,height:844};
  await page.screenshot({path:path.join(root,name),clip});
  phoneCaptures.push({name,selector,clip});
 }
 for(const id of ['field-kit','living-grimoire','conservatory-instrument','family']){
  await page.locator('#'+id).screenshot({path:path.join(root,id+'.png')});
  if(id!=='family')for(const s of ['menu','play'])await capturePhone(`#${id} .phone.${s}`,`${id}-${s}.png`);
 }
 await capturePhone('#pause-family .phone','field-kit-pause.png');
 for(const s of ['device','character','journal'])await capturePhone(`#family .phone.${s}`,`field-kit-${s}.png`);
 const phoneBounds=await page.locator('.phone').evaluateAll(es=>es.map(e=>({family:e.className,width:e.clientWidth,height:e.clientHeight,overflow:e.scrollWidth>e.clientWidth})));
 await page.goto(url+'?contact');await page.evaluate(()=>document.fonts.ready);await page.waitForTimeout(200);await page.locator('.contact-sheet').screenshot({path:path.join(root,'comparison.png')});
 const sourceHashes=Object.fromEntries(['index.html','study.css','study.js','render.cjs'].map(n=>[n,crypto.createHash('sha256').update(fs.readFileSync(path.join(root,n))).digest('hex')]));
 const pngDimensions=Object.fromEntries(fs.readdirSync(root).filter(n=>n.endsWith('.png')).map(n=>{const bytes=fs.readFileSync(path.join(root,n));return [n,{width:bytes.readUInt32BE(16),height:bytes.readUInt32BE(20),sha256:crypto.createHash('sha256').update(bytes).digest('hex')}]}));
 for(const {name} of phoneCaptures)if(pngDimensions[name].width!==390||pngDimensions[name].height!==844)throw Error(`Incorrect phone PNG dimensions: ${name}`);
 fs.writeFileSync(path.join(root,'render-manifest.json'),JSON.stringify({rendered:new Date().toISOString(),kind:'Static editable interface concepts, not production runtime',renderer:await browser.version(),viewport:{width:390,height:844},deviceScaleFactor:1,textScale:1,locale:'en',fonts:['Alegreya (repository font)','Source Sans 3 (repository font)'],fixture:'Researcher 4/6 HP, 9/12 focus, standing in water (-1 HP per shared step); Force Line selected; timber crate and Flint boar visible; auto-walk stopped on hostile perception. Illustrative composition, not an executed gameplay trace.',sourceHashes,images,phoneBounds,phoneCaptures,pngDimensions,errors,limitations:['No gesture, navigation, save, accessibility semantics, engine animation or Android behavior is executed or proven.','390×844 portrait concepts only; landscape, fold/hinge, large text and 320px adaptation remain next-stage proofs.','Subdued floor compositing demonstrates interface hierarchy; no terrain asset replacement is proposed or performed.','Main menu Play and Settings inactive; Test active. No controls function in this static study.']},null,2));
 await browser.close();if(errors.length)throw Error(JSON.stringify(errors));console.log('Rendered 3 paired directions, 3 related states, and comparison sheet.');
})().catch(e=>{console.error(e);process.exit(1)});
