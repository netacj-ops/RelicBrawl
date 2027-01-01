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
	"ko_top", "ko_bottom", "flawless", "untouched", "online", "online_wins", "friends", "crowd", "team", "time", "stamina", "oath", "ladder_fast", "streak",
	"ignite", "ko_high", "ko_low", "comeback", "comeback_3", "both_fall", "end_throw", "end_parry", "end_stool", "no_jump", "no_special", "no_shield", "bare", "quick",
	"eight", "oath_last", "nemesis", "decisive", "finish", "minotaur", "above"]
const SUMS: PackedStringArray = ["dealt", "taken", "duels", "duels_lost"]  # a career's numbers that add up
const BESTS: PackedStringArray = ["hit", "combo", "most", "mmr", "took"]  # and those of which the best stays: a blow, a row of blows, KOs in one match, the MMR, the MMR won in one duel
const MARKS: PackedInt32Array = [10, 50, 150, 400, 1000]  # KOs with a fighter for each of his mastery marks
const LAST := 10  # matches kept
const RATED := 20  # rated ones
const RIVALS := 20  # players met online
const PREY := 3  # losses to one that make him the nemesis
const NOBODY := "P1"  # the first player's numbers while he has no name
const FAST := 10 * 3600  # frames: a ladder cleared in less counts as fast
const NAMES_MAX := 64  # players kept
const RETIRED: PackedStringArray = ["hundred", "three_20", "merciless_10", "trials_4", "trials_all"]  # feats of the hordes and trials, once done
const HORDES: PackedStringArray = ["hundred", "three", "endless", "merciless"]
const TOP := 1 << 30  # no number in the file counts higher

static var path: String = "" if DisplayServer.get_name() == "headless" or OS.has_feature("movie") else "user://records.json"  # tests point it elsewhere
static var data: Dictionary = blank()
static var notes := PackedStringArray()  # lines for the results of the match just over (ResultsScreen.notes)
static var gained := PackedStringArray()  # the feats won since this match began: on_match_over()'s and rated()'s; view/main.gd empties it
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
	var p := {"fighters": {}, "maps": {}, "did": {}, "streak": 0, "key": "", "title": "", "card": "", "pin": "", "colours": {}, "account": {}, "career": career(), "shown": [], "look": 1, "unseen": 0, "friends": {}, "looked": {"title": 0, "card": 0}}
	for k in COUNTS:
		p[k] = 0
	return p


## What a player collects beside (view/career_screen.gd), kept on this device alone. By fighter: "hits", "fatal" (by move) and "frames".
## "last": his last matches, the newest first {who, foes, map, mode, won, frames}; "rated": [MMR, moved, a duel: 1]; "rivals": a name
## as he called himself -> {won, lost, last: 1 won, 0 lost, at: the match's number}.
static func career() -> Dictionary:
	var c := {"hits": {}, "fatal": {}, "frames": {}, "last": [], "rated": [], "rivals": {}}
	for k in SUMS + BESTS:
		c[k] = 0
	return c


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
		var told := gained.duplicate()
		_look_for_feats()  # a challenge that came with an update, reached long ago
		gained = told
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
	var ids: PackedStringArray = RETIRED.duplicate()
	for f in feats():
		ids.append(f["id"])
	out["feats"] = _ids(raw.get("feats"), ids)
	var players: Variant = raw.get("players")
	if typeof(players) == TYPE_DICTIONARY:
		for key: Variant in players:
			var name: String = PlayerNames.clean(key) if typeof(key) == TYPE_STRING else ""
			var got: Variant = players[key]
			if not (named(name) or name == NOBODY) or typeof(got) != TYPE_DICTIONARY or out["players"].has(name) or out["players"].size() >= NAMES_MAX:
				continue
			var p: Dictionary = fresh()
			_clean_profile(p, got, known)
			for part: String in p["looked"]:  # how many feats were done when he last looked; a file from before knew no news
				p["looked"][part] = mini(_num(got["looked"].get(part)) if got.get("looked") is Dictionary else TOP, out["feats"].size())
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
	return out


