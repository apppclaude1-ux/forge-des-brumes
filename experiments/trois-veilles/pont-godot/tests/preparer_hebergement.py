"""Assembler une distribution statique en conservant le moteur Web Godot officiel.
Le navigateur décompresse le WASM avant de le remettre à Godot, ce qui le garde
sous le plafond individuel des hébergeurs statiques généralistes.
"""
import argparse,gzip,shutil
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument('export',type=Path);p.add_argument('destination',type=Path)
a=p.parse_args()
a.destination.mkdir(parents=True,exist_ok=True)
for f in a.export.iterdir():
    if f.name not in ['index.wasm','index.html']:
        if f.is_dir():shutil.copytree(f,a.destination/f.name,dirs_exist_ok=True)
        else:shutil.copy2(f,a.destination/f.name)
wasm=(a.export/'index.wasm').read_bytes()
assert wasm[:4]==b'\0asm'
(a.destination/'index.wasm.gz.bin').write_bytes(gzip.compress(wasm,compresslevel=9,mtime=0))
html=(a.export/'index.html').read_text(encoding='utf-8')
wrapper="""<script>
(() => {
    const nativeFetch = globalThis.fetch.bind(globalThis);
    globalThis.fetch = async (input, init) => {
        const url = new URL(input instanceof Request ? input.url : input, location.href);
        if (!url.pathname.endsWith('/index.wasm') || url.origin !== location.origin) return nativeFetch(input, init);
        url.pathname += '.gz.bin';
        const response = await nativeFetch(url, init);
        if (!response.ok) return response;
        return new Response(response.body.pipeThrough(new DecompressionStream('gzip')), {
            headers: {'Content-Type': 'application/wasm', 'Content-Length': '%d'}
        });
    };
})();
</script>
"""%len(wasm)
tag='<script src="index.js"></script>'
assert html.count(tag)==1
(a.destination/'index.html').write_text(html.replace(tag,wrapper+tag),encoding='utf-8')
