class_name MatchRules
extends RefCounted
## A match's rules: what the rules screen edits, the start message carries and the Sim is built on. Every value is a
## setting like the stage, never saved state. A new MatchRules is the game as it was before there were any.
## The lists go by the sim's fighter number (online: the place in the start message's seats). Damage is in whole %.

const SEATS := 8  # the most fighters in one match: the Sim, the screens and the saved files all go by this

const LINE_MOST := 4  # and in a LINEUP match
const LINE_SIZES: Array[int] = [3, 5]

enum Mode { STOCK, TIME, STAMINA, LINEUP }  # LINEUP: everybody has `line_size` fighters in order, one life each
enum StagePick { PLAYERS, TURNS, LOSER, RANDOM }

var mode := Mode.STOCK
var lives := 0                        # 0 = the tuning's (3); 1..99
var time := 0                         # frames; 0 = no clock; up to 216000
var hp := 150                         # stamina: 100, 150, 200, 300
var start := PackedInt32Array()       # start damage per seat, whole %, 0..300 step 10; empty = 0 (handicap)
var teams := PackedInt32Array()       # team 0 or 1 per seat; empty = free for all
var team_attack := false
var launch := 100                     # 50..200 step 10 (Tuning.launch_rate)
var hazards := true
var platforms := true                # off: every stage is its main deck alone (the stage select's choice)
var sudden_death := true              # a tie starts a decider
var sudden := false                   # THIS match is a decider
var seats := PackedInt32Array()       # decider: the seats that fight; empty = all
var alts := PackedInt32Array()        # colour per seat 0..7, -1 = dealt out as today (view only)
var first_to := 1                     # 1..3 (view only)
var stage_pick := StagePick.PLAYERS   # view only
var pause := true                     # view only
var line_size := 3                    # LINEUP: 3 or 5
var lines: Array[PackedStringArray] = []  # LINEUP: each player's fighters in order, line_size of them; empty until all have picked


## Plain ints, bools and arrays: for JSON (the start message, user://rules.json) and from_dict.
func to_dict() -> Dictionary:
	return {"mode": int(mode), "lives": lives, "time": time, "hp": hp, "start": Array(start), "teams": Array(teams),
		"team_attack": team_attack, "launch": launch, "hazards": hazards, "platforms": platforms, "sudden_death": sudden_death, "sudden": sudden,
		"seats": Array(seats), "alts": Array(alts), "first_to": first_to, "stage_pick": int(stage_pick), "pause": pause,
		"line_size": line_size, "lines": lines.map(func(l: PackedStringArray) -> Array: return Array(l))}


## The rules in `d`, which may come from another player's machine or an old file: every value clamped to its range,
## a missing one or one of the wrong type = the default. JSON's numbers are floats: a whole one counts.
static func from_dict(d: Dictionary) -> MatchRules:
	var r := MatchRules.new()
	r.mode = _int(d.get("mode"), 0, 0, 3) as Mode
	r.lives = _int(d.get("lives"), 0, 0, 99)
	r.time = _int(d.get("time"), 0, 0, 216000)
	r.hp = _int(d.get("hp"), 150, 100, 300)
	r.start = _ints(d.get("start"), 0, 0, 300, 10)
	r.teams = _ints(d.get("teams"), 0, 0, 1)
	r.team_attack = _bool(d.get("team_attack"), false)
	r.launch = _int(d.get("launch"), 100, 50, 200) / 10 * 10
	r.hazards = _bool(d.get("hazards"), true)
	r.platforms = _bool(d.get("platforms"), true)
	r.sudden_death = _bool(d.get("sudden_death"), true)
	r.sudden = _bool(d.get("sudden"), false)
	r.seats = _ints(d.get("seats"), 0, 0, SEATS - 1)
	r.alts = _ints(d.get("alts"), -1, -1, SEATS - 1)
	r.first_to = _int(d.get("first_to"), 1, 1, 3)
	r.stage_pick = _int(d.get("stage_pick"), 0, 0, 3) as StagePick
	r.pause = _bool(d.get("pause"), true)
	r.line_size = _int(d.get("line_size"), 3, 0, 99)
	if not r.line_size in LINE_SIZES:
		r.line_size = 3
	if d.get("lines") is Array:
		for v: Variant in d.lines.slice(0, LINE_MOST):
			r.lines.append(line(v, r.line_size))
		if r.lines.any(func(l: PackedStringArray) -> bool: return l.size() != r.line_size) or d.lines.size() > LINE_MOST:
			r.lines.clear()  # one that is no whole line, or too many: none counts
	return r


## The fighters a player has lined up so far, `most` at the most, as another player's machine may have sent them: with one in it
## that is no fighter to pick, or too many, it is no line.
static func line(v: Variant, most: int) -> PackedStringArray:
	var out := PackedStringArray()
	if not (v is Array or v is PackedStringArray) or v.is_empty() or v.size() > most:
		return out
	var known: PackedStringArray = Sim.fighter_list()
	for id: Variant in v:
		if not (id is String and id in known):
			return PackedStringArray()
		out.append(id)
	return out


static func _int(v: Variant, default: int, low: int, high: int) -> int:
	if typeof(v) == TYPE_INT or (typeof(v) == TYPE_FLOAT and is_finite(v) and v == floorf(v)):
		return int(clampf(v, low, high))  # clamped as a float first: 1e30 has no int
	return default


static func _bool(v: Variant, default: bool) -> bool:
	return v if v is bool else default


## At most SEATS numbers (one per seat), each as _int reads it and cut down to a multiple of `step`.
static func _ints(v: Variant, default: int, low: int, high: int, step := 1) -> PackedInt32Array:
	var out := PackedInt32Array()
	if v is Array:
		for x: Variant in v.slice(0, SEATS):
			out.append(_int(x, default, low, high) / step * step)
	return out
