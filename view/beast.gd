class_name Beast
## A spirit animal (view/spirit.gd) whose entry in content/spirits.json names a "gait": instead of drawn mist and pieces it has
## fine grains, a veil and a light that runs through it as it comes and as it goes. Its grains lie in one mesh made before the
## match; the shader moves them (art/shaders/beast.gdshader), so hundreds cost no more than a few. View only.
## Simple light: a third of the grains (half for a see-through one), no veil, no running light.

const SHADER := preload("res://art/shaders/beast.gdshader")
const TICKS := 96  # of its way, as in the shader
const FOES := 7
const AFTER := 20  # ticks its last grains outlive it
const JOINTS := 10  # of the veil

static var stuffs: Dictionary = {}  # a fighter's own colours: his light, then his grains' (content/spirits.json)
static var gaits: Dictionary = {}  # how an animal moves -> what comes off it: [part, share, streak, ahead, down, wild, life from, to, kind]
static var _lock := Mutex.new()  # the title makes grains beside the game
static var _of: Dictionary = {}  # "sheet/picture" -> its parts
static var _made: Dictionary = {}  # "sheet, gait, ... / rich" -> its mesh


## What is drawn of it now, on that canvas item: [the body's mesh, as Spirit.mesh, the grains' mesh].
static func draw(item: RID, mat: ShaderMaterial, s: Dictionary, how: Dictionary, b: Dictionary, foes: Array, rich: bool) -> void:
	var m := mesh(s, how, b, foes, rich)
	var men := PackedVector2Array(foes.slice(0, FOES))
	while men.size() < FOES:
		men.append(Vector2(-99999, -99999))
	var way: PackedVector4Array = b.way
	var t := clampi(int(b.age), 0, TICKS - 1)
	var old := way[maxi(t - 2, 0)]
	var going := Vector2((way[t].x - old.x) * b.side, way[t].y - old.y).rotated(-way[t].z)
	var fast := clampf(going.length() / 6.0, 0.0, 1.0)
	mat.set_shader_parameter("way", way)
	mat.set_shader_parameter("foes", men)
	mat.set_shader_parameter("age", float(b.age))
	mat.set_shader_parameter("side", float(b.side))
	mat.set_shader_parameter("px", s.px)
	mat.set_shader_parameter("full", _full(how, b))
	mat.set_shader_parameter("band", band(how, b.age) if rich else Vector2(-9, 0))
	mat.set_shader_parameter("lead", Vector3(going.normalized().x, going.normalized().y, fast))
	mat.set_shader_parameter("pale", Color(String(stuffs[how.stuff][0])))
	mat.set_shader_parameter("deep", Color(String(stuffs[how.stuff][4])))
	mat.set_shader_parameter("mid", Color(String(stuffs[how.stuff][2])))
	mat.set_shader_parameter("clear", clear(how, b.age))
	mat.set_shader_parameter("ghost", float(how.get("ghost", 0.0)))
	mat.set_shader_parameter("lift", float(how.get("lift", 0.0)))
	mat.set_shader_parameter("solid", 1.0 if how.get("solid", false) else 0.0)
	var box: Array = s.rects[Spirit._pose(how, b.age)]
	mat.set_shader_parameter("broad", maxf(maxf(box[2], box[3]) * s.px / 75.0, 1.0))
	mat.set_shader_parameter("rest", b.get("rest", Vector2.ZERO))
	mat.set_shader_parameter("gone", float(b.get("handed", 999.0)))
	if not b.has("handed") and not m[0].is_empty():
		RenderingServer.canvas_item_add_triangle_array(item, m[0], m[1], m[2], m[3], PackedInt32Array(), PackedFloat32Array(), s.tex.get_rid())
	if b.age < ends(how):
		RenderingServer.canvas_item_add_mesh(item, grains(how, rich).get_rid())


static func _full(how: Dictionary, b: Dictionary) -> float:
	return float(how.get("strength", 1.0)) * float(b.get("left", 1.0))


## A small animal drawn in light (`clear`) shows its whole shape from just before it can hit until it goes.
static func clear(how: Dictionary, age: float) -> float:
	return smoothstep(how.strikes[0] - 4.0, how.strikes[0] - 1.0, age) if how.get("clear", false) else 0.0


static func ends(how: Dictionary) -> float:
	return float(how.go[1]) + AFTER


