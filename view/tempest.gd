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
## The arena style (docs/ui_arena_style.md, owner-approved 2026-12-18): sandstone, bronze and crimson.
const SANDSTONE := Color("3e3032")  # a slab at dusk: cards, panels (darkened 2026-12-18, the owner: "darker colours")
const RING := Color("624e48")  # the stone's highlight: arch rings, capitals
const WALL := Color("1e171c")  # the dark arena wall, behind grids and lists
const PANEL_OFF := Color("261e21")  # an inactive or empty panel
const BRONZE_BRIGHT := Color("be863a")  # trim on an active thing
const BRONZE_DARK := Color("543618")  # trim on a quiet thing
const PLAQUE := Color("785024")  # a bronze plaque's face
const PLAQUE_INK := Color("fadc96")  # gilt lettering on a plaque
const CPU_LIGHT := Color(0.59, 0.63, 0.69, 0.6)  # a CPU's light in a scene: pale steel, never a player's colour
const PLAQUE_SHADE := Color("28180c")  # its 1 px shadow
const CPU_SEAL := Color(0.44, 0.42, 0.47)  # a CPU's grey coin
const UNDER := Color("0c0808")  # the 1 px shadow under words on a scene
const CRIMSON := Color("7c1c20")  # cloth
const CRIMSON_FOLD := Color("62141a")
const SAND := Color("96764e")  # the arena floor
const DUST := Color("c8ac82")  # sand in the air
## The ordered dither everything appears and leaves by: a 4 x 4 Bayer threshold on the 320 x 180 grid (3 px blocks).
## A block shows while its threshold is under `keep`. Always set in held steps (Motion.step_in), never tweened.
const DITHER := """
shader_type canvas_item;
uniform float keep = 1.0;
void fragment() {
	ivec2 p = ivec2(floor(SCREEN_UV * vec2(320.0, 180.0))) % 4;
	int b = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5)[p.y * 4 + p.x];
	COLOR.a = float(b) / 16.0 < keep ? COLOR.a : 0.0;
}
"""


## The menu backdrop: the painted arena over the sea at dusk (or, with no painting, the empty causeway), a dark band
## behind the column, and a light drift of rain.
static func backdrop(screen: CanvasLayer, shade := 0.0) -> void:
	if not plate(screen, "en4_bg"):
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


## A painted piece by name, or null: art/ui/painted/<name>.png. The owner: "gpt should re make the look with art
## later". Every screen asks here first and keeps its code-drawn piece when the file is not there, so a painted
## plate drops in by file name with no layout change. Sizes and names: overhaul/art_requests/MENU_ART.md.
static func painted(name: String) -> Texture2D:
	var path := "res://art/ui/painted/%s.png" % name
	return load(path) if has_file(path) else null


static var _listed: Dictionary = {}  # folder -> its files, read once a run


## Whether an art file exists, from its folder's list. Not ResourceLoader.exists(): for a file that is not there it asks
## every loader in turn, and the web build spent 0.4 s on those misses as the fighter select opened (play audit #5).
static func has_file(path: String) -> bool:
	var dir := path.get_base_dir()
	if not _listed.has(dir):
		_listed[dir] = ResourceLoader.list_directory(dir) if DirAccess.dir_exists_absolute(dir) else PackedStringArray()
	return path.get_file() in _listed[dir]


## A full-screen painted plate (960 x 540) under a screen's Controls, when painted(name) exists. True if it was added.
static func plate(parent: Node, name: String) -> bool:
	var tex := painted(name)
	if tex == null:
		return false
	var rect := TextureRect.new()
	rect.texture = tex
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	return true


## A piece of the freeform scenes' kit (tools/art/ui/causeway_art.py): the painted art/ui/painted/select_<name>.png
## when there is one, else the code-drawn art/ui/arena/<name>.png.
static func piece(name: String) -> Texture2D:
	if not _pieces.has(name):  # kept: a texture dropped before its frame is drawn shows as a white block
		var paint := painted("select_" + name)
		_pieces[name] = paint if paint != null else load("res://art/ui/arena/%s.png" % name) as Texture2D
	return _pieces[name]


