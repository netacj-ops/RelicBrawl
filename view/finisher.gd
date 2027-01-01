class_name Finisher
extends Node2D
## The blow that takes somebody's last life, by chance (rolls()): the cut opens where the blow landed, across the waist or
## down the middle, or he is crushed flat under it, his flesh tears the way
## the blow goes, and he bursts: his arms, his weapon and a mass of guts and bones are all that is left. main.gd owns one and steps it. View only.
## In stock it starts with the launch, and only if the flight ahead ends over a line whatever anybody presses
## (flight()); else the KO plays as ever. In stamina the blow is the KO. Online the answer is read from a confirmed
## state, the same for all; until then the loser is only held in the freeze: nothing shown is ever taken back.
## A blow that was to get it and could not promise it gets it at the line, once he is over it: he bursts back into the view.
## The KO that ends the match gets it all: the stop, the dark, the slow beat, the camera. While others fight on, one of
## `others` shows it at full speed, disturbs nobody, and what lies about fades.

const PATH := "res://art/fx/finish/"
const HEAVY := {"huscarl": ["nspecial", "slam", "lift", "heave"], "chief": ["sspecial", "bounce"], "monk": ["sspecial"],
	"knight": ["nspecial", "sspecial_air", "slash_4", "slash_4_back", "slash_4_up", "slash_4_down", "plunge", "dspecial"], "jaguar": ["dspecial", "dspecial_air", "slam_land"], "celtic_champion": ["nspecial", "pin", "pin_air"], "ronin": ["nspecial", "sspecial", "dspecial_air"], "han_vanguard": ["dspecial"], "legionary": ["pilum_on", "dspecial_air", "horse", "bull_charge"], "immortal": ["nspecial", "lion"], "impi": ["isijula_on", "stampede_ram", "stampede_leap", "toss_dive"]}  # specials: only what deals BIG or more
const TORN: PackedStringArray = ["shinobi/fsmash", "shinobi/usmash", "shinobi/dsmash",
	"medjay/nair", "medjay/bair", "medjay/uair", "medjay/fist", "medjay/rain", "medjay/dspecial_air",
	"jaguar/fsmash", "jaguar/usmash", "jaguar/dsmash", "pirate/dsmash"]  # the iron ball, sand and fire, the Jaguar's kick and claps; with fx_layers.json's "blunt": no edge
const CRUSH := {"huscarl": ["slam", "lift", "heave"], "chief": ["bounce"], "knight": ["dspecial", "plunge"], "medjay": ["dspecial_air"], "jaguar": ["dspecial", "dspecial_air", "slam_land"], "ronin": ["dspecial_air"], "han_vanguard": ["dspecial"], "legionary": ["dspecial_air", "bull_charge"], "impi": ["stampede_leap", "toss_dive"]}  # down from above, and every dair
const BIG := 130  # tenths of a %, before the 1 on 1's x1.2
const CLEAN := 90  # % of the move's strongest box it must deal: no weak edge, no first cut, no worn-out move
const SURE := 45  # frames from the launch to the line at the most
const DEEP := 170.0  # world px: how far under him the floor may be, to be crushed on it
const FLAT := 8  # frames until the crushed one bursts, fewer after a hard blow; for SQUASH of them he is still being pressed
const SQUASH: Array[Vector2] = [Vector2(0.75, 1.5), Vector2(1.15, 0.7), Vector2(1.05, 0.85)]  # his flat drawing's width and height
const STEEP := 60.0  # degrees from level: from here on the cut goes down the middle

const FREEZE := Vector2(4, 12)  # frames he is held where the sim itself does not stop for it: after the softest and the hardest blow
const LONGER := 0.0  # and where it does: this much on top for each `power` over 1.2
const HELD := Rollback.MAX_ROLLBACK  # online the cut opens this long after the launch: its answer is there by then
const TEAR := 6  # frames he is torn in two the way the blow goes, from the first one at full speed. Then he bursts
const TEETH := 22  # of the torn edge, in ROWS he bends
const ROWS := 9
const FAT: Array[float] = [0.5, 0.2, 0.32, 0.22, 0.55, 0.18, 0.36, 0.25, 0.42]  # the threads of flesh he hangs together by, how thick,
const ROOTS: Array[Vector2] = [Vector2(-9.2, -9.8), Vector2(-8.2, -7), Vector2(-4.4, -6), Vector2(-3.2, -2), Vector2(-2.2, -0.6), Vector2(1.8, 0.6), Vector2(5.8, 3.4), Vector2(8, 7.2), Vector2(9.2, 9.6)]  # where along the wound each hangs, above and below: in bunches, in their order: crossed they look braided,
const HOLDS: Array[int] = [99, 2, 4, 3, 99, 1, 5, 3, 99]  # and the frame each snaps; the last ones when he bursts
const TORN_FAR := 46.0  # world px the part the blow takes along is off by then
const SLOW_FROM := 5  # frames after the parting: the short slow beat, SLOW frames at PACE; the harder the blow the shorter, at last none (_slow())
const SLOW := 5
const PACE := 0.25
const POOF := 3  # frames right after the parting that run RUSH faster after a hard blow: gone at once, and at rest where they would be anyway
const RUSH := 0.5
const BURST := 98  # the win's words wait for it: the last pieces have come to rest, and it was quiet for half a second
const GRAVITY := 0.62  # world px a frame a frame
const AIR := 0.0065  # the air's drag, by the speed squared: the first frame is the fastest, and they still land in the picture
const BIG_AIR := 0.012  # the big pieces', the small ones', the bones' and scraps': these leave faster and are stopped sooner
const SMALL_AIR := 0.016
const BIT_AIR := 0.014
const SOFT := 2.5  # world px a frame: who comes down slower than this does not hop,
const SKID := 1.0  # and who still goes along faster than this then skids on, leaving blood every SMEAR world px
const SMEAR := 12.0
const DROPS := 14  # drops at the parting; then each chunk trails its own for TRAILS frames
const TRAILS := 26
const SURGES := 3.0  # of a torn end, BEAT frames each
const BEAT := 6.0
const POOLED := 110  # frames after the parting the pools still spread
const MOST_DROPS := 48  # in the air at once, and the spots on the floor: what a frame costs at the most
const MOST_MARKS := 40
const BITS := 60  # pieces of his insides
const MORE_DROPS := 36  # and in the place of the wake behind what comes at the camera, when nothing does
const FEW_DROPS := 20  # the same while others fight on: three of these at the most
const FEW_BITS := 24
const HEAP := 3  # every third of them falls where he stood
const NEAR := 10  # small ones thrown at the camera with the big one or two (view/gore_rush.gd), or into the arena when none are (rushes()); FEW_NEAR in the short version. They are of the BITS
const FEW_NEAR := 3
const GUTS: Array[Array] = [  # in guts.png, the flesh first (tools/art/fx/guts.py)
	[1, 1, 27, 20], [30, 1, 21, 20], [53, 1, 28, 23], [83, 1, 34, 32], [119, 1, 23, 14], [144, 1, 21, 14], [167, 1, 37, 14], [206, 1, 29, 9], [237, 1, 14, 15], [1, 35, 13, 8],
	[16, 35, 13, 14], [31, 35, 26, 10], [59, 35, 24, 8], [85, 35, 17, 6], [104, 35, 11, 5], [117, 35, 15, 12], [134, 35, 13, 11], [149, 35, 11, 8], [162, 35, 15, 15], [179, 35, 14, 6],
	[195, 35, 14, 9], [211, 35, 9, 7], [222, 35, 8, 8], [232, 35, 5, 5], [239, 35, 6, 3], [247, 35, 6, 5], [1, 52, 5, 4], [8, 52, 4, 4], [14, 52, 18, 7], [34, 52, 34, 34],
	[70, 52, 25, 25], [97, 52, 30, 34], [129, 52, 27, 27], [158, 52, 20, 21], [180, 52, 18, 18], [200, 52, 16, 16], [218, 52, 16, 16]]
const FADE := 150  # and when its pieces begin to go, then the killer's blood, and when all of it is gone
const FADE_BLOOD := 190
const GONE := 250
const PALE := 0.5  # what stays on the floor then: the fighters stay clear on it
const TEXEL := 0.4432  # game px a drawn px of blood is: the fighters' own
const LEAN := 0.51  # the drops are drawn flying up by this
const THICK := [0.6, 0.85, 1.5]  # a drop in the air, art px
const SPLASH := 5  # frames a landed drop's splash stands before only its spot is left
const IN := 14.0  # world px inside the view's edge: the middle of one who bursts at the line
const DARK := 0.72  # the stage's dim in the freeze
const TRAIL_OUT := 80  # frames from the blow on in which its trail stays out: the hold, his own freeze and the end of the swing
const TILT := 0.038  # radians the view leans into the blow before it breaks
const JERK := 8.0  # world px the view is thrown along the blow as it does
const KB := 140.0  # a blow this strong throws as WAYS says
const POWER := Vector2(0.55, 1.9)  # the least and the most `power`: the blow's launch speed in KBs, SPIKE more if it goes down. All goes by it: the hold, the burst, the pieces, the blood
const SPIKE := 0.35
const LAUNCH := 0.063  # world px a frame he is launched at, a point of knockback (tuning's launch_speed): the pieces take it along
## How the chunks fly, three ways a kind of blow, by the blow itself, so everybody sees the same: [px a frame out from his
## middle, with the blow, up, the spin, whether two big ones come past the camera, not one].
const WAYS := {
	"across": [[4.0, 9.0, 3.0, 1.0, false], [6.0, 6.0, 7.0, 1.5, false], [8.0, 6.0, 4.0, 1.2, true]],
	"down": [[7.0, 2.0, 2.0, 1.0, false], [4.0, 7.0, 2.0, 1.5, false], [9.0, 3.0, 3.0, 1.2, true]],
	"crush": [[9.0, 0.0, 4.0, 1.0, false], [6.0, 0.0, 7.5, 1.5, false], [11.0, 0.0, 3.0, 1.2, true]],
	"torn": [[9.0, 3.0, 3.0, 1.0, false], [6.0, 8.0, 4.0, 1.4, false], [8.0, 2.0, 6.5, 1.2, true]],
	"line": [[4.0, 12.0, 2.0, 1.0, false], [5.0, 9.0, 4.0, 1.4, false], [6.0, 11.0, 3.0, 1.2, true]],
}

## How near anybody could get, by the most there is in content/ (tests/core/test_finisher.gd): no blow lands sooner after
## a start, nothing travels faster or falls faster (the Jarl's leap both), no reach is longer (with half a body); _limits() has each one's own.
const SOONEST := 3
const TRAVEL := 13 * Fighter.SUB
const FALL := 11 * Fighter.SUB
const REACH := 99 * Fighter.SUB

static var on := true  # the player's own switch, "Finishing blows": this screen only
static var force := false  # tests and films: every one that can be shown is
static var force_rush := false  # tests and measurements: pieces come at the camera every time
static var path := "user://finisher.cfg"
static var _loaded := false
static var _far := {}  # fighter -> _limits()
static var _man: Dictionary = {}  # fighter -> {file, zoom, across (if drawn), down: two cells each, [x, y, w, h, feet x, feet y]; chunks: [x, y, w, h, the middle from the feet x, y], the big ones first; flat: a cell, if drawn; gore: [not read any more, spurting pieces], else 4 and 2; weapon: [its chunk, the turn it sticks in the floor at]; bits: [file, x, y, w, h, soft]; cloth: his scraps are marked to be coloured}; and "chance", % : {heavy, other}

static var _over_top := false  # flight()'s last answer goes over the top line
const FLESH := 29  # of the GUTS; what comes after are bones
const KO_UNDER := -8.0  # dB: the KO's boom, crowd, bell and horn leave the landings to be heard
const WET := {12: "finish_gush", 20: "finish_patter", 34: "finish_drip", 52: "finish_drip", 98: "finish_drip"}  # frames after the burst: the blood comes down
const LOUD := {"finish_smack": 9.0, "finish_poosh": 7.0, "finish_rip": 9.0, "finish_splat": 2.0, "finish_slap": 2.0, "finish_click": 2.0, "finish_drip": 2.0, "finish_gush": 7.0, "finish_patter": 6.0, "finish_boom": 9.0}  # dB; the others 4: the smack over all, the blow's own hit too
const MOST_HEARD := 14  # landings of small ones; FEW_HEARD in the short version
const FEW_HEARD := 6

