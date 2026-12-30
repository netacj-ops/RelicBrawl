extends GutTest
## The Highlander on the screen: his trails and ghosts end with their drawings, each flame bursts where he steps on it, and the
## one he pins lies on his back.

const Main := preload("res://view/main.gd")
const S := Fighter.State
const WHO := "celtic_champion"


func test_nothing_outlasts_its_drawing() -> void:
	var p := FramePlayer.new(WHO)
	add_child_autofree(p)
	assert_gt(p._slashes.size(), 30)
	for key: String in p._slashes:
		var s: Dictionary = p._slashes[key]
		var anim := key.trim_suffix("_back")
		for step: String in ["_1", "_2", "_3_air", "_3"]:  # the bear by how long he held it: over the same drawings
			anim = anim.trim_suffix(step)
		assert_true(ResourceLoader.exists("res://art/fx/%s/%s" % [WHO, s.file]), key)
		assert_true(p.anims.has(anim), key)
		if not s.has("loop") and p.anims.has(anim):
			assert_lte(int(s.start) + int(s.frames) * int(s.ticks), int(p.anims[anim].len), key)


func test_each_flame_bursts_where_he_steps_on_it() -> void:
	var sim := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray([WHO, "knight"]))
	var fx := Effects.new()
	fx.names = PackedStringArray([WHO, "knight"])
	fx.stage = sim.stage
	add_child_autofree(fx)
	assert_eq(Main.OWN_FX[WHO], [fx.moving.sheets.hl_ghost1.path], "read ahead")
	var f: Fighter = sim.fighters[0]
	f.state = S.SPECIAL
	f.move = f._moves.names.find("uspecial")
	var burst := {}
	for t in 40:
		f.state_frame = t
		f.y -= Fighter.SUB
		fx.moving.follow(sim.fighters)
		for b: Dictionary in fx.moving._bursts:
			if String(b.rule.sheet).begins_with("hl_ghost") and not burst.has(b.rule.sheet):
				burst[b.rule.sheet] = [t, b.at.y == float(f.y) / Fighter.SUB]
	assert_eq(burst, {"hl_ghost1": [8, true], "hl_ghost2": [21, true], "hl_ghost3": [34, true]})


func test_the_pinned_one_lies_on_his_back() -> void:
	for foe: String in ["knight", "monk"]:
		var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
		game.count = 2
		game.picks[0] = WHO
		game.picks[1] = foe
		game._restart()
		var f: Fighter = game.sim.fighters[0]
		var t: Fighter = game.sim.fighters[1]
		f.state = S.SPECIAL
		f.move = f._moves.names.find("pin")
		t.state = S.HELD
		t.partner = 1
		f.state_frame = 4
		assert_eq(game._anim(1, t)[0], "held")
		f.state_frame = 12
		assert_eq(game._anim(1, t)[0], "lying" if foe == "monk" else "down_wait")


## One stream of ghostly particles through every state: never restarted, never cut, in the world and not on the drawing.
func test_the_wisps_flow_on_through_every_state() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.count = 2
	game.picks[0] = WHO
	game.picks[1] = "knight"
	game._restart()
	var f: Fighter = game.sim.fighters[0]
	var stream: Wisps = null
	for state: int in [S.IDLE, S.RUN, S.AIR, S.SHIELD, S.ATTACK, S.HITSTUN, S.CROUCH, S.IDLE]:
		f.state = state as S
		f.move = 0
		for t in 60:
			f.state_frame = t % 20
			f.facing = -1 if t > 30 else 1
			f.invincibility = t
			f.x += 2 * Fighter.SUB if t < 30 else -2 * Fighter.SUB
			game.sim.frame += 1
			var was: Array = stream._motes.map(func(m: Dictionary) -> Vector2: return m.at) if stream != null else []
			var share: float = stream._share if stream != null else 0.0
			game._place(0)
			if stream == null:
				stream = game.frames[0].wisps
			assert_same(game.frames[0].wisps, stream)
			assert_almost_eq(stream._share, share, Wisps.EASE + 0.001, "the amount never jumps")
			assert_almost_eq((game.frames[0].transform * stream.transform).get_origin(), Vector2.ZERO, Vector2(0.01, 0.01), "it lies in the world")
			assert_false(game.frames[0].slash.visible and f.state == S.IDLE, "the drawing's own loop rests")
			if not was.is_empty() and not stream._motes.is_empty() and stream._motes[0].age > 1:
				assert_true(was.any(func(p: Vector2) -> bool: return p.distance_to(stream._motes[0].at) < 8.0), "none jumps")
		assert_between(stream._motes.size(), 12, 130, S.keys()[state])
	var born: int = stream.born
	game._place(0)
	assert_eq(stream.born, born, "paused: none is born")
	game.sim.frame -= 5
	game._place(0)
	game.sim.frame += 5
	game._place(0)
	assert_eq(stream.born, born, "a rollback's old frames: none twice")
	f.state = S.RESPAWN
	f.state_frame = Fighter.RESPAWN_GONE
	game.sim.frame += 60
	game._place(0)
	assert_lt(stream._motes.size(), 3, "back from a knockout: softly")


