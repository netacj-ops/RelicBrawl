class_name MoveFx
extends Node2D
## What a fighter's own movement leaves in the air (up and side specials): a drawn wake bent along the path he really
## took, and bursts where he leaves the ground, turns or lands. content/move_fx.json says which move shows what; the
## pictures are drawn sheets in art/fx/move/ (tools/art/fx/move/cut.py). A fighter without an entry shows nothing.
## Read from the fighters' state alone, a child of Effects. View only: the sim never sees it.

const DIR := "res://art/fx/move/"
const RULES := "res://content/move_fx.json"
const ART := Effects.ART
const GRID := preload("res://art/shaders/art_grid.gdshader")
const STEP := 3.0  # world px between the ribbon's joints
const JUMP := 40.0  # a longer way in one tick is a rollback or a respawn, no flight
const FLUTTER := 3  # ticks a drawing of the wake stays
const FADE := 9.0  # art px a tick the wake falls behind once its move is over
const OPENS := 40.0  # art px over which its ends narrow
const CROWD := 0.65  # with three or more alive: this much of a wake's length

var sheets: Dictionary = {}
var rules: Dictionary = {}  # "fighter/move" -> its entries
var back := Node2D.new()  # under every fighter
var _fx: Effects
var _wakes: Dictionary = {}  # "fighter number/move/entry" -> {rule, points: Array[Vector3] (world px, z 1: before him), off, live, side, spin}
var _bursts: Array[Dictionary] = []  # {rule, at, side, age, who, id, colour}
var _was: Array = []  # each fighter's [move, its frame] a step ago
var _clock := 0
var _drawn := false


func _init(fx: Effects) -> void:
	_fx = fx
	sheets = Effects.load_sheets(DIR)
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(RULES))
	take(data.moves if data is Dictionary else {})
	var grid := ShaderMaterial.new()
	grid.shader = GRID
	for n: Node2D in [self, back]:
		n.material = grid
		n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	back.z_as_relative = false  # over the stage, under every fighter (they start at z 1)
	back.draw.connect(_draw_on.bind(back, true))
	add_child(back)


## The entries of `moves` that are not switched off. `all`: those too, for the clips and the tests.
func take(moves: Dictionary, all := false) -> void:
	rules = {}
	for m: String in moves:
		var on: Array = moves[m].filter(func(r: Dictionary) -> bool: return all or not r.get("off", false))
		if not on.is_empty():
			rules[m] = on


## Whether "fighter/move" shows a burst that takes the place of its older drawn layer.
func replaces(move: String) -> bool:
	return rules.get(move, []).any(func(r: Dictionary) -> bool: return r.get("instead", false) and sheets.has(r.sheet))


## Once a sim step, after the fighters moved.
func follow(fighters: Array) -> void:
	_clock += 1
	_bursts = _bursts.filter(func(b: Dictionary) -> bool: return not b.rule.get("ride", false))  # made anew below
	for b in _bursts:
		if b.rule.has("on") or not _fx._frozen(b.who, fighters):  # a blow's own glint plays out in the blow's stillness
			b.age += 1
	_bursts = _bursts.filter(func(b: Dictionary) -> bool: return b.age < int(b.rule.ticks[-1]))
	for w: Dictionary in _wakes.values():
		w.live = false
	_was.resize(fighters.size())
	for i in fighters.size():
		var f: Fighter = fighters[i]
		var doing := _fx._doing(f)
		var before: Array = _was[i] if _was[i] != null else ["", 0]
		if doing == "" and f.state == Fighter.State.LANDING and f.land_lag > Fighter.HEAVY_LANDING_FRAMES:  # an air attack's own landing: "dair_land"
			doing = before[0] if before[0].ends_with("air_land") else before[0] + "_land" if before[0].ends_with("air") else ""
		_was[i] = [doing, f.state_frame]
		var entries: Array = rules.get("%s/%s" % [_fx._kind(i), doing], []) if doing != "" else []
		for k in entries.size():
			var r: Dictionary = entries[k]
			if r.has("on") or not sheets.has(r.sheet) or (r.has("in") and (f.ground >= 0) != (r["in"] == "ground")):
				continue
			var id := "%d/%s/%d" % [i, doing, k]
			if r.get("ride", false):
				if f.state_frame >= int(r.from) and f.state_frame < int(r.from) + int(r.ticks[-1]):
					_bursts.append({rule = r, at = Vector2(f.x, f.y) / Fighter.SUB + _spot(r.at, f.state_frame, f.facing), side = f.facing,
						age = f.state_frame - int(r.from), who = i, id = id, colour = Color.WHITE, turn = rad_to_deg(atan2(f.vy, f.vx * f.facing))})
			elif r.has("every"):  # shed along his way: it stays where it fell
				var n := f.state_frame - int(r.from)
				if n >= 0 and f.state_frame <= int(r.to) and n % int(r.every) == 0 and not _fx._frozen(i, fighters):
					_shed(i, f, r, "%s/%d" % [id, n])
			elif r.has("ticks"):
				_burst(i, f, r, id, before[0] == doing and before[1] < f.state_frame and before[1] >= int(r.from))
			elif f.state_frame >= int(r.from) and f.state_frame <= int(r.to):
				_wake(i, f, r, id, _fx._frozen(i, fighters))
	for o: Dictionary in _wakes.values() + _bursts:
		_wane(o, fighters)
	_bursts = _bursts.filter(func(b: Dictionary) -> bool: return b.get("left", 1.0) > 0.01)
	for id: String in _wakes.keys():
		var w: Dictionary = _wakes[id]
		if w.get("left", 1.0) <= 0.01:
			_wakes.erase(id)
			continue
		if not w.live:
			w.off += float(w.rule.get("fade", FADE))
			if w.off >= _length(w.rule):
				_wakes.erase(id)
	var any: bool = not (_wakes.is_empty() and _bursts.is_empty())
	if any or _drawn:
		queue_redraw()
		back.queue_redraw()
	_drawn = any


