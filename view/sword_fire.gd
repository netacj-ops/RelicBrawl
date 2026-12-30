class_name SwordFire
extends Node2D
## The fire of the Knight's burning sword, in layers that grow with what he has charged: flames that cling to the blade and lean
## with its way, before him and behind; tongues that tear off, embers, thin smoke and heat in the air over it; the trail along the
## blade's way down; and on the floor the burst, the low fire to both sides, sparks, grit, smoke and a glow that dies away. The
## heat in the steel itself is his slash sheets (Effects.BURN_TRAILS), the light on the fighters the shader's (FramePlayer.set_fire).
## The flames end with the blow; only embers and smoke outlive it. The pictures (art/fx/knight/fire.png, made by
## tools/art/fx/knight_fire.py) are drawn flames and pixelfx frames. Hangs on his FramePlayer as Wisps does. View only.
## His side special leaves the light kind (CUTS): half a ring of thin flames where the blade went, before him or behind, sparks off the
## point that fall, a loose tongue, a little smoke and a glow on the steel, a little more with each slash (art/fx/knight/ring.png,
## tools/art/fx/knight_rings.py).

const DIR := "res://art/fx/knight/"
const HIT := Effects.BURN_FLOOR
const SMALL := 54  # caught at 45 with gaps, closed from here
const FULL := 64  # and standing full
const GAP := 30  # ticks he was not drawn
const JUMP := 160.0  # view px in a tick: he was put somewhere else
const TILT := -2.4517  # the angle of the blade the flames are drawn on
const TRAIL: PackedInt32Array = [23, 24, 25, 26, 29, 32, 36]  # the frame each drawing of the trail starts on; the last: it is gone
const BURST: PackedInt32Array = [0, 2, 5, 9, 14, 20, 27]  # ticks after the floor
const RATES: Array = [[0.0, 0.07, 0.025], [0.09, 0.16, 0.04], [0.17, 0.28, 0.05]]  # tongues, embers, smoke a tick, by step
const EMBERS: Array[Color] = [Color("#fff3c4"), Color("#ffd257"), Color("#ff8a2a"), Color("#d8481c"), Color("#8a1f17")]
const GLOW := Color(1.0, 0.5, 0.18)
const REACH := 95.0  # world px the light of his fire carries
const BURNS := 44  # ticks a foe struck by the flames sheds embers
## The slashes of his side special: which one of the chain, which way the sparks fly, and the rings: the tick it starts on, the picture, its middle
## (view px from his ground point, turned right), half its width, its turn in degrees, and the end the blade comes from (-1 the picture's left).
const CUTS := {
	"sspecial": [1, Vector2(1, 0.1), [[11, "near_flat", Vector2(29, -79), 75, 0, -1], [15, "far_flat", Vector2(25, -81), 68, 0, 1]]],
	"slash_2": [2, Vector2(1, 0.1), [[10, "far_flat", Vector2(10, -81), 73, 0, -1], [14, "near_flat", Vector2(8, -81), 73, 0, 1]]],
	"slash_3": [3, Vector2(1, 0.1), [[11, "near_flat", Vector2(29, -91), 75, 0, -1], [15, "far_flat", Vector2(25, -93), 68, 0, 1]]],
	"slash_4": [4, Vector2(1, 0.0), [[11, "far_flat", Vector2(12, -89), 77, 0, -1], [14, "near_flat", Vector2(10, -87), 77, 0, 1]]],
	"slash_4_back": [4, Vector2(1, -0.3), [[14, "far_flat", Vector2(8, -89), 73, -8, -1], [17, "near_flat", Vector2(6, -87), 73, -8, 1]]],
	"slash_4_up": [4, Vector2(0.15, -1), [[11, "far", Vector2(8, -95), 64, 0, 1]]],
	"slash_4_down": [4, Vector2(0.9, 0.3), [[11, "near", Vector2(37, -73), 64, -80, 1]]],
}
const RING: PackedInt32Array = [0, 1, 2, 5, 9, 14]  # ticks after the blade: a line, it catches, burns, breaks up, single flames
const CUT_LAMPS: PackedFloat32Array = [0.34, 0.42, 0.52, 0.75]  # how bright each slash of the chain is
const CUT_HIGH: PackedFloat32Array = [0.6, 0.72, 0.86, 1.1]  # and how high its flames stand
const SLOPE := 0.826  # how the blade slants in the pictures the flames are drawn on
const BITS := 12  # the flames behind a swing: so many pieces along the blade's way, four to a picture
const BLOWN := 15  # ticks the flames blown out of a struck foe last
const SWING := 7.0  # ticks from the first piece that catches to the last

