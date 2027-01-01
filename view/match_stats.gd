class_name MatchStats
extends RefCounted
## What each player did in the match, for the results (view/results_screen.gd) and `match_over`'s summary: damage dealt
## and taken, KOs, falls, self-destructs, and who KO'd whom. view/main.gd feeds it every step's events; view only.
## Online a guessed hit that a rollback takes back is taken out again by its key (withdraw()); a "ko" event only
## comes once it is confirmed (net/rollback.gd).

const SEATS := MatchRules.SEATS
const DONE := {"parry": "target", "tech": "player", "walljump": "player", "footstool": "attacker", "throw": "attacker", "coup": "player", "counter": "player", "ignite": "player"}  # who did it
const THROW := "throw"
const COUNTER := "counter"
const CLOSED := "horns_shut"
const HIGH := 200000  # thousandths of a %: a KO of one who has taken that much since he last fell, or less than LOW
const LOW := 40000
const ANSWER := 150  # ticks from a parry to the fall it led to
const TOGETHER := 60  # ticks between two falls that count as one
const DAMAGE: PackedStringArray = ["hit", "pummel", "throw", "damage", "horns_shut"]  # the events that put % on a target

var dealt := PackedInt32Array()  # thousandths of a %, as the sim counts
var taken := PackedInt32Array()
var kos := PackedInt32Array()
var falls := PackedInt32Array()
var sds := PackedInt32Array()  # falls that nobody caused
var ko_of: Array[PackedInt32Array] = []  # ko_of[a][b]: how often a KO'd b
var fell_to: Array[PackedStringArray] = []  # a line-up match: who knocked out each of player i's, in order; "" = himself
var did: Array[Dictionary] = []  # did[a]: how often he did each of Records.DID that an event tells
var _blow := {}  # [who was struck, by whom] -> the kind of the last blow: what a KO counts as
var struck: Array[Dictionary] = []  # struck[a]: the blows he landed, by the move's id or a word of its own (COUNTER, CLOSED, THROW)
var fatal: Array[Dictionary] = []  # fatal[a]: his KOs, the same way
var _last := {}  # [who was struck, by whom] -> that move of the last blow
var _rows: Array[Array] = []  # _rows[t]: the blows he took: [by whom, thousandths of a %, whether he was still reeling from the one before, its key]
var _loose := []  # whether t could act since his last blow
var _jumps := PackedInt32Array()
var _used: Array[Dictionary] = []  # _used[a]: "jump", "special", "shield" if he did it at all
var _since := PackedInt32Array()  # what each has taken since he last fell
var _parried := {}  # [who parried, whose blow] -> when
var _fell: Array[Array] = []  # the falls in their order: [who, by whom, how: "end_throw", "end_stool", "end_parry" or "", when]
var _ticks := 0
var _keyed := {}  # online: a guessed event by its key, so it can be taken back


func _init() -> void:
	clear()


func clear() -> void:
	ko_of.clear()
	fell_to.clear()
	for i in SEATS:
		fell_to.append(PackedStringArray())
	_keyed.clear()
	_last.clear()
	_parried.clear()
	_fell.clear()
	_ticks = 0
	for list: Array in [struck, fatal, _used, _rows, _loose]:
		list.clear()
	for a in SEATS:
		struck.append({})
		fatal.append({})
		_used.append({})
		_rows.append([])
		_loose.append(true)
	_blow.clear()
	did.clear()
	for a in SEATS:
		did.append({})
	for list: String in ["dealt", "taken", "kos", "falls", "sds", "_since", "_jumps"]:
		var zero := PackedInt32Array()
		zero.resize(SEATS)
		set(list, zero)
	for a in SEATS:
		var none := PackedInt32Array()
		none.resize(SEATS)
		ko_of.append(none)


