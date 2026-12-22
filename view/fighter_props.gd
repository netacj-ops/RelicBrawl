class_name FighterProps
extends Node2D
## What a fighter's own drawing does not hold: his thrown weapon, the line and its hook, and the ancestor who repeats a
## smash, answers a counter, nods at a taunt and hands the thrown axe back. Drawn from his own sheets (FramePlayer), from the
## sim's state alone, and only for a fighter whose sheets have the pieces. View only: nothing is written back.
## Everything here is in main.gd's px (the 960x540 view); `front` lies over all fighters, `back` behind them.

const TURN := 16  # frames a turn of the axe
const REST := Fighter.SHOT_REST
const HAND_OVER := 12  # the last frames of the rest: the ancestor's arm gives it back
const ARM := Vector2(-59, -54)  # the arm's middle from the ground point, its hand at his back hand
const FADE_IN := [0.2, 0.4, 0.6, 0.75]  # the ancestor comes in hard steps, 2 frames each, and leaves over 10
const STEP_OUT := 10
## His ancestor's drawing for a move, and the frame of the move his swing starts on (its blow then falls on the hit's frame).
const REPEATS := {"fsmash": ["anc_fsmash", 19], "usmash": ["anc_usmash", 19], "dsmash": ["anc_dsmash", 17]}
const NOD_AT := 30  # of the taunt
const NOD_X := -44  # view px: he nods from behind the Warchief's shoulder, not from inside him
const TOSS := [7, 17]  # the up air throws the axe over his head and catches it
const TOSS_PATH: Array[Vector2] = [Vector2(37, -92), Vector2(30, -122), Vector2(12, -122), Vector2(8, -86)]
const SWING := [2, 11]  # the hook turns at his hand before the throw, frames of the up special
const SWING_SEEN := {"uspecial": 7, "uspecial_air": 2}  # from here: on the ground his arms are folded until then
const ROPE := Color("b5713d")
const ROPE_DARK := Color("33190c")
const STREAK := Color("c8d4e4")
const RUNS := {"sspecial": [Vector2(-53, -57), Vector2(-53, -36)], "sspecial_air": [Vector2(-54, -54)]}  # his axe heads in the run
## Where the hand that has the line is, from the ground point, a drawing each.
const HANDS := {
	"haul": [[24, -74], [19, -76], [21, -65], [34, -57], [18, -64], [19, -84], [17, -70], [16, -70]],
	"haul_wall": [[25, -72], [30, -53], [42, -51], [52, -85], [24, -85], [48, -76], [32, -76], [26, -70]],
	"haul_hang": [[19, -85], [16, -85]],
	"uspecial": [[30, -44], [28, -46], [30, -44], [24, -42], [24, -42], [39, -49], [27, -52], [22, -38], [22, -40], [16, -52]],
	"uspecial_air": [[28, -45], [24, -46], [28, -39], [16, -50], [28, -39], [28, -36], [20, -40], [20, -52], [24, -66], [29, -78], [29, -80],
		[28, -44], [20, -45], [20, -58], [10, -50]],
}

var front := Node2D.new()
var back: FramePlayer  # the ancestor
var _arm: FramePlayer
var _loose: FramePlayer  # the axe
var _hook: FramePlayer
var _rope := PackedVector2Array()
var _in := 0  # frames the ancestor has been here
var _out := 0  # frames left of his going
var _clock := 0  # frames since his swing began: it runs on through a freeze, as his blow does
var _seen := -1  # the sim frame last shown: a pause holds everything still
var _turned := false  # the down smash's first blow landed: he repeats that one, on its side
var gift := false  # only what comes back out of a sleeve
var mist := false  # true on the frame his ancestor comes or starts to go: main.gd has the effects lay mist at his feet
var _way := 1
var _lines: Array[Vector2] = []  # the axes' streaks in his run: heads, the line runs back from each


