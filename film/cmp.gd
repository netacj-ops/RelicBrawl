extends "res://tools/art/ui/record_duel.gd"
# For run.sh, on GitHub: as pictures, the same tick of the real match (left) and of the title (right) for each new thing on show.
var _shots := 0


func _run() -> void:
	Rumble._loaded = true
	Rumble.on = false
	await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	DirAccess.make_dir_recursive_absolute("res://_film/cmp")
	FighterSelect.levels.fill(LEVEL)
	for pair: String in TitleScreen.PAIRS:
		await _compare(pair)
	quit()


func _compare(pair: String) -> void:
	var got: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TitleScreen.DIR + pair + ".json"))
	var duel := TitleScreen.Duel.new()
	duel.read(TitleScreen.DIR + pair)
	duel.turn(TitleScreen.DIR + pair)
	duel.z_index = 4000
	duel.visible = false
	game.add_child(duel)
	_start(pair.replace("_", ","), int(got["match"].seed))
	for k in int(got["match"].from):
		_step()
	var seen := {}
	for n in got.ticks.size():
		_step()
		var words: Array = []
		for i in 2:
			var f: Fighter = game.sim.fighters[i]
			if f.state == S.SPECIAL and f.move >= 0 and f.move < f._moves.names.size():
				words.append("%d %s %d" % [i, f._moves.names[f.move], f.state_frame / 20])
		for e: Dictionary in game.effects._fx:
			words.append(str(e.get("sheet", e.kind)))
		words.append_array(got.ticks[n][2].keys())
		for p: Array in got.ticks[n][0]:
			if p.size() > 7:
				words.append("kind %d" % p[7])
		var fresh := words.filter(func(w: String) -> bool: return not seen.has(w))
		if fresh.is_empty() or seen.size() >= 60:
			continue
		for w: String in fresh:
			seen[w] = true
		await _shot(duel, n)
		print("CMP %d: %s tick %d %s" % [_shots, pair, n, fresh])
		_shots += 1
	duel.queue_free()


func _shot(duel: Node2D, n: int) -> void:
	game.hud.visible = false
	game.scale = Vector2.ONE
	game.position = Vector2.ZERO
	game.stage.look(Rect2(0, 0, 960, 540))
	game.stage.modulate = Color.WHITE
	var out := Image.create(1920, 540, false, Image.FORMAT_RGB8)
	var hidden: Array = []
	for k in 2:
		if k == 1:
			for c: Node in game.get_children():
				if c is CanvasItem and c.visible and (c is FramePlayer or c is FighterProps or c == game.over or c == game.effects):
					c.visible = false
					hidden.append(c)
			duel.show_tick(n)
		duel.visible = k == 1
		game.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(960, 540, Image.INTERPOLATE_NEAREST)
		out.blit_rect(im, Rect2i(0, 0, 960, 540), Vector2i(960 * k, 0))
	for c: CanvasItem in hidden:
		c.visible = true
	duel.visible = false
	out.save_jpg("res://_film/cmp/%05d.jpg" % _shots, 0.92)
