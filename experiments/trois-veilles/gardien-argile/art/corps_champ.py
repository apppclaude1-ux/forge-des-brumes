"""Modelé d’argile original. Z haut, avant -Y. Les opérations ajoutent ou creusent
dans une peau unique. Les mains sont dessinées articulation par articulation.
"""
import argparse,json
from pathlib import Path
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import gaussian_filter
from skimage.measure import marching_cubes
pa=argparse.ArgumentParser();pa.add_argument('--out',type=Path,required=True);pa.add_argument('--pas',type=float,default=.0061);a=pa.parse_args()
step=a.pas
axes=[np.arange(l,h+step,step,dtype=np.float32) for l,h in [(-.54,.56),(-.73,.45),(.043,1.719)]]
F=np.full(tuple(len(q) for q in axes),.3,dtype=np.float32)
def v(x):return np.array(x,dtype=np.float32)
def unit(q):
 q=v(q);return q/max(1e-5,np.linalg.norm(q))
def smooth(f,g,k):
 h=np.clip((k-np.abs(f-g))/k,0,1)
 return np.minimum(f,g)-h*h*k*.25
def region(lo,hi):
 ix=[];mesh=[]
 for i,(l,h) in enumerate(zip(lo,hi)):
  j=np.searchsorted(axes[i],l)
  k=np.searchsorted(axes[i],h,side='right')
  ix.append(slice(j,k))
  n=[1,1,1];n[i]=-1;mesh.append(axes[i][j:k].reshape(n))
 return tuple(ix),mesh
def dot(coord,d):return coord[0]*d[0]+coord[1]*d[1]+coord[2]*d[2]
def put(index,value,k,cut=False):
 raw=F[index];F[index]=-smooth(-raw,value,k) if cut else smooth(raw,value,k)
def oval(c,r,major=(0,0,1),lay=(1,0,0),k=.021,cut=False):
 c=v(c);R=v(r);Z=unit(major);X=unit(v(lay)-Z*np.dot(v(lay),Z));Y=unit(np.cross(Z,X))
 bounds=np.abs(X)*R[0]+np.abs(Y)*R[1]+np.abs(Z)*R[2]+k+.026
 ix,p=region(c-bounds,c+bounds);d=[q-x for q,x in zip(p,c)]
 dist=(np.sqrt((dot(d,X)/R[0])**2+(dot(d,Y)/R[1])**2+(dot(d,Z)/R[2])**2)-1)*min(R)
 put(ix,dist,k,cut)
def line(a,b,rr,ref=(0,1,0),k=.014,cut=False):
 A=v(a);B=v(b);d=B-A;Z=unit(d);X=unit(np.cross(v(ref),Z));Y=unit(np.cross(Z,X))
 edge=max(rr)+k+.021;ix,p=region(np.minimum(A,B)-edge,np.maximum(A,B)+edge);q=[r-c for r,c in zip(p,A)]
 z=dot(q,Z);t=np.clip(z/max(.0001,np.linalg.norm(d)),0,1)
 rx=rr[0]+(rr[2]-rr[0])*t;ry=rr[1]+(rr[3]-rr[1])*t
 plane=z-t*np.linalg.norm(d)
 dist=(np.sqrt((dot(q,X)/rx)**2+(dot(q,Y)/ry)**2+(plane/np.maximum(np.minimum(rx,ry),.003))**2)-1)*np.minimum(rx,ry)
 put(ix,dist,k,cut)
def tube(stations,ref=(0,1,0),k=.017):
 for (a,wa,da),(b,wb,db) in zip(stations,stations[1:]):line(a,b,(wa,da,wb,db),ref,k)
def torso(st):
 data=np.array(st,dtype=np.float32)
 ix,(x,y,z)=region([-.27,-.33,st[0][0]-.025],[.26,.31,st[-1][0]+.025])
 zview=np.clip(z,data[0,0],data[-1,0])
 cx,cy,rx,ry,p=[PchipInterpolator(data[:,0],data[:,i])(zview).astype('f4') for i in range(1,6)]
 d=((np.abs(x-cx)/rx)**p+(np.abs(y-cy)/ry)**p)**(1/p)
 value=np.maximum((d-1)*np.minimum(rx,ry),np.maximum(data[0,0]-z,z-data[-1,0]))
 put(ix,value,.020)
