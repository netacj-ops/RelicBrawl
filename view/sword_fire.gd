class_name SwordFire
extends Node2D
## The fire of the Knight's burning sword, in layers that grow with what he has charged: flames that cling to the blade and lean
## with its way, before him and behind; tongues that tear off, embers, thin smoke and heat in the air over it; the trail along the
## blade's way down; and on the floor the burst, the low fire to both sides, sparks, grit, smoke and a glow that dies away. The
## heat in the steel itself is his slash sheets (Effects.BURN_TRAILS), the light on the fighters the shader's (FramePlayer.set_fire).
## The flames end with the blow; only embers and smoke outlive it. The pictures (art/fx/knight/fire.png, made by
## tools/art/fx/knight_fire.py) are drawn flames and pixelfx frames. Hangs on his FramePlayer as Wisps does. View only.
## The slashes of his side special (CUTS) burn otherwise: tongues along the blade, as it is drawn, that stream back against its way and
## rise when it rests, and the swing itself, laid of tongues where the blade went, white at the blade, torn and dark at its tail. Many
## tongues are one fire: all their rims are drawn first, their hearts last (art/fx/knight/tongues.png, tools/art/fx/knight_tongues.py).
## His steel glows as long as it burns: his own blade as hot iron over each drawing (heat.png, tools/art/fx/knight_heat.py). Its point draws
## a bright line on the way it really takes, the outer blade a red sheet behind that (_tips). While he draws it back it heats, embers rise
## and its point leaves a thin dark trail (_drawn_back), the more the heavier the blow. Lighting on Simple: no sheet, half the sparks.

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
## The slashes of his side special: which one of the chain, which way the sparks fly, and the ticks the blade goes over in one step: how far
## the swing bends before him (view px, up -; none: the short way round) and how strong it burns.
const CUTS := {
	"sspecial": [1, Vector2(1, 0.1), {18: [27.0, 1.0]}],
	"slash_2": [2, Vector2(1, 0.1), {15: [0.0, 0.9]}],
	"slash_3": [3, Vector2(1, 0.1), {16: [24.0, 1.0]}],
	"slash_4": [4, Vector2(1, 0.0), {22: [38.0, 1.0]}],
	"slash_4_back": [4, Vector2(1, -0.3), {23: [-24.0, 0.8], 24: [30.0, 1.0]}],
	"slash_4_up": [4, Vector2(0.15, -1), {22: [0.0, 1.0]}],
	"slash_4_down": [4, Vector2(0.9, 0.3), {22: [0.0, 1.0]}],
	"sspecial_air": [3, Vector2(1, -0.7), {12: [0.0, 0.9]}],  # the thrust: its point draws its line as long as it flies
}
const FLIES := 13  # ticks the thrust strikes on
const THRUST_FULL := 30.0  # ticks he can hold it
const CUT_LAMPS: PackedFloat32Array = [0.34, 0.42, 0.52, 0.75]  # how bright each slash of the chain is
const CUT_HIGH: PackedFloat32Array = [0.7, 0.82, 0.95, 1.2]  # and how large its flames
const SWUNG := 30.0  # view px its point goes in a tick: from here on the swing burns
const SLOTS := 13  # tongues along the blade
const TIP_LIFE := 13.0  # ticks the line of the point stands
const BACK_LIFE := 10.0  # and the thin one of the blade drawn back
const SHEET: Array[Color] = [Color("#a3130c"), Color("#f0401a")]  # the red behind the line, inner and outer
const LINE: PackedFloat32Array = [1.0, 0.62, 0.3]  # how wide its rim, orange and gold are
const FASTEST := 15.0  # view px a tick, what the flames stream by at most
## By how much of a tongue's life is over: its rim, orange, yellow and heart; clear: no more of it.
const HEAT: Array = [[Color("#d8481c"), Color("#ff8a2a"), Color("#ffd257"), Color("#fff6d0")], [Color("#b5341a"), Color("#ff8a2a"), Color("#ffc23d"), Color("#ffe58a")],
	[Color("#8a1f17"), Color("#e2601f"), Color("#ff9a30"), Color.TRANSPARENT], [Color("#8a1f17"), Color("#d8481c"), Color("#ff8a2a"), Color.TRANSPARENT],
	[Color("#6a1814"), Color("#b5341a"), Color("#e2601f"), Color.TRANSPARENT]]

