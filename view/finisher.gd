class_name Finisher
extends Node2D
## The blow that ends the match, when it is a heavy one (heavy()): whoever it kills comes apart where the blow landed,
## across the waist or down the middle, falls, and bursts as in any KO. main.gd owns one and steps it. View only.
## In stock it starts with the launch, and only if the flight ahead ends over a line whatever anybody presses
## (flight()); else the KO plays as ever. In stamina the blow is the KO. Online the answer is read from a confirmed
## state, the same for all; until then the loser is only held in the freeze: nothing shown is ever taken back.

const PATH := "res://art/fx/finish/"
const HEAVY := {"huscarl": ["nspecial", "slam", "lift", "heave"], "monk": ["sspecial"],
	"knight": ["nspecial", "sspecial", "plunge", "dspecial"]}  # specials: only what deals BIG or more
const BIG := 130  # tenths of a %, before the 1 on 1's x1.2
const SMALL := 80  # a smash's; its small first cuts and tails are under it
const TORN: PackedStringArray = ["monk"]  # no edge: the body breaks at once, and harder
const STEEP := 60.0  # degrees from level: from here on the cut goes down the middle

const FREEZE := 16  # stamina: the sim stops on the blow, so the freeze is made here; longer than any rollback
const HELD := Rollback.MAX_ROLLBACK  # online the cut opens this long after the launch: its answer is there by then
const SLID := 9  # frames after the cut opens: the halves well apart, down, the burst
const DOWN := 26
const BURST := 58
const STANDING := 40  # the burst when no lying cell is drawn: the halves lean apart and go
const DROP := 0.3  # world px a frame a frame
const FLOAT := 0.06  # the same over the abyss: the pieces are still in view when they burst

## How near anybody could get, by the most there is in content/ (tests/core/test_finisher.gd): no blow lands sooner after
## a start, nothing travels faster or falls faster (the Jarl's leap both), no reach is longer (with half a body).
const SOONEST := 3
const TRAVEL := 13 * Fighter.SUB
const FALL := 11 * Fighter.SUB
const REACH := 95 * Fighter.SUB

static var on := true  # the player's own switch, "Finishing blows": this screen only
static var path := "user://finisher.cfg"
static var _loaded := false
static var _man: Dictionary = {}  # fighter -> {file, zoom, across, down}: two or three cells each (the last one lying), [x, y, w, h, feet x, feet y]

var fx: Effects
var _blow: Dictionary = {}  # the last heavy blow on a last life: {who, by, f, across, torn, next: the state to read next}
var _burst_at := -1  # the frame of this match's burst, kept after the show for wait()
var _show: Dictionary = {}  # the blow's, and {open, burst, sure, hp, at, floor, face, node, done}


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


## A "hit" or a slam's "throw" event that is strong enough.
static func heavy(e: Dictionary, sim: Sim) -> bool:
	if not e.type in ["hit", "throw"] or int(e.kb) <= 0:
		return false
	var by: Fighter = sim.fighters[int(e.attacker)]
	if e.type == "throw" and by.state != Fighter.State.SPECIAL:
		return false
	var mv: Moves.Move = by._moves.get_move(int(e.get("move", by.move)))
	var dealt: int = int(e.damage) * (10 if sim.fighters.size() == 2 else 12) / 1200
	if mv.kind == Moves.Kind.SMASH:
		return dealt >= SMALL
	return dealt >= BIG and HEAVY.get(_name(sim, int(e.attacker)), []).has(mv.name)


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
static func flight(sim: Sim, state: PackedInt64Array, t: int) -> int:
	var was: PackedInt64Array = sim.save_state()
	var events: Array[Dictionary] = sim.events
	var scratch: Array = []
	for key in Sim.SCRATCH:
		scratch.append(sim.fighters[t].get(key))
	sim.load_state(state)
	var out: int = _flight(sim, t)
	sim.load_state(was)
	sim.events = events
	for k in Sim.SCRATCH.size():
		sim.fighters[t].set(Sim.SCRATCH[k], scratch[k])
	return out


static func _flight(sim: Sim, t: int) -> int:
	var f: Fighter = sim.fighters[t]
	var stage: Stage = sim.stage
	if sim.finish_hold > 0 or sim.fighters.any(func(g: Fighter) -> bool: return g.shot != 0 and g.lives > 0):
		return -1
	var way := PackedVector2Array()  # t, frame by frame
	f._probe = true
	for k in BURST:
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
		if e.type in ["hit", "throw"] and drawn().has(fx._kind(int(e.target))) and heavy(e, sim) and last(sim, int(e.target)) \
				and not Training.on and sim.rules.mode != MatchRules.Mode.TIME:
			var f: int = int(e.get("f", sim.frame - 1))
			var slope: float = absf(rad_to_deg(asin(sin(deg_to_rad(int(e.angle) / 100.0)))))
			_blow = {who = int(e.target), by = int(e.attacker), f = f, across = slope < STEEP, torn = TORN.has(fx._kind(int(e.attacker))), next = f + 1}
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
				_stand(Vector2(float(e.x), float(e.y)), sim)
	if sim.frame >= _show.open and not _show.sure:
		_burst_at = -1
		_stop()
		return
	_burst_at = int(_show.open) + int(_show.burst)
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
			var t: int = flight(sim, state, _blow.who)
			if t < 0:
				_stop()
			else:
				if _show.is_empty():
					_begin(sim, k + (0 if confirmed == FightCamera.OFFLINE else HELD), t, dress)
				_show.sure = final
				_show.burst = maxi(BURST if _show.lies else STANDING, k + t - int(_show.open))
				_stand(Vector2(at.call(&"x"), at.call(&"y")), sim)
			if final:
				_blow = {}
			return
		if final:
			_blow.next = k + 1


