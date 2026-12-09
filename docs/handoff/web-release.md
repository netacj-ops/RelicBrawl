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
bash tools/net/export_web.sh build/web    # writes build_id.json, exports, gzips the wasm (leaves index.wasm.gz)
cd build && cf deploy web                 # same link; friends just refresh
```

Use the script, not Godot's export by hand: it writes `build_id.json`, which the online same-build check hashes
(`net/build_id.gd`). An export without it gets the same id as every other build with the same two data files, and
an old open tab is then let into a match with the new code (the full audit's WEB-6).

- `cf auth whoami` checks the sign-in; `cf auth login` if it has expired (the owner signs in).
- If `build/package.json` is gone, recreate it with the line above, or the Worker gets named "web"
  and you get a different link.
- To test locally first: `cd build/web && python -m http.server 8765`, open http://127.0.0.1:8765.
- To take it down: `cf workers delete relic-brawl-mvp`.

## Online play

- The menu's "Host online" and "Join" work in the browser build only. They need the rooms Worker,
  `relic-brawl-rooms` (`net/worker/`, its own deploy: `cd net/worker && npm install && cf deploy`; its tests:
  `npm test`). Its secrets `TURN_KEY_ID` and `TURN_TOKEN` turn the relay on (docs/net/DESIGN.md §3.0, §6).
- Every export gets a new build id, so after a deploy friends with an old tab are told
  "Different game version: both of you refresh the page". Everyone in a room must be on the same export.

## What friends should know

- Desktop browser with a keyboard. Click the game once if keys do nothing (focus).
- Keys: A/D move, Space jump, J attack (full list in the top bar). F6 turns the CPU on/off.
- Gamepads: browsers only expose a pad after a button is pressed while the page is focused;
  this was not tested (no pad in the test browser).
- Phones and tablets: no touch controls, so not playable.
- Sound: browsers start audio only after the first click or key.
