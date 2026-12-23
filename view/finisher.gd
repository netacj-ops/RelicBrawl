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
const FLAT := 8  # frames until the crushed one bursts; for SQUASH of them he is still being pressed
const SQUASH: Array[Vector2] = [Vector2(0.75, 1.5), Vector2(1.15, 0.7), Vector2(1.05, 0.85)]  # his flat drawing's width and height
const TORN: PackedStringArray = ["monk"]  # no edge: the body bursts at once
const STEEP := 60.0  # degrees from level: from here on the cut goes down the middle

const FREEZE := 12  # stamina: the sim stops on the blow, so the freeze is made here; longer than any rollback
const HELD := Rollback.MAX_ROLLBACK  # online the cut opens this long after the launch: its answer is there by then
const PART := 3  # frames the cut halves stand, the second drawing from frame 1; then the chunks fly
const SLOW_FROM := 2  # frames after the parting: the short slow beat, SLOW frames at PACE
const SLOW := 10
const PACE := 0.25
const BURST := 86  # the win's words wait for it: the last pieces have come to rest, and it was quiet for half a second
const GRAVITY := 0.5  # world px a frame a frame
const DRAG := 0.945  # they leave fast and are soon spent, so they land in the picture
const DROPS := 14  # drops at the parting; then each chunk trails its own for TRAILS frames
const TRAILS := 26
const MOST_DROPS := 48  # in the air at once, and the spots on the floor: what a frame costs at the most
const MOST_MARKS := 40
const BITS := 16  # the small bones and scraps
const TEXEL := 0.4432  # game px a drawn px of blood is: the fighters' own
const LEAN := 0.51  # the drops are drawn flying up by this
const SPLASH := 5  # frames a landed drop's splash stands before only its spot is left
const DARK := 0.72  # the stage's dim in the freeze
const TILT := 0.038  # radians the view leans into the blow before it breaks
const JERK := 8.0  # world px the view is thrown along the blow as it does
const KB := 140.0  # a blow this strong throws as WAYS says
## How the chunks fly, three ways a kind of blow, by the blow itself, so everybody sees the same: [px a frame out from his
## middle, with the blow, up, the spin, whether one comes past the camera].
const WAYS := {
	"across": [[4.0, 9.0, 3.0, 1.0, false], [6.0, 6.0, 7.0, 1.5, false], [8.0, 6.0, 4.0, 1.2, true]],
	"down": [[7.0, 2.0, 2.0, 1.0, false], [4.0, 7.0, 2.0, 1.5, false], [9.0, 3.0, 3.0, 1.2, true]],
	"crush": [[9.0, 0.0, 4.0, 1.0, false], [6.0, 0.0, 7.5, 1.5, false], [11.0, 0.0, 3.0, 1.2, true]],
	"torn": [[9.0, 3.0, 3.0, 1.0, false], [6.0, 8.0, 4.0, 1.4, false], [8.0, 2.0, 6.5, 1.2, true]],
}

## How near anybody could get, by the most there is in content/ (tests/core/test_finisher.gd): no blow lands sooner after
## a start, nothing travels faster or falls faster (the Jarl's leap both), no reach is longer (with half a body).
const SOONEST := 3
const TRAVEL := 13 * Fighter.SUB
const FALL := 11 * Fighter.SUB
const REACH := 95 * Fighter.SUB

static var on := true  # the player's own switch, "Finishing blows": this screen only
static var path := "user://finisher.cfg"
static var _loaded := false
static var _man: Dictionary = {}  # fighter -> {file, zoom, across, down: two cells each, [x, y, w, h, feet x, feet y]; chunks: [x, y, w, h, the middle from the feet x, y], the big ones first; flat: a cell, if drawn; weapon: [its chunk, the turn it sticks in the floor at]; bits: [file, x, y, w, h, soft]}

var fx: Effects
var _blow: Dictionary = {}  # the last heavy blow on a last life: {who, by, f, across, torn, next: the state to read next}
var _burst_at := -1  # the frame of this match's burst, kept after the show for wait()
var _show: Dictionary = {}  # the blow's, and {open, burst, sure, hp, at, flat, face, node, done, flown, clock, chunks, bits, drops, sprays, marks, pool}
var _shown := 0  # frames since it opened, as last placed
var _grip := -1  # frames into the freeze of a blow that may be one, -1: none
var _hushed := -1  # the blow whose freeze was heard
var _struck := Vector2.ZERO  # where, world px
var _under := Node2D.new()  # the blood on the floor, under every fighter
var _top := Node2D.new()  # what flies, over them


