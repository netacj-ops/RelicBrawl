extends SceneTree
## The transitions as a frame sequence, for a sample GIF (view/transition.gd): title to menu, menu to fighter select,
## to stage select, into the fight. Record with the movie writer so time steps evenly:
##   godot --path . --fixed-fps 30 --write-movie <folder>/f.png -s res://tools/art/ui/transition_shots.gd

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
	await _wait(300)  # the recorded fight behind the logo
	game.title.start.emit()
	await _wait(24)
	game.ask_rules = false  # straight to the fighter select
	game.menu.local.emit()
	await _wait(24)
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	await _wait(24)
	game.picker.chosen.emit("colosseum")
	await _wait(30)
	quit()
