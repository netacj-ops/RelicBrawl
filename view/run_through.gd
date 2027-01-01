class_name RunThrough
extends Node2D
## The blood of the Highlander's counter (his special "pin"): a burst where the blade goes in, a run down the steel and drops while
## he turns it, a heavy spray the way he tears it out, and what stays on the main floor. The finishing blow's own drawn blood
## (gore_*, view/finisher.gd), and its switch turns this off too. View only.

const ENTRY := 40  # the frames of content/moves/claymore.json "pin"
const TURN := 56
const BOOT := 70
const TEAR := 78
const STAB := 4  # the frames of content/moves/ring_dao.json "kick_off": the Vanguard's blade through the chest of one who stands
const PULL := 38
const POOLS: PackedInt32Array = [44, 60, 74]
const WOUND := Vector2(16, -9)  # world px from the Highlander's ground point, ahead of him
const PRESS := 64
const FALL := 0.38
const MOST := 70  # drops

var _fx: Effects
var _floor: FloorBlood
var _sprays: Array[Dictionary] = []  # {sheet, at, angle, flip, age}
var _drops: Array[Dictionary] = []  # {at, v, off, some, down, age}
var _some := 0
var _bare := false  # nothing flies, and that is drawn
var _dice := RandomNumberGenerator.new()  # its own: the fight's is not touched


func _init(fx: Effects, floor_blood: FloorBlood) -> void:
	_fx = fx
	_floor = floor_blood
	z_index = Doll.Z_SPAN * 5  # over every fighter
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func clear() -> void:
	_sprays.clear()
	_drops.clear()
	queue_redraw()


## The frame of "pin" in which `f` holds somebody, else -1.
static func at(f: Fighter) -> int:
	return f.state_frame if f.state == Fighter.State.SPECIAL and f.move >= 0 and f._moves.names[f.move] == "pin" else -1


## The frame of "kick_off" in which `f` has somebody on his blade, else -1.
static func stab(f: Fighter) -> int:
	return f.state_frame if f.state == Fighter.State.SPECIAL and f.move >= 0 and f._moves.names[f.move] == "kick_off" and (f.partner > 0 or f.hitlag > 0) and f.state_frame <= PULL else -1


## Once a sim step.
func _t_step(sim: Sim) -> void:
	if not Finisher.shows():
		if not _bare or not _sprays.is_empty() or not _drops.is_empty():  # switched off as it flew
			_bare = true
			clear()
		return
	for i in sim.fighters.size():
		var f: Fighter = sim.fighters[i]
		var t := at(f)
		if t >= ENTRY and t <= TEAR and (f.partner > 0 or (t == TEAR and f.hitlag > 0)) and not _fx._again(["run_through", i, t], sim.frame):
			_bleed(sim, f, t)
		t = stab(f)
		if t >= STAB and not _fx._again(["stab", i, t], sim.frame):
			_pierce(sim, f, t)
	_age(sim)


## What flies goes on a step.
func _age(sim: Sim) -> void:
	if _sprays.is_empty() and _drops.is_empty() and _bare:
		return
	_bare = _sprays.is_empty() and _drops.is_empty()
	for s in _sprays:
		if not _waits(s) or s.age < int(_fx.sheets[s.sheet].ticks):  # its second drawing, the fullest, stands in the freeze
			s.age += 1
	_sprays = _sprays.filter(func(s: Dictionary) -> bool: return s.age < int(_fx.sheets[s.sheet].frames) * int(_fx.sheets[s.sheet].ticks))
	for d in _drops:
		if not _waits(d):
			_fly(sim, d)
	_drops = _drops.filter(func(d: Dictionary) -> bool: return d.age < 90 and not (d.down and d.age > 6))
	queue_redraw()


## Held in the blow's freeze (view/gore.gd), one frame less each time it is asked.
func _waits(x: Dictionary) -> bool:
	x.wait = int(x.get("wait", 0)) - 1
	return x.wait >= 0


