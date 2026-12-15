"""Étude originale : sculpture du cheval par champ signé continu.
Entrées : proportions et gestes d'argile annotés; aucune image ni scan importé.
X symétrie, avant -Y, haut +Z. Dépendances d'atelier : NumPy, SciPy, scikit-image.
"""
import argparse,json
from pathlib import Path
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import map_coordinates
from skimage.measure import marching_cubes
parser=argparse.ArgumentParser()
parser.add_argument("--out",type=Path,required=True)
parser.add_argument("--pas",type=float,default=.0145)
a=parser.parse_args()
step=a.pas
ax=np.arange(-.85,.851,step,dtype=np.float32)
ay=np.arange(-2.24,1.58,step,dtype=np.float32)
az=np.arange(.06,2.81,step,dtype=np.float32)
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
    col=map_coordinates(f,[half,np.full(len(half),(y-ay[0])/step),np.full(len(half),(z-az[0])/step)],order=1,mode='nearest')
    indices=np.flatnonzero(col<0)
    if not len(indices):return (0,y,z)
    j=indices[-1]
    aa=col[j];bb=col[min(j+1,len(col)-1)]
    xx=ax[half[j]]-aa/(max(1e-6,bb-aa))*step
    return (float(xx-depth),y,z)
mouth_raw=[(-1.915,1.050),(-1.873,1.037),(-1.819,1.026),(-1.762,1.015),(-1.699,1.011),(-1.630,1.018),(-1.554,1.059),(-1.508,1.087)]
mouth=[peau(y,z,-.004) for y,z in mouth_raw]
f=touches(f,mouth,[.011,.012,.014,.014,.013,.012,.009],.010,True)
# Le dessous plat ferme une étude de buste sur socle ; pas de polygones ouverts.
f=enleve(f,Z-.181,.010)
f=np.maximum(f,np.maximum(np.abs(X)-.822,np.maximum(Y-1.465,-2.16-Y)))
verts,tri,normal,values=marching_cubes(np.ascontiguousarray(f),level=0,spacing=(step,step,step),allow_degenerate=False,gradient_direction='descent')
verts+=np.array((ax[0],ay[0],az[0]),np.float32)
# Recul local du nez sur le sculpt fini, sans bouger l’orbite ni l’encolure.
def raccourci(y):return .207*np.clip((-y-.90)/1.02,0,1)**1.21
verts[:,1]+=raccourci(verts[:,1])
verts[:,2]-=.062*np.clip((verts[:,2]-2.211)/.31,0,1)**1.11
mouth=[(x,float(y+raccourci(y)),z) for x,y,z in mouth]
a.out.parent.mkdir(parents=True,exist_ok=True)
np.savez_compressed(a.out,vertices=verts.astype(np.float32),faces=tri.astype(np.int32),mouth=np.array(mouth,dtype=np.float32))
print(json.dumps({"sommets":len(verts),"faces":len(tri),"pas":step,"bouche":mouth},ensure_ascii=False))
