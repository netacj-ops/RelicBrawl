class_name RulesScreen
extends CanvasLayer
## The rules of a match (core/match_rules.gd), before the fighter select of Local play and of Host online
## (view/main.gd): a plain list. Up and down pick a row, left and right change it, Enter or Attack goes on, Esc or
## Special goes back. On the last row left and right only name one of four saved rule sets: then a confirm loads it, and
## S or the pad's top button saves the rows into it. Standard is the game as it ships and cannot be overwritten.
## Kept in user://rules.json {"last": the rows as left, "sets": four of them}; every value read goes through
## MatchRules.from_dict, which clamps it.

signal done
signal back

const TIMES: PackedInt32Array = [0, 1, 2, 3, 5, 8]  # minutes; 0 = off
const HPS: PackedInt32Array = [100, 150, 200, 300]
const MODES: PackedStringArray = ["Stock", "Time", "Stamina"]
const PICKS: PackedStringArray = ["Players pick", "Take turns", "Loser picks", "Random"]
const SETS := 4
const SEATS := 4
const TOP := 96.0  # the first row's baseline
const LINE := 16.0
const LABEL_X := 250.0
const VALUE_X := 520.0
const STICK := 0.6
const KEYS_HINT := "Up, Down: row      Left, Right: change      Enter or Attack: go on      S on Rule set: save      Esc or Special: back"
const PAD_HINT := "D-pad or stick: row and change      Right button or Start: go on      Top button on Rule set: save      Bottom button: back"

## "" keeps no file: headless (tests) and film runs, as view/main.gd's last picks.
static var path: String = "" if DisplayServer.get_name() == "headless" or OS.has_feature("movie") else "user://rules.json"
static var sets: Array = []  # SETS dictionaries (MatchRules.to_dict)
static var shown_set := 0  # 0 = Standard, 1 to SETS: the set the last row shows

var rules: MatchRules  # what the rows show; view/main.gd takes it on `done`
var online := false  # Host online's (view/main.gd _pick_rules)
var cursor := 0
var note := ""  # "Saved to Rules 2"
var _picking := false  # a set was just named on the last row and not loaded: a confirm there loads it
var _lives := 3  # the tuning's stocks, shown while rules.lives is 0
var _canvas := Control.new()
var _aims := {}
var _sticks := {}


func _init(from: MatchRules, default_lives := 3) -> void:
	layer = 10
	rules = _plain(MatchRules.from_dict(from.to_dict()))
	_lives = default_lives
	_fill_sets()
	if not _is_set(shown_set):  # the rows from the file may be another set's
		for n in SETS + 1:
			if _is_set(n):
				shown_set = n
				break
	_canvas.size = StageView.SCREEN
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_draw_screen)
	add_child(_canvas)
	var ends := HBoxContainer.new()  # for the mouse; under the last of the 22 rows that can show
	ends.position = Vector2(VALUE_X, 450)
	add_child(ends)
	Menu.add_button(ends, "Go on", _go.bind(true)).focus_mode = Control.FOCUS_NONE
	Menu.add_button(ends, "Back", _go.bind(false)).focus_mode = Control.FOCUS_NONE
	add_child(Menu.HintBar.new(KEYS_HINT, PAD_HINT))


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
	_fill_sets()
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"last": _plain(MatchRules.from_dict(last.to_dict())).to_dict(), "sets": sets}))
		file.close()


## A decider is one match's, never a saved rule; a time match has a clock; teams and handicap have a value a seat.
static func _plain(r: MatchRules) -> MatchRules:
	r.sudden = false
	r.seats = PackedInt32Array()
	if r.mode == MatchRules.Mode.TIME and r.time == 0:
		r.time = Sim.TIME_DEFAULT
	if not r.teams.is_empty():
		r.teams = r.teams + PackedInt32Array([0, 1, 0, 1]).slice(r.teams.size())
	if not r.start.is_empty():
		r.start = r.start + PackedInt32Array([0, 0, 0, 0]).slice(r.start.size())
	return r


## The rules of set `n`, 0 = Standard.
static func _set_rules(n: int) -> MatchRules:
	return MatchRules.new() if n == 0 else _plain(MatchRules.from_dict(sets[n - 1]))


## Whether the rows are set `n`'s. The colours are the fighter select's, not a row.
func _is_set(n: int) -> bool:
	var both: Array = [rules.to_dict(), _set_rules(n).to_dict()]
	for d: Dictionary in both:
		d.erase("alts")
		d.lives = d.lives if d.lives > 0 else _lives
	return both[0] == both[1]


## The minutes `d` steps along TIMES from `mins`, round and round; `always`: no "off".
static func step_time(mins: int, d: int, always: bool) -> int:
	var from: int = 1 if always else 0
	return TIMES[from + posmod(maxi(TIMES.find(mins), from) - from + d, TIMES.size() - from)]


## The rows shown now, by id, top to bottom.
func rows() -> PackedStringArray:
	var out := PackedStringArray(["mode"])
	if rules.mode != MatchRules.Mode.TIME:
		out.append("stocks")
	out.append("time")
	if rules.mode == MatchRules.Mode.STAMINA:
		out.append("hp")
	out.append_array(["first_to", "teams"])
	if not rules.teams.is_empty():
		out.append("team_attack")
		for i in SEATS:
			out.append("team%d" % i)
	out.append("handicap")
	if not rules.start.is_empty():
		for i in SEATS:
			out.append("start%d" % i)
	out.append_array(["launch", "stage_pick", "hazards", "pause", "sudden_death", "set"])
	return out


