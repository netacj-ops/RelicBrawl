class_name StageSelect
extends MapScreen
## Stage select (MVP §11), before a local fight as on Ultimate: a tile for each stage and a Random tile, the name, and
## a big preview that plays, in the menus' one look (view/map_screen.gd). Arrows, WASD, the d-pad or the left stick move; Enter, a keyboard's Attack key (as bound,
## view/bindings.gd), the pad's right face button or Start fight there; Esc, a keyboard's Special key or the pad's
## bottom button go back. The mouse points and clicks. A confirm acts on its press; the fight does not take
## it before it is let go (InputReader.hush()). Q and E, - and +, the pad's shoulders or a click on its arrows set the stocks (offline).
## P, a press of the pad's right stick or a click takes the platforms off every stage, or puts them back.
## Each tile has its name; under the preview a layout tag and the floor's outline from core/stage.gd (decision 147).
## Random never draws the stage just played, and the select reopens on Random after Random picked.
## From 9 tiles on the grid is three across with smaller tiles (15 places), from 16 four across (20 places: 19 stages and Random). X or the pad's left face button takes the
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
const TILE_MANY := Vector2(122, 68)
const GRID_MANY := Vector2(540, 80)
const STEP_MANY := Vector2(129, 82)
const MOST := 16  # from this many: four across, 20 places
const COLUMNS_MOST := 4
const TILE_MOST := Vector2(100, 56)
const GRID_MOST := Vector2(536, 80)
const STEP_MOST := Vector2(103, 82)
const POOL_MIN := 2  # Random keeps this many stages at least
const POOL_KEYS := [KEY_X]
const POOL_BUTTONS := [JOY_BUTTON_X]  # the left face button
const PREVIEW := Rect2(56, 80, 464, 261)
const CARD_AT := Vector2(722, 16)  # a player card over the tiles; a second one left of it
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
const CAPTION := Color("8f7f78")  # of a stage not chosen: calm, without an edge
const STOCKS := Rect2(56, 428, 190, 36)  # the stocks picker: a click on its left half takes one, the right adds one
const STOCKS_MAX := 99  # the tuning's own limit for lives
const TIME := Rect2(270, 428, 250, 36)  # the time picker beside it (view/match_clock.gd): the left half steps back, the right on
const TIME_KEYS := {KEY_T: 1}
const TIME_BUTTONS := {JOY_BUTTON_Y: 1}  # the top face button
const PLATFORMS := Rect2(56, 466, 250, 36)  # with them or the main deck alone, under those two
const PLATFORM_KEYS := [KEY_P]
const PLATFORM_BUTTONS := [JOY_BUTTON_RIGHT_STICK]
const INFO := true  # decision 147's look: tile names and the layout tag (false: as before)
const IRON := [Color("191112"), Color("4a3d3a"), Color("2b2222")]  # a picture's frame: its edge, its lit side, the iron
const GILT := [Color("191112"), Color("fce5ac"), Color("d69e54")]  # and the chosen one's
const LIFT := 6.0  # px the chosen picture grows to each side
static var random_pick := ""  # the stage Random drew last, "" once a stage is picked by hand
static var random_out := PackedStringArray()  # the stages Random never draws; kept with the last picks (view/main.gd)

var picker_seat := -1  # the player whose pick this is (the rules' stage choice); -1 = anyone

var cursor := 0
var stocks := 3  # the lives each fighter starts with: view/main.gd reads it on `chosen`
var online := false  # no rules to pick (training): no stocks or time picker
var lined := false  # a line-up match: one life a fighter, no stocks to pick
var by_score := false  # a Time match: a clock always, and no stocks to pick
var platforms := true  # false: every stage without its platforms, Random's too; view/main.gd reads it on `chosen`
var minutes := 0  # the match's time limit, 0 = none: view/main.gd reads it on `chosen`
var _ids: PackedStringArray  # the stages offered, then Random
var _names := PackedStringArray()
const SHORT := {"colosseum": "Colosseum", "temple": "Temple", "castle": "Castle", "pyramid": "Summit", "causeway": "Causeway",
	"fjord": "Fjord", "steppe": "Grass Sea", "swamp": "Swamp", "montsaintmichel": "St-Michel", "hotgates": "Hot Gates", "citadel": "Citadel", "cloudstep": "Monastery",
	"oldstones": "Stones", "quay": "The Cave",
	"harlech": "Harlech", "hohenwerfen": "Snow Pass", "malbork": "Malbork", "grove": "The Grove", "fleet": "The Fleet"}  # on the small pictures; the whole name stands under the big one
