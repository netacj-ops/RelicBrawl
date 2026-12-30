extends GutTest
## The map's light on the fight (view/lighting.gd): one block a map, three levels, and nothing of it in the sim.

var _mode := 0
var _path := ""


func before_each() -> void:
	_mode = Lighting.mode
	_path = Lighting.path
	Lighting.path = ""  # nothing read or kept
	Lighting._loaded = true
	Lighting.mode = Lighting.FULL


func after_each() -> void:
	Lighting.mode = _mode
	Lighting.path = _path
	DrawSize.low = false
	Lighting.moving = true


func test_every_block_is_whole_and_keeps_the_fight_readable() -> void:
	for id: String in StageView.IDS:
		var m: Dictionary = Lighting.block(id)
		assert_false(m.is_empty(), id + " has its block")
		if m.is_empty():
			continue
		for key: String in Lighting.BASE:
			assert_true(m.has(key), "%s: %s, its own or the usual" % [id, key])
		for key: String in Lighting.BASE.cast:
			assert_true(m.cast.has(key), "%s: cast.%s" % [id, key])
		for key: String in Lighting.LIMITS:
			assert_between(float(m[key]), float(Lighting.LIMITS[key][0]), float(Lighting.LIMITS[key][1]), "%s: %s" % [id, key])
		assert_almost_eq(Vector2(m.dir[0], m.dir[1]).length(), 1.0, 0.05, id + ": a direction")
		assert_lt(float(m.dir[1]), 0.0, id + ": the light comes from above")
		assert_ne(signf(m.cast.lean), signf(m.dir[0]), id + ": the shadow falls away from the light")


func test_off_is_the_light_as_it_was() -> void:
	for id: String in StageView.IDS:
		var lit: Dictionary = Lighting.of(id)
		assert_eq(float(lit.strong), 1.0, id + ": full, the light by his form")
		assert_eq(lit.rim_dir, Lighting.block(id).dir, id + ": from the side the shadows fall away from")
	Lighting.mode = Lighting.OFF
	assert_eq(Lighting.of("colosseum"), StageView.info("colosseum").get("light", {}), "off")


func test_a_maps_own_source_breathes_without_a_jump() -> void:
	for id: String in StageView.IDS:
		for l: Dictionary in Lighting.sources(Lighting.block(id)):
			var last: float = Lighting.level_of(l, 0)
			for tick in range(1, 1200):
				var now: float = Lighting.level_of(l, tick)
				assert_between(now, 0.0, 1.0, id + ": a level")
				if absf(now - last) > 0.03:
					fail_test("%s: its light jumps at frame %d (%f to %f)" % [id, tick, last, now])
					return
				last = now
	var fire: Dictionary = Lighting.sources({"key": "#ffffff", "lights": [{"kind": "fire", "at": [10, 20], "reach": 100, "strength": 0.8, "wave": [0.5, 1.0, 1.0]}]})[0]
	assert_eq([fire.at, fire.far, fire.fire], [Vector2(20, 40), false, true], "a fire stands where it is drawn, in view px")
	assert_between(Lighting.level_of(fire, 17), 0.4, 0.8, "between its least and its most")


func test_simple_looks_at_no_outline_and_a_slow_pc_keeps_its_light() -> void:
	var castle: Dictionary = Lighting.block("castle")
	assert_eq(float(Lighting.key_light(castle, true).reach), 1.0, "full: the bands follow his outline")
	Lighting.mode = Lighting.SIMPLE
	var simple: Dictionary = Lighting.key_light(castle, false)
	assert_eq([float(simple.reach), float(simple.outline)], [0.0, 0.0], "no extra reads of his drawing")
	Lighting.mode = Lighting.FULL
	DrawSize.low = true
	assert_eq(Lighting.level(), Lighting.FULL, "the PC turned out slow: the light is the player's setting all the same")
	var game := _fight("malbork")
	var light: Lighting = game.lighting
	var sources: int = light._lights.size()
	watch_signals(light)
	for slow: bool in [false, true, false, true]:  # the picture's size steps down and up in the middle of a fight
		DrawSize.low = slow
		light._process(0.0)
		_run(game, 2)
		assert_eq([Lighting.level(), light._level, light._lights.size()], [Lighting.FULL, Lighting.FULL, sources], "the map keeps its light and its sources")
	assert_signal_not_emitted(light, "relit", "nothing on the map is lit anew by itself")
	Lighting.mode = Lighting.SIMPLE
	light._process(0.0)
	assert_signal_emitted(light, "relit", "the player's own change still is")


