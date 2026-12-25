class_name MapScreen
extends CanvasLayer
## What the plain screens share (the owner, 2026-12-25: "everything kinda looks cohesive like one game", as a mix of the main menu and the
## new fighter select): the storm over the Causeway with a fire bowl (view/menu_storm.gd), a fighter on its wet stones; a title;
## lines of a label and a value in the main menu's cut letters, the chosen one bright metal over its thin blade; the crimson ribbon that
## starts; the hints at the foot's right. A screen extends this, names the fighter, and draws itself in _draw_screen() with the draw_ helpers.
## Each helper notes in _spots what a click there does; hand every event to seen(), and the mouse's to clicked().

const LINE_W := 640.0  # a line and its blade, in from the screen's left edge
const LABEL_X := 56.0
const VALUE_END := 616.0  # where a value ends at the latest: the fighter stands beyond it
const CLOTH := Rect2(42, 446, 444, 42)  # its solid part begins at LABEL_X
const FOOT := Rect2(0, 512, 960, 28)
const QUIET := Color("bcaa9c")  # what is not chosen
const CALM := Color("a08e86")  # its small letters, a step darker
const UNDER := Color("140c0c")
const SLIDER_W := 240.0
const SLIDE := 4  # frames the band takes to its full width and the blade to glide to its line; the line itself is chosen from the press on
const COME := 6.0  # frames a line takes to come in as the screen opens, the last one begins as long after the first

## CloseView.LETTERS for many words at once: a word's colour is [100 + its ramp, its foot's row, its height]; any other colour stays.
const CARVED := """
shader_type canvas_item;
uniform vec3 stone[4];
uniform vec3 metal[4];
uniform vec3 cream[4];
uniform vec3 fire;  // a bowl's place and how strongly it burns: its light on the letters near it
varying vec2 at;
varying vec4 ink;
void vertex() { at = VERTEX; ink = COLOR; }
void fragment() {
	vec2 size = vec2(textureSize(TEXTURE, 0));
	vec2 uv = UV * size;
	vec2 seam = floor(uv + 0.5);
	vec2 even = seam + clamp((uv - seam) / max(fwidth(uv), vec2(1e-5)), -0.5, 0.5);
	vec4 c = texture(TEXTURE, even / size);
	if (ink.r > 50.0) {
		int row = clamp(int((floor(at.y) - ink.g + ink.b) / ink.b * 4.0), 0, 3);
		vec3 tone = ink.r < 100.5 ? stone[row] : (ink.r < 101.5 ? metal[row] : cream[row]);
		vec2 here = (floor(uv) + 0.5) / size;
		if (texture(TEXTURE, here - 1.0 / size).a < 0.5) {
			tone = min(tone * 1.12 + 0.03, vec3(1.0));
		} else if (texture(TEXTURE, here + 1.0 / size).a < 0.5) {
			tone *= 0.74;
		}
		float near = max(0.0, 1.0 - distance(at, fire.xy) / 430.0);
		c.rgb = tone * (1.0 + vec3(0.3, 0.08, -0.12) * near * fire.z) + vec3(0.42, 0.17, 0.04) * near * near * fire.z;
		c.a *= ink.a;
	} else {
		c *= ink;
	}
	COLOR = c;
}
"""

var _canvas := Control.new()
var _words := Control.new()  # the cut letters, over everything drawn on _canvas
var _cut: Array = []  # what stands there: [text, size, from, ink]
var _ribbon := MenuFx.Ribbon.new(CLOTH, "")
var _storm: MenuStorm = null  # null: what is under the screen shows through
var _man: FramePlayer = null  # null: nobody stands there
var _feet: Vector2
var _t := 0.0  # ticks since the screen opened
var _drawn := -1  # the held frame shown now
var _band := Rect2()  # the band as drawn; it grows to _to
var _to := Rect2()
var _blade_low := 21.0  # how far under a line's middle its blade lies at most
var _slid := SLIDE
var _drop := 0.0  # how far off the blade still hangs on its way to the line
var _from := 0.0  # the tick the page came
var _warm := Control.new()  # the soft light behind what is chosen
var _halos: Array[Rect2] = []
var _turned := -99.0  # the tick of the last change
var _values := {}  # a line's row -> [its value, the tick it changed]: it turns over
var _spots: Array = []  # what a click does, as last drawn: [Rect2, Callable], the topmost last
var _leaning := {}  # pad -> the side its stick is pushed to (side())
var _pad_words := []  # [Menu.on_pad, Menu.last_pad] of the foot's words


