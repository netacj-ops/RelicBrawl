class_name Liquid
extends Node2D
## The blood of a finishing blow (view/finisher.gd) as a liquid: points that fly and fall, linked into ribbons, and ribbons side by
## side into sheets. Drawn long they thin out, sheets tear into ribbons, ribbons break into drops. All of it is one draw. View only.

const MOST := 600  # points in the air at once; FEW with little blood or while others fight on
const FEW := 200
const LIFE := 80.0
const MIST := 0.5  # art px: a point this thin is spray, soon gone
const TENSION := 0.018  # how linked points draw together
const REST := 3.0  # world px: links longer than this are drawn thinner than their points
const THIN := Color(1, 1, 1, 0.86)  # a sheet, between its ribbons

static var _order := PackedInt32Array()  # the corners of every quad there may be
var few := false
var tint := Color.WHITE
var loose: Array = []  # single drops of somebody else's, drawn with these: [at, v, how thick, art px down]
var p := PackedVector2Array()  # world px. A point is never taken out before all are gone, so links stay true
var v := PackedVector2Array()
var r := PackedFloat32Array()  # half its width, art px; 0: gone
var age := PackedFloat32Array()
var off := PackedFloat32Array()  # art px before the floor's line, where it comes down
var up := PackedInt32Array()  # the one before it in its ribbon, -1: none,
var down := PackedInt32Array()  # the one after it,
var beside := PackedInt32Array()  # and the one next to it in its sheet
var again := PackedByteArray()  # thrown up by a splash: it makes none
var alive := 0
var _first := 0  # all before it are gone


func _init() -> void:
	_draws_with(MOST * 6)


static func _draws_with(quads: int) -> void:
	for k in range(_order.size() / 6 * 4, quads * 4, 4):
		_order.append_array(PackedInt32Array([k, k + 1, k + 2, k, k + 2, k + 3]))


func clear() -> void:
	p.clear()
	v.clear()
	r.clear()
	age.clear()
	off.clear()
	up.clear()
	down.clear()
	beside.clear()
	again.clear()
	loose = []
	alive = 0
	_first = 0
	queue_redraw()


## A new point, behind `after` in its ribbon and next to `by`; its number, or -1 when there are enough.
func add(at: Vector2, with: Vector2, thick: float, after := -1, by := -1, deep := 0.0, splashed := false) -> int:
	if alive >= (FEW if few else MOST):
		return -1
	var i: int = p.size()
	if after >= 0 and (r[after] <= 0.0 or down[after] >= 0):
		after = -1
	p.append(at)
	v.append(with)
	r.append(thick)
	age.append(0.0)
	off.append(deep)
	up.append(after)
	down.append(-1)
	beside.append(by)
	again.append(int(splashed))
	if after >= 0:
		down[after] = i
	alive += 1
	return i


## A gush from `at`: `lines` ribbons of `long` points in a fan, its front the fastest, so it is drawn out as it flies.
func gush(at: Vector2, way: Vector2, fast: float, fan: float, lines: int, long: int, thick: float, some: float, deep := 0.0) -> void:
	var last := PackedInt32Array()
	last.resize(lines)
	last.fill(-1)
	for j in long:
		var u: float = float(j) / maxi(long - 1, 1)
		var next := -1
		for i in lines:
			var across: float = float(i) / (lines - 1) - 0.5 if lines > 1 else 0.0
			var one: float = fposmod(some * 0.37 + i * 0.618, 1.0)
			var to: Vector2 = way.rotated(across * fan + 0.16 * sin(j * 0.8 + some + i * 2.1))
			var speed: float = fast * lerpf(1.0, 0.18, u) * (0.75 + 0.4 * one) + 0.5 * sin(j * 2.3 + i)
			next = add(at + to * 3.0 * (1.0 - u) + to.orthogonal() * across * 4.0, to * speed, thick * (0.55 + 0.65 * fposmod(one + j * 0.382, 1.0)) * (1.0 - 0.45 * absf(across)), last[i], next if i > 0 else -1, deep)
			last[i] = next


## dt of its flight; what came down: [at, v, how thick, art px down, whether a splash threw it, its number].
func step(stage: Stage, dt: float) -> Array:
	var landed: Array = []
	var top: float = stage.floor_y / float(Fighter.SUB)
	for q: Vector3i in stage.platforms:
		top = minf(top, q.z / float(Fighter.SUB))
	for i in range(_first, p.size()):
		var thick: float = r[i]
		if thick <= 0.0:
			continue
		age[i] += dt
		var with: Vector2 = v[i]
		with /= 1.0 + (0.004 + 0.012 / (thick + 0.5)) * with.length() * dt
		with.y += Finisher.GRAVITY * dt * (0.4 if thick < MIST else 1.0)
		var u: int = up[i]
		if u >= 0:
			var to: Vector2 = p[u] - p[i]
			if r[u] <= 0.0 or to.length() > (5.0 + 4.5 * thick) * (0.6 + 0.8 * fposmod(i * 0.618, 1.0)):
				down[u] = -1
				up[i] = -1
			else:
				with += to * TENSION * dt
				v[u] -= to * TENSION * dt
		var by: int = beside[i]
		if by >= 0 and (r[by] <= 0.0 or p[by].distance_to(p[i]) > 7.0 + 9.0 * fposmod(i * 0.382, 1.0)):
			beside[i] = -1
		v[i] = with
		var was: Vector2 = p[i]
		p[i] = was + with * dt
		if age[i] > (7.0 + i % 6 if thick < MIST else LIFE):
			_lose(i)
		elif with.y > 0.0 and p[i].y >= top:
			var g: int = stage.landing(int(p[i].x * Fighter.SUB), int(was.y * Fighter.SUB), int(p[i].y * Fighter.SUB))
			if g >= 0:
				landed.append([Vector2(p[i].x, stage.surface_y(g) / float(Fighter.SUB)), with, thick, off[i], again[i] == 1, i])
				_lose(i)
	while _first < p.size() and r[_first] <= 0.0:
		_first += 1
	if alive == 0 and not p.is_empty():
		clear()
	return landed


