extends Node


func _ready() -> void:
	var dir := ProjectSettings.globalize_path("res://_film/out/stills/")
	DirAccess.make_dir_recursive_absolute(dir)
	ResultsScreen.more = [["Save replay", func() -> void: pass]]
	for who: String in ["knight", "celtic_champion", "jaguar"]:
		var sim := Sim.new(4, 1, 3, null, null, PackedStringArray([who, "shinobi", "medjay", "monk"]))
		for i in [1, 2, 3]:
			sim.fighters[i].lives = 0
			sim.fighters[i].out_frame = 100 * i
		var screen := ResultsScreen.new(sim, [Color.RED, Color.BLUE, Color.GREEN, Color.YELLOW] as Array[Color], 3, false, PackedStringArray(), [] as Array[bool], [], {"stage": "colosseum", "frames": 6600})
		add_child(screen)
		for n in 90:
			await get_tree().process_frame
		var f: FramePlayer = screen._figure
		var a: Dictionary = f.anims.victory
		var best := 0
		for i in a.rects.size():
			if a.rects[i][6] < a.rects[best][6]:
				best = i
		var fit := [f.position, f.scale]
		for shot: Array in [["after", best, false], ["before", best, true], ["rest", a.at.size() - 1, false]]:
			f.position = Vector2(f.position.x, 471.0) if shot[2] else fit[0]
			f.scale = Vector2(-2.0, 2.0) / f.body.scale.x if shot[2] else fit[1]
			for n in 4:
				screen._t = ResultsScreen.FADE + (float(a.at[shot[1]]) + 0.5) / 60.0
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(dir + "%s_%s.png" % [who, shot[0]])
			printerr("MARK still %s %s" % [who, shot[0]])
		screen.queue_free()
		await get_tree().process_frame
	printerr("MARK all stills saved")
	for n in 120:
		await get_tree().process_frame
	printerr("MARK quit")
	get_tree().quit()
