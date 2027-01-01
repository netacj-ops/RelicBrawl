class_name RecordsScreen
extends Menu.ListScreen
## The Archive's two lists of view/records.gd. Records, three pages: a line a named player, most matches first; the
## ladder's best run with each fighter; the hordes and the trials. Challenges: every feat, a page or more for
## each kind, how far he is, and what it gives; confirm on a done one wears its title or card.

const ROWS := 6  # shortcut: only the players with the most matches are shown, give them more pages if more are wanted
const FEATS_A_PAGE := 9
const PLAYER_COLUMNS := {"Matches": 340.0, "Wins": 410.0, "KOs": 480.0, "Falls": 556.0, "SD": 612.0}  # where each ends
const KNOWN_Y := 400.0
const GIVES_Y := 446.0  # what the chosen challenge gives
const LADDER_COLUMNS := {"Stocks lost": 420.0, "Time": 570.0}

var _feats: bool
var _entries: Array[Dictionary] = []
var _have := PackedInt32Array()  # each feat's number so far


func _init(feats: bool) -> void:
	_feats = feats
	super("CHALLENGES" if feats else "RECORDS", "huscarl")
	if feats:
		pitch = 37.0
		pages.clear()
		for f in Records.feats():
			var k: int = lines.size()
			if besides.is_empty() or besides[-1] != f.get("of", "") or k - pages[-1] == FEATS_A_PAGE:
				pages.append(k)
				besides.append(f.get("of", ""))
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
	var f: Dictionary = Records.feats()[k]
	if not Records.done(f["id"]):
		Tempest.Sound.play("back")
		return
	Tempest.Sound.play("click")
	if f.has("title"):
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


func _columns(p: int) -> Dictionary:
	return [PLAYER_COLUMNS, LADDER_COLUMNS, {"": 590.0}][p]


## The columns' names, and under the lines what the chosen player is known by.
func draw_head(p: int) -> void:
	if _feats:
		var f: Dictionary = Records.feats()[chosen]
		_pixels(LABEL_X, GIVES_Y, "Title" if f.has("title") else "Card", QUIET)
		_carve(LABEL_X + 76.0, GIVES_Y, f.get("title", Profile.CARDS.get(f.get("card"), [""])[0]), 26, Tempest.CREAM)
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
		var f: Dictionary = Records.feats()[k]
		var lit: bool = Records.done(f["id"])
		_pixels(LABEL_X, r.get_center().y, f["words"], Tempest.PLAQUE_INK if lit else (Tempest.CREAM if on else QUIET))
		var his: Dictionary = Profile.look(Profile.name_of())
		var worn: bool = lit and (his["title"] == f["id"] or (f.has("card") and his["card"] == f["card"]))
		draw_right(VALUE_END, r.get_center().y, "worn" if worn else "done" if lit else "%d of %d" % [mini(_have[k], int(f["number"])), int(f["number"])],
				Tempest.PLAQUE_INK if lit else Tempest.CREAM if on else QUIET)
		return
	var e: Dictionary = _entries[k]
	var ends: Array = _columns(page_of(k)).values()
	draw_word(r, e.name, 26, ink, LABEL_X, 276.0 if page_of(k) == 0 and not e.cells.is_empty() else 400.0)
	for i in e.cells.size():
		draw_right(ends[i], r.get_center().y, e.cells[i], ink)
