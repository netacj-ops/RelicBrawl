#!/bin/sh
# Build the Higgsfield Gladiator on the trial skeleton, render it like the trial, pixelize, then the comparison files.
#   sh tools/art/model3d/run_hf.sh               # build, then rest walk run jab1 fsmash with gear A and B, then compare
#   sh tools/art/model3d/run_hf.sh walk jab1     # only these moves (rest is needed once for compare_rest.png)
# Reads tools/art/trial3d (build.py, render.py, apply.py, pixelize.py, anims/*.json) and art/previews/trial3d
# (the free test's strips for the comparison); writes only tools/art/model3d/gladiator_hf.blend and art/previews/model3d.
set -e
cd "$(dirname "$0")/../../.."
B="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
M=tools/art/model3d; T=tools/art/trial3d; OUT=art/previews/model3d; RAW=$OUT/raw

blend() {   # run Blender; show its OK and error lines; stop the run when the OK line is missing
  log=$("$B" -b "$@" 2>&1) || true
  echo "$log" | grep -E " OK |Error|Traceback" || true
  echo "$log" | grep -q " OK "
}

blend --factory-startup --python-exit-code 1 --python $M/build_hf.py
ANIMS="$*"; [ -n "$ANIMS" ] || ANIMS="rest walk run jab1 fsmash"
for a in $ANIMS; do for g in A B; do
  blend $M/gladiator_hf.blend --factory-startup --python-exit-code 1 --python $M/render_hf.py -- \
    --anim $T/anims/$a.json --gear $g --out $RAW
  python -B $T/pixelize.py --raw $RAW --anim $a --gear $g --out $OUT
done; done
python -B $M/compare_hf.py
