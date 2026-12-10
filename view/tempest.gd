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
