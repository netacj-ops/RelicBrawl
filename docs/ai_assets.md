# AI asset log

Every asset made with an AI tool, as PLAN §1 requires: the tool, the date, and what was changed after. Steam asks for disclosure of AI content that players see or hear, and in the US only the human-made part of an AI-assisted asset is protected by copyright, so every shipped asset still needs a real human pass.

All images below: **Higgsfield, model Nano Banana 2.1** (one image on Seedream 5.5), 1k, made 2026-12-07. Claude wrote the prompts; the owner chose the route. Prompts never named or described another game's characters. The job ids are the record: each job keeps its full prompt on Higgsfield, and `art/reference/catalog.json` lists every one.

## In the build

| Asset | Source job | What was changed | Human pass |
|---|---|---|---|
| Gladiator body, gladius, scutum (`art/parts/gladiator/`, `gladius/`, `scutum/`) | Style key, concept B `ff6c142b-a8ab-4fe7-9ac7-4fe225c5eafe` | Native 100 x 100 pixels recovered (`tools/art/depixelate.py`); colours reduced to 22 plus outline; cut into 13 parts with pivots and layers, hidden areas filled from each part's own colours (`tools/art/cut_doll.py`). No pixels drawn by hand. | Not yet: needed before shipping. Now the fallback only (the paper doll) |
| Gladiator's MVP animations, 37 moves (`art/frames/gladiator/<move>.png`, `gladiator.json`, 2026-12-08) | The 3D sample, gear set A: body `99677e19-501c-40ff-86fc-b0cc2faf9e76`, helmet `77123f64-29d4-4d45-b570-794e09fdd91d`, sword `22e98303-198a-4ca5-8872-97ba3174caf7`, shield `c384950f-ec66-46c7-b5ef-84a5a45546b8` (see "3D sample" below) | Posed by code on the trial's armature (`tools/art/model3d/make_mvp.py`, `make_anims.py`; no AI in the posing), rendered in Blender, toon-shaded and pixelled into 192 x 160 cells on the free test's palette (`tools/art/model3d/mvp_frames.py`, `render_hf.py`, `pixelize_hf.py`). 0 credits. No pixels drawn by hand. They replace the drawn run and fsmash, kept in `art/frames/_drawn_backup/` | Not yet: needed before shipping |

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
| ko_burst | `867cbce0-be76-4776-9317-295922682355` |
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

Credits so far: UI 12.75, stages 20.25.
