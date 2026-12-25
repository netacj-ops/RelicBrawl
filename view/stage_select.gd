class_name StageSelect
extends CanvasLayer
## Stage select (MVP §11), before a local fight as on Ultimate: a tile for each stage and a Random tile, the name, and
## a big preview that plays. Arrows, WASD, the d-pad or the left stick move; Enter, a keyboard's Attack key (as bound,
## view/bindings.gd), the pad's right face button or Start fight there; Esc, a keyboard's Special key or the pad's
## bottom button go back. The mouse points and clicks. A confirm acts on its press; the fight does not take
## it before it is let go (InputReader.hush()). Q and E, - and +, the pad's shoulders or a click on its arrows set the stocks (offline).
## Each tile has its name; under the preview a layout tag and the floor's outline from core/stage.gd (decision 147).
## Random never draws the stage just played, and the select reopens on Random after Random picked.
## From 9 tiles on the grid is three across with smaller tiles (15 places: 14 stages and Random). X or the pad's left face button takes the
## tile under the cursor out of Random's pool, or puts it back (random_out). `picker_seat`: whose pick it is, by the
## rules' stage choice (view/main.gd); the screen only says so.

signal chosen(id: String)
signal back

const RANDOM := "random"
const COLUMNS := 2
const TILE := Vector2(160, 90)
const GRID := Vector2(580, 84)  # the first tile's corner
const STEP := Vector2(184, 106)  # from a tile to the next one across, and down
const MANY := 9  # from this many tiles: the small grid
const COLUMNS_MANY := 3
const TILE_MANY := Vector2(128, 72)
const GRID_MANY := Vector2(538, 84)
const STEP_MANY := Vector2(137, 82)
const POOL_MIN := 2  # Random keeps this many stages at least
const POOL_KEYS := [KEY_X]
const POOL_BUTTONS := [JOY_BUTTON_X]  # the left face button
const PREVIEW := Rect2(40, 84, 480, 270)
const REST := 6  # ticks the cursor rests before the big preview plays; its tile's picture stands there meanwhile
const STICK := 0.6  # the left stick moves one tile each time it is pushed past this
const MOVES := {KEY_LEFT: Vector2i.LEFT, KEY_A: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT, KEY_D: Vector2i.RIGHT,
	KEY_UP: Vector2i.UP, KEY_W: Vector2i.UP, KEY_DOWN: Vector2i.DOWN, KEY_S: Vector2i.DOWN}
const PAD_MOVES := {JOY_BUTTON_DPAD_LEFT: Vector2i.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2i.RIGHT,
	JOY_BUTTON_DPAD_UP: Vector2i.UP, JOY_BUTTON_DPAD_DOWN: Vector2i.DOWN}
const CONFIRM_KEYS := [KEY_ENTER, KEY_KP_ENTER]  # and the keyboards' Attack keys
const BACK_KEYS := [KEY_ESCAPE]  # and the keyboards' Special keys
const CONFIRM_BUTTONS := [JOY_BUTTON_B, JOY_BUTTON_START]  # Attack is the right face button (MVP §2.2)
const BACK_BUTTONS := [JOY_BUTTON_A]  # Special, the bottom one
const STOCK_KEYS := {KEY_Q: -1, KEY_MINUS: -1, KEY_KP_SUBTRACT: -1, KEY_E: 1, KEY_EQUAL: 1, KEY_KP_ADD: 1}
const STOCK_BUTTONS := {JOY_BUTTON_LEFT_SHOULDER: -1, JOY_BUTTON_RIGHT_SHOULDER: 1}
const STOCKS := Rect2(40, 440, 200, 34)  # the stocks picker: a click on its left half takes one, the right adds one
const STOCKS_MAX := 99  # the tuning's own limit for lives
const TIME := Rect2(40, 478, 200, 26)  # the time picker under it (view/match_clock.gd): the left half steps back, the right on
const TIME_KEYS := {KEY_T: 1}
const TIME_BUTTONS := {JOY_BUTTON_Y: 1}  # the top face button
const INFO := true  # decision 147's look: tile names, the layout tag and the floor outline (false: as before)
const OUTLINE := Rect2(260, 440, 260, 56)  # the floor outline's box, level with STOCKS
const OUTLINE_WORLD := Rect2(-190, 123, 860, 185)  # world px the box shows: the widest stage's side KO lines
const KEYS_HINT := "Arrows, WASD or stick: choose      Enter or Attack: fight      Esc: back"
const PAD_HINT := "D-pad or stick: choose      Right button or Start: fight      Bottom button: back"

