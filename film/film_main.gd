extends "res://view/main.gd"
# The game itself, fed by the film: player 1's inputs come from `plan`, [steps, stick x, buttons] one after another.
var plan: Array = []


func _advance() -> void:
	for i in count:
		inputs[i] = InputFrame.NEUTRAL
	if not plan.is_empty():
		inputs[0] = InputFrame.pack(plan[0][2], plan[0][1], 0)
		plan[0][0] -= 1
		if plan[0][0] <= 0:
			plan.pop_front()
	sim.step(inputs)
	_after_step()
