extends SceneTree
## Whole sheets against drawings one by one: the same pixels? memory, loading and frame times of a fight.
const MEN: Array[String] = ["jaguar", "celtic_champion", "medjay", "chief"]
var from := 0
var spent := 0.0
var game: Node


func _init() -> void:
	process_frame.connect(func() -> void: from = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void: spent = (Time.get_ticks_usec() - from) / 1000.0)
	_run()


func _mb() -> float:
	return Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0


func _fight(name: String) -> void:
	FramePlayer._cache.clear()
	game._ahead.clear()
	for f: FramePlayer in game.frames:
		f.warrior = ""  # made anew by the fight
		f.anims = {}
	for i in 4:
		await process_frame
	var before: float = _mb()
	var t: int = Time.get_ticks_usec()
	for w in MEN:
		FramePlayer.warm(w)
		FramePlayer.new(w).free()
	print("ONE %s: read in %.0f ms, %+.0f MB" % [name, (Time.get_ticks_usec() - t) / 1000.0, _mb() - before])
	game.picks = PackedStringArray(MEN)
	game._want = 4
	game.seed_value = 5
	game._seed_given = true
	game._close_menu()
	game._set_stage("temple")
	game._restart()
	game.cpu_args.assign([0, 1, 2, 3])
	game.sim.start_left = 0
	Transition.fresh.clear()
	var times: Array = []
	var draws: Array = []
	var most := 0.0
	for i in 1500:
		await process_frame
		await RenderingServer.frame_post_draw
		times.append(spent)
		most = maxf(most, _mb())
	var worst: Array = times.duplicate()
	worst.sort()
	print("ONE %s: 1500 frames, script usual %.2f, 99 of 100 under %.2f, worst %.1f %.1f %.1f ms, textures most %.0f MB" % [name, worst[750], worst[1485], worst[-1], worst[-2], worst[-3], most])


func _run() -> void:
	Rumble._loaded = true
	Rumble.on = false
	DrawSize._slow = 9.0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://_film/out/stills"))
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	for i in 30:
		await process_frame
	game.title.start.emit()
	for i in 60:
		await process_frame
	await _fight("whole")
	for w in MEN:
		var t: int = Time.get_ticks_usec()
		FramePlayer.pack(w)
		print("ONE packed %s in %.1f s: %.1f MB" % [w, (Time.get_ticks_usec() - t) / 1000000.0, FileAccess.open(Drawings.FILE % [w, w], FileAccess.READ).get_length() / 1048576.0])
	await _fight("one by one")
	game._open_menu()
	var whole := {}
	var at := Drawings.from
	Drawings.from = "user://none_%s_%s"
	FramePlayer._cache.clear()
	for w in MEN:
		whole[w] = FramePlayer.new(w)
	FramePlayer._cache.clear()
	Drawings.from = at
	for w in MEN:  # each drawing's cost, and its picture against the sheet's, lit as in a fight
		var a: FramePlayer = whole[w]
		FramePlayer._cache.erase(w)
		var b := FramePlayer.new(w)
		var most := 0.0
		var all := 0.0
		var n := 0
		for sheet: String in b._drawings._where:
			var k: PackedStringArray = sheet.split("|")
			var t: int = Time.get_ticks_usec()
			b._drawings.picture(k[0], Rect2i(int(k[1]), int(k[2]), int(k[3]), int(k[4])))
			var ms: float = (Time.get_ticks_usec() - t) / 1000.0
			all += ms
			most = maxf(most, ms)
			n += 1
		print("ONE %s: %d drawings, %.2f ms each, the dearest %.1f" % [w, n, all / n, most])
		var layer := CanvasLayer.new()
		layer.layer = 120
		var back := ColorRect.new()
		back.color = Color("6a7f8c")
		back.size = Vector2(960, 540)
		layer.add_child(back)
		root.add_child(layer)
		for p: FramePlayer in [a, b]:
			p.set_light(StageView.info("swamp").get("light", {}))
			p.scale = Vector2(1.7, 1.7)
			layer.add_child(p)
		var names: Array = a.anims.keys()
		var off := 0
		var bad := 0
		var bled := 0
		var kept := false
		for i in 60:
			var anim: String = names[i * names.size() / 60]
			var t: int = int(a.anims[anim].len) / 2
			var got: Array = []
			for p: FramePlayer in [a, b, b]:
				a.visible = p == a
				b.visible = p == b
				p.position = Vector2(480, 400)
				p.play(anim, t)
				if got.size() == 2:  # the same drawing with what lies round it on the sheet, neighbours and all
					for pair: Array in [[a.body, b.body], [a.slash, b.slash], [a.back, b.back]]:
						if pair[0] != null and pair[0].visible and pair[0].texture != null:
							var r := Rect2i(pair[0].region_rect).grow(Drawings.EDGE)
							var one := Image.create_empty(r.size.x, r.size.y, false, Image.FORMAT_RGBA8)
							var sheet: Image = pair[0].texture.get_image()
							sheet.convert(Image.FORMAT_RGBA8)
							var inside: Rect2i = r.intersection(Rect2i(Vector2i.ZERO, sheet.get_size()))
							one.blit_rect(sheet, inside, inside.position - r.position)
							pair[1].texture = ImageTexture.create_from_image(one)
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				got.append(root.get_texture().get_image())
			var x: PackedByteArray = got[0].get_data()
			var y: PackedByteArray = got[1].get_data()
			bled += int(x != got[2].get_data())
			if x != y:
				bad += 1
				for j in x.size():
					off = maxi(off, absi(x[j] - y[j]))
			if x != y and not kept:
				kept = true
				var two := Image.create_empty(got[0].get_width(), got[0].get_height(), false, got[0].get_format())
				var half := Vector2i(got[0].get_width() / 2, got[0].get_height())
				two.blit_rect(got[0], Rect2i(Vector2i(half.x / 2, 0), half), Vector2i.ZERO)
				two.blit_rect(got[1], Rect2i(Vector2i(half.x / 2, 0), half), Vector2i(half.x, 0))
				two.save_png("res://_film/out/stills/%s.png" % w)
		print("ONE %s: 60 pictures on the screen, %d differ, by %d of 255 at most; with the sheet's neighbours round them %d differ" % [w, bad, off, bled])
		layer.queue_free()
	quit()
