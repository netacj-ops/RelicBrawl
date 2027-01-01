class_name Bindings
extends RefCounted
## Every player's controls (MVP §2.2): which keys, mouse buttons, pad buttons or triggers do each action, and two
## switches per device. Static, like InputReader.seats. The controls screen (view/controls_screen.gd) changes them,
## user://controls_2.json keeps them (IndexedDB in a browser) and view/input_reader.gd reads them. Local only: online
## play sends the same InputFrame whatever the keys.
## A code is "key:<physical keycode>", "mouse:<MouseButton>", "joy:<JoyButton>", "axis:<JoyAxis>" (a trigger, held
## past InputReader.TRIGGER) or "stick:<way>" (a stick pushed that way, as far: 0 to 3 the left one's left, right, up and
## down, 4 to 7 the right one's); a way with an action does that and nothing of its own. A device is {"binds": {action: [codes]}, "tap_jump": bool, "light_attack": bool}:
## tap_jump = up on the stick (or the up key) jumps; light_attack = while Attack is held, and while the sim may still
## use its press, the stick stays at InputReader.MODIFIER, so Attack never smashes or jumps (the owner's pick, MVP §1.3).
## A pad device also has "right_stick": one of RIGHT_STICK_MODES (decision 159); a file saved before it reads "smash".
## And "left_stick": false, or the right stick's "off", and that stick does nothing at all, in the menus neither.
## A name (view/player_names.gd) may have a set of its own (`named`): whoever sits down under that name plays with it,
## on whatever seat, pad or keyboard he holds. A seat whose name has none plays with the seat's.

const VERSION := 2  # 2: "names", the sets that follow a name; a version 1 file is read as before
const NAMED_MAX := 32  # sets read from a file: PlayerNames.KEPT names, and some dropped from that list since
const KEYBOARDS := 2  # players 1 and 2 have a keyboard (MVP §2.1); every player has a pad device
const ACTIONS: PackedStringArray = ["left", "right", "up", "down", "mod", "jump", "attack", "smash", "shield",
	"special", "grab", "taunt", "smash_up", "smash_down", "smash_left", "smash_right", "pause"]
const DIRECTIONS: PackedStringArray = ["left", "right", "up", "down"]  # in the order of the "stick:" codes
const SMASHES: PackedStringArray = ["smash_up", "smash_down", "smash_left", "smash_right"]  # in InputFrame's order, C_UP to C_RIGHT
const RIGHT_STICK_MODES: PackedStringArray = ["smash", "tilt", "special", "off"]  # Ultimate's C-stick setting: Smash, Tilt, Special
const ACTION_NAMES := {"mod": "Walk modifier", "smash_up": "Smash up", "smash_down": "Smash down", "smash_left": "Smash left",
	"smash_right": "Smash right"}  # the others are their own word, capitalised
