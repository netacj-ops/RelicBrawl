extends GutTest
## Play audit 1's web performance and audio items (overhaul/QA/play_audit_1.md #1, #2, #4, #5, #8, #10): strips load
## when first shown, the transition shader is made once, the fight warms up before GO, and the fight's sound voices
## are capped and take the web's fast path when centred.

const Main := preload("res://view/main.gd")


func after_each() -> void:
	TitleScreen.settle()


func _cached(warrior: String) -> int:
	return (FramePlayer._cache[warrior].strips as Dictionary).size() if FramePlayer._cache.has(warrior) else 0


## #1, #5: a fighter's strips load as they are shown, not all at once (the title's freeze, the select's previews).
func test_a_fighter_loads_only_the_strips_he_shows() -> void:
	FramePlayer._cache.erase("huscarl")
	var p: FramePlayer = add_child_autofree(FramePlayer.new("huscarl"))
	assert_eq(_cached("huscarl"), 0, "made: no strip read yet")
	assert_true(p.play("idle", 0))
	assert_eq(_cached("huscarl"), 1, "the select's preview: idle only")
	assert_eq(p.body.texture, FramePlayer._cache.huscarl.strips.values()[0])
	FramePlayer.warm("huscarl")
	assert_eq(_cached("huscarl"), p._sheets.size(), "warm(): every sheet")
	for move: String in p._slashes:
		assert_true(p._slashes[move].has("tex"), move + "'s slash sheet")


## The title's fights are read beside the game: waits until `many` are there.
func _fights(title: TitleScreen, many: int) -> void:
	title._t = maxf(title._t, TitleScreen.LATER)
	for _n in 4000:
		title._process(0.0)
		if title._duel._read.size() >= many and not title._still:
			return
		OS.delay_msec(5)


## #1: the title reads no fighter's sheets, only the small pictures of its pairs, and all come round. The first is there as
## the game starts, the others come while it runs, and no title after that reads any as it opens.
func test_the_title_reads_only_its_pairs_and_one_after_the_other() -> void:
	FramePlayer._cache.clear()
	TitleScreen._kept.clear()
	var title: TitleScreen = autofree(TitleScreen.new())
	assert_eq(title._duel._read.size(), 1, "the first, under the loading page")
	_fights(title, TitleScreen.PAIRS.size())
	assert_eq(title._duel._read.size(), TitleScreen.PAIRS.size(), "every pair is read while the first runs: no freeze at the seam")
	for k in TitleScreen.PAIRS.size() + 1:
		var pair: String = TitleScreen.PAIRS[k % TitleScreen.PAIRS.size()]
		assert_eq(title._duel.tex.resource_path, TitleScreen.DIR + pair + ".png")
		assert_lte(title._duel.tex.get_width() * title._duel.tex.get_height(), 2048 * 2560, "%s: no more to load than the first title's 60 strips" % pair)
		assert_between(title._duel.ticks.size(), 720 if pair == TitleScreen.BLOODY else 900, 2400, pair + ": 15 to 40 s, the one that ends in a finishing blow from 12 s")
		assert_true(title._duel.ticks.all(func(tick: Array) -> bool:
			return tick[0].filter(func(p: Array) -> bool: return p.size() > 7 and p[7] == TitleScreen.Duel.Kind.LIT).size() >= 1), pair + ": somebody is always there")
		var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TitleScreen.DIR + pair + ".json"))["match"]
		assert_eq(told.levels, [9.0, 9.0], pair + ": level 9 against level 9, as the owner asked")
		title._process(title._duel.ticks.size() / 120.0)  # half way: still this pair
		assert_eq(title._pair, k % TitleScreen.PAIRS.size())
		title._process(title._duel.ticks.size() / 120.0 + 0.02)
	assert_eq(FramePlayer._cache.size(), 0, "no fighter's own sheets")
	var kept: Array = TitleScreen._kept[TitleScreen.DIR + TitleScreen.PAIRS[0]]
	assert_eq(hash(kept.slice(1, 5)), hash(TitleScreen.Duel.words(TitleScreen.DIR + TitleScreen.PAIRS[0]).slice(1, 5)), "played twice, and nothing of what is kept has changed")
	var again: TitleScreen = autofree(TitleScreen.new())
	assert_eq(again._duel._read.size(), 1, "its fight is there at once, kept")
	again._process(0.0)
	assert_eq(again._duel.modulate.a, 1.0, "the men stand there in the first picture")
	assert_true(again._still, "the map stands still at first")
	for _n in 4000:
		again._process(0.0)
		if not again._still:
			break
		OS.delay_msec(5)
	assert_false(again._still, "its sea is read beside the game and comes in")
	assert_eq(TitleScreen._task, -1, "the others wait")
	assert_same(again._duel.ticks, kept[1], "the recording is not parsed again")
	assert_eq(again._pair, 0)
	again._process(0.1)
	assert_gt(again._duel._under.get_child_count() + again._duel._over.get_child_count(), 0, "and they fight")
	again._process(TitleScreen.LATER)
	assert_gt(TitleScreen._task, -1, "now the next is read")
	again._leave()
	WorkerThreadPool.wait_for_task_completion(TitleScreen._task)
	TitleScreen._task = -1
	assert_eq(TitleScreen._came, [], "and dropped as the title is left")


