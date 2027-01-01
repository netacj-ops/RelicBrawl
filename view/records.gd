class_name Records
extends RefCounted
## What is kept for good (user://records.json): every named player's matches, wins, KOs, falls, falls nobody caused
## and time, by fighter and by map, what he did in them (DID), and his profile (view/profile.gd: a silent key, the title,
## card and colours he wears); the best ladder (Conquest on the screen) of each fighter; the feats done, each of which gives
## a title or a card (content/feats.json: id, words, record, number, of: its page, title or card). What the hordes and trials of older
## versions left in the file ("horde", "trials", RETIRED) stays in it, unshown. on_match_over(summary) counts a match
## when its results open (view/main.gd's match_over). Counted: human seats with a name of their own (not "P1" to
## "P4"), and the first player here even without one (NOBODY, until he takes a name), online only this PC's own, never CPUs, never a replay or training. Every value read from the file is checked (clean); nothing is
## read or written headless or in a film run (path is "" there).

const FEATS := "res://content/feats.json"
const COUNTS: PackedStringArray = ["matches", "wins", "kos", "falls", "sds", "frames"]
## Counted for each player: from the fight's events (view/match_stats.gd), then by on_match_over(). "streak": his longest row of wins.
const DID: PackedStringArray = ["parry", "tech", "throw", "footstool", "walljump", "clank", "coup", "ko_smash", "ko_air", "ko_special", "ko_throw",
	"ko_top", "ko_bottom", "flawless", "untouched", "online", "online_wins", "friends", "crowd", "team", "time", "stamina", "oath", "ladder_fast", "streak"]
const NOBODY := "P1"  # the first player's numbers while he has no name
const FAST := 10 * 3600  # frames: a ladder cleared in less counts as fast
const NAMES_MAX := 64  # players kept
const RETIRED: PackedStringArray = ["hundred", "three_20", "merciless_10", "trials_4", "trials_all"]  # feats of the hordes and trials, once done
const HORDES: PackedStringArray = ["hundred", "three", "endless", "merciless"]
const TOP := 1 << 30  # no number in the file counts higher

static var path: String = "" if DisplayServer.get_name() == "headless" or OS.has_feature("movie") else "user://records.json"  # tests point it elsewhere
static var data: Dictionary = blank()
static var notes := PackedStringArray()  # lines for the results of the match just over (ResultsScreen.notes)
static var won := ""  # "title" or "card": what that match gave, until the results have sounded it
static var _read := false
static var _feats: Array[Dictionary] = []


static func blank() -> Dictionary:
	return {"players": {}, "ladder": {}, "horde": {"hundred": 0, "three": 0, "endless": 0, "merciless": 0}, "trials": [], "feats": []}


## The records, read from the file the first time they are asked for.
static func read() -> Dictionary:
	if not _read:
		load_file()
	return data


## A player nobody has counted yet.
static func fresh() -> Dictionary:
	var p := {"fighters": {}, "maps": {}, "did": {}, "streak": 0, "key": "", "title": "", "card": "", "pin": "", "colours": {}, "account": {}}
	for k in COUNTS:
		p[k] = 0
	return p


