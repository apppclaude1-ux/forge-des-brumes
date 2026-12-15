const {chromium}=require(process.env.PLAYWRIGHT_MODULE||'playwright');
const assert=require('node:assert/strict'),fs=require('node:fs/promises');
const dest=process.env.PREUVES||'/tmp/roi5-compare';
const ports=[process.env.AVANT_URL||'http://127.0.0.1:8782/',process.env.APRES_URL||'http://127.0.0.1:8783/'];
(async()=>{
 await fs.mkdir(dest,{recursive:true});
 const b=await chromium.launch({executablePath:process.env.CHROMIUM||undefined,args:['--no-sandbox']});
 const traces=[];
 try{
 for(let i=0;i<2;i++){
   const nom=['avant','apres'][i],p=await b.newPage({viewport:{width:390,height:844},isMobile:true,hasTouch:true,deviceScaleFactor:1});
   await p.clock.install({time:new Date('2026-01-01T10:00:00Z')});
   await p.clock.pauseAt(new Date('2026-01-01T10:00:01Z'));
   await p.goto(ports[i]+'?audit=1');
   assert.ok(await p.evaluate(()=>window.roi));
   await p.evaluate(()=>{roi.daySetup();roi.aim(.35,6.6);});
   await p.clock.runFor(950);
   await p.screenshot({path:dest+'/'+nom+'-jour.png'});
   await p.evaluate(()=>roi.night());
   await p.clock.runFor(3650);
   await p.screenshot({path:dest+'/'+nom+'-nuit.png'});
   traces.push(await p.evaluate(nom=>({nom,t:roi.state.t,attendus:roi.state.queue,vivants:roi.state.enemies.length,places:roi.state.lots.filter(a=>a.b).map(a=>a.k),arme:roi.state.p.face}),nom));
   await p.close();
 }
 assert.deepEqual(traces[0].places,traces[1].places);
 assert.equal(traces[0].attendus,traces[1].attendus);
 await fs.writeFile(dest+'/comparaison.json',JSON.stringify(traces,null,2)+'\n');
 console.log(JSON.stringify(traces));
 }finally{await b.close();}
})().catch(err=>{console.error(err);process.exit(1)});
