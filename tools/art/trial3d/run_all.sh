#!/bin/sh
# Re-run the whole route-D trial from scratch: build the .blend, render every action with both gear sets, pixelize.
#   sh tools/art/trial3d/run_all.sh [anim ...]      (default: every file in tools/art/trial3d/anims)
#   TRIAL3D_OUT=<dir> TRIAL3D_BLEND=<file> sh tools/art/trial3d/run_all.sh   writes there instead (a clean re-run proof
#   that leaves art/previews/trial3d and gladiator.blend untouched)
set -e
cd "$(dirname "$0")/../../.."
B="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
T=tools/art/trial3d; OUT="${TRIAL3D_OUT:-art/previews/trial3d}"; RAW="$OUT/raw"; BLEND="${TRIAL3D_BLEND:-$T/gladiator.blend}"
export TRIAL3D_OUT="$OUT"                 # compare.py reads it
"$B" -b --factory-startup --python $T/build.py -- "$BLEND" | grep -E "BUILD OK|Error"
ANIMS="$*"; [ -n "$ANIMS" ] || ANIMS=$(ls $T/anims/*.json | xargs -n1 basename | sed 's/\.json$//')
for a in $ANIMS; do for g in A B; do
  "$B" -b "$BLEND" --factory-startup --python $T/render.py -- --anim $T/anims/$a.json --gear $g --out "$RAW" | grep -E "RENDER OK|Error"
  python $T/pixelize.py --raw "$RAW" --anim $a --gear $g --out "$OUT"
done; done
python $T/pixelize.py --compare --out "$OUT"
[ -n "$*" ] || python $T/compare.py     # side-by-side GIFs and overview.png need every move: full runs only
