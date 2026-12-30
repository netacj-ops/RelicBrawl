extends SceneTree
## The short film: two dyes and blood in a fight, his Decisive Victory over the Knight, his win screen.
const S := Fighter.SUB
var game: Node
var shown := 0

func _init() -> void:
	_run()

func _start(map: String, who: Array, alts: Array, hurt: Array, lives: Array) -> Sim:
	game._set_stage(map)
	game._seed_given = true
	game.seed_value = 5
	game.count = 2
	game.cpu_args.assign([0, 1])
	FighterSelect.alts.fill(-1)
	for i in 2:
		game.picks[i] = who[i]
		FighterSelect.alts[i] = alts[i]
	game._restart()
	var sim: Sim = game.sim
	sim.start_left = 0
	for i in 2:
		sim.fighters[i].percent = hurt[i] * 1000
		sim.fighters[i].lives = lives[i]
	game.camera.reset(sim)
	game.hud.muted = true
	return sim

func _shoot() -> void:
	await process_frame
	shown += 1
	var shot := root.get_texture().get_image()
	shot.save_jpg("res://_film/out/full/%05d.jpg" % shown, 0.95)
	if shown % 10 == 0:
		shot.shrink_x2()
		shot.save_png("res://_film/out/stills/s_%05d.png" % shown)

func _run() -> void:
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	for k in 3:
		await process_frame
	game._close_menu()
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	DirAccess.make_dir_recursive_absolute("res://_film/out/full")
	DrawSize.held = true
	DrawSize.low = false
	var sim := _start("quay", ["pirate", "pirate"], [1, 3], [75, 110], [3, 3])
	for k in 1140:
		await _shoot()
	Decisive.force = true
	sim = _start("montsaintmichel", ["pirate", "knight"], [3, 0], [90, 150], [1, 1])
	var after := 0
	for k in 1500:
		if k == 240 and sim.winner() < 0:  # set up for the film: a blow sent the Knight over the top
			sim.fighters[1].state = Fighter.State.TUMBLE
			sim.fighters[1].hitlag = 0
			sim.fighters[1].ground = -1
			sim.fighters[1].vy = -14 * S
			sim.fighters[1].y = sim.stage.blast_top + 60 * S
		await _shoot()
		if game.decisive.plays() and after == 0:
			after = 1
			print("FILM decisive at ", shown)
		if game.results != null:
			after += 1
			if after > 270:
				break
	print("FILM winner ", sim.winner(), " at ", shown, " results ", game.results != null)
	quit()
