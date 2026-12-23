extends SceneTree
## The birds' clip: on each map a fighter jumps and strikes the bird with a real blow (found by trying it on plain sims
## first), in the game's own picture. Args: stages=a,b,... ; each entry is stage:look:zoomed(0/1).
const WHO := ["ronin", "gladiator", "knight", "huscarl", "chief", "monk"]
const BLOWS := {"uair": [1, 0, -127], "nair": [1, 0, 0], "fair": [1, 127, 0], "dair": [1, 0, 127], "uspecial": [2, 0, -127], "sspecial": [2, 127, 0]}
const LEAD := 100  # frames of flight shown before he jumps
var kv := {"stages": ""}

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		kv[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_run()

func _input(plan: Array, t: int) -> int:
	var j: int = t - LEAD
	var held := 0
	var x := 0
	var y := 0
	if (j >= 0 and j < 14) or (j >= int(plan[1]) and j < int(plan[1]) + 6):
		held |= InputFrame.JUMP
	if j >= plan[2] and j < plan[2] + 3:
		var b: Array = BLOWS[plan[0]]
		held |= InputFrame.ATTACK if b[0] == 1 else InputFrame.SPECIAL
		x = b[1]
		y = b[2]
	return InputFrame.pack(held, x, y)

func _set_up(sim: Sim, from: int, x: int) -> void:
	sim.start_left = 0
	sim.frame = from
	sim.fighters[0].x = x * Fighter.SUB
	sim.fighters[0].y = sim.stage.floor_y
	sim.fighters[1].x = (400 if x < 240 else 80) * Fighter.SUB if sim.stage.walk_off else (sim.stage.floor_right - 20 * Fighter.SUB if x < 240 else sim.stage.floor_left + 20 * Fighter.SUB)

## [blow, second jump, strike frame, x, start frame, fighter, seed] that gives this look, or [].
func _find(id: String, want: int) -> Array:
	for sd in range(3, 9):
		var from := -1
		for f in range(Birds.FIRST, 4000):
			var here := Birds.flying(id, sd, f)
			if not here.is_empty() and here[0][1] > 40 * Fighter.SUB and here[0][1] < 440 * Fighter.SUB:
				from = f
				break
		if from < 0:
			continue
		for who: String in WHO:
			for blow: String in BLOWS:
				for second in [22, 30]:
					for strike in range(28, 60, 4):
						var at := Birds.flying(id, sd, from + LEAD + strike + 8)
						if at.is_empty():
							continue
						var x: int = at[0][1] / Fighter.SUB
						if x < 125 or x > 355:
							continue
						var sim := Sim.new(2, sd, 3, Tuning.from_file(), null, PackedStringArray([who, "gladiator"]), id)
						_set_up(sim, from + LEAD, x)
						for t in range(LEAD, LEAD + strike + 45):
							sim.step(PackedInt32Array([_input([blow, second, strike], t), InputFrame.NEUTRAL]))
							for e in sim.events:
								if e.type == "bird":
									if BirdView.look(e, sim) == want:
										return [blow, second, strike, x, from, who, sd]
									t = 9999
							if t == 9999:
								break
	return []

func _run() -> void:
	seed(3)
	var game: Node = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.set_process_unhandled_key_input(false)
	BirdView.on = true
	for k in 3: await process_frame
	game._close_menu()
	var film := Engine.get_process_frames()
	for part: String in kv.stages.split(","):
		var bits := part.split(":")
		var plan := _find(bits[0], int(bits[1]))
		if plan.is_empty():
			print("NONE ", part)
			continue
		game._seed_given = true
		game.seed_value = plan[6]
		game.count = 2
		game.picks[0] = plan[5]
		game.picks[1] = "gladiator" if plan[5] != "gladiator" else "knight"
		game._set_stage(bits[0])
		game._restart()
		_set_up(game.sim, plan[4], plan[3])
		game.hud.muted = true
		Replays.play = {"fighters": [plan[5], game.picks[1]], "names": ["", ""], "cpus": [false, false], "inputs": PackedInt32Array()}
		Replays.play_sim = game.sim
		Replays.at = 0
		var first: int = game.sim.frame
		var gone := -1
		for n in 400:
			var t: int = game.sim.frame - first
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / 2 <= Replays.at + 2:
				all.append(_input(plan, all.size() / 2))
				all.append(InputFrame.NEUTRAL)
			Replays.play.inputs = all
			await process_frame
			film = Engine.get_process_frames()
			if gone < 0 and not game.birds.struck.is_empty():
				gone = film
				var hit: Dictionary = game.birds.struck.values()[0]
				print("HIT %s film=%d at=%s %s" % [part, film, game.birds.get_global_transform_with_canvas() * (hit.at * 2.0), plan])
			if gone >= 0 and film > gone + 55 or t > LEAD + 130:
				break
		print("END %s film=%d struck=%d" % [part, film, game.birds.struck.size()])
	Replays.play = {}
	Replays.play_sim = null
	quit()
