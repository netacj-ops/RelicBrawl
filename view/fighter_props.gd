class_name FighterProps
extends Node2D
## What a fighter's own drawing does not hold: his thrown weapon, the vulture that carries him, the wind and the bird of his ball, and the ancestor who repeats a
## smash, answers a counter, nods at a taunt and hands the thrown axe back. Drawn from his own sheets (FramePlayer), from the
## sim's state alone, and only for a fighter whose sheets have the pieces. View only: nothing is written back.
## Everything here is in main.gd's px (the 960x540 view); `front` lies over all fighters, `back` behind them.

const TURN := 16  # frames a turn of the axe
const REST := Fighter.SHOT_REST
const HAND_OVER := 12  # the last frames of the rest: the ancestor's arm gives it back
const ARM := Vector2(-63.4, -58.2)  # the arm's middle from the ground point, its hand at his back hand
const FADE_IN := [0.2, 0.4, 0.6, 0.75]  # the ancestor comes in hard steps, 2 frames each, and leaves over 10
const STEP_OUT := 10
## His ancestor's drawing for a move, and the frame of the move his swing starts on (its blow then falls on the hit's frame).
const REPEATS := {"fsmash": ["anc_fsmash", 19], "usmash": ["anc_usmash", 19], "dsmash": ["anc_dsmash", 17]}
## His answer to a counter is the larger ancestor, made whole before the Warchief: his ground point is so many view px ahead of him.
const AHEAD := 62
const BLOW := [6, 10]  # the answer's frame his swing starts on, and that drawing's own; until then he takes shape, through the freeze too
const ARC_FROM := 9  # the answer's frame his club comes over the top
const SHAPING := [0.6, 0.75, 0.9, 0.95]  # how much he shows, 3 frames each
const STRIKES := 10  # the answer's frame his club lands: the sparks
const PARTS := 21  # the answer's frame he begins to tear apart: the wisps leave him again
const FINE := ["axe_flecks", "anc_wisps", "anc_sparks", "anc_sparks"]  # the last is his twin's
const NOD_AT := 30  # of the taunt
const NOD_X := -46  # view px: he nods from behind the Warchief's shoulder, not from inside him
## While his thrown axe is out he shows one axe: the drawings that stand for his own then. The short ways between them (a turn, the
## first steps, a landing) borrow the nearest. The rest of his moves keep both.
const ONE_AXE := {"idle": "idle_one", "idle2": "idle_one", "turn": "idle_one", "walk": "walk_one", "run": "run_one", "dash": "run_one",
	"jumpsquat": "land_one", "jump": "jump_one", "jump_back": "jump_one", "fall": "fall_one", "fastfall": "fall_one", "land": "land_one", "landing_lag": "land_one"}