static var _tex: Texture2D = null
static var _tongue_tex: Texture2D = null
static var _heat_tex: Texture2D = null
static var _heats: Dictionary = {}  # "sheet,x,y" of his drawing -> [x, y, w, h, left, top], from its corner (heat.json)
static var _tongues: Dictionary = {}  # long, shapes, ways, layers, rects (tongues.json)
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
var _flames: Array[Dictionary] = []  # the swing, tongue by tongue: {at, v, way (its angle), long, shape, age, life, front}
var _tips: Array[Dictionary] = []  # the way of the point, close together, the oldest first: {tip, inner, age, behind, thin (how wide it is laid), with_him}
var _licks: Array = []  # tongues over the corner where the swing ends at the point, as _held
var _swept := Vector2.ZERO  # which way the point came there
var _low := Vector2.ZERO  # where the point was as the thrust began, as _blade
var _way := Vector2.ZERO  # how far he went this step
var _drawn_back: Array[Dictionary] = []  # its way back before the blow: {tip, age}
var _grow := 0.0  # how near the blow is, 0 to 1
var _heat := Sprite2D.new()  # the glowing blade, on his drawing
var _hot := 0.0  # how hot it is, 0 steel
var _held: Array = []  # the tongues on the blade this tick: [at, way, long, shape, how burnt]
var _speeds: Array[Vector2] = []  # how fast the blade goes under each, view px a tick, a little late
var _steel_was: Array[Vector2] = []  # the blade a step ago, view px in the world
var _posed: Array[Vector2] = []  # the blade of the drawing a step ago
var _cut := 0  # which slash of his side special is out, 0 none
var _steel: Array[Vector2] = []  # and its blade, as _blade
var _burns := 0.0  # how it burns
var _drew := false  # something of it was there a step ago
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
	_heat.texture = _heat_tex
	_heat.centered = false
	_heat.region_enabled = true
	_heat.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_heat.visible = false
	of.body.add_child(_heat)


## Read before the fight.
static func warm() -> void:
	if _tex != null or not ResourceLoader.exists(DIR + "fire.png"):
		return
	_tex = load(DIR + "fire.png")
	_parts = JSON.parse_string(FileAccess.get_file_as_string(DIR + "fire.json")).parts
	_tongue_tex = load(DIR + "tongues.png")
	_tongues = JSON.parse_string(FileAccess.get_file_as_string(DIR + "tongues.json"))
	_heat_tex = load(DIR + "heat.png")
	_heats = JSON.parse_string(FileAccess.get_file_as_string(DIR + "heat.json")).cells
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
	for n: Node2D in [drawn.fire, drawn.fire._back, drawn.fire._heat]:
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
		var t: int = f.state_frame - _struck(cut)
		var burns: float = (0.12 + 0.05 * cut[0] * _grown(f)) * _burning_down(f)  # the blade burns before and after
		return [Vector2(f.x, f.y) / Fighter.SUB + (Vector2(31.0 * f.facing, -39.0) if t >= 0 else Vector2(-14.0 * f.facing, -48.0)), maxf(burns, CUT_LAMPS[cut[0] - 1] * clampf(1.0 - t / 18.0, 0.0, 1.0) if t >= 0 else 0.0)]
	if not _doing(f) or f.charge < Effects.BURN_STEPS[0]:
		return [Vector2.ZERO, 0.0]
	var step := step_of(f.charge)
	var power: float = remap(f.charge, 18, 45, 0.12, 0.3) if step == 1 else (0.62 if step == 2 else 0.9)
	var at := Vector2(0.0, -58.0)
	if f.state_frame >= HIT:
		power *= maxf(0.0, 1.0 - (f.state_frame - HIT) / 26.0)
		at = Vector2(Effects.BURN_AT * f.facing, -6.0)
	return [Vector2(f.x, f.y) / Fighter.SUB + at, power]


## The tick the blade comes down on.
static func _struck(cut: Array) -> int:
	return cut[2].keys()[-1]


