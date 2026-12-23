class_name MenuScene
extends Control
## What the main menu shows (view/menu.gd has its buttons and what they do; the owner, 2026-12-23: "in the style of kind of the
## title screen ... but make it better", then "Do menu A"): the title's camera has come down onto the wet stones of the
## Causeway, in the same rain. The choices are free-standing letters on the left, the chosen one in bright metal over a
## blade; fighters on the right answer it. From the title it glides in (arrive()), and a press counts from its first frame.
## All its pictures are small ones made for it by tools/art/ui/pack_menu.py: no fighter's sheets are read. View only.

const DIR := "res://art/ui/menu/"
const PLATE: Texture2D = preload(DIR + "plate.png")
const SHINE: Texture2D = preload(DIR + "shine.png")
const SHADE: Texture2D = preload(DIR + "shade.png")
const WORDS: Texture2D = preload(DIR + "words.png")
const BLADE: Texture2D = preload(DIR + "blade.png")
const MEN: Texture2D = preload(DIR + "men.png")
const SHARP := preload("res://view/sharp_pixels.gdshader")

const OWN_LIGHT := &"own_light"  # on a button: the focus sweep (Tempest.FocusSweep) leaves it alone
const X := 56.0  # the words' left edge, view px
const EDGE := 495.0  # the front edge of the bridge's deck on the plate; its back edge lies at 430
const STAND := 464.0  # where the fighters stand, midway on the deck: wet stone before them to mirror them
const FAR := 445.0  # and the ones further back in the mist
const NOTE_Y := 470.0
const FOOT_Y := 513.0
const QUIET := Color("beaaa3")
const DIM := Color("8d7a77")
const UNDER := Color("120a0c")
const ERROR := Color("f0a070")

## The glide: the title's picture is this one from NEAR times further off, about the point EYE of the screen.
const NEAR := 1.68697
const EYE := Vector2(450.65, 415.8)
const GLIDE := 42  # frames
const NAME_AT := Vector2(-42.0, 32.5)  # where the title's name, set as there, lies on the small one in the corner
const NAME_SIZE := 0.484
const IN: Array[int] = [-24, -14, -8, -4, -2, 0]  # px a word comes in from, a held drawing each
const FADE := 4  # held drawings in which the fighters sink into the mist, and the next come out of it
const REST := 8  # frames a choice stands before its fighters come: running down the list brings only the last one's
const GLINT := 21  # frames the light takes over the chosen word
const NAME_EVERY := 480  # and the frames from one shimmer over the name to the next
const NAME_PASS := 60

const SCENES := {"Local play": "local", "Solo": "solo", "Training": "training", "How to play": "how", "Online": "online", "Host": "online", "Join": "join"}  # else "rest"
## Who stands there: [fighter, x, his acts, turned to the left, how much of the mist's dark is on him, ticks he is ahead].
## An act: [animation, times, from its tick, how many times slower]. With any dark on him he stands further back.
const CAST := {
	"local": [["chief", 566, [["idle", 1]], false, 0.0, 0], ["huscarl", 838, [["idle", 1]], true, 0.0, 90]],
	"solo": [["monk", 908, [["idle", 1]], true, 0.88, 40], ["chief", 806, [["idle", 1]], true, 0.88, 20], ["knight", 696, [["idle", 1]], true, 0.88, 0],
		["huscarl", 524, [["idle", 1]], false, 0.0, 0]],
	"training": [["monk", 600, [["taunt", 1], ["idle", 1], ["idle2", 1], ["idle", 1], ["idle2", 1], ["idle", 1]], false, 0.0, 0]],
	"how": [["knight", 630, [["idle", 1]], false, 0.0, 0]],
	"online": [["huscarl", 868, [["idle", 1]], true, 0.86, 0], ["chief", 540, [["victory", 1], ["victory", 40, 34, 3]], false, 0.0, 0]],
	"join": [["huscarl", 868, [["idle", 1]], true, 0.01, 0], ["chief", 540, [["victory", 1], ["victory", 40, 34, 3]], false, 0.0, 0]],
	"rest": [["huscarl", 620, [["lose", 40, 8]], false, 0.0, 0]]}
