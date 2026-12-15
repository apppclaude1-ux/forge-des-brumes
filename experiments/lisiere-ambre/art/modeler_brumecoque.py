import os, math, sys
import bpy
from mathutils import Vector
from math import sin,cos,pi,sqrt
os.chdir(os.path.dirname(os.path.abspath(__file__)))
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
def mat(n,c,rough=.45,met=0):
 m=bpy.data.materials.new(n); m.diffuse_color=(*c,1); m.use_nodes=True
 p=m.node_tree.nodes.get('Principled BSDF'); p.inputs['Base Color'].default_value=(*c,1); p.inputs['Roughness'].default_value=rough; p.inputs['Metallic'].default_value=met
 return m
hide=mat('Peau • lagon',(.065,.30,.275),.57)
chin=mat('Peau • dessous sauge',(.19,.42,.33),.62)
soft=mat('Peau • jade sombre',(.028,.16,.148),.49)
dark=mat('Pétrole • anse sombre',(.010,.060,.064),.63)
shell=mat('Coquille • os chaud',(.76,.64,.41),.55)
shell_hi=mat('Coquille • ivoire',(.91,.82,.59),.47)
shell_lo=mat('Coquille • sédiment',(.54,.44,.28),.67)
cu=mat('Suture • cuivre',(.53,.19,.078),.42,.25)
groove=mat('Suture • ombre',(.24,.119,.055),.63)
pupil=mat('Pupille pétrole',(.004,.012,.014),.2)
iris=mat('Iris • résine ambrée',(.72,.30,.05),.33,.06)
sclera=mat('Sclérotique • lin clair',(.77,.85,.58),.31)
gleam=mat('Reflet céladon',(.92,1,.95),.18)
fleck=mat('Moucheture • mousse',(.34,.59,.32),.58)
clay=mat('Argile',(.45,.43,.40),.61)
floor_ma=mat('Socle de prise de vue',(.024,.043,.046),.82)
def mesh(n,vs,fs,mats,inds=None, smooth=True):
 me=bpy.data.meshes.new(n); me.from_pydata(vs,[],fs); me.update()
 ob=bpy.data.objects.new(n,me); bpy.context.collection.objects.link(ob)
 for m in mats: me.materials.append(m)
 for i,p in enumerate(me.polygons):
  p.use_smooth=smooth
  if inds is not None:p.material_index=inds[i]
 return ob
def oval(n,center,rad,m, orient=0):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=28,ring_count=16,location=center); o=bpy.context.object;o.name=n;o.scale=rad;o.rotation_euler.z=orient; o.data.materials.append(m)
 for f in o.data.polygons:f.use_smooth=True
 return o
def smoothcurve(P, steps=6):
 r=[]
 for i in range(len(P)-1):
  a,b,c,d=[Vector(P[j]) for j in [max(0,i-1),i,i+1,min(len(P)-1,i+2)]]
  for k in range(steps):
   t=k/steps;r.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t))
 return r+[Vector(P[-1])]
def tube(n,P,radii,m,sides=12, steps=6,flat=1):
 pts=smoothcurve([(*x,rr) for x,rr in zip(P,radii)],steps)
 vs=[]; fs=[]
 for i,q in enumerate(pts):
  f=(pts[min(i+1,len(pts)-1)].xyz-pts[max(i-1,0)].xyz).normalized()
  a=f.cross(Vector((0,0,1)))
  if a.length<.05:a=f.cross(Vector((0,1,0)))
  a.normalize(); b=f.cross(a)
  for j in range(sides):
   t=j*2*pi/sides;vs.append(q.xyz+q.w*(a*cos(t)+flat*b*sin(t)))
 for i in range(len(pts)-1):
  for j in range(sides):fs.append((i*sides+j,i*sides+(j+1)%sides,(i+1)*sides+(j+1)%sides,(i+1)*sides+j))
 fs.extend([tuple(range(sides-1,-1,-1)),tuple(range((len(pts)-1)*sides,len(pts)*sides))])
 return mesh(n,vs,fs,[m])
