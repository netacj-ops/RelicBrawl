extends SceneTree
## What each opening costs, first and second time: the call, then the longest script and drawing part of the frames after it.
const WHO: Array[String] = ["knight", "celtic_champion", "shinobi", "medjay"]
var game: Node
var from := 0
var drew := 0
var rows: Array = []
var log_on := false
var last := {}
var seen := {}


func _init() -> void:
	process_frame.connect(func() -> void: from = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void: drew = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void:
		rows.append([(drew - from) / 1000.0, (Time.get_ticks_usec() - drew) / 1000.0])
		if log_on:
			var new: Array = []
			if game.versus != null:
				for f: FramePlayer in game.versus._fighters:
					for b: Sprite2D in [f.body, f.slash, f.back]:
						if b != null and b.visible and b.texture != null:
							var k: String = "%d%d" % [int(nearest_po2(b.texture.get_width()) == b.texture.get_width()), int(nearest_po2(b.texture.get_height()) == b.texture.get_height())]
							if not seen.has(k):
								seen[k] = true
								new.append([k, b.texture.get_size()])
			if not new.is_empty():
				print("SLOW-kind @%d first of kind %s, draw %.1f" % [rows.size() - 1, new, rows[-1][1]])
			var now := {tex = snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.1), nodes = Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
				calls = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), warming = game._warming.size(), versus = game.versus != null, world = game.visible, picker = game.picker != null, busy = game.draw_size.busy, size = root.size}
			if rows[-1][1] > 45.0:
				print("SLOW @%d draw %.1f script %.1f before %s now %s" % [rows.size() - 1, rows[-1][1], rows[-1][0], last, now])
			last = now)
	_run()


func _step(name: String, act: Callable, n := 40) -> void:
	for i in 5:
		await process_frame
	rows.clear()
	var tex: float = Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
	var t: int = Time.get_ticks_usec()
	act.call()
	var ms: float = (Time.get_ticks_usec() - t) / 1000.0
	for i in n:
		await process_frame
	var s: Array = rows.map(func(r: Array) -> float: return r[0])
	var d: Array = rows.map(func(r: Array) -> float: return r[1])
	var mid: Array = d.duplicate()
	mid.sort()
	print("OPEN %-22s call %6.1f  script most %6.1f @%d  draw most %6.1f @%d (usual %.1f)  tex %+.0f MB" % [name, ms, s.max(), s.find(s.max()), d.max(), d.find(d.max()), mid[mid.size() / 2],
			(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) - tex) / 1048576.0])


func _time(name: String, act: Callable) -> void:
	var t: int = Time.get_ticks_usec()
	act.call()
	print("PART %-34s %6.1f" % [name, (Time.get_ticks_usec() - t) / 1000.0])


