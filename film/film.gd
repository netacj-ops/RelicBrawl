extends SceneTree
## The Ronin's run, first jab, side B in the air, lying and getting up.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
var game: Node
var shown := 0

func _init() -> void:
	_run()

## `keys`: [from, to, input] of the Ronin, ticks of the scene.
func _scene(name: String, ticks: int, gap: int, dye: int, keys: Array, face := 1, lies := false) -> void:
	game._set_stage("montsaintmichel")
	game._seed_given = true
	game.seed_value = 5
	game.count = 2
	FighterSelect.alts.fill(-1)
	FighterSelect.alts[0] = dye
	game.picks[0] = "ronin"
	game.picks[1] = "knight"
	game._restart()
	var sim: Sim = game.sim
	sim.start_left = 0
	var middle: int = (sim.stage.floor_left + sim.stage.floor_right) / 2
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = middle + (i * 2 - 1) * gap * S / 2
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = Fighter.State.IDLE
		f.invuln = 0
		f.facing = face if i == 0 else -1
	if lies:
		sim.fighters[0].state = Fighter.State.KNOCKDOWN
		sim.fighters[0].state_frame = 0
	game.camera.reset(sim)
	game.hud.muted = true
	game._ticks = 99999
	var all := PackedInt32Array()
	for t in ticks + 60:
		var mine := N
		for k: Array in keys:
			if t >= k[0] and t < k[1]:
				mine = k[2]
		all.append(mine)
		all.append(N)
	Replays.play = {"fighters": ["ronin", "knight"], "names": ["Ronin", "Knight"], "cpus": [false, false], "inputs": all}
	Replays.play_sim = sim
	Replays.at = 0
	print("FILM scene ", name, " from ", shown + 1)
	for k in ticks:
		await process_frame
		shown += 1
		root.get_texture().get_image().save_jpg("res://_film/out/full/%05d.jpg" % shown, 0.95)
		var f: Fighter = sim.fighters[0]
		print("T ", shown, " ", name, " ", k, " ", Fighter.State.find_key(f.state), " ", f.state_frame, " ", game.frames[0].shown, " x ", f.x / S - middle / S, " up ", (sim.stage.floor_y - f.y) / S, " foe ", Fighter.State.find_key(sim.fighters[1].state), " ", sim.fighters[1].percent / 1000)

func _run() -> void:
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	for k in 3:
		await process_frame
	game._close_menu()
	DirAccess.make_dir_recursive_absolute("res://_film/out/full")
	DrawSize.held = true
	DrawSize.low = false
	var p := InputFrame
	var sp := p.pack(p.SPECIAL, 0, 0)
	var down := p.pack(p.SPECIAL, 0, 127)
	var jump := p.pack(p.JUMP, 0, 0)
	var run := p.pack(0, 127, 0)
	var side := p.pack(p.SPECIAL, 127, 0)
	await _scene("run", 130, 250, 0, [[15, 70, run]])
	await _scene("jab", 110, 60, 0, [[20, 22, p.pack(p.ATTACK, 0, 0)], [60, 62, p.pack(p.ATTACK, 0, 0)]])
	await _scene("air_side_b", 130, 100, 0, [[15, 27, jump], [36, 40, side]])
	await _scene("lie_getup", 170, 60, 0, [[110, 112, p.pack(0, 0, -127)]], 1, true)
	quit()