## `storm` false: no place of its own, what is under the screen shows through (the pause). `fighter` "": nobody. `x`: where he
## stands, right of the lines. `bowls`: the x of the fires, else one beside him; with x 0 none.
func _init(storm: bool, fighter: String, x: float, bowls: Array = []) -> void:
	layer = 10
	_feet = Vector2(x, MenuStorm.STAND)
	if storm:
		_storm = MenuStorm.new(bowls if x == 0.0 or not bowls.is_empty() else [minf(x + 120.0, 880.0)])
		add_child(_storm)
	_canvas.draw.connect(func() -> void:
		_spots.clear()
		_cut.clear()
		_halos.clear()
		_ribbon.hide()
		_draw_screen()
		_words.queue_redraw()
		_warm.queue_redraw())
	_words.draw.connect(_draw_words)
	var m := ShaderMaterial.new()
	m.shader = Transition.shader(CARVED)
	for ramp: String in CloseView.RAMPS:
		m.set_shader_parameter({"calm": "stone", "stone": "unused"}.get(ramp, ramp), PackedVector3Array(CloseView.RAMPS[ramp].map(func(c: Color) -> Vector3: return Vector3(c.r, c.g, c.b))))
	_words.material = m
	_words.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_warm.material = MenuFx.additive()
	_warm.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_warm.draw.connect(_draw_warm)
	for c: Control in [_canvas, _warm, _words]:
		c.size = StageView.SCREEN
		c.mouse_filter = Control.MOUSE_FILTER_STOP if c == _canvas else Control.MOUSE_FILTER_IGNORE
		add_child(c)
	_ribbon.hide()
	add_child(_ribbon)
	if storm:
		add_child(_storm.front)
		move_child(_storm.front, _canvas.get_index())
	stand(fighter)


## `fighter` on the stones in the place of who stood there; "" nobody.
func stand(fighter: String) -> void:
	if _man != null:
		if _man.warrior == fighter:
			return
		_man.free()
		_man = null
	if _storm != null and _feet.x > 0.0:
		_storm.burn(fighter != "")  # nobody there: the page is all words
	if fighter == "":
		return
	_man = _place(fighter, _feet.x, true)


## Under the words and the fire's near light.
func _place(fighter: String, x: float, left: bool) -> FramePlayer:
	var f := MenuStorm.man(self, fighter, x, left)
	f.play("idle", 0)
	move_child(f, (_canvas if _storm == null else _storm.front).get_index())
	return f


## The screen's own drawing.
func _draw_screen() -> void:
	pass


func _process(delta: float) -> void:
	_t += delta * 60.0
	if _t - _turned < SLIDE + 2.0:
		_canvas.queue_redraw()
	if _coming():
		_canvas.queue_redraw()
		if _storm != null:
			for c in get_children():
				if c is FramePlayer:
					c.position.x = MenuStorm.EYE.x + (c.get_meta("x") - MenuStorm.EYE.x) * _storm.near
	if _slid < SLIDE:
		_slid += 1
		_band.size.x = roundf(_to.size.x * (1.0 - 0.15 * pow(1.0 - float(_slid) / SLIDE, 2.0)))
		_canvas.queue_redraw()
	var held: int = int(_t) / Tempest.Motion.TICKS
	if held == _drawn:
		return
	_drawn = held
	if _storm != null and _feet.x > 0.0:
		(_words.material as ShaderMaterial).set_shader_parameter("fire", Vector3(_storm.bowl(0).x, _storm.bowl(0).y - 20.0, _storm.fire(0) if _man != null else 0.0))
	if _man != null:
		_pose(int(_t))
		_man.get_meta("wet").queue_redraw()


