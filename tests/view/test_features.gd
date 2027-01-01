extends GutTest
## The swarm's new features: training (view/training.gd), the moves list made from the move data (view/moves_list.gd,
## view/moves_screen.gd), the match clock's picker and readout (view/match_clock.gd), the results' KO count, the drawn
## poses now shown (view/poses.gd: entrance, second idle, the winner in the air), the rumble's strengths
## (view/rumble.gd) and the credits' text (view/credits_screen.gd).

const Main := preload("res://view/main.gd")
const S := Fighter.State

var _rumble_path := ""


func before_all() -> void:
	_rumble_path = Rumble.path
	Rumble.path = "user://test_rumble_%d.json" % OS.get_process_id()
	Bindings.load_file()  # no names left by another file: a name has his own rumble switch


func after_each() -> void:
	Main.cpu_mode = Training.leave()  # statics: they would stay for the tests after this one
	Training.damage = -1
	MatchClock.minutes = 0


func after_all() -> void:
	if FileAccess.file_exists(Rumble.path):
		DirAccess.remove_absolute(Rumble.path)
	Rumble.path = _rumble_path
	Rumble.on = true


func _game(who := "huscarl") -> Node2D:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.count = 2
	game.picks[0] = who
	game.picks[1] = "gladiator"
	game._restart()
	return game


func _button(root: Node, text: String) -> Button:
	for b: Button in root.find_children("*", "Button", true, false):
		if b.text.begins_with(text):
			return b
	return null


# --- the match clock ---

func test_the_clock_counts_the_fight_not_the_countdown() -> void:
	assert_eq(MatchClock.frames(0), 0, "off: no limit")
	var sim := Sim.new(2, 1, 3, null, null, PackedStringArray(), "", MatchClock.frames(3))
	assert_eq(MatchClock.text(Sim.new(2, 1, 3)), "", "no limit: no clock")
	assert_eq(MatchClock.text(sim), "3:00", "full through the countdown")
	sim.frame = Sim.START_COUNT - Sim.GO_FRAMES
	assert_eq(MatchClock.text(sim), "3:00", "and at GO")
	sim.frame += 1
	assert_eq(MatchClock.text(sim), "3:00", "a second is shown until it is over")
	sim.frame += 60
	assert_eq(MatchClock.text(sim), "2:59")
	sim.frame = sim.time_frames - 1
	assert_eq(MatchClock.text(sim), "0:01")
	sim.frame = sim.time_frames
	assert_eq(MatchClock.text(sim), "0:00")
	assert_true(sim.timed_out(), "the sim ends on the frame the clock shows 0:00")


func test_the_stage_select_picks_the_time() -> void:
	var sel: StageSelect = add_child_autofree(StageSelect.new("colosseum", 3, 5))
	assert_eq(sel.minutes, 5, "the last pick")
	sel.add_time(1)
	assert_eq(sel.minutes, 8)
	sel.add_time(1)
	assert_eq(sel.minutes, 0, "round to off")
	sel.add_time(-1)
	assert_eq(sel.minutes, 8)
	sel.online = true
	sel.add_time(1)
	assert_eq(sel.minutes, 8, "training: no rules to pick")
	assert_eq(MatchClock.label(0), "TIME  off")
	assert_eq(MatchClock.label(3), "TIME  3:00")
	assert_eq(add_child_autofree(StageSelect.new("colosseum", 3, 7)).minutes, 0, "not one of the steps: off")


func test_a_picked_time_reaches_the_next_fight() -> void:
	var game := _game("gladiator")
	game._pick_stage()
	game.picker.add_time(3)  # off, 1, 2, 3 minutes
	game.picker.chosen.emit("swamp")
	assert_eq(game.sim.time_frames, MatchClock.frames(3))
	assert_eq(game.sim.start_left, Sim.START_COUNT)


# --- training ---

