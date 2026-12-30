extends GutTest
## The controls (MVP §2.2, §1.3): view/bindings.gd's defaults and saved file, view/input_reader.gd's frames from fake
## devices, the moves the owner's mouse and keyboard layout gives in the real sim, a rebind and a swap, the hint, the
## controls screen and the pause panel by injected events. Everything saves to this test's own file, never the owner's
## user://controls.json.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const S := Fighter.State
const KA := "key:%d" % KEY_A
const KD := "key:%d" % KEY_D
const KW := "key:%d" % KEY_W
const KS := "key:%d" % KEY_S
const KJ := "key:%d" % KEY_J
const SHIFT := "key:%d" % KEY_SHIFT
const SPACE := "key:%d" % KEY_SPACE
const LMB := "mouse:%d" % MOUSE_BUTTON_LEFT
const RMB := "mouse:%d" % MOUSE_BUTTON_RIGHT
const LT := "axis:%d" % JOY_AXIS_TRIGGER_LEFT
const RT := "axis:%d" % JOY_AXIS_TRIGGER_RIGHT
var NEW_SPECIAL: Array = [_k(KEY_E), "mouse:%d" % MOUSE_BUTTON_MIDDLE, _k(KEY_K)]
var NEW_GRAB: Array = [_k(KEY_Q), _k(KEY_I)]
const OWNER_HINT := "Move A D   Jump W (tap: short hop)   Attack LMB   Smash RMB + direction   Special E/MMB/K   Shield/dodge Space   Grab Q/I   Walk: hold Shift   Fast fall: tap S"

var path := "user://test_controls_%d.json" % OS.get_process_id()
var _real_path := ""
var sim: Sim
var f: Fighter


func before_all() -> void:
	_real_path = Bindings.path
	Bindings.path = path
	Bindings.load_file()


func before_each() -> void:
	Bindings.players = Bindings.defaults()
	InputReader._attack.clear()
	InputReader._aimed.clear()
	InputReader._dirs.clear()
	InputReader.keys_used.fill(-InputReader.KEYS_FRESH - 1)  # a pad joins seat 1 here, whatever earlier tests pressed
	InputReader.tuning = null  # main.tscn sets the owner's: these sims use Tuning.new(), so does the reader then


func after_each() -> void:
	InputReader.seats.fill(-1)
	InputReader._left.clear()
	Bindings.web = OS.has_feature("web")
	InputReader.mouse_down.clear()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func after_all() -> void:
	Bindings.path = _real_path
	Bindings.players = Bindings.defaults()


static func _k(key: Key) -> String:
	return "key:%d" % key


static func _j(button: JoyButton) -> String:
	return "joy:%d" % button


## Keyboard 1's frame (or keyboard 2's) with these codes held.
func _keys(held: Array, player := 0) -> int:
	return InputReader.keys_frame(Bindings.device(player, "keys"), func(code: String) -> bool: return code in held)


## Player 1's gamepad frame with these codes held and these stick axes (JoyAxis -> -127..127).
func _pad(held: Array, sticks := {}) -> int:
	return InputReader.pad_frame(Bindings.device(0, "pad"), func(code: String) -> bool: return code in held,
		func(axis: int) -> int: return sticks.get(axis, 0))


# --- defaults and the reader ---

func test_the_defaults_are_the_owners_layout_keyboard_2_and_ultimates_pad() -> void:
	var p1: Dictionary = Bindings.device(0, "keys")
	assert_eq(p1.binds, {"left": [KA], "right": [KD], "up": [KW], "down": [KS], "mod": [SHIFT], "jump": [],
		"attack": [LMB], "smash": [RMB], "shield": [SPACE], "special": NEW_SPECIAL, "grab": NEW_GRAB,
		"taunt": [_k(KEY_T)], "smash_up": [], "smash_down": [], "smash_left": [], "smash_right": [], "pause": []}, "keyboard 1 is the owner's mouse and keyboard layout")
	assert_true(p1.tap_jump and p1.light_attack, "W jumps, and Attack never smashes")
	var old := {"left": KEY_LEFT, "right": KEY_RIGHT, "up": KEY_UP, "down": KEY_DOWN, "mod": KEY_KP_ADD, "jump": KEY_KP_0,
		"attack": KEY_KP_1, "smash": KEY_KP_4, "shield": KEY_KP_3, "special": KEY_KP_2, "grab": KEY_KP_5, "taunt": KEY_KP_6}  # its old KEYBOARDS[1], Numpad Add for Ctrl
	var p2: Dictionary = Bindings.device(1, "keys")
	var letters := {"attack": KEY_N, "special": KEY_M, "smash": KEY_J, "shield": KEY_H, "grab": KEY_L, "taunt": KEY_G}  # for a laptop: no number pad
	for action in Bindings.ACTIONS:
		var want: Array = [_k(old[action])] if old.has(action) else []
		if letters.has(action):
			want.append(_k(letters[action]))
			assert_eq(Bindings.other_keyboard(1, want[1]), "", "%s's letter is none of keyboard 1's keys" % action)
		assert_eq(p2.binds[action], want, "keyboard 2's %s: the number pad first, then its letter" % action)
	assert_true(p2.tap_jump and not p2.light_attack, "keyboard 2: up jumps (no number pad needed), no light attack")
	var pad := {"jump": [_j(JOY_BUTTON_Y), _j(JOY_BUTTON_X)], "attack": [_j(JOY_BUTTON_B)], "smash": [], "shield": [LT, RT],
		"special": [_j(JOY_BUTTON_A)], "grab": [_j(JOY_BUTTON_LEFT_SHOULDER), _j(JOY_BUTTON_RIGHT_SHOULDER)],
		"taunt": [_j(JOY_BUTTON_DPAD_UP), _j(JOY_BUTTON_DPAD_DOWN), _j(JOY_BUTTON_DPAD_LEFT), _j(JOY_BUTTON_DPAD_RIGHT)]}
	for action: String in ["left", "right", "up", "down", "mod", "smash_up", "smash_down", "smash_left", "smash_right", "pause"]:
		pad[action] = []
	for p in 4:
		assert_eq(Bindings.device(p, "pad"), {"binds": pad, "tap_jump": true, "light_attack": false, "left_stick": true, "right_stick": "smash"},
			"P%d's pad: Ultimate's layout, stick jump on, the right stick smashes" % (p + 1))
	assert_true(Bindings.device(2, "keys").is_empty(), "players 3 and 4 have no keyboard")


func test_the_owners_keys_give_their_frames() -> void:
	var NONE := InputFrame.C_NONE
	assert_eq(_keys([KW]), InputFrame.pack(0, 0, -127, NONE, true), "W alone: the stick up, stick jump on")
	assert_eq(_keys([KW, LMB]), InputFrame.pack(InputFrame.ATTACK, 0, -86, NONE, true),
		"W + LMB: Attack with the stick held at 86, past a tilt (32), under a jump (89) and a smash (91)")
	assert_eq(_keys([RMB, KW]), InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_UP, true), "RMB + W: up smash, W only aims")
	assert_eq(_keys([RMB]), InputFrame.pack(InputFrame.SMASH, 0, 0, NONE, true), "RMB alone: Smash with no direction")
	assert_eq(_keys([SPACE]), InputFrame.pack(InputFrame.SHIELD, 0, 0, NONE, true), "Space: Shield")
	assert_eq(_keys([SHIFT, KD]), InputFrame.pack(0, 86, 0, NONE, true), "Shift + D: the walk push")
	assert_eq(_keys([LMB, KD, KS]), InputFrame.pack(InputFrame.ATTACK, 86, 86, NONE, true), "light attack holds both axes")


