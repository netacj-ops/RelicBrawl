# The Knight: art prompts, one per animation

Goes with [knight_moveset.md](knight_moveset.md) (frame data, hitboxes, balance). For the art step: the rig poses
(`tools/art/model3d/fighters/knight_anims.py`) are drawn over in ComfyUI (`D:\RelicBrawl-work\localart`). Each
prompt below names the key poses for the rig and the words for the drawing. Design only: nothing here has been
generated.

## His fighting style, in one paragraph

A disciplined armoured knight who fights with the real longsword art of the German masters (Liechtenauer, Meyer
1570). He does not flail: every attack starts from a named guard, travels one clean, enormous line, and ends with the
blade where the cut naturally stops, often in the floor. The Gladiator brawls behind a shield and stabs short; the
Ronin draws fast and flicks his tip; the Knight **commits**. Playing him should feel like swinging something that
weighs a lot: you read the opponent, choose the one cut that covers where they will be, and when it lands it ends the
exchange. Patience, then a hammer.

**What only he has** (all inside what the sim already supports, no new rule):

1. **The guards are his tells.** Every smash charges in a real guard, held still: Vom Tag (sword above the right
   shoulder) for forward smash, Alber (point down at the floor in front) for up smash, Nebenhut (point low behind
   the right leg) for down smash. An opponent learns to read the guard; a Knight player learns to bait with it. Data:
   the smash `charge` frame is drawn as that guard.
2. **The blade bites the floor.** His smashes and dash attack end with a late, weaker hit where the blade meets the
   stage. It catches rolls and getups that try to slip past him. Data: a late hitbox at y ≈ 0.
