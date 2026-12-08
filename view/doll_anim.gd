class_name DollAnim
extends RefCounted
## Paper-doll animation maths: the same as tools/art/doll.py, which the art tools preview with, so what the
## tools show is what the game draws (tests/view/test_doll_anim.gd compares the two on a fixture).
## Animation files: art/anims/<library>/*.json (format: docs/art/animation_guide.md). View only: the sim
## never reads a pose (PLAN §2.3).

const ANIMS_PATH := "res://art/anims/%s"
const TRAIL_COLOURS: Array[Color] = [Color8(255, 255, 255, 235), Color8(214, 226, 245, 190), Color8(170, 188, 222, 130)]  # by age in frames

static var _libs: Dictionary = {}


## Every animation of a library, merged from its files. {} when the library does not exist.
static func library(lib: String) -> Dictionary:
	if not _libs.has(lib):
		var out: Dictionary = {}
		var dir := ANIMS_PATH % lib
		var files := Array(DirAccess.get_files_at(dir)) if DirAccess.dir_exists_absolute(dir) else []
		files.sort()
		for f: String in files:
			if f.ends_with(".json"):
				var d: Dictionary = Doll._json("%s/%s" % [dir, f])
				for anim: String in d.anims:
					out[anim] = d.anims[anim]
		_libs[lib] = out
	return _libs[lib]


static func ease_of(kind: String, u: float) -> float:
	match kind:
		"in":
			return u * u
		"out":
			return 1.0 - (1.0 - u) * (1.0 - u)
		"inout":
			return u * u * (3.0 - 2.0 * u)
		"snap":
			return 1.0 - pow(1.0 - u, 4.0)
		"in3":
			return u * u * u
		"hold":
			return 0.0
	return u


## {pose, root, hide} at frame t (may be fractional).
static func sample(anim: Dictionary, t: float) -> Dictionary:
	var keys: Array = anim["keys"]
	var n := float(anim["len"])
	var loop: bool = anim.get("loop", false)
	t = fposmod(t, n) if loop else clampf(t, 0.0, n - 1.0)
	var i := 0
	for k in keys.size():
		if float(keys[k].f) <= t:
			i = k
	var k0: Dictionary = keys[i]
	var k1: Dictionary = k0
	var f1 := float(k0.f)
	if i + 1 < keys.size():
		k1 = keys[i + 1]
		f1 = float(k1.f)
	elif loop:
		k1 = keys[0]
		f1 = n
	var u := 0.0 if is_equal_approx(f1, float(k0.f)) else (t - float(k0.f)) / (f1 - float(k0.f))
	var e := ease_of(k0.get("ease", "linear"), u)
	var p0: Dictionary = k0.get("pose", {})
	var p1: Dictionary = k1.get("pose", {})
	var pose: Dictionary = {}
	for j: String in p0:
		pose[j] = lerpf(float(p0[j]), float(p1.get(j, 0.0)), e)
	for j: String in p1:
		if not p0.has(j):
			pose[j] = lerpf(0.0, float(p1[j]), e)
	var r0: Array = k0.get("root", [0, 0])
	var r1: Array = k1.get("root", [0, 0])
	var root := Vector2(lerpf(r0[0], r1[0], e), lerpf(r0[1], r1[1], e))
	if k0.get("shake", 0):
		root.x += 1.0 if (int(floor(t)) / 2) % 2 == 0 else -1.0
	return {"pose": pose, "root": root, "hide": k0.get("hide", [])}


## World position (y down, origin = the ground under the pelvis) and angle of every bone and hand. A bone with
## "turn" in the rig (a foot) takes its angle from that bone instead of its parent.
static func fk(pose: Dictionary, root := Vector2.ZERO) -> Dictionary:
	var r := Doll.rig()
	var pos: Dictionary = {}
	var ang: Dictionary = {}
	var nodes: Dictionary = {}
	for b: String in r.bones:
		nodes[b] = [r.bones[b].get("parent"), r.bones[b].offset, r.bones[b].get("turn")]
	for h: String in r.hands:
		nodes[h] = [r.hands[h].bone, r.hands[h].offset, null]
	while pos.size() < nodes.size():
		for b: String in nodes:
			var par: Variant = nodes[b][0]
			if pos.has(b) or (par != null and not pos.has(par)):
				continue
			var o := Vector2(nodes[b][1][0], nodes[b][1][1])
			if par == null:
				pos[b] = o + root
				ang[b] = float(pose.get(b, 0.0))
			else:
				pos[b] = (pos[par] as Vector2) + o.rotated(deg_to_rad(ang[par]))
				ang[b] = float(ang[par if nodes[b][2] == null else nodes[b][2]]) + float(pose.get(b, 0.0))
	return {"pos": pos, "ang": ang}


