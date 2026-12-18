class_name Tempest
## Bloodlines: The Tempest's look for every screen, in one place: the fonts (Cinzel for titles, Alegreya for the
## rest; OFL, art/ui/fonts/), the dusk palette of the title card and the stages, and the backdrop and logo the menus
## share. The Controls get the rest from the project's theme, art/ui/tempest_theme.tres (buttons, focus, fields).
## The custom-drawn screens (HUD, stage and fighter selects) take Tempest.BODY and Tempest.HEAD.

const BODY: Font = preload("res://art/ui/fonts/alegreya/Alegreya.ttf")
const HEAD: Font = preload("res://art/ui/tempest_head.tres")  # Cinzel at its bold weight
const CINZEL: FontFile = preload("res://art/ui/fonts/cinzel/Cinzel.ttf")  # the variable font under HEAD
const MENU_BG: Texture2D = preload("res://art/ui/bg/menu.png")
const TITLE_BG: Texture2D = preload("res://art/ui/bg/title_plate.png")
const RAIN: Texture2D = preload("res://art/stages/causeway/rain.png")  # pixelfx weather/rain, as on the causeway
## The depth pieces (art/ui/orn/, tools/art/ui/ornament_art.py; frame, stone and divider from Higgsfield art).
const FRAME_L: Texture2D = preload("res://art/ui/orn/frame_l.png")  # bronze filigree frame, 9-slice margins 24
const FRAME_S: Texture2D = preload("res://art/ui/orn/frame_s.png")  # the same, small: margins 12
const FRAME_O: Texture2D = preload("res://art/ui/orn/frame_o.png")  # its outline alone, over a picture: margins 24
const STONE: Texture2D = preload("res://art/ui/orn/stone.png")  # dark stone, tiled faintly
const DIVIDER: Texture2D = preload("res://art/ui/orn/divider.png")  # the gilt flourish under headings
const GILT_SHADER := """
shader_type canvas_item;
// Gilt type: the light glyphs shade from pale gold at the cap line to bronze at the foot; the dark shadow and
// outline passes are left as they are, so the letters read as embossed metal.
uniform float height = 40.0;
varying float ly;
void vertex() { ly = VERTEX.y; }
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float lum = max(c.r, max(c.g, c.b));
	if (lum > 0.45) {
		float k = clamp((ly / height - 0.28) / 0.5, 0.0, 1.0);
		vec3 gold = mix(vec3(1.0, 0.94, 0.78), vec3(0.8, 0.58, 0.3), k);
		c.rgb = gold * (0.82 + 0.18 * lum);
	}
	COLOR = c;
}
"""

const INK := Color("17121b")  # the darkest plum, behind panels
const PANEL := Color(0.09, 0.07, 0.11, 0.78)
const CREAM := Color("efe6d6")  # text
const MUTED := Color("b3a8b8")  # quiet text, hints
const BRONZE := Color("b07a34")  # rules and frames
const GOLD := Color("ecc46e")  # focus and the chosen thing
const EMBER := Color("c8503c")  # the dusk band's red, sparingly


## The menu backdrop: the empty causeway at dusk, a dark band behind the column, and a light drift of rain.
static func backdrop(screen: CanvasLayer, shade := 0.0) -> void:
	var bg := TextureRect.new()
	bg.texture = MENU_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(bg)
	var rain := Rain.new()
	rain.alpha = 0.22
	screen.add_child(rain)
	if shade > 0.0:
		var dim := ColorRect.new()
		dim.color = Color(INK, shade)
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		screen.add_child(dim)
		stone(screen, shade * 0.35)
	screen.add_child(Embers.new())


## The dark stone laid faintly over a dimmed screen, so it reads as a surface, not a flat fill.
static func stone(parent: Node, alpha: float) -> void:
	var tex := TextureRect.new()
	tex.texture = STONE
	tex.stretch_mode = TextureRect.STRETCH_TILE
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex.modulate.a = alpha
	parent.add_child(tex)


## The bronze filigree frame as a 9-slice style box: the theme's panel, and the custom-drawn screens' cards.
static func frame_box(small := false) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = FRAME_S if small else FRAME_L
	var m := 12.0 if small else 24.0
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_texture_margin(side, m)
	return box


