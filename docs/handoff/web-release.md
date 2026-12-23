# Web release (browser link for friends)

Live link: https://relic-brawl-mvp.scratch-2026-11-27-0a6e7c.workers.dev
First deployed 2026-12-08 from commit c5a6e41; since then re-deployed from a clean worktree of each pushed commit with tools/net/export_web.sh, see below. Anyone with the link can play.

## What it is

- Godot 4.7.2 Web export, preset "Web" in `export_presets.cfg` (preset.1). Threaded
  (`variant/thread_support=true`): without threads the engine mixes sound on the page's one thread with 43 ms in hand,
  and two ordinary frames in a row left holes in the music ("statick and clippy", 2026-12-22). A browser allows threads
  only with the two Cross-Origin headers in `_headers`; without them the page says what is missing. Web uses the Compatibility
  renderer automatically; the game draws the same as on desktop.
- Hosted on Cloudflare as an assets-only Worker named `relic-brawl-mvp`, deployed with the `cf` CLI.
  `build/package.json` (`{"name":"relic-brawl-mvp","private":true}`) is what gives the Worker its name.
- Download: about 18 MB at af0ce41 (index.wasm.gz 10.1 MB, index.pck 8.0 MB, the rest small).
  index.pck may be any size: it goes up in pieces (below). Both presets' `exclude_filter` keep the
  big unused folders out: `art/reference/*` (about 90 MB of redraw sources), `art/ui/raw/*` and `art/ui/board/*`
  (UI mockups; leaving out `board` took the pck from 14.5 to 8.0 MB at af0ce41), `art/models/*` and tool files.
  After an export, check the pck size; a sudden jump means a new folder needs excluding.

## The 25 MiB limit and the gzip trick

Cloudflare refuses any single file over 25 MiB, and Godot's `index.wasm` is 39.5 MB. So after export
the wasm is gzipped to `index.wasm.gz` (10 MB) and the original deleted. The preset's
`html/head_include` adds a small script to `index.html` that catches the loader's fetch of
`index.wasm`, fetches `index.wasm.gz` instead and unpacks it in the browser with `DecompressionStream`
(Chrome/Edge 80+, Firefox 113+, Safari 16.4+). No R2 bucket or Worker code needed.
If you ever see a stuck loading bar, check that `index.wasm.gz` exists and `index.wasm` does not.

