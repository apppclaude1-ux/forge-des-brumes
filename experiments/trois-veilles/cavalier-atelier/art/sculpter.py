"""L'Éperon de sel : modèle original, construit de sections et contours dessinés.
Blender : +Z haut, -Y devant. Tous les pivots sont exportés avec le modèle.
"""
import bpy, math
from mathutils import Vector
from math import sin,cos,pi,sqrt
from pathlib import Path
bpy.ops.wm.read_factory_settings(use_empty=True)
OUT=Path(__file__).parent
def color(h):
    s=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return (*[x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in s],1)
def surface(name,h,rough=.64,metal=0):
    m=bpy.data.materials.new(name);m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=color(h)
    p.inputs['Roughness'].default_value=rough
    p.inputs['Metallic'].default_value=metal
    return m
hide=surface('Jument : schiste','353943',.62)
hide_dark=surface('Schiste sous les membres','222831')
hide_lite=surface('Plis de peau','454a50')
nose=surface('Naseaux, cuir gris','697174')
ivory=surface('Marque de peau','d6c6a9')
hair=surface('Crins bleu nuit','171e29')
hair_line=surface('Crins de poignée','39434e')
hoof=surface('Corne ferrée','262a31',.39)
black=surface('Encre','151d25')
gloss=surface('Iris ambré','a67a47',.24)
leather=surface('Cuir racine','593b33')
hem=surface('Cuir sombre','322a2b')
red=surface('Laque de garance','a73e34',.46)
red_l=surface('Glaçure au soleil','c6533f',.55)
red_d=surface('Doublure grenat','602d33')
linen=surface('Laine calcaire','d9c9ad')
brass=surface('Laiton chaud','c79660',.38,.29)
armor=surface('Émail d’ivoire','ded1af',.41,.14)
steel=surface('Acier bleui','707f88',.34,.40)
edge=surface('Acier clair','c8d8d1',.31,.45)
olive=surface('Tissu foncé','303e41')
wood=surface('Hêtre sombre','694139')
def pivot(n,at,parent=None):
    e=bpy.data.objects.new(n,None);bpy.context.collection.objects.link(e)
    if parent is not None:e.parent=parent;e.location=Vector(at)-parent.matrix_world.translation
    else:e.location=at
    bpy.context.view_layer.update()
    return e
def mesh(name,verts,faces,mat,p=None,smooth=False,ids=None):
    m=bpy.data.meshes.new(name);o=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(o)
    off=p.matrix_world.translation if p else Vector()
    m.from_pydata([Vector(v)-off for v in verts],[],faces);m.update()
    for a in mat if isinstance(mat,(list,tuple)) else [mat]:m.materials.append(a)
    for i,f in enumerate(m.polygons):f.use_smooth=smooth;f.material_index=(ids[i] if isinstance(ids,list) else (ids(i) if ids else 0))
    if p:o.parent=p
    return o
def fillet(o,width=.014,segs=2):
    b=o.modifiers.new('Arêtes peintes','BEVEL');b.width=width;b.segments=segs
    b.affect='EDGES'
    n=o.modifiers.new('Plans ombrés','WEIGHTED_NORMAL');n.weight=45
    return o
