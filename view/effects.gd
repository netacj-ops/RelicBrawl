class_name Effects
extends Node2D
## Hit sparks, parries, dust and KO bursts from the sim's events, and the screen shake (MVP §11 Track D).
## Only the drawn sheets of art/fx/ (pixelfx renders) show: a missing sheet draws nothing, and nothing lights the
## whole screen (the owner's rule). Tiers, shake and freeze sync are VFX_KO_SPEC_v2 §2; the numbers are ours.
## Draws in world px: main.gd scales this node by VIEW_SCALE. View only, so floats are fine, but no random
## numbers: peers and replays show the same.

const SCREEN := Rect2(0, 0, 480, 270)
const FX_DIR := "res://art/fx/"
const ART := 0.5  # world px per art px: the world is drawn at VIEW_SCALE 2, the art at 1 (MVP §8.6)
const LIGHT_KB := 30  # the spark tiers by knockback (ours): under this the tick, then light, solid, heavy
const MEDIUM_KB := 60
const STRONG_KB := 120
## Each tier's sheets, first found wins, each tried as <name>_<blade> first: the new names, then today's.
const SPARKS: Array = [["hit_1", "hit_weak"], ["hit_2", "hit_weak"], ["hit_3", "hit_medium"], ["hit_4", "hit_strong"],
	["hit_4k", "hit_4", "hit_strong"]]
const TAILS: PackedInt32Array = [8, 6, 8, 10, 12]  # frames a tier's spark lives after the freeze; the tick has no freeze
const CROWD_TAIL := 4  # with 3 or more alive
const MAX_SPARKS := 2  # live sparks on one victim: the newest replaces the oldest
const MAX_FX := 32  # live effects in all: the oldest goes
## The looks the owner judges on a moving sample (S2), each one switch.
const SHAKE_ON := true
const VIBRATE_ON := true
const VIBRATE_BY_GROUND := false  # decision 24's variant: sideways on the ground, up and down in the air
const SMOKE_ON := true
const SMOKE_DENSE := false  # decision 7's variant B: the attacker's blade sheet, twice as many puffs
const SPARK_HOLD := true  # decision 4: in the freeze the spark rests on its hold cell; false: it keeps moving
const DARK_EDGE := 0.4  # an effect with `edge`: Tempest.INK at this alpha, 1 art px round the drawn cell
## Screen shake by spark tier, [kick px on the impact frame, main px, main frames], world px; the main shake starts as the
## freeze ends. No row is over SHAKE_MAX.
const SHAKES: Array = [[0, 0, 0], [0, 0, 0], [1, 0, 0], [2, 2, 10], [2, 4, 18]]
const SHAKE_KO: Array = [0, 3, 14]  # half the finish's: the owner's rule is subtle (Fable look review #5, option B)
const SHAKE_FINISH: Array = [3, 5, 14]
const SHAKE_MAX := 5.0
const PUFF_EVERY := 16.0  # world px of travel between launch puffs, and how many one launch gets
const PUFF_MAX := 6
const OCT: Array[Vector2] = [Vector2(1, 0), Vector2(1, -1), Vector2(0, -1), Vector2(-1, -1), Vector2(-1, 0),
	Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1)]  # the launch snapped to 8 ways, whole px on each axis
const BACK_FOOT := 3.0  # world px behind the ground point, where a dash or a skid kicks up dust (ours)
const GLINT_UP := 24.0  # world px above the feet: the fast-fall glint shows at his chest (ours)
const BREAK_TINT := Color(0.83, 0.69, 0.50)  # the shield's shards: the arena's bronze #be863a, lightened 35% (the owner's SH pick)
const RIPPLE_HOLD := 5  # frames: in his freeze a shield hit's ripple rests on its third drawing, as the sparks rest on theirs
const WITHDRAW_AGE := 8  # frames: a rollback's wrong guess is taken back sooner than this (FINAL_PLAN row 14)
## hit_light is a fist recording, kept for the pummel. A sword connects with a swish and the blade's metal.
const HEAVY_SLASH: PackedStringArray = ["jab3", "dash_attack", "fsmash", "usmash", "dsmash", "fair", "bair", "dair",
	"getup_attack"]
## The frame a blade (the dash attack's: his front foot) comes down on the floor and how far ahead of him, world px: a landing's dust there.
const BLADE_DOWN := {"knight/dash_attack": [15, 15], "knight/fsmash": [28, 38], "knight/dsmash": [15, 31]}
## The fighters with dust under every fast step, a gleam on a charged smash and smoke behind a heavy launch.
const LIVELY: PackedStringArray = ["chief", "gladiator", "ronin", "knight", "huscarl", "monk", "shinobi", "medjay", "jaguar", "celtic_champion", "pirate", "han_vanguard", "legionary", "immortal"]
## The fighters whose swings sound once a blow, the frame before it (_blows()); the others' swish comes with the trail.
const SWING_A_BLOW: PackedStringArray = ["chief", "huscarl", "monk"]
## What a fighter's weapon sounds like on a body (steel: the others), and the moves that hit with a bare foot, hand or sleeve.
const MATTER := {"gladiator": "mat_bronze", "monk": "mat_wood", "jaguar": "mat_wood"}
const BARE: PackedStringArray = ["monk/dash_attack", "monk/usmash", "monk/bair", "monk/nspecial", "monk/sspecial", "monk/dspecial", "monk/slide_kick", "monk/dive"]
const PAWS: PackedStringArray = ["pirate/monkey", "pirate/monkey_air", "pirate/monkey_on", "pirate/monkey_ball", "pirate/monkey_down", "pirate/ftilt", "pirate/bair", "pirate/dash_attack", "pirate/sspecial", "pirate/bottle", "pirate/utilt"]  # the monkey's hands and feet, his own boot, the pistol's blast, the bottle, the ghost ship: no blade's spark
## The fighters' own sounds (Sfx.OWN), each used once its files are there, else today's shared ones as before. A swing's
## loudest point lies SWING_LEAD frames into its take (the cutting program sees to it), so it starts that long before the blow.
const SWING_LEAD := {"swing_light": 3, "toss": 6, "swing_heavy": 8, "swing_big": 8, "thrust": 6, "shield_swing": 6, "thrust_big": 8, "sweep": 8, "rim_swing": 6, "hook_sweep": 6, "shears": 6, "reed_cut": 6, "clay_cut": 8, "crescent": 8, "thrust_long": 8, "hide_swing": 8, "stick_sweep": 6, "club_swing": 8, "kick_swing": 6, "plunge": 7}
## A move's full blows, by the frame each strikes, and the chain that rattles with it ("": the sickle alone). Only these swing: the ball
## may strike all along its way out, and that is one swing. A move not here swings on its own first frames (_blows()).
const FULL_BLOWS := {"shinobi/jab3": {5: "chain"}, "shinobi/ftilt": {8: "chain"}, "shinobi/dash_attack": {8: "", 14: "chain"}, "shinobi/nair": {5: ""},
	"shinobi/fair": {9: "chain"}, "shinobi/bair": {8: "chain"}, "shinobi/uair": {7: "chain"}, "shinobi/dair": {13: "chain"}, "shinobi/getup_attack": {18: "", 23: "chain"},
	"shinobi/fsmash": {16: "chain_long"}, "shinobi/usmash": {11: "chain_long"}, "shinobi/dsmash": {8: "chain_long", 16: "chain"},
	"medjay/nair": {6: "sand_whirl"}, "medjay/fair": {10: "sand_slice"}, "medjay/bair": {11: "sand_blast"}, "medjay/uair": {10: "sand_spout"}, "medjay/dair": {14: "sand_drill"},  # the sand goes with the blade
	"pirate/dsmash": {19: ""}, "ronin/dtilt": {16: ""}, "ronin/dsmash": {13: ""}}  # before him the pistol
## The moves whose swing rings (swing_big), from which charge: the smashes, and a special only when it is full.
const RINGS := {"fsmash": 0, "usmash": 0, "dsmash": 0, "knight/nspecial": 90, "huscarl/nspecial": TRUCE_FULL, "celtic_champion/nspecial": 90}
## A move with two different blows has a slot for each: {from which frame of it: slot}; the end of a run (Moves.Move.led) by its herd. "/spirit": where
## only the animal struck.
const OWN_HITS := {
	"impi/jab1": "stab", "impi/jab2": "hide_slap", "impi/jab3": "stab", "impi/ftilt": "stab", "impi/utilt": "stick_chin", "impi/dtilt": "stick_shin", "impi/dash_attack": {0: "hide_bash", 11: "stab"}, "impi/fsmash": {0: "stab_deep", 28: "kick_big"}, "impi/fsmash/spirit": "buffalo_ram", "impi/usmash": "club_hit", "impi/usmash/spirit": "leopard_rake", "impi/dsmash": "kick_big", "impi/dsmash/spirit": "elephant_foot", "impi/nair": {0: "slice", 13: "club_hit"}, "impi/fair": "stab_deep", "impi/bair": "club_hit", "impi/uair": {0: "kick", 13: "stab"}, "impi/dair": "spike", "impi/getup_attack": "stick_shin", "impi/ledge_attack": "stab", "impi/isijula": "spear_hit", "impi/isijula_on": "spear_nail", "impi/stampede_ram": {0: "hide_bash", 1: "herd_ram", 4: "herd_ram_full"}, "impi/stampede_leap": "stab_deep", "impi/herd": "buffalo_ram", "impi/sspecial_air": "hide_bash", "impi/uspecial": "toss_horns", "impi/toss_dive": "dive_hit", "impi/horn_run": "ghost_stab", "impi/horn_spear": "spear_hit",
	"legionary/jab1": "stab", "legionary/jab2": "boss_punch", "legionary/jab3": "stab", "legionary/ftilt": "pilum_hit", "legionary/utilt": "slice", "legionary/dtilt": "stab", "legionary/dash_attack": "shield_bash", "legionary/fsmash": {0: "rim_hook", 31: "stab_deep"},
	"legionary/usmash": "stab_deep", "legionary/dsmash": {0: "edge_slam", 24: "stab_deep"}, "legionary/nair": "shield_bash", "legionary/fair": "pilum_hit", "legionary/bair": "boss_punch", "legionary/uair": "stab", "legionary/dair": "spike", "legionary/pilum": "pilum_hit",
	"legionary/pilum_on": "pilum_fling", "legionary/uspecial": {0: "slice", 58: "stab_deep"}, "legionary/uspecial_air": {0: "slice", 30: "stab_deep"}, "legionary/testudo_burst": "stab_deep", "legionary/dspecial_air": "shield_bash", "legionary/getup_attack": "slice", "legionary/ledge_attack": "stab", "legionary/wolf": "wolf_bite",
	"legionary/boar": "boar_gore", "legionary/horse": "horse_trample", "legionary/minotaur": "bull_seize", "legionary/wolf_drag": "slice", "legionary/bull_charge": "bull_slam",
	"ronin/jab1": "slice", "ronin/jab2": "slice", "ronin/dtilt": "slice", "ronin/beam": "slice", "ronin/beam_full": "slice", "ronin/usmash": "stab", "ronin/dspecial_air": "stab", "ronin/dsmash": "hit_light",
	"immortal/jab1": "rim", "immortal/jab2": "slice", "immortal/jab3": "shove", "immortal/utilt": "pommel", "immortal/dtilt": "hook", "immortal/dash_attack": "shove", "immortal/fair": "slice", "immortal/nair": "shove", "immortal/bair": "rim", "immortal/uair": "caracal_clap", "immortal/dspecial": "kick", "immortal/moon_cut": "slice", "immortal/saluki": "hound_bite", "immortal/saker": "falcon_rake", "immortal/lion": "lion_bite",
	"han_vanguard/jab1": "hit_light", "han_vanguard/jab2": "slice", "han_vanguard/jab3": "kick", "han_vanguard/ftilt": "tiger_bite", "han_vanguard/usmash": "stab", "han_vanguard/dspecial": "kick", "han_vanguard/kick_off": "kick", "han_vanguard/sspecial": "slice", "han_vanguard/cut_2": "slice", "han_vanguard/cut_2_up": "slice", "han_vanguard/cut_2_down": "slice", "han_vanguard/cut_3": "slice", "han_vanguard/cut_3_up": "slice", "han_vanguard/cut_3_down": "slice", "han_vanguard/cut_4": "hit_heavy", "han_vanguard/cut_4_up": "hit_heavy", "han_vanguard/cut_4_down": "hit_heavy",
	"shinobi/jab3": "ball", "shinobi/nair": "ball", "huscarl/jab1": "haft", "huscarl/jab2": "haft", "gladiator/jab2": "shield",
	"medjay/nair": "sand_hit", "medjay/fair": "sand_hit", "medjay/bair": "sand_hit", "medjay/uair": "sand_hit", "medjay/dair": "sand_hit", "medjay/fist": "sand_hit", "medjay/dspecial_air": "sand_hit", "medjay/rain": "fire_burst",
	"jaguar/jab1": "kick_hit", "jaguar/jab2": "kick_hit", "jaguar/jab3": "kick_hit", "jaguar/dtilt": "kick_hit", "jaguar/dair": "kick_hit", "jaguar/ledge_attack": "kick_hit", "jaguar/ftilt": "snake_bite",
	"jaguar/dash_attack": "shield_bash", "jaguar/dash_drive": "shield_bash", "jaguar/bair": "shield_bash", "jaguar/uair": "shield_bash", "jaguar/fsmash": "boom_hit", "jaguar/dsmash": "boom_hit", "jaguar/slam_land": "boom_hit",
	"jaguar/nair": "paw_hit", "jaguar/sspecial": "snake_bite", "jaguar/sspecial_air": "snake_bite", "jaguar/chain_catch": "kick_hit", "jaguar/leap_catch": "kick_hit", "jaguar/leap_catch_air": "kick_hit",
	"celtic_champion/utilt": "wolf_bite", "celtic_champion/nspecial": "bear_hit", "celtic_champion/sspecial": "bear_hit", "celtic_champion/sspecial_air": "bear_hit",
	"pirate/jab1": "slice", "pirate/jab3": "stab", "pirate/dtilt": "slice", "pirate/uair": "slice", "pirate/usmash": "stab", "pirate/ftilt": "hit_light", "pirate/bair": "hit_light", "pirate/dash_attack": "hit_light", "pirate/utilt": "hit_light",
	"pirate/monkey": "monkey_scratch", "pirate/monkey_air": "monkey_scratch", "pirate/monkey_on": "hit_light", "pirate/monkey_ball": "monkey_scratch", "pirate/monkey_down": "hit_light", "pirate/bottle": "hit_light", "pirate/sspecial": "hit_light"}  # not with the weapon's edge
const BLUNT: PackedStringArray = ["chief/utilt", "chief/dtilt", "chief/bair", "chief/dair"]  # the back of the axe: BLUNT_PITCH
const BLUNT_PITCH := 0.92
const HEAVY_DAMAGE := 110  # a heavy swing that deals this much (tenths of a %) lands with hit_heavy at any knockback
## A CUES or LOADS sound a fighter has his own for: [his slot, dB added, pitch factor, frames earlier].
const OWN_CUES := {"monk/sspecial": {"metal_ring": ["chime", 6.0, 0.5, 0], "thump": ["push", 0.0, 1.25, 4]},
	"monk/nspecial": {"metal_ring": ["hum", 12.0, 1.4, 0], "thump": ["push", 0.0, 1.0, 4]},
	"huscarl/slam": {"thump": ["slam", 0.0, 1.0, 0]}, "chief/bounce": {"thump": ["push", 0.0, 1.0, 0]}, "chief/nspecial": {"throw": ["throw_spin", -1.0, 1.0, 0]},
	"knight/nspecial": {"whiff_light": ["fire", 4.0, 1.7, 0]}, "knight/crash": {"thump": ["slam", -3.0, 1.1, 0]},
	"knight/cleave_land": {"thump": ["slam", 0.0, 1.0, 0]},
	"celtic_champion/nspecial": {"whiff_light": ["ghost_rise", 5.0, 1.7, 0], "thump": ["bear_growl", 3.0, 1.25, 0]},
	"pirate/nspecial": {"whiff_light": ["monkey_chatter", 6.0, 1.0, 0], "thump": ["monkey_screech", 3.0, 1.0, 0]},
	"huscarl/nspecial": {"metal_ring": ["draw", 7.0, 1.6, 0], "thump": ["slam", 0.0, 1.2, 0]},
	"chief/answer": {"thump": ["push", 0.0, 0.85, 4]}, "chief/dspecial": {"metal_tick": ["gear", 6.0, 0.9, 0]},
	"immortal/sspecial": {"metal_tick": ["stud", 3.0, 1.0, 0]}}
