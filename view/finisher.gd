class_name Finisher
extends Node2D
## The blow that ends the match, when it is a really good one (heavy(), QUICK): the cut opens where the blow landed, across
## the waist or down the middle, or he is crushed flat under it, and he blows apart into chunks that fly off. main.gd owns one and steps it. View only.
## In stock it starts with the launch, and only if the flight ahead ends over a line whatever anybody presses
## (flight()); else the KO plays as ever. In stamina the blow is the KO. Online the answer is read from a confirmed
## state, the same for all; until then the loser is only held in the freeze: nothing shown is ever taken back.

const PATH := "res://art/fx/finish/"
const HEAVY := {"huscarl": ["nspecial", "slam", "lift", "heave"], "chief": ["sspecial", "bounce"], "monk": ["sspecial"],
	"knight": ["nspecial", "sspecial", "plunge", "dspecial"]}  # specials: only what deals BIG or more
const CRUSH := {"huscarl": ["slam", "lift", "heave"], "chief": ["bounce"], "knight": ["dspecial", "plunge"]}  # down from above, and every dair
const BIG := 130  # tenths of a %, before the 1 on 1's x1.2
const CLEAN := 90  # % of the move's strongest box it must deal: no weak edge, no first cut, no worn-out move
const QUICK := 12  # frames from the launch to the line at the most: clearly stronger than needed
const CRUSHED := 45  # the same for a crush: whenever it surely kills
const DEEP := 170.0  # world px: how far under him the floor may be, to be crushed on it
const FLAT := 13  # frames until the crushed one bursts; he is held under the blow for SMASHED, then flat on the floor
const SMASHED := 3
const TORN: PackedStringArray = ["monk"]  # no edge: the body bursts at once
const STEEP := 60.0  # degrees from level: from here on the cut goes down the middle

const FREEZE := 12  # stamina: the sim stops on the blow, so the freeze is made here; longer than any rollback
const HELD := Rollback.MAX_ROLLBACK  # online the cut opens this long after the launch: its answer is there by then
const WIDE := 4  # frames after the cut opens: the halves apart, then the chunks fly; the win's words wait for BURST
const PART := 9
const BURST := 44
const LIFE := 52  # frames a chunk is there, fading over the last FADE
const FADE := 14
const GRAVITY := 0.42  # world px a frame a frame
const DROPS := 16  # drops of blood at the parting; then each chunk trails its own for TRAILS frames
const TRAILS := 20
const TEXEL := 0.4432  # game px a drawn px of blood is: the fighters' own
const LEAN := 0.51  # the drops are drawn flying up by this
const SPLASH := 9  # frames a landed drop's splash stays

## How near anybody could get, by the most there is in content/ (tests/core/test_finisher.gd): no blow lands sooner after
## a start, nothing travels faster or falls faster (the Jarl's leap both), no reach is longer (with half a body).
const SOONEST := 3
const TRAVEL := 13 * Fighter.SUB
const FALL := 11 * Fighter.SUB
const REACH := 95 * Fighter.SUB

static var on := true  # the player's own switch, "Finishing blows": this screen only
static var path := "user://finisher.cfg"
static var _loaded := false
static var _man: Dictionary = {}  # fighter -> {file, zoom, across, down: two cells each, [x, y, w, h, feet x, feet y]; chunks: [x, y, w, h, the middle from the feet x, y]; flat: a cell, if drawn}

var fx: Effects
var _blow: Dictionary = {}  # the last heavy blow on a last life: {who, by, f, across, torn, next: the state to read next}
var _burst_at := -1  # the frame of this match's burst, kept after the show for wait()
var _show: Dictionary = {}  # the blow's, and {open, burst, sure, hp, at, flat, face, node, done, flown, chunks, drops, sprays}
var _shown := 0  # frames since it opened, as last placed


static func set_on(value: bool) -> void:
	on = value
	_loaded = true
	var c := ConfigFile.new()
	c.set_value("finisher", "on", value)
	c.save(path)