# Modelé de cage et bassin : la ligne de poids dévie vers le côté d'appui.
torso([
 (.821,-.041,.084,.093,.092,2.1),(.874,-.041,.081,.152,.130,2.13),(.930,-.028,.084,.167,.139,2.1),
 (1.016,-.025,.060,.155,.132,2.08),(1.095,-.017,.044,.154,.121,2.08),
 (1.166,-.011,.023,.159,.117,2.13),(1.258,.002,.001,.169,.128,2.10),
 (1.342,.015,-.001,.180,.129,2.12),(1.402,.015,.006,.173,.124,2.11),
 (1.457,.006,.016,.125,.095,2.02),(1.485,-.002,.009,.087,.071,2.02),
 (1.512,-.001,.011,.059,.055,2.08),(1.533,-.001,.011,.052,.053,2.04),
 (1.568,-.001,.012,.048,.045,2.03)
])
# Repères palpables, non décoratifs. Trapèze, bouton de l'épaule, crête iliaque.
oval((-.117,.061,1.421),(.100,.057,.092),(-.42,.12,.91),k=.062)
oval((.135,.069,1.423),(.093,.053,.092),(.34,.08,.936),k=.060)
oval((-.100,-.082,1.368),(.101,.038,.071),(-.71,.19,.68),k=.053)
oval((.114,-.080,1.360),(.093,.040,.072),(.65,.12,.76),k=.052)
oval((-.119,.027,1.014),(.056,.097,.077),(-.05,-.10,.99),k=.038)
oval((.101,.051,1.008),(.057,.092,.075),(.0,-.09,.98),k=.038)
# Col se détache par ses plans, sans anneau ajouté. Creux de la clavicule.
line((-.114,-.043,1.454),(-.034,-.064,1.481),(.012,.009,.009,.011),(0,0,1),.027)
line((.113,-.035,1.449),(.025,-.064,1.479),(.014,.010,.009,.010),(0,0,1),.026)
oval((-.007,-.087,1.470),(.036,.024,.021),(0,.2,1),k=.021,cut=True)
oval((.006,-.119,1.136),(.018,.012,.012),(0,.2,1),k=.010,cut=True)
# Cuisses qui s'écartent sous le bassin sans s'en détacher.
hip_paths=[
 [((-.142,.074,.966),.105,.107),((-.174,-.050,.935),.112,.105),((-.207,-.203,.879),.094,.088),((-.232,-.339,.813),.075,.075),((-.234,-.395,.805),.063,.068)],
 [((.103,.083,.977),.102,.109),((.146,-.048,.943),.113,.104),((.187,-.176,.887),.096,.092),((.227,-.279,.815),.071,.074),((.234,-.327,.805),.065,.070)]
]
for st in hip_paths:tube(st,(1,0,0),.039)
# Mollets à relief postérieur, tibias lisibles par leur face avant, chevilles distinctes.
shins=[
 [((-.234,-.366,.804),.067,.063),((-.242,-.385,.728),.066,.062),((-.249,-.399,.624),.073,.064),((-.235,-.427,.513),.064,.052),((-.229,-.464,.390),.042,.044),((-.224,-.490,.286),.034,.040),((-.221,-.506,.250),.034,.043)],
 [((.234,-.305,.811),.066,.067),((.230,-.281,.724),.067,.068),((.221,-.254,.623),.073,.068),((.209,-.218,.507),.055,.052),((.200,-.201,.398),.041,.041),((.196,-.174,.284),.031,.041),((.195,-.159,.251),.035,.037)]
]
for st in shins:tube(st,(0,1,0),.027)
for sign,(cx,cy) in [(-1,(-.221,-.506)),(1,(.195,-.159))]:
 z=.224 if sign==1 else .226
 oval((cx,cy-.024,z),(.042,.072,.044),(0,.94,.33),(1,0,0),.021)
 oval((cx+sign*.004,cy-.088,z-.005),(.049,.039,.028),(0,0,1),(1,0,0),.023)
 for j in range(5):
  xoff=sign*(-.034+j*.017)
  yend=cy-.136+(.003,.000,.006,.014,.025)[j]
  oval((cx+xoff,yend,z-.015),(.012 if j==0 else .009,.020-j*.001,.015-j*.0018),(0,0,1),(1,0,0),.008)