## Sounds only he has, on a move's own frames: [frame, slot, dB]; none without his files. Each starts so that its loudest point falls on
## what is seen: a turn of the ball, the step out of sight and back, the uppercut.
const OWN_ONLY := {
	# the Impi: spear, hide shield, club, his ghost warriors and the animals
	"impi/ftilt": [[1, "grass_rustle", 2.0], [2, "gear", 2.0]],
	"impi/utilt": [[1, "gear", 2.0]],
	"impi/dtilt": [[1, "gear", 2.0]],
	"impi/dash_attack": [[0, "lunge", 3.0], [24, "skid", -3.0]],
	"impi/fsmash": [[6, "buffalo_snort", 2.0], [24, "blade_out", 0.0], [27, "buffalo_ram", -4.0], [29, "buffalo_bellow", 0.0]],
	"impi/usmash": [[4, "leopard_snarl", 2.0], [7, "leopard_leap", 2.0], [12, "grass_rustle", 2.0]],
	"impi/dsmash": [[1, "leg_raise", 3.0], [3, "elephant_call", 0.0], [14, "elephant_foot", 0.0]],
	"impi/nair": [[1, "gear", 3.0]],
	"impi/fair": [[1, "gear", 3.0]],
	"impi/bair": [[1, "gear", 2.0]],
	"impi/dair": [[1, "hide_lid", 3.0]],
	"impi/nspecial": [[1, "gear", 2.0], [3, "spear_take", 3.0], [13, "run_up", 3.0], [14, "spear_throw", 3.0], [14, "spear_throw_full", 3.0], [16, "voice", 0.0], [23, "foot_stamp", -3.0]],
	"impi/sspecial": [[1, "gear", 2.0], [2, "hide_set", 3.0], [6, "lunge", 3.0], [16, "stampede", 0.0], [16, "buffalo_rise", 0.0], [16, "herd_1", 0.0], [26, "buffalo_rise", 0.0], [26, "herd_2", 0.0], [36, "buffalo_rise", 0.0], [36, "herd_3", 0.0]],
	"impi/stampede_ram": [[0, "hide_swing", 2.0], [1, "voice", 0.0]],
	"impi/stampede_leap": [[1, "herd_leap", 3.0], [14, "plunge", 3.0]],
	"impi/stampede_land": [[0, "foot_stamp", 2.0]],
	"impi/stampede_halt": [[0, "stop_stamp", 2.0], [2, "hide_set", 2.0], [2, "herd_on", 3.0], [4, "buffalo_bellow", 0.0]],
	"impi/sspecial_air": [[1, "herd_leap", 2.0]],
	"impi/uspecial": [[1, "gear", 2.0], [3, "toss_burst", 2.0], [7, "buffalo_bellow", -2.0]],
	"impi/toss_dive": [[1, "dive", 3.0], [4, "voice", 0.0]],
	"impi/dspecial": [[10, "hide_beat", 2.0]],
	"impi/horns_call": [[4, "horns_call", 2.0], [20, "ghost_run", 3.0]],
	"impi/ledge_attack": [[1, "gear", 5.0], [8, "swing_heavy", 2.0]],
	"impi/grab": [[5, "hook", 0.0], [9, "wrench", 2.0]],
	"impi/throw_f": [[2, "gear", 5.0], [5, "hide_swing", 3.0], [13, "hide_bash", -1.0]],
	"impi/throw_b": [[4, "heave", 4.0], [19, "throw", 5.0]],
	"impi/throw_u": [[4, "heave", 2.0], [18, "club_swing", 3.0], [26, "club_hit", -1.0]],
	"impi/throw_d": [[3, "foot_sweep", 4.0], [21, "foot_stamp", 2.0]],
	"impi/taunt": [[2, "leg_raise", 4.0], [40, "foot_stamp", 2.0], [62, "hide_beat", 2.0]],
	# the Legionary: sword, shield, javelins, his comrades and the four standards' beasts (their frames wait for their blows)
	"legionary/ftilt": [[2, "pilum_ready", 3.0]], "legionary/utilt": [[1, "gear", 2.0]], "legionary/dtilt": [[2, "caltrops_throw", 2.0], [9, "caltrops_land", 2.0]], "legionary/dash_attack": [[1, "wedge", 2.0], [7, "comrades", 2.0], [22, "skid", -3.0]],
	"legionary/fsmash": [[3, "shield_scrape", 3.0], [18, "leap", 2.0], [32, "stamp", -2.0], [33, "comrades", 0.0]], "legionary/usmash": [[3, "standard_raise", 2.0], [12, "eagle_wings", 2.0], [15, "eagle_cry", 0.0]], "legionary/dsmash": [[2, "boar_snort", 2.0], [11, "edge_slam", -5.0], [16, "wolf_snarl", 2.0]], "legionary/nair": [[1, "gear", 3.0]],
	"legionary/fair": [[3, "pilum_ready", 3.0]], "legionary/bair": [[1, "gear", 2.0]], "legionary/uair": [[1, "pilum_ready", 2.0]], "legionary/dair": [[2, "shield_scrape", 2.0], [7, "plunge", 3.0]],
	"legionary/nspecial": [[2, "gear", 2.0], [4, "pilum_draw", 3.0], [12, "pilum_ready", 3.0], [14, "pilum_throw", 3.0], [14, "pilum_throw_full", 3.0], [16, "voice", 0.0], [17, "throw", 2.0], [18, "gear", 4.0]], "legionary/pilum_on": [[1, "stab_deep", 2.0]], "legionary/sspecial": [[1, "gear", 2.0], [1, "standard_raise", 3.0]], "legionary/wolf": [[3, "wolf_run", 4.0], [6, "wolf_snarl", 3.0]],
	"legionary/boar": [[3, "boar_run", 4.0], [5, "boar_snort", 4.0]], "legionary/horse": [[0, "horse_come", 0.0], [3, "horse_call", 3.0], [12, "horse_mount", 4.0], [48, "horse_go", 0.0]], "legionary/minotaur": [[0, "bull_breath", 4.0], [16, "bull_step", 4.0], [21, "bull_roar", 3.0], [27, "bull_step", 4.0], [34, "bull_step", 4.0]], "legionary/bull_charge": [[1, "bull_seize", 3.0], [5, "bull_step", 4.0], [11, "bull_step", 4.0], [17, "bull_step", 4.0], [24, "bull_breath", 3.0]], "legionary/wolf_drag": [[1, "wolf_bite", 3.0], [11, "thrust", 3.0]], "legionary/uspecial": [[1, "wheel_gather", 3.0], [9, "sweep", 2.0], [50, "wheel_last", 3.0], [56, "voice", 0.0]],
	"legionary/uspecial_air": [[1, "eagle_wings", 3.0], [2, "sweep", 2.0], [22, "wheel_last", 2.0]], "legionary/dspecial": [[1, "gear", 2.0], [3, "shields_lock", 3.0]], "legionary/testudo_burst": [[1, "shields_burst", 2.0], [3, "three_swords", 3.0], [5, "voice", 0.0]], "legionary/testudo_broken": [[0, "shields_break", 3.0], [10, "comrades", -2.0]],
	"legionary/dspecial_air": [[1, "testudo_drop", 3.0], [2, "shields_lock", 0.0]], "legionary/testudo_land": [[0, "testudo_land", 3.0]], "legionary/ledge_attack": [[1, "gear", 5.0], [8, "swing_heavy", 2.0]], "legionary/throw_f": [[2, "gear", 5.0], [7, "lunge", 3.0], [13, "shield_bash", -1.0]],
	"legionary/throw_b": [[3, "heave", 4.0], [17, "throw", 5.0]], "legionary/throw_u": [[4, "heave", 4.0], [9, "voice", 0.0], [17, "shield_bash", -3.0]], "legionary/throw_d": [[2, "heave", 4.0], [14, "stamp", 2.0], [16, "thrust", 3.0], [22, "stab_deep", -2.0]], "legionary/taunt": [[4, "shield_set", 4.0], [18, "sword_beat", 2.0], [36, "sword_beat", 2.0], [72, "gear", 3.0]],
	"shinobi/nspecial": SPIN, "shinobi/nspecial_air": SPIN, "shinobi/uspecial": SHADOW, "shinobi/uspecial_air": SHADOW,
	"shinobi/snare": [[1, "pull", 0.0], [26, "swing_heavy", 1.0], [29, "vanish", 0.0], [42, "appear", 0.0]],
	"shinobi/dspecial": [[8, "toss", -2.0]], "shinobi/toss_air": [[5, "toss", -2.0]],
	"shinobi/reel": [[1, "pull", 0.0], [10, "swing_heavy", 2.0]], "shinobi/reel_air": [[1, "pull", 0.0], [6, "swing_heavy", 2.0]],
	# the throws, on their drawings: the wind-up's armour or cloth, then what strikes or shoves, loudest as he lets go
	"knight/throw_f": [[4, "gear", 10.0], [11, "swing_light", -4.0], [14, "voice", -2.0]], "knight/throw_b": [[5, "gear", 10.0], [10, "swing_heavy", 0.0], [20, "voice", -2.0]],
	"knight/throw_u": [[5, "gear", 10.0], [13, "gear", 8.0], [16, "voice", -2.0]], "knight/throw_d": [[6, "gear", 10.0], [21, "swing_light", 0.0], [24, "slam", -6.0]],
	"chief/throw_f": [[2, "gear", 9.0], [9, "swing_light", 0.0]], "chief/throw_b": [[3, "gear", 9.0], [9, "step", 8.0], [15, "swing_light", 0.0]],
	"chief/throw_u": [[4, "swing_light", -3.0], [12, "swing_light", 0.0]], "chief/throw_d": [[2, "gear", 9.0], [10, "swing_light", -2.0], [13, "step", 8.0], [17, "swing_light", 0.0]],
	"huscarl/throw_f": [[3, "gear", 10.0], [13, "swing_light", -3.0], [16, "haft", -3.0]], "huscarl/throw_b": [[3, "gear", 10.0], [11, "gear", 8.0], [17, "swing_light", 0.0]],
	"huscarl/throw_u": [[3, "haft", -5.0], [13, "gear", 10.0]], "huscarl/throw_d": [[3, "step", 8.0], [8, "gear", 10.0], [19, "swing_light", 0.0]],
	"monk/throw_f": [[5, "gear", 10.0], [10, "push", -4.0]], "monk/throw_b": [[8, "swing_light", 0.0], [15, "swing_light", 0.0]],
	"monk/throw_u": [[4, "gear", 10.0], [12, "swing_light", 0.0]], "monk/throw_d": [[3, "gear", 10.0], [15, "swing_light", 0.0]],
	"shinobi/throw_f": [[3, "gear", 10.0], [9, "pull", -2.0], [14, "chain", -2.0]], "shinobi/throw_b": [[3, "gear", 10.0], [15, "swing_light", 0.0]],
	"shinobi/throw_u": [[1, "chain", -3.0], [8, "pull", -2.0], [16, "chain", 0.0]], "shinobi/throw_d": [[3, "gear", 10.0], [9, "swing_heavy", 0.0], [19, "stick", -3.0]],
	"medjay/nspecial": [[2, "gear", 3.0], [18, "sun_stop", 0.0]], "medjay/sun_burst": [[0, "gear", 3.0], [3, "sun_release", 0.0]],
	"medjay/sspecial": FIST, "medjay/sspecial_air": FIST,
	"medjay/uspecial": [[0, "scarab_come", 0.0], [10, "scarab_grab", 0.0]], "medjay/let_go": [[0, "scarab_go", 0.0]],
	"medjay/dspecial": [[3, "gear", 3.0], [8, "glow", 0.0]], "medjay/dspecial_air": [[1, "sand_blast", 4.0], [1, "swing_heavy", 2.0]],
	"medjay/throw_f": [[9, "swing_heavy", 0.0]], "medjay/throw_b": [[4, "swing_heavy", 0.0]], "medjay/throw_u": [[6, "swing_heavy", 0.0]], "medjay/throw_d": [[7, "swing_heavy", 0.0], [15, "shield", -3.0]],
	"medjay/usmash": [[4, "shield", -14.0]],
	"medjay/taunt": [[3, "shield", -14.0], [20, "wipe", 0.0], [40, "wipe", 0.0], [57, "wipe", 0.0], [70, "gear", 3.0], [85, "glint", 0.0], [100, "gear", 3.0]],
	# the Jaguar: kicks, club, hide shield and his spirits; what leads up to a blow is loudest 6 frames in
	"jaguar/jab3": [[22, "gear", 3.0], [26, "step", 4.0]], "jaguar/ftilt": [[1, "rattle", 0.0], [5, "snake_whip", 3.0]],
	"jaguar/utilt": [[1, "gear", 3.0], [12, "eagle_cry", 0.0], [31, "eagle_dive", 3.0], [37, "club_slam", 0.0]], "jaguar/dtilt": [[1, "sweep", 3.0]],
	"jaguar/dash_attack": [[2, "step", 3.0], [8, "step", 3.0], [10, "growl", -4.0], [14, "step", 3.0], [14, "shield_rush", 3.0], [30, "skid", -6.0]],
	"jaguar/dash_drive": [[0, "voice", 0.0], [2, "shield_rush", 4.0], [16, "skid", -8.0]],
	"jaguar/fsmash": [[15, "boom_kick", 0.0], [35, "stomp", -5.0]], "jaguar/usmash": [[10, "clap_high", 0.0]],
	"jaguar/dsmash": [[10, "stomp", 0.0], [18, "clap_low", 0.0], [21, "boom_floor", 0.0]],
	"jaguar/nair": [[1, "paw", 3.0]], "jaguar/fair": [[4, "club_slice", 3.0]], "jaguar/bair": [[3, "shield_rush", 3.0]],
	"jaguar/uair": [[0, "spring", 0.0], [9, "clap_palm", 0.0]], "jaguar/dair": [[5, "fall_rush", 0.0], [11, "voice", 0.0]],
	"jaguar/ledge_attack": [[1, "gear", 5.0], [10, "gear", 3.0], [10, "sweep", 5.0]],
	"jaguar/throw_f": [[5, "shield_rush", 0.0], [11, "shield_bash", -4.0]], "jaguar/throw_b": [[2, "gear", 6.0], [6, "swing_heavy", 0.0], [14, "voice", 0.0]],
	"jaguar/throw_u": [[2, "swing_heavy", 0.0], [10, "shield_bash", -5.0]], "jaguar/throw_d": [[2, "gear", 6.0], [9, "voice", 0.0], [16, "stomp", 2.0]],
	"jaguar/nspecial": [[1, "gear", 4.0], [17, "growl", 0.0], [18, "bound", 3.0], [37, "pad_land", 0.0], [38, "bound", 3.0], [61, "pad_land", 1.0], [65, "bound", 4.0], [93, "pad_land", 2.0], [102, "skid", 0.0]],
	"jaguar/nspecial_air": [[1, "growl", -2.0], [2, "bound", 4.0]],
	"jaguar/leap_catch": [[4, "grab", 0.0], [15, "squeeze", 3.0], [16, "growl", 0.0], [28, "squeeze", 4.0], [40, "swing_heavy", 4.0], [46, "roar", 0.0]],
	"jaguar/leap_catch_air": [[4, "grab", 0.0], [10, "squeeze", 3.0], [12, "growl", 0.0], [24, "swing_heavy", 4.0], [30, "roar", 0.0]],
	"ronin/jab3": [[1, "gear", 3.0]],
	"ronin/nair": [[1, "gear", 3.0]],
	"ronin/dash_attack": [[2, "step", 3.0], [6, "lunge", 2.0], [32, "skid", -5.0]],
	"ronin/dtilt": [[2, "snake_rise", 0.0], [13, "snake_whip", 2.0], [14, "snake_hiss", 0.0]],
	"ronin/dsmash": [[8, "blade_floor", 0.0], [13, "throw", 4.0], [44, "gear", 3.0]],
	"ronin/nspecial": [[1, "gear", 3.0], [1, "sheathe", 0.0], [11, "draw_cut", 2.0], [16, "voice", 0.0], [17, "beam", 0.0]],
	"ronin/sspecial": [[1, "gear", 4.0], [11, "dash_rush", 2.0], [21, "swing_heavy", 2.0], [27, "voice", 0.0], [33, "skid", -4.0]],
	"ronin/nspecial_full": [[0, "draw_cut", 2.0], [6, "voice", 0.0], [7, "swing_heavy", 3.0], [10, "beam", 2.0]],
	"ronin/sspecial_full": [[0, "dash_rush", 3.0], [3, "swing_light", 1.0], [16, "skid", -4.0], [24, "gear", 3.0], [33, "sheathe", 3.0], [33, "swing_heavy", 3.0], [33, "voice", 0.0]],
	"ronin/uspecial": [[1, "gear", 3.0], [7, "dash_up", 0.0], [8, "swing_light", 2.0]],
	"ronin/uspecial_chain": [[0, "dash_up", 2.0], [0, "swing_light", 1.0], [5, "swing_light", 1.0], [11, "swing_light", 2.0], [13, "swing_heavy", 3.0], [20, "voice", 0.0]],
	"ronin/dspecial": [[0, "leap", 2.0], [1, "gear", 4.0], [7, "voice", 0.0]],
	"ronin/dspecial_air": [[2, "gear", 4.0], [6, "plunge", 2.0], [12, "voice", 0.0]],
	"ronin/dspecial_bounce": [[0, "head_bounce", 2.0], [0, "leap", -4.0]],
	"ronin/dspecial_land": [[0, "blade_floor", 2.0], [16, "gear", 5.0]],
	"ronin/ledge_attack": [[1, "gear", 5.0], [9, "swing_heavy", 2.0]],
	"ronin/throw_f": [[2, "gear", 6.0], [13, "throw", 4.0]],
	"ronin/throw_b": [[2, "gear", 6.0], [7, "swing_heavy", 0.0], [14, "voice", 0.0]],
	"ronin/throw_u": [[2, "gear", 6.0], [5, "lunge", 2.0], [11, "throw", 4.0]],
	"ronin/throw_d": [[2, "gear", 6.0], [9, "swing_heavy", 0.0], [17, "stab", -3.0]],
	"ronin/taunt": [[1, "draw", -10.0]],
	# the Vanguard: his ring dao, and the tiger, the dragon, the bird and the tortoise with the snake
	"han_vanguard/ftilt": [[0, "tiger_growl", 0.0], [8, "tiger_roar", 0.0]], "han_vanguard/utilt": [[1, "gear", 2.0], [3, "stroke_up", 0.0], [10, "toss", 2.0], [12, "jingle", 2.0]],
	"han_vanguard/dtilt": [[1, "gear", 2.0], [4, "blade_skim", 2.0]], "han_vanguard/dash_attack": [[4, "lunge", 2.0], [28, "skid", -4.0]], "han_vanguard/fsmash": [[21, "drum", 0.0]],
	"han_vanguard/usmash": [[7, "bird_wings", 2.0], [13, "ring_blow", 0.0], [17, "bird_wings", 0.0], [18, "bird_cry", 0.0]],
	"han_vanguard/dsmash": [[11, "tortoise", 0.0], [11, "snake_slide", 2.0], [19, "snake_hiss", 0.0]], "han_vanguard/nair": [[1, "gear", 2.0], [1, "ring_wheel", 2.0], [10, "ring_wheel", 3.0]],
	"han_vanguard/fair": [[2, "lunge", 0.0]], "han_vanguard/bair": [[8, "ring_blow", -3.0]], "han_vanguard/uair": [[0, "dragon_wind", 2.0], [5, "dragon_call", 0.0]], "han_vanguard/dair": [[18, "ring_blow", 2.0]],
	"han_vanguard/nspecial": [[1, "stance", 2.0]], "han_vanguard/run_through": [[0, "lunge", 2.0]], "han_vanguard/kick_off": [[2, "stab", 3.0], [34, "pull_out", 0.0], [35, "voice", 0.0]],
	"han_vanguard/sspecial": [[3, "gear", 2.0], [4, "stroke_level", 2.0]], "han_vanguard/cut_2": [[0, "gear", 2.0], [1, "stroke_level", 2.0]], "han_vanguard/cut_2_up": [[0, "gear", 2.0], [1, "stroke_up", 2.0]],
	"han_vanguard/cut_2_down": [[0, "gear", 2.0], [1, "stroke_down", 2.0]], "han_vanguard/cut_3": [[0, "gear", 2.0], [1, "stroke_level", 2.0]], "han_vanguard/cut_3_up": [[0, "gear", 2.0], [1, "stroke_up", 2.0]],
	"han_vanguard/cut_3_down": [[0, "gear", 2.0], [1, "stroke_down", 2.0]], "han_vanguard/cut_4": [[0, "qi", 3.0], [1, "gear", 4.0], [3, "stroke_last", 3.0], [9, "voice", 0.0]],
	"han_vanguard/cut_4_up": [[0, "qi", 3.0], [1, "gear", 4.0], [3, "stroke_last", 3.0], [9, "voice", 0.0]],
	"han_vanguard/cut_4_down": [[0, "qi", 3.0], [1, "gear", 4.0], [3, "stroke_last", 3.0], [9, "voice", 0.0]],
	"han_vanguard/uspecial": [[1, "gear", 3.0], [7, "sword_throw", 2.0], [13, "sword_spin", 0.0], [12, "leap", 2.0], [21, "sword_spin", 0.0], [29, "sword_spin", -2.0], [37, "sword_catch", 2.0], [39, "voice", 0.0], [38, "plunge", 3.0]],
	"han_vanguard/sword_down": [[0, "fall_land", 2.0], [12, "gear", 4.0]], "han_vanguard/dspecial": [[1, "gear", 3.0], [0, "leap", 2.0], [11, "leg_fall", 3.0], [17, "voice", 0.0]],
	"han_vanguard/leg_down": [[0, "leg_land", 2.0], [10, "gear", 3.0]], "han_vanguard/ledge_attack": [[1, "gear", 5.0], [8, "swing_heavy", 2.0]], "han_vanguard/throw_f": [[2, "gear", 5.0], [13, "kick", -2.0]],
	"han_vanguard/throw_b": [[2, "gear", 5.0], [16, "throw", 4.0]], "han_vanguard/throw_u": [[2, "gear", 5.0], [9, "lunge", 2.0]],
	"han_vanguard/throw_d": [[2, "gear", 5.0], [17, "swing_light", 2.0], [19, "leg_land", 2.0]], "han_vanguard/taunt": [[1, "gear", 2.0], [16, "jingle", 3.0]],
	# the Immortal: sabre, rim and dagger, and the horse, the hound, the falcon, the caracal and the lion
	"immortal/ftilt": [[3, "shield_open", 0.0]], "immortal/utilt": [[1, "gear", 2.0]], "immortal/dtilt": [[1, "gear", 2.0]], "immortal/dash_attack": [[2, "ram", 2.0], [17, "lid", -5.0], [30, "skid", -4.0]],
	"immortal/fsmash": [[14, "horse_call", 2.0], [22, "horse_down", -2.0], [24, "clay_land", -2.0]], "immortal/usmash": [[9, "cloak", 3.0], [14, "falcon_wings", 2.0], [17, "falcon_cry", 0.0]], "immortal/dsmash": [[6, "hound_growl", 2.0], [11, "hound_run", 2.0], [20, "hound_run", 0.0]], "immortal/nair": [[1, "gear", 3.0], [1, "cloak", 2.0]],
	"immortal/fair": [[3, "dagger_draw", 3.0]], "immortal/bair": [[2, "cloak", 0.0]], "immortal/uair": [[2, "caracal", 2.0], [7, "caracal_clap", -6.0]], "immortal/dair": [[3, "dagger_draw", 3.0], [4, "hang", 3.0], [40, "sheathe", 0.0]],
	"immortal/nspecial": [[1, "gear", 2.0], [16, "whip_tap", 2.0], [16, "whip_full", 3.0], [17, "gear", 2.0]], "immortal/sspecial": [[1, "gear", 2.0], [1, "stud", 3.0], [1, "cloak", 0.0]], "immortal/uspecial": [[1, "gear", 3.0], [4, "cloak_wrap", 4.0]], "immortal/dspecial": [[1, "gear", 2.0], [4, "shield_plant", 0.0], [6, "vault", 2.0], [8, "shield_spin", 0.0], [11, "toss", 3.0], [23, "land", 4.0]],
	"immortal/ledge_attack": [[1, "gear", 5.0], [14, "swing_heavy", 2.0]], "immortal/throw_f": [[2, "gear", 5.0], [7, "rim_swing", 4.0], [13, "rim", -1.0]], "immortal/throw_b": [[2, "cloak", 6.0], [13, "swing_light", 3.0], [19, "slice", 0.0]], "immortal/throw_u": [[2, "gear", 5.0], [9, "voice", 0.0], [15, "throw", 5.0]],
	"immortal/throw_d": [[2, "gear", 5.0], [8, "throw", 4.0], [16, "dagger_draw", 4.0], [22, "dagger_knock", 0.0], [34, "sheathe", 0.0]], "immortal/taunt": [[2, "cloak", 4.0], [12, "shield_set", 4.0], [26, "gear", 4.0]], "immortal/lion": [[0, "lion_step", 4.0], [4, "lion_breath", 4.0], [10, "swing_big", 3.0], [13, "lion_roar", 2.0], [14, "voice", 0.0]], "immortal/moon_cut": [[0, "moon_cut", 3.0], [2, "voice", 0.0]],
	"jaguar/sspecial": [[1, "rattle", 2.0], [12, "voice", 0.0], [16, "snake_punch", 3.0], [22, "snake_slam", 0.0], [24, "snake_hiss", 2.0]],
	"jaguar/sspecial_air": [[1, "rattle", 2.0], [9, "snake_punch", 3.0], [15, "snake_hiss", 2.0]],
	"jaguar/uspecial": [[1, "gear", 4.0], [3, "chain_throw", 3.0], [9, "monkeys", 0.0], [28, "monkeys_off", 0.0]],
	"jaguar/chain_climb": [[3, "chain_yank", 3.0], [18, "climb", 3.0], [26, "climb", 3.0], [33, "climb", 3.0], [40, "gear", 5.0]],
	"jaguar/chain_catch": [[0, "chain_yank", 3.0], [8, "chain_yank", 4.0], [19, "grab", 0.0], [20, "growl", 0.0], [26, "chain_boom", 0.0], [29, "chain_boom", 0.0], [32, "chain_boom", 1.0], [35, "chain_boom", 3.0],
		[40, "swing_heavy", 4.0], [52, "slam", -2.0], [55, "spring", 3.0]],
	"jaguar/dspecial": [[2, "growl_low", 2.0], [4, "spring", 4.0], [26, "fall_rush", 3.0]], "jaguar/dspecial_air": [[1, "growl", -2.0], [2, "fall_rush", 3.0]],
	"jaguar/slam_land": [[0, "slam", 0.0], [2, "slam_wave", 0.0]],
	"jaguar/taunt": [[4, "spirit", 0.0], [40, "saw_call", 0.0], [73, "pet", 3.0], [76, "purr", 2.0], [100, "pet", 3.0], [118, "purr", 3.0], [135, "pet", 2.0], [172, "spirit", -3.0]],
	# the Highlander: his claymore, and the ghosts of a bear, a wolf, three flames and an ancestor; what leads up to a blow is loudest 6 frames in
	"celtic_champion/jab3": [[1, "gear", 3.0], [3, "step", 3.0]], "celtic_champion/ftilt": [[1, "gear", 3.0]],
	"celtic_champion/utilt": [[1, "wolf_gather", 3.0], [8, "wolf_rush", 3.0], [18, "wolf_snap", 0.0]],
	"celtic_champion/dash_attack": [[2, "step", 3.0], [8, "step", 3.0], [11, "lunge", 2.0], [28, "skid", -5.0]], "celtic_champion/fsmash": [[24, "ancestor", 2.0], [34, "gear", 3.0]],
	"celtic_champion/usmash": [[18, "ancestor", 2.0]], "celtic_champion/dsmash": [[14, "ancestor", 0.0], [22, "ancestor", 2.0]], "celtic_champion/dair": [[2, "gear", 4.0]],
	"celtic_champion/ledge_attack": [[1, "gear", 5.0], [10, "gear", 3.0], [8, "swing_heavy", 4.0]], "celtic_champion/throw_f": [[2, "gear", 6.0], [8, "lunge", 3.0]],
	"celtic_champion/throw_b": [[2, "gear", 6.0], [13, "swing_over", 0.0]], "celtic_champion/throw_u": [[2, "gear", 6.0], [11, "lunge", 3.0]],
	"celtic_champion/throw_d": [[2, "gear", 6.0], [15, "swing_over", 0.0], [21, "pin_down", 0.0]], "celtic_champion/nspecial": [[2, "bear_growl", 2.0], [18, "bear_swipe", 4.0]],
	"celtic_champion/sspecial": [[1, "gear", 4.0], [3, "bear_growl", -2.0], [8, "lunge", 4.0], [19, "bear_run", 2.0], [28, "bear_run", 3.0], [37, "bear_run", 2.0], [44, "skid", 0.0]],
	"celtic_champion/sspecial_air": [[1, "gear", 4.0], [3, "bear_growl", -2.0], [8, "lunge", 4.0], [14, "bear_swipe", 0.0]],
	"celtic_champion/uspecial": [[1, "ghost_rise", 2.0], [8, "boom_1", 0.0], [21, "boom_2", 0.0], [34, "boom_3", 0.0], [42, "leap", 3.0]],
	"celtic_champion/ankles": [[0, "ankle_grab", 0.0], [4, "swing_over", 3.0], [17, "throw_down", 0.0], [18, "leap", 2.0]], "celtic_champion/dspecial": [[2, "gear", 5.0]],
	"celtic_champion/collar": [[1, "lunge", 2.0]],
	"celtic_champion/pin": [[2, "gear", 6.0], [8, "pin_down", 0.0], [20, "gear", 3.0], [30, "voice", -2.0], [37, "swing_light", 0.0], [40, "stab", 2.0], [54, "gear", 5.0], [56, "stab", -3.0], [70, "gear", 4.0], [76, "blade_out", 4.0], [78, "voice", 0.0], [81, "leap", 0.0]],
	"celtic_champion/pin_air": [[4, "leap", 2.0], [12, "swing_over", 0.0]], "celtic_champion/pin_off": [[0, "stab", 0.0], [1, "leap", 2.0], [3, "blade_out", 2.0]],
	"celtic_champion/taunt": [[4, "wisp", 0.0], [17, "wisp", 0.0], [30, "wisp", 1.0], [43, "wisp", 1.0], [50, "gear", 4.0], [56, "blade_up", 0.0], [66, "aura", 3.0], [96, "gear", 3.0]],
	# Blackbeard: his cutlass, the monkey (its sounds only while it is with him), the flintlock, the rum, the plank and the ghost ship
	"pirate/jab_end": [[0, "voice", 0.0]], "pirate/ftilt": [[2, "monkey_chatter", -3.0], [8, "monkey_screech", -4.0]],
	"pirate/utilt": [[0, "ship_creak", 0.0], [5, "ship_wave", 0.0], [18, "ship_crash", -3.0]], "pirate/dash_attack": [[3, "lunge", 0.0]],
	"pirate/dsmash": [[8, "pistol_cock", -3.0], [13, "pistol_blast", -2.0], [17, "pistol_echo", -2.0]],
	"pirate/bair": [[4, "monkey_chatter", -4.0], [12, "monkey_screech", -5.0]], "pirate/dair": [[8, "voice", 2.0]], "pirate/ledge_attack": [[1, "gear", 5.0], [9, "swing_heavy", 2.0]],
	"pirate/throw_f": [[2, "gear", 6.0], [7, "swing_heavy", 0.0], [13, "voice", 0.0]], "pirate/throw_b": [[3, "gear", 6.0], [9, "swing_light", 0.0], [12, "stab", 0.0], [24, "hit_light", 0.0]],
	"pirate/throw_u": [[2, "gear", 6.0], [8, "swing_heavy", 0.0]], "pirate/throw_d": [[2, "gear", 6.0], [14, "swing_heavy", 0.0], [20, "voice", 0.0]],
	"pirate/nspecial": [[4, "monkey_chatter", 0.0], [14, "monkey_screech", 0.0]],
	"pirate/sspecial": [[1, "pistol_draw", 0.0], [9, "pistol_cock", 0.0], [18, "pistol_blast", 0.0], [23, "pistol_echo", 0.0]],
	"pirate/uspecial": [[0, "plank_creak", 0.0], [10, "plank_spring", 0.0], [24, "monkey_chatter", -2.0], [40, "plank_fade", 0.0]], "pirate/monkey_pull": [[0, "monkey_ledge", 0.0], [4, "monkey_screech", -4.0]],
	"pirate/dspecial": [[2, "gear", 3.0], [11, "rum_throw", 0.0]], "pirate/dspecial_air": [[6, "rum_throw", 0.0], [11, "monkey_screech", -3.0]],
	"pirate/taunt": [[8, "coins", 0.0], [34, "coins_down", 0.0], [46, "laugh", 0.0]]}
