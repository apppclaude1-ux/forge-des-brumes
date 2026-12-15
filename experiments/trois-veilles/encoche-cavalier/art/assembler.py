"""Assemblée sculptée : cheval continu, matériaux, harnachement, chevalier."""
import math,os,sys,json
from pathlib import Path
import numpy as np
import bpy,bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree
ROOT=Path(__file__).parent
sys.path.insert(0,str(ROOT))
bpy.ops.wm.read_factory_settings(use_empty=True)
def srgb(a):
    a=np.asarray(a,dtype='float32')
    return np.where(a<.04045,a/12.92,((a+.055)/1.055)**2.4)
def mat(name,co,rough=.60,metal=0.):
    m=bpy.data.materials.new(name);m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=tuple(srgb(co))+(1.0,)
    p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal
    return m
def mesh(name,v,f,material,smooth=True):
    me=bpy.data.meshes.new(name);me.from_pydata(v,[],f);me.update()
    o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);me.materials.append(material)
    if smooth:
        for poly in me.polygons:poly.use_smooth=True
    return o
def normal(o):
    bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free()
def activate(ob):
    bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);bpy.context.view_layer.objects.active=ob
def layer(o,m,name,col):
    p=m.node_tree.nodes.get('Principled BSDF')
    n=m.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name=name
    m.node_tree.links.new(n.outputs['Color'],p.inputs['Base Color'])
    attr=o.data.color_attributes.new(name=name,type='FLOAT_COLOR',domain='POINT')
    data=np.ones((len(col),4),dtype=np.float32);data[:,:3]=np.clip(srgb(col),0,1)
    attr.data.foreach_set('color',data.ravel())
raw=np.load(os.environ.get('MONTURE_CHAMP','/tmp/encoche-monture.npz'))
coat=mat('Pelage | alezan de brume',[.54,.37,.28],.61)
horse=mesh('CHEVAL_continu',raw['vertices'].tolist(),raw['faces'].tolist(),coat,False)
normal(horse);activate(horse)
sm=horse.modifiers.new('Adoucir le grain de la grille','SMOOTH');sm.factor=.50;sm.iterations=3;bpy.ops.object.modifier_apply(modifier=sm.name)
dec=horse.modifiers.new('Densité temps réel','DECIMATE');dec.ratio=.26;bpy.ops.object.modifier_apply(modifier=dec.name)
for f in horse.data.polygons:f.use_smooth=True
coords=np.array([v.co[:] for v in horse.data.vertices],dtype=np.float32);x,y,z=coords.T;u=np.abs(x)
def exp(*args):return np.exp(-sum(q*q for q in args))
def mix(a,b,t):return a*(1-t[:,None])+b*t[:,None]
skin=np.tile(np.array([.56,.379,.279]),(len(x),1))
skin=mix(skin,np.array([.647,.473,.353]),exp((y-.24)/1.15,(z-1.43)/.48)*.82)
skin=mix(skin,np.array([.48,.319,.252]),exp((y-.49)/1.4,(z-.947)/.47)*.34)
skin=mix(skin,np.array([.126,.104,.096]),np.clip((.83-z)/.64,0,1)**1.11*.89)
muzzle=exp((y+1.934)/.221,(z-1.425)/.189)
skin=mix(skin,np.array([.393,.326,.293]),muzzle*.87)
eye=exp((y+1.059)/.146,(z-1.978)/.078,(u-.255)/.075)
skin=mix(skin,np.array([.212,.148,.118]),eye*.78)
nostril=exp((y+1.898)/.103,(z-1.510)/.047,(u-.178)/.049)
skin=mix(skin,np.array([.113,.079,.061]),nostril*.87)
ear=exp((u-.180)/.074,(y+.91)/.106,(z-2.352)/.09)
skin=mix(skin,np.array([.28,.177,.142]),ear*.54)
star=exp((x+.05+.011*np.sin(z*30))/.034,(y+1.066)/.146,(z-2.103)/.144)*np.clip((z-2.025)*22,0,1)
skin=mix(skin,np.array([.794,.706,.567]),np.clip((star-.30)*3,0,1)*.86)
sock=np.clip((.285-z+.031*np.sin(y*31+x*42))/.071,0,1)*np.clip((x-.10)*12,0,1)*np.clip((-y-.25)*13,0,1)*np.clip((z-.125)*47,0,1)
skin=mix(skin,np.array([.666,.594,.488]),sock*.96)
noise=(np.sin(x*205+z*13)*np.sin(y*281+z*26)+.32*np.sin(y*87+z*31)*np.sin(z*108+x*10))*.017
broad=(np.sin(x*18+y*23+z*15)+.37*np.sin(z*28-y*12))*.015
skin+=(noise+broad)[:,None]*np.array([.83,.75,.62])
dark=np.zeros(len(coords),dtype=np.float32)
for xx,yy,zz in raw['mouth']:
    if xx>0.08:dark=np.maximum(dark,exp((u-xx)/.03,(y-yy)/.045,(z-zz)/.021))