var _labels := PackedStringArray()  # the names on the tiles
var _thumbs: Array[Texture2D] = []
var _frame := 0
var _rest := 0  # ticks until the preview comes for the tile the cursor rests on; -1: it is there
var _read := {}  # its pictures, read one a tick, so no step of the cursor waits for them
static var _thumb := {}  # stage -> its tile's picture, read once a run
var _sticks := {}  # each pad's left stick, from its own motion events
var _aims := {}  # the way each pad's stick last pointed, so one push moves one tile
var _clip := Control.new()
var _preview := StageView.new()
var _last := ""  # the stage Random may not draw: the one just played


func _init(current: String, lives := 3, time := 0, scored := false, ids := StageView.IDS) -> void:
	super(true, "", 0.0)
	stocks = clampi(lives, 1, STOCKS_MAX)
	by_score = scored
	minutes = time if time in RulesScreen.TIMES else 0
	if by_score and minutes == 0:
		minutes = Sim.TIME_DEFAULT / 3600
	_ids = ids.duplicate()
	for id in ids:
		var d: Dictionary = StageView.info(id)
		_names.append(String(d.get("name", id)))
		_labels.append(String(SHORT.get(id, d.get("name", id))))
		_thumbs.append(thumb(id))
	_ids.append(RANDOM)
	_names.append("Random")
	_last = current
	cursor = _ids.find(RANDOM) if current != "" and current == random_pick else maxi(_ids.find(current), 0)
	_clip.position = PREVIEW.position
	_clip.size = PREVIEW.size
	_clip.clip_contents = true  # the far plate's overscan and the wide layers stay inside the frame
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.scale = PREVIEW.size / StageView.SCREEN
	_clip.add_child(_preview)
	add_child(_clip)
	_show()


static func thumb(id: String) -> Texture2D:
	if not _thumb.has(id):
		_thumb[id] = load(StageView.DIR % id + String(StageView.info(id).get("thumb", "thumb.png")))
	return _thumb[id]


## Reads the next tile's picture, one a call, under the title and the menu (as FighterSelect.warm_next). False: all are read.
static func warm_next() -> bool:
	for id in StageView.IDS:
		if not _thumb.has(id):
			if Ahead.come(StageView.DIR % id + String(StageView.info(id).get("thumb", "thumb.png"))):
				Transition.read(thumb(id))
			return true
	return false


func _physics_process(_delta: float) -> void:
	_frame += 1
	if _rest > 0:
		_rest -= 1
	elif _rest == 0 and not _read_next(false) and (Transition.fresh.is_empty() or not Transition.touching):
		_rest = -1
		_preview.show_stage(_ids[cursor], platforms)
		_clip.show()
	elif _rest < 0 and _clip.visible and (not Ahead.alone or online):  # in the browser each big sheet would stop the select: read under the splash (main.gd _come_alive), which training has not
		_read_next(true)
	if _clip.visible:
		_preview.at_frame(_frame)


## Reads one more picture of the preview, or once that stands (`fight`) of what only the fight shows: at the press they came
## all in one frame, and a sea's sheets would hold the preview up. False once all are in.
func _read_next(fight: bool) -> bool:
	var id: String = _ids[cursor]
	var paths: Array = StageView.layers(id, StageView.TRIAL_LOOKS, platforms).filter(func(l: Dictionary) -> bool: return (l.has("bits") or l.has("loop")) == fight) \
			.map(func(l: Dictionary) -> String: return StageView.DIR % id + String(l.file))
	for path: String in paths + (Array(StageView.living_files(id, platforms)) if fight else []):
		if not _read.has(path):
			if Ahead.come(path):
				_read[path] = load(path)
				Transition.read(_read[path])  # to the graphics card one a frame, not all as the preview comes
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
static func layout_tag(id: String, thin := true) -> String:
	if id == RANDOM:
		return "Any stage but the one just played"
	var s := Stage.new(id, thin)
	var tag: String = "Walk-off, no ledges" if s.walk_off else ("Walk-off left, ledge right" if Stage.OPEN_LEFT.has(id) else "Ledges at both ends")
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
	if online or by_score or lined:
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