func test_keyboard_2_and_the_pad_read_as_before() -> void:
	# Each want is what the old reader gave for the same held inputs, worked out by hand from its code.
	var k2 := func(held: Array) -> int: return _keys(held, 1)
	var NONE := InputFrame.C_NONE  # keyboard 2's frames carry the stick jump now: its up arrow jumps
	assert_eq(k2.call([_k(KEY_LEFT), _k(KEY_KP_ADD), _k(KEY_KP_1)]), InputFrame.pack(InputFrame.ATTACK, -86, 0, NONE, true), "Numpad Add: 86")
	assert_eq(k2.call([_k(KEY_KP_4), _k(KEY_UP), _k(KEY_RIGHT)]), InputFrame.pack(InputFrame.SMASH, 127, 0, InputFrame.C_UP, true),
		"Numpad 4 aimed up, the arrow still moves")
	assert_eq(k2.call([_k(KEY_KP_4), _k(KEY_LEFT), _k(KEY_RIGHT)]), InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_LEFT, true),
		"left before right")
	assert_eq(k2.call([_k(KEY_KP_0), _k(KEY_DOWN), _k(KEY_KP_3), _k(KEY_KP_5)]),
		InputFrame.pack(InputFrame.JUMP | InputFrame.SHIELD | InputFrame.GRAB, 0, 127, NONE, true), "no light attack")
	assert_eq(k2.call([_k(KEY_N), _k(KEY_H)]), InputFrame.pack(InputFrame.ATTACK | InputFrame.SHIELD, 0, 0, NONE, true),
		"the letters do what the number pad does")
	var all := [_j(JOY_BUTTON_B), _j(JOY_BUTTON_A), _j(JOY_BUTTON_Y), _j(JOY_BUTTON_X), LT, _j(JOY_BUTTON_RIGHT_SHOULDER),
		_j(JOY_BUTTON_DPAD_LEFT)]
	var b := InputFrame.ATTACK | InputFrame.SPECIAL | InputFrame.JUMP | InputFrame.JUMP_BOTH | InputFrame.SHIELD | InputFrame.GRAB | InputFrame.TAUNT
	assert_eq(_pad(all, {JOY_AXIS_LEFT_X: 40, JOY_AXIS_LEFT_Y: -100}), InputFrame.pack(b, 40, -100, InputFrame.C_NONE, true),
		"every pad button, both jump buttons = JUMP_BOTH, the stick as it is")
	assert_eq(_pad([_j(JOY_BUTTON_X)], {JOY_AXIS_RIGHT_X: -80, JOY_AXIS_RIGHT_Y: 30}),
		InputFrame.pack(InputFrame.JUMP | InputFrame.SMASH, 0, 0, InputFrame.C_LEFT, true), "the right stick's larger axis")
	assert_eq(_pad([], {JOY_AXIS_RIGHT_X: 70, JOY_AXIS_RIGHT_Y: -70}), InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_UP, true),
		"a tie is up")
	assert_eq(_pad([], {JOY_AXIS_RIGHT_X: 63, JOY_AXIS_LEFT_Y: 127}), InputFrame.pack(0, 0, 127, InputFrame.C_NONE, true),
		"under 64 the right stick is not pushed")


func test_a_pad_button_bound_to_smash_aims_with_the_left_stick() -> void:
	Bindings.device(0, "pad").binds.smash = [_j(JOY_BUTTON_RIGHT_STICK)]
	assert_eq(_pad([_j(JOY_BUTTON_RIGHT_STICK)], {JOY_AXIS_LEFT_X: 20, JOY_AXIS_LEFT_Y: 100}),
		InputFrame.pack(InputFrame.SMASH, 20, 0, InputFrame.C_DOWN, true), "like the keyboard's Smash key: down aims, y reads 0")
	assert_eq(_pad([_j(JOY_BUTTON_RIGHT_STICK)], {JOY_AXIS_LEFT_X: 30}), InputFrame.pack(InputFrame.SMASH, 30, 0, InputFrame.C_NONE, true),
		"a small push gives no direction (forward)")


func test_a_rebind_changes_the_frame_and_a_clash_swaps() -> void:
	var keys: Dictionary = Bindings.device(0, "keys")
	assert_eq(Bindings.assign(keys, "attack", KJ), "", "J was free")
	assert_true(InputFrame.held(_keys([KJ]), InputFrame.ATTACK), "J attacks")
	assert_eq(_keys([LMB]), InputFrame.pack(0, 0, 0, InputFrame.C_NONE, true), "LMB no longer does anything")
	Bindings.players = Bindings.defaults()
	keys = Bindings.device(0, "keys")
	assert_eq(Bindings.assign(keys, "attack", SPACE), "shield", "Space was Shield's")
	assert_eq([keys.binds.attack, keys.binds.shield], [[SPACE], [LMB]], "a swap: Shield gets LMB")
	assert_eq([InputFrame.buttons(_keys([SPACE])), InputFrame.buttons(_keys([LMB]))], [InputFrame.ATTACK, InputFrame.SHIELD])
	var pad: Dictionary = Bindings.device(0, "pad")
	assert_eq(Bindings.assign(pad, "special", _j(JOY_BUTTON_Y)), "jump")
	assert_eq([pad.binds.special, pad.binds.jump], [[_j(JOY_BUTTON_Y)], [_j(JOY_BUTTON_X), _j(JOY_BUTTON_A)]],
		"Jump keeps its other button and takes Special's")
	assert_eq(Bindings.other_keyboard(0, _k(KEY_KP_1)), "attack", "keyboard 2's Attack: the screen warns")


func test_the_hint_follows_the_bindings() -> void:
	assert_eq(Bindings.hint(0), OWNER_HINT)
	assert_eq(Bindings.hint(1), "Move Left Right   Jump Numpad 0/Up (tap: short hop)   Attack Numpad 1/N   Smash Numpad 4/J + direction   Special Numpad 2/M   Shield/dodge Numpad 3/H   Grab Numpad 5/L   Tilt: hold Numpad Add   Fast fall: tap Down")
	assert_eq(Bindings.hint(0, "pad"), "Move left stick   Jump Top button (tap: short hop)   Attack Right button   Smash right stick   Special Bottom button   Shield/dodge L trigger   Grab L bumper",
		"a gamepad player reads his own buttons, the first of each")
	Bindings.assign(Bindings.device(0, "keys"), "attack", KJ)
	Bindings.device(0, "keys").tap_jump = false
	assert_eq(Bindings.hint(0), "Move A D   Attack J   Smash RMB + direction   Special E/MMB/K   Shield/dodge Space   Grab Q/I   Walk: hold Shift   Fast fall: tap S",
		"J attacks, and with tap jump off nothing jumps")
	assert_eq(Bindings.hint(2), "", "no keyboard, no line")


# --- through the real sim ---

## One fighter standing at 150 px (or in the air at 60 px), facing `facing`, and keyboard 1's light attack memory
## empty.
func _fight(facing := 1, air := false) -> void:
	sim = Sim.new(1, 1, 9, Tuning.new(), Fixture.moves())
	f = sim.fighters[0]
	f.spawn(150, 60 if air else 200)
	if not air:
		f.ground = 0
		f.state = S.IDLE
		f.state_frame = 0
	f.facing = facing
	InputReader._attack.clear()
	InputReader._aimed.clear()
	InputReader._dirs.clear()


## Steps with keyboard 1's frames as the game reads them, frame after frame (its light attack memory, slot 0).
func _step(held: Array, frames := 1) -> void:
	for i in frames:
		var down := func(code: String) -> bool: return code in held
		sim.step(PackedInt32Array([InputReader.keys_frame(Bindings.device(0, "keys"), down, 0, f.hitlag > 0, f.state == S.AIR_ATTACK)]))


func _move() -> String:
	return Moves.NAMES[f.move] if f.move >= 0 else ""


## Light attack holds the stick at 86 for some frames after a click; in the aerial it started a new S is a fast fall all the same.
func test_s_soon_after_a_click_in_the_air_falls_fast() -> void:
	_fight(1, true)
	while f.vy <= 0:
		_step([])
	_step([LMB])
	_step([], 2)
	assert_eq(f.state, S.AIR_ATTACK)
	_step([KS])
	assert_eq(f.fast_fall, 1)