def profile(n,sections,mat,p=None,N=12,interp=2,smooth=True):
    # Ligne de centres (xyz) et deux rayons. Les sections épousent la ligne,
    # ce qui donne au cou et à la tête des transitions non cylindriques.
    s=[list(a) for a in sections]
    if interp>1:
        cat=lambda a,b,c,d,t: .5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t)
        old=s;s=[]
        for i in range(len(old)-1):
            a=old[max(0,i-1)];b=old[i];c=old[i+1];d=old[min(len(old)-1,i+2)]
            for j in range(interp):s.append([cat(a[k],b[k],c[k],d[k],j/interp) if k<3 else b[k]+(c[k]-b[k])*j/interp for k in range(5)])
        s.append(old[-1])
    v=[]
    for i,(x,y,z,rx,rz) in enumerate(s):
        tangent=Vector(s[min(len(s)-1,i+1)][:3])-Vector(s[max(0,i-1)][:3]);tangent.normalize()
        lateral=Vector((1,0,0));top=tangent.cross(lateral);top.normalize();lateral=top.cross(tangent);lateral.normalize()
        for j in range(N):
            t=(2*j+1)*pi/N
            v.append(Vector((x,y,z))+lateral*max(.004,rx)*cos(t)+top*max(.004,rz)*sin(t))
    # Les faces ouvertes exhiberaient des fentes aux articulations dans la silhouette.
    f=[tuple(reversed(range(N)))]
    for k in range(len(s)-1):
        for j in range(N):
            u=(j+1)%N;f.append((k*N+j,k*N+u,(k+1)*N+u,(k+1)*N+j))
    f.append(tuple(range((len(s)-1)*N,len(s)*N)))
    o=mesh(n,v,f,mat,p,smooth)
    # Force cohérence du côté extérieur pour le rendu de Godot.
    import bmesh
    bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free()
    return o
def tube(n,coords,rs,mat,p=None,N=8):
    return profile(n,[(*co,r,r if isinstance(r,(int,float)) else r[1]) for co,r in zip(coords,rs)],mat,p,N,1,True)
def slab(name,outline,normal,depth,mat,p=None,bevel=.014):
    d=Vector(normal).normalized()*depth/2;v=[Vector(a)+side*d for side in (-1,1) for a in outline];k=len(outline)
    f=[tuple(reversed(range(k))),tuple(range(k,k*2))]+[(i,(i+1)%k,(i+1)%k+k,i+k) for i in range(k)]
    o=mesh(name,v,f,mat,p)
    import bmesh
    bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free()
    return fillet(o,bevel) if bevel else o
def line_face(n,a,b,c,mat,p):
    return mesh(n,[a,b,c],[(0,1,2),(2,1,0)],mat,p)
root=pivot('Éperon', (0,0,0))
body=pivot('CorpsMonture',(0,-.02,1.30),root)
# Volumes primaires : ventre ramené, garrot haut, croupe basse et large.
profile('Corps sculpté',[(0,1.10,1.37,.10,.17),(0,.96,1.39,.31,.31),(0,.66,1.40,.425,.365),(0,.30,1.32,.40,.335),(0,-.04,1.30,.365,.325),(0,-.40,1.38,.37,.31),(0,-.72,1.46,.325,.335),(0,-.92,1.51,.25,.256),(0,-1.03,1.53,.145,.17)],hide,body,18,3)
profile('Plastron sous le poitrail',[(0,-.63,1.31,.25,.18),(0,-.85,1.37,.265,.26),(0,-1.016,1.50,.218,.19),(0,-1.126,1.59,.114,.11)],hide_lite,body,14,2)
neck=pivot('Encolure',(0,-.76,1.52),body)
profile('Galbe de l’encolure',[(0,-.68,1.51,.29,.26),(0,-.89,1.69,.294,.31),(0,-1.04,1.89,.238,.218),(0,-1.14,2.035,.166,.183),(0,-1.25,2.184,.149,.136),(0,-1.31,2.215,.103,.086)],hide,neck,16,3)
profile('Crinière taillée',[(0,-.68,1.74,.116,.07),(0,-.77,1.93,.137,.107),(0,-.90,2.115,.115,.117),(.035,-1.03,2.245,.114,.112),(.037,-1.17,2.33,.102,.069),(.024,-1.36,2.329,.07,.040)],hair,neck,9,2,False)
for j,(y,z) in enumerate([(-.77,1.92),(-.86,2.07),(-.97,2.20),(-1.075,2.27)]):
    tube('Arête de crin ' +str(j),[(.095,y,z+.055),(.123,y+.04,z),(.089,y+.065,z-.075)],[.016,.016,.005],hair_line,neck,5)
