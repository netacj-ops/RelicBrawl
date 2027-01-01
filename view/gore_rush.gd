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
const KINDS := 9  # of strands, between his halves while he is torn
const WAVES := 1024  # places along a strand its waves are known at
const ROPES := 2  # guts flung out whole
const LINKS := 9  # points along one
const BULGE := 3.4  # drawn px from one stamp of it to the next
const GUT := [[[236, 52, 11, 11], [1, 88, 11, 11], [14, 88, 11, 11], [27, 88, 11, 11]], [[40, 88, 9, 9], [51, 88, 9, 9], [62, 88, 9, 9], [73, 88, 9, 9]]]  # a round slice of one in guts.png, two thicknesses: its rim, its skin, its inside, its wet edge (tools/art/fx/guts.py)
const WHIP := 6.0  # frames a snapped strand takes to run back to its ends

static var _waves := {}  # a strand's `some` -> _waves_of()
var sheets := {}
var few := false
var tint := Color.WHITE  # the map's light on it
var things: Array[Dictionary] = []  # {p, v, z, dz, at, size, turn, spin, half, age, gone, sheds, tex, cell, zoom, flip, drawn: by itself}
var drops: Array[Dictionary] = []  # {p, v, z, dz, age, life, some, fine}
var strands: Array[Dictionary] = []  # {a, b: whose `at` it hangs on, age, snap, some}
var ropes: Array[Dictionary] = []  # {p, o: its points now and before, world px; link, thick, dt, age, rest}
var guts: Texture2D
var _wake := Node2D.new()  # under the pieces
var _coils := Node2D.new()
var _threads := Node2D.new()  # the strands
var _front := Node2D.new()
var _middle := Vector2.ZERO


func _init() -> void:
	for k in KINDS:
		_waves_of(k * 1.7)  # now, not in the burst
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_wake.z_index = Doll.Z_SPAN * 5 - 3
	_front.z_index = Doll.Z_SPAN * 5
	_coils.draw.connect(_draw_ropes)
	_threads.draw.connect(_draw_strands)
	behind(false)
	_wake.draw.connect(_draw_wake)
	_front.draw.connect(_draw_front)
	add_child(_wake)
	add_child(_coils)
	add_child(_threads)
	add_child(_front)


## Ropes and strands behind every fighter, so none lies over the winner's face; or, while he is torn, over them.
func behind(yes: bool) -> void:
	_coils.z_index = Doll.Z_SPAN - 2 if yes else Doll.Z_SPAN * 5 - 1
	_threads.z_index = Doll.Z_SPAN - 1 if yes else Doll.Z_SPAN * 5


func clear() -> void:
	things.clear()
	drops.clear()
	strands.clear()
	ropes.clear()
	_coils.queue_redraw()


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
func _t__shed(t: Dictionary) -> void:
	for k in int(t.sheds):
		var n: int = t.age * 5 + k * 3 + int(t.half.x * 10.0)
		var side: Vector2 = Vector2.from_angle(n * 2.4)
		_drop(t.p + side * t.half.x * 0.5, t.v * (0.35 + 0.1 * (n % 4)) + side * 0.5, t.z, t.dz * (0.3 + 0.12 * (n % 5)), n, n % 2 == 0)


## The same off a piece that stays in the arena, at `at` world px.
func _t_shed(at: Vector2, v: Vector2, half: Vector2, age: int, sheds: int) -> void:
	_shed({p = at - _middle, v = v, z = 1.0, dz = 0.0, half = half, age = age, sheds = sheds})


## One sim frame.
func _t_step(view: Rect2) -> void:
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
	var left: Array[Dictionary] = []
	for d: Dictionary in drops:
		d.age += 1
		var v: Vector2 = d.v
		v.y += 0.22
		d.v = v
		d.p += v
		d.z -= d.dz
		if d.age < d.life and d.z > 0.15:
			left.append(d)
	drops = left
	for s: Dictionary in strands:
		s.age += 1
		if s.age < s.snap and s.a.at.distance_to(s.b.at) > 48.0 + 9.0 * fposmod(s.some, 3.0):
			s.snap = s.age
	strands = strands.filter(func(s: Dictionary) -> bool: return s.age < s.snap + WHIP)