## `sim`: a line-up match's, whose players are somebody else after each fall.
func heard(events: Array[Dictionary], sim: Sim = null) -> void:
	for e in events:
		if sim != null and e.type == "ko" and e.has("who"):
			var a: int = Sim.striker(e)
			var by := ""
			if a >= 0 and a != int(e.player):
				by = sim.who(a)
				for other in events:  # both fell at once: he is the next one already
					if other.type == "ko" and int(other.player) == a:
						by = other.who
			fell_to[int(e.player)].append(by)
		_count(e, 1)
		if e.has("key") and (e.type in DAMAGE or DONE.has(e.type) or e.type == "clank"):
			_keyed[e.key] = e


## Online: events a rollback showed never happened (Rollback.take_withdrawn()).
func withdraw(keys: PackedStringArray) -> void:
	for key in keys:
		if _keyed.has(key):
			_count(_keyed[key], -1)
			for t in SEATS:
				_rows[t] = _rows[t].filter(func(row: Array) -> bool: return row[3] != key)
			_keyed.erase(key)


## After a step, its events heard: who can act again, and who jumped, used a special or his shield.
func watch(sim: Sim) -> void:
	_ticks += 1
	for i in mini(sim.fighters.size(), SEATS):
		var f: Fighter = sim.fighters[i]
		if not Training.is_stunned(f):
			_loose[i] = true
		if f.state in [Fighter.State.JUMPSQUAT, Fighter.State.LEDGE_JUMP] or f.jumps_left < _jumps[i]:
			_used[i]["jump"] = true
		elif f.state == Fighter.State.SPECIAL:
			_used[i]["special"] = true
		elif f.state == Fighter.State.SHIELD:
			_used[i]["shield"] = true
		_jumps[i] = f.jumps_left


func _count(e: Dictionary, times: int) -> void:
	var t: int = int(e.get("target", -1))
	var a: int = Sim.striker(e)
	if DONE.has(e.type):
		_add(int(e.get(DONE[e.type], -1)), e.type, times)
	elif e.type == "clank":
		_add(a, "clank", times)
		_add(t, "clank", times)
	var move: Variant = {"throw": THROW, "counter": COUNTER, "horns_shut": CLOSED}.get(e.type, int(e.get("move", -1)))
	var by: int = int(e.player) if e.type == "counter" else a
	if e.type in ["hit", "throw", "counter", "horns_shut"] and by >= 0 and by < SEATS:
		struck[by][move] = int(struck[by].get(move, 0)) + times
	if e.type == "parry" and times > 0:
		_parried[[t, a]] = _ticks
	if e.type == "footstool" and times > 0:
		_blow[[t, a]] = "ko_stool"
	if e.type in ["hit", "throw"] and times > 0 and t >= 0 and t < SEATS:
		_last[[t, a]] = move
		_rows[t].append([a, int(e.get("damage", 0)), not _loose[t], str(e.get("key", ""))])
		_loose[t] = false
	if e.type in ["hit", "throw"] and times > 0:  # shortcut: a guessed blow taken back still names the KO until the next one lands
		_blow[[t, a]] = "ko_throw" if e.type == "throw" else kind(int(e.get("move", -1)))
	if e.type in DAMAGE and t >= 0 and t < SEATS:
		var d: int = int(e.get("damage", 0)) * times
		taken[t] += d
		_since[t] += d
		if a >= 0 and a < SEATS and a != t:
			dealt[a] += d
	elif e.type == "ko":
		var who: int = int(e.get("player", -1))
		if who < 0 or who >= SEATS:
			return
		falls[who] += times
		if a >= 0 and a < SEATS and a != who:
			kos[a] += times
			ko_of[a][who] += times
			_add(a, _blow.get([who, a], ""), times)
			if _since[who] >= HIGH or _since[who] < LOW:
				_add(a, "ko_high" if _since[who] >= HIGH else "ko_low", times)
			var last: Variant = _last.get([who, a], -1)
			fatal[a][last] = int(fatal[a].get(last, 0)) + times
			if e.get("line") is int and e.line in [Sim.Line.TOP, Sim.Line.BOTTOM]:
				_add(a, "ko_top" if e.line == Sim.Line.TOP else "ko_bottom", times)
		else:
			sds[who] += times
		_since[who] = 0
		var how: String = {"ko_throw": "end_throw", "ko_stool": "end_stool"}.get(_blow.get([who, a], ""), "")
		_fell.append([who, a, "end_parry" if _ticks - int(_parried.get([a, who], -ANSWER)) < ANSWER else how, _ticks])


