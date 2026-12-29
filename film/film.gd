extends SceneTree
# Stills of "invite online" at the fire. No film is wanted.
const OUT := "res://_film/out/stills"
var game: Node2D
var hub: Dictionary
var guests: Array[NetGame] = []
func _init() -> void:
	_run()
func go(n: int) -> void:
	for k in n:
		LoopbackTransport.step(hub)
		for g in guests:
			if g.over == "":
				g.tick(InputFrame.NEUTRAL)
		await process_frame
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT.path_join(name + ".png"))
func pick(p: int, id: String) -> void:
	var c: FighterSelect = game.chooser
	c.hold(p, c._tile(c._ids.find(id)).get_center())
	c.drop(p)
func _run() -> void:
	Rumble._loaded = true
	Rumble.on = false
	DirAccess.make_dir_recursive_absolute(OUT)
	hub = LoopbackTransport.hub(5, 2, 1, 0)
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	game.invites = true
	await go(3)
	game._close_menu()
	InputReader.seats[0] = 71
	InputReader.seats[1] = 72
	game._pick_fighters(game._pick_stage)
	await go(200)
	await shot("1_fire")
	pick(1, "chief")
	game._open_camp(LoopbackTransport.new(hub, 0))
	await go(120)
	await shot("2_room_open")
	for s in [1, 2]:
		var g := NetGame.new(Tuning.from_file(), Moves.from_file(), LoopbackTransport.new(hub, s), Bot.think.bind(Bot.Mode.FIGHT))
		g.fighter = ["huscarl", "monk"][s - 1]
		g.player_name = ["Cy", ""][s - 1]
		guests.append(g)
		await go(150)
		await shot("%d_%d_online" % [2 + s, s])
	pick(0, "knight")
	await go(60)
	await shot("5_ready")
	game.chooser.back.emit()
	await go(20)
	await shot("6_leave_asked")
	game.chooser.confirm()
	await go(60)
	game.picker.chosen.emit(game.stage_id)
	await go(500)
	await shot("7_fight")
	guests[1].leave()
	await go(260)
	await shot("8_one_left")
	quit()
