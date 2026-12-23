extends SceneTree
## The birds' clip, in the game's own picture. Args: scenes=stage:kind,... with kind
## cross: a fighter goes up and the bird is in the middle of its flight; side: he goes up and it comes in from the side;
## next: the Ronin strikes it, and when the next one comes the other fighter goes up. The blows are real, the places staged.
const SEED := 3
const UP := 62      # the Jarl is at the top about this many frames after his first jump
const SECOND := 24  # the air jump, frames after the first
const S := Fighter.SUB
var kv := {"scenes": "montsaintmichel:cross,colosseum:next,fjord:side"}

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		kv[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_run()

## Two jumps, then the blow at `strike`; j counts from the first jump.
func _input_at(j: int, strike: int, special: bool) -> int:
	var held := 0
	if (j >= 0 and j < 14) or (j >= SECOND and j < SECOND + 6):
		held |= InputFrame.JUMP
	var blow: bool = j >= strike and j < strike + 3
	if blow:
		held |= InputFrame.SPECIAL if special else InputFrame.ATTACK
	return InputFrame.pack(held, 0, -127 if blow else 0)

func _place(sim: Sim, from: int, x0: int, x1: int) -> void:
	sim.start_left = 0
	sim.frame = from
	for i in 2:
		sim.fighters[i].x = x0 if i == 0 else x1
		sim.fighters[i].y = sim.stage.floor_y

## The first frame from `after` on when a bird `here` passes the test.
func _when(id: String, after: int, test: Callable) -> int:
	for f in range(after, after + 9000):
		var here := Birds.flying(id, SEED, f)
		if not here.is_empty() and test.call(here[0]):
			return f
	return -1

## [names, start frame, x of both, [first jump, strike, special] of both or [], length]
func _plan(id: String, kind: String) -> Array:
	var span := StageView.span(id)
	var comes := func(b: PackedInt32Array) -> bool: return absf(b[1] / float(S) - span.get_center().x) < span.size.x / 2.0 + 14.0
	if kind != "next":
		var f: int = _when(id, Birds.FIRST + 150, (func(b: PackedInt32Array) -> bool: return absi(b[1] - 240 * S) < 4 * S) if kind == "cross" else comes)
		var b := Birds.flying(id, SEED, f)[0]
		var x: int = b[1] - b[3] * 75 * S if kind == "cross" else (240 * S - b[3] * 60 * S)
		return [["huscarl", "gladiator"], f - UP - 40, x, 480 * S - x, [40, 40, true], [], UP + 130]
	var after: int = Birds.FIRST
	for flight in 8:  # late in its flight, over the stage: the next one is not far
		var at: int = _when(id, after, func(b: PackedInt32Array) -> bool: return (b[1] - 240 * S) * b[3] > 95 * S)
		var next: int = _when(id, _when(id, at, func(b: PackedInt32Array) -> bool: return b[4] < 3), comes)
		for strike in range(54, 38, -1):
			var from: int = at - 40 - strike - 10
			var x: int = Birds.flying(id, SEED, at)[0][1]
			var foe: int = 480 * S - x
			var names := ["ronin", "huscarl"]
			var sim := Sim.new(2, SEED, 3, Tuning.from_file(), null, PackedStringArray(names), id)
			_place(sim, from, x, foe)
			for t in 40 + 130:
				sim.step(PackedInt32Array([_input_at(t - 40, strike, false), InputFrame.NEUTRAL]))
				if sim.events.any(func(e: Dictionary) -> bool: return e.type == "bird"):
					return [names, from, x, foe, [40, strike, false], [next - UP - from, 40, true], next - from + 70]
		after = next
	return []

func _run() -> void:
	seed(SEED)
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
		var plan := _plan(id, part.get_slice(":", 1))
		print("PLAN ", part, " ", plan)
		if plan.is_empty():
			print("NONE ", part)
			continue
		game._seed_given = true
		game.seed_value = SEED
		game.count = 2
		for i in 2:
			game.picks[i] = plan[0][i]
		game._set_stage(id)
		game._restart()
		var sim: Sim = game.sim
		_place(sim, plan[1], plan[2], plan[3])
		game.camera.reset(sim)
		game.hud.muted = true
		game._ticks = 99999  # no key hint
		Replays.play = {"fighters": plan[0], "names": ["", ""], "cpus": [false, false], "inputs": PackedInt32Array()}
		Replays.play_sim = sim
		Replays.at = 0
		var start: int = Engine.get_process_frames()
		var was := {}  # bird -> it was in the picture
		var hits := 0
		while Replays.at < plan[6]:
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / 2 <= Replays.at + 2:
				var t: int = all.size() / 2
				for i in 2:
					var a: Array = plan[4 + i]
					all.append(InputFrame.NEUTRAL if a.is_empty() else _input_at(t - a[0], a[1], a[2]))
			Replays.play.inputs = all
			await process_frame
			var view: Rect2 = game.camera.view
			for b in Birds.flying(id, SEED, sim.frame):
				if game.birds.struck.has(b[0]):
					continue
				var at := Vector2(b[1], b[2]) / S
				var seen: bool = view.intersects(Rect2(at - Vector2(6, 9), Vector2(12, 18)))
				if seen != was.get(b[0], false):
					var side: bool = at.x < view.position.x + 6.0 or at.x > view.end.x - 6.0
					var top: bool = at.y < view.position.y + 9.0
					print("%s %s bird %d film=%d at %s view %s through the %s%s" % ["IN" if seen else "OUT", part, b[0], Engine.get_process_frames(), at, view,
						"side" if side else "top", "" if side or top else " POPPED INSIDE"])
				was[b[0]] = seen
			if game.birds.struck.size() > hits:
				hits = game.birds.struck.size()
				var h: Dictionary = game.birds.struck.values()[-1]
				print("HIT %s film=%d look=%s at %s view %s seen before: %s" % [part, Engine.get_process_frames(), BirdView.Look.keys()[h.look], h.at, view, was.get(h.n, false)])
		print("END %s film=%d to %d struck=%d" % [part, start, Engine.get_process_frames(), hits])
	Replays.play = {}
	Replays.play_sim = null
	quit()
