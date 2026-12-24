extends SceneTree
## The buried state in the game's own picture: the Jarl's side B drives a foe into the ground, he mashes free and jumps away.
const S := Fighter.SUB
const WAIT := 30
const SCENES := [["colosseum", "knight"], ["fjord", "monk"], ["montsaintmichel", "chief"], ["quay", "shinobi"], ["quay", "huscarl"], ["temple", "gladiator"]]

var middle := 240

func _init() -> void:
	_run()

func _inputs(t: int, foe: Fighter) -> Array:
	var stuck: bool = foe.state == Fighter.State.STUCK
	return [InputFrame.pack(InputFrame.SPECIAL if t >= WAIT and t < WAIT + 3 else 0, 127 if t >= WAIT and t < WAIT + 3 else 0, 0),
		InputFrame.pack(InputFrame.ATTACK if stuck and foe.hitlag == 0 and t % 12 < 2 else 0, 0, 0)]

func _place(sim: Sim, far: int) -> void:
	sim.start_left = 0
	for i in 2:
		sim.fighters[i].spawn(0, 0)
		sim.fighters[i].state = Fighter.State.IDLE
		sim.fighters[i].x = (middle - far / 2 + far * i) * S
		sim.fighters[i].y = sim.stage.floor_y
		sim.fighters[i].ground = 0
		sim.fighters[i].facing = 1 - 2 * i
	sim.fighters[1].percent = 70000

func _far(id: String, names: PackedStringArray) -> int:
	for k in 45:
		var far: int = 135 - k / 3 * 5
		middle = [240, 300, 180][k % 3]
		var sim := Sim.new(2, 3, 3, Tuning.from_file(), null, names, id)
		_place(sim, far)
		for t in 160:
			sim.step(PackedInt32Array(_inputs(t, sim.fighters[1])))
			if sim.fighters[1].state == Fighter.State.STUCK:
				return far
		print("  not from ", far, ": Jarl ", Fighter.State.keys()[sim.fighters[0].state], " x ", sim.fighters[0].x / S, ", foe ", Fighter.State.keys()[sim.fighters[1].state], " x ", sim.fighters[1].x / S)
	push_error("nobody is buried on %s" % id)
	return -1

func _run() -> void:
	seed(3)
	var game: Node = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.set_process_unhandled_key_input(false)
	for k in 3: await process_frame
	game._close_menu()
	for scene: Array in SCENES:
		var names := PackedStringArray(["huscarl", scene[1]])
		var far := _far(scene[0], names)
		print("SCENE ", scene, " from ", far, " px")
		if far < 0:
			continue
		game._seed_given = true
		game.seed_value = 3
		game.count = 2
		for i in 2:
			game.picks[i] = names[i]
		game._set_stage(scene[0])
		game._restart()
		var sim: Sim = game.sim
		_place(sim, far)
		game.camera.reset(sim)
		game.hud.muted = true
		game._ticks = 99999
		Replays.play = {"fighters": Array(names), "names": ["", ""], "cpus": [false, false], "inputs": PackedInt32Array()}
		Replays.play_sim = sim
		Replays.at = 0
		var was := -1
		while Replays.at < 200:
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / 2 <= Replays.at + 2:
				for v: int in _inputs(all.size() / 2, sim.fighters[1]):
					all.append(v)
			Replays.play.inputs = all
			await process_frame
			if sim.fighters[1].state != was:
				was = sim.fighters[1].state
				print("  ", Replays.at, " foe ", Fighter.State.keys()[was], " pieces ", game.effects.buried._bits.size())
			var h: Dictionary = game.effects.buried._holes.get(1, {})
			var shot := ""
			if not h.is_empty() and h.out < 0 and h.since == 4:
				shot = "1_blow"
			elif not h.is_empty() and h.out < 0 and h.strain == 5 and h.stage == 1:
				shot = "2_pushing"
			elif not h.is_empty() and h.out == 8:
				shot = "3_out"
			if shot != "":
				DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
				root.get_texture().get_image().save_png("res://_film/out/stills/%s_%s_%s.png" % [scene[0], scene[1], shot])
	quit()