const MIST := Color("2c181b")

static var _cut: Dictionary = {}  # words.json and men.json, read once

var quiet: Array[Button] = []  # the row at the foot
var note := ""  # the line that explains the choice
var error := ""  # in its place: what is wrong with a code
var offline := ""  # beside ONLINE where there is none
var back_word := "Title"
var code: LineEdit = null  # its line and name are drawn while it is shown
var _rows: Array = []  # [button, Sprite2D, baseline, the frame it comes in from]
var _clock := 0.0  # the weather's seconds, the title's going on
var _t := 1000.0  # frames since the menu came up; it starts where all has come in
var _drawn := -1
var _shown := false  # a first drawing was made
var _stale := false  # another choice or list: not only at the next held drawing
var _title: TitleScreen = null
var _place := Node2D.new()
var _wet := Sprite2D.new()
var _bolt := [Sprite2D.new(), Sprite2D.new()]
var _rain := [Weather.new(), Weather.new()]
var _dark := TextureRect.new()
var _men := Node2D.new()
var _name := Sprite2D.new()
var _big: VBoxContainer = null  # the title's name on its way to the corner
var _blade := Sprite2D.new()
var _text := Control.new()
var _sharp := ShaderMaterial.new()
var _light := ShaderMaterial.new()
var _shimmer := ShaderMaterial.new()
var _on: Button = null
var _since := 0.0  # the frame it was chosen
var _blade_from := Vector2.ZERO  # its end and its row then
var _scene := ""  # who stands there now
var _want := "local"  # until the first choice
var _fade := FADE  # held drawings they are out of the mist


func _init() -> void:
	size = StageView.SCREEN
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # with SHARP: even pixels at any window size
	_sharp.shader = SHARP
	for m: ShaderMaterial in [_light, _shimmer]:
		m.shader = Transition.shader(TitleShine.LIGHT)
		m.set_shader_parameter("lean", TitleShine.LEAN)
	add_child(_place)
	_lay(_place, Sprite2D.new(), PLATE, Rect2(Vector2.ZERO, StageView.SCREEN), Vector2.ZERO)
	for k in 2:  # the title's own light within the clouds, from here
		_lay(_place, _bolt[k], TitleScreen.LIT, Rect2(480 * k, 0, 480, TitleScreen.LIT_SKY), EYE + (Vector2(480 * k, 0) - EYE) * NEAR)
		_bolt[k].scale = Vector2(NEAR, NEAR)
	_lay(_place, _wet, SHINE, Rect2(Vector2.ZERO, SHINE.get_size()), Vector2(0, EDGE - SHINE.get_height()))
	_rain[0].depth = TitleRain.Depth.FAR
	add_child(_rain[0])
	add_child(_men)
	add_child(_rain[1])
	_dark.texture = SHADE
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)
	_lay(self, _name, WORDS, Rect2(), Vector2.ZERO)
	_put(_name, "NAME", 62)
	_lay(self, _blade, BLADE, Rect2(), Vector2.ZERO)
	_blade.hide()
	_text.size = size
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_text.draw.connect(_write)
	add_child(_text)


func _lay(on: Node, s: Sprite2D, tex: Texture2D, part: Rect2, at: Vector2) -> void:
	s.texture = tex
	s.centered = false
	s.region_enabled = true
	s.region_rect = part
	s.position = at
	s.material = _sharp
	on.add_child(s)


static func cut(file: String) -> Dictionary:
	if not _cut.has(file):
		_cut[file] = JSON.parse_string(FileAccess.get_file_as_string(DIR + file + ".json"))
	return _cut[file]


## Word `key` of the sheet with its first letter at X, its foot on row `base`. Returns how far it reaches.
func _put(s: Sprite2D, key: String, base: float) -> float:
	var c: Array = cut("words")[key]
	s.region_rect = Rect2(c[0], c[1], c[2], c[3])
	s.position = Vector2(X + c[4], base + c[5])
	return c[6]