func _init() -> void:
	_top.z_index = Doll.Z_SPAN * 5
	_under.draw.connect(_draw_floor)
	_top.draw.connect(_draw_air)
	add_child(_under)
	add_child(_top)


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
	_grip = -1
	_hushed = -1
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
			_blow = {who = int(e.target), by = int(e.attacker), f = f, across = slope < STEEP, above = _from_above(e, sim), torn = TORN.has(fx._kind(int(e.attacker))), next = f + 1, force = clampf(int(e.kb) / KB, 0.9, 1.3), seed = hash([f, int(e.x), int(e.y), int(e.kb)]),
				way = Vector2.from_angle(-deg_to_rad(int(e.angle) / 100.0))}
	if not _blow.is_empty():
		if sim.rules.mode == MatchRules.Mode.STAMINA:
			_spent(sim, confirmed, dress)
		else:
			_launched(sim, confirmed, state_of, dress)
	_freeze(sim, confirmed)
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


## The freeze of a heavy last blow, by the sim's own hold (in stamina by this one's): dark and quiet, a streak along the blow.
func _freeze(sim: Sim, confirmed: int) -> void:
	_grip = -1
	var one: Dictionary = _show if not _show.is_empty() else _blow
	if one.is_empty():
		return
	if not _show.is_empty() and sim.frame < int(_show.open):
		_grip = sim.frame - int(_show.f)
	elif _show.is_empty() and sim.finish_left > 0 and sim.finish_target == one.who and sim.fighters[one.who].hitlag > 0 and confirmed >= int(one.f):
		_grip = maxi(sim.frame - int(one.f), 0)
	if _grip < 0 or _hushed == int(one.f):
		return
	_hushed = int(one.f)
	fx.sound._duck(-1)
	Music.hush()
	var f: Fighter = sim.fighters[one.who]
	_struck = Vector2(f.x, f.y - Fighter.HEIGHT / 2) / Fighter.SUB
	_sound("finish_hush", {}, _struck, one.who)


## Both shake in the freeze, more and more: game px.
func tremble(i: int) -> Vector2:
	if _grip < 0:
		return Vector2.ZERO
	var one: Dictionary = _show if not _show.is_empty() else _blow
	if one.is_empty() or (i != one.who and i != one.by):
		return Vector2.ZERO
	return Vector2(1 + int(_grip >= 8) + int(_grip >= 24), 0) * (1.0 if (_grip >> 1) & 1 else -1.0)


## How dark the stage is for it, 0 to DARK.
func dark(sim: Sim) -> float:
	if _grip >= 0:
		return DARK * minf(1.0, (_grip + 1) / 3.0)
	return 0.0 if _show.is_empty() else DARK * clampf(1.0 - float(sim.frame - int(_show.open) - _part_at() - SLOW) / 12.0, 0.0, 1.0)


## The view's lean, radians: into the blow in the freeze, thrown the other way as it breaks.
func tilt(sim: Sim) -> float:
	var one: Dictionary = _show if not _show.is_empty() else _blow
	if one.is_empty() or not Effects.SHAKE_ON:
		return 0.0
	var dir: float = -1.0 if one.way.x < 0.0 else 1.0
	if _grip >= 0:
		return TILT * dir * smoothstep(0.0, 10.0, float(_grip))
	var t: int = sim.frame - int(_show.open) if not _show.is_empty() else 99
	return -0.8 * TILT * dir * pow(0.86, t) if t < 36 else 0.0


## The view thrown along the blow, world px.
func jerk(sim: Sim) -> Vector2:
	var t: int = sim.frame - int(_show.open) if not _show.is_empty() else -1
	return -_show.way * JERK * pow(0.8, t) if t >= 0 and t < 24 and Effects.SHAKE_ON else Vector2.ZERO


