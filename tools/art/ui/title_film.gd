extends SceneTree
## Shots for the title (view/title_screen.gd FILM): stretches of real matches, level 9 CPU against level 9 CPU, without the HUD, 30 pictures a second, lossless.
## Runs on GitHub as a film, with cpu=1,2 players=2 at 960x540. ffmpeg then joins the shots: libtheora, yuv444p (4:2:0 greys single red and gold dots), -q:v 7.
## name, stage, the two, lives, what is wanted, frames before it, frames after it
const SHOTS := [
	["minotaur", "colosseum", "legionary,huscarl", 3, "bull_charge", 62, 158],
	["ronin", "montsaintmichel", "ronin,immortal", 3, "spirits", 0, 220],
	["finish", "castle", "han_vanguard,chief", 1, "finish", 110, 92]]
const KNOWN := {"ronin": {"seed": 14, "at": 1660}, "finish": {"seed": 50, "at": 3382}}  # found by an earlier search
const NEARER := 1.4
const SPIRITS := {"ronin": ["ftilt", "utilt", "fair"], "immortal": ["fsmash", "usmash", "dsmash", "uair", "lion", "saluki", "saker"]}
const S := Fighter.State
const MATCH := 3 * 60 * 60
var game: Node


func _initialize() -> void:
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	_run.call_deferred()


func _run() -> void:
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.set_process_unhandled_key_input(false)
	for k in 3:
		await process_frame
	game.set_physics_process(false)
	FighterSelect.levels.fill(9)
	DrawSize.held = true
	Lighting.only = Lighting.FULL
	Finisher.force = true
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	print("CPU ", game._is_cpu(0), game._is_cpu(1))
	for shot: Array in SHOTS:
		var found: Array = []
		if KNOWN.has(shot[0]):
			await _film(shot, KNOWN[shot[0]], 0)
			continue
		var until: int = Time.get_ticks_msec() + 150000
		var s := 0
		while Time.get_ticks_msec() < until:
			var threads: Array[Thread] = []
			for k in 3:
				s += 1
				_start(shot, s)
				threads.append(Thread.new())
				threads[-1].start(_look_for.bind(game.sim, s, shot))
			for t in threads:
				found.append_array(t.wait_to_finish())
		found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score)
		print("SEARCHED ", shot[0], " ", s, " matches, ", found.size(), " found; best ", found.slice(0, 4))
		var done := 0
		for f: Dictionary in found.slice(0, 25):
			if done < 2 and await _film(shot, f, done):
				done += 1
	quit()


func _start(shot: Array, number: int) -> void:
	var who: PackedStringArray = shot[2].split(",")
	if game.stage_id != shot[1]:
		game._set_stage(shot[1])
	game._seed_given = true
	game.seed_value = number
	game.count = 2
	game.lives_arg = shot[3]
	for i in 2:
		game.picks[i] = who[i]
	game._restart()
	game.sim.start_left = 0


## The Legionary's third beast has hit: his next is the minotaur, as after three hits in a fight.
func _wake(sim: Sim, shot: Array) -> void:
	if shot[0] == "minotaur" and sim.frame == 150:
		sim.fighters[0].charges = Fighter.CHARGES - 3