## Keyboard 1: the owner's layout (MVP §1.3). Keyboard 2: as it always was, but it walks with Numpad Add, not Ctrl: in
## a browser Ctrl with W or T closes or opens a tab. VERSION stays, so a file saved with Ctrl keeps it.
## Special and Grab lie beside the hand on W A S D since 12.1 (the owner, 2026-12-23), their old K and I kept. No Mouse 4: a
## browser may go back a page on it.
const KEYS_DEFAULT: Array[Dictionary] = [
	{"left": ["key:%d" % KEY_A], "right": ["key:%d" % KEY_D], "up": ["key:%d" % KEY_W], "down": ["key:%d" % KEY_S],
		"mod": ["key:%d" % KEY_SHIFT], "jump": [], "attack": ["mouse:%d" % MOUSE_BUTTON_LEFT],
		"smash": ["mouse:%d" % MOUSE_BUTTON_RIGHT], "shield": ["key:%d" % KEY_SPACE], "special": ["key:%d" % KEY_E, "mouse:%d" % MOUSE_BUTTON_MIDDLE, "key:%d" % KEY_K],
		"grab": ["key:%d" % KEY_Q, "key:%d" % KEY_I], "taunt": ["key:%d" % KEY_T]},
	{"left": ["key:%d" % KEY_LEFT], "right": ["key:%d" % KEY_RIGHT], "up": ["key:%d" % KEY_UP],
		"down": ["key:%d" % KEY_DOWN], "mod": ["key:%d" % KEY_KP_ADD], "jump": ["key:%d" % KEY_KP_0],
		"attack": ["key:%d" % KEY_KP_1], "smash": ["key:%d" % KEY_KP_4], "shield": ["key:%d" % KEY_KP_3],
		"special": ["key:%d" % KEY_KP_2], "grab": ["key:%d" % KEY_KP_5], "taunt": ["key:%d" % KEY_KP_6]},  # over Shield's 3
]
const OLD_KEYS := {"special": KEY_K, "grab": KEY_I}  # keyboard 1's only ones before that: see _new_keys()
## Keyboard 2's second inputs, beside the number pad's (decision 158 allows several), with up jumping as on keyboard
## 1: a laptop has no number pad, and without these player 2 could walk and crouch and nothing more. Letters under the
## left hand that keyboard 1 does not use. {} = none, and no tap jump, as it was. VERSION stays: a saved file keeps its own.
const KEYS2_LETTERS := {"attack": KEY_N, "special": KEY_M, "smash": KEY_J, "shield": KEY_H, "grab": KEY_L, "taunt": KEY_G}  # G: beside Shield's H
## Ultimate's Pro Controller layout by position (MVP §2.2). The left stick moves and the right stick smashes, so neither
## has a button: defaults() gives every action not named here an empty list.
const PAD_DEFAULT := {"jump": ["joy:%d" % JOY_BUTTON_Y, "joy:%d" % JOY_BUTTON_X], "attack": ["joy:%d" % JOY_BUTTON_B],
	"smash": [], "shield": ["axis:%d" % JOY_AXIS_TRIGGER_LEFT, "axis:%d" % JOY_AXIS_TRIGGER_RIGHT],
	"special": ["joy:%d" % JOY_BUTTON_A], "grab": ["joy:%d" % JOY_BUTTON_LEFT_SHOULDER, "joy:%d" % JOY_BUTTON_RIGHT_SHOULDER],
	"taunt": ["joy:%d" % JOY_BUTTON_DPAD_UP, "joy:%d" % JOY_BUTTON_DPAD_DOWN, "joy:%d" % JOY_BUTTON_DPAD_LEFT,
		"joy:%d" % JOY_BUTTON_DPAD_RIGHT]}
## What plays a stick's part once it is off, for an action left with no input (_fill()): the d-pad moves, one of the two
## bumpers is held to walk and tilt, one of the two triggers smashes.
const NO_LEFT_STICK := {"left": "joy:%d" % JOY_BUTTON_DPAD_LEFT, "right": "joy:%d" % JOY_BUTTON_DPAD_RIGHT, "up": "joy:%d" % JOY_BUTTON_DPAD_UP,
	"down": "joy:%d" % JOY_BUTTON_DPAD_DOWN, "mod": "joy:%d" % JOY_BUTTON_LEFT_SHOULDER, "taunt": "joy:%d" % JOY_BUTTON_LEFT_STICK}
const NO_RIGHT_STICK := {"smash": "axis:%d" % JOY_AXIS_TRIGGER_LEFT}
const STICK_NAMES: PackedStringArray = ["L stick left", "L stick right", "L stick up", "L stick down",
	"R stick left", "R stick right", "R stick up", "R stick down"]
const MOUSE_NAMES := {MOUSE_BUTTON_LEFT: "LMB", MOUSE_BUTTON_RIGHT: "RMB", MOUSE_BUTTON_MIDDLE: "MMB",
	MOUSE_BUTTON_XBUTTON1: "Mouse 4", MOUSE_BUTTON_XBUTTON2: "Mouse 5"}
const PAD_NAMES := {JOY_BUTTON_A: "Bottom button", JOY_BUTTON_B: "Right button", JOY_BUTTON_X: "Left button",
	JOY_BUTTON_Y: "Top button", JOY_BUTTON_LEFT_STICK: "L stick press", JOY_BUTTON_RIGHT_STICK: "R stick press",
	JOY_BUTTON_LEFT_SHOULDER: "L bumper", JOY_BUTTON_RIGHT_SHOULDER: "R bumper", JOY_BUTTON_DPAD_UP: "D-pad up",
	JOY_BUTTON_DPAD_DOWN: "D-pad down", JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right",
	JOY_BUTTON_START: "Start", JOY_BUTTON_BACK: "Back", JOY_BUTTON_GUIDE: "Guide"}
