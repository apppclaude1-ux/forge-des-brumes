const assert=require("node:assert/strict");const fs=require("node:fs/promises");
const { chromium }=require(process.env.PLAYWRIGHT_MODULE||"playwright");
const base=process.env.GARDE_URL||"http://127.0.0.1:8892/garde/";
(async()=>{const b=await chromium.launch({executablePath:process.env.CHROMIUM||undefined,
  args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const results=[];
try{for(const [w,h] of [[360,740],[390,844],[412,915]]){
  const c=await b.newContext({viewport:{width:w,height:h},isMobile:true,hasTouch:true,deviceScaleFactor:1});
  const p=await c.newPage(),error=[],warnings=[];
  p.on("pageerror",e=>error.push(String(e)));
  p.on("console",m=>{if(m.type()==="error")error.push(m.text()); if(m.type()==="warning")warnings.push(m.text());});
  p.on("response",r=>{if(r.status()>=400 && !r.url().includes('favicon'))error.push(r.status()+" "+r.url())});
  await p.goto(base+'?audit=1');
  await p.waitForFunction(()=>window.gardeAudit?.pret,undefined,{timeout:45000});
  const bounds=await p.evaluate(()=>{const q=document.querySelector('canvas').getBoundingClientRect();
     return [q.width,q.height,document.documentElement.scrollWidth,document.documentElement.scrollHeight];});
  assert.deepEqual(bounds,[w,h,w,h]);
  assert.equal(await p.evaluate(()=>window.gardeAudit.mode),2);
  const factor=Math.min(w/390,h/844), yy=h-54*factor;
  await p.touchscreen.tap(Math.floor(w*.12),Math.floor(yy));
  await p.waitForFunction(()=>window.gardeAudit.mode===0);
  await p.touchscreen.tap(Math.floor(w*.37),Math.floor(yy));
  await p.waitForFunction(()=>window.gardeAudit.mode===1);
  await p.touchscreen.tap(Math.floor(w*.62),Math.floor(yy));
  await p.waitForFunction(()=>window.gardeAudit.mode===2);
  await p.touchscreen.tap(Math.floor(w*.87),Math.floor(yy));
  await p.waitForFunction(()=>window.gardeAudit.mode===3 && window.gardeAudit.camera>15);
  assert.deepEqual(error,[]);
  const row={portrait:w+'x'+h,dimensions:bounds,controle_tactile:true,vue_argile_monture_monte_echelle:true,erreurs_console:0,warnings};results.push(row);console.log(JSON.stringify(row));
  await c.close();
}}finally{await b.close()}
await fs.writeFile(process.env.GARDE_PREUVES||'/tmp/garde-web.json',JSON.stringify(results,null,2)+'\n');
})().catch(err=>{console.error(err);process.exitCode=1;});
