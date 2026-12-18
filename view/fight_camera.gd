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
const FINISH_CLOSE_UP := true  # false: no close-up on the finishing blow (the one switch for its sample)
const FINISH_ZOOM := 2.0  # the finishing blow's close-up shows FRAME's size / this, round its victim: whole art pixels (ours)
const FINISH_IN := 0.5  # its share of the way in each frame (ours)

var view := FRAME  # the world px on screen
var span := FRAME  # world px the view may show: FRAME, wider on a stage whose art reaches past the screen (its "wide")


## Jumps to the framing of sim's fighters: a new match.
func reset(sim: Sim) -> void:
	view = framing(sim)


## Once a sim frame: a step toward the framing, widened where a fighter's BODY would leave it, by up to CATCH_UP. A
## launch faster than that leaves the view, and his arrow shows (view/hud.gd).
func follow(sim: Sim) -> void:
	if finishing(sim):  # both fighters are still, so the close-up cuts no one off
		var size: Vector2 = FRAME.size / FINISH_ZOOM
		var to := Rect2((_centre(sim, sim.finish_target) - size / 2.0).clamp(span.position, span.end - size), size)
		view = Rect2(view.position.lerp(to.position, FINISH_IN), view.size.lerp(to.size, FINISH_IN))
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


## True while the finishing blow's close-up is on: read from the sim's saved state every frame (Sim.finish_left and
## the rest), never from an event, so a rollback that reveals or takes back a finish is right at once. It lasts the
## sim's hold and his freeze; after that the usual framing follows his launch. Only kills that end a 1v1 get one
## (decision 27).
static func finishing(sim: Sim) -> bool:
	if not FINISH_CLOSE_UP or sim.finish_left <= 0 or sim.winner() != -1:
		return false
	return sim.finish_hold > 0 or sim.fighters[sim.finish_target].hitlag > 0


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
