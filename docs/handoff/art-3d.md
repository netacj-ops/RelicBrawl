# Hand-off: 3D art route (Gladiator sample and the warriors' models)

Written 2026-12-08, about 02:25, by the session that ran both Higgsfield runs. Answers the supervisor's P1
check-in. Updated about 02:35 after the owner's answer, relayed by the supervisor: "Gladiator moving first".

## Where things stand (02:35)

- **Shown to the owner:** the Gladiator moving. `art/previews/model3d/gladiator_AB.gif` has walk, run, jab 1 and
  forward smash, gear A over gear B, at 3x with nearest neighbour and real game timing.
  `gladiator_AB.png` shows every drawing, with the hit drawings underlined. Each move and set also has its own
  GIF: `<move>_<A|B>_x3.gif`. Every one is made from the existing body and gear models in `art/models/gladiator/`.
- **Stopped there:** no Higgsfield job has been started since 02:10. The other warriors resume only after the
  owner says yes to this motion, and then only with a credit cap the owner sets for that batch.
- **Motion, checked by hand** on the final frames (re-rendered 02:28):
  - Feet: in walk and run, a planted toe holds its spot on the moving ground to within 1 px (measured as
    screen x plus speed times frame: 1.442 px/frame for walk, 3.684 for run). Every planted sole sits on
    row 143.
  - The run lands heel first and rolls onto the toe; both feet are off the ground in the flight drawings.
  - Jab 1 hits on game frame 4 after two wind-up drawings.
  - Forward smash: the sword is cocked behind the head (the charge hold at frame 6), one 1-frame drawing in
    between, then a deep lunge on the hit frames 14 to 17, a follow-through and a recovery to guard. Weight and
    snap read at game size.
- **Weak spots** (motion first):
  - In walk and run the upper body barely moves. The gear A shield stays fixed in front, and the run is
    upright with little forward lean, so it reads as a jog behind a shield.
  - With the axe (gear B), jab 1 is a straight poke, because both gear sets share one animation.
  - Both of these come from the action files (`tools/art/trial3d/anims/*.json`, the free test's motion), not
    from the paid model, so fixing them costs no credits.
  - Look: he reads as the reference gladiator; gear A's brimmed helmet looks a little like a hat.
- **Still running:** sample run `wf_d246d56b-e5b`. It is making the free-test-versus-paid GIFs
  (`compare_*.gif`, `compare_rest.png`), then two reviewers, a fixer if needed (told to spend no credits), and
  `VERDICT.md`.

## The supervisor's three questions

**1. Was the Gladiator sample approved, and moving on to the other warriors?**

No to the sample: it has not been shown moving yet. PLAN §2.4 says the sample must be "approved by the owner
before the other 14". The warrior batch skipped that gate.

- 2026-12-07, about 22:10: the parent session relayed the owner's request, "make all the models for every
  character and use higgsfeild to the best you can", with a plan to start the batch once the Gladiator's body
  model existed, "no need to wait for the sample's render and review". I followed that plan. It went against
  §2.4 and against the owner's standing wish to see a moving sample before big batches; I should have held the
  batch until the GIFs existed.
- 2026-12-08, about 01:15, in this session, to the question "Launch the 14-warrior model run, up to 2,000
  credits?": the owner answered **"Yes, launch it"**. The Gladiator's first moving renders were made at
  01:42 to 01:46, after that.
- About 02:09, in this session: **"only do the ones for the MVP and finish all the stuff for the MVP"**. The MVP
  has one fighter, the Gladiator (MVP.md §1.1), so the run was stopped at about 02:10. No Higgsfield job has
  been started since.

**2. Credits per warrior since the sample, and the balance.** Balance now **2293** (3000 at the start; sample
59.5, warriors 647.5; the balance drop matches the job logs exactly once refunded failures count 0). The
supervisor's 533.5 was probably counted before the batch's last jobs landed.

| Warrior | Roster (PLAN §4) | Credits | Models in `art/models/<warrior>/` |
|---|---|---|---|
| Ronin | launch | 50.5 | body, headgear, weapon |
| Huscarl | launch | 50.5 | body, headgear, weapon |
| Knight | launch | 87.5 | body, headgear (Meshy, 38, after five failed SAM tries), weapon |
| Hoplite | launch | 52.75 | body, headgear, offhand, weapon |
| Shinobi | later | 52.75 | body, headgear, offhand, weapon |
| Horse Archer | later | 92 | body, headgear (Meshy, 38), offhand, weapon |
| Jaguar Warrior | later | 53.75 | body, headgear, offhand, weapon |
| Medjay | later | 51.75 | body, headgear, weapon (his shield failed four times) |
| Immortal | later | 52.75 | body, headgear, offhand, weapon |
| Celtic Champion | later | 50.5 | body, offhand, weapon |
| Iklwa Warrior | later | 52.75 | body, headgear, offhand, weapon |
| Varangian, Janissary, Han Swordsman | later | 0 | nothing (stopped before they started) |

**3. Launch roster.** Of the 11, four are launch warriors (Ronin, Huscarl, Knight, Hoplite); seven are later
unlocks (PLAN §4.2). Every job, launch or later, is now in `docs/ai_assets.md` ("3D models, other warriors").

## What changed

By this session:
- `tools/art/model3d/sample_workflow.js`, `all_warriors_workflow.js`: prices, reuse-before-buy and
  log-at-submit guards (agents were restarted by usage limits and must not buy twice), the recipe.
- `tools/art/model3d/RECIPE.md` (new; the pilot added its notes): the settings and prompts that worked.
- `docs/ai_assets.md`: the warriors' section (one table per warrior, failed jobs marked refunded).
- `art/models/knight/headgear.glb`, `art/models/iklwa/headgear.glb`: two paid jobs that finished after the stop.
- `tools/art/model3d/sheet_ab.py` (new): writes `art/previews/model3d/gladiator_AB.gif` and `gladiator_AB.png`
  from the rendered frames. Run it again after any re-render.

By the two workflow runs' agents: `art/models/*/`, `art/reference/*/3d/`, `art/previews/model3d/` (renders,
stills), `tools/art/model3d/` (`build_hf.py`, `render_hf.py`, `check_hf.py`, `still.py`, `inspect_glb.py`,
`run_hf.sh`, `gladiator_hf.blend`).

