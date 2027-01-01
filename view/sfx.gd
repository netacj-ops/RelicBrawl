class_name Sfx
extends Node
## The fight's sounds (fable-refine; the owner: "find much better sounds and make then dynamicly added"). Each slot has
## 3-5 recorded takes, art/sfx/<slot>_<k>.wav (CC0, art/sfx/SOURCES.md, made by tools/art/sfx/pick_sfx.py). A play
## picks the take, a pitch and a level from a hash of the sim frame, the fighter and the slot, and never the take that
## fighter last had, so online peers hear the same, and pans it by where it happens on screen.

const DIR := "res://art/sfx/"
const SLOTS := ["whiff_light", "whiff_heavy", "hit_light", "thump", "mat_steel", "mat_bronze", "mat_wood", "wood_crack", "clank", "parry",
		"shield_block", "shield_break", "ko", "body_fall", "jump", "land", "grab", "throw", "footstool",
		"metal_tick", "metal_ring", "shield_clank", "ko_hit", "ko_boom", "ko_boom_last", "ko_boom_game", "ko_crowd",
		"ko_crowd_last", "ko_crowd_game", "ko_horn", "ko_horn_game", "ko_chime", "ko_chime_game", "crowd_gasp"]
## The fighters' own sounds, art/sfx/own/<fighter>_<slot>_<k>.wav: their licence lets them be heard in the game but not handed
## on as files, so never in git. tools/art/sfx/own_sounds.sh puts them there for an export; without them everything sounds from
## the shared slots. A shared slot's name there (body_fall_0.wav) replaces that slot. Each slot, and the shared one whose RANK
## and CAP it takes ("": none).
const OWN_ON := true  # the switch: false, and the game sounds as before
const OWN_DIR := DIR + "own/"
const OWN := {"swing_light": "whiff_light", "swing_heavy": "whiff_heavy", "swing_big": "whiff_heavy", "hit": "", "hit_heavy": "", "gear": "jump", "step": "jump",
		"fire": "", "slam": "", "haft": "", "draw": "", "shield": "", "throw_spin": "", "chime": "", "push": "", "brothers_in": "jump", "brothers_step": "", "brothers_push": "", "brothers_hit": "", "hum": "", "voice": "", "hurt": "", "block": "",
		"jump": "jump", "land": "land", "body_fall": "body_fall", "hit_light": "", "grab": "", "throw": "",
		"chain": "", "chain_long": "", "ball": "", "stick": "", "pull": "", "toss": "whiff_light", "whirl": "", "fuse": "", "bounce": "land", "blast": "", "vanish": "", "appear": "",  # the Shinobi's
		"ko": "ko", "sand_rise": "", "sand_form": "", "sand_punch": "", "sand_hit": "", "sand_fall": "", "sand_whirl": "", "sand_slice": "", "sand_blast": "", "sand_spout": "", "sand_drill": "", "sand_land": "",  # the Medjay's
		"glow": "", "fire_throw": "", "fire_burst": "", "sun_hum": "jump", "sun_full": "", "sun_release": "", "sun_stop": "", "sun_lost": "", "sun_beat": "jump", "sun_end": "",
		"scarab_come": "", "scarab_buzz": "jump", "scarab_grab": "", "scarab_go": "", "wipe": "", "glint": "",
		"growl_low": "", "growl": "", "roar": "", "purr": "jump", "saw_call": "", "kick_hit": "", "shield_bash": "", "shield_rush": "", "sweep": "", "stomp": "", "boom_kick": "", "boom_hit": "", "clap_high": "", "clap_palm": "", "clap_low": "", "boom_floor": "", "club_slice": "", "club_slam": "", "eagle_cry": "", "eagle_dive": "", "rattle": "", "snake_whip": "", "snake_bite": "", "snake_punch": "", "snake_slam": "", "snake_hiss": "", "paw": "", "paw_hit": "", "bound": "", "pad_land": "", "squeeze": "", "skid": "", "chain_throw": "", "monkeys": "", "chain_snag": "", "chain_yank": "", "climb": "", "chain_boom": "", "spring": "", "monkeys_off": "", "fall_rush": "", "slam_wave": "", "spirit": "", "pet": "", "prowl": "jump",  # the Jaguar's
		"lunge": "", "bear_growl": "", "bear_swipe": "", "bear_run": "", "bear_hit": "", "wolf_gather": "", "wolf_rush": "", "wolf_snap": "", "wolf_bite": "", "ghost_rise": "", "boom_1": "", "boom_2": "", "boom_3": "", "leap": "", "ankle_grab": "", "swing_over": "", "throw_down": "", "steel_catch": "", "pin_down": "", "stab": "", "blade_out": "", "ancestor": "", "blade_up": "", "wisp": "", "aura": "jump",  # the Highlander's
		"slice": "", "spike": "", "blade_floor": "", "monkey_screech": "", "monkey_scratch": "", "monkey_chatter": "", "monkey_yelp": "", "monkey_feet": "jump", "monkey_bounce": "", "monkey_catch": "", "monkey_ledge": "", "pistol_draw": "", "pistol_cock": "", "pistol_blast": "", "pistol_echo": "", "rum_throw": "", "rum_glass": "", "rum_splash": "", "rum_catch": "", "rum_burn": "jump", "plank_creak": "", "plank_spring": "", "plank_fade": "", "ship_creak": "", "ship_wave": "", "ship_crash": "", "laugh": "", "coins": "", "coins_down": "",  # Blackbeard's
		"headbutt": "", "head_bounce": "", "sheathe": "", "draw_cut": "", "beam": "", "dash_rush": "", "dash_up": "", "plunge": "", "snake_rise": "", "edge_hum": "jump",  # the Ronin's
		"bend": "jump", "caracal": "", "caracal_clap": "", "clay_cut": "whiff_heavy", "clay_land": "", "cloak": "jump", "cloak_wrap": "jump", "crescent": "whiff_heavy", "dagger_draw": "", "dagger_knock": "", "falcon_cry": "", "falcon_rake": "", "falcon_stoop": "", "falcon_wings": "", "hang": "", "hook": "", "hook_sweep": "whiff_heavy", "horse_call": "", "horse_down": "", "horse_run": "", "hound_bite": "", "hound_growl": "", "hound_run": "", "lid": "", "lion_bite": "", "lion_breath": "", "lion_roar": "", "lion_step": "", "moon_cut": "whiff_heavy", "pommel": "", "ram": "", "reed_cut": "whiff_heavy", "rest": "jump", "rim": "", "rim_stroke": "jump", "rim_swing": "whiff_heavy", "shears": "whiff_heavy", "shield_open": "", "shield_plant": "", "shield_set": "jump", "shield_spin": "", "shot_back": "", "shove": "", "stud": "jump", "unbroken": "", "vault": "", "whip_full": "whiff_heavy", "whip_tap": "whiff_heavy",  # the Immortal's
		"stroke_level": "whiff_heavy", "stroke_up": "whiff_heavy", "stroke_down": "whiff_heavy", "stroke_last": "whiff_heavy", "sword_throw": "whiff_heavy", "sword_spin": "", "leg_fall": "", "ring_wheel": "", "blade_skim": "", "dragon_wind": "", "bird_wings": "", "snake_slide": "", "kick": "", "ring_blow": "", "sword_catch": "", "leg_land": "", "pull_out": "", "tiger_bite": "", "drum": "", "tortoise": "", "fall_land": "", "tiger_growl": "", "tiger_roar": "", "dragon_call": "", "bird_cry": "", "jingle": "jump", "qi": "jump", "stance": "jump",  # the Vanguard's
		"boar_gore": "", "boar_run": "", "boar_snort": "", "boss_punch": "", "brow": "", "bull_breath": "", "bull_roar": "", "bull_seize": "", "bull_slam": "", "bull_step": "", "caltrops_land": "", "caltrops_step": "", "caltrops_throw": "", "comrades": "", "eagle_wings": "", "edge_slam": "", "heave": "", "horse_gallop": "jump", "horse_mount": "", "horse_trample": "", "pilum_draw": "", "pilum_fling": "", "pilum_fly": "jump", "pilum_hit": "", "pilum_ready": "jump", "pilum_stick": "", "pilum_throw": "whiff_heavy", "pilum_throw_full": "whiff_heavy", "rim_hook": "", "shield_scrape": "", "shield_swing": "whiff_heavy", "shields_break": "", "shields_burst": "", "shields_lock": "", "shields_march": "jump", "shields_take": "", "stab_deep": "", "stamp": "", "standard_next": "", "standard_raise": "", "sword_beat": "", "testudo_drop": "", "testudo_land": "", "three_swords": "", "thrust": "whiff_heavy", "thrust_big": "whiff_heavy", "wedge": "", "wheel": "jump", "wheel_gather": "", "wheel_last": "", "wolf_howl": "", "wolf_run": "", "wolf_snarl": "",  # the Legionary's
		"buffalo_bellow": "", "buffalo_ram": "", "buffalo_rise": "", "buffalo_snort": "", "butt": "", "club_hit": "", "club_swing": "whiff_heavy", "dive": "", "dive_hit": "", "dive_land": "", "elephant_call": "", "elephant_foot": "", "feet_run": "jump", "foot_stamp": "", "foot_sweep": "", "ghost_gone": "", "ghost_run": "", "ghost_spears": "", "ghost_stab": "", "ghost_stand": "", "grass_rustle": "jump", "herd_1": "jump", "herd_2": "jump", "herd_3": "jump", "herd_leap": "", "herd_on": "", "herd_ram": "", "herd_ram_full": "", "hide_bash": "", "hide_beat": "", "hide_lid": "", "hide_set": "jump", "hide_slap": "", "hide_swing": "whiff_heavy", "horns_call": "", "horns_close": "", "kick_big": "", "kick_swing": "whiff_heavy", "leg_raise": "", "leopard_leap": "", "leopard_rake": "", "leopard_snarl": "", "run_up": "", "spear_fly": "jump", "spear_fly_burning": "jump", "spear_hit": "", "spear_hop": "jump", "spear_nail": "", "spear_stick": "", "spear_take": "", "spear_throw": "whiff_heavy", "spear_throw_full": "whiff_heavy", "stampede": "", "stick_chin": "", "stick_shin": "", "stick_sweep": "whiff_heavy", "stop_stamp": "", "thrust_long": "whiff_heavy", "toss_burst": "", "toss_horns": "", "wrench": "",  # the Impi's; his files impi_rush lie unused, "rush" is a KO's
		"hush": "ko_hit", "smack": "ko_hit", "squash": "ko_hit", "poosh": "ko_hit", "poosh_l": "ko_hit", "poosh_r": "ko_hit", "gush": "ko_hit", "gush_l": "ko_hit", "gush_r": "ko_hit", "wave": "ko_hit", "boom": "ko_hit", "weapon": "", "staff": "",  # the finishing blow's (view/finisher.gd): finish_hush ...
		"rip_blade_r": "ko_hit", "rip_blade_l": "ko_hit", "rip_blade_d": "ko_hit", "rip_axe_r": "ko_hit", "rip_axe_l": "ko_hit", "rip_axe_d": "ko_hit", "rip_crush_r": "ko_hit", "rip_crush_l": "ko_hit", "rip_crush_d": "ko_hit",
		"rip_short_r": "ko_hit", "rip_short_l": "ko_hit", "rip_short_d": "ko_hit",  # he tears: stereo, its way to the right, the left or down is in the file, so no pan and no web delay
		"splat": "land", "splat_l": "land", "splat_r": "land", "slap": "land", "slap_l": "land", "slap_r": "land", "click": "land", "click_l": "land", "click_r": "land",
		"drip": "land", "drip_l": "land", "drip_r": "land", "patter": "land", "patter_l": "land", "patter_r": "land", "drop": "", "drop_l": "", "drop_r": "",  # what lands; _l and _r: SIDED
		"rush": "ko_hit", "glass": "ko_hit", "splash": "ko_hit", "slide": "", "away": "ko_hit", "far": "ko_hit", "wha": "ko_hit", "bam": "ko_hit",  # a KO's at the screen and in the distance (view/ko_show.gd), Decisive Victory's: show_rush ...
		"wolf_come": "", "wolf_go": "", "wolf_strike": "", "boar_come": "", "boar_go": "", "boar_strike": "", "bull_come": "", "bull_go": "", "eagle_come": "", "eagle_go": "", "eagle_strike": "",  # a spirit animal's (MoveFx._voices): it gathers, goes, strikes
		"horse_come": "", "horse_go": "", "horse_strike": "", "wall_come": "", "wall_go": "", "wall_strike": "", "tortoise_come": "", "tortoise_go": "", "buffalo_come": "", "buffalo_go": "", "leopard_come": "", "leopard_go": "", "elephant_come": "", "elephant_go": "", "skull_come": "", "skull_go": "",
		"saker_come": "", "saker_go": "", "saker_strike": "", "hound_come": "", "hound_go": "", "hound_strike": "", "lion_come": "", "lion_go": "", "caracal_come": "", "caracal_go": "",
		"side": "", "up": "", "down": "", "free": ""}  # a throw's (view/effects.gd FLINGS): fling_side ...
