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
	light.heard(none, game.sim.frame + 40)  # cut off in full, as no hit's light is in a fight: it does not go out in one picture
	var last := 1.0
	for n in Lighting.BLEND:
		light.follow(game.frames, game.sim)
		var now: float = (body.get_shader_parameter("flash") as Color).a
		assert_almost_eq(last - now, 1.0 / Lighting.BLEND, 0.001, "frame %d: it falls steadily" % n)
		last = now
	assert_eq(last, 0.0, "and gone")


func test_a_move_that_gives_light_lights_the_other_fighter_the_floor_and_the_map() -> void:
	var game := _fight("castle")
	var light: Lighting = game.lighting
	_run(game, 2)
	var f: Fighter = game.sim.fighters[0]
	assert_true(light.attack_light(game.frames, game.sim).is_empty(), "nobody glows")
	light.wave = {at = Vector2(300, 200), way = Vector2.RIGHT, age = 4.0, size = 1.0, light = Color.WHITE}
	assert_eq(light.attack_light(game.frames, game.sim).get("src"), "wave", "a finishing blow's front is a light like theirs")
	light.follow(game.frames, game.sim)
	assert_true(light._fires.has("wave"), "and is shown")
	light.wave = {}
	light._fires = {}
	light._fire = {}
	light._one = {}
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


## The painting's own light swells by itself too: on no map by more than StageView.SWELL, darkest to brightest, round its old middle.
func test_the_paintings_own_light_swells_by_little() -> void:
	var some := 0
	for id: String in StageView.IDS:
		for l: Dictionary in StageView.layers(id):
			if l.has("alive") and (l.alive as Dictionary).has("light"):
				some += 1
				var own: Array = l.alive.light
				assert_lt(StageView.swell(own, 1.0) - StageView.swell(own, 0.0), StageView.SWELL + 0.001, id)
				assert_almost_eq(StageView.swell(own, 0.5), (float(own[0]) + float(own[1])) * 0.5, 0.001, id + ": its middle")
	assert_gt(some, 5, "maps with such a light")
	assert_eq([StageView.swell([0.0, 0.04, 100], 0.0), StageView.swell([0.0, 0.04, 100], 1.0)], [0.0, 0.04], "a small one keeps its own")


## What lives of a map was read too late for the picture's opening and comes in under the count: the light is not set anew
## (its haze and foreground shade were off for a picture) and the layers stand at the game's frame, not at 0.
func test_what_lives_of_a_map_comes_in_without_a_jump_of_the_light() -> void:
	var game := _fight("fleet")
	_run(game, 40)
	var whole: int = game.stage.get_child_count()
	var line: Variant = game.lighting.grade.get_shader_parameter("line")
	var sources: Array = game.lighting._lights
	game.stage.show_stage("fleet", game.stage.platforms, true)
	assert_lt(game.stage.get_child_count(), whole, "it stands still without its loops")
	game._still = true
	game._warming = PackedStringArray(["knight"])
	game.sim.start_left = 60  # the count is seen, no screen over it
	for n in 2000:
		if not game._still:
			break
		game._come_alive()
		if game._still:
			await wait_frames(1)
	game._warming.clear()
	assert_false(game._still, "read")
	assert_eq(game.stage.get_children().filter(func(l: Node2D) -> bool: return not l.leaving).size(), whole, "all of it is there")
	assert_eq(game.lighting.grade.get_shader_parameter("line"), line, "the floor line of the haze stays")
	assert_same(game.lighting._lights, sources, "the light was not set anew")
	assert_eq(game.stage.get_children().map(func(l: Node) -> int: return l._f).max(), game.sim.frame, "the layers stand at the game's frame")
	assert_false(game._come_alive(), "once")


