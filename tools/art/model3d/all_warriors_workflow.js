export const meta = {
  name: 'warrior-3d-models',
  description: 'Higgsfield 3D models for the other 14 warriors: textured, rigged bare body and their own gear, checked and logged',
  whenToUse: 'After the Gladiator sample has made his body model, so the recipe and prices are known',
  phases: [
    { title: 'Pilot', detail: 'one warrior end to end; measure prices; settle the recipe' },
    { title: 'Batch', detail: 'the other warriors in parallel, each under its own budget' },
    { title: 'Check', detail: 'one reviewer over every model still; one redo for broken ones' },
    { title: 'Wrap', detail: 'merge the asset logs, contact sheet, report' },
  ],
}

// Launch: Workflow({scriptPath: "C:/Users/netac/RelicBrawl/tools/art/model3d/all_warriors_workflow.js",
//                   args: {cap: 2000, recipe: "<what the Gladiator sample used and learned>"}})
const CAP = (args && args.cap) || 2000
const ALL = (args && args.warriors) || ['ronin', 'huscarl', 'knight', 'hoplite', 'shinobi', 'horse_archer', 'jaguar',
  'medjay', 'immortal', 'celtic_champion', 'iklwa', 'varangian', 'janissary', 'han_swordsman']
const RECIPE = (args && args.recipe) ||
  'Not given. Read art/models/gladiator/, art/reference/gladiator/3d/ and the "3D sample" section of docs/ai_assets.md for what the Gladiator sample used and learned, and follow it.'

const BASE = [
  'Project: C:/Users/netac/RelicBrawl, a 2D platform fighter in Godot 4.7.2 (no git). Start every shell command with cd /c/Users/netac/RelicBrawl (the shell resets its folder). Blender 5.3: B="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"; run "$B" -b --factory-startup --python script.py -- args. Python 3 with Pillow and numpy is on PATH.',
  '',
  "Why: the owner decided the game's fighters are Higgsfield 3D models rendered to pixel frames (docs/PLAN.md section 2.4) and asked: \"make all the models for every character and use higgsfeild to the best you can\". The Gladiator is done by a separate sample run (art/models/gladiator/). This run makes the other warriors: for each, a textured, auto-rigged bare body in an A-pose plus his own gear as separate models (gear rides on bones, so loot can swap).",
  '',
  'Higgsfield: use the full Higgsfield connector (tools named mcp__higgsfield__..., loaded with ToolSearch: try "higgsfield generate", "generate 3d", "upload", "estimate", "jobs wait"). The "Higgsfield AI" connector only reads.',
  '',
  'Rules:',
  '- Write only in art/reference/<warrior>/3d/, art/models/<warrior>/, art/previews/model3d/warriors/ and tools/art/model3d/, and (Wrap step only) docs/ai_assets.md. Touch nothing else: core/, view/, tests/, docs/MVP.md, docs/PLAN.md, art/anims/, tools/art/trial3d/, art/previews/trial3d/, art/models/gladiator/ and probe_* belong to other jobs.',
  '- No git, no commits, nothing published or shared.',
  "- Anything sent outside this PC (Higgsfield prompts, uploads, web searches) never contains the project's name or the owner's name or email. Never prompt with, name or trace any existing game's characters (for example Gladihoppers or Smash); describe each warrior in plain words.",
  '- Log every job in art/models/<warrior>/assets.json as a list of {file, model, job_id, credits, prompt_short}, adding each entry as soon as the job is submitted (before waiting for it), so a retry after an interruption (usage limits do restart agents) finds it and does not buy it again; the Wrap step copies these into docs/ai_assets.md (parallel agents must not edit that file).',
].join('\n')

const WARRIOR = {
  type: 'object',
  properties: {
    ok: { type: 'boolean' },
    credits_used: { type: 'number' },
    prices: { type: 'string', description: 'what each kind of job cost, as quoted or measured' },
    recipe_notes: { type: 'string', description: 'settings that worked or failed, for the next warriors' },
    files: { type: 'array', items: { type: 'string' } },
    dropped: { type: 'array', items: { type: 'string' } },
    problems: { type: 'array', items: { type: 'string' } },
  },
  required: ['ok', 'credits_used', 'files'],
}

