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
- **Rollback:** the session keeps the saved state at the start of each of the last 9 frames and every input.
  When a real input arrives that differs from what was predicted for frame `f`, the next tick loads the state
  of the earliest such `f` and re-steps to the present with the corrected inputs. An input that matches the
  prediction costs nothing.
- **Limit:** 8 frames (PLAN §8.3). If the oldest unconfirmed frame is 8 behind, the tick does not advance (the
  game waits, it never teleports).
- **Time sync:** each packet carries the sender's frame. A peer that is more than 1 frame ahead of where the
  other should be (its frame plus half the round trip) skips one tick in every 8 until they agree, so neither
  peer lives permanently in the other's past.
- **Confirmed frame:** the newest frame for which every player's real input is known. State up to there is
  final and identical on all peers.
- **Sync check:** every 30 frames, once that frame is confirmed, each peer sends `(frame, Sim.checksum())`. A
  mismatch stops the match with "DESYNC at frame N" and both checksums on screen and in the browser console;
  each peer keeps its input log (seed + inputs is a full replay) and prints it for a bug report.
- **Events under rollback:** hit effects and sounds play from a frame's first (predicted) simulation and are not
  replayed on a re-step. A mispredicted hit can flash an effect that did not happen; the sim itself is right.
  `shortcut:` fine at 8 frames; upgrade to confirmed-only effects for KOs if phantom KOs show in play.
- **Settings are locked online:** the tuning panel (F4), F5 reload, F7, pause and frame step are off, so both
  peers step the same `Tuning` and `Moves`.

## 4. Packets (unreliable channel)

One kind of packet, sent every tick, little-endian:

| Field | Size | Meaning |
|---|---|---|
| kind | u8 | 1 = inputs |
| frame | u32 | the sender's current frame (for time sync) |
| ack | u32 | the newest of the receiver's frames whose input the sender has |
| first | u32 | the frame of the first input below |
| count | u8 | inputs that follow: every one not yet acked, 32 at most |
| inputs | count × u32 | the sender's inputs for `first`, `first + 1`, ... |
| sum_frame, sum | u32, u32 | the latest sync-check frame and its checksum (0, 0 = none yet) |
| ping_id, pong_id | u8, u8 | for the ping: the receiver echoes `ping_id` back as `pong_id` |

Redundancy is the resend: every packet carries all inputs the other side has not acked, so a lost packet is
covered by the next one 16 ms later, with no retransmit timer. About 40 bytes a packet, 60 a second.

Control messages (ready, start with seed / lives / delay, rematch, bye) go on a second, reliable channel.

## 5. Transport (`net/transport.gd`)

```gdscript
func send(peer: int, data: PackedByteArray, reliable := false) -> void
func poll() -> Array            # [[peer, data, reliable], ...] received since the last poll
func peers() -> PackedInt32Array   # connected peer ids (seat numbers)
```

- **WebRTC** (`webrtc_transport.gd`): one `WebRTCPeerConnection` per remote peer, two negotiated data channels:
  id 1 unordered with `maxRetransmits: 0` (inputs), id 2 reliable (control). The web export has WebRTC built
  in (the browser's). **Desktop** would need the `webrtc-native` GDExtension added to the project
  (godotengine/webrtc-native release, one folder); the same script then works unchanged. Not installed: the
  target is browser to browser.
- **Later:** ENet (LAN) and Steam each implement the same three functions.
- **ICE:** STUN `stun.cloudflare.com:3478` (Cloudflare's, free and unlimited, no key). That connects most home
  networks. Strict or symmetric NATs (some mobile and campus networks) need a TURN relay: see §7.

## 6. Rooms and signalling (`net/worker/`)

- A separate Worker, `relic-brawl-rooms`, deployed with the `cf` CLI. One SQLite-backed Durable Object per room
  (available on the Workers Free plan), WebSockets with the Hibernation API so an idle room costs nothing.
- **Host** opens `wss://…/room/new`: the Worker makes a 5-letter code (no I, O, 0, 1) and routes to the DO
  named by it. **Join** opens `wss://…/room/CODE`.
- First message from each client: `{"hello": build_id}`. The DO refuses a build that differs from the host's
  ("different version: refresh the page") and a full room (2 seats in stage 2, 4 in stage 3).
- The DO then only relays: `{"to": seat, "sdp"|"ice": …}` between seats, and tells everyone who joined or left.
  No game data goes through Cloudflare; once the data channels are open the WebSocket can close.
- **Same build** (`net/build_id.gd`): SHA-256 over `content/tuning.json`, the move files and a `build_id.txt`
  the export step writes (the git commit), plus the net protocol version. PLAN §8.2's rule.
- Free plan room: 100,000 DO requests a day; a room uses about 30. Codes die when the room empties.

## 7. TURN: needs the owner's OK (not used yet)

Cloudflare has its own TURN (Realtime TURN, `turn.cloudflare.com`). Its docs say: a free tier of 1,000 GB,
then $0.05 per GB relayed; a TURN key is made in the dashboard (Realtime > TURN Server) or by API, and the
Worker would hand out short-lived credentials. A match is about 5 KB/s each way, so 1,000 GB is far more than
friends could use. But it is a metered product that can bill, and the docs do not say whether turning it on
needs a payment method. **So it is off until the owner says yes.** Without it, a pair of friends who are both
behind strict NATs will see "could not connect"; everyone else is fine. Adding it later is about 20 lines in
the Worker and none in the game (the Worker already sends the ICE server list to the clients).

## 8. Tests

- `tests/net/test_rollback.gd`, headless and deterministic: two sessions over the loopback transport with
  latency, jitter, loss and reordering from a seeded Rng, both driven by scripted and bot inputs through a real
  fight. Asserted: every confirmed frame's checksum is equal on both peers; the final states are equal; both
  equal a plain `Sim` stepped straight with the same inputs; rollbacks really happened; a forced wrong input
  on one side is reported as a desync at the right check frame.
- Packet round trip, the delay table, the 8-frame stall.
- Two browser tabs on the preview Worker (stage 2), with Chrome's network throttling.
- **Needs a human:** a real gamepad (desktop and browser); two different home networks; a strict NAT.

## 9. Stages

1. Controllers and this note. **Done.**
2. 1v1 between two browsers, on a preview Worker (`relic-brawl-online`), not the main link. Stop; owner tries it.
3. 3 to 4 players: full mesh (each pair has its own connection), `+1` delay frame, the room takes 4 seats, a
   bot takes over a dropped player (PLAN §8.2). The session is written per player from the start, so this is
   lobby and mesh work, not a rewrite.
