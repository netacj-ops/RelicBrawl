class_name CloseView
## What the win screen (view/results_screen.gd) and the main menu share: the maps from close by (tools/art/ui/pack_close.py),
## free-standing letters cut in stone or bright like metal, thin blades, the small pixel words, the hints and the rain on the stones.

const DIR := "res://art/ui/close/"
const BLADE: Texture2D = preload(DIR + "blade.png")
const SHARP := preload("res://view/sharp_pixels.gdshader")
const OWN_LIGHT := &"own_light"  # on a button: the focus sweep (Tempest.FocusSweep) leaves it alone
const X := 56.0  # the words' left edge, view px
const EDGE := 495.0  # the front edge of the Causeway's deck; its back edge lies at 430
const QUIET := Color("beaaa3")
const UNDER := Color("120a0c")
const RAMPS := {  # from the capitals' head to their foot
	"stone": [Color("c4b2aa"), Color("beaba3"), Color("b29e97"), Color("a08b85")],
	"metal": [Color("fff0c8"), Color("fce5ac"), Color("f6d792"), Color("e4bc70")],
	"cream": [Color("efe6d6"), Color("efe6d6"), Color("efe6d6"), Color("d6c8b8")]}
const LETTERS := """
shader_type canvas_item;
// White letters take the ramp, their edges toward the light brighter and the others darker, a texel wide; what is drawn in
// any other colour (their shadow, a blade) stays as it is. `band`: a light that runs over them.
uniform vec3 ramp[4];
uniform float foot = 40.0;  // their foot's row, px of the node
uniform float high = 28.0;
uniform float lit = 1.22;
uniform float dark = 0.74;
uniform float band = -999.0;
varying vec2 at;
varying vec4 ink;
void vertex() { at = VERTEX; ink = COLOR; }
void fragment() {
	vec2 size = vec2(textureSize(TEXTURE, 0));
	vec2 uv = UV * size;
	vec2 seam = floor(uv + 0.5);
	vec2 even = seam + clamp((uv - seam) / max(fwidth(uv), vec2(1e-5)), -0.5, 0.5);
	vec4 c = texture(TEXTURE, even / size) * ink;
	if (min(ink.r, min(ink.g, ink.b)) > 0.99) {
		vec2 here = (floor(uv) + 0.5) / size;
		vec3 tone = ramp[clamp(int((floor(at.y) - foot + high) / high * 4.0), 0, 3)];
		if (texture(TEXTURE, here - 1.0 / size).a < 0.5) {
			tone = min(tone * lit + 0.03, vec3(1.0));
		} else if (texture(TEXTURE, here + 1.0 / size).a < 0.5) {
			tone *= dark;
		}
		float off = abs(floor(at.x) + floor(at.y) * 0.4 - band);
		c.rgb = off < 6.0 ? vec3(1.0) : (off < 10.0 ? mix(tone, vec3(1.0, 0.94, 0.78), 0.7) : tone);
	}
	COLOR = c;
}
"""

static var _face: FontVariation = null
static var _shader: Shader = null


## Cinzel bold with hard edges, a dot of it a view px at any window size, as the drawings.
static func face() -> Font:
	if _face == null:
		_face = Tempest.crisp().duplicate()
		_face.base_font = (Tempest.crisp() as FontVariation).base_font.duplicate()
		_face.base_font.set("oversampling", 1.0)
	return _face


static func wide(text: String, z: int) -> float:
	return face().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x


## The letters' material: `state` a ramp's name, `foot` the row they stand on.
static func letters(state: String, z: int, foot: float) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = LETTERS
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("ramp", PackedVector3Array(RAMPS[state].map(func(c: Color) -> Vector3: return Vector3(c.r, c.g, c.b))))
	m.set_shader_parameter("foot", foot)
	m.set_shader_parameter("high", maxf(4.0, roundf(z * 0.7)))
	if state == "metal":
		m.set_shader_parameter("lit", 1.1)
		m.set_shader_parameter("dark", 0.7)
	return m


