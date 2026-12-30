extends SceneTree
## The Causeway's and the Fleet's new sea in a fight of two CPUs, Full light, then Simple.
const SCENES := [["causeway", 2, 600], ["fleet", 2, 600], ["causeway", 1, 240], ["fleet", 1, 240]]
var game: Node


func _init() -> void:
	_run()


func _run() -> void:
	seed(3)
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.set_process_unhandled_key_input(false)
	for k in 3:
		await process_frame
	game._close_menu()
	FighterSelect.levels.fill(9)
	for scene: Array in SCENES:
		Lighting.mode = scene[1]
		game._set_stage(scene[0])
		game._seed_given = true
		game.seed_value = 5
		game.count = 2
		game.picks[0] = "knight"
		game.picks[1] = "monk"
		game._restart()
		game.sim.start_left = 0
		game.camera.reset(game.sim)
		game.hud.muted = true
		game._ticks = 99999
		var inputs := PackedInt32Array()
		Replays.play = {"fighters": ["knight", "monk"], "names": ["P1", "P2"], "cpus": [false, false], "inputs": inputs}
		Replays.play_sim = game.sim
		Replays.at = 0
		print("FILM scene ", scene)
		for n: int in scene[2]:
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / 2 <= Replays.at:
				all.append(Bot.think(game.sim, 0, Bot.Mode.FIGHT))
				all.append(Bot.think(game.sim, 1, Bot.Mode.FIGHT))
			Replays.play.inputs = all
			await process_frame
	quit()
