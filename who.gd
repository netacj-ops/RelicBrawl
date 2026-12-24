extends "res://tools/art/ui/record_duel.gd"
## The recorded title matches, played to their end by the sim alone: who wins and where both men are on every frame, for a comparison of two commits.
func _run() -> void:
	await process_frame
	FighterSelect.levels.fill(LEVEL)
	for pair: String in PAIRS:
		var name := pair.replace(",", "_")
		var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/ui/title/%s.json" % name)).match
		_start(pair, int(m.seed))
		var sums: Array = []
		for n in MATCH:
			_think(game.sim)
			sums.append(str(_sum(game.sim)))
			if game.sim.winner() != -1:
				break
		var file := FileAccess.open("res://build/who_%s.json" % name, FileAccess.WRITE)
		file.store_string(JSON.stringify({"winner": game.sim.winner(), "sums": sums}))
		file.close()
	quit()
