# Animation tools: which route makes fighters that move right and still wear their loot

Written 2026-12-07 for the owner's request: "look into tools that could enhance this process for you". Prices and features were read on 2026-12-07 and will go stale; each has its source. Read section 6 first if you want to know how far to trust this page.

## 1. The problem

1. The fighters are 11 stiff pixel parts turned at joints. The owner saw the run and said: "it needs a walk animation not a simulated walk", "each thing is an animation with a hit box like smash or brawlhalla".
2. The parts only turn. They cannot bend, foreshorten or show the body from another side, so feet sink and legs knot (`docs/art/animation_guide.md`: "The parts only turn. Nothing scales, flips or bends").
3. The poses were typed in as angles by agents. No real motion was ever the source.
4. The plan switched today to drawn frames from image-model sheets. That fixes the look but a drawn frame is one finished picture, so swapped loot can no longer show (`docs/PLAN.md` §2.2, §19 question 8). Loot on the fighter is a core feature.
5. So we need a route that gives real authored motion **and** free gear swapping, for 15 warriors x about 45 moves, with no human animator.

## 2. The routes

The counts used below: 15 warriors, about 45 moves each, about 200 drawn frames per warrior (25 sheets of 8, `docs/PLAN.md` §19 question 8), about 75 armour pieces, 24 weapons. Money is turned from Higgsfield credits at about $0.05 a credit. Public prices, monthly billing: Starter $19 for 270 credits, Plus $59 for 1,200, Ultra $99 the first month then $129 for 3,000. Billed yearly, Plus is $30 a month and Ultra $45 a month. Credits do not roll over ([Higgsfield pricing](https://higgsfield.ai/pricing.md), read 2026-12-07). The Higgsfield MCP pricing tool showed this account Plus at $49 for 1,000, so the offer in the account may differ from the public page.

| | A. Better 2D puppet | B. AI frame-by-frame sheets | C. AI video to sprites | D. 3D rendered to pixels | E. Hybrids |
|---|---|---|---|---|---|
| How good it can look | Medium. Clean, but still a puppet unless many parts get extra drawn views | High per frame. The trial drew a real run and smash. Small drift between frames | Medium to high motion. Pixel detail flickers at 90 px. Timing is the model's, not ours | High motion, plain surfaces. Dead Cells shipped this way at about 50 px | Depends on the pair. See below |
| Keeps swappable gear? | Yes, all of it | No. One picture per frame. Weapon can be rigged on (E2) | No | Yes, all of it. Gear is a mesh on a bone | E1 yes. E2 weapon only. E3 no. E5 maybe |
| Work per new warrior | One cut (11+ parts) plus extra part views; his own 5 to 8 moves | About 25 sheets, each checked and fixed | About 45 clips, 1 to 3 takes each, each keyed and retimed | One body mesh on the shared skeleton; his own 5 to 8 moves | As the base route |
| Work per new armour piece | One cut piece (plus views for each extra part view) | A whole new sheet set for every warrior that can wear it | A whole new clip set | One mesh, parented to one bone. No animation work | As the base route |
| What an agent can do alone | Everything: cutting, keying, baking rotations, checks | Prompts, cutting, re-pixelling, timing, checks | The whole installed pipeline, once a video key or credits exist | Modelling by script, rigging, retiming, rendering, checks | Everything except the looks call |
| What needs the owner | Taste check | Credits. Taste check. Accepting that gear will not show | A video API key or many credits. Taste check | Credits or a 3D account. Taste: the look changes | The same as the base routes |
| Cost, whole game | About $0 to $60 | About $55 for one look per warrior (375 sheets x about 1 credit x 3 takes). Each extra armour set costs 25 more sheets per warrior | About $140 to $500 on the cheapest models, over $1,000 on the default one (675 clips, 2 to 3 takes) | About $40 to $150 (see the Meshy credit sums in D) | D plus B if both are used |
| Biggest risk | It still reads as a puppet | Loot cannot show. The owner's core feature is lost | Cost, flicker, and moves that ignore our frame data | AI meshes look poor, or the owner dislikes the rendered look | Two pipelines to keep working |

### A. A better-built 2D puppet

What it is: keep today's cut parts, and fix the build. More parts (feet, hands, neck, two-part torso). Round joint caps. Two or three drawn views of the parts that give a puppet away (a flat foot, a toe-off foot, a fist, an open hand, a turned torso). Parts pre-rotated with a pixel-art rotation method. One outline pass over the whole composed doll. Small squash on the root.

- Godot already has the pieces: bones, `RemoteTransform2D` for draw order, and animated texture swaps ([Godot cut-out tutorial](https://docs.godotengine.org/en/stable/tutorials/animation/cutout_animation.html)). Its IK chains work in the editor only, so foot planting stays in our own solver (same source). We already have one (`tools/art/pose_tool.py`). The runtime 2D IK nodes are no way round this: they are marked experimental ([class reference](https://docs.godotengine.org/en/stable/classes/class_skeletonmodificationstack2d.html)) and break when the parent is flipped with a negative X scale, which is how a fighter turns round ([issue 75224](https://github.com/godotengine/godot/issues/75224), still open on 2026-12-07).
- Hold the poses. A rig that glides between keys at 60 fps reads as a puppet; one that holds each pose 3 to 4 game frames reads as drawn frames. The Vapor Trails devlog runs its pixel rig at a "choppy 16 FPS" for this reason ([devlog](https://sevencrane.itch.io/vapor-trails/devlog/214252/tutorial-basic-skeletal-animation); it is for Unity, only the idea carries over).
- Mesh bending is possible with `Polygon2D` and painted bone weights ([Godot 2D skeletons](https://docs.godotengine.org/en/stable/tutorials/animation/2d_skeletons.html)). At 90 px it smears pixels, so use it only for capes and skirts. That page is marked work in progress.
- Rotation: RotSprite gives far fewer artefacts than nearest-neighbour rotation and adds no new colours ([Wikipedia](https://en.wikipedia.org/wiki/Pixel-art_scaling_algorithms)). Pixelorama ships pixel-art rotation methods (cleanEdge, OmniScale, rotxel), is MIT licensed and has command-line automation ([Pixelorama](https://github.com/Orama-Interactive/Pixelorama)). Its README offers the command line for exports only, so an agent cannot be assumed to bake rotations with it (re-read 2026-12-07). The agent routes are: `spriterot`, an MIT command-line tool with a Windows build that writes a sheet of N RotSprite rotations, unmaintained since March 2023 and with no pivot setting, so pad each part until its joint is the image centre ([spriterot](https://github.com/samdze/spriterot)); the cleanEdge shader, MIT, Godot 4 style, needs sprite pixels 1:1 with screen pixels ([gist](https://gist.github.com/torcado194/e2794f5a4b22049ac0a41f972d14c329)); or our own scale-up, rotate, sample-down step in Python (a guess, not tested). Bake each part at fixed angles once, always from the unrotated source; do not rotate at runtime.
- Spine was checked and is not worth buying for this. Essential is $69 and has no meshes; Professional is $379 ([Spine purchase](https://esotericsoftware.com/spine-purchase)). It can run in Godot 4 as a GDExtension ([spine-godot](https://esotericsoftware.com/spine-godot)). It would replace a rig we already have, and it does not fix the real fault, which is where the motion comes from.
- Brawlhalla supports the idea of sharing moves: each weapon's light attacks are the same for every character ([Brawlhalla wiki](https://brawlhalla.wiki.gg/wiki/Weapons), checked in `claude_r2.md`). We already do this per weapon class.

Verdict: cheap and keeps all loot. Alone it does not answer the owner's complaint. It becomes a real option only when the motion comes from a real source (E1).

### B. Frame-by-frame AI sheets per warrior

What it is: the route the plan took today. An image model draws 8 poses a sheet from the warrior's reference. `tools/art/frames.py` cuts, re-pixels and times them.

- It works for looks. The Gladiator run and forward smash trial cost 2 credits for two sheets (`docs/ai_assets.md`). One 16:9 sheet on GPT Image 2.6 is quoted at 0.75 credits (Higgsfield MCP `estimate_image_cost`, 2026-12-07).
- It cannot show mixed gear. 75 armour pieces in free combinations would need a sheet set per combination. The plan's own answer is to stop showing gear (`docs/PLAN.md` §19 question 8).
- Dedicated pixel-art services exist and are agent-drivable:
  - Retro Diffusion API: from a start frame it animates `walking`, `idle`, `jump`, `crouch`, `attack` or a custom action, 4 to 16 frames, 32 to 256 px, $0.14 an animation ($0.25 custom) ([API examples](https://github.com/Retro-Diffusion/api-examples)). There is one generic `attack` preset, so nearly every fighter move is a $0.25 custom action: about $150 to $170 for 675 moves at one try each. You own the output and may sell it; Retro Diffusion may train its own models on it ([site FAQ](https://retrodiffusion.ai/), [terms](https://retrodiffusion.ai/terms)).
  - SpriteCook: animates an existing asset, 2 to 16 frames; an animation costs 20 to 26 credits; Starter is $12 a month for 1,000 credits; API and MCP on every plan; commercial use on every plan ([SpriteCook pricing](https://www.spritecook.ai/pricing)). That is about $0.26 a move on its newer model, roughly ten times PixelLab. Its own skill file says the frame count can come back one off the count asked for and that it does not always keep feet planted ([skill file](https://raw.githubusercontent.com/SpriteCook/claude-plugin/HEAD/skills/spritecook-animate-assets/SKILL.md)). Frames come back trimmed, so they must be placed by the bottom edge ([API docs](https://www.spritecook.ai/api-docs)). Its terms grant use of outputs but do not say you own them ([terms](https://www.spritecook.ai/terms)).
  - PixelLab: see E5. It is the cheapest (about 3 generations, near 2 cents, a move) and the only one with pose control per frame.
  - Ludo.ai has a first, middle and last keyframe mode that suits wind-up, hit and recovery, but agent access needs the Pro plan, $420 paid up front for a year ([features](https://ludo.ai/features/sprite-generator), [pricing](https://ludo.ai/pricing)). Reserve only.
- Retro Diffusion and SpriteCook fix only frame 1; the timing of the hit is prompt luck. PixelLab's skeleton tool takes one pose per frame, so it can follow our frame data (E3, E5). Every result still has to be retimed to `art/anims/timings.json`.
- No one has published a test of any of these on side-view melee attacks at about 90 px. All quality claims are the vendors' own.

Verdict: best-looking single frames, cheapest in money, and it loses the loot feature. Keep it for fixed-look things (bosses, the Crown).

### C. AI video to sprites

What it is: one image-to-video clip per move from the warrior's still, then keying, lining up, loop picking, retiming and a pixel finish. The installed Agent Sprite Forge skill `video2dsprite` already does all of that, with numeric gates for size, feet, identity and motion, up to 3 takes, and attack retiming with the hit pinned (local: `~/.claude/plugins/cache/agent-sprite-forge/.../skills/video2dsprite/SKILL.md`).

- Its own text warns that video is not promised to be seamless or cheaper than sheets, and that its numeric gates cannot judge identity, facing or a changed weapon (same file).
- Cost per clip today: 15 credits for 5 s at 480p on the default model, 7.5 credits for 3 s on Grok Video 1.5 (Higgsfield MCP `estimate_video_cost`, 2026-12-07). The cheap models were missed in the first draft: `seedance_2_0_mini` is 2 credits for 4 s at 480p and `wan2_7` is 3 credits for 2 s at 720p, both with a start and an end picture (same tool, quoted with no picture attached). Through fal.ai, Wan 3.0 is $0.05 a second ([fal pricing](https://fal.ai/pricing)) and Kling v3 standard is $0.084 a second with sound off ([fal model page](https://fal.ai/models/fal-ai/kling-video/v3/standard/image-to-video)); the first draft's $0.14 was not the standard no-sound rate.
- 675 clips at 2 to 3 takes is 1,400 to 2,000 clips. That is about $140 to $200 on the cheapest Higgsfield model, about $420 on the cheapest fal model, and over $1,000 on the Higgsfield default.
- Gear: none. Each clip is one fixed look.
- Size: the plugin's own limits say a sprite of about 80 x 110 px with room for a wide swing gets only 4 video pixels per sprite pixel in a 720p clip, where dark shades flip and thin blades take the key colour (local: `.../skills/generate2dsprite/references/pixel-looks.md`). Our 90 px fighters sit on that edge. Kling's own guide says to keep pixel-art motion "slow and subtle" ([Kling](https://kling.ai/topics/animate-pixel-art-ai)).
- Its gates miss half the bad takes: on the plugin's own 42 test takes they caught 9 of 18 (local: `.../skills/video2dsprite/references/sprite-set.md`). An agent must look at every contact sheet.

Verdict: money is not the blocker on the cheap models. Gear cannot show, fast moves smear at our size, and the clip's timing is not our frame data. Useful as a **motion reference** only (E4), or for fixed-look things.

### D. 3D models rendered to pixels

What it is: each warrior is a small 3D model on one shared skeleton. Gear pieces are separate meshes parented to bones. Moves are 3D animations, keyed pose to pose and held on our frame data. The picture the player sees is a low-resolution render with no anti-aliasing, flat shading, our palette and a 1 px outline.

- This is how Dead Cells was made: a pixel model sheet, a 3D character and skeleton, pose-to-pose keys, a render at low resolution with no anti-aliasing and a toon shader. Their characters are about 50 px tall ([Game Developer, Thomas Vasseur](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-)).
- Their reasons match ours: one artist for about a year; retakes take minutes when gameplay changes a weapon's timing; old assets are reused; and armour can be attached to a model (same source).
- Their stated costs also apply: flickering pixels were never fully solved, and detail is lower than hand-drawn pixel art. They chose animation quality over detail (same source).
- Models: Higgsfield already exposes image-to-3D with auto-rigging (Meshy) and a library of 678 rig animations, 154 of them fighting clips such as `Left_Slash`, `Triple_Combo_Attack`, `Heavy_Hammer_Swing`, plus walk and run (Higgsfield MCP `models_explore` and `animation_actions`, 2026-12-07). Meshy direct: Pro is $20 a month, 1,000 credits, up to 100 assets, API included, assets owned by the customer; the free tier is CC BY 4.0 ([Meshy pricing](https://www.meshy.ai/pricing)).
- Meshy API costs in credits, read 2026-12-07: image-to-3D 20 for the mesh or 30 with textures (5 to 15 on the lite models); rigging 5; one library clip on a rig 3; text-to-motion 3 or 10; video-to-motion 5 per second of video, 2 to 60 s. The API needs Pro or higher, so the free account is hand use in the web app only ([Meshy API pricing](https://docs.meshy.ai/en/api/pricing)).
- Meshy rigging limits: textured two-legged (or four-legged) GLB models only, up to 380,000 triangles, facing +Z; not suitable when limbs and body are unclear. The skeleton is a chosen template: `meshyrig` by default, with Mixamo, UE5 and Unity Humanoid among eight others. So every warrior rigged with the same template gets the same bone names ([rigging API](https://docs.meshy.ai/en/api/rigging-and-animation)). Clips can be re-timed to 24, 25, 30 or 60 fps and only go onto a rig Meshy made ([animation API](https://docs.meshy.ai/en/api/animation)). Whether clips walk forward or stay in place is not stated.
- The whole-game sum, my arithmetic on those prices: 15 bodies x 35 = 525 credits; about 100 gear meshes x 20 to 30 = 2,000 to 3,000 (zero if gear is modelled by script in Blender); about 115 to 160 clips (some 40 shared moves plus 5 to 8 of his own for each warrior) x 3 = 350 to 480. That is about 900 to 4,000 credits, one to four Pro months, about $20 to $80. Retakes are not counted.
- Motion from text or video through the same API (text-to-motion, video-to-motion) is the agent-drivable way to get a move the library lacks. Not tested; quality on fighting moves unknown.
- Motion from video, by hand: Rokoko Vision turns one video into 3D motion. Free: 30 seconds a month with FBX export. Basic: $12 a month for 600 seconds ([Rokoko Vision](https://www.rokoko.com/products/vision)).
- Hand-polish tool: Cascadeur has physics and inbetweening aids. Free is non-commercial and exports only its own format. Indie is $19 a month with FBX and glTF export, allowed under $100,000 a year revenue ([Cascadeur plans](https://cascadeur.com/plans)). It is a desktop app; no scripting is listed on that page.
- Two ways to show it:
  - **Pre-rendered** in Blender, run headless by an agent, into the 192 x 160 cells that `view/frame_player.gd` already plays. Best for the trial: it proves the look and changes no game code.
  - **Live** in Godot: a `SubViewport` can render 3D objects inside a 2D game and hand the result to a sprite as a texture ([Godot viewports](https://docs.godotengine.org/en/stable/tutorials/rendering/viewports.html)). A `BoneAttachment3D` pins a node to a skeleton bone ([Godot class reference](https://docs.godotengine.org/en/stable/classes/class_boneattachment3d.html)). Gear swapping is then "show this mesh on that bone". Rollback is not touched: hitboxes come from move data, and the picture is view only.
- Why live for the full game: free mixing of 5 slots cannot be pre-rendered as whole pictures. Pre-rendering would need one layer per piece per frame plus depth sorting. Live rendering needs none of that.

- Where the Dead Cells evidence stops: their moves were keyed by hand, pose to pose, by a trained animator, from a hand-made model. Ours would be library motion-capture clips on AI-made meshes, cut down to held poses by an agent. Mocap is real-speed human motion; a Smash-style jab is a few exaggerated poses. Nobody has shown that step done without an animator. The trial must judge the retimed attacks, not just the walk.
- The live view must be set from the game's frame number each tick (seek, no blending, no cloth or jiggle physics), or rollback will make the picture pop.

Verdict: the only route that gives free gear with no per-piece animation work, and real motion as a starting point. Two risks, both cheap to test: the look, and whether agent-retimed mocap reads as authored fighting moves.

### E. Hybrids worth naming

- **E1. 3D motion driving the 2D puppet.** Take the 3D clips from D, project the joints to the side view, and solve the puppet's angles from them with our existing IK tool. Add route A's build fixes. Keeps today's art and all gear. Fixes timing and weight. Does not fix foreshortening or turning. This is the fallback.
- **E2. Drawn bodies with a rigged weapon.** Route B frames, with the weapon as a separate sprite placed on a hand point per frame. Gives 24 swappable weapons on drawn frames. Armour still does not show. Only if the owner drops armour-on-fighter.
- **E3. 3D poses as guides for AI redraw.** Render a sheet of 8 poses from the 3D rig and ask the image model to draw the warrior in exactly those poses. Should cut route B's drift and wrong timing. Gear still does not show. Not tested. A pixel-art-native form of the same idea: PixelLab's skeleton tool takes one 18-joint pose per frame, 3 to 15 frames, with a side view setting, for about 3 generations a move ([PixelLab MCP docs](https://api.pixellab.ai/mcp/docs)). Feed it the projected 3D joints or our own pose JSON. The docs do not promise the drawn hand lands on the given wrist point, so a weapon hand point from it is a hope to measure, not a feature.
- **E4. AI video as mocap input.** Make one clip of a move, run it through video mocap (Rokoko Vision), and retarget onto our skeleton. A way to get moves the libraries lack. Not tested on stylised or generated video. Meshy's video-to-motion API does the same job with no hand upload (see D). A 2D version, reading joints off the clip with a pose model (rtmlib) and driving the puppet, was looked at and is weak: its joint models are trained on photos, only its person finder knows cartoons ([rtmlib README](https://github.com/Tau-J/rtmlib)), and the common weights come from data sets marked non-commercial ([rtmlib issue 65](https://github.com/Tau-J/rtmlib/issues/65)). Projected 3D joints are exact and carry no such question.
- **E5. AI-layered equipment.** PixelLab has an experimental `character_equipment` tool. It draws each item as its own transparent layer for every direction and frame, so a game can swap items at run time. It has slots head, top, bottoms, shoes, shoulders, arms, hands and more, a `dress_animation` action, and skeleton-keyframe animation with 3 to 15 custom frames ([PixelLab MCP docs](https://api.pixellab.ai/mcp/docs)). It is the only AI service found that aims at our exact problem. Checked since the first draft:
  - Price: $12 a month for 2,000 generations, $24 for 5,000, $50 for 10,000; commercial use on every tier ([pricing](https://www.pixellab.ai/#checkout), needs a browser to load). Experimental tools are listed as a $24-tier benefit, so the equipment tool may need that tier.
  - There is no weapon or off-hand slot. Those stay as sprites on a hand point.
  - It only dresses a PixelLab-made character (`create_character_state` with `paperdoll_base`), not loose pictures. A side-view fighter must be made in pro mode, at most 128 px, 15 to 25 generations.
  - The price of `dress_animation` is not published; the tool has a free `estimate` flag.
  - The sums: layers per warrior are 15 x 75 x 45 = 50,625 dressed animations, which is out of reach. Layers on **one shared base body** are 75 x 45 = 3,375. At a guessed 3 generations each that is about $50; if priced like its outfit-transfer tool it is $700 or more. So this route only works if all warriors share one or two bodies and the 25 pieces a slot shrink to a few shapes plus palette swaps.
  Still unknown: whether side-view fighters animate well, and flicker between frames. Worth one cheap look, not a bet.

## 3. Tools worth a trial

Nothing here has been installed. "Install" says what it would take.

| Tool | What for | How an agent drives it | Price | Licence | Install | Route |
|---|---|---|---|---|---|---|
| **Blender**, headless, with the existing `blender-mcp` skill | Build and rig the base body, attach gear, retime clips, render pixel frames | Python scripts in background mode; MCP for scene checks | Free | Open source (not re-checked today) | Blender on this PC; skill already present | D, E1, E3 |
| **Higgsfield 3D** (Meshy image-to-3D, rigging, 678-clip animation library) | Warrior bodies, gear meshes, walk, run and fighting clips | Existing Higgsfield MCP (`generate_3d`, `animation_actions`) | Credits. 3D cost per job not quoted today. 0.5 credits left | Per Higgsfield plan (not re-read today) | None | D, E1 |
| **Meshy direct** | The same, if cheaper than Higgsfield credits | REST API on Pro and above; also text-to-motion and video-to-motion | $20 a month Pro ([pricing](https://www.meshy.ai/pricing)); credits per job in D | Paid: customer owned. Free: CC BY 4.0 | Owner makes an account and gives an API key | D, E1 |
| **Rokoko Vision** | Motion from a video for moves no library has | Web upload; export FBX. No API confirmed | Free 30 s a month; $12 a month for 600 s ([source](https://www.rokoko.com/products/vision)) | Commercial terms not stated on the page | Owner account | D, E4 |
| **Agent Sprite Forge `video2dsprite`** (installed) | Fixed-look animations; reference clips; its gates are a model for our checks | Python scripts, one JSON line out | Tool is free; video is paid per clip | MIT (its `LICENSE` file, version 0.7.0 of 2026-12-05); output rights follow the video provider | Installed; ffmpeg 9.1 is on this PC. Takes clips made elsewhere, so Higgsfield clips work. Needs a video route (API key or credits). Its Godot export is not proven in any editor; plan a small importer | C, E4 |
| **PixelLab MCP** | AI equipment layers and skeleton-keyed pixel animation | MCP server at `api.pixellab.ai/mcp` with a bearer token ([llms.txt](https://www.pixellab.ai/llms.txt)) | $12, $24 or $50 a month for 2,000, 5,000 or 10,000 generations; about 3 generations a move ([pricing](https://www.pixellab.ai/#checkout)) | Commercial use on every tier; you own outputs but may not train models on them ([terms](https://www.pixellab.ai/termsofservice)) | Owner account and token | E5, E3, B |
| **Retro Diffusion API** | Cheap pixel-art animation from a start frame | REST, prepaid balance from $5 that does not expire; hosted MCP | $0.14 a preset, $0.25 a custom action ([source](https://github.com/Retro-Diffusion/api-examples)) | You own outputs, commercial use allowed ([terms](https://retrodiffusion.ai/terms)) | Owner account and key | B |
| **SpriteCook MCP** | Pixel animation of an existing asset, palette size capped | MCP and API on every plan | Free 40 credits per 30 days; $12 a month Starter; about $0.26 a move ([source](https://www.spritecook.ai/pricing)) | Commercial use on every plan, provider terms apply; ownership not stated | Owner account | B |
| **Aseprite** command line | Batch palette clean-up, sheet packing, Lua scripts on frames | `aseprite -b --script file.lua`, `--sheet`, `--data` ([CLI docs](https://www.aseprite.org/docs/cli/)) | $19.99 ([FAQ](https://www.aseprite.org/faq/)) | EULA; your art is yours to sell | Owner buys it | all |
| **Pixelorama** | Pixel-art rotation by hand; free hand-fix editor | Command line is for exports only; rotation is a hand step | Free | MIT ([source](https://github.com/Orama-Interactive/Pixelorama)) | Download | A, E1 |
| **spriterot** | Baking each part at fixed angles with RotSprite | Command line: `--rotations`, `--from`, `--to`, `--algorithm`, `--output` | Free | MIT ([source](https://github.com/samdze/spriterot)); last change March 2023 | Unsigned Windows binary; needs the owner's OK | A, E1 |
| **PixelOver** | Bones with IK on sprites, 3D model to pixel art, pixel-art rotation, outlines, palette indexing | Desktop app only; no command line listed | $19.99 once; free trial cannot export ([source](https://pixelover.io/)) | Not stated | Owner buys it | A, D (by hand) |
| **Godot built-ins** | `SubViewport` 3D-in-2D, `BoneAttachment3D`, `Skeleton2D`, `Polygon2D` | GDScript; `godot-forge` MCP for tests and screenshots. `--headless` draws no pixels (tested here on 4.7.2: the viewport image comes back empty), so pictures need a windowed run or a Python compositor | Free | MIT | Already here | A, D |

Looked at and left out: **Spine** (paid, replaces what we have, does not fix motion), **Cascadeur** (good, but a hands-on desktop tool with no agent route found; revisit if a person joins), **Smack Studio** (a platform-fighter maker that lifts 2D sprites into 3D and exports PNG sprite sheets; $14.99 on [Steam](https://store.steampowered.com/app/1739300/Smack_Studio/); its [press page](https://smackstudio.com/press/) says it makes no claim on what you create; hand-driven Windows app with no command line and flattened frames, so it is a one-evening look test for the owner, not a pipeline), **fal.ai video** (only matters if route C is chosen), **Ludo.ai** ($420 up front for agent access), **God Mode AI** ($0.80 to $1.07 a move, [plans](https://www.godmodeai.co/plans)), **AutoSprite** (its pages say nothing on pixel art, size or licence), **DragonBones, Spriter, Rive, Moho** (weak or no Godot 4.7 path, and all need a person posing), **Kling motion control** (its guide recommends real humans and warns fast moves get cut short, [guide](https://kling.ai/quickstart/motion-control-user-guide)), **rtmlib and MediaPipe** pose readers (see E4).

## 4. Craft rules

### The checklist (for every move)

These come from the standard principles ([Twelve basic principles of animation](https://en.wikipedia.org/wiki/Twelve_basic_principles_of_animation)) and the walk-cycle poses ([Walk cycle](https://en.wikipedia.org/wiki/Walk_cycle)).

1. **Pose to pose.** Key the few poses that tell the move first. Add in-betweens only after the keys read. Dead Cells worked the same way ([source](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-)).
2. **A walk has four poses per step:** contact, down, passing, up.
3. **Anticipation.** Every attack winds up the other way first.
4. **Timing is the frame data.** Wind-up held, swing in 1 to 2 frames, hit pose held on the active frames, follow-through, recovery (`docs/PLAN.md` §2.2).
5. **Arcs.** Hands, feet and weapon tips travel on curves.
6. **Follow-through and overlap.** Crests, capes and the off-hand arrive late and settle.
7. **Slow in, slow out.** More frames at the ends of a motion, fewer in the middle.
8. **Squash and stretch, with volume kept.** Small at this size: 1 to 2 px on landings and hits.
9. **Exaggerate.** At 90 px a real-size motion disappears. Push the pose until the silhouette changes.
10. **Silhouette first.** The weapon must be outside the body shape on the hit pose.

### Checks an agent must run

The numbers are starting values for a 90 px fighter with 31 px legs. Tune them on the trial. Three already exist in `tools/art/anim_preview.py` (marked *have*).

| Move | Check | How to measure | Pass |
|---|---|---|---|
| Walk, run | Planted foot does not slide | While an ankle is within 1 px of the ground, its x must move back at exactly the move's speed | Error 1 px or less over the whole stance |
| Walk, run | Feet stay on the ground line | Lowest opaque pixel row of each grounded frame | Equal to the ground row; never below (*have*) |
| Walk, run | Stride matches speed | Stride length against speed x cycle length | Within 5% |
| Walk | Four poses exist | Hip height over the cycle | Two lows (down) and two highs (up), 2 to 4 px apart |
| Walk, run | Legs do not knot | Order of the two ankles along x | Swaps exactly twice a cycle; 11 px or more apart at contact |
| Walk | Swing foot lifts | Height of the passing foot | 3 px or more |
| Walk, run | Arms oppose legs | Side of each hand against the same-side foot | Opposite on every contact frame |
| Walk, run | Loop has no seam | Picture difference, last frame to first | No bigger than the largest step inside the cycle |
| Run | There is a flight phase | Frames with both feet 2 px or more off the ground | At least one drawn frame per step |
| Run | Body leans | Torso angle | 10 to 25 degrees forward |
| Attack | Timing equals the class file | `len`, `active`, `charge` against `art/anims/timings.json` | Exact (*have*) |
| Attack | Wind-up goes the other way | Tip motion before the first active frame against strike direction | Opposite, held 2 frames or more (tilts and smashes) |
| Attack | The swing is fast | Tip travel per frame while active | 5 px or more (*have*) |
| Attack | The drawing agrees with the hitbox | Weapon pixels against the move's hitbox on each active frame | Overlap on every active frame; tip within 6 px of the box |
| Attack | It reads | Share of weapon pixels outside the body shape on the hit pose | 60% or more |
| Attack | One clean arc | Direction of turn of the tip path through the swing | Does not flip |
| Attack | Follow-through | Frames the tip keeps going after the last active frame | 2 or more |
| Attack | Starts and ends in the idle stance | Shape overlap with the idle pose | 0.8 or more |
| Attack | Planted foot holds | Anchor foot movement through a grounded attack | 1 px or less, unless the move data moves the body |
| Every frame | Size is steady | Silhouette area against the idle | 0.72 to 1.32, the gate Sprite Forge uses |
| Every frame | Clean pixels | Colours and alpha | Only palette colours; alpha is 0 or 255; whole-pixel offsets |
| Every frame | No flicker | Pixels that change between two frames with the same pose | None outside the outline |

Then the check no number can do: watch it at game speed, at 960 x 540, next to another fighter. The owner approves the GIF.

## 5. Recommendation

**Recommended: route D, 3D rendered to pixels.** One shared skeleton, a body per warrior, gear as meshes on bones, moves from a clip library retimed to our frame data. Pre-rendered for the trial; live in a Godot `SubViewport` for the full game.

Why: it is the only route where a new armour piece costs zero animation work and every loot mix shows. It is how a one-artist team shipped the closest known case. Agents can run every step. The motion starts from real human clips instead of typed angles.

What this does not prove: that one artist was an animator who keyed every pose by hand. Our version replaces him with library clips and agent retiming, and that swap is untested. D is recommended as the route to **trial first**, not as a settled answer. The trial passes only if the owner accepts the jab and the forward smash, not just the walk.

**Fallback: E1, the same 3D motion driving a better-built 2D puppet (route A's fixes).** It keeps today's art and gear system. It reuses the clips the first trial makes, so little is lost if D's look is rejected.

If the owner decides gear need not show on the fighter, the answer changes to B with a rigged weapon (E2). That is already the plan's current text.

### Smallest trial for D: the Gladiator, walk, run, jab 1, forward smash

1. Make the body: one clean A-pose picture of the Gladiator from his reference, then image-to-3D with rigging. Gear (helmet, gladius, shield, a second helmet, a second weapon) as separate meshes on bones.
2. Take four library clips (walk, run, a short slash, a heavy swing). In Blender, make walk and run loop in place, and retime the two attacks to the short-sword timings with held poses.
3. Render headless to 192 x 160 cells with the ground point at (96, 144). No anti-aliasing. Snap to the Gladiator's palette with the voting step already in `tools/art/frames.py`. Add the outline.
4. Render the same four moves again with the second helmet and second weapon. This proves the loot swap.
5. Run section 4's checks. Make one GIF with three versions side by side: today's puppet, the drawn-frame trial (`art/previews/proto/`), and the 3D render.
6. The owner picks.

Cost: about a day of agent time. Money: 3 to 8 3D jobs and one image. The Higgsfield account has 0.5 credits, so this needs one of: a Higgsfield credit purchase (public Starter plan $19 for 270 credits); one Meshy Pro month ($20, the only way an agent can call Meshy; the trial is about 35 credits for the body, 12 for four clips, 20 to 30 a gear mesh); or a free Meshy account used by hand in its web app (100 credits, up to 10 assets a month, CC BY 4.0, fine for a trial but not for shipping). Blender is free. A zero-money first pass is also possible: a body built from plain shapes by script in Blender, which shows whether the rendered look and held poses work before any mesh is bought (untested; it still needs clips from somewhere).

### Smallest trial for the fallback (E1)

Run it only after trial D, on the same four clips. Project the 3D joints to the side view, solve the puppet's angles, add three foot views and two hand views, bake the part rotations, add the outline pass. Cost: half a day of agent time, about 5 to 10 Higgsfield credits for the extra part views, no new tools.

### Optional side look (E5)

One PixelLab test: a side-view fighter, one helmet as an equipment layer, one walk, and one jab drawn from our own poses with the skeleton tool. It needs an owner account: $12 for a month, or $24 if the experimental equipment tool is held back for that tier. It is the cheapest test on this page and the only one that could keep hand-drawn-looking pixel frames with armour layers, so add its result as a fourth strip in the trial GIF. Ask for the free price estimate of `dress_animation` first.

## 6. What was not verified

- **The first draft was written without the research findings and fact-check verdicts.** A later review pass on 2026-12-07 had three of them (AI sprite animation, video to sprites, cut-out rigs) and folded them in. The review's copy of the research was cut off partway through the cut-out rigs fact-check, so anything after that point, and any research on 3D routes, was not seen. The review re-read these pages itself: the Dead Cells article (confirmed: 50 px, one artist for a year, gear attached to the model, flicker unsolved), Meshy's API pricing, rigging and animation pages, Higgsfield's public pricing, and Pixelorama's README. Web search was used up; pages were fetched directly.
- **No tool on this page has been run on our art.** Every quality statement comes from documents. No independent test of AI pixel animation on side-view melee moves at 90 px was found by anyone.
- Higgsfield: the credit cost of a 3D job, and the licence terms of its 3D output. Its pricing tool and its public page disagree on Plus (see section 2). That tool also reported a trial ending 2026-12-10 with renewal cancelled, and that one-time credit top-ups are not available on this workspace right now. Its help centre says users own outputs and may use them commercially; the full terms were not read.
- Meshy: the Pro price, the 100-asset limit and the licence lines come from the first draft's reading and were not re-read in review. Whether its library clips stay in place, and how good its text-to-motion and video-to-motion are, is unknown.
- PixelLab: whether side-view characters animate well, the price of dressing an animation, and which tier the equipment tool needs. The equipment tool, the skeleton tool and PixMiniMax are all marked beta or experimental by its maker.
- Rokoko, PixelOver: licence or commercial terms were not on the pages read. Rokoko's prices were not re-checked in review.
- The left-out list entries for DragonBones, Spriter, Rive and Moho rest on the researcher's reading only.
- Mixamo (free clip library): its FAQ page refused the request twice (HTTP 403). Treat "free for commercial use" as unconfirmed. It has no API we know of and needs the owner's Adobe login.
- Blender: the command-line page refused the request. Background rendering by script is well known but was not re-read today.
- How Brawlhalla builds its animations (swapped drawn parts on bones) is hearsay here. Only the shared-moves fact has a source.
- Meshy's auto-rig gives the same bone names to every model rigged with the same skeleton template (checked, see D). Whether its clips carry cleanly between bodies of different build was not tested.
- Whether video mocap works on AI-generated or stylised video (E4).
- Whether AI meshes made from our small pixel stills look acceptable at 90 px. This is the main thing the trial tests.
- Every threshold in section 4 except the three marked *have* and the Sprite Forge area gate is a proposed starting value, not a measured one.
- All cost totals are estimates from list prices and guessed retake counts.

## 7. Open questions

1. **Can an agent turn mocap clips into Smash-style moves?** Library clips move at real human speed. A jab is three or four pushed poses held on our frame data. Dead Cells had an animator for this step; we do not. The D trial answers it only if the owner judges the jab and the smash.
2. **Does an AI mesh made from a 100 px pixel still look like the warrior at 90 px?** Meshy's rigging wants a clear, textured, two-legged body. A plain-shapes body built by script may be the safer start.
3. **Does the owner accept the look of 3D rendered to pixels at all?** Dead Cells itself calls its detail level disappointing and never solved flicker. If the answer is no, the only gear-keeping choices left are E1 (puppet) and E5 (PixelLab layers).
4. **Do all 15 warriors share one body shape?** D, E1 and E5 all get far cheaper if they do, and E5 does not work at all if they do not. This is a design call, not a tool call.
5. **What does PixelLab charge to dress one animation, and does it work in side view?** One free estimate call and a $12 to $24 month would answer both.
6. **Live or pre-rendered for the full game?** Live needs four `SubViewport` fighters at once on the owner's target hardware (not measured), poses set from the frame number, and a windowed Godot run for every picture check because `--headless` draws nothing. Pre-rendered layers with the body as a mask are the other choice and were not costed.
7. **Where do the clips come from if not Higgsfield?** Meshy Pro by API ($20 a month), Mixamo by hand (licence not confirmed, owner login), or text-to-motion. Other text-to-motion and video-mocap services with an API were not searched: the search allowance ran out.
8. **Which account to pay for first?** Higgsfield has 0.5 credits and its trial ends 2026-12-10. The trial needs $19 to $20 somewhere (Higgsfield Starter or Meshy Pro), plus $12 to $24 if the PixelLab side look is wanted.
