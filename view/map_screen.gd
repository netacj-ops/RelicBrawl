class_name MapScreen
extends CanvasLayer
## What the plain screens share, first made for the match rules (view/rules_screen.gd; the owner, 2026-12-22: "I really
## like the Colosseum rule screen setup"): one of the game's maps, dimmed, with a fighter breathing on its stage; a title;
## lines of a label and a value, a bronze band sliding to the chosen one; the crimson band that starts; the foot's hints.
## A screen extends this, gives the map and the fighter, and draws itself in _draw_screen() with the draw_ helpers.
## Each helper notes in _spots what a click there does; hand every event to seen(), and the mouse's to clicked().

const LINE_W := 640.0  # the bronze band, in from the screen's left edge
const LABEL_X := 56.0
const VALUE_END := 616.0  # where a value ends at the latest: the fighter stands beyond it
const CLOTH := Rect2(0, 444, 960, 50)
const FOOT := Rect2(0, 512, 960, 28)
const QUIET := Color("bcaa9c")  # what is not chosen
const UNDER := Color("140c0c")
const DARK_LINE := Color("0e090e")
const SLIDER_W := 240.0
const SLIDE := 3  # held frames (Tempest.Motion.TICKS each) the band takes to the next line

## The maps whose stage is not in their far.png: drawn whole (view/stage_view.gd) and sunk by one colour each, so a map
## keeps its own hue and the words stay at 6:1, the quiet ones near 4:1.
const SUNK := {"fjord": Color(0.33, 0.36, 0.38), "montsaintmichel": Color(0.34, 0.37, 0.33), "steppe": Color(0.39, 0.36, 0.28),
	"swamp": Color(0.33, 0.37, 0.32), "quay": Color(0.31, 0.38, 0.39), "citadel": Color(0.50, 0.46, 0.62),
	"oldstones": Color(0.39, 0.39, 0.41), "pyramid": Color(0.51, 0.66, 0.63)}

var _canvas := Control.new()
var _glow := Control.new()  # his light, under him
var _motes := Control.new()  # and over him
var _map: Texture2D = null
var _stage: StageView = null  # in _map's place on the SUNK maps
var _man: FramePlayer = null  # null: nobody stands there
var _feet: Vector2
var _t := 0.0  # ticks since the screen opened
var _drawn := -1  # the held frame shown now
var _band := Rect2()  # where the band is; it slides from _from to _to
var _from := Rect2()
var _to := Rect2()
var _slid := SLIDE
var _spots: Array = []  # what a click does, as last drawn: [Rect2, Callable], the topmost last
var _leaning := {}  # pad -> the side its stick is pushed to (side())
var _pad_words := []  # [Menu.on_pad, Menu.last_pad] of the foot's words


## `map`: a folder of art/stages; `feet`: where its painting has room on the stage, right of the lines; `fighter` "": nobody.
## `map` "": none, what is under the screen shows through (the pause).
func _init(map: String, fighter: String, feet: Vector2) -> void:
	layer = 10
	_feet = feet
	if SUNK.has(map):
		_stage = StageView.new()
		_stage.show_stage(map)
		_stage.modulate = SUNK[map]
		_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		for part in _stage.get_children():  # the moving platform would hang behind the words
			part.visible = (part as StageView.Layer).follow < 0
		add_child(_stage)
	elif map != "":
		_map = load("res://art/stages/%s/far.png" % map)
	_canvas.draw.connect(func() -> void:
		_spots.clear()
		_draw_screen())
	_glow.draw.connect(func() -> void: _field(_glow, false))
	_motes.draw.connect(func() -> void: _field(_motes, true))
	for c: Control in [_canvas, _glow, _motes]:
		c.size = StageView.SCREEN
		c.mouse_filter = Control.MOUSE_FILTER_STOP if c == _canvas else Control.MOUSE_FILTER_IGNORE
		add_child(c)
	stand(fighter)


## `fighter` on the stage in the place of who stood there; "" nobody.
func stand(fighter: String) -> void:
	if _man != null:
		if _man.warrior == fighter:
			return
		_man.free()
		_man = null
	_glow.visible = fighter != ""
	_motes.visible = fighter != ""
	if fighter == "":
		return
	_man = FramePlayer.new(fighter)
	_man.set_light({})  # unlit: even pixels at any window size
	_man.scale = Vector2(-2, 2)  # he looks at the lines
	_man.position = _feet
	_man.play("idle", 0)
	add_child(_man)
	move_child(_man, _motes.get_index())