static var random_pick := ""  # the stage Random drew last, "" once a stage is picked by hand
static var random_out := PackedStringArray()  # the stages Random never draws; kept with the last picks (view/main.gd)

var picker_seat := -1  # the player whose pick this is (the rules' stage choice); -1 = anyone

var cursor := 0
var stocks := 3  # the lives each fighter starts with: view/main.gd reads it on `chosen`
var online := false  # no rules to pick (training): no stocks or time picker
var by_score := false  # a Time match: a clock always, and no stocks to pick
var minutes := 0  # the match's time limit, 0 = none: view/main.gd reads it on `chosen`
var _ids: PackedStringArray  # the stages offered, then Random
var _names := PackedStringArray()
var _labels := PackedStringArray()  # the names on the tiles: a stage's "short" one, if it has one
var _thumbs: Array[Texture2D] = []
var _frame := 0
var _rest := 0  # ticks until the preview comes for the tile the cursor rests on; -1: it is there
var _read := {}  # its pictures, read one a tick, so no step of the cursor waits for them
static var _thumb := {}  # stage -> its tile's picture, read once a run
var _sticks := {}  # each pad's left stick, from its own motion events
var _aims := {}  # the way each pad's stick last pointed, so one push moves one tile
var _canvas := Control.new()
var _clip := Control.new()
var _preview := StageView.new()
var _font: Font = Tempest.BODY
var _last := ""  # the stage Random may not draw: the one just played
var _hints := Menu.HintBar.new(KEYS_HINT, PAD_HINT)


func _init(current: String, lives := 3, time := 0, scored := false, ids := StageView.IDS) -> void:
	layer = 10
	stocks = clampi(lives, 1, STOCKS_MAX)
	by_score = scored
	minutes = time if time in RulesScreen.TIMES else 0
	if by_score and minutes == 0:
		minutes = Sim.TIME_DEFAULT / 3600
	_ids = ids.duplicate()
	for id in ids:
		var d: Dictionary = StageView.info(id)
		_names.append(String(d.get("name", id)))
		_labels.append(String(d.get("short", d.get("name", id))))
		_thumbs.append(thumb(id))
	_ids.append(RANDOM)
	_names.append("Random")
	_last = current
	cursor = _ids.find(RANDOM) if current != "" and current == random_pick else maxi(_ids.find(current), 0)
	_canvas.size = StageView.SCREEN
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP  # a full screen: no click reaches the F4 panel under it
	_canvas.draw.connect(_draw_screen)
	add_child(_canvas)
	_clip.position = PREVIEW.position
	_clip.size = PREVIEW.size
	_clip.clip_contents = true  # the far plate's overscan and the wide layers stay inside the frame
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.scale = PREVIEW.size / StageView.SCREEN
	_clip.add_child(_preview)
	add_child(_clip)
	var ornate := Tempest.frame_box()  # the filigree frame's outline over the preview's edge, its corners on the picture
	ornate.texture = Tempest.FRAME_O
	var over := Panel.new()
	over.add_theme_stylebox_override("panel", ornate)
	over.position = PREVIEW.position - Vector2(6, 6)
	over.size = PREVIEW.size + Vector2(12, 12)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(over)
	add_child(Tempest.Embers.new())
	add_child(_hints)
	_show()


static func thumb(id: String) -> Texture2D:
	if not _thumb.has(id):
		_thumb[id] = load(StageView.DIR % id + String(StageView.info(id).get("thumb", "thumb.png")))
	return _thumb[id]


## Reads the next tile's picture, one a call, under the title and the menu (as FighterSelect.warm_next). False: all are read.
static func warm_next() -> bool:
	for id in StageView.IDS:
		if not _thumb.has(id):
			thumb(id)
			return true
	return false


func _physics_process(_delta: float) -> void:
	_frame += 1
	if _rest > 0:
		_rest -= 1
	elif _rest == 0 and not _read_next():
		_rest = -1
		_preview.show_stage(_ids[cursor])
		_clip.show()
	if _clip.visible:
		_preview.at_frame(_frame)


## Reads one more picture of the preview; false once all are in.
func _read_next() -> bool:
	for l: Dictionary in StageView.layers(_ids[cursor]):
		var path: String = StageView.DIR % _ids[cursor] + String(l.file)
		if not _read.has(path):
			_read[path] = load(path)
			return true
	return false


## The stage under the cursor: Random picks one of the stages.
func confirm() -> void:
	Tempest.Sound.play("click")
	var id: String = _ids[cursor]
	random_pick = ""
	if id == RANDOM:
		id = draw(_last, _ids.slice(0, -1))
		random_pick = id
	_last = id
	chosen.emit(id)


