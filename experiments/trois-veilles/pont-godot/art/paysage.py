"""Construit chaque surface de la vitrine à partir de coordonnées et de matériaux."""
import bpy, bmesh, math, random, json
from pathlib import Path
from mathutils import Vector
from math import sin, cos, pi
OUT=Path(__file__).parent
bpy.ops.wm.read_factory_settings(use_empty=True)
R=random.Random(165)
def rgb(s):
 c=[int(s[i:i+2],16)/255 for i in (0,2,4)]
 return [((x+.055)/1.055)**2.4 if x>.04045 else x/12.92 for x in c]
def mat(n,c,rough=.84):
 m=bpy.data.materials.new(n);m.use_nodes=True
 p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*rgb(c),1)
 p.inputs['Roughness'].default_value=rough
 return m
chunks={}
def mesh(n,v,f,m):
 key=m.name
 if key not in chunks: chunks[key]=([],[],m)
 ov,of,_=chunks[key];k=len(ov);ov.extend(v);of.extend(tuple(k+j for j in i) for i in f)
def bundle(n,v,f,materials):
 d=bpy.data.meshes.new(n);d.from_pydata(v,[],f);d.update()
 o=bpy.data.objects.new(n,d);bpy.context.collection.objects.link(o)
 for m in materials:d.materials.append(m)
 return o
def cube(n,m,loc,s,rot=0):
 x,y,z=loc;a,b,c=s;v=[]
 for Z in [-.5,.5]:
  for X,Y in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]:
   v.append((x+X*a*cos(rot)-Y*b*sin(rot),y+X*a*sin(rot)+Y*b*cos(rot),z+Z*c))
 mesh(n,v,[(3,2,1,0),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)],m)
def loft(n,m,rings,N=8,ang=.22):
 v=[(x+rx*cos(i*2*pi/N+ang),y+ry*sin(i*2*pi/N+ang),z) for x,y,z,rx,ry in rings for i in range(N)]
 f=[tuple(reversed(range(N)))]
 for j in range(len(rings)-1):
  for i in range(N):
   k=(i+1)%N;f.append((i+j*N,k+j*N,k+(j+1)*N,i+(j+1)*N))
 f.append(tuple(range((len(rings)-1)*N,len(rings)*N)));mesh(n,v,f,m)
def rod(n,m,a,b,r1,r2,N=6):
 a,b=Vector(a),Vector(b);rot=(b-a).to_track_quat('Z','Y')
 v=[tuple(pos+rot@Vector((r*cos(i*2*pi/N),r*sin(i*2*pi/N),0))) for pos,r in [(a,r1),(b,r2)] for i in range(N)]
 f=[tuple(reversed(range(N))),tuple(range(N,N*2))]+[(i,(i+1)%N,(i+1)%N+N,i+N) for i in range(N)]
 mesh(n,v,f,m)
cached={}
def ico(n,m,loc,scale,sub=1,rot=0):
 if sub not in cached:
  bm=bmesh.new();bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=1);bm.verts.index_update();cached[sub]=([tuple(q.co) for q in bm.verts],[tuple(w.index for w in p.verts) for p in bm.faces]);bm.free()
 v,f=cached[sub];x,y,z=loc;a,b,c=scale
 mesh(n,[(x+X*a*cos(rot)-Y*b*sin(rot),y+X*a*sin(rot)+Y*b*cos(rot),z+Z*c) for X,Y,Z in v],f,m)
def plate(n,m,pts,depth):
 k=len(pts);v=[(x,y-depth/2,z) for x,y,z in pts]+[(x,y+depth/2,z) for x,y,z in pts]
 f=[tuple(range(k)),tuple(reversed(range(k,k*2)))]+[(i,i+k,(i+1)%k+k,(i+1)%k) for i in range(k)]
 mesh(n,v,f,m)
def clamp(x,a,b):return max(a,min(b,x))
def shore(y):return -1.68+.46*sin(.36*y)+.15*cos(.57*y)
def altitude(x,y):
 d=abs(x-shore(y));east=max(0,x-(2.95+.51*sin(y*.51)));west=max(0,-x-(5.06+.40*sin(y*.43)));back=max(0,y-3.1)
 base=.11+.13*sin(x*.53+y*.36)+.098*cos(y*.58-x*.46)
 base+=min(east*.41,2.25)+min(west*.53,2.38)+min(back*.47,3.54)
 if d<1.38:return -.96
 t=clamp((d-1.38)/1.15,0,1);t=t*t*(3-2*t)
 return -.96+(base+.96)*t
