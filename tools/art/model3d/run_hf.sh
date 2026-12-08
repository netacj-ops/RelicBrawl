#!/bin/sh
# Build the Higgsfield Gladiator on the trial skeleton, render it like the trial, pixelize, then the comparison files.
#   sh tools/art/model3d/run_hf.sh               # build, then rest walk run jab1 fsmash with gear A and B, then compare
#   sh tools/art/model3d/run_hf.sh walk jab1     # only these moves (compare_hf.py needs every move rendered once)
# Reads tools/art/trial3d (build.py, render.py, apply.py, pixelize.py via pixelize_hf.py, anims/*.json), his own
# action files in tools/art/model3d/anims (OWN) and art/previews/trial3d
# (the free test's strips for the comparison); writes only tools/art/model3d/gladiator_hf.blend and art/previews/model3d.
set -e
cd "$(dirname "$0")/../../.."
B="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
M=tools/art/model3d; T=tools/art/trial3d; OUT=art/previews/model3d; RAW=$OUT/raw
OWN=" walk run jab1 fsmash "   # moves played from his own action file in $M/anims (make_anims.py; both gear sets); the rest: the trial's

blend() {   # run Blender; show its OK and error lines; stop the run when the OK line is missing
  log=$("$B" -b "$@" 2>&1) || true
  echo "$log" | grep -E " OK |Error|Traceback" || true
  echo "$log" | grep -q " OK "
}

blend --factory-startup --python-exit-code 1 --python $M/build_hf.py
ANIMS="$*"; [ -n "$ANIMS" ] || ANIMS="rest walk run jab1 fsmash"
for a in $ANIMS; do
  case "$OWN" in *" $a "*) act=$M/anims/$a.json ;; *) act=$T/anims/$a.json ;; esac
  for g in A B; do
    blend $M/gladiator_hf.blend --factory-startup --python-exit-code 1 --python $M/render_hf.py -- \
      --anim $act --gear $g --out $RAW
    python -B $M/pixelize_hf.py --raw $RAW --anim $a --gear $g --out $OUT
  done
done
python -B $M/compare_hf.py
