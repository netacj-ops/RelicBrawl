extends SceneTree
# Part 2's screens as the game draws them, 1920 x 1080. Nothing of the owner's read or saved (own APPDATA).

func _initialize() -> void:
	_run.call_deferred()
	create_timer(60.0).timeout.connect(quit)

func _shot(name: String, ticks := 14) -> void:
	for i in ticks + 16:  # held a little, so the film's frame is clean
		await process_frame
	print("SHOT %s %d" % [name, Engine.get_process_frames()])
	for i in 4:
		await process_frame

func _run() -> void:
	for n: int in [2, 4]:
		var main: GDScript = load("res://view/main.gd")
		main.splash = true
		var game: Node = load("res://view/main.tscn").instantiate()
		root.add_child(game)
		if game.title != null:
			game.title.free()
			game.title = null
		if game.menu == null:
			game._open_menu()
		game.ask_rules = false
		game.menu.local.emit()
		for k in range(2, n):
			game.chooser.add_cpu()
			game.chooser._refresh()
		game.chooser.chosen.emit(PackedStringArray(["gladiator", "monk", "ronin", "huscarl"]).slice(0, n))
		game.picker.chosen.emit("fjord" if n == 2 else "colosseum")
		await _shot("versus_%d" % n, 40)
		if game.versus != null:
			game._close_versus()
		for i in 200:
			await process_frame
		game.sim.fighters[0].percent = 47300
		game.sim.fighters[1].percent = 101000
		game._open_pause(0, false)
		var p: Node = game.pause
		await _shot("pause_%d" % n)
		var people: Array = range(n)
		for c: Node in p._cards:
			c.free()
		p._cards.clear()
		if n == 4:
			load("res://view/input_reader.gd").seats.assign([0, 1, 2, 3])
		p._add_cards(people, 0)
		p.lines[p.lines.find(p._controls_button)].grab_focus()
		await _shot("pause_%d_controls" % n)
		p.sliders[0].get_parent().grab_focus()
		await _shot("pause_%d_music" % n)
		load("res://view/training.gd").add_rows(p, 0, func(_m: int) -> void: pass)
		p.lines[1].grab_focus()
		await _shot("pause_%d_training" % n)
		game.free()
	quit()
