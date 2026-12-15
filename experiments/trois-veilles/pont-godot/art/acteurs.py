"""Meshes originaux du Pont des Salines. Blender -b --python acteurs.py."""
import bpy, math, sys
from pathlib import Path
from mathutils import Vector
from math import sin,cos,pi
OUT=Path(__file__).resolve().parent
def reset(): bpy.ops.wm.read_factory_settings(use_empty=True)
def rgb(s):
 c=[int(s[i:i+2],16)/255 for i in [0,2,4]]
 return tuple(((v+.055)/1.055)**2.4 if v>.04045 else v/12.92 for v in c)
def mat(n,c,rough=.72,light=0):
 m=bpy.data.materials.new(n);m.use_nodes=True;p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*rgb(c),1);p.inputs['Roughness'].default_value=rough
 if light:p.inputs['Emission Color'].default_value=(*rgb(c),1);p.inputs['Emission Strength'].default_value=light
 return m
def empty(n,parent=None,loc=(0,0,0)):
 o=bpy.data.objects.new(n,None);bpy.context.collection.objects.link(o);o.parent=parent;o.location=loc
 return o
def mesh(n,v,f,m,p=None):
 d=bpy.data.meshes.new(n);d.from_pydata(v,[],f);d.update();o=bpy.data.objects.new(n,d);bpy.context.collection.objects.link(o);o.parent=p;d.materials.append(m);return o
def obj(n,m,loc,dimensions,p):
 o=bpy.context.object;o.name=n;o.parent=p;o.location=loc;o.scale=dimensions;o.data.materials.append(m);return o
def ico(n,m,loc,d,p,sub=1):
 bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub,radius=1);return obj(n,m,loc,d,p)
def box(n,m,loc,d,p):
 bpy.ops.mesh.primitive_cube_add(size=1);return obj(n,m,loc,d,p)
def spar(n,m,a,b,r1,r2,p,sides=7):
 a,b=Vector(a),Vector(b)
 bpy.ops.mesh.primitive_cone_add(vertices=sides,radius1=r1,radius2=r2,depth=(b-a).length)
 o=obj(n,m,(a+b)*.5,(1,1,1),p);o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler();return o
def loft(n,m,rings,p,N=8,axis='z'):
 V=[]
 for depth,r1,r2,c1,c2 in rings:
  for i in range(N):
   a=(i+.5)*2*pi/N;A=c1+r1*cos(a);B=c2+r2*sin(a)
   V.append((A,B,depth) if axis=='z' else (A,-depth,B))
 F=[tuple(reversed(range(N)))]
 for j in range(len(rings)-1):
  F.extend((i+j*N,(i+1)%N+j*N,(i+1)%N+(j+1)*N,i+(j+1)*N) for i in range(N))
 F.append(tuple(range((len(rings)-1)*N,len(rings)*N)));return mesh(n,V,F,m,p)
def piece(n,m,points,t,p):
 N=len(points);v=[(x,y-t/2,z) for x,y,z in points]+[(x,y+t/2,z) for x,y,z in points];f=[tuple(range(N)),tuple(reversed(range(N,2*N)))];f.extend((i,(i+1)%N,(i+1)%N+N,i+N) for i in range(N));return mesh(n,v,f,m,p)
def export(name):
 bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',export_cameras=False,export_lights=False)
