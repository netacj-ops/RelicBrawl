extends GutTest
const G := preload("res://tests/core/test_golden.gd")
func _old(sim: Sim) -> int:
	var h: int = Sim.FNV_OFFSET
	var v := sim.save_state()
	var n: int = Fighter.FIELDS.size()
	var c: int = Fighter.FIELDS.find(&"charges")
	var l: int = Fighter.FIELDS.find(&"lifts")
	for i in v.size():
		var k: int = (i - Sim.HEADER) % n if i >= Sim.HEADER and i < Sim.HEADER + sim.fighters.size() * n else -1
		if k == l:
			continue
		var w: int = 0 if k == c else v[i]
		h = ((h ^ (w & Sim.MASK)) * Sim.FNV_PRIME) & Sim.MASK
		h = ((h ^ ((w >> 32) & Sim.MASK)) * Sim.FNV_PRIME) & Sim.MASK
	return h
func test_play_is_the_same_but_for_the_two_fields() -> void:
	for m: Dictionary in G.MATCHES:
		var r: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(G.DIR + m.name + ".json"))
		var sim: Sim = G._sim(r)
		var bad := -1
		for f in r.inputs.size():
			sim.step(G._inputs(r.inputs[f]))
			if hash([_old(sim), str(sim.events)]) != int(r.hashes[f]):
				bad = f
				break
		assert_eq(bad, -1, m.name)
		gut.p("%s: %d frames" % [m.name, r.inputs.size()])
