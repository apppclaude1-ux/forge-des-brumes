"""Monture d’Encoche – un champ sculpté de l’oreille au paturon.
Blender : avant -Y, haut +Z. Formes dessinées à partir des repères anatomiques.
"""
import argparse,json
from pathlib import Path
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import map_coordinates
from skimage.measure import marching_cubes
parser=argparse.ArgumentParser()
parser.add_argument("--out",type=Path,required=True)
parser.add_argument("--pas",type=float,default=.0195)
args=parser.parse_args()
step=args.pas
gx=np.arange(-.91,.92,step,dtype=np.float32)
gy=np.arange(-2.28,2.77,step,dtype=np.float32)
gz=np.arange(-.10,2.74,step,dtype=np.float32)
GX=gx[:,None,None];GY=gy[None,:,None];GZ=gz[None,None,:]
# Proportions Encoche, replacées sur le garrot ; la nuque revient vers le buste.
ax=gx/.90;ay=(gy+.620)/.727;az=(gz-.600)/.758
X=ax[:,None,None];Y=ay[None,:,None];Z=az[None,None,:]
AX=np.abs(X)
def plus(f,g,k):
    h=np.clip((k-np.abs(f-g))/k,0,1)
    return np.minimum(f,g)-h*h*k*.25
def enleve(f,g,k):return -plus(-f,g,k)
def serie(stations,at):
    raw=np.array(stations,dtype=np.float32)
    coords=raw[:,0]
    clamp=np.clip(at,coords[0],coords[-1])
    return [PchipInterpolator(coords, raw[:,j])(clamp).astype(np.float32) for j in range(1,raw.shape[1])]
def section_y(stations):
    c,w,h,p=serie(stations,Y)
    d=((np.abs(X)/w)**p+(np.abs(Z-c)/h)**p)**(1/p)
    shape=(d-1)*np.minimum(w,h)
    return np.maximum(shape,np.maximum(stations[0][0]-Y,Y-stations[-1][0]))
def section_z(stations,cote=0):
    cy,dx,wx,wy,p=serie(stations,Z)
    ux=(AX-dx) if cote else X
    d=(np.abs(ux/wx)**p+np.abs((Y-cy)/wy)**p)**(1/p)
    return np.maximum((d-1)*np.minimum(wx,wy),np.maximum(stations[0][0]-Z,Z-stations[-1][0]))
def oval(px,py,pz,rx,ry,rz,theta=0.):
    x=AX-px;y=Y-py;z=Z-pz
    c=np.cos(theta);s=np.sin(theta)
    yy=y*c+z*s;zz=-y*s+z*c
    d=np.sqrt((x/rx)**2+(yy/ry)**2+(zz/rz)**2)
    return (d-1)*min(rx,ry,rz)
def line(a,b,r):
    ax0,ay0,az0=a;x=AX-ax0;y=Y-ay0;z=Z-az0
    bx,by,bz=[j-i for i,j in zip(a,b)]
    u=np.clip((x*bx+y*by+z*bz)/(bx*bx+by*by+bz*bz),0,1)
    return np.sqrt((x-bx*u)**2+(y-by*u)**2+(z-bz*u)**2)-r
def touches(f,pts,rs,material=.04,remove=False):
    for i,(p,q) in enumerate(zip(pts,pts[1:])):
        blob=line(p,q,rs[i])
        f=enleve(f,blob,material) if remove else plus(f,blob,material)
    return f
# Une encolure complète, pas un tube droit. La gorge recule plus vite que le dessus.
neck=[
 (.12,.68,0,.40,.48,2.02),(.22,.69,0,.55,.63,2.15),(.37,.68,0,.575,.62,2.29),
 (.61,.64,0,.467,.574,2.25),(.86,.56,0,.365,.556,2.15),(1.11,.47,0,.31,.52,2.05),
 (1.35,.35,0,.279,.497,1.99),(1.57,.225,0,.251,.432,1.96),(1.75,.066,0,.238,.357,2.01),
 (1.94,-.142,0,.246,.297,2.04),(2.09,-.253,0,.222,.229,2.03),(2.17,-.28,0,.145,.145,2.0),
 (2.21,-.29,0,.031,.040,2.0)
]
head=[
 (-1.922,1.112,.022,.021,2.0),(-1.898,1.114,.114,.10,2.10),(-1.84,1.124,.210,.177,2.18),
 (-1.74,1.15,.239,.181,2.23),(-1.63,1.195,.230,.187,2.16),(-1.53,1.236,.204,.188,2.10),
 (-1.38,1.308,.173,.181,2.07),(-1.20,1.382,.170,.191,2.11),(-1.05,1.441,.183,.222,2.13),
 (-.88,1.524,.215,.252,2.20),(-.73,1.591,.254,.306,2.18),(-.59,1.657,.285,.327,2.10),
 (-.47,1.725,.271,.314,2.03),(-.365,1.793,.250,.298,2.02),(-.249,1.822,.234,.265,2.05),
 (-.144,1.831,.20,.208,2.0),(-.04,1.824,.107,.116,2.0),(.01,1.819,.019,.017,2.0)
]
f=plus(section_z(neck),section_y(head),.129)
# La parotide au raccord, la convexité du masséter s’appuie sous la crête faciale.
f=plus(f,oval(.176,-.535,1.534,.122,.292,.173,-.86),.083)
f=plus(f,oval(.155,-.484,1.434,.104,.177,.155,-.40),.096)
f=touches(f,[(.174,-.601,1.792),(.190,-.757,1.735),(.160,-.909,1.630),(.149,-1.049,1.550)],[.056,.050,.037],.057)
# Deux longues tensions légères, fondues à l’encolure, jamais un relief posé à part.
f=plus(f,oval(.143,-.512,1.399,.117,.209,.157,-.59),.123)
f=touches(f,[(.211,-.135,1.732),(.260,.012,1.448),(.295,.151,1.21),(.321,.31,.944),(.368,.52,.694)],
          [.031,.034,.039,.041],.124)
