"""Empaqueter le PCK neuf et réutiliser le moteur Web Godot officiel du Guet (même version, sans threads)."""
import argparse,json,re,shutil
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument('pck',type=Path);p.add_argument('runtime',type=Path);p.add_argument('destination',type=Path)
p.add_argument('--shared',action='store_true',help='Convertir le WASM en référence au moteur du Guet sur le même Site.')
a=p.parse_args()
a.destination.mkdir(parents=True,exist_ok=True)
for f in ['index.js','index.audio.position.worklet.js','index.audio.worklet.js']+([] if a.shared else ['index.wasm.gz.bin']):
 shutil.copy2(a.runtime/f,a.destination/f)
shutil.copytree(a.runtime/'licenses',a.destination/'licenses',dirs_exist_ok=True)
shutil.copyfile(a.pck,a.destination/'index.pck')
h=(a.runtime/'index.html').read_text(encoding="utf-8")
h=h.replace('lang="en"','lang="fr"').replace('<title>Le Guet des Marées</title>',"<title>Lisière d’Ambre</title>")
h=h.replace('width=device-width, user-scalable=no, initial-scale=1.0','width=device-width, user-scalable=no, initial-scale=1.0, viewport-fit=cover')
h=h.replace('touch-action: none;', 'touch-action: none; overscroll-behavior: none;')
h=h.replace('#status {\n\tbackground-color: #242424;', '#status {\n\tbackground-color: #263c32;')
h=h.replace('</style>', '.splashmark{font:800 24px system-ui;letter-spacing:.07em;color:#ffe1a2;text-align:center;padding:24px}\n</style>',1)
h=re.sub(r'<img id="status-splash"[^>]+>', '<div class="splashmark">LISIÈRE D’AMBRE</div>', h)
idx=re.search(r'const GODOT_CONFIG = (\{[^\n]+?\});',h)
raw=json.loads(idx.group(1))
raw['fileSizes']['index.pck']=a.pck.stat().st_size
h=h[:idx.start(1)]+json.dumps(raw,separators=(',',':'))+h[idx.end(1):]
if a.shared:
 h=h.replace("url.pathname += '.gz.bin';","url.pathname = new URL('../index.wasm.gz.bin', location.href).pathname;")
(a.destination/'index.html').write_text(h,encoding='utf-8')