## Veil, two earlier poses, body: as Spirit.mesh, in the shader's own words.
static func mesh(s: Dictionary, how: Dictionary, b: Dictionary, foes: Array, rich: bool) -> Array:
	var out := [PackedInt32Array(), PackedVector2Array(), PackedColorArray(), PackedVector2Array()]
	_walk(how, b)
	var full := _full(how, b)
	if rich and how.gait != "ranks" and not how.has("ghost"):  # behind men and shields it looks like cloth
		_veil(out, s, how, b, full)
	if how.has("ghost"):  # drawn mist far behind it in place of the veil and a few drawn pieces that come off it, in words of their own for the shader
		if not b.has("bits"):
			b.bits = Spirit._bits(how, hash([b.id, how.sheet]))
		var from: int = out[2].size()
		if rich:
			Spirit._loose(out, s, how, b, foes, full, Spirit.MIST, 1)
		Spirit._loose(out, s, how, b, foes, full, Spirit.PIECE, 1 if rich else 2)
		for k in range(from, out[2].size()):
			out[2][k].b = 0.125
	var apart := 1.6 if how.has("ghost") else 1.0  # its earlier poses are seen through as well: farther back, or they blur its body
	for e: Array in Spirit.EARLIER.slice(0 if rich else 1):
		Spirit._body(out, s, how, b, foes, b.age - e[0] * apart, full * e[1] * (1.1 if how.has("ghost") else 1.0), 1.0, false)
	var n: int = out[2].size()
	Spirit._body(out, s, how, b, foes, b.age, full * maxf(Spirit._whole(how, b.age), 0.85 * clear(how, b.age)), 0.0, false)
	for k in range(n, out[2].size()):
		out[2][k].g = float((k - n) / 2) / Spirit.SLICES
	return out


## Its move is over before its time: it goes at once, from where it is.
static func breaks_up(how: Dictionary, b: Dictionary) -> void:
	var here := Spirit.place(how, b.age)
	b.age = int(how.go[0])
	var then := Spirit.place(how, b.age)
	b.at += Spirit._put(b, Vector2(here.x, here.y)) - Spirit._put(b, Vector2(then.x, then.y))
	b.erase("way")


## Its way so far stays as it was; what is still to come goes with him while it does.
static func _walk(how: Dictionary, b: Dictionary) -> void:
	if b.has("way") and b.way_at == b.at:
		return
	var way: PackedVector4Array = b.get("way", PackedVector4Array())
	var first := clampi(int(b.age), 0, TICKS - 1) if b.has("way") else 0
	way.resize(TICKS)
	for t in range(first, TICKS):
		var p := Spirit.place(how, t)
		var on := Spirit._put(b, Vector2(p.x, p.y))
		way[t] = Vector4(on.x, on.y, deg_to_rad(p.z), 0.0)
	b.way = way
	b.way_at = b.at


## Where the light in it is, from its tail (0) to its head (1), and how strong: once as it comes, once as it goes.
static func band(how: Dictionary, age: float) -> Vector2:
	var leaves: float = how.go[0] - 3.0
	var first: float = lerpf(how.come[0], how.come[1], 0.55)
	var lasts := minf(how.hit - first, 10.0)  # gone before the blow
	if age >= leaves:
		first = leaves
		lasts = 9.0
	elif lasts < 4.0:  # it was there before, or strikes too soon
		return Vector2(-9, 0)
	var u := (age - first) / lasts
	return Vector2(1.2 - 1.4 * u, 1.0) if u >= 0.0 and u < 1.0 else Vector2(-9, 0)