## The player called `name`, made when he is new; {} when the file is full. `mine`: the first player here: the first
## name he takes keeps what he did before he had one.
static func entry(name: String, mine := false) -> Dictionary:
	var all: Dictionary = read()["players"]
	if not all.has(name):
		if mine and name != NOBODY and all.has(NOBODY):
			all[name] = all[NOBODY]
			all.erase(NOBODY)
		elif all.size() >= NAMES_MAX:
			return {}
		else:
			all[name] = fresh()
	var p: Dictionary = all[name]
	p.merge(fresh())  # one from before the profiles has no such lines
	if p["key"] == "":
		p["key"] = Crypto.new().generate_random_bytes(16).hex_encode()
	return p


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
## fighters and feats the game has or had. Anything else is dropped.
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
			if not (named(name) or name == NOBODY) or typeof(got) != TYPE_DICTIONARY or out["players"].has(name) or out["players"].size() >= NAMES_MAX:
				continue
			var p: Dictionary = fresh()
			_clean_profile(p, got, known)
			for k in COUNTS:
				p[k] = _num(got.get(k))
			var by: Variant = got.get("fighters")
			if typeof(by) == TYPE_DICTIONARY:
				for id in known:
					if typeof(by.get(id)) == TYPE_DICTIONARY:
						p["fighters"][id] = {"matches": _num(by[id].get("matches")), "wins": _num(by[id].get("wins")), "kos": _num(by[id].get("kos"))}
			out["players"][name] = p
	var ladder: Variant = raw.get("ladder")
	if typeof(ladder) == TYPE_DICTIONARY:
		for id in known:
			if typeof(ladder.get(id)) == TYPE_DICTIONARY and _num(ladder[id].get("frames")) > 0:
				out["ladder"][id] = {"stocks_lost": _num(ladder[id].get("stocks_lost")), "frames": _num(ladder[id].get("frames"))}
	var horde: Variant = raw.get("horde")
	if typeof(horde) == TYPE_DICTIONARY:
		for k in HORDES:
			out["horde"][k] = _num(horde.get(k))
	var trials: Variant = raw.get("trials")
	if typeof(trials) == TYPE_ARRAY:
		for id: Variant in trials.slice(0, 16):
			if typeof(id) == TYPE_STRING and id.length() <= 24 and id.is_valid_identifier() and not id in out["trials"]:
				out["trials"].append(id)
	var ids: PackedStringArray = RETIRED.duplicate()
	for f in feats():
		ids.append(f["id"])
	out["feats"] = _ids(raw.get("feats"), ids)
	return out


## What a player has beside his numbers by fighter. `known`: every fighter.
static func _clean_profile(p: Dictionary, got: Dictionary, known: PackedStringArray) -> void:
	for part: Array in [["maps", StageView.IDS], ["did", DID]]:
		var from: Variant = got.get(part[0])
		for k: String in part[1] if typeof(from) == TYPE_DICTIONARY else PackedStringArray():
			if _num(from.get(k)) > 0:
				p[part[0]][k] = _num(from[k])
	p["streak"] = _num(got.get("streak"))
	var key: Variant = got.get("key")
	if typeof(key) == TYPE_STRING and key.length() == 32 and key.is_valid_hex_number():
		p["key"] = key
	for k: String in ["title", "card"]:
		if typeof(got.get(k)) == TYPE_STRING and (Profile.CARDS.has(got[k]) if k == "card" else title_of(got[k]) != ""):
			p[k] = got[k]
	if typeof(got.get("pin")) == TYPE_STRING and got["pin"] in known:
		p["pin"] = got["pin"]
	var account: Variant = got.get("account")  # his copy on our server: how new it is, and whether he wants none
	if typeof(account) == TYPE_DICTIONARY and not account.is_empty():
		p["account"] = {"rev": _num(account.get("rev")), "off": typeof(account.get("off")) == TYPE_BOOL and account["off"]}
	var cloth: Variant = got.get("colours")
	if typeof(cloth) == TYPE_DICTIONARY:
		for id in known:
			if typeof(cloth.get(id)) == TYPE_STRING and cloth[id].length() <= 24:
				p["colours"][id] = cloth[id]


## True for a name of a player's own: not empty, not "P1" to "P4".
static func named(name: String) -> bool:
	return name != "" and not (name.length() == 2 and name[0] == "P" and name[1] in "1234")


## The feats' list, read once. A row without its four values is left out.
static func feats() -> Array[Dictionary]:
	if _feats.is_empty():
		var json := JSON.new()
		var lineup: String = (load("res://view/rules_screen.gd") as Script).get_script_constant_map().get("LINEUP_NAME", "Blood Oath")  # what the mode is called on the screen
		if json.parse(FileAccess.get_file_as_string(FEATS)) == OK and typeof(json.data) == TYPE_ARRAY:
			for raw: Variant in json.data:
				if typeof(raw) == TYPE_DICTIONARY and typeof(raw.get("id")) == TYPE_STRING and typeof(raw.get("words")) == TYPE_STRING \
						and typeof(raw.get("record")) == TYPE_STRING and _num(raw.get("number")) > 0:
					raw["words"] = raw["words"].format({"lineup": lineup})
					_feats.append(raw)
	return _feats


