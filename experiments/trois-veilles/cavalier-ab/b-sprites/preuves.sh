#!/bin/sh
# Serveur d’affichage de la machine déjà démarré ; passer DISPLAY si nécessaire.
set -eu
cd "$(dirname "$0")"
mkdir -p preuves
export LIBGL_ALWAYS_SOFTWARE="${LIBGL_ALWAYS_SOFTWARE:-1}"
for entry in depart:0 marche:22 arme:51 coupe:56; do
    label="${entry%:*}"
    frame="${entry#*:}"
    godot --path . --display-driver x11 --audio-driver Dummy --resolution 390x844 --position 0,0 -- "frame=$frame" "out=$(pwd)/preuves/$label.png" > "preuves/$label.log" 2>&1
    if grep -Eq '^SCRIPT ERROR|^ERROR:' "preuves/$label.log"; then exit 1; fi
done
godot --path . --display-driver x11 --audio-driver Dummy --resolution 390x844 --position 0,0 --write-movie "$(pwd)/preuves/source.avi" --fixed-fps 12 -- movie stop=72 > preuves/video.log 2>&1
if grep -Eq '^SCRIPT ERROR|^ERROR:' preuves/video.log; then exit 1; fi
ffmpeg -v error -y -i preuves/source.avi -frames:v 72 -c:v libx264 -pix_fmt yuv420p -crf 20 -movflags +faststart -an preuves/methode-b.mp4
ffprobe -v error -show_entries stream=width,height,r_frame_rate,nb_frames -show_entries format=duration preuves/methode-b.mp4
rm preuves/source.avi