static func load_saved() -> void:
	if _loaded:
		return
	_loaded = true
	var c := ConfigFile.new()
	if c.load(path) == OK and c.get_value("finisher", "on", true) is bool:
		on = c.get_value("finisher", "on", true)


## The fighters whose halves are drawn. Anybody else's last KO is the usual one.
static func drawn() -> Dictionary:
	if _man.is_empty() and FileAccess.file_exists(PATH + "finish.json"):
		_man = JSON.parse_string(FileAccess.get_file_as_string(PATH + "finish.json"))
	return _man


## A smash, a dair or a HEAVY special, by the move's strongest part (a held one's: at full charge). A slam's launch is a "throw".
static func heavy(e: Dictionary, sim: Sim) -> bool:
	if not e.type in ["hit", "throw"] or int(e.kb) <= 0:
		return false
	var by: Fighter = sim.fighters[int(e.attacker)]
	var mv: Moves.Move = by._moves.get_move(int(e.get("move", by.move)))
	if mv == null or (e.type == "throw") == mv.slam.is_empty():
		return false
	var best := 0 if mv.slam.is_empty() else mv.slam[2]
	for h in mv.hitboxes:
		best = maxi(best, h.damage)
	var dealt: int = int(e.damage) * (10 if sim.fighters.size() == 2 else 12) / 1200
	return dealt * 100 >= best * CLEAN and (mv.kind == Moves.Kind.SMASH or (dealt >= BIG
		and (mv.name == &"dair" or HEAVY.get(_name(sim, int(e.attacker)), []).has(mv.name))))


static func _from_above(e: Dictionary, sim: Sim) -> bool:
	var by: Fighter = sim.fighters[int(e.attacker)]
	var mv: Moves.Move = by._moves.get_move(int(e.get("move", by.move)))
	return mv.name == &"dair" or CRUSH.get(_name(sim, int(e.attacker)), []).has(mv.name)


static func _name(sim: Sim, i: int) -> String:
	return sim.fighter_names[i] if i < sim.fighter_names.size() else ""


## Fighter t's last life is the last of that side, against one other side.
static func last(sim: Sim, t: int) -> bool:
	var sides := {}
	for i in sim.fighters.size():
		if i != t and sim.fighters[i].lives > 0:
			sides[sim._side(i)] = true
	return sim.fighters[t].lives <= 1 and sides.size() == 1 and not sides.has(sim._side(t))


## Frames until fighter t, whose launch has just started in `state`, is over a line and the match with it, or -1 if
## anything could still change that: the hitstun ends first, a surface is in the way, a weapon is in the air, somebody
## could reach t, the other side could be out before, or the clock runs out. The sim is left as it was.
static func flight(sim: Sim, state: PackedInt64Array, t: int, most := QUICK) -> int:
	var was: PackedInt64Array = sim.save_state()
	var events: Array[Dictionary] = sim.events
	var scratch: Array = []
	for key in Sim.SCRATCH:
		scratch.append(sim.fighters[t].get(key))
	sim.load_state(state)
	var out: int = _flight(sim, t, most)
	sim.load_state(was)
	sim.events = events
	for k in Sim.SCRATCH.size():
		sim.fighters[t].set(Sim.SCRATCH[k], scratch[k])
	return out