const AIR_THROW := 37  # from here on his throw in the air is drawn with both axes again
## The fine marks of the smaller ancestors: the frame of his swing his club strikes on, and where, view px from his ground point.
const SMACKS := {"anc_fsmash": [11, Vector2(69.7, -60.3)], "anc_usmash": [8, Vector2(-10.4, -90.5)], "anc_dsmash": [9, Vector2(-62.4, -54.1)]}
const ARM_HAND := Vector2(26, 2)  # the hand of the arm that gives the axe back, from its middle
const TOSS := [7, 17]  # the up air throws the axe over his head and catches it
const TOSS_PATH: Array[Vector2] = [Vector2(40, -100), Vector2(32, -132), Vector2(12, -132), Vector2(8, -93)]
## The vulture (redesigns/chief/up_b_vulture/clip.py is the clip the owner approved). Frames of the up special: it dives in from
## the first, its claws are over his hands from the second to the third, on which it lets go. Its two strips run on without a gap.
const BIRD := [2, 13, 49]
const FISTS := Vector2(10.3, -92.0)  # the middle of his two, from the ground point, in every drawing in which he hangs
const CLAWS := Vector2(0, -19.1)  # the middle of its claws in its strips
const DIVES := Vector3(150, 110, 1.6)  # from so far behind and above, and how steeply it levels out
const FEATHERS := 66  # of its strip: the last few feathers, all that is left when he is hit in its claws
const SEE_THROUGH := [[0, 0.45], [4, 0.62], [7, 0.78], [55, 0.7], [58, 0.62], [62, 0.55], [66, 0.5]]  # from this frame of its strip
## The wind ball's own drawings (redesigns/chief/side_b_fx), each strip made round his ground point ROLL_AT view px behind the
## place it is packed at, and played by the ball's clock (_roll_clock()): [strip, how much it shows, in the bounce too, the ball's frame it begins on].
## A new effect is a new strip and a line here.
const ROLL := [["roll_wind", 0.85, false, 5], ["roll_wrap", 0.95, true, 0], ["roll_bird", 0.9, true, 0]]
const ROLL_AT := 92.0
const HIT_STOP := 6  # the freeze of its hit
const RING := "roll_ring"  # pressed out over the floor where the ball bounces; it stays there
var front := Node2D.new()
var back: FramePlayer  # the ancestor
var _twin: FramePlayer  # the ancestor once more, turned round: the down smash is repeated on both sides
var _arm: FramePlayer
var _loose: FramePlayer  # the axe
var _trail: FramePlayer  # the wind it leaves
var _arc: FramePlayer  # the wind of the larger ancestor's club
var _fine: Array[FramePlayer] = []  # the fine pixelfx marks over the drawn shapes: the axe's, then the ancestor's wisps and his blow's sparks
var _bird: FramePlayer
var _claws: FramePlayer
var _bird_t := -1  # the frame of its strip shown last; -1: it is not here
var _bird_at := Vector2.ZERO  # where it let go of him, and which way it flew
var _bird_way := 1
var _wisp := 0  # frames his wisps have run
var _in := 0  # frames the ancestor has been here
var _out := 0  # frames left of his going
var _clock := 0  # frames since his swing began: it runs on through a freeze, as his blow does
var _twin_clock := 0
var _seen := -1  # the sim frame last shown: a pause holds everything still
var _turned := false  # the down smash's first blow landed: he repeats that one, on its side
var mist := false  # true on the frame his ancestor comes or starts to go: main.gd has the effects lay mist at his feet
var _roll: Array[FramePlayer] = []
var _ring: FramePlayer
var _ring_t := -1  # its frame shown last; -1: none
var _ring_at := Vector2.ZERO


## Null for a fighter who has none of it.
static func make(who: FramePlayer) -> FighterProps:
	if who.anims.has("pet_stand"):
		return MonkeyProps.new(who)
	if who.anims.has("caltrops_lie"):
		return LegionProps.new(who)
	if who.anims.has("ghost_stand"):
		return ImpiProps.new(who)
	return FighterProps.new(who.warrior) if who.anims.has("anc_answer") else null


func _init(warrior: String) -> void:
	if warrior == "":  # MonkeyProps has its own
		return
	back = FramePlayer.new(warrior)
	_twin = FramePlayer.new(warrior)
	_arm = FramePlayer.new(warrior)
	_loose = FramePlayer.new(warrior)
	_trail = FramePlayer.new(warrior)
	_arc = FramePlayer.new(warrior)
	_bird = FramePlayer.new(warrior)
	_claws = FramePlayer.new(warrior)
	_ring = FramePlayer.new(warrior)
	add_child(_ring)
	for strip: Array in ROLL:
		_roll.append(FramePlayer.new(warrior))
		add_child(_roll[-1])
	add_child(_arc)
	add_child(_twin)
	add_child(back)
	add_child(_trail)  # behind every fighter: it hides nobody
	for k in FINE.size():
		_fine.append(FramePlayer.new(warrior))
		add_child(_fine[k])
	add_child(_bird)
	add_child(_arm)
	add_child(front)
	z_index = 1  # behind every fighter, before the stage
	front.z_as_relative = false
	front.z_index = Doll.Z_SPAN * 5 - 1  # over every fighter, under the bubbles and effects
	front.add_child(_claws)
	front.add_child(_loose)
	hide_all()


func hide_all() -> void:
	for n: Node2D in [back, _twin, _arc, _arm, _loose, _trail, _bird, _claws, _ring] + _roll + _fine:
		n.visible = false


func set_light(light: Dictionary) -> void:
	for n: FramePlayer in [back, _twin, _arm, _loose]:
		n.set_light(light)
	for n: FramePlayer in [_arc, _trail, _bird, _claws, _ring] + _roll + _fine:  # no body of this world: the stage's light passes through it
		n.set_light({})


