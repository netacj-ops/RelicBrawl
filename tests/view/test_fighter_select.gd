extends GutTest
## The fighter select (view/fighter_select.gd): each person moves his own cursor and picks with his own input; the
## CPU shows Random and gets a real fighter on the confirm.

const N := InputFrame.NEUTRAL
const ATTACK := InputFrame.NEUTRAL | InputFrame.ATTACK
const SPECIAL := InputFrame.NEUTRAL | InputFrame.SPECIAL

var cpu: Array[bool] = [false, false, true]
var screen: FighterSelect


var _real_names := ""


func before_all() -> void:
	_real_names = PlayerNames.path
	PlayerNames.path = "user://test_select_names_%d.json" % OS.get_process_id()  # confirm() saves the names


func after_all() -> void:
	DirAccess.remove_absolute(PlayerNames.path)
	PlayerNames.path = _real_names
	PlayerNames.list = PackedStringArray(["", "", "", ""])


func after_each() -> void:
	InputReader.keys_used.fill(-InputReader.KEYS_FRESH - 1)  # Enter and the arrows mark keyboard 1 played: not for the tests after


func before_each() -> void:
	PlayerNames.list = PackedStringArray(["", "", "", ""])
	PlayerNames.names = PlayerNames.PRESETS.slice(1)
	cpu = [false, false, true]
	screen = FighterSelect.new(PackedStringArray(["knight", "knight", "knight", "knight"]), func() -> Array[bool]: return cpu)
	add_child_autofree(screen)
	screen.set_physics_process(false)  # the test feeds the inputs, not the real devices (after add_child, which turns it on)


func _tap(p: int, input: int) -> void:
	screen.feed(p, input)
	screen.feed(p, N)


func test_each_player_moves_his_own_cursor_and_picks() -> void:
	_tap(1, InputFrame.pack(0, 127, 0))
	assert_eq(screen._ids[screen.cursor[1]], "huscarl", "player 2 on the Jarl")
	assert_eq(screen._ids[screen.cursor[0]], "knight", "player 1 did not move")
	screen.feed(1, InputFrame.pack(0, 127, 0))
	screen.feed(1, InputFrame.pack(0, 120, 0))
	assert_eq(screen._at[1], 4, "a held stick moves once")
	_tap(1, InputFrame.pack(0, -127, 0))
	assert_eq(screen._ids[screen.cursor[1]], "huscarl", "back on the Jarl")
	assert_ne(screen._ids[screen.cursor[2]], FighterSelect.RANDOM, "the CPU shows the fighter he plays")
	assert_true(screen.picked[2], "and needs nobody")
	_tap(0, ATTACK)
	assert_false(screen.all_ready(), "player 2 has not picked")
	_tap(1, ATTACK)
	_tap(1, InputFrame.pack(0, 127, 0))
	assert_eq(screen._ids[screen.cursor[1]], "huscarl", "a picked cursor stays")
	watch_signals(screen)
	_tap(0, ATTACK)
	assert_signal_emitted(screen, "chosen")
	var picks: PackedStringArray = get_signal_parameters(screen, "chosen")[0]
	assert_eq(picks.slice(0, 2), PackedStringArray(["knight", "huscarl"]))
	assert_true(picks[2] in Sim.fighter_list(), "Random became a real fighter")
	assert_eq(picks.size(), 3)


func test_special_takes_the_pick_back_then_goes_back() -> void:
	watch_signals(screen)
	_tap(0, ATTACK)
	assert_true(screen.picked[0])
	_tap(0, SPECIAL)
	assert_false(screen.picked[0])
	assert_signal_not_emitted(screen, "back")
	_tap(0, SPECIAL)
	assert_signal_emitted(screen, "back")


func test_a_gamepad_joining_adds_a_player() -> void:
	cpu = [false, false, true, false]
	screen._refresh()
	assert_false(screen.all_ready(), "the new person picks too")
	assert_eq(screen._cpu.size(), 4)


func test_up_and_down_step_through_names_and_a_click_types_one() -> void:
	_tap(1, ATTACK)  # his chip is down: up and down name him now
	_tap(1, InputFrame.pack(0, 0, 127))
	assert_eq(PlayerNames.list[1], PlayerNames.PRESETS[1], "down: the next name")
	assert_eq(screen._ids[screen.cursor[1]], "knight", "the fighter did not change")
	_tap(1, InputFrame.pack(0, 0, -127))
	assert_eq(PlayerNames.shown(1), "P2", "up: back to P2")
	screen.edit_name(0)
	screen._edit.text_submitted.emit("  Max <3  ")
	assert_eq(PlayerNames.list[0], "Max 3", "cleaned")
	assert_null(screen._edit, "the box closes")
	PlayerNames.list[0] = ""
	PlayerNames.load_file()
	assert_eq(PlayerNames.list[0], "Max 3", "and saved")


func test_the_roster_puts_random_last_and_a_click_on_the_banner_goes_on() -> void:
	var last: int = screen._ids.size() - 1
	assert_eq(screen._tile(last), screen._slot(FighterSelect.RANDOM_SLOT), "Random in its own slot")
	assert_eq(screen._tile(screen._ids.find("knight")), screen._slot(2), "the Knight in the third")
	assert_eq(screen._id_at(screen._slot_at(screen._tile(screen._ids.find("huscarl")).get_center())), screen._ids.find("huscarl"), "a click finds the Jarl's tile")
	_tap(0, ATTACK)
	_tap(1, ATTACK)
	assert_true(screen.all_ready())
	watch_signals(screen)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = FighterSelect.BANNER.get_center()
	screen._input(click)
	assert_signal_emitted(screen, "chosen", "READY TO FIGHT goes on")


func test_a_typed_name_survives_the_stick_and_enter_picks_for_player_1() -> void:
	PlayerNames.list[1] = "Max"
	_tap(1, ATTACK)
	_tap(1, InputFrame.pack(0, 0, 127))
	assert_eq(PlayerNames.list[1], PlayerNames.PRESETS[0], "down: past the typed name, round to the first preset")
	_tap(1, InputFrame.pack(0, 0, -127))
	assert_eq(PlayerNames.list[1], "Max", "up: the typed name again")
	var enter := InputEventKey.new()
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	screen._input(enter)
	assert_true(screen.picked[0], "Enter picks for keyboard 1")


func test_a_pad_taking_a_cpu_seat_with_special_does_not_go_back() -> void:
	watch_signals(screen)
	screen._last[2] = N
	cpu = [false, false, false]  # a pad took seat 3; the reader sees its button still held
	screen._refresh()
	screen._last[2] = SPECIAL  # what _refresh read from the pad
	screen.feed(2, SPECIAL)
	assert_signal_not_emitted(screen, "back", "the seating press is not a fresh Special")
	var start := InputEventJoypadButton.new()
	start.device = 42  # no seat
	start.button_index = JOY_BUTTON_START
	start.pressed = true
	screen.picked = [true, true, true, false]
	screen._input(start)
	assert_signal_not_emitted(screen, "chosen", "an unseated pad's Start does not confirm")