## A gut from `at`: one end flies with `v`, the other lags behind, so it is drawn long, whips round and falls in a heap.
func fling(at: Vector2, v: Vector2, link: float, thick: int, some: int) -> void:
	var p := PackedVector2Array()
	var o := PackedVector2Array()
	for k in LINKS:
		var here: Vector2 = at + Vector2(sin(k * 1.9 + some), cos(k * 2.3 + some)) * 3.0
		p.append(here)
		o.append(here - v * lerpf(1.0, 0.1, k / float(LINKS - 1)) - Vector2.from_angle(k * 2.4 + some) * 2.6)
	ropes.append({p = p, o = o, link = link, thick = thick, dt = 1.0, age = 0.0, rest = false})


## dt of the ropes' fall: they stretch, but not for long, and lie where they come down.
func _t_whip(stage: Stage, dt: float) -> void:
	for r: Dictionary in ropes:
		if r.rest:
			continue
		var p: PackedVector2Array = r.p
		var o: PackedVector2Array = r.o
		var on: float = dt / float(r.dt) * pow(0.982, dt)
		var most := 0.0
		var high := INF
		var link: float = r.link * lerpf(1.0, 0.5, smoothstep(5.0, 30.0, r.age))  # it draws itself together again
		for k in LINKS:
			var v: Vector2 = (p[k] - o[k]) * on + Vector2(0, 0.5 * dt * dt)
			o[k] = p[k]
			p[k] += v
		for _n in 3:
			for k in LINKS - 1:
				var d: Vector2 = p[k + 1] - p[k]
				var long: float = d.length()
				if long > link:
					d *= (1.0 - link / long) * 0.3
					p[k] += d
					p[k + 1] -= d
		for k in LINKS:
			if p[k].y > o[k].y:
				var g: int = stage.landing(int(p[k].x * Fighter.SUB), int((o[k].y - 0.5) * Fighter.SUB), int(p[k].y * Fighter.SUB))
				if g >= 0:
					p[k] = Vector2(lerpf(o[k].x, p[k].x, 0.55), stage.surface_y(g) / float(Fighter.SUB) - 0.4)
					o[k].y = p[k].y
			most = maxf(most, p[k].distance_to(o[k]))
			high = minf(high, p[k].y)
		r.p = p
		r.o = o
		r.dt = dt
		r.age += dt
		r.rest = (r.age > 20.0 and most < 0.12 * dt) or high > stage.blast_bottom / float(Fighter.SUB)  # or it fell past the deck, out of sight
		_coils.queue_redraw()


func _t_place() -> void:
	_wake.queue_redraw()
	_threads.queue_redraw()
	_front.queue_redraw()


func _t__draw_wake() -> void:
	for t: Dictionary in things:
		if t.gone or t.age < 2:
			continue
		for k in range(GHOSTS.size() - 1, -1, -1):
			var z: float = t.z + t.dz * GHOSTS[k]
			_put(_wake, t, _middle + (t.p - t.v * GHOSTS[k]) / z, 1.0 / z, t.turn - t.spin * GHOSTS[k], Color(t.get("tint", tint) * Color(0.95, 0.62, 0.6), 0.34 - 0.1 * k))


func _put(on: Node2D, t: Dictionary, at: Vector2, size: float, turn: float, shade: Color) -> void:
	on.draw_set_transform((at * 2.0).round(), deg_to_rad(snappedf(turn, 15.0)), Vector2(t.flip, 1.0) * float(t.zoom) * size)
	on.draw_texture_rect_region(t.tex, Rect2(-(t.cell.size / 2.0).round(), t.cell.size), t.cell, shade)


