extends SceneTree
## Stills only: his eight colours at fight size on a light and a dark map, clean and hurt; the results won and lost; the Decisive Victory on him.
const S := Fighter.SUB
var game: Node

func _init() -> void:
	_run()

func _snap(name: String) -> void:
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % name)

func _start(count: int, who: Array, alts: Array) -> Sim:
	game._seed_given = true
	game.seed_value = 3
	game.count = count
	for i in count:
		game.picks[i] = who[i]
	FighterSelect.alts.fill(-1)
	for i in alts.size():
		FighterSelect.alts[i] = alts[i]
	game._restart()
	game.sim.start_left = 0
	return game.sim

func _run() -> void:
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	for k in 3:
		await process_frame
	game._close_menu()
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	DrawSize.held = true
	DrawSize.low = false
	for map: String in ["montsaintmichel", "quay"]:
		game._set_stage(map)
		for half in 2:  # four at a time, or nobody is as large as in a fight
			var sim := _start(4, ["pirate", "pirate", "pirate", "pirate"], range(half * 4, half * 4 + 4))
			var mid: int = (sim.stage.floor_left + sim.stage.floor_right) / 2
			for i in 4:
				var f: Fighter = sim.fighters[i]
				f.spawn(0, 0)
				f.x = mid + (i * 2 - 3) * 38 * S
				f.y = sim.stage.floor_y
				f.ground = 0
				f.state = Fighter.State.IDLE
				f.facing = 1
			game.camera.reset(sim)
			for k in 50:
				await process_frame
			_snap("dye_%s_%d" % [map, half])
			for i in 4:
				sim.fighters[i].percent = [40000, 80000, 120000, 190000][i]
			for k in 20:
				await process_frame
			_snap("hurt_%s_%d" % [map, half])
	game._set_stage("montsaintmichel")
	for won in 2:
		var sim := _start(2, ["pirate", "knight"], [3, 0])
		for k in 5:
			await process_frame
		var out: Fighter = sim.fighters[1 - won]
		out.lives = 0
		out.state = Fighter.State.OUT
		out.out_frame = 5
		game._open_results()
		for k in 200:
			await process_frame
			if k in [60, 130, 199]:
				_snap("%s_%d" % ["lost" if won else "won", k])
		game.results.queue_free()
		game.results = null
	game.queue_free()
	await process_frame
	Decisive.force = true
	var ko := Sim.new(2, 5, 2, Tuning.new(), null, PackedStringArray(["knight", "pirate"]), "")
	ko.fighters[0].lives = 1
	ko.fighters[1].lives = 0
	var fx := Effects.new()
	root.add_child(fx)
	fx.names = PackedStringArray(["knight", "pirate"])
	while Decisive.warm_next("pirate"):
		await process_frame
	var show := Decisive.new()
	show.fx = fx
	root.add_child(show)
	show.step([{type = "ko", player = 1, target = 1, x = 240 * 256, y = 0, lives = 0, line = Sim.Line.TOP, dx = 0, dy = -100, attacker = 0, f = ko.frame}] as Array[Dictionary], ko)
	print("PLAYS ", show.plays())
	var camera := FightCamera.new()
	for k in Decisive.LONG:
		ko.frame = k
		show.step([] as Array[Dictionary], ko)
		show.frame(camera, ko)
		show.place(ko)
		await process_frame
		if k % 12 == 0:
			_snap("dec_%03d" % k)
	quit()