func _fight(stage: String) -> Node2D:
	var game: Node2D = load("res://view/main.tscn").instantiate()
	add_child_autofree(game)
	game.set_physics_process(false)
	game.seed_value = 7
	game.count = 2
	game._set_stage(stage)
	game._restart()
	game._close_menu()
	game.sim.start_left = 0
	return game


func _run(game: Node2D, frames: int) -> void:
	for n in frames:
		game._physics_process(1.0 / 60.0)


## A shader is built once more for meshes, and the far paintings are meshes: else the first change of level stops the fight.
func test_the_far_paintings_shaders_are_warmed_as_meshes() -> void:
	var made: Array[Material] = (autofree(Lighting.new()) as Lighting).warm(true)
	assert_eq(made.map(func(m: ShaderMaterial) -> Shader: return m.shader), [StageView._alive(Lighting.GRADE, false), StageView._alive(Lighting.SHARP, false),
			StageView._alive(Lighting.GRADE, true), StageView._alive(Lighting.SHARP, true)])
	var host: Node2D = add_child_autofree(Node2D.new())
	Transition.prime(host, made[0], true)
	assert_true(host.get_child(0) is Transition.Tri)
	assert_eq((host.get_child(0) as CanvasItem).material, made[0])


func test_in_a_fight_each_level_shows_what_it_should() -> void:
	var game := _fight("colosseum")
	var light: Lighting = game.lighting
	_run(game, 3)
	var body := game.frames[0].body.material as ShaderMaterial
	assert_eq(body.get_shader_parameter("strong"), 1.0, "the light by his form")
	assert_eq(body.get_shader_parameter("form_size"), game.frames[0]._map.get_size(), "with the light map of the sheet shown")
	var box: Rect2 = game.frames[0].body.region_rect
	assert_eq(body.get_shader_parameter("region"), Vector4(box.position.x, box.position.y, box.size.x, box.size.y), "his drawing's own box: no look into the next one")
	assert_true(light._shadows[0].visible and light._shadows[1].visible, "both stand: each has his shadow")
	assert_false(light._shadows[2].visible, "nobody there")
	assert_eq(light._shadows[0].position.y, game.sim.stage.floor_y / float(Fighter.SUB) * 2.0, "on the floor line")
	assert_eq(light.grade.shader, Lighting.GRADE, "the haze, the foreground and the corners, in the stage's own shader")
	assert_eq(game.stage.material, light.grade)
	assert_almost_eq((light.grade.get_shader_parameter("line") as Vector2).x * light.get_viewport_rect().size.y, (game.lighting.get_global_transform() * Vector2(0, 404)).y, 0.01, "the floor line, where it is on the screen")
	game.sim.fighters[0].ground = -1
	game.sim.fighters[0].y -= 40 * Fighter.SUB
	_run(game, 1)
	var low: float = _cast(light, "size")
	assert_eq(light._shadows[0].position.y, game.sim.stage.floor_y / float(Fighter.SUB) * 2.0, "in the air: his shadow stays on the floor")
	assert_lt(low, 1.0, "smaller")
	assert_lt(_cast(light, "dark"), float(Lighting.block("colosseum").cast.alpha), "and fainter")
	game.sim.fighters[0].y -= 40 * Fighter.SUB
	_run(game, 1)
	assert_lt(_cast(light, "size"), low, "the higher the smaller")
	Lighting.mode = Lighting.SIMPLE
	light._process(0.0)
	_run(game, 2)
	assert_true(light._shadows[0].visible and light._shadows[1].visible, "simple, in the middle of the fight: the same shadows")
	assert_false(bool((light._shadows[0].material as ShaderMaterial).get_shader_parameter("fine")), "by one read a px")
	assert_eq(light.grade.shader, Lighting.SHARP, "and the stage as it was")
	Lighting.mode = Lighting.OFF
	light._process(0.0)
	_run(game, 2)
	assert_null((game.frames[0].body.material as ShaderMaterial).get_shader_parameter("strong"), "off: the light as it was")
	assert_eq((game.frames[0].body.material as ShaderMaterial).get_shader_parameter("exposure"), StageView.info("colosseum").light.exposure)
	assert_true(light._shadows[1].visible, "and the shadows still")


func _cast(light: Lighting, key: String) -> float:
	return float((light._shadows[0].material as ShaderMaterial).get_shader_parameter(key))


