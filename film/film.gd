extends SceneTree
# For run.sh, on GitHub: about 20 s of the title. From each fight its fullest 4 s (never sped up; cut hard from one to the next), one change between two fights
# whole, then the press, the clash and 3 s of the menu.
const LONG := 240
var title: TitleScreen


func _init() -> void:
	_run()


func _run() -> void:
	Rumble._loaded = true
	Rumble.on = false
	var game: Node = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	title = game.title
	print("FILM: from %d" % Engine.get_process_frames())
	for k in TitleScreen.PAIRS.size():
		while title._pair != k:
			title._next()
		var ticks: Array = title._duel.ticks
		var best := [-1, 0]
		for from in range(30, ticks.size() - 30 - LONG, 15):
			var full := 0
			for n in range(from, from + LONG, 5):
				full += ticks[n][0].size() + ticks[n][1].size()
				for what: Array in ticks[n][2].values():
					full += 3 * what.size()
			if full > best[0]:
				best = [full, from]
		await _play(best[1], LONG)
		print("FILM: %s ticks %d to %d" % [TitleScreen.PAIRS[k], best[1], best[1] + LONG])
		if k == 0:
			await _play(ticks.size() - 60, 120)  # over the seam into the next
	var key := InputEventKey.new()
	key.physical_keycode = KEY_ENTER
	key.pressed = true
	title._input(key)
	print("FILM: pressed at %d, sound %s" % [Engine.get_process_frames(), Sfx.last_ui])
	for i in 200:
		await process_frame
	print("FILM: ends at %d" % Engine.get_process_frames())
	quit()


func _play(from: int, long: int) -> void:
	title._from = int(title._t * 60.0) - from
	for i in long:
		await process_frame