## The polish plan's item 4: a CPU card shows a fighter, not Random, and its level steps 1-9 on a click.
func test_a_cpu_seat_shows_a_fighter_and_a_level() -> void:
	screen._refresh()
	assert_ne(screen._ids[screen.cursor[2]], FighterSelect.RANDOM, "the CPU plays a fighter")
	FighterSelect.levels[2] = 9
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = screen._level_rect(2).get_center()
	screen._input(click)
	assert_eq(FighterSelect.levels[2], 1, "9 wraps to 1")
	FighterSelect.levels[2] = 9


## A pad or the keys edit a CPU seat: Shield goes to the CPU card, the stick changes its fighter
## (left, right) and level (up, down), Special lets go.
func test_a_picked_player_edits_the_cpu_with_shield_and_the_stick() -> void:
	screen._refresh()
	_tap(0, ATTACK)  # P1 picks
	FighterSelect.levels[2] = 5
	_tap(0, InputFrame.pack(InputFrame.SHIELD, 0, 0))
	assert_eq(screen._focus[0], 2, "Shield: on the CPU's card")
	var was: int = screen.cursor[2]
	_tap(0, InputFrame.pack(0, 127, 0))
	assert_ne(screen.cursor[2], was, "right: his next fighter")
	assert_ne(screen._ids[screen.cursor[2]], FighterSelect.RANDOM, "never Random")
	_tap(0, InputFrame.pack(0, 0, -127))
	assert_eq(FighterSelect.levels[2], 6, "up: a level more")
	assert_eq(screen._ids[screen.cursor[0]], "knight", "P1's own pick stays")
	_tap(0, InputFrame.pack(InputFrame.SPECIAL, 0, 0))
	assert_eq(screen._focus[0], -1, "Special lets go")
	assert_true(screen.picked[0], "and keeps his pick")
	FighterSelect.levels[2] = 9


## Special on the stage select goes back to this screen still held: its first tick is no fresh press, so it stays.
func test_a_special_held_into_the_screen_does_not_go_back() -> void:
	var code: String = Bindings.device(0, "keys").binds.special[0]
	InputReader.taps.append(code)
	var held := FighterSelect.new(PackedStringArray(["gladiator", "gladiator", "gladiator", "gladiator"]), func() -> Array[bool]: return cpu)
	add_child_autofree(held)
	held.set_physics_process(false)
	watch_signals(held)
	held._physics_process(0.0)
	InputReader.taps.clear()
	assert_signal_not_emitted(held, "back", "the held Special is not read as a new press")


## Seat 3 has no keyboard: a click on its chip with no pad there keeps the CPU and says how to join.
func test_a_chip_click_with_no_pad_keeps_the_seat() -> void:
	watch_signals(screen)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = screen._chip(2).get_center()
	screen._input(click)
	assert_signal_not_emitted(screen, "seat_toggled", "no device: the seat stays a CPU")
	assert_eq(screen._no_pad[2], screen._t, "the card says to press a gamepad button")
	click.position = screen._chip(1).get_center()
	screen._input(click)
	assert_signal_emitted(screen, "seat_toggled", "seat 2 has keyboard 2")


## A CPU's fighter, picked on his card, is still his when the screen opens again; a stored Random becomes a fighter.
func test_a_cpu_keeps_his_fighter_when_the_screen_reopens() -> void:
	var again := FighterSelect.new(PackedStringArray(["knight", "knight", "huscarl", "knight"]), func() -> Array[bool]: return cpu)
	add_child_autofree(again)
	assert_eq(again._ids[again.cursor[2]], "huscarl", "reopened: the same fighter")
	var random := FighterSelect.new(PackedStringArray(["knight", "knight", FighterSelect.RANDOM, "knight"]), func() -> Array[bool]: return cpu)
	add_child_autofree(random)
	assert_ne(random._ids[random.cursor[2]], FighterSelect.RANDOM, "Random settles on a fighter")

## Online only player 1 picks (view/main.gd): nobody can join the other cards, so they ask nobody to.
func test_online_nobody_is_asked_to_join() -> void:
	assert_true(screen._open(), "three of four: one more can come")
	screen.online = true
	assert_false(screen._open())
	screen.online = false
	cpu = [false, false, true, true, true, true, true, true]
	screen._refresh()
	assert_false(screen._open(), "no more than the game holds")


## The players main.gd would give now: a new seat is a CPU (its _is_cpu: no pad), a taken one goes.
func _seats(n: int) -> void:
	while cpu.size() < n:
		cpu.append(true)
	cpu.resize(n)


## Decision 150: a click on an empty card or a person's Grab adds a CPU seat; the X on the last CPU seat or Grab
## on it takes it away. A person's seat, the second seat and online never change.
func test_cpu_seats_are_added_and_taken_away() -> void:
	var s := screen
	s.seats.connect(_seats)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = s._foot_rect("join").get_center()
	s._input(click)
	s._refresh()
	assert_eq(s._cpu.size(), 4, "a click on the words at the foot: a fourth seat")
	assert_true(s._cpu[3], "a CPU")
	assert_true(s.picked[3], "ready")
	assert_ne(s._ids[s.cursor[3]], FighterSelect.RANDOM, "with a fighter on his card")
	for n: int in [5, 6, 7, 8, 8]:
		s._input(click)
		s._refresh()
		assert_eq(s._cpu.size(), n, "eight at most")
	for n: int in [7, 6, 5, 4]:
		s.remove_cpu()
		s._refresh()
		assert_eq(s._cpu.size(), n)
	click.position = s._remove_rect(3).get_center()
	s._input(click)
	s._refresh()
	assert_eq(s._cpu.size(), 3, "the X takes the last seat away")
	_tap(0, ATTACK)
	_tap(0, N | InputFrame.GRAB)
	s._refresh()
	assert_eq(s._cpu.size(), 4, "a person's Grab adds one")
	assert_eq(s._focus[0], 3, "and he edits it")
	_tap(0, N | InputFrame.SPECIAL)
	_tap(0, N | InputFrame.SHIELD)
	_tap(0, N | InputFrame.SHIELD)
	assert_eq(s._focus[0], 3, "Shield twice: the fourth seat again")
	_tap(0, N | InputFrame.GRAB)
	s._refresh()
	assert_eq(s._cpu.size(), 3, "Grab on it takes it away")
	s.remove_cpu()
	s._refresh()
	assert_eq(s._cpu.size(), 2, "the third seat goes too")
	watch_signals(s)
	s.remove_cpu()
	assert_signal_not_emitted(s, "seats", "two seats at least")
	cpu.assign([false, false, false])
	s._refresh()
	s.remove_cpu()
	assert_signal_not_emitted(s, "seats", "a person's seat stays")
	s.online = true
	s.add_cpu()
	assert_signal_not_emitted(s, "seats", "online: no CPU seats")