stone=[mat('Grès '+str(i),c) for i,c in enumerate(['b9a98c','9f8f77','b0a087','c3b399','9a8b75','cbbba0'])]
old=[mat('Roche '+str(i),c) for i,c in enumerate(['888578','948976','aca08c','736f66'])]
tile=[mat('Terre cuite '+str(i),c) for i,c in enumerate(['78665b','857166','69574f','87776a'])]
slate=[mat('Ardoise '+str(i),c) for i,c in enumerate(['435c65','506a70','3c5059','566d74'])]
plants=[mat('Feuillage '+str(i),c) for i,c in enumerate(['394d49','435a4e','576c58','677c60','6f8569','667652','466354','526d5b'])]
wood=mat('Chêne fumé','795747')
dark=mat('Bois des volets','4a4544')
bronze=mat('Cuivre rouge','af7752',.52)
cloth=mat('Toile grège','a59b7b')
chalk=mat('Fronton clair','d9c7a6')
herald=mat('Émail grenat','73342e')
reed=mat('Jonc sec','9a9560')
marsh=mat('Bassin de saumure','5c8985',.47)
claybed=mat('Argile des bassins','888b6a')
sea=mat('Dents de sel','c9bd9e')
clay=mat('Argile au soleil','d9ac72')
lime=mat('Enduit ivoire','ead3a5')
green=mat('Chaux de salicorne','a5ab83')
glass=mat('Fenêtre plombée','50656a')
field=[mat('Récolte '+str(i),c) for i,c in enumerate(['a2a475','bcaa66','cea768','b47767','d8b576'])]
terrain=mat('Matière de la falaise','ffffff')
nc=terrain.node_tree.nodes.new('ShaderNodeVertexColor');nc.layer_name='Pigment'
terrain.node_tree.links.new(nc.outputs['Color'],terrain.node_tree.nodes.get('Principled BSDF').inputs['Base Color'])
def mix(a,b,t):return [i*(1-t)+j*t for i,j in zip(a,b)]
def pathdist(x,y):
 seg=[(-6,-1.06),(-3.9,-1.06),(1.2,-1.06),(2.6,-.64),(2.22,1.05),(1.63,2.62),(1.78,4.8)]
 d=1e3
 for (x0,y0),(x1,y1) in zip(seg,seg[1:]):
  dx=x1-x0;dy=y1-y0;t=clamp(((x-x0)*dx+(y-y0)*dy)/(dx*dx+dy*dy),0,1)
  d=min(d,math.hypot(x-x0-dx*t,y-y0-dy*t))
 return d
v=[];f=[];color=[];N=72;M=84
for j in range(M):
 for i in range(N):
  x=-19+i*.50+(R.uniform(-.041,.041) if 0<i<N-1 else 0)
  y=-19+j*.50+(R.uniform(-.041,.041) if 0<j<M-1 else 0)
  z=altitude(x,y);v.append((x,y,z));d=abs(x-shore(y));q=pathdist(x,y)
  s=.48+.20*sin(x*.47+y*.29)+.15*cos(y*.34-x*.16)
  c=mix(rgb('859064'),rgb('a5a775'),s)
  c=mix(c,rgb('bcb59a'),clamp((z-.58)*.28,0,.72))
  c=mix(c,rgb('bbb199'),clamp((2.72-d)/.80,0,1))
  c=mix(c,rgb('c9b18a'),clamp((.84-q)/.45,0,1))
  color.append((*[clamp(i*(.944+R.random()*.093),0,1) for i in c],1))
for j in range(M-1):
 for i in range(N-1):
  k=j*N+i
  f+= [(k,k+1,k+N),(k+1,k+N+1,k+N)] if (i+j)%2 else [(k,k+1,k+N+1),(k,k+N+1,k+N)]
o=bundle('Terrain habillé',v,f,[terrain])
a=o.data.color_attributes.new(name='Pigment',type='FLOAT_COLOR',domain='POINT')
for i,c in enumerate(color):a.data[i].color=c
# Rochers en masses plutôt qu’éparpillés : ressaut nord et verrou ouest.
for cx,cy,r,num in [(-5.4,1.6,.89,7),(-5.9,3.8,1.22,8),(-4.2,5.6,1.4,5),(3.8,4.45,1.27,8),(5.25,-2.62,1.02,6),(-4.2,-3.66,.53,5)]:
 for j in range(num):
  x=cx+R.uniform(-1.04,1.04);y=cy+R.uniform(-1.15,1.14);rr=r*R.uniform(.50,.96)
  z=altitude(x,y);ico('Banc de roche',old[j%4],(x,y,z+.10),(rr,rr*R.uniform(.71,1.02),rr*R.uniform(.56,1.0)),sub=2,rot=R.random()*pi)
