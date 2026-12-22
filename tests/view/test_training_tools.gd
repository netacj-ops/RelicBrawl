extends GutTest
## Training's tools (view/training.gd, the hooks in view/main.gd's _advance): the speed and the frame step, the reset
## of positions and the one to three dummies, the combo counter, player 1's input list, the launch line, the page
## of rows with the Bot's training vars, and the overlay.

const Main := preload("res://view/main.gd")
const S := Fighter.State


func after_each() -> void:
	Training.bot = load("res://view/bot.gd")
	Main.cpu_mode = Training.leave()  # statics: they would stay for the tests after this one
	InputReader.taps.clear()


func _game() -> Node2D:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.count = 2
	game.picks[0] = "gladiator"
	game.picks[1] = "ronin"
	game._close_menu()
	Main.cpu_mode = Training.start()
	game._restart()
	game.hud.bots.assign([false, true, true, true])  # as view/main.gd _physics_process tells it
	return game


func _row(rows: Array, name: String) -> Array:
	for r: Array in rows:
		if r[0] == name:
			return r
	return []


func _hit(sim: Sim, damage: int, tumble := false) -> void:
	sim.events = [{"type": "hit", "attacker": 0, "target": 1, "damage": damage, "tumble": tumble}]
	sim.fighters[1].state = S.HITSTUN


func test_the_speed_row_steps_the_fight_every_second_or_fourth_frame() -> void:
	var game := _game()
	for n in 8:
		game._advance()
	assert_eq(game.sim.frame, 8, "speed 1")
	Training.speed = 2
	for n in 8:
		game._advance()
	assert_eq(game.sim.frame, 12, "1/2")
	Training.speed = 4
	for n in 8:
		game._advance()
	assert_eq(game.sim.frame, 14, "1/4")


func test_a_tap_on_a_frame_that_does_not_step_waits_for_the_one_that_does() -> void:
	Training.start()
	Training.speed = 4
	Training._tick = 0
	InputReader.taps.append("key:1")
	assert_false(Training.runs())
	InputReader.taps.clear()  # as view/main.gd does every tick
	assert_false(Training.runs())
	assert_false(Training.runs())
	assert_true(Training.runs())
	assert_true("key:1" in InputReader.taps)
	Training.leave()
	assert_true(Training.runs(), "not in training: every frame")


func test_frame_step_holds_the_fight_and_lets_one_frame_through_a_press() -> void:
	var game := _game()
	Training.frame_step = true
	for n in 5:
		game._advance()
	assert_eq(game.sim.frame, 0, "the fight stands")
	Training.step()
	for n in 5:
		game._advance()
	assert_eq(game.sim.frame, 1, "one frame a press")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_PERIOD
	key.pressed = true
	Training._overlay._unhandled_input(key)
	game._advance()
	assert_eq(game.sim.frame, 2, "the period key steps")


func test_reset_positions_puts_everybody_back_and_the_dummies_row_makes_one_to_three() -> void:
	var game := _game()
	for n in 30:
		game._advance()
	game.sim.fighters[0].percent = 40000
	game.sim.fighters[0].x += 9000
	Training.combo = 3
	var spawn: int = game.sim.stage.spawns_px[0].x * Fighter.SUB
	Training.reset(game)
	assert_eq(game.sim.frame, 0)
	assert_eq(game.sim.fighters[0].percent, 0, "the player at 0 %")
	assert_eq(game.sim.fighters[0].x, spawn, "on his spawn")
	assert_eq(Training.combo, 0)
	assert_eq(game.sim.start_lives, Training.LIVES, "still training")
	var mode: Array[int] = [Bot.Mode.STAND]
	var count: Array = _row(Training.rows(mode, func(_m: int) -> void: pass, game), "Dummies")
	assert_eq(count[1], ["1", "2", "3"])
	count[3].call(2)
	assert_eq(game.sim.fighters.size(), 4, "three dummies")
	assert_eq(game.sim.fighter_names[3], "ronin", "each the first dummy's fighter")
	assert_true(game._is_cpu(2) and game._is_cpu(3))
	game.picks[3] = "gladiator"
	Training.reset(game)
	assert_eq(game.sim.fighter_names[3], "gladiator", "a reset keeps the fighters picked")
	Training.damage = 100
	for n in 40:
		game._advance()
	assert_eq(game.sim.fighters[3].percent, 100000, "the Damage row holds every dummy")
	var back := InputEventKey.new()
	back.physical_keycode = KEY_BACKSPACE
	back.pressed = true
	Training._overlay._unhandled_input(back)
	assert_eq(game.sim.frame, 0, "Backspace resets")
	count[3].call(0)
	assert_eq(game.sim.fighters.size(), 2, "and one again")