static var _pieces := {}


const FIELD := Vector2(80, 92)  # a cell of art/ui/arena/field.png: BLOOM cells snap it on, LOOP cells shimmer
const FIELD_BLOOM := 5
const FIELD_LOOP := 12


## A fighter's light in a scene, in place of a card or a frame (the owner: "Don't use those frames anymore"; "Make the
## field more like a glow from the ground"): a circle cut in the stone at his feet, his colour pooled in it and rising
## round him in dithered steps, fading by his head. Call it twice: `front` false before the fighter is drawn (the
## circle, the pool, the glow, his shadow), true after (the motes climbing it). `feet`: where he stands. `t`: the
## screen's ticks. `since`: ticks since he was locked in, or -1 while his chip is still in hand: dim then, and it
## comes up fast when he locks. `big` false: a fighter at the game's own size. A CPU's colour is CPU_LIGHT; teams pass
## the team's colour. The colour's alpha scales the light.
static func field(on: CanvasItem, feet: Vector2, colour: Color, t: int, since := -1, big := true, front := false) -> void:
	var k: float = 2.0 if big else 1.0
	var lit: bool = since >= 0
	var a: float = colour.a * (1.0 if lit else 0.4)
	var cell: int = since / 3 if lit and since < FIELD_BLOOM * 3 else FIELD_BLOOM + (t / 5) % FIELD_LOOP
	var to := Rect2(feet - Vector2(FIELD.x / 2.0, FIELD.y - 6) * k, FIELD * k)
	if front:
		if lit:
			on.draw_texture_rect_region(piece("field"), to, Rect2(Vector2(cell * FIELD.x, FIELD.y), FIELD), Color(colour.lerp(Color.WHITE, 0.45), a))
		return
	on.draw_texture_rect(piece("ring"), Rect2(feet - Vector2(40, 5) * k, piece("ring").get_size() * k), false)
	on.draw_texture_rect(piece("glow"), Rect2(feet - Vector2(35, 4) * k, piece("glow").get_size() * k), false, Color(colour, a))
	if lit and since < FIELD_BLOOM * 3:  # the dim glow stays while the full one rises through it: no blink
		on.draw_texture_rect_region(piece("field"), to, Rect2(Vector2((FIELD_BLOOM + (t / 5) % FIELD_LOOP) * FIELD.x, 0), FIELD), Color(colour, colour.a * 0.4))
	on.draw_texture_rect_region(piece("field"), to, Rect2(Vector2(cell * FIELD.x, 0), FIELD), Color(colour, a))
	on.draw_texture_rect(piece("shadow"), Rect2(feet - Vector2(23, 3) * k, piece("shadow").get_size() * k), false)


## The plaque at a fighter's feet: bronze in a gold line once he is ready, bare stone while he chooses. The caller
## draws the name on it (PLAQUE_INK when ready).
static func plaque(on: CanvasItem, r: Rect2, ready: bool) -> void:
	on.draw_rect(r, PLAQUE if ready else Color("3a2e30"))
	on.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), Color("a07238") if ready else Color("544446"))
	on.draw_rect(r, GOLD if ready else RING, false, 1.0)
	on.draw_rect(r.grow(1), Color("0e090e"), false, 1.0)


static var _crisp: FontVariation = null


## Letters cut into stone or bronze, centred on `at`: the ink, and the same letters a pixel down and right. Cinzel
## bold with hard edges, as the fighter select's; under 12 px it falls apart, so small words are pixels().
## `side` -1: `at` is their left end; 1: their right end.
static func carve(on: CanvasItem, at: Vector2, text: String, size: int, ink: Color, under: Color, side := 0) -> void:
	var w: float = carve_width(text, size)
	var from := Vector2(roundf(at.x - w * (side + 1) / 2.0), roundf(at.y + (_crisp.get_ascent(size) - _crisp.get_descent(size)) / 2.0))
	on.draw_string(_crisp, from + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, under)
	on.draw_string(_crisp, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)


