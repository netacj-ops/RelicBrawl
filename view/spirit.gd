class_name Spirit
## A fighter's spirit animal, by its settings in content/spirits.json: six layers from one sheet in one draw call. Back to front:
## large faint mist behind it, one or two earlier poses, the body with light running through its lines, pieces that come off it
## and fade in and out on their way, a few fast motes before it. It gathers out of its own pieces, lines first, and goes from
## the tail. All worked out from its age alone, as MoveFx's grains: a rollback or a freeze needs no memory of it.
## Simple light or less movement: no mist, one earlier pose, half the pieces, no running light. View only.

const ART := Effects.ART
const SLICES := 10  # of a body: it bends, thins out and gives way to the foe slice by slice
const EARLIER := [[10, 0.2], [5, 0.36]]  # poses of so many ticks ago, and their strength
const WAY := 0.65  # what is left of it where it passes behind a foe: his body stays readable
enum {MIST, PIECE, MOTE}


## Its whole mesh at the burst's age: [indices, corners, colours, places in the sheet]. A corner's colour is for the shader
## (art/shaders/spirit.gdshader): r how much of it is there, g where the running light is, b 1 for an earlier pose, a strength.
static func mesh(s: Dictionary, how: Dictionary, b: Dictionary, foes: Array, rich: bool) -> Array:
	var out := [PackedInt32Array(), PackedVector2Array(), PackedColorArray(), PackedVector2Array()]
	if not b.has("bits"):
		b.bits = _bits(how, hash([b.id, how.sheet]))
	var full: float = float(how.get("strength", 1.0)) * float(b.get("left", 1.0))
	if rich:
		_loose(out, s, how, b, foes, full, MIST, 1)
	for e: Array in EARLIER.slice(0 if rich else 1):
		_body(out, s, how, b, foes, b.age - e[0], full * e[1], 1.0, false)
	_body(out, s, how, b, foes, b.age, full * _whole(how, b.age), 0.0, rich)
	_loose(out, s, how, b, foes, full, PIECE, 1 if rich else 2)
	_loose(out, s, how, b, foes, full, MOTE, 1 if rich else 2)
	return out


## Where it is, from the burst's point: art px ahead and down, and its turn in degrees. `way`: [tick, ahead, down, turn], ...
static func place(how: Dictionary, age: float) -> Vector3:
	var way: Array = how.way
	for k in range(1, way.size()):
		if age <= way[k][0]:
			var u := clampf(inverse_lerp(way[k - 1][0], way[k][0], age), 0.0, 1.0)
			return Vector3(way[k - 1][1], way[k - 1][2], way[k - 1][3]).lerp(Vector3(way[k][1], way[k][2], way[k][3]), u)
	return Vector3(way[-1][1], way[-1][2], way[-1][3])


## `strikes`: [first tick, last] in which it can hit: dense then, see-through before and after, so the foe sees what strikes him. One that was there already in his move before (`come` over by tick 1) does not fade again.
static func _whole(how: Dictionary, age: float) -> float:
	if not how.has("strikes"):
		return 1.0
	return lerpf(1.0, 0.45, clampf(maxf(how.strikes[0] - age if how.come[1] > 1 else 0.0, age - how.strikes[1]) / 3.0, 0.0, 1.0))


## How much of it is there, `u` of its length from the tail: it comes head first and goes tail first.
static func there(how: Dictionary, age: float, u: float) -> float:
	var come := clampf(inverse_lerp(how.come[0], how.come[1], age), 0.0, 1.0) * 1.6 - (1.0 - u) * 0.6
	var go := clampf(inverse_lerp(how.go[0], how.go[1], age), 0.0, 1.0) * 1.6 - u * 0.6
	return clampf(minf(come, 1.0 - go), 0.0, 1.0)


## Its drawing at that age: `poses` is [[from tick, picture], ...].
static func _pose(how: Dictionary, age: float) -> int:
	var pic: int = how.poses[0][1]
	for p: Array in how.poses:
		if age >= p[0]:
			pic = p[1]
	return pic


