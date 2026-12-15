#!/bin/sh
# Lance des sessions réelles. DISPLAY doit désigner un serveur X11 fonctionnel.
set -eu
cd "$(dirname "$0")/.."
dest="$(realpath -m "${1:-preuves}")"
mkdir -p "$dest"
for taille in 360x740 390x844 412x915; do
  mkdir -p "$dest/$taille"
  godot --path . --display-driver x11 --audio-driver Dummy --resolution "$taille" --position 0,0 -- mode=proof "out=$dest/$taille" > "$dest/$taille.log" 2>&1
  grep '^PARCOURS' "$dest/$taille.log"
  if grep -Eq '^ERROR:|^SCRIPT ERROR:|^USER ERROR:' "$dest/$taille.log"; then exit 1; fi
done
godot --path . --display-driver x11 --audio-driver Dummy --resolution 390x844 --position 0,0 -- mode=bench "out=$dest" > "$dest/charge.log" 2>&1
grep '^BENCH' "$dest/charge.log"
! grep -Eq '^ERROR:|^SCRIPT ERROR:|^USER ERROR:' "$dest/charge.log"
