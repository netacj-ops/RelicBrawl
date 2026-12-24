class_name Tuning
extends RefCounted
## Every number the owner may tweak (MVP §3.3): one int per key, its default written as a literal.
## The game loads content/tuning.json into it; Sim.new() without one, and every core test, uses these defaults.
## Every default is MVP §3.3's. A key named like a Fighter constant replaces it and holds its value (MVP §3.4).

const PATH := "res://content/tuning.json"

const KEYS: Array[StringName] = [
	&"walk_speed", &"walk_accel_base", &"walk_accel_add", &"dash_speed", &"run_speed", &"run_accel_base",
	&"run_accel_add", &"traction", &"dash_frames", &"turn_frames", &"run_turn_brake", &"skid_act_frame",
	&"skid_dash_frame", &"dash_first", &"stop_brake", &"teeter_stick",
	&"jumpsquat_frames", &"short_hop", &"full_hop_boost", &"boost_frames", &"full_hop_rise", &"air_jump", &"air_jumps",
	&"landing_frames", &"heavy_landing_frames", &"heavy_landing_after", &"jump_speed_x", &"jump_speed_x_mul",
	&"jump_speed_x_max", &"air_jump_x",
	&"gravity", &"fall_max", &"fast_fall", &"air_speed", &"air_accel_base", &"air_accel_add", &"air_friction",
	&"fall_through_stick",
	&"ledge_stick", &"ledge_jump_lockout",
	&"weight", &"size", &"drawn_bodies", &"aura_from", &"aura_launch",
	&"push_speed", &"push_front", &"push_back", &"push_weight", &"push_off_edge", &"push_air",
	&"buffer", &"smash_window_side", &"smash_window_updown", &"fsmash_stick",
	&"launch_rate", &"launch_speed", &"launch_decay", &"hitstun_factor", &"tumble_frames", &"hitlag_scale", &"di_max",
	&"ground_bounce", &"bounce_hold",
	&"charge_max", &"charge_hold", &"charge_mult",
	&"shield_max", &"shield_drain", &"shield_regen", &"shield_regen_delay", &"shield_damage", &"shield_reset",
	&"shield_size", &"shield_tilt", &"shieldstun_factor", &"shield_push", &"shield_push_max", &"shield_rebound",
	&"shield_rebound_add", &"shield_rebound_air_brake", &"parry_frames", &"shield_break_pop", &"break_stand_frames", &"dizzy_frames",
	&"dash_roll_frames", &"roll_distance", &"airdodge_frames", &"airdodge_dir_frames", &"airdodge_up_frames",
	&"airdodge_down_frames", &"airdodge_speed", &"airdodge_brake", &"airdodge_end_speed", &"airdodge_pull",
	&"airdodge_land_lag", &"airdodge_dir_land_lag", &"airdodge_dir_land_lag_max",
	&"down_frames", &"lock_frames", &"getup_frames", &"getup_invuln",
	&"lives",
	&"blast_left", &"blast_right", &"blast_top", &"blast_bottom",
]

# Hard limits (MVP §3.3): kept whatever the file says, because breaking them breaks the sim, not just the feel.
const MAY_BE_NEGATIVE: Array[StringName] = [&"blast_left", &"blast_top"]
const AT_LEAST_ONE: Array[StringName] = [&"charge_max", &"weight", &"size", &"aura_launch", &"push_weight", &"shield_max", &"jumpsquat_frames",
	&"landing_frames", &"heavy_landing_frames", &"dash_frames", &"turn_frames", &"getup_frames", &"down_frames",
	&"lock_frames", &"airdodge_frames", &"airdodge_dir_frames", &"airdodge_up_frames", &"airdodge_down_frames",
	&"airdodge_land_lag", &"airdodge_dir_land_lag", &"airdodge_dir_land_lag_max"]
const AIR_DODGE_LENGTHS: Array[StringName] = [&"airdodge_frames", &"airdodge_dir_frames", &"airdodge_up_frames",
	&"airdodge_down_frames"]
const AIR_DODGE_LONGEST := 119  # so dodge staling cannot change during a dodge (MVP §6.6)
const BUFFER_LONGEST := 14      # button ages are stored in 4 bits