static var _tex: Texture2D = null
static var _ring_tex: Texture2D = null
static var _parts: Dictionary = {}  # name -> {rects, zoom}; a rect is [x, y, w, h, left, top], left and top from its point
static var _soft: GradientTexture2D = null

var _back := Node2D.new()
var _dice := RandomNumberGenerator.new()  # its own: the fight's is not touched
var _motes: Array[Dictionary] = []  # {at, v, part, age, life, ticks, front, fall}; an ember has no part
var _marks: Array[Dictionary] = []  # what the blow left on the floor: {at, face, step, age}
var _burning: Dictionary = {}  # fighter -> ticks left
var _frame := -1 - GAP
var _at := Vector2.ZERO
var _face := 1
var _lean := 0.0
var _step := 0
var _charge := 0
var _blade: Array[Vector2] = []  # hilt and point, view px from his ground point, turned right; empty: none known
var _trail := -1
var _was := 0  # his frame of it a step ago
var _grounded := false
var _power := 0.0
var _rings: Array[Dictionary] = []  # {part, at, face, half, turn, from, slash, age}
var _bursts: Array[Dictionary] = []  # where the last slash struck: {at, way, age}
var _cut := 0  # which slash of his side special is out, 0 none
var _steel: Array[Vector2] = []  # and its blade, as _blade
var _burns := 0.0  # how it burns
var _cut_was := Vector2i(-1, 0)  # the move and its frame a step ago


func _init(of: FramePlayer) -> void:
	var sharp := ShaderMaterial.new()
	sharp.shader = FramePlayer.SHARP
	for n: Node2D in [self, _back]:
		n.material = sharp
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_back.show_behind_parent = true
	_back.draw.connect(_draw_on.bind(_back, true))
	of.add_child(_back)
	of.move_child(_back, 0)
	of.add_child(self)


## Read before the fight.
static func warm() -> void:
	if _tex != null or not ResourceLoader.exists(DIR + "fire.png"):
		return
	_tex = load(DIR + "fire.png")
	_parts = JSON.parse_string(FileAccess.get_file_as_string(DIR + "fire.json")).parts
	_ring_tex = load(DIR + "ring.png")
	_parts.merge(JSON.parse_string(FileAccess.get_file_as_string(DIR + "ring.json")).parts)
	_soft = GradientTexture2D.new()
	_soft.gradient = Gradient.new()
	_soft.gradient.colors = [Color.WHITE, Color(1, 1, 1, 0)]
	_soft.fill = GradientTexture2D.FILL_RADIAL
	_soft.fill_from = Vector2(0.5, 0.5)
	_soft.fill_to = Vector2(1.0, 0.5)


## 0 to 3: steel, red, flames, hot.
static func step_of(charge: int) -> int:
	return Array(Effects.BURN_STEPS).filter(func(at: int) -> bool: return charge >= at).size()


static func _doing(f: Fighter) -> bool:
	return f.state == Fighter.State.SPECIAL and f._now() != null and f._now().name == "nspecial"


static func _cutting(f: Fighter) -> Array:
	return CUTS.get(String(f._now().name), []) if f.state == Fighter.State.SPECIAL and f._now() != null else []


## Once a step, after he is placed. `floor_there`: whether there is a floor where his blade comes down.
static func follow(drawn: FramePlayer, i: int, sim: Sim, anim: String, t: int, shown: bool, floor_there: bool) -> void:
	if drawn.warrior != "knight":
		return
	var f: Fighter = sim.fighters[i]
	if drawn.fire == null:
		if _cutting(f).is_empty() and (not _doing(f) or f.charge < Effects.BURN_STEPS[0]):
			return
		warm()
		if _tex == null:
			return
		drawn.fire = SwordFire.new(drawn)
	for n: Node2D in [drawn.fire, drawn.fire._back]:
		n.visible = shown
	if not shown:  # his victory has no blade to burn
		return
	drawn.fire._go(drawn, i, sim, anim, t, floor_there)