## dB on the fighters' own takes, over the level they were cut to (the owner, 2026-12-23: "the swinging doesn't have a sound. It should
## have a sound"): swings and hits lay no louder than the music. The hits go up more, so every swing stays under its hit. {}: as before.
const OWN_DB := {"wolf_strike": 5.0, "boar_strike": 5.0, "eagle_strike": 5.0, "wall_strike": 5.0, "horse_strike": 5.0, "saker_strike": 5.0, "hound_strike": 5.0,
		"swing_light": 5.5, "swing_heavy": 4.0, "swing_big": 4.0, "toss": 5.0, "whirl": 4.0, "throw_spin": 3.0, "chain": 5.0, "chain_long": 5.0,
		"hit": 6.0, "hit_heavy": 5.0, "hit_light": 6.0, "ball": 5.0, "stick": 5.0, "haft": 5.0, "shield": 5.0, "grab": 6.0, "sand_hit": 5.0,
		"kick_hit": 5.0, "shield_bash": 5.0, "snake_bite": 5.0, "paw_hit": 5.0, "boom_hit": 5.0, "bear_hit": 5.0, "wolf_bite": 5.0, "stab": 5.0, "slice": 5.0, "spike": 5.0, "kick": 5.0, "tiger_bite": 5.0, "stab_deep": 5.0, "boss_punch": 5.0, "rim_hook": 5.0, "edge_slam": 5.0, "pilum_hit": 5.0, "pilum_fling": 5.0, "brow": 5.0, "boar_gore": 5.0, "horse_trample": 5.0, "bull_seize": 5.0, "bull_slam": 5.0, "rim": 5.0, "shove": 5.0, "pommel": 5.0, "hook": 5.0, "hound_bite": 5.0, "falcon_rake": 5.0, "lion_bite": 5.0, "caracal_clap": 5.0, "hide_slap": 5.0, "hide_bash": 5.0, "stick_shin": 5.0, "stick_chin": 5.0, "club_hit": 5.0, "kick_big": 5.0, "leopard_rake": 5.0, "elephant_foot": 5.0, "spear_hit": 5.0, "spear_nail": 5.0, "buffalo_ram": 5.0, "herd_ram": 5.0, "herd_ram_full": 5.0, "toss_horns": 5.0, "dive_hit": 5.0, "ghost_stab": 5.0, "horns_close": 5.0, "butt": 5.0}