## The platforms off or on; a stage that has none has nothing to choose.
func toggle_platforms() -> void:
	if not _has_platforms():
		Tempest.Sound.play("back")
		return
	platforms = not platforms
	Tempest.Sound.play("move")
	_show()


func _has_platforms() -> bool:
	return _ids[cursor] == RANDOM or Stage.THIN.has(_ids[cursor])


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return  # picked or left already
	seen(event)
	var key := event as InputEventKey
	if key != null:
		var k: int = key.physical_keycode
		var ok: bool = k in CONFIRM_KEYS or k in Bindings.keys_of("attack")
		var cancel: bool = k in BACK_KEYS or (k in Bindings.keys_of("special") and not STOCK_KEYS.has(k))  # E is both: here it adds a stock
		if key.pressed and not key.echo and k in POOL_KEYS and not ok and not cancel:
			get_viewport().set_input_as_handled()
			toggle_pool()
			return
		if key.pressed and not key.echo and k in PLATFORM_KEYS and not ok and not cancel:
			get_viewport().set_input_as_handled()
			toggle_platforms()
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
		if b in PLATFORM_BUTTONS:
			toggle_platforms()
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
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and PLATFORMS.has_point(click.position):
			toggle_platforms()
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
	_slid = 0
	_read.clear()
	_rest = -1 if random else REST
	if not random:
		Packs.hurry("map/" + _ids[cursor])
	_canvas.queue_redraw()


func _columns() -> int:
	return COLUMNS_MOST if _ids.size() >= MOST else COLUMNS_MANY if _ids.size() >= MANY else COLUMNS


func _tile(k: int) -> Rect2:
	if _ids.size() >= MOST:
		return Rect2(GRID_MOST + STEP_MOST * Vector2(k % COLUMNS_MOST, k / COLUMNS_MOST), TILE_MOST)
	if _ids.size() >= MANY:
		return Rect2(GRID_MANY + STEP_MANY * Vector2(k % COLUMNS_MANY, k / COLUMNS_MANY), TILE_MANY)
	return Rect2(GRID + STEP * Vector2(k % COLUMNS, k / COLUMNS), TILE)


func _tile_at(p: Vector2) -> int:
	for k in _ids.size():
		if _tile(k).has_point(p):
			return k
	return -1


func _draw_screen() -> void:
	draw_scene("CHOOSE A STAGE", "%s picks" % PlayerNames.shown(picker_seat) if picker_seat >= 0 else "")
	_frame_of(PREVIEW, IRON)
	if _ids[cursor] == RANDOM:
		_carve(PREVIEW.get_center().x - _wide("?", 110) / 2.0, PREVIEW.get_center().y, "?", 110, Tempest.PLAQUE_INK)
	elif cursor < _thumbs.size() and _thumbs[cursor] != null:
		_canvas.draw_texture_rect(_thumbs[cursor], PREVIEW, false)  # under the preview, until that plays
	draw_word(Rect2(0, PREVIEW.end.y + 10.0, LINE_W, 34), _names[cursor], 30, Tempest.GOLD, LABEL_X, PREVIEW.end.x)
	for k in _ids.size():
		if k != cursor:
			_draw_tile(k, _tile(k))
	_draw_tile(cursor, _tile(cursor))  # over its neighbours
	if INFO:
		_pixels(LABEL_X, PREVIEW.end.y + 55.0, layout_tag(_ids[cursor], platforms), QUIET)
	var stocked: bool = not online and not by_score and not lined
	var timed: bool = MatchClock.CLOCK and not online
	if stocked:
		_draw_rule(STOCKS, "Stocks", str(stocks))
	if timed:
		_draw_rule(TIME, "Time limit", MatchClock.label(minutes).trim_prefix("TIME  "))
	if _has_platforms():
		_draw_rule(PLATFORMS, "Platforms", "On" if platforms else "Off")
	else:
		_pixels(PLATFORMS.position.x, PLATFORMS.get_center().y, "Platforms", CAPTION)
		_carve(PLATFORMS.get_center().x + 6.0, PLATFORMS.get_center().y, "None", 24, CAPTION)
	draw_foot(hints(stocked, timed))