## The confirm hands over a fighter for every seat there is now, the added CPU's too.
func test_an_added_cpu_seat_fights() -> void:
	cpu.assign([false, false])
	screen._refresh()
	screen.seats.connect(_seats)
	screen.add_cpu()
	screen._refresh()
	watch_signals(screen)
	_tap(0, ATTACK)
	_tap(1, ATTACK)
	_tap(0, ATTACK)
	assert_signal_emitted(screen, "chosen")
	var picks: PackedStringArray = get_signal_parameters(screen, "chosen")[0] if get_signal_emit_count(screen, "chosen") > 0 else PackedStringArray()
	assert_eq(picks.size(), 3, "three fighters")


func test_a_chip_steps_over_the_whole_wall_but_drops_only_on_a_fighter() -> void:
	var soon: int = -1  # the first tile that is a fighter not in the game yet
	var from: int = screen._at[0]
	for n in range(from, FighterSelect.RANDOM_SLOT):
		if screen._id_at(n) < 0 and screen._grid[n] != "":
			soon = n
			break
	assert_gt(soon, 0, "the roster names fighters that are not in the game yet")
	for k in soon - from:
		_tap(0, InputFrame.pack(0, 127, 0))
	assert_eq(screen._at[0], soon, "the keys step the chip on to a fighter not in the game yet")
	var was: int = screen.cursor[0]
	_tap(0, ATTACK)
	assert_false(screen.picked[0], "it will not drop there")
	assert_eq(screen.cursor[0], was, "and his fighter is still the last one he was over")
	_tap(0, InputFrame.pack(0, 0, 127))
	assert_eq(screen._at[0], soon + FighterSelect.COLS, "down: the tile under it")
	for n in FighterSelect.RANDOM_SLOT:
		assert_true(screen._grid[n] == "" or screen._id_at(n) >= 0 or not screen._grid[n] in Sim.fighter_list(), "nobody unfinished is a pick")
	screen.hold(0, screen._slot(FighterSelect.COLS + FighterSelect.COLS / 2 - 1).get_center())
	screen.step(0, 1, 0)
	assert_eq(screen._at[0], FighterSelect.RANDOM_SLOT, "Random in the middle of the lower row")
	screen.step(0, 1, 0)
	assert_eq(screen._at[0], FighterSelect.COLS + FighterSelect.COLS / 2, "and on")
	screen.step(0, -1, 0)
	assert_eq(screen._at[0], FighterSelect.RANDOM_SLOT)
	screen.step(0, 0, -1)
	assert_eq(screen._at[0], FighterSelect.COLS / 2 - 1, "up from it")
	screen.step(0, 1, 0)
	assert_eq(screen._at[0], FighterSelect.COLS / 2, "the upper row goes straight over the sky")
	screen.hold(0, screen._slot(0).get_center())
	screen.step(0, -1, 0)
	assert_eq(screen._at[0], FighterSelect.COLS - 1, "round its end")
	screen.hold(0, screen._slot(FighterSelect.RANDOM_SLOT).get_center())
	_tap(0, ATTACK)
	assert_true(screen.picked[0], "Random takes a chip")
	assert_eq(screen._ids[screen.cursor[0]], FighterSelect.RANDOM)


func test_a_stick_moves_the_chip_freely_and_the_mouse_lifts_a_cpus_chip() -> void:
	InputReader.seats[1] = 77  # seat 2 has a gamepad: its chip is not on rails
	assert_false(screen.snaps(1))
	var from: Vector2 = screen._free[1]
	screen.feed(1, InputFrame.pack(0, 60, 0))  # a half push: no step, a glide
	assert_almost_eq(screen._free[1].x - from.x, FighterSelect.SPEED * 60.0 / 127.0, 0.01, "the stick's reach sets the speed")
	for k in 40:
		if screen._at[1] != screen._grid.find("huscarl"):
			screen.feed(1, InputFrame.pack(0, 127, 0))
	assert_eq(screen._ids[screen.cursor[1]], "huscarl", "over the Jarl's tile he is the pick")
	InputReader.seats[1] = -1
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_tap(0, ATTACK)  # player 1 is in: until then a click on a fighter is his own pick
	screen._coins[2] = screen._coin_at(2)
	screen._high[2] = FighterSelect.HIGH  # raised, as while he is changed: it is drawn lower and to the right
	click.position = screen._coins[2] + FighterSelect.HAND
	screen._input(click)
	assert_eq(screen._mouse_cpu, 2, "a raised one is lifted where it is drawn")
	screen._put_cpu(-1)
	screen._high[2] = 0.0
	click.position = screen._coins[2]
	screen._input(click)
	assert_eq(screen._mouse_cpu, 2, "a click lifts the CPU's chip")
	click.position = screen._tile(screen._ids.find("huscarl")).get_center()
	screen._input(click)
	assert_eq(screen._mouse_cpu, -1)
	assert_eq(screen._ids[screen.cursor[2]], "huscarl", "and the next click drops it on the Jarl")


func test_a_click_on_a_fighter_picks_him_with_a_cpus_chip_on_him() -> void:
	screen._coins[2] = screen._coin_at(2)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = screen._coins[2]
	screen._input(click)
	assert_eq(screen._mouse_cpu, -1, "the CPU's chip stays down while player 1 picks")
	assert_true(screen.picked[0], "he picked")
	assert_eq(screen.cursor[0], screen.cursor[2], "the fighter under the chip")


func test_the_roster_has_a_place_for_everybody() -> void:
	assert_lt(screen._slot(FighterSelect.RANDOM_SLOT - 1).end.y, FighterSelect.SEAT_Y, "the wall ends above the seats")
	assert_lte(FighterSelect.GRID.size(), FighterSelect.RANDOM_SLOT, "every fighter has a place: raise COLS")
	assert_eq(screen._grid.size(), FighterSelect.RANDOM_SLOT, "and every place is drawn")