## dB on a fighter's running steps, his jumps and his normal landing (the owner, 2026-12-23: "All the walk sounds should be quieter for
## every character.", "The walk and the jump sounds can be kind of quiet."): measured, so that every fighter's step, jump and landing is
## as loud as the next one's, about 9 dB (steps) and 6 dB (the others) under what they were. Without a fighter's row: QUIET_ANY.
const QUIET := {"gladiator": {"step": -7.5, "jump": -6.0, "land": -6.0}, "ronin": {"step": -12.0, "jump": -8.0, "land": -7.0}, "impi": {"step": -9.0, "jump": -8.5, "land": -5.0}, "legionary": {"step": -10.0, "jump": -9.0, "land": -8.0}, "immortal": {"step": -9.5, "jump": -8.5, "land": -6.5}, "han_vanguard": {"step": -9.5, "jump": -7.5, "land": -7.0},
		"knight": {"step": -4.5, "jump": -7.5, "land": -4.5}, "chief": {"step": 0.0, "jump": -4.0, "land": -0.5},
		"huscarl": {"step": -8.0, "jump": -5.5, "land": -4.0}, "monk": {"step": -7.5, "jump": -6.0, "land": -5.0},
		"shinobi": {"step": -8.5, "jump": -6.0, "land": -6.0}, "medjay": {"step": -4.5, "jump": -4.5, "land": -5.5},
		"jaguar": {"step": -2.5, "jump": -3.0, "land": -1.0}, "celtic_champion": {"step": -3.5, "jump": -7.5, "land": -2.5},
		"pirate": {"step": -3.5, "jump": -7.5, "land": -4.0}}