static var _art := {}  # file -> picture: about 1 MB for all fighters, kept
var fx: Effects
var _blow: Dictionary = {}  # the last heavy blow on a last life: {who, by, f, across, torn, next: the state to read next}
var _due := {}  # fighter -> his _blow, if the last one on his last life was to get it: at the line, if not before
var _burst_at := -1  # the frame of this match's burst, kept after the show for wait()
var _show: Dictionary = {}  # the blow's, and {open, burst, sure, hp, at, flat, face, node, done, flown, clock, chunks, bits, drops, sprays, marks}
var _shown := 0  # frames since it opened, as last placed
var _grip := -1  # frames into the freeze of a blow that may be one, -1: none
var _hushed := -1  # the blow whose freeze was heard
var _struck := Vector2.ZERO  # where, world px
var others := {}  # fighter -> the Finisher of his KO while others fight on
var boss: Finisher  # whose `others` this one is among; null: the match's own
var floor_blood: FloorBlood  # the boss's
var _stale := false  # placed anew, not drawn yet
var _highest := -INF  # world px: the highest floor there is; nothing lands above it
var _under := Node2D.new()  # the blood on the floor, under every fighter
var _top := Node2D.new()  # what flies, over them
var _behind := Node2D.new()  # and what has not come down yet, under them
var _pale := Color.WHITE  # the light on bones
var _rush := GoreRush.new()  # and what comes at the camera
var _liquid := Liquid.new()  # his blood in the air
var _frames: Array = []  # the fighters as last drawn
var _made := {}  # {who, kind, node, halves}: his pieces, hung while the blow still holds him
var _halves: Array[Polygon2D] = []  # of him as he was struck, while he is torn
var _shock: ShockWave  # the boss's
var _bare: Dictionary = {}  # the wave alone, with the blood off: {at, way, f}


func _init() -> void:
	_top.z_index = Doll.Z_SPAN * 5
	_under.draw.connect(_draw_floor)
	_top.draw.connect(_draw_air)
	_behind.z_index = Doll.Z_SPAN - 1
	_behind.draw.connect(_draw_far)
	add_child(_under)
	add_child(_top)
	add_child(_behind)
	add_child(_rush)
	add_child(_liquid)


func _ready() -> void:
	if boss == null:
		floor_blood = FloorBlood.new()
		add_child(floor_blood)
		move_child(floor_blood, 0)
		_liquid.open()
		_shock = ShockWave.new()
		add_child(_shock)
		move_child(_shock, 0)


static func set_on(value: bool) -> void:
	on = value
	_loaded = true
	var c := ConfigFile.new()
	c.set_value("finisher", "on", value)
	c.save(path)


## Whether finishing blows are shown at all: not with the blood off (view/gore.gd).
static func shows() -> bool:
	return on and Gore.mode != Gore.OFF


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


## Reads the next of fighter `who`'s pictures not read yet and keeps it, one a call as FramePlayer.warm_next(); false once none is left.
static func _t_warm_next(who: String) -> bool:
	if not drawn().has(who):
		return false
	var own: Dictionary = drawn()[who]
	for file: String in [own.file] + own.get("bits", []).map(func(c: Array) -> String: return c[0]) + ["guts.png"]:
		if not _art.has(file):
			if Ahead.come(PATH + file):
				_art[file] = preload("res://view/_probe.gd").got(PATH + file)
				Transition.read(_art[file])
			return true
	return false


## A smash, a dair or a HEAVY special, by the move's strongest part (a held one's: at full charge). A slam's launch is a "throw".
static func heavy(e: Dictionary, sim: Sim) -> bool:
	if not e.type in ["hit", "throw"] or int(e.kb) <= 0:
		return false
	var by: Fighter = sim.fighters[int(e.attacker)]
	var mv: Moves.Move = LineRow.moves(e, int(e.attacker), sim).get_move(int(e.get("move", by.move)))
	if mv == null or (e.type == "throw") == mv.slam.is_empty():
		return false
	var best := 0 if mv.slam.is_empty() else mv.slam[2]
	for h in mv.hitboxes:
		best = maxi(best, h.damage)
	var dealt: int = int(e.damage) * (10 if sim.fighters.size() == 2 else 12) / 1200
	return dealt * 100 >= best * CLEAN and (mv.kind == Moves.Kind.SMASH or (dealt >= BIG
		and (mv.name == &"dair" or HEAVY.get(LineRow.who(e, int(e.attacker), sim), []).has(mv.name))))


static func _from_above(e: Dictionary, sim: Sim) -> bool:
	var by: Fighter = sim.fighters[int(e.attacker)]
	var mv: Moves.Move = LineRow.moves(e, int(e.attacker), sim).get_move(int(e.get("move", by.move)))
	return mv != null and (mv.name == &"dair" or CRUSH.get(LineRow.who(e, int(e.attacker), sim), []).has(mv.name))


## Whether this blow gets it, if it can: by the hit itself, so by the match's seed and presses, the same for everybody and in every replay.
static func rolls(e: Dictionary, sim: Sim) -> bool:
	return force or posmod(hash([_seed(e, sim), "roll"]), 100) < int(drawn().get("chance", {}).get("heavy" if heavy(e, sim) else "other", 0))


## Whether pieces of him come at the camera: only sometimes, by the blow's own seed, so everybody and every replay sees the same.
static func rushes(from: int) -> bool:
	return force_rush or posmod(hash([from, "rush"]), 100) < int(drawn().get("chance", {}).get("rush", 0))


static func _seed(e: Dictionary, sim: Sim) -> int:
	return hash([int(e.get("f", sim.frame - 1)), int(e.x), int(e.y), int(e.kb)])


static func _name(sim: Sim, i: int) -> String:
	return sim.who(i)


## Fighter t's last life is the last of that side, against one other side. `lives`: everybody's (_lives()), else as they are now.
static func last(sim: Sim, t: int, lives := PackedInt32Array()) -> bool:
	var sides := {}
	for i in sim.fighters.size():
		if i != t and (sim.fighters[i].lives if lives.is_empty() else lives[i]) > 0:
			sides[sim._side(i)] = true
	return (sim.fighters[t].lives if lives.is_empty() else lives[t]) <= 1 and sides.size() == 1 and not sides.has(sim._side(t))


## Everybody's lives right after event e: online it is heard up to 8 frames late, and somebody may have lost one since.
static func _lives(e: Dictionary, sim: Sim, state_of: Callable) -> PackedInt32Array:
	var state: PackedInt64Array = state_of.call(int(e.get("f", sim.frame - 1)) + 1)
	var out := PackedInt32Array()
	for i in sim.fighters.size():
		out.append(sim.fighters[i].lives if state.is_empty() else state[Sim.HEADER + i * Fighter.FIELDS.size() + Fighter.FIELDS.find(&"lives")])
	return out


## Frames until fighter t, whose launch has just started in `state`, is over a line and the match with it, or -1 if
## anything could still change that: the hitstun ends first, a surface is in the way, a weapon is in the air, somebody
## could reach t, the other side could be out before, or the clock runs out. The sim is left as it was.
static func _t_flight(sim: Sim, state: PackedInt64Array, t: int, most := SURE) -> int:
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


static var probe_line := false


static func _flight(sim: Sim, t: int, most: int) -> int:
	if probe_line:
		return -1
	var f: Fighter = sim.fighters[t]
	var stage: Stage = sim.stage
	if sim.finish_hold > 0 or sim.fighters.any(func(g: Fighter) -> bool: return g.shot != 0 and g.shot_left >= 0 and g.lives > 0):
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
		if _opens(g, t):
			return -1
		var from: int = _free_in(g, t)
		var far: Vector2 = _limits(g, _name(sim, i))
		for k in range(from + SOONEST, way.size()):
			if way[k].distance_to(Vector2(g.x, g.y)) <= far.x + far.y * (k - from):
				return -1
		lives_on = lives_on or not last(sim, t) or g.lives > 1 or _falls_in(g, stage) > way.size() - (0 if g.ground < 0 else from)
	_over_top = f.x >= stage.blast_left and f.x <= stage.blast_right and f.y < stage.blast_top
	return way.size() if lives_on else -1


## Each one's reach out of all his moves, before the fight: worked out at the first last blow, it made the picture of the burst long.
static func ahead(sim: Sim) -> void:
	for i in sim.fighters.size():
		_limits(sim.fighters[i], _name(sim, i))


## This fighter's own reach (x) and speed (y), sub-px, thrown weapons too: out of all his moves. In the middle of a special, or flung himself, he may be faster.
static func _limits(g: Fighter, who: String) -> Vector2:
	if who == "":
		return Vector2(REACH, TRAVEL)
	if not _far.has(who):
		var reach := 0.0
		var pace: float = Vector2(maxi(g._t.dash_speed, maxi(g._t.run_speed, g._t.air_speed)), maxi(g._t.fast_fall, g._t.air_jump)).length()
		for id in g._moves.names.size():
			var mv: Moves.Move = g._moves.get_move(id)
			if mv == null:
				continue
			for h in mv.hitboxes:
				if h.marked:  # it finds only whom he has cut already: _opens()
					continue
				for at: Vector2 in [Vector2(h.x, h.y), Vector2(h.x2, h.y2)]:
					reach = maxf(reach, (Vector2(at.x, at.y + Fighter.HEIGHT_PX / 2.0).length() + h.r + 12.0) * Fighter.SUB)
			var gone := 0.0
			for k in 60:
				for n in mv.movement.size():
					if k >= mv.movement[n].x and k <= mv.movement[n].y:
						var more: Vector2i = mv.fuller[n] if n < mv.fuller.size() else Vector2i.ZERO
						var along: int = absi(mv.along[n]) if n < mv.along.size() else 0
						gone += Vector2(absi(mv.movement[n].z) + absi(more.x) + absi(mv.steer[n]), absi(mv.rise[n].x) + absi(more.y)).length() + along
				pace = maxf(pace, gone / (k + 1) + (g._t.air_speed if mv.drift > 0 else 0))
			var bomb: Variant = mv.get("throws")  # the Shinobi's: its speeds by the stick, and how fast it falls
			if bomb is Array:
				for v: Vector2i in bomb:
					pace = maxf(pace, Vector2(v.x, maxi(absi(v.y), 5 * Fighter.SUB)).length())
		_far[who] = Vector2(reach, pace)
	var most: float = maxf(_far[who].y, TRAVEL)
	return Vector2(_far[who].x, most if g.state == Fighter.State.SPECIAL else clampf(Vector2(g.vx, g.vy).length() + (g.kb_speed if g.stun > 0 else 0), _far[who].y, most))


## g has cut t in the move he is in, and the cut opens yet (Moves.Hitbox.marked), however far t is by then.
static func _opens(g: Fighter, t: int) -> bool:
	return g.state == Fighter.State.SPECIAL and g._now().marks and (g.hit_mask >> t) & 1 == 1 and (g.hit_mask >> (t + Fighter.BLOCKED)) & 1 == 0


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
	_due = {}
	_bare = {}
	_burst_at = -1
	_grip = -1
	_hushed = -1
	_stop()
	_unhang()
	for one: Finisher in others.values():
		one.queue_free()
	others = {}
	if floor_blood != null:
		floor_blood.clear()


func _stop() -> void:
	if not _show.is_empty():
		_show.node.queue_free()
		_show = {}
		_rush.clear()
		_liquid.clear()


## Once a sim step, before anyone else hears its events. `state_of`(k): the saved state frame k started from, [] if it
## is gone; `confirmed`: the last final frame. Online the hits and throws are net/rollback.gd take_blows()'s, so all roll alike. dress(i, node) gives the node fighter i's light and colours.
func _t_step(events: Array[Dictionary], sim: Sim, confirmed: int, state_of: Callable, dress: Callable) -> void:
	if not shows():
		if not _show.is_empty() or not others.is_empty() or (floor_blood != null and floor_blood._view != null) or _grip >= 0 or not _blow.is_empty():  # switched off in a fight, or in the freeze before the show
			clear()
		if on:
			_blast(events, sim, state_of)
		return
	for e in events:
		if not e.type in ["hit", "throw"] or int(e.kb) <= 0 or Training.on or sim.rules.mode == MatchRules.Mode.TIME:
			continue
		var t: int = int(e.target)
		for one: Finisher in [self] + others.values():  # a new blow
			if not one._blow.is_empty() and one._blow.who == t:
				one._blow = {}
				if not one._show.is_empty() and not one._show.sure:
					one._stop()
		_due.erase(t)
		var lives := _lives(e, sim, state_of)
		if lives[t] > 1 or not drawn().has(fx._kind(t)) or has(t) or not rolls(e, sim):
			continue
		var to: Finisher = _whose(t, sim, lives)
		to._struck_down(e, sim)
		_due[t] = to._blow
	for one: Finisher in others.values() + [self]:  # the picture after the blow, in its freeze: not with the burst
		if not one._blow.is_empty() and sim.frame > int(one._blow.f) + 1 and one._show.is_empty():
			one._hang(int(one._blow.who), dress)
	for one: Finisher in others.values() + [self]:  # before the KOs: online a blow and its KO may be heard at once
		if not one._blow.is_empty() and sim.rules.mode != MatchRules.Mode.STAMINA and not one._blow.has("line"):
			one._launched(sim, confirmed, state_of, dress)
	for e in events:
		if e.type == "ko":
			_crossed(e, sim, state_of)
			_due.erase(int(e.player))
	for one: Finisher in others.values():
		one._on(events, sim, confirmed, dress)
	_on(events, sim, confirmed, dress)
	floor_blood.pale = move_toward(floor_blood.pale, 1.0 if not _show.is_empty() or others.values().any(func(one: Finisher) -> bool: return one._show.get("flown", FADE) < FADE) else PALE, 0.01)