## The screen can lay out eight; the game holds MAX_PLAYERS, and no more can be asked for.
func test_one_to_eight_sit_round_the_fire_and_clear() -> void:
	assert_eq(screen.room, load("res://view/main.gd").MAX_PLAYERS)
	screen.room = FighterSelect.MOST
	FighterSelect.levels.resize(8)
	FighterSelect.alts.resize(8)
	for n in range(1, 9):
		cpu.resize(n)
		cpu.fill(true)
		screen._refresh()
		for p in n:
			var words: Rect2 = screen._plaque(p)
			var behind: bool = SelectScene.behind(p, n)  # with an odd number the last faces us over the fire, his words beside his boots
			assert_eq(behind, n % 2 == 1 and p == n - 1)
			assert_eq(screen._side(p), 0.0 if behind else (1.0 if p % 2 else -1.0), "left and right in turn")
			if behind:
				assert_eq(screen._feet(p).x, SelectScene.MIDDLE)
				assert_gte(words.position.x, SelectScene.MIDDLE + FighterSelect.BESIDE, "%d: beside the flames" % n)
			else:
				assert_true(words.end.x <= SelectScene.PIT_LEFT or words.position.x >= 960.0 - SelectScene.PIT_LEFT, "%d of %d: no name over the pit" % [p, n])
				assert_almost_eq(words.get_center().x, screen._feet(p).x, 20.0, "his name is under him")
			assert_true(Rect2(0, 0, 960, 540).encloses(screen._card(p)), "%d fit across" % n)
			for q in p:
				assert_false((words if behind else screen._card(p).grow(-1.0)).intersects(screen._plaque(q) if behind else screen._card(q)), "%d seats: apart" % n)
			assert_almost_eq(words.position.y, screen._feet(p).y + 6.0, 1.0)
			assert_lte(screen._level_rect(p).end.y, 505.0, "the line under it clears the foot")
			assert_true(screen._card(p).grow(1.0).encloses(screen._plaque(p)), "%d seats: a name stays in its own" % n)
			assert_false(screen._remove_rect(p).intersects(screen._level_rect(p)), "the X is clear of the level")
			if p == n - 1:
				var x: float = screen._remove_rect(p).get_center().x
				assert_true(x > 26.0 and x < 934.0, "%d: his X is inside the margin" % n)
			if n > 4:
				assert_between(screen._row(p)[0], 22.0, 938.0, "%d: and his words" % n)
	assert_eq(screen.colours.size(), 8)
	cpu.resize(4)
	screen.room = 4
	screen._refresh()
	FighterSelect.levels.resize(4)
	FighterSelect.alts.fill(-1)


func test_who_comes_pushes_the_others_aside_and_who_goes_lets_them_close_up() -> void:
	cpu = [false, true]
	screen._refresh()
	var was: Vector2 = screen._place[0]
	screen._t = 100
	cpu = [false, true, true, true]
	screen._refresh()
	screen._seat()
	assert_eq(screen._place[0], was, "up to four: nobody has to move")
	assert_eq(screen._place[2], screen._spot(2), "the new one rises where he belongs")
	assert_between(screen._scene.here[2], 0.01, 0.5, "his place comes in")
	cpu = [false, true, true, true, true]
	screen._refresh()
	screen._seat()
	assert_lt(screen._place[0].x, was.x, "the fifth: outward, the ring is closer set")
	assert_gt(screen._place[0].x, screen._spot(0).x, "gliding, not jumping")
	assert_true(screen.drop(0), "and nobody waits for it")
	cpu = [false, true]
	screen._refresh()
	for k in 60:
		screen._seat()
	assert_eq(screen._place[0], was, "closed up again")
	assert_eq(screen._scene.here[2], 0.0, "his place is gone")


## Across in a few ticks, back out as a chip is lifted, and never waited for.
func test_the_ribbon_snaps_across_and_whips_back() -> void:
	var r: MenuFx.Ribbon = screen._ribbon
	r.on = true
	for k in MenuFx.Ribbon.ACROSS + 1:
		r.tick()
	assert_eq(r.out, 1.0)
	assert_gt(screen._scene.hearth.hush, 0, "the fire holds its breath")
	r.on = false
	r.tick()
	assert_lt(r.out, 1.0, "out at once")
	assert_false(r.press(FighterSelect.BANNER.get_center()), "and no longer to be pressed")
	r.on = true
	r.tick()
	r.tick()
	assert_eq(r.out, 1.0, "and in again from where it was")


## The owner's redesigns (2026-12-21): 20 fighters are named, each with his bust and a name that fits his place; the 10
## not in the game yet are in full colour too (the owner: "Put them in full color") and cannot be picked: "SOON" shows
## under a chip, and a drop there is refused.
func test_the_roster_shows_the_new_cast() -> void:
	var named: Array[String] = []
	for id in FighterSelect.GRID:
		if id != "":
			assert_false(id in named, "%s is there once" % id)
			named.append(id)
	assert_eq(named.size(), 20)
	assert_eq(named.filter(func(id: String) -> bool: return id in Sim.fighter_list()), ["ronin", "knight", "huscarl", "shinobi", "medjay", "chief", "celtic_champion", "pirate", "immortal", "impi", "han_vanguard", "monk", "jaguar", "legionary"] as Array[String], "the fourteen in the game; the Gladiator comes back in new art")
	for id: String in ["chief", "hussar", "monk", "bestiarii", "han_vanguard", "pirate", "napoleonic", "legionary"]:
		assert_true(id in named, id)
	for n in FighterSelect.RANDOM_SLOT:
		var id: String = screen._grid[n]
		if id == "":
			continue
		var playable: bool = id in Sim.fighter_list()
		assert_eq(screen._id_at(n) >= 0, playable, "%s can be picked only if he is in the game" % id)
		var art: Texture2D = screen._tex.get("face_" + id)
		assert_not_null(art, "%s has a bust" % id)
		if art != null:
			assert_true(art.get_width() <= FighterSelect.FACE.x and art.get_height() <= FighterSelect.FACE.y, id)
			assert_true(screen._slot(n).grow(8).encloses(Rect2(SelectScene.place("face_" + id), art.get_size())), "%s hangs in his place" % id)
		if not playable:
			screen.hold(0, screen._slot(n).get_center())
			screen._refused[0] = -99
			assert_false(screen.drop(0), "%s refuses the chip" % id)
			assert_eq(screen._refused[0], screen._t, "and it shakes its head")
			assert_false(screen.picked[0])
		if playable:
			assert_true(ResourceLoader.exists(Hud.BUST % id), "%s has a HUD bust" % id)
			assert_true(ResourceLoader.exists(Hud.STOCK % id), "%s has a head for his stocks" % id)
		var shown: String = FighterSelect.shown(id).to_upper()
		for ch in shown:
			assert_true(ch in FighterSelect.PIXELS, "%s: the pixel face has '%s'" % [shown, ch])
		assert_lte(screen._head.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x, 128.0, "%s fits the versus screen's plaque, clear of the coin" % shown)
		assert_lte(shown.length() * 6 - 1, int(92 - 13 - 6), "%s fits a plaque with eight seats" % shown)


## "SOON" stands under the name of a fighter not in the game yet, in his seat while a chip is held over him, and nobody else does.
func test_soon_shows_for_a_chip_on_an_unfinished_fighter() -> void:
	for on: bool in [false, true]:
		screen.hold(0, screen._slot(screen._grid.find("hussar") if on else 2).get_center())
		screen._show()
		assert_eq(screen._soon(0), "SOON" if on else "")
		assert_eq(screen._names[0].text, "HUSSAR" if on else "KNIGHT")
		assert_eq(screen._previews[0].warrior, "knight", "the last man stays")
		assert_eq(screen._previews[0].modulate.v < 0.4, on, "in the dark")
	screen.hold(0, screen._slot(FighterSelect.RANDOM_SLOT).get_center())
	screen._show()
	assert_null(screen._previews[0], "nobody for the ?")
	screen.hold(0, screen._slot(screen._grid.find("hussar")).get_center())
	screen._show()
	assert_eq(screen._previews[0].warrior, "knight", "from the ? too the last man comes back")