## Round slices close together, all of one layer before the next, so it is one gut and not a string of beads; it bulges, never twice alike.
func _t__draw_ropes() -> void:
	for r: Dictionary in ropes:
		var at := stamps(r)
		var big := PackedFloat64Array()
		big.resize(at.size())
		for k in at.size():
			big[k] = 1.0 + 0.24 * sin(k * 0.47 + float(r.link)) + 0.13 * sin(k * 1.31)
		for part in 4:
			var c: Array = GUT[r.thick][part]
			var cell := Rect2(c[0], c[1], c[2], c[3])
			var one: Vector2 = cell.size * Finisher.TEXEL
			for k in range(0, at.size(), 1 + int(part == 3)):
				var size: Vector2 = one * big[k]
				_coils.draw_texture_rect_region(guts, Rect2(at[k] - size / 2.0, size), cell, tint)


## Where rope r's slices are, art px: along a smooth line through its points, in coils that open as it is drawn long.
static func _t_stamps(r: Dictionary) -> PackedVector2Array:
	var p: PackedVector2Array = r.p
	var out := PackedVector2Array()
	for k in LINKS - 1:
		var before: Vector2 = p[maxi(k - 1, 0)]
		var after: Vector2 = p[mini(k + 2, LINKS - 1)]
		var d: Vector2 = p[k + 1] - p[k]
		var coil: Vector2 = d.orthogonal().normalized() * 4.4 * clampf(1.7 - d.length() / float(r.link), 0.3, 1.0)
		var n: int = clampi(ceili((d.length() * 2.0 + coil.length() * 2.4) / Finisher.TEXEL / BULGE), 1, 24)
		for j in n:
			var u: float = k + float(j) / n  # its bends are never two alike, or it is a spring
			out.append((p[k].cubic_interpolate(p[k + 1], before, after, float(j) / n) * 2.0 + coil * (0.55 + 0.45 * sin(u * 1.9 + float(r.link))) * sin(u * 4.1 + 1.6 * sin(u * 1.3))).snappedf(Finisher.TEXEL))
	return out


func _t__draw_front() -> void:
	for fine in [true, false]:  # one kind, then the other: mixed, every change from rectangle to picture was a draw call of its own
		_draw_drops(fine)
	for t: Dictionary in things:
		if not t.gone and not t.drawn:
			_put(_front, t, t.at, t.size, t.turn, t.get("tint", tint))


func _draw_drops(fine: bool) -> void:
	for d: Dictionary in drops:
		if d.fine != fine:
			continue
		var v: Vector2 = (d.v + d.p * d.dz / d.z) / d.z  # as it is seen
		var size: float = minf(1.0 / d.z, DROP_MOST)
		var dry: float = clampf((d.life - d.age) / 5.0, 0.0, 1.0)
		var px: float = Finisher.TEXEL * size
		var at: Vector2 = ((_middle + d.p / d.z) * 2.0).round()
		if d.fine:
			_front.draw_set_transform(at, snappedf(v.angle(), PI / 12.0), Vector2(px, px))
			_front.draw_rect(Rect2(0, 0, clampf(roundf(v.length() * 0.5), 1.0, 3.0), 1 + int(d.some) % 2), Color(REDS[1 + int(d.some) % 3] * tint, dry))
		else:
			var sheet: Dictionary = sheets.gore_drops
			_front.draw_set_transform(at, snappedf(v.angle() + Finisher.LEAN, PI / 12.0), Vector2(px, px))
			_front.draw_texture_rect_region(sheet.tex, Rect2(-sheet.anchor, sheet.cell), Rect2(Vector2(clampi(int(v.length() / 9.0 * 4.0) + int(d.some) % 3 - 1, 0, 2) * sheet.cell.x, 0), sheet.cell), Color(tint, dry))


func _t__draw_strands() -> void:
	var made: Array = ribbons(strands)
	if not made[0].is_empty():
		RenderingServer.canvas_item_add_triangle_array(_threads.get_canvas_item(), Liquid.corners(made[0].size() / 4), made[0], made[1])  # all of them in one draw