head=pivot('TeteMonture',(0,-1.29,2.215),neck)
profile('Joue et chanfrein',[(0,-1.255,2.242,.10,.09),(0,-1.383,2.209,.181,.173),(0,-1.515,2.141,.163,.155),(0,-1.66,2.072,.125,.129),(0,-1.827,1.998,.116,.098),(0,-1.913,1.997,.108,.073),(0,-1.947,2.007,.064,.04)],hide,head,18,3)
profile('Mufle velours',[(0,-1.793,1.998,.102,.072),(0,-1.895,1.987,.125,.084),(0,-1.966,1.997,.075,.050)],nose,head,14,2)
profile('Bas de la ganache',[(0,-1.39,2.08,.104,.074),(0,-1.52,2.018,.133,.085),(0,-1.68,1.966,.099,.053),(0,-1.891,1.941,.091,.029)],hide_dark,head,12,2)
# Liste étroite asymétrique sur le front, au lieu d’un second grand aplat blanc.
marks=[(-.008,-1.487,2.284),(.043,-1.535,2.275),(.038,-1.628,2.209),(.012,-1.73,2.144),(.022,-1.82,2.100),(-.024,-1.776,2.123),(-.018,-1.654,2.195),(-.046,-1.553,2.26)]
slab('Liste cassée',marks,(0,-.45,.89),.007,ivory,head,.002)
for side,tag in [(-1,'G'),(1,'D')]:
    x=side
    ear=pivot('Oreille'+tag,(x*.111,-1.302,2.342),head)
    tip=(x*.151,-1.294,2.616)
    profile('Oreille '+tag,[(x*.105,-1.315,2.326,.056,.046),(x*.122,-1.31,2.436,.048,.039),(x*.142,-1.303,2.553,.031,.023),(*tip,.006,.007)],hide,ear,8,2)
    slab('Intérieur '+tag,[(x*.075,-1.344,2.388),(x*.163,-1.346,2.415),(x*.150,-1.315,2.581),(x*.110,-1.337,2.495)],(0,-1,0),.009,red_d,ear,.004)
    slab('Paupière '+tag,[(x*.168,-1.523,2.225),(x*.18,-1.47,2.269),(x*.173,-1.413,2.259),(x*.180,-1.447,2.215)],(x,0,0),.024,black,head,.009)
    profile('Iris '+tag,[(x*.193,-1.455,2.224,.013,.012),(x*.196,-1.457,2.243,.014,.014),(x*.19,-1.459,2.25,.006,.006)],gloss,head,9,2)
    profile('Naseau '+tag,[(x*.109,-1.894,1.997,.010,.008),(x*.115,-1.897,2.026,.018,.02),(x*.106,-1.896,2.043,.005,.01)],black,head,10,2)
    tube('Mors '+tag,[(x*.09,-1.877,1.971),(x*.141,-1.74,2.02),(x*.186,-1.49,2.168),(x*.143,-1.333,2.322)],[.017,.02,.018,.012],leather,head,8)
    tube('Montant '+tag,[(x*.136,-1.74,2.065),(x*.142,-1.742,2.01),(x*.135,-1.716,1.973)],[.012,.013,.01],brass,head,7)
tube('Muserolle',[(.137,-1.75,2.005),(.112,-1.771,2.069),(.055,-1.777,2.111),(-.037,-1.78,2.116),(-.101,-1.778,2.081),(-.138,-1.755,2.02)],[.025]*6,leather,head,8)
tube('Frontal de cuir',[(.167,-1.474,2.237),(.104,-1.488,2.276),(0,-1.50,2.292),(-.104,-1.488,2.276),(-.167,-1.474,2.237)],[.018]*5,leather,head,8)
tail=pivot('Queue',(0,1.005,1.52),body)
profile('Racine de queue',[(0,.952,1.53,.121,.11),(0,1.17,1.475,.122,.11),(-.048,1.35,1.246,.145,.104),(-.102,1.44,.973,.128,.088)],hair,tail,11,3)
end=pivot('QueueBout',(-.102,1.44,.973),tail)
profile('Mèche de queue',[(0,1.346,1.168,.136,.092),(-.10,1.435,.984,.124,.090),(-.154,1.505,.728,.119,.079),(-.105,1.65,.537,.073,.065),(-.054,1.765,.476,.017,.024)],hair,end,10,3)
for hand,dx in [(-1,-.059),(1,.061)]:
    tube('Ruban de crin '+str(hand),[(dx,1.42,1.07),(dx-.086,1.532,.82),(dx-.114,1.626,.628),(dx-.081,1.71,.542)],[.014,.018,.015,.006],hair_line,end,6)
