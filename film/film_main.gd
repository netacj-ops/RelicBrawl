extends "res://view/main.gd"
# The game itself, fed by the film: every input below is a press, every KO the sim's own.
var plan: Array = []
var at := 0
func _advance() -> void:
	if plan.is_empty(): return
	for i in count: inputs[i] = InputFrame.NEUTRAL
	inputs[0] = plan[0] if at in [20, 21, 22] else InputFrame.NEUTRAL
	at += 1
	sim.step(inputs)
	_after_step()
