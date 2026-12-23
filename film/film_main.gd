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

var most := {}  # what a frame of the show costs, against the fight before it
func _physics_process(d: float) -> void:
	var t := Time.get_ticks_usec()
	super(d)
	t = Time.get_ticks_usec() - t
	var key: String = "show" if not finisher._show.is_empty() and finisher._show.done == 2 else "fight"
	var one: Array = most.get_or_add(key, [0, 0, 0, 0])
	var s: Dictionary = finisher._show
	var n: int = 0 if s.is_empty() else s.chunks.size() + s.bits.size() + s.drops.size()
	one[0] += t; one[1] += 1; one[2] = maxi(one[2], n)
	one[3] = maxi(one[3], int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
