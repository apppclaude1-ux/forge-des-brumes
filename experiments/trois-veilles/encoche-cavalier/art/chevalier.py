"""Chevalier original, pose en selle. Z haut, avant -Y. Sans référentiel d'image."""
import math
import bpy
from mathutils import Vector

PELVIS=(0,.48,1.78)
HEAD=(0,.32,2.77)
SHOULDER=.267
LEGS={
    s:((s*.115,.46,1.82),(s*.355,.235,1.59),(s*.46,.018,1.42),
       (s*.50,.20,1.20),(s*.52,.35,.934),(s*.52,.212,.879))
    for s in (-1,1)}
ARMS={
    -1:((-.225,.43,2.45),(-.302,.35,2.31),(-.330,.23,2.13),(-.327,.03,2.047),(-.303,-.172,2.015)),
    +1:((.225,.44,2.44),(.325,.38,2.24),(.349,.29,2.088),(.351,.081,2.016),(.318,-.122,1.988)),
}

def _mat(n,hex,metal=0.,rough=.72):
    m=bpy.data.materials.new('RIDER_'+n);m.use_nodes=True
    v=[int(hex[i:i+2],16)/255 for i in [0,2,4]]
    color=tuple((a/12.92 if a<=.04045 else ((a+.055)/1.055)**2.4) for a in v)
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=(*color,1)
    p.inputs['Metallic'].default_value=metal
    p.inputs['Roughness'].default_value=rough
    m.diffuse_color=(*color,1)
    return m

def _mesh(n,verts,faces,mat,coll,smooth=True):
    d=bpy.data.meshes.new('RIDER_'+n);d.from_pydata(verts,[],faces);d.update()
    o=bpy.data.objects.new('CAVALIER_'+n,d);coll.objects.link(o)
    d.materials.append(mat)
    if smooth:
        for f in d.polygons:f.use_smooth=True
    return o

def _uv(n,center,radii,mat,col,Q=None,rings=12,sides=22):
    Q=Q or Vector((0,0,1)).rotation_difference(Vector((0,0,1)))
    vs=[Vector(center)+Q@Vector((0,0,radii[2]))]
    for j in range(1,rings):
        t=math.pi*j/rings
        for i in range(sides):
            a=math.tau*i/sides
            vs.append(Vector(center)+Q@Vector((radii[0]*math.sin(t)*math.cos(a),radii[1]*math.sin(t)*math.sin(a),radii[2]*math.cos(t))))
    vs.append(Vector(center)+Q@Vector((0,0,-radii[2])))
    fs=[(0,1+i,1+(i+1)%sides) for i in range(sides)]
    for j in range(rings-2):
        k=1+j*sides
        for i in range(sides):
            x=k+i;y=k+(i+1)%sides
            fs.append((x,x+sides,y+sides,y))
    tail=1+(rings-2)*sides
    fs+= [(tail+i,len(vs)-1,tail+(i+1)%sides) for i in range(sides)]
    return _mesh(n,vs,fs,mat,col)

def _muscle(n,a,b,rx,ry,mat,col):
    a,b=Vector(a),Vector(b)
    Q=Vector((0,0,1)).rotation_difference((b-a).normalized())
    return _uv(n,(a+b)*.5,(rx,ry,(b-a).length*.65),mat,col,Q)

def _skin_body_parts(mat,col):
    p=[
      ('Bassin',PELVIS,(.205,.161,.155)),('Abdomen',(0,.437,1.978),(.201,.143,.223)),
      ('Thorax',(0,.410,2.225),(.249,.160,.270)),('Clavicules',(0,.428,2.392),(.271,.129,.125)),
      ('Cou',(0,.341,2.548),(.091,.096,.148))
    ]
    objs=[_uv(n,c,r,mat,col) for n,c,r in p]
    for s,v in LEGS.items():
        objs.extend((_muscle('Cuisse',v[0],v[2],.110,.128,mat,col),
         _uv('Rotule',v[2],(.084,.092,.093),mat,col),
         _muscle('Mollet',v[2],v[4],.069,.073,mat,col),
         _uv('Pied',(s*.52,.247,.873),(.070,.140,.072),mat,col)))
    for s,v in ARMS.items():
        objs.extend((_muscle('Bras',v[0],v[2],.075,.083,mat,col),
         _uv('Coude',v[2],(.062,.062,.060),mat,col),_muscle('Avant_bras',v[2],v[-1],.052,.058,mat,col),
         _uv('Main_fermée',(v[-1][0],v[-1][1]-.035,v[-1][2]),(.051,.076,.044),mat,col)))
    return objs

