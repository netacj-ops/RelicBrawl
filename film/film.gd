extends SceneTree
# every map with its thin layers drawn whole and by their filled parts: same picture? and what each costs
func _init() -> void:
	_run()
func _run() -> void:
	var pixels := ShaderMaterial.new()
	pixels.shader = load("res://view/sharp_pixels.gdshader")
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for id in StageView.IDS:
		var view := StageView.new()
		view.material = pixels
		view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		root.add_child(view)
		view.show_stage(id)
		var parts := {}
		for c in view.get_children():
			parts[c] = c.filled
		var worst := 0
		var off := 0
		for n in 6:
			var zoom: float = [1.0, 1.0, 1.37, 0.873, 1.6, 0.93][n]
			view.scale = Vector2(zoom, zoom)
			view.position = Vector2(-13.3 * n, -7.7 * n)
			view.at_frame([0, 1234, 260, 777, 5005, 290][n])
			var shots: Array[Image] = []
			for whole in [true, false]:
				for c in parts:
					c.filled = [] if whole else parts[c]
					c._parts = null
					c.queue_redraw()
				await process_frame
				await process_frame
				await RenderingServer.frame_post_draw
				shots.append(root.get_texture().get_image())
			var a := shots[0].get_data()
			var b := shots[1].get_data()
			for k in a.size():
				if a[k] != b[k]:
					off += 1
					worst = maxi(worst, absi(a[k] - b[k]))
		view.scale = Vector2(1.0, 1.0)
		view.position = Vector2.ZERO
		var ms := []
		for whole in [true, false]:
			for c in parts:
				c.filled = [] if whole else parts[c]
				c._parts = null
				c.queue_redraw()
			var sum := 0.0
			for t in 60:
				view.at_frame(260 + t)
				await process_frame
				if t >= 10:
					sum += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid())
			ms.append(sum / 50.0)
		print("SPARSE %-16s layers %d different bytes %d worst %d | draw %.2f -> %.2f ms" % [id, parts.values().filter(func(m: Variant) -> bool: return not m.is_empty()).size(), off, worst, ms[0], ms[1]])
		view.free()
	quit()
