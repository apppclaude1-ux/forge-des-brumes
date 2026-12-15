"""Trois décors créés de zéro. blender -b --python generer.py."""
import bpy,math,random,json
from math import sin,cos,pi
from pathlib import Path
from mathutils import Vector
D=Path(__file__).resolve().parent
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def tone(n,h,em=0):
    c=[int(h[i:i+2],16)/255 for i in [0,2,4]]
    c=tuple(((v+.055)/1.055)**2.4 if v>.04045 else v/12.92 for v in c)
    m=bpy.data.materials.new(n);m.use_nodes=True;m.diffuse_color=(*c,1)
    bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(*c,1);bs.inputs['Roughness'].default_value=.79
    bs.inputs['Emission Color'].default_value=(*c,1);bs.inputs['Emission Strength'].default_value=em
    return m
def color(o,m):o.data.materials.append(m);return o
def cube(n,m,p,s,rz=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=p);o=bpy.context.object;o.name=n;o.scale=s;o.rotation_euler.z=rz;return color(o,m)
def stone(n,m,p,s,ang=0,sub=1):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub,radius=1,location=p);o=bpy.context.object;o.name=n;o.scale=s;o.rotation_euler.z=ang;return color(o,m)
def pipe(n,m,p,q,r1,r2,sides=7):
    a,b=Vector(p),Vector(q);bpy.ops.mesh.primitive_cone_add(vertices=sides,radius1=r1,radius2=r2,depth=(b-a).length,location=(a+b)/2)
    o=bpy.context.object;o.name=n;o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler();return color(o,m)
def polygon(n,m,v,f):
    me=bpy.data.meshes.new(n);me.from_pydata(v,[],f);me.update();o=bpy.data.objects.new(n,me);bpy.context.collection.objects.link(o);return color(o,m)
def roof(name,m,x0,x1,y0,y1,zfun,offset=0):
    z0=zfun(x0)+offset;z1=zfun(x1)+offset
    v=[(x0,y0,z0),(x1,y0,z1),(x1,y1,z1),(x0,y1,z0),(x0,y0,z0-.046),(x1,y0,z1-.046),(x1,y1,z1-.046),(x0,y1,z0-.046)]
    return polygon(name,m,v,[(0,1,2,3),(7,6,5,4),(1,0,4,5),(2,1,5,6),(3,2,6,7),(0,3,7,4)])
def emit(name):
    bpy.context.view_layer.update()
    coords=[o.matrix_world@Vector(v) for o in bpy.context.scene.objects for v in o.bound_box]
    bounds=[[round(min(v[i] for v in coords),3),round(max(v[i] for v in coords),3)] for i in range(3)]
    groups={}
    for o in list(bpy.context.scene.objects):groups.setdefault(o.data.materials[0].name,[]).append(o)
    for n,os in groups.items():
        bpy.ops.object.select_all(action='DESELECT')
        for o in os:o.select_set(True)
        bpy.context.view_layer.objects.active=os[0]
        if len(os)>1:bpy.ops.object.join()
        os[0].name=n
    bpy.ops.export_scene.gltf(filepath=str(D/(name+'.glb')),export_format='GLB',export_lights=False,export_cameras=False)
    return dict(bounds=bounds,materials=len(groups))
