"""Peinture légère des poses. Usage: python peinture.py entree build [--fps 30]."""
from argparse import ArgumentParser
from pathlib import Path
from PIL import Image,ImageDraw,ImageFilter
import json
p=ArgumentParser();p.add_argument('source',type=Path);p.add_argument('out',type=Path);p.add_argument('--fps',type=int,default=30);p.add_argument('--fiches',type=Path,default=Path('retouches.json'));a=p.parse_args()
a.out.mkdir(parents=True,exist_ok=True)
files=sorted([f for f in a.source.glob('*.png') if f.stem.isdigit() or f.stem.startswith('frame_')])
assert files,'Aucune image frame_*.png'
fiches=json.loads(a.fiches.read_text()) if a.fiches.exists() else {}
imgs=[Image.open(f).convert('RGBA') for f in files[:72]]
assert all(im.size==(390,844) for im in imgs),'Dimensions attendues : 390×844, RGBA'
union=(min(im.getbbox()[0] for im in imgs),min(im.getbbox()[1] for im in imgs),max(im.getbbox()[2] for im in imgs),max(im.getbbox()[3] for im in imgs))
x0,y0,x1,y1=union
x0,y0=max(0,x0-3),max(0,y0-3);x1,y1=min(390,x1+3),min(844,y1+3)
cw,ch=x1-x0,y1-y0
colors={'petrole':[(36,57,65),(52,82,86),(86,112,109)],'vermillon':[(99,41,48),(156,53,56),(201,92,76)],'or':[(125,83,46),(187,135,68),(235,185,104)],'ivoire':[(137,114,100),(191,164,132),(233,211,167)]}
def classify(r,g,b):
 if r>=1.35*g and g<=.91*b:return 'vermillon'
 if r>=1.31*g and r>=1.24*b and g>=b*.90:return 'vermillon'
 if r>=1.11*g and g>=1.24*b:return 'or'
 if r>=g*.96 and r>=b*1.04 and min(r,g,b)>85:return 'ivoire'
 if b>=r*1.02 and g>=r*.99:return 'petrole'
def lum(r,g,b):return r*.24+g*.63+b*.13
def paint(im,index):
 im=im.crop((x0,y0,x1,y1)); alpha=im.getchannel('A')
 # Encre non uniforme : pente ombrée + points d'accroche au sol, pas de cerne blanc global.
 outer=alpha.filter(ImageFilter.MaxFilter(3))
 ink=Image.new('RGBA',im.size,(45,40,47));mask=Image.new('L',im.size)
 src=list(im.getdata());m=list(alpha.getdata());d=list(outer.getdata());dst=[]
 for i,(r,g,b,A) in enumerate(src):
  xx,yy=i%cw,i//cw
  opacity=min(173,max(0,d[i]-m[i])) if yy>1 and (m[i-cw]>160 or (xx>0 and m[i-1]>160)) else 0
  mask.putpixel((xx,yy),opacity)
  k=classify(r,g,b);q=lum(r,g,b)
  if not k or A<50: dst.append((r,g,b,A));continue
  t=0 if q<91 else 1 if q<154 else 2
  blend={'ivoire':.34,'or':.37,'petrole':.31,'vermillon':.43}[k];p=colors[k][t]
  dst.append(tuple(int(o*(1-blend)+n*blend) for o,n in zip((r,g,b),p))+(A,))
 im.putdata(dst);ink.putalpha(mask);ink.alpha_composite(im)
 # Croquis auteur : courbes/localisations annotées image par image. Une fiche est active
 # pendant quelques images ; à proximité d'une coupe, annoter chaque image sensible.
 draw=ImageDraw.Draw(ink,'RGBA')
 for item in fiches.get('traits',[]):
  first,last=item['images'];fade=item.get('fondu',0)
  if not first<=index<=last:continue
  ratio=1 if not fade else max(0,min(1,(index-first+1)/fade,(last-index+1)/fade))
  points=item.get('points',[])
  keys=item.get('cles',{})
  if keys:
   times=sorted(int(k) for k in keys)
   lo=max((t for t in times if t<=index),default=times[0])
   hi=min((t for t in times if t>=index),default=times[-1])
   T=(index-lo)/(hi-lo) if hi>lo else 0
   A,B=keys[str(lo)],keys[str(hi)]
   assert len(A)==len(B),item.get('nom',item)
   points=[((1-T)*x+T*X,(1-T)*y+T*Y) for (x,y),(X,Y) in zip(A,B)]
  pts=[(round(x-x0),round(y-y0)) for x,y in points]
  c=tuple(item['couleur'][:3])+(int(item['couleur'][3]*ratio),)
  lay=Image.new('RGBA',im.size);b=ImageDraw.Draw(lay)
  if item.get('type')=='aplat':b.polygon(pts,fill=c)
  else:b.line(pts,fill=c,width=item.get('largeur',1),joint='curve')
  # Tout trait reste à l'intérieur du corps réellement projeté.
  from PIL import ImageChops
  lay.putalpha(ImageChops.multiply(lay.getchannel('A'),alpha));ink.alpha_composite(lay)
 return ink
cols=max(1,2048//cw); rows=max(1,2048//ch);cap=cols*rows
records=[]
for batch in range(0,len(imgs),cap):
 images=imgs[batch:batch+cap];atlas=Image.new('RGBA',(cols*cw,((len(images)+cols-1)//cols)*ch))
 filename=f'atlas_{batch//cap:02}.png'
 for j,im in enumerate(images):
  x,y=(j%cols)*cw,(j//cols)*ch
  out=paint(im,batch+j);atlas.paste(out,(x,y));bbox=im.getbbox();records.append({'file':filename,'rect':[x,y,cw,ch],'sabot':[round((bbox[0]+bbox[2])*.5),bbox[3]-1]})
 atlas.save(a.out/filename,optimize=True)
(a.out/'poses.json').write_text(json.dumps({'fps':a.fps,'offset':[x0,y0],'frames':records,'taille':[390,844]},ensure_ascii=False),encoding='utf-8')