## `over`: it fades within so many ticks once its last frame is past; `with`: gone at once when the move breaks off.
func _wane(o: Dictionary, fighters: Array) -> void:
	if not o.rule.has("over"):
		return
	var f: Fighter = fighters[o.who]
	var runs: bool = _fx._doing(f) == o.move
	if runs and f.state_frame <= int(o.rule.to):
		o.left = 1.0
	elif o.rule.get("with", false) and not runs:
		o.left = 0.0
	else:
		o.left = float(o.get("left", 1.0)) - 1.0 / float(o.rule.over)


## A blow landed at world point `at`: the entries of that move whose `on` is one of its tags ("sweetspot").
func hit(e: Dictionary, at: Vector2, fighters: Array) -> void:
	var i := int(e.get("attacker", -1))
	if i < 0 or i >= fighters.size() or not e.has("move") or fighters[i]._moves == null:
		return
	var names: PackedStringArray = fighters[i]._moves.names
	var id := int(e.move)
	for r: Dictionary in rules.get("%s/%s" % [_fx._kind(i), names[id] if id >= 0 and id < names.size() else ""], []):
		if r.has("on") and sheets.has(r.sheet) and e.get("tags", PackedStringArray()).has(r.on):
			_bursts.append({rule = r, at = at, side = fighters[i].facing, age = 0, who = i, id = "hit/%d" % i, colour = Color.WHITE, key = _fx._key})


## A rollback took these events back.
func withdraw(keys: Array) -> void:
	_bursts = _bursts.filter(func(b: Dictionary) -> bool: return b.get("key") == null or not keys.has(b.key))


## A burst starts on its frame and stays where he was. `past`: this step is further on in the same move.
func _burst(i: int, f: Fighter, r: Dictionary, id: String, past: bool) -> void:
	if past or f.state_frame < int(r.from) or f.state_frame > int(r.from) + 2:
		return
	if r.get("floor", false) and f.ground < 0:
		return
	_bursts = _bursts.filter(func(b: Dictionary) -> bool: return b.id != id or b.age > 8)  # a rollback starts it again: the first goes
	_bursts.append({rule = r, at = Vector2(f.x, f.y) / Fighter.SUB + _spot(r.at, 0, f.facing), side = f.facing, age = f.state_frame - int(r.from), who = i, id = id,
		colour = _floor_colour(r)})


## One of the sheet's rows by turns, let go at his place of this frame. A rollback lets it go again: the first goes.
func _shed(i: int, f: Fighter, r: Dictionary, id: String) -> void:
	_bursts = _bursts.filter(func(b: Dictionary) -> bool: return b.id != id or b.age > 8)
	_bursts.append({rule = r, at = Vector2(f.x, f.y) / Fighter.SUB + _spot(r.at, f.state_frame, f.facing), side = f.facing, age = 0, who = i, id = id, move = _was[i][0],
		row = (f.state_frame - int(r.from)) / int(r.every) % int(sheets[r.sheet].rows), colour = _floor_colour(r)})