## The thrown monkey, by the way it is on and its age there: [frame, slot, dB]. Its feet as it runs home: every MONKEY_STEP frames.
const PET_SOUNDS := {"monkey_on": [[0, "monkey_catch", 0.0], [4, "monkey_screech", -2.0], [9, "monkey_scratch", 0.0], [17, "monkey_scratch", 0.0], [25, "monkey_scratch", 0.0], [33, "monkey_scratch", 0.0]],
	"monkey_off": [[0, "monkey_chatter", 0.0]],
	"monkey_home": [[0, "monkey_yelp", 0.0]], "monkey_up": [[0, "monkey_bounce", 0.0]],
	"monkey_down": [[0, "monkey_catch", 0.0], [5, "monkey_scratch", 0.0]], "monkey_spring": [[0, "monkey_bounce", 0.0], [6, "monkey_chatter", 0.0]],
	"saluki": [[0, "hound_run", 4.0], [2, "hound_growl", 2.0]], "saker": [[0, "falcon_wings", 4.0], [3, "falcon_cry", 3.0], [7, "falcon_stoop", 2.0]]}
const MONKEY_STEP := 6
const WHIP_FULL := 24  # frames the Immortal holds the bent blade for the loud one
const BURN_EVERY := 24  # frames between two takes of a burning foe's flames, as HUMS
## A throw lets go (fling_<...>, not in git): the thrown one's way through the air by the throw's direction, down with the floor in it.
const FLINGS: PackedStringArray = ["fling_side", "fling_side", "fling_up", "fling_down"]  # Moves.THROW_DIRS
const FLING_DB := {"fling_side": 1.0, "fling_up": 0.0, "fling_down": 4.0, "fling_free": -4.0}
const FLING_WEIGHT := 0.005  # its pitch, a count of weight under or over 95: a Knight goes low and slow
const SPIN := [[5, "whirl", -3.0], [17, "whirl", 0.0], [29, "whirl", 0.0], [41, "whirl", 0.0], [53, "whirl", 0.0], [65, "whirl", -1.0], [77, "whirl", -3.0]]
const FIST := [[0, "sand_rise", 0.0], [1, "sand_form", 0.0], [5, "voice", -2.0], [6, "sand_punch", 0.0]]
const FIST_FALLS := 18  # the age of the Medjay's fist from which it runs out as sand
## Sounds held as long as he holds: [from which frame, to which, a take every so many frames, slot, dB]. A take swells and fades over 47
## frames, so two run into one another; Sfx.CAP holds them to two.
const HUMS := {"impi/sspecial": [7, 45, 24, "feet_run", 0.0], "legionary/uspecial": [9, 56, 12, "wheel", 0.0], "legionary/uspecial_air": [5, 28, 12, "wheel", 0.0], "legionary/horse": [14, 47, 54, "horse_gallop", 0.0],
	"medjay/nspecial": [16, 16, 24, "sun_hum", 0.0], "medjay/uspecial": [6, 90, 24, "scarab_buzz", 0.0], "jaguar/nspecial": [16, 16, 24, "prowl", 0.0],
	"ronin/nspecial": [10, 10, 24, "edge_hum", 0.0], "immortal/nspecial": [2, 15, 50, "bend", 3.0]}
const EVENT_SOUNDS := {"rain_ball": "fire_throw", "rain_burst": "fire_burst", "sun_full": "sun_full", "sun_lost": "sun_lost", "sun_end": "sun_end", "chain": "chain_snag", "ignite": "rum_catch", "caltrops_hit": "caltrops_step", "horn_stands": "ghost_stand", "horn_gone": "ghost_gone", "horns_shut": "horns_close"}
const LAND_SOUNDS := {"medjay/dair": "sand_land", "medjay/dspecial_air": "sand_land", "jaguar/dair": "stomp", "pirate/dair": "blade_floor", "legionary/dair": "edge_slam", "impi/toss_dive": "dive_land"}  # he comes down out of this move
const MARCH_STEP := 16  # frames from step to step of the Testudo
const PILUM_EVERY := 12  # frames between two takes of the flying javelin
const SHADOW := [[13, "vanish", 0.0], [26, "appear", 0.0]]
const FUSE_AT: PackedInt32Array = [1, 46]  # a thrown bomb's ages its hiss starts on: a take lasts 0.9 s, the bomb 90 frames
const DRAWS: PackedStringArray = ["huscarl/fsmash", "huscarl/usmash", "huscarl/dsmash"]  # the sword out of his belt, on frame 2
const VOICED: PackedStringArray = ["fsmash", "usmash", "dsmash", "nspecial", "sspecial", "sspecial_air", "slash_4", "slash_4_back", "slash_4_up", "slash_4_down", "plunge"]  # a breath or a shout with the blow
const GEAR_EVERY := 20  # frames of a held smash between two rustles
const AGAIN := 10  # frames: longer than a rollback (8), shorter than anything of his takes to come round again
const DUST_MAX := 4  # a lively fighter's live dust: his oldest goes, never a spark
const SOFT := 6  # the cell a soft puff starts on, past the sheet's bright ring
## What a move kicks up: [its frame, world px ahead of him, sheet, first cell].
const KICKS := {
	"knight/sspecial_air": [[12, -11, "dash_dust", 0]], "knight/sspecial": [[10, 23, "dash_dust", SOFT]], "knight/slash_2": [[8, 19, "dash_dust", SOFT]], "knight/slash_3": [[9, 10, "dash_dust", SOFT]],
	"knight/slash_4": [[11, 10, "dash_dust", SOFT]], "knight/slash_4_back": [[11, 10, "dash_dust", SOFT]], "knight/slash_4_up": [[11, 10, "dash_dust", SOFT]], "knight/slash_4_down": [[11, 10, "dash_dust", SOFT]], "knight/nspecial": [[26, 33, "dash_dust", SOFT], [26, 55, "dash_dust", SOFT]], "knight/uspecial": [[15, 7, "land_dust", 0]], "knight/dspecial": [[9, 0, "land_dust", SOFT]],
	"knight/cleave_land": [[0, 46, "land_dust", SOFT]], "knight/crash": [[4, 0, "land_dust", SOFT]],
	"chief/jab3": [[9, -15, "dash_dust", SOFT]], "chief/dtilt": [[7, 23, "land_dust", SOFT]],
	"pirate/dash_attack": [[9, 10, "dash_dust", SOFT], [14, 10, "dash_dust", SOFT]],
	"chief/dash_attack": [[2, 10, "dash_dust", SOFT], [7, 10, "dash_dust", SOFT], [12, 10, "dash_dust", SOFT], [17, 10, "dash_dust", SOFT]],
	"chief/fsmash": [[15, 17, "land_dust", 0], [25, 31, "land_dust", 0]], "chief/usmash": [[9, 0, "land_dust", 0], [21, -3, "land_dust", 0]],
	"chief/dsmash": [[9, 27, "land_dust", 0], [14, -10, "dash_dust", SOFT], [20, -27, "land_dust", SOFT]],
	"chief/getup_attack": [[18, -8, "dash_dust", SOFT]], "chief/nspecial": [[15, 15, "dash_dust", SOFT]],
	"chief/uspecial": [[15, 0, "launch_puff", 0]],
	"chief/throw_f": [[12, -3, "dash_dust", SOFT]], "chief/throw_b": [[9, -6, "land_dust", SOFT]], "chief/throw_d": [[18, -5, "land_dust", SOFT]],
	"chief/grab_dash": [[7, -4, "dash_dust", SOFT]], "chief/grab_pivot": [[7, 4, "dash_dust", SOFT]],
	"huscarl/jab3": [[6, 17, "dash_dust", SOFT]], "huscarl/ftilt": [[11, 15, "dash_dust", SOFT]], "huscarl/dtilt": [[9, 23, "land_dust", SOFT]],
	"huscarl/dash_attack": [[2, 10, "dash_dust", SOFT], [7, 10, "dash_dust", SOFT], [12, 13, "dash_dust", SOFT]],
	"huscarl/fsmash": [[25, 17, "land_dust", 0]], "huscarl/usmash": [[19, 8, "land_dust", 0]],
	"huscarl/dsmash": [[18, 21, "land_dust", 0], [28, -23, "land_dust", SOFT]],
	"huscarl/getup_attack": [[18, -12, "dash_dust", SOFT], [23, 15, "land_dust", SOFT]],
	"huscarl/nspecial": [[19, 17, "land_dust", SOFT]], "huscarl/sspecial": [[14, -6, "dash_dust", 0]],
	"huscarl/slam": [[0, 27, "land_dust", 0], [0, 42, "dash_dust", SOFT], [0, 6, "dash_dust", SOFT]], "huscarl/lift": [[25, 23, "land_dust", 0]],
	"huscarl/uspecial": [[12, 0, "land_dust", 0]], "huscarl/over": [[22, 17, "land_dust", 0]],
	"huscarl/dspecial": [[15, 8, "dash_dust", SOFT]],
	"huscarl/throw_f": [[16, 8, "dash_dust", SOFT]], "huscarl/throw_u": [[18, 6, "dash_dust", SOFT]], "huscarl/throw_b": [[20, -10, "dash_dust", SOFT]], "huscarl/throw_d": [[22, 13, "land_dust", SOFT]],
	"huscarl/grab_dash": [[11, 6, "dash_dust", SOFT]], "huscarl/grab_pivot": [[8, 4, "dash_dust", SOFT]],
	"monk/jab3": [[6, 13, "dash_dust", SOFT]], "monk/ftilt": [[9, 12, "dash_dust", SOFT]], "monk/ftilt2": [[6, 12, "dash_dust", SOFT]],
	"monk/utilt2": [[6, 5, "dash_dust", SOFT]], "monk/dtilt": [[5, 19, "dash_dust", SOFT]], "monk/dtilt2": [[7, 22, "dash_dust", SOFT]],
	"monk/dash_attack": [[2, 7, "dash_dust", SOFT], [7, -4, "dash_dust", 0], [20, 7, "dash_dust", SOFT]],
	"monk/fsmash": [[16, 13, "dash_dust", SOFT], [17, 33, "land_dust", 0]], "monk/usmash": [[10, 9, "dash_dust", SOFT], [34, 0, "land_dust", SOFT]],
	"monk/dsmash": [[11, 19, "land_dust", SOFT], [15, -19, "dash_dust", SOFT]],
	"monk/getup_attack": [[18, -17, "dash_dust", SOFT], [23, 17, "dash_dust", SOFT]],
	"monk/nspecial": [[10, -8, "dash_dust", SOFT], [28, -8, "dash_dust", SOFT], [52, -8, "dash_dust", SOFT], [76, -8, "dash_dust", SOFT]], "monk/sspecial": [[15, -6, "dash_dust", SOFT]],
	"monk/uspecial": [[8, 0, "land_dust", SOFT]], "monk/taunt": [[22, 0, "dash_dust", SOFT], [138, 0, "land_dust", 0]],
	"monk/dspecial": [[5, -7, "dash_dust", 1], [12, -10, "dash_dust", SOFT], [19, -10, "dash_dust", SOFT]], "monk/slide_kick": [[1, -4, "dash_dust", 2]],
	"monk/kick_land": [[0, 0, "land_dust", 2]], "monk/dive_land": [[0, 3, "land_dust", 1], [0, -4, "dash_dust", 3]],
	"monk/throw_f": [[14, 5, "dash_dust", SOFT]], "monk/throw_b": [[18, -7, "dash_dust", SOFT]], "monk/throw_u": [[15, 5, "dash_dust", SOFT]], "monk/throw_d": [[18, 12, "land_dust", SOFT]],
	"monk/grab_dash": [[9, 5, "dash_dust", SOFT]], "monk/grab_pivot": [[7, 4, "dash_dust", SOFT]],
}
## Sounds on a move's own frames, beside its swishes (a lively fighter has one a blow: _blows()): [frame, slot, dB, and its pitch if not 1].
const CUES := {
	"knight/nspecial": [[21, "whiff_heavy", 4.0, 0.9]], "knight/uspecial": [[15, "jump", 2.0], [16, "whiff_heavy", 2.0], [21, "whiff_light", -4.0], [26, "whiff_light", -4.0], [31, "whiff_light", -4.0], [37, "whiff_heavy", 0.0]],
	"knight/sspecial": [[10, "land", -7.0, 0.9]], "knight/slash_2": [[8, "land", -7.0, 0.9]], "knight/slash_3": [[9, "land", -7.0, 0.85]],  # the step, before each slash
	"knight/slash_4": [[11, "land", -5.0, 0.8]], "knight/slash_4_back": [[11, "land", -5.0, 0.8]], "knight/slash_4_up": [[11, "land", -5.0, 0.8]], "knight/slash_4_down": [[11, "land", -5.0, 0.8]],
	"knight/sspecial_air": [[12, "whiff_light", 2.0], [16, "whiff_heavy", 2.0, 1.1], [17, "jump", 0.0]], "knight/cleave": [[8, "whiff_heavy", 4.0]], "knight/cleave_land": [[0, "thump", 0.0], [0, "metal_ring", -8.0, 0.8]],
	"knight/dspecial": [[10, "jump", 2.0], [30, "whiff_heavy", 2.0, 0.8]], "knight/plunge": [[14, "whiff_heavy", 2.0, 0.8]], "knight/crash": [[0, "thump", 3.0, 0.85], [0, "land", 2.0]],
	"chief/nspecial": [[16, "throw", 3.0]], "chief/sspecial": [[1, "jump", -6.0, 0.7], [6, "jump", 0.0], [20, "jump", -5.0, 1.1]],
	"chief/bounce": [[0, "thump", -2.0, 1.1], [0, "jump", 0.0, 0.8]], "chief/rise": [[0, "land", -3.0]], "chief/rise_hit": [[0, "land", -3.0]], "chief/rise_block": [[0, "land", -1.0]],
	"chief/uspecial": [[3, "whiff_light", -8.0], [13, "grab", -6.0], [19, "whiff_heavy", -6.0, 0.7], [29, "whiff_heavy", -7.0, 0.75], [49, "throw", 0.0]],  # the dive, the grip, two wing beats, the throw
	"chief/dspecial": [[1, "metal_tick", -8.0]],
	"chief/answer": [[10, "thump", 0.0]],
	"huscarl/sspecial": [[14, "jump", 0.0]], "huscarl/slam": [[0, "thump", 0.0], [0, "land", 2.0]],
	"huscarl/stone": [[1, "grab", -3.0]], "huscarl/dspecial": [[1, "whiff_light", -8.0], [15, "whiff_light", -2.0]], "huscarl/snatch": [[8, "whiff_light", -2.0]],
	"huscarl/lift": [[12, "whiff_light", -4.0]], "huscarl/heave": [[12, "whiff_light", -4.0]],  # the grab and throw events sound the rest
	"monk/sspecial": [[13, "jump", 2.0], [16, "metal_ring", -8.0, 1.8], [19, "metal_ring", -7.0, 2.0],
		[22, "metal_ring", -6.0, 2.25], [26, "metal_ring", -5.0, 2.6], [26, "thump", 0.0, 0.8]],  # cloth, then a ching a ghost and the shove
	"monk/nspecial": [[1, "jump", -6.0], [112, "thump", -2.0], [118, "mat_wood", -8.0]], "monk/spent": [[1, "jump", -8.0]],  # cloth; the last blow; his staff on the stone
	"monk/uspecial": [[8, "jump", -2.0]], "monk/usmash": [[2, "mat_wood", -10.0]],
	"monk/taunt": [[6, "mat_wood", -10.0], [22, "jump", -4.0], [31, "whiff_light", -10.0], [70, "whiff_light", -8.0], [81, "mat_wood", -16.0, 1.3], [130, "jump", -4.0],
		[138, "land", 0.0], [138, "mat_wood", -10.0]],  # his staff on the floor, up it, he nearly falls, and down
	"monk/dspecial": [[4, "jump", 0.0]], "monk/dive": [[1, "jump", -4.0]], "monk/kick_land": [[0, "land", -2.0]], "monk/dive_land": [[0, "land", 0.0]],
}
## A lively fighter's own moves (not in HEAVY_SLASH's numbers) with the heavy swish, and the bare hand's quiet one.
## A third entry: another slot for a later blow of the move, by the frame it can first hit.
const SWINGS := {"impi/jab1": ["thrust", 2.0], "impi/jab2": ["hide_swing", 2.0], "impi/jab3": ["thrust", 2.0], "impi/ftilt": ["thrust_long", 2.0], "impi/utilt": ["hide_swing", 2.0], "impi/dtilt": ["stick_sweep", 2.0], "impi/dash_attack": ["hide_swing", 2.0, {11: "thrust"}], "impi/fsmash": ["thrust_long", 4.0, {28: "kick_swing"}], "impi/usmash": ["club_swing", 4.0], "impi/dsmash": ["toss", 4.0], "impi/nair": ["thrust", 2.0, {13: "club_swing"}], "impi/fair": ["thrust_long", 2.0], "impi/bair": ["club_swing", 2.0], "impi/uair": ["kick_swing", 2.0, {13: "thrust"}], "impi/dair": ["plunge", 2.0], "impi/getup_attack": ["stick_sweep", 2.0],
	"legionary/jab2": ["swing_light", 2.0], "legionary/jab3": ["thrust", 2.0], "legionary/ftilt": ["thrust_big", 2.0], "legionary/utilt": ["sweep", 2.0], "legionary/dtilt": ["shield_swing", 2.0], "legionary/fsmash": ["shield_swing", 4.0, {31: "thrust_big"}], "legionary/usmash": ["thrust_big", 4.0], "legionary/dsmash": ["swing_heavy", 4.0, {24: "thrust"}], "legionary/nair": ["shield_swing", 2.0], "legionary/fair": ["thrust_big", 2.0], "legionary/bair": ["shield_swing", 2.0], "legionary/uair": ["thrust", 2.0], "legionary/getup_attack": ["sweep", 2.0],
	"immortal/jab1": ["rim_swing", 2.0], "immortal/jab3": ["rim_swing", 2.0], "immortal/utilt": ["toss", 2.0], "immortal/dtilt": ["hook_sweep", 2.0], "immortal/fsmash": ["clay_cut", 4.0], "immortal/usmash": ["crescent", 4.0], "immortal/dsmash": ["reed_cut", 4.0], "immortal/nair": ["rim_swing", 2.0], "immortal/fair": ["shears", 2.0], "immortal/bair": ["rim_swing", 2.0], "immortal/dair": ["toss", 2.0],
	"han_vanguard/jab1": ["toss", 2.0], "han_vanguard/jab3": ["toss", 2.0],  # fist and boot
	"knight/nspecial": ["whiff_heavy", 4.0], "knight/sspecial_air": ["whiff_heavy", 2.0], "knight/sspecial": ["whiff_light", 3.0], "knight/slash_2": ["whiff_light", 4.0], "knight/slash_3": ["whiff_heavy", 2.0],
	"knight/slash_4": ["whiff_heavy", 4.0], "knight/slash_4_back": ["whiff_heavy", 4.0], "knight/slash_4_up": ["whiff_heavy", 4.0], "knight/slash_4_down": ["whiff_heavy", 4.0], "knight/uspecial": ["whiff_light", 1.0], "knight/cleave": ["whiff_heavy", 4.0],
	"knight/plunge": ["whiff_heavy", 2.0], "knight/dspecial": ["whiff_heavy", 2.0], "chief/sspecial": ["whiff_heavy", 0.0], "chief/uspecial": ["whiff_light", -6.0], "chief/answer": ["whiff_heavy", 4.0],
	"celtic_champion/ftilt": ["whiff_heavy", 4.0], "celtic_champion/uair": ["whiff_heavy", 4.0], "celtic_champion/artos_cut": ["whiff_heavy", 4.0],
	"shinobi/ftilt": ["whiff_heavy", 4.0], "shinobi/uair": ["whiff_heavy", 4.0], "shinobi/sspecial": ["toss", 0.0], "shinobi/throw_air": ["toss", 0.0],
	"huscarl/nspecial": ["whiff_heavy", 4.0], "huscarl/sspecial": ["whiff_heavy", 4.0], "huscarl/airleap": ["whiff_heavy", 4.0], "huscarl/uspecial": ["whiff_heavy", 2.0],
	"monk/nspecial": ["whiff_light", -6.0], "monk/sspecial": ["whiff_heavy", 2.0], "monk/dspecial": ["whiff_light", -2.0], "monk/slide_kick": ["whiff_light", 0.0], "monk/dive": ["whiff_light", 0.0]}
