extends "res://tests/core/test_knight_specials.gd"


func test_sweep() -> void:
	for c: Array in [[34, 57], [36, 57], [38, 57], [40, 57], [42, 58], [44, 58], [46, 58], [40, 60], [44, 60]]:
		var probe := _sim([200, 450])
		for h in probe.fighters[0]._moves.get_move(Moves.id_of("nspecial")).hitboxes:
			if h.held.x == 90:
				h.bkb = c[0]
				h.kbg = c[1]
		_set = c
		var out := []
		for who: String in ["huscarl", "knight", "gladiator", "ronin", "chief", "monk", "shinobi", "medjay", "jaguar", "celtic_champion"]:
			out.append([[240, 0], [350, 0], [385, 0], [385, 25]].map(func(a: Array) -> int: return _charges_to_finish(who, a[0], a[1])))
		gut.p("SWEEP %s: %s" % [c, out])


var _set: Array = []


func _sim(at: Array, names: Array = ["knight", "huscarl"]) -> Sim:
	var sim := super(at, names)
	if not _set.is_empty():
		for h in sim.fighters[0]._moves.get_move(Moves.id_of("nspecial")).hitboxes:
			if h.held.x == 90:
				h.bkb = _set[0]
				h.kbg = _set[1]
	return sim