## With the blood off nobody bursts, but the wave comes all the same: where he goes over the line.
func _blast(events: Array[Dictionary], sim: Sim, state_of: Callable) -> void:
	for e in events:
		if e.type in ["hit", "throw"] and int(e.kb) > 0:
			var t: int = int(e.target)
			_due.erase(t)
			if not Training.on and sim.rules.mode != MatchRules.Mode.TIME and _lives(e, sim, state_of)[t] <= 1 and drawn().has(fx._kind(t)) and rolls(e, sim):
				_due[t] = {}
		elif e.type == "ko" and _due.has(int(e.player)):
			_due.erase(int(e.player))
			var view: Rect2 = fx.view.grow(-IN)
			var over: Vector2 = (Vector2(float(e.x), float(e.y)) / Fighter.SUB).clamp(view.position, view.end)
			_bare = {at = over, way = (view.get_center() - over).normalized(), f = sim.frame, size = 1.0 if last(sim, int(e.player), _lives(e, sim, state_of)) else 0.6}
			_sound("finish_wave", {}, Vector2.INF, int(e.player), _bare.size < 1.0)


## The shockwave now, for the map, the light and its own grains: {} or {at: art px, way, age: frames since the burst, size, light, blood}.
func wave(sim: Sim) -> Dictionary:
	if not _show.is_empty() and _show.done == 2 and _show.flown < ShockWave.STIRS:
		return {at = _show.burst_at * 2.0, way = _show.way, age = _show.flown, size = 1.0 if boss == null else 0.6, light = _key(), blood = true}
	for one: Finisher in others.values():
		var its: Dictionary = one.wave(sim)
		if not its.is_empty():
			return its
	if not _bare.is_empty() and sim.frame - int(_bare.f) in range(ShockWave.STIRS):
		return {at = _bare.at * 2.0, way = _bare.way, age = sim.frame - int(_bare.f), size = _bare.size, light = _key(), blood = false}
	return {}


func _key() -> Color:
	return Color(String((Lighting.of(fx.ground) if fx.ground != "" else {}).get("key", "#ffe2b8")))


## Who shows fighter t's end: this one the match's last, else one of `others`.
func _whose(t: int, sim: Sim, lives: PackedInt32Array) -> Finisher:
	if last(sim, t, lives):
		return self
	if not others.has(t):
		others[t] = Finisher.new()
		others[t].fx = fx
		others[t].boss = self
		others[t].floor_blood = floor_blood
		add_child(others[t])
	return others[t]


## His last life went over a line, by a blow that was to get it and could not promise it: he bursts there, and back into the view.
func _t__crossed(e: Dictionary, sim: Sim, state_of: Callable) -> void:
	var t: int = int(e.player)
	if _due.get(t, {}).is_empty() or not e.line is int or int(e.lives) > 0 or int(e.get("attacker", -1)) < 0 or has(t):
		return
	if int(e.line) == Sim.Line.TOP and last(sim, t) and Decisive.due(sim, t):  # view/decisive.gd's
		return
	var over := Vector2(float(e.x), float(e.y)) / Fighter.SUB
	var view: Rect2 = fx.view.grow(-IN)
	var at: Vector2 = over.clamp(view.position, view.end)
	_whose(t, sim, _lives(e, sim, state_of))._blow = _due[t].merged({f = int(e.get("f", sim.frame - 1)), line = at + Vector2(0, Fighter.HEIGHT_PX / 2.0), torn = true, above = false,
		way = (view.get_center() - at).normalized()}, true)


## How hard the blow e was, 1 for one of KB: everything in its show goes by this.
static func power(e: Dictionary, above: bool) -> float:
	var down: bool = above or -sin(deg_to_rad(int(e.angle) / 100.0)) > 0.5
	return clampf(int(e.kb) / KB + (SPIKE if down else 0.0), POWER.x, POWER.y)


## Frames he is held for it where the sim itself does not stop (`held`: where it does, on top of that).
static func _hold(hard: float, held: bool) -> int:
	return maxi(roundi((hard - 1.2) * LONGER), 0) if held else roundi(remap(hard, POWER.x, POWER.y, FREEZE.x, FREEZE.y))


static func _slow(hard: float) -> float:
	return roundf(SLOW * clampf((1.3 - hard) / 0.5, 0.0, 1.0))


## The blow e may be one: what its show needs to know of it.
func _struck_down(e: Dictionary, sim: Sim) -> void:
	var by: Fighter = sim.fighters[int(e.attacker)]
	var mv: Moves.Move = LineRow.moves(e, int(e.attacker), sim).get_move(int(e.get("move", by.move)))  # null: a throw out of a grab
	var move := "%s/%s" % [fx._kind(int(e.attacker)), mv.name if mv != null else ""]
	var f: int = int(e.get("f", sim.frame - 1))
	var slope: float = absf(rad_to_deg(asin(sin(deg_to_rad(int(e.angle) / 100.0)))))
	_blow = {who = int(e.target), by = Sim.striker(e), f = f, across = slope < STEEP, above = _from_above(e, sim), lag = int(e.get("hitlag", 0)), next = f + 1, kb = minf(int(e.kb), 2.0 * KB), power = power(e, _from_above(e, sim)), seed = _seed(e, sim),
		axe = fx._kind(int(e.attacker)) in ["huscarl", "chief"], torn = TORN.has(move) or fx.layers.rules.get("blunt", []).has(move) or (e.type == "throw" and (mv == null or mv.slam.is_empty())),  # no edge
		way = Vector2.from_angle(-deg_to_rad(int(e.angle) / 100.0))}


func _on(events: Array[Dictionary], sim: Sim, confirmed: int, dress: Callable) -> void:
	if not _blow.is_empty() and (sim.rules.mode == MatchRules.Mode.STAMINA or _blow.has("line")):
		_spent(sim, confirmed, dress)
	if boss == null:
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
	if _show.sure and not _show.has("told"):
		_show.told = true
		print("NET finish blow %d who %d by %d seed %d power %.4f way %.4f across %s torn %s at the line %s" % [_show.f, _show.who, _show.by, _show.seed, _show.power, _show.way.angle(), _show.across, _show.torn, _show.has("line")])
	_burst_at = int(_show.open) + int(_show.burst)
	if _show.above and _show.own.has("flat") and _show.flat < 0 and _show.at != Vector2.INF:  # the floor he is crushed on; without one he is cut as by any other blow
		_show.flat = sim.stage.landing(int(_show.at.x * Fighter.SUB), int(_show.at.y * Fighter.SUB) - 4, int((_show.at.y + DEEP) * Fighter.SUB))
		_show.above = _show.flat >= 0
	fx._trails.erase(_show.who)
	fx.layers._trails.erase(_show.who)
	fx.feedback._flights.erase(_show.who)
	_cues(sim)
	if boss != null and _show.flown > GONE:
		_stop()


## The freeze of a heavy last blow, by the sim's own hold (in stamina by this one's): dark and quiet, a streak along the blow.
func _freeze(sim: Sim, confirmed: int) -> void:
	_grip = -1
	var one: Dictionary = _show if not _show.is_empty() else _blow
	if one.is_empty() or one.has("line"):  # there nothing stops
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
	return 0.0 if _show.is_empty() else DARK * clampf(1.0 - float(sim.frame - int(_show.open) - _part_at() - _slow(_show.power)) / 12.0, 0.0, 1.0)


## The view's lean, radians: into the blow in the freeze, thrown the other way as it breaks.
func _t_tilt(sim: Sim) -> float:
	var one: Dictionary = _show if not _show.is_empty() else _blow
	if one.is_empty() or not Effects.SHAKE_ON:
		return 0.0
	var dir: float = -1.0 if one.way.x < 0.0 else 1.0
	if _grip >= 0:
		return TILT * dir * smoothstep(0.0, 10.0, float(_grip))
	var t: int = sim.frame - int(_show.open) if not _show.is_empty() else 99
	return -0.8 * TILT * dir * pow(0.86, t) if t < 36 else 0.0


## The view thrown along the blow, world px.
func _t_jerk(sim: Sim) -> Vector2:
	var t: int = sim.frame - int(_show.open) if not _show.is_empty() else -1
	return -_show.way * JERK * float(_show.power) * pow(0.8, t) if t >= 0 and t < 24 and Effects.SHAKE_ON else Vector2.ZERO


## How much blood fighter i, whose blow it was, has on him, 0 to 1.
func stained(i: int) -> float:
	var much := 0.0
	for one: Finisher in others.values():
		much = maxf(much, one.stained(i))
	if _show.is_empty() or _show.has("line") or i != _show.by or _show.done != 2 or _show.flown <= SLOW_FROM:
		return much
	return maxf(much, 1.0 if boss == null else clampf(float(GONE - _show.flown) / (GONE - FADE_BLOOD), 0.0, 1.0))


## The frame since the opening he bursts on.
func _part_at() -> int:
	return clampi(roundi(FLAT / pow(_show.power, 2.0)), 2, FLAT) if _show.flat >= 0 else 0 if _show.has("line") else TEAR


## The show's own time, n frames after the parting of a blow this `hard`: the POOF first, then the slow beat.
static func clock(n: float, hard: float) -> float:
	return n + minf(n, POOF) * RUSH * clampf((hard - 1.0) * 4.0, 0.0, 1.0) - clampf(n - SLOW_FROM, 0.0, _slow(hard)) * (1.0 - PACE)


## Stamina: the blow took the last HP, so it is the KO and the sim stands still. At a line: he is over it on frame _blow.f.
func _spent(sim: Sim, confirmed: int, dress: Callable) -> void:
	var out: bool = sim.fighters[_blow.who].out_frame == _blow.f and sim.fighters[_blow.who].lives <= 0
	if not out:
		_blow = {}
		_stop()  # it was only a guess, and only the freeze was shown
		return
	if _show.is_empty():
		if _blow.has("line"):
			_begin(sim, sim.frame, 0, dress)  # online too: a KO is heard once it is final
			_show.at = _blow.line
			_show.face = -1.0 if _blow.way.x < 0.0 else 1.0
		else:
			_begin(sim, _blow.f + 1 + (maxi(_hold(_blow.power, false), HELD + 1) if boss == null else maxi(int(_blow.lag), 0 if confirmed == FightCamera.OFFLINE else HELD)), 0, dress)
			_show.hp = true
	if confirmed >= _blow.f:
		_show.sure = true
		_blow = {}


## Stock: reads the states since the blow until the launch starts, and asks flight() there; again once it is final.
func _t__launched(sim: Sim, confirmed: int, state_of: Callable, dress: Callable) -> void:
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
			if t < 0 or (boss == null and _over_top and Decisive.due(sim, _blow.who)):  # that one is view/decisive.gd's
				_stop()
			else:
				if _show.is_empty():
					var held: bool = boss != null or (sim.finish_target == _blow.who and sim.finish_frame >= int(_blow.f))  # else the sim did not stop for it: he is held here
					_begin(sim, k + maxi(0 if confirmed == FightCamera.OFFLINE else HELD, 0 if boss != null else _hold(_blow.power, held)), t, dress)
					if not held:
						_show.f = k  # its stop begins here
				_show.sure = final
				_show.burst = maxi(BURST, k + t - int(_show.open))
				_show.at = Vector2(at.call(&"x"), at.call(&"y")) / Fighter.SUB
			if final:
				_blow = {}
			return
		if final:
			_blow.next = k + 1


## The nodes of fighter `who`'s pieces, unseen, if they do not hang there yet.
func _hang(who: int, dress: Callable) -> void:
	var kind: String = fx._kind(who)
	if _made.get("who", -1) == who and _made.kind == kind:
		return
	_unhang()
	var parts := Node2D.new()  # the chunks, then the halves
	add_child(parts)
	for k in drawn()[kind].chunks.size() + 1:
		var node := FramePlayer.new(kind)
		dress.call(who, node)
		node.z_index = Doll.Z_SPAN * 5 - 2  # over every fighter: the winner stands in the pieces
		node.visible = false
		parts.add_child(node)
	var halves: Array[Polygon2D] = []
	for k in 2:
		var half := Polygon2D.new()
		half.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		half.z_index = Doll.Z_SPAN * 5 - 2 if k == 0 else Doll.Z_SPAN - 1  # what the blow leaves swings by behind the winner, not over his face
		half.visible = false
		parts.add_child(half)
		halves.append(half)
	_made = {who = who, kind = kind, node = parts, halves = halves}