## Each fighter's light is eased by itself, where it is: a short strong one neither puts out a steady one nor slides over from it.
func test_a_short_light_beside_a_steady_one_adds_to_it() -> void:
	Lighting.mode = Lighting.FULL
	var game := _fight("castle")
	var light: Lighting = game.lighting
	_run(game, 2)
	var kept: Dictionary = Lighting._glows.duplicate()
	var rest: int = game.sim.fighters[1].state
	var a: float = game.frames[0].position.x
	var b: float = game.frames[1].position.x
	assert_gt(absf(b - a), 60.0, "they stand apart")
	for i in 2:
		var f: Fighter = game.sim.fighters[i]
		f.move = 0
		f.state_frame = 5
		Lighting._glows["%s/%s" % [game.sim.fighter_names[i], f._moves.names[0]]] = {"colour": "#ff8a34", "at": [0, -40], "reach": 100, "strength": 0.3, "from": 0, "to": 1000}
	game.sim.fighters[0].state = Fighter.State.ATTACK
	for n in 30:
		light.follow(game.frames, game.sim)
	assert_almost_eq(float(light._fires["0/body"].strength), 0.3, 0.02, "the steady one")
	Lighting._glows["%s/%s" % [game.sim.fighter_names[1], game.sim.fighters[1]._moves.names[0]]].strength = 0.7
	if game.sim.fighter_names[0] == game.sim.fighter_names[1]:
		pending("a mirror match: one rule for both")
		Lighting._glows = kept
		return
	var most := 0.0
	for n in 60:
		game.sim.fighters[1].state = Fighter.State.ATTACK if n < 5 else rest  # five frames of it
		light.follow(game.frames, game.sim)
		var total := 0.0
		for l: Dictionary in light._fires.values():
			total += float(l.strength)
			assert_true(absf(l.at.x - a) < 3.0 or absf(l.at.x - b) < 3.0, "frame %d: each at its own fighter (%.0f)" % [n, l.at.x])
		assert_gt(total, 0.28, "frame %d: never darker than the steady one alone" % n)
		assert_almost_eq(float(light._fires["0/body"].strength), 0.3, 0.02, "frame %d: the steady one stays" % n)
		most = maxf(most, total)
	assert_gt(most, 0.6, "the short one came on top")
	assert_eq(light._fires.keys(), ["0/body"], "and is gone")
	assert_eq([light._fire.src, light._fire.at, light._fire.strength], ["0/body", light._fires["0/body"].at, light._fires["0/body"].strength], "the floor has the strongest")
	Lighting._glows = kept


## A body shows one light: the one that reaches it most. A stronger one far off does not take a near one from it, not for a picture.
func test_a_far_strong_light_takes_no_near_one_from_a_body() -> void:
	Lighting.mode = Lighting.FULL
	var game := _fight("castle")
	var light: Lighting = game.lighting
	_run(game, 2)
	var kept: Dictionary = Lighting._glows.duplicate()
	if game.sim.fighter_names[0] == game.sim.fighter_names[1]:
		pending("a mirror match: one rule for both")
		return
	game.frames[1].position = game.frames[0].position + Vector2(200.0, 0.0)
	var rest: int = game.sim.fighters[1].state
	for i in 2:
		var f: Fighter = game.sim.fighters[i]
		f.move = 0
		f.state_frame = 5
		Lighting._glows["%s/%s" % [game.sim.fighter_names[i], f._moves.names[0]]] = {"colour": "#ff8a34" if i == 0 else "#a8d4ff", "at": [0, -20], "reach": 120, "strength": 0.6 if i == 0 else 0.8, "from": 0, "to": 1000}
	game.sim.fighters[0].state = Fighter.State.ATTACK
	var body := game.frames[0].body.material as ShaderMaterial
	for n in 30:
		light.follow(game.frames, game.sim)
	assert_almost_eq(body.get_shader_parameter("flash").a, 0.6, 0.02, "his own steady light on him")
	var last: float = body.get_shader_parameter("flash").a
	var at: Vector3 = body.get_shader_parameter("flash_at")
	for n in 60:
		game.sim.fighters[1].state = Fighter.State.ATTACK if n < 5 else rest  # five frames of the stronger one, 200 px away
		light.follow(game.frames, game.sim)
		var now: float = body.get_shader_parameter("flash").a
		assert_lt(absf(now - last), 0.1, "frame %d: no step on his body (%.2f to %.2f)" % [n, last, now])
		assert_lt((body.get_shader_parameter("flash_at") as Vector3).distance_to(at), 1.0, "frame %d: from the same place" % n)
		last = now
	assert_almost_eq(last, 0.6, 0.02)
	Lighting._glows = kept


