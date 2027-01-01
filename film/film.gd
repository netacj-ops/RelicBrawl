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
			if k in [100, 165, 185, 195, 210, 220, 230, 240, 255, 270, 400]:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://_film/out/stills/%s_%03d.png" % [take.kind, k])
		results.free()
	var page := CanvasLayer.new()
	page.layer = 60
	root.add_child(page)
	var at := 0
	for mmr: int in [900, 1306, 1820, 2100]:
		for room: Vector2 in [Vector2(404, 98), Vector2(404, 48)]:
			var card := PlayerCard.new({"card": "camp", "title": "", "fighter": "huscarl", "alt": 0, "wins": 12, "kos": 30, "mmr": mmr}, "TEMUR", room, Color("6f9bff"))
			card.position = Vector2(40.0 if room.y > 50.0 else 500.0, 20.0 + at * 125.0)
			page.add_child(card)
		at += 1
	for king: int in [1790, 1990]:
		var line := RatingLine.new("ranked", "ACE", "TEMUR", king, king)
		line.position = Vector2(440, -210 + 150 * int(king > 1800))
		page.add_child(line)
	for n in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://_film/out/stills/cards.png")
	quit()