## Less of it behind a foe, softly on both sides of him.
static func _seen(p: Vector2, foes: Array) -> float:
	var out := 1.0
	for f: Vector2 in foes:
		if p.y < f.y + 8.0 and p.y > f.y - 60.0:
			out = minf(out, lerpf(WAY, 1.0, smoothstep(9.0, 20.0, absf(p.x - f.x))))
	return out


static func _body(out: Array, s: Dictionary, how: Dictionary, b: Dictionary, foes: Array, age: float, strength: float, earlier: float, light: bool) -> void:
	if age < how.come[0] or age >= how.go[1]:
		return
	var pic := _pose(how, age)
	if how.has("march"):  # px of a step: it treads as he moves and stands when he stands
		pic += posmod(int(b.at.x) / int(how.march), 2)
	var box: Array = s.rects[pic]
	var at := place(how, age)
	var wave: Array = how.get("wave", [0, 1, 0])  # how far its body sways, art px, over what length, how fast: the head keeps still
	var turn := deg_to_rad(at.z + float(b.get("turn", 0.0)))
	var all: Vector2 = s.tex.get_size()
	var more := _grid(s)
	for j in SLICES + 1:
		var u := float(j) / SLICES
		var x: float = (box[4] + box[2] * u) * s.px
		var sway: float = sin(x / wave[1] + age * wave[2]) * wave[0] * clampf((1.0 - u) * 1.4 - 0.3, 0.0, 1.0)
		var up := _put(b, Vector2(x, box[5] * s.px + sway).rotated(turn) + Vector2(at.x, at.y))
		var low := _put(b, Vector2(x, (box[5] + box[3]) * s.px + sway).rotated(turn) + Vector2(at.x, at.y))
		var c := Color(there(how, age, u), (u * 1.6 + 5.0 - age / 14.0) / 8.0 if light else 0.0, earlier, strength * _seen((up + low) / 2.0, foes))
		var n: int = out[1].size()
		if j > 0:
			out[0].append_array([n - 2, n, n + 1, n - 2, n + 1, n - 1])
		out[1].append_array([up, low])
		out[2].append_array([c, c])
		var tx: float = (box[0] + box[2] * u) / all.x + more
		out[3].append_array([Vector2(tx, box[1] / all.y), Vector2(tx, (box[1] + box[3]) / all.y)])


## MoveFx._grid, and a fourth for sheets cut at the Legionary's pixel.
static func _grid(s: Dictionary) -> float:
	return 6.0 if s.px > 0.47 and s.px < 0.5 else MoveFx._grid(s)


## World px of a place in art px from the burst's point, facing right.
static func _put(b: Dictionary, p: Vector2) -> Vector2:
	return b.at + Vector2(p.x * b.side, p.y) * ART


## Everything loose, once: [kind, tick it is let go, life, from, speed, picture, turn, spin, where its fading begins, whether it flies in].
static func _bits(how: Dictionary, seed_value: int) -> Array:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_value
	var out := []
	var drift := Vector2(how.drift[0], how.drift[1])
	for kind: int in [MIST, PIECE, MOTE]:
		var many := int(how.many[kind])
		var pics: Array = how.pics[kind]
		for k in many:
			var way := float(k) / many
			var born: float
			var comes: bool = kind == PIECE and way < 0.3
			var life := dice.randf_range(16.0, 30.0)
			var spot: Vector3  # on the animal: art px from its point, and how far from its tail
			if kind == MIST:
				born = lerpf(how.come[1], how.go[0], way)
				life = dice.randf_range(26.0, 40.0)
			elif comes:  # these it is made of
				life = dice.randf_range(7.0, 12.0)
			elif kind == PIECE:
				born = lerpf(how.come[1], how.go[0], (way - 0.3) / 0.25)
			else:
				born = how.hit + (dice.randf_range(0.0, 3.0) if k % 2 == 0 else dice.randf_range(-3.0, how.go[0] - how.hit))
				life = dice.randf_range(9.0, 17.0)
			var goes: bool = kind == PIECE and way >= 0.55
			if goes or comes:  # as its edge passes them
				spot = _spot(how, _pose(how, how.go[0] if goes else how.come[1]), dice, kind)
				born = how.go[0] + (how.go[1] - how.go[0]) * (0.15 + 0.6 * spot.z) + dice.randf_range(-2.0, 2.0) if goes else maxf(0.0, how.come[0] + (how.come[1] - how.come[0]) * (1.1 - 0.6 * spot.z) - life)
			else:
				spot = _spot(how, _pose(how, born), dice, kind)
			var at := place(how, born + life if comes else born)
			var from := Vector2(spot.x, spot.y).rotated(deg_to_rad(at.z)) + Vector2(at.x, at.y)
			var v := drift * dice.randf_range(0.3, 1.1) + Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(0.2, 0.9)
			if kind == MIST:
				v *= 0.3
			elif kind == MOTE:
				v = drift.rotated(dice.randf_range(-0.6, 0.6)) * dice.randf_range(2.0, 4.5)
			elif comes:
				v = -drift.normalized().rotated(dice.randf_range(-1.1, 1.1)) * dice.randf_range(16.0, 58.0)  # how far off it begins
			out.append([kind, born, life, from, v, int(pics[0]) + dice.randi() % int(pics[1]), 0.0 if kind == MIST else drift.angle() + dice.randf_range(-0.7, 0.7), dice.randf_range(-0.09, 0.09) if kind == PIECE else 0.0, dice.randf() * TAU, comes])
	return out


