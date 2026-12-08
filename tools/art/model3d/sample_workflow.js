export const meta = {
  name: 'gladiator-3d-sample',
  description: 'Paid Higgsfield 3D sample of the Gladiator: pictures, rigged textured model and gear, four moves rendered to pixels, review',
  whenToUse: 'Once the owner has Higgsfield credits and the full Higgsfield connector (generate tools) is in the session',
  phases: [
    { title: 'Buy', detail: 'input pictures and 3D models on Higgsfield, under a hard credit cap' },
    { title: 'Render', detail: 'skin the model to the trial skeleton; walk, run, jab1, fsmash with gear A and B' },
    { title: 'Review', detail: 'look and motion reviewers, then one fixer' },
    { title: 'Verdict', detail: 'plain-language verdict and the cost for the full game' },
  ],
}

// Launch: Workflow({scriptPath: "C:/Users/netac/RelicBrawl/tools/art/model3d/sample_workflow.js", args: {cap: 100}})
const CAP = (args && args.cap) || 100
const START = (args && args.start_balance) || 3000

const BASE = [
  'Project: C:/Users/netac/RelicBrawl, a 2D platform fighter in Godot 4.7.2 (no git). Start every shell command with cd /c/Users/netac/RelicBrawl (the shell resets its folder). Blender 5.3: B="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"; run "$B" -b --factory-startup --python script.py -- args. Python 3 with Pillow and numpy is on PATH.',
  '',
  "Why: the owner chose to make the real game's fighters as Higgsfield 3D models rendered to pixel frames (docs/PLAN.md section 2.4; docs/research/anim_tools.md sections 2D and 5). A free trial with a plain-shape body already exists: read tools/art/trial3d/README.md first; its renders are in art/previews/trial3d/. This run makes the paid sample: the Gladiator as a textured, auto-rigged Higgsfield model with two gear sets, doing walk, run, jab1 and fsmash, so the owner can compare it with the free trial before anything is bought for the other 14 warriors.",
  '',
  'Rules:',
  '- Never edit tools/art/trial3d/ or art/previews/trial3d/ (another job may still be working there). Call or import its scripts; copy anything you must change into tools/art/model3d/.',
  '- New files go only in art/reference/gladiator/3d/ (input pictures), art/models/gladiator/ (GLB models), tools/art/model3d/ (scripts and .blend files) and art/previews/model3d/ (renders, GIFs, sheets), plus appending to docs/ai_assets.md. Touch nothing else: core/, view/, tests/, docs/MVP.md, docs/PLAN.md, art/anims/ and probe_* belong to other jobs.',
  '- No git, no commits, nothing published or shared.',
  '- Every AI-made file is logged in docs/ai_assets.md under a heading "3D sample (2026-12-07)": model, job id, credits, a short form of the prompt, output path.',
  "- Anything sent outside this PC (Higgsfield prompts, uploads, web searches) never contains the project's name or the owner's name or email. Never prompt with, name or trace any existing game's characters (for example Gladihoppers or Smash); describe our Gladiator in plain words.",
].join('\n')

const MAKE = {
  type: 'object',
  properties: {
    ok: { type: 'boolean' },
    blocker: { type: 'string' },
    credits_spent: { type: 'number' },
    balance_after: { type: 'number' },
    prices: { type: 'string', description: 'what each kind of job cost, as measured' },
    pictures: { type: 'array', items: { type: 'string' } },
    body_glb: { type: 'string' },
    gear_glbs: {
      type: 'array',
      items: { type: 'object', properties: { piece: { type: 'string' }, path: { type: 'string' } }, required: ['piece', 'path'] },
    },
    not_bought: { type: 'array', items: { type: 'string' } },
    notes: { type: 'string' },
  },
  required: ['ok', 'credits_spent', 'notes'],
}

const RENDER = {
  type: 'object',
  properties: {
    ok: { type: 'boolean' },
    outputs: { type: 'array', items: { type: 'string' } },
    compare: { type: 'array', items: { type: 'string' } },
    problems: { type: 'array', items: { type: 'string' } },
    notes: { type: 'string' },
  },
  required: ['ok', 'outputs', 'notes'],
}