static func _flight(sim: Sim, t: int, most: int) -> int:
	var f: Fighter = sim.fighters[t]
	var stage: Stage = sim.stage
	if sim.finish_hold > 0 or sim.fighters.any(func(g: Fighter) -> bool: return g.shot != 0 and g.lives > 0):
		return -1
	var way := PackedVector2Array()  # t, frame by frame
	f._probe = true
	for k in most:
		sim._place_platforms(sim.frame + k)
		f.step(InputFrame.NEUTRAL, stage)
		way.append(Vector2(f.x, f.y))
		if f.state_frame >= Fighter.CANCEL_DODGE_FROM and f.kb_speed < Fighter.CANCEL_DODGE_SPEED:  # an air dodge would end the hitstun
			way.clear()
			break
		if stage.outside_blast_zone(f):
			break
		if f.stun == 0 or f.state != Fighter.State.TUMBLE or f.ground >= 0 or f._bounce >= 0 or f._teched >= 0:
			way.clear()
			break
	f._probe = false
	if way.is_empty() or not stage.outside_blast_zone(f) or (sim.time_frames > 0 and sim.frame + way.size() >= sim.time_frames):
		return -1
	var lives_on := false  # one of the others is sure to outlast t
	for i in sim.fighters.size():
		var g: Fighter = sim.fighters[i]
		if i == t or g.lives <= 0:
			continue
		var from: int = _free_in(g, t)
		for k in range(from + SOONEST, way.size()):
			if way[k].distance_to(Vector2(g.x, g.y)) <= REACH + TRAVEL * (k - from):
				return -1
		lives_on = lives_on or g.lives > 1 or _falls_in(g, stage) > way.size() - (0 if g.ground < 0 else from)
	return way.size() if lives_on else -1


## The first frame fighter g can start anything new on; 0 too if g's move may strike t again or lead into another.
static func _free_in(g: Fighter, t: int) -> int:
	if not g.state in [Fighter.State.ATTACK, Fighter.State.SPECIAL]:
		return 0
	var mv: Moves.Move = g._moves.get_move(g.move)
	var branches: bool = mv.branch.any(func(m: int) -> bool: return m >= 0) and (g.state_frame <= mv.branch_to or mv.branch[Moves.Branch.END] >= 0)
	var struck: bool = (g.hit_mask >> t) & 1 == 1 or (mv.hitboxes.is_empty() and not mv.slam.is_empty())  # a slam strikes once
	if not struck or g.ghost != 0 or mv.next >= 0 or mv.on_hit >= 0 or mv.on_land >= 0 or branches \
			or Array(mv.rehit).any(func(at: int) -> bool: return at > g.state_frame):
		return 0
	return maxi(g.hitlag + (mini(mv.iasa, mv.iasa_hit) if mv.iasa_hit >= 0 else mv.iasa) - g.state_frame, 0)


## The fewest frames in which fighter g could be over a line without help.
static func _falls_in(g: Fighter, stage: Stage) -> int:
	var down: int
	if g.y <= stage.floor_y and g.x >= stage.floor_left and g.x <= stage.floor_right:
		down = mini(g.x - stage.floor_left, stage.floor_right - g.x) / TRAVEL + (stage.blast_bottom - stage.floor_y) / FALL
	else:
		down = (stage.blast_bottom - g.y) / FALL
	return mini(down, mini(g.x - stage.blast_left, stage.blast_right - g.x) / TRAVEL)


func clear() -> void:
	_blow = {}
	_burst_at = -1
	_stop()


func _stop() -> void:
	if not _show.is_empty():
		_show.node.queue_free()
		_show = {}