const TRIGGER_NAMES := {JOY_AXIS_TRIGGER_LEFT: "L trigger", JOY_AXIS_TRIGGER_RIGHT: "R trigger"}
const DPAD_SHORT := {JOY_BUTTON_DPAD_UP: "Up", JOY_BUTTON_DPAD_DOWN: "Down", JOY_BUTTON_DPAD_LEFT: "Left",
	JOY_BUTTON_DPAD_RIGHT: "Right"}
## A pad's four face buttons by the names printed on it: [words in the pad's own name (lower case), bottom, right,
## left, top]. A browser gives the maker's number with it (045e, 054c, 057e). The first row with a word in the name wins; a pad no row knows keeps PAD_NAMES' words.
const FACES: Array[int] = [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y]
const FACE_NAMES: Array[Array] = [
	[["xbox", "xinput", "x-box", "microsoft", "045e"], "A", "B", "X", "Y"],
	[["playstation", "dualshock", "dualsense", "ps3", "ps4", "ps5", "sony", "054c"], "Cross", "Circle", "Square", "Triangle"],
	[["nintendo", "switch", "pro controller", "joy-con", "057e"], "B", "A", "Y", "X"]]

static var path: String = "" if DisplayServer.get_name() == "headless" or OS.has_feature("movie") else "user://controls_2.json"  # "": nothing read or kept; tests point it elsewhere
static var old_path: String = "" if path == "" else "user://controls.json"  # the versions before the sticks' switches keep theirs here and cannot read ours: read while `path` does not exist, never written, so one put back live finds its controls as they were
static var web := OS.has_feature("web")  # a browser keeps Ctrl and Meta (reserved()); tests flip it
static var _dropped := 0  # reserved codes the last load_file() left out
static var players: Array[Dictionary] = defaults()  # per player {"keys": device (players 1 and 2), "pad": device}
static var named := {}  # name -> {"keyboards": [keyboard 1's device, keyboard 2's], "pad": device, "rumble": bool}
static var _before_off := {}  # a stick's field -> [the device it was turned off on, its binds since, its binds before]
static var joy_names := {}  # tests name a pad here: device -> the name Input.get_joy_name() would give


static func defaults() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p in MatchRules.SEATS:
		var player := {}
		if p < KEYBOARDS:
			player["keys"] = {"binds": KEYS_DEFAULT[p].duplicate(true), "tap_jump": p == 0 or not KEYS2_LETTERS.is_empty(), "light_attack": p == 0}
			if p == 1:
				for action: String in KEYS2_LETTERS:
					player["keys"].binds[action].append("key:%d" % KEYS2_LETTERS[action])
		player["pad"] = {"binds": PAD_DEFAULT.duplicate(true), "tap_jump": true, "light_attack": false, "left_stick": true, "right_stick": "smash"}
		for dev: Dictionary in player.values():
			for action in ACTIONS:
				if not dev.binds.has(action):
					dev.binds[action] = []
		out.append(player)
	return out


## The player's "keys" or "pad" device; empty for a player without a keyboard. His name's own, if it has a set, unless
## `seats_own` asks for the seat's (the controls screen shows either).
static func device(player: int, kind: String, seats_own := false) -> Dictionary:
	var own: Dictionary = {} if seats_own else of_name(player)
	if own.is_empty():
		return players[player].get(kind, {})
	if kind == "pad":
		return own.pad
	return own.keyboards[player] if player < KEYBOARDS else {}


## The set that follows this seat's name, or {}: the seat's own controls are his.
static func of_name(player: int) -> Dictionary:
	return named.get(PlayerNames.list[player] if player < PlayerNames.list.size() else "", {})


## A set as a new name gets it: the defaults.
static func _fresh() -> Dictionary:
	var d := defaults()
	return {"keyboards": [d[0]["keys"], d[1]["keys"]], "pad": d[0].pad, "rumble": true}