const FINDINGS = {
  type: 'object',
  properties: {
    findings: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          what: { type: 'string' },
          where: { type: 'string' },
          severity: { type: 'string', enum: ['blocker', 'major', 'minor'] },
          fix: { type: 'string' },
        },
        required: ['what', 'severity', 'fix'],
      },
    },
    verdict: { type: 'string' },
  },
  required: ['findings', 'verdict'],
}

phase('Buy')
const made = await agent([
  BASE,
  '',
  `Your job: make the input pictures and the 3D models on Higgsfield, under a hard cap of ${CAP} credits for this whole run.`,
  '',
  'Tools: the session has two Higgsfield connectors. "Higgsfield AI" (models_list, models_get, balance, list_workspaces, show_generations, workspace_select) only reads. The full one (a custom connector at mcp.higgsfield.ai/mcp) has the generate, upload, cost-estimate and job tools. Load its tools with ToolSearch (try "higgsfield generate", "generate 3d", "upload", "estimate cost", "jobs wait"). If no tool that generates can be found, stop at once: ok=false, blocker="full Higgsfield connector not in this session". Read the balance first; if it is under ' + CAP + ', stop with ok=false and say so.',
  '',
  'Money rules (hard):',
  `- Keep a running total. Before every paid call find its price: the connector's estimate tool for that model and settings, or else the balance drop of an earlier identical job. Never start a call that would take the total over ${CAP}. If a 3D job's price cannot be found beforehand, run the body job first, read the balance before and after, and use that as the price of the later 3D jobs.`,
  '- Retake a picture at most twice. Retake a 3D model at most once, and only if it is clearly broken (missing or merged limbs, wrong figure).',
  '- Read the balance at the end and report it, with what each kind of job cost.',
  `- The account had ${START} credits just before this sample. The cap counts across every retry and resume of this run: never let the balance fall below ${START - CAP}. Before buying, look in art/models/gladiator/, art/reference/gladiator/3d/ and docs/ai_assets.md for anything an earlier try of this step already made, and reuse it instead of buying it again.`,
  '- If Higgsfield asks for a project or folder name, use a plain one such as "gladiator 3d sample".',
  '',
  'Measured before launch with the estimate tool (generate_3d with get_cost:true; check again before you buy): meshy_v7_image_to_3d textured + rigged 44 credits, textured without rig 38; image_to_3d (Meshy 5) textured + rigged 35, textured 30; multi_image_to_3d textured + rigged 35; sam_3_3d textured GLB 1 credit (one object per picture: the cheapest for gear); hunyuan3d_v3_image_to_3d LowPoly 18; tripo_p2 34 (Higgsfield\'s own /photo-to-3d-model guide says Tripo jobs often fail: avoid). Media roles: meshy_v7 and hunyuan take "image_references"; image_to_3d, multi_image_to_3d and sam_3_3d take "image". Field names differ per provider and a wrong one is dropped without an error; Meshy uses should_texture, enable_rigging, pose_mode, topology, target_polycount. The reference picture is already on Higgsfield: pass its job id 4f4ac6fa-47da-47e6-9f66-01846d4685dd as the media value (no upload needed).',
  '',
  'What to make, in this priority order. Stop when the next item would pass the cap and list what you did not make in not_bought (the render step uses the free trial\'s scripted piece for anything not made):',
  '1. Body pictures, made by an image model with his reference as the image input (art/reference/gladiator/concept_a.png, already on Higgsfield as job 4f4ac6fa-47da-47e6-9f66-01846d4685dd; upload the file only if that id is refused). A clean full-body character picture, not pixel art: the same man, same skin tone and muscular build, the quilted cloth arm guard on his right (sword) arm, the leather chest strap, the brown studded belt, the cloth loincloth, the bronze greave on his left shin, strapped sandals; with NO helmet (show his head and face with short dark hair), NO sword and NO shield, empty open hands. A-pose (arms about 40 degrees out from the body, legs a little apart), standing straight, plain light grey background, even soft light, no cast shadow. Make the front view; if the body model you pick takes several views, also his right side and his back in the same pose and style (one turnaround picture cut into separate images with Python/PIL is fine). Read every picture yourself and retake it if he does not match the reference, has wrong fingers or limbs, or is not in an A-pose.',
  '2. The body model: Meshy image-to-3D on Higgsfield with textures and auto-rigging. Read the parameters with models_get: meshy_multi_image_to_3d with the views, or meshy_v7_image_to_3d with the front view. should_texture=true, enable_rigging=true, pose_mode="a-pose", triangle topology, target_polycount about 20000 (the render is about 90 px tall), symmetry auto, no animation. Download the GLB to art/models/gladiator/body.glb.',
  '3. Gear set A, each piece as its own picture, then its own textured 3D model (no rigging): his bronze helmet with the wide brim, tall crest and grille face guard (as in the reference); his short straight sword; his tall curved rectangular shield (dark red, bronze rim, bronze boss). Each piece alone, centred, three-quarter view, plain light grey background.',
  '4. Gear set B the same way: an open conical iron helmet with a nose guard and cheek guards, a bearded axe, and a round wooden shield painted in two woods with an iron rim (the free trial\'s gear B, see tools/art/trial3d/build.py, so the two runs compare).',
  'Pick the cheapest 3D model that gives a textured GLB for gear (models_list type 3d). Save GLBs as art/models/gladiator/<piece>.glb with piece = body, helmet_A, sword_A, shield_A, helmet_B, axe_B, shield_B; pictures under art/reference/gladiator/3d/. Log every job in docs/ai_assets.md as you go.',
].join('\n'), { label: 'pictures-and-models', phase: 'Buy', schema: MAKE })

