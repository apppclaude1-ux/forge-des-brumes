"""Assemblage des plans manuels ; export Blender, puis même rig dans Godot."""
import os,sys,math
from pathlib import Path
import bpy,bmesh
from mathutils import Vector
here=Path(__file__).parent
sys.path.insert(0,str(here))
from plans import HORSE,HELM,VISOR,CHEEK_D,FORELOCK_D
base=Path(os.environ.get("EPERON_BASE", str(here.parents[2]/"cavalier-atelier"/"art"/"eperon.glb")))
if not base.exists():raise FileNotFoundError(base)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(base))
bpy.context.view_layer.update()
for o in bpy.data.objects:
    if o.type=='MESH' and any(o.name.startswith(s) for s in (
        'Joue et chanfrein','Mufle velours','Bas de la ganache','Liste cassée','Paupière ','Iris ','Naseau ',
        'Casque à nuque','Visière ombre','Visière bec','Arête de visière','Mors ','Montant ','Muserolle','Frontal de cuir')):
        o.hide_render=True
        o.hide_viewport=True
for o in list(bpy.data.objects):
    if o.hide_render and o.hide_viewport:bpy.data.objects.remove(o,do_unlink=True)
bpy.context.view_layer.update()
by=bpy.data.objects
head=by.get('TeteMonture');helmet=by.get('Tete')
assert head and helmet
def mat(prefix):
    return next(x for x in bpy.data.materials if x.name.startswith(prefix))
stone=mat('Jument');fac=mat('Plis de peau');underside=mat('Schiste sous');muzzle=mat('Naseaux');ink=mat('Encre')
rim=mat('Acier clair');rust=mat('Cuir racine');dark=mat('Cuir sombre');pine=mat('Crins bleu nuit')
eye=mat('Iris ambré');blaze=mat('Marque de peau');enamel=mat('Émail');steel=mat('Acier bleui');gold=mat('Laiton')
def create(label,v,f,materials,idx,parent,amount=.0):
    m=bpy.data.meshes.new(label)
    inverse=parent.matrix_world.inverted()
    m.from_pydata([inverse@Vector(a) for a in v],[],f);m.update()
    bm=bmesh.new();bm.from_mesh(m);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(m);bm.free()
    o=bpy.data.objects.new(label,m);bpy.context.collection.objects.link(o);o.parent=parent
    for q in materials:m.materials.append(q)
    for i,face in enumerate(m.polygons):face.material_index=idx[i];face.use_smooth=False
    if amount:
        bevel=o.modifiers.new('Biseau fin sur les arêtes','BEVEL');bevel.width=amount;bevel.segments=2;bevel.limit_method='ANGLE';bevel.angle_limit=.29
        normals=o.modifiers.new('Plans lisibles','WEIGHTED_NORMAL');normals.weight=42
    return o
def join(label,sections,materials,decide,parent,amount):
    v=[]
    for y,pts in sections:
        p=[(x,y,z) for x,z in pts];v.extend(p+[(-x,y,z) for x,z in reversed(pts[1:-1])])
    n=(len(sections[0][1])-1)*2
    f=[tuple(range(n))];c=[0]
    for j in range(len(sections)-1):
        for i in range(n):
            k=(i+1)%n;f.append((j*n+i,j*n+k,(j+1)*n+k,(j+1)*n+i))
            c.append(decide(j,min(i,n-1-i)))
    f.append(tuple(range((len(sections)-1)*n,len(sections)*n)));c.append(c[-1])
    return create(label,v,f,materials,c,parent,amount)
def plate(label,p,n,thick,material,par,bev=.0):
    k=len(p);off=Vector(n).normalized()*thick/2
    v=[Vector(a)-off for a in p]+[Vector(a)+off for a in p]
    f=[tuple(range(k)),tuple(range(k,k*2))]+[(i,(i+1)%k,(i+1)%k+k,i+k) for i in range(k)]
    return create(label,v,f,[material],[0]*len(f),par,bev)
def band(label,pts,width,depth,material,par):
    v=[]
    for p,w in zip(pts,width):
        for delz in (-w/2,w/2):v.append((p[0],p[1],p[2]+delz))
    faces=[(i,i+2,i+3,i+1) for i in range(0,len(v)-2,2)]
    o=create(label,v,faces,[material],[0]*len(faces),par)
    sd=o.modifiers.new('Épaisseur de la sangle','SOLIDIFY');sd.thickness=depth
    return o
