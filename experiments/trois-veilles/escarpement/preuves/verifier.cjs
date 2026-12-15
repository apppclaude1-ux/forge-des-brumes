const {chromium}=require('/opt/codex/runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright');
const assert=require('node:assert/strict');
const fs=require('node:fs/promises');
(async()=>{
 const b=await chromium.launch({executablePath:process.env.CHROMIUM||'/tmp/chromium',args:['--no-sandbox']});
 try{
 for(const [w,h] of (process.env.UNIQUE?[[390,844]]:[[360,740],[390,844],[412,915]])){
  const c=await b.newContext({viewport:{width:w,height:h},isMobile:true,hasTouch:true,deviceScaleFactor:1,...(process.env.VIDEO==='1'&&w===390?{recordVideo:{dir:'/tmp/es-record',size:{width:w,height:h}}}:{})});
  const p=await c.newPage();const errors=[];const pre=process.env.PREUVES||'preuves';
  await fs.mkdir(pre,{recursive:true});
  p.on('pageerror',e=>errors.push(String(e)));p.on('console',m=>{if(m.type()==='error')errors.push(m.text())});
  await p.goto('http://127.0.0.1:8898/?audit=1');
  await p.waitForFunction(()=>window.roi);
  await p.waitForTimeout(500);
  await p.screenshot({path:pre+'/'+w+'x'+h+'-jour.png'});
  const cdp=await c.newCDPSession(p),r=await p.locator('#stick').boundingBox();
  const x=r.x+r.width*.73,y=r.y+r.height*.30;
  const before=await p.evaluate(()=>({x:roi.state.p.x,z:roi.state.p.z}));
  await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x,y,id:0}]});
  await p.waitForTimeout(720);
  await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});
  const after=await p.evaluate(()=>({x:roi.state.p.x,z:roi.state.p.z}));
  assert.ok(Math.hypot(after.x-before.x,after.z-before.z)>.4);
  await p.evaluate(()=>{roi.daySetup();roi.aim(-1.7,3.5)});
  await p.tap('#night');await p.locator('dialog[open]').waitFor();await p.tap('#ok');await p.waitForFunction(()=>roi.state.phase==='night');
  await p.waitForTimeout(3100);
  await p.screenshot({path:pre+'/'+w+'x'+h+'-nuit.png'});
  assert.deepEqual(errors,[]);
  console.log(w,h,JSON.stringify({move:Math.hypot(after.x-before.x,after.z-before.z),phase:await p.evaluate(()=>roi.state.phase),errors:0}));
  await c.close();
 }
 }finally{await b.close()}
})().catch(e=>{console.error(e);process.exit(1)});