## The screen's own drawing.
func _draw_screen() -> void:
	pass


func _process(delta: float) -> void:
	_t += delta * 60.0
	var held: int = int(_t) / Tempest.Motion.TICKS
	if held == _drawn:
		return
	_drawn = held
	if _stage != null:
		_stage.at_frame(int(_t))
	if _man != null:
		_pose(int(_t))
		_glow.queue_redraw()
		_motes.queue_redraw()
	if _slid < SLIDE:  # quick off the line, whole pixels
		_slid += 1
		var k: float = 1.0 - pow(1.0 - float(_slid) / SLIDE, 2.0)
		_band = Rect2(_from.position.lerp(_to.position, k).round(), _from.size.lerp(_to.size, k).round())
		_canvas.queue_redraw()


## His drawing at tick t.
func _pose(t: int) -> void:
	_man.play("idle", t)


func _field(on: Control, front: bool) -> void:
	Tempest.field(on, _feet, Color("d94040", 0.55), int(_t), 1000 + int(_t), true, front)


## The band to line r: it slides there, or with `at_once` stands there.
func band_to(r: Rect2, at_once := false) -> void:
	_from = _band
	_to = r
	_slid = SLIDE if at_once else 0
	if at_once:
		_band = r
	_canvas.queue_redraw()


## Line k of n under the title: `tall` apart, closer when there are many, never over each other or the cloth.
static func line_rect(k: int, n: int, top := 80.0, tall := 44.0) -> Rect2:
	var pitch: float = clampf(floorf(360.0 / n), 20.0, tall)
	var gap: float = 2.0 if pitch < 24.0 else 4.0 if pitch < 30.0 else 6.0 if pitch < 50.0 else 14.0
	return Rect2(0, top + k * pitch, LINE_W, pitch - gap)


## An event's device: the foot's words follow the one last used.
func seen(event: InputEvent) -> void:
	Menu.saw(event)
	if _pad_words != [Menu.on_pad, Menu.last_pad]:
		_canvas.queue_redraw()


## -1 or 1 for a press to the left or right: an arrow (held, it repeats), A or D, the D-pad, one push of the stick (with a
## focus it comes as the D-pad's press: Menu.Held).
func side(event: InputEvent) -> int:
	var stick := event as InputEventJoypadMotion
	if stick != null:
		if stick.axis != JOY_AXIS_LEFT_X:
			return 0
		var to: int = int(signf(stick.axis_value)) if absf(stick.axis_value) > 0.6 else 0
		var was: int = _leaning.get(stick.device, 0)
		_leaning[stick.device] = to
		return to if to != was and event != Menu.Held.spent and get_viewport().gui_get_focus_owner() == null else 0
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	if not event.is_pressed():
		return 0
	if key != null:
		return {KEY_LEFT: -1, KEY_A: -1, KEY_RIGHT: 1, KEY_D: 1}.get(key.physical_keycode, 0)
	return {JOY_BUTTON_DPAD_LEFT: -1, JOY_BUTTON_DPAD_RIGHT: 1}.get(pad.button_index, 0) if pad != null else 0


