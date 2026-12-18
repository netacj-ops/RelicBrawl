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


func before_each() -> void:
	PlayerNames.list = PackedStringArray(["", "", "", ""])
	PlayerNames._typed = PackedStringArray(["", "", "", ""])
	cpu = [false, false, true]
	screen = FighterSelect.new(PackedStringArray(["gladiator", "gladiator", "gladiator", "gladiator"]), func() -> Array[bool]: return cpu)
	add_child_autofree(screen)
	screen.set_physics_process(false)  # the test feeds the inputs, not the real devices (after add_child, which turns it on)


func _tap(p: int, input: int) -> void:
	screen.feed(p, input)
	screen.feed(p, N)


func test_each_player_moves_his_own_cursor_and_picks() -> void:
	_tap(1, InputFrame.pack(0, 127, 0))
	assert_eq(screen.cursor[1], 1, "player 2 on the Ronin")
	assert_eq(screen.cursor[0], 0, "player 1 did not move")
	screen.feed(1, InputFrame.pack(0, 127, 0))
	screen.feed(1, InputFrame.pack(0, 120, 0))
	assert_eq(screen.cursor[1], 2, "a held stick moves once")
	_tap(1, InputFrame.pack(0, -127, 0))
	assert_ne(screen._ids[screen.cursor[2]], FighterSelect.RANDOM, "the CPU shows the fighter he plays")
	assert_true(screen.picked[2], "and needs nobody")
	_tap(0, ATTACK)
	assert_false(screen.all_ready(), "player 2 has not picked")
	_tap(1, ATTACK)
	_tap(1, InputFrame.pack(0, 127, 0))
	assert_eq(screen.cursor[1], 1, "a picked cursor stays")
	watch_signals(screen)
	_tap(0, ATTACK)
	assert_signal_emitted(screen, "chosen")
	var picks: PackedStringArray = get_signal_parameters(screen, "chosen")[0]
	assert_eq(picks.slice(0, 2), PackedStringArray(["gladiator", "ronin"]))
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
	_tap(1, InputFrame.pack(0, 0, 127))
	assert_eq(PlayerNames.list[1], PlayerNames.PRESETS[1], "down: the next name")
	assert_eq(screen.cursor[1], 0, "the fighter did not change")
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
	assert_eq(screen._tile(last), screen._slot(FighterSelect.SLOTS - 1), "Random in the roster's last slot")
	assert_eq(screen._tile(0), screen._slot(0), "the first fighter in the first")
	assert_eq(screen._tile_at(screen._tile(1).get_center()), 1, "a click finds the Ronin's tile")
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


## A pad or the keys edit a CPU seat: after his pick, Shield goes to the CPU card, the stick changes its fighter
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
	assert_eq(screen.cursor[0], 0, "P1's own pick stays")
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
	var again := FighterSelect.new(PackedStringArray(["gladiator", "gladiator", "ronin", "gladiator"]), func() -> Array[bool]: return cpu)
	add_child_autofree(again)
	assert_eq(again._ids[again.cursor[2]], "ronin", "reopened: the same fighter")
	var random := FighterSelect.new(PackedStringArray(["gladiator", "gladiator", FighterSelect.RANDOM, "gladiator"]), func() -> Array[bool]: return cpu)
	add_child_autofree(random)
	assert_ne(random._ids[random.cursor[2]], FighterSelect.RANDOM, "Random settles on a fighter")

## The screen with its words written down, not drawn.
class Said extends FighterSelect:
	var said := PackedStringArray()
	func _centred(_at: Vector2, text: String, _size: int, _colour := Tempest.CREAM, _font: Font = null) -> void:
		said.append(text)


## Online only player 1 picks (view/main.gd): nobody can join the other cards, so they ask nobody to.
func test_online_the_empty_seats_do_not_ask_to_join() -> void:
	for online: bool in [false, true]:
		var s := Said.new(PackedStringArray(["gladiator", "gladiator", "gladiator", "gladiator"]),
			func() -> Array[bool]: return [false] as Array[bool])
		s.online = online
		add_child_autofree(s)
		s.set_physics_process(false)
		s._canvas.queue_redraw()
		await wait_process_frames(2)
		assert_eq(s.said.has("TO JOIN"), not online, "online %s" % online)


## The players main.gd would give now: a new seat is a CPU (its _is_cpu: no pad), a taken one goes.
func _seats(n: int) -> void:
	while cpu.size() < n:
		cpu.append(true)
	cpu.resize(n)


## Decision 150: a click on an empty card or a picked person's Grab adds a CPU seat; the X on the last CPU seat or Grab
## on it takes it away. A person's seat, the second seat and online never change.
func test_cpu_seats_are_added_and_taken_away() -> void:
	var s := screen
	s.seats.connect(_seats)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = s._card(3).get_center()
	s._input(click)
	s._refresh()
	assert_eq(s._cpu.size(), 4, "a click on the empty card: a fourth seat")
	assert_true(s._cpu[3], "a CPU")
	assert_true(s.picked[3], "ready")
	assert_ne(s._ids[s.cursor[3]], FighterSelect.RANDOM, "with a fighter on his card")
	s._input(click)
	s._refresh()
	assert_eq(s._cpu.size(), 4, "four at most")
	click.position = s._remove_rect(3).get_center()
	s._input(click)
	s._refresh()
	assert_eq(s._cpu.size(), 3, "the X takes the last seat away")
	_tap(0, ATTACK)
	_tap(0, N | InputFrame.GRAB)
	s._refresh()
	assert_eq(s._cpu.size(), 4, "a picked person's Grab adds one")
	_tap(0, N | InputFrame.SHIELD)
	_tap(0, N | InputFrame.SHIELD)
	assert_eq(s._focus[0], 3, "Shield twice: editing the fourth seat")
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
