extends GutTest
func test_probe() -> void:
	for side: int in [1, -1]:
		var sim := Sim.new(2, 1, 99, Tuning.new(), null, PackedStringArray(["chief", "gladiator"]), "")
		sim.start_left = 0
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.spawn(0, 0)
			f.x = [240, 420 if side == 1 else 60][i] * 256
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = Fighter.State.IDLE
			f.facing = 1 if i == 0 else -1
		sim.fighters[0].facing = side
		print("PROBE side %d floor %d..%d" % [side, sim.stage.floor_left / 256, sim.stage.floor_right / 256])
		for k in 20:
			sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SPECIAL, 0, -127) if k == 0 else InputFrame.NEUTRAL, InputFrame.NEUTRAL]))
			print("PROBE ", k, " ", sim.fighters.map(func(f: Fighter) -> Array: return [f.x, f.y, f.vx, f.vy, f.state, f.state_frame, f.move, f.ground, f.facing, f.kb_speed, f.percent]), " ", sim.events)
	pass_test("probe")