## How far his wind-up is, 0 to 1 as the blade strikes; the thrust's grows on as he holds it.
static func _grown(f: Fighter) -> float:
	var hits: int = _struck(_cutting(f))
	if f._now().hold_at >= 0 and f.state_frame < hits:
		return 0.5 * f.state_frame / (hits - 1.0) + 0.5 * minf(1.0, f.charge / THRUST_FULL)
	return clampf(f.state_frame / (hits - 2.0), 0.0, 1.0)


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
		_flames.clear()
		_tips.clear()
		_drawn_back.clear()
		_steel_was.clear()
		_frame = sim.frame - 1
		_at = drawn.position
	var way: Vector2 = drawn.position - _at
	_at = drawn.position
	_way = way if way.length() < JUMP else Vector2.ZERO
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
	_glow(drawn, f, anim, t)
	_was = f.state_frame if on else 0
	_frame = maxi(sim.frame, _frame)
	var burns: bool = on or _cut > 0 or _power > 0.0 or _trail >= 0 or not (_motes.is_empty() and _marks.is_empty() and _flames.is_empty() and _tips.is_empty() and _drawn_back.is_empty() and _held.is_empty() and _licks.is_empty())
	if burns or _drew:  # once more after the last of it, to clear it
		queue_redraw()
		_back.queue_redraw()
	_drew = burns


## His blade as glowing iron on the drawing he is shown in. It heats quickly and cools with the fire, darker as it does.
func _glow(drawn: FramePlayer, f: Fighter, anim: String, t: int) -> void:
	var cell: Array = []
	var r: Array = []
	if not _cutting(f).is_empty() and drawn.anims.has(anim) and drawn.anims[anim].has("rects"):
		r = drawn.anims[anim].rects[FramePlayer.frame_at(drawn.anims[anim], t)]
		cell = _heats.get("%d,%d,%d" % [r[0], r[1], r[2]], [])
	_heat.visible = not cell.is_empty() and _hot > 0.0
	if _heat.visible:
		_heat.region_rect = Rect2(cell[0], cell[1], cell[2], cell[3])
		_heat.offset = Vector2(r[5] + cell[4], r[6] + cell[5])
		var white: float = 1.0 + 0.09 * _cut * _grow * _grow if f.state_frame < _struck(_cutting(f)) else 1.0  # hottest just before the blow
		_heat.modulate = modulate * Color(white, white * lerpf(0.55, 1.0, _hot), white * lerpf(0.4, 1.0, _hot), _hot)


