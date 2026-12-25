extends SceneTree
## Every way the Highlander can end, and his results screen. Nothing is written on the picture. The hits are the sim's own:
## for each scene the film first looks for a place and a damage from which the blow does it.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
const HIM := "celtic_champion"
const PRESS := 14
## [name, attacker, victim, his height over the floor, gaps, the victim's damage in %, waits]
var scenes: Array = [
	["1_burst", "shinobi", HIM, [0], range(20, 90, 6), [149], [0]],
	["2_split", "huscarl", HIM, [0], range(8, 44, 4), [149], [0]],
	["3_waist_asked", "knight", HIM, [0], range(26, 60, 4), [149], [0]],
	["4_crushed", "huscarl", HIM, [40, 55, 70, 85, 100], [0, 8, 16, -8], [149], [0]],
	["5_glass", "huscarl", HIM, [0], [12, 20, 28], range(90, 200, 8), range(0, 8)],
	["6_stuck", "huscarl", HIM, [0], range(135, 55, -5), [60], [0]],
	["7_decisive", "huscarl", HIM, [0], [12, 20, 28], [160, 190, 220], [0]],
	["8_results", HIM, "jaguar", [0], [46, 40, 34], [170, 200], [0]]]
var game: Node

func _init() -> void:
	_run()

func _press(name: String, t: int) -> int:
	if t < PRESS or t >= PRESS + 3:
		return N
	match name:
		"2_split", "5_glass", "7_decisive": return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_UP)
		"4_crushed": return InputFrame.pack(InputFrame.ATTACK, 0, 100)
		"6_stuck": return InputFrame.pack(InputFrame.SPECIAL, 127, 0)
	return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT)

## Both players' presses on tick t; who is stuck in the ground mashes.
func _row(name: String, wait: int, sim: Sim, t: int) -> Array:
	var foe: Fighter = sim.fighters[1]
	var mash: bool = foe.state == Fighter.State.STUCK and foe.hitlag == 0 and t % 12 < 2
	return [_press(name, t - wait), InputFrame.pack(InputFrame.ATTACK, 0, 0) if mash else N]

func _place(sim: Sim, name: String, up: int, gap: int, percent: int, wait: int) -> void:
	sim.start_left = 0
	var middle: int = (sim.stage.floor_left + sim.stage.floor_right) / 2
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = middle + (-gap / 2 + gap * i) * S
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = Fighter.State.IDLE
		f.facing = 1 - 2 * i
	if up > 0:  # he comes down from a jump: at `up` over the floor as he presses
		var a: Fighter = sim.fighters[0]
		a.y -= (up + 30) * S
		a.ground = -1
		a.state = Fighter.State.AIR
	sim.fighters[1].percent = percent * 1000
	if name == "7_decisive":
		sim.fighters[0].lives = 1
		sim.fighters[1].lives = 1
	elif name == "8_results":
		sim.fighters[1].lives = 1

func _new(names: PackedStringArray, rules: MatchRules, lives: int) -> Sim:
	return Sim.new(2, 3, lives, game.tuning, game.moves, names, game.stage_id, MatchClock.frames(MatchClock.minutes), rules)

## The tick on which what the scene is for has happened, or -1.
func _tick(name: String, sim: Sim, wait: int) -> int:
	var by := {}
	for t in 190:
		sim.step(PackedInt32Array(_row(name, wait, sim, t)))
		for e in sim.events:
			if e.type in ["hit", "throw"] and int(e.target) == 1:
				by = e
			if e.type == "ko" and int(e.player) == 1:
				match name:
					"5_glass": return t if KoShow.kind(e, sim) == KoShow.Show.SCREEN else -1
					"7_decisive": return t if e.line is int and int(e.line) == Sim.Line.TOP and sim.winner() == 0 else -1
					"8_results": return t if sim.winner() == 0 else -1
		if name == "6_stuck" and sim.fighters[1].state == Fighter.State.STUCK:
			return t
		if name < "5" and sim.winner() == 0:
			if by.is_empty():
				return -1
			var level: float = absf(rad_to_deg(asin(sin(deg_to_rad(int(by.angle) / 100.0)))))
			print("  last blow: angle ", int(by.angle) / 100.0, " kb ", by.kb, ", asks for a cut across the waist: ", level < Finisher.STEEP, ", from above: ", Finisher._from_above(by, sim))
			return t if name != "4_crushed" or Finisher._from_above(by, sim) else -1
	return -1

