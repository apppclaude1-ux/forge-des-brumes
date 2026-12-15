const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const {chromium} = require(process.env.PLAYWRIGHT_MODULE || 'playwright');
const sleep = m => new Promise(r=>setTimeout(r,m));
async function move(c,x,y,ms) {
    await c.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x,y,id:0}]});
    await sleep(ms);
    await c.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});
}
(async()=>{
  const browser=await chromium.launch({executablePath:process.env.CHROMIUM || undefined,args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
  const out=process.env.PREUVES||'/tmp/guet-web-audit';
  const results=[];
  await fs.mkdir(out,{recursive:true});
  try {
    for(const [w,h] of [[360,740],[390,844],[412,915]]) {
      const context=await browser.newContext({viewport:{width:w,height:h},isMobile:true,hasTouch:true,deviceScaleFactor:1});
      const p=await context.newPage();const errors=[];const notices=[];
      p.on('pageerror',e=>errors.push(String(e)));
      p.on('console',m=>{if(m.type()==='error')errors.push(m.text()); if(m.type()==='warning')notices.push(m.text());});
      p.on('response',r=>{if(r.status()>=400 && !r.url().endsWith('/favicon.ico'))errors.push(r.status()+' '+r.url());});
      await p.goto((process.env.JEU_URL||'http://127.0.0.1:8760/')+'?audit=1');
      await p.waitForFunction(()=>window.guetAudit?.running,undefined,{timeout:45000});
      const screen=await p.evaluate(()=>{const r=document.querySelector('canvas').getBoundingClientRect();return {w:Math.round(r.width),h:Math.round(r.height),scrollH:document.documentElement.scrollHeight,scrollW:document.documentElement.scrollWidth};});
      assert.deepEqual(screen,{w,h,scrollH:h,scrollW:w});
      await p.screenshot({path:out+'/'+w+'x'+h+'-jeu-web.png'});
      const c=await context.newCDPSession(p);
      const kx=63*w/Math.max(390,w);
      await move(c,kx+11,h-64-23,900);
      await p.waitForFunction(()=>window.guetAudit.distance>.10,undefined,{timeout:5500});
      let hit=false;
      for(let j=0;j<6 && !hit;j++){await p.touchscreen.tap(w-54,h-63);await sleep(660);hit=await p.evaluate(()=>window.guetAudit.hits>0);}
      assert.ok(hit,'Aucun impact déclenché depuis le bouton tactile');
      assert.deepEqual(errors,[]);
      const state=await p.evaluate(()=>window.guetAudit);
      const r={portrait:w+'x'+h,screen,state,consoleErrors:errors.length,warnings:notices};
      results.push(r);console.log(JSON.stringify(r));await context.close();
    }
  } finally {await browser.close();}
  await fs.writeFile(out+'/web.json',JSON.stringify(results,null,2)+'\n');
})().catch(err=>{console.error(err);process.exitCode=1;});
