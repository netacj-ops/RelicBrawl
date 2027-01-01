extends SceneTree
## Stills: the online page, the wait, and somebody found.
func _init() -> void:
	_run()

func _still(name: String) -> void:
	for k in 90:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % name)

func _run() -> void:
	load("res://view/looking.gd").connects = false
	load("res://view/menu.gd").online = true
	load("res://view/menu.gd").web = true
	var game: Node = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	root.size = Vector2i(1920, 1080)
	for k in 10:
		await process_frame
	game._open_menu("Random match")
	await _still("online")
	game._look_for()
	await _still("wait")
	game.looking._since -= 61000
	await _still("nobody")
	var t: GDScript = load("res://net/loopback_transport.gd")
	var hub: Dictionary = t.hub(5, 0, 0, 0)
	game.looking.join(t.new(hub, 0))
	var other = load("res://net/net_game.gd").new(load("res://core/tuning.gd").from_file(), load("res://core/moves.gd").from_file(), t.new(hub, 1), func(_s, _p): return 0)
	other.stranger = true
	other.fighter = "ronin"
	other.player_name = "STORM"
	physics_frame.connect(func() -> void:
		t.step(hub)
		other.tick(load("res://core/input_frame.gd").NEUTRAL))
	await _still("found")
	quit()