func _still(name: String, k: int) -> void:
	root.get_texture().get_image().save_png("res://_film/out/stills/%s_%d.png" % [name, k])

func _run() -> void:
	seed(3)
	Finisher.on = true
	Finisher.force = true
	game = load("res://view/main.tscn").instantiate()
	game.set_script(load((get_script() as Script).resource_path.get_base_dir().path_join("film_main.gd")))
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.set_process_unhandled_key_input(false)
	for k in 3:
		await process_frame
	game._close_menu()
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	var shown := 0
	for c: Array in scenes:
		shown += await _scene(c, shown)
	quit()

func _scene(c: Array, shown: int) -> int:
	var name: String = c[0]
	Decisive.force = name == "7_decisive"
	Finisher.on = name != "8_results"
	game.feed = Callable()
	game._seed_given = true
	game.seed_value = 3
	game.count = 2
	game.picks[0] = c[1]
	game.picks[1] = c[2]
	game.rules.mode = MatchRules.Mode.STAMINA if name < "5" else MatchRules.Mode.STOCK
	game.lives_arg = 1 if name < "5" else 3
	game._restart()
	var found: Array = []
	for up: int in c[3]:
		for percent: int in c[5]:
			for gap: int in c[4]:
				for wait: int in c[6]:
					if not found.is_empty():
						continue
					var probe := _new(PackedStringArray([c[1], c[2]]), game._match_rules(), game.lives_arg)
					_place(probe, name, up, gap, percent, wait)
					var t: int = _tick(name, probe, wait)
					if t >= 0:
						found = [up, gap, percent, wait, t]
	print("FILM scene ", name, " from %.1f s, height gap percent wait tick: " % (shown / 60.0), found)
	if found.is_empty():
		push_error("nothing found for " + name)
		return 0
	var sim: Sim = game.sim
	_place(sim, name, found[0], found[1], found[2], found[3])
	game.camera.reset(sim)
	game._look()
	game.hud.muted = true
	game._ticks = 99999
	game.at = 0
	game.feed = func(t: int) -> Array: return _row(name, found[3], sim, t)
	var happened: int = found[4]
	var n := 0
	var out := -1  # when he is out of the ground, or the results are open
	var opened := false
	while n < 700:
		await RenderingServer.frame_post_draw
		n += 1
		var since: int = game.at - 1 - happened
		if name < "5":
			var show: Dictionary = game.finisher._show
			if show.is_empty():
				if opened or since > 60:
					print("  the show is not there at ", since)
					break
				continue
			var t: int = sim.frame - int(show.open)
			if t >= 1 and not opened:
				opened = true
				print("  shown: torn ", show.torn, ", across ", show.across, ", crushed on floor ", show.flat, ", power ", show.power, ", pieces ", show.own.chunks.size())
			for k in 3:
				if t == [1, 9, 45][k]:
					_still(name, k)
			if t >= 105:
				break
			continue
		var marks: Array = {"5_glass": [10, 22, 44], "6_stuck": [4, 30, -1], "7_decisive": [110, 175, 250], "8_results": [-1, -1, -1]}[name]
		for k in 3:
			if marks[k] == since and since >= 0:
				_still(name, k)
		match name:
			"5_glass":
				if since == 10:
					print("  shows: ", game.ko_show._shows.map(func(s: Dictionary) -> Array: return [KoShow.Show.keys()[s.show], s.name, s.has("glass")]))
				if since >= 75:
					break
			"6_stuck":
				if out < 0 and since > 4 and sim.fighters[1].state != Fighter.State.STUCK:
					out = since
					print("  out of the ground after ", since)
				if out >= 0 and since == out + 6:
					_still(name, 2)
				if (out >= 0 and since >= out + 35) or since > 160:
					break
			"7_decisive":
				if since == 110:
					print("  decisive plays: ", game.decisive.plays(), " for ", game.decisive._who)
				if since >= 295:
					break
			"8_results":
				if since == 62:
					game._skip = true  # as Enter does from here
				if out < 0 and game.results != null:
					out = since
					print("  results open at ", since)
				if out >= 0:
					for k in 3:
						if since == out + [12, 45, 110][k]:
							_still(name, k)
					if since >= out + 125:
						break
	print("  ", n, " frames, winner ", sim.winner())
	return n
