const {chromium}=require(process.env.PLAYWRIGHT_MODULE||'/opt/codex/runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright');
const assert=require('node:assert/strict'),fs=require('node:fs/promises');
const sleep=ms=>new Promise(r=>setTimeout(r,ms)),out={victory:[],defeat:[],errors:[]};
(async()=>{
const browser=await chromium.launch({executablePath:process.env.CHROMIUM||'/tmp/chromium',args:['--no-sandbox']});
async function session(){
const p=await browser.newPage({viewport:{width:390,height:844},hasTouch:true,isMobile:true});
p.on('pageerror',e=>out.errors.push(String(e)));p.on('console',m=>{if(m.type()==='error')out.errors.push(m.text())});
await p.goto((process.env.JEU_URL||'http://127.0.0.1:8782/')+'?audit=1');
await p.waitForFunction(()=>window.roi);
const c=await p.context().newCDPSession(p);
const state=()=>p.evaluate(()=>{const s=roi.state;return {phase:s.phase,day:s.day,hp:s.hp,gold:s.gold,p:s.p,lots:s.lots,defeated:s.defeated,repairs:s.repairs}});
async function go(x,z,r=.62){
 for(let i=0;i<35;i++){
 const me=(await state()).p,dx=x-me.x,dz=z-me.z,d=Math.hypot(dx,dz);if(d<r)return;
 const a=dx+.45*dz,b=dz-.47*dx,l=Math.hypot(a,b),px=63+31*a/l,py=781+31*b/l;
 await c.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:px,y:py,id:0}]});
 await sleep(Math.min(380,Math.max(90,d/5.4*900)));
 await c.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});
 }
 throw Error('Déplacement incomplet '+JSON.stringify({x,z,r,p:(await state()).p}));
}
async function build(i){const l=(await state()).lots[i];await go(l.x,l.z,.52);await p.locator('#action').waitFor({state:'visible'});await p.tap('#action');assert.ok((await state()).lots[i].b);}
async function night(){await p.tap('#night');await p.locator('dialog[open]').waitFor();await p.tap('#ok');await p.waitForFunction(()=>roi.state.phase==='night');await p.waitForFunction(()=>roi.state.phase!=='night',null,{timeout:85000});return state();}
return {p,build,night,go,state};
}
try{
const g=await session();
for(const i of [0,3,4])await g.build(i);
await g.go(-2.65,1.86,.35);await g.go(0,1.80,.38);
for(let n=1;n<=3;n++){
 if(n===2){for(const i of [5,6,7])await g.build(i);await g.go(0,1.80,.38);}
 if(n===3){await g.go(2.78,1.69,.35);await g.go(2.78,-1.58,.35);await g.build(9);await g.go(2.75,-1.59,.37);await g.go(2.75,1.76,.36);await g.build(1);await g.go(0,1.80,.38);}
 const s=await g.night(), log={from:n,to:s.day,phase:s.phase,donjon:s.hp,or:s.gold,assaillantsRepousses:s.defeated,reparations:s.repairs,batiments:s.lots.filter(l=>l.b).length};out.victory.push(log);console.log(JSON.stringify(log));
 assert.equal(s.phase,n===3?'won':'day');
}
await g.p.close();
const d=await session();await d.go(8,11);
const z=await d.night();out.defeat.push({phase:z.phase,hp:z.hp,day:z.day,built:z.lots.filter(l=>l.b).length});console.log(JSON.stringify(out.defeat[0]));assert.equal(z.phase,'lost');assert.deepEqual(out.errors,[]);
}finally{await fs.writeFile('preuves/parcours-complet.json',JSON.stringify(out,null,2)+'\n');await browser.close();}
})().catch(e=>{console.error(e);process.exit(1)});
