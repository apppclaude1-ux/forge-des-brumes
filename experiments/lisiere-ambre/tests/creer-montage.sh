#!/bin/sh
# Montage à vitesse réelle des passages actifs de la session d'audit 390 × 844.
# Les temps correspondent à l'enregistrement de référence, pas à tout nouveau test.
set -eu
cd "$(dirname "$0")/../preuves"
ffmpeg -v error -i jeu-brut.webm -filter_complex "[0:v]trim=start=6:end=13,setpts=PTS-STARTPTS[a];[0:v]trim=start=27:end=35,setpts=PTS-STARTPTS[b];[0:v]trim=start=38:end=45,setpts=PTS-STARTPTS[c];[0:v]trim=start=134:end=141,setpts=PTS-STARTPTS[d];[a][b][c][d]concat=n=4:v=1:a=0[v]" -map '[v]' -c:v libx264 -crf 26 -pix_fmt yuv420p -movflags +faststart -y Lisiere-d-Ambre-jeu-reel.mp4
