class_name FightCamera
extends RefCounted
## The fight's camera (MVP §11 Track D), after Ultimate's (docs/research/parity/08_match_camera.md N5): it keeps every
## fighter on screen with room round him, zooms in when they are close, and eases toward that framing. FRAME is
## the widest view and the camera's range: it never shows past the stages' art (view/stage_view.gd stretches it that far)
## or the blast lines (tests/view/test_new_maps.gd). A fighter past the range is framed at its edge, as Melee clamps him; a
## respawning one at his respawn point, where his platform comes down (Melee's rule). View only: main.gd calls follow()
## after each sim step, and nothing the sim, the inputs or the online code read comes from here.
## The owner, 2026-12-29: "a more dynamic revamp of the camera motion ... more classically like Smash Ultimate". Each fighter
## has a room of his own that leans the way he moves; a launch opens the view to where he will fly before he is there; it
## opens fast and closes calmly after a wait; a heavy blow draws it a hair closer in its freeze. All of it is read from the
## sim's state each frame, so a rollback's correction glides.

const FRAME := Rect2(-80, -56, 640, 360)  # world px: the widest view, on a map painted that far (the owner: "more on the sides, tops and bottoms"); a map not yet painted on gives less (widest())
const VIEW := Vector2(960, 540)  # the view's px
const MAX_ZOOM := 5.0 / 3.0  # 384 px wide: the nearest view is FRAME's size / this (ours: Ultimate's per-stage distances were not found)
const ROOM := Rect2(-80, -76, 160, 140)  # world px round a fighter's centre that the camera frames (ours)
const BODY := Rect2(-24, -32, 48, 64)  # round his centre: the view widens fast to keep it in view (ours)
## The motion, all ours, to be tuned by eye. A speed is a damped spring's: about 2 / speed frames behind, no overshoot.
const PAN := Vector2(0.10, 0.17)  # the middle's speed: the fighters together, and as far apart as the view gets
const PAN_Y := 0.55  # up and down, of that: a hop does not carry the picture along
const QUIET := Vector2(14.0, 10.0)  # world px the framing's middle may be off the view's before the view goes after it, and it stops that far short (the owner, 2026-12-30: "a little too active")
const QUIET_EDGE := Vector2(8.0, 32.0)  # none of it while a BODY is as near the view's edge as x world px, all of it from y on
const OPEN := 0.21  # the speed the view widens with, and its middle moves with meanwhile
const CLOSE := 0.045  # and it narrows with, once
const CLOSE_WAIT := 55  # frames have passed in which it could have been
const CLOSE_LEAST := 56.0  # world px narrower: less is let be, so it does not breathe
const LEAD := Vector2(10.0, 4.0)  # frames of his own speed a fighter's room lies ahead of him
const LEAD_MOST := Vector2(36, 20)  # world px
const LEAD_FACE := 6.0  # world px more to where he looks, while he moves
const LEAD_EASE := 0.045  # each frame: turning round quickly does not sway the picture
const FLIGHT := 20.0  # frames ahead a launch is framed
const FLIGHT_FROM := 7.0  # world px a frame: a launch as fast, or faster
const FLIGHT_EARLY := 4  # frames before his freeze ends the view begins to open
const LANDING := Rect2(-44, -44, 88, 88)  # round where he will be
const LEDGE := Rect2(-36, -52, 72, 88)  # round the ledge someone off the stage comes back to
const HEAVY := 10.0  # world px a frame: from this launch on a blow has weight in its freeze:
const HEAVY_NEAR := 0.06  # so much nearer,
const HEAVY_LEAN := 0.12  # and this share of the way to the one hit; half of both with three or more
const GREAT := {"knight": "nspecial", "huscarl": "nspecial"}  # each fighter's one great move, else his forward smash: fully charged and one on one it draws the view
const GREAT_NEAR := 0.26  # so much nearer (the finishing blow's close-up stays the nearer one),
const GREAT_LEAN := 0.6  # and this share of the way to the one hit
const HEAVY_IN := 0.24  # each frame, and out again
const HEAVY_OUT := 0.16
const CROWD_WIDER := 24.0  # world px the nearest view is wider for each fighter over two
const CROWD_WAIT := 8  # frames longer before it closes
const CROWD_SLOWER := 0.08  # share it is slower
const OPENING := 150  # frames of the countdown in which the view moves in from the whole map
const KO_BEAT := 24  # frames after a KO, one on one, the view stays; then it goes to the one still there and to the respawn platform
const FINISH_FOLLOW := 0.16  # each frame this share of the way to the finishing blow's place
const FINISH_OUT := 0.3  # the same while the finish's look lasts and no close-up was seen, or he bursts
const CATCH_UP := 12.0  # world px an edge may move in a frame to keep a BODY in view, so never a cut (ours)
const MOST := 13.0  # world px an edge moves in a frame at all, the finishing blow aside
const FINISH_MOST := 48.0  # the same once its close-up is over: as fast as that came in. Whoever is faster is over the line at once
const FINISH_CLOSE_UP := true  # false: no close-up on the finishing blow (the one switch for its sample)
const FINISH_ZOOM := 8.0 / 3.0  # 240 px wide: the finishing blow's close-up shows FRAME's size / this, round its victim: whole art pixels (ours)
const AFTER_ZOOM := 20.0 / 11.0  # the finishing blow's pieces landing, until the results
const FINISH_IN := 8  # frames the close-up takes to come in, eased (VFX_KO_SPEC_v2 §4.2)
const FINISH_BACK := 10  # frames the close-up takes to go out again, eased: at once it jumped a fifth wider in the first
const FINISH_DIM := 0.30  # the stage's dim under the finish, Tempest.INK's share; 0.0: no dim (its one switch)
const DIM_IN := 4  # frames the dim takes to come in, and to go
const DIM_OUT := 10
const OFFLINE := 1 << 62  # `confirmed` offline: every frame is final, so the finish shows at once

