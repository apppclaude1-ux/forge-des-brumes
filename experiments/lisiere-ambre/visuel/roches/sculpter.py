"""Sculpte cinq familles de pierre à partir de profils dessinés pour la scène."""
from math import cos, sin, tau
from pathlib import Path
import bpy
from mathutils import Vector

D = Path(__file__).parent
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
def srgb(x):
    return x / 12.92 if x < .04045 else ((x + .055) / 1.055)**2.4
def material(name, h):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*[srgb(int(h[i:i+2],16)/255) for i in (0,2,4)], 1)
    m.use_nodes = True
    b = m.node_tree.nodes.get('Principled BSDF')
    b.inputs['Base Color'].default_value = m.diffuse_color
    b.inputs['Roughness'].default_value = .83
    return m

mats = [material(n,h) for n,h in [
    ('Veines de pied','2C435D'),('Plan bleu','4E6580'),('Corniche froide','607C95'),
    ('Surface exposée','7F9CAF'),('Ventre ardoise','3A536D'),('Joint de calcite','7AA6AF')
]]
# ui, vi (base de caméra Godot), rayon, hauteur, rotation,
# contour radial dessiné à huit sommets, arête supérieure irrégulière par sommet.
shapes = [
 ("Ecaille",-.94,-2.30,1.05,1.12,-.32,[1.06,1.22,1.08,.88,.84,.83,1.,1.14],[.99,.92,1.05,1.17,1.03,.86,.81,.95]),
 ("Porte-veine",-1.92,-1.56,1.27,1.04,.24,[1.12,1.06,.97,.86,.92,1.21,1.16,.85],[.92,1.06,1.15,1.13,1.02,.92,.82,.86]),
 ("Table",.04,-3.02,1.01,1.20,.12,[1.13,1.02,.85,.85,1.11,1.13,.91,1.03],[1.10,1.12,.98,.90,.90,1.00,1.07,1.11]),
 ("Oreille",.96,-2.01,.71,.83,.33,[1.22,1.11,.86,.78,.92,.95,1.04,1.15],[.77,.99,1.19,1.08,.86,.83,.84,.92]),
 ("Contrefort",-.56,-.88,.75,.70,.65,[.92,.94,1.12,1.12,1.03,.94,.87,1.01],[1.01,1.07,1.10,.85,.79,.78,.84,.96]),
 ("Debris",-2.65,-2.68,.56,.58,-.12,[1.02,1.06,1.12,.93,.87,1.15,.84,.91],[.92,.95,1.01,1.04,1.04,.85,.83,.88])
]
# Les trois étages ne sont pas concentriques : une base rentrée, une
# fracture oblique au milieu et un plateau ample, lisible à 36 pixels.
profiles=[
 (.73,.65,.025,0,0),
 (.96,.82,.20,.045,.02),
 (.95,.85,.47,.02,-.025),
 (.88,.81,.78,-.079,.044),
 (.62,.56,.99,-.17,.085)
]
for si,(name,u,v,r,h,rot,rad,crest) in enumerate(shapes):
    V=[]
    for j,(sx,sy,z,dx,dy) in enumerate(profiles):
        for i in range(8):
            a=rot+i*tau/8
            dz=(crest[i]-1) * (.04 if j==0 else .30 if j in (1,2) else .74)
            bend=(.035*sin(i*1.6+si))*(j!=0)
            V.append((r*(sx*rad[i]*cos(a)+dx+bend),r*(sy*rad[i]*sin(a)+dy),h*(z+dz)))
    F=[tuple(reversed(range(8)))]; M=[0]
    for j in range(len(profiles)-1):
        for i in range(8):
            k=(i+1)%8
            F.append((j*8+i,j*8+k,(j+1)*8+k,(j+1)*8+i))
            M.append([0,4 if i in (4,5,6) else 1,1 if (i+si)%4 else 4,2][j])
    F.extend(((32,33,34,35,36),(32,36,37,38,39)));M.extend((3,2 if si%3==1 else 3))
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(V,[],F);mesh.update()
    ob=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(ob)
    # glTF bascule (x, y, z) Blender en (x, z, -y) Godot.
    ob.location=(.945*u+.327*v,.327*u-.945*v,0)
    for m in mats:mesh.materials.append(m)
    for i,poly in enumerate(mesh.polygons):
        poly.material_index=M[i]
        poly.use_smooth=True
    bevel=ob.modifiers.new("Arêtes sculptées","BEVEL")
    bevel.width=.057 if si>2 else .076
    bevel.segments=3;bevel.limit_method='ANGLE';bevel.angle_limit=.25
    bevel.harden_normals=True
    wn=ob.modifiers.new("Normales pondérées","WEIGHTED_NORMAL");wn.keep_sharp=True;wn.weight=65
    # Une fine veine bleue pâle suit les arêtes proches des faces supérieures.
    bpy.context.view_layer.objects.active=ob
    ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(D/"amas-sculpte.glb"),export_format='GLB',use_selection=True,export_apply=True,export_yup=True)