## Where a charged smash gleams, two places on his steel by turns: view px from his ground point.
const GLEAMS := {"immortal/fsmash": [Vector2(-18, -59), Vector2(-29, -65)], "immortal/usmash": [Vector2(-45, -31), Vector2(-54, -18)], "immortal/dsmash": [Vector2(-2, -58), Vector2(-5, -72)],
	"chief/fsmash": [Vector2(-33, -78), Vector2(-10, -94)], "chief/usmash": [Vector2(-34, -38), Vector2(-15, -29)],
	"chief/dsmash": [Vector2(-34, -79), Vector2(-5, -93)],
	"huscarl/fsmash": [Vector2(-8, -38), Vector2(-6, -67)], "huscarl/usmash": [Vector2(-8, -34), Vector2(-10, -67)],
	"huscarl/dsmash": [Vector2(-8, -36), Vector2(-6, -64)],
	"monk/fsmash": [Vector2(-59, -66), Vector2(17, -46)], "monk/usmash": [Vector2(19, -79), Vector2(19, -41)],
	"monk/dsmash": [Vector2(-33, -19), Vector2(41, -19)],
	"shinobi/fsmash": [Vector2(53, -128), Vector2(69, -111)], "shinobi/usmash": [Vector2(18, -64), Vector2(24, -44)],
	"shinobi/dsmash": [Vector2(84, -87), Vector2(101, -51)],
	"gladiator/fsmash": [Vector2(-35, -81), Vector2(-27, -77)], "gladiator/usmash": [Vector2(-31, -34), Vector2(-23, -36)],
	"gladiator/dsmash": [Vector2(-18, -46), Vector2(-16, -53)],
	"ronin/fsmash": [Vector2(-32, -106), Vector2(-18, -90)], "ronin/usmash": [Vector2(1, -92), Vector2(-1, -70)],
	"ronin/dsmash": [Vector2(0, -18), Vector2(0, -40)],
	"knight/fsmash": [Vector2(-29, -95), Vector2(-9, -88)], "knight/usmash": [Vector2(61, -9), Vector2(40, -16)],
	"knight/dsmash": [Vector2(-38, -92), Vector2(-18, -84)],
	"medjay/fsmash": [Vector2(-7, -89), Vector2(12, -97)], "medjay/usmash": [Vector2(4, -19), Vector2(19, -16)],
	"medjay/dsmash": [Vector2(40, -11), Vector2(56, -12)],
	"jaguar/fsmash": [Vector2(0, -16), Vector2(19, -7)], "jaguar/usmash": [Vector2(-73, -55), Vector2(-58, -57)],
	"jaguar/dsmash": [Vector2(-58, -64), Vector2(-45, -78)],
	"celtic_champion/fsmash": [Vector2(-36, -67), Vector2(-46, -57)], "celtic_champion/usmash": [Vector2(-18, -16), Vector2(-33, -15)],
	"celtic_champion/dsmash": [Vector2(-39, -53), Vector2(-44, -38)],
	"pirate/fsmash": [Vector2(-9, -80), Vector2(-2, -67)], "pirate/usmash": [Vector2(36, -10), Vector2(22, -14)],
	"pirate/dsmash": [Vector2(-56, -19), Vector2(-37, -26)],
	"han_vanguard/fsmash": [Vector2(-58, -71), Vector2(-40, -76)], "han_vanguard/usmash": [Vector2(5, -7), Vector2(-13, -15)],
	"han_vanguard/dsmash": [Vector2(25, -83), Vector2(28, -68)],
	"legionary/fsmash": [Vector2(-66, -42), Vector2(-46, -42)], "legionary/usmash": [Vector2(-48, -10), Vector2(-32, -21)],
	"legionary/dsmash": [Vector2(-9, -72), Vector2(-9, -53)]}
## The dynamic effects: sheets in art/fx/dyn/, built by tools/art/fx/dyn/build_dyn.py; their rules are the constants here.
const DYN_DIR := "res://art/fx/dyn/"
## A blow's size step, 0 to 5, by knockback: under SIZE_KB[0] the tick, then one step a threshold. Its mark, its spray
## and its launch's air all read this one number.
const SIZE_KB: PackedInt32Array = [30, 50, 75, 105, 140]
const HEAVY_LAG := 18  # a freeze this long is a heavy weapon's blow whatever the knockback: at least step 3
const SOLID_LAG := 13  # and this long at least step 2
const MARK_ALPHA: PackedFloat32Array = [0.5, 0.55, 0.62, 0.7, 0.8, 0.9]  # subtle in small blows, plain in big ones
const SPRAYS: PackedInt32Array = [-1, 0, 1, 1, 2, 3]  # the spray sheet of a size step; none for the tick
const CROWD_SPRAY := 1  # with 3 or more alive no spray is bigger than this, and nothing outlives CROWD_DYN_TAIL
const CROWD_DYN_TAIL := 8
## His blade gleams quietly while he owes a harder blow (Fighter.resting), standing: view px from his ground point.
const OWED := {"immortal": [Vector2(-18, -33), Vector2(-4, -30)]}
## What each fighter's weapon is made of: the mark's sheet and the colour of what it knocks loose.
const METALS := {"gladiator": "bronze", "ronin": "steel", "knight": "silver", "chief": "flint", "huscarl": "iron", "monk": "wood", "medjay": "bronze", "jaguar": "wood", "han_vanguard": "iron", "celtic_champion": "steel", "legionary": "iron", "immortal": "steel", "impi": "iron"}
const SPRAY_TINTS := {"bronze": Color("ffd88c"), "steel": Color("cfe2ff"), "silver": Color("f0f0f4"), "flint": Color("f2d6b8"),
	"iron": Color("ffb868")}
const TRAIL_FROM := 3  # the size step a launch leaves smoke from, and how many puffs it may leave by step
const TRAIL_PUFFS: PackedInt32Array = [0, 0, 0, 4, 6, 9]
const TRAIL_FAST := 5.0  # world px a frame: over this the big puff, a wider gap; under TRAIL_SLOW the small one
const TRAIL_SLOW := 2.5
const TRAIL_GAPS: PackedFloat32Array = [10.0, 13.0, 16.0]  # world px of travel between puffs, by puff size
## What each stage's floor is and its dust's colour: [the ground sheets' shape, the tint on their near-white].
const GROUNDS := {"colosseum": ["billow", Color("ecbe8c")], "temple": ["billow", Color("e6cba0")], "fjord": ["powder", Color("eef4fc")],
	"castle": ["grit", Color("b4b8d4")], "pyramid": ["billow", Color("d2c8a6")], "causeway": ["splash", Color("d8b0a4")],
	"swamp": ["soft", Color("9cb488")],
	"cloudstep": ["grit", Color("c6d6ca")], "hotgates": ["billow", Color("dca37c")], "steppe": ["billow", Color("d6c08c")],
	"citadel": ["grit", Color("a4b0c4")], "oldstones": ["soft", Color("b4bcb8")], "quay": ["grit", Color("b08c68")],
	"montsaintmichel": ["soft", Color("c4d6b0")],
	"harlech": ["splash", Color("bcc2ba")], "hohenwerfen": ["powder", Color("eceef4")], "malbork": ["grit", Color("c8a490")], "grove": ["soft", Color("b2c48e")],
	"fleet": ["grit", Color("b0a498")]}
const GROUND_ACTS := {"land_dust": "land", "dash_dust": "dash", "footstool_puff": "jump"}
const HEAVY: PackedStringArray = ["knight", "huscarl"]  # their falls slam at a lower speed
const SLAM_VY := 1300  # sub-px a frame: a fall this fast (a fast fall) lands as a slam; the heavy ones from HEAVY_VY
const HEAVY_VY := 880
const DEEP_DB := 3.0  # a landing that fast is heard a little more than a normal one
## The Truce: how long he has leaned at its two stages, and the sounds of each, and of the last one's blow: [slot, dB, pitch].
const TRUCE_FULL := 27
const TRUCE_LOADS := {7: [["metal_tick", -9.0, 0.8]], 27: [["metal_ring", -7.0, 0.5], ["thump", -12.0, 0.7]]}
const CHI := {30: [["metal_ring", -16.0, 0.6]], 60: [["metal_ring", -15.0, 0.7]], 90: [["metal_ring", -14.0, 0.8]]}  # what he gathers hums, a tone higher each step
## The Knight's burning sword: from which charge it shows the trail of each heat (art/fx/knight/slash.json), from which it strikes as
## red, flames and hot (his moves file's "held"), how far ahead of him it meets the floor, world px, and its sounds.
const BURN_TRAILS := {90: "nspecial_hot", 54: "nspecial_flames", 45: "nspecial_kindled", 18: "nspecial_red", 6: "nspecial_warm", 0: ""}
const BURN_STEPS: PackedInt32Array = [18, 45, 90]
const BURN_AT := 47.0
const BURN_DOWN := 21  # and starts down
const BURN_FLOOR := 26  # the frame it meets the floor on
const BURN_LOADS := {18: [["metal_tick", -14.0, 0.7]], 45: [["whiff_light", -7.0, 0.6]], 90: [["metal_ring", -10.0, 0.5], ["whiff_light", -5.0, 0.5]]}
const THRUST_GLINT := 17  # ticks his thrust has been held
const CORK_EVERY := 4  # frames of the Knight's climb one piece of its trail takes, and how many there are
const CORK_PIECES := 6
const CORK_UP := 42.5  # world px from his feet up to its sheet's anchor
## The Highlander's ghost bear gathers in the same steps (his moves file's "held", art/fx/celtic_champion/slash.json): its sound at each,
## and the frame both paws of the full one are down.
const BEAR_LOADS := {18: [["whiff_light", -7.0, 0.6]], 45: [["thump", -5.0, 0.8]], 90: [["whiff_light", -4.0, 0.5], ["thump", -1.0, 0.6]]}
const BEAR_DOWN := 25
## The monkey grows wild on his hand: it chatters, higher and louder, and screeches once it is full; held on it only chatters.
const PET_LOADS := {18: [["whiff_light", -9.0, 1.05]], 40: [["whiff_light", -6.0, 1.15]], 60: [["thump", -3.0, 1.12], ["metal_tick", -9.0, 1.3]], 96: [["whiff_light", -9.0, 1.2]], 120: [["whiff_light", -9.0, 1.2]]}
const LOADS := {"pirate/nspecial": PET_LOADS, "celtic_champion/nspecial": BEAR_LOADS, "knight/nspecial": BURN_LOADS, "huscarl/nspecial": TRUCE_LOADS, "monk/nspecial": CHI,
	"immortal/sspecial": {13: [["metal_tick", 0.0, 1.0]], 38: [["metal_tick", 0.0, 1.0]]}}  # a stud lights for the falcon, one for the lion
const TRUCE_SOUNDS := [["clank", 0.0, 0.33], ["metal_ring", 0.0, 0.55], ["thump", 2.0, 0.7], ["mat_steel", 0.0, 1.0]]
## A hit's sound by its knockback, four sizes (Smash's): the tick small and high, the tick, the ring and the thump,
## then both louder and lower with the heavy swish. [slot, dB, pitch]; a sweet spot sounds one size up, a meteor
## lower (METEOR_PITCH) and with the thump at any size.
const HIT_KB: PackedInt32Array = [60, 120, 180]
const HIT_STEPS: Array = [["metal_tick", -16.0, 1.1], ["metal_tick", -10.0, 1.0], ["metal_ring", -5.5, 1.0], ["metal_ring", -3.5, 0.92]]
const METEOR_PITCH := 0.84
const DUSTY: PackedStringArray = ["edge_slip"]  # the sheets the stage's "dust" colours (dust_tint); GROUNDS colours the rest
const STEEL := Color("c8d4e4")
const PALE := Color("d8e4ec")  # the ancestors'
const COUP_AT := Vector2(0, -46)  # his belt
const AXE_BITES: PackedInt32Array = [14, 30]  # the frames of a thrown axe's flight its edge comes round to the front
const AXE_TURN := 16

var colours: Array[Color] = []  # player colours, set by main.gd
var stage: Stage  # set by main.gd: no dust where there is no floor
var ground := ""  # the stage's id, set by main.gd: what its floor raises (GROUNDS); "" or unknown: the old tan dust
var dust_tint := Color.WHITE  # the stage's "dust" (its stage.json, dust_of()), set by main.gd: white is the sheets as drawn
var feedback := Feedback.new(self)  # the small answers to the fight (view/feedback.gd); main.gd feeds it each step
var status := StatusCues.new(self)  # the sparks of armour, dodges, charges, techs (view/status_cues.gd)
var moments := Moments.new()  # and the big ones' own sounds (view/moments.gd)
var view := SCREEN:  # the camera's view in world px (main.gd): a KO bursts on its edge and stays there as it moves
	set(v):
		view = v
		for fx in _fx:
			if fx.has("blast"):
				_on_edge(fx)
var over := 0  # frames since the match was won, set by main.gd: the sim stands still from then on, the effects still run out
var finish_hold := 0  # the sim's finish freeze, set by main.gd: sparks, shakes and the vibration read it
var finishing := false  # FightCamera.finishing(sim), set by main.gd: the 2.0x close-up is on, so a spark is drawn at half
var sheets: Dictionary = {}  # name -> {tex, cell, frames, ticks, anchor, hold_cell, rows, under, alpha} from art/fx/fx.json
var _fx: Array[Dictionary] = []  # {kind, at, age, life, colour, angle, flip, key}; a KO's also its blast point; a
# freeze-synced one also {target, tail, hold, lag}: it lives `tail` frames past its target's freeze
var _trails: Dictionary = {}  # fighter -> {last, left, who, key}: the launch smoke still to puff behind him
var _alive := 0  # fighters with a stock left at this step
var _was: PackedInt32Array = []  # each fighter's state at the last step: a dash or a skid is no event
var _was_f: PackedInt32Array = []  # and his state_frame: a re-dash starts DASH again from 0
var _was_ff: PackedInt32Array = []  # and his fast_fall: the glint shows as one starts
var _was_vy: PackedInt32Array = []  # and his fall speed: how hard the landing after it is
var _blow_at: Dictionary = {}  # "fighter/move" -> [frames his blows' swishes start on, those of the ancestor's]
var _given: Dictionary = {}  # what _again() let through: its key -> the sim frame
var _was_move: PackedInt32Array = []
var _was_shot: PackedInt32Array = []  # his thrown axe's age
var sound := Sfx.new()  # the fight's sounds: takes, pitch, level and pan per play
var names := PackedStringArray():
	set(v):
		names = v
		for who: String in v:
			_read_slashes(who if who != "" else "knight")
		sound.names = v  # who each player is, set by main.gd: the Gladiator's bronze, the Ronin's steel
var sim: Sim  # set by main.gd; null in a test that only feeds events
var _frame := -1  # the sim frame being stepped: it picks each sound's take
var plays := 0  # sounds started, for the tests
var _skip := 0.0  # s into the take the next _play() starts
var _heard: Dictionary = {}  # [slot, fighter, the frame he entered the state] -> true: a rollback's re-step is not heard twice
var _shakes: Array[Dictionary] = []  # {dir, kick, px, total, left, target, age, key}: each its own size and end
var shield_hits: Dictionary = {}  # target -> {at, age, key}: his last shield_hit, for the bubble's ripple (view/main.gd)
var shimmer: PackedInt32Array = [0, 0, 0, 0, 0, 0, 0, 0]  # each fighter's frames outside a freeze: the clock of his bubble's shimmer
var buried := Buried.new(self)  # a fighter driven into the floor: the hole, the slabs (view/buried.gd)
var layers := FxLayers.new(self)  # the hand-drawn layers of moves, blows and launches (view/fx_layers.gd)
var moving := MoveFx.new(self)  # what the up and side specials leave in the air (view/move_fx.gd)
var _key: Variant = null  # the event being shown's key (net/rollback.gd), put on what it starts so withdraw() finds it


func _init() -> void:
	sheets = load_sheets(FX_DIR)
	sheets.merge(load_sheets(DYN_DIR))
	add_child(sound)
	add_child(buried)
	add_child(layers)
	add_child(moving)
	add_child(KoBlast.new(self))


## A sound slot for fighter who, panned to world point at; Sfx picks the take from the sim frame.
func _t__play(slot: String, db := 0.0, who := -1, at := Vector2.INF, pitch := 1.0) -> void:
	if not sound.takes.has(slot):
		return
	plays += 1
	if not is_inside_tree():  # the tests step effects outside the game
		return
	var x := 0.0 if at == Vector2.INF else (at.x - view.get_center().x) / (view.size.x / 2.0)
	sound.skip = _skip
	sound.play(slot, who, _frame, x, db, pitch)
	sound.skip = 0.0