def forge():
    reset();r=random.Random(137)
    wood=tone('Chêne torréfié','63463f');gold=tone('Poutres miel','99805e');plaster=tone('Enduit safran','d9b685')
    rock=[tone('Assise '+str(i),c) for i,c in enumerate(['94877a','b29c7b','bda783'])]
    tiles=[tone('Tuile '+str(i),c) for i,c in enumerate(['bf694d','d68858','a95643'])]
    teal=tone('Volets vert de cuivre','398d83');dark=tone('Intérieur','302a30');warm=tone('Verre ambré','ffad4d',1.8);coal=tone('Braises','f77730',2.4);brass=tone('Ferrures','b1814f');iron=tone('Masse de fer','576469')
    # Corps intégré, le porche et le four donnent leur façade vers -Y.
    cube('Emprise',rock[0],(0,0,.14),(3.45,2.24,.28))
    cube('Pignon fermé',plaster,(-.57,.14,.95),(1.83,1.81,1.66))
    cube('Dos atelier',wood,(.66,.91,.94),(1.48,.20,1.55))
    for x in [-1.50,-.04,1.42]:
        for y in [-.89,.94]:
            cube('Poteau',wood,(x,y,1.095),(.15,.16,1.73))
            cube('Pied en pierre',rock[1],(x,y,.25),(.26,.26,.23))
    for y in [-.93,.96]:cube('Linteau',gold,(0,y,1.91),(3.09,.18,.18))
    for x,side in [(-1.43,1),(1.36,-1),(-.035,1)]:
        pipe('Contrefiche',gold,(x,-.935,1.55),(x+side*.37,-.935,1.925),.069,.063,5)
    for i in range(8):
        x=-1.52+i*.41
        for z,off in [(.29,0),(.45,.11)]:
            if x+off<1.53:cube('Bloc assis',r.choice(rock),(x+off,-.95,z),(.382,.14,.136),r.uniform(-.035,.035))
    cube('Dormant de fenêtre',wood,(-.79,-.790,1.14),(.76,.11,.73))
    cube('Verre',warm,(-.79,-.85,1.14),(.47,.017,.50))
    for i in [-.29,.29]:cube('Volet',teal,(-.79+i,-.86,1.14),(.18,.06,.63))
    for x in [-.79]:cube('Vitrage meneau',wood,(x,-.875,1.14),(.046,.044,.53))
    cube('Vitrage dormant',wood,(-.79,-.88,1.14),(.49,.049,.043))
    # Foyer ouvert, rangées de pierres autour d'un intrados visible.
    xx=.86
    cube('Foyer dalle',rock[1],(xx,-.26,.42),(1.05,1.24,.22))
    cube('Fond du foyer',dark,(xx,.17,.89),(.99,.16,.91))
    for sx in [-1,1]:
        for i in range(4):cube('Piédroit',rock[i%3],(xx+sx*.465,-.51,.59+i*.146),(.224,.66,.132),sx*.027)
    for i in range(9):
        a=(i+.5)*pi/9;p=(xx+.458*cos(a),-.77,1.09+.458*sin(a))
        o=cube('Voussoir du foyer',rock[i%3],p,(.195,.25,.23));o.rotation_euler.y=pi/2-a
    for i in range(8):
        stone('Braises incandescentes',warm if i%3==0 else coal,(xx+r.uniform(-.26,.26),r.uniform(-.65,-.25),r.uniform(.54,.63)),(.09,.15,.036),r.random())
    cube('Cheminée',rock[0],(1.05,.51,2.42),(.42,.43,1.21))
    cube('Couronnement',rock[2],(1.05,.51,3.045),(.59,.53,.13))
    cube('Noir de cheminée',dark,(1.05,.51,3.116),(.28,.29,.012))
    # Deux grands pans et tuiles chevauchantes ; léger effet de rang, pas de lignes z-fight.
    ridge=-.30
    zfun=lambda x:2.79-abs(x-ridge)*.455
    for sx,edge in [(-1,-1.89),(1,1.89)]:
        a,b=sorted([ridge,edge]);roof('Volige continue',wood,a,b,-1.18,1.21,zfun,-.039)
        for k in range(5):
            p=ridge+(edge-ridge)*k/5;q=ridge+(edge-ridge)*(k+1)/5;aa,bb=sorted([p,q])
            for iy in range(7):
                y=-1.17+iy*.342
                roof('Tuile à lèvre',r.choices(tiles,[6,2,1])[0],aa,bb,y,y+.326,zfun,.014*(4-k))
        for y in [-1.19,1.20]:pipe('Bordure de rive',gold,(edge,y,zfun(edge)-.018),(ridge,y,2.79),.052,.049,5)
    pipe('Faîtage',tiles[2],(ridge,-1.21,2.81),(ridge,1.23,2.81),.063,.055,7)
    # Panneau/signe et enclume de seuil, pas de caractères dépendants de la police.
    cube('Enseigne',teal,(-.37,-1.14,1.67),(.49,.07,.29))
    cube('Pictogramme enclume',brass,(-.37,-1.183,1.69),(.29,.011,.05))
    cube('Pictogramme piédouche',brass,(-.37,-1.183,1.632),(.11,.011,.072))
    cube('Bloc enclume',wood,(-.22,-.45,.42),(.38,.31,.32))
    cube('Enclume',iron,(-.22,-.45,.62),(.48,.19,.095))
    return emit('forge')
