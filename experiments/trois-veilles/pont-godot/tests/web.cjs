const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const { chromium } = require(process.env.PLAYWRIGHT_MODULE || 'playwright');
const wait = ms => new Promise(resolve => setTimeout(resolve, ms));
async function stick(c, p, x, y, ms) {
  await c.send('Input.dispatchTouchEvent', {type:'touchStart',touchPoints:[{x,y,id:0}]});
  try { await wait(ms); }
  finally { await c.send('Input.dispatchTouchEvent', {type:'touchEnd',touchPoints:[]}); }
}
(async () => {
  const b = await chromium.launch({executablePath:process.env.CHROMIUM || undefined,
    args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
  const out = process.env.PREUVES || '/tmp/pont-web-proof';
  const base = process.env.JEU_URL || 'http://127.0.0.1:8898/pont/';
  const rows = [];
  await fs.mkdir(out,{recursive:true});
  try {
    for (const [w,h] of [[360,740],[390,844],[412,915]]) {
      const portrait=w+'x'+h, ctx=await b.newContext({viewport:{width:w,height:h},isMobile:true,hasTouch:true,deviceScaleFactor:1});
      const p=await ctx.newPage(), errors=[], warnings=[];
      p.on('pageerror', e => errors.push(String(e)));
      p.on('console', m => { if (m.type()==='error') errors.push(m.text()); if (m.type()==='warning') warnings.push(m.text()); });
      p.on('response', r => { if (r.status()>=400 && !r.url().endsWith('favicon.ico')) errors.push(r.status()+' '+r.url()); });
      await p.goto(base+'?audit=1');
      await p.waitForFunction(()=>window.pontEtat?.pret,undefined,{timeout:45000});
      const screen=await p.evaluate(()=>{const r=document.querySelector('canvas').getBoundingClientRect();
        return [r.width,r.height,document.documentElement.scrollWidth,document.documentElement.scrollHeight];});
      assert.deepEqual(screen,[w,h,w,h]);
      await p.screenshot({path:out+'/'+portrait+'-jour.png'});
      const scale=Math.min(w/390,h/844), c=await ctx.newCDPSession(p);
      const x=59*scale,y=h-67*scale;
      for(let i=0;i<14;i++) {
        if(await p.evaluate(()=>window.pontEtat.pont))break;
        await stick(c,p,x+34*scale,y-10*scale,960);
        await wait(200);
        console.log(portrait,"trajet",await p.evaluate(()=>window.pontEtat));
      }
      await p.waitForFunction(()=>window.pontEtat.pont,undefined,{timeout:6500});
      await p.touchscreen.tap(w-66*scale,y);
      await p.waitForFunction(()=>window.pontEtat.nuit);
      await stick(c,p,x+27*scale,y+18*scale,450);
      await p.waitForFunction(()=>window.pontEtat.touches>=2,undefined,{timeout:12000});
      await p.screenshot({path:out+'/'+portrait+'-nuit.png'});
      assert.deepEqual(errors,[]);
      const row={portrait,screen,state:await p.evaluate(()=>window.pontEtat),consoleErrors:errors.length,warnings};
      rows.push(row);console.log(JSON.stringify(row));await ctx.close();
    }
  } finally { await b.close(); }
  await fs.writeFile(out+'/web.json',JSON.stringify(rows,null,2)+'\n');
})().catch(err=>{console.error(err);process.exitCode=1;});
