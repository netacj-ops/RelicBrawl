extends GutTest
## A pad played with the D-pad alone (the controls screen's Left stick and Right stick, both off): the layout it gets, every
## move of the list in the real sim, the sticks dead in fights and menus, the smash directions, Pause on an input of the
## player's own, stick directions as inputs, and saved files from before all this.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const StageFixture := preload("res://tests/core/stage_fixture.gd")
const S := Fighter.State
const UP := "joy:11"
const DOWN := "joy:12"
const LEFT := "joy:13"
const RIGHT := "joy:14"
const WALK := "joy:9"  # the left bumper
const GRAB := "joy:10"
const SMASH := "axis:4"
const SHIELD := "axis:5"
const ATTACK := "joy:1"
const SPECIAL := "joy:0"
const JUMP := "joy:3"
const JUMP2 := "joy:2"
const DEVICE := 6

var path := "user://test_dpad_%d.json" % OS.get_process_id()
var _real_path := ""
var sim: Sim
var f: Fighter


func before_all() -> void:
	_real_path = Bindings.path
	Bindings.path = path


func before_each() -> void:
	Bindings.players = Bindings.defaults()
	Bindings.named = {}
	InputReader.tuning = null
	InputReader._dirs.clear()
	InputReader._aimed.clear()
	InputReader._attack.clear()


func after_each() -> void:
	InputReader.seats.fill(-1)
	InputReader._left.clear()
	InputReader.taps.clear()
	InputReader.hushed.clear()
	for axis in 6:
		_axis(axis, 0.0)
	InputReader.mouse_down.clear()
	Menu.on_pad = false
	Menu.last_pad = -1
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func after_all() -> void:
	Bindings.path = _real_path
	Bindings.players = Bindings.defaults()


func _pad() -> Dictionary:
	return Bindings.players[0].pad


func _off() -> void:
	Bindings.set_stick(_pad(), "left_stick", false)
	Bindings.set_stick(_pad(), "right_stick", "off")


## The pad's frame with these codes held; the sticks as `sticks` says (JoyAxis -> -127..127).
func _frame(held: Array, sticks := {}, slot := -1) -> int:
	return InputReader.pad_frame(_pad(), func(code: String) -> bool: return code in held,
		func(axis: int) -> int: return sticks.get(axis, 0), slot)


func _fight(air := false, moves: Moves = null, players := 1) -> void:
	sim = Sim.new(players, 1, 9, Tuning.new(), moves if moves != null else Fixture.moves())
	f = sim.fighters[0]
	f.spawn(200, 60 if air else 200)
	f.facing = 1
	if not air:
		f.ground = 0
		f.state = S.IDLE
		f.state_frame = 0
	InputReader._dirs.clear()
	InputReader._aimed.clear()
	InputReader._attack.clear()


func _hold(held: Array, frames := 1) -> void:
	for i in frames:
		var input := PackedInt32Array([_frame(held, {}, 1)])
		while input.size() < sim.fighters.size():
			input.append(InputFrame.NEUTRAL)
		sim.step(input)


func _move() -> String:
	return f._moves.names[f.move] if f.move >= 0 else ""