## The light of every burning sword on every fighter: strong on him who holds it, weaker the farther off. It rises and dies
## away as the map's lights do (Lighting.RISE, FALL): no step when the charge reaches its next level or the move ends.
static var _shown: Dictionary = {}  # fighter number -> [how strong it is shown, from where]


static func light(frames: Array, sim: Sim) -> void:
	var over: bool = sim.winner() != -1  # the winner stays in his last move: its fire goes out
	for i in mini(frames.size(), sim.fighters.size()):
		var g: Fighter = sim.fighters[i]
		var most := 0.0
		var to := Vector2.UP
		for k in mini(sim.fighters.size(), sim.fighter_names.size()):
			if over or sim.fighter_names[k] != "knight":  # others hold their neutral special too
				continue
			var lamp := lamp_of(sim.fighters[k])
			if lamp[1] <= 0.0:
				continue
			var way: Vector2 = lamp[0] - Vector2(g.x, g.y - Fighter.HEIGHT / 2) / Fighter.SUB
			var here: float = lamp[1] * clampf(1.15 - way.length() / REACH, 0.0, 1.0) * (0.92 + 0.08 * sin(sim.frame * 0.7) * sin(sim.frame * 0.23))
			if here > most:
				most = here
				to = way.normalized()
		var was: Array = _shown.get(i, [0.0, to])
		var now: float = float(was[0]) + (most - float(was[0])) * (Lighting.RISE if most > float(was[0]) else Lighting.FALL)
		if most <= 0.0:
			to = was[1]
		elif float(was[0]) > 0.01:
			to = (was[1] as Vector2).lerp(to, 0.3).normalized()
		_shown[i] = [now if now >= 0.01 else 0.0, to]
		frames[i].set_fire(to, float(_shown[i][0]))


## Where a fighter's fire burns, world px, and how bright it is, 0 to 1.
static func lamp_of(f: Fighter) -> Array:
	var cut := _cutting(f)
	if not cut.is_empty():
		var t: int = f.state_frame - int(cut[2][0][0])
		var burns: float = 0.18 * _burning_down(f)  # the blade burns before and after
		return [Vector2(f.x, f.y) / Fighter.SUB + Vector2(31.0 * f.facing, -39.0), maxf(burns, CUT_LAMPS[cut[0] - 1] * clampf(1.0 - t / 18.0, 0.0, 1.0) if t >= 0 else 0.0)]
	if not _doing(f) or f.charge < Effects.BURN_STEPS[0]:
		return [Vector2.ZERO, 0.0]
	var step := step_of(f.charge)
	var power: float = remap(f.charge, 18, 45, 0.12, 0.3) if step == 1 else (0.62 if step == 2 else 0.9)
	var at := Vector2(0.0, -58.0)
	if f.state_frame >= HIT:
		power *= maxf(0.0, 1.0 - (f.state_frame - HIT) / 26.0)
		at = Vector2(Effects.BURN_AT * f.facing, -6.0)
	return [Vector2(f.x, f.y) / Fighter.SUB + at, power]


## How the blade burns in a slash of his side special, 0 to 1: it catches in the first, and goes out as the slash ends.
static func _burning_down(f: Fighter) -> float:
	var up: float = clampf((f.state_frame + 1) / 5.0, 0.0, 1.0) if f._now().name == "sspecial" else 1.0
	return minf(up, clampf((f._now().len - 1 - f.state_frame) / 9.0, 0.12, 1.0))