## [animation, frame] he is drawn with: his own, or while his thrown axe is out the ones with a single axe.
func in_hand(f: Fighter, anim: String, t: int) -> Array:
	if f.shot == 0:
		return [anim, t]
	if anim == "nspecial_air":
		return [anim, mini(t, AIR_THROW - 1)]
	var one: String = ONE_AXE.get(anim, "")
	return [one, t] if back.anims.has(one) else [anim, t]


## Once a drawn frame. `at` is his drawn ground point, `anim` and `t` what he shows, `frame` the sim's.
func show_for(f: Fighter, at: Vector2, anim: String, t: float, entry: Dictionary, frame: int) -> void:
	var steps: int = clampi(frame - _seen, 0, 4) if _seen >= 0 else 0
	if frame - _seen > 4 or frame < _seen:  # he was away, or a new match: no ancestor from before
		_out = 0
		_in = 0
		_bird_t = -1
		_ring_t = -1
	_seen = frame
	_axe(f, at, anim)
	_ancestor(f, at, anim, steps)
	_vulture(f, at, anim, steps)
	_wind_ball(f, at, steps)


func _put(n: FramePlayer, anim: String, t: int, at: Vector2, dir: int, alpha := 1.0) -> void:
	n.position = at
	n.play(anim, t, false, false)
	n.scale.x = dir
	n.modulate.a = alpha
	n.visible = true


func _axe(f: Fighter, at: Vector2, anim: String) -> void:
	_loose.visible = false
	_arm.visible = false
	_fine[0].visible = false
	if f.shot != 0:
		var p := Vector2(f.shot_x, f.shot_y) / Fighter.SUB * 2.0
		if f.shot_left > 0:
			_put(_loose, "axe_spin", f.shot_age % TURN, p, f.shot_dir)
			_put(_trail, "axe_trail", f.shot_age, p, f.shot_dir)
			_put(_fine[0], FINE[0], f.shot_age, p, f.shot_dir)
			_trail.rotation = 0.0
			_fine[0].rotation = 0.0
			return
		var gone: int = REST + f.shot_left  # frames since it stopped
		if gone < REST - HAND_OVER:  # it sticks where it struck, or drops away from the one it hit, and fades in 3 steps
			var alpha: float = 1.0 - 0.33 * (gone / 4)
			if f.shot_mask == 0:
				_put(_loose, "axe_stuck", gone, p, f.shot_dir, alpha)
			else:
				_put(_loose, "axe_spin", (f.shot_age + gone) % TURN, p + Vector2(-f.shot_dir * gone, gone * gone * 0.25), f.shot_dir, alpha)
		elif anim.begins_with("nspecial") or anim == "idle":  # on the move he just has it again
			var k: int = gone - (REST - HAND_OVER)
			_put(_arm, "anc_arm", k * 20 / HAND_OVER, at + Vector2(ARM.x * f.facing, ARM.y), f.facing, FADE_IN[mini(k / 2, 3)])
			if k < int(back.anims.anc_glint.len):
				_fine[0].rotation = 0.0
				_put(_fine[0], "anc_glint", k, _arm.position + Vector2(ARM_HAND.x * f.facing, ARM_HAND.y), f.facing)
	elif anim == "uair" and f.state_frame > TOSS[0] and f.state_frame < TOSS[1]:
		var u: float = float(f.state_frame - TOSS[0]) / (TOSS[1] - TOSS[0])
		var q: Vector2 = TOSS_PATH[0].bezier_interpolate(TOSS_PATH[1], TOSS_PATH[2], TOSS_PATH[3], u)
		_put(_loose, "axe_spin", posmod(TURN - int(u * TURN), TURN), at + Vector2(q.x * f.facing, q.y), f.facing)
		_loose.slash.visible = false  # no wind and no arcs round it here, only the specks of content/move_fx.json