# Deltoïde, bras et avant-bras individualisés, mais une unique enveloppe.
arms=[
 [((-.161,-.001,1.453),.079,.089),((-.219,.012,1.438),.077,.073),((-.254,-.015,1.330),.060,.064),((-.274,-.049,1.185),.045,.047),((-.294,-.103,1.105),.047,.047),((-.305,-.160,1.033),.039,.038),((-.318,-.218,.972),.029,.026)],
 [((.170,.020,1.455),.079,.088),((.211,.035,1.438),.076,.071),((.255,.067,1.343),.061,.064),((.287,.112,1.202),.046,.050),((.302,.112,1.111),.046,.047),((.320,.131,1.057),.040,.037),((.335,.133,1.015),.025,.027)]
]
for st in arms:tube(st,(.07,.99,.10),.031)
# Petite encoche d'aisselle et tendon distal, bien sous la peau.
oval((-.200,-.064,1.385),(.019,.028,.021),(-.1,-.16,.986),k=.023,cut=True)
oval((.199,-.035,1.382),(.019,.030,.023),(.09,-.22,.97),k=.023,cut=True)
# Main au repos. Chaque phalange se rétrécit, les articulations ne sont pas circulaires.
def main(tag,wrist,d,th,tension=0.,scale=1.):
    center=v(wrist);D=unit(d);R=unit(v(th)-D*np.dot(th,D));N=unit(np.cross(D,R))
    if N[2]<0:N=-N
    def pt(s,w,n=0):return center+scale*(s*D+w*R+n*N)
    tube([(pt(-.012,0),.026,.023),(pt(.014,0),.031,.018),(pt(.039,.002),.042,.017),(pt(.063,.001),.039,.014),(pt(.081,-.001,-.004),.030,.013)],N,.017)
    oval(pt(.025,.028,-.010),(.019*scale,.019*scale,.031*scale),D,R,.013)
    oval(pt(.033,-.027,-.008),(.014*scale,.015*scale,.029*scale),D,R,.012)
    fingers=[(.030,.068,.025,.018,.014,.0118,.039,-.030),(.010,.077,.029,.019,.016,.0115,.014,-.040),(-.012,.077,.026,.018,.014,.0108,-.012,-.048),(-.030,.066,.021,.014,.013,.0089,-.030,-.056)]
    for j,(ac,s,a1,a2,a3,r,spread,bend) in enumerate(fingers):
        q0=pt(s-.008,ac,-.002)
        q1=pt(s+a1,ac+spread*.12,bend*.23+tension*.008)
        q2=pt(s+a1+a2,ac+spread*.21,bend*.59+tension*.014)
        q3=pt(s+a1+a2+a3,ac+spread*.24,bend+tension*.021)
        tube([(q0,r*scale,r*.90*scale),(q1,r*.90*scale,r*.83*scale),
              (q2,r*.76*scale,r*.75*scale),(q3,r*.61*scale,r*.70*scale)],N,.0072)
        oval(q1 + N*.0022, (r*.97,r*.68,r*.93),D,R,.003)
        oval(q3,(r*.58,r*.63,r*.68),D,R,.005)
    # Opposable : large base, deux vraies phalanges, une pince au repos.
    tube([(pt(.018,.023,-.010),.019,.016),(pt(.033,.050,-.008),.015,.014),
          (pt(.052,.064,-.021),.012,.012),(pt(.067,.064,-.034),.010,.010)],N,.010)
    oval(pt(.067,.064,-.034),(.010,.009,.010),D,R,.006)
main('G',(-.318,-.218,.972),(-.16,-.881,-.445),(.99,-.01,-.02),.71,1.0)
main('D',(.335,.133,1.015),(.077,-.37,-.925),(-.93,.35,-.10),.29,.97)
F=gaussian_filter(F,sigma=.64)
verts,tris,normal,values=marching_cubes(np.ascontiguousarray(F),level=0,spacing=(step,step,step),allow_degenerate=False,gradient_direction='descent')
verts+=np.array([q[0] for q in axes],dtype=np.float32)
np.savez_compressed(a.out,vertices=verts.astype(np.float32),faces=tris.astype(np.int32))
print(json.dumps({'argile_sommets':len(verts),'argile_triangles':len(tris),'pas':step,'pose':'Étude assise, sans armure'},ensure_ascii=False))
