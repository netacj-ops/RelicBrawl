extends GutTest
func gold() -> void:
	for n: String in ["ronin_ronin", "ronin_gladiator", "gladiator_gladiator"]:
		var r: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/replays/" + n + ".json"))
		var sim := Sim.new(r.fighters.size(), int(r.seed), int(r.lives), Tuning.from_file(), Moves.from_file(), PackedStringArray(r.fighters), String(r.stage))
		var h := 0
		for row: Array in r.inputs:
			var ins := PackedInt32Array()
			for v in row:
				ins.append(int(v))
			sim.step(ins)
			var all := [h, str(sim.events)]
			for f: Fighter in sim.fighters:
				for k: StringName in Fighter.FIELDS:
					if k != &"line":
						all.append([k, f.get(k)])
			h = hash(str(all))
		print("gold %s %d frames %d" % [n, r.inputs.size(), h])


func test_reach() -> void:
	gold()
	load("res://tests/core/reach_lib.gd").run([Vector2i(127, 0), Vector2i(0, 0), Vector2i(127, -127), Vector2i(60, -127), Vector2i(0, -127)])
	pass_test("measured")
