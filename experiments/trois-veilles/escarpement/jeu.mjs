import {newGame,step,start,build,nearby,waves,cost} from './monde.mjs';
import {createView} from './vue.mjs';
let s=newGame(),w,h,clock=0,joy={x:0,y:0,id:null},bench=false;
const $=q=>document.querySelector(q),C=$('canvas'),g=C.getContext('2d',{alpha:false}),keys=new Set();
const view=createView(C,g);
function size(){w=C.clientWidth;h=C.clientHeight;const d=Math.min(2,devicePixelRatio);C.width=w*d;C.height=h*d;g.setTransform(d,0,0,d,0,0);}
addEventListener('resize',size);size();
const dlg=$('dialog');let cb,paused=false;
function modal(title,msg,button,fn,back=false){paused=true;$('h1').textContent=title;$('dialog p').textContent=msg;$('#ok').textContent=button;cb=fn;dlg.showModal();if(back){dlg.oncancel=()=>{paused=false;dlg.close();};}else dlg.oncancel=e=>e.preventDefault();}
$('#ok').onclick=()=>{dlg.close();paused=false;cb?.();};
$('#action').onclick=()=>build(s);
$('#night').onclick=()=>{if(s.phase==='day'){const[a,b]=waves[s.day-1];modal('Veille '+s.day+' sur 3',a+' coureurs'+(b?' et '+b+' brise-murs':'')+' arrivent par le pont et les sentiers du sud. Les tours, les soldats et le roi frappent automatiquement. Échap ou Annuler pour rester au jour.','Allumer les torches',()=>start(s),true);if(!$('#cancel')){const q=document.createElement('button');q.id='cancel';q.textContent='Annuler';q.style.marginLeft='7px';q.onclick=()=>{dlg.close();paused=false;};dlg.append(q);}$('#cancel').hidden=false;}};
const hud={phase:$('#phase'),gold:$('#gold'),night:$('#night'),action:$('#action'),hint:$('#hint')};
function textIf(el,txt){if(el.textContent!==txt)el.textContent=txt;}
function hideIf(el,hide){if(el.hidden!==hide)el.hidden=hide;}
let lastDom=-1;
function controls(){
  // Pas de mutation du DOM à chaque vsync : les valeurs textuelles changent peu.
  if(clock-lastDom<.082)return;lastDom=clock;
  const l=nearby(s), isNight=s.phase==='night', isDay=s.phase==='day';
  textIf(hud.phase,(isNight?'Veille ':'Aube ')+s.day+' / 3');
  textIf(hud.gold,'◆ '+s.gold);
  hideIf(hud.night,!isDay);hideIf(hud.action,!isDay||!l);
  if(l)textIf(hud.action,l.k+' · '+cost[l.k]+' ◆');
  const remaining=isNight?s.enemies.length+waves[s.day-1].reduce((a,b)=>a+b)-s.queue:0;
  const hint=isNight?'Donjon '+s.hp+' · '+remaining+' assaillant'+(remaining!==1?'s':''):l?'Emplacement : '+l.k:s.day===1?'Approche-toi d’une parcelle.':'Aube : +'+s.income+' ◆  ·  bâtiments restaurés';
  textIf(hud.hint,hint);
  const silence=isDay&&!l&&s.day===1&&clock>5.6;
  if(hud.hint.classList.contains('discret')!==silence)hud.hint.classList.toggle('discret',silence);
  if(!dlg.open&&['won','lost'].includes(s.phase)){
    if($('#cancel'))$('#cancel').hidden=true;
    modal(s.phase==='won'?'Le royaume tient':'Le donjon est tombé',s.defeated+' assaillants repoussés.','Rejouer',()=>{s=newGame();clock=0;lastDom=-1;});
  }
}
const j=$('#stick');function drag(e){const r=j.getBoundingClientRect(),x=e.clientX-r.left-r.width/2,y=e.clientY-r.top-r.height/2,d=Math.max(32,Math.hypot(x,y));joy.x=x/d;joy.y=y/d;j.firstElementChild.style.transform='translate('+joy.x*28+'px,'+joy.y*28+'px)';}
j.onpointerdown=e=>{if(joy.id!==null)return;joy.id=e.pointerId;j.setPointerCapture(e.pointerId);drag(e);};j.onpointermove=e=>{if(joy.id===e.pointerId)drag(e);};j.onpointerup=j.onpointercancel=j.onlostpointercapture=()=>{joy={x:0,y:0,id:null};j.firstElementChild.style.transform='';};
addEventListener('keydown',e=>{keys.add(e.code);if(e.code==='KeyE')build(s);if(e.code==='KeyN')$('#night').click()});addEventListener('keyup',e=>keys.delete(e.code));
function input(){let a=joy.x+(keys.has('ArrowRight')||keys.has('KeyD')?1:0)-(keys.has('ArrowLeft')||keys.has('KeyQ')?1:0),b=joy.y+(keys.has('ArrowDown')||keys.has('KeyS')?1:0)-(keys.has('ArrowUp')||keys.has('KeyZ')?1:0);let x=a-b*.45,z=a*.47+b;const n=Math.max(1,Math.hypot(x,z));return {x:x/n,z:z/n};}
let last=0;
function frame(t){let dt=last?Math.min(.045,(t-last)/1000):0;last=t;clock+=dt;if(!paused&&!bench)step(s,dt,input());if(bench)for(let i=0;i<s.enemies.length;i++){s.enemies[i].x=s.enemies[i].baseX+Math.cos(clock*3+i)*.15;s.enemies[i].z=s.enemies[i].baseZ+Math.sin(clock*4+i)*.13;}view.frame(s,clock,dt,w,h);controls();requestAnimationFrame(frame);}
requestAnimationFrame(frame);
if(location.search.includes('audit=1'))window.roi={get state(){return s;},bench(){bench=true;s.phase='night';s.enemies=Array.from({length:20},(_,i)=>({x:0,z:0,baseX:(i%5-2)*1.2,baseZ:5+Math.floor(i/5)*.8,heavy:i%4===0}));},daySetup(){for(const i of [0,2,3,4,5,6,7]){s.gold+=cost[s.lots[i].k];build(s,s.lots[i]);}},aim(x,z){s.p.x=x;s.p.z=z;},night(){start(s);}};
