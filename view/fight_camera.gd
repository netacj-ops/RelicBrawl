class_name FightCamera
extends RefCounted
## The fight's camera (MVP §11 Track D), after Ultimate's (docs/research/parity/08_match_camera.md N5): it keeps every
## fighter on screen with room round him, zooms in when they are close, and eases toward that framing. Today's fixed
## screen is the widest view and the camera's range, so it never shows past the stages' art or the blast lines (their
## tuning ranges keep them off the screen). A fighter past the range is framed at its edge, as Melee clamps him; a
## respawning one at his respawn point, where his platform comes down (Melee's rule). View only: main.gd calls follow()
## after each sim step, and nothing the sim, the inputs or the online code read comes from here.

const FRAME := Rect2(0, 0, 480, 270)  # world px: today's whole screen, the widest view
const VIEW := Vector2(960, 540)  # the view's px
const MAX_ZOOM := 1.5  # the nearest view is FRAME's size / this (ours: Ultimate's per-stage distances were not found)
const ROOM := Rect2(-64, -64, 128, 120)  # world px round a fighter's centre that the camera frames (ours)
const BODY := Rect2(-24, -32, 48, 64)  # round his centre: the view widens fast to keep it in view (ours)
const FOLLOW := 0.08  # each frame the view goes this share of the way to its framing (ours)
const CATCH_UP := 12.0  # world px an edge may move in a frame to keep a BODY in view, so never a cut (ours)
const KILL_ZOOM := 2.4  # a killing blow's close-up shows FRAME's size / this, round the hit (ours, as on Ultimate)
const KILL_IN := 0.5  # its share of the way in each frame (ours)
const THROW_KILL := 12  # a killing throw's close-up, frames: a throw has no freeze to time it by (ours)

var view := FRAME  # the world px on screen
var span := FRAME  # world px the view may show: FRAME, wider on a stage whose art reaches past the screen (its "wide")
var kill_at := Vector2.ZERO  # world px of a killing blow, which the view closes on for kill_left frames
var kill_left := 0
var kill_target := -1  # whose freeze the close-up lasts: it ends when his hitlag does; -1 a throw's, kill_left alone
var kill_key: Variant = null  # online, the hit's event key (net/rollback.gd), so a rollback can take the close-up back
static var looked := 0  # the steps kills() last ran, for the tests' cap


## Jumps to the framing of sim's fighters: a new match.
func reset(sim: Sim) -> void:
	view = framing(sim)
	kill_left = 0  # a close-up paused into a new match does not carry over


## Once a sim frame: a step toward the framing, widened where a fighter's BODY would leave it, by up to CATCH_UP. A
## launch faster than that leaves the view, and his arrow shows (view/hud.gd).
func follow(sim: Sim) -> void:
	if kill_left > 0 and kill_target >= 0 and sim.fighters[kill_target].hitlag == 0:
		kill_left = 0  # his freeze is over (a late online event's close-up must not outlast it)
	if kill_left > 0:  # the hit's freeze: both fighters are still, so the close-up cuts no one off
		kill_left -= 1
		var size: Vector2 = FRAME.size / KILL_ZOOM
		var to := Rect2((kill_at - size / 2.0).clamp(span.position, span.end - size), size)
		view = Rect2(view.position.lerp(to.position, KILL_IN), view.size.lerp(to.size, KILL_IN))
		return
	var goal := framing(sim)
	view = Rect2(view.position.lerp(goal.position, FOLLOW), view.size.lerp(goal.size, FOLLOW))
	var held := view
	for i in sim.fighters.size():
		if _shown(sim, i):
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
		var k: float = minf(1.0, CATCH_UP / maxf(d.x, d.y))
		view = Rect2(view.position.lerp(to.position, k), view.size.lerp(to.size, k))


## Where the camera heads: every fighter on show with ROOM round him, no nearer than MAX_ZOOM, inside FRAME.
func framing(sim: Sim) -> Rect2:
	var box := Rect2()
	for i in sim.fighters.size():
		if _shown(sim, i):
			var room := Rect2(_centre(sim, i) - Vector2(0, _lift(sim, i)) + ROOM.position, ROOM.size)
			box = box.merge(room) if box.has_area() else room
	return _fit(box.intersection(span) if box.has_area() else FRAME)


## On a hit or throw that launches (a "hit" or "throw" event with tumble) and will KO, closes the view on it for the
## hit's freeze, or THROW_KILL frames. Online, a re-stepped event from before the newest frame gets none: kills()
## judges the newest sim, not the event's frame.
func on_hit(sim: Sim, e: Dictionary) -> void:
	if e.has("f") and int(e.f) < sim.frame - 1:
		return
	if e.get("tumble", false) and kills(sim, int(e.target)):
		kill_at = Vector2(float(e.x), float(e.y)) / Fighter.SUB
		kill_key = e.get("key")
		if e.type == "throw":
			kill_target = -1
			kill_left = THROW_KILL
		else:
			kill_target = int(e.target)
			kill_left = mini(int(e.hitlag), sim.fighters[kill_target].hitlag)


## Online, the keys of events a rollback took back (net/rollback.gd take_withdrawn): a close-up on one of them ends.
func withdraw(keys: PackedStringArray) -> void:
	if kill_left > 0 and kill_key != null and keys.has(kill_key):
		kill_left = 0


## True if fighter t is KO'd before his hitlag and hitstun end or he lands, with no one pressing anything (no DI), as
## Ultimate judges the launch alone: after hitstun he can recover. The view only looks: the sim's state and this step's
## events are put back, so the fight and its rollback are the same as without it.
static func kills(sim: Sim, t: int) -> bool:
	var saved := sim.save_state()
	var events := sim.events
	var none := PackedInt32Array()
	none.resize(sim.fighters.size())
	none.fill(InputFrame.NEUTRAL)
	var ko := false
	var f: Fighter = sim.fighters[t]
	looked = 0
	for k in f.hitlag + f.stun:
		looked += 1
		sim.step(none)
		if sim.events.any(func(e: Dictionary) -> bool: return e.type == "ko" and int(e.player) == t):
			ko = true
			break
		f = sim.fighters[t]
		if f.hitlag == 0 and (f.stun == 0 or f.ground >= 0):
			break  # hitstun over or landed: he lives
	sim.load_state(saved)
	sim.events = events
	return ko


## World px to the view's px.
func transform() -> Transform2D:
	var k: float = VIEW.x / view.size.x
	return Transform2D(0.0, Vector2(k, k), 0.0, -view.position * k)


## The smallest view of the screen's shape round r, no nearer than MAX_ZOOM and no wider than FRAME, moved inside span.
func _fit(r: Rect2) -> Rect2:
	var w: float = clampf(maxf(r.size.x, r.size.y * VIEW.aspect()), FRAME.size.x / MAX_ZOOM, FRAME.size.x)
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