f=touches(f,[(.272,-.254,1.558),(.260,-.076,1.275),(.294,.081,1.041)],
          [.019,.016],.050,True)
# Museau charnu et lèvre basse recousus à l’ossature, avec une commissure creusée.
f=plus(f,oval(.085,-1.796,1.087,.151,.117,.090,-.14),.054)
f=plus(f,oval(.067,-1.721,.998,.139,.160,.071,.14),.047)
f=touches(f,[(.083,-1.605,1.093),(.114,-1.432,1.143),(.117,-1.245,1.213),(.137,-1.013,1.278),(.157,-.778,1.354)], [.058,.063,.071,.092],.139)
# Ears: cavité triangulaire creusée dans un cartilage continu, pas un second mesh.
ear=[
 (1.986,-.33,.154,.103,.100,2.00),(2.105,-.336,.167,.105,.092,2.08),
 (2.215,-.346,.178,.105,.073,2.03),(2.321,-.358,.204,.082,.054,2.0),
 (2.417,-.355,.233,.057,.042,2.0),(2.49,-.345,.256,.025,.025,2.1),(2.522,-.344,.265,.009,.011,2.0)
]
f=plus(f,section_z(ear,1),.072)
f=enleve(f,oval(.200,-.409,2.308,.062,.060,.155,.20),.034)
# Orbite, bourrelet supra-orbitaire et fente des paupières orientée selon l’arcade.
f=plus(f,oval(.211,-.506,1.888,.084,.144,.082,-.30),.064)
f=enleve(f,oval(.280,-.603,1.819,.081,.128,.082,-.41),.031)
f=touches(f,[(.253,-.719,1.831),(.265,-.655,1.889),(.266,-.588,1.898),(.265,-.526,1.878),(.252,-.484,1.849)],
          [.019,.024,.021,.015],.027)
f=touches(f,[(.256,-.718,1.821),(.269,-.659,1.799),(.267,-.598,1.800),(.258,-.532,1.825),(.249,-.492,1.848)],
          [.017,.019,.015,.013],.023)
# Lèvre et fosse du naseau. Le pli n’est pas un trait dessiné sur un cylindre.
f=plus(f,oval(.143,-1.688,1.195,.089,.129,.075,-.41),.063)
f=enleve(f,oval(.193,-1.738,1.198,.054,.107,.043,-.66),.027)
f=enleve(f,oval(.176,-1.798,1.176,.062,.062,.035,-.47),.023)
# Ancre la commissure réellement sur la surface, côté par côté par symétrie.
half=np.flatnonzero(ax>=0)
def peau(y,z,depth=0.):
    col=map_coordinates(f,[half,np.full(len(half),(y-ay[0])/(step/.727)),np.full(len(half),(z-az[0])/(step/.758))],order=1,mode='nearest')
    indices=np.flatnonzero(col<0)
    if not len(indices):return (0,y,z)
    j=indices[-1]
    aa=col[j];bb=col[min(j+1,len(col)-1)]
    xx=ax[half[j]]-aa/(max(1e-6,bb-aa))*(step/.90)
    return (float(xx-depth),y,z)
mouth_raw=[(-1.915,1.050),(-1.873,1.037),(-1.819,1.026),(-1.762,1.015),(-1.699,1.011),(-1.630,1.018),(-1.554,1.059),(-1.508,1.087)]
mouth=[peau(y,z,-.004) for y,z in mouth_raw]
f=touches(f,mouth,[.010,.012,.013,.013,.012,.010,.008],.012,True)