# Quatre jambes aux longueurs, cassures et profils distincts. Pas d’objets réemployés.
for sign,tag in [(-1,'G'),(1,'D')]:
    x=sign
    top=pivot('Avant'+tag,(x*.253,-.731,1.459),body)
    profile('Épaule avant '+tag,[(x*.232,-.695,1.56,.116,.149),(x*.264,-.791,1.371,.136,.155),(x*.276,-.802,1.177,.103,.127),(x*.274,-.822,.932,.073,.077),(x*.272,-.874,.767,.064,.078)],hide,top,12,3)
    bend=pivot('GenouAvant'+tag,(x*.272,-.874,.767),top)
    profile('Canon antérieur '+tag,[(x*.272,-.870,.845,.067,.067),(x*.274,-.87,.73,.079,.067),(x*.272,-.866,.57,.047,.049),(x*.272,-.869,.327,.039,.044),(x*.271,-.886,.235,.055,.064)],hide_dark,bend,11,2)
    bt=pivot('SabotAvant'+tag,(x*.271,-.886,.235),bend)
    profile('Paturon avant '+tag,[(x*.271,-.885,.278,.055,.063),(x*.271,-.913,.155,.066,.071),(x*.269,-.940,.116,.068,.07)],hide,bt,10,2)
    profile('Sabot avant '+tag,[(x*.272,-.935,.14,.071,.075),(x*.272,-.954,.075,.088,.096),(x*.272,-.961,.018,.093,.106)],hoof,bt,10,2,False)
    top=pivot('Arriere'+tag,(x*.281,.646,1.403),body)
    profile('Cuisse arrière '+tag,[(x*.246,.71,1.565,.139,.208),(x*.283,.669,1.34,.188,.206),(x*.315,.570,1.115,.139,.155),(x*.309,.566,.991,.1,.107),(x*.284,.783,.717,.061,.084)],hide,top,13,3)
    bend=pivot('Jarret'+tag,(x*.284,.783,.717),top)
    profile('Jarret arrière '+tag,[(x*.284,.755,.806,.07,.073),(x*.284,.796,.707,.077,.089),(x*.282,.757,.576,.051,.056),(x*.282,.687,.349,.041,.045),(x*.283,.64,.232,.050,.056)],hide_dark,bend,11,2)
    bt=pivot('SabotArriere'+tag,(x*.283,.64,.232),bend)
    profile('Paturon arrière '+tag,[(x*.283,.646,.27,.055,.061),(x*.282,.614,.148,.066,.072)],hide,bt,10,2)
    profile('Sabot arrière '+tag,[(x*.281,.605,.155,.071,.073),(x*.281,.599,.078,.084,.093),(x*.281,.595,.018,.088,.101)],hoof,bt,10,2,False)
# Harnachement : selle et chabraque suivent le torse, les pans ne cachent pas les épaules.
profile('Assise de selle',[(0,-.47,1.67,.224,.051),(0,-.34,1.70,.286,.043),(0,-.093,1.726,.305,.068),(0,.225,1.734,.329,.065),(0,.416,1.772,.240,.084),(0,.49,1.775,.159,.059)],hem,body,13,3)
profile('Troussequin de bois',[(0,.302,1.742,.267,.043),(0,.387,1.79,.255,.073),(0,.46,1.81,.193,.054)],wood,body,11,2)
for sign,tag in [(-1,'G'),(1,'D')]:
    x=sign
    clothshape=[(x*.242,-.48,1.665),(x*.394,-.416,1.58),(x*.443,-.305,1.304),(x*.423,.045,1.228),(x*.428,.389,1.284),(x*.376,.518,1.455),(x*.251,.485,1.704)]
    slab('Lisière chabraque '+tag,clothshape,(x,0,.24),.040,red_d,body,.026)
    slab('Laque du pan '+tag,[(x*.397,-.39,1.557),(x*.461,-.304,1.322),(x*.443,.045,1.248),(x*.446,.379,1.311),(x*.397,.478,1.462),(x*.294,.406,1.646)],(x,0,.24),.017,red,body,.014)
    tube('Lisière claire '+tag,[(x*.468,-.310,1.34),(x*.454,.033,1.265),(x*.460,.372,1.325)],[.013,.014,.013],brass,body,6)
    tube('Sangle en biais '+tag,[(x*.266,-.35,1.71),(x*.418,-.37,1.55),(x*.437,-.382,1.29),(x*.292,-.365,1.123),(x*.071,-.33,1.02)],[.038,.042,.041,.037,.03],leather,body,7)
    tube('Collier de cuir '+tag,[(x*.215,-.92,1.85),(x*.270,-.945,1.665),(x*.268,-.979,1.496),(x*.129,-.992,1.405)], [.026,.027,.02,.019],leather,neck,7)
