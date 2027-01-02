# Online play: design

Owner's ask (2026-12-08): "add controller support and a way to play online vs your friends", in the browser
link, 1v1 first and then up to 4, on the owner's Cloudflare account. This note is the plan the code follows.
Branch `online-rollback`. PLAN §8.3 and §12.2 are the rules it builds on.

## 1. Controllers (done, stage 1)

- A gamepad **joins with its first button press** and takes the lowest free seat (`InputReader.join`). It keeps
  the seat until unplugged (`leave`), so hot-plugging never moves another player, and a device that only looks
  like a gamepad (some keyboards and mice do on Windows) never takes a seat. Player 1 is still keyboard 1 and
  his pad together (MVP §2.1).
- In a browser a pad only exists for the page after a button press with the page focused. Godot then reports it
  as connected; on web that connection is taken as the join, so the first press is not lost.
- The top hint bar has a third line: who holds which pad (by the pad's name), or "press any button on it to
  join" ("click the game, then..." on web). Joining and unplugging show a message.
- A pad in seat 3 or 4 raises the fighter count and restarts the match. Start restarts after a win.
- **Changed from MVP §2.1 and §9:** the CPU plays fighter 2 only while no pad sits in seat 2 (before: unless a
  second pad was plugged in at start). Keyboard 2 still needs F6 to OFF.
- Not tested: any real pad, on desktop or in a browser. No pad on the build machine. See §8.

## 2. Pieces

```
view/main.gd ── menu: Local / Host online / Join (code)
   │
net/net_game.gd        drives one online match: lobby, start, ticks, HUD numbers        (Node)
   ├─ net/rollback.gd  the rollback session: inputs in, sim frames out                    (pure, no Node, no clock)
   ├─ net/transport.gd the one interface: send(peer, bytes), poll(), peers' states
   │    ├─ net/loopback_transport.gd   tests: latency, jitter, loss, from a seeded Rng
   │    └─ net/webrtc_transport.gd     WebRTC data channels, signalled over a WebSocket
   └─ net/build_id.gd  the same-build hash
net/worker/            the signalling Worker + Durable Object (its own Worker, `relic-brawl-rooms`)
```

`core/` is not touched: rollback needs only `Sim.step`, `save_state`, `load_state` and `checksum`, which exist.
Everything in `net/` lives outside the sim. `net/rollback.gd` uses integers only and never reads a clock, a
device or the network, so the test harness can drive two of them exactly.

## 3. Rollback (`net/rollback.gd`)

- Each peer runs the whole sim. Only inputs cross the network (one int per player per frame).
- **Input delay** `d`: the input read on tick `t` is for frame `t + d`. `d` comes from the ping measured in the
  lobby, by PLAN §8.3's table: 0 frames up to 100 ms, 1 up to 180 ms, 2 above, plus 1 with 3 or 4 peers. The
  host picks it and sends it in the start message, so both peers use the same value.
- **Prediction:** a remote input that has not arrived is taken to be that player's last known input.
- **Rollback:** the session keeps the saved state at the start of each of the last 10 frames (`RING`) and every input.
  When a real input arrives that differs from what was predicted for frame `f`, the next tick loads the state
  of the earliest such `f` and re-steps to the present with the corrected inputs. An input that matches the
  prediction costs nothing.
- **Limit:** 8 frames (PLAN §8.3). If the oldest unconfirmed frame is 8 behind, the tick does not advance (the
  game waits, it never teleports).
- **Time sync:** each packet carries the sender's frame. A peer that is more than 1 frame ahead of where the
  other should be (its frame plus half the round trip) skips ticks until they agree, more often the further
  ahead: 1 frame ahead, one tick in 8; 2, one in 4; 4 or more, every tick. So neither peer lives permanently in
  the other's past, and against a slow device (50 Hz) the fast one waits instead of rolling back 7-8 frames.
- **Catch-up:** while an online session exists, Godot runs at most 2 physics ticks a frame (`NetGame.CATCH_UP`,
  default 8): a frame of 8 four-player rollback ticks starves the browser page. A late game is waited for.
- **Effects:** `Rollback.take_events()` hands the view the events of every frame stepped since the last call,
  a rollback's re-steps included, each (frame, event) once. Effects of a wrong guess stay on screen.
  `Rollback.take_blows()` hands out the hits and throws only once their frame is confirmed, with their true numbers:
  for what must come out the same on every screen (the finishing blow's roll).
- **Confirmed frame:** the newest frame for which every player's real input is known. State up to there is
  final and identical on all peers.
- **Sync check:** every 30 frames, once that frame is confirmed, each peer sends `(frame, Sim.checksum())`. A
  mismatch stops the match with "The two games fell out of step" on screen (C copies the report) and both checksums in the browser console;
  each peer keeps its input log (seed + inputs is a full replay) and prints it for a bug report.
- **Events under rollback:** hit effects and sounds play from a frame's first (predicted) simulation and are not
  replayed on a re-step. A mispredicted hit can flash an effect that did not happen; the sim itself is right.
  `shortcut:` fine at 8 frames; upgrade to confirmed-only effects for KOs if phantom KOs show in play.
- **A guessed win decides nothing:** a predicted fall past the blast line can show a winner for a few frames.
  `Rollback.decided()` is true once every real input up to the frame the winner showed is here; the rematch
  (Enter, and a guest's `again`) asks it, not `sim.winner()`. The winner's banner and his victory animation still
  follow the guess, like the other effects.
- **Settings are locked online:** the tuning panel (F4), F5 reload, F7, pause and frame step are off, so both
  peers step the same `Tuning` and `Moves`. A match loads both data files afresh when it goes online, so values
  the panel changed in a local fight before never reach it: the build check (§6) hashes the files.

### 3.0 Getting connected: STUN, the TURN relay, and giving up (2026-12-09)

- The rooms Worker gives each player the ICE servers when he joins: Cloudflare STUN, and a Cloudflare TURN login
  that lasts 4 hours. The browser tries a direct connection first and uses the relay only when the two routers
  block each other (two homes often do). The TURN key is in the Worker's secrets (`TURN_KEY_ID`, `TURN_TOKEN`,
  set with `cf workers secrets update`); it is never in the game files. Cost: 1,000 GB a month free, then
  $0.05 per GB; a match sends about 10 MB an hour per pair.
- Joining never waits for ever: 10 s without a seat from the room server, or 25 s without a connection to a
  player, ends it with the reason on screen (the other game is not answering / the networks block each other).
  The one who joined later is the one who leaves; the room goes on.
- The browser console logs `NET ice servers`, and per player `NET link to seat N open|failed ... candidates`
  with the kinds seen (host, srflx, relay). The corner of the screen says `direct` or `relay`.
- `ICE=relay node tools/net/two_tab_test.mjs <link>/index.html 30 2` plays a match through the relay only.

### 3.1 Three and four players, and a player who drops (stage 3)

- **Mesh:** every pair of players has its own connection. Each sends its own inputs to each other player. A
  frame is confirmed when every human's input for it is here. The delay is the table's value for the worst ping
  plus 1 (PLAN §8.3).
- **Seats and players:** a seat is a place in the room (0 = the host). The start message lists the seats in
  the match; a fighter's number is his seat's place in that list.
- **A friend still connecting:** the room tells the host who joined before that player's connection is open
  (`Transport.joining()`). Until it opens, or is given up after 25 s, the host reads "Player N is connecting...",
  `can_start()` is false, Enter does nothing, and `players()` lists him as not ready.
- **In charge:** the lowest seat still playing. It starts matches and rematches and settles drops, so the
  session survives the host leaving.
- **A drop** (his connection closed, or 5 s of real time without a packet, or 1 s without one once the room has said he left; in a match the room's word alone drops nobody, it may just be his room socket closing; a game that itself stood
  still for over 1 s starts that count again, so its own hitch is not read as everyone else's silence): the player in charge asks
  every other player how many of the dropped player's inputs he holds (`drop` / `have`), takes the newest, and
  tells everyone that frame with those inputs (`bot`). From the next frame the CPU's brain (`Bot.think`, a
  pure function of the sim) plays his fighter. Every peer works its inputs out itself on every step, re-steps
  included, so nothing more is sent for him. A player who cannot hear one other player tells the one in charge
  (`lost`); he never decides alone. A `lost` from a player who is himself being dropped is ignored: when one link
  between two guests breaks, both report, the first report wins, and one of them goes, not both.
- A dropped player does not come back in that match. A rematch is for the players still there. When nobody
  else is left: "Everyone else left the game"; one on one the host is back in his lobby under the same code instead.
- `shortcut:` if the player in charge and one other lose each other but both still reach the rest, each thinks he
  is in charge and both try to settle it. As measured with 3 players, every game then ends with "Everyone else
  left the game" (not DESYNC, as this note said before). Upgrade to a vote if this shows in play.

### 3.2 Friends on one computer (a page with several players)

- **A seat is a page.** It has one connection to every other page, whoever plays at it. `NetGame.more` holds its other
  players (fighter, name, colour); in the match the seat stands in `_seats` once for each of them, side by side
  (`[0, 0, 1]`: two friends here, one online). The page's first player stands for it: acks, ping, time sync, checksums.
- **Lobby:** a page tells its players as `more` beside its own pick. The host counts; whoever does not fit is told
  `{full: n}` (n more would fit) and is out, the room goes on. `NetGame.MOST` (eight) is the limit of a match.
- **A drop** gives all the page's players to the CPU from one frame on (`tail` holds each one's last inputs in turn).
  When the last other page goes and two or more play here, the fight goes on here, and the room opens again after it.
- **Input delay** is one for the match, friends on one computer included, and goes by the number of pages.
- **The fire** (view/main.gd `_invite`): "invite online" opens a room whose lobby is the fighter select. Who has come sits
  there with the pick his page told. No CPU goes online. Where a page joins or hosts from the menu, all its pads are one
  player's, as ever, until "more players here" is pressed.
- A pad that comes out leaves its fighter standing (nothing pauses online); a button on it brings it back.

## 4. Packets (unreliable channel)

One kind of packet, sent every tick, little-endian:

| Field | Size | Meaning |
|---|---|---|
| match | u8 | the match's number, 1 to 255: a packet from before a rematch is dropped |
| frame | u32 | the sender's current frame (for time sync) |
| ack | s32 | the newest of the receiver's frames whose input the sender has (−1 before the first) |
| first | u32 | the frame of the first input below |
| count | u8 | inputs that follow: every one not yet acked, 32 at most |
| inputs | count × u32 | the sender's inputs for `first`, `first + 1`, ... |
| sum_frame, sum | u32, u32 | the latest sync-check frame and its checksum (0, 0 = none yet) |

Redundancy is the resend: every packet carries all inputs the other side has not acked, so a lost packet is
covered by the next one 16 ms later, with no retransmit timer. About 40 bytes a packet, 60 a second.
A packet that is malformed, acks an input never sent or leaves a gap is dropped whole.

The ping is its own 5-byte packet twice a second (kind 2 out, kind 3 back, with the sender's clock in ms).
It is read once per tick, so it shows up to about 2 frames (33 ms) more than the wire's round trip.

Control messages go on a second, reliable channel, as JSON: `{start: seed, delay, match, seats}` from the player
in charge, `{again: 1}` (a rematch after a win; answered with a new start), in the lobby each guest's
`{links: n}` (how many players he is connected to: the host can start once everyone reaches everyone; a guest whose
link opened only after the start gets `{started: 1}` back and reads "The match started without you"; once a match is
decided every player sends the same message to every other, with his fighter for the next match, `choosing` while he
has the fighter select open or (with `map`) the stage select, and from the player in charge `hurry`, the seconds an asked-for rematch still waits), and the
drop messages of §3.1: `lost`, `drop`, `have`, `bot`.

## 5. Transport (`net/transport.gd`)

```gdscript
func send(peer: int, data: PackedByteArray, reliable := false) -> void
func poll() -> Array            # [[peer, data, reliable], ...] received since the last poll
func peers() -> PackedInt32Array   # connected peer ids (seat numbers)
func joining() -> PackedInt32Array # seats the room says are here whose connection is not open yet
```

- **WebRTC** (`webrtc_transport.gd`): one `WebRTCPeerConnection` per remote peer, two negotiated data channels:
  id 1 unordered with `maxRetransmits: 0` (inputs), id 2 reliable (control). The web export has WebRTC built
  in (the browser's). **Desktop** would need the `webrtc-native` GDExtension added to the project
  (godotengine/webrtc-native release, one folder); the same script then works, with one change: its room socket must send
  an allowed Origin (`_ws.handshake_headers`; see §6 `ORIGINS`), since Godot's own WebSocket sends none and the
  room server refuses a join without one. Not installed: the
  target is browser to browser.
- **Later:** ENet (LAN) and Steam each implement the same four functions.
- **ICE:** STUN `stun.cloudflare.com:3478` (Cloudflare's, free and unlimited, no key). That connects most home
  networks. Strict or symmetric NATs (some mobile and campus networks) need a TURN relay: see §7.

## 6. Rooms and signalling (`net/worker/`)

- A separate Worker, `relic-brawl-rooms`, deployed with the `cf` CLI. One SQLite-backed Durable Object per room
  (available on the Workers Free plan), WebSockets with the Hibernation API so an idle room costs nothing.
- **Host** opens `wss://…/room/new`: the Worker makes a 5-letter code (no I, O, 0, 1) and routes to the DO
  named by it. **Join** opens `wss://…/room/CODE`.
- The game keeps the WebSocket open for the whole session (hibernating, it costs nothing), so a player who
  closes the tab is known at once. The room lives only while its host's WebSocket is open: a host who loses it
  in the lobby is told ("Lost the room server..."), since his friends now get "No room with that code". After
  the start it is no longer needed.
- First message from each client: `{"hello": build_id}`. The DO refuses a build that differs from the host's
  ("different version: refresh the page"), a full room (the host's hello says how many seats his build plays with, 4 now; a build that does not say gets 2, so the
  stage 2 build keeps working on the same Worker) and a room whose match has started (the host
  sends `{"lock": 1}` at the first start).
- The lock is checked again at the hello (a socket opened before the start cannot be seated after it). A hello is
  refused before the TURN login is fetched, one hello a socket is answered, and the TURN call has a 3 s limit (then
  STUN only). A socket that has not said hello for 15 s gives its seat back when the next player joins.
- The DO then only relays: `{"to": seat, "sdp"|"ice": …}` between seats, those fields only (a player's message
  can never read as the room's own), and tells everyone who joined or left.
- `net/worker/test/rooms.test.mjs` (`npm test` in `net/worker`) runs the Worker's source against a stand-in for
  the Durable Object runtime: no network, no Cloudflare. 
- Who may use the rooms, and so the paid relay (full audit, WEB-2 parts 3 to 5, 2026-12-10): only a page whose
  `Origin` is the main link, the online preview link, or `http://localhost` / `127.0.0.1` on any port (a local
  build) gets a room; any other page is refused before a room is touched. So another site's page cannot use the
  rooms. A script can fake an Origin. The limit of 20 joins a minute from one address (the `JOINS` rate-limit
  binding in `cloudflare.config.ts`; an IPv6 address counts as its /64) slows
  it, but one TURN login lasts 4 hours, so the paid relay is still open to anyone who scripts it. The limit is
  a brake on bursts, not an exact cap: Cloudflare counts loosely and per location. Measured on the live Worker
  (2026-12-10): 60 joins at once gave 40 seated and 20 refused; 40 joins at one a second were all seated. A new link for the game must be added to `ORIGINS` in
  `src/index.js`, or its players read "This page may not use the Relic Brawl room server".
  No billing alert: the owner said no to one (2026-12-10; the month's relay use was about 140 MB of the free 1,000 GB).
  No game data goes through Cloudflare; once the match has started the WebSocket can close (before that, a guest whose host left is told "The host left the room", and a host who lost the room server is told so).
- **Same build** (`net/build_id.gd`): SHA-256 over `content/tuning.json`, every file in `content/fighters/` and `content/moves/`, and the `build_id.json`
  the export step writes (the git commit), plus the net protocol version. PLAN §8.2's rule.
- Free plan room: 100,000 DO requests a day; a room uses about 30. Codes die when the room empties.

## 7. TURN (in use since 2026-12-09: §3.0; the note below is the decision as it stood before)

Cloudflare has its own TURN (Realtime TURN, `turn.cloudflare.com`). Its docs say: a free tier of 1,000 GB,
then $0.05 per GB relayed; a TURN key is made in the dashboard (Realtime > TURN Server) or by API, and the
Worker would hand out short-lived credentials. A match is about 5 KB/s each way, so 1,000 GB is far more than
friends could use. But it is a metered product that can bill, and the docs do not say whether turning it on
needs a payment method. **So it is off until the owner says yes.** Without it, a pair of friends who are both
behind strict NATs will see "could not connect"; everyone else is fine. Adding it later is about 20 lines in
the Worker and none in the game (the Worker already sends the ICE server list to the clients).

## 8. Tests

- `tests/net/test_net_game.gd`: whole sessions over the loopback: the 4-player lobby and start, a guest dropping,
  the host dropping (the next seat takes charge and starts the rematch), 1v1 ending when the friend leaves. Also: the host cannot start while a friend who has
  his seat is still connecting (`test_the_host_cannot_start_while_a_friend_in_the_room_is_still_connecting`). The
  start message's stage builds every peer's sim (a match on the causeway stays in sync), and a start naming a stage
  this game lacks is refused, as one naming a fighter it lacks.
- `tests/net/test_rollback.gd`, headless and deterministic: two sessions over the loopback transport with
  latency, jitter, loss and reordering from a seeded Rng, both driven by scripted and bot inputs through a real
  fight. Asserted: every confirmed frame's checksum is equal on both peers; the final states are equal; both
  equal a plain `Sim` stepped straight with the same inputs; rollbacks really happened; a forced wrong input
  on one side is reported as a desync at the right check frame.
- Packet round trip, the delay table, the 8-frame stall.
- `tools/net/two_tab_test.mjs`: 2 to 4 real games in headless Edge, each in its own window (so its own thread,
  like separate machines), over real WebRTC and the rooms Worker; "drop" closes one halfway. Every game prints
  the checksum of the same confirmed frames every 5 s (`NET ...` in the browser console); the script fails on
  any mismatch. The test games run with `?norender=1`: headless Edge draws in software, and a page that cannot
  keep up with its drawing gets no network messages for seconds (seen as every player losing every other).
  `STATS=1` prints each connection's state and message counts; `ICE=host` gives the games no STUN server. `two.html?n=3` puts several games in one tab for a person testing alone (a hidden tab stops
  running); with 4 they share one thread and starve each other of network messages, so the script does not use it.
  Chrome's network throttling does not touch WebRTC, so bad networks are tested in the loopback harness only.
- **Needs a human:** a real gamepad (desktop and browser); two different home networks; a strict NAT.

## 9. Stages

1. Controllers and this note. **Done.**
2. 1v1 between two browsers, on a preview Worker (`relic-brawl-online`), not the main link. **Done 2026-12-08**:
   https://relic-brawl-online.scratch-2026-11-27-0a6e7c.workers.dev . The owner tries it before the main link changes.
3. **Done 2026-12-08, on the preview link.** 3 to 4 players: full mesh (each pair has its own connection), `+1` delay frame, the room takes 4 seats, a
   bot takes over a dropped player (PLAN §8.2). The session is written per player from the start, so this is
   lobby and mesh work, not a rewrite.

## 10. Run, test, deploy

```bash
# Unit tests (rollback harness included): 340+
./run_tests.ps1
# The preview build (writes build_id.json, exports to build/online/web, gzips the wasm, adds two.html)
bash tools/net/export_web.sh
cd build/online && cf deploy web          # Worker relic-brawl-online; build/online/package.json names it
# The rooms Worker
cd net/worker && npm install && cf deploy  # Worker relic-brawl-rooms; cf dev --port 8787 runs it locally
# 2 to 4 games against each other, headless: [page URL] [seconds] [players] [drop]
python tools/net/serve_web.py 8765 build/online/web
node tools/net/two_tab_test.mjs "" 60 4 drop    # 4 games, the last closes halfway; "" = the local servers,
                                               # or pass https://relic-brawl-online...workers.dev/index.html
```

Page words: `?join=CODE` joins at once (the host's "press C" link), `?host=1` hosts at once (each once: after
leaving, or a refusal, the page opens the menu, not the same room again),
`?rooms=ws://localhost:8787` uses a local rooms server. On screen online: `ping N ms  rollback N  delay N` top right.
To move online to the main link later: `NetGame.ROOMS` stays, and the main build is exported from a commit with `net/`.

## 11. Known limits (stage 2)

- In the lobby, a friend whose connection opened but whose game then stopped (a tab hidden at once, before it
  said `links`) holds the host's start with no time limit: the lobby has no silence timeout. The host can leave
  and make a new room. Found by the NET-3 review on 169c5ea; not fixed yet.
- A very slow device can drop everyone at once. When each frame takes far longer than its 16 ms (measured: about
  200 ms), the browser runs frames back to back and stops handing the data channels' messages to the game, so the
  game reads nothing while the messages pile up in the browser, and after 5 s (TIMEOUT_MS) every player drops every
  other. The "stood still" guard misses it: the game still ticks, it just hears nothing. Found in the headless test,
  where software WebGL made every drawn circle cost that much (fixed there by drawing nothing under `?norender=1`,
  master a13f573); real players' GPUs make those calls cheap. Not fixed for players yet. The catch-up cap (2 ticks a
  frame) did not cure it in the test. Ideas: count silence only while this game itself received anything, or ease the
  drawing when frames run slow.
- Browser only. Desktop shows "Online play works in the browser version only" (needs webrtc-native, §5).
- Two players whose networks block each other go through the TURN relay (§3.0); if that fails too, the one who
  joined later is told why after 25 s.
- A hidden or minimised tab stops running; the other players see "waiting", then "Player N left: the CPU plays on" after 5 s
  without packets. Keep the game's tab in front; every lobby says so (`NetGame.KEEP_IN_FRONT`).
- Several players per browser: §3.2. Rooms hold 4 pages (the Worker's source takes 8, not deployed yet), a match `NetGame.MOST` players. No spectators, no late joining, no reconnect: a dropped
  player's fighter goes to the CPU for the rest of that match. A player whose tab is hidden for 5 s is dropped.
- Hit effects are not rolled back (§3). The online match uses the host's and guest's own `content/` data,
  which the build check proves equal; the tuning panel is off online.
- Never tried: two different networks, a real gamepad, Firefox or Safari (tested in headless Edge/Chromium only).

## Squire Conquest on the server (net/worker, the Ledger)

`POST /account {do: "climb"}`: one call gives the floors around a player (`page`), draws his foe (`start`) or takes the result (`result`); his
Squire travels with any of them, only when he changed. The order is the ratings sorted, never stored. The fight is the climber's word alone, so
it never touches the MMR, the server picks the foe, and one foe counts once a day, 30 fights a day.

Cost: a visit is 1 request and no written row; a fight is 2 requests and at most 6 rows (Squire sent 1, ticket 1, result 3, learned 1); two rows an
account are read each time the object wakes. A day's stop of its own (`TOWER`): 20,000 requests, 1,000,000 rows read and 15,000 written, of the free
plan's 100,000, 5,000,000 and 100,000; its written rows also count in the Ledger's own 40,000. At the stop only the tower rests.
The day's count is one row (`tower_use`), written ahead of its use (`hold()`), so it outlives the object's sleep and never forgets any: one row a
waking, about one every 100 rows or calls when busy. A climber's 30 are in his own row, which every start writes anyway.
