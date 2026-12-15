const {chromium}=require('/opt/codex/runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright');
const assert=require('node:assert/strict');
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
(async()=>{const b=await chromium.launch({executablePath:process.env.CHROMIUM||'/tmp/chromium',args:['--no-sandbox']});
 try{
 const c=await b.newContext({viewport:{width:390,height:844},isMobile:true,hasTouch:true,deviceScaleFactor:1,recordVideo:{dir:'/tmp/es-live',size:{width:390,height:844}}});
 const p=await c.newPage();const errors=[];
 p.on('pageerror',e=>errors.push(String(e)));p.on('console',m=>{if(m.type()==='error')errors.push(m.text())});
 await p.goto('http://127.0.0.1:8898/?audit=1');
 await p.waitForFunction(()=>window.roi);
 const ses=await c.newCDPSession(p),r=await p.locator('#stick').boundingBox();
 const state=()=>p.evaluate(()=>{const s=roi.state;return {phase:s.phase,gold:s.gold,p:s.p,lots:s.lots}});
 async function go(tx,tz,h=.72){
  for(let i=0;i<36;i++){const o=(await state()).p,dx=tx-o.x,dz=tz-o.z,d=Math.hypot(dx,dz);if(d<h)return;
  const a=dx+.45*dz,e=dz-.47*dx,l=Math.hypot(a,e);
  await ses.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:r.x+r.width/2+31*a/l,y:r.y+r.height/2+31*e/l,id:0}]});
  await sleep(Math.min(390,Math.max(90,d/5.4*900)));
  await ses.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});
  }throw Error('Trajet inachevé '+tx+','+tz);
 }
 async function build(i){const o=(await state()).lots[i];await go(o.x,o.z);await p.locator('#action').waitFor({state:'visible'});await p.tap('#action');assert.ok((await state()).lots[i].b);await sleep(550);}
 await sleep(900);
 await build(6);await build(7);await go(0,4.2);await p.tap('#night');await p.locator('dialog[open]').waitFor();await sleep(900);await p.tap('#ok');await p.waitForFunction(()=>roi.state.phase==='night');
 await sleep(5200);await go(1.0,3.8,1.0);await sleep(4900);
 const vid=p.video();await c.close();console.log(await vid.path()); assert.deepEqual(errors,[]);
 }finally{await b.close()}
})().catch(e=>{console.error(e);process.exit(1)});