## Once a sim step, before anyone else hears its events. `state_of`(k): the saved state frame k started from, [] if it
## is gone; `confirmed`: the last final frame. dress(i, node) gives the node fighter i's light and colours.
func step(events: Array[Dictionary], sim: Sim, confirmed: int, state_of: Callable, dress: Callable) -> void:
	if not on:
		return
	for e in events:
		if heavy(e, sim) and drawn().has(fx._kind(int(e.target))) and last(sim, int(e.target)) \
				and not Training.on and sim.rules.mode != MatchRules.Mode.TIME:
			var f: int = int(e.get("f", sim.frame - 1))
			var slope: float = absf(rad_to_deg(asin(sin(deg_to_rad(int(e.angle) / 100.0)))))
			_blow = {who = int(e.target), by = int(e.attacker), f = f, across = slope < STEEP, above = _from_above(e, sim), torn = TORN.has(fx._kind(int(e.attacker))), next = f + 1,
				way = Vector2.from_angle(-deg_to_rad(int(e.angle) / 100.0))}
	if not _blow.is_empty():
		if sim.rules.mode == MatchRules.Mode.STAMINA:
			_spent(sim, confirmed, dress)
		else:
			_launched(sim, confirmed, state_of, dress)
	if _show.is_empty():
		return
	for e in events:
		if e.type == "ko" and int(e.player) == _show.who:
			e["cut"] = true  # its sounds and burst come from here
			if _show.hp:
				_show.at = Vector2(float(e.x), float(e.y)) / Fighter.SUB  # his ground point, world px
	if sim.frame >= _show.open and not _show.sure:
		_burst_at = -1
		_stop()
		return
	_burst_at = int(_show.open) + int(_show.burst)
	if _show.above and _show.own.has("flat") and _show.flat < 0 and _show.at != Vector2.INF:  # the floor he is crushed on; without one he is cut as by any other blow
		_show.flat = sim.stage.landing(int(_show.at.x * Fighter.SUB), int(_show.at.y * Fighter.SUB) - 4, int((_show.at.y + DEEP) * Fighter.SUB))
		_show.above = _show.flat >= 0
	fx._trails.erase(_show.who)
	fx.layers._trails.erase(_show.who)
	fx.feedback._flights.erase(_show.who)
	_cues(sim)


## Stamina: the blow took the last HP, so it is the KO and the sim stands still.
func _spent(sim: Sim, confirmed: int, dress: Callable) -> void:
	var out: bool = sim.fighters[_blow.who].out_frame == _blow.f and sim.fighters[_blow.who].lives <= 0
	if not out:
		_blow = {}
		_stop()  # it was only a guess, and only the freeze was shown
		return
	if _show.is_empty():
		_begin(sim, _blow.f + 1 + FREEZE, 0, dress)
		_show.hp = true
	if confirmed >= _blow.f:
		_show.sure = true
		_blow = {}


## Stock: reads the states since the blow until the launch starts, and asks flight() there; again once it is final.
func _launched(sim: Sim, confirmed: int, state_of: Callable, dress: Callable) -> void:
	var first: int = Sim.HEADER + _blow.who * Fighter.FIELDS.size()
	for k in range(int(_blow.next), sim.frame + 1):
		var state: PackedInt64Array = state_of.call(k)
		var final: bool = confirmed >= k - 1
		var at := func(key: StringName) -> int: return state[first + Fighter.FIELDS.find(key)]
		if state.is_empty() or at.call(&"state") != Fighter.State.TUMBLE or at.call(&"kb_from") != _blow.by + 1 or at.call(&"stun") == 0:
			if final or state.is_empty():
				_blow = {}
				_stop()
			return
		if at.call(&"hitlag") == 0 and at.call(&"launched") == 1 and state[3 + Sim.STATE.find(&"finish_hold")] == 0:  # a slam's launch waits out the sim's hold
			if not final and _blow.has("asked"):
				return
			_blow.asked = true
			var t: int = flight(sim, state, _blow.who, CRUSHED if _blow.above else QUICK)
			if t < 0:
				_stop()
			else:
				if _show.is_empty():
					_begin(sim, k + (0 if confirmed == FightCamera.OFFLINE else HELD), t, dress)
				_show.sure = final
				_show.burst = maxi(BURST, k + t - int(_show.open))
				_show.at = Vector2(at.call(&"x"), at.call(&"y")) / Fighter.SUB
			if final:
				_blow = {}
			return
		if final:
			_blow.next = k + 1


func _begin(sim: Sim, open: int, t: int, dress: Callable) -> void:
	var parts := Node2D.new()  # the halves, then the chunks
	add_child(parts)
	var own: Dictionary = drawn()[fx._kind(_blow.who)]
	for k in own.chunks.size() + 1:
		var node := FramePlayer.new(fx._kind(_blow.who))
		dress.call(_blow.who, node)
		node.set_grounded(false)
		node.z_index = Doll.Z_SPAN * 5 - 2  # over every fighter: the winner stands in the pieces
		node.visible = false
		parts.add_child(node)
	_show = _blow.merged({open = open, burst = maxi(BURST, t), sure = false, hp = false, at = Vector2.INF, flat = -1, own = own, done = 0, flown = 0,
		face = 1.0 if sim.fighters[_blow.who].x >= sim.fighters[_blow.by].x else -1.0, node = parts, chunks = [], drops = [], sprays = []})


