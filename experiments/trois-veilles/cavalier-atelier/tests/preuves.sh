#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
dest="${1:-/tmp/eperon}"
mkdir -p "$dest"
dest="$(cd "$dest" && pwd)"
godot --headless --editor --path . --import
godot --headless --path . -- mode=test | tee "$dest/test-moteur.txt"
godot --path . --resolution 390x844 -- mode=proof out="$dest"
godot --path . --resolution 390x844 --write-movie "$dest/eperon.avi" --fixed-fps 30 -- mode=movie out="$dest"
ffmpeg -y -i "$dest/eperon.avi" -c:v libx264 -crf 20 -pix_fmt yuv420p -movflags +faststart -an "$dest/eperon.mp4"