func _floor_colour(r: Dictionary) -> Color:
	return Effects.GROUNDS[_fx.ground][1] if r.get("tint", false) and Effects.GROUNDS.has(_fx.ground) else Color.WHITE


## A step further along his path.
func _wake(i: int, f: Fighter, r: Dictionary, id: String, frozen: bool) -> void:
	var at := Vector2(f.x, f.y) / Fighter.SUB + _spot(r.at, f.state_frame, f.facing)
	var w: Dictionary = _wakes.get(id, {})
	if w.is_empty() or w.off > 0.0 or w.last.distance_to(at) > JUMP:
		w = {rule = r, points = [] if r.has("coil") else [Vector3(at.x, at.y, 0.0)], off = 0.0, side = f.facing, spin = deg_to_rad(float(r.coil[2])) if r.has("coil") else 0.0, last = at, who = i, move = _was[i][0]}
		_wakes[id] = w
	w.live = true
	if frozen:
		return
	if r.has("coil"):  # wound round him: [half its width, ticks a turn, where it begins], both halves of a turn known apart
		var steps := 6
		for s in steps:
			w.spin += TAU / float(r.coil[1]) / steps
			var c: Vector2 = w.last.lerp(at, float(s + 1) / steps) + Vector2(cos(w.spin) * f.facing, sin(w.spin) * 0.28) * float(r.coil[0]) * ART
			w.points.append(Vector3(c.x, c.y, float(sin(w.spin) > 0.0)))
	elif w.last.distance_to(at) > 0.5:
		w.points.append(Vector3(at.x, at.y, 0.0))
	w.last = at
	var most := int(_length(r) * ART) + 8  # points it can ever need: he moves over a px between two
	if w.points.size() > most:
		w.points = w.points.slice(-most)


## World px from his ground point: `at` is art px, facing right, one place or [frame, x, y] by the move's frames.
static func _spot(at: Array, frame: int, facing: int) -> Vector2:
	var p := Vector2(at[0], at[1]) if not at[0] is Array else Vector2(at[0][1], at[0][2])
	if at[0] is Array:
		for k in at.size():
			p = Vector2(at[k][1], at[k][2])
			if frame <= int(at[k][0]):
				if k > 0:
					p = Vector2(at[k - 1][1], at[k - 1][2]).lerp(p, inverse_lerp(float(at[k - 1][0]), float(at[k][0]), float(frame)))
				break
	return Vector2(p.x * facing, p.y) * ART


func _length(r: Dictionary) -> float:
	return sheets[r.sheet].cell.x * sheets[r.sheet].px * float(r.get("scale", 1.0)) * (CROWD if _fx._alive >= 3 else 1.0)


## Added to u: tells the shader (GRID) whose pixels the picture lies on, two of his to a texel: 1.1 art px the Knight's, 0.886 the other drawn fighters'.
static func _grid(s: Dictionary, scale := 1.0) -> float:
	var texel: float = s.px * scale
	return 0.0 if s.px == 1.0 else 2.0 if texel > 1.0 else 4.0


func _draw() -> void:
	_draw_on(self, false)


func _draw_on(canvas: Node2D, behind: bool) -> void:
	for w: Dictionary in _wakes.values():
		if behind or w.rule.has("coil"):
			_ribbon(canvas, w, behind)
	for b in _bursts:
		if bool(b.rule.get("behind", true)) == behind:
			_picture(canvas, b)


