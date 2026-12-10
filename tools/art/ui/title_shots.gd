extends SceneTree
## The live title for a given time, for checking its loop: godot --path . --fixed-fps 30 --write-movie <dir>/f.png
##   -s res://tools/art/ui/title_shots.gd -- secs=40

var secs := 40.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("secs="):
			secs = float(a.trim_prefix("secs="))
	var game: Node = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	_run.call_deferred(game)


func _run(game: Node) -> void:
	await process_frame
	if game.title == null:
		game._open_title()  # a command-line word makes the game skip its menu
	for i in int(secs * 30.0):
		await process_frame
	quit()