static func carve_width(text: String, size: int) -> float:
	if _crisp == null:
		var face: FontFile = CINZEL.duplicate()
		face.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		face.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		_crisp = FontVariation.new()
		_crisp.base_font = face
		_crisp.variation_opentype = {2003265652: 700}  # "wght"
	return _crisp.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## Small letters in the fighter select's 5 x 7 pixel face (capitals; a letter it lacks leaves a gap), centred on
## `at` over the same letters a pixel down and right; `side` as carve()'s. Returns the width drawn.
static func pixels(on: CanvasItem, at: Vector2, text: String, ink: Color, under: Color, side := 0) -> float:
	var widths := PackedInt32Array()
	var total := -1
	for ch in text:
		widths.append(4 if ch in "cpu" else 6)
		total += widths[-1]
	var at_px := Vector2(at.x - total * (side + 1) / 2.0, at.y - 3.5).round()
	for i in text.length():
		var k: int = FighterSelect.PIXELS.find(text[i])
		if k >= 0:
			var letter := Rect2(k * 6, 0, 5, 7)
			on.draw_texture_rect_region(piece("font_5x7"), Rect2(at_px + Vector2(1, 1), letter.size), letter, under)
			on.draw_texture_rect_region(piece("font_5x7"), Rect2(at_px, letter.size), letter, ink)
		at_px.x += widths[i]
	return total


## pixels()' width of a text in capitals.
static func pixel_width(text: String) -> int:
	return text.length() * 6 - 1


## A player's coin seal, centred on `at`: his colour under a bronze rim, "P1" or "cpu" struck in it.
static func seal(on: CanvasItem, at: Vector2, colour: Color, tag: String) -> void:
	var face: Color = CPU_SEAL if tag == "cpu" else colour
	on.draw_texture(piece("coin_face_11"), at - Vector2(12, 12), face)
	on.draw_texture(piece("coin_rim_11"), at - Vector2(12, 12))
	var pale: bool = face.get_luminance() > 0.5  # cream would not read on a light coin
	pixels(on, at, tag, PLAQUE_SHADE if pale else CREAM, face if pale else face.darkened(0.6))


## A fighter's name on the plaque under his feet, his seal on its left end: bronze, or bare stone when not `lit`.
static func nameplate(on: CanvasItem, feet: Vector2, fighter: String, colour: Color, tag: String, lit := true) -> void:
	var r := Rect2(feet + Vector2(-75, 22), Vector2(150, 22))
	plaque(on, r, lit)
	carve(on, r.get_center() + Vector2(4, 0), fighter.capitalize().to_upper(), 15, PLAQUE_INK if lit else CREAM, PLAQUE_SHADE if lit else UNDER)
	seal(on, Vector2(r.position.x, r.get_center().y), colour, tag)


## The 4 x 7 arrowhead beside a chosen word, its left edge and middle at `at`.
static func arrow(on: CanvasItem, at: Vector2, right: bool, ink: Color) -> void:
	for pass_no in 2:
		for i in 4:
			var h: float = 7 - 2 * i
			on.draw_rect(Rect2(at + Vector2(i if right else 3 - i, -3 + i) + Vector2.ONE * (1 - pass_no), Vector2(1, h)), ink if pass_no else UNDER)


## A thin bronze rule between x0 and x1 with a small gold diamond at its middle.
static func rule(on: CanvasItem, x0: float, x1: float, y: float) -> void:
	on.draw_rect(Rect2(x0, y, x1 - x0, 1), BRONZE_DARK)
	on.draw_rect(Rect2(x0 + 6, y, x1 - x0 - 12, 1), BRONZE)
	for i in range(-2, 3):
		on.draw_rect(Rect2(roundf((x0 + x1) / 2.0) + i, y - 2 + absi(i), 1, 5 - 2 * absi(i)), GOLD)