## What a player has beside his numbers by fighter. `known`: every fighter.
static func _clean_profile(p: Dictionary, got: Dictionary, known: PackedStringArray) -> void:
	for part: Array in [["maps", StageView.IDS], ["did", DID]]:
		var from: Variant = got.get(part[0])
		for k: String in part[1] if typeof(from) == TYPE_DICTIONARY else PackedStringArray():
			if _num(from.get(k)) > 0:
				p[part[0]][k] = _num(from[k])
	p["streak"] = _num(got.get("streak"))
	_clean_career(p["career"], got.get("career"), known)
	p["shown"] = Profile.checked_shown(got.get("shown"))
	p["look"] = MatchRules._int(got.get("look"), 1, 0, Profile.LOOKS.size() - 1)
	p["unseen"] = mini(_num(got.get("unseen")), 1)  # his friends do not see whether he is there
	var others: Variant = got.get("friends")  # the server's number of each -> how he last called himself, and his card (net/friends.gd)
	if typeof(others) == TYPE_DICTIONARY:
		for id: Variant in others.keys().slice(0, 400):
			if typeof(id) == TYPE_STRING and id.is_valid_int() and typeof(others[id]) == TYPE_DICTIONARY and typeof(others[id].get("name")) == TYPE_STRING:
				p["friends"][str(int(id))] = {"name": PlayerNames.clean(others[id]["name"]), "card": Profile.checked(others[id].get("card"))}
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


static func _clean_career(c: Dictionary, raw: Variant, known: PackedStringArray) -> void:
	if typeof(raw) != TYPE_DICTIONARY:
		return
	for k in SUMS + BESTS:
		c[k] = _num(raw.get(k))
	for id in known:
		for k: String in ["hits", "fatal"]:
			var by: Variant = raw[k].get(id) if typeof(raw.get(k)) == TYPE_DICTIONARY else null
			for move: Variant in by.keys().slice(0, 64) if typeof(by) == TYPE_DICTIONARY else []:
				if typeof(move) == TYPE_STRING and move.length() <= 24 and move.is_valid_identifier() and _num(by[move]) > 0:
					c[k].get_or_add(id, {})[move] = _num(by[move])
		if typeof(raw.get("frames")) == TYPE_DICTIONARY and _num(raw["frames"].get(id)) > 0:
			c["frames"][id] = _num(raw["frames"][id])
	for m: Variant in raw["last"].slice(0, LAST) if typeof(raw.get("last")) == TYPE_ARRAY else []:
		if typeof(m) == TYPE_DICTIONARY and typeof(m.get("who")) == TYPE_STRING and m["who"] in known:
			c["last"].append({"who": m["who"], "foes": Array(m["foes"]).slice(0, MatchRules.SEATS).filter(func(f: Variant) -> bool: return typeof(f) == TYPE_STRING and f in known) if typeof(m.get("foes")) == TYPE_ARRAY else [],
				"map": m["map"] if typeof(m.get("map")) == TYPE_STRING and m["map"] in StageView.IDS else "", "mode": mini(_num(m.get("mode")), 9), "won": mini(_num(m.get("won")), 1), "frames": _num(m.get("frames"))})
	for m: Variant in raw["rated"].slice(0, RATED) if typeof(raw.get("rated")) == TYPE_ARRAY else []:
		if typeof(m) == TYPE_ARRAY and m.size() == 3:
			c["rated"].append([mini(_num(m[0]), 99999), (-1 if str(m[1]).begins_with("-") else 1) * mini(_num(absf(m[1])) if typeof(m[1]) in [TYPE_FLOAT, TYPE_INT] else 0, 99999), mini(_num(m[2]), 1)])
	if typeof(raw.get("rivals")) == TYPE_DICTIONARY:
		for name: Variant in raw["rivals"]:
			var r: Variant = raw["rivals"][name]
			if typeof(name) == TYPE_STRING and PlayerNames.clean(name) == name and named(name) and typeof(r) == TYPE_DICTIONARY and c["rivals"].size() < RIVALS:
				c["rivals"][name] = {"won": _num(r.get("won")), "lost": _num(r.get("lost")), "last": mini(_num(r.get("last")), 1), "at": _num(r.get("at"))}


