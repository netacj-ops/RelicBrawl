class_name RecordsScreen
extends Menu.ListScreen
## The Archive's two lists of view/records.gd. Records, three pages: a line a named player, most matches first; the
## ladder's best run with each fighter; the hordes and the trials. Feats: every feat, the done ones lit; nothing is locked.

const ROWS := 6  # shortcut: only the players with the most matches are shown, give them more pages if more are wanted
const FEATS_A_PAGE := 8
const PLAYER_COLUMNS := {"Matches": 340.0, "Wins": 410.0, "KOs": 480.0, "Falls": 556.0, "SD": 612.0}  # where each ends
const LADDER_COLUMNS := {"Stocks lost": 420.0, "Time": 570.0}

var _feats: bool
var _entries: Array[Dictionary] = []


func _init(feats: bool) -> void:
	_feats = feats
	super("FEATS" if feats else "RECORDS", "pyramid" if feats else "swamp", "gladiator")
	confirms = false
	if feats:
		pitch = 48.0
		for f in Records.feats():
			row(f["words"])
		pages = PackedInt32Array(range(0, lines.size(), FEATS_A_PAGE))
		return
	top = 112.0
	pitch = 47.0  # eight fighters clear of the page mark
	pages.clear()
	besides = PackedStringArray(["", "ladder", "solo"])
	for page: Array in entries(Records.read()):
		pages.append(_entries.size())
		for e: Dictionary in page:
			_entries.append(e)
			row("%s  %s" % [e.name, "  ".join(PackedStringArray(e.cells))])


## The three pages' lines: {name, cells (a column each), who (the fighter shown with it, "" = any), time}.
static func entries(d: Dictionary) -> Array[Array]:
	var players: Array = []
	var names: Array = d["players"].keys()
	names.sort_custom(func(a: String, b: String) -> bool:
		return int(d["players"][a]["matches"]) > int(d["players"][b]["matches"]) or (d["players"][a]["matches"] == d["players"][b]["matches"] and a < b))
	for name: String in names.slice(0, ROWS):
		var p: Dictionary = d["players"][name]
		var most := ""
		for id: String in p["fighters"]:
			if most == "" or int(p["fighters"][id]["matches"]) > int(p["fighters"][most]["matches"]):
				most = id
		var cells: Array = ["matches", "wins", "kos", "falls", "sds"].map(func(of: String) -> String: return str(int(p[of])))
		players.append({name = name, cells = cells, who = most, time = Records.clock(p["frames"])})
	if players.is_empty():
		players.append({name = "No matches yet", cells = [], who = "", time = ""})
	var ladder: Array = []
	for id in Ladder.roster():
		var best: Variant = d["ladder"].get(id)
		ladder.append({name = FighterSelect.shown(id), who = id, time = "",
				cells = ["-", "-"] if best == null else [str(int(best["stocks_lost"])), Records.clock(best["frames"])]})
	var h: Dictionary = d["horde"]
	var solo: Array = [{name = Horde.NAMES[0], cells = [Records.clock(h["hundred"]) if int(h["hundred"]) > 0 else "-"], who = "", time = ""}]
	for k in range(1, Horde.MODES.size()):
		solo.append({name = Horde.NAMES[k], cells = ["%d KOs" % h[Horde.MODES[k]]], who = "", time = ""})
	solo.append({name = "Trials", cells = ["%d of %d" % [d["trials"].size(), Trials.list().size()]], who = "", time = ""})
	return [players, ladder, solo]


func who_of(k: int) -> String:
	return "" if _feats else String(_entries[k].who)


func _columns(p: int) -> Dictionary:
	return [PLAYER_COLUMNS, LADDER_COLUMNS, {"": 590.0}][p]


## The columns' names, and under the fighter what the chosen player is known by.
func draw_head(p: int) -> void:
	if _feats:
		return
	var e: Dictionary = _entries[chosen]
	if not e.cells.is_empty():
		for of: String in _columns(p):
			draw_right(_columns(p)[of], 95.0, of, QUIET)
	elif p == 0:
		_pixels(LABEL_X, 180.0, "Pick a name on the fighter select", QUIET)
	if e.time == "":
		return
	if e.who != "":
		_middle(438.0, "Most played")
		var known: String = FighterSelect.shown(e.who)
		_carve(_feet.x - _wide(known, 26) / 2.0, 463.0, known, 26, Tempest.PLAQUE_INK)
	_middle(490.0, "Time " + e.time)


func _middle(y: float, text: String) -> void:
	_pixels(_feet.x - _width(text) / 2.0, y, text, Tempest.CREAM)


func draw_line(k: int, r: Rect2, on: bool) -> void:
	var ink: Color = Tempest.PLAQUE_INK if on else Tempest.CREAM
	if _feats:
		var f: Dictionary = Records.feats()[k]
		var lit: bool = Records.done(f["id"])
		_pixels(LABEL_X, r.get_center().y, f["words"], Tempest.PLAQUE_INK if lit else (Color("d6b684") if on else QUIET))
		return
	var e: Dictionary = _entries[k]
	var ends: Array = _columns(page_of(k)).values()
	draw_word(r, e.name, 26, ink, LABEL_X, 276.0 if page_of(k) == 0 and not e.cells.is_empty() else 400.0)
	for i in e.cells.size():
		draw_right(ends[i], r.get_center().y, e.cells[i], ink)
