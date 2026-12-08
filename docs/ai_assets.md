# AI asset log

Every asset made with an AI tool, as PLAN §1 requires: the tool, the date, and what was changed after. Steam asks for disclosure of AI content that players see or hear, and in the US only the human-made part of an AI-assisted asset is protected by copyright, so every shipped asset still needs a real human pass.

All images below: **Higgsfield, model Nano Banana 2.1** (one image on Seedream 5.5), 1k, made 2026-12-07. Claude wrote the prompts; the owner chose the route. Prompts never named or described another game's characters. The job ids are the record: each job keeps its full prompt on Higgsfield, and `art/reference/catalog.json` lists every one.

## In the build

| Asset | Source job | What was changed | Human pass |
|---|---|---|---|
| Gladiator body, gladius, scutum (`art/parts/gladiator/`, `gladius/`, `scutum/`) | Style key, concept B `ff6c142b-a8ab-4fe7-9ac7-4fe225c5eafe` | Native 100 x 100 pixels recovered (`tools/art/depixelate.py`); colours reduced to 22 plus outline; cut into 13 parts with pivots and layers, hidden areas filled from each part's own colours (`tools/art/cut_doll.py`). No pixels drawn by hand. | Not yet: needed before shipping |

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
