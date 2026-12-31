extends GutTest
const Golden := preload("res://tests/core/test_golden.gd")


func test_seeds() -> void:
	var out := ""
	for s in range(1, 25):
		var sim := Sim.new(2, s, 3, Tuning.from_file(), Moves.from_file(), PackedStringArray(["ronin", "gladiator"]), "causeway")
		var gen = Golden.Lib.Gen.new(Golden.Lib.Mix.PRESSURE, 2, s)
		var hits := 0
		var kos := 0
		var top := 0
		for f in Golden.FRAMES:
			sim.step(gen.next(sim))
			for e in sim.events:
				hits += int(e.type == "hit")
				kos += int(e.type == "ko")
			top = maxi(top, maxi(sim.fighters[0].percent, sim.fighters[1].percent))
		out += "%d:%dh %dko %d%% | " % [s, hits, kos, top / 1000]
	assert_eq(out, "")
