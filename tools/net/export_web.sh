#!/usr/bin/env bash
# Exports the online preview build to build/online/web (docs/net/DESIGN.md, docs/handoff/web-release.md).
# Run in Git Bash from the repo root. Deploy after it with:  cd build/online && cf deploy web
set -euo pipefail
G="$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
# The same-build check hashes this: the commit, plus "+" when there are uncommitted changes.
echo "{\"commit\": \"$(git rev-parse --short HEAD)$(git diff --quiet HEAD || echo +$(date +%s))\"}" > build_id.json
rm -rf build/online/web && mkdir -p build/online/web
echo '{"name":"relic-brawl-online","private":true}' > build/online/package.json
"$G" --headless --path . --export-release "Web" build/online/web/index.html
gzip -9 -f build/online/web/index.wasm   # Cloudflare's 25 MiB file limit (web-release.md)
# Several games in one tab, for testing alone: a hidden tab stops running, frames in one tab do not.
# two.html?n=3 makes 3 (2 to 4); other words (rooms=...) pass through to the games.
cat > build/online/web/two.html <<'HTML'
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
addEventListener("message", e => frames.slice(1).forEach(f => f.src = q + "join=" + e.data), { once: true });
</script>
HTML
ls -la build/online/web
