"""Assemble le corps à son étude de tête, sans détail d’armure ni asset tiers."""
import json,os,sys
from pathlib import Path
import numpy as np
import bpy,bmesh
from mathutils import Vector
ROOT=Path(__file__).parent
sys.path.insert(0,str(ROOT))
bpy.ops.wm.read_factory_settings(use_empty=True)
from tete import build_head
raw=np.load(os.environ.get('ARGILE_CORPS','/tmp/argile-corps.npz'))
def clay(name,color,rough):
    m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=(*color,1)
    p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*color,1)
    p.inputs['Roughness'].default_value=rough;p.inputs['Specular IOR Level'].default_value=.21
    return m
main=clay('Argile | corps et tête',(.34,.21,.148),.86)
under=clay('Argile | orbitale',(.28,.164,.112),.92)
def mesh(n,v,ff,mat):
    m=bpy.data.meshes.new(n);m.from_pydata(v,[],ff);m.update()
    o=bpy.data.objects.new(n,m);bpy.context.collection.objects.link(o);o.data.materials.append(mat)
    return o
def recalc(o):
    bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free()
    for f in o.data.polygons:f.use_smooth=True
def activate(ob):
    bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);bpy.context.view_layer.objects.active=ob
def tune(o,ratio,polish=0):
    activate(o)
    if polish:
        m=o.modifiers.new('Repoussé d’argile','SMOOTH');m.factor=.43;m.iterations=polish
        bpy.ops.object.modifier_apply(modifier=m.name)
    if ratio<.999:
        m=o.modifiers.new('Densité de l’étude','DECIMATE');m.ratio=ratio
        bpy.ops.object.modifier_apply(modifier=m.name)
    recalc(o)
body=mesh('ARGILE_Corps',raw['vertices'].tolist(),raw['faces'].tolist(),main);tune(body,.43,3)
heads=build_head()
for part in heads:
    for pt in part.data.vertices:
        z=pt.co.z
        top=np.clip((z-1.785)/.141,0.0,1.0)
        jaw=np.exp(-((z-1.669)/.048)**2)
        pt.co.x*=1.0+.037*float(jaw)
        pt.co.z=z-.047-.020*float(top*top)
head=next(o for o in heads if 'Anatomie' in o.name)
head.data.materials.clear();head.data.materials.append(main);tune(head,.38,1)
for o in heads:
    if o==head:continue
    for p in o.data.polygons:p.use_smooth=True
    if 'Globe' in o.name or 'globe' in o.name:
        o.data.materials.clear();o.data.materials.append(under)
# Union à la nuque uniquement : les organes distincts (paupières, globe)
# restent en objets dédiés. Compare le résultat avant de supprimer l'original.
bpy.context.view_layer.update()
activate(body);bm=body.modifiers.new('Raccord tête-nuque continu','BOOLEAN');bm.operation='UNION';bm.solver='EXACT';bm.object=head
unified=False
try:
    bpy.ops.object.modifier_apply(modifier=bm.name)
    recalc(body)
    if len(body.data.polygons)>10000:
        bpy.data.objects.remove(head,do_unlink=True);unified=True
except RuntimeError as err:
    print('Union différée :',str(err))
    leftover=body.modifiers.get('Raccord tête-nuque continu')
    if leftover:body.modifiers.remove(leftover)
root=bpy.data.objects.new('ETUDE_Argile',None);bpy.context.collection.objects.link(root)
for o in list(bpy.data.objects):
    if o.type=='MESH' and o.parent is None:o.parent=root
blend=os.environ.get('ARGILE_BLEND')
if blend:bpy.ops.wm.save_as_mainfile(filepath=blend,compress=True)
print('ARGILE_ASSET',json.dumps({'triangles_corps_source':len(raw['faces']),'faces_corps_export':len(body.data.polygons),'union_tete_cou':unified,'objets':sum(o.type=='MESH' for o in bpy.data.objects)},ensure_ascii=False))
bpy.ops.export_scene.gltf(filepath=str(ROOT/'argile.glb'),export_format='GLB',export_cameras=False,export_lights=False)