## Button `b` is one of the large words, its foot on row `base`.
func add_word(b: Button, base: float) -> void:
	var s := Sprite2D.new()
	_lay(self, s, WORDS, Rect2(), Vector2.ZERO)
	_rows.append([b, s, base, 0.0])
	b.visibility_changed.connect(func() -> void:
		for i in _rows.size():
			if _rows[i][0] == b and _shown and b.is_visible_in_tree():
				_rows[i][3] = _t + 2.0 * (i % 5)
		_stale = true)


## The choice moved to `b`. What it says and who stands there follow; before the first frame at once.
func choose(b: Button, of: String) -> void:
	_blade_from = _blade_to(_on) * Vector2(0.45, 1.0) if _on != null else Vector2.ZERO
	_on = b
	_since = _t
	_want = SCENES.get(of, "rest")
	if not _shown:
		_since = -1000.0
		_enter()
	_stale = true


## The title gives way: its picture comes nearer until it is this one, its fighters go into the mist, its name shrinks into
## the corner, and the words come in. The title is ours from here on. With reduced motion it is only gone.
func arrive(title: TitleScreen) -> void:
	_clock = title._t
	set_process(true)
	title.set_process_input(false)  # the next press is the menu's
	if Transition.reduced:
		title.queue_free()
		return
	_title = title
	_t = 0.0
	_since = 0.0
	_drawn = 0
	_enter()
	_fade = 0
	title.set_process(false)
	title.remove_from_group(&"cover")
	title.layer = get_canvas_layer_node().layer - 1
	for c in title.get_children():
		if c is TitleRain or c is Control and not c is TextureRect:
			c.hide()  # the rain goes on here, the name too
	for i in _rows.size():
		_rows[i][3] = 14.0 + 2.4 * i  # the name is out of their way by then
	_big = VBoxContainer.new()
	_big.position = Vector2(0, 62)
	_big.size = Vector2(960, 0)
	add_child(_big)
	Tempest.logo(_big, 62)
	_process(0.0)


func _exit_tree() -> void:
	if is_instance_valid(_title):
		_title.queue_free()


func _process(delta: float) -> void:
	_clock += delta
	_t += delta * 60.0
	if _title != null:
		_glide()
	var held := int(_t) / Tempest.Motion.TICKS
	if is_visible_in_tree():
		var now := int(_clock * 60.0)
		for r: TitleRain in _rain:
			r.at(now)
		_sky(now)
	if held != _drawn:
		_drawn = held
		_mist()
		_step()
	elif _stale:
		_step()


## 0 to 1 over `long` frames from frame `from` of the arrival, in held steps.
func _come(from: float, long: float) -> float:
	return clampf((floorf(_t / 2.0) * 2.0 - from) / long, 0.0, 1.0)


func _glide() -> void:
	var u: float = 1.0 - pow(1.0 - clampf(_t / GLIDE, 0.0, 1.0), 3.0)
	var near: float = pow(NEAR, u)
	_title.transform = Transform2D(0.0, Vector2(near, near), 0.0, EYE * (1.0 - near))
	var there: float = near / NEAR
	_place.transform = Transform2D(0.0, Vector2(there, there), 0.0, EYE * (1.0 - there))
	_place.modulate.a = _come(20, 16)
	for c in _title.get_children():
		if c is TitleScreen.Duel:
			c._world.hide()  # its shield knows no fading
			c.modulate.a = 1.0 - _come(0, 16)
	_rain[1].lands = u > 0.99
	_big.scale = Vector2.ONE * lerpf(1.0, NAME_SIZE, u)
	_big.position = Vector2(0, 62).lerp(NAME_AT, u)
	_name.modulate.a = _come(34, 6)
	_big.modulate.a = 1.0 - _come(38, 6)
	_dark.modulate.a = _come(6, 24)
	_text.modulate.a = _come(24, 12)
	if _t >= GLIDE + 4:
		_title.queue_free()
		_title = null
		_big.queue_free()