def horse():
 reset();r=empty('Cavalier');c=empty('Corps',r,(0,0,1.04));head=empty('Tete',c,(0,-.7,.32))
 ivory=mat('Robe ivoire chaud','ead8ba');light=mat('Chanfrein crème','fff2d6');sepia=mat('Baie brûlée','8a5a51');dark=mat('Crins de thé','4b3b40')
 mantle=mat('Pétrole profond','2e6572');bright=mat('Azur de sel','68a9a8');brass=mat('Laiton patiné','dfac5d',.48,.065);saddle=mat('Cuir fauve','744650')
 verm=mat('Cape vermillon','a7353c');inner=mat('Doublure grenat','602732');flag_cream=mat('Fil du fanion ivoire','f6e8cd',.81,.10)
 charcoal=mat('Fer bruni','383949');human=mat('Chair ambre','e6a980');ink=mat('Encre marine','2b3c50')
 # Cross sections from croup to breast; narrower waist and angular chest.
 loft('Encolure et flancs',ivory,[(-.82,.21,.23,0,-.03),(-.56,.35,.32,0,-.01),(-.17,.30,.286,0,-.005),(.26,.31,.31,0,.0),(.62,.27,.325,0,.014),(.79,.18,.21,0,.013)],c,10,'y')
 loft('Cou relevé',ivory,[(-.18,.25,.23,0,-.5),(.05,.248,.29,0,-.57),(.34,.18,.24,0,-.71),(.56,.13,.165,0,-.76)],c,8)
 loft('Crinière rabattue',dark,[(.06,.105,.18,-.045,-.38),(.24,.105,.199,-.05,-.51),(.50,.083,.167,-.027,-.64),(.59,.069,.096,0,-.713)],c,7)
 # Long bridge of the nose, white blaze, flared darker muzzle.
 loft('Profil du cheval',ivory,[(-.11,.135,.164,0,.098),(.15,.168,.206,0,.095),(.36,.125,.139,0,-.035),(.52,.118,.10,0,-.15),(.62,.112,.100,0,-.15)],head,8,'y')
 ico('Bout du nez',sepia,(0,-.56,-.146),(.142,.127,.097),head,2)
 piece('Liste blonde',light,[(-.040,-.18,.278),(.054,-.18,.277),(.086,-.429,-.045),(.054,-.552,-.081),(-.063,-.49,-.066)],.014,head)
 for side in (-1,1):
  ear=spar('Oreille',sepia,(side*.102,-.019,.242),(side*.168,-.06,.473),.066,.012,head,5)
  spar('Intérieur oreille',light,(side*.116,-.053,.283),(side*.154,-.070,.426),.033,.005,head,5)
  ico('Œil',ink,(side*.146,-.226,.143),(.027,.047,.033),head,2)
  ico('Reflet',light,(side*.168,-.247,.157),(.010,.013,.012),head)
  ico('Narine',dark,(side*.091,-.652,-.132),(.032,.025,.018),head)
  spar('Montant du bridon',saddle,(side*.158,-.19,.222),(side*.122,-.55,-.149),.024,.024,head,6)
  ico('Anneau de bride',brass,(side*.137,-.50,-.138),(.038,.044,.038),head,2)
 for tag,x,zf,front in [('AntG',-.214,-.53,True),('AntD',.214,-.53,True),('PostG',-.226,.51,False),('PostD',.226,.51,False)]:
  leg=empty(tag,r,(x,zf,.90));s=0 if front else -.13
  spar('Cuisse ou avant-bras',ivory,(0,0,.12),(0,s,-.36),.128,.074,leg);knee=empty('Bas'+tag,leg,(0,s,-.36))
  spar('Canon',sepia,(0,0,.035),(0,.035,-.44),.067,.048,knee);ico('Boulet',ivory,(0,.022,-.41),(.070,.072,.077),knee)
  loft('Sabot ferré',charcoal,[(-.55,.088,.128,0,-.034),(-.48,.076,.106,0,-.02),(-.43,.064,.079,0,0)],knee,7)
 tail=empty('Queue',c,(0,.75,.22))
 spar('Racine de queue',dark,(0,0,0),(.04,.31,-.27),.096,.084,tail)
 spar('Queue',dark,(.04,.28,-.22),(.08,.47,-.72),.11,.027,tail,7)
 for side in [-1,1]:
  sig=.16*side
  piece('Tapis de selle',mantle,[(side*.315,-.35,.20),(side*.36,.24,.14),(side*.376,.35,-.18),(side*.37,-.24,-.24)],.029,c)
  spar('Bord filet',brass,(side*.37,.34,-.16),(side*.381,-.2,-.228),.025,.022,c)
  box('Sangle',saddle,(side*.30,-.01,-.029),(.048,.15,.57),c)
  ico('Boucle d’or',brass,(side*.332,-.094,-.032),(.037,.053,.058),c)
 box('Assise de selle',saddle,(0,.07,.29),(.54,.55,.13),c)
 rider=empty('Buste',c,(0,.10,.39))
 loft('Justaucorps du roi',mantle,[(-.055,.15,.122,0,0),(.035,.181,.113,0,0),(.38,.223,.126,0,0),(.48,.16,.104,0,0)],rider)
 loft('Ceinture et galon',saddle,[(.047,.186,.121,0,0),(.097,.181,.123,0,0)],rider)
 box('Boucle du roi',brass,(0,-.131,.075),(.101,.044,.074),rider)
 visor=empty('Visage',rider,(0,-.017,.50))
 loft('Tête du roi',human,[(0,.091,.087,0,0),(.063,.136,.105,0,0),(.225,.141,.112,0,0),(.258,.116,.096,0,.014)],visor,9)
 ico('Nez',human,(0,-.108,.118),(.042,.056,.046),visor)
 for side in [-1,1]:ico('Œil',ink,(side*.063,-.103,.162),(.025,.022,.028),visor,2)
 # Pans évasés et dents taillées dans la même silhouette, sans micro-ornements.
 loft('Cerceau de couronne',brass,[(.214,.155,.137,0,0),(.260,.166,.146,0,0),(.286,.162,.144,0,0)],visor,10)
 for i in range(5):
  ang=i*2*pi/5+pi/10
  spar('Pointe de couronne',brass,(cos(ang)*.143,sin(ang)*.127,.263),(cos(ang)*.172,sin(ang)*.151,.378 if i%2 else .390),.048,.008,visor,5)
 cape=empty('Cape',rider,(0,.125,.37))
 cloak=piece('Cape vermillon',verm,[(-.20,0,.0),(.20,0,.0),(.265,.175,-.36),(.193,.326,-.65),(-.218,.326,-.60),(-.272,.183,-.31)],.042,cape)
 cloak.data.materials.append(inner)
 for f in cloak.data.polygons:
  if f.normal.y<.03: f.material_index=1
 for sign,tag in [(-1,'G'),(1,'D')]:
  arm=empty('Bras'+tag,rider,(sign*.177,0,.34));spar('Bras et brassard',mantle,(0,0,0),(sign*.07,-.12,-.20),.086,.059,arm)
  spar('Gantelet',human,(sign*.066,-.12,-.20),(sign*.050,-.29,-.16),.060,.047,arm)
  b=empty('Jambe'+tag,rider,(sign*.144,.06,-.035));spar('Cuisse en selle',ink,(0,0,0),(sign*.154,-.15,-.15),.085,.067,b)
  spar('Grève',charcoal,(sign*.145,-.143,-.15),(sign*.186,-.15,-.40),.074,.048,b)
  ico('Botte à étrier',saddle,(sign*.186,-.181,-.42),(.080,.101,.054),b)
  if tag=='D':
   weapon=empty('Lame',arm,(sign*.05,-.29,-.16))
   spar('Poignée',saddle,(0,0,-.08),(0,0,.16),.032,.032,weapon);box('Garde laiton',brass,(0,0,.135),(.182,.054,.041),weapon)
   piece('Sabre de marée',bright,[(-.056,0,.15),(.055,0,.15),(.081,0,.49),(.158,0,.81),(.086,0,.949),(.007,0,.68),(-.058,0,.43)],.030,weapon)
   weapon.rotation_euler=(.99,.23,-.52)
 flag=empty('Drapeau',c,(.13,.37,.31))
 spar('Hampe en laiton',brass,(0,0,0),(0,0,.87),.025,.015,flag)
 contour=[(0,.85),(.44,.812),(.35,.726),(.46,.646),(0,.62)]
 piece('Bannière vermillon',verm,[(x,.18*x,z) for x,z in contour],.032,flag)
 # Un seul losange de sel, même signe sur l’avers et le revers.
 emblem=[(.114,.741),(.202,.801),(.291,.735),(.202,.678)]
 for side in (-1,1):
  piece('Losange de sel',flag_cream,[(x,.18*x+side*.022,z) for x,z in emblem],.009,flag)
 export('cavalier')
