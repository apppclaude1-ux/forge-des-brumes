"""Deux lames originales. Principe seulement : Met, Crinet 14.25.1662.
Coordonnées monde Blender, Z haut, avant -Y. Aucun modèle importé.
"""
import math
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

REF = "https://www.metmuseum.org/art/collection/search/27460"
SIDE = Vector((1, 0, 0))
LOW = Vector((0, .34, .72))
HIGH = Vector((0, -.045, 1.44))
AXIS = (HIGH - LOW).normalized()
BACK = SIDE.cross(AXIS) * -1
# BACK has a positive Y and Z component; it points toward the nape.
ANGLES = (-1.05, 1.05)
SAMPLES = 38

def _material(name, srgb, metallic, rough):
    m=bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes=True
    v=tuple((x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4) for x in srgb)
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=(*v,1)
    p.inputs['Metallic'].default_value=metallic
    p.inputs['Roughness'].default_value=rough
    m.diffuse_color=(*v,1)
    return m

def _object(name, vertices, faces, material, collection, smooth=True):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(vertices,[],faces);mesh.update()
    current=bpy.data.objects.new(name,mesh);collection.objects.link(current)
    mesh.materials.append(material)
    if smooth:
        for poly in mesh.polygons:poly.use_smooth=True
    return current

def _ray_tree(horse):
    dg=bpy.context.evaluated_depsgraph_get();ev=horse.evaluated_get(dg)
    mesh=ev.to_mesh()
    try:
        vs=[ev.matrix_world@v.co for v in mesh.vertices]
        fs=[tuple(p.vertices) for p in mesh.polygons]
        assert vs and fs, 'Armure : surface du cheval vide.'
        return BVHTree.FromPolygons(vs,fs,all_triangles=False)
    finally:
        ev.to_mesh_clear()

def _surface(tree, s, theta):
    center=LOW.lerp(HIGH,s)
    radial=(BACK*math.cos(theta)+SIDE*math.sin(theta)).normalized()
    best=None
    for extra in [0,.025,-.025,.055,-.055]:
        origin=center+radial*1.35+AXIS*extra
        point,normal,idx,distance=tree.ray_cast(origin,-radial,1.80)
        if point is None:continue
        if normal.dot(radial)<0:normal=-normal
        if normal.dot(radial)<.18:continue
        if best is None or abs(extra)<best[0]:best=(abs(extra),point,normal)
        if extra==0:break
    if best is None:
        raise ValueError(f'Projection armure manquée à station {s:.3f}, angle {theta:.3f}. Ajuster LOW/HIGH au sculpt.')
    return best[1],best[2].lerp(radial,.32).normalized()

def _sheet_bounds(u, piece):
    # Crête douce sur la ligne médiane ; aile légèrement ramenée côté joue.
    rounded=(1-math.cos(u*math.pi))*0.5
    return (.055+.082*rounded,.585-.042*rounded) if piece==0 else (.519+.055*rounded,.994-.095*rounded)

def _grid(tree,piece):
    grid=[]
    for j in range(13):
        t=j/12
        for i in range(SAMPLES+1):
            u=-1+2*i/SAMPLES
            low,high=_sheet_bounds(u,piece)
            s=low+(high-low)*t
            theta=u*(1.015-.12*t+.04*piece)
            q,n=_surface(tree,s,theta)
            # La plaque supérieure passe véritablement devant la lèvre de la plaque inférieure.
            overlap=(1-t)**3*.022 if piece==1 else 0
            offset=.027+overlap+.010*math.sin(t*math.pi)*(1.0-u*u)
            grid.append((q+n*offset,n))
    return grid