## The slashes of his side special: the blade burns and leaves its swing, and a foe they strike throws sparks where he is struck.
func _slash(drawn: FramePlayer, f: Fighter, sim: Sim, i: int, anim: String, t: int) -> void:
	var cut := _cutting(f)
	var still: bool = _cut_was == Vector2i(f.move, f.state_frame)
	_cut_was = Vector2i(f.move, f.state_frame) if not cut.is_empty() else Vector2i(-1, 0)
	_steel.clear()
	_held.clear()
	_licks.clear()
	_cut = 0
	_grow = 0.0 if cut.is_empty() else _grown(f)
	var hot: float = 0.0 if cut.is_empty() else minf(lerpf(0.35, 1.0, _grow), clampf((f._now().len - 1 - f.state_frame) / 9.0, 0.0, 1.0))
	_hot = move_toward(_hot, hot, 0.25 if hot > _hot or cut.is_empty() else 0.12)
	if cut.is_empty() or not drawn.anims.has(anim) or not drawn.anims[anim].has("blades"):
		_steel_was.clear()
		_drawn_back.clear()
		return
	_cut = cut[0]
	if f.state_frame == 0 and not still:  # the last swing goes out before the next
		for m in _flames:
			m.age += 2.0
		for m in _tips:
			m.age += 3.0
		_tips = _tips.filter(func(m: Dictionary) -> bool: return m.age < TIP_LIFE)
	for e in sim.events:
		if e.type == "hit" and int(e.get("attacker", -1)) == i:
			var at := Vector2(e.x, e.y) / Fighter.SUB * 2.0
			_burning[int(e.target)] = 12 + 7 * _cut
			for k in 6 + 4 * _cut:
				_spark(at, cut[1] * _dice.randf_range(0.6, 3.4) + Vector2(0, _dice.randf_range(-1.6, 1.0)))
			for k in 7 if _cut == 4 else 0:  # the last one blows them out through him
				var way: Vector2 = (cut[1] * Vector2(_face, 1)).normalized().rotated(_dice.randf_range(-0.45, 0.45))
				_flames.append({at = at + way * _dice.randf_range(4.0, 22.0) + way.orthogonal() * _dice.randf_range(-12.0, 12.0), v = way * _dice.randf_range(1.6, 3.2), way = way.angle(), long = _dice.randf_range(11.0, 25.0), shape = k, age = 0.0, life = _dice.randf_range(9.0, 14.0), front = true})
	var b: Array = drawn.anims[anim].blades[FramePlayer.frame_at(drawn.anims[anim], t)]
	var posed: Array[Vector2] = [Vector2(b[0], b[1]), Vector2(b[2], b[3])]
	var redrawn: bool = posed != _posed
	_posed = posed
	_steel = posed.duplicate()
	_burns = _burning_down(f)
	var now: Array[Vector2] = [_at + _steel[0] * Vector2(_face, 1), _at + _steel[1] * Vector2(_face, 1)]
	if f.hitlag > 0 and still and not _steel_was.is_empty():  # he trembles, his fire does not
		now = _steel_was
	elif not _steel_was.is_empty() and _steel_was[1] != now[1] and _steel_was[1].distance_to(now[1]) < JUMP * 2.0:
		var how: Array = cut[2].get(f.state_frame, [0.0, 0.0])  # back over his head: embers alone
		var since: int = f.state_frame - _struck(cut)
		var thrust: bool = f._now().hold_at >= 0
		if _steel_was[1].distance_to(now[1]) > SWUNG and (since <= 0 or not thrust):
			_swing(_steel_was[0], _steel_was[1] - _steel_was[0], now[0], now[1] - now[0], how[0], how[1])
		if since == 0:
			_drawn_back.clear()
			_low = _steel[1]
		if thrust and since > 0:  # its swing upward goes with him, a streak of its own stays where he flew
			for m in _tips:
				if m.with_him:
					var kept: Vector2 = _way * (1.0 - 0.5 * m.age / TIP_LIFE)  # the older, the more it hangs back
					m.tip += kept
					m.inner += kept
			if redrawn and since < FLIES:
				_crest(now)
			if since >= 5 and since < FLIES and _way.length() > 4.0:
				_streak(now)
		elif since == 0 and not thrust:
			_trace(_between.bind(_steel_was[0], _steel_was[1] - _steel_was[0], now[0], now[1] - now[0], how[0]), 0.25, 8.0)
		elif since > 0 and since <= 3 and not thrust:
			_trace(_between.bind(_steel_was[0], _steel_was[1] - _steel_was[0], now[0], now[1] - now[0], 0.0), 0.0, 0.0, 3.0)  # it swings out
		elif since < -1 and redrawn and _tips.is_empty():
			_draw_back(_between.bind(_steel_was[0], _steel_was[1] - _steel_was[0], now[0], now[1] - now[0], 0.0))
	_burn(now)
	_steel_was = now
	var out: int = f.state_frame - _struck(cut)
	if out >= 0 and out < 6 and f._now().hold_at < 0:
		for k in 4:
			var beat: int = _frame / 3 + k * 5
			_licks.append([now[0].lerp(now[1], 0.76 + 0.08 * k) - _swept * 3.0, (_swept * (0.5 + 0.5 * _rough(beat)) + (now[1] - now[0]).normalized() * 0.3 * k).angle(),
				(8.0 + 10.0 * _rough(beat * 3)) * CUT_HIGH[_cut - 1] * (1.0 - out / 7.0), beat, 0.1 + 0.4 * _rough(beat * 7)])
	if out >= 0 and out < 5 and f.hitlag == 0:
		for k in 2 + _cut + int(_cut == 4) * 2:
			_spark(now[0].lerp(now[1], _dice.randf_range(0.7, 1.0)), cut[1] * _dice.randf_range(0.8, 2.8) + Vector2(0, _dice.randf_range(-1.1, 0.4)))