var view := FRAME  # the world px on screen
var span := FRAME  # world px the view may show: as far as the stage is painted (StageView.span), wider than the view on the longest
var confirmed := OFFLINE  # online, the session's last frame every peer's input is known for (main.gd sets it)
var dim := 0.0  # the stage's dim now, 0 to FINISH_DIM: main.gd darkens the stage layer by it, under fighters and effects
var home := Rect2()  # the view the pause camera (wander()) left; the next follow() or reset() goes back to it. No area: none
var show: Finisher  # set by main.gd: the finishing blow's place is framed, not the fighter who flies on unseen
var _base := FRAME  # the view without a heavy blow's lean, the springs' own
var _out := Rect2()  # what follow() left in `view`: another value there is somebody else's, and it goes on from that
var _speed := Vector3.ZERO  # world px a frame: the middle's x and y, the width's
var _wide := FRAME.size.x  # the width it goes to: it grows at once and shrinks after CLOSE_WAIT
var _calm := 0  # frames it could have been narrower
var _leads := PackedVector2Array()  # how far each fighter's room lies ahead of him
var _opens := false  # the match's countdown moves the view
var _weight := Vector2.ZERO  # a heavy blow's lean now: how much nearer, how far to the one hit
var _hit_at := Vector2.ZERO  # and where it landed
var _finish_seen := -1  # the finish_frame whose close-up is coming in, and where and when it started
var _finish_from := FRAME
var _finish_age := 0
var _finish_back := 0  # frames since the close-up ended


## Jumps to the framing of sim's fighters: a new match.
func reset(sim: Sim) -> void:
	_leads.clear()
	view = framing(sim)
	_settle()
	_opens = sim.start_left > 0
	home = Rect2()
	dim = 0.0
	_finish_seen = -1


## The view is where it should be: no motion left over.
func _settle() -> void:
	_base = view
	_out = view
	_speed = Vector3.ZERO
	_wide = view.size.x
	_calm = 0
	_weight = Vector2.ZERO