## A stage for Random: never one taken out of its pool (random_out), nor `last`, the stage just played.
static func draw(last: String, ids := PackedStringArray()) -> String:
	var all: Array = Array(ids if not ids.is_empty() else PackedStringArray(StageView.IDS))
	var pool: Array = all.filter(func(s: String) -> bool: return s != last and not s in random_out)
	if pool.is_empty():  # a bad saved list took everything out
		pool = all.filter(func(s: String) -> bool: return s != last)
	return pool[randi() % pool.size()]


## Takes the tile under the cursor out of Random's pool, or puts it back. Not Random itself, and POOL_MIN stay in.
func toggle_pool() -> void:
	var id: String = _ids[cursor]
	var k: int = random_out.find(id)
	if k >= 0:
		random_out.remove_at(k)
	elif id == RANDOM or _ids.size() - 1 - _out_count() <= POOL_MIN:
		Tempest.Sound.play("back")
		return
	else:
		random_out.append(id)
	Tempest.Sound.play("move")
	_canvas.queue_redraw()


func _out_count() -> int:
	return Array(_ids).filter(func(s: String) -> bool: return s in random_out).size()


## Stage `id`'s one-line layout tag, from the sim's own layout.
static func layout_tag(id: String) -> String:
	if id == RANDOM:
		return "Any stage but the one just played"
	var s := Stage.new(id)
	var tag: String = "Walk-off: no ledges, the floor runs off the sides" if s.walk_off else "Ledges at both ends"
	if not s.platforms.is_empty():
		tag += ", %d platform%s" % [s.platforms.size(), "" if s.platforms.size() == 1 else "s"]
	return tag


## Moves the cursor a tile; it wraps, sideways within its row, and the short last row takes the tile nearest.
func move(dx: int, dy: int) -> void:
	var cols: int = _columns()
	var rows: int = (_ids.size() + cols - 1) / cols
	var row: int = posmod(cursor / cols + dy, rows) * cols
	var col: int = mini(cursor % cols, _ids.size() - 1 - row)
	cursor = row + posmod(col + dx, mini(cols, _ids.size() - row))
	Tempest.Sound.play("move")
	_show()


## One more or one fewer stock, from 1 to STOCKS_MAX.
func add_stocks(d: int) -> void:
	if online or by_score:
		return
	stocks = clampi(stocks + d, 1, STOCKS_MAX)
	Tempest.Sound.play("move")
	_canvas.queue_redraw()


## The next time limit, or the one before: the rules screen's steps.
func add_time(d: int) -> void:
	if online or not MatchClock.CLOCK:
		return
	minutes = RulesScreen.step_time(minutes, d, by_score)
	Tempest.Sound.play("move")
	_canvas.queue_redraw()


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return  # picked or left already
	var key := event as InputEventKey
	if key != null:
		var k: int = key.physical_keycode
		var ok: bool = k in CONFIRM_KEYS or k in Bindings.keys_of("attack")
		var cancel: bool = k in BACK_KEYS or (k in Bindings.keys_of("special") and not STOCK_KEYS.has(k))  # E is both: here it adds a stock
		if key.pressed and not key.echo and k in POOL_KEYS and not ok and not cancel:
			get_viewport().set_input_as_handled()
			toggle_pool()
			return
		if key.pressed and not key.echo and TIME_KEYS.has(k) and not ok and not cancel:
			get_viewport().set_input_as_handled()
			add_time(TIME_KEYS[k])
			return
		if key.pressed and STOCK_KEYS.has(k) and not ok and not cancel:  # held, it repeats (menus-music review #5)
			get_viewport().set_input_as_handled()
			add_stocks(STOCK_KEYS[k])
			return
		if MOVES.has(k) or ok or cancel:
			get_viewport().set_input_as_handled()
			if key.pressed and (not key.echo or not (ok or cancel)):  # held, a direction repeats
				_act(MOVES.get(k, Vector2i.ZERO), ok, cancel)
		return
	var button := event as InputEventJoypadButton  # only a confirm is marked handled: main.gd seats a pad on its first press
	if button != null:
		if not button.pressed:
			return
		var b: int = button.button_index
		if STOCK_BUTTONS.has(b):
			add_stocks(STOCK_BUTTONS[b])
		if TIME_BUTTONS.has(b):
			add_time(TIME_BUTTONS[b])
		if b in POOL_BUTTONS:
			toggle_pool()
		if b in CONFIRM_BUTTONS:
			Menu.take(event, get_viewport())  # a Start would pause the training it begins
		_act(PAD_MOVES.get(b, Vector2i.ZERO), b in CONFIRM_BUTTONS, b in BACK_BUTTONS)
		return
	var motion := event as InputEventJoypadMotion
	if motion != null and motion.axis <= JOY_AXIS_LEFT_Y:
		var v: Vector2 = _sticks.get(motion.device, Vector2.ZERO)
		v[motion.axis] = motion.axis_value
		_sticks[motion.device] = v
		var aim := Vector2i.ZERO
		if absf(v.x) > STICK and absf(v.x) >= absf(v.y):
			aim.x = 1 if v.x > 0.0 else -1
		elif absf(v.y) > STICK:
			aim.y = 1 if v.y > 0.0 else -1
		if aim != Vector2i.ZERO and aim != _aims.get(motion.device, Vector2i.ZERO):
			move(aim.x, aim.y)
		_aims[motion.device] = aim
		return
	var mouse := event as InputEventMouse
	if mouse != null:
		var k := _tile_at(mouse.position)
		if k >= 0 and k != cursor:
			cursor = k
			_show()
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and not online and STOCKS.has_point(click.position):
			add_stocks(-1 if click.position.x < STOCKS.get_center().x else 1)
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and TIME.has_point(click.position):
			add_time(-1 if click.position.x < TIME.get_center().x else 1)
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and k >= 0:
			get_viewport().set_input_as_handled()
			confirm()