## His drawing at tick t.
func _pose(t: int) -> void:
	_man.play("idle", t)


## The band to line r, at once; its end shoots out over SLIDE frames, or with `at_once` not even that.
func band_to(r: Rect2, at_once := false) -> void:
	_drop = 0.0 if at_once or Transition.reduced or not _band.has_area() or _band.position.x != r.position.x else _blade_y(_band) + _hang() - _blade_y(r)
	_to = r
	_band = r
	_slid = SLIDE if at_once else 0
	_canvas.queue_redraw()


## How far the blade still is from its line.
func _hang() -> float:
	return roundf(_drop * pow(1.0 - float(_slid) / SLIDE, 2.0))


func _blade_y(r: Rect2) -> float:
	return roundf(r.get_center().y + minf(_blade_low, r.size.y / 2.0))


## The lines come in anew: the screen opened, or another page.
func come() -> void:
	_from = _t
	_values.clear()
	_canvas.queue_redraw()


func _coming() -> bool:
	return _t - _from <= COME * 2.0 + 2.0


## How far in what stands on row y is, 0 to 1: one line after the other, all of them in a fifth of a second.
func _in(y: float) -> float:
	return 1.0 if Transition.reduced else 1.0 - pow(1.0 - clampf((_t - _from - COME * clampf((y - 60.0) / 440.0, 0.0, 1.0)) / COME, 0.0, 1.0), 2.0)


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


## The title with a note beside it, and the chosen line's blade.
func draw_scene(title: String, note := "") -> void:
	var end: float = _carve(LABEL_X, 48, title, 36, Tempest.PLAQUE_INK)
	if note != "":
		_pixels(end + 24.0, 51, note, Tempest.CREAM)
	if _band.has_area():  # else a screen without lines
		var y: float = _blade_y(_band) + _hang()
		if _band.position.x > 0.0:  # a line beside the others
			CloseView.edge(_canvas, _band.position.x, _band.end.x, y)
		else:
			CloseView.blade(_canvas, _band.end.x, y)
		_halos.append(Rect2(_band.position.x, y - _band.size.y - 16.0, _band.size.x * 1.25, _band.size.y + 32.0))


## A line's label; a click anywhere on the line calls `pick`.
func draw_label(r: Rect2, text: String, on: bool, pick: Callable) -> void:
	_spots.append([r, pick])
	_pixels(maxf(LABEL_X, r.position.x) + (_lean() if on else 0.0), r.get_center().y, text, Tempest.PLAQUE_INK if on else CALM)


## A line's value from x on, between two small chevrons when the line is chosen; `step` takes the -1 or 1 clicked. Returns its end.
func draw_value(r: Rect2, x: float, text: String, size: int, on: bool, step: Callable) -> float:
	var y: float = r.get_center().y
	while size > 12 and _wide(text, size) > VALUE_END - x - 24.0:
		size -= 1
	var end: float = _carve(x, y, text, size, Tempest.CREAM)
	var was: Array = _values.get(r.position, [text, -99.0])
	if was[0] != text:
		was = [text, _t]
	_values[r.position] = was
	_turned = maxf(_turned, was[1])
	if _t - was[1] < SLIDE and not Transition.reduced:  # it turns over
		_cut[-1].append(maxf(0.15, (_t - was[1]) / SLIDE))
	_spots.append([Rect2(x - 4.0, r.position.y, end - x + 36.0, r.size.y), step.bind(1)])
	if on:
		_chevron(Vector2(x - 18.0, y), -1)
		_chevron(Vector2(end + 18.0, y), 1)
		_spots.append([Rect2(x - 36.0, r.position.y, 32, r.size.y), step.bind(-1)])
	return end