## Whether fighter i, the winner, has blood on him.
func stained(i: int) -> bool:
	return not _show.is_empty() and i == _show.by and _show.done == 2 and _show.flown > SLOW_FROM


## The frame since the opening the chunks fly from.
func _part_at() -> int:
	return FLAT if _show.flat >= 0 else 0 if _show.torn else PART


## The show's own time, n frames after the parting: with the slow beat in it.
static func clock(n: float) -> float:
	return n - clampf(n - SLOW_FROM, 0.0, SLOW) * (1.0 - PACE)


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
	var art := {}  # held here: a picture only drawn from is freed at once
	for c: Array in own.get("bits", []):
		art[c[0]] = load(PATH + String(c[0]))
	_show = _blow.merged({art = art, open = open, burst = maxi(BURST, t), sure = false, hp = false, at = Vector2.INF, flat = -1, own = own, done = 0, flown = 0,
		face = 1.0 if sim.fighters[_blow.who].x >= sim.fighters[_blow.by].x else -1.0, node = parts, clock = 0.0, chunks = [], bits = [], drops = [], sprays = [], marks = [], pool = -1.0})


## True while main.gd leaves fighter i as last drawn: held on the blow, the cut not open yet.
func holds(i: int, sim: Sim) -> bool:
	return has(i) and sim.frame < int(_show.open)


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


## True until the slow beat is over: the camera stays close.
func close(sim: Sim) -> bool:
	return middle() != Vector2.INF and sim.frame < int(_show.open) + _part_at() + SLOW_FROM + SLOW


## Where the winner stands, world px.
func winner_x(sim: Sim) -> float:
	return sim.fighters[_show.by].x / float(Fighter.SUB)


## The cues, each once, as its frame comes; then the flight, a tick a sim frame.
func _cues(sim: Sim) -> void:
	var s := _show
	var part: int = _part_at()
	var at: Vector2 = middle()
	var t: int = sim.frame - int(s.open)
	if s.done == 0 and t >= 0:
		s.done = 1
		if s.flat >= 0:
			s.at.y = sim.stage.surface_y(s.flat) / float(Fighter.SUB)
			at = s.at
			_sound("finish_squash", {"body_fall": 4.0}, at)
			_crushed()
		elif not s.torn:
			_sound("finish_cut", {}, at)
		_sound("finish_smack", {"ko_hit": 2.0}, at)
		fx._shake(Effects.SHAKE_FINISH, s.way if s.flat < 0 else Vector2.DOWN, -1)
	if s.flat >= 0 and s.done == 1:
		_drip(sim, 1.0)
	if s.flat >= 0:  # the slam's round stones: the floor's own dust instead
		fx._fx = fx._fx.filter(func(one: Dictionary) -> bool: return one.get("kind", "") != "kn_slam")
	if s.done == 1 and t >= part:
		s.done = 2
		_part(sim)
		_sound("finish_poosh", {"ko": 0.0, "thump": 2.0}, at)
	while s.done == 2 and s.flown < t - part:
		_fly(sim, clock(s.flown + 1) - clock(s.flown))
		s.flown += 1
		if s.flown == 2 and Sfx.KO_HYPE:
			for layer: Array in Sfx.ko_layers(sim.fighters, s.who):
				fx._play(layer[0], layer[1], s.who, at if layer[2] else Vector2.INF)
		if s.flown == 4:
			_sound("finish_bones", {}, at)


## Its own sound; the licensed files come in only at an export, without them the ones there are.
func _sound(slot: String, instead: Dictionary, at: Vector2, who := -1) -> void:
	if who < 0:
		who = _show.who
	if fx.sound.takes.has(slot):
		fx._play(slot, 9.0 if slot == "finish_smack" else 4.0, who, at)  # the smack over all, the blow's own hit too
		return
	for other: String in instead:
		fx._play(other, instead[other], who, at)


## Under the weapon the blood shoots out low to both sides, and the floor round him takes it.
func _crushed() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = _show.seed
	_show.pool = 0.0
	_spray("gore_crown", _show.at, 0.0, 0.0)
	for way: float in [-0.1, PI + 0.1, -0.4, PI + 0.4]:
		_spray("gore_spray", _show.at + Vector2(cos(way) * 14.0, -3.0), way, absf(sin(way)) * 3.0)
	for k in DROPS + 8:
		var low := Vector2(dice.randf_range(4.0, 12.0) * (1 if k % 2 else -1), dice.randf_range(-2.4, -0.4))
		_drop(_show.at - Vector2(0, 3), low, k)
	for side: float in [-1.0, 1.0]:
		fx._floor("land_dust", _show.at + Vector2(16.0 * side, 0), Color.WHITE, 0.0, side, true)