const QUIET_ANY := {"step": -8.0, "jump": -9.0}  # the shared landing is soft as it is
## Takes left out: the hard, bright or clanking ones among a fighter's steps, jumps and landings, by their attack and brightness.
const HARD := {"gladiator_step": [2], "gladiator_land": [2], "chief_step": [1, 2, 4], "chief_land": [1, 3], "shinobi_jump": [0, 2, 4]}
const SWISH := {"whiff_light": "swing_light", "whiff_heavy": "swing_heavy"}  # the shared swish anywhere else is his own too
const FIGHTERS: PackedStringArray = ["gladiator", "ronin", "knight", "chief", "huscarl", "monk", "shinobi", "medjay", "jaguar", "celtic_champion", "pirate", "han_vanguard", "legionary", "immortal", "impi"]
const TAKES := 5  # at most, a slot
const VOICES := 14  # sounds at once: a new one takes a free voice, else the oldest it outranks (a KO is 5 at once)
const RANK := {"finish_smack": 2, "ko": 2, "parry": 2, "jump": 0, "land": 0, "ko_hit": 2, "ko_boom": 2, "ko_boom_last": 2, "ko_boom_game": 2,
		"ko_crowd": 2, "ko_crowd_last": 2, "ko_crowd_game": 2, "ko_horn": 2, "ko_horn_game": 2, "ko_chime": 2,
		"ko_chime_game": 2}  # the rest are 1: a footstep never cuts a KO or a parry
const PITCH := 0.04  # ± a play's pitch
const GAIN_DB := -12.0  # the takes are full-scale, and a hit stacks the blow, the blade and a thump
const LEVEL_DB := 1.5  # ± a play's level
const PAN := 0.6  # how far left or right a sound at the screen's edge sits (1: one speaker only)
## The web's two paths (play audit #2): Stream goes through the engine's mixer and its bus panner, 40-85 ms late;
## Sample goes straight to the browser's audio, as the menu clicks do, but skips bus effects, so it has no pan.
## A sound this near the middle plays as a Sample there; a panned one keeps Stream.
const WEB_CENTRE := 0.15  # |pan|: a fighter within a quarter of the screen of its middle
## The finishing blow's burst and landings have takes of their own for either side, panned in the file: on the web they play as a Sample
## too, on the picture's frame. The blow itself stays in the middle there: on the picture's frame matters more.
const SIDED: PackedStringArray = ["finish_splat", "finish_slap", "finish_click", "finish_drip", "finish_drop", "finish_poosh", "finish_gush", "finish_patter"]
const PROMPT: PackedStringArray = ["finish_smack"]
## Voice caps (play audit #8: up to 7 starts a frame with 4 players, and the owner wants subtle): a slot plays once a
## sim frame whoever it is for, these slots hold at most this many voices, and past FRAME_MAX starts in one frame
## only a KO or a parry still starts.
const CAP := {"whiff_light": 2, "whiff_heavy": 2, "jump": 2, "land": 2, "body_fall": 2, "thump": 2}
const FRAME_MAX := 5
## Swords and metal under the hits (the owner: "make the hit sound effects sound like swords and metal but subtle"):
## metal_tick under a light hit, metal_ring under a strong one, shield_clank under a shield hit; effects.gd plays them
## when this is on (tools/art/sfx/make_metal_sfx.py). Off: the hits exactly as before, for an A/B.
const HIT_METAL := true
const METAL_TRIM := {"mat_steel": 2.0, "mat_bronze": 2.0, "shield_block": 1.5}  # dB these give way with the layers on: no louder hit
## The KO, made to hit hard (the owner: "The KO sounds need to be exiting and make the game more intense"; "Think about
## the smash chime"): ko_hit on the finishing blow (impact, then the launch's whoosh after the hold), and on the KO an
## explosion, a crowd roar, our own bronze bell and, on a last stock, a war-drum and horn stinger; each bigger and longer
## for a last stock, then a game end (ko_layers). tools/art/sfx/make_ko_sfx.py. Off: the KO exactly as before.
const KO_HYPE := true
const KO_DB := {"ko_hit": 8.0, "boom": 8.0, "crowd": [13.0, 12.0, 9.0], "horn": 4.0, "chime": 4.0}  # the files keep headroom; the voice lifts them. The crowd by tier: as loud as the explosion, so its roar is heard after it
const KO_PITCH := {"show_wha": 0.0, "show_bam": 0.0, "ko_chime": 0.008, "ko_chime_game": 0.008, "medjay_sun_hum": 0.0, "medjay_scarab_buzz": 0.0, "jaguar_prowl": 0.0, "ronin_edge_hum": 0.0, "han_vanguard_sword_spin": 0.0, "legionary_wheel": 0.0, "legionary_pilum_fly": 0.0, "legionary_horse_gallop": 0.0, "immortal_bend": 0.0, "impi_feet_run": 0.0, "impi_herd_1": 0.0, "impi_herd_2": 0.0, "impi_herd_3": 0.0, "impi_spear_fly": 0.0, "impi_spear_fly_burning": 0.0, "pirate_rum_burn": 0.0}  # a held sound's takes run into one another; the chime is the same every KO: only a hair of pitch
const DUCK := ["ko_hit", "ko_boom", "ko_boom_last", "ko_boom_game", "finish_smack", "show_glass", "show_wha", "show_bam"]  # these duck every other fight sound, so they land
const DUCK_DB := 8.0
const DUCK_BACK := 0.45  # seconds to come back up
const CEILING_DB := -1.5  # the Master limiter: two KOs on one frame would pass 0 dB; one alone hardly touches it
## The menu and match-flow sounds (the owner: "it needs dynamic sound to everything"): art/sfx/ui/<name>.ogg, made by
## tools/art/sfx/make_ui_sfx.py (drums, bronze, stone; CC0 samples and synthesis, art/sfx/ui/SOURCES.md). Sfx.ui(name)
## plays one from anywhere, at its own pitch and level each time, under the fight's hits (us.md has the levels).
const UI_SOUNDS := true  # off: no UI sound from Sfx.ui; the callers keep their old clicks
const UI_DIR := "res://art/sfx/ui/"
const UI_DB := -12.0  # the files are mixed to their place under the hits; this is the fight's GAIN_DB to match
const UI_PITCH := 0.008  # ± a UI play's pitch: the KO chime's; the stings and plucks are tuned notes over the music
const UI_LEVEL_DB := 1.0  # ± a UI play's level
const UI_VOICES := 4