func _unhang() -> void:
	if not _made.is_empty():
		_made.node.queue_free()
		_made = {}


func _t__begin(sim: Sim, open: int, t: int, dress: Callable) -> void:
	_hang(_blow.who, dress)
	var parts: Node2D = _made.node
	_halves = _made.halves
	_made = {}
	var own: Dictionary = drawn()[fx._kind(_blow.who)]
	while warm_next(fx._kind(_blow.who)):  # read before the countdown (main.gd _warm_next): nothing is left here
		pass
	_top.z_index = Doll.Z_SPAN * 5
	_show = _blow.merged({open = open, burst = maxi(BURST, t), sure = false, hp = false, at = Vector2.INF, flat = -1, own = own, done = 0, flown = 0,
		face = 1.0 if sim.fighters[_blow.who].x >= sim.fighters[_blow.by].x else -1.0, node = parts, clock = 0.0, chunks = [], bits = [], drops = [], sprays = [], marks = [], jets = []})
	_show.across = _show.across and own.has("across")  # not every fighter is drawn cut across the waist: then down the middle


## True while main.gd leaves fighter i as last drawn, struck: from the blow till he bursts, or is crushed.
func holds(i: int, sim: Sim) -> bool:
	return (not _show.is_empty() and _show.who == i and not _show.has("line") and (sim.frame < int(_show.open) or (_show.flat < 0 and _show.chunks.is_empty()))) or (others.has(i) and others[i].holds(i, sim))


## True while fighter i is not drawn, framed or marked where the sim has them: the show does it, till the KO.
func has(i: int) -> bool:
	return (not _show.is_empty() and _show.who == i) or (others.has(i) and others[i].has(i))


## Frames the win's words wait for the burst.
func wait(won_at: int) -> int:
	return maxi(_burst_at - won_at, 0)


## The short version: while others fight on, or with little blood (view/gore.gd).
func _few() -> bool:
	return boss != null or Gore.mode == Gore.LIGHT


## In stamina the sim stops mid-blow: how many frames fighter i's swing goes on by the show's clock, -1 when it is over.
func swing(i: int, sim: Sim) -> int:
	if _show.is_empty() or not _show.hp or _show.by != i:
		return -1
	var f: Fighter = sim.fighters[i]
	var n: int = maxi(sim.frame - int(_show.open), 0)
	return n if f.attacking() and f.state_frame + n < f._moves.get_move(f.move).len else -1


## How strong the trail of fighter i's blade shows: the last blow's goes out in the first ticks of the hold and stays out, else it lies over the loser like a sheet. By the sim's own hold, so without blood too; stamina has only the show's.
func trail(i: int, sim: Sim) -> float:
	var from := -1
	if sim.finish_frame >= 0 and i != sim.finish_target:
		from = sim.finish_frame
	elif not _show.is_empty() and _show.hp and _show.by == i:
		from = int(_show.f)
	var n: int = sim.frame - from
	return 1.0 if from < 0 or n > TRAIL_OUT else clampf(1.0 - n / 4.0, 0.0, 1.0)


## Where the camera looks for the show: the loser's middle in world px, INF without one.
func middle() -> Vector2:
	return Vector2.INF if _show.is_empty() or _show.at == Vector2.INF else _show.at - Vector2(0, Fighter.HEIGHT_PX / 2.0)


## True while the view stays as it was when he went over the line: he bursts at its edge.
func stays() -> bool:
	return _show.has("line")


## True until the slow beat is over: the camera stays close.
func close(sim: Sim) -> bool:
	return middle() != Vector2.INF and sim.frame < int(_show.open) + _part_at() + SLOW_FROM + _slow(_show.power)


## Where the winner stands, world px.
func winner_x(sim: Sim) -> float:
	return sim.fighters[_show.by].x / float(Fighter.SUB)


## The cues, each once, as its frame comes; then the flight, a tick a sim frame.
func _t__cues(sim: Sim) -> void:
	var s := _show
	var part: int = _part_at()
	var at: Vector2 = middle()
	var t: int = sim.frame - int(s.open)
	if s.done == 0 and t >= 0:
		s.done = 1
		_rush.clear()
		_rush.sheets = fx.sheets
		_rush.few = _few()
		_rush.tint = _light()
		_liquid.clear()
		_liquid.few = _few()
		_liquid.tint = _rush.tint
		if floor_blood != null:
			floor_blood.light = _rush.tint
		_pale = _light(true)
		if s.flat >= 0:
			s.at.y = sim.stage.surface_y(s.flat) / float(Fighter.SUB)
			at = s.at
			_sound("finish_squash", {"body_fall": 4.0}, at)
			_crushed(sim)
		if boss == null:  # it ducks every other sound
			_sound("finish_smack", {"ko_hit": 2.0}, at)
		_jolt(Effects.SHAKE_FINISH if part < TEAR else [1, 2, 6], s.way if s.flat < 0 else Vector2.DOWN)
	if s.done == 1 and s.flat < 0 and t < part:
		_tear(sim, t, float(t + 1) / part)
	if s.flat >= 0 and s.done == 1:
		_drip(sim, 1.0)
		_wet(sim, 1.0)
	if s.done == 1 and t >= part:
		s.done = 2
		_part(sim)
		var aside: bool = s.flat < 0 and not s.has("line") and s.across and absf(s.way.x) > 0.3  # heard on the side he is thrown to
		_sound("finish_poosh", {"ko": 0.0, "thump": 2.0}, Vector2(fx.view.position.x if s.way.x < 0.0 else fx.view.end.x, at.y) if aside else at)
		_sound("finish_wave", {}, Vector2.INF)
		_sound("finish_boom", {}, Vector2.INF)
		if part >= TEAR:
			_jolt(Effects.SHAKE_FINISH, s.way)
	while s.done == 2 and s.flown < t - part:
		_fly(sim, clock(s.flown + 1, s.power) - clock(s.flown, s.power) if boss == null else 1.0)
		s.flown += 1
		if s.flown == 2 and Sfx.KO_HYPE and boss == null:
			for layer: Array in Sfx.ko_layers(sim.fighters, s.who):
				fx._play(layer[0], layer[1] + KO_UNDER, s.who, at if layer[2] else Vector2.INF)
		if (s.flown == 75 or s.flown in WET and not _few()) and s.burst_at.x > sim.stage.floor_left / float(Fighter.SUB) and s.burst_at.x < sim.stage.floor_right / float(Fighter.SUB):
			var x: float = clampf(s.burst_at.x + s.way.x * 90.0, sim.stage.floor_left / float(Fighter.SUB), sim.stage.floor_right / float(Fighter.SUB))  # where most of it comes down
			_sound(WET.get(s.flown, "finish_drip"), {}, Vector2(x, sim.stage.floor_y / float(Fighter.SUB)))


## Frame t of the tear, `far` of it gone: the part the blow takes along goes off slowly, then fast; between the two the flesh is
## drawn long, and it bleeds. By then he hangs on nothing but that.
func _t__tear(sim: Sim, t: int, far: float) -> void:
	var s := _show
	if t == 0:
		var along: Vector2 = Vector2.RIGHT if s.across else Vector2.DOWN  # the wound's length
		s.rims = []
		var wound: Array = _wound()
		for k in FAT.size():
			var ends: Array = [wound[0] + along * ROOTS[k].x * wound[1], wound[0] + along * ROOTS[k].y * wound[1]]
			s.rims.append([{at = ends[0], from = ends[0]}, {at = ends[1], from = ends[1]}])
			_rush.strands.append({a = s.rims[k][0], b = s.rims[k][1], age = 0, snap = HOLDS[k], some = k * 1.7, fat = FAT[k], side = (0.09 * (k - 4) + 0.05 * sin(k * 2.2)) * (1.0 if s.across else s.face)})
	s.off = [_torn_off(far), s.way * TORN_FAR * 0.3 * pow(far, 1.6)]  # the legs drag after it
	var over: float = signf(s.way.x) if absf(s.way.x) > 0.05 else s.face
	s.turns = [over * (0.25 + 1.4 * far), over * (0.1 + 0.7 * far)] if s.across else [over * 0.7 * far, over * 0.25 * far]
	for pair: Array in s.rims:
		for k in 2:
			var to: Vector2 = _bent(k, pair[k].from)
			pair[k].v = to - pair[k].at
			pair[k].at = to
	for k in _rush.strands.size():
		var one: Dictionary = _rush.strands[k]
		one.age = t
		for n in 2 if t == HOLDS[k] else 0:  # this one snaps
			_drop(one.a.at.lerp(one.b.at, 0.4 + 0.2 * n), s.way.rotated((n - 0.5) * 1.8) * (1.5 + n), k * 5 + n)
	var mid: Vector2 = middle() + s.off[0] * 0.5
	if t == 0:
		var way: String = "l" if s.way.x < 0.0 else "r"
		_sound("finish_rip_" + ("short_" + way if _few() else "%s_%s" % ["crush" if s.torn else "axe" if s.axe else "blade", way if s.across else "d"]), {}, Vector2.INF)
	if t == 0:  # the first gushes, out of both edges, and a breath of spray
		var fast: float = 9.0 + 5.0 * float(s.power)
		_liquid.gush(mid, s.way, fast, 0.9, 2 if _few() else 4, 5 if _few() else 8, 3.3, s.seed % 9)
		if not _few():
			_liquid.gush(mid, s.way.rotated(-0.7 * over), fast * 0.7, 0.4, 2, 7, 2.2, s.seed % 9 + 4)
		_spit(mid, s.way, fast * 1.3, 0.6, 12 if _few() else 26, 0.42)
		s.pumps = []
		for k in 1 if _few() else 4:
			s.pumps.append({on = s.rims[[4, 6, 1, 7][k]][k % 2], way = s.way.rotated([0.25, -0.3, 0.5, 0.1][k]), fast = fast * 0.75, r = 2.7 - 0.25 * k, age = -0.6 * k, last = -1})
	_pump(1.0)
	if t in [2, 4] and (not _few() or t == 2):
		_spray("gore_burst", mid, s.way.angle(), 0.0)
	for k in 1 if _few() else 4 + t / 2:
		var some: int = t * 7 + k
		_drop(s.rims[some % s.rims.size()][k % 2].at, s.way.rotated((fposmod(some * 0.618, 1.0) - 0.5) * 1.6) * (2.0 + 7.0 * far * fposmod(some * 0.382, 1.0)) - Vector2(0, 1.0), some)
	s.clock += 1.0
	_drip(sim, 1.0)
	_wet(sim, 1.0)


## The wound's middle, world px, and how long it is by ROOTS, in the drawing he was struck in (tools/art/fx/waist.py): he leans, and his
## waist is not over his feet.
func _wound() -> Array:
	var frames: Array = _frames if boss == null else boss._frames
	var him: FramePlayer = frames[_show.who] if _show.who < frames.size() else null
	var rows: Array = _show.own.get("waist", {}).get(him.shown[0], []) if him != null and him.shown.size() > 1 else []
	var w: Array = rows[him.shown[1]] if not rows.is_empty() and him.shown[1] < rows.size() else [0.0, 10.0, 0.0, 18.0]
	return [middle() + Vector2(w[0] * signf(him.scale.x) if him != null else 0.0, 0.0), w[1] / 10.0] if _show.across else [middle() + Vector2(0.0, w[2]), w[3] / 10.0]


## How far off the part the blow takes along is, `far` through the tear, world px: along the blow, and always apart from the other.
func _torn_off(far: float) -> Vector2:
	var apart: Vector2 = Vector2.UP if _show.across else Vector2(signf(_show.way.x) if absf(_show.way.x) > 0.05 else _show.face, 0.0)
	var up: float = 9.0 * sin(far * PI * 0.5) if _show.way.y < 0.5 else 0.0  # in a curve
	return (_show.way * 0.85 + apart * 0.45).normalized() * TORN_FAR * pow(far, 0.85) - Vector2(0, up)


func _jolt(size: Array, way: Vector2) -> void:
	if boss == null:
		fx._shake(size, way, -1)


