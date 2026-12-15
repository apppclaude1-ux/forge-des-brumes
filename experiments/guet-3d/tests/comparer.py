"""Planche à partir de deux captures Godot. Le texte est rasterisé, pas encodé en métadonnées."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import argparse
p=argparse.ArgumentParser()
p.add_argument('avant',type=Path);p.add_argument('apres',type=Path);p.add_argument('sortie',type=Path)
p.add_argument('--font',default='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf')
args=p.parse_args()
a,b=(Image.open(f).convert('RGB') for f in [args.avant,args.apres])
assert a.size == b.size == (390,844), (a.size,b.size)
labels=('AVANT','APR'+chr(0x00C8)+'S')
assert [ord(ch) for ch in labels[1]] == [65,80,82,200,83]
font=ImageFont.truetype(args.font,26)
if font.getmask(chr(0xc8)).getbbox()==font.getmask('E').getbbox():
    raise RuntimeError("Le glyphe accentué n’a pas de hauteur distincte : choisir une autre police.")
sheet=Image.new('RGB',(800,910),'#172b37');d=ImageDraw.Draw(sheet)
for x,txt in [(8,labels[0]),(402,labels[1])]:
    d.text((x+15,13),txt,font=font,fill='#ffdb90')
    d.rectangle((x,51,x+389,52), fill='#e9bb71')
sheet.paste(a,(7,54));sheet.paste(b,(403,54))
sheet.save(args.sortie,optimize=True)
