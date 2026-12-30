extends SceneTree
## Every fighter lit by his form on the screen: from whole sheets against his drawings one by one, and stills of both.
func _init() -> void:
	_run()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://_film/out/stills"))
	var light: Dictionary = StageView.info("swamp").get("light", {})
	for w: String in ["jaguar", "celtic_champion", "medjay", "chief", "knight", "huscarl", "monk", "shinobi"]:
		Drawings.from = "user://%s_%s.drawings"
		FramePlayer._cache.erase(w)
		var a := FramePlayer.new(w)
		FramePlayer.pack(w)
		FramePlayer._cache.erase(w)
		var b := FramePlayer.new(w)
		var layer := CanvasLayer.new()
		layer.layer = 120
		var back := ColorRect.new()
		back.color = Color("6a7f8c")
		back.size = Vector2(960, 540)
		layer.add_child(back)
		root.add_child(layer)
		for p: FramePlayer in [a, b]:
			p.set_light(light)
			p.scale = Vector2(1.7, 1.7)
			layer.add_child(p)
		var names: Array = a.anims.keys()
		var px := 0
		var far := 0
		var lit := 0
		for i in 20:
			var anim: String = names[i * names.size() / 20]
			var got: Array = []
			for p: FramePlayer in [a, b]:
				a.visible = p == a
				b.visible = p == b
				p.position = Vector2(480, 400)
				p.play(anim, int(a.anims[anim].len) / 2)
				lit += int((p.body.material as ShaderMaterial).get_shader_parameter("form_size") != Vector2.ZERO)
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				got.append(root.get_texture().get_image())
				(got[-1] as Image).convert(Image.FORMAT_RGB8)
			var x: PackedByteArray = got[0].get_data()
			var y: PackedByteArray = got[1].get_data()
			var n := 0
			for j in range(0, x.size(), 3):
				var d: int = maxi(absi(x[j] - y[j]), maxi(absi(x[j + 1] - y[j + 1]), absi(x[j + 2] - y[j + 2])))
				n += int(d > 0)
				far += int(d > 8)
			px = maxi(px, n)
			if i == 7:
				var size: Vector2i = got[0].get_size()
				var part := Rect2i(size.x / 4, 0, size.x / 2, size.y)
				var two := Image.create_empty(part.size.x * 2, size.y, false, Image.FORMAT_RGB8)
				two.blit_rect(got[0], part, Vector2i.ZERO)
				two.blit_rect(got[1], part, Vector2i(part.size.x, 0))
				two.save_png("res://_film/out/stills/%s.png" % w)
		print("LIT %s: 20 pictures, %d of 40 with a light picture; %d px differ at most; in all 20 together %d px by more than 8 of 255" % [w, lit, px, far])
		layer.queue_free()
	quit()
