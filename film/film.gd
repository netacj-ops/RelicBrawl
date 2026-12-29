extends SceneTree
# the whole time to draw a map and have the picture, thin layers whole against by their filled parts
func _init() -> void:
	_run()
func _run() -> void:
	var pixels := ShaderMaterial.new()
	pixels.shader = load("res://view/sharp_pixels.gdshader")
	for id in StageView.IDS:
		var view := StageView.new()
		view.material = pixels
		view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		view.scale = Vector2(1.1, 1.1)
		root.add_child(view)
		view.show_stage(id)
		var parts := {}
		for c in view.get_children():
			parts[c] = c.filled
		await process_frame
		var ms := {true: [], false: []}
		for turn in 6:
			for whole: bool in [true, false]:
				for c in parts:
					c.filled = [] if whole else parts[c]
					c._parts = null
					c.queue_redraw()
				await process_frame
				for t in 12:
					view.at_frame(260 + t)  # in a gust: every layer shows
					await process_frame
					var from := Time.get_ticks_usec()
					RenderingServer.force_draw(false)
					root.get_texture().get_image()
					if t >= 2:
						ms[whole].append((Time.get_ticks_usec() - from) / 1000.0)
		ms[true].sort()
		ms[false].sort()
		print("PAINT %-16s %.2f -> %.2f ms" % [id, ms[true][30], ms[false][30]])
		view.free()
	quit()
