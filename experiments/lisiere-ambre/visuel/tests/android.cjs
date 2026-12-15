const assert=require('node:assert/strict');
const fs=require('node:fs/promises');
const {chromium}=require(process.env.PLAYWRIGHT_MODULE||'playwright');
const root=process.env.ROOT||'http://127.0.0.1:8963/';
const dest=process.env.DEST||'/tmp/preuves-veine-jeu';
const wait=(ms)=>new Promise(r=>setTimeout(r,ms));
(async()=>{
 await fs.mkdir(dest,{recursive:true});
 const b=await chromium.launch({executablePath:process.env.CHROMIUM||'/tmp/chromium',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
 const errors=[],rects=[];
 const open=async(w,h,q='?audit',record=false)=>{
  const c=await b.newContext({viewport:{width:w,height:h},hasTouch:true,isMobile:true,deviceScaleFactor:1,...(record?{recordVideo:{dir:dest,size:{width:w,height:h}}}:{})});
  const p=await c.newPage();
  p.on('pageerror',e=>errors.push(e.message));p.on('console',m=>{if(m.type()==='error')errors.push(m.text())});
  await p.goto(root+q);await p.waitForFunction(()=>window.veineReady===true&&window.lisiereAudit?.clock>0,undefined,{timeout:85000});
  return [c,p];
 };
 try{
  for(const [w,h] of (process.env.PASS_ONLY==='1'?[[390,844]]:[[360,740],[390,844],[412,915]])) {
   const [c,p]=await open(w,h);
   const fit=await p.evaluate(()=>{const r=document.querySelector('canvas').getBoundingClientRect();return [r.width,r.height,document.documentElement.scrollWidth,document.documentElement.scrollHeight]});
   assert.deepEqual(fit,[w,h,w,h]);rects.push([w,h]);
   await p.screenshot({path:dest+'/tactile-'+w+'x'+h+'.png'});await c.close();
  }
  const [c,p]=await open(390,844,process.env.PERSIST==='1'?'?audit&persist=1':'?audit',process.env.FILM==='1');
  const video=p.video();const cd=await c.newCDPSession(p);
  const state=()=>p.evaluate(()=>window.lisiereAudit);
  const dims=(await state()).ui||[390,844];const [uw,uh]=dims;
  const SX=390/uw,SY=844/uh,JX=63,JY=uh-67;
  const input=(type,x,y)=>cd.send('Input.dispatchTouchEvent',{type,touchPoints:type==='touchEnd'?[]:[{x:x*SX,y:y*SY,id:1}]});
  const tap=async(x,y)=>{await input('touchStart',x,y);await wait(65);await input('touchEnd');};
  const attack=()=>tap(uw-54,uh-66);
  const untilClock=async(t)=>p.waitForFunction(t=>window.lisiereAudit.clock>=t,t,{timeout:8500});
  const endTime=Date.now();
  const status=async(fn,label,max=22000)=>{
   const stop=Date.now()+max;let s;
   do{s=await state();if(fn(s))return s;await wait(180);}while(Date.now()<stop);
   throw Error(label+' '+JSON.stringify(s));
  };
  const keyboard=process.env.CLAVIER==='1';
  async function keys(dx,dy,clock){
    const keys=[];
    if(Math.abs(dx)>.10)keys.push(dx>0?'d':'a');
    if(Math.abs(dy)>.10)keys.push(dy>0?'s':'w');
    try{
      for(const k of keys)await p.keyboard.down(k);
      await untilClock(clock+.04);
    }finally{for(const k of keys)await p.keyboard.up(k);}
  }
  async function arrive(x,y,r=.48){
   if(keyboard){
    for(let i=0;i<70;i++){
     const st=await state(),dx=x-st.x,dy=y-st.y,d=Math.hypot(dx,dy);
     if(d<Math.max(.40,r)){await untilClock(st.clock+.10);return;}
     await keys(dx,dy,st.clock);
    }
    throw Error('bloqué clavier '+[x,y]+' '+JSON.stringify(await state()));
   }
   for(let settle=0;settle<3;settle++){
    await input('touchStart',JX,JY);
    try {
     for(let i=0;i<75;i++){
      const st=await state(),dx=x-st.x,dy=y-st.y,d=Math.hypot(dx,dy);
      if(d<r)break;
      const a=d<.70?24.:37.;
      await input('touchMove',JX+a*dx/d,JY+a*dy/d);
      await untilClock(st.clock+(d<.90?.040:.085));
     }
    }finally{await input('touchEnd');}
    const s=await state();await untilClock(s.clock+.13);
    const settled=await state();
    if(Math.hypot(x-settled.x,y-settled.y)<r+.16)return;
   }
   throw Error('bloqué '+[x,y]+' '+JSON.stringify(await state()));
  }
  async function face(o,s){
    const dx=o.x-s.x,dy=o.y-s.y,n=Math.max(.001,Math.hypot(dx,dy));
    if(keyboard){await keys(dx,dy,s.clock);return;}
    await input('touchStart',JX,JY);
    await input('touchMove',JX+14*dx/n,JY+14*dy/n);
    await untilClock(s.clock+.06);
    await input('touchEnd');
  }
  async function hits(fn,to,label,max=12){
   for(let i=0;i<max;i++){
    const s=await state();if(fn(s))return s;
    if(to){
      const o=to(s);
      if(o&&Math.hypot(o.x-s.x,o.y-s.y)>1.48){
       const dx=s.x-o.x,dy=s.y-o.y,n=Math.max(.001,Math.hypot(dx,dy));
       await arrive(o.x+dx/n*.88,o.y+dy/n*.88,.39);
      }
      if(o)await face(o,await state());
    }
    const time=(await state()).clock;await attack();await untilClock(time+.46);
   }
   return status(fn,label,10000);
  }
  await arrive(-.18,1.42,.43);
  await hits(s=>!s.ennemis.some(e=>!e.grand&&e.hp>0),s=>s.ennemis.find(e=>!e.grand&&e.hp>0),'Rochepince');
  await status(s=>s.ecailles>=1,'écaille');
  console.log('combat et écaille');
  await arrive(1.37,2.38,.29);
  await hits(s=>s.bois>=2,s=>({x:2.25,y:2.75}),'bois');
  await p.screenshot({path:dest+'/recolte.png'});
  await arrive(-1.11,1.26,.39);
  await arrive(-2.01,1.03,.28);
  await hits(s=>s.minerai>=2,s=>({x:-2.87,y:.05}),'minerai');
  console.log('bois et minerai');
  await arrive(-1.56,.52,.33);await arrive(1.44,.50,.33);
  await arrive(1.68,.22,.35);await attack();await status(s=>s.menu==='Forge','forge ouverture');
  await p.screenshot({path:dest+'/forge.png'});
  await tap(uw*.5,uh*.5+119);await status(s=>s.forge,'forge validation');
  await arrive(1.48,-.35,.34);
  await arrive(1.46,-1.34,.34);
  await arrive(1.72,-1.80,.32);
  await arrive(1.72,-3.02,.37);
  await arrive(.72,-4.08,.32);
  await hits(s=>s.victoire,s=>s.ennemis.find(e=>e.grand&&e.hp>0),'victoire',18);
  const final=await state();
  await p.screenshot({path:dest+'/victoire.png'});
  let persistance=null;if(process.env.PERSIST==='1'){
   await wait(1250);await p.reload();
   await p.waitForFunction(()=>window.veineReady&&window.lisiereAudit?.clock>0,undefined,{timeout:85000});
   const restored=await state();assert.equal(restored.victoire,true);assert.equal(restored.forge,true);persistance=true;
  }
  const seconds=(Date.now()-endTime)/1000;
  await c.close();
  if(video){await video.saveAs(dest+'/partie-brute.webm');await video.delete();}
  const summary={rects,input:keyboard?'clavier pour déplacement, tactile CDP pour frappe et forge':'événements tactiles CDP Chromium',seconds,final,persistance,errors};
  await fs.writeFile(dest+'/resultat-web.json',JSON.stringify(summary,null,2)+'\n');
  console.log(JSON.stringify(summary,null,2));assert.deepEqual(errors,[]);
 }finally{await b.close();}
})().catch(err=>{console.error(err);process.exit(1)});