skin=mix(skin,np.array([.118,.086,.073]),dark*.59)
layer(horse,coat,'Toison peinte',skin)
# Les globes sont logés dans les deux orbites de la peau, pas posés devant.
for side,tag in [(1,'D'),(-1,'G')]:
    bpy.ops.mesh.primitive_uv_sphere_add(segments=36,ring_count=22,location=(side*.207,-1.061,1.982))
    o=bpy.context.object;o.name='MONTURE_oeil_'+tag;o.scale=(.088,.068,.050)
    v=np.array([v.co[:] for v in o.data.vertices],dtype=np.float32);vx=v[:,0]*side;vy=v[:,1];vz=v[:,2]
    sep=np.sqrt(((vy+.21)/.65)**2+((vz-.055)/.73)**2)
    color=np.tile([.124,.083,.061],(len(v),1))
    iris=np.clip((1.02-sep)*8,0,1)*np.clip((vx-.33)*4,0,1)
    angular=np.arctan2(vz-.05,vy+.19)
    tone=.86+np.sin(angular*28+sep*23)*.12+np.sin(sep*20)*.048
    color=mix(color,np.array([.37,.239,.130])[None,:]*tone[:,None],iris*.93)
    pupil=np.exp(-(((vy+.20)/.49)**6+((vz-.06)/.211)**6))*np.clip((vx-.45)*5,0,1)
    color=mix(color,np.array([.052,.036,.027]),pupil)
    em=mat('Iris '+tag,[.20,.12,.08],.23);o.data.materials.append(em);layer(o,em,'Iris peint',color)
    for poly in o.data.polygons:poly.use_smooth=True
# Sabots individuels en corne, ajustés au bas du paturon. Contour réellement évasé.
horn=mat('Corne | basalte',[.238,.207,.185],.62)
soft=mat('Corne claire',[.48,.423,.356],.64)
for s in (-1,1):
    for typ,xx,yy in [('avant',s*.289,-.452+(-.141 if s>0 else .125)),('arrière',s*.318,1.468+(.076 if s>0 else -.109))]:
        rings=[(xx,yy-.043,.022,.097,.113),(xx,yy-.035,.039,.096,.112),(xx,yy-.017,.074,.084,.093),(xx,yy-.006,.116,.067,.072),(xx,yy,.149,.055,.063),(xx,yy,.165,.052,.054)]
        n=22;v=[]
        for x0,y0,z0,rx,ry in rings:
            for i in range(n):
                theta=2*math.pi*i/n
                v.append((x0+rx*math.cos(theta),y0+ry*math.sin(theta),z0+.006*math.cos(2*theta)))
        faces=[tuple(range(n-1,-1,-1))]+[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(len(rings)-1) for i in range(n)]
        faces.append(tuple(range((len(rings)-1)*n,len(rings)*n)))
        o=mesh('MONTURE_sabot_'+typ+str(s),v,faces,soft if s==1 and typ=='avant' else horn)
