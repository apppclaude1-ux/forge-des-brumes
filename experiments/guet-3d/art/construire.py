"""Formes originales. Blender 4.3 : blender -b --python art/construire.py."""
import bpy, math, random, os
from mathutils import Vector
from pathlib import Path
from math import sin, cos, pi
OUT=Path(__file__).resolve().parent
R=random.Random(137)
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def rgb(s):
    v=[int(s[i:i+2],16)/255 for i in (0,2,4)]
    return [((x+.055)/1.055)**2.4 if x>.04045 else x/12.92 for x in v]
def mat(n,c,rough=.84,emit=0):
    m=bpy.data.materials.new(n);m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*rgb(c),1)
    p.inputs['Roughness'].default_value=rough
    if emit:
        p.inputs['Emission Color'].default_value=(*rgb(c),1);p.inputs['Emission Strength'].default_value=emit
    return m
def empty(n,p=None,loc=(0,0,0)):
    o=bpy.data.objects.new(n,None);bpy.context.collection.objects.link(o);o.parent=p;o.location=loc
    return o
def mesh(n,v,f,m,p=None,loc=(0,0,0)):
    data=bpy.data.meshes.new(n);data.from_pydata(v,[],f);data.update()
    o=bpy.data.objects.new(n,data);bpy.context.collection.objects.link(o);o.parent=p;o.location=loc
    if m:data.materials.append(m)
    return o
def graft(o,n,m,p,loc,scale):
    o.name=n;o.parent=p;o.location=loc;o.scale=scale;o.data.materials.append(m);return o
def ico(n,m,loc,scale,p=None,sub=1):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub,radius=1)
    return graft(bpy.context.object,n,m,p,loc,scale)
def cube(n,m,loc,scale,p=None,tilt=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1)
    o=graft(bpy.context.object,n,m,p,loc,scale);o.rotation_euler=tilt;return o
def loft(n,m,rings,p=None,segments=10,ang=pi/10):
    v=[]
    for z,rx,ry,cx,cy in rings:
        v.extend((cx+rx*cos(i*2*pi/segments+ang),cy+ry*sin(i*2*pi/segments+ang),z) for i in range(segments))
    f=[tuple(reversed(range(segments)))]
    for j in range(len(rings)-1):
        for i in range(segments):
            k=(i+1)%segments;f.append((i+j*segments,k+j*segments,k+(j+1)*segments,i+(j+1)*segments))
    f.append(tuple(range((len(rings)-1)*segments,len(rings)*segments)))
    return mesh(n,v,f,m,p)
def rod(n,m,a,b,r1,r2,p=None,sides=7):
    a,b=Vector(a),Vector(b)
    bpy.ops.mesh.primitive_cone_add(vertices=sides,radius1=r1,radius2=r2,depth=(b-a).length)
    o=graft(bpy.context.object,n,m,p,(a+b)*.5,(1,1,1));o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler()
    return o
def plate(n,m,pts,depth,p):
    k=len(pts);v=[(x,y-depth/2,z) for x,y,z in pts]+[(x,y+depth/2,z) for x,y,z in pts]
    f=[tuple(reversed(range(k))),tuple(range(k,k*2))]+[(i,(i+1)%k,(i+1)%k+k,i+k) for i in range(k)]
    return mesh(n,v,f,m,p)