## All of these strands as four corners a stretch, and their colours: first every rim, then the dark middles, then the wet along
## the side the light comes from.
func _t_ribbons(of: Array) -> Array:
	var lines: Array = of.map(_line)
	var points := PackedVector2Array()  # as long as it can get, filled by index
	var colours := PackedColorArray()
	var px: float = Finisher.TEXEL
	var most := 0
	for line: Dictionary in lines:  # which way across it is, toward the light: once for all three layers
		var at: PackedVector2Array = line.at
		var across := PackedVector2Array()
		var last: int = at.size() - 1
		across.resize(at.size())
		for q in at.size():
			var side: Vector2 = (at[mini(q + 1, last)] - at[maxi(q - 1, 0)]).orthogonal().normalized()
			across[q] = side if side.dot(Vector2(-0.5, -0.85)) > 0.0 else -side
		line.across = across
		most += maxi(last, 0) * 12
	points.resize(most)
	colours.resize(most)
	var m := 0
	var wet: Color = WET * tint
	for layer in 3:
		var n := 0
		var thin: Color = [REDS[0], REDS[2], REDS[3]][layer] * tint
		var thick: Color = REDS[1] * tint if layer == 1 else thin
		var more: float = px * 0.8 if layer == 0 else 0.0
		var under: float = 0.35 if layer == 2 else -1.0
		for line: Dictionary in lines:
			var at: PackedVector2Array = line.at
			var wide: PackedFloat32Array = line.wide
			var across: PackedVector2Array = line.across
			for k in range(1, at.size()):
				var w: float = wide[k]
				if w < 0.0 or wide[k - 1] < 0.0 or (layer == 2 and w < 1.6 * px):
					continue
				var c: Color = thick if w > 2.0 * px else thin
				n += 1
				if layer == 2 and n % 9 == 4:
					c = wet
				var from: Vector2 = across[k - 1] * (wide[k - 1] / 2.0 + more)
				var to: Vector2 = across[k] * (w / 2.0 + more)
				points[m] = at[k - 1] + from
				points[m + 1] = at[k - 1] + from * under
				points[m + 2] = at[k] + to * under
				points[m + 3] = at[k] + to
				colours[m] = c
				colours[m + 1] = c
				colours[m + 2] = c
				colours[m + 3] = c
				m += 4
	points.resize(m)
	colours.resize(m)
	return [points, colours]


## One strand's way and how wide it is there (under 0: it has parted), art px: in lumps and thin necks, thin in its middle, thinner the
## longer it is drawn. It sags more and more, and drawn far its necks part; snapped in its middle, both ends whip back.
func _t__line(s: Dictionary) -> Dictionary:
	var at := PackedVector2Array()
	var wide := PackedFloat32Array()
	var a: Vector2 = s.a.at * 2.0
	var b: Vector2 = s.b.at * 2.0
	var far: float = a.distance_to(b)
	if far < 4.0:
		return {at = at, wide = wide}
	var thick: float = minf(1.0 + far * 0.06, clampf(330.0 / (far + 40.0), 1.6, 5.0)) * float(s.get("fat", 0.4))
	var since: float = maxf(s.age - s.snap, 0.0)
	var torn: float = 0.5 * clampf(since / WHIP, 0.0, 1.0) + (0.03 if s.age >= s.snap else 0.0)
	var bow: Vector2 = (b - a).orthogonal().normalized() * minf(far * 0.16, 16.0) * float(s.get("side", 1.0 if fposmod(s.some, 2.0) < 1.0 else -1.0))
	var hang: float = minf(far * 0.4, 10.0 + 7.0 * s.age)
	var loose: float = 9.0 * since  # its two free ends fall
	var steps: int = clampi(int((far + 1.2 * (hang + loose)) / 4.0), 6, 44)
	var part: float = lerpf(-1.1, 0.0, clampf((far - 80.0) / 220.0, 0.0, 1.0))  # a neck thinner than this has parted
	var waves: PackedVector4Array = _waves_of(s.some)
	var sway := Vector2.from_angle(s.age * 0.7) * (1.0 + 9.0 * torn)
	for k in steps + 1:
		var u: float = float(k) / steps
		var wave: Vector4 = waves[int(u * WAVES)]
		var mid: float = 4.0 * u * (1.0 - u)
		var to_middle: float = absf(u - 0.5)
		at.append(a.lerp(b, u) + bow * mid + Vector2(wave.y * (1.0 + 0.6 * mid), mid * hang + mid * mid * loose + wave.z * sway.x + wave.w * sway.y))
		if (torn > 0.0 and to_middle < torn) or (wave.x < part and to_middle < 0.44):
			wide.append(-1.0)
		else:
			wide.append(maxf(thick * (0.85 + 0.7 * wave.x) * (0.3 + 1.4 * to_middle) * (2.0 if torn > 0.0 and to_middle < torn + 0.05 else 1.0), Finisher.TEXEL))  # a drop at its free end
	return {at = at, wide = wide}


