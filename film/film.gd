extends SceneTree
## The birds' clip, in the game's own picture: the fight on the ground without a bird in the picture, then a fighter goes up
## to it. First it prints how high each fighter's blows reach. Args: scenes=stage:pass:who,stage:hit:who
const SEED := 3
const LEAD := 100   # frames on the ground before he jumps
const SECOND := 24  # the air jump, frames after the first
const UNDER := 34   # with the script's push: his feet this many px under the bird at the top
var kv := {"scenes": "montsaintmichel:pass:huscarl,colosseum:hit:ronin"}

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		kv[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_run()

func _input_at(j: int, strike: int, special: bool) -> int:
	var held := 0
	if (j >= 0 and j < 14) or (j >= SECOND and j < SECOND + 6):
		held |= InputFrame.JUMP
	var blow: bool = j >= strike and j < strike + 3
	if blow:
		held |= InputFrame.SPECIAL if special else InputFrame.ATTACK
	return InputFrame.pack(held, 0, -127 if blow else 0)

func _reach() -> void:
	for who: String in ["ronin", "gladiator", "knight", "huscarl", "chief", "monk"]:
		var hop := 9999
		var one := Sim.new(2, SEED, 3, Tuning.from_file(), null, PackedStringArray([who, "gladiator"]), "montsaintmichel")
		one.start_left = 0
		for t in 80:
			one.step(PackedInt32Array([InputFrame.pack(InputFrame.JUMP if t >= 12 and t < 26 else 0, 0, 0), InputFrame.NEUTRAL]))
			hop = mini(hop, one.fighters[0].y / Fighter.SUB)
		var out := "  one jump: feet %d;" % hop
		for special: bool in [false, true]:
			var best := 9999
			var feet := 9999
			for strike in range(30, 60, 4):
				var sim := Sim.new(2, SEED, 3, Tuning.from_file(), null, PackedStringArray([who, "gladiator"]), "montsaintmichel")
				sim.start_left = 0
				for t in 130:
					sim.step(PackedInt32Array([_input_at(t - 12, strike, special), InputFrame.NEUTRAL]))
					for b in sim.hitboxes(0):
						best = mini(best, (mini(b[1], b[3]) - b[4]) / Fighter.SUB)
					feet = mini(feet, sim.fighters[0].y / Fighter.SUB)
			out += "  %s hits up to y %d, feet %d;" % ["up special" if special else "up air", best, feet]
		print("REACH ", who, out)

func _place(sim: Sim, from: int, x: int) -> void:
	sim.start_left = 0
	sim.frame = from
	sim.fighters[0].x = x
	sim.fighters[0].y = sim.stage.floor_y
	sim.fighters[1].x = (sim.stage.floor_right - 20 * Fighter.SUB) if x < 240 * Fighter.SUB else (sim.stage.floor_left + 20 * Fighter.SUB)

## [start frame, strike, x, up special or up air]: two jumps and the blow, tried at a few moments on plain sims; strike -1: none struck.
func _plan(id: String, who: String, foe: String, hit: bool) -> Array:
	var from := -1
	for f in range(Birds.FIRST, 9000):
		var then := Birds.flying(id, SEED, f + LEAD + 55)
		if not then.is_empty() and then[0][1] > 170 * Fighter.SUB and then[0][1] < 310 * Fighter.SUB:
			from = f
			break
	if not hit:  # beside its path: it flies on
		var b := Birds.flying(id, SEED, from + LEAD + 60)[0]
		return [from, 40, b[1] - b[3] * 75 * Fighter.SUB, true]
	for special: bool in [false, true]:
		for strike in range(54, 30, -2):  # the latest that meets it: the camera has had time to come up
			var x: int = Birds.flying(id, SEED, from + LEAD + strike + 10)[0][1]
			var sim := Sim.new(2, SEED, 3, Tuning.from_file(), null, PackedStringArray([who, foe]), id)
			_place(sim, from, x)
			for t in LEAD + 120:
				sim.step(PackedInt32Array([_input_at(t - LEAD, strike, special), InputFrame.NEUTRAL]))
				if sim.events.any(func(e: Dictionary) -> bool: return e.type == "bird"):
					return [from, strike, x, special]
	return [from, -1, Birds.flying(id, SEED, from + LEAD + 52)[0][1], false]

func _run() -> void:
	seed(SEED)
	_reach()
	var game: Node = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.set_process_unhandled_key_input(false)
	BirdView.on = true
	for k in 3: await process_frame
	game._close_menu()
	for part: String in kv.scenes.split(","):
		var id := part.get_slice(":", 0)
		var who := part.get_slice(":", 2)
		var foe := "gladiator" if who != "gladiator" else "knight"
		var plan := _plan(id, who, foe, part.get_slice(":", 1) == "hit")
		print("PLAN ", part, " ", plan, " (strike -1: up air with the script's push)" if plan[1] < 0 else "")
		game._seed_given = true
		game.seed_value = SEED
		game.count = 2
		game.picks[0] = who
		game.picks[1] = foe
		game._set_stage(id)
		game._restart()
		var sim: Sim = game.sim
		_place(sim, plan[0], plan[2])
		game.camera.reset(sim)
		game.hud.muted = true
		game._ticks = 99999  # no key hint
		Replays.play = {"fighters": [who, foe], "names": ["", ""], "cpus": [false, false], "inputs": PackedInt32Array()}
		Replays.play_sim = sim
		Replays.at = 0
		var gone := -1
		var pushed := false
		var seen := ""
		var early := 0  # frames before the jump with some of the bird in the picture
		for n in 300:
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / 2 <= Replays.at + 2:
				all.append(_input_at(all.size() / 2 - LEAD, plan[1] if plan[1] >= 0 else 44, plan[3]))
				all.append(InputFrame.NEUTRAL)
			Replays.play.inputs = all
			await process_frame
			var f: Fighter = sim.fighters[0]
			for b in Birds.flying(id, SEED, sim.frame):
				var box := Rect2(Vector2(b[1], b[2]) / Fighter.SUB - Vector2(12, 18), Vector2(24, 36))
				if game.birds.shown > 0.0 and game.camera.view.intersects(box):
					early += int(Replays.at < LEAD)
					if seen == "":
						seen = "first in the picture at input frame %d, view top %.0f" % [Replays.at, game.camera.view.position.y]
			if plan[1] < 0 and not pushed and f.jumps_left == 0 and f.vy < 0:
				pushed = true
				var here := Birds.flying(id, SEED, sim.frame)
				f.vy = -int(sqrt(2.0 * Fighter.GRAVITY * maxi(f.y - here[0][2] - UNDER * Fighter.SUB, 0)))
			if gone < 0 and not game.birds.struck.is_empty():
				gone = n
				print("HIT %s film=%d look=%s bird shown=%s at y %.0f, view top %.0f" % [part, Engine.get_process_frames(), BirdView.Look.keys()[game.birds.struck.values()[0].look], game.birds.shown, game.birds.struck.values()[0].at.y, game.camera.view.position.y])
			if gone >= 0 and n > gone + 60 or Replays.at > LEAD + 150:
				break
		print("SEEN %s %s; before the jump: %d frames" % [part, seen if seen != "" else "never", early])
		print("END %s film=%d struck=%d" % [part, Engine.get_process_frames(), game.birds.struck.size()])
	Replays.play = {}
	Replays.play_sim = null
	quit()
