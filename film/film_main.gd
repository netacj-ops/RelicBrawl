extends "res://view/main.gd"
# The game itself, fed by the film: every input below is a press of the Knight's player.
var plan: Array = []  # [from, to, input]
var at := 0
func _advance() -> void:
	if plan.is_empty(): return
	for i in count: inputs[i] = InputFrame.NEUTRAL
	for p: Array in plan:
		if at >= p[0] and at <= p[1]: inputs[0] = p[2]
	at += 1
	sim.step(inputs)
	_after_step()