func _bleed(sim: Sim, f: Fighter, t: int) -> void:
	var face := float(f.facing)
	var wound := Vector2(f.x, f.y) / Fighter.SUB + Vector2(WOUND.x * face, WOUND.y)
	match t:
		ENTRY:
			_spray("gore_burst", wound, Vector2(-0.45 * face, -1.0))
			_spray("gore_fine", wound + Vector2(0, 6), Vector2.RIGHT)
			for k in 9:
				_drop(wound, Vector2(_dice.randf_range(-1.8, 1.8), _dice.randf_range(-4.4, -1.6)))
		TURN:
			_spray("gore_burst", wound, Vector2(0.7 * face, -1.0))
			_spray("gore_spray", wound, Vector2(-0.8 * face, -0.6))
			for k in 8:
				_drop(wound, Vector2(_dice.randf_range(-2.2, 2.2), _dice.randf_range(-3.6, -1.0)))
		PRESS:
			_spray("gore_fine", wound, Vector2(-0.6 * face, -1.0))
		TEAR:
			var way := Vector2(face, -0.75)
			_spray("gore_spray", wound, way)
			_spray("gore_spray", wound + Vector2(6.0 * face, -8.0), way.rotated(-0.3 * face))
			for turn: float in [0.0, -0.4, 0.35]:
				_spray("gore_burst", wound + way * 5.0, way.rotated(turn * face))
			_sprays.append({sheet = "gore_mist", at = wound, angle = 0.0, flip = face, age = 0})
			for k in 26:
				_drop(wound + way * _dice.randf_range(0.0, 14.0), way.rotated(_dice.randf_range(-0.55, 0.7)) * _dice.randf_range(1.5, 6.0))
	if t in POOLS and f.ground == 0 and _floor != null:  # it spreads under him
		_floor.stain(sim.stage, _fx.sheets, Vector2(wound.x + 5.0 * face * (t % 3 - 1), sim.stage.floor_y / float(Fighter.SUB)), 4.0, true, f.x / Fighter.SUB + t)
	if t < TEAR and t > ENTRY:
		var guard: float = 17.0 if t < TURN or t >= BOOT else (8.0 if t < PRESS else 3.0)  # how high it stands over the wound
		if t % (5 if t < TURN else 2) == 0:  # down the steel, from the guard into the wound
			_drop(wound - Vector2(_dice.randf_range(-1.5, 1.5), _dice.randf_range(minf(guard, 4.0), guard)), Vector2(0, 0.4))
		if t % (4 if t < TURN else 2) == 0:
			_drop(wound, Vector2(_dice.randf_range(-1.3, 1.3), _dice.randf_range(-1.8, -0.4) * (1.6 if t >= BOOT else 1.0)))


## Out of the back as the blade comes through, drops off its point while he hangs, a spray after the steel as it slides out.
func _pierce(sim: Sim, f: Fighter, t: int) -> void:
	var face := float(f.facing)
	var x: float = sim.fighters[f.partner - 1].x / float(Fighter.SUB) if f.partner > 0 else f.x / float(Fighter.SUB) + 41.0 * face  # let go: where "carry" had him last
	var chest := Vector2(x, f.y / float(Fighter.SUB) - (26.0 if t < 26 else 29.5))  # as high as the blade is drawn
	var back := chest + Vector2(8.0 * face, 0.0)
	if t == STAB:
		_spray("gore_burst", back, Vector2(face, -0.35))
		_spray("gore_fine", chest - Vector2(6.0 * face, 0.0), Vector2(-face, -0.5))
		for k in 12:
			_drop(back, Vector2(_dice.randf_range(1.2, 4.5) * face, _dice.randf_range(-2.6, 0.2)))
	elif t == PULL:
		_spray("gore_spray", chest, Vector2(-0.8 * face, -0.3))
		_spray("gore_burst", back, Vector2(face, -0.5))
		_sprays.append({sheet = "gore_mist", at = chest, angle = 0.0, flip = face, age = 0})
		for k in 20:
			_drop(chest, Vector2(_dice.randf_range(-2.0, 4.0) * face, _dice.randf_range(-4.0, -0.4)))
	elif t % 4 == 0:
		_drop(back + Vector2(_dice.randf_range(0.0, 9.0) * face, 2.0), Vector2(0, 0.4))
		_drop(chest - Vector2(6.0 * face, 0.0), Vector2(_dice.randf_range(-0.8, 0.2) * face, 0.2))
	if t in [16, 28] and f.ground == 0 and _floor != null:
		_floor.stain(sim.stage, _fx.sheets, Vector2(back.x, sim.stage.floor_y / float(Fighter.SUB)), 4.0, true, f.x / Fighter.SUB + t)