## The moves that were silent (swarm sound #4, #7): the air jump, a bounce off a wall or the underside, the slip off an
## edge, the ledge's catch, and the reach of a roll, a dodge or a grab. Quiet, from the takes above; view/main.gd calls
## moves() each step. Off: silent as before.
const MOVE_SOUNDS := true
const MOVE_DB := {"air_jump": 1.0, "bounce": -4.0, "edge_slip": -6.0, "ledge": -10.0, "reach": -8.0}
const REACHES := [Fighter.State.ROLL_F, Fighter.State.ROLL_B, Fighter.State.SPOT_DODGE, Fighter.State.AIR_DODGE, Fighter.State.GRAB]
## What was still silent, from his own takes only: his armour, leather or cloth as he gets up, climbs, rolls, dodges, lifts and drops
## his shield or is stepped on, and his feet as he turns or brakes. [slot, dB]
const STATE_SOUNDS := {Fighter.State.GRAB: ["gear", 9.0], Fighter.State.ROLL_F: ["gear", 10.0], Fighter.State.ROLL_B: ["gear", 10.0], Fighter.State.SPOT_DODGE: ["gear", 8.0], Fighter.State.AIR_DODGE: ["gear", 8.0],
		Fighter.State.GETUP: ["gear", 9.0], Fighter.State.GETUP_ROLL_F: ["gear", 11.0], Fighter.State.GETUP_ROLL_B: ["gear", 11.0],
		Fighter.State.LEDGE_CLIMB: ["gear", 9.0], Fighter.State.LEDGE_ROLL: ["gear", 11.0], Fighter.State.LEDGE_JUMP: ["jump", 7.0], Fighter.State.TEETER: ["gear", 5.0],
		Fighter.State.SHIELD: ["gear", 5.0], Fighter.State.SHIELD_DROP: ["gear", 1.0], Fighter.State.STOOLED: ["gear", 11.0], Fighter.State.SKID: ["step", 3.0], Fighter.State.RUN_TURN: ["step", 3.0]}

static var _ui: Array[AudioStreamPlayer] = []
static var _ui_streams := {}  # name -> AudioStream, or null with no file
static var _ui_frame := -1  # the process frame the last UI sound started on
static var _ui_click := -1  # its voice, when that sound was a menu click (menu_*); else -1
static var last_ui := ""  # the last UI sound started (tests)
static var _ui_next := 0

var takes: Dictionary = {}  # slot -> Array of AudioStream; {} without art/sfx
var _voices: Array[AudioStreamPlayer] = []
var _panners: Array[AudioEffectPanner] = []
var _rank: PackedInt32Array = []  # each voice's sound's RANK
var _slot := PackedStringArray()  # and its slot, for CAP
var _started := {}  # slot -> the sim frame it last started on: one start a slot a frame
var _frame_at := -1  # the sim frame _frame_n counts starts in
var _frame_n := 0
var _when: PackedInt32Array = []  # and its start, in plays: the oldest is cut first
var _base: PackedFloat32Array = []  # each voice's level as played, so ducks that overlap come back to it
var _dip: Array[Tween] = []  # each voice's duck, if any
var _plays := 0
var _last: Dictionary = {}  # "slot/fighter" -> the take he last had
var _was_state: PackedInt32Array = []  # moves(): each fighter's state at the last step
var _was_jumps: PackedInt32Array = []  # and his air jumps left
var _moved := {}  # [slot, fighter, cue] -> the sim frame it sounded on: a rollback's re-step is not heard twice

var skip := 0.0  # seconds into its take the next sound starts (view/effects.gd _own_swings)

var names := PackedStringArray()  # who each player is, from view/effects.gd: his own takes go before the shared ones

var _due: Array[String] = []  # slots still to be read
var _there := {}  # a folder: the sounds in it


func _init() -> void:
	for slot: String in SLOTS:
		if OWN_ON:
			_load_takes(OWN_DIR, slot)
		if not takes.has(slot):
			_load_takes(DIR, slot)
	for who: String in FIGHTERS + PackedStringArray(["finish", "show", "fling"]) if OWN_ON else PackedStringArray():
		for slot: String in OWN:
			_load_takes(OWN_DIR, who + "_" + slot)


## A fighter's own takes, once his pack has arrived (view/packs.gd): at _init they were not there yet. bring() reads them.
func read_own(who: String) -> void:
	_ready_for.clear()
	for slot: String in OWN if OWN_ON else {}:
		if not takes.has(who + "_" + slot):
			_due.append(who + "_" + slot)
	_there.erase(OWN_DIR)


## Reads what read_own() asked for, about `ms` a call; false: none was left.
func bring(ms: int) -> bool:
	if _due.is_empty():
		return false
	var until: int = Time.get_ticks_msec() + ms
	while not _due.is_empty() and Time.get_ticks_msec() < until:
		_load_takes(OWN_DIR, _due.pop_back())
	return true