## True while main.gd leaves fighter i as last drawn: held on the blow, the cut not open yet.
func holds(i: int, sim: Sim) -> bool:
	return has(i) and sim.frame < int(_show.open) + (SMASHED if _show.flat >= 0 else 0)


## True while fighter i is not drawn, framed or marked where the sim has them: the show does it, till the KO.
func has(i: int) -> bool:
	return not _show.is_empty() and _show.who == i


## Frames the win's words wait for the burst.
func wait(won_at: int) -> int:
	return maxi(_burst_at - won_at, 0)


## In stamina the sim stops mid-blow: how many frames fighter i's swing goes on by the show's clock, -1 when it is over.
func swing(i: int, sim: Sim) -> int:
	if _show.is_empty() or not _show.hp or _show.by != i:
		return -1
	var f: Fighter = sim.fighters[i]
	var n: int = maxi(sim.frame - int(_show.open), 0)
	return n if f.attacking() and f.state_frame + n < f._moves.get_move(f.move).len else -1


## Where the camera looks for the show: the loser's middle in world px, INF without one.
func middle() -> Vector2:
	return Vector2.INF if _show.is_empty() or _show.at == Vector2.INF else _show.at - Vector2(0, Fighter.HEIGHT_PX / 2.0)


## True until the burst: the camera stays close.
func close(sim: Sim) -> bool:
	return middle() != Vector2.INF and sim.frame < int(_show.open) + int(_show.burst)


## The cues, each once, as its frame comes; then the flight, a tick a sim frame.
func _cues(sim: Sim) -> void:
	var s := _show
	var part: int = FLAT if s.flat >= 0 else 0 if s.torn else PART
	var at: Vector2 = middle()
	var t: int = sim.frame - int(s.open)
	if s.done == 0 and t >= 0:
		s.done = 1
		_sound("finish_smack", {"ko_hit": 2.0}, at)
		fx._shake(Effects.SHAKE_KO, Vector2.RIGHT if s.across else Vector2.DOWN, -1)
	if s.flat >= 0 and s.done == 1 and t == SMASHED:
		s.at.y = sim.stage.surface_y(s.flat) / float(Fighter.SUB)
		at = s.at
		_sound("finish_squash", {"body_fall": 4.0}, at)
		fx._shake(Effects.SHAKE_FINISH, Vector2.DOWN, -1)
		var dice := RandomNumberGenerator.new()
		dice.seed = int(s.open)
		s.sprays.append({at = s.at, angle = 0.0, since = t, pool = true})
		for way: float in [-0.12, PI + 0.12]:
			s.sprays.append({at = s.at - Vector2(0, 4), angle = way, since = t})
		for k in DROPS + 4:  # low along the floor to both sides, a few up
			var low := Vector2(dice.randf_range(3.0, 9.0) * (1 if k % 2 else -1), dice.randf_range(-2.2, -0.4))
			_drop(s.at - Vector2(0, 3), low if k % 5 else Vector2(dice.randf_range(-1.5, 1.5), dice.randf_range(-7.0, -3.0)), k)
	if s.flat >= 0 and s.done == 1:
		_drip(sim)
	if s.done == 1 and t >= part:
		s.done = 2
		_part(sim)
		_sound("finish_poosh", {"ko": 0.0, "thump": 2.0}, at)
		if Sfx.KO_HYPE:
			for layer: Array in Sfx.ko_layers(sim.fighters, s.who):
				fx._play(layer[0], layer[1], s.who, at if layer[2] else Vector2.INF)
		fx._shake(Effects.SHAKE_FINISH, s.way, -1)
		if s.flat < 0:
			var out: Array = [s.way] if s.across else [Vector2(-0.5, -1), Vector2(0.5, -1)]
			for way: Vector2 in out:
				s.sprays.append({at = at, angle = way.angle(), since = t})
	while s.done == 2 and s.flown < t - part:
		_fly(sim)
		s.flown += 1