No code, test or scene file was touched. Tests: 46 of 46 pass (02:20); there was no earlier count from this
session because its first edits were made before the P0 rules arrived.

## Checked by hand

- The Gladiator's body picture and body model (four views; bending arms and legs tears nothing), and his gear A
  models (shield, helmet, sword): all match the reference.
- All four moves with both gear sets, on the final frames. The motion notes are under "Where things stand".
- Not checked by eye: the 11 warriors' models (the run was stopped before its review step); the two late
  downloads.

## Unfinished

- The Gladiator sample's run (`wf_d246d56b-e5b`) has not finished: it still has to make the side-by-side GIFs
  with the free test, run the two reviewers and the fixer, and write `VERDICT.md`. If the fixer re-renders,
  run `tools/art/model3d/sheet_ab.py` again and show the owner the new GIF.
- The warriors' review, contact sheet (`all_warriors.png`) and `MODELS.md` did not run. Nothing of theirs is
  skinned or rendered.

## Questions for the owner

1. **How to store the 3D files?** 46 GLB models, 106.3 MB in all (largest 6.2 MB), plus 78 MB of their input
   pictures in `art/reference/*/3d/`. Choices: Git LFS (versioned with the code, kept out of the normal
   history); a separate backup folder outside the repo; or not stored at all, since every job id is in
   `docs/ai_assets.md` and Higgsfield keeps the results for download while the account has them. Note: 31 of the
   46 GLBs are already in the GitHub backup as plain files (no LFS), committed by the coordinator session before
   the supervisor's rule. This session runs no git; the coordinator acts on your choice.
2. **The Gladiator's motion (`gladiator_AB.gif`): yes or no?**
   - If yes, which warriors are next, and what is the credit cap? The models made so far cost about 50 to 92
     credits per warrior.
   - Should the walk, run and the axe jab get the fixes listed under "Weak spots" first? They cost no credits.
   - If no, say what feels wrong and the motion gets fixed before anything is bought.
3. **"Finish all the stuff for the MVP":** in this lane that means finishing the Gladiator sample. The MVP's
   code (MVP.md tracks A to E: `core/`, `view/`, `tests/`, `content/`) belongs to the MVP build session; this
   session does not edit those files unless you assign them.