## Title first on the web (view/packs.gd): it opens on the first fight and shows it again until another has arrived; that one
## is read beside the game and has its turn at the next change-over, never in the middle of a fight.
func test_the_title_takes_its_other_fights_in_as_they_arrive() -> void:
	Packs._looked = true
	Packs.on = true
	Packs._packs = {"title/" + TitleScreen.PAIRS[1]: [], "title/" + TitleScreen.PAIRS[2]: [], "title/" + TitleScreen.PAIRS[3]: []}
	var title: TitleScreen = autofree(TitleScreen.new())
	_fights(title, 1)
	assert_eq(title._duel._read.keys(), [TitleScreen.DIR + TitleScreen.PAIRS[0]], "only what is here")
	title._process(title._duel.ticks.size() / 60.0 + 0.02)
	assert_eq(title._pair, 0, "alone it comes round again")
	assert_eq(TitleScreen._task, -1, "nothing to read yet")
	Packs._here["title/" + TitleScreen.PAIRS[2]] = true
	for _n in 2000:
		title._process(0.0)
		if title._duel._read.size() > 1:
			break
		OS.delay_msec(5)
	assert_true(title._duel._read.has(TitleScreen.DIR + TitleScreen.PAIRS[2]), "read")
	assert_eq(title._pair, 0, "the fight on show goes on")
	title._process(title._duel.ticks.size() / 60.0 + 0.02)
	assert_eq(title._pair, 2, "its turn, past the one still on its way")
	assert_eq(title._duel.tex.resource_path, TitleScreen.DIR + TitleScreen.PAIRS[2] + ".png")
	for name: String in title._duel._read[TitleScreen.DIR + TitleScreen.PAIRS[2]][8]:
		assert_not_null(title._duel._moving.sheets[name].tex, name + " came with it")
	title._process(title._duel.ticks.size() / 60.0 + 0.02)
	assert_eq(title._pair, 0)
	Packs.on = false
	Packs._packs = {}
	Packs._here = {}


## The press sounds once, the screen changes after the clash, and a second press does not wait for it.
func test_the_titles_press_waits_for_the_clash_and_no_longer() -> void:
	for again in [false, true]:
		var title: TitleScreen = add_child_autofree(TitleScreen.new())
		title.set_process(false)
		watch_signals(title)
		var key := InputEventKey.new()
		key.physical_keycode = KEY_ENTER
		key.pressed = true
		title._input(key)
		title._process((TitleScreen.LEAVE - 1) / 60.0)
		assert_signal_not_emitted(title, "start", "the blades meet first")
		if again:
			title._input(key)
		else:
			title._process(2 / 60.0)
		title._input(key)
		title._process(1.0)
		assert_signal_emit_count(title, "start", 1)
	assert_lte(TitleScreen.LEAVE, 30, "half a second at most")