## The sounds in `dir`, looked up once: asking for each of the thousands of takes that are not there held the browser for seconds.
func _list(dir: String) -> Dictionary:
	if not _there.has(dir):
		var all := {}
		for file in ResourceLoader.list_directory(dir) if DirAccess.dir_exists_absolute(dir) else PackedStringArray():
			all[file] = true
		_there[dir] = all
	return _there[dir]


func _load_takes(dir: String, slot: String) -> void:
	var a: Array = []
	for k in TAKES:
		var path := "%s%s_%d.wav" % [dir, slot, k]  # not Ogg: that builds a decoder at each start, 2 ms late in the browser
		if not _list(dir).has(path.get_file()) or not ResourceLoader.exists(path):
			break
		if not k in HARD.get(slot, []):
			a.append(load(path))
	if not a.is_empty():
		takes[slot] = a


## dB on fighter who's step, jump or land; 0 on any other slot.
static func quiet(who: String, slot: String) -> float:
	return float(QUIET.get(who, QUIET_ANY).get(slot, 0.0))


## The shared slot whose RANK and CAP a slot goes by: its own name, unless it is a fighter's own sound.
static func like(slot: String) -> String:
	return slot if SLOTS.has(slot) else String(OWN.get(bare(slot), slot))


## A fighter's own sound without his name: "celtic_champion_hit" is "hit". A name may have a "_" of its own.
static func bare(slot: String) -> String:
	for who in FIGHTERS:
		if slot.begins_with(who + "_"):
			return slot.trim_prefix(who + "_")
	return slot.substr(slot.find("_") + 1)


func _ready() -> void:
	Music.apply_volumes()  # the saved volumes, before the first sound
	for k in VOICES:  # a bus each, to pan it; kept by name so a new match reuses them
		var name := "sfx%d" % k
		var bus := AudioServer.get_bus_index(name)
		if bus < 0:
			bus = AudioServer.bus_count
			AudioServer.add_bus()
			AudioServer.set_bus_name(bus, name)
			AudioServer.set_bus_send(bus, "SFX")  # the SFX bus: its volume is the pause panel's slider
			AudioServer.add_bus_effect(bus, AudioEffectPanner.new())
		_panners.append(AudioServer.get_bus_effect(bus, 0))
		var p := AudioStreamPlayer.new()
		p.bus = name
		p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM  # play() picks per sound (playback()): Sample has no pan
		add_child(p)
		_voices.append(p)
	_rank.resize(VOICES)
	_when.resize(VOICES)
	_slot.resize(VOICES)
	if KO_HYPE and AudioServer.get_bus_effect_count(0) == 0:
		var limit := AudioEffectHardLimiter.new()
		limit.ceiling_db = CEILING_DB
		AudioServer.add_bus_effect(0, limit)
	_base.resize(VOICES)
	_dip.resize(VOICES)


var _tried := {}  # each take once: a browser that never registers one must not hold the match back for ever


var _to_warm: Array[AudioStream] = []  # what warm_next() has still to do
var _ready_for := PackedStringArray()  # the fighters for whom nothing was left: not listed again for each file of the map


## The next take that a fight of these fighters may play gets its Sample copy (web only: made on first play otherwise,
## a stall); false: none left. The other fighters' takes wait for a fight of theirs.
func warm_next(who: PackedStringArray) -> bool:
	if not OS.has_feature("web"):
		return false
	if _to_warm.is_empty() and who != _ready_for:
		_to_warm = unwarmed(who)
	if _to_warm.is_empty():
		_ready_for = who.duplicate()
		return false
	var s: AudioStream = _to_warm.pop_back()
	_tried[s] = true
	AudioServer.register_stream_as_sample(s)
	return true


func unwarmed(who: PackedStringArray) -> Array[AudioStream]:
	var slots: Array = SLOTS.duplicate()
	for id: String in who + PackedStringArray(["finish", "show", "fling"]):
		for slot: String in OWN:
			if not slots.has(id + "_" + slot):  # two of one fighter
				slots.append(id + "_" + slot)
	var out: Array[AudioStream] = []
	for slot: String in slots:
		for s: AudioStream in takes.get(slot, []):
			if not _tried.has(s) and not AudioServer.is_stream_registered_as_sample(s):
				out.append(s)
	return out


## Decision EN6, before GO: each voice starts once, silent, so its first real sound has nothing to set up.
func warm() -> void:
	_started.clear()  # a new match counts its frames from 0 again: last match's starts must not mute this one's
	_moved.clear()
	_frame_at = -1
	var any: Array = takes.values()
	if any.is_empty():
		return
	for k in _voices.size():
		var p: AudioStreamPlayer = _voices[k]
		if not p.playing:
			_slot[k] = ""
			p.stream = any[0][0]
			p.volume_db = -80.0
			p.play()