## The tongues on the blade as it is now: against its way, the longer the faster it goes, and up.
func _burn(now: Array[Vector2]) -> void:
	_speeds.resize(SLOTS)
	var big: float = CUT_HIGH[_cut - 1] * lerpf(0.4, 1.0, _burns) * lerpf(0.55, 1.0, _grow)
	for j in SLOTS:
		var u: float = float(j) / (SLOTS - 1)
		var v: Vector2 = (now[0].lerp(now[1], u) - _steel_was[0].lerp(_steel_was[1], u)).limit_length(FASTEST) if not _steel_was.is_empty() else Vector2.ZERO
		_speeds[j] = _speeds[j].lerp(v, 0.6 if v.length() > _speeds[j].length() else 0.22)
		var fast: float = _speeds[j].length()
		var beat: int = (_frame + j * 5) / 3  # each has its own time
		var way := Vector2(_rough(j * 7 + beat) - 0.5, -2.6) - _speeds[j] * 0.55
		var long: float = (12.0 + 1.7 * fast) * (0.45 + 0.85 * _rough(j * 31 + beat * 3)) * big * (1.0 - 0.35 * absf(u - 0.6))
		_held.append([now[0].lerp(now[1], 0.14 + 0.86 * u), way.angle(), long, beat + j, 0.05 + 0.45 * _rough(j + beat * 17) * (1.0 - minf(1.0, fast / 8.0))])
	if _dice.randf() < 0.35 * _burns + (0.14 * _cut * _grow if _tips.is_empty() else 0.0):  # an ember; more of them as it heats
		_loose("", now[0].lerp(now[1], _dice.randf_range(0.2, 1.0)), Vector2(_dice.randf_range(-0.3, 0.3), _dice.randf_range(-1.0, -0.4)) - _speeds[8] * 0.1, 0, _dice.randf() < 0.5)
	if _dice.randf() < 0.3 * big:  # a tongue that tears off
		var j := _dice.randi_range(4, SLOTS - 1)
		_flames.append({at = now[0].lerp(now[1], float(j) / (SLOTS - 1)) - _speeds[j] - Vector2(0, 6), v = Vector2(-_speeds[j].x * 0.12, -1.1), way = (Vector2(0, -2.6) - _speeds[j] * 0.5).angle(),
			long = 10.0 * big, shape = _dice.randi() % 3, age = 2.0, life = 9.0, front = false})


## 0 to 1, always the same for `n`.
static func _rough(n: int) -> float:
	return fposmod(sin(n * 12.9898) * 43758.5453, 1.0)


## The blade [hilt, the point off it] at `u` of its way from one drawing to the next.
static func _between(u: float, hilt: Vector2, off: Vector2, hilt_to: Vector2, off_to: Vector2, bend: float) -> Array:
	if bend != 0.0:
		return [hilt.lerp(hilt_to, u), off.lerp(off_to, (1.0 - cos(PI * u)) / 2.0) + Vector2(0, bend * sin(PI * u))]
	var turn: float = wrapf(off_to.angle() - off.angle(), -PI, PI)
	return [hilt.lerp(hilt_to, u), Vector2.from_angle(off.angle() + turn * u) * lerpf(off.length(), off_to.length(), u)]


## How long the way of its point is.
static func _far(blade: Callable) -> float:
	var far := 0.0
	var was: Array = blade.call(0.0)
	for k in 12:
		var b: Array = blade.call((k + 1) / 12.0)
		far += Vector2(b[0] + b[1]).distance_to(was[0] + was[1])
		was = b
	return far


## Before his helmet or his body: what burns there passes behind him.
func _over_him(at: Vector2) -> bool:
	return absf(at.x - _at.x) < 36.0 and at.y > _at.y - 125.0


## The thin dark trail of its point on the way back.
func _draw_back(blade: Callable) -> void:
	var n: int = maxi(1, ceili(_far(blade) / 1.5))
	for k in n:
		var b: Array = blade.call((k + 1.0) / n)
		_drawn_back.append({tip = b[0] + b[1], age = 3.0 * (1.0 - (k + 1.0) / n)})


## The line its point draws on that way, from `from` on, and the sparks it sheds: laid `old` ticks old at the blade, `spread` more at its tail.
## The blow's own (from > 0) bends in and thins where it ends, so it runs into the blade and makes no corner with it.
func _trace(blade: Callable, from: float, spread: float, old := 0.0) -> void:
	if from > 0.0:
		var last: Array = blade.call(1.0)
		var before: Array = blade.call(0.95)
		_swept = (last[0] + last[1] - before[0] - before[1]).normalized()
	var n: int = maxi(1, ceili(_far(blade) / 1.5))
	var sparks: float = (9.0 + 4.5 * _cut + 6.0 * int(_cut == 4) if from > 0.0 else 3.0 + _cut) * (1.0 if Lighting.level() == Lighting.FULL else 0.5)
	for k in n:
		var u: float = lerpf(from, 1.0, (k + 1.0) / n)
		var b: Array = blade.call(u)
		var tip: Vector2 = b[0] + b[1]
		var behind: bool = _over_him(tip) and (tip.x - _at.x) * _face > 6.0
		if _over_him(tip) and not behind:  # it shows from where it has left him, on the side he swings to; before his chest it passes behind him
			if from > 0.0:
				_tips.clear()
			continue
		var ends: float = clampf((u - 0.7) / 0.3, 0.0, 1.0) if from > 0.0 else 0.0
		_tips.append({behind = behind, with_him = false, thin = 1.0 - 0.65 * ends, tip = tip - b[1] * 0.24 * ends * ends, inner = b[0] + b[1] * 0.5, age = old + (1.0 - u) / (1.0 - from) * spread})
		if _dice.randf() < sparks / n:
			var b_was: Array = blade.call(maxf(0.0, u - 0.04))
			var way: Vector2 = (tip - b_was[0] - b_was[1]).normalized()
			_motes.append({at = tip, v = way.rotated(_dice.randf_range(-0.35, 0.35)) * _dice.randf_range(1.2, 4.2), part = "", age = 0, ticks = 0, front = true, fall = 0.09,
				life = _dice.randi_range(9, 18), size = 2.0})