## A screen's title, cut over a short gold rule.
static func title(on: CanvasItem, at: Vector2, text: String, size: int) -> void:
	carve(on, at, text, size, PLAQUE_INK, UNDER)
	var w: float = roundf(carve_width(text, size) - 48)
	var r := Rect2(roundf(at.x - w / 2.0), roundf(at.y + size * 0.6), w, 1)
	on.draw_rect(Rect2(r.position + Vector2(1, 1), r.size), UNDER)
	on.draw_rect(r, GOLD)


const BUTTONS: PackedStringArray = ["mouse:1", "mouse:2", "joy:3", "joy:2", "joy:1", "joy:0", "stick", "axis:4", "axis:5",
	"joy:9", "joy:10", "joy:6"]  # buttons.png's pictures, 20 px apart, 13 px high (the EN5 hint bar's; tools/art/ui/button_icons.py)
const BUTTON_W: PackedInt32Array = [9, 9, 13, 13, 13, 13, 13, 15, 15, 19, 19, 13]


## An input's picture (a Bindings code, or "stick"), its left edge and middle at `at`: the pad button or mouse button
## meant, else a stone key cap with the key's name cut in it. Returns its width.
static func button(on: CanvasItem, at: Vector2, code: String) -> float:
	var k: int = BUTTONS.find(code)
	if k >= 0:
		on.draw_texture_rect_region(piece("buttons"), Rect2(at - Vector2(0, 6), Vector2(BUTTON_W[k], 13)), Rect2(k * 20, 0, BUTTON_W[k], 13))
		return BUTTON_W[k]
	return cap(on, at, Bindings.code_name(code).to_upper().replace("NUMPAD", "NUM"))


## A stone key cap with `word` cut in it, as button().
static func cap(on: CanvasItem, at: Vector2, word: String) -> float:
	var r := Rect2(at - Vector2(0, 6), Vector2(pixel_width(word) + 8, 13))
	on.draw_rect(r, BRONZE_DARK)
	on.draw_rect(r.grow(-1), Color("a08462"))
	on.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), Color("b09470"))
	on.draw_rect(Rect2(r.position + Vector2(1, 11), Vector2(r.size.x - 2, 1)), Color("45382a"))
	pixels(on, r.get_center() + Vector2(0, -0.5), word, PLAQUE_SHADE, Color.TRANSPARENT)
	return r.size.x


## An open word that can be chosen (no box, the owner): cream, gilt between two gold arrowheads while it has the focus.
## `ask`: the text that asks for a second press; a crimson and gold line lies under it.
class Word:
	extends Button
	var ask := ""

	static func add(parent: Node, at: Rect2, text: String, pressed: Callable) -> Word:
		var b := Word.new()
		b.text = text
		b.position = at.position
		b.size = at.size
		b.clip_text = true  # the box is as given, whatever the theme's letters would need
		b.pressed.connect(pressed)
		parent.add_child(b)
		return b

	func _init() -> void:
		for s: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus", &"hover_pressed"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		for c: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_disabled_color", &"font_focus_color", &"font_hover_pressed_color", &"font_shadow_color", &"font_outline_color"]:
			add_theme_color_override(c, Color.TRANSPARENT)  # _draw cuts the word
		add_theme_font_size_override(&"font_size", 8)

	func _draw() -> void:
		var on: bool = has_focus()
		var word: String = text.to_upper()
		var mid: Vector2 = (size / 2.0).round()
		Tempest.carve(self, mid, word, 15, PLAQUE_INK if on else (GOLD if is_hovered() else CREAM), UNDER)
		var w: float = roundf(Tempest.carve_width(word, 15) / 2.0)
		if on:
			Tempest.arrow(self, mid + Vector2(-w - 13, 0), true, GOLD)
			Tempest.arrow(self, mid + Vector2(w + 9, 0), false, GOLD)
		if text == ask:
			draw_rect(Rect2(mid.x - w, mid.y + 10, w * 2, 1), CRIMSON)
			draw_rect(Rect2(mid.x - w, mid.y + 11, w * 2, 1), GOLD)