## Its own sound; the licensed files come in only at an export, without them the ones there are.
func _sound(slot: String, instead: Dictionary, at: Vector2) -> void:
	if fx.sound.takes.has(slot):
		fx._play(slot, 0.0, _show.who, at)
		return
	for other: String in instead:
		fx._play(other, instead[other], _show.who, at)


## The parting: every chunk goes outward from the blow's place and with the blow; cut across, the lower ones go the other
## way; cut down the middle, each to its side. The heavier the fighter, the slower.
func _part(sim: Sim) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = int(_show.open)
	var light: float = 100.0 / sim.fighters[_show.who]._t.weight
	for c: Array in _show.own.chunks:
		var from := Vector2(c[4] * _show.face, c[5]) * float(_show.own.zoom) / 2.0
		var out: Vector2 = (from + Vector2(0, Fighter.HEIGHT_PX / 2.0)).normalized()
		var v: Vector2 = out * 4.0 + Vector2(0, -2.2)
		if _show.flat >= 0:  # from under the weapon, out to the sides
			from.y *= 0.15
			v = Vector2((1.0 if _show.chunks.size() % 2 else -1.0) * dice.randf_range(4.0, 9.0), dice.randf_range(-7.5, -3.5))
		elif _show.across:
			v += _show.way * (5.0 if out.y < 0.2 else -2.0)
		else:
			v += Vector2(signf(from.x) * 3.5, _show.way.y * 2.5)
		v *= light * dice.randf_range(0.85, 1.15)
		_show.chunks.append({at = _show.at + from, v = v, turn = 0.0, spin = signf(v.x) * dice.randf_range(11.0, 26.0), hit = false})
	for k in 0 if _show.flat >= 0 else DROPS:
		_drop(middle(), Vector2.from_angle(dice.randf_range(-PI, 0.3)) * dice.randf_range(2.0, 8.0) + _show.way * 2.0, k)


func _drop(at: Vector2, v: Vector2, k: int) -> void:
	_show.drops.append({at = at, v = v, some = k, age = 0, down = false})


## One frame of the flight: each chunk bounces once, then falls through what is under it and is gone; the drops stay where they land.
func _fly(sim: Sim) -> void:
	for k in _show.chunks.size():
		var c: Dictionary = _show.chunks[k]
		c.turn += c.spin
		if _moved(sim, c, 8.0) and not c.hit:
			c.hit = true
			fx._floor("land_dust", c.at + Vector2(0, 8))
			c.v = Vector2(c.v.x * 0.7, -absf(c.v.y) * 0.45)
			c.spin *= 0.6
		if _show.flown < TRAILS and (_show.flown + k) % 3 == 0:
			_drop(c.at, c.v * 0.35, k + _show.flown)
	_drip(sim)


func _drip(sim: Sim) -> void:
	for d: Dictionary in _show.drops:
		d.age += 1
		if not d.down and _moved(sim, d, 0.0):
			d.down = true
			d.age = 34 - SPLASH
	_show.drops = _show.drops.filter(func(d: Dictionary) -> bool: return d.age < 34)


## One frame of free fall for a chunk or a drop, `low` world px deep; true if it came to a floor.
func _moved(sim: Sim, one: Dictionary, low: float) -> bool:
	if one.get("down", false):
		return true
	one.v = Vector2(one.v.x * 0.985, one.v.y + GRAVITY)
	var was: float = one.at.y + low
	one.at += one.v
	if one.v.y <= 0.0 or one.get("hit", false):
		return false
	var g: int = sim.stage.landing(int(one.at.x * Fighter.SUB), int(was * Fighter.SUB), int((one.at.y + low) * Fighter.SUB))
	if g >= 0:
		one.at.y = sim.stage.surface_y(g) / float(Fighter.SUB) - low
	return g >= 0