## The mouse: a hand over what can be clicked, and a left click does it.
func clicked(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse == null:
		return
	var does := Callable()
	for spot: Array in _spots:
		if (spot[0] as Rect2).has_point(mouse.position):
			does = spot[1]
	_canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if does.is_valid() else Control.CURSOR_ARROW
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and does.is_valid():
		does.call()


## The dimmed map, the title with a note beside it, and the band.
func draw_scene(title: String, note := "") -> void:
	if _map != null:
		_canvas.draw_texture(_map, ((StageView.SCREEN - _map.get_size()) / 2.0).round())
		_canvas.draw_rect(Rect2(Vector2.ZERO, StageView.SCREEN), Color(Tempest.INK, 0.5))
	var end: float = _carve(LABEL_X, 48, title, 36, Tempest.PLAQUE_INK)
	if note != "":
		_pixels(end + 30.0, 50, note, Tempest.GOLD)
	if not _band.has_area():  # a screen without lines
		return
	_canvas.draw_rect(_band, Tempest.PLAQUE)
	_canvas.draw_rect(Rect2(_band.position + Vector2(0, 1), Vector2(_band.size.x, 1)), Color("a07238"))
	_edges(_band)
	_arrow(Vector2(38, _band.get_center().y), 1, _band.size.y)


## A line's label; a click anywhere on the line calls `pick`.
func draw_label(r: Rect2, text: String, on: bool, pick: Callable) -> void:
	_spots.append([r, pick])
	_pixels(LABEL_X, r.get_center().y, text, Tempest.PLAQUE_INK if on else Tempest.CREAM)


## A line's value from x on, between two arrows when the line is chosen; `step` takes the -1 or 1 clicked. Returns its end.
func draw_value(r: Rect2, x: float, text: String, size: int, on: bool, step: Callable) -> float:
	var y: float = r.get_center().y
	while size > 12 and _wide(text, size) > VALUE_END - x - 24.0:
		size -= 1
	var end: float = _carve(x, y, text, size, Tempest.PLAQUE_INK)
	_spots.append([Rect2(x - 4.0, r.position.y, end - x + 36.0, r.size.y), step.bind(1)])
	if on:
		_arrow(Vector2(x - 24.0, y), -1, r.size.y)
		_arrow(Vector2(end + 24.0, y), 1, r.size.y)
		_spots.append([Rect2(x - 36.0, r.position.y, 32, r.size.y), step.bind(-1)])
	return end


## A line's few choices side by side, the one that holds underlined; `step` takes how far the clicked one is from it.
func draw_choices(r: Rect2, x: float, all: PackedStringArray, now: int, on: bool, step: Callable, size := 28) -> void:
	var y: float = r.get_center().y
	for i in all.size():
		var end: float = _carve(x, y, all[i], size, Tempest.PLAQUE_INK if i == now else (Color("d6b684") if on else QUIET))
		if i == now:
			_canvas.draw_rect(Rect2(x, y + 16.0, end - x, 3), Tempest.GOLD)
		_spots.append([Rect2(x - 8.0, r.position.y, end - x + 16.0, r.size.y), step.bind(i - now)])
		x = end + 22.0


## A line that opens a page: a quiet word on what is there, and an arrow when it is chosen.
func draw_door(r: Rect2, x: float, text: String, on: bool, open: Callable) -> void:
	var end: float = _pixels(x, r.get_center().y, text, Tempest.PLAQUE_INK if on else QUIET)
	if on:
		_arrow(Vector2(end + 22.0, r.get_center().y), 1, r.size.y)
	_spots.append([r, open])


## Capitals on a line from x on, smaller when they would pass `end`; returns where they end.
func draw_word(r: Rect2, text: String, size: int, ink: Color, x := LABEL_X, end := VALUE_END) -> float:
	while size > 12 and _wide(text, size) > end - x:
		size -= 1
	return _carve(x, r.get_center().y, text, size, ink)


## "2 OF 3" over the foot, its arrow down while a page follows and up on the last; a click calls `turn`.
func draw_page_mark(n: int, of: int, turn: Callable, y := FOOT.position.y - 15.0) -> void:
	draw_arrow_down(n == of, y)
	var end: float = _pixels(84.0, y, "%d of %d" % [n, of], QUIET)
	_spots.append([Rect2(LABEL_X, y - 12.0, end - LABEL_X + 8.0, 24), turn])


## The small arrow over the foot: more below, or with `up` back to the top.
func draw_arrow_down(up := false, y := FOOT.position.y - 15.0) -> void:
	for i in 6:
		_canvas.draw_rect(Rect2(LABEL_X + i, y - 3.0 + (5 - i if up else i), 11 - 2 * i, 1), Tempest.PLAQUE_INK)


## Small words on a line that end at x.
func draw_right(x: float, y: float, text: String, ink: Color) -> void:
	_pixels(x - _width(text), y, text, ink)


## A line's level, 0 to 1, from x on (ListScreen.add_slider lays the real slider over it).
func draw_level(r: Rect2, x: float, level: float) -> void:
	var y: float = roundf(r.get_center().y)
	var to: float = roundf(SLIDER_W * level)
	_canvas.draw_rect(Rect2(x + 1.0, y, SLIDER_W, 3), UNDER)
	_canvas.draw_rect(Rect2(x, y - 2.0, SLIDER_W, 3), QUIET)
	_canvas.draw_rect(Rect2(x, y - 3.0, to, 5), Tempest.GOLD)
	_canvas.draw_rect(Rect2(x + to - 4.0, y - 10.0, 8, 19), Tempest.PLAQUE_INK)


## Running words in the body letters, wrapped at `wide`; returns how tall they are.
func draw_text(x: float, y: float, text: String, size: int, ink: Color, wide: float) -> float:
	var at := Vector2(x, y + Tempest.BODY.get_ascent(size))
	for c: Array in [[Vector2.ONE, UNDER], [Vector2.ZERO, ink]]:
		_canvas.draw_multiline_string(Tempest.BODY, at + c[0], text, HORIZONTAL_ALIGNMENT_LEFT, wide, size, -1, c[1])
	return Tempest.BODY.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide, size).y