const CHECK = {
  type: 'object',
  properties: {
    redo: {
      type: 'array',
      items: {
        type: 'object',
        properties: { warrior: { type: 'string' }, piece: { type: 'string' }, problem: { type: 'string' }, fix: { type: 'string' } },
        required: ['warrior', 'piece', 'problem', 'fix'],
      },
    },
    notes: { type: 'string' },
  },
  required: ['redo', 'notes'],
}

const warriorPrompt = (id, budget, prices, recipe, pilot) => [
  BASE,
  '',
  `Make the 3D models for the warrior "${id}".`,
  `References: art/reference/raw/warrior_${id}.png (him with his own gear), art/reference/raw/bare_${id}.png (his bare body), his entry "warrior_${id}" in art/reference/catalog.json (refs) and his entry in art/frames/moves/warriors.json (weapon class). Look at the pictures yourself.`,
  `His reference pictures are already on Higgsfield: pass the job ids of his entries "warrior_${id}" and "bare_${id}" in art/reference/catalog.json (refs, field "job") as media values instead of uploading the files.`,
  `Before buying anything, look in art/models/${id}/ (assets.json) and art/reference/${id}/3d/ for what an earlier try of this warrior already made: reuse it and count its credits against your budget.`,
  `Recipe so far: ${recipe}`,
  pilot
    ? 'Check each price in the recipe with the estimate tool before you buy (another run may spend a few credits at the same time, so the balance cannot show yours) and report the price of each kind of job. Also write tools/art/model3d/still.py for everyone: Blender headless, imports one GLB, frames it with an orthographic camera, flat even light, renders front and side views side by side at 512 px high to a PNG given on the command line.'
    : `Prices measured by the pilot: ${prices}. tools/art/model3d/still.py renders a GLB still (read it for its arguments).`,
  `Budget: ${budget} credits for this warrior, counted by the price of each job you start (other warriors spend in parallel, so the account balance cannot show your own spending). Never start a job that would take you over it. If it cannot cover everything, keep this order and list what you dropped: body, main weapon, headgear, off-hand.`,
  '',
  'Make, using Higgsfield as well as it can be used (best settings, careful pictures, a look at every result):',
  '1. Pictures, made by an image model with his references (their job ids) as the image input: his bare body in an A-pose (arms about 40 degrees out, legs a little apart, open empty hands) from the front (his right side and back too only if the recipe\'s body model takes several views); NO headgear, NO weapon, NO off-hand, but the clothes and body armour he wears in the reference; plain light grey background, soft even light, no cast shadow, a clean illustration (not pixel art). Then each of his own gear pieces alone, centred, three-quarter view, same background: headgear (if he wears one), main weapon, off-hand (shield, second weapon or quiver, if he has one). Read every picture and retake it (at most twice) if it does not match him or has wrong limbs, fingers or pose.',
  '2. Models: the body with Meshy on Higgsfield, textured and auto-rigged, pose_mode a-pose, with the recipe\'s model, views and settings. Each gear piece as its own textured model, no rig, with the recipe\'s gear model (another model only to retake a clearly broken piece).',
  `3. Check each model: render it with tools/art/model3d/still.py to art/previews/model3d/warriors/${id}_<piece>.png and look at it. Retake a model at most once, and only if it is clearly broken (missing or merged limbs, wrong figure, smeared texture, or it does not look like him).`,
  `Save the models as art/models/${id}/body.glb, headgear.glb, weapon.glb, offhand.glb (only those he has), the pictures under art/reference/${id}/3d/, and the log in art/models/${id}/assets.json.`,
  'Return what you made, the credits you used, the prices, what you dropped, problems left, and notes on the recipe for the next warriors.',
].join('\n')

phase('Pilot')
const pilotBudget = Math.floor(CAP / ALL.length)
const pilot = await agent(warriorPrompt(ALL[0], pilotBudget, '', RECIPE, true), { label: `pilot-${ALL[0]}`, phase: 'Pilot', schema: WARRIOR })
if (!pilot || !pilot.ok) {
  log(`Pilot ${ALL[0]} failed: ${pilot ? (pilot.problems || []).join('; ') : 'the agent died'}. Stopping before the batch.`)
  return { stopped: true, pilot }
}
const recipe = `${RECIPE}\nPilot (${ALL[0]}) notes: ${pilot.recipe_notes || 'none'}`
const rest = ALL.slice(1)
const each = Math.floor((CAP - pilot.credits_used) / rest.length)
log(`Pilot used ${pilot.credits_used} credits. ${rest.length} warriors left at ${each} credits each. Prices: ${pilot.prices}`)