func test_w_with_lmb_is_an_up_tilt_or_up_air_never_a_jump() -> void:
	_fight()
	_step([KW, LMB])
	assert_eq([f.state, _move()], [S.ATTACK, "utilt"], "W + LMB on one frame: up tilt (Ultimate: attack before jump)")
	_fight()
	_step([KW], 8)
	assert_eq(f.state, S.AIR, "W held: a jump")
	_step([KW, LMB])
	assert_eq([f.state, _move()], [S.AIR_ATTACK, "uair"], "then LMB with W: up air")
	_fight()
	_step([SHIFT, KW], 5)
	_step([SHIFT, KW, LMB])
	assert_eq([f.state, _move()], [S.ATTACK, "utilt"], "Shift + W held, then LMB at any time: up tilt (no jump at 86)")


## The sim keeps a press up to `buffer` frames and uses it when the fighter can act, with the stick as it is then.
## Light attack holds the stick until then, not only while LMB is down: a click in lag is still a tilt.
func test_a_click_in_lag_is_still_a_tilt_when_it_comes_out() -> void:
	var smashes := []
	var tilts := 0
	for key: String in [KD, KA, KW, KS]:
		for click: int in range(1, 7):
			for early: int in range(1, 10):  # the key and LMB go down this many frames before the lag's last frame
				_fight()
				f.state = S.LANDING
				f.land_lag = 12
				for i in 20:
					var held := []
					if i >= 12 - early:
						held = [key, LMB] if i < 12 - early + click else [key]
					_step(held)
					if f.state != S.LANDING:
						break
				if _move().ends_with("smash"):
					smashes.append("%s + LMB for %d, %d early: %s" % [Bindings.code_name(key), click, early, _move()])
				tilts += 1 if _move().ends_with("tilt") else 0
	assert_eq(smashes, [], "never a smash")
	assert_gt(tilts, 100, "the kept clicks come out as tilts")
	_fight()
	_step([KW])
	_step([KW, LMB])
	_step([KW], 4)
	assert_eq([f.state, _move()], [S.AIR_ATTACK, "uair"], "a one-frame click in the jumpsquat, W held: the short-hop up air, not the up smash out of it")


## Light attack holds W under the stick jump while LMB is down; a press that was held long runs out a frame after it
## is let go (the hold rule), so W jumps again at once.
func test_w_jumps_again_once_lmb_is_let_go() -> void:
	_fight(1, true)
	f.spawn(150, -40)
	_step([LMB], 45)  # a neutral air, then LMB held on
	var jumps: int = f.jumps_left
	_step([KW, LMB], 3)
	assert_eq(f.jumps_left, jumps, "W while LMB is held: no jump (86 is under the stick jump's 89)")
	_step([], 1)
	_step([KW], 3)
	assert_eq(f.jumps_left, jumps - 1, "LMB let go, W a frame later: the double jump (a long-held press runs out a frame after it is let go)")


func test_a_tapped_w_is_a_short_hop_and_a_held_w_a_full_hop() -> void:
	var peaks := []
	for held: int in [2, 70]:
		_fight()
		var top: int = f.y
		for i in 70:
			_step([KW] if i < held else [])
			top = mini(top, f.y)
		peaks.append((200 * Fighter.SUB - top) / Fighter.SUB)
	assert_gt(peaks[0], 10, "the tap jumps")
	assert_gt(peaks[1], peaks[0] * 3 / 2, "held, it goes clearly higher: %s px" % [peaks])


func test_rmb_smashes_by_its_direction() -> void:
	_fight()
	_step([RMB, KS], 2)
	assert_eq([f.state, _move()], [S.ATTACK, "dsmash"], "RMB + S: down smash")
	_fight()
	_step([RMB])
	_step([RMB, KW])
	assert_eq([f.state, _move()], [S.ATTACK, "usmash"], "RMB a frame before W: still the up smash (a Smash press waits a frame)")
	_fight(-1)
	_step([RMB], 2)
	assert_eq([f.state, _move(), f.facing], [S.ATTACK, "fsmash", -1], "RMB alone: forward smash, facing as he was")
	for facing: int in [1, -1]:
		_fight(facing, true)
		_step([RMB, KD], 2)
		assert_eq([f.state, _move(), f.facing], [S.AIR_ATTACK, "fair" if facing == 1 else "bair", facing],
			"RMB + D in the air, facing %d: the aerial that way, no turn" % facing)


func test_lmb_with_a_direction_is_a_tilt() -> void:
	_fight()
	_step([LMB, KD])
	assert_eq([f.state, _move(), f.facing], [S.ATTACK, "ftilt", 1], "LMB + D: forward tilt, not a forward smash")
	_fight()
	_step([LMB, KS])
	assert_eq([f.state, _move()], [S.ATTACK, "dtilt"], "LMB + S: down tilt, not a down smash")


func test_space_shields_rolls_spot_dodges_and_air_dodges() -> void:
	_fight()
	_step([SPACE, KD])
	assert_eq(f.state, S.ROLL_F, "Space + D on one frame: a roll")
	_fight()
	_step([SPACE, KS])
	assert_eq(f.state, S.SPOT_DODGE, "Space + S: a spot dodge")
	_fight()
	_step([SPACE], 2)
	assert_eq(f.state, S.SHIELD, "Space alone: the shield")
	_fight(1, true)
	_step([SPACE])
	assert_eq(f.state, S.AIR_DODGE, "Space in the air: an air dodge")


# --- the saved file ---