def foot(kind):
 reset()
 heavy=kind=='briseur';ally=kind=='garde';r=empty({'briseur':'Briseur','lancier':'Lancier','garde':'Garde'}[kind])
 c=empty('Corps',r,(0,0,.73 if heavy else .84));head=empty('Tete',c,(0,-.01,.60 if heavy else .57))
 gold=mat('Bords rivetés','e1b172' if not ally else 'cddcaa',.59,.035)
 body=mat('Teinte principale',{'briseur':'98584d','lancier':'ba784f','garde':'669487'}[kind]);bright=mat('Étoffe claire',{'briseur':'bd704d','lancier':'db9c54','garde':'82adaa'}[kind]);shade=mat('Fourrure teintée',{'briseur':'64464b','lancier':'95604c','garde':'4c6375'}[kind])
 dark=mat('Plaques forgées','544351' if not ally else '3b5667');skin=mat('Visage rosé','d59369');black=mat('Œil et cuir','40303e');iron=mat('Tranchant','c4b5a3' if not ally else 'b2dbcb',.47,.07)
 W=.40 if heavy else .255;L=.247 if heavy else .166
 loft('Gambison',body,[(-.16,W*.9,L*.81,0,.04),(.11,W*.76,L*.81,0,0),(.38,W,L,0,0),(.57,W*.66,L*.86,0,0)],c)
 loft('Sangle',shade,[(-.032,W*.85,L*.88,0,.026),(.058,W*.84,L*.89,0,.026)],c,9)
 box('Boucle',gold,(0,-L*.9,.02),(.11,.055,.094),c)
 if heavy:
  for i in [-1,0,1]:
   piece('Cerclage de torsion',dark,[(i*.198-.08,-.253,.20),(i*.198+.08,-.251,.26),(i*.198+.09,-.23,.51),(i*.198-.075,-.22,.51)],.036,c)
   ico('Rivet frontal',gold,(i*.198,-.267,.32),(.03,.022,.03),c)
  ico('Col épais',shade,(0,.02,.57),(.34,.24,.14),c,2)
 elif ally:
  piece('Écharpe azurée',bright,[(-.18,-L,.44),(.11,-L,.49),(.18,-L-.015,.17),(.02,-L-.02,.11)],.033,c)
  ico('Broche',gold,(.12,-.19,.47),(.036,.028,.044),c)
 else:
  piece('Tablier lamellaire',dark,[(-.14,-L,.30),(.16,-L,.32),(.11,-L,.54),(-.13,-L,.56)],.035,c)
  for z in [.35,.42,.49]:box('Ligne de lames',shade,(0,-L-.025,z),(.23,.021,.022),c)
 hs=.202 if heavy else .145
 loft('Masque sculpté',skin,[(0,hs*.70,hs*.63,0,0),(.072,hs*.92,hs*.82,0,0),(.27,hs,hs*.82,0,0),(.32,hs*.78,hs*.70,0,.02)],head,9)
 ico('Nez',skin,(0,-hs*.82,.148),(.045,.054,.044),head)
 for side in (-1,1):
  ico('Œil',black,(side*hs*.47,-hs*.78,.177),(.024,.022,.023),head)
  box('Sourcil',shade,(side*hs*.47,-hs*.78,.216),(.07,.031,.023),head)
 if heavy:
  loft('Casque à cornes courtes',dark,[(.227,.232,.180,0,0),(.304,.235,.185,0,.019),(.426,.162,.137,0,.035),(.455,.105,.099,0,.038)],head,10)
  for side in [-1,1]:
   spar('Corne',gold,(side*.17,0,.32),(side*.324,-.038,.495),.064,.002,head,6)
   piece('Joue forgée',dark,[(side*.17,-.135,.24),(side*.15,-.108,.06),(side*.21,-.087,.072),(side*.215,-.089,.204)],.047,head)
 elif ally:
  loft('Heaume à bord bleu',dark,[(.253,.179,.146,0,.003),(.291,.180,.147,0,0),(.418,.087,.090,0,.018),(.436,.065,.055,0,.026)],head)
  loft('Bande pâle',bright,[(.25,.182,.153,0,0),(.277,.181,.151,0,0)],head)
 else:
  loft('Couvre-chef en pointe',shade,[(.248,.193,.162,0,0),(.274,.189,.153,0,0),(.43,.090,.079,0,.050),(.46,.057,.032,0,.073)],head)
  piece('Cimier rouille',bright,[(-.021,.03,.398),(.021,.03,.398),(.024,.15,.517),(.01,.20,.423)],.032,head)
 for side,tag in [(-1,'G'),(1,'D')]:
  a=empty('Bras'+tag,c,(side*W*.88,0,.42));el=(side*(.14 if heavy else .101),-.038,-.27)
  spar('Manche',body,(0,0,.055),el,.15 if heavy else .084,.103 if heavy else .064,a)
  ico('Épaulière',dark,(side*.063,.005,.052),(.176,.159,.124) if heavy else (.109,.103,.071),a,2)
  f=empty('Avant'+tag,a,el);spar('Avant-bras',shade,(0,0,0),(side*.012,-.11,-.23),.102 if heavy else .064,.078 if heavy else .054,f)
  ico('Mitaine',skin,(side*.012,-.103,-.24),(.090,.076,.085) if heavy else (.057,.064,.066),f)
  leg=empty('Jambe'+tag,r,(side*W*.48,.04,.68 if heavy else .79))
  spar('Jambière de toile',shade,(0,0,0),(0,0,-.36),.128 if heavy else .083,.087 if heavy else .053,leg)
  knee=empty('Tibia'+tag,leg,(0,0,-.35));h=.31 if heavy else .42
  spar('Guêtre sombre',dark,(0,0,0),(0,0,-h*.83),.086 if heavy else .061,.071 if heavy else .050,knee)
  ico('Sabot ferré',dark,(0,-.058,-h*.89),(.113,.159,.067) if heavy else (.083,.132,.066),knee,2)
  if tag=='D':
   w=empty('Arme',f,(side*.012,-.105,-.23))
   if heavy:
    spar('Manche de bélier',black,(0,0,-.18),(0,0,.71),.054,.05,w)
    spar('Ligature',gold,(0,0,.56),(0,0,.71),.069,.069,w)
    box('Tête du marteau',dark,(0,0,.75),(.57,.235,.246),w)
    for k in [-1,1]:
     box('Cerclage fer',iron,(k*.252,0,.75),(.080,.250,.265),w)
     for y in [-.135,.135]:ico('Clou or',gold,(k*.182,y,.75),(.043,.026,.043),w)
    w.rotation_euler=(.51,.3,-.74)
   elif ally:
    spar('Poignée',black,(0,0,-.13),(0,0,.12),.028,.028,w)
    box('Garde',gold,(0,0,.100),(.206,.050,.041),w)
    piece('Glaive de sel',iron,[(-.052,0,.13),(.057,0,.13),(.058,0,.57),(.004,0,.713),(-.047,0,.57)],.031,w)
    w.rotation_euler=(.65,.24,-.56)
   else:
    spar('Javelot long',black,(0,0,-.49),(0,0,1.15),.026,.028,w)
    spar('Ligature dorée',gold,(0,0,1.02),(0,0,1.14),.045,.044,w)
    piece('Fer à douille',iron,[(-.05,0,1.12),(.055,0,1.12),(.079,0,1.252),(0,0,1.49),(-.068,0,1.27)],.028,w)
    w.rotation_euler=(.22,.18,-.21)
  elif ally:
   shield=empty('Bouclier',f,(-.05,-.09,-.147))
   contour=[(-.236,-.02,.244),(.214,-.02,.245),(.247,-.02,.035),(.119,-.02,-.188),(.00,-.02,-.272),(-.181,-.02,-.133)]
   piece('Écu oblong',dark,contour,.076,shield)
   piece('Plaque de sauge',body,[(x*.83,y-.047,z*.83) for x,y,z in contour],.025,shield)
   ico('Ombilic',gold,(0,-.088,.032),(.078,.050,.078),shield,2)
 flag=empty('Drapeau',c,(0,.16,.34))
 if kind=='lancier':
  piece('Voile de ceinture',bright,[(-.09,0,0),(.158,.02,0),(.108,.29,-.39),(-.095,.26,-.283)],.029,flag)
 export(kind)
if __name__=='__main__':
 selection=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
 if not selection or 'cavalier' in selection:horse()
 for k in ['lancier','briseur','garde']:
  if not selection or k in selection:foot(k)