func test_the_dummies_row_leaves_local_plays_seats_and_fighters_as_they_were() -> void:
	var game := _game()
	game.picks[2] = "knight"
	game.picks[3] = "chief"
	var mode: Array[int] = [Bot.Mode.STAND]
	_row(Training.rows(mode, func(_m: int) -> void: pass, game), "Dummies")[3].call(2)
	game._advance()
	assert_eq([game.count, game.picks[2]], [4, "ronin"])
	var sim: Sim = game.sim
	Main.cpu_mode = Training.leave()
	assert_eq([game.count, game.picks[2], game.picks[3]], [2, "knight", "chief"])
	assert_ne(game.sim, sim)
	assert_eq(game.sim.fighters.size(), 2, "a fight of that many stands behind the menu")


func test_a_restart_drops_the_last_fights_counter_and_line() -> void:
	var game := _game()
	game._advance()
	Training.combo = 3
	Training._who = 1
	Training.forecast(game.sim)
	game._restart()
	game._advance()
	assert_eq(Training.combo, 0)
	assert_true(Training._ahead.is_empty())


func test_the_combo_counter_counts_hits_damage_and_the_last_hit_and_clears_after_control() -> void:
	var sim := Sim.new(2, 1, 3)
	var cpu: Array[bool] = [false, true]
	Training.start()
	assert_eq(Training.combo_text(), "Combo 0   Damage 0 %   Last hit 0 %")
	_hit(sim, 12000)
	Training.heard(sim, cpu, InputFrame.NEUTRAL)
	_hit(sim, 4500)
	Training.heard(sim, cpu, InputFrame.NEUTRAL)
	assert_eq(Training.combo_text(), "Combo 2   Damage 16.5 %   Last hit 4.5 %")
	sim.events = [{"type": "hit", "attacker": 1, "target": 0, "damage": 3000}]
	Training.heard(sim, cpu, InputFrame.NEUTRAL)
	assert_eq(Training.combo, 2, "a hit on the player is no combo")
	sim.events = []
	for n in 200:
		Training.heard(sim, cpu, InputFrame.NEUTRAL)
	assert_eq(Training.combo, 2, "it runs while he is in hitstun")
	sim.fighters[1].state = S.IDLE
	for n in Training.COMBO_END:
		Training.heard(sim, cpu, InputFrame.NEUTRAL)
	assert_eq(Training.combo, 2, "30 frames of control: still shown")
	Training.heard(sim, cpu, InputFrame.NEUTRAL)
	assert_eq(Training.combo_text(), "Combo 0   Damage 0 %   Last hit 4.5 %", "then it clears")
	_hit(sim, 1000)
	Training.heard(sim, cpu, InputFrame.NEUTRAL)
	assert_eq(Training.combo, 1, "the next hit starts a new one")
	sim.events = []
	sim.fighters[1].state = S.KNOCKDOWN
	sim.fighters[1].state_frame = 0
	for n in 100:
		Training.heard(sim, cpu, InputFrame.NEUTRAL)
	assert_eq(Training.combo, 1, "it runs through a knockdown's bound")
	sim.fighters[1].state_frame = Fighter.DOWN_BOUND
	for n in Training.COMBO_END + 1:
		Training.heard(sim, cpu, InputFrame.NEUTRAL)
	assert_eq(Training.combo, 0, "lying after it he can get up")