func test_a_shadow_lies_on_what_is_under_him() -> void:
	var game := _fight("oldstones")
	var light: Lighting = game.lighting
	_run(game, 2)
	var f: Fighter = game.sim.fighters[0]
	var stage: Stage = game.sim.stage
	var p: Vector3i = stage.platforms[0]
	for ground: int in [1, -1]:  # on the platform, then over it
		f.state = Fighter.State.IDLE if ground > 0 else Fighter.State.AIR
		f.ground = ground
		f.x = p.x + 5 * Fighter.SUB
		f.y = p.z - (0 if ground > 0 else 20 * Fighter.SUB)
		game._place(0)
		light.follow(game.frames, game.sim)
		var s: Lighting.Shade = light._shadows[0]
		assert_true(s.visible)
		assert_eq(s.position.y, roundf(p.z * 2.0 / Fighter.SUB), "on the platform, not on the floor below")
		assert_almost_eq(((s.material as ShaderMaterial).get_shader_parameter("span") as Vector2).x, -10.0, 1.5, "cut at its edge")
		assert_eq(_cast(light, "deep"), Lighting.THIN, "nothing of it hangs under it")
	f.x = stage.floor_left - 20 * Fighter.SUB
	f.y = stage.floor_y - 20 * Fighter.SUB
	game._place(0)
	light.follow(game.frames, game.sim)
	assert_false(light._shadows[0].visible, "past the ledge there is no floor under him")


func test_a_hit_lights_the_fighters_for_a_moment() -> void:
	var game := _fight("castle")
	var light: Lighting = game.lighting
	_run(game, 2)
	var at: Vector2 = game.frames[0].position / 2.0 + Vector2(10, -30)
	var events: Array[Dictionary] = [{"type": "hit", "x": int(at.x * Fighter.SUB), "y": int(at.y * Fighter.SUB), "damage": 12, "hitlag": 4, "f": game.sim.frame}]
	light.heard(events, game.sim.frame)
	light.follow(game.frames, game.sim)
	var body := game.frames[0].body.material as ShaderMaterial
	assert_eq((body.get_shader_parameter("flash") as Color).a, 1.0, "at once, in full")
	assert_lt(((body.get_shader_parameter("flash_at") as Vector3) - Vector3(20, -60, Lighting.FLASH_REACH)).length(), 1.5, "where it landed, from his feet")
	var none: Array[Dictionary] = []
	light.heard(none, game.sim.frame + 40)
	light.follow(game.frames, game.sim)
	assert_eq((body.get_shader_parameter("flash") as Color).a, 0.0, "and gone")


func test_a_move_that_gives_light_lights_the_other_fighter_the_floor_and_the_map() -> void:
	var game := _fight("castle")
	var light: Lighting = game.lighting
	_run(game, 2)
	var f: Fighter = game.sim.fighters[0]
	assert_true(light.attack_light(game.frames, game.sim).is_empty(), "nobody glows")
	var key := "%s/%s" % [game.sim.fighter_names[0], f._moves.names[0]]
	Lighting._glows[key] = {"colour": "#a8d4ff", "at": [20, -40], "reach": 100, "strength": 0.5, "from": 2, "to": 30}
	f.state = Fighter.State.ATTACK
	f.move = 0
	f.state_frame = 1
	assert_true(light.attack_light(game.frames, game.sim).is_empty(), "not before its frames")
	f.state_frame = 2
	var glow: Dictionary = light.attack_light(game.frames, game.sim)
	assert_eq(float(glow.strength), 0.5, "what it shall come to")
	assert_gt(glow.at.x, game.frames[0].position.x, "before him, he faces right")
	light.follow(game.frames, game.sim)
	assert_lt(float(light._fire.strength), 0.2, "it comes in softly: no flash")
	var last: float = light._fire.strength
	for n in 12:
		light.follow(game.frames, game.sim)
		assert_lt(float(light._fire.strength) - last, 0.12, "no jump between two frames")
		last = light._fire.strength
	assert_gt(last, 0.45, "in full after its rise")
	var foe := game.frames[1].body.material as ShaderMaterial
	assert_gt((foe.get_shader_parameter("flash") as Color).a, 0.0, "on the other fighter")
	# on the map behind them: his light is a spot in the light picture, which every near map layer reads (stage_grade.gdshader)
	assert_eq(float(light.grade.get_shader_parameter("any_light")), 1.0, "the map's layers are told to read the light picture")
	assert_eq(light.grade.get_shader_parameter("lights"), light._buf.get_texture(), "and it is the one they read")
	assert_true(light._lamps.spots.any(func(spot: Array) -> bool: return (spot[2] as Color).b > (spot[2] as Color).r and (spot[0] as Vector2).x > 0.0), "his own blue light is in it, on the screen")
	f.state_frame = 30
	assert_true(light.attack_light(game.frames, game.sim).is_empty(), "the move gives none any more")
	light.follow(game.frames, game.sim)
	assert_between(float(light._fire.strength), last - 0.08, last - 0.01, "and its light dies away, no cut")
	for n in 45:
		light.follow(game.frames, game.sim)
	assert_true(light._fire.is_empty(), "gone")
	assert_false(light._lamps.spots.any(func(spot: Array) -> bool: return (spot[2] as Color).b > (spot[2] as Color).r), "and out of the picture: nothing lit, nothing there")
	Lighting.moving = false  # the light picture switched off: the same move, and the promise above does not hold
	light.show_stage("castle", game.sim.stage)
	f.state_frame = 12
	for n in 13:
		light.follow(game.frames, game.sim)
	assert_eq(float(light.grade.get_shader_parameter("any_light")), 0.0, "no light picture: the layers read nothing")
	assert_true(light._lamps.spots.is_empty(), "and nothing is in it")
	Lighting.moving = true
	light.show_stage("castle", game.sim.stage)
	light.forget()
	f.state_frame = 12
	light.follow(game.frames, game.sim)
	Lighting.mode = Lighting.SIMPLE
	light._process(0.0)
	light.follow(game.frames, game.sim)
	foe = game.frames[1].body.material as ShaderMaterial  # a new level gives him a new material
	assert_eq((foe.get_shader_parameter("flash") as Color).a, 0.0, "simple: none")
	Lighting._glows.erase(key)
	for name: String in Lighting._glows:
		if name != "_note":
			assert_true(FileAccess.file_exists("res://content/fighters/%s.json" % name.get_slice("/", 0)), name + ": a fighter there is")