func _go(drawn: FramePlayer, i: int, sim: Sim, anim: String, t: int, floor_there: bool) -> void:
	var f: Fighter = sim.fighters[i]
	var tint: Color = drawn.modulate
	for n: Node2D in [self, _back]:  # neither turned, squashed, tinted nor blinking with him
		n.transform = drawn.transform.affine_inverse()
		n.modulate = Color(FramePlayer._undo(tint.r), FramePlayer._undo(tint.g), FramePlayer._undo(tint.b), FramePlayer._undo(tint.a))
	if absi(sim.frame - _frame) > GAP:
		_motes.clear()
		_marks.clear()
		_burning.clear()
		_rings.clear()
		_bursts.clear()
		_frame = sim.frame - 1
		_at = drawn.position
	var way: Vector2 = drawn.position - _at
	_at = drawn.position
	_face = f.facing
	_grounded = f.ground >= 0
	var on: bool = _doing(f) and f.charge >= Effects.BURN_STEPS[0]
	_charge = f.charge if on else 0
	_step = step_of(_charge)
	_power = lamp_of(f)[1]
	_blade.clear()
	_trail = -1
	if on and drawn.anims.has(anim) and drawn.anims[anim].has("blades") and f.state_frame < HIT + 16:
		var b: Array = drawn.anims[anim].blades[FramePlayer.frame_at(drawn.anims[anim], t)]
		_blade = [Vector2(b[0], b[1]), Vector2(b[2], b[3])]
	if _step >= 2 and f.state_frame >= TRAIL[0] and f.state_frame < TRAIL[-1]:
		_trail = _cell(TRAIL, f.state_frame)
	if sim.frame > _frame:  # paused or waiting online: none; a rollback's step back: none until the frame is new
		_lean = lerpf(_lean, clampf(way.x * 0.09 * _face, -0.5, 0.5) if way.length() < JUMP else 0.0, 0.2)
		if on and _was >= 14 and _was < HIT and f.state_frame >= HIT and floor_there:
			_marks.append({at = _at + Vector2(Effects.BURN_AT * 2.0 * _face, 0), face = _face, step = _step, age = -1})
		for e in sim.events:
			if _step >= 2 and e.type == "hit" and int(e.get("attacker", -1)) == i:
				_burning[int(e.target)] = BURNS
		for k in clampi(sim.frame - _frame, 1, 4):
			_age(f, on)
		_slash(drawn, f, sim, i, anim, t)
		_shed(sim)
	_was = f.state_frame if on else 0
	_frame = maxi(sim.frame, _frame)
	queue_redraw()
	_back.queue_redraw()


## The slashes of his side special: their rings start, their sparks fly, and a foe they strike throws sparks where he is struck.
func _slash(drawn: FramePlayer, f: Fighter, sim: Sim, i: int, anim: String, t: int) -> void:
	var cut := _cutting(f)
	var from: int = _cut_was.y if _cut_was.x == f.move else -1
	_cut_was = Vector2i(f.move, f.state_frame) if not cut.is_empty() else Vector2i(-1, 0)
	_steel.clear()
	_cut = 0
	if cut.is_empty():
		return
	_cut = cut[0]
	for r: Array in cut[2]:
		if r[0] > from and r[0] <= f.state_frame:
			_rings.append({part = r[1], at = _at + r[2] * Vector2(_face, 1), face = _face, half = float(r[3]), turn = deg_to_rad(r[4]), from = r[5], slash = _cut, age = 0})
	for e in sim.events:
		if e.type == "hit" and int(e.get("attacker", -1)) == i:
			_burning[int(e.target)] = 12 + 7 * _cut
			if _cut == 4:
				_bursts.append({at = Vector2(e.x, e.y) / Fighter.SUB * 2.0, way = (cut[1] * Vector2(_face, 1)).normalized(), age = -1})
			for k in 6 + 4 * _cut:
				_spark(Vector2(e.x, e.y) / Fighter.SUB * 2.0, cut[1] * _dice.randf_range(0.6, 3.4) + Vector2(0, _dice.randf_range(-1.6, 1.0)))
	var out: int = f.state_frame - int(cut[2][0][0])
	if not drawn.anims.has(anim):
		return
	var b: Array = drawn.anims[anim].blades[FramePlayer.frame_at(drawn.anims[anim], t)]
	_steel = [Vector2(b[0], b[1]), Vector2(b[2], b[3])]
	_burns = _burning_down(f)
	if _dice.randf() < 0.25 * _burning_down(f):  # embers off the burning blade
		_loose("", _at + _steel[0].lerp(_steel[1], _dice.randf_range(0.2, 1.0)) * Vector2(_face, 1), Vector2(_dice.randf_range(-0.3, 0.3), _dice.randf_range(-1.0, -0.4)), 0, _dice.randf() < 0.5)
	for r in _rings:  # and off the flames in the air, as they break up
		if r.age > 3 and _dice.randf() < 0.18 + 0.12 * r.slash:
			_loose("", _way_of(r, _dice.randf()), Vector2(_dice.randf_range(-0.4, 0.4), _dice.randf_range(-1.2, -0.4)), 0, not String(r.part).begins_with("far"))
	if f.hitlag > 0 or out < 1 or out > 7:  # the blade is still behind him on the first
		return
	if out < 5:
		for k in 1 + _cut:
			_spark(_at + _steel[0].lerp(_steel[1], _dice.randf_range(0.7, 1.0)) * Vector2(_face, 1), cut[1] * _dice.randf_range(0.8, 2.8) + Vector2(0, _dice.randf_range(-1.1, 0.4)))
	if _dice.randf() < 0.3 + 0.12 * _cut:
		_loose("lick_%d" % _dice.randi_range(1, 3), _at + _steel[0].lerp(_steel[1], _dice.randf_range(0.3, 1.0)) * Vector2(_face, 1), Vector2(0.3 * _face, -0.3), 2, _dice.randf() < 0.5)
	if _dice.randf() < 0.05 * _cut:
		_loose("puff_%d" % _dice.randi_range(1, 2), _at + _steel[0].lerp(_steel[1], _dice.randf()) * Vector2(_face, 1), Vector2(0, -0.3), 2, false)


