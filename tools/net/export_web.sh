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
# Two games side by side in one tab, for testing alone: a hidden tab stops running, two frames do not.
cat > build/online/web/two.html <<'HTML'
<!doctype html><title>Relic Brawl: two players, one tab</title>
<body style="margin:0;background:#111;display:flex;gap:4px">
<iframe id="a" style="flex:1;height:100vh;border:0" allow="gamepad"></iframe>
<iframe id="b" style="flex:1;height:100vh;border:0" allow="gamepad"></iframe>
<script>
const q = location.search;                    // e.g. ?rooms=ws://127.0.0.1:8787
a.src = "index.html" + (q ? q + "&" : "?") + "host=1";
addEventListener("message", e => { b.src = "index.html" + (q ? q + "&" : "?") + "join=" + e.data; });
</script>
HTML
ls -la build/online/web