## A word on row `base`, from `x` on, or with its middle there.
static func word(text: String, z: int, state: String, x: float, base: float, centred := false) -> Label:
	var l := Label.new()
	var up: float = roundf(face().get_ascent(z))
	l.text = text
	l.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	l.add_theme_font_override("font", face())
	l.add_theme_font_size_override("font_size", z)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", UNDER)
	l.add_theme_color_override("font_shadow_color", UNDER)
	l.add_theme_constant_override("outline_size", 2)
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 3 if z >= 40 else 2)
	l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	l.material = letters(state, z, up)
	l.position = Vector2(roundf(x - wide(text, z) / 2.0) if centred else x, base - up)
	return l


## Small words in the pixel letters, `y` their head.
static func say(on: CanvasItem, x: float, y: float, text: String, ink: Color) -> void:
	Tempest.pixels(on, Vector2(x + MapScreen._width(text) / 2.0, y + 7.0), text.to_upper(), ink, UNDER, 2)


## The blade from the screen's left side to its point at `to`, on row `y`.
static func blade(on: CanvasItem, to: float, y: float) -> void:
	on.draw_texture_rect_region(BLADE, Rect2(0, y - 4.0, to, BLADE.get_height()), Rect2(BLADE.get_width() - to, 0, to, BLADE.get_height()))


## A thin blade from x to `to`, pointed at both ends, a glint in its middle.
static func edge(on: CanvasItem, x: float, to: float, y: float) -> void:
	var third: float = roundf((to - x) / 3.0)
	on.draw_rect(Rect2(x + 1.0, y + 2.0, to - x, 1), Color(UNDER, 0.75))
	on.draw_rect(Rect2(x, y, to - x, 1), Color("e2b26e"))
	on.draw_rect(Rect2(x + third / 2.0, y, to - x - third, 1), Color("fff6dc"))
	on.draw_rect(Rect2(x + third / 2.0, y + 1.0, to - x - third, 1), Color("d69e54"))
	on.draw_rect(Rect2(roundf((x + to) / 2.0) - 3.0, y - 1.0, 6, 1), Color("fff6dc"))


## The four buttons on a pad's right, the one meant alight.
static func dots(on: CanvasItem, at: Vector2, meant: JoyButton) -> void:
	for d: Array in [[JOY_BUTTON_Y, Vector2(6, 0)], [JOY_BUTTON_X, Vector2(0, 6)], [JOY_BUTTON_B, Vector2(12, 6)], [JOY_BUTTON_A, Vector2(6, 12)]]:
		for ink: Array in [[Vector2.ONE, UNDER], [Vector2.ZERO, Tempest.PLAQUE_INK if d[0] == meant else Color("7a625e")]]:
			on.draw_rect(Rect2(at + d[1] + ink[0] + Vector2(1, 0), Vector2(3, 5)), ink[1])
			on.draw_rect(Rect2(at + d[1] + ink[0] + Vector2(0, 1), Vector2(5, 3)), ink[1])


## The two hints, back's word first, right-aligned at `right`; the second (`go`; empty: none) only where it stays clear of `clear`.
static func hints(on: CanvasItem, right: float, y: float, back: String, clear := 0.0, go := "Confirm") -> void:
	var x := right
	for h: Array in [["Esc", JOY_BUTTON_A, back], ["Enter", JOY_BUTTON_B, go]]:
		if h[2] == "":
			continue
		var key: float = 24.0 if Menu.on_pad else MapScreen._width(h[0]) + 10.0
		x -= MapScreen._width(h[2]) + key
		if x < clear:
			return
		say(on, x + key, y, h[2], QUIET)
		if Menu.on_pad:
			dots(on, Vector2(x, y - 1.0), h[1])
		else:
			say(on, x, y, h[0], Tempest.PLAQUE_INK)
		x -= 22.0