phase('Batch')
const results = await parallel(rest.map((id) => () =>
  agent(warriorPrompt(id, each, pilot.prices, recipe, false), { label: `models-${id}`, phase: 'Batch', schema: WARRIOR })))
const done = [pilot, ...results]
const spent = done.filter(Boolean).reduce((s, r) => s + (r.credits_used || 0), 0)
const failed = ALL.filter((id, i) => !done[i] || !done[i].ok)
log(`Batch spent about ${spent} credits. Failed: ${failed.join(', ') || 'none'}`)

phase('Check')
const check = await agent([
  BASE,
  '',
  'Review every model still in art/previews/model3d/warriors/ against each warrior\'s references (art/reference/raw/warrior_<id>.png and bare_<id>.png). Look at each picture yourself. Flag a model for a redo only if it is clearly broken: missing or merged limbs, a wrong figure, a smeared or wrong texture, gear that is not his, a body that is not in an A-pose or has no rig (check the GLB has a skeleton with a short Blender script).',
  `Results from the makers: ${JSON.stringify(done.map((r, i) => ({ warrior: ALL[i], ok: r ? r.ok : false, dropped: r ? r.dropped : [], problems: r ? r.problems : ['agent died'] })))}`,
  'Do not edit files. Return the redo list with one concrete fix each.',
].join('\n'), { label: 'check-all', phase: 'Check', schema: CHECK })

let redoSpent = 0
if (check && check.redo.length) {
  const left = CAP - spent
  const byWarrior = {}
  check.redo.forEach((r) => { (byWarrior[r.warrior] = byWarrior[r.warrior] || []).push(r) })
  const ids = Object.keys(byWarrior)
  const per = Math.floor(left / ids.length)
  log(`${check.redo.length} redos across ${ids.length} warriors, ${per} credits each (cap left ${left})`)
  if (per > 0) {
    const redos = await parallel(ids.map((id) => () => agent([
      BASE,
      '',
      `Redo these models for the warrior "${id}" (one try each): ${JSON.stringify(byWarrior[id])}`,
      `Prices: ${pilot.prices}. Budget: ${per} credits, counted by job price; never go over it. Recipe: ${recipe}`,
      `Overwrite the files in art/models/${id}/, re-render the stills with tools/art/model3d/still.py, look at them, and add the jobs to art/models/${id}/assets.json. Return what you made, the credits used and what is still wrong.`,
    ].join('\n'), { label: `redo-${id}`, phase: 'Check', schema: WARRIOR })))
    redoSpent = redos.filter(Boolean).reduce((s, r) => s + (r.credits_used || 0), 0)
  } else {
    log('No credits left under the cap for redos; they are listed in the report.')
  }
}

phase('Wrap')
const report = await agent([
  BASE,
  '',
  'Wrap up the 3D model run:',
  '1. Copy every art/models/*/assets.json (not gladiator, which the sample logs itself) into docs/ai_assets.md under a new heading "3D models, all warriors (2026-12-07)": one line per job (warrior, piece, model, job id, credits, file). Re-read the file right before you edit it.',
  '2. Make art/previews/model3d/all_warriors.png: one row per warrior (the Gladiator too, if art/models/gladiator/body.glb exists: render his still first) with the body still and each gear still, labelled.',
  '3. Read the Higgsfield balance.',
  `4. Write art/previews/model3d/MODELS.md for the owner in plain, short sentences: what was made for each warrior, what was dropped or is still wrong, credits spent (makers about ${spent}, redos about ${redoSpent}, cap ${CAP}), the balance now, and the next step (skin each body to the trial skeleton and render his moves, as the Gladiator sample does).`,
  `Check list from the reviewer: ${JSON.stringify(check)}`,
  'Return the MODELS.md text.',
].join('\n'), { label: 'wrap', phase: 'Wrap' })

return { pilot, results, check, spent, redoSpent, report }