## The step's silent moves, heard (MOVE_SOUNDS). events: the sim's, online each once (net/rollback.gd take_events);
## the rest is seen in the fighters, as view/effects.gd sees a jump. view: the camera's, in world px, for the pan.
func moves(events: Array[Dictionary], fighters: Array, frame: int, view: Rect2) -> void:
	if not MOVE_SOUNDS:
		return
	for e in events:
		if e.type == "bounce" or e.type == "edge_slip":
			play("body_fall" if e.type == "bounce" else "land", int(e.player), frame, _pan(int(e.x), view), float(MOVE_DB[e.type]))
	if _was_state.size() != fighters.size():
		_was_state.resize(fighters.size())
		_was_jumps.resize(fighters.size())
		for i in fighters.size():
			_was_state[i] = fighters[i].state
			_was_jumps[i] = fighters[i].jumps_left
	for i in fighters.size():
		var f: Fighter = fighters[i]
		var entered: int = frame - f.state_frame
		if f.jumps_left < _was_jumps[i]:  # an air jump keeps his state and its frame: the jumps left tell two of one flight apart
			_move("jump", float(MOVE_DB.air_jump) + quiet(names[i] if i < names.size() else "", "jump"), i, frame, f.x, view, entered + f.jumps_left)
		if f.state != _was_state[i]:
			if f.state == Fighter.State.LEDGE_HANG:
				_move("grab", float(MOVE_DB.ledge), i, frame, f.x, view, entered)
			elif f.state in REACHES:
				_move("whiff_light", float(MOVE_DB.reach), i, frame, f.x, view, entered)
			if STATE_SOUNDS.has(f.state) and _was_state[i] != Fighter.State.SHIELD_STUN and i < names.size():  # a blow on the shield is no new shield
				_move(names[i] + "_" + String(STATE_SOUNDS[f.state][0]), float(STATE_SOUNDS[f.state][1]) + quiet(names[i], String(STATE_SOUNDS[f.state][0])), i, frame, f.x, view, entered)
		_was_state[i] = f.state
		_was_jumps[i] = f.jumps_left


## Where a world x (in the sim's units) sits in the camera's view: -1 its left edge, 1 its right.
static func _pan(x: int, view: Rect2) -> float:
	return (float(x) / Fighter.SUB - view.get_center().x) / maxf(view.size.x / 2.0, 1.0)


## One move's sound for fighter i at world x, once a cue (the sim frame he began it on). frame -1: always.
func _move(slot: String, db: float, i: int, frame: int, x: int, view: Rect2, cue: int) -> void:
	if frame >= 0:
		var key := [slot, i, cue]
		if _moved.has(key):
			return
		_moved[key] = frame
		if _moved.size() > 256:  # only frames a rollback can still reach need remembering
			for k: Array in _moved.keys():
				if int(_moved[k]) < frame - 120:
					_moved.erase(k)
	play(slot, i, frame, _pan(x, view), db)


## Take index for a play: the hash's pick, moved on one if that is the take this fighter had last (pure: tested).
static func pick(h: int, n: int, last: int) -> int:
	var k := h % n
	return (k + 1) % n if n > 1 and k == last else k


## The playback a sound panned `pan` takes: on the web, Sample (no mixer delay) unless it is panned off the middle.
static func playback(pan: float, web: bool) -> AudioServer.PlaybackType:
	return AudioServer.PLAYBACK_TYPE_SAMPLE if web and absf(pan) < WEB_CENTRE else AudioServer.PLAYBACK_TYPE_STREAM


## [slot, x] as the web plays them: SIDED and PROMPT need no panner there.
func on_web(slot: String, x: float) -> Array:
	if absf(x) * PAN < WEB_CENTRE:
		return [slot, x]
	var side := slot + ("_l" if x < 0.0 else "_r")
	if SIDED.has(slot) and takes.has(side):
		return [side, 0.0]
	return [slot, 0.0 if PROMPT.has(slot) else x]


## Whether a sound may start now (CAP, FRAME_MAX): false skips it. Counts it as started when true.
func _allowed(slot: String, frame: int, rank: int) -> bool:
	if frame >= 0:
		if _started.get(slot, -1) == frame:
			return false  # two fighters' same sound on one frame is one sound
		if frame != _frame_at:
			_frame_at = frame
			_frame_n = 0
		if _frame_n >= FRAME_MAX and rank < 2:
			return false
	var cap := int(CAP.get(like(slot), 0))
	if cap > 0:
		var n := 0
		for k in _voices.size():
			n += int(_voices[k].playing and _slot[k] == slot)
		if n >= cap:
			return false
	if frame >= 0:
		_started[slot] = frame
		_frame_n += 1
	return true


## who: the fighter it belongs to (-1: none); frame: the sim frame (-1: any take); x: -1 (left edge) to 1 (right).
func play(slot: String, who: int, frame: int, x: float, db := 0.0, pitch := 1.0) -> void:
	if who >= 0 and who < names.size() and SLOTS.has(slot):
		var own: String = names[who] + "_" + String(SWISH.get(slot, slot))
		slot = own if takes.has(own) else slot
	if OS.has_feature("web"):
		var there: Array = on_web(slot, x)
		slot = there[0]
		x = there[1]
	var a: Array = takes.get(slot, [])
	if not SLOTS.has(slot):
		db += float(OWN_DB.get(bare(slot), 0.0))
	if HIT_METAL:
		db -= float(METAL_TRIM.get(slot, 0.0))
	var rank := int(RANK.get(like(slot), 1))
	if a.is_empty() or _voices.is_empty() or not _allowed(slot, frame, rank):
		return
	var h: int = (hash([slot, who, frame]) if frame >= 0 else randi()) & 0x7fffffff  # hash() may be negative
	var key := "%s/%d" % [slot, who]
	var k := pick(h, a.size(), int(_last.get(key, -1)))
	_last[key] = k
	var v := _free(rank)
	if v < 0:  # every voice holds a sound that outranks it
		return
	var p: AudioStreamPlayer = _voices[v]
	_slot[v] = slot
	_panners[v].pan = clampf(x, -1.0, 1.0) * PAN
	p.playback_type = playback(_panners[v].pan, OS.has_feature("web") and not slot.begins_with("ko"))  # a KO's layers go through the mixer together: one start, and the limiter holds them
	p.stream = a[k]
	p.pitch_scale = pitch * (1.0 + float(KO_PITCH.get(slot, PITCH)) * (float((h >> 8) & 255) / 127.5 - 1.0))
	p.volume_db = GAIN_DB + db + LEVEL_DB * (float((h >> 16) & 255) / 127.5 - 1.0)
	if _dip[v] != null:
		_dip[v].kill()
	_base[v] = p.volume_db
	p.play(skip)
	if KO_HYPE and slot in DUCK and is_inside_tree():
		_duck(v)