## The title is a fight's own map in its own light, seen whole from a camera that stands still, under the letters.
func test_the_title_stands_on_the_causeway_as_a_fight_has_it() -> void:
	var title: TitleScreen = autofree(TitleScreen.new())
	assert_eq(title._place.get_children(), [title._stage, title._rain[0], title._lighting, title._duel, title._rain[1]], "the map, the far rain, its light and shadows, the men, the drops that land")
	assert_lt(title._place.get_index(), title._rain[2].get_index(), "the near rain is before them")
	assert_lt(title._rain[2].get_index(), title._column.get_index(), "and under the name")
	assert_eq(title._lighting._id, TitleScreen.MAP)
	assert_lt(title._place.get_index(), title._column.get_index(), "the name is over them")
	assert_lt(title._place.get_index(), title._press.get_index(), "and PRESS START")
	var at: Vector2 = title._place.position
	title._process(3.0)
	assert_eq(title._place.position, at, "no camera follows")
	assert_gt(TitleScreen.DOWN + TitleScreen.Duel.FLOOR, 400.0)
	assert_lt(TitleScreen.DOWN + TitleScreen.Duel.FLOOR, title._press.position.y, "PRESS START is not on their feet")


## The name's golden gleam comes at no fixed beat, is over within a second and never comes twice at once.
func test_the_names_gleam_comes_by_chance() -> void:
	var title: TitleScreen = autofree(TitleScreen.new())
	var shine: TitleShine = title._shine
	var begun: Array[int] = []
	var lit := 0
	for f in 12000:
		shine.at(f, -1)
		lit = lit + 1 if shine._gold() > 0.0 else 0
		if lit >= 60:
			fail_test("over a second")
			return
		if lit == 1:
			begun.append(f)
	var pauses := {}
	for k in range(1, begun.size()):
		pauses[begun[k] - begun[k - 1]] = true
		assert_between(begun[k] - begun[k - 1], TitleShine.PAUSE[0], TitleShine.PAUSE[1] + TitleShine.GLEAM)
	assert_gt(pauses.size(), 5, "no beat")
	shine.at(12000, 12000)
	assert_eq(shine._gold(), 0.0, "on the press only the blade's light")


## A blow and a thrown light in the recording light the men as in the fight.
func test_the_titles_recorded_light_reaches_the_men() -> void:
	var title: TitleScreen = autofree(TitleScreen.new())
	var n: int = range(title._duel.ticks.size()).filter(func(k: int) -> bool: return title._duel.ticks[k][2].has("hits"))[0]
	title._duel.show_tick(n)
	assert_gt(title._lighting.flash_now(), 0.0)
	var lit: Array = title._duel._under.get_children().filter(func(s: Sprite2D) -> bool: return s.visible and s.has_meta("kind_1") and s.material == s.get_meta("kind_1"))
	assert_gt(lit.size(), 0)
	assert_gt(float((lit[0].material as ShaderMaterial).get_shader_parameter("flash").a), 0.0, "the blow's light is on him")


## #1: 12 s of the web page's boot was the browser compiling the engine's own 3D shader, made however the game is drawn.
## No 3D is drawn here, so the least lights and per-vertex light make it small (1 s); and F4's panel waits for F4.
func test_the_boot_leaves_out_what_the_game_does_not_show() -> void:
	for key: String in ["limits/opengl/max_renderable_lights", "limits/opengl/max_lights_per_object"]:
		assert_eq(ProjectSettings.get_setting("rendering/" + key), 2, key)
	assert_true(ProjectSettings.get_setting("rendering/shading/overrides/force_vertex_shading"))
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	assert_eq(game.panel._rows.size(), 0, "no tuning rows at boot")


## #5: the select's outlines batch. draw_rect(r, c, false) uploads a new mesh each time it is drawn, 100 a frame there.
func test_the_fighter_select_draws_no_unfilled_rects() -> void:
	var code: String = FileAccess.get_file_as_string("res://view/fighter_select.gd")
	assert_eq(RegEx.create_from_string("\\.draw_rect\\(.*, false").search_all(code).size(), 0)