## Once a sim frame: a step toward the framing, widened where a fighter's BODY would leave it, by up to CATCH_UP. A
## launch faster than that leaves the view, and his arrow shows (view/hud.gd). After a finish's freeze, while its look
## lasts, there is no cap: the doomed fighter's BODY never leaves the view.
func follow(sim: Sim) -> void:
	if home.has_area():  # the fight runs again: the pause camera's wandering is undone
		view = home
		home = Rect2()
	if view != _out:
		_settle()
	_lean_ahead(sim)
	var look := finish_shown(sim, confirmed)
	dim = move_toward(dim, FINISH_DIM if look else 0.0, FINISH_DIM / (DIM_IN if look else DIM_OUT) + 0.0001)  # a hair over: float sums land on 0 on time
	if show != null:
		dim = maxf(dim, show.dark(sim))
	if finishing(sim, confirmed):  # both fighters are still, so the close-up cuts no one off
		if _finish_seen != sim.finish_frame:
			_finish_seen = sim.finish_frame
			_finish_from = view
			_finish_age = 0
			_finish_back = 0
		_finish_age += 1
		var size: Vector2 = FRAME.size / FINISH_ZOOM
		var to := Rect2((_centre(sim, sim.finish_target) - size / 2.0).clamp(span.position, span.end - size), size)
		var k: float = smoothstep(0.0, 1.0, minf(1.0, float(_finish_age) / FINISH_IN))
		view = Rect2(_finish_from.position.lerp(to.position, k), _finish_from.size.lerp(to.size, k))
		_settle()
		return
	var was := view
	var goal := framing(sim)
	if _opens:  # the slow move in: framing() has it frame by frame
		_opens = _opening(sim) < 1.0
		view = goal
		_settle()
		return
	var beat := _beat(sim)
	if beat:
		goal = _base  # a BODY that would leave it still moves it
	var bursts: bool = show != null and (show.middle() != Vector2.INF or show.stays())
	var eases: bool = not bursts and not beat and _finish_seen >= 0 and _finish_seen == sim.finish_frame and _finish_back < FINISH_BACK \
		and _shown(sim, sim.finish_target)  # over the line he is gone: on from where the view is, not back to where the easing would be
	var shown: bool = look or bursts or eases  # the finishing blow keeps its own motion
	if eases:
		if _finish_back == 0:
			_finish_from = view
		_finish_back += 1
		var k: float = smoothstep(0.0, 1.0, float(_finish_back) / FINISH_BACK)
		view = Rect2(_finish_from.position.lerp(goal.position, k), _finish_from.size.lerp(goal.size, k))
	elif shown:
		var rate: float = FINISH_OUT if look else FINISH_FOLLOW
		view = Rect2(view.position.lerp(goal.position, rate), view.size.lerp(goal.size, rate))
	var before := _base
	if not shown:
		_glide(goal, _many(sim), QUIET * _clear(sim))
		view = _base
	var glided: float = view.size.x
	var held := view
	for i in sim.fighters.size():
		if _shown(sim, i) and not (show != null and show.has(i)) and not (eases and i != sim.finish_target):  # easing out it holds only him who flies: the other one comes in with it
			var lift: float = _lift(sim, i)
			var body := Rect2(_centre(sim, i) - Vector2(0, lift) + BODY.position, BODY.size)
			if lift > 0.0:  # a respawn platform: his tag and its margin too (the visual audit: the crest was cut)
				var head_y: float = sim.fighters[i].y / float(Fighter.SUB) - lift - Fighter.HEIGHT_PX
				body = body.merge(Rect2(body.position.x, head_y - Hud.RESPAWN_HEADROOM, body.size.x, 1.0))
			body = body.intersection(span)
			if not view.encloses(body):
				held = held.merge(body)
	if held != view:
		var to := _fit(held, view.size.x) if eases else _fit(held)  # no wider than he needs, or it jumps
		var d: Vector2 = (to.position - view.position).abs().max((to.end - view.end).abs())
		var k: float = 1.0 if (look and not bursts) or eases else minf(1.0, CATCH_UP / maxf(d.x, d.y))
		view = Rect2(view.position.lerp(to.position, k), view.size.lerp(to.size, k))
	if shown:
		view = _near(was, view, FINISH_MOST)
		_settle()
	else:
		view = _near(before, view)
		_base = view
		if view.size.x > glided + 0.01:  # a BODY needed more
			_wide = maxf(_wide, view.size.x)
		_weigh(sim)
		view = _near(_out, view)
		_out = view