## The swing of the thrust, from where it began up to the point: one curve that bends before him and runs into the blade. Laid anew
## with each drawing, so it has no knee.
func _crest(now: Array[Vector2]) -> void:
	_tips.clear()
	var low: Vector2 = _at + _low * Vector2(_face, 1)
	var off: Vector2 = now[1] - now[0]
	var out: Vector2 = Vector2(_face, 0) * low.distance_to(now[1]) * 0.27
	var n: int = maxi(1, ceili(low.distance_to(now[1]) * 1.2 / 1.5))
	for k in n:
		var u: float = (k + 1.0) / n
		var tip: Vector2 = low.bezier_interpolate(low.lerp(now[1], 0.35) + out, low.lerp(now[1], 0.8) + out, now[1] - off * 0.2, u)
		_tips.append({behind = false, with_him = true, thin = 1.0 - 0.6 * clampf((u - 0.7) / 0.3, 0.0, 1.0), tip = tip, inner = tip.lerp(now[0], 0.45), age = (1.0 - u) * 9.0})
		if _dice.randf() < 6.0 / n:
			_spark(tip, Vector2(_dice.randf_range(0.4, 2.0), _dice.randf_range(-1.6, 0.2)))


## Behind the flying blade, under its edge: short and thin, along the way he flies.
func _streak(now: Array[Vector2]) -> void:
	var along: Vector2 = (now[1] - now[0]).normalized()
	var at: Vector2 = now[0].lerp(now[1], 0.7) - along.orthogonal() * 6.0 * _face
	var n: int = ceili(_way.length() / 1.5)
	for k in n:
		var p: Vector2 = at - _way * (1.0 - (k + 1.0) / n)
		_tips.append({behind = true, with_him = false, thin = 0.85, tip = p, inner = p, age = 5.0 - (k + 1.0) / n})


## The blade went over from one drawing to the next (`hilt` and what the point is off it): the fire it leaves on its way, the oldest where it
## began. Bent before him by `bend`, or round the short way.
func _swing(hilt: Vector2, off: Vector2, hilt_to: Vector2, off_to: Vector2, bend: float, strong: float) -> void:
	var big: float = CUT_HIGH[_cut - 1]
	var blade := _between.bind(hilt, off, hilt_to, off_to, bend)
	var n: int = maxi(3, int(_far(blade) / 8.0))
	var from: float = 0.4 if bend >= 30.0 else 0.3  # how far on it begins to burn
	for k in n:
		var u: float = (k + 0.4 + _dice.randf() * 0.6) / n
		if u < from:
			continue
		var b: Array = blade.call(u)
		var before: Array = blade.call(maxf(0.0, u - 0.2))
		var after: Array = blade.call(minf(1.0, u + 0.04))
		var way: Vector2 = ((after[0] + after[1]) - (before[0] + before[1])).normalized()
		var out: Vector2 = (b[1] as Vector2).normalized()
		for along: float in ([0.99, 0.86, 0.72] if strong > 0.0 else []):
			if along < 0.9 and u < (1.15 - along) * 0.9 + 0.05:  # broad at the blade, thin at the tail
				continue
			# no two begin, drift or die alike, or they go out together as one block
			var at: Vector2 = b[0] + b[1] * (along + _dice.randf_range(-0.2, 0.06)) + Vector2(_dice.randf_range(-7, 7), _dice.randf_range(-7, 7)) * big
			_flames.append({at = at,
				v = way * _dice.randf_range(0.2, 1.9) * strong + Vector2(_dice.randf_range(-0.5, 0.5), _dice.randf_range(-0.7, 0.3)),
				way = (out * 0.22 - way - Vector2(0, 0.15)).angle() + _dice.randf_range(-0.5, 0.5),
				long = (10.0 + 27.0 * u * u) * big * _dice.randf_range(0.5, 1.3) * strong, shape = _dice.randi() % 3,
				age = (1.0 - u) * 6.0, life = (3.6 + 1.1 * _cut) * strong * _dice.randf_range(0.55, 1.75), front = bend >= 0.0 and (bend < 30.0 or u > 0.64) and not _over_him(at)})  # the widest ones pass behind him: no stripe across his belt
		if _dice.randf() < 0.5 * big:  # embers thrown outward
			_motes.append({at = b[0] + b[1], v = way * _dice.randf_range(0.6, 3.0) + out * _dice.randf_range(0.2, 1.4) + Vector2(0, _dice.randf_range(-1.2, 0.3)), part = "",
				age = 0, ticks = 0, front = true, fall = 0.06, life = _dice.randi_range(12, 26)})
		if _dice.randf() < 0.1 * strong * _cut:  # and thin smoke where it went
			_loose("puff_%d" % _dice.randi_range(1, 2), b[0] + b[1] * 0.9, way * 0.4 + Vector2(0, -0.4), 3, false)