# Sections anatomiques continues, depuis le menton jusqu’au crâne.
sec=[(.43,.11,.15,-.15),(.47,.35,.37,-.20),(.56,.57,.60,-.18),(.71,.74,.72,-.15),(.91,.82,.77,-.155),(1.13,.865,.80,-.18),(1.37,.86,.81,-.15),(1.57,.79,.78,-.095),(1.76,.66,.68,.01),(1.92,.48,.54,.07),(2.04,.24,.31,.06),(2.10,.018,.02,.055)]
rows=smoothcurve(sec,4);vs=[]; fs=[]; ix=[];N=72
for h,rx,ry,cy in rows:
 for j in range(N):
  t=j*2*pi/N; front=max(0,-sin(t)); asym=1+.025*sin(3*t+h*2)+.018*cos(5*t-1)
  # the soft face has cheeks and crown integrated without intersecting spheroids
  vs.append((rx*cos(t)*asym,cy+ry*sin(t)-.048*front*math.exp(-((h-1.11)/.21)**2),h+.025*cos(t)*front))
for i in range(len(rows)-1):
 for j in range(N):
  fs.append((i*N+j,i*N+(j+1)%N,(i+1)*N+(j+1)%N,(i+1)*N+j))
  ix.append(1 if rows[i].x<.75 and sin(j*2*pi/N)<-.32 else 0)
fs.extend([tuple(range(N-1,-1,-1)),tuple(range((len(rows)-1)*N,len(rows)*N))]);ix.extend([0,0])
peau=mat('Peau • lagon et dégradé de gorge',(1,1,1),.57)
body=mesh('01 • peau continue',vs,fs,[peau])
col=body.data.color_attributes.new(name='COLOR_0',type='FLOAT_COLOR',domain='POINT')
body.data.color_attributes.active_color=col
for i,(x,y,z) in enumerate(vs):
 k=max(0,min(1,(.91-z)/.40))*max(0,min(1,(-y+.32)/.88))
 k=k*k*(3-2*k)
 upper=(.056,.266,.255); lower=(.19,.41,.30)
 col.data[i].color=(*[a+(b-a)*k for a,b in zip(upper,lower)],1)
nt=peau.node_tree
attr=nt.nodes.new('ShaderNodeVertexColor'); attr.layer_name='COLOR_0'
nt.links.new(attr.outputs['Color'],nt.nodes.get('Principled BSDF').inputs['Base Color'])

# Unified feet, with each toe shaped by the same outline geometry.
def foot(n,x,y,sg):
 vs=[];fs=[]; coords=[(.045,.72),(.081,1),(.165,1),(.242,.85),(.36,.64),(.49,.43),(.58,.16)]; N=72
 for z,k in coords:
  for j in range(N):
   t=j*2*pi/N; fw=max(0,-sin(t)); web=1+.24*fw**2*(1+sin(7*t+pi*.5))*k
   vs.append((x+.31*cos(t)*k+.07*sg*(.32-z),y+.39*sin(t)*k*web,z))
 for i in range(len(coords)-1):
  for j in range(N):fs.append((i*N+j,i*N+(j+1)%N,(i+1)*N+(j+1)%N,(i+1)*N+j))
 fs.extend([tuple(range(N-1,-1,-1)),tuple(range((len(coords)-1)*N,len(coords)*N))]);return mesh(n,vs,fs,[soft])
foot('02 • patte palmée gauche',-.48,-.205,-1);foot('03 • patte palmée droite',.49,-.13,1)
for s in [-1,1]:
 for j in [-1,0,1]:
  xc=s*.49+j*.135
  tube('Sillon de patte',[(xc,-.557+(.055 if s==1 else 0),.113),(xc+j*.028,-.509+(.055 if s==1 else 0),.169),(xc+j*.035,-.452+(.055 if s==1 else 0),.182)],[.009,.008,.001],dark)