# Cavalier ni couronne ni drapeau : cimier courbe et manteau au long bord en biseau.
pelvis=pivot('Bassin',(0,.030,1.735),body)
profile('Hanches du manteau',[(0,.09,1.67,.219,.153),(0,.063,1.78,.233,.181),(0,.043,1.896,.196,.137)],red_d,pelvis,13,2)
torso=pivot('Buste',(0,.060,1.895),pelvis)
profile('Pourpoint',[(0,.064,1.79,.163,.140),(0,.043,1.923,.190,.158),(0,.018,2.093,.218,.17),(0,-.012,2.266,.253,.161),(0,-.032,2.364,.177,.125),(0,-.04,2.392,.10,.094)],olive,torso,14,3)
profile('Ceinture de laque',[(0,.044,1.871,.202,.171),(0,.042,1.917,.209,.168),(0,.04,1.962,.195,.162)],leather,torso,14,2)
slab('Boucle du pourpoint',[(-.05,-.135,1.865),(.05,-.135,1.865),(.059,-.135,1.954),(-.06,-.135,1.954)],(0,-1,0),.04,brass,torso,.018)
# Plastron en bouclier dessiné, pas une boîte : biseau médian saillant et plans de part et d’autre.
chest=[(0,-.204,1.985),(-.115,-.175,2.092),(-.178,-.159,2.297),(-.112,-.173,2.366),(0,-.217,2.33),(.112,-.173,2.366),(.178,-.159,2.297),(.115,-.175,2.092)]
slab('Plastron peint',chest,(0,-1,.12),.069,armor,torso,.035)
slab('Biseau du plastron',[(-.05,-.233,2.167),(0,-.270,2.086),(.068,-.221,2.18),(.012,-.247,2.315)],(0,-1,0),.015,brass,torso,.006)
for z in [2.002,2.053]:
    tube('Lamelle sous cuir '+str(z),[(-.132,-.143,z),(0,-.221,z-.035),(.132,-.143,z)],[.023]*3,steel,torso,7)
