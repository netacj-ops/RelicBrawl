class_name Feedback
extends RefCounted
## The small answers to the fight that a platform fighter gives and this one lacked: the tick of a tech and the dust of
## one off a wall or the underside, a wall jump's sound and dust, steam off a fighter at 100 % and more, a twinkle in
## the sky after a KO off the top, the crowd's gasp when someone comes back from the edge of a KO.
## view/effects.gd owns one (Effects.feedback) and lends it its sheets and its voices; view/main.gd feeds it once a
## step, after the effects: effects.feedback.heard(events, sim, camera.confirmed).
## Pictures show at once, each behind Effects._again() and with its event's key, so a rollback neither doubles them
## nor leaves a wrong guess's on screen. Sounds wait for their event's frame to be confirmed (offline: no wait).
## View only: floats are fine, no random numbers.

## Steam (Smash's rage cue): from STEAM_FROM one pale puff at his head every STEAM_EVERY frames, twice as often from
## STEAM_FAST; it rises and thins. Not in stamina mode, where the damage is not what kills.
const STEAM := true
const STEAM_FROM := 100000  # thousandths of a %, as Fighter.percent
const STEAM_FAST := 150000
const STEAM_EVERY := 24
const STEAM_EVERY_FAST := 12
const STEAM_ALPHA := 0.25  # as drawn, the sheet's own alpha counted in
const STEAM_RISE := 0.3  # world px a frame
const STEAM_LIFE := 20
const STEAM_SCALE := 0.5  # the mist sheet is a floor's width: half of it is a head's
const STEAM_ROOM := 8  # places of Effects.MAX_FX it leaves free: steam never pushes a spark out
## The sky twinkle: a KO over the top line that is not his last stock glints once, where he left, a moment later. Not
## where the blood sprays in (Effects.ko_burst): it would come up in the middle of it.
const TWINKLE := true
const TWINKLE_WAIT := 20
const TWINKLE_DOWN := 24.0  # world px under the view's top
const TWINKLE_ALPHA := 0.8
const TWINKLE_DB := -10.0
const TWINKLE_PITCH := 1.5
## The crowd's gasp: launched at GASP_KB or more, within GASP_NEAR px of a side or the bottom blast line, and in
## control again alive: GASP_WAIT frames later, at most once in GASP_EVERY frames.
const GASP := true
const GASP_KB := 120
const GASP_NEAR := 40
const GASP_WAIT := 20
const GASP_DB := -14.0
const GASP_EVERY := 600
const TECH_DB := -8.0  # the tech's tick
const TECH_PITCH := 1.3
const WALLJUMP_DB := 1.0  # the air jump's level (view/sfx.gd MOVE_DB)
const WALL_UP := 16.0  # world px over his feet: where his foot pushes off the wall
const STAMINA := 2  # MatchRules.Mode.STAMINA, by number: the rules class is another part's

var fx: Effects
var teched: Dictionary = {}  # fighter -> his floor tech's event key, while he stands up from it: main.gd shows his "tech" drawing
var _steam: Array[Dictionary] = []  # the puffs still rising: Effects' own records
var _wait: Array[Dictionary] = []  # {slot, db, who, at, pitch, f, key, ok}: sounds whose frame is not confirmed yet
var _later: Array[Dictionary] = []  # {due, what, who, x, lives}: the twinkles and gasps to come
var _flights: Dictionary = {}  # fighter -> {near, key}: launched hard and not in control again yet
var _gasp_at := -GASP_EVERY  # the frame of the last gasp


func _init(effects: Effects = null) -> void:
	fx = effects