## A drawing's mirror image on wet stones, down to `deep` px under its ground point's row, fainter to there, broken in streaks. `at`: its top left
## from the ground point, `low` where it is mirrored, both in texels of `k` px. On a node that stands at the ground point.
static func mirror(on: CanvasItem, tex: Texture2D, part: Rect2, at: Vector2, low: float, deep: float, k: float, much: float) -> void:
	deep -= low * k
	for r in range(0, int(deep), 2):
		var row: float = part.position.y - at.y + low - (r + 2.0) / k
		var a: float = much * (1.0 - r / deep) * (0.34 if hash(r / 2) % 3 == 0 else 0.5)
		on.draw_texture_rect_region(tex, Rect2(at.x * k, low * k + r, part.size.x * k, 2), Rect2(part.position.x, row, part.size.x, 2.0 / k), Color(0.8, 0.62, 0.6, a))


## The title's rain, landing on the Causeway's stones.
class Rain:
	extends TitleRain

	const STONES := Rect2(0, 434, 960, 58)
	var lands := true

	func _draw() -> void:
		if depth == Depth.FRONT and lands:
			for k in 34:
				_drop(k, 0, 2, STONES, 0.75)
		for l: Array in LAYERS.get(depth, []):
			_layer(l[0], l[1], l[2], l[3] + l[4] * _wind.x)


## A Label in the small pixel letters, each of its lines 18 px under the last.
class Small:
	extends Label

	var ink := QUIET

	func _init(words: String, colour: Color, at: Vector2, reach := 0.0, side := HORIZONTAL_ALIGNMENT_LEFT) -> void:
		text = words
		ink = colour
		position = at
		size.x = reach
		horizontal_alignment = side
		add_theme_color_override("font_color", Color.TRANSPARENT)
		add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
		add_theme_color_override("font_outline_color", Color.TRANSPARENT)

	func _draw() -> void:
		var y := 0.0
		for row in text.split("\n"):
			var over: float = size.x - MapScreen._width(row)
			CloseView.say(self, 0.0 if horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT else (over if horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT else roundf(over / 2.0)), y, row, ink)
			y += 18.0


## A free-standing word to choose: stone, and metal over a thin blade while it has the focus; `small`: in the pixel letters.
class Choice:
	extends Button

	const Z := 23
	const FOOT := 28.0
	var _small := false
	var _looks: Array[ShaderMaterial] = []

	func _init(words: String, act: Callable, small := false) -> void:
		text = words
		_small = small
		pressed.connect(act)
		set_meta(OWN_LIGHT, true)
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if not small else CanvasItem.TEXTURE_FILTER_NEAREST
		for box: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(box, StyleBoxEmpty.new())
		for ink: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color", "font_outline_color"]:
			add_theme_color_override(ink, Color.TRANSPARENT)
		add_theme_font_size_override("font_size", 8)  # its own hidden text never widens it
		custom_minimum_size = Vector2(_wide(), 40)
		if not small:
			_looks = [CloseView.letters("stone", Z, FOOT), CloseView.letters("metal", Z, FOOT)]
			material = _looks[0]
			focus_entered.connect(func() -> void: material = _looks[1])
			focus_exited.connect(func() -> void: material = _looks[0])
		mouse_entered.connect(func() -> void:
			if not disabled:
				grab_focus())

	func _wide() -> float:
		return MapScreen._width(text) if _small else ceilf(CloseView.wide(text.to_upper(), Z))

	func _draw() -> void:
		var w: float = _wide()
		if custom_minimum_size.x != w:
			custom_minimum_size.x = w  # another word
		if _small:
			CloseView.say(self, 0.0, 13.0, text, Tempest.PLAQUE_INK if has_focus() else QUIET)
			if has_focus():
				CloseView.edge(self, -10.0, w + 10.0, 32.0)
			return
		var t: String = text.to_upper()
		draw_string_outline(CloseView.face(), Vector2(0, FOOT), t, HORIZONTAL_ALIGNMENT_LEFT, -1, Z, 2, UNDER)
		draw_string(CloseView.face(), Vector2(2, FOOT + 2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, Z, UNDER)
		draw_string(CloseView.face(), Vector2(0, FOOT), t, HORIZONTAL_ALIGNMENT_LEFT, -1, Z, Color.WHITE)
		if has_focus():
			CloseView.edge(self, -14.0, w + 14.0, FOOT + 10.0)