def mirrored(seq,x):return [(x*a,b,c) for a,b,c in seq]
join('Chanfrein | neuf contours dessinés',HORSE,[stone,fac,underside,muzzle],
     lambda j,i:3 if j>=6 and i<4 else (1 if i<=1 or (i==2 and j<3) else (2 if i>=3 else 0)),head,.0056)
join('Casque | cinq couronnes polygonales',HELM,[enamel,steel],lambda j,i:1 if i==4 and j>1 else 0,helmet,.0065)
for u in (-1,1):
    for i,c in enumerate(VISOR):
        plate('Deux lèvres de la visière '+str((i,u)),mirrored(c,u),(u*.21,-1,.16),.024,steel if i==0 else enamel,helmet,.008)
    plate('Joue franche '+str(u),mirrored(CHEEK_D,u),(u,-.28,.0),.039,enamel,helmet,.009)
    gap=[(.141,-.199,2.630),(.121,-.228,2.609),(.071,-.272,2.591),(.0,-.346,2.594),(.0,-.318,2.543),(.066,-.255,2.55),(.12,-.204,2.58)]
    plate('Profondeur visible sous visière '+str(u),mirrored(gap,u),(0,-1,.12),.013,ink,helmet,.002)
    edge=[(0,-.360,2.600),(.072,-.270,2.610),(.128,-.223,2.636),(.136,-.216,2.649),(.076,-.269,2.623),(0,-.354,2.617)]
    plate('Biseau de lumière '+str(u),mirrored(edge,u),(0,-1,0),.009,rim,helmet,.003)
    brow=[(.164,-1.429,2.269),(.179,-1.464,2.261),(.156,-1.526,2.247),(.152,-1.520,2.232),(.175,-1.466,2.230),(.171,-1.429,2.239)]
    plate('Arcade et pli palpébral '+str(u),mirrored(brow,u),(u,0,0),.014,ink,head,.004)
    plate('Iris en amande '+str(u),mirrored([(.181,-1.494,2.247),(.185,-1.469,2.253),(.185,-1.451,2.246),(.185,-1.468,2.238)],u),(u,0,0),.005,eye,head,.002)
    plate('Naseau étiré '+str(u),mirrored([(.099,-1.912,2.052),(.092,-1.951,2.045),(.089,-1.962,2.030),(.097,-1.947,2.014),(.112,-1.919,2.026)],u),(u,-.30,0),.008,ink,head,.003)
    plate('Crin du front '+str(u),mirrored(FORELOCK_D,u),(0,-.4,.6),.015,pine,head,.004)
    band('Bride plate '+str(u),mirrored([(.105,-1.851,2.021),(.118,-1.732,2.096),(.158,-1.560,2.195),(.171,-1.460,2.278),(.132,-1.350,2.333)],u),
         [.025,.036,.035,.038,.025],.013,rust,head)
    band('Bordure de bouche '+str(u),mirrored([(.074,-1.988,2.008),(.1,-1.948,1.997),(.124,-1.890,1.994),(.108,-1.826,2.008)],u),
         [.009,.014,.017,.007],.005,underside,head)
    for i in range(9):
        a,b=i*math.tau/9,(i+1)*math.tau/9
        c=(u*.126,-1.755,2.040)
        xy=lambda r,t:(c[0]+u*.004*math.sin(t),c[1]+r*math.cos(t),c[2]+r*math.sin(t))
        plate('Anneau de mors '+str((u,i)),[xy(.040,a),xy(.040,b),xy(.027,b),xy(.027,a)],(u,0,0),.009,gold,head,.002)
# Liste étroite et angulaire, alignée sur le chanfrein plutôt que superposée à la joue.
plate('Liste sur le chanfrein',[(0,-1.492,2.330),(.045,-1.532,2.303),(.037,-1.612,2.257),(.018,-1.717,2.191),(.025,-1.805,2.134),(-.012,-1.785,2.149),(-.006,-1.712,2.190),(-.027,-1.611,2.260),(-.031,-1.539,2.303)],(0,-.44,.90),.008,blaze,head,.002)
if os.environ.get('EPERON_BLEND'):
    bpy.ops.wm.save_as_mainfile(filepath=os.environ['EPERON_BLEND'])
bpy.ops.export_scene.gltf(filepath=str(here/'cavalier-plans.glb'),export_format='GLB',export_cameras=False,export_lights=False)
