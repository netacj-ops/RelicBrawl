extends FightCamera
## The camera as it was (282f2f28), for the comparison film.

const FOLLOW := 0.08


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


func _fit(r: Rect2, _least := 0.0) -> Rect2:
	var w: float = clampf(maxf(r.size.x, r.size.y * VIEW.aspect()), FRAME.size.x / MAX_ZOOM, widest())
	var size := Vector2(w, w / VIEW.aspect())
	return Rect2((r.get_center() - size / 2.0).clamp(span.position, span.end - size), size)


func reset(sim: Sim) -> void:
	view = framing(sim)
	home = Rect2()
	dim = 0.0
	_finish_seen = -1


