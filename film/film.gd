extends SceneTree
## The Decisive Victory of three losers, to compare.

func _init() -> void:
	_run()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	await process_frame
	for who: String in ["knight", "chief", "pirate"]:
		Decisive.force = true
		var sim := Sim.new(2, 5, 2, Tuning.new(), null, PackedStringArray(["knight", who]), "")
		sim.fighters[0].lives = 1
		sim.fighters[1].lives = 0
		var fx := Effects.new()
		root.add_child(fx)
		fx.names = PackedStringArray(["knight", who])
		while Decisive.warm_next(who):
			await process_frame
		var show := Decisive.new()
		show.fx = fx
		root.add_child(show)
		var e := {type = "ko", player = 1, target = 1, x = 240 * 256, y = 0, lives = 0, line = Sim.Line.TOP, dx = 0, dy = -100, attacker = 0, f = sim.frame}
		show.step([e] as Array[Dictionary], sim)
		print("PLAYS ", who, " ", show.plays())
		var camera := FightCamera.new()
		var from: int = sim.frame
		for k in Decisive.LONG:
			sim.frame = from + k
			show.step([] as Array[Dictionary], sim)
			show.frame(camera, sim)
			show.place(sim)
			await process_frame
			if k in [60, 80, 94, 95, 100, 130, 150, 230]:
				root.get_texture().get_image().save_png("res://_film/out/stills/%s_%d.png" % [who, k])
		show.queue_free()
		fx.queue_free()
		await process_frame
	quit()
