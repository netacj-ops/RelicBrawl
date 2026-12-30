extends GutTest
## How a KO is shown (view/ko_show.gd): only over the top, the same for the same match, never in the match's last KO, a
## decider or a clock's last 5 seconds, and nothing of it in the sim.

const SUB := Fighter.SUB


## Fighter 1 of `sim` over the top at `frame`, launched up at `speed` a frame; his KO's event.
static func _over(sim: Sim, frame: int, speed := 1600) -> Dictionary:
	sim.frame = frame
	var f: Fighter = sim.fighters[1]
	f.spawn(240, 0)
	f.state = Fighter.State.TUMBLE
	f.stun = 60
	f.kb_angle = 9000
	f.state_frame = 10
	f.kb_speed = speed
	f.y = sim.stage.blast_top + 100
	var row := PackedInt32Array()
	row.resize(sim.fighters.size())
	row.fill(InputFrame.NEUTRAL)
	sim.step(row)
	for e in sim.events:
		if e.type == "ko":
			var out := e.duplicate()
			out["show"] = KoShow.kind(e, sim)
			return out
	return {}


static func _sim(lives := 9, rules: MatchRules = null, seed_value := 5) -> Sim:
	return Sim.new(3, seed_value, lives, Tuning.new(), null, PackedStringArray(), "", 0, rules)


func test_all_three_come_and_the_same_match_shows_the_same() -> void:
	var seen := {}
	for k in 60:
		var a := _sim()
		var b := _sim()
		var e := _over(a, 300 + k)
		assert_false(e.is_empty(), "he is KO'd over the top")
		assert_eq(e.get("show"), _over(b, 300 + k).get("show"))
		seen[e.get("show")] = int(seen.get(e.get("show"), 0)) + 1
	assert_eq(seen.size(), 3)
	for s: int in seen:
		assert_between(int(seen[s]), 8, 32, "about a third each")


func test_the_dice_stay_as_they_were() -> void:
	var sim := _sim()
	var before: int = sim.rng.state
	_over(sim, 300)
	assert_eq(sim.rng.state, before)


func test_always_the_burst() -> void:
	var sudden := MatchRules.new()
	sudden.sudden = true
	var clock := MatchRules.new()
	clock.mode = MatchRules.Mode.TIME
	clock.time = 3600
	for k in 30:
		assert_eq(_over(_sim(9, sudden), 300 + k).show, KoShow.Show.BLAST, "a decider")
		var timed := _sim(9, clock)
		assert_eq(_over(timed, timed.time_frames - 290 + k).show, KoShow.Show.BLAST, "the last 5 seconds")
		assert_eq(_over(_sim(), 300 + k, 5000).show, KoShow.Show.BLAST, "too fast")
		var last := Sim.new(2, 5, 1, Tuning.new())
		assert_eq(_over(last, 300 + k).show, KoShow.Show.BLAST, "the match's last KO")


func test_online_a_ko_that_comes_late_is_shown_the_same() -> void:
	var row := PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL])
	for k in 20:
		var sim := _sim()
		var e := _over(sim, 300 + k)
		e["f"] = 300 + k
		for n in 8:
			sim.step(row)
		assert_eq(KoShow.kind(e, sim), e.show)


func test_off_marks_nothing() -> void:
	var events: Array[Dictionary] = [{"type": "ko", "player": 0}]
	assert_true(KoShow.on, "on in the game")
	KoShow.on = false
	KoShow.tag(events, _sim())
	KoShow.on = true
	assert_false(events[0].has("show"))


func test_the_last_life_in_stamina_lies() -> void:
	var rules := MatchRules.new()
	rules.mode = MatchRules.Mode.STAMINA
	for lives: int in [2, 1]:
		var sim := _sim(lives, rules)
		sim.fighters[1].percent = rules.hp * 1000
		var row := PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL])
		sim.step(row)
		assert_eq(KoShow.kind(sim.events.filter(func(e: Dictionary) -> bool: return e.type == "ko")[0], sim), KoShow.Show.LIE if lives == 1 else KoShow.Show.BLAST)