func label(id: String) -> String:
	if id.begins_with("team") and id != "teams" and id != "team_attack":
		return "Team of P%d" % (int(id.right(1)) + 1)
	if id.begins_with("start"):
		return "Start damage P%d" % (int(id.right(1)) + 1)
	return {"mode": "Mode", "stocks": "Stocks", "time": "Time", "hp": "Stamina", "first_to": "First to", "teams": "Teams",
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
		"time":
			return "%d:00" % (rules.time / 3600) if rules.time > 0 else "off"
		"hp":
			return "%d HP" % rules.hp
		"first_to":
			return "1 win" if rules.first_to == 1 else "%d wins" % rules.first_to
		"teams":
			return _on(not rules.teams.is_empty())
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


static func _set_name() -> String:
	return "Standard" if shown_set == 0 else "Rules %d" % shown_set


## One step left (-1) or right (1) on row `id`.
func change(id: String, d: int) -> void:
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
		"stocks":
			rules.lives = clampi((rules.lives if rules.lives > 0 else _lives) + d, 1, 99)
		"time":
			rules.time = step_time(rules.time / 3600, d, rules.mode == MatchRules.Mode.TIME) * 3600
		"hp":
			rules.hp = HPS[posmod(maxi(HPS.find(rules.hp), 0) + d, HPS.size())]
		"first_to":
			rules.first_to = posmod(rules.first_to - 1 + d, 3) + 1
		"teams":
			rules.teams = PackedInt32Array([0, 1, 0, 1]) if rules.teams.is_empty() else PackedInt32Array()
		"team_attack":
			rules.team_attack = not rules.team_attack
		"handicap":
			rules.start = PackedInt32Array([0, 0, 0, 0]) if rules.start.is_empty() else PackedInt32Array()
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
				note = "Confirm: load %s" % _set_name() + ("" if shown_set == 0 else "      S or the top button: save these rows into it")
	cursor = mini(cursor, rows().size() - 1)  # a row above closed its own rows
	Tempest.Sound.play("move")
	_canvas.queue_redraw()


## Up or down a row; it wraps.
func move(d: int) -> void:
	_picking = false
	note = ""
	cursor = posmod(cursor + d, rows().size())
	Tempest.Sound.play("move")
	_canvas.queue_redraw()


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
		_:
			parts.append("Stock %d" % (r.lives if r.lives > 0 else default_lives))
	if r.time > 0:
		parts.append("%d:%02d" % [r.time / 3600, r.time / 60 % 60])
	if not r.teams.is_empty():
		parts.append("teams")
	if not r.start.is_empty():
		parts.append("handicap")
	if r.launch != 100:
		parts.append("launch %d.%d" % [r.launch / 100, r.launch % 100 / 10])
	if r.first_to > 1:
		parts.append("first to %d" % r.first_to)
	return ", ".join(parts)


func _go(ok: bool) -> void:
	Tempest.Sound.play("click" if ok else "back")
	if ok and _picking and not _is_set(shown_set):  # the set named on the last row: its rules first, the next confirm goes on
		rules = _set_rules(shown_set)
		_picking = false
		note = "%s loaded" % _set_name()
		cursor = rows().size() - 1
		_canvas.queue_redraw()
		return
	if ok:
		save_file(rules)
		done.emit()
	else:
		back.emit()


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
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
		elif key.echo:
			return
		elif row != 0:
			move(row)
		elif k == KEY_S:
			save_set()
		else:
			_go(ok)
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
			JOY_BUTTON_B, JOY_BUTTON_START:
				_go(true)
			JOY_BUTTON_A:
				_go(false)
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
	var click := event as InputEventMouseButton  # a click on a row picks it; on its value, left half back, right half on
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		var k: int = int(floorf((click.position.y - TOP + LINE - 3.0) / LINE))
		if k >= 0 and k < rows().size():
			if k != cursor:
				move(k - cursor)
			if click.position.x >= VALUE_X - 30.0:
				change(rows()[k], -1 if click.position.x < VALUE_X + 60.0 else 1)
			_canvas.queue_redraw()


func _draw_screen() -> void:
	_canvas.draw_texture(Tempest.MENU_BG, Vector2.ZERO)
	_canvas.draw_rect(Rect2(Vector2.ZERO, StageView.SCREEN), Color(Tempest.INK, 0.72))
	_canvas.draw_texture_rect(Tempest.STONE, Rect2(Vector2.ZERO, StageView.SCREEN), true, Color(1, 1, 1, 0.22))
	_canvas.draw_string(Tempest.HEAD, Vector2(40, 54), "RULES", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Tempest.GOLD.lerp(Tempest.CREAM, 0.5))
	_canvas.draw_texture(Tempest.DIVIDER, Vector2(48, 60))
	var list: PackedStringArray = rows()
	for k in list.size():
		var y: float = TOP + k * LINE
		var on: bool = k == cursor
		var ink: Color = Tempest.GOLD if on else Tempest.CREAM
		_canvas.draw_string(Tempest.BODY, Vector2(LABEL_X, y), label(list[k]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ink if on else Tempest.MUTED)
		_canvas.draw_string(Tempest.BODY, Vector2(VALUE_X - 26.0, y), ("<   %s   >" if on else "    %s") % value(list[k]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ink)
	if note != "":
		_canvas.draw_string(Tempest.BODY, Vector2(LABEL_X, 54), note, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Tempest.GOLD)
