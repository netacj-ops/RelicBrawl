class_name MatchStats
extends RefCounted
## What each player did in the match, for the results (view/results_screen.gd) and `match_over`'s summary: damage dealt
## and taken, KOs, falls, self-destructs, and who KO'd whom. view/main.gd feeds it every step's events; view only.
## Online a guessed hit that a rollback takes back is taken out again by its key (withdraw()); a "ko" event only
## comes once it is confirmed (net/rollback.gd).

const SEATS := MatchRules.SEATS
const DONE := {"parry": "target", "tech": "player", "walljump": "player", "footstool": "attacker", "throw": "attacker", "coup": "player"}  # who did it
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
var _keyed := {}  # online: a guessed event by its key, so it can be taken back


func _init() -> void:
	clear()


func clear() -> void:
	ko_of.clear()
	fell_to.clear()
	for i in SEATS:
		fell_to.append(PackedStringArray())
	_keyed.clear()
	_blow.clear()
	did.clear()
	for a in SEATS:
		did.append({})
	for list: String in ["dealt", "taken", "kos", "falls", "sds"]:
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
			_keyed.erase(key)


func _count(e: Dictionary, times: int) -> void:
	var t: int = int(e.get("target", -1))
	var a: int = Sim.striker(e)
	if DONE.has(e.type):
		_add(int(e.get(DONE[e.type], -1)), e.type, times)
	elif e.type == "clank":
		_add(a, "clank", times)
		_add(t, "clank", times)
	if e.type in ["hit", "throw"] and times > 0:  # shortcut: a guessed blow taken back still names the KO until the next one lands
		_blow[[t, a]] = "ko_throw" if e.type == "throw" else kind(int(e.get("move", -1)))
	if e.type in DAMAGE and t >= 0 and t < SEATS:
		var d: int = int(e.get("damage", 0)) * times
		taken[t] += d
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
			if e.get("line") is int and e.line in [Sim.Line.TOP, Sim.Line.BOTTOM]:
				_add(a, "ko_top" if e.line == Sim.Line.TOP else "ko_bottom", times)
		else:
			sds[who] += times


func _add(i: int, what: String, times: int) -> void:
	if i >= 0 and i < SEATS and what != "":
		did[i][what] = int(did[i].get(what, 0)) + times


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
