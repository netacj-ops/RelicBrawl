extends SceneTree
## The same CPU matches under today's camera, then under the new one: go.sh puts them side by side.
const Today := preload("res://_film/today.gd")
const PARTS := [["fjord", ["ronin", "huscarl"], 1, 1800, 2460], ["swamp", ["knight", "medjay"], 6, 2340, 3090], ["temple", ["knight", "medjay", "ronin", "huscarl"], 2, 480, 1140]]  # map, who, seed, from, to
var game: Node


func _initialize() -> void:
	DrawSize._slow = 9.0
	FighterSelect.levels.fill(9)
	_run()


func _start(cam: FightCamera, map: String, who: Array, seed_value: int, from: int) -> void:
	game.camera = cam
	game.ko_show.camera = cam
	cam.show = game.finisher
	game.count = who.size()
	for i in who.size():
		game.picks[i] = who[i]
	game.seed_value = seed_value
	game._set_stage(map)
	game._restart()
	game.sim = Sim.new(who.size(), seed_value, 3, Tuning.new(), null, PackedStringArray(who), map)
	game._reset_view()
	while game.sim.frame < from:
		var inputs := PackedInt32Array()
		for i in who.size():
			inputs.append(Bot.think(game.sim, i, Bot.Mode.FIGHT))
		game.sim.step(inputs)
		game._after_step()


func _run() -> void:
	await process_frame
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	for i in 90:
		await process_frame
	game._close_menu()
	for name: String in ["today", "new"]:
		for part: Array in PARTS:
			_start(Today.new() if name == "today" else FightCamera.new(), part[0], part[1], part[2], part[3])
			await process_frame
			print("MARK %s %d from movie frame %d, sim %d, top %s" % [name, part[1].size(), Engine.get_frames_drawn(), game.sim.frame, game._top_screen()])
			while game.sim.frame < part[4]:
				await process_frame
				for e: Dictionary in game.sim.events:
					if e.type == "ko":
						print("KO of %d at sim %d, movie %d" % [e.player, game.sim.frame, Engine.get_frames_drawn()])
			print("END movie frame %d checksum %d" % [Engine.get_frames_drawn(), game.sim.checksum()])
	print("ALL DONE")
	quit()