## An arena 9-slice box (art/ui/arena/box_<kind>.png): "panel", "panel_off", "field", "button", "button_hover",
## "button_pressed". The theme uses the same pieces; this is for the custom-drawn screens. A painted
## art/ui/painted/box_<kind>.png (same size and margins: 24 px and 6, the panels 48 px and 8) takes its place.
static func box(kind: String) -> StyleBoxTexture:
	var b := StyleBoxTexture.new()
	var paint := painted("box_" + kind)
	b.texture = paint if paint != null else load("res://art/ui/arena/box_%s.png" % kind)
	var slab := kind.begins_with("panel")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		b.set_texture_margin(side, 8.0 if slab else 6.0)
	if slab:  # the stone's grain tiles; stretched it would smear
		b.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		b.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return b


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
	var mat := ShaderMaterial.new()
	mat.shader = Transition.shader(GILT_SHADER)  # one for the run: a new one is compiled again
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
		if kind == "move" and not Sfx.UI_SOUNDS:
			kind = "click"  # the old set has no move sound
		if not is_instance_valid(player) or not player.is_inside_tree() or Time.get_ticks_msec() - _at < 80:  # its sweep can leave the tree at a match's end (web-release, online gate)
			return
		if Sfx.UI_SOUNDS:  # the stone and bronze set (view/sfx.gd); off: the old Kenney clicks
			_at = Time.get_ticks_msec()
			Sfx.ui({"click": "menu_confirm", "back": "menu_back", "move": "menu_move"}.get(kind, "menu_confirm"))
			return
		if not _streams.has(kind):
			_streams[kind] = load(FILE % kind) if ResourceLoader.exists(FILE % kind) else null
		if _streams[kind] == null:
			return
		_at = Time.get_ticks_msec()
		player.stream = _streams[kind]
		player.play()


