#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
project="$(pwd)"
runtime="$(realpath "${RUNTIME:-../guet-public/dist}")"
build="$project/build/veine-projet"
out="$project/build/veine-web"
mkdir -p "$build/art" "$build/visuel"
cp "$project"/art/oree.glb "$project"/art/arbre-miel.glb "$build"/art/
cp "$project"/visuel/minage.gd "$project"/visuel/minage.tscn "$project"/visuel/*.gdshader "$build"/visuel/
sed 's|res://scenes/lisiere.tscn|res://visuel/minage.tscn|;s/Lisière d’Ambre/La Veine bleue/' project.godot > "$build/project.godot"
cp export_presets.cfg "$build/"
godot --headless --path "$build" --editor --import --quit
godot --headless --path "$build" --export-pack 'Web (portrait)' "$build/minage.pck"
python3 tests/preparer_web.py "$build/minage.pck" "$runtime" "$out"
python3 - "$out/index.html" <<'PY'
from pathlib import Path
import sys
p=Path(sys.argv[1])
p.write_text(p.read_text().replace('Lisière d’Ambre','La Veine bleue').replace('LISIÈRE D’AMBRE','LA VEINE BLEUE'))
PY
printf 'Export statique : %s\n' "$out"