func _axis(axis: int, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = DEVICE
	e.axis = axis as JoyAxis
	e.axis_value = value
	Input.parse_input_event(e)
	Input.flush_buffered_events()


# --- the switches ---

func test_off_gives_the_d_pad_the_directions_and_on_again_is_as_before() -> void:
	var before: Dictionary = _pad().duplicate(true)
	_off()
	var b: Dictionary = _pad().binds
	assert_eq([b.left, b.right, b.up, b.down], [[LEFT], [RIGHT], [UP], [DOWN]], "the d-pad moves")
	assert_eq([b.mod, b.smash, b.grab, b.shield], [[WALK], [SMASH], [GRAB], [SHIELD]], "a bumper walks, a trigger smashes, Grab and Shield keep one each")
	assert_eq([b.attack, b.special, b.jump], [before.binds.attack, before.binds.special, before.binds.jump], "the rest stays")
	assert_false(b.taunt.is_empty(), "the taunt has a button still")
	Bindings.set_stick(_pad(), "right_stick", "smash")
	Bindings.set_stick(_pad(), "left_stick", true)
	assert_eq(_pad(), before, "both on again: the default controls")


func test_off_leaves_a_players_own_buttons_alone() -> void:
	Bindings.assign(_pad(), "attack", DOWN)
	Bindings.add(_pad(), "special", "stick:2")
	_pad().binds.mod = ["joy:7"]
	Bindings.set_stick(_pad(), "left_stick", false)
	var b: Dictionary = _pad().binds
	assert_eq([b.down, b.mod], [[DOWN], ["joy:7"]], "down moves in any case; his own walk button stays")
	assert_eq(b.special, [SPECIAL], "a way of the stick that is off plays nothing")


func test_a_step_past_off_leaves_a_changed_pad_as_it_was() -> void:
	Bindings.assign(_pad(), "attack", "joy:7")
	Bindings.add(_pad(), "jump", "stick:6")
	var before: Dictionary = _pad().duplicate(true)
	for mode: String in ["off", "smash"]:
		Bindings.set_stick(_pad(), "right_stick", mode)
	assert_eq(_pad(), before, "the trigger shields again and the stick's own code is back")
	Bindings.set_stick(_pad(), "left_stick", false)
	Bindings.set_stick(_pad(), "right_stick", "off")
	Bindings.assign(_pad(), "special", "joy:8")  # changed since, as after a visit: no way back to a copy
	Bindings.set_stick(_pad(), "left_stick", true)
	Bindings.set_stick(_pad(), "right_stick", "smash")
	var b: Dictionary = _pad().binds
	assert_eq([b.left, b.down, b.mod, b.smash, b.special], [[], [], [], [], ["joy:8"]], "the stand-ins are gone, his change stays")
	assert_true(WALK in b.grab and SMASH in b.shield and DOWN in b.taunt, "and are back with Grab, Shield and Taunt")


## His own trigger on Smash is the very code the stick's stand-in would be: it is his after Off and on, whatever else changed.
func test_his_own_smash_trigger_stays_past_off() -> void:
	Bindings.assign(_pad(), "smash", SMASH)
	var before: Dictionary = _pad().duplicate(true)
	for mode: String in ["off", "smash"]:
		Bindings.set_stick(_pad(), "right_stick", mode)
	assert_eq(_pad(), before)
	assert_false(Bindings._before_off.has("right_stick"), "a copy is used once")
	Bindings.set_stick(_pad(), "right_stick", "off")
	Bindings.assign(_pad(), "special", "joy:8")
	Bindings.set_stick(_pad(), "right_stick", "smash")
	assert_eq([_pad().binds.smash, _pad().binds.shield, _pad().binds.special], [[SMASH], before.binds.shield, ["joy:8"]], "changed since")


## With the stick off his pad can come to look like the default layout: his trigger is his own all the same.
func test_his_own_smash_trigger_stays_when_the_rest_is_default_again() -> void:
	var attack: String = _pad().binds.attack[0]
	Bindings.assign(_pad(), "smash", SMASH)
	Bindings.assign(_pad(), "attack", "joy:8")
	Bindings.set_stick(_pad(), "right_stick", "off")
	Bindings.assign(_pad(), "attack", attack)
	assert_eq(_pad().binds, Bindings._layout(_pad()), "it looks untouched")
	Bindings.set_stick(_pad(), "right_stick", "smash")
	assert_eq(_pad().binds.smash, [SMASH])
	assert_false(SMASH in _pad().binds.shield)


func test_a_stick_that_is_off_does_nothing_in_a_fight() -> void:
	_off()
	var all := {JOY_AXIS_LEFT_X: 127, JOY_AXIS_LEFT_Y: -127, JOY_AXIS_RIGHT_X: -127, JOY_AXIS_RIGHT_Y: 127}
	assert_eq(_frame([], all), _frame([]), "both sticks pushed: a pad at rest")
	assert_eq(InputFrame.stick_x(_frame([LEFT], all)), -127, "and the d-pad goes its own way")


func test_a_stick_that_is_off_does_nothing_in_the_menus_and_the_d_pad_does() -> void:
	InputReader.seats[0] = DEVICE
	add_child_autofree(Menu.Held.new(func() -> bool: return true))
	var screen: ControlsScreen = add_child_autofree(ControlsScreen.new())
	await wait_process_frames(2)
	assert_eq(screen.chosen, 0)
	_axis(JOY_AXIS_LEFT_Y, 1.0)
	assert_eq(screen.chosen, 1, "on: a push is a step down")
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	Bindings.set_stick(_pad(), "left_stick", false)
	_axis(JOY_AXIS_LEFT_Y, 1.0)
	assert_eq(screen.chosen, 1, "off: no step")
	assert_eq([Menu.Held.held(), InputReader.lean(DEVICE)], [[], Vector2.ZERO], "nor a held one")
	_pad().binds.down = []  # even with no direction bound
	var e := InputEventJoypadButton.new()
	e.device = DEVICE
	e.button_index = JOY_BUTTON_DPAD_DOWN
	e.pressed = true
	get_viewport().push_input(e)
	assert_eq(screen.chosen, 2, "the d-pad steps")


# --- the move list ---

func test_the_d_pad_walks_dashes_crouches_and_jumps() -> void:
	_off()
	_fight()
	_hold([WALK, RIGHT], 12)
	assert_eq(f.state, S.WALK, "the walk button held: a walk")
	_fight()
	_hold([RIGHT], 3)
	assert_eq(f.state, S.DASH, "a direction alone: a dash")
	_hold([RIGHT], 30)
	assert_eq(f.state, S.RUN, "and on into a run")
	_fight()
	_hold([DOWN], 3)
	assert_eq(f.state, S.CROUCH)
	var tops: Array[int] = []
	for held: Array in [[JUMP], [JUMP, JUMP2]]:
		_fight()
		var top: int = f.y
		for i in 40:
			_hold(held)
			top = mini(top, f.y)
		tops.append(top)
	assert_lt(tops[0], tops[1], "one jump button held: a full hop; both: a short one")


func test_the_d_pad_drops_through_a_platform_and_falls_fast() -> void:
	_off()
	for held: Array in [[DOWN], [WALK, DOWN]]:
		_fight()
		StageFixture.add_thin_platforms(sim.stage)
		f.x = 160 * Fighter.SUB
		f.y = 152 * Fighter.SUB
		f.ground = 1
		_hold(held, 2)
		assert_eq(f.ground, -1 if held.size() == 1 else 1, "down drops through; with the walk button he only crouches")
	_fight(true)
	_hold([], 30)
	_hold([DOWN], 2)
	assert_gt(f.fast_fall, 0, "down in the air: a fast fall")


func test_every_attack_comes_out_with_the_d_pad_alone() -> void:
	_off()
	var ground := {"jab1": [ATTACK], "ftilt": [WALK, RIGHT, ATTACK], "utilt": [WALK, UP, ATTACK], "dtilt": [WALK, DOWN, ATTACK],
		"fsmash": [SMASH, RIGHT], "usmash": [SMASH, UP], "dsmash": [SMASH, DOWN]}
	for want: String in ground:
		_fight()
		_hold(ground[want], 3)
		assert_eq([f.state, _move()], [S.ATTACK, want], want)
	_fight()
	_hold([RIGHT, ATTACK], 3)
	assert_eq(_move(), "fsmash", "a direction and Attack at once, without the smash button")
	_fight()
	_hold([RIGHT], 25)
	_hold([RIGHT, ATTACK], 2)
	assert_eq(_move(), "dash_attack")
	var air := {"nair": [ATTACK], "fair": [RIGHT, ATTACK], "bair": [LEFT, ATTACK], "uair": [WALK, UP, ATTACK], "dair": [SMASH, DOWN]}
	for want: String in air:
		_fight(true)
		_hold([], 2)
		var jumps: int = f.jumps_left
		_hold(air[want], 2)
		assert_eq([f.state, _move(), f.fast_fall, f.jumps_left], [S.AIR_ATTACK, want, 0, jumps], want)
	_fight(true)
	_hold([], 2)
	_hold([DOWN, ATTACK], 8)
	assert_eq([_move(), f.fast_fall], ["dair", 0], "down and Attack is a down air too, held on or not")
	_hold([], 3)
	_hold([DOWN], 1)
	assert_eq([_move(), f.fast_fall], ["dair", 1], "down again: a fast fall")


func test_every_special_comes_out_with_the_d_pad_alone() -> void:
	_off()
	var moves: Moves = Moves.from_file("res://content/moves/longsword.json")
	assert_true(moves.has_specials)
	var all := {"nspecial": [SPECIAL], "sspecial": [WALK, RIGHT, SPECIAL], "uspecial": [WALK, UP, SPECIAL], "dspecial": [WALK, DOWN, SPECIAL]}
	for want: String in all:
		_fight(false, moves)
		_hold(all[want], 2)
		assert_string_starts_with(_move(), want)


func test_shield_dodges_grab_and_throws_with_the_d_pad_alone() -> void:
	_off()
	var guard := {S.SHIELD: [WALK, LEFT], S.ROLL_F: [RIGHT], S.ROLL_B: [LEFT], S.SPOT_DODGE: [DOWN]}
	for want: int in guard:
		_fight()
		_hold([SHIELD], 5)
		_hold([SHIELD] + guard[want], 2)
		assert_eq(f.state, want, "Shield and %s; the walk button only tilts it" % [guard[want]])
	_fight(true)
	_hold([], 2)
	_hold([SHIELD, UP, RIGHT], 2)
	assert_eq([f.state, f.dodged], [S.AIR_DODGE, 2], "an air dodge aimed between two directions")
	var throws: Array = [[RIGHT], [LEFT], [UP], [DOWN]]
	for k in throws.size():
		_fight(false, null, 2)
		var t: Fighter = sim.fighters[1]
		t.spawn(220, 200)
		t.ground = 0
		t.state = S.IDLE
		t.facing = -1
		_hold([GRAB])
		for n in 20:
			if f.state == S.GRAB_HOLD:
				break
			_hold([])
		assert_eq(f.state, S.GRAB_HOLD, "caught")
		_hold([], 2)
		_hold(throws[k])
		assert_eq([f.state, f.grab_kind], [S.THROW, k], "throw %d" % k)


# --- the smash directions ---

func test_the_four_smash_directions_on_pad_and_keys() -> void:
	var codes := ["joy:7", "joy:8", "axis:4", "axis:5"]
	var keys: Dictionary = Bindings.device(0, "keys")
	var wants := [InputFrame.C_UP, InputFrame.C_DOWN, InputFrame.C_LEFT, InputFrame.C_RIGHT]
	for i in 4:
		Bindings.assign(_pad(), Bindings.SMASHES[i], codes[i])
		var got: int = _frame([codes[i]], {JOY_AXIS_LEFT_X: 100})
		assert_eq([InputFrame.buttons(got), InputFrame.c_dir(got), InputFrame.stick_x(got)], [InputFrame.SMASH, wants[i], 100],
			"%s: as the right stick, and the left one moves on" % Bindings.SMASHES[i])
		var key := "key:%d" % (KEY_1 + i)
		Bindings.assign(keys, Bindings.SMASHES[i], key)
		got = InputReader.keys_frame(keys, func(code: String) -> bool: return code == key)
		assert_eq([InputFrame.buttons(got), InputFrame.c_dir(got)], [InputFrame.SMASH, wants[i]], "on a keyboard too")


func test_a_smash_aimed_with_the_d_pad_leaves_no_jump_behind() -> void:
	_off()
	_frame([SMASH, UP], {}, 1)
	assert_eq(InputFrame.stick_y(_frame([UP], {}, 1)), 0, "Smash let go first: up is no fresh flick")
	_frame([], {}, 1)
	assert_eq(InputFrame.stick_y(_frame([UP], {}, 1)), -127, "pressed again it is")


# --- stick directions as inputs ---

func test_a_stick_direction_takes_any_action_and_then_does_only_that() -> void:
	Bindings.assign(_pad(), "jump", "stick:6")
	Bindings.assign(_pad(), "shield", "stick:3")
	var got: int = _frame(["stick:6"], {JOY_AXIS_RIGHT_Y: -127})
	assert_eq(got, InputFrame.pack(InputFrame.JUMP, 0, 0, InputFrame.C_NONE, true), "right stick up jumps and does not smash")
	got = _frame([], {JOY_AXIS_RIGHT_Y: 127})
	assert_eq(InputFrame.c_dir(got), InputFrame.C_DOWN, "its other ways smash on")
	got = _frame(["stick:3"], {JOY_AXIS_LEFT_X: 60, JOY_AXIS_LEFT_Y: 127})
	assert_eq([InputFrame.buttons(got), InputFrame.stick_x(got), InputFrame.stick_y(got)], [InputFrame.SHIELD, 60, 0], "left stick down shields, no crouch")
	_axis(JOY_AXIS_RIGHT_Y, -0.9)
	assert_true(InputReader._down("stick:6", DEVICE) and not InputReader._down("stick:7", DEVICE), "read off the real stick")


func test_the_screen_takes_a_stick_direction_and_names_it() -> void:
	InputReader.seats[0] = DEVICE
	add_child_autofree(Menu.Held.new(func() -> bool: return true))
	var screen: ControlsScreen = add_child_autofree(ControlsScreen.new())
	await wait_process_frames(2)
	screen._pick_kind("pad")
	screen._rows["jump"].grab_focus()
	screen._rows["jump"].pressed.emit()
	_axis(JOY_AXIS_LEFT_Y, -0.9)
	assert_eq([screen.capturing, _pad().binds.jump], ["", ["stick:2"]], "a push is the input, no step to another line")
	assert_eq(screen._ids[screen.chosen], "jump")
	assert_eq(screen._rows["jump"].text, "L stick up")
	assert_eq(screen._rows["up"].text, "None", "the stick's up no longer moves")
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	screen._step("left_stick", 1)
	assert_eq(screen._rows["up"].text, "D-pad up", "the stick off: the d-pad does it")
	assert_string_contains(screen.message.text, "The D-pad moves")
	screen._rows["attack"].pressed.emit()
	_axis(JOY_AXIS_LEFT_X, 0.9)
	assert_eq([screen.capturing, _pad().binds.attack], ["attack", [ATTACK]], "a stick that is off is no input")
	assert_string_contains(screen.message.text, "stick is off", "and he is told")
	screen._end("")
	Bindings.players = Bindings.defaults()
	assert_eq(Bindings.load_file(), "")
	assert_eq([_pad().left_stick, _pad().binds.up], [false, [UP]], "kept between visits")


func test_a_direction_given_its_own_stick_way_stays_the_sticks() -> void:
	InputReader.seats[0] = DEVICE
	var screen: ControlsScreen = add_child_autofree(ControlsScreen.new())
	await wait_process_frames(2)
	screen._pick_kind("pad")
	screen._capture("jump", true)
	_axis(JOY_AXIS_LEFT_Y, 0.9)
	assert_string_contains(screen.message.text, "Warning: Down has no input now")
	await wait_process_frames(2)
	assert_true(Menu.Held.quiet, "still pushed: no step yet")
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	await wait_process_frames(2)
	assert_false(Menu.Held.quiet, "let go: the stick steps again")
	screen._capture("down")
	_axis(JOY_AXIS_LEFT_Y, 0.9)
	assert_eq([_pad().binds.down, screen._rows["down"].text], [[], "Left stick"], "the stick's own again")
	assert_false(_pad().binds.jump.has("stick:3"), "taken from Jump")
	assert_eq(InputFrame.stick_y(_frame(["stick:3"], {JOY_AXIS_LEFT_Y: 40})), 40, "a small push is a small one")


# --- pause ---

func test_pause_on_a_button_of_his_own() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	game.picker.chosen.emit("swamp")
	Bindings.assign(Bindings.device(0, "keys"), "pause", "key:%d" % KEY_P)
	game._physics_process(1.0 / 60.0)
	assert_null(game.pause)
	var p := InputEventKey.new()
	p.physical_keycode = KEY_P
	p.pressed = true
	game._unhandled_input(p)
	game._physics_process(1.0 / 60.0)
	assert_not_null(game.pause, "P pauses")
	game._physics_process(1.0 / 60.0)
	game.pause._input(p)
	assert_null(game.pause, "and P again goes on")


func test_pause_on_a_trigger_or_a_mouse_button_closes_it_too() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	game.picker.chosen.emit("swamp")
	InputReader.seats[0] = DEVICE
	Bindings.assign(_pad(), "pause", SMASH)
	game._physics_process(1.0 / 60.0)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.8)
	game._physics_process(1.0 / 60.0)
	assert_not_null(game.pause, "the trigger pauses")
	_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	assert_not_null(game.pause, "the same pull, further: still paused")
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	assert_null(game.pause, "pulled again: on with the fight")
	game._physics_process(1.0 / 60.0)
	assert_null(game.pause, "and that pull does not pause it once more")
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	Bindings.assign(Bindings.device(0, "keys"), "pause", "mouse:%d" % MOUSE_BUTTON_XBUTTON1)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_XBUTTON1
	click.pressed = true
	game._unhandled_input(click)
	game._physics_process(1.0 / 60.0)
	assert_not_null(game.pause, "a mouse button pauses")
	game.pause._input(click)
	assert_null(game.pause, "and closes it")


