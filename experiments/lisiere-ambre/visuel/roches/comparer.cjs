const { chromium }=require(process.env.PLAYWRIGHT_MODULE||'playwright');
const fs=require('node:fs/promises');
(async()=>{
 const root=process.env.ROOT||'http://127.0.0.1:8962/';
 const dest=process.env.DEST||'/tmp/veine-ab-caps';
 await fs.mkdir(dest,{recursive:true});
 const b=await chromium.launch({executablePath:process.env.CHROMIUM||'/tmp/chromium',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
 const D=process.env.ALL==='1'?[[360,740],[390,844],[412,915]]:[[390,844]];
 const checks=[],errors=[];
 for(const [w,h] of D) for(const [name,q] of [[ 'AVANT','?still&avant'],['APRES','?still']]){
  const c=await b.newContext({viewport:{width:w,height:h},isMobile:true,hasTouch:true,deviceScaleFactor:1});
  const p=await c.newPage();p.on('pageerror',e=>errors.push(e.message));p.on('console',m=>{if(m.type()==='error')errors.push(m.text())});
  await p.goto(root+q);await p.waitForFunction(()=>window.minageReady===true,undefined,{timeout:85000});
  const rect=await p.evaluate(()=>{const b=document.querySelector('canvas').getBoundingClientRect();return [Math.round(b.width),Math.round(b.height),document.documentElement.scrollWidth,document.documentElement.scrollHeight]});
  if(rect.some((v,i)=>v!==((i%2===0)?w:h)))throw Error('débordement du canevas : '+rect);
  await p.screenshot({path:dest+'/'+name+'-'+w+'x'+h+'.png'});
  checks.push({preset:name,viewport:[w,h],rect});
  console.log(name,w,h);
  await c.close();
 }
 await b.close();console.log(JSON.stringify({checks,errors},null,2));if(errors.length)process.exit(1);
})().catch(err=>{console.error(err);process.exit(1)});