func _spray(sheet: String, from: Vector2, way: Vector2) -> void:
	_sprays.append({sheet = sheet, at = from, angle = snappedf(way.angle(), PI / 12.0), flip = 1.0, age = 0})


func _drop(from: Vector2, v: Vector2) -> void:
	if _drops.size() < MOST:
		_some += 1
		_drops.append({at = from, v = v, some = _some, down = false, age = 0, off = FloorBlood.deep(_fx.stage.id if _fx.stage != null else "", _some)})


func _fly(sim: Sim, d: Dictionary) -> void:
	d.age += 1
	if d.down:
		return
	d.v = Vector2(d.v.x * 0.98, minf(d.v.y + FALL, 7.0))
	var next: Vector2 = d.at + d.v
	var on: int = sim.stage.landing(int(next.x * Fighter.SUB), int(d.at.y * Fighter.SUB), int(next.y * Fighter.SUB)) if d.v.y > 0.0 else -1
	d.at = next
	if on < 0:
		return
	d.at.y = sim.stage.surface_y(on) / float(Fighter.SUB)
	d.down = true
	d.age = 0
	_land(sim, d, on)


func _land(sim: Sim, d: Dictionary, on: int) -> void:
	if on == 0 and _floor != null and int(d.some) % 2 == 0:
		_floor.stain(sim.stage, _fx.sheets, d.at, d.off, false, d.some)


func _draw() -> void:
	for s: Dictionary in _sprays:
		var sheet: Dictionary = _fx.sheets[s.sheet]
		_put(sheet, int(s.age) / int(sheet.ticks), s.at, s.angle, s.flip, s.get("row", 0), s.get("flip_y", 1.0))
	for d: Dictionary in _drops:
		if int(d.get("wait", 0)) > 0:
			continue
		if d.has("cell"):  # a scrap, a tooth, spit (view/gore.gd)
			_put(_fx.sheets.gore_bits, d.cell, d.at, 0.0, 1.0)
			continue
		var sheet: Dictionary = _fx.sheets.gore_splash if d.down else _fx.sheets.gore_drops
		var k: int = int(d.some) * 7 % int(sheet.frames) if d.down else clampi(int(d.v.length() / 9.0 * (sheet.frames - 1)) + int(d.some) % 2, 0, sheet.frames - 1)
		_put(sheet, k, d.at + Vector2(0, d.off / 2.0 * (1.0 if d.down else minf(d.age / 20.0, 1.0))), 0.0 if d.down else snappedf(d.v.angle() + Finisher.LEAN, PI / 12.0), 1.0)


func _put(s: Dictionary, k: int, where: Vector2, angle: float, flip: float, row := 0, flip_y := 1.0) -> void:
	draw_set_transform((where * 2.0).round(), angle, Vector2(Finisher.TEXEL * flip, Finisher.TEXEL * flip_y))
	draw_texture_rect_region(s.tex, Rect2(-s.anchor, s.cell), Rect2(Vector2(k, row) * s.cell, s.cell))


func step(sim: Sim) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_step(sim)
	preload("res://view/_probe.gd").add("run_through.step", Time.get_ticks_usec() - _t0)
