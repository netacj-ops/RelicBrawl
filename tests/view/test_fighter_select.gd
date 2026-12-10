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
	assert_eq(screen.cursor[2], 2, "the CPU shows Random")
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
