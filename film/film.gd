extends SceneTree
## The birds' clip, in the game's own picture: two maps where one only flies past, two where a fighter jumps up and strikes it.
## Args: scenes=stage:fly,stage:uair:who,... Hits are staged: he stands where the bird will be, and his second jump is given
## the height that takes him to it. shortcut: that one push is the script's, so this is a picture, not a replay.
const SEED := 3
const LEAD := 60        # frames of flight shown before he jumps
const SECOND := 22      # the air jump, frames after the first
const MEET := 50        # he is at the top about here, frames after the first jump
const UNDER := 34       # his feet this many px under the bird at the top
var kv := {"scenes": "montsaintmichel:fly,fjord:fly,colosseum:uair:ronin,castle:uspecial:huscarl"}

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		kv[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_run()

## The first frame from which a bird is in view and, MEET after the jump, over the middle of the map.
func _from(id: String) -> int:
	for f in range(Birds.FIRST, 9000):
		var here := Birds.flying(id, SEED, f)
		var then := Birds.flying(id, SEED, f + LEAD + MEET)
		if not here.is_empty() and not then.is_empty() and here[0][0] == then[0][0] and here[0][1] > 40 * Fighter.SUB and here[0][1] < 440 * Fighter.SUB \
				and then[0][1] > 125 * Fighter.SUB and then[0][1] < 355 * Fighter.SUB:
			return f
	return -1

func _press(sim: Sim, move: String, t: int) -> int:
	var j: int = t - LEAD
	if move == "fly" or j < 0:
		return InputFrame.NEUTRAL
	var held := 0
	var y := 0
	if j < 14 or (j >= SECOND and j < SECOND + 6):
		held |= InputFrame.JUMP
	var f: Fighter = sim.fighters[0]
	if j > SECOND + 5 and f.ground < 0 and f.jumps_left == 0 and (move == "uspecial" or -f.vy <= 10 * Fighter.GRAVITY) and f.move < 0 and sim.frame % 6 < 3:
		held |= InputFrame.SPECIAL if move == "uspecial" else InputFrame.ATTACK
		y = -127
	return InputFrame.pack(held, 0, y)

## Is the bird at `at` on the picture one plain pale box, or without its sheet?
func _white(game: Node, at: Vector2) -> bool:
	for sheet: Variant in game.birds._sheets.values():
		if sheet == null:
			return true
	if DisplayServer.get_name() == "headless":
		return false
	var img: Image = root.get_texture().get_image()
	var on: Vector2 = game.birds.get_global_transform_with_canvas() * at * Vector2(img.get_size()) / root.get_visible_rect().size
	var first: Color = img.get_pixelv(Vector2i(on).clamp(Vector2i.ZERO, img.get_size() - Vector2i.ONE))
	for x in range(-8, 9, 2):
		for y in range(-4, 5, 2):
			if not img.get_pixelv((Vector2i(on) + Vector2i(x, y)).clamp(Vector2i.ZERO, img.get_size() - Vector2i.ONE)).is_equal_approx(first):
				return false
	return minf(first.r, minf(first.g, first.b)) > 0.7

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
		var move := part.get_slice(":", 1)
		var who := part.get_slice(":", 2) if part.get_slice_count(":") > 2 else "gladiator"
		var from := _from(id)
		if from < 0:
			print("NONE ", part)
			continue
		var x: int = clampi(Birds.flying(id, SEED, from + LEAD + MEET)[0][1], 125 * Fighter.SUB, 355 * Fighter.SUB)
		print("PLAN ", part, " from=", from, " x=", x / Fighter.SUB)
		game._seed_given = true
		game.seed_value = SEED
		game.count = 2
		game.picks[0] = who
		game.picks[1] = "gladiator" if who != "gladiator" else "knight"
		game._set_stage(id)
		game._restart()
		var sim: Sim = game.sim
		sim.start_left = 0
		sim.frame = from
		sim.fighters[0].x = x
		sim.fighters[0].y = sim.stage.floor_y
		sim.fighters[1].x = (400 if x < 240 * Fighter.SUB else 80) * Fighter.SUB if sim.stage.walk_off else (sim.stage.floor_right - 20 * Fighter.SUB if x < 240 * Fighter.SUB else sim.stage.floor_left + 20 * Fighter.SUB)
		game.hud.muted = true
		game._ticks = 99999  # no key hint
		Replays.play = {"fighters": [who, game.picks[1]], "names": ["", ""], "cpus": [false, false], "inputs": PackedInt32Array()}
		Replays.play_sim = sim
		Replays.at = 0
		var gone := -1
		var pushed := false
		for n in 260:
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / 2 <= Replays.at + 2:
				all.append(_press(sim, move, all.size() / 2))
				all.append(InputFrame.NEUTRAL)
			Replays.play.inputs = all
			await process_frame
			var here := Birds.flying(id, SEED, sim.frame)
			var f: Fighter = sim.fighters[0]
			if n == 5 and not here.is_empty():
				if DisplayServer.get_name() != "headless":
					await RenderingServer.frame_post_draw
				print("BIRD %s at %s on the picture" % [part, game.birds.get_global_transform_with_canvas() * (Vector2(here[0][1], here[0][2]) / Fighter.SUB * 2.0)])
				if _white(game, Vector2(here[0][1], here[0][2]) / Fighter.SUB * 2.0):
					print("WHITE BOX ", part)
					quit(1)
					return
			if move == "uair" and not pushed and f.jumps_left == 0 and f.vy < 0 and not here.is_empty():
				pushed = true
				f.vy = -int(sqrt(2.0 * Fighter.GRAVITY * maxi(f.y - here[0][2] - UNDER * Fighter.SUB, 0)))
			if gone < 0 and not game.birds.struck.is_empty():
				gone = n
				var hit: Dictionary = game.birds.struck.values()[0]
				print("HIT %s film=%d look=%s" % [part, Engine.get_process_frames(), BirdView.Look.keys()[hit.look]])
			if gone >= 0 and n > gone + 50 or move == "fly" and n >= 180:
				break
		print("END %s film=%d struck=%d feet=%d" % [part, Engine.get_process_frames(), game.birds.struck.size(), sim.fighters[0].y / Fighter.SUB])
	Replays.play = {}
	Replays.play_sim = null
	quit()