## `to`, or as far on the way there as `most` lets the edges go in a frame.
static func _near(from: Rect2, to: Rect2, most := MOST) -> Rect2:
	var step: Vector2 = (to.position - from.position).abs().max((to.end - from.end).abs())
	var k: float = minf(1.0, most / maxf(maxf(step.x, step.y), 0.001))
	return Rect2(from.position.lerp(to.position, k), from.size.lerp(to.size, k))


## A step of the springs toward `goal`: out at once and fast, in slowly after a wait.
func _glide(goal: Rect2, many: int, quiet: Vector2) -> void:
	if goal.size.x >= _wide - CLOSE_LEAST:
		_wide = maxf(_wide, goal.size.x)
		_calm = 0
	else:
		_calm += 1
		if _calm > CLOSE_WAIT + CROWD_WAIT * maxi(many - 2, 0):
			_wide = goal.size.x
	var slower: float = 1.0 - CROWD_SLOWER * maxi(many - 2, 0)
	var opens: bool = _wide > _base.size.x + 1.0
	var pan: float = lerpf(PAN.x, PAN.y, clampf(inverse_lerp(FRAME.size.x / MAX_ZOOM, widest(), goal.size.x), 0.0, 1.0)) * slower
	if opens:
		pan = maxf(pan, OPEN)
	var half := Vector2(_wide, _wide / VIEW.aspect()) / 2.0
	var to: Vector2 = goal.get_center().clamp(span.position + half, span.end - half)
	var off: Vector2 = to - _base.get_center()
	to -= off.clamp(-quiet, quiet)
	var x := _spring(_base.get_center().x, _speed.x, to.x, pan)
	var y := _spring(_base.get_center().y, _speed.y, to.y, pan * (1.0 if opens else PAN_Y))
	var w := _spring(_base.size.x, _speed.z, _wide, OPEN if opens else CLOSE * slower)
	_speed = Vector3(x.y, y.y, w.y)
	var size := Vector2(minf(w.x, widest()), minf(w.x, widest()) / VIEW.aspect())
	_base = Rect2((Vector2(x.x, y.x) - size / 2.0).clamp(span.position, span.end - size), size)


## How clear of the view's edges everybody is: 0 somebody is at one, 1 nobody is near (QUIET_EDGE).
func _clear(sim: Sim) -> float:
	var gap: float = QUIET_EDGE.y
	for i in sim.fighters.size():
		if _shown(sim, i):
			var body := Rect2(_centre(sim, i) + BODY.position, BODY.size)
			var room: Vector2 = (body.position - _base.position).min(_base.end - body.end)
			gap = minf(gap, minf(room.x, room.y))
	return clampf(inverse_lerp(QUIET_EDGE.x, QUIET_EDGE.y, gap), 0.0, 1.0)


## A critically damped spring's next frame: [where it is, its speed].
static func _spring(at: float, speed: float, to: float, rate: float) -> Vector2:
	var off: float = at - to
	var push: float = speed + rate * off
	var k: float = exp(-rate)
	return Vector2(to + (off + push) * k, (speed - rate * push) * k)


