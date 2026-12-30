class_name Records
extends RefCounted
## What is kept for good (user://records.json): every named player's matches, wins, KOs, falls, falls nobody caused
## and time, by fighter too; the best ladder of each fighter; the hordes' bests; the trials cleared; the feats done
## (content/feats.json: id, words, record, number; a board, nothing is locked). on_match_over(summary) counts a match
## when its results open (view/main.gd's match_over). Counted: human seats with a name of their own (not "P1" to
## "P4"), online only this PC's own, never CPUs, never a replay or training. Every value read from the file is checked (clean); nothing is
## read or written headless or in a film run (path is "" there).

const FEATS := "res://content/feats.json"
const COUNTS: PackedStringArray = ["matches", "wins", "kos", "falls", "sds", "frames"]
const NAMES_MAX := 64  # players kept
const TOP := 1 << 30  # no number in the file counts higher

static var path: String = "" if DisplayServer.get_name() == "headless" or OS.has_feature("movie") else "user://records.json"  # tests point it elsewhere
static var data: Dictionary = blank()
static var notes := PackedStringArray()  # lines for the results of the match just over (ResultsScreen.notes)
static var _read := false
static var _feats: Array[Dictionary] = []
static var _flawless := false  # a named player won the match just over without losing a stock


static func blank() -> Dictionary:
	return {"players": {}, "ladder": {}, "horde": {"hundred": 0, "three": 0, "endless": 0, "merciless": 0}, "trials": [], "feats": []}


## The records, read from the file the first time they are asked for.
static func read() -> Dictionary:
	if not _read:
		load_file()
	return data


## Reads `path`: no file or a bad one = nothing kept yet.
static func load_file() -> void:
	_read = true
	data = blank()
	if path == "" or not FileAccess.file_exists(path):
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) == OK:
		data = clean(json.data)
	else:
		DirAccess.copy_absolute(path, path + ".bad")  # the next match writes over it


static func save_file() -> bool:
	if path == "":
		return false
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)  # whole first, then in the old one's place
	if file == null:
		return false
	var whole: bool = file.store_string(JSON.stringify(data))
	file.close()
	return whole and DirAccess.rename_absolute(path + ".tmp", path) == OK


## A whole number from 0 to TOP, or 0: JSON hands every number over as a float.
static func _num(v: Variant) -> int:
	if (typeof(v) != TYPE_FLOAT and typeof(v) != TYPE_INT) or v < 0 or v != floorf(v):
		return 0
	return int(minf(v, TOP))


## The ids in `raw` that are in `known`, each once.
static func _ids(raw: Variant, known: PackedStringArray) -> Array:
	var out: Array = []
	if typeof(raw) == TYPE_ARRAY:
		for id: Variant in raw:
			if typeof(id) == TYPE_STRING and id in known and not id in out:
				out.append(id)
	return out


## The file's content with every value checked: names through PlayerNames.clean, numbers through _num, only
## fighters, hordes, trials and feats the game has. Anything else is dropped.
static func clean(raw: Variant) -> Dictionary:
	var out: Dictionary = blank()
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var known := PackedStringArray()  # one off the roster keeps his too: he comes back
	for file in DirAccess.get_files_at(Sim.FIGHTERS_DIR):
		if file.ends_with(".json"):
			known.append(file.get_basename())
	var players: Variant = raw.get("players")
	if typeof(players) == TYPE_DICTIONARY:
		for key: Variant in players:
			var name: String = PlayerNames.clean(key) if typeof(key) == TYPE_STRING else ""
			var got: Variant = players[key]
			if not named(name) or typeof(got) != TYPE_DICTIONARY or out["players"].has(name) or out["players"].size() >= NAMES_MAX:
				continue
			var p: Dictionary = {"fighters": {}}
			for k in COUNTS:
				p[k] = _num(got.get(k))
			var by: Variant = got.get("fighters")
			if typeof(by) == TYPE_DICTIONARY:
				for id in known:
					if typeof(by.get(id)) == TYPE_DICTIONARY:
						p["fighters"][id] = {"matches": _num(by[id].get("matches")), "wins": _num(by[id].get("wins"))}
			out["players"][name] = p
	var ladder: Variant = raw.get("ladder")
	if typeof(ladder) == TYPE_DICTIONARY:
		for id in known:
			if typeof(ladder.get(id)) == TYPE_DICTIONARY and _num(ladder[id].get("frames")) > 0:
				out["ladder"][id] = {"stocks_lost": _num(ladder[id].get("stocks_lost")), "frames": _num(ladder[id].get("frames"))}
	var horde: Variant = raw.get("horde")
	if typeof(horde) == TYPE_DICTIONARY:
		for k in Horde.MODES:
			out["horde"][k] = _num(horde.get(k))
	out["trials"] = _ids(raw.get("trials"), Trials.ids())
	var ids := PackedStringArray()
	for f in feats():
		ids.append(f["id"])
	out["feats"] = _ids(raw.get("feats"), ids)
	return out


## True for a name of a player's own: not empty, not "P1" to "P4".
static func named(name: String) -> bool:
	return name != "" and not (name.length() == 2 and name[0] == "P" and name[1] in "1234")


## The feats' list, read once. A row without its four values is left out.
static func feats() -> Array[Dictionary]:
	if _feats.is_empty():
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(FEATS)) == OK and typeof(json.data) == TYPE_ARRAY:
			for raw: Variant in json.data:
				if typeof(raw) == TYPE_DICTIONARY and typeof(raw.get("id")) == TYPE_STRING and typeof(raw.get("words")) == TYPE_STRING \
						and typeof(raw.get("record")) == TYPE_STRING and _num(raw.get("number")) > 0:
					_feats.append(raw)
	return _feats


