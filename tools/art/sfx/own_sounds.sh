#!/usr/bin/env bash
# The fighters' own sounds, for an export only. Their licence lets them be heard in the game but not handed
# on as files, so they live outside the repository,
# art/sfx/own/ is git-ignored, and this only copies files by name: nothing here opens a sound.
#   bash tools/art/sfx/own_sounds.sh in [folder]   copies them to art/sfx/own/; exit 1 when there are none
#   bash tools/art/sfx/own_sounds.sh out           takes them out again (the tests expect the game without them)
# tools/net/export_web.sh does both. For another export: in, Godot's --import, the export, out.
set -euo pipefail
cd "$(dirname "$0")/../../.."
TO=art/sfx/own
FROM="${2:-${RB_SOUNDS:-/d/RelicBrawl-work/redesigns/sounds/free/game}}"
case "${1:-}" in
out) rm -rf "$TO" ;;
in)
	rm -rf "$TO"
	mkdir -p "$TO"
	n=0
	files=()
	out=$(grep -lE '"draft": *true' content/fighters/*.json | xargs -r -n1 basename -s .json | paste -sd'|')  # off the roster: theirs stay out
	for f in "$FROM"/*.wav "$FROM"/air_*.ogg "$FROM"/ui_*.ogg; do  # Ogg: the maps' long loops and the menus' (Sfx.ui_stream)
		b="${f##*/}"
		[[ "$b" =~ ^[a-z]+(_[a-z0-9]+)*_[0-4]\.(wav|ogg)$ ]] && [ -s "$f" ] || continue
		[[ -z "$out" || ! "$b" =~ ^($out)_ ]] || continue
		files+=("$f")
		n=$((n + 1))
	done
	[ $n -eq 0 ] || printf '%s\0' "${files[@]}" | xargs -0 cp -t "$TO"  # one cp for all: a program a sound took 25 minutes
	echo "own sounds: $n files from $FROM"
	[ $n -gt 0 ] || { echo "own sounds: none, the game sounds from its shared ones"; exit 1; }
	;;
*) echo "in or out"; exit 2 ;;
esac
