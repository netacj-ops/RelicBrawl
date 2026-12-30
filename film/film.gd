extends SceneTree
## The Ronin's final walk and run, crouch, landing, the held cut and all drawn specials.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
var game: Node
const WALK := 80
var shown := 0

func _init() -> void:
	_run()

## `keys`: [from, to, input] of the Ronin, ticks of the scene.
func _scene(name: String, ticks: int, gap: int, dye: int, keys: Array, face := 1) -> void:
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
	var walk := p.pack(0, WALK, 0)
	var back := p.pack(0, -WALK, 0)
	var run := p.pack(0, 127, 0)
	var side := p.pack(p.SPECIAL, 127, 0)
	await _scene("walk", 220, 240, 0, [[15, 125, walk], [140, 210, back]])
	await _scene("run", 140, 330, 0, [[15, 75, run]])
	await _scene("crouch_jump", 130, 90, 0, [[15, 55, p.pack(0, 0, 127)], [70, 82, jump]])
	await _scene("cut_beam", 180, 95, 0, [[20, 20 + 11 + 62, sp]])
	await _scene("side_b", 130, 90, 0, [[20, 24, side]])
	await _scene("side_b_held", 170, 130, 0, [[20, 60, side]])
	await _scene("air_side_b", 130, 100, 0, [[15, 27, jump], [36, 40, side]])
	await _scene("air_cut", 130, 50, 0, [[15, 27, jump], [36, 50, sp]])
	await _scene("leap_cut", 130, 40, 0, [[20, 24, down]])
	await _scene("dye2_walk", 100, 200, 1, [[10, 90, walk]])
	quit()