# Soft features, placed tangent to mask and connected by a simple linked shape language.
for s in [-1,1]:
 x=s*.375; y=-.835 if s<0 else -.82; z=1.30 if s<0 else 1.335; a=s*.34
 oval('Bord palpébral • jade sombre',(x,y,z),(.277,.095,.258),soft,a)
 oval('Œil • tache claire',(x+s*.008,y-.085,z+.012),(.246,.102,.231),sclera,a)
 oval('Iris • regard décentré',(x-.016,y-.171,z+.008),(.146,.057,.161),iris,a)
 oval('Pupille',(x-.016,y-.213,z+.01),(.091,.027,.123),pupil,a)
 oval('Reflet principal',(x-.055,y-.24,z+.071),(.035,.011,.036),gleam,a)
 oval('Reflet secondaire',(x+.027,y-.239,z-.035),(.015,.009,.015),gleam,a)
 tube('Paupière supérieure',[(x-.24,y-.067,z+.045),(x-.16,y-.113,z+.17),(x,y-.122,z+.217),(x+.16,y-.106,z+.17),(x+.23,y-.065,z+.06)],[.015,.042,.054,.047,.013],hide,flat=.87)
 tube('Paupière inférieure',[(x-.215,y-.12,z-.04),(x-.13,y-.135,z-.171),(x+.04,y-.13,z-.202),(x+.204,y-.075,z-.113)],[.004,.030,.037,.006],soft)
 for j,(xx,zz,r) in enumerate([(0.55,1.04,.032),(.64,.99,.022),(.68,1.06,.026),(.49,.99,.017),(.62,.925,.015)]):
  yy=-.168-.81*sqrt(max(.0,1-(xx/.83)**2))
  oval('Semis de couleur', (s*xx,yy-.02,zz),(r,.008,r*.72),fleck,s*.72)
tube('Sourire oblique', [(-.41,-.852,.93),(-.32,-.924,.859),(-.14,-.946,.826),(.06,-.951,.837),(.22,-.933,.875),(.34,-.889,.936)],[.004,.023,.032,.029,.020,.002],dark,flat=.8)
tube('Rebord doux de lèvre', [(-.33,-.908,.835),(-.13,-.94,.793),(.055,-.947,.803),(.23,-.929,.851)],[.002,.027,.028,.002],chin,flat=.7)
for s in [-1,1]:
 oval('Fossette nasale',(s*.092,-.986,1.06),(.021,.014,.013),dark,s*.55)
# Coquille ouverte, géométrie à épaisseur. Deux panneaux qui se répondent, section nervurée.
def S(u,t):
 front=max(0,-sin(t)); back=max(0,sin(t))
 R=1.03*(.13+.87*sin(u*pi*.5))*(1+.056*sin(3*t+.35)+.035*cos(7*t+2*u))
 Z=2.27-.62*u**1.19-.5*back*u**2+.18*front*u**3+.09*cos(t)*u+.046*sin(8*t+2*u)*u**2
 return Vector((R*cos(t)+.10*(1-u),.15+1.04*R*sin(t),Z))
def gap(u):
 return .042+.04*u+.015*sin(27*u)+.014*sin(14*u+.5)
def half(n,sg):
 M=27; N=48; vv=[]; ff=[]; ix=[]
 for layer in [0,1]:
  for i in range(M+1):
   u=i/M;a=-pi/2+(.105+.12*sin(5*u))+sg*gap(u);b=pi/2+(.09-.07*u)-sg*gap(u)*.6
   if sg<0:b-=2*pi
   for j in range(N+1):
    t=a+(b-a)*j/N; p=S(u,t); wig=.008*sin(41*t+14*u)+.012*sin(19*t-5*u)
    p.z+=wig*u
    if sg<0:p.z-=.075*u+.045*u*cos(t)
    if layer: p.z-=.100-.021*(1-u); p.x*=.986;p.y=.15+(p.y-.15)*.986
    vv.append(p)
 NN=N+1; lim=(M+1)*NN
 for i in range(M):
  for j in range(N):
   f=(i*NN+j,i*NN+j+1,(i+1)*NN+j+1,(i+1)*NN+j)
   if sg>0:f=f[::-1]
   ff.extend([f,tuple(k+lim for k in f[::-1])]);ix.extend([1 if (i<8 or (i<16 and 19<j<42)) else (2 if i>23 else 0),2])
 outline=[j for j in range(N+1)]+[i*NN+N for i in range(1,M+1)]+[M*NN+j for j in range(N-1,-1,-1)]+[i*NN for i in range(M-1,0,-1)]
 for k,a in enumerate(outline):
  b=outline[(k+1)%len(outline)];f=(a,b,b+lim,a+lim); ff.append(f if sg>0 else f[::-1]);ix.append(3 if a%NN in [0,N] and b%NN in [0,N] else 2)
 o=mesh(n,vv,ff,[shell,shell_hi,shell_lo,cu],ix); b=o.modifiers.new('Arêtes polies','BEVEL');b.width=.013;b.segments=2;b.limit_method='ANGLE'
 # perimeter, hairline ribs that terminate before reaching split, restrained copper line under lip
 PP=[vv[M*NN+j]+Vector((0,0,-.013)) for j in range(0,N+1,3)]
 tube(n+' • bourrelet minéral', PP, [.017+.013*sin(pi*k/(len(PP)-1)) for k in range(len(PP))],shell_hi,10,2)
 PP=[(vv[M*NN+j]+vv[lim+M*NN+j])*.5 for j in range(0,N+1,3)]
 tube(n+' • liseré cuivre', PP,[.009+.006*sin(pi*k/(len(PP)-1)) for k in range(len(PP))],cu,8,2)
 for j0 in [9,20,31,42]:
  pts=[]
  for i in [3,7,11,15,19,23,26]:
   j=min(N,max(0,int(j0+3*sin(j0*.16+i*.14))));p=vv[i*NN+j].copy();p.z+=.007;pts.append(p)
  tube(n+' • nervure sédimentaire',pts,[.001,.012,.021,.020,.018,.013,.001],shell_hi,8,3,flat=.65)
 return o
