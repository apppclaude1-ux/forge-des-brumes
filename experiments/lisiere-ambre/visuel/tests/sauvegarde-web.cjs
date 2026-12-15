const assert=require('node:assert/strict');
const fs=require('node:fs/promises');
const {chromium}=require(process.env.PLAYWRIGHT_MODULE||'playwright');
(async()=>{
 const root=process.env.ROOT||'http://127.0.0.1:8966/';
 const dest=process.env.DEST||'/tmp/preuves-veine-jeu';
 const b=await chromium.launch({executablePath:process.env.CHROMIUM||'/tmp/chromium',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
 const errors=[];
 try{
  const c=await b.newContext({viewport:{width:390,height:844},hasTouch:true,isMobile:true,deviceScaleFactor:1});
  async function open(query){
   const p=await c.newPage();p.on('pageerror',e=>errors.push(e.message));p.on('console',m=>{if(m.type()==='error')errors.push(m.text())});
   await p.goto(root+query);
   await ready(p);return p;
  }
  async function ready(p){await p.waitForFunction(()=>window.veineReady===true&&window.lisiereAudit?.clock>0,undefined,{timeout:85000});}
  const read=(p)=>p.evaluate(()=>JSON.parse(localStorage.getItem('lisiere.veine-bleue.v1')));
  const p=await open('?audit&persist=1');
  assert.equal(await read(p),null);
  const cdp=await c.newCDPSession(p);
  await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:63,y:777,id:1}]});
  await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[{x:77,y:808,id:1}]});
  await p.waitForFunction(()=>window.lisiereAudit?.bouge===true,undefined,{timeout:15000});
  await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});
  const first=await read(p);
  assert.equal(first.v,1);assert.equal(first.bouge,true);
  await p.reload();await ready(p);
  assert.equal(await p.evaluate(()=>window.lisiereAudit.bouge),true);
  await p.close();
  const next=await open('?audit&persist=1');
  assert.equal(await next.evaluate(()=>window.lisiereAudit.bouge),true);
  await next.touchscreen.tap(343,100);
  await next.waitForFunction(()=>window.lisiereAudit.menu==='Rejouer',undefined,{timeout:12000});
  await next.touchscreen.tap(195,541);
  await ready(next);
  await next.waitForFunction(()=>window.lisiereAudit.bouge===false,undefined,{timeout:12000});
  assert.equal(await read(next),null);
  const summary={input:'tactile Chromium',realAction:'premier déplacement',rechargement:true,fermetureEtReouvertureOnglet:true,confirmationReset:true,cleEffacee:true,limitations:'même contexte navigateur ; progression initiale réellement jouée ; persistance de victoire finale testée séparément en Godot natif',errors};
  await fs.writeFile(dest+'/sauvegarde-web.json',JSON.stringify(summary,null,2)+'\n');
  console.log(JSON.stringify(summary,null,2));assert.deepEqual(errors,[]);
 }finally{await b.close();}
})().catch(err=>{console.error(err);process.exit(1)});