## One that falls in a small arc and goes out; `v` turned right.
func _spark(at: Vector2, v: Vector2) -> void:
	_motes.append({at = at, v = Vector2(v.x * _face, v.y), part = "", age = 0, ticks = 0, front = true, fall = 0.07, life = _dice.randi_range(10, 22)})


func _age(f: Fighter, on: bool) -> void:
	if f.hitlag == 0 or _frame % 2 == 0:  # in a hit's freeze they burn on, at half the pace
		for r in _rings:
			r.age += 1
		_rings = _rings.filter(func(r: Dictionary) -> bool: return r.age < 16 + 3 * r.slash)
		for b in _bursts:
			b.age += 1
		_bursts = _bursts.filter(func(b: Dictionary) -> bool: return b.age < BLOWN)
	for m in _motes:
		m.age += 1
		m.at += m.v
		m.v = Vector2(m.v.x * 0.95, m.v.y * 0.97 + m.fall)
	_motes = _motes.filter(func(m: Dictionary) -> bool: return m.age < m.life)
	for m in _marks:
		m.age += 1
	_marks = _marks.filter(func(m: Dictionary) -> bool: return m.age < 90)
	if not on or _blade.is_empty() or f.hitlag > 0:
		return
	var rate: Array = RATES[_step - 1]
	if f.state_frame < 22:
		if _dice.randf() < rate[0]:
			_bear("lick_%d" % _dice.randi_range(1, 3), _dice.randf_range(0.25, 1.0), Vector2(0, -0.35), 2, _dice.randf() < 0.35)
		if _dice.randf() < rate[1]:
			_bear("", _dice.randf(), Vector2(_dice.randf_range(-0.35, 0.35), _dice.randf_range(-1.1, -0.5)), 0, _dice.randf() < 0.5)
		if _dice.randf() < rate[2]:
			_bear("puff_%d" % _dice.randi_range(1, 2), _dice.randf_range(0.3, 0.9), Vector2(0, -0.3), 2, false)
	elif f.state_frame < HIT:  # flung off the point, along its way
		var out: Vector2 = (_blade[1] - _blade[0]).normalized()
		for k in _step:
			_bear("", _dice.randf_range(0.6, 1.0), Vector2(-out.y, out.x) * _dice.randf_range(0.8, 2.6) + Vector2(0, _dice.randf_range(-0.9, 0.2)), 0, true)
	elif _dice.randf() < rate[1] * 1.6:  # it lies on the floor and cools
		_bear("", _dice.randf(), Vector2(_dice.randf_range(-0.3, 0.3), _dice.randf_range(-0.9, -0.4)), 0, true)


## One bit off the blade at `along` of its length; `v`: view px a tick, turned right.
func _bear(part: String, along: float, v: Vector2, ticks: int, front: bool) -> void:
	_loose(part, _at + _blade[0].lerp(_blade[1], along) * Vector2(_face, 1), Vector2(v.x * _face, v.y), ticks, front)