func _write(text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## The good file's data, to break one thing in.
func _good() -> Dictionary:
	return {"version": 1, "players": Bindings.defaults()}


func test_saved_controls_load_back() -> void:
	Bindings.assign(Bindings.device(0, "keys"), "attack", KJ)
	Bindings.device(1, "keys").light_attack = true
	Bindings.device(3, "pad").tap_jump = false
	Bindings.assign(Bindings.device(2, "pad"), "smash", RT)
	var changed: Array[Dictionary] = Bindings.players.duplicate(true)
	assert_true(Bindings.save_file())
	Bindings.players = Bindings.defaults()
	assert_eq(Bindings.load_file(), "", "no message")
	assert_eq(Bindings.players, changed, "every change is back")
	var old := _good()
	old.players[1].keys.binds.mod = [_k(KEY_CTRL)]  # keyboard 2 walked with Ctrl until Numpad Add took its place
	_write(JSON.stringify(old))
	assert_eq(Bindings.load_file(), "", "a file saved with keyboard 2's Ctrl: no message")
	assert_eq(Bindings.device(1, "keys").binds.mod, [_k(KEY_CTRL)], "and the player keeps the Ctrl he saved")


## A file from before 12.1 has Special on K and Grab on I: both get the new keys, for the seat and for every name. Whatever
## the player set himself stays, and once saved again the file is never changed again.
func test_an_old_file_gets_the_new_special_and_grab_keys() -> void:
	var old := _good()
	var binds: Dictionary = old.players[0]["keys"].binds
	binds.special = [_k(KEY_K)]
	binds.grab = [_k(KEY_I)]
	var name_set: Dictionary = Bindings._fresh()
	name_set.keyboards[0].binds.special = [_k(KEY_K)]
	name_set.keyboards[0].binds.grab = [_k(KEY_O)]
	old["names"] = {"ANNA": name_set}
	_write(JSON.stringify(old))
	assert_eq(Bindings.load_file(), "", "no message")
	assert_eq(Bindings.players, Bindings.defaults(), "the seat has the new keys")
	assert_eq(Bindings.named["ANNA"].keyboards[0].binds.special, NEW_SPECIAL, "a name's set too")
	assert_eq(Bindings.named["ANNA"].keyboards[0].binds.grab, [_k(KEY_O)], "his own Grab stays")
	binds.taunt = [_k(KEY_E)]
	old.players[1]["keys"].binds.taunt = [_k(KEY_Q)]
	_write(JSON.stringify(old))
	Bindings.load_file()
	assert_eq(Bindings.device(0, "keys").binds.special, NEW_SPECIAL.slice(1), "E taunts for him: not taken")
	assert_eq(Bindings.device(0, "keys").binds.grab, [_k(KEY_I)], "Q is player 2's: not taken")
	Bindings.players = Bindings.defaults()
	Bindings.device(0, "keys").binds.special = [_k(KEY_K)]
	Bindings.save_file()
	Bindings.load_file()
	assert_eq(Bindings.device(0, "keys").binds.special, [_k(KEY_K)], "K alone, chosen since: it stays")


func test_no_file_or_a_bad_one_gives_the_defaults() -> void:
	Bindings.device(0, "keys").tap_jump = false
	assert_eq(Bindings.load_file(), "", "no file: no message")
	assert_eq(Bindings.players, Bindings.defaults(), "and the defaults")
	var bad := {}
	bad["garbage"] = "{ not json"
	var d := _good()
	d.version = 3
	bad["another version"] = JSON.stringify(d)
	bad["players not a list"] = JSON.stringify({"version": 1, "players": "P1"})
	d = _good()
	d.players.pop_back()
	bad["three players"] = JSON.stringify(d)
	d = _good()
	d.players[0]["keys"].tap_jump = "yes"
	bad["a switch not true or false"] = JSON.stringify(d)
	d = _good()
	d.players[1]["keys"].binds.erase("taunt")
	d.players[1]["keys"].binds["dance"] = []
	bad["an unknown action"] = JSON.stringify(d)
	d = _good()
	d.players[0]["keys"].binds.attack = ["key:J"]
	bad["a malformed code"] = JSON.stringify(d)
	d = _good()
	d.players[0].pad.binds.attack = [KJ]
	bad["a key on a pad"] = JSON.stringify(d)
	for code: String in ["key:0", "mouse:%d" % MOUSE_BUTTON_WHEEL_UP, "key:99999999999999999999", "key:9999999999",
			"key:%d" % (KEY_ESCAPE | KEY_MASK_SHIFT)]:  # the last two: past KEY_CODE_MASK, no key reports them
		d = _good()
		d.players[0]["keys"].binds.attack = [code]
		bad["no such input: " + code] = JSON.stringify(d)
	d = _good()
	d.players[0].pad.binds.attack = ["joy:%d" % (JOY_BUTTON_A | (1 << 20))]  # Godot keeps the pad's device from bit 20 on
	bad["another pad's button"] = JSON.stringify(d)
	for why: String in bad:
		_write(bad[why])
		Bindings.device(0, "keys").tap_jump = false
		assert_ne(Bindings.load_file(), "", why + ": a message")
		assert_eq(Bindings.players, Bindings.defaults(), why + ": the defaults")
	_write(JSON.stringify(_good()))
	assert_eq(Bindings.load_file(), "", "the good file itself loads")


## A reserved code costs only itself: in a browser, keyboard 2's old Ctrl goes and every other binding stays.
func test_a_reserved_code_in_the_file_drops_only_that_code() -> void:
	Bindings.web = true
	var old := _good()
	old.players[1].keys.binds.mod = [_k(KEY_CTRL)]
	old.players[1].keys.binds.attack = [_k(KEY_ESCAPE), _k(KEY_KP_7)]  # reserved everywhere, beside a good key
	old.players[0].keys.binds.attack = [KJ]
	old.players[3].pad.tap_jump = false
	_write(JSON.stringify(old))
	assert_string_contains(Bindings.load_file(), "left out", "a message says so")
	assert_eq(Bindings.device(1, "keys").binds.mod, [], "keyboard 2's Ctrl is left out")
	assert_eq(Bindings.device(1, "keys").binds.attack, [_k(KEY_KP_7)], "Escape is left out, Numpad 7 kept")
	assert_eq(Bindings.device(0, "keys").binds.attack, [KJ], "player 1's own bindings kept")
	assert_false(Bindings.device(3, "pad").tap_jump, "player 4's switch kept")
	assert_eq(Bindings.device(1, "keys").binds.left, [_k(KEY_LEFT)], "keyboard 2's other bindings kept")


# --- the screens ---

func _screen() -> ControlsScreen:
	var screen := ControlsScreen.new()
	add_child_autofree(screen)
	watch_signals(screen)
	return screen


static func _key(node: Node, code: Key, pressed := true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = pressed
	node._input(e)


static func _button(node: Node, b: JoyButton, pressed := true) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = pressed
	node._input(e)


static func _motion(node: Node, axis: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	node._input(e)


static func _click(node: Node, mouse: MouseButton) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = mouse
	e.pressed = true
	node._input(e)


static func _find(node: Node, text: String) -> BaseButton:
	for b: BaseButton in node.find_children("*", "BaseButton", true, false):
		if b.text == text:
			return b
	return null


func test_the_screen_takes_a_key_cancels_and_refuses_a_reserved_one() -> void:
	var screen := _screen()
	var keys: Dictionary = Bindings.device(0, "keys")
	assert_eq(screen._rows["attack"].text, "LMB", "P1's keyboard first")
	screen._rows["attack"].pressed.emit()  # a click (or Enter) on Attack's row
	assert_eq(screen.capturing, "attack")
	assert_string_contains(screen.message.text, "Press a key or mouse button")
	_key(screen, KEY_ESCAPE)
	assert_eq([screen.capturing, keys.binds.attack], ["", [LMB]], "Esc cancels and changes nothing")
	assert_signal_not_emitted(screen, "back", "Esc while capturing does not leave the screen")
	screen._rows["attack"].pressed.emit()
	_key(screen, KEY_F5)
	assert_eq(screen.capturing, "attack", "F5 is the game's: refused, still waiting")
	assert_string_contains(screen.message.text, "F5")
	_key(screen, KEY_J, false)
	assert_eq(screen.capturing, "attack", "a release is not a press")
	_key(screen, KEY_J)
	assert_eq([screen.capturing, keys.binds.attack, screen._rows["attack"].text], ["", [KJ], "J"], "J attacks now")
	assert_true(FileAccess.file_exists(path), "saved at once")
	screen._rows["special"].pressed.emit()  # the first click of a double click, on its release
	var second := InputEventMouseButton.new()
	second.button_index = MOUSE_BUTTON_LEFT
	second.pressed = true
	second.double_click = true
	screen._input(second)
	assert_eq([screen.capturing, keys.binds.special], ["special", NEW_SPECIAL], "the double click's second press binds nothing")
	screen._rows["smash"].pressed.emit()
	_click(screen, MOUSE_BUTTON_LEFT)
	assert_eq(keys.binds.smash, [LMB], "a mouse button")
	screen._rows["shield"].pressed.emit()
	_key(screen, KEY_KP_1)
	assert_string_contains(screen.message.text, "P2's Attack", "keyboard 2's key: a warning")
	assert_eq(Bindings.device(1, "keys").binds.attack, [_k(KEY_KP_1), _k(KEY_N)], "and no swap with another player")


func test_the_pad_confirms_and_takes_a_trigger_by_its_push() -> void:
	var screen := _screen()
	screen._pick_kind("pad")
	assert_eq(screen._rows["left"].text, "Left stick", "the pad moves with its left stick")
	screen._rows["smash"].grab_focus()
	_button(screen, JOY_BUTTON_B)
	assert_eq(screen.capturing, "smash", "the right face button confirms on its press")
	_button(screen, JOY_BUTTON_B, false)
	assert_eq(screen.capturing, "smash", "and its release is no input")
	assert_string_contains(screen.message.text, "pad button or trigger")
	_button(screen, JOY_BUTTON_START)
	assert_eq(screen.capturing, "smash", "Start is the game's: refused")
	_motion(screen, JOY_AXIS_LEFT_X, 0.3)
	_motion(screen, JOY_AXIS_TRIGGER_LEFT, 0.3)
	assert_eq(screen.capturing, "smash", "a stick or a trigger under half is not taken")
	_motion(screen, JOY_AXIS_TRIGGER_LEFT, 0.8)
	var pad: Dictionary = Bindings.device(0, "pad")
	assert_eq([pad.binds.smash, pad.binds.shield], [[LT], [RT]], "the left trigger smashes, Shield keeps the right one")
	assert_string_contains(screen.message.text, "Swapped with Shield")
	screen._rows["grab"].pressed.emit()
	_button(screen, JOY_BUTTON_BACK)
	assert_eq(screen.capturing, "", "Back cancels")
	screen._pick_kind("keys")
	assert_eq(screen.kind, "keys")
	screen._rows["grab"].pressed.emit()
	_button(screen, JOY_BUTTON_A)
	assert_eq(screen.capturing, "", "waiting for a key, a pad's bottom button cancels")
	assert_signal_not_emitted(screen, "back")


func test_reset_switches_players_and_back() -> void:
	var screen := _screen()
	Bindings.assign(Bindings.device(0, "keys"), "attack", KJ)
	screen._step("tap_jump", 1)
	assert_false(Bindings.device(0, "keys").tap_jump, "the switch turns tap jump off")
	_find(screen, "Reset to defaults").pressed.emit()
	assert_eq(Bindings.players[0], Bindings.defaults()[0], "P1's two devices are the defaults again")
	assert_eq(screen._choices("tap_jump")[1], 0, "and the screen shows it")
	screen._step("player", 2)
	assert_eq([screen.player, screen.kind, screen._choices("device")[0].size()], [2, "pad", 1], "P3: only a gamepad")
	screen._rows["attack"].grab_focus()
	_button(screen, JOY_BUTTON_A)
	assert_signal_emitted(screen, "back", "the bottom face button goes back (Ultimate's B)")
	assert_eq(screen.capturing, "", "and does not also press the focused row")
	_key(screen, KEY_ESCAPE)
	_button(screen, JOY_BUTTON_BACK)
	assert_signal_emit_count(screen, "back", 3, "Esc and Back too")


## Swarm sound #3: the volumes and full screen are on the controls screen too (the menu and, online, F8 open it), and
## a slider's move is saved at once.
## Down leads through the four pages; Right on an input's line adds a second; left and right step a choice.
func test_every_line_is_reached_and_left_and_right_work_on_it() -> void:
	var screen := _screen()
	await wait_process_frames(1)
	var seen := {}
	for n in screen.lines.size():
		seen[screen._ids[screen.chosen]] = true
		get_viewport().gui_get_focus_owner().find_valid_focus_neighbor(SIDE_BOTTOM).grab_focus()
	assert_eq(seen.size(), screen.lines.size() - 3, "all but a pad's two sticks and a name's set")
	screen._rows["attack"].grab_focus()
	_key(screen, KEY_RIGHT)
	assert_eq([screen.capturing, screen.adding], ["attack", true])
	_key(screen, KEY_ESCAPE)
	screen.lines[screen._ids.find("device")].grab_focus()
	_key(screen, KEY_RIGHT)
	assert_eq(screen.kind, "pad")
	screen._turn_to(1)
	await wait_process_frames(2)
	assert_eq(screen._ids[screen.chosen], "left", "the first line of page 2")


func test_the_announcers_volume_shows_only_when_he_has_lines() -> void:
	Announcer._takes.clear()
	var mute := ControlsScreen.new()
	add_child_autofree(mute)
	assert_false("announcer" in mute._ids, "no voice, no line for it")
	assert_eq(mute.find_children("*", "HSlider", true, false).size(), 2)
	Announcer._takes["fight"] = AudioStreamWAV.new()
	var voiced := ControlsScreen.new()
	add_child_autofree(voiced)
	assert_true("announcer" in voiced._ids, "his files are there: the line is back")
	assert_eq(voiced.find_children("*", "HSlider", true, false).size(), 3)
	Announcer._takes.clear()


func test_the_controls_screen_sets_and_saves_the_volumes() -> void:
	var real := Music.path
	Music.path = "user://test_audio_controls_%d.json" % OS.get_process_id()
	Music._volumes = {}
	var screen := ControlsScreen.new()
	add_child_autofree(screen)
	var sliders: Array = screen.find_children("*", "HSlider", true, false)
	assert_eq(sliders.size(), 2, "Music and Effects: the Announcer has no lines in the repository")
	(sliders[0] as HSlider).value = 0.35
	assert_almost_eq(Music.get_volume("Music"), 0.35, 0.0001, "the music's")
	assert_true(FileAccess.file_exists(Music.path), "saved at once")
	assert_not_null(_find(screen, "Full screen (F11)"))
	DirAccess.remove_absolute(Music.path)
	Music.path = real
	Music._volumes = {}
	Music.apply_volumes()  # the real file's volumes back on the buses


func test_the_menu_has_controls_and_the_right_face_button_confirms() -> void:
	var menu := Menu.new()
	add_child_autofree(menu)
	watch_signals(menu)
	var b := _find(menu, "Controls and sound")
	assert_not_null(b, "a Controls entry")
	b.grab_focus()
	_button(menu, JOY_BUTTON_B)
	assert_signal_emitted(menu, "controls", "on the press")
	_button(menu, JOY_BUTTON_B, false)
	assert_signal_emit_count(menu, "controls", 1, "and only then")


func test_the_stage_select_confirms_with_a_keyboards_attack_as_bound() -> void:
	Bindings.assign(Bindings.device(0, "keys"), "attack", KJ)
	Bindings.assign(Bindings.device(0, "keys"), "special", _k(KEY_L))
	var sel := StageSelect.new("fjord")
	add_child_autofree(sel)
	watch_signals(sel)
	_key(sel, KEY_L)
	assert_signal_emitted(sel, "back", "Special, moved to L, goes back")
	_key(sel, KEY_J)
	_key(sel, KEY_J, false)
	assert_signal_emitted_with_parameters(sel, "chosen", ["fjord"])  # Attack, moved to J, picks


func test_esc_or_start_pauses_a_local_fight_and_leads_to_the_controls() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))  # the fighter select: as they were
	game.picker.chosen.emit("swamp")
	game._physics_process(1.0 / 60.0)
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	game._unhandled_input(esc)
	assert_not_null(game.pause, "Esc in a running fight: the pause panel")
	game._physics_process(1.0 / 60.0)
	assert_eq(game.sim.frame, 1, "the fight waits")
	assert_false(game.hud.hint, "the key hint gives way to the title")
	game.pause._input(esc)
	assert_null(game.pause, "Esc again: back to the fight")
	var start := InputEventJoypadButton.new()
	start.device = 7
	start.button_index = JOY_BUTTON_START
	start.pressed = true
	game._unhandled_input(start)
	assert_not_null(game.pause, "the pad's Start pauses too")
	game.pause.controls.emit()
	assert_not_null(game.controls, "Controls from the pause panel")
	game._physics_process(1.0 / 60.0)
	assert_eq(game.sim.frame, 1, "the fight waits under the controls screen")
	game.controls.back.emit()
	assert_not_null(game.pause, "its Back: the pause panel again")
	game.pause.menu.emit()
	assert_not_null(game.menu, "Menu: the main menu")
	game.menu.controls.emit()
	game.controls.back.emit()
	assert_not_null(game.menu, "the menu's Controls goes back to the menu")
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))  # the fighter select: as they were
	game.picker.chosen.emit("swamp")
	var f2 := InputEventKey.new()
	f2.physical_keycode = KEY_F2
	f2.pressed = true
	game._unhandled_input(f2)
	assert_true(game.paused and game.pause == null, "F2 is still the debug freeze, without the panel")