rhead=pivot('Tete',(0,-.036,2.406),torso)
profile('Cou',[(0,-.027,2.345,.097,.094),(0,-.045,2.429,.103,.092),(0,-.060,2.49,.085,.081)],red_d,rhead,12,2)
profile('Casque à nuque',[(0,-.057,2.411,.119,.083),(0,-.051,2.491,.163,.146),(0,-.046,2.612,.181,.179),(0,-.044,2.723,.159,.148),(0,-.014,2.811,.098,.103),(0,.014,2.847,.023,.032)],armor,rhead,15,3)
slab('Visière ombre',[(-.146,-.175,2.638),(-.111,-.201,2.559),(0,-.269,2.519),(.112,-.205,2.559),(.146,-.175,2.638),(0,-.282,2.613)],(0,-1,0),.035,black,rhead,.017)
slab('Visière bec',[(-.148,-.167,2.642),(-.09,-.224,2.684),(0,-.314,2.632),(.113,-.225,2.672),(.156,-.174,2.646),(0,-.312,2.586)],(0,-1,.15),.039,steel,rhead,.012)
slab('Arête de visière',[(-.12,-.223,2.649),(0,-.334,2.625),(.124,-.221,2.65),(0,-.307,2.649)],(0,-1,0),.012,edge,rhead,.004)
# Cimier court tendu en arrière, une seule courbe lisible en noir.
crest=[(0,-.137,2.756),(0,-.102,2.862),(0,-.040,2.923),(0,.079,2.926),(0,.209,2.874),(0,.279,2.776),(0,.205,2.801),(0,.117,2.812),(0,.038,2.784)]
slab('Cimier écaille',crest,(1,0,0),.075,red,rhead,.019)
tube('Crête peinte',[(.037,-.098,2.868),(.047,.000,2.917),(.047,.097,2.91),(.04,.193,2.865)],[.012,.014,.011,.005],red_l,rhead,6)
# Bras et avant-bras. Main armée à droite ; le modèle porte la lame en dessous au repos.
for sign,tag in [(-1,'G'),(1,'D')]:
    x=sign
    arm=pivot('Bras'+tag,(x*.227,-.038,2.276),torso)
    tube('Manche '+tag,[(x*.211,-.019,2.305),(x*.286,-.030,2.237),(x*.320,-.072,2.083),(x*.340,-.073,1.992)],[.109,.121,.090,.068],olive,arm,11)
    shape=[(x*.197,-.125,2.339),(x*.267,-.149,2.361),(x*.370,-.109,2.281),(x*.405,.008,2.202),(x*.349,.090,2.229),(x*.289,.139,2.312),(x*.226,.088,2.351)]
    slab('Épaulière '+tag,shape,(x,.03,.43),.068,armor,arm,.033)
    tube('Rebord épaulière '+tag,[(x*.258,-.124,2.341),(x*.353,-.104,2.28),(x*.401,.006,2.22),(x*.359,.085,2.239)],[.017,.018,.019,.016],brass,arm,7)
    elbow=pivot('Coude'+tag,(x*.34,-.073,1.992),arm)
    wristpos=(x*.429,-.143,1.765) if sign>0 else (x*.272,-.451,2.014)
    tube('Avant bras '+tag,[(x*.34,-.076,2.037),(x*.363,-.111,1.946 if sign>0 else 2.018),(x*.412,-.137,1.842) if sign>0 else (x*.301,-.333,2.012),wristpos],[.069,.082,.062,.047],steel,elbow,11)
    wrist=pivot('Poignet'+tag,wristpos,elbow)
    wx,wy,wz=wristpos
    profile('Gantelet '+tag,[(wx,wy,wz+.033,.065,.044),(wx,wy-.018,wz-.046,.067,.053),(wx,wy-.027,wz-.083,.042,.035)],hem,wrist,11,2)
    if sign>0:
        tube('Poignée peinte',[(wx,wy+.013,wz+.09),(wx,wy-.011,wz-.137)],[.036,.022],wood,wrist,9)
        tube('Pommeau',[(wx,wy+.019,wz+.058),(wx,wy+.022,wz+.121)],[.046,.034],brass,wrist,10)
        blade=[(wx,wy-.07,wz-.194),(wx+.030,wy-.109,wz-.335),(wx+.013,wy-.170,wz-.707),(wx-.064,wy-.226,wz-1.026),(wx-.15,wy-.366,wz-1.17),(wx-.104,wy-.176,wz-1.044),(wx-.050,wy-.084,wz-.713),(wx-.059,wy-.041,wz-.352)]
        slab('Lame en virgule',blade,(1,.03,0),.030,edge,wrist,.012)
        pivot('PointeLame',(wx-.15,wy-.366,wz-1.17),wrist)
        pivot('TalonLame',(wx+.015,wy-.101,wz-.345),wrist)
        slab('Nervure du dos',[(wx+.019,wy-.071,wz-.211),(wx+.043,wy-.132,wz-.444),(wx+.002,wy-.181,wz-.733),(wx-.133,wy-.337,wz-1.149),(wx-.076,wy-.155,wz-1.010),(wx-.011,wy-.097,wz-.664)],(1,.02,0),.032,steel,wrist,.006)
        tube('Garde recourbée',[(wx-.076,wy+.038,wz-.132),(wx-.046,wy-.035,wz-.162),(wx+.074,wy-.145,wz-.149),(wx+.066,wy-.210,wz-.089)],[.023,.027,.024,.014],brass,wrist,8)
    # genou et bottes du cavalier ne traversent pas la robe du cheval
    tube('Cuisse du cavalier '+tag,[(x*.155,.125,1.788),(x*.294,.012,1.692),(x*.45,-.181,1.476)],[.118,.127,.097],olive,pelvis,12)
    slab('Genou blindé '+tag,[(x*.448,-.287,1.558),(x*.518,-.222,1.532),(x*.542,-.159,1.454),(x*.475,-.173,1.388),(x*.407,-.241,1.452)],(x,-.3,0),.074,armor,pelvis,.024)
    tube('Botte à revers '+tag,[(x*.447,-.164,1.461),(x*.481,-.068,1.334),(x*.471,.039,1.174),(x*.473,.036,1.104)],[.083,.076,.059,.059],hem,pelvis,10)
    profile('Pied dans l’étrier '+tag,[(x*.474,.100,1.122,.064,.052),(x*.476,.014,1.096,.069,.061),(x*.475,-.126,1.097,.064,.043),(x*.475,-.172,1.106,.037,.027)],hem,pelvis,11,2)
    tube('Étrier du cavalier '+tag,[(x*.436,-.039,1.24),(x*.518,-.043,1.18),(x*.535,-.046,1.069),(x*.450,-.046,1.054),(x*.409,-.040,1.125),(x*.436,-.039,1.24)],[.014]*6,brass,pelvis,5)
