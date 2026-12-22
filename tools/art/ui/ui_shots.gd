extends SceneTree
## Screenshots of every Tempest screen, from the real game (not headless: it needs a renderer).
##   godot --path . -s res://tools/art/ui/ui_shots.gd -- out=C:/some/folder
## title, menu, controls, rules, fighter select, stage select, fight (HUD), pause, lobby banner, winner.

var out := "user://ui_shots"
var game: Node2D


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(out)
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	_run.call_deferred()


func _shot(name: String, frames := 45) -> void:  # past the screen transition (0.42 s)
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))


func _run() -> void:
	await process_frame
	if game.title == null:
		game._open_title()  # out= is a command-line word, so the game skipped its menu
	await _shot("1_title", 90)
	game.title.start.emit()
	await _shot("2_menu")
	game.menu.controls.emit()
	await _shot("3_controls")
	game._open_menu()
	RulesScreen.path = ""  # the player's saved rules stay as they are
	game.menu.local.emit()
	await _shot("4_rules")
	game.ruler.done.emit()
	await _shot("4_fighter_select")
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	await _shot("5_stage_select")
	game.picker.chosen.emit("colosseum")
	await _shot("6_fight", 120)
	game._open_pause()
	await _shot("7_pause")
	game._close_menu()
	game.hud.banner = "ROOM  K7QX2\nWaiting for a friend to join..."
	await _shot("8_lobby")
	game.hud.banner = ""
	game.sim.fighters[1].lives = 0
	game.sim.fighters[1].state = Fighter.State.OUT
	await _shot("9_winner", 420)  # the results open a second after the last KO, then reveal
	quit()