## Null for a fighter who has none of it. The Shaolin gives back the axe he took in his sleeve: the Warchief's picture.
static func make(who: FramePlayer, all: PackedStringArray = []) -> FighterProps:
	if who.warrior == "monk" and all.has("chief"):  # shortcut: the only thing thrown today; keep what was taken when another fighter throws
		var p := FighterProps.new("chief")
		p.gift = true
		return p
	return FighterProps.new(who.warrior) if who.anims.has("anc_answer") else null


func _init(warrior: String) -> void:
	back = FramePlayer.new(warrior)
	_arm = FramePlayer.new(warrior)
	_loose = FramePlayer.new(warrior)
	_hook = FramePlayer.new(warrior)
	add_child(back)
	add_child(_arm)
	add_child(front)
	z_index = 1  # behind every fighter, before the stage
	front.z_as_relative = false
	front.z_index = Doll.Z_SPAN * 5 - 1  # over every fighter, under the bubbles and effects
	front.draw.connect(_draw_rope)
	front.add_child(_hook)
	front.add_child(_loose)
	hide_all()


func hide_all() -> void:
	for n: Node2D in [back, _arm, _loose, _hook]:
		n.visible = false
	_rope.clear()
	_lines.clear()
	front.queue_redraw()


func set_light(light: Dictionary) -> void:
	for n: FramePlayer in [back, _arm, _loose, _hook]:
		n.set_light(light)


## Once a drawn frame. `at` is his drawn ground point, `anim` and `t` what he shows, `frame` the sim's.
func show_for(f: Fighter, at: Vector2, anim: String, t: float, entry: Dictionary, frame: int) -> void:
	var steps: int = clampi(frame - _seen, 0, 4) if _seen >= 0 else 0
	if frame - _seen > 4 or frame < _seen:  # he was away, or a new match: no ancestor from before
		_out = 0
		_in = 0
	_seen = frame
	if gift:
		_loose.visible = false
		if f.shot != 0 and f._moves.names[f.shot] == "gift":
			_axe(f, at, "")
		return
	_axe(f, at, anim)
	_ancestor(f, at, anim, steps)
	_line(f, at, anim, t, entry)
	if RUNS.has(anim) and t > 1.0:
		for head: Vector2 in RUNS[anim]:
			_lines.append(at + Vector2(head.x * f.facing, head.y))
	_way = f.facing
	front.queue_redraw()


func _put(n: FramePlayer, anim: String, t: int, at: Vector2, dir: int, alpha := 1.0) -> void:
	n.position = at
	n.play(anim, t, false, false)
	n.scale.x = dir
	n.modulate.a = alpha
	n.visible = true


func _axe(f: Fighter, at: Vector2, anim: String) -> void:
	_loose.visible = false
	_arm.visible = false
	if f.shot != 0:
		var p := Vector2(f.shot_x, f.shot_y) / Fighter.SUB * 2.0
		if f.shot_left > 0:
			_put(_loose, "axe_spin", f.shot_age % TURN, p, f.shot_dir)
			return
		var gone: int = REST + f.shot_left  # frames since it stopped
		if gone < REST - HAND_OVER:  # it sticks where it struck, or drops away from the one it hit, and fades in 3 steps
			var alpha: float = 1.0 - 0.33 * (gone / 4)
			if f.shot_mask == 0:
				_put(_loose, "axe_stuck", gone, p, f.shot_dir, alpha)
			else:
				_put(_loose, "axe_spin", (f.shot_age + gone) % TURN, p + Vector2(-f.shot_dir * gone, gone * gone * 0.25), f.shot_dir, alpha)
		elif anim.begins_with("nspecial"):  # later he is drawn with both axes again
			var k: int = gone - (REST - HAND_OVER)
			_put(_arm, "anc_arm", k * 20 / HAND_OVER, at + Vector2(ARM.x * f.facing, ARM.y), f.facing, FADE_IN[mini(k / 2, 3)])
	elif anim == "uair" and f.state_frame > TOSS[0] and f.state_frame < TOSS[1]:
		var u: float = float(f.state_frame - TOSS[0]) / (TOSS[1] - TOSS[0])
		var q: Vector2 = TOSS_PATH[0].bezier_interpolate(TOSS_PATH[1], TOSS_PATH[2], TOSS_PATH[3], u)
		_put(_loose, "axe_spin", posmod(TURN - int(u * TURN), TURN), at + Vector2(q.x * f.facing, q.y), f.facing)