## True for a name of a player's own: not empty, not "P1" to "P4".
static func named(name: String) -> bool:
	return name != "" and not (name.length() == 2 and name[0] == "P" and name[1] in "1234")


## The feats' list, read once. A row without its four values is left out, and one whose part ("needs", a file) the game does not have yet.
static func feats() -> Array[Dictionary]:
	if _feats.is_empty():
		var json := JSON.new()
		var lineup: String = (load("res://view/rules_screen.gd") as Script).get_script_constant_map().get("LINEUP_NAME", "Blood Oath")  # what the mode is called on the screen
		if json.parse(FileAccess.get_file_as_string(FEATS)) == OK and typeof(json.data) == TYPE_ARRAY:
			for raw: Variant in json.data:
				if typeof(raw) == TYPE_DICTIONARY and typeof(raw.get("id")) == TYPE_STRING and typeof(raw.get("words")) == TYPE_STRING \
						and typeof(raw.get("record")) == TYPE_STRING and _num(raw.get("number")) > 0 and (not raw.has("needs") or ResourceLoader.exists(raw["needs"]) or FileAccess.file_exists(raw["needs"])):
					raw["rarity"] = clampi(int(raw.get("rarity", 0)), 0, Rarity.INKS.size() - 1)
					raw["words"] = raw["words"].format({"lineup": lineup})
					_feats.append(raw)
	return _feats


## The title feat `id` gives, "" if none or no such feat.
static func title_of(id: String) -> String:
	for f in feats():
		if f["id"] == id:
			return f.get("title", "")
	return ""


## The name of what feat `id` gives: its title or its card.
static func gives(id: String) -> String:
	for f in feats():
		if f["id"] == id:
			return f.get("title", Profile.CARDS.get(f.get("card"), [f["words"]])[0])
	return ""


## True once the feat is done.
static func done(feat: String) -> bool:
	return feat in read()["feats"]


## The number a feat's `record` names, all players here together: one of COUNTS or DID ("streak": the longest of them), "fighter:<id>"
## and "kos:<id>" (wins and KOs with him), "map:<id>" (wins there), "fighters_won", "maps_won" (how many different ones), "ladder"
## (fighters it is cleared with), "ladder_clean" (and with no stock lost), "move:<id>:<moves, + between>" (blows landed with them), one of a
## career's SUMS or BESTS, "fighters_150" (with 150 KOs each), "one_fighter" (the most KOs with one), "titles" (won).
static func value(record: String) -> int:
	var d: Dictionary = read()
	if record in ["ladder", "ladder_clean"]:
		return d["ladder"].values().filter(func(run: Dictionary) -> bool: return record == "ladder" or int(run["stocks_lost"]) == 0).size()
	var sum := 0
	var won := {}
	var of: String = record.get_slice(":", 1)
	if record == "titles":
		return feats().filter(func(f: Dictionary) -> bool: return f.has("title") and f["id"] in d["feats"]).size()
	var with := {}
	for p: Dictionary in d["players"].values():
		var c: Dictionary = p.get("career", {})
		if record == "streak":
			sum = maxi(sum, int(p.get("did", {}).get(record, 0)))
		elif record in BESTS:
			sum = maxi(sum, int(c.get(record, 0)))
		elif record in SUMS:
			sum += int(c.get(record, 0))
		elif record in ["fighters_150", "one_fighter"]:
			for id: String in p["fighters"]:
				with[id] = int(with.get(id, 0)) + int(p["fighters"][id].get("kos", 0))
		elif record.begins_with("move:"):
			for move in record.get_slice(":", 2).split("+"):
				sum += int(c.get("hits", {}).get(of, {}).get(move, 0))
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
	if record == "fighters_150":
		return with.keys().filter(func(id: String) -> bool: return id in Ladder.roster() and with[id] >= 150).size()
	if record == "one_fighter":
		return with.values().max() if not with.is_empty() else 0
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
	_look_for_feats()
	save_file()


## The feats the numbers reach now: done, and told in `gained`.
static func _look_for_feats() -> void:
	var d: Dictionary = read()
	for f in feats():
		if not f["id"] in d["feats"] and value(f["record"]) >= _num(f["number"]):
			d["feats"].append(f["id"])
			gained.append(f["id"])