func test_training_is_a_fight_that_does_not_end_and_the_menu_ends_it() -> void:
	var game := _game("gladiator")
	MatchClock.minutes = 3
	game._train()
	assert_true(Training.on)
	assert_eq(Main.cpu_mode, Bot.Mode.STAND, "the dummy stands")
	assert_not_null(game.chooser, "the fighter select first")
	game._close_menu()
	game._restart()
	assert_eq(game.sim.start_lives, Training.LIVES)
	assert_eq(game.sim.start_left, 0, "no countdown")
	assert_eq(game.sim.time_frames, 0, "no clock")
	assert_eq(game.hud.corner, "Training")
	game._open_menu()
	assert_false(Training.on)
	assert_eq(Main.cpu_mode, Bot.Mode.FIGHT, "the next local fight meets a CPU that fights")
	assert_eq(game.hud.corner, "")


func test_the_pause_panel_has_the_training_row() -> void:
	var p: PausePanel = add_child_autofree(PausePanel.new())
	assert_null(_button(p, "Training options"), "not in a fight")
	Training.start()
	var mode := [Bot.Mode.STAND]
	p = add_child_autofree(PausePanel.new())
	Training.add_rows(p, mode[0], func(m: int) -> void: mode[0] = m)
	var open := _button(p, "Training options")  # the rows are on its page (tests/view/test_training_tools.gd)
	assert_lt(open.get_index(), _button(p, "Restart").get_index(), "over Restart")
	open.pressed.emit()
	var dummy := _button(p, "Dummy:")
	assert_eq(dummy.text, "Dummy: stands")
	dummy.pressed.emit()
	assert_eq(mode[0], Bot.Mode.SHIELD)
	assert_eq(dummy.text, "Dummy: shields")
	var hurt := _button(p, "Damage")
	assert_eq(hurt.text, "Damage: as dealt")
	hurt.pressed.emit()
	hurt.pressed.emit()
	assert_eq(Training.damage, 50)
	assert_eq(hurt.text, "Damage: 50%")
	_button(p, "Hit areas").pressed.emit()
	assert_true(Training.boxes)


func test_the_menus_lines_are_on_the_screen_and_none_lies_over_another() -> void:
	Menu.online = true
	var menu: Menu = add_child_autofree(Menu.new())
	for list: Control in [menu._main, menu._net]:
		for a: Control in list.get_children().filter(func(c: Control) -> bool: return c.visible):
			assert_true(Rect2(0, 0, 960, 540).encloses(a.get_rect()), str(a.get("text")))
			assert_gte(a.size.y, 40.0, "room for a finger")
			for b: Control in list.get_children().filter(func(c: Control) -> bool: return c.visible):
				assert_true(a == b or not a.get_rect().intersects(b.get_rect()), "%s, %s" % [a.get("text"), b.get("text")])
	Menu.online = WebRtcTransport.works()


func test_the_dummy_is_put_back_to_the_damage_picked_when_he_stands() -> void:
	var sim := Sim.new(2, 1, 3)
	for f in sim.fighters:
		f.state = S.IDLE
		f.percent = 12000
	Training.hold_damage(sim)
	assert_eq(sim.fighters[1].percent, 12000, "not in training: untouched")
	Training.start()
	Training.hold_damage(sim)
	assert_eq(sim.fighters[1].percent, 12000, "as dealt")
	Training.damage = 100
	Training.hold_damage(sim)
	assert_eq(sim.fighters[1].percent, 100000)
	assert_eq(sim.fighters[0].percent, 12000, "the player's own is his")
	sim.fighters[1].percent = 130000
	sim.fighters[1].state = S.HITSTUN
	Training.hold_damage(sim)
	assert_eq(sim.fighters[1].percent, 130000, "not while he flies")


# --- the moves list ---

