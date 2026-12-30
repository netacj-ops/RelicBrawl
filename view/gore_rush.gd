class_name GoreRush
extends Node2D
## What a finishing blow (view/finisher.gd) throws at the camera, with real depth: a thing is at `p` (world px from the
## picture's middle) and `z` away, 1 on the stage; it is seen at p / z, 1 / z as big, and both change evenly, so it creeps,
## then rushes past over an edge. By the frame, never by the slow beat. With them the blood torn off in the air, and the strands
## between the parts that snap. Nothing sticks to the picture. View only.

const PAST := 0.07  # nearer than this it is behind us
const MOST := 90  # drops in the air at once; FEW while others fight on, or with little blood
const FEW := 24
const DROP_MOST := 3.0  # no drop is seen bigger than this many times itself: none becomes a blot
const GHOSTS: Array[float] = [0.45, 0.9, 1.4]  # frames back, each fainter
const REDS: Array[Color] = [Color8(44, 2, 6), Color8(74, 3, 9), Color8(106, 6, 13), Color8(134, 16, 20)]
const WET := Color8(214, 148, 138)
const WHIP := 6.0  # frames a snapped strand takes to run back to its ends

var sheets := {}
var few := false
var tint := Color.WHITE  # the map's light on it
var things: Array[Dictionary] = []  # {p, v, z, dz, at, size, turn, spin, half, age, gone, sheds, tex, cell, zoom, flip, drawn: by itself}
var drops: Array[Dictionary] = []  # {p, v, z, dz, age, life, some, fine}
var strands: Array[Dictionary] = []  # {a, b: whose `at` it hangs on, age, snap, some}
var _wake := Node2D.new()  # under the pieces
var _front := Node2D.new()
var _middle := Vector2.ZERO


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_wake.z_index = Doll.Z_SPAN * 5 - 3
	_front.z_index = Doll.Z_SPAN * 5
	_wake.draw.connect(_draw_wake)
	_front.draw.connect(_draw_front)
	add_child(_wake)
	add_child(_front)


func clear() -> void:
	things.clear()
	drops.clear()
	strands.clear()


## `one` starts at `at` (world px) and is past the edge of `view`, toward `out`, after `frames`, then `last` times as big.
func throw(one: Dictionary, at: Vector2, out: Vector2, frames: float, last: float, view: Rect2) -> void:
	_middle = view.get_center()
	var edge: float = minf(view.size.x / 2.0 / maxf(absf(out.x), 0.001), view.size.y / 2.0 / maxf(absf(out.y), 0.001))
	var p: Vector2 = at - _middle
	one.merge({p = p, v = (out * (edge + one.half.length() * last) / last - p) / frames, z = 1.0, dz = (1.0 - 1.0 / last) / frames,
		at = at, size = 1.0, age = 0, gone = false}, true)
	things.append(one)


## The most a piece `half` as big may grow to: whole in the picture it would cover under a third.
static func most(half: Vector2, view: Rect2, want: float) -> float:
	return minf(want, sqrt(0.3 * view.get_area() / (4.0 * half.x * half.y)))


## The burst itself: `n` drops from `at`, most along the blow, some of them `at_us`.
func burst(at: Vector2, along: Vector2, n: int, hard: float, dice: RandomNumberGenerator, at_us := true) -> void:
	for k in n:
		var v: Vector2 = Vector2.from_angle(dice.randf_range(-PI, PI)) * dice.randf_range(0.6, 5.5) + along * dice.randf_range(0.0, 5.0)
		_drop(at - _middle, v * hard, 1.0, dice.randf_range(0.0, 0.055) * float(at_us), k, k % 3 != 0)


func _drop(p: Vector2, v: Vector2, z: float, dz: float, some: int, fine: bool) -> void:
	if drops.size() < (FEW if few else MOST):
		drops.append({p = p, v = v, z = z, dz = dz, age = 0, life = 12 + some * 7 % 9, some = some, fine = fine})


