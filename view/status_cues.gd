class_name StatusCues
extends RefCounted
## The short sparks and sounds of a fighter's states: a blow his armour takes, a dodge's start and a blow that passed it, a full
## charge, a tech, a shield about to give, a daze, a double jump, a spike, a sweet spot. Real pixelfx sheets of view/effects.gd,
## each from the drawing past its star (FROM). What lasts is on his body: view/status_glow.gd. View only.

const FROM := {"shield_ring": 3, "ledge_catch": 2, "shield_break": 4}
const STAY := 9  # frames a ring lives
const HOT := Color(1.0, 0.80, 0.55)  # the armour's ring: its orange, lighter
const LIME := Color(0.62, 0.95, 0.35)
const CREAM := Color(1.0, 0.95, 0.82)
const DAZED := Color(0.62, 0.50, 0.20)  # old gold
const SWEET_KB := 105  # most clean blows are a sweet spot: only the strong ones get the sign
const DAZE_EVERY := 7  # frames between two twinkles round a dazed head
const DAZE_LAP := 56.0
const CHEST := Vector2(0.0, -22.0)  # world px from his feet

var fx: Effects
var struck: Dictionary = {}  # fighter -> {frame, key}: the last blow his armour took
var _dodged: Array[bool] = []  # he was safe in a dodge at the last step
var _passed: Array[bool] = []  # and a blow has passed this dodge
var _full: Array[bool] = []
var _weak: Array[bool] = []
var _jumps: PackedInt32Array = []


func _init(effects: Effects) -> void:
	fx = effects


## Whether event `e` is a blow that armour took: it hurts and does not move him.
static func on_armour(e: Dictionary, fighters: Array) -> bool:
	var t: int = int(e.get("target", -1))
	if not e.has("move") or int(e.damage) <= 0 or int(e.kb) != 0 or t < 0 or t >= fighters.size():
		return false
	var g: Fighter = fighters[t]
	return g.powered() or (g.clanks() and g._now() != null and g._now().armour_from >= 0)


## In place of the hit's own mark and sounds (Effects._hit).
func armour_hit(e: Dictionary, at: Vector2) -> void:
	var t: int = int(e.target)
	struck[t] = {frame = int(e.get("f", fx._frame)), key = e.get("key")}
	_ring("shield_ring", at, Color(HOT, 0.65), 0.6)
	fx._play("thump", 3.0, t, at, 0.62)
	fx._play("clank", -4.0, t, at, 0.55)
	fx._shake(Effects.SHAKES[2], Vector2.DOWN, t)


## Frames since fighter i's armour took a blow, -1 for none.
func flash(i: int, frame: int) -> int:
	return frame - int(struck[i].frame) if struck.has(i) else -1


## The frames fighter i holds his neutral special until it is full; 0: no charge, or one with a sign of its own (the Medjay's sun).
func full_at(i: int, f: Fighter) -> int:
	if f.state != Fighter.State.SPECIAL or not fx._doing(f).begins_with("nspecial") or f._moves.sun >= 0 or f._now().hold_max <= 0:
		return 0
	var loads: Dictionary = Effects.LOADS.get("%s/nspecial" % fx._kind(i), {})
	return int(loads.keys().max()) if not loads.is_empty() else f._now().hold_max


## Once a sim step, after Effects.step().
func heard(events: Array[Dictionary], sim: Sim) -> void:
	var frame: int = sim.frame
	for e in events:
		fx._key = e.get("key")
		var at := Vector2(float(e.get("x", 0)), float(e.get("y", 0))) / Fighter.SUB
		if e.type == "tech":
			if not fx._again(["tech_ring", int(e.player)], int(e.get("f", frame))):
				_ring("ledge_catch", at + (Vector2(0.0, -4.0) if int(e.get("kind", 0)) == 0 else CHEST), Color(LIME, 0.45), 0.5)
		elif e.type == "hit" and int(e.damage) > 0 and int(e.kb) > 0:
			var tags: PackedStringArray = e.get("tags", PackedStringArray())
			if tags.has("meteor"):
				_ring("shield_break", at, Color(StatusGlow.DODGE, 0.5), 0.45, PI / 2.0)
			elif tags.has("sweetspot") and int(e.kb) >= SWEET_KB:
				_ring("ledge_catch", at, Color(CREAM, 0.45), 0.7)
				fx._play("metal_ring", -11.0, int(e.attacker), at, 1.5)
	fx._key = null
	var n: int = sim.fighters.size()
	if _jumps.size() != n:
		for a: Array in [_dodged, _passed, _full, _weak]:
			a.resize(n)
			a.fill(false)
		_jumps.resize(n)
		for i in n:
			_jumps[i] = sim.fighters[i].jumps_left
	for i in n:
		_state(i, sim.fighters[i], sim, frame)