func test_the_counter_says_what_a_real_smash_did() -> void:
	var sim := Sim.new(2, 1, 3, Tuning.from_file(), Moves.from_file(), PackedStringArray(["gladiator", "ronin"]))
	var cpu: Array[bool] = [false, true]
	Training.start()
	var b: Fighter = sim.fighters[1]
	for i in 2:  # face to face on the floor
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = (200 + i * 24) * Fighter.SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1 - 2 * i
	for n in 80:
		sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SMASH, 0, 0) if n == 0 else InputFrame.NEUTRAL, InputFrame.NEUTRAL]))
		Training.heard(sim, cpu, InputFrame.NEUTRAL)
		if b.percent > 0:
			break
	assert_between(b.percent, 5000, 40000, "a smash landed")
	assert_eq(Training.combo, 1)
	assert_eq(Training.combo_damage, b.percent, "the damage he took")
	assert_eq(Training.last_hit, b.percent)
	assert_almost_eq(Training.tenths(Training.last_hit).to_float(), b.percent / 1000.0, 0.051)


func test_only_the_players_blows_count_and_the_counter_follows_one_dummy() -> void:
	var sim := Sim.new(4, 1, 3)
	var cpu: Array[bool] = [false, true, true, true]
	Training.start()
	Training.line_on = true
	sim.events = [{"type": "hit", "attacker": 1, "target": 2, "damage": 5000, "tumble": true}]
	sim.fighters[2].state = S.HITSTUN
	Training.heard(sim, cpu, InputFrame.NEUTRAL)
	assert_eq(Training.combo, 0, "a dummy hit a dummy")
	assert_true(Training._ahead.is_empty(), "and no launch line")
	_hit(sim, 3000)
	Training.heard(sim, cpu, InputFrame.NEUTRAL)
	assert_eq(Training.combo, 1)
	sim.fighters[1].state = S.IDLE
	sim.events = [{"type": "hit", "attacker": 2, "target": 3, "damage": 5000, "tumble": false}]
	for n in Training.COMBO_END + 1:
		Training.heard(sim, cpu, InputFrame.NEUTRAL)
	assert_eq(Training.combo, 0, "another dummy's hitstun keeps nothing going")
	_hit(sim, 3000)
	sim.events.append({"type": "hit", "attacker": 0, "target": 2, "damage": 3000, "tumble": false})
	Training.heard(sim, cpu, InputFrame.NEUTRAL)
	assert_eq(Training.combo, 1, "one blow on two dummies is one hit")
	sim.events = [{"type": "hit", "attacker": 0, "target": 3, "damage": 2000, "tumble": false}]
	Training.heard(sim, cpu, InputFrame.NEUTRAL)
	assert_eq([Training.combo, Training.combo_damage], [1, 2000], "a hit on another begins his own")


func test_the_input_list_keeps_the_last_twelve_changes_with_their_frames() -> void:
	var sim := Sim.new(2, 1, 3)
	var cpu: Array[bool] = [false, true]
	Training.start()
	var right: int = InputFrame.pack(InputFrame.ATTACK | InputFrame.JUMP, 100, 0)
	for n in 3:
		Training.heard(sim, cpu, InputFrame.NEUTRAL)
	for n in 5:
		Training.heard(sim, cpu, right)
	Training.heard(sim, cpu, InputFrame.pack(InputFrame.ATTACK | InputFrame.JUMP, 127, 0))
	assert_eq(Training.seen.size(), 2)
	assert_eq(Training.seen[0][1], 6, "the newest first, held 6 frames: a harder push is the same direction")
	assert_eq(Training.seen[1][1], 3)
	assert_eq(Training.key_dir(Training.seen[0][0]), Vector2(1, 0))
	assert_eq(Training.key_words(Training.seen[0][0]), "%s + %s" % [Bindings.action_name("attack"), Bindings.action_name("jump")])
	assert_eq(Training.key_dir(Training.input_key(InputFrame.pack(0, -100, -100))), Vector2(-1, -1), "up and left")
	assert_eq(Training.key_dir(Training.seen[1][0]), Vector2.ZERO)
	assert_eq(Training.key_words(Training.input_key(InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_UP))),
		Bindings.action_name("smash") + " + right stick up")
	for n in 40:
		Training.heard(sim, cpu, right if n % 2 == 0 else InputFrame.NEUTRAL)
	assert_eq(Training.seen.size(), Training.LOG)


