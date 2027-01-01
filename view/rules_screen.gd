class_name RulesScreen
extends MapScreen
## The rules of a match (core/match_rules.gd), before the fighter select of Local play and of Host online
## (view/main.gd), the two who fought last at a fire on the right. Two pages: the few rules people change most, and behind the line More rules all the others;
## with more than four seats the lines a player has (his team, his start damage) are on a third, behind Each player. Up and down pick a
## line, left and right change it, Enter or Attack starts (on More rules it opens them), Esc or Special goes back.
## On the last line left and right only name one of four saved rule sets: then a confirm loads it, and
## S or the pad's top button saves the rules into it. Standard is the game as it ships and cannot be overwritten.
## Kept in user://rules.json {"last": the rows as left, "sets": four of them}; every value read goes through
## MatchRules.from_dict, which clamps it.

signal done
signal back

const TIMES: PackedInt32Array = [0, 1, 2, 3, 5, 8]  # minutes; 0 = off
const HPS: PackedInt32Array = [100, 150, 200, 300]
const LINEUP_NAME := "Blood Oath"  # what a line-up match is called on every screen: here and nowhere else
const MODES: PackedStringArray = ["Stock", "Time", "Stamina", LINEUP_NAME]
const LINES: PackedStringArray = ["3 fighters", "5 fighters"]  # MatchRules.LINE_SIZES
const LINEUP_TIP := "One life each: when one falls, the next comes in"
const LINEUP_HEAVY := "Five each needs a strong PC for everyone"  # five against five took about 3.5 GB on one PC
const PICKS: PackedStringArray = ["Players pick", "Take turns", "Loser picks", "Random"]
const SIDES: PackedStringArray = ["Free for all", "Teams"]
const SETS := 4
const SEATS := MatchRules.SEATS  # each has a team and a start damage kept, shown or not
const TEAMS := [0, 1, 0, 1, 0, 1, 0, 1]
const LEVEL := [0, 0, 0, 0, 0, 0, 0, 0]
const COIN: Texture2D = preload("res://art/ui/menu/stock.png")  # a stock, struck with the tower (tools/art/ui/menu_kit.py)
const DROP := 7.0  # frames a coin takes to fall into its place
const APART := 24.0  # between what is fought for and who with
const STICK := 0.6
const VALUE_X: Array[float] = [264.0, 300.0]  # where a value starts, on each page

## "" keeps no file: headless (tests) and film runs, as view/main.gd's last picks.
static var path: String = "" if DisplayServer.get_name() == "headless" or OS.has_feature("movie") else "user://rules.json"
static var sets: Array = []  # SETS dictionaries (MatchRules.to_dict)
static var aside: MatchRules = null  # his own rules while the menu's LINEUP_NAME has lent him others (view/main.gd _swear): these stay in the file
static var shown_set := 0  # 0 = Standard, 1 to SETS: the set the last row shows

var rules: MatchRules  # what the rows show; view/main.gd takes it on `done`
var seats := 4  # how many the last match had, four at least: each has his lines
var online := false  # Host online's (view/main.gd _pick_rules)
var cursor := 0
var note := ""  # "Saved to Rules 2"
var _coins := [0, -99.0]  # the stocks last drawn, and the tick a coin came
var _picking := false  # a set was just named on the last row and not loaded: a confirm there loads it
var _lives := 3  # the tuning's stocks, shown while rules.lives is 0
var _other: FramePlayer = null  # who faces _man over the fire
var _aims := {}
var _sticks := {}


## `who`: two fighters' names, the last match's.
func _init(from: MatchRules, default_lives := 3, who := PackedStringArray(["knight", "huscarl"]), seat_count := 4) -> void:
	super(true, who[1], 860.0, [760.0])  # the widest cloak behind him (98 px) stays in the picture
	_other = _place(who[0], 650.0, false)
	rules = _plain(MatchRules.from_dict(from.to_dict()))
	_lives = default_lives
	seats = clampi(seat_count, 4, SEATS)
	_fill_sets()
	if not _is_set(shown_set):  # the rows from the file may be another set's
		for n in SETS + 1:
			if _is_set(n):
				shown_set = n
				break
	band_to(_rect(cursor), true)


