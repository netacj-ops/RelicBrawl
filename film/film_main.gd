extends "res://view/main.gd"
# The game itself, fed by the film: every input below is a press of one player's. plan: [player, from, to, input]
var plan: Array = []
var at := 0
func _advance() -> void:
	if plan.is_empty(): return
	for i in count: inputs[i] = InputFrame.NEUTRAL
	for p: Array in plan:
		if at >= p[1] and at <= p[2]: inputs[p[0]] = p[3]
	at += 1
	sim.step(inputs)
	_after_step()
func _process(delta: float) -> void:
	super(delta)
	hud.tags = PackedStringArray()  # no name plates in the film