## A soft strip along the way it came, as high as it is, no longer than one and a half times its length.
static func _veil(out: Array, s: Dictionary, how: Dictionary, b: Dictionary, full: float) -> void:
	var box: Array = s.rects[Spirit._pose(how, b.age)]
	var mid: Vector2 = Vector2(box[4] + box[2] / 2.0, box[5] + box[3] / 2.0) * s.px
	var half: Vector2 = Vector2(box[2], box[3]) * s.px * Spirit.ART * 0.42
	var pts: Array[Vector3] = []  # world px, and how far back
	for k in JOINTS:
		var age: float = b.age - k * 2.2
		if age < 0.0 or age > how.go[1] + 14.0:
			continue
		var w: Vector4 = b.way[mini(int(age), TICKS - 1)].lerp(b.way[mini(int(age) + 1, TICKS - 1)], fmod(age, 1.0))
		var turned := mid.rotated(w.z)
		var on := Vector2(w.x, w.y) + Vector2(turned.x * b.side, turned.y) * Spirit.ART
		if pts.is_empty():
			pts.append(Vector3(on.x, on.y, 0))
		else:
			var far := on.distance_to(Vector2(pts[-1].x, pts[-1].y))
			if far > 1.0:
				pts.append(Vector3(on.x, on.y, pts[-1].z + far))
	if pts.size() < 2:
		return
	var total := pts[-1].z
	var most := minf(total, maxf(half.x, half.y) * 3.4)
	var more := Spirit._grid(s)
	var strength: float = full * minf(total / maxf(half.x, half.y), 1.0) * Spirit.there(how, minf(b.age, how.go[0]), 0.5) * clampf(1.0 - (b.age - how.go[0]) / (how.go[1] - how.go[0] + 8.0), 0.0, 1.0)
	for k in pts.size():
		var to := pts[maxi(k - 1, 0)] - pts[maxi(k, 1)]
		var n := Vector2(to.x, to.y).normalized().orthogonal()
		var along := minf(pts[k].z / most, 1.0)
		var wide := (absf(n.x) * half.x + absf(n.y) * half.y) * (1.0 - 0.25 * along)
		var i: int = out[1].size()
		if k > 0:
			out[0].append_array([i - 2, i, i + 1, i - 2, i + 1, i - 1])
		var on := Vector2(pts[k].x, pts[k].y)
		out[1].append_array([on + n * wide, on - n * wide])
		var c := Color(1.0, 0.0, 0.5, strength)
		out[2].append_array([c, c])
		out[3].append_array([Vector2(along * 0.999 + more, 0.0), Vector2(along * 0.999 + more, 1.0)])


## Its grains, made once: where each is let go, when, how fast. Every third for Simple light, every second of a see-through one.
static func grains(how: Dictionary, rich: bool) -> ArrayMesh:
	var key := _key(how, rich)
	_lock.lock()
	var mesh: ArrayMesh = _made.get(key)
	_lock.unlock()
	if mesh == null:
		mesh = _build(how, rich)
		_lock.lock()
		_made[key] = mesh
		_lock.unlock()
	return mesh


static func made(how: Dictionary, rich: bool) -> bool:
	_lock.lock()
	var there: bool = _made.has(_key(how, rich))
	_lock.unlock()
	return there


static func _key(how: Dictionary, rich: bool) -> int:
	return hash([how.sheet, how.gait, how.way, how.poses, how.come, how.go, how.grains, rich])


