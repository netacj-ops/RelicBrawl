extends GutTest
## The tuning panel (MVP §8.8, §11 Track E), on a tuning file this test writes itself, so neither
## content/tuning.json nor the owner's tweaks can break it.

const GROUPS := ["Ground", "Air", "Shield"]  # they take turns, so a group's rows are not next to each other
const UNITS := {&"walk_speed": "subpx", &"launch_speed": "x1000", &"shield_max": "hp", &"di_max": "x100",
	&"jumpsquat_frames": "frames", &"launch_rate": "percent", &"blast_right": "px", &"teeter_stick": "stick"}

var path := "user://test_tuning_panel_%d.json" % OS.get_process_id()
var defaults := Tuning.new()


func after_each() -> void:
	DirAccess.remove_absolute(path)


## A tuning file laid out as MVP §3.3's example, one entry a line, with `changed` swapped in for some values.
## Each entry also carries a field the panel does not know, and the note holds a "value" that is not one.
func _text(changed := {}) -> String:
	var lines := PackedStringArray()
	for i in Tuning.KEYS.size():
		var key := Tuning.KEYS[i]
		var v := defaults.get_value(key)
		lines.append(('    {"key": "%s", "value": %d, "default": %d, "min": %d, "max": %d, "step": %d, "unit": "%s", '
			+ '"group": "%s", "label": "%s label", "_mine": [1, 2]}') % [key, changed.get(key, v), v, v - 1000,
			v + 1000, 8 if key == &"walk_speed" else 1, UNITS.get(key, "count"), GROUPS[i % 3], key])
	return '{\n  "version": 1,\n  "_note": "Not a value: \\"value\\": 5.",\n  "entries": [\n%s\n  ]\n}\n' % [
		",\n".join(lines)]