## A place on that drawing: mist from its hind half, motes from its front, pieces from all over.
static func _spot(how: Dictionary, pic: int, dice: RandomNumberGenerator, kind: int) -> Vector3:
	var all: Array = how.points[str(pic)]  # by their way from the tail
	var u := dice.randf() * (0.5 if kind == MIST else 1.0)
	if kind == MOTE:
		u = lerpf(0.75, 1.0, u)
	var p: Array = all[int(u * (all.size() - 1))]
	return Vector3(p[0], p[1], p[2])


static func _loose(out: Array, s: Dictionary, how: Dictionary, b: Dictionary, foes: Array, strength: float, kind: int, step: int) -> void:
	var all: Vector2 = s.tex.get_size()
	var more := _grid(s)
	for k in range(0, b.bits.size(), step):
		var bit: Array = b.bits[k]
		var age: float = b.age - bit[1]
		if bit[0] != kind or age < 0.0 or age >= bit[2]:
			continue
		var u: float = age / bit[2]
		var p: Vector2 = bit[3]
		if bit[9]:
			p += (bit[4] as Vector2).rotated((1.0 - u) * 0.9) * (1.0 - u) * (1.0 - u)
		else:
			p += bit[4] * (1.0 - pow(0.93, age)) / 0.07 + Vector2(0.0, sin(age * 0.22 + bit[8]) * 2.0)
		var on := _put(b, p.rotated(deg_to_rad(float(b.get("turn", 0.0)))))
		var c := Color(1.0, 0.0, 0.0, strength * _seen(on, foes))
		if kind == MIST:
			c.a *= 0.55 * sin(PI * minf(u * 1.4, 0.5 + u * 0.5))
		elif bit[9]:
			c.a *= 0.3 + 0.7 * u
		elif kind == PIECE:  # it fades in and out a few times before it is gone
			c.a *= (1.0 - u * u) * (0.55 + 0.45 * cos(age * (0.45 + 0.05 * bit[8]) + bit[8]))
		else:
			c.a *= 1.0 - u * u
		var box: Array = s.rects[bit[5]]
		var half: Vector2 = Vector2(box[2], box[3]) * s.px / 2.0
		var turn: float = bit[6] + bit[7] * age
		var n: int = out[1].size()
		out[0].append_array([n, n + 1, n + 2, n, n + 2, n + 3])
		for q: Vector2 in [-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)]:
			q = q.rotated(turn) * ART
			out[1].append(on + Vector2(q.x * b.side, q.y))
		out[2].append_array([c, c, c, c])
		for q: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2.ONE, Vector2(0, 1)]:
			out[3].append(Vector2((box[0] + box[2] * q.x) / all.x + more, (box[1] + box[3] * q.y) / all.y))
