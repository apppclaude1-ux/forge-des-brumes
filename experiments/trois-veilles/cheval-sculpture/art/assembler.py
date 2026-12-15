"""Construit le .blend éditable et l’export temps réel à partir de la sculpture."""
import os,sys,math,json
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
def activate(ob):
    bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);bpy.context.view_layer.objects.active=ob
c=mat('Pelage | alezan fumé',[.54,.35,.26],.66)
def layer(o,m,name,col):
    p=m.node_tree.nodes.get('Principled BSDF')
    n=m.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name=name
    m.node_tree.links.new(n.outputs['Color'],p.inputs['Base Color'])
    attr=o.data.color_attributes.new(name=name,type='FLOAT_COLOR',domain='POINT')
    data=np.ones((len(col),4),dtype=np.float32);data[:,:3]=np.clip(srgb(col),0,1)
    attr.data.foreach_set('color',data.ravel())
raw=np.load(os.environ.get('HORSE_GRID','/tmp/horse-sculpture.npz'))
horse=mesh('CHEVAL | une peau continue',raw['vertices'].tolist(),raw['faces'].tolist(),c,False)
bm=bmesh.new();bm.from_mesh(horse.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(horse.data);bm.free()
activate(horse)
smooth=horse.modifiers.new('Adoucir le grain de la grille','SMOOTH');smooth.factor=.46;smooth.iterations=3
bpy.ops.object.modifier_apply(modifier=smooth.name)
inside=horse.modifiers.new('Densité buste de jeu','DECIMATE');inside.ratio=float(os.environ.get('HORSE_RATIO','.19'))
bpy.ops.object.modifier_apply(modifier=inside.name)
for f in horse.data.polygons:f.use_smooth=True
coords=np.array([v.co[:] for v in horse.data.vertices],dtype=np.float32);x,y,z=coords.T;u=np.abs(x)
def exp(*args):return np.exp(-sum(q*q for q in args))
def mix(a,b,t):return a*(1-t[:,None])+b*t[:,None]
skin=np.tile(np.array([.53,.363,.284]),(len(x),1))
coat_copper=exp((y+.40)/.79,(z-1.42)/.92)
skin=mix(skin,np.array([.605,.424,.328]),coat_copper*.86)
ganache=exp((y+.58)/.43,(z-1.48)/.25,(u-.21)/.15)
skin=mix(skin,np.array([.55,.341,.258]),ganache*.58)
greige=exp((y+1.63)/.225,(z-1.13)/.23)
skin=mix(skin,np.array([.48,.404,.365]),greige*.87)
mouth_mottles=exp((y+1.67)/.17,(z-1.09)/.14)
skin=mix(skin,np.array([.305,.257,.230]),mouth_mottles*.62)
under=exp((z-.83-.26*(.65-y))/.25,(u-.24)/.28)
skin=mix(skin,np.array([.37,.269,.213]),under*.61)
eye=exp((y+.594)/.134,(z-1.82)/.095,(u-.264)/.076)
skin=mix(skin,np.array([.254,.166,.136]),eye*.78)
nostril=exp((y+1.62)/.095,(z-1.197)/.057,(u-.176)/.057)
skin=mix(skin,np.array([.117,.089,.074]),nostril*.96)
ear=exp((u-.198)/.073,(y+.422)/.07,(z-2.317)/.156)
skin=mix(skin,np.array([.34,.198,.162]),ear*.74)
# Moucheture et variation longitudinale des poils : entièrement calculées, sans photo.
gray=(np.sin(x*206+z*13)*np.sin(y*312+z*26)+.3*np.sin(y*89+z*31)*np.sin(z*115+x*10))*.017
broad=(np.sin(x*22+y*32+z*17)+.47*np.sin(z*29-y*14))*.016
skin+=(gray+broad)[:,None]*np.array([.79,.72,.56])
# Un résidu de pigmentation au bord de la bouche, posé le long de la vraie commissure.
dark=np.zeros(len(coords),dtype=np.float32)
for xx,yy,zz in raw['mouth']:
    if xx>0.08:dark=np.maximum(dark,exp((u-xx)/.03,(y-yy)/.045,(z-zz)/.021))
skin=mix(skin,np.array([.116,.079,.068]),dark*.76)
layer(horse,c,'Pigment',skin)
# Vrai globe : iris horizontal plaqué dans l’orbite, non sphère brillante ajoutée devant la paupière.
eyes=mat('Yeux | ambre fumé',[.18,.12,.08],.20)
for side,tag in [(1,'D'),(-1,'G')]:
    bpy.ops.mesh.primitive_uv_sphere_add(segments=42,ring_count=26,location=(side*.229,-.606,1.825))
    o=bpy.context.object;o.name='Œil '+tag;o.scale=(.098,.091,.064)
    v=np.array([v.co[:] for v in o.data.vertices],dtype=np.float32);vx=v[:,0]*side;vy=v[:,1];vz=v[:,2]
    sep=np.sqrt(((vy+.21)/.64)**2+((vz-.055)/.73)**2)
    color=np.tile([.105,.075,.059],(len(v),1))
    iris=np.clip((1.02-sep)*8,0,1)*np.clip((vx-.33)*4,0,1)
    angular=np.arctan2(vz-.05,vy+.19)
    tone=.85+np.sin(angular*28+sep*23)*.12+np.sin(sep*20)*.058
    color=mix(color,np.array([.325,.206,.113])[None,:]*tone[:,None],iris*.93)
    pupil=np.exp(-(((vy+.20)/.49)**6+((vz-.06)/.211)**6))*np.clip((vx-.45)*5,0,1)
    color=mix(color,np.array([.056,.042,.034]),pupil)
    em=eyes.copy();o.data.materials.append(em);layer(o,em,'Iris peint',color)
    for poly in o.data.polygons:poly.use_smooth=True
# Oreilles et peau restent dans la même surface. Crinière et toupet sont indiqués à part,
# comme de véritables masses de crins, pas comme un autre volume d'anatomie.
mane=mat('Crins | brun graphite',[.204,.153,.127],.62)
highlight=mat('Crins | mèches fumées',[.285,.208,.159],.61)
deep=mat('Crins | interstices',[.13,.098,.086],.66)
def ribbon(name,pts,matr,depth=.012):
    coords=[]
    for p,w,e in pts:
        x,y,z=p
        coords.extend([(x-w,y-.015,z-e*.61),(x-w*.54,y+.009,z+e*.29),(x,y+.027,z+e),(x+w*.57,y+.018,z+e*.37),(x+w,y-.009,z-e*.52)])
    fs=[(i*5+j,(i+1)*5+j,(i+1)*5+j+1,i*5+j+1) for i in range(len(pts)-1) for j in range(4)]
    o=mesh(name,coords,fs,matr)
    m=o.modifiers.new('Épaisseur souple des crins','SOLIDIFY');m.thickness=depth
    m=o.modifiers.new('Courbe d’une mèche','SUBSURF');m.levels=2;m.render_levels=2
    return o
# Tresse courte de nuque ; elle n’occulte ni arcade ni passage tête-cou en clay.
for side in [-1,1]:
    for j in range(10):
        frac=j/9
        y=-.245+frac*.52
        z=2.153-frac*.25
        x=side*(.033+.118*(.65+.35*math.sin(j*.73)))
        px=side*(.16+.023*math.cos(j*.85))
        ribbon('CRINS | nappe '+str((side,j)),[
            ((x,y,z),.053,.03),((x+px*.68,y+.086,z-.08),.068,.022),
            ((x+px,y+.141,z-.162),.058,.026),((x+px*1.07,y+.202,z-.257),.040,.017),
            ((x+px*1.05,y+.239,z-.309),.009,.008)],highlight if (j+side)%5==0 else (deep if j%6==0 else mane))
for j in range(7):
    f=j/6
    ribbon('CRINS | toupet '+str(j),[
      ((-.13+.20*f,-.392,2.104),.046,.029),((-.157+.25*f,-.537,2.085),.042,.035),
      ((-.149+.25*f,-.684,1.98+.015*math.cos(j)),.036,.025),
      ((-.204+.29*f,-.797,1.879-.050*f),.028,.019),
      ((-.23+.29*f,-.853,1.850-.039*f),.004,.008)],highlight if j%3==0 else mane,.01)
# Construction des deux lames, projetées sur le mesh même qui part dans le moteur.
bpy.context.view_layer.update()
if not os.environ.get('HORSE_SANS_ARMURE'):
    from armure import build_neck_armor
    armor=build_neck_armor(horse)
    print('ARMURE_OBJS',len(armor))
ACTIVE=Path(os.environ.get('HORSE_EXPORT',str(ROOT/'buste.glb')))
if os.environ.get('HORSE_BLEND'):
    bpy.ops.wm.save_as_mainfile(filepath=os.environ['HORSE_BLEND'],compress=True)
print('SCULPT',json.dumps({'source_triangles':len(raw['faces']),'jeu_triangles':len(horse.data.polygons),'sommets':len(horse.data.vertices),'objet':horse.name},ensure_ascii=False))
bpy.ops.export_scene.gltf(filepath=str(ACTIVE),export_format='GLB',export_cameras=False,export_lights=False)