for i in range(47):
 y=R.uniform(-13,15);x=shore(y)+(1 if i%2 else -1)*R.uniform(1.86,2.21);r=R.uniform(.11,.28)
 if abs(y+1.05)<1.02:continue
 ico('Galets de rive',old[i%4],(x,y,altitude(x,y)+.036),(r,r*.76,r*.45),sub=1)
# Pont à deux parapets, arché en voussoirs et pavé. Pas de plan opaque sous l’arche.
BX=-1.60;BY=-1.07
def deck(x):return .19+.31*cos((x-BX)*pi/(2*2.85))**2
for i in range(22):
 x=BX+(i-10.5)*.244
 for j in range(3):
  yy=BY+(j-1)*.49+R.uniform(-.014,.014)
  cube('Pavé',stone[[0,2,2,3,5][(i+j)%5]],(x,yy,deck(x)-.056),(.249,.496,.118),R.uniform(-.021,.021))
for side in [-1,1]:
 y=BY+side*.805
 for i in range(19):
  x=BX+(i-9)*.28
  cube('Parapet',stone[i%5],(x,y,deck(x)+.153),(.283,.150,.29))
  cube('Chaperon',stone[3+i%2],(x,y,deck(x)+.314),(.289,.244,.079))
 for i in range(12):
  b=i*pi/12;c=(i+1)*pi/12
  q=[(BX-1.58*cos(t),y,-.53+.76*sin(t)) for t in (b,c)]
  k=[(BX-1.76*cos(t),y,-.53+.91*sin(t)) for t in (b,c)]
  plate('Voussoir principal',stone[(i+2)%5],[q[0],q[1],k[1],k[0]],.247)
 for i in range(19):
  x=BX+(i-9)*.281;f=abs(x-BX)
  low=-.58+(.92*math.sqrt(max(0,1-(f/1.76)**2)) if f<1.76 else .0)
  top=deck(x)-.08
  if top>low+.036:cube('Maçonnerie',stone[(i+1)%5],(x,y,(low+top)*.5),(.285,.198,top-low))
 for x in [BX-2.27,BX+2.27]:
  loft('Piles et butées',stone[1],[(x,y,-.61,.29,.26),(x,y,-.32,.30,.28),(x,y,.04,.22,.21),(x,y,deck(x)+.40,.17,.19)],6)
for i in range(62):
 x=R.uniform(.89,3.3);y=R.uniform(-1.36,2.6)
 if pathdist(x,y)>.59:continue
 z=altitude(x,y);cube('Pavement de grès',stone[i%5],(x,y,z+.029),(R.uniform(.15,.32),R.uniform(.115,.24),.060),R.uniform(-.15,.22))
# Suites, baies en retrait et frontons.
def roof(x,y,b,d,z,g,matset):
 for sign in [-1,1]:
  for i in range(5):
   for j in range(7):
    f0=i/5;f1=(i+1)/5+.006
    w0=-d*.61+j*d*1.22/7;w1=w0+d*1.22/7+.012
    q=[(x+sign*t*b*.602,y+d0,z+g*(1-t)+.014*(4-i)) for t,d0 in [(f0,w0),(f1,w0),(f1,w1),(f0,w1)]]
    if sign<0:q.reverse()
    mesh('Tuiles',q,[(0,1,2,3)],matset[R.choices(range(4),[8,2,2,1])[0]])
 rod('Arêtier',matset[2],(x,y-d*.64,z+g+.093),(x,y+d*.64,z+g+.093),.048,.052,6)
def recess(x,y,z,w,h,m):
 cube('Fond embrasure',dark,(x,y+.026,z),(w,.066,h))
 cube('Verre',m,(x,y-.011,z+.018),(w*.71,.029,h*.73))
 for side in [-1,1]:
  cube('Jambage',stone[3],(x+side*w*.55,y-.016,z),(.047,.105,h+.082))
 cube('Traverse',wood,(x,y-.040,z+.020),(w*.73,.045,.032))
 cube('Linteau',stone[0],(x,y-.018,z+h/2+.011),(w+.11,.12,.068))
 cube('Appui',stone[5],(x,y-.075,z-h/2-.012),(w+.16,.17,.079))