## Its necks (x), its sideways waves (y) and the sine and cosine of its sway, along it: worked out once for each strand's `some`.
static func _waves_of(some: float) -> PackedVector4Array:
	if not _waves.has(some):
		var out := PackedVector4Array()
		for k in WAVES + 1:
			var u: float = float(k) / WAVES
			out.append(Vector4(0.45 * sin(u * 24.0 + some * 5.0) + 0.35 * sin(u * 55.0 + some * 3.0) + 0.2 * sin(u * 93.0 + some * 7.0), 1.6 * sin(u * 17.0 + some), sin(u * 12.0), cos(u * 12.0)))
		_waves[some] = out
	return _waves[some]


func step(view: Rect2) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_step(view)
	preload("res://view/_probe.gd").add("gore_rush.step", Time.get_ticks_usec() - _t0)


func whip(stage: Stage, dt: float) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_whip(stage, dt)
	preload("res://view/_probe.gd").add("gore_rush.whip", Time.get_ticks_usec() - _t0)


func place() -> void:
	var _t0 := Time.get_ticks_usec()
	_t_place()
	preload("res://view/_probe.gd").add("gore_rush.place", Time.get_ticks_usec() - _t0)


func _draw_wake() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__draw_wake()
	preload("res://view/_probe.gd").add("gore_rush._draw_wake", Time.get_ticks_usec() - _t0)


func _draw_ropes() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__draw_ropes()
	preload("res://view/_probe.gd").add("gore_rush._draw_ropes", Time.get_ticks_usec() - _t0)


func _draw_front() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__draw_front()
	preload("res://view/_probe.gd").add("gore_rush._draw_front", Time.get_ticks_usec() - _t0)


func _draw_strands() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__draw_strands()
	preload("res://view/_probe.gd").add("gore_rush._draw_strands", Time.get_ticks_usec() - _t0)


func ribbons(of: Array) -> Array:
	var _t0 := Time.get_ticks_usec()
	var _r: Array = _t_ribbons(of)
	preload("res://view/_probe.gd").add("gore_rush.ribbons", Time.get_ticks_usec() - _t0)
	return _r


func _line(s: Dictionary) -> Dictionary:
	var _t0 := Time.get_ticks_usec()
	var _r: Dictionary = _t__line(s)
	preload("res://view/_probe.gd").add("gore_rush._line", Time.get_ticks_usec() - _t0)
	return _r


static func stamps(r: Dictionary) -> PackedVector2Array:
	var _t0 := Time.get_ticks_usec()
	var _r: PackedVector2Array = _t_stamps(r)
	preload("res://view/_probe.gd").add("gore_rush.stamps", Time.get_ticks_usec() - _t0)
	return _r


func _shed(t: Dictionary) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__shed(t)
	preload("res://view/_probe.gd").add("gore_rush._shed", Time.get_ticks_usec() - _t0)


func shed(at: Vector2, v: Vector2, half: Vector2, age: int, sheds: int) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_shed(at, v, half, age, sheds)
	preload("res://view/_probe.gd").add("gore_rush.shed", Time.get_ticks_usec() - _t0)