## This seat's name gets a set of its own, begun as a copy of what the seat plays with now. False: he has no name.
static func give(player: int) -> bool:
	var name: String = PlayerNames.list[player]
	if name == "":
		return false
	var own: Dictionary = _fresh()
	own.pad = players[player].pad.duplicate(true)
	if player < KEYBOARDS:
		own.keyboards[player] = players[player]["keys"].duplicate(true)
	Rumble.load_file()
	own.rumble = Rumble.on
	named[name] = own
	return true


## The seats lose their names (view/player_names.gd): each keeps what it played with as its own, the first one's rumble is everybody's. The
## sets stay under their names too, for whoever takes one again.
static func names_go() -> void:
	load_file()
	var moved := false
	for p in players.size():
		var own: Dictionary = of_name(p)
		if own.is_empty():
			continue
		moved = true
		players[p].pad = own.pad.duplicate(true)
		if p < KEYBOARDS:
			players[p]["keys"] = own.keyboards[p].duplicate(true)
		if p == 0:
			Rumble.set_on(own.rumble)
	if moved:
		save_file()


## Whether this seat's pad rumbles: his name's switch, or the one for everybody (view/rumble.gd).
static func rumble(player: int) -> bool:
	return of_name(player).get("rumble", Rumble.on)


## Reads `path` at start, or `old_path` until something is saved. No file: the defaults, quietly. A file that cannot be used whole (not JSON, another
## version, a wrong shape, an unknown action, a bad code): the defaults and the message returned for the HUD. A
## reserved code (a file saved off the web with Ctrl, say) is left out alone, with a message. Else "".
static func load_file() -> String:
	players = defaults()
	named = {}
	_dropped = 0
	var from: String = path if FileAccess.file_exists(path) else old_path
	if not FileAccess.file_exists(from):
		return ""
	var json := JSON.new()
	var got: Variant = _parse(json.data) if json.parse(FileAccess.get_file_as_string(from)) == OK else null
	if got == null:
		return "Could not read the saved controls: back to the defaults"
	players = got
	named = _parse_named(json.data.get("names"))
	if not json.data.has("pc_keys"):  # saved before 12.1
		_new_keys(players[0]["keys"], players[1]["keys"])
		for own: Dictionary in named.values():
			_new_keys(own.keyboards[0], own.keyboards[1])
	return "A saved control the game keeps for itself was left out: see Controls" if _dropped > 0 else ""


## Writes every player's controls to `path`. A browser keeps the file in IndexedDB once it is closed.
static func save_file() -> bool:
	if path == "":
		return true
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"version": VERSION, "pc_keys": 1, "players": players, "names": named}, "\t"))
	file.close()
	return true


## A keyboard 1 saved with the old Special or Grab gets the new keys too, but for those either keyboard already uses. One the
## player changed stays as it is.
static func _new_keys(one: Dictionary, two: Dictionary) -> void:
	for action: String in OLD_KEYS:
		var old: Array = ["key:%d" % OLD_KEYS[action]]
		if one.binds[action] == old:
			one.binds[action] = KEYS_DEFAULT[0][action].filter(func(code: String) -> bool:
				return code in old or (action_of(one, code) == "" and action_of(two, code) == ""))


## The saved players, or null when anything in them is not what defaults() makes.
static func _parse(data: Variant) -> Variant:
	if typeof(data) != TYPE_DICTIONARY or typeof(data.get("players")) != TYPE_ARRAY:
		return null
	if typeof(data.get("version")) != TYPE_FLOAT or not data.version in [1.0, float(VERSION)]:  # JSON hands every number over as a float
		return null
	var out := defaults()
	if data.players.size() != out.size() and data.players.size() != 4:  # four seats, till there were eight: the others keep the defaults
		return null
	for p in data.players.size():
		var saved: Variant = data.players[p]
		if typeof(saved) != TYPE_DICTIONARY or saved.size() != out[p].size():
			return null
		for kind: String in out[p]:
			if not _read_device(saved.get(kind), out[p][kind], kind):
				return null
	return out