## The light in the clouds and the wet stones, as on the title.
func _sky(now: int) -> void:
	var w := fposmod(_clock, 9.0) - 5.0
	var flash: float = (0.5 * exp(-pow((w - 0.25) / 0.12, 2.0)) + exp(-pow((w - 0.75) / 0.22, 2.0))) * 0.5
	var side: int = int(_clock / 9.0) % 2
	_bolt[side].modulate.a = flash
	_bolt[1 - side].modulate.a = 0.0
	_wet.modulate.a = 0.6 + 0.12 * sin(_clock * 1.7) + 0.2 * StageView.gust(now).x + 0.3 * flash


## The words, the blade, the lights on them, the fighters, as they are now.
func _step() -> void:
	_shown = true
	_stale = false
	for r: Array in _rows:
		var b: Button = r[0]
		var s: Sprite2D = r[1]
		s.visible = b.is_visible_in_tree()
		if not s.visible:
			continue
		var n: int = clampi(int((_t - r[3]) / 2.0), -1, IN.size() - 1)
		_put(s, b.text.to_upper() + ("-" if b.disabled else "+" if b == _on else ""), r[2])
		s.position.x += IN[maxi(n, 0)]
		s.modulate.a = (n + 1.0) / IN.size()
		s.material = _sharp
	_name.material = _sharp
	var pass_at: float = fmod(_clock * 60.0, NAME_EVERY)
	if pass_at < NAME_PASS and _title == null and not Transition.reduced:
		_name.material = _shimmer
		_shimmer.set_shader_parameter("band", floorf(lerpf(60.0, 380.0, pass_at / NAME_PASS)))
		_shimmer.set_shader_parameter("wide", 0.6)
	_strike()
	for m: Man in _men.get_children():
		m.show_tick(int(_t - m.born), float(_fade) / FADE)
	_text.queue_redraw()


## One held drawing on for who stands there: they sink into the mist, and the next come out of it once the choice rests.
func _mist() -> void:
	if _scene in ["online", "join"] and _want in ["online", "join"]:  # the same two: the friend steps out of the dark, or back
		_scene = _want
		(_men.get_child(0) as Man).dark = CAST[_want][0][4]
	if _scene != _want:
		_fade = maxi(_fade - 2, 0)
		if _fade == 0 and _t - _since >= REST:
			_enter()
	elif _fade < FADE and _come(16, 1) == 1.0:
		_fade += 1


## The blade under the chosen word: it slides to its row and shoots out to its point, and one light runs over the letters.
func _strike() -> void:
	var to := _blade_to(_on) if _on != null else Vector2.ZERO
	_blade.visible = to.x > 0.0
	if not _blade.visible:
		return
	var row: Array = _rows.filter(func(r: Array) -> bool: return r[0] == _on)[0]
	var n: float = 1.0 if Transition.reduced else clampf((_t - maxf(_since, row[3]) + 2.0) / 8.0, 0.0, 1.0)
	n = 1.0 - pow(1.0 - n, 2.0)
	var from: Vector2 = _blade_from if _blade_from.x > 0.0 else Vector2(0.0, to.y)
	var at := from.lerp(to, n).round()
	_blade.region_rect = Rect2(BLADE.get_width() - at.x, 0, at.x, BLADE.get_height())
	_blade.position = Vector2(0, at.y - 4.0)
	var g: float = (_t - maxf(_since, row[3]) - 4.0) / GLINT
	if g >= 0.0 and g <= 1.0 and not Transition.reduced:
		row[1].material = _light
		_light.set_shader_parameter("band", floorf(lerpf(X, to.x + 160.0, g)))


## [how far the blade under `b` reaches, its row]; nothing under a small word.
func _blade_to(b: Button) -> Vector2:
	for r: Array in _rows:
		if r[0] == b and is_instance_valid(b) and b.is_visible_in_tree():
			return Vector2(X + cut("words")[b.text.to_upper() + "+"][6] + 74.0, r[2] + 12.0)
	return Vector2.ZERO


