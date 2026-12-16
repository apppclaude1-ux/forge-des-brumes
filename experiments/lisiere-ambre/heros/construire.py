"""Orée, a wholly original procedural character. Blender 4.3, +Z up / -Y front."""
import bpy, math, sys
from pathlib import Path
from mathutils import Vector
from math import sin, cos, pi
D=Path(__file__).resolve().parent
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def mat(name,h,rough=.77,metal=0):
 c=tuple(int(h[i:i+2],16)/255 for i in (0,2,4)); c=tuple(v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4 for v in c)
 m=bpy.data.materials.new(name);m.diffuse_color=(*c,1);m.use_nodes=True
 p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*c,1);p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal
 return m
M={k:mat(k,*v) for k,v in dict(corail=('287772',),ombre=('245956',),creme=('FFE5AF',),pli=('DFB982',),peau=('BE7853',),joue=('A95E46',),cheveu=('34292C',),meche=('554047',),mousse=('274A4C',),botte=('422E2F',),semelle=('745047',),bois=('7C4F32',),laiton=('E49D43',.64,.12),ambre=('FFBE55',.53,.1),brun=('4E3030',),blanc=('FFF5DE',)).items()}
def pivot(name,xyz,parent=None):
 o=bpy.data.objects.new(name,None);bpy.context.scene.collection.objects.link(o);o.parent=parent;o.location=xyz;return o
def mesh(name,verts,faces,mat,p,smooth=True):
 d=bpy.data.meshes.new(name);d.from_pydata(verts,[],faces);d.update();o=bpy.data.objects.new(name,d);bpy.context.scene.collection.objects.link(o);o.parent=p;d.materials.append(M[mat])
 for f in d.polygons:f.use_smooth=smooth
 return o
def rings(name, rows, mat, p, n=20, warp=lambda t,i:0):
 v=[];f=[]
 for i,(z,x,y,a,b) in enumerate(rows):
  for j in range(n):
   t=2*pi*j/n;v.append((x+a*cos(t),y+b*sin(t),z+warp(t,i)))
 for i in range(len(rows)-1):
  for j in range(n):
   k=(j+1)%n;f.append((i*n+j,i*n+k,(i+1)*n+k,(i+1)*n+j))
 f += [tuple(range(n-1,-1,-1)),tuple((len(rows)-1)*n+j for j in range(n))]
 return mesh(name,v,f,mat,p)
def ball(name,loc,scale,mat,p,n=20,nr=12,yaw=0):
 x,y,z=loc;a,b,c=scale;V=[];F=[]
 for i in range(1,nr):
  ph=pi*i/nr
  for j in range(n):
   t=2*pi*j/nr*nr/n;u=a*sin(ph)*cos(t);w=b*sin(ph)*sin(t)
   V.append((x+u*cos(yaw)-w*sin(yaw),y+u*sin(yaw)+w*cos(yaw),z+c*cos(ph)))
 for i in range(nr-2):
  for j in range(n):
   k=(j+1)%n;F.append((i*n+j,(i+1)*n+j,(i+1)*n+k,i*n+k))
 V.extend([(x,y,z+c),(x,y,z-c)])
 for j in range(n):
  k=(j+1)%n; F += [(len(V)-2,j,k),(len(V)-1,(nr-2)*n+k,(nr-2)*n+j)]
 return mesh(name,V,F,mat,p)
def rod(name,a,b,r1,r2,mat,p,n=10):
 a,b=Vector(a),Vector(b); axis=(b-a).normalized(); u=axis.cross(Vector((0,1,0)))
 if u.length<.05:u=axis.cross(Vector((1,0,0)))
 u.normalize(); v=axis.cross(u);s=[]
 for base,rad in [(a,r1),(b,r2)]:
  s += [tuple(base+rad*(cos(2*pi*j/n)*u+sin(2*pi*j/n)*v)) for j in range(n)]
 return mesh(name,s,[(j,(j+1)%n,(j+1)%n+n,j+n) for j in range(n)]+[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))],mat,p)

