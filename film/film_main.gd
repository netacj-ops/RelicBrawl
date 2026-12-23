extends "res://view/main.gd"
# The game itself, fed by the film: every input below is a press, every KO the sim's own. plan: [player, from, to, press].
var plan: Array = []
var at := 0
func _advance() -> void:
	if plan.is_empty(): return
	for i in count:
		inputs[i] = InputFrame.NEUTRAL
		for p: Array in plan:
			if int(p[0]) == i and at >= int(p[1]) and at < int(p[2]): inputs[i] = p[3]
	at += 1
	sim.step(inputs)
	_after_step()

var most := {}  # what a frame of the show costs, against the fight before it
func _physics_process(d: float) -> void:
	var t := Time.get_ticks_usec()
	super(d)
	t = Time.get_ticks_usec() - t
	var n := 0
	for f: Finisher in [finisher] + finisher.others.values():
		if not f._show.is_empty(): n += f._show.chunks.size() + f._show.bits.size() + f._show.drops.size()
	var one: Array = most.get_or_add("show" if n > 0 else "fight", [0, 0, 0, 0])
	one[0] += t; one[1] += 1; one[2] = maxi(one[2], n)
	one[3] = maxi(one[3], int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