func test_the_launch_line_is_the_sims_own_forecast_and_leaves_the_sim_as_it_was() -> void:
	var sim := Sim.new(2, 1, 3)
	var cpu: Array[bool] = [false, true]
	var none := PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL])
	for n in 30:
		sim.step(none)
	Training.start()
	_hit(sim, 10000, true)
	Training.heard(sim, cpu, InputFrame.NEUTRAL)
	Training.look_ahead(sim)
	assert_eq(Training.line.size(), 0, "off at first")
	Training.line_on = true
	sim.fighters[1].state = S.IDLE
	var before: int = sim.checksum()
	var frame: int = sim.frame
	Training.forecast(sim)
	Training.look_ahead(sim)
	assert_between(Training.line.size(), 1, Training.AHEAD, "a tick works out a part of it")
	for n in 2 * Training.LINE_FRAMES / Training.AHEAD:
		Training.look_ahead(sim)
	assert_true(Training._ahead.is_empty(), "done")
	assert_eq(sim.checksum(), before, "the state is put back")
	assert_eq(sim.frame, frame)
	assert_eq(Training.line.size(), Training.LINE_FRAMES, "90 frames")
	assert_eq(Training.line_ko, -1, "he stands: no KO")
	var f: Fighter = sim.fighters[1]
	f.state = S.AIR
	f.x = sim.stage.blast_right - 20 * Fighter.SUB
	f.y = 100 * Fighter.SUB
	f.vx = 8 * Fighter.SUB
	_hit(sim, 10000, true)
	f.state = S.AIR
	var events: Array[Dictionary] = sim.events
	before = sim.checksum()
	Training.heard(sim, cpu, InputFrame.NEUTRAL)
	for n in 3:
		Training.look_ahead(sim)
	assert_eq(sim.checksum(), before)
	assert_eq(sim.events, events, "the step's events are still there for the effects")
	assert_gt(Training.line.size(), 0)
	assert_lt(Training.line.size(), 20, "it ends at the blast line")
	assert_eq(Training.line_ko, Training.line.size() - 1, "KO where it crosses")


func test_the_rows_have_the_wording_and_a_bot_row_only_where_the_bot_has_the_var() -> void:
	Training.start()
	var mode: Array[int] = [Bot.Mode.STAND]
	var rows: Array = Training.rows(mode, func(m: int) -> void: mode[0] = m, null)
	var names: Array = rows.map(func(r: Array) -> String: return r[0])
	for name: String in ["Dummy", "Dummies", "Damage", "Speed", "Frame step", "Combo counter", "Inputs", "Launch line", "Hit areas"]:
		assert_true(name in names, name)
	for row: Array in Training.BOT_ROWS:
		assert_eq(row[0] in names, Training.bot.get(row[1]) != null, "%s: only with the Bot's var" % row[0])
	var dummy: Array = _row(rows, "Dummy")
	assert_eq(dummy[1][0], "stands")
	assert_eq(dummy[1][-1], "player 2 plays him")
	assert_eq(dummy[1].size(), Training.MODES.filter(func(m: Array) -> bool: return Bot.Mode.has(m[0])).size())
	dummy[3].call(1)
	assert_eq(mode[0], Bot.Mode.SHIELD)
	assert_eq(dummy[2].call(), 1)
	for pair: Array in [["Frame step", 0], ["Combo counter", 0], ["Inputs", 0], ["Launch line", 0], ["Hit areas", 0], ["Speed", 0]]:
		assert_eq(_row(rows, pair[0])[2].call(), pair[1], pair[0] + ": its default first")
	assert_eq(_row(rows, "Combo counter")[1], ["on", "off"])
	_row(rows, "Combo counter")[3].call(1)
	assert_false(Training.combo_on)
	_row(rows, "Speed")[3].call(2)
	assert_eq(Training.speed, 4)
	var fake := GDScript.new()  # a Bot with part 3's training vars
	fake.source_code = "extends RefCounted\nstatic var escape := 0\nstatic var tech := 0\nstatic var getup := 0\nstatic var di := 0\nstatic var after_shield := 0\n"
	fake.reload()
	Training.bot = fake
	rows = Training.rows(mode, func(_m: int) -> void: pass, null)
	names = rows.map(func(r: Array) -> String: return r[0])
	assert_eq(names.slice(3, 8), ["After a hit", "Tech", "Getup", "DI", "After shield"], "after Damage, in the plan's order")
	assert_eq(_row(rows, "Tech")[1], ["never", "in place", "toward", "away", "random"])
	_row(rows, "DI")[3].call(5)
	assert_eq(fake.get("di"), 5, "the row sets the Bot's var")
	assert_eq(_row(rows, "DI")[2].call(), 5)
	Training.leave()
	assert_eq(fake.get("di"), 0, "leaving training puts the Bot back")