def _merge(name,parts,voxel,polish,col):
    previous=bpy.context.view_layer.objects.active
    selected=[o for o in bpy.context.selected_objects]
    for o in selected:o.select_set(False)
    for o in parts:o.select_set(True)
    obj=parts[0];bpy.context.view_layer.objects.active=obj
    if len(parts)>1:bpy.ops.object.join()
    obj.name='CAVALIER_'+name
    m=obj.modifiers.new('Soudure anatomique','REMESH');m.mode='VOXEL';m.voxel_size=voxel;m.use_smooth_shade=True
    bpy.ops.object.modifier_apply(modifier=m.name)
    s=obj.modifiers.new('Patine du modelé','SMOOTH');s.factor=.78;s.iterations=polish
    bpy.ops.object.modifier_apply(modifier=s.name)
    for f in obj.data.polygons:f.use_smooth=True
    for o in col.objects:o.select_set(False)
    for o in selected:
        if bpy.data.objects.get(o.name):o.select_set(True)
    if previous is not None and bpy.data.objects.get(previous.name):bpy.context.view_layer.objects.active=previous
    return obj

def _face(mat,col):
    pts=[
      ('Crâne',HEAD,(.115,.113,.154)),('Mandibule',(0,.307,2.684),(.091,.088,.082)),
      ('Menton',(0,.245,2.652),(.049,.040,.035)),
      ('Arête du nez',(0,.202,2.744),(.023,.037,.060)),('Pointe du nez',(0,.171,2.717),(.032,.030,.023)),
      ('Philtrum',(0,.218,2.691),(.044,.018,.024)),
    ]
    for s in (-1,1):
        pts.extend([('Joue',(s*.064,.235,2.714),(.046,.037,.050)),('Arcade',(s*.046,.225,2.776),(.039,.022,.021)),
        ('Oreille',(s*.107,.328,2.735),(.031,.020,.051)),('Aile_narinaire',(s*.021,.182,2.711),(.014,.019,.012))])
    return _merge('Visage_modelé',[_uv(n,p,r,mat,col) for n,p,r in pts],.004,2,col)

def _shell(name,rows,mat,col,segments=32,full=False,depth=.009):
    # rangs : hauteur, largeur radiale, profondeur radiale, centre y, angle min/max, feston
    v=[]
    for z,rx,ry,cy,lo,hi,sag in rows:
        for i in range(segments+1):
            t=i/segments;ang=lo+(hi-lo)*t
            v.append((rx*math.sin(ang),cy-ry*math.cos(ang),z+sag*math.cos(ang)))
    stride=segments+1
    f=[(j*stride+i,j*stride+i+1,(j+1)*stride+i+1,(j+1)*stride+i) for j in range(len(rows)-1) for i in range(segments)]
    o=_mesh(name,v,f,mat,col)
    solid=o.modifiers.new('Tôle à revers','SOLIDIFY');solid.thickness=depth
    rim=o.modifiers.new('Chants polis','BEVEL');rim.width=.0025;rim.segments=2
    return o

def _arm_plate(name,a,b,w,d,color,col,start=-.9,end=1.95):
    # Plaque bombée, ouverte vers le cheval. Axe sinueux, longueur raccourcie aux articulations.
    a,b=Vector(a),Vector(b);delta=b-a;axis=delta.normalized()
    forward=Vector((0,-1,0));tr=(forward-axis*(forward.dot(axis))).normalized()
    side=axis.cross(tr).normalized();V=[]
    for j in range(11):
        t=j/10;section=.72+.27*math.sin(math.pi*t)
        center=a+delta*t
        for i in range(21):
            theta=start+(end-start)*i/20
            sag=math.sin(math.pi*t)*.018
            V.append(center+side*(math.sin(theta)*w*section)+tr*(math.cos(theta)*d*section+sag))
    F=[(j*21+i,j*21+i+1,(j+1)*21+i+1,(j+1)*21+i) for j in range(10) for i in range(20)]
    o=_mesh(name,V,F,color,col)
    sol=o.modifiers.new('Métal embouti','SOLIDIFY');sol.thickness=.008
    return o

