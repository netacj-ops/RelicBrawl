extends SceneTree
## The Causeway's and the Fleet's new sea in a fight of two CPUs, Full light, then Simple.
const SCENES := [["causeway", 2, 150, false], ["causeway", 2, 60, true], ["fleet", 2, 150, false], ["fleet", 2, 60, true], ["harlech", 2, 150, false], ["harlech", 2, 60, true], ["montsaintmichel", 2, 90, false], ["quay", 2, 90, false], ["fjord", 2, 90, false], ["fleet", 1, 60, false], ["causeway", 1, 60, false]]
var game: Node
var lean := 0.0


func _tilt() -> void:  # as main.gd _look() does it
	if lean == 0.0 or game == null:
		return
	var fill: float = 1.0 + absf(lean) * 1.9
	var mid := FightCamera.VIEW / 2.0
	var at: Vector2 = game.position
	game.scale *= fill
	game.rotation = lean
	game.position = mid + ((at - mid) * fill).rotated(lean)


func _holes() -> Array:
	var img: Image = root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var d: PackedByteArray = img.get_data()
	var pink := 0
	var black := 0
	for i in range(0, d.size(), 3):
		if d[i] > d[i + 1] + 60 and d[i + 2] > d[i + 1] + 60:
			pink += 1
		elif d[i] + d[i + 1] + d[i + 2] == 0:
			black += 1
	return [pink, black]


func _init() -> void:
	_run()


func _run() -> void:
	seed(3)
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	RenderingServer.set_default_clear_color(Color(1, 0, 1))
	RenderingServer.frame_pre_draw.connect(_tilt)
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
			var last: int = int(scene[2]) - n
			lean = 0.03 if last <= 5 else 0.0
			await process_frame
			if last in [1, 8, 40]:
				await RenderingServer.frame_post_draw
				print("LOOK %s light %d lean %.2f pink, black: %s" % [scene[0], scene[1], lean, _holes()])
		print("  light ", Lighting.level(), " of ", scene[1])
	quit()