`index.pck` goes up in pieces, written by `tools/net/cut_pck.py` (run by the export script). The pack is cut where
the files inside it end: a file of 256 KB or more is a piece of its own, small files go in runs, no piece is over
8 MiB. Each piece is named by its own content (the first 32 hex of its SHA-256), so a piece whose files did not change
has the same name in the next update and a returning player's browser already holds it: only what changed is fetched.
The script writes the list (name, bytes, content) into `index.html`; `tools/net/web_shell.html` fetches four at a time,
takes a piece only with the listed size and content, asks again up to 4 times past the browser's cache, and hands them
to the engine in order as one file. Then the loading page says so. A page of an older version can never get a newer
version's data: its list names contents, and a piece that is gone is a 404. `_headers` lets browsers keep `pck/*` for a
year, which is right only because a name never gets other content.
`PCK_CUT=old bash tools/net/export_web.sh ...` cuts the former way (4 MiB pieces named `<pack's hash>.000` and on), should
the new one ever fail; the page reads both. Checks: `python tools/net/cut_pck.py --check <export folder>` (every listed
piece whole, they join to the pack), `--against <older export> <export folder>` (MB a returning player fetches),
`--self-test`, and `node tools/net/pieces_test.mjs` (the page's download lines against a pretend server with faults).
Cloudflare's limits: 25 MiB a file, 20,000 files a Worker version (https://developers.cloudflare.com/workers/platform/limits/#static-assets).

## Re-export and re-deploy (after a game change)

Run in Git Bash from the repo root. Export templates for 4.7.2.stable are already installed in
`%APPDATA%\Godot\export_templates\4.7.2.stable`. Always build a pushed commit from a clean copy:
the working folder often has other sessions' uncommitted changes, and online play only matches
players whose builds share the same build_id.json.

```bash
C=6c4d30a                                  # the commit to ship (pushed)
S="/d/RelicBrawl-work/worktrees/web-$C"; git worktree remove --force "$S" 2>/dev/null; git worktree add --detach "$S" $C   # a clean checkout
G="$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
"$G" --headless --path "$S" --import
(cd "$S" && bash tools/net/export_web.sh out)   # build_id.json (the commit, plus "-dirty"), export, gzip, two.html
rm -rf build/web && cp -r "$S/out" build/web
git worktree remove --force "$S"
cd build && cf deploy web                 # same link; prints the version id. Friends refresh.
```

Use the script, not Godot's export by hand: it writes `build_id.json`, which the online same-build check hashes
(`net/build_id.gd`). An export without it gets the same id as every other build with the same two data files, and
an old open tab is then let into a match with the new code (the full audit's WEB-6). The id is the commit alone,
with "-dirty" when the checkout has changes other than the `.import` and `.uid` files the import above
rewrites (since 39ed4ca), so a clean worktree's build id is just the commit.
Two exports of one commit match each other, so the main link and the preview built from one commit let their
players meet.

- `cf auth whoami` checks the sign-in; `cf auth login` if it has expired (the owner signs in).
- If `build/package.json` is gone, recreate it with the line above, or the Worker gets named "web"
  and you get a different link.
- To test locally first: `python tools/net/serve_web.py 8775 build/web` (a plain server lacks the headers the threads need), open http://127.0.0.1:8775.
  Before testing, check nothing else listens on the port (`netstat -ano | grep :8775`) and that
  `curl -s http://127.0.0.1:8775/ | grep "const PCK"` shows the name of the files in the export's `pck` folder.
  Windows lets two servers bind one port, and the older one answers: on 2026-12-10 a leftover server on 8765 made
  several online gates test an old build.
- Exports and clean checkouts go on D: (`D:\RelicBrawl-work\worktrees\`); C: ran out of space once.
- To take it down: `cf workers delete relic-brawl-mvp`.

## Online play

- The menu's "Host online" and "Join" work in the browser build only. They need the rooms Worker,
  `relic-brawl-rooms` (`net/worker/`, its own deploy: `cd net/worker && npm install && cf deploy`; its tests:
  `node test/rooms.test.mjs`, no packages needed). When a commit changes `net/worker/`, deploy the Worker first,
  from the same clean worktree, then the web build: the new lobby's 20 s "ping" needs the new Worker (27fd503).
  Its secrets `TURN_KEY_ID` and `TURN_TOKEN` turn the relay on (docs/net/DESIGN.md §3.0, §6).
- Every commit gets a new build id, so after a deploy friends with an old tab are told
  "Different game version: both of you refresh the page". Everyone in a room must be on the same commit.
- The rooms Worker only serves pages from the links in `ORIGINS` (`net/worker/src/index.js`): the main link,
  the online preview, and localhost/127.0.0.1. Any other link (a renamed Worker, one named "web", a custom domain,
  a per-version preview URL, a 192.168.x.x LAN address) gets "This page may not use the Relic Brawl room server":
  add it to `ORIGINS` and redeploy the rooms Worker. Joins are limited to 20 a minute per address, so run
  several-player browser tests against the live Worker one after another, not at once.

## What friends should know

- Desktop browser with a keyboard and mouse. Click the game once if keys do nothing (focus).
- Keyboard 1: A/D move, W jump (a tap is a short hop), S down, Space shield and dodge,
  left mouse button attack, right mouse button smash (aimed with W A S D), K special, I grab.
  Keyboard 2 keeps its arrows-and-numpad layout. F6 turns the CPU on/off.
- Every key and button can be remapped on the menu's Controls screen (also from the Esc pause
  panel); the choice is saved in that browser.
- Right click on the game is the smash, so the browser's right-click menu is blocked there.
- Gamepads: browsers only expose a pad after a button is pressed while the page is focused;
  this was not tested (no pad in the test browser).
- Phones and tablets: no touch controls, so not playable.
- Sound: browsers start audio only after the first click or key.