## Fighter i's own sound of a slot, or "" without its files.
func _own(i: int, slot: String) -> String:
	var own := _kind(i) + "_" + slot
	return own if sound.takes.has(own) else ""


## The moves event e's number is one of: in a line-up match those of who player i was then (LineRow.moves).
func _moves_of(e: Dictionary, i: int, f: Fighter) -> Moves:
	return LineRow.moves(e, i, sim) if sim != null else f._moves


## Fighter i's armour, leather or cloth, when it is there.
func _gear(i: int, db: float, at: Vector2) -> void:
	if _own(i, "gear") != "":
		_play(_own(i, "gear"), db, i, at)


## The fighter's kind for his sounds: the Knight until main.gd names them (WARRIOR there).
func _kind(i: int) -> String:
	return names[i] if i >= 0 and i < names.size() and names[i] != "" else "knight"


## fx.json's sheets: each is `frames` cells of `cell` art px in a row, `anchor` (art px in the cell) goes on the
## effect's point, and each cell shows for `ticks` game frames. Optional: `rows` of launch directions (straight up to
## straight down), each followed by its underlay row when `under`; the freeze's `hold_cell`; the drawn `alpha`.
static func load_sheets(dir: String) -> Dictionary:
	var out := {}
	if not FileAccess.file_exists(dir + "fx.json"):
		return out
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "fx.json"))
	for fx_name: String in man.fx:
		var e: Dictionary = man.fx[fx_name]
		if not ResourceLoader.exists(dir + String(e.file)):  # no picture yet, or not imported (a fresh clone run headless): it draws nothing
			continue
		var who := String(e.get("who", ""))  # one fighter's own, large: read with his art, for his matches only (MoveFx.keep)
		var tex: Texture2D = null
		if e.has("part") and ResourceLoader.exists(dir + "gore_all.png"):  # the blood's sheets lie in one picture: whatever is drawn of them in a row is one draw call
			var part := AtlasTexture.new()
			part.atlas = preload("res://view/_probe.gd").got(dir + "gore_all.png")
			part.region = Rect2(e.part[0], e.part[1], e.part[2], e.part[3])
			tex = part
			Transition.read(part.atlas)
		elif who == "":
			tex = preload("res://view/_probe.gd").got(dir + String(e.file))
			Transition.read(tex)
		if tex == null and who == "":
			continue
		out[fx_name] = {tex = tex, path = dir + String(e.file), who = who, cell = Vector2(e.cell[0], e.cell[1]), frames = int(e.frames),
			ticks = int(e.get("ticks", 1)), anchor = Vector2(e.anchor[0], e.anchor[1]), sizes = e.get("sizes", []),
			hold_cell = int(e.get("hold_cell", int(e.frames) / 2)),  # shortcut: an old sheet rests on its middle cell, until VC's sheets name theirs
			rows = int(e.get("rows", 1)), under = bool(e.get("under", false)), alpha = float(e.get("alpha", 1.0)),
			px = float(e.get("px", 1.0)),  # art px a texel, for MoveFx
			table = bool(e.get("table", false)),  # MoveFx: numbers for colours, the 256 colours in its top row (art_grid.gdshader)
			rects = e.get("rects", []),  # each drawing its own box, for MoveFx: x, y, width, height, then its place from the point
			dots = e.get("dots", []),  # MoveFx: where its strips of seven squares, a texel between two, begin: for squares of 2 texels, 3 and so on
			vars = int(e.get("vars", 1)), angles = e.get("angles", [0])}  # each direction row `vars` times over, another seed each: row = var * rows + direction; `angles`: the rows' own, for FxLayers
	return out


## Once per sim step: ages the effects, adds this step's events and the fighters' dust, and returns this frame's
## shake, in world px. New effects show from their first frame.
func _t_step(events: Array[Dictionary], fighters: Array = [], frame := -1) -> Vector2:
	_frame = frame
	_alive = fighters.filter(func(f: Fighter) -> bool: return f.lives > 0).size()
	for fx in _fx:
		fx.age += 1
		if fx.has("tail") and _frozen(int(fx.target), fighters):  # read from saved state, so right after a clank, on a finish and for a late event
			fx.hold += 1
			fx.life = fx.hold + 1 + fx.tail  # the frame it started on, the freeze, then the tail
	_fx = _fx.filter(func(fx: Dictionary) -> bool: return fx.age < fx.life)
	layers.age(fighters)
	for i in mini(fighters.size(), shimmer.size()):
		var frozen := _frozen(i, fighters)
		if not frozen:
			shimmer[i] += 2 if fighters[i].shielding() and fighters[i].shield_hp * 3 < fighters[i]._t.shield_max else 1  # a weak shield shimmers faster
		if shield_hits.has(i):
			if not fighters[i].shielding():  # dropped, dodged or broken: his next bubble starts clean
				shield_hits.erase(i)
			elif not frozen or shield_hits[i].age < RIPPLE_HOLD:
				shield_hits[i].age += 1
	for e in events:
		_frame = int(e.get("f", frame))  # its own frame: an event a rollback hands out late still picks the same take
		_key = e.get("key")
		var at := Vector2(float(e.get("x", 0)), float(e.get("y", 0))) / Fighter.SUB
		var lag: int = int(e.get("hitlag", 0))
		if EVENT_SOUNDS.has(e.type):
			_play(_own(int(e.player), EVENT_SOUNDS[e.type]), 0.0, int(e.player), at)
		if String(e.type).begins_with("horn"):  # the Impi's ghosts: the dust they leave
			moving.event(str(e.type), int(e.player), at, fighters[int(e.player)].facing)
		match String(e.type):
			"hit":
				_hit(e, at, fighters)
			"shield_hit":
				_play("shield_block", 4.5, int(e.target), at)
				if _own(int(e.target), "block") != "":  # his own arms behind the shield
					_play(_own(int(e.target), "block"), -2.0, int(e.target), at)
				if Sfx.HIT_METAL:  # a dull clank of bronze and wood under the block
					_play("shield_clank", -2.0, int(e.target), at)
				# no spark: the bubble ripples (the owner's SH pick); a rollback hands a hit out late, so it starts where it would be by now
				if _truce(int(e.get("attacker", -1)), fighters):  # where the axe's head is
					var turned: float = float(fighters[int(e.attacker)].facing)
					_sheet("truce_sparks", Vector2(fighters[int(e.target)].x, fighters[int(e.target)].y) / Fighter.SUB + Vector2(-10.0 * turned, -23.0), Color.WHITE, 0.0, turned)
				else:
					layers.shield(e, at, fighters)
				shield_hits[int(e.target)] = {at = at, age = maxi(frame - 1 - int(e.f), 0) if e.has("f") and frame >= 0 else 0, key = _key}
			"parry":  # the perfect shield: its own sheet, no screen flash
				_play("parry", 2.5, int(e.target), at)
				if _sheet("parry", at):
					_sync(int(e.target), 8, lag)
			"grab":  # fable-refine's grey catch, tinted with the grabber's colour, at the grab
				_gear(int(e.target), 9.0, at)  # what he has hold of: mail, leather or cloth
				if _own(int(e.attacker), "grab") == "" and _kind(int(e.attacker)) == "monk":  # a bare hand and a wide sleeve: the takes of "grab" are mail
					_play("jump", 6.0, int(e.attacker), at)
				elif _own(int(e.attacker), "stick") != "" and int(e.attacker) < fighters.size() and fighters[int(e.attacker)].state == Fighter.State.SPECIAL:
					_play(_own(int(e.attacker), "stick"), 0.0, int(e.attacker), at)  # his sickle bites and holds
				else:
					_play("grab", 0.0, int(e.attacker), at)
				if not layers.clap(at):
					_sheet("grab_catch", at, colours[int(e.attacker)])
			"wall":  # his comrades' shields take it
				var shields := _own(int(e.player), "shields_take")
				_play(shields if shields != "" else "shield_clank", 0.0, int(e.player), at)
			"pummel":  # the small spark; its own short life, not the pummel's freeze
				if int(e.get("attacker", -1)) in range(fighters.size()) and RunThrough.at(fighters[int(e.attacker)]) >= 0:  # the Highlander's blade in him: its own sounds and blood (view/run_through.gd)
					_shake(SHAKES[3], Vector2.DOWN, -1)
					continue
				if _own(int(e.get("attacker", -1)), "squeeze") != "":  # his arms close tighter
					_play(_own(int(e.attacker), "squeeze"), 3.0, int(e.attacker), at)
				elif _own(int(e.get("attacker", -1)), "brow") != "":  # the helmet's brow
					_play(_own(int(e.attacker), "brow"), 0.0, int(e.attacker), at)
				elif _own(int(e.get("attacker", -1)), "headbutt") != "":
					_play(_own(int(e.attacker), "headbutt"), 0.0, int(e.attacker), at)
				else:
					_play("hit_light", -6.0, int(e.get("attacker", -1)), at)
				_gear(int(e.get("target", -1)), 6.0, at)
				_spark(1, e, at)  # blunt, the tick
				layers.hit(e, at, fighters, 0)
			"throw":  # dust at the thrower's back foot, turned with him
				var by: int = int(e.get("attacker", -1))
				var fling: String = FLINGS[clampi(int(e.get("dir", 0)), 0, 3)] if by >= 0 and by < fighters.size() and fighters[by].state == Fighter.State.THROW else ""  # a special's throw has its own sounds
				if not sound.takes.has(fling):
					_play("throw", 6.5, by, at)
				if by < 0 or by >= fighters.size() or fighters[by].ground >= 0:  # not under one who throws in the air
					_floor("dash_dust", at, Color.WHITE, 0.0, float(int(e.get("facing", 1))))  # as the dash puffs it
				var t: int = int(e.get("target", -1))  # and the hit on him: spark and shake as any hit (attack audit #39)
				if t >= 0 and t < fighters.size():
					var g: Fighter = fighters[t]
					if sound.takes.has(fling):
						_play(fling, FLING_DB[fling], t, at, clampf(1.0 - FLING_WEIGHT * (g._t.weight - 95), 0.85, 1.15))
					_hit(e, Vector2(float(g.x), float(g.y - Fighter.HEIGHT / 2)) / Fighter.SUB, fighters)
					if sound.takes.has(fling):
						_gear(t, 9.0, at)
			"clank":
				var wood: bool = _kind(int(e.get("attacker", -1))) == "monk" or _kind(int(e.get("target", -1))) == "monk"
				_play("wood_crack" if wood else "clank", 3.0, -1, at)
				if not layers.clash(at, int(e.get("attacker", -1)), int(e.get("target", -1)), fighters) and _sheet("clank", at):
					_sync(int(e.get("target", -1)), 8, lag)
			"shot_hit", "shot_end" when _kind(int(e.player)) == "pirate":  # his bottle breaks; the monkey's own way has its sounds (PET_SOUNDS)
				var his: Fighter = fighters[int(e.player)] if int(e.player) < fighters.size() else null
				if his != null and his._moves.names[his.shot] == "bottle" and (stage == null or int(e.y) <= stage.floor_y):  # not one that fell off the world
					_play(_own(int(e.player), "rum_glass"), 0.0, int(e.player), at)
					_play(_own(int(e.player), "rum_splash"), 0.0, int(e.player), at)
					moving.pop(int(e.player), "bottle_break", at, his.shot_dir, _key)
			"shot_back" when _own(int(e.player), "monkey_catch") != "":  # it is up on him again; a broken bottle's rest makes no sound
				if int(e.player) < fighters.size() and fighters[int(e.player)].shot_left > 0:
					_play(_own(int(e.player), "monkey_catch"), 0.0, int(e.player), at)
			"shot_hit":  # the bite's own spark and sound come with its "hit"
				pass
			"bomb_bounce":
				if _own(int(e.player), "bounce") != "":
					_play(_own(int(e.player), "bounce"), 0.0, int(e.player), at)
				else:
					_play("land", -10.0, int(e.player), at)
			"bomb_burst" when _own(int(e.player), "blast") != "":
				_play(_own(int(e.player), "blast"), 0.0, int(e.player), at)
			"bomb_burst":
				_play("thump", 0.0, int(e.player), at)
				_play("wood_crack", -6.0, int(e.player), at)
			"shot_end" when _kind(int(e.player)) in ["shinobi", "medjay", "pirate", "ronin", "immortal"]:  # the cut air has thinned out, his bomb's smoke is gone, or it fell off the world; the Medjay's sand has run out
				pass
			"shot_end" when _own(int(e.player), _sticks(int(e.player))) != "":  # upright in the ground; one spent in the air is silent
				if stage != null and absi(int(e.y) - stage.floor_y) < 12 * Fighter.SUB and int(e.x) > stage.floor_left and int(e.x) < stage.floor_right:
					_play(_own(int(e.player), _sticks(int(e.player))), 0.0, int(e.player), at)
			"shot_end":  # stuck in a floor, or spent in the air: nothing to ring on there
				if stage != null and at.y * Fighter.SUB <= stage.floor_y:
					_play("whiff_light", -10.0, int(e.player), at)
				else:
					_play("clank", -8.0, int(e.player), at)
					_sheet("rebound", at)
			"shot_clank":
				_play("clank", 0.0, int(e.player), at)
				_sheet("clank", at)
			"shot_back" when _kind(int(e.player)) in ["monk", "immortal"]:  # what he gave back stays away; a beast is gone
				pass
			"shot_back":  # his ancestor gives it back
				_play("grab", -8.0, int(e.player), at)
				if int(e.player) < fighters.size():
					_gleam(int(e.player), fighters[int(e.player)], Vector2(-40, -44), PALE)
			"coup":  # he has earned it: a pat and one gleam where he struck
				_play("footstool", -8.0, int(e.player), at)
				_twinkle(int(e.player), at, PALE)
			"counter":  # the hafts take the blow
				var caught := _own(int(e.player), "steel_catch")  # or his blade
				_play(caught if caught != "" else "parry", 0.0, int(e.player), at)
				_twinkle(int(e.player), at, PALE)
				if caught != "":  # sparks off the blade
					_sheet("clank", at)
			"unbroken", "shot_turned":  # the Immortal's shield takes the one blow; his blade sends a shot back
				var his := _own(int(e.player), "unbroken" if e.type == "unbroken" else "shot_back")
				_play(his if his != "" else "clank", 0.0, int(e.player), at)
				moving.event(str(e.type), int(e.player), at, fighters[int(e.player)].facing)
			"let_go":  # dropped from the hook, or stepped on
				_play("footstool" if e.stone else "land", -4.0, int(e.attacker), at)
				_sheet("footstool_puff" if e.stone else "dash_dust", at + Vector2(0, Fighter.HEIGHT / 2.0 / Fighter.SUB))
			"stuck":  # driven into the floor: `buried` breaks it round him
				_play("body_fall", 0.0, int(e.target), at)
				_floor("land_dust", at, Color.WHITE, 0.0, 1.0, true)
			"rebound", "grab_clash", "release":
				_sheet("rebound", at)
				if e.type == "release":  # he tears himself loose
					if sound.takes.has("fling_free"):
						_play("fling_free", FLING_DB.fling_free, int(e.target), at)
					_gear(int(e.target), 9.0, at)
				elif e.type == "grab_clash" and _own(int(e.attacker), "grab") != "":  # hand against hand
					_play(_own(int(e.attacker), "grab"), -2.0, int(e.attacker), at)
			"footstool":  # the puff under the jumper's feet, the hit on the head he used
				_play("footstool", -1.0, int(e.attacker), at)
				if not layers.clap(at):
					_sheet("footstool_hit", at, colours[int(e.attacker)])
				_sheet("footstool_puff", Vector2(float(e.feet_x), float(e.feet_y)) / Fighter.SUB)
			"edge_slip":
				_sheet("edge_slip", at, Color.WHITE, 0.0, float(int(e.facing)))
			"shield_break":
				_play("shield_break", 4.0, int(e.target), at)
				for k in 6:  # specks all round, from their third cell, already apart: no ring, no ball of light (the owner: no spokes, rings or loud flashes)
					var side: float = 1.0 if k % 2 == 0 else -1.0
					var turn: float = (k / 2 - 1) * PI / 3.0
					if _sheet("truce_sparks", at + Vector2(-8.0 * side, 0.0).rotated(turn), BREAK_TINT, turn, side):
						_fx[-1].age = 4
				moving.shatter(at, colours[int(e.target)], _key)
			"land":  # the dust under his feet; a rollback hands a landing out late: its dust starts where it would be by now
				var hard: bool = int(e.state) != Fighter.State.LANDING
				var who_fell: int = int(e.get("player", -1))
				var fell: int = _was_vy[who_fell] if who_fell >= 0 and who_fell < _was_vy.size() else 0
				var caught: bool = events.any(func(t: Dictionary) -> bool: return t.type == "tech" and int(t.player) == who_fell)  # he caught himself: Feedback's tick
				if _floor("land_dust", at, Color.WHITE, 0.0, 1.0, (hard and not caught) or fell >= (HEAVY_VY if HEAVY.has(_kind(who_fell)) else SLAM_VY)) and e.has("f") and frame >= 0:
					_fx[-1].age = maxi(frame - 1 - int(e.f), 0)
				if not caught:
					_play("body_fall" if hard else "land", -2.5 if hard else 2.5 + Sfx.quiet(_kind(who_fell), "land") + (DEEP_DB if fell >= SLAM_VY else 0.0), int(e.player), at)
			"bounce":  # the sheet puffs up off a floor: turned away from a side wall (1) or down off the underside (2)
				if int(e.surface) == 2:
					at.y -= Fighter.HEIGHT_PX  # the event is at his feet; his head touched the underside
				var turn: float = [0.0, PI / 2.0 * signf(at.x - SCREEN.get_center().x), PI][clampi(int(e.surface), 0, 2)]
				_floor("land_dust", at, Color.WHITE, turn, 1.0, true)  # a body off a surface: the slam
			"ko" when KoShow.takes(e) or e.has("cut"):  # its sounds and burst come with its show
				pass
			"ko":  # the sheet is drawn pointing right: turned to point from the blast line into the screen
				_play("ko", 0.0, int(e.player), at)
				_play("thump", 0.0, int(e.player), at)  # the owner approved the KO thump with the dynamic sounds
				if Sfx.KO_HYPE:  # the explosion, the crowd, the bell, the stinger: bigger for a last stock and a game end
					for layer: Array in Sfx.ko_layers(fighters, int(e.player)):
						_play(layer[0], layer[1], int(e.player), at if layer[2] else Vector2.INF)
				var aim := ko_aim(e)
				ko_burst(at, int(e.player), aim)
				# along the burst: the aim, or from the view's edge nearest the blast point toward its centre
				if int(e.get("attacker", -1)) >= 0:  # no shake for a fall nobody caused
					_shake(SHAKE_KO, aim if aim != Vector2.ZERO else (view.get_center() - at.clamp(view.position, view.end)).normalized(), -1)
	_frame = frame
	_key = null
	_dust(fighters, frame)
	layers.follow(fighters)
	buried.follow(fighters)
	moving.follow(fighters)
	queue_redraw()
	var out := Vector2.ZERO
	for s in _shakes:
		var v := Vector2.ZERO
		if s.age == 0 and s.kick > 0:  # the impact's one frame
			v = s.dir * s.kick
		elif s.left > 0 and not _frozen(int(s.target), fighters):  # the main shake, as the freeze ends: fading, the sign strictly alternating
			v = s.dir * s.px * pow(float(s.left) / s.total, 2.0) * (1.0 if s.left & 1 else -1.0)
			s.left -= 1
		s.age += 1
		if v.length_squared() > out.length_squared():
			out = v
	_shakes = _shakes.filter(func(s: Dictionary) -> bool: return s.left > 0)
	if not SHAKE_ON:
		return Vector2.ZERO
	return (out * (0.5 if _alive >= 3 else 1.0)).limit_length(SHAKE_MAX)


## True while fighter `target` is in a freeze, from saved state alone: his own hitlag, or the sim's finish hold.
func _frozen(target: int, fighters: Array) -> bool:
	return target >= 0 and target < fighters.size() and over == 0 and (finish_hold > 0 or fighters[target].hitlag > 0)


## The spark tier of a hit, 1 to 5 (tick, light, solid, heavy, kill mark), by knockback: hitlag moves with the player
## count, crouching and each move's own multiplier, knockback does not. The kill mark is the sim's `doomed`.
static func tier(kb: int, damage: int, tumble: bool, doomed := false) -> int:
	if damage == 0 or kb < LIGHT_KB:
		return 1
	if doomed:
		return 5
	if kb < MEDIUM_KB:
		return 2
	return 4 if tumble and kb >= STRONG_KB else 3


## A blow's size step, 0 (the tick) to 5 (the kill mark): by knockback, which holds the foe's damage and the blow's own
## strength; lifted by a long freeze (a heavy weapon at low damage) and a sweet spot, lowered by a sour or late one.
static func size(kb: int, damage: int, hitlag := 0, tags := PackedStringArray(), doomed := false) -> int:
	if damage == 0 or kb < SIZE_KB[0]:
		return 0
	if doomed:
		return 5
	var step := 1
	for k in range(1, SIZE_KB.size()):
		step += int(kb >= SIZE_KB[k])
	step = maxi(step, 3 if hitlag >= HEAVY_LAG else (2 if hitlag >= SOLID_LAG else 1))
	if tags.has("sweetspot"):
		step += 1
	elif tags.has("sourspot") or tags.has("late"):
		step -= 1
	return clampi(step, 1, 5)