## Two hundred drops of blood on the title's floor are one draw call, not one each.
func test_the_titles_floor_blood_is_one_piece() -> void:
	var title: TitleScreen = autofree(TitleScreen.new())
	title._duel.show_tick(title._duel.ticks.size() - 30)
	assert_gt(title._duel._was[title._duel._lies].size(), 0)
	assert_eq(title._duel._lies.get_child_count(), 0)


## #5: the fight under the two full-screen selects is not drawn, and is back for the fight.
func test_the_fight_under_an_opaque_select_is_not_drawn() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game._process(0.0)
	assert_false(game.visible or game.hud.visible, "the menu")
	game.menu.local.emit()
	game._process(0.0)
	assert_false(game.visible or game.hud.visible, "the fighter select")
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	game._process(0.0)
	assert_false(game.visible or game.hud.visible, "the stage select")
	game.picker.chosen.emit("swamp")
	game._process(0.0)
	assert_true(game.visible and game.hud.visible, "the fight")
	await wait_process_frames(1)


## #5: a file that is not there is known from its folder's list, not by asking every loader for it.
func test_art_files_are_looked_up_in_their_folders_list() -> void:
	assert_true(Tempest.has_file("res://art/ui/arena/tile_knight.png"))
	assert_false(Tempest.has_file("res://art/ui/arena/no_such.png"))
	assert_false(Tempest.has_file("res://no/such/folder/a.png"))


## #10, EN6: a local fight's start warms its fighters' strips before GO; the fight made behind the title does not.
func test_a_fight_warms_its_fighters_before_go() -> void:
	FramePlayer._cache.clear()
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	assert_gt(FramePlayer.left("knight"), 0, "boot: not every sheet")
	game.picks[1] = "huscarl"
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	game.picker.chosen.emit("swamp")
	assert_gt(game.sim.start_left, 0, "still counting down")
	for warrior: String in ["knight", "huscarl"]:
		assert_eq(FramePlayer.left(warrior), 0, warrior + ": all, before GO")
	var dots: Array = game.hud.get_children().filter(func(n: Node) -> bool:
		return n is ColorRect and n.material is ShaderMaterial and n.material.shader == game.BUBBLE)
	assert_eq(dots.size(), 1, "the shield bubble's shader is drawn once, on the HUD's layer")
	assert_true(Rect2(Vector2.ZERO, StageView.SCREEN).has_point(dots[0].get_global_transform_with_canvas().origin),
		"and on screen: a culled dot compiles nothing")
	await wait_process_frames(1)  # let queue_free()d nodes go before GUT counts orphans


## #10: the picks' strips are read a few a frame while the stage select is up, so the pick of a stage has none left.
func test_the_stage_select_reads_the_picked_fighters_strips() -> void:
	FramePlayer._cache.clear()
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.picks[1] = "huscarl"
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	var before := _cached("huscarl")
	game._moves_at = game.picks.size()  # their moves come first, a fighter a frame (Sim.read_ahead)
	game._process(0.0)
	assert_gt(FramePlayer._cache.knight.strips.size() + _cached("huscarl"), before, "some on each frame")
	assert_lt(_cached("huscarl"), (FramePlayer._cache.huscarl.man.anims as Dictionary).size() if FramePlayer._cache.has("huscarl") else 1, "not all at once")
	var frames := 1
	while not game._warming.is_empty() and frames < 500:
		game._process(0.0)
		frames += 1
	assert_not_null(game.picker, "still on the stage select")
	for warrior: String in ["knight", "huscarl"]:
		assert_false(FramePlayer.warm_next(warrior), warrior + ": nothing left for the fight's start")


