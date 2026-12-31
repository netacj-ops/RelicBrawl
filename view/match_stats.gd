class_name MatchStats
extends RefCounted
## What each player did in the match, for the results (view/results_screen.gd) and `match_over`'s summary: damage dealt
## and taken, KOs, falls, self-destructs, and who KO'd whom. view/main.gd feeds it every step's events; view only.
## Online a guessed hit that a rollback takes back is taken out again by its key (withdraw()); a "ko" event only
## comes once it is confirmed (net/rollback.gd).

const SEATS := MatchRules.SEATS
const DAMAGE: PackedStringArray = ["hit", "pummel", "throw", "damage", "horns_shut"]  # the events that put % on a target

var dealt := PackedInt32Array()  # thousandths of a %, as the sim counts
var taken := PackedInt32Array()
var kos := PackedInt32Array()
var falls := PackedInt32Array()
var sds := PackedInt32Array()  # falls that nobody caused
var ko_of: Array[PackedInt32Array] = []  # ko_of[a][b]: how often a KO'd b
var _keyed := {}  # online: a guessed event by its key, so it can be taken back


func _init() -> void:
	clear()


func clear() -> void:
	ko_of.clear()
	_keyed.clear()
	for list: String in ["dealt", "taken", "kos", "falls", "sds"]:
		var zero := PackedInt32Array()
		zero.resize(SEATS)
		set(list, zero)
	for a in SEATS:
		var none := PackedInt32Array()
		none.resize(SEATS)
		ko_of.append(none)


func heard(events: Array[Dictionary]) -> void:
	for e in events:
		_count(e, 1)
		if e.has("key") and e.type in DAMAGE:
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
		else:
			sds[who] += times


## Whole % for the screen.
static func percent(thousandths: int) -> int:
	return (thousandths + 500) / 1000


## "KO'd: Ronin x2, Knight": whom player `i` KO'd, named by `names`; "" if nobody.
func kod_line(i: int, names: PackedStringArray) -> String:
	var parts := PackedStringArray()
	for b in SEATS:
		if ko_of[i][b] > 0 and b < names.size():
			parts.append(names[b] + (" x%d" % ko_of[i][b] if ko_of[i][b] > 1 else ""))
	return "KO'd: " + ", ".join(parts) if not parts.is_empty() else ""