## Which of n drawn variants an event shows: from its own sim numbers (frame, who, where), so both players of an online
## match see the same one, a rollback's re-made event shows it again, and two hits in a row are seldom twins.
func _variant(e: Dictionary, n: int) -> int:
	return posmod(_frame * 7 + int(e.get("attacker", 0)) * 3 + int(e.get("target", 0)) * 5 + int(e.get("x", 0)) / Fighter.SUB
		+ int(e.get("y", 0)) / Fighter.SUB, maxi(n, 1))


## What the blow's edge is made of: the attacker's weapon, or "dull" for a throw and a pummel, which have no move.
func _metal(who: int, e: Dictionary) -> String:
	return String(METALS.get(_kind(who), "silver")) if e.has("move") else "dull"


## The row of a `rows`-row sheet for a world launch `angle` (centidegrees): row 0 straight up, the last straight down,
## by elevation alone; the left half is the same row mirrored. No image is ever turned.
static func row(angle: int, rows: int) -> int:
	var el: int = angle if angle <= 9000 else (18000 - angle if angle <= 27000 else angle - 36000)
	return clampi(((9000 - el) * (rows - 1) + 9000) / 18000, 0, maxi(rows - 1, 0))


## The victim's vibration in his freeze, in art px (screen px), for main.gd's _place: 1 to 2 px by the freeze left, along
## the launch snapped to 8 ways, turned every 2 frames of his own freeze counter, and still on the last frozen frame.
func vibration(f: Fighter) -> Vector2:
	if not VIBRATE_ON or f.hitlag <= 1:
		return Vector2.ZERO
	var dir: Vector2 = OCT[posmod(f.kb_angle + 2250, 36000) / 4500]
	if VIBRATE_BY_GROUND:
		dir = Vector2.RIGHT if f.ground >= 0 else Vector2.DOWN
	var n: int = f.hitlag + finish_hold  # the sim's hold freezes his hitlag: the tremble runs on through it
	return dir * (1 if finish_hold > 0 else clampi(f.hitlag / 8, 1, 2)) * (1.0 if (n >> 1) & 1 else -1.0)


## The fighter's blade ramp, for his sparks' sheets. shortcut: from his name as his sounds are, until the fighters'
## json carries `blade` (stream VC).
func _blade(i: int) -> String:
	return "bronze" if _kind(i) == "gladiator" else "steel"


## A hit's (or a throw's) sounds, its spark by tier, its shake and, behind a heavy launch, its smoke.
func _hit(e: Dictionary, at: Vector2, fighters: Array) -> void:
	if StatusCues.on_armour(e, fighters):  # it does not move him: a mark and a sound of its own
		status.armour_hit(e, at)
		return
	var kb: int = int(e.kb)
	var who: int = int(e.get("attacker", -1))
	var drop := 6.0 if int(e.damage) == 0 else 0.0
	var truce := e.has("move") and _truce(who, fighters)
	if truce:
		for s: Array in TRUCE_SOUNDS:
			_play(s[0], s[1], who, at, s[2])
		if Sfx.KO_HYPE and finish_hold > 0:
			_play("ko_hit", Sfx.KO_DB.ko_hit, who, at)
	var bare := false
	if not truce and e.has("move"):  # a sword: a quiet second swish, then the bronze or the steel. No fist.
		var by: Fighter = fighters[who] if who >= 0 and who < fighters.size() else null
		var slot := _slash_slot(int(e.move))
		var heavy := slot == "whiff_heavy"
		var did: String = _moves_of(e, who, by).names[int(e.move)] if by != null else ""
		var mv: Moves.Move = _moves_of(e, who, by).get_move(int(e.move)) if by != null else null
		bare = BARE.has("%s/%s" % [_kind(who), did])
		var own := not bare and _own_hit(e, "%s/%s" % [_kind(who), did], heavy, drop, at, (by.charge if mv != null and mv.led else by.state_frame) if by != null else 0)
		if not own:
			_play(slot, (-8.0 if heavy else -1.0) - drop, who, at)
			_play("hit_light" if bare else MATTER.get(_kind(who), "mat_steel"), (-4.0 if heavy else -4.5) - drop, who, at)
		if Sfx.KO_HYPE and finish_hold > 0:  # the finishing blow: the heavy impact, then the launch's whoosh after the hold
			_play("ko_hit", Sfx.KO_DB.ko_hit, who, at)
		for l: Array in [] if own else hit_sounds(kb, e.get("tags", PackedStringArray()) as PackedStringArray):  # the metal and the thump, by the blow's size
			var sound: String = l[0]
			if _kind(who) == "monk" and sound.begins_with("metal"):  # his staff is wood: a strong blow cracks where steel would ring
				if bare or sound == "metal_tick":
					continue
				sound = "wood_crack"
			if sound != slot:  # the heavy swish is there already
				_play(sound, float(l[1]) - drop, who, at, l[2])
	elif not truce:  # a throw's release: the body, under the throw's own sound
		_play("thump", -2.5 - drop, who, at)
	var t: int = int(e.get("target", -1))
	var g: Fighter = fighters[t] if t >= 0 and t < fighters.size() else null
	# `doomed` is stream VA's field: read by name, so this runs on a sim without it
	var level := tier(kb, int(e.damage), bool(e.get("tumble", false)), g != null and g.get(&"doomed") == 1)
	var step := size(kb, int(e.damage), int(e.get("hitlag", 0)), e.get("tags", PackedStringArray()) as PackedStringArray, level == 5)
	if truce and g != null and sheets.has("truce_hit"):
		_truce_hit(e, g, t, fighters[who])
		layers._trails.erase(t)  # its own wake follows
	else:
		var spray: bool = not layers.hit(e, at, fighters, step, level == 5 or finish_hold > 0)
		if not e.has("move") or who < 0 or who >= fighters.size() or not (moving.replaces("%s/%s" % [_kind(who), _moves_of(e, who, fighters[who]).names[int(e.move)]]) or moving.replaces(_kind(who) + "/hit")):  # his own drawn hit
			_spark(level, e, at, "dull" if bare or (e.has("move") and who >= 0 and who < fighters.size() and PAWS.has("%s/%s" % [_kind(who), _moves_of(e, who, fighters[who]).names[int(e.move)]])) else _metal(who, e), step, spray)
	moving.hit(e, at, fighters)
	var along := Vector2.from_angle(-deg_to_rad(int(e.get("angle", 0)) / 100.0))  # world angles go up, the screen's y down
	_shake(SHAKE_FINISH if finish_hold > 0 else SHAKES[level - 1], along, t)  # no event says finish: the sim's hold does
	if _trails.has(t) and (_trails[t].get("puffed", true) or layers._trails.has(t)):  # or the drawn trail of a new launch takes its place  # a lighter blow ends the smoke of the one before, not of a launch still to start
		_trails.erase(t)
	var dyn := sheets.has("trail_0") and not truce  # the Truce keeps its own mark and wake
	if SMOKE_ON and g != null and (truce or not layers.trails()) and LIVELY.has(_kind(who)) and (level >= 4 or (dyn and step >= TRAIL_FROM and bool(e.get("tumble", false)))):
		_trails[t] = {last = Vector2(g.x, g.y - Fighter.HEIGHT / 2) / Fighter.SUB, left = TRAIL_PUFFS[step] if dyn else _smoke(),
			who = who, key = _key, puffed = false, wake = "truce_wake" if truce else "launch_puff"}
		if dyn:
			_trails[t].step = step


## His own weapon's sound on a body, in place of the shared swish and metal; false without its files. It grows with the
## blow as hit_sounds() does: softer under a light one, hit_heavy and the thump from the third size, the music back a
## little under the biggest.
func _own_hit(e: Dictionary, key: String, heavy: bool, drop: float, at: Vector2, tick := 0) -> bool:
	var who := int(e.get("attacker", -1))
	if _own(who, "hit") == "":
		return false
	var tags: PackedStringArray = e.get("tags", PackedStringArray())
	var step := hit_step(int(e.kb), tags)
	var his: Variant = OWN_HITS.get(key + "/spirit" if tags.has("spirit") and OWN_HITS.has(key + "/spirit") else key, "hit_heavy" if step >= 2 or (heavy and int(e.damage) >= HEAVY_DAMAGE) else "hit")
	if his is Dictionary:
		his = his[his.keys().filter(func(from: int) -> bool: return from <= tick).max()]
	var own := _own(who, "snake_bite" if key == "ronin/dtilt" and tags.has("sweetspot") else String(his))
	if tags.has("spirit") and _own(who, moving.striker(who) + "_strike") != "":  # only his animal reached him
		own = _own(who, moving.striker(who) + "_strike")
	if own in ["", _own(who, "hit")] and (tags.has("sweetspot") or tags.has("late")) and _own(who, "ball") != "":  # the ball at the chain's end, not the blade
		own = _own(who, "ball")
	if tags.has("meteor") and _own(who, "spike") != "":
		own = _own(who, "spike")
	var pitch := METEOR_PITCH if tags.has("meteor") else 1.0
	_play(own if own != "" else _own(who, "hit"), (-4.0 if heavy else -4.5) - (1.0 if step == 0 else 0.0) - drop, who, at,
			pitch * (BLUNT_PITCH if BLUNT.has(key) else 1.0))
	if step >= 2 or tags.has("meteor"):
		_play("thump", (-3.0 if step == 3 else -9.0) - drop, who, at, pitch)
	if step == 3 and is_inside_tree():
		Music.dip()
	if step == 3 and _own(int(e.get("target", -1)), "hurt") != "":
		_play(_own(int(e.target), "hurt"), -2.0, int(e.target), at)
	return true


## Whether his blow is the Jarl's Truce at its last stage.
func _truce(who: int, fighters: Array) -> bool:
	return who >= 0 and who < fighters.size() and fighters[who].charge >= TRUCE_FULL and fighters[who].state == Fighter.State.SPECIAL \
			and _kind(who) == "huscarl" and _doing(fighters[who]) == "nspecial"


## It lands (the owner on the clip: "the neutral be looks amazing"; first: "others must not be disturbed"): the cut's own
## mark on the foe in place of a spark, dust at his feet and a shade behind the two, all of it only as long as their stop.
func _truce_hit(e: Dictionary, g: Fighter, t: int, by: Fighter) -> void:
	var feet := Vector2(g.x, g.y) / Fighter.SUB
	var lag: int = int(e.get("hitlag", 0))
	_sheet("truce_hit", feet - Vector2(0.0, 21.0), Color.WHITE, 0.0, by.facing)
	_fx[-1].victim = t
	_fx[-1].finish = finish_hold > 0
	_sync(t, 18, lag)
	# by height: a launched foe's `ground` is already -1
	if absi(g.y - by.y) <= 4 * Fighter.SUB and _sheet("truce_dust", feet, Color.WHITE, 0.0, by.facing):
		_sync(t, 40, lag)
	if not Transition.reduced and _sheet("truce_dark", (feet + Vector2(by.x, by.y) / Fighter.SUB) / 2.0 - Vector2(0.0, 20.0)):
		_sync(t, 12, lag)


## The newest shade, for the stage to draw behind everybody: [its texture, where in world px, how strong], or [].
func dark() -> Array:
	for k in range(_fx.size() - 1, -1, -1):
		var fx: Dictionary = _fx[k]
		if fx.kind == "truce_dark" and sheets.has("truce_dark"):
			var shown: float = minf((fx.age + 1) / 4.0, 1.0) if fx.age <= fx.hold else 1.0 - float(fx.age - fx.hold) / fx.tail
			return [sheets.truce_dark.tex, fx.at, 0.5 * shown * float(sheets.truce_dark.alpha) * (0.5 if _alive > 2 else 1.0)]
	return []


## A blow's size for its sound, 0 to 3 (HIT_KB); a sweet spot is one up.
static func hit_step(kb: int, tags: PackedStringArray) -> int:
	return mini(int(kb >= HIT_KB[0]) + int(kb >= HIT_KB[1]) + int(kb >= HIT_KB[2]) + int(tags.has("sweetspot")), 3)


## The sounds under a blow of knockback `kb`, [slot, dB, pitch] each: HIT_STEPS' metal (view/sfx.gd HIT_METAL), the low
## thump from the third size and under every meteor, the heavy swish under the biggest.
static func hit_sounds(kb: int, tags := PackedStringArray()) -> Array:
	var step := hit_step(kb, tags)
	var meteor: bool = tags.has("meteor")
	var pitch: float = float(HIT_STEPS[step][2]) * (METEOR_PITCH if meteor else 1.0)
	var out: Array = []
	if Sfx.HIT_METAL:
		out.append([HIT_STEPS[step][0], HIT_STEPS[step][1], pitch])
	if step >= 2 or meteor:
		out.append(["thump", 2.0 if step == 3 else 0.0, pitch])
	if step == 3:
		out.append(["whiff_heavy", -8.0, pitch])
	return out


## A stage's dust colour from its stage.json ("dust": "#rrggbb"); white with none or a bad one.
static func dust_of(info: Dictionary) -> Color:
	return Color.from_string(str(info.get("dust", "")), Color.WHITE)


## Puffs behind one launch.
static func _smoke() -> int:
	return PUFF_MAX * (2 if SMOKE_DENSE else 1)


## The spark of tier `level` at `at`, living `tail` frames past the victim's freeze; the tick lives its 8 frames.
## With the dynamic sheets: the weapon's mark at the blow's size step, in the row of its direction (mirrored when it
## sends him leftward, never turned), and over it what the blow knocks loose, thrown along it: more for a bigger blow,
## in the metal's colour, one of the sheet's variants. A blunt blow has the mark alone, and so has one whose loose bits
## are drawn by hand (`spray` false: view/fx_layers.gd).
func _spark(level: int, e: Dictionary, at: Vector2, metal := "dull", step := 0, spray := true) -> void:
	var who: int = int(e.get("attacker", -1))
	var t: int = int(e.get("target", -1))
	var angle: int = int(e.get("angle", 0))
	var flip: float = -1.0 if angle > 9000 and angle < 27000 else 1.0
	var crowd: bool = _alive >= 3
	var mark := "mark_%s_%d" % [metal, step if level > 1 else 0]
	if sheets.has(mark):
		var mine := _fx.filter(func(fx: Dictionary) -> bool: return t >= 0 and fx.get("victim", -1) == t and fx.has("mark"))
		var blows := {}
		for fx in mine:
			blows[fx.mark] = true
		if blows.size() >= MAX_SPARKS:  # the oldest blow's mark and spray go
			_fx = _fx.filter(func(fx: Dictionary) -> bool: return fx.get("mark", -1) != mine[0].mark or fx.get("victim", -1) != t)
		var id: int = _frame * 8 + maxi(who, 0)  # this blow's two layers
		var layers: Array = [[mark, Color(1, 1, 1, MARK_ALPHA[step if level > 1 else 0]), 0]]
		var amount: int = SPRAYS[step] if spray and level > 1 and SPRAY_TINTS.has(metal) else -1  # nothing flies off wood or a body
		if amount >= 0:
			amount = mini(amount, CROWD_SPRAY) if crowd else amount
			layers.append(["spray_%d" % amount, SPRAY_TINTS[metal], _variant(e, int(sheets.get("spray_%d" % amount, {}).get("vars", 1)))])
		for l: Array in layers:
			if not _sheet(l[0], at, l[1], 0.0, flip):
				continue
			var sh: Dictionary = sheets[l[0]]
			_fx[-1].merge({victim = t, mark = id, finish = finish_hold > 0, row = row(angle, int(sh.rows)) + int(l[2]) * int(sh.rows)})
			var tail: int = (int(sh.frames) - int(sh.hold_cell)) * int(sh.ticks)  # at its own drawn pace
			_sync(t if level > 1 else -1, mini(tail, CROWD_DYN_TAIL) if crowd else tail, int(e.get("hitlag", 0)))
		return
	var fx_name := _pick(SPARKS[level - 1], who)
	if fx_name == "":
		return
	var turn := 0.0
	if int(sheets[fx_name].rows) == 1:  # the old one-row sheets: turned along the launch as before
		turn = -deg_to_rad(angle / 100.0) - (PI if flip < 0.0 else 0.0)
		if sheets.has("hit_meteor") and (e.get("tags", PackedStringArray()) as PackedStringArray).has("meteor"):
			fx_name = "hit_meteor"
	var old := _fx.filter(func(fx: Dictionary) -> bool: return t >= 0 and fx.get("victim", -1) == t)
	if old.size() >= MAX_SPARKS:
		_fx.erase(old[0])
	_sheet(fx_name, at, Color.WHITE, turn, flip)
	_fx[-1].victim = t
	_fx[-1].row = row(angle, int(sheets[fx_name].rows))
	_fx[-1].finish = finish_hold > 0  # the finishing blow's: online the close-up may start a few ticks after it
	_sync(t if level > 1 else -1, TAILS[level - 1] if level == 1 or not crowd else CROWD_TAIL, int(e.get("hitlag", 0)))


## The first of `names` there is a sheet for, each as the attacker's blade's own render first; "" when none.
func _pick(names: Array, who: int) -> String:
	for n: String in names:
		for fx_name: String in [n + "_" + _blade(who), n]:
			if sheets.has(fx_name):
				return fx_name
	return ""


## Ties the effect just started to `target`'s freeze: it lives `tail` frames after it. `lag` is the event's own
## hitlag, only the pace of a spark that keeps moving (SPARK_HOLD off); the freeze itself is read from state.
func _sync(target: int, tail: int, lag: int) -> void:
	_fx[-1].merge({target = target, tail = tail, hold = 0, lag = lag, life = tail}, true)


## The sheet cell a freeze-synced effect shows: up to its hold cell in the freeze, the rest spread over its tail; all
## of it over the tail when there was no freeze (a throw, the tick).
func _cell(fx: Dictionary, s: Dictionary) -> int:
	var n: int = int(s.frames)
	var h: int = mini(int(s.hold_cell), n - 1)
	var age: int = int(fx.age)
	var k: int
	if int(fx.hold) == 0:
		k = age * n / int(fx.tail)
	elif age == int(fx.hold):  # in the freeze
		k = mini(age / int(s.ticks) if SPARK_HOLD else age * h / maxi(int(fx.lag), 1), h)
	else:
		k = h + (age - int(fx.hold)) * (n - h) / int(fx.tail)
	return mini(k, n - 1)


var slash_reads := 0  # slash.json files parsed: one a fighter
var _slash_at: Dictionary = {}  # "gladiator/jab1" -> the trail's first state_frame (art/fx/<fighter>/slash.json)


## The frame the drawn trail starts. A move with no sheet swings on frame 0.
func _slash_start(i: int, move_id: int) -> int:
	if move_id < 0 or move_id >= Moves.NAMES.size():  # a special's sounds are in CUES
		return 0
	var who := _kind(i)
	var key := "%s/%s" % [who, Moves.NAMES[move_id]]
	_read_slashes(who)
	return int(_slash_at.get(key, 0))


## Fighter `who`'s slash.json into _slash_at, once.
func _read_slashes(who: String) -> void:
	if _slash_at.has(who):
		return
	_slash_at[who] = 0
	slash_reads += 1
	var path := "res://art/fx/%s/slash.json" % who
	if FileAccess.file_exists(path):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary:
			for move: String in (data as Dictionary).slash:
				_slash_at["%s/%s" % [who, move]] = int((data as Dictionary).slash[move].start)


## Light swish, or the heavier one for a finisher, a smash, a dash attack, or a strong aerial.
func _slash_slot(move_id: int) -> String:
	if move_id >= 0 and move_id < Moves.NAMES.size() and HEAVY_SLASH.has(Moves.NAMES[move_id]):
		return "whiff_heavy"
	return "whiff_light"


## The burst every knockout ends with (view/ko_blast.gd), a few of its drops in player `who`'s colour, KoBlast.LIFE frames
## long. `at` outside the view, or on its edge: the blast is out there, and its blood sprays in over that edge. Inside
## (the finishing blow): the round burst there, along `aim`, or for ZERO on the spot itself.
func _t_ko_burst(at: Vector2, who: int, aim := Vector2.ZERO) -> void:
	var inward := KoBlast.inward(at, view)
	if not _sheet("ko_burst" if inward == Vector2.ZERO else "ko_edge", at, colours[who]):
		return
	_fx[-1].merge({blast = at, life = KoBlast.LIFE}, true)
	if inward != Vector2.ZERO:
		_fx[-1].inward = inward
	elif aim != Vector2.ZERO:
		_fx[-1].aim = aim
	_on_edge(_fx[-1])


## A KO burst in the camera's view, pointing along its aim or at the view's centre; one from outside on its edge of the view.
func _on_edge(fx: Dictionary) -> void:
	fx.at = (fx.blast as Vector2).clamp(view.position, view.end)
	if fx.has("inward"):  # never off the edge, however the camera moves
		var side: Vector2 = fx.inward
		fx.angle = side.angle()
		if side.x != 0.0:
			fx.at.x = view.position.x if side.x > 0.0 else view.end.x
		else:
			fx.at.y = view.position.y if side.y > 0.0 else view.end.y
		return
	fx.angle = (fx.aim as Vector2).angle() if fx.has("aim") else (view.get_center() - fx.at).angle()