if (!made || !made.ok || !made.body_glb) {
  log(`Stopped before rendering: ${made ? (made.blocker || made.notes) : 'the buy step died'}`)
  return { stopped: true, made }
}
log(`Spent ${made.credits_spent} credits. Not bought: ${(made.not_bought || []).join(', ') || 'nothing'}`)

phase('Render')
const rendered = await agent([
  BASE,
  '',
  'Your job: put the paid Higgsfield model into the trial pipeline and render the same four moves with gear A and gear B.',
  `What the buy step made: ${JSON.stringify(made)}`,
  'Read tools/art/trial3d/README.md (bones, rest pose, units, camera, rotation signs, action files) and its build.py, apply.py, render.py and pixelize.py before you start.',
  '',
  'Approach (change it only for a reason you write down in tools/art/model3d/README.md):',
  '1. Write tools/art/model3d/build_hf.py, which makes tools/art/model3d/gladiator_hf.blend: the trial armature (same bone names, hierarchy and rest directions as tools/art/trial3d/build.py) with the Higgsfield body skinned to it.',
  '   - Import body.glb. Turn and scale it into the trial space: 1 unit = 1 px, origin = ground point between the soles, facing +X, up +Z, his right side toward -Y; sole to top of the head about 74 px (the trial head bone ends at 73.5).',
  "   - Its own skeleton rests in an A-pose; the trial rest pose has the arms hanging straight down at his sides and the legs straight (README, Bones). Pose the Higgsfield skeleton into that rest pose, apply the pose as the mesh's rest shape (apply the armature modifier), then move the trial armature's joints onto the posed joint positions (keep the trial's rest directions; bone lengths may change to fit his body).",
  '   - Map its vertex groups to the trial bones (hips, spine, chest, neck, head, upperarm/forearm/hand .R/.L, thigh/shin/foot/toe .R/.L; fingers into hand, twist or extra bones into their parent). His right is the sword arm and the back leg; check the sides. Bind with an Armature modifier to the trial armature. Keep his texture.',
  '   - Gear: place each gear GLB like the trial gear object it replaces (same bone, position, size and direction: helmets on head, sword and axe along the weapon bone pointing +X, shields along the offhand bone, facing as in the trial), tagged obj["gear"] = "A" or "B" so the render shows one set. For a piece not bought, build the trial\'s scripted piece by importing tools/art/trial3d/build.py.',
  '   - Shading: the trial look (flat light bands, no anti-aliasing) on his texture colours: base colour times a constant light band (Shader to RGB into a constant ColorRamp), so the pixel step can vote it onto his palette.',
  '2. Render with a copy of render.py in tools/art/model3d/ (change only what textured materials need; same camera, cell size and ground point) and pixelize by calling tools/art/trial3d/pixelize.py (do not edit it) into art/previews/model3d/: walk, run, jab1 and fsmash for gear A and gear B, plus rest. Use tools/art/trial3d/anims/*.json unchanged.',
  "3. Check and fix: planted feet stay put in walk and run (README numbers) and sit on the ground row; no tearing, collapse or candy-wrapper twist at shoulders, elbows, hips and knees; gear stays in the hands and on the head on every drawing; his look reads at game size.",
  '4. Comparison for the owner: for each move one GIF with the free trial (art/previews/trial3d/<anim>_A_x3.gif) and the paid model side by side, same scale and timing, labelled "free test" and "Higgsfield model": art/previews/model3d/compare_<anim>.gif; and art/previews/model3d/compare_rest.png with the reference, the free trial rest and the paid rest with gear A and B.',
  'Write tools/art/model3d/README.md (how to run it, what each file does). Return the outputs, the compare files and any problems left.',
].join('\n'), { label: 'skin-and-render', phase: 'Render', schema: RENDER })