## The saved sets of names. One that is not what _fresh() makes, or whose name is no clean name, is left out alone:
## the seats' controls and the other names keep theirs.
static func _parse_named(data: Variant) -> Dictionary:
	var out := {}
	if typeof(data) != TYPE_DICTIONARY:
		return out
	for name: Variant in data:
		var saved: Variant = data[name]
		if out.size() >= NAMED_MAX or typeof(name) != TYPE_STRING or name == "" or PlayerNames.clean(name) != name:
			continue
		if typeof(saved) != TYPE_DICTIONARY or typeof(saved.get("keyboards")) != TYPE_ARRAY or saved.keyboards.size() != KEYBOARDS:
			continue
		var own: Dictionary = _fresh()
		var good: bool = _read_device(saved.get("pad"), own.pad, "pad")
		for k in KEYBOARDS:
			good = good and _read_device(saved.keyboards[k], own.keyboards[k], "keys")
		if good:
			own.rumble = saved.get("rumble") != false
			out[name] = own
	return out


## Copies a saved device into `into` (a default one) if it has the same fields and actions, and only good codes.
static func _read_device(saved: Variant, into: Dictionary, kind: String) -> bool:
	if typeof(saved) != TYPE_DICTIONARY or typeof(saved.get("binds")) != TYPE_DICTIONARY:
		return false
	var older: int = ["left_stick", "right_stick"].filter(func(f: String) -> bool: return into.has(f) and not saved.has(f)).size()  # saved before them
	if saved.size() + older != into.size():
		return false
	if typeof(saved.get("tap_jump")) != TYPE_BOOL or typeof(saved.get("light_attack")) != TYPE_BOOL:
		return false
	if into.has("right_stick") and (not str(saved.get("right_stick", "smash")) in RIGHT_STICK_MODES or typeof(saved.get("left_stick", true)) != TYPE_BOOL):
		return false
	var binds: Dictionary = saved.binds
	for action: String in into.binds:  # a file saved before the smash directions, Pause and a pad's own directions has none
		if not binds.has(action) and not (action in SMASHES or action == "pause" or (kind == "pad" and (action in DIRECTIONS or action == "mod"))):
			return false
	for action: Variant in binds:
		if not into.binds.has(action) or typeof(binds[action]) != TYPE_ARRAY:
			return false
		var kept: Array = []
		for code: Variant in binds[action]:
			if typeof(code) != TYPE_STRING:
				return false
			if not fits(code, kind):
				if code.get_slice(":", 1).length() > 10 or not reserved(code):  # length first: more digits overflow int()
					return false
				_dropped += 1  # only this code goes: one old key must not cost all players their controls
				continue
			kept.append(code)
		into.binds[action] = kept
	into.tap_jump = saved.tap_jump
	into.light_attack = saved.light_attack
	if into.has("right_stick"):
		into.right_stick = str(saved.get("right_stick", "smash"))
		into.left_stick = saved.get("left_stick", true)
	return true


## True for a well-formed code this kind of device can have, and not reserved: keys and the screen's mouse buttons
## on "keys", pad buttons, the two triggers and the sticks' ways on "pad". Godot keeps a pad's device from bit 20 of a button's number
## on, so a button past JOY_BUTTON_MAX could read another pad.
static func fits(code: String, kind: String) -> bool:
	var parts := code.split(":")
	if parts.size() != 2 or parts[1].length() > 10 or not parts[1].is_valid_int():  # more digits overflow int()
		return false
	var n: int = int(parts[1])
	if str(n) != parts[1] or reserved(code):
		return false
	match parts[0]:
		"key":
			return kind == "keys" and n > 0 and n <= KEY_CODE_MASK  # past it are modifier bits: no key reports them
		"mouse":
			return kind == "keys" and MOUSE_NAMES.has(n)
		"joy":
			return kind == "pad" and n >= 0 and n < JOY_BUTTON_MAX
		"axis":
			return kind == "pad" and TRIGGER_NAMES.has(n)
		"stick":
			return kind == "pad" and n >= 0 and n < STICK_NAMES.size()
	return false


## Never bound: Escape, Enter, F1 to F12 and "." run the game (MVP §2.5); Start, Back and Guide its menus.
static func reserved(code: String) -> bool:
	var n: int = int(code.get_slice(":", 1))
	if code.begins_with("key:"):
		if web and n in [KEY_CTRL, KEY_META]:
			return true  # a browser's shortcuts: Ctrl+W would close the tab mid-match (attack audit #66)
		return n in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_PERIOD] or (n >= KEY_F1 and n <= KEY_F12)
	return code.begins_with("joy:") and n in [JOY_BUTTON_START, JOY_BUTTON_BACK, JOY_BUTTON_GUIDE]