# Mèches modelées par rubans tridimensionnels originaux.
mane=mat('Crins | graphite chaud',[.197,.143,.112],.62)
highlight=mat('Crins | mèches fumées',[.285,.208,.159],.61)
deep=mat('Crins | creux',[.125,.088,.070],.69)
def ribbon(name,pts,material,depth=.014,vertical=False):
    v=[]
    for p,w,e in pts:
        x0,y0,z0=p
        if not vertical:
            v.extend([(x0-w,y0-.014,z0-e*.55),(x0-w*.53,y0+.010,z0+e*.29),(x0,y0+.024,z0+e),(x0+w*.57,y0+.018,z0+e*.37),(x0+w,y0-.008,z0-e*.46)])
        else:
            v.extend([(x0-w,y0-.012,z0-e*.48),(x0-w*.52,y0+.011,z0+e*.13),(x0,y0+.024,z0+e),(x0+w*.57,y0+.014,z0+e*.30),(x0+w,y0-.012,z0-e*.46)])
    faces=[(i*5+j,(i+1)*5+j,(i+1)*5+j+1,i*5+j+1) for i in range(len(pts)-1) for j in range(4)]
    o=mesh(name,v,faces,material)
    mod=o.modifiers.new('Masse de crin','SOLIDIFY');mod.thickness=depth
    mod=o.modifiers.new('Lissage des crins','SUBSURF');mod.levels=2;mod.render_levels=2
    return o
for j in range(13):
    p=j/12;y=-.785+p*.75;z=2.24-.57*p
    ribbon('CRINS_nappe_'+str(j),[((.022,y,z),.065,.033),((.104,y+.08,z-.045),.068,.022),
      ((.19+.078*p,y+.15,z-.121),.053,.026),((.27+.11*p,y+.205,z-.239),.032,.015),((.25+.14*p,y+.23,z-.330),.008,.007)],
      highlight if j%5==1 else (deep if j%7==3 else mane))
for j in range(6):
    f=j/5
    ribbon('CRINS_toupet_'+str(j),[((-.112+.20*f,-.881,2.211),.040,.033),
      ((-.151+.239*f,-1.017,2.142),.040,.030),((-.195+.267*f,-1.124,2.072),.031,.020),
      ((-.207+.28*f,-1.224,2.025-.063*f),.007,.009)],highlight if j%3==0 else mane)
def tail_tube(name,stations,material,n=12):
    v=[]
    for i,(center,rx,rz) in enumerate(stations):
        prev=Vector(stations[max(i-1,0)][0]);nxt=Vector(stations[min(i+1,len(stations)-1)][0])
        direct=(nxt-prev).normalized();side=Vector((1,0,0));alt=direct.cross(side).normalized()
        for u in range(n):
            angle=math.tau*u/n
            warped=1+.040*math.cos(5*angle+i*.21)
            v.append(Vector(center)+side*math.cos(angle)*rx*warped+alt*math.sin(angle)*rz*warped)
    f=[tuple(reversed(range(n)))]+[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(len(stations)-1) for i in range(n)]
    f.append(tuple(range((len(stations)-1)*n,len(stations)*n)))
    o=mesh(name,v,f,material);normal(o)
    m=o.modifiers.new('Bords arrondis des mèches','SUBSURF');m.levels=2;m.render_levels=2
    return o
tails=[((0,1.953,1.346),.110,.079),((.02,2.105,1.31),.114,.091),((.062,2.226,1.198),.163,.111),
       ((.099,2.319,1.014),.177,.102),((.139,2.341,.823),.159,.085),((.168,2.396,.633),.147,.071),
       ((.19,2.460,.472),.095,.051),((.229,2.502,.386),.008,.012)]
tail_tube('CRINS_masse_queue',tails,deep,18)
for j in range(9):
    u=-1+2*j/8
    tail_tube('CRINS_fibre_queue '+str(j),[
     ((cx+u*rx*.84,cy+rz*(.5+.23*math.cos(u*2)),cz-.015*(u*u)),max(.007,rx*.26),max(.005,rz*.25))
     for (cx,cy,cz),rx,rz in tails[1:]],highlight if j%5==2 else mane,8)