## Decision 32: a KO burst points back into the stage, against the way he left (the event's dx, dy: screen y down),
## snapped to 8 ways; at under a px a frame (a walk-off, a fall) along the crossed blast line's inward normal.
## ZERO for an event without `line` (an old one): the burst then points at the view's centre.
static func ko_aim(e: Dictionary) -> Vector2:
	if not e.has("line") or e.line is String:  # "hp": out of stamina, no edge to aim from
		return Vector2.ZERO
	var d := Vector2(-int(e.get("dx", 0)), -int(e.get("dy", 0)))
	var inward: Vector2 = [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP][clampi(int(e.line), 0, 3)]  # Sim.Line's order
	if absi(int(d.x)) + absi(int(d.y)) < Fighter.SUB:
		d = inward
	var aim: Vector2 = OCT[posmod(roundi(-d.angle() / (PI / 4.0)), 8)]
	if aim.dot(inward) <= 0.0:  # along the edge (a fast fall drifting over a side line): the diagonal back in
		aim = aim + inward if aim.dot(inward) == 0.0 else inward
	return aim.normalized()


## Starts a drawn sheet with its anchor on `at`, turned by `angle` (radians) and mirrored when `flip` is −1.
## False when there is no such sheet: nothing is drawn. Over MAX_FX live effects, the oldest goes.
func _sheet(fx_name: String, at: Vector2, colour := Color.WHITE, angle := 0.0, flip := 1.0) -> bool:
	if not sheets.has(fx_name):
		return false
	var s: Dictionary = sheets[fx_name]
	if _fx.size() >= MAX_FX:
		var dust: int = _fx.find_custom(func(fx: Dictionary) -> bool: return fx.has("dust"))
		_fx.remove_at(maxi(dust, 0))
	_fx.append({kind = fx_name, at = at, age = 0, life = s.frames * s.ticks, colour = colour * dust_tint if DUSTY.has(fx_name) else colour,
		angle = angle, flip = flip, key = _key})
	return true


## A few small specks above `at`, already apart: a fast fall, a full thrust, a KO off the top.
func specks(at: Vector2, strength: float) -> bool:
	if not _sheet("truce_sparks", at, Color(1.0, 1.0, 1.0, strength), PI / 2.0):
		return false
	_fx[-1].age = 6
	return true


## Dust off the stage's floor: the old sheet's name (land_dust, dash_dust, footstool_puff) shown as the stage's own
## ground sheet in its colour, one of its variants by where and when; `hard` makes a landing the slam. On a stage
## with no ground named, or without the sheets, the old tan sheet itself. The effect keeps the old name as its kind.
func _floor(fx_name: String, at: Vector2, colour := Color.WHITE, angle := 0.0, flip := 1.0, hard := false) -> bool:
	var g: Array = GROUNDS.get(ground, [])
	var act: String = "slam" if hard and fx_name == "land_dust" else String(GROUND_ACTS.get(fx_name, ""))
	var drawn: String = "gnd_%s_%s" % [g[0], act] if not g.is_empty() else ""
	if act == "" or not sheets.has(drawn) or not sheets.has(fx_name):
		return _sheet(fx_name, at, colour, angle, flip)
	var tint: Color = g[1]
	_sheet(fx_name, at, Color(colour.r * tint.r, colour.g * tint.g, colour.b * tint.b, colour.a), angle, flip)
	var sh: Dictionary = sheets[drawn]
	_fx[-1].merge({sheet = drawn, life = int(sh.frames) * int(sh.ticks), row = posmod(int(at.x) + int(at.y) + _frame, int(sh.vars))}, true)
	return true


## A lively fighter's dust: from cell `first`, on a floor only, at most DUST_MAX of his at once.
func _puff(i: int, f: Fighter, ahead: float, fx_name: String, first := SOFT) -> void:
	if not LIVELY.has(_kind(i)) or _crowded() or f.ground < 0 or (stage != null and not stage.on_surface(f.ground, f.x + int(ahead) * f.facing * Fighter.SUB)):
		return
	var mine := _fx.filter(func(fx: Dictionary) -> bool: return fx.get("dust", -1) == i)
	if mine.size() >= DUST_MAX:
		_fx.erase(mine[0])
	# a soft puff on a named ground: the small push-off sheet from its start, not the landing's from its sixth cell
	var soft: bool = first > 0 and GROUNDS.has(ground) and sheets.has("gnd_%s_jump" % GROUNDS[ground][0])
	if _floor("footstool_puff" if soft and fx_name == "land_dust" else fx_name, Vector2(f.x, f.y) / Fighter.SUB + Vector2(ahead * f.facing, 0.0), Color(1, 1, 1, 0.7 if first > 0 else 1.0), 0.0, f.facing):
		_fx[-1].dust = i
		if first > 0 and not soft:
			_fx[-1].age = first * int(sheets[fx_name].ticks)
			_fx[-1].life = mini(int(_fx[-1].life), int(_fx[-1].age) + 20)


## True when every place is taken by what may not go for a lively fighter's dust: sparks, and everyone's dash and landing dust.
func _crowded() -> bool:
	return _fx.size() >= MAX_FX and not _fx.any(func(fx: Dictionary) -> bool: return fx.has("dust"))


## True if `key` was given within AGAIN frames before: a rollback's re-steps show the same thing a second time, perhaps a few
## frames off. Else it is noted as given now. frame -1: never.
func _again(key: Array, frame: int) -> bool:
	if frame < 0:
		return false
	if absi(frame - int(_given.get(key, -999))) < AGAIN:
		return true
	_given[key] = frame
	return false


## A foot of a lively fighter's run comes down (main.gd's run cycle).
func foot_down(i: int, f: Fighter) -> void:
	_puff(i, f, -BACK_FOOT, "dash_dust")
	_play_own("step", Sfx.quiet(_kind(i), "step"), i, f)


## A CUES row, or his own sound in its place (OWN_CUES).
func _own_cue(key: String, i: int, c: Array) -> Array:
	var his: Array = OWN_CUES.get(key, {}).get(c[1], [])
	if his.is_empty() or _own(i, his[0]) == "":
		return c
	return [c[0] - his[3], _own(i, his[0]), c[2] + his[1], his[2] * (c[3] if c.size() > 3 else 1.0)]


## Fighter i's own sound at his feet, if he has it.
func _play_own(slot: String, db: float, i: int, f: Fighter, frame := -1, cue := 0) -> void:
	if _own(i, slot) != "":
		_play_once(_own(i, slot), db, i, f, frame, cue)


## A spirit animal's sound at its place (MoveFx._voices), once, however often a rollback brings the tick back.
func beast(slot: String, i: int, at: Vector2) -> void:
	if _own(i, slot) != "" and not _again([slot, i], _frame):
		_play(_own(i, slot), 0.0, i, at)


## The thin mist at his ancestor's feet as that one comes or goes.
func mist(i: int, f: Fighter, frame := -1, ahead := 0.0) -> void:
	if f.ground >= 0 and not _crowded() and not _again(["mist", i], frame) and _sheet("mist_pale", Vector2(f.x, f.y) / Fighter.SUB + Vector2(ahead * f.facing, 0.0), Color.WHITE, 0.0, f.facing):
		_fx[-1].dust = i
		_play("jump", -14.0, i, _fx[-1].at)


## One small twinkle a fighter at a time, at a world point, or `off` view px from his ground point.
func _twinkle(i: int, at: Vector2, colour: Color) -> void:
	_fx = _fx.filter(func(fx: Dictionary) -> bool: return fx.get("gleam", -1) != i)
	if _sheet("shield_twinkle", at, colour):
		_fx[-1].gleam = i


func _gleam(i: int, f: Fighter, off: Vector2, colour: Color) -> void:
	_twinkle(i, Vector2(f.x, f.y) / Fighter.SUB + Vector2(off.x * f.facing, off.y) * ART, colour)


## The name of what he does, for KICKS and CUES: his move, his grab, his throw or his taunt; "" for none.
func _doing(f: Fighter) -> String:
	match f.state:
		Fighter.State.ATTACK, Fighter.State.AIR_ATTACK, Fighter.State.SPECIAL:
			return f._moves.names[f.move] if f.move >= 0 and f.move < f._moves.names.size() else ""
		Fighter.State.GRAB:
			return ["grab", "grab_dash", "grab_pivot"][clampi(f.grab_kind, 0, 2)]
		Fighter.State.THROW:
			return "throw_" + Moves.THROW_DIRS[clampi(f.grab_kind, 0, 3)]
		Fighter.State.TAUNT:
			return "taunt"
	return ""


## Whether his move has just reached frame `at`. Online a far player's press shows up to 8 frames late (Rollback): the
## frames it jumped over count too.
func _passed(at: int, from: int, f: Fighter) -> bool:
	return at > from and at <= f.state_frame and f.state_frame - at <= 8


## The frames a move's swishes start on, each the frame before a blow can hit: its first hitbox, each `rehit`, each
## hitbox after a gap. Third: the last frame that can hit.
func _blows(key: String, mv: Moves.Move) -> Array:
	if not _blow_at.has(key):
		var his := {}
		var ghosts := {}
		var last := -9
		var boxes := mv.hitboxes.duplicate()
		boxes.sort_custom(func(a: Moves.Hitbox, b: Moves.Hitbox) -> bool: return a.first < b.first)
		for h: Moves.Hitbox in boxes:
			if h.ghost:
				ghosts[h.first - 1] = true
				continue
			if h.tags.has("spirit"):
				continue  # his animal's: it has its own sounds
			if mv.seize_blows and h.first < mv.hitboxes[0].first:
				continue  # his body in the leap: the swish is the axe's
			if h.first > last + 1:
				his[h.first - 1] = true
			last = maxi(last, h.last)
		for at in mv.rehit:
			if not his.has(at):  # its own box starts the frame after: one swish
				his[at - 1] = true
		if FULL_BLOWS.has(key):
			his.clear()
			for at: int in FULL_BLOWS[key]:
				his[at - 1] = true
		_blow_at[key] = [his, ghosts, last]
	return _blow_at[key]


## His own swings, each with its loudest point on the frame its blow can hit; false without their files. Where the frames
## before the blow are too few, or a smash may be held in them, it starts later and as far into its take.
func _own_swings(key: String, from: int, i: int, f: Fighter, frame: int) -> bool:
	var slot := _slash_slot(f.move)
	var swing: Array = SWINGS.get(key, [slot, 4.0 if slot == "whiff_heavy" else 2.0])
	var kind := String(swing[0]).replace("whiff", "swing")
	if not kind.begins_with("swing") and _own(i, kind) == "":
		kind = slot.replace("whiff", "swing")
	if kind.begins_with("swing") and f.charge >= int(RINGS.get(key, RINGS.get(key.get_slice("/", 1), 9999))) and _own(i, "swing_big") != "":  # a swing with a name of its own stays
		kind = "swing_big"
	var own := _own(i, kind)
	if own == "":
		return false
	if OWN_ONLY.has(key) and f.state == Fighter.State.SPECIAL:  # his blows there have their own sounds
		if kind == "swing_big" and _passed(17, from, f):  # the full bear rings too: its blow at 24, less the lead
			_play_once(own, float(swing[1]), i, f, frame, 17)
		return true
	var mv: Moves.Move = f._moves.get_move(f.move)
	var blows := _blows(key, mv)
	for ghost in 2:
		for at: int in blows[ghost]:
			if at < 1:  # a landing's own blow: no swing before it
				continue
			var cut: String = swing[2].get(at + 1, kind) if swing.size() > 2 else kind
			if _own(i, cut) == "":
				cut = kind
			var start: int = maxi(at + 1 - SWING_LEAD[cut], 1)
			for wait: int in [mv.charge, mv.delay_at, mv.hold_at]:
				if wait <= at:
					start = maxi(start, wait + 1)
			if _passed(start, from, f) and (ghost == 0 or (f.ghost == 1 and f.hit_mask & Fighter.HIT_PLAYERS == 0)):  # his ancestor's own, if he missed
				_skip = (SWING_LEAD[cut] - (at + 1 - start)) / 60.0
				_play_once(_own(i, cut), 0.0 if ghost == 1 else float(swing[1]), i, f, frame, start, 0.76 if f.charge >= TRUCE_FULL and key == "huscarl/nspecial" else 1.0)
				if FULL_BLOWS.has(key) and FULL_BLOWS[key][at + 1] != "":
					_play_own(FULL_BLOWS[key][at + 1], float(swing[1]), i, f, frame, start)  # cut to the heavy swing's lead, so it starts as far in
				_skip = 0.0
				if at == blows[0].keys().min() and VOICED.has(f._moves.names[f.move]):
					_play_own("voice", -2.0, i, f, frame, start)
	return true


## His armour and clothes: before a heavy blow and after any.
func _own_gear(key: String, from: int, i: int, f: Fighter, frame: int) -> void:
	if HEAVY_SLASH.has(f._moves.names[f.move]) and _passed(1, from, f):
		_play_own("gear", 3.0, i, f, frame, 1)
	if _own(i, "gear") != "":
		var after: int = _blows(key, f._moves.get_move(f.move))[2] + 3
		if _passed(after, from, f):
			_play_once(_own(i, "gear"), -3.0, i, f, frame, after)
	if DRAWS.has(key) and _passed(2, from, f):
		_play_own("draw", -2.0, i, f, frame, 2)


## What a lively fighter adds to the shared dust: under his jump, his rolls and his moves, the gleams of a charge and of
## the coup he holds, and his thrown axe.
func _lively(i: int, f: Fighter, frame: int) -> void:
	const S := Fighter.State
	if f.state != _was[i] and not _again(["state", i, f.state], frame):
		match f.state:
			S.JUMPSQUAT:
				_puff(i, f, 0.0, "footstool_puff")
			S.ROLL_F, S.ROLL_B, S.GETUP_ROLL_F, S.GETUP_ROLL_B, S.SPOT_DODGE, S.LEDGE_ROLL:
				_puff(i, f, 0.0, "dash_dust")
			S.IDLE:
				if _was[i] in [S.ROLL_F, S.ROLL_B, S.GETUP_ROLL_F, S.GETUP_ROLL_B, S.LEDGE_ROLL, S.LEDGE_CLIMB]:
					_puff(i, f, 0.0, "dash_dust")
	var doing := _doing(f)
	var key := "%s/%s" % [_kind(i), doing]
	if doing != "" and not f.charging() and (f.state_frame != _was_f[i] or f.state != _was[i]):
		var from: int = _was_f[i] if f.state == _was[i] and f.move == _was_move[i] and f.state_frame > _was_f[i] else -1
		for k: Array in ([] if moving.replaces(key) else KICKS.get(key, [])):
			if _passed(k[0], from, f) and not _again([key, i, k[0], k[1]], frame):
				_puff(i, f, k[1], k[2], k[3])
		for c: Array in OWN_ONLY.get(key, []):
			if _passed(c[0], from, f) and (f.pet_home() or not String(c[1]).begins_with("monkey_")) and not (_kind(i) in ["ronin", "legionary", "immortal", "impi"] and _unheard(c[1], f)):
				_play_own(c[1], c[2], i, f, frame, c[0])
		for c: Array in CUES.get(key, []):
			if String(c[1]).begins_with("whiff") and _kind(i) == "knight" and _own(i, "swing_heavy") != "":
				continue  # _own_swings() has them
			c = _own_cue(key, i, c)
			if _passed(c[0], from, f):
				_play_once(c[1], c[2], i, f, frame, c[0], c[3] if c.size() > 3 else 1.0)
		if f.state in [S.ATTACK, S.AIR_ATTACK] and f.move >= 0 and f.move < Moves.NAMES.size():
			_own_gear(key, from, i, f, frame)
		if f.state in [S.ATTACK, S.AIR_ATTACK, S.SPECIAL] and not _own_swings(key, from, i, f, frame) and SWING_A_BLOW.has(_kind(i)):
			var blows := _blows(key, f._moves.get_move(f.move))
			var slot := _slash_slot(f.move)
			var swing: Array = SWINGS.get(key, [slot, 4.0 if slot == "whiff_heavy" else 2.0])
			for at: int in blows[0]:
				if _passed(at, from, f):
					_play_once(swing[0], swing[1], i, f, frame, at, 0.76 if f.charge >= TRUCE_FULL and key == "huscarl/nspecial" else 1.0)  # the loaded cut is lower
			for at: int in blows[1]:
				if _passed(at, from, f) and f.ghost == 1 and f.hit_mask & Fighter.HIT_PLAYERS == 0:  # his ancestor's own, if he missed
					_play_once(swing[0], 0.0, i, f, frame, at)
		if _kind(i) == "knight":
			_knight(i, f, doing, from, frame)
		if key == "celtic_champion/nspecial":
			_bear(i, f, from, frame)
	if key == "knight/sspecial_air" and f.state_frame == f._now().hold_at and f.charge >= THRUST_GLINT and f.charge < THRUST_GLINT + 8 and not _again([key, "glint", i], frame):
		var point := Vector2(f.x, f.y) / Fighter.SUB + Vector2(22.5 * f.facing, -42.0)  # a small gleam on the point: he is about full
		specks(point, 0.7)
		_play("metal_tick", -10.0, i, point, 1.3)
	if LOADS.has(key) and (f.ground >= 0 or _kind(i) in ["celtic_champion", "pirate", "immortal"]) and f.state_frame == f._now().hold_at:  # not once he has let go
		for at: int in LOADS[key]:
			if f.charge >= at and f.charge <= at + 8 and not _again(["load", i, at], frame):
				for s: Array in LOADS[key][at]:
					var c := _own_cue(key, i, [0, s[0], s[1], s[2]])
					_play(c[1], c[2], i, Vector2(f.x, f.y) / Fighter.SUB, c[3])
	if f.charging() and f.charge % GEAR_EVERY == 0:
		_play_own("gear", 0.0, i, f, frame)
	if not f.charging():  # the blow falls: its gleam does not hang where the blade was
		_fx = _fx.filter(func(fx: Dictionary) -> bool: return fx.get("charge", -1) != i)
	if f.charging() and GLEAMS.has(key) and f.charge % (12 if f.charge < f._t.charge_max * 2 / 3 else 8) == 1:
		_gleam(i, f, GLEAMS[key][f.charge / 8 % 2], PALE if f.ghost == 1 else STEEL)
		if not _fx.is_empty() and _fx[-1].get("gleam", -1) == i:
			_fx[-1].charge = i
	elif f.resting % 24 == 12 and f.state == Fighter.State.IDLE and OWED.has(_kind(i)):
		_gleam(i, f, OWED[_kind(i)][f.resting / 24 % 2], STEEL)
	elif f.coup > 0 and f.coup < Fighter.COUP_FRAMES and f.coup % (40 if f.coup > 60 else 15) == 0 and f.hitlag == 0:
		_gleam(i, f, COUP_AT, PALE)
	if _kind(i) == "shinobi":
		for at in FUSE_AT:
			if f.shot != 0 and f.shot_left > 0 and f.shot_age >= at and (_was_shot[i] < at or _was_shot[i] > f.shot_age) and _own(i, "fuse") != "" and not _again(["fuse", i, at], frame):
				_play(_own(i, "fuse"), 0.0, i, Vector2(f.shot_x, f.shot_y) / Fighter.SUB)
	elif _kind(i) == "medjay":
		_sun(i, f, key, frame)
	elif _kind(i) == "pirate":
		_monkey(i, f, frame)
	elif _kind(i) == "immortal":
		_monkey(i, f, frame)
		_hold_hum(i, f, key, 0.15 * f.charge / 60.0, frame)
	elif _kind(i) in ["jaguar", "ronin"]:
		_hold_hum(i, f, key, 0.25 * f.charge / 60.0, frame)  # he growls higher as he coils, the held edge rings higher
	elif _kind(i) == "legionary":
		_legion(i, f, key, frame)
	elif _kind(i) == "impi":
		_impi(i, f, key, frame)
	elif f.shot != 0 and f.shot_left > 0 and f.shot_age != _was_shot[i]:
		var axe := Vector2(f.shot_x, f.shot_y) / Fighter.SUB
		var was: int = _was_shot[i] if _was_shot[i] < f.shot_age else 0
		if f.shot_age - was > 8:  # not a rollback's jump: he was not looked at before
			was = f.shot_age - 1
		var turn: int = ceili(float(f.shot_age) / AXE_TURN)
		if Array(AXE_BITES).any(func(at: int) -> bool: return at > was and at <= f.shot_age):
			_twinkle(i, axe + Vector2(6.0 * f.shot_dir, 0.0), STEEL)
		if turn > ceili(float(was) / AXE_TURN) and not _again(["whirr", i, turn], frame):
			_play("whiff_light", -8.0, i, axe)


## The Medjay's held sounds: the sun he gathers, higher as his bar fills, and his scarab, higher as it climbs; the slow beat of the
## sun's power, twice as fast in its last two seconds; and his fist running out as sand.
func _sun(i: int, f: Fighter, key: String, frame: int) -> void:
	_hold_hum(i, f, key, 0.5 * f.sun_bar() / Fighter.SUN_FULL if key == "medjay/nspecial" else 0.2 * clampf(-f.vy / 600.0, 0.0, 1.0), frame)
	if f.powered():
		var every := 30 if f.sun_bar() <= 120 else 60
		if f.sun_bar() % every == 0 and f.sun_bar() > 0 and f.hitlag == 0 and not _again(["beat", i], frame):
			_play(_own(i, "sun_beat"), 0.0, i, Vector2(f.x, f.y) / Fighter.SUB)
	if f.shot != 0 and f._moves.names[f.shot] == "fist" and f.shot_age >= FIST_FALLS and f.shot_age <= FIST_FALLS + 8 and (_was_shot[i] < FIST_FALLS or _was_shot[i] > f.shot_age) \
			and not _again(["fist", i], frame):
		_play(_own(i, "sand_fall"), 0.0, i, Vector2(f.shot_x, f.shot_y) / Fighter.SUB)