## Two lights of about one strength beside a body, one a sword's fire that flickers (`own`: it lights the bodies itself): the other
## one's light on the body stays. And where the choice does change, hit or attack, it goes over in a few frames.
func test_a_bodys_light_does_not_blink_between_two() -> void:
	var light: Lighting = autofree(Lighting.new())
	var chest := Vector2(100.0, 200.0)
	var sun := {at = Vector2(100.0, 180.0), colour = Color("#ffd27a"), strength = 0.6, reach = 120.0, own = false, flicker = false, base = 0.6}
	var last := 0.6
	for n in 120:
		var sword := {at = Vector2(140.0, 170.0), colour = Color("#ff5a2a"), strength = 0.62 * (1.0 - 0.07 * (0.5 + 0.5 * sin(n * 0.31) * sin(n * 0.113))), reach = 150.0, own = true, flicker = true}
		light._fires = {"0/body": sun, "1/body": sword}
		var now: float = light._lit_by(0, chest, 0.0).strength
		assert_lt(absf(now - last), 0.1, "frame %d (%.2f to %.2f)" % [n, last, now])
		last = now
	assert_almost_eq(last, 0.6, 0.001, "the sun's, all along")
	light._fires = {"0/body": sun}
	light._flash = {at = Vector2(300.0, 200.0), colour = Lighting.WARM, strength = 1.0}
	for n in 3:
		assert_eq(light._lit_by(0, chest, 1.0).src, "0/body", "a hit far off: the near light stays on him")
	light._flash.at = Vector2(110.0, 190.0)
	var steps := []
	for n in 12:  # a hit beside him, stronger: it wins, over BLEND frames, and the sun comes back the same way as it dies
		var shown: Dictionary = light._lit_by(0, chest, 1.0 if n < 6 else 0.0)
		steps.append(absf(float(shown.strength) - last))
		last = shown.strength
	assert_lt(steps.max(), 0.1, "no step into the hit's light or out of it: %s" % [steps])
	assert_almost_eq(last, 0.6, 0.001, "the sun's again")
	light._fires = {}
	light._shown = []
	assert_eq(float(light._lit_by(0, chest, 1.0).strength), 1.0, "on a body without a light a hit's is there at once")


