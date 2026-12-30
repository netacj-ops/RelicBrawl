extends Node
# Test copy only: one finishing blow on its own, held on each of its first 30 frames while 6 pictures are timed.
const SHOTS := [2, 6, 11, 16, 24]
var main: Node
var percent := 0
var from_edge := 0
var at := -1  # the frame of the show held, 0: before the blow
var pics := 0
var total := 0
var redraw := 0
var render := 0
var last := 0
var mark := 0
var since := 0

func _ready() -> void:
	process_priority = 10000
	Finisher.force = true
	RenderingServer.frame_pre_draw.connect(func() -> void:
		var now: int = Time.get_ticks_usec()
		if pics > 2 and pics <= 8: redraw += now - mark
		mark = now)
	RenderingServer.frame_post_draw.connect(func() -> void:
		if pics > 2 and pics <= 8: render += Time.get_ticks_usec() - mark)

func wait() -> bool:
	if percent == 0: return false
	var s: Dictionary = main.finisher._show
	var now := -1
	if not s.is_empty() and int(s.done) == 2 and int(s.flown) >= 1 and int(s.flown) <= 30: now = s.flown
	elif s.is_empty() and main.sim.frame == Sim.START_COUNT + 5: now = 0
	if now < 0: return false
	if now != at:
		if now > 0 and at <= 0: print("TEST burst, %s loses, sim frame %d, drops %s" % [main.sim.fighter_names[1], main.sim.frame, main.finisher._rush.drops.size() if "_rush" in main.finisher else -1])
		at = now
		pics = 0
		total = 0
		redraw = 0
		render = 0
		return true
	return pics < 9 or (at in SHOTS and Time.get_ticks_msec() - since < 4000)

func _process(_d: float) -> void:
	if percent == 0 or at < 0: return
	pics += 1
	var now: int = Time.get_ticks_usec()
	if pics > 3 and pics <= 9: total += now - last
	last = now
	mark = now
	if pics == 9:
		since = Time.get_ticks_msec()
		print("PROBE f %d ms %.2f redraw %.2f render %.2f calls %d prims %d items %d" % [at, total / 6000.0, redraw / 6000.0, render / 6000.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)])
		if at in SHOTS: print("SHOT %d" % at)
		if at == 30: print("TEST end")

func blow(inputs: PackedInt32Array) -> void:
	if percent == 0: return
	var sim: Sim = main.sim
	var n: int = sim.frame - Sim.START_COUNT - 20
	for i in inputs.size(): inputs[i] = InputFrame.NEUTRAL
	if n == 0:
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.x = sim.stage.floor_right - (from_edge + 30 - i * 30) * Fighter.SUB
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = Fighter.State.IDLE
			f.invuln = 0
			f.facing = 1 if i == 0 else -1
		sim.fighters[1].percent = percent * 1000
		print("TEST blow, guts read: %s, lives %d" % [Finisher._art.has("guts.png"), sim.fighters[1].lives])
	if n >= 2 and n < 5: inputs[0] = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT)
	if n == 200 and at <= 0: print("TEST no burst")