## The Legionary's held sounds: the wheel and the horse (HUMS), his comrades' steps under their shields and the javelin in the air.
func _legion(i: int, f: Fighter, key: String, frame: int) -> void:
	_hold_hum(i, f, key, 0.0, frame)
	if key == "legionary/dspecial" and f.vx != 0 and f.charge % MARCH_STEP == 1 and _own(i, "shields_march") != "" and not _again(["march", i], frame):
		_play(_own(i, "shields_march"), 0.0, i, Vector2(f.x, f.y) / Fighter.SUB)
	if f.shot != 0 and f.shot_left > 0 and f._moves.names[f.shot] == "pilum" and f.shot_age % PILUM_EVERY == 1 and _own(i, "pilum_fly") != "" and not _again(["fly", i], frame):
		_play(_own(i, "pilum_fly"), 0.0, i, Vector2(f.shot_x, f.shot_y) / Fighter.SUB)


## The Impi's held sounds: his feet as he runs, his spear in the air, and the small ones his ghost warriors throw with it.
func _impi(i: int, f: Fighter, key: String, frame: int) -> void:
	_hold_hum(i, f, key, 0.0, frame)
	if f.shot == 0 or f.shot_left <= 0 or f._moves.names[f.shot] != "isijula" or f.shot_age % PILUM_EVERY != 1 or _again(["fly", i], frame):
		return
	var at := Vector2(f.shot_x, f.shot_y) / Fighter.SUB
	_play_own_at("spear_fly_burning" if f.pet_charge() >= Fighter.PET_FULL else "spear_fly", i, at)
	if f.shot_age == 1 and Horns.out(f) > 0:
		_play_own_at("ghost_spears", i, at)


func _play_own_at(slot: String, i: int, at: Vector2) -> void:
	if _own(i, slot) != "":
		_play(_own(i, slot), 0.0, i, at)


## His spear or javelin, upright in the ground.
func _sticks(i: int) -> String:
	return "spear_stick" if _kind(i) == "impi" else "pilum_stick"


## The monkey he threw, or the hunting beast he let go: what it does where it is (PET_SOUNDS), and its feet on the way home.
func _monkey(i: int, f: Fighter, frame: int) -> void:
	if f.shot == 0 or f.shot_left <= 0 or f.shot_age == _was_shot[i]:
		return
	var way: String = f._moves.names[f.shot]
	var at := Vector2(f.shot_x, f.shot_y) / Fighter.SUB
	var turns: int = f.hook_y / (Fighter.PET_BITS + 1) if way == "monkey_on" else 0  # scratches of a charged one, over again at the same age
	var was: int = _was_shot[i] if _was_shot[i] < f.shot_age else f.shot_age - 1 if turns > 0 else -1
	for c: Array in PET_SOUNDS.get(way, []):
		if c[0] > was and c[0] <= f.shot_age and f.shot_age - c[0] <= 8 and _own(i, c[1]) != "" and not _again([way, i, c[0], turns], frame):
			_play(_own(i, c[1]), c[2], i, at)
	var ran: int = f.shot_age - f._moves.get_move(f.shot).runs.x
	if way == "monkey_home" and ran >= 0 and ran % MONKEY_STEP == 0 and _own(i, "monkey_feet") != "" and not _again([way, i, ran], frame):
		_play(_own(i, "monkey_feet"), 0.0, i, at)


## The flames on each foe he set alight, held as long as they burn.
func _burning(i: int, f: Fighter, fighters: Array, frame: int) -> void:
	for t in fighters.size():
		if f.wet(t) < 0 and frame >= 0 and _own(i, "rum_burn") != "" and absi(frame - int(_given.get(["burn", i, t], -999))) >= BURN_EVERY:
			_given[["burn", i, t]] = frame
			_play(_own(i, "rum_burn"), 0.0, i, Vector2(fighters[t].x, fighters[t].y - Fighter.HEIGHT / 2) / Fighter.SUB)


## His sounds that wait on what happens: the Immortal's blade whips louder from a long hold; the Impi's: no herd that never came; the Ronin's: no beam from a short hold, no sliding feet in the air, no last cut of a dash that met someone at once.
static func _unheard(slot: String, f: Fighter) -> bool:
	if f.state == Fighter.State.SPECIAL and f._moves.names[f.move] == "nspecial" and f._now().shot >= 0 and f._moves.get_move(f._now().shot).skewer >= 0:  # the Legionary's javelin and the Impi's spear, thrown at once or gathered in full
		return slot in ["pilum_throw_full", "voice", "spear_throw_full", "run_up", "foot_stamp"] and f.charge < f._now().hold_max or slot in ["pilum_throw", "throw", "spear_throw"] and f.charge >= f._now().hold_max
	if slot in ["whip_tap", "whip_full"]:
		return (slot == "whip_full") != (f.charge >= WHIP_FULL)
	if slot in ["herd_on", "buffalo_bellow"] and f.state == Fighter.State.SPECIAL and f._now().led:
		return f.charge == 0
	return slot == "beam" and f.charge < f._now().shot_held or slot == "skid" and f.ground < 0 or slot == "swing_heavy" and f.state == Fighter.State.SPECIAL and f._now().meet_go > 0 and f.state_frame >= f._now().meet_go


## A held sound of his (HUMS), its next take when it is due, `up` higher than cut.
func _hold_hum(i: int, f: Fighter, key: String, up: float, frame: int) -> void:
	var hum: Array = HUMS.get(key, [])
	if not hum.is_empty() and frame >= 0 and f.hitlag == 0 and f.state_frame >= hum[0] and f.state_frame <= hum[1] \
			and absi(frame - int(_given.get(["hum", i], -999))) >= hum[2]:
		_given[["hum", i]] = frame
		_play(_own(i, hum[3]), hum[4], i, Vector2(f.x, f.y) / Fighter.SUB, 1.0 + up)


## The heat trail over his neutral special's fall, by how long he held it.
static func burn_trail(charge: int) -> String:
	for at: int in BURN_TRAILS:
		if charge >= at:
			return BURN_TRAILS[at]
	return ""


## The step of the Highlander's ghost bear by how long he held it, 0 to 3, and what is drawn of it: "" is the tap's.
static func bear_step(charge: int) -> int:
	return 3 if charge >= BURN_STEPS[2] else 2 if charge >= BURN_STEPS[1] else 1 if charge >= BURN_STEPS[0] else 0


static func bear_trail(anim: String, f: Fighter, stage: Stage = null) -> String:
	var step := bear_step(f.charge)
	if anim == "nspecial_hold":
		return "nspecial_hold_%d" % step if step >= 2 else ""
	if anim != "nspecial" or step == 0:
		return ""
	var floor_ahead: bool = f.ground >= 0 and (stage == null or stage.on_surface(f.ground, f.x + 48 * f.facing * Fighter.SUB))  # as its boxes' "floor"
	return "nspecial_%d%s" % [step, "_air" if step == 3 and not floor_ahead else ""]  # no wisps along a floor that is not there


## Its full charge comes down on both paws: the floor's thud, deep, and a short shake.
func _bear(i: int, f: Fighter, from: int, frame: int) -> void:
	if f.charge < BURN_STEPS[2] or f.ground < 0 or not _passed(BEAR_DOWN, from, f) \
			or (stage != null and not stage.on_surface(f.ground, f.x + 38 * f.facing * Fighter.SUB)) or _again(["bear", i], frame):
		return
	var feet := Vector2(f.x + 38 * f.facing * Fighter.SUB, f.y) / Fighter.SUB
	_shake([1, 3, 10], Vector2.DOWN, -1)
	_play(_own(i, "pin_down") if _own(i, "pin_down") != "" else "thump", 2.0, i, feet, 0.8)


## The Knight's specials: the crack and the small fire where the burning sword meets the floor, the steel ribbon that hangs
## in the air where his climb went by, and the broken ground under his slam and his landing.
func _knight(i: int, f: Fighter, doing: String, from: int, frame: int) -> void:
	var feet := Vector2(f.x, f.y) / Fighter.SUB
	if doing == "uspecial":
		for k in CORK_PIECES:
			if _passed(16 + k * CORK_EVERY, from, f) and not _again([doing, i, k], frame):
				if _sheet("kn_cork", feet - Vector2(0, CORK_UP), Color.WHITE, 0.0, f.facing):
					_fx[-1].row = k
				layers.piece("KNB", feet, k, f.facing)
		return
	if doing == "nspecial" and f.charge >= BURN_STEPS[1] and _own(i, "fire") != "" and _passed(BURN_DOWN, from, f) and not _again(["burn", i], frame):
		_play(_own(i, "fire"), -3.0 if f.charge < BURN_STEPS[2] else 0.0, i, feet, 1.25)  # the flames on the way down
	if SwordFire.CUTS.has(doing) and _own(i, "fire") != "" and _passed(SwordFire.CUTS[doing][2].keys()[0], from, f) and not _again([doing, i, "fire"], frame):
		_play(_own(i, "fire"), -15.0 + 1.5 * SwordFire.CUTS[doing][0], i, feet, 1.7)  # light flames: far under the burning sword's
	var ahead: float = BURN_AT if doing == "nspecial" else (35.0 if doing == "cleave_land" else 0.0)
	if not doing in ["nspecial", "cleave_land", "crash"] or not _passed(BURN_FLOOR if doing == "nspecial" else 0, from, f) or f.ground < 0 \
			or (stage != null and not stage.on_surface(f.ground, f.x + int(ahead) * f.facing * Fighter.SUB)) or _again([doing, i], frame):
		return
	feet.x += ahead * f.facing
	if doing != "nspecial":
		if _sheet("kn_slam", feet, Color.WHITE, 0.0, f.facing) and doing == "cleave_land":
			_fx[-1].age = 4 * int(sheets.kn_slam.ticks)
		return
	var step: int = Array(BURN_STEPS).filter(func(at: int) -> bool: return f.charge >= at).size()
	_sheet("kn_crack_%d" % step, feet, Color.WHITE, 0.0, f.facing)
	_shake([mini(step, 1), step, 6 + 2 * step], Vector2.DOWN, -1)  # the fire itself: view/sword_fire.gd
	_play(_own(i, "slam") if _own(i, "slam") != "" else "thump", -2.0 + 2.0 * step, i, feet, 1.0 - 0.07 * step)  # heavier by step
	if step >= 1 and _own(i, "fire") != "":  # the red steel hisses on the floor, the flames of the blade burst on it
		_play(_own(i, "fire"), [-9.0, 0.0, 3.0][step - 1], i, feet, [1.5, 1.0, 0.85][step - 1])
	if step >= 2 and _own(i, "slam") != "":  # and under them the ground
		_play("thump", -4.0 + 3.0 * (step - 2), i, feet, 0.7)


## Dust, the fast-fall glint and the ledge catch for changes the sim sends no event for: behind the back foot when a dash
## starts moving (a re-dash too) or a skid starts, and on the ledge's corner once a grab's hand is on it. A landing's dust
## comes from the sim's keyed "land" event, so a rollback's re-step can add it or take it back.
func _dust(fighters: Array, frame := -1) -> void:
	if _was.size() != fighters.size():
		_was.resize(fighters.size())
		_was_f.resize(fighters.size())
		_was_ff.resize(fighters.size())
		_was_vy.resize(fighters.size())
		_was_move.resize(fighters.size())
		_was_shot.resize(fighters.size())
		for i in fighters.size():
			_was[i] = fighters[i].state
			_was_f[i] = fighters[i].state_frame
			_was_ff[i] = fighters[i].fast_fall
			_was_move[i] = fighters[i].move
			_was_shot[i] = fighters[i].shot_age
	for i in fighters.size():
		var f: Fighter = fighters[i]
		if f.state != _was[i] or (f.state == Fighter.State.DASH and f.state_frame < _was_f[i]):
			var feet := Vector2(f.x, f.y) / Fighter.SUB
			match f.state:
				Fighter.State.LANDING when _was[i] in [Fighter.State.AIR_ATTACK, Fighter.State.SPECIAL] and _was_move[i] >= 0:
					var out_of: String = LAND_SOUNDS.get("%s/%s" % [_kind(i), f._moves.names[_was_move[i]]], "")
					if out_of != "":
						_play_own(out_of, 0.0, i, f, frame)
				Fighter.State.DASH, Fighter.State.SKID:  # a dash back stands still in TURN_DASH, then moves in DASH
					_floor("dash_dust", feet - Vector2(BACK_FOOT * f.facing, 0.0), Color.WHITE, 0.0, f.facing)
		if (f.state == Fighter.State.ATTACK or f.state == Fighter.State.AIR_ATTACK) and not f.charging() \
				and not SWING_A_BLOW.has(_kind(i)) and f.state_frame == _slash_start(i, f.move):
			var slot := _slash_slot(f.move)
			if _own(i, slot.replace("whiff", "swing")) == "":  # else _own_swings()
				_play_once(slot, 4.0 if slot == "whiff_heavy" else 2.0, i, f, frame)  # with the trail, not as the attack is chosen
		if f.state == Fighter.State.ATTACK and f.move >= 0 and f.ground >= 0 and f.state_frame != _was_f[i]:
			var down: Array = BLADE_DOWN.get("%s/%s" % [_kind(i), f._moves.names[f.move]], [])
			if not down.is_empty() and f.state_frame == down[0] and (stage == null or stage.on_surface(f.ground, f.x + down[1] * f.facing * Fighter.SUB)):
				_floor("land_dust", Vector2(f.x, f.y) / Fighter.SUB + Vector2(down[1] * f.facing, 0.0))
				_play_own("slam", -5.0, i, f, frame, down[0])
		if f.state == Fighter.State.LEDGE_HANG and f.state_frame >= 1 and (_was[i] != Fighter.State.LEDGE_HANG or _was_f[i] < 1):
			# state_frame 1 ends the snap with the hand home: Ultimate's catch effect is on its frame 2 (MVP §11)
			_sheet("ledge_catch", Vector2(f.x + f.facing * Fighter.HANG_X, f.y - Fighter.HANG_Y) / Fighter.SUB)
		if f.fast_fall == 1 and _was_ff[i] == 0:  # the sign that a fast fall starts; it stays where he was
			var glint_at := Vector2(f.x, f.y) / Fighter.SUB - Vector2(0.0, GLINT_UP)
			specks(glint_at, 0.8)
		if _trails.has(i) and f.hitlag == 0:  # the launch smoke: only once his body moves
			var tr: Dictionary = _trails[i]
			var body := Vector2(f.x, f.y - Fighter.HEIGHT / 2) / Fighter.SUB
			var dyn: bool = tr.has("step") and sheets.has("trail_0")
			# it stops the moment he can act: stun over or cancelled, landed, caught a ledge, hit again or KO'd
			if f.state != Fighter.State.TUMBLE or f.stun <= 0 or f.launched != 1 or f.kb_speed <= 0 or tr.left <= 0:
				_trails.erase(i)
			elif dyn:
				# by his speed now: big puffs far apart while he flies fast, small close ones as he slows
				var v: float = float(f.kb_speed) / Fighter.SUB
				var puff: int = 2 if v >= TRAIL_FAST else (1 if v >= TRAIL_SLOW else 0)
				if body.distance_to(tr.last) >= TRAIL_GAPS[puff]:
					tr.last = body
					tr.left -= 1
					tr.puffed = true
					if _sheet("trail_%d" % puff, body):
						_fx[-1].merge({key = tr.key, row = posmod(int(tr.left) + i, int(sheets["trail_%d" % puff].vars))}, true)
			elif body.distance_to(tr.last) >= PUFF_EVERY / (2.0 if SMOKE_DENSE else 1.0):
				tr.last = body
				tr.left -= 1
				tr.puffed = true
				if _sheet(_pick([tr.wake], tr.who) if SMOKE_DENSE else tr.wake, body):
					_fx[-1].key = tr.key  # a wrong guess's young puffs go with its spark
		if Sfx.FIGHTERS.has(_kind(i)):
			_lively(i, f, frame)
			if f._moves.soaks:
				_burning(i, f, fighters, frame)
		_was_move[i] = f.move
		_was_shot[i] = f.shot_age
		_was[i] = f.state
		_was_f[i] = f.state_frame
		_was_ff[i] = f.fast_fall
		_was_vy[i] = f.vy


## A state's sound, once for fighter i entering it on a given sim frame: online a rollback re-steps the frames and
## can show him entering it again (the events are kept to once by net/rollback.gd take_events). frame -1: always.
func _play_once(slot: String, db: float, i: int, f: Fighter, frame: int, cue := 0, pitch := 1.0) -> void:
	if frame >= 0:
		var key := [slot, i, frame - f.state_frame + cue]
		if _heard.has(key):
			return
		_heard[key] = true
		if _heard.size() > 256:  # only frames a rollback can still reach need remembering
			for k: Array in _heard.keys():
				if k[2] < frame - 120:
					_heard.erase(k)
	_play(slot, db, i, Vector2(f.x, f.y) / Fighter.SUB, pitch)


## A shake for the hit on `target`: `spec` is a SHAKES row, `dir` the launch. Its main part waits for his freeze to end.
func _t__shake(spec: Array, dir: Vector2, target: int) -> void:
	if int(spec[0]) > 0 or int(spec[2]) > 0:
		_shakes.append({dir = dir, kick = int(spec[0]), px = int(spec[1]), total = int(spec[2]), left = int(spec[2]),
			target = target, age = 0, key = _key})


## Online, the keys of events a rollback showed but did not make again: their spark, ripple, dust and shake go if under
## WITHDRAW_AGE frames old (older ones have been seen; taking them back would flicker), and a main shake or a smoke
## trail that has not started yet never does. Sounds are never cut.
func withdraw(keys: Array) -> void:
	if keys.is_empty():
		return
	feedback.withdraw(keys)
	moments.withdraw(keys)
	status.withdraw(keys)
	var keep := func(x: Dictionary) -> bool: return x.age >= WITHDRAW_AGE or x.key == null or not keys.has(x.key)
	_fx = _fx.filter(keep)
	_shakes = _shakes.filter(func(x: Dictionary) -> bool: return x.key == null or not keys.has(x.key) or (x.age >= WITHDRAW_AGE and x.left < x.total))
	for i: int in _trails.keys():
		if _trails[i].key != null and keys.has(_trails[i].key):
			_trails.erase(i)
	for i: int in shield_hits.keys():
		if not keep.call(shield_hits[i]):
			shield_hits.erase(i)
	layers.withdraw(keys)
	moving.withdraw(keys)
	queue_redraw()


## Paused or on a screen: no shake. True when there was one to drop, so the caller re-places the camera.
func calm() -> bool:
	var had: bool = not _shakes.is_empty()
	_shakes.clear()
	if had:
		queue_redraw()
	return had


func clear() -> void:
	feedback.clear()
	moments.clear()
	status.clear()
	_fx.clear()
	shield_hits.clear()
	shimmer.fill(0)
	_was.clear()
	_was_f.clear()
	_was_ff.clear()
	_was_vy.clear()
	_was_move.clear()
	_was_shot.clear()
	_given.clear()
	_heard.clear()  # a rematch restarts the sim frames: its first landing is not an old one
	_shakes.clear()
	_trails.clear()
	layers.clear()
	buried.clear()
	moving.clear()
	queue_redraw()


## A finishing spark is drawn at half while the close-up is on: the close-up doubles it, so it shows its usual size.
func spark_scale(fx: Dictionary) -> float:
	return 0.5 if finishing and fx.get("finish", false) else 1.0


func _t__draw() -> void:
	for fx in _fx:  # one cell of the sheet every `ticks` game frames, drawn at 1 art px a screen px
		var s: Dictionary = sheets.get(fx.get("sheet", fx.kind), {})
		if s.is_empty() or fx.kind == "truce_dark" or fx.has("blast"):  # a test took the sheet away; the stage draws the shade, KoBlast the burst
			continue
		var cell: Vector2 = s.cell
		var k: int = _cell(fx, s) if fx.has("tail") else mini(int(fx.age) / int(s.ticks), int(s.frames) - 1)
		var y: float = cell.y * int(fx.get("row", 0)) * (2 if s.under else 1)  # shortcut: the underlay rows are skipped, not drawn (decision 5 is open)
		draw_set_transform(fx.at, fx.angle, Vector2(ART * fx.flip, ART) * spark_scale(fx) * float(fx.get("scale", 1.0)))
		var src := Rect2(cell.x * k, y, cell.x, cell.y)
		if fx.has("edge"):  # the dark edge: the cell's shape in ink, a px out each way, under it
			for o: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				draw_texture_rect_region(s.tex, Rect2(o - s.anchor, cell), src, Color(Tempest.INK, DARK_EDGE))
		draw_texture_rect_region(s.tex, Rect2(-s.anchor, cell), src, Color(fx.colour, fx.colour.a * float(s.alpha)))
		draw_set_transform(Vector2.ZERO)


func step(events: Array[Dictionary], fighters: Array = [], frame := -1) -> Vector2:
	var _t0 := Time.get_ticks_usec()
	var _r: Vector2 = _t_step(events, fighters, frame)
	preload("res://view/_probe.gd").add("effects.step", Time.get_ticks_usec() - _t0)
	return _r


func _draw() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__draw()
	preload("res://view/_probe.gd").add("effects._draw", Time.get_ticks_usec() - _t0)


func _play(slot: String, db := 0.0, who := -1, at := Vector2.INF, pitch := 1.0) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__play(slot, db, who, at, pitch)
	preload("res://view/_probe.gd").add("effects._play", Time.get_ticks_usec() - _t0)


func _shake(spec: Array, dir: Vector2, target: int) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__shake(spec, dir, target)
	preload("res://view/_probe.gd").add("effects._shake", Time.get_ticks_usec() - _t0)


func ko_burst(at: Vector2, who: int, aim := Vector2.ZERO) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_ko_burst(at, who, aim)
	preload("res://view/_probe.gd").add("effects.ko_burst", Time.get_ticks_usec() - _t0)
