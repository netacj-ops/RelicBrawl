class_name FramePlayer
extends Sprite2D
## Shows a warrior's drawn animation frames (PLAN §2.2): art/frames/<warrior>/, one strip per animation, made by
## tools/art/frames.py from Higgsfield sheets. "at" lists the game frame each drawn frame starts on, so a move
## holds its poses the way its frame data says. The node's position is the fighter's ground point. View only.
## A warrior with art/fx/<warrior>/slash.json also gets his attacks' slash arcs over his frame (art/fx/<warrior>/<move>.png).

const PATH := "res://art/frames/%s/%s"
const STAND_IN := "gladiator"
const SLASH_PATH := "res://art/fx/%s/%s"
const LIGHT := preload("res://art/shaders/fighter_light.gdshader")
const SHARP := preload("res://view/sharp_pixels.gdshader")  # the slash arcs: even pixels under the camera's zoom

var warrior := ""  # the name asked for, even when the stand-in shows
var anims: Dictionary = {}  # name -> {png, frames, at, len, loop, active?, charge?}
var _cell := Vector2i(192, 160)
var _strips: Dictionary = {}
var slash: Sprite2D = null  # his slash arcs, a child so it moves, flips and blinks with him; null without slash.json
var _slashes: Dictionary = {}  # move -> {file, cell, anchor, frames, ticks, start, tex}


func _init(warrior: String) -> void:
	centered = false
	region_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	self.warrior = warrior
	if not FileAccess.file_exists(PATH % [warrior, warrior + ".json"]) and FileAccess.file_exists(Sim.FIGHTERS_DIR + warrior + ".json"):
		warrior = STAND_IN  # a fighter whose drawings are not in yet
	var path := PATH % [warrior, warrior + ".json"]
	if not FileAccess.file_exists(path):
		return
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	anims = man.anims
	_cell = Vector2i(int(man.cell[0]), int(man.cell[1]))
	offset = -Vector2(float(man.anchor[0]), float(man.anchor[1]))
	for anim: String in anims:
		_strips[anim] = load(PATH % [warrior, anims[anim].png])
	var slash_path := SLASH_PATH % [warrior, "slash.json"]
	if not FileAccess.file_exists(slash_path):
		return
	_slashes = JSON.parse_string(FileAccess.get_file_as_string(slash_path)).slash
	for move: String in _slashes:
		_slashes[move].tex = load(SLASH_PATH % [warrior, _slashes[move].file])
	slash = Sprite2D.new()
	slash.centered = false
	slash.region_enabled = true
	slash.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(slash)  # drawn after him: over his frame, and under the effects (a higher z_index)


## The stage's light on these frames (stage.json "light", fable-refine's art/shaders/fighter_light.gdshader): {} is unlit.
## For the fight only: the fighter select and the move viewer leave him nearest, with no material.
## Keys left out keep the shader's defaults, which light nothing. The slash arcs, a child, stay unlit like the effects.
func set_light(light: Dictionary) -> void:
	# The shader also keeps his pixels even under the camera's zoom (it samples sharp bilinear), so he keeps it unlit too,
	# with its neutral defaults, and is filtered linearly; at 1x it draws exactly as nearest did.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if slash != null:
		var s := ShaderMaterial.new()
		s.shader = SHARP
		slash.material = s
		slash.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ShaderMaterial.new()
	m.shader = LIGHT
	for key: String in light:
		var v: Variant = light[key]
		if v is String:
			v = Color(v)
		elif v is Array:
			v = Vector2(v[0], v[1])
		m.set_shader_parameter(key, v)
	m.set_shader_parameter("cell", Vector2(_cell))  # the shade and the contact shadow work in cell px
	m.set_shader_parameter("anchor", -offset)
	material = m


## Whether he stands on something this frame: the contact shadow shows only then.
func set_grounded(on: bool) -> void:
	if material is ShaderMaterial:
		(material as ShaderMaterial).set_shader_parameter("grounded", 1.0 if on else 0.0)

## Which drawn frame shows on game frame t. tools/art/frames.py frame_at() does the same.
static func frame_at(entry: Dictionary, t: int) -> int:
	var length := int(entry.len)
	t = posmod(t, length) if entry.loop else clampi(t, 0, length - 1)
	var at: Array = entry.at
	var i := at.size() - 1
	while i > 0 and int(at[i]) > t:
		i -= 1
	return i


## Show game frame t of an animation; false when this warrior has no drawn frames for it.
## charging = a smash attack held on its charge frame (the sim holds t there; the fighter trembles).
## `with_slash`: only a real move (ATTACK, AIR_ATTACK) not charging shows its slash; the grab, hold, pummel and throw
## borrow jab1 and the tilts' frames, and a held smash charge would freeze a cell (attack audit #24, #54).
func play(anim: String, t: int, charging := false, with_slash := true) -> bool:
	if not anims.has(anim):
		return false
	var entry: Dictionary = anims[anim]
	texture = _strips[anim]
	region_rect = Rect2(frame_at(entry, t) * _cell.x, 0, _cell.x, _cell.y)
	position.x = roundf(position.x) + ((1.0 if (Engine.get_physics_frames() / 2) % 2 == 0 else -1.0) if charging else 0.0)
	if slash != null:  # a move's slash: one cell every `ticks` game frames from state_frame `start`
		var s: Dictionary = _slashes.get(anim, {})
		var k: int = t - int(s.get("start", 0))
		slash.visible = with_slash and not charging and not s.is_empty() and k >= 0 and k < int(s.frames) * int(s.ticks)
		if slash.visible:
			slash.texture = s.tex
			slash.offset = -Vector2(float(s.anchor[0]), float(s.anchor[1]))
			slash.region_rect = Rect2(k / int(s.ticks) * float(s.cell[0]), 0, float(s.cell[0]), float(s.cell[1]))
	return true
