class_name Rumble
extends RefCounted
## Controller rumble: a blow taken, a blow landed, a lost stock and a broken shield are felt in the hand of whoever
## plays that fighter on a gamepad. From the step's events (view/main.gd), as the sounds are: online a hit that a
## rollback takes back has still been felt. One switch, on the controls screen, saved in a file of its own.
## shortcut: a browser's gamepads may not rumble at all (Godot's web build decides); nothing here depends on it.

const VERSION := 1

static var path: String = "" if DisplayServer.get_name() == "headless" or OS.has_feature("movie") else "user://rumble.json"  # "": nothing read or kept; tests point it elsewhere
static var on := true
static var _loaded := false


## What an event is worth to the fighter who takes it (`taken`) or deals it: [weak motor 0-1, strong motor 0-1,
## seconds], or empty for nothing. The strong motor is the blow's knockback; the one who lands it feels a light tick.
static func strength(e: Dictionary, taken: bool) -> PackedFloat32Array:
	match String(e.get("type", "")):
		"hit", "throw":
			var kb: float = float(e.get("kb", 0))
			if not taken:
				return PackedFloat32Array([clampf(kb / 300.0, 0.1, 0.5), 0.0, 0.08])
			return PackedFloat32Array([0.3, clampf(kb / 180.0, 0.15, 1.0), clampf(0.1 + kb / 800.0, 0.1, 0.3)])
		"ko":
			return PackedFloat32Array([1.0, 1.0, 0.4]) if taken else PackedFloat32Array([0.5, 0.0, 0.15])
		"shield_break":
			return PackedFloat32Array([0.6, 0.6, 0.25]) if taken else PackedFloat32Array()
	return PackedFloat32Array()


## This step's events: `pads` gives the gamepad devices of whoever plays fighter i himself (none for a CPU).
static func _t_heard(events: Array[Dictionary], pads: Callable) -> void:
	load_file()
	if not on and Bindings.named.is_empty():  # a name may have his own switch: view/main.gd _pads_of
		return
	for e in events:
		for taken: bool in [true, false]:
			var who: int = int(e.get("target", e.get("player", -1))) if taken else Sim.striker(e)
			var s: PackedFloat32Array = strength(e, taken)
			if who < 0 or s.is_empty():
				continue
			for device: int in pads.call(who):
				Input.start_joy_vibration(device, s[0], s[1], s[2])


## The pause, a menu: nothing goes on shaking.
static func stop() -> void:
	for device in Input.get_connected_joypads():
		Input.stop_joy_vibration(device)


static func load_file() -> void:
	if _loaded:
		return
	_loaded = true
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if data is Dictionary and data.get("on") is bool:
		on = data.on


static func set_on(value: bool) -> void:
	_loaded = true
	on = value
	if not on and Bindings.named.is_empty():  # a name may have his own switch: view/main.gd _pads_of
		stop()
	if path == "":
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"version": VERSION, "on": on}))


## The controls screen's switch, a toggle plaque like its others.
static func toggle() -> Button:
	load_file()
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = on
	b.text = "Rumble: " + ("on" if on else "off")
	b.toggled.connect(func(value: bool) -> void:
		set_on(value)
		b.text = "Rumble: " + ("on" if value else "off"))
	return b


static func heard(events: Array[Dictionary], pads: Callable) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_heard(events, pads)
	preload("res://view/_probe.gd").add("rumble.heard", Time.get_ticks_usec() - _t0)