func _run() -> void:
	if OS.get_environment("OPEN_KID") == "":  # the same openings in fresh games on this one machine, by turns
		for w: String in ["celtic_champion", "chief", "huscarl", "jaguar", "knight", "medjay", "monk", "shinobi"]:
			FramePlayer.pack(w)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://_film/out/stills"))
		for kid: String in []:
			OS.set_environment("OPEN_KID", kid)
			var said: Array = []
			var code: int = OS.execute(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"), "--resolution", "1280x720", "-s", "res://_film/film.gd"], said, true)
			print("KID %s ended %d" % [kid, code])
			for line: String in String(said[0]).split("\n"):
				if line.begins_with("OPEN") or line.begins_with("SLOW") or line.contains("SCRIPT ERROR"):
					print(kid, " ", line)
		await _control()
		quit()
		return
	if OS.get_environment("OPEN_KID") == "notouch":
		Transition.touching = false
	if OS.get_environment("OPEN_KID") == "whole":
		Drawings.from = "user://none_%s_%s"
	Menu.web = true
	Menu.online = true
	Rumble._loaded = true
	Rumble.on = false
	DrawSize._slow = 9.0
	Drawings.in_memory = true
	Ahead.alone = true  # as in the browser
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.picks = PackedStringArray(WHO)
	game._chosen = 4
	game._want = 4
	for i in 400:
		await process_frame
	await _step("title > menu", func() -> void: game.title.start.emit())
	for turn in [""]:
		game._want = 4
		await _step("menu > rules" + turn, func() -> void: game.menu.local.emit())
		await _step("rules > camp" + turn, func() -> void: game.ruler.done.emit())
		await _step("camp > stage" + turn, func() -> void: game.chooser.chosen.emit(PackedStringArray(WHO)))
		await _step("next tile" + turn, func() -> void: game.picker.move(1, 0))
		for i in 200:
			await process_frame
		var id: String = game.picker._ids[game.picker.cursor]
		log_on = true
		await _step("stage > versus" + turn, func() -> void: game.picker.chosen.emit(id), 190)
		log_on = false
	quit()


## One drawing three ways: from his sheet, from the same sheet whole but laid elsewhere in a larger picture, and alone.
func _control() -> void:
	for w: String in ["jaguar", "celtic_champion", "medjay"]:
		Drawings.from = "user://none_%s_%s"
		FramePlayer._cache.erase(w)
		var a := FramePlayer.new(w)
		var m := FramePlayer.new(w)
		Drawings.from = Drawings.FILE
		FramePlayer._cache.erase(w)
		var b := FramePlayer.new(w)
		var layer := CanvasLayer.new()
		layer.layer = 120
		var back := ColorRect.new()
		back.color = Color("6a7f8c")
		back.size = Vector2(960, 540)
		layer.add_child(back)
		root.add_child(layer)
		for p: FramePlayer in [a, m, b]:
			p.set_light(StageView.info("swamp").get("light", {}))
			p.position = Vector2(480, 400)
			layer.add_child(p)
		var names: Array = a.anims.keys()
		var moved := {}
		for zoom: float in [1.0, 1.3333, 1.7, 2.0]:
			var out := {moved = [0, 0, 0, 0], alone = [0, 0, 0, 0]}  # pictures that differ, px at most, px that are no neighbour's colour, by how much those
			for i in 24:
				var anim: String = names[i * names.size() / 24]
				var got: Array = []
				for p: FramePlayer in [a, m, b]:
					for q: FramePlayer in [a, m, b]:
						q.visible = q == p
					p.scale = Vector2(zoom, zoom)
					p.play(anim, int(p.anims[anim].len) / 2)
					if p == m:
						for sp: Sprite2D in [m.body, m.slash, m.back]:
							if sp != null and sp.visible and sp.texture != null:
								if not moved.has(sp.texture):
									var one: Image = sp.texture.get_image()
									one.convert(Image.FORMAT_RGBA8)
									var wide := Image.create_empty(one.get_width() + 41, one.get_height() + 29, false, Image.FORMAT_RGBA8)
									wide.blit_rect(one, Rect2i(Vector2i.ZERO, one.get_size()), Vector2i(41, 29))
									moved[sp.texture] = ImageTexture.create_from_image(wide)
								sp.texture = moved[sp.texture]
								sp.region_rect.position += Vector2(41, 29)
								if sp == m.body and sp.material is ShaderMaterial:
									(sp.material as ShaderMaterial).set_shader_parameter("ground", sp.region_rect.position - sp.offset)
					await RenderingServer.frame_post_draw
					await RenderingServer.frame_post_draw
					var im: Image = root.get_texture().get_image()
					im.convert(Image.FORMAT_RGB8)
					got.append(im.get_data())
				var wd: int = root.get_texture().get_width()
				for n in 2:
					var o: Array = out[["moved", "alone"][n]]
					var x: PackedByteArray = got[0]
					var y: PackedByteArray = got[n + 1]
					if x == y:
						continue
					o[0] += 1
					var px := 0
					for j in range(0, x.size(), 3):
						if x[j] != y[j] or x[j + 1] != y[j + 1] or x[j + 2] != y[j + 2]:
							px += 1
							var least := 255
							for dy in [-1, 0, 1]:
								for dx in [-1, 0, 1]:
									var k: int = j + (dy * wd + dx) * 3
									if k >= 0 and k + 2 < x.size():
										least = mini(least, maxi(absi(x[k] - y[j]), maxi(absi(x[k + 1] - y[j + 1]), absi(x[k + 2] - y[j + 2]))))
							if least > 0:
								o[2] += 1
								o[3] = maxi(o[3], least)
					o[1] = maxi(o[1], px)
			print("CONTROL %s zoom %.2f, of 24 [differ, px at most, px of no neighbour's colour, those by]: the sheet moved %s, alone %s" % [w, zoom, out.moved, out.alone])
		layer.queue_free()