3. **The edge.** The outer half of the blade is the strong hit and it is big, so the right *distance* is rewarded
   rather than a pixel-perfect one (the Ronin's tip). Data: hitbox 0 edge, 1 haft.
4. **Iron weight.** Heaviest in the cast (118) and the longest hit freeze on his strong hits (hitlag 150): each clean
   hit stops the screen for a beat.

## Style rules for every prompt (prepend to each)

> Detailed 16-bit pixel art fighting-game sprite, side view, facing RIGHT, one character only. THE KNIGHT exactly as
> in the reference `art/reference/raw/warrior_knight.png`: flat-topped steel great helm with a narrow eye slit and a
> grid of breathing holes, mail coif at the throat, cream linen surcoat to mid-thigh with a brown leather belt, mail
> skirt showing below, steel plate pauldrons, vambraces, gauntlets, knee cops, greaves and sabatons; ONE straight
> double-edged longsword with a plain cross guard and a round pommel. No shield, no cape, no heraldry, no second
> weapon. Stocky and heavy, about 6 heads tall, broad shoulders, low centre of gravity. Palette and pixel scale of
> the roster sheet (`art/reference/sheet_warriors.png`): cool steel greys in 3 shade steps, warm cream cloth, dark
> 1-pixel outline, soft light from the top left. Plain flat grey background (#504844). No text, no effects, no motion
> lines, no shadow.

Rules for the poses themselves:

- **Heavy and grounded.** Knees bent, feet wide, the heel of the back foot pressing down; the plate's mass shows in
  sagging shoulders before a cut and a low stance after it. He never hops on the spot.
- **Hips lead.** Anticipation: hips and chest turn away first; strike: the hips snap round, then the chest, the arms,
  the blade last; follow-through: the blade overshoots, the body is dragged after it, and he holds that pose a beat.
- **Wide and readable.** The sword is always at full arm's length on a main attack, clear of the body, never edge-on
  or hidden behind him. Each strike frame reads in black silhouette alone.
- **Right grip, right edge.** Two hands on the grip for every cut (right hand under the guard, left hand at the
  pommel), the long edge leading, the blade in one straight line with the forearms at contact. Only the grab,
  pummel and half-sword moves change the grip, and each prompt says how.
- **His own silhouettes.** Nothing hides behind a shield (the Gladiator) and nothing is a one-handed draw from a
  scabbard (the Ronin). His shapes are long diagonals and huge circles around a heavy, square body.
- The strip lengths and hit frames are in the moveset doc; "Key poses" below are the rig's poses in order.

---

## Standing and moving

**idle: Alber, the fool's guard, breathing**
- Technique: Alber (the "fool"), point low and forward, an invitation to attack.
- Key poses: low guard (wide stance, hilt at the belt, blade angled down to a point a body's length ahead), breath in
  (shoulders and helm rise 2 px, the point dips), breath out.
- Prompt: "the Knight standing heavy in a wide low guard, both gauntlets on the grip at his belt, the longsword
  angled down and forward so its point nearly touches the floor ahead of him, knees bent, weight sunk into his
  heels, shoulders slightly forward, calm and patient". Slow loop (10 to 12 drawings, 1.5 s).

**walk: the armoured march**
- Key poses: contact (front heel down, back toe pushing), passing (body at its lowest, the back leg swings through
  under the surcoat), contact on the other side.
- Prompt: "the Knight marching slowly forward in full plate, the longsword resting flat on his right shoulder, right
  gauntlet on the grip, left fist swinging slightly, a deliberate heel-to-toe step, the body dropping onto each
  footfall, the surcoat swinging a beat late". 12 drawings for two steps.

**dash: the push-off**
- Prompt: "the Knight driving off his back foot to start running, body pitched forward, sword pulled back onto his
  shoulder, the front knee lifted high and heavy, dust kicked from the back sabaton".

**run: the lumber**
- Prompt: "the Knight running heavily, leaning forward, longsword carried on his right shoulder, short powerful
  strides with the body dropping on every one, the left arm pumping, the surcoat flapping behind". Never a sprint
  pose: no long flying stride, both feet near the floor.

**skid: plant and slide**
- Prompt: "the Knight braking from a run, the front sabaton planted and sliding, the back knee nearly on the floor,
  body leaning back against his momentum, the sword swung out behind him as a counterweight".

**turn: the shoulder change**
- Prompt: "the Knight turning round on the spot, the longsword lifted over his helm from the right shoulder to the
  left, both feet pivoting heavily". 6 game frames: the turn is slow on purpose.

**turn_run: the heavy about-face**
- Prompt: "the Knight wrenching his whole body round mid-run, the sword sweeping wide behind him, the sliding feet
  carving the floor, the surcoat wrapping round his legs".

**crouch: the kneeling Schrankhut**
- Prompt: "the Knight dropped onto one knee, the longsword held crossed low in front of him with the point resting
  on the floor (the barrier guard, Schrankhut), helm lowered behind the hilt". Not the Gladiator's shield crouch.

**teeter: counterweight**
- Prompt: "the Knight wobbling at the edge of a cliff on his heels, arms thrown wide, the longsword held out in one
  hand as a counterweight, helm tipping back".

**victory**
- Prompt: "the Knight standing tall, the longsword planted point-down in front of him, both gauntlets stacked on the
  pommel, helm level and still, the surcoat settling". One deliberate settle, then still.

## In the air

**jumpsquat**: "the Knight sinking deep into a crouch before a jump, knees bent hard, the sword pulled up to his
shoulder, the weight of the armour visible in the sag". 3 game frames.

**jump**: "the Knight rising in a heavy, low jump, knees tucked, the longsword held upright beside his helm, the
surcoat trailing below". He does not stretch out: he is lifting weight.

**double_jump: the heave**: "the Knight in mid-air hauling himself upward, legs kicking down hard, the longsword
swung up overhead with both hands to pull his body after it". A heave, not a flip: the Gladiator and Ronin flip.

**fall**: "the Knight dropping, arms out for balance, the sword trailing above his head in one hand, legs braced for
the landing below".

**land / landing_lag: the impact**: "the Knight hitting the ground hard, knees deeply bent, one gauntlet slapping the
floor, the sword point grounded beside him, a little dust at his sabatons". On a heavy landing, add one stagger frame.

**air_dodge**: "the Knight in mid-air curling behind his longsword, the blade held vertical in front of his helm and
body like a wall, knees pulled up".

**tumble**: "the Knight helpless in the air after a big hit, armour flailing, the sword still gripped in the right
hand and swinging wide, helm thrown back".

## Ledge

**ledge_catch / ledge_hang**: "the Knight hanging from a ledge by his left gauntlet, his whole armoured weight pulling
the arm straight, the longsword hanging point-down from the right hand, sabatons scraping the wall".

**ledge_climb**: "the Knight heaving himself over a ledge, one knee up onto the floor, the sword arm braced on the
ground, then standing up into his low guard".

**ledge_roll**: "the Knight rolling up from a ledge onto the stage over his pauldron, the sword held tight along his
body, coming up kneeling".

## Defence

**shield: Hengetort, the hanging guard**
- Prompt: "the Knight braced behind his longsword held vertically in front of his face, point up, hilt at chest
  height, the flat of the blade toward the enemy, feet wide and planted, helm tucked". This is the game's shield
  pose; the bubble is drawn by the game around it.

**shield_break / dizzy**: "the Knight stunned, leaning on his longsword planted point-down in the floor, helm
drooping, knees buckled, swaying". Dizzy loops the sway; the break is the stagger into it.

**roll_f / roll_b: the armoured shoulder roll**: "the Knight rolling heavily across the floor over his right
pauldron, the longsword pressed flat along his back, coming up on one knee". Slow and low: it should look costly.

**spot_dodge: the void**: "the Knight leaning sharply back and sideways out of a blow, the sword pulled in close
across his chest, the front foot lifted".

**hit**: "the Knight rocked by a blow, helm snapped back, the sword arm flung out wide, the back foot sliding, armour
plates jolted".

## Down and getting up

**knockdown**: "the Knight crashing onto his back in full armour, sword arm flung out, the blade clattering beside
him, legs coming down after".

**down_wait**: "the Knight lying flat on his back on the floor, the longsword beside him in his right hand, chest
rising slowly, helm turned to watch". Every pixel at or above the floor line.

**getup**: "the Knight rolling onto one knee, then using the planted sword to push himself up into his low guard".

**getup_roll_f / getup_roll_b**: "the Knight rolling heavily along the floor (forward / backward) over his shoulder
and coming up kneeling behind his sword".

**getup_attack: the floor sweep**: "the Knight sweeping the longsword low along the floor behind him, then in front,
while rising from his back to one knee". The blade stays flat on the floor line.

---

## Attacks

Each: the technique it comes from, the key poses (anticipation, strike, follow-through and recovery), the weight, the
blade path, and the prompt words for the strike frame (the most important drawing).

**jab1: a quick level slash** (the owner, 2026-12-18: "His jabs should be slashes". The three chain, so the feet
stay planted for the first two and each ends where the next starts. Poses: the art audit's A3 to A5.)
- Source: a short Mittelhau from the wrists and elbows; in games, the first hit of Ike's sword jab.
- Key poses: from the low guard the sword is drawn a little to his sword side (anticipation), then snaps across level
  at chest height (strike).
- Weight: the feet do not move; a fast snap, not a lunge.
- Blade path: a short level line at chest height.
- Prompt: "the Knight in an upright fighting stance, feet shoulder-width, knees slightly bent, a quick short
  horizontal slash, the blade level at chest height pointing forward, fists in front of his chest, elbows tucked in,
  shoulders barely turned".

**jab2: the backhand return slash**
- Source: the return cut with the short edge, wrists crossed.
- Key poses: from the end of jab1 the wrists turn over and the sword cuts back the other way and up, ending 30
  degrees above level; held for a beat.
- Blade path: back along jab1's line, rising. The blade stays above and in front of the helm; the eye slit is clear.
- Prompt: "the Knight in the same stance and on the same feet, the return slash, the sword pointing up and forward 30
  degrees above level, fists at his left shoulder with the wrists crossed, the right elbow leading, the blade in
  front of and above the helm, the eye slit not covered".

**jab3: the diagonal finisher**
- Source: an Oberhau from the off side, cut down to a low guard.
- Key poses: the sword lifted high on his off side, a half step forward, the diagonal cut down through the front, the
  tip ending at knee height, recover into the low guard. He does not turn.
- Weight: the front knee bends into the step, the back leg straightens, the torso leans into the cut.
- Blade path: one diagonal from high on the off side to knee height in front.
- Prompt: "the Knight taking a half step forward, front knee bent, back leg straight, a strong diagonal slash from
  the high left down to the low right, the blade pointing forward and down at 30 degrees, the tip at knee height,
  fists in front of his belt, torso leaning into the cut".

**ftilt: Zwerchhau, the cross strike**
- Source: Liechtenauer's master cut: hands high, the blade level, cutting across with the short edge as the hilt
  covers the head.
- Key poses: shoulder load (the sword over the right shoulder, point behind), step (the front foot steps forward),
  strike (both gauntlets above and in front of the helm, knuckles up, the blade perfectly level at head height
  pointing straight at the enemy, a long flat line), overshoot (the blade carries left past the target), recover.
- Weight: a lunge, the back leg straight and the front knee over the toe.
- Prompt: "the Knight stepping forward in a deep lunge, both gauntlets raised high in front of his helm, the
  longsword held perfectly level at head height and extended far ahead like a long flat bar, the hilt protecting his
  face". The silhouette is a tall T: hands high, blade flat. Not the Ronin's low level cut.

**utilt: Kronhau, the crown**
- Source: the Kron (crown), the cross guard thrown up to catch blows from above, turned into a cut.
- Key poses: from the low guard the blade rises in front (anticipation is a dip of the knees), the hilt thrown
  straight up above the helm with the blade vertical (strike: a tall vertical line), the point falls behind his back
  (follow-through), recover.
- Weight: he rises onto his toes for the strike then sinks back.
- Prompt: "the Knight thrusting his longsword straight up over his helm, both arms fully extended above him, the blade
  vertical and pointing at the sky, standing tall on his toes, the cross guard above his head like a crown".

**dtilt: Nebenhut cut, the low sweep**
- Source: the cut from the side guard (Nebenhut), point low behind the right leg.
- Key poses: drop to the right knee with the sword in Nebenhut (point behind, low), the blade sweeps flat along the
  floor forward at full reach, held on the floor, back up.
- Weight: kneeling, the front foot stretched far forward.
- Prompt: "the Knight dropped onto one knee, sweeping the longsword flat along the floor in front of him at full
  arm's length, the blade parallel to the ground at shin height, his body leaning into the cut".

**dash_attack: Scheitelhau, the leaping crown strike**
- Source: the Scheitelhau, the vertical cut onto the crown, with the longest reach of the master cuts.
- Key poses: run, a leap with both arms raised high and the sword straight up behind his helm, the airborne cut
  straight down at the far end of the leap, landing with the blade buried in the floor far ahead, wrenching it out.
- Weight: both feet off the floor at the strike; a heavy landing after.
- Prompt: "the Knight leaping through the air with both feet off the ground, bringing his longsword straight down
  over his head in a vertical overhead cut, arms fully extended, the blade a long vertical line ahead of him".
  The only attack where he is airborne on the ground: it reads as a pounce.

**fsmash: Zornhau, the wrath strike**
- Source: the first master cut: from Vom Tag, a full-power diagonal cut from over the right shoulder.
- Key poses: Vom Tag (the charge pose: the sword raised above and behind the right shoulder, the point toward the
  sky and back, the chest turned away, the back arched, the front foot light), the step, the cut at its widest (the
  blade at 45° far out at arm's length), the blade driven into the floor in front (the late ground hit), held, wrenched
  out.
- Weight: the back leg straight and driving, the front knee deep, the hips turned square to the front, the helm
  dropping behind the cut.
- Blade path: one diagonal from high behind the right shoulder to the floor in front.
- Prompt (charge): "the Knight in the Vom Tag guard, the longsword raised high above his right shoulder, point
  angled back toward the sky, body coiled and turned away, back foot planted, ready to strike".
- Prompt (strike): "the Knight lunging deep and bringing the longsword down in a huge diagonal cut from over his right
  shoulder, arms fully extended, the blade a long diagonal line reaching far in front of him, his whole body
  leaning into the blow".
- Prompt (end): "the Knight holding his longsword driven into the ground in front of him after a great cut, both
  hands on the grip, leaning on it".

**usmash: the rising wheel (Unterhau to Oberhau)**
- Source: an Unterhau rising from Alber that carries over the head into an Oberhau behind.
- Key poses: Alber squat (the charge pose: deep squat, the point on the floor in front), the blade rising in front,
  overhead with both arms locked straight up, coming down behind, the point in the floor behind him, recover.
- Weight: from the deepest squat in his kit to standing fully extended: a spring.
- Blade path: a full rainbow from the floor in front to the floor behind.
- Prompt (strike): "the Knight springing up from a deep squat, swinging his longsword in a huge arc from the floor in
  front of him, up over his helm, toward the floor behind him, arms fully extended overhead". Different from utilt:
  this is floor to floor, the utilt is a straight vertical thrust of the hilt.

**dsmash: Nebenhut sweep, front and back**
- Source: a low cut from the side guard, then the turn and the same cut behind.
- Key poses: Nebenhut crouch (the charge pose: low, the point trailing behind the right leg), the front sweep at the
  shins, the pivot on the front heel, the back sweep (stronger), recover.
- Weight: standing in a wide straddle (not kneeling: that is the dtilt), the hips turn twice.
- Prompt (strike 2): "the Knight in a wide low straddle, twisting at the hips to sweep his longsword low along the
  floor behind him at full arm's length, the blade flat at ankle height".

**nair: Rad, the wheel**
- Key poses: sword out level in front, a quarter turn up, behind, under, front again (a full vertical circle round
  his tucked body), recover.
- Prompt: "the Knight in mid-air, curled tight, swinging his longsword in a full circle around his body at arm's
  length, the blade above his helm in this frame, like a turning wheel".

**fair: Oberhau, the falling chop**
- Source: the Oberhau, any cut from above.
- Key poses: sword raised above his helm in front, the chop in front of him, the blade carried down past his feet,
  recover.
- Prompt: "the Knight in mid-air bringing his longsword down in a big overhead chop in front of him, arms extended
  forward and down, knees tucked under him, the blade a long line sweeping past his feet".

**bair: Schielhau, the squinting backhand**
- Source: the Schielhau, a short-edge cut thrown backward over the shoulder.
- Key poses: a look back over the left shoulder (anticipation), the backhand sweep behind him at chest height, the
  blade far out behind, recover.
- Prompt: "the Knight in mid-air looking back over his shoulder and sweeping the longsword backhand behind him at
  chest height, arms extended behind, the blade a long horizontal line behind his back".

**uair: Halbschwert, the half-sword thrust upward**
- Source: half-swording: the left gauntlet grips the blade mid-way for a precise armoured thrust.
- Key poses: sword drawn down along his body, left hand sliding onto the blade, the thrust straight up above his helm,
  recover.
- Prompt: "the Knight in mid-air gripping his longsword with one gauntlet on the hilt and the other on the middle of
  the blade, driving the point straight up above his helm, arms locked, legs hanging". Linear, not an arc: his only
  thrust upward. (Moveset doc: uair data changed to match.)

**dair: Sturzhau, the plunging pendulum**
- Key poses: sword raised in front, swung down under his feet (the meteor frame: point straight down below him), on
  behind, recover.
- Prompt (meteor frame): "the Knight in mid-air swinging his longsword in a half circle beneath him, the point aimed
  straight down below his sabatons, arms extended down, body arched".

## Grab and throws

**grab / grab_pivot: the gauntlet**: "the Knight reaching forward with his open left gauntlet, the longsword resting
on his right shoulder, a heavy step in, the body leaning". Pivot: the same reach thrown out behind him while turning.

**grab_dash**: "the Knight stumbling forward from a run, his left gauntlet grasping far ahead, the sword trailing
on his shoulder".

**grab_hold**: "the Knight gripping someone by the collar with his left gauntlet, the longsword raised behind his
right shoulder as a threat". (Drawn alone: the victim is a separate sprite.)

**grab_pummel: the pommel to the helm**: "the Knight driving the pommel of his longsword forward at head height,
blade back over his shoulder, left hand still gripping in front".

**throw_f: the shoulder charge**: "the Knight driving his steel pauldron forward in a shoulder charge, head down
behind it, legs pushing, the sword held back".

**throw_b: the hip throw (Ringen)**: "the Knight stepping across and twisting his hips to throw someone over his
hip behind him, both arms pulling across his body, the sword hand still holding the grip".

**throw_u: the heave**: "the Knight lifting someone overhead with both arms from a deep squat, rising and hurling
upward".

**throw_d: Mordschlag, the murder-stroke**: "the Knight holding his longsword reversed by the blade in both
gauntlets and hammering the pommel and cross guard down at the floor in front of him like a war hammer". The
signature reversed grip: the most "knightly" pose in his kit.

## When he is the one grabbed or stepped on

**held**: "the Knight seized and lifted slightly, armour clattering, sword arm dangling".
**held_hit**: "the Knight jolted while held, helm snapping back".
**thrown**: "the Knight thrown through the air, limbs and sword flung wide, helm tumbling".
**stooled**: "the Knight crushed down on one knee by a stomp on his helm, hands to the floor". Every pixel at or above
the floor line.
**tread_fall**: "the Knight in mid-air pushed downward by a stomp on his helm, arms flung up".
**footstool_jump**: "the Knight kicking off someone's head, one sabaton pressing down, rising".