## A gamepad that joins mid-fight does not restart it (attack audit #3): it joins the next match. After a win, its
## Start is the rematch, for one more, unpaused.
func test_a_pad_joining_mid_fight_waits_for_the_next_match() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))  # the fighter select: as they were
	game.picker.chosen.emit("swamp")
	InputReader.join(5)
	InputReader.join(6)  # players 1 and 2 hold gamepads
	var start := InputEventJoypadButton.new()
	start.device = 7
	start.button_index = JOY_BUTTON_START
	start.pressed = true
	game.sim.fighters[0].percent = 87000
	game._unhandled_input(start)
	assert_eq([game.count, game.sim.fighters.size()], [2, 2], "mid-fight: still two")
	assert_eq(game.sim.fighters[0].percent, 87000, "the fight was not restarted")
	assert_null(game.pause, "and the joining Start does not pause it")
	InputReader.leave(7)
	game._joining = 0
	game._open_pause(0, false)
	game.pause.controls.emit()
	game._pad_join(7)
	assert_eq([game.count, game.sim.fighters[0].percent], [2, 87000], "nor from the controls over a paused fight: it is not thrown away")
	game._close_menu()
	game._restart()  # the next match
	assert_eq([game.count, game.sim.fighters.size()], [3, 3], "the next match: a fight for three")
	InputReader.leave(7)
	game.count = 2
	game._restart()
	game.sim.fighters[1].lives = 0
	game.sim.fighters[1].state = Fighter.State.OUT
	start.device = 8
	game._pad_join(8)
	assert_eq([game.count, game.sim.winner()], [2, 0], "won, not told yet: the match is still counted")
	InputReader.leave(8)
	game._joining = 0
	game._counted = true  # as the results opening leaves it
	game._unhandled_input(start)
	assert_true(game.sim.winner() == -1 and game.count == 3, "after a win a new pad's Start starts the bigger fight")
	assert_null(game.pause, "unpaused")
	for d in [5, 6, 8]:
		InputReader.leave(d)


