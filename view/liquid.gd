class_name Liquid
extends Node2D
## The blood of a finishing blow (view/finisher.gd) as a liquid: points that fly and fall, linked into ribbons, and ribbons side by
## side into sheets. Drawn long they thin out, sheets tear into ribbons, ribbons break into drops. It is added up in one
## picture in one draw, and seen by art/shaders/liquid.gdshader. View only.

const MOST := 600  # points in the air at once; FEW with little blood or while others fight on
const FEW := 200
const LIFE := 80.0
const MIST := 0.5  # art px: a point this thin is spray, soon gone
const TENSION := 0.045  # how linked points draw together
const REST := 4.0  # world px: links longer than this are drawn thinner than their points
const PIXEL := 0.6648  # art px a pixel of it is: one and a half of the fighters', as the shockwave's
const FIELD := Vector2i(1536, 896)  # of these pixels
const SOFT := 1.85  # a drop fades out this much farther than it is seen (art/shaders/liquid.gdshader)
const STRONG := Color(0.6, 0, 0)
const TAIL := Color(0.38, 0, 0)
const FULL: PackedColorArray = [STRONG, STRONG, STRONG, STRONG, STRONG, STRONG, STRONG, STRONG]
const ACROSS: PackedVector2Array = [Vector2(0.5, 0), Vector2(0.5, 1), Vector2(0.5, 1), Vector2(0.5, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(0.5, 1), Vector2(0.5, 0)]
const DROP: PackedColorArray = [STRONG, STRONG, STRONG, STRONG]  # a drop's,
const DROP_IN: PackedVector2Array = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
const TAILED: PackedColorArray = [STRONG, STRONG, STRONG, STRONG, TAIL, TAIL, TAIL, TAIL]  # and one with its tail
const TAILED_IN: PackedVector2Array = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(0.5, 1), Vector2(0.5, 0)]
const MIDDLE: PackedVector2Array = [Vector2(0.5, 0.5), Vector2(0.5, 0.5), Vector2(0.5, 0.5), Vector2(0.5, 0.5)]

static var _drop: ImageTexture  # a soft round one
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
var _field: SubViewport  # open(): the match's own only
var _brush: Node2D
var _seen: Node2D
var _of: Array = []  # all the liquids there are
var _px := PIXEL
var _from := Vector2.ZERO


func _init() -> void:
	_draws_with(MOST * 6)


static func _draws_with(quads: int) -> void:
	for k in range(_order.size() / 6 * 4, quads * 4, 4):
		_order.append_array(PackedInt32Array([k, k + 1, k + 2, k, k + 2, k + 3]))


## The corners of the triangles of so many quads.
static func corners(quads: int) -> PackedInt32Array:
	_draws_with(quads)
	return _order.slice(0, quads * 6)


func _t_clear() -> void:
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


## A new point (thicker than MIST if it is to be linked), behind `after` in its ribbon and next to `by`; its number, or -1 when there are enough.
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
func _t_gush(at: Vector2, way: Vector2, fast: float, fan: float, lines: int, long: int, thick: float, some: float, deep := 0.0) -> void:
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
			var speed: float = fast * lerpf(1.0, 0.3, u) * (0.75 + 0.4 * one) + 0.5 * sin(j * 2.3 + i)
			next = add(at + to * 3.0 * (1.0 - u) + to.orthogonal() * across * 4.0, to * speed + Vector2.from_angle(j * 2.4 + i * 1.3 + some) * 0.7, thick * (0.55 + 0.65 * fposmod(one + j * 0.382, 1.0)) * (1.0 - 0.45 * absf(across)), last[i], next if i > 0 else -1, deep)
			last[i] = next


## dt of its flight; what came down: [at, v, how thick, art px down, whether a splash threw it, its number].
func _t_step(stage: Stage, dt: float) -> Array:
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
			var most: float = minf(0.8 + 4.6 * thick, 15.0 if down[i] >= 0 or up[u] >= 0 else 6.0)  # two alone have nothing to bend them: a rod
			if r[u] <= 0.0 or to.length() > most * (0.6 + 0.8 * fposmod(i * 0.618, 1.0)):
				down[u] = -1
				up[i] = -1
			else:
				with += to * TENSION * dt
				v[u] -= to * TENSION * dt
		var by: int = beside[i]
		if by >= 0 and (r[by] <= 0.0 or p[by].distance_to(p[i]) > 10.0 + 12.0 * fposmod(i * 0.382, 1.0)):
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


## The spray, each a pixel or two; the rest is in show_all()'s picture.
func _t__draw() -> void:
	var points := PackedVector2Array()
	for i in range(_first, p.size()):
		if r[i] > 0.0 and r[i] < MIST:
			var here: Vector2 = (p[i] * 2.0).snappedf(Finisher.TEXEL)
			var wide: float = Finisher.TEXEL * (1 + i % 2)
			points.append_array(PackedVector2Array([here, here + Vector2(wide, 0), here + Vector2(wide, wide), here + Vector2(0, wide)]))
	if not points.is_empty():
		var colours := PackedColorArray()
		colours.resize(points.size())
		colours.fill(GoreRush.REDS[2] * tint)
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), corners(points.size() / 4), points, colours)