# Ground
var walk_speed: int = 618
var walk_accel_base: int = 56
var walk_accel_add: int = 80
var dash_speed: int = 1037
var run_speed: int = 943
var run_accel_base: int = 24
var run_accel_add: int = 59
var traction: int = 55
var dash_frames: int = 10
var turn_frames: int = 4  # the owner's pick (MVP §1.3); Ultimate's sword turns are 10+
var run_turn_brake: int = 200
var skid_act_frame: int = 3
var skid_dash_frame: int = 6
var dash_first: int = 0  # percent of the dash speed on the step a dash starts: 0 = he stands still on it
var stop_brake: int = 100  # percent of the traction, once the stick is let go: the skid and standing still
var teeter_stick: int = 95
# Jump
var jumpsquat_frames: int = 3
var short_hop: int = 977
var full_hop_boost: int = 2479
var boost_frames: int = 4
var full_hop_rise: int = 944
var air_jump: int = 1395
var air_jumps: int = 1
var landing_frames: int = 2
var heavy_landing_frames: int = 4
var heavy_landing_after: int = 4
var jump_speed_x: int = 509
var jump_speed_x_mul: int = 80
var jump_speed_x_max: int = 696
var air_jump_x: int = 90
# Air
var gravity: int = 52
var fall_max: int = 900
var fast_fall: int = 1440
var air_speed: int = 647
var air_accel_base: int = 5
var air_accel_add: int = 37
var air_friction: int = 5
var fall_through_stick: int = 87
# Ledge
var ledge_stick: int = 64
var ledge_jump_lockout: int = 0
# Body
var weight: int = 100
var size: int = 100  # percent: how big the column is that can be hit (Fighter.column)
var drawn_bodies: int = 0  # 1: a fighter is hit where his body is drawn (Fighter.hurtboxes), as the game's file has it; 0: the column for all
var aura_from: int = 0  # %: from this damage on he has his aura (Combat.aura); 0 = he has none
var aura_launch: int = 200  # percent: the knockback he then deals and takes
# Body push (MVP §5 step 2b): fighters block and shove each other
var push_speed: int = 375  # Ultimate's 0.7 u: how fast an overlap closes; 0 = no body push at all
var push_front: int = 8  # px from his feet to the end of his push body, the way he faces ...
var push_back: int = 8  # ... and behind him; both 0 = no push body
var push_weight: int = 55  # tenths of Ultimate's jostle weight (Roy 5.5): the heavier gives way less
var push_off_edge: int = 1  # 1: a push takes a lying, dizzy or hit fighter off an edge
var push_air: int = 1  # 1: airborne fighters push softly too
# Input
var buffer: int = 9
var smash_window_side: int = 6
var smash_window_updown: int = 4
var fsmash_stick: int = 102
# Launch
var launch_rate: int = 100
var launch_speed: int = 16067
var launch_decay: int = 27
var hitstun_factor: int = 400
var tumble_frames: int = 32
var hitlag_scale: int = 100
var di_max: int = 974
var ground_bounce: int = 800
var bounce_hold: int = 2
# Smash
var charge_max: int = 60
var charge_hold: int = 120
var charge_mult: int = 1400
# Shield
var shield_max: int = 50000
var shield_drain: int = 150
var shield_regen: int = 80
var shield_regen_delay: int = 10
var shield_damage: int = 119
var shield_reset: int = 37500
var shield_size: int = 25
var shield_tilt: int = 8
var shieldstun_factor: int = 800
var shield_push: int = 48
var shield_push_max: int = 696
var shield_rebound: int = 214
var shield_rebound_add: int = 13
var parry_frames: int = 3  # the owner: "just make it harder to get" (Ultimate: 5)
var shield_rebound_air_brake: int = 27
var shield_break_pop: int = 1474
var break_stand_frames: int = 31
var dizzy_frames: int = 400
# Dodge
var dash_roll_frames: int = 5
var roll_distance: int = 66
var airdodge_frames: int = 47
var airdodge_dir_frames: int = 79
var airdodge_up_frames: int = 103
var airdodge_down_frames: int = 64
var airdodge_speed: int = 2249
var airdodge_brake: int = 240
var airdodge_end_speed: int = 696
var airdodge_pull: int = 15
var airdodge_land_lag: int = 10
var airdodge_dir_land_lag: int = 10
var airdodge_dir_land_lag_max: int = 20
# Knockdown
var down_frames: int = 220
var lock_frames: int = 20
var getup_frames: int = 29
var getup_invuln: int = 22
# Match
var lives: int = 3
# Stage, in px (the Stage keeps sub-pixels: Sim.apply_tuning())
var blast_left: int = -100
var blast_right: int = 580
var blast_top: int = -100
var blast_bottom: int = 360