static func _mouse_at(box: SubViewport, at: Vector2, pressed := true) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = at
	e.global_position = at
	box.push_input(e)


## Online, a read the session does not take (the lobby, a stall) never reaches the sim, so light attack's memory
## must not age for it: a click kept in lag would stop holding the stick at 86 a frame early and could smash.
func test_an_online_read_the_session_drops_leaves_light_attacks_memory() -> void:
	var game: Node2D = load("res://view/main.tscn").instantiate()
	add_child_autofree(game)
	var alone := LoopbackTransport.new(LoopbackTransport.hub(1, 0, 0, 0), 0)
	game.net = NetGame.new(Tuning.new(), Fixture.moves(), alone, Bot.think.bind(Bot.Mode.FIGHT))
	InputReader.mouse_down.append(MOUSE_BUTTON_LEFT)
	game._net_tick()  # alone in the room: the lobby takes no input
	assert_eq(InputReader._attack, {}, "a click in the lobby: the memory is as it was")
	assert_true(InputFrame.held(InputReader.read(0), InputFrame.ATTACK), "the click itself still reads")
	assert_eq(InputReader._attack.keys(), [0], "and a read that is used does age it")


## Host and guest NetGames over a perfect pretend network, in a match from the start. The host plays through main.gd.
func _online_pair(game: Node2D, guest_tuning: Tuning) -> Array:
	var hub := LoopbackTransport.hub(5, 0, 0, 0)
	var host := NetGame.new(game.tuning, game.moves, LoopbackTransport.new(hub, 0), Bot.think.bind(Bot.Mode.FIGHT))
	var guest := NetGame.new(guest_tuning, Moves.from_file(), LoopbackTransport.new(hub, 1), Bot.think.bind(Bot.Mode.FIGHT))
	game.net = host
	return [hub, host, guest]


## One tick of both, keyboard 1 holding these mouse buttons; the guest stays silent unless `guest_ticks`.
func _net_step(net: Array, game: Node2D, held: Array, guest_ticks := true) -> void:
	InputReader.mouse_down.clear()
	for b: int in held:
		InputReader.mouse_down.append(b)
	LoopbackTransport.step(net[0])
	game._net_tick()
	if guest_ticks:
		(net[2] as NetGame).tick(InputFrame.NEUTRAL)


## The same through real stalls: the guest goes silent, so the host steps MAX_ROLLBACK frames ahead and then waits.
## A click's age counts the steps only: a stalled tick leaves the memory as it was, a step makes it a frame older.
func test_an_online_stall_leaves_light_attacks_memory_and_a_step_ages_it() -> void:
	var game: Node2D = load("res://view/main.tscn").instantiate()
	add_child_autofree(game)
	var net := _online_pair(game, Tuning.from_file())
	for g: NetGame in [net[1], net[2]]:
		g._begin(11, 0, 1, PackedInt32Array([0, 1]))
	_net_step(net, game, [])  # main.gd takes the match's sim
	var f1 := "
".join(game._overlay_text())
	assert_true(f1.contains("P1 YOU") and f1.contains("P2 online"), "F1 names the players as the HUD does: %s" % f1)
	_net_step(net, game, [MOUSE_BUTTON_LEFT])  # a one-tick click
	assert_eq(InputReader._attack.get(0), [0, true], "the click was taken")
	var host: NetGame = net[1]
	var age := 0
	var stalls := 0
	var steps := 0
	for t in 40:
		var before: Dictionary = InputReader._attack.duplicate()
		_net_step(net, game, [], t >= 20)  # the guest is silent for 20 ticks
		if host.session.stalled:
			stalls += 1
			assert_eq(InputReader._attack, before, "tick %d stalled: the memory is as it was" % t)
		else:
			steps += 1
			age = mini(age + 1, Fighter.NO_PRESS)
			assert_eq(InputReader._attack.get(0), [age, false], "tick %d stepped: a frame older" % t)
	assert_gt(stalls, 0, "the silent guest stalled the host")
	assert_gt(steps, 10, "and the host stepped before and after")
	await wait_process_frames(1)  # let queue_free()d nodes go before GUT counts orphans


## A new online match (or a rematch) has fresh fighters that take the next read as their first, so light attack's
## memory starts again with them: LMB held across the start must not stop holding the stick early, so LMB, then D,
## is never a smash, even when the click waits out a long landing lag (6 frames) behind the input delay.
func test_lmb_held_across_an_online_rematch_never_smashes() -> void:
	var game: Node2D = load("res://view/main.tscn").instantiate()
	add_child_autofree(game)
	Bindings.device(0, "keys").binds.right = ["mouse:%d" % MOUSE_BUTTON_XBUTTON1]  # D, held through mouse_down here
	var guest_tuning := Tuning.from_file()
	for t: Tuning in [game.tuning, guest_tuning]:
		t.landing_frames = 6
	var net := _online_pair(game, guest_tuning)
	var host: NetGame = net[1]
	var smashes := PackedStringArray()
	var firsts := {}
	var id := 0
	for delay: int in [1, 2]:
		for d_at in range(1, 14):
			id += 2
			for g: NetGame in [net[1], net[2]]:
				g._begin(id, delay, id, PackedInt32Array([0, 1]))
			for t in 20:  # LMB held through the match's last 10 ticks
				_net_step(net, game, [MOUSE_BUTTON_LEFT] if t >= 10 else [])
			for g: NetGame in [net[1], net[2]]:
				g._begin(id + 1, delay, id + 1, PackedInt32Array([0, 1]))  # the rematch, as _start and _take_start begin it
				g.session.sim.start_left = 0  # the reader's memory is under test here, not the countdown (tests/core/test_match_start.gd)
			var first := ""
			for t in 30:
				var held := [MOUSE_BUTTON_LEFT] if t < 1 else []
				if t >= d_at:
					held.append(MOUSE_BUTTON_XBUTTON1)
				_net_step(net, game, held)
				var f: Fighter = host.session.sim.fighters[0]
				if first == "" and (f.state == S.ATTACK or f.state == S.AIR_ATTACK):
					first = Moves.NAMES[f.move]
			firsts[first] = firsts.get(first, 0) + 1
			if first.ends_with("smash"):
				smashes.append("delay %d, D at %d: %s" % [delay, d_at, first])
	assert_eq(host.over, "", "the games stayed in step")
	assert_eq(smashes, PackedStringArray(), "LMB held across the rematch, then D: never a smash (firsts %s)" % firsts)
	assert_gt(firsts.size() - (1 if firsts.has("") else 0), 0, "the click came out as an attack")
	await wait_process_frames(1)  # each new match queue_free()s the stage's old layers: let them go before GUT counts orphans