## Each fighter's room moves ahead of him: the way he goes and looks, down when he falls, up when he rises.
func _lean_ahead(sim: Sim) -> void:
	if _leads.size() != sim.fighters.size():
		_leads.resize(sim.fighters.size())
		_leads.fill(Vector2.ZERO)
	var many: int = _many(sim)
	for i in sim.fighters.size():
		var f: Fighter = sim.fighters[i]
		var to := Vector2.ZERO
		if _shown(sim, i) and f.state != Fighter.State.RESPAWN and f.stun == 0 and f.hitlag == 0:
			var v := Vector2(f.vx, f.vy if f.ground < 0 else 0) / Fighter.SUB
			to = v * LEAD + Vector2(LEAD_FACE * f.facing if absf(v.x) > 0.5 else 0.0, 0.0)
			to = to.clamp(-LEAD_MOST, LEAD_MOST) * (1.0 if many <= 2 else 0.5)
		_leads[i] = _leads[i].lerp(to, LEAD_EASE) if f.hitlag == 0 else _leads[i]


## World px from fighter i to where his launch has him FLIGHT frames on, zero without one: his speed along it, slowing as
## the sim slows it, the fast part of a long flight, his fall.
static func _flight(sim: Sim, i: int) -> Vector2:
	var f: Fighter = sim.fighters[i]
	var v: float = f.kb_speed / float(Fighter.SUB)
	if f.stun <= 0 or v < FLIGHT_FROM or f.hitlag > FLIGHT_EARLY or not f.state in [Fighter.State.TUMBLE, Fighter.State.HITSTUN]:
		return Vector2.ZERO
	var t: float = FLIGHT * (clampf(Combat.balloon_rate(f.fly_f0, f.fly_f) / 1000.0, 1.0, 3.0) if f.fly_f > 0 else 1.0)
	var brake: float = f._t.launch_decay / float(Fighter.SUB)
	var along: float = minf(t, v / brake) if brake > 0.0 else t
	var far: float = v * along - brake * along * along / 2.0
	var way := Vector2.from_angle(-deg_to_rad(f.kb_angle / 100.0))  # world angles go up, the screen's y down
	var fall: float = minf((f.vy + f._t.gravity * t / 2.0) * t, f._t.fall_max * t) / Fighter.SUB
	return way * far + Vector2(f.vx * t / Fighter.SUB, fall)


## The slow move in under the countdown, 0 at its start, 1 when it is over; none with reduced motion.
static func _opening(sim: Sim) -> float:
	return 1.0 if sim.start_left == 0 or Transition.reduced else smoothstep(0.0, 1.0, float(Sim.START_COUNT - sim.start_left) / OPENING)


## One of two is just KO'd: the view stays a moment.
static func _beat(sim: Sim) -> bool:
	return sim.winner() == -1 and _many(sim) == 2 and sim.fighters.any(func(f: Fighter) -> bool: return f.state == Fighter.State.RESPAWN and f.state_frame < KO_BEAT)


## Fighter i has just taken the other one's great move, fully charged. Online only once it is certain.
func _great(sim: Sim, i: int) -> bool:
	var f: Fighter = sim.fighters[i]
	if _many(sim) != 2 or f.kb_from == 0 or confirmed < f.hit_frame:
		return false
	var by: Fighter = sim.fighters[f.kb_from - 1]
	var mv: Moves.Move = by._now() if by.state in [Fighter.State.ATTACK, Fighter.State.SPECIAL] else null
	var who: String = sim.who(f.kb_from - 1)
	var great: String = GREAT.get(who, "fsmash")
	return mv != null and mv.name == great and by.charge >= int(Effects.RINGS.get(who + "/" + great, by._t.charge_max))