## A fight for rating the room has settled (net/rated.gd): `result` 1 won, 0 lost, `moved` points, to `now`; `above`: how much higher the
## other stood. Called once for each.
static func rated(name: String, result: int, moved: int, now: int, duel: bool, above := 0) -> void:
	var p: Dictionary = entry(name, name == Profile.name_of())
	if p.is_empty():
		return
	var c: Dictionary = p["career"]
	now = clampi(now, 0, 99999)
	moved = clampi(absi(moved), 0, 99999)
	c["rated"].push_front([now, moved if result == 1 else -moved, int(duel)])
	c["rated"] = c["rated"].slice(0, RATED)
	c["mmr"] = maxi(int(c["mmr"]), now)
	if duel:
		c["duels" if result == 1 else "duels_lost"] += 1
		if result == 1:
			c["took"] = maxi(int(c["took"]), moved)
	if result == 1 and above >= 300:
		p["did"]["above"] = int(p["did"].get("above", 0)) + 1
	_look_for_feats()
	save_file()


## How many mastery marks that many KOs with a fighter are.
static func marks(kos: int) -> int:
	return Array(MARKS).filter(func(n: int) -> bool: return kos >= n).size()


## Who beat this career's player the most online, at least PREY times and more than he lost; "": nobody. `prey`: whom he beat so.
static func nemesis(c: Dictionary, prey := false) -> String:
	var mine: String = "won" if prey else "lost"
	var top := ""
	for name: String in c["rivals"]:
		var r: Dictionary = c["rivals"][name]
		if r[mine] >= PREY and r[mine] > r["lost" if prey else "won"] and (top == "" or r[mine] > c["rivals"][top][mine]):
			top = name
	return top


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
	var mode: int = _num(summary.get("mode"))
	if mode == MatchRules.Mode.STAMINA:  # his HP ran out: nobody flew
		did.erase("ko_high")
		did.erase("ko_low")
	_collect(p, seat, summary, won, online, seats, did)
	p["streak"] = int(p["streak"]) + 1 if won else 0
	if won:
		var solo: bool = str(summary.get("solo", "")) != ""
		var clean_win: bool = int(add["falls"]) + int(add["sds"]) == 0
		for one: Array in [["flawless", clean_win], ["untouched", clean_win and _num(seat.get("taken")) == 0], ["online_wins", online],
				["friends", not online and seats.filter(func(s: Dictionary) -> bool: return not s.get("cpu", true)).size() > 1],
				["crowd", seats.size() >= 4 and not solo], ["team", summary.get("teams") == true], ["time", mode == MatchRules.Mode.TIME and not solo],
				["quick", _num(summary.get("frames")) in range(1, 3600)], ["eight", seats.size() >= 8], ["decisive", summary.get("decisive") == true], ["finish", summary.get("finish") == true],
				["minotaur", seats.any(func(s: Dictionary) -> bool: return s.get("fighter") == "minotaur" and s != seat)],
				["stamina", mode == MatchRules.Mode.STAMINA], ["oath", mode == MatchRules.Mode.LINEUP],
				["ladder_fast", SoloScreen.kind() == "ladder" and Ladder.cleared and Ladder.frames < FAST]]:
			if one[1]:
				did[one[0]] = 1
		for deed: String in seat.get("deeds", []):
			did[deed] = 1
			if deed == "comeback_3" and mode == MatchRules.Mode.LINEUP:
				did["oath_last"] = 1
		if summary.get("stage") in StageView.IDS:
			p["maps"][summary["stage"]] = mini(int(p["maps"].get(summary["stage"], 0)) + 1, TOP)
	for k: String in did:
		if k in DID and _num(did[k]) > 0:
			p["did"][k] = mini(int(p["did"].get(k, 0)) + _num(did[k]), TOP)
	if int(p["streak"]) > int(p["did"].get("streak", 0)):
		p["did"]["streak"] = p["streak"]