static func _build(how: Dictionary, rich: bool) -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([how.sheet, how.way])
	var cols: Array = stuffs[how.stuff].slice(1).map(func(c: String) -> Color: return Color(c))
	var parts := {}  # pose -> part -> its points
	for p: Array in how.poses:
		if not parts.has(int(p[1])):
			var pic := "%s/%d" % [how.sheet, p[1]]
			_lock.lock()
			if not _of.has(pic):
				_of[pic] = _parts(how.points[str(int(p[1]))])
			parts[int(p[1])] = _of[pic]
			_lock.unlock()
	var rows: Array = gaits[how.gait]
	var whole: int = how.grains
	var comes: int = int(whole * 0.15) if how.come[1] > 1 else 0
	var goes := int(whole * 0.2)
	var ticks := _busy(how)
	# Tens of thousands of corners: a grain's are filled in one go, not one by one, or the match waits for it.
	var at := PackedVector2Array()
	var hue := PackedColorArray()
	var uvs := PackedVector2Array()
	var own := PackedVector4Array()
	var spots := PackedVector2Array()
	var hues := PackedColorArray()
	var owns := PackedVector4Array()
	var says := {}  # kind and size, streak -> its corners' numbers
	var last := ends(how)
	for k in range(0, whole, 1 if rich else 2 if how.has("ghost") else 3):
		var born: float
		var life: float
		var v: Vector2
		var kind := 0
		var streak := 1
		var spot: Array
		if k < comes:  # it is made of these: they meet its body as it appears, head first
			spot = _any(parts[Spirit._pose(how, how.come[1])].all, dice)
			life = dice.randf_range(7.0, 13.0)
			born = how.come[0] + (how.come[1] - how.come[0]) * (1.1 - 0.7 * spot[2]) - life
			v = Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(9.0, 34.0)
			streak = 1 + dice.randi() % 3
		elif k < comes + goes:  # and it breaks up into these, from its tail on
			spot = _any(parts[Spirit._pose(how, how.go[0])].all, dice)
			born = lerpf(how.go[0], how.go[1], 0.1 + 0.7 * spot[2]) + dice.randf_range(-3.0, 2.0)
			life = dice.randf_range(12.0, 26.0)
			kind = 1 + dice.randi() % 2
			v = Vector2(dice.randf_range(-0.5, 0.7), dice.randf_range(-0.7, 0.2))
			v += Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(0.1, 0.5)
		else:
			var pick := dice.randf()
			var row: Array = rows[-1]
			for r: Array in rows:
				pick -= r[1]
				if pick < 0.0:
					row = r
					break
			born = ticks[dice.randi() % ticks.size()] + dice.randf()
			spot = _any(parts[Spirit._pose(how, born)][row[0]], dice)
			if dice.randf() < 0.5:  # more from its hind half, where nothing hides them
				var other := _any(parts[Spirit._pose(how, born)][row[0]], dice)
				spot = other if other[2] < spot[2] else spot
			life = dice.randf_range(row[6], row[7])
			kind = row[8]
			streak = 1 + dice.randi() % int(row[2])
			v = Vector2(row[3], row[4]) * dice.randf_range(0.4, 1.4) + Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(0.0, row[5])
		life = minf(life, last - born)
		var size := 1 + int(dice.randf() < (0.65 if streak < 3 else 0.35)) + int(dice.randf() < 0.25 and streak < 3)
		if how.has("ghost"):  # fewer, so none of the finest
			size = maxi(size, 2)
		var c: Color = cols[dice.randi() % cols.size()]
		c.a = dice.randf_range(0.8, 1.0)
		var on := Vector2(spot[0], spot[1])
		var what := (kind * 8 + size) * 100 + streak
		if not says.has(what):
			says[what] = PackedVector2Array(range(4 * streak).map(func(q: int) -> Vector2: return Vector2(-1 - q, kind * 8 + size)))
		spots.resize(4 * streak)
		spots.fill(on)
		hues.resize(4 * streak)
		hues.fill(c)
		owns.resize(4 * streak)
		owns.fill(Vector4(born, life, v.x, v.y))
		at.append_array(spots)
		hue.append_array(hues)
		uvs.append_array(says[what])
		own.append_array(owns)
	var idx := PackedInt32Array()
	idx.resize(at.size() / 4 * 6)
	for k in at.size() / 4:
		var n := k * 4
		var i := k * 6
		idx[i] = n
		idx[i + 1] = n + 1
		idx[i + 2] = n + 2
		idx[i + 3] = n
		idx[i + 4] = n + 2
		idx[i + 5] = n + 3
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = at
	all[Mesh.ARRAY_COLOR] = hue
	all[Mesh.ARRAY_TEX_UV] = uvs
	all[Mesh.ARRAY_CUSTOM0] = own.to_byte_array().to_float32_array()
	all[Mesh.ARRAY_INDEX] = idx
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return made


## The ticks at which grains leave it, the ones it runs in more often.
static func _busy(how: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	for t in range(maxi(int(how.come[0]), 0), int(lerpf(how.go[0], how.go[1], 0.5))):
		var a := Spirit.place(how, t)
		var z := Spirit.place(how, t + 1)
		for k in 2 + int(minf(Vector2(z.x - a.x, z.y - a.y).length(), 14.0)):
			out.append(t)
	return out


static func _any(from: Array, dice: RandomNumberGenerator) -> Array:
	var p: Array = from[dice.randi() % from.size()]
	return [p[0] + dice.randf_range(-3.0, 3.0), p[1] + dice.randf_range(-2.0, 2.0), p[2]]


## Of a drawing's points: its back and mane, its feet, its tail, what stands out farthest (wing tips, horns).
static func _parts(all: Array) -> Dictionary:
	var top := INF
	var low := -INF
	var mid := Vector2.ZERO
	for p: Array in all:
		top = minf(top, p[1])
		low = maxf(low, p[1])
		mid += Vector2(p[0], p[1]) / all.size()
	var out := {all = all}
	out.back = all.filter(func(p: Array) -> bool: return not all.any(func(q: Array) -> bool: return absf(q[0] - p[0]) < 7.0 and q[1] < p[1] - 3.0))
	out.feet = all.filter(func(p: Array) -> bool: return p[1] > low - (low - top) * 0.14)
	out.tail = all.filter(func(p: Array) -> bool: return p[2] < 0.22)
	var far := all.duplicate()
	far.sort_custom(func(p: Array, q: Array) -> bool: return mid.distance_squared_to(Vector2(p[0], p[1])) > mid.distance_squared_to(Vector2(q[0], q[1])))
	out.tips = far.slice(0, maxi(4, all.size() / 5))
	for name: String in out:
		if out[name].is_empty():
			out[name] = all
	return out