func hints(stocked: bool, timed: bool) -> Array:
	var out: Array = []
	if stocked:
		out.append(["%s %s" % [button(JOY_BUTTON_LEFT_SHOULDER), button(JOY_BUTTON_RIGHT_SHOULDER)] if Menu.on_pad else "Q E", "stocks"])  # the shoulders
	if timed:
		out.append([button(JOY_BUTTON_Y) if Menu.on_pad else "T", "time"])
	if _has_platforms():
		out.append([button(PLATFORM_BUTTONS[0]) if Menu.on_pad else "P", "platforms"])
	out.append([button(JOY_BUTTON_X) if Menu.on_pad else "X", "random pool"])
	out.append([button(JOY_BUTTON_B) if Menu.on_pad else "Enter", "pick"])
	out.append([button(JOY_BUTTON_A) if Menu.on_pad else "Esc", "back"])
	return out


## A thin frame round picture r: a dark edge, iron with its upper side lit, or gilt.
func _frame_of(r: Rect2, inks: Array) -> void:
	_canvas.draw_rect(r.grow(3), inks[0])
	_canvas.draw_rect(r.grow(2), inks[2])
	_canvas.draw_rect(Rect2(r.position - Vector2(2, 2), Vector2(r.size.x + 4.0, 1)), inks[1])
	_canvas.draw_rect(Rect2(r.position - Vector2(2, 2), Vector2(1, r.size.y + 4.0)), inks[1])
	_canvas.draw_rect(r, inks[0])


## A stage's small picture with its name; the chosen one lifted, bright, in a gilt frame, the others dim in iron.
func _draw_tile(k: int, r: Rect2) -> void:
	var on: bool = k == cursor
	var out: bool = _ids[k] in random_out  # not in Random's pool: darker, and it says so
	if on:
		var up: float = LIFT if Transition.reduced else roundf(LIFT * (1.0 - pow(1.0 - float(_slid) / SLIDE, 2.0)))
		r = r.grow_individual(up, up * 0.56, up, up * 0.56)
		_halos.append(r.grow(34.0))
		_canvas.draw_rect(Rect2(r.position + Vector2(-1, 4), r.size + Vector2(6, 4)), Color(UNDER, 0.55))  # it stands off the wall
	_frame_of(r, GILT if on else IRON)
	if k < _thumbs.size() and _thumbs[k] != null:
		_canvas.draw_texture_rect(_thumbs[k], r, false, Color.WHITE if on else Color(0.56, 0.52, 0.52) * (0.6 if out else 1.0))
	else:
		_carve(r.get_center().x - _wide("?", 40) / 2.0, r.get_center().y, "?", 40, Tempest.PLAQUE_INK if on else QUIET)
	if out:
		_pixels(r.get_center().x - _width("out") / 2.0, r.position.y + 22.0, "out", QUIET)
	if INFO and k < _thumbs.size():
		for y in 6:  # the picture darkens toward its name
			_canvas.draw_rect(Rect2(r.position.x, r.end.y - 24.0 + y * 4.0, r.size.x, 4), Color(UNDER, 0.16 + 0.13 * y))
		PixelLetters.say(_canvas, r.get_center().x - _width(_labels[k]) / 2.0, r.end.y - 9.0, _labels[k], Tempest.PLAQUE_INK if on else CAPTION, UNDER if on else Color.TRANSPARENT)


## Stocks or time: a click on its left half steps back, on its right half on.
func _draw_rule(r: Rect2, label: String, value: String) -> void:
	var y: float = r.get_center().y
	_pixels(r.position.x, y, label, QUIET)
	var from: float = r.get_center().x + 6.0
	var end: float = _carve(from, y, value, 24, Tempest.CREAM)
	_chevron(Vector2(from - 12.0, y), -1)
	_chevron(Vector2(end + 12.0, y), 1)