## The crimson band with the one word that goes on: READY TO FIGHT's cloth, its weave and folds.
func draw_cloth(word: String, go: Callable) -> void:
	_canvas.draw_rect(CLOTH, Tempest.CRIMSON)
	for y in range(int(CLOTH.position.y) + 3, int(CLOTH.end.y) - 2, 3):
		_canvas.draw_rect(Rect2(0, y, CLOTH.size.x, 1), Color("761a1e"))
	for x in range(43, int(CLOTH.size.x), 43):
		_canvas.draw_rect(Rect2(x, CLOTH.position.y, 1, CLOTH.size.y), Tempest.CRIMSON_FOLD)
	_edges(CLOTH)
	Tempest.carve(_canvas, CLOTH.get_center() + Vector2(0, 1), word, 32, Color("f0d080"), Color("28080a"))
	_spots.append([CLOTH, go])


## The foot's hints, each [the button, what it does] and, if a click does it too, a Callable.
func draw_foot(hints: Array) -> void:
	_pad_words = [Menu.on_pad, Menu.last_pad]
	_canvas.draw_rect(FOOT, Color(Tempest.INK, 0.88))
	var wide := -22.0
	for h: Array in hints:
		wide += _width(h[0]) + _width(h[1]) + 34.0
	draw_hints(hints, roundf((FOOT.size.x - wide) / 2.0), FOOT.get_center().y)


## Hints in a row from x on, their middle on y.
func draw_hints(hints: Array, x: float, y: float) -> void:
	for h: Array in hints:
		var from: float = x
		_canvas.draw_rect(Rect2(x - 5.0, y - 10.0, _width(h[0]) + 11.0, 20), Tempest.PLAQUE)
		x = _pixels(x, y, h[0], Tempest.PLAQUE_INK) + 12.0
		x = _pixels(x, y, h[1], Tempest.CREAM)
		if h.size() > 2:
			_spots.append([Rect2(from - 5.0, y - FOOT.size.y / 2.0, x - from + 10.0, FOOT.size.y), h[2]])
		x += 22.0


## A pad's button by the name printed on it.
static func button(b: JoyButton) -> String:
	return Bindings.code_name("joy:%d" % b, Menu.last_pad)


## The gilt line and the dark one along a band's top and foot.
func _edges(r: Rect2) -> void:
	for line: Array in [[r.position.y - 1.0, DARK_LINE], [r.position.y, Tempest.GOLD], [r.end.y - 1.0, Tempest.GOLD], [r.end.y, DARK_LINE]]:
		_canvas.draw_rect(Rect2(r.position.x, line[0], r.size.x, 1), line[1])


## A stepped arrowhead with its tip at `tip`, to the right (1) or the left (-1), smaller in a low line.
func _arrow(tip: Vector2, way: int, high: float) -> void:
	var tall: float = 2.0 if high > 24.0 else 1.0
	for ink: Array in [[tall, UNDER], [0.0, Tempest.PLAQUE_INK]]:
		for i in 11:
			var half: float = floorf(i / 2.0) * tall
			_canvas.draw_rect(Rect2(tip.round() + Vector2(-way * i + ink[0], -half + ink[0]), Vector2(1, half * 2.0 + 1.0)), ink[1])


## Carved capitals (Tempest.carve) that start at x, their middle on y; returns where they end.
func _carve(x: float, y: float, text: String, size: int, ink: Color) -> float:
	var w: float = _wide(text, size)
	Tempest.carve(_canvas, Vector2(x + w / 2.0, roundf(y) + 1.0), text.to_upper(), size, ink, UNDER)
	return x + w


static func _wide(text: String, size: int) -> float:
	return Tempest.crisp().get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## The pixel face at twice its size from x on, its middle on y; returns where it ends.
func _pixels(x: float, y: float, text: String, ink: Color) -> float:
	Tempest.pixels(_canvas, Vector2(x + _width(text) / 2.0, y), text.to_upper(), ink, UNDER, 2)
	return x + _width(text)


static func _width(text: String) -> float:
	return text.length() * 12.0 - 2.0