## A line's few choices side by side, the one that holds bright over a thin line, and between chevrons when the line is chosen; `step` takes how far the clicked one is from it.
func draw_choices(r: Rect2, x: float, all: PackedStringArray, now: int, on: bool, step: Callable, size := 28) -> void:
	var y: float = r.get_center().y
	for i in all.size():
		var end: float = _carve(x, y, all[i], size, Tempest.CREAM if i == now else QUIET)
		if i == now and on:
			_chevron(Vector2(x - 11.0, y), -1)
			_chevron(Vector2(end + 11.0, y), 1)
		if i == now:
			_canvas.draw_rect(Rect2(x, y + 16.0, end - x, 1), Color(Tempest.GOLD if on else CALM, _in(y)))
		_spots.append([Rect2(x - 8.0, r.position.y, end - x + 16.0, r.size.y), step.bind(i - now)])
		x = end + 30.0


## A line that opens a page: a quiet word on what is there, and an arrow when it is chosen.
func draw_door(r: Rect2, x: float, text: String, on: bool, open: Callable) -> void:
	var end: float = _pixels(x, r.get_center().y, text, Tempest.CREAM)
	if on:
		_chevron(Vector2(end + 18.0, r.get_center().y), 1)
	_spots.append([r, open])


## Capitals on a line from x on, smaller when they would pass `end`; returns where they end. The chosen line's are larger and settle a little to the right.
func draw_word(r: Rect2, text: String, size: int, ink: Color, x := LABEL_X, end := VALUE_END) -> float:
	if ink == Tempest.PLAQUE_INK and x == LABEL_X:
		size += 3
		x += _lean()
	while size > 12 and _wide(text, size) > end - x:
		size -= 1
	return _carve(x, r.get_center().y, text, size, ink)


## The chosen line's words settle LEAN px to the right as the blade comes.
func _lean() -> float:
	return 3.0 if Transition.reduced else roundf(3.0 * _slid / SLIDE)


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
func draw_level(r: Rect2, x: float, level: float, on := false) -> void:
	var y: float = roundf(r.get_center().y)
	var here: float = _in(y)
	var to: float = roundf(SLIDER_W * level)
	_canvas.draw_rect(Rect2(x + 1.0, y, SLIDER_W, 3), Color(UNDER, here))
	_canvas.draw_rect(Rect2(x, y - 2.0, SLIDER_W, 3), Color(QUIET, here))
	_canvas.draw_rect(Rect2(x, y - 3.0, to, 5), Color(Tempest.GOLD if on else Color("a5825a"), here))
	_canvas.draw_rect(Rect2(x + to - 4.0, y - 10.0, 8, 19), Color(Tempest.PLAQUE_INK if on else Tempest.CREAM, here))


## Running words in small cut letters, wrapped at `wide`; returns how tall they are.
func draw_text(x: float, y: float, text: String, size: int, ink: Color, wide: float) -> float:
	var at := Vector2(x, y + Tempest.crisp().get_ascent(size))
	for c: Array in [[Vector2.ONE, UNDER], [Vector2.ZERO, ink]]:
		_canvas.draw_multiline_string(Tempest.crisp(), at + c[0], text, HORIZONTAL_ALIGNMENT_LEFT, wide, size, -1, c[1])
	return Tempest.crisp().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide, size).y


## The crimson ribbon with the one word that goes on.
func draw_cloth(word: String, go: Callable) -> void:
	if word == "":
		MenuFx.Ribbon.cloth(_canvas, CLOTH, 1.0, 99)
	else:
		_ribbon._word.text = word
		_ribbon.on = true
		_ribbon.show()
	_spots.append([CLOTH, go])