## One light for all that the fighters throw: when another fighter's takes over, it does not slide across the map to him.
func test_the_attack_light_does_not_wander_between_two_fighters() -> void:
	Lighting.mode = Lighting.FULL
	var game := _fight("castle")
	var light: Lighting = game.lighting
	_run(game, 2)
	var kept: Dictionary = Lighting._glows.duplicate()
	var rest: int = game.sim.fighters[0].state
	for i in 2:
		var f: Fighter = game.sim.fighters[i]
		f.move = 0
		f.state_frame = 5
		Lighting._glows["%s/%s" % [game.sim.fighter_names[i], f._moves.names[0]]] = {"colour": "#ff8a34", "at": [0, -40], "reach": 100, "strength": 0.8, "from": 0, "to": 1000}
	var a: float = game.frames[0].position.x
	var b: float = game.frames[1].position.x
	assert_gt(absf(b - a), 60.0, "they stand apart")
	game.sim.fighters[0].state = Fighter.State.ATTACK
	for n in 15:
		light.follow(game.frames, game.sim)
	assert_almost_eq(float(light._fire.at.x), a, 2.0, "the first fighter's light, at him")
	assert_gt(float(light._fire.strength), 0.7, "in full")
	game.sim.fighters[0].state = rest  # his ends on the frame the other one's starts
	game.sim.fighters[1].state = Fighter.State.ATTACK
	var dark := false
	for n in 40:
		light.follow(game.frames, game.sim)
		var x: float = light._fire.at.x if not light._fire.is_empty() else b
		dark = dark or float(light._fire.get("strength", 0.0)) < 0.07
		assert_true(absf(x - a) < 3.0 or absf(x - b) < 3.0, "frame %d: at one of them, never between (%.0f)" % [n, x])
		if absf(x - b) < 3.0:
			assert_true(dark, "frame %d: it went out at the first before it rose at the second" % n)
	assert_almost_eq(float(light._fire.at.x), b, 2.0, "the second one's now")
	assert_gt(float(light._fire.strength), 0.7, "in full")
	Lighting._glows = kept


## A cloud before the sun: no map goes darker than to about 95 %, on the same slow curve. Fires breathe as they did.
func test_a_cloud_dims_no_map_deeper_than_to_95_in_100() -> void:
	for id: String in StageView.IDS:
		for l: Dictionary in Lighting.sources(Lighting.block(id)):
			if l.far:
				for tick in range(0, 2400, 7):
					assert_gt(0.55 + 0.45 * Lighting.level_of(l, tick) / maxf(float(l.strength), 0.01), 0.949, "%s at frame %d" % [id, tick])
	var sun: Dictionary = Lighting.sources({"key": "#ffffff", "lights": [{"kind": "sun", "at": [0, 0], "wave": [0.5, 1.0, 10.0]}]})[0]
	assert_almost_eq(Lighting.level_of(sun, 300), Lighting.CLOUD, 0.001, "its deepest")
	assert_almost_eq(Lighting.level_of(sun, 0), 1.0, 0.001, "its brightest")
	var fire: Dictionary = Lighting.sources({"key": "#ffffff", "lights": [{"kind": "fire", "at": [0, 0], "wave": [0.5, 1.0, 1.0]}]})[0]
	assert_lt(range(120).map(func(t: int) -> float: return Lighting.level_of(fire, t)).min(), 0.7, "a fire's own depth")