## Up over the ledge his body moves in the drawings while his place stays at the corner: the stream goes with the body.
func test_the_wisps_climb_the_ledge_with_him() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.count = 2
	game.picks[0] = WHO
	game._restart()
	var f: Fighter = game.sim.fighters[0]
	var top: float = game.sim.stage.floor_y / float(Fighter.SUB) * 2.0
	f.facing = 1
	f.x = game.sim.stage.ledge_x(0)
	f.y = game.sim.stage.floor_y + 40 * Fighter.SUB
	f.ground = -1
	for row: Array in [[S.LEDGE_HANG, 60], [S.LEDGE_CLIMB, 34]]:
		f.state = row[0]
		for t: int in row[1]:
			f.state_frame = t
			game.sim.frame += 1
			game._place(0)
		var stream: Wisps = game.frames[0].wisps
		var mean: float = stream._motes.reduce(func(sum: float, m: Dictionary) -> float: return sum + m.at.y, 0.0) / stream._motes.size()
		if row[0] == S.LEDGE_HANG:
			assert_gt(stream._at.y, top + 60.0, "he hangs under the edge")
			assert_gt(mean, top)
		else:
			assert_almost_eq(stream._at.y, top, 20.0, "his feet are on the floor")
			assert_lt(mean, top, "and what was round him came along")


## The claymore across before him, and its shimmer, just as long as the counter stops a blow; on the floor and in the air.
func test_the_guard_is_seen_while_it_works() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.count = 2
	game.picks[0] = WHO
	game._restart()
	var f: Fighter = game.sim.fighters[0]
	f._start_special(f._moves.names.find("dspecial"))
	for ground: int in [0, -1]:
		f.ground = ground
		var strip: String = "dspecial" if ground == 0 else "dspecial_air"
		var guard: Array = []
		for t in f._now().len:
			f.state_frame = t
			game.sim.frame += 1
			game._place(0)
			assert_eq(game.frames[0].shown[0], strip)
			assert_eq(game.frames[0].wisps._guard >= 0, f.countering(), "%s %d" % [strip, t])
			var rect: Array = game.frames[0].anims[strip].rects[FramePlayer.frame_at(game.frames[0].anims[strip], t)]
			if f.countering() and not rect in guard:
				guard.append(rect)
			assert_eq(rect in guard, f.countering(), "%s %d" % [strip, t])


func test_the_blade_goes_through_him_and_he_bleeds_where_the_switch_allows_it() -> void:
	var was: bool = Finisher.on
	for on: bool in [true, false]:
		Finisher.on = on
		var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
		game.count = 2
		game.picks[0] = "knight"
		game.picks[1] = WHO
		game._restart()
		var t: Fighter = game.sim.fighters[0]
		var f: Fighter = game.sim.fighters[1]
		f.state = S.SPECIAL
		f.move = f._moves.names.find("pin")
		assert_eq(Array(f._now().carry_hits), [RunThrough.ENTRY, RunThrough.TURN])
		assert_eq(f._now().carry.y, RunThrough.TEAR)
		f.partner = 1
		t.state = S.HELD
		t.partner = 2
		for frame in range(30, RunThrough.TEAR):
			f.state_frame = frame
			game.sim.frame += 1
			game.run_through.step(game.sim)
			game.run_through.step(game.sim)
			if frame == RunThrough.ENTRY:
				assert_eq(game._anim(0, t)[0], "knockdown", "he folds up round it")
				assert_eq(game.run_through._drops.size(), 9 if on else 0, "once, stepped twice")
				game._place(0)
				game._place(1)
				assert_gt(game.frames[0].z_index, game.frames[1].z_index, "the point is in him")
		assert_eq(game._anim(0, t)[0], "down_wait")
		assert_eq(game.run_through._drops.size() > 5, on)
	Finisher.on = was


