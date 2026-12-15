const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const { chromium } = require(process.env.PLAYWRIGHT_MODULE || 'playwright');
const URL_BASE = process.env.ATELIER_URL || 'http://127.0.0.1:8896/eperon/';
const dest = process.env.ATELIER_PREUVES || '/tmp/atelier-web';
(async () => {
  const b = await chromium.launch({executablePath:process.env.CHROMIUM || undefined,
    args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
  const results = [];
  await fs.mkdir(dest,{recursive:true});
  try {
    for (const [w,h] of [[360,740],[390,844],[412,915]]) {
      const c=await b.newContext({viewport:{width:w,height:h},isMobile:true,hasTouch:true,deviceScaleFactor:1});
      const p=await c.newPage(), errors=[], warnings=[];
      p.on('pageerror', e=>errors.push(String(e)));
      p.on('console',m=>{ if(m.type()==='error')errors.push(m.text()); if(m.type()==='warning') warnings.push(m.text()); });
      p.on('response', r=>{if(r.status()>=400 && !r.url().endsWith('favicon.ico')) errors.push(r.status()+' '+r.url());});
      await p.goto(URL_BASE+'?audit=1');
      await p.waitForFunction(()=>window.atelierAudit?.pivots===30,undefined,{timeout:45000});
      const dimensions=await p.evaluate(()=>{ const r=document.querySelector('canvas').getBoundingClientRect();
         return [r.width,r.height,document.documentElement.scrollWidth,document.documentElement.scrollHeight];});
      assert.deepEqual(dimensions,[w,h,w,h]);
      await p.waitForFunction(()=>window.atelierAudit.t>3.1,undefined,{timeout:35000});
      await p.screenshot({path:dest+'/'+w+'x'+h+'-allure.png'});
      const checkpoint=await p.evaluate(()=>window.atelierAudit.t);
      await p.touchscreen.tap(Math.floor(w*.5),Math.floor(h*.55));
      await p.waitForFunction(()=>window.atelierAudit.replays===1 && window.atelierAudit.t<1.53);
      assert.deepEqual(errors,[]);
      const row={portrait:w+'x'+h,dimensions,relecture_tactile:true,phase_avant_relance:checkpoint,consoleErrors:errors.length,warnings};
      results.push(row);console.log(JSON.stringify(row));await c.close();
    }
  } finally {await b.close();}
  await fs.writeFile(dest+'/web.json',JSON.stringify(results,null,2)+'\n');
})().catch(err=>{console.error(err);process.exitCode=1;});
