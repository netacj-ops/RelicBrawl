class_name MenuStorm
extends SelectScene
## What lies behind every plain menu screen: the main menu's place, the Causeway in its dark red storm, with the fighter
## select's fire bowls, its host in the distance and its embers and ash, all of it quieter (the owner, 2026-12-25: "making a mix of
## those two as the main theme for some of this stuff"). No rain: words are read here. The screen puts its fighters over it and `front`
## over them (view/map_screen.gd). The bowls, fires and the air are view/select_scene.gd's own.

const PLATE: Texture2D = preload(CloseView.DIR + "causeway.png")
const SHADE: Texture2D = preload(MenuScene.DIR + "shade.png")
const STAND := MenuScene.STAND
const SKYLINE := 434.0  # the deck's back edge: the host stands behind it
const LIGHT := {"ambient": "#674741", "ambient_strength": 0.42, "exposure": 0.93, "rim": "#ffb468", "rim_strength": 0.55, "rim_dir": [0.8, -0.6],
	"feet_dark": 0.14, "shade": 0.2, "contact": 0.45}  # the Causeway's, its edge lit by the bowl (the shader turns it with him)

static var _pictures := {}

var front := Node2D.new()  # what goes over the fighters: the light before them, the near sparks


## `bowls`: the x of each fire on the deck.
func _init(bowls: Array) -> void:
	for name: String in ["army", "bowl", "mist_1", "mist_2", "mist_3"]:
		if not _pictures.has(name):
			_pictures[name] = load(DIR + name + ".png")
	super(_pictures)
	for k in mini(bowls.size(), MOST):
		feet_x[k] = bowls[k]
		here[k] = 1.0
		want[k] = 0.75
		heat[k] = 0.75
	front.add_child(near)
	front.add_child(fog)
	front.add_child(air[2])


func _physics_process(_delta: float) -> void:
	if is_visible_in_tree():
		tick()
		for a in air:
			a.strength = 0.45


func bowl(p: int) -> Vector2:
	return Vector2(feet_x[p], STAND - 14.0)


func _draw_back() -> void:
	_back.draw_texture_rect(PLATE, Rect2(0, 0, 960, 540), false)
	_wide("army", Vector2(-20.0, SKYLINE), 0.5)
	_bank(_back, ["mist_1", 128, 330, 0.10, 0.0, 0.3])
	_back.draw_rect(Rect2(0, 0, 960, 540), Color(0.05, 0.02, 0.03, 0.34))
	_back.draw_texture_rect(SHADE, Rect2(0, 0, 960, 540), false)
	for p in MOST:
		if here[p] > 0.01:
			_back.draw_texture_rect(tex.bowl, Rect2((bowl(p) - Vector2(40, 27)).round(), Vector2(80, 56)), false)


## A fighter on the wet stones at x, looking left or right, over his mirror image; `on` gets both.
static func man(on: Node, fighter: String, x: float, left: bool) -> FramePlayer:
	var f := FramePlayer.new(fighter)
	f.set_light(LIGHT)
	f.set_grounded(true)
	f.scale = Vector2(-2 if left else 2, 2)
	f.position = Vector2(x, STAND)
	var wet := Node2D.new()
	wet.show_behind_parent = true
	wet.scale = Vector2(0.5, 0.5)  # the mirror counts in the screen's px
	wet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var k: float = 2.0 * (f.body.scale.x if f.body != f else 1.0)
	wet.draw.connect(func() -> void:
		if f.body.texture != null:
			CloseView.mirror(wet, f.body.texture, f.body.region_rect, f.body.offset, 5.0, CloseView.EDGE - STAND, k, 1.0))
	f.add_child(wet)
	f.set_meta("wet", wet)
	on.add_child(f)
	return f