## One that falls in a small arc and goes out; `v` turned right.
func _spark(at: Vector2, v: Vector2) -> void:
	_motes.append({at = at, v = Vector2(v.x * _face, v.y), part = "", age = 0, ticks = 0, front = true, fall = 0.07, life = _dice.randi_range(10, 22)})


func _age(f: Fighter, on: bool) -> void:
	var slow: float = 1.0 if f.hitlag == 0 else 0.5  # it burns on in a hit's freeze, slower
	for m in _flames:
		m.age += slow
		m.at += m.v * slow
		m.v = Vector2(m.v.x * 0.86, m.v.y * 0.9 - 0.1 * slow)
		if m.age >= m.life and _dice.randf() < 0.3:  # the last of it is an ember
			_loose("", m.at, m.v * 0.5 + Vector2(_dice.randf_range(-0.4, 0.4), -0.4), 0, m.front)
	_flames = _flames.filter(func(m: Dictionary) -> bool: return m.age < m.life)
	if f.hitlag == 0:
		for m in _tips:
			m.age += 1.0
		_tips = _tips.filter(func(m: Dictionary) -> bool: return m.age < TIP_LIFE)
		for m in _drawn_back:
			m.age += 1.0
		_drawn_back = _drawn_back.filter(func(m: Dictionary) -> bool: return m.age < BACK_LIFE)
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
			var size: float = m.get("size", 1.0)
			canvas.draw_rect(Rect2(m.at.round(), Vector2(size, size)), EMBERS[maxi(int(size), m.age * EMBERS.size() / m.life) if size > 1.0 else m.age * EMBERS.size() / m.life])
	if behind:
		_line_back(canvas)
	_lay(canvas, behind)
	if Lighting.level() == Lighting.FULL:
		_sheet(canvas, behind)
	_line(canvas, behind)
	if not behind:
		_put_tongues(canvas, _licks)
	if _step >= 2 and _trail < 0 and _was < HIT and not _blade.is_empty():
		_on_blade(canvas, behind)
	if _trail >= 0 and not behind:
		if _step == 3 and _trail > 0:
			_put(canvas, "trail", _trail - 1, _at, _face, 0.5)
		_put(canvas, "trail", _trail, _at, _face, 1.0)


## The red the outer blade leaves behind the line, over the flames: dark and clear at its inner edge, bright at the point, thinner with age.
func _sheet(canvas: Node2D, behind: bool) -> void:
	for k in range(4, _tips.size(), 4):
		var a: Dictionary = _tips[k - 4]
		var b: Dictionary = _tips[k]
		if b.behind != behind or b.inner == b.tip or a.inner == a.tip or (a.tip as Vector2).distance_to(b.tip) > 20.0:
			continue
		var old: float = sqrt(1.0 - a.age / TIP_LIFE)
		var new: float = sqrt(1.0 - b.age / TIP_LIFE)
		var a_mid: Vector2 = (a.inner as Vector2).lerp(a.tip, 0.55)
		var b_mid: Vector2 = (b.inner as Vector2).lerp(b.tip, 0.55)
		canvas.draw_primitive([a.inner, b.inner, b_mid, a_mid], [Color(SHEET[0], 0), Color(SHEET[0], 0), Color(SHEET[0], new * 0.75), Color(SHEET[0], old * 0.75)], [])
		canvas.draw_primitive([a_mid, b_mid, b.tip, a.tip], [Color(SHEET[0], old * 0.75), Color(SHEET[0], new * 0.75), Color(SHEET[1], new * 0.9), Color(SHEET[1], old * 0.9)], [])