func _lose(i: int) -> void:
	r[i] = 0.0
	alive -= 1
	if up[i] >= 0:
		down[up[i]] = -1
	if down[i] >= 0:
		up[down[i]] = -1


func _draw() -> void:
	var made: Array = mesh()
	if not made[0].is_empty():
		_draws_with(made[0].size() / 4)
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _order.slice(0, made[0].size() / 4 * 6), made[0], made[1])


## All of it, four corners a piece, art px, and their colours: the dark rims, the sheets, the blood, the wet light along its upper side.
func mesh() -> Array:
	var rim := PackedVector2Array()
	var sheet := PackedVector2Array()
	var body := PackedVector2Array()
	var bright := PackedVector2Array()
	var px: float = Finisher.TEXEL
	var n: int = p.size()
	var at := PackedVector2Array()
	var side := PackedVector2Array()  # from a point's middle to its edge
	at.resize(n)
	side.resize(n)
	for i in range(_first, n):
		var thick: float = r[i]
		if thick <= 0.0:
			continue
		var here: Vector2 = p[i] * 2.0 + Vector2(0, off[i] * minf(age[i] / 20.0, 1.0))
		at[i] = here
		var u: int = up[i]
		var d: int = down[i]
		if u < 0 and d < 0:
			_one(here, v[i], thick, rim, body, bright)
			continue
		var ahead: Vector2 = p[u] if u >= 0 else p[i]
		var behind: Vector2 = p[d] if d >= 0 else p[i]
		var along: Vector2 = ahead - behind
		var drawn: float = along.length() / (2.0 if u >= 0 and d >= 0 else 1.0)
		var half: float = maxf(thick * clampf(sqrt(REST / (drawn + 0.5)), 0.3, 1.0), px * 0.6)
		var out: Vector2 = along.orthogonal().normalized()
		if out.y > 0.0 or (out.y == 0.0 and out.x > 0.0):
			out = -out  # the upper side
		if u < 0:  # its front is a drop already
			_one(here, v[i], half * 1.35, rim, body, bright)
		side[i] = out * (half * 0.35 if d < 0 else half)
		if u < 0:
			continue
		var to: Vector2 = at[u]
		var a: Vector2 = side[i]
		var b: Vector2 = side[u]
		if a.dot(b) < 0.0:  # it bends over: no twist
			b = -b
		var ea: Vector2 = a + out * px * 0.8
		var eb: Vector2 = b + b.normalized() * px * 0.8
		rim.append_array(PackedVector2Array([here + ea, here - ea, to - eb, to + eb]))
		body.append_array(PackedVector2Array([here + a, here - a, to - b, to + b]))
		if half > 1.5 * px and i % 5 != 2:
			bright.append_array(PackedVector2Array([here + a * 0.8, here + a * 0.25, to + b * 0.25, to + b * 0.8]))
		var by: int = beside[i]
		if by >= 0 and up[by] >= 0 and r[by] > 0.0 and by < i:
			sheet.append_array(PackedVector2Array([here, at[by], at[up[by]], to]))
	for one: Array in loose:
		_one(one[0] * 2.0 + Vector2(0, one[3]), one[1], one[2], rim, body, bright)
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	for layer: Array in [[rim, GoreRush.REDS[0]], [sheet, GoreRush.REDS[1] * THIN], [body, GoreRush.REDS[2]], [bright, GoreRush.REDS[3].lerp(GoreRush.WET, 0.22)]]:
		points.append_array(layer[0])
		var c := PackedColorArray()
		c.resize(layer[0].size())
		c.fill(layer[1] * tint)
		colours.append_array(c)
	return [points, colours]


## A drop: round in front, its tail the longer the faster it is, never a rod.
func _one(here: Vector2, with: Vector2, thick: float, rim: PackedVector2Array, body: PackedVector2Array, bright: PackedVector2Array) -> void:
	var fast: float = with.length()
	var way: Vector2 = with / fast if fast > 0.01 else Vector2.DOWN
	var out: Vector2 = way.orthogonal() * thick
	var tail: Vector2 = way * (thick + minf(fast * 0.8, thick * 3.4))
	if thick >= 0.8:
		var wide: float = 1.0 + Finisher.TEXEL / thick
		rim.append_array(PackedVector2Array([here - tail * wide, here + out * wide, here + way * thick * 1.2 * wide, here - out * wide]))
	body.append_array(PackedVector2Array([here - tail, here + out, here + way * thick * 1.2, here - out]))
	if thick > 1.5:
		var lit: Vector2 = here + Vector2(-0.3, -0.35) * thick
		var s: float = thick * 0.28
		bright.append_array(PackedVector2Array([lit + Vector2(-s, 0), lit + Vector2(0, -s), lit + Vector2(s, 0), lit + Vector2(0, s)]))
