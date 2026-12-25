extends "res://view/main.gd"
## The game itself, fed by the film: `feed`(tick) gives both players' presses. Else as main.gd's own _advance().
var feed := Callable()
var at := 0
var _after := Callable()  # the film's own look at the fight, once the step is done

func _advance() -> void:
	if not feed.is_valid():
		return
	var row: Array = feed.call(at)
	for i in count:
		inputs[i] = InputFrame.NEUTRAL if sim.winner() != -1 else row[i]
	at += 1
	Replays.record(self, inputs)
	sim.step(inputs)
	_after_step()
	if _after.is_valid():
		_after.call()
