class_name FightCamera
extends RefCounted
## The fight's camera (MVP §11 Track D), after Ultimate's (docs/research/parity/08_match_camera.md N5): it keeps every
## fighter on screen with room round him, zooms in when they are close, and eases toward that framing. FRAME is
## the widest view and the camera's range: it never shows past the stages' art (view/stage_view.gd stretches it that far)
## or the blast lines (tests/view/test_new_maps.gd). A fighter past the range is framed at its edge, as Melee clamps him; a
## respawning one at his respawn point, where his platform comes down (Melee's rule). View only: main.gd calls follow()
## after each sim step, and nothing the sim, the inputs or the online code read comes from here.

const FRAME := Rect2(-80, -56, 640, 360)  # world px: the widest view, on a map painted that far (the owner: "more on the sides, tops and bottoms"); a map not yet painted on gives less (widest())
const VIEW := Vector2(960, 540)  # the view's px
const MAX_ZOOM := 5.0 / 3.0  # 384 px wide: the nearest view is FRAME's size / this (ours: Ultimate's per-stage distances were not found)
const ROOM := Rect2(-80, -76, 160, 140)  # world px round a fighter's centre that the camera frames (ours)
const BODY := Rect2(-24, -32, 48, 64)  # round his centre: the view widens fast to keep it in view (ours)
const FOLLOW := 0.08  # each frame the view goes this share of the way to its framing (ours)
const FINISH_OUT := 0.3  # the same after the finish's close-up, while its look lasts: the launch is seen (ours)
const CATCH_UP := 12.0  # world px an edge may move in a frame to keep a BODY in view, so never a cut (ours)
const FINISH_CLOSE_UP := true  # false: no close-up on the finishing blow (the one switch for its sample)
const FINISH_ZOOM := 8.0 / 3.0  # 240 px wide: the finishing blow's close-up shows FRAME's size / this, round its victim: whole art pixels (ours)
const AFTER_ZOOM := 20.0 / 11.0  # the finishing blow's pieces landing, until the results
const FINISH_IN := 8  # frames the close-up takes to come in, eased (VFX_KO_SPEC_v2 §4.2)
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
var _finish_seen := -1  # the finish_frame whose close-up is coming in, and where and when it started
var _finish_from := FRAME
var _finish_age := 0


## Jumps to the framing of sim's fighters: a new match.
func reset(sim: Sim) -> void:
	view = framing(sim)
	home = Rect2()
	dim = 0.0
	_finish_seen = -1


## Once a sim frame: a step toward the framing, widened where a fighter's BODY would leave it, by up to CATCH_UP. A
## launch faster than that leaves the view, and his arrow shows (view/hud.gd). After a finish's freeze, while its look
## lasts, there is no cap: the doomed fighter's BODY never leaves the view.
func follow(sim: Sim) -> void:
	if home.has_area():  # the fight runs again: the pause camera's wandering is undone
		view = home
		home = Rect2()
	var look := finish_shown(sim, confirmed)
	dim = move_toward(dim, FINISH_DIM if look else 0.0, FINISH_DIM / (DIM_IN if look else DIM_OUT) + 0.0001)  # a hair over: float sums land on 0 on time
	if show != null:
		dim = maxf(dim, show.dark(sim))
	if finishing(sim, confirmed):  # both fighters are still, so the close-up cuts no one off
		if _finish_seen != sim.finish_frame:
			_finish_seen = sim.finish_frame
			_finish_from = view
			_finish_age = 0
		_finish_age += 1
		var size: Vector2 = FRAME.size / FINISH_ZOOM
		var to := Rect2((_centre(sim, sim.finish_target) - size / 2.0).clamp(span.position, span.end - size), size)
		var k: float = smoothstep(0.0, 1.0, minf(1.0, float(_finish_age) / FINISH_IN))
		view = Rect2(_finish_from.position.lerp(to.position, k), _finish_from.size.lerp(to.size, k))
		return
	var goal := framing(sim)
	var rate: float = FINISH_OUT if look else FOLLOW * 2.0 if show != null and show.middle() != Vector2.INF else FOLLOW
	view = Rect2(view.position.lerp(goal.position, rate), view.size.lerp(goal.size, rate))
	var held := view
	for i in sim.fighters.size():
		if _shown(sim, i) and not (show != null and show.has(i)):
			var lift: float = _lift(sim, i)
			var body := Rect2(_centre(sim, i) - Vector2(0, lift) + BODY.position, BODY.size)
			if lift > 0.0:  # a respawn platform: his tag and its margin too (the visual audit: the crest was cut)
				var head_y: float = sim.fighters[i].y / float(Fighter.SUB) - lift - Fighter.HEIGHT_PX
				body = body.merge(Rect2(body.position.x, head_y - Hud.RESPAWN_HEADROOM, body.size.x, 1.0))
			body = body.intersection(span)
			if not view.encloses(body):
				held = held.merge(body)
	if held != view:
		var to := _fit(held)
		var d: Vector2 = (to.position - view.position).abs().max((to.end - view.end).abs())
		var k: float = 1.0 if look else minf(1.0, CATCH_UP / maxf(d.x, d.y))
		view = Rect2(view.position.lerp(to.position, k), view.size.lerp(to.size, k))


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


## Where the camera heads: every fighter on show with ROOM round him, no nearer than MAX_ZOOM, inside FRAME.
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
		if _shown(sim, i) and not (show != null and show.has(i)):
			var room := Rect2(_centre(sim, i) - Vector2(0, _lift(sim, i)) + ROOM.position, ROOM.size)
			box = box.merge(room) if box.has_area() else room
	return _fit(box.intersection(span) if box.has_area() else span)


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


## The smallest view of the screen's shape round r, no nearer than MAX_ZOOM and no wider than widest(), moved inside span.
func _fit(r: Rect2) -> Rect2:
	var w: float = clampf(maxf(r.size.x, r.size.y * VIEW.aspect()), FRAME.size.x / MAX_ZOOM, widest())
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