## The parting: every chunk goes out from his middle and with the blow, one of three WAYS. Heavy fighters slower, strong blows farther.
func _part(sim: Sim) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = _show.seed
	var kind: String = "crush" if _show.flat >= 0 else "torn" if _show.torn else "across" if _show.across else "down"
	var way: Array = WAYS[kind][dice.randi() % 3]
	var hard: float = float(_show.force) * sqrt(100.0 / sim.fighters[_show.who]._t.weight)
	var own: Dictionary = _show.own
	var near: int = dice.randi_range(1, 2) if way[4] else -1
	var weapon: Array = own.get("weapon", [-1, 0.0])
	for k: int in own.chunks.size():
		var c: Array = own.chunks[k]
		var from := Vector2(c[4] * _show.face, c[5]) * float(own.zoom) / 2.0
		var side: float = 1.0 if _show.chunks.size() % 2 else -1.0
		var out: Vector2 = (from + Vector2(0, Fighter.HEIGHT_PX / 2.0)).normalized()
		if kind == "crush":  # from under the weapon, out to the sides
			from.y *= 0.15
			out = Vector2(side, 0)
		elif kind == "down":
			out = Vector2(signf(from.x), out.y * 0.5)
		var with: float = 0.35 if kind == "across" and out.y > 0.2 else 1.0  # the legs stay behind
		var v: Vector2 = (out * way[0] + _show.way * way[1] * with - Vector2(0, way[2])) * hard * dice.randf_range(0.8, 1.2)
		v.y = maxf(v.y, -11.0)
		var half := Vector2(c[2], c[3]) * float(own.zoom) / 4.0
		var lie: float = 90.0 if half.y > half.x else 0.0
		if k == near:  # off to the free side, not over the winner
			v.x = absf(v.x) * _show.face
		if kind == "crush":
			from.y = 2.0 - minf(half.x, half.y)
		_show.chunks.append({at = _show.at + from, v = v, turn = lie if kind == "crush" else 0.0, spin = signf(v.x) * way[3] * dice.randf_range(9.0, 24.0),
			half = half, lie = lie, stick = float(weapon[1]) * _show.face if k == weapon[0] else INF,
			big = c[2] * c[3] > 2000, hops = 1, hit = 0, rest = false, bleed = dice.randf(), near = 0.0 if k == near else -1.0})
	var bits: Array = own.get("bits", [])
	var first: int = dice.randi()
	for k in mini(BITS, bits.size()):
		var c: Array = bits[(k + first) % bits.size()]
		var v: Vector2 = Vector2.from_angle(dice.randf_range(-PI, 0.0)) * Vector2(1.5, 1.0) * dice.randf_range(3.0, 7.0) * (1.4 if maxi(c[3], c[4]) < 24 else 0.9) + _show.way * way[1] * 0.7
		v.y = maxf(v.y, -9.0)
		_show.bits.append({at = _show.at - Vector2(0, dice.randf_range(4.0, Fighter.HEIGHT_PX) if kind != "crush" else 4.0), v = v * float(_show.force), turn = dice.randf() * 360.0, spin = signf(v.x) * dice.randf_range(14.0, 34.0),
			half = Vector2(c[3], c[4]) * TEXEL / 4.0, lie = 90.0 if c[4] > c[3] else 0.0, stick = INF, big = false, hops = 0 if c[5] else 2, soft = c[5] == 1, hit = 0, rest = false, bleed = -99.0, near = -1.0, cell = c})
	var mid: Vector2 = middle() if kind != "crush" else _show.at - Vector2(0, 6)
	for k in DROPS:
		_drop(mid, Vector2.from_angle(dice.randf_range(-PI, 0.3)) * dice.randf_range(2.0, 9.0) + _show.way * way[1] * 0.4, k)
	for k in mini(4, _show.chunks.size()):  # strands off the cut faces, back to where they were one
		var c: Dictionary = _show.chunks[k]
		_spray("gore_spray", c.at, (mid - c.at).angle() if c.at.distance_to(mid) > 4.0 else (-c.v).angle(), k * 0.7, k)
	_spray("gore_fine", mid + Vector2(0, 8), 0.0, 0.0)
	_spray("gore_mist", mid, 0.0, 1.0)


