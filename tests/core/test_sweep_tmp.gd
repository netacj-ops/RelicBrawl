extends GutTest


class Base extends "res://tests/core/test_knight_specials.gd":
	var _set: Array = []
	func _sim(at: Array, names: Array = ["knight", "huscarl"]) -> Sim:
		var sim := super(at, names)
		for h in sim.fighters[0]._moves.list.filter(func(m: Moves.Move) -> bool: return m != null and m.name == "nspecial")[0].hitboxes:
			if h.held.x == _set[0]:
				h.bkb = _set[1]
				h.kbg = _set[2]
				h.angle = _set[3]
		return sim


func test_sweep() -> void:
	var b := Base.new()
	b.gut = gut
	for c: Array in [[90, 34, 56, 50], [90, 42, 58, 55], [90, 46, 60, 60], [90, 42, 54, 50], [90, 50, 52, 55], [90, 54, 56, 60], [90, 42, 58, 62], [90, 50, 58, 66], [45, 50, 56, 50], [45, 50, 56, 55], [45, 46, 54, 50], [45, 50, 52, 46], [45, 46, 50, 42], [45, 42, 54, 44]]:
		b._set = c
		var out := []
		for who: String in ["monk", "shinobi", "ronin", "chief", "gladiator", "huscarl", "knight"]:
			out.append([[240, 0], [350, 0], [385, 0], [385, 25]].map(func(a: Array) -> int: return b._charges_to_finish(who, a[0], a[1], 130 if c[0] == 90 else 80)))
		gut.p("SWEEP %s: %s" % [c, out])
	b.free()
	pass_test("")
