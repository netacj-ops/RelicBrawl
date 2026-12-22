extends SceneTree
## The UI's motion for the owner's sample: the focus glow and sweep stepping down the menu, then HUD meters warming
## and shaking as damage lands. Record it with:
##   godot --path . --fixed-fps 30 --write-movie <dir>/f.png -s res://tools/art/ui/motion_shots.gd -- out=x

var game: Node2D


func _initialize() -> void:
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	_run.call_deferred()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _run() -> void:
	await process_frame
	if game.title == null:
		game._open_title()
	await _wait(20)
	game.title.start.emit()
	await _wait(40)
	for k in 3:  # the focus steps down the menu: each button glows and the sweep passes over it
		var at: Control = root.get_viewport().gui_get_focus_owner()
		if at != null and at.find_next_valid_focus() != null:
			at.find_next_valid_focus().grab_focus()
		await _wait(32)
	game.ask_rules = false  # straight to the fighter select
	game.menu.local.emit()
	await _wait(30)
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	await _wait(20)
	game.picker.chosen.emit("colosseum")
	await _wait(40)
	for k in 8:  # hits land: the number flashes and shakes, the plate's heat grows
		game.sim.fighters[k % 2].percent += 23000 if k % 2 == 0 else 14000  # thousandths
		await _wait(16)
	await _wait(20)
	quit()