func test_the_moves_list_is_made_from_the_move_data() -> void:
	for who in Sim.fighter_list():
		var m: Moves = Moves.from_file(Sim.MOVES_DIR + String(Sim.fighter_def(who).moves) + ".json")
		var rows: Array[Dictionary] = MovesList.rows(who)
		var by := {}
		for r in rows:
			by[r.move] = r
		for name: String in ["jab1", "fsmash", "dair", "grab"]:
			assert_true(by.has(name), "%s: %s has a row" % [who, name])
		var smash: Moves.Move = m.list[Moves.id_of("fsmash")]
		var most := 0
		var first := 999
		for h in smash.hitboxes:
			most = maxi(most, h.damage)
			first = mini(first, h.first)
		assert_string_contains(by["fsmash"].facts, MovesList.percent(most), "%s: the file's damage" % who)
		assert_string_contains(by["fsmash"].facts, "frame %d" % (first + 1), "%s: the file's first hit" % who)
		assert_eq(by.has("nspecial"), m.has_specials, "%s: a special's row only if he has one" % who)
		assert_eq(by.has(""), not m.has_specials, "%s: no specials is said plainly" % who)
		for id in range(Moves.NAMES.size(), mini(Moves.NAMES.size() + Moves.SPECIALS.size(), m.list.size())):
			var mv: Moves.Move = m.list[id]
			if mv != null and mv.counter != Moves.NONE:
				assert_string_contains(by[mv.name].facts, "counter", "%s: %s is a counter" % [who, mv.name])
			if mv != null and mv.shot >= 0 and mv.shot_held == 0:
				assert_string_contains(by[mv.name].facts, "throws", "%s: %s throws" % [who, mv.name])
			if mv != null and mv.on_land >= 0 and not m.list[mv.on_land].hitboxes.is_empty():
				var lands: Array = m.list[mv.on_land].hitboxes.map(func(h: Moves.Hitbox) -> int: return h.damage)
				assert_string_contains(by[mv.name].facts, MovesList.percent(lands.max()), "%s: the blow %s lands with" % [who, mv.name])
	var says := func(who: String, move: String) -> String: return MovesList.rows(who).filter(func(r: Dictionary) -> bool: return r.move == move)[0].facts
	assert_string_contains(says.call("pirate", "nspecial"), "12.2%, up to 22%", "the monkey's whole ride")
	assert_string_contains(says.call("pirate", "nspecial"), "hold to charge")
	assert_string_contains(says.call("monk", "uspecial"), "hold for more", "it gathers nothing")
	assert_string_contains(says.call("ronin", "nspecial"), "held past half: a blade of light")
	assert_eq(MovesList.rows("nobody"), [] as Array[Dictionary])
	assert_eq(MovesList.percent(210), "21%")
	assert_eq(MovesList.percent(135), "13.5%")


func test_the_moves_screen_opens_on_a_fighter_and_shows_the_move_picked() -> void:
	var screen: MovesScreen = add_child_autofree(MovesScreen.new("huscarl"))
	watch_signals(screen)
	assert_eq(screen.page, "huscarl")
	assert_eq(screen.lines.size(), screen._rows.size())
	assert_eq(screen.showing(), [0, 0], "the first move from its first frame")
	screen._t = int(screen._man.anims[screen._rows[0].move].len)
	assert_eq(screen.showing(), [-1, 0], "then he stands a moment")
	screen._t += MovesScreen.REST
	assert_eq(screen.showing(), [0, 0], "then it again")
	screen.lines[3].grab_focus()
	assert_eq(screen.showing(), [3, 0], "the one picked")
	assert_eq(screen.pages.size(), 3, "ground, air, specials and grab")
	for p in screen.pages.size():
		var last: int = (screen.pages[p + 1] if p + 1 < screen.pages.size() else screen.lines.size()) - 1
		assert_lt(screen.rect_of(last).end.y, 460.0, "page %d over the keys" % p)
	screen.show_page(MovesScreen.HOW)
	assert_null(screen._man, "the rules have no fighter")
	assert_eq(screen.showing()[0], -1)
	assert_eq(Array(MovesScreen.facts_of("up to 12%" + MovesList.BETWEEN + "frame 9" + MovesList.BETWEEN + "hits twice")), ["up to 12%", "frame 9", "hits twice"])
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	screen._input(esc)
	assert_signal_emitted(screen, "back")
	assert_eq(add_child_autofree(MovesScreen.new("nobody")).page, MovesScreen.HOW, "an unknown fighter: the rules")


