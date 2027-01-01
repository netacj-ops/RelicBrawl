class_name Burning
extends RefCounted
## One who burns (the Pirate's rum, Fighter.wet): small tongues of flame that sit on his own outline, drawing by drawing
## (Fighter.hurtboxes), in three see-through layers; each tongue's tip hangs where its foot was a moment ago, so they stream behind him
## as he moves. Fine sparks and embers rise off them, a little smoke, and at the end they grow small and go out one by one. View only,
## its own dice. MoveFx._wet feeds it once a step and draws it, most of it behind him. World px.

const LAYERS := [[1.0, 1.0, Color(0.74, 0.20, 0.08), 0.68], [0.68, 0.8, Color(0.95, 0.52, 0.14), 0.8], [0.38, 0.55, Color(1.0, 0.87, 0.53), 0.95]]  # how wide, how long, its colour, how strong
const SPARK := [Color("ffe9a8"), Color("ffb84a"), Color("ef7424"), Color("b03a18")]
const SMOKE := Color(0.42, 0.38, 0.36)
const TONGUES := 27
const SIMPLE := 9  # on the Simple light: no smoke either
const JOINTS := 6
const WAY := 12  # steps a tongue remembers of its foot
const LAG := 15.0  # its tip hangs back this far at most
const DIES := 40  # the last steps, in which it burns down

var _tongues: Array[Dictionary] = []  # {row, u, turn, left, age, phase, big, front, way, now}
var _bits: Array[Dictionary] = []  # {at, up, life, age, phase, size, far, smoke}
var _dice := RandomNumberGenerator.new()
var _age := 0
var _was := Vector2.INF  # where he stood a step ago


func _init(seed_: int) -> void:
	_dice.seed = seed_


## A step on. `at`: where he stands; `rows`: his body now; `left`: the steps he still burns, 0: what is in the air dies away. False: nothing is left.
func step(at: Vector2, rows: Array[PackedInt32Array], left: int, rich: bool, much := 1.0) -> bool:
	_age += 1
	var went := at - _was if _was != Vector2.INF else Vector2.ZERO
	_was = at
	var power: float = minf(left / float(DIES), 1.0) * minf((_age + 3) / 10.0, 1.0) if not rows.is_empty() else 0.0
	for q in _tongues:
		q.left -= 1
	_tongues = _tongues.filter(func(q: Dictionary) -> bool: return q.left > 0 and power > 0.0)
	var want: int = ceili((TONGUES if rich else SIMPLE) * much * (0.3 + 0.7 * power)) if power > 0.0 else 0
	while _tongues.size() < want:
		_tongues.append(_seat(rows))
	for q in _tongues:
		var foot := _on(rows[q.row % rows.size()], q.u, q.turn, 0.8)
		q.age += 1
		if not q.way.is_empty():  # another drawing: the limb is elsewhere at once, and the whole tongue with it; only his own way bends it
			var jump: Vector2 = foot - q.way[0] - went
			jump -= jump.limit_length(1.5)
			for k in q.way.size():
				q.way[k] += jump
		q.way.push_front(foot)
		if q.way.size() > WAY:
			q.way.pop_back()
		q.now = minf(q.age / 5.0, 1.0) * minf(q.left / 7.0, 1.0) * power
		if _dice.randf() < 0.34 * q.now:
			_let(foot + Vector2(_dice.randfn(0.0, 1.2), -_dice.randf_range(1.0, 6.0) * q.now), _dice.randf_range(0.5, 1.15), _dice.randi_range(8, 20), 1.0, 1.0)
		if _dice.randf() < 0.03 * q.now:
			_let(foot + Vector2(0, -3), _dice.randf_range(0.35, 0.75), _dice.randi_range(26, 50), 1.0 + float(_dice.randf() < 0.35), 3.5)
	if rich and power > 0.0 and _age % 5 == 0:
		var r: PackedInt32Array = rows[_dice.randi() % rows.size()]
		_let(Vector2(r[0] + _dice.randi_range(-4, 4) * Fighter.SUB, mini(r[1], r[3])) / Fighter.SUB + Vector2(0, -10), _dice.randf_range(0.3, 0.5), _dice.randi_range(30, 46), _dice.randf_range(2.5, 4.5), 2.5, true)
	for b in _bits:
		b.age += 1
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.age < b.life)
	return left > 0 or not _bits.is_empty()


## Where a new tongue sits: where nothing of him is over it, so on his shoulders, his back, his head and arms.
func _seat(rows: Array[PackedInt32Array]) -> Dictionary:
	var k := 0
	var u := 0.0
	var turn := 0.0
	var top: int = rows.map(func(r: PackedInt32Array) -> int: return mini(r[1], r[3]) - r[4]).min()
	for n in 8:
		k = _dice.randi() % rows.size()
		u = _dice.randf()
		turn = deg_to_rad(_dice.randf_range(-10.0, 190.0))
		var over := _on(rows[k], u, turn, 1.0) + Vector2(0, -4.5)
		if not rows.any(func(r: PackedInt32Array) -> bool: return over.distance_to(Geometry2D.get_closest_point_to_segment(over, Vector2(r[0], r[1]) / Fighter.SUB, Vector2(r[2], r[3]) / Fighter.SUB)) * Fighter.SUB < r[4]):
			break
	var low: int = rows.map(func(r: PackedInt32Array) -> int: return maxi(r[1], r[3]) + r[4]).max()
	var high: bool = _on(rows[k], u, turn, 1.0).y * Fighter.SUB < lerpf(top, low, 0.35)
	return {row = k, u = u, turn = turn, left = _dice.randi_range(12, 30), age = 0, phase = _dice.randf() * 9.0, big = _dice.randf_range(0.6, 1.25),
		front = _dice.randf() < 0.42 and not high, way = [], now = 0.0}  # none before his face