## The title feat `id` gives, "" if none or no such feat.
static func title_of(id: String) -> String:
	for f in feats():
		if f["id"] == id:
			return f.get("title", "")
	return ""


## True once the feat is done.
static func done(feat: String) -> bool:
	return feat in read()["feats"]


## The number a feat's `record` names, all players here together: one of COUNTS or DID ("streak": the longest of them), "fighter:<id>"
## and "kos:<id>" (wins and KOs with him), "map:<id>" (wins there), "fighters_won", "maps_won" (how many different ones), "ladder"
## (fighters it is cleared with), "ladder_clean" (and with no stock lost).
static func value(record: String) -> int:
	var d: Dictionary = read()
	if record in ["ladder", "ladder_clean"]:
		return d["ladder"].values().filter(func(run: Dictionary) -> bool: return record == "ladder" or int(run["stocks_lost"]) == 0).size()
	var sum := 0
	var won := {}
	var of: String = record.get_slice(":", 1)
	for p: Dictionary in d["players"].values():
		if record == "streak":
			sum = maxi(sum, int(p.get("did", {}).get(record, 0)))
		elif record in DID:
			sum += int(p.get("did", {}).get(record, 0))
		elif record in COUNTS:
			sum += int(p[record])
		elif record.begins_with("fighter:"):
			sum += int(p["fighters"].get(of, {}).get("wins", 0))
		elif record.begins_with("kos:"):
			sum += int(p["fighters"].get(of, {}).get("kos", 0))
		elif record.begins_with("map:"):
			sum += int(p.get("maps", {}).get(of, 0))
		elif record == "fighters_won":
			for id: String in p["fighters"]:
				if int(p["fighters"][id]["wins"]) > 0:
					won[id] = true
		elif record == "maps_won":
			won.merge(p.get("maps", {}))
	return sum + won.size()


## Frames as a time: "4:12", "1:02:03".
static func clock(frames: int) -> String:
	var s: int = frames / 60
	return "%d:%02d:%02d" % [s / 3600, s / 60 % 60, s % 60] if s >= 3600 else "%d:%02d" % [s / 60, s % 60]


## A match's results open (view/main.gd's match_over; its summary: docs of part 4). The solo mode that is on hears
## it first, then the named human seats are counted, the solo bests and the feats, `notes` is written for the
## results, and the file is saved. `own`: online, this PC's seat, the only one counted; -1 = every seat.
static func on_match_over(summary: Dictionary, own := -1, people := 1) -> void:
	notes = PackedStringArray()
	won = ""
	if str(summary.get("solo", "")) in ["replay", "training"]:
		return
	var d: Dictionary = read()
	SoloScreen.on_match_over(summary)
	notes = SoloScreen.notes(summary)
	var me: int = maxi(own, 0)  # the first player here
	var seats: Array = []
	for seat: Variant in summary["seats"] if typeof(summary.get("seats")) == TYPE_ARRAY else []:
		if typeof(seat) == TYPE_DICTIONARY:
			seats.append(seat)
	var counted := {}
	for seat: Dictionary in seats:
		if seat.get("cpu", true) or (own >= 0 and not _num(seat.get("seat")) in range(own, own + people)):
			continue
		var name: String = PlayerNames.clean(str(seat.get("name", "")))
		if not named(name):
			if _num(seat.get("seat")) != me:
				continue
			name = NOBODY
		if counted.has(name):
			continue  # two of one name in a fight: the second is somebody else
		counted[name] = true
		var p: Dictionary = entry(name, _num(seat.get("seat")) == me)
		if not p.is_empty():
			_count(p, seat, summary, own >= 0, seats)
	if _best(d):
		notes[-1] += "   A new best"  # as few lines as can be: with four fighters the plate has room for two
	var new := PackedStringArray()
	for f in feats():
		if not f["id"] in d["feats"] and value(f["record"]) >= _num(f["number"]):
			d["feats"].append(f["id"])
			won = "card" if f.has("card") or won == "card" else "title"
			new.append(f["title"] if f.has("title") else Profile.CARDS.get(f.get("card"), [f["words"]])[0])
	if new.size() == 1:
		notes.append("Feat: " + new[0])
	elif new.size() > 1:
		notes.append("Feats: %s, %s" % [new[0], new[1]] + (" and %d more" % (new.size() - 2) if new.size() > 2 else ""))
	save_file()