## Blood torn off behind a piece, and slower.
func _shed(t: Dictionary) -> void:
	for k in int(t.sheds):
		var n: int = t.age * 5 + k * 3 + int(t.half.x * 10.0)
		var side: Vector2 = Vector2.from_angle(n * 2.4)
		_drop(t.p + side * t.half.x * 0.5, t.v * (0.35 + 0.1 * (n % 4)) + side * 0.5, t.z, t.dz * (0.3 + 0.12 * (n % 5)), n, n % 2 == 0)


## The same off a piece that stays in the arena, at `at` world px.
func shed(at: Vector2, v: Vector2, half: Vector2, age: int, sheds: int) -> void:
	_shed({p = at - _middle, v = v, z = 1.0, dz = 0.0, half = half, age = age, sheds = sheds})


## One sim frame.
func step(view: Rect2) -> void:
	_middle = view.get_center()
	for t: Dictionary in things:
		if t.gone:
			continue
		t.age += 1
		t.p += t.v
		t.z -= t.dz
		t.turn += t.spin
		if t.z > PAST:
			t.size = 1.0 / t.z
			t.at = _middle + t.p / t.z
		t.gone = t.z <= PAST or not view.grow(t.half.length() * t.size).has_point(t.at)
		if not t.gone:
			_shed(t)
	for d: Dictionary in drops:
		d.age += 1
		d.v.y += 0.22
		d.p += d.v
		d.z -= d.dz
	drops = drops.filter(func(d: Dictionary) -> bool: return d.age < d.life and d.z > 0.15)
	for s: Dictionary in strands:
		s.age += 1
		if s.age < s.snap and s.a.at.distance_to(s.b.at) > 48.0 + 9.0 * fposmod(s.some, 3.0):
			s.snap = s.age
	strands = strands.filter(func(s: Dictionary) -> bool: return s.age < s.snap + WHIP)


func place() -> void:
	_wake.queue_redraw()
	_front.queue_redraw()


func _draw_wake() -> void:
	for t: Dictionary in things:
		if t.gone or t.age < 2:
			continue
		for k in range(GHOSTS.size() - 1, -1, -1):
			var z: float = t.z + t.dz * GHOSTS[k]
			_put(_wake, t, _middle + (t.p - t.v * GHOSTS[k]) / z, 1.0 / z, t.turn - t.spin * GHOSTS[k], Color(t.get("tint", tint) * Color(0.95, 0.62, 0.6), 0.34 - 0.1 * k))


func _put(on: Node2D, t: Dictionary, at: Vector2, size: float, turn: float, shade: Color) -> void:
	on.draw_set_transform((at * 2.0).round(), deg_to_rad(snappedf(turn, 15.0)), Vector2(t.flip, 1.0) * float(t.zoom) * size)
	on.draw_texture_rect_region(t.tex, Rect2(-(t.cell.size / 2.0).round(), t.cell.size), t.cell, shade)


func _draw_front() -> void:
	_front.draw_set_transform(Vector2.ZERO)
	for s: Dictionary in strands:
		_draw_strand(s)
	for d: Dictionary in drops:
		var v: Vector2 = (d.v + d.p * d.dz / d.z) / d.z  # as it is seen
		var size: float = minf(1.0 / d.z, DROP_MOST)
		var dry: float = clampf((d.life - d.age) / 5.0, 0.0, 1.0)
		var px: float = Finisher.TEXEL * size
		var at: Vector2 = ((_middle + d.p / d.z) * 2.0).round()
		if d.fine:
			_front.draw_set_transform(at, snappedf(v.angle(), PI / 12.0), Vector2(px, px))
			_front.draw_rect(Rect2(0, 0, clampf(roundf(v.length() * 0.5), 1.0, 7.0), 1 + int(d.some) % 2), Color(REDS[1 + int(d.some) % 3] * tint, dry))
		else:
			var sheet: Dictionary = sheets.gore_drops
			_front.draw_set_transform(at, snappedf(v.angle() + Finisher.LEAN, PI / 12.0), Vector2(px, px))
			_front.draw_texture_rect_region(sheet.tex, Rect2(-sheet.anchor, sheet.cell), Rect2(Vector2(clampi(int(v.length() / 9.0 * 4.0) + int(d.some) % 3 - 1, 0, 4) * sheet.cell.x, 0), sheet.cell), Color(tint, dry))
	for t: Dictionary in things:
		if not t.gone and not t.drawn:
			_put(_front, t, t.at, t.size, t.turn, t.get("tint", tint))


