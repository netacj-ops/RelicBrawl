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
"$G" --headless --path . --export-release "Web" "$OUT/index.html"
gzip -9 -f "$OUT/index.wasm"   # Cloudflare's 25 MiB file limit (web-release.md)
split -b 20971520 -d -a 1 "$OUT/index.pck" "$OUT/index.pck." && rm "$OUT/index.pck"   # the same limit: the page joins the pieces (head_include in export_presets.cfg, the same size there)
# The loading page's art (tools/net/web_shell.html loads it from loader/): tools/ is not exported, so it is copied here.
mkdir -p "$OUT/loader" && cp tools/net/loader/loader_backdrop.png tools/net/loader/loader_plate.png art/ui/fonts/alegreya/Alegreya.ttf "$OUT/loader/"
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
# No other site may put the game in a frame (Cloudflare's static assets read this file).
echo "/*
  Content-Security-Policy: frame-ancestors 'self'" > "$OUT/_headers"
ls -la "$OUT"
