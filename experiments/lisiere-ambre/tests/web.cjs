const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const { chromium } = require(process.env.PLAYWRIGHT_MODULE || 'playwright');
const path = require('node:path');
const f = process.env.PREUVES || path.resolve(__dirname, '../preuves');
const url = process.env.LISIERE_URL || 'http://127.0.0.1:8952/';
const rt = process.env.CHROMIUM || '/tmp/chromium';
const wait = (ms) => new Promise(resolve => setTimeout(resolve, ms));
const norms = (x,z) => Math.hypot(x,z);
const errors = [], warnings = [];
(async () => {
 await fs.mkdir(f,{recursive:true});
 const b=await chromium.launch({executablePath:rt,args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
 const dims=[[360,740],[390,844],[412,915]];
 const results=[];
 async function open(w,h,suffix='',record=false) {
  const c=await b.newContext({viewport:{width:w,height:h},isMobile:true,hasTouch:true,deviceScaleFactor:1,...(record?{recordVideo:{dir:f,size:{width:w,height:h}}}:{})});
  const p=await c.newPage();
  p.on('pageerror',err=>errors.push(err.message));
  p.on('console',m=>{if(m.type()==='error')errors.push(m.text());else if(m.type()==='warning')warnings.push(m.text());});
  await p.goto(url+'?audit=1'+suffix);
  await p.waitForFunction(()=>window.lisiereAudit?.running,undefined,{timeout:90000});
  return [c,p];
 }
 for(const [w,h] of dims) {
  const [c,p]=await open(w,h);
  const fit=await p.evaluate(()=>{const r=document.querySelector('canvas').getBoundingClientRect();return [r.width,r.height,document.documentElement.scrollWidth,document.documentElement.scrollHeight]});
  assert.deepEqual(fit,[w,h,w,h]);await p.screenshot({path:f+'/portrait-'+w+'x'+h+'.png'});
  results.push({viewport:[w,h],canvas:fit});await c.close();
 }
 const w=390,h=844;
 const [c,p]=await open(w,h,'',process.env.ENREGISTRER==='1');
 const video=p.video();
 const d=await c.newCDPSession(p);
 const state=()=>p.evaluate(()=>window.lisiereAudit);
 const [uw,uh]=(await state()).ui;
 const input=async (type,x,y)=>d.send('Input.dispatchTouchEvent',{type,touchPoints:type==='touchEnd'?[]:[{x:x*w/uw,y:y*h/uh,id:1}]});
 const tap=async (x,y)=>{await input('touchStart',x,y);await wait(55);await input('touchEnd',x,y);};
 const attack=()=>tap(uw-56,uh-68);
 async function arrive(x,z,r=.41) {
  const cx=63,cy=uh-72;
  await input('touchStart',cx,cy);
  try {
   for(let i=0;i<75;i++){
    const [px,pz]=(await state()).pos;
    let dx=x-px,dz=z-pz;
    const dist=norms(dx,dz);if(dist<r) return;
    dx/=dist;dz/=dist;
    const v=.96959,u=.24474;
    await input('touchMove',cx+38*(dx*v-dz*u),cy+38*(dx*u+dz*v));
    await wait(dist<.9?110:145);
   }
   throw Error('bloqué vers '+[x,z]+', '+JSON.stringify(await state()));
  } finally {await input('touchEnd');await wait(105);}
 }
 async function hitTo(goal,max=10,snap='') {
  for(let i=0;i<max&&(await state()).stage<goal;i++){
   await attack();
   if(i===1&&snap){await wait(130);await p.screenshot({path:f+'/'+snap+'.png'});}
   await wait(490);
  }
  assert.equal((await state()).stage,goal,JSON.stringify(await state()));
 }
 const t=Date.now();
 await arrive(.19,1.29,.50);
 await hitTo(2,7,'combat');
 await arrive(-1.22,.72,.44);
 await attack();await wait(190);await p.screenshot({path:f+'/recolte.png'});
 await p.waitForFunction(()=>window.lisiereAudit.stage===3);
 await arrive(.48,-.80,.46);
 await arrive(1.63,-1.17,.49);
 await attack();
 await p.waitForFunction(()=>window.lisiereAudit.stage===4);
 await arrive(.55,4.05,.48);
 await arrive(-.72,4.76,.97);
 await attack();
 await p.waitForFunction(()=>window.lisiereAudit.panel==='Forge');
 await p.screenshot({path:f+'/forge.png'});
 await tap(uw*.5,uh*.5+119);
 await p.waitForFunction(()=>window.lisiereAudit.stage===5);
 const forge=await state();
 assert.equal(forge.power,2);assert.equal(forge.crafted,1);assert.equal(forge.wood,0);assert.equal(forge.ore,0);
 await arrive(.44,-3.97,.91);
 await hitTo(6,9,'gardien');
 const end=await state();const seconds=(Date.now()-t)/1000;
 assert.equal(end.kills,2);assert.equal(end.harvests,2);assert.ok(end.hp>0);
 await p.screenshot({path:f+'/victoire.png'});
 await wait(1500);
 await c.close();
 if(video) {await video.saveAs(f+'/jeu-brut.webm');await video.delete();}
 const [cb,pb]=await open(w,h,'&bench=1');
 const benchState=await pb.evaluate(()=>window.lisiereAudit);
 assert.equal(benchState.visible_mobs,20,JSON.stringify(benchState));
 await pb.screenshot({path:f+'/charge-20.png'});
 const metrics=await pb.evaluate(async()=> {
  const values=[];let count=0,last;
  return new Promise(resolve=>requestAnimationFrame(function tick(t){
   if(last!==undefined&&count>=55) values.push(t-last);
   last=t;count++;
   if(values.length<300) return requestAnimationFrame(tick);
   values.sort((a,b)=>a-b);
   resolve({n:values.length,moyenne:values.reduce((a,b)=>a+b)/values.length,p95:values[Math.ceil(.95*values.length)-1]});
  }));
 });
 const agent=await pb.evaluate(()=>navigator.userAgent);
 await cb.close();await b.close();
 const rapport={chromium:agent,software:'ANGLE SwiftShader',viewports:results,parcours:{seconds,entree:'événements tactiles CDP',end},charge:{visible:benchState.visible_mobs,...metrics},errors,warnings:[...new Set(warnings)]};
 await fs.writeFile(f+'/mesures-web.json',JSON.stringify(rapport,null,2)+'\n');
 console.log(JSON.stringify(rapport,null,2));
 assert.deepEqual(errors,[]);
})().catch(err=>{console.error(err);process.exit(1);});