func _ancestor(f: Fighter, at: Vector2, anim: String, steps: int) -> void:
	var drawn := ""
	var t := 0
	var way: int = f.facing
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
		t = _clock
	elif anim == "answer":
		drawn = "anc_answer"
		t = f.state_frame + 8  # his club comes down on the answer's hit
	elif anim == "taunt" and f.state_frame >= NOD_AT:
		drawn = "anc_nod"
		t = f.state_frame - NOD_AT
		if t >= int(back.anims[drawn].len):
			drawn = ""
	if drawn != "":
		mist = _in == 0
		_in += maxi(steps, int(_in == 0))
		_out = STEP_OUT
		_put(back, drawn, t, at + Vector2(NOD_X * way if drawn == "anc_nod" else 0, 0), way, FADE_IN[mini(_in / 2, 3)])
	elif _out > 0:  # he stays where he was as he goes
		mist = _in > 0
		_out = maxi(_out - steps, 0)
		_in = 0
		back.modulate.a = FADE_IN[3] * ceilf(_out / 2.5) / 4.0
		back.visible = _out > 0


func _line(f: Fighter, at: Vector2, anim: String, t: float, entry: Dictionary) -> void:
	_hook.visible = false
	_rope.clear()
	if not HANDS.has(anim):
		return
	var h: Array = HANDS[anim][mini(FramePlayer.frame_at(entry, int(t)), HANDS[anim].size() - 1)]
	var hand := at + Vector2(float(h[0]) * f.facing, float(h[1]))
	var mv: Moves.Move = f._moves.get_move(f.move) if f.move >= 0 else null
	if mv == null:
		return
	var tip := Vector2(f.hook_x, f.hook_y) / Fighter.SUB * 2.0
	var slack := 0.0
	if mv.line_at < 0:  # hauling: tight, with a small sway a pull
		slack = 2.0 * sin(TAU * f.state_frame / Fighter.HAUL_FRAMES)
		_hang(hand, tip, slack, Vector2(f.facing, 0.6))
	elif f.state_frame < mv.line_at:
		if f.state_frame >= SWING_SEEN[anim]:
			var turn: float = TAU * (f.state_frame - SWING[0]) / (SWING[1] - SWING[0])
			var out := Vector2(sin(turn) * f.facing, cos(turn))
			_hang(hand, hand + out * 12.0, 0.0, out)
	elif f.state_frame <= mv.line_to:
		_hang(hand, tip, 4.0, tip - hand)
	else:  # a miss: the line drops slack and comes in
		var u: float = float(f.state_frame - mv.line_to) / 12.0
		if u < 1.0:
			var end := tip.lerp(hand, u) + Vector2(0, 40.0 * u * (1.0 - u))
			_hang(hand, end, 18.0 * (1.0 - u), end - hand)


## The line from his hand to the hook, sagging by `slack` px in its middle; the hook points along `dir`.
func _hang(hand: Vector2, tip: Vector2, slack: float, dir: Vector2) -> void:
	for k in 9:
		var u: float = k / 8.0
		_rope.append(hand.lerp(tip, u) + Vector2(0, slack * 4.0 * u * (1.0 - u)))
	var flip: int = -1 if dir.x < 0.0 else 1
	_put(_hook, "hook", 2, tip, flip)
	_hook.rotation = dir.angle() if flip > 0 else dir.angle() - PI


func _draw_rope() -> void:
	for head in _lines:  # two px-thin streaks, a hard step at half way
		front.draw_line(head, head - Vector2(14 * _way, 0), Color(STREAK, 0.35), 1.0)
		front.draw_line(head - Vector2(14 * _way, 0), head - Vector2(28 * _way, 0), Color(STREAK, 0.18), 1.0)
	if _rope.size() < 2:
		return
	front.draw_polyline(_rope, ROPE_DARK, 2.2)
	front.draw_polyline(_rope, ROPE, 1.1)