## A face button as this pad prints it ("A", "Cross"), or "" for another button or a pad FACE_NAMES does not know.
static func face_name(button: int, pad_name: String) -> String:
	var place: int = FACES.find(button)
	var lower: String = pad_name.to_lower()
	for row in FACE_NAMES:
		if place >= 0 and (row[0] as Array).any(func(word: String) -> bool: return word in lower):
			return row[1 + place]
	return ""


## A code as the screen and the hint show it: "A", "Numpad 1", "LMB", "Right button", "L trigger". `pad`: the gamepad
## device it is read on, whose face buttons then have that pad's own names (face_name); -1 = by place.
static func code_name(code: String, pad := -1) -> String:
	var n: int = int(code.get_slice(":", 1))
	match code.get_slice(":", 0):
		"key":
			return OS.get_keycode_string(n as Key).replace("Kp ", "Numpad ")
		"mouse":
			return MOUSE_NAMES.get(n, "Mouse %d" % n)
		"joy":
			var own: String = face_name(n, joy_names.get(pad, Input.get_joy_name(pad))) if pad >= 0 else ""
			return own if own != "" else PAD_NAMES.get(n, "Button %d" % n)
		"axis":
			return TRIGGER_NAMES.get(n, "Axis %d" % n)
		"stick":
			return STICK_NAMES[n]
	return code


## A hint written by place ("Right button: change      Bottom button: back") in the words of gamepad `pad`: "B: change
## A: back" on a pad whose name FACE_NAMES knows, else as it was. For the hint bars (view/menu.gd HintBar).
static func pad_words(text: String, pad: int) -> String:
	for button in FACES:
		var own: String = code_name("joy:%d" % button, pad)
		text = text.replace(PAD_NAMES[button], own)
	return text


## An action's codes for the screen: "Top button / Left button", or "None". All four d-pad directions are "D-pad":
## the long list is wider than the controls button. Three or more codes shorten each d-pad name so the row still fits.
## `pad` as for code_name.
static func codes_name(codes: Array, between := " / ", pad := -1) -> String:
	var dpad := 0
	for code: String in codes:
		if _dpad_short(code) != "":
			dpad += 1
	if dpad == DPAD_SHORT.size() and codes.size() == dpad:
		return "D-pad"
	var names := PackedStringArray()
	for code: String in codes:
		var short := _dpad_short(code) if codes.size() >= 3 else ""
		names.append(short if short != "" else code_name(code, pad))
	return between.join(names) if not names.is_empty() else "None"


static func _dpad_short(code: String) -> String:
	if not code.begins_with("joy:"):
		return ""
	return String(DPAD_SHORT.get(int(code.get_slice(":", 1)), ""))


static func action_name(action: String) -> String:
	return ACTION_NAMES.get(action, action.capitalize())


## The code of an input event, or "": a key, a mouse button, a pad button, a trigger or a stick pushed past half.
static func code_of(event: InputEvent) -> String:
	var key := event as InputEventKey
	var mouse := event as InputEventMouseButton
	var button := event as InputEventJoypadButton
	var motion := event as InputEventJoypadMotion
	if key != null and key.physical_keycode != KEY_NONE:
		return "key:%d" % key.physical_keycode
	if mouse != null and MOUSE_NAMES.has(mouse.button_index):
		return "mouse:%d" % mouse.button_index
	if button != null:
		return "joy:%d" % button.button_index
	if motion != null and TRIGGER_NAMES.has(motion.axis):
		return "axis:%d" % motion.axis
	if motion != null and motion.axis <= JOY_AXIS_RIGHT_Y:
		return "stick:%d" % (motion.axis * 2 + int(motion.axis_value > 0.0))
	return ""


## Whether a stick of this pad is off: `axis` is one of the stick's.
static func stick_off(dev: Dictionary, axis: int) -> bool:
	return not dev.left_stick if axis <= JOY_AXIS_LEFT_Y else dev.right_stick == "off"


