export const waves=[[5,0],[7,2],[9,4]];
export const plots=[
 [-4,1,'Maison'],[3,1,'Maison'],[4,-4,'Maison'],[-2,-6,'Caserne'],[-5,-2,'Tour'],[5,3,'Tour'],[-2,5,'Mur'],[2,5,'Mur'],[-5,4,'Mur'],[1,-5,'Tour']
].map(([x,z,k])=>({x,z,k}));
export const cost={Maison:2,Caserne:4,Tour:3,Mur:1};
export const river=z=>-8.8+Math.sin(z*.26)*1.25;
export const bridge=z=>Math.abs(z-5.8)<1.02||Math.abs(z+5.0)<1.02;
export function newGame(){return {phase:'day',day:1,gold:9,hp:54,p:{x:.16,z:6.95,face:-1.08,cool:0},lots:plots.map(x=>({...x,b:false,hp:0,max:0,cool:0})),units:[],enemies:[],t:0,shots:[],bodies:[],queue:0,income:0,defeated:0,repairs:0};}
export const dist=(a,b)=>Math.hypot(a.x-b.x,a.z-b.z);
const mx={Maison:11,Caserne:21,Tour:16,Mur:27};
export const nearby=s=>s.lots.find(l=>!l.b&&dist(l,s.p)<1.17);
export function build(s,l=nearby(s)){if(!l||l.b||s.gold<cost[l.k]||s.phase!=='day')return false;l.b=true;l.hp=l.max=mx[l.k];s.gold-=cost[l.k];return true;}
export function start(s){if(s.phase!=='day')return false;s.phase='night';s.t=0;s.queue=0;s.enemies=[];s.units=s.lots.filter(l=>l.b&&l.k==='Caserne').flatMap(l=>Array.from({length:3},(_,i)=>({x:l.x+i*.65,z:l.z+1,cd:0})));return true;}
function enemy(s,i){const [normal]=waves[s.day-1],heavy=i>=normal;const side=(i+s.day)%3;return {x:side===0?-14:side===1?10:-3+(i%4)*1.3,z:side===0?5.8:side===1?7.2:13.8,hp:heavy?15:7,max:heavy?15:7,heavy,cool:0,trail:side===0?0:1,hit:0};}
function go(o,x,z,v){const d=Math.hypot(x-o.x,z-o.z);if(d>.05){o.face=Math.atan2(x-o.x,z-o.z);o.x+=(x-o.x)/d*v;o.z+=(z-o.z)/d*v;}}
function pulse(s,kind,a,b,damage,t){s.shots.push({kind,a:{x:a.x,z:a.z},b:{x:b.x,z:b.z},damage,t,max:t});}
function hurt(s,e,damage,o,kind){e.hp-=damage;e.hit=.25;o.visualAttack=1;pulse(s,kind,o,e,damage,kind==='arrow'?.56:.41);}
export function step(s,dt,input={}){if(!['day','night'].includes(s.phase))return;const p=s.p;const dx=input.x||0,dz=input.z||0;const len=Math.hypot(dx,dz);p.moving=Math.max(0,Math.min(1,(p.moving||0)+(len>.03?1:-1)*dt*8));p.visualAttack=Math.max(0,(p.visualAttack||0)-dt*4.8);if(len>.03){const x=Math.max(-17,Math.min(11,p.x+dx*dt*5.2)),z=Math.max(-12,Math.min(15,p.z+dz*dt*5.2));const may=(qx,qz)=>(Math.abs(qx-river(qz))>1.8||bridge(qz))&&!(Math.abs(qx)<1.76&&qz> -1.16&&qz<1.46);if(may(x,z)){p.x=x;p.z=z;}else if(may(x,p.z)){p.x=x;}else if(may(p.x,z)){p.z=z;}p.face=Math.atan2(dx,dz);p.walk=(p.walk||0)+dt*12;}s.shots=s.shots.filter(v=>(v.t-=dt)>0);s.bodies=s.bodies.filter(v=>(v.t-=dt)>0);for(const l of s.lots)l.visualHit=Math.max(0,(l.visualHit||0)-dt);if(s.phase==='day')return;s.t+=dt;
 const total=waves[s.day-1].reduce((a,b)=>a+b);while(s.queue<total&&s.t>=.65+s.queue*.65)s.enemies.push(enemy(s,s.queue++));
 const living=()=>s.enemies.filter(e=>e.hp>0);
 const choose=(o,r)=>living().filter(e=>dist(o,e)<r).sort((a,b)=>dist(o,a)-dist(o,b))[0];
 p.cool-=dt;let e=choose(p,2.4);if(e&&p.cool<=0){p.cool=.43;hurt(s,e,3,p,'king');}
 for(const l of s.lots.filter(l=>l.b&&l.k==='Tour'&&l.hp>0)){l.cool-=dt;const v=choose(l,6.1);if(v&&l.cool<=0){l.cool=.81;hurt(s,v,3,l,'arrow');}}
 for(const u of s.units){u.cd-=dt;u.visualAttack=Math.max(0,(u.visualAttack||0)-dt*5.4);const v=choose(u,33);if(v){if(dist(u,v)>1.05)go(u,v.x,v.z,3.8*dt);else if(u.cd<=0){u.cd=.74;hurt(s,v,2,u,'soldier');}}}
 for(const e of living()){
  e.hit-=dt;e.cool-=dt;e.visualAttack=Math.max(0,(e.visualAttack||0)-dt*4.8);let t={x:0,z:0};
  if(e.x<river(e.z)+1.85&&e.trail===0){go(e,river(5.8)+2.25,5.8,dt*(e.heavy?1.9:2.7));continue;} e.trail=1;
  const target=s.lots.filter(l=>l.b&&l.hp>0&&dist(l,e)<(l.k==='Mur'?2.8:1.75)).sort((a,b)=>dist(a,e)-dist(b,e))[0];
  if(target)t=target;
  if(dist(e,t)>.85)go(e,t.x,t.z,dt*(e.heavy?1.65:2.4));
  else if(e.cool<=0){e.cool=.64;const n=e.heavy?5:3;e.visualAttack=1;pulse(s,'enemy',e,t,n,.41);if(target){target.hp=Math.max(0,target.hp-n);target.visualHit=.33;}else s.hp-=n;}
 }
 const fallen=s.enemies.filter(e=>e.hp<=0);for(const e of fallen)s.bodies.push({x:e.x,z:e.z,face:e.face,heavy:e.heavy,t:.46,max:.46});s.defeated+=fallen.length;s.enemies=living();
 if(s.hp<=0){s.hp=0;s.phase='lost';}
 else if(s.queue===total&&s.enemies.length===0){const repaired=s.lots.filter(l=>l.b&&l.hp<l.max);s.repairs+=repaired.length;
 for(const l of s.lots)l.hp=l.max;
 for(const l of repaired)s.shots.push({kind:'repair',x:l.x,z:l.z,t:1.55,max:1.55});if(s.day===3)s.phase='won';else {s.day++;s.phase='day';s.income=3+s.lots.filter(l=>l.k==='Maison'&&l.b).length*2;s.gold+=s.income;s.hp=Math.min(54,s.hp+14);}}
}