## The Warchief is in the game: a chip over him shows his name and picks him, a CPU can be given him, and Random can be him.
func test_the_warchief_can_be_picked_and_drawn() -> void:
	var seen := {}
	for k in 60:
		var s := FighterSelect.new(PackedStringArray(["gladiator", FighterSelect.RANDOM, "gladiator", "gladiator"]), func() -> Array[bool]: return [false, true] as Array[bool])
		add_child_autofree(s)
		s.set_physics_process(false)
		s.hold(0, s._slot(s._grid.find("chief")).get_center())
		if k == 0:
			s._show()
			assert_eq(s._names[0].text, "WARCHIEF")
			assert_eq(s._soon(0), "")
		watch_signals(s)
		assert_true(s.drop(0))
		s.confirm()
		var picks: PackedStringArray = get_signal_parameters(s, "chosen")[0]
		assert_eq(picks[0], "chief")
		seen[picks[1]] = true
	assert_true(seen.has("chief"), "the CPU got him at least once in 60: %s" % [seen.keys()])
	assert_eq(ResultsScreen.fighter_name(PackedStringArray(["chief", "chief"]), PackedStringArray(["P1", "P2"]), 1), "P2 Warchief", "a mirror match's results")


## One table names a fighter on every screen; his id never shows.
func test_a_renamed_fighter_has_his_shown_name_everywhere() -> void:
	assert_eq(FighterSelect.shown("huscarl"), "Jarl")
	assert_eq(FighterSelect.shown("gladiator"), "Gladiator", "not in the table: his id")
	for id: String in FighterSelect.NAMES:
		assert_true(id in FighterSelect.GRID, "%s is on the roster" % id)
	assert_eq(ResultsScreen.fighter_name(PackedStringArray(["huscarl", "ronin"]), PackedStringArray(["P1", "P2"]), 0), "Jarl", "the results and the win banner")


func _tex(img: Image) -> ImageTexture:
	return ImageTexture.create_from_image(img)


func test_the_roster_and_the_seats_keep_clear_of_each_other() -> void:
	for n in FighterSelect.RANDOM_SLOT + 1:
		assert_eq(FighterSelect.WALL.encloses(screen._slot(n)), true, "slot %d is inside the roster's band" % n)
		assert_false(screen._slot(n).intersects(FighterSelect.BANNER.grow_individual(0, -6, 0, 0)), "clear of READY TO FIGHT")
	assert_lte(FighterSelect.BANNER.end.y, FighterSelect.SEAT_Y, "and that of the seats")


func test_chips_down_on_one_fighter_do_not_cover_each_other() -> void:
	screen._cpu = [true, true, true, true] as Array[bool]
	for n in [2, 3]:
		for p in 4:
			screen.cursor[p] = 0 if p < n else 1
		for p in n - 1:
			assert_gte(screen._coin_at(p + 1).x - screen._coin_at(p).x, 19.0, "%d chips: their numbers clear" % n)
	for p in 4:
		screen.cursor[p] = screen._ids.find("knight")
	for p in 3:
		assert_gte(screen._coin_at(p + 1).x - screen._coin_at(p).x, 20.0, "four fan out: each number shows")
	assert_gte(screen._coin_at(0).x, screen._slot(2).position.x, "about their own fighter")
	assert_lte(screen._coin_at(3).x, screen._slot(2).end.x)


func test_the_field_snaps_on_when_a_chip_drops() -> void:
	var tex := Tempest.piece("field")
	assert_eq(tex.get_size(), Vector2((Tempest.FIELD_BLOOM + Tempest.FIELD_LOOP) * Tempest.FIELD.x, 2 * Tempest.FIELD.y), "the strip is the bloom and the loop, behind and in front")
	assert_eq(Tempest.FIELD_BLOOM * 3 <= 15, true, "the bloom is over in a quarter second")


func test_a_painted_piece_may_not_cover_a_live_area() -> void:
	var gate: Texture2D = load("res://art/ui/arena/gate_216.png")
	var solid := Image.create(216, 290, false, Image.FORMAT_RGBA8)
	solid.fill(Color.RED)
	assert_string_contains(FighterSelect.painted_fault("gate_216", _tex(solid), gate), "live area", "a gate painted over its arch")
	assert_eq(FighterSelect.painted_fault("gate_216", gate, gate), "", "the arch left clear")
	assert_string_contains(FighterSelect.painted_fault("gate_216", _tex(Image.create(200, 290, false, Image.FORMAT_RGBA8)), gate), "size", "the wrong size")
	var frame := Image.create(70, 70, false, Image.FORMAT_RGBA8)
	frame.fill(Color.RED)
	assert_string_contains(FighterSelect.painted_fault("tile_frame", _tex(frame), null), "live area", "a frame filled in over the portrait")
	frame.fill_rect(Rect2i(3, 3, 64, 64), Color(0, 0, 0, 0))
	assert_eq(FighterSelect.painted_fault("tile_frame", _tex(frame), null), "", "a frame with its window clear")
	assert_eq(FighterSelect.painted_fault("bg", _tex(solid), null), "", "a backdrop covers nothing")


func test_every_painted_piece_in_the_project_is_safe() -> void:
	var dir := DirAccess.open("res://art/ui/painted")
	if dir == null:
		pass_test("no painted pieces yet")
		return
	for f in dir.get_files():
		if f.begins_with("select_") and f.ends_with(".png"):
			var name := f.trim_prefix("select_").trim_suffix(".png")
			var twin: Texture2D = load(FighterSelect.ART % name) if ResourceLoader.exists(FighterSelect.ART % name) else null
			assert_eq(FighterSelect.painted_fault(name, load("res://art/ui/painted/" + f), twin), "", f)
	pass_test("every painted select piece was checked")  # there may be none


## Play audit #13: the d-pad moved nothing here, only the stick; it steps the pad's chip a tile, as on the stage select.
func test_the_dpad_steps_the_pads_chip() -> void:
	InputReader.seats[1] = 77
	var from: int = screen._at[1]
	var right := InputEventJoypadButton.new()
	right.device = 77
	right.button_index = JOY_BUTTON_DPAD_RIGHT
	right.pressed = true
	screen._input(right)
	assert_ne(screen._at[1], from, "one tile on")
	right.device = 78  # no seat: nothing moves
	var at: int = screen._at[1]
	screen._input(right)
	assert_eq(screen._at[1], at)
	InputReader.seats[1] = -1