func _loose(part: String, at: Vector2, v: Vector2, ticks: int, front: bool) -> void:
	_motes.append({at = at, v = v, part = part, age = 0, ticks = ticks, front = front, fall = 0.0 if part != "" else -0.008,
		life = _parts[part].rects.size() * ticks if part != "" else _dice.randi_range(18, 38)})


## Who was struck by the flames sheds embers and a little smoke as he flies.
func _shed(sim: Sim) -> void:
	for g: int in _burning.keys():
		_burning[g] -= 1
		var f: Fighter = sim.fighters[g]
		if _burning[g] <= 0 or not f.state in [Fighter.State.HITSTUN, Fighter.State.TUMBLE]:
			_burning.erase(g)
			continue
		var at := Vector2(f.x, f.y - Fighter.HEIGHT / 2) / Fighter.SUB * 2.0 + Vector2(_dice.randf_range(-14, 14), _dice.randf_range(-24, 24))
		if _dice.randf() < 0.55:
			_loose("", at, Vector2(_dice.randf_range(-0.3, 0.3), _dice.randf_range(-0.6, 0.1)), 0, true)
		if _dice.randf() < 0.12:
			_loose("puff_%d" % _dice.randi_range(1, 2), at, Vector2(0, -0.3), 2, false)


static func _cell(starts: PackedInt32Array, t: int) -> int:
	var k := 0
	while k < starts.size() - 2 and t >= starts[k + 1]:
		k += 1
	return k


func _draw() -> void:
	_draw_on(self, false)


func _draw_on(canvas: Node2D, behind: bool) -> void:
	if _tex == null:
		return
	if behind:
		if _power > 0.0 and _grounded and _was < HIT:  # the firelight at his feet
			_light(canvas, _at, Vector2(110, 12) if _cut > 0 else Vector2(70, 9), (0.5 if _cut > 0 else 0.2) * _power)
		for m in _marks:
			_light(canvas, m.at, Vector2(38 + 14 * m.step, 7), 0.42 * pow(maxf(0.0, 1.0 - m.age / (26.0 + 10.0 * m.step)), 1.5))
	for m in _marks:
		if behind:
			_put(canvas, "smoke_%d" % m.step, m.age / 2, m.at, m.face, 0.34)
			if m.step >= 2 and m.age < BURST[-1]:
				var big: float = 0.8 if m.step == 2 else 1.0
				_put_on(canvas, "burst", _cell(BURST, m.age), Transform2D(Vector2(m.face * big, 0), Vector2(0, big), m.at), 1.0)
		else:
			_put(canvas, "strike_%d" % m.step, m.age / 2, m.at, m.face, 1.0)
	for m in _motes:
		if m.front == behind:
			continue
		if m.part != "":
			_put(canvas, m.part, m.age / m.ticks, m.at, 1, 0.3 if m.part.begins_with("puff") else 0.95)
		elif m.life - m.age > 8 or m.age % 4 < 2:  # the last of it flickers
			canvas.draw_rect(Rect2(m.at.round(), Vector2.ONE), EMBERS[m.age * EMBERS.size() / m.life])
	for r in _rings:
		if String(r.part).begins_with("far") == behind:
			_swing(canvas, r)
			_ring(canvas, r)
	if not behind:
		for b in _bursts:  # the last slash: the flames are blown out through him
			_blown(canvas, b)
	if not _steel.is_empty() and _burns > 0.0:
		var from := _at + _steel[0].lerp(_steel[1], 0.12) * Vector2(_face, 1)
		var to := _at + _steel[1] * Vector2(_face, 1)
		var beat: int = _frame / 3
		var high: float = CUT_HIGH[_cut - 1] * lerpf(0.4, 1.0, _burns)
		if behind:
			_stand(canvas, "hot" if _cut == 4 and _power > 0.3 else "full" if _burns > 0.4 else "small", beat, from, to, _lean_of(to - from, Vector2(-_face, 0)) * high, 1.0)
		else:
			_stand(canvas, "small", beat + 1, from, to, _lean_of(to - from, Vector2(-_face, 0)) * high * 0.55, 0.85)
	if not _steel.is_empty() and not behind and _power > 0.25:  # the steel glows
		var hilt := _at + _steel[0] * Vector2(_face, 1)
		var tip := _at + _steel[1] * Vector2(_face, 1)
		canvas.draw_line(hilt.lerp(tip, 0.25), tip, Color(1.0, 0.62, 0.25, 0.12 + 0.05 * _cut), 4.0)
		canvas.draw_line(hilt.lerp(tip, 0.4), tip, Color(1.0, 0.9, 0.65, 0.2 + 0.08 * _cut), 1.0)
	if _step >= 2 and _trail < 0 and _was < HIT and not _blade.is_empty():
		_on_blade(canvas, behind)
	if _trail >= 0 and not behind:
		if _step == 3 and _trail > 0:
			_put(canvas, "trail", _trail - 1, _at, _face, 0.5)
		_put(canvas, "trail", _trail, _at, _face, 1.0)