func _spray(sheet: String, at: Vector2, angle: float, late: float, chunk := -1) -> void:
	_show.sprays.append({sheet = sheet, at = at, angle = angle, since = _show.clock + late, chunk = chunk})


func _drop(at: Vector2, v: Vector2, k: int) -> void:
	if _show.drops.size() < MOST_DROPS:
		_show.drops.append({at = at, v = v, some = k, age = 0.0, down = false})


func _mark(at: Vector2, sheet: String, k: int) -> void:
	if _show.marks.size() < MOST_MARKS:
		_show.marks.append({at = at, sheet = sheet, k = k})


## One frame of the flight, dt of it in the show's time.
func _fly(sim: Sim, dt: float) -> void:
	_show.clock += dt
	for k in _show.chunks.size():
		var c: Dictionary = _show.chunks[k]
		_tumble(sim, c, dt)
		c.bleed += dt if _show.flown < TRAILS and not c.rest else 0.0
		if c.bleed >= 2.0:
			c.bleed -= 2.0
			_drop(c.at, c.v * 0.3, k + _show.flown)
	for c: Dictionary in _show.bits:
		_tumble(sim, c, dt)
	_drip(sim, dt)


## A chunk or a bit: it flies, comes down hard, hops `hops` times low, and lies. A weapon sticks. One past the camera only grows.
func _tumble(sim: Sim, c: Dictionary, dt: float) -> void:
	if c.rest:
		return
	if c.near >= 0.0:
		c.near += dt
		c.at += (c.v + Vector2(0, 1.5)) * dt * 0.8
		c.turn += c.spin * 0.5 * dt
		return
	if c.get("soft", false) and c.v.y > 0.0:  # cloth and feathers sway down
		c.v = Vector2(c.v.x * pow(0.93, dt) + 0.25 * sin(_show.clock * 0.25 + c.lie) * dt, minf(c.v.y, 1.5))
		c.spin *= pow(0.93, dt)
	var flat: float = minf(c.half.x, c.half.y)
	var low: float = _deep(c)
	var landed: bool = _moved(sim, c, low, dt, low - flat + 1.0)
	if c.hit == 0:
		c.turn += c.spin * dt
	else:  # it settles on its long side
		c.turn = lerpf(c.turn, c.lie + roundf((c.turn - c.lie) / 180.0) * 180.0, minf(1.0, 0.3 * dt))
	if not landed:
		return
	c.hit += 1
	if c.hit == 1:
		_landed(c, low)
	if c.stick != INF:
		c.rest = true
		c.turn = c.stick
		c.at.y += low - _deep(c) + 4.0  # it stands on its point
	elif c.hit > c.hops:
		c.rest = true
		c.turn = c.lie + roundf((c.turn - c.lie) / 180.0) * 180.0
		c.at.y += low - flat + 1.0
	else:
		c.v = Vector2(c.v.x * 0.5, -minf(absf(c.v.y) * 0.3, 2.6))


## How far down it reaches from its middle, turned as it is, world px.
func _deep(c: Dictionary) -> float:
	var turned := deg_to_rad(c.turn)
	return maxf(minf(c.half.x, c.half.y), absf(sin(turned)) * c.half.x + absf(cos(turned)) * c.half.y) - 1.0


## What a landing leaves and sounds like: the big ones with dust, a smear and a short jolt.
func _landed(c: Dictionary, low: float) -> void:
	var foot := Vector2(c.at.x, c.at.y + low)
	if not c.big and c.stick == INF:
		if _show.done == 2 and _show.get("ticks", 0) < 3:
			_show.ticks = _show.get("ticks", 0) + 1
			_sound("finish_chunk", {}, foot)
		return
	fx._floor("land_dust", foot, Color.WHITE, 0.0, signf(c.v.x) if c.v.x != 0.0 else 1.0, true)
	_mark(foot, "gore_pool", int(c.v.x > 0.0))
	fx._shake([1, 1, 4], Vector2.DOWN, -1)
	if c.stick != INF:
		_sound("finish_weapon", {"metal_ring": -8.0}, foot)
	else:
		_sound("finish_drop", {"body_fall": -4.0}, foot)