## Two-bone limb: the world turn of each bone so the limb's end reaches target (tools/art/doll.py ik2).
static func ik2(top: Vector2, target: Vector2, v1: Vector2, v2: Vector2, bend: float) -> Vector2:
	var l1 := v1.length()
	var l2 := v2.length()
	var base := (target - top).angle()
	var d := clampf(top.distance_to(target), absf(l1 - l2) + 1e-6, l1 + l2 - 1e-6)
	var a1 := base + bend * acos(clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0))
	var elbow := top + Vector2.from_angle(a1) * l1
	var a2 := (top + Vector2.from_angle(base) * d - elbow).angle()
	return Vector2(rad_to_deg(a1 - v1.angle()), rad_to_deg(a2 - v2.angle()))


static func _weapon_point(part: Dictionary, f: Dictionary, local: Vector2) -> Vector2:
	return (f.pos["main"] as Vector2) + local.rotated(deg_to_rad(float(f.ang["main"]) + float(part.get("rot", 0.0))))


## World point of the weapon's second grip, or null.
static func grip2_world(part: Dictionary, pose: Dictionary, root: Vector2) -> Variant:
	if part.is_empty():
		return null
	var pivot := Vector2(part.pivot[0], part.pivot[1])
	var local: Vector2
	if part.has("grip2"):
		local = Vector2(part.grip2[0] + 0.5, part.grip2[1] + 0.5) - pivot
	elif part.has("tip"):
		local = -5.0 * (Vector2(part.tip[0] + 0.5, part.tip[1] + 0.5) - pivot).normalized()
	else:
		return null
	return _weapon_point(part, fk(pose, root), local)


## The pose with the near arm solved onto the weapon's second grip.
static func two_hand(part: Dictionary, pose: Dictionary, root: Vector2, elbow := 1.0) -> Dictionary:
	var target: Variant = grip2_world(part, pose, root)
	if target == null:
		return pose
	var r := Doll.rig()
	var f := fk(pose, root)
	var o1: Array = r.bones.farm_f.offset
	var o2: Array = r.hands.off.offset
	var w := ik2(f.pos["uarm_f"], target, Vector2(o1[0], o1[1]), Vector2(o2[0], o2[1]), elbow)
	var out := pose.duplicate()
	out["uarm_f"] = w.x - float(f.ang["torso"])
	out["farm_f"] = w.y - w.x
	return out


## sample(), plus the two-hand grip when the anim asks for it.
static func pose_at(part: Dictionary, anim: Dictionary, t: float) -> Dictionary:
	var s := sample(anim, t)
	if anim.get("two_hand", false):
		s.pose = two_hand(part, s.pose, s.root, float(anim.get("elbow", 1)))
	return s


## World points [base, tip] of the weapon's trail edge, or [].
static func weapon_segment(part: Dictionary, pose: Dictionary, root: Vector2) -> Array:
	if not part.has("tip"):
		return []
	var f := fk(pose, root)
	var d := Vector2(part.tip[0] + 0.5, part.tip[1] + 0.5) - Vector2(part.pivot[0], part.pivot[1])
	var tr: Array = part.get("trail", [0.3, 1.0])
	return [_weapon_point(part, f, d * float(tr[0])), _weapon_point(part, f, d * float(tr[1]))]


## Quads of the weapon trail at frame t: the swing over the last 3 frames inside a trail window (+2 of fade).
static func trail_quads(part: Dictionary, anim: Dictionary, t: float) -> Array:
	var out: Array = []
	for win: Array in anim.get("trail", anim.get("active", [])):
		var a := float(win[0])
		var b := float(win[1])
		if t < a or t > b + 2.0:
			continue
		var lo := maxf(a - 1.0, t - 3.0)
		var steps: Array = []
		var s := minf(t, b)
		while s >= lo - 1e-6:
			var smp := sample(anim, s)
			if not (smp.hide as Array).has("main"):
				var seg := weapon_segment(part, smp.pose, smp.root)
				if not seg.is_empty():
					steps.append([t - s, seg])
			s -= 0.25
		for i in steps.size() - 1:
			var s0: Array = steps[i][1]
			var s1: Array = steps[i + 1][1]
			out.append({"points": PackedVector2Array([s0[0], s0[1], s1[1], s1[0]]), "colour": TRAIL_COLOURS[mini(int(steps[i][0]), 2)]})
	return out
