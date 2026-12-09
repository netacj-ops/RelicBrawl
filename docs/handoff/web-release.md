# Web release (browser link for friends)

Live link: https://relic-brawl-mvp.scratch-2026-11-27-0a6e7c.workers.dev
First deployed 2026-12-08 from commit c5a6e41 (walk_speed 618). Anyone with the link can play.

## What it is

- Godot 4.7.2 Web export, preset "Web" in `export_presets.cfg` (preset.1). Single-threaded
  (`variant/thread_support=false`), so it needs no COOP/COEP headers. Web uses the Compatibility
  renderer automatically; the game draws the same as on desktop.
- Hosted on Cloudflare as an assets-only Worker named `relic-brawl-mvp`, deployed with the `cf` CLI.
  `build/package.json` (`{"name":"relic-brawl-mvp","private":true}`) is what gives the Worker its name.
- Download: about 13.3 MB (index.wasm.gz 10.1 MB, index.pck 3.1 MB, the rest small).

## The 25 MiB limit and the gzip trick

Cloudflare refuses any single file over 25 MiB, and Godot's `index.wasm` is 39.5 MB. So after export
the wasm is gzipped to `index.wasm.gz` (10 MB) and the original deleted. The preset's
`html/head_include` adds a small script to `index.html` that catches the loader's fetch of
`index.wasm`, fetches `index.wasm.gz` instead and unpacks it in the browser with `DecompressionStream`
(Chrome/Edge 80+, Firefox 113+, Safari 16.4+). No R2 bucket or Worker code needed.
If you ever see a stuck loading bar, check that `index.wasm.gz` exists and `index.wasm` does not.

## Re-export and re-deploy (after a game change)

Run in Git Bash from the repo root. Export templates for 4.7.2.stable are already installed in
`%APPDATA%\Godot\export_templates\4.7.2.stable`.

```bash
G="$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
rm -rf build/web && mkdir -p build/web
"$G" --headless --path . --export-release "Web" build/web/index.html
gzip -9 -f build/web/index.wasm          # leaves index.wasm.gz, removes index.wasm
cd build && cf deploy web                 # same link; friends just refresh
```

- `cf auth whoami` checks the sign-in; `cf auth login` if it has expired (the owner signs in).
- If `build/package.json` is gone, recreate it with the line above, or the Worker gets named "web"
  and you get a different link.
- To test locally first: `cd build/web && python -m http.server 8765`, open http://127.0.0.1:8765.
- To take it down: `cf workers delete relic-brawl-mvp`.

## What friends should know

- Desktop browser with a keyboard. Click the game once if keys do nothing (focus).
- Keys: A/D move, Space jump, J attack (full list in the top bar). F6 turns the CPU on/off.
- Gamepads: browsers only expose a pad after a button is pressed while the page is focused;
  this was not tested (no pad in the test browser).
- Phones and tablets: no touch controls, so not playable.
- Sound: browsers start audio only after the first click or key.