## True once the feat is done.
static func done(feat: String) -> bool:
	return feat in read()["feats"]


## The number a feat's `record` names: "matches", "wins", "kos" (all named players together), "fighter:<id>" (wins
## with him), "flawless" (the match just over), "ladder" (fighters it is cleared with), "ladder_clean" (and with no
## stock lost), "hundred" (cleared: 1), "three", "endless", "merciless" (best KOs), "trials" (cleared).
static func value(record: String) -> int:
	var d: Dictionary = read()
	var sum := 0
	if record in COUNTS or record.begins_with("fighter:"):
		for name: String in d["players"]:
			var p: Dictionary = d["players"][name]
			sum += int(p[record]) if record in COUNTS else int(p["fighters"].get(record.trim_prefix("fighter:"), {}).get("wins", 0))
		return sum
	match record:
		"flawless":
			return 1 if _flawless else 0
		"ladder":
			return d["ladder"].size()
		"ladder_clean":
			for id: String in d["ladder"]:
				sum += 1 if int(d["ladder"][id]["stocks_lost"]) == 0 else 0
			return sum
		"hundred":
			return 1 if int(d["horde"]["hundred"]) > 0 else 0
		"trials":
			return d["trials"].size()
	return int(d["horde"].get(record, 0))


## Frames as a time: "4:12", "1:02:03".
static func clock(frames: int) -> String:
	var s: int = frames / 60
	return "%d:%02d:%02d" % [s / 3600, s / 60 % 60, s % 60] if s >= 3600 else "%d:%02d" % [s / 60, s % 60]


## A match's results open (view/main.gd's match_over; its summary: docs of part 4). The solo mode that is on hears
## it first, then the named human seats are counted, the solo bests and the feats, `notes` is written for the
## results, and the file is saved. `own`: online, this PC's seat, the only one counted; -1 = every seat.
static func on_match_over(summary: Dictionary, own := -1, people := 1) -> void:
	notes = PackedStringArray()
	if str(summary.get("solo", "")) in ["replay", "training"]:
		return
	var d: Dictionary = read()
	SoloScreen.on_match_over(summary)
	notes = SoloScreen.notes(summary)
	var winner: int = int(summary.get("winner", -1))
	var seats: Variant = summary.get("seats")
	_flawless = false
	for seat: Variant in seats if typeof(seats) == TYPE_ARRAY else []:
		if typeof(seat) != TYPE_DICTIONARY or seat.get("cpu", true) or (own >= 0 and not _num(seat.get("seat")) in range(own, own + people)):
			continue
		var name: String = PlayerNames.clean(str(seat.get("name", "")))
		if not named(name) or (not d["players"].has(name) and d["players"].size() >= NAMES_MAX):
			continue
		if not d["players"].has(name):
			d["players"][name] = {"matches": 0, "wins": 0, "kos": 0, "falls": 0, "sds": 0, "frames": 0, "fighters": {}}
		var p: Dictionary = d["players"][name]
		var won: bool = seat["won"] if seat.get("won") is bool else winner >= 0 and _num(seat.get("seat")) == winner  # with teams the winner's whole side
		var add: Dictionary = {"matches": 1, "wins": 1 if won else 0, "kos": _num(seat.get("kos")), "falls": _num(seat.get("falls")),
				"sds": _num(seat.get("sds")), "frames": _num(summary.get("frames"))}
		for k in COUNTS:
			p[k] = mini(int(p[k]) + int(add[k]), TOP)
		var id: Variant = seat.get("fighter")
		if typeof(id) == TYPE_STRING and id in Sim.fighter_list():
			var f: Dictionary = p["fighters"].get(id, {"matches": 0, "wins": 0})
			f["matches"] = mini(int(f["matches"]) + 1, TOP)
			f["wins"] = mini(int(f["wins"]) + int(add["wins"]), TOP)
			p["fighters"][id] = f
		_flawless = _flawless or (won and int(add["falls"]) + int(add["sds"]) == 0)
	if _best(d, winner, _num(summary.get("frames"))):
		notes[-1] += "   A new best"  # as few lines as can be: with four fighters the plate has room for two
	var new := PackedStringArray()
	for f in feats():
		if not f["id"] in d["feats"] and value(f["record"]) >= _num(f["number"]):
			d["feats"].append(f["id"])
			new.append(f["words"])
	if new.size() == 1:
		notes.append("Feat: " + new[0])
	elif new.size() > 1:
		notes.append("Feats: %s, %s" % [new[0], new[1]] + (" and %d more" % (new.size() - 2) if new.size() > 2 else ""))
	_flawless = false
	save_file()


## The solo mode's result against what is kept; true for a new best.
static func _best(d: Dictionary, winner: int, frames: int) -> bool:
	match SoloScreen.kind():
		"ladder":
			var old: Dictionary = d["ladder"].get(Ladder.fighter, {})
			if Ladder.cleared and (old.is_empty() or Ladder.lost < int(old["stocks_lost"])
					or (Ladder.lost == int(old["stocks_lost"]) and Ladder.frames < int(old["frames"]))):
				d["ladder"][Ladder.fighter] = {"stocks_lost": Ladder.lost, "frames": Ladder.frames}
				return true
		"horde":
			var was: int = int(d["horde"][Horde.mode])
			if Horde.mode == "hundred":
				if Horde.kos >= Horde.GOAL and frames > 0 and (was == 0 or frames < was):
					d["horde"]["hundred"] = frames
					return true
			elif Horde.kos > was:
				d["horde"][Horde.mode] = Horde.kos
				return true
		"trial":
			if winner == 0 and not Trials.id in d["trials"]:
				d["trials"].append(Trials.id)
	return false