## The wanted fighters take the place of the ones who left.
func _enter() -> void:
	for m in _men.get_children():
		_men.remove_child(m)
		m.queue_free()
	_scene = _want
	for who: Array in CAST[_scene]:
		var m := Man.new(who)
		m.born = _t - who[5]
		_men.add_child(m)


## The small words, in the pixel letters.
func _write() -> void:
	if error != "":
		_say(X, NOTE_Y, error, ERROR)
	else:
		_say(X, NOTE_Y, note, Tempest.CREAM)
	if offline != "":
		_say(X + 141.0, 376.0, offline, DIM)
	for b in quiet:
		if not b.is_visible_in_tree():
			continue
		var from: float = b.position.x + 13.0
		_say(from, FOOT_Y, b.text, Tempest.PLAQUE_INK if b == _on else QUIET)
		if b == _on:
			_edge(from - 14.0, from + MapScreen._width(b.text) + 14.0, 533.0)
	if code != null and code.is_visible_in_tree():
		_say(X, 317.0, "Friend's code", Tempest.PLAQUE_INK if code.has_focus() else QUIET)
		_edge(X, X + 230.0, 374.0)
	var x := 920.0
	for h: Array in [["Esc", JOY_BUTTON_A, back_word], ["Enter", JOY_BUTTON_B, "Confirm"]]:
		x -= MapScreen._width(h[2])
		_say(x, FOOT_Y, h[2], QUIET)
		if Menu.on_pad:
			x -= 24.0
			_dots(Vector2(x, FOOT_Y - 1.0), h[1])
		else:
			x -= MapScreen._width(h[0]) + 10.0
			_say(x, FOOT_Y, h[0], Tempest.PLAQUE_INK)
		x -= 22.0


func _say(x: float, y: float, text: String, ink: Color) -> void:
	Tempest.pixels(_text, Vector2(x + MapScreen._width(text) / 2.0, y + 7.0), text.to_upper(), ink, UNDER, 2)


## A thin blade from x to `to`, pointed at both ends, a glint in its middle.
func _edge(x: float, to: float, y: float) -> void:
	var third: float = roundf((to - x) / 3.0)
	_text.draw_rect(Rect2(x + 1.0, y + 2.0, to - x, 1), Color(UNDER, 0.75))
	_text.draw_rect(Rect2(x, y, to - x, 1), Color("e2b26e"))
	_text.draw_rect(Rect2(x + third / 2.0, y, to - x - third, 1), Color("fff6dc"))
	_text.draw_rect(Rect2(x + third / 2.0, y + 1.0, to - x - third, 1), Color("d69e54"))
	_text.draw_rect(Rect2(roundf((x + to) / 2.0) - 3.0, y - 1.0, 6, 1), Color("fff6dc"))


## The four buttons on a pad's right, the one meant alight.
func _dots(at: Vector2, meant: JoyButton) -> void:
	for d: Array in [[JOY_BUTTON_Y, Vector2(6, 0)], [JOY_BUTTON_X, Vector2(0, 6)], [JOY_BUTTON_B, Vector2(12, 6)], [JOY_BUTTON_A, Vector2(6, 12)]]:
		for ink: Array in [[Vector2.ONE, UNDER], [Vector2.ZERO, Tempest.PLAQUE_INK if d[0] == meant else Color("7a625e")]]:
			_text.draw_rect(Rect2(at + d[1] + ink[0] + Vector2(1, 0), Vector2(3, 5)), ink[1])
			_text.draw_rect(Rect2(at + d[1] + ink[0] + Vector2(0, 1), Vector2(5, 3)), ink[1])


