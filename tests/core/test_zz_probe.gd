extends "res://tests/core/test_knight_specials.gd"
## Throwaway probe: from which % each step of the burning sword (and the landing) knocks out, and how far it flings at 0 %.

func _fling(who: String, at: int, held: int, percent: int, b: int, k: int, down := false) -> Array:
	var sim := _sim([at - (0 if down else 41), at], ["knight", who])
	var g: Fighter = sim.fighters[1]
	g.percent = percent * 1000
	var mv: Moves.Move = sim.fighters[0]._moves.get_move(Moves.NAMES.size())
	var old: Array = []
	for h in mv.hitboxes:
		old.append([h.bkb, h.kbg])
		if b > 0:
			h.bkb = b
			h.kbg = k
	var seen: Array[Dictionary] = _step(sim, [_in(SP, 0, 127)]) if down else _burn(sim, held)
	var far := 0
	var out := false
	for t in 200:
		seen.append_array(_step(sim))
		if g.state == S.RESPAWN or g.state == S.OUT:
			out = true
			break
		if g.ground < 0 and g.y <= sim.stage.floor_y:
			far = maxi(far, g.x / SUB - at)
	for i in mv.hitboxes.size():
		mv.hitboxes[i].bkb = old[i][0]
		mv.hitboxes[i].kbg = old[i][1]
	var hits := _of(seen, "hit")
	return [out, far, int(hits[0].kb) if not hits.is_empty() else -1]


func test_probe() -> void:
	for c: Array in [[130, 82, 35], [130, 78, 40], [130, 70, 45], [130, 86, 32], [130, 76, 35], [130, 70, 40], [80, 85, 33], [80, 75, 38], [50, 70, 43], [24, 53, 53], [24, 52, 60], [-1, 0, 0]]:
		var line := "%s" % [c]
		for who: String in ["huscarl", "monk", "chief", "gladiator"]:
			for at: int in [240, 350]:
				var zero := _fling(who, at, c[0], 0, c[1], c[2], c[0] < 0)
				var from := -1
				for p in range(0, 200, 5):
					var r := _fling(who, at, c[0], p, c[1], c[2], c[0] < 0)
					if r[0]:
						from = p
						line += " | %s@%d: 0%% %d px kb %d, KO from %d kb %d" % [who, at, zero[1], zero[2], from, r[2]]
						break
				if from < 0:
					line += " | %s@%d: 0%% %d px kb %d, no KO" % [who, at, zero[1], zero[2]]
		gut.p("PROBE " + line)
	assert_true(true)