func _add(i: int, what: String, times: int) -> void:
	if i >= 0 and i < SEATS and what != "":
		did[i][what] = int(did[i].get(what, 0)) + times


## His longest row of blows on one who could not act between them, and his hardest single one, whole %.
func best_row(i: int) -> Array:
	var most := 0
	var hard := 0
	for t in SEATS:
		var run := {}
		for row: Array in _rows[t]:
			run = {row[0]: int(run.get(row[0], 0)) + 1 if row[2] else 1}
			if row[0] == i and t != i:
				most = maxi(most, run[i])
				hard = maxi(hard, row[1])
	return [most, percent(hard)]


## What else a winner's match was worth (Records.DID): `lives` each had at its start, 0 when the clock decides.
func deeds(i: int, count: int, lives: int) -> PackedStringArray:
	var out := PackedStringArray()
	var used: Dictionary = _used[i]
	for what: String in ["jump", "special", "shield"]:
		if not used.has(what):
			out.append("no_" + what)
	if used.is_empty():
		out.append("bare")
	if not _fell.is_empty() and _fell[-1][1] == i and _fell[-1][2] != "":
		out.append(_fell[-1][2])
	if lives > 0 and count == 2:
		var left := [lives, lives]
		var worst := 0
		for fall: Array in _fell:
			left[fall[0]] -= 1
			if left[i] == 1:
				worst = maxi(worst, left[1 - i])
		if worst >= 2:
			out.append("comeback")
		if worst >= 3:
			out.append("comeback_3")
		if _fell.size() > 1 and _fell[-1][0] != _fell[-2][0] and _fell[-1][3] - _fell[-2][3] <= TOGETHER:
			out.append("both_fall")
	return out


## Moves' ids of `list` (struck, fatal) as their names in `moves`.
static func by_name(list: Dictionary, moves: Moves) -> Dictionary:
	var out := {}
	for k: Variant in list:
		var name: String = k if k is String else moves.names[k] if k >= 0 and k < moves.names.size() else ""
		if name != "" and int(list[k]) > 0:
			out[name] = int(out.get(name, 0)) + int(list[k])
	return out


## What a KO by move `id` counts as; "" for a jab, a tilt, a dash.
static func kind(id: int) -> String:
	if id >= Moves.NAMES.size():
		return "ko_special"
	return {Moves.Kind.SMASH: "ko_smash", Moves.Kind.AERIAL: "ko_air"}.get(Moves.NAME_KINDS[id], "") if id >= 0 else ""


## Whole % for the screen.
static func percent(thousandths: int) -> int:
	return (thousandths + 500) / 1000


## "Fell to Knight, himself x2, Ronin": who knocked out each of player i's line, in order; "" if none fell.
func fell_line(i: int) -> String:
	var parts := PackedStringArray()
	var run := 0  # how often the same one in a row
	for k in fell_to[i].size():
		var id: String = fell_to[i][k]
		run = run + 1 if k > 0 and id == fell_to[i][k - 1] else 1
		if run > 1:
			parts.remove_at(parts.size() - 1)
		parts.append((FighterSelect.shown(id) if id != "" else "himself") + (" x%d" % run if run > 1 else ""))
	return "Fell to " + ", ".join(parts) if not parts.is_empty() else ""


## "KO'd: Ronin x2, Knight": whom player `i` KO'd, named by `names`; "" if nobody.
func kod_line(i: int, names: PackedStringArray) -> String:
	var parts := PackedStringArray()
	for b in SEATS:
		if ko_of[i][b] > 0 and b < names.size():
			parts.append(names[b] + (" x%d" % ko_of[i][b] if ko_of[i][b] > 1 else ""))
	return "KO'd: " + ", ".join(parts) if not parts.is_empty() else ""