def _ribbon(name,points,width,mat,col):
    vs=[]
    for p in points:vs.extend([(p[0],p[1],p[2]-width*.5),(p[0],p[1],p[2]+width*.5)])
    o=_mesh(name,vs,[(i,i+2,i+3,i+1) for i in range(0,len(vs)-2,2)],mat,col)
    m=o.modifiers.new('Lanière doublée','SOLIDIFY');m.thickness=.004
    return o

def _cape(mat,col):
    # Tombé asymétrique en retrait de la selle. Drap modelé selon quatre tensions.
    V=[];F=[]
    for j in range(19):
        t=j/18
        for i in range(29):
            u=i/14-1
            hem=max(0,(t-.66)/.34)
            x=u*(.223+.19*t)-.096*t
            y=.526+.664*t+.034*math.cos(9*u+3*t)*(.3+t)+.107*t*u
            z=2.436-.738*t-.095*t*t+hem*.068*math.cos(7*u)-.062*abs(u)*t
            V.append((x,y,z))
    for j in range(18):
        for i in range(28):
            k=j*29+i;F.append((k,k+29,k+30,k+1))
    o=_mesh('Cape_pétrole_tombé_asymétrique',V,F,mat,col)
    s=o.modifiers.new('Drap doublé','SOLIDIFY');s.thickness=.008
    return o