var errors := PackedStringArray()  # empty = good


## A Tuning with the file's values; the default for anything missing or wrong, and each problem in `errors`.
static func from_file(path: String = PATH) -> Tuning:
	var t := Tuning.new()
	var found := {}
	t.errors = _parse(path, found)
	for key: StringName in found:
		t.set(key, found[key])
	return t


## Reads the file into this object. On any problem it changes no value, lists the problems in `errors`
## and returns false.
func load_file(path: String = PATH) -> bool:
	var found := {}
	errors = _parse(path, found)
	if not errors.is_empty():
		return false
	for key: StringName in found:
		set(key, found[key])
	return true


func get_value(key: StringName) -> int:
	if not key in KEYS:
		errors.append("There is no tuning value called \"%s\"." % key)
		return 0
	return get(key)


## Refuses an unknown key or a value that would break the sim: the old value stays and `errors` says why.
func set_value(key: StringName, value: int) -> void:
	if not key in KEYS:
		errors.append("There is no tuning value called \"%s\"." % key)
		return
	var problem := _limit_problem(key, value)
	if problem != "":
		errors.append(problem)
		return
	set(key, value)


## Why `value` is not allowed for `key` whatever the file says, or "" if it is (MVP §3.3, hard limits).
static func _limit_problem(key: StringName, value: int) -> String:
	if value < 0 and not key in MAY_BE_NEGATIVE:
		return "\"%s\" cannot be below 0 (it is %d)." % [key, value]
	if key == &"buffer" and (value < 1 or value > BUFFER_LONGEST):
		return "\"buffer\" must be 1 to %d (it is %d)." % [BUFFER_LONGEST, value]
	if value < 1 and key in AT_LEAST_ONE:
		return "\"%s\" must be 1 or more (it is %d)." % [key, value]
	if value > AIR_DODGE_LONGEST and key in AIR_DODGE_LENGTHS:
		return "\"%s\" cannot be above %d (it is %d)." % [key, AIR_DODGE_LONGEST, value]
	return ""


## Reads the file's good values into `found` (key to int) and returns every problem, in plain English.
static func _parse(path: String, found: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	var file := path.get_file()
	if not FileAccess.file_exists(path):
		problems.append("%s was not found." % path)
		return problems
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		problems.append("%s, line %d: %s" % [file, json.get_error_line() + 1, json.get_error_message()])
		return problems
	var data: Variant = json.data
	if typeof(data) != TYPE_DICTIONARY or typeof(data.get("entries")) != TYPE_ARRAY:
		problems.append("%s has no \"entries\" list." % file)
		return problems
	var seen := {}
	var n := 0
	for entry: Variant in data["entries"]:
		n += 1
		if typeof(entry) != TYPE_DICTIONARY or typeof(entry.get("key")) != TYPE_STRING:
			problems.append("%s: entry %d has no \"key\"." % [file, n])
			continue
		var key := StringName(entry["key"])
		if not key in KEYS:
			problems.append("%s: there is no tuning value called \"%s\"." % [file, key])
			continue
		if seen.has(key):
			problems.append("%s: \"%s\" is there twice." % [file, key])
			continue
		seen[key] = true
		var problem := _entry_problem(entry, key)
		if problem != "":
			problems.append("%s: %s" % [file, problem])
			continue
		found[key] = int(entry["value"])
	for key in KEYS:
		if not seen.has(key):
			problems.append("%s: \"%s\" is missing." % [file, key])
	return problems


static func _entry_problem(entry: Dictionary, key: StringName) -> String:
	for field: String in ["value", "min", "max"]:
		if not entry.has(field):
			return "\"%s\" has no %s." % [key, field]
		if not _whole(entry[field]):
			return "\"%s\": %s must be a whole number (it is %s)." % [key, field, str(entry[field])]
	var value := int(entry["value"])
	if value < int(entry["min"]) or value > int(entry["max"]):
		return "\"%s\" is %d, outside its own range %d to %d." % [key, value, int(entry["min"]), int(entry["max"])]
	return _limit_problem(key, value)


## JSON hands every number over as a float, also 150.
static func _whole(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or (typeof(v) == TYPE_FLOAT and v == int(v))
