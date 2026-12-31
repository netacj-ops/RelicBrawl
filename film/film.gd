extends SceneTree
## The online results of a host, and his stage select.
var game: Node
var hub
var guest

func _init() -> void:
	_run()

func _step(n: int, until := Callable()) -> void:
	for t in n:
		await physics_frame
		LoopbackTransport.step(hub)
		guest.tick(InputFrame.pack(0, 127, 0) if guest.session != null and not guest.session.decided() else InputFrame.NEUTRAL)
		if until.is_valid() and until.call():
			return

func _shot(word: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://_film/out/stills/" + word + ".png")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://_film/out/stills"))
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	await process_frame
	hub = LoopbackTransport.hub(5, 0, 0, 0)
	game._go_online("", LoopbackTransport.new(hub, 0))
	game.net.lives = 1
	guest = NetGame.new(Tuning.from_file(), Moves.from_file(), LoopbackTransport.new(hub, 1), Bot.think.bind(Bot.Mode.FIGHT))
	await _step(1800, game.net.can_start)
	game._confirm()
	await _step(2400, func() -> bool: return game.results != null)
	print("RESULTS ", game.results != null)
	if game.results == null:
		quit()
		return
	await _step(240)
	await _shot("1_results")
	game.results._maps.grab_focus()
	await _step(10)
	await _shot("2_results_button")
	game.results.maps.emit()
	await _step(20)
	guest.confirm()
	await _step(60)
	await _shot("3_picker")
	print("GUEST ", guest.choice_line())
	quit()