static func _fill_sets() -> void:
	while sets.size() < SETS:
		sets.append(MatchRules.new().to_dict())


## The rules last left on the screen, and the four sets, from the file; the defaults if there is none or it is bad.
static func load_file() -> MatchRules:
	sets.clear()
	var json := JSON.new()
	if path != "" and FileAccess.file_exists(path) and json.parse(FileAccess.get_file_as_string(path)) == OK \
			and typeof(json.data) == TYPE_DICTIONARY:
		var saved: Variant = json.data.get("sets")
		if typeof(saved) == TYPE_ARRAY:
			for d: Variant in saved.slice(0, SETS):
				sets.append(MatchRules.from_dict(d if typeof(d) == TYPE_DICTIONARY else {}).to_dict())
		_fill_sets()
		var last: Variant = json.data.get("last")
		return _plain(MatchRules.from_dict(last if typeof(last) == TYPE_DICTIONARY else {}))
	_fill_sets()
	return MatchRules.new()


static func save_file(last: MatchRules) -> void:
	if path == "":
		return
	if aside != null:
		last = aside
	_fill_sets()
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"last": _plain(MatchRules.from_dict(last.to_dict())).to_dict(), "sets": sets}))
		file.close()


## A decider is one match's, never a saved rule; a time match has a clock; teams and handicap have a value a seat.
static func _plain(r: MatchRules) -> MatchRules:
	r.sudden = false
	r.seats = PackedInt32Array()
	r.lines.clear()  # as the picks
	if r.mode == MatchRules.Mode.TIME and r.time == 0:
		r.time = Sim.TIME_DEFAULT
	if not r.teams.is_empty():
		r.teams = r.teams + PackedInt32Array(TEAMS).slice(r.teams.size())
	if not r.start.is_empty():
		r.start = r.start + PackedInt32Array(LEVEL).slice(r.start.size())
	return r


## The rules of set `n`, 0 = Standard. The platforms are the stage select's choice, no part of a set.
static func _set_rules(n: int) -> MatchRules:
	return MatchRules.new() if n == 0 else _plain(MatchRules.from_dict(sets[n - 1]))


## Whether the rows are set `n`'s. The colours are the fighter select's and the platforms the stage select's, not a row.
func _is_set(n: int) -> bool:
	var both: Array = [rules.to_dict(), _set_rules(n).to_dict()]
	for d: Dictionary in both:
		d.erase("alts")
		d.erase("platforms")
		d.erase("lines")
		d.lives = d.lives if d.lives > 0 else _lives
	return both[0] == both[1]


## The minutes `d` steps along TIMES from `mins`, round and round; `always`: no "off".
static func step_time(mins: int, d: int, always: bool) -> int:
	var from: int = 1 if always else 0
	return TIMES[from + posmod(maxi(TIMES.find(mins), from) - from + d, TIMES.size() - from)]


## Every line by id, top to bottom: the first page's down to "more", which opens the second page's, down to "set"; then the third's, which "each" opens.
func rows() -> PackedStringArray:
	var out := PackedStringArray(["mode"])
	var lined: bool = rules.mode == MatchRules.Mode.LINEUP
	if lined:
		out.append("line")
	elif rules.mode != MatchRules.Mode.TIME:
		out.append("stocks")
	if rules.mode == MatchRules.Mode.STAMINA:
		out.append("hp")
	out.append_array(["time", "more"] if lined else ["time", "teams", "more"])  # everybody for himself
	var sides := PackedStringArray()
	var starts := PackedStringArray()
	for i in seats:
		if not rules.teams.is_empty() and not lined:
			sides.append("team%d" % i)
		if not rules.start.is_empty():
			starts.append("start%d" % i)
	var apart: bool = seats > 4 and not (sides.is_empty() and starts.is_empty())
	if not rules.teams.is_empty() and not lined:
		out.append("team_attack")
		if not apart:
			out.append_array(sides)
	out.append_array(["first_to", "handicap"])
	if apart:
		out.append("each")
	else:
		out.append_array(starts)
	out.append_array(["launch", "stage_pick", "hazards", "pause", "sudden_death", "set"])
	if apart:
		out.append_array(sides + starts)
	return out