## The title's rain, landing on this picture's stones.
class Weather:
	extends TitleRain

	var lands := true  # no drops on the stones while the picture still comes nearer
	const STONES := Rect2(0, 434, 960, 58)

	func _draw() -> void:
		if depth == Depth.FRONT and lands:
			for k in 34:
				_drop(k, 0, 2, STONES, 0.75)
		for l: Array in LAYERS.get(depth, []):
			_layer(l[0], l[1], l[2], l[3] + l[4] * _wind.x)


## One fighter on the stones, in his own drawings and the Causeway's light, with his mirror image before him.
class Man:
	extends Node2D

	var born := 0.0  # the frame his acts began
	var dark := 0.0  # how much of the mist's dark is to be on him; it comes and goes in steps
	var _is := 0.0
	var _who: Array
	var _body := Sprite2D.new()
	var _cell := -1
	var _k := -1.0

	func _init(who: Array) -> void:
		_who = who
		dark = who[4]
		_is = dark
		texture_filter = TEXTURE_FILTER_NEAREST  # his mirror image
		position = Vector2(who[1], FAR if who[4] > 0.0 else STAND)
		scale.x = -1.0 if who[3] else 1.0
		_body.texture = MEN
		_body.texture_filter = TEXTURE_FILTER_LINEAR
		_body.centered = false
		_body.region_enabled = true
		var light: Dictionary = StageView.info("causeway").get("light", {}).duplicate()
		if who[4] > 0.0:
			light.rim_strength = 0.5
		_body.material = FramePlayer.light_material(light)
		_mat("zoom", MenuScene.cut("men").zoom[who[0]])
		_mat("grounded", 1.0)
		add_child(_body)

	func _mat(key: String, v: Variant) -> void:
		(_body.material as ShaderMaterial).set_shader_parameter(key, v)

	## `k`: how far he is out of the mist, 0 to 1.
	func show_tick(t: int, k: float) -> void:
		if k != _k or _is != dark:
			_k = k
			_is = move_toward(_is, dark, 0.15)
			_body.modulate.a = k
			var air: Color = Color("6e4844").lerp(MIST, k)
			_mat("haze", Color(air, maxf(_is, 0.8 * (1.0 - k))))
			queue_redraw()
		var now: int = cell_at(_who[0], _who[2], t)
		if now == _cell:
			return
		_cell = now
		var c: Array = MenuScene.cut("men").cells[now]
		_body.region_rect = Rect2(c[0], c[1], c[2], c[3])
		_body.offset = -Vector2(c[4], c[5])
		_mat("ground", Vector2(c[0] + c[4], c[1] + c[5]))
		queue_redraw()

	## His drawing at tick t of his acts, which go round.
	static func cell_at(who: String, acts: Array, t: int) -> int:
		var anims: Dictionary = MenuScene.cut("men").anims
		var long := 0
		for turn in 2:
			var at: int = posmod(t, maxi(long, 1))
			long = 0
			for act: Array in acts:
				var e: Dictionary = anims[who + "/" + act[0]]
				var from: int = act[2] if act.size() > 2 else 0
				var slow: int = act[3] if act.size() > 3 else 1
				var one: int = (int(e.len) - from) * slow
				if turn == 1 and at < long + one * act[1]:
					var tick: int = from + (at - long) % one / slow
					var n := 0
					while n + 1 < e.at.size() and tick >= e.at[n + 1]:
						n += 1
					return e.cells[n]
				long += one * act[1]
		return 0

	## His mirror image on the wet stones, fainter to their edge, broken in streaks.
	func _draw() -> void:
		if _cell < 0 or _who[4] > 0.0:
			return
		var c: Array = MenuScene.cut("men").cells[_cell]
		var low: float = c[6]
		var deep: float = EDGE - position.y - low
		for r in range(0, int(deep), 2):
			var row: float = c[1] + c[5] + low - r - 2.0
			var a: float = _k * (1.0 - r / deep) * (0.34 if hash(r / 2) % 3 == 0 else 0.5)
			draw_texture_rect_region(MEN, Rect2(-c[4], low + r, c[2], 2), Rect2(c[0], row, c[2], 2), Color(0.8, 0.62, 0.6, a))
