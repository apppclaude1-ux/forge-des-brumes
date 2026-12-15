#!/usr/bin/env bash
# Nécessite un affichage graphique et Godot 4.7.2. L'émulation Web est séparée.
set -euo pipefail
cd "$(dirname "$0")/.."
out="${1:-/tmp/pont-preuves}"
mkdir -p "$out"
out="$(cd "$out" && pwd)"
godot --headless --editor --path . --import
for portrait in 360x740 390x844 412x915; do
  mkdir -p "$out/$portrait"
  godot --path . --resolution "$portrait" -- mode=proof out="$out/$portrait" | tee "$out/$portrait.log"
done
godot --path . --resolution 390x844 -- mode=bench out="$out" | tee "$out/charge.log"
godot --path . --resolution 390x844 --write-movie "$out/pont.avi" --fixed-fps 30 -- mode=movie out="$out"
ffmpeg -y -i "$out/pont.avi" -c:v libx264 -crf 21 -pix_fmt yuv420p -movflags +faststart -an "$out/pont.mp4"
