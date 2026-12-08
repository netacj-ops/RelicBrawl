# Research round 2 — Claude (2026-12-07)

Grok was to cover these areas (`grok_r1.md`) but hit its free usage limit, so Claude did them: PvP build and economy design in shipped games, Godot addons, new AI and production tools, how other games were made, and a cross-check of round 1's open questions. Every claim has a source; "unverified" marks what could not be confirmed. Most sources are fan wikis and press, so exact numbers may have changed in later patches.

## A. PvP build and economy design in shipped games

| Game | Mechanic | What we take | Source |
|---|---|---|---|
| **ROUNDS** (Landfall) | The loser of each round picks an upgrade card; the winner scores | Power flows to whoever is behind, so rounds stay close. Players complain about cards that remove the other player's counterplay, so every item of ours needs a visible counter | [Gfinity review](https://www.gfinityesports.com/article/i-hate-1v1-competitive-games-but-rounds-is-the-unhinged-exception), [fan deep-dive](https://www.shapes.inc/fandom/rounds/deep-dive) |
| **Super Auto Pets** | 10 gold every turn for everyone; roll 1 gold; freeze shop items for free; win at 10 trophies, lose lives | Income is flat; winning earns points, not money. The cleanest proof that a PvP build game doesn't need winners to earn more | [SAP wiki](https://superautopets.wiki.gg/wiki/The_Basics) |
| **Backpack Battles** | Start 12 gold; rerolls cost 1 gold four times, then 2; reserve items across rounds; uniques from round 4 at 2 % | Rising reroll costs stop endless rolling; "reserve" lets you plan. Copy both if we add a rolled shop | [Backpack Battles wiki](https://backpackbattles.wiki.gg/wiki/Game_Mechanics), [guide](https://casualgameguides.com/walkthroughs/backpack-battles/reroll-economy-backpack-space) |
| **Teamfight Tactics** | Base income, interest on saved gold (capped), and streak gold for both winning and losing streaks | Loss-streak gold is catch-up that still feels earned. Interest is too slow a decision for a 60 s Armoury; skip it. A streaking leader is worth more to stop, so our leader bounty grows with the streak | [TFT wiki](https://wiki.leagueoflegends.com/en-us/TFT:Gold), [Mobalytics](https://mobalytics.gg/blog/how-to-manage-your-economy-in-teamfight-tactics-three-strategies/) |
| **Hades** | Duo boons are only offered once you have boons from both gods; Legendary boons need specific earlier boons | "Duo relics" that need two tags you already own: a reward for building around a theme | [Hades wiki (Fextralife)](https://hades.wiki.fextralife.com/Boons), [Twinfinite](https://twinfinite.net/guides/hades-duo-boons-list-how-work/) |
| **Brawlhalla** | Each weapon's light attacks are the same for every character; each character has 3 signature heavy attacks per weapon. Early alpha let any character use any weapon; v0.4.0 gave each character 2 weapons | Validates "the weapon decides the normal attacks": shared normals make a new character easy to pick up. Identity came from signatures, so watch that our warriors don't feel the same (they differ only by body and trait) | [Brawlhalla wiki](https://brawlhalla.wiki.gg/wiki/Weapons) |
| **Bopl Battle** | A party fighter whose depth is choosing ability combinations; no single-player mode and no bots | A small team shipped a multiplayer-only fighter built on ability combos. Our ability slots are the same idea | [Steam](https://store.steampowered.com/app/1686940) |
| **MultiVersus** | Free-to-play, live-service platform fighter: shut for a 2024 relaunch, then closed for good on 30 May 2025 and delisted | A premium, friends-first game with no servers to keep running avoids this failure. Keep offline and LAN play working forever | [VGC](https://www.videogameschronicle.com/news/multiversus-officially-closes-down-and-is-delisted-today/) |
| **Gladihoppers** (Dreamon Studios) | A 2D physics gladiator game with swords, axes, maces, shields, helmets, armour, gloves, pants and shoes; armour is bought in a shop after unlocking | Confirms the "visible gear on a physics-y fighter" reference. Unverified: whether its armour breaks off in a fight (our new plating rule doesn't depend on it) | [itch.io](https://dreamonstudios.itch.io/gladihoppers/devlog), [Kotaku](https://kotaku.com/games/gladihoppers) |

Not covered this round: Brotato and Rogue Legacy (single-player; Rogue Legacy's permanent upgrades are exactly what PLAN §7.6 avoids on purpose).

**Verdict on our economy (PLAN §6, §7.3).** Every PvP build game above keeps the trailing player in the game; our old Gold table paid the winner about 2.3x the last place, and Favour knocked weak players out. The box tiers also had a dominated option (the Chest) and pity that rewarded Crate spam. Details and the computed numbers are in `plan_review.md` §3.

**Recommendations (written into PLAN.md):**
- §7.3: narrower Gold spread (120/105/95/85); a leader bounty that grows with the streak.
- §7.1, §7.5, §8.4: no Favour or Ghosts in the Warband Run; Crown Bout winners carry a Laurel (+1 Life) into the Grand Final.
- §6.3, §6.4: new tier prices and odds; pity counted in Gold spent.
- §5.5: Duo relics; every item needs a visible counter.

## B. Godot 4 addons and tools

| Tool | What it does | Licence | Godot 4.6/4.7? | Milestone |
|---|---|---|---|---|
| **GUT** 9.7.1 | Unit tests, headless | MIT | Yes, installed | Now |
| **GodotSteam** | Steamworks: lobbies, invites, P2P, relays. The asset listing now points to Codeberg; versions up to 4.24 (Steamworks SDK 1.65) were listed. A user reports using it on 4.7 | MIT | Yes (user report); pin the exact version at M5 | M5 |
| **netfox.noray** | NAT punch-through and relay for ENet, with a self-hostable orchestration server; some routers need the relay | MIT | Listed for Godot 4 | Only if we ship outside Steam |
| **LimboAI** 1.8.x | Behaviour trees and hierarchical state machines; a GDExtension, so no custom engine build | MIT | 1.8.x targets 4.6+ | Optional for M8 bots; bot v0 stays plain GDScript |
| **Aseprite Wizard** 9.x | Imports Aseprite files into AnimationPlayer and SpriteFrames; only needed during development | MIT | Listed for 4.4+ (check on 4.7) | M9, if we buy Aseprite |
| **Pixelorama** | Free pixel-art editor built in Godot, with layers, animation timeline and pixel-art rotation algorithms (cleanEdge, OmniScale, rotxel) | MIT | Standalone app | M4 rig test, M9 art |
| **G.U.I.D.E** | Unified input for keyboard, pad and touch, with runtime rebinding and conflict handling; you build the rebinding screen yourself; its README warns it hasn't seen much use | MIT | Listed for 4.2+ | M10 controller remapping (or keep our own small reader) |
| **Sentry Godot SDK** 2.x | Crash and error reporting, logs, user feedback; a GDExtension | MIT (unverified) | 2.1.1 fixes a Godot 4.6 issue | M10 playtests |
| **Talo** | Open-source, self-hostable backend: analytics events, stats, leaderboards, player feedback | MIT | Listed for 4.6 | M10 playtest analytics |

Not checked this round: Beehave, Phantom Camera, Dialogue Manager, debug consoles, save systems. Our own small versions are fine for v1.

**Recommendations:** §12.6: add GodotSteam (Codeberg), netfox.noray (fallback), Pixelorama, Aseprite Wizard, LimboAI, G.U.I.D.E, Sentry, Talo with their milestones. Install nothing until its milestone.

## C. AI and production tools (2025–2026)

| Tool | Use for us | Rights | Source |
|---|---|---|---|
| **PixelLab** | Pixel-art characters and skeleton-keyframe animation; has an MCP server (`pixellab-mcp`) and an Aseprite plugin. A candidate for paper-doll part sheets and animation reference | Vendor says commercial use on all paid tiers; read the full terms before shipping | [npm](https://npmjs.com/package/pixellab-mcp), [PixelLab llms.txt](https://www.pixellab.ai/llms.txt) |
| **Agent Sprite Forge** (installed) | Effects, props, backgrounds, icons, master stills | MIT tool; rights depend on the image provider | PLAN §12.6 |
| **Higgsfield** (added) | Key art, trailer, intros | Per Higgsfield plan | PLAN §12.6 |
| **ElevenLabs** sound effects | First-pass hit, whoosh and crowd sounds | Paid plans include a commercial licence; check the sound-effects terms (Exhibit 4) cover shipping in a game | [ElevenLabs help](https://elevenlabs.io/docs/help-center/legal/can-i-publish-the-content-i-generate-on-the-platform/llms.txt), [SFX terms](https://elevenlabs.io/sound-effects-terms) |
| **Suno** (music) | Not for the shipped soundtrack yet: Warner settled in Nov 2025 with licensed models due in 2026, but Universal and Sony were still in dispute in early 2026 | Unsettled; use a composer or a licensed library | [Billboard](https://billboard.com/pro/suno-warner-music-sign-ai-licensing-deal-settle-lawsuit/) |
| **Steam's AI disclosure** | Steam asks developers to disclose AI-generated content players see or hear (revised Jan 2026: coding and other efficiency tools are exempt) | Keep a log of every AI-made asset | [PC Gamer](https://www.pcgamer.com/software/ai/steam-updates-ai-disclosure-form-to-specify-that-its-focused-on-ai-generated-content-that-is-consumed-by-players-not-efficiency-tools-used-behind-the-scenes/), [VGC](https://www.videogameschronicle.com/news/valve-has-significantly-rewritten-steams-rules-for-how-developers-much-disclose-ai-use) |
| **US Copyright Office, AI report part 2** (Jan 2025) | Prompt-only AI output isn't copyrightable; human selection, arrangement and modification are | Do a real human pass on every AI asset we keep | [copyright.gov](https://copyright.gov/newsnet/2025/1060.html) |
| **Steam Remote Play Together** | Online play for any local-multiplayer Steam game; only the host owns it; friends can join by link without a Steam account | Free | [Steam Support](https://help.steampowered.com/faqs/view/0689-74B8-92AC-10F2), [PC Gamer](https://pcgamer.com/steam-remote-play-together-now-works-with-people-who-dont-have-steam) |
| **Godot console porting** | W4 Games donated its console porting tech to the Godot Foundation (Dec 2026), to be free for authorised developers; console makers still have to approve you | Free for approved developers (reported) | [Godot Foundation](https://godotengine.org/article/godot-foundation-receives-donation-of-console-porting-technology-from-w4-games), [GamingOnLinux](https://www.gamingonlinux.com/2026/12/w4-games-donated-console-porting-tech-to-the-godot-engine-foundation-so-its-now-free/) |
| **Steam Direct fee** | $100 per game, paid back after $1,000 adjusted gross revenue | — | [Steamworks docs](https://partner.steamgames.com/doc/gettingstarted/appfee) |

Not checked this round: playtest-bot services and trailer tools beyond what we have (Higgsfield, `hyperframes`, `media-use`). Our own bot-vs-bot sims (PLAN §15) cover balance testing.

**Recommendations:** §1: log AI assets in `docs/ai_assets.md` (tool, date, what a human changed) for Steam's disclosure and for copyright. §12.6: PixelLab as a candidate next to Sprite Forge for part sheets (compare in M4); ElevenLabs for first-pass sound; no AI music in the shipped game. §14: use Remote Play Together for remote playtests from M4.

## D. How other games were made: what makes our build easier

| Lesson | Source | Action |
|---|---|---|
| Rivals of Aether's Workshop describes each attack as **windows** (each with a length in frames, animation frames and movement) and **hitboxes** tied to a window, with a creation frame inside it | [Rivals: attack data](https://rivalsofaether.com/attack-grid-indexes/), [hitbox data](https://rivalsofaether.com/hitbox-grid-indexes/) | Copy the shape for our move JSON (PLAN §12.4); the move editor writes it |
| Sakurai's "Creating Games" videos cover hitstop in depth, including 8 hitstop techniques used in Smash Ultimate (shake the struck fighter, hold the hitbox still, scale the shake to camera distance) | [GoNintendo](https://www.gonintendo.com/contents/13581-sakurai-s-latest-game-dev-video-features-8-hit-stop-techniques), [Source Gaming](https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/) | Watch before M4; add the techniques to the §3.7 feel checklist |
| Rivals 1 tried rollback for 2+ years and gave up; Rivals 2 built it in (round 1) | `claude_r1.md` §1 | Already done in M0 |
| Brawlhalla's shared weapon normals keep learning cheap (above) | Section A | Keep our weapon-class model |

## E. Cross-check of round 1's open questions

1. **Our own rollback layer vs netfox or Snopek's addon?** Still our own. netfox syncs node properties and runs its own tick loop; our sim is plain objects that already save and load state. Snopek's Godot 4 port was last listed in 2024 for 4.2. One part of netfox is still useful: **netfox.noray** for NAT punch-through if we ever ship outside Steam.
2. **Spine vs Godot cut-out for 40 px pixel art; any shipped Godot game?** None found either way. Stay with Godot cut-out. New option: Pixelorama's pixel-art rotation algorithms could **pre-render each part at fixed angles** (for example 32 steps) for crisp pixels instead of rotating at runtime. Test both in M4.
3. **Default input delay for 4 peers?** Automatic: GGXX's table (0 frames up to 100 ms, 1 up to 180 ms, 2 above) plus 1 frame for 3 or 4 peers, so 1 to 3 frames. 2XKO's fixed 3 frames for its 4-player game supports the extra frame. Players can override.
4. **Anything wrong or outdated in round 1?** GodotSteam's listing now points to Codeberg, and its "4.8 breaking change" is old news (pin the version at M5). Round 1 framed the non-Steam choice as WebRTC with our own TURN servers; ENet + noray is simpler. Consoles became more reachable (W4's donation).