func _ancestor(f: Fighter, at: Vector2, anim: String, steps: int) -> void:
	var drawn := ""
	var t := 0
	var way: int = f.facing
	var ahead := 0
	mist = false
	if f.state == Fighter.State.ATTACK and f.ghost == 1 and REPEATS.has(anim.trim_suffix("_charge")):
		drawn = REPEATS[anim.trim_suffix("_charge")][0]
		var from: int = REPEATS[anim.trim_suffix("_charge")][1]
		if drawn == "anc_dsmash":
			if f.state_frame < 9:
				_turned = false
			elif f.state_frame < 12 and f.hitlag > 0 and f.hit_mask & Fighter.LANDED != 0:
				_turned = true
			if _turned:
				from = 8
				way = -way
		_clock = _clock + steps if f.state_frame > from else 0
		_twin_clock = _twin_clock + steps if f.state_frame > int(REPEATS.dsmash[1]) else 0  # it strikes with the areas, whichever blow landed
		t = _clock
	elif anim == "answer":
		drawn = "anc_answer"
		ahead = AHEAD
	elif anim == "taunt" and f.state_frame >= NOD_AT:
		drawn = "anc_nod"
		t = f.state_frame - NOD_AT
		if t >= int(back.anims[drawn].len):
			drawn = ""
		ahead = NOD_X
	if drawn != "":
		mist = _in == 0
		_in += maxi(steps, int(_in == 0))
		_out = STEP_OUT
		var shows: float = FADE_IN[mini(_in / 2, 3)]
		if drawn == "anc_answer":
			t = f.state_frame - BLOW[0] + BLOW[1] if f.state_frame >= BLOW[0] else mini(_in, BLOW[1]) - 1
			shows = SHAPING[mini(t / 3, 3)]
		_put(back, drawn, t, at + Vector2(ahead * way, 0), way, shows)
		var swung: int = f.state_frame - ARC_FROM
		if drawn == "anc_answer" and swung >= 0 and swung < int(_arc.anims.anc_arc.len):
			_put(_arc, "anc_arc", swung, back.position, way)
		_wisp = _in - 1
		if drawn == "anc_answer":  # over the drawn shape, on their own time
			_wisp = f.state_frame - PARTS if f.state_frame >= PARTS else _wisp
			_spark(FINE[2], f.state_frame - STRIKES, back.position, way)
		elif SMACKS.has(drawn):
			_smack(2, drawn, t, way)
			if drawn == "anc_dsmash":
				_put(_twin, drawn, _twin_clock, back.position, -way, shows)
				_smack(3, drawn, _twin_clock, -way)
		_wisps()
	elif _out > 0:  # he stays where he was as he goes
		mist = _in > 0
		_wisp = 0 if _in > 0 and back.shown[0] != "anc_answer" else _wisp + steps  # they leave him as he goes
		_wisps()
		_out = maxi(_out - steps, 0)
		_in = 0
		back.modulate.a = FADE_IN[3] * ceilf(_out / 2.5) / 4.0
		back.visible = _out > 0
		_twin.modulate.a = back.modulate.a
		_twin.visible = back.visible and back.shown[0] == "anc_dsmash"


func _spark(anim: String, t: int, at: Vector2, way: int, n := 2) -> void:
	if t >= 0 and t < int(back.anims[anim].len):
		_put(_fine[n], anim, t, at, way)


## Where the club of a smaller ancestor strikes; `n` is the player of FINE it is drawn with.
func _smack(n: int, drawn: String, t: int, way: int) -> void:
	_spark("anc_glint", t - SMACKS[drawn][0], back.position + Vector2(SMACKS[drawn][1].x * way, SMACKS[drawn][1].y), way, n)


## Round the ancestor shown last, fewer round a smaller one.
func _wisps() -> void:
	var anim: String = FINE[1] if back.shown[0] == "anc_answer" else "anc_wisps_small"
	if _wisp < int(back.anims[anim].len):
		_put(_fine[1], anim, _wisp, back.position, int(back.scale.x))


## It comes down to his hands, holds them, and after the throw flies on by itself and breaks up. He is hit in its claws: gone at
## once, but for the last feathers.
func _vulture(f: Fighter, at: Vector2, anim: String, steps: int) -> void:
	_claws.visible = false
	if anim == "uspecial":
		_bird_t = f.state_frame - BIRD[0]
		if f.state_frame < BIRD[2]:
			_bird_way = f.facing
			_bird_at = at + Vector2(FISTS.x * f.facing, FISTS.y + 2.0)
	elif _bird_t + BIRD[0] >= BIRD[2] - 1:
		_bird_t += steps
	elif _bird_t >= 0:
		_bird_t = FEATHERS
		_bird_at = _bird.position + CLAWS - _adrift()  # they start where it was
	_bird.visible = _bird_t >= 0 and _bird_t < int(_bird.anims.vulture.len)
	if not _bird.visible:
		if anim != "uspecial":
			_bird_t = -1
		return
	var far: float = maxf(float(BIRD[1] - BIRD[0] - _bird_t) / (BIRD[1] - BIRD[0]), 0.0)
	var p := _bird_at - CLAWS + _adrift() - Vector2(DIVES.x * far * _bird_way, DIVES.y * pow(far, DIVES.z))
	var alpha := 0.0
	for step: Array in SEE_THROUGH:
		if _bird_t >= step[0]:
			alpha = step[1]
	_put(_bird, "vulture", _bird_t, p, _bird_way, alpha)
	if anim == "uspecial" and f.state_frame >= BIRD[1] and f.state_frame < BIRD[2]:
		_put(_claws, "vulture_claws", f.state_frame - BIRD[1], p, _bird_way, 0.92)