## Stops a sound still playing.
func stop(slot: String) -> void:
	for k in _voices.size():
		if _slot[k] == slot:
			_voices[k].stop()


## Every other fight sound playing now dips DUCK_DB and comes back over DUCK_BACK, under a KO's impact; KO layers stay.
func _duck(keep: int) -> void:
	for k in _voices.size():
		var q: AudioStreamPlayer = _voices[k]
		if k != keep and q.playing and _rank[k] < 2:
			if _dip[k] != null:
				_dip[k].kill()
			_dip[k] = create_tween()
			_dip[k].tween_property(q, "volume_db", _base[k] - DUCK_DB, 0.02)
			_dip[k].tween_property(q, "volume_db", _base[k], DUCK_BACK)


## A KO's layers ([slot, dB, panned to the blast]), by what it decides: tier 0 a stock lost with more left, 1 his last
## (he is out and others fight on), 2 the game-winning KO. fighters: the sim's, after the KO.
static func ko_layers(fighters: Array, who: int) -> Array:
	var tier := 0
	if who >= 0 and who < fighters.size() and fighters[who].lives <= 0:
		var left := 0
		for f: Fighter in fighters:
			left += 1 if f.lives > 0 else 0
		tier = 2 if left <= 1 else 1
	var end: String = ["", "_last", "_game"][tier]
	var out: Array = [["ko_boom" + end, KO_DB.boom, true], ["ko_crowd" + end, KO_DB.crowd[tier], false],
			["ko_chime" + ("_game" if tier == 2 else ""), KO_DB.chime, true]]
	if tier > 0:
		out.append(["ko_horn" + ("_game" if tier == 2 else ""), KO_DB.horn, false])
	return out


## The voice for a sound of this rank: a silent one, else the oldest whose sound it ranks at or above; -1: none.
func _free(rank: int) -> int:
	var best := -1
	for k in _voices.size():
		if not _voices[k].playing:
			best = k
			break
		if _rank[k] <= rank and (best < 0 or _when[k] < _when[best]):
			best = k
	if best >= 0:
		_plays += 1
		_rank[best] = rank
		_when[best] = _plays
	return best


## Reads the file of a sound for ui() once and keeps it: view/main.gd reads the menus' own at the start, before a press needs them.
static func ui_stream(name: String) -> AudioStream:
	if not _ui_streams.has(name):
		var path := name if name.begins_with("res://") else UI_DIR + name + ".ogg"
		if not ResourceLoader.exists(path):
			path = "res://art/sfx/%s.wav" % name
		if not ResourceLoader.exists(path):  # one that comes in for an export only (tools/art/sfx/own_sounds.sh)
			path = OWN_DIR + "ui_%s_0.ogg" % name
		_ui_streams[name] = load(path) if ResourceLoader.exists(path) else null
	return _ui_streams[name]


## Plays art/sfx/ui/<name>.ogg (or a sound of the fight, art/sfx/<name>.wav, or a file by its whole path, at its own pitch) on one of a few shared voices on the SFX bus (the Effects slider), made on first use
## under the tree's root, so menus with no Sfx node can call it. Local only: UI sound never needs to match online.
static func ui(name: String, db := 0.0) -> void:
	if not UI_SOUNDS:
		return
	if Moments.play(name, db):  # a big moment's own sound (view/moments.gd), when its files are there
		last_ui = name
		_ui_frame = Engine.get_process_frames()  # and the press that made it needs no click
		_ui_click = -1
		return
	var s: AudioStream = ui_stream(name)
	var tree := Engine.get_main_loop() as SceneTree
	if s == null or tree == null:
		return
	if _ui.is_empty() or not is_instance_valid(_ui[0]):
		_ui.clear()
		for k in UI_VOICES:
			var made := AudioStreamPlayer.new()
			made.bus = &"SFX"
			made.playback_type = AudioServer.PLAYBACK_TYPE_STREAM  # as the fight's voices: the web's Sample type skips buses
			made.process_mode = Node.PROCESS_MODE_ALWAYS  # the pause sound plays while the game is paused
			tree.root.add_child.call_deferred(made)  # the root may be busy adding the screen that called
			_ui.append(made)
	var now := Engine.get_process_frames()
	var click := name.begins_with("menu_")
	var storm := name.begins_with("storm_")  # the transition's: it sounds with the press that changed the screen, not for it
	if click and _ui_frame == now:
		return  # one press, one sound: its own sound (a chip, the pause) already started this frame
	var v := _ui_click if _ui_frame == now and not storm else -1  # that own sound takes the voice of this frame's click
	if v < 0:
		v = _ui_next
		for k in _ui.size():  # a free voice first: quick moves must not cut a long sting
			if not _ui[(_ui_next + k) % _ui.size()].playing:
				v = (_ui_next + k) % _ui.size()
				break
		_ui_next = (v + 1) % _ui.size()
	if not storm:
		_ui_frame = now
		_ui_click = v if click else -1
	last_ui = name
	var p: AudioStreamPlayer = _ui[v]
	p.stream = s
	p.pitch_scale = 1.0 if name.begins_with("res://") else 1.0 + randf_range(-UI_PITCH, UI_PITCH)
	p.volume_db = UI_DB + db + randf_range(-UI_LEVEL_DB, UI_LEVEL_DB)
	if p.is_inside_tree():
		p.play()
	else:
		p.play.call_deferred()