static func _on(r: PackedInt32Array, u: float, turn: float, out: float) -> Vector2:
	return (Vector2(r[0], r[1]).lerp(Vector2(r[2], r[3]), u) + Vector2(cos(turn), -sin(turn)) * r[4] * out) / Fighter.SUB


func _let(at: Vector2, up: float, life: int, size: float, far: float, smoke := false) -> void:
	_bits.append({at = at, up = up, life = life, age = 0, phase = _dice.randf() * 9.0, size = size, far = far, smoke = smoke})


## How bright he is lit by it now, 0 to 1 (view/lighting.gd): `left` steps to go.
static func glow(left: int, frame: int) -> float:
	return minf(left / float(DIES), 1.0) * (0.82 + 0.12 * sin(frame * 0.43) * sin(frame * 0.19) + 0.06 * sin(frame * 1.1))


## One mesh: the red of every tongue, then the orange, then the pale hearts. `front`: the few before him, and the sparks.
func draw(canvas: Node2D, front: bool) -> void:
	var verts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	if not front:
		for b in _bits:
			if b.smoke:
				_puff(b, verts, cols, idx)
	for l: Array in LAYERS:
		for q in _tongues:
			if q.front == front and q.way.size() > 2:
				_tongue(q, l, 0.55 if front else 1.0, verts, cols, idx)
	if front:
		for b in _bits:
			if not b.smoke:
				var u: float = float(b.age) / b.life
				var c := Color(SPARK[mini(int(u * 4.0), 3)], 1.0 if u < 0.7 else 0.5)
				var at := (Vector2(b.at.x + sin(b.phase + b.age * 0.17) * b.far * u, b.at.y - b.up * b.age) * 2.0).floor() / 2.0
				var s: float = b.size * Effects.ART
				var n := verts.size()
				verts.append_array([at, at + Vector2(s, 0), at + Vector2(s, s), at + Vector2(0, s)])
				cols.append_array([c, c, c, c])
				idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), idx, verts, cols)


## A tongue in one layer: strongest along its middle, clear at both edges.
func _tongue(q: Dictionary, l: Array, strong: float, verts: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array) -> void:
	var now: float = q.now
	var phase: float = q.phase
	var way: Array = q.way
	var keep: float = (way.size() - 1) * minf(1.0, LAG / maxf(way[0].distance_to(way[-1]), 1.0)) * l[1]
	var high: float = (9.0 + 8.5 * q.big) * (0.45 + 0.55 * now) * l[1] * (0.86 + 0.22 * sin(_age * 0.55 + phase * 3.0))
	var half: float = (2.1 + 1.8 * q.big) * (0.5 + 0.5 * now) * l[0]
	var pts := PackedVector2Array()
	for k in JOINTS + 1:
		var f: float = float(k) / JOINTS
		var back: float = f * keep
		var was: Vector2 = way[int(back)].lerp(way[mini(int(back) + 1, way.size() - 1)], fmod(back, 1.0))
		pts.append(was + Vector2((sin(phase + f * 3.4 - _age * 0.42) * 2.5 + sin(phase * 2.0 + f * 6.0 - _age * 0.7)) * f, -high * f))
	var c: Color = l[2]
	var alpha: float = strong * l[3] * pow(now, 0.6)
	for k in JOINTS + 1:
		var f: float = float(k) / JOINTS
		var on := (pts[mini(k + 1, JOINTS)] - pts[maxi(k - 1, 0)]).normalized().orthogonal() * half * minf(1.0, 0.55 + f * 2.2) * pow(1.0 - f, 0.75) * (1.0 + 0.22 * sin(phase * 5.0 + f * 7.0 - _age * 0.8))
		var n := verts.size()
		verts.append_array([pts[k] - on, pts[k], pts[k] + on])
		cols.append_array([Color(c, 0.0), Color(c, alpha * minf(1.0, 0.35 + f * 4.0) * (1.0 - 0.7 * pow(f, 2.2))), Color(c, 0.0)])
		if k > 0:
			idx.append_array([n - 3, n - 2, n + 1, n - 3, n + 1, n, n - 2, n - 1, n + 2, n - 2, n + 2, n + 1])


static func _puff(b: Dictionary, verts: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array) -> void:
	var u: float = float(b.age) / b.life
	var at := Vector2(b.at.x + sin(b.phase + b.age * 0.06) * b.far * u, b.at.y - b.up * b.age)
	var n := verts.size()
	verts.append(at)
	cols.append(Color(SMOKE, 0.17 * sin(PI * (0.1 + 0.9 * u))))
	for k in 8:
		verts.append(at + Vector2.from_angle(k * TAU / 8.0) * b.size * (0.7 + u) * Vector2(1.0, 0.8))
		cols.append(Color(SMOKE, 0.0))
		idx.append_array([n, n + 1 + k, n + 1 + (k + 1) % 8])
