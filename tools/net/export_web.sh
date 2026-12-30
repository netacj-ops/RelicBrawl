#!/usr/bin/env bash
# The one web export recipe (docs/net/DESIGN.md, docs/handoff/web-release.md). Run in Git Bash from the repo root:
#   bash tools/net/export_web.sh              the online preview build, to build/online/web
#   bash tools/net/export_web.sh build/web    the main link's build
# Deploy after it with:  cd build/online && cf deploy web   (or: cd build && cf deploy web)
set -euo pipefail
OUT="${1:-build/online/web}"
G="$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
# The same-build check hashes this: the commit only, so the two sites built from one commit let their players meet.
# "-dirty" marks uncommitted or untracked changes other than the .import and .uid files every --import rewrites (two dirty exports of one commit still match: commit before deploying).
echo "{\"commit\": \"$(git rev-parse --short HEAD)$([ -z "$(git status --porcelain -- . ':!*.import' ':!*.uid')" ] || echo -dirty)\"}" > build_id.json
rm -rf "$OUT" && mkdir -p "$OUT"
# The folder above names the Worker: the preview's is written here, the main link's build/package.json is kept.
[ "$OUT" != build/online/web ] || echo '{"name":"relic-brawl-online","private":true}' > build/online/package.json
# The fighters' own sounds are licensed recordings and never in git: in for this export only, gone after it. None made yet: as before.
trap 'bash tools/art/sfx/own_sounds.sh out; rm -f art/frames/*/*.drawings' EXIT
bash tools/art/sfx/own_sounds.sh in || true
"$G" --headless --path . --import  # also for the pack tool below: a picture not imported yet would be missing in it without a word
# The fighters' drawings one by one, in place of their whole sheets, which the preset leaves out (view/drawings.gd):
# a quarter of the picture memory. For this export only; every fighter must have his, or he would be drawn as nothing.
"$G" --headless --path . -s tools/art/atlas/drawings.gd
for f in art/frames/*/sheet_0.png; do d=$(dirname "$f"); [ -s "$d/$(basename "$d").drawings" ] || { echo "export: no drawings for $d"; exit 1; }; done
"$G" --headless --path . --export-release "Web" "$OUT/index.html"
gzip -9 -n -f "$OUT/index.wasm"   # Cloudflare's 25 MiB file limit (web-release.md); -n: no date in it, so an update does not fetch it again
# index.pck goes up in pieces, for the same limit; tools/net/web_shell.html joins them. tools/net/cut_pck.py cuts it
# where its files end and names each piece by its own content, so a returning player fetches only what an update
# changed; the page lists every piece's size and content and takes no other. It checks that the pieces join to the
# pack byte for byte, writes the list into index.html and removes index.pck.
# PCK_CUT=old bash tools/net/export_web.sh ...   the former way (4 MiB pieces named by the whole pack), if the new one ever fails.
# PCK_CUT=first bash tools/net/export_web.sh ... title first: the game starts with a first pack (code, title, menu, select,
#   maps, music, shared art and sound) and the page fetches one pack a fighter behind it (view/packs.gd). Off unless
#   asked for: without it the game finds everything in its one pack, as before.
PY=$(command -v python || command -v python3)
"$PY" tools/net/cut_pck.py "$OUT" ${PCK_CUT:-} $([ "${PCK_CUT:-}" = first ] && echo .)
"$PY" tools/net/cut_pck.py --check "$OUT"
# The loading page's art (tools/net/web_shell.html loads it from loader/): the game's own copy is inside the pck, which comes later.
mkdir -p "$OUT/loader" && cp art/ui/loader/*.webp art/ui/loader/*.png "$OUT/loader/"
cp art/music/main_theme/full.ogg "$OUT/theme.ogg"  # the loading page plays it first (web_shell.html, relicTheme)
# Several games in one tab, for testing alone: a hidden tab stops running, frames in one tab do not.
# two.html?n=3 makes 3 (2 to 4); other words (rooms=...) pass through to the games.
cat > "$OUT/two.html" <<'HTML'
<!doctype html><title>Relic Brawl: several players, one tab</title>
<body style="margin:0;background:#111;display:flex;flex-wrap:wrap">
<script>
const p = new URLSearchParams(location.search), n = Math.min(Math.max(+p.get("n") || 2, 2), 4);
p.delete("n");
const q = "index.html?" + (p.toString() ? p + "&" : ""), frames = [];
for (let i = 0; i < n; i++) {
  const f = document.createElement("iframe");
  f.allow = "gamepad";
  f.style = `width:50%;height:${n > 2 ? 50 : 100}vh;border:0`;
  frames.push(document.body.appendChild(f));
}
frames[0].src = q + "host=1";               // the host tells this page its room code, the rest join it
addEventListener("message", function code(e) {  // only from our own game: any page can post to this one
  if (e.origin !== location.origin || !/^[A-Z0-9]{3,8}$/.test(e.data)) return;
  removeEventListener("message", code);
  frames.slice(1).forEach(f => f.src = q + "join=" + e.data);
});
</script>
HTML
# No other site may put the game in a frame, and a piece's name never gets other content (it is its content's hash; the
# former way's is the whole pack's hash and a number), so browsers keep it without
# asking again (Cloudflare's static assets read this file). The two Cross-Origin lines are what a browser asks for before
# it allows threads: without them the game does not start. Threads keep the sound whole while a frame is slow.
echo "/*
  Content-Security-Policy: frame-ancestors 'self'
  Cross-Origin-Opener-Policy: same-origin
  Cross-Origin-Embedder-Policy: require-corp
/pck/*
  Cache-Control: public, max-age=31536000, immutable" > "$OUT/_headers"
BIG=$(find "$OUT" -type f -size +25600k)
[ -z "$BIG" ] || { echo "Over Cloudflare's 25 MiB a file: $BIG"; exit 1; }
[ "$(find "$OUT" -type f | wc -l)" -le 15000 ] || { echo "Over 15,000 files (Cloudflare takes 20,000 a version)"; exit 1; }
ls -la "$OUT"