def _sheet(grid,piece,metal,collection):
    row=SAMPLES+1;end=len(grid)
    a=[p for p,n in grid];b=[p-n*.017 for p,n in grid]
    faces=[]
    for j in range(12):
        for i in range(SAMPLES):
            k=j*row+i
            faces.append((k,k+row,k+row+1,k+1))
    faces+=list(tuple(end+i for i in reversed(f)) for f in faces)
    rim=list(range(row))+[j*row+SAMPLES for j in range(1,13)]+[12*row+i for i in reversed(range(SAMPLES))]+[j*row for j in reversed(range(1,12))]
    faces.extend((i,j,end+j,end+i) for i,j in zip(rim,rim[1:]+rim[:1]))
    return _object('Lame basse' if piece==0 else 'Lame haute',a+b,faces,metal,collection)

def _tube(name,path,radius,material,col,closed=True):
    vertices=[];faces=[];segments=7;n=len(path)
    for i,(p,N) in enumerate(path):
        before=(i-1)%n if closed else max(0,i-1);after=(i+1)%n if closed else min(n-1,i+1)
        tangent=(path[after][0]-path[before][0]).normalized()
        lat=tangent.cross(N).normalized()
        if lat.length<.05:lat=tangent.cross(AXIS).normalized()
        for k in range(segments):
            z=k*math.tau/segments
            vertices.append(p+(N*math.cos(z)+lat*math.sin(z))*radius)
    for i in range(n if closed else n-1):
        for k in range(segments):
            j=(i+1)%n;a=i*segments+k;b=i*segments+(k+1)%segments;c=j*segments+(k+1)%segments;d=j*segments+k
            faces.append((a,b,c,d))
    return _object(name,vertices,faces,material,col)

def _fastener(tree,piece,side,metal,leather,col):
    u=side*.87
    ss=.273 if piece==0 else .762
    vertices=[]
    for j in range(13):
        s=ss+(j/12-.48)*.055
        for i in range(2):
            theta=side*(.83+j/12*.35)+(i-.5)*.084
            q,n=_surface(tree,s,theta)
            clearance=.049 if abs(theta)<.985 else .023
            vertices.append(q+n*clearance)
    faces=[(j,j+2,j+3,j+1) for j in range(0,len(vertices)-2,2)]
    strap=_object('Courroie en cuir',vertices,faces,leather,col)
    solid=strap.modifiers.new('Épaisseur du cuir','SOLIDIFY');solid.thickness=.008
    q,n=_surface(tree,ss,u)
    path=[]
    for i in range(12):
        a=i*math.tau/12
        tangent=AXIS.cross(n).normalized()
        p=q+n*.055+(AXIS*math.cos(a)+tangent*math.sin(a))*.017
        path.append((p,n))
    ann=_tube('Anneau de courroie',path,.006,metal,col)
    return [strap,ann]

def build_neck_armor(horse_object):
    """Deux lames métalliques et quatre fixations ; objet Blender Mesh évalué.
    Retourne les objets d’armure. Aucune tête et aucun mesh préexistant modifiés.
    """
    if horse_object is None or horse_object.type!='MESH':
        raise TypeError("build_neck_armor attend le mesh Blender unifié du cheval.")
    tree=_ray_tree(horse_object)
    # Déclencher toute erreur de silhouette avant d'ajouter quoi que ce soit.
    grids=[_grid(tree,i) for i in range(2)]
    col=bpy.data.collections.new('Crinet · deux lames')
    bpy.context.scene.collection.children.link(col)
    steel=_material('Acier bleu noirci',(.27,.31,.34),.75,.39)
    brass=_material('Filet de laiton mat',(.62,.49,.30),.62,.39)
    straps=_material('Cuir sombre grainé',(.30,.19,.15),.0,.73)
    objects=[]
    for piece,g in enumerate(grids):
        objects.append(_sheet(g,piece,steel,col))
        row=SAMPLES+1
        # Un filet par lame, limité au bord libre supérieur, sans motif historique.
        path=[(p+n*.003,n) for p,n in g[12*row:13*row]]
        objects.append(_tube('Filet de laiton',path,.0065,brass,col,closed=False))
        for side in (-1,1):
            objects.extend(_fastener(tree,piece,side,brass,straps,col))
    return objects