## What a press does. A release does nothing: keyboard 2's Attack held from the fight picks no stage.
func _act(dir: Vector2i, ok: bool, cancel: bool) -> void:
	if dir != Vector2i.ZERO:
		move(dir.x, dir.y)
	if ok:
		confirm()
	elif cancel:
		Tempest.Sound.play("back")
		back.emit()


func _show() -> void:
	var random: bool = not _ids[cursor] in StageView.IDS  # Random: no stage to play in the preview
	_clip.hide()
	_read.clear()
	_rest = -1 if random else REST
	_canvas.queue_redraw()


func _columns() -> int:
	return COLUMNS_MANY if _ids.size() >= MANY else COLUMNS


func _tile(k: int) -> Rect2:
	if _ids.size() >= MANY:
		return Rect2(GRID_MANY + STEP_MANY * Vector2(k % COLUMNS_MANY, k / COLUMNS_MANY), TILE_MANY)
	return Rect2(GRID + STEP * Vector2(k % COLUMNS, k / COLUMNS), TILE)


func _tile_at(p: Vector2) -> int:
	for k in _ids.size():
		if _tile(k).has_point(p):
			return k
	return -1


func _draw_screen() -> void:
	_canvas.draw_texture(Tempest.MENU_BG, Vector2.ZERO)  # the Tempest backdrop, dimmed under the choices
	_canvas.draw_rect(Rect2(Vector2.ZERO, StageView.SCREEN), Color(Tempest.INK, 0.62))
	_canvas.draw_texture_rect(Tempest.STONE, Rect2(Vector2.ZERO, StageView.SCREEN), true, Color(1, 1, 1, 0.22))
	_canvas.draw_string(Tempest.HEAD, Vector2(40, 54), "CHOOSE A STAGE", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Tempest.GOLD.lerp(Tempest.CREAM, 0.5))
	_canvas.draw_texture(Tempest.DIVIDER, Vector2(48, 60))
	if picker_seat >= 0:
		_canvas.draw_string(_font, Vector2(330, 52), "%s picks the stage" % PlayerNames.shown(picker_seat), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Tempest.GOLD)
	if _ids[cursor] == RANDOM:
		_canvas.draw_rect(PREVIEW, Color(Tempest.INK, 0.9))
		_centred(PREVIEW.get_center() + Vector2(0, 30), "?", 96)
	elif cursor < _thumbs.size() and _thumbs[cursor] != null:
		_canvas.draw_texture_rect(_thumbs[cursor], PREVIEW, false)  # under the preview, until that plays
	_canvas.draw_string(Tempest.HEAD, Vector2(40, PREVIEW.end.y + 46), _names[cursor].to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Tempest.CREAM)
	for k in _ids.size():
		var r := _tile(k)
		if k == cursor:  # the chosen tile: a soft gold glow round a gold edge
			for g in 3:
				_canvas.draw_rect(r.grow(4 + g * 2), Color(Tempest.GOLD, 0.12 - g * 0.035))
			_canvas.draw_rect(r.grow(3), Tempest.GOLD)
		if k < _thumbs.size() and _thumbs[k] != null:
			_canvas.draw_texture_rect(_thumbs[k], r, false)
		else:
			_canvas.draw_rect(r, Color(Tempest.INK, 0.9))
			_centred(r.get_center() + Vector2(0, 14), "?", 40)
		_canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), Color(1, 0.94, 0.8, 0.18))  # a lit top edge
		_canvas.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 1), Vector2(r.size.x, 1)), Color(0, 0, 0, 0.4))
		if k != cursor:
			_canvas.draw_rect(r, Color(Tempest.INK, 0.4))  # the others dim
			_canvas.draw_rect(r, Color(Tempest.BRONZE, 0.5), false, 1.0)
		if INFO and k < _thumbs.size():  # its name on a dark strip along the tile's foot
			_canvas.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 18), Vector2(r.size.x, 18)), Color(Tempest.INK, 0.75))
			_centred(r.position + Vector2(r.size.x / 2.0, r.size.y - 5), _labels[k], 13)
		if _ids[k] in random_out:  # not in Random's pool: dimmed to 45 %, and it says so
			_canvas.draw_rect(r, Color(Tempest.INK, 0.55))
			_centred(r.get_center() + Vector2(0, 2), "out", 14)
	if INFO:
		_canvas.draw_string(_font, Vector2(40, PREVIEW.end.y + 70), layout_tag(_ids[cursor]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Tempest.MUTED)
		if _ids[cursor] != RANDOM:
			_draw_outline(_ids[cursor])
	var stocked: bool = not online and not by_score
	if stocked:
		_canvas.draw_rect(STOCKS, Color(Tempest.INK, 0.8))
		_canvas.draw_rect(STOCKS, Color(Tempest.BRONZE, 0.7), false, 1.0)
		_centred(STOCKS.get_center() + Vector2(0, 7), "<   STOCKS  %d   >" % stocks, 20)
	var timed: bool = MatchClock.CLOCK and not online
	if timed:
		_canvas.draw_rect(TIME, Color(Tempest.INK, 0.8))
		_canvas.draw_rect(TIME, Color(Tempest.BRONZE, 0.7), false, 1.0)
		_centred(TIME.get_center() + Vector2(0, 6), "<   %s   >" % MatchClock.label(minutes), 16)
	_hints.set_texts(KEYS_HINT + ("" if not stocked else "      Q / E: stocks") + ("      T: time" if timed else "") + "      X: Random pool",
		PAD_HINT + ("" if not stocked else "      Shoulders: stocks") + ("      Top button: time" if timed else "") + "      Left button: Random pool")


## Stage `id`'s floor, platforms, ledges and side KO lines, from core/stage.gd, in OUTLINE at one scale for every stage.
func _draw_outline(id: String) -> void:
	var s := Stage.new(id)
	var sub := float(Stage.SUB)
	var at := func(x: float, y: float) -> Vector2:
		return OUTLINE.position + (Vector2(x, y) - OUTLINE_WORLD.position) * OUTLINE.size / OUTLINE_WORLD.size
	_canvas.draw_rect(OUTLINE, Color(Tempest.INK, 0.8))
	var shift_l: float = (s.floor_left - Stage.FLOOR_LEFT) / sub  # Sim.apply_tuning moves the side lines with the floor
	var shift_r: float = (s.floor_right - Stage.FLOOR_RIGHT) / sub
	for x: float in [s.blast_left / sub + shift_l, s.blast_right / sub + shift_r]:
		_canvas.draw_line(at.call(x, OUTLINE_WORLD.position.y), at.call(x, OUTLINE_WORLD.end.y), Color(0.8, 0.25, 0.2, 0.8), 1.0)
	var top: Vector2 = at.call(s.floor_left / sub, s.floor_y / sub)
	_canvas.draw_rect(Rect2(top, at.call(s.floor_right / sub, s.floor_bottom / sub) - top), Tempest.BRONZE)
	for p: Vector3i in s.platforms:  # x from, x to, y: thin lines
		_canvas.draw_line(at.call(p.x / sub, p.z / sub), at.call(p.y / sub, p.z / sub), Tempest.CREAM, 1.0)
	if not s.walk_off:
		for x: int in [s.floor_left, s.floor_right]:
			_canvas.draw_circle(at.call(x / sub, s.floor_y / sub), 2.0, Tempest.GOLD)


func _centred(at: Vector2, text: String, size: int) -> void:
	var w: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_canvas.draw_string(_font, at - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Tempest.CREAM)