## A local restart (F7 here; F5, a rematch and a pad's join restart the same way) has fresh fighters, so light attack's
## memory starts again with them: LMB held across it is a fresh press to the reader, as to the new sim.
func test_a_local_restart_starts_light_attacks_memory_again() -> void:
	var game: Node2D = load("res://view/main.tscn").instantiate()
	add_child_autofree(game)
	game._close_menu()  # the fight at once
	InputReader.mouse_down.append(MOUSE_BUTTON_LEFT)
	for t in 10:
		game._advance()
	assert_true(InputReader._attack.has(0), "LMB held: the reader remembers its press")
	var f7 := InputEventKey.new()
	f7.physical_keycode = KEY_F7
	f7.pressed = true
	game._unhandled_input(f7)
	assert_eq(InputReader._attack, {}, "F7's restart: fresh fighters, a fresh memory")
	game._advance()
	assert_eq(InputReader._attack.get(0), [0, true], "LMB still held: a fresh press, as the new sim sees it")
	await wait_process_frames(1)  # let queue_free()d nodes go before GUT counts orphans


## Keyboard 1's LMB attacks only when the click went to the fight: not on the tuning panel, and not when it was held
## across the pause panel. A click let go in the drawn frame it went down in attacks on the next tick (VIEW-10).
func test_a_click_attacks_only_on_the_fight() -> void:
	var box := SubViewport.new()  # the game in a viewport of its own: clicks go through its GUI as a player's do
	box.size = Vector2i(960, 540)
	add_child_autofree(box)
	var game: Node2D = load("res://view/main.tscn").instantiate()
	box.add_child(game)
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))  # the fighter select: as they were
	game.picker.chosen.emit("swamp")
	game.panel.visible = true
	await wait_process_frames(2)  # the menu and the stage select are gone
	_mouse_at(box, Vector2(950, 530))  # the panel is the right 300 px
	assert_false(InputFrame.held(InputReader.read(0), InputFrame.ATTACK), "a click on the tuning panel is the panel's")
	_mouse_at(box, Vector2(950, 530), false)
	_mouse_at(box, Vector2(300, 300))
	assert_true(InputFrame.held(InputReader.read(0), InputFrame.ATTACK), "a click on the fight is P1's Attack")
	game._physics_process(1.0 / 60.0)  # a tick while it is held: from then on only the held button counts
	_mouse_at(box, Vector2(300, 300), false)
	assert_false(InputFrame.held(InputReader.read(0), InputFrame.ATTACK), "let go")
	_mouse_at(box, Vector2(300, 300))
	_mouse_at(box, Vector2(300, 300), false)  # down and up with no tick between: one drawn frame
	game._physics_process(1.0 / 60.0)
	assert_true(InputFrame.held(game.inputs[0], InputFrame.ATTACK), "a click inside one drawn frame: the next tick attacks")
	game._physics_process(1.0 / 60.0)
	assert_false(InputFrame.held(game.inputs[0], InputFrame.ATTACK), "that tick only")
	_mouse_at(box, Vector2(300, 300))
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	game._unhandled_input(esc)
	game.pause.resume.emit()
	assert_false(InputFrame.held(InputReader.read(0), InputFrame.ATTACK), "held across the pause panel: it needs a new click")


## Attack audit #34: a pad unplugged mid-fight pauses it, and its fighter stands idle (not the CPU) until it rejoins.
func test_an_unplugged_pad_pauses_and_its_fighter_waits() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	game.picker.chosen.emit("swamp")
	InputReader.join(5)
	InputReader.join(6)  # P1 and P2 on pads
	game._on_pad(6, false)
	assert_not_null(game.pause, "the fight pauses")
	assert_false(game._is_cpu(1), "P2 is not handed to the CPU")
	game._close_menu()
	game._advance()
	assert_eq(game.inputs[1], InputFrame.NEUTRAL, "he stands idle")
	game._pad_join(6)
	assert_false(1 in game._unplugged, "plugged back in, he plays again")
	for d in [5, 6]:
		InputReader.leave(d)


## Attack audit #17: Smash let go a frame before W is no fresh flick up (no jump, drop or fast fall): the stick stays
## at rest until W is let go too, then W is up again. #64: a gamepad button's tap counts for its own device only.
func test_smash_let_go_before_w_is_no_flick_and_pad_taps_are_their_own() -> void:
	InputReader._aimed.clear()
	var dev: Dictionary = Bindings.device(0, "keys")
	var frame := func(held: Array) -> int:
		return InputReader.keys_frame(dev, func(code: String) -> bool: return code in held, 0)
	assert_eq(InputFrame.stick_y(frame.call([RMB, KW])), 0, "Smash aimed up")
	assert_eq(InputFrame.stick_y(frame.call([KW])), 0, "Smash let go, W still held: at rest")
	assert_eq(InputFrame.stick_y(frame.call([])), 0)
	assert_lt(InputFrame.stick_y(frame.call([KW])), 0, "a new W press is up")
	InputReader.taps.clear()
	InputReader.taps.append("joy:%d@%d" % [JOY_BUTTON_A, 0])
	assert_true(InputReader._held("joy:%d" % JOY_BUTTON_A, 0), "pad 0's tap")
	assert_false(InputReader._held("joy:%d" % JOY_BUTTON_A, 1), "not pad 1's")
	InputReader.taps.clear()


## The visual audit: Jump with no key of its own showed "none", though up jumps. It names what jumps.
func test_the_jump_row_names_the_tap_jump() -> void:
	var screen := _screen()
	assert_eq(screen._rows["jump"].text, "W (tap jump)", "P1's keyboard: W jumps")
	Bindings.device(0, "keys").tap_jump = false
	screen._show()
	assert_eq(screen._rows["jump"].text, "None", "tap jump off: nothing jumps")
	assert_eq(screen._rows["jump"].get_theme_color("font_color"), Tempest.EMBER, "in the warning colour, as an empty direction")
	Bindings.device(0, "keys").tap_jump = true
	screen._show()
	assert_false(screen._rows["jump"].has_theme_color_override("font_color"), "W jumps again: no warning")
	screen._step("tap_jump", 1)  # the switch itself, as a click does
	assert_string_contains(screen.message.text, "Jump has no input now", "and the switch says so when it leaves nothing to jump with")
	screen._step("tap_jump", -1)
	assert_eq(screen.message.text, "", "on again: the warning goes")


## The capture prompt and the warnings stand on the foot line, in the hints' place, and every line ends over it.
func test_the_message_is_on_the_foot_line_in_the_hints_place() -> void:
	var screen := _screen()
	assert_eq(screen.message.position, MapScreen.FOOT.position + Vector2(0, 7), "where the hints are")
	assert_true(not screen.hints().is_empty() and screen.message.text == "", "nothing to say: the hint")
	screen._rows["attack"].pressed.emit()
	assert_true(screen.hints().is_empty(), "the prompt takes the line")
	_key(screen, KEY_ESCAPE)
	assert_false(screen.hints().is_empty(), "cancelled: the hint again")
	for k in screen.lines.size():
		assert_lt(screen.rect_of(k).end.y, MapScreen.FOOT.position.y - 25.0, "line %d, over the page mark" % k)


## A swap that leaves a direction with no input says so, and that row shows "none" in a warning colour.
func test_a_swap_that_empties_a_direction_warns() -> void:
	var screen := _screen()
	assert_false(screen._rows["up"].has_theme_color_override("font_color"), "Up has W: no warning colour")
	screen._rows["jump"].pressed.emit()
	_key(screen, KEY_W)  # W was Up's, and Jump had nothing to give it back
	assert_eq(Bindings.device(0, "keys").binds.up, [], "Up has no key now")
	assert_string_contains(screen.message.text, "Up has no input now", "the message names the empty direction")
	assert_eq(screen._rows["up"].text, "None")
	assert_eq(screen._rows["up"].get_theme_color("font_color"), Tempest.EMBER, "in the warning colour")
	screen._rows["up"].pressed.emit()
	_key(screen, KEY_UP)
	assert_false(screen._rows["up"].has_theme_color_override("font_color"), "bound again: the warning colour goes")


## The default pad taunt is every d-pad direction. Naming each one is wider than the button, so the row says D-pad.
func test_the_pad_taunt_fits_its_button() -> void:
	assert_eq(Bindings.codes_name(Bindings.PAD_DEFAULT.taunt), "D-pad")
	assert_eq(Bindings.codes_name(Bindings.PAD_DEFAULT.taunt.slice(0, 3)), "Up / Down / Left")
	var screen := _screen()
	screen._pick_kind("pad")
	assert_eq(screen._rows["taunt"].text, "D-pad")
	Bindings.device(0, "pad").binds.jump = []
	screen._show()
	assert_eq(screen._rows["jump"].text, "Stick up (tap jump)", "an empty jump list names the stick, and the words fit the button")