## Swarm, menus #5: the foot's hints named actions ("ATTACK drop it"), and keyboard 1 has no Attack key here (it is the
## mouse). They name the real keys, or the pad's buttons once a pad is used; online the next screen is the room.
func test_the_foot_hints_name_real_buttons() -> void:
	Bindings.players = Bindings.defaults()
	Menu.on_pad = false
	var all: Array = screen.hint_rows()
	assert_eq(all, [["W A S D", "choose"], ["Enter", "drop"], ["E", "back"]])
	Menu.on_pad = true
	assert_eq(screen.hint_rows(), [["Stick", "choose"], ["Right button", "drop"], ["Bottom button", "back"]])
	all += screen.hint_rows()
	screen.online = true
	screen.picked[0] = true
	screen.picked[1] = true
	assert_eq(screen.hint_rows(), [["Start", "go on"], ["Left, right", "colour"], ["Bottom button", "lift"]], "everyone ready: how to go on, and not to a stage")
	screen.online = false
	Menu.on_pad = false
	assert_eq(screen.hint_rows(), [["Enter", "choose a stage"], ["A D", "colour"], ["E", "lift"]])
	screen.picked[1] = false
	assert_eq(screen.hint_rows(), [["A D", "colour"], ["E", "lift"]], "his chip is down, another's is not")
	screen._focus[0] = 2
	all += screen.hint_rows()
	assert_lte(screen.hint_rows().size(), 4)
	screen._focus[0] = -1
	for row: Array in all:
		for ch in (str(row[0]) + str(row[1])).to_upper():
			assert_true(ch in FighterSelect.PIXELS, "'%s' can be drawn" % ch)


## Swarm, menus #4: the menu before says "Arrows", and on the select they were dead: they are keyboard 2's, whose
## seat is the CPU's. They step player 1's chip until a person takes seat 2.
func test_the_arrows_step_player_1s_chip_while_seat_2_is_the_cpus() -> void:
	cpu = [false, true]
	screen._refresh()
	var right := InputEventKey.new()
	right.physical_keycode = KEY_RIGHT
	right.pressed = true
	screen._input(right)
	assert_eq(screen._ids[screen.cursor[0]], "huscarl", "one tile right")
	cpu = [false, false]
	screen._refresh()
	screen._input(right)
	assert_eq(screen._ids[screen.cursor[0]], "huscarl", "seat 2 is a person's: the arrows are his")


## A friend at the keyboard picks for player 1 with Enter or the arrows, which InputReader.read() never sees:
## keyboard 1 counts as played all the same, so a pad pressed beside it is a second person (InputReader.split).
func test_enter_and_the_arrows_count_as_keyboard_1_played() -> void:
	cpu = [false, true]
	screen._refresh()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_RIGHT
	key.pressed = true
	screen._input(key)
	assert_true(InputReader.played(0), "an arrow")
	InputReader.keys_used.fill(-InputReader.KEYS_FRESH - 1)
	key.physical_keycode = KEY_ENTER
	screen._input(key)
	assert_true(screen.picked[0] and InputReader.played(0), "Enter's pick")


## The web's music stopped for 0.3 s as the select opened: it read some 30 pictures and copied its font in one block. The
## title and the menu read them ahead, one a frame, and they are kept.
func test_the_menu_reads_the_selects_pictures_one_at_a_time_and_they_are_kept() -> void:
	FighterSelect._tex = {}
	FighterSelect._crisp = null
	var reads := 0
	while FighterSelect.warm_next():
		reads += 1
		assert_lte(FighterSelect._tex.size(), reads, "one a call")
	assert_gt(reads, 25)
	var kept: Dictionary = FighterSelect._tex.duplicate()
	var screen := FighterSelect.new(PackedStringArray(["gladiator", "chief", "random", "random"]), func() -> Array[bool]: return [false, true] as Array[bool])
	assert_eq(FighterSelect._tex, kept, "opening it reads nothing more")
	screen.free()


## Review of the change-fighter button: a pad that sits in seat 2 (keyboard 1 was played) steers the one seat online and in
## solo, as it does in the fight.
func test_a_pad_in_seat_2_steers_the_one_seat_select() -> void:
	cpu = [false]
	screen.online = true
	screen._refresh()
	InputReader.seats[1] = 77
	var at: int = screen._at[0]
	var e := InputEventJoypadButton.new()
	e.device = 77
	e.button_index = JOY_BUTTON_DPAD_RIGHT
	e.pressed = true
	screen._input(e)
	assert_ne(screen._at[0], at, "the d-pad moves his chip")
	InputReader.taps.append("%s@77" % Bindings.players[1].pad.binds.attack[0])
	assert_true(InputFrame.held(screen._device(0), InputFrame.ATTACK), "and its Attack is his")
	screen.online = false
	assert_false(InputFrame.held(screen._device(0), InputFrame.ATTACK), "with more seats it stays player 2's")
	InputReader.taps.clear()
	InputReader.seats[1] = -1


func _mouse(at: Vector2, pressed: bool) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
	click.position = at
	screen._input(click)


func _drag(from: Vector2, to: Vector2) -> void:
	_mouse(from, true)
	for k in 3:
		var motion := InputEventMouseMotion.new()
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		motion.position = from.lerp(to, (k + 1) / 3.0)
		screen._input(motion)
	_mouse(to, false)


func _face(id: String) -> Vector2:
	return screen._slot(screen._grid.find(id)).get_center()


## A finger comes as the mouse (Godot's own emulation): it puts a chip down with a tap and drags it, a CPU's too.
func test_a_chip_is_tapped_down_and_dragged() -> void:
	_mouse(_face("chief"), true)
	_mouse(_face("chief"), false)
	assert_true(screen.picked[0], "a tap picks")
	assert_eq(screen._ids[screen.cursor[0]], "chief")
	_drag(_face("chief"), _face("monk"))
	assert_true(screen.picked[0])
	assert_eq(screen._ids[screen.cursor[0]], "monk", "dragged on to the Shaolin")
	_drag(_face("monk"), _face("hussar"))
	assert_false(screen.picked[0], "let go over one not in the game yet: it stays in the hand")
	_mouse(_face("huscarl"), true)
	_mouse(_face("huscarl"), false)
	assert_eq(screen._ids[screen.cursor[0]], "huscarl")
	screen._coins[2] = screen._coin_at(2)
	screen._high[2] = 0.0  # it lies
	_drag(screen._coins[2], _face("knight"))
	assert_eq(screen._ids[screen.cursor[2]], "knight", "a CPU's chip too")
	assert_eq(screen._mouse_cpu, -1, "and it is let go")
	assert_eq(screen._ids[screen.cursor[0]], "huscarl", "his own stayed")


## A chip falls, lands once with its ring, and can be lifted before it lands; the pick never waits for it.
func test_a_chip_has_weight_and_can_be_lifted_in_the_air() -> void:
	screen._t = 100
	for k in 30:
		screen._weigh(0)
	assert_almost_eq(screen._high[0], FighterSelect.HIGH, 0.1, "in the hand it hangs over the faces")
	_tap(0, ATTACK)
	assert_true(screen.picked[0], "picked on the press")
	screen._weigh(0)
	screen._weigh(0)
	assert_between(screen._high[0], 0.1, FighterSelect.HIGH - 1.0, "still falling")
	_tap(0, SPECIAL)
	assert_false(screen.picked[0], "lifted in the air")
	screen._weigh(0)
	assert_eq(screen._bursts.live.filter(func(b: Dictionary) -> bool: return b.what == "land").size(), 0, "it never landed")
	_tap(0, ATTACK)
	for k in 40:
		screen._weigh(0)
	assert_eq([screen._high[0], screen._bursts.live.filter(func(b: Dictionary) -> bool: return b.what == "land").size()], [0.0, 1], "down, with one ring for all its bouncing")


