extends SceneTree
## The line of the ratings on the game's own results: a ranked win with a rank crossed, then an Honor Duel lost.

func _init() -> void:
	_run()


func _run() -> void:
	var game: Node = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	for k in 5:
		await process_frame
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	game._close_menu()
	game.count = 2
	game.picks[0] = "huscarl"
	game.picks[1] = "monk"
	game._restart()
	game.process_mode = Node.PROCESS_MODE_DISABLED
	for take: Dictionary in [{"kind": "ranked", "won": 1, "points": 16, "from": 1290, "now": 1306, "foe_from": 1297, "foe_now": 1281, "stage": "fjord"},
			{"kind": "duel", "won": 0, "points": 103, "from": 1240, "now": 1137, "foe_from": 1229, "foe_now": 1332, "stage": "colosseum"}]:
		game.sim.fighters[0].lives = 3 * take.won
		game.sim.fighters[1].lives = 3 - 3 * take.won
		ResultsScreen.more = [["Ranked rematch", func() -> void: pass]]
		var results := ResultsScreen.new(game.sim, [game.PLAYER_COLOURS[0], game.PLAYER_COLOURS[1]] as Array[Color], 3, true, PackedStringArray(["ACE", "TEMUR"]), [false, false] as Array[bool], [], {"stage": take.stage, "frames": 5400, "rated": true})
		results.layer = 60
		root.add_child(results)
		var line := RatingLine.new(take.kind, "ACE", "TEMUR", take.from, take.foe_from)
		results.add_child(line)
		for k in 420:
			await process_frame
			if k == 70:
				line.take(take)
			if k in [60, 100, 130, 150, 165, 180, 190, 200, 215, 250, 280, 400]:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://_film/out/stills/%s_%03d.png" % [take.kind, k])
		results.free()
	quit()