# --- decisions 158 and 159 ---

## Bindings.add: a second input beside the first; one another action had moves over, not a swap.
func test_add_gives_an_action_a_second_input() -> void:
	var keys: Dictionary = Bindings.device(0, "keys")
	assert_eq(Bindings.add(keys, "attack", KJ), "", "J was nobody's")
	assert_eq(keys.binds.attack, [LMB, KJ], "LMB and J both attack")
	assert_eq(InputFrame.buttons(_keys([KJ])), InputFrame.ATTACK, "and J gives Attack")
	assert_eq(Bindings.add(keys, "attack", KJ), "", "added twice: once")
	assert_eq(keys.binds.attack, [LMB, KJ])
	assert_eq(Bindings.add(keys, "jump", SPACE), "shield", "Space was Shield's")
	assert_eq([keys.binds.jump, keys.binds.shield], [[SPACE], []], "Shield gives it up and gets nothing back")


## On the screen: a row's "+" adds the next press; Delete (or the pad's left face button) clears the focused row.
func test_the_screen_adds_a_second_input_and_clears_one() -> void:
	var screen := _screen()
	var keys: Dictionary = Bindings.device(0, "keys")
	screen._adds["attack"].pressed.emit()
	assert_eq([screen.capturing, screen.adding], ["attack", true])
	_key(screen, KEY_J)
	assert_eq(keys.binds.attack, [LMB, KJ], "J beside LMB")
	assert_eq([screen._rows["attack"].text, screen.adding], ["LMB / J", false], "the row shows both")
	screen._rows["attack"].pressed.emit()
	_key(screen, KEY_L)
	assert_eq(keys.binds.attack, [_k(KEY_L)], "the row itself still replaces")
	screen._rows["special"].grab_focus()
	_key(screen, KEY_DELETE)
	assert_eq(keys.binds.special, [], "Delete clears the focused row")
	assert_eq(screen._rows["special"].text, "None")
	assert_signal_not_emitted(screen, "back")
	screen._rows["left"].grab_focus()
	_key(screen, KEY_BACKSPACE)
	assert_eq(keys.binds.left, [], "Backspace too")
	assert_string_contains(screen.message.text, "Left has no input now", "an empty direction warns")
	screen._pick_kind("pad")
	screen._rows["grab"].grab_focus()
	_button(screen, JOY_BUTTON_X)
	assert_eq(Bindings.device(0, "pad").binds.grab, [], "the pad's left face button clears too")
	Bindings.players = Bindings.defaults()
	assert_true(Bindings.load_file() == "" and Bindings.device(0, "pad").binds.grab.is_empty(), "saved at once")


## The live test: an action's name lights while its input is held; the pad's name shows above the rows.
func test_the_live_test_lights_held_actions_and_names_the_pad() -> void:
	var screen := _screen()
	screen._process(0.0)
	if ControlsScreen.LIVE_TEST:
		assert_string_contains(screen._pad_name, "none yet", "no pad yet")
	var e := InputEventKey.new()
	e.physical_keycode = KEY_K
	e.pressed = true
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	screen._process(0.0)
	var lit: bool = screen._lit.get("special", false)
	var dark: bool = screen._lit.get("attack", false)
	var up := InputEventKey.new()
	up.physical_keycode = KEY_K
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	assert_eq([lit, dark], [ControlsScreen.LIVE_TEST, false], "K held: Special lights, Attack does not")
	screen._process(0.0)
	assert_false(screen._lit.get("special", false), "let go: dark again")
	InputReader.seats[0] = 5
	screen._process(0.0)
	assert_string_contains(screen._pad_name, "P1's gamepad: ", "a seated pad is named")
	assert_false(screen._pad_name.contains("none yet"))


## Decision 159: a pad's right stick mode on the screen (Smash, Tilt, Special), saved, and an old file reads Smash.
func test_the_right_stick_mode_is_picked_and_saved() -> void:
	var screen := _screen()
	var line: Button = screen.lines[screen._ids.find("right_stick")]
	assert_false(line.visible, "a keyboard has no right stick")
	screen._pick_kind("pad")
	assert_eq([line.visible, screen._choices("right_stick")], [true, [["Smash", "Tilt", "Special", "Off"], 0]])
	screen._step("right_stick", 1)
	assert_eq([Bindings.device(0, "pad").right_stick, screen._choices("right_stick")[1]], ["tilt", 1])
	for n in 4:
		screen._step("right_stick", 1)
	assert_eq(Bindings.device(0, "pad").right_stick, "tilt", "Special, Off, Smash, Tilt: round again")
	Bindings.players = Bindings.defaults()
	assert_eq(Bindings.load_file(), "")
	assert_eq(Bindings.device(0, "pad").right_stick, "tilt", "saved")
	var old := _good()
	for player: Dictionary in old.players:
		player.pad.erase("right_stick")
	_write(JSON.stringify(old))
	assert_eq(Bindings.load_file(), "", "a file from before the mode loads")
	assert_eq(Bindings.device(0, "pad").right_stick, "smash", "as Smash")
	var bad := _good()
	bad.players[2].pad.right_stick = "dance"
	_write(JSON.stringify(bad))
	assert_ne(Bindings.load_file(), "", "an unknown mode: the defaults, with a message")


## Tilt stick in the real sim: up on the ground is the up tilt, never the up smash or a jump; down in the air the down
## air, with no fast fall.
func test_the_tilt_stick_tilts_and_never_jumps_or_fast_falls() -> void:
	Bindings.device(0, "pad").right_stick = "tilt"
	var pad_step := func(ry: int) -> void:
		var frame: int = InputReader.pad_frame(Bindings.device(0, "pad"), func(_code: String) -> bool: return false,
			func(axis: int) -> int: return ry if axis == JOY_AXIS_RIGHT_Y else 0, 1)
		sim.step(PackedInt32Array([frame]))
	_fight()
	pad_step.call(-127)
	assert_eq([f.state, _move()], [S.ATTACK, "utilt"], "up: the up tilt")
	_fight(1, true)
	for i in 2:
		pad_step.call(0)
	pad_step.call(127)
	assert_eq([f.state, _move(), f.fast_fall], [S.AIR_ATTACK, "dair", 0], "down in the air: the down air, no fast fall")


## Style audit #9: the switches were Godot's stock grey pills (a lone dot on the Gamepad tab); they are the theme's
## toggle plaques now, as the tabs are, and say On or Off.
func test_the_switches_are_theme_plaques_that_say_on_or_off() -> void:
	var screen := _screen()
	assert_eq(screen.find_children("*", "CheckButton", true, false).size(), 0, "no stock pill")
	screen._step("tap_jump", 1)
	assert_eq(screen._choices("tap_jump"), [["On", "Off"], 1])
	screen._step("tap_jump", -1)
	assert_eq(screen._choices("tap_jump"), [["On", "Off"], 0])
	assert_true(Bindings.device(0, "keys").tap_jump)


## "Attack: cleared" stayed on the foot line for good, and the hints with it gone. A plain message is read after
## SAY_FRAMES and the hints return; a warning stays till the next change.
func test_a_plain_message_gives_the_foot_line_back_to_the_hints() -> void:
	var screen := _screen()
	screen._end("Attack: cleared")
	screen._process(0.0)
	assert_true(screen.hints().is_empty(), "just said: the message")
	screen._said_at -= ControlsScreen.SAY_FRAMES + 1
	screen._process(0.0)
	assert_true(not screen.hints().is_empty() and screen.message.text == "", "read: the hints again")
	screen._end("Attack: cleared   Warning: Up has no input now")
	screen._said_at -= ControlsScreen.SAY_FRAMES + 1
	screen._process(0.0)
	assert_true(screen.hints().is_empty(), "a warning stays")