func _drip(sim: Sim, dt: float) -> void:
	for d: Dictionary in _show.drops:
		d.age += dt
		if not d.down and _moved(sim, d, 0.0, dt):
			d.down = true
			d.age = 60.0
		elif d.down and d.age >= 60.0 + SPLASH:
			_mark(d.at, "gore_splash", int(d.some) * 7 % 4)
	_show.drops = _show.drops.filter(func(d: Dictionary) -> bool: return d.age < (60.0 + SPLASH if d.down else 60.0))


## dt of free fall for one thing, `low` world px deep, `slack` of it perhaps in the floor already by its turning; true if it came to a floor.
func _moved(sim: Sim, one: Dictionary, low: float, dt: float, slack := 0.0) -> bool:
	if one.get("down", false):
		return false
	one.v = Vector2(one.v.x * pow(DRAG, dt), one.v.y + GRAVITY * dt)
	var was: float = one.at.y + low - slack
	one.at += one.v * dt
	if one.v.y <= 0.0:
		return false
	var g: int = sim.stage.landing(int(one.at.x * Fighter.SUB), int(was * Fighter.SUB), int((one.at.y + low) * Fighter.SUB))
	if g >= 0:
		one.at.y = sim.stage.surface_y(g) / float(Fighter.SUB) - low
	return g >= 0


## Every drawn frame: the halves' or the chunks' drawings of this moment, in the fighter's own light.
func place(sim: Sim) -> void:
	_under.queue_redraw()
	_top.queue_redraw()
	if _show.is_empty():
		return
	var t: int = sim.frame - int(_show.open)
	_shown = t
	var own: Dictionary = _show.own
	for k in _show.node.get_child_count():
		var node: FramePlayer = _show.node.get_child(k)
		if k == 0:
			node.visible = t >= 0 and _show.sure and _show.chunks.is_empty()
			if node.visible and _show.flat >= 0:
				_draw_part(node, own.flat, Vector2(own.flat[4], own.flat[5]), Vector2(own.flat[4], own.flat[5]), _show.at, 0.0, SQUASH[t] if t < SQUASH.size() else Vector2.ONE)
			elif node.visible:
				var c: Array = own["across" if _show.across else "down"][int(t >= 1)]
				_draw_part(node, c, Vector2(c[4], c[5]), Vector2(c[4], c[5]), _show.at, 0.0)
			continue
		node.visible = k <= _show.chunks.size()
		if node.visible:
			var c: Array = own.chunks[k - 1]
			var one: Dictionary = _show.chunks[k - 1]
			var mid := Vector2(c[2], c[3]) / 2.0
			_draw_part(node, c, mid, mid - Vector2(c[4], c[5]), one.at, snappedf(one.turn, 15.0), Vector2.ONE * (1.0 + maxf(one.near, 0.0) * 0.12))  # steps keep the pixels crisp


## Shows cell c of the fighter's sheet, its point `hold` on `at` (world px), turned; `ground`: his ground point from the
## cell's corner, so a chunk is lit as it was on the body.
func _draw_part(node: FramePlayer, c: Array, hold: Vector2, ground: Vector2, at: Vector2, turn: float, size := Vector2.ONE) -> void:
	var own: Dictionary = _show.own
	var body: Sprite2D = node.body
	body.texture = load(PATH + String(own.file))
	body.region_enabled = true
	body.region_rect = Rect2(c[0], c[1], c[2], c[3])
	body.offset = -hold
	body.scale = size * float(own.zoom)
	if body.material is ShaderMaterial:
		(body.material as ShaderMaterial).set_shader_parameter("ground", Vector2(c[0], c[1]) + ground)
	if body == node:
		body.scale.x *= _show.face
	else:
		node.scale.x = _show.face
	node.rotation_degrees = turn
	node.position = at * 2.0


