const {chromium}=require(process.env.PLAYWRIGHT_MODULE||'playwright');
const fs=require('node:fs/promises');
const dest=process.env.DEST||'/tmp/lisda-caps';
(async()=>{
 await fs.mkdir(dest,{recursive:true});
 const b=await chromium.launch({executablePath:process.env.CHROMIUM||'/tmp/chromium',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
 const log=[];
 const all=process.env.ALL==='1';
 for(const [w,h] of (all?[[360,740],[390,844],[412,915]]:[[390,844]])){
  const c=await b.newContext({viewport:{width:w,height:h},isMobile:true,hasTouch:true,deviceScaleFactor:1});
  const p=await c.newPage();p.on('pageerror',e=>log.push(e.message));p.on('console',m=>{if(m.type()==='error')log.push(m.text())});
  const url=process.env.ROOT||'http://127.0.0.1:8956/';
  await p.goto(url+'?still');
  await p.waitForFunction(()=>window.minageReady===true,undefined,{timeout:85000});
  await p.screenshot({path:dest+'/'+w+'x'+h+'.png'});
  const m=await p.evaluate(()=>[innerWidth,innerHeight,document.querySelector('canvas').getBoundingClientRect().width,document.querySelector('canvas').getBoundingClientRect().height,document.documentElement.scrollWidth,document.documentElement.scrollHeight]);
  console.log(w,h,JSON.stringify(m));
  if(!m.every((x,i)=>x===(i%2===0?w:h)))throw Error('format');
  await c.close();
 }
 if(all){
  const c=await b.newContext({viewport:{width:390,height:844},isMobile:true,deviceScaleFactor:1,recordVideo:{dir:dest,size:{width:390,height:844}}});
  const p=await c.newPage();p.on('pageerror',e=>log.push(e.message));p.on('console',m=>{if(m.type()==='error')log.push(m.text())});
  await p.goto((process.env.ROOT||'http://127.0.0.1:8956/')+'?motion');
  await p.waitForFunction(()=>window.minageReady===true,undefined,{timeout:85000});
  await p.waitForTimeout(10000);
  const v=p.video();
  await c.close();await v.saveAs(dest+'/moteur.webm');await v.delete();
 }
 await b.close();console.log(JSON.stringify({console_errors:log}));if(log.length)process.exit(1);
})().catch(err=>{console.error(err);process.exit(1)});