## Where the blade was on its swing `r`, `u` from 0 to 1 along it.
func _way_of(r: Dictionary, u: float) -> Vector2:
	var high: float = 0.32 if String(r.part).ends_with("flat") else 1.0
	var p: Vector2 = Vector2(float(r.from) * cos(PI * u), sin(PI * u) * high * (-1.0 if String(r.part).begins_with("far") else 1.0)) * r.half
	return r.at + p.rotated(r.turn) * Vector2(r.face, 1)


## The flames that stand where the blade has just been: they catch along its way, burn, and go out in the same order, some
## sooner than others. Those before him stay low.
func _swing(canvas: Node2D, r: Dictionary) -> void:
	var near: bool = String(r.part) == "near_flat"
	for j in BITS:
		var age: float = r.age - SWING * j / BITS
		var life: float = 6.0 + 1.5 * r.slash - (j * 7 + r.slash * 3) % 4
		if age < 0.0 or age >= life:
			continue
		var a := _way_of(r, float(j) / BITS)
		var b := _way_of(r, float(j + 1) / BITS)
		var part: String = "full" if age < life * 0.6 else "small"
		var high: float = CUT_HIGH[r.slash - 1] * (0.55 if age < 1.0 else lerpf(1.0, 0.45, age / life)) * (0.55 if near else 0.9)
		_stand(canvas, part, int(r.age / 3) + j / 4, a, b, _lean_of(b - a, ((a + b) / 2.0 - r.at).normalized()) * high, 0.95, Vector2(j % 4, j % 4 + 1) / 4.0)


## Which way flames stand on a line `way`: up, and on a steep one leaning to `out`.
static func _lean_of(way: Vector2, out: Vector2) -> Vector2:
	var side := way.normalized().orthogonal()  # off the line itself, or the flames would lie flat on it
	if side.dot(out) < 0.0 if absf(side.y) < 0.3 else side.y > 0.0:
		side = -side
	return (Vector2.UP + side * absf(way.normalized().y) * 1.2).normalized()


## The last slash's flames, blown out of the one it struck the way he flies: a fan of single tongues, no two as long.
func _blown(canvas: Node2D, b: Dictionary) -> void:
	var age: float = maxf(b.age, 0.0)
	var part: String = "hot" if age < 4.0 else "full" if age < 10.0 else "small"
	for j in 9:
		if age > BLOWN - (j * 5) % 6:
			continue
		var way: Vector2 = (b.way as Vector2).rotated((j - 4) * 0.27)
		var foot: Vector2 = b.at + way * (2.0 + age * 1.6)
		var wide := way.orthogonal() * 7.0
		var high: float = (0.7 if b.age < 1 else lerpf(1.5, 0.5, age / BLOWN)) * (1.0 - 0.09 * absi(j - 4)) * (0.75 + 0.25 * ((j * 3) % 4) / 3.0)
		_stand(canvas, part, int(age / 2) + j, foot - wide, foot + wide, way * high, 0.95, Vector2(j % 4, j % 4 + 1) / 4.0)


## Flames drawn on a slanting blade, put on the line from `a` to `b`, reaching along `reach`, 1 long as drawn.
## `share`: which part of the picture, from the hilt's end.
func _stand(canvas: Node2D, part: String, k: int, a: Vector2, b: Vector2, reach: Vector2, strong: float, share := Vector2(0, 1)) -> void:
	var way := b - a
	if way.length() < 1.0:
		return
	var p: Dictionary = _parts[part]
	var r: Array = p.rects[k % p.rects.size()]
	var x0: float = r[4] + r[2] - roundf(r[2] * share.x)
	var x1: float = r[4] + r[2] - roundf(r[2] * share.y)
	var up: Vector2 = -reach * float(p.zoom)
	var along := way / (x1 - x0)
	canvas.draw_set_transform_matrix(Transform2D(along - up * SLOPE, up, a - along * x0))
	canvas.draw_texture_rect_region(_tex, Rect2(x1, r[5], x0 - x1, r[3]), Rect2(r[0] + x1 - r[4], r[1], x0 - x1, r[3]), Color(1, 1, 1, strong))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


