extends SceneTree
## Both cameras over the same CPU matches, in numbers: no picture.
const Today := preload("res://_film/today.gd")
const V0 := preload("res://_film/v0.gd")
const V1 := preload("res://_film/v1.gd")
const V2 := preload("res://_film/v2.gd")
const V3 := preload("res://_film/v3.gd")
const V4 := preload("res://_film/v4.gd")
const V5 := preload("res://_film/v5.gd")
const V6 := preload("res://_film/v6.gd")
const CAMS := {"today": Today, "v0": V0, "v1": V1, "v2": V2, "v3": V3, "v4": V4, "v5": V5, "v6": V6}
var game: Node
const S := Fighter.State


func _initialize() -> void:
	DrawSize._slow = 9.0
	FighterSelect.levels.fill(9)
	_run()


static func edge(a: Rect2, b: Rect2) -> float:
	var d: Vector2 = (a.position - b.position).abs().max((a.end - b.end).abs())
	return maxf(d.x, d.y)


func _run() -> void:
	await process_frame
	var stats := {}
	for many: int in [2, 4]:
		for name: String in CAMS:
			stats["%d %s" % [many, name]] = {frames = 0, out = 0, longest = 0, spells = 0, hold_out = 0, jump = 0.0, jerk = 0.0, moved = 0.0, wide = 0.0, turns = 0, launched_out = 0, close = 0}
		for seed_value in range(1, 7 if many == 2 else 4):
			var names := PackedStringArray([["knight", "medjay"], ["ronin", "huscarl"], ["chief", "monk"]][seed_value % 3])
			if many == 4:
				names = PackedStringArray(["knight", "medjay", "ronin", "huscarl"])
			var id: String = ["swamp", "fjord", "temple"][seed_value % 3]
			var sim := Sim.new(many, seed_value, 3, Tuning.new(), null, names, id)
			var cams := {}
			for name: String in CAMS:
				cams[name] = CAMS[name].new()
			var log := {}
			for name: String in cams:
				cams[name].span = StageView.span(id)
				cams[name].reset(sim)
				log[name] = {was = cams[name].view, step = Vector3.ZERO, spell = {}, zoom = 0}
			var line := ""
			for k in 5400:
				var inputs := PackedInt32Array()
				for i in many:
					inputs.append(Bot.think(sim, i, Bot.Mode.FIGHT))
				sim.step(inputs)
				if sim.winner() != -1:
					break
				for e in sim.events:
					if e.type == "ko":
						line += " ko%d@%d" % [e.player, sim.frame]
				for f in sim.fighters:
					if f.launched == 1 and f.state_frame == 1 and f.state == S.TUMBLE and f.kb_speed > 8 * Fighter.SUB:
						line += " L%d" % sim.frame
					if f.state == S.LEDGE_HANG and f.state_frame == 1:
						line += " H%d" % sim.frame
				for name: String in cams:
					var cam: RefCounted = cams[name]
					var l: Dictionary = log[name]
					var st: Dictionary = stats["%d %s" % [many, name]]
					cam.follow(sim)
					st.frames += 1
					st.wide += cam.view.size.x
					var j: float = edge(l.was, cam.view)
					st.jump = maxf(st.jump, j)
					st.moved += j
					var step := Vector3(cam.view.get_center().x - l.was.get_center().x, cam.view.get_center().y - l.was.get_center().y, cam.view.size.x - l.was.size.x)
					st.jerk += (step - l.step).length()
					l.step = step
					l.was = cam.view
					var z: int = int(signf(step.z)) if absf(step.z) > 0.15 else 0
					if z != 0:
						if l.zoom != 0 and z != l.zoom:
							st.turns += 1
						l.zoom = z
					for i in many:
						var f: Fighter = sim.fighters[i]
						var body := Rect2(Vector2(f.x, f.y) / Fighter.SUB - Vector2(7, 40), Vector2(14, 40))
						var gone: bool = f.state in [S.OUT, S.RESPAWN] or cam.view.grow(0.2).encloses(body)
						var acts: bool = f.stun == 0 and f.hitlag == 0
						if not gone and not acts and cam.span.encloses(body):
							st.launched_out += 1
						if not f.state in [S.OUT, S.RESPAWN] and cam.span.encloses(body.grow(20.0)) and not cam.view.encloses(body.grow(20.0)):
							st.close += 1
						if not gone and acts:
							st.out += 1
							if cam.span.encloses(body):
								st.hold_out += 1
							l.spell[i] = int(l.spell.get(i, 0)) + 1
							if l.spell[i] == 1:
								st.spells += 1
							st.longest = maxi(st.longest, l.spell[i])
						else:
							l.spell[i] = 0
			print("MATCH %d players seed %d %s %s frames %d:%s" % [many, seed_value, id, names, sim.frame, line])
	for key: String in stats:
		var st: Dictionary = stats[key]
		var n: float = st.frames
		print("CAM %s: frames %d | can act and out %d (%d spells, longest %d; %d while the map would hold him) | launched and out %d (map would hold him) | under 20 px from the edge %d | largest edge move %.1f | mean move %.2f | mean change of motion %.3f | mean width %.0f | zoom turns %.1f a min" % [
			key, n, st.out, st.spells, st.longest, st.hold_out, st.launched_out, st.close, st.jump, st.moved / n, st.jerk / n, st.wide / n, st.turns * 3600.0 / n])
	await _stills()
	print("ALL DONE")
	quit()


