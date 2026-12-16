#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
project="$(pwd)"
runtime="$(realpath "${RUNTIME:-../guet-public/dist}")"
kind="${1:-minage}"
case "$kind" in minage|jeu) ;; *) echo "Usage : $0 [minage|jeu]" >&2; exit 2;; esac
build="$project/build/veine-projet-$kind"
out="$project/build/veine-web-$kind"
mkdir -p "$build/art" "$build/visuel/roches" "$build/scenes"
cp "$project"/art/oree.glb "$project"/art/arbre-miel.glb "$build"/art/
cp "$project"/visuel/minage.gd "$project"/visuel/minage.tscn "$project"/visuel/*.gdshader "$build"/visuel/
cp "$project"/visuel/roches/amas-sculpte.glb "$project"/visuel/roches/*.gdshader "$build"/visuel/roches/
if [ "$kind" = jeu ]; then
    cp "$project"/art/rochepince.glb "$build"/art/
    cp "$project"/scenes/interface.gd "$build"/scenes/
    cp "$project"/visuel/jeu*.gd "$project"/visuel/jeu.tscn "$build"/visuel/
fi
sed "s|res://scenes/lisiere.tscn|res://visuel/$kind.tscn|;s/Lisière d’Ambre/La Veine bleue/;s|directional_shadow/size=1024|directional_shadow/size=2048|" project.godot > "$build/project.godot"
cp export_presets.cfg "$build/"
godot --headless --path "$build" --editor --import --quit
godot --headless --path "$build" --export-pack 'Web (portrait)' "$build/veine.pck"
python3 tests/preparer_web.py "$build/veine.pck" "$runtime" "$out"
python3 - "$out/index.html" <<'PY'
from pathlib import Path
import sys
p=Path(sys.argv[1])
p.write_text(p.read_text().replace('Lisière d’Ambre','La Veine bleue').replace('LISIÈRE D’AMBRE','LA VEINE BLEUE'))
PY
printf 'Export statique : %s\n' "$out"