## The picture it is added up in, there before the first blow; once for a match.
func open() -> void:
	_field = SubViewport.new()
	_field.size = FIELD
	_field.transparent_bg = true
	_field.disable_3d = true
	_field.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_brush = Node2D.new()
	_brush.material = CanvasItemMaterial.new()
	(_brush.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_brush.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_brush.draw.connect(_paint)
	_field.add_child(_brush)
	add_child(_field)
	var look := ShaderMaterial.new()
	look.shader = preload("res://art/shaders/liquid.gdshader")
	for one: Array in [["rim", GoreRush.REDS[0]], ["deep", GoreRush.REDS[1]], ["blood", GoreRush.REDS[2]], ["lit", GoreRush.REDS[3]], ["glint", GoreRush.REDS[3].lerp(GoreRush.WET, 0.6)]]:
		look.set_shader_parameter(one[0], Vector3(one[1].r, one[1].g, one[1].b))
	_seen = Node2D.new()
	_seen.material = look
	_seen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_seen.draw.connect(_show)
	add_child(_seen)
	if _drop == null:
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				var d: float = minf(Vector2(x - 15.5, y - 15.5).length() / 15.5, 1.0)
				img.set_pixel(x, y, Color(pow(1.0 - d * d, 2.0), 0, 0, 1))
		_drop = ImageTexture.create_from_image(img)


## Every step: `of`, all the liquids there are, in `view` (world px). They are added up in _paint(), once a drawn picture.
func _t_show_all(of: Array, view: Rect2) -> void:
	_of = of.filter(func(one: Liquid) -> bool: return one.alive > 0 or not one.loose.is_empty())
	_seen.visible = not _of.is_empty()
	if not _seen.is_visible_in_tree():  # nor behind the menu
		return
	_px = PIXEL * ceilf(view.size.x * 2.0 / PIXEL / FIELD.x)
	_from = (view.position * 2.0 / _px).floor()
	_field.canvas_transform = Transform2D(0.0, Vector2.ONE / _px, 0.0, -_from)
	_field.render_target_update_mode = SubViewport.UPDATE_ONCE
	(_seen.material as ShaderMaterial).set_shader_parameter("from", _from)
	(_seen.material as ShaderMaterial).set_shader_parameter("light", Vector3(tint.r, tint.g, tint.b))
	_brush.queue_redraw()
	_seen.queue_redraw()


func _t__paint() -> void:
	var made: Array = [PackedVector2Array(), PackedColorArray(), PackedVector2Array()]
	for one: Variant in _of:
		if is_instance_valid(one):
			var its: Array = one.mesh()
			if made[0].is_empty():
				made = its
				continue
			for k in 3:
				made[k].append_array(its[k])
	if not made[0].is_empty():
		RenderingServer.canvas_item_add_triangle_array(_brush.get_canvas_item(), corners(made[0].size() / 4), made[0], made[1], made[2], PackedInt32Array(), PackedFloat32Array(), _drop.get_rid())


func _t__show() -> void:
	_seen.draw_set_transform(_from * _px, 0.0, Vector2(_px, _px))
	_seen.draw_texture(_field.get_texture(), Vector2.ZERO)


## All of it but the spray, four corners a piece, art px; how much blood that is, and where in _drop.
func _t_mesh() -> Array:
	var points := PackedVector2Array()  # as long as it can get, filled by index: thousands a picture
	var m := 0
	var much := PackedColorArray()
	var uvs := PackedVector2Array()
	var n: int = p.size()
	points.resize((n - _first) * 12 + loose.size() * 8)
	var at := PackedVector2Array()
	var side := PackedVector2Array()  # from a point's middle to where its softness ends
	at.resize(n)
	side.resize(n)
	for i in range(_first, n):
		var thick: float = r[i]
		if thick < MIST:
			continue
		var here: Vector2 = p[i] * 2.0 + Vector2(0, off[i] * minf(age[i] / 20.0, 1.0))
		at[i] = here
		var u: int = up[i]
		var d: int = down[i]
		if u < 0 and d < 0:
			m = _one(here, v[i], thick, points, m, much, uvs)
			continue
		var along: Vector2 = (p[u] if u >= 0 else p[i]) - (p[d] if d >= 0 else p[i])
		var drawn: float = along.length() / (2.0 if u >= 0 and d >= 0 else 1.0)
		var neck: float = clampf((drawn - REST) / 9.0, 0.0, 0.6) * (0.5 + 0.5 * sin(i * 2.2))  # before it breaks it runs together in beads
		var half: float = maxf(thick * clampf(sqrt(REST / (drawn + 0.5)), 0.35, 1.0) * (1.0 - neck), 0.7)
		var a_side: Vector2 = along.orthogonal().normalized() * half * SOFT * (0.35 if d < 0 else 0.6 if u < 0 else 1.0)
		side[i] = a_side
		if u < 0:
			m = _one(here, v[i], half * 1.2, points, m, much, uvs)
			continue
		var c: Vector2 = at[u]
		var c_side: Vector2 = side[u]
		var mid: Vector2 = _bend(here, c, d, u)
		var by_mid: Vector2 = (a_side + c_side) * 0.5
		points[m] = here - a_side
		points[m + 1] = here + a_side
		points[m + 2] = mid + by_mid
		points[m + 3] = mid - by_mid
		points[m + 4] = mid - by_mid
		points[m + 5] = mid + by_mid
		points[m + 6] = c + c_side
		points[m + 7] = c - c_side
		m += 8
		much.append_array(FULL)
		uvs.append_array(ACROSS)
		var by: int = beside[i]
		if by >= 0 and up[by] >= 0 and r[by] > 0.0 and by < i:  # the sheet between two ribbons: the farther apart, the thinner; none at its ends
			var b: Vector2 = at[by]
			var e: Vector2 = at[up[by]]
			var here_much := Color(0.0 if d < 0 else _film(here, b), 0, 0)
			var there_much := Color(0.0 if up[u] < 0 else _film(c, e), 0, 0)
			points[m] = here
			points[m + 1] = b
			points[m + 2] = e
			points[m + 3] = c
			m += 4
			much.append(here_much)
			much.append(here_much)
			much.append(there_much)
			much.append(there_much)
			uvs.append_array(MIDDLE)
	for one: Array in loose:
		m = _one(one[0] * 2.0 + Vector2(0, one[3]), one[1], one[2], points, m, much, uvs)
	points.resize(m)
	return [points, much, uvs]


## Halfway from a to c, on a smooth line through the ribbon's points before and after them.
func _bend(a: Vector2, c: Vector2, d: int, u: int) -> Vector2:
	var before: Vector2 = p[d] * 2.0 + Vector2(0, off[d] * minf(age[d] / 20.0, 1.0)) if d >= 0 else a
	var after: Vector2 = p[up[u]] * 2.0 + Vector2(0, off[up[u]] * minf(age[up[u]] / 20.0, 1.0)) if up[u] >= 0 else c
	return a.cubic_interpolate(c, before, after, 0.5)


static func _film(a: Vector2, b: Vector2) -> float:
	return 0.3 * clampf(2.2 - a.distance_to(b) * 0.06, 0.0, 1.5)


## A drop: the faster, the longer and narrower, no two alike, and drawn out behind. Into `points` from `m` on; where the next one goes.
func _one(here: Vector2, with: Vector2, thick: float, points: PackedVector2Array, m: int, much: PackedColorArray, uvs: PackedVector2Array) -> int:
	var wide: float = thick * SOFT
	var fast: float = with.length()
	var way: Vector2 = with / fast if fast > 0.01 else Vector2.RIGHT
	var long: float = minf(fast * 0.05, 0.7) * (0.4 + fposmod(thick * 37.0, 1.0))
	var ahead: Vector2 = way * wide * (1.0 + long)
	var side: Vector2 = way.orthogonal() * wide / (1.0 + 0.7 * long)
	points[m] = here - ahead - side
	points[m + 1] = here + ahead - side
	points[m + 2] = here + ahead + side
	points[m + 3] = here - ahead + side
	if fast < 2.0:
		much.append_array(DROP)
		uvs.append_array(DROP_IN)
		return m + 4
	much.append_array(TAILED)
	uvs.append_array(TAILED_IN)
	var out: Vector2 = side * 0.8
	var tail: Vector2 = here - way * (thick + minf(fast * 0.8, thick * 3.4))
	points[m + 4] = here - out
	points[m + 5] = here + out
	points[m + 6] = tail + out * 0.3
	points[m + 7] = tail - out * 0.3
	return m + 8


func step(stage: Stage, dt: float) -> Array:
	var _t0 := Time.get_ticks_usec()
	var _r: Array = _t_step(stage, dt)
	preload("res://view/_probe.gd").add("liquid.step", Time.get_ticks_usec() - _t0)
	return _r


func mesh() -> Array:
	var _t0 := Time.get_ticks_usec()
	var _r: Array = _t_mesh()
	preload("res://view/_probe.gd").add("liquid.mesh", Time.get_ticks_usec() - _t0)
	return _r


func _paint() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__paint()
	preload("res://view/_probe.gd").add("liquid._paint", Time.get_ticks_usec() - _t0)


func show_all(of: Array, view: Rect2) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_show_all(of, view)
	preload("res://view/_probe.gd").add("liquid.show_all", Time.get_ticks_usec() - _t0)


func _draw() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__draw()
	preload("res://view/_probe.gd").add("liquid._draw", Time.get_ticks_usec() - _t0)


func _show() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__show()
	preload("res://view/_probe.gd").add("liquid._show", Time.get_ticks_usec() - _t0)


func gush(at: Vector2, way: Vector2, fast: float, fan: float, lines: int, long: int, thick: float, some: float, deep := 0.0) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_gush(at, way, fast, fan, lines, long, thick, some, deep)
	preload("res://view/_probe.gd").add("liquid.gush", Time.get_ticks_usec() - _t0)


func clear() -> void:
	var _t0 := Time.get_ticks_usec()
	_t_clear()
	preload("res://view/_probe.gd").add("liquid.clear", Time.get_ticks_usec() - _t0)
