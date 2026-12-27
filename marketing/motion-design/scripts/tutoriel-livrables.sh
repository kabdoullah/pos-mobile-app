#!/bin/zsh
# Produit les livrables du tutoriel dans out/tutoriel/livrables/ (reprend là où il s'est arrêté).
# Usage : scripts/tutoriel-livrables.sh     (après tutoriel-montage.py)
set -e
cd "${0:A:h}/.."
L=out/tutoriel/livrables; J=src/tutoriel/montage.json
mkdir -p $L/chapitres $L/verticales out/tutoriel/temp
# Voix : public/audio/tutoriel n'est pas dans git, on la restaure depuis les fichiers FLAC (sans perte).
V=public/audio/tutoriel/voix; mkdir -p $V
for f in voix/tutoriel/flac/*.flac; do [ -f $V/${f:t:r}.wav ] || ffmpeg -v error -i $f $V/${f:t:r}.wav; done
[ out/.bundle-tuto/index.html -nt $J -a out/.bundle-tuto/index.html -nt src/tutoriel/Film.tsx ] || npx remotion bundle src/index.ts --out-dir out/.bundle-tuto --log=error >/dev/null 2>&1
python3 scripts/tutoriel-textes.py >/dev/null
CH=("--browser-executable=/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --chrome-mode=chrome-for-testing --log=error)
faire() { # composition, sortie
  [ $2 -nt $J ] && return 0
  libre=$(df -m . | tail -1 | awk '{print $4}'); [ $libre -gt 3000 ] || { echo "arrêt : plus que $libre Mo libres"; exit 1; }
  t=out/tutoriel/temp/${2:t}; scripts/tutoriel-rendu.sh $1 $t && mv $t $2; }
for srt in $L/chapitres/*.srt; do n=$((10#${${srt:t}%%-*})); faire TutorielChapitre$n ${srt%.srt}.mp4; done
for srt in $L/verticales/*.srt; do faire TutorielVertical-${${srt:t}%.srt} ${srt%.srt}.mp4; done
# Tutoriel complet : images des chapitres mises bout à bout, bande-son mixée d'un seul tenant (musique continue).
UV_CACHE_DIR="$PWD/out/modeles/uv" ~/.local/bin/uv run scripts/tutoriel-son.py out/tutoriel/temp/son.wav
scripts/tutoriel-couleurs.sh $L/chapitres/*.mp4 $L/verticales/*.mp4
# Images seules et durée exacte : sinon le son de chaque chapitre, un peu plus long, décale la suite.
: > out/tutoriel/temp/liste.txt
for f in $L/chapitres/*.mp4; do
  v=out/tutoriel/temp/${f:t:r}.images.mp4; ffmpeg -v error -y -i $f -an -c:v copy $v
  n=$(ffprobe -v error -count_packets -select_streams v -show_entries stream=nb_read_packets -of csv=p=0 $v | tr -d ',')
  echo "file '$PWD/$v'\nduration $(printf '%.6f' $((n / 30.0)))" >> out/tutoriel/temp/liste.txt
done
ffmpeg -v error -y -f concat -safe 0 -i out/tutoriel/temp/liste.txt -i out/tutoriel/temp/son.wav -map 0:v -map 1:a -c:v copy -c:a aac -b:a 192k -movflags +faststart $L/tutoriel-complet.mp4
node scripts/master-audio.mjs $L/tutoriel-complet.mp4
rm -f out/tutoriel/temp/*.images.mp4
npx remotion still out/.bundle-tuto TutorielMiniature $L/miniature-youtube.png $CH 2>&1 | grep -v notice || true
cp ../../docs/tutoriel/NARRATION.md ../../docs/tutoriel/YOUTUBE.md $L/
echo "✓ livrables dans $L"