## Its own sound; the licensed files come in only at an export, without them the ones there are.
func _t__sound(slot: String, instead: Dictionary, at: Vector2, who := -1, aside := false) -> void:
	if who < 0:
		who = _show.who
	if fx.sound.takes.has(slot):
		fx._play(slot, LOUD.get("finish_rip" if slot.begins_with("finish_rip") else slot, 4.0) - (6.0 if slot in ["finish_wave", "finish_boom"] and (boss != null or aside) else 0.0), who, at)
		return
	for other: String in instead:
		fx._play(other, instead[other], who, at)


## Under the weapon the blood shoots out low to both sides; its pool comes with the burst (_part()).
func _t__crushed(sim: Sim) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = _show.seed
	_spray("gore_crown", _show.at, 0.0, 0.0)
	for side: float in [-1.0, 1.0]:
		_liquid.gush(_show.at + Vector2(10.0 * side, -3), Vector2(side, -0.22).normalized(), 12.0 * float(_show.power), 0.35, 2 if _few() else 3, 5 if _few() else 8, 2.3, _show.seed % 9 + side)
	for k in DROPS + 8:
		var low := Vector2(dice.randf_range(4.0, 12.0) * (1 if k % 2 else -1), dice.randf_range(-2.4, -0.4)) * float(_show.power)
		_drop(_show.at - Vector2(0, 3), low, k)
	for side: float in [-1.0, 1.0]:
		_dust(_show.at + Vector2(16.0 * side, 0), side)
		_dust(_show.at + Vector2(30.0 * side, 0), side, 3.0)


## The parting: every chunk goes out from his middle, one of three WAYS, and takes his own launch along. Heavy fighters and
## big pieces slower; a hard blow far faster, a soft one lets them drop close by.
func _t__part(sim: Sim) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = _show.seed
	var kind: String = "crush" if _show.flat >= 0 else "line" if _show.has("line") else "torn" if _show.torn else "across" if _show.across else "down"
	var way: Array = WAYS[kind][dice.randi() % 3]
	var hard: float = pow(_show.power, 1.8) * sqrt(100.0 / sim.fighters[_show.who]._t.weight)
	var along_v: Vector2 = _show.way * float(_show.kb) * LAUNCH / 9.0  # by WAYS' share, 9 the whole of it
	var snap: float = maxf(_show.power, 1.0)  # a hard blow's first frames are faster still, and spent as much sooner
	var hops: int = 1 + int(_show.power > 1.1) + int(_show.power > 1.5)
	var own: Dictionary = _show.own
	var rush: bool = rushes(_show.seed)
	var near: Array = [] if not rush else [1, 2] if way[4] and not _few() else [dice.randi_range(1, 2)] if way[4] or not _few() else []  # never his head
	var mid: Vector2 = middle() if kind != "crush" else _show.at - Vector2(0, 6)
	var here: Vector2 = _show.at  # his ground point: between what he was torn into
	if _show.has("off"):
		mid += _show.off[0] * 0.5
		here += _show.off[0] * 0.5
	_show.burst_at = mid
	var free: Vector2 = Vector2(_show.face, 0) if kind != "line" else _show.way  # away from the winner; from the line back into the picture
	var floored: bool = sim.stage.landing(int(here.x * Fighter.SUB), int(here.y * Fighter.SUB) - 4, int((here.y + 60.0) * Fighter.SUB)) >= 0
	var held: Array = _rush.strands.duplicate() if _show.has("off") else []  # by these he hung together: now they snap
	_rush.clear()
	for k in held.size():  # each goes on as liquid from where it hung, bent another way in every place: it curls and breaks up
		var line: Dictionary = _rush._line(held[k])
		var after := -1
		for j in range(0, line.at.size(), 4 if _few() else 3):
			var u: float = float(j) / line.at.size()
			var whirl: Vector2 = Vector2.from_angle(j * 0.75 + k * 2.4) * 2.6
			after = _liquid.add(line.at[j] / 2.0, _show.way * lerpf(11.0, 2.0, u) * (0.75 + 0.5 * fposmod(k * 0.618, 1.0)) + whirl, maxf(line.wide[j] * 0.8, 0.6), after) if line.wide[j] > 0.0 else -1
	_rush.sheets = fx.sheets
	_rush.guts = _art.get("guts.png")
	_rush.few = _few()
	_rush.tint = _light()
	_pale = _light(true)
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
		var big: bool = c[2] * c[3] > 700
		var v: Vector2 = ((out * way[0] - Vector2(0, way[2])) * hard + along_v * way[1] * with) * dice.randf_range(0.8, 1.2) * (0.85 if big else 1.2) * snap
		if k % 4 != 3 and kind in ["across", "down", "torn"]:  # three of four the way he was struck
			var go: Vector2 = _goes(k, floored)
			v += go * maxf(5.0 * snap - v.dot(go), 0.0)
		v.y = maxf(v.y, -11.0 * clampf(hard, 1.0, 1.5) * snap)
		var half := Vector2(c[2], c[3]) * float(own.zoom) / 4.0
		var lie: float = 90.0 if half.y > half.x else 0.0
		if kind == "crush":
			from.y = 2.0 - minf(half.x, half.y)
		_show.chunks.append({at = here + from, v = v, turn = lie if kind == "crush" else 0.0, spin = signf(v.x) * way[3] * dice.randf_range(9.0, 24.0) * float(_show.power), air = (BIG_AIR if big else SMALL_AIR) * sqrt(snap),
			half = half, lie = lie, stick = float(weapon[1]) * _show.face if k == weapon[0] else INF,
			big = big, hops = hops, hit = 0, rest = false, bleed = dice.randf(), near = -1.0})
		if k in near:
			var one: Dictionary = _show.chunks[-1]
			var last: float = GoreRush.most(half, fx.view, 6.5)
			one.merge({near = 0.0, spin = signf(one.spin) * dice.randf_range(16.0, 26.0), sheds = 1 if _few() else 3, drawn = true, tex = _art.get(own.file), cell = Rect2(c[0], c[1], c[2], c[3]), zoom = own.zoom, flip = _show.face}, true)
			_rush.throw(one, one.at, free.rotated(dice.randf_range(0.35, 0.75) * (1.0 if k == near[0] else -1.0) * (-_show.face)), remap(_show.power, POWER.x, POWER.y, 17.0, 13.0) + (3.0 if k != near[0] else 0.0), last, fx.view)
	if not rush:  # the two biggest to different sides, never one dark heap
		var by_size: Array = _show.chunks.duplicate()
		by_size.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.half.x * a.half.y > b.half.x * b.half.y)
		for k in mini(2, by_size.size()):
			by_size[k].sheds = 1 if _few() else 3
		if by_size.size() > 1 and by_size[0].v.x * by_size[1].v.x > 0.0:
			by_size[1].v.x *= -1.0
			by_size[1].spin *= -1.0
		_show.more = MORE_DROPS
	var n: int = FEW_BITS if _few() else BITS
	var close: int = 0 if not rush else FEW_NEAR if _few() else NEAR
	var first: float = dice.randf()
	for k in close:  # some near and quick, some far and slower
		var c := _gut(k * 3 + dice.randi() % 3 if k % 3 else FLESH + k % 8)
		var half: Vector2 = c.size * TEXEL / 4.0
		_rush.throw({half = half, turn = dice.randf() * 360.0, spin = dice.randf_range(18.0, 40.0) * (1 - 2 * (k % 2)), sheds = k % 2, drawn = false, tint = _rush.tint if k % 3 else _pale, tex = _art.get("guts.png"), cell = c, zoom = TEXEL, flip = 1.0},
			mid + Vector2(dice.randf_range(-12, 12), dice.randf_range(-20, 20)), free.rotated((fposmod(k * 0.618, 1.0) - 0.5) * 3.2), 11.0 + 9.0 * fposmod(k * 0.382, 1.0), GoreRush.most(half, fx.view, lerpf(8.0, 2.5, fposmod(k * 0.382, 1.0))), fx.view)
	for k in n - close:
		var bone: bool = k % 5 == 4
		var c := _gut(FLESH + (k / 5 + int(first * 9.0)) % (GUTS.size() - FLESH) if bone else int(FLESH * pow(fposmod(k * 0.618 + first, 1.0), 0.88)))  # more of the small ones
		var small: float = clampf(1.0 - maxf(c.size.x, c.size.y) / 34.0, 0.0, 1.0)
		var v: Vector2 = Vector2.from_angle(dice.randf_range(-PI, 0.15)) * Vector2(1.5, 1.0) * dice.randf_range(3.0, 7.0) * lerpf(1.2, 2.5, small) * hard + along_v * way[1] * dice.randf_range(0.4, 1.0)
		if k % 4 != 3 and kind != "crush":  # far the way he was struck, in long arcs
			v = (_goes(k, floored).rotated(dice.randf_range(-0.5, 0.5)) * dice.randf_range(5.0, 15.0) * lerpf(0.8, 1.3, small) * sqrt(hard) + along_v - Vector2(0, dice.randf_range(0.0, 4.0))).limit_length(24.0 / snap)
		if k % HEAP == 1:
			v = _goes(k, floored) * dice.randf_range(1.0, 5.0) + Vector2(dice.randf_range(-1.2, 1.2), dice.randf_range(-3.5, -0.5))
		v.y = maxf(v.y, -11.0 * clampf(hard, 1.0, 1.5))
		v *= snap
		_show.bits.append({at = mid + Vector2(dice.randf_range(-7.0, 7.0), dice.randf_range(-18.0, 18.0) if kind != "crush" else 2.0), v = v, air = BIT_AIR * sqrt(snap), turn = dice.randf() * 360.0, spin = signf(v.x) * dice.randf_range(14.0, 34.0),
			half = c.size * TEXEL / 4.0, lie = 90.0 if c.size.y > c.size.x else 0.0, stick = INF, big = false, hops = 2 if bone else int(small > 0.5), hit = 0, rest = false, bleed = -99.0, near = -1.0, cell = c, bone = bone,
			wet = not bone and c.get_area() > 60.0, clings = k % 3 == 0, sheds = int(not rush and k % 6 == 0)})
	for k in 1 if _few() else GoreRush.ROPES:
		_rush.fling(mid, (_goes(k, floored).rotated([-0.55, 0.1][k]) * 12.0 * minf(hard, 1.2) - Vector2(0, 1.5)).limit_length(13.0), [8.0, 6.0][k], k, _show.seed % 7 + k)
	_rush.burst(mid, _show.way, 14 if _few() else 46, clampf(_show.power, 0.8, 1.5), dice, rush)
	var gush: float = 13.0 * clampf(_show.power, 0.8, 1.5)
	for k in 2 if _few() else 6:  # the big ones: four ahead, one to a side, one back
		var to: Vector2 = _goes(k, floored).rotated([-0.12, 0.42, -0.6, 0.12, -1.7, 2.6][k])
		_liquid.gush(mid, to, gush * [1.25, 0.85, 1.0, 0.6, 0.6, 0.45][k], [0.5, 0.7, 0.3, 1.1, 0.6, 0.8][k], [4, 3, 2, 4, 2, 2][k] / (2 if _few() else 1), [10, 8, 11, 7, 6, 5][k] / (2 if _few() else 1), [4.6, 3.3, 2.4, 4.0, 2.4, 2.0][k], _show.seed % 11 + k * 1.3, FloorBlood.deep(fx.stage.id if fx.stage != null else "", k))
	for k in 2:
		_spit(mid, _goes(k, floored), gush * 1.3, [0.75, PI][k], (30 if k == 0 else 10) / (2 if _few() else 1), 1.0)
		_spit(mid, _goes(k, floored), gush * 1.6, [0.9, PI][k], (30 if k == 0 else 12) / (2 if _few() else 1), 0.42)
	_show.pumps = []  # out of the torn end of what flies, two or three surges
	for k in 1 if _few() else 4:
		if k < _show.chunks.size() and k != weapon[0]:
			_show.pumps.append({on = _show.chunks[k], way = (-_show.chunks[k].v).normalized().rotated(0.6 * (1 - 2 * (k % 2))), fast = 7.0, r = 2.5 if k < 3 else 1.8, age = -1.0 * k, last = -1})
	var under: int = sim.stage.landing(int(here.x * Fighter.SUB), int(here.y * Fighter.SUB) - 4, int((here.y + 60.0) * Fighter.SUB))
	for k: int in [0, -1, 1] if under >= 0 and not _few() else [0] if under >= 0 else []:  # these run together into one wide puddle
		_mark(sim, Vector2(here.x + 13.0 * k, sim.stage.surface_y(under) / float(Fighter.SUB)), 2.0 * k, true, _show.seed + k)
	for k in DROPS if rush or _few() else DROPS + MORE_DROPS:
		_drop(mid, (Vector2.from_angle(dice.randf_range(-PI, 0.3)) * dice.randf_range(2.0, 9.0) if k % 4 == 3 or kind == "crush" else _goes(k, floored).rotated(dice.randf_range(-0.6, 0.6)) * dice.randf_range(3.0, 14.0)) * float(_show.power) + along_v * way[1] * 0.4, k)
	var gore: Array = own.get("gore", [4, 2]) if not _few() else [4, 2]
	_spray("gore_fine", mid + Vector2(0, 8), 0.0, 0.0)
	var along: Vector2 = _show.way if kind != "crush" else Vector2(_show.face, -0.25).normalized()
	_show.jets = [{chunk = -1, at = mid, way = along, from = 0.0, to = 9.0, fast = 13.0 * float(_show.power), owed = 0.0}]  # along the blow, then spurts out of the big pieces
	for k in 1 if _few() else 3:
		_spray("gore_burst", mid + along * 9.0 * k * float(_show.power), snappedf(along.angle() + [0.0, -0.35, 0.3][k], PI / 12.0), k * 1.5)
	for k in mini(int(gore[1]), _show.chunks.size()):
		_spray("gore_burst", mid, -PI / 2.0 + 0.5 * along.x, 9.0 + k * 7.0, k)
		_show.jets.append({chunk = k, at = mid, way = Vector2(along.x * 0.6 + 0.3 * (1 - 2 * (k % 2)), -0.8).normalized(), from = 9.0 + k * 7.0, to = 14.0 + k * 7.0, fast = 6.0, owed = 0.0})
	_spray("gore_mist", mid, 0.0, 1.0)
	if not _few():  # where he was there is only spray
		_spray("gore_mist", mid - along * 14.0, 0.0, 3.0)
		_spray("gore_fine", mid - Vector2(0, 14), 0.0, 1.0)
		for k in 6:
			var round_him: float = snappedf(along.angle() + PI * pow((k + 1) / 6.0, 1.7) * (1 - 2 * (k % 2)), PI / 12.0)  # densest the way he was struck
			_spray("gore_burst", mid + Vector2.from_angle(round_him) * Vector2(8.0, 14.0), round_him, 0.4 * (k % 4))
	for j: Dictionary in _show.jets:
		j.from += _show.clock
		j.to += _show.clock