## What plays `action` besides its codes, or "": a stick's way no action took, and Start and Esc, which always pause.
static func built_in(dev: Dictionary, action: String) -> String:
	var pad: bool = dev.has("right_stick")
	if action == "pause":
		return "Start" if pad else "Esc"
	if pad and action in DIRECTIONS and dev.left_stick and action_of(dev, "stick:%d" % DIRECTIONS.find(action)) == "":
		return "Left stick"
	if pad and action in SMASHES and dev.right_stick == "smash" and action_of(dev, "stick:%d" % (4 + DIRECTIONS.find(action.trim_prefix("smash_")))) == "":
		return "Right stick"
	return ""


## What moves this device's fighter, in few words.
static func move_name(dev: Dictionary) -> String:
	if dev.get("left_stick", false):
		return "left stick"
	return codes_name(dev.binds.left + dev.binds.right + dev.binds.up + dev.binds.down, " ")


## The left stick on or off, or the right stick's mode. A pad nobody remapped gets the default layout for its sticks, so
## off and on again is as before; else a stick now off loses its codes and _fill() gives its part to other inputs. On again,
## a pad not changed since gets its binds from before; one that was gives back what _fill() gave.
static func set_stick(dev: Dictionary, field: String, value: Variant) -> void:
	var axis: int = JOY_AXIS_LEFT_X if field == "left_stick" else JOY_AXIS_RIGHT_X
	var was_off: bool = stick_off(dev, axis)
	var untouched: bool = dev.binds == _layout(dev)
	var before: Dictionary = dev.binds.duplicate(true)
	dev[field] = value
	var on_again: bool = was_off and not stick_off(dev, axis)
	var his := {}  # his binds before he turned it off
	var last: Array = _before_off.get(field, [])
	if on_again and not last.is_empty() and is_same(last[0], dev):
		_before_off.erase(field)
		his = last[2]
		if last[1] == dev.binds:  # before `untouched`: his own trigger on Smash looks like the default layout's stand-in
			dev.binds = his
			return
	if untouched and his.is_empty():
		dev.binds = _layout(dev)
		return
	if on_again:
		_give_back(dev, NO_LEFT_STICK if field == "left_stick" else NO_RIGHT_STICK, his)
	for action: String in dev.binds:
		dev.binds[action] = dev.binds[action].filter(func(code: String) -> bool:
			return not (code.begins_with("stick:") and stick_off(dev, int(code.get_slice(":", 1)) / 2)))
	_fill(dev)
	if not was_off and stick_off(dev, axis):
		_before_off[field] = [dev, dev.binds.duplicate(true), before]


## Undoes _fill() for a stick that is on again: an action with nothing but its stand-in from `parts` returns it to the
## action that has it by default. The taunt's stand-in belongs to none: it goes once the taunt has its d-pad again. What an
## action had in `his` binds too, before the stick went off, is his own and stays.
## shortcut: after a restart `his` is empty, and his own trigger on Smash is taken for the stand-in; save what _fill() gave if that is reported.
static func _give_back(dev: Dictionary, parts: Dictionary, his: Dictionary) -> void:
	var given: Array = parts.keys().filter(func(action: String) -> bool:
		return dev.binds[action] == [parts[action]] and not parts[action] in his.get(action, []))
	for action: String in given:
		dev.binds[action] = []
	for action: String in given:
		var owner: Array = PAD_DEFAULT.keys().filter(func(a: String) -> bool: return parts[action] in PAD_DEFAULT[a])
		if not owner.is_empty():
			dev.binds[owner[0]].append(parts[action])
		elif dev.binds[action].is_empty():
			dev.binds[action] = [parts[action]]


static func _layout(like: Dictionary) -> Dictionary:
	var dev: Dictionary = defaults()[0].pad
	dev.left_stick = like.left_stick
	dev.right_stick = like.right_stick
	_fill(dev)
	return dev.binds


## A direction takes its d-pad button from whatever had it: nobody is left unable to move. The others take only an input
## that is free or that its action can spare.
static func _fill(dev: Dictionary) -> void:
	for row: Array in [[JOY_AXIS_LEFT_X, NO_LEFT_STICK], [JOY_AXIS_RIGHT_X, NO_RIGHT_STICK]]:
		for action: String in row[1]:
			var code: String = row[1][action]
			var had: String = action_of(dev, code)
			if stick_off(dev, row[0]) and dev.binds[action].is_empty() and (action in DIRECTIONS or had == "" or dev.binds[had].size() > 1):
				add(dev, action, code)


