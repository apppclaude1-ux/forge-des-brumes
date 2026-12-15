const {chromium}=require(process.env.PLAYWRIGHT_MODULE||'playwright');
const assert=require('node:assert/strict'),fs=require('node:fs/promises');
(async()=>{
 const b=await chromium.launch({executablePath:process.env.CHROMIUM||undefined,args:['--no-sandbox']});
 try{
  const p=await b.newPage({viewport:{width:390,height:844},isMobile:true,hasTouch:true,deviceScaleFactor:1});
  const errors=[];p.on('pageerror',e=>errors.push(String(e)));p.on('console',m=>{if(m.type()==='error')errors.push(m.text());});
  await p.goto((process.env.JEU_URL||'http://127.0.0.1:8782/')+'?audit=1');
  await p.waitForFunction(()=>window.roi);
  const a=await p.evaluate(()=>{roi.bench();return roi.state.enemies.length;});
  assert.equal(a,20);
  await p.waitForTimeout(1500);
  const ms=await p.evaluate(()=>new Promise(r=>{const out=[];let last;function frame(t){if(last)out.push(t-last);last=t;if(out.length>=300)r(out);else requestAnimationFrame(frame);}requestAnimationFrame(frame);}));
  ms.sort((a,b)=>a-b);
  assert.deepEqual(errors,[]);
  const o={mode:'Canvas 2D, scène instrumentée de 20 ennemis en mouvement, sans IA',portrait:[390,844],n:ms.length,moyenne:ms.reduce((a,b)=>a+b)/ms.length,p95:ms[Math.ceil(ms.length*.95)-1],min:ms[0],max:ms.at(-1),consoleErrors:errors.length};
  await fs.writeFile((process.env.PREUVES||'preuves')+'/mesure-da.json',JSON.stringify(o,null,2)+'\n');console.log(JSON.stringify(o));
 }finally{await b.close();}
})().catch(err=>{console.error(err);process.exit(1)});