def build_rider(show_anatomy=False):
    """Sculpte la pose d'assise, retourne les objets visibles créés. Ne réinitialise rien."""
    col=bpy.data.collections.new("RIDER_Étude anatomique" if show_anatomy else "RIDER_Le garde des passes")
    bpy.context.scene.collection.children.link(col)
    clay=_mat('terre chaude','9f7565',0,.86)
    fabric=_mat('chanvre pétrole','274b50',0,.88)
    skin=_mat('peau','ba8a73',0,.71)
    steel=_mat('acier noirci','455058',.68,.37)
    edge=_mat('arêtes pâlies','70767c',.66,.35)
    brass=_mat('laiton patiné','bd9862',.55,.47)
    leather=_mat('cuir des ponts','55403b',.0,.73)
    ink=_mat('ombre chaude','372a30',.0,.82)
    whites=_mat('ivoire des yeux','d0c0a3',.0,.74)
    iris=_mat('iris vert sombre','35463f',.0,.53)
    cape=_mat('drap pétrole','325c62',.0,.91)
    body=_merge('Volume_humain_continu',_skin_body_parts(clay if show_anatomy else fabric,col),.011,4,col)
    body['RIDER_bassin']=PELVIS
    body['RIDER_genou_g']=LEGS[-1][2];body['RIDER_genou_d']=LEGS[1][2]
    body['RIDER_main_g']=ARMS[-1][-1];body['RIDER_main_d']=ARMS[1][-1]
    head=_face(clay if show_anatomy else skin,col)
    if show_anatomy:
        return [body,head]
    # Les yeux fins, sourcils et lèvres sont des surfaces sculptées, non des textures.
    for s in (-1,1):
        _uv('Orbites', (s*.047,.218,2.757),(.032,.012,.014),ink,col)
        _uv('Globe',(s*.048,.207,2.756),(.025,.010,.009),whites,col)
        _uv('Iris',(s*.044,.197,2.755),(.009,.004,.008),iris,col)
        _uv('Sourcil',(s*.048,.210,2.774),(.029,.006,.007),ink,col)
        _uv('Narine',(s*.019,.158,2.705),(.006,.004,.004),ink,col)
    _uv('Lèvre supérieure',(0,.209,2.677),(.030,.008,.004),ink,col)
    # Bombe à dossier en cou et ouverture faciale évasée.
    crown=[(2.612,.116,.111,.330,1.10,math.tau-1.10,-.009),
           (2.711,.130,.128,.344,1.24,math.tau-1.24,.006),
           (2.799,.132,.131,.345,.33,math.tau-.33,-.011),
           (2.833,.139,.160,.330,0,math.tau,-.015),
           (2.893,.108,.122,.337,0,math.tau,-.009),
           (2.934,.065,.067,.346,0,math.tau,-.004),
           (2.954,.010,.011,.376,0,math.tau,-.001),
           (2.957,.002,.003,.376,0,math.tau,0)]
    _shell('Casque_ouvert',crown,steel,col,42,depth=.010)
    _shell('Visière_ouverte_bord_poli',[(2.792,.130,.138,.334,-1.025,1.025,-.008),
        (2.820,.135,.137,.342,-1.106,1.106,-.009),
        (2.834,.126,.132,.348,-1.061,1.061,-.008)],edge,col,28,depth=.009)
    _shell('Gorgerin_sous_le_menton',[(2.420,.154,.110,.376,-1.48,1.48,-.008),
        (2.494,.126,.106,.349,-1.50,1.50,-.006),
        (2.527,.103,.096,.337,-1.51,1.51,-.008)],steel,col,30,depth=.008)
    for s in [-1,1]:
        _uv('Rivet de joue',(s*.126,.300,2.702),(.012,.009,.012),brass,col)
        _ribbon('Jugulaire cuir',[(s*.103,.287,2.690),(s*.075,.267,2.641),(s*.036,.242,2.618),(0,.236,2.616)],.019,leather,col)
    cuir=[(1.935,.190,.155,.442,-1.27,1.27,-.015),
          (2.033,.206,.170,.43,-1.30,1.30,-.016),
          (2.179,.241,.180,.414,-1.39,1.39,-.029),
          (2.335,.258,.174,.412,-1.41,1.41,-.034),
          (2.417,.231,.148,.430,-1.06,1.06,-.024),
          (2.465,.139,.108,.397,-1.02,1.02,-.029)]
    _shell('Cuirasse_pointe',cuir,steel,col)
    dors=[(r[0]-.008,r[1],r[2]-.014,r[3],1.29,math.tau-1.29,-r[6]*.3) for r in cuir]
    _shell('Dosseret',dors,steel,col)
    _shell('Collier_laiton',[(2.451,.145,.115,.393,-1.0,1.0,-.024),(2.464,.141,.113,.393,-1.,1.,-.024)],brass,col)
    for z,rw,rd in [(1.961,.197,.167),(1.898,.207,.173),(1.836,.213,.169)]:
        _shell('Lame_de_taille',[(z-.047,rw+.012,rd-.002,.448,-1.11,1.11,-.023),(z+.026,rw-.013,rd,.447,-1.13,1.13,-.023)],steel,col)
    for s in (-1,1):
        # Épaules en deux feuilles superposées, manches et articulations souples dessous.
        a=ARMS[s]
        off=Vector((s*.022,-.008,.004))
        shoulder=Vector(a[0])+off
        elbow=Vector(a[2])+off
        _arm_plate('Espaulière haute',shoulder+Vector((0,0,.048)),shoulder.lerp(elbow,.63),.105,.097,steel,col,
                   -1.13 if s>0 else -2.02,2.02 if s>0 else 1.13)
        _arm_plate('Atelle du bras',shoulder.lerp(elbow,.42),shoulder.lerp(elbow,.95),.085,.087,edge,col,-1.15,1.15)
        _arm_plate('Canon d’avant-bras',Vector(a[2]).lerp(Vector(a[4]),.16),Vector(a[2]).lerp(Vector(a[4]),.88),.060,.072,steel,col,-1.63,1.63)
        _uv('Gant brun',(a[4][0],a[4][1]-.024,a[4][2]),(.056,.076,.045),leather,col)
        _uv('Pouce couvert',(a[4][0]+s*.035,a[4][1]-.035,a[4][2]+.024),(.025,.045,.024),leather,col)
        g=LEGS[s]
        _arm_plate('Cuisse armée',Vector(g[0]).lerp(Vector(g[2]),.47),Vector(g[0]).lerp(Vector(g[2]),.94),.116,.132,steel,col,-1.0,1.49)
        _uv('Genouillère en noix',(g[2][0]+s*.003,g[2][1]-.070,g[2][2]+.009),(.094,.069,.104),steel,col)
        _arm_plate('Grève',Vector(g[2]).lerp(Vector(g[4]),.17),Vector(g[2]).lerp(Vector(g[4]),.90),.079,.089,steel,col,-1.53,1.53)
        _uv('Botte et bout', (s*.52,.239,.868),(.079,.148,.072),leather,col)
        _uv('Rivet d’épaule',(s*.280,.305,2.444),(.012,.009,.013),brass,col)
        _uv('Broche de cape',(s*.180,.286,2.407),(.026,.015,.025),brass,col)
    _cape(cape,col)
    return [o for o in col.objects if o.type=='MESH']