func test_the_spot_is_away_from_the_others_and_the_time_is_the_same() -> void:
	assert_eq(KoShow.spot([]), 0.5)
	assert_eq(KoShow.spot([0.3]), 0.8)
	assert_eq(KoShow.spot([0.7]), 0.2)
	assert_almost_eq(KoShow.spot([0.9, 0.2]), 0.55, 0.001, "the gap between them")
	assert_almost_eq(KoShow.spot([0.3, 0.7, 0.44]), 0.57, 0.001, "the widest")
	assert_eq(KoShow.spot([0.4, 0.5, 0.6]), -1.0, "no room: he is flung away instead")
	assert_lt(KoShow.STAR_FLIGHT + KoShow.STAR_REST, Fighter.RESPAWN_GONE)
	assert_lte(KoShow.SCREEN_IN + KoShow.SCREEN_HOLD + KoShow.SCREEN_DOWN, Fighter.RESPAWN_GONE)


func test_he_goes_behind_what_is_in_view() -> void:
	var all := Rect2(0, 0, 480, 270)
	assert_almost_eq(KoShow.ridge("colosseum", 480), 203.0, 0.001)
	assert_eq(KoShow.ridge("montsaintmichel", 100), INF, "open sky")
	for id: String in KoShow.RIDGES:
		assert_false(StageView.info(id).is_empty(), id)
		var goal := KoShow.behind(id, 0.5, all)
		assert_almost_eq(goal.y * 2.0, KoShow.ridge(id, goal.x * 2.0), 0.001, id)
	assert_eq(KoShow.behind("montsaintmichel", 0.5, Rect2(0, 90, 240, 135)), Vector2.INF, "the abbey is out of view")


func test_the_drawings_he_turns_through_are_there() -> void:
	for who: String in KoShow.STAR_POSES:
		var f := FramePlayer.new(who)
		for part: Array in KoShow.STAR_POSES[who]:
			assert_true(f.anims.has(part[0]), "%s/%s" % [who, part[0]])
			for n: int in part[1]:
				assert_lt(n, (f.anims[part[0]].at as Array).size(), "%s/%s" % [who, part[0]])
		f.free()


## The glass drawing, where he has one, takes the place of the drawing from the side once he is on the glass, at the same height there.
func test_the_glass_drawing_takes_over_on_the_glass() -> void:
	var sim := Sim.new(2, 5, 9, Tuning.new())
	var camera := FightCamera.new()
	camera.reset(sim)
	var fx := Effects.new()
	add_child_autofree(fx)
	fx.names = sim.fighter_names
	fx.view = camera.view
	var show := KoShow.new()
	add_child_autofree(show)
	show.fx = fx
	show.camera = camera
	var e := _over(sim, 300)
	var who: String = fx._kind(int(e.player))
	show._glass[who] = ImageTexture.create_from_image(Image.create_empty(300, 200, false, Image.FORMAT_RGBA8))
	e["f"] = sim.frame
	show._start(e.merged({show = KoShow.Show.SCREEN}, true), sim, func(_i: int, node: FramePlayer) -> void: node.set_light({}))
	var s: Dictionary = show._shows[0]
	assert_true(s.has("glass"))
	show.place(sim)
	assert_true(s.node.visible and not s.glass.visible, "on the way he tumbles")
	sim.frame += KoShow.SCREEN_IN
	show.place(sim)
	assert_true(s.glass.visible and not s.node.visible, "on the glass the drawing alone")
	assert_almost_eq(s.glass.scale.y * sqrt(300.0 * 200.0), Fighter.HEIGHT_PX * 2.0 * KoShow.GLASS_SIZE * s.size * fx.view.size.x / 480.0, 0.01, "whatever its own size")
	var half: float = absf(s.glass.scale.x) * 300.0 / 4.0  # world px
	assert_true(s.glass.position.x / 2.0 - half >= fx.view.position.x - 0.01 and s.glass.position.x / 2.0 + half <= fx.view.end.x + 0.01, "all of him on the screen")
	sim.frame += KoShow.SCREEN_HOLD + KoShow.SCREEN_DOWN
	show.place(sim)
	assert_false(s.glass.visible or s.node.visible, "and off under the view")


func test_the_glass_drawings_are_there() -> void:
	for who: String in ["knight", "chief", "huscarl", "monk", "medjay", "jaguar", "celtic_champion", "pirate", "ronin"]:
		assert_true(ResourceLoader.exists(KoShow.GLASS % who), who)