## The action of this device that holds `code`, or "".
static func action_of(dev: Dictionary, code: String) -> String:
	for action: String in dev.binds:
		if code in dev.binds[action]:
			return action
	return ""


## `action` gets just `code`. An action that held it swaps: it keeps its other codes and takes `action`'s old ones.
## Returns that action, or "".
static func assign(dev: Dictionary, action: String, code: String) -> String:
	var other: String = action_of(dev, code)
	var old: Array = dev.binds[action]
	dev.binds[action] = [code]
	if other == "" or other == action:
		return ""
	var kept: Array = dev.binds[other].filter(func(c: String) -> bool: return c != code)
	dev.binds[other] = kept + old.filter(func(c: String) -> bool: return not c in kept)
	return other


## `action` gets `code` beside its other inputs (decision 158); an action of this device that held it loses it. Returns
## that action, or "".
static func add(dev: Dictionary, action: String, code: String) -> String:
	var other: String = action_of(dev, code)
	if other == action:
		return ""
	if other != "":
		dev.binds[other].erase(code)
	dev.binds[action].append(code)
	return other


## The action keyboard `1 - player` has on `code`, or "": two players on one keyboard should not share a key.
static func other_keyboard(player: int, code: String) -> String:
	return action_of(device(1 - player, "keys"), code) if player < KEYBOARDS else ""


## Reset to defaults: both of this player's devices; his name's set, if he plays with one and not `seats_own`.
static func reset(player: int, seats_own := false) -> void:
	if not seats_own and not of_name(player).is_empty():
		named[PlayerNames.list[player]] = _fresh()
	else:
		players[player] = defaults()[player]


## F9 (MVP §2.5): every pad's tap jump on or off together, the opposite of player 1's. Saved. Returns the new setting.
static func flip_pad_tap_jump() -> bool:
	var on: bool = not players[0].pad.tap_jump
	for player in players:
		player.pad.tap_jump = on
	for own: Dictionary in named.values():
		own.pad.tap_jump = on
	save_file()
	return on


## The physical keycodes of `action` on both keyboards: the stage select's Attack (confirm) and Special (back) keys.
static func keys_of(action: String) -> Array[int]:
	var out: Array[int] = []
	for p in KEYBOARDS:
		for code: String in device(p, "keys").binds[action]:
			if code.begins_with("key:"):
				out.append(int(code.get_slice(":", 1)))
	return out


## The HUD's first hint line, from this player's keyboard (MVP §2.5), e.g. "Move A D   Jump W (tap: short hop)
## Attack LMB   Smash RMB + direction   Special E/MMB/K   Shield/dodge Space   Grab Q/I   Walk: hold Shift   Fast fall: tap S".
## `kind` "pad": his gamepad's buttons instead, the first of each action so the line fits: "Move left stick   Jump Top
## button (tap: short hop)   Attack Right button   Smash right stick   Special Bottom button   ...".
static func hint(player: int, kind := "keys") -> String:
	var dev: Dictionary = device(player, kind)
	if dev.is_empty():
		return ""
	var b: Dictionary = dev.binds
	var pad: bool = kind == "pad"
	var parts := PackedStringArray()
	if pad:
		parts.append("Move " + move_name(dev))
	for row: Array in [["Move %s", [] if pad else b.left + b.right, " "],
			["Jump %s (tap: short hop)", b.jump + (b.get("up", []) if dev.tap_jump else []), "/"],
			["Attack %s", b.attack, "/"], ["Smash %s + direction", b.smash, "/"], ["Special %s", b.special, "/"],
			["Shield/dodge %s", b.shield, "/"], ["Grab %s", b.grab, "/"],
			[("Walk" if dev.light_attack else "Tilt") + ": hold %s", b.get("mod", []), "/"], ["Fast fall: tap %s", b.get("down", []), "/"]]:
		var codes: Array = row[1]
		if pad and row[0].begins_with("Smash") and codes.is_empty() and dev.get("right_stick", "smash") == "smash":
			parts.append("Smash right stick")
		elif not codes.is_empty():
			parts.append(row[0] % codes_name(codes.slice(0, 1) if pad else codes, row[2], InputReader.seats[player] if pad else -1))
	return "   ".join(parts)
