extends SceneTree
## Stills, a tick each: the Jarl's body slam with him (air too), him stuck in the floor, his up tilt and down smash with the hit areas, held smashes.
const S := Fighter.SUB
const N := 0
var game: Node

func _init() -> void:
	_run()

func _start(who: Array, gap: int) -> Sim:
	game._seed_given = true
	game.seed_value = 3
	game.count = 2
	for i in 2:
		game.picks[i] = who[i]
	game._restart()
	var sim: Sim = game.sim
	sim.start_left = 0
	var mid: int = (sim.stage.floor_left + sim.stage.floor_right) / 2
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = mid + (i * 2 - 1) * gap * S / 2
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = Fighter.State.IDLE
		f.facing = 1 - i * 2
	game.camera.reset(sim)
	for k in 30:
		await process_frame
	return sim

func _shoot(name: String, ticks: int, areas := false) -> void:
	for k in ticks:
		await process_frame
		var img := root.get_texture().get_image()
		var f: Fighter = game.sim.fighters[0]
		if areas and f._now() != null:
			var z: float = game.frames[0].get_global_transform_with_canvas().get_scale().x * game.VIEW_SCALE
			var at: Vector2 = game.frames[0].get_global_transform_with_canvas().origin * (img.get_width() / float(root.get_visible_rect().size.x))
			z *= img.get_width() / float(root.get_visible_rect().size.x)
			for h: Moves.Hitbox in f._now().hitboxes:
				if f.state_frame < h.first or f.state_frame > h.last:
					continue
				for q in 40:
					var p := Vector2(h.x, h.y).lerp(Vector2(h.x2, h.y2), 0.0 if q % 2 == 0 else 1.0) + Vector2.from_angle(q * TAU / 40.0) * h.r
					img.fill_rect(Rect2i(Vector2i(at + Vector2(p.x * f.facing, p.y) * z), Vector2i(3, 3)), Color.RED)
		img.save_png("res://_film/out/stills/%s_%02d.png" % [name, k])

func _run() -> void:
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	for k in 3:
		await process_frame
	game._close_menu()
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	DrawSize.held = true
	DrawSize.low = false
	game._set_stage("montsaintmichel")
	for foe: String in ["pirate", "knight"]:
		var sim: Sim = await _start(["huscarl", foe], 27)
		var f: Fighter = sim.fighters[0]
		f._start_special(f._moves.names.find("lift"))
		f.partner = 2
		sim.fighters[1].state = Fighter.State.HELD
		sim.fighters[1].partner = 1
		await _shoot("slam_" + foe, 40)
		sim = await _start(["huscarl", foe], 60)
		sim.fighters[1].state = Fighter.State.STUCK
		sim.fighters[1].stun = 300
		await _shoot("stuck_" + foe, 3)
	for move: String in ["utilt", "dsmash", "dash_attack"]:
		var sim: Sim = await _start(["pirate", "knight"], 150)
		sim.fighters[0]._start_attack(Moves.id_of(move), 1)
		await _shoot(move, 26, true)
	for move: String in ["fsmash", "usmash", "dsmash"]:
		var sim: Sim = await _start(["pirate", "knight"], 150)
		var f: Fighter = sim.fighters[0]
		f._start_attack(Moves.id_of(move), 1)
		for k in 30:
			if f.state_frame >= f._now().charge:
				f.state_frame = f._now().charge
				f.charge = maxi(f.charge, 1) + 1
			await process_frame
			if k > 14 and k % 3 == 0:
				root.get_texture().get_image().save_png("res://_film/out/stills/hold_%s_%02d.png" % [move, k])
	quit()