## The foot's hints, each [the button, what it does] and, if a click does it too, a Callable.
func draw_foot(hints: Array) -> void:
	_pad_words = [Menu.on_pad, Menu.last_pad]
	var wide := -24.0
	for h: Array in hints:
		wide += PixelLetters.sign_wide(h[0]) + _width(h[1]) + 32.0
	draw_hints(hints, 920.0 - wide, FOOT.get_center().y - 6.0)


## Hints in a row from x on, their middle on y.
func draw_hints(hints: Array, x: float, y: float) -> void:
	for h: Array in hints:
		var from: float = x
		x = PixelLetters.sign(_canvas, x, y, h[0]) + 8.0
		x = PixelLetters.say(_canvas, x, y, h[1], QUIET)
		if h.size() > 2:
			_spots.append([Rect2(from - 5.0, y - FOOT.size.y / 2.0, x - from + 10.0, FOOT.size.y), h[2]])
		x += 24.0


## A pad's button by the name printed on it.
static func button(b: JoyButton) -> String:
	return Bindings.code_name("joy:%d" % b, Menu.last_pad)


## A small gold chevron with its tip at `tip`, to the right (1) or the left (-1).
func _chevron(tip: Vector2, way: int) -> void:
	for ink: Array in [[1.0, Color(UNDER, _in(tip.y))], [0.0, Color(Tempest.PLAQUE_INK, _in(tip.y))]]:
		for i in 5:
			for side: float in [-1.0, 1.0]:
				_canvas.draw_rect(Rect2(tip.round() + Vector2(-way * i + ink[0], side * i + ink[0]), Vector2(2, 1)), ink[1])


## Capitals cut like the main menu's that start at x, their middle on y; returns where they end.
func _carve(x: float, y: float, text: String, size: int, ink: Color) -> float:
	_cut.append([text.to_upper(), size, Vector2(roundf(x), roundf(y + size * 0.36)), ink])
	return x + _wide(text, size)


## The light behind the chosen line, from the left, and behind what else asked for it (_halos).
func _draw_warm() -> void:
	for h in _halos:
		var line: bool = h.position.x <= 0.0
		_warm.draw_texture_rect_region(MenuFx.LIGHT, h, Rect2(64 if line else 0, 0, 64 if line else 128, 128), Color(MenuFx.EMBER, (0.3 if line else 0.16) * _in(h.get_center().y)))


func _draw_words() -> void:
	for w: Array in _cut:
		var font: Font = CloseView.face() if w[1] >= 16 else Tempest.crisp()  # tiny ones need the window's own dots
		var ink: Color = w[3]
		var here: float = _in(w[2].y)
		var ramp: int = {Tempest.PLAQUE_INK: 101, Tempest.GOLD: 101, Tempest.CREAM: 102, QUIET: 100}.get(ink, 0)
		if ramp > 0 and w[1] >= 16:
			ink = Color(ramp, w[2].y, maxf(4.0, roundf(w[1] * 0.7)))
		ink.a *= here
		var turn: float = w[4] if w.size() > 4 else 1.0
		var mid: float = w[2].y - w[1] * 0.36
		_words.draw_set_transform(Vector2(roundf(-16.0 * (1.0 - here)), mid * (1.0 - turn)), 0.0, Vector2(1.0, turn))
		_words.draw_string_outline(font, w[2], w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, w[1], 2, Color(UNDER, here))
		_words.draw_string(font, w[2] + (Vector2(2, 2) if w[1] >= 22 else Vector2.ONE), w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, w[1], Color(UNDER, here))
		_words.draw_string(font, w[2], w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, w[1], ink)


static func _wide(text: String, size: int) -> float:
	return CloseView.wide(text.to_upper(), size)


## The small letters from x on, their middle on y; returns where they end.
func _pixels(x: float, y: float, text: String, ink: Color) -> float:
	var here: float = _in(y)
	PixelLetters.say(_canvas, x - 16.0 * (1.0 - here), y, text, Color(ink, ink.a * here))
	return x + _width(text)


static func _width(text: String) -> float:
	return PixelLetters.wide(text)