smoke=[];lamps=[]
def house(x,y,w,d,h,k):
 z=altitude(x,y);B=[lime,green,clay][k%3];cover=slate if k%2 else tile
 cube('Socle de grès',stone[1],(x,y,z+.09),(w*1.08,d*1.05,.25))
 cube('Corps de logis',B,(x,y,z+h*.5),(w,d,h))
 yy=y-d*.5-.025;q=z+h;g=w*.52
 for u in [-1,1]:
  Y=y+u*d/2
  plate('Fronton enduit',B,[(x-w/2,Y,q-.026),(x+w/2,Y,q-.026),(x,Y,q+g)],.024)
  for s in [-1,1]:
   rod('Colombage',wood,(x+s*w*.51,Y,z+.10),(x+s*w*.51,Y,q+.04),.048,.040,5)
   rod('Chevron apparent',wood,(x+s*w*.54,Y,q),(x,Y,q+g),.056,.045,5)
 roof(x,y,w,d,q,g,cover)
 for s in [-1,1]:
  for j in range(4):cube('Pierres liées',stone[(j+s)%4],(x+s*w*.475,yy,z+.20+j*.21),(.13,.05,.108))
 recess(x-w*.27,yy,z+h*.58,w*.18,h*.31,glass)
 recess(x+w*.28,yy,z+h*.61,w*.18,h*.29,glass)
 cube('Ombre de porche',dark,(x,yy,z+.48),(.47,.092,.84))
 for j in range(4):cube('Porte à clous',wood,(x+(j-1.5)*.087,yy-.064,z+.416),(.079,.045,.71))
 cube('Marche',stone[4],(x,yy-.13,z+.119),(.71,.34,.15))
 cube('Marche claire',stone[3],(x,yy-.207,z+.066),(.86,.43,.105))
 C=(x+w*.278,y+.12)
 cube('Fût de cheminée',stone[1],(*C,q+g*.67),(.226,.23,.69))
 cube('Dalle de cheminée',stone[3],(*C,q+g*.67+.38),(.31,.30,.079))
 smoke.append([C[0],q+g*.67+.44,-C[1]])
 lamps.append([x+w*.29,z+h*.60,-(yy-.09)])
 if k==1:
  aw=1.09
  for i in range(7):
   x0=x-aw*.5+i*aw/7;x1=x0+aw/7
   mesh('Bande du store',[(x0,yy,z+1.04),(x0,yy-.65,z+.85),(x1,yy-.65,z+.85),(x1,yy,z+1.04)],[(0,1,2,3)],cloth if i%2 else lime)
  for s in [-1,1]:rod('Poteau de halle',wood,(x+s*.49,yy-.61,z),(x+s*.49,yy-.61,z+.87),.038,.033)
  cube('Table du marché',wood,(x,yy-.63,z+.44),(.66,.36,.076))
  for j in range(5):ico('Poires du marché',field[j],(x+.11*(j-2),yy-.63,z+.512),(.074,.060,.063),2)
house(.24,1.59,1.02,1.42,1.04,1)
house(3.16,.19,1.67,1.58,1.39,0)
house(2.99,3.77,1.24,1.12,1.11,2)

# Porte salinière : deux jambages, ombre de tunnel et tour d'octroi.
gx,gy=1.64,2.32;gz=altitude(gx,gy)
for s in [-1,1]:
 xx=gx+s*.76; y=gy+.17
 h=2.15 if s<0 else 1.80
 loft('Fût de porte',stone[0],[(xx,y,gz-.22,.48,.48),(xx,y,gz+.12,.48,.47),(xx,y,gz+h-.39,.36,.38),(xx,y,gz+h-.11,.47,.49),(xx,y,gz+h,.45,.46)],8)
 for zz in [.19,.76,h-.29]:
  loft('Assise saillante',stone[3],[(xx,y,gz+zz,.463 if zz<.2 else .396,.45 if zz<.2 else .406),(xx,y,gz+zz+.058,.457 if zz<.2 else .392,.441 if zz<.2 else .404)],8)
 loft('Flèche d’ardoise',slate[1],[(xx,y,gz+h,.52,.52),(xx,y,gz+h+.22,.41,.42),(xx,y,gz+h+(.87 if s<0 else .44),.035,.035)],8)
 recess(xx,y-.387,gz+1.15,.16,.28,glass)
 lamps.append([xx,gz+.83,-(y-.47)])
 for j in range(4):
  ax=xx+(-.15 if j%2 else .11);cube('Boutisse claire',stone[3],(ax,y-.433+j*.026,gz+.32+.26*j),(.17,.065,.09))