## Pixel motion (docs/ui_arena_style.md, "Motion"): held drawings of TICKS game frames, whole pixels, an ordered
## dither in place of every fade. Frame counts are at 60 a second.
class Motion:
	const TICKS := 2  # game frames a drawing is held
	const PRESS := 6
	const PANEL_IN := 8
	const PANEL_OUT := 6
	const CARD := 12
	const DITHER := 8
	const DRIFT := 24  # view/transition.gd: the breeze
	const COVER := 44  # and the tempest
	const BLOCKS := 24
	const IRIS := 32
	const FOCUS := 8  # the focus sweep's whole pass
	const SHAKE := [3, -3, 2, -2, 1, -1]  # a refusal: px, a drawing each
	const RISE := {8: [8, 5, 3, 1, 0, 0], 6: [6, 4, 2, 1, 0, 0], 4: [4, 2, 1, 0], 0: [0]}  # px low, a drawing each

	## The dither's `keep` at drawing n of `drawings`: 0.25, 0.5, 0.75, 1 for four.
	static func keep(n: int, drawings: int) -> float:
		return clampf(float(n + 1) / float(drawings), 0.0, 1.0)

	## c appears: dithered in over `drawings` held steps, settling from rise_px low (8, 6, 4 or 0) in whole pixels.
	## Its step is kept in its meta, so a call mid-way (or after step_out began) goes on from where it is.
	static func step_in(c: Control, drawings := 4, rise_px := 0) -> void:
		_run(c, drawings, rise_px, 1, Callable())

	## c leaves the same way backwards, then `then` runs (free it there).
	static func step_out(c: Control, drawings := 3, then := Callable()) -> void:
		_run(c, drawings, 0, -1, then)

	static func _run(c: Control, drawings: int, rise_px: int, dir: int, then: Callable) -> void:
		var mat := c.material as ShaderMaterial
		if mat == null or not c.has_meta(&"step"):
			mat = ShaderMaterial.new()
			mat.shader = Shader.new()
			mat.shader.code = Tempest.DITHER
			c.material = mat
			c.set_meta(&"step", 0 if dir > 0 else drawings)
			c.set_meta(&"rest", c.position)
		var run: int = int(c.get_meta(&"run", 0)) + 1
		c.set_meta(&"run", run)  # a newer call takes over: the older loop stops
		var rise: Array = RISE.get(rise_px, RISE[0])
		var n: int = clampi(int(c.get_meta(&"step")), 0, drawings)
		while is_instance_valid(c) and int(c.get_meta(&"run")) == run:
			n = clampi(n + dir, 0, drawings)
			c.set_meta(&"step", n)
			mat.set_shader_parameter(&"keep", float(n) / float(drawings))
			if dir > 0:
				c.position = Vector2(c.get_meta(&"rest")) + Vector2(0, rise[mini(n - 1, rise.size() - 1)])
			if n == (drawings if dir > 0 else 0):
				if dir > 0:
					c.position = c.get_meta(&"rest")  # RISE runs six drawings: a shorter step_in ends on its rest, not 1 px low
					c.material = null  # whole again: no shader left on it
					c.remove_meta(&"step")
				elif then.is_valid():
					then.call()
				return
			for _i in TICKS:
				if not is_instance_valid(c):
					return  # freed while it waited
				if not c.is_inside_tree():
					await c.tree_entered  # stepped in while its screen was still being built: it goes on once shown
				await c.get_tree().physics_frame  # game frames, whatever the display's rate

	## A button's content sits 1 px lower while it is held: a pressed stone, no scale.
	static func press(b: BaseButton) -> void:
		b.button_down.connect(func() -> void: b.position.y += 1.0)
		b.button_up.connect(func() -> void: b.position.y -= 1.0)


## A sweep of arena sand across the screen: the pixelfx sheet art/ui/fx/sand.png (18 drawings of 320 x 180 in rows
## of 4, the transitions stream's), at 3x, TICKS game frames each. It frees itself; with no sheet it does nothing.
class Sand:
	extends CanvasLayer
	const SHEET := "res://art/ui/fx/sand.png"
	const CELLS := 18
	var _cell := AtlasTexture.new()
	var _at := 0.0

	func _init() -> void:
		layer = 61  # over the transition
		if not ResourceLoader.exists(SHEET):
			queue_free.call_deferred()
			return
		_cell.atlas = load(SHEET)
		var view := TextureRect.new()
		view.texture = _cell
		view.scale = Vector2(3, 3)
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(view)
		_process(0.0)

	func _process(delta: float) -> void:
		var n := int(_at / Motion.TICKS)
		_at += delta * 60.0
		if n >= CELLS or _cell.atlas == null:
			queue_free()
		else:
			_cell.region = Rect2(Vector2(n % 4, n / 4) * Vector2(320, 180), Vector2(320, 180))


class FocusSweep:
	extends Control
	const EVERY := 3.2
	const PASS := Motion.FOCUS / 60.0  # 8 frames: four held drawings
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
				Sound.play("move")  # a move within one screen; a new screen's first focus is silent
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
		if b == null or b is Word or not b.is_visible_in_tree() or covered(b):  # a band across an open word would show a box
			return
		var r := b.get_global_rect()
		var since := fmod(_t, EVERY)
		if since > PASS:
			return
		# a 12 px band of light crosses the button in four held positions, whole pixels, one flat tone: no gradient
		var n := mini(int(since * 60.0) / Motion.TICKS, 3)  # since * 60 can be exactly 8: no fifth position
		var w := 12.0
		var x := roundf(r.position.x + 1 + (r.size.x - 2 - w) * n / 3.0)
		draw_rect(Rect2(x, r.position.y + 1, w, r.size.y - 2), Color(1.0, 0.93, 0.75, 0.14))
