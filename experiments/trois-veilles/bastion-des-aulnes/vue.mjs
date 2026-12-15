import {nearby, river, bridge} from './monde.mjs';
/*
 * Rendu orthographique original. Toutes les silhouettes sont des faces construites
 * ici ; aucune image, texture, police ou géométrie externe.
 */
const COL={
  prairie:['#899155','#8b9257','#899155','#8a9256','#899156'],
  haut:['#71804c','#737f4d','#74804f','#758251'],
  humide:['#708953','#728b55','#748d57'],
  chemin:['#bc9d68','#c1a473','#c6a978'],
  pierre:['#8e745b','#bd976a','#d2ad78','#e8c590'],
  verger:['#3e623d','#568442','#758e45','#395740'],
  sauvages:['#244a41','#345e44','#48744a','#658644'],
  eau:['#33869a','#31889d','#2d849b','#378a9f']
};
const TAU=Math.PI*2;
const clamp=(x,a,b)=>Math.max(a,Math.min(b,x));
function rand(x,z,n=0){
  let a=(Math.imul(x+983,374761393)^Math.imul(z-13,668265263)^Math.imul(n+47,19349663))|0;
  a=Math.imul(a^(a>>>13),1274126177); return ((a^(a>>>16))>>>0)/4294967296;
}
function altitude(x,z){
  const d=Math.abs(x-river(z));
  const rolling=.093*Math.sin(.82*x+.42*z)+.075*Math.cos(z*.54-x*.25);
  const eastern=Math.max(0,x-(5.10+1.55*Math.sin(.19*z)));
  const western=Math.max(0,-x-12.4+.82*Math.sin(z*.26));
  const back=Math.max(0,-z-7.9-x*.24);
  const terrace=(t,h)=>h*(Math.min(t,1.3)*.51+Math.min(Math.max(0,t-1.3),2.6)*.33+Math.min(Math.max(0,t-3.9),4)*.11);
  let h=rolling+terrace(eastern,1.13)+terrace(western,1.14)+terrace(back,1.29);
  h+=.15*Math.sin(x*.32)*Math.sin(z*.31)*clamp((Math.hypot(x,z)-5)/5,0,1);
  if(d<1.38)return -1.08+rolling*.14;
  if(d<2.95){
    const t=clamp((d-1.88)/.67,0,1),blend=t*t*(3-2*t);
    return -1.08+blend*(h+1.08);
  }
  return h;
}
function walkY(x,z){return Math.abs(x-river(z))<2.48&&bridge(z) ? .18:altitude(x,z);}
export function createView(canvas,g){
  let W=1,H=1,U=19,cx=0,cz=2,night=0,clock=0,dawn=.6,phase='',subject=0;
  let backdrop=null;
  const palette=new Map(),lights=[],glowTextures=new Map();
  const project=(x,z,a=0)=>[W*.50+(x-cx+(z-cz)*.27)*U,H*.49+((z-cz)*.555-(x-cx)*.28-a)*U];
  function color(hex,light=1){
    const L=Math.round(light*20),N=Math.round(night*(1-subject)*24),key=hex+':'+L+':'+N;
    if(palette.has(key))return palette.get(key);
    const v=parseInt(hex.slice(1),16),k=L/20,n=N/24,rr=v>>16,gg=(v>>8)&255,bb=v&255;
    const a=clamp(Math.round(rr*k*(1-.69*n)+3*n),0,255),
    b=clamp(Math.round(gg*k*(1-.49*n)+10*n),0,255),
    c=clamp(Math.round(bb*k*(1-.12*n)+26*n),0,255);
    const css='rgb('+a+','+b+','+c+')';palette.set(key,css);return css;
  }
  function poly(points,c){
    if(!points.length)return;
    g.fillStyle=c;g.beginPath();g.moveTo(points[0][0],points[0][1]);for(let i=1;i<points.length;i++)g.lineTo(points[i][0],points[i][1]);g.closePath();g.fill();
  }
  function face(points,c,k=1){poly(points.map(a=>project(...a)),color(c,k));}
  function edge(points,ink){const pp=points.map(a=>project(...a));g.strokeStyle=ink;g.lineWidth=Math.max(.56,U*.041);g.lineJoin='round';g.beginPath();g.moveTo(...pp[0]);for(let i=1;i<pp.length;i++)g.lineTo(...pp[i]);g.closePath();g.stroke();}
  function outline(points,ink){
    const sorted=points.map(a=>project(...a)).sort(([x,y],[a,b])=>x-a||y-b);
    const cross=(a,b,c)=>(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]);
    const half=seq=>{const out=[];for(const p of seq){while(out.length>1&&cross(out.at(-2),out.at(-1),p)<=0)out.pop();out.push(p);}return out.slice(0,-1);};
    const h=half(sorted).concat(half(sorted.toReversed()));g.strokeStyle=ink;g.lineJoin='round';g.lineWidth=.78;g.beginPath();g.moveTo(...h[0]);for(const p of h.slice(1))g.lineTo(...p);g.closePath();g.stroke();
  }
  function raw(points,c){poly(points.map(a=>project(...a)),c);}
  function line(a,b,c,width=1){g.strokeStyle=c;g.lineWidth=width;g.lineCap='round';g.beginPath();g.moveTo(...a);g.lineTo(...b);g.stroke();}
  function ellipse(x,z,a,r,q,c){const [px,py]=project(x,z,a);g.fillStyle=c;g.beginPath();g.ellipse(px,py,r*U,q*U,-.12,0,TAU);g.fill();}
  function prism(x,z,a,b,d,h,c,o=1){
    const X=x+b*.5,J=x-b*.5,Q=z+d*.5,K=z-d*.5,T=a+h;
    face([[J,Q,a],[X,Q,a],[X,Q,T],[J,Q,T]],c,.85*o);
    face([[J,K,a],[J,Q,a],[J,Q,T],[J,K,T]],c,.64*o);
    face([[J,K,T],[X,K,T],[X,Q,T],[J,Q,T]],c,1.10*o);
  }
  function roof(x,z,a,b,d,r,c,hip=0){
    const l=x-b/2,j=x+b/2,n=z-d/2,m=z+d/2,near=m-hip,far=n+hip;
    face([[x,far,a+r],[l,n,a],[l,m,a],[x,near,a+r]],c,.76);
    face([[j,n,a],[x,far,a+r],[x,near,a+r],[j,m,a]],c,1.09);
    face([[l,m,a],[x,near,a+r],[j,m,a]],c,.89);
    const x2=j-b*.09;
    line(project(x,far,a+r+.012),project(x,near,a+r+.012),color('#d4a976',.83),Math.max(.7,U*.046));
    for(let i=0;i<3;i++){const t=.23+i*.23,v=x+(x2-x)*t;line(project(v,n+.037,a+r*(1-t)*.96),project(v,m-.035,a+r*(1-t)*.96),color(c,.76+i*.03),.65);}
  }
  function shaft(a,b,width,c,lit=1){
    const q=project(...a),r=project(...b);
    line(q,r,color(c,lit*.68),width*U+1);line(q,r,color(c,lit),width*U*.73);
  }
  function isIn(o,margin=4){
    const [x,y]=project(o.x,o.z,altitude(o.x,o.z));
    return x>-U*margin&&x<W+U*margin&&y>-U*(margin+3)&&y<H+U*margin;
  }
  function umbra(x,z,r,reach,a=0){
    const rx=1.34,rz=.52,p=night>.45?'#0c182e61':'#29312755';
    reach*=1-night*.54;
    const pts=[[x-r,z+r*.19],[x+r*.7,z-r*.45],[x+r*.49+reach*rx,z+reach*rz],[x-r*.48+reach*rx,z+r*.42+reach*rz]];
    raw(pts.map(([xx,zz])=>[xx,zz,altitude(xx,zz)+a+.018]),p);
  }
  function glow(x,z,a,r,c='#ffc071'){
    if(night<.13)return;
    lights.push([x,z,a,r,c]);
  }
  function softLight(tone){
    if(glowTextures.has(tone))return glowTextures.get(tone);
    const v=document.createElement('canvas');v.width=v.height=72;
    const c=v.getContext('2d'),d=c.createRadialGradient(36,36,0,36,36,36);
    d.addColorStop(0,tone+'af');d.addColorStop(.24,tone+'74');d.addColorStop(.64,tone+'24');d.addColorStop(1,tone+'00');
    c.fillStyle=d;c.fillRect(0,0,72,72);glowTextures.set(tone,v);return v;
  }
  const lampPosts=[[-.86,4.52],[.94,4.72],[-5.65,6.99],[-3.4,-5.09],[2.93,6.32],[.56,8.1],[4.97,-4.81],[-.65,1.08],[1.60,1.05]];
  function groundLights(s){
    if(night<.115)return;
    const lamp=softLight('#ffbb78'),window=softLight('#fdb674');
    g.save();g.globalCompositeOperation='screen';
    function pool(a,b,r,shade,pulse){
      const xy=project(a,b,altitude(a,b)+.025),x=xy[0],y=xy[1];
      g.globalAlpha=clamp(night*(.55+pulse*.11),0,.68);
      g.drawImage(shade,x-r*U,y-r*U*.41,r*U*2,r*U*.82);
    }
    for(const [x,z] of lampPosts){
      if(!isIn({x,z},2))continue;pool(x,z+.20,.91,lamp,Math.sin(clock*12+x));
    }
    for(const o of fixed){if(isIn(o,3))pool(o.x,o.z+.80,.84,window,.34);}
    for(const o of s.lots){if(o.b&&o.hp>0&&o.k!=='Mur'&&isIn(o,2))pool(o.x,o.z+.71,o.k==='Tour'?.97:.72,window,.26);}
    pool(.04,1.37,1.11,window,0.2);g.restore();
  }
  function windowAt(x,z,a,b=.22,h=.22,shutter=false){
    prism(x,z,a,b+.065,.070,h+.07,'#6c5960');
    prism(x,z+.042,a+.027,b,.029,h,night>.34?'#ffbf6d':'#4c7472');
    if(night>.22){
      const pts=[[x-b/2,z+.065,a+.027],[x+b/2,z+.065,a+.027],[x+b/2,z+.065,a+.027+h],[x-b/2,z+.065,a+.027+h]];
      raw(pts,night>.64?'#ffd18c':'#f1bc73');glow(x,z+.071,a+h*.6,b*1.72,'#ffb96a');
    }
    if(shutter)prism(x+b*.56,z+.048,a,.047,.045,h+.03,'#8a6758');
  }
  function torch(x,z,a,w=.14){
    prism(x,z,a,.074,.074,.64,'#795b51');
    prism(x,z,a+.57,.17,.17,.10,'#4e4e53');
    if(night<.065)return;
    const b=a+.67, flick=Math.sin(clock*10+x*2+z)*.052;
    raw([[x-w,z,b],[x+w,z,b],[x+w*.57,z,b+.17],[x+flick,z,b+.29],[x-w*.44,z,b+.12]],'#fbaa52');
    raw([[x-w*.42,z+.01,b],[x+w*.54,z+.01,b],[x+flick*.4,z+.01,b+.18]],'#fff0a1');
    glow(x,z,b+.11,.61,'#ffb059');
    for(let i=0;i<2;i++){const t=(clock*1.07+i*.47+x*.18+50)%1;const p=project(x+t*.24,z+.04,b+t*.73);g.globalAlpha=(1-t)*night;g.fillStyle='#ffda8b';g.fillRect(p[0],p[1],1.4,1.4);g.globalAlpha=1;}
  }
  function flag(x,z,a,s,c='#ab5264'){
    const top=a+1.1*s;
    shaft([x,z,a],[x,z,top],.07*s,'#775849');
    const flow=(t)=>Math.sin(clock*3.1+x*.41-t*5.7)*.15*s*t;
    const frames=[0,.25,.5,.75,1];
    for(let i=0;i<4;i++){const j=frames[i],k=frames[i+1];
      const p=[x+j*s,z+flow(j),top-.11*s-.095*j*s];
      const q=[x+k*s,z+flow(k),top-.11*s-.095*k*s];
      face([p,q,[q[0],q[1],q[2]-(.35-k*.12)*s],[p[0],p[1],p[2]-(.35-j*.12)*s]],c,1+.12*Math.sin(clock*3-j*5));
    }
  }
  function smoke(x,z,a){
    for(let i=0;i<7;i++){
      const t=(clock*.24+i*.143+x*.059+100)%1;
      const p=project(x+t*.91,z+t*.42,a+t*1.3);
      if(t<.04)continue;
      g.globalAlpha=(1-t)*(.26-night*.07);
      const r=U*(.09+t*.22);
      poly([[p[0]-r,p[1]],[p[0]-r*.43,p[1]-r*.61],[p[0]+r*.52,p[1]-r*.38],[p[0]+r,p[1]+r*.19],[p[0]+r*.26,p[1]+r*.67]],night>.4?'#a1a7be':'#e6d5bd');g.globalAlpha=1;
    }
  }
  const slopeCells=new Map();
  function cell(x,z){
    const key=x*187+z;if(slopeCells.has(key))return slopeCells.get(key);
    const v=[altitude(x,z),altitude(x+1,z),altitude(x+1,z+1),altitude(x,z+1)];
    const mx=x+.5,mz=z+.5,d=Math.abs(mx-river(mz));
    const wave=(Math.sin(x*.31+z*.13)+Math.sin(z*.42-x*.097))*.24+ .49;
    const edge=x>7.23||x<-13.8||z<-10;
    const variant=d<2.37?COL.pierre:d<2.98?COL.humide:edge?COL.haut:COL.prairie;
    const c=variant[edge?1:0];
    const k=clamp(1.0+(v[0]+v[3]-v[1]-v[2])*.115+(v[0]+v[1]-v[2]-v[3])*.088,.86,1.08);
    const value={v,c,k,d};slopeCells.set(key,value);return value;
  }
  function riverPath(left=1.95,right=1.95){
    const path=new Path2D(),z0=Math.floor(cz-H/U*1.35-8),z1=Math.ceil(cz+H/U*1.44+8);
    for(let i=0;i<=Math.ceil((z1-z0)*2);i++){const z=z0+i*.50;const p=project(river(z)-left-.073*Math.sin(z*.71),z,-.47);if(i===0)path.moveTo(...p);else path.lineTo(...p);}
    for(let i=Math.ceil((z1-z0)*2);i>=0;i--){const z=z0+i*.50;path.lineTo(...project(river(z)+right+.073*Math.sin(z*.71),z,-.47));}
    path.closePath();return path;
  }
  // Ces coordonnées sont des choix de composition, pas le résultat d’un semis.
  function samples(nodes){
    return nodes.flatMap(([x,z],i)=>{
      if(i===nodes.length-1)return [[x,z]];
      const [a,b]=nodes[i+1],n=Math.ceil(Math.hypot(a-x,b-z)*2);
      return Array.from({length:n},(_,k)=>[x+(a-x)*k/n,z+(b-z)*k/n]);
    });
  }
  const mainRoad=samples([[.15,1.36],[-.25,2.4],[-.38,4.1],[.21,6.1],[.72,8.17],[.13,10.05],[-.68,12.4],[-.15,14.4],[.88,17.4],[1.3,22]]);
  const limbs=[
    samples([[-13.85,5.8],[-9.8,5.8],[-5.7,5.8],[-4.5,6.25],[-2.9,6.62],[.21,6.1],[2.83,6.00],[4.70,5.29],[6.79,4.96],[10.92,5.41]]),
    samples([[-14.64,-5],[-10.5,-5],[-5.7,-5],[-4.39,-4.05],[-4,-2.5],[-3.18,-.49],[-3.32,1.12],[-2.64,2.21],[-.25,2.4]]),
    samples([[-.25,2.4],[1.91,2.5],[3.32,2.30],[4.98,2.2],[6.63,3.2]]),
    samples([[.13,10.05],[1.60,10.37],[3.12,10.01],[4.74,9.78],[6.24,10.23]]),
  ];
  function pathRibbon(points,half,sc){
    for(let j=0;j<3;j++){
      const side=[1.28,1.10,1.00][j],opacity=[.34,.62,.94][j];
      for(let i=0;i<points.length-1;i++){
        const [x,z]=points[i], [xx,zz]=points[i+1];
        const d=Math.hypot(xx-x,zz-z), unitX=(zz-z)/d,unitZ=-(xx-x)/d;
        if(Math.abs(x-river(z))<2.0||Math.abs(xx-river(zz))<2.0)continue;
        const h=half*side*(.91+.13*Math.sin(i*.88+sc)),h2=half*side*(.91+.13*Math.sin((i+1)*.88+sc));
        const l=[[x+unitX*h,z+unitZ*h],[xx+unitX*h2,zz+unitZ*h2],[xx-unitX*h2,zz-unitZ*h2],[x-unitX*h,z-unitZ*h]];
        g.globalAlpha=opacity;face(l.map(([x,z])=>[x,z,altitude(x,z)+.024+j*.003]),COL.chemin[j],.96+.037*Math.sin(.72*i+sc));g.globalAlpha=1;
      }
    }
  }
  function landStatic(){
    const minZ=Math.floor(cz-H/U*1.05-7),maxZ=Math.ceil(cz+H/U*1.10+7);
    for(let z=minZ;z<=maxZ;z++){
      const zx=(z-cz)*.27, minX=Math.floor(cx-zx-W/U*.5-2),maxX=Math.ceil(cx-zx+W/U*.5+2);
      for(let x=minX;x<=maxX;x++){
        const sy=H*.49+((z-cz)*.555-(x-cx)*.28)*U;if(sy<-U*5||sy>H+U*6)continue;
        const {v,c,k,d}=cell(x,z);
        face([[x,z,v[0]],[x+1,z,v[1]],[x+1,z+1,v[2]],[x,z+1,v[3]]],c,k);
        // Une seule rupture anguleuse sur les affleurements, pas un échiquier dans la prairie.
        if(d>1.64&&d<2.37)
          face([[x,z,v[0]],[x+1,z+1,v[2]],[x,z+1,v[3]]],c,k*.928);
        const q=rand(x,z,4);
        if(d>2.65&&q>.93){
          const sx=x+.36,sz=z+.23,h=altitude(sx,sz)+.026;
          face([[sx,sz,h],[sx+.26,sz-.07,h],[sx+.47,sz+.17,h+.015],[sx+.14,sz+.22,h]],'#adb281',.98);
        }
      }
    }
    pathRibbon(mainRoad,.69,3);
    for(let i=0;i<limbs.length;i++)pathRibbon(limbs[i],i===0?.67:.47,i+4);
    g.save();g.clip(riverPath(1.95,1.95));
    for(let z=minZ;z<maxZ;z++){
      const r0=river(z),r1=river(z+1),a=-.47;
      for(let j=0;j<5;j++){
        const l=-2.08+j*.85,r=l+.872;
        face([[r0+l,z,a],[r0+r,z,a],[r1+r,z+1,a],[r1+l,z+1,a]],night>.5?'#5c797d':COL.eau[j%4],.98+.006*Math.sin(z*.44+j));
      }
    }
    g.restore();
  }
  // Chaque paire pied/crête a été placée sur la carte. La falaise
  // arrière fait cadre, les deux épaulements laissent l'entrée sud ouverte.
  const ledges=[
    {foot:[[-8.3,-13.6],[-6.3,-11.6],[-3.95,-9.9],[-1.88,-11.45],[.28,-10.70],[2.3,-11.55],[4.7,-9.6],[6.8,-8.7],[8.65,-9.35]],
      lip:[[-8.7,-16.2,4.4],[-7.1,-13.7,5.5],[-4.9,-12.21,4.67],[-1.10,-13.8,5.75],[-.45,-10.18,2.4],[2.8,-13.2,5.43],[5.75,-11.12,3.8],[7.5,-10.5,4.42],[9.6,-11.5,5.43]]},
    {foot:[[7.8,-8.9],[7.04,-6.7],[7.56,-4.90],[7.08,-1.62],[7.48,.85],[8.24,2.88],[9.5,3.76]],
      lip:[[11.11,-9.82,5.15],[9.86,-7.12,5.18],[10.63,-5.27,5.50],[8.94,-1.73,3.62],[9.86,.36,4.82],[10.73,2.52,4.40],[12.25,3.71,4.92]]},
    {foot:[[7.80,7.28],[7.12,8.64],[7.39,10.95],[6.89,12.68],[7.84,15.2],[9.29,17.94]],
      lip:[[10.8,7.3,4.11],[9.38,8.43,4.85],[9.97,10.63,4.02],[9.32,13.07,5.47],[10.18,15.21,5.53],[12.4,17.82,5.25]]},
    {foot:[[-14.95,-7.07],[-13.77,-4.83],[-12.6,-3.11],[-12.86,-.93],[-13.7,1.3],[-13.87,3.25]],
      lip:[[-18.5,-7.6,4.62],[-16.4,-5.43,5.05],[-15.46,-3.45,3.6],[-15.86,-.60,4.49],[-16.78,1.36,5.04],[-17.13,3.1,4.31]]}
  ];
  function cliffShelves(){
    for(const {foot,lip} of ledges){
      for(let i=0;i<foot.length-1;i++){
        const [x,z]=foot[i],[u,v]=foot[i+1],t=lip[i],r=lip[i+1];
        const a=[x,z,altitude(x,z)+.015],b=[u,v,altitude(u,v)+.015];
        const lower=(p,q,k)=>[p[0]+(q[0]-p[0])*k,p[1]+(q[1]-p[1])*k,p[2]+(q[2]-p[2])*k+.13];
        const m=lower(a,t,i%2?.37:.55), n=lower(b,r,i%2?.55:.37);
        const ridge=[(a[0]+b[0]+m[0])/3-.13,(a[1]+b[1]+m[1])/3+.28,(m[2]+n[2])*.285];
        const diff=t[0]<a[0]?1:.93, cap=(p,q)=>[p[0]+(p[0]-q[0])*.65,p[1]+(p[1]-q[1])*.83,p[2]-.18];
        face([a,b,ridge],i%3===0?'#80654d':'#9d7c5c',diff);
        face([a,ridge,m],i%2===0?'#b9986f':'#a58566',diff);
        face([ridge,b,n],i%2===0?'#bb986c':'#d6b38a',diff);
        face([ridge,n,t,m],i%2===0?'#ead0a4':'#c4a280',diff);
        face([n,r,t],i%2===0?'#c39d77':'#f0ca9a',diff);
        face([t,r,cap(r,b),cap(t,a)],i%2===0?'#7b8451':'#92935a',.99);
        if(i%2===0)line(project(...a),project(...m),color('#8f755b',.93),.87);
      }
    }
  }
  function riverShoulders(){
    const profile=[[-22,1.1],[-16,1.65],[-12,1.02],[-8,.58],[-6.1,.22],[-4,.15],[-2.7,.72],[.15,1.02],[2.9,.70],[4.42,.22],[7,.16],[8.75,.50],[11.52,1.2],[15.4,.93],[20.65,1.48],[26,1.86]];
    for(const side of [-1,1]){
      function contour(z,h){
        const x=river(z)+side*(1.9+.064*Math.sin(z*.71));
        return [[x,z,-.459],[x+side*.20,z,-.22+h*.17],[x+side*.63,z,h*.69],[x+side*(1.07+h*.30),z,h*.66+.16]];
      }
      for(let i=0;i<profile.length-1;i++){
        const [z,h]=profile[i],[v,j]=profile[i+1];
        if((z>=-6.1&&v<=-4)||(z>=4.42&&v<=7))continue;
        // Subdivision le long du méandre, mais silhouette et hauteurs écrites à la main.
        const n=Math.ceil(v-z);
        for(let l=0;l<n;l++){
          const a=contour(z+(v-z)*l/n,h+(j-h)*l/n),b=contour(z+(v-z)*(l+1)/n,h+(j-h)*(l+1)/n);
          face([a[0],b[0],b[1],a[1]],'#9c8468',side===1?.83:.79);
          face([a[1],b[1],b[2],a[2]],l%3===0?'#d2ad85':'#e2bf8d',side===1?.91:.84);
          face([a[2],b[2],b[3],a[3]],'#b2a072',side===1?.94:.85);
        }
      }
    }
  }
  function waterDetail(){
    const z0=Math.floor(cz-H/U*.98-6), z1=Math.ceil(cz+H/U*1.12+5),a=-.463;
    g.save();g.clip(riverPath());
    for(let z=z0;z<z1;z++){
      const rx=river(z);
      const pulse=.5+.5*Math.sin(clock*1.8-z*.78);
      for(let i=0;i<(night>.45?1:2);i++){
        const u=(clock*.40+rand(z,i,37))%1,zz=z+u, xx=river(zz)+(rand(z,i,2)-.5)*3.16;
        const r=.11+rand(z,i,6)*.64;
        const aa=project(xx,zz,a),bb=project(xx+r,zz+.05,a);
        const ca=night>.45?'#718e91':'#d7e1b5';
        g.globalAlpha=(night>.45?.065:.125+i*.035)*(Math.sin(u*Math.PI)**.62);
        line(aa,bb,ca,.61+i*.17);
      }
      for(const sign of [-1,1]){
        const edge=sign*(1.9+.073*Math.sin(z*.71));
        for(let j=0;j<(night>.45?1:2);j++){
          const t0=.1+j*.43,t1=t0+.18+.04*pulse;
          const xa=river(z+t0)+edge-sign*(.035+.14*rand(z,j,19));
          const xb=river(z+t1)+edge-sign*(.067+.11*Math.sin(clock*2.7+j*.9+z)*.5);
          g.globalAlpha=(.25+.20*pulse)*(1-night*.78);
          line(project(xa,z+t0,a),project(xb,z+t1,a),'#d0e6c6',.72+j*.11);
        }
      }
      if(pulse>(night>.45?.80:.55)){
        const y=z+.50+.10*Math.sin(clock+z),c=river(y);
        for(let j=0;j<(night>.45?1:2);j++){
          const wx=c+.34*Math.cos(z*.75+j)+j*.34,dd=.40+rand(z,j,43)*.45;
          g.globalAlpha=pulse*(.25-night*.20)*(.82+j*.12);
          line(project(wx-dd,y+j*.13,a),project(wx+.17,y+j*.13+.021,a),night>.34?'#759896':'#e1e5c4',j===0?.81:1.04);
        }
        const x=rx-.53+.44*Math.cos(z*.36), width=.35+.44*rand(z,6,9);
        g.globalAlpha=pulse*(.20-night*.18);
        raw([[x,z+.10,a],[x+width,z+.17,a],[x+width*.73,z+.40,a],[x-.12,z+.31,a]],'#a7c7b4');
      }
    }
    // Silhouettes d’arbres réfléchies et cassées en bandes par le courant.
    for(const o of trees){
      if(Math.abs(o.z-cz)>H/U*1.04+4)continue;
      const center=river(o.z),d=o.x-center;
      if(Math.abs(d)<2.28||Math.abs(d)>4.47)continue;
      const side=Math.sign(d),r=o.r,from=side*(1.73-Math.min(.83,(Math.abs(d)-2.27)*.42));
      for(let j=0;j<7;j++){
        const f=j/7,z=o.z-.28+r*f*1.2,x=river(z)+from-side*r*(.13+.59*f)+Math.sin(clock*1.8-f*4)*(.042+.041*f)*r;
        const width=r*(.25+.35*Math.sin(Math.PI*f));
        g.globalAlpha=(1-f)*.23*(1-night*.64);
        raw([[x-width,z,a],[x+width,z+.028,a],[x+width*.79,z+.10,a],[x-width*.90,z+.075,a]],'#2f6470');
      }
    }
    if(night>.28){
      for(const light of [[-5.8,6.99],[-4.8,-5.22],[-7.5,2.38],[-10.33,4.87]]){
        const [x,z]=light,center=river(z),side=Math.sign(x-center);
        for(let i=0;i<5;i++){
          const uz=z+i*.12,w=river(uz)+side*(1.84-i*.11)+Math.sin(clock*3+i*.88)*.073;
          g.globalAlpha=(.28-i*.039)*night;line(project(w-.17,uz,a),project(w+.14,uz+.018,a),'#ffd9a1',.88);
        }
      }
    }
    g.globalAlpha=1;
    g.restore();
  }
  function bakeGround(){
    const rate=clamp(35/U,.88,1.2),bw=Math.ceil(U*39*rate),bh=Math.ceil(U*56*rate);
    const old=[g,W,H,cx,cz,night];const layers=[];
    for(const n of [0,1]){
      const cv=document.createElement('canvas');cv.width=bw;cv.height=bh;
      g=cv.getContext('2d',{alpha:false});g.setTransform(rate,0,0,rate,0,0);
      W=bw/rate;H=bh/rate;cx=0;cz=1;night=n;
      g.fillStyle=color('#8f9b7c');g.fillRect(0,0,W,H);
      landStatic();
      riverShoulders();
      cliffShelves();
      for(const f of fields)field(f);
      for(const o of trees)if(isIn(o))umbra(o.x,o.z,o.r*.46,o.r*(o.type===1?1.54:1.75));
      for(const o of rocks)if(o.r>.6&&isIn(o))umbra(o.x,o.z,o.r*.44,o.r*.83);
      const origin=project(0,0);layers.push({cv,origin,w:W,h:H});
    }
    [g,W,H,cx,cz,night]=old;
    backdrop={layers,u:U};
  }
  function ground(){
    if(!backdrop||Math.abs(backdrop.u-U)>.01)bakeGround();
    const [x,y]=project(0,0),b=backdrop.layers;
    g.drawImage(b[0].cv,x-b[0].origin[0],y-b[0].origin[1],b[0].w,b[0].h);
    if(night>.007){
      g.globalAlpha=night;g.drawImage(b[1].cv,x-b[1].origin[0],y-b[1].origin[1],b[1].w,b[1].h);g.globalAlpha=1;
    }
    waterDetail();
  }
  const rocks=[];const trees=[];const tufts=[];const shrub=[];
  /*
   * Masses composées : l’écran d’arrivée doit lire bord sombre → clairière →
   * donjon, pas une distribution uniforme de petits arbres. Aucun décor
   * structurant n'est placé aléatoirement.
   */
  const groves=[
    [[-7.10,-8.90,1.10,1],[-6.26,-9.95,1.35,1],[-5.20,-9.79,1.12,3],[-4.91,-8.58,1.05,1],[-3.85,-9.72,1.21,0],[-2.78,-10.1,.94,1]],
    [[-6.38,-3.60,1.22,2],[-7.21,-2.64,1.09,2],[-7.37,-1.23,.84,3],[-7.39,.24,.63,2]],
    [[-5.98,7.07,1.30,1],[-6.98,7.92,1.28,1],[-6.08,8.52,1.44,2],[-5.79,9.79,1.25,1],[-7.21,9.31,1.43,1],[-7.67,10.43,1.15,0],[-6.47,11.31,1.40,1],[-5.58,11.49,1.11,2],[-7.85,11.90,1.1,1],[-6.79,13.12,1.30,0],[-5.77,13.40,1.31,1]],
    [[6.37,-7.48,1.25,1],[6.71,-5.97,1.2,1],[6.43,-4.79,.94,1],[6.89,-3.65,1.36,0],[6.41,-2.60,.91,1],[7.08,-.66,1.10,1],[7.18,.78,.99,0]],
    [[6.62,7.23,1.02,1],[7.18,7.71,1.07,3],[6.64,8.30,.90,1],[6.87,9.21,1.29,1],[6.20,11.20,1.26,1],[6.60,12.07,.91,0],[6.05,13.12,1.17,1],[7.43,14.48,1.38,1],[7.15,15.52,1.25,2],[8.08,16.9,1.16,1]],
    [[-12.31,7.41,.94,1],[-13.33,7.19,1.20,1],[-14.29,7.98,1.10,0],[-12.57,8.77,1.30,1],[-13.64,9.44,1.43,2],[-14.76,9.63,1.18,1],[-13.71,11.03,1.42,1],[-14.62,12.37,1.17,0],[-12.63,12.04,.81,2]],
    [[-3.98,14.88,1.16,1],[-5.22,14.58,1.29,1],[-4.94,15.72,1.16,2],[-3.48,16.04,.90,0],[-5.85,16.58,1.11,1],[-4.68,17.62,1.30,1],[-6.04,18.3,1.3,0],[-5.3,19.5,1.44,1]],
    [[-6.72,21.09,1.30,1],[-5.65,21.61,1.28,1],[-7.85,21.9,1.23,0],[-6.4,22.94,1.31,1],[-5.36,23.82,1.08,2],[-7.2,24.7,1.4,1],[-6.20,25.64,1.23,0]],
    [[3.14,19.77,1.16,1],[2.87,21.1,1.06,2],[4.10,21.58,1.40,1],[4.87,22.47,1.28,0],[3.32,23.36,1.35,1],[2.99,24.8,1.04,1],[4.19,25.38,1.24,2]],
    [[4.13,15.45,1.01,2],[5.25,15.98,1.19,1],[4.37,16.71,1.22,1],[5.58,17.51,1.33,0],[4.41,18.64,1.07,1],[6.15,19.13,1.44,2]]
  ];
  groves.flat().forEach(([x,z,r,type],seed)=>trees.push({x,z,r,type,seed}));
  for(const [x,z,r,type] of [
    [-6.4,2.89,.32,1],[-6.18,3.39,.19,2],[-7.15,3.96,.50,2],[-6.87,7.02,.58,1],[-7.15,10.59,.54,0],[-7.13,12.39,.76,1],[-5.53,12.33,.33,1],
    [6.45,6.96,.46,0],[7.29,5.47,.47,1],[8.32,6.47,.89,2],[7.51,10.48,.62,0],[6.49,12.23,.42,1],[7.04,15.87,.63,0],[5.1,14.16,.41,1],
    [5.66,-7.47,.67,2],[6.81,-7.00,.87,2],[5.47,-8.17,1.25,1],[-5.58,-10.4,.50,0],[-3.71,-9.67,.43,0],[2.14,-8.79,.46,2],[-13.22,1.08,.75,2],[-12.67,3.04,.51,1],[-13.66,10.36,.74,2],[-7.31,17.1,1.01,2],[-6.65,18.3,.92,1],[-7.13,20.44,.94,0],[-5.44,20.91,.54,1],[2.62,18.98,.49,0],[3.66,19.50,.72,2],
  ])rocks.push({x,z,r,type});
  for(const [x,z,r] of [[-5.4,2.72,.38],[-4.88,6.36,.33],[-3.75,7.4,.27],[-1.43,4.21,.25],[.64,4.35,.20],[1.38,7.35,.19],[2.5,6.62,.31],[4.89,6.25,.25],[6.53,4.15,.27],[-2.64,10.8,.26],[-1.38,12.5,.30],[4.53,11.61,.26],[3.22,13.07,.22],[-4.23,-4.69,.28],[4.43,-3.04,.31],[-5.81,-5.65,.32],[-12.14,6.73,.27]])tufts.push({x,z,r,bloom:true});
  for(const z of [-8.7,-7.9,-6.95,-3.84,-2.17,.23,1.4,2.84,3.84,8.04,8.78,10.22,11.09,11.53,13.04,14.65,15.3]){
    for(const side of [-1,1])tufts.push({x:river(z)+side*2.33,z,r:.25,reed:true});
  }
  for(const [x,z,r] of [[-6.97,2.14,.77],[-5.13,10.66,.59],[-4.93,12.67,.76],[5.61,8.31,.66],[5.97,11.3,.55],[6.04,13.14,.61],[3.91,-7.6,.59],[-5.61,-6.78,.76],[5.8,-2.65,.68],[-11.87,8.7,.68]])shrub.push({x,z,r,seed:Math.round((z+30)*5)});
  function rock(o){
    const {x,z,r,type=0}=o,a=altitude(x,z);let v=[],t=[];
    for(let i=0;i<7;i++){const ct=i/7*TAU+.21,xq=Math.cos(ct),zq=Math.sin(ct);
      v.push([x+xq*r,z+zq*r*(.61+type*.10),a-.13]);t.push([x+xq*r*(.60+(i%2)*.13)+r*.14,z+zq*r*.49-r*.07,a+r*(.60+(i%3)*.10)]);
    }
    for(let i=0;i<7;i++)face([v[i],v[(i+1)%7],t[(i+1)%7],t[i]],'#91867b',.64+i*.074);
    face(t,COL.pierre[(type+1)%4],1.12);
    if(r>.55){face([t[2],t[3],[x+r*.1,z+.13*r,a+r*.81],t[1]],'#c4b498',.82);}
  }
  function canopy(x,z,a,r,colors,seed){
    const points=Array.from({length:7},(_,i)=>{const t=i*TAU/7;return [x+Math.cos(t)*r*(.83+.18*rand(seed,i)),z+Math.sin(t)*r*.69,a-.17*r+Math.sin(t*2)*.1*r];});
    const top=[x-r*.13,z-r*.18,a+r*.61];
    for(let i=0;i<7;i++)face([points[i],points[(i+1)%7],top],colors[i%colors.length],.81+i*.044);
    if(r>.49)outline([...points,top],night>.5?'#17394398':'#374e368d');
  }
  function tree(o){
    const{x,z,r,type,seed}=o,a=altitude(x,z);const trunk=r*(type===1?1.06:.84), sway=Math.sin(clock*1.8+seed)*r*.038;
    shaft([x,z,a],[x+r*.09,z-r*.09,a+trunk],r*.14,'#745447');
    if(type===4){
      for(const [x0,z0,k] of [[-.39,-.08,.67],[.34,0,.69],[.01,-.36,.74]]){
        shaft([x,z,a+trunk*.64],[x+x0*r,z+z0*r,a+trunk],.07*r,'#775f4d');
        canopy(x+x0*r+sway,z+z0*r,a+trunk*1.06,r*k,['#78958a','#6e907e','#92aa8f','#5b857c'],seed+k*93);
        for(let i=0;i<2;i++){
          const u=r*(i*.21-.2);
          face([[x+x0*r+u,z+z0*r,a+trunk*1.01],[x+x0*r+u+.14*r,z+z0*r,a+trunk],[x+x0*r+u+.16*sway,z+z0*r+r*.13,a+trunk*.47]],'#75917f',.95);
        }
      }
    }else if(type===0||type===3){
      const count=type===0?3:2;
      for(let j=0;j<count;j++){
        const h=a+r*(.46+j*.41),q=r*(.70-j*.13);
        const v=Array.from({length:6},(_,i)=>[x+Math.cos(i*TAU/6)*q,z+Math.sin(i*TAU/6)*q,h]);
        for(let i=0;i<6;i++)face([v[i],v[(i+1)%6],[x+sway+j*r*.035,z-.08*r,h+r*.68]],COL.sauvages[(i+j+type)%4],.82+i*.062);
      }
    }else{
      const tones=type===2?['#a59a57','#a5aa63','#b4ae68','#899457']:COL.verger;
      canopy(x-r*.31,z+r*.04,a+trunk*.80,r*.58,tones,seed);
      canopy(x+r*.29+sway,z+.05*r,a+trunk*.94,r*.65,tones,seed+7);
      canopy(x+sway,z-r*.18,a+trunk*1.12,r*.67,tones,seed+3);
      if(type===1)canopy(x+r*.09+sway,z-r*.12,a+trunk*1.42,r*.52,tones,seed+18);
    }
  }
  function herb(o){
    const ax=o.x,az=o.z,r=o.r,h=altitude(ax,az)+.014,n=o.reed?6:4,c=o.reed?'#c3ba73':'#a6ab72';
    for(let i=0;i<n;i++){const a=i*TAU/n,l=r*(.30+rand(Math.round(ax*16),i)*.76);
      const x=ax+Math.cos(a)*r*.46+Math.sin(clock*3+ax)*.029,z=az+Math.sin(a)*r*.26;
      face([[ax-.024,az,h],[ax+.034,az+.016,h],[x,z,h+l]],c,.82+i*.07);
      if(o.bloom&&i%2===0){
        const t=project(x,z,h+l),d=Math.max(.85,r*U*.176);
        poly([[t[0]-d,t[1]],[t[0],t[1]-d],[t[0]+d,t[1]],[t[0],t[1]+d*.65]],color(i===2?'#e7ae89':'#f3d9a1',1.14));
      }
    }
  }
  const fields=[
    [-4.18,8.60,2.30,2.18,0],[3.58,8.34,2.45,3.10,1],[5.34,8.84,1.35,2.48,2],
    [4.23,-6.3,2.08,1.92,1],[-5.01,-4.86,1.77,1.57,2],[2.43,12.11,1.87,2.2,0],
    [4.4,12.42,1.54,1.78,2],[-13.63,4.40,1.97,1.56,0]
  ];
  function field(f){
    const [x,z,w,d,k]=f,o=altitude(x,z);
    const p=(j,l,a=.018)=>[j,l,altitude(j,l)+a];
    face([p(x-w/2,z-d/2),p(x+w/2,z-d/2),p(x+w/2,z+d/2),p(x-w/2,z+d/2)],['#93835f','#9f8563','#897c62'][k],.99);
    for(let i=0;i<7;i++){
      const j=x-w/2+(i+.52)*w/7;
      face([p(j-.045,z-d/2+.03),p(j+.084,z-d/2+.03),p(j+.099,z+d/2-.06),p(j-.04,z+d/2-.05)],'#c0a472',.88);
      for(let k2=0;k2<4;k2++){
        const zz=z-d/2+d*(k2+.60)/4;
        herb({x:j+.008,z:zz,r:k===1?.26:.20});
      }
    }
  }
  function bridgeModel(z){
    const x=river(z),height=.18;
    for(const j of [-2.20,-.77,.77,2.20])for(const q of [-1,1])shaft([x+j,z+q*.7,-.78],[x+j,z+q*.7,.54],.15,'#795751');
    for(let i=-7;i<=7;i++){
      const xx=x+i*.345;
      prism(xx,z,height-.1,.327,1.72,.120,i%4===0?'#ac8663':'#c3a476');
      line(project(xx-.09,z+.72,height+.026),project(xx+.035,z-.74,height+.026),color('#775b50',.84),.55);
    }
    for(const side of [-1,1])for(const h of [.31,.59])shaft([x-2.48,z+side*.82,h],[x+2.48,z+side*.82,h],.09,'#826153');
  }
  function skiff(o){
    const{x,z}=o,a=-.445+Math.sin(clock*1.6)*.025;
    const rx=Math.sin(clock*.91)*.066;
    const v=[[x-.42,z-.16,a+.05],[x+.38,z-.21,a+.05],[x+.66,z,a+.04],[x+.38,z+.23,a+.04],[x-.42,z+.25,a+.05],[x-.61,z+.04,a+.05]];
    const k=v.map((p,i)=>[p[0],p[1]+rx,p[2]+.115+(i%3)*.008]);
    for(let i=0;i<6;i++)face([v[i],v[(i+1)%6],k[(i+1)%6],k[i]],'#a57357',.98);
    face(k,'#715852',.85);
    for(const j of [-.22,.19])face([[x+j,z-.21+rx,a+.18],[x+j+.12,z-.19+rx,a+.18],[x+j+.12,z+.19+rx,a+.17],[x+j,z+.22+rx,a+.17]],'#c5a977');
    shaft([x-.20,z+.22,a+.20],[x+.49,z-.25,a+.17],.049,'#bc9b72');
    line(project(x-.77,z+.24,a+.02),project(x-.33,z+.34,a+.02),night>.45?'#9cc9d8b8':'#d6dbbdb8',.8);
  }
  function hedge(x,z,len){
    for(let i=0;i<len;i++){
      const a=x+i*.32,b=z+.075*Math.sin(i),y=altitude(a,b);
      canopy(a,b,y+.14,.26,['#5c7955','#6a8a59','#8a995e'],i+15);
      if(i%4===0)shaft([a,b,y],[a,b,y+.38],.06,'#867058');
    }
  }
  function house(o){
    const{x,z}=o,a=altitude(x,z),t=o.variant??0,scale=o.scale??1,wide=o.k==='Caserne';
    const b=(wide?1.98:[1.38,1.48,1.57,1.31][t%4])*scale,d=(wide?1.48:1.04+t%2*.18)*scale;
    const h=(wide?1.27:1.10+t%3*.12)*scale, front=z+d/2+.011;
    const wall=['#d4b68f','#c4c0a3','#dfb28f','#b7bf95'][t%4];
    const tiles=wide?'#4c7887':['#ad6047','#38868d','#8a535f','#bd8050'][t%4];
    prism(x,z,a-.12,b+.17,d+.13,.34*scale,'#a39483');
    prism(x,z,a+.04,b,d,h,wall);
    prism(x,z,a+h*.68,b+.025,d+.035,.075*scale,'#9b795e');
    roof(x,z,a+h+.02,b+.23,d+.25,(wide?.64:.58+t%2*.16)*scale,tiles,t%3===0?.12:.29*scale);
    prism(x-b*.12,front,a+.061,.28*scale,.065,.64*scale,'#624d4d');
    prism(x-b*.13,front+.042,a+.02,.44*scale,.28,.112*scale,'#a99a85');
    windowAt(x+b*.18,front,a+.65*scale,.22*scale,.26*scale,true);
    if(wide||t%2)windowAt(x-b*.31,front,a+.70*scale,.168*scale,.22*scale);
    for(const side of [-1,1]){
      prism(x+side*(b*.46),front,a+.06,.077*scale,.060,h*.98,'#8e6e5d');
      if(t%2===0)shaft([x+side*b*.28,front,a+h*.65],[x+side*b*.43,front,a+h*.90],.047,'#a47968');
    }
    const xx=x-b*.26,zz=z-d*.19;
    if(t!==3){prism(xx,zz,a+h+.37*scale,.23,.22,.52*scale,'#a58c77');prism(xx,zz,a+h+.84*scale,.29,.26,.092,'#8e776e');smoke(xx,zz,a+h+.94*scale);}
    if(wide){
      flag(x+.62,z+.55,a+h+.15,1.08,'#638294');
      torch(x-b*.64,z+d*.52,a+.04);
      for(let i=0;i<3;i++){prism(x+b*.64,z-d*.27+i*.21,a,.25,.16,.28,'#a68a61');}
      for(let i=0;i<4;i++)prism(x-.42+i*.27,front+.23,a+.29,.20,.30,.080,'#af956c');
    }else if(t%2===0){torch(x+b*.54,front+.13,a);}
    if(t%4===2||t%4===3){
      // Auvent de la halle / du sellier, monté en bandes alternées sur deux perches.
      const wx=x+b*.20;
      for(const i of [-1,1])shaft([wx+i*.39,front+.45,a],[wx+i*.39,front+.45,a+.83],.047,'#796354');
      for(let i=0;i<5;i++){const u=wx-.45+i*.181;
        face([[u,front+.04,a+1.01],[u+.18,front+.04,a+1.01],[u+.18,front+.52,a+.81],[u,front+.52,a+.81]],i%2===0?'#ead6a8':'#a66c68',1.04);
        face([[u,front+.52,a+.81],[u+.18,front+.52,a+.81],[u+.17,front+.53,a+.74],[u+.02,front+.53,a+.74]],i%2===0?'#d9c198':'#986064',.93);
      }
      prism(wx,front+.43,a+.29,.48,.225,.083,'#b39870');
    } else{
      for(let i=0;i<2;i++)prism(x+b*.67,front-.22+i*.19,a+.028,.24,.21,.23,'#a68a64');
    }
  }
  function tower(o){
    const{x,z}=o,a=altitude(x,z),h=2.14;
    prism(x,z,a-.1,1.22,1.19,.33,'#a0948b');
    prism(x,z,a+.19,1.02,1.0,1.53,'#bcc2a8');
    for(let i=0;i<4;i++){prism(x-.45,z+.504,a+.29+i*.32,.16,.07,.095,'#dac0a0');prism(x+.44,z+.50,a+.45+i*.31,.17,.07,.091,'#9e9a87');}
    prism(x,z,a+1.57,1.23,1.22,.21,'#8aaba4');
    prism(x,z,a+1.76,1.36,1.30,.16,'#aeaa90');
    for(let j=0;j<3;j++){prism(x+(j-1)*.43,z+.63,a+1.88,.27,.15,.28,'#d7caa8');prism(x-.64,z+(j-1)*.43,a+1.88,.17,.25,.28,'#b4b395');}
    windowAt(x+.03,z+.506,a+.91,.16,.28);
    flag(x+.44,z-.28,a+2.01,.92,'#a55b6a');
    torch(x-.46,z+.43,a+1.95,.13);
  }
  function wall(o){
    const {x,z}=o,a=altitude(x,z),b=o.w??1.89;
    prism(x,z,a-.11,b+.16,.52,.34,'#a39182');
    prism(x,z,a+.16,b,.48,.54,'#b7b79c');
    prism(x,z,a+.68,b+.04,.52,.13,'#c7c7a8');
    const k=Math.max(2,Math.floor(b/.47));
    for(let i=0;i<k;i++){const j=x-b/2+(i+.50)*b/k;prism(j,z,a+.79,b/k*.58,.56,.27,'#c8c0a0');}
    for(let i=0;i<k+1;i++){const j=x-b/2+i*b/k;prism(j,z+.252,a+.34+(i%2)*.18,.16,.02,.065,'#a39d8b');}
  }
  function castle(){
    // Maison haute des peseurs : nef salinière et deux portes crénelées asymétriques.
    const a=altitude(0,0),b=a+.17,f=.96;
    prism(0,0,a-.20,4.0,2.38,.42,'#9b7955');
    prism(0,-.07,b,2.90,1.93,1.53,'#d7ad72');
    roof(0,-.10,b+1.53,3.18,2.19,1.28,'#276a76',.32);
    face([[-1.28,f,b+.18],[1.28,f,b+.18],[1.28,f,b+1.36],[-1.28,f,b+1.36]],'#8b6451',.98);
    for(const x of [-.88,0,.88]){
      const ar=[[x-.30,1.01,b+.14],[x+.30,1.01,b+.14],[x+.30,1.01,b+.77],[x+.20,1.01,b+1.05],[x,1.01,b+1.16],[x-.20,1.01,b+1.05],[x-.30,1.01,b+.77]];
      face(ar,night>.46?'#e59253':'#453f42',.97);edge(ar,color('#503a37',.91));
      if(night>.35)glow(x,1.06,b+.64,.27,'#fdb67c');
    }
    for(const x of [-1.32,-.44,.44,1.32]){
      prism(x,1.08,b,.19,.37,1.32,'#dfba83');
      prism(x,1.10,b+1.22,.25,.40,.16,'#f0ca93');
    }
    for(let i=0;i<3;i++)prism(0,1.15+i*.16,b-.044*i-.09,2.62+i*.14,.25,.105,'#c9a477');
    for(const side of [-1,1]){
      const x=side*1.58,z=side<0?.21:.50,H=side<0?2.36:1.97;
      prism(x,z,a-.12,.92,1.06,H,'#d8b27d');
      prism(x,z,a+H-.20,1.10,1.26,.19,'#9f785c');
      prism(x,z,a+H-.055,1.12,1.27,.12,'#edc78d');
      for(const v of [-1,1]){prism(x+v*.39,z+.51,a+H+.03,.29,.26,.25,'#d6a86f');prism(x+v*.39,z-.47,a+H+.03,.29,.26,.25,'#e5bc7e');}
      windowAt(x,z+.546,a+H-1,.16,.29,true);flag(x-.19,z-.36,a+H+.14,.9,side<0?'#ab5750':'#337b76');
    }
    flag(.04,-.24,a+2.86,1.01,'#b45441');
  }
  function patchLot(o,s){
    const{x,z,k}=o,a=altitude(x,z);
    if(!o.b){
      const on=nearby(s)===o, r=on?.66:.51;
      ellipse(x,z,a+.021,r,r*.49,on?'#ffc66fbf':'#e0c397a6');
      prism(x,z,a+.016,.84,.82,.075,on?'#e6b781':'#a48f73');
      const p=project(x,z,a+.118); g.save();g.translate(...p);
      const q=on?U*.25:U*.21;g.lineWidth=on?1.55:1.27;g.strokeStyle=night>.5?'#eac48f':'#ede0b0';g.fillStyle=g.strokeStyle;
      g.beginPath();
      if(k==='Maison'){g.moveTo(-q,-1);g.lineTo(0,-q*.74);g.lineTo(q,-1);g.lineTo(q*.69,-1);g.lineTo(q*.69,q*.72);g.lineTo(-q*.66,q*.72);g.lineTo(-q*.66,-1);}
      else if(k==='Mur'){g.rect(-q,-q*.42,q*2,q*.85);g.moveTo(-q,-q*.42);g.lineTo(-q,-q*.75);g.moveTo(0,-q*.42);g.lineTo(0,-q*.75);g.moveTo(q,-q*.42);g.lineTo(q,-q*.75);}
      else if(k==='Caserne'){g.moveTo(-q*.55,q*.75);g.lineTo(-q*.55,-q*.75);g.lineTo(q,-q*.61);g.lineTo(q*.61,-q*.09);g.lineTo(-q*.55,-q*.18);}
      else{g.rect(-q*.58,-q*.58,q*1.16,q*1.23);g.moveTo(-q*.62,-q*.6);g.lineTo(-q*.79,-q*.9);g.lineTo(q*.79,-q*.9);g.lineTo(q*.62,-q*.6);}
      g.stroke();g.restore();return;
    }
    if(!o.hp){
      for(let j=0;j<8;j++){const v={x:x+(rand(j*7,8)-.5)*1.32,z:z+(rand(j*3,3)-.5)*.8,r:.13+rand(j,11)*.19,type:j%3};rock(v);}
      smoke(x,z,a+.25);return;
    }
    if(k==='Tour')tower(o);
    else if(k==='Mur')wall(o);
    else house({...o,variant:Math.abs(Math.round(x*13+z*2))%4});
    if(o.visualHit>0){
      const [x0,y0]=project(x,z,a+.48);g.globalAlpha=o.visualHit*1.25;
      line([x0-6,y0+1],[x0+6,y0-7],'#ffe0a6',1.8);g.globalAlpha=1;
    }
  }
  const homesteads=[[-3.35,-2.65,0,1.0],[-2.99,-4.23,1,.76],[-1.31,-2.52,3,.74],[2.27,-1.75,2,.95],[4.55,-1.72,0,.90],[5.89,.86,1,.91],[-5.76,.17,2,.79],[-12.68,6.55,3,.86]];
  const fixed=homesteads.map(([x,z,variant,scale])=>({x,z,variant,scale}));
  function mill(o){
    const{x,z}=o,a=altitude(x,z);
    prism(x,z,a-.10,.94,.87,1.48,'#d6c296');
    roof(x,z,a+1.38,1.14,.99,.54,'#805867',.42);
    windowAt(x+.17,z+.449,a+.60,.16,.20);
    const [px,py]=project(x-.07,z+.60,a+1.36),t=clock*(night>.7?.39:.70);
    for(let j=0;j<4;j++){
      const c=t+j*TAU/4,dx=Math.cos(c),dy=Math.sin(c),s=U*.93;
      poly([[px,py],[px+dx*s,py+dy*s],[px+dx*s+dy*.2*U,py+dy*s-dx*.2*U],[px+dx*.32*U+dy*.18*U,py+dy*.32*U-dx*.18*U]],color('#dbcfaa',.84));
      line([px,py],[px+dx*s,py+dy*s],color('#7c6558'),1.15);
    }
  }
  function transform(x,z,y,f){
    const sn=Math.sin(f),cs=Math.cos(f);
    return (lx,lz,ly)=>[x+lx*cs+lz*sn,z-lx*sn+lz*cs,y+ly];
  }
  function model(p,verts,c,k=1){face(verts.map(a=>p(...a)),c,k);}
  function block(p,x,z,a,w,d,h,c){
    const b=w/2,j=d/2,u=a+h;
    const v=[
      p(x-b,z-j,a),p(x+b,z-j,a),p(x+b,z+j,a),p(x-b,z+j,a),
      p(x-b,z-j,u),p(x+b,z-j,u),p(x+b,z+j,u),p(x-b,z+j,u)
    ];
    const sides=[[0,1,5,4,.72],[1,2,6,5,.82],[2,3,7,6,.86],[3,0,4,7,.68]];
    const drawn=[];
    for(const [a,b,c0,d,f] of sides){
      const o=v[a],q=v[b],cross=(q[0]-o[0])*(-.70)-(q[1]-o[1])*(-.38);
      if(cross>0)drawn.push({pts:[v[a],v[b],v[c0],v[d]],k:f,dep:o[1]+q[1]-.55*(o[0]+q[0])});
    }
    drawn.sort((a,b)=>a.dep-b.dep);for(const l of drawn)face(l.pts,c,l.k);
    face([v[4],v[5],v[6],v[7]],c,1.08);
  }
  function mount(o){
    subject=.71;
    const a=walkY(o.x,o.z),moving=o.moving||0,phase=o.walk||0,turn=o.face||0,
      lift=Math.abs(Math.sin(phase))*moving*.052, p=transform(o.x,o.z,a+lift,turn);
    ellipse(o.x,o.z,a+.008,.55,.18,night>.43?'#112e306e':'#58634d66');
    let legs=[];
    for(let i=0;i<4;i++){
      const side=i%2?1:-1,z=i<2?.33:-.36,x=side*.19,q=Math.sin(phase+(i===0||i===3?0:Math.PI))*moving;
      const hip=p(x,z,.51),knee=p(x+side*.014,z+.20*q,.24+Math.max(0,q)*.10);
      const hoof=p(x+side*.036,z+.32*q,.043+Math.max(0,q)*.11);
      legs.push({hip,knee,hoof,dep:hoof[1]-.49*hoof[0],far:x<0});
    }
    legs.sort((a,b)=>a.dep-b.dep);
    for(const q of legs){
      shaft(q.hip,q.knee,.13,q.far?'#73504d':'#956450');
      shaft(q.knee,q.hoof,.101,q.far?'#5e433f':'#754e47');
      shaft(q.hoof,[q.hoof[0]+.018,q.hoof[1]+.045,q.hoof[2]-.004],.111,'#52434a');
    }
    const coat='#533e3a',cream='#f7d092',navy='#1a7281';
    block(p,0,-.08,.40,.56,1.02,.37,coat);
    model(p,[[-.27,.33,.51],[0,.60,.48],[.27,.33,.51],[.22,.58,.77],[-.18,.54,.79]],coat,.94);
    model(p,[[.27,.33,.50],[.23,.57,.70],[.15,.62,1.01],[-.02,.42,.90],[.05,.24,.70]],'#c18357',1.06);
    block(p,0,.57,.75,.32,.50,.29,'#8c5a51');
    block(p,0,.80,.71,.30,.23,.21,'#c08b68');
    model(p,[[-.115,.824,.897],[-.071,.914,.88],[.059,.910,.88],[.115,.829,.894],[.065,.651,1.043]],cream,.92);
    for(const j of [-1,1]){
      model(p,[[j*.094,.44,.966],[j*.17,.46,1.025],[j*.148,.46,1.21],[j*.065,.56,1.013]],'#b67c53',1.1);
      const eye=p(j*.16,.69,.935);ellipse(eye[0],eye[1],eye[2],.039,.042,'#292835');
      shaft(p(j*.15,.74,.777),p(j*.16,.55,.858),.037,'#5d403d');
    }
    model(p,[[-.02,.41,.92],[0,.52,1.045],[-.129,.385,1.023],[-.19,.26,.671],[-.069,.18,.740]],'#6d4948');
    const tw=Math.sin(clock*4.4)*.13-moving*.11;
    model(p,[[-.092,-.54,.70],[.053,-.57,.70],[tw-.073,-.95,.36],[tw-.03,-1.03,.22],[tw+.104,-.87,.52]],'#704b4a');
    // La selle et l'étoffe encadrent la monture sombre; le cavalier ne change pas d’échelle.
    block(p,0,-.14,.704,.59,.48,.073,'#dac07c');
    model(p,[[-.303,-.35,.72],[-.303,.094,.72],[-.289,.14,.53],[-.289,-.34,.53]],navy);
    model(p,[[.303,-.35,.72],[.303,.094,.72],[.289,.14,.53],[.289,-.34,.53]],navy);
    const atk=o.visualAttack||0;
    for(const i of [-1,1]){
      shaft(p(i*.134,-.16,.981),p(i*.276,-.06,.79),.126,'#28465e');
      shaft(p(i*.276,-.06,.79),p(i*.24,.13,.62),.095,'#44394b');
    }
    block(p,0,-.11,.76,.32,.29,.43,navy);
    const lean=-.06*atk;
    block(p,0,-.035+lean,1.15,.225,.22,.23,'#e8b589');
    // Trois pointes de la couronne et un ruban clair bordent la tête sur fond nocturne.
    block(p,0,-.039+lean,1.333,.27,.25,.085,'#f3c675');
    for(let i=-1;i<=1;i++)model(p,[[i*.084-.039,.082+lean,1.408],[i*.084+.042,.082+lean,1.408],[i*.084,.077+lean,1.503+(i===0?.025:0)]],'#ffd88a',1.1);
    shaft(p(-.14,-.024,1.118),p(-.22,.28,.84),.094,'#4e8a92');
    shaft(p(-.22,.28,.84),p(-.145,.55,.85),.063,'#ebc392');
    const ha=p(.16,-.02,1.11),el=p(.26+atk*.29,.16+atk*.31,.91+atk*.25);
    shaft(ha,el,.112,'#53868d');
    shaft(el,p(.51+atk*.35,.27+atk*.45,.8+atk*.31),.057,'#f7d8a6');
    const c='#ba334c';
    function cloak(t,edge){
      const wave=(Math.sin(clock*5-t*5)*(.055+moving*.11)+Math.sin(clock*2-t*3)*.06)*t;
      return [(edge*.125*(1+t*.68)+wave),-.22-t*(.42+.47*moving+.15*atk),1.146-t*(.48-.24*moving)+Math.sin(t*5+clock*5)*t*.065];
    }
    for(let i=3;i>=0;i--){
      const t=i/4,n=(i+1)/4;
      model(p,[cloak(t,-1),cloak(t,1),cloak(n,1),cloak(n,-1)],c,.90+i%2*.18);
      const q=p(...cloak(t,1)),v=p(...cloak(n,1));line(project(...q),project(...v),color('#eaa77f',1.06),1.04);
    }
    // Étendard court sur l’arrière de la selle, indépendant de la cape.
    shaft(p(-.23,-.38,.67),p(-.22,-.39,1.69),.038,'#80614c',1.16);
    for(let i=0;i<4;i++){
      const b=i/4,n=(i+1)/4;
      const pennant=(f,low)=>p(-.22+Math.sin(clock*5.2-f*5)*f*.105,-.40-f*.43,1.68-f*.047+(low?-.24*(1-f*.68):0));
      face([pennant(b,false),pennant(n,false),pennant(n,true),pennant(b,true)],i%2===0?'#ecc871':'#c84c4c',1.06);
    }
    // Une courte lueur d’identification, pas un marqueur flottant permanent.
    if(night>.45)glow(o.x,o.z,a+.12,.63,'#edc580');
    subject=0;
  }
  const people=[[-5.7,-.38,-4.06,-.12,0],[-1.85,-.91,-2.62,1.47,1],[2.43,-1.58,4.63,.66,2],[4.54,8.35,2.50,7.77,3],[-.95,6.32,-3.15,8.12,1],[-3.63,-3.25,-2.54,-5.43,0],[6.06,5.25,5.45,3.85,2]];
  const herd=[[-4.34,9.54,.68,0],[-5.33,9.96,.79,1],[5.34,7.48,.46,2],[6.18,7.68,.46,3],[2.76,-4.28,.44,2]];
  function peopleNow(){
    return people.map(([a,b,c,d,k],i)=>{
      const s=.5+.5*Math.sin(clock*(.50+i*.035)+i*.81),t=s*s*(3-2*s);
      const x=a+(c-a)*t,z=b+(d-b)*t,dr=Math.cos(clock*(.50+i*.035)+i*.81)>0?1:-1;
      return {x,z,face:Math.atan2((c-a)*dr,(d-b)*dr),k,i};
    });
  }
  function resident(o){
    const a=altitude(o.x,o.z),p=transform(o.x,o.z,a,o.face),each=Math.sin(clock*9+o.i*1.7),d=.108;
    const cloth=['#bf766a','#889c74','#6a8e8d','#bb9b64'][o.k];
    ellipse(o.x,o.z,a+.008,.20,.068,'#222e303f');
    for(const j of [-1,1])shaft(p(j*.076,0,.26),p(j*.081,each*j*.095,.05),.064,'#67594f');
    block(p,0,.010,.20,.27,.20,.24,cloth);
    block(p,0,.042,.431,.165,.14,.138,'#dbc08e');
    block(p,0,.042,.558,.205,.17,.061,o.k%2?'#965d5d':'#c3ab73');
    shaft(p(.125,.036,.398),p(.188,.17,.254+each*.036),.062,cloth);
    if(o.k%2)block(p,.177,.155,.228+each*.03,.163,.17,.151,'#b89361');
  }
  function farmNow(){
    return herd.map(([x,z,r,k],i)=>({x:x+Math.sin(clock*.51+i)*.40,z:z+Math.cos(clock*.60+i)*.29,r,k,i,face:Math.atan2(Math.cos(clock*.51+i),-Math.sin(clock*.60+i))}));
  }
  function fauna(o){
    const a=altitude(o.x,o.z),p=transform(o.x,o.z,a,o.face),q=o.r,k=o.k;
    if(k<2){
      for(const i of [-1,1])for(const j of [-1,1])shaft(p(i*.15*q,j*.28*q,.18*q),p(i*.16*q,j*.29*q+Math.sin(clock*8+i+j)*.04,.01),.070,'#655350');
      block(p,0,-.041,.14*q,.49*q,.68*q,.32*q,'#d7c8aa');block(p,0,.315*q,.12*q,.24*q,.26*q,.24*q,'#645658');
    }else{
      block(p,0,-.04,.04,.17,.25,.18,k===2?'#bc7a56':'#d5bb8c');
      block(p,0,.10,.176,.10,.10,.11,'#ccab77');
      model(p,[[.056,.13,.216],[-.06,.13,.216],[0,.25,.225]],'#dab16c',1);
    }
  }
  function fighter(o,friend=false,dead=0){
    const p0=altitude(o.x,o.z),attack=o.visualAttack||0,bob=Math.abs(Math.sin(clock*12+o.x))* .036;
    if(dead>0){
      const a=1-dead;g.globalAlpha=Math.max(0,(1-a)*.8);
      const c=friend?'#85b9bd':o.heavy?'#ae759b':'#c57e75';
      const p=transform(o.x,o.z,p0,o.face||0);
      model(p,[[-.25,-.11,.064],[.25,-.065,.084],[.27,.37,.056],[-.13,.45,.041]],c,.79);
      model(p,[[-.10,.32,.060],[.20,.32,.068],[.18,.59,.04],[-.13,.52,.056]],'#52636f');
      g.globalAlpha=1;return;
    }
    subject=friend?.38:.66;
    const a=p0+bob,p=transform(o.x,o.z,a,o.face||0),w=o.heavy?.51:friend?.34:.32,
      leg=Math.sin(clock*12+o.x)*.13, skin=o.hit>0?'#ffe6b8':friend?'#83b1c1':o.heavy?'#d4977f':'#e29a70';
    ellipse(o.x,o.z,p0+.01,w*.74,w*.22,'#1a283c6b');
    for(const i of [-1,1])shaft(p(i*w*.27,-.02,.27),p(i*w*.27,leg*i,.04),o.heavy?.13:.078,friend?'#426879':'#513d5f');
    block(p,0,-attack*.07,.23,w,.25,o.heavy?.44:.30,skin);
    block(p,0,.04,.51+(o.heavy?.15:.0),o.heavy?.305:.214,.20,.23,friend?'#466d83':o.heavy?'#74444a':'#74535c');
    model(p,[[-.092,.15,.65],[.095,.15,.65],[.070,.18,.606],[-.08,.18,.606]],friend?'#bbe3d8':'#f1ba9c',.97);
    if(friend){
      shaft(p(.18,.04,.60),p(.37,.22+attack*.24,.23),.065,'#e6d199');
      model(p,[[-.16,.084,.56],[-.29,.21,.51],[-.26,.27,.27],[-.105,.18,.32]],'#5a9494');
      model(p,[[-.10,-.02,.76],[.09,.025,.79],[.13,.05,.704],[-.10,.035,.704]],'#90c2c3',1.17);
    }else if(o.heavy){
      shaft(p(.26,.26,.40),p(.52,.20+attack*.27,.79),.109,'#74545c');
      block(p,.51,.21+attack*.27,.72,.24,.20,.18,'#cfb097');
      for(const j of [-1,1])model(p,[[j*.11,-.021,.76],[j*.22,-.030,.85],[j*.10,.16,.79]],'#dcc0a0',1.12);
    }else{
      model(p,[[-.06,-.018,.728],[.18,-.08,.80],[.29,-.10,.71],[.14,.02,.69]],'#d38d83',1.11);
      shaft(p(.14,.08,.42),p(.28,.29+attack*.16,.51),.052,'#d9b795');
    }
    subject=0;
  }
  function trace(f){
    const t=clamp(1-f.t/f.max,0,1),source=f.a,dest=f.b;
    if(f.kind==='repair'){
      const y=altitude(f.x,f.z),root=project(f.x,f.z,y+.11);
      const r=U*(.25+t*.84);
      g.globalAlpha=(1-t)*.65;g.strokeStyle='#e7e4a8';g.lineWidth=1.5;
      g.beginPath();g.ellipse(root[0],root[1],r,r*.38,0,0,TAU);g.stroke();
      for(let i=0;i<5;i++){
        const j=i*TAU/5,p=project(f.x+Math.cos(j)*(r/U),f.z+Math.sin(j)*.45,y+.20+t*.85);line([p[0],p[1]-4],[p[0],p[1]+2],'#fff4af',1.4);
      }
      g.globalAlpha=1;return;
    }
    if(!source||!dest)return;
    const ya=walkY(source.x,source.z)+(f.kind==='arrow'?1.86:f.kind==='king'?1.15:.53);
    const yb=walkY(dest.x,dest.z)+.49;
    const ax=(u)=>source.x+(dest.x-source.x)*u,az=(u)=>source.z+(dest.z-source.z)*u;
    const ay=(u)=>ya+(yb-ya)*u+Math.sin(Math.PI*u)*(f.kind==='arrow'?.63:.22);
    const travel=f.kind==='arrow'?clamp(t/.43,0,1):clamp(t/.22,0,1);
    if(f.kind==='arrow'&&travel<1){
      const p=project(ax(travel),az(travel),ay(travel)),q=project(ax(Math.max(0,travel-.27)),az(Math.max(0,travel-.27)),ay(Math.max(0,travel-.27)));
      line(q,p,'#482b4566',4.3);line(q,p,'#f3d9a5ed',2.62);line([p[0]-2,p[1]+1],p,'#fff6b8',1.6);
      const ix=p[0]-q[0],iy=p[1]-q[1],l=Math.max(1,Math.hypot(ix,iy)),dx=ix/l,dy=iy/l;
      poly([[p[0]+dx*3,p[1]+dy*3],[p[0]-dx*3+dy*2.7,p[1]-dy*3-dx*2.7],[p[0]-dx*3-dy*2.7,p[1]-dy*3+dx*2.7]],'#fff0c1');
    }else if((f.kind==='king'||f.kind==='soldier'||f.kind==='enemy')&&t<.53){
      const u1=project(source.x,source.z,ya-.3),u2=project(dest.x,dest.z,yb);
      const d=(f.kind==='enemy'?'#ff8e77':'#fbe1a0');
      g.globalAlpha=(1-t/ .54)*.98;g.strokeStyle=d;g.lineWidth=f.kind==='king'?4.7:2.31;
      g.beginPath();g.moveTo(u1[0]-5,u1[1]+3);g.quadraticCurveTo(u2[0]+(u2[0]-u1[0])*.25,u1[1]-16,u2[0]+3,u2[1]+3);g.stroke();g.globalAlpha=1;
    }
    if(travel>=.97){
      const p=project(dest.x,dest.z,yb),r=Math.max(0,(t-.14)/.86);
      g.globalAlpha=Math.max(0,1-r*1.18);
      const c=f.kind==='enemy'?'#ffac8c':'#fbd99b';
      if(r<.61){
        const q=5+r*19;g.globalAlpha=(.61-r)*.29;
        poly([[p[0]-q,p[1]+2],[p[0]-q*.74,p[1]-q*.27],[p[0]-q*.26,p[1]-q*.41],[p[0]+q*.36,p[1]-q*.24],[p[0]+q,p[1]+1],[p[0]+q*.60,p[1]+q*.34],[p[0]-q*.72,p[1]+q*.23]],night>.40?'#ccbfb1':'#d7c09a');
        g.globalAlpha=Math.max(0,1-r*1.18);
      }
      for(let j=0;j<7;j++){
        const a=j*2.39+dest.x;const q=5+r*(10+j%3*3);
        line([p[0]+Math.cos(a)*q,p[1]+Math.sin(a)*q*.63],[p[0]+Math.cos(a)*(q+3.3),p[1]+Math.sin(a)*(q+3.3)*.63],c,1.4);
      }
      if(f.damage&&t>.34){
        g.font='800 '+Math.max(13,U*.54)+'px system-ui';g.textAlign='center';g.lineJoin='round';g.lineWidth=2.7;
        g.strokeStyle='#38313f';g.strokeText('−'+f.damage,p[0]+3,p[1]-(9+r*15));g.fillStyle=f.kind==='enemy'?'#ffbca8':'#fff0bd';
        g.fillText('−'+f.damage,p[0]+3,p[1]-(9+r*15));
      }
      g.globalAlpha=1;
    }
  }
  function paintLights(){
    const a=clamp((night-.11)/.66,0,.62);
    if(a<=0)return;g.globalCompositeOperation='screen';
    for(const[x,z,h,r,c] of lights){
      const[p,q]=project(x,z,h),d=r*U;
      g.globalAlpha=a;g.drawImage(softLight(c),p-d,q-d,d*2,d*2);g.globalAlpha=1;
    }
    g.globalCompositeOperation='source-over';
  }
  function frame(s,t,dt,w,h){
    W=w;H=h;clock=t;lights.length=0;
    if(phase!==s.phase){if(s.phase==='day')dawn=1;phase=s.phase;}
    dawn=Math.max(0,dawn-dt*.72);
    night+=((s.phase==='night'||s.phase==='lost'?1:0)-night)*(1-Math.exp(-dt*2.72));
    // Centre de composition : le donjon reste dans le cadre pendant les trajets usuels.
    const q=1-Math.exp(-dt*4.3);
    const glide=s.p.moving||0;
    const bridgeLead=clamp((-s.p.x-2.7)/3.2,0,1)*clamp(1-Math.abs(s.p.z-5.8)/3,0,1)*1.75;
    cx+=(clamp(-2.22+s.p.x*.40-bridgeLead+Math.sin(s.p.face)*.30*glide,-7.35,2.35)-cx)*q;
    cz+=(clamp(.65+s.p.z*.40+Math.cos(s.p.face)*.31*glide,-1.85,5.45)-cz)*q;
    U=Math.min(W/18.0,H/26.7);
    g.fillStyle=color('#899155');g.fillRect(0,0,W,H);
    ground();
    
    for(const o of fixed)if(isIn(o))umbra(o.x,o.z,.51,o.scale*2.55);
    for(const o of s.lots)if(o.hp>0)umbra(o.x,o.z,.57,o.k==='Tour'?3:o.k==='Mur'?1.75:2.47);
    umbra(0,0,1.37,4.0);
    groundLights(s);
    for(const o of tufts)if(isIn(o,1.8))herb(o);
    for(const z of [-5,5.8])bridgeModel(z);
    if(isIn({x:river(10.3),z:10.3},2))skiff({x:river(10.3)+1.03,z:10.3});
    const arr=[];
    const put=(o,f,m)=>{if(isIn(o,m))arr.push([o,f]);};
    for(const o of trees)put(o,()=>tree(o));
    for(const o of rocks)put(o,()=>rock(o));
    for(const o of shrub)put(o,()=>canopy(o.x,o.z,altitude(o.x,o.z)+o.r*.22,o.r*.56,COL.verger,o.seed),2);
    for(const o of fixed)put(o,()=>house(o),5);
    for(const o of s.lots)put(o,()=>patchLot(o,s),4);
    for(const [x,z,n] of [[-5.8,7.0,5],[2.65,7.11,7],[3.58,-7.47,5],[-5.65,-7.24,4],[-5.48,9.8,6],[1.71,11.57,6],[4.66,10.23,5]]){
      put({x,z},()=>hedge(x,z,n),3);
    }
    put({x:-2.50,z:-7.9},()=>mill({x:-2.50,z:-7.9}),4);
    put({x:-2.25,z:-1.67},()=>wall({x:-2.25,z:-1.67,w:1.30}),3);
    put({x:2.24,z:-1.63},()=>wall({x:2.24,z:-1.63,w:1.36}),3);
    for(const [x,z] of lampPosts)put({x,z},()=>torch(x,z,altitude(x,z)));
    put({x:0,z:.12},castle,6);
    if(night<.76)for(const o of peopleNow())put(o,()=>resident(o),2);
    if(night<.76)for(const o of farmNow())put(o,()=>fauna(o),2);
    for(const body of s.bodies||[])put(body,()=>fighter(body,false,body.t/body.max),2);
    for(const o of s.enemies)put(o,()=>fighter(o),2);
    for(const o of s.units)put(o,()=>fighter(o,true),2);
    put(s.p,()=>mount(s.p),3);
    arr.sort(([a],[b])=>(a.z-.47*a.x)-(b.z-.47*b.x));for(const[,f] of arr)f();
    paintLights();
    for(const f of s.shots)trace(f);
    // Filtre d’ambiance discret, sans obscurcir les bâtiments ni les figurines.
    if(night<.24){
      const sun=g.createLinearGradient(0,0,W*.9,H*.68);sun.addColorStop(0,'#ffd68835');sun.addColorStop(1,'#ffd68800');
      g.globalAlpha=1-night*3;g.fillStyle=sun;g.fillRect(0,0,W,H);g.globalAlpha=1;
    }
    if(night>.04||dawn>.02){
      const o=(night>.18?'#092646':'#f8cb78'),gradient=g.createLinearGradient(0,0,W,H);
      gradient.addColorStop(0,o+'00');gradient.addColorStop(.64,o+'00');gradient.addColorStop(1,o+(night>.18?'61':'29'));
      g.globalAlpha=night>.18?night*.69:dawn*.57;g.fillStyle=gradient;g.fillRect(0,0,W,H);g.globalAlpha=1;
    }
  }
  return {frame};
}
