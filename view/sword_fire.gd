class_name SwordFire
extends Node2D
## The fire of the Knight's burning sword, in layers that grow with what he has charged: flames that cling to the blade and lean
## with its way, before him and behind; tongues that tear off, embers, thin smoke and heat in the air over it; the trail along the
## blade's way down; and on the floor the burst, the low fire to both sides, sparks, grit, smoke and a glow that dies away. The
## heat in the steel itself is his slash sheets (Effects.BURN_TRAILS), the light on the fighters the shader's (FramePlayer.set_fire).
## The flames end with the blow; only embers and smoke outlive it. The pictures (art/fx/knight/fire.png, made by
## tools/art/fx/knight_fire.py) are drawn flames and pixelfx frames. Hangs on his FramePlayer as Wisps does. View only.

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

static var _tex: Texture2D = null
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


## Once a step, after he is placed. `floor_there`: whether there is a floor where his blade comes down.
static func follow(drawn: FramePlayer, i: int, sim: Sim, anim: String, t: int, shown: bool, floor_there: bool) -> void:
	if drawn.warrior != "knight":
		return
	var f: Fighter = sim.fighters[i]
	if drawn.fire == null:
		if not _doing(f) or f.charge < Effects.BURN_STEPS[0]:
			return
		warm()
		if _tex == null:
			return
		drawn.fire = SwordFire.new(drawn)
	for n: Node2D in [drawn.fire, drawn.fire._back]:
		n.visible = shown
	drawn.fire._go(drawn, i, sim, anim, t, floor_there)


## The light of every burning sword on every fighter: strong on him who holds it, weaker the farther off. It rises and dies
## away as the map's lights do (Lighting.RISE, FALL): no step when the charge reaches its next level or the move ends.
static var _shown: Dictionary = {}  # fighter number -> [how strong it is shown, from where]


static func light(frames: Array, sim: Sim) -> void:
	for i in mini(frames.size(), sim.fighters.size()):
		var g: Fighter = sim.fighters[i]
		var most := 0.0
		var to := Vector2.UP
		for k in mini(sim.fighters.size(), sim.fighter_names.size()):
			if sim.fighter_names[k] != "knight":  # others hold their neutral special too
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
	if not _doing(f) or f.charge < Effects.BURN_STEPS[0]:
		return [Vector2.ZERO, 0.0]
	var step := step_of(f.charge)
	var power: float = remap(f.charge, 18, 45, 0.12, 0.3) if step == 1 else (0.62 if step == 2 else 0.9)
	var at := Vector2(0.0, -56.0)
	if f.state_frame >= HIT:
		power *= maxf(0.0, 1.0 - (f.state_frame - HIT) / 26.0)
		at = Vector2(Effects.BURN_AT * f.facing, -6.0)
	return [Vector2(f.x, f.y) / Fighter.SUB + at, power]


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
		_shed(sim)
	_was = f.state_frame if on else 0
	_frame = maxi(sim.frame, _frame)
	queue_redraw()
	_back.queue_redraw()


func _age(f: Fighter, on: bool) -> void:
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
			_light(canvas, _at, Vector2(70, 9), 0.2 * _power)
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
	if _step >= 2 and _trail < 0 and _was < HIT and not _blade.is_empty():
		_on_blade(canvas, behind)
	if _trail >= 0 and not behind:
		if _step == 3 and _trail > 0:
			_put(canvas, "trail", _trail - 1, _at, _face, 0.5)
		_put(canvas, "trail", _trail, _at, _face, 1.0)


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


func _put_on(canvas: Node2D, part: String, k: int, there: Transform2D, strong: float) -> void:
	var p: Dictionary = _parts[part]
	if k < 0 or k >= p.rects.size():
		return
	var r: Array = p.rects[k]
	var z := float(p.zoom)
	canvas.draw_set_transform_matrix(there)
	canvas.draw_texture_rect_region(_tex, Rect2(Vector2(r[4], r[5]) * z, Vector2(r[2], r[3]) * z), Rect2(r[0], r[1], r[2], r[3]), Color(1, 1, 1, strong))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