root=pivot('Oree',(0,0,0)); body=pivot('Corps',(0,0,.76),root);head=pivot('Tete',(0,-.015,.54),body)
rings('Tunique',[(0,0,.005,.195,.13),(.035,0,.005,.217,.151),(.23,0,0,.184,.128),(.40,0,.008,.232,.145),(.49,0,.008,.18,.117),(.52,0,.008,.12,.10)],'mousse',body)
rings('Mantelet',[(.23,0,.026,.236,.153),(.31,0,.022,.265,.165),(.42,0,.010,.249,.153),(.49,0,.010,.183,.131),(.515,0,.008,.111,.094)],'corail',body,28,lambda a,i:(.021*sin(a)+.012*cos(4*a))*(1-i/4))
rings('Ourlet_mantelet',[(.226,0,.026,.235,.153),(.244,0,.026,.239,.157)],'ombre',body,28,lambda a,i:.021*sin(a)+.012*cos(4*a))
rings('Ceinturon',[(.081,0,.002,.205,.135),(.112,0,.002,.205,.135)],'bois',body)
ball('Fermoir',(0,-.151,.098),(.067,.017,.041),'laiton',body,16)
ball('Poche',(-.181,.026,.050),(.086,.091,.114),'bois',body,16)
ball('Rabat',(-.19,-.008,.11),(.092,.077,.050),'laiton',body,16)
ball('Chemise_col',(0,.0,.51),(.104,.081,.070),'peau',body)
rings('Foulard_crème',[(.485,0,-.012,.133,.107),(.510,0,-.023,.151,.126),(.550,0,-.018,.146,.119),(.569,0,-.012,.121,.1)],'creme',body,24,lambda t,i:.008*cos(2*t+.45+i*.67))
ball('Nœud',(-.13,-.018,.53),(.070,.068,.053),'pli',body)
f=pivot('Foulard',(-.14,.040,.53),body)
def ruban(name,rows,mat,p):
 v=[];f=[];n=8
 for x,y,z,w,arc in rows:
  for i in range(n+1):
   t=2*i/n-1;v.append((x+t*w,y+arc*(1-t*t),z+.025*t))
 for i in range(len(rows)-1):
  for j in range(n):
   k=i*(n+1)+j;f.append((k,k+1,k+n+2,k+n+1))
 o=mesh(name,v,f,mat,p);s=o.modifiers.new('Épaisseur textile','SOLIDIFY');s.thickness=.013
ruban('Écharpe_long_pan',[(0,0,0,.045,-.012),(-.038,.105,-.015,.066,-.018),(-.074,.211,-.074,.079,-.027),(-.108,.312,-.158,.065,-.028),(-.143,.371,-.211,.022,-.007)],'creme',f)
ruban('Écharpe_court_pan',[(.027,0,0,.037,.005),(.045,.147,-.041,.051,.014),(.032,.246,-.127,.039,.010),(.095,.280,-.165,.019,.006)],'pli',f)
rings('Visage',[(0,0,-.009,.070,.062),(.036,0,-.026,.111,.093),(.095,0,-.029,.15,.118),(.18,0,-.002,.155,.137),(.254,0,.011,.132,.122),(.294,0,.016,.076,.085)],'peau',head,24)
for S in (-1,1):
 ball('Oreille',(S*.143,-.006,.112),(.036,.024,.048),'peau',head,12)
 ball('Joue',(S*.079,-.133,.085),(.029,.008,.013),'joue',head,12)
 ball('Œil',(S*.050,-.139,.132),(.028,.014,.025),'blanc',head,14)
 ball('Iris',(S*.048,-.151,.133),(.012,.006,.017),'brun',head,12)
 ball('Éclat',(S*.047-.003,-.156,.140),(.0032,.0025,.004),'creme',head,10)
 rod('Sourcil',(S*.075,-.135,.173),(S*.024,-.147,.169),.008,.006,'cheveu',head)