func test_the_menu_and_the_pause_lead_to_the_new_screens() -> void:
	var menu: Menu = add_child_autofree(Menu.new())
	watch_signals(menu)
	for pair: Array in [["Training", "training"], ["How to play", "how"], ["Credits", "credits"]]:
		_button(menu, pair[0]).pressed.emit()
		assert_signal_emitted(menu, pair[1], pair[0])
	var p: PausePanel = add_child_autofree(PausePanel.new())
	watch_signals(p)
	_button(p, "Moves").pressed.emit()
	assert_signal_emitted(p, "moves")
	var game := _game()
	game._open_pause(0, false)
	game.pause.moves.emit()
	assert_not_null(game.guide)
	assert_eq(game.guide.page, "huscarl", "the pauser's fighter")
	assert_true(game._screen_open())
	game.guide.back.emit()
	assert_null(game.guide)
	assert_not_null(game.pause, "back to the pause")
	game._open_pause(2, false)  # a third pad's Start: he joins the next match, and has no fighter here
	game.pause.moves.emit()
	assert_eq(game.guide.page, "huscarl", "player 1's page")
	FramePlayer.new("ronin").free()
	FramePlayer.new("knight").free()
	game.guide.show_page("knight")
	assert_true(FramePlayer._cache.has("knight") and not FramePlayer._cache.has("ronin"), "one page's fighter at a time")


# --- the results ---

func test_the_hud_counts_kos_and_falls_nobody_caused_and_a_rematch_starts_from_none() -> void:
	var hud := Hud.new()
	add_child_autofree(hud)
	hud.sim = Sim.new(3, 1, 3)
	var events: Array[Dictionary] = [{"type": "ko", "player": 1, "attacker": 0}, {"type": "ko", "player": 2, "attacker": 0},
		{"type": "ko", "player": 2, "attacker": -1}, {"type": "hit", "attacker": 1, "target": 0}]
	hud.heard(events)
	assert_eq(Array(hud.kos), [2, 0, 0, 0, 0, 0, 0, 0])
	assert_eq(Array(hud.sds), [0, 0, 1, 0, 0, 0, 0, 0])
	hud.reset()
	assert_eq(Array(hud.kos), [0, 0, 0, 0, 0, 0, 0, 0])
	assert_eq(Array(hud.sds), [0, 0, 0, 0, 0, 0, 0, 0])


func test_the_results_without_stats_show_kos_with_three_or_four_fighters_only() -> void:
	var colours: Array[Color] = [Color.RED, Color.BLUE, Color.YELLOW]
	var tally: Array = [PackedInt32Array([5, 1, 0, 0]), PackedInt32Array([0, 0, 2, 0])]
	var texts := func(n: int) -> String:
		var sim := Sim.new(n, 1, 3)
		for i in range(1, n):
			sim.fighters[i].lives = 0
			sim.fighters[i].state = S.OUT
		var screen: ResultsScreen = add_child_autofree(ResultsScreen.new(sim, colours, 3, false, PackedStringArray(), [] as Array[bool], tally))
		return " | ".join(PackedStringArray(screen.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)))
	var three: String = texts.call(3)
	assert_string_contains(three, "KOs | 5 | Stocks | 3")
	assert_string_contains(three, "Self-KOs | 0")
	var two: String = texts.call(2)
	assert_false(two.contains("KOs"), "with two they only repeat the other's falls")
	assert_string_contains(two, "Falls | 0 | 3", "the page behind Details: his none, the other's three")


# --- the drawn poses ---

func test_the_second_idle_plays_at_the_end_of_every_second_loop() -> void:
	assert_eq(Poses.idle2_frame(0, 366, 72), -1)
	assert_eq(Poses.idle2_frame(732 - 72, 366, 72), 0, "it begins so that it ends with the loop")
	assert_eq(Poses.idle2_frame(731, 366, 72), 71)
	assert_eq(Poses.idle2_frame(732, 366, 72), -1, "and the idle picks up on its first drawing")
	assert_eq([Poses.idle2_frame(77, 30, 72), Poses.idle2_frame(78, 30, 72), Poses.idle2_frame(149, 30, 72)], [-1, 0, 71], "longer than two loops: once in five")
	var game := _game()
	game._entrance = false
	var f: Fighter = game.sim.fighters[0]
	var loops: int = game._len(0, "idle") * 2
	f.state = S.IDLE
	f.state_frame = loops - 1
	assert_eq(game._anim(0, f).slice(0, 2), ["idle2", float(game._len(0, "idle2") - 1)])
	f.state_frame = loops
	assert_eq(game._anim(0, f).slice(0, 2), ["idle", float(loops)], "the idle's own clock: its first drawing again")
	var plain: Fighter = game.sim.fighters[1]  # the Gladiator has none drawn
	plain.state = S.IDLE
	plain.state_frame = loops - 1
	assert_eq(game._anim(1, plain)[0], "idle")