for side in [-1,1]:
 x=gx+side*.49
 cube('Pilastre de pierre blanche',chalk,(x,gy-.34,gz+.45),(.16,.27,.87))
 cube('Base du pilastre',stone[3],(x,gy-.41,gz+.12),(.23,.32,.17))
# Médaillon du sel : une taille claire plutôt qu’un second étendard.
plate('Émail du linteau',herald,[(gx,gy-.254,gz+1.56),(gx-.165,gy-.254,gz+1.78),(gx,gy-.254,gz+1.98),(gx+.165,gy-.254,gz+1.78)],.068)
plate('Marque du diamant',chalk,[(gx,gy-.297,gz+1.66),(gx-.071,gy-.297,gz+1.78),(gx,gy-.297,gz+1.90),(gx+.071,gy-.297,gz+1.78)],.032)
for i in range(11):
 t=i*pi/11;u=(i+1)*pi/11;y=gy-.21
 plate('Claveau portail',stone[(i+1)%5],[(gx-.47*cos(t),y,gz+.88+.57*sin(t)),(gx-.47*cos(u),y,gz+.88+.57*sin(u)),(gx-.62*cos(u),y,gz+.88+.74*sin(u)),(gx-.62*cos(t),y,gz+.88+.74*sin(t))],.37)
cube('Voûte sombre',dark,(gx,gy+.06,gz+1.66),(1.34,.34,.19))
cube('Garde corps crénelé',stone[0],(gx,gy+.02,gz+1.88),(1.50,.49,.32))
for j in [-1,0,1]:cube('Merlon',stone[3],(gx+j*.44,gy-.15,gz+2.07),(.28,.28,.19))
cube('Porte haute',dark,(gx,gy+.40,gz+.49),(.87,.14,.94))
for j in [-2,-1,0,1,2]:cube('Porte haute lames',wood,(gx+j*.159,gy+.30,gz+.49),(.149,.061,.92))
# Petites choses lisibles : caisses, viviers de sel et cultures.
for x,y,k in [(1.13,-2.05,0),(2.58,-1.78,1),(3.15,-1.75,2),(2.34,1.39,3),(-4.67,1.32,0)]:
 z=altitude(x,y)
 loft('Tonnelet',wood,[(x,y,z+.02,.128,.120),(x,y,z+.17,.160,.154),(x,y,z+.33,.138,.133)],8)
 for dj in [.071,.254]:loft('Cerceau',dark,[(x,y,z+dj,.154,.146),(x,y,z+dj+.029,.155,.148)],8)
for i in range(44):
 x=3.12+i%7*.19;y=-2.20+i//7*.26;z=altitude(x,y)
 for j in range(3):rod('Tige de salicorne',field[(i+j)%4],(x+.046*j,y,z),(x+.028*j+.05,y+.07,z+.13+R.random()*.16),.017,0,4)
def tree(x,y,s,k):
 z=altitude(x,y)-.05
 top=(x+R.uniform(-.14,.16)*s,y+.09*s,z+s*.99)
 rod('Écorce',wood,(x,y,z),top,.113*s,.050*s,7)
 for i in range(3):
  a=i*2*pi/3+k*.86;xx=x+.30*s*cos(a);yy=y+.25*s*sin(a)
  rod('Branche',wood,(x,y,z+.56*s),(xx,yy,z+1.03*s),.060*s,.025*s,6)
  ico('Corps de feuillage',plants[(i+k)%8],(xx,yy,z+(.95+i*.11)*s),(.49*s,.43*s,.44*s),2,rot=a)
 ico('Haut de couronne',plants[(k+3)%8],(top[0],top[1]+.04,z+1.31*s),(.51*s,.43*s,.59*s),2)
# Écrans d’arbres, posés à la main hors de la trajectoire.
for x,y,s,k in [(-5.86,2.20,1.68,0),(-5.26,3.33,1.53,1),(-4.62,4.14,1.14,2),(-3.92,5.23,1.35,1),(3.86,4.19,1.33,2),(4.76,3.54,1.59,1),(5.15,.90,1.35,0),(5.13,-2.62,1.43,7),(-5.93,-4.58,1.34,0),(-5.14,-5.40,1.15,2),(2.38,5.95,1.9,6),(.6,6.32,1.51,1)]:
 tree(x,y,s,k)
