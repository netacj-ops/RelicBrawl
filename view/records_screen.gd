class_name RecordsScreen
extends Menu.ListScreen
## The Archive's two lists of view/records.gd. Records, three pages: a line a named player, most matches first; the
## ladder's best run with each fighter; the hordes and the trials. Challenges: every feat (`only` "title": those that give one), by
## how rare what they give is, how far he is, and what it gives; confirm on a done one wears its title or card, and on the title
## worn puts it among the three his page shows off, or takes it away again.

const ROWS := 6  # shortcut: only the players with the most matches are shown, give them more pages if more are wanted
const FEATS_A_PAGE := 9
const PLAYER_COLUMNS := {"Matches": 340.0, "Wins": 410.0, "KOs": 480.0, "Falls": 556.0, "SD": 612.0}  # where each ends
const KNOWN_Y := 400.0
const GIVES_Y := 456.0  # what the chosen challenge gives
const LADDER_COLUMNS := {"Stocks lost": 420.0, "Time": 570.0}

var _feats: bool
var _entries: Array[Dictionary] = []
var _list: Array[Dictionary] = []  # the feats shown
var _have := PackedInt32Array()  # each feat's number so far


func _init(feats: bool, only := "") -> void:
	_feats = feats
	super("TITLES" if only == "title" else "CHALLENGES" if feats else "RECORDS", "huscarl")
	if feats:
		top = 108.0
		pitch = 36.0
		pages.clear()
		for f in Records.feats():
			if only != "" and not f.has(only):
				continue
			var k: int = lines.size()
			if _list.is_empty() or _list[-1]["rarity"] != f["rarity"] or k - pages[-1] == FEATS_A_PAGE:
				pages.append(k)
			_list.append(f)
			_have.append(Records.value(f["record"]))
			row(f["words"], _wear.bind(k))
		return
	confirms = false
	top = 108.0
	pitch = 27.0  # fourteen fighters clear of the page mark
	pages.clear()
	besides = PackedStringArray(["", "ladder", "solo"])
	for page: Array in entries(Records.read()):
		pages.append(_entries.size())
		for e: Dictionary in page:
			_entries.append(e)
			var b := row("%s  %s" % [e.name, "  ".join(PackedStringArray(e.cells))])
			for look: String in ["normal", "hover", "pressed", "focus", "disabled"]:
				b.add_theme_stylebox_override(look, StyleBoxEmpty.new())  # nobody sees it, and its margins are taller than the line


## The three pages' lines: {name, cells (a column each), who (the fighter shown with it, "" = any), time}.
static func entries(d: Dictionary) -> Array[Array]:
	var players: Array = []
	var names: Array = d["players"].keys().filter(func(n: String) -> bool: return int(d["players"][n]["matches"]) > 0)  # a profile may be kept before its first match
	names.sort_custom(func(a: String, b: String) -> bool:
		return int(d["players"][a]["matches"]) > int(d["players"][b]["matches"]) or (d["players"][a]["matches"] == d["players"][b]["matches"] and a < b))
	for name: String in names.slice(0, ROWS):
		var p: Dictionary = d["players"][name]
		var most := ""
		for id: String in p["fighters"]:
			if not id in Sim.fighter_list():
				continue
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


## The title or card of feat k, his own from now on.
func _wear(k: int) -> void:
	var f: Dictionary = _list[k]
	if not Records.done(f["id"]):
		Tempest.Sound.play("back")
		return
	Tempest.Sound.play("click")
	var his: Dictionary = Profile.look(Profile.name_of())
	if f.has("title") and his["title"] == f["id"]:
		var shown: Array = his["shown"].duplicate()
		if f["id"] in shown:
			shown.erase(f["id"])
		else:
			shown = (shown + [f["id"]]).slice(-Profile.SHOWN)
		Profile.put(Profile.name_of(), "shown", shown)
	elif f.has("title"):
		Profile.put(Profile.name_of(), "title", f["id"])
	elif f.has("card"):
		Profile.put(Profile.name_of(), "card", f["card"])
	_canvas.queue_redraw()