## The freeze of a heavy blow: the view leans to the one hit, a hair nearer, and lets go as he flies; one on one a great
## move, fully charged, gets a real close-up. Whoever is in the picture stays in it.
func _weigh(sim: Sim) -> void:
	var hit := -1
	for i in sim.fighters.size():
		var f: Fighter = sim.fighters[i]
		if f.hitlag > FLIGHT_EARLY and f.stun > 0 and (f.kb_speed >= HEAVY * Fighter.SUB or _great(sim, i)) and (hit < 0 or f.kb_speed > sim.fighters[hit].kb_speed):
			hit = i
	if hit >= 0 and not Transition.reduced:
		_hit_at = _centre(sim, hit)
		var most := Vector2(GREAT_NEAR, GREAT_LEAN) if _great(sim, hit) else Vector2(HEAVY_NEAR, HEAVY_LEAN) * (1.0 if _many(sim) <= 2 else 0.5)
		_weight = _weight.lerp(most, HEAVY_IN)
	else:
		_weight = _weight.lerp(Vector2.ZERO, HEAVY_OUT) if _weight.x > 0.001 else Vector2.ZERO
	if _weight == Vector2.ZERO:
		return
	var size: Vector2 = _base.size * (1.0 - _weight.x)
	var near := Rect2(_base.get_center().lerp(_hit_at, _weight.y) - size / 2.0, size)
	for i in sim.fighters.size():
		if _shown(sim, i):
			var body := Rect2(_centre(sim, i) + BODY.position, BODY.size).intersection(_base)
			if body.has_area():
				near = near.merge(body)
	size = Vector2.ONE * maxf(near.size.x, near.size.y * VIEW.aspect())
	size.y /= VIEW.aspect()
	size = size.min(_base.size)
	view = Rect2((near.get_center() - size / 2.0).clamp(span.position, span.end - size), size)


## The fighters still in the match.
static func _many(sim: Sim) -> int:
	return sim.fighters.filter(func(f: Fighter) -> bool: return f.state != Fighter.State.OUT).size()


## The pause camera (Look): the view moved by `by` world px and zoomed by `zoom` (over 1: nearer) about its middle,
## between the widest view and FINISH_ZOOM, inside span. The view it first left is kept in `home`.
func wander(by: Vector2, zoom := 1.0) -> void:
	if not home.has_area():
		home = view
	var w: float = clampf(view.size.x / zoom, FRAME.size.x / FINISH_ZOOM, widest())
	var size := Vector2(w, w / VIEW.aspect())
	view = Rect2((view.get_center() + by - size / 2.0).clamp(span.position, span.end - size), size)


