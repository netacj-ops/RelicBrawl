extends SceneTree
## The Causeway's and the Fleet's new sea in a fight of two CPUs, Full light, then Simple.
const SCENES := [["harlech", 2, 300, false], ["harlech", 2, 200, true], ["causeway", 2, 120, false], ["fleet", 2, 120, false], ["colosseum", 2, 120, false], ["temple", 2, 120, false], ["steppe", 2, 120, false], ["harlech", 1, 90, false]]  # true: they stand at the two ends, for the widest view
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
	DrawSize._slow = 9.0  # the film machine is slow: it would fall back to Simple light
	for scene: Array in SCENES:
		DrawSize.low = false
		Lighting._loaded = true
		Lighting.mode = scene[1]
		game._set_stage(scene[0])
		game._seed_given = true
		game.seed_value = 5
		game.count = 2
		game.picks[0] = "knight"
		game.picks[1] = "monk"
		game._restart()
		game.sim.start_left = 0
		if scene[3]:
			game.sim.fighters[0].x = maxi(game.sim.stage.floor_left, 0) + 30 * Fighter.SUB
			game.sim.fighters[1].x = mini(game.sim.stage.floor_right, 480 * Fighter.SUB) - 30 * Fighter.SUB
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
				all.append(InputFrame.NEUTRAL if scene[3] else Bot.think(game.sim, 0, Bot.Mode.FIGHT))
				all.append(InputFrame.NEUTRAL if scene[3] else Bot.think(game.sim, 1, Bot.Mode.FIGHT))
			Replays.play.inputs = all
			await process_frame
		print("  light ", Lighting.level(), " of ", scene[1])
	quit()