func _process(delta: float) -> void:
	super(delta)
	if _t - _coins[1] < DROP + 2.0:
		_canvas.queue_redraw()


func _pose(t: int) -> void:
	super(t)
	if _other.came():
		var who: String = _other.warrior
		_other.free()
		_other = _place(who, 650.0, false)
	_other.play(Poses.stand(_other), t + 40)  # they do not breathe as one


## The page the cursor is on: its first line and the line after its last, as places in rows().
func page() -> Vector2i:
	var more: int = rows().find("more")
	var last: int = rows().find("set")
	if cursor > last:
		return Vector2i(last + 1, rows().size())
	return Vector2i(0, more + 1) if cursor <= more else Vector2i(more + 1, last + 1)


## Where line k stands, a line of the page shown. With teams and a handicap both on the second page has 17, or the third 16.
func _rect(k: int) -> Rect2:
	var p: Vector2i = page()
	if p.x == 0:
		return Rect2(0, 100.0 + 52.0 * k + (APART if k >= p.y - (1 if rules.mode == MatchRules.Mode.LINEUP else 2) else 0.0), LINE_W, 46)
	return line_rect(k - p.x, p.y - p.x)


func label(id: String) -> String:
	if id.begins_with("team") and id != "teams" and id != "team_attack":
		return "Team of P%d" % (int(id.right(1)) + 1)
	if id.begins_with("start"):
		return "Start damage P%d" % (int(id.right(1)) + 1)
	return {"mode": "Match", "stocks": "Stocks", "line": "Line", "time": "Time limit", "hp": "Stamina", "first_to": "First to", "teams": "Sides",
		"more": "More rules", "each": "Each player",
		"team_attack": "Team attack", "handicap": "Handicap", "launch": "Launch rate", "stage_pick": "Stage choice",
		"hazards": "Hazards", "pause": "Pause", "sudden_death": "Sudden death", "set": "Rule set"}[id]


static func _on(b: bool) -> String:
	return "on" if b else "off"


func value(id: String) -> String:
	if id.begins_with("team") and id != "teams" and id != "team_attack":
		return "B" if rules.teams[int(id.right(1))] == 1 else "A"
	if id.begins_with("start"):
		return "%d %%" % rules.start[int(id.right(1))]
	match id:
		"mode":
			return MODES[rules.mode]
		"stocks":
			return str(rules.lives if rules.lives > 0 else _lives)
		"line":
			return LINES[int(rules.line_size == MatchRules.LINE_SIZES[1])]
		"time":
			return "%d:00" % (rules.time / 3600) if rules.time > 0 else "off"
		"hp":
			return "%d HP" % rules.hp
		"first_to":
			return "1 win" if rules.first_to == 1 else "%d wins" % rules.first_to
		"teams":
			return SIDES[0 if rules.teams.is_empty() else 1]
		"more":
			return _summary()
		"each":
			return " and ".join(PackedStringArray((["team"] if not rules.teams.is_empty() and rules.mode != MatchRules.Mode.LINEUP else []) + (["start damage"] if not rules.start.is_empty() else [])))
		"team_attack":
			return _on(rules.team_attack)
		"handicap":
			return _on(not rules.start.is_empty())
		"launch":
			return "%d.%d" % [rules.launch / 100, rules.launch % 100 / 10]
		"stage_pick":
			var by_turn: bool = rules.stage_pick in [MatchRules.StagePick.TURNS, MatchRules.StagePick.LOSER]
			return PICKS[rules.stage_pick] + (" (offline)" if online and by_turn else "")  # a room keeps its host's stage
		"hazards":
			return _on(rules.hazards)
		"pause":
			return _on(rules.pause)
		"sudden_death":
			return _on(rules.sudden_death)
	if _is_set(shown_set):
		return _set_name()
	if _picking:
		return _set_name() + ", not loaded"
	return "Custom" if shown_set == 0 else _set_name() + ", changed"


