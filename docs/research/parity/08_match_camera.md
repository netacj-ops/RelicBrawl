# Match rules, match flow and the camera: Smash Ultimate, checked against our docs

Topic: the default ruleset, time-out, Sudden Death, KO credit and self-destructs, respawn, pause, the match start, the final KO, the dynamic camera, screen shake, the zooms on strong hits, how damage is shown, star and screen KOs.

**How to read this file**
- Confidence: **SURE** = a source states it for Ultimate. **LIKELY** = stated for Smash 4, or a mod treats it as vanilla, or a vanilla param dump gives the number (the meaning then comes from the param's name). **UNSURE** = inferred.
- "Dumps" = two separate dumps of Ultimate's vanilla common params. They agree on every value used here: fudgepop01/amiibo_research (`research/paramDecoding/common/param/`: `common.xml`, `battle_object.xml`, `etc.xml`, `effect.xml`) and PropaSmike/clone_pack_workbench (`clone_pack_gui/data/params/fighter_common.tsv`, game version 13.0.4). The names come from ultimate-research/param-labels. A hex name such as `0x27768e17f0` is a param nobody has named yet.
- SmashWiki pages are written as their path: `/Rules` = https://www.ssbwiki.com/Rules.
- HDR and WuBor are two large Ultimate mods. Their source and changelogs describe what vanilla does before they change it.
- Melee facts come from https://github.com/doldecomp/melee (read only; paths are relative to it). They are certain for Melee but say nothing about Ultimate on their own. No Melee name or identifier belongs in our project.
- Units: 1 Ultimate unit = 2.092 px at our scale (reference §1). 60 frames = 1 s. KB = knockback. Hitstun = KB × 0.4.
- "The reference" = `docs/research/smash_ultimate.md`.

---

## Part 1. Rules and numbers

| # | Rule | Ultimate | Source | Confidence |
|---|---|---|---|---|
| | **Default ruleset** | | | |
| 1 | Match styles and their defaults | Time: 2:30. Stock: 3 stocks, no time limit. Stamina: 150 HP, 1 stock, no time limit. Stocks can be 1 to 99. Time can be 1 to 99 minutes, 1:30, 2:30 or none | `/Rules` | SURE. One tournament rules page says the game's own default is 3 stocks with 8:00. SmashWiki says no limit |
| 2 | The style a fresh game starts on | Time | `/Time` (says Time is the Versus default without naming a game) | LIKELY |
| 3 | Other defaults | Launch rate 1.0. Stage hazards on. Team attack off. Score display off. Show damage on. Pausing is a rule that can be switched off; its default isn't given | `/Rules`, `/Pause` | SURE |
| | **Time-out** | | | |
| 4 | A stock match when time runs out | The most stocks left wins. Equal stocks go to Sudden Death. The game has no % tie-break; that is a tournament convention | `/Stock` | SURE |
| 5 | Time-match scoring | +1 per KO, −1 per fall and per self-destruct. Players tied on points go to Sudden Death | `/Time`, `/Self-destruct` | SURE |
| 6 | The last 5 seconds | A countdown, then "TIME!". No Finish Zoom, no Special Zoom, no star or screen KO in that window | `/Match_timer`, `/Special_Zoom` | SURE |
| 7 | The timer's display | Minutes, seconds and hundredths. The hundredths move in 1/60 s steps | `/Match_timer` | SURE |
| | **Sudden Death** | | | |
| 8 | Who plays and how | Only the tied players. Each has 1 stock at 300 % (in Stamina, 1 HP). No time limit, no items | `/Sudden_Death` | SURE |
| 9 | What closes in | The camera starts still, then slowly zooms in on the stage centre. The blast zones shrink with it until the view is very tight. Flames frame the screen. Once the zoom is complete, Bob-ombs start to fall 14 s later. The page gives no time for the zoom's start or speed | `/Sudden_Death` | SURE (rule); timing not found |
| 10 | Everyone KO'd on the same frame during Sudden Death | Whoever dealt the most damage wins (random if equal). With 3 or more players, an already-eliminated player can come out as the winner | `/Sudden_Death` (loosely worded) | LIKELY |
| 11 | The last fighters lose their last stock on the same frame (untimed stock) | Sudden Death between them. Not a draw | `/Sudden_Death` | SURE |
| | **KO credit and self-destructs** | | | |
| 12 | Who gets the KO | Every hit makes the attacker the victim's KO owner. In Ultimate every grab does too. The owner is cleared only 3 minutes after the victim lands. So the last fighter to hit you gets the KO, unless you then go 3 minutes without being hit | `/KO` (Ultimate keeps Brawl's and Smash 4's system and adds grabs) | SURE |
| 13 | Self-destruct | A fall with no KO owner. Stage hazards don't set an owner, so a hazard KO counts as a self-destruct. In Time it costs 1 point. With 2 players a self-destruct also counts as the opponent's KO in the stats; in a 1-on-1 Time match the opponent also gets the point | `/Self-destruct`, `/KO` | SURE |
| | **Respawn** | | | |
| 14 | From the KO to the platform appearing | 60 frames (`dead_rebirth_wait_frame`) | Dumps | LIKELY |
| 15 | The platform's descent | 60 frames (`rebirth_move_frame`; 35 for one fighter). Whether you can act while it comes down: not found. The respawn status has a separate move phase, so probably not | Dumps; WuBor's copy of the vanilla respawn status | LIKELY (time); UNSURE (no action) |
| 16 | Longest stay on the platform | 240 frames after it arrives (`rebirth_wait_frame`). Descent plus stay = 300 frames, the 5 s SmashWiki gives | Dumps, `/Revival_platform` | LIKELY |
| 17 | On the platform | No hurtbox, so intangible. Any movement or attack makes the platform vanish and the fighter drops. Others can't stand on it. Fighters KO'd together get their platforms side by side | `/Revival_platform`; WuBor's copy of the vanilla status (it turns hit detection off) | SURE |
| 18 | After leaving: the shrink rule | Invincible, not intangible, for 60 to 120 frames: the longer the stay, the shorter it is. The params are 60 (`rebirth_invincible_frame`) and an extra 60 (`rebirth_invincible_add_frame`). An unnamed 120 (`0x27768e17f0`) sits between them. The exact curve was not found | `/Invincibility` (gives the range for Ultimate; Smash 4 had 120); dumps | SURE (range); curve not found |
| 19 | Invincible versus intangible | Invincible: the hit connects and the attacker gets hitlag, but the target takes no damage, knockback or hitstun. Intangible: the hitbox passes through | `/Invincibility` | SURE |
| | **Blast lines** | | | |
| 20 | Top blast line | Only KOs a fighter launched upward fast enough, or one a platform carries up. Anyone else can go above it and come back. The number: `dead_up_damage_speed` 2.4 units a frame ≈ 5.0 px a frame. Which speed is compared isn't stated; Melee compares the launch speed (N6). An unnamed 4.7 sits next to it | `/Blast_line` (rule); dumps (number) | SURE (rule); LIKELY (number) |
| 21 | Side and bottom lines | KO anyone who crosses them | `/Blast_line` | SURE |
| | **Off screen** | | | |
| 22 | Magnifying glass | A bubble at the screen edge shows the fighter, with an arrow. It shrinks as he nears the blast line, and its edge flashes yellow when he is close | `/Magnifying_glass` | SURE |
| 23 | Magnifier damage | 1 % every 60 frames while in the bubble (×1.2 in 1-on-1). It stops once the fighter is at 150 % | `/Magnifying-Glass_Damage`; dumps (`loupe_damage` 1, `loupe_damage_interval` 60, `loupe_damage_limit` 150) | SURE |
| 24 | Radar | When the camera stops following a fighter, a radar appears in the top corner on his side. A grey box marks the blast zones, a white rectangle the camera's range, and a diamond in his colour marks each fighter. Large (default), small or off | `/Radar` | SURE |
| | **Camera** | | | |
| 25 | Framing | The camera keeps every fighter in view, zooming in and out. Each stage sets the camera's range (inside the blast zones), its nearest and farthest distance, field of view, tilt, and how fast it follows. No numbers are published for the framing rule itself (N5) | `/Camera`; stage param names in HDR's `camera.rs` | SURE (behaviour); numbers not found |
| 26 | Pause camera | While paused the player can zoom, pan, rotate and tilt within per-stage limits, and add filters. Pausing while off screen zooms out to show the stage | `/Pause` | SURE |
| | **Screen shake and flash** | | | |
| 27 | Shake on launches | Medium from 50 frames of hitstun, large from 70 (`damage_fly_quake_m`, `damage_fly_quake_l`), on launches that tumble. 50 and 70 frames = 125 and 175 KB | Both dumps; HDR's changelog (raises them to 125 and 155 and calls them frames) | LIKELY (values); UNSURE (units, N3) |
| 28 | Screen flash | A hit of 160 KB or more flashes the screen (`damage_flash_screen_reaction` 160) | Dumps | LIKELY (value); UNSURE (meaning) |
| 29 | Shake sizes | Named levels exist: small, medium, large, extra large, a KO level and others. Their size and length were not found | HDR's `camera.rs` | not found |
| | **Zooms on strong hits** | | | |
| 30 | Finish Zoom (the game-winning hit) | When the game predicts a hit will win the game, the camera zooms on the impact and time slows. The background turns red and a fixed sound plays. The prediction uses only KB and angle; it ignores DI and walls. Throws carry a hidden multiplier for it. Never in the last 5 s of a timed match. Off in Training mode | `/Finish_Zoom`, `/Match_timer`; WuBor's changelog (Training) | SURE |
| 31 | Finish Zoom numbers | `finish_camera_frame` 50, `finish_camera_frame_min` 18, `finish_camera_slow_mul` 8 (1/8 speed), `finish_camera_zoom_frame` 8, `finish_camera_end_slow_frame` 8, `finish_camera_end_slow_mul` 4, `finish_camera_attacker_slow_mul` 3, `finish_camera_interval_frame` 100. HDR's rebuild runs 1/8 speed for 25 frames | Dumps; HDR's source | LIKELY (values); UNSURE (meanings, N4) |
| 32 | Special Zoom (the 1-on-1 zoom) | Only certain moves, items and hazards trigger it, each with its own conditions. It doesn't depend on a KO or a minimum KB; it triggers even when armour cancels the knockback. A blue flash and sparks point at the impact, time slows a lot, and the camera zooms in. With more than 2 players it barely shows, though a few moves always zoom. Never on an invincible target, in the last 5 s, or during a Final Smash. Params: zoom ×1.3, an extra-large shake for 61 frames | `/Special_Zoom`; dumps (`critical_hit_camera_*`) | SURE (rule); LIKELY (numbers) |
| 33 | A zoom on any strong hit | None. Ultimate has only the two zooms above | `/Special_Zoom`, `/Finish_Zoom` | LIKELY |
| | **Match start, final KO, pause** | | | |
| 34 | Start | A 3-second countdown, "3, 2, 1, GO!", in flaming numbers. Entrances play during it, one at a time in port order, while the camera pans and zooms. The match officially starts at "GO!", and fighters act from then | `/Match_timer`, `/On-screen_appearance`, `/Announcer` | SURE (countdown); LIKELY (act at "GO!") |
| 35 | Final KO | Stock: Finish Zoom if the KO was predicted, then "GAME!". Stamina: about 1 s of slow motion on the last-stock KO (params `hp_battle_knockout_slow_mag` 2, `hp_battle_knockout_slow_frame` 150). The time from the KO to "GAME!" was not found | `/Finish_Zoom`, `/Slow_motion`; dumps | SURE (rule); LIKELY (params) |
| 36 | Pause | A pause menu with resume, camera, move list and quit. The page also lists frame-by-frame advance. A controller disconnect pauses by itself. Pausing can be switched off as a rule | `/Pause` | SURE |
| | **How damage is shown** | | | |
| 37 | The % | One decimal place; Ultimate is the first game to show it. The cap is 999.0 % | `/Damage`; dumps (`damage_max` 999) | SURE |
| 38 | Its colour and motion | White, slowly turning through red to maroon, darkest around 300 %. It shakes when its fighter is hit. It smokes from 120 %, harder as the % rises | `/Damage_meter` | SURE (colour, shake); LIKELY (smoke: the page names no game) |
| 39 | Stocks and KOs | Stock icons sit beside the meter; above 5 stocks, one icon and ×N. A KO'd fighter's meter bursts and the scorer's meter flares up briefly. In 1-on-1 the stock count pops up on screen when a stock is lost. Show damage off hides the meters | `/Damage_meter`, `/Stock`, `/Rules` | SURE; LIKELY for the scorer's flare (the page says "from Smash 4 on") |
| | **Star and screen KOs (cosmetic)** | | | |
| 40 | When they happen | Off the top only. The game picks at random between a normal blast, a star KO and a screen KO. Not at very high launch speeds. Not in the last 5 s. Some stages turn them off | `/Star_KO` (Smash 4's rule; for Ultimate it says the physics are unchanged), `/Screen_KO`, `/Match_timer` | LIKELY; SURE for the last 5 s |
| 41 | How long they take | A star KO lasts about 2 s, the longest KO (`dead_up_star_move_frame` 140). A screen KO is quicker. The fighter flies at the camera (`dead_up_fall_move_frame` 30), the camera holds 20 frames (`dead_up_fall_hit_camera_stop_frame`), and he falls for 35 frames (`dead_up_fall_fall_frame`), then blows up below the screen | `/Star_KO`, `/Screen_KO`; dumps | SURE (2 s); LIKELY (frames) |
| 42 | Limit | At most 3 screen KOs at once | `/Screen_KO` (Smash 4) | LIKELY |

### Notes

#### N1. Respawn, frame by frame

| Frames after the KO | Ultimate (dumps) | Ours (`core/fighter.gd`) |
|---|---|---|
| 0 | KO. The fighter is gone | Placed on his respawn point in RESPAWN, intangible |
| 30 | | May leave (`RESPAWN_WAIT`) |
| 60 | The platform appears above and starts down | |
| 120 | The platform arrives. The earliest leave (UNSURE whether earlier) | |
| 300 | | Forced off (`RESPAWN_MAX`) |
| 360 | Forced off | |
| After leaving | Invincible for 60 to 120 frames | Intangible for `120 − 60 × min(frames in RESPAWN, 300) / 300`: 114 at the earliest leave, 60 when forced |

So today a KO'd fighter can be back in the fight 90 frames (1.5 s) sooner than Ultimate allows. In Ultimate the survivor always gets at least 2 s to set up. Whether Ultimate's shrink counts the descent or only the stay was not found. Our shrink counts from the KO frame.

**Melee** (`src/melee/ft/ft_0D4D.c`): after the KO the fighter waits in a dead state for a set time. Then the respawn state moves him in a straight line down to the platform point over a set number of frames. His camera box points at that spot (`ftCo_Rebirth_Cam`). A wait state follows. Any input, or the end of the wait, drops him into a fall with a set amount of invincibility. Ultimate keeps the same three phases.

#### N2. Invincible is not intangible

Ultimate protects a fighter after the platform with invincibility. An attack on him connects: the attacker freezes in hitlag, and the target takes nothing. Ours treats it as intangibility, so the hitbox passes through and the attacker loses nothing. Copying Ultimate needs a second kind of protection next to `intangible()`. In our hit code a hit on such a target would give hitlag (and probably use up the hitbox on him, UNSURE), but no damage, launch or hitstun.

#### N3. Screen-shake thresholds: why 50 and 70 are hitstun frames, and why 85 and 95 are wrong

- Both dumps give `damage_fly_quake_m` 50 and `damage_fly_quake_l` 70, among the launch params of `battle_object`. Their neighbours, the balloon-knockback thresholds (`damage_fly_speed_up_reaction_frame_min` 30, `_max` 80), are in hitstun frames.
- HDR's changelog calls them frames when it raises them to 125 and 155.
- Tumble starts at 32 frames of hitstun (80 KB). If 50 and 70 were KB, every tumble would pass both, and the medium level could never show.
- HDR's code turns off its own shake reduction above 170 KB, close to 175 KB (70 frames).
- So: no launch shake below 50 frames of hitstun (125 KB), medium from 50, large from 70 (175 KB). A move's own script can still shake the screen (not checked).
- The reference §5 and PLAN §3.7 say 85 and 95. One line of HDR's changelog says so, but it contradicts its other line and both dumps, and neither dump contains 85 or 95.

#### N4. Finish Zoom: a probable reading of the numbers (UNSURE)

The camera zooms in over 8 frames, then the game runs at 1/8 speed for about 50 frames (at least 18). It ramps back through 8 frames at 1/4 speed. The attacker gets a slow-down factor of 3. A new Finish Zoom must wait 100 frames, and the music dips for 30 frames. HDR's rebuild of it uses 1/8 speed for 25 frames, a red background effect and a fixed sound. It runs only on the last stock, with no teammate left alive, and never in Training. PLAN §3.7's "0.3 s of slow motion" is shorter and has no prediction: Ultimate slows only a hit it judges game-winning, at the moment of the hit, not at the KO.

#### N5. The camera

**Ultimate.** Per-stage params (names from HDR's `camera.rs`): `normal_camera_min_distance`, `normal_camera_max_distance`, `normal_camera_fov`, `normal_camera_vertical_angle`, `swing_rate_x/y`, `target_interpolation_rate`, `camera_offset_y_min/max`, and limits for the pause camera. Sudden Death has its own: `normal_camera_min_distance_in_suddendeath`, `suddendeath_second`, `start_point_suddendeath` (values not found). HDR sets `target_interpolation_rate` to 0.775 and runs the camera update twice a frame "to double its speed". So vanilla follows more slowly than that; how much more slowly isn't known. One mod repo's copy of the training stage's file gives fov 30, farthest distance 1000, tilt −35°, nearest distance 45, side swing 0.2, and pause limits (top 60, bottom −30, sides ±80, distance 20 to 200). It may or may not be vanilla (UNSURE). WuBor lowered the top of one stage's camera range by 10 units, so each stage's camera range sits inside its blast zones.

**Melee** (`src/melee/cm/camera.c`, `src/melee/cm/types.h`, `src/melee/ft/ftcamera.c`):
1. Each fighter owns a camera box: an anchor point plus left, right, up and down extents. The extents ease toward their targets by 0.5 units a frame.
2. An anchor outside the stage's camera limits is clamped to them. Below the bottom limit, the anchor goes to the bottom limit or the ground, whichever is higher.
3. The extents are scaled by a weight that depends on how many fighters there are, times a stage ratio.
4. The camera frames the box around all of them, with extra room at the bottom (10 + 390 × a depth factor).
5. Distance = the larger of the box height / tan(fov) and the box width / (aspect × tan(fov)), clamped between the stage's nearest and farthest distance.
6. The look-at point eases toward the box at a speed that depends on how spread out the fighters are. The camera's position eases too.
7. While respawning, a fighter's box points at the platform's spot (N1). Another subject mode, which as far as I read isn't the fighters' usual one, ignores a subject for up to 600 frames after it leaves the limits.

Steps 2, 4 and 6 work without any zoom, for a panning camera on a wide stage (PLAN §12.5).

#### N6. Melee's KO test (`src/melee/ft/ft_0D31.c`)

The sides and the bottom KO anyone. The top KOs only a fighter who is standing on something carrying him up, or has a special flag set, or whose upward launch speed is above a threshold. A random roll against a per-stage value then picks a star KO or a screen KO. The KO goes to the player stored as his last damage source; "none" makes it a self-destruct.

---

## Part 2. Where docs/MVP.md differs from Ultimate

| § | MVP says | Ultimate does | Confidence |
|---|---|---|---|
| §5 step 6; §8.2 `winner()`; §10 `test_last_fighter_standing_wins`; §11 `hud.gd` | Two fighters who lose their last Life on the same frame make a draw (`winner()` −2, a "DRAW" banner) | Sudden Death between them: 1 stock each, 300 %, no time limit, the camera closing in | SURE |
| §1.3; §5 step 6; §8.2 `winner()` ("the sim keeps stepping"); §8.6 IDLE → `victory`; §10 `test_the_winner_stays_the_winner` | After the win the fight goes on. A KO'd winner respawns with his Lives, he poses in IDLE, and Enter restarts | The last KO ends the match: Finish Zoom if the game predicted it, then "GAME!", then the results screen, where the victory pose plays. Nobody plays on | SURE (it ends); LIKELY (no play after "GAME!"; timing not found) |
| §5 step 6 (KO check; `core/sim.gd`) | A fighter past any blast line is KO'd | The top line KOs only a fighter launched upward faster than about 2.4 units (≈ 5 px) a frame, or one a platform carries up. Sides and bottom work as ours | SURE (rule); LIKELY (number) |
| §5 step 6 with `Fighter.ko()`; §4.6 (RESPAWN); §3.3 "Not tunable" (respawn numbers); COMBAT §4.10 | On the KO frame the fighter is put on his respawn point. He may leave after 30 frames and is forced off at 300 | 60 frames with the fighter gone, then a 60-frame descent, then up to 240 frames on the platform. The earliest leave is 120 frames after the KO; the forced drop comes at 360 (N1) | LIKELY |
| §5 step 4 ("Skip if … `T.intangible()`"); §4.3 (`intangible()`); §10 `test_intangible_fighters_are_not_hit` (respawn) | After the platform, the protection is intangibility: hits pass through | Intangible on the platform, as ours. After leaving, invincible: the hit connects and the attacker gets hitlag, but the target takes no damage, launch or hitstun (N2) | SURE |
| Same rule; `respawn_intangibility` in `core/fighter.gd` | 120 − 60 × (frames since the KO, at most 300) / 300 | 60 to 120, shorter the longer the stay on the platform. Probably counted from the platform, not the KO (UNSURE). Exact curve not found | SURE (range); UNSURE (curve) |
| §2.5 off-screen arrows; §1.1; §1.2 (magnifier → M8); §1.4 item 10; §14 #10 | A triangle in the player's colour at the screen edge, and no rule attached | A magnifying-glass bubble that shows the fighter, and a radar when he is outside the camera's range. **Also a rule:** 1 % a second while in the bubble (1.2 % in 1-on-1), up to 150 % | SURE |
| §1.2 (camera → M8); §1.1 | One fixed 480 × 270 screen | A camera that frames every fighter, zooming between per-stage limits, inside the stage's camera range | SURE (behaviour); numbers not found |
| §11 `effects.gd` | Shake by KB: none under 60, 2 px for 6 frames from 60, 5 px for 12 frames from 120. A 2-frame white flash from 150. Every KO shakes 6 px for 18 frames | Shake only on tumbling launches: medium from 50 frames of hitstun (125 KB), large from 70 (175 KB). The screen flashes from 160 KB. A KO has its own shake level (size not found) | LIKELY (thresholds); UNSURE (units, sizes) |
| §11 `hud.gd`; §1.1 | `75.0%` turning from white to red. Lives as dots. Nothing on the HUD moves | `75.0%` matches. The colour runs through red to maroon, darkest near 300 %, and the meter smokes from 120 %. It shakes when its fighter is hit and bursts on a KO, while the scorer's flares. Stock icons (one icon with ×N above 5). In 1-on-1 the stock count pops up when a stock is lost | SURE; LIKELY (smoke, flare) |
| §3.3 `lives` (src "I"); §8.2 `Sim.new(… lives := 2 …)` and `core/sim.gd` | 3 Lives, marked as invented. The sim's own default is 2 | Ultimate's stock default is 3 (range 1 to 99), so the row's source should read U | SURE |
| §2.5 key hint; §12.2 (a match from the start) | Fighters can act on the first frame. A key hint shows for 10 s | A 3-second "3, 2, 1, GO!" with entrances. Nobody acts before "GO!" | SURE (countdown); LIKELY (no action before "GO!") |
| §1.1, §14 (no final-KO effect) | The last KO looks like any other | Finish Zoom on a predicted game-winning hit: a zoom, 1/8 speed, a red background | SURE |
| §1.1 (KOs) | Nothing said about star or screen KOs | A top KO is sometimes a star KO (about 2 s) or a screen KO, at random; never in the last 5 s. Cosmetic, but it delays the visible KO | LIKELY |
| §2.5 F2 pause and "." step | A debug pause with frame step | Ultimate pauses and steps frames too, and has a pause camera. Pausing can be banned by rule. Nothing to change for a debug key | SURE |

**No deviation:** no match timer in the MVP (Ultimate's stock default has none). KO credit, Gold and the results screen are out of scope (§1.2, M5). The MVP has no Special Zoom, which is right: it belongs only to particular moves.

**Outside MVP.md** (for whoever edits these files):
- PLAN §3.1: normal rounds are 2 Lives with a 3-minute timer, and Crown Bouts 3 Lives in 4 minutes. Ultimate's defaults are 3 stocks with no limit, or Time at 2:30. PLAN gives the reason (run length).
- PLAN §3.1, time-out: "most Lives, then lowest %, then Sudden Death". Ultimate has no % step: equal stocks go straight to Sudden Death.
- PLAN §3.1, KO credit: "the last hitter within 300 frames; a self-KO pays nobody". Ultimate keeps the credit until 3 minutes after landing, and grabs count. With 2 players a self-destruct credits the opponent. COMBAT §0 lists KO credit as a deliberate difference.
- PLAN §3.1, "2 seconds of invincibility". Ultimate gives 1 to 2 s, shrinking with the time on the platform. The code already shrinks it, but as intangibility.
- PLAN §3.1 and §12.5: a fixed camera and an edge marker with the %. Ultimate has a moving camera, the bubble, the radar and the magnifier damage.
- PLAN §3.7 and the reference §5: shake at 85 and 95 frames of hitstun should be 50 and 70 (N3). The PLAN's "flash and extra shake on KO hits of 150 KB or more" compares with Ultimate's screen flash on any hit from 160 KB. The PLAN's "0.3 s slow motion on the final KO" compares with Finish Zoom (N4).
- Reference §8 and COMBAT §4.10: "120 frames of intangibility" is invincibility in Ultimate. "Leaving needs 30 frames first" has no source that I found; Ultimate's first chance to leave comes 120 frames after the KO (60 waiting, then the 60-frame descent). The respawn delay the reference §11 lists as missing is the 60 + 60.

---

## Part 3. Not found

- Sudden Death: when the zoom starts and how fast it closes. Whether star and screen KOs are off in Ultimate's Sudden Death (they were in Smash 4).
- The time from the final KO to "GAME!", and whether everything freezes at once.
- The exact respawn-invincibility curve, and what the unnamed 120 is. Whether a fighter can act during the 60-frame descent. Where the platform appears on each stage.
- The countdown's frame data: each number's length, the exact frame control starts, the values of `ready_go_countdown` and `start_counter`.
- Vanilla camera numbers for real stages: distances, follow rates, the framing margins. The training-stage values come from a mod repo and may not be vanilla.
- How Ultimate's camera reacts to a KO: whether the KO'd fighter drops out of the framing at once, and how it picks up the platform.
- Shake sizes and lengths for each level, including the KO shake. What the 160 KB screen flash looks like.
- Whether a star or screen KO delays the respawn, and whether the stock is taken when the fighter crosses the line or when the animation ends.
- Finish Zoom's exact prediction formula.
- Who gets the KO credit when a teammate's attack causes the KO.
- The magnifying glass's size rule and its yellow-flash distance.
- Which style a fresh copy of the game starts on, and the default for the pause rule. One tournament page's claim of 3 stocks with 8:00 conflicts with SmashWiki.