## The gilt flourish, centred under a heading (a Control, so it sits in a column).
static func divider(width := 200) -> TextureRect:
	var d := TextureRect.new()
	d.texture = DIVIDER
	d.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	d.custom_minimum_size = Vector2(width, DIVIDER.get_height())
	d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return d


## Gilt type for a heading Label (GILT_SHADER), with a dark emboss shadow under it.
static func gild(label: Label) -> void:
	var shader := Shader.new()
	shader.code = GILT_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	label.material = mat
	label.add_theme_color_override("font_shadow_color", Color(0.05, 0.03, 0.05, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.resized.connect(func() -> void: mat.set_shader_parameter("height", label.size.y))


## "BLOODLINES" over "THE TEMPEST" between two rules, centred in a column.
static func logo(parent: Node, size := 44) -> void:
	var wide := FontVariation.new()  # the title card's logo: Cinzel Bold, letter-spaced wide like carved capitals
	wide.base_font = CINZEL
	wide.variation_opentype = {2003265652: 700}  # wght: a variation of a variation loses its weight
	wide.spacing_glyph = roundi(size * 0.24)
	var name := Label.new()
	name.text = "BLOODLINES"
	name.add_theme_font_override("font", wide)
	name.add_theme_font_size_override("font_size", size)
	name.add_theme_color_override("font_color", CREAM)
	name.add_theme_constant_override("outline_size", 0)
	name.add_theme_color_override("font_shadow_color", Color(0.08, 0.05, 0.07, 0.55))
	name.add_theme_constant_override("shadow_offset_x", 2)
	name.add_theme_constant_override("shadow_offset_y", 3)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(name)
	var row := HBoxContainer.new()  # THE TEMPEST between two long thin rules
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", roundi(size * 0.5))
	var spaced := FontVariation.new()
	spaced.base_font = CINZEL
	spaced.variation_opentype = {2003265652: 600}
	spaced.spacing_glyph = roundi(size * 0.1)
	var sub := Label.new()
	sub.text = "THE TEMPEST"
	sub.add_theme_font_override("font", spaced)
	sub.add_theme_font_size_override("font_size", maxi(12, size * 3 / 10))
	sub.add_theme_color_override("font_color", MUTED)
	for k in 3:
		if k == 1:
			row.add_child(sub)
			continue
		var rule := ColorRect.new()
		rule.color = Color(MUTED, 0.7)
		rule.custom_minimum_size = Vector2(roundi(size * 1.2), 1)
		rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(rule)
	parent.add_child(row)


## A heading in Cinzel, for a screen's title.
static func heading(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", HEAD)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", CREAM)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gild(label)
	return label


## The causeway's pixelfx rain tile, falling and wrapping across the whole screen; quiet behind a menu.
class Rain:
	extends Control
	var alpha := 0.25
	var _t := 0.0

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta * 60.0
		queue_redraw()

	func _draw() -> void:
		var tile: Vector2 = RAIN.get_size()
		var off := Vector2(fposmod(-0.6 * _t, tile.x), fposmod(9.0 * _t * 0.6, tile.y))
		for x in [off.x - tile.x, off.x]:
			for y in [off.y - tile.y, off.y]:
				draw_texture(RAIN, Vector2(x, y), Color(1, 1, 1, alpha))


## Embers drifting up through the dusk, few and faint: the menus' idle motion. Each one is a 2 px speck (one world
## pixel) that rises, sways and flickers out, then comes round again from below.
class Embers:
	extends Control
	const COUNT := 22
	var _t := 0.0

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		for k in COUNT:
			var seed := float(k) * 12.9898
			var life := 9.0 + fmod(seed * 3.7, 6.0)  # seconds to rise across the screen
			var p := fposmod(_t / life + fmod(seed * 0.618, 1.0), 1.0)
			var x := fmod(seed * 97.3, 960.0) + sin(_t * 0.7 + seed) * 14.0
			var y := 560.0 - p * 600.0
			var a := sin(p * PI) * (0.35 + 0.25 * sin(_t * 5.0 + seed))  # in, flicker, out
			var c: Color = EMBER.lerp(GOLD, fmod(seed, 1.0))
			draw_rect(Rect2(Vector2(roundf(x / 2.0) * 2.0, roundf(y / 2.0) * 2.0), Vector2(2, 2)), Color(c, maxf(a, 0.0) * 0.8))


## The selection sweep (one for every screen; view/main.gd adds it): a soft band of light passes across whichever
## button has the focus, once as it takes the focus and then every few seconds, under the theme's gold glow.
## The menu sounds (art/sfx, Kenney CC0, art/sfx/SOURCES.md): "click" for a move or a confirm, "back" for back.
## One quiet player, made by FocusSweep (on every screen); a second play within 80 ms is dropped, so a press that
## also moves the focus or closes a screen sounds once.
class Sound:
	const FILE := "res://art/sfx/menu_%s.ogg"
	const BACK_TEXTS := ["Back", "Leave", "Menu"]  # buttons that go back
	static var player: AudioStreamPlayer = null
	static var _at := -1000
	static var _streams := {}

	static func play(kind: String) -> void:
		if not is_instance_valid(player) or not player.is_inside_tree() or Time.get_ticks_msec() - _at < 80:  # its sweep can leave the tree at a match's end (web-release, online gate)
			return
		if not _streams.has(kind):
			_streams[kind] = load(FILE % kind) if ResourceLoader.exists(FILE % kind) else null
		if _streams[kind] == null:
			return
		_at = Time.get_ticks_msec()
		player.stream = _streams[kind]
		player.play()


class FocusSweep:
	extends Control
	const EVERY := 3.2
	const PASS := 0.55
	var _t := 0.0
	var _on: Control = null

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		Sound.player = AudioStreamPlayer.new()
		Sound.player.volume_db = -14.0  # quiet: under the fight's sounds
		Sound.player.bus = &"SFX"  # menu clicks follow the Effects slider
		add_child(Sound.player)
		get_tree().node_added.connect(func(n: Node) -> void:  # every button: its press clicks, or goes back
			var b := n as BaseButton
			if b != null:
				b.pressed.connect(func() -> void: Sound.play("back" if (b is Button and (b as Button).text in Sound.BACK_TEXTS) else "click")))

	func _process(delta: float) -> void:
		var now := get_viewport().gui_get_focus_owner()
		if now != _on:
			if is_instance_valid(_on) and now != null and now.get_canvas_layer_node() == _on.get_canvas_layer_node():
				Sound.play("click")  # a move within one screen; a new screen's first focus is silent
			_on = now
			_t = 0.0
		_t += delta
		queue_redraw()

	## True when an opaque screen (group "cover": the title) sits on a higher layer than the button's: the menu
	## waits under the title with a focused button, whose sweep showed as a grey box in the title's sky.
	static func covered(b: Control) -> bool:
		var own: CanvasLayer = b.get_canvas_layer_node()
		for c: Node in b.get_tree().get_nodes_in_group(&"cover"):
			if c is CanvasLayer and (c as CanvasLayer).visible and own != null and (c as CanvasLayer).layer > own.layer:
				return true
		return false

	func _draw() -> void:
		if not is_instance_valid(_on):  # its screen closed
			return
		var b := _on as BaseButton
		if b == null or not b.is_visible_in_tree() or covered(b):
			return
		var r := b.get_global_rect()
		var p := fmod(_t, EVERY) / PASS
		if p > 1.0:
			return
		var w := 46.0
		var cx: float = lerpf(r.position.x - w, r.end.x + w, p)
		var left := maxf(cx - w, r.position.x + 1)
		var right := minf(cx + w, r.end.x - 1)
		if right <= left:
			return
		var top := r.position.y + 1
		var bot := r.end.y - 1
		var mid := clampf(cx, left, right)
		var hi := Color(1.0, 0.93, 0.75, 0.16)
		var lo := Color(1.0, 0.93, 0.75, 0.0)
		draw_polygon(PackedVector2Array([Vector2(left, top), Vector2(mid, top), Vector2(mid, bot), Vector2(left, bot)]),
			PackedColorArray([lo, hi, hi, lo]))
		draw_polygon(PackedVector2Array([Vector2(mid, top), Vector2(right, top), Vector2(right, bot), Vector2(mid, bot)]),
			PackedColorArray([hi, lo, lo, hi]))
