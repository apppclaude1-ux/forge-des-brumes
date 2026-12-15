const assert=require("node:assert/strict");const fs=require("node:fs/promises");
const { chromium }=require(process.env.PLAYWRIGHT_MODULE||"playwright");
const base=process.env.AB_URL||"http://127.0.0.1:8895/atelier-ab/";
(async()=>{const b=await chromium.launch({executablePath:process.env.CHROMIUM||undefined,args:["--no-sandbox"]});
const results=[];
try{for(const [w,h] of [[360,740],[390,844],[412,915]]){
  const c=await b.newContext({viewport:{width:w,height:h},isMobile:true,hasTouch:true,deviceScaleFactor:1});
  const p=await c.newPage(),error=[];
  p.on("pageerror",e=>error.push(String(e)));p.on("console",m=>{if(m.type()==="error")error.push(m.text())});
  p.on("response",r=>{if(r.status()>=400 && !r.url().includes('favicon'))error.push(r.status()+" "+r.url())});
  await p.goto(base);
  await p.waitForFunction(()=>Number.isFinite(document.querySelector('video').duration));
  const bounds=await p.evaluate(()=>[document.documentElement.scrollWidth,document.documentElement.scrollHeight,...[...document.querySelectorAll('button')].map(b=>b.getBoundingClientRect().height)]);
  assert.deepEqual(bounds.slice(0,2),[w,h]);assert.ok(bounds.slice(2).every(e=>e>=56));
  await p.evaluate(()=>{ document.querySelector('video').currentTime=4.25; });
  await p.waitForFunction(()=>Math.abs(document.querySelector('video').currentTime-4.25)<.09);
  await p.getByRole('button',{name:'B · Sprites 2,5D'}).tap();
  await p.waitForFunction(()=>document.querySelector('video').currentSrc.endsWith('/b.webm')&&Math.abs(document.querySelector('video').currentTime-4.25)<.10);
  assert.equal(await p.getByRole('button',{name:'B · Sprites 2,5D'}).getAttribute('aria-pressed'),'true');
  await p.getByRole('button',{name:'A · Sculpture 3D'}).tap();
  await p.waitForFunction(()=>document.querySelector('video').currentSrc.endsWith('/a.webm')&&Math.abs(document.querySelector('video').currentTime-4.25)<.10);
  assert.deepEqual(error,[]);
  const row={portrait:w+'x'+h,bascule_tactile:true,temps_conserve_s:4.25,aucun_scroll:true,zones_tactiles_min_px:Math.min(...bounds.slice(2)),erreurs_console:0};results.push(row);console.log(JSON.stringify(row));
  await c.close();
}}finally{await b.close()}
await fs.writeFile(process.env.AB_PREUVES||'/tmp/ab-web.json',JSON.stringify(results,null,2)+'\n');
})().catch(err=>{console.error(err);process.exitCode=1;});