# Cape à trois articulations. Les pans se chevauchent ; épaisseur réelle au dos.
cape1=pivot('CapeA',(0,.10,2.327),torso)
cape2=pivot('CapeB',(0,.39,2.21),cape1)
cape3=pivot('CapeC',(-.043,.635,2.06),cape2)
def cape_panel(n,rows,p):
    v=[];N=9
    for y,z,w,offset in rows:
        for i in range(N):
            u=2*i/(N-1)-1
            v.append((offset+u*w,y+.04*u+.015*cos(u*6),z-.095*abs(u)+.045*cos(u*7)-.023*sin(u*11)))
    f=[(j*N+i,j*N+i+1,(j+1)*N+i+1,(j+1)*N+i) for j in range(len(rows)-1) for i in range(N-1)]
    o=mesh(n,v,f,[red,red_d],p,True)
    sd=o.modifiers.new('Doublure grenat','SOLIDIFY');sd.thickness=.025;sd.material_offset=1;sd.material_offset_rim=1
    return o
cape_panel('Cape : épaules',[(.102,2.336,.219,0),(.239,2.324,.257,0),(.352,2.283,.292,-.008),(.425,2.226,.306,-.018)],cape1)
cape_panel('Cape : pli central',[(.361,2.274,.295,-.009),(.484,2.221,.320,-.023),(.575,2.159,.353,-.043),(.667,2.078,.367,-.055)],cape2)
cape_panel('Cape : bord oblique',[(.593,2.145,.342,-.044),(.726,2.055,.367,-.058),(.816,1.974,.374,-.074),(.916,1.881,.347,-.098)],cape3)
tube('Bordure de cape',[(.261,.907,1.81),(.144,.930,1.915),(.02,.918,1.922),(-.101,.922,1.874),(-.262,.913,1.909),(-.435,.877,1.846)],[.012,.009,.011,.01,.012,.014],brass,cape3,6)
for side in [-1,1]:
    x=side
    tube('Fermoir du manteau '+str(side),[(x*.173,-.06,2.34),(x*.193,-.111,2.29),(x*.153,-.125,2.28)],[.022,.028,.018],brass,torso,7)
bpy.ops.export_scene.gltf(filepath=str(OUT/'eperon.glb'),export_format='GLB',export_cameras=False,export_lights=False)