def arbre():
    reset();r=random.Random(73)
    bark=tone('Tronc cannelle','825940');attr=tone('Bois vif','c2894e')
    moss=[tone('Feuillage de moisson '+str(i),h) for i,h in enumerate(['a2b458','bace6a','cfce80','95aa5b','d6d794'])]
    for k in range(6):
        a=k*pi/3;pipe('Racine en griffe',bark,(.13*cos(a),.13*sin(a),.24),(.48*cos(a),.48*sin(a),.038),.122,.017)
    path=[(0,0,.135),(.048,-.045,.64),(-.095,.045,1.25),(.05,.037,1.85),(.072,.11,2.38)]
    for i in range(4):pipe('Tronc noueux',bark,path[i],path[i+1],[.22,.177,.14,.086][i],[.173,.137,.083,.045][i],8)
    for i,(p,end) in enumerate([(path[2],(-.70,.12,2.04)),(path[2],(.68,.22,2.04)),(path[3],(-.27,-.55,2.22)),(path[2],(.11,.61,2.17))]):
        pipe('Charpentière',bark,p,end,.095,.028)
    for i,(x,y,z,s) in enumerate([(-.63,.02,2.22,.60),(.54,.17,2.43,.65),(-.26,-.46,2.36,.62),(.15,.46,2.47,.66),(-.17,.12,2.69,.67),(.32,-.34,2.68,.54),(-.53,.39,2.55,.47)]):
        stone('Couronne généreuse',moss[i%5],(x,y,z),(s,s*.91,s*.69),r.random()*pi,2)
    pipe('Cicatrice',attr,(-.105,-.121,.91),(-.11,-.154,.93),.075,.064,8)
    return emit('arbre-miel')
def minerai():
    reset();r=random.Random(19)
    slate=[tone('Gangue '+str(i),c) for i,c in enumerate(['a29a8d','887f72','c0ae97'])]
    colors=[tone('Calcite '+str(i),c) for i,c in enumerate(['fff0ce','e6d3ad','ffdf9a','aedece'])]
    # Coeur de roche irrégulier, faces volontairement larges après grattage.
    for i,(x,y,z,s) in enumerate([(0,.03,.35,(.63,.46,.39)),(-.41,.03,.28,(.29,.32,.28)),(.39,.17,.21,(.34,.34,.23)),(.08,-.37,.16,(.29,.23,.17))]):
        stone('Masque de gangue',slate[i%3],(x,y,z),s,r.random()*pi,2 if i==0 else 1)
    for i,(x,y,z,s,h) in enumerate([(-.21,-.19,.47,.108,.41),(.10,-.29,.46,.12,.32),(.22,.03,.60,.096,.32),(.006,-.03,.60,.103,.37),(.43,-.14,.36,.076,.26),(-.35,-.19,.37,.075,.28),(-.02,-.40,.26,.092,.28)]):
        e=(x+.12*(x+.10),y-.13,z+h*.66)
        pipe('Prisme ivoire',colors[i%4],(x,y,z),e,s,s*.8,5)
        pipe('Couronne acérée',colors[(i+2)%4],e,(e[0]+.018,e[1]-.05,z+h),s*.8,.012,5)
    return emit('minerai-ivoire')
if __name__=='__main__':
    report={k:f() for k,f in [('forge',forge),('arbre-miel',arbre),('minerai-ivoire',minerai)]}
    (D/'dimensions.json').write_text(json.dumps(report,indent=2,ensure_ascii=False)+'\n')