## Once a sim step, after Effects.step(): this step's events (online each once, net/rollback.gd take_events) and the
## sim after it. confirmed: the newest frame every peer's input is known for (FightCamera.OFFLINE: all of them).
func _t_heard(events: Array[Dictionary], sim: Sim, confirmed := FightCamera.OFFLINE) -> void:
	var frame: int = sim.frame
	var fighters: Array = sim.fighters
	_steam = _steam.filter(func(p: Dictionary) -> bool: return p.age < p.life)
	for p in _steam:
		p.at.y -= STEAM_RISE
	# a sound waits one more call once its frame is confirmed: the rollback that confirmed it may withdraw it (main.gd asks after the step)
	for s in _wait.filter(func(w: Dictionary) -> bool: return w.ok):
		_sound(s)
	_wait = _wait.filter(func(w: Dictionary) -> bool: return not w.ok)
	for s in _wait:
		s.ok = int(s.f) <= confirmed
	for i: int in teched.keys():
		if i >= fighters.size() or not fighters[i].state in [Fighter.State.GETUP, Fighter.State.GETUP_ROLL_F, Fighter.State.GETUP_ROLL_B]:
			teched.erase(i)
	for e in events:
		var who: int = int(e.get("player", e.get("target", -1)))
		if who < 0 or who >= fighters.size():
			continue
		var f: Fighter = fighters[who]
		var at := Vector2(f.x, f.y) / Fighter.SUB
		var at_frame: int = int(e.get("f", frame))
		match String(e.type):
			"tech":  # kind 0 floor (the landing's own dust is there), 1 wall, 2 underside
				var kind: int = int(e.get("kind", 0))
				if kind == 0:
					teched[who] = e.get("key")
				if kind > 0 and not fx._again(["tech", who], at_frame):
					var away: float = signf(at.x - float(sim.stage.deck_left() + sim.stage.floor_right) / 2.0 / Fighter.SUB)
					_small_dust(at - Vector2(0.0, Fighter.HEIGHT_PX if kind == 2 else 0), PI if kind == 2 else PI / 2.0 * away, e)
				_queue("metal_tick", TECH_DB, who, at, TECH_PITCH, e)
			"walljump":  # side: the face of the stage he left, and so the way he goes; the wall is behind him
				var side: int = int(e.get("side", f.facing))
				if not fx._again(["walljump", who], at_frame):
					_small_dust(at + Vector2(-side * Fighter.WIDTH_PX / 2.0, -WALL_UP), PI / 2.0 * side, e)
				_queue("jump", WALLJUMP_DB, who, at, 1.0, e)
			"hit", "throw":  # a throw launches with an event of its own
				if GASP and e.has("target") and int(e.get("kb", 0)) >= GASP_KB:
					_flights[int(e.target)] = {near = false, key = e.get("key")}
			"ko":  # online it comes only once confirmed
				_flights.erase(who)
				if TWINKLE and int(e.get("line", -1)) == Sim.Line.TOP and int(e.get("lives", 0)) > 0 and not KoShow.takes(e) and not _bled(e):
					_later.append({due = at_frame + TWINKLE_WAIT, what = "twinkle", who = who, x = float(e.get("x", 0)) / Fighter.SUB})
	for t: int in _flights.keys():
		var g: Fighter = fighters[t] if t < fighters.size() else null
		if g == null or g.lives <= 0 or g.state == Fighter.State.OUT or g.state == Fighter.State.RESPAWN:
			_flights.erase(t)
			continue
		if _near(g, sim.stage):
			_flights[t].near = true
		if g.hitlag == 0 and g.stun <= 0:  # in control again
			if _flights[t].near:
				_later.append({due = frame + GASP_WAIT, what = "gasp", who = t, lives = g.lives})
			_flights.erase(t)
	for l in _later.filter(func(d: Dictionary) -> bool: return frame >= int(d.due)):
		var g: Fighter = fighters[int(l.who)] if int(l.who) < fighters.size() else null
		if l.what == "twinkle":
			if not fx._again(["twinkle", l.who], frame) and fx.specks(
					Vector2(clampf(l.x, fx.view.position.x, fx.view.end.x), fx.view.position.y + TWINKLE_DOWN), TWINKLE_ALPHA):
				fx._play("ko_chime", TWINKLE_DB, int(l.who), fx._fx[-1].at, TWINKLE_PITCH)
		elif g != null and g.lives == int(l.lives) and g.state != Fighter.State.OUT and g.state != Fighter.State.RESPAWN \
				and frame - _gasp_at >= GASP_EVERY:  # he lived: the 20 frames are longer than any rollback
			_gasp_at = frame
			fx._play("crowd_gasp", GASP_DB)
	_later = _later.filter(func(d: Dictionary) -> bool: return frame < int(d.due))
	if STEAM and not _stamina(sim):
		for i in fighters.size():
			var f: Fighter = fighters[i]
			if f.percent < STEAM_FROM or f.lives <= 0 or f.state == Fighter.State.OUT or f.state == Fighter.State.RESPAWN:
				continue
			var every: int = STEAM_EVERY_FAST if f.percent >= STEAM_FAST else STEAM_EVERY
			if (frame + i * 7) % every != 0 or fx._fx.size() > Effects.MAX_FX - STEAM_ROOM or fx._again(["steam", i], frame):
				continue
			var a: float = STEAM_ALPHA / maxf(float(fx.sheets.get("mist_pale", {}).get("alpha", 1.0)), 0.01)
			if fx._sheet("mist_pale", Vector2(f.x, f.y - Fighter.HEIGHT) / Fighter.SUB, Color(1, 1, 1, minf(a, 1.0))):
				fx._fx[-1].merge({life = STEAM_LIFE, scale = STEAM_SCALE, steam = i}, true)
				_steam.append(fx._fx[-1])