# Banquettes de vase taillées dans la pente, trois casiers de saumure au ras du sol.
mud=mat('Vase de digue','646b52')
def basin(x,y,w,d):
 z=altitude(x,y)+.038
 t=-.11; f=cos(t);g=sin(t)
 def pc(a,b):return (x+a*f-b*g,y+a*g+b*f)
 cube('Assise de glaise',mud,(x,y,z-.063),(w+.11,d+.09,.207),t)
 cube('Remous de saumure',marsh,(x,y,z+.014),(w-.16,d-.15,.027),t)
 for sign in [-1,1]:
  cube('Levée de vase',claybed,(*pc(sign*(w-.065)/2,0),z+.033),(.125,d,.093),t)
  cube('Levée de vase',claybed,(*pc(0,sign*(d-.065)/2),z+.032),(w,.116,.088),t)
  for j in range(5):
   u=(j-2)*(w/5.4)
   if (j+sign)%3!=0:ico('Croûte de sel',sea,(*pc(u,sign*(d-.14)/2),z+.052),(.07,.025,.02),1,rot=.4*j)
 for j in range(2):
  u=(j-.5)*.10
  cube('Raidisseur de vanne',wood,(*pc(u,-d*.47),z+.081),(.047,.036,.19),t)
 cube('Vanne de bois',wood,(*pc(0,-d*.47),z+.047),(.16,.038,.12),t)
for p in [(1.74,-3.17,1.37,.68),(2.26,-4.03,1.47,.74),(3.11,-3.08,.96,.69)]:basin(*p)
# Muret en banquette de l’ancien chemin paludier, répété par assises et non par accessoires.
def wall_line(points):
 for (x0,y0),(x1,y1) in zip(points,points[1:]):
  dx=x1-x0;dy=y1-y0;ln=math.hypot(dx,dy);n=math.ceil(ln/.36)
  a=math.atan2(dy,dx)
  for j in range(n):
   t=(j+.5)/n;x=x0+t*dx;y=y0+t*dy;z=altitude(x,y)
   cube('Assise de restanque',old[j%4],(x,y,z+.105),(ln/n+.012,.27,.25),a)
   if j%6!=4:cube('Couronnement de restanque',stone[[1,2,4][j%3]],(x,y,z+.221),(ln/n+.022,.36,.078),a+.017*(j%3-1))
wall_line([(-5.65,4.23),(-4.56,4.57),(-3.85,4.67)])
wall_line([(1.28,4.05),(1.85,4.47),(2.83,4.54),(3.44,4.86)])
wall_line([(3.55,-4.55),(3.14,-4.26),(3.04,-3.93)])
for x,y,s in [(-3.21,-4.92,.47),(-3.57,-4.78,.41),(-3.73,-5.03,.32),(.75,-4.56,.40),(.93,-4.84,.22)]:
 ico('Roche de pied de berge',old[3],(x,y,altitude(x,y)+.08),(s,s*.75,s*.44),2,rot=y)
# Ponctuations regroupées : roseaux aux deux virages, pas de semis uniforme.
for cx,cy,k in [(-3.52,-2.20,0),(-2.87,-4.27,1),(.12,-3.87,1),(.19,-2.56,0),(-3.55,2.83,0),(.66,3.92,0)]:
 for j in range(7):
  x=cx+.19*cos(j*2.39);y=cy+.27*sin(j*2.39);z=altitude(x,y)
  h=.21+.28*R.random()
  rod('Tiges en touffe',reed if k else plants[3],(x,y,z),(x+.10,y+.05,z+h),.019,.005,4)
  if k and j%2==0:loft('Épi de jonc',wood,[(x+.10,y+.05,z+h,.022,.023),(x+.117,y+.062,z+h+.093,.019,.019)],5)
for x,y in [(-4.51,-1.92),(2.84,.53),(3.70,-2.16)]:
 z=altitude(x,y)
 rod('Mât de lanterne',dark,(x,y,z),(x,y,z+1.2),.050,.037,6)
 rod('Potence',dark,(x,y,z+1.18),(x+.19,y,z+1.18),.039,.031,6)
 cube('Cabochon de lanterne',bronze,(x+.18,y,z+1.06),(.17,.18,.24))
 lamps.append([x+.181,z+1.055,-(y-.07)])
for name,(v,f,m) in chunks.items():
 if v:bundle(name,v,f,[m])
(OUT/'points.json').write_text(json.dumps({'lumieres':lamps,'fumees':smoke},indent=2))
bpy.ops.export_scene.gltf(filepath=str(OUT/'salines.glb'),export_format='GLB',export_cameras=False,export_lights=False)
