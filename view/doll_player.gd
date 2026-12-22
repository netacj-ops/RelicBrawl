class_name DollPlayer
extends RefCounted
## Plays animations on one warrior's Doll (PLAN §2.2). Attacks come from the library of the weapon class's lead
## warrior when the warrior holds another class's weapon, else from his own; movement that every warrior
## shares comes from the shared libraries. A missing animation shows the rest pose. View only (PLAN §2.3).

const BLEND := 3  # frames of crossfade when the animation changes
const SHARED: PackedStringArray = ["shared", "grab", "abilities"]

var doll: Doll
var _own: Dictionary
var _class_lib: Dictionary  # the attacks of the weapon class in hand
var _attacks: Dictionary  # move name -> timing, for that class (art/anims/timings.json)
var _name := ""
var _since := 0
var _pose: Dictionary = {}
var _root := Vector2.ZERO
var _from: Dictionary = {}
var _from_root := Vector2.ZERO


## kind "full" = the warrior as drawn; "bare" = his bare body with his hair, armour, weapon and off-hand as items.
func _init(warrior: String, kind := "full", weapon_class := "") -> void:
	var reg := Doll.warriors()
	var w: Dictionary = reg.warriors.get(warrior, reg.warriors[FramePlayer.STAND_IN])  # a newer fighter has drawings only
	var items: Array = w.full
	if kind == "bare":
		items = [w.bare, w.hair, w.armour.get("legs"), w.armour.get("body"), w.armour.get("helmet"), w.main, w.off].filter(func(i: Variant) -> bool: return i != null)
	doll = Doll.new(PackedStringArray(items))
	var cls: String = weapon_class if weapon_class != "" else w["class"]
	_own = DollAnim.library(w.anims)
	_class_lib = _own if cls == w["class"] else DollAnim.library(reg.classes[cls].lead)
	_attacks = Doll._json("res://art/anims/timings.json").classes[cls]


func find(anim: String) -> Dictionary:
	var first := _class_lib if _attacks.has(anim) else _own
	if first.has(anim):
		return first[anim]
	var second := _own if _attacks.has(anim) else _class_lib
	if second.has(anim):
		return second[anim]
	for lib_name in SHARED:
		var lib := DollAnim.library(lib_name)
		if lib.has(anim):
			return lib[anim]
	return {}


## Show frame t of an animation. Call once per drawn frame; charging = a smash attack held on its charge frame.
## `clock`: the sim frame the charge tremble follows (FramePlayer.tremble()); left out (-1), the count of show() calls.
func show(anim: String, t: float, charging := false, clock := -1) -> void:
	if anim != _name:
		_from = _pose
		_from_root = _root
		_name = anim
		_since = 0
	else:
		_since += 1
	var a := find(anim)
	var pose: Dictionary = {}
	var root := Vector2.ZERO
	var hide: Array = []
	var trail: Array = []
	if not a.is_empty():
		var s := DollAnim.pose_at(doll.main_part, a, t)
		pose = s.pose
		root = s.root
		hide = s.hide
		trail = DollAnim.trail_quads(doll.main_part, a, t)
	if _since < BLEND:
		var u := float(_since + 1) / float(BLEND + 1)
		pose = _blend(_from, pose, u)
		root = _from_root.lerp(root, u)
	_pose = pose
	_root = root
	if charging:
		root.x += FramePlayer.tremble(clock if clock >= 0 else _since)
	doll.apply(pose, root, hide, trail)


static func _blend(from: Dictionary, to: Dictionary, u: float) -> Dictionary:
	var out: Dictionary = {}
	for j: String in from:
		out[j] = float(from[j]) + wrapf(float(to.get(j, 0.0)) - float(from[j]), -180.0, 180.0) * u
	for j: String in to:
		if not from.has(j):
			out[j] = wrapf(float(to[j]), -180.0, 180.0) * u
	return out