def export(name):
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',export_cameras=False,export_lights=False,export_materials='EXPORT')
def hero():
    reset()
    H=empty('Vigie');body=empty('Corps',H,(0,0,1.08));head=empty('Tete',body,(0,0,.69))
    c=mat('Manteau pétrole','2d6675');cl=mat('Revers ivoire','f6e2b3');skin=mat('Peau chaude','e3a678')
    belt=mat('Cuir prune','382b49');gold=mat('Ciré safran','f3ad42');shade=mat('Coutures orange','bb6839')
    navy=mat('Ombres de nuit','202b41');ink=mat('Yeux noirs','252038');em=mat('Orichalque','ebce81',.46,.06)
    silver=mat('Lame de sel','a7eadc',.38,.08);inner=mat('Lame profonde','4a9ea5',.44,.05)
    loft('Manteau évasé',c,[(-.29,.40,.25,0,.04),(.05,.35,.245,0,0),(.43,.48,.29,0,0),(.63,.36,.25,0,0)],body)
    loft('Ceinture',belt,[(-.07,.375,.264,0,0),(.065,.371,.266,0,0)],body)
    cube('Boucle',em,(0,-.268,.00),(.145,.065,.132),body)
    cube('Intérieur boucle',navy,(0,-.307,.00),(.064,.021,.065),body)
    for x in [-.16,.16]:
        plate('Liseré',cl,[(x-.051,-.254,.13),(x-.04,-.272,.51),(x+.062,-.25,.62),(x+.09,-.285,.31)],.025,body)
    for z in [.19,.33,.47]:ico('Bouton laiton',em,(0,-.291,z),(.041,.032,.041),body)
    cape=empty('Cape',body,(0,.285,.53))
    # Cape taillée en panneaux, deux déformations continues exportées comme morphs.
    verts=[];faces=[]
    for j in range(8):
        t=j/7
        for i in range(7):
            u=i/3-1
            verts.append((u*(.325+.119*t)-.036*t,.026+.16*t+.060*u*u*t,-t*(.94+.071*u-.077*u*u)))
    for j in range(7):
        for i in range(6):
            k=j*7+i;faces.extend([(k,k+7,k+8),(k,k+8,k+1)])
    cloak=mesh('Tissu',verts,faces,gold,cape)
    for poly in cloak.data.polygons:poly.use_smooth=True
    uv=cloak.data.uv_layers.new(name='Tissage')
    for i,loop in enumerate(cloak.data.loops):
        index=loop.vertex_index;uv.data[i].uv=((index%7)/6,(index//7)/7)
    cloak.shape_key_add(name='Basis')
    wind=cloak.shape_key_add(name='Souffle');bank=cloak.shape_key_add(name='Virage')
    for i,(x,y,z) in enumerate(verts):
        t=(i//7)/7;u=(i%7)/3-1
        wind.data[i].co.y+=.36*t*t+.050*sin(u*5+t*4)*t
        wind.data[i].co.z+=.16*t*t
        bank.data[i].co.x+=.38*t*t
        bank.data[i].co.y+=.15*u*t*t
    gold.use_backface_culling=False
    for x in [-.29,.29]:ico('Broche',em,(x,-.232,.52),(.095,.05,.083),body)
    loft('Menton et tempes',skin,[(-.025,.20,.208,0,0),(.08,.286,.245,0,0),(.35,.294,.249,0,0),(.46,.228,.210,0,0)],head,12)
    ico('Bun',navy,(0,.22,.295),(.24,.17,.27),head,2)
    for x in [-.28,.28]:
        ico('Oreille',skin,(x,-.014,.18),(.072,.055,.091),head)
        cube('Mèche',navy,(x,-.106,.266),(.07,.20,.209),head,(.04,x*.7,.0))
    ico('Nez',skin,(0,-.257,.168),(.067,.104,.074),head)
    for x,tag in [(-.127,'G'),(.127,'D')]:
        eye=empty('Oeil'+tag,head,(x,-.226,.233))
        ico('Blanc',cl,(0,0,0),(.080,.041,.056),eye,2)
        ico('Iris',ink,(0,-.041,.001),(.036,.024,.044),eye,2)
        ico('Reflet',cl,(-.015,-.056,.016),(.013,.012,.014),eye,1)
        brow=empty('Sourcil'+tag,head,(x,-.250,.321))
        cube('Ligne du sourcil',navy,(0,0,0),(.146,.034,.033),brow,(0,.11 if x<0 else -.10,0))
    mouth=empty('ExpressionBouche',head,(0,-.237,.093))
    ico('Bouche',belt,(0,0,0),(.071,.030,.023),mouth,2)
    ico('Lèvre',skin,(.011,-.011,-.019),(.048,.014,.010),mouth,1)
    loft('Chapeau à bord de houle',gold,[(.428,.491,.347,0,.016),(.470,.51,.355,0,.020),(.509,.372,.315,0,.033),(.744,.26,.23,.015,.069),(.808,.161,.147,.05,.071)],head,11)
    loft('Galon du ciré',shade,[(.505,.377,.32,0,.033),(.550,.359,.301,0,.037)],head,11)
    ico('Cocarde',em,(.31,-.18,.52),(.086,.042,.085),head,2)
    for s,tag in [(1,'D'),(-1,'G')]:
        arm=empty('Bras'+tag,body,(s*.42,-.01,.46))
        rod('Manche',c,(0,0,0),(s*.058,-.014,-.34),.137,.11,arm)
        fore=empty('Avant'+tag,arm,(s*.058,-.014,-.34))
        rod('Avant-bras',c,(0,0,0),(s*.019,-.05,-.28),.112,.095,fore)
        rod('Poignet',cl,(0,-.04,-.235),(0,-.046,-.303),.104,.104,fore)
        ico('Gant',skin,(0,-.051,-.345),(.102,.089,.111),fore,2)
        if tag=='D':
            weapon=empty('Sabre',fore,(0,-.078,-.344))
            rod('Poignée',belt,(0,0,-.14),(0,0,.13),.04,.04,weapon)
            cube('Garde',em,(0,0,.115),(.285,.091,.064),weapon,(0,.19,0))
            plate('Lame effilée',silver,[(-.07,0,.14),(.083,0,.14),(.123,0,.58),(.247,0,1.06),(.17,0,1.265),(.058,0,.983),(-.048,0,.64)],.051,weapon)
            plate('Gorge',inner,[(-.017,-.029,.208),(.053,-.029,.225),(.105,-.029,.76),(.16,-.029,1.07),(.079,-.029,.85),(.003,-.029,.54)],.009,weapon)
            weapon.rotation_euler=(1.03,-.12,-.33)
        leg=empty('Jambe'+tag,H,(s*.20,0,.855))
        rod('Pantalon',navy,(0,0,0),(0,0,-.44),.155,.109,leg)
        shin=empty('Tibia'+tag,leg,(0,0,-.408))
        loft('Botte à revers',belt,[(-.405,.14,.212,0,-.065),(-.287,.149,.207,0,-.061),(-.19,.114,.119,0,.0),(-.016,.138,.131,0,0)],shin,8)
        loft('Semelle',navy,[(-.409,.141,.205,0,-.067),(-.365,.143,.209,0,-.067)],shin,8)
    export('vigie')
def monster():
    reset();M=empty('Rochepince');S=empty('Carapace',M,(0,.04,.64))
    plum=mat('Carapace prune','76569d');vio=mat('Sous carapace','3d365d');bone=mat('Pinces lilas','ac7db1')
    aqua=mat('Cristal rivière','5ccbc5',.58,.23);glass=mat('Pointe de cristal','a5eed4',.50,.27)
    eye=mat('Yeux ambre','ffbb60',.46,.63);shade=mat('Pupille prune','281f48')
    ico('Coque',plum,(0,0,.145),(.74,.59,.56),S,2)
    ico('Dessous',vio,(0,-.018,-.102),(.63,.51,.28),S,1)
    for x,y,h in [(-.31,.1,.79),(.34,.0,.78),(.03,.24,1.12),(.02,.05,.91),(-.16,-.18,.62)]:
        rod('Quartz de sel',aqua,(x,y,.51),(x+x*.35,y+.06,h),.142,.092,S,5)
        rod('Biseau du quartz',glass,(x+x*.35,y+.06,h),(x+x*.47,y+.08,h+.114),.09,0,S,5)
    for x,z,sc in [(-.31,.121,1),(.31,.121,1),(0,.255,.67)]:
        ico('Bourrelet',vio,(x,-.502,z),(.142*sc,.109,.123*sc),S,2)
        ico('Œil',eye,(x,-.571,z),(.099*sc,.078,.082*sc),S,2)
        ico('Fente oculaire',shade,(x,-.632,z),(.027*sc,.021,.055*sc),S,1)
    for direction,t in [(1,'D'),(-1,'G')]:
        for i in range(3):
            y=(i-1)*.27
            leg=empty('Patte'+t+str(i),M,(direction*.49,y,.57))
            rod('Patte segmentée',vio,(0,0,0),(direction*.31,y*.32,-.13),.107,.086,leg)
            rod('Pied aigu',plum,(direction*.31,y*.32,-.13),(direction*.48,y*.58,-.54),.086,.034,leg)
        arm=empty('Pince'+t,M,(direction*.49,-.41,.59))
        rod('Armature',vio,(0,0,0),(direction*.20,-.31,-.02),.135,.098,arm)
        ico('Pinces',bone,(direction*.21,-.455,.01),(.22,.37,.19),arm,2)
        rod('Doigt extérieur',plum,(direction*.28,-.45,.002),(direction*.31,-.85,.034),.132,.032,arm)
        rod('Doigt intérieur',bone,(direction*.095,-.47,.05),(direction*.13,-.79,.084),.112,.028,arm)
    export('rochepince')
def village():
    reset()
    world=empty('Le Guet')
    turf=[mat('Prairie '+str(i),c) for i,c in enumerate(['7b8960','77865d','7e8d64','839166','798960'])]
    sand=[mat('Sentier '+str(i),c) for i,c in enumerate(['b5a080','b9a583','b19b7c'])]
    bank=[mat('Schiste '+str(i),c) for i,c in enumerate(['567071','657375','5e6462','70828a'])]
    bark=mat('Bois brun','62464f');wood=mat('Bois flotté','977966');dark=mat('Ombrage charpente','453f4b')
    cream=mat('Chaux calcaire','e5c7a2');white=mat('Chaux au soleil','ffe3b5');blue=mat('Chaux de mer','a8c9bc')
    brass=mat('Laiton','c39563');honey=mat('Verre éclairé','ffc56b',.42,.85)
    coral=mat('Toit terracotta','bb634f');red=mat('Tuiles sombres','964c45');gold=mat('Tuiles ambrées','db8a5d')
    tileblue=mat('Ardoise océan','446e76');tilegreen=mat('Ardoise mousse','659380');tiledark=mat('Joint ardoise','3e566a')
    plants=[mat('Aiguilles '+str(i),c) for i,c in enumerate(['3e776c','548c72','63a783','79a786','737f69'])]
    flora=[mat('Salicorne '+str(i),c) for i,c in enumerate(['b9b767','e9c780','d38680','e7dcb6'])]
    def shoreline(y):return -3.4+.55*sin(.48*y)+.33*cos(.88*y)
    def elevation(x,y):
        shore=shoreline(y)
        if x<shore:return -.56 + min(0,x-shore)*.16
        if x<shore+1.3:return -.40+.40*(x-shore)/1.3
        hill=max(0,y-1.6)*.080+max(0,x-3)*.10
        return hill+.14*sin(x*.59+y*.36)+.077*cos(y*1.10-x*.42)-.045
    for side in ['est','ouest']:
        v=[];fs=[];mi=[];mats=turf+sand+bank
        ys=[-19+i*.58 for i in range(63)]; n=36
        for j,y in enumerate(ys):
            for i in range(n):
                xx=(i/(n-1))
                if side=='est':x=shoreline(y)-.45+xx*(15.0-shoreline(y))
                else:x=-21+xx*(shoreline(y)+15.6)
                xd=x+(0 if i in (0,n-1) else R.uniform(-.13,.13));yd=y+(0 if j%(len(ys)-1)==0 else R.uniform(-.13,.13))
                z=elevation(xd,yd) if side=='est' else .45+max(0,(-xd-8))*.21+.21*sin(yd*.41+xd)-max(0,xd+10)*.39
                v.append((xd,yd,z))
        for j in range(len(ys)-1):
            for i in range(n-1):
                k=j*n+i
                tris=[(k,k+1,k+n),(k+1,k+n+1,k+n)] if (i+j)%2==0 else [(k,k+1,k+n+1),(k,k+n+1,k+n)]
                for face in tris:
                    fs.append(face)
                    x=sum(v[q][0] for q in face)/3;y=sum(v[q][1] for q in face)/3;z=sum(v[q][2] for q in face)/3
                    path=abs(x-(-.28+.47*sin(y*.49)))<(.58+.42*max(0,sin(y*.48))) or (y>1.2 and y<5.2 and -.7<x<5.1)
                    mi.append(8+R.randrange(4) if z<-.18 else 5+R.randrange(3) if path and side=='est' else R.randrange(5))
        o=mesh('Terrain '+side,v,fs,None,world)
        for m in mats:o.data.materials.append(m)
        for i,k in enumerate(mi):o.data.polygons[i].material_index=k
    def house(x,y,w,d,h,style,rot=0):
        z=elevation(x,y)
        B=empty('Maison',world,(x,y,z));B.rotation_euler.z=rot
        base=blue if style==1 else cream
        roofcols=[coral,red,gold] if style==0 else [tileblue,tiledark,tilegreen] if style==1 else [tilegreen,tileblue,brass]
        gable=h+.65*w
        cube('Socle de pierre',bank[1],(0,0,.09),(w*1.09,d*1.09,.24),B)
        cube('Mur enduit',base,(0,0,h*.48),(w,d,h),B)
        for yy in [-d/2,d/2]:
            plate('Fronton en chaux',base,[(-w/2,yy,h*.97),(w/2,yy,h*.97),(0,yy,gable-.04)],.038,B)
            rod('Poutre inclinée',dark,(-w*.54,yy,h*.98),(0,yy,gable),.065,.054,B,5)
            rod('Poutre inclinée',dark,(w*.54,yy,h*.98),(0,yy,gable),.065,.054,B,5)
        for side in [-1,1]:
            for i in range(4):
                for j in range(7):
                    y1=-d*.64+j*d*1.28/7;y2=y1+d*1.28/7+.025
                    a=i/4;b=(i+1)/4
                    wu=lambda t: side*t*w*.63
                    zz=lambda t: gable-t*(gable-h*.96)+(.014*(3-i))
                    vv=[(wu(a),y1,zz(a)),(wu(b),y1,zz(b)),(wu(b),y2,zz(b)),(wu(a),y2,zz(a))]
                    if side<0:vv.reverse()
                    ta=mesh('Tuiles façonnées',vv,[(0,1,2,3)],roofcols[R.choices([0,1,2],[7,2,1])[0]],B)
        rod('Faîtière',roofcols[1],(0,-d*.68,gable+.025),(0,d*.68,gable+.025),.066,.066,B)
        for side in [-1,1]:
            for yy in [-d*.52,d*.52]:
                cube('Colombage',wood,(w*.484*side,yy,h*.52),(.092,.083,h),B)
            rod('Rebord',wood,(w*.512*side,-d*.54,.64),(w*.512*side,d*.54,.64),.057,.055,B,5)
        yy=-d/2-.022
        cube('Porte bois fumé',dark,(0,yy,.44),(.42*w,.08,.88),B)
        for i in range(4):cube('Lame de porte',bark,((i-1.5)*.084,yy-.045,.363),(.077,.021,.67),B)
        ico('Loquet',brass,(.124,yy-.066,.464),(.036,.024,.036),B)
        for xx in [-w*.336,w*.326]:
            cube('Cadre de fenêtre',dark,(xx,yy,.67),(.29,.11,.375),B)
            cube('Verre et lumière',honey,(xx,yy-.059,.67),(.201,.025,.264),B)
            cube('Traverse fenêtre',wood,(xx,yy-.076,.67),(.236,.027,.039),B)
            cube('Montant fenêtre',wood,(xx,yy-.076,.67),(.031,.029,.280),B)
            cube('Appui',white,(xx,yy-.083,.475),(.325,.14,.065),B)
        cube('Marches',bank[3],(0,yy-.14,.13),(.65,.39,.17),B)
        if style!=2:
            cube('Cheminée',bank[1],(w*.29,d*.16,gable-.077),(.257,.28,.67),B)
            cube('Cheminée couronne',bank[3],(w*.29,d*.16,gable+.29),(.34,.34,.12),B)
        return B
    house(-1.42,3.70,1.47,1.61,1.27,0,-.12)
    house(.42,5.48,1.52,1.53,1.26,1,.08)
    house(2.14,3.60,1.30,1.49,1.11,2,.13)
    house(1.86,6.42,1.27,1.34,1.22,0,.10)
    house(-1.91,6.36,1.20,1.38,1.08,2,-.12)
    house(-.57,8.01,1.30,1.30,1.18,1,.12)
    def rock(x,y,sc,z=None):
        o=ico('Galets stratifiés',R.choice(bank),(x,y,elevation(x,y) if z is None else z),(sc,sc*R.uniform(.53,.83),sc*R.uniform(.36,.61)),world,1)
        o.rotation_euler.z=R.uniform(0,pi)
    for i in range(70):
        y=R.uniform(-10,14);x=shoreline(y)+R.uniform(-.4,.51)
        rock(x,y,R.uniform(.14,.46))
    for x,y,sc in [(3.7,-2.6,.37),(4.1,-.8,.66),(1.2,-4.32,.25),(-2.24,2.4,.24),(5.5,1.1,.69),(2.6,8.03,.39)]:rock(x,y,sc)
    def tree(x,y,sc,z=None,kind=0):
        T=empty('Pin parasol',world,(x,y,elevation(x,y) if z is None else z));T.scale=(sc,sc,sc)
        dx=R.uniform(-.2,.27);dy=R.uniform(-.13,.17)
        rod('Tronc noueux',bark,(0,0,-.07),(dx,dy,1.34),.141,.061,T)
        for i in range(3):
            a=i*2*pi/3+R.random()
            vx,vy=.42*cos(a),.40*sin(a)
            rod('Branche oblique',bark,(dx*.58,dy*.58,.75),(vx,vy,1.24),.060,.038,T)
            lob=ico('Aiguilles en coussin',plants[(i+kind)%len(plants)],(vx,vy,1.36),(.59,.53,.42),T,2);lob.rotation_euler.z=a
        ico('Coeur du parasol',plants[(kind+1)%len(plants)],(dx,dy,1.65),(.67,.62,.56),T,2)
    for x,y,h in [(4.1,-4,.95),(5.2,-3.3,1.3),(3.8,-1.7,.73),(5.6,-.4,1.1),(5.55,2.1,1.34),(6.1,4.2,1.38),(3.5,7.2,1.22),(-.2,9.95,1.05),(-2.50,7.97,.78),(-2.6,5.6,1.1),(-2.5,1.5,.71),(-2.45,-3.7,.65),(2.7,-4.8,.72),(5.74,-5.7,1.1)]:
        tree(x,y,h,kind=R.randrange(4))
    for i in range(25):
        x=R.uniform(-15,-8.7);y=R.uniform(-9,15)
        z=.45+max(0,(-x-8))*.21+.21*sin(y*.41+x)-max(0,x+10)*.39
        tree(x,y,R.uniform(.8,1.42),z,R.randrange(4))
    for i in range(39):
        x=R.uniform(-2.6,5.8);y=R.uniform(-6.3,8.4)
        if (abs(x)<1.07 and y<5) or (1.1<y<6.9 and x>-1.8 and x<4.2):continue
        for j in range(R.randrange(3,6)):
            xx=x+R.uniform(-.18,.18); yy=y+R.uniform(-.19,.19);z=elevation(xx,yy);hh=R.uniform(.12,.25)
            rod('Herbe recourbée',plants[i%4],(xx,yy,z),(xx+.06,yy+.063,z+hh),.036,.006,world,4)
            if i%4==0:ico('Fleur saline',flora[(i+j)%4],(xx+.058,yy+.061,z+hh),(.059,.057,.046),world,1)
    # Jetée et tourets forment la signature du village côtier.
    for i in range(14):
        x=-2.78-i*.212;y=2.40
        cube('Planche de jetée',wood if i%3 else bark,(x,y,-.235),(.199,1.18,.10),world,(0,.02*sin(i),.028*sin(i*2)))
    for x in [-3.35,-4.7,-5.5]:
        for y in [1.91,2.88]:rod('Pieu de jetée',bark,(x,y,-.81),(x,y,.0),.067,.056,world)
    for x,y in [(1.74,2.07),(.37,3.25),(-2.32,2.77),(2.31,4.95)]:
        z=elevation(x,y)
        loft('Tonnelet à saumure',wood,[(z,.15,.15,x,y),(z+.18,.196,.196,x,y),(z+.36,.157,.157,x,y)],world,9)
        for se in [z+.071,z+.291]:
            loft('Cerceau',dark,[(se,.177,.177,x,y),(se+.021,.178,.178,x,y)],world,9)
    for x,y in [(-2.10,1.83),(.97,2.24)]:
        z=elevation(x,y)
        cube('Table de marché',wood,(x,y,z+.45),(.58,.42,.09),world)
        for sx in [-1,1]:
            for sy in [-1,1]:
                cube('Pied table',bark,(x+sx*.215,y+sy*.154,z+.23),(.063,.061,.48),world)
        for j in range(4):
            q=ico('Galette de sel',flora[(j+1)%4],(x+(j-1.5)*.107,y+(j%2)*.08,z+.525),(.066,.077,.046),world,1)
            q.rotation_euler.z=j
    for x,y in [(-1.0,1.9),(1.8,1.15),(-4.8,2.85),(4.35,2.93)]:
        z=elevation(x,y) if x>-3.5 else -.21
        rod('Potence',dark,(x,y,z),(x,y,z+1.11),.041,.037,world,6)
        rod('Traverse',dark,(x,y,z+1.061),(x+.19,y,z+1.061),.035,.029,world,6)
        cube('Lanternon',honey,(x+.179,y,z+.90),(.114,.112,.166),world)
        loft('Chapeau de lanterne',dark,[(z+.97,.101,.101,x+.179,y),(z+1.055,.021,.021,x+.179,y)],world,6)
    # Assemble par matériau. Les objets animés des deux autres fichiers gardent leurs pivots.
    by={}
    for o in list(bpy.context.scene.objects):
        if o.type=='MESH' and len(o.data.materials)==1:by.setdefault(o.data.materials[0].name,[]).append(o)
    for n,objs in by.items():
        bpy.ops.object.select_all(action='DESELECT')
        for o in objs:o.select_set(True)
        bpy.context.view_layer.objects.active=objs[0]
        if len(objs)>1:bpy.ops.object.join()
        objs[0].name='Décor '+n
    export('village')
def resident():
    reset();root=empty('Habitante');torso=empty('Corsage',root,(0,0,.78));face=empty('Visage',torso,(0,0,.58))
    skirt=mat('Jupe terre de garance','a95062');sage=mat('Pèlerine écume','89bda6')
    linen=mat('Tablier avoine','f2d89e');skin=mat('Peau pêche','d39d7f');wood=mat('Osier miel','a77552')
    plum=mat('Souliers prune','514057');ink=mat('Yeux cassis','42314a');hair=mat('Cheveux noisette','704953')
    loft('Jupe à pans',skirt,[(-.33,.33,.23,0,0),(-.21,.303,.21,0,0),(.13,.21,.17,0,0),(.34,.295,.20,0,0),(.47,.22,.17,0,0)],torso)
    loft('Foulard',sage,[(.29,.285,.214,0,0),(.405,.267,.177,0,0),(.47,.21,.154,0,0)],torso)
    plate('Tablier',linen,[(-.12,-.169,.21),(.12,-.169,.21),(.204,-.243,-.225),(-.19,-.243,-.225)],.035,torso)
    ico('Peau',skin,(0,0,.085),(.222,.189,.253),face,2)
    ico('Chevelure',hair,(0,.036,.189),(.245,.211,.174),face,2)
    ico('Chignon',hair,(0,.116,.297),(.126,.106,.125),face,2)
    for side,tag in [(-1,'G'),(1,'D')]:
        ico('Yeux',ink,(side*.082,-.176,.10),(.036,.024,.028),face,1)
        ico('Joue',skin,(side*.167,-.121,.048),(.086,.045,.080),face)
        arm=empty('Manche'+tag,torso,(side*.254,0,.31))
        rod('Manche roulée',sage,(0,0,0),(side*.067,-.033,-.224),.090,.070,arm)
        fore=empty('Main'+tag,arm,(side*.067,-.033,-.224))
        rod('Avant-bras peau',skin,(0,0,0),(0,-.023,-.163),.060,.047,fore)
        ico('Paume',skin,(0,-.022,-.171),(.063,.052,.075),fore,1)
        leg=empty('Pied'+tag,root,(side*.112,.0,.46))
        rod('Bas de laine',plum,(0,0,0),(0,-.004,-.36),.084,.055,leg)
        ico('Sabot',wood,(0,-.062,-.397),(.089,.146,.069),leg,2)
    bucket=empty('Cabas',torso,(.02,-.324,-.08))
    loft('Panier tressé',wood,[(-.19,.137,.103,0,0),(-.03,.18,.135,0,0),(.038,.186,.136,0,0)],bucket,9)
    for i in range(3):ico('Pomme saline',sage,((i-1)*.087,-.015,.046),(.054,.052,.063),bucket,1)
    export('habitante')
if __name__=='__main__': hero();monster();village();resident()