func test_the_vanguards_blade_goes_through_a_standing_chest() -> void:
	var was: bool = Finisher.on
	Finisher.on = true
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.count = 2
	game.picks[0] = "huscarl"
	game.picks[1] = "han_vanguard"
	game._restart()
	var t: Fighter = game.sim.fighters[0]
	var f: Fighter = game.sim.fighters[1]
	f.state = S.SPECIAL
	f.move = f._moves.names.find("kick_off")
	assert_eq(Array(f._now().carry_hits), [RunThrough.STAB])
	assert_eq(f._now().carry.y, RunThrough.PULL)
	f.partner = 1
	t.state = S.HELD
	t.partner = 2
	f.state_frame = RunThrough.STAB
	game.sim.frame += 1
	game.run_through.step(game.sim)
	game.run_through.step(game.sim)
	assert_eq(game.run_through._drops.size(), 12, "once, stepped twice")
	assert_eq(game._anim(0, t)[0], "held_hit", "a jolt")
	f.state_frame = 20
	assert_eq(game._anim(0, t)[1], float(game._len(0, "held") - 1), "then bent over it")
	f.state_frame = RunThrough.STAB
	game._place(0)
	game._place(1)
	assert_gt(game.frames[0].z_index, game.frames[1].z_index, "the blade is in him")
	Finisher.on = was


## The held neutral special: in every step another bear, its pictures there for the whole hold and changing all the time, larger
## at the end, and no wisps along the floor in the air.
func test_the_bear_gathers_in_clear_steps() -> void:
	var p: FramePlayer = autofree(FramePlayer.new(WHO))
	var sim := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray([WHO, "knight"]))
	var f: Fighter = sim.fighters[0]
	var mv: Moves.Move = f._moves.get_move(f._moves.names.find("nspecial"))
	assert_gte(int(p.anims.nspecial_hold.len), mv.hold_max, "drawings for all of it")
	var tall := {}
	var run := 0
	for charge in range(1, mv.hold_max + 1):
		f.charge = charge
		var key := Effects.bear_trail("nspecial_hold", f)
		var s: Dictionary = p._slashes[(key if key != "" else "nspecial_hold") + "_back"]
		var r: Array = s.rects[charge - int(s.start)]
		assert_gt(int(r[2]), 1, "held %d" % charge)
		run = run + 1 if charge > 1 and tall.has("last") and tall.last == r else 1
		assert_lte(run, 4, "a new shape, held %d" % charge)
		tall.last = r
		if charge in [17, 40, 80, 130]:
			tall[charge] = -int(r[5])
	assert_gt(tall[80], tall[40] + 20, "it stands up")
	assert_gt(tall[130], tall[80] + 60, "and is larger")
	f.charge = 100
	f.ground = 0
	var wide := func(key: String) -> int: return p._slashes[key].rects.map(func(r: Array) -> int: return int(r[4]) + int(r[2])).max()
	var floor_key := Effects.bear_trail("nspecial", f)
	f.ground = -1
	assert_gt(wide.call(floor_key), wide.call(Effects.bear_trail("nspecial", f)) + 60, "wisps and dust along the floor, none in the air")
	assert_true(p._slashes.has(Effects.bear_trail("nspecial", f) + "_back"))
	for key: String in ["nspecial", "nspecial_1", "nspecial_2", "nspecial_3", "nspecial_3_air"]:  # the sword's and the claws' trails, before him
		var s: Dictionary = p._slashes[key]
		assert_between(int(s.start), 19, 24, key + " starts with the swing")
		assert_lte(int(s.start) + int(s.frames), int(mv.iasa), key + " is gone before he may act")
	for charge: int in [0, 17, 18, 45, 90]:
		f.charge = charge
		assert_eq(Effects.bear_step(charge), mv.hitboxes.filter(func(h: Moves.Hitbox) -> bool: return h.id == 0 and h.first == 24).map(func(h: Moves.Hitbox) -> int: return h.held.x).filter(func(at: int) -> bool: return at <= charge).size() - 1, "drawn as it strikes, %d" % charge)


## The ghost bear of the charge is whole only while it can strike: from the tick after that it goes.
func test_the_bear_goes_when_its_blow_is_over() -> void:
	var p: FramePlayer = autofree(FramePlayer.new(WHO))
	var sim := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray([WHO, "knight"]))
	var moves: Moves = sim.fighters[0]._moves
	var last := 0
	for h in moves.list[moves.names.find("sspecial")].hitboxes:
		last = maxi(last, h.last)
	var s: Dictionary = p._slashes["sspecial_back"]
	var at := func(tick: int) -> Array: return s.rects[tick - int(s.start)].slice(0, 4)
	var whole := range(14, last + 1).map(at)
	for tick in range(last + 1, int(s.start) + int(s.frames)):
		assert_false(whole.has(at.call(tick)), "tick %d" % tick)