## How far it has flown on since it let go.
func _adrift() -> Vector2:
	return Vector2(0.2 * _bird_way, -0.5) * maxi(_bird_t + BIRD[0] - BIRD[2] + 1, 0)


## Behind him, never over him. He is hit: gone at once, all but the ring on the floor.
func _wind_ball(f: Fighter, at: Vector2, steps: int) -> void:
	var clock := _roll_clock(f)
	var bounces: bool = clock >= 0 and f._now().bounce > 0
	for k in ROLL.size():
		var e: Dictionary = _roll[k].anims[ROLL[k][0]]
		_roll[k].visible = false
		var t: int = clock - ROLL[k][3]
		if clock >= 0 and t >= 0 and t < int(e.len) and (ROLL[k][2] or not bounces):
			_put(_roll[k], ROLL[k][0], t, at - Vector2(ROLL_AT * f.facing, 0), f.facing, ROLL[k][1])
	if bounces and f.vy == -f._now().bounce and f.hitlag > 0:
		if _ring_t < 0:
			_ring_at = Vector2(f.x, f.y) / Fighter.SUB * 2.0 - Vector2(ROLL_AT * f.facing, 0)
			_ring_t = 0
			_ring.scale.x = f.facing
			steps = 0
	if _ring_t >= 0:
		_ring_t += steps
		if _ring_t < int(_ring.anims[RING].len):
			_put(_ring, RING, _ring_t, _ring_at, int(_ring.scale.x), 0.88)
		else:
			_ring.visible = false
			if not bounces:
				_ring_t = -1


## Where in its strip (two rounds of the ball, then it opens) the bounce is: from the drawing he landed in to the opening always in the
## same time, so its last round turns a little slower or faster.
static func bounce_tick(f: Fighter, mv: Moves.Move) -> float:
	var left: int = mv.bounce_turn - f.charge
	if left < mv.bounce_turn * 2 / 3:
		left += mv.bounce_turn
	return mv.bounce_turn * 2 - left * maxf(mv.bounce_open - f.state_frame, 0.0) / mv.bounce_open + maxi(f.state_frame - mv.bounce_open, 0)


## Where on the side special's own frames he is, in whichever of its parts, for the drawings that go with it; -1: in none, or the ball
## has opened and he only falls. It goes on through the freeze of a hit.
static func _roll_clock(f: Fighter) -> int:
	if f.state != Fighter.State.SPECIAL:
		return -1
	var mv: Moves.Move = f._now()
	var ball: Moves.Move = f._moves.get_move(Moves.NAMES.size() + 1)
	if ball == null or ball.drop == Moves.NONE or (mv.air_wait and f.ground < 0 and f.state_frame >= mv.len - 1):
		return -1
	var opens: int = ball.drop.y + 1
	if mv == ball:
		var t: int = f.state_frame
		if t >= ball.drop_first and t < opens and f.hitlag > 0 and f.hit_mask & Fighter.HIT_PLAYERS != 0:
			t += maxi(HIT_STOP - f.hitlag, 0)
		return t if f.state_frame >= opens or t < opens else ball.drop.x + (t - opens) % (opens - ball.drop.x)
	if mv.bounce > 0:
		return opens + f.state_frame - mv.bounce_open if f.state_frame >= mv.bounce_open else ball.drop.x + int(bounce_tick(f, mv)) % mv.bounce_turn
	if mv.id == ball.on_hit or mv.id == ball.on_block:
		return opens + f.state_frame
	if mv.id == ball.branch[Moves.Branch.END] or mv.id == f._moves.get_move(ball.on_hit).branch[Moves.Branch.END]:
		return ball.len + f.state_frame
	return -1