# Fin de la peau d’origine. La base du buste disparaît à l’intérieur du poitrail.
f=np.maximum(f,np.maximum(.675-GZ,GY-.50))
X=GX;Y=GY;Z=GZ;AX=np.abs(X)
# Le thorax porte le garrot et l'épaule, le ventre remonte sous l'aine.
tronc=[
 (-.838,1.205,.030,.076,2.0),(-.78,1.214,.190,.205,2.11),
 (-.651,1.241,.296,.277,2.10),(-.511,1.271,.396,.351,2.10),
 (-.331,1.269,.433,.382,2.10),(-.15,1.249,.435,.399,2.13),
 (.10,1.194,.462,.402,2.23),(.38,1.171,.492,.390,2.17),
 (.64,1.171,.488,.368,2.15),(.93,1.207,.423,.318,2.16),
 (1.14,1.242,.410,.291,2.15),(1.32,1.259,.443,.306,2.12),
 (1.52,1.229,.453,.322,2.08),(1.72,1.189,.389,.310,2.15),
 (1.89,1.162,.253,.251,2.20),(2.012,1.174,.105,.134,2.08),(2.075,1.19,.022,.054,2.0)
]
f=plus(f,section_y(tronc),.130)
# Os de l’épaule enfoui dans la masse, muscles tirés non détachés de la cage.
f=plus(f,oval(.291,-.307,1.315,.153,.278,.169,-.91),.101)
f=plus(f,oval(.327,-.417,1.092,.106,.192,.133,.69),.096)
f=plus(f,oval(.301,.003,1.040,.087,.218,.120,-.30),.093)
f=plus(f,oval(.299,1.530,1.257,.150,.312,.176,.18),.138)
f=plus(f,oval(.352,1.487,1.054,.151,.244,.190,-.79),.119)
f=enleve(f,oval(.449,1.043,.992,.082,.155,.091,.66),.063)
def limb(stations,side,advance):
    cy,dx,wx,wy,p=serie(stations,Z)
    sy=Y-(cy+advance)
    ux=X-side*dx
    d=(np.abs(ux/wx)**p+np.abs(sy/wy)**p)**(1/p)
    return np.maximum((d-1)*np.minimum(wx,wy),np.maximum(stations[0][0]-Z,Z-stations[-1][0]))
# Antérieur : humérus, coude, avant-bras, carpe, canon, boulet, paturon.
fore=[
 (.145,-.452,.289,.052,.061,2.00),(.224,-.435,.287,.057,.067,2.08),
 (.315,-.413,.285,.051,.056,2.0),(.451,-.405,.284,.053,.058,2.0),
 (.578,-.420,.282,.065,.067,2.03),(.656,-.426,.295,.073,.080,2.14),
 (.749,-.398,.309,.073,.088,2.17),(.827,-.348,.324,.079,.103,2.11),
 (.96,-.293,.337,.098,.124,2.1),(1.081,-.35,.331,.122,.153,2.08),
 (1.229,-.406,.295,.135,.185,2.15),(1.454,-.307,.247,.155,.151,2.05)]
# Postérieur : cuisse haute, grasset avançant sous le flanc, jarret vers l’arrière.
hind=[
 (.143,1.468,.318,.053,.062,2.05),(.228,1.500,.321,.057,.070,2.11),
 (.320,1.567,.321,.048,.067,2.0),(.461,1.647,.323,.049,.059,2.0),
 (.572,1.719,.332,.066,.081,2.17),(.648,1.728,.338,.084,.093,2.22),
 (.755,1.629,.353,.096,.115,2.16),(.876,1.454,.366,.112,.154,2.14),
 (.977,1.343,.370,.120,.152,2.10),(1.099,1.400,.363,.141,.182,2.09),
 (1.249,1.510,.321,.178,.216,2.04),(1.460,1.520,.256,.139,.168,2.05)]
for u in (-1,1):
    f=plus(f,limb(fore,u,-.141 if u>0 else .125),.091)
    f=plus(f,limb(hind,u,.076 if u>0 else -.109),.112)
# Dock de la queue : tapé dans le même champ que la croupe.
f=plus(f,oval(.0,1.955,1.296,.132,.170,.111,-.38),.074)
f=np.maximum(f,np.maximum(np.abs(X)-.79,np.maximum(Y-2.37,-2.25-Y)))
verts,tri,normal,values=marching_cubes(np.ascontiguousarray(f),level=0,spacing=(step,step,step),allow_degenerate=False,gradient_direction='descent')
verts+=np.array((gx[0],gy[0],gz[0]),np.float32)
args.out.parent.mkdir(parents=True,exist_ok=True)
mapped=np.array([[x*.90,y*.727-.620,z*.758+.60] for x,y,z in mouth],dtype=np.float32)
np.savez_compressed(args.out,vertices=verts.astype(np.float32),faces=tri.astype(np.int32),mouth=mapped)
print(json.dumps({"sommets":len(verts),"faces":len(tri),"pas":step},ensure_ascii=False))