## The way piece k is flung: the blow's; with the floor under him one from above drives it out to the sides.
func _goes(k: int, floored: bool) -> Vector2:
	if not floored or _show.way.y < 0.3:
		return _show.way
	return Vector2(signf(_show.way.x) if absf(_show.way.x) > 0.5 else 1.0 - 2.0 * (k % 2), -0.25).normalized()


static func _gut(k: int) -> Rect2:
	var c: Array = GUTS[k]
	return Rect2(c[0], c[1], c[2], c[3])


## The map's light on what is not drawn as a fighter: its colour a little, and how dark it is there. `pale`: as on a fighter's shaded side.
func _t__light(pale := false) -> Color:
	var light: Dictionary = Lighting.of(fx.ground) if fx.ground != "" else {}  # not read off his material: a chain or stripes on him turn its colours white
	var c: Color = Color.WHITE.lerp(Color(String(light.get("key", "#ffffff"))), 0.55 if pale else 0.35) * float(light.get("exposure", 1.0))
	if pale and light.has("ambient"):
		c = c * lerpf(0.62, 1.0, smoothstep(0.28, 0.6, Color(String(light.ambient)).get_luminance()))
	return Color(c, 1.0)


func _t__spray(sheet: String, at: Vector2, angle: float, late: float, chunk := -1) -> void:
	_show.sprays.append({sheet = sheet, at = at, angle = angle, since = _show.clock + late, chunk = chunk})


func _drop(at: Vector2, v: Vector2, k: int) -> void:
	if _show.drops.size() < (FEW_DROPS if _few() else MOST_DROPS + int(_show.get("more", 0))):
		_show.drops.append({at = at, v = v, some = k, age = 0.0, down = false, off = FloorBlood.deep(fx.stage.id if fx.stage != null else "", k)})


## A puddle: on the main floor for good, `off` art px before its line (FloorBlood); on a thin platform a small one, with this show.
func _t__mark(sim: Sim, at: Vector2, off: float, big: bool, some: int) -> void:
	if _on_floor(sim, at):
		if floor_blood != null:
			floor_blood.stain(sim.stage, fx.sheets, at, off, big, some)
		return
	for k in sim.stage.platforms.size():
		var p: Vector3i = sim.stage.platforms[k]
		if absf(at.y - p.z / float(Fighter.SUB)) < 1.0 and k != Stage.MOVING.get(sim.stage.id, -1) and _show.marks.size() < MOST_MARKS:
			_show.marks.append({at = Vector2(clampf(at.x, p.x / float(Fighter.SUB) + 7.0, p.y / float(Fighter.SUB) - 7.0), at.y), k = FloorBlood.pick(fx.sheets.gore_puddles, false, some, 5)})
			return


func _on_floor(sim: Sim, at: Vector2) -> bool:
	return absf(at.y - sim.stage.floor_y / float(Fighter.SUB)) < 1.0


## The floor's dust, in its own colour and on the fighters' pixel size: the ring before it left out.
func _dust(at: Vector2, side: float, late := 0.0) -> void:
	_spray("land_dust", at, 0.0, late)
	_show.sprays[-1].merge({side = side, first = 5, tint = Color(Effects.GROUNDS[fx.ground][1] if Effects.GROUNDS.has(fx.ground) else Color.WHITE, 0.75)})


## One frame of the flight, dt of it in the show's time.
func _t__fly(sim: Sim, dt: float) -> void:
	_show.clock += dt
	_highest = sim.stage.floor_y / float(Fighter.SUB)
	for p: Vector3i in sim.stage.platforms:
		_highest = minf(_highest, p.z / float(Fighter.SUB))
	_highest -= 1.0
	_rush.step(fx.view)
	for k in _show.chunks.size():
		var c: Dictionary = _show.chunks[k]
		var lay: bool = c.rest
		if _show.has("more") and _on_brink(sim, c, 24.0 + 24.0 * (k % 4)):
			c.v.x *= pow(0.75, dt)  # more of him stays on the deck, and not in one heap at its end
		_tumble(sim, c, dt)
		if _show.has("more") and c.rest and not lay and c.stick == INF:  # where it lies, not only where it came down
			_mark(sim, Vector2(c.at.x, c.at.y + minf(c.half.x, c.half.y) - 1.0), 2.0, true, _show.seed + k)
		c.bleed += dt if _show.flown < TRAILS and not c.rest and c.near < 0.0 else 0.0
		if c.bleed >= 2.0:
			c.bleed -= 2.0
			_drop(c.at, c.v * 0.3, k + _show.flown)
	for c: Dictionary in _show.bits:
		_tumble(sim, c, dt)
		if c.has("hangs") and _show.flown < 150 and (_show.flown + int(c.turn)) % 17 == 0:
			_drop(c.at + Vector2(0, c.hangs), Vector2.ZERO, _show.flown)
	_rush.whip(sim.stage, dt)
	_trail()
	_pump(dt)
	for r: Dictionary in _rush.ropes:
		if r.rest and not r.has("wet"):
			r.wet = true
			for k in [1, GoreRush.LINKS - 2]:
				_mark(sim, r.p[k] + Vector2(0, 0.4), 2.0, false, k + _show.flown)
	for c: Dictionary in _show.chunks + _show.bits if _show.flown < TRAILS and _show.has("more") else []:
		if c.hit == 0 and c.get("sheds", 0) > 0:
			_rush.shed(c.at, c.v * dt, c.half, _show.flown, c.sheds)
	for j: Dictionary in _show.jets:
		if _show.clock < j.from or _show.clock > j.to:
			continue
		j.owed += dt * (1.5 if _few() else 3.0)
		while j.owed >= 1.0:
			j.owed -= 1.0
			var n: int = _show.get("spurted", 0)
			_show.spurted = n + 1
			var part: float = fposmod(n * 0.618, 1.0)  # evenly mixed, never two alike in a row
			_drop(j.at if j.chunk < 0 else _show.chunks[j.chunk].at, j.way.rotated((part - 0.5) * 0.7) * j.fast * (0.45 + 0.55 * fposmod(n * 0.382, 1.0)) - Vector2(0, 1.0 + 2.0 * part), n)
	_drip(sim, dt)
	_wet(sim, dt)
	_pool(sim)


## n points of spray or fine drops, a fan `wide` to either side of `way`; the thinner than Liquid.MIST are a mist.
func _spit(at: Vector2, way: Vector2, fast: float, wide: float, n: int, thick: float) -> void:
	for k in n:
		var one: float = fposmod(k * 0.618 + 0.13 * (_show.seed % 7), 1.0)
		var to: Vector2 = way.rotated((one - 0.5) * 2.0 * wide)
		_liquid.add(at + to * 6.0 * fposmod(k * 0.271, 1.0), to * fast * (0.25 + 0.75 * fposmod(k * 0.382, 1.0)), thick * (0.6 + 0.8 * fposmod(k * 0.733, 1.0)) if thick > Liquid.MIST else thick, -1, -1, FloorBlood.deep(fx.stage.id if fx.stage != null else "", k))


## The torn ends pump: SURGES, each weaker, every one a ribbon that breaks up.
func _pump(dt: float) -> void:
	for one: Dictionary in _show.get("pumps", []):
		one.age += dt
		var beat: float = one.age / BEAT
		var strong: float = sin(fposmod(beat, 1.0) * PI) * pow(0.62, floorf(beat))
		if beat < 0.0 or beat >= SURGES or strong < 0.12 or one.on.get("hit", 0) > 0 or one.on.get("near", -1.0) >= 0.0:
			one.last = -1
			continue
		one.last = _liquid.add(one.on.at, one.on.get("v", Vector2.ZERO) * 0.5 + one.way.rotated(0.75 * sin(one.age * 1.3 + one.r * 5.0)) * one.fast * strong, one.r * (0.5 + 0.6 * strong), one.last)


## What flies trails a line of blood: his pieces, some of the small ones, the loose end of a rope.
func _trail() -> void:
	if _show.flown > TRAILS:
		return
	for k in _show.chunks.size() + _show.bits.size():
		var bit: bool = k >= _show.chunks.size()
		if bit and k % (12 if _few() else 6) != 0:
			continue
		var c: Dictionary = _show.bits[k - _show.chunks.size()] if bit else _show.chunks[k]
		if c.hit > 0 or c.near >= 0.0 or c.get("bone", false):
			continue
		c.line = _liquid.add(c.at, c.v * 0.45 + Vector2.from_angle(_show.flown * 0.9 + k) * 0.8, maxf((0.8 if bit else 1.2) * (1.0 - 0.5 * _show.flown / TRAILS), 0.55), c.get("line", -1))
	for r: Dictionary in _rush.ropes:
		if not r.rest and _show.flown % 2 == 0:
			r.line = _liquid.add(r.p[GoreRush.LINKS - 1], (r.p[GoreRush.LINKS - 1] - r.o[GoreRush.LINKS - 1]) * 0.4, 0.9, r.get("line", -1))


## The liquid flies on, and where it comes down it stains, and splashes up and to the sides.
func _t__wet(sim: Sim, dt: float) -> void:
	var stains: int = 1 if _few() else 4  # a frame, at the most
	var crowns: int = 1 if _few() else 4
	for one: Array in _liquid.step(sim.stage, dt):
		var thick: float = one[2]
		if stains > 0 and (thick >= 1.4 or int(one[5]) % 3 == 0):
			stains -= 1
			_mark(sim, one[0], one[3], thick > 2.4, one[5])
		if crowns > 0 and thick >= 1.2 and not one[4]:
			crowns -= 1
			for k in 2 if _few() else 4:  # low to both sides, more the way it came
				var side: float = 1.0 - 2.0 * (k % 2)
				_liquid.add(one[0] - Vector2(0, 0.5), Vector2(side * (0.8 + 0.7 * k) + one[1].x * 0.22, -1.4 - thick * (0.75 if k < 2 else 0.4)), thick * (0.5 if k < 2 else 0.35), -1, -1, one[3], true)