## What lives of a map (its sea, its clouds) was read too late for the picture's opening: under a fight that is seen it comes in
## softly, each still layer fading out over its living one, and once.
func test_what_lives_of_a_map_comes_in_softly_under_a_fight_that_is_seen() -> void:
	var game := _fight("fleet")
	var whole: int = game.stage.get_child_count()
	game.stage.show_stage("fleet", game.stage.platforms, true)
	var stood: int = game.stage.get_child_count()
	assert_lt(stood, whole, "it stands still without its loops")
	game._still = true
	game._warming = PackedStringArray(["knight"])
	game.sim.start_left = 60  # the count is seen, no screen over it
	for n in 2000:
		if not game._still:
			break
		game._come_alive()
		if game._still:
			await wait_frames(1)
	assert_false(game._still, "read")
	var layers: Array = game.stage.get_children()
	assert_eq(layers.size(), whole + stood, "each still layer is kept over its living one")
	assert_eq(layers.filter(func(l: Node2D) -> bool: return l.self_modulate.a < 0.2).size(), whole - stood, "the loops start unseen")  # the game's own _process may have read the last file a frame ago
	assert_false(game._come_alive(), "once")
	await wait_seconds(StageView.SOFT + 0.3)
	layers = game.stage.get_children()
	assert_eq(layers.size(), whole, "the still ones are gone")
	assert_true(layers.all(func(l: Node2D) -> bool: return l.self_modulate.a == 1.0), "all of it is there in full")
	game._warming.clear()
	game.stage.show_stage("fleet", game.stage.platforms, true)
	game.stage.show_stage("fleet", game.stage.platforms)
	assert_eq(game.stage.get_children().filter(func(l: Node2D) -> bool: return l.self_modulate.a == 1.0).size(), whole, "under a screen: complete at once")


## The recordings must not change: the same fight, with blows, ends in the same state at every level.
func test_the_sim_is_the_same_at_every_level() -> void:
	var sums := []
	var hits := 0
	for level: int in [Lighting.OFF, Lighting.SIMPLE, Lighting.FULL]:
		Lighting.mode = level
		var game := _fight("colosseum")
		for i in 2:
			game.sim.fighters[i].x = (225 + 30 * i) * Fighter.SUB
		for n in 240:
			game.inputs[0] = InputFrame.pack(InputFrame.ATTACK if n % 30 == 5 else 0, 0, 0)
			game.inputs[1] = InputFrame.pack(InputFrame.JUMP if n % 90 == 50 else 0, 0, 0)
			game.sim.step(game.inputs)
			game._after_step()
			for i in 2:
				game._place(i)
			game.lighting.follow(game.frames, game.sim)
		hits = game.sim.fighters[1].percent
		sums.append(game.sim.checksum())
		remove_child(game)
		game.queue_free()
	assert_gt(hits, 0, "blows landed")
	assert_eq(sums[0], sums[1], "off and simple")
	assert_eq(sums[0], sums[2], "off and full")


func test_the_setting_is_on_the_controls_screen() -> void:
	var real: String = Bindings.path
	Bindings.path = "user://test_lighting_%d.json" % OS.get_process_id()
	Bindings.load_file()
	var screen := ControlsScreen.new()
	add_child_autofree(screen)
	assert_eq(screen._choices("light"), [["Full", "Simple", "Off"], 0])
	screen._step("light", 1)
	assert_eq(Lighting.mode, Lighting.SIMPLE)
	screen._step("light", 1)
	assert_eq(Lighting.mode, Lighting.OFF)
	screen._step("light", 1)
	assert_eq(Lighting.mode, Lighting.FULL, "round and round")
	Bindings.path = real
	Bindings.load_file()


## The pool on the deck breathes with the sun by its strength alone: it was drawn anew as 48 polygons every step.
func test_the_pool_on_the_deck_is_drawn_once() -> void:
	var game := _fight("montsaintmichel")
	var light: Lighting = game.lighting
	await wait_process_frames(2)
	watch_signals(light._pool)
	_run(game, 30)
	await wait_process_frames(2)
	assert_signal_not_emitted(light._pool, "draw")
	assert_almost_eq(light._pool.self_modulate.a, Lighting.level_of(light._lights[0], Engine.get_physics_frames()) / float(light._lights[0].strength), 0.01)