## Every drawn frame: the halves' or the chunks' drawings of this moment, in the fighter's own light.
func place(sim: Sim) -> void:
	queue_redraw()
	if _show.is_empty():
		return
	var t: int = sim.frame - int(_show.open)
	_shown = t
	var own: Dictionary = _show.own
	for k in _show.node.get_child_count():
		var node: FramePlayer = _show.node.get_child(k)
		if k == 0:
			node.visible = t >= (SMASHED if _show.flat >= 0 else 0) and _show.sure and _show.chunks.is_empty()
			if node.visible and _show.flat >= 0:
				_draw_part(node, own.flat, Vector2(own.flat[4], own.flat[5]), Vector2(own.flat[4], own.flat[5]), _show.at, 0.0)
			elif node.visible:
				var c: Array = own["across" if _show.across else "down"][int(t >= WIDE)]
				_draw_part(node, c, Vector2(c[4], c[5]), Vector2(c[4], c[5]), _show.at, 0.0)
			continue
		node.visible = k <= _show.chunks.size() and _show.flown < LIFE
		if node.visible:
			var c: Array = own.chunks[k - 1]
			var one: Dictionary = _show.chunks[k - 1]
			var mid := Vector2(c[2], c[3]) / 2.0
			_draw_part(node, c, mid, mid - Vector2(c[4], c[5]), one.at, snappedf(one.turn, 15.0))  # steps keep the pixels crisp
			node.modulate.a = minf(1.0, float(LIFE - _show.flown) / FADE)


## Shows cell c of the fighter's sheet, its point `hold` on `at` (world px), turned; `ground`: his ground point from the
## cell's corner, so a chunk is lit as it was on the body.
func _draw_part(node: FramePlayer, c: Array, hold: Vector2, ground: Vector2, at: Vector2, turn: float) -> void:
	var own: Dictionary = _show.own
	var body: Sprite2D = node.body
	body.texture = load(PATH + String(own.file))
	body.region_enabled = true
	body.region_rect = Rect2(c[0], c[1], c[2], c[3])
	body.offset = -hold
	body.scale = Vector2(own.zoom, own.zoom)
	if body.material is ShaderMaterial:
		(body.material as ShaderMaterial).set_shader_parameter("ground", Vector2(c[0], c[1]) + ground)
	if body == node:
		body.scale.x *= _show.face
	else:
		node.scale.x = _show.face
	node.rotation_degrees = turn
	node.position = at * 2.0


## The blood, drawn, on the fighters' own pixel size: the sprays, the drops (their cells go from short to long: the faster
## the longer) turned along their flight, and where one lands its splash.
func _draw() -> void:
	if _show.is_empty():
		return
	for one: Dictionary in _show.sprays:
		var spray: Dictionary = fx.sheets.gore_pool if one.has("pool") else fx.sheets.gore_spray
		var k: int = (_shown - int(one.since)) / int(spray.ticks)
		if k >= 0 and k < spray.frames:
			_blood(spray, k, one.at, one.angle)
	for d: Dictionary in _show.drops:
		var s: Dictionary = fx.sheets.gore_splash if d.down else fx.sheets.gore_drops
		var most: int = s.frames - 1
		var fast: int = int(d.v.length() / 9.0 * most) + (int(d.some) * 5) % 3 - 1
		_blood(s, int(d.some) * 7 % s.frames if d.down else clampi(fast, 0, most), d.at, 0.0 if d.down else snappedf(d.v.angle() + LEAN, PI / 12.0))
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _blood(s: Dictionary, k: int, at: Vector2, angle: float) -> void:
	draw_set_transform((at * 2.0).round(), angle, Vector2(TEXEL, TEXEL))
	draw_texture_rect_region(s.tex, Rect2(-s.anchor, s.cell), Rect2(Vector2(k * s.cell.x, 0), s.cell))