## Dark, in lumps and thin necks, thinner the longer it is drawn. It hangs lower and lower, and drawn far its necks part: long
## drops are left between the ends; snapped in its middle, both ends whip back.
func _draw_strand(s: Dictionary) -> void:
	var a: Vector2 = s.a.at * 2.0
	var b: Vector2 = s.b.at * 2.0
	var far: float = a.distance_to(b)
	if far < 4.0:
		return
	var px: float = Finisher.TEXEL
	var thick: float = clampf(330.0 / (far + 40.0), 1.6, 5.0) / px  # drawn px
	var torn: float = 0.5 * clampf((s.age - s.snap) / WHIP, 0.0, 1.0) + (0.03 if s.age >= s.snap else 0.0)
	var bow: Vector2 = (b - a).orthogonal().normalized() * minf(far * 0.16, 16.0) * (1.0 if fposmod(s.some, 2.0) < 1.0 else -1.0)
	var hang: float = minf(far * 0.4, 10.0 + 7.0 * s.age)
	var loose: float = 9.0 * maxf(s.age - s.snap, 0.0)  # its two free ends fall
	var steps: int = clampi(int((far + 1.6 * (hang + loose)) / px), 8, 420)  # no gaps but the parted necks
	var part: float = lerpf(-1.1, 0.3, clampf((far - 50.0) / 200.0, 0.0, 1.0))  # a neck thinner than this has parted
	var beads: Array = []  # [where, how wide, how far along]
	for k in steps + 1:
		var u: float = float(k) / steps
		if torn > 0.0 and absf(u - 0.5) < torn:
			continue
		var neck: float = 0.45 * sin(u * 24.0 + s.some * 5.0) + 0.35 * sin(u * 55.0 + s.some * 3.0) + 0.2 * sin(u * 93.0 + s.some * 7.0)
		if neck < part and absf(u - 0.5) < 0.44:
			continue
		var mid: float = 4.0 * u * (1.0 - u)
		var wide: float = maxf(roundf(thick * (0.85 + 0.9 * neck) * (0.7 + 0.6 * absf(u - 0.5)) * (1.0 - 1.2 * torn)), 1.0)
		var at: Vector2 = a.lerp(b, u) + bow * mid + Vector2(sin(u * 17.0 + s.some) * 1.6, mid * hang + mid * mid * loose + sin(u * 12.0 + s.age * 0.7) * (1.0 + 5.0 * torn))
		at = at.snappedf(px) - Vector2.ONE * px * wide / 2.0
		beads.append([at, wide, u])
		_front.draw_rect(Rect2(at - Vector2.ONE * px, Vector2.ONE * px * (wide + 2.0)), REDS[0] * tint)  # its dark rim first
	for k in beads.size():
		var at: Vector2 = beads[k][0]
		_front.draw_rect(Rect2(at, Vector2.ONE * px * beads[k][1]), REDS[1 if sin(beads[k][2] * 15.0 + s.some * 4.0) < -0.2 else 2] * tint)
		if beads[k][1] > 3.0:  # wet along its upper side, where it is thick
			_front.draw_rect(Rect2(at + Vector2.ONE * px, Vector2.ONE * px), (WET if k % 17 == 5 else REDS[3]) * tint)
