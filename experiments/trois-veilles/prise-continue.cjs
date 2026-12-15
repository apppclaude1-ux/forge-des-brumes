const {chromium}=require(process.env.PLAYWRIGHT_MODULE||'playwright');
const assert=require('node:assert/strict');
const fs=require('node:fs/promises');
const path=require('node:path');
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
const output=process.env.PREUVES||'preuves';
const base=process.env.JEU_URL||'http://127.0.0.1:8782/';
const widths=[[360,740],[390,844],[412,915]];
async function run(browser,width,height,record){
  const cfg={viewport:{width,height},hasTouch:true,isMobile:true,deviceScaleFactor:1};
  if(record)cfg.recordVideo={dir:output,size:{width,height}};
  const ctx=await browser.newContext(cfg);
  const p=await ctx.newPage(),c=await ctx.newCDPSession(p),errors=[],timeline=[];
  const now=Date.now(); let writeVideo=false;
  try {
    p.on('pageerror',e=>errors.push(String(e)));
    p.on('console',m=>{if(m.type()==='error')errors.push(m.text());});
    p.on('response',r=>{if(r.status()>=400&&!r.url().endsWith('/favicon.ico'))errors.push(r.status()+' '+r.url());});
    await p.goto(base+'?audit=1');
    const capture=(where)=>p.screenshot({path:path.join(output,width+'x'+height+'-'+where+'.png')});
    const stamp=(event,state={})=>timeline.push({seconds:Number(((Date.now()-now)/1000).toFixed(2)),event,...state});
    const state=()=>p.evaluate(()=>{const s=roi.state;return {phase:s.phase,day:s.day,hp:s.hp,gold:s.gold,p:s.p,lots:s.lots,defeated:s.defeated,repairs:s.repairs,enemies:s.enemies.length};});
    const layout=await p.evaluate(()=>({w:innerWidth,h:innerHeight,w2:document.documentElement.scrollWidth,h2:document.documentElement.scrollHeight,scale:visualViewport.scale}));
    assert.deepEqual(layout,{w:width,h:height,w2:width,h2:height,scale:1});
    async function go(x,z,r=.55){
      for(let i=0;i<35;i++){
        const me=(await state()).p,dx=x-me.x,dz=z-me.z,d=Math.hypot(dx,dz);if(d<r)return;
        const a=dx+.45*dz,b=dz-.47*dx,l=Math.hypot(a,b),box=await p.locator('#stick').boundingBox();
        const px=box.x+box.width*.50+32*a/l,py=box.y+box.height*.50+32*b/l;
        await c.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:px,y:py,id:0}]});
        await sleep(Math.min(475,Math.max(100,d/5.38*930)));
        await c.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});
      }
      throw Error('Déplacement incomplet : '+JSON.stringify({x,z,position:(await state()).p}));
    }
    await sleep(580);stamp('Arrivée, état neuf',{batiments:0,or:(await state()).gold});
    await capture('jour');
    for(const i of [6,7,3,4]){
      const l=(await state()).lots[i];if(i===3){await go(-2.78,1.82,.33);await go(-2.78,-1.69,.33);}await go(l.x,l.z,.49);
      await p.locator('#action').waitFor({state:'visible',timeout:5000});
      await p.tap('#action');
      const s=await state();assert.equal(s.lots[i].b,true);
      stamp('Construction '+l.k,{x:l.x,z:l.z,or:s.gold});await sleep(record?450:130);
      if(record&&i===6){
        await go(-4.42,5.80,.29);await go(-10.52,5.80,.31);
        stamp('Pont traversé');await capture('pont');await sleep(330);
        await go(-4.38,5.80,.30);
      }
    }
    await go(-2.72,1.81,.34);await go(-.03,1.74,.34);
    await capture('jour-bati');
    await p.tap('#night');await p.locator('dialog[open]').waitFor();stamp('Aperçu de la vague');
    await sleep(record?790:190);await p.tap('#ok');stamp('Torches allumées');
    await p.waitForFunction(()=>roi.state.enemies.length>=2,undefined,{timeout:15000});
    await p.waitForFunction(()=>roi.state.enemies.some(e=>Math.abs(e.x)<5.4&&e.z<6.7)&&roi.state.shots.some(f=>f.kind!=='repair'),undefined,{timeout:15000});
    await sleep(145);await capture('nuit');stamp('Combat');
    await p.waitForFunction(()=>roi.state.phase!=='night',undefined,{timeout:52000});
    const final=await state();
    stamp('Aube 2',{jour:final.day,or:final.gold,repousses:final.defeated,reparations:final.repairs});
    assert.equal(final.day,2);assert.equal(final.defeated,5);
    assert.ok(final.repairs>0,'Aucun bâtiment réparé pendant cette prise');
    await capture('aube');await sleep(record?2250:100);
    assert.deepEqual(errors,[]);
    const details={portrait:width+'x'+height,timeline,consoleErrors:errors.length};
    await fs.writeFile(path.join(output,width+'x'+height+'-prise.json'),JSON.stringify(details,null,2)+'\n');
    console.log(JSON.stringify(details));writeVideo=record;
    return details;
  } finally{
    const video=record?p.video():null;
    await ctx.close();
    if(video&&writeVideo){
      await video.saveAs(path.join(output,'continu-brut.webm'));
      await video.delete();
    }
  }
}
(async()=>{
  await fs.mkdir(output,{recursive:true});
  const browser=await chromium.launch({executablePath:process.env.CHROMIUM||undefined,args:['--no-sandbox']});
  try{
    if(process.env.UN_SEUL==='1')await run(browser,390,844,process.env.VIDEO==='1');
    else for(const [w,h] of widths)await run(browser,w,h,w===390&&process.env.VIDEO==='1');
  } finally{await browser.close();}
})().catch(err=>{console.error(err);process.exitCode=1;});
