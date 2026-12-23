extends GutTest
func test_probe() -> void:
	var lib = load("res://tests/core/reach_lib.gd")
	for at: Vector2i in [Vector2i(140, 120), Vector2i(110, 125), Vector2i(140, -60)]:
		var s: Array = lib.put("colosseum", 0)
		var sim: Sim = s[0]
		var f: Fighter = sim.fighters[0]
		f.x = sim.stage.ledge_x(0) - at.x * 256
		f.y = sim.stage.floor_y + at.y * 256
		for k in 200:
			sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SPECIAL, 0, -127) if k == 0 else InputFrame.pack(0, 127, 0), InputFrame.NEUTRAL]))
			if k % 6 == 0 or f.state == Fighter.State.LEDGE_HANG or f.ground >= 0 or f.lives < 99:
				print("PROBE from %s frame %d: %d out, %d below, state %d frame %d lives %d" % [at, k, (sim.stage.ledge_x(0) - f.x) / 256, (f.y - sim.stage.floor_y) / 256, f.state, f.state_frame, f.lives])
			if f.state == Fighter.State.LEDGE_HANG or f.ground >= 0 or f.lives < 99:
				break
	pass_test("probe")