## The line of the point: gold at the blade, orange, deep red and thin at its old end. The rims first.
func _line(canvas: Node2D, behind: bool) -> void:
	var tips := PackedVector2Array()
	var fresh := PackedFloat64Array()
	var full := PackedFloat64Array()  # how wide each is
	for m in _tips:
		if m.behind == behind:
			tips.append(m.tip)
			fresh.append(1.0 - m.age / TIP_LIFE)
			full.append(fresh[-1] * (6.4 if _cut < 4 else 8.0) * m.thin)
	for layer in 3:
		for k in tips.size():
			var wide: int = ceili(full[k] * LINE[layer])
			if layer > 0 and wide < 2:
				continue
			var size := Vector2(wide, wide)
			canvas.draw_rect(Rect2((tips[k] - size / 2.0).round(), size), EMBERS[clampi(3 - layer + int((1.0 - fresh[k]) * 3.0), 0, 4)])


## The trail of the blade drawn back, thin and dark; gone as the swing starts.
func _line_back(canvas: Node2D) -> void:
	if _cut == 0 or _drawn_back.is_empty():
		return
	var strong: float = (0.16 + 0.08 * _cut) * minf(1.0, (1.0 - _grow) * 5.0 + 0.2)
	for m in _drawn_back:
		var fresh: float = 1.0 - m.age / BACK_LIFE
		var wide: int = ceili(fresh * (2.0 if _cut < 4 else 3.4))
		canvas.draw_rect(Rect2(((m.tip as Vector2) - Vector2(wide, wide) / 2.0).round(), Vector2(wide, wide)), Color(EMBERS[3 if fresh > 0.6 else 4], strong))


## The swing and the tongues on the blade as one fire: first the rims of all, then all of the next layer.
func _lay(canvas: Node2D, behind: bool) -> void:
	var all: Array = []
	for m in _flames:
		if m.front != behind:
			var over: float = m.age / m.life
			# it gets short and thin from its root on, so gaps open between them
			all.append([m.at + Vector2.from_angle(m.way) * m.long * 0.5 * over * over, m.way, m.long * (1.0 - 0.85 * over), m.shape, over])
	for j in _held.size():
		var h: Array = _held[j]
		if behind:
			all.append(h)
		elif j % 3 == 2:  # a few lick round the edge
			all.append([h[0], h[1], h[2] * 0.45, h[3] + 1, h[4] + 0.15])
	_put_tongues(canvas, all)


func _put_tongues(canvas: Node2D, all: Array) -> void:
	var seen: Array = []  # [at, colours, its first cell]
	for h: Array in all:
		if h[2] >= 3.0:
			seen.append([(h[0] as Vector2).round(), HEAT[clampi(int(h[4] * 5.0), 0, 4)], _tongue(h[2], h[3], h[1])])
	var rects: Array = _tongues.rects if not seen.is_empty() else []
	for layer in 4:
		for h: Array in seen:
			var c: Color = h[1][layer]
			if c.a > 0.0:
				var r: Array = rects[h[2] + layer]
				canvas.draw_texture_rect_region(_tongue_tex, Rect2(h[0] + Vector2(r[4], r[5]), Vector2(r[2], r[3])), Rect2(r[0], r[1], r[2], r[3]), c)


## The first cell of the tongue nearest to these: how long, which shape, lying which way.
static func _tongue(long: float, shape: int, way: float) -> int:
	var size := 0
	var longs: Array = _tongues.long
	for k in range(1, longs.size()):
		if absf(longs[k] - long) < absf(longs[size] - long):
			size = k
	return ((size * int(_tongues.shapes) + shape % int(_tongues.shapes)) * int(_tongues.ways) + posmod(roundi(way / TAU * _tongues.ways), int(_tongues.ways))) * int(_tongues.layers)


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