L=half('04 • valve de craie haute',1); R=half('05 • valve de craie basse',-1)
oval('Charnière du sommet',(.11,.15,2.218),(.161,.19,.112),cu,-.2)
# Small organic aperture on front. Original asymmetric marsh feeler from one valve.
tube('06 • antenne de marais',[(.30,-.24,2.17),(.35,-.28,2.38),(.44,-.30,2.57),(.57,-.27,2.64),(.67,-.23,2.591)],[.081,.065,.044,.032,.006],soft,14)
tube('07 • bourgeon de cuivre',[(.555,-.274,2.613),(.608,-.277,2.650),(.685,-.262,2.646),(.747,-.247,2.608),(.76,-.246,2.59)],[.028,.051,.041,.018,.002],cu,14,flat=.63)
# Export only original asset geometry (not the studio set).
asset=list(bpy.context.scene.objects); bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath='Brumecoque.glb',export_format='GLB',use_selection=True,export_yup=True)
bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,.03)); plane=bpy.context.object;plane.name='Studio – hors GLB';plane.data.materials.append(floor_ma)
def area(n,pos,power,color,size):
 bpy.ops.object.light_add(type='AREA',location=pos);o=bpy.context.object;o.name=n;o.data.energy=power;o.data.color=color;o.data.shape='DISK';o.data.size=size
 o.rotation_euler=(Vector((0,0,1.14))-o.location).to_track_quat('-Z','Y').to_euler()
area('Clé ivoire',(-3,-4.8,5.6),590,(1,.83,.68),4.0); area('Remplissage lagon',(3.5,-4,3.8),420,(.59,.82,1),4.5); area('Contre brun',(2.4,3.6,4.4),790,(1,.66,.42),3)
bpy.ops.object.camera_add(); C=bpy.context.object;C.data.type='ORTHO';C.data.ortho_scale=3.21
s=bpy.context.scene;s.camera=C;s.render.engine='CYCLES';s.cycles.samples=44;s.cycles.use_denoising=False;s.render.threads_mode="FIXED";s.render.threads=6
s.render.resolution_x=700;s.render.resolution_y=820;s.render.resolution_percentage=100
s.world.color=(.20,.20,.20);s.view_settings.view_transform='AgX';s.render.image_settings.file_format='PNG'
def put(pos):
 C.location=pos; C.rotation_euler=(Vector((0,0,1.34))-C.location).to_track_quat('-Z','Y').to_euler()
put((3.45,-6.8,3.44))
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('Brumecoque.blend'))
if '--render' in sys.argv:
 for nm,pos in [('trois-quarts',(3.45,-6.8,3.44)),('face',(0,-7.2,2.45)),('profil',(7.2,0,2.55))]:
  put(pos); s.render.filepath=os.path.abspath('preuves/'+nm+'.png');bpy.ops.render.render(write_still=True)
 s.view_layers[0].material_override=clay
 for nm,pos in [('trois-quarts',(3.45,-6.8,3.44)),('face',(0,-7.2,2.45)),('profil',(7.2,0,2.55))]:
  put(pos);s.render.filepath=os.path.abspath('preuves/argile-'+nm+'.png');bpy.ops.render.render(write_still=True)
