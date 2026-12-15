# Supervisor state (2026-12-08 04:56)

Kept by the supervisor session (local_9d70c827). Read this after a compaction.

## Role
The owner asked for supervision of the Relic Brawl agents ("make sure there are less mistakes"), the game's outline, prompts for the other agents, regular audits, and "make sure no one is stuck". Never stop, message or redirect another session without the owner's yes. Relaying the owner's own answers word for word is fine.

## Tools
- Prompts P0 to P7: `docs/supervision/AGENT_PROMPTS.md`.
- Audit: `python tools/supervision/audit.py [--tests]`. Reports go to `docs/supervision/audits/`, `last.json` holds the baseline, and `ignore.json` lists the workflows that are known to be stopped or dead.
- A session cron runs the audit at :23 and :53 (job b450b99b, session-only).
- Owner page: artifact ca7b05c4-209a-46d6-8aa5-4a95ec8a94f3 ("Relic Brawl Supervision").
- The coordinator's state: `docs/handoff/coordination.md`.

## Owner decisions (word for word)
- "Yes, send both" (P1 and P1b were sent); "Yes, stop it" (the 3D session's turn was stopped at 02:16).
- "Gladiator moving first", then "Fix motion first" (walk, run and the axe jab).
- "yes finish the mvp but use the complete 3d higsfeild ones for it": the MVP uses the 3D Gladiator, gear A, rendered to `art/frames/gladiator/`; the paper doll is a fallback only; hitboxes line up to the 3D frames.
- "Start when ready" (the MVP build doesn't wait for the usage reset); "Keep Opus max".

## Sessions
- Game (coordinator), local_b7644215: it runs git and the spec fix workflow wf_b8536d56.
- gladiator-3d, local_0b1952c0: the motion fixes, then the full 3D MVP set, no credits. Credits stay at 652.5 for the warriors (balance 2293).
- mvp-build, local_b0ae8169: idle. It launches tools/agents/mvp_build.js when the spec fix ends.

## Open with the owner
How to store the 3D files; a Fable re-review after 5pm; a credit cap for the next warriors; PLAN's stale art lines (P6 not sent).

- 05:40 MVP.md review (owner said ok): 2814 lines/325 KB, 0 repeated lines; growth is concrete Ultimate numbers and test cases (e.g. Track A 170 test rows with exact frames). Verdict: real rules, not padding; no tightening needed.
- 06:10 Owner decided 3D storage: "git" (plain git). 46 GLBs, 107 MB, none over 50 MB. Relayed to Game; P0 rule 7 and audit updated.
- 07:35 Owner: "If u need higs for MVP just use it". Credits pre-approved for the MVP Gladiator refinement (gladiator-3d) only; relayed. Audit: a rise in credits from gladiator jobs is approved; any other warrior is not.
- 08:20 Owner rejected the Gladiator quality pass ("no just use the old ones"). The 37 anims stay as committed in fa66403. Do not redo it without a new ask.
- 08:30 Owner: "Slow it to fit". walk_speed 618 -> ~256 subpx (2 px/frame) for a real walk; departs from Ultimate parity by choice. Relayed to Game (spec, new walk strip, build).
- 13:40 Owner approved the 2 px walk ("yes"); relayed to gladiator-3d to write art/frames.
- 16:40 Owner: "when the firstversion is avalible lemme try it". When wf_40d1c8b3 (mvp-build) finishes: run the tests, check the play-test notes, then tell the owner how to launch it (the command, the keys) right away.
- 18:55 Owner: "start fable to audit the main systems ... the combat most importantly. also bring the old speed back. then use fable to refine the movment and animations ... also make his sword a little longer". Walk 618 revert relayed to Game (after the build). Started fable-audit (local_d5b7b34e, read-only, report in docs/supervision/reviews/fable-combat-audit.md) and fable-refine (local_7e980f6f, art sample first: sword +15-20%, walk, run, an attack, a reaction). Both set to claude-fable-5-2.
- 19:05 Owner: wants the done build sent here to test while Fable works. Asked Game for the launch command, controls, tests and known issues once the build ends.
- 19:20 Owner: the longer sword reaches farther too ("Reach farther too"); hitboxes follow the fable-refine table after the sample OK. Relayed to Game and fable-refine. Game sent the owner a 1 MB zip build at 19:10 (walk 256); the 618 revert is under way.
- 19:30 Owner: "i wanna send the mvp to my friends". Chose a browser link on their Cloudflare. Started web-release session (export after the 618 revert; 25 MiB asset limit to check; public link accepted).
- 19:40 Owner approved the Fable refine sample: "Yes, do all 37" (sword x1.2, hitbox +2 sim px via Game). Relayed to fable-refine.
- 19:50 Owner: "tell fable to use the pixle vfx skill for the hits and stuff". Relayed to fable-refine: agent-sprite-forge generate2dsprite (pixelfx route); sheets in art/fx/, wiring via Game.
- 20:05 Owner: "Yes, fix them" (the Fable audit findings: 3 medium plus the cheap lows; run after skid = Ultimate behaviour). Relayed to Game. Web link live: https://relic-brawl-mvp.scratch-2026-11-27-0a6e7c.workers.dev (c5a6e41).
- 20:20 Owner: "Yes to both": Game wires the 8 FX (6 credits, logged); fable-refine draws turn, dash, turn_run, landing. Relayed to both.
- 20:40 Owner: "tell me when all the changes are in the mvp". Done when committed and pushed: (1) the refined 37 plus the reach data, (2) the audit fixes, (3) the FX wired, (4) turn, dash, turn_run, landing_lag. Then run the tests, check the web link redeploy, and tell the owner once with a summary.
- 20:50 Owner: "add controller support and a way to play online vs your friends", "use fable if you need to". Chose browser (WebRTC, Cloudflare rooms) and 1v1 first. Started online-play (local_b3c3ce47, Fable) in its own worktree C:/Users/netac/RelicBrawl-online, branch online-rollback; Game merges; preview Worker first, the main link after the owner OKs; ask before any paid TURN.
- 21:30 The PC died; owner: "pc died start up again". Resumed Game (FX wiring uncommitted; master 87791d4 has the audit fixes) and online-play (branch at 5156adb). Re-created the audit cron. M2 (run after skid) is held: the research says the held-push rule contradicts Ultimate; options to the owner.
- 21:40 Owner: M2 = "Ultimate's buffer" (a re-press within about 6 frames dashes after a skid or turn). Relayed to Game.
- 21:55 All four changes are in master f027acb (pushed); 278/278 on my run. The web re-deploy was sent to web-release (restarted). M2 buffer pending with Game. Owner told.
- 22:10 Owner: "Yes, do 3-4 players" (online stage 3). Relayed. TURN still off (no plain yes). Web V2 live at the main link (f027acb). Online 1v1 preview: https://relic-brawl-online.scratch-2026-11-27-0a6e7c.workers.dev (branch online-rollback d5f863f, not merged).
- 22:15 Owner: "a little to floaty in his jump and air time", "not by much". Asked Game for about +10% gravity, +6% fall_max, take-off speeds +5% (same height, less hang time), shipped with the dash buffer.
- 22:20 Owner: "i need UI so he can join", then "Put online on main link". Game merges online-rollback d5f863f into master, then web-release deploys the main link. Stage 3 continues on the branch.
- 22:25 Owner: "use higs to create the first map for the game it should be a swamp". Sent to fable-refine (credits approved): art/stages/swamp/ aligned to core/stage.gd geometry, sample still plus overlay first, wiring via Game.
- 22:30 Owner: "also no more platforms" (main platform only). Sent to Game and fable-refine. Owner also said "the controls need to be mapped just like smash"; the pad already uses Ultimate's positional layout; the question was not answered, so it is still open.
- 22:45 Owner on the swamp sample: "make sure the base platform is cooler looking". Sent to fable-refine (options for the owner to pick).
- 22:50 Owner: "starting to walk from complete stop feels delayed". Asked Game to measure first (input to movement, animation, full speed), fix the cause, and report the frames.
- 23:00 Owner picked swamp platform "B: roots and mushrooms" (the OK on the swamp look). fable-refine finishes the layers and sends Game the wiring proposal.
- 23:05 Owner: "the fast fall doest seem snappy like smash". Asked Game to measure and fix (an instant snap at or after the peak, a buffered press, the flick window, the visuals).
- 23:15 Owner: "make 5 more maps with higs and b4 the game starts ... select one like in smash". fable-refine: 5 stages (colosseum, fjord, desert temple, castle, jungle pyramid), one platform each, a contact-sheet sample first. Game: data-driven stages, a stage-select screen, the swamp wiring. online-play: the host picks the stage online.
- 23:20 Owner: "the nocked out resting thing ... kind a clunky and your rested for to long" (answers mvp-build Q5). Game: Ultimate getup options, auto getup much sooner. fable-refine: knockdown, lying, getup, roll and attack drawings, after the swamp.
- 23:40 Owner approved the 5 stages: "Yes, with both fixes" (darker Temple, Castle recoloured away from the Gladiator). Relayed.
- 23:55 Owner: "the ledge grab and snap doesnt feel like it grabs well enough". Asked Game to measure the grab box, states and snap against Ultimate, and fix.
- 00:10 Owner: "the miltiplayer has p2 stuck on joining room and the game never started" (main link bbdcf32e). Sent urgently to online-play; suspect the shared rooms Worker running stage-3 code. Asked for a separate preview rooms Worker and a timeout with an error message.
- 00:20 Owner: "yes i want fable and yes turn on cloud flare i so i can play online now". TURN approved (cost told: 1,000 GB free, then $0.05/GB); online-play creates the key; the online fix goes before the feel bundle. fable-refine draws the knockdown set from Ultimate frame data now.
- 00:30 Owner: new keyboard-1 layout: A/D move, W jump, S down, Space dodge/block, LMB jab/light attack, RMB smash. Sent to Game (after the online fix; Shift stays for walk; no browser context menu).
- 00:35 Owner: "i want you to be able to re map my own moves". Sent to Game: a Smash-style controls screen, per player and device, saved in user://, local only for online.
- 00:45 Owner: "a" = ship the online join fix b6ef424 with stage 3 now, 3-4 players marked experimental. Relayed to Game.
- 00:15 Owner: "a" = keep Smash idle getup (220 after the 25-frame bound, 245 total); the getup options are the fix. Relayed.
- 00:40 Owner: "start the production on the next character do the samurai ... same quality ... setup a pipeline ... use fable at max"; "he should have his own fighting style that is balanced but fits in the game well". Started ronin-pipeline (local_32f0134b, Fable max): moveset doc, then a 4-move motion sample for the OK, then the full set and docs/pipeline/NEW_FIGHTER.md. Reuses art/models/ronin.
- 01:05 Owner: "yes to both" = fable-refine draws a ledge-catch animation and hand effect (sample first); Game adds a 4-player UI (local slot screen, online lobby Start button).
- 01:30 Owner: "ok" = ledge catch sample approved. Relayed to fable-refine.
- 01:50 Owner: "start a full fable max audit the whole game for bugs and possible improvments any fixes you find do them you dont need permision". Started full-audit (Fable max), fixing on its own worktree branch; Game merges.
- 02:40 Owner on Ronin Higgsfield credits: "spend as many as u need". The 46 (whole_front + whole.glb) approved; ronin-pipeline may spend as needed, logged.
- 11:20 Owner: Ronin "looks terrible ... inflated ... doesnt look like a samurai ... look at the reference image ... need something else". Sent ronin-pipeline: stop whole.glb; bake-off on one pose: A image-first pixel frames from warrior_ronin.png, B video-to-sprite, C fixed 3D; a side-by-side for the owner pick; add a reference-match gate.
- 11:30 Owner: "Video to sprites sounds good" = Ronin route B (image-to-video per action from warrior_ronin.png). Relayed; sample of idle + fsmash first.
- 11:50 Owner: "yes" to the Ronin fsmash redraw sample (image model repaints each 3D pose in his sprite style; 13.75 cr). Next: idle, run, jab the same way. Ronin total 228.5 today.
- 15:10 Owner: "Do what you think" on the lying-RMB question. Chose our own rule (an RMB press in a getup roll first 2 frames is used up). Relayed to Game.
- 20:20 Owner: "drop 4 player veiw" = players branch 22b227b not shipped (kept on GitHub). Owner camera ask via web-release: "it should be like the smash ultimate camera". Game: merge audit-fixes f37bcd0, then the camera. Full audit done: 92 findings, 49 fixed.
- 20:30 Owner: "yes to both" = the audit picks (WEB-2 3-5 TURN allow-list and rate limit, BOT-6 reach rule, BOT-7 up smash tuning, WEB-7 fractional scaling, MOVE-2 free respawn jump) to Game; Ronin full set go-ahead to ronin-pipeline.
- 20:55 Owner: "the dodge is not like smash ult reference the internet for examples". Sent Game: web research on spot dodge, rolls, directional air dodge, staling; fix with tests. Also told Game to deploy 6c4d30a without waiting on the dropped players branch.
- 21:20 Owner: "no" to the Cloudflare billing alert. TURN use this month about 71 MB out, 68 MB in. Relayed to online-play.
- 21:40 Owner kept "no" to the billing alert after being told the relay can still be used by a determined script past 1,000 GB. Ronin: all 276 drawings made; set 386.25 cr, Ronin total 653.5.
- 21:55 Owner: "can you split the work to another bot". Started fighter-select (local_a5913e4d) for second-fighter loading and a character select screen, on branch fighters; Game merges.
- 22:05 Owner: "switch all to opas". All five Fable sessions set to Opus 5.5 (Fable weekly 98%, all-models 79%). No new sessions this week unless asked.
- 22:15 Owner: "use higs to make a title screen and new UI the new name of the game is bloodlines: the tempest use the web design skills ... custom art from higs for all of the assests". Started ui-tempest on branch ui-tempest; a style board first for the OK. Ronin paused, asking to carry on.
- 22:25 Owner: "make sure the UI is animated with pixle effects use the skill i have" (relayed to ui-tempest); "higher quality effects across the board and the samuri will also need nice VFX" (to fable-refine on Opus: upgrade the 8 FX + Ronin slash VFX, sample first).
- 22:35 Owner: "yes" = Ronin carries on (hitbox fit, logging, hand-off to Game and fighter-select).
- 22:50 Owner on fx_sample: "the new look is good but make them more refined nice but subtle". Relayed; a second sample before the batch.
- 23:05 Owner: "use pixle fx on all fx" (approving the pixelfx download). Cloned patch-gg/pixelfx v0.3.1 to C:\Users
etac\pixelfx (MIT, read: no network, ffmpeg only). fable-refine redoes all FX with it; ui-tempest uses it for UI motion.
- 23:05 Owner: "use pixle fx on all fx" (approving the pixelfx download). Cloned patch-gg/pixelfx v0.3.1 to C:/Users/netac/pixelfx (MIT, read: no network, ffmpeg only). fable-refine redoes all FX with it; ui-tempest uses it for UI motion.
- 23:15 Owner: "the title card and all the ui backround images are cheesey and not a nice matching art style". Relayed to ui-tempest: redo, match the pixel fighters and painted stages, 2-3 directions to pick from.
- 23:25 Owner on pixelfx sample: "those look great do that for the whole game". fable-refine does the full set; ronin-pipeline rebuilds strips without baked slashes.
- 23:40 Owner picked UI direction B: "two warriors one causeway looks suer good but enhance its feel and polish i want it to feel even more like our game". Fonts download unanswered.
- 23:45 Owner: "yes u can get fonts" (1-2 OFL Google Fonts for the UI).
- 23:55 Owner: "i want the newmaps to look like that with that semi 3d stage look that it had make that causeway one a new map too". To ui-tempest after the title sample: causeway stage + restyle the 5 Higgsfield stages, sample first. Weekly all-models 82%.
- 00:00 Owner sent the B title card: "this is th eperspective and feel i want the maps to have". Saved at art/reference/owner_map_feel_causeway.webp; relayed to ui-tempest as the target for all maps.
- 00:05 Owner: "the 2d guy on the 3d ish platform is nice looking it gives depth". Relayed: platforms with 3D-ish volume under flat sprites, on every map.
- 00:15 Owner on B motion GIFs: "it looked good the lighting is weird on the characters and to much is going on more subtle". Relayed; another sample.
- 00:30 Owner on stage sample: "yes but make causeway like bridge of elden". Colosseum approved, other four go; causeway reworked toward Elden Ring-style grand stone bridge (inspiration only, no copying).
- 00:35 Owner: "and make the rest like that also it should be from inside the colosseum". All maps Elden-inspired feel; Colosseum seen from inside the arena. Samples first.
- 00:45 Owner (via ui-tempest): "the colors on gladiator are weird with the lighting make his model like how we made samurais". Routed to ronin-pipeline: Gladiator redo by the Ronin route, sample first with a cost estimate.
- 00:55 Owner: "yes" to the 35-credit Gladiator sample; "Samuri needs more fluid frames in his motionto not look choppy also". Relayed: denser real redraws (no interpolation), a Ronin move sample plus full-set costs before any batch.
- 01:05 Owner: "alright optimize all the jobs i just gave you and the ones everyone has". Took "alright" as OK on the new causeway + inside colosseum (other 4 maps go, one batch). Game set max->high; Game told to merge as ready in priority order, one deploy per bundle; ronin-pipeline: one combined sample plus a middle-cost option. Weekly 84%.
- 01:20 Owner: only the causeway is a walk-off (solid to the screen edges); the other maps keep ledges. Relayed to ui-tempest and Game.
- 01:40 Owner: "its own weather" (each stage its own sky/light/weather). fighters merged 5e8774c (Ronin playable on master).
- 01:55 Owner: "option A" = dense (1 drawing per 2 frames) on every move, Gladiator remake + Ronin, ~1,340 credits of 1,549; cap 1,450. Ronin size, calm title OK, deploy timing still unanswered.
- 02:05 Owner "yes to all": Ronin scaled up to Gladiator height; calm title/menu approved, full UI set with colours matched to maps; deploy bundled with fx. Asked ui-tempest for each-map weather + fix dash particles.
- 02:10 Owner on f530239 maps: "those look perfect". Own-weather change cancelled; only the dash-particle bug gets fixed.
- 02:20 Owner: "drop this job" on Harder CPU + longer matches (picks-bot, BOT-6/BOT-7). Game told to stop it and leave the branch unmerged.
- 02:25 Owner: "when stuff is ready add it to the link". Standing approval: Game deploys each reviewed green landing (batched ~30-45 min).
- 02:40 Owner on the weather sheet 3d25b05: "they look so good". Final stage batch = 3d25b05.
- 02:50 Owner on the weather sheet: "these characters should have lighting effect them". To fable-refine: subtle per-stage fighter lighting (ambient tint + rim) from stage.json "light", sample first; ui-tempest owns the values.
- 03:05 Owner on fighter lighting: "2" (about twice as strong, visible rim). New ask via fable-refine: "pick your name and have verry small name tags that float over each player likesmash"; given to fighter-select (branch names).
- 03:20 Owner: "the player select needs to match the rest of the ui" -> ui-tempest restyles the fighter select in the full UI set, early still. Asked Game to deploy a686a34 now (Samurai on the link).
- 03:35 Owner (winner banner screenshot): "the rest of the ui like this player wins needs to be in our theme". To ui-tempest: themed results/lobby/pause/callouts, audit every screen.
- 03:55 Owner: "yes" to strength-2 fighter lighting. adb4c56 (fighters, fx, dodge, picks-move, notes) deploying.
- 05:30 Owner: "the attact for tilts and smash attack should look difrent hand have there own hitboxes they should look cool and styled". ronin-pipeline: hold tilt/smash drawings, redesign distinct swings + own hitboxes, sample first. adb4c56 live (86d541dd).
- 05:35 Owner: "give samuri a new back air that spikes somthing cool" -> ronin-pipeline, in the tilts/smashes sample.
- 05:45 Owner "ok" to the usage slowdown (weekly 89%): Game, ronin-pipeline, ui-tempest, fable-refine, fighter-select, web-release set to medium; no new jobs until the reset; audits hourly (cron 96d5d1e4, :23).
- 06:00 Owner: "both characters wepon trails look bad use pixle fx" -> fable-refine: pixelfx slashes fitted to blade arcs, sample first.
- 06:20 Owner "do all 4": own meter shows name; results use names; tags hidden in victory poses and lifted; kb1 hint first 10 s (MVP 2.5). To fighter-select. Option A drawings done (~1,116 cr, balance 429); smash+bair+air-dodge redraw plan ~214 awaiting sample.
- 06:40 C: hit ~200 MB free (later ~51 GB after cleanup). Owner: "use other drive" / "switch". D: has 172 GB free; made D:/RelicBrawl-work/{worktrees,scratch}. All sessions told to put new worktrees, exports and scratch there. The main checkout stays on C.
- 07:00 Owner bugs: "the samuri edge wobble and when he gets poped for the daze he turns into the gladiator". No teeter anim in either manifest; the Ronin has dizzy; the view falls back to the gladiator stand-in. Sent to Game.
- 07:15 Owner: trails "make them less prominent"; "also the bubble shield looks bad" -> fable-refine, samples first.
- 07:25 Owner sent the calm B title: "make sure this is the title screen and the pxle fx transitions are cool in the menues" -> ui-tempest; reference art/reference/owner_title_target.png.
- 07:45 Owner: title "should be animated where they are fighting in the backround"; transitions "have higs make the transitions" (ui-tempest, cap ~25 cr).
- 08:30 Owner "yes do it" on bc923c7 (title fight + Higgsfield transitions). Game told to merge. 80-credit teeter/shield_break still unanswered.
- 08:35 Owner "yes" to ~80 credits for teeter + shield_break drawings, both fighters (cap now ~1,530).
- 08:55 Owner "yes": smash designs + Ronin bair spike + Gladiator fsmash redesign; paid batch ~285 (cap ~1,560). Title bg is now a recorded real CPU fight (89309df, owner via ui-tempest).
- 09:40 LIVE: 4625c76 (CF 6182b22b), deployed on Game's go under the owner's "if stuff is ready update now". Intermittent 4-seat stall (suspected TURN) still open with online-play.
- 10:30 Owner "keep": ae4fdca (CF d11267dc) stays live despite the 4-player stall (3/3 in test); online-play is on it. Background-tab theory ruled out.
- 10:45 Owner "keep" (ae4fdca live). New job to ui-tempest: "go through the game and enhance the UI it looks kinda flat and bland" (cap ~30 cr, sample first).
- 11:00 Owner: "add perfect shield blocks and the grab to both players" -> Game after the camera; placeholder poses; real grab/throw drawings need a credit OK.
- 11:20 Owner: "add edge slip and clanks and footstool all with pixlefx" -> Game (mechanics, after the camera) + fable-refine (pixelfx: clank/rebound/footstool/slip/parry/grab). Fighter batch done: 236 drawings, 295 cr, balance 131.
- 11:40 Owner: "test making the grab and other art with it" (Grok Imagine) -> ronin-pipeline small test, no Higgsfield credits.
- 12:20 Owner: "the choose your fighter should look like the smash roster" -> ui-tempest (layout only, our art). UI depth pass 7a21f09 awaiting OK.
- 13:10 Owner "Looks good, ship it" (via ui-tempest) on 7a21f09 + 7336a56 roster select -> Game merge. Camera a13f573 live (CF fcc58df1). Parry 4bcb6ec deploying.
- 13:50 Owner bug: "with the new camera the stage is doubled" (art/reference/bug_camera_double_stage.png) -> Game. Parry v2 approved and built (fable-refine), Game to commit. 01b1b3f live (CF 7d944503).
- 14:20 Owner: "it no longer looks like the map with the stage floating like that" -> Game: stage + floor one image under camera, parallax only on far bg, cap zoom if needed; contact sheet first, before the grab.
- 14:35 Owner: "the perfect parry window needs to be the same as smash ult" -> Game audit vs Ultimate (window, tap, buffer, lockout), before the grab.
- 16:00 Owner OK on the dust cleanup (pebbles/cracks stripped from land, dash, footstool, edge_slip) -> with Game. Grab 979f88f and clanks/slip/footstool 5457aa5 live.
- 16:20 Owner: "start a huge audit 20 agents attacking game testing"; told weekly usage at 93%, picked "20 agents now". Workflow wf_52f70b65-3e7 (20 attackers read-only + triage).
- 16:45 Owner "yesfix ALL": contact sheet approved, deploy 8d52cab; causeway option B (ui-tempest widens art, Game widens camera); all audit findings to be fixed.
- 17:05 Owner: "slso subtle swird trails" -> fable-refine; "audit all hitboxes" -> ronin-pipeline (overlay sheets + fighter_check + frame data vs Marth/Roy/Ike).
- 17:40 Owner standing rule: "any fixes just make then no ask". Fixes, audit findings and regressions are pre-approved; still sample and ask on looks, features and credits.
- 18:10 Attack audit done: 73 findings (3 HIGH, 41 MED, 29 LOW; 36 confirmed), docs/supervision/audits/attack20_2026-12-10.md. Routed per owner under the no-ask fix rule: Game 41, ui-tempest 16, online-play 7, fable-refine 7, ronin-pipeline 4.
- 19:30 Game: all 41 Game-owned audit findings fixed (9703d6a, 1706e03, af0ce41; 565/565). All five lanes done. Hitbox owner calls (6) still pending.
- 20:30 Owner "Yes, all six" hitbox picks: getup redraws (~25 cr), Gladiator fsmash reach, Gladiator bair boxes, Ultimate-speed endlag and dash attack, short-hop bair low box; pose-following hurtboxes later. -> ronin-pipeline then Game.
- 21:10 Game: six hitbox picks on master 3b98940 (570/570). Shield hits count as whiffs (LANDED flag). Open owner calls: Gladiator fsmash punishable on hit 0-10% (bkb raise?); short-hop bair misses at 40px (redraw or lower box?); hit-vs-whiff ending split is not Ultimate.
- 22:30 Owner: "Make sure the whole game has no visual bugs or incontinencey" (lean pass chosen, usage 97%). Found: respawn at top edge (tag over helmet), fighters half off-screen with no marker -> Game; HUD "CPU FIGHT" label, results "CPU WINS" ambiguous, all-screen sweep -> ui-tempest. Owner: "make animations for the grab ... just like smash ult" + "the footstool also" -> ronin-pipeline (sample + credit quote first).
- 23:20 Owner "Yes to the grab and footstool": full batch, cap 80 credits -> ronin-pipeline, then Game.
- 23:55 Owner "Polish the game again" -> "Plan now, polish Dec 15" (usage 98%). List in docs/supervision/polish_plan_2026-12-15.md; waiting on owner picks.
- 00:10 Owner "Do what you can now if the new tasks" (polish list). Game: hit feel (#2, GIF sample first). ui-tempest: CPU cards + CPU level (#4), HUD stock heads and portraits (#3), sample first. fable-refine: sound sample (#1), CC0 or quote credits first. #5-8 wait (need owner picks or more usage).
- 13:00 Owner "Do all 3": KO close-up + bair fix -> Game deploy; sound -> recorded CC0 set (fable-refine); HUD busts/stock heads + CPU card/LV -> merge dd8b67f, ui-tempest follow-up: brighter heads, pad/key level.
- 16:30 Owner "find much better sounds and make then dynamicly added" -> fable-refine: shortlist of free-for-games sources (supervisor downloads on owner yes), dynamic variants/pitch/strength/pan/material/ambience, sample first.
- 17:30 Dynamic sounds 322b2ef live (CF bb427389), online gate clean. Stage ambience still waits on the owner (Freesound login / Higgsfield quote / skip).
- 21:05 Owner "send all game data and notes for cursor / grok build to pickup some development": AGENTS.md guide + lean zip of master 322b2ef (no art/reference, art/models) at D:/RelicBrawl-work/handoff/. Outside tools work on their own branches; Claude coordinator reviews, merges, deploys.
- 21:20 AGENTS.md on master 80c3923 (owner "Yes, add it"); Game reviews cursor/* and grok/* branches.
- 2026-12-15 Owner (voice): pull Grok's valuable edits and art into main. Found: grab art already shipped (kit v5 poses); 3 uncommitted Grok worktrees (test-controls, test-hud, test-effects) -> Game to merge, keeping the approved heavy-hit thump.
- 2026-12-15 Art-route audit (D:/RelicBrawl-work/scratch/art_route_audit/REPORT.md): keep rig-pose + image redraw; Gladiator grab/throw lost outlines to cut tol 40 (free re-cut at 20); GPT 2.6 detail turns to specks when shrunk; sample test ~26 cr offered. Main checkout holds the owner's uncommitted Grok session work (Dec 11 22:08-Dec 12 00:26, 528 files), backed up to D:/RelicBrawl-work/grok_main_snapshot; review agent running; Game told to leave the main checkout alone.
- 2026-12-15 Owner (voice): "do some hard research and let's start setting that up" -> local ComfyUI + SDXL + ControlNet + IP-Adapter on D:/RelicBrawl-work/localart (~10-15 GB, commercial-safe licences only), free 8-10 pose Ronin test. LoRA training and pixel LoRAs research-only pending owner.
- 2026-12-15 Owner (voice): no Ronin test; use the Knight reference for the master art and start Knight development; main attacks wide, exaggerated, thematic; study big-sword characters. -> setup agent makes the Knight master + 2-3 key poses locally; ronin-pipeline writes docs/fighters/knight_moveset.md (research Ike, Cloud, Sephiroth, Siegfried, Nightmare, Guts, MH greatsword, souls greatswords).
- 2026-12-15 Owner (voice): sequence = Grok review -> local art setup -> first Knight art -> test/review -> owner approval -> full Knight production, split into ~10 agents reusing/renaming the existing context-rich sessions.
- 2026-12-15 Grok main-checkout review: KEEP sound+code (thumps restored), ronin ref cells; DROP fighter strips, stage art, fx trails, shield shader. -> Game lands keep_list. ronin-pipeline: grab outline re-cut + lying-pose floor fix (bug fixes), then Knight balance pass (owner: "comparable to a Smash character ... weighty enough to be useful, but ... doesn't make my other two characters obsolete").
- 2026-12-15 Owner: Knight attacks/animations and per-pose prompts must be unique, a designed style; "a reason to be playing him and all of the other characters" -> ronin-pipeline: fighting-style brief, roster identity table, unique per-move prompts (knight_prompts.md).