## True when Effects showed this KO's burst of blood, in the step just before.
func _bled(e: Dictionary) -> bool:
	var at := Vector2(int(e.get("x", 0)), int(e.get("y", 0))) / Fighter.SUB
	return fx._fx.any(func(x: Dictionary) -> bool: return x.has("blast") and at.is_equal_approx(x.blast))


## True when his body is within GASP_NEAR px of a side or the bottom blast line (the top is the sky's twinkle).
static func _near(f: Fighter, stage: Stage) -> bool:
	var d: int = GASP_NEAR * Fighter.SUB
	return f.x - stage.blast_left < d or stage.blast_right - f.x < d or stage.blast_bottom - f.y < d


## Stamina mode (part 2's Sim.rules), read by name so this runs on a sim without it.
static func _stamina(sim: Sim) -> bool:
	var rules: Variant = sim.get(&"rules")
	return rules != null and int(rules.get(&"mode")) == STAMINA


## The landing dust from its soft cells, turned off a wall or the underside, with its event's key.
func _small_dust(at: Vector2, turn: float, e: Dictionary) -> void:
	fx._key = e.get("key")
	if not fx._crowded() and fx._sheet("land_dust", at, Color(1, 1, 1, 0.7), turn):
		fx._fx[-1].age = Effects.SOFT * int(fx.sheets.land_dust.ticks)
		fx._fx[-1].from = fx._fx[-1].age  # it starts old: withdraw() counts from here
	fx._key = null


## A sound from an event: at once offline (no key), else once its frame is confirmed and it was not withdrawn.
func _queue(slot: String, db: float, who: int, at: Vector2, pitch: float, e: Dictionary) -> void:
	var s := {slot = slot, db = db, who = who, at = at, pitch = pitch, f = int(e.get("f", -1)), key = e.get("key"), ok = false}
	if s.key == null:
		_sound(s)
	else:
		_wait.append(s)


func _sound(s: Dictionary) -> void:
	var now: int = fx._frame
	if int(s.f) >= 0:
		fx._frame = int(s.f)  # the take by the event's own frame: every peer hears the same one
	fx._play(s.slot, s.db, s.who, s.at, s.pitch)
	fx._frame = now


## Online: the keys of events a rollback showed but did not make again (Effects.withdraw() passes them on).
func withdraw(keys: Array) -> void:
	_wait = _wait.filter(func(w: Dictionary) -> bool: return not keys.has(w.key))
	fx._fx = fx._fx.filter(func(x: Dictionary) -> bool: return not (x.has("from") and keys.has(x.key)) or x.age - x["from"] >= Effects.WITHDRAW_AGE)
	for t: int in _flights.keys():
		if _flights[t].key != null and keys.has(_flights[t].key):
			_flights.erase(t)
	for i: int in teched.keys():
		if teched[i] != null and keys.has(teched[i]):
			teched.erase(i)


func clear() -> void:
	teched.clear()
	_steam.clear()
	_wait.clear()
	_later.clear()
	_flights.clear()
	_gasp_at = -GASP_EVERY


func heard(events: Array[Dictionary], sim: Sim, confirmed := FightCamera.OFFLINE) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_heard(events, sim, confirmed)
	preload("res://view/_probe.gd").add("feedback.heard", Time.get_ticks_usec() - _t0)
