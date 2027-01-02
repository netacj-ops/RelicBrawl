# AI asset log

Every asset made with an AI tool, as PLAN §1 requires: the tool, the date, and what was changed after. Steam asks for disclosure of AI content that players see or hear, and in the US only the human-made part of an AI-assisted asset is protected by copyright, so every shipped asset still needs a real human pass.

All images below: **Higgsfield, model Nano Banana 2.1** (one image on Seedream 5.5), 1k, made 2026-12-07. Claude wrote the prompts; the owner chose the route. Prompts never named or described another game's characters. The job ids are the record: each job keeps its full prompt on Higgsfield, and `art/reference/catalog.json` lists every one.

## In the build

| Asset | Source job | What was changed | Human pass |
|---|---|---|---|
| Gladiator body, gladius, scutum (`art/parts/gladiator/`, `gladius/`, `scutum/`) | Style key, concept B `ff6c142b-a8ab-4fe7-9ac7-4fe225c5eafe` | Native 100 x 100 pixels recovered (`tools/art/depixelate.py`); colours reduced to 22 plus outline; cut into 13 parts with pivots and layers, hidden areas filled from each part's own colours (`tools/art/cut_doll.py`). No pixels drawn by hand. | Not yet: needed before shipping. Now the fallback only (the paper doll) |
| Gladiator's MVP animations, 37 moves (`art/frames/gladiator/<move>.png`, `gladiator.json`, 2026-12-08) | The 3D sample, gear set A: body `99677e19-501c-40ff-86fc-b0cc2faf9e76`, helmet `77123f64-29d4-4d45-b570-794e09fdd91d`, sword `22e98303-198a-4ca5-8872-97ba3174caf7`, shield `c384950f-ec66-46c7-b5ef-84a5a45546b8` (see "3D sample" below) | Posed by code on the trial's armature (`tools/art/model3d/make_mvp.py`, `make_anims.py`; no AI in the posing), rendered in Blender, toon-shaded and pixelled into 192 x 160 cells on the free test's palette (`tools/art/model3d/mvp_frames.py`, `render_hf.py`, `pixelize_hf.py`). 0 credits. No pixels drawn by hand. They replace the drawn run and fsmash, kept in `art/frames/_drawn_backup/` | Not yet: needed before shipping |
| Knight's whole fight art: every move, state, grab, throw and ledge strip (`art/frames/knight/*.png`, `knight.json`, 2026-12-18) | **Adobe Firefly, using Google's Gemini Nano Banana 2.1** (key drawings made by the supervisor's workers in the Knight kit, `previews/knight_free_kit/results/gpt_poses/pass4/` and `pass4_smooth/` outside the repo, `<move>_kN.png`). They replace the ChatGPT keys of the same day, none of which is left; `grab_k3` is byte for byte a file that also lies in the folder of old ChatGPT drawings, so its maker wants a check | Background and JPEG fringe cut, each key scaled by its helm's height, shrunk to one palette (each px the commonest material, then its sharpened lightness) taken from `7_knight_CLASSIC.png`, held on the move's own frames (`tools/art/keys.py`, `keys_timing.json`). No pixels drawn by hand. Since 2026-12-25 the game shows a finer cut of the same drawings, 109 % as big (0.4432 game px a texel, as the other fighters; each drawing's tint evened out, then 15 colours and a hard outline: `tools/art/atlas/fine.py`, `pixels.py`, `knight_fine.json`, `knight_cells.json`); the small strips live on in `tools/art/boxes/strips/knight/` for the hit boxes. The slash trails (`art/fx/knight/`) are cut from the same licensed pixelfx frames as the other fighters', bent onto his blade's path (`tools/art/fx/native_slash.py`) | Not yet |

## References (not in the build)

| Asset | Job(s) | What was changed |
|---|---|---|
| Style key, concept A | `4f4ac6fa-47da-47e6-9f66-01846d4685dd` | Native pixels recovered |
| Bare base body, two tries | `bc95a045-cefd-45d3-9597-e491ab8a20dd` (Nano Banana), `b70ff434-4a88-4ee7-a795-dd96f4600e03` (Seedream 5.5) | Native pixels recovered |
| 14 warriors: Ronin, Huscarl, Knight, Hoplite, Shinobi, Horse Archer, Jaguar Warrior, Medjay, Immortal, Celtic Champion, Iklwa Warrior, Varangian, Janissary, Han Swordsman | `catalog.json` entries 1 to 14 | Native pixels recovered (`art/reference/native/`) |
| Tier-2 culture armour: Rome, Japan, Norse, Europe, Greece | entries 21 to 25 | Same |
| Unique armour sets A to D | entries 31 to 34 | Same |
| Weapon sheets, 4 rarities each: short sword, katana, longsword, great axe, spear, mace | entries 41 to 46 | Same |
| Off-hand sheets: scutum, aspis, Norse round shield, heater, buckler, kite, Persian wicker shield, parrying dagger | entries 51, 52 | Same |

Not used: the first Jaguar Warrior (blocked by Higgsfield's content filter, refunded) and the first unique set A and katana sheet (drawn at half scale). The two half-scale tries are kept in `art/reference/raw/rejected/`.

## Pose reference sheets (not in the build)

**Higgsfield, model GPT Image 2.6**, 16:9, made 2026-12-07. 75 sheets, 5 per warrior (`art/reference/poses/<warrior>_<ground|air|move|flow|guard>.png`): one labelled grid of key poses each, made from that warrior's own reference image. Claude wrote the prompts (`tools/art/pose_prompts.py`); they describe our own warriors and plain fighting actions, and never name another game. Every job id is in `art/reference/catalog.json` under `poses`.

| Asset | Job(s) | What was changed |
|---|---|---|
| 75 key-pose sheets | `catalog.json` → `poses.sheets` | Nothing: downloaded as made. Used only to match poses by eye while keying the animations; never traced, cut or shipped |
| 14 bare bodies (each warrior without armour) | `catalog.json` entries 61 to 74 (Nano Banana 2.1) | Native pixels recovered; cut into `bare_<warrior>` body parts and `hair_<warrior>` (see below) |

One comparison sheet on Nano Banana 2.1 was not used (`poses.rejected`).

## Frame-by-frame trial (not in the build)

| Asset | Job(s) | What was changed |
|---|---|---|
| Gladiator run cycle and forward smash, 8 drawn frames each (`art/reference/frames_test/`) | `catalog.json` → `frames_test` (GPT Image 2.6, 2 credits, 2026-12-07) | Cut into cells and lined up for preview GIFs (`art/previews/proto/`); nothing else |

## Animations

The fighter animations (`art/anims/`) are **not AI images**: they are keyframe data on the rig, written by Claude agents with the pose sheets as visual reference and checked by `tools/art/anim_preview.py`. They move AI-made, tool-cut parts. No human has tuned them yet.

Credits on 2026-12-07: 55 for the first pass (style key 3, base body 2.5, references 49.5 after a 1.5 refund); then 21 for the 14 bare bodies, 1.5 for a Knight redo, 3.75 for pose-sheet tests and 76.25 for the pose sheets (18 at 2k, 58.25 at 1k). Then 2 for the frame-by-frame trial. About 159.5 in all; 0.5 left.

## 3D sample (2026-12-07)

The paid route-D sample (PLAN §2.4): the Gladiator's body as a textured, auto-rigged Higgsfield 3D model, and two gear sets as separate models, under a 100-credit cap (balance 3000 before, never below 2900). Claude wrote the prompts; they describe our own Gladiator in plain words and never name or trace another game's characters. Reference input for the pictures: concept A (`4f4ac6fa-47da-47e6-9f66-01846d4685dd`). Not in the build.

| Output | Model | Job id | Credits | Prompt (short) |
|---|---|---|---|---|
| `art/reference/gladiator/3d/body_front.png` (1744 x 2336) | GPT Image 2.6, high, 2k, 3:4, concept A as reference | `737d7b94-90e8-4d52-b8ad-fec40e2fa6ae` | 2 | The same man as a clean stylized-realistic 3D character render (not pixel art), front view, A-pose (arms about 40 degrees out, legs a little apart), no helmet (short dark hair, clean-shaven), no sword or shield, open empty hands; quilted cream arm guard on his right arm, diagonal leather chest strap, brown belt with bronze studs, khaki loincloth, bronze greave on his left shin, strapped sandals; plain light grey background, even light, no shadow. Accepted on the first take |
| `art/models/gladiator/body.glb` (4.7 MB) | Meshy 7 Image to 3D (`meshy_v7_image_to_3d`): textured (no PBR), triangle, target 20000, symmetry auto, `pose_mode` a-pose, auto-rigged (1.7 m), no animation; input `body_front.png` | `99677e19-501c-40ff-86fc-b0cc2faf9e76` | 44 | No text prompt (image only). Result: one mesh, 20000 triangles, one 2048 x 2048 colour texture, a 24-bone humanoid skeleton (Hips, Spine, Spine01, Spine02, neck, Head, Left/Right Shoulder, Arm, ForeArm, Hand, UpLeg, Leg, Foot, ToeBase, plus head_end, headfront), skinned. Limbs bend separately in a pose test; accepted on the first take |
| `art/reference/gladiator/3d/helmet_A.png` (1024 x 1024) | GPT Image 2.6, high, 1k, 1:1, concept A as reference | `51684025-d831-47c6-84bb-4440d561a04a` | 1.25 | Only his helmet, alone, as a clean stylized-realistic 3D game asset render (not pixel art): bronze, rounded dome, wide flat brim all round, tall fin-shaped crest front to back, full face guard of bronze grille with small round holes; empty, three-quarter view from the front-left, slightly above; plain light grey background, no shadow, no text |
| `art/reference/gladiator/3d/sword_A.png` (688 x 1024) | GPT Image 2.6, high, 1k, 2:3, concept A as reference | `3c1a35de-5613-4fb5-9b9a-9aa3e8572599` | 1.25 | Only his sword, alone, same style: short straight double-edged steel blade about a forearm long, pointed tip, small rounded bronze guard, dark wooden grip, round bronze pommel; upright, point up, three-quarter view; plain light grey background, no shadow, no text |
| `art/reference/gladiator/3d/shield_A.png` (880 x 1168) | GPT Image 2.6, high, 1k, 3:4, concept A as reference | `f38a5a73-0e47-43e2-a1cd-ef49402a67ae` | 1.25 | Only his shield, alone, same style: tall rectangular shield with rounded corners, curved like a section of a cylinder, dark red face, bronze rim all round, round bronze boss in the centre; upright, three-quarter view from the front; plain light grey background, no shadow, no text |
| `art/models/gladiator/helmet_A.glb` (1.9 MB) | SAM 3 3D Objects (`sam_3_3d`), textured GLB; input `helmet_A.png` | `77123f64-29d4-4d45-b570-794e09fdd91d` | 1 | Text hint "helmet". Result: one mesh, 26714 triangles, 1024 texture, no rig, normalised to 1 unit tall; brim, crest and grille all there (back side invented) |
| `art/models/gladiator/sword_A.glb` (1.0 MB) | SAM 3 3D Objects, textured GLB; input `sword_A.png` | `22e98303-198a-4ca5-8872-97ba3174caf7` | 1 | Text hint "sword". Result: 2386 triangles, 1024 texture, no rig |
| `art/models/gladiator/shield_A.glb` (1.4 MB) | SAM 3 3D Objects, textured GLB; input `shield_A.png` | `c384950f-ec66-46c7-b5ef-84a5a45546b8` | 1 | Text hint "shield". Result: 10484 triangles, 1024 texture, no rig; curved, rim and boss there (back invented) |
| `art/reference/gladiator/3d/helmet_B.png` (1024 x 1024) | GPT Image 2.6, high, 1k, 1:1, `helmet_A.png` as style reference | `7ebc18e5-adcb-45b4-a7ec-a4027dda15a8` | 1.25 | Style of the reference only, a different helmet: open conical iron helmet, bronze band at the base, narrow bronze ridge front to back, iron nose guard, two iron cheek guards, short iron neck guard; no brim, crest or grille; empty, three-quarter view from the front-left; plain light grey background, no shadow, no text. Accepted on the first take |
| (none: refused) | GPT Image 2.6, high, 1k, 2:3, `sword_A.png` as style reference | `8202656a-3a02-433a-aad5-d9e510094cf8` | 0 (1.25 refunded) | A one-handed bearded axe in the same style. Flagged by Higgsfield's safety filter, no picture |
| `art/reference/gladiator/3d/axe_B.png` (688 x 1024) | GPT Image 2.6, high, 1k, 2:3, `sword_A.png` as style reference | `bbc9602c-d7e5-4e2d-bb52-0489cac6b8ff` | 1.25 | Retake, reworded as a fantasy game prop: a medieval hand axe, straight light-brown wooden handle, small iron knob at the bottom, dark iron head with one blade whose lower corner sweeps down in a long curved point (bearded head), lighter polished rim; upright, head at the top; plain light grey background, no shadow, no text. Shown nearly side-on rather than three-quarter |
| `art/reference/gladiator/3d/shield_B.png` (1024 x 1024) | GPT Image 2.6, high, 1k, 1:1, `shield_A.png` as style reference | `8369b31a-d573-4302-8fc4-d1f91b43a363` | 1.25 | Style of the reference only, a different shield: round, slightly domed, eight wedges painted alternately in light honey wood and darker reddish-brown wood, thick dark iron rim, round dark iron boss; no red paint, no bronze; upright, three-quarter view; plain light grey background, no shadow, no text. Accepted on the first take |
| `art/models/gladiator/helmet_B.glb` (1.6 MB) | SAM 3 3D Objects, textured GLB; input `helmet_B.png` | `3132602b-6eb2-4e68-bc9c-ee61e5084373` | 1 | Text hint "helmet". Result: 17878 triangles, 1024 texture, no rig; cone, band, ridge, nose, cheek and neck guards there |
| `art/models/gladiator/axe_B.glb` (1.1 MB) | SAM 3 3D Objects, textured GLB; input `axe_B.png` | `e4304fa8-a811-48f4-9983-b8285058aa64` | 1 | Text hint "axe". Result: 2266 triangles, 1024 texture, no rig |
| `art/models/gladiator/shield_B.glb` (1.5 MB) | SAM 3 3D Objects, textured GLB; input `shield_B.png` | `40b4954a-f99d-4242-a216-4d44bf45886a` | 1 | Text hint "shield". Result: 8352 triangles, 1024 texture, no rig; face slightly oval (0.87 wide to 1 tall, from the picture's angle), back with an invented cross brace |

Credits for the sample: 59.5 (balance 3000 -> 2940.5): body picture 2, body model 44 (Meshy 7, textured + rigged), six gear pictures 7.5 (1.25 each; one more was refused by the safety filter and refunded), six gear models 6 (SAM 3 3D Objects, 1 each). No retakes of a 3D model were needed. The SAM 3 gear GLBs come centred on the origin and scaled so their longest side is 1 unit, front toward glTF +Z.

Renders from these models (2026-12-08), made on this PC in Blender with no Higgsfield job (0 credits): `tools/art/model3d/gladiator_hf.blend` and, in `art/previews/model3d/`, rest, walk, run, jab1 and fsmash with gear A and B (`<move>_<gear>.png`, `_x3.gif`, `_sheet.png`, `frames/`, `raw/`), `compare_<move>.gif` and `compare_rest.png`. How: `tools/art/model3d/README.md`. Then the MVP set with gear A: all 37 moves the MVP plays, in `art/previews/model3d/mvp/`, `gladiator_mvp.png`, `gladiator_mvp_attacks.gif` and `gladiator_mvp_cycles.gif`, and as the game's frames ("In the build" above).

## 3D models, other warriors (2026-12-08, stopped early)

The batch after the Gladiator sample: for each warrior a textured, auto-rigged body in an A-pose (Meshy 7) and his own gear as separate models (SAM 3 3D Objects), made from pictures by GPT Image 2.6 with his own reference pictures (`art/reference/catalog.json` job ids) as input. Recipe: `tools/art/model3d/RECIPE.md`. Claude wrote the prompts; they describe our own warriors in plain words and never name or trace another game's characters. Not in the build.

The owner approved this batch in chat ("Yes, launch it", about 01:15, cap 2,000 credits), but before the Gladiator sample had been shown moving, which PLAN §2.4 asks for first. At about 02:10 the owner said to make only what the MVP needs ("only do the ones for the MVP"), and the run was stopped. By then 11 warriors had their models; the Byzantine Varangian, Ottoman Janissary and Han Swordsman got nothing. Two jobs that finished after the stop were downloaded then (the Knight's helmet and the Iklwa's headband).

Credits: 647.5 for 11 warriors (balance 2940.5 -> 2293). Failed SAM 3 jobs were refunded and count 0 below (a job list check after the stop; the warriors' own logs had some of them at 1). Each warrior's log is also in `art/models/<warrior>/assets.json`.

| Warrior | Roster | Credits | Models |
|---|---|---|---|
| Ronin | launch (§4.1) | 50.5 | body, headgear, weapon |
| Huscarl | launch (§4.1) | 50.5 | body, headgear, weapon |
| Knight | launch (§4.1) | 87.5 | body, headgear, weapon |
| Hoplite | launch (§4.1) | 52.75 | body, headgear, offhand, weapon |
| Shinobi | later (§4.2) | 52.75 | body, headgear, offhand, weapon |
| Horse Archer | later (§4.2) | 92 | body, headgear, offhand, weapon |
| Jaguar Warrior | later (§4.2) | 53.75 | body, headgear, offhand, weapon |
| Medjay | later (§4.2) | 51.75 | body, headgear, weapon |
| Immortal | later (§4.2) | 52.75 | body, headgear, offhand, weapon |
| Celtic Champion | later (§4.2) | 50.5 | body, offhand, weapon |
| Iklwa Warrior | later (§4.2) | 52.75 | body, headgear, offhand, weapon |

### Ronin (50.5 credits)

| Output | Model | Job id | Credits | Prompt (short) |
|---|---|---|---|---|
| `art/reference/ronin/3d/body_front.png` (1744 x 2336) | gpt_image_2_6 (high, 2k, 3:4; refs warrior_ronin + bare_ronin) | `b03eb472-8c53-400e-b7b4-34a45d2ed9a3` | 2 | The same man as a clean stylized-realistic 3D character render (not pixel art), front, A-pose (arms ~40 deg out, legs a little apart, open empty hands); no helmet or face mask (black top knot, short black beard), no sword or scabbard; dark grey laced plate chest armour over a dark brown robe, laced shoulder guards, brown sleeves, iron forearm guards, light brown sash knotted at the front, laced plate skirt to mid-thigh, slate-grey trousers, iron shin guards, straw sandals; plain light grey background, even light, no shadow (1744 x 2336). Accepted on the first take: five fingers and toes, open empty hands, no weapon |
| `art/reference/ronin/3d/headgear.png` (1024 x 1024) | gpt_image_2_6 (high, 1k, 1:1; ref warrior_ronin) | `12adcfe4-c1b7-4f85-ae4a-e996db5e41b2` | 1.25 | Only his helmet as a clean stylized-realistic 3D game asset render: dark grey lacquered iron, laced with tan cords, rounded riveted bowl, flared bell-shaped neck guard of laced plates, small turned-back side flaps, crescent crest of two curved brass horns, dark iron half face mask below the eyes tied on; empty (no head), three-quarter view from the front-left, slightly above; plain light grey background, no shadow, no text (1024 x 1024). Accepted on the first take; adds two small cord tassels under the chin |
| `art/reference/ronin/3d/weapon.png` (688 x 1024) | gpt_image_2_6 (high, 1k, 2:3; ref warrior_ronin) | `6c0384c2-6569-4ef5-9e26-d30c186277fc` | 1.25 | Only his sword as a fantasy game prop, same style: Japanese-style long sword, long gently curved single-edged polished steel blade with a pale wavy edge line and angled point, small round dark iron guard, long grip wrapped in black cord in a diamond pattern, dark iron end cap; no scabbard; upright, point up, three-quarter view; plain light grey background, no shadow, no text (688 x 1024). Accepted on the first take; the blade is a little more curved than a real one |
| `art/models/ronin/body.glb` (4.6 MB) | meshy_v7_image_to_3d (textured, rigged, pose_mode a-pose, triangle, target_polycount 20000, symmetry auto, remesh, no animation; input body_front.png) | `2fc0f2e2-8e38-466e-8f0c-a3e52597890d` | 44 | No text prompt (image only): body_front.png. Result (4.9 MB): one mesh, 20000 triangles, one 2048 x 2048 texture, the 24-bone humanoid rig, 1.7 m, one-frame clip, plus the usual stray Icosphere. Limbs bend separately in an arm/thigh test and a stride test (plate skirt stays on the hips, no tearing). Accepted on the first take |
| `art/models/ronin/headgear.glb` (1.9 MB) | sam_3_3d (export_textured_glb; input headgear.png) | `6814e47e-c244-41c5-9a06-e1c79f2cd470` | 1 | Text hint "helmet". Result (2.0 MB): 28778 triangles, 1024 texture, no rig, 1 unit wide; bowl, horns, side flaps, neck guard and the face mask with its cords all there (back invented). Accepted on the first take |
| `art/models/ronin/weapon.glb` (0.9 MB) | sam_3_3d (export_textured_glb; input weapon.png) | `7330e63c-fe6d-48ca-ad54-b540a0405902` | 1 | Text hint "sword". Result (1.0 MB): 932 triangles, 1024 texture, no rig, 1 unit long; curved blade, round guard, wrapped grip, end cap. Accepted on the first take |

### Huscarl (50.5 credits)

| Output | Model | Job id | Credits | Prompt (short) |
|---|---|---|---|---|
| `art/reference/huscarl/3d/body_front.png` (1744 x 2336) | gpt_image_2_6 (high, 2k, 3:4; refs warrior_huscarl + bare_huscarl) | `290217c1-07a2-40ce-a445-3a1beef30816` | 2 | The same man as a clean stylized-realistic 3D character render (not pixel art), front, A-pose (arms ~40 deg out, legs a little apart, open empty hands); no helmet or mail hood (shaggy reddish-brown hair, full reddish-brown beard), no axe or weapon; dark slate-blue long-sleeved tunic, grey ring-mail shirt with short sleeves to mid-thigh, brown studded belt with iron buckle, loose charcoal trousers, brown leg wraps, dark brown shoes, shaggy brown fur cloak over both shoulders hanging down his back to mid-thigh (arms and mail front free), round iron brooch on his right shoulder; plain light grey background, even light, no shadow. Submitted |
| `art/reference/huscarl/3d/headgear.png` (1024 x 1024) | gpt_image_2_6 (high, 1k, 1:1; ref warrior_huscarl) | `95e0ca56-e0ac-42b0-aff1-be6c9f9e351c` | 1.25 | Only his helmet as a clean stylized-realistic 3D game asset render: rounded dark iron domed bowl, riveted brow band, spectacle-like face guard (eye rims joined to a short nose guard), grey ring-mail curtain hanging at the sides and back to shoulder level, open at the front; empty (no head), three-quarter view from the front-left, slightly above; plain light grey background, no shadow, no text. Submitted |
| (none: refused by the safety filter) | gpt_image_2_6 (high, 1k, 2:3; ref warrior_huscarl) | `04315174-7fc2-4117-ae4d-e02413cc22bd` | 0 (refunded) | Only his long axe as a fantasy game prop: long two-handed Norse axe, plain brown wooden handle, iron butt cap, broad thin crescent blade with a long lower point (bearded), polished edge; upright, slight three-quarter view; plain light grey background. Flagged by Higgsfield's safety filter, no picture; 1.25 refunded |
| `art/models/huscarl/body.glb` (5.4 MB) | meshy_v7_image_to_3d (textured, rigged, pose_mode a-pose, triangle, target_polycount 20000, symmetry auto, remesh, no animation; input body_front.png) | `584e192d-82d1-4f70-a47c-52cc2129f097` | 44 | No text prompt (image only): body_front.png. Submitted |
| `art/models/huscarl/headgear.glb` (1.8 MB) | sam_3_3d (export_textured_glb; input headgear.png) | `8ee4b3c5-cdce-417a-8797-6dc61e2f231e` | 1 | Text hint "helmet". Submitted |
| `art/reference/huscarl/3d/weapon.png` (688 x 1024) | gpt_image_2_6 (high, 1k, 2:3; ref warrior_huscarl) | `39597091-3003-48e3-bd88-836ddff26b0e` | 1.25 | Retake, reworded as a fantasy game prop and as 'the long-handled axe by the man's feet': long-handled medieval axe, straight plain light-brown wooden handle as long as a broom, small dark iron butt cap, broad thin dark iron head with one wide crescent blade whose lower corner sweeps down in a long curved point (bearded), lighter polished rim; upright, head at the top, almost side-on, turned slightly; plain light grey background, no shadow, no text. Submitted |
| `art/models/huscarl/weapon.glb` (1.1 MB) | sam_3_3d (export_textured_glb; input weapon.png) | `ffd92cd5-6ecd-4f8d-8139-8a60815fa6b6` | 1 | Text hint "axe". Submitted |

### Knight (87.5 credits)

| Output | Model | Job id | Credits | Prompt (short) |
|---|---|---|---|---|
| `art/reference/knight/3d/body_front.png` (1744 x 2336) | gpt_image_2_6 (high, 2k, 3:4; refs warrior_knight + bare_knight) | `2a243dfc-40fc-4e12-80b4-4e13f76555fa` | 2 | The same man as a clean stylized-realistic 3D character render (not pixel art), front, A-pose (arms ~40 deg out, legs a little apart, open empty hands); no helmet (own short dark brown hair, clean-shaven), no sword, scabbard or shield; mail collar, rounded steel shoulder plates, steel arm plates with round elbow plates, steel gauntlets, mail shirt under a sleeveless cream-white surcoat to mid-thigh split at the front over a mail skirt, brown leather belt, steel thigh, knee and shin plates, steel shoes; plain light grey background, even light, no shadow (1744 x 2336). Accepted on the first take: thumb and four separated fingers on each gauntlet, open empty hands, arms clear of the body, legs apart below the surcoat, no weapon |
| `art/reference/knight/3d/headgear.png` (1024 x 1024) | gpt_image_2_6 (high, 1k, 1:1; ref warrior_knight) | `ca8aa095-a11a-4e40-b2e6-2d61bdc3bb50` | 1.25 | Only his helmet as a clean stylized-realistic 3D game asset render: medieval great helm of polished grey steel, flat-topped barrel shape, horizontal eye slit split by a vertical strip, small breathing holes below, riveted seams, raised rim round the flat top; empty (no head), no mail, no plume; three-quarter view from the front-left, slightly above; plain light grey background, no shadow, no text (1024 x 1024). Accepted on the first take: 3 x 3 breathing holes, riveted bands |
| `art/reference/knight/3d/weapon.png` (688 x 1024) | gpt_image_2_6 (high, 1k, 2:3; ref warrior_knight) | `58b9bb65-d5fa-4138-a649-e570455da28e` | 1.25 | Only his sword as a fantasy game prop, same style: medieval European longsword, long straight double-edged polished steel blade with a shallow central groove and tapered point, simple straight steel cross-guard, two-hand grip wrapped in dark brown leather, round steel pommel; no scabbard; upright, point up, three-quarter view; plain light grey background, no shadow, no text (688 x 1024). Accepted on the first take; the fuller is drawn as a dark line |
| `art/models/knight/body.glb` (5.0 MB) | meshy_v7_image_to_3d (textured, rigged, pose_mode a-pose, triangle, target_polycount 20000, symmetry auto, remesh, no animation; input body_front.png) | `0668b1d2-257a-4033-ad03-b0458b267abb` | 44 | No text prompt (image only): body_front.png. Result (5.2 MB): one mesh, 20000 triangles, one 2048 x 2048 texture, the 24-bone humanoid rig, 1.7 m, one-frame clip, plus the usual stray Icosphere. Arm/thigh bend test and stride test clean: legs part, surcoat and mail skirt stay on the hips with no tearing, shoulder plates follow the arms. Accepted on the first take |
| (none: failed) | sam_3_3d (export_textured_glb; input headgear.png) | `8344a39c-760d-4b3f-97f4-aa5823d3f295` | 0 (refunded) | Text hint "helmet". Failed on the server ("Something went wrong. Please try again"); no model. Counted as spent unless the refund is confirmed |
| `art/models/knight/weapon.glb` (0.9 MB) | sam_3_3d (export_textured_glb; input weapon.png) | `3e266936-b617-4ace-9214-9c4b5b61c1be` | 1 | Text hint "sword". Result (1.0 MB): 1 unit long; straight blade with fuller ridge, straight cross-guard, brown leather grip, round pommel, thin in profile. Accepted on the first take |
| (none: failed) | sam_3_3d (export_textured_glb; input headgear.png) | `7e8ee49c-d7d1-4df1-b4f6-7c087766010f` | 0 (refunded) | Text hint "helmet", resubmitted unchanged. Failed again on the server ("Something went wrong. Please try again, or change your input files or prompt"); no model. Counted as spent unless the refund is confirmed |
| (none: failed) | sam_3_3d (export_textured_glb; input headgear.png) | `d7a4abe2-7bc3-4ed2-ae10-7b99102699da` | 0 (refunded) | Text hint "knight helmet". Failed a third time within seconds with the generic error; no model. SAM failures were refunded account-wide (transactions); counted as spent here |
| (none: failed) | sam_3_3d (export_textured_glb, detection_threshold 0.1; input headgear.png) | `979bfdf9-2722-4ce6-af62-fafc61e46f8e` | 0 (refunded) | Text hint "helmet", detection_threshold 0.1 (candidate 4a). Failed within seconds with the generic error; no model. Counted as spent |
| (none: failed) | sam_3_3d (export_textured_glb, detection_threshold 0.05; input headgear.png) | `1d83d981-7b1c-4719-8f42-e0c6f93c2084` | 0 (refunded) | Text hint "metal helmet", detection_threshold 0.05 (candidate 4b). Queued about 4 minutes, then failed with the generic error; no model. Counted as spent |
| `art/models/knight/headgear.glb` (2.5 MB) | meshy_v7_image_to_3d (textured, no rig, triangle, target_polycount 10000, symmetry auto, remesh, no animation; input headgear.png) | `3efb1875-0760-498e-9a11-bafe4b9d2f5d` | 38 | No text prompt (image only): headgear.png. The recipe's retake model, used because sam_3_3d failed five times on this picture (hints helmet / knight helmet / metal helmet, thresholds default, 0.1, 0.05). Submitted. Finished after the run was stopped; downloaded then (2.6 MB). Not yet checked by eye |

### Hoplite (52.75 credits)

| Output | Model | Job id | Credits | Prompt (short) |
|---|---|---|---|---|
| `art/reference/hoplite/3d/body_front.png` (1744 x 2336) | gpt_image_2_6 (high, 2k, 3:4; refs warrior_hoplite + bare_hoplite) | `b782a915-a946-4cf5-8a1c-01d942d371b7` | 2 | The same man as a clean stylized-realistic 3D character render (not pixel art), front, A-pose (arms ~40 deg out, legs a little apart, open empty hands); no helmet or crest (short cropped dark brown hair, clean-shaven), no spear, shield or weapon; sleeveless bronze muscled breastplate, short dark charcoal tunic, skirt of brown leather strips with bronze studs to mid-thigh, bare arms and knees, bronze greaves, brown strap sandals; plain light grey background, even light, no shadow (1744 x 2336). Accepted on the first take: face and hair match the bare reference, five toes, open empty hands (fingers together, thumbs apart), arms about 30 deg out with background between arms and body and between the legs; the dark tunic hem shows below the leather strips |
| `art/reference/hoplite/3d/headgear.png` (1024 x 1024) | gpt_image_2_6 (high, 1k, 1:1; ref warrior_hoplite) | `6ece8772-e910-4c3c-8891-86b628338d87` | 1.25 | Only his helmet as a clean stylized-realistic 3D game asset render: polished bronze, encloses head and face, rounded dome, narrow T-shaped eye and mouth opening, nose guard, long curved cheek guards, short flared neck guard; tall black horsehair crest on a low bronze holder from brow to back, tail hanging behind the neck; empty, three-quarter view from the front-left, slightly above; plain light grey background, no shadow, no text (1024 x 1024). Accepted on the first take |
| `art/reference/hoplite/3d/weapon.png` (688 x 1024) | gpt_image_2_6 (high, 1k, 2:3; ref warrior_hoplite) | `8070ba97-97ef-4213-a5b9-556c70e8b517` | 1.25 | Only his spear as a fantasy game prop, same style: long straight spear, smooth round warm brown wooden shaft, dark iron leaf-shaped head with a middle ridge on a short socket, dark leather grip band near the middle, short bronze butt spike; upright, point up, whole spear in view, three-quarter view; plain light grey background, no shadow, no text (688 x 1024). Accepted on the first take; shown nearly straight on, spear fills the height |
| `art/reference/hoplite/3d/offhand.png` (1024 x 1024) | gpt_image_2_6 (high, 1k, 1:1; ref warrior_hoplite) | `ab7c2475-2423-4d33-a5fe-3e9c32e0af0b` | 1.25 | Only his shield as a fantasy game prop, same style: large round gently domed shield, plain dark brown face with no emblem, wide flat polished bronze rim; upright, slight three-quarter view (about 30 deg), slightly above; plain light grey background, no shadow, no text (1024 x 1024). Accepted on the first take; turned nearer 45 deg than 30 (face looks oval, rim thickness shows) |
| `art/models/hoplite/body.glb` (4.4 MB) | meshy_v7_image_to_3d (textured, rigged, pose_mode a-pose, triangle, target_polycount 20000, symmetry auto, remesh, no animation; input body_front.png) | `ded9c36c-57b1-4f9c-8bb8-ebb7e5cbb8f3` | 44 | No text prompt (image only): body_front.png. Result (4.6 MB): one mesh, 20000 triangles, one 2048 x 2048 texture, the 24-bone humanoid rig, 1.7 m, one-frame clip, plus the usual stray Icosphere (left in the file; still.py skips it). Breastplate, leather strips, dark tunic hem, greaves and sandals all textured like the picture. Arm/thigh bend test and a stride test (one thigh forward, one back with the knee bent, arms lowered, both elbows bent): limbs move separately, the strip skirt stays on the hips, the breastplate keeps its shape, no tearing. Accepted on the first take |
| `art/models/hoplite/headgear.glb` (1.5 MB) | sam_3_3d (export_textured_glb; input headgear.png) | `d2bc4868-319e-42bf-8da9-5810299c9051` | 1 | Text hint "helmet". Result (1.6 MB): 15340 triangles, 1024 texture, no rig, 1 unit tall with the crest (0.44 wide, 0.71 deep), face toward glTF +Z; dome, brow band, T-shaped opening, nose and cheek guards, flared neck guard, hollow inside, black crest as a thin fin from brow to back with its tail behind the neck. Accepted on the first take |
| `art/models/hoplite/weapon.glb` (0.9 MB) | sam_3_3d (export_textured_glb; input weapon.png) | `eacfb653-d0ef-42fc-84b7-f5e3f4f8e066` | 1 | Text hint "spear". Result (0.9 MB): 1052 triangles, 1024 texture, no rig, 1 unit long along Z; iron head, socket ring, wooden shaft, leather grip band, bronze butt spike. The head came out four-sided (diamond section, the same from front and side) rather than a flat leaf, which still reads as a spearhead. Accepted on the first take |
| `art/models/hoplite/offhand.glb` (1.3 MB) | sam_3_3d (export_textured_glb; input offhand.png) | `a5148715-99f4-4ef9-992a-f0bb38ef7f55` | 1 | Text hint "shield". Result (1.4 MB): 6478 triangles, 1024 texture, no rig, 1 unit tall, 0.88 wide (slightly oval from the picture's angle; scale X by 1.14 to make it round), 0.22 deep. The domed brown outer face with the bronze rim faces glTF -Z (back); the inside, with an invented bent hand grip, faces +Z (so the still's front view shows the inside). Accepted on the first take |

### Shinobi (52.75 credits)

| Output | Model | Job id | Credits | Prompt (short) |
|---|---|---|---|---|
| `art/reference/shinobi/3d/body_front.png` (1744 x 2336) | gpt_image_2_6 (high, 2k, 3:4; refs warrior_shinobi + bare_shinobi) | `82b73025-b9cc-4c33-8983-3431cc79b2ee` | 2 | The same man as a clean stylized-realistic 3D character render (not pixel art), front, A-pose (arms ~40 deg out, legs a little apart, open empty hands); no hood or face mask (own short cropped dark brown hair, clean-shaven), no sword, fan or weapon; dark charcoal jacket with crossed collar, dark brown sleeveless vest, dark grey sash knotted at the front with olive-khaki ends, brown criss-cross forearm bracers, bare hands, baggy dark grey trousers, olive-brown shin wraps, dark grey split-toe shoes; plain light grey background, even light, no shadow. Result 1744 x 2336. Accepted on the first take: his face and short dark brown hair from the bare picture, clean-shaven; A-pose with straight arms well clear of the body, five fingers on each open empty hand, background between the legs; no hood, mask or weapon; every outfit piece there (the jacket collar came out as a high wrapped neck scarf) |
| `art/reference/shinobi/3d/headgear.png` (1024 x 1024) | gpt_image_2_6 (high, 1k, 1:1; ref warrior_shinobi) | `f6e9ad0b-41a4-4b00-98f7-887ecf630439` | 1.25 | Only his hood and face mask as a clean stylized-realistic 3D game asset render: close-fitting dark charcoal cloth hood over head and neck with a short neck drape, same-cloth mask over nose, mouth and chin, wide eye opening; empty (no head) but keeping a head's rounded shape; three-quarter view from the front-left, slightly above; plain light grey background, no shadow, no text. Result 1024 x 1024. Accepted on the first take: one dark charcoal cloth hood and mask piece holding a head's shape, wide dark eye opening, neck drape; seen from the front-right |
| `art/reference/shinobi/3d/weapon.png` (688 x 1024) | gpt_image_2_6 (high, 1k, 2:3; ref warrior_shinobi) | `4c9a5c73-f14a-4160-9709-14c96966b50d` | 1.25 | Only his short sword as a fantasy game prop, same style: straight single-edged short sword, straight polished steel blade with a pale edge line and angled point, small square dark iron guard, long grip wrapped in black cord in a diamond pattern, dark iron end cap; no scabbard; upright, point up, three-quarter view; plain light grey background, no shadow, no text. Result 688 x 1024. Accepted on the first take: straight blade with angled point, square dark iron guard, black diamond-wrapped grip, end cap; the blade is a little broader than in the pixel art |
| `art/reference/shinobi/3d/offhand.png` (1024 x 1024) | gpt_image_2_6 (high, 1k, 1:1; ref warrior_shinobi) | `f4e29447-c51c-4b8f-af25-dbe6776380a5` | 1.25 | Only his folding war fan as a fantasy game prop, same style: opened partway into a quarter-circle wedge, grey-silver pleated leaves between thin dark ribs, two thick dark brown outer guard ribs, dark iron pivot rivet; three-quarter view, slightly above; plain light grey background, no shadow, no text. Result 1024 x 1024. Accepted on the first take: fan opened into a quarter circle, grey-silver pleated leaves, thin dark ribs, thick brown outer guards, iron pivot rivet; seen almost face-on |
| `art/models/shinobi/body.glb` (4.2 MB) | meshy_v7_image_to_3d (textured, rigged, pose_mode a-pose, triangle, target_polycount 20000, symmetry auto, remesh, no animation; input body_front.png) | `a8bd3df6-3649-4da0-934a-9dba2ed148d5` | 44 | No text prompt (image only): body_front.png. Result (4.4 MB): one mesh, 20000 triangles, one 2048 x 2048 texture, the 24-bone humanoid rig, 1.7 m, one-frame clip, plus the usual stray Icosphere. Looks like the picture (face, hair, crossed collar, vest, sash with olive ends, bracers, baggy trousers, shin wraps, split-toe shoes). Arm/thigh bend test and a stride test (one thigh forward, one back, one knee and one elbow bent): limbs move apart cleanly, trousers and sash ends follow with no tearing. Accepted on the first take |
| `art/models/shinobi/headgear.glb` (1.9 MB) | sam_3_3d (export_textured_glb; input headgear.png) | `b9d7e23f-2108-433e-bc06-26153803119c` | 1 | Text hint "hood". Result (2.0 MB): 34974 triangles, 1024 texture, no rig, 1 unit tall; hood, face mask and neck drape in one piece, back invented smooth. A hollow shell: the eye opening is a real hole (rays pass through the front and hit only the inner back wall), so his own eyes can show through. Accepted on the first take |
| `art/models/shinobi/weapon.glb` (0.9 MB) | sam_3_3d (export_textured_glb; input weapon.png) | `3d2a6a52-bcd8-41d0-bda5-7432b2a1b52d` | 1 | Text hint "sword". Result (1.0 MB): 1440 triangles, 1024 texture, no rig, 1 unit long, grip down, flat of the blade to the front; straight blade with angled point, square guard, wrapped grip, end cap. Accepted on the first take |
| `art/models/shinobi/offhand.glb` (1.4 MB) | sam_3_3d (export_textured_glb; input offhand.png) | `575c5d9f-431c-41a4-bec7-5fa0e8f5b2ca` | 1 | Text hint "fan". Result (1.5 MB): 9198 triangles, 1024 texture, no rig, 1 unit wide; quarter-circle fan with pleated leaves, brown outer guards and pivot rivet (back invented dark; a little crumpled near the pivot). SAM laid it flat (face up), so it was stood upright like the other gear with one glTF node rotation (180 deg about glTF (0,1,1): face to glTF +Z, pivot down; mesh and texture untouched). Accepted on the first take |

### Horse Archer (92 credits)

| Output | Model | Job id | Credits | Prompt (short) |
|---|---|---|---|---|
| `art/reference/horse_archer/3d/body_front.png` (1744 x 2336) | gpt_image_2_6 (high, 2k, 3:4; refs warrior_horse_archer + bare_horse_archer) | `def08923-106c-442d-8360-402ce1f7e1c2` | 2 | The same man as a clean stylized-realistic 3D character render (not pixel art), front, A-pose (arms ~40 deg out, legs a little apart, open empty hands); no helmet, fur hood or neck flaps (short dark brown hair, short full beard); no sabre, scabbard, bow, quiver or bag; brown laced lamellar coat, plate skirt to above the knees split front and sides, plate shoulder guards, olive collar and padded sleeves, charcoal sash, olive-grey trousers, tall brown riding boots; plain light grey background, even light, no shadow (1744 x 2336). Accepted on the first take: open empty hands (seen edge-on, thumb apart), no weapon, his bare reference's face, hair and beard, background clear between arms, body and legs |
| `art/reference/horse_archer/3d/headgear.png` (1024 x 1024) | gpt_image_2_6 (high, 1k, 1:1; ref warrior_horse_archer) | `e23e533b-aeb1-4a33-934d-e349c6593c90` | 1.25 | Only his helmet as a clean stylized-realistic 3D game asset render: pointed conical polished steel helmet with a short top spike, thick rolled tan-brown fur brim, long padded brown leather flaps down the sides and back, open face; empty (no head), three-quarter view from the front-left, slightly above; plain light grey background, no shadow, no text (1024 x 1024). Accepted on the first take; adds riveted bands on the cone and stitched quilting on the flaps |
| `art/reference/horse_archer/3d/weapon_take1.png` (688 x 1024) | gpt_image_2_6 (high, 1k, 2:3; ref warrior_horse_archer) | `adf96758-41f2-4292-b7bd-3e3b86edf526` | 1.25 | Only his sword as a fantasy game prop, same style: curved cavalry sabre, single-edged steel blade curving gently back and widening a little to the point, small straight dark iron cross-guard, dark brown leather grip, dark iron pommel cap; no scabbard; upright, point up, three-quarter view; plain light grey background, no shadow, no text (688 x 1024). REJECTED: the blade came out S-shaped (reverse bend near the tip, a fantasy scimitar), not his gently curved sabre broadening near the tip; not used |
| `art/reference/horse_archer/3d/offhand.png` (688 x 1024) | gpt_image_2_6 (high, 1k, 2:3; ref warrior_horse_archer) | `6c70fb61-36e6-4434-86ef-cfe65d2f4cda` | 1.25 | Only his bow as a fantasy game prop, same style: short composite recurve bow, strung, brown horn-and-wood limbs with tips curving forward, darker tips, dark brown leather grip, one thin pale straight string; no arrow, hands or quiver; upright, from the side with a slight three-quarter turn, background clear between string and bow; plain light grey background, no shadow, no text (688 x 1024). Accepted on the first take: wood limbs with cream horn bands, dark curled tips, brass-ringed leather grip, string bound at both tips |
| `art/reference/horse_archer/3d/weapon.png` (688 x 1024) | gpt_image_2_6 (high, 1k, 2:3; ref warrior_horse_archer) | `4f305a09-80b3-4857-a650-271a6f6393ef` | 1.25 | Retake of the sabre picture, same settings: steppe cavalry sabre as a fantasy game prop, blade in ONE smooth even gentle curve like a shallow crescent (no S-bend, no reverse curve), edge on the convex side, last third a little broader with a clipped back edge at the point; small straight dark iron cross-guard, dark brown leather grip, dark iron pommel cap; no scabbard; upright, point up, three-quarter view; plain light grey background, no shadow, no text (688 x 1024). Accepted: one even curve, broader last third, clipped point |
| `art/models/horse_archer/body.glb` (4.6 MB) | meshy_v7_image_to_3d (textured, rigged, pose_mode a-pose, triangle, target_polycount 20000, symmetry auto, remesh, no animation; input body_front.png) | `bb1c8169-46c1-4c12-b3ae-0887f7b1611a` | 44 | No text prompt (image only): body_front.png. (submitted, waiting) |
| `art/reference/horse_archer/3d/headgear_take1_sam.glb` (1.8 MB) | sam_3_3d (export_textured_glb; input headgear.png) | `0c5380c4-e7a2-4894-bde8-b3ff634fd2ab` | 1 | Text hint "helmet". REJECTED (kept for the record, not used): SAM lifted only the riveted steel cone with its spike (0.97 x 1.0 x 0.83); the fur brim and the padded leather neck flaps, his helmet's most visible parts, are missing. Retaken with Meshy 7 (next entry) |
| `art/models/horse_archer/offhand.glb` (1.1 MB) | sam_3_3d (export_textured_glb; input offhand.png) | `2d529b13-bac9-4949-84fa-6b54f5d93e00` | 1 | Text hint "bow". (submitted, waiting) |
| `art/models/horse_archer/weapon.glb` (0.9 MB) | sam_3_3d (export_textured_glb; input weapon.png) | `dabaf780-fe51-494c-ae8f-ecfccfffac6e` | 1 | Text hint "sword". (submitted, waiting) |
| `art/models/horse_archer/headgear.glb` (4.3 MB) | meshy_v7_image_to_3d (textured, no rig, triangle, target_polycount 20000, symmetry auto, remesh, no animation; input headgear.png) | `adfdc5d5-7505-4384-bbc0-e16b9f9a9c0f` | 38 | Retake of the helmet model (the recipe's retake for a broken SAM piece), image only: headgear.png. (submitted, waiting) |

### Jaguar Warrior (53.75 credits)

| Output | Model | Job id | Credits | Prompt (short) |
|---|---|---|---|---|
| `art/reference/jaguar/3d/body_front.png` (1744 x 2336) | gpt_image_2_6 (high, 2k, 3:4; refs warrior_jaguar + bare_jaguar) | `e60d6fed-fe8e-4241-b519-d99cdc981de4` | 2 | The same man as a clean stylized-realistic 3D character render (not pixel art), front, A-pose (arms ~40 deg out, legs a little apart, open empty hands); no helmet, animal head or feathers (own short dark brown hair, short trimmed beard), no club, shield or weapon; long-sleeved golden-ochre tunic with dark brown jaguar rosette spots to mid-thigh, split at the front over a cream cloth flap to above the knees, bare knees, cream shin wrappings, brown strap sandals; plain light grey background, even light, no shadow (1744 x 2336). Accepted on the first take: five fingers, five toes, open empty hands, bare head, no weapon; adds a brown belt and brown trim on the tunic |
| `art/reference/jaguar/3d/headgear.png` (1024 x 1024) | gpt_image_2_6 (high, 1k, 1:1; ref warrior_jaguar) | `4a3903b1-3fc5-4078-bdab-89e63a11f0b6` | 1.25 | Only his helmet as a clean stylized-realistic 3D game asset render: a jaguar's head of golden-ochre spotted fur, ears, amber eyes, short muzzle, upper jaw with white fangs arching over the face opening, short spotted hood down the sides and back, tall crest of cream feathers with brown tips fanning up and back; empty (no person), three-quarter view from the front-left, slightly above; plain light grey background, no shadow, no text (1024 x 1024). Accepted on the first take: empty, open jaws with two big fangs, cream-trimmed hood, 11 feathers; seen from the front-right |
| `art/reference/jaguar/3d/weapon.png` (688 x 1024) | gpt_image_2_6 (high, 1k, 2:3; ref warrior_jaguar) | `63bd60ef-ed32-4a14-83dd-b467b5ed811a` | 1.25 | Only his war club as a fantasy game prop, same style: flat wooden club about an arm long, broad flat paddle of reddish-brown wood with small black glassy stone chips set into both long edges, leather-wrapped round grip, small round knob at the handle end; upright, handle down, three-quarter view; plain light grey background, no shadow, no text (688 x 1024). Accepted on the first take: 7 dark stone chips on each edge, wrapped grip, faceted knob; nearly front-on |
| `art/reference/jaguar/3d/offhand.png` (688 x 1024) | gpt_image_2_6 (high, 1k, 2:3; ref warrior_jaguar) | `db6140cc-743b-44de-a464-effedc6f5306` | 1.25 | Only his shield as a fantasy game prop, same style: round flat shield of tightly woven tan reeds in a basket-weave pattern, darker brown woven rim, fringe of long cream feathers with brown tips hanging from the bottom edge; front face in three-quarter view, slightly above; plain light grey background, no shadow, no text (688 x 1024). Accepted on the first take: diagonal reed weave, bound brown rim, 8 hanging feathers |
| `art/models/jaguar/body.glb` (4.6 MB) | meshy_v7_image_to_3d (textured, rigged, pose_mode a-pose, triangle, target_polycount 20000, symmetry auto, remesh, no animation; input body_front.png) | `ae1677b6-cb4e-4872-8a2f-6afe8fad7cf1` | 44 | No text prompt (image only): body_front.png. Result (4.9 MB): one mesh, 20000 triangles, one 2048 x 2048 texture, the 24-bone humanoid rig, 1.7 m, one-frame clip, plus the usual stray Icosphere; matches the picture (tunic spots, belt, cream flap, shin wraps, sandals, hair and beard). Stride test (thighs apart, a knee and an elbow bent): legs separate cleanly, the front flap and tunic skirt follow without tearing. Accepted on the first take |
| (none: failed) | sam_3_3d (export_textured_glb; input headgear.png) | `466b008a-dd0a-4d11-9bc6-f1d7690849c5` | 0 (refunded) | Text hint "helmet". FAILED within seconds ("Something went wrong"), no file; SAM 3 was failing for every agent at that moment; refunded in full (+1 at 06:46:34 UTC), so it cost nothing net |
| (none: failed) | sam_3_3d (export_textured_glb; input weapon.png) | `ac31760e-d22e-4cd0-aeaf-025674099b7c` | 0 (refunded) | Text hint "club". FAILED within seconds ("Something went wrong"), no file; SAM 3 was failing for every agent at that moment; refunded in full (+1 at 06:46:36 UTC), so it cost nothing net |
| (none: failed) | sam_3_3d (export_textured_glb; input offhand.png) | `4067ed9b-37af-40c4-893e-75ec23091317` | 0 (refunded) | Text hint "shield". FAILED within seconds ("Something went wrong"), no file; SAM 3 was failing for every agent at that moment; refunded in full (+1 at 06:46:47 UTC), so it cost nothing net |
| (none: failed) | sam_3_3d (export_textured_glb; input headgear.png) - retry 1 | `9db1129e-0874-45c2-85ab-b8083cd869e9` | 0 (refunded) | Text hint "helmet" (same as the failed job). FAILED again ("Something went wrong"), no file; refunded in full (+1 at 06:50:14 UTC), so it cost nothing net |
| (none: failed) | sam_3_3d (export_textured_glb, detection_threshold 0.1; input headgear.png) - retry 2 | `6aa019a1-0dea-46ff-b3fc-6cb17a34d131` | 0 (refunded) | Text hint "helmet", detection_threshold 0.1 (the default threshold seemed not to find a jaguar-head helmet). FAILED a third time ("Something went wrong"), no file; refunded in full (+1 at 06:55:13 UTC), so it cost nothing net |
| `art/models/jaguar/weapon.glb` (1.0 MB) | sam_3_3d (export_textured_glb, detection_threshold 0.1; input weapon.png) - retry 1 | `759f3914-17d9-4ceb-be8b-7f53f5418604` | 1 | Text hint "wooden club", detection_threshold 0.1. Result (1.0 MB): flat paddle club, 8 dark stone chips on each edge, wrapped grip, round knob, 2882 triangles, 1024 texture, no rig, 1 unit long. Accepted |
| `art/models/jaguar/offhand.glb` (1.5 MB) | sam_3_3d (export_textured_glb, detection_threshold 0.1; input offhand.png) - retry 1 | `ffafd069-7364-4f5e-a975-929e47f0c8e2` | 1 | Text hint "shield", detection_threshold 0.1. Result (1.6 MB): round woven shield, bound brown rim, 5 hanging feathers (the picture has 8), weave a little softer than the picture, 6992 triangles, 1024 texture, no rig, 1 unit tall. Accepted |
| `art/models/jaguar/headgear.glb` (2.0 MB) | sam_3_3d (export_textured_glb, detection_threshold 0.1; input headgear.png) - retry 3a | `8b41ce1d-7328-4978-aa7a-bb683bcacc4b` | 1 | Text hint "headdress", detection_threshold 0.1 ("helmet" failed three times on this picture). Result kept (2.1 MB): jaguar head with ears, eyes, fangs, open jaws, spotted hood and the whole feather crest fanned up and back, 24890 triangles, 1024 texture, no rig, 1 unit tall (back invented); hollow: open jaws about 3/4 of its depth deep, open neck, so his head fits inside |
| (not kept: no feathers) art/models/jaguar/headgear.glb | sam_3_3d (export_textured_glb, detection_threshold 0.1; input headgear.png) - retry 3b | `b9e7b9b6-d60b-4a5a-afe2-a9887235aeb8` | 1 | Text hint "jaguar head", detection_threshold 0.1 (sent with 3a, the better one is kept). Result not kept: clean jaguar head and hood but the feather crest was left out |

### Medjay (51.75 credits)

| Output | Model | Job id | Credits | Prompt (short) |
|---|---|---|---|---|
| `art/reference/medjay/3d/body_front.png` (1744 x 2336) | gpt_image_2_6 (high, 2k, 3:4; refs warrior_medjay + bare_medjay) | `11ae5866-2f2b-4267-8373-cedfba64c1d0` | 2 | The same man as a clean stylized-realistic 3D character render (not pixel art), front, A-pose (arms ~40 deg out, legs a little apart, open empty hands); no headband (own black curly locks to the jaw), clean-shaven (bare ref's beard ignored), no sword or shield; wide checkered cream/gold/brown beaded collar, checkered arm band on his right upper arm only, tan leather bracers on both forearms, brown belt with round bronze disc, cream pleated linen kilt to mid-thigh with a longer front panel, brown strap sandals; plain light grey background, even light, no shadow. (1744 x 2336). Accepted on the first take: thumb and four fingers on each open empty hand, five toes per foot, armband on the right arm only, clean-shaven |
| `art/reference/medjay/3d/weapon.png` (688 x 1024) | gpt_image_2_6 (high, 1k, 2:3; ref warrior_medjay) | `b6c1ec35-8eb0-46aa-a172-696320aa384e` | 1.25 | Only his sword as a fantasy game prop, same style: ancient Egyptian khopesh, bronze sickle-sword: short dark-brown leather-wrapped grip, small round bronze pommel, straight bronze neck, long crescent blade curving into a hook, edge on the outer curve; no scabbard; upright, grip down, three-quarter view, slightly above; plain light grey background, no shadow, no text. (688 x 1024). Accepted on the first take: bronze crescent-hook blade, straight neck, leather-wrapped grip, round pommel |
| `art/reference/medjay/3d/headgear.png` (1024 x 1024) | gpt_image_2_6 (high, 1k, 1:1; ref warrior_medjay) | `fa69fddb-5c4d-4e47-92e0-30f8ebfdfac1` | 1.25 | Only his headband, same style: closed ring of woven cloth band two fingers wide, checkered cream and golden-tan squares between thin dark brown edges; empty (no head, no mannequin), round as if worn, three-quarter view from slightly above; plain light grey background, no shadow, no text. (1024 x 1024). Accepted on the first take: closed round ring, checkered band, dark brown piping, tan inner lining |
| `art/reference/medjay/3d/offhand.png` (688 x 1024) | gpt_image_2_6 (high, 1k, 2:3; ref warrior_medjay) | `d176e620-ef7e-4130-b312-c2a86eae6a1a` | 1.25 | Only his shield as a fantasy game prop, same style: tall shield ~2.5x as tall as wide, straight sides, rounded arched top, flat bottom, slightly curved wooden board covered in dark brown cowhide with large irregular cream patches, light tan wooden rim; upright, front face in three-quarter view, slightly above; plain light grey background, no shadow, no text. (688 x 1024). Accepted on the first take: tall arched-top board, red-brown and cream cowhide, tan wooden rim (the board is flat, not curved) |
| `art/models/medjay/weapon.glb` (1.0 MB) | sam_3_3d (export_textured_glb; input weapon.png) | `72407f50-be39-4cd6-b1d4-0ca1da83c634` | 1 | Text hint "sword". Submitted |
| `art/models/medjay/headgear.glb` (1.4 MB) | sam_3_3d (export_textured_glb; input headgear.png) | `48139344-d1ed-439d-93d5-e218d42cb161` | 1 | Text hint "headband". Submitted |
| (none: failed) | sam_3_3d (export_textured_glb; input offhand.png) | `67a319d7-0865-4ba7-96c1-dbcb82114b88` | 0 (refunded) | Text hint "shield". FAILED on the server: 'Something went wrong. Please try again, or change your input files or prompt.' Retaken with the same input |
| `art/models/medjay/body.glb` (4.5 MB) | meshy_v7_image_to_3d (textured, rigged, pose_mode a-pose, triangle, target_polycount 20000, symmetry auto, remesh, no animation; input body_front.png) | `118f8a60-1a4b-4900-8eaa-7afe5172f42b` | 44 | No text prompt (image only): body_front.png. Submitted |
| (none: failed) | sam_3_3d (export_textured_glb; input offhand.png) | `fc3fad42-2882-4a24-9854-c032cbb7de4a` | 0 (refunded) | Retake of the failed shield job, same input, text hint "shield". FAILED again with the same server error |
| (none: failed) | sam_3_3d (export_textured_glb, detection_threshold 0.15; input offhand.png) | `9eb8f933-642c-4fb1-b115-176ae0d4d1b1` | 0 (refunded) | Third try at the shield: same input, text hint "shield", detection_threshold lowered to 0.15 (the two quick failures looked like the detector not finding a 'shield' in a framed hide with no boss or grip). Submitted |
| (none: failed) | sam_3_3d (export_textured_glb; input: an uploaded copy of his shield picture, media `9f725030`) | `66b219df-cef5-49d0-af02-a5795a5e2015` | 0 (refunded) | Probably the Medjay's fourth shield try, submitted just before the run was stopped; not in his assets.json. Failed |

### Immortal (52.75 credits)

| Output | Model | Job id | Credits | Prompt (short) |
|---|---|---|---|---|
| `art/reference/immortal/3d/body_front.png` (1744 x 2336) | gpt_image_2_6 (high, 2k, 3:4; refs warrior_immortal + bare_immortal) | `6f9f7fb5-3805-42c1-aded-6be6e540abd1` | 2 | The same man as a clean stylized-realistic 3D character render (not pixel art), front, A-pose (arms ~40 deg out, legs a little apart, open empty hands); no head wrap, hood or scarf (short dark curly hair, short full beard, bare neck), no spear, shield or weapon; plum-purple tunic with an ochre-gold meander pattern, long sleeves, round neckline, skirt to above the knees split at the front; sleeveless vest of olive-grey and khaki bronze scales with ochre trim; dark brown belt; ochre-brown trousers; brown mid-calf boots; plain light grey background, even light, no shadow (1744 x 2336). Accepted on the first take: arms well clear of the body, open empty hands with five fingers, legs apart below the split tunic skirt, boots a little taller than asked (to below the knee) |
| `art/reference/immortal/3d/headgear.png` (1024 x 1024) | gpt_image_2_6 (high, 1k, 1:1; ref warrior_immortal) | `be22efc9-35bf-4d18-8aae-e90215a18201` | 1.25 | Only his cloth head wrap as a clean stylized-realistic 3D game asset render: cream linen with thin brown stripes, hood wound in layered folds like a turban, face opening brows to chin, the long end wound under the chin and round the neck into a short draped collar; empty and hollow (no head, no person); three-quarter view from the front-left, slightly above; plain light grey background, no shadow, no text (1024 x 1024). Accepted on the first take: turban-like wound hood, open face hole, scarf wound round the neck into a short collar with two thin brown stripes on its hem |
| `art/reference/immortal/3d/weapon.png` (688 x 1024) | gpt_image_2_6 (high, 1k, 2:3; ref warrior_immortal) | `2eece43d-3f2b-4b65-98d7-70e4ff805e1d` | 1.25 | Only his spear as a fantasy game prop, same style: long straight warm brown polished wooden shaft, long leaf-shaped polished steel head on a short socket, a round polished bronze ball the size of a small apple capping the butt as a counterweight; upright, point up, whole spear in view, three-quarter view; plain light grey background, no shadow, no text (688 x 1024). Accepted on the first take: leaf-shaped steel head on a socket, brass collars, straight wooden shaft, bronze ball butt |
| `art/reference/immortal/3d/offhand.png` (688 x 1024) | gpt_image_2_6 (high, 1k, 2:3; ref warrior_immortal) | `43efde54-24b6-4141-ab1c-7e7e67a1d765` | 1.25 | Only his shield as a fantasy game prop, same style: tall rectangular tightly woven wicker shield, about 2.5 times as tall as wide, gently curved side to side, fine olive-khaki and dark brown checker weave, smooth golden-ochre wooden rim all round; upright, three-quarter view from the front-left, slightly above; plain light grey background, no shadow, no text (688 x 1024). Accepted on the first take: tall curved rectangle, khaki and brown basket weave, golden wooden rim; quite deeply curved |
| `art/models/immortal/body.glb` (4.6 MB) | meshy_v7_image_to_3d (textured, rigged, pose_mode a-pose, triangle, target_polycount 20000, symmetry auto, remesh, no animation; input body_front.png) | `3411ae85-cdde-43cf-b926-d604d1d7f912` | 44 | No text prompt (image only): body_front.png. Submitted |
| (none: failed) | sam_3_3d (export_textured_glb; input headgear.png) | `41313e82-3cdf-4f85-ab71-4648ba049d00` | 0 (refunded) | Text hint "hood". Failed at once with the generic error "Something went wrong"; refunded in full (transactions). Other runs' sam jobs failed the same way at the same time |
| `art/models/immortal/weapon.glb` (0.9 MB) | sam_3_3d (export_textured_glb; input weapon.png) | `991c9fbe-02dc-4513-a11e-5b1cbccf1461` | 1 | Text hint "spear". Result (0.9 MB): 1 unit long; leaf-shaped steel head on a socket, brass collars, straight wooden shaft, bronze ball butt; thin blade from the side. Accepted on the first take |
| (none: failed) | sam_3_3d (export_textured_glb; input offhand.png) | `b75b6178-534a-41ed-953a-b64cfc189c73` | 0 (refunded) | Text hint "shield". Failed at once with the generic error "Something went wrong"; refunded in full (transactions) |
| (none: failed) | sam_3_3d (export_textured_glb; input headgear.png) | `34b74282-c1b7-40c2-9454-15381d49c348` | 0 (refunded) | Text hint "hood", same settings. Failed again with the generic error; refunded |
| (none: failed) | sam_3_3d (export_textured_glb; input offhand.png) | `1dc1be87-a9ee-4301-8d6c-63d963b78eea` | 0 (refunded) | Text hint "shield", same settings. Failed again with the generic error; refunded |
| (none: failed) | sam_3_3d (export_textured_glb, detection_threshold 0.2; input headgear.png) | `1b90dfce-cf9a-4592-8e61-c6731ee74537` | 0 (refunded) | Text hint "hood", detection threshold 0.2. Failed again at once with the generic error; refunded |
| (none: failed) | sam_3_3d (export_textured_glb, detection_threshold 0.2; input offhand.png) | `efe8ee1e-9957-4d7b-8f95-d0eff587fdd3` | 0 (refunded) | Text hint "shield", detection threshold 0.2. Failed again at once with the generic error; refunded |
| `art/models/immortal/headgear.glb` (1.9 MB) | sam_3_3d (export_textured_glb, detection_threshold 0.1; input headgear.png) | `7cf82e83-03c1-48e6-98b9-00dcdb0513ba` | 1 | Text hint "headscarf", detection threshold 0.1 (try 4). Submitted |
| `art/models/immortal/offhand.glb` (1.4 MB) | sam_3_3d (export_textured_glb, detection_threshold 0.1; input offhand.png) | `84685820-06af-4a25-ab9c-3bfda3de90ab` | 1 | Text hint "wicker shield", detection threshold 0.1 (try 4). Submitted |

### Celtic Champion (50.5 credits)

| Output | Model | Job id | Credits | Prompt (short) |
|---|---|---|---|---|
| `art/reference/celtic_champion/3d/body_front.png` (1744 x 2336) | gpt_image_2_6 (high, 2k, 3:4; refs warrior_celtic_champion + bare_celtic_champion) | `19ff9865-1cbc-434c-abf7-8c8aa6bac4ca` | 2 | The same man as a clean stylized-realistic 3D character render (not pixel art), front, A-pose (arms ~40 deg out, legs a little apart, open empty hands); spiky pale cream-green hair, long drooping pale moustache; no helmet, no sword, scabbard or shield; twisted gold torc, long-sleeved grey mail shirt to the top of the thighs with brown leather wrist and hem bands, brown belt with a square woven bronze plate, brown-and-tan checked trousers, brown ankle boots; plain light grey background, even light, no shadow (1744 x 2336). Accepted on the first take: five fingers on open empty hands, no weapon, clear gaps between arms and body and between the legs; the trouser checks are a little more golden than the reference |
| `art/reference/celtic_champion/3d/weapon.png` (688 x 1024) | gpt_image_2_6 (high, 1k, 2:3; ref warrior_celtic_champion) | `157c1b9a-66f3-4079-8d61-af688bcf9551` | 1.25 | Only his sword as a fantasy game prop, same style: long straight double-edged grey iron blade about an arm long with a faint middle ridge and a rounded point, short straight bronze crossguard, dark brown leather grip, small round bronze pommel; no scabbard; upright, point up, three-quarter view; plain light grey background, no shadow, no text (688 x 1024). Accepted on the first take; shown nearly face-on, and the point is sharp rather than rounded |
| `art/reference/celtic_champion/3d/offhand.png` (688 x 1024) | gpt_image_2_6 (high, 1k, 2:3; ref warrior_celtic_champion) | `320175d8-354b-4be4-8b1c-15f333e2f667` | 1.25 | Only his shield as a fantasy game prop, same style: tall narrow oval wooden shield about twice as tall as wide, slightly curved, vertical warm-brown planks, thin light bronze rim, narrow raised light-brown spine top to bottom, round domed bronze boss in the centre; upright, three-quarter view from the front, slightly above; plain light grey background, no shadow, no text (688 x 1024). Accepted on the first take; shown face-on rather than three-quarter |
| `art/models/celtic_champion/body.glb` (6.2 MB) | meshy_v7_image_to_3d (textured, rigged, pose_mode a-pose, triangle, target_polycount 20000, symmetry auto, remesh, no animation; input body_front.png) | `1a61c791-8a5f-46ca-abb0-a09763f0da2e` | 44 | No text prompt (image only): body_front.png. Result (6.5 MB): one mesh, 20000 triangles, one 2048 x 2048 texture, the 24-bone humanoid rig, 1.7 m, one-frame clip, plus the usual stray Icosphere. Hair spikes, moustache, torc, mail shirt, belt plate, checked trousers and boots all there. Limbs bend separately in an arm/thigh test and a stride test (one thigh forward, one back, a knee and an elbow bent): the mail-shirt hem stays on the hips, no tearing. Accepted on the first take |
| `art/models/celtic_champion/weapon.glb` (0.8 MB) | sam_3_3d (export_textured_glb; input weapon.png) | `d0257927-9ae8-476a-934f-052aefdf781e` | 1 | Text hint "sword". Result (0.8 MB): 1158 triangles, 1024 texture, no rig, 1 unit long; ridged blade, straight bronze crossguard, leather grip, round pommel. Accepted on the first take |
| `art/models/celtic_champion/offhand.glb` (1.3 MB) | sam_3_3d (export_textured_glb; input offhand.png) | `54a6b187-d806-4eb6-b29a-e6495a09d31e` | 1 | Text hint "shield". Result (1.4 MB): 5982 triangles, 1024 texture, no rig, 1 unit tall, 0.43 wide; oval plank face, bronze rim, spine and domed boss, slightly curved; SAM added a hand-grip loop on the back. Accepted on the first take |

### Iklwa Warrior (52.75 credits)

| Output | Model | Job id | Credits | Prompt (short) |
|---|---|---|---|---|
| `art/reference/iklwa/3d/body_front.png` (1744 x 2336) | gpt_image_2_6 (high, 2k, 3:4; refs warrior_iklwa + bare_iklwa) | `16bef9bf-2e27-4422-8419-4ef555a0d003` | 2 | The same man as a clean stylized-realistic 3D character render (not pixel art), front, A-pose (arms ~40 deg out, legs a little apart, open empty hands); no headband (short tightly curled black hair, short black beard from the bare ref), no spear or shield; shaggy cream-white fur bands round both upper arms and below both knees, short kilt of tan and light brown fur strips on a dark leather waist cord, otherwise bare, bare feet; plain light grey background, even light, no shadow (1744 x 2336). Accepted on the first take: clean A-pose, gaps at the arms and legs, five toes each foot, open relaxed hands, no weapon; the waist cord came out as a twisted rope |
| `art/reference/iklwa/3d/headgear.png` (1024 x 1024) | gpt_image_2_6 (high, 1k, 1:1; ref warrior_iklwa) | `af42a3de-5290-4cfd-82b2-3382b1c4c5b9` | 1.25 | Only his headband as a clean stylized-realistic 3D game asset render: thick padded ring of rolled spotted fur in tan, cream and dark brown (leopard-like), short fur flap hanging at each side over the ears; empty (no head), three-quarter view, slightly above; plain light grey background, no shadow, no text (1024 x 1024). Accepted on the first take: a leopard-spotted fur ring with two hanging side flaps |
| `art/reference/iklwa/3d/weapon.png` (688 x 1024) | gpt_image_2_6 (high, 1k, 2:3; ref warrior_iklwa) | `4c7e5a90-7b2e-4eba-a798-4aa376d9c452` | 1.25 | Only his short spear as a fantasy game prop, same style: a little longer than an arm, long broad leaf-shaped polished iron blade (a third of its length) with a centre ridge, straight dark brown wooden shaft, joint bound with brown hide, rounded butt; upright, blade up, three-quarter view; plain light grey background, no shadow, no text (688 x 1024). Accepted on the first take (shown nearly face-on rather than three-quarter); passed the safety filter |
| `art/reference/iklwa/3d/offhand.png` (688 x 1024) | gpt_image_2_6 (high, 1k, 2:3; ref warrior_iklwa) | `fa3c329c-cf52-4435-a7b8-5125810cea9f` | 1.25 | Only his shield as a fantasy game prop, same style: tall narrow oval of stiff hair-on cowhide in big dark brown and cream-white patches, a vertical double row of dark hide strips woven through slits down the middle, a wooden stick down the back sticking out above (with a small wrapped fur tuft) and below; upright, three-quarter view from the front; plain light grey background, no shadow, no text (688 x 1024). Accepted on the first take (shown face-on rather than three-quarter; strips in two groups of six, rim laced) |
| `art/models/iklwa/body.glb` (5.1 MB) | meshy_v7_image_to_3d (textured, rigged, pose_mode a-pose, triangle, target_polycount 20000, symmetry auto, remesh, no animation; input body_front.png) | `f3cf86d7-d541-48a9-a08a-f71bd6b600e9` | 44 | No text prompt (image only): body_front.png. (submitted, result pending) |
| (none: failed) | sam_3_3d (export_textured_glb; input headgear.png) | `531af242-773a-428f-95db-58fe5d424513` | 0 (refunded) | Text hint "headband". Failed after about 5 s with "Something went wrong"; the 1 credit was refunded (transactions). Resubmitted unchanged |
| `art/models/iklwa/weapon.glb` (0.9 MB) | sam_3_3d (export_textured_glb; input weapon.png) | `a93db136-f123-4b77-8615-f3496f5014dd` | 1 | Text hint "spear". (submitted, result pending) |
| (none: failed) | sam_3_3d (export_textured_glb; input offhand.png) | `53352820-b483-4ae5-af37-ece4eae1a82d` | 0 (refunded) | Text hint "shield". Failed after about 5 s with "Something went wrong"; the 1 credit was refunded (transactions). Resubmitted unchanged |
| (none: failed) | sam_3_3d (export_textured_glb; input headgear.png) | `56903b44-c8b2-483a-bbd8-e11b436dcd4e` | 0 (refunded) | Text hint "headband" (resubmission of the failed 531af242). Failed again within seconds ("Something went wrong"); refunded |
| (none: failed) | sam_3_3d (export_textured_glb; input offhand.png) | `926fff4e-9174-4586-8c2a-7a968a922206` | 0 (refunded) | Text hint "shield" (resubmission of the failed 53352820). Failed again within seconds ("Something went wrong"); refunded |
| `art/models/iklwa/headgear.glb` (1.6 MB) | sam_3_3d (export_textured_glb, detection_threshold 0.2; input headgear.png) | `eba7df43-de0f-451f-b895-37769dd38313` | 1 | Text hint "headband", detection threshold lowered to 0.2 after two fast failures. (submitted, result pending). Finished after the run was stopped; downloaded then. Not yet checked by eye |
| `art/models/iklwa/offhand.glb` (1.4 MB) | sam_3_3d (export_textured_glb, detection_threshold 0.2; input offhand.png) | `2dea1338-082f-4b3c-885e-12ed6b02db54` | 1 | Text hint "shield", detection threshold lowered to 0.2 after two fast failures. (submitted, result pending) |

## Hit and impact effects (art/fx/, 2026-12-09)

The owner: "use the pixle vfx skill for the hits and stuff". Skill: agent-sprite-forge generate2dsprite, its FX route B (an image sheet, then `generate2dsprite.py process` and `hibit_fx.py pixelize`). Its own image route (Grok CLI) was out of credits and pixelfx is not installed, so the eight 2x2 sheets were made on **Higgsfield, model gpt_image_2_6** (the default), 1:1, 0.75 credits each, 6 credits in all (balance 2293 before). Claude wrote the prompts (`art/previews/fx/prompts/`); they describe plain effect shapes and colours and name no game. Sheets and manifest: `tools/art/fx/build_fx.py`. Not wired into the game yet.

| Effect | Job id |
|---|---|
| hit_weak | `5529d23a-93d2-44d6-8a3c-94ec53f37096` |
| hit_medium | `eee627ca-e175-4133-93ce-0d93ae6562a3` |
| hit_strong | `6d7a6678-f133-488b-a76a-4a928e7aef5a` |
| shield_ring | `baf8a75a-6b5f-485b-a545-e23757e3c1a5` |
| clank | `f56172da-63fc-4ad4-bf95-e467c47821db` |
| ko_burst (replaced on 2026-12-23, see "The new knockouts") | `867cbce0-be76-4776-9317-295922682355` |
| land_dust | `4bcfa77c-c29b-424f-b8da-4d574e762ab5` |
| dash_dust | `9f4268f7-465a-4ca5-8b11-a384c392ef1c` |

## The swamp stage (art/stages/swamp/, 2026-12-09)

The owner: "use higs to create the first map for the game it should be a swamp". Three pictures on **Higgsfield, model gpt_image_2_6**, 16:9, 0.75 credits each, 2.25 in all (balance 2284.75 after). Claude wrote the prompts; they describe a swamp with sunk arena ruins and two stone platform pieces, and name no game. The owner then dropped the thin platforms ("also no more platforms"), so the beam picture is unused. `tools/art/stages/build_swamp.py` resizes and palettes them and fits the platforms to core/stage.gd. A sample only so far; not in the game.

| Picture | Job id |
|---|---|
| background | `62103196-61a1-4c44-963b-ae212a2c3d51` |
| main platform (stone slab) | `c2da48a0-cd40-44e3-94d2-1a927ae84dc8` |
| thin platform (stone beam) | `00c861e4-2bda-4f4b-9a9c-f57c329dc97f` |

Main-platform options (the owner: "make sure the base platform is cooler looking"), same model and price, 2.25 credits more:

| Option | Job id |
|---|---|
| A, carved gladiator frieze with lion-head corners | `0e547f3b-bc28-4585-9265-05442862184e` |
| B, root-bound slab with glowing mushrooms | `d37c4217-ee9b-4dc7-ac1c-531ef5df605e` |
| C, bronze-banded lintel with a shield emblem, columns and chains under it | `5a18cac2-86f7-4474-a5d4-a87ca54cca1c` |

The owner picked option B. Parallax layers, same model and price, 4 pictures, 3 credits (one near-layer picture came back unkeyable and was redone):

| Picture | Job id |
|---|---|
| far (sky, mist, ruins, water) | `8b61f532-987f-4f3e-a084-8e05443992ac` |
| mid (row of cypress trees) | `d43d32ff-9fea-45f2-b7fd-29e5eed484ea` |
| near (two framing trees), unused: no keyable background | `5e864e44-156a-4a41-be32-9c2fee90b5bf` |
| near, redone | `2a98e08a-b24b-4b3f-9672-0b9407a703d9` |

In the stage: far.png, mid.png (recoloured grey-teal by the script), near.png (darkened), main.png (option B) and main_glow.png (its lit pixels). mist.png and fireflies0/1.png are drawn by `tools/art/stages/build_swamp.py`, no image model. The first background, the plain slab, the beam and options A and C are unused. Swamp stage total: 10 pictures, 7.5 credits.

## Five more stages, sample (2026-12-09)

The owner: "also make 5 more maps with higs". One background and one main-platform picture each, gpt_image_2_6, 16:9, 0.75 credits each, 7.5 credits. Raw pictures: `art/previews/stages/<name>/raw/`. Sample only so far (`tools/art/stages/build_stages.py`); nothing is in `art/stages/` yet.

| Stage | Background job | Platform job |
|---|---|---|
| colosseum | `9bbdde1c-523a-4ae3-94d4-017c33f79dc8` | `9e9b86ec-b9aa-4ddc-b4f1-81fb5259ed75` |
| fjord | `ac616374-5725-4f3d-8441-1679d1711163` | `36eb8cee-ed4e-414d-8c9d-6c5f482f3004` |
| temple | `4cce9018-4229-4db2-8623-d26b04eb4ffb` | `76c9f166-2d0d-4233-9ac8-02bc7e8108e1` |
| castle | `88e39f98-f4cf-4ec7-af06-44a79e48f9da` | `213ae860-2a7e-400e-9482-f2f3495bf0f6` |
| pyramid | `b36992d3-52f8-43cd-9ccc-92550c230fa7` | `cfd32c08-c85b-4e45-a788-80fe36376f9e` |

The owner: "Yes, with both fixes" (a darker Temple background, done in the script with no new picture; a Castle platform away from the Gladiator's reds and golds). Six more pictures, same model and price, 4.5 credits:

| Picture | Job id |
|---|---|
| castle platform, black lacquer, teal and silver (the red one is kept as `slab_red.png`, unused) | `00642570-d926-4db4-9471-3f1b32d61918` |
| colosseum near layer | `a31d3f21-050f-4f37-b33b-8f60dec9437c` |
| fjord near layer | `b68c7cbd-9cde-4b02-aacc-8051a8e64090` |
| temple near layer | `b436d36c-6989-450f-ba83-94b92554be74` |
| castle near layer | `71f8a487-c08c-4a3b-85c3-02bf95b8eab4` |
| pyramid near layer | `4617e35f-f1a8-43b0-bf6b-51754d90d475` |

In the game's folders now: `art/stages/{colosseum,fjord,temple,castle,pyramid}/` (far.png, near.png, main.png, thumb.png, stage.json; the particle tile in each is drawn by `tools/art/stages/build_stages.py`, no image model). Five stages total: 16 pictures, 12 credits. All six stages: 26 pictures, 19.5 credits.

## Ledge catch effect (2026-12-09)

The owner: "yes to both" (a ledge-catch drawing and a hand effect). One 2x2 sheet, gpt_image_2_6, 1:1, 0.75 credits, job `afeabaaa-6126-462d-8fc4-4eee5a279863`: a small star flash with impact lines and two dust puffs. Same route as the other effects (`generate2dsprite.py process`, `hibit_fx.py pixelize --target-px 28 --colors 4 --anchor center`), then greyscale in `tools/art/fx/build_fx.py` -> `art/fx/ledge_catch.png`. The catch drawing itself is posed and rendered from the 3D model, no image model.

## Title screen and UI, style board (art/ui/, 2026-12-09)

The game's new name, Bloodlines: The Tempest. **Higgsfield, model GPT Image 2.6**, 16:9, 0.75 credits each, 6 images, **4.5 credits** (balance before: 1,613.25). Claude wrote the prompts; the owner approved Higgsfield credits for the UI ("make custom art from higs"). Prompts name only generic historical warriors and parts; no other game is named. Downloaded as made into `art/ui/raw/`; `tools/art/ui/style_board.py` cuts the magenta and black backgrounds, scales to the game's 480 x 270 and composes the board `art/ui/board/style_board.png` (and `title.gif`). Not in the build yet: waiting for the owner's OK on the style.

| Asset | Job | Use on the board |
|---|---|---|
| Key art: four warriors on a storm cliff (`keyart_cliff.png`) | `b2656348-0abf-40ea-afaa-74b06746b411` | Title backdrop |
| Key art: ruined arena under a tempest (`keyart_arena.png`) | `4dbaa753-8891-45cb-93ce-22696531c8ce` | Menu backdrop, dimmed and blurred |
| Logo A: gold letters, sword and lightning (`logo_a.png`) | `0cb0f016-594e-43b9-86d7-4ffd7f5461d2` | Small logo on the menu |
| Logo B: iron and crimson letters, storm cloud, ribbon (`logo_b.png`) | `5dd9b4b3-620c-4ad1-83af-6f3d175aaea3` | Title logo |
| UI kit: 3 button states, panel frame, ribbon, 8 icons (`kit.png`) | `b39d331d-204e-4c89-b28d-faade65798ad` | Buttons, menu panel, banners, icons |
| HUD kit: 4 player damage cards, stage frame, nameplate (`hud.png`) | `a8f54a2f-aa02-4475-866a-323f5df89960` | Damage cards, stage preview frame and name |

The board's fonts are stand-ins: Georgia Bold and Impact (Windows fonts, not ours to ship) and VT323 (SIL OFL, may ship). Human pass: not yet.

### UI pixel effects (2026-12-09)

The owner, relayed by the supervisor: "make sure the UI is animated with pixle effects use the skill i have". Same route as the hit effects: agent-sprite-forge generate2dsprite FX route B. Sheets were made on **Higgsfield, GPT Image 2.6**, 0.75 credits each, 4 sheets, **3 credits**. Then `generate2dsprite.py process` (sheet mode, magenta key) and `hibit_fx.py pixelize`, indexed to the UI palettes in `art/ui/palettes/` (storm, ember, bronze, 5 colours each). Results are in `art/ui/fx/`. Motion sample: `tools/art/ui/motion_sample.py` makes `art/ui/board/title_motion.gif` and `menu_motion.gif`. The screen wipe is code (a 4 x 4 dither), not AI.

| Effect | Job | Drawings, size |
|---|---|---|
| lightning (strike through the logo) | `a9b4e3fa-a1f4-4773-b325-e949ffa52904` | 6, 70 x 102 |
| ember (drifting on the title) | `a0ab3cb1-c074-452c-b624-ca86d6bef7c5` | 4, 9 x 9 |
| glint (focused button, PRESS START) | `76ed2778-e582-466c-be77-da10dc029d24` | 4, 28 x 28 |
| burst (confirm) | `64284f87-efb5-4adf-ad28-48f1cb8c9d46` | 4, 112 x 59 |

UI total so far: 7.5 credits.

### Style board v2: title card and menu background, three directions (2026-12-09)

The owner on the first board, relayed by the supervisor: "also the title card and all the ui backround images are cheesey and not a nice matching art style". The first board's key art, logos and kit (above) are set aside. New pictures: **Higgsfield, GPT Image 2.6**, 16:9, with the stages' own pictures as references (`art/stages/colosseum/far.png`, `art/stages/castle/far.png`) and a Gladiator idle frame for direction B. 0.75 credits each, 6 images, **4.5 credits**. They are cut to 960 x 540 at 1 art px per screen px with a 64-colour palette and no dithering, like the stages (`tools/art/ui/board_v2.py`). The name is plain spaced type, no AI logo. Raw files: `art/ui/raw/v2/`. Board: `art/ui/board/style_board_v2.png`.

| Picture | Job |
|---|---|
| A title: the arena floor in the rain | `a2535cef-05cf-4a8e-95a6-719f281ab13c` |
| A menu: a passage under the stands | `c0127ddf-d1cc-43ef-a708-6f64dd4a1914` |
| B title: Gladiator and samurai on a causeway | `42576fd1-ec89-4d26-931b-be83193fc07a` |
| B menu: the empty causeway | `5717bb33-87fe-447e-bacc-2eee20c25b2d` |
| C title: a valley where the eras meet | `3793ed2c-7302-4a8d-923a-22e907dd966a` |
| C menu: a standing stone on a hillside | `e8b8a199-aedb-49d3-94d8-e17fb7a29721` |

UI total so far: 12 credits.

### Direction B, polished: title and menu with motion (2026-12-09)

The owner picked B: "two warriors one causeway looks suer good but enhance its feel and polish i want it to feel even more like our game". One new picture: the B title plate with its two drawn figures removed, **Higgsfield GPT Image 2.6**, job `387855b0-6d69-40ce-b978-68130b6af867`, 0.75 credits (`art/ui/raw/v2/b_plate.png`). The two warriors on it are the game's own idle animations (`art/frames/gladiator`, `art/frames/ronin`) at game scale and timing, not drawn figures. The motion effects are **pixelfx** (third-party, MIT, code-drawn, no AI; credits in `art/ui/fx/pixelfx_CREDITS.txt`), rendered with agent-sprite-forge `fx_pixelfx.py` and recoloured to the UI palettes:
- weather/rain: its falling streaks, tiled at 1:1
- weather/fog: one bank over the sea
- weather/storm: only its bolt, far off and dimmed, with the sky lit behind it
- impacts/hit-spark: on focus
- impacts/parry: on confirm
- transitions/blinds: between screens

The composition is `tools/art/ui/title_b.py`; its GIFs and stills are in `art/ui/board/b/` (GIFs not in git). UI total so far: 12.75 credits.

### Fonts (2026-12-09)

The owner: "yes u can get fonts". Two fonts, both SIL Open Font License 1.1, downloaded from the official google/fonts repository. Not AI.
- **Cinzel** (`art/ui/fonts/cinzel/Cinzel.ttf`, licence `OFL.txt` beside it): Roman inscription capitals, for the name and headings.
- **Alegreya** (`art/ui/fonts/alegreya/Alegreya.ttf`, licence `OFL.txt` beside it): a book serif that reads well small, for menus and body text.

## Stages in the owner's chosen look: sample (2026-12-09)

The owner: "also i want the newmaps to look like that with that semi 3d stage look that it had make that causeway one a new map too". On the B title card: "this is th eperspective and feel i want the maps to have". And: "the 2d guy on the 3d ish platform is nice looking it gives depth". Sample first: a new causeway stage and the colosseum restyled. **Higgsfield GPT Image 2.6**, with the B plate (`387855b0-…`) and the old colosseum far (`art/stages/colosseum/far.png`) as references. 4 images at 0.75 credits each, **3 credits**. Raw files go to `art/previews/stages_v2/raw/` (git-ignored, like the other stages' raws). The build script is `tools/art/stages/build_stages_v2.py`. Mist and rain tiles are pixelfx frames, not AI.

| Picture | Job |
|---|---|
| Causeway far: the sea and sky, distant broken piers | `1511b4d8-af1e-4218-beac-e49d476a92a0` |
| Causeway main: one bridge span, three arches | `56ccb064-9981-42f7-98e6-acfd8c69d0b2` |
| Colosseum far: the arena wall across a misty plain | `be05ff42-ad7c-4bea-8379-96c8d6f93ef5` |
| Colosseum main: a raised travertine dais | `9ca4e259-95fd-47eb-b023-7ed4e9dd248f` |

Credits so far: UI 12.75, stages 3.

### Stage sample, second pass (2026-12-09)

The owner on the sample: "yes but make causeway like bridge of elden", then "and make the rest like that also it should be from inside the colosseum". This is inspiration for mood and scale only: a grand, ancient bridge, deep misty depth, ruins in the haze, pale gold-grey light. Nothing is copied from that game. The colosseum is now seen from the arena floor. **Higgsfield GPT Image 2.6**, with the B plate (`387855b0-…`) as the style reference. 4 images at 0.75 credits each, **3 credits**. The first-pass raws moved to `art/previews/stages_v2/raw/old/`. The causeway's particle layer is now drifting ash (the colosseum's embers, greyed) instead of rain.

| Picture | Job |
|---|---|
| Causeway far: a tall gothic bridge over a misty chasm, ruined watchtower and fortress in the haze | `2d3a9ac5-5abe-44e0-8f17-242b064bfedc` |
| Causeway main: a bridge section, balustrade stumps, two tall arches going down | `5d16a5c9-e2e9-404e-b3c5-35f0ff92100d` |
| Colosseum far: inside the arena, tiers and a broken upper ring | `057d87aa-3189-43ac-85a5-ecb70ce974f6` |
| Colosseum main: a travertine dais on the arena sand | `56729950-0c63-4f88-8940-97fb32f2f99e` |

Then the owner: "the map should look lie the tittle card u made and like elden it should go all the way to the edge of the screen". Asked about the edges, they chose a solid floor all the way across. One more picture, a continuous bridge, **0.75 credits**, job `58f93642-6c44-4bb9-aa33-bc75319e1e44`. It is **unused**: it came back on a dark background, not magenta, so it can't be keyed (`raw/old/causeway_main_dark_unused.png`). Instead the full-width deck repeats one arch-and-pier unit of the causeway main above (`5d16a5c9-…`), with no new art.

Credits so far: UI 12.75, stages 6.75.

### Stages: the other four (2026-12-09)

The owner said "alright" to the causeway and the inside-the-arena colosseum. The other four are done in one batch, as the supervisor asked: fjord, temple, castle and pyramid, each in the same look (grand, ancient, misty depth, pale gold-grey light) and each keeping its own place. **Higgsfield GPT Image 2.6**. The far plates use the new causeway far (`2d3a9ac5-…`) as their style reference; the platforms use the causeway main (`5d16a5c9-…`). 8 images at 0.75 credits each, **6 credits**. The particle tiles (snow, sand, petals, rain) are the stages' existing ones.

| Picture | Job |
|---|---|
| Fjord far: snowy cliffs, a ruined longhall and runestone in the mist | `dc813c3b-1407-443a-a6eb-eadfc8d5759f` |
| Fjord main: frosted granite with a rune band and icicles | `383767e9-ed21-4225-8970-e0ef7204ea00` |
| Temple far: colossal columns, a pylon gate, a seated statue | `aa5ba593-9b7a-41a5-93df-ed8cc370ca14` |
| Temple main: sandstone with a hieroglyph band and a winged sun | `bd52ad9c-c579-495c-acb2-d00af753bbdc` |
| Castle far: a tiered keep on great walls in the mist, pale moon | `40f36975-c88a-45c4-befa-bc8ccf7a7a90` |
| Castle main: castle-wall stones under a wooden beam | `aae79431-65b9-4ff4-9fb3-3e2ebd758ed3` |
| Pyramid far: a stepped serpent pyramid over a misty jungle | `add942c6-2735-4390-b0ed-cd969e471380` |
| Pyramid main: mossy limestone with a feathered-serpent band | `5a752374-079e-4256-bc09-3e413b7698b4` |

Credits so far: UI 12.75, stages 12.75.

### Stages: remade as whole paintings (2026-12-09)

On the causeway, the owner pointed at the B title card: "it should look just like this", and said it meant the causeway only. So the causeway stage is now the B title plate itself (`387855b0-…`, figures removed), raised 37 px so its deck meets the floor line. No new image.

On the pyramid: "also this looks wrong use gis for the maps", then "remake all maps". Each of the other five is now one Higgsfield painting with its platform inside it. Each was painted over a guide (that stage's far + main, uploaded) in the B title plate's style. The build script finds the small shift the painter added and lines the deck back up with the floor line. The mist band is gone, and the pyramid's blocky rain is now the finer pixelfx rain. **Higgsfield GPT Image 2.6**, 5 images at 0.75 credits each, **3.75 credits**. Guide uploads: colosseum `a1e448f9-…`, fjord `cb7fc9a3-…`, temple `8bdbf9ae-…`, castle `8c994ab9-…`, pyramid `0475f2e8-…`.

| Painting | Job |
|---|---|
| Colosseum | `58199f1d-e114-4be7-820f-85d06f76b989` |
| Fjord | `c2f07ab3-772b-440d-8019-698409c4561f` |
| Temple | `4380e7aa-9c7e-480a-bb14-5ea9351c0d11` |
| Castle | `48936f2a-0f76-47c9-9cd8-17fd68a02264` |
| Pyramid | `05744f7f-a10f-44df-acf7-8f2171e9c241` |

Credits so far: UI 12.75, stages 16.5.

### Stages: each its own weather (2026-12-09)

Asked whether every map should share one sky, the owner said: "its own weather". The other five are repainted from the same uploaded guides. Each painting above serves as the style reference, with its own light:
- colosseum: warm late-afternoon dust
- fjord: cold blue-grey with snow
- temple: hot pale gold with blown sand
- castle: a moonlit night with blossom drift
- pyramid: a wet green-grey downpour

The causeway stays the title-card scene, as the owner asked. The dusk paintings moved to `raw/old/*_scene_dusk.png`. **Higgsfield GPT Image 2.6**, 5 images at 0.75 credits each, **3.75 credits**.

| Painting | Job |
|---|---|
| Colosseum, late afternoon | `afda2032-1987-4102-8beb-55812b33adc0` |
| Fjord, snow | `839cc4ae-4883-4c96-bf94-9264ea827518` |
| Temple, desert glare | `54f796b9-0701-4b2e-8e34-c4c700306f32` |
| Castle, moonlit night | `f5cdca0d-c733-4c47-88c4-db47f827e74a` |
| Pyramid, downpour | `3e23d084-ff17-4823-934e-5a7699b43832` |

Then the owner, on the f530239 dusk paintings: "those look perfect". So the dusk paintings are back (`raw/scene` files restored from `raw/old/*_scene_dusk.png`), and the weather set is kept unused in `raw/old/*_scene_weather.png`. The temple's sand and the castle's petals drew as dash marks across the sky. They are now pixelfx: weather/cherry-blossoms for the petals, and weather/snow recoloured to sand with its big flakes dropped. No new images.

Then, shown both, the owner said "they look so good" about the per-map weather set, and the supervisor confirmed the latest word wins. So the weather paintings (`afda2032-…` and the others above) are the final stages, with the pixelfx sand and petals carried over. The sand grains are darkened to read against the temple's pale sky. No new images.

Credits so far: UI 12.75, stages 20.25.
## The Ronin as one whole model (2026-12-09)

The owner, on the first Ronin sample: "why is the helmate a seprate objaect it makes it look bad" and "no make the models not have items that need to be placed like that just make a whole samuri so it look right". He approved "Yes, up to 50" (balance 2266.75) for one picture and one model. On seeing that realistic model he asked "can higs not made the modls in our style?", and on credits for a second picture and model in the game's style (balance 2220.75): "as many as u need". Claude wrote the prompts; they describe our own warrior in plain words and name no game and no person. Each job is also in `art/models/ronin/assets.json`.

| Output | Model | Job id | Credits | Note |
|---|---|---|---|---|
| `art/reference/ronin/3d/whole_front.png` | gpt_image_2_6 (high, 2k, 3:4; refs body_front, headgear, warrior_ronin) | `ad21901c-65f9-482d-b93e-40bc56941fc5` | 2 | The body_front man wearing his helmet and mask as one piece, fists closed, A-pose. Realistic style |
| `art/models/ronin/whole.glb` (5.0 MB) | meshy_v7_image_to_3d (recipe settings; input whole_front.png) | `dc52460f-e970-4fd8-8ff8-2129f829d65c` | 44 | One-piece realistic samurai, 20000 triangles, rigged. Not used: its fine lacing turns to specks at sprite size and its head is small |
| `art/reference/ronin/3d/game_front.png` | gpt_image_2_6 (high, 2k, 3:4; refs whole_front, warrior_ronin) | `76043d6c-52f1-44d4-9841-c6f6945cd822` | 2 | The same samurai drawn in the game's style: chunky, flat colours, a few broad plate bands. Checked shrunk to game size before the model was paid for |
| `art/models/ronin/body_game.glb` (4.1 MB) | meshy_v7_image_to_3d (recipe settings; input game_front.png) | `42e7bfc6-ba6d-4d84-bbfe-dcd436133544` | 44 | One-piece game-style samurai, 20000 triangles, rigged. The body the build uses |

Credits: 92 (balance 2266.75 -> 2174.75). `body.glb` and `headgear.glb` from 2026-12-08 are no longer used for him; `weapon.glb` still is.

## Ronin look bake-off (2026-12-09)

The owner rejected the game-style model too ("the Ronin character looks terrible ... You inflated his 3D model ... it doesn't look like a samurai"; credits: "spend as many as u need"). Three routes were tried on one pose each beside the reference sprite (`art/previews/model3d/ronin/ronin_bakeoff.png`; the files are in `art/reference/ronin/bakeoff/`). Claude wrote the prompts; they name no game and no person.

| Route | Model | Job ids | Credits |
|---|---|---|---|
| A: the image model redraws a render of our posed 3D rig in the reference sprite's style (a lunge twice, an idle) | gpt_image_2_6 (high, 1k, 1:1) | `acd89fbb-fd09-4204-abc4-f3ad362f1686`, `c108a38f-fba3-438c-a4e4-cc4dfa6cb066`, `3fe49743-0cd5-43e3-9f44-176009e1954d` | 3.75 |
| B: one image-to-video clip of the reference sprite | seedance_2_5 (5 s) | `7d0bdaf1-2fbe-4ec8-936b-0334dc961125` | 35 |
| C: the lean realistic model (`whole.glb`) with the reference sprite's palette | none (our own render) | | 0 |

Credits: 38.75 (balance 2174.75 -> 2136). The Ronin's total on 2026-12-09: 130.75.

## Ronin video-to-sprite sample (2026-12-09)

The owner picked the route: "Video to sprites sounds good". One image-to-video clip per action from `art/reference/native/warrior_ronin.png`, cut back onto the sprite's own pixel grid and colours with the agent-sprite-forge `pixel_motion.py` tools (prepare, frames). The idle is that tool's breathing pair and cost nothing. Sample: `art/previews/video2d/ronin/ronin_video_sample.gif`.

| Clip | Model | Job id | Credits |
|---|---|---|---|
| Forward smash | seedance_2_5 (6 s) | `a3376d0f-2748-4b84-90bc-04d3d4f2404c` | 42 |
| Run | seedance_2_5 (6 s) | `74320a42-d68e-4a15-beb3-20c675e59108` | 42 |

Credits: 84 (balance 2136 -> 2052). The Ronin's total on 2026-12-09: 214.75.

## Ronin forward smash, redrawn poses (2026-12-09)

After seeing the bake-off and the video sample the owner picked the image route: "this one looks the best" (of the row where the image model redraws each pose). Eleven key poses of the forward smash were rendered from the 3D rig (`tools/art/model3d/anims_ronin/fsmash.json`, drawings 0, 2, 5, 9, 11, 12, 13, 24, 34, 38, 42) and redrawn by gpt_image_2_6 (high, 1k, 1:1) with the reference sprite as the character and style. Drawings and their game-size cut-outs: `art/reference/ronin/fsmash_a/`. Sample: `art/previews/image2d/ronin/ronin_fsmash_sample.gif`.

Job ids, in drawing order: `681cf396-c629-41ff-851c-c8dad8674265`, `42d95d76-5f55-490b-a7d0-e5034257100b`, `b42ca9f5-85c5-4732-90fa-f0baa0cb4445`, `754f4f54-3433-4383-ade9-7d722be24bbd`, `97832e0e-abf9-46ad-8500-e809e9fcb02d`, `fff174a0-c7cb-45b0-8857-02a7964df2ea`, `f2626b2d-5ba3-47a4-9932-481ef1d141c7`, `6a6c33ec-3f19-44b1-9e2a-ddd1eaf2ac47`, `22ffa40f-835c-4309-97e5-7f9cc7c57f8b`, `8183416a-3d6e-4334-9ef4-5f12c62cf43b`, `792b9ce1-026b-4327-9ca6-279faedced51`.

Credits: 13.75 (11 x 1.25; balance 2052 -> 2038.25). The Ronin's total on 2026-12-09: 228.5.

## Ronin idle, run and jab, redrawn poses (2026-12-09)

The owner's answer to "Is this forward smash good enough to make idle, run and jab the same way?": "yes". Seventeen poses rendered from the 3D rig and redrawn by gpt_image_2_6 (high, 1k, 1:1) as before; pose pictures, drawings and game-size cells are in `art/reference/ronin/idle_a/`, `run_a_v1/` (the first run, rejected), `jab1_a/` (made by `tools/art/model3d/redraw.py`). Sample of the four moves: `art/previews/image2d/ronin/ronin_sample.gif`.

| Move | Drawings | Job ids |
|---|---|---|
| idle | 0, 2, 4 | `2a1b13dd-765e-45aa-88bf-bbc5c18a1d27`, `b339fc62-a2d7-488c-8c19-e85160ea664f`, `4409ce31-8d18-44ff-a3e3-6a580b1ceee8` |
| run | 0, 2, 4, 6, 8, 10, 12 | `03424d83-ba6c-45da-acbe-50f28a9d5a59`, `e291a377-6623-4a4f-82c9-b1142eff31d8`, `c792b2f3-b790-473e-8ec2-de8576bec0fb`, `4d7cecd9-a83a-4114-88e5-1e7794ff7c85`, `73fe7f7b-accf-4a04-8a19-a51992da6a4a`, `94775f52-469c-4af3-b0a7-f9a24b63fcde`, `022e7ce7-67c8-41a6-9df0-91d31d520056` |
| jab1 | 0, 2, 4, 5, 8, 12, 16 | `c3f298ba-0b56-40f0-ae86-d16445c4776a`, `41884a54-6abc-4a2a-bf23-9255f2068187`, `f4950b08-b8c9-4b80-b497-8078e88a8de6`, `fa01eb01-57da-45ad-96ca-3ef9f8a74f8e`, `148de8df-208a-450b-9c74-3f5bb815ce07`, `fbbc0818-e099-4e1a-9e5b-4b98b9402466`, `beb3b0fc-29f5-45dd-94f0-de66bace3d52` |

Credits: 21.25 (17 x 1.25; balance 2038.25 -> 2017). The Ronin's total on 2026-12-09: 249.75.

## Ronin run, second version (2026-12-09)

The owner on the four-move sample: "it all looks good ecept the run". The first run (14-frame cycle, 7 drawings) strobed, so the rig's run became a 20-frame cycle with longer steps and a deeper lean (`fighters/ronin_anims.py`), and ten poses (0, 2, ... 18) were redrawn with two changes to the prompt: each says which leg is forward, and the approved idle drawing is a third reference for size and look. Files: `art/reference/ronin/run_a/`; the first run is kept in `run_a_v1/`.

Job ids, in drawing order: `e65d5d67-e50d-4bae-934a-f572b2cde08c`, `07a982ed-aabb-4732-88b0-26fb38235d06`, `26db04b6-cb21-4292-891b-98aec08e7256`, `9b9a34d4-8e16-4e67-9762-043668569e79`, `12688a34-3ec0-49f3-b09f-0157f82d6d88`, `f4b977a5-0f61-406d-83a9-93ee82932948`, `65b9804e-859e-4201-b2f4-6a0d831544e9`, `4001c488-29c3-48a2-8de8-b0ec5023fa2e`, `79a7b58f-85c2-4089-9eec-bb6516382d6c`, `0b92c6ee-1c0b-451d-82db-51db3f8d1d2e`.

Credits: 12.5 (10 x 1.25; balance 2017 -> 2004.5). The Ronin's total on 2026-12-09: 262.25.

The owner on the second run: "it looks good do a little better with the walk". No new drawings: the run's cells are now sized to the rig's exact height (`redraw.py cells ... height`), which removed a size pop of up to 9 px between drawings. 0 credits.

## Ronin run, legs retake and longer sword (2026-12-10)

The owner: "Redraw the legs". Run drawings 0, 8, 10 and 18 had the back leg kicked out straight where the rig tucks it; they were redrawn with the leg positions spelled out limb by limb. The replaced takes are in `art/reference/ronin/run_a/old/`. Job ids, in drawing order: `6edd2688-3976-4dcb-aaf7-ac37b89fd58d`, `9ae8f1c6-bf90-4c6a-8e83-3859827619c1`, `4ca0b827-92a9-48ef-a7e4-c093c83eaf3f`, `b3210aae-572e-448a-8a2c-c1a23c7f7efa`.

The owner, same day: "make his sword slightly longer", "he needs more range". No drawings: `redraw.py cells ... blade=1.15` copies the sword's outer end further out, on every cell of idle, run, jab1 and fsmash. The hitboxes must follow when the moveset is built.

Credits: 5 (4 x 1.25; balance 2004.5 -> 1999.5). The Ronin's total so far: 267.25.

## Ronin full animation set (2026-12-10)

The owner: "Yes, build the set", "as many as u need", "ok do what you were doing but you need to reveiw every pose to look right", "reference how a samurai might attack for  the directional poses". The supervisor relayed "Credits approved".

276 drawings, one per rig pose of the 44 moves that were not in the sample (all 48 animation names are now covered), made the same way as the sample: `gpt_image_2_6`, high, 1k, 1:1, with three references (the pose picture, the owner's reference sprite, the approved idle drawing). Every job id is in `art/models/ronin/assets.json` with the file it made.

What went wrong first, so the next fighter does not pay for it: the first 37 drawings (two takes of the bair and dtilt frames, two single tests, one repeat) came back in the right style but in one stock stance per move. Cause: the prompt described the move ("a low kneeling sword cut"), and the image model follows the words over the pose picture. Fix: the prompt names the move in three or four neutral words and then states this frame's own sword direction, hand count and stance, computed from the rig's render data (the blade's two end points in `<move>_A.json`). After that the drawings followed their poses. Two more frames were retaken (dtilt 02, double_jump 07). The last standing frame of roll_f, roll_b and getup_roll_b is the same pose as getup_roll_f's, so one drawing serves all four.

Credits: 386.25 (309 jobs x 1.25: 276 kept, 33 replaced takes; balance 1999.5 -> 1613.25). The Ronin's total so far: 653.5.

### Ronin full set: every job (from art/models/ronin/assets.json)

| Job id | Model | Credits | File | What |
|---|---|---|---|---|
| c56ebe67-386f-4de7-a9f1-ff3699636085 | gpt_image_2_6 | 1.25 | `(replaced take of bair drawing 01, not kept)` | Full set: bair drawing 01 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| bc9d5569-5a20-4396-8b34-407b9085f77b | gpt_image_2_6 | 1.25 | `(replaced take of bair drawing 02, not kept)` | Full set: bair drawing 02 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| 165a0ab2-63b7-4410-a401-10ae4285c536 | gpt_image_2_6 | 1.25 | `(replaced take of bair drawing 03, not kept)` | Full set: bair drawing 03 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| 7d6534e1-7fd5-459f-87c6-9d8645582fd3 | gpt_image_2_6 | 1.25 | `(replaced take of bair drawing 04, not kept)` | Full set: bair drawing 04 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| 2da4ff25-2dad-4f5a-9d64-1bd6e223e9d1 | gpt_image_2_6 | 1.25 | `(replaced take of bair drawing 05, not kept)` | Full set: bair drawing 05 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| 54552c57-ecf2-4a3c-bd52-67b1660b9aae | gpt_image_2_6 | 1.25 | `(replaced take of bair drawing 06, not kept)` | Full set: bair drawing 06 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| 354eed78-faac-4484-91e4-73964bb2cef7 | gpt_image_2_6 | 1.25 | `(replaced take of bair drawing 07, not kept)` | Full set: bair drawing 07 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| a9af4b10-c1fe-4d1a-949e-10476db72bac | gpt_image_2_6 | 1.25 | `(replaced take of dtilt drawing 01, not kept)` | Full set: dtilt drawing 01 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| 7f6be952-fad2-4776-8dc7-3f769e5a2978 | gpt_image_2_6 | 1.25 | `(replaced take of dtilt drawing 02, not kept)` | Full set: dtilt drawing 02 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| a0898cd2-bfc8-45cb-9052-ee788795c485 | gpt_image_2_6 | 1.25 | `(replaced take of dtilt drawing 03, not kept)` | Full set: dtilt drawing 03 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| 347c7e70-5528-497e-a30f-2c09e8a7de10 | gpt_image_2_6 | 1.25 | `(replaced take of dtilt drawing 04, not kept)` | Full set: dtilt drawing 04 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| 22c28523-650e-4098-b98b-03f3aaa61f88 | gpt_image_2_6 | 1.25 | `(replaced take of dtilt drawing 05, not kept)` | Full set: dtilt drawing 05 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| 2b2464b1-ecd9-4aee-9210-77d94923ceec | gpt_image_2_6 | 1.25 | `(replaced take of bair drawing 01, not kept)` | Full set: bair drawing 01 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| f84124a9-5fe6-467e-aa84-6e27d0b21a79 | gpt_image_2_6 | 1.25 | `(replaced take of bair drawing 02, not kept)` | Full set: bair drawing 02 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| 846c8007-cde3-47b8-b48f-b6d2a3197ef0 | gpt_image_2_6 | 1.25 | `(replaced take of bair drawing 03, not kept)` | Full set: bair drawing 03 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| 11cca73f-3cab-4f62-a2bc-a3d76e3fd8f5 | gpt_image_2_6 | 1.25 | `(replaced take of bair drawing 04, not kept)` | Full set: bair drawing 04 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| fd1fad35-abe1-46f7-ba8e-cc73dbf1d0c1 | gpt_image_2_6 | 1.25 | `(replaced take of bair drawing 05, not kept)` | Full set: bair drawing 05 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| 2fef82fa-31a8-4bbf-bbd1-522194ca8c09 | gpt_image_2_6 | 1.25 | `(replaced take of bair drawing 06, not kept)` | Full set: bair drawing 06 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| 67b5ffcd-0fbb-40d3-80d2-16d7f3bd942e | gpt_image_2_6 | 1.25 | `(replaced take of bair drawing 07, not kept)` | Full set: bair drawing 07 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| 64dbdfcb-c77d-4a93-8969-056c389f81f2 | gpt_image_2_6 | 1.25 | `(replaced take of dtilt drawing 01, not kept)` | Full set: dtilt drawing 01 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| 6d09e83a-7e24-4494-b59d-f37cf8f8186f | gpt_image_2_6 | 1.25 | `(replaced take of dtilt drawing 02, not kept)` | Full set: dtilt drawing 02 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| f8563e68-0747-4104-9ff3-adf4195f4638 | gpt_image_2_6 | 1.25 | `(replaced take of dtilt drawing 03, not kept)` | Full set: dtilt drawing 03 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| 6c3e63bb-6db4-4974-bcf0-f6129baf1b2b | gpt_image_2_6 | 1.25 | `(replaced take of dtilt drawing 04, not kept)` | Full set: dtilt drawing 04 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| a454bdab-9446-463c-a728-b314555270ca | gpt_image_2_6 | 1.25 | `(replaced take of dtilt drawing 05, not kept)` | Full set: dtilt drawing 05 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| a4c31bc7-a423-4577-905f-e6bab55a9055 | gpt_image_2_6 | 1.25 | `(replaced take of bair drawing 03, not kept)` | Full set: bair drawing 03 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| 29c9903b-c765-419c-836e-41a29f73d563 | gpt_image_2_6 | 1.25 | `art/reference/ronin/bair_a/draw_03.png` | Full set: bair drawing 03 |
| a7d8d239-fc91-414d-b901-ce46737faf33 | gpt_image_2_6 | 1.25 | `(replaced take of bair drawing 01, not kept)` | Full set: bair drawing 01 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| 7104db3c-8af5-4285-8e9c-b99513ce1c0a | gpt_image_2_6 | 1.25 | `art/reference/ronin/bair_a/draw_02.png` | Full set: bair drawing 02 |
| 350d5b39-f1d4-4a8f-905d-fff3aec636fb | gpt_image_2_6 | 1.25 | `art/reference/ronin/bair_a/draw_04.png` | Full set: bair drawing 04 |
| 0a83b37a-346c-42dc-9e8e-6d67a4bb413e | gpt_image_2_6 | 1.25 | `art/reference/ronin/bair_a/draw_05.png` | Full set: bair drawing 05 |
| 2dbcbd3e-d161-4e1f-884c-416e4540659c | gpt_image_2_6 | 1.25 | `(replaced take of bair drawing 06, not kept)` | Full set: bair drawing 06 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| fb8679e0-e3b2-47fa-96d7-10623dc710e9 | gpt_image_2_6 | 1.25 | `(replaced take of bair drawing 07, not kept)` | Full set: bair drawing 07 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| d258708e-d9a6-4ce0-8d74-b4dd80dbac40 | gpt_image_2_6 | 1.25 | `(replaced take of dtilt drawing 01, not kept)` | Full set: dtilt drawing 01 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| 5f36dd82-162b-412f-bd93-a3c1ba89f9ce | gpt_image_2_6 | 1.25 | `(replaced take of dtilt drawing 02, not kept)` | Full set: dtilt drawing 02 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| 74839001-3bd8-40b1-aeb8-fbe425f8a0de | gpt_image_2_6 | 1.25 | `(replaced take of dtilt drawing 03, not kept)` | Full set: dtilt drawing 03 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| caf4b0e0-1bdb-48c8-827b-93d9f9fecb90 | gpt_image_2_6 | 1.25 | `(replaced take of dtilt drawing 04, not kept)` | Full set: dtilt drawing 04 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| 2ba7de01-46f8-4b45-b3b3-a60edd71f13a | gpt_image_2_6 | 1.25 | `art/reference/ronin/dtilt_a/draw_05.png` | Full set: dtilt drawing 05 |
| cdee99b7-888f-40e4-92a5-1f50afd2bf8e | gpt_image_2_6 | 1.25 | `art/reference/ronin/bair_a/draw_01.png` | Full set: bair drawing 01 |
| 703cc399-725e-445e-a475-17ea1f584616 | gpt_image_2_6 | 1.25 | `art/reference/ronin/bair_a/draw_06.png` | Full set: bair drawing 06 |
| 4471d249-bf20-451b-8e9d-a8472077468b | gpt_image_2_6 | 1.25 | `art/reference/ronin/bair_a/draw_07.png` | Full set: bair drawing 07 |
| 94ebbf79-272c-4410-8c4a-f8b27e2c5479 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dtilt_a/draw_01.png` | Full set: dtilt drawing 01 |
| 85922b92-d8c9-40d8-807b-71ebc5419a36 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dtilt_a/draw_03.png` | Full set: dtilt drawing 03 |
| 090ae248-5674-4258-b484-ef7a54cc9494 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dtilt_a/draw_04.png` | Full set: dtilt drawing 04 |
| a9bc5917-6342-4a3b-a25a-30faf6bf4216 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dtilt_a/draw_06.png` | Full set: dtilt drawing 06 |
| 2a922f61-989b-4efe-950d-286b25e7175a | gpt_image_2_6 | 1.25 | `art/reference/ronin/dtilt_a/draw_07.png` | Full set: dtilt drawing 07 |
| 489ddb02-9016-4bc0-b0a1-58ba1d1013a5 | gpt_image_2_6 | 1.25 | `art/reference/ronin/ftilt_a/draw_01.png` | Full set: ftilt drawing 01 |
| 036be0ed-0616-4457-afca-6b7c8cc6f04e | gpt_image_2_6 | 1.25 | `art/reference/ronin/ftilt_a/draw_02.png` | Full set: ftilt drawing 02 |
| e60eec4b-c1cd-4fdb-b1cd-249d257798d9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/ftilt_a/draw_03.png` | Full set: ftilt drawing 03 |
| 991ecfa8-fc27-40b0-af56-2309a1f7dfd6 | gpt_image_2_6 | 1.25 | `art/reference/ronin/ftilt_a/draw_04.png` | Full set: ftilt drawing 04 |
| 33879da0-e31e-43cb-9981-bc2d85ff6c72 | gpt_image_2_6 | 1.25 | `art/reference/ronin/ftilt_a/draw_05.png` | Full set: ftilt drawing 05 |
| a5bf9239-f936-4a95-bc38-9b1252ec1c70 | gpt_image_2_6 | 1.25 | `art/reference/ronin/ftilt_a/draw_06.png` | Full set: ftilt drawing 06 |
| 9ef96660-ff63-4b7b-b599-29989783de99 | gpt_image_2_6 | 1.25 | `art/reference/ronin/ftilt_a/draw_07.png` | Full set: ftilt drawing 07 |
| 65f3d7f9-ce40-4d83-a0e2-6cb29812379d | gpt_image_2_6 | 1.25 | `art/reference/ronin/ftilt_a/draw_08.png` | Full set: ftilt drawing 08 |
| 115b7034-24dd-41c2-9fb2-02d331b88f66 | gpt_image_2_6 | 1.25 | `art/reference/ronin/utilt_a/draw_01.png` | Full set: utilt drawing 01 |
| 2e4d982d-1df6-4730-9e6f-b3eff54fecae | gpt_image_2_6 | 1.25 | `art/reference/ronin/utilt_a/draw_02.png` | Full set: utilt drawing 02 |
| 446f64d6-9574-4864-ab4b-9e9ceca34f2a | gpt_image_2_6 | 1.25 | `art/reference/ronin/utilt_a/draw_03.png` | Full set: utilt drawing 03 |
| 93e774ad-b37b-43e0-8f1b-9eea62d687b7 | gpt_image_2_6 | 1.25 | `art/reference/ronin/utilt_a/draw_04.png` | Full set: utilt drawing 04 |
| fca8b8fa-b53c-470f-aa5a-84d56e7251f2 | gpt_image_2_6 | 1.25 | `art/reference/ronin/utilt_a/draw_05.png` | Full set: utilt drawing 05 |
| 35db7671-8a00-40b7-84a6-6b1e9ce912ea | gpt_image_2_6 | 1.25 | `art/reference/ronin/utilt_a/draw_06.png` | Full set: utilt drawing 06 |
| 74fec04d-1649-4584-a45f-3a6d8b9696c4 | gpt_image_2_6 | 1.25 | `art/reference/ronin/utilt_a/draw_07.png` | Full set: utilt drawing 07 |
| 804a91f4-0782-4059-bd83-6d11da6b75ce | gpt_image_2_6 | 1.25 | `art/reference/ronin/utilt_a/draw_08.png` | Full set: utilt drawing 08 |
| a8b17b55-d076-419b-b215-48a21d883b3b | gpt_image_2_6 | 1.25 | `art/reference/ronin/jab2_a/draw_01.png` | Full set: jab2 drawing 01 |
| a4c493b2-053f-43a3-8b37-89576927cea8 | gpt_image_2_6 | 1.25 | `art/reference/ronin/jab2_a/draw_02.png` | Full set: jab2 drawing 02 |
| 44aa571f-0072-4c2e-b218-96fdd509a29d | gpt_image_2_6 | 1.25 | `art/reference/ronin/jab2_a/draw_03.png` | Full set: jab2 drawing 03 |
| 9dd7b3ef-9780-4977-a5c3-d5407f51598e | gpt_image_2_6 | 1.25 | `art/reference/ronin/jab2_a/draw_04.png` | Full set: jab2 drawing 04 |
| b51b0813-c91b-44b5-9369-18398f27e5b6 | gpt_image_2_6 | 1.25 | `art/reference/ronin/jab2_a/draw_05.png` | Full set: jab2 drawing 05 |
| d89c2e4d-0c8e-461c-9d32-019194821f43 | gpt_image_2_6 | 1.25 | `art/reference/ronin/jab2_a/draw_06.png` | Full set: jab2 drawing 06 |
| 2427f183-b1e5-49e4-b10c-8e26ae0f53b9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/jab2_a/draw_07.png` | Full set: jab2 drawing 07 |
| 2f4d4378-be84-45b5-a88c-563771e63e82 | gpt_image_2_6 | 1.25 | `art/reference/ronin/jab3_a/draw_01.png` | Full set: jab3 drawing 01 |
| c9c85bd6-01f2-4476-b983-4121798a6c2f | gpt_image_2_6 | 1.25 | `art/reference/ronin/jab3_a/draw_02.png` | Full set: jab3 drawing 02 |
| f9ec40b2-20a5-4680-8b12-a89fc43fa467 | gpt_image_2_6 | 1.25 | `art/reference/ronin/jab3_a/draw_03.png` | Full set: jab3 drawing 03 |
| e49bbb14-96ce-4537-a32d-150aa77ebc3b | gpt_image_2_6 | 1.25 | `art/reference/ronin/jab3_a/draw_04.png` | Full set: jab3 drawing 04 |
| 744e7665-f7de-4c78-9217-cf4ab0edab91 | gpt_image_2_6 | 1.25 | `art/reference/ronin/jab3_a/draw_05.png` | Full set: jab3 drawing 05 |
| 573c8b50-4251-45ef-a852-297de51f9bca | gpt_image_2_6 | 1.25 | `art/reference/ronin/jab3_a/draw_06.png` | Full set: jab3 drawing 06 |
| e6204a68-7ea3-4779-a337-67f7abb91a9c | gpt_image_2_6 | 1.25 | `art/reference/ronin/jab3_a/draw_07.png` | Full set: jab3 drawing 07 |
| 23501fcf-843c-4028-9045-70c43dbc21f9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/jab3_a/draw_08.png` | Full set: jab3 drawing 08 |
| f86d3226-ba06-42e0-bea6-016839237e45 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dash_attack_a/draw_00.png` | Full set: dash_attack drawing 00 |
| f2dff39a-53f1-47bd-8b9d-af9347a82c1f | gpt_image_2_6 | 1.25 | `art/reference/ronin/dash_attack_a/draw_01.png` | Full set: dash_attack drawing 01 |
| d9d7c678-36a3-4848-bbc4-9c9f2dc1a016 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dash_attack_a/draw_02.png` | Full set: dash_attack drawing 02 |
| dc310c15-7277-453f-82cd-16de6a010ba9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dash_attack_a/draw_03.png` | Full set: dash_attack drawing 03 |
| 91d2731c-77cf-4668-9c12-cd4d70c772f5 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dash_attack_a/draw_04.png` | Full set: dash_attack drawing 04 |
| f65e8442-b43c-4cdd-9fa2-2885a6960ea8 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dash_attack_a/draw_05.png` | Full set: dash_attack drawing 05 |
| 3c6e8308-f17d-4d70-857d-385062576688 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dash_attack_a/draw_06.png` | Full set: dash_attack drawing 06 |
| 43fcf52a-21e3-4948-9439-3631f81ab19e | gpt_image_2_6 | 1.25 | `art/reference/ronin/dash_attack_a/draw_07.png` | Full set: dash_attack drawing 07 |
| 3e1ce792-96ac-4bb3-b808-f8c56f0dd809 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dash_attack_a/draw_08.png` | Full set: dash_attack drawing 08 |
| 24530c44-1f78-4da6-91e2-2a08f8074987 | gpt_image_2_6 | 1.25 | `art/reference/ronin/usmash_a/draw_01.png` | Full set: usmash drawing 01 |
| 042703ed-9412-412b-902c-7de8cb43f902 | gpt_image_2_6 | 1.25 | `art/reference/ronin/usmash_a/draw_02.png` | Full set: usmash drawing 02 |
| 59563ec0-620f-4dd6-9891-8f77e2ad8da7 | gpt_image_2_6 | 1.25 | `art/reference/ronin/usmash_a/draw_03.png` | Full set: usmash drawing 03 |
| 52e793fc-0bac-44c5-b99f-3caededf88a1 | gpt_image_2_6 | 1.25 | `art/reference/ronin/usmash_a/draw_04.png` | Full set: usmash drawing 04 |
| 82382b67-c6cc-4a0d-8ea7-d384adac3738 | gpt_image_2_6 | 1.25 | `art/reference/ronin/usmash_a/draw_05.png` | Full set: usmash drawing 05 |
| cad96980-f52c-4fb5-b138-1d05a18bc36e | gpt_image_2_6 | 1.25 | `art/reference/ronin/usmash_a/draw_06.png` | Full set: usmash drawing 06 |
| ead118e3-1a7d-4b71-a013-4ee57cc85c17 | gpt_image_2_6 | 1.25 | `art/reference/ronin/usmash_a/draw_07.png` | Full set: usmash drawing 07 |
| f9ebb97d-9139-47a6-8fbc-c84405c91113 | gpt_image_2_6 | 1.25 | `art/reference/ronin/usmash_a/draw_08.png` | Full set: usmash drawing 08 |
| 505b677c-c92c-4382-a5d5-846083a888a5 | gpt_image_2_6 | 1.25 | `art/reference/ronin/usmash_a/draw_09.png` | Full set: usmash drawing 09 |
| a29c1ef0-a860-47d0-9def-a3ddc6341205 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dsmash_a/draw_01.png` | Full set: dsmash drawing 01 |
| fdb01c90-c40c-4573-b90f-98449461e731 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dsmash_a/draw_02.png` | Full set: dsmash drawing 02 |
| 6d795b60-ae56-467d-b6b8-a8570c52a804 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dsmash_a/draw_03.png` | Full set: dsmash drawing 03 |
| 367e2ace-7cf1-4756-861c-dafc7cb77ccc | gpt_image_2_6 | 1.25 | `art/reference/ronin/dsmash_a/draw_04.png` | Full set: dsmash drawing 04 |
| 915555ea-fe6a-4a38-9448-7508d14307a2 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dsmash_a/draw_05.png` | Full set: dsmash drawing 05 |
| bf628bb4-69a0-4afe-9339-f8486661a0e7 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dsmash_a/draw_06.png` | Full set: dsmash drawing 06 |
| 93a592f7-3186-405a-82f4-5fdcd463ab04 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dsmash_a/draw_07.png` | Full set: dsmash drawing 07 |
| 56d71180-93da-4cb9-930e-9c13b48fac5b | gpt_image_2_6 | 1.25 | `art/reference/ronin/dsmash_a/draw_08.png` | Full set: dsmash drawing 08 |
| b2a8d98e-0254-49e1-8f0d-56af33f2aff2 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dsmash_a/draw_09.png` | Full set: dsmash drawing 09 |
| dd14caaa-fdaa-4f75-9826-50401499b236 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dsmash_a/draw_10.png` | Full set: dsmash drawing 10 |
| d59ea6e8-703c-499e-b024-054de2815138 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dsmash_a/draw_11.png` | Full set: dsmash drawing 11 |
| 4efc0259-fc3e-4d98-88b1-33c7fe365f99 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dsmash_a/draw_12.png` | Full set: dsmash drawing 12 |
| d5fe3d8b-8c12-4e76-9361-d6c067529e4f | gpt_image_2_6 | 1.25 | `art/reference/ronin/nair_a/draw_00.png` | Full set: nair drawing 00 |
| 7ebbe83f-5d9c-41f5-aee4-029e135cdeea | gpt_image_2_6 | 1.25 | `art/reference/ronin/nair_a/draw_01.png` | Full set: nair drawing 01 |
| 7b80d4a1-51dc-472c-a0d0-e2842d70677e | gpt_image_2_6 | 1.25 | `art/reference/ronin/nair_a/draw_02.png` | Full set: nair drawing 02 |
| c70b2a5b-1640-4495-b87e-feb86a1a3bd3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/nair_a/draw_03.png` | Full set: nair drawing 03 |
| af19eb7e-8f16-4fe8-8712-5cd67bd30701 | gpt_image_2_6 | 1.25 | `art/reference/ronin/nair_a/draw_04.png` | Full set: nair drawing 04 |
| 8b93217c-ed43-439f-b6b4-c5855d73a408 | gpt_image_2_6 | 1.25 | `art/reference/ronin/nair_a/draw_05.png` | Full set: nair drawing 05 |
| 72bf2f09-1e34-4273-849f-f27de108fa3f | gpt_image_2_6 | 1.25 | `art/reference/ronin/nair_a/draw_06.png` | Full set: nair drawing 06 |
| b588905a-4507-4408-86b6-db81dca029b8 | gpt_image_2_6 | 1.25 | `art/reference/ronin/nair_a/draw_07.png` | Full set: nair drawing 07 |
| 12518da3-b422-4edc-ac9b-306a4b9e3172 | gpt_image_2_6 | 1.25 | `art/reference/ronin/nair_a/draw_08.png` | Full set: nair drawing 08 |
| de080745-3fba-43c2-b5a9-e2ea5288c81b | gpt_image_2_6 | 1.25 | `art/reference/ronin/fair_a/draw_01.png` | Full set: fair drawing 01 |
| 39be9685-bb4a-4cbd-a12a-5cd2ae8bccc4 | gpt_image_2_6 | 1.25 | `art/reference/ronin/fair_a/draw_02.png` | Full set: fair drawing 02 |
| fe3a079c-6395-486c-baec-8ca441b7cf72 | gpt_image_2_6 | 1.25 | `art/reference/ronin/fair_a/draw_03.png` | Full set: fair drawing 03 |
| 5d1603b8-659f-4b06-850a-97e93307c815 | gpt_image_2_6 | 1.25 | `art/reference/ronin/fair_a/draw_04.png` | Full set: fair drawing 04 |
| 7551915f-0ab9-4eba-8814-baf98813c044 | gpt_image_2_6 | 1.25 | `art/reference/ronin/fair_a/draw_05.png` | Full set: fair drawing 05 |
| 7316eb5d-fb59-4350-ab28-862c28a15e92 | gpt_image_2_6 | 1.25 | `art/reference/ronin/fair_a/draw_06.png` | Full set: fair drawing 06 |
| c174e6cd-8bb4-4de5-8d8b-8ff200eadd3a | gpt_image_2_6 | 1.25 | `art/reference/ronin/fair_a/draw_07.png` | Full set: fair drawing 07 |
| 87518e7d-a61f-4f65-a59a-5a56db00b2e7 | gpt_image_2_6 | 1.25 | `art/reference/ronin/fair_a/draw_08.png` | Full set: fair drawing 08 |
| 7531d1bb-fdbd-4e3c-ba99-09e7484d33c7 | gpt_image_2_6 | 1.25 | `art/reference/ronin/uair_a/draw_01.png` | Full set: uair drawing 01 |
| b5b63200-6445-4105-b6e2-62bf3e8f1f25 | gpt_image_2_6 | 1.25 | `art/reference/ronin/uair_a/draw_02.png` | Full set: uair drawing 02 |
| 0fce71c9-e329-4c27-8da6-218966703ff9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/uair_a/draw_03.png` | Full set: uair drawing 03 |
| 213f641e-3057-4383-ba6c-11063638ad89 | gpt_image_2_6 | 1.25 | `art/reference/ronin/uair_a/draw_04.png` | Full set: uair drawing 04 |
| 8ab9c899-8541-4350-badc-141d1d7404ee | gpt_image_2_6 | 1.25 | `art/reference/ronin/uair_a/draw_05.png` | Full set: uair drawing 05 |
| 94f76399-8469-4940-a853-64afae822e73 | gpt_image_2_6 | 1.25 | `art/reference/ronin/uair_a/draw_06.png` | Full set: uair drawing 06 |
| 906332de-9484-4025-b54c-34f237b5cbdc | gpt_image_2_6 | 1.25 | `art/reference/ronin/uair_a/draw_07.png` | Full set: uair drawing 07 |
| a84da4db-4e59-4e7a-bdb3-ad325ab2dd09 | gpt_image_2_6 | 1.25 | `art/reference/ronin/uair_a/draw_08.png` | Full set: uair drawing 08 |
| 81d34054-53d3-4a8f-be99-829417ab3a11 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dair_a/draw_01.png` | Full set: dair drawing 01 |
| cfc3fb19-59fd-4977-86ee-b77ef38f8f37 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dair_a/draw_02.png` | Full set: dair drawing 02 |
| 55909078-b548-44d7-8097-b95246319822 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dair_a/draw_03.png` | Full set: dair drawing 03 |
| 4ff73815-9673-4614-a74b-162c08f0b47b | gpt_image_2_6 | 1.25 | `art/reference/ronin/dair_a/draw_04.png` | Full set: dair drawing 04 |
| 75c5f5c2-dbea-47b4-9218-163b7be07346 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dair_a/draw_05.png` | Full set: dair drawing 05 |
| 45b0307f-7556-4c1a-8bfe-c4ca83d8e3df | gpt_image_2_6 | 1.25 | `art/reference/ronin/dair_a/draw_06.png` | Full set: dair drawing 06 |
| ed358e4b-2968-4dd9-8e06-f39f04805b67 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dair_a/draw_07.png` | Full set: dair drawing 07 |
| 2f479241-bbf0-4979-9895-dc8edb74a542 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dair_a/draw_08.png` | Full set: dair drawing 08 |
| 01b8d829-b7c3-4712-9bf2-1a7f280e3500 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_attack_a/draw_00.png` | Full set: getup_attack drawing 00 |
| e4a001f4-33de-4814-9324-be1f2e516259 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_attack_a/draw_01.png` | Full set: getup_attack drawing 01 |
| 847f4e06-aeb0-4f50-a486-48604c148ec8 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_attack_a/draw_02.png` | Full set: getup_attack drawing 02 |
| 95f2ebfb-03d0-44b1-af02-63370ce93ef6 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_attack_a/draw_03.png` | Full set: getup_attack drawing 03 |
| 1c30bd8b-833a-4b15-a704-2d826fb5b8d5 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_attack_a/draw_04.png` | Full set: getup_attack drawing 04 |
| 4a8e0dc8-2264-4fd2-812d-ecb5ad6de5ac | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_attack_a/draw_05.png` | Full set: getup_attack drawing 05 |
| 118f596d-7623-41b6-82a2-aab7c807365d | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_attack_a/draw_06.png` | Full set: getup_attack drawing 06 |
| 491f2c91-5b95-462d-bdf3-fba06a9f2a00 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_attack_a/draw_07.png` | Full set: getup_attack drawing 07 |
| f9a3cf0b-6a46-4ea8-a469-d220a5e42654 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_attack_a/draw_08.png` | Full set: getup_attack drawing 08 |
| 43648528-be55-4faf-9354-4ab7dd5cbe26 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_attack_a/draw_09.png` | Full set: getup_attack drawing 09 |
| 52b40ca6-e2af-4c3e-9815-f2f98b6baf23 | gpt_image_2_6 | 1.25 | `art/reference/ronin/walk_a/draw_00.png` | Full set: walk drawing 00 |
| 4077eadd-a4ee-492b-916b-d662c2212628 | gpt_image_2_6 | 1.25 | `art/reference/ronin/walk_a/draw_01.png` | Full set: walk drawing 01 |
| 36e79ce1-0b5f-4e78-ab05-062495b325a9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/walk_a/draw_02.png` | Full set: walk drawing 02 |
| 305602c5-8a88-4a4e-a4ab-e9842f2a12b7 | gpt_image_2_6 | 1.25 | `art/reference/ronin/walk_a/draw_03.png` | Full set: walk drawing 03 |
| 8b76223a-216e-4dd9-97fd-1b6b6c247241 | gpt_image_2_6 | 1.25 | `art/reference/ronin/walk_a/draw_04.png` | Full set: walk drawing 04 |
| 8c308f5f-7626-4477-913b-d9d63965fa7d | gpt_image_2_6 | 1.25 | `art/reference/ronin/walk_a/draw_05.png` | Full set: walk drawing 05 |
| 7a3216cc-3679-4972-a504-1c9a12694ce2 | gpt_image_2_6 | 1.25 | `art/reference/ronin/walk_a/draw_06.png` | Full set: walk drawing 06 |
| bf2dfe2b-76e8-4568-bc0c-eeee26d47fd3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/walk_a/draw_07.png` | Full set: walk drawing 07 |
| f0d329d6-c24a-49fe-973c-8441ee3987fa | gpt_image_2_6 | 1.25 | `art/reference/ronin/walk_a/draw_08.png` | Full set: walk drawing 08 |
| b3a528cb-6f11-4570-b7b8-0dc8708a5ed0 | gpt_image_2_6 | 1.25 | `art/reference/ronin/walk_a/draw_09.png` | Full set: walk drawing 09 |
| 671d1044-fda9-43a7-b944-26cecca07962 | gpt_image_2_6 | 1.25 | `art/reference/ronin/walk_a/draw_10.png` | Full set: walk drawing 10 |
| 6c786771-51f7-444f-b27b-63845b7c2929 | gpt_image_2_6 | 1.25 | `art/reference/ronin/walk_a/draw_11.png` | Full set: walk drawing 11 |
| d4b0f972-8d05-4d50-95b3-03fda4ea46ff | gpt_image_2_6 | 1.25 | `art/reference/ronin/shield_a/draw_00.png` | Full set: shield drawing 00 |
| 5c6de594-2d44-4525-a838-9ef07f9bcbfb | gpt_image_2_6 | 1.25 | `art/reference/ronin/shield_a/draw_01.png` | Full set: shield drawing 01 |
| e2709e4c-ae38-4523-88d9-35690501997f | gpt_image_2_6 | 1.25 | `art/reference/ronin/crouch_a/draw_00.png` | Full set: crouch drawing 00 |
| eebee8f0-e8c0-4a20-a0d6-39b3e3bb3a15 | gpt_image_2_6 | 1.25 | `art/reference/ronin/crouch_a/draw_01.png` | Full set: crouch drawing 01 |
| 05e0b3e8-ba1b-4b17-89e9-c9f1ffe7159c | gpt_image_2_6 | 1.25 | `art/reference/ronin/jumpsquat_a/draw_00.png` | Full set: jumpsquat drawing 00 |
| 5fbb35ca-f227-442c-a536-8d7ccda5a720 | gpt_image_2_6 | 1.25 | `art/reference/ronin/jumpsquat_a/draw_01.png` | Full set: jumpsquat drawing 01 |
| d5cb6a30-b5ca-4cd1-8793-629aa3c972a6 | gpt_image_2_6 | 1.25 | `art/reference/ronin/jump_a/draw_00.png` | Full set: jump drawing 00 |
| eee192ad-7f83-4e7b-9092-a594b0d9d301 | gpt_image_2_6 | 1.25 | `art/reference/ronin/jump_a/draw_01.png` | Full set: jump drawing 01 |
| 677b54bc-eb33-471f-867e-ce3fb80e3bd1 | gpt_image_2_6 | 1.25 | `art/reference/ronin/jump_a/draw_02.png` | Full set: jump drawing 02 |
| 1fe219d9-e388-407f-a42b-4f9026591f3a | gpt_image_2_6 | 1.25 | `art/reference/ronin/jump_a/draw_03.png` | Full set: jump drawing 03 |
| d83dbf2c-2b10-4292-b01e-f9e64eaaf680 | gpt_image_2_6 | 1.25 | `art/reference/ronin/fall_a/draw_00.png` | Full set: fall drawing 00 |
| fe0857ed-f743-4e0a-b690-58b03551e469 | gpt_image_2_6 | 1.25 | `art/reference/ronin/fall_a/draw_01.png` | Full set: fall drawing 01 |
| d8154210-3f30-40eb-8c16-f470317667bd | gpt_image_2_6 | 1.25 | `art/reference/ronin/fall_a/draw_02.png` | Full set: fall drawing 02 |
| 7467a46a-6201-4aa2-bc16-58f33b9e019c | gpt_image_2_6 | 1.25 | `art/reference/ronin/fall_a/draw_03.png` | Full set: fall drawing 03 |
| 52d8bb8e-ce29-4893-9eb9-fdc6d89580bd | gpt_image_2_6 | 1.25 | `art/reference/ronin/double_jump_a/draw_00.png` | Full set: double_jump drawing 00 |
| 3d5eba05-0141-4b78-bea1-3b86a998b1d8 | gpt_image_2_6 | 1.25 | `art/reference/ronin/double_jump_a/draw_01.png` | Full set: double_jump drawing 01 |
| 96043fb0-30d1-4dbd-b1a7-482f9cf158c3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/double_jump_a/draw_02.png` | Full set: double_jump drawing 02 |
| 502834e4-2352-45ef-9502-616ad82c8fd2 | gpt_image_2_6 | 1.25 | `art/reference/ronin/double_jump_a/draw_03.png` | Full set: double_jump drawing 03 |
| 08e585b0-74e1-450d-81e8-d4886fef9acd | gpt_image_2_6 | 1.25 | `art/reference/ronin/double_jump_a/draw_04.png` | Full set: double_jump drawing 04 |
| e9774ee8-bac2-4c27-bb66-0e42fabf9bfc | gpt_image_2_6 | 1.25 | `art/reference/ronin/double_jump_a/draw_05.png` | Full set: double_jump drawing 05 |
| 8e5439a4-799c-408d-a10d-5cc6482654d6 | gpt_image_2_6 | 1.25 | `art/reference/ronin/double_jump_a/draw_06.png` | Full set: double_jump drawing 06 |
| e23bc5ca-d841-419d-a7b7-a57481b97786 | gpt_image_2_6 | 1.25 | `(replaced take of double_jump drawing 07, not kept)` | Full set: double_jump drawing 07 (early take: the prompt described the move, not this frame, so the pose was not followed) |
| e6eaa77c-76d0-44d1-bebd-9662f65b8765 | gpt_image_2_6 | 1.25 | `art/reference/ronin/land_a/draw_00.png` | Full set: land drawing 00 |
| 603207b5-f740-42f1-a02e-d58fce16315e | gpt_image_2_6 | 1.25 | `art/reference/ronin/land_a/draw_01.png` | Full set: land drawing 01 |
| 2e75f185-63cb-415d-bfcb-71fb65fcb5fa | gpt_image_2_6 | 1.25 | `art/reference/ronin/landing_lag_a/draw_00.png` | Full set: landing_lag drawing 00 |
| 288d3e9e-178a-41f9-9ceb-8770d041b5ac | gpt_image_2_6 | 1.25 | `art/reference/ronin/landing_lag_a/draw_01.png` | Full set: landing_lag drawing 01 |
| 89ea1ed7-917c-43cc-9230-aecc3e378038 | gpt_image_2_6 | 1.25 | `art/reference/ronin/landing_lag_a/draw_02.png` | Full set: landing_lag drawing 02 |
| 2d3fe6e6-822f-4288-95d4-946b62eaf82f | gpt_image_2_6 | 1.25 | `art/reference/ronin/air_dodge_a/draw_00.png` | Full set: air_dodge drawing 00 |
| bb0134b9-d679-457c-be66-8b7e18c37b06 | gpt_image_2_6 | 1.25 | `art/reference/ronin/air_dodge_a/draw_01.png` | Full set: air_dodge drawing 01 |
| 5402965f-d0e1-498b-9b2c-69f7d9e49586 | gpt_image_2_6 | 1.25 | `art/reference/ronin/air_dodge_a/draw_02.png` | Full set: air_dodge drawing 02 |
| 7204f66c-143f-40f5-aec9-2cebd00f0aff | gpt_image_2_6 | 1.25 | `art/reference/ronin/air_dodge_a/draw_03.png` | Full set: air_dodge drawing 03 |
| 5f8feeb6-deb6-4f2f-ac49-82e75918873c | gpt_image_2_6 | 1.25 | `art/reference/ronin/air_dodge_a/draw_04.png` | Full set: air_dodge drawing 04 |
| aad39471-10a0-436a-a540-47a1b1550749 | gpt_image_2_6 | 1.25 | `art/reference/ronin/air_dodge_a/draw_05.png` | Full set: air_dodge drawing 05 |
| 8bb84e62-b8f6-44b7-9d51-c8bfaecd4b67 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dash_a/draw_00.png` | Full set: dash drawing 00 |
| 949b35f2-fc8f-4d2a-9573-adec5ed869d9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dash_a/draw_01.png` | Full set: dash drawing 01 |
| f51cd36e-60a9-4b1c-a4ec-ab328c594295 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dash_a/draw_02.png` | Full set: dash drawing 02 |
| 491825e4-032f-4b96-bbdb-5eb86d1ec9ae | gpt_image_2_6 | 1.25 | `art/reference/ronin/dash_a/draw_03.png` | Full set: dash drawing 03 |
| d1f9ac3a-cf1e-4fb3-a598-c6ef5b6c9a9e | gpt_image_2_6 | 1.25 | `art/reference/ronin/turn_a/draw_00.png` | Full set: turn drawing 00 |
| 6ed8e44f-e270-465c-8e7f-49599b6ec2c6 | gpt_image_2_6 | 1.25 | `art/reference/ronin/turn_a/draw_01.png` | Full set: turn drawing 01 |
| 346acb40-ed80-4490-a9e9-81043f57a6c4 | gpt_image_2_6 | 1.25 | `art/reference/ronin/turn_a/draw_02.png` | Full set: turn drawing 02 |
| 0de797d7-038a-4cab-9039-1a2780761c8f | gpt_image_2_6 | 1.25 | `art/reference/ronin/turn_run_a/draw_00.png` | Full set: turn_run drawing 00 |
| 208cc3f3-acb3-4723-94b7-15d1b4966429 | gpt_image_2_6 | 1.25 | `art/reference/ronin/turn_run_a/draw_01.png` | Full set: turn_run drawing 01 |
| cc5d1c6c-06bc-422c-b9b5-9958f9f6851e | gpt_image_2_6 | 1.25 | `art/reference/ronin/turn_run_a/draw_02.png` | Full set: turn_run drawing 02 |
| 11dc0fc2-fa79-44a3-acb4-a32e77d63b43 | gpt_image_2_6 | 1.25 | `art/reference/ronin/turn_run_a/draw_03.png` | Full set: turn_run drawing 03 |
| 5f778c0b-1a1d-4861-81a2-d3767ca460db | gpt_image_2_6 | 1.25 | `art/reference/ronin/skid_a/draw_00.png` | Full set: skid drawing 00 |
| 0f0b4dad-8bc7-44e3-b80b-849ea7d7db17 | gpt_image_2_6 | 1.25 | `art/reference/ronin/skid_a/draw_01.png` | Full set: skid drawing 01 |
| 824dc085-d9b4-4523-b210-5aa65b86c62e | gpt_image_2_6 | 1.25 | `art/reference/ronin/spot_dodge_a/draw_00.png` | Full set: spot_dodge drawing 00 |
| 297a23d3-515c-447c-9c62-9b9189417402 | gpt_image_2_6 | 1.25 | `art/reference/ronin/spot_dodge_a/draw_01.png` | Full set: spot_dodge drawing 01 |
| 586985c0-5773-445a-be14-5101109062e3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/spot_dodge_a/draw_02.png` | Full set: spot_dodge drawing 02 |
| 0b163bb7-8b79-4c70-80e4-8f11332b78f8 | gpt_image_2_6 | 1.25 | `art/reference/ronin/spot_dodge_a/draw_03.png` | Full set: spot_dodge drawing 03 |
| 6ff23bb9-b261-4972-aa44-c75b859023ba | gpt_image_2_6 | 1.25 | `art/reference/ronin/roll_f_a/draw_00.png` | Full set: roll_f drawing 00 |
| c64a52d1-403b-4cd0-96ec-b134b47b6da1 | gpt_image_2_6 | 1.25 | `art/reference/ronin/roll_f_a/draw_01.png` | Full set: roll_f drawing 01 |
| 5f982dd8-b07d-4a97-8af7-8db415f28601 | gpt_image_2_6 | 1.25 | `art/reference/ronin/roll_f_a/draw_02.png` | Full set: roll_f drawing 02 |
| fa214067-5ee5-437e-9f41-4ab814a8088d | gpt_image_2_6 | 1.25 | `art/reference/ronin/roll_f_a/draw_03.png` | Full set: roll_f drawing 03 |
| 595759aa-32b6-46e6-ad22-ff205a310a9d | gpt_image_2_6 | 1.25 | `art/reference/ronin/roll_f_a/draw_04.png` | Full set: roll_f drawing 04 |
| ad63dec2-4713-47fe-8ad5-2695ca2910a2 | gpt_image_2_6 | 1.25 | `art/reference/ronin/roll_f_a/draw_05.png` | Full set: roll_f drawing 05 |
| beb8e89f-a06b-4c5e-8925-38dbc941a365 | gpt_image_2_6 | 1.25 | `art/reference/ronin/roll_f_a/draw_06.png` | Full set: roll_f drawing 06 |
| 98d7ef59-4a6f-4ef7-815f-6841d85347a2 | gpt_image_2_6 | 1.25 | `art/reference/ronin/roll_f_a/draw_07.png` | Full set: roll_f drawing 07 |
| 262a6dad-e3a4-4cdd-ad54-038757fa85d7 | gpt_image_2_6 | 1.25 | `art/reference/ronin/roll_b_a/draw_00.png` | Full set: roll_b drawing 00 |
| 593459d5-157f-42a4-b210-448394e0760d | gpt_image_2_6 | 1.25 | `art/reference/ronin/roll_b_a/draw_01.png` | Full set: roll_b drawing 01 |
| be039de6-5263-42d3-907e-56fb4dff14b3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/roll_b_a/draw_02.png` | Full set: roll_b drawing 02 |
| 148ce6d1-b5f1-4ae0-81b6-34df80caa1b4 | gpt_image_2_6 | 1.25 | `art/reference/ronin/roll_b_a/draw_03.png` | Full set: roll_b drawing 03 |
| 170d0a05-adba-4c60-8342-4922a7012dc3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/roll_b_a/draw_04.png` | Full set: roll_b drawing 04 |
| f70ff6e9-3552-4c3d-9d3c-c31ea63da12a | gpt_image_2_6 | 1.25 | `art/reference/ronin/roll_b_a/draw_05.png` | Full set: roll_b drawing 05 |
| cf6bf0ba-fd7d-4c61-b32c-366e58577304 | gpt_image_2_6 | 1.25 | `art/reference/ronin/roll_b_a/draw_06.png` | Full set: roll_b drawing 06 |
| 87ed9eb7-94b0-4b08-ac64-f91d60a5be9a | gpt_image_2_6 | 1.25 | `art/reference/ronin/roll_b_a/draw_07.png` | Full set: roll_b drawing 07 |
| 0b0d8093-5c58-4845-bc7b-71d3097e81b4 | gpt_image_2_6 | 1.25 | `art/reference/ronin/hit_a/draw_00.png` | Full set: hit drawing 00 |
| 116a39ac-5910-457e-8cf4-5c81ba64b6cd | gpt_image_2_6 | 1.25 | `art/reference/ronin/hit_a/draw_01.png` | Full set: hit drawing 01 |
| 02e6ac36-5e41-4f10-96f2-f866d8c94bf5 | gpt_image_2_6 | 1.25 | `art/reference/ronin/hit_a/draw_02.png` | Full set: hit drawing 02 |
| d99bded7-358e-4bfc-b221-74194801a3bc | gpt_image_2_6 | 1.25 | `art/reference/ronin/hit_a/draw_03.png` | Full set: hit drawing 03 |
| 7f94d5b0-2ad5-4e4e-88b4-802696bceca9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/hit_a/draw_04.png` | Full set: hit drawing 04 |
| a85e9bf4-340b-4e23-8711-9dd4b4e90f2d | gpt_image_2_6 | 1.25 | `art/reference/ronin/dizzy_a/draw_00.png` | Full set: dizzy drawing 00 |
| a88c1bb1-c48e-458b-a16c-c79a28e7b95c | gpt_image_2_6 | 1.25 | `art/reference/ronin/dizzy_a/draw_01.png` | Full set: dizzy drawing 01 |
| e4d91b1f-11d1-4640-9969-d0103af407fd | gpt_image_2_6 | 1.25 | `art/reference/ronin/dizzy_a/draw_02.png` | Full set: dizzy drawing 02 |
| 4f832c07-47b1-4eca-8831-6ce4139866ef | gpt_image_2_6 | 1.25 | `art/reference/ronin/dizzy_a/draw_03.png` | Full set: dizzy drawing 03 |
| 192d599a-2e6b-4109-be13-dfcb6be1321c | gpt_image_2_6 | 1.25 | `art/reference/ronin/tumble_a/draw_00.png` | Full set: tumble drawing 00 |
| d6b04b2d-e9ca-4cc2-b65a-bd1c2379f780 | gpt_image_2_6 | 1.25 | `art/reference/ronin/tumble_a/draw_01.png` | Full set: tumble drawing 01 |
| ead52adf-d6e3-497a-bf65-7603239f0e33 | gpt_image_2_6 | 1.25 | `art/reference/ronin/tumble_a/draw_02.png` | Full set: tumble drawing 02 |
| b70e383a-afc2-465f-9838-e4c416219537 | gpt_image_2_6 | 1.25 | `art/reference/ronin/tumble_a/draw_03.png` | Full set: tumble drawing 03 |
| b029e8f4-89fb-4fa3-9850-023ad142f1ee | gpt_image_2_6 | 1.25 | `art/reference/ronin/tumble_a/draw_04.png` | Full set: tumble drawing 04 |
| 598cb55d-a13c-4b65-a27e-3148ca44827d | gpt_image_2_6 | 1.25 | `art/reference/ronin/tumble_a/draw_05.png` | Full set: tumble drawing 05 |
| 29f02f7a-ebb8-4fa0-b738-770ccf872d6d | gpt_image_2_6 | 1.25 | `art/reference/ronin/tumble_a/draw_06.png` | Full set: tumble drawing 06 |
| e445cd14-a3c1-48c5-a577-c42732c2c831 | gpt_image_2_6 | 1.25 | `art/reference/ronin/tumble_a/draw_07.png` | Full set: tumble drawing 07 |
| 24b2bc3c-e0d7-4bed-abd4-1b037f4cc350 | gpt_image_2_6 | 1.25 | `art/reference/ronin/knockdown_a/draw_00.png` | Full set: knockdown drawing 00 |
| 6cb96df6-5416-4993-8fc0-7a9f61a3745a | gpt_image_2_6 | 1.25 | `art/reference/ronin/knockdown_a/draw_01.png` | Full set: knockdown drawing 01 |
| 6f52581c-812b-4e95-9e65-6dcb2f65f5c3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/knockdown_a/draw_02.png` | Full set: knockdown drawing 02 |
| 2f88adc8-ea59-4ba3-a701-961df4e11be5 | gpt_image_2_6 | 1.25 | `art/reference/ronin/knockdown_a/draw_03.png` | Full set: knockdown drawing 03 |
| 3df85c65-ab5a-4563-961b-321f79e5cbc5 | gpt_image_2_6 | 1.25 | `art/reference/ronin/knockdown_a/draw_04.png` | Full set: knockdown drawing 04 |
| 2da95ce3-5ecf-4e3b-a108-3185a6c24a5c | gpt_image_2_6 | 1.25 | `art/reference/ronin/knockdown_a/draw_05.png` | Full set: knockdown drawing 05 |
| 48919f64-fb78-428b-bd9b-8e4cbc0f9fd9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/down_wait_a/draw_00.png` | Full set: down_wait drawing 00 |
| 36c3e579-c4c5-4bdc-afeb-1e49c386be02 | gpt_image_2_6 | 1.25 | `art/reference/ronin/down_wait_a/draw_01.png` | Full set: down_wait drawing 01 |
| 35f37759-ee0e-4d3b-9f5e-84bc5a7ccd70 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_a/draw_00.png` | Full set: getup drawing 00 |
| e050924f-fac6-4a59-b358-68de40d107d0 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_a/draw_01.png` | Full set: getup drawing 01 |
| dda63753-d46a-4806-a9f6-3d18ce2d0c91 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_a/draw_02.png` | Full set: getup drawing 02 |
| 27363a8a-88e6-451b-b94a-0919931a3f47 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_a/draw_03.png` | Full set: getup drawing 03 |
| 2bdc4fa2-09b9-4a04-b7f8-d93a4731b577 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_a/draw_04.png` | Full set: getup drawing 04 |
| e2648ac7-2a24-43de-ab70-6204114561aa | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_a/draw_05.png` | Full set: getup drawing 05 |
| 13dad12b-f0bb-48eb-8ef2-5eac0d214f20 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_roll_f_a/draw_00.png` | Full set: getup_roll_f drawing 00 |
| 8d6088db-b269-40ad-8a53-760d9e36b7a5 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_roll_f_a/draw_01.png` | Full set: getup_roll_f drawing 01 |
| 6ad6f04b-1d6c-4575-b807-0f3d2e97965d | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_roll_f_a/draw_02.png` | Full set: getup_roll_f drawing 02 |
| 4f691551-193e-4b54-8b82-0d9e779c8fe5 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_roll_f_a/draw_03.png` | Full set: getup_roll_f drawing 03 |
| fc3566c8-6f3f-4ea1-a08e-1a1ae4f3438e | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_roll_f_a/draw_04.png` | Full set: getup_roll_f drawing 04 |
| efdc1e97-5d8d-4636-aa8f-10a94fe693db | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_roll_f_a/draw_05.png` | Full set: getup_roll_f drawing 05 |
| 8a2483f5-7117-45f3-a112-ff7552a099bc | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_roll_f_a/draw_06.png` | Full set: getup_roll_f drawing 06 |
| 0a456935-5650-4796-a611-77a1f4c10f9c | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_roll_f_a/draw_07.png` | Full set: getup_roll_f drawing 07 |
| c1432845-74b4-4dc5-943f-33352da3ef25 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_roll_f_a/draw_08.png` | Full set: getup_roll_f drawing 08 |
| 43cf1d27-8511-4f02-89fb-4029580172a5 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_roll_b_a/draw_00.png` | Full set: getup_roll_b drawing 00 |
| bd374b41-16ac-4cf1-9d77-8528a88246dd | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_roll_b_a/draw_01.png` | Full set: getup_roll_b drawing 01 |
| 89fbf015-dde4-4b25-85df-2fd1e462bdd0 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_roll_b_a/draw_02.png` | Full set: getup_roll_b drawing 02 |
| e311b6d1-4e32-4556-853a-e54dc4e99352 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_roll_b_a/draw_03.png` | Full set: getup_roll_b drawing 03 |
| 87eec74f-924c-492d-be4f-ede7827e8424 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_roll_b_a/draw_04.png` | Full set: getup_roll_b drawing 04 |
| 3f6a860e-e70d-4336-a5bf-eec42ffef3c8 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_roll_b_a/draw_05.png` | Full set: getup_roll_b drawing 05 |
| b2a81d50-7b9c-4e45-924d-ae3897df287d | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_roll_b_a/draw_06.png` | Full set: getup_roll_b drawing 06 |
| 51645dc3-a6bf-4d52-8b73-d670ac7322c4 | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_roll_b_a/draw_07.png` | Full set: getup_roll_b drawing 07 |
| 534f4587-3c14-47c2-bbeb-3e5f28ef44af | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_roll_b_a/draw_08.png` | Full set: getup_roll_b drawing 08 |
| a5cbf0ab-4194-47aa-b16b-275854686094 | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_catch_a/draw_00.png` | Full set: ledge_catch drawing 00 |
| d904e1bb-6285-4cfd-a177-dee4ae423892 | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_catch_a/draw_01.png` | Full set: ledge_catch drawing 01 |
| 7d0ae609-6328-4fc7-823e-b5ccc5d97b30 | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_catch_a/draw_02.png` | Full set: ledge_catch drawing 02 |
| a3769c4b-b67b-4a04-ae32-838690ddba54 | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_catch_a/draw_03.png` | Full set: ledge_catch drawing 03 |
| 54571459-1e93-4e35-b0b7-eebd4d9cf747 | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_hang_a/draw_00.png` | Full set: ledge_hang drawing 00 |
| ed232df9-007d-4401-bf06-1c3035b4571a | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_hang_a/draw_01.png` | Full set: ledge_hang drawing 01 |
| 88ccd59d-b5de-4c04-bba0-187b7fdd9dfa | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_climb_a/draw_00.png` | Full set: ledge_climb drawing 00 |
| 52830f84-ea8f-45f8-b27b-67edf13bf30b | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_climb_a/draw_01.png` | Full set: ledge_climb drawing 01 |
| b9fd77c4-e38a-41af-8cf4-02a024ce190a | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_climb_a/draw_02.png` | Full set: ledge_climb drawing 02 |
| 621ce327-eadb-48af-8cf6-3f4c38d64248 | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_climb_a/draw_03.png` | Full set: ledge_climb drawing 03 |
| 4649981d-ade2-4ad2-bcdc-754eeeebe1be | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_climb_a/draw_04.png` | Full set: ledge_climb drawing 04 |
| 00aeec49-7b85-43a1-ba85-9d7e1115f22a | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_climb_a/draw_05.png` | Full set: ledge_climb drawing 05 |
| 11a1b52d-6f25-4ddf-9f2b-be78d2f51ad4 | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_climb_a/draw_06.png` | Full set: ledge_climb drawing 06 |
| d99b29b8-270f-4778-a4e1-0c843a0e2c66 | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_roll_a/draw_00.png` | Full set: ledge_roll drawing 00 |
| 04cdeabc-7396-46bf-b4cd-578566ae5a42 | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_roll_a/draw_01.png` | Full set: ledge_roll drawing 01 |
| a83dd4ae-8e96-4019-949f-cedf78b59084 | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_roll_a/draw_02.png` | Full set: ledge_roll drawing 02 |
| 70815f22-b384-497e-8fe0-84cfb795ecf8 | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_roll_a/draw_03.png` | Full set: ledge_roll drawing 03 |
| 16cb313a-5eac-4ac2-b368-d93c4afd3fe8 | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_roll_a/draw_04.png` | Full set: ledge_roll drawing 04 |
| 76614a0a-16fc-4406-88f7-d4ffeb70a523 | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_roll_a/draw_05.png` | Full set: ledge_roll drawing 05 |
| bf21ca2e-532f-4bee-b90b-3fac4e8f27ea | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_roll_a/draw_06.png` | Full set: ledge_roll drawing 06 |
| 73e20c0b-3e36-4418-a1a1-eaa781c96e4c | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_roll_a/draw_07.png` | Full set: ledge_roll drawing 07 |
| 3fe0f78e-f3b7-4631-a689-e25769c9e57d | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_roll_a/draw_08.png` | Full set: ledge_roll drawing 08 |
| 661c949f-e515-4c26-ab89-0d5cd2d43103 | gpt_image_2_6 | 1.25 | `art/reference/ronin/ledge_roll_a/draw_09.png` | Full set: ledge_roll drawing 09 |
| 0f3037c3-4041-445d-97a5-e9bcaaf10777 | gpt_image_2_6 | 1.25 | `art/reference/ronin/victory_a/draw_00.png` | Full set: victory drawing 00 |
| 9a3e6879-5be9-4317-b6e9-08896e005ce8 | gpt_image_2_6 | 1.25 | `art/reference/ronin/victory_a/draw_01.png` | Full set: victory drawing 01 |
| a380c6f2-4b13-4687-b0c9-5d3d39c136f3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/victory_a/draw_02.png` | Full set: victory drawing 02 |
| 3200eb96-c3f7-44a3-b008-a1cde5738025 | gpt_image_2_6 | 1.25 | `art/reference/ronin/victory_a/draw_03.png` | Full set: victory drawing 03 |
| ff1c4901-2acf-4b6e-bcc8-ce1933e4a945 | gpt_image_2_6 | 1.25 | `art/reference/ronin/victory_a/draw_04.png` | Full set: victory drawing 04 |
| 8a5bc80d-a2e9-4530-b9d7-c3f6472b0260 | gpt_image_2_6 | 1.25 | `art/reference/ronin/victory_a/draw_05.png` | Full set: victory drawing 05 |
| 13549cec-6c07-4994-bf66-c8dd6540b0e3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/victory_a/draw_06.png` | Full set: victory drawing 06 |
| 9c1ad44d-7c6d-4b13-aaa4-20f1392a42ff | gpt_image_2_6 | 1.25 | `art/reference/ronin/victory_a/draw_07.png` | Full set: victory drawing 07 |
| d387466d-e0d8-43f8-8103-4b0d19712b26 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dtilt_a/draw_02.png` | Full set: dtilt drawing 02 |
| 4e139795-ba72-484d-9d17-416187804c34 | gpt_image_2_6 | 1.25 | `art/reference/ronin/double_jump_a/draw_07.png` | Full set: double_jump drawing 07 |

## Effects upgrade, sample (2026-12-10)

The owner: "also i want higher quality effects across the board and the samuri will also need nice VFX". Sample of four effects as 3x3 sheets (9 drawings each, five-colour ramps for hits, four greys for the tinted shield ring), gpt_image_2_6, 1:1, 0.75 credits each, 3.75 credits. Same route as the first effects (`generate2dsprite.py process --rows 3 --cols 3 --pad-to-grid`, `hibit_fx.py pixelize`). Raw pictures and pixel frames: `art/previews/fx/v2/` (git-ignored pixel sources, as before); nothing is in `art/fx/` yet.

| Effect | Job id |
|---|---|
| hit_strong | `4534ca81-a80e-4c7a-bafb-9a765fc5bbcb` |
| hit_medium | `bf80c5bd-f5e8-49b6-a4ac-711ca0388bd5` |
| shield_ring, unused: a solid hexagon disc filled the ring | `e482ee0a-8921-47c9-a282-ad475f3f84cf` |
| shield_ring, redone hollow | `ede870c6-b8fa-4fed-a9ab-61fbd7583824` |
| land_dust | `7a5e4267-d79c-4c7e-9971-14598ae53c11` |

The Ronin's slash arcs (`art/fx/ronin/`) are drawn by `tools/art/fx/ronin_slash.py`, no image model.

Second sample (the owner: "the new look is good but make them more refined nice but subtle"): no new pictures. The same four were pixelized smaller (strong hit 60 px, medium 44, shield 64, dust 80), the hits indexed to the UI's ember palette (`tools/art/fx/ember.json`, copied from ui-tempest), speck-only tail drawings and lone pixels dropped (7 drawings each), and the strong hit keeps one white pop drawing, not two. The Ronin's crescent is thinner, shorter and has fewer sparks.

Third sample (the owner: "use pixle fx on all fx"): the effects are code-drawn by pixelfx (https://github.com/patch-gg/pixelfx, v0.3.1, commit 5294518, MIT, by Patch; its NOTICE credits Sprite Fusion's pixel-art VFX by Hugo Duprez and Hollow Crown by rehan-remade, both MIT), rendered by agent-sprite-forge's `fx_pixelfx.py render` with no image model and no credits. Its CREDITS.txt sits beside each render in `art/previews/fx/pfx/<name>/` and will ship with the game's frames. Sample: medium hit = impacts/hit-spark, strong hit = impacts/crit-hit (both `--ramp` and `--snap` to the UI's ember palette), shield = impacts/parry (greyscale ramp, for the player tint), landing dust = impacts/heavy-landing (sand ramp). The Ronin keeps the code-drawn crescent (`tools/art/fx/ronin_slash.py`): pixelfx's slashes are drawn round its own stand-in and do not follow his blade out to his hitboxes.

Full set (the owner: "those look great do that for the whole game"): `tools/art/fx/build_pfx.py` renders all 12 sheets with pixelfx: hit_weak and hit_medium impacts/hit-spark, hit_strong impacts/crit-hit (ember), hit_meteor impacts/crit-hit (the UI's storm ramp), shield_ring impacts/parry and shield_break impacts/crit-hit (greyscale, tinted), clank impacts/parry (ember), ko_burst explosions/plasma-explosion (greyscale, its forward half), land_dust and dash_dust impacts/heavy-landing (sand; dash keeps its back half), ledge_catch pickups/collect-burst (greyscale), fastfall_glint pickups/collect-burst (pale violet). Code-drawn by pixelfx (MIT): `art/fx/CREDITS_pixelfx.txt` ships with them. No credits spent. The Ronin's 16 slash arcs: `tools/art/fx/ronin_slash.py`, code-drawn. Hand-off: `docs/handoff/fx-pixelfx.md`.

## Gladiator redraw sample and Ronin denser-frames test (2026-12-10)

The owner: "the colors on gladiator are weird with the lighting make his model like how we made samurais" (sample approved, cap 35 credits) and "Samuri needs more fluid frames in his motionto not look choppy also". Same route as the Ronin: his rig poses (`tools/art/model3d/gladiator_hf.blend`, `anims_refine/`) rendered 12x, redrawn by gpt_image_2_6 (high, 1k, 1:1) with three pictures (the pose, concept A `4f4ac6fa-47da-47e6-9f66-01846d4685dd`, and the approved look-still `415ef8b4-73f7-49ae-b4ff-2c09a15cac9c`), cut by `tools/art/model3d/redraw.py cells` in concept A's colours. Sample: idle 6 drawings, run 10, jab1 9 (one drawing per two game frames). 24 jobs, 30 credits. Preview: `art/previews/image2d/gladiator/gladiator_redraw_sample.gif`. Not in the game yet. Log: `art/models/gladiator/assets.json`.

| Job id | Model | Credits | File | Note |
|---|---|---|---|---|
| 415ef8b4-73f7-49ae-b4ff-2c09a15cac9c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/idle_a/draw_00.png` | Redraw sample: look-still (idle drawing 00) |
| 81906b97-b48b-4833-a1d4-d03372399819 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/idle_a/draw_01.png` | Redraw sample: idle drawing 01 |
| 8c7f6805-b1f6-4799-9353-ac7f10512a8b | gpt_image_2_6 | 1.25 | `art/reference/gladiator/idle_a/draw_02.png` | Redraw sample: idle drawing 02 |
| fd2e7478-f58b-4c7f-bbcc-14a5b2b2b405 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/idle_a/draw_04.png` | Redraw sample: idle drawing 04 |
| 9899c8d7-809f-4a6b-bc54-fbc8aa510ab9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/idle_a/draw_05.png` | Redraw sample: idle drawing 05 |
| ba5119ff-66e2-4aab-a35f-57a18c8d53ae | gpt_image_2_6 | 1.25 | `art/reference/gladiator/idle_a/draw_07.png` | Redraw sample: idle drawing 07 |
| 9658cc28-fb9e-430f-9cb3-9705fa6db754 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/run_a/draw_00.png` | Redraw sample: run drawing 00 |
| f72d5c6d-262c-4723-b2ca-acee395f69c9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/run_a/draw_02.png` | Redraw sample: run drawing 02 |
| d9ec564e-f5c2-420b-84e4-75fb868255f8 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/run_a/draw_04.png` | Redraw sample: run drawing 04 |
| c534a213-022e-4c00-b64e-79e54b136349 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/run_a/draw_06.png` | Redraw sample: run drawing 06 |
| 92770e9d-ce76-4bb7-8192-11b61f15f2e1 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/run_a/draw_08.png` | Redraw sample: run drawing 08 |
| b7ffc260-46b6-4012-bf97-8ee1ec386a23 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/run_a/draw_10.png` | Redraw sample: run drawing 10 |
| b19e8b1c-ab92-4e8d-9796-fd04e6209712 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/run_a/draw_12.png` | Redraw sample: run drawing 12 |
| 25725e86-bdfd-474e-bf23-6d5c5b4a557e | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab1_a/draw_02.png` | Redraw sample: jab1 drawing 02 |
| ac77fb11-27e5-4589-9694-52f08666c6b5 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab1_a/draw_04.png` | Redraw sample: jab1 drawing 04 |
| 6c77d2f0-4ed2-4dbd-a135-c92deb1d2820 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab1_a/draw_05.png` | Redraw sample: jab1 drawing 05 |
| b2ff4bff-b5b5-4fe1-9edd-9712ccfbfcdf | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab1_a/draw_06.png` | Redraw sample: jab1 drawing 06 |
| f96da248-e87d-44c8-820a-ed7d72fd2e85 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab1_a/draw_08.png` | Redraw sample: jab1 drawing 08 |
| 36388960-f512-4920-9626-bf3f6382e884 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab1_a/draw_10.png` | Redraw sample: jab1 drawing 10 |
| 7df0d1c2-b453-460b-948c-6b960e85511e | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab1_a/draw_12.png` | Redraw sample: jab1 drawing 12 |
| 69d1e462-5568-4f1b-8a9d-59cb08a88f9a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab1_a/draw_14.png` | Redraw sample: jab1 drawing 14 |
| 28e040ec-752e-44f5-a160-b23d1ec613e5 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/run_a/draw_14.png` | Redraw sample: run drawing 14 |
| 7133e2d6-77e3-441d-bfe0-8f59875c667f | gpt_image_2_6 | 1.25 | `art/reference/gladiator/run_a/draw_16.png` | Redraw sample: run drawing 16 |
| b1739d5b-8553-4c44-8fe8-1283aa3d4349 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/run_a/draw_18.png` | Redraw sample: run drawing 18 |

Ronin denser jab1 test: four in-between drawings (frames 6, 10, 14, 18) beside the existing seven, 5 credits (the small-fix allowance). Preview: `art/previews/image2d/ronin/ronin_jab_dense.gif`; the game strip is unchanged. Log: `art/models/ronin/assets.json`.

| Job id | Model | Credits | File | Note |
|---|---|---|---|---|
| d05cd8b7-1ab7-48c8-ae5b-a39b16c10b71 | gpt_image_2_6 | 1.25 | `art/reference/ronin/jab1_a/draw_06.png` | Denser-frames test: jab1 drawing 06 |
| 43035f30-1678-4f59-b557-ee382d5f3d12 | gpt_image_2_6 | 1.25 | `art/reference/ronin/jab1_a/draw_10.png` | Denser-frames test: jab1 drawing 10 |
| d0858152-64cd-424f-85dc-34399f9c9cd6 | gpt_image_2_6 | 1.25 | `art/reference/ronin/jab1_a/draw_14.png` | Denser-frames test: jab1 drawing 14 |
| 626a16af-7060-4207-9d0e-b2853d7005ef | gpt_image_2_6 | 1.25 | `art/reference/ronin/jab1_a/draw_18.png` | Denser-frames test: jab1 drawing 18 |

Balance after: 1,549 credits.

## Menu transitions (2026-12-10)

The owner: "have higs make the transitions". Four pictures, gpt_image_2_6, 16:9, 0.75 credits each, 3 credits. Raw: `art/ui/raw/transition/`. `tools/art/ui/transition_art.py` makes the game files in `art/ui/transition/`: `cover.png`, the storm the veil is made of (480 x 270, toned to the UI's plum, 32 colours), and `maps.png`, the three greyscale maps of where the veil clears first (160 x 90, one 6 px block a pixel, equalized), used by `view/transition.gd`.

| Picture | Job id |
|---|---|
| cover: dusk storm clouds | `ee08ed57-38e6-4bec-9db4-63e98725d4d7` |
| sweep: a storm front, left to right | `8ffb8554-07cf-46bc-abb0-879bad090714` |
| bloom: an ink drop opening from the middle | `b29fffd5-18b3-4920-863c-eb9ff7a478fb` |
| rain: a rain curtain, top to bottom | `4dd61b49-a811-41f3-afa3-1b233e9149ba` |

## Dense redraw, both fighters (2026-12-10)

Owner-approved option A: image-model redraws of 12x rig poses, one drawing per 2 game frames. gpt_image_2_6, 1.25 credits each.
Batch 1 (whole set) and batch 2 (smashes, Ronin bair spike, air dodge, teeter, shield_break; cap ~1,560 approved): 1126 jobs, 1407.5 credits.
Also in `art/models/gladiator/assets.json` and `art/models/ronin/assets.json`. Balance after batch 2: 131 credits.

| Job id | Model | Credits | File | Note |
|---|---|---|---|---|
| 4dce45a5-74f0-418a-b936-c73041bc2e9a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/double_jump_a/draw_04.png` | Dense redraw (batch 1, whole set): double_jump drawing 04 |
| b98f8e0b-3512-4f7b-ba60-3a6aa606f0b2 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/idle_a/draw_03.png` | Dense redraw (batch 1, whole set): idle drawing 03 |
| 9b4b52a7-0927-44e7-9735-717c13fe0b47 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/idle_a/draw_08.png` | Dense redraw (batch 1, whole set): idle drawing 08 |
| c92bac9b-001f-45f3-950b-620a2796076d | gpt_image_2_6 | 1.25 | `art/reference/gladiator/victory_a/draw_00.png` | Dense redraw (batch 1, whole set): victory drawing 00 |
| 3ea2b6e1-1a40-42db-b732-d5d82b257138 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/victory_a/draw_05.png` | Dense redraw (batch 1, whole set): victory drawing 05 |
| be0d95ad-a85e-4338-86c1-1d214c3b3b7b | gpt_image_2_6 | 1.25 | `art/reference/gladiator/victory_a/draw_11.png` | Dense redraw (batch 1, whole set): victory drawing 11 |
| 4be78574-b88f-40d0-b1e7-406e6b74aa59 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/victory_a/draw_15.png` | Dense redraw (batch 1, whole set): victory drawing 15 |
| 2280e9ba-98ad-44d0-a239-e20ab7f2c987 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/victory_a/draw_18.png` | Dense redraw (batch 1, whole set): victory drawing 18 |
| 19e16f5c-d9f2-471d-b54d-465985eb7341 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/victory_a/draw_21.png` | Dense redraw (batch 1, whole set): victory drawing 21 |
| f5920967-a554-428f-aa57-bc9cfe7ce79d | gpt_image_2_6 | 1.25 | `art/reference/gladiator/victory_a/draw_24.png` | Dense redraw (batch 1, whole set): victory drawing 24 |
| f0b3b1b4-4771-48fc-860b-3d043c4a022a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/victory_a/draw_27.png` | Dense redraw (batch 1, whole set): victory drawing 27 |
| 874eef9d-5567-450f-a360-83e08fcd9c9e | gpt_image_2_6 | 1.25 | `art/reference/gladiator/victory_a/draw_28.png` | Dense redraw (batch 1, whole set): victory drawing 28 |
| b2442288-dd25-484c-a76d-c3dfb098efb4 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/victory_a/draw_32.png` | Dense redraw (batch 1, whole set): victory drawing 32 |
| 394009aa-e946-427a-884d-cfaee5f43a96 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/victory_a/draw_37.png` | Dense redraw (batch 1, whole set): victory drawing 37 |
| 0d5af9cc-3d1a-40e9-9184-d54fed3e5e26 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/victory_a/draw_43.png` | Dense redraw (batch 1, whole set): victory drawing 43 |
| 06f5e6bf-8742-4894-8d7a-9007a4f7663f | gpt_image_2_6 | 1.25 | `art/reference/gladiator/victory_a/draw_47.png` | Dense redraw (batch 1, whole set): victory drawing 47 |
| 3e0886a7-6002-4eb3-9416-6c51a24a4642 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/victory_a/draw_48.png` | Dense redraw (batch 1, whole set): victory drawing 48 |
| 6e63740b-cf99-4aff-a22e-0a934b724e5d | gpt_image_2_6 | 1.25 | `art/reference/gladiator/walk_a/draw_00.png` | Dense redraw (batch 1, whole set): walk drawing 00 |
| e1f4acf0-fb0d-4d93-94fc-c5d92f63cf42 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/walk_a/draw_02.png` | Dense redraw (batch 1, whole set): walk drawing 02 |
| ed2ad682-dde6-4b21-aad4-a6fa95234ea0 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/walk_a/draw_04.png` | Dense redraw (batch 1, whole set): walk drawing 04 |
| 67701f11-3526-49d6-be56-ba506e529e2c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/walk_a/draw_06.png` | Dense redraw (batch 1, whole set): walk drawing 06 |
| 76f407a3-4c80-4232-bdd8-5a0acc94ce4a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/walk_a/draw_08.png` | Dense redraw (batch 1, whole set): walk drawing 08 |
| 48e8ece7-6aaf-4bb4-9927-1d64821bb763 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/walk_a/draw_10.png` | Dense redraw (batch 1, whole set): walk drawing 10 |
| ed4c5c63-23e4-4a13-86af-1a580588541f | gpt_image_2_6 | 1.25 | `art/reference/gladiator/walk_a/draw_12.png` | Dense redraw (batch 1, whole set): walk drawing 12 |
| a84857bb-1b9d-49b5-bb33-8b282ee13a24 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/walk_a/draw_14.png` | Dense redraw (batch 1, whole set): walk drawing 14 |
| 6eec2668-1fad-44a4-9fd7-272fe771ac58 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/walk_a/draw_16.png` | Dense redraw (batch 1, whole set): walk drawing 16 |
| 48fd1513-3186-4116-83cf-f25293c22896 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/walk_a/draw_18.png` | Dense redraw (batch 1, whole set): walk drawing 18 |
| 7bc3b21d-665a-43b0-9cb8-abe05a563433 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/walk_a/draw_20.png` | Dense redraw (batch 1, whole set): walk drawing 20 |
| 342e4905-4966-4cfb-92a7-ea837a40e334 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/walk_a/draw_22.png` | Dense redraw (batch 1, whole set): walk drawing 22 |
| 78a2db7e-524c-403b-b780-2ab8403e5973 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/skid_a/draw_00.png` | Dense redraw (batch 1, whole set): skid drawing 00 |
| 05b4051b-5d29-406f-b487-13ca4aa8a750 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/skid_a/draw_01.png` | Dense redraw (batch 1, whole set): skid drawing 01 |
| 52cb1db4-37fb-4cea-a2de-96de6973158f | gpt_image_2_6 | 1.25 | `art/reference/gladiator/skid_a/draw_03.png` | Dense redraw (batch 1, whole set): skid drawing 03 |
| e61436cd-03ab-4b42-8264-82f97a642507 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/skid_a/draw_04.png` | Dense redraw (batch 1, whole set): skid drawing 04 |
| cf62ce93-d446-4943-b1bd-33a17ff42089 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/skid_a/draw_06.png` | Dense redraw (batch 1, whole set): skid drawing 06 |
| 86e35835-2484-47c4-b876-f05d91937617 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/skid_a/draw_08.png` | Dense redraw (batch 1, whole set): skid drawing 08 |
| 5b854e8a-778a-4999-bd04-5a2720b4afe8 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/crouch_a/draw_00.png` | Dense redraw (batch 1, whole set): crouch drawing 00 |
| a75bf62f-8c22-4e6e-bffc-9497e83395d3 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/crouch_a/draw_02.png` | Dense redraw (batch 1, whole set): crouch drawing 02 |
| 959e4b11-440c-4554-8907-46f0fbf8786b | gpt_image_2_6 | 1.25 | `art/reference/gladiator/crouch_a/draw_04.png` | Dense redraw (batch 1, whole set): crouch drawing 04 |
| e6a63c29-4e53-458d-9355-f8d61859ecdb | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jumpsquat_a/draw_00.png` | Dense redraw (batch 1, whole set): jumpsquat drawing 00 |
| 7f325202-cba0-4fa1-bd7b-888af33807c0 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jumpsquat_a/draw_02.png` | Dense redraw (batch 1, whole set): jumpsquat drawing 02 |
| e176b619-4b53-4a82-9314-4b647be4a980 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jump_a/draw_00.png` | Dense redraw (batch 1, whole set): jump drawing 00 |
| 96750856-6d65-487d-95d9-9652c64889dc | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jump_a/draw_02.png` | Dense redraw (batch 1, whole set): jump drawing 02 |
| f652937c-5aa8-4c72-9b9b-70968c77c7ef | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jump_a/draw_04.png` | Dense redraw (batch 1, whole set): jump drawing 04 |
| 74f528b3-701f-43b2-9535-bb734576ebb8 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jump_a/draw_06.png` | Dense redraw (batch 1, whole set): jump drawing 06 |
| c35c0212-5ae2-408c-b9d7-a9858e9cd7c9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jump_a/draw_08.png` | Dense redraw (batch 1, whole set): jump drawing 08 |
| fa09a197-23de-416a-97fb-f6d3e11b532d | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jump_a/draw_10.png` | Dense redraw (batch 1, whole set): jump drawing 10 |
| 594e5de4-6036-468e-80d2-bb3a754a9479 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jump_a/draw_12.png` | Dense redraw (batch 1, whole set): jump drawing 12 |
| 4748287b-4f47-4d65-8f74-86e12a142fc1 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fall_a/draw_00.png` | Dense redraw (batch 1, whole set): fall drawing 00 |
| 861efee3-c1da-4ac4-8e1d-a764e5573162 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fall_a/draw_01.png` | Dense redraw (batch 1, whole set): fall drawing 01 |
| 864d0c5f-acdf-451d-aeaf-69679b7b08ca | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fall_a/draw_02.png` | Dense redraw (batch 1, whole set): fall drawing 02 |
| ba4b159a-2c4d-4c1f-b778-c39f601c49a9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fall_a/draw_03.png` | Dense redraw (batch 1, whole set): fall drawing 03 |
| 02578678-e903-4318-9b9e-3a5381ad4314 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fall_a/draw_04.png` | Dense redraw (batch 1, whole set): fall drawing 04 |
| a68b6145-7851-47d1-b696-d4fdae4d6114 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fall_a/draw_05.png` | Dense redraw (batch 1, whole set): fall drawing 05 |
| 6605d9bf-fcc3-42dc-a4ce-8b1f50287c20 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fall_a/draw_06.png` | Dense redraw (batch 1, whole set): fall drawing 06 |
| d3263eed-2a65-4612-afc4-7647991d88df | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fall_a/draw_07.png` | Dense redraw (batch 1, whole set): fall drawing 07 |
| aa22786d-76d7-43e6-beaa-64666145ec3d | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fall_a/draw_08.png` | Dense redraw (batch 1, whole set): fall drawing 08 |
| b3e5336e-218c-4231-a83d-beac71a69ce0 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fall_a/draw_09.png` | Dense redraw (batch 1, whole set): fall drawing 09 |
| 4d9e7961-bac5-411f-a840-cf586b514fa5 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fall_a/draw_10.png` | Dense redraw (batch 1, whole set): fall drawing 10 |
| 4c9f0ec4-df19-4a59-9dff-29ffc5f366c0 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fall_a/draw_11.png` | Dense redraw (batch 1, whole set): fall drawing 11 |
| 134fbe22-0d88-438e-aa58-61989abc879a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/double_jump_a/draw_00.png` | Dense redraw (batch 1, whole set): double_jump drawing 00 |
| b3b009b8-ecfe-47bb-ade8-4a2e4cfdbb34 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/double_jump_a/draw_02.png` | Dense redraw (batch 1, whole set): double_jump drawing 02 |
| 20224cce-8c81-4e41-b419-16c5574e39b1 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/double_jump_a/draw_06.png` | Dense redraw (batch 1, whole set): double_jump drawing 06 |
| 74cec7fd-d535-4566-8ebb-2b2a8b2f5bb1 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/double_jump_a/draw_08.png` | Dense redraw (batch 1, whole set): double_jump drawing 08 |
| 861b746e-4b48-4a0b-ad82-db39e8432ada | gpt_image_2_6 | 1.25 | `art/reference/gladiator/double_jump_a/draw_10.png` | Dense redraw (batch 1, whole set): double_jump drawing 10 |
| c6c9d872-d3ce-41e8-826b-84247d24b591 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/double_jump_a/draw_12.png` | Dense redraw (batch 1, whole set): double_jump drawing 12 |
| 4b5f5f90-497c-435b-a62d-d87ecf1e0b47 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/double_jump_a/draw_14.png` | Dense redraw (batch 1, whole set): double_jump drawing 14 |
| adeb050d-1f38-45ba-8ccf-9ff499d3e28e | gpt_image_2_6 | 1.25 | `art/reference/gladiator/double_jump_a/draw_16.png` | Dense redraw (batch 1, whole set): double_jump drawing 16 |
| 93a0429e-1028-41c5-9f71-7f3a918b6039 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/double_jump_a/draw_18.png` | Dense redraw (batch 1, whole set): double_jump drawing 18 |
| 0ce39aad-1178-43fa-b860-634850fc20c4 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/double_jump_a/draw_19.png` | Dense redraw (batch 1, whole set): double_jump drawing 19 |
| a75c7734-3d50-4bad-bf04-a125103878f1 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/land_a/draw_00.png` | Dense redraw (batch 1, whole set): land drawing 00 |
| 1802ad33-a904-434d-9f5d-e45d02de3e4d | gpt_image_2_6 | 1.25 | `art/reference/gladiator/land_a/draw_02.png` | Dense redraw (batch 1, whole set): land drawing 02 |
| 3f62924a-5f16-422a-8c15-49577b88581f | gpt_image_2_6 | 1.25 | `art/reference/gladiator/land_a/draw_04.png` | Dense redraw (batch 1, whole set): land drawing 04 |
| fd53dc7f-ff1e-4ffa-9823-0d50bab64b17 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/land_a/draw_06.png` | Dense redraw (batch 1, whole set): land drawing 06 |
| 55103d14-68bc-4111-bcc3-3f11e00d88cd | gpt_image_2_6 | 1.25 | `art/reference/gladiator/tumble_a/draw_00.png` | Dense redraw (batch 1, whole set): tumble drawing 00 |
| 3f98de5d-0140-4f6e-999b-4ad33961544e | gpt_image_2_6 | 1.25 | `art/reference/gladiator/tumble_a/draw_02.png` | Dense redraw (batch 1, whole set): tumble drawing 02 |
| 27554131-efe6-4950-93b0-347e755f2c8b | gpt_image_2_6 | 1.25 | `art/reference/gladiator/tumble_a/draw_04.png` | Dense redraw (batch 1, whole set): tumble drawing 04 |
| 21cc30ea-5d80-4adc-95a6-c6541ad9eb14 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/tumble_a/draw_06.png` | Dense redraw (batch 1, whole set): tumble drawing 06 |
| ee3ece6a-0248-4aaa-8b7f-d5b16b3447b8 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/tumble_a/draw_08.png` | Dense redraw (batch 1, whole set): tumble drawing 08 |
| 83bfb204-97f2-4ab0-a8b1-74462761b9b0 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/tumble_a/draw_10.png` | Dense redraw (batch 1, whole set): tumble drawing 10 |
| 78abd9b7-1ecc-4a41-96e9-3882974c4331 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/tumble_a/draw_12.png` | Dense redraw (batch 1, whole set): tumble drawing 12 |
| cb81a151-3f2e-4030-ad6f-a63a0fda5e87 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/tumble_a/draw_14.png` | Dense redraw (batch 1, whole set): tumble drawing 14 |
| 2e428eb8-2f77-4c1f-b893-bd525f8d09d8 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/tumble_a/draw_16.png` | Dense redraw (batch 1, whole set): tumble drawing 16 |
| cae21ea0-01bf-4a40-82f8-2d044ab1c47b | gpt_image_2_6 | 1.25 | `art/reference/gladiator/tumble_a/draw_18.png` | Dense redraw (batch 1, whole set): tumble drawing 18 |
| 958e62b5-1dcc-4f87-aa70-98dd025053df | gpt_image_2_6 | 1.25 | `art/reference/gladiator/tumble_a/draw_20.png` | Dense redraw (batch 1, whole set): tumble drawing 20 |
| 37e1a813-2fa7-4138-925b-f68b5b99b9f5 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/tumble_a/draw_22.png` | Dense redraw (batch 1, whole set): tumble drawing 22 |
| 8f6f8cc6-9ba0-4fd6-9f37-48bbe65d96ab | gpt_image_2_6 | 1.25 | `art/reference/gladiator/tumble_a/draw_24.png` | Dense redraw (batch 1, whole set): tumble drawing 24 |
| 72a54d47-b648-4fd7-bc1b-4f8244675aa3 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/tumble_a/draw_26.png` | Dense redraw (batch 1, whole set): tumble drawing 26 |
| c5e8545a-b356-4c3a-a9af-cd70f62ba559 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/tumble_a/draw_28.png` | Dense redraw (batch 1, whole set): tumble drawing 28 |
| 6f393d81-ac38-4ad4-92f6-a3e182bbf043 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/tumble_a/draw_30.png` | Dense redraw (batch 1, whole set): tumble drawing 30 |
| 228d156d-d757-4172-b267-27391d3d7419 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_hang_a/draw_00.png` | Dense redraw (batch 1, whole set): ledge_hang drawing 00 |
| febbf792-bfeb-4887-b84d-7766633dd052 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_hang_a/draw_01.png` | Dense redraw (batch 1, whole set): ledge_hang drawing 01 |
| cb0185d4-0e69-497f-a041-1a8dfcc00c03 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_hang_a/draw_02.png` | Dense redraw (batch 1, whole set): ledge_hang drawing 02 |
| ab867f0b-f9b2-42f0-ab57-ec261caf9652 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_hang_a/draw_03.png` | Dense redraw (batch 1, whole set): ledge_hang drawing 03 |
| 4c17b79c-ae30-48d7-bfa4-f64948ec2b05 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_climb_a/draw_00.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 00 |
| 039b5937-51ec-4d78-b5cb-dedcac920d93 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_climb_a/draw_02.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 02 |
| 82ad785c-fa74-47ad-8b75-4a5d79877707 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_climb_a/draw_04.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 04 |
| 1c0cf718-77db-44bb-9348-bd5898563e3f | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_climb_a/draw_06.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 06 |
| 695c1474-d5b1-4432-b052-9fd8e794d1c4 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_climb_a/draw_07.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 07 |
| 3d81f2d6-a36a-4720-9ada-2f3df4627743 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_climb_a/draw_08.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 08 |
| 4c99de3b-d6dd-4da5-bb34-a86dee414c03 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_climb_a/draw_09.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 09 |
| 3854bdd9-fd0c-4052-a6d7-7644a7e857fd | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_climb_a/draw_11.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 11 |
| 0b267d6b-f410-4383-ab03-02f74a9c5771 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_climb_a/draw_13.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 13 |
| 8d1ad723-3310-42ef-be89-9e631a9f8efc | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_climb_a/draw_15.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 15 |
| 89b2db10-4b13-43cf-8f91-8c7acb320bb4 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_climb_a/draw_17.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 17 |
| dca49cb5-9ef3-4323-a012-5b9d5347995b | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_climb_a/draw_19.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 19 |
| af61caa2-0de4-4645-8c78-aa375a843a7a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_climb_a/draw_21.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 21 |
| 21baf0d1-0358-4a16-b245-a4136b04fdd9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_climb_a/draw_23.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 23 |
| 3481ff6d-f084-4b40-92c6-1e24fce28f1e | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_climb_a/draw_24.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 24 |
| 57daff47-df7a-47f4-8e13-b0a174ecc769 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_roll_a/draw_00.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 00 |
| a73cf60c-5ace-4fde-8ffe-aa5bf8f8dec8 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_roll_a/draw_02.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 02 |
| 6fd91195-18ff-4061-8cca-3e7fe0a58da4 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_roll_a/draw_04.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 04 |
| 3ffc3b70-183b-4d2f-8f34-af852648f2b9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_roll_a/draw_06.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 06 |
| 3a2cc1d5-3912-4b88-92b8-5bd53b65cdd3 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_roll_a/draw_08.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 08 |
| 429fe26f-9cc7-47ae-a971-20bd29cbc2b3 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_roll_a/draw_10.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 10 |
| 585fafbc-8a14-4984-b9db-fcdeb12b940d | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_roll_a/draw_12.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 12 |
| d632577b-51aa-4b8e-a2c7-b3c186dc06aa | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_roll_a/draw_14.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 14 |
| 0825da66-427b-4006-bb2a-9a897f9cff37 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_roll_a/draw_16.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 16 |
| 2c650709-50e4-4567-8952-eec0db00def8 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_roll_a/draw_18.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 18 |
| 5e9e7a40-a77f-470d-88e0-a2a56ad145b5 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_roll_a/draw_19.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 19 |
| f2a8cecc-1818-4fdf-bc1d-c0df19b9a1af | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_roll_a/draw_21.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 21 |
| b7dc39eb-5c02-4e18-bc19-a56e304cced7 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_roll_a/draw_23.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 23 |
| 5f56bc1c-e1a2-4e18-a358-67a0058b0154 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_roll_a/draw_25.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 25 |
| f951b559-9fcd-4bf8-8d77-03db3ae54fee | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_roll_a/draw_27.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 27 |
| 4b2df3d5-9ee9-4329-b644-2c5e9e9bcd17 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_roll_a/draw_29.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 29 |
| c2baf0e0-c4c9-416a-8532-3e0f5ad736b7 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_roll_a/draw_31.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 31 |
| 0b8992fe-c5d8-4016-b621-dd554ee21727 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_roll_a/draw_32.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 32 |
| d23b65b2-aaa8-4eb3-9152-72dc7e6f36f8 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_roll_a/draw_33.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 33 |
| 66b8f615-0751-4267-8878-34f4022cbb4a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/shield_a/draw_00.png` | Dense redraw (batch 1, whole set): shield drawing 00 |
| 199f9a5a-25dd-48df-b558-3ceeb14b48c0 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/shield_a/draw_01.png` | Dense redraw (batch 1, whole set): shield drawing 01 |
| da60539c-39b2-4171-835a-d09a6e2b8218 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/shield_a/draw_02.png` | Dense redraw (batch 1, whole set): shield drawing 02 |
| cc670cf4-a40f-4245-9ef4-bf432259627b | gpt_image_2_6 | 1.25 | `art/reference/gladiator/shield_a/draw_03.png` | Dense redraw (batch 1, whole set): shield drawing 03 |
| f2a2fbe5-1d5f-4031-8fd9-0c3a91894049 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dizzy_a/draw_00.png` | Dense redraw (batch 1, whole set): dizzy drawing 00 |
| 7bee0343-fc97-4e2d-880a-e2144a8e93ec | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dizzy_a/draw_02.png` | Dense redraw (batch 1, whole set): dizzy drawing 02 |
| f0ce2f20-9a1f-488b-addb-762335125df0 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dizzy_a/draw_05.png` | Dense redraw (batch 1, whole set): dizzy drawing 05 |
| 08733a3e-365c-48d2-9123-34c75f0513c9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dizzy_a/draw_06.png` | Dense redraw (batch 1, whole set): dizzy drawing 06 |
| fd72bdc9-eaef-4bda-bf55-17b3efbecb68 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dizzy_a/draw_08.png` | Dense redraw (batch 1, whole set): dizzy drawing 08 |
| 3d0b8d0a-cba1-4ba4-a62d-cb5217f1b877 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dizzy_a/draw_10.png` | Dense redraw (batch 1, whole set): dizzy drawing 10 |
| 09ce2efc-817b-446d-8b73-5a540a3f176c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dizzy_a/draw_12.png` | Dense redraw (batch 1, whole set): dizzy drawing 12 |
| 2aad48ae-27a0-40b8-b4a9-1d19bb3be89f | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dizzy_a/draw_13.png` | Dense redraw (batch 1, whole set): dizzy drawing 13 |
| 7440e4eb-d893-4f79-9984-a7c468e314cb | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dizzy_a/draw_15.png` | Dense redraw (batch 1, whole set): dizzy drawing 15 |
| 3d581ddf-c3ff-476a-9b86-86abb886ed97 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dizzy_a/draw_17.png` | Dense redraw (batch 1, whole set): dizzy drawing 17 |
| d69bbb40-d518-44bb-b71e-0b196fd55e68 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dizzy_a/draw_20.png` | Dense redraw (batch 1, whole set): dizzy drawing 20 |
| 4e8da776-aba0-401b-b170-a56a4768f04a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dizzy_a/draw_22.png` | Dense redraw (batch 1, whole set): dizzy drawing 22 |
| 6ac1ea60-4abb-4391-a350-961fab6e64ad | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_f_a/draw_00.png` | Dense redraw (batch 1, whole set): roll_f drawing 00 |
| d3cefc75-6799-4e7e-a830-acb18255c50a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_f_a/draw_02.png` | Dense redraw (batch 1, whole set): roll_f drawing 02 |
| 102edfc7-bc68-41e9-b96b-144ab9edf9d0 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_f_a/draw_04.png` | Dense redraw (batch 1, whole set): roll_f drawing 04 |
| 865cb737-f572-4de5-a2ee-6999162f1340 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_f_a/draw_06.png` | Dense redraw (batch 1, whole set): roll_f drawing 06 |
| b6cf611d-7c71-4bba-945d-cf46b9809a60 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_f_a/draw_08.png` | Dense redraw (batch 1, whole set): roll_f drawing 08 |
| 8e45acf8-e5e7-457f-b857-eec3e38fdf9b | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_f_a/draw_10.png` | Dense redraw (batch 1, whole set): roll_f drawing 10 |
| 7579e5d2-d376-4d67-a526-266d8e443239 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_f_a/draw_12.png` | Dense redraw (batch 1, whole set): roll_f drawing 12 |
| 4dce46d2-6a6d-4aaa-bf98-6d939c5b0cbc | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_f_a/draw_13.png` | Dense redraw (batch 1, whole set): roll_f drawing 13 |
| 1f3d0cbe-0a70-418f-81dc-1ce27aabf4c3 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_f_a/draw_15.png` | Dense redraw (batch 1, whole set): roll_f drawing 15 |
| 62150d87-b02e-4393-9648-f3b16a110206 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_f_a/draw_17.png` | Dense redraw (batch 1, whole set): roll_f drawing 17 |
| 7136a1b5-03d3-4f25-9029-e0031a86e02c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_f_a/draw_19.png` | Dense redraw (batch 1, whole set): roll_f drawing 19 |
| 94a1e4a6-e25e-4e5b-9eef-ddb57fd242d4 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_f_a/draw_21.png` | Dense redraw (batch 1, whole set): roll_f drawing 21 |
| 16e1f194-68c1-46f8-927c-ac2a899f8808 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_f_a/draw_22.png` | Dense redraw (batch 1, whole set): roll_f drawing 22 |
| fd33cd0c-8465-45ce-8e4f-0a7aa58e1d25 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_b_a/draw_00.png` | Dense redraw (batch 1, whole set): roll_b drawing 00 |
| bec95758-f7d8-4d6a-b546-23530a1ce1af | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_b_a/draw_02.png` | Dense redraw (batch 1, whole set): roll_b drawing 02 |
| b47b0566-813a-425d-b9ff-6794b1210d65 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_b_a/draw_04.png` | Dense redraw (batch 1, whole set): roll_b drawing 04 |
| 0534d59a-5d8b-47c0-9f2a-e43de62aec34 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_b_a/draw_06.png` | Dense redraw (batch 1, whole set): roll_b drawing 06 |
| 49d000cf-a375-42b4-9bb6-1f7ed5238ae4 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_b_a/draw_08.png` | Dense redraw (batch 1, whole set): roll_b drawing 08 |
| 92a9a07d-c97a-4b16-ab88-962e23f31e98 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_b_a/draw_10.png` | Dense redraw (batch 1, whole set): roll_b drawing 10 |
| cb96f1ca-a713-4051-af22-e5414e9cf46c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_b_a/draw_12.png` | Dense redraw (batch 1, whole set): roll_b drawing 12 |
| 98558fc8-d02d-473e-8156-d2bdb715de12 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_b_a/draw_13.png` | Dense redraw (batch 1, whole set): roll_b drawing 13 |
| fc30fcbc-8eac-4b3f-807b-019f6e01c862 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_b_a/draw_14.png` | Dense redraw (batch 1, whole set): roll_b drawing 14 |
| 3589ee1a-37ac-4aee-a0c0-00383e3c1169 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_b_a/draw_16.png` | Dense redraw (batch 1, whole set): roll_b drawing 16 |
| ee49e311-7a2a-4ab1-8fc2-55e26d3c55f9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_b_a/draw_18.png` | Dense redraw (batch 1, whole set): roll_b drawing 18 |
| 068b46e7-ae1f-4daf-bad6-e2152e276ba3 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_b_a/draw_20.png` | Dense redraw (batch 1, whole set): roll_b drawing 20 |
| 6a581c7a-2687-4f8b-ad3b-ee4dfbf51140 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_b_a/draw_22.png` | Dense redraw (batch 1, whole set): roll_b drawing 22 |
| 9cc10931-21ab-4fb5-b20c-1efa91fb07fb | gpt_image_2_6 | 1.25 | `art/reference/gladiator/roll_b_a/draw_24.png` | Dense redraw (batch 1, whole set): roll_b drawing 24 |
| 3531c072-a0e0-4fea-b962-6fc7c5eac294 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/spot_dodge_a/draw_00.png` | Dense redraw (batch 1, whole set): spot_dodge drawing 00 |
| 3b40508c-cbef-438b-84b2-975f556115cb | gpt_image_2_6 | 1.25 | `art/reference/gladiator/spot_dodge_a/draw_02.png` | Dense redraw (batch 1, whole set): spot_dodge drawing 02 |
| 3f69f42c-97bb-4e94-a5ba-7378f6d6b3ba | gpt_image_2_6 | 1.25 | `art/reference/gladiator/spot_dodge_a/draw_03.png` | Dense redraw (batch 1, whole set): spot_dodge drawing 03 |
| f082c787-fdd8-47b7-8aa5-8a44535ebb35 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/spot_dodge_a/draw_05.png` | Dense redraw (batch 1, whole set): spot_dodge drawing 05 |
| 743b2085-d320-4ee5-b6f8-40faa3df3750 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/spot_dodge_a/draw_07.png` | Dense redraw (batch 1, whole set): spot_dodge drawing 07 |
| e0d81c7b-a5c4-4d91-ad65-b8312bda25ff | gpt_image_2_6 | 1.25 | `art/reference/gladiator/spot_dodge_a/draw_09.png` | Dense redraw (batch 1, whole set): spot_dodge drawing 09 |
| 8eaaad5d-a99d-47a7-b8b9-0d4f2146f215 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/spot_dodge_a/draw_11.png` | Dense redraw (batch 1, whole set): spot_dodge drawing 11 |
| 7c86034c-15af-4d11-9137-462a4e05f238 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/spot_dodge_a/draw_15.png` | Dense redraw (batch 1, whole set): spot_dodge drawing 15 |
| 397bbe48-90ec-4489-95e1-a0a0118e0d70 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/spot_dodge_a/draw_17.png` | Dense redraw (batch 1, whole set): spot_dodge drawing 17 |
| c2287a9c-f674-4ff8-a41f-87633a3919e1 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/spot_dodge_a/draw_19.png` | Dense redraw (batch 1, whole set): spot_dodge drawing 19 |
| ddac29ed-ab5f-4f11-9c66-96ea35ce4896 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/spot_dodge_a/draw_20.png` | Dense redraw (batch 1, whole set): spot_dodge drawing 20 |
| b6ca21f2-8620-43b0-b820-ac4ec79498be | gpt_image_2_6 | 1.25 | `art/reference/gladiator/hit_a/draw_00.png` | Dense redraw (batch 1, whole set): hit drawing 00 |
| 4ca521a4-dceb-446f-84fa-4bed4fba6983 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/hit_a/draw_04.png` | Dense redraw (batch 1, whole set): hit drawing 04 |
| f822136a-2b0e-437b-ad72-755ecd87a4d1 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/hit_a/draw_06.png` | Dense redraw (batch 1, whole set): hit drawing 06 |
| c9e301c4-f72d-4812-8b59-55ca52be3567 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/hit_a/draw_08.png` | Dense redraw (batch 1, whole set): hit drawing 08 |
| eeedcf87-f7ae-42c1-9eb1-9e459e9cae11 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/hit_a/draw_10.png` | Dense redraw (batch 1, whole set): hit drawing 10 |
| f2dd73f2-ad69-4d9c-8e87-e66f5810af2c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/hit_a/draw_12.png` | Dense redraw (batch 1, whole set): hit drawing 12 |
| f904780d-a516-4c5e-8af8-b3309485ceab | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab2_a/draw_02.png` | Dense redraw (batch 1, whole set): jab2 drawing 02 |
| 3d1dafe9-9db5-4aee-a010-3fa6f8348ece | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab2_a/draw_04.png` | Dense redraw (batch 1, whole set): jab2 drawing 04 |
| 35a775e1-4947-41f2-88ea-5a4bd389e2b9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab2_a/draw_05.png` | Dense redraw (batch 1, whole set): jab2 drawing 05 |
| dbeb9d13-4b42-433c-a253-257b42bb728c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab2_a/draw_07.png` | Dense redraw (batch 1, whole set): jab2 drawing 07 |
| d7721755-867b-4cfb-8de9-6b5ef896a5d6 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab2_a/draw_09.png` | Dense redraw (batch 1, whole set): jab2 drawing 09 |
| 893532c9-ac5b-40f7-91ce-77e25d46e3ba | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab2_a/draw_11.png` | Dense redraw (batch 1, whole set): jab2 drawing 11 |
| 4324e500-089c-4ba1-bfd5-9128d03bda82 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab2_a/draw_13.png` | Dense redraw (batch 1, whole set): jab2 drawing 13 |
| 5c0400aa-a28f-41cd-af98-91f60c16c904 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab2_a/draw_15.png` | Dense redraw (batch 1, whole set): jab2 drawing 15 |
| 39ef78a3-e293-4370-89d0-4c289cef19d5 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab3_a/draw_01.png` | Dense redraw (batch 1, whole set): jab3 drawing 01 |
| c59e0890-4e99-4f3c-b11e-21de11b80420 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab3_a/draw_03.png` | Dense redraw (batch 1, whole set): jab3 drawing 03 |
| 321b4faf-f399-4415-8605-d862b8433c15 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab3_a/draw_04.png` | Dense redraw (batch 1, whole set): jab3 drawing 04 |
| 4b439fe3-7d57-4310-8538-46ac4a5a18e4 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab3_a/draw_05.png` | Dense redraw (batch 1, whole set): jab3 drawing 05 |
| 6b77a375-49fa-4468-8a68-34d6727e1f54 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab3_a/draw_07.png` | Dense redraw (batch 1, whole set): jab3 drawing 07 |
| 51bf06ed-c23e-49b7-9f45-71eb6009ef6f | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab3_a/draw_09.png` | Dense redraw (batch 1, whole set): jab3 drawing 09 |
| 09a5cbab-11fe-4926-b1d4-ddc3c182b5f3 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab3_a/draw_11.png` | Dense redraw (batch 1, whole set): jab3 drawing 11 |
| 480389a0-246c-4917-b68d-8d8094fbf1ec | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab3_a/draw_13.png` | Dense redraw (batch 1, whole set): jab3 drawing 13 |
| 52415b8d-bb39-454c-bedc-d7417c3c3dea | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab3_a/draw_15.png` | Dense redraw (batch 1, whole set): jab3 drawing 15 |
| bcf508f7-a77d-458e-8d04-031774815f71 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab3_a/draw_17.png` | Dense redraw (batch 1, whole set): jab3 drawing 17 |
| 7a1370c9-1fcc-4a2d-a1e1-d2bb3ff7641f | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab3_a/draw_19.png` | Dense redraw (batch 1, whole set): jab3 drawing 19 |
| 6b604bb2-45fa-45b0-a729-998069d3600a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab3_a/draw_21.png` | Dense redraw (batch 1, whole set): jab3 drawing 21 |
| 2a38e4af-7cb6-441b-9c94-a317bd39dfc8 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab3_a/draw_23.png` | Dense redraw (batch 1, whole set): jab3 drawing 23 |
| a7b0b042-dde1-4d27-acd0-66b8c8829ba9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab3_a/draw_25.png` | Dense redraw (batch 1, whole set): jab3 drawing 25 |
| b06dd53f-e6e9-4023-b466-84ccb5d60e99 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/jab3_a/draw_27.png` | Dense redraw (batch 1, whole set): jab3 drawing 27 |
| 8dbf4f84-3fa1-4976-8861-5080ea1920c5 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ftilt_a/draw_02.png` | Dense redraw (batch 1, whole set): ftilt drawing 02 |
| 980b91ce-4941-4d49-bb1c-af2797d19c11 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ftilt_a/draw_03.png` | Dense redraw (batch 1, whole set): ftilt drawing 03 |
| da3009c0-e1f9-4401-a4fa-5378af3c9abd | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ftilt_a/draw_05.png` | Dense redraw (batch 1, whole set): ftilt drawing 05 |
| 476ca931-2cc0-4852-8f60-ff7db3f1a079 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ftilt_a/draw_07.png` | Dense redraw (batch 1, whole set): ftilt drawing 07 |
| 7affdf6c-1241-46eb-988b-df04c3ad11d4 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ftilt_a/draw_09.png` | Dense redraw (batch 1, whole set): ftilt drawing 09 |
| 499210e5-d682-4b0b-9858-5f931e42fe54 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ftilt_a/draw_11.png` | Dense redraw (batch 1, whole set): ftilt drawing 11 |
| 5ce0aca0-6bce-4264-a5d9-fea3eaeddfec | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ftilt_a/draw_12.png` | Dense redraw (batch 1, whole set): ftilt drawing 12 |
| fbc88033-9bfc-4d80-9ee0-65d5e80f7bbc | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ftilt_a/draw_14.png` | Dense redraw (batch 1, whole set): ftilt drawing 14 |
| 7ed2ed83-5f8e-46bd-af1c-31ad388469e5 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ftilt_a/draw_16.png` | Dense redraw (batch 1, whole set): ftilt drawing 16 |
| 575ea33d-e449-4438-8894-da64b223810e | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ftilt_a/draw_18.png` | Dense redraw (batch 1, whole set): ftilt drawing 18 |
| 54ef1e07-e63d-4deb-af3c-ff801b8906a7 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ftilt_a/draw_20.png` | Dense redraw (batch 1, whole set): ftilt drawing 20 |
| 38b5ab01-5edf-423b-91f8-3ce516c086ae | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ftilt_a/draw_22.png` | Dense redraw (batch 1, whole set): ftilt drawing 22 |
| b8661828-99e6-439c-ae4a-1984e3befbf7 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ftilt_a/draw_24.png` | Dense redraw (batch 1, whole set): ftilt drawing 24 |
| ff4ee0ce-a151-4e9d-ad49-0acd951e7570 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ftilt_a/draw_26.png` | Dense redraw (batch 1, whole set): ftilt drawing 26 |
| 02305c3c-567d-4021-aca0-4122d8867f62 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/utilt_a/draw_01.png` | Dense redraw (batch 1, whole set): utilt drawing 01 |
| f41ca270-61a8-42f0-9a8c-57d4ea8868b0 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/utilt_a/draw_03.png` | Dense redraw (batch 1, whole set): utilt drawing 03 |
| 0473944e-2e65-4957-b311-5dc66cebbb37 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/utilt_a/draw_05.png` | Dense redraw (batch 1, whole set): utilt drawing 05 |
| ec405d91-1451-45a9-bd56-4e6383d6b978 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/utilt_a/draw_07.png` | Dense redraw (batch 1, whole set): utilt drawing 07 |
| b19c32e0-2be4-4f00-8957-bb91d41db7f7 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/utilt_a/draw_09.png` | Dense redraw (batch 1, whole set): utilt drawing 09 |
| a587e04f-78d8-4603-9c3c-7e7ea749a3fb | gpt_image_2_6 | 1.25 | `art/reference/gladiator/utilt_a/draw_11.png` | Dense redraw (batch 1, whole set): utilt drawing 11 |
| bbdd7b0b-5f4e-4a8c-9f12-9f603292c5be | gpt_image_2_6 | 1.25 | `art/reference/gladiator/utilt_a/draw_13.png` | Dense redraw (batch 1, whole set): utilt drawing 13 |
| bb9b39f8-fe39-4a20-9be0-66fba4692c12 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/utilt_a/draw_15.png` | Dense redraw (batch 1, whole set): utilt drawing 15 |
| 0c968927-0b83-4f35-a4db-9374565947e5 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/utilt_a/draw_17.png` | Dense redraw (batch 1, whole set): utilt drawing 17 |
| 509cd2f4-e3fe-4d54-8b1f-f9976acb597c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/utilt_a/draw_19.png` | Dense redraw (batch 1, whole set): utilt drawing 19 |
| 0cbf7471-ce07-4765-b160-0e832f285a01 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/utilt_a/draw_21.png` | Dense redraw (batch 1, whole set): utilt drawing 21 |
| 811818d9-7c58-4d9d-b3b8-a07804a571a7 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/utilt_a/draw_23.png` | Dense redraw (batch 1, whole set): utilt drawing 23 |
| 97b446a8-f1ee-49ce-832a-f2d6e349944f | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dtilt_a/draw_01.png` | Dense redraw (batch 1, whole set): dtilt drawing 01 |
| 941706af-5d52-42cf-acbf-6fecf29005fa | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dtilt_a/draw_03.png` | Dense redraw (batch 1, whole set): dtilt drawing 03 |
| 7c4f210a-0d24-460c-9357-a85e97d702a2 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dtilt_a/draw_05.png` | Dense redraw (batch 1, whole set): dtilt drawing 05 |
| 51b25bcc-d455-4ec9-ab17-a57753dc9f52 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dtilt_a/draw_06.png` | Dense redraw (batch 1, whole set): dtilt drawing 06 |
| 90904dd7-8821-4d5d-b43d-881cbd13b0b7 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dtilt_a/draw_07.png` | Dense redraw (batch 1, whole set): dtilt drawing 07 |
| a4d0d329-8164-4b91-8e5f-34019230e94b | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dtilt_a/draw_09.png` | Dense redraw (batch 1, whole set): dtilt drawing 09 |
| b5d4a359-d56a-4e14-990d-b9b6909f916c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dtilt_a/draw_11.png` | Dense redraw (batch 1, whole set): dtilt drawing 11 |
| 3b8b2a58-1338-41e5-bf83-d37ab0a3261f | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dtilt_a/draw_13.png` | Dense redraw (batch 1, whole set): dtilt drawing 13 |
| b3eb0ed0-9e08-4fc6-8fa0-94e3078f803f | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dtilt_a/draw_15.png` | Dense redraw (batch 1, whole set): dtilt drawing 15 |
| 07900d48-e773-4a83-b127-49e779f3e5f5 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dtilt_a/draw_17.png` | Dense redraw (batch 1, whole set): dtilt drawing 17 |
| 5bbef0c0-b42e-4365-ba94-29be9c258391 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dash_attack_a/draw_00.png` | Dense redraw (batch 1, whole set): dash_attack drawing 00 |
| f7c737f9-3239-454c-8774-1872af9bcbe7 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dash_attack_a/draw_02.png` | Dense redraw (batch 1, whole set): dash_attack drawing 02 |
| 667c2a76-da11-4dea-900e-d7b8c7c73a47 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dash_attack_a/draw_04.png` | Dense redraw (batch 1, whole set): dash_attack drawing 04 |
| fd33e498-855d-43f4-a608-1638644eb5f5 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dash_attack_a/draw_06.png` | Dense redraw (batch 1, whole set): dash_attack drawing 06 |
| 981d4972-0362-4c8e-b23e-ceb8af7769a6 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dash_attack_a/draw_07.png` | Dense redraw (batch 1, whole set): dash_attack drawing 07 |
| d23a95bd-a016-4d48-baea-9215b75f0377 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dash_attack_a/draw_09.png` | Dense redraw (batch 1, whole set): dash_attack drawing 09 |
| 19cfc75f-1447-474e-afa9-0932bb1bd123 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dash_attack_a/draw_11.png` | Dense redraw (batch 1, whole set): dash_attack drawing 11 |
| a99624d2-76fe-4e20-98c7-fb60ecfd6775 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dash_attack_a/draw_13.png` | Dense redraw (batch 1, whole set): dash_attack drawing 13 |
| bdb8b52f-b7b9-4179-8aa0-0cee489c0bbc | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dash_attack_a/draw_15.png` | Dense redraw (batch 1, whole set): dash_attack drawing 15 |
| 20a88595-7af7-4ef9-857e-494dd91ff8cf | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dash_attack_a/draw_17.png` | Dense redraw (batch 1, whole set): dash_attack drawing 17 |
| 4067ad87-814b-4cdf-91cf-3f336cd01887 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dash_attack_a/draw_21.png` | Dense redraw (batch 1, whole set): dash_attack drawing 21 |
| 7ae4eff6-2d2e-4511-b21f-f636d0d97f8d | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dash_attack_a/draw_23.png` | Dense redraw (batch 1, whole set): dash_attack drawing 23 |
| 29ce6f75-78c2-40da-b35b-dd7e4e5496d6 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dash_attack_a/draw_25.png` | Dense redraw (batch 1, whole set): dash_attack drawing 25 |
| 017289a9-026f-46ec-9797-2996916952d2 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dash_attack_a/draw_27.png` | Dense redraw (batch 1, whole set): dash_attack drawing 27 |
| f030f498-1b7a-455e-895e-93387a6e39f1 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dash_attack_a/draw_28.png` | Dense redraw (batch 1, whole set): dash_attack drawing 28 |
| 5a6e0bb7-5e31-4151-abb8-7af88854eb6a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_00.png` | Dense redraw (batch 1, whole set): fsmash drawing 00 |
| 8428b912-133f-4d8f-b271-f843eba5d457 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_02.png` | Dense redraw (batch 1, whole set): fsmash drawing 02 |
| ced0c8d8-8921-4348-ae3f-00f87b5f1581 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_04.png` | Dense redraw (batch 1, whole set): fsmash drawing 04 |
| a8936a39-bc8a-4b5e-b75b-102b133bb6a7 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_06.png` | Dense redraw (batch 1, whole set): fsmash drawing 06 |
| 0ead578e-2e39-4e0b-83d1-880b5bca8202 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_07.png` | Dense redraw (batch 1, whole set): fsmash drawing 07 |
| a625273e-47f7-4fc8-ac4a-8c09c9d2a4aa | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_09.png` | Dense redraw (batch 1, whole set): fsmash drawing 09 |
| f1e579de-e050-4a6b-831c-96ba25ccf8f1 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_10.png` | Dense redraw (batch 1, whole set): fsmash drawing 10 |
| 582c6912-0537-45cf-9f7b-3d008fc83787 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_12.png` | Dense redraw (batch 1, whole set): fsmash drawing 12 |
| 7d49b314-2bf0-4e67-a0bc-dde556449f18 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_14.png` | Dense redraw (batch 1, whole set): fsmash drawing 14 |
| c6edaf28-5f6d-4ab0-b10a-ab011a6fb461 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_16.png` | Dense redraw (batch 1, whole set): fsmash drawing 16 |
| 87e7c292-6c1a-42d0-8d16-b5c4f106817d | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_18.png` | Dense redraw (batch 1, whole set): fsmash drawing 18 |
| 5abd5427-8dac-4065-ab43-e75638ee1a5d | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_20.png` | Dense redraw (batch 1, whole set): fsmash drawing 20 |
| 72a94561-0c61-4e75-9626-4a8dfd294876 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_22.png` | Dense redraw (batch 1, whole set): fsmash drawing 22 |
| 4d64251b-dbff-46d0-9d26-1ac3bd387a1c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_23.png` | Dense redraw (batch 1, whole set): fsmash drawing 23 |
| 6c866f31-8f4a-47e0-8cb6-44d0879aa6bf | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_25.png` | Dense redraw (batch 1, whole set): fsmash drawing 25 |
| a92d29af-5788-4bc2-a636-a75580a579bf | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_27.png` | Dense redraw (batch 1, whole set): fsmash drawing 27 |
| ef763602-be62-4dd4-8a44-e79da3a5ea60 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_29.png` | Dense redraw (batch 1, whole set): fsmash drawing 29 |
| 2c17f78b-3c0b-4dd8-bfb0-f7364a4a0741 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_31.png` | Dense redraw (batch 1, whole set): fsmash drawing 31 |
| e1e787e4-9574-40f4-93d2-15c59f832c1a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_33.png` | Dense redraw (batch 1, whole set): fsmash drawing 33 |
| e077300d-c45d-4b7d-9452-67d27eeb598d | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_35.png` | Dense redraw (batch 1, whole set): fsmash drawing 35 |
| cc55355e-32b2-4da8-87ed-07c27f2dfe55 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_37.png` | Dense redraw (batch 1, whole set): fsmash drawing 37 |
| 2f8d04e3-c8c1-4a27-be21-0238ef88e427 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_39.png` | Dense redraw (batch 1, whole set): fsmash drawing 39 |
| 6cf00f32-bf57-4ddf-bdbd-be65c1569ab4 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_02.png` | Dense redraw (batch 1, whole set): usmash drawing 02 |
| 25120335-fc5f-48a9-becc-75cfa9a1ec51 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_03.png` | Dense redraw (batch 1, whole set): usmash drawing 03 |
| 41266f1b-608f-47a6-913c-5eacd0afb010 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_04.png` | Dense redraw (batch 1, whole set): usmash drawing 04 |
| b5eee404-04a9-4df3-9ecf-841ab48e5f72 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_06.png` | Dense redraw (batch 1, whole set): usmash drawing 06 |
| 89a363c1-3da7-42a6-9b6a-3d8e853b117e | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_07.png` | Dense redraw (batch 1, whole set): usmash drawing 07 |
| f454c706-ee77-4ee2-b539-f1f89c75a706 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_08.png` | Dense redraw (batch 1, whole set): usmash drawing 08 |
| 75a77532-b0fa-4d7f-972b-f1b4336fa6de | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_10.png` | Dense redraw (batch 1, whole set): usmash drawing 10 |
| d70db67f-f826-4d22-964f-a732920d90f9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_12.png` | Dense redraw (batch 1, whole set): usmash drawing 12 |
| 978e6288-90c6-4c13-b2a2-d386c4fce5c8 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_14.png` | Dense redraw (batch 1, whole set): usmash drawing 14 |
| ed54aca0-0242-4947-84a6-e65c8dd57394 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_16.png` | Dense redraw (batch 1, whole set): usmash drawing 16 |
| 8da13cfd-0c67-4c68-8dcb-3a404d174863 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_18.png` | Dense redraw (batch 1, whole set): usmash drawing 18 |
| 49994514-e986-4bca-afd0-359c2f87cf77 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_20.png` | Dense redraw (batch 1, whole set): usmash drawing 20 |
| aef49d87-e3c4-4c71-a0a2-60a9921c88c4 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_22.png` | Dense redraw (batch 1, whole set): usmash drawing 22 |
| ffbd4a25-4d10-430c-851c-4dd834a57ae5 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_24.png` | Dense redraw (batch 1, whole set): usmash drawing 24 |
| d37e51f3-3596-4d11-bef9-c1198278a197 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_25.png` | Dense redraw (batch 1, whole set): usmash drawing 25 |
| ec7e1b07-dea3-407e-bea8-6f1d1c2c3d87 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_27.png` | Dense redraw (batch 1, whole set): usmash drawing 27 |
| 53e38f61-05d6-4aff-8e07-11bc30366058 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_29.png` | Dense redraw (batch 1, whole set): usmash drawing 29 |
| 923f5361-057c-49cb-859e-1e3a52ebb839 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_31.png` | Dense redraw (batch 1, whole set): usmash drawing 31 |
| 230af8d0-29b4-4bc2-a509-bf73241e2b73 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_33.png` | Dense redraw (batch 1, whole set): usmash drawing 33 |
| b38ae77c-81a1-4768-8115-e37e7bb63b5c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_35.png` | Dense redraw (batch 1, whole set): usmash drawing 35 |
| 3720b236-b844-44da-bad1-3acdffb97832 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_02.png` | Dense redraw (batch 1, whole set): dsmash drawing 02 |
| 85e0f2cb-5f28-4be0-9306-3869dddd71f5 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_04.png` | Dense redraw (batch 1, whole set): dsmash drawing 04 |
| d07fcd9a-cf4d-4578-af0a-c828ec4bf110 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_06.png` | Dense redraw (batch 1, whole set): dsmash drawing 06 |
| 7f397618-287a-4dc1-9b8e-fd72f9c5563f | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_08.png` | Dense redraw (batch 1, whole set): dsmash drawing 08 |
| f4111884-7ea1-419d-b62a-742bcf15d75c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_10.png` | Dense redraw (batch 1, whole set): dsmash drawing 10 |
| 82e5b6a2-a503-42fb-98e7-b5e9ea79cbf7 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_12.png` | Dense redraw (batch 1, whole set): dsmash drawing 12 |
| 8a8a3920-ed3e-4fd4-8075-659353d05231 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_14.png` | Dense redraw (batch 1, whole set): dsmash drawing 14 |
| 27e81758-d68c-42ae-a9ac-8a7b75634d12 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_16.png` | Dense redraw (batch 1, whole set): dsmash drawing 16 |
| 023955b6-0a4a-4d3b-b953-dfa7a59d3ef8 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_18.png` | Dense redraw (batch 1, whole set): dsmash drawing 18 |
| 6847f5b0-497a-43bf-af07-c8c6afd5a3e3 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_20.png` | Dense redraw (batch 1, whole set): dsmash drawing 20 |
| fc1fd184-d170-4bb0-ab9b-9cd711153cd5 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_22.png` | Dense redraw (batch 1, whole set): dsmash drawing 22 |
| 39a4abc6-bc12-41ff-808e-1a9c124988fc | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_24.png` | Dense redraw (batch 1, whole set): dsmash drawing 24 |
| 295f7d51-7611-40de-9aed-4fed75123cb5 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_26.png` | Dense redraw (batch 1, whole set): dsmash drawing 26 |
| feb3e1dc-b0c2-4fbe-93ec-8a7453a14d73 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_28.png` | Dense redraw (batch 1, whole set): dsmash drawing 28 |
| 64057cdf-c669-43c3-b47b-a212ae6faee9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_30.png` | Dense redraw (batch 1, whole set): dsmash drawing 30 |
| 7e547e76-65be-4948-99fd-f34014a58ba9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_32.png` | Dense redraw (batch 1, whole set): dsmash drawing 32 |
| ebccde21-7b76-4a7d-b1aa-42a14a4cc38a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_34.png` | Dense redraw (batch 1, whole set): dsmash drawing 34 |
| 9e6ee4d0-c0c2-4522-8537-647e67f9a18b | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_36.png` | Dense redraw (batch 1, whole set): dsmash drawing 36 |
| 914408ec-c89f-416e-995d-9702a16410c4 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_38.png` | Dense redraw (batch 1, whole set): dsmash drawing 38 |
| f6985359-fe2b-4a98-a48b-2c3e813d172e | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_40.png` | Dense redraw (batch 1, whole set): dsmash drawing 40 |
| 596a7475-e41a-4e55-b602-ca709eb31cfe | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_42.png` | Dense redraw (batch 1, whole set): dsmash drawing 42 |
| 5ad6409f-1689-4629-a2a1-4ff8845657c2 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_44.png` | Dense redraw (batch 1, whole set): dsmash drawing 44 |
| 9d8fcb49-82af-41d3-82d9-27ad4fa092c1 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/nair_a/draw_00.png` | Dense redraw (batch 1, whole set): nair drawing 00 |
| 5b1645a3-421a-419b-ad92-0b9a868b7ce2 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/nair_a/draw_02.png` | Dense redraw (batch 1, whole set): nair drawing 02 |
| dbea467f-7768-485a-8d94-241d4fb819b2 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/nair_a/draw_03.png` | Dense redraw (batch 1, whole set): nair drawing 03 |
| 063b6b1a-c371-4da4-80c8-a693595c2ccb | gpt_image_2_6 | 1.25 | `art/reference/gladiator/nair_a/draw_04.png` | Dense redraw (batch 1, whole set): nair drawing 04 |
| e704b253-3a6c-4767-9d87-092bce4a474f | gpt_image_2_6 | 1.25 | `art/reference/gladiator/nair_a/draw_06.png` | Dense redraw (batch 1, whole set): nair drawing 06 |
| 966474cb-ad47-4295-b207-7105f38457e1 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/nair_a/draw_08.png` | Dense redraw (batch 1, whole set): nair drawing 08 |
| 931d98f9-9aee-47c3-b7de-6b478119a440 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/nair_a/draw_10.png` | Dense redraw (batch 1, whole set): nair drawing 10 |
| 12c1fff3-da33-45a1-93c0-9a93de55f33a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/nair_a/draw_12.png` | Dense redraw (batch 1, whole set): nair drawing 12 |
| e0095a18-7e6c-427c-82e9-f546e81a3d06 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/nair_a/draw_14.png` | Dense redraw (batch 1, whole set): nair drawing 14 |
| 1e9da7c7-e9cb-4d48-a52c-e29e98ed5313 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/nair_a/draw_16.png` | Dense redraw (batch 1, whole set): nair drawing 16 |
| bf377359-edc1-433e-961c-17c42b541dc0 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/nair_a/draw_18.png` | Dense redraw (batch 1, whole set): nair drawing 18 |
| 88a0a4bf-2cf3-4f07-9633-a4038a858b56 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/nair_a/draw_20.png` | Dense redraw (batch 1, whole set): nair drawing 20 |
| 80114284-9049-4d93-ba30-c6a022bedea9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/nair_a/draw_22.png` | Dense redraw (batch 1, whole set): nair drawing 22 |
| 846d783b-f629-44e3-97fb-03cf3ebaafb3 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/nair_a/draw_24.png` | Dense redraw (batch 1, whole set): nair drawing 24 |
| a5a89544-a798-4547-9752-bef2d973522b | gpt_image_2_6 | 1.25 | `art/reference/gladiator/nair_a/draw_26.png` | Dense redraw (batch 1, whole set): nair drawing 26 |
| bdc5886f-28b6-47a0-bc17-3f26f0ed1c4c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/nair_a/draw_28.png` | Dense redraw (batch 1, whole set): nair drawing 28 |
| 8e7cfc6a-96e5-4ec0-a22f-de870bd7a1c1 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/nair_a/draw_30.png` | Dense redraw (batch 1, whole set): nair drawing 30 |
| 4d247615-9965-49e8-b62b-37cd2c2ef008 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fair_a/draw_02.png` | Dense redraw (batch 1, whole set): fair drawing 02 |
| 8f392bd3-e211-4464-8672-9bb6c8f3aaaf | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fair_a/draw_03.png` | Dense redraw (batch 1, whole set): fair drawing 03 |
| e6e12917-7741-4de2-aeb3-f9fc8e73f78c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fair_a/draw_04.png` | Dense redraw (batch 1, whole set): fair drawing 04 |
| ff643c71-7867-4bbf-856c-648b4aa5c893 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fair_a/draw_06.png` | Dense redraw (batch 1, whole set): fair drawing 06 |
| e922ce8d-8e33-43af-bb69-fd82666655cc | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fair_a/draw_08.png` | Dense redraw (batch 1, whole set): fair drawing 08 |
| bf7e7710-4dbc-4b21-baf5-0ce66d5f9eb0 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fair_a/draw_10.png` | Dense redraw (batch 1, whole set): fair drawing 10 |
| 6a634f9c-cf1d-4add-a8c3-6875c76e37f8 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fair_a/draw_12.png` | Dense redraw (batch 1, whole set): fair drawing 12 |
| 7d93e436-5c8b-4a61-a16a-23ef8be49488 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fair_a/draw_14.png` | Dense redraw (batch 1, whole set): fair drawing 14 |
| aaeafeb6-3fea-4276-9c4b-26fd9e41f6c8 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fair_a/draw_16.png` | Dense redraw (batch 1, whole set): fair drawing 16 |
| b22f6c0f-afbf-4b4d-a8cc-83b42823d932 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fair_a/draw_18.png` | Dense redraw (batch 1, whole set): fair drawing 18 |
| c5a6f2bd-a1d1-4e8a-953c-430b5089c6f9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fair_a/draw_20.png` | Dense redraw (batch 1, whole set): fair drawing 20 |
| 6d2c221f-29be-49b7-a667-919fe22a540b | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fair_a/draw_21.png` | Dense redraw (batch 1, whole set): fair drawing 21 |
| ca347941-f997-44f4-a59f-304666472e91 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/bair_a/draw_01.png` | Dense redraw (batch 1, whole set): bair drawing 01 |
| 341e293e-3c7b-4d45-a237-1cb206696ed8 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/bair_a/draw_03.png` | Dense redraw (batch 1, whole set): bair drawing 03 |
| bcc6d745-cecb-407e-b6f8-3fb0d5633654 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/bair_a/draw_05.png` | Dense redraw (batch 1, whole set): bair drawing 05 |
| 93b59ede-7f29-43c0-b9da-47526348e3bd | gpt_image_2_6 | 1.25 | `art/reference/gladiator/bair_a/draw_07.png` | Dense redraw (batch 1, whole set): bair drawing 07 |
| 07fe6cdc-b7e7-45ce-88bc-ed6b0785f5cf | gpt_image_2_6 | 1.25 | `art/reference/gladiator/bair_a/draw_09.png` | Dense redraw (batch 1, whole set): bair drawing 09 |
| 35918119-4857-4520-85b3-24deed543d63 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/bair_a/draw_11.png` | Dense redraw (batch 1, whole set): bair drawing 11 |
| ff99684d-59eb-40dd-8867-7cd47af20566 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/bair_a/draw_13.png` | Dense redraw (batch 1, whole set): bair drawing 13 |
| 8f25a226-2c7b-4b10-bec6-8c4da1968f36 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/bair_a/draw_15.png` | Dense redraw (batch 1, whole set): bair drawing 15 |
| 40f22107-e61b-4541-8f06-ce9f086b8046 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/bair_a/draw_17.png` | Dense redraw (batch 1, whole set): bair drawing 17 |
| ae958dda-5e4b-416c-b6c3-bf321cef9ace | gpt_image_2_6 | 1.25 | `art/reference/gladiator/bair_a/draw_19.png` | Dense redraw (batch 1, whole set): bair drawing 19 |
| 5ba6c045-f41d-4df7-a942-f68ad9cae5b4 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/bair_a/draw_20.png` | Dense redraw (batch 1, whole set): bair drawing 20 |
| 551c1397-5f69-485b-94de-74a977ee1a93 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/uair_a/draw_01.png` | Dense redraw (batch 1, whole set): uair drawing 01 |
| 48928d0f-9a4b-4a9a-a376-159a680576fb | gpt_image_2_6 | 1.25 | `art/reference/gladiator/uair_a/draw_03.png` | Dense redraw (batch 1, whole set): uair drawing 03 |
| 4760ca88-a614-4897-ab1a-834d0a519913 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/uair_a/draw_05.png` | Dense redraw (batch 1, whole set): uair drawing 05 |
| 2f997d9e-b0a9-47f4-8f5d-59a8ac6bb0f4 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/uair_a/draw_07.png` | Dense redraw (batch 1, whole set): uair drawing 07 |
| 3bb99f8b-5a87-4c26-9747-d1133fd87746 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/uair_a/draw_09.png` | Dense redraw (batch 1, whole set): uair drawing 09 |
| 0af64669-6f44-44d2-930f-1013d5fb3e43 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/uair_a/draw_11.png` | Dense redraw (batch 1, whole set): uair drawing 11 |
| f43ad3f7-1720-4195-88ce-328773fa865c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/uair_a/draw_13.png` | Dense redraw (batch 1, whole set): uair drawing 13 |
| 772f36fc-6d62-44e2-a8e6-a5971249f352 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/uair_a/draw_15.png` | Dense redraw (batch 1, whole set): uair drawing 15 |
| 7dbbe39d-9890-44ed-bd04-ec04c9a76a70 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/uair_a/draw_17.png` | Dense redraw (batch 1, whole set): uair drawing 17 |
| 244338b3-9786-463d-9b8d-80cb33c148ad | gpt_image_2_6 | 1.25 | `art/reference/gladiator/uair_a/draw_19.png` | Dense redraw (batch 1, whole set): uair drawing 19 |
| 38039204-b593-48cd-a6cc-3473880686c1 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/uair_a/draw_20.png` | Dense redraw (batch 1, whole set): uair drawing 20 |
| 04822f88-7644-4bd8-906c-6cb81878e4e9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dair_a/draw_02.png` | Dense redraw (batch 1, whole set): dair drawing 02 |
| f9085c46-476b-4045-8f83-17a3a751116e | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dair_a/draw_04.png` | Dense redraw (batch 1, whole set): dair drawing 04 |
| 1e0274d5-a671-447a-b52a-a852f4fcb1aa | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dair_a/draw_05.png` | Dense redraw (batch 1, whole set): dair drawing 05 |
| 39a6dfd3-d584-4805-afac-165581e24830 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dair_a/draw_07.png` | Dense redraw (batch 1, whole set): dair drawing 07 |
| 2b03135d-7962-4e19-b20b-03c484d4375c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dair_a/draw_09.png` | Dense redraw (batch 1, whole set): dair drawing 09 |
| 0e577273-b909-4868-853e-1965c66ebceb | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dair_a/draw_11.png` | Dense redraw (batch 1, whole set): dair drawing 11 |
| 1c05bd10-5924-4c07-a5e2-b562c2dc4be1 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dair_a/draw_12.png` | Dense redraw (batch 1, whole set): dair drawing 12 |
| bb36ff31-11b9-461c-a1f1-00febcebccf6 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dair_a/draw_13.png` | Dense redraw (batch 1, whole set): dair drawing 13 |
| 01c7f485-e08e-428e-af90-1cc5e4517740 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dair_a/draw_15.png` | Dense redraw (batch 1, whole set): dair drawing 15 |
| 2cad7ccb-90c8-4302-8d6f-a1bd6e48ff72 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dair_a/draw_17.png` | Dense redraw (batch 1, whole set): dair drawing 17 |
| 62fdef29-21d7-449b-9290-a3ab8b19f053 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dair_a/draw_19.png` | Dense redraw (batch 1, whole set): dair drawing 19 |
| ed923504-e4f2-4f5c-b28d-8d7b0e894708 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dair_a/draw_21.png` | Dense redraw (batch 1, whole set): dair drawing 21 |
| fbdf2432-f8bd-4f04-8a01-0e3944f40e1b | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dair_a/draw_23.png` | Dense redraw (batch 1, whole set): dair drawing 23 |
| b7a60c38-1b12-4628-834b-6e970b9a7850 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dair_a/draw_25.png` | Dense redraw (batch 1, whole set): dair drawing 25 |
| 6a846e40-009b-4cc8-9d2f-6e64f731bb5a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dair_a/draw_27.png` | Dense redraw (batch 1, whole set): dair drawing 27 |
| 7254c875-4a3e-4322-9670-41b611485d76 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/turn_a/draw_00.png` | Dense redraw (batch 1, whole set): turn drawing 00 |
| baa3cd52-2dc0-41e8-8b15-4dec37a0eaf0 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/turn_a/draw_02.png` | Dense redraw (batch 1, whole set): turn drawing 02 |
| 9f235a87-0f21-4e0b-adfe-69f2f36e4ac2 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/turn_a/draw_04.png` | Dense redraw (batch 1, whole set): turn drawing 04 |
| 65313357-d3bf-4f2f-9ad6-2b26f4fb6b19 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/turn_a/draw_06.png` | Dense redraw (batch 1, whole set): turn drawing 06 |
| ef104010-f00e-4a2f-b481-01eecff5ee2d | gpt_image_2_6 | 1.25 | `art/reference/gladiator/turn_run_a/draw_00.png` | Dense redraw (batch 1, whole set): turn_run drawing 00 |
| dd2a93a8-fdf1-4b58-b3bd-6ef7c55d72c2 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/turn_run_a/draw_02.png` | Dense redraw (batch 1, whole set): turn_run drawing 02 |
| 91d736a8-cf2f-47c2-8dda-054812692178 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/turn_run_a/draw_04.png` | Dense redraw (batch 1, whole set): turn_run drawing 04 |
| f76a7717-0bac-461e-a351-506b6b24e096 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/turn_run_a/draw_06.png` | Dense redraw (batch 1, whole set): turn_run drawing 06 |
| dddf0a11-711a-418f-8080-1832dfe18582 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/turn_run_a/draw_08.png` | Dense redraw (batch 1, whole set): turn_run drawing 08 |
| f3c3fdfa-dcf9-4990-98f9-addca21cf4db | gpt_image_2_6 | 1.25 | `art/reference/gladiator/turn_run_a/draw_10.png` | Dense redraw (batch 1, whole set): turn_run drawing 10 |
| 9479f48d-742d-4e68-b7a1-8418c29835ad | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dash_a/draw_00.png` | Dense redraw (batch 1, whole set): dash drawing 00 |
| edf0abcc-0dfd-43cc-9484-ea0991b20b23 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dash_a/draw_02.png` | Dense redraw (batch 1, whole set): dash drawing 02 |
| 80731727-020e-472d-a677-81d8f62577a7 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dash_a/draw_04.png` | Dense redraw (batch 1, whole set): dash drawing 04 |
| c2a20e08-a048-4aa7-8cc3-5a84cb08760d | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dash_a/draw_06.png` | Dense redraw (batch 1, whole set): dash drawing 06 |
| 39422680-4ff8-472b-93df-2d33109d2a2d | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dash_a/draw_08.png` | Dense redraw (batch 1, whole set): dash drawing 08 |
| f023d7cc-1e40-4a8e-8b5e-a205a80b0ed3 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/landing_lag_a/draw_00.png` | Dense redraw (batch 1, whole set): landing_lag drawing 00 |
| 2a45880c-494e-4ef9-a058-bffedc5015bd | gpt_image_2_6 | 1.25 | `art/reference/gladiator/landing_lag_a/draw_02.png` | Dense redraw (batch 1, whole set): landing_lag drawing 02 |
| 380984bd-d3f8-48ef-b804-2a190efd1acd | gpt_image_2_6 | 1.25 | `art/reference/gladiator/landing_lag_a/draw_04.png` | Dense redraw (batch 1, whole set): landing_lag drawing 04 |
| c03bb885-2f88-43c1-b7d4-f90ca9cbbee5 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/landing_lag_a/draw_06.png` | Dense redraw (batch 1, whole set): landing_lag drawing 06 |
| 5c4df47e-e11a-4160-a8ae-7f7d8defac41 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/landing_lag_a/draw_08.png` | Dense redraw (batch 1, whole set): landing_lag drawing 08 |
| c5cd9401-4b47-4367-b564-747224135807 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/landing_lag_a/draw_10.png` | Dense redraw (batch 1, whole set): landing_lag drawing 10 |
| 62b4d05d-7e6c-4bc2-987f-59b825dab836 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/landing_lag_a/draw_12.png` | Dense redraw (batch 1, whole set): landing_lag drawing 12 |
| 998f58d8-9ca1-41b8-a04b-3c9e2cca52bb | gpt_image_2_6 | 1.25 | `art/reference/gladiator/landing_lag_a/draw_14.png` | Dense redraw (batch 1, whole set): landing_lag drawing 14 |
| 82f1c857-64c7-4818-8274-bcb452097cca | gpt_image_2_6 | 1.25 | `art/reference/gladiator/knockdown_a/draw_00.png` | Dense redraw (batch 1, whole set): knockdown drawing 00 |
| 70b33904-b1b1-4b0c-ac45-643a8215be8a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/knockdown_a/draw_02.png` | Dense redraw (batch 1, whole set): knockdown drawing 02 |
| 332afd22-a35f-4e3f-8160-2da3f5b4c1d4 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/knockdown_a/draw_04.png` | Dense redraw (batch 1, whole set): knockdown drawing 04 |
| 865d7f48-592f-4998-92a1-fa9f3e7cba99 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/knockdown_a/draw_06.png` | Dense redraw (batch 1, whole set): knockdown drawing 06 |
| 7758d25f-5478-4587-a276-e0989bda7505 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/knockdown_a/draw_08.png` | Dense redraw (batch 1, whole set): knockdown drawing 08 |
| 3c8dd377-3da9-4f6e-8801-f44534e46532 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/knockdown_a/draw_10.png` | Dense redraw (batch 1, whole set): knockdown drawing 10 |
| 580e2772-c7e0-42a4-87af-fc05d042adea | gpt_image_2_6 | 1.25 | `art/reference/gladiator/knockdown_a/draw_12.png` | Dense redraw (batch 1, whole set): knockdown drawing 12 |
| 04a089a5-aa29-4ff2-aae7-e53174c649d6 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/knockdown_a/draw_14.png` | Dense redraw (batch 1, whole set): knockdown drawing 14 |
| d4b2ac95-7122-4726-882c-fbe728ae1917 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/knockdown_a/draw_16.png` | Dense redraw (batch 1, whole set): knockdown drawing 16 |
| dde3f57e-db14-4312-be85-16da9fab2675 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/knockdown_a/draw_18.png` | Dense redraw (batch 1, whole set): knockdown drawing 18 |
| 37b75e2f-6165-46fd-99f3-61cb469a8f5c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/knockdown_a/draw_20.png` | Dense redraw (batch 1, whole set): knockdown drawing 20 |
| 33429491-8ee7-4253-805e-6c7a342b96bd | gpt_image_2_6 | 1.25 | `art/reference/gladiator/knockdown_a/draw_21.png` | Dense redraw (batch 1, whole set): knockdown drawing 21 |
| ff4f153b-04bf-441c-bc6c-b1540653cdb9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/down_wait_a/draw_00.png` | Dense redraw (batch 1, whole set): down_wait drawing 00 |
| da37cb06-16a5-4e02-aadc-ed002a78ef08 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/down_wait_a/draw_01.png` | Dense redraw (batch 1, whole set): down_wait drawing 01 |
| 62f2fa86-f30d-4fdc-b29f-d1e3007ef12f | gpt_image_2_6 | 1.25 | `art/reference/gladiator/down_wait_a/draw_02.png` | Dense redraw (batch 1, whole set): down_wait drawing 02 |
| 9bc89fbf-5b78-4fe7-98b1-65064f2e4ccb | gpt_image_2_6 | 1.25 | `art/reference/gladiator/down_wait_a/draw_03.png` | Dense redraw (batch 1, whole set): down_wait drawing 03 |
| 25aa39e9-9f26-47b7-bc0f-a2171670fa28 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/down_wait_a/draw_05.png` | Dense redraw (batch 1, whole set): down_wait drawing 05 |
| 9dee970e-2b58-4b48-a42f-2772c60a3640 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/down_wait_a/draw_06.png` | Dense redraw (batch 1, whole set): down_wait drawing 06 |
| a622aa6b-1fb0-4cd0-b4f3-115a8f088638 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/down_wait_a/draw_07.png` | Dense redraw (batch 1, whole set): down_wait drawing 07 |
| 1e067539-9a19-4983-9c8d-7b544279a9da | gpt_image_2_6 | 1.25 | `art/reference/gladiator/down_wait_a/draw_08.png` | Dense redraw (batch 1, whole set): down_wait drawing 08 |
| 6ad48955-51a6-4e23-a39f-6b7f6bae4558 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/down_wait_a/draw_09.png` | Dense redraw (batch 1, whole set): down_wait drawing 09 |
| 739d32d3-085b-4753-a9a6-7ec65373f486 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/down_wait_a/draw_11.png` | Dense redraw (batch 1, whole set): down_wait drawing 11 |
| dc9d4eb2-d54b-481f-9824-594bbc1bc8c0 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/down_wait_a/draw_12.png` | Dense redraw (batch 1, whole set): down_wait drawing 12 |
| 536562b6-a3fa-46c6-ae03-0ac412ea8b44 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/down_wait_a/draw_13.png` | Dense redraw (batch 1, whole set): down_wait drawing 13 |
| 9eaadd44-23ed-40f5-9d69-c76e67b3bc67 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_a/draw_00.png` | Dense redraw (batch 1, whole set): getup drawing 00 |
| 2300dfe3-5486-4f03-8a69-5d0f8fdf7559 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_a/draw_02.png` | Dense redraw (batch 1, whole set): getup drawing 02 |
| b0525ce6-14a6-4946-ad22-0504eeafa8aa | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_a/draw_04.png` | Dense redraw (batch 1, whole set): getup drawing 04 |
| 60cbd58b-26fd-4a10-807d-8ee96725a566 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_a/draw_06.png` | Dense redraw (batch 1, whole set): getup drawing 06 |
| ccbd8c24-af51-41af-9ca6-6afc137d5536 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_a/draw_08.png` | Dense redraw (batch 1, whole set): getup drawing 08 |
| a65fe5ca-ca0d-4efc-9fc7-e1fe39078cce | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_a/draw_10.png` | Dense redraw (batch 1, whole set): getup drawing 10 |
| a3a8791e-996d-4893-912a-8276912a4fc0 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_a/draw_11.png` | Dense redraw (batch 1, whole set): getup drawing 11 |
| 375d0f3e-bb44-4e86-9d83-4a6166f84045 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_a/draw_12.png` | Dense redraw (batch 1, whole set): getup drawing 12 |
| 6cf2efe0-20e6-474f-ae99-116de80d80c5 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_a/draw_14.png` | Dense redraw (batch 1, whole set): getup drawing 14 |
| 31de2f87-7059-4bbb-8020-296e0fa6eb26 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_a/draw_16.png` | Dense redraw (batch 1, whole set): getup drawing 16 |
| 6194271a-29ef-4a5a-8ae7-eb4bd9fcf021 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_a/draw_18.png` | Dense redraw (batch 1, whole set): getup drawing 18 |
| f1a01134-861c-4d32-ae00-ae7a7a2f243d | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_a/draw_20.png` | Dense redraw (batch 1, whole set): getup drawing 20 |
| ad066345-36e5-452e-832b-00d17a8aa620 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_a/draw_22.png` | Dense redraw (batch 1, whole set): getup drawing 22 |
| d1927ed3-220d-4b34-b1ad-fe94cc0168f9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_a/draw_23.png` | Dense redraw (batch 1, whole set): getup drawing 23 |
| 510e2670-d64f-40a5-843e-05255c4bd834 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_f_a/draw_00.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 00 |
| 5951a8dc-cd47-4b63-bea5-39c96a6c0dbc | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_f_a/draw_02.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 02 |
| fadac58a-8458-4eb0-a74d-05875e52b3cc | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_f_a/draw_04.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 04 |
| 739d65f2-12bf-45eb-9b0c-eaa7e195925b | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_f_a/draw_06.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 06 |
| b2433554-453a-4b87-811f-e4bbed57d74b | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_f_a/draw_08.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 08 |
| bf1e99bf-3604-47d3-bb10-c83b3b656668 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_f_a/draw_10.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 10 |
| ac868c54-5970-4cad-86fa-fee8ba483943 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_f_a/draw_12.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 12 |
| d4de7df3-04f9-477c-934a-79d3fd926716 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_f_a/draw_14.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 14 |
| e943051b-c043-4d6d-87cc-f8acfda1ce34 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_f_a/draw_16.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 16 |
| 1f08ade2-2d62-4a41-90b9-2ab55860d767 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_f_a/draw_17.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 17 |
| 2ee7ea47-5246-4014-a5d7-fab60b2c2258 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_f_a/draw_19.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 19 |
| 04130eb7-a02e-4d5e-afe6-19d441c133ab | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_f_a/draw_21.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 21 |
| 0d219643-acae-4126-853d-6f81a6c0269c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_f_a/draw_23.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 23 |
| 469f7ed3-2059-4452-b7b5-4146a9905569 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_f_a/draw_25.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 25 |
| da23e492-b9b8-429f-ba27-ed71237a0518 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_f_a/draw_27.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 27 |
| d7ca3a46-5a47-41a7-bafd-1eaf01ee3dc3 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_f_a/draw_29.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 29 |
| c864607b-5027-4b9e-b8d4-157b9789bde0 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_b_a/draw_00.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 00 |
| 4ea4b815-1ab7-4224-998d-e2e24d0f15ea | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_b_a/draw_02.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 02 |
| 04f9c120-2c03-492a-9f16-459f88ee345e | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_b_a/draw_04.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 04 |
| ba38da09-3afe-4dfd-927c-e09a94986f00 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_b_a/draw_06.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 06 |
| 9e9110ea-23ee-47fb-9ee1-5949a1d4047e | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_b_a/draw_08.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 08 |
| 19e26194-0a41-4d07-9583-d049265e6b2c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_b_a/draw_10.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 10 |
| 774e26fb-ac83-4073-8a4e-d5f5fe76d1f0 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_b_a/draw_12.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 12 |
| ddf7f25a-89e4-48c1-8008-acb2d484c2cb | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_b_a/draw_14.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 14 |
| 55fdd069-a47d-452f-a006-8c2206997513 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_b_a/draw_16.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 16 |
| e27055e8-9a60-495b-bd5e-e68d504d707b | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_b_a/draw_17.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 17 |
| caf9e978-84d9-44b7-b557-8a5d72d94baa | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_b_a/draw_19.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 19 |
| 614e33e7-ac62-4a2f-a639-2ad49252eb0f | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_b_a/draw_21.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 21 |
| f690792f-3a1e-4acb-890c-05fd57b74ccf | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_b_a/draw_23.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 23 |
| c47aa6e4-5a20-47c9-a1fd-5aac69bbdef3 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_b_a/draw_25.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 25 |
| c1e95af2-1636-48ee-9514-7dc64db9564d | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_b_a/draw_27.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 27 |
| 307ab426-fc3f-4434-a475-bcd67671f022 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_roll_b_a/draw_29.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 29 |
| 0f802ebe-b170-48c2-b62a-276216f6f578 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_attack_a/draw_00.png` | Dense redraw (batch 1, whole set): getup_attack drawing 00 |
| 27ef700c-3110-4957-97f0-be05826aaa90 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_attack_a/draw_01.png` | Dense redraw (batch 1, whole set): getup_attack drawing 01 |
| 54f03846-1dee-4548-9ef5-c0cd4aff6c3c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_attack_a/draw_03.png` | Dense redraw (batch 1, whole set): getup_attack drawing 03 |
| 3c0964ac-1243-44b1-a24c-0f291f498b84 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_attack_a/draw_06.png` | Dense redraw (batch 1, whole set): getup_attack drawing 06 |
| 26ce4e84-ee02-4f9f-a801-5d52641c68d3 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_attack_a/draw_07.png` | Dense redraw (batch 1, whole set): getup_attack drawing 07 |
| 7a404fe3-f209-428d-8399-d244aa91f1f1 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_attack_a/draw_09.png` | Dense redraw (batch 1, whole set): getup_attack drawing 09 |
| b4199412-bf9d-4f0c-a638-a16a48173240 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_attack_a/draw_11.png` | Dense redraw (batch 1, whole set): getup_attack drawing 11 |
| a5fd1249-b76b-4654-869c-aca90ff5b29e | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_attack_a/draw_13.png` | Dense redraw (batch 1, whole set): getup_attack drawing 13 |
| c1793152-9ac9-465d-abfb-8ec878c75d0a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_attack_a/draw_14.png` | Dense redraw (batch 1, whole set): getup_attack drawing 14 |
| df292845-8585-4f1c-8930-0da5ead1f454 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_attack_a/draw_15.png` | Dense redraw (batch 1, whole set): getup_attack drawing 15 |
| 8d674659-e23f-46c5-b4b7-cbefdc75e54e | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_attack_a/draw_17.png` | Dense redraw (batch 1, whole set): getup_attack drawing 17 |
| a4df5f0a-4ab4-4adf-8e96-d2e46c6cbcf2 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_attack_a/draw_19.png` | Dense redraw (batch 1, whole set): getup_attack drawing 19 |
| e74137c9-0a44-499a-8163-df2207501fae | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_attack_a/draw_21.png` | Dense redraw (batch 1, whole set): getup_attack drawing 21 |
| e37a2c64-bd31-433d-8ab2-bda914c745a1 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_attack_a/draw_23.png` | Dense redraw (batch 1, whole set): getup_attack drawing 23 |
| 846e60c7-c9bb-4ca7-91c7-8aa960bb63d3 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_attack_a/draw_25.png` | Dense redraw (batch 1, whole set): getup_attack drawing 25 |
| c7046477-1f65-4cad-bdd7-365aad045237 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_attack_a/draw_27.png` | Dense redraw (batch 1, whole set): getup_attack drawing 27 |
| dea7fd1b-8bf1-478a-8f97-9e5373650a73 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_attack_a/draw_29.png` | Dense redraw (batch 1, whole set): getup_attack drawing 29 |
| 4ff18833-91cc-470b-9688-e6179c699848 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_attack_a/draw_31.png` | Dense redraw (batch 1, whole set): getup_attack drawing 31 |
| c70a83ba-9373-4f78-939f-1a8f11280c7c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_attack_a/draw_33.png` | Dense redraw (batch 1, whole set): getup_attack drawing 33 |
| 521dce9a-8b3a-4976-a906-6a5f38e5ca76 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_catch_a/draw_00.png` | Dense redraw (batch 1, whole set): ledge_catch drawing 00 |
| 5b15cef8-80a8-4b1a-b3c6-7185cfa3fda9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_catch_a/draw_02.png` | Dense redraw (batch 1, whole set): ledge_catch drawing 02 |
| e77134cb-ca9e-454d-9ce0-7efe3268d701 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_catch_a/draw_04.png` | Dense redraw (batch 1, whole set): ledge_catch drawing 04 |
| 3facded2-38e0-4fd5-9344-73071fb58c9d | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_catch_a/draw_06.png` | Dense redraw (batch 1, whole set): ledge_catch drawing 06 |
| 408af8f3-9634-4f26-8510-9cc0ef3515bb | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_catch_a/draw_08.png` | Dense redraw (batch 1, whole set): ledge_catch drawing 08 |
| 86dd9145-4456-48dd-a5a3-9c3595610ae2 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/ledge_catch_a/draw_10.png` | Dense redraw (batch 1, whole set): ledge_catch drawing 10 |
| 29755416-51f0-47d4-9be9-76dcf9ceda6d | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/idle/draw_01.png` | Dense redraw (batch 1, whole set): idle drawing 01 |
| 2b9b67f0-cc13-4886-bd8b-f5213280d3f9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/idle/draw_03.png` | Dense redraw (batch 1, whole set): idle drawing 03 |
| 5d8010c8-167e-4073-930b-571e1fab5858 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/idle/draw_05.png` | Dense redraw (batch 1, whole set): idle drawing 05 |
| ab2f5e4f-cea1-4799-9856-233f9f274b64 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/idle/draw_06.png` | Dense redraw (batch 1, whole set): idle drawing 06 |
| cf2a80b7-2f23-4df1-a573-04f845d3e94f | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/victory/draw_10.png` | Dense redraw (batch 1, whole set): victory drawing 10 |
| 175113d9-e99e-4a1c-8033-57922c132aca | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/victory/draw_18.png` | Dense redraw (batch 1, whole set): victory drawing 18 |
| 325e2bd2-0f1d-430b-a1a1-195c02e40bd1 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/victory/draw_24.png` | Dense redraw (batch 1, whole set): victory drawing 24 |
| a7feb52f-4e62-4e69-8676-1977536a6605 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/victory/draw_28.png` | Dense redraw (batch 1, whole set): victory drawing 28 |
| 275c1872-92a3-46ec-a323-e59ac37db88f | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/victory/draw_31.png` | Dense redraw (batch 1, whole set): victory drawing 31 |
| 6b081a15-a79a-4348-8b3b-c05870c66c62 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/skid/draw_01.png` | Dense redraw (batch 1, whole set): skid drawing 01 |
| df31057f-5876-4c0d-98f2-26a2e1524a08 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/skid/draw_03.png` | Dense redraw (batch 1, whole set): skid drawing 03 |
| fb485dbc-6d0d-4477-b2bf-05507f2ee40e | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/skid/draw_04.png` | Dense redraw (batch 1, whole set): skid drawing 04 |
| b45101a8-0365-47e2-8ec7-fbcd4468d402 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/skid/draw_06.png` | Dense redraw (batch 1, whole set): skid drawing 06 |
| 1d44e321-671d-469c-9fd9-96c58b2866b1 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/crouch/draw_02.png` | Dense redraw (batch 1, whole set): crouch drawing 02 |
| 533056c4-9f0c-40be-800e-aa650d290f82 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jump/draw_04.png` | Dense redraw (batch 1, whole set): jump drawing 04 |
| 37c99e10-d6f9-493b-8818-3b4e36efc0e3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jump/draw_08.png` | Dense redraw (batch 1, whole set): jump drawing 08 |
| 3a14b97b-51a0-4ac3-89bd-a0c23b8d79f6 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jump/draw_10.png` | Dense redraw (batch 1, whole set): jump drawing 10 |
| c1acbb46-2de3-469f-b639-b0aeb58594e3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jump/draw_12.png` | Dense redraw (batch 1, whole set): jump drawing 12 |
| 54c83270-442e-4ac5-9067-e192bd33a69e | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fall/draw_01.png` | Dense redraw (batch 1, whole set): fall drawing 01 |
| f0c85792-f737-42fb-a472-64012a047e00 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fall/draw_05.png` | Dense redraw (batch 1, whole set): fall drawing 05 |
| 78bdff3a-6602-4951-b51e-406429e48b72 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fall/draw_07.png` | Dense redraw (batch 1, whole set): fall drawing 07 |
| 4332d0bc-c3c2-42e2-95ae-8122c319a181 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fall/draw_11.png` | Dense redraw (batch 1, whole set): fall drawing 11 |
| 1d6fa001-7423-45d3-994b-42b4939dbfdd | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fall/draw_12.png` | Dense redraw (batch 1, whole set): fall drawing 12 |
| b17abb27-9510-463c-a90b-17b1b6689f0f | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/double_jump/draw_14.png` | Dense redraw (batch 1, whole set): double_jump drawing 14 |
| 5185e84a-9ceb-470a-bf09-76e4f2401e02 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/double_jump/draw_16.png` | Dense redraw (batch 1, whole set): double_jump drawing 16 |
| a5b8f032-b064-4c0b-92a3-861f37ce4642 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/double_jump/draw_19.png` | Dense redraw (batch 1, whole set): double_jump drawing 19 |
| 277c0aee-887d-4c1e-8424-7bfed8707fb5 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/land/draw_02.png` | Dense redraw (batch 1, whole set): land drawing 02 |
| 6897a6b8-aa40-40dc-9ffc-4f11182599fb | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/land/draw_04.png` | Dense redraw (batch 1, whole set): land drawing 04 |
| f52da8fe-375b-45af-830d-c607d2a6b56f | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/land/draw_06.png` | Dense redraw (batch 1, whole set): land drawing 06 |
| 0f14419d-7490-4745-ae95-184b31569103 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/tumble/draw_02.png` | Dense redraw (batch 1, whole set): tumble drawing 02 |
| 5b8a8969-79ae-4827-80a0-03651be2b88f | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/tumble/draw_06.png` | Dense redraw (batch 1, whole set): tumble drawing 06 |
| a444ef40-cce4-40cb-bc8d-173acc016cd9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/tumble/draw_10.png` | Dense redraw (batch 1, whole set): tumble drawing 10 |
| e8768065-1457-4921-a585-57c3eafde4f0 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/tumble/draw_14.png` | Dense redraw (batch 1, whole set): tumble drawing 14 |
| 243dd19b-f0cd-4ced-99c4-6138f5cf7766 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/tumble/draw_18.png` | Dense redraw (batch 1, whole set): tumble drawing 18 |
| 869fdef9-e8a1-4446-b1fe-431f5b062b39 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/tumble/draw_22.png` | Dense redraw (batch 1, whole set): tumble drawing 22 |
| 0cdbde8c-73c4-4e60-9a75-33bbfca42aa2 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/tumble/draw_26.png` | Dense redraw (batch 1, whole set): tumble drawing 26 |
| c401173d-d232-44ce-88d7-69848c8d7f17 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/tumble/draw_30.png` | Dense redraw (batch 1, whole set): tumble drawing 30 |
| c9710774-4d89-4b1d-b84a-1c1fd1cd667c | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_hang/draw_01.png` | Dense redraw (batch 1, whole set): ledge_hang drawing 01 |
| e7e59f2f-d8fc-4c02-9037-2d62ef9d262d | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_hang/draw_03.png` | Dense redraw (batch 1, whole set): ledge_hang drawing 03 |
| 68b8b378-71dd-426d-8f06-b9202f03510b | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_climb/draw_02.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 02 |
| 3f5864f8-766d-4009-932e-66d61ff4bda3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_climb/draw_04.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 04 |
| 81894f9c-3f5a-43d2-9d11-db25f4df6ab2 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_climb/draw_06.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 06 |
| dcee0a2f-e9f0-4e7e-8a17-e9bb46786be1 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_climb/draw_09.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 09 |
| 8a2b98ce-0683-4c0d-9568-49f4e2da5813 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_climb/draw_11.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 11 |
| 2b04fb2a-c7e7-436e-b791-9f4560bd2e43 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_climb/draw_13.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 13 |
| 0b339e7e-dc03-4dc8-8812-c9a810f2cf3b | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_climb/draw_15.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 15 |
| f80d1cc3-8788-474e-8277-2ded4eb726ca | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_climb/draw_17.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 17 |
| f096bdcb-9b80-4529-8984-af38a61e1674 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_climb/draw_19.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 19 |
| 2287a13c-714b-4ce7-8104-de6a5f1555fc | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_climb/draw_21.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 21 |
| ea7f7ff9-3a3e-4b19-b6d2-3fca966ed589 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_climb/draw_23.png` | Dense redraw (batch 1, whole set): ledge_climb drawing 23 |
| 3ec4e75b-9a23-4167-a95b-afff00906584 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_roll/draw_02.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 02 |
| 0c9dc909-430b-4428-a648-cbbe760ae7b9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_roll/draw_04.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 04 |
| 03691f05-0442-43f3-b274-3f5ccf89d09d | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_roll/draw_06.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 06 |
| e2852496-5ef5-423e-ae03-44583359ec48 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_roll/draw_10.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 10 |
| 11e1b7cb-ec6c-478b-8c71-8ef86aaaf3c3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_roll/draw_12.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 12 |
| 59d2833d-655d-4748-97ea-53b86968d07c | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_roll/draw_14.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 14 |
| 2e3a810c-501b-48b1-8b10-04ffbdb53d3f | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_roll/draw_19.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 19 |
| b1db2e88-2a60-42ce-997e-81bd7f90db45 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_roll/draw_21.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 21 |
| c5d7b888-7ff7-4865-9463-c40f5516e104 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_roll/draw_23.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 23 |
| c7332921-6864-41a0-b953-0af5e56a082b | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_roll/draw_25.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 25 |
| 73ac7f8a-67db-44e3-a5c9-8aa26de87270 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_roll/draw_27.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 27 |
| fbcbecf4-b436-43d8-b08f-34f1caa84aca | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_roll/draw_29.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 29 |
| 3b815f6d-c8ec-437d-bf6d-28899db29c78 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_roll/draw_31.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 31 |
| 947cfb35-2bcc-4449-ba61-4f0bb4df0f89 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_roll/draw_32.png` | Dense redraw (batch 1, whole set): ledge_roll drawing 32 |
| 1343ca35-419c-43a1-9915-828b33f272c2 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/shield/draw_02.png` | Dense redraw (batch 1, whole set): shield drawing 02 |
| bf200b76-8928-4e68-908d-c81aa256956b | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/shield/draw_05.png` | Dense redraw (batch 1, whole set): shield drawing 05 |
| 8832e1e3-9a6c-4b71-93f3-1b68a179731e | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/shield/draw_06.png` | Dense redraw (batch 1, whole set): shield drawing 06 |
| 6d13e259-0551-4894-a102-bd4784fa745f | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dizzy/draw_02.png` | Dense redraw (batch 1, whole set): dizzy drawing 02 |
| fd4734e4-7d9a-4278-a5b6-7dd776f111dc | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dizzy/draw_05.png` | Dense redraw (batch 1, whole set): dizzy drawing 05 |
| 8878c898-9eed-42ab-aa28-db6a93a10dd3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dizzy/draw_06.png` | Dense redraw (batch 1, whole set): dizzy drawing 06 |
| da392e23-4ee6-469a-ac21-dd7d0e48af15 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dizzy/draw_08.png` | Dense redraw (batch 1, whole set): dizzy drawing 08 |
| 64c058c6-38a4-4808-aabb-4f10354e8f97 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dizzy/draw_10.png` | Dense redraw (batch 1, whole set): dizzy drawing 10 |
| c4c4f727-f9de-4c33-8740-e077089705b8 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dizzy/draw_12.png` | Dense redraw (batch 1, whole set): dizzy drawing 12 |
| 562ff9a7-dc26-4563-baa8-be747b21d36e | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dizzy/draw_13.png` | Dense redraw (batch 1, whole set): dizzy drawing 13 |
| 3806ac45-2ffa-4962-b1d3-01ace8c26eff | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dizzy/draw_17.png` | Dense redraw (batch 1, whole set): dizzy drawing 17 |
| 26b9e1e2-ad27-48e9-ab27-6b9bd9a1d4cb | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dizzy/draw_20.png` | Dense redraw (batch 1, whole set): dizzy drawing 20 |
| a045797e-be61-470f-8850-460318763581 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dizzy/draw_22.png` | Dense redraw (batch 1, whole set): dizzy drawing 22 |
| 5e7fb624-b02b-43f8-9052-c82d32d4c8bf | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/roll_f/draw_02.png` | Dense redraw (batch 1, whole set): roll_f drawing 02 |
| 2814b90f-e18d-4f25-a5c7-a8019348095c | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/roll_f/draw_06.png` | Dense redraw (batch 1, whole set): roll_f drawing 06 |
| 3234a007-a6d7-4233-ade0-ba4e9ceee1f1 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/roll_f/draw_08.png` | Dense redraw (batch 1, whole set): roll_f drawing 08 |
| f241c79e-a0ec-4569-8101-070d7ee7cd06 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/roll_f/draw_12.png` | Dense redraw (batch 1, whole set): roll_f drawing 12 |
| 0b860f62-6f16-4cbe-80b4-84a0427cc2b9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/roll_f/draw_15.png` | Dense redraw (batch 1, whole set): roll_f drawing 15 |
| 682091af-d47f-406d-b5e8-886d63b8c5d7 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/roll_f/draw_17.png` | Dense redraw (batch 1, whole set): roll_f drawing 17 |
| 39e9600e-2a23-4c62-8587-c242e62fb7e3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/roll_f/draw_19.png` | Dense redraw (batch 1, whole set): roll_f drawing 19 |
| 58628491-7d9c-4540-96a5-a2028945b849 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/roll_f/draw_21.png` | Dense redraw (batch 1, whole set): roll_f drawing 21 |
| 98f7fc96-837b-4340-87f9-db7cd6f751dd | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/roll_b/draw_02.png` | Dense redraw (batch 1, whole set): roll_b drawing 02 |
| ec08779c-ee54-4e33-b6ea-e64499856dbd | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/roll_b/draw_08.png` | Dense redraw (batch 1, whole set): roll_b drawing 08 |
| 705d719b-4dad-4ed4-b96e-7369d739e668 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/roll_b/draw_12.png` | Dense redraw (batch 1, whole set): roll_b drawing 12 |
| e5ce02a4-6726-465e-9df5-430927f79dbd | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/roll_b/draw_16.png` | Dense redraw (batch 1, whole set): roll_b drawing 16 |
| a1e92e10-34d8-4f1d-b4fc-f961e083fe16 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/roll_b/draw_18.png` | Dense redraw (batch 1, whole set): roll_b drawing 18 |
| 94749c80-a173-49eb-945c-a5de90068853 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/roll_b/draw_20.png` | Dense redraw (batch 1, whole set): roll_b drawing 20 |
| c57f5841-56f3-4134-ac48-7fdb2c0118dd | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/roll_b/draw_22.png` | Dense redraw (batch 1, whole set): roll_b drawing 22 |
| 26780e47-e0d8-4ae6-9a62-cfaaea6b4fb5 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/spot_dodge/draw_03.png` | Dense redraw (batch 1, whole set): spot_dodge drawing 03 |
| 0fd7b270-5644-4b63-ae3b-08a65c307cee | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/spot_dodge/draw_05.png` | Dense redraw (batch 1, whole set): spot_dodge drawing 05 |
| 90a90742-1105-4021-a10f-f670bfdfc0a3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/spot_dodge/draw_07.png` | Dense redraw (batch 1, whole set): spot_dodge drawing 07 |
| 4b53add6-16f8-49fe-9308-0ae92580d009 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/spot_dodge/draw_09.png` | Dense redraw (batch 1, whole set): spot_dodge drawing 09 |
| aef3ffd3-c021-4aae-851e-3d819038c4b8 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/spot_dodge/draw_11.png` | Dense redraw (batch 1, whole set): spot_dodge drawing 11 |
| d59049ed-4d5b-4c10-bf53-a5a2bd167477 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/spot_dodge/draw_13.png` | Dense redraw (batch 1, whole set): spot_dodge drawing 13 |
| 9cc30f65-a7fd-4661-bc54-09f9a9ac8e25 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/spot_dodge/draw_15.png` | Dense redraw (batch 1, whole set): spot_dodge drawing 15 |
| 5d72467f-c0f6-404e-8428-dd652a99512f | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/spot_dodge/draw_17.png` | Dense redraw (batch 1, whole set): spot_dodge drawing 17 |
| 9389438a-6e7d-4969-bad6-403f30c0c831 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/spot_dodge/draw_19.png` | Dense redraw (batch 1, whole set): spot_dodge drawing 19 |
| 1519fad4-1f2b-4508-ba41-2a25b40806ff | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/hit/draw_04.png` | Dense redraw (batch 1, whole set): hit drawing 04 |
| 4a7d1501-9170-451c-9d46-041678111e69 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/hit/draw_08.png` | Dense redraw (batch 1, whole set): hit drawing 08 |
| c33ea8e7-ae56-4a41-9240-b73c5a04e969 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/hit/draw_10.png` | Dense redraw (batch 1, whole set): hit drawing 10 |
| 8f6cfdba-1f4f-488f-8bb0-8882ba767d28 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jab1/draw_06.png` | Dense redraw (batch 1, whole set): jab1 drawing 06 |
| 3847b79a-82a4-4d99-864c-e81842cdd362 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jab1/draw_10.png` | Dense redraw (batch 1, whole set): jab1 drawing 10 |
| 2ecd41c2-41c3-4cef-8b16-034ee20ecc7c | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jab1/draw_14.png` | Dense redraw (batch 1, whole set): jab1 drawing 14 |
| cac39f4f-5832-423b-aab4-c0571039ebc7 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jab1/draw_18.png` | Dense redraw (batch 1, whole set): jab1 drawing 18 |
| 779d4dcc-a0ce-482f-9a55-f55f530e679b | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jab2/draw_08.png` | Dense redraw (batch 1, whole set): jab2 drawing 08 |
| a1fc91a5-480c-47b6-bf9f-4fc6c27e3167 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jab2/draw_10.png` | Dense redraw (batch 1, whole set): jab2 drawing 10 |
| 5e535837-dd12-4d3e-a932-aa46d835ba0d | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jab2/draw_12.png` | Dense redraw (batch 1, whole set): jab2 drawing 12 |
| 01be8f56-cfe3-4c48-a1b5-774e7faf48cc | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jab2/draw_14.png` | Dense redraw (batch 1, whole set): jab2 drawing 14 |
| 99608e3e-285c-4873-a0ad-44451532ce93 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jab2/draw_16.png` | Dense redraw (batch 1, whole set): jab2 drawing 16 |
| 8d950179-bc22-4a12-88c4-662d2d5b9a56 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jab2/draw_18.png` | Dense redraw (batch 1, whole set): jab2 drawing 18 |
| eb3e7ce4-3a36-4df0-8f29-21469e42e788 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jab3/draw_10.png` | Dense redraw (batch 1, whole set): jab3 drawing 10 |
| fdfd6878-e976-42d5-bf72-9088390b3298 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jab3/draw_12.png` | Dense redraw (batch 1, whole set): jab3 drawing 12 |
| 53f53b69-3d4f-49e8-95f6-4ca22cfa9d03 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jab3/draw_14.png` | Dense redraw (batch 1, whole set): jab3 drawing 14 |
| 35fbbb9d-7a3f-4a6e-b7ac-22bcb16bb1ab | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jab3/draw_16.png` | Dense redraw (batch 1, whole set): jab3 drawing 16 |
| 3c171b76-28c5-4220-a4ba-43fff7866fc7 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jab3/draw_18.png` | Dense redraw (batch 1, whole set): jab3 drawing 18 |
| 91534562-8ed8-42ba-8234-d6ca9d0974cb | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jab3/draw_20.png` | Dense redraw (batch 1, whole set): jab3 drawing 20 |
| 459d066b-9924-45e9-941d-1bc8414c2c5d | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jab3/draw_22.png` | Dense redraw (batch 1, whole set): jab3 drawing 22 |
| 12b41124-2432-4bff-aaa2-eb8542617a01 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jab3/draw_24.png` | Dense redraw (batch 1, whole set): jab3 drawing 24 |
| eab92d4e-7dc6-4623-b5ce-f59837179006 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jab3/draw_26.png` | Dense redraw (batch 1, whole set): jab3 drawing 26 |
| 710ac1ed-ee8f-450a-85d3-8d0b376ff76e | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jab3/draw_28.png` | Dense redraw (batch 1, whole set): jab3 drawing 28 |
| 3e462d1f-3f13-46d3-b2a7-0a6e33270470 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/jab3/draw_30.png` | Dense redraw (batch 1, whole set): jab3 drawing 30 |
| 7a771876-7c88-4d77-988c-abc301796ad1 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ftilt/draw_04.png` | Dense redraw (batch 1, whole set): ftilt drawing 04 |
| 6b8be94d-1f96-4ac4-9cff-b116143e49eb | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ftilt/draw_06.png` | Dense redraw (batch 1, whole set): ftilt drawing 06 |
| 1a55fdd1-bc98-4423-a0db-4643caa0cf6a | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ftilt/draw_10.png` | Dense redraw (batch 1, whole set): ftilt drawing 10 |
| b70ca36a-1d19-43c5-8abe-32b5a42fb9ff | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ftilt/draw_11.png` | Dense redraw (batch 1, whole set): ftilt drawing 11 |
| 359a736a-47ed-4ddd-bf59-e97e562a0aa2 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ftilt/draw_13.png` | Dense redraw (batch 1, whole set): ftilt drawing 13 |
| f2e91a60-00c0-4940-98c2-74227a29f9c1 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ftilt/draw_15.png` | Dense redraw (batch 1, whole set): ftilt drawing 15 |
| f1175a13-73e0-408e-8396-be4799bf95a9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ftilt/draw_17.png` | Dense redraw (batch 1, whole set): ftilt drawing 17 |
| 9c86c8d1-3789-4a94-a024-c944c0c24561 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ftilt/draw_19.png` | Dense redraw (batch 1, whole set): ftilt drawing 19 |
| f5559ce2-6812-4d41-a0a0-572db3b5fd4f | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ftilt/draw_21.png` | Dense redraw (batch 1, whole set): ftilt drawing 21 |
| f2bc9dba-e505-4cef-ba83-8a00258eaaf1 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ftilt/draw_23.png` | Dense redraw (batch 1, whole set): ftilt drawing 23 |
| 7c8ba0e4-7939-44bc-be8e-081de9befa1a | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ftilt/draw_25.png` | Dense redraw (batch 1, whole set): ftilt drawing 25 |
| 6e67d349-8b06-4b38-a492-7fd79e81032a | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ftilt/draw_27.png` | Dense redraw (batch 1, whole set): ftilt drawing 27 |
| ecd84f3d-a499-4e91-bd5d-bc2548013f42 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ftilt/draw_29.png` | Dense redraw (batch 1, whole set): ftilt drawing 29 |
| eba15ebf-dfb4-479a-ba99-2da9230a8e94 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/utilt/draw_02.png` | Dense redraw (batch 1, whole set): utilt drawing 02 |
| 7f332958-92e3-43ea-8ce3-85dab3981bcf | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/utilt/draw_10.png` | Dense redraw (batch 1, whole set): utilt drawing 10 |
| 8257bff1-d790-49af-88da-d3ea58e9393d | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/utilt/draw_12.png` | Dense redraw (batch 1, whole set): utilt drawing 12 |
| dd74c9b0-f7fd-49a0-b0a9-a0b735ce9850 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/utilt/draw_16.png` | Dense redraw (batch 1, whole set): utilt drawing 16 |
| 28dc15f6-43d2-493d-9b51-ee49ec94f911 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/utilt/draw_18.png` | Dense redraw (batch 1, whole set): utilt drawing 18 |
| c9c980c7-dda8-4ed3-b7e9-43535311c9cb | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/utilt/draw_20.png` | Dense redraw (batch 1, whole set): utilt drawing 20 |
| cb1e4835-6e4a-4d7e-92c0-54b19c4d8cdd | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/utilt/draw_22.png` | Dense redraw (batch 1, whole set): utilt drawing 22 |
| 42e8d92c-4a6a-468a-a5d1-cdff31186b69 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/utilt/draw_26.png` | Dense redraw (batch 1, whole set): utilt drawing 26 |
| fdcf304a-50ba-4b11-a74f-af7ae0b6ed25 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/utilt/draw_28.png` | Dense redraw (batch 1, whole set): utilt drawing 28 |
| 428c5dc9-44e5-459e-aade-5d62343a4fe9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dtilt/draw_08.png` | Dense redraw (batch 1, whole set): dtilt drawing 08 |
| 5471d113-f43e-499f-8671-f8808c54a06c | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dtilt/draw_10.png` | Dense redraw (batch 1, whole set): dtilt drawing 10 |
| 58cdbb4c-d7ce-46ec-ba5b-6ee7f0401b6f | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dtilt/draw_12.png` | Dense redraw (batch 1, whole set): dtilt drawing 12 |
| bfef6dac-9b38-4d61-a200-f0881790c738 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dtilt/draw_14.png` | Dense redraw (batch 1, whole set): dtilt drawing 14 |
| aea7f146-8081-47f6-a0c5-fa9b39196022 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dtilt/draw_16.png` | Dense redraw (batch 1, whole set): dtilt drawing 16 |
| 3c8eac0c-3cfe-41fa-aa1e-392024c47c29 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dtilt/draw_18.png` | Dense redraw (batch 1, whole set): dtilt drawing 18 |
| bd0f0a3d-7c8b-4a55-9ce5-1acc8ce399c3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dtilt/draw_20.png` | Dense redraw (batch 1, whole set): dtilt drawing 20 |
| 06745097-2e26-4e57-8e51-ca829cb1e300 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dash_attack/draw_02.png` | Dense redraw (batch 1, whole set): dash_attack drawing 02 |
| 6c362ce3-4727-4763-b5ec-1bee34f56860 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dash_attack/draw_04.png` | Dense redraw (batch 1, whole set): dash_attack drawing 04 |
| 16fa8dcb-5dce-4c75-8b34-049d2d31e400 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dash_attack/draw_06.png` | Dense redraw (batch 1, whole set): dash_attack drawing 06 |
| 19713115-50b5-4e05-8b4a-27a6638fc91a | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dash_attack/draw_08.png` | Dense redraw (batch 1, whole set): dash_attack drawing 08 |
| a4177b0a-2eb7-4d6f-8f96-b7aea02fe46a | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dash_attack/draw_10.png` | Dense redraw (batch 1, whole set): dash_attack drawing 10 |
| 0c978b6c-f0ee-4cea-b577-b0e701ec6827 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dash_attack/draw_12.png` | Dense redraw (batch 1, whole set): dash_attack drawing 12 |
| d73fb9b7-3064-4ce5-b557-614371d4abed | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dash_attack/draw_14.png` | Dense redraw (batch 1, whole set): dash_attack drawing 14 |
| 15703b02-caeb-4a67-abff-204caa59bc1a | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dash_attack/draw_16.png` | Dense redraw (batch 1, whole set): dash_attack drawing 16 |
| d9212cd4-f3fd-4a10-a466-002b90260308 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dash_attack/draw_18.png` | Dense redraw (batch 1, whole set): dash_attack drawing 18 |
| 5381d9cc-916d-40ce-979c-057029b0a7ec | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dash_attack/draw_22.png` | Dense redraw (batch 1, whole set): dash_attack drawing 22 |
| 10b39ff6-f44a-4a05-b411-3c7af6e880e1 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dash_attack/draw_24.png` | Dense redraw (batch 1, whole set): dash_attack drawing 24 |
| 586940c5-69e5-48ac-b4c6-048b391b31bb | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dash_attack/draw_26.png` | Dense redraw (batch 1, whole set): dash_attack drawing 26 |
| a0fe10fd-5d41-47d1-b435-bcc3d8ddfc36 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dash_attack/draw_28.png` | Dense redraw (batch 1, whole set): dash_attack drawing 28 |
| c2722636-410d-4c6d-a15b-844aeb9ca5bd | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dash_attack/draw_29.png` | Dense redraw (batch 1, whole set): dash_attack drawing 29 |
| f584f6fe-cee3-45a1-a130-516785b655a1 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dash_attack/draw_31.png` | Dense redraw (batch 1, whole set): dash_attack drawing 31 |
| 1c84f8d5-1596-400a-8399-3825e332174c | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dash_attack/draw_33.png` | Dense redraw (batch 1, whole set): dash_attack drawing 33 |
| 2703f081-6205-49c6-a8e0-5a893787cd33 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dash_attack/draw_35.png` | Dense redraw (batch 1, whole set): dash_attack drawing 35 |
| 2a7d8581-a90a-4452-b4d7-9c87aae50220 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fsmash/draw_04.png` | Dense redraw (batch 1, whole set): fsmash drawing 04 |
| 47fecb73-fe1a-4ade-a295-6fbcbc33b261 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fsmash/draw_06.png` | Dense redraw (batch 1, whole set): fsmash drawing 06 |
| 5bd4b594-3ed9-4e92-929f-37f5704b43de | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fsmash/draw_08.png` | Dense redraw (batch 1, whole set): fsmash drawing 08 |
| 108e4e44-f167-429e-a24f-5ef160567527 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fsmash/draw_10.png` | Dense redraw (batch 1, whole set): fsmash drawing 10 |
| ba0b5e34-95b2-40f6-a7a0-850ffb63c588 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fsmash/draw_14.png` | Dense redraw (batch 1, whole set): fsmash drawing 14 |
| 47b36269-8039-4109-bcaa-3f0fa6cbc320 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fsmash/draw_16.png` | Dense redraw (batch 1, whole set): fsmash drawing 16 |
| 5b2d6331-868b-4585-a7f8-3ddd1b2b8f84 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fsmash/draw_18.png` | Dense redraw (batch 1, whole set): fsmash drawing 18 |
| a49192cd-bf48-4d99-a0d9-f2ecdbb3922b | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fsmash/draw_20.png` | Dense redraw (batch 1, whole set): fsmash drawing 20 |
| 35af34fe-940f-4707-9b9f-a7b1668c5a44 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fsmash/draw_22.png` | Dense redraw (batch 1, whole set): fsmash drawing 22 |
| fe8fcf16-c488-426e-be85-788b5057964c | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fsmash/draw_26.png` | Dense redraw (batch 1, whole set): fsmash drawing 26 |
| 6b0688fe-e924-42c5-bd74-1ec800370e92 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fsmash/draw_28.png` | Dense redraw (batch 1, whole set): fsmash drawing 28 |
| 68bf60c7-9e3a-4e95-bf3e-20d1aa4315b0 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fsmash/draw_30.png` | Dense redraw (batch 1, whole set): fsmash drawing 30 |
| 7f4eff56-99e2-4d9c-9bd4-5286dbbec7b7 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fsmash/draw_32.png` | Dense redraw (batch 1, whole set): fsmash drawing 32 |
| 9a3fc644-d937-4d4d-b6a3-386765e39257 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fsmash/draw_36.png` | Dense redraw (batch 1, whole set): fsmash drawing 36 |
| c4eb0172-42b2-4fd3-bfcf-7b0ad5f190c6 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fsmash/draw_39.png` | Dense redraw (batch 1, whole set): fsmash drawing 39 |
| 261333eb-6cdf-4b18-b9fb-8b80c41bf724 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fsmash/draw_41.png` | Dense redraw (batch 1, whole set): fsmash drawing 41 |
| e8d23479-d680-4de4-b12e-2201dbf92cf3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fsmash/draw_43.png` | Dense redraw (batch 1, whole set): fsmash drawing 43 |
| ab0cbb09-ed26-4437-963a-a09df787be3a | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fsmash/draw_45.png` | Dense redraw (batch 1, whole set): fsmash drawing 45 |
| cd57f996-be2b-4944-985b-cbc7c191397e | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_02.png` | Dense redraw (batch 1, whole set): usmash drawing 02 |
| 9a5915ee-727d-4ce1-b50b-55471382bd5b | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_04.png` | Dense redraw (batch 1, whole set): usmash drawing 04 |
| 2679b28d-86fa-4df2-ab19-dcbabcc665af | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_06.png` | Dense redraw (batch 1, whole set): usmash drawing 06 |
| dc385f97-6cb3-4e5a-9c01-f64c1160441a | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_14.png` | Dense redraw (batch 1, whole set): usmash drawing 14 |
| 54d3c72a-8148-4b50-953a-5fda20b8432d | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_16.png` | Dense redraw (batch 1, whole set): usmash drawing 16 |
| fee6bc23-3db5-471f-9d9a-f3b749b6cc65 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_18.png` | Dense redraw (batch 1, whole set): usmash drawing 18 |
| be3c57b1-b059-46b6-b2ad-5b515799af94 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_20.png` | Dense redraw (batch 1, whole set): usmash drawing 20 |
| d2d36531-98b8-4cea-8d3f-6574cf543e20 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_22.png` | Dense redraw (batch 1, whole set): usmash drawing 22 |
| 8baced27-2c7f-476e-b85f-4ec0cc7e8f69 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_24.png` | Dense redraw (batch 1, whole set): usmash drawing 24 |
| 424652c2-fa3d-4c39-97a2-562da00f6106 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_26.png` | Dense redraw (batch 1, whole set): usmash drawing 26 |
| 1c40a368-acd6-44aa-9012-6df41fab3b55 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_30.png` | Dense redraw (batch 1, whole set): usmash drawing 30 |
| c38d05d1-9bc6-4e15-b7b2-7ecb8edec06d | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_32.png` | Dense redraw (batch 1, whole set): usmash drawing 32 |
| 2e90034a-6dec-492c-9c14-aa0c5bd68725 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_34.png` | Dense redraw (batch 1, whole set): usmash drawing 34 |
| 45453701-a846-4cb0-b4a4-888d3a4422d1 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_38.png` | Dense redraw (batch 1, whole set): usmash drawing 38 |
| 53edb64b-700c-484d-b808-dec054c2b835 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_40.png` | Dense redraw (batch 1, whole set): usmash drawing 40 |
| 8a132c8b-c79c-47dd-a192-16cb99a8a1a0 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_42.png` | Dense redraw (batch 1, whole set): usmash drawing 42 |
| b3dedc1c-649e-4a3b-bdee-f29163ad4ec7 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_44.png` | Dense redraw (batch 1, whole set): usmash drawing 44 |
| 79a6f88b-b8bb-48a4-9ec0-f1b8f478e09c | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_02.png` | Dense redraw (batch 1, whole set): dsmash drawing 02 |
| 022670ea-0f84-46cf-9d72-6001af00e846 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_04.png` | Dense redraw (batch 1, whole set): dsmash drawing 04 |
| 204629d9-fde5-411a-9072-ac90beaea74b | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_08.png` | Dense redraw (batch 1, whole set): dsmash drawing 08 |
| 9c2a672e-2cdd-431e-bd6d-f2818eee6409 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_10.png` | Dense redraw (batch 1, whole set): dsmash drawing 10 |
| 69394e67-29a8-4b33-9aa8-5bfff06a0ce1 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_16.png` | Dense redraw (batch 1, whole set): dsmash drawing 16 |
| 98b77fbc-f421-4783-b7fe-c2d85ab95df9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_17.png` | Dense redraw (batch 1, whole set): dsmash drawing 17 |
| 0227c477-f883-4165-ad8d-8177c779d81c | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_19.png` | Dense redraw (batch 1, whole set): dsmash drawing 19 |
| be8bd32f-84e3-49ec-b61e-e5df794acf11 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_21.png` | Dense redraw (batch 1, whole set): dsmash drawing 21 |
| abc5cc2c-3d5c-43e5-8082-008ed6c97d31 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_23.png` | Dense redraw (batch 1, whole set): dsmash drawing 23 |
| b16d295c-44d2-4ef0-aabb-78a7530c2f31 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_25.png` | Dense redraw (batch 1, whole set): dsmash drawing 25 |
| c30eee5f-a728-479e-b5a3-9e51a21995a3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_27.png` | Dense redraw (batch 1, whole set): dsmash drawing 27 |
| 46802dfe-98bd-465f-9b67-f3613792d0f5 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_29.png` | Dense redraw (batch 1, whole set): dsmash drawing 29 |
| cd9465ba-8976-4ab2-af51-d65384c49d6b | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_31.png` | Dense redraw (batch 1, whole set): dsmash drawing 31 |
| 9e152b6b-95e6-4018-abeb-ffbc57e2a309 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_32.png` | Dense redraw (batch 1, whole set): dsmash drawing 32 |
| 01830509-bbac-460a-b7ee-b026401e3da3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_34.png` | Dense redraw (batch 1, whole set): dsmash drawing 34 |
| cceb1725-bc0e-4e55-ae3d-21fc62a69d68 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_38.png` | Dense redraw (batch 1, whole set): dsmash drawing 38 |
| a7c0a77a-7e02-433c-9060-b8d978154244 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_40.png` | Dense redraw (batch 1, whole set): dsmash drawing 40 |
| e773e815-c237-4f99-99f2-98c6fecef138 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_42.png` | Dense redraw (batch 1, whole set): dsmash drawing 42 |
| 518e9e48-7f7f-4d7e-833d-41ff23910af1 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_44.png` | Dense redraw (batch 1, whole set): dsmash drawing 44 |
| f018455f-e1ef-4abd-bcae-810093a3f553 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/nair/draw_02.png` | Dense redraw (batch 1, whole set): nair drawing 02 |
| 0d14a9b6-a786-47ca-9e9a-07e2be9531d6 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/nair/draw_06.png` | Dense redraw (batch 1, whole set): nair drawing 06 |
| 95dedf91-3619-49f6-9129-c19bccf7f596 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/nair/draw_10.png` | Dense redraw (batch 1, whole set): nair drawing 10 |
| 85057919-827e-4ee2-a869-e096e3a65dc7 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/nair/draw_12.png` | Dense redraw (batch 1, whole set): nair drawing 12 |
| 9259882a-be1f-43b8-93d8-65d9535d59a7 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/nair/draw_13.png` | Dense redraw (batch 1, whole set): nair drawing 13 |
| fece1cdf-fb29-4b3d-95ac-280cdac19d17 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/nair/draw_14.png` | Dense redraw (batch 1, whole set): nair drawing 14 |
| f167bb62-f48d-40a1-a455-039929c950f7 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/nair/draw_18.png` | Dense redraw (batch 1, whole set): nair drawing 18 |
| 1ba1fdc2-1a61-4255-9614-87725b61f447 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/nair/draw_20.png` | Dense redraw (batch 1, whole set): nair drawing 20 |
| 97d088b7-bda8-473f-a73f-d3772a137189 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/nair/draw_22.png` | Dense redraw (batch 1, whole set): nair drawing 22 |
| 902d7fbf-eeb5-4f38-969f-4a092ef275e2 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/nair/draw_24.png` | Dense redraw (batch 1, whole set): nair drawing 24 |
| 0b598f90-e72d-4577-aa59-392a2d718d91 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/nair/draw_26.png` | Dense redraw (batch 1, whole set): nair drawing 26 |
| b12791fc-6571-48a4-9ea1-e95dd7e8104c | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/nair/draw_28.png` | Dense redraw (batch 1, whole set): nair drawing 28 |
| d10e07d6-d76c-44cf-89f6-0d308d88fcb0 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/nair/draw_30.png` | Dense redraw (batch 1, whole set): nair drawing 30 |
| 47d3644e-28bf-435a-9b28-816559ed39de | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/nair/draw_31.png` | Dense redraw (batch 1, whole set): nair drawing 31 |
| 5c438619-52c7-4393-995b-2ee9bb86b5b6 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/nair/draw_33.png` | Dense redraw (batch 1, whole set): nair drawing 33 |
| 2a355de7-a94f-46b6-9ea5-db5d38735c53 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fair/draw_10.png` | Dense redraw (batch 1, whole set): fair drawing 10 |
| 40bd65be-f85a-4e52-a4c4-0228a271263f | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fair/draw_12.png` | Dense redraw (batch 1, whole set): fair drawing 12 |
| 8900f8ef-fc56-4694-8b31-c94a70bd3db6 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fair/draw_14.png` | Dense redraw (batch 1, whole set): fair drawing 14 |
| 7359b3fe-6f5d-4d43-b368-a6545a5e18a2 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fair/draw_16.png` | Dense redraw (batch 1, whole set): fair drawing 16 |
| c9adb30b-2042-4cce-8e87-2b7296670480 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fair/draw_18.png` | Dense redraw (batch 1, whole set): fair drawing 18 |
| c966da07-5378-401a-9632-f8de91921ddd | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fair/draw_22.png` | Dense redraw (batch 1, whole set): fair drawing 22 |
| 423fdee1-6df4-46a7-98ee-762b0dfab0db | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fair/draw_24.png` | Dense redraw (batch 1, whole set): fair drawing 24 |
| b71385ab-4376-4885-bc89-f641b7451307 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fair/draw_26.png` | Dense redraw (batch 1, whole set): fair drawing 26 |
| 9d34580d-5288-4b40-be54-11a79d84b79c | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fair/draw_27.png` | Dense redraw (batch 1, whole set): fair drawing 27 |
| 1735c9fe-6e8f-4408-ad7a-fdf5eda6f2b8 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fair/draw_29.png` | Dense redraw (batch 1, whole set): fair drawing 29 |
| e75c8606-4b22-4802-b98b-919844d47d5b | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/fair/draw_31.png` | Dense redraw (batch 1, whole set): fair drawing 31 |
| 5421c1d6-fdf6-4f54-b248-68b32997ffd8 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_04.png` | Dense redraw (batch 1, whole set): bair drawing 04 |
| 8aed3068-343e-4736-8b2a-7d429c5f8450 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_08.png` | Dense redraw (batch 1, whole set): bair drawing 08 |
| 3ec5fe6f-aa9d-47df-b7b3-679fe02a975c | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_10.png` | Dense redraw (batch 1, whole set): bair drawing 10 |
| dfada5e9-b6c5-4e6a-9b67-59a4d43713f5 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_12.png` | Dense redraw (batch 1, whole set): bair drawing 12 |
| bb36ef49-f38d-4784-a00b-2565187675c4 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_14.png` | Dense redraw (batch 1, whole set): bair drawing 14 |
| ab0cdff8-e027-4b7a-9213-903754d280cb | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_16.png` | Dense redraw (batch 1, whole set): bair drawing 16 |
| b65bcc25-6929-4b92-be58-40e59885e138 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_18.png` | Dense redraw (batch 1, whole set): bair drawing 18 |
| f62b5fcb-3fde-442e-bc8a-8a6128b19eb6 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_20.png` | Dense redraw (batch 1, whole set): bair drawing 20 |
| 69da5523-96d3-4575-b313-61540a1ed22f | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_21.png` | Dense redraw (batch 1, whole set): bair drawing 21 |
| 34b33edf-aebb-4638-b9bf-3b1a8cb14d8b | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_23.png` | Dense redraw (batch 1, whole set): bair drawing 23 |
| 534591d7-8175-4014-9919-468ed21a9847 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_25.png` | Dense redraw (batch 1, whole set): bair drawing 25 |
| 12313bed-c905-4af3-861f-5268d3a05302 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_27.png` | Dense redraw (batch 1, whole set): bair drawing 27 |
| 0327cafe-1f44-4b1b-9dfa-d8f26168d581 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_29.png` | Dense redraw (batch 1, whole set): bair drawing 29 |
| 96ada850-dc65-46c7-9cc9-e60f67cd28f6 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_31.png` | Dense redraw (batch 1, whole set): bair drawing 31 |
| 2d8ab3ac-0f1a-4fb1-9207-8fd0c2fb91d0 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/uair/draw_02.png` | Dense redraw (batch 1, whole set): uair drawing 02 |
| 5462d5fc-b80b-45c8-964a-352b7f98b3ee | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/uair/draw_08.png` | Dense redraw (batch 1, whole set): uair drawing 08 |
| e1033f5e-5dcf-4be1-b759-b797025cd04b | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/uair/draw_10.png` | Dense redraw (batch 1, whole set): uair drawing 10 |
| dc7de8e3-2577-45da-8cd0-261334076eea | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/uair/draw_12.png` | Dense redraw (batch 1, whole set): uair drawing 12 |
| 00e933e5-7ffc-494a-8c03-27edb92916ef | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/uair/draw_14.png` | Dense redraw (batch 1, whole set): uair drawing 14 |
| 267603da-ebca-4fc8-a195-ebb40033633c | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/uair/draw_16.png` | Dense redraw (batch 1, whole set): uair drawing 16 |
| 0722369f-9388-42a8-b466-c8ac223616d2 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/uair/draw_18.png` | Dense redraw (batch 1, whole set): uair drawing 18 |
| b44215b9-1dee-4b40-a8e0-1253fb1be9a6 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/uair/draw_22.png` | Dense redraw (batch 1, whole set): uair drawing 22 |
| 11d94ca4-6624-4fb6-93f4-e7fbdfb04c20 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/uair/draw_24.png` | Dense redraw (batch 1, whole set): uair drawing 24 |
| f068fbb3-b386-45e9-9323-5303eb649529 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/uair/draw_26.png` | Dense redraw (batch 1, whole set): uair drawing 26 |
| 39e25f35-cae2-404a-a70c-0b71a397ebcd | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/uair/draw_28.png` | Dense redraw (batch 1, whole set): uair drawing 28 |
| dac5cfae-1887-4a51-a1e6-9511d40032b7 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/uair/draw_30.png` | Dense redraw (batch 1, whole set): uair drawing 30 |
| 2227da9a-726c-472a-97fa-7db55efbe55d | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/uair/draw_32.png` | Dense redraw (batch 1, whole set): uair drawing 32 |
| 18643abe-ed47-4a15-bb11-dfdb7f92b255 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dair/draw_04.png` | Dense redraw (batch 1, whole set): dair drawing 04 |
| 25e4cbb6-7a87-4e15-afdb-0ecca9bd4838 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dair/draw_08.png` | Dense redraw (batch 1, whole set): dair drawing 08 |
| c0f45dae-2d35-425c-b503-37001cbe5065 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dair/draw_12.png` | Dense redraw (batch 1, whole set): dair drawing 12 |
| 24bd9ca4-28c8-4683-9aca-1369c22eccb0 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dair/draw_13.png` | Dense redraw (batch 1, whole set): dair drawing 13 |
| 42b69284-0471-434d-ab8c-e08d476c4ce6 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dair/draw_14.png` | Dense redraw (batch 1, whole set): dair drawing 14 |
| d53986ae-8d00-4626-8a80-3429b3447cd2 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dair/draw_15.png` | Dense redraw (batch 1, whole set): dair drawing 15 |
| 0a6e1b3f-b79b-4d3c-8279-1e79e7c356d4 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dair/draw_17.png` | Dense redraw (batch 1, whole set): dair drawing 17 |
| fee7b0f2-46a1-4272-b6c4-75eca9d197ce | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dair/draw_19.png` | Dense redraw (batch 1, whole set): dair drawing 19 |
| 917d9a49-6835-444b-ac1f-81c7c3888636 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dair/draw_21.png` | Dense redraw (batch 1, whole set): dair drawing 21 |
| 56c42d2e-c32b-43c3-a71d-ce5c6cda5845 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dair/draw_23.png` | Dense redraw (batch 1, whole set): dair drawing 23 |
| bab3c88e-a0de-435e-9be5-5f371dde3e31 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dair/draw_27.png` | Dense redraw (batch 1, whole set): dair drawing 27 |
| 6b7e9cc0-880e-4da1-b845-10c72a231bcc | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dair/draw_29.png` | Dense redraw (batch 1, whole set): dair drawing 29 |
| 9ae45232-b1a8-4374-b79b-97f2653cfa19 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dair/draw_31.png` | Dense redraw (batch 1, whole set): dair drawing 31 |
| 8b025269-72fb-475c-9a46-eaac3012cc32 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dair/draw_33.png` | Dense redraw (batch 1, whole set): dair drawing 33 |
| 69508e20-b70c-4043-af84-60cb06da3ef4 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dair/draw_34.png` | Dense redraw (batch 1, whole set): dair drawing 34 |
| 4ba428b8-5751-4583-83ed-dee305fc026e | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dair/draw_36.png` | Dense redraw (batch 1, whole set): dair drawing 36 |
| fc51b1d0-322b-4330-a9f5-24e41bc16346 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dair/draw_38.png` | Dense redraw (batch 1, whole set): dair drawing 38 |
| 4cd3fe03-56bf-42ec-9960-da5e7613bb88 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dair/draw_40.png` | Dense redraw (batch 1, whole set): dair drawing 40 |
| ec520eff-6b41-4a27-924b-13f960381a98 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/turn/draw_02.png` | Dense redraw (batch 1, whole set): turn drawing 02 |
| 1de28f18-c151-40dc-a8f3-94fbb647a3f9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/turn/draw_06.png` | Dense redraw (batch 1, whole set): turn drawing 06 |
| f7fb37d0-64f2-4e32-bb1b-ede49c7f8c16 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/turn_run/draw_04.png` | Dense redraw (batch 1, whole set): turn_run drawing 04 |
| 5c13fb10-d37f-443f-8225-3fe76d4895e9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/turn_run/draw_06.png` | Dense redraw (batch 1, whole set): turn_run drawing 06 |
| a50577f5-aeff-4594-8d45-d5f5489066aa | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/turn_run/draw_08.png` | Dense redraw (batch 1, whole set): turn_run drawing 08 |
| 8163ff5e-cf1c-4dac-88d1-c8c91b5d079a | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/turn_run/draw_10.png` | Dense redraw (batch 1, whole set): turn_run drawing 10 |
| fc0c11c6-d01f-413e-a85e-75dd3e293104 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dash/draw_02.png` | Dense redraw (batch 1, whole set): dash drawing 02 |
| 26830211-78e7-48cf-8eee-b9b473f53952 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dash/draw_06.png` | Dense redraw (batch 1, whole set): dash drawing 06 |
| 86d766b1-a3d3-4c27-beb1-28a3ed560dbc | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dash/draw_08.png` | Dense redraw (batch 1, whole set): dash drawing 08 |
| 961c21f6-e060-4685-8dba-215b067b1846 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/landing_lag/draw_02.png` | Dense redraw (batch 1, whole set): landing_lag drawing 02 |
| e085e01a-0944-46fb-9fff-a7f62fbbc9fc | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/landing_lag/draw_04.png` | Dense redraw (batch 1, whole set): landing_lag drawing 04 |
| b3a436fc-4a39-40d8-a409-b84468d125aa | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/landing_lag/draw_06.png` | Dense redraw (batch 1, whole set): landing_lag drawing 06 |
| 99bbe022-3063-461e-951a-28f253b0c6ef | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/landing_lag/draw_08.png` | Dense redraw (batch 1, whole set): landing_lag drawing 08 |
| ce68d8da-570f-4067-923a-be35492e8467 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/landing_lag/draw_10.png` | Dense redraw (batch 1, whole set): landing_lag drawing 10 |
| 848ce6da-95e8-4ec9-afea-082fffd6f56f | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/landing_lag/draw_12.png` | Dense redraw (batch 1, whole set): landing_lag drawing 12 |
| 51d82346-5d03-4ba0-bd91-fdddda9af7b0 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/landing_lag/draw_14.png` | Dense redraw (batch 1, whole set): landing_lag drawing 14 |
| 9b14c112-d5ce-4371-9205-a6ee76aa7daa | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/knockdown/draw_02.png` | Dense redraw (batch 1, whole set): knockdown drawing 02 |
| 747b44d9-0d82-4710-9c71-d2b74cc2e5b5 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/knockdown/draw_06.png` | Dense redraw (batch 1, whole set): knockdown drawing 06 |
| 7e629c53-a73c-4f9b-ac9a-040306086b5c | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/knockdown/draw_12.png` | Dense redraw (batch 1, whole set): knockdown drawing 12 |
| 43ffad39-e583-4f1a-88b8-1b742f60e740 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/knockdown/draw_14.png` | Dense redraw (batch 1, whole set): knockdown drawing 14 |
| fcd6b3d8-0d47-46e0-b941-08c0608b48bc | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/knockdown/draw_16.png` | Dense redraw (batch 1, whole set): knockdown drawing 16 |
| 71accac0-ee82-443c-8cf0-a4e8c9463578 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/knockdown/draw_18.png` | Dense redraw (batch 1, whole set): knockdown drawing 18 |
| e9fdf3ba-0b02-4cb3-af2e-a4a7b525efb4 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/knockdown/draw_20.png` | Dense redraw (batch 1, whole set): knockdown drawing 20 |
| 97ef395f-20b7-4f9a-9d29-1b8bd1ba379e | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/down_wait/draw_01.png` | Dense redraw (batch 1, whole set): down_wait drawing 01 |
| 1aa284be-2926-4502-99b9-c460d79b9d34 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/down_wait/draw_02.png` | Dense redraw (batch 1, whole set): down_wait drawing 02 |
| b7b95cdc-56c1-4283-b416-89e0086ee4eb | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/down_wait/draw_03.png` | Dense redraw (batch 1, whole set): down_wait drawing 03 |
| 547ec462-1f05-4b43-be7c-b573991caabc | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/down_wait/draw_05.png` | Dense redraw (batch 1, whole set): down_wait drawing 05 |
| 8a6798c5-0f24-45b3-8ceb-bcd4c1e48651 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/down_wait/draw_06.png` | Dense redraw (batch 1, whole set): down_wait drawing 06 |
| 4d7afa87-5fa1-4b0e-a0dc-1b931efed5f8 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/down_wait/draw_08.png` | Dense redraw (batch 1, whole set): down_wait drawing 08 |
| ab948795-cf85-4af0-b2bc-b15798854698 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/down_wait/draw_09.png` | Dense redraw (batch 1, whole set): down_wait drawing 09 |
| c79f43e5-7460-4122-905d-fd2448dd0441 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/down_wait/draw_11.png` | Dense redraw (batch 1, whole set): down_wait drawing 11 |
| 9869e98e-ab8c-4c0e-90ad-b8c20c7b2209 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/down_wait/draw_12.png` | Dense redraw (batch 1, whole set): down_wait drawing 12 |
| 597eb033-6627-46a4-94f5-c41663f642bc | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/down_wait/draw_13.png` | Dense redraw (batch 1, whole set): down_wait drawing 13 |
| b5baf2da-8c6f-47e3-a9cd-d87a37160e44 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup/draw_02.png` | Dense redraw (batch 1, whole set): getup drawing 02 |
| 0f73191c-9b33-471b-a7e2-ad9eb04c2055 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup/draw_04.png` | Dense redraw (batch 1, whole set): getup drawing 04 |
| 5a36f9a1-3ad7-41f6-be36-e6b7f5b1a5bd | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup/draw_06.png` | Dense redraw (batch 1, whole set): getup drawing 06 |
| 1bee6d36-2dd2-4156-bb65-80c863659e2d | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup/draw_08.png` | Dense redraw (batch 1, whole set): getup drawing 08 |
| 533af40a-9da1-4786-9984-d2519df0c236 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup/draw_10.png` | Dense redraw (batch 1, whole set): getup drawing 10 |
| e3fafde7-9df5-45c0-a152-ccf004b079a5 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup/draw_14.png` | Dense redraw (batch 1, whole set): getup drawing 14 |
| 3d0e32a0-54d1-448a-a930-07a184875620 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup/draw_16.png` | Dense redraw (batch 1, whole set): getup drawing 16 |
| cb19f7a6-a1be-4b0e-940a-027b24f9131c | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup/draw_18.png` | Dense redraw (batch 1, whole set): getup drawing 18 |
| 44bb6bfa-d268-4880-80dc-b05bedb502d1 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup/draw_20.png` | Dense redraw (batch 1, whole set): getup drawing 20 |
| 6170c5a3-97d0-4f28-840c-86600b30a16c | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup/draw_22.png` | Dense redraw (batch 1, whole set): getup drawing 22 |
| 10cc4bfc-e0ee-4b8b-87f9-68c18d0b3f65 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_f/draw_02.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 02 |
| 2e31aae7-e8e9-41b6-a3e7-e17cb7e5dee2 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_f/draw_04.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 04 |
| 2be81e61-d7cf-48f7-99f0-138d0f6fc45b | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_f/draw_06.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 06 |
| 68b61492-fbf7-4d74-bce4-ddd9b276c0db | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_f/draw_08.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 08 |
| 7da1e062-dae1-41d0-93e7-25c585d3f07b | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_f/draw_10.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 10 |
| fe8aaca9-64f0-4fcc-bff0-7361d7af9ccf | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_f/draw_14.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 14 |
| e6641867-ae4d-4b30-9562-55b4cc80e5b8 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_f/draw_16.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 16 |
| 2e18581c-1864-4d36-8d1f-84436157157c | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_f/draw_19.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 19 |
| 8037d7f7-b5f7-4dac-921b-c4254674cd8f | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_f/draw_21.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 21 |
| 29aa30ca-4e48-49c0-b2d2-08c89a64f9cc | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_f/draw_23.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 23 |
| 5c3cd72a-274c-4162-a2b7-d253c549fd11 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_f/draw_25.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 25 |
| 261ae4f2-b71a-4000-937c-15b88798d4b0 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_f/draw_27.png` | Dense redraw (batch 1, whole set): getup_roll_f drawing 27 |
| f9f59034-bbd7-42c2-83d6-3480d3fb0689 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_b/draw_02.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 02 |
| 6ab11d34-6f0e-4eda-999a-cd2219873768 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_b/draw_04.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 04 |
| 4b975f47-dc37-456e-8915-2b116eef7eaa | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_b/draw_08.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 08 |
| acbd19d1-df0d-491a-a4e2-f7ad794b93d9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_b/draw_10.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 10 |
| b2bcf498-174a-42c0-8ab8-9fc20726bdf0 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_b/draw_14.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 14 |
| 4544cb62-179f-43b7-8708-ad87475b18a4 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_b/draw_16.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 16 |
| a78c1ca7-ccc7-44f5-8cea-70850c0f4741 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_b/draw_19.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 19 |
| bf7a0b6e-f149-4967-8823-06eee2614deb | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_b/draw_21.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 21 |
| 5b86064e-84f8-464c-8908-820d4b548260 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_b/draw_23.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 23 |
| 1305183d-2aa4-4f29-9815-dd4283a2bfb9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_b/draw_25.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 25 |
| debc57da-8aa5-477c-9e52-0eaf7b910c83 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_roll_b/draw_27.png` | Dense redraw (batch 1, whole set): getup_roll_b drawing 27 |
| 5e77c522-ec47-4f46-832f-1f97522234af | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_attack/draw_01.png` | Dense redraw (batch 1, whole set): getup_attack drawing 01 |
| 189717f4-39fa-4c84-8b58-aa9efb2aeb8f | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_attack/draw_05.png` | Dense redraw (batch 1, whole set): getup_attack drawing 05 |
| a4d783ee-6579-42a6-bce1-e859561dfc89 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_attack/draw_07.png` | Dense redraw (batch 1, whole set): getup_attack drawing 07 |
| f8d3b79b-f394-4fe4-9056-5435a0c140e6 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_attack/draw_13.png` | Dense redraw (batch 1, whole set): getup_attack drawing 13 |
| 0790e3b5-de17-4c39-8371-d99ad04c622e | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_attack/draw_15.png` | Dense redraw (batch 1, whole set): getup_attack drawing 15 |
| 991e3349-a8c2-461a-a984-fdd1eed0734a | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_attack/draw_17.png` | Dense redraw (batch 1, whole set): getup_attack drawing 17 |
| d5313785-f78c-4adb-92de-4fdda678d6ac | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_attack/draw_19.png` | Dense redraw (batch 1, whole set): getup_attack drawing 19 |
| 40b550b6-a6a2-4f6a-aafe-c31e2e1dba09 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_attack/draw_21.png` | Dense redraw (batch 1, whole set): getup_attack drawing 21 |
| 457a7a14-81be-45d7-9d99-53e141bef70e | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_attack/draw_25.png` | Dense redraw (batch 1, whole set): getup_attack drawing 25 |
| 5f7dd452-5a63-4b89-bbbf-4a4b5c7038c5 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_attack/draw_27.png` | Dense redraw (batch 1, whole set): getup_attack drawing 27 |
| 7578eff3-c774-49c9-8c97-abed099efb0d | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_attack/draw_29.png` | Dense redraw (batch 1, whole set): getup_attack drawing 29 |
| 068ba52e-8318-4415-911d-4bba7438771c | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/getup_attack/draw_31.png` | Dense redraw (batch 1, whole set): getup_attack drawing 31 |
| 1101c86c-724a-4d76-9b3f-b86cd3d9fb9a | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_catch/draw_04.png` | Dense redraw (batch 1, whole set): ledge_catch drawing 04 |
| fdcc4b08-59ff-40c4-9ac5-adc52612cb57 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_catch/draw_06.png` | Dense redraw (batch 1, whole set): ledge_catch drawing 06 |
| 43bd9ae4-4864-4b95-8744-b551b4fc2087 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_catch/draw_08.png` | Dense redraw (batch 1, whole set): ledge_catch drawing 08 |
| 81e00573-8d79-4198-9e40-b0de9c1b1ce6 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/ledge_catch/draw_10.png` | Dense redraw (batch 1, whole set): ledge_catch drawing 10 |
| 59ee0f97-1b91-45ec-8975-0d5ea79a66d4 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/spot_dodge_a/draw_13.png` | Dense redraw (batch 1, whole set): spot_dodge drawing 13 |
| c52be190-0484-4ecc-841b-22a2473e5ff8 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/hit_a/draw_02.png` | Dense redraw (batch 1, whole set): hit drawing 02 |
| eacaf955-deb8-499e-a480-81e6a69708ea | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dash_attack_a/draw_19.png` | Dense redraw (batch 1, whole set): dash_attack drawing 19 |
| 3c39f02b-059c-46b0-b92e-8b2e307bb5d1 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_00.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): fsmash drawing 00 |
| e6450875-d5ce-4aa2-84f9-4b097d5f1763 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_02.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): fsmash drawing 02 |
| be876ae1-20e1-42e6-bf99-f8548cbc536c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_04.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): fsmash drawing 04 |
| c1863319-3a24-4141-bc26-f36b4f52389a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_06.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): fsmash drawing 06 |
| 90d508a5-4206-405f-a2f2-75101b51bf8f | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_07.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): fsmash drawing 07 |
| 6e4e18e3-2605-45a7-adbc-252b77842d73 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_09.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): fsmash drawing 09 |
| e5805cb9-77f8-4f36-9cf9-1ba6b5af0bbf | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_10.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): fsmash drawing 10 |
| 980cbe2d-be1b-49b1-8173-b10664f95011 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_12.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): fsmash drawing 12 |
| a535cdbf-7926-4e96-ad13-f95bc6d2f3a7 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_14.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): fsmash drawing 14 |
| bedd0ec8-db48-42bc-8bfe-d5377ea9de33 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_15.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): fsmash drawing 15 |
| 5778a4c1-fc75-4a56-8f3e-4b698fd741c5 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_17.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): fsmash drawing 17 |
| 12921907-de58-4711-bc7b-49e0b2db51b9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_19.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): fsmash drawing 19 |
| ba4f19f4-9ed9-42c3-9986-d26d9cd67e70 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_21.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): fsmash drawing 21 |
| 104b72c9-4a79-4f18-a438-eb7f762b474a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_22.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): fsmash drawing 22 |
| 9b345652-41b1-4ff3-9b20-65c09b89eded | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_24.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): fsmash drawing 24 |
| f3e25000-c8f6-4b17-ad5d-b572ccaa88b3 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_26.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): fsmash drawing 26 |
| c9a9a972-64ce-416b-ad6b-67b5c4798adf | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_28.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): fsmash drawing 28 |
| 2f6acf14-0dd9-44fd-a264-dd5ef4675657 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_30.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): fsmash drawing 30 |
| d48f0699-3b1d-4f3d-9cd7-680b0a94221a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_32.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): fsmash drawing 32 |
| 715153d6-2691-4cd0-b466-d2c4006e6630 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_34.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): fsmash drawing 34 |
| 683b3795-86f5-4481-b07e-e9339e727fa2 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_36.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): fsmash drawing 36 |
| fe9d40af-e93e-479b-b727-2a96ce038ab3 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/fsmash_a/draw_38.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): fsmash drawing 38 |
| b04c446c-bae5-4c75-9ade-1a5096af252f | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_00.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 00 |
| 3acc51bb-e5d8-480c-ace1-2bce255d45f7 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_02.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 02 |
| 1dff7a0e-dd35-4079-ad9d-f5f83ccf00d7 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_04.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 04 |
| 6f3b2b60-c122-4ab1-8f3a-fa05e05b0ba8 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_06.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 06 |
| e699aa1b-1582-4377-88b5-728d560edd51 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_08.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 08 |
| 5453970b-56eb-4fae-afdb-9e1edefbad1a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_10.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 10 |
| b0b0d698-1067-4c40-b780-54d9ac5a79b4 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_11.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 11 |
| 849cc696-45fe-494b-8134-ba4972693d0a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_12.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 12 |
| aaf362dc-b5dd-46ab-bfd3-4720c37a1f51 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_14.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 14 |
| 74fd62b0-8106-4fe5-9bc5-0f695d3ba021 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_16.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 16 |
| 0fdcc34b-c42f-4c90-b9e4-3b82a2b3cb75 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_18.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 18 |
| 1659e85f-d13f-4dde-ad4b-d1abdb335ee9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_20.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 20 |
| fe9cd323-aa63-4952-b73e-9de8770636e6 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_22.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 22 |
| 225ef1a9-7e32-4780-b137-6f35607375f2 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_24.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 24 |
| f02f0315-9bf4-4926-96c7-c4fe95a0fd60 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_26.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 26 |
| 393719d9-e611-4ac2-b1fd-224b353bc798 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_28.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 28 |
| 60146d78-3909-4046-a2ed-73c4ed0e8354 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_30.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 30 |
| d0fd1428-a5c8-411a-a352-90b23d718eaa | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_32.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 32 |
| 2f16dfef-95ea-40eb-864a-d65b220ae419 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_34.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 34 |
| 7afdaaa4-88c2-4739-a0b3-f71d8797777e | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_36.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 36 |
| dfed53b1-62c4-43f8-967f-cd5a318cb8d7 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_38.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 38 |
| 0ae134b6-e464-4509-9007-9b31793bc92b | gpt_image_2_6 | 1.25 | `art/reference/gladiator/usmash_a/draw_40.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 40 |
| b7b5a530-baee-4325-aff0-acecfbeca146 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_00.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 00 |
| 2d6f97f7-c6ab-40f1-ae69-3e8042a2a2f5 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_02.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 02 |
| 334062d6-fbf8-4efb-ae5e-e5f344c5069f | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_04.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 04 |
| ec723044-06f0-4bf3-b173-39b5bad74c18 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_06.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 06 |
| 7ab6eea1-cdd1-4ec1-9639-535568d7450d | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_08.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 08 |
| 755a6fd3-83f4-477b-892e-40a5e5c29130 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_10.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 10 |
| 8c0c79c5-c54e-4f0d-9441-4186692fc478 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_12.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 12 |
| 8afcec3e-140d-4567-badc-fe6be58ba906 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_14.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 14 |
| 0ffa529a-6a8b-49d8-a04b-6f3287ca11a1 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_16.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 16 |
| 271c733e-9ca9-4955-a330-b2becc413738 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_18.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 18 |
| 935c8468-cb16-42a3-b922-21ab61a5cee8 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_20.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 20 |
| 495ede9b-ea2a-4784-9d65-efc28d0d991a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_22.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 22 |
| 105187ce-24c7-43a2-ad98-cc5a73364427 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_24.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 24 |
| 09c0bb42-030b-453a-ae5c-43cc293130e9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_26.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 26 |
| 2c78308e-7c47-4981-9437-041e0cf26d53 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_28.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 28 |
| 637da906-5ecb-4ac6-9f88-26ad7caa5ab5 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_30.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 30 |
| 7731a82f-f5de-4ebe-a701-98984c4e4c65 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_32.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 32 |
| 978d37ec-9b7e-4293-b07a-1b0a6cfe2bd5 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_34.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 34 |
| 66e71af7-56bf-4463-8403-7d5ba49dca9c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_35.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 35 |
| 3ef8a569-e1db-466c-a1cc-8a7e3d483728 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_36.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 36 |
| 01773352-307d-4edc-bbab-1be8c649553b | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_37.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 37 |
| b154acc1-26fe-41b4-bbb3-5f4a6a16f325 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/dsmash_a/draw_38.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 38 |
| 2b6e713b-a28b-497e-878e-de16243abe29 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/air_dodge_a/draw_00.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 00 |
| 9718b8a4-4a0f-4e36-956b-cb42667ca945 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/air_dodge_a/draw_02.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 02 |
| 6ea1c6b4-94ab-4cae-9a1b-b5bdede80210 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/air_dodge_a/draw_04.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 04 |
| 3cc3a387-f109-4b1f-81c1-80de7538b868 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/air_dodge_a/draw_06.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 06 |
| a577e22b-ebdf-4d7d-8359-e4e64f267562 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/air_dodge_a/draw_07.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 07 |
| 121c038b-dd87-41fa-aa30-246396a18c4c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/air_dodge_a/draw_09.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 09 |
| 36451de8-05a2-479b-9ff1-a9ba70df625e | gpt_image_2_6 | 1.25 | `art/reference/gladiator/air_dodge_a/draw_11.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 11 |
| 3fa29dda-3cd9-4418-9ea3-3e6c533e4fa3 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/air_dodge_a/draw_13.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 13 |
| d22f12df-69bd-453c-8dd7-d89cbd83786a | gpt_image_2_6 | 1.25 | `art/reference/gladiator/air_dodge_a/draw_15.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 15 |
| 0f4bc1c7-7712-4dd5-8d78-e8aafd0bc089 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/air_dodge_a/draw_17.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 17 |
| a339df20-82a3-4feb-8099-a4d85b18fb72 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/air_dodge_a/draw_19.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 19 |
| fff8aacf-a166-40bb-85b6-b09a9f46437c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/air_dodge_a/draw_21.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 21 |
| c6cfcd50-f713-405b-b900-cb98bb509ff2 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/air_dodge_a/draw_23.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 23 |
| f8362c64-dc19-4f41-8510-27fc53f81cac | gpt_image_2_6 | 1.25 | `art/reference/gladiator/air_dodge_a/draw_30.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 30 |
| c180bfd1-168e-4874-8530-60663be81d87 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/air_dodge_a/draw_38.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 38 |
| e929de5f-245f-4549-961c-d9ab7b41ead4 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/air_dodge_a/draw_45.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 45 |
| e7555f3a-e5a3-44c8-9393-e4e959050637 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/air_dodge_a/draw_51.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 51 |
| efb69883-06ee-4015-b2ad-51e6bae8a4c7 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/air_dodge_a/draw_59.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 59 |
| e9ff3cdd-dff7-4830-814e-19679d641b75 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/air_dodge_a/draw_60.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 60 |
| c65e4e15-e1ca-498a-92de-16e487fdcb48 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/air_dodge_a/draw_61.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 61 |
| 20223be9-a688-46fe-8683-e5079ff544d0 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/air_dodge_a/draw_62.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 62 |
| 68dc4bce-c14b-415e-a978-8af62eb9cb75 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/teeter_a/draw_00.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 00 |
| c19f43af-f68e-45ca-aa99-5f50a177018c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/teeter_a/draw_03.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 03 |
| b29d96ee-e7cc-4f45-8030-d0c4f14a1bab | gpt_image_2_6 | 1.25 | `art/reference/gladiator/teeter_a/draw_07.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 07 |
| d73f7a3d-b689-4635-9b99-51134f5950c6 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/teeter_a/draw_10.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 10 |
| 4616f623-a6ea-4e6e-9c78-b2b61ebf94c5 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/teeter_a/draw_14.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 14 |
| 97cc499f-b9aa-4023-bd25-af846d2c8bb9 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/teeter_a/draw_18.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 18 |
| 7ac4fad8-f164-44eb-8da0-406bd983f009 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/teeter_a/draw_21.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 21 |
| ea23b5bf-9387-4204-9d93-ccc020a34608 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/teeter_a/draw_24.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 24 |
| 4f94f8d1-04f3-491f-a259-d4da1b08271d | gpt_image_2_6 | 1.25 | `art/reference/gladiator/teeter_a/draw_28.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 28 |
| 0f8143ba-a8d7-4ebf-a208-dce85dd02b18 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/teeter_a/draw_32.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 32 |
| 1b42a68e-c863-49e7-80e6-f4fed8b07e78 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/teeter_a/draw_35.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 35 |
| 30842616-4c85-47d3-a4a8-0b9f3f98947e | gpt_image_2_6 | 1.25 | `art/reference/gladiator/teeter_a/draw_39.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 39 |
| c4af6a16-2ff1-44b2-a5c2-7c30c582f043 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/shield_break_a/draw_00.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 00 |
| 258e027e-27cb-4d1a-99e8-3d9dfa192bda | gpt_image_2_6 | 1.25 | `art/reference/gladiator/shield_break_a/draw_02.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 02 |
| 737aa30e-419b-464a-b33e-f7dec4857229 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/shield_break_a/draw_04.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 04 |
| 6bd31b9c-9f9e-4d51-ae75-da266618d985 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/shield_break_a/draw_05.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 05 |
| 803edd42-e148-4816-a982-e925251cc9bc | gpt_image_2_6 | 1.25 | `art/reference/gladiator/shield_break_a/draw_07.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 07 |
| 1741ad47-fae2-4e4f-a5d0-6ea816e67a62 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/shield_break_a/draw_09.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 09 |
| c728fe39-e05d-4a50-94ec-a593706c5948 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/shield_break_a/draw_11.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 11 |
| c0c6aeef-a3a7-4be6-a653-bc8b8465c588 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/shield_break_a/draw_12.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 12 |
| 880b164f-66db-4fc6-89be-c3d1c8e9b987 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/shield_break_a/draw_14.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 14 |
| 3c28d470-1bf3-4cd0-b191-990fd19b71bd | gpt_image_2_6 | 1.25 | `art/reference/gladiator/shield_break_a/draw_16.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 16 |
| aa4c1023-187e-4af7-b17b-57c01789c42d | gpt_image_2_6 | 1.25 | `art/reference/gladiator/shield_break_a/draw_18.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 18 |
| 4222f97a-2848-4096-ab13-361c49656285 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/shield_break_a/draw_21.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 21 |
| f5e26e72-0e5f-4f16-b2c0-46f244d9e2a3 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/shield_break_a/draw_24.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 24 |
| fbb0655c-b001-4a83-9082-2a55f7b62a44 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/shield_break_a/draw_26.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 26 |
| 3009abee-40d0-4e48-9012-a0f6f42b9b93 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/shield_break_a/draw_29.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 29 |
| c848dfd5-b5ec-45d4-9488-46251398a7c8 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/shield_break_a/draw_32.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 32 |
| 30da30b5-0f8e-40d0-bbe1-f3bcf0729d9e | gpt_image_2_6 | 1.25 | `art/reference/gladiator/shield_break_a/draw_34.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 34 |
| 3bc5e4de-9032-49ea-9372-23cbe5d0c1c9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_00.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 00 |
| 1d28a3be-58dc-4f5e-874d-5029515e64ef | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_02.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 02 |
| 197c4e1e-2615-407d-ac3c-823039bf31c5 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_04.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 04 |
| 23a8082f-0d78-4310-aa20-dfc7db33d088 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_06.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 06 |
| a2c0edd8-c72b-4038-be76-a0411035b4ea | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_08.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 08 |
| b76a201c-30fb-42c1-b3a8-b9a328adbb93 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_10.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 10 |
| 9b260b4d-692e-4152-8e0e-c0820e54becf | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_11.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 11 |
| a08e8bef-06ee-4a3c-a63e-6dddbabfc63f | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_12.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 12 |
| 3fbba414-b346-48bb-bc2b-3e919a6c55be | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_14.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 14 |
| 7b9eedac-53c9-4cb0-a75c-f3c1789a2b23 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_16.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 16 |
| 17ef0f02-aea8-48b8-9185-611ab1a8fb18 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_18.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 18 |
| ef4de603-7488-445e-951c-a337754f3b76 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_20.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 20 |
| d6f03729-ef35-49e8-bd11-2febdcf155ae | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_22.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 22 |
| 82f9b748-1396-490d-b3a2-9a4117036aba | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_24.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 24 |
| eeaddae1-3e52-4d16-b8c3-b9da2d4e7e0a | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_26.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 26 |
| dfba151d-eb55-43a1-beb7-e5dd3294118a | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_28.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 28 |
| 110add43-eb26-41a7-a405-aa62f3361f61 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_30.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 30 |
| 3a4c1175-520a-4cf0-bab4-f4d433a1cfbc | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_32.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 32 |
| b9fce650-0412-4bc5-bf24-a4e2141b0574 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_34.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 34 |
| 210e3d23-eeba-4027-a051-396621b1baa8 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_36.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 36 |
| 1a7fefa8-cae0-4226-bf60-d4e20e7c3b96 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_38.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 38 |
| ec6839d7-d1e9-431e-bdd6-5bc38f2a02b8 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_40.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 40 |
| e72e41e8-ac7d-4336-8b8c-67a84f16d080 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_42.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 42 |
| 95355b41-75f4-473f-9526-bbb67d7fdeae | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_44.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 44 |
| 3ca86399-06f8-4d27-884c-6794279f3aa4 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/usmash/draw_46.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): usmash drawing 46 |
| 2f19b309-ef79-476e-b8f2-36f477fb4484 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_00.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 00 |
| f24b0af5-92c1-4a82-b789-9694dfd42902 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_02.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 02 |
| b6d43462-9f7f-4dd3-b874-c41222c6a140 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_04.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 04 |
| 585ee1ea-ac4d-4da0-bb5b-484e8c54ea21 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_06.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 06 |
| 2e89799a-8d74-42a0-a2ea-ad5e8e326117 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_07.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 07 |
| 32cc20f5-f063-4aba-a484-a98f1e7a09f4 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_08.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 08 |
| 9d0871b3-9c96-4670-a525-70daf7eabaac | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_10.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 10 |
| f5d15b83-bc12-452f-86b2-ce89972fc91a | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_12.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 12 |
| c34a9f11-c145-4c3e-8b0a-dec0b65f5384 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_14.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 14 |
| 03e10fe3-7672-4d2b-873e-0fd5bac4de14 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_16.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 16 |
| 6b0ef32f-5752-46ef-8565-e82923dabfe3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_18.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 18 |
| ba47c7e5-5418-49df-b6ed-d9b5f1b7338e | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_20.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 20 |
| 5bd7a82a-da50-4803-98ca-fc269027d377 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_22.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 22 |
| 772f1b95-14f3-49d8-9e9f-0368722b10a1 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_24.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 24 |
| 360c1fe8-5629-42dd-8f7d-9a8d7662f040 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_26.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 26 |
| a33621f2-c3cd-41b8-8eb2-dd0dcbb5c2a9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_28.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 28 |
| a4c375ff-2e5c-4390-80e3-d060ca2368cb | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_30.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 30 |
| 77ab7529-a499-48d4-915b-bc2554648f66 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_32.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 32 |
| 8d5388c4-8843-4db0-ac5e-4c7a565639b3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_34.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 34 |
| 27e3033e-3ab5-44f1-9571-abb58ebdf272 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_36.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 36 |
| 6ef6fefc-771b-4768-bff5-731eba957d22 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_38.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 38 |
| 1838779e-3ac1-4649-9d09-503660bda5dc | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_39.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 39 |
| dcb3f7eb-47f8-43fd-a464-2e9bae92d550 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_41.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 41 |
| 1becffd1-d8d9-4c51-81ff-0677bf27cb9a | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_42.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 42 |
| 9b0f3bc6-01c3-4322-bdd2-972eaeb92733 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/dsmash/draw_43.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): dsmash drawing 43 |
| 38bc2add-4dbc-4052-b49b-82a4fc433efb | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_00.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): bair drawing 00 |
| a622a289-1f67-4560-9743-bf5113e7502b | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_02.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): bair drawing 02 |
| 20d8d0a8-9d25-4f52-93a8-e216ecd2f362 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_04.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): bair drawing 04 |
| c0342ced-e1ae-473b-8956-5ba5f0cc5432 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_06.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): bair drawing 06 |
| 302d24fd-e3e0-47ac-8160-9f7a266bf16f | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_08.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): bair drawing 08 |
| 7eb17122-124e-4491-a94b-679c37b04b5b | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_10.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): bair drawing 10 |
| ce2d12a3-2280-423f-95d9-a80c1cc17409 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_11.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): bair drawing 11 |
| 4d214e49-b339-44c7-8592-9f7e94e8cf92 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_13.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): bair drawing 13 |
| c6ee6ccc-a3b8-4136-adfe-0ae9acb91860 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_15.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): bair drawing 15 |
| 611ae3f4-49a4-4cc4-9e89-aa0747f613a0 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_17.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): bair drawing 17 |
| f9569fa4-c277-4fe8-9c7d-a920622e5087 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_19.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): bair drawing 19 |
| 5a72276c-a752-4502-8186-3103c480f948 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_21.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): bair drawing 21 |
| d2c3216e-a2f6-486f-bd83-891c69802b2b | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_23.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): bair drawing 23 |
| 12518292-6c59-41cf-b563-e2f082c91741 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_25.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): bair drawing 25 |
| 213aea99-8af5-4fcf-909b-8432cb10a355 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_27.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): bair drawing 27 |
| 2fdfce27-4a37-4969-abf7-86029c85f28d | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_29.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): bair drawing 29 |
| 2cdd66d9-3993-4c6b-9ed1-8cfcb3de2bdf | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_31.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): bair drawing 31 |
| 1306e506-0a23-4731-a51f-65e7c5afc751 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_33.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): bair drawing 33 |
| cb6b0ab7-c0de-4410-9fbd-9d6d479e1264 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_34.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): bair drawing 34 |
| cfea1da9-ca2b-41eb-a161-f60415fbb9d0 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/bair/draw_36.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): bair drawing 36 |
| 6623abd4-a064-409e-b5f7-dd3ab522e994 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/air_dodge/draw_00.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 00 |
| 33b21060-636a-474b-bc11-b6972699b126 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/air_dodge/draw_02.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 02 |
| 00e23b10-c779-473a-89f7-9171f7b9f01d | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/air_dodge/draw_04.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 04 |
| fbe5cf9d-16a1-4fd3-b396-7234e9ffd4c7 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/air_dodge/draw_06.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 06 |
| 554d7dc2-66eb-435f-94f7-340161323a60 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/air_dodge/draw_07.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 07 |
| a8effee6-31db-48bc-859c-6f595efad5b7 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/air_dodge/draw_09.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 09 |
| 672772ed-514c-43ef-8d59-da0cbe8b8633 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/air_dodge/draw_11.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 11 |
| 06d5513a-ddcb-4d89-a48d-38b32a0cfb1b | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/air_dodge/draw_13.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 13 |
| 20aa5a0c-e72d-4db5-8de1-52c3a35ada17 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/air_dodge/draw_15.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 15 |
| 6e8315ff-6d7d-4dcb-8d0d-68c8eecc6fe9 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/air_dodge/draw_17.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 17 |
| 71bc8020-3305-46b6-b8a2-ebb2c4ffe21e | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/air_dodge/draw_19.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 19 |
| dea2e78d-3aac-4e36-aa4d-39ba4f8cd3cf | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/air_dodge/draw_21.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 21 |
| b54f1530-62b3-4bb2-bf32-78f6135ff385 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/air_dodge/draw_23.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 23 |
| ef2b0dbb-68ea-40ca-bfe4-0346c30f1a29 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/air_dodge/draw_30.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 30 |
| 3a9151f6-a758-43e8-81fd-a35f70a5942a | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/air_dodge/draw_38.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 38 |
| 078f4812-b3e2-4e55-be8c-29433b2e464b | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/air_dodge/draw_45.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 45 |
| b68eafbf-caec-4df2-99a6-7ce0ebd5a63e | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/air_dodge/draw_51.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 51 |
| 2f84f56a-c2f2-4a90-9693-7e2ba6a1af53 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/air_dodge/draw_59.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 59 |
| 4d7c95a1-7f49-4a9f-a4d9-e7c9fb45bfa5 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/air_dodge/draw_60.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 60 |
| f9d2d1e8-4a01-466c-a2d6-436fc02888d3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/air_dodge/draw_61.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 61 |
| 5876de7f-da72-4b3f-b99f-a11ebac56bce | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/air_dodge/draw_62.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): air_dodge drawing 62 |
| 933fcb23-bb5e-40ab-a42e-ab59a77246ef | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/teeter/draw_00.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 00 |
| 7f810e45-6adb-4be4-9e46-7c59ff738cf0 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/teeter/draw_03.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 03 |
| 825d2f0e-5ffc-48d2-81cf-888f1d9a0ba1 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/teeter/draw_07.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 07 |
| 8c560f7e-3b37-4de3-8632-59d38032d55c | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/teeter/draw_10.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 10 |
| 32716f3e-aca0-496a-929f-120052b2b49c | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/teeter/draw_14.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 14 |
| a6e66acb-7657-46ab-8651-a75b10245f44 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/teeter/draw_18.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 18 |
| 018f4e18-2cba-451c-8ea3-7e294b038906 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/teeter/draw_21.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 21 |
| 6e8271ad-f269-4974-8518-22f1c459e8a7 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/teeter/draw_24.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 24 |
| b8ee6a53-6cec-46d1-b6dc-6f3f7e34f832 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/teeter/draw_28.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 28 |
| bd5ae6a6-ae37-4911-b526-1d601ca0845f | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/teeter/draw_32.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 32 |
| fec13881-6f83-47c9-a690-da44b0f988bd | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/teeter/draw_35.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 35 |
| ac1d71c3-9ed9-4b29-b60c-f9b0c300a838 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/teeter/draw_39.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): teeter drawing 39 |
| f04f660e-8572-42b1-9530-52f9ebd0c4af | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/shield_break/draw_00.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 00 |
| 574a759e-c8c5-4833-88e5-12999b55c291 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/shield_break/draw_02.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 02 |
| 4ab8f4a3-d484-4049-85cd-5c4426cbe086 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/shield_break/draw_04.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 04 |
| 3a65d4e4-fa6a-40c5-b7de-163efa60933b | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/shield_break/draw_05.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 05 |
| 0e1ee977-0c95-4b13-8884-653444ec72ab | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/shield_break/draw_07.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 07 |
| 30278d3e-d23a-4ddf-ae4b-845af17847ca | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/shield_break/draw_09.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 09 |
| 3a8b2901-0306-4cc4-ab6d-161f0c25ccde | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/shield_break/draw_11.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 11 |
| 1108a79b-0cfd-4f73-98e7-9a34f376431a | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/shield_break/draw_12.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 12 |
| ccb0c290-8f27-4f76-b01f-37dcd856bd4e | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/shield_break/draw_14.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 14 |
| 5fcfb627-9490-4ac1-907f-e32e82132fc8 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/shield_break/draw_16.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 16 |
| a2f4a739-bcf6-49d1-9989-c5890f633e2f | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/shield_break/draw_18.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 18 |
| 9926998e-6061-4866-ad58-b15f2925b1dc | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/shield_break/draw_21.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 21 |
| e20c9397-8123-4759-9af5-027b32a5a163 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/shield_break/draw_24.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 24 |
| dbba1f7a-ed7b-4b58-8544-6c878d268cc0 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/shield_break/draw_26.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 26 |
| 707bc507-b1cf-411e-8fa2-37c57a355025 | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/shield_break/draw_29.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 29 |
| 94558b8c-44fa-446e-a8f4-a2a08281943e | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/shield_break/draw_32.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 32 |
| 34ee2496-af1f-42bf-81cf-cff1c077071c | gpt_image_2_6 | 1.25 | `art/reference/ronin/dense/shield_break/draw_34.png` | Dense redraw (batch 2, smashes, bair spike, air dodge, teeter, shield_break): shield_break drawing 34 |

## UI depth pieces (2026-12-10)

The owner: "go through the game and enhance the UI it looks kinda flat and bland". Three pictures, gpt_image_2_6, 0.75 credits each, 2.25 credits. Raw: `art/ui/raw/ornament/`. `tools/art/ui/ornament_art.py` keys out the magenta and pixels them to game scale in `art/ui/orn/`: `frame_l.png`, `frame_s.png` and `frame_o.png` (the bronze filigree frame, 9-slice), `stone.png` (tiled faintly under screens) and `divider.png` (the gilt flourish under headings). The bevelled button plates (`btn_*.png`, `field.png`) are drawn by the same script, no model.

| Picture | Job id |
|---|---|
| frame: bronze filigree square frame | `6743a560-25b8-4c63-8768-3a23ad99bc52` |
| stone: dark plum stone texture | `bc7b9570-e2f0-4d6a-bcb1-fbd8ed20c8fe` |
| divider: gilt heading flourish | `12771e8a-096a-49f3-8ce3-376a84faaebd` |

## Roster portraits (2026-12-10)

The owner: "the choose your fighter should look like the smash roster". Two painted busts, gpt_image_2_6, 1:1, 0.75 credits each, 1.5 credits. Each was made from that fighter's idle sprite (6x, as a reference). Raw: `art/ui/raw/portraits/`. `tools/art/ui/portrait_art.py` crops and pixels them to `art/ui/portraits/<fighter>.png` (96 x 96, 48 colours) for the roster tiles in `view/fighter_select.gd`.

| Picture | Job id |
|---|---|
| gladiator bust | `0010b363-7643-451f-9c32-eca2d620867d` |
| ronin bust | `e4859124-919c-43e8-95b3-e71b93948c26` |

## Causeway widened (2026-12-10)

The owner chose to widen the Drowned Causeway ("yesfix ALL"). One picture, gpt_image_2_6, 21:9, 0.75 credits: the plate (far + main) set in the middle of a 1260 x 540 canvas with grey sides, painted out so that the bridge breaks off just past each end of the floor. Raw: `art/ui/raw/v2/causeway_wide.png`. `widen()` in `tools/art/stages/build_stages_v2.py` tones the sides to the plate (per channel, then row by row at each seam), pixels them with the plate's own 64-colour palette, and puts the plate back in the middle pixel for pixel. `far.png` and `main.png` are now 1216 wide, 128 art px (64 world px) past each screen edge.

| Picture | Job id |
|---|---|
| causeway, widened with broken bridge ends | `220d9ed5-05e5-4551-a4eb-f602a538e355` |

## Getup attack back sweep (2026-12-10, owner-approved hitbox-audit pick 1, cap 25 credits, balance 126.5 before)

The back hit (frames 18-19) was not drawn: both drawings showed the blade in front. One edit job per fighter,
from the game cell scaled x4 nearest (no other reference), gpt_image_2_6 high 1k 1:1.

| Job id | Model | Credits | File | Note |
|---|---|---|---|---|
| 0f254c49-8caf-4885-90cb-9e7899078249 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/getup_back/draw_back_1.png` | Gladiator getup_attack cell 5: sword arm back, blade low behind him |
| 44d2e671-df38-41c6-a7d2-d3da0b153ced | gpt_image_2_6 | 1.25 | `art/reference/ronin/getup_back/draw_back_1.png` | Ronin getup_attack cell 6: two-handed katana low behind him |

## Grab sample (2026-12-10, owner: "make animations for the grab ... just like smash ult"; sample before any batch)

The Gladiator's grab, pummel and forward throw, 5 drawings from new rig poses (grab-sample gs.py), refs: the pose,
concept A 4f4ac6fa, the look-still 415ef8b4. gpt_image_2_6 high 1k 1:1.

| Job id | Model | Credits | File | Note |
|---|---|---|---|---|
| a7af7fb6-e24b-438f-9bbf-db6ffdf96cfa | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_a/draw_00.png` | Grab sample: grab |
| e285570c-1a59-4054-9e51-df70284ed869 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_a/draw_01.png` | Grab sample: hold |
| 0938a22e-6b6e-47b1-8d84-a7927163d61b | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_a/draw_02.png` | Grab sample: pummel |
| 07f2e7e2-35ac-442d-82b1-794bf84d8098 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_a/draw_03.png` | Grab sample: fthrow brace |
| 05016278-9723-4966-8d4f-caf8728ada7c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_a/draw_04.png` | Grab sample: fthrow shove |

Result: drawings 00, 02, 03, 04 usable (shield stays in front, pummel is a hilt strike). Drawing 01 (hold) rejected: the model drew the held fighter into it; the sample GIF uses cell 03 for the hold. Cell 04 has a small dark-blue patch on the sword arm from the palette snap. Sample: `D:/RelicBrawl-work/scratch/grab-sample/gladiator_grab_sample.gif`. Not in the game.

## Grab + footstool batch (2026-12-10, owner: "Yes to the grab and footstool", cap 80 credits)

Rig poses: D:/RelicBrawl-work/scratch/grab-sample/gb.py (both fighters), prompts prompts.py there. gpt_image_2_6 high 1k 1:1.
Gladiator refs: the pose, concept A 4f4ac6fa, the look-still 415ef8b4. Ronin refs: the pose, warrior_ronin ab02dc00, the idle drawing 2a1b13dd.
Reused, not drawn: pivot grab = standing grab flipped, pummel wind-up = hold, grab release = hit; the Gladiator's grab, pummel and forward throw are the sample's (grab_a).

### Gladiator (19 jobs, 23.75 credits)

| Job id | Model | Credits | File | Pose |
|---|---|---|---|---|
| 6f89e3e7-efb6-4125-a3bf-e5f38a40cb80 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_b/draw_00.png` | grab_wind |
| 1211627b-a301-4bf2-a02a-c11d431ce2a7 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_b/draw_01.png` | whiff |
| 7aee9852-77c4-4078-a6ec-1367630548fd | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_b/draw_02.png` | dash_grab |
| 791be82f-dc87-43e5-a927-1d95793aad0f | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_b/draw_03.png` | hold |
| 47e2a460-328f-46ca-88e9-6ec2d3d26c41 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_b/draw_04.png` | bthrow_turn |
| 372406fb-7af1-4de8-9a5c-935e09fafc73 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_b/draw_05.png` | bthrow_heave |
| b2a8ac25-204f-4dc0-baca-955203a0e236 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_b/draw_06.png` | bthrow_follow |
| 23ed2734-8e8c-4fee-b825-fe56fb2f82fd | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_b/draw_07.png` | uthrow_crouch |
| 3c88d452-199b-442f-92b4-c3947356c26e | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_b/draw_08.png` | uthrow_launch |
| 49caef2c-84be-4d0e-9a1b-db7def73986b | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_b/draw_09.png` | uthrow_follow |
| f18ca820-571d-4fd6-9e7b-13e6ffb27360 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_b/draw_10.png` | dthrow_lift |
| 603b90e4-98c0-47c1-856f-cb36fddb5ba8 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_b/draw_11.png` | dthrow_slam |
| 2dd46deb-0825-4c54-98e2-f5acb9576723 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_b/draw_12.png` | dthrow_pin |
| 99eabe42-b2c7-44d8-a91e-ce25a2cc5654 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_b/draw_13.png` | stool_jump |
| 5082188c-3b2f-43c0-b279-75e3f482948f | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_b/draw_14.png` | v_grabbed |
| 84de4d65-fa35-4f89-99b1-c4290ff3b510 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_b/draw_15.png` | v_pummeled |
| 9f40b270-665e-47a3-90da-d3d5b4e96cf0 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_b/draw_16.png` | v_thrown |
| 561caddf-9c09-47f0-be18-079514147033 | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_b/draw_17.png` | v_stooled |
| f1ab56af-0365-4c8e-bf06-3bd6a6a9066c | gpt_image_2_6 | 1.25 | `art/reference/gladiator/grab_b/draw_18.png` | v_treadfall |

### Ronin (23 jobs, 28.75 credits)

| Job id | Model | Credits | File | Pose |
|---|---|---|---|---|
| 86884e96-e5b6-4754-9a2d-7d32baadea08 | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_00.png` | grab_wind |
| a6f57a93-5eff-40e6-92d8-66d93d78e7c0 | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_01.png` | grab |
| 229d984a-dbd5-4b47-956c-c9fc91fca994 | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_02.png` | whiff |
| f502efc3-bab1-41d7-8715-1355a15df583 | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_03.png` | dash_grab |
| af893bb8-6a41-4390-ab85-370cc6c7bf98 | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_04.png` | hold |
| a744036c-9404-4845-9049-42ab2496871f | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_05.png` | pummel |
| 5dd1cdcb-6c4f-4c1e-a707-2f0d0ff68505 | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_06.png` | fthrow_brace |
| 4ca65b04-38b8-435d-ac06-cc4874542e97 | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_07.png` | fthrow_push |
| 5b691c4a-401d-44b7-b8c6-084b722520a6 | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_08.png` | bthrow_turn |
| 01275fe3-7ca8-47fb-acae-444ae85d83d5 | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_09.png` | bthrow_heave |
| c46d058d-05ec-4315-8ba0-4851c9a562b0 | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_10.png` | bthrow_follow |
| 42de1081-7714-40f9-b2e0-4617b622e19e | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_11.png` | uthrow_crouch |
| 72cf5e4b-9502-4231-9454-dd20d6d7e350 | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_12.png` | uthrow_launch |
| e63c1395-eb87-4f22-b0b7-611b3eb46a65 | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_13.png` | uthrow_follow |
| daf30219-6a0a-4894-82ec-f39dd88a801d | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_14.png` | dthrow_lift |
| a5f6aef1-e71f-41f9-9c87-bc8f9160524e | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_15.png` | dthrow_slam |
| 0c8efeb7-10c2-4791-89f1-ada671f05df3 | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_16.png` | dthrow_pin |
| 2e7f26cc-36d2-4931-888d-211f31aa9868 | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_17.png` | stool_jump |
| 9e17f285-b4ad-4b5f-af26-78352fee0a7b | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_18.png` | v_grabbed |
| daf91d62-3805-48f6-b5be-81bf0a6c464f | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_19.png` | v_pummeled |
| 0b7333d4-da9e-4911-a8ea-3e14cf38ac10 | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_20.png` | v_thrown |
| b411c653-5c1c-4a22-8db2-67ea994033e2 | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_21.png` | v_stooled |
| 12650a9a-9135-4acc-98e2-1a0a20329900 | gpt_image_2_6 | 1.25 | `art/reference/ronin/grab_b/draw_22.png` | v_treadfall |

## Music (2026-12-18)

**Higgsfield, model ElevenLabs Music v2.5.** Original music generated by the owner himself, 128 kbit/s MP3, kept in `D:/RelicBrawl-work/music/`. The owner first had three tracks in the build (title_theme, match_battle, match_last_stock), then judged them "terrible" and chose: "Just make the swamp song the main title and have it keep playing." Those three, stage_fjord and stage_pyramid are not in the build.

| Asset | Source | What was changed | Human pass |
|---|---|---|---|
| `art/music/theme.ogg` (the swamp; taken out 2026-12-25, when the maps got their own composed songs, art/music/<map>/song.ogg) | owner's `stage_swamp.mp3` (52 s) | `tools/art/music/make_loops.py`: the trailing silence after the song's own fade-out cut to 0.3 s so it loops whole, intro to fade-out (51.4 s); re-encoded to Ogg Vorbis q4. No notes changed | The owner chose the track; listen to the restart in a build |

## Roster portraits (2026-12-18, owner: "The portraits are good")

No credits spent. `art/ui/portraits/{gladiator,ronin,knight}.png` (96 x 96, 48 colours) and their 420 x 420 raws in `art/ui/raw/portraits/`, made by `tools/art/ui/portrait_art.py`. Sources: the Knight from the Grok victory pose `kn_victory.png` (knight free kit), cut to head and shoulders; the Gladiator and Ronin from busts ChatGPT drew in the Knight's style for the supervisor (`gladiator_bust_1.png`, `ronin_bust_1.png`), used full frame. Finish: the grey backdrop keyed out where it meets the edge, toned to dusk and lit from the left, set on one code-mixed plum sky with faint rain; the Ronin lifted x1.6 at 1.2 contrast, the Gladiator 13% less saturated. A reviewer subagent checked the set and the stock icons at 1x and 4x. The earlier painted Gladiator and Ronin busts are retired from the game; their history entries above stay.

## Painted UI drop-ins (2026-12-18)

No credits spent here; ChatGPT images made by the supervisor's worker and approved by the owner. Disclosed as AI art.

- The nine roster busts (huscarl, hoplite, shinobi, horse_archer, jaguar, medjay, immortal, celtic_champion, iklwa): from `results/portraits/<id>_bust_1.png`, pixel-finished by `tools/art/ui/bust_raws.py` and `portrait_art.py` into `art/ui/portraits/`, `art/ui/arena/relief_*`/`tile_*` and `art/ui/portraits/hud/<id>_bust.png`.
- `art/ui/portraits/hud/ronin_stock.png` (15 x 15): from `menu_art/ronin_stock_head.png`, with its half-transparent alpha made solid.

## Web loading-screen backdrop (2026-12-18, owner: "Looks great")

**ChatGPT image**, drawn by the supervisor's worker from `overhaul/art_requests/en1_layout_guide.png` (EN1-1). No Higgsfield credits. Raw 1672 x 941: `art/ui/raw/en1_backdrop.png`. It is shown on the web build's loading page only (players see it), so it needs disclosure like the rest.

| Asset | Source | What was changed | Human pass |
|---|---|---|---|
| `tools/net/loader/loader_backdrop.png` (960 x 540, copied to the web build's `loader/` by `tools/net/export_web.sh`) | the raw above | `tools/art/ui/en1_backdrop.py`: area-averaged down to the 960 x 540 game grid, quantized without dither to 64 of its own colours (no `menu_paint.json` palette exists yet), every lone pixel folded into its neighbours; 8-bit PNG. Shown only at whole-number scale, nearest. No pixels drawn by hand | The owner approved the painting; the finished pixels need his look on a real web build |

## Loader plate, menu backdrop and results laurel (2026-12-18, owner-approved)

**ChatGPT images**, drawn by the supervisor's worker from the `overhaul/art_requests/` layout guides (MENU_ART.md EN1-2, EN4-1, RESULTS-3). No Higgsfield credits. Raws: `art/ui/raw/{en1_plate,en4_bg,results_laurel_small}.png`. Players see all three, so they need disclosure like the rest. All finished by `tools/art/ui/menu_art.py`: area-averaged to the game grid, hard alpha, few colours, no dither, shown at whole-number scale.

| Asset | Source | What was changed | Human pass |
|---|---|---|---|
| `tools/net/loader/loader_plate.png` (960 x 540, web loading page; replaces the code-drawn one) | `en1_plate.png` | Re-keyed on the magenta (the raw's alpha had holes in the banners); the wall course recoloured from plum to the arena's dark stone; the Greek key redrawn on the pixel grid; the groove made flat; the lettering set by code in Cinzel | The finished pixels need the owner's look on a real web build |
| `art/ui/painted/en4_bg.png` (960 x 540, main menu and Controls backdrop) | `en4_bg.png` | 96 of the painting's own colours | The owner approved the painting |
| `art/ui/painted/results_laurel_small.png` (24 x 24, either side of VICTORY) | `results_laurel_small.png` | Colours moved to `art/ui/palettes/menu_paint.json` (plus its own where that has nothing close) | The owner approved the painting |

## Cloud transitions (2026-12-18)

The owner: "I want spinning and swirling clouds"; of the painted dusk vortex, "Yes looks good for clouds"; reference: "Use the causeway art as the main art reference" (for the painting's style, not a palette lock). No Higgsfield credits spent.

**ChatGPT (image generation), for the supervisor's worker.** Three plates painted in the causeway's and the title plate's style. Raw: `art/ui/raw/transition/vortex_dusk.png`, `vortex_night.png` (1254 x 1254) and `vortex_band.png` (1672 x 941).

| Asset | Source | What was changed | Human pass |
|---|---|---|---|
| `art/ui/transition/vortex_dusk.png`, `vortex_night.png` (640 x 640), `vortex_band.png` (854 x 480) | the three raw plates | `tools/art/ui/vortex_plates.py`: scaled to the size shown (about 2 screen px a pixel) and stepped to 32 levels a channel, so they sit with the game's stepped skies. `view/transition.gd` turns, swirls and cuts them in a shader; it draws no cloud of its own | The owner approved the dusk plate and the moving sample ("It's cool ... it's good"); the night plate and the band were shown in the same sample. A match check against the causeway and title skies (value range, saturation, pixel density) is in `D:/RelicBrawl-work/overhaul/samples/TR/TRANSITIONS_SPEC.md` |

The earlier Higgsfield veil (`art/ui/transition/cover.png`, `maps.png`, "Menu transitions" above), its raws and `transition_art.py` are deleted: the game no longer uses them.
## The Knight's portrait in his fight look (2026-12-18, the owner said yes to the sample)

`art/ui/raw/portraits/knight.png` (420 px) and what is cut from it (`portraits/knight.png`, `portraits/hud/knight_bust.png` and `knight_stock.png`, `arena/relief_`, `tile_`, `slot_` and `slot_off_knight.png`): **Adobe Firefly, using Google's Gemini Nano Banana 2.1**, `previews/knight_free_kit/results/firefly_poses/portrait_sample.png` (1024 px, outside the repo). Background cut, recoloured to his fight palette, set on the playable fighters' plum ground by `tools/art/ui/knight_portrait.py`. The bust before it is kept as `raw/portraits/knight_old.png`.

## Roster icons of the redesigned fighters (2026-12-21)

No credits spent and nothing generated or redrawn here: cropped and reduced from the owner's own 18 pictures, `D:/RelicBrawl-work/redesigns/png/warrior_<name>.png` (1024 px, outside the repo; each a design picture: AI art, made for the project with Google's Nano Banana 2 (as told by the project's owner; no job record), December 2026), by `tools/art/ui/redesign_icons.py`. They replace the nine roster busts of 2026-12-18 and add chief, hussar, monk, bestiarii, han_vanguard, pirate, napoleonic and hero_of_rome (`warrior_maximus.png`). The Ronin's new icons are in `D:/RelicBrawl-work/redesigns/icons/ronin_new/`, not in the game, until his new fighting art is.

## The Warchief's fighting art (2026-12-21)

`art/frames/chief/` (`sheet_0.png` to `sheet_10.png`, `chief.json`): about 930 drawings of him, his ancestor, his axe and his vulture, from the design picture `warrior_chief.png`. **AI art**: drawn by the supervisor's workers on 21 and 22 December with Google's Nano Banana 2.1 (shown as Gemini 3.1 Nano Banana 2 on Firefly's page from 22 December), partly in Adobe Firefly and partly in Google Flow; how his small stock head (`art/ui/portraits/hud/chief_stock.png`) was made is not recorded. Picked, cut and cleaned by hand-written scripts (`D:/RelicBrawl-work/redesigns/chief/`, outside the repo, with the prompts and the pick of each move in `moves.txt`), then packed by `tools/art/atlas/pack.py` from `tools/art/atlas/chief.json`. Not redrawn, blended or morphed on the way.

His up special, the ghostly vulture (14 drawings of him, 17 of the bird and its claws cut from 8 of them, 2026-12-22), was drawn the same way (`redesigns/chief/up_b_vulture/`, with its log); it replaces the line and hook, which are out of the pack.

His side special, the wind ball (32 drawings of him, 2026-12-23), was drawn with Google's Nano Banana 3 in Google Flow (`C:/RelicBrawl-work2/chief_sideB_raw/`, with its log); its bird and wind (second look, 16 drawings of the bird, 22 of the wind, with loose feathers and streaks laid over by script) in Adobe Firefly with Google's Gemini 3.1 (Nano Banana 2) (`C:/RelicBrawl-work2/fx_raw/`, V3b to V10); it replaces the run with its chop, stop and touch.

His trails (`art/fx/chief/`, `tools/art/fx/axe_trails.py`) and the launch smoke and pale mist (`art/fx/launch_puff.png`, `mist_pale.png`, `tools/art/fx/puffs.py`) are **not** AI art: pixelfx's own frames, bent along his axes' path or recoloured (`art/fx/CREDITS_pixelfx.txt`).

## The Jarl's fighting art (2026-12-22)

`art/frames/huscarl/` (`sheet_0.png` to `sheet_6.png`, `huscarl.json`): 816 drawings in 147 animations, from the design picture `warrior_danish_warlord.png`. **AI art**: drawn in Adobe Firefly and Google Flow with the model Gemini Nano Banana 2.1 by the supervisor's workers, picked, cut and cleaned by hand-written scripts (`D:/RelicBrawl-work/redesigns/jarl/`, outside the repo, with the prompts in `PROMPTS_*.md` and the pick of each move in `moves.txt`; the copy packed is `redesigns/jarl_packed/`), then packed by `tools/art/atlas/pack.py` from `tools/art/atlas/huscarl.json`. Not redrawn, blended or morphed on the way. His walk is a second one, four drawings twice round (`walkA_01-04.png`, same tool), picked by the owner on 2026-12-22.

His Grave Leap (side special), his Turncloak (down special, on the ground and in the air) and his neutral air are second ones too, made the same way (`ss_*`, `sd*`, `nair_01-17`, prompts beside them); the first hook, cloak and neutral air are out of the pack. `art/frames/huscarl/carry.json`, where a carried or stuck foe is drawn, is measured by script, not AI. The Truce's effects (`nspecial_hold/half/full.png`, `art/fx/truce_*.png`) are pixelfx frames, **not** AI art; the broken floor round a stuck foe is drawn by code.

His cloak half fallen after a held smash (`sheet_7.png`: `fsmash_release`, `usmash_release`, `dsmash_release`): **AI art**, one picture each, 23 December 2026, an image model edited the cloak on his own drawings (order: `redesigns/chief_one_axe/ORDERS.md`, part B; the tool's version is not confirmed here; raws `C:/RelicBrawl-work2/jarl_cloak/raw/`). Only the cloak is taken from it, the man is the older drawing.

His helpless fall (`helpless` on `sheet_7.png`): **AI art**, one row of four, 23 December 2026, drawn from his own fall in Gemini by the supervisor's workers (order: `redesigns/more_moves/ORDERS.md`, N1; raw `C:/RelicBrawl-work2/more_moves/raw/jarl_helpless_01_04_b.png`). The cloak's free end is set waving by whole pixels in each picture.

His trails (`art/fx/huscarl/`, `tools/art/fx/jarl_trails.py`) are **not** AI art: pixelfx's own frames bent along his axe's and sword's path (`art/fx/CREDITS_pixelfx.txt`). His stock head (`art/ui/portraits/hud/huscarl_stock.png`, 15 x 15) is set by hand from his drawing.

## The seven new maps (2026-12-22)

`art/stages/{cloudstep,hotgates,steppe,citadel,oldstones,quay,montsaintmichel}/`: `far.png`, `main.png` and the quay's `sling.png`. **AI art**: backdrops, decks and platforms, and Mont-Saint-Michel's whole painting, drawn in Google Flow and Adobe Firefly with Google's Nano Banana 2.1 from the game's own maps as references (`D:/RelicBrawl-work/redesigns/stages2/`, outside the repo, with the prompts and a log). Cut, smoothed, brought to 64 colours and fitted to the layouts by script (`tools/art/stages/build_maps6.py`).

`foot.png` (moving grass or water at the deck's foot: Hot Gates, Steppe, Quay, Mont-Saint-Michel) is **AI art** too: two more drawings of the same painting from the same model, only its grass or water moved on. (All moving grass was taken out on 2026-12-29.) `glow.png` is the painting's own light.

Their weather and mist are **not** AI art: pixelfx frames (MIT; petals, snow, rain, fog and fireflies) in each map's colour. Nothing that moves is drawn by script. The Castle's petals were turned from pink to a pale white by script (2026-12-29).

## The Shaolin's fighting art (2026-12-22)

`art/frames/monk/` (`sheet_0.png` to `sheet_7.png`, `monk.json`): his finished drawings from the design picture. **AI art**: drawn by an image model run by the supervisor's workers (`D:/RelicBrawl-work/redesigns/shaolin/`, outside the repo), packed by `tools/art/atlas/monk_pack.py`. Every move has drawings of its own; a few in-between drawings are still to come. His trails (`art/fx/monk/`, `tools/art/fx/monk_trails.py`), the fan of his staff and the wood marks (`art/fx/dyn/mark_wood_*`) are pixelfx frames, **not** AI art; his sounds are Kenney's (CC0). His stock head (`art/ui/portraits/hud/monk_stock.png`, 15 x 15) is set by hand.

His Golden Ghosts (side special, `art/fx/monk/sspecial.png`): **AI art**, four drawings (`redesigns/shaolin/chi/cut/ghost_1.png` to `ghost_4.png`, outside the repo) from Adobe Firefly with Google's Nano Banana 2, 1K, 0 credits, 22 December; cut and coloured by script, laid together by `tools/art/fx/monk_ghosts.py`. The owner on the clip: "looks good".

His back air kick (10 pictures, twelve drawings), his slide, its kick and the dive (13 pictures) and the light strips of his Chi Aura (`art/fx/monk/aura.png`): **AI art**, all from Adobe Firefly with Google's Nano Banana 2, 1K, 0 credits, 22 December; raw pictures and prompts outside the repo in `redesigns/shaolin` (raw/BK3 to BK20, raw/DS1 to DS6, chi/raw/strips.png). Cut by script, packed by `tools/art/atlas/monk_pack.py`; the aura's edge and shine are drawn by a shader. The owner on the clips: "Yes, the monk back kick is good.", "Yes, like that".

His Golden Whirl (three gathering and seven whirling drawings, `redesigns/shaolin/chi`, and the light strips of the aura again, laid round him by `tools/art/fx/monk_whirl.py`): **AI art** from the same source and day. The five blue stripes on his arm (`art/frames/monk/stripes.png`) are drawn by script over his drawings (`redesigns/shaolin/chi/stripes.py`), no image model. The owner: "That shit looks amazing.", "Yes, like that".

## Attack effect layers and the Quay's gusts (2026-12-22)

`art/fx/layers/` (`B2` blood, `S2`, `S3`, `S4` sparks, `T1` to `T3` torn air behind a launch, `E01` the Jarl's pound, `E02` the Knight's smash). **AI art**: drawn in Adobe Firefly with Google's Nano Banana 2.1 by the supervisor's workers, 0 credits; orders, prompts and raw pictures in `D:/RelicBrawl-work/redesigns/fx/` (outside the repo), cut there and copied in by `tools/art/fx/layers/take.py`. The owner approved them from clips. `S4` is in the folder but switched off (`content/fx_layers.json`).

`art/fx/buried/` (the floor broken round a fighter driven into it: holes, burst, loose slabs, crumbs) and `art/frames/<fighter>/stuck.png` (his two drawings in the hole; the Ronin and the Gladiator show drawings they had): **AI art**, drawn in Adobe Firefly with Google's Nano Banana 2.1, 0 credits (23 Dec 2026). Orders and raw pictures: `D:/RelicBrawl-work/redesigns/buried/` (outside the repo). Cut by `tools/art/fx/buried/cut.py`, `stuck.py` and `monk_stripes.py` (the stripes on his arm are drawn by script): made smaller, the front slabs pushed up to the back ones, the stone turned grey and coloured per map in `view/buried.gd`.

`art/stages/quay/`: `wave.png`, `gust_rain.png` and `gull.png` are **not** AI art: pixelfx frames (MIT) of its breaking wave, storm rain and bird, recoloured. `crests.png` is cut from the Quay's own `foot.png`, so it is **AI art** like that one. The owner on the clip: "Good like that".

## The Fjord, the Swamp and the Causeway redrawn (2026-12-22)

`far.png`, `main.png`, the Swamp's `main_glow.png` and each map's `foot.png` (what moves) in `art/stages/{fjord,swamp,causeway}/`: **AI art**, whole pictures drawn over the old maps in Google Flow with Google's Nano Banana 2.1, brought to the game by `tools/art/stages/build_old3.py`. The Swamp's mist and fireflies are now pixelfx frames (MIT). The Fjord's snow and the Causeway's rain are as they were.

## Wind on Mont-Saint-Michel and the Colosseum (2026-12-22)

`art/stages/colosseum/`: `foot_dust.png`, `gust_dust.png`, `gust_glow.png`, `gust_wisps.png` and `gull.png` come from `tools/art/stages/gusts.py`; the gull is the pixelfx bird (MIT), recoloured, **not** AI art. `art/stages/montsaintmichel/crests.png` is cut by the same script from the map's own `foot.png`, so it is **AI art** like that one. The owner on the clip: "Yes, put it in".

## The title on the new Causeway (2026-12-22)

(gone since 2027-01-01: the title stands on the live Causeway) `art/ui/bg/title_plate.png` and `title_waves.png`: **AI art**, the Causeway's own pictures (Google's Nano Banana 2.1, the entry above) from further off, the cloud at its top mirrored on; made by `tools/art/stages/build_old3.py <raw folder> title`. `art/ui/title/*.png`: pieces cut unchanged but for their size from the fighters' and effects' sheets already listed here, `tools/art/ui/pack_duel.py`; the fights are recorded by `tools/art/ui/record_duel.gd`.

Its rain (the owner: "Make it raining in the title"): `title_rain.png` and `title_drops.png` are the pixelfx storm, crown and ripple (MIT, `tools/art/stages/pfx_frames.mjs`), recoloured, **not** AI art; `title_lit.png` is **AI art**, the lit clouds and the deck's lightest strokes cut from `title_plate.png`. All three by the same `build_old3.py ... title`.

## The Knight's four specials (2026-12-23)

`art/frames/knight/{nspecial,nspecial_hold,sspecial,uspecial,cleave,cleave_land,dspecial,plunge,crash}.png`: **AI art**, his body, 22 and 23 December 2026. The new poses are drawn in Adobe Firefly with Google's Nano Banana 2 (Gemini 3.1), each from his approved drawings; the others are his own approved drawings of the forward smash, up smash, forward air, dash attack, double jump and air dodge (the entries above). Cut by `tools/art/keys.py`'s rules, laid out by `tools/art/knight_specials_cells.py`; the source of every cell is in `handoff/knight_specials/cells_source.json`.
The blade that turns red and burns (`art/fx/knight/nspecial_*.png`) is his own drawn blade recoloured by `tools/art/fx/knight_specials.py`, without flames. Its flames (`art/fx/knight/fire.png`, 29 December 2026, packed by `tools/art/fx/knight_fire.py`): those on the blade, the trail on the way down and the burst on the floor are **AI art**, five pictures drawn with Google's Nano Banana; the sparks, embers, grit, smoke, loose tongues and low fire (`strike_*`, `smoke_*`, `lick_*`, `puff_*`) are rendered with pixelfx's core (MIT, art/fx/CREDITS_pixelfx.txt) by `tools/art/fx/dyn/fx/burn.js`, **not** AI art. The ribbon of the climb (`art/fx/kn_cork.png`, `art/fx/layers/KNB.png`) is **AI art**, one Firefly picture (`UB_trail`) cut and aged by the same script. The crack and the fire on the floor (`kn_crack_0` to `3`, `kn_fire_1`, on the title and by the camp fire, and `kn_fire_2`) are pixelfx `impacts/ground-slam` and `fire/torch`, the broken floor (`kn_slam`) pixelfx `impacts/heavy-landing` (all MIT), recoloured or shortened, **not** AI art. No new sounds.

His side special on the floor, the chain of slashes (29 December 2026): the 60 drawings of `sspecial`, `slash_2`, `slash_3`, `slash_4`, `slash_4_back`, `slash_4_up` and `slash_4_down` are **AI art**, drawn with Google's Nano Banana from his approved drawings and laid out by `tools/art/knight_side_b.py`; eleven of them (SB52 to SB62) were drawn afterwards between two of the others, for a smoother chain. The thrust they replace is his in the air (`sspecial_air`). Their fire (`art/fx/knight/tongues.png`, `tools/art/fx/knight_tongues.py`) is **not** AI art: pixelfx's own flame tongues, laid along the blade's way in the game; the sparks and smoke with them are the pixelfx ones above. The glowing blade (`art/fx/knight/heat.png`) is his own drawn blade recoloured by `tools/art/fx/knight_heat.py`; the line its point draws and the red behind it are drawn by the game.

## The Jarl's spirit serpent and the movement effects (2026-12-23)

`art/fx/move/*.png`: **AI art**, drawn for this game, 23 December 2026, with Google's Nano Banana, as ordered in `redesigns/fx/movement/ORDERS.md` (the version set is not confirmed here; raws `C:/RelicBrawl-work2/fx_raw/` and `redesigns/fx/movement/raw/`); cut, coloured and set on the game's grid by `tools/art/fx/move/cut.py`. `storm*` is the Jarl's; `spirit` is the Warchief's, `chi*` the Shaolin's, `steel*`, `wind`, `gust` and `tip` the Knight's, on his 0.55 px grid; `content/move_fx.json` says which move shows which.

Not AI art in that folder: `chips.png`, `chips_small.png`, `glints.png`, `ghost_reach.png`, `ghost_lift.png`, `ghost_heave.png`, `shed_*.png` and `hit_*.png` are frames rendered with pixelfx's core (MIT, art/fx/CREDITS_pixelfx.txt) by `tools/art/fx/dyn/fx/chips.js` and `motes.js`, laid over the drawn pieces.

`art/fx/move/shield_shards.png`, the pieces of a broken shield (2026-12-30): cut by script (`tools/art/fx/move/shield_shards.py`) from two **AI art** drawings made for this game, which are not in the repo themselves:
- The bronze rim: `G2_shield_break.png`, drawn in Adobe Firefly with Google's Gemini 3.1 (Nano Banana 2), 1K, 16:9, in the night to 23 December 2026 (file saved 23 December). Job id: not known.
- The glass: `fx_glass.png`, a breaking bottle drawn for Blackbeard, in Google Flow with Google's Nano Banana, 16:9, 30 December 2026. Version: not recorded for this drawing; the one just before it in the same run was made with Nano Banana 2.1. Job id: only its first eight characters are known, `14440461`.

Changed after, all by script, no pixels drawn by hand: five pieces of the rim cut out, turned in 8 steps, set on the game's grid and coloured from peach to old bronze; five pointed splinters cut out of the bottle's glass, turned the same way, made grey, darker and see-through, with one lit edge drawn by the script. The game gives them the player's colour.

## Birds over the maps (2026-12-23)

`art/birds/*_fly.png` and `*_hit.png`, 12 birds: **AI art**, drawn in Google Gemini and, for the last ones, Adobe Firefly with Nano Banana 2, 23 December 2026 (log: `redesigns/birds/LOG_DRAW.md`, raws `C:/RelicBrawl-work2/birds_raw/`); cut and set on the game's grid by `tools/art/birds/build_birds.py` and `tails.py`. The Colosseum's painted `gull.png` is no longer used.

## The new knockouts (2026-12-23)

`art/fx/ko_glass/{knight,chief,huscarl,monk}.png`, each fighter flat against the screen's glass: **AI art**, one picture each, 23 December 2026, Google Flow, Nano Banana 3 as ordered (the log does not confirm the model; `C:/RelicBrawl-work2/ko_glass_raw/`), from his own approved drawings; cut and sized by `tools/art/ko_glass.py`. The Warchief's and the Jarl's were drawn again the same day with a squashed face, the Jarl now holding his axe: Adobe Firefly, Gemini 3.1 (Nano Banana 2), 1K, raws `KO_glass_chief_face.png` and `KO_glass_jarl_face.png` in the same folder. The flight into the distance uses the fighters' own tumble drawings; its sounds are the game's own.

`art/fx/ko_edge.png`, the blood a knockout sprays in over the screen's edge, eight drawn stages: **AI art**, 23 December 2026, Adobe Firefly, Gemini 3.1 (Nano Banana 2), 1K, one picture a stage over our own simulated guide. Order: `redesigns/knockouts/BLAST_ORDERS.md`; raws: `C:/RelicBrawl-work2/ko_pop_raw/` F1_b, F2_b, F3, F4, F5, F6, F7, F8_cut (F8 with added splashes cut away by script); packed by `tools/art/fx/ko_burst.py`.

`art/fx/ko_burst.png`, the round burst of the finishing blow, nine drawn stages: **AI art**, 23 December 2026, Adobe Firefly, Gemini 3.1 (Nano Banana 2), 1K, one picture a stage over a rough guide of ours; the owner's pick "The whoosh". Prompts: `redesigns/knockouts/BLAST_ORDERS.md`; raws: `C:/RelicBrawl-work2/ko_pop_raw/` P01, P02_b, P03, P04, P05_c, P07_c, P08_c, P09, P10_cut (P10 with one stray comet taken out by script); cut to the game's size and reds and packed by `tools/art/fx/ko_burst.py`. It replaces pixelfx's plasma explosion.

## The Shaolin twirls his staff (2026-12-23)

`art/frames/monk/twirl.png` and its stripes in `stripes.png`: **AI art**, drawn in Adobe Firefly with Google's Nano Banana 2 (Gemini 3.1), 23 December 2026; cut by the drawer's `redesigns/shaolin/emote/cuttwirl.py` (one size by the head, the staff's ends pushed in on two drawings, the front foot drawn in on two), packed by `tools/art/atlas/monk_emote.py`. His second idle, in the place of the staff's roll over his shoulders: in a fight, on the select and on the versus splash. The swish is the game's own. The owner's order: "just twirls his staff in a circle".

## The Shaolin's emote: a handstand on his staff (2026-12-23)

`art/frames/monk/emote.png` and its stripes in `stripes.png`: **AI art**, drawn in Adobe Firefly with Google's Nano Banana 2 (Gemini 3.1), 23 December 2026; cut and set on one common staff by the drawer's `redesigns/shaolin/emote/cutemote.py`, packed by `tools/art/atlas/monk_emote.py`. Sounds and landing dust are the game's own. The owner's order: "he balances with one hand, holding himself up on a handstand on his staff"; on the clip: yes.

## The Knight's dazed, shield break, win, knocked down, grabs and throw drawings (2026-12-23)

`dizzy`, `shield_break`, `victory`, `taunt`, `knockdown`, `down_wait`, `grab`, `grab_dash`, `grab_pivot`, `grab_hold`, `grab_pummel` and `throw_f/b/u/d` in `art/frames/knight/`: **AI art**, 67 drawings, 23 December 2026, Google Gemini, each from his approved look and the move's old drawing (order: `redesigns/knight_more/ORDERS.md`; raws `C:/RelicBrawl-work2/knight_more/raw/`, log `LOG.md` beside it). Cut and sized by his helm with `C:/RelicBrawl-work2/knight_more/men.py` and `build.py`, then `tools/art/atlas/fine.py`. `helpless`, his limp fall after the up and side special: four more, and `taunt`, his beckoning, five more in place of the win drawings, the same way (raws `C:/RelicBrawl-work2/more_moves/raw/knight_helpless_01_04.png`, `knight_taunt_01_06.png`). `lose`, kneeling on his sword on the win screen: six more (raw `C:/RelicBrawl-work2/knight_more/raw/lose_01_06.png`).

## The Warchief's larger ancestor and the axe's wind (2026-12-23)

`art/frames/chief/sheet_11.png` (anc_answer, 10 drawings; anc_arc, 4; axe_trail, 6): **AI art**, drawn in Adobe Firefly with Google's Nano Banana 2, 23 December 2026, from our own approved ancestor, Warchief and wind drawings. Prompts: `redesigns/chief/ANCESTOR_ORDERS.md`; raws and cutting scripts: `redesigns/chief/ancestor/`. The ice-blue tint, the see-through edges and shins are set by the cutting script. The fine marks on the same sheet (anc_wisps, anc_sparks, axe_flecks) are **not** AI art: pixelfx's own drawings (ice/blizzard-vortex, impacts/hit-spark, impacts/crit-hit, ice/frost-breath; MIT, `art/fx/CREDITS_pixelfx.txt`), their finest marks in pale ice blue (`redesigns/chief/ancestor/tools/cut_pfx.py`). The owner: "it materializes and then boom, smacks you"; "There should be a trail on the tomahawk".

## The Warchief with one axe (2026-12-23)

`idle_one`, `walk_one`, `run_one`, `jump_one`, `fall_one` and `land_one` in `art/frames/chief/sheet_12.png` (73 drawings): his own drawings with **AI art** round the emptied hand, 23 December 2026, Google Gemini as ordered (the exact model is not confirmed here). Order and prompts: `redesigns/chief_one_axe/ORDERS.md`; raws, references and cutting scripts: `C:/RelicBrawl-work2/chief_one_axe/`. Only the part round the hand comes from the new pictures; all the rest, the other axe included, is the old drawing. The small marks on the same sheet (`anc_wisps_small`, `anc_glint`) are **not** AI art: pixelfx's own drawings, as on sheet 11 (MIT, `art/fx/CREDITS_pixelfx.txt`).

## The finishing blow: the Jarl cut in two, and its blood (2026-12-23)

`art/fx/finish/*.png`, `art/fx/gore_*.png`: **AI art**, drawn in Adobe Firefly with Google's Nano Banana 2 (Gemini 3.1), 23 December 2026, from the game's own fighters; cut by the drawer's `redesigns/finisher/cut.py`, `cut_chunks.py` and `cut_bits.py`. The bones and scraps (`bones.png`, `bits_*.png`) are from the same tool (`cut_gear.py`, `cut_bone.py`). `gore_fine`, `gore_mist`, `gore_crown` and `gore_streak` are not AI art: rendered with pixelfx (MIT, `art/fx/CREDITS_pixelfx.txt`) by `cut_pfx.py`.

## The loading screen: the Shinobi's chain on the Knight's sword (2026-12-23)

`art/ui/title/*` (legionary_huscarl, ronin_knight, han_vanguard_chief, impi_monk, each with its `_light` map), `art/ui/menu/men.png` and `men_light.png`: no new drawings. Computer fights recorded with `tools/art/ui/record_duel.gd` and cut out of the fighters' own sheets (their entries above) by `pack_duel.py` and `pack_menu.py`; the loading page's men and scene likewise, lit by `loader_light.py`. 0 credits.

`art/ui/loader/*`: no new drawings. Cut by `D:/RelicBrawl-work/redesigns/loading/work/build.py` from the game's own art: the menu's Causeway (`art/ui/close/causeway.png`), one drawing each of the Shinobi and the Knight, the Shinobi's chain (`art/frames/shinobi/chain.png`), the title's rain and the 5 x 7 letters. The owner's pick. Shown by the web page (`tools/net/web_shell.html`) and in the game (`view/load_screen.gd`). It takes the place of `tools/net/loader/`, which nothing shows any more.

## The fight display: heads, stock signs, figures (2026-12-23, the owner's pick A)

`art/ui/portraits/hud/*_head.png`, `*_sign.png`: no new drawings. Cut by `tools/art/ui/hud_busts.py` from the fighters' AI design pictures (`warrior_*.png`, ChatGPT, not in the repo) and the approved busts in `art/ui/raw/portraits/`; the blood on them is `art/fx/gore_*.png` (see above). Disclosed as AI art like their sources. Six of the signs were drawn for it in Adobe Firefly (AI art, `redesigns/hud/raw/signs_1.png` and `signs_2.png`, not in the repo); the Gladiator's and the Ronin's are the helms of their busts. `art/ui/fx/hud_{figures,blade,whirl}.png` are made by the same tool from Cinzel and plain shapes: not AI art.

## The Medjay's portrait (2026-12-24)

`art/ui/raw/portraits/medjay.png` and every picture cut from it (`art/ui/portraits/medjay.png`, `art/ui/portraits/hud/medjay_bust.png`, `art/ui/arena/{slot,slot_off,tile,relief}_medjay.png`): **AI art**, drawn in Adobe Firefly with Google's Nano Banana from the game's own Medjay, cut with `bust_raws.py` and `pieces()` of `redesign_icons.py`; his beads and the whites of his eyes were put back after the colours were reduced. They replace his pictures of 2026-12-21: running `redesign_icons.py` whole would bring the old ones back. `art/ui/portraits/hud/medjay_stock.png` (15 x 15) is set by hand, no AI art.

## The Jaguar's portraits (2026-12-24)

`art/ui/portraits/jaguar.png`, `art/ui/portraits/hud/jaguar_bust.png` and `art/ui/arena/{slot,tile}_jaguar.png`: his face paint, lost when the colours were reduced, was put back from `art/ui/raw/portraits/jaguar.png`; the pictures themselves are those of 2026-12-21. `art/ui/portraits/hud/jaguar_head.png` is cut by `tools/art/ui/hud_busts.py` from the same AI design picture. `art/ui/portraits/hud/jaguar_sign.png`, his club whole and broken, is set by hand, no AI art. `art/fx/ko_glass/jaguar.png`, the Jaguar flat against the glass: **AI art**, one picture, 24 December 2026, from his own approved drawing; cut and sized by `tools/art/ko_glass.py`, the rest of its pink ground taken out by script, his cloth marked by `tools/art/atlas/cloth.py`.

## The Jaguar's finishing blow and the hole (2026-12-24)

`art/fx/finish/{jaguar,bits_jaguar,decisive_jaguar}.png` and `art/frames/jaguar/stuck.png`: **AI art**, drawn in Adobe Firefly and Google Flow with Google's Nano Banana, 24 December 2026, from his own approved drawing; keyed, cut and sized by script, the arm hole of his chest roughened, one ear of the hood taken from a second picture, his cloth marked by the rule in `tools/art/atlas/cloth.py`. The stuck drawings are cut by `tools/art/fx/buried/stuck.py`.

## The Jaguar's fighting art and effects (2026-12-24)

`art/frames/jaguar/` (`sheet_0.png` to `sheet_11.png`, `jaguar.json`): his about 840 drawings, every move with drawings of its own. **AI art**: drawn on 24 December 2026 in Adobe Firefly and Google Flow with Google's Nano Banana (the version of each picture is not recorded), 0 credits. His main picture was drawn from the design picture `warrior_jaguar_aztec.png` (design picture: AI art, made for the project with Google's Nano Banana 2 (as told by the project's owner; no job record), December 2026) and, for stance and pixel size, the game's own Warchief drawing. The moves were drawn from the main picture, from his own finished drawings and from guides put together of them, one to three men a picture on a flat ground. Orders, prompts, the list of picked drawings and the raw pictures are outside the repo (`redesigns/jaguar/`, `FINAL_LIST.md`). Keyed, cut, brought to one size by head and belt and packed by script, also outside the repo. By script and by hand on the finished drawings: colours evened out, stray pieces, hands and marks taken off, and single pieces of clothing, shield or club completed from his other drawings. The breathing in the idle, crouch and guard lifts his upper body by script, and the turn shows one drawing mirrored. No in-between was blended or morphed.

His effects, `art/fx/jaguar/` (`on_0.png` to `on_4.png`, `slash.json`) and `art/fx/move/jag.png` (the `jag_*` entries of `fx.json`), are laid together from two sources:
- **AI art**, drawn the same way and on the same day: the ghost viper of the whip and the snake punch (heads, skin, tail), the monkeys of the chain, the harpy eagle's head, the jaguar's paw, the spirit jaguar of the taunt, the swing of the club, the bursts of glass and earth and the waves of earth and air. The effect pictures were drawn from the game's own effect pictures of the Medjay. Script cut them, coloured them, made the spirits see-through, bent the viper along its moving curve and set the monkeys one behind the other as the chain.
- **Not** AI art: the grains, clods, dust and glints are pixelfx's own frames or single grains cut out of them, in his colours (MIT, `art/fx/CREDITS_pixelfx.txt`); the glass slivers, the paths of the trails, the swirls round him, the falling grains and the fading are made by our own script, which draws every tick once and packs it. In the game nothing of this is computed, only shown.

## The Highlander's fighting art and effects (2026-12-25)

`art/frames/celtic_champion/` (`sheet_0.png` to `sheet_13.png`, `hold.png`, `celtic_champion.json`): his 770 drawings. **AI art**, drawn on 24 and 25 December 2026 in Adobe Firefly and Google Flow with Google's Nano Banana, 0 credits, each from his own approved drawing; keyed, cut and sized by script, the mark of his cloak by the rule in `tools/art/atlas/cloth.py`.

His effects, `art/fx/celtic_champion/` (`on_0.png` to `on_12.png`, `slash.json`) and `art/fx/move/hl.png` (the `hl_*` entries of `fx.json`): the ghost bear, the wolf's head, the ancestor, the flames with faces and the soft ghostly particles round him and behind the claymore are made by our own script, which draws every tick once and packs it; bear, wolf and ancestor take their shapes from **AI art** drawn the same way; the full charge's bear on both paws is laid together by script from two of its drawings, its open jaws drawn by script. In the game nothing of this is computed, only shown. The particles that are always round him are single motes from `art/fx/celtic_champion/wisps.png`, of the same script, placed by `view/wisps.gd`.

`art/ui/portraits/hud/celtic_champion_head.png` and `celtic_champion_sign.png` are cut by `tools/art/ui/hud_busts.py` from his portrait of 2026-12-21.

`art/fx/finish/{celtic_champion,bits_celtic_champion,decisive_celtic_champion}.png`, `art/fx/ko_glass/celtic_champion.png` and `art/frames/celtic_champion/stuck.png`, his finishing blow, his picture against the glass and the hole: **AI art**, drawn in Google Flow and Adobe Firefly with Google's Nano Banana, 25 December 2026, from his own approved drawing; keyed, cut and sized by script, his cloak marked by the rule in `tools/art/atlas/cloth.py`. The stuck drawings are cut by `tools/art/fx/buried/stuck.py`.

`art/ui/select/`, the fighter select's camp by the fire, 25 December 2026. **AI art**, drawn on Google's own pages and in Adobe Firefly; the log names Firefly for some pictures only and records neither the Google page nor the model of any, so none is given here:
- `camp.png` (2026-12-29): the camp round its fire, seen a little from above, one empty painting: Google Flow with Google's Nano Banana, 0 credits; one log mirrored and the whole brought down to the game's dots by `tools/art/ui/select_ring.py`. The night and the fire's light on it are the game's code.
- `sit_*.png` (2026-12-29): the fighters seated in that camp, each drawn into the painting for his side of the fire, the same way, from the game's own approved fighters; cut out, sized and their cloth marked by `tools/art/ui/select_ring.py`.
- `face_gladiator.png` (2026-12-25): the new Gladiator's face, from the approved redesign, brought down like the others.
- `face_*.png`: the faces, from the game's own fighters; keyed, cut and sized by script.
- `grass_1.png` to `grass_6.png`, `hold_left.png`, `hold_right.png`, `hold_ropes.png` (the two war banners the faces hang on): drawn for this screen; keyed, cut and coloured by script.
- `bowl.png` (the menus' fire bowl), `coin.png` (the players' coins), `mist_1.png` to `mist_3.png`, `hand.png`, `army.png` (the host behind the menus): drawn for the first look of this screen, now used by the menus too; keyed and sized by script, the mist laid over itself so it has no seam and coloured, the host turned into one flat shadow.

Not made by an image model: `ribbon.png` and `light.png` there (`tools/art/ui/select_pack.py`), and `art/ui/menu/{cloth,cloth_long,letters,stock}.png` (`tools/art/ui/menu_kit.py`), all drawn by our own scripts, which were written with an AI assistant; the fires, sparks, rain and light in the menus are drawn by the game's code.

`art/frames/knight/sheet_0.png` and `art/frames/medjay/sheet_0.png`, the idle's two drawings of a breath each (half in, full in; 2026-12-25): **AI art**, Gemini 3.1 (Nano Banana 2) in Adobe Firefly, 1K, 0 credits, each from his own standing drawing; keyed and sized by script, feet, shins, the Medjay's cloth and every pixel that did not move kept from that drawing. They replace drawings that slid his upper body.

`art/frames/<fighter>/between.png` of the Warchief, the Jarl, the Shaolin, the Knight, the Shinobi, the Medjay, the Jaguar and the Highlander, 17 drawings between two older ones (rolls, ledge climbs, the brake on the other foot, off again out of a turned run), 25 and 29 December 2026: **AI art**, drawn on Google's own pages with the two neighbouring drawings of the game as the pictures to follow; the model's name was not recorded. Keyed, sized to the game's dots, placed and marked for the other colours by script; on the Medjay's ledge drawing the hide behind his back is taken off.

`art/fx/finish/{pirate,bits_pirate}.png`, `art/fx/ko_glass/pirate.png`, `art/ui/select/sit_pirate_c{,_pick}.png` and `art/ui/portraits/hud/pirate_{head,sign}.png`, Blackbeard's finishing blow, his picture against the glass, his seat at the camp and his marks in the fight display: **AI art**, drawn in Google Flow with Google's Nano Banana, 29 and 30 December 2026, from his own approved drawing; keyed, cut and sized by script, his waistcoat marked by colour. A lump on his cheek in the glass picture is painted over with his other cheek.

## Five large maps (2026-12-29)

`art/stages/{harlech,hohenwerfen,malbork,grove,fleet}/`: `far.png`, `main.png`, `glow.png`, the thumbnails, the Fleet's hanging platforms (`hung.png`), the sea's own light strokes (`glitter*.png`) and `art/ui/close/<map>.png`. **AI art**: one whole painting a map with its deck in it, drawn with Google's Nano Banana 2.1; stages, trunk and ledges set on the layout by script (`tools/art/stages/mend_large.py`), cut and reduced to a palette by `tools/art/stages/build_maps6.py`. The owner on the first four: "Those maps look fire."; the fifth has the owner's yes too.

Their mist, rain, snow, leaves, motes and sparks, and the moving flames (`blaze*.png`) are **not** AI art: pixelfx frames (MIT) in each map's colour.

## The Summit at Dawn and Smugglers' Cave (2026-12-29)

`art/stages/{pyramid,quay}/`: `far.png`, `main.png`, `glow.png`, `thumb.png`, the cave's `glitter*.png`, `lamps.png` and `sling.png`, and `art/ui/close/{pyramid,quay}.png`. **AI art**: one whole painting a map with its deck in it, and the cave's cargo sling, drawn with Google's Nano Banana 2.1, cut and reduced to a palette by `tools/art/stages/build_maps6.py`. Mist, dust, motes, birds and the bowls' flames (`blaze1.png`) are **not** AI art: pixelfx frames (MIT) in the maps' colours.

## The Sea of Grass, the Citadel of Lamps and the Drowned Causeway, painted anew (2026-12-29)

`art/stages/{steppe,citadel,causeway}/`: `far.png`, `main.png`, `glow.png`, `thumb.png`, the citadel's `lamps.png`, the causeway's `glitter*.png`, and `art/ui/close/{steppe,citadel}.png`. **AI art**: one whole painting a map with its deck in it, drawn with Google's Nano Banana 2.1, cut and reduced to a palette by `tools/art/stages/build_maps6.py`. Mist, dust, motes, blown grass and rain are **not** AI art: pixelfx frames (MIT) in the maps' colours. The Causeway's older picture still stands behind the title, the menus and its win screen.

`art/stages/{citadel,hohenwerfen,malbork,grove}/bare.png` and `main_bare.png`, `art/ui/close/<map>_bare.png`: the same four maps for a match without platforms. **AI art**: Google's Nano Banana 2.1 was given each map's own painting and took the platforms out, 29 December 2026, 0 credits; only the spots where they stood are used, cut by `tools/art/stages/build_maps6.py` and `tools/art/ui/pack_close.py`.

## Five more maps painted anew: the Temple, the Castle, the Hot Gates, the Monastery and the Old Stones (2026-12-29)

`art/stages/{temple,castle,hotgates,cloudstep,oldstones}/`: `far.png`, `main.png`, `glow.png`, `thumb.png`, the Hot Gates' `glitter*.png`, and `art/ui/close/<map>.png`. **AI art**: one whole painting a map with its deck in it, drawn with Google's Nano Banana 2.1, cut and reduced to a palette by `tools/art/stages/build_maps6.py`. The Old Stones' sky and heather and the Castle's blossoms were made less purple by script (hue and saturation only). Mist, dust, sand, motes and petals are **not** AI art: pixelfx frames (MIT) in the maps' colours.

## The last four painted anew: Mont-Saint-Michel, the Fjord, the Swamp and the Colosseum (2026-12-29)

`art/stages/{montsaintmichel,fjord,swamp,colosseum}/`: `far.png`, `main.png`, `glow.png`, `thumb.png`, and `art/ui/close/<map>.png`. **AI art**: whole paintings by Google's Nano Banana 2.1, cut by `tools/art/stages/build_maps6.py` as the maps above. The Citadel's sky was turned from violet to blue by script, and the Causeway got a little cold mist behind the dark end of its deck. Mist, snow, dust, motes and blown grass are pixelfx frames (MIT). `art/ui/close/causeway.png` is now cut from the new Causeway; the old one, which the title and the menus show, is `dusk.png` with `dusk_shine.png`.

## Living maps: Harlech, Hohenwerfen, Malbork, the Grove, the Fleet, the Cave and the Summit (2026-12-29)

`malbork/leaves.png` and `grove/leaves.png` are the leaves of the other living maps in these maps' colours, `quay/drop.png`, `flakes.png`, `sparks.png` and `flies.png` are pixelfx frames (MIT). Malbork's large oak leaf `oak.png` is **AI art** (Google's Nano Banana 2.1). `moves.png` and Malbork's `lamps*.png` are made by script from the paintings. `sky.png` and `clouds.png` of Harlech, Hohenwerfen, Malbork, the Fleet and the Summit, the open sky and the clouds that pass over it, are **AI art** (Google's Nano Banana 2.1).

## Moving clouds on nine maps (2026-12-29)

`art/stages/{steppe,hotgates,colosseum,temple,castle,citadel,cloudstep,fjord,oldstones}/`: `sky.png` and `clouds.png`. **AI art**: Google's Nano Banana 2.1 painted each map's own sky once more without its clouds, and the clouds as pictures of their own; put together by script, in the colours of the map's own sky. The Castle's and the Citadel's clean skies were given the painting's light and dark again by script. `moves.png` is a mask, drawn by script.

## The Ronin, drawn anew (2026-12-30)

`art/frames/ronin/sheet_*.png`: **AI art**, 30 December 2026. Most rows were drawn one drawing at a time in Google Flow with Google's Nano Banana 2.1, each from his own main drawing (some also from another drawing of ours or a plain guide sketch); there is no record for each single picture. His main drawing and his look go back to `warrior_nodachi_samurai.png` (outside the repo), design picture: AI art, made for the project with Google's Nano Banana 2 (as told by the project's owner; no job record), December 2026; not to the older `art/reference/raw/warrior_ronin.png` (References, entry 1). The other moves (up tilt, second jab, grab, pummel and throws, forward, back and down air, the air down B and its landing, dash attack, win and the hurt drawings) are single pictures out of short clips made in Google Flow with Google's Veo 3.1 Lite (23 clips), first and last picture always our own; the blade in most of them is laid in by script from one of his drawings. Some pictures were finished by hand or script on the PC (parts joined, blade corrected). All keyed, sized and packed by script, his sash, cords and hakama marked by colour (`tools/art/atlas/cloth.py`). `sheet_*_light.png` and `blood.png` (where blood lies on him) are made by script from them. None of his older pictures is used.

`art/fx/move/rn_serpent.png` and `rn_snake.png`, his spirit serpent: its body and head are **AI art**, drawn in Google Flow with Google's Nano Banana 2.1, cut, scaled and stretched along its way by script; the grains and light round it are drawn by script, its mist, its bite and the splinters are pixelfx frames (MIT) laid in by script.

His other effect sheets are **not** AI art, each is drawn by our own scripts, no image model:
- `art/fx/move/rn.png`: the crescent of cut air, feathers, ash and scales (`tools/art/fx/ronin_bits.py`).
- `art/fx/move/rn_ash.png`: all his trails in grains of steel, ash and embers, laid along his drawn blade.

`art/fx/move/rn_beasts.png`, his raven, fox and crane: **AI drawings** (Google's Nano Banana 2.1), turned into pieces, grains and their motion by script.

`art/ui/select/sit_ronin_*.png` (his seats by the fire) and `art/ui/portraits/hud/ronin_sign.png` (his katana): **AI art**, drawn in Google Flow with Google's Nano Banana 2.1, reduced by `tools/art/ui/select_ring.py` and `tools/art/ui/hud_busts.py`, the sign's gold guard enlarged by script. `art/ui/portraits/hud/ronin_head.png` and `art/ui/raw/portraits/ronin.png` are cut by script from `warrior_nodachi_samurai.png` itself (AI art, see above).

## The Vanguard, drawn anew (2026-12-30)

`art/frames/han_vanguard/sheet_*.png`: **AI art**, 30 December 2026. Drawn in Google Flow with Google's Nano Banana 2.1 after his own main drawing, one drawing or short row at a time; there is no record for each single picture. Cut out, sized and packed by script.

His roll, fall, tumble and air dodge, 13 further pictures: **AI art**, 1 January 2027, Google Flow, Nano Banana 2.1, Thinking High. Cut out, sized and put on his sheets by script.

The same for The Impi's roll, fall, tumble and air dodge, 10 further pictures on `art/frames/impi/sheet_*.png`: **AI art**, 1 January 2027, Google Flow, Nano Banana 2.1, Thinking High, cut out and sized by script.

The same for The Legionary's roll, fall, tumble and air dodge, 13 further pictures on `art/frames/legionary/sheet_*.png`: **AI art**, 1 January 2027, Google Flow, Nano Banana 2.1, Thinking High, cut out and sized by script.

The same for The Immortal's roll, fall, tumble and air dodge, 10 further pictures on `art/frames/immortal/sheet_*.png`: **AI art**, 1 January 2027, Google Flow, Nano Banana 2.1, Thinking High, cut out and sized by script.

`art/ui/select/sit_han_vanguard_*.png` (his seats by the fire): **AI art**, the same way, reduced by `tools/art/ui/select_ring.py`. `art/ui/portraits/hud/han_vanguard_head.png` and `han_vanguard_sign.png` are cut from his portrait by `tools/art/ui/hud_busts.py`.

`art/fx/move/vg_beasts.png`, the tiger, dragon, bird and tortoise of spirit light: **AI drawings** (Google's Nano Banana 2.1), turned into light, grains and their motion by script. The other `art/fx/move/vg*.png`, his trails, are **not** AI art: drawn by our own scripts along his drawn blade.

## The Immortal, drawn anew (2026-12-30)

`art/frames/immortal/sheet_*.png`: **AI art**, 30 December 2026. Drawn with Google's Nano Banana 2 after his own main drawing, one drawing or short row at a time; his walk and his run are stills out of short clips made in Google Flow from the same drawing. There is no record for each single picture. Cut out, sized and packed by script.

`art/ui/select/sit_immortal_*.png` (his seats by the fire): **AI art**, Google's Nano Banana 2; toned to the camp's light by script, cut and reduced by `tools/art/ui/select_ring.py`. `art/ui/portraits/hud/immortal_head.png` and `immortal_sign.png` are cut from his portrait by `tools/art/ui/hud_busts.py`.

The Immortal's falcon throw and call, and his falcon (`art/fx/move/im_court.png`): AI art, Google Flow, Nano Banana 2.1, Thinking High, 1 January 2027. Cut out, sized and toned by script.

The Immortal's charge and his warhorse (`art/fx/move/im_charger.png`): AI art, Google Flow, Nano Banana 2.1, Thinking High, 1 January 2027. Cut out, sized and toned by script.

The Immortal's shield lion (`art/fx/move/im_court.png`): AI art, Google Flow, Nano Banana 2.1, Thinking High, 1 January 2027. Cut out, sized and toned by script.

The Immortal's blast of light under his shield (`im_aura_back` and `im_aura_front` in `art/fx/move/im_court.png`): drawn by script, grain by grain, 1 January 2027. No image model.

`art/fx/move/im*.png`, his effects: the beasts of spirit light are **AI drawings** (Google's Nano Banana 2.1), turned into light, grains and their motion by script. His trails are **not** AI art: drawn by our own scripts along his drawn blade.

## A new sphinx for the Temple, and moving grounds (2026-12-30)

`art/stages/temple/`: only the sphinx in `far.png`, `sky.png`, `thumb.png` and `art/ui/close/temple.png` is new. **AI art**: the whole painting was given to Google's Nano Banana 2.1 once more with the order to change the sphinx alone; only its part was taken over, in the map's own colours. `ground_*.png` of all maps that have them (sand, dust, leaves, petals, snow, mist on the ground) are **not** AI art: particles worked out by script (`tools/art/stages/grounds.py`). `malbork/leaves.png`, `linden.png`, a new `oak.png` and the leaves in `weather.png` and `weather_far.png`, in place of the older ones, are drawn by script too, and a quarter of the petals in `castle/petals.png` was taken out by script (`tools/art/stages/leaf_strips.py`), **not** AI art.

## The Fleet's burning ships (2026-12-30)

`art/stages/fleet/`: `fire_0.png`, `fire_far_0.png`, their palettes and `fire_light.png`, in place of `blaze1.png` and `blaze2.png`. The flames are **not** AI art: pixelfx frames (MIT), put behind the masts and rails and into the painting's colours by script (`tools/art/stages/fleet_fire.py`). The ships under them, kept in the same pictures, are part of the map's painting, which is **AI art** (Google's Nano Banana 2.1, above).

## The finishing blow's flesh, blood and shockwave (2026-12-30)

`art/fx/finish/guts.png`: **drawn by code**, no image model (`tools/art/fx/guts.py`). The cut sheets `art/fx/finish/<fighter>.png` are cut by script (`tools/art/fx/waist.py`, `arms.py`) from the fighters' own drawings named above. The flying blood and the wave of dust are made in the game by `art/shaders/liquid.gdshader`, `puddles.gdshader` and `shock_wave.gdshader`.

`art/fx/finish/han_vanguard.png`, the Vanguard's finishing blow: cut by script from his own drawings (AI art, see above), his broken arm and his ring sword, the torn ends by `tools/art/fx/arms.py`.

`art/fx/finish/legionary.png`, the Legionary's finishing blow: cut by script from his own drawings (AI art, see above), his broken arm and his gladius, the torn ends by `tools/art/fx/arms.py`.

`art/fx/finish/immortal.png`, the Immortal's finishing blow: cut by script from his own drawings (AI art, see above), his broken arm and his sabre, the torn ends by `tools/art/fx/arms.py`.

`art/fx/finish/ronin.png`, the Ronin's finishing blow: cut by script from his own drawings (AI art, see above), his broken arm and his katana, the torn ends by `tools/art/fx/arms.py`. `art/fx/ko_glass/ronin.png`, his picture against the glass: **AI art**, drawn like his other drawings, cut and sized by script.

## The Legionary (2026-12-31)

`art/frames/legionary/sheet_*.png`: **AI art**, 30 and 31 December 2026. Drawn with Google's Nano Banana 2.1 after his own main drawing, one drawing or short row at a time; there is no record for each single picture. Cut out, sized and packed by script; his breathing is moved by script from one of these drawings.

`art/fx/move/lg_beasts.png`, the wolf, boar, minotaur and eagle's wings of his standards: **AI drawings** (Google's Nano Banana 2.1), turned into light, grains and their motion by script. The horse is in his own sheets, from the same source.

`art/fx/move/lg.png`, `lg_dust.png`, `lg_dust2.png`, `lg_wheel.png`, `lg_fine.png` and `lg_fine2.png` (his sword trails, shield dust and grains): **drawn by code**, no image model and no picture as a source.

`art/ui/select/sit_legionary_*.png` (his seats by the fire): **AI art**, the same way, reduced by script. `art/ui/raw/portraits/legionary.png` is his main drawing's head; `art/ui/portraits/hud/legionary_head.png` and `legionary_sign.png` are cut from it by `tools/art/ui/hud_busts.py`.

## The Impi (2026-12-31)

`art/frames/impi/sheet_*.png`: **AI art**, 30 and 31 December 2026. Drawn with Google's Nano Banana 2.1 after his own main drawing, one drawing or short row at a time; there is no record for each single picture. His walk and run: two short clips from Google Flow, from the same drawing. Cut out, sized and packed by script; the running ghost warriors are his run in the drawn ghosts' colours, by script.

`art/fx/move/ip_beasts.png`, the leopard, the elephant's leg, the buffalo and the skull: **AI drawings** (Google's Nano Banana 2.1), turned into light, grains and their motion by script.

`art/fx/move/ip_dust.png` (his spear trails, shield dust and grains): **drawn by code**, no image model and no picture as a source.

`art/fx/finish/impi.png`, his finishing blow: cut by script from his own drawings, the torn ends by `tools/art/fx/arms.py`.

`art/ui/select/sit_impi_*.png` (his seats by the fire): **AI art**, 31 December 2026, drawn with Google's Nano Banana, by Flow; toned to the camp's light, cut and reduced by script.

`art/ui/cards/*.png` (the 40 player cards): **AI art**, 31 December 2026 (`signal_fires`, `rain_banners`, `fjord`, `ravens`) and 1 January 2027 (the others), drawn with Google's Nano Banana 2.1, Thinking High, in Google Flow. Then by script: cut to a strip, brought down to 320 x 56 and 64 colours by `tools/art/ui/card_strips.py`; `throne` and `b_immortal` were moved left and their right end continued, and in `falcons` the two birds were lifted out of the same picture and set larger.

`art/ui/portraits/hud/<fighter>_line.png` (the small heads of a Blood Oath line) and `art/ui/select/hold_title_3.png`, `hold_title_5.png`: cut by `tools/art/ui/line_heads.py` and `tools/art/ui/select_title.py` from pictures listed above; no new image model work.

`art/ui/tower/tower.png`, `heads.png` and `far.png` (Conquest's tower, the stone heads in its arches, the land behind it): **AI art**, 31 December 2026, drawn with Google's Nano Banana 2.1, 0 credits; joined, cut, cleaned and brought down to the game's dots by `tools/art/ui/tower_art.py`, which also bakes `edge.png` from the tower. `banner.png` is cut from the menu's ribbon, `torch.png` is **drawn by that script**; the clouds, fires, smoke, rain and arrows are drawn by code.

`art/ui/ranks/<1..8>_{64,24}.png` (the signs of the eight ranks by MMR): **AI art**, 31 December 2026, made with Google's "Nano Banana 2.1" in Google Flow; cut and reduced by script, two of them mended by hand.

`art/ui/squire_card.png` (the empty frame of a Squire's card): **AI art**, 2 January 2027, made with Google's Nano Banana 2.1, Thinking High, in Google Flow, 3:4, 1K, 0 credits, media id 16c92ca2, no reference picture, first try. Then by script: the green keyed out, brought down to 310 x 420 and 255 colours. Its other metals are made from it by a shader (`view/squire_card.gd`); the fighter in its window is the game's own. Prompt: "Empty upright collector's card in gritty pixel art, like a page of a medieval illuminated manuscript: worn dark leather and aged gold border, a narrow empty parchment strip at the top for a name, a large empty dark picture window in the upper half, an empty parchment field below with room for four lines, a small empty strip at the foot. Muted dark browns, deep dusky red and old gold in warm firelight. Flat straight front view filling most of the picture, all edges straight, plain flat bright green background (#00FF00), no text, no symbols, no crosses, no figures, no shadow."

`art/ui/squire/<fighter>.png` (what is behind him on that card, 227 x 160): cut by script from our own player card paintings listed above; no new image model work.