func test_four_players_choose_in_the_same_frame() -> void:
	cpu = [false, false, false, false]
	screen._refresh()
	for p in 4:
		for k in p:
			_tap(p, InputFrame.pack(0, 127, 0))
	screen.step(3, 0, 1)
	for p in 4:
		if screen._id_at(screen._at[p]) >= 0:
			screen.feed(p, ATTACK)
	assert_eq(range(4).map(func(p: int) -> bool: return screen.picked[p]), [true, true, true, false], "the Bestiarius is not in the game yet")
	screen.feed(3, N)
	screen.step(3, 0, 1)
	_tap(3, ATTACK)
	assert_true(screen.all_ready())
	for k in 3:
		screen._shine(true)
	assert_gt(screen._scene.hearth.want, 0.5, "the fire roars")


func test_a_click_on_his_fighter_steps_his_colour_and_back_goes_back() -> void:
	watch_signals(screen)
	_tap(0, ATTACK)
	var was: int = FighterSelect.alts[0]
	_mouse(screen._feet(0) - Vector2(0, 60), true)
	assert_ne(FighterSelect.alts[0], was)
	assert_true(screen.picked[0])
	_mouse(screen._foot_rect("back").get_center(), true)
	assert_signal_emitted(screen, "back")
	FighterSelect.alts.fill(-1)


## A better picture takes its place by its file's name: whatever its size, a strip keeps its number of drawings.
func test_the_scenes_pictures_are_there() -> void:
	for name: String in SelectScene.PARTS:
		assert_not_null(FighterSelect._tex.get(name), name)
	assert_eq(FighterSelect._tex.camp.get_size(), Vector2(960, 540), "the camp fills the screen, dot for dot")
	for name: String in SelectScene.CELLS:
		var t: Texture2D = FighterSelect._tex.get(name)
		if t != null:
			assert_eq(t.get_width() % int(SelectScene.CELLS[name]), 0, "%s: %d even cells" % [name, SelectScene.CELLS[name]])


## Who has a seated picture for his side of the fire sits, his drawing never scaled, at each of the ring's sizes, and answers as he is picked; who has none stands.
func test_who_has_a_seated_picture_sits() -> void:
	var knight: FramePlayer = autofree(FramePlayer.new("knight"))
	assert_false(Seated.play(autofree(FramePlayer.new("gladiator")), -1.0, 0, -1), "he stands")
	for size in 3:
		assert_true(Seated.play(knight, -1.0, size, -1))
		var cell: Rect2 = knight.body.region_rect
		assert_eq([knight.body.texture, cell.position.x], [Seated.pictures.knight_l, size * cell.size.x], "size %d" % size)
		assert_eq(knight.body.offset, Vector2(-cell.size.x / 2.0, Seated.UNDER - cell.size.y), "his place on the ground")
	knight.scale = Vector2(2, 2)
	for since: int in [11, 200]:
		Seated.play(knight, -1.0, 0, since)
		assert_eq(knight.body.texture, Seated.pictures.get("knight_l_pick", Seated.pictures.knight_l), "his answer, and he stays so")
		assert_eq(knight.scale, Vector2(2, 2), "as drawn")
	for id: String in Seated.pictures:
		var t: Texture2D = Seated.pictures[id]
		assert_eq(t.get_width() % 6, 0, id + ": three even cells")
		var side: float = {"_l": -1.0, "_c": 0.0, "_r": 1.0}[id.trim_suffix("_pick").right(2)]
		var mouth := Seated.mouth(id.trim_suffix("_pick").left(-2), side, id.ends_with("_pick"))
		assert_between(mouth.y, 20.0 - t.get_height(), -90.0, id + " breathes at his head")
	assert_eq(Seated.breath(0, 0), 0.0)
	assert_lt(Seated.breath(0, Seated.OUT), 0.0, "then none for a while")


## The fire breathes: with more players deeper, with reduced motion hardly; its pool of light goes with it.
func test_the_fire_breathes() -> void:
	var swing := func(heat: float, calm: bool) -> float:
		var one: CampFire = autofree(CampFire.new())
		one._calm = calm
		one.want = heat
		one.heat = heat
		var seen: Array[float] = []
		for k in 300:
			one.tick()
			seen.append(one.fire())
		return seen.max() - seen.min()
	var alone: float = swing.call(0.3, false)
	assert_gt(alone, 0.1)
	assert_gt(swing.call(0.6, false), 2.0 * alone)
	assert_lt(swing.call(0.6, true), 0.07)


## Every player makes the fire hotter; joining, it ducks and shoots up, and nothing of it waits.
func test_the_fire_answers_who_joins() -> void:
	var one: CampFire = autofree(CampFire.new())
	one.want = 0.4
	for k in 120:
		one.tick()
	var before: float = one.fire()
	one.whoosh()
	for k in 5:
		one.tick()
	assert_lt(one.fire(), before, "the flames draw in")
	for k in 5:
		one.tick()
	assert_gt(one.fire(), before + 0.4, "and shoot up")
	for k in 120:
		one.tick()
	assert_almost_eq(one.fire(), before, 0.15, "and settle")
	cpu = [false]
	screen._refresh()
	screen._shine(false)
	var alone: float = screen._scene.hearth.want
	cpu = [false, true, true, true]
	screen._refresh()
	screen._shine(false)
	assert_gt(screen._scene.hearth.want, alone, "four burn hotter than one")


## However many burn it up, the fire stays under the ribbon and between the two beside it, and no name lies over the pit.
func test_the_fire_covers_nobody_and_the_names_are_clear_of_the_pit() -> void:
	for n in range(2, 5):
		cpu.resize(n)
		cpu.fill(true)
		screen._refresh()
		for k in 60:
			screen._seat()
		for p in n:
			assert_gte(absf(screen._plaque(p).get_center().x - SelectScene.MIDDLE) - screen._plaque(p).size.x / 2.0, FighterSelect.BESIDE if SelectScene.behind(p, n) else SelectScene.MIDDLE - SelectScene.PIT_LEFT, "%d of %d" % [p, n])
	var fire := screen._scene.hearth
	fire.want = 1.1
	for k in 200:
		fire.tick()
	fire.whoosh()
	for k in 14:
		fire.tick()
		assert_gt(SelectScene.HEARTH.y - fire._high(), FighterSelect.BANNER.end.y - 4.0)
	fire.low = 1.0  # a man behind it: his hands, chest and head stay free
	for k in 200:
		fire.tick()
	for at: Array in SelectScene.BEHIND:
		assert_gt(SelectScene.HEARTH.y - fire._high(), at[1] - 85.0 * SelectScene.SIZE[at[2]], "the flames end under his hands")


