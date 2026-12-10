# Higgsfield recipe for a warrior's 3D models

Proven on the Gladiator sample (2026-12-07/08): every step below was accepted on the first take. Jobs and credits
are in `docs/ai_assets.md` ("3D sample"). Prices are the estimate tool's, 2026-12-07.

The Ronin went another way after this recipe: his 3D poses are only a guide, and an image model draws each
frame in his sprite's style (`redraw.py`, `strips.py`, `hitfit.py`). That route, with its costs and traps, is
`docs/pipeline/NEW_FIGHTER.md`; use it for the next fighter.

## 1. Body picture (2 credits, about 1 minute)

`generate_image_batch` (or `generate_image`): model `gpt_image_2_6`, `quality` high, `resolution` 2k,
`aspect_ratio` 3:4, `use_unlim` false, `medias` = his reference job ids with role `image_references`
(`warrior_<id>` for what he wears, `bare_<id>` for his body; job ids in `art/reference/catalog.json`).

Only the **front** view is needed: Meshy 7 takes one picture and invents a believable side and back.

The prompt that worked (change the man and outfit lines to fit him; say which side each one-sided piece is on):

> Use the attached pixel-art warrior only as a reference for who he is and what he wears. Make a NEW picture of
> the same man as a clean full-body character model render, as a reference for building a 3D model: smooth
> stylized-realistic 3D game character look with clear hand-painted colours, NOT pixel art.
>
> Same man: warm tan skin, broad muscular build, the same outfit and colours as the reference. Front view, facing
> the viewer, standing straight in a neutral A-pose: both arms straight and held about 40 degrees out from his
> sides, hands open and empty with relaxed, separated fingers; legs straight and a little apart, feet flat, toes
> pointing forward.
>
> No helmet: bare head with short cropped dark hair, clean-shaven, calm neutral face. No sword, no shield, nothing
> in his hands.
>
> Outfit: (each piece on its own line, e.g.) a quilted cream padded cloth arm guard covering his whole right arm
> (his right arm is on the LEFT side of the picture) ...; his left arm (on the RIGHT side of the picture) is bare;
> ... Plain light grey background, even soft light, no cast shadow, no text.

## 2. Body model (44 credits, about 2 minutes)