## The pause panel's Camera row (PausePanel.CAMERA; local fights only, as the panel is): a child of the panel, which it
## hides with the HUD's cards (Hud.look) while the held fight is looked over. The stick, WASD or the arrows pan PAN
## world px a frame; Q / E or the shoulders zoom by ZOOM a press; Esc, Start or Special brings the panel back, the view
## left where it is. Resuming puts the camera back (follow()). It takes every event, so none reaches the hidden panel,
## but for F11 and the release of a mouse button: main.gd wants both.
class Look extends Node:
	const PAN := 4.0
	const ZOOM := 1.1
	const PAD_HINT := "Move: stick   Zoom: shoulders   Back: Special"
	const KEYS_HINT := "Move: WASD or arrows   Zoom: Q E   Back: Esc"

	var camera: FightCamera
	var hud: Hud
	var redraw: Callable  # main.gd _look: the world takes the camera's view
	var _focus: Control = null  # the panel's button that opened it: hiding the panel drops the focus

	func _init(of: FightCamera, on: Hud, shows: Callable) -> void:
		camera = of
		hud = on
		redraw = shows

	func _ready() -> void:
		_focus = get_viewport().gui_get_focus_owner()
		(get_parent() as CanvasLayer).visible = false
		hud.look = _hint()

	static func _hint() -> String:
		if not Menu.on_pad:
			return KEYS_HINT
		return PAD_HINT.replace("stick", "D-pad") if InputReader.stick_off(Menu.last_pad, JOY_AXIS_LEFT_X) else PAD_HINT

	func _exit_tree() -> void:
		var panel := get_parent() as CanvasLayer
		hud.look = ""
		panel.visible = true
		if is_instance_valid(_focus) and _focus.is_inside_tree() and not panel.is_queued_for_deletion():
			_focus.grab_focus()

	func _physics_process(_delta: float) -> void:
		camera.wander(stick() * PAN)
		redraw.call()

	## Which way the held keys, d-pads and left sticks pan: -1, 0 or 1 each way.
	static func stick() -> Vector2:
		var v := Vector2(float(_key(KEY_D) or _key(KEY_RIGHT)) - float(_key(KEY_A) or _key(KEY_LEFT)), float(_key(KEY_S) or _key(KEY_DOWN)) - float(_key(KEY_W) or _key(KEY_UP)))
		for pad: int in Input.get_connected_joypads():
			v += InputReader.lean(pad).round()  # past half way
			v += Vector2(float(Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_RIGHT)) - float(Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_LEFT)),
					float(Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_DOWN)) - float(Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_UP)))
		return v.sign()

	static func _key(k: Key) -> bool:
		return Input.is_physical_key_pressed(k)

	func _input(event: InputEvent) -> void:
		var key := event as InputEventKey
		var let_go: bool = event is InputEventMouseButton and not event.is_pressed()  # taken here, a button held into the pause stayed held in the fight
		if not let_go and (key == null or key.physical_keycode != KEY_F11):
			get_viewport().set_input_as_handled()
		if Menu.saw(event):
			hud.look = _hint()
		if not event.is_pressed() or event.is_echo() or is_queued_for_deletion():
			return
		var pad := event as InputEventJoypadButton
		if Menu.is_back(event) or (pad != null and pad.button_index == JOY_BUTTON_START):
			Tempest.Sound.play("back")
			queue_free()
		elif (key != null and key.physical_keycode == KEY_E) or (pad != null and pad.button_index == JOY_BUTTON_RIGHT_SHOULDER):
			camera.wander(Vector2.ZERO, ZOOM)
		elif (key != null and key.physical_keycode == KEY_Q) or (pad != null and pad.button_index == JOY_BUTTON_LEFT_SHOULDER):
			camera.wander(Vector2.ZERO, 1.0 / ZOOM)


## Where the camera heads: every fighter on show with ROOM round him, ahead of him as he moves, where a launch takes him,
## and the ledge he comes back to; no nearer than MAX_ZOOM, inside FRAME. In the countdown, on the way there from the whole map.
func framing(sim: Sim) -> Rect2:
	var box := Rect2()
	if show != null and show.stays():
		return view
	if show != null and show.close(sim):
		var size: Vector2 = FRAME.size / FINISH_ZOOM
		return Rect2((show.middle() - size / 2.0).clamp(span.position, span.end - size), size)
	if show != null and show.middle() != Vector2.INF:
		var size: Vector2 = FRAME.size / AFTER_ZOOM  # still near, on the winner and what lies about them
		var at := Vector2((show.middle().x + show.winner_x(sim)) / 2.0, show.middle().y - size.y / 8.0)
		return Rect2((at - size / 2.0).clamp(span.position, span.end - size), size)
	for i in sim.fighters.size():
		var back: bool = sim.fighters[i].state == Fighter.State.RESPAWN and sim.fighters[i].state_frame >= KO_BEAT  # not to be seen yet, but the view is there first
		if (back or _shown(sim, i)) and not (show != null and show.has(i)):
			var at: Vector2 = _centre(sim, i)
			var lift: float = minf(_lift(sim, i), (Fighter.RESPAWN_WAIT - Fighter.RESPAWN_GONE) * 2.0)
			var room := Rect2(at - Vector2(0, lift) + ROOM.position, ROOM.size)
			if i < _leads.size():
				room.position += _leads[i]
			var f: Fighter = sim.fighters[i]
			var fly: Vector2 = _flight(sim, i)
			var floor_y: float = sim.stage.floor_y / float(Fighter.SUB)
			var over: bool = f.x >= sim.stage.floor_left and f.x <= sim.stage.floor_right
			if fly != Vector2.ZERO:
				var there: Vector2 = at + fly
				if over and f.y <= sim.stage.floor_y:
					there.y = minf(there.y, floor_y)  # the floor stops him
				room = room.merge(Rect2(there.clamp(span.position, span.end) + LANDING.position, LANDING.size))
			elif not over and f.stun == 0 and f.state != Fighter.State.RESPAWN:
				room = room.merge(Rect2(Vector2((sim.stage.floor_left if f.x < sim.stage.floor_left else sim.stage.floor_right) / float(Fighter.SUB), floor_y) + LEDGE.position, LEDGE.size))
			box = box.merge(room) if box.has_area() else room
	var there: Rect2 = _fit(box.intersection(span) if box.has_area() else span, nearest(_many(sim)))
	var whole: Rect2 = _fit(span)
	var k: float = _opening(sim)
	return there if k == 1.0 else Rect2(whole.position.lerp(there.position, k), whole.size.lerp(there.size, k))