func test_a_fighter_with_an_entrance_kneels_and_rises_under_the_countdown() -> void:
	var game := _game()
	assert_true(game._entrance, "a match with a countdown")
	var f: Fighter = game.sim.fighters[0]
	var rise: int = game._len(0, "respawn")
	f.state = S.IDLE
	game.sim.frame = 4
	f.state_frame = 2
	assert_eq(game._anim(0, f).slice(0, 2), ["respawn", 0.0], "on his knee first")
	game.sim.frame = Poses.ENTRANCE_HOLD + 9
	f.state_frame = Poses.ENTRANCE_HOLD + 7
	assert_eq(game._anim(0, f).slice(0, 2), ["respawn", 7.0], "then he rises")
	game.sim.frame = Poses.ENTRANCE_HOLD + rise + 2
	f.state_frame = Poses.ENTRANCE_HOLD + rise
	assert_eq(game._anim(0, f).slice(0, 2), ["idle", 0.0], "and his idle starts on its first drawing")
	f.state_frame = 3  # he moved and stands again: no second entrance
	assert_eq(game._anim(0, f).slice(0, 2), ["idle", 3.0])
	var plain: Fighter = game.sim.fighters[1]
	plain.state = S.IDLE
	plain.state_frame = 2
	game.sim.frame = 4
	assert_eq(game._anim(1, plain)[0], "idle", "the Gladiator has no entrance drawn for him")
	game.sim.start_left = 0  # as training starts, and as the tests that take the countdown away after _restart()
	f.state_frame = 2
	assert_eq(game._anim(0, f)[0], "idle", "no countdown: no entrance")
	assert_false(game._entrance)


func test_a_winner_in_the_air_keeps_his_own_drawing() -> void:
	var game := _game("gladiator")
	game._entrance = false
	var f: Fighter = game.sim.fighters[0]
	game.sim.fighters[1].lives = 0
	game.sim.fighters[1].state = S.OUT
	game._won_at = game.sim.frame
	f.state = S.IDLE
	f.ground = 0
	assert_eq(game._anim(0, f)[0], "victory", "on the ground: his pose")
	f.state = S.AIR
	f.ground = -1
	f.vy = 100
	assert_ne(game._anim(0, f)[0], "victory", "in the air he does not stand on nothing")
	f.state = S.RESPAWN
	assert_eq(game._anim(0, f)[0], "victory", "on his respawn point he does, as before")


# --- the rumble ---

func test_the_rumble_follows_the_blow() -> void:
	var light: PackedFloat32Array = Rumble.strength({"type": "hit", "kb": 30}, true)
	var heavy: PackedFloat32Array = Rumble.strength({"type": "hit", "kb": 170}, true)
	assert_gt(heavy[1], light[1], "a heavier blow shakes harder")
	assert_gt(heavy[2], light[2], "and longer")
	assert_true(heavy[1] <= 1.0, "never past the motor's most")
	assert_lt(Rumble.strength({"type": "hit", "kb": 170}, false)[0], heavy[1], "the one who lands it feels a tick")
	assert_eq(Rumble.strength({"type": "ko"}, true)[1], 1.0, "a lost stock: all of it")
	assert_true(Rumble.strength({"type": "land"}, true).is_empty(), "a landing is nothing")
	assert_true(Rumble.strength({"type": "shield_break"}, false).is_empty())
	var asked: Array[int] = []
	var pads := func(i: int) -> Array:
		asked.append(i)
		return []
	Rumble.set_on(true)
	Rumble.heard([{"type": "hit", "attacker": 0, "target": 1, "kb": 80}] as Array[Dictionary], pads)
	assert_eq(asked, [1, 0] as Array[int], "the one hit, then the one who hit")
	asked.clear()
	Rumble.set_on(false)
	Rumble.heard([{"type": "hit", "attacker": 0, "target": 1, "kb": 80}] as Array[Dictionary], pads)
	assert_eq(asked, [] as Array[int], "switched off: nobody")
	Rumble._loaded = false
	Rumble.on = true
	Rumble.load_file()
	assert_false(Rumble.on, "the switch is kept in its file")


