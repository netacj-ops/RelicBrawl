extends "res://tools/art/ui/record_duel.gd"


func _run() -> void:
	await process_frame
	FighterSelect.levels.fill(LEVEL)
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	for pair: String in PAIRS:
		var path := "res://art/ui/title/%s.json" % pair.replace(",", "_")
		var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		var best := 0
		var done := false
		for lives: int in [3, 1, 2]:
			for w: int in [-1, 900, 600, 300, 1200, 450, 750]:
				if done:
					break
				wake = w
				ending = pair == "han_vanguard,chief"
				Finisher.force = ending
				game.gore.clear()
				_start(pair, int(old["match"].seed))
				for f: Fighter in game.sim.fighters:
					f.lives = lives
				for n in int(old["match"].from):
					_wake(game.sim, n)
					_step()
				var out: Array = []
				for n in old.ticks.size():
					_wake(game.sim, int(old["match"].from) + n)
					_step()
					var rest := {}
					_lights(rest)
					out.append([rest.get("lights", []), rest.get("hits", [])])
					var now: Array = game.effects.moving._men.map(func(p: Vector2) -> Array: return [snappedf(p.x, 0.05), snappedf(p.y, 0.05)])
					var want: Array = old.ticks[n][2].men
					var same: bool = now.size() == want.size()
					for k in now.size() if same else 0:
						same = same and absf(now[k][0] - want[k][0]) < 0.2 and absf(now[k][1] - want[k][1]) < 0.2
					if not same:
						break
				best = maxi(best, out.size())
				if out.size() == old.ticks.size():
					done = true
					print("SAME %s: lives %d wake %d, %d ticks, %d with light, %d with a blow" % [pair, lives, w, out.size(), out.filter(func(t: Array) -> bool: return not t[0].is_empty()).size(), out.filter(func(t: Array) -> bool: return not t[1].is_empty()).size()])
					var file := FileAccess.open("res://_film/out/stills/%s.json" % pair.replace(",", "_"), FileAccess.WRITE)
					file.store_string(JSON.stringify(out))
					file.close()
		if not done:
			print("DIFFERENT %s: %d of %d ticks the same at best" % [pair, best, old.ticks.size()])
	quit()