## One player's match into his numbers.
static func _count(p: Dictionary, seat: Dictionary, summary: Dictionary, online: bool, seats: Array) -> void:
	var winner: int = int(summary.get("winner", -1))
	var won: bool = seat["won"] if seat.get("won") is bool else winner >= 0 and _num(seat.get("seat")) == winner  # with teams the winner's whole side
	var add: Dictionary = {"matches": 1, "wins": 1 if won else 0, "kos": _num(seat.get("kos")), "falls": _num(seat.get("falls")),
			"sds": _num(seat.get("sds")), "frames": _num(summary.get("frames"))}
	for k in COUNTS:
		p[k] = mini(int(p[k]) + int(add[k]), TOP)
	var id: Variant = seat.get("fighter")  # shortcut: in a match of whole lines all goes to the first of his; split it by who stood there if that is missed
	if typeof(id) == TYPE_STRING and id in Sim.fighter_list():
		var f: Dictionary = p["fighters"].get_or_add(id, {"matches": 0, "wins": 0, "kos": 0})
		for k: String in ["matches", "wins", "kos"]:
			f[k] = mini(int(f.get(k, 0)) + int(add[k]), TOP)
	var did: Dictionary = (seat["did"] as Dictionary).duplicate() if seat.get("did") is Dictionary else {}
	if online:
		did["online"] = 1
	p["streak"] = int(p["streak"]) + 1 if won else 0
	if won:
		var mode: int = _num(summary.get("mode"))
		var solo: bool = str(summary.get("solo", "")) != ""
		var clean_win: bool = int(add["falls"]) + int(add["sds"]) == 0
		for one: Array in [["flawless", clean_win], ["untouched", clean_win and _num(seat.get("taken")) == 0], ["online_wins", online],
				["friends", not online and seats.filter(func(s: Dictionary) -> bool: return not s.get("cpu", true)).size() > 1],
				["crowd", seats.size() >= 4 and not solo], ["team", summary.get("teams") == true], ["time", mode == MatchRules.Mode.TIME and not solo],
				["stamina", mode == MatchRules.Mode.STAMINA], ["oath", mode == MatchRules.Mode.LINEUP],
				["ladder_fast", SoloScreen.kind() == "ladder" and Ladder.cleared and Ladder.frames < FAST]]:
			if one[1]:
				did[one[0]] = 1
		if summary.get("stage") in StageView.IDS:
			p["maps"][summary["stage"]] = mini(int(p["maps"].get(summary["stage"], 0)) + 1, TOP)
	for k: String in did:
		if k in DID and _num(did[k]) > 0:
			p["did"][k] = mini(int(p["did"].get(k, 0)) + _num(did[k]), TOP)
	if int(p["streak"]) > int(p["did"].get("streak", 0)):
		p["did"]["streak"] = p["streak"]


## A cleared ladder against the best one kept with that fighter; true for a new best.
static func _best(d: Dictionary) -> bool:
	if SoloScreen.kind() != "ladder" or not Ladder.cleared:
		return false
	var old: Dictionary = d["ladder"].get(Ladder.fighter, {})
	if not old.is_empty() and (Ladder.lost > int(old["stocks_lost"]) or (Ladder.lost == int(old["stocks_lost"]) and Ladder.frames >= int(old["frames"]))):
		return false
	d["ladder"][Ladder.fighter] = {"stocks_lost": Ladder.lost, "frames": Ladder.frames}
	return true
