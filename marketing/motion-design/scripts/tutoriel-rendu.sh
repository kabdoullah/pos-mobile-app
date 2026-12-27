#!/bin/zsh
# Rend une composition du tutoriel deux fois et compare toutes les images (Chrome rate parfois un dessin).
# En cas d'écart, refait un rendu jusqu'à en avoir deux identiques (5 au plus), puis règle le son.
# Usage : scripts/tutoriel-rendu.sh <composition> <fichier.mp4>      (bundle attendu dans out/.bundle-tuto)
set -e
cd "${0:A:h}/.."
id=$1; sortie=$2; base=${sortie%.mp4}
rendre() { npx remotion render out/.bundle-tuto $id $base.r$1.mp4 --codec h264 --crf 18 --concurrency=2 --log=error "--browser-executable=/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --chrome-mode=chrome-for-testing 2>&1 | grep -v notice || true; [ -s $base.r$1.mp4 ]; }
# Affiche les images différentes ; réussit si les deux rendus concordent.
pareil() {
  ffmpeg -v error -i $base.r$1.mp4 -i $base.r$2.mp4 -lavfi "psnr=stats_file=$base.log" -an -f null -
  awk -v p="$1/$2" '{split($6,a,":"); n++; if (a[2]!="inf" && a[2]+0<42) {b++; printf "  rendus %s, image %s : %s\n",p,$1,a[2]}} END {print "  "n" images, "b+0" différentes"; exit (b>0 || n==0)}' $base.log
}
echo "$id"
rendre 1 & un=$!; rendre 2 & deux=$!; wait $un; wait $deux
bon=""
if pareil 1 2; then bon=1; else
  for k in 3 4 5; do
    rendre $k
    for j in $(seq 1 $((k-1))); do if pareil $j $k; then bon=$k; break 2; fi; done
  done
fi
[ -n "$bon" ] || { echo "échec : aucun rendu concordant pour $id"; exit 1; }
mv $base.r$bon.mp4 $sortie
scripts/tutoriel-couleurs.sh $sortie
rm -f $base.r[1-5].mp4 $base.log
node scripts/master-audio.mjs $sortie