def band(name,pts,width,thick,material,side_axis=(1,0,0)):
    v=[]
    normal=Vector(side_axis)
    for i,p in enumerate(pts):
        tangent=Vector(pts[min(i+1,len(pts)-1)])-Vector(pts[max(0,i-1)])
        a=normal.cross(tangent.normalized()).normalized()*width*.5
        v.extend([Vector(p)-a,Vector(p)+a])
    f=[(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(pts)-1)]
    o=mesh(name,v,f,material)
    m=o.modifiers.new('Épaisseur cuir','SOLIDIFY');m.thickness=thick
    m=o.modifiers.new('Bords cousus','BEVEL');m.width=.010;m.segments=2
    return o
leather=mat('Cuir rouge brun',[.287,.181,.126],.77)
hem=mat('Cuir bordé sombre',[.178,.132,.093],.72)
cloth=mat('Drap de selle vert ardoise',[.217,.343,.340],.88)
border=mat('Liseré tissé',[.502,.442,.316],.70)
gold=mat('Mors et petites garnitures',[.683,.534,.329],.40,.45)
# Toile et selle dessinées sur des sections horizontales, assise réellement sous le bassin.
def saddle_patch(name,yw,material,ends,depth):
    verts=[]
    for y0,w,z0 in yw:
        for j in range(19):
            u=(j/9)-1.
            verts.append((u*w,y0+.038*u*u,z0-(abs(u)**1.62)*ends-.019*math.cos(u*math.pi)))
    f=[(i*19+j,i*19+j+1,(i+1)*19+j+1,(i+1)*19+j) for i in range(len(yw)-1) for j in range(18)]
    o=mesh(name,verts,f,material)
    md=o.modifiers.new('Pli des panneaux','SUBSURF');md.levels=2;md.render_levels=2
    md=o.modifiers.new('Épaisseur épousée','SOLIDIFY');md.thickness=depth
    return o
bpy.context.view_layer.update()
dep=bpy.context.evaluated_depsgraph_get();ev=horse.evaluated_get(dep);sk=ev.to_mesh()
tree=BVHTree.FromPolygons([ev.matrix_world@p.co for p in sk.vertices],[tuple(p.vertices) for p in sk.polygons])
ev.to_mesh_clear()
def drape(y0,theta,thick):
    center=Vector((0,y0,1.17))
    direction=Vector((math.sin(theta),0,math.cos(theta)))
    pos,n,face,dist=tree.ray_cast(center+direction*1.38,-direction,2.3)
    if pos is None:raise ValueError(f'Harnachement : contact absent y={y0:.3f}, angle={theta:.3f}')
    return pos+n.normalized()*thick
cloth_v=[]
ROWS=15;COL=27
for j in range(ROWS):
    t=j/(ROWS-1)
    for i in range(COL):
        u=(2*i/(COL-1)-1)
        theta=u*(1.12-.13*math.cos(t*math.pi)+.04*math.sin(t*math.pi))
        y0=.035+t*1.05+(.065-.13*t)*abs(u)**1.8
        thickness=.025+.014*math.cos(t*6+u*8)**2
        cloth_v.append(drape(y0,theta,thickness))