## The floor's blood, on the fighters' own pixel size as all of it: the spots and smears that stay, the crushed one's pool spreading.
func _draw_floor() -> void:
	if _show.is_empty():
		return
	if _show.pool >= 0.0:  # the crown's last drawing, its lowest rows, wider and wider
		var s: Dictionary = fx.sheets.gore_crown
		var wide: float = roundf(lerpf(20.0, s.cell.x, smoothstep(0.0, 40.0, _show.clock + _shown * 0.2)))
		_cut_out(_under, s, Rect2((s.frames - 1) * s.cell.x + s.anchor.x - wide / 2.0, s.anchor.y - 1.0, wide, s.cell.y - s.anchor.y + 1.0), _show.at, Vector2(wide / 2.0, 1.0))
	for m: Dictionary in _show.marks:
		var s: Dictionary = fx.sheets[m.sheet]
		var tall: float = 4.0 if m.sheet == "gore_pool" else 2.0
		_cut_out(_under, s, Rect2(m.k * s.cell.x, s.cell.y - tall - 1.0, s.cell.x, tall), m.at, Vector2(s.anchor.x, tall - 1.0))


func _cut_out(canvas: Node2D, s: Dictionary, from: Rect2, at: Vector2, hold: Vector2) -> void:
	canvas.draw_set_transform((at * 2.0).round(), 0.0, Vector2(TEXEL, TEXEL))
	canvas.draw_texture_rect_region(s.tex, Rect2(-hold, from.size), from)


## What flies: the small bones and scraps, the strands, the fine drops and the mist, the drops (their cells go from short to
## long: the faster the longer) along their flight, and where one lands its splash.
func _draw_air() -> void:
	var one: Dictionary = _show if not _show.is_empty() else _blow
	if _grip >= 0 and not one.is_empty():
		var s: Dictionary = fx.sheets.gore_streak
		if _grip / int(s.ticks) < s.frames:
			var angle: float = snappedf(one.way.angle(), PI / 12.0)
			_blood(s, _grip / int(s.ticks), _struck + Vector2.from_angle(angle) * 12.0, angle)
			_blood(s, _grip / int(s.ticks), _struck - Vector2.from_angle(angle) * 12.0, angle + PI)
	if _show.is_empty():
		return
	for b: Dictionary in _show.bits:
		var c: Array = b.cell
		var size := Vector2(c[3], c[4])
		_top.draw_set_transform((b.at * 2.0).round(), deg_to_rad(snappedf(b.turn, 30.0)), Vector2(TEXEL, TEXEL))
		_top.draw_texture_rect_region(_show.art[c[0]], Rect2(-(size / 2.0).round(), size), Rect2(Vector2(c[1], c[2]), size))
	for spray: Dictionary in _show.sprays:
		one = spray
		var s: Dictionary = fx.sheets[one.sheet]
		var k: int = floori((_show.clock - one.since) / s.ticks) if one.chunk >= 0 or _show.flat < 0 or _show.done == 2 else _shown / int(s.ticks)
		if k >= 0 and k < s.frames:
			_blood(s, k, one.at + (_show.way * (_show.clock - one.since) * 1.5 if one.sheet == "gore_mist" else Vector2.ZERO) if one.chunk < 0 else _show.chunks[one.chunk].at, one.angle, signf(_show.way.x) if one.sheet == "gore_mist" and _show.way.x != 0.0 else 1.0)
	for d: Dictionary in _show.drops:
		var s: Dictionary = fx.sheets.gore_splash if d.down else fx.sheets.gore_drops
		var most: int = s.frames - 1
		var fast: int = int(d.v.length() / 9.0 * most) + (int(d.some) * 5) % 3 - 1
		_blood(s, int(d.some) * 7 % s.frames if d.down else clampi(fast, 0, most), d.at, 0.0 if d.down else snappedf(d.v.angle() + LEAN, PI / 12.0))


func _blood(s: Dictionary, k: int, at: Vector2, angle: float, flip := 1.0) -> void:
	_top.draw_set_transform((at * 2.0).round(), angle, Vector2(TEXEL * flip, TEXEL))
	_top.draw_texture_rect_region(s.tex, Rect2(-s.anchor, s.cell), Rect2(Vector2(k * s.cell.x, 0), s.cell))