## Where he lies it goes on running out of him: the pools under him spread and meet, run on the way he was struck, and over the deck's
## edge it falls in threads.
func _pool(sim: Sim) -> void:
	var now: int = _show.flown
	if boss != null or now < 14 or now > POOLED:
		return
	if now % (12 if _few() else 5) == 0:
		var lie: Array = (_show.chunks + _show.bits).filter(func(c: Dictionary) -> bool: return c.hit > 0 and not c.has("hangs"))
		if not lie.is_empty():
			var c: Dictionary = lie[now * 7 % lie.size()]
			var foot := Vector2(c.at.x + (_show.way.x * 0.3 * now + 9.0 * sin(now * 1.7)) * float(now) / POOLED, sim.stage.floor_y / float(Fighter.SUB))
			if absf(c.at.y - foot.y) < 14.0 and foot.x > sim.stage.floor_left / float(Fighter.SUB) and foot.x < sim.stage.floor_right / float(Fighter.SUB):
				_mark(sim, foot, FloorBlood.deep(fx.stage.id if fx.stage != null else "", now), true, now)
	if floor_blood == null:
		return
	for k in floor_blood.spouts.size():
		if (now + k * 7) % 19 == 0:
			var last := -1
			for j in 3:
				last = _liquid.add(floor_blood.spouts[k] / 2.0 - Vector2(0, 1.2 * j), Vector2(0, 0.5 - 0.2 * j), 0.95 - 0.2 * j, last)


## Over the main floor, `near` world px from the end it flies toward.
func _on_brink(sim: Sim, c: Dictionary, near: float) -> bool:
	var left: float = c.at.x - sim.stage.floor_left / float(Fighter.SUB)
	var right: float = sim.stage.floor_right / float(Fighter.SUB) - c.at.x
	return left > 0.0 and right > 0.0 and c.at.y < sim.stage.floor_y / float(Fighter.SUB) and (left if c.v.x < 0.0 else right) < near


## A chunk or a bit: it flies, comes down hard, hops `hops` times low, and lies. A weapon sticks. One at the camera is GoreRush's.
func _t__tumble(sim: Sim, c: Dictionary, dt: float) -> void:
	if c.rest or c.near >= 0.0:
		return
	if c.get("skids", false):
		_skid(sim, c, dt)
		return
	var flat: float = minf(c.half.x, c.half.y)
	var low: float = _deep(c)
	var landed: bool = _moved(sim, c, low, dt, low - flat + 1.0)
	if c.at.y > _highest:
		_wall(sim, c, dt)
	if c.hit == 0:
		c.turn += c.spin * dt
	else:  # it settles on its long side
		c.turn = lerpf(c.turn, c.lie + roundf((c.turn - c.lie) / 180.0) * 180.0, minf(1.0, 0.3 * dt))
	if not landed:
		return
	c.hit += 1
	if c.hit == 1:
		_landed(sim, c, low)
	if c.stick != INF:
		c.rest = true
		c.turn = c.stick
		c.at.y += low - _deep(c) + 4.0  # it stands on its point
	elif c.hit > c.hops or c.v.y < SOFT:
		c.v.y = 0.0
		c.rest = absf(c.v.x) < SKID
		c.skids = not c.rest
		c.turn = c.lie + roundf((c.turn - c.lie) / 180.0) * 180.0
		c.at.y += low - flat + 1.0
	else:
		if c.big and c.hit > 1:
			_mark(sim, Vector2(c.at.x, c.at.y + low), 1.0, false, c.hit)
		c.v = Vector2(c.v.x * 0.7, -minf(c.v.y * 0.42, 6.0))


## Along the floor on its long side till it is spent; a big one paints it. Over the edge it falls on.
func _skid(sim: Sim, c: Dictionary, dt: float) -> void:
	var foot: float = c.at.y + minf(c.half.x, c.half.y) - 1.0
	c.v.x *= pow(0.89, dt)
	c.at.x += c.v.x * dt
	c.smear = c.get("smear", 0.0) + absf(c.v.x) * dt
	if sim.stage.landing(int(c.at.x * Fighter.SUB), int((foot - 2.0) * Fighter.SUB), int((foot + 2.0) * Fighter.SUB)) < 0:
		c.skids = false
		if c.get("clings", false) and _on_floor(sim, Vector2(c.at.x, foot + 1.0)):  # over the end of the deck: it hangs there and drips
			var left: bool = c.at.x < sim.stage.floor_left / float(Fighter.SUB)
			c.hangs = maxf(c.half.x, c.half.y)
			c.at = Vector2((sim.stage.floor_left if left else sim.stage.floor_right) / float(Fighter.SUB), sim.stage.floor_y / float(Fighter.SUB) + 0.6 * c.hangs)
			c.turn = c.lie + 90.0
			c.v = Vector2.ZERO
			c.rest = true
			return
	elif c.big and c.smear >= SMEAR:
		c.smear = 0.0
		_mark(sim, Vector2(c.at.x, foot), 1.0, false, int(c.at.x))
	c.rest = c.skids and absf(c.v.x) < 0.4


## The main platform's side throws back what flies into it, and it bleeds there; its underside stops what comes from below.
func _wall(sim: Sim, c: Dictionary, dt: float) -> void:
	var s: Stage = sim.stage
	var from: float = s.floor_left / float(Fighter.SUB)
	var to: float = s.floor_right / float(Fighter.SUB)
	if c.at.y <= s.floor_y / float(Fighter.SUB) + 2.0 or c.at.y >= s.floor_bottom / float(Fighter.SUB) or c.at.x <= from or c.at.x >= to:
		return
	var was: float = c.at.x - c.v.x * dt
	if was > from and was < to:
		c.at.y = maxf(c.at.y, s.floor_bottom / float(Fighter.SUB))
		c.v.y = absf(c.v.y) * 0.35
		return
	c.at.x = from if c.v.x > 0.0 else to
	c.v.x *= -0.45
	if c.big:
		for k in 3:
			_drop(c.at, Vector2(c.v.x * (0.4 + 0.3 * k), -1.0 - k), k)


## How far down it reaches from its middle, turned as it is, world px.
func _deep(c: Dictionary) -> float:
	var turned := deg_to_rad(c.turn)
	return maxf(minf(c.half.x, c.half.y), absf(sin(turned)) * c.half.x + absf(cos(turned)) * c.half.y) - 1.0


## What a landing leaves and sounds like: the big ones with dust, a smear and a short jolt.
func _landed(sim: Sim, c: Dictionary, low: float) -> void:
	var foot := Vector2(c.at.x, c.at.y + low)
	if not c.has("cell") and c.stick == INF and c.half.x > 4.0 * c.half.y:  # a broken staff
		_heard("finish_staff", foot, true, {"wood": -4.0} if fx.sound.takes.has("wood") else {})
		return
	if c.big or c.get("wet", false) and maxf(c.half.x, c.half.y) > 1.6:  # it splashes
		for k in 2 if _few() or not c.big else 5:
			_drop(foot - Vector2(0, 2), Vector2((k - 2) * 1.3 + c.v.x * 0.35, -1.8 - k % 3), k)
	if c.get("wet", false):
		_mark(sim, foot, 1.0, false, int(c.at.x))
	if not c.big and c.stick == INF:
		_heard("finish_click" if c.get("bone", false) else "finish_splat" if c.v.y > 5.0 else "finish_slap", foot, false)
		return
	_dust(foot + Vector2(-8, 0), -1.0)
	_dust(foot + Vector2(8, 0), 1.0, 2.0)
	_mark(sim, foot, 1.0, true, _show.seed + _show.chunks.find(c))
	_jolt([1, 1, 4], Vector2.DOWN)
	if c.stick != INF:
		_heard("finish_weapon", foot, true, {"metal_ring": -8.0})
	else:
		_heard("finish_drop", foot, true, {"body_fall": -4.0})


## The rain of him, never a roar: one every 2 frames at most in the first 20 after the first, then every 4, MOST_HEARD in all; a big one always.
func _heard(slot: String, at: Vector2, big: bool, instead := {}) -> void:
	var now: int = _show.flown
	_show.merge({rain = now, next = now, heard = 0, turn = 0})
	if not big:
		_show.turn += 1
		if now < _show.next or _show.heard >= (FEW_HEARD if _few() else MOST_HEARD) or (_few() and _show.turn % 2 == 0):
			return
	_show.heard += 1
	_show.next = now + (2 if now - int(_show.rain) < 20 else 4)
	_sound(slot, instead, at)


func _drip(sim: Sim, dt: float) -> void:
	var left: Array = []
	for d: Dictionary in _show.drops:
		var age: float = d.age + dt
		d.age = age
		if d.down:
			if age >= 60.0 + SPLASH:
				_mark(sim, d.at, d.off, false, d.some)
				continue
		elif _moved(sim, d, 0.0, dt):
			d.down = true
			d.age = 60.0
			if not _on_floor(sim, d.at):
				d.off = 0.0
		elif age >= 60.0:
			continue
		left.append(d)
	_show.drops = left


## dt of free fall for one thing, `low` world px deep, `slack` of it perhaps in the floor already by its turning; true if it came to a floor.
func _moved(sim: Sim, one: Dictionary, low: float, dt: float, slack := 0.0) -> bool:
	if one.get("down", false):
		return false
	var v: Vector2 = one.v
	v = v / (1.0 + float(one.get("air", AIR)) * v.length() * dt) + Vector2(0, GRAVITY * dt)
	one.v = v
	var at: Vector2 = one.at
	var was: float = at.y + low - slack
	at += v * dt
	one.at = at
	if v.y <= 0.0 or at.y + low < _highest:
		return false
	var g: int = sim.stage.landing(int(at.x * Fighter.SUB), int(was * Fighter.SUB), int((at.y + low) * Fighter.SUB))
	if g >= 0:
		one.at.y = sim.stage.surface_y(g) / float(Fighter.SUB) - low
	return g >= 0


## Every drawn frame: the halves' or the chunks' drawings of this moment, in the fighter's own light.
func _t_place(sim: Sim, frames: Array = []) -> void:
	_frames = frames
	for one: Finisher in others.values():
		one.place(sim, frames)
	if _shock != null:
		_shock.place(wave(sim), sim.stage, fx.ground)
	_stale = true
	_rush.behind(not _show.is_empty() and _show.done == 2)
	_liquid.z_index = _rush._threads.z_index - 1
	if _show.is_empty():  # this one draws the blood of the others too: in their light, behind who fights on
		if boss == null and floor_blood != null and floor_blood._view == null and shows():
			floor_blood.ahead(sim.stage)
		for one: Finisher in others.values():
			if not one._show.is_empty():
				_liquid.tint = one._liquid.tint
				_liquid.z_index = mini(_liquid.z_index, one._liquid.z_index)
	var loose: Array = []
	for d: Dictionary in _show.get("drops", []):
		if not d.down:
			loose.append([d.at, d.v, THICK[int(d.some) % 3], d.off * minf(d.age / 20.0, 1.0)])
	_liquid.loose = loose
	if _show.is_empty():
		return
	var t: int = sim.frame - int(_show.open)
	_shown = t
	if boss == null and t >= 0 and t < BURST:  # the blow's own sparks, stones and dust are coarser than all of this
		fx._fx.clear()
		fx.layers._live.clear()
	var left: float = 1.0 if boss == null else clampf(float(FADE + 40 - _show.flown) / 40.0, 0.0, 1.0)
	_show.node.modulate.a = left
	_top.modulate.a = left
	_behind.modulate.a = left
	_rush.modulate.a = left
	_liquid.modulate.a = left
	if boss != null and _show.flown > 45:
		_top.z_index = 0
	var own: Dictionary = _show.own
	_place_halves(frames)
	for k in own.chunks.size() + 1:
		var node: FramePlayer = _show.node.get_child(k)
		if k == 0:
			node.visible = t >= 0 and _show.sure and _show.chunks.is_empty() and _show.flat >= 0  # crushed; else holds() keeps him struck
			if node.visible:
				_draw_part(node, own.flat, Vector2(own.flat[4], own.flat[5]), Vector2(own.flat[4], own.flat[5]), _show.at, 0.0, SQUASH[t] if t < SQUASH.size() else Vector2.ONE)
			continue
		node.visible = k <= _show.chunks.size()
		if node.visible:
			var c: Array = own.chunks[k - 1]
			var one: Dictionary = _show.chunks[k - 1]
			var mid := Vector2(c[2], c[3]) / 2.0
			node.visible = not one.get("gone", false)
			node.z_index = 0 if boss != null and one.rest else Doll.Z_SPAN * 5 - 2 if one.hit > 0 or one.near >= 0.0 else Doll.Z_SPAN - 1  # in the air behind the winner; at rest behind those who fight on
			_draw_part(node, c, mid, mid - Vector2(c[4], c[5]), one.at, snappedf(one.turn, 15.0), Vector2.ONE * float(one.get("size", 1.0)))  # steps keep the pixels crisp


## Once a drawn picture: what is asked for in a sim step is drawn after each of them, two for one picture where a PC is slow.
func _process(_delta: float) -> void:
	if not _stale:
		return
	_stale = false
	_under.queue_redraw()
	_top.queue_redraw()
	_behind.queue_redraw()
	_rush.place()
	_liquid.queue_redraw()
	if boss == null and _liquid._field != null:
		_liquid.show_all([_liquid] + others.values().map(func(one: Finisher) -> Liquid: return one._liquid), fx.view)