## What the second page holds, beside the line that opens it.
func _summary() -> String:
	var fresh := MatchRules.new()
	var n := 0
	for rule: String in ["first_to", "start", "launch", "stage_pick", "hazards", "pause", "sudden_death", "team_attack"]:
		n += int(rules.get(rule) != fresh.get(rule) and (rule != "team_attack" or not rules.teams.is_empty()))
	var words := PackedStringArray(["pick the teams"] if not rules.teams.is_empty() and rules.mode != MatchRules.Mode.LINEUP else [])
	if n > 0:
		words.append("%d changed" % n)
	return ", ".join(words) if not words.is_empty() else "all standard"


static func _set_name() -> String:
	return "Standard" if shown_set == 0 else "Rules %d" % shown_set


## One step left (-1) or right (1) on row `id`.
func change(id: String, d: int) -> void:
	if id in ["more", "each"]:
		if d > 0:
			_turn(true)
		return
	note = ""
	if id.begins_with("team") and id != "teams" and id != "team_attack":
		rules.teams[int(id.right(1))] = 1 - rules.teams[int(id.right(1))]
	elif id.begins_with("start"):
		rules.start[int(id.right(1))] = clampi(rules.start[int(id.right(1))] + d * 10, 0, 300)
	match id:
		"mode":
			rules.mode = posmod(rules.mode + d, MODES.size()) as MatchRules.Mode
			if rules.mode == MatchRules.Mode.TIME and rules.time == 0:
				rules.time = Sim.TIME_DEFAULT  # a time match has a clock: 3:00
		"line":
			rules.line_size = MatchRules.LINE_SIZES[int(rules.line_size == MatchRules.LINE_SIZES[0])]
		"stocks":
			rules.lives = clampi((rules.lives if rules.lives > 0 else _lives) + d, 1, 99)
		"time":
			rules.time = step_time(rules.time / 3600, d, rules.mode == MatchRules.Mode.TIME) * 3600
		"hp":
			rules.hp = HPS[posmod(maxi(HPS.find(rules.hp), 0) + d, HPS.size())]
		"first_to":
			rules.first_to = posmod(rules.first_to - 1 + d, 3) + 1
		"teams":
			rules.teams = PackedInt32Array(TEAMS) if rules.teams.is_empty() else PackedInt32Array()
		"team_attack":
			rules.team_attack = not rules.team_attack
		"handicap":
			rules.start = PackedInt32Array(LEVEL) if rules.start.is_empty() else PackedInt32Array()
		"launch":
			rules.launch = clampi(rules.launch + d * 10, 50, 200)
		"stage_pick":
			rules.stage_pick = posmod(rules.stage_pick + d, PICKS.size()) as MatchRules.StagePick
		"hazards":
			rules.hazards = not rules.hazards
		"pause":
			rules.pause = not rules.pause
		"sudden_death":
			rules.sudden_death = not rules.sudden_death
		"set":
			shown_set = posmod(shown_set + d, SETS + 1)
			_picking = true
			if not _is_set(shown_set):
				note = "Confirm: load %s" % _set_name()  # the foot says what saves
	cursor = mini(cursor, rows().size() - 1) if id != "set" else rows().find("set")  # a row above closed its own rows
	band_to(_rect(cursor), true)  # the lines may stand closer now
	Tempest.Sound.play("move")


## Up or down a line; it wraps on its page.
func move(d: int) -> void:
	var p: Vector2i = page()
	_pick(p.x + posmod(cursor - p.x + d, p.y - p.x))


## Line k of this page; the band slides there.
func _pick(k: int) -> void:
	_picking = false
	note = ""
	cursor = k
	band_to(_rect(k))
	Tempest.Sound.play("move")


## Opens the page behind the door of this one, or closes this one: back on the line that opened it.
func _turn(open: bool) -> void:
	_picking = false
	note = ""
	var list: PackedStringArray = rows()
	var far: bool = cursor > list.find("set") or (open and cursor > list.find("more"))
	cursor = (list.find("set") if far and open else list.find("each" if far else "more")) + int(open)
	band_to(_rect(cursor), true)
	come()
	Tempest.Sound.play("click" if open else "back")


## Enter, Attack, the pad's right button: start, or on More rules and Each player open them.
func _confirm() -> void:
	if rows()[cursor] in ["more", "each"]:
		_turn(true)
	else:
		_go(true)


