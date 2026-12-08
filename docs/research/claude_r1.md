# Research round 1 — Claude (2026-12-07)

Scope: netcode and transport, how other platform fighters were built, rig and animation tools.
Grok's round 1 covers the PvP build economy, Godot addons and new AI tools (`grok_r1.md`).
Every claim has a source; "unverified" marks what still needs checking.

## 1. Netcode: what other teams learned

| Finding | Source | What it means for us |
|---|---|---|
| The original Rivals of Aether spent over two years on rollback, then gave up and kept lock-step | [rivalsofaether.com](https://rivalsofaether.com/?p=6170) | Rollback must be designed in from the first line, not added later. We did this in M0 (integer sim, save/load state, checksum, rollback test). Keep it that way: every new system must pass the rollback test |
| Rivals of Aether II uses Snapnet (server-based rollback) on dedicated servers hosted by Edgegap | [Edgegap](https://edgegap.com/blog/rivals-of-aether-2-how-is-its-online-experience-is-so-good-netcode-rollback-dedicated-server-orchestration), [Final Weapon](https://finalweapon.net/2023/08/04/rivals-2-uses-snapnet-rollback-netcode-reveals-maypul/) | Dedicated servers cost money every month. For 2 to 4 friends, peer-to-peer rollback is enough. Revisit only if we add ranked play with strangers |
| Slap City had no rollback; the same studio's Nickelodeon All-Star Brawl (Unity) added it | [Shacknews](https://shacknews.com/article/125575/nickelodeon-all-star-brawl-is-from-slap-city-devs-and-may-have-rollback-netcode), [Wikipedia](https://en.wikipedia.org/wiki/Nickelodeon_All-Star_Brawl) | Players and reviewers now expect rollback in platform fighters |
| 2XKO (a 4-player, 2v2 fighter) adds a fixed 3 frames of input delay to keep rollbacks short, and says 4 players is "an even bigger headache" to keep in sync | [Riot: How 2XKO handles online play](https://2xko.riotgames.com/en-us/news/dev/how-2xko-handles-online-play/) | Our default of 2 frames may be low for 4 peers. Make the default depend on the worst ping in the lobby (next row) |
| GGXX +R's GGPO update recommends input delay by ping: 0–100 ms 0 frames, 101–180 ms 1 frame, over 180 ms 2 frames | [Gematsu](https://gematsu.com/2020/12/guilty-gear-xx-accent-core-plus-r-for-pc-ggpo-rollback-netcode-update-now-available) | Start from this table, add 1 frame for 3 to 4 players, tune in M3 playtests |
| GGPO is open source (MIT); GGRS is a Rust re-implementation with clear docs, including a "SyncTest" session that rolls back every frame locally to catch non-determinism | [GGPO](https://en.wikipedia.org/wiki/GGPO), [GGRS docs](https://docs.rs/crate/ggrs/latest/source/docs/setup.md) | Copy the *design* (API shape, SyncTest mode), not the code: our sim is GDScript. Add a SyncTest mode to M2 so every system is checked for determinism on every frame |

## 2. Godot rollback addons (and why we probably don't need one)

| Option | Status | Fit |
|---|---|---|
| **netfox** (MIT) | Active, Godot 4.x; rollback, prediction, interpolation; built around syncing node properties | General-purpose. Our sim is plain objects, not nodes, so most of netfox would sit unused. [README](https://raw.githubusercontent.com/foxssake/netfox/main/README.md), [rollback caveats](https://foxssake.github.io/netfox/latest/netfox/tutorials/rollback-caveats/) |
| **godot-rollback-netcode** (Snopek) | Godot 4 port in the Asset Library, last listing 2024-05, for Godot 4.2 | Closest in spirit (GGPO-style, has SyncTest), but older than our Godot 4.7; may need porting. [Asset](https://www.godotengine.org/asset-library/asset/2450) |
| **Our own session layer** | — | About 300 to 500 lines on top of `Sim.save_state/load_state`: input queue per peer, predict "same as last frame", roll back on mismatch, checksums every 30 frames. **Recommended**: it fits our sim exactly, no addon lock-in, and both addons above can be read as references |

## 3. Transport (decision needed by M5)

| Option | Finding | Source |
|---|---|---|
| **GodotSteam** | The most established Steamworks module for Godot 4: lobbies, P2P, Steam relays (no port forwarding). Breaking change in 4.8 (identities replaced by Steam IDs); Steamworks SDK 1.59+ needs GodotSteam 4.6+ | [GitHub](https://github.com/GodotSteam/GodotSteam) |
| SteamMultiplayerPeer | Lower-level transport; its author paused development and recommends GodotSteam | [GitHub](https://github.com/expressobits/steam-multiplayer-peer) |
| WebRTC + our own lobby service | Possible (Godot has WebRTC; a Cloudflare Worker could do lobbies and signalling) but we would have to run TURN servers ourselves | (design option, no source) |

**Recommendation:** Steam via GodotSteam for release (invites, relays and friends lists come free). Keep ENet for LAN and development. Pin GodotSteam's version because of the 4.8 break. Owner decision in PLAN §19 still stands.

## 4. Engines and projects to learn from (not to build on)

| Project | What to take from it | Source |
|---|---|---|
| **Castagne** (Godot fighting-game toolkit, has an editor, "rollback ready") | Its editor and state-machine layout. Licence asks for credit and release of modified source, and one developer says online play needs a lot of extra work, so not a base for us | [GitHub](https://github.com/panthavma/castagne), [devlog](https://infraredaces.github.io/devlog/game-development/2024-05-01) |
| **Godot-Smash-Engine** (GDScript, Godot 3) | Movement tech already solved: dash, crouch, double jump, directional air dodge, ledges, platforms, wavedash, ledge dash. Read it during M1 | [GitHub mirror](https://github-users.yhajoa.workers.dev/ValorZard/Godot-Smash-Engine) |
| **Godot Rollback Fighter Demo** | A node-based state machine working with a rollback addon | [mirror](https://syair.angkatogeljitu.workers.dev/host-https-github.com/blast-harbour/Godot-Rollback-Fighter-Demo) |
| Delta rollback article | Saving only what changed to make rollback cheaper | [Medium](https://medium.com/@david.dehaene/delta-rollback-new-optimizations-for-rollback-netcode-7d283d56e54b) — our state is tiny (13 µs/step), so not needed now |

## 5. Rig and animation: how to make swappable armour

| Option | Finding | Fit |
|---|---|---|
| **Godot's own cut-out tools** (Bone2D/Skeleton2D or plain node hierarchy + AnimationPlayer) | Free, built in. Swapping armour = swapping the texture on each body-part node | **Recommended for v1.** Matches our 12-part rig; no licence; everything stays text files agents can edit |
| **Spine + spine-godot** | Official "mix-and-match" example combines skins at runtime, which is exactly modular equipment. Gotchas: combine skins into one (setting a skin by name replaces it), call `set_slots_to_setup_pose()` after; runtime can't create new attachments, all gear must be authored in Spine | [spine-godot docs](https://eu.esotericsoftware.com/spine-godot), [forum](https://de.esotericsoftware.com/forum/d/18329-godot-and-skin-swapping). Paid editor; better tooling for animators. Unverified: price tier needed and whether spine-godot runs as a GDExtension on Godot 4.7 or needs a custom engine build. Revisit at M9 if hand-keying cut-outs in Godot is too slow |
| Pixel-art warning (design reasoning, not sourced) | Rotating 40 px pixel-art parts makes jagged "mixels". Rendering into the 480 x 270 viewport with nearest filtering (already set in M0) keeps them on the grid; Gladihoppers shows the look can work | Test with real parts in M4 before drawing all armour |

## 6. Tooling we should build ourselves (lesson from every fighter above)

- **Move editor (M2):** a Godot `@tool` scene that plays a move frame by frame on the rig and lets you drag hitboxes, then writes the move JSON (PLAN §12.4). Fighting games live or die on how fast you can tune frame data; hand-editing JSON is too slow.
- **SyncTest mode (M2):** run the sim with forced rollback every frame and compare checksums (from GGRS).
- **Network-condition simulator (M3):** already planned.
- **Replay viewer:** seed + inputs file, scrub frames. Nearly free from the M0 design.

## Open questions for round 2 (for Grok to check or challenge)

1. Is building our own rollback session really smaller and safer than adopting netfox or Snopek's addon on Godot 4.7?
2. Spine vs Godot cut-out for pixel art at 40 px: any shipped Godot pixel-art game using either for modular gear?
3. Default input delay for 4 peers: 2 or 3 frames?
4. Anything in these findings that is wrong or out of date?
