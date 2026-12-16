const assert=require('node:assert/strict');
const fs=require('node:fs/promises');
const { chromium }=require(process.env.PLAYWRIGHT_MODULE||'playwright');
(async()=>{
 const n=Number(process.env.ENNEMIS||30),root=process.env.ROOT||'http://127.0.0.1:8963/';
 const dest=process.env.DEST||'/tmp/preuves-veine-jeu';
 await fs.mkdir(dest,{recursive:true});
 const b=await chromium.launch({executablePath:process.env.CHROMIUM||'/tmp/chromium',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
 const errors=[];
 try{
  const p=await b.newPage({viewport:{width:390,height:844},isMobile:true,hasTouch:true,deviceScaleFactor:1});
  p.on('pageerror',e=>errors.push(e.message));p.on('console',m=>{if(m.type()==='error')errors.push(m.text())});
  await p.goto(root+'?audit&charge='+n);await p.waitForFunction(()=>window.veineReady&&window.lisiereAudit?.clock>0,undefined,{timeout:85000});
  if(n>0)await p.waitForFunction(()=>window.lisiereAudit?.charge_visible>0,undefined,{timeout:30000});
  const initial=await p.evaluate(()=>({spawned:window.lisiereAudit.charge,visible:window.lisiereAudit.charge_visible,userAgent:navigator.userAgent}));
  assert.equal(initial.spawned,n);
  const stats=await p.evaluate(()=>new Promise(resolve=>{
    let last, frames=0; const intervals=[],visible=[];
    function tick(t){
      if(last!==undefined&&frames++>=30){intervals.push(t-last);visible.push(window.lisiereAudit.charge_visible);}
      last=t;
      if(intervals.length<120){requestAnimationFrame(tick);return;}
      intervals.sort((a,b)=>a-b);
      resolve({frames:intervals.length,visibleMin:Math.min(...visible),visibleMax:Math.max(...visible),averageMs:intervals.reduce((a,b)=>a+b)/intervals.length,p95Ms:intervals[Math.ceil(intervals.length*.95)-1]});
    }
    requestAnimationFrame(tick);
  }));
  await p.screenshot({path:dest+'/charge-'+n+'.png'});
  const data={view:[390,844,1],gpu:'ANGLE SwiftShader (rendu logiciel)',...initial,...stats,errors};
  await fs.writeFile(dest+'/charge-'+n+'.json',JSON.stringify(data,null,2)+'\n');console.log(JSON.stringify(data,null,2));assert.deepEqual(errors,[]);
 }finally{await b.close();}
})().catch(err=>{console.error(err);process.exit(1);});