func _begin(sim: Sim, open: int, t: int, dress: Callable) -> void:
	var node := FramePlayer.new(fx._kind(_blow.who))
	dress.call(_blow.who, node)
	node.set_grounded(false)
	node.z_index = Doll.Z_SPAN * 5 - 2  # over every fighter: the winner stands in the pieces
	node.visible = false
	add_child(node)
	var cells: Array = drawn()[node.warrior]["across" if _blow.across else "down"]
	_show = _blow.merged({open = open, burst = maxi(BURST if cells.size() > 2 else STANDING, t), lies = cells.size() > 2, sure = false, hp = false, at = Vector2.INF, floor = INF,
		face = 1.0 if sim.fighters[_blow.who].x >= sim.fighters[_blow.by].x else -1.0, node = node, done = 0})


## The show's place: the loser's ground point in sim px as the blow left it, and the floor under it.
func _stand(at: Vector2, sim: Sim) -> void:
	_show.at = at / Fighter.SUB
	var g: int = sim.stage.landing(int(at.x), int(at.y), 1 << 30)
	_show.floor = sim.stage.surface_y(g) / float(Fighter.SUB) if g >= 0 else INF


## True while main.gd leaves fighter i as last drawn: held on the blow, the cut not open yet.
func holds(i: int, sim: Sim) -> bool:
	return has(i) and sim.frame < _show.open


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
func middle(sim: Sim) -> Vector2:
	return Vector2.INF if _show.is_empty() or _show.at == Vector2.INF else _feet(sim) - Vector2(0, Fighter.HEIGHT_PX / 2.0)


## True until the burst: the camera stays close.
func close(sim: Sim) -> bool:
	return middle(sim) != Vector2.INF and sim.frame < int(_show.open) + int(_show.burst)


## The cues, each once, as its frame comes.
func _cues(sim: Sim) -> void:
	var s := _show
	var cues: Array = [[0, "open"], [SLID if s.torn else DOWN, "down"], [int(s.burst), "burst"], [int(s.burst) + 60, "end"]]
	while s.done < cues.size() and sim.frame - int(s.open) >= int(cues[s.done][0]):
		var what: String = cues[s.done][1]
		var at: Vector2 = _feet(sim) - Vector2(0, Fighter.HEIGHT_PX / 2.0)
		match what:
			"open":
				fx._play("ko_hit", 2.0, s.who, at)
				fx._play("thump", 2.0, s.who, at, 0.6)
				fx._shake(Effects.SHAKE_FINISH if s.torn else Effects.SHAKE_KO, Vector2.RIGHT if s.across else Vector2.DOWN, -1)
				_gore(at, s.face)
				if s.torn:
					_gore(at, -s.face)
			"down":
				if s.lies:
					fx._play("body_fall", 1.0, s.who, at, 0.8)
					_gore(at + Vector2(0, Fighter.HEIGHT_PX / 4.0), -s.face)
			"burst":
				fx._play("ko", 0.0, s.who, at)
				fx._play("thump", 0.0, s.who, at)
				if Sfx.KO_HYPE:
					for layer: Array in Sfx.ko_layers(sim.fighters, s.who):
						fx._play(layer[0], layer[1], s.who, at if layer[2] else Vector2.INF)
				fx.ko_burst(_feet(sim), s.who, Vector2.UP)
				fx._shake(Effects.SHAKE_KO, Vector2.UP, -1)
			"end":
				if sim.winner() != -1:
					_stop()
				return  # else still on the way to the line, unseen
		s.done += 1


func _gore(at: Vector2, face: float) -> void:
	fx._sheet("gore", at, Color.WHITE, 0.0, face)


## The loser's ground point now: down to the floor under it, or on out of the view.
func _feet(sim: Sim) -> Vector2:
	var t: float = clampf(sim.frame - int(_show.open), 0.0, _show.burst)
	return Vector2(_show.at.x, minf(_show.at.y + (FLOAT if _show.floor == INF else DROP) * t * t / 2.0, _show.floor))


## Every drawn frame: the halves' drawing of this moment, in the fighter's own light.
func place(sim: Sim) -> void:
	if _show.is_empty():
		return
	var t: int = sim.frame - int(_show.open)
	var node: FramePlayer = _show.node
	node.visible = t >= 0 and t < _show.burst and _show.sure
	if not node.visible:
		return
	var own: Dictionary = drawn()[node.warrior]
	var feet := _feet(sim)
	var k: int = 1 if t >= SLID or _show.torn else 0
	if t >= (SLID if _show.torn else DOWN) and feet.y >= _show.floor and _show.lies:
		k = 2
	var c: Array = own["across" if _show.across else "down"][k]
	var body: Sprite2D = node.body
	body.texture = load(PATH + String(own.file))
	body.region_enabled = true
	body.region_rect = Rect2(c[0], c[1], c[2], c[3])
	body.offset = Vector2(-c[4], -c[5])
	body.scale = Vector2(own.zoom, own.zoom)
	if body.material is ShaderMaterial:
		(body.material as ShaderMaterial).set_shader_parameter("ground", Vector2(c[0] + c[4], c[1] + c[5]))
	if body == node:
		body.scale.x *= _show.face
	else:
		node.scale.x = _show.face
	node.position = feet * 2.0