## The same match into his career, and the one line the results tell of it: a mark, his longest row of wins, his best of something.
static func _collect(p: Dictionary, seat: Dictionary, summary: Dictionary, won: bool, online: bool, seats: Array, did: Dictionary) -> void:
	var c: Dictionary = p["career"]
	var row: Array = seat.get("row", [0, 0])
	var news := ""
	for one: Array in [["most", _num(seat.get("kos")), "Most KOs in a fight: %d"], ["hit", _num(row[1]), "Hardest blow yet: %d%%"], ["combo", _num(row[0]), "Longest row of blows: %d"]]:
		if one[1] > int(c[one[0]]):
			if int(c[one[0]]) > 0:
				news = one[2] % one[1]
			c[one[0]] = mini(one[1], TOP)
	for k: String in ["dealt", "taken"]:
		c[k] = mini(int(c[k]) + _num(seat.get(k)), TOP)
	if won and int(p["streak"]) >= maxi(int(p["did"].get("streak", 0)), 2):  # on_match_over counts this one after
		news = "Longest row of wins: %d" % (int(p["streak"]) + 1)
	var id: Variant = seat.get("fighter")
	if typeof(id) != TYPE_STRING or not id in Sim.fighter_list():
		return
	c["frames"][id] = mini(int(c["frames"].get(id, 0)) + _num(summary.get("frames")), TOP)
	if _num(summary.get("mode")) != MatchRules.Mode.LINEUP:  # there the moves are of several fighters
		for part: Array in [["hits", "moves"], ["fatal", "fatal"]]:
			for move: String in seat.get(part[1], {}):
				var by: Dictionary = c[part[0]].get_or_add(id, {})
				by[move] = mini(int(by.get(move, 0)) + _num(seat[part[1]][move]), TOP)
	var kos: int = int(p["fighters"].get(id, {}).get("kos", 0))
	var mark: int = marks(kos)
	if mark > marks(kos - _num(seat.get("kos"))):
		news = "%s: %s mark" % [FighterSelect.shown(id), ["First", "Second", "Third", "Fourth", "Last"][mark - 1]]
	var others: Array = seats.filter(func(s: Dictionary) -> bool: return s != seat)
	c["last"].push_front({"who": id, "foes": others.map(func(s: Dictionary) -> String: return str(s.get("fighter", ""))), "map": str(summary.get("stage", "")),
		"mode": _num(summary.get("mode")), "won": int(won), "frames": _num(summary.get("frames"))})
	c["last"] = c["last"].slice(0, LAST)
	if online:
		var worst: String = nemesis(c)
		for s: Dictionary in others:
			var name: String = PlayerNames.clean(str(s.get("name", "")))
			if s.get("cpu", true) or not named(name) or not (won or s.get("won", _num(s.get("seat")) == int(summary.get("winner", -1)))):
				continue
			if won and name == worst:
				did["nemesis"] = 1
			var r: Dictionary = c["rivals"].get_or_add(name, {"won": 0, "lost": 0, "last": 0, "at": 0})
			r["won" if won else "lost"] += 1
			r["last"] = int(won)
			r["at"] = int(p["matches"])
			if c["rivals"].size() > RIVALS:  # the one met least, the longest ago, makes room
				var least: String = c["rivals"].keys().filter(func(n: String) -> bool: return n != name).reduce(func(a: String, b: String) -> String:
					var x: Dictionary = c["rivals"][a]
					var y: Dictionary = c["rivals"][b]
					return a if (x["won"] + x["lost"]) * TOP + x["at"] < (y["won"] + y["lost"]) * TOP + y["at"] else b)
				c["rivals"].erase(least)
	if news != "" and notes.size() < 2:
		notes.append(news)


## A cleared ladder against the best one kept with that fighter; true for a new best.
static func _best(d: Dictionary) -> bool:
	if SoloScreen.kind() != "ladder" or not Ladder.cleared:
		return false
	var old: Dictionary = d["ladder"].get(Ladder.fighter, {})
	if not old.is_empty() and (Ladder.lost > int(old["stocks_lost"]) or (Ladder.lost == int(old["stocks_lost"]) and Ladder.frames >= int(old["frames"]))):
		return false
	d["ladder"][Ladder.fighter] = {"stocks_lost": Ladder.lost, "frames": Ladder.frames}
	return true