func _look_for(sim: Sim, number: int, shot: Array) -> Array:
	var rows: Array = []  # per frame [worth, may be shown, wanted]
	var last := ["", ""]
	for n in MATCH:
		var inputs := PackedInt32Array([0, 0])
		for i in 2:
			inputs[i] = Bot.think(sim, i, Bot.Mode.FIGHT, 9)
		_wake(sim, shot)
		sim.step(inputs)
		if sim.winner() != -1:
			break
		var worth := 0.0
		var fine := true
		var want := false
		for i in 2:
			var f: Fighter = sim.fighters[i]
			var x: float = float(f.x - sim.stage.floor_left) / Fighter.SUB
			fine = fine and f.state not in [S.OUT, S.RESPAWN, S.LEDGE_HANG] and x > -10.0 and f.x < sim.stage.floor_right + 10 * Fighter.SUB and absi(f.x - sim.fighters[1 - i].x) < 230 * Fighter.SUB
			var now := ""
			if f.state in [S.ATTACK, S.AIR_ATTACK, S.SPECIAL] and f.move >= 0 and f.move < f._moves.names.size():
				now = String(f._moves.names[f.move])
			if now != last[i] and now != "":
				worth += 0.5
				if shot[4] == "spirits" and now in SPIRITS[shot[2].get_slice(",", i)]:
					worth += 3.0 if i == 0 else 1.5
					want = want or i == 0
				want = want or i == 0 and now == shot[4]
			last[i] = now
		for e: Dictionary in sim.events:
			if e.type == "hit":
				worth += 1.2
		rows.append([worth, fine, want])
	var out: Array = []
	var n: int = rows.size()
	if shot[4] == "finish":
		if sim.winner() in [0, 1]:
			out.append({"seed": number, "at": n, "score": (3.0 if sim.winner() == 0 else 0.0) + _worth(rows, n - 150, n)})
		return out
	for at in n:
		if not rows[at][2] and shot[5] > 0 or shot[5] == 0 and at % 20 != 0:
			continue
		var from: int = at - int(shot[5])
		var to: int = at + int(shot[6])
		if from < 160 or to >= n:
			continue
		var fine := true
		for k in range(from, to):
			fine = fine and rows[k][1]
		if fine:
			out.append({"seed": number, "at": at, "score": _worth(rows, from, to)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score)
	return out.slice(0, 1)


func _worth(rows: Array, from: int, to: int) -> float:
	var sum := 0.0
	var quiet := 0
	var lull := 0
	for k in range(maxi(from, 0), to):
		sum += rows[k][0]
		quiet = 0 if rows[k][0] > 0.0 else quiet + 1
		lull = maxi(lull, quiet)
	return sum - maxf(lull - 45, 0.0) * 0.2


func _film(shot: Array, f: Dictionary, k: int) -> bool:
	var at: int = f.at
	if shot[4] == "finish":  # where the blow opens
		_start(shot, f.seed)
		at = -1
		for n in int(f.at) + 30:
			game._advance()
			if not game.finisher._show.is_empty():
				at = n
				break
		print("FINISH seed ", f.seed, " end ", f.at, " opens ", at)
		if at < 120:
			return false
	_start(shot, f.seed)
	for n in at - int(shot[5]) - 2:
		_wake(game.sim, shot)
		game._advance()
	game.set_physics_process(true)
	var dir := "res://_film/raw_%s_%d" % [shot[0], k]
	DirAccess.make_dir_recursive_absolute(dir)
	game.hud.offset = Vector2(0, 5000)
	var near: float = NEARER
	var mid := Vector2(-1, -1)
	for n in int(shot[5]) + int(shot[6]) + 2:
		near = lerpf(near, 1.0 if not game.finisher._show.is_empty() or game.sim.winner() != -1 else NEARER, 0.1)
		var to: Vector2 = (game.frames[0].global_position + game.frames[1].global_position) / 2.0 - Vector2(0, 70)
		mid = to if mid.x < 0.0 else mid.lerp(to, 0.06)
		var at_view := Vector2(480, 300) - mid * near
		root.canvas_transform = Transform2D(0.0, Vector2(near, near), 0.0, at_view.clamp(Vector2(960, 540) * (1.0 - near), Vector2.ZERO))
		DrawSize.low = false
		await process_frame
		if n >= 2 and n % 2 == 0:
			root.get_texture().get_image().save_png("%s/%04d.png" % [dir, n / 2 - 1])
	game.set_physics_process(false)
	root.canvas_transform = Transform2D.IDENTITY
	var out: Array = []
	var ok: int = OS.execute("ffmpeg", ["-y", "-loglevel", "error", "-framerate", "30", "-i", ProjectSettings.globalize_path(dir) + "/%04d.png", "-c:v", "libx264rgb", "-qp", "0", "-preset", "medium",
			ProjectSettings.globalize_path("res://_film/out/stills/%s_%d.mkv" % [shot[0], k])], out, true)
	print("FILMED ", shot[0], " ", k, " ", f, " at ", at, " ffmpeg ", ok, " ", out)
	return true
