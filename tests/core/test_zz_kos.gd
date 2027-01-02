extends GutTest
const Golden := preload("res://tests/core/test_golden.gd")
const Lib := preload("res://tests/core/fuzz_lib.gd")

func test_count() -> void:
	var said := ""
	for m: Dictionary in Golden.MATCHES:
		said += " | %s" % m.name
		for s in range(3, 15):
			var r := {"fighters": m.fighters, "seed": s, "lives": 3, "stage": m.stage}
			var sim: Sim = Golden._sim(r)
			var gen = Lib.Gen.new(Lib.Mix.PRESSURE, 2, s)
			var hits := 0
			var kos := 0
			for f in Golden.FRAMES:
				sim.step(gen.next(sim))
				for e in sim.events:
					hits += 1 if e.type == "hit" else 0
					kos += 1 if e.type == "ko" else 0
			said += " %d:%dh%dk" % [s, hits, kos]
	assert_eq(said, "", "COUNTS" + said)