func _start(map: String, who: Array, seed_value: int) -> void:
	game.count = who.size()
	for i in who.size():
		game.picks[i] = who[i]
	game.seed_value = seed_value
	game._set_stage(map)
	game._restart()


func _go(inputs: PackedInt32Array) -> void:
	game.sim.step(inputs)
	game._after_step()


func _bots() -> PackedInt32Array:
	var inputs := PackedInt32Array()
	for i in game.sim.fighters.size():
		inputs.append(Bot.think(game.sim, i, Bot.Mode.FIGHT))
	return inputs


func _shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % name)
	print("STILL %s sim %d count %d view %s" % [name, game.sim.frame, game.sim.start_left, game.camera.view])


func _stills() -> void:
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	for i in 90:
		await process_frame
	game._close_menu()
	_start("pyramid", ["knight", "medjay"], 3)
	print("span ", game.camera.span, " widest ", game.camera.widest())
	for at: int in [218, 140, 80]:
		while game.sim.start_left > at:
			_go(_bots())
		await _shot("a_start_%d" % at)
	var all: Array = ["knight", "huscarl", "shinobi", "medjay", "monk", "chief", "jaguar", "celtic_champion"]
	_start("pyramid", all, 5)
	var most := 0.0
	var sum := 0.0
	var n := 0
	var got := 0
	for k in 2400:
		_go(_bots())
		if game.sim.winner() != -1:
			break
		if game.sim.start_left == 0:
			most = maxf(most, game.camera.view.size.x)
			sum += game.camera.view.size.x
			n += 1
			if got < 2 and game.camera.view.size.x >= game.camera.widest() - 1.0 or k in [600, 1200]:
				got += 1 if not k in [600, 1200] else 0
				await _shot("b_eight_%d" % k)
	print("EIGHT widest seen %.0f mean %.0f over %d frames" % [most, sum / maxi(n, 1), n])
	for pair: Array in [["ronin", "huscarl"], ["knight", "ronin"]]:
		_start("pyramid", pair, 3)
		game.sim.start_left = 0
		var idle := PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL])
		for k in 60:
			_go(idle)
		var a: Fighter = game.sim.fighters[0]
		var b: Fighter = game.sim.fighters[1]
		var floor_x: int = (game.sim.stage.floor_left + game.sim.stage.floor_right) / 2
		a.x = floor_x
		a.facing = 1
		b.x = floor_x + 30 * Fighter.SUB
		for k in 80:
			_go(idle)
		var before: Rect2 = game.camera.view
		var hold: int = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT) if pair[0] == "ronin" else InputFrame.pack(InputFrame.SPECIAL, 0, 0)
		var small: float = 999.0
		var held := 0
		for k in 260:
			var press: bool = a.charge < 90 and k < 200
			if pair[0] == "ronin":
				press = a.charge < 62
			_go(PackedInt32Array([hold if press else InputFrame.NEUTRAL, InputFrame.NEUTRAL]))
			small = minf(small, game.camera.view.size.x)
			if b.hitlag > 0:
				held += 1
				if held == 1:
					print("GREAT %s lag %d kb %d charge %d move %s great %s" % [pair[0], b.hitlag, b.kb_speed, a.charge, a._now().name if a._now() != null else "-", game.camera._great(game.sim, 1)])
				if b.hitlag == 6:
					await _shot("c_great_%s" % pair[0])
		print("GREAT %s view before %.0f nearest %.0f frozen %d" % [pair[0], before.size.x, small, held])