## Esc, Special, the pad's bottom button: from a page to the one before, from the first to the menu.
func _back() -> void:
	if page().x > 0:
		_turn(false)
	else:
		_go(false)


## The rows into the numbered set shown, on its own row only; Standard takes none.
func save_set() -> void:
	if rows()[cursor] != "set":
		return
	if shown_set == 0:
		note = "Standard cannot be changed: pick Rules 1 to %d" % SETS
	else:
		sets[shown_set - 1] = _plain(MatchRules.from_dict(rules.to_dict())).to_dict()
		save_file(rules)
		note = "Saved to Rules %d" % shown_set
	_picking = false
	Tempest.Sound.play("click")
	_canvas.queue_redraw()


## The room's rules in one line, for a guest's lobby: "Stock 3, 5:00, teams".
static func line(r: MatchRules, default_lives := 3) -> String:
	var parts := PackedStringArray()
	match r.mode:
		MatchRules.Mode.TIME:
			parts.append("Time")
		MatchRules.Mode.STAMINA:
			parts.append("Stamina %d HP, %d" % [r.hp, r.lives if r.lives > 0 else default_lives])
		MatchRules.Mode.LINEUP:
			parts.append("%s, %d fighters" % [LINEUP_NAME, r.line_size])
		_:
			parts.append("Stock %d" % (r.lives if r.lives > 0 else default_lives))
	if r.time > 0:
		parts.append("%d:%02d" % [r.time / 3600, r.time / 60 % 60])
	if not r.teams.is_empty() and r.mode != MatchRules.Mode.LINEUP:
		parts.append("teams")
	if not r.start.is_empty():
		parts.append("handicap")
	if r.launch != 100:
		parts.append("launch %d.%d" % [r.launch / 100, r.launch % 100 / 10])
	if r.first_to > 1:
		parts.append("first to %d" % r.first_to)
	if not r.platforms:
		parts.append("no platforms")
	return ", ".join(parts)


func _go(ok: bool) -> void:
	Tempest.Sound.play("click" if ok else "back")
	if ok and _picking and not _is_set(shown_set):  # the set named on the last row: its rules first, the next confirm goes on
		var on: bool = rules.platforms
		rules = _set_rules(shown_set)
		rules.platforms = on
		_picking = false
		note = "%s loaded" % _set_name()
		cursor = rows().find("set")
		_canvas.queue_redraw()
		return
	if ok:
		save_file(rules)
		_ribbon.light([_storm.bowl(0)])
		done.emit()
	else:
		back.emit()


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	seen(event)
	var key := event as InputEventKey
	if key != null:
		var k: int = key.physical_keycode
		var step: int = {KEY_LEFT: -1, KEY_RIGHT: 1}.get(k, 0)
		var row: int = {KEY_UP: -1, KEY_DOWN: 1}.get(k, 0)
		var ok: bool = k in StageSelect.CONFIRM_KEYS or k in Bindings.keys_of("attack")
		var cancel: bool = k in StageSelect.BACK_KEYS or k in Bindings.keys_of("special")
		if step == 0 and row == 0 and k != KEY_S and not ok and not cancel:
			return
		get_viewport().set_input_as_handled()
		if not key.pressed:
			return
		if step != 0:  # held, it repeats
			change(rows()[cursor], step)
		elif row != 0:
			move(row)
		elif key.echo:
			return
		elif k == KEY_S:
			save_set()
		elif ok:
			_confirm()
		else:
			_back()
		return
	var button := event as InputEventJoypadButton  # not marked handled: main.gd seats a pad on its first press
	if button != null and button.pressed:
		match button.button_index:
			JOY_BUTTON_DPAD_UP:
				move(-1)
			JOY_BUTTON_DPAD_DOWN:
				move(1)
			JOY_BUTTON_DPAD_LEFT:
				change(rows()[cursor], -1)
			JOY_BUTTON_DPAD_RIGHT:
				change(rows()[cursor], 1)
			JOY_BUTTON_Y:
				save_set()
			JOY_BUTTON_START:
				_go(true)
			JOY_BUTTON_B:
				_confirm()
			JOY_BUTTON_A:
				_back()
		return
	var motion := event as InputEventJoypadMotion
	if motion != null and motion.axis <= JOY_AXIS_LEFT_Y:  # one push, one step, as on the stage select
		var v: Vector2 = _sticks.get(motion.device, Vector2.ZERO)
		v[motion.axis] = motion.axis_value
		_sticks[motion.device] = v
		var aim := Vector2i.ZERO
		if absf(v.x) > STICK and absf(v.x) >= absf(v.y):
			aim.x = 1 if v.x > 0.0 else -1
		elif absf(v.y) > STICK:
			aim.y = 1 if v.y > 0.0 else -1
		if aim != Vector2i.ZERO and aim != _aims.get(motion.device, Vector2i.ZERO):
			if aim.y != 0:
				move(aim.y)
			else:
				change(rows()[cursor], aim.x)
		_aims[motion.device] = aim
		return
	clicked(event)