## Left and right turn the challenges' pages.
func step_line(k: int, d: int) -> bool:
	if _feats:
		Tempest.Sound.play("move")
		_turn_to(posmod(page_of(k) + d, pages.size()))
	return _feats


## The foot says too what left and right do.
func hints() -> Array:
	var out: Array = super()
	if not Menu.on_pad and _feats:
		out.insert(1, ["Left, right", "page"])
	return out


## How far a feat is: "37 of 100"; time as "6 h 01 min of 10 h".
static func step_of(f: Dictionary, have: int) -> String:
	var most := int(f["number"])
	have = mini(have, most)
	if f["record"] == "frames":
		return "%d h %02d min of %d h" % [have / 216000, have / 3600 % 60, most / 216000]
	return "%d of %d" % [have, most]


func _columns(p: int) -> Dictionary:
	return [PLAYER_COLUMNS, LADDER_COLUMNS, {"": 590.0}][p]


## The columns' names, and under the lines what the chosen player is known by.
func draw_head(p: int) -> void:
	if _feats:
		var f: Dictionary = _list[chosen]
		var lit: bool = Records.done(f["id"])
		for r in Rarity.NAMES.size():
			var all: Array = _list.filter(func(g: Dictionary) -> bool: return g["rarity"] == r)
			if all.is_empty():
				continue
			var x: float = LABEL_X + r * 115.0
			var here: bool = r == int(f["rarity"])
			_pixels(x, 75.0, Rarity.NAMES[r], Rarity.INKS[r] if here else Color(Rarity.INKS[r], 0.6))
			_pixels(x, 93.0, "%d of %d" % [all.filter(func(g: Dictionary) -> bool: return Records.done(g["id"])).size(), all.size()], Tempest.CREAM if here else QUIET)
			_spots.append([Rect2(x - 6.0, 68.0, 112, 36), _turn_to.bind(page_of(_list.find(all[0])))])
		_pixels(LABEL_X, GIVES_Y, "Title" if f.has("title") else "Card", QUIET)
		_carve(LABEL_X + 76.0, GIVES_Y, Records.gives(f["id"]), 26, Rarity.INKS[f["rarity"]] if lit else QUIET)
		draw_right(VALUE_END, GIVES_Y, Rarity.NAMES[f["rarity"]], Rarity.INKS[f["rarity"]])
		if lit and f.has("title") and Profile.look(Profile.name_of())["title"] == f["id"]:
			draw_right(VALUE_END, GIVES_Y + 24.0, "Once more: on your page or off it", CALM)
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
		_pixels(LABEL_X, KNOWN_Y, "Most played", QUIET)
		_carve(LABEL_X + 130.0, KNOWN_Y, FighterSelect.shown(e.who), 24, Tempest.CREAM)
	draw_right(PLAYER_COLUMNS["SD"], KNOWN_Y, "Time " + e.time, QUIET)


func draw_line(k: int, r: Rect2, on: bool) -> void:
	var ink: Color = Tempest.PLAQUE_INK if on else Tempest.CREAM
	if _feats:
		var f: Dictionary = _list[k]
		var lit: bool = Records.done(f["id"])
		_pixels(LABEL_X, r.get_center().y, f["words"], Rarity.INKS[f["rarity"]] if lit else (Tempest.CREAM if on else QUIET))
		var his: Dictionary = Profile.look(Profile.name_of())
		var worn: bool = lit and (his["title"] == f["id"] or (f.has("card") and his["card"] == f["card"]))
		draw_right(VALUE_END, r.get_center().y, ("worn, shown" if f["id"] in his["shown"] else "worn") if worn else "shown" if f["id"] in his["shown"] else "done" if lit else step_of(f, _have[k]),
				Rarity.INKS[f["rarity"]] if lit else Tempest.CREAM if on else QUIET)
		return
	var e: Dictionary = _entries[k]
	var ends: Array = _columns(page_of(k)).values()
	draw_word(r, e.name, 26, ink, LABEL_X, 276.0 if page_of(k) == 0 and not e.cells.is_empty() else 400.0)
	for i in e.cells.size():
		draw_right(ends[i], r.get_center().y, e.cells[i], ink)