`generate_3d`: model `meshy_v7_image_to_3d`, `medias` = [{value: the picture's job id, role: `image_references`}],
`should_texture` true, `enable_rigging` true, `pose_mode` "a-pose", `topology` "triangle", `target_polycount`
20000, `symmetry_mode` "auto", `should_remesh` true, `enable_animation` false. Standard mode: `ultra_mode` (50)
only adds surface detail that does not show at 90 px. Meshy field names only: a field from another provider is
dropped without an error.

What comes back: one GLB (about 4.7 MB) with one mesh of 20 000 triangles, one 2048 x 2048 texture, a 24-bone
humanoid skeleton (Hips, Spine, Spine01, Spine02, neck, Head, head_end, headfront, Left/Right Shoulder, Arm,
ForeArm, Hand, UpLeg, Leg, Foot, ToeBase; no finger bones), a one-frame clip, and a stray unit **Icosphere**
mesh at the origin: delete it before framing a still. The texture matched the picture closely; arms and legs
bend cleanly with no tearing.

## 3. Gear pictures (1.25 credits each)

`gpt_image_2_6`, `quality` high, `resolution` 1k, `aspect_ratio` 1:1 (2:3 for a long weapon), `use_unlim` false,
his `warrior_<id>` reference job as `image_references`. Prompt pattern:

> Use the attached pixel-art warrior only as a reference for his <piece>. Make a NEW picture of that <piece>
> alone, as a clean stylized-realistic 3D game asset render with clear hand-painted colours, NOT pixel art:
> <plain description>. (Headgear: An empty helmet: no head, no person.) Shown alone, centred, in three-quarter
> view, slightly from above. Plain light grey background, even soft light, no cast shadow, no text.

For a further piece in the same style, the first gear picture's job id works well as a style reference.

A weapon picture can be refused by the safety filter (refunded in full). The Gladiator's axe passed on the retake
when worded as "a medieval hand axe, fantasy game prop": name weapons as game props.

## 4. Gear models (1 credit each, about a minute)

`generate_3d`: model `sam_3_3d`, `medias` = [{value: the gear picture's job id, role: `image`}], `prompt` = one
word naming the object (helmet, sword, shield, axe ...), `export_textured_glb` true. Clean, textured and true to
the picture (curved shield with rim and boss, crested helmet with grille, short sword): use it for every piece.
Retake once with `meshy_v7_image_to_3d` (textured, no rig, 38) only if a sam result is clearly broken. sam scales
each piece to about 1 unit on its longest side (Z); the render step resizes it.

Ronin pilot (2026-12-08), also first take on everything: the body picture and both gear pictures went out in one
`generate_image_batch` (each with only his references, no style chaining) and were done in about 2 minutes; then
the three `generate_3d` jobs at once (sam about 1 minute, Meshy about 3). A helmet with a face mask tied on came
out whole from the hint "helmet" (mask, cords and horns kept). A plate skirt over baggy trousers rigs fine: a
stride test bends the legs apart with the skirt staying on the hips. Name each one-sided outfit piece's side;
"the same on both sides" works for a symmetric outfit. The armour is part of the body model; only the helmet,
weapon and off-hand are separate.

Jaguar (2026-12-08): sam fails within seconds ("Something went wrong", refunded in a few seconds) when its text
hint does not find the object in the picture, and the same picture fails again on resubmit. Unusual pieces need
`detection_threshold` 0.1 (a sam field; lower finds more) and a noun that covers the whole piece: the woven
shield with a feather fringe ("shield") and the paddle club ("wooden club") came out at 0.1. The jaguar-head
helmet with a feather crest failed as "helmet" even at 0.1; "headdress" at 0.1 gave the whole piece (head, hood
and feathers), while "jaguar head" left the feathers out. When a piece is unusual, send `detection_threshold` 0.1
on the first try, and two different nouns at once if unsure (1 credit each).

## Cost per warrior

About 2 + 44 + 3 x (1.25 + 1) = 53 credits with three gear pieces (the Ronin, with no off-hand: 50.5). Spend the
rest of a budget only on retakes of results that are off.

## Tools that worked

- `generate_image_batch` and `generate_3d` return job ids at once; `jobs_wait` (timeout_seconds 15, repeat) gives
  `result_url` when a job is done; download it with curl. `show_generations` lists earlier jobs with their URLs.
- Price a job with `generate_3d` + `get_cost: true` or `estimate_image_cost`. Several runs may spend at the same
  time, so the balance cannot show your own spending: count the prices of the jobs you start.
- If Higgsfield refuses a job for too many at once, wait a minute, check `show_generations` that it was not made,
  and submit it again.
- Check still: `"$B" -b --factory-startup --python tools/art/model3d/still.py -- model.glb out.png` renders the
  front and his right side, 512 x 512 each, side by side (orthographic, one scale, studio light, texture colours,
  grey background; drops Meshy's stray Icosphere). `inspect_glb.py ... --pose` prints the bones and triangles.
- Prices re-checked 2026-12-08 with the estimate tools: unchanged (2, 44, 1.25 at 1:1 and 2:3, 1).
  `gpt_image_2_6` `xhigh` 2k 3:4 is 3.5 (not needed: high was clean).
- Other prices: `meshy_v7_image_to_3d` textured without rig 38; `image_to_3d` (Meshy 5) textured 30, rigged 35;
  `hunyuan3d_v3_image_to_3d` LowPoly 18; `tripo_p2_image_to_3d` 34 (Higgsfield's own guide says Tripo jobs often
  fail: avoid).