## The wake's drawing laid along his path, its right end at him. One mesh, one draw call.
func _ribbon(canvas: Node2D, w: Dictionary, behind: bool) -> void:
	var s: Dictionary = sheets[w.rule.sheet]
	var pts := _smooth(w.points)
	if pts.size() < 2:
		return
	var long := _length(w.rule)
	var half: float = s.cell.y * s.px * float(w.rule.get("wide", w.rule.get("scale", 1.0))) * ART / 2.0
	var row: int = int(_clock / FLUTTER) % int(s.rows)
	var alpha := float(w.rule.get("strength", 1.0)) * float(w.get("left", 1.0))
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var all := 0.0  # art px of the path, and how far along it from his end
	for k in pts.size() - 1:
		all += Vector2(pts[k].x, pts[k].y).distance_to(Vector2(pts[k + 1].x, pts[k + 1].y)) / ART
	var way := 0.0
	var narrow := 0.35 if w.live else 0.0
	var open: bool = w.rule.has("coil")
	for k in range(pts.size() - 1, -1, -1):
		var p := Vector2(pts[k].x, pts[k].y)
		if k < pts.size() - 1:
			way += p.distance_to(Vector2(pts[k + 1].x, pts[k + 1].y)) / ART
		var u: float = way + w.off
		var on := Vector2(pts[mini(k + 1, pts.size() - 1)].x, pts[mini(k + 1, pts.size() - 1)].y) - Vector2(pts[maxi(k - 1, 0)].x, pts[maxi(k - 1, 0)].y)
		var side: Vector2 = Vector2(on.y, -on.x).normalized() * w.side
		var wide: float = half * minf(lerpf(narrow, 1.0, smoothstep(0.0, OPENS, way)), smoothstep(0.0, OPENS, all - way))  # it opens out behind him; neither end is cut off square
		var x: float = 1.0 - minf(u / long, 1.0) + _grid(s)
		verts.append_array([p + side * wide, p - side * wide])
		uvs.append_array([Vector2(x, float(row) / s.rows), Vector2(x, float(row + 1) / s.rows)])
		var c := Color(1, 1, 1, alpha * (0.0 if open and (pts[k].z > 0.5) == behind else 1.0))
		cols.append_array([c, c])
		var n := verts.size()
		if n >= 4 and (not open or c.a > 0.0):
			idx.append_array([n - 4, n - 3, n - 2, n - 3, n - 1, n - 2])
		if u >= long:
			break
	if idx.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), idx, verts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), s.tex.get_rid())


## His path without corners: each point eased between its neighbours, then joints every STEP.
static func _smooth(points: Array) -> Array[Vector3]:
	var soft: Array[Vector3] = []
	for k in points.size():
		var p: Vector3 = points[k]
		if k > 0 and k < points.size() - 1:
			var q: Vector3 = (points[k - 1] + p * 2.0 + points[k + 1]) / 4.0
			p = Vector3(q.x, q.y, p.z)
		soft.append(p)
	var out: Array[Vector3] = []
	for k in soft.size() - 1:
		var a := soft[maxi(k - 1, 0)]
		var b := soft[k]
		var c := soft[k + 1]
		var d := soft[mini(k + 2, soft.size() - 1)]
		var n := maxi(1, ceili(Vector2(b.x, b.y).distance_to(Vector2(c.x, c.y)) / STEP))
		for j in n:
			var q := b.cubic_interpolate(c, a, d, float(j) / n)
			out.append(Vector3(q.x, q.y, b.z))
	if not soft.is_empty():
		out.append(soft[-1])
	return out


func _picture(canvas: Node2D, b: Dictionary) -> void:
	var s: Dictionary = sheets[b.rule.sheet]
	var k := 0
	while k < b.rule.ticks.size() - 2 and b.age >= int(b.rule.ticks[k + 1]):
		k += 1
	k = mini(k, int(s.frames) - 1)
	var big: float = ART * s.px * float(b.rule.get("scale", 1.0))
	var turn := Transform2D(deg_to_rad(float(b.get("turn", b.rule.get("turn", 0.0)))), Vector2.ZERO)  # degrees down from ahead
	var verts := PackedVector2Array()
	for c: Vector2 in [Vector2.ZERO, Vector2(s.cell.x, 0), s.cell, Vector2(0, s.cell.y)]:
		var p: Vector2 = turn * ((c - s.anchor) * big)
		verts.append(b.at + Vector2(p.x * b.side, p.y))
	var l: float = float(k) / s.frames + _grid(s, float(b.rule.get("scale", 1.0)))
	var r: float = float(k + 1) / s.frames + _grid(s, float(b.rule.get("scale", 1.0)))
	var top: float = float(b.get("row", 0)) / s.rows
	var low: float = top + 1.0 / s.rows
	var strength: Array = b.rule.get("strength", [])
	var c := Color(b.colour, (float(strength[k]) if k < strength.size() else 1.0) * float(b.get("left", 1.0)))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), PackedInt32Array([0, 1, 2, 0, 2, 3]), verts, PackedColorArray([c, c, c, c]),
			PackedVector2Array([Vector2(l, top), Vector2(r, top), Vector2(r, low), Vector2(l, low)]), PackedInt32Array(), PackedFloat32Array(), s.tex.get_rid())


func clear() -> void:
	_wakes.clear()
	_bursts.clear()
	_was.clear()
	queue_redraw()
	back.queue_redraw()
