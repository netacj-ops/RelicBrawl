extends SceneTree
## One CPU match on Harlech, its liveliest 12 seconds: camera and mist as they were, then as they are now.
const Was := preload("res://_film/was.gd")
const MAP := "harlech"
const WHO: Array = ["knight", "medjay"]
const LONG := 720
var game: Node


func _initialize() -> void:
	DrawSize._slow = 9.0
	FighterSelect.levels.fill(9)
	_run()


func _bots(sim: Sim) -> PackedInt32Array:
	var inputs := PackedInt32Array()
	for i in WHO.size():
		inputs.append(Bot.think(sim, i, Bot.Mode.FIGHT))
	return inputs


func _sim() -> Sim:
	return Sim.new(WHO.size(), 6, 3, Tuning.new(), null, PackedStringArray(WHO), MAP)


func _window() -> int:
	var sim := _sim()
	var cam := Was.new()
	cam.span = StageView.span(MAP)
	cam.reset(sim)
	var sums := PackedFloat32Array([0.0])
	var was: Rect2 = cam.view
	for k in 5400:
		sim.step(_bots(sim))
		if sim.winner() != -1 or sim.finish_left > 0:
			break
		cam.follow(sim)
		sums.append(sums[-1] + cam.view.get_center().distance_to(was.get_center()) + absf(cam.view.size.x - was.size.x))
		was = cam.view
	var best := 300
	for k in range(300, sums.size() - LONG - 60):
		if sums[k + LONG] - sums[k] > sums[best + LONG] - sums[best]:
			best = k
	print("WINDOW from %d of %d, path %.0f" % [best, sums.size(), sums[best + LONG] - sums[best]])
	return best


func _run() -> void:
	await process_frame
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	for i in 90:
		await process_frame
	game._close_menu()
	var from: int = _window()
	for name: String in ["was", "now"]:
		var cam: FightCamera = Was.new() if name == "was" else FightCamera.new()
		game.camera = cam
		game.ko_show.camera = cam
		cam.show = game.finisher
		game.count = WHO.size()
		for i in WHO.size():
			game.picks[i] = WHO[i]
		game._set_stage(MAP)
		game._restart()
		if name == "was":  # the mist as it was: sky bank, low bank
			var n := 0
			for l: StageView.Layer in game.stage.get_children():
				if l.tex.resource_path.ends_with("/mist.png"):
					l.parallax = [0.25, 0.4][n]
					l.push = [-1.8, -1.6][n]
					n += 1
			print("OLD MIST banks ", n)
		game.sim = _sim()
		game._reset_view()
		while game.sim.frame < from:
			game.sim.step(_bots(game.sim))
			game._after_step()
		await process_frame
		print("MARK %s movie %d sim %d" % [name, Engine.get_frames_drawn(), game.sim.frame])
		while game.sim.frame < from + LONG:
			await process_frame
		print("END %s movie %d checksum %d" % [name, Engine.get_frames_drawn(), game.sim.checksum()])
	print("ALL DONE")
	quit()