## A stage picked before that reading is done: the versus splash comes at once and the rest is read under it, a few a
## frame, not in one block on the stage select; a press that closes the splash early reads what is left, before the fight.
func test_a_quick_stage_pick_reads_the_rest_under_the_versus_splash() -> void:
	FramePlayer._cache.clear()
	Main.splash = true  # off when headless
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.picks[1] = "huscarl"
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	var before := FramePlayer.loads
	game.picker.chosen.emit("colosseum")
	Main.splash = false
	assert_not_null(game.versus, "the splash is up")
	assert_lt(FramePlayer.loads - before, 20, "only what the splash and the fight's first frame show")
	assert_false(game._warming.is_empty(), "the rest is still to read")
	before = FramePlayer.loads
	game._process(0.0)
	assert_gt(FramePlayer.loads, before, "some on each frame under the splash")
	game._close_versus()
	assert_true(game._warming.is_empty(), "closed early: all read")
	for warrior: String in ["knight", "huscarl"]:
		assert_false(FramePlayer.warm_next(warrior), warrior + ": nothing left for the fight")
	await wait_process_frames(1)  # let queue_free()d nodes go before GUT counts orphans


## Online: a guest from a link has read nothing, and one block at the match's first tick outlasts the 5 s after which
## the others drop him. So he is not ready until his art is in, and the match's start reads none.
func test_an_online_match_waits_for_the_art_and_reads_none_at_its_start() -> void:
	FramePlayer._cache.clear()
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.set_process(false)
	game.set_physics_process(false)
	var hub := LoopbackTransport.hub(5, 0, 0, 0)
	var host := NetGame.new(Tuning.from_file(), Moves.from_file(), LoopbackTransport.new(hub, 0), Bot.think.bind(Bot.Mode.FIGHT))
	game._go_online("TEST", LoopbackTransport.new(hub, 1))
	var tick := func() -> void:
		LoopbackTransport.step(hub)
		host.tick(InputFrame.NEUTRAL)
		game._net_tick()
	for i in 90:
		tick.call()
	assert_true(game.net.loading)
	assert_false(host.can_start(), "the guest is still reading his art")
	var frames := 0
	while game.net.loading and frames < 500:
		game._process(0.0)
		frames += 1
	assert_gt(frames, 1, "spread over frames, so his packets keep going out")
	assert_ne(game.net.room_stage, "")
	assert_false(game._read_stage_ahead(), "the host's map is read too")
	for i in 90:
		tick.call()
	assert_true(host.can_start(), "ready once it is all in")
	FramePlayer._cache.clear()  # whatever is not read by then: the start must not read it in one block
	host.confirm()
	for i in 30:
		tick.call()
	assert_not_null(game.net.session, "the match is on")
	assert_gt(FramePlayer.left("knight"), 0, "no block of sheets on its first tick")
	game.net.loading = false
	host.loading = true
	host.session = null
	assert_false(host.can_start(), "nor does a host start before his own")
	await wait_process_frames(1)  # let queue_free()d nodes go before GUT counts orphans


## #2: on the web a centred sound takes the Sample path (no mixer delay); a panned one keeps Stream for its pan.
func test_a_centred_sound_takes_the_webs_fast_path() -> void:
	assert_eq(Sfx.playback(0.0, true), AudioServer.PLAYBACK_TYPE_SAMPLE)
	assert_eq(Sfx.playback(-0.1, true), AudioServer.PLAYBACK_TYPE_SAMPLE)
	assert_eq(Sfx.playback(0.3, true), AudioServer.PLAYBACK_TYPE_STREAM, "panned: the bus panner needs Stream")
	assert_eq(Sfx.playback(0.0, false), AudioServer.PLAYBACK_TYPE_STREAM, "off the web: as before")


func _playing(s: Sfx, slot: String) -> int:
	var a: Array = s.takes[slot]
	return s._voices.filter(func(p: AudioStreamPlayer) -> bool: return p.playing and a.has(p.stream)).size()