func test_the_pause_panel_opens_the_page_of_training_options() -> void:
	Training.start()
	var p: PausePanel = add_child_autofree(PausePanel.new())
	var mode := [Bot.Mode.STAND]
	Training.add_rows(p, mode[0], func(m: int) -> void: mode[0] = m)
	var open: Button = null
	for b: Button in p.find_children("*", "Button", true, false):
		if b.text == "Training options":
			open = b
	assert_not_null(open)
	assert_lt(open.get_index(), p._restart_button.get_index(), "over Restart")
	open.pressed.emit()
	var page: Training.Page = null
	for c in p.get_children():
		if c is Training.Page:
			page = c
	assert_not_null(page, "the page is the panel's child: it closes with it")
	var texts: Array = page.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	for t: String in ["Dummy: stands", "Dummies: 1", "Damage: as dealt", "Speed: 1", "Frame step: off", "Combo counter: on",
			"Inputs: off", "Launch line: off", "Hit areas: off", "Reset positions", "Back"]:
		assert_true(t in texts, t)
	for b: Button in page.find_children("*", "Button", true, false):
		if b.text == "Dummy: stands":
			b.pressed.emit()
			assert_eq(b.text, "Dummy: shields")
		if b.text == "Launch line: off":
			b.pressed.emit()
			assert_eq(b.text, "Launch line: on")
	assert_eq(mode[0], Bot.Mode.SHIELD)
	assert_true(Training.line_on)
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	page._input(esc)
	assert_true(page.is_queued_for_deletion(), "Esc: back to the pause panel")
	assert_false(p.is_queued_for_deletion())


## A press or a release goes through the viewport, as a real one: every node that listens hears it.
func _push(event: InputEvent, pressed: bool) -> void:
	event.set("pressed", pressed)
	get_viewport().push_input(event)


func test_a_pad_and_wasd_work_the_page_one_step_a_press() -> void:
	Training.start()
	var p: PausePanel = add_child_autofree(PausePanel.new())
	Training.add_rows(p, Bot.Mode.STAND, func(_m: int) -> void: pass)
	(p.box.get_child(p._restart_button.get_index() - 1) as Button).pressed.emit()
	await wait_process_frames(3)
	var page: Training.Page = p.get_children().filter(func(c: Node) -> bool: return c is Training.Page)[0]
	var rows: Array = page.find_children("*", "GridContainer", true, false)[0].get_children()
	var b: Button = rows.filter(func(r: Button) -> bool: return r.text == "Frame step: off")[0]
	b.grab_focus()
	var right := InputEventJoypadButton.new()
	right.button_index = JOY_BUTTON_B
	_push(right, true)
	_push(right, false)
	assert_eq(b.text, "Frame step: on", "one press, one step")
	assert_true(Training.frame_step)
	rows[0].grab_focus()
	var s := InputEventKey.new()
	s.physical_keycode = KEY_S
	_push(s, true)
	_push(s, false)
	assert_eq(get_viewport().gui_get_focus_owner(), rows[2], "S: the row under it")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	_push(esc, true)
	_push(esc, false)
	await wait_process_frames(3)
	assert_false(is_instance_valid(page), "Esc closes the page")
	assert_true(p.is_processing_input(), "the pause panel listens again")
	p._restart_button.grab_focus()
	_push(right, true)
	_push(right, false)
	assert_eq(p._restart_button.text, PausePanel.RESTART_SURE)


func test_the_overlay_is_there_in_training_only() -> void:
	var game := _game()
	game._advance()
	assert_true(is_instance_valid(Training._overlay))
	assert_eq(Training._overlay.get_parent(), game)
	Main.cpu_mode = Training.leave()
	await wait_process_frames(3)
	assert_false(is_instance_valid(Training._overlay), "gone with training")
	game._restart()
	game._advance()
	assert_false(is_instance_valid(Training._overlay), "a fight has none")
