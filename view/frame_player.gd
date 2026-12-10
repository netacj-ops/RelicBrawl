class_name FramePlayer
extends Sprite2D
## Shows a warrior's drawn animation frames (PLAN §2.2): art/frames/<warrior>/, one strip per animation, made by
## tools/art/frames.py from Higgsfield sheets. "at" lists the game frame each drawn frame starts on, so a move
## holds its poses the way its frame data says. The node's position is the fighter's ground point. View only.

const PATH := "res://art/frames/%s/%s"
const STAND_IN := "gladiator"

var warrior := ""  # the name asked for, even when the stand-in shows
var anims: Dictionary = {}  # name -> {png, frames, at, len, loop, active?, charge?}
var _cell := Vector2i(192, 160)
var _strips: Dictionary = {}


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
func play(anim: String, t: int, charging := false) -> bool:
	if not anims.has(anim):
		return false
	var entry: Dictionary = anims[anim]
	texture = _strips[anim]
	region_rect = Rect2(frame_at(entry, t) * _cell.x, 0, _cell.x, _cell.y)
	position.x = roundf(position.x) + ((1.0 if (Engine.get_physics_frames() / 2) % 2 == 0 else -1.0) if charging else 0.0)
	return true
