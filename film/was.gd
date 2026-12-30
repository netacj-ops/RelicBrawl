extends FightCamera
## The camera of 2e236dfa, for the comparison film.
var inner: RefCounted = preload("res://_film/v0.gd").new()


func _same() -> void:
	inner.span = span
	inner.confirmed = confirmed
	inner.show = show


func reset(sim: Sim) -> void:
	_same()
	inner.reset(sim)
	view = inner.view
	dim = inner.dim


func follow(sim: Sim) -> void:
	_same()
	inner.follow(sim)
	view = inner.view
	dim = inner.dim


func framing(sim: Sim) -> Rect2:
	_same()
	return inner.framing(sim)