## The floor under an attack's light, and the map where it has no lights of its own, have room for one light: when two compete it
## goes over from one to the other in a few frames and never jumps.
func test_the_floors_and_the_maps_one_light_does_not_jump_between_two() -> void:
	Lighting.mode = Lighting.FULL
	Lighting.moving = false  # as with ?off=moving: every fight map has lights of its own, and with them the attack's is in the light picture
	var game := _fight("castle")
	var light: Lighting = game.lighting
	_run(game, 2)
	assert_true(light._lights.is_empty(), "without the map's own lights the glow is the attack's")
	if game.sim.fighter_names[0] == game.sim.fighter_names[1]:
		pending("a mirror match: one rule for both")
		return
	var kept: Dictionary = Lighting._glows.duplicate()
	game.frames[1].position = game.frames[0].position + Vector2(200.0, 0.0)
	var rest: int = game.sim.fighters[1].state
	for i in 2:
		var f: Fighter = game.sim.fighters[i]
		f.move = 0
		f.state_frame = 5
		Lighting._glows["%s/%s" % [game.sim.fighter_names[i], f._moves.names[0]]] = {"colour": "#ff8a34" if i == 0 else "#a8d4ff", "at": [0, -20], "reach": 120, "strength": 0.6 if i == 0 else 0.8, "from": 0, "to": 1000}
	game.sim.fighters[0].state = Fighter.State.ATTACK
	for n in 30:
		light.follow(game.frames, game.sim)
	var last: float = light._fire.strength
	var at: Vector2 = light._fire.at
	var glow: float = (light.grade.get_shader_parameter("glow") as Vector4).w
	assert_almost_eq(last, 0.6, 0.02, "the steady one")
	assert_almost_eq(glow, 0.55 * last, 0.001, "on the map too")
	var moved := 0.0
	for spell: Array in [[5, 30], [40, 40]]:  # the stronger one for five frames, then for long
		for n: int in int(spell[0]) + int(spell[1]):
			game.sim.fighters[1].state = Fighter.State.ATTACK if n < int(spell[0]) else rest
			light.follow(game.frames, game.sim)
			assert_lt(absf(float(light._fire.strength) - last), 0.1, "frame %d: no step in its strength" % n)
			assert_lt(absf((light.grade.get_shader_parameter("glow") as Vector4).w - glow), 0.1, "frame %d: nor on the map" % n)
			assert_lt((light._fire.at as Vector2).distance_to(at), 200.0 / Lighting.BLEND + 1.0, "frame %d: it goes over, it does not jump there" % n)
			moved = maxf(moved, absf(light._fire.at.x - game.frames[0].position.x))
			last = light._fire.strength
			at = light._fire.at
			glow = (light.grade.get_shader_parameter("glow") as Vector4).w
	assert_gt(moved, 190.0, "the stronger one had it while it lasted")
	assert_almost_eq(light._fire.at.x, game.frames[0].position.x, 1.0, "and the steady one has it again")
	Lighting._glows = kept


## What lives of a map came in under a fight that is seen: only the far painting is kept twice, the still one fading out over the
## living one; a glow or a mist kept twice gave twice its light. The loops fade in, and the painting stays whole under them.
func test_what_lives_of_a_map_comes_in_softly() -> void:
	var game := _fight("fleet")
	var whole: int = game.stage.get_child_count()
	game.stage.show_stage("fleet", game.stage.platforms, true)
	var loops: int = whole - game.stage.get_child_count()
	assert_gt(loops, 0, "it stands still without its loops")
	game.stage.show_stage("fleet", game.stage.platforms, false, true)
	var layers: Array = game.stage.get_children()
	assert_eq(layers.size(), whole + 1, "one layer is there twice")
	var twice: Array = layers.filter(func(l: Node2D) -> bool: return l.leaving)
	assert_eq(twice.size(), 1)
	assert_eq(twice[0].tex.resource_path.get_file(), "far.png", "the still far painting")
	assert_eq(twice[0].get_index(), 1, "over the living one")
	assert_eq(float(twice[0].material.get_shader_parameter("fade")), 1.0, "in full at first")
	assert_eq(layers.filter(func(l: Node2D) -> bool: return not l.loop.is_empty() and float(l.material.get_shader_parameter("fade")) == 0.0).size(), loops, "the loops start unseen")
	assert_true(layers.all(func(l: Node2D) -> bool: return l.self_modulate.a == 1.0 and (l.leaving or not l.loop.is_empty() or l.material == null or l.material.get_shader_parameter("fade") == null)), "every other layer once, in full")
	game.stage._process(0.0)
	assert_false(layers[0]._seen, "nothing of the living painting is left out while the loops come in")
	assert_eq(twice[0].material.shader, game.stage.material.shader, "it is lit as the map is")
	await wait_seconds(StageView.SOFT + 0.3)
	layers = game.stage.get_children()
	assert_eq(layers.size(), whole, "the still one is gone")
	assert_true(layers.all(func(l: Node2D) -> bool: return l.loop.is_empty() or float(l.material.get_shader_parameter("fade")) == 1.0), "the loops are there in full")
	game.stage.show_stage("fleet", game.stage.platforms)
	assert_eq(game.stage.get_child_count(), whole, "under a screen: complete at once")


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
