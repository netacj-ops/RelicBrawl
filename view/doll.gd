class_name Doll
extends Node2D
## Paper-doll fighter (PLAN §2.2): a Node2D per bone and hand of art/rig.json, a Sprite2D per item part
## (art/parts/<item>/<item>.json, cut by tools/art/cut_doll.py). The origin is the ground under the pelvis;
## the rest pose is the art's own stance. apply() turns joints clockwise in degrees, like the rig file and the
## animation files (view/doll_anim.gd, tools/art/doll.py). A bone with "turn" in the rig (a foot: "pelvis") takes
## its turn from that bone and not from its parent, so a foot lies level whatever its knee does, and its pose
## angle is the pitch from there. A part with "shade" in its manifest is drawn darker (the far leg).

const RIG_PATH := "res://art/rig.json"
const PARTS_PATH := "res://art/parts/%s/%s.json"
const WARRIORS_PATH := "res://art/warriors.json"
const Z_PER_BONE := 8  # room for the slot layers on one bone (rig "layers": body, hair, legs, body armour, helmet, weapon, off-hand)
const SHADE_BLUE := 1.12  # a shaded part keeps a little more of its blue (tools/art/doll.py)
const Z_SPAN := 800  # z range one doll uses; give each doll its own band so overlapping dolls never interleave
const Z_CROWD := 100  # from the fifth fighter on they stand this close over the fourth: the engine's layers end at 4096


## Fighter i's layer. Everything over all fighters lies from Z_SPAN * 5 - 2 up.
static func layer(i: int) -> int:
	return Z_SPAN * (i + 1) if i < 4 else Z_SPAN * 4 + Z_CROWD * (i - 3)


static var _rig: Dictionary = {}
static var _warriors: Dictionary = {}

var joints: Dictionary = {}  # bone or hand name -> Node2D
var main_part: Dictionary = {}  # the weapon's manifest part (pivot, tip, grip2, rot, trail), {} without a weapon
var _by_slot: Dictionary = {}  # slot -> Array of Sprite2D
var _trail: Trail


class Trail:
	extends Node2D
	var quads: Array = []  # [{points: PackedVector2Array, colour: Color}], newest first

	func _draw() -> void:
		for i in range(quads.size() - 1, -1, -1):  # oldest first, newest on top
			if Geometry2D.triangulate_polygon(quads[i].points).size() >= 3:  # skip quads squashed to a line
				draw_colored_polygon(quads[i].points, quads[i].colour)


func _init(items: PackedStringArray = []) -> void:
	var mans: Array[Dictionary] = []
	var helmet := false
	for item in items:
		var man: Dictionary = _json(PARTS_PATH % [item, item])
		mans.append(man)
		helmet = helmet or (man.slot == "helmet" and man.get("hides_hair", true))
	for man in mans:
		if man.slot == "hair" and helmet:
			continue  # a helmet hides the hair under it
		var dir := (PARTS_PATH % [man.item, man.item]).get_base_dir()
		for part: String in man.parts:
			var p: Dictionary = man.parts[part]
			var joint: String = p.get("bone", part)
			var s := Sprite2D.new()
			s.name = "%s_%s" % [man.item, part]
			s.texture = load("%s/%s" % [dir, p.png])
			s.centered = false
			s.offset = -Vector2(p.pivot[0], p.pivot[1])
			s.rotation_degrees = float(p.get("rot", 0.0))  # a sheet weapon is turned to sit in the hand
			var shade := float(p.get("shade", 1.0))
			s.modulate = Color(shade, shade, minf(1.0, shade * SHADE_BLUE))
			s.z_index = int(_entry(joint).z) * Z_PER_BONE + int(rig().layers[man.slot])
			_joint(joint).add_child(s)
			if not _by_slot.has(man.slot):
				_by_slot[man.slot] = []
			_by_slot[man.slot].append(s)
			if man.slot == "main":
				main_part = p
	_trail = Trail.new()
	_trail.name = "trail"
	_trail.z_index = int(rig().hands.main.z) * Z_PER_BONE + int(rig().layers.main) - 1  # just under the weapon
	add_child(_trail)


static func rig() -> Dictionary:
	if _rig.is_empty():
		_rig = _json(RIG_PATH)
	return _rig


## art/warriors.json: each warrior's items, weapon class and animation library (tools/art/registry.py).
static func warriors() -> Dictionary:
	if _warriors.is_empty():
		_warriors = _json(WARRIORS_PATH)
	return _warriors


## Turn every joint (degrees from rest; a joint left out is at rest), move the body by root, hide item slots.
func apply(pose: Dictionary, root := Vector2.ZERO, hidden: Array = [], trail: Array = []) -> void:
	for j: String in joints:
		var deg := float(pose.get(j, 0.0))
		var e := _entry(j)
		if e.get("turn") != null:
			deg += _world_deg(e.turn, pose) - _world_deg(e.parent, pose)
		(joints[j] as Node2D).rotation_degrees = deg
	var off: Array = rig().bones.pelvis.offset
	(joints["pelvis"] as Node2D).position = Vector2(off[0], off[1]) + root
	for slot: String in _by_slot:
		for s: Sprite2D in _by_slot[slot]:
			s.visible = not hidden.has(slot)
	_trail.quads = trail
	_trail.queue_redraw()


## One of the rig's named poses ("rest", "windup", "thrust").
func set_pose(pose: String) -> void:
	apply(rig().poses[pose])


## A bone's turn in the world for a pose: its own angle plus every parent's.
static func _world_deg(bone: Variant, pose: Dictionary) -> float:
	var deg := 0.0
	while bone != null:
		deg += float(pose.get(bone, 0.0))
		bone = rig().bones[bone].get("parent")
	return deg


func _joint(joint: String) -> Node2D:
	if joints.has(joint):
		return joints[joint]
	var e := _entry(joint)
	var parent: Variant = e.get("parent") if rig().bones.has(joint) else e.bone
	var n := Node2D.new()
	n.name = joint
	n.position = Vector2(e.offset[0], e.offset[1])
	(self if parent == null else _joint(parent)).add_child(n)
	joints[joint] = n
	return n


static func _entry(joint: String) -> Dictionary:
	var r := rig()
	return r.bones[joint] if r.bones.has(joint) else r.hands[joint]


static func _json(path: String) -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(d is Dictionary, "cannot read " + path)
	return d