## A point of him, world px, now that he is torn: his part k is flung and turned, and bends, its far end more than its wound.
func _bent(k: int, from: Vector2) -> Vector2:
	var q: Vector2 = from - middle()
	return middle() + _show.off[k] + q.rotated(_show.turns[k] * (0.6 + 0.4 * minf(absf(q.y if _show.across else q.x) / 45.0, 1.0)))


## Him as he was struck, in two: the same picture, torn at his middle, its edge another one each frame, under flesh (_draw_air()).
func _place_halves(frames: Array) -> void:
	var torn: bool = _show.has("off") and _show.chunks.is_empty() and _show.who < frames.size() and (frames[_show.who] as FramePlayer).body != null
	for half in _halves:
		half.visible = torn
	if not torn:
		return
	var him: FramePlayer = frames[_show.who]
	him.visible = false  # main.gd shows him as long as holds() says
	var body: Sprite2D = him.body
	var set_to: Transform2D = him.transform if body == him else him.transform * body.transform
	var cut: Vector2 = set_to.affine_inverse() * (middle() * 2.0) - body.offset
	var cell: Rect2 = body.region_rect
	var down: int = 1 if _show.across else 0  # the axis from the wound to his ends
	var long: float = cell.size[1 - down]
	var at: float = clampf(cut[down], 1.0, cell.size[down] - 1.0)
	for k in 2:
		var after: bool = k == 1 if _show.across else (k == 1) == (_torn_off(1.0).x * set_to.x.x < 0.0)  # the one the blow takes along is on its side
		var reach: float = cell.size[down] - at if after else -at
		var points := PackedVector2Array()  # in his picture
		for j in TEETH + 1:
			var bite: float = (0.35 * _some(j + 40 * k) + 0.65 * _some(j + 40 * k + 97 * (_shown + 1))) * minf(7.0, absf(reach) * 0.8)
			var place_to: float = 0.0 if j == 0 else long if j == TEETH else lerpf(maxf(cut[1 - down] - 45.0, 1.0), minf(cut[1 - down] + 45.0, long - 1.0), (j - 1.0) / (TEETH - 2))
			points.append(_in_cell(down, place_to, at + bite * signf(reach)))
		var parts: Array = [PackedInt32Array(range(TEETH + 1) + [TEETH + 2, TEETH + 1])]
		for row in ROWS:
			var deep: float = at + lerpf(minf(8.0, absf(reach)) * signf(reach), reach, float(row) / (ROWS - 1))
			points.append(_in_cell(down, 0.0, deep))
			points.append(_in_cell(down, long, deep))
			if row > 0:
				var n: int = TEETH + 1 + 2 * row
				parts.append(PackedInt32Array([n - 2, n - 1, n + 1, n]))
		var half: Polygon2D = _halves[k]
		half.texture = body.texture
		half.material = body.material
		half.modulate = him.modulate
		var out := PackedVector2Array()
		var on_sheet := PackedVector2Array()
		for p in points:
			on_sheet.append(cell.position + p)
			out.append(_bent(k, set_to * (body.offset + p) / 2.0) * 2.0)
		half.polygon = out
		half.uv = on_sheet
		half.polygons = parts


static func _in_cell(down: int, along: float, deep: float) -> Vector2:
	return Vector2(along, deep) if down == 1 else Vector2(deep, along)


## 0 to 1, always the same for k, never like its neighbours.
static func _some(k: int) -> float:
	return fposmod(sin(k * 12.9898) * 43758.5453, 1.0)


## Shows cell c of the fighter's sheet, its point `hold` on `at` (world px), turned; `ground`: his ground point from the
## cell's corner, so a chunk is lit as it was on the body.
func _draw_part(node: FramePlayer, c: Array, hold: Vector2, ground: Vector2, at: Vector2, turn: float, size := Vector2.ONE) -> void:
	var own: Dictionary = _show.own
	var body: Sprite2D = node.body
	body.texture = _art[own.file]
	body.region_enabled = true
	body.region_rect = Rect2(c[0], c[1], c[2], c[3])
	body.offset = -hold
	body.scale = size * float(own.zoom)
	if body.material is ShaderMaterial:
		(body.material as ShaderMaterial).set_shader_parameter("ground", Vector2(c[0], c[1]) + ground)
		(body.material as ShaderMaterial).set_shader_parameter("region", Vector4(c[0], c[1], c[2], c[3]))  # the key light's edge stays on a cut piece
	if body == node:
		body.scale.x *= _show.face
	else:
		node.scale.x = _show.face
	node.rotation_degrees = turn
	node.position = at * 2.0


## The puddles on the thin platforms, on the fighters' own pixel size as all the blood.
func _t__draw_floor() -> void:
	if _show.is_empty():
		return
	var s: Dictionary = fx.sheets.gore_puddles
	for m: Dictionary in _show.marks:
		_under.draw_set_transform((m.at * 2.0).round(), 0.0, Vector2(TEXEL, TEXEL))
		_under.draw_texture_rect_region(s.tex, Rect2(-s.anchor, s.cell), Rect2(Vector2(m.k, FloorBlood.STEPS - 1) * s.cell, s.cell))


## The small ones until they come down: behind the fighters, none over the winner's face.
func _t__draw_far() -> void:
	for b: Dictionary in _show.get("bits", []):
		if b.hit == 0:
			_piece(b.cell, b.at, b.turn, _pale if b.bone else _rush.tint, _behind)


## What flies: the small bones and scraps, the strands, the fine drops and the mist, the drops (their cells go from short to
## long: the faster the longer) along their flight, and where one lands its splash.
func _t__draw_air() -> void:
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
		if b.hit > 0:
			_piece(b.cell, b.at, b.turn, _pale if b.bone else _rush.tint)
	for k in 10 if _show.has("off") and _show.chunks.is_empty() else 0:  # the raw edges of what he is torn into
		_piece(_gut([5, 16, 15, 17, 11][k / 2]), _show.rims[k / 2 * 2][k % 2].at, k * 60.0 + 90.0 * (_shown % 4), _rush.tint)
	for spray: Dictionary in _show.sprays:
		one = spray
		var s: Dictionary = fx.sheets[one.sheet]
		var k: int = int(one.get("first", 0)) + floori((_show.clock - one.since) / s.ticks) if one.chunk >= 0 or _show.flat < 0 or _show.done == 2 else int(one.get("first", 0)) + _shown / int(s.ticks)
		if k >= int(one.get("first", 0)) and k < s.frames:
			_blood(s, k, one.at + (_show.way * (_show.clock - one.since) * 1.5 if one.sheet == "gore_mist" else Vector2.ZERO) if one.chunk < 0 else _show.chunks[one.chunk].at, one.angle, signf(_show.way.x) if one.sheet == "gore_mist" and _show.way.x != 0.0 else float(one.get("side", 1.0)), one.get("tint", Color.WHITE))
	for d: Dictionary in _show.drops:  # in the air they are the liquid's (place())
		if d.down:
			_blood(fx.sheets.gore_splash, int(d.some) * 7 % fx.sheets.gore_splash.frames, d.at + Vector2(0, d.off / 2.0), 0.0)


func _piece(cell: Rect2, at: Vector2, turn: float, tint: Color, on_to: Node2D = _top) -> void:
	on_to.draw_set_transform((at * 2.0).round(), deg_to_rad(snappedf(turn, 30.0)), Vector2(TEXEL, TEXEL))
	on_to.draw_texture_rect_region(_art["guts.png"], Rect2(-(cell.size / 2.0).round(), cell.size), cell, tint)


func _blood(s: Dictionary, k: int, at: Vector2, angle: float, flip := 1.0, tint := Color.WHITE) -> void:
	_top.draw_set_transform((at * 2.0).round(), angle, Vector2(TEXEL * flip, TEXEL))
	_top.draw_texture_rect_region(s.tex, Rect2(-s.anchor, s.cell), Rect2(Vector2(k * s.cell.x, 0), s.cell), tint)


func step(events: Array[Dictionary], sim: Sim, confirmed: int, state_of: Callable, dress: Callable) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_step(events, sim, confirmed, state_of, dress)
	preload("res://view/_probe.gd").add("finisher.step", Time.get_ticks_usec() - _t0)


func place(sim: Sim, frames: Array = []) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_place(sim, frames)
	preload("res://view/_probe.gd").add("finisher.place", Time.get_ticks_usec() - _t0)


func _begin(sim: Sim, open: int, t: int, dress: Callable) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__begin(sim, open, t, dress)
	preload("res://view/_probe.gd").add("finisher._begin", Time.get_ticks_usec() - _t0)


func _part(sim: Sim) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__part(sim)
	preload("res://view/_probe.gd").add("finisher._part", Time.get_ticks_usec() - _t0)


func _tear(sim: Sim, t: int, far: float) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__tear(sim, t, far)
	preload("res://view/_probe.gd").add("finisher._tear", Time.get_ticks_usec() - _t0)


func _crushed(sim: Sim) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__crushed(sim)
	preload("res://view/_probe.gd").add("finisher._crushed", Time.get_ticks_usec() - _t0)


func _cues(sim: Sim) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__cues(sim)
	preload("res://view/_probe.gd").add("finisher._cues", Time.get_ticks_usec() - _t0)


func _launched(sim: Sim, confirmed: int, state_of: Callable, dress: Callable) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__launched(sim, confirmed, state_of, dress)
	preload("res://view/_probe.gd").add("finisher._launched", Time.get_ticks_usec() - _t0)


func _crossed(e: Dictionary, sim: Sim, state_of: Callable) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__crossed(e, sim, state_of)
	preload("res://view/_probe.gd").add("finisher._crossed", Time.get_ticks_usec() - _t0)


static func flight(sim: Sim, state: PackedInt64Array, t: int, most := SURE) -> int:
	var _t0 := Time.get_ticks_usec()
	var _r: int = _t_flight(sim, state, t, most)
	preload("res://view/_probe.gd").add("finisher.flight", Time.get_ticks_usec() - _t0)
	return _r


func _fly(sim: Sim, dt: float) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__fly(sim, dt)
	preload("res://view/_probe.gd").add("finisher._fly", Time.get_ticks_usec() - _t0)


func _wet(sim: Sim, dt: float) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__wet(sim, dt)
	preload("res://view/_probe.gd").add("finisher._wet", Time.get_ticks_usec() - _t0)


func _sound(slot: String, instead: Dictionary, at: Vector2, who := -1, aside := false) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__sound(slot, instead, at, who, aside)
	preload("res://view/_probe.gd").add("finisher._sound", Time.get_ticks_usec() - _t0)


func _spray(sheet: String, at: Vector2, angle: float, late: float, chunk := -1) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__spray(sheet, at, angle, late, chunk)
	preload("res://view/_probe.gd").add("finisher._spray", Time.get_ticks_usec() - _t0)


func _mark(sim: Sim, at: Vector2, off: float, big: bool, some: int) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__mark(sim, at, off, big, some)
	preload("res://view/_probe.gd").add("finisher._mark", Time.get_ticks_usec() - _t0)


func _tumble(sim: Sim, c: Dictionary, dt: float) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__tumble(sim, c, dt)
	preload("res://view/_probe.gd").add("finisher._tumble", Time.get_ticks_usec() - _t0)


func _draw_air() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__draw_air()
	preload("res://view/_probe.gd").add("finisher._draw_air", Time.get_ticks_usec() - _t0)


func _draw_far() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__draw_far()
	preload("res://view/_probe.gd").add("finisher._draw_far", Time.get_ticks_usec() - _t0)


func _draw_floor() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__draw_floor()
	preload("res://view/_probe.gd").add("finisher._draw_floor", Time.get_ticks_usec() - _t0)


func _light(pale := false) -> Color:
	var _t0 := Time.get_ticks_usec()
	var _r: Color = _t__light(pale)
	preload("res://view/_probe.gd").add("finisher._light", Time.get_ticks_usec() - _t0)
	return _r


func tilt(sim: Sim) -> float:
	var _t0 := Time.get_ticks_usec()
	var _r: float = _t_tilt(sim)
	preload("res://view/_probe.gd").add("finisher.tilt", Time.get_ticks_usec() - _t0)
	return _r


func jerk(sim: Sim) -> Vector2:
	var _t0 := Time.get_ticks_usec()
	var _r: Vector2 = _t_jerk(sim)
	preload("res://view/_probe.gd").add("finisher.jerk", Time.get_ticks_usec() - _t0)
	return _r


static func warm_next(who: String) -> bool:
	var _t0 := Time.get_ticks_usec()
	var _r: bool = _t_warm_next(who)
	preload("res://view/_probe.gd").add("finisher.warm_next", Time.get_ticks_usec() - _t0)
	return _r