## #8: two fighters' same sound on one frame is one sound, a busy slot holds at most its CAP voices, and past
## FRAME_MAX starts in a frame only a KO or a parry still starts.
func test_fight_sounds_are_capped() -> void:
	var s: Sfx = add_child_autofree(Sfx.new())
	s.play("whiff_light", 0, 10, 0.0)
	s.play("whiff_light", 1, 10, 0.0)
	assert_eq(_playing(s, "whiff_light"), 1, "the same frame: once")
	s.play("whiff_light", 2, 11, 0.0)
	s.play("whiff_light", 3, 12, 0.0)
	assert_eq(_playing(s, "whiff_light"), Sfx.CAP.whiff_light, "its cap")
	var t: Sfx = add_child_autofree(Sfx.new())
	for slot: String in ["hit_light", "mat_steel", "metal_tick", "grab", "throw", "clank", "ko"]:
		t.play(slot, 0, 20, 0.0)
	var on := 0
	for slot: String in ["hit_light", "mat_steel", "metal_tick", "grab", "throw", "clank"]:
		on += _playing(t, slot)
	assert_eq(on, Sfx.FRAME_MAX, "the first FRAME_MAX starts")
	assert_eq(_playing(t, "ko"), 1, "a KO still starts")


## EN6: the warm-up starts each free voice silently and leaves the caps free for the fight.
func test_the_sound_warm_up_is_silent() -> void:
	var s: Sfx = add_child_autofree(Sfx.new())
	s.warm()
	for p: AudioStreamPlayer in s._voices:
		assert_eq(p.volume_db, -80.0)
	s.play("land", 0, 1, 0.0)
	assert_eq(_playing(s, "land"), 1, "a real sound after it plays")
	s.warm()  # a rematch
	s.play("land", 0, 1, 0.0)
	assert_eq(_playing(s, "land"), 2, "and again on the same frame number of the next match")


## Online, a silent friend leaves every second picture undrawn (NetGame.needs_gap). A picture on its way to the graphics
## card is not lost by it, unless he has been silent for long; and the undrawn one is not timed as a fast one.
func test_an_undrawn_picture_loses_no_sheet_and_is_not_timed() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.set_process(false)
	game.set_physics_process(false)
	game._go_online("", LoopbackTransport.new(LoopbackTransport.hub(5, 0, 0, 0), 0))
	game.net._begin(11, 0, 1, PackedInt32Array([0, 1]))
	for k in 500:
		game._process(0.0)
		if not game.draw_size.busy:
			break
	var step := func(silent: int, sheet: bool) -> bool:
		game._end_gap()
		game.net._heard[1] = Time.get_ticks_msec() - silent
		Transition.fresh.assign([ImageTexture.new()] if sheet else [])
		game._process(0.0)
		return game._gap
	assert_eq([step.call(500, false), step.call(500, true), step.call(1600, true)], [true, false, true], "a sheet waits: no gap, but not without end")
	Transition.fresh.clear()
	game.draw_size.busy = false
	game._process(0.0)
	assert_eq([game._gap, RenderingServer.render_loop_enabled, game.draw_size.busy], [false, true, true], "drawn again; the undrawn one is not timed")
	game._process(0.0)
	assert_false(game.draw_size.busy, "the drawn one is")
	game._end_gap()
	await wait_process_frames(1)  # let queue_free()d nodes go before GUT counts orphans


## The floor's blood waits for one undrawn picture, and with norender=1, where none is drawn, its lists still empty.
func test_the_floors_blood_waits_for_a_drawn_picture() -> void:
	var stage := Stage.new("castle")
	var blood: FloorBlood = autofree(FloorBlood.new())
	blood.stain(stage, Effects.load_sheets("res://art/fx/"), Vector2(stage.floor_left + stage.floor_right, stage.floor_y * 2) / (2.0 * Fighter.SUB), 0.0, false, 1)
	RenderingServer.render_loop_enabled = false
	blood._process(0.0)
	assert_eq([blood._growing[0].age, blood._wet.size()], [0, 0], "undrawn: nothing painted, nothing lost")
	RenderingServer.render_loop_enabled = true
	blood._process(0.0)
	assert_eq([blood._growing[0].age, blood._wet.size()], [1, 1])
	RenderingServer.render_loop_enabled = false
	for _n in FloorBlood.STEPS * FloorBlood.GROW + 1:
		blood._process(0.0)
	RenderingServer.render_loop_enabled = true
	assert_eq(blood._growing.size(), 0, "norender=1: it grows out all the same")