# --- saved files and hints ---

func test_a_file_from_before_loads_unchanged() -> void:
	var old: Array[Dictionary] = Bindings.defaults()
	old[0].pad.binds.attack = ["joy:7"]
	old[2].pad.tap_jump = false
	var want: Array[Dictionary] = old.duplicate(true)
	for player: Dictionary in old:
		player.pad.erase("left_stick")
		for kind: String in player:
			for action: String in Array(Bindings.SMASHES) + ["pause"] + (["left", "right", "up", "down", "mod"] if kind == "pad" else []):
				player[kind].binds.erase(action)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 2, "pc_keys": 1, "players": old, "names": {}}))
	file.close()
	assert_eq(Bindings.load_file(), "", "no message")
	assert_eq(Bindings.players, want, "his choices, both sticks on, the new actions empty")


## A release taken back must find the player's controls: the old version's file is read once and never written.
func test_the_old_file_is_read_until_the_first_save_and_never_changed() -> void:
	var real := Bindings.old_path
	Bindings.old_path = path + ".old"
	var old: Array[Dictionary] = Bindings.defaults()
	old[0].pad.binds.attack = ["joy:7"]
	old[0].pad.erase("left_stick")
	var text := JSON.stringify({"version": 2, "pc_keys": 1, "players": old, "names": {}})
	var file := FileAccess.open(Bindings.old_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	assert_eq(Bindings.load_file(), "", "no new file yet: the old one")
	assert_eq(_pad().binds.attack, ["joy:7"], "his choices come along")
	assert_false(FileAccess.file_exists(path), "reading saves nothing")
	Bindings.assign(_pad(), "attack", "joy:8")
	Bindings.set_stick(_pad(), "left_stick", false)
	assert_true(Bindings.save_file())
	assert_eq(FileAccess.get_file_as_string(Bindings.old_path), text, "the old file as it was")
	Bindings.players = Bindings.defaults()
	assert_eq(Bindings.load_file(), "")
	assert_eq([_pad().binds.attack, _pad().left_stick], [["joy:8"], false], "the new file from now on")
	DirAccess.remove_absolute(Bindings.old_path)
	Bindings.old_path = real


func test_the_hints_name_the_d_pad() -> void:
	InputReader.seats[0] = DEVICE
	assert_eq(MovesList.keys(0, "move", 1), PackedStringArray(["L stick"]))
	_off()
	assert_eq(MovesList.keys(0, "move", 1), PackedStringArray(["D-pad"]))
	assert_string_starts_with(Bindings.hint(0, "pad"), "Move D-pad   ")
	assert_true("Move  D-pad" in PausePanel.card_lines(0), "the pause's card")
	assert_false("right stick" in "\n".join(PausePanel.card_lines(0)), "the right stick plays nothing")


func test_the_fighter_select_steps_once_for_a_d_pad_press() -> void:
	InputReader.seats[0] = DEVICE
	_off()
	var chooser: FighterSelect = add_child_autofree(FighterSelect.new(PackedStringArray(["knight", "knight"]), func() -> Array[bool]: return [false, true] as Array[bool]))
	assert_true(chooser.snaps(0), "no stick to carry the chip: it steps, as with keys")
	var at: int = chooser._at[0]
	_press_dpad(true)
	chooser.feed(0, _frame([RIGHT]))
	var one: int = chooser._at[0]
	chooser.feed(0, _frame([RIGHT]))
	_press_dpad(false)
	assert_ne(one, at, "a step")
	assert_eq(chooser._at[0], one, "one press, one step")


func _press_dpad(pressed: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = DEVICE
	e.button_index = JOY_BUTTON_DPAD_RIGHT
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()
