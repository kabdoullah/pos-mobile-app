#!/bin/sh
# Images fixes de la campagne 3 : un paquet, puis 4 images à la fois.
# Usage : sh scripts/campagne3-stills.sh <composition> <dossier> <image…>
# Chrome installé : le navigateur embarqué de Remotion peut rester bloqué
# (« Waiting for root component to load »).
set -e
id=$1; dir=$2; shift 2
mkdir -p "$dir"
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
export CHROME id dir
npx remotion bundle src/index.ts --out-dir=out/.bundle-c3 --log=error
printf '%s\n' "$@" | xargs -P 4 -I{} sh -c 'npx remotion still out/.bundle-c3 "$id" "$dir/$id-{}.png" --frame={} --log=error --browser-executable="$CHROME" --chrome-mode=chrome-for-testing'