# --- the credits ---

func test_the_credits_read_as_plain_text() -> void:
	var text: String = CreditsScreen.plain("# Credits\n\nThe `art/fx/` frames are by\n[pixelfx](https://example.test/p) (MIT).\n\nMusic:\n- Piano: A\n- Cello: B\n")
	assert_eq(text, "Credits\n\nThe art/fx/ frames are by pixelfx (MIT).\n\nMusic:\n- Piano: A\n- Cello: B")
	var screen: CreditsScreen = add_child_autofree(CreditsScreen.new())
	var all: String = " ".join(PackedStringArray(screen.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)))
	for name: String in ["Gregor Quendel", "Salamander", "Cinzel", "Alegreya"]:
		assert_string_contains(all, name, "a credit a player can find")
	assert_false(all.contains("art/") or all.contains(".py"), "no file names: they say nothing to a player")


# --- the Ronin's hold ---

func test_the_one_he_holds_hangs_at_his_fist_and_is_pulled_in_for_the_throw() -> void:
	var by := Fighter.new()
	by.facing = -1
	by.state = Fighter.State.GRAB_HOLD
	assert_eq(Main.at_fist(by, "ronin"), Vector2(-12, 0))
	assert_eq(Main.at_fist(by, "knight"), Vector2.ZERO)
	by.state = Fighter.State.THROW
	for k in 4:
		by.grab_kind = k
		by.state_frame = 0
		assert_eq(Main.at_fist(by, "ronin"), Vector2(-12, 0), "from the hold")
		by.state_frame = Main.IN_HAND.ronin[k][-1][0]
		assert_almost_eq(Main.at_fist(by, "ronin").x, 0.0, 5.0, "near the place he flies from")
		var mv: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/moves/ring_dao.json")).grab.throws
		assert_eq(int(mv["fbud"[k]].release), int(Main.IN_HAND.han_vanguard[k][-1][0]), "the Vanguard's hand has him until the throw lets go")
		mv = JSON.parse_string(FileAccess.get_file_as_string("res://content/moves/pilum_scutum.json")).grab.throws
		assert_eq(int(mv["fbud"[k]].release), int(Main.IN_HAND.legionary[k][-1][0]), "and the Legionary's")
		mv = JSON.parse_string(FileAccess.get_file_as_string("res://content/moves/sabre_shield.json")).grab.throws
		assert_eq(int(mv["fbud"[k]].release), int(Main.IN_HAND.immortal[k][-1][0]), "and the Immortal's")


## Let go, he does not jump to the sim's own place: what is left of the hand's runs out over four frames, up and down as well.
func test_the_one_let_go_leaves_the_fist_without_a_jump() -> void:
	var game := _game("ronin")
	var by: Fighter = game.sim.fighters[0]
	var held: Fighter = game.sim.fighters[1]
	for k in 5:  # the four throws, and one who breaks free
		held.state = Fighter.State.HELD
		held.partner = 1
		by.state = Fighter.State.THROW if k < 4 else Fighter.State.GRAB_HOLD
		by.grab_kind = k % 4
		by.state_frame = Main.IN_HAND.ronin[k % 4][-1][0] - 1
		var home := Vector2(held.x, held.y) / Fighter.SUB
		var at: Vector2 = game._shown_pos(1) - home
		assert_almost_eq(at, Main.at_fist(by, "ronin"), Vector2(0.01, 0.01))
		held.state = Fighter.State.HITSTUN
		held.partner = 0
		for n in 4:
			game.sim.frame += 1
			var now: Vector2 = game._shown_pos(1) - home
			assert_lte(now.distance_to(at), 5.0, "hold %d, frame %d" % [k, n])
			at = now
		assert_eq(at, Vector2.ZERO)
	game._shown_pos(1)
	game.sim.frame -= 20
	assert_eq(game._shown_pos(1) - Vector2(held.x, held.y) / Fighter.SUB, Vector2.ZERO)
	game.sim.frame += 18
	assert_eq(game._shown_pos(1) - Vector2(held.x, held.y) / Fighter.SUB, Vector2.ZERO, "forgotten when the frame went back")