## True while the finishing blow's close-up is on: read from the sim's saved state every frame (Sim.finish_left and
## the rest), never from an event, so a rollback that reveals or takes back a finish is right at once. It lasts the
## sim's hold and his freeze; after that the usual framing follows his launch. Only kills that end a 1v1 get one
## (decision 27). Online it waits for the hit's frame to be confirmed, so a guessed finish shows only frozen frames.
static func finishing(sim: Sim, confirmed := OFFLINE) -> bool:
	if not FINISH_CLOSE_UP or not finish_shown(sim, confirmed):
		return false
	return sim.finish_hold > 0 or sim.fighters[sim.finish_target].hitlag > 0


## True while the finish's look (close-up, then dim and the uncapped follow) is on: the sim's finish_left, the match
## not won, and online the hit's frame confirmed (session.confirmed() >= finish_frame).
static func finish_shown(sim: Sim, confirmed := OFFLINE) -> bool:
	return sim.finish_left > 0 and sim.winner() == -1 and confirmed >= sim.finish_frame


## World px to the view's px.
func transform() -> Transform2D:
	var k: float = VIEW.x / view.size.x
	return Transform2D(0.0, Vector2(k, k), 0.0, -view.position * k)


## The widest view here, world px across: FRAME's, or what `span` has room for.
func widest() -> float:
	return minf(FRAME.size.x, minf(span.size.x, span.size.y * VIEW.aspect()))


## The nearest view with so many fighters, world px across: more of them, wider and calmer.
func nearest(many: int) -> float:
	return minf(FRAME.size.x / MAX_ZOOM + CROWD_WIDER * maxi(many - 2, 0), widest())


## The smallest view of the screen's shape round r, no narrower than `least` and no wider than widest(), moved inside span.
func _fit(r: Rect2, least := FRAME.size.x / MAX_ZOOM) -> Rect2:
	var w: float = clampf(maxf(r.size.x, r.size.y * VIEW.aspect()), least, widest())
	var size := Vector2(w, w / VIEW.aspect())
	return Rect2((r.get_center() - size / 2.0).clamp(span.position, span.end - size), size)


## False while main.gd hides fighter i: OUT, or gone for the first RESPAWN_GONE frames after a KO (not the winner).
static func _shown(sim: Sim, i: int) -> bool:
	var f: Fighter = sim.fighters[i]
	if f.state == Fighter.State.OUT:
		return false
	return f.state != Fighter.State.RESPAWN or f.state_frame >= Fighter.RESPAWN_GONE or sim.winner() == i


## World px fighter i is drawn above his point: a respawn platform still coming down (view/hud.gd).
static func _lift(sim: Sim, i: int) -> float:
	var f: Fighter = sim.fighters[i]
	return Hud.respawn_lift(f) if f.state == Fighter.State.RESPAWN and sim.winner() != i else 0.0


## Fighter i's centre in world px, held inside span: one past its edge is framed at the edge.
func _centre(sim: Sim, i: int) -> Vector2:
	var f: Fighter = sim.fighters[i]
	return (Vector2(f.x, f.y - Fighter.HEIGHT / 2) / float(Fighter.SUB)).clamp(span.position, span.end)
