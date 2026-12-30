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
		for zoom: float in [1.0, 1.3333, 1.7, 2.0]:
			for at2: Vector2 in [Vector2(480, 400), Vector2(480.137, 400.211)]:
				var off := 0
				var bad := 0
				var most_px := 0
				for i in 30:
					var anim: String = names[i * names.size() / 30]
					var got: Array = []
					for p: FramePlayer in [a, b]:
						a.visible = p == a
						b.visible = p == b
						p.scale = Vector2(zoom, zoom)
						p.position = at2
						p.play(anim, int(a.anims[anim].len) / 2)
						await RenderingServer.frame_post_draw
						await RenderingServer.frame_post_draw
						var im: Image = root.get_texture().get_image()
						im.convert(Image.FORMAT_RGB8)
						got.append(im.get_data())
					if got[0] != got[1]:
						bad += 1
						var px := 0
						for j in range(0, got[0].size(), 3):
							var d: int = maxi(absi(got[0][j] - got[1][j]), maxi(absi(got[0][j + 1] - got[1][j + 1]), absi(got[0][j + 2] - got[1][j + 2])))
							px += int(d > 0)
							off = maxi(off, d)
						most_px = maxi(most_px, px)
				print("TIE %s zoom %.2f at %s: %d of 30 differ, %d px at most, by %d" % [w, zoom, at2, bad, most_px, off])
		layer.queue_free()
	quit()