f=[(j*COL+i,j*COL+i+1,(j+1)*COL+i+1,(j+1)*COL+i) for j in range(ROWS-1) for i in range(COL-1)]
o=mesh('BARD_Chabraque drapée au contact',cloth_v,f,cloth)
md=o.modifiers.new('Épaisseur de drap','SOLIDIFY');md.thickness=.025
saddle_patch('BARD_siege',[(-.028,.187,1.70),(.093,.312,1.715),(.24,.328,1.710),(.42,.327,1.692),(.66,.302,1.731),(.825,.239,1.765),(.891,.168,1.747)],leather,.141,.064)
for s in (-1,1):
    side=COL-1 if s>0 else 0
    band('BARD_ourlet '+str(s),[tuple(cloth_v[j*COL+side]+Vector((s*.009,0,.005))) for j in range(ROWS)],.025,.011,border)
    girth=[tuple(drape(.455,s*(.63+j*(math.pi-.62)/18),.043)) for j in range(19)]
    band('BARD_sangle '+str(s),girth,.078,.024,leather,(0,1,0))
    endpoint=(s*(.320 if s>0 else .304),-.132 if s>0 else -.176,1.990 if s>0 else 2.013)
    band('BARD_renes '+str(s),[(s*.189,-1.659,1.488),(s*.246,-1.438,1.601),(s*.295,-1.189,1.726),(s*.294,-.919,1.821),(s*.268,-.666,1.919),(s*.266,-.386,1.972),endpoint],.035,.015,leather)
    band('BARD_montant '+str(s),[(s*.189,-1.66,1.492),(s*.211,-1.43,1.614),(s*.217,-1.280,1.775),(s*.231,-1.128,1.901),(s*.165,-.899,2.14)],.031,.017,leather)
    band('BARD_frontal '+str(s),[(s*.151,-.925,2.143),(s*.099,-1.00,2.188),(0,-1.036,2.209)],.032,.015,leather)
    band('BARD_etriviere '+str(s),[(s*.307,.347,1.583),(s*.433,.324,1.274),(s*.482,.276,1.071),(s*.538,.231,.932)],.040,.018,hem)
    for name,p,r,small,rot in [('Anneau', (s*.193,-1.656,1.484),.043,.009,(0.,math.pi/2,0.)),('Étrier',(s*.548,.234,.856),.087,.014,(math.pi/2,.27,0.))]:
        bpy.ops.mesh.primitive_torus_add(major_segments=32,minor_segments=8,major_radius=r,minor_radius=small,location=p,rotation=rot)
        o=bpy.context.object;o.name='BARD_'+name+str(s);o.data.materials.append(gold)
        if name=='Étrier':o.scale=(.92,1.24,1.)
        for poly in o.data.polygons:poly.use_smooth=True
# Reprojette les deux lames originales d’Encoche en suivant la monture complète.
bpy.context.view_layer.update()
if not os.environ.get('ENC_SANS_CRINET'):
    import importlib.util
    ap=ROOT.parents[1]/'cheval-sculpture'/'art'/'armure.py'
    spec=importlib.util.spec_from_file_location('encoche_crinet',ap)
    a=importlib.util.module_from_spec(spec);spec.loader.exec_module(a)
    a.LOW=Vector((0,-.353,1.146));a.HIGH=Vector((0,-.656,1.701))
    a.AXIS=(a.HIGH-a.LOW).normalized();a.BACK=a.SIDE.cross(a.AXIS)*-1
    armor=a.build_neck_armor(horse)
    for o in armor:o.name='BARD_'+o.name
from chevalier import build_rider
rider=build_rider()
# Regroupe sans casser les coordonnées ; une seconde racine expose l'étude argile du cavalier.
def root(n):
    e=bpy.data.objects.new(n,None);bpy.context.collection.objects.link(e);return e
m_root=root('Monture');r_root=root('Chevalier')
for o in bpy.data.objects:
    if o.type=='MESH' and o not in rider and o.parent is None:
        o.parent=m_root
for o in rider:
    if o.parent is None:o.parent=r_root
study=build_rider(show_anatomy=True)
c_root=root('ArgileChevalier')
for o in study:
    o.parent=c_root
    if len(o.data.polygons)>9000:
        activate(o);dm=o.modifiers.new('Étude légère','DECIMATE');dm.ratio=.37;bpy.ops.object.modifier_apply(modifier=dm.name)
c_root.location.z=-.105
print('MONTURE',json.dumps({'triangles_source':len(raw["faces"]),'triangles_peau':len(horse.data.polygons),'objets_harnachement':sum(o.name.startswith('BARD') for o in bpy.data.objects),'objets_chevalier':len(rider)},ensure_ascii=False))
if os.getenv('ENC_BLEND'):bpy.ops.wm.save_as_mainfile(filepath=os.environ['ENC_BLEND'],compress=True)
bpy.ops.export_scene.gltf(filepath=str(ROOT/'ensemble.glb'),export_format='GLB',export_cameras=False,export_lights=False)