ball('Nez',(0,-.149,.104),(.029,.026,.023),'peau',head,12)
rod('Sourire',(-.027,-.121,.056),(.024,-.127,.053),.0035,.0031,'joue',head,10)
rings('Couronne_de_cheveux',[(.137,0,.034,.169,.145),(.213,0,.030,.175,.149),(.274,0,.029,.156,.135),(.322,-.01,.023,.096,.083),(.337,-.013,.018,.036,.035)],'cheveu',head,28,lambda a,i:(max(0,-sin(a))*.081+.011*sin(5*a))*(1-i/4))
for x,y,z,a,b,c,rot in [(-.07,-.091,.246,.094,.069,.069,-.46),(.028,-.087,.266,.112,.066,.074,-.57),(.099,-.064,.243,.077,.062,.060,.5),(-.13,-.065,.194,.048,.045,.086,-.33)]:
 o=ball('Mèche', (x,y,z),(a,b,c),'cheveu' if x>.06 else 'meche',head,16,10,rot)
 o.rotation_euler.y=rot*.4
for s,L in [(-1,'G'),(1,'D')]:
 leg=pivot('Jambe'+L,(s*.117,.019,.78),root)
 rings('Pantalon_'+L,[(-.60,s*.013,.010,.079,.077),(-.41,s*.012,-.014,.089,.092),(-.20,s*.012,0,.101,.104),(0,0,0,.104,.104)],'mousse',leg,16)
 rings('Botte_'+L,[(-.775,s*.014,-.079,.096,.147),(-.748,s*.014,-.079,.100,.150),(-.692,s*.013,-.064,.097,.132),(-.60,s*.013,-.006,.089,.098),(-.51,s*.013,.005,.092,.090)],'botte',leg,16)
 rings('Semelle_'+L,[(-.78,s*.014,-.079,.094,.146),(-.758,s*.014,-.079,.102,.151)],'semelle',leg,16)
 ar=pivot('BrasOutil' if s>0 else 'BrasLibre',(s*.223,.0,.421),body)
 elbow=(s*.063,-.016,-.182);wrist=(s*.100,-.075,-.34)
 rod('Manche',(.0,0,.0),elbow,.101,.075,'corail',ar,16)
 ball('Coude',elbow,(.074,.076,.072),'ombre',ar,16)
 rod('Protection',elbow,wrist,.069,.047,'mousse',ar,14)
 ball('Main',wrist,(.058,.064,.066),'peau',ar,14)
 if s>0:
  outil=pivot('Outil',(s*.145,-.079,-.34),ar)
  rod('Hampe',(0,.095,-.209),(.105,-.134,.292),.033,.036,'bois',outil)
  rod('Ligature',(.069,-.054,.133),(.108,-.14,.31),.047,.048,'laiton',outil)
  coords=[(.04,-.202,.246),(.128,-.264,.332),(.252,-.213,.399),(.357,-.12,.326),(.267,-.115,.296),(.233,-.19,.262),(.154,-.15,.202)]
  vs=[(x,y+d,z) for d in (-.035,.035) for x,y,z in coords];n=len(coords)
  ob=mesh('Tête_herminette_ambre',vs,[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],'ambre',outil,False)
  mod=ob.modifiers.new('Chanfrein éclat','BEVEL');mod.width=.017;mod.segments=2
  ball('Rivet',(.15,-.241,.295),(.027,.009,.030),'creme',outil,12)
bpy.ops.export_scene.gltf(filepath=str(D/'heros.glb'),export_format='GLB',export_apply=True,export_yup=True)
if '--preview' in sys.argv:
 s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.samples=16;s.cycles.use_denoising=False;s.render.resolution_x=600;s.render.resolution_y=600;s.render.resolution_percentage=100;s.world.color=(.20,.20,.20)
 def studio(name,data,at,target):
  o=bpy.data.objects.new(name,data);s.collection.objects.link(o);o.location=at;o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler();return o
 n=bpy.data.cameras.new('Studio');n.type='ORTHO';n.ortho_scale=2.15
 s.camera=studio('Studio',n,(2.3,-4.4,4.2),(0,0,.80))
 for label,at,e,size in [('Clé',(-2,-3,4),490,3),('Contour',(2,1,3),400,2)]:
  l=bpy.data.lights.new(label,'AREA');l.energy=e;l.shape='DISK';l.size=size;studio(label,l,at,(0,0,.75))
 s.render.filepath='/tmp/lisiere-oree.png';bpy.ops.render.render(write_still=True)
