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

## Menu transitions (2026-12-10)

The owner: "have higs make the transitions". Four pictures, gpt_image_2_6, 16:9, 0.75 credits each, 3 credits. Raw: `art/ui/raw/transition/`. `tools/art/ui/transition_art.py` makes the game files in `art/ui/transition/`: `cover.png`, the storm the veil is made of (480 x 270, toned to the UI's plum, 32 colours), and `maps.png`, the three greyscale maps of where the veil clears first (160 x 90, one 6 px block a pixel, equalized), used by `view/transition.gd`.

| Picture | Job id |
|---|---|
| cover: dusk storm clouds | `ee08ed57-38e6-4bec-9db4-63e98725d4d7` |
| sweep: a storm front, left to right | `8ffb8554-07cf-46bc-abb0-879bad090714` |
| bloom: an ink drop opening from the middle | `b29fffd5-18b3-4920-863c-eb9ff7a478fb` |
| rain: a rain curtain, top to bottom | `4dd61b49-a811-41f3-afa3-1b233e9149ba` |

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
