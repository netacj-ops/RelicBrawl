extends SceneTree
## About 20 s of a real match, computer against computer at level 9, Medjay against Knight: the stretch in which he shows the most of his moves.
## Game arguments: players=2 stage=colosseum cpu=1,2 lives=3
const WHO := ["medjay", "knight"]
const LENGTH := 1200
const SEEDS := 24
const MATCH := 5400
const STEP := 60
const SPECIALS := ["nspecial", "sspecial", "uspecial", "dspecial"]

var game: Node

func _init() -> void:
	_run()

func _begin(number: int) -> void:
	game.picks = PackedStringArray([WHO[0], WHO[1], WHO[0], WHO[1]])
	game._seed_given = true
	game.seed_value = number
	game._restart()
	game.effects.clear()
	game.sim.start_left = 0

func _sum(sim: Sim) -> String:
	return str(sim.fighters.map(func(f: Fighter) -> Array: return [f.x, f.y, f.state, f.state_frame, f.percent, f.lives]))

func _search(number: int) -> Dictionary:
	_begin(number)
	var sim: Sim = game.sim
	var rows: Array = []
	var sums: PackedStringArray = []
	var last := ""
	for n in MATCH:
		sums.append(_sum(sim))
		sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT, 9), Bot.think(sim, 1, Bot.Mode.FIGHT, 9)]))
		if sim.winner() != -1:
			break
		var f: Fighter = sim.fighters[0]
		var now: String = f._moves.names[f.move] if f.attacking() and f.move >= 0 and f.move < f._moves.names.size() else ""
		var row := {move = now if now != last else "", hits = 0, gone = f.state in [Fighter.State.OUT, Fighter.State.RESPAWN]}
		last = now
		for e: Dictionary in sim.events:
			row.hits += 1 if e.type == "hit" else 0
		rows.append(row)
	var best := {score = -1.0, seed = number}
	for from in range(0, rows.size() - LENGTH, STEP):
		var moves := {}
		var hits := 0
		var gone := 0
		for r: Dictionary in rows.slice(from, from + LENGTH):
			if r.move != "":
				moves[r.move] = moves.get(r.move, 0) + 1
			hits += r.hits
			gone += 1 if r.gone else 0
		var score: float = minf(hits, 25) * 0.4 - gone * 0.02
		for m: String in moves:
			score += 6.0 if m.trim_suffix("_air") in SPECIALS else 1.0
		if score > best.score:
			best = {score = score, seed = number, from = from, hits = hits, moves = moves, sum = sums[from]}
	return best

func _run() -> void:
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	for k in 3:
		await process_frame
	game._close_menu()
	FighterSelect.levels.fill(9)
	print("FILM both computers: ", game._is_cpu(0) and game._is_cpu(1), ", stage ", game.stage_id)
	var best := {score = -1.0}
	for n in range(1, SEEDS + 1):
		var got := _search(n)
		if got.score > best.score:
			best = got
	print("FILM ", best)
	if best.score < 0.0:
		quit(1)
		return
	_begin(best.seed)
	for n in best.from:
		game._advance()
	print("FILM the same match again: ", _sum(game.sim) == best.sum)
	game.camera.reset(game.sim)
	var seen := {}
	for n in LENGTH:
		await physics_frame
		var f: Fighter = game.sim.fighters[0]
		var now: String = f._moves.names[f.move] if f.attacking() and f.move >= 0 and f.move < f._moves.names.size() else ""
		if now != "" and not seen.has(now) and f.state_frame >= 9:
			seen[now] = n
			await process_frame
			DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
			root.get_texture().get_image().save_png("res://_film/out/stills/%02d_%s.png" % [seen.size(), now])
	print("FILM shown: ", seen)
	quit()
