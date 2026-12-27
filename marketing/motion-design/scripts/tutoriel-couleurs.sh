#!/bin/zsh
# Convertit les vidéos en couleurs « TV » BT.709 (yuv420p), comme la campagne 3 : lisible partout. Sans effet si c'est déjà fait.
# Usage : scripts/tutoriel-couleurs.sh fichier.mp4…
set -e
for f in "$@"; do
  [ "$(ffprobe -v error -select_streams v -show_entries stream=pix_fmt -of csv=p=0 $f | tr -d ',')" = yuvj420p ] || continue
  ffmpeg -v error -y -i $f -vf "scale=in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p" -c:v libx264 -preset medium -crf 17 -color_range tv -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:a copy -movflags +faststart ${f%.mp4}.tv.mp4
  mv ${f%.mp4}.tv.mp4 $f; echo "couleurs : ${f:t}"
done