if (!rendered || !rendered.ok) {
  log(`Render step did not finish: ${rendered ? rendered.notes : 'the agent died'}`)
  return { stopped: true, made, rendered }
}

phase('Review')
const LENSES = [
  {
    key: 'look',
    ask: 'Judge the look. Does he match the reference art/reference/gladiator/concept_a.png at game size (helmet, arm guard, belt, shield, skin, build)? Colours on his palette? Pixels that flicker between drawings? Outline clean? Gear seated (helmet on the head, weapon in the fist, shield on the arm)? Compare with the free trial in art/previews/trial3d/.',
  },
  {
    key: 'motion',
    ask: "Judge motion and pipeline. Timing equals the action files (len, at, active). Planted feet do not slide (README numbers) and stay on the ground row. Joints deform without tearing or collapse. Gear follows on every drawing, and both gear sets use the same animation with no per-gear changes. Run tools/art/model3d/build_hf.py and one render from scratch to prove the scripts work.",
  },
]
const reviews = await parallel(LENSES.map((l) => () => agent([
  BASE,
  '',
  `Review the paid 3D sample in art/previews/model3d/ and tools/art/model3d/. Look at every sheet and GIF (Read the PNGs; pull GIF frames out with Python where needed). ${l.ask}`,
  'Report each problem with where it is and one concrete fix. Do not edit files.',
].join('\n'), { label: `review-${l.key}`, phase: 'Review', schema: FINDINGS })))

const findings = reviews.filter(Boolean).flatMap((r) => r.findings)
const toFix = findings.filter((f) => f.severity !== 'minor')
log(`${findings.length} findings, ${toFix.length} to fix`)
if (toFix.length) {
  await agent([
    BASE,
    '',
    'Fix these findings in tools/art/model3d/ and re-render what they touch in art/previews/model3d/ (never edit tools/art/trial3d/). Re-run the checks each finding names. Spend no Higgsfield credits.',
    JSON.stringify(toFix),
    'Return what you fixed and what you could not.',
  ].join('\n'), { label: 'fixer', phase: 'Review' })
}

phase('Verdict')
const verdict = await agent([
  BASE,
  '',
  `Write art/previews/model3d/VERDICT.md for the owner in plain, short sentences: what was made; credits spent (${made.credits_spent}, balance after ${made.balance_after}); what the Higgsfield model looks like next to the free trial and the reference; what works and what does not; the cost per warrior measured in this run (${made.prices || 'see docs/ai_assets.md'}) and what the full game would cost in credits (15 warriors, about 100 gear pieces); the next step. Minor findings still open: ${JSON.stringify(findings.filter((f) => f.severity === 'minor'))}.`,
  'Update tools/art/model3d/README.md if the fixes changed how to run it. Return the verdict text.',
].join('\n'), { label: 'verdict', phase: 'Verdict' })

return { made, rendered, findings, verdict }