func _write(text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _read() -> String:
	return FileAccess.get_file_as_string(path)


func _panel(t: Tuning) -> TuningPanel:
	_write(_text())
	var panel := TuningPanel.new()
	add_child_autofree(panel)
	panel.bind(t, path)
	return panel


func _controls(node: Node) -> Array[Control]:
	var found: Array[Control] = []
	if node is Control:
		found.append(node)
	for child in node.get_children(true):
		found.append_array(_controls(child))
	return found


func test_bind_builds_one_row_per_entry_in_foldable_groups() -> void:
	var t := Tuning.new()
	var panel := _panel(t)
	assert_false(panel.visible, "hidden until F4")
	var keys: Array[StringName] = []
	keys.assign(panel._rows.keys())
	assert_eq(keys, Tuning.KEYS, "one row per entry, in file order")
	var sections := panel._sections.get_children()
	assert_eq(sections.map(func(s: FoldableContainer) -> String: return s.title), GROUPS, "one section per group")
	assert_eq(sections.map(func(s: FoldableContainer) -> int: return s.get_child(0).get_child_count()), [36, 36, 35])
	assert_eq(sections.map(func(s: FoldableContainer) -> bool: return s.folded), [true, true, true])
	for key in Tuning.KEYS:
		var row: TuningPanel.Row = panel._rows[key]
		var v := defaults.get_value(key)
		assert_eq([row.slider.min_value, row.slider.max_value, row.slider.step, row.slider.value],
			[v - 1000.0, v + 1000.0, 8.0 if key == &"walk_speed" else 1.0, float(v)], String(key))
		assert_eq(row.shown.text, TuningPanel._shown(v, UNITS.get(key, "count")), String(key))


func test_values_show_in_the_owners_terms() -> void:
	assert_eq(TuningPanel._shown(256, "subpx"), "1.00 px/frame (256)", "sub-pixels, also as px a frame")
	assert_eq(TuningPanel._shown(1354, "subpx"), "5.29 px/frame (1354)")
	assert_eq(TuningPanel._shown(16067, "x1000"), "16.067")
	assert_eq(TuningPanel._shown(50000, "hp"), "50.0 HP")
	assert_eq(TuningPanel._shown(150, "hp"), "0.15 HP")
	assert_eq(TuningPanel._shown(974, "x100"), "9.74")
	assert_eq(TuningPanel._shown(3, "frames"), "3 frames")
	assert_eq(TuningPanel._shown(1, "frames"), "1 frame")
	assert_eq(TuningPanel._shown(100, "percent"), "100 %")
	assert_eq(TuningPanel._shown(-60, "px"), "-60 px")
	assert_eq(TuningPanel._shown(95, "stick"), "95 of 127")
	assert_eq(TuningPanel._shown(3, "count"), "3")


func test_a_change_sets_the_tuning_at_once_and_emits_value_changed() -> void:
	var t := Tuning.new()
	var panel := _panel(t)
	watch_signals(panel)
	var gravity: TuningPanel.Row = panel._rows[&"gravity"]
	gravity.slider.value = 23
	assert_eq(t.gravity, 23, "the slider")
	assert_signal_emitted_with_parameters(panel, "value_changed", [&"gravity", 23])
	assert_eq(gravity.shown.text, "23")
	var walk: TuningPanel.Row = panel._rows[&"walk_speed"]
	walk.plus.pressed.emit()
	assert_eq(t.walk_speed, defaults.walk_speed + 8, "+ adds a step")
	assert_signal_emitted_with_parameters(panel, "value_changed", [&"walk_speed", defaults.walk_speed + 8])
	walk.minus.pressed.emit()
	walk.minus.pressed.emit()
	assert_eq(t.walk_speed, defaults.walk_speed - 8, "− takes a step off")
	gravity.reset.pressed.emit()
	assert_eq(t.gravity, defaults.gravity, "reset gives the file's default")
	assert_eq(gravity.slider.value, float(defaults.gravity), "and the slider follows")
	assert_signal_emit_count(panel, "value_changed", 5)
	gravity.reset.pressed.emit()
	gravity.slider.value = defaults.gravity + 1000
	gravity.plus.pressed.emit()
	assert_eq(t.gravity, defaults.gravity + 1000, "+ stops at the file's max")
	assert_signal_emit_count(panel, "value_changed", 6, "no change, no signal")
	var weight: TuningPanel.Row = panel._rows[&"weight"]
	weight.slider.value = 0
	assert_eq(t.weight, defaults.weight, "a weight of 0 would break the sim, so the tuning refuses it")
	assert_eq(weight.slider.value, float(defaults.weight), "the slider goes back")
	assert_string_contains(panel._message.text, "weight")
	assert_signal_emit_count(panel, "value_changed", 6)


func test_refresh_shows_the_tuning_objects_values_and_keeps_open_groups() -> void:
	var t := Tuning.new()
	var panel := _panel(t)
	watch_signals(panel)
	(panel._sections.get_child(1) as FoldableContainer).folded = false
	t.set_value(&"gravity", 60)  # as F5's load_file() does
	panel.refresh()
	assert_eq(panel._rows.size(), Tuning.KEYS.size())
	var gravity: TuningPanel.Row = panel._rows[&"gravity"]
	assert_eq([gravity.shown.text, gravity.slider.value], ["60", 60.0])
	assert_eq(panel._sections.get_children().map(func(s: FoldableContainer) -> bool: return s.folded),
		[true, false, true], "an unfolded group stays unfolded")
	assert_signal_not_emitted(panel, "value_changed", "showing changes nothing")


func test_save_writes_only_the_values_and_keeps_everything_else() -> void:
	var t := Tuning.new()
	var panel := _panel(t)
	(panel._rows[&"gravity"] as TuningPanel.Row).slider.value = 23
	(panel._rows[&"walk_speed"] as TuningPanel.Row).plus.pressed.emit()
	panel._save.pressed.emit()
	assert_eq(_read(), _text({&"gravity": 23, &"walk_speed": defaults.walk_speed + 8}),
		"only the two numbers changed: every other field, the order and the layout are kept")
	var back := Tuning.from_file(path)
	assert_eq(back.errors.size(), 0, ", ".join(back.errors))
	assert_eq([back.gravity, back.walk_speed], [23, defaults.walk_speed + 8], "the game loads what was saved")
	assert_string_contains(panel._message.text, "Saved")
	_write("{ broken")
	panel._save.pressed.emit()
	assert_eq(_read(), "{ broken", "a broken file is never written over")
	assert_string_contains(panel._message.text, "Not saved")


func test_reset_all_puts_every_value_back_to_its_default() -> void:
	var t := Tuning.new()
	t.set_value(&"gravity", 60)
	t.set_value(&"lives", 5)
	var panel := _panel(t)
	watch_signals(panel)
	panel._reset_all.pressed.emit()
	for key in Tuning.KEYS:
		assert_eq(t.get_value(key), defaults.get_value(key), String(key))
	assert_signal_emit_count(panel, "value_changed", 2, "a signal for each value that changed")


func test_a_broken_file_shows_the_error_and_no_rows() -> void:
	var t := Tuning.new()
	var panel := _panel(t)
	var good := _text()
	var gravity := '"key": "gravity", "value": %d,' % defaults.gravity
	var cases := [
		[good.replace(gravity, '"key": "gravity", "value": 12.5,'), "whole number"],
		["{ broken", ", line "],
		[good.replace('"step": 8', '"step": 0'), "step must be 1 or more"],
		[good.replace('"label": "lives label", ', ""), "\"lives\" has no label"],
		["", "was not found"],
	]
	for c: Array in cases:
		if c[0] == "":
			DirAccess.remove_absolute(path)
		else:
			_write(c[0])
		panel.refresh()
		assert_eq([panel._rows.size(), panel._sections.get_child_count()], [0, 0], "no rows: " + c[1])
		assert_string_contains(panel._message.text, c[1])
		assert_true(panel._message.visible and panel._save.disabled and panel._reset_all.disabled, c[1])
	_write(good)
	panel._reload.pressed.emit()
	assert_eq(panel._rows.size(), Tuning.KEYS.size(), "Reload brings the rows back once the file is fixed")
	assert_false(panel._message.visible or panel._save.disabled)


func test_every_control_is_mouse_only() -> void:
	var panel := _panel(Tuning.new())
	var controls := _controls(panel)
	assert_gt(controls.size(), 5 * Tuning.KEYS.size(), "the rows are there")
	var focusable := controls.filter(func(c: Control) -> bool: return c.focus_mode != Control.FOCUS_NONE)
	assert_eq(focusable.size(), 0, "no control can take the keyboard: %s" % str(focusable.slice(0, 3)))