func _state(i: int, f: Fighter, sim: Sim, frame: int) -> void:
	const S := Fighter.State
	var feet := Vector2(f.x, f.y) / Fighter.SUB
	var alive: bool = f.lives > 0 and f.state != S.OUT
	var safe: bool = alive and f._dodging() and f.intangible()
	if safe and not _dodged[i]:
		_passed[i] = false
		if not fx._again(["dodge", i], frame):
			_ring("ledge_catch", feet + CHEST, Color(StatusGlow.DODGE, 0.35 * StatusGlow.tired(f)), 0.45)
	if safe and not _passed[i]:
		var at := _through(i, f, sim)
		if at != Vector2.INF:
			_passed[i] = true
			if not fx._again(["passed", i], frame):
				if fx._sheet("shield_twinkle", at, Color(1, 1, 1, 0.7)):
					fx._fx[-1].scale = 2.0
				fx._play("whiff_light", -5.0, i, at, 1.6)
	_dodged[i] = safe
	var full: bool = alive and StatusGlow.charged(f, full_at(i, f)) >= 1.0
	if full and not _full[i] and not fx._again(["full", i], frame):
		_ring("ledge_catch", feet + CHEST, Color(StatusGlow.CHARGE, 0.45), 0.6)
		fx._play("metal_ring", -13.0, i, feet, 1.25)
	_full[i] = full
	var weak: bool = f.shielding() and f.shield_hp * 3 < f._t.shield_max
	if weak and not _weak[i] and not fx._again(["weak", i], frame):
		fx._play("shield_clank", -3.0, i, feet, 0.7)
	_weak[i] = weak
	if f.state == S.DIZZY and frame % DAZE_EVERY == 0 and not fx._again(["daze", i, frame], frame):
		var turn: float = frame / DAZE_LAP * TAU
		if fx._sheet("shield_twinkle", feet + Vector2(9.0 * cos(turn), 3.0 * sin(turn) - Fighter.HEIGHT_PX * f._t.size / 100.0 - 4.0), Color(DAZED, 0.8)):
			fx._fx[-1].scale = 2.0
	if f.state == S.AIR and f.jumps_left < _jumps[i] and f.vy < 0 and not fx.moving.rules.has("%s/double_jump" % fx._kind(i)) and not fx._again(["air_jump", i], frame):
		if fx._sheet("launch_puff", feet, Color(1, 1, 1, 0.45)):
			fx._fx[-1].dust = i
	_jumps[i] = f.jumps_left


## Where a foe's blow goes through fighter i, in world px; INF: none does. shortcut: thrown things are not looked at, the sim hands out only the blows of bodies.
func _through(i: int, f: Fighter, sim: Sim) -> Vector2:
	for j in sim.fighters.size():
		if j == i or sim._same_team(j, i) or sim.fighters[j].lives <= 0:
			continue
		for b in sim.hitboxes(j):
			for h in f.hurtboxes():
				var near: PackedVector2Array = Geometry2D.get_closest_points_between_segments(Vector2(b[0], b[1]), Vector2(b[2], b[3]), Vector2(h[0], h[1]), Vector2(h[2], h[3]))
				if near[0].distance_to(near[1]) <= b[4] + h[4]:
					return (near[0] + near[1]) / 2.0 / Fighter.SUB
	return Vector2.INF


## A sheet from its first drawing without a star, at `size` of its own.
func _ring(sheet: String, at: Vector2, colour: Color, size: float, turn := 0.0) -> void:
	if not fx._sheet(sheet, at, colour, turn):
		return
	var from: int = int(FROM[sheet]) * int(fx.sheets[sheet].ticks)
	fx._fx[-1].merge({age = from, from = from, life = from + STAY, scale = size}, true)  # it starts old: withdraw() counts from here


## Online: the keys of events a rollback showed but did not make again.
func withdraw(keys: Array) -> void:
	for i: int in struck.keys():
		if struck[i].key != null and keys.has(struck[i].key):
			struck.erase(i)


func clear() -> void:
	struck.clear()
	_jumps.clear()
