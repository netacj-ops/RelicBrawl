extends SceneTree
## Stills: the results of a ranked fight with a title and a card won, and the menu with its gold point.

func _init() -> void:
	_run()


func _still(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % name)


func _run() -> void:
	var game: Node = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	for k in 200: await process_frame
	Records.entry("P1", true)
	Records.data["feats"] = ["play_1", "play_10", "card_causeway"]
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = KEY_ENTER
		e.keycode = KEY_ENTER
		e.pressed = down
		Input.parse_input_event(e)
		await process_frame
	for k in 240: await process_frame
	for m in game.find_children("*", "", true, false):
		if m is Menu:
			m._news()
	for k in 30: await process_frame
	await _still("menu")
	var sim := Sim.new(2, 1, 3, null, null, PackedStringArray(["knight", "ronin"]))
	sim.fighters[1].lives = 0
	sim.fighters[1].state = Fighter.State.OUT
	sim.fighters[1].out_frame = 500
	var card := Profile.card("P1", "knight")
	for rated: bool in [true, false]:
		Records.gained = PackedStringArray(["play_1", "play_10", "win_1", "win_10", "card_triumph", "wins_1000"] if rated else ["play_1", "card_causeway"])
		ResultsScreen.notes = PackedStringArray()
		var colours: Array[Color] = [Color("c8452f"), Color("3f73b8")]
		var res := ResultsScreen.new(sim, colours, 3, rated, PackedStringArray(["ACE", "TEMUR"]), [false, false] as Array[bool], [], {"rated": rated, "stage": "fjord", "frames": 4000, "cards": [[card, "ACE"], [card, "TEMUR"]]})
		res.layer = 90
		game.add_child(res)
		if rated:
			var line := RatingLine.new("ranked", "ACE", "TEMUR", 1290, 1300)
			res.add_child(line)
			line.take({"won": 1, "points": 16, "from": 1290, "now": 1306, "foe_from": 1300, "foe_now": 1284})
			while not line.rests(): await process_frame
			res.tell_won()
		var won: Rarity.Won = null
		var seen := -1
		for k in 420:
			await process_frame
			for c in res.find_children("*", "", true, false):
				if c is Rarity.Won:
					won = c
			if won != null and won._k != seen and won._k >= 0 and won._t > won.lands() + 0.35:
				seen = won._k
				await _still("%s_%d" % ["rated" if rated else "plain", seen])
		res.queue_free()
		await process_frame
	quit()