## The thin flames where the blade went. On the first tick they reach as far as the blade; the second slash is the first that burns full.
func _ring(canvas: Node2D, r: Dictionary) -> void:
	if r.age >= RING[3]:  # then only the flames that stand there
		return
	var k := _cell(RING, r.age)
	if k == 2 and r.slash < 2:
		k = 1
	var there := Transform2D(Vector2(r.face, 0), Vector2(0, 1), r.at) * Transform2D(r.turn, Vector2.ZERO) * Transform2D.IDENTITY.scaled(Vector2.ONE * r.half / 100.0)
	_put_on(canvas, r.part, k, there, 0.84 + 0.04 * r.slash, 0.6 if r.age == 0 else 1.0, r.from)


## The flames on the blade: they stand on it as it is held, a little turned when it is, and lean away from where he goes.
func _on_blade(canvas: Node2D, behind: bool) -> void:
	var beat: int = _frame / 4
	var turn := wrapf((_blade[1] - _blade[0]).angle() - TILT, -PI, PI)
	var middle: Vector2 = _at + (_blade[0] + _blade[1]) / 2.0 * Vector2(_face, 1)
	var there := Transform2D(Vector2(_face, 0), Vector2(_lean * _face, 1), middle) * Transform2D(turn, Vector2.ZERO)
	var part: String = "catch" if _charge < SMALL else "small" if _charge < FULL else "full" if _step == 2 else "hot"
	if not behind:
		if _charge >= FULL:
			_put_on(canvas, "catch" if _step == 2 else "small", (beat + 1) % 3, there, 0.85)
		return
	_put_on(canvas, part, beat % _parts[part].rects.size(), there, 1.0)
	for k in 3:  # the air wavers over it
		var line := PackedVector2Array()
		var x: float = lerpf(_blade[0].x, _blade[1].x, 0.2 + 0.3 * k)
		var up: float = 8.0 + fmod(_frame * 0.4 + k * 5.0, 14.0)
		for n in 7:
			line.append(Vector2(middle.x + (x - (_blade[0].x + _blade[1].x) / 2.0 + 2.2 * sin(_frame * 0.16 + n * 0.9 + k * 2.0)) * _face, _at.y + _blade[1].y - up - n * 3.5))
		canvas.draw_polyline(line, Color(1.0, 0.95, 0.85, 0.05 + 0.02 * (_step - 2)), 1.0)


func _light(canvas: Node2D, at: Vector2, size: Vector2, strong: float) -> void:
	canvas.draw_texture_rect(_soft, Rect2(at - size, size * 2.0), false, Color(GLOW, strong * (0.94 + 0.06 * sin(_frame * 0.7))))


func _put(canvas: Node2D, part: String, k: int, at: Vector2, face: int, strong: float) -> void:
	_put_on(canvas, part, k, Transform2D(Vector2(face, 0), Vector2(0, 1), at), strong)


## `share`: only so much of its width is shown, from its left (`from` -1) or its right.
func _put_on(canvas: Node2D, part: String, k: int, there: Transform2D, strong: float, share := 1.0, from := -1) -> void:
	var p: Dictionary = _parts[part]
	if k < 0 or k >= p.rects.size():
		return
	var r: Array = p.rects[k]
	var z := float(p.zoom)
	canvas.draw_set_transform_matrix(there)
	var wide: float = ceilf(r[2] * share)
	var skip: float = r[2] - wide if from > 0 else 0.0
	canvas.draw_texture_rect_region(_ring_tex if p.has("ring") else _tex, Rect2(Vector2(r[4] + skip, r[5]) * z, Vector2(wide, r[3]) * z), Rect2(r[0] + skip, r[1], wide, r[3]), Color(1, 1, 1, strong))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
