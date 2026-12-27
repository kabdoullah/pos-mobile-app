#!/bin/bash
# Copies de montage des captures brutes : 30 images/s fixes, sans barre d'état ni barre de gestes,
# poignée du panneau Xiaomi couverte par la bande voisine, e-mail flouté. L'image est décalée de 88 px vers le haut.
# Usage : scripts/tutoriel-ecrans.sh [ch02-1 ch05-3 …]   (toutes les prises manquantes par défaut)
set -euo pipefail
cd "$(dirname "$0")/.."
B=out/tutoriel/captures-brutes; S=public/tutoriel/ecrans; mkdir -p "$S"
convertir() {
  local id=$1 src=$2 flou=""
  flouter() { flou="$flou;[v]split[v][w];[w]crop=$1:$2:$3:$4,boxblur=14:8[z];[v][z]overlay=$3:$4:enable='gte(t,$5)'[v]"; }
  case $id in
    ch02-1) flouter 860 130 150 1004 18.4; flouter 1080 140 0 1560 18.4 ;;
    ch02-3) flouter 800 80 36 1870 6.4 ;;
  esac
  ffmpeg -v error -y -i "$src" -filter_complex "[0:v]fps=30,split[a][b];[b]crop=4:210:34:352,scale=32:210:flags=neighbor[c];[a][c]overlay=0:352[v]$flou;[v]crop=1080:2268:0:88,tpad=stop_mode=clone:stop_duration=12,format=yuv420p[s]" \
    -map "[s]" -an -c:v libx264 -preset veryfast -crf 19 -g 15 -movflags +faststart "$S/$id.tmp.mp4"
  mv "$S/$id.tmp.mp4" "$S/$id.mp4"; echo "$id"
}
for f in "$B"/ch*/prise-*.mp4; do
  c=$(basename "$(dirname "$f")"); n=$(basename "$f" .mp4); id="${c%%-*}-${n#prise-}"
  if [ $# -gt 0 ]; then case " $* " in *" $id "*) ;; *) continue ;; esac; elif [ -s "$S/$id.mp4" ]; then continue; fi
  while [ "$(jobs -rp | wc -l)" -ge 3 ]; do sleep 0.3; done
  convertir "$id" "$f" &
done
wait