## A click on a value: its line picked, and the value `d` steps on.
func _click(d: int, k: int) -> void:
	if k != cursor:
		_pick(k)
	if d != 0:
		change(rows()[k], d)


## The words under the title.
func _hint() -> String:
	if note != "" or page().x > 0 or rules.mode != MatchRules.Mode.LINEUP:
		return note
	return LINEUP_HEAVY if online and rules.line_size == MatchRules.LINE_SIZES[1] else LINEUP_TIP


func _draw_screen() -> void:
	var p: Vector2i = page()
	var list: PackedStringArray = rows()
	draw_scene("MATCH RULES" if p.x == 0 else "EACH PLAYER" if p.x > list.find("set") else "MORE RULES", _hint())
	for k in range(p.x, p.y):
		_draw_row(k, list[k], VALUE_X[int(p.x > 0)])
	var id: String = list[cursor]
	var go: String = "load" if _picking and not _is_set(shown_set) else "start"  # what _go does now
	var ok: String = "open" if id in ["more", "each"] else go
	draw_cloth(go.to_upper(), _go.bind(true))
	var hints: Array = [["D-pad", "change"], [button(JOY_BUTTON_B), ok]] if Menu.on_pad else [["Left, right", "change"], ["Enter", ok]]
	if id == "set":
		hints.append([button(JOY_BUTTON_Y) if Menu.on_pad else "S", "save", save_set])
	hints.append([button(JOY_BUTTON_A) if Menu.on_pad else "Esc", "back", _back])
	draw_foot(hints)


func _draw_row(k: int, id: String, x: float) -> void:
	var r: Rect2 = _rect(k)
	var on: bool = k == cursor
	_spots.append([r, _click.bind(0, k)])
	draw_word(r, label(id), 24 if r.size.y > 44.0 else 20 if r.size.y > 22.0 else 16, Tempest.PLAQUE_INK if on else QUIET, LABEL_X, x - 34.0)
	match id:
		"more", "each":
			draw_door(r, x, value(id), on, _turn.bind(true))
		"teams", "line":  # few enough to show every choice
			var all: PackedStringArray = LINES if id == "line" else SIDES
			draw_choices(r, x, all, all.find(value(id)), on, _click.bind(k))
		"stocks":
			var end: float = draw_value(r, x, value(id), 38, on, _click.bind(k))
			var lives: int = rules.lives if rules.lives > 0 else _lives
			if lives != _coins[0]:
				_coins = [lives, _t if lives > _coins[0] and not _coming() else -99.0]
			for i in lives if lives <= 6 else 0:  # more do not fit: the number says it
				var fall: float = 1.0 if Transition.reduced or i < lives - 1 else clampf((_t - _coins[1]) / DROP, 0.0, 1.0)
				_canvas.draw_texture_rect(COIN, Rect2(snappedf(end + 38.0, 1.5) + i * 42.0, snappedf(r.get_center().y, 1.5) - 19.5 - roundf(20.0 * (1.0 - fall * fall)), 39, 39), false, Color(1, 1, 1, _in(r.get_center().y) * minf(1.0, fall * 2.0 + 0.2)))
		_:
			draw_value(r, x, value(id), 28 if x == VALUE_X[0] else 24 if r.size.y > 32.0 else 20 if r.size.y > 22.0 else 17, on, _click.bind(k))