## The fireflies come and go in the dark, never with a jump, and stay off the faces, the names and the fire.
func test_the_fireflies_fade_in_and_out() -> void:
	for k in SelectScene.FLIES + SelectScene.NEAR_FLIES:
		var was := SelectScene.fly(k, 0)
		var most := 0.0
		for t in range(1, 1500):
			var f := SelectScene.fly(k, t)
			if f.z > 0.02 and was.z > 0.02:
				assert_lt(Vector2(f.x, f.y).distance_to(Vector2(was.x, was.y)), 3.0)
			if absf(f.z - was.z) > 0.08 or (f.z > 0.02 and (f.y < 225.0 or f.y > 412.0 or absf(f.x - SelectScene.MIDDLE) < 95.0)):
				fail_test("firefly %d, tick %d: %s after %s" % [k, t, f, was])
				return
			most = maxf(most, f.z)
			was = f
		assert_gt(most, 0.8, "each is bright once")


## One wind for the eye and the ear: it swells and dies down softly, and the leaves are heard only in it.
func test_the_wind_is_seen_and_heard() -> void:
	var most := 0.0
	var least := 1.0
	for t in 2400:
		var w := SelectScene.wind(t)
		if absf(SelectScene.wind(t + 1) - w) > 0.03:
			fail_test("the wind jumps at tick %d" % t)
			return
		most = maxf(most, w)
		least = minf(least, w)
	assert_gt(most, 0.8)
	assert_eq(least, 0.0)
	var night := CampSound.new(screen)
	add_child_autofree(night)
	night._much = 1.0
	var leaves: AudioStreamPlayer = night._beds[CampSound.LOOPS.find("camp_leaves")]
	var calm := 0.0
	for t in [range(2400).filter(func(k: int) -> bool: return SelectScene.wind(k) == 0.0)[0], range(2400).filter(func(k: int) -> bool: return SelectScene.wind(k) > 0.8)[0]]:
		screen._scene._t = t
		night._physics_process(0.02)
		if calm == 0.0:
			calm = leaves.volume_db
	assert_gt(leaves.volume_db, calm + 12.0, "a gust in the leaves")


## The night's sounds come with the screen and go out by themselves after it; joining is a whoosh.
func test_the_night_comes_and_goes_with_the_screen() -> void:
	var night := CampSound.new(screen)
	add_child_autofree(night)
	night._physics_process(0.1)
	assert_gt(night._much, 0.0)
	assert_true(night._beds.all(func(p: AudioStreamPlayer) -> bool: return (p.stream == null or p.stream.loop) and p.bus == &"SFX"))
	night._wait = 0.0
	night._physics_process(0.1)
	if CampSound._streams.values().any(func(a: AudioStream) -> bool: return a != null):
		assert_ne(night._last, "", "something far off")
		assert_gt(night._wait, CampSound.GAP.x, "then quiet")
	night._of = weakref(null)
	for k in 5:
		night._physics_process(0.1)
	assert_true(night.is_queued_for_deletion())
	Sfx.last_ui = ""
	CampSound.whoosh()
	assert_ne(Sfx.last_ui, "")


## Whatever holds the faces answers: a chip that lands sets its side swinging, it comes to rest, and the pick's gold comes on.
func test_the_faces_holder_swings_as_a_chip_lands() -> void:
	screen._t = 100
	screen.hold(0, _face("knight"))
	screen._weigh(0)  # in the hand
	screen.drop(0)
	for k in 30:
		screen._weigh(0)
		screen._shine(false)
	assert_ne(screen._swing.x, 0.0, "the left one swings")
	assert_eq(screen._swing.y, 0.0, "the right one hangs still")
	assert_eq(screen._gold[screen._grid.find("knight")], 1.0)
	for k in 400:
		screen._shine(false)
	assert_almost_eq(screen._swing.x, 0.0, 0.1)


## The owner: "When you switch around characters it should switch who is sitting on the logs": on the same tick, however fast.
func test_the_man_on_the_log_is_the_one_pointed_at() -> void:
	for id: String in ["knight", "huscarl", "shinobi", "medjay", "chief", "celtic_champion"]:
		screen.hold(0, _face(id))
		screen._show()
		assert_eq(screen._previews[0].warrior, id)
		assert_eq(screen._figures.get_children().filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size(), screen._previews.filter(func(f: FramePlayer) -> bool: return f != null).size(), "one man a seat")
		if Seated.has(id, -1.0):
			assert_eq(screen._previews[0].body.texture, Seated.pictures[id + "_l"])
	screen.drop(0)
	screen._picked_at[0] = screen._t
	screen._show()
	assert_eq(screen._previews[0].body.texture, Seated.pictures.get("celtic_champion_l_pick", screen._previews[0].body.texture), "picked, he answers")


## The owner: "There is still overlapping text on the selection": no SOON under a hand or a chip, and all the others stay.
func test_no_soon_shows_under_a_hand_or_a_chip() -> void:
	cpu = [false, true]
	screen._refresh()
	var n: int = range(FighterSelect.COLS, FighterSelect.RANDOM_SLOT).filter(func(k: int) -> bool: return screen._id_at(k) < 0)[0]
	screen._high[0] = FighterSelect.HIGH
	screen._coins[0] = screen._slot(n - FighterSelect.COLS).get_center()
	assert_true(screen._covered(n, [screen._lies(0)]), "his hand over the row above lies on it")
	screen._coins[0] = Vector2(480, 400)
	assert_false(screen._covered(n, [screen._lies(0)]))
	screen._high[1] = 0.0
	screen._coins[1] = Vector2(screen._slot(n).get_center().x, screen._slot(n).end.y - 14.0)
	assert_true(screen._covered(n, [screen._lies(1)]), "a chip that lies there")


## Whatever a seat says stays in its own share of the ground, the longest own name too.
func test_a_seats_words_stay_in_its_place() -> void:
	var was: Array = PlayerNames.list.duplicate()
	screen.room = FighterSelect.MOST
	FighterSelect.levels.resize(8)
	FighterSelect.alts.resize(8)
	for p in PlayerNames.list.size():
		PlayerNames.list[p] = "WWWWWWWWWW"
	for n in [4, 6, 8]:
		cpu.resize(n)
		for kind in 4:  # a person, asked to pick, a CPU, a CPU told to press a pad
			cpu.fill(kind > 1)
			screen._refresh()
			for p in n:
				screen._asked[p] = screen._t if kind == 1 else -999
				screen._no_pad[p] = screen._t if kind == 3 else -999
				var row: Array = screen._row(p)
				assert_lte(row[1] + 8.0 + row[2], screen._seat_w(), "%d seats, kind %d, seat %d" % [n, kind, p])
	for p in was.size():
		PlayerNames.list[p] = was[p]
	cpu.resize(4)
	screen.room = 4
	FighterSelect.levels.resize(4)
