extends SceneTree
# What going back costs with 2, 4 and 8 fighters, and stills of eight at the fire and in the fight.
const OUT := "res://_film/out/stills"
const WHO := ["knight", "huscarl", "shinobi", "medjay", "monk", "chief", "jaguar", "celtic_champion"]
var game: Node2D
var hub: Dictionary
var guests: Array[NetGame] = []
func _init() -> void:
	_run()
func cost(n: int, lag: int) -> void:
	var seats := PackedInt32Array()
	for k in n: seats.append(0 if k < n / 2 else n / 2)
	var page := PackedInt32Array()
	for k in n: page.append(0 if k < n / 2 else 1)
	var h := LoopbackTransport.hub(9, lag, 2, 5)
	var r: Array[Rollback] = []
	var nets: Array[LoopbackTransport] = []
	for s in 2:
		var sim := Sim.new(n, 7, 99, Tuning.from_file(), Moves.from_file(), PackedStringArray(WHO.slice(0, n)), "steppe")
		sim.start_left = 0
		r.append(Rollback.new(sim, 0 if s == 0 else n / 2, 1, page))
		r[s].bot = Bot.think.bind(Bot.Mode.FIGHT)
		nets.append(LoopbackTransport.new(h, s))
	var took: Array[int] = []
	for t in 2400:
		LoopbackTransport.step(h)
		for s in 2:
			var ins := PackedInt32Array()
			for p: int in r[s].locals: ins.append(Bot.think(r[s].sim, p, Bot.Mode.FIGHT))
			var a: int = Time.get_ticks_usec()
			for m: Array in nets[s].poll(): r[s].read_packet(m[0] * n / 2, m[1])
			r[s].tick(ins[0], ins.slice(1))
			took.append(Time.get_ticks_usec() - a)
			r[s].take_events(); r[s].take_withdrawn()
			for o in nets[s].peers(): nets[s].send(o, r[s].make_packet(o * n / 2))
	took.sort()
	var sum := 0
	for v in took: sum += v
	print("M rollback n=%d one way %d frames: tick mean %d p50 %d p99 %d max %d us, rollbacks %d, frame %d, desync %s" % [n, lag, sum / took.size(), took[took.size() / 2], took[took.size() * 99 / 100], took[-1], r[0].rollbacks, r[0].sim.frame, r[0].desync])
func go(n: int) -> void:
	for k in n:
		LoopbackTransport.step(hub)
		for g in guests:
			if g.over == "": g.tick(InputFrame.NEUTRAL, PackedInt32Array(g.more.map(func(_o: Dictionary) -> int: return InputFrame.NEUTRAL)))
		await process_frame
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT.path_join(name + ".png"))
func pick(p: int, id: String) -> void:
	var c: FighterSelect = game.chooser
	c.hold(p, c._tile(c._ids.find(id)).get_center())
	c.drop(p)
func _run() -> void:
	for c: Array in [[2, 4], [4, 4], [8, 1], [8, 4], [8, 7]]: cost(c[0], c[1])
	Rumble._loaded = true
	Rumble.on = false
	DirAccess.make_dir_recursive_absolute(OUT)
	hub = LoopbackTransport.hub(5, 2, 1, 0)
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	game.invites = true
	await go(3)
	game._close_menu()
	for k in 3: InputReader.seats[k] = 71 + k
	game._pick_fighters(game._pick_stage)
	await go(100)
	game._open_camp(LoopbackTransport.new(hub, 0))
	await go(120)
	await shot("1_three_wait")
	for s in [1, 2]:
		var g := NetGame.new(Tuning.from_file(), Moves.from_file(), LoopbackTransport.new(hub, s), Bot.think.bind(Bot.Mode.FIGHT))
		g.fighter = WHO[s + 2]
		g.player_name = ["Cy", "Dee"][s - 1]
		for k in [2, 1][s - 1]: g.more.append({"fighter": WHO[5 + k + s % 2], "name": "", "alt": -1})
		guests.append(g)
		await go(120)
	await shot("2_eight")
	for k in 3: pick(k, WHO[k])
	await go(60)
	await shot("3_eight_ready")
	game.chooser.confirm()
	await go(60)
	await shot("4_maps")
	game.picker.chosen.emit("steppe")
	await go(700)
	await shot("5_fight")
	quit()
