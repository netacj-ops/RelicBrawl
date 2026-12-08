class_name TuningPanel
extends CanvasLayer
## The in-game tuning panel (MVP §8.8, §11 Track E): one slider per entry of content/tuning.json, in one
## foldable section per group. A change goes into the live Tuning at once; Save writes the values back into
## the file. Built in code, and mouse only: no control can take the keyboard focus, so game keys never move it.

signal value_changed(key: StringName, value: int)

const WIDTH := 300
const FONT_SIZE := 12


## One entry's numbers from the file, and its controls.
class Row:
	var key: StringName
	var unit: String
	var lo: int
	var hi: int
	var step: int
	var default_value: int
	var slider := HSlider.new()
	var shown := Label.new()
	var minus := Button.new()
	var plus := Button.new()
	var reset := Button.new()


var _tuning: Tuning
var _path := Tuning.PATH
var _rows := {}  # key -> Row, in file order
var _sections := VBoxContainer.new()  # one FoldableContainer per group
var _message := Label.new()
var _save := Button.new()
var _reset_all := Button.new()
var _reload := Button.new()
var _value := RegEx.create_from_string(r'"value"\s*:\s*([-+0-9.eE]+)')


func _init() -> void:
	visible = false  # F4 shows it (MVP §2.5)
	layer = 10  # above the HUD's layer, so the HUD never covers or catches the panel's clicks
	process_mode = Node.PROCESS_MODE_ALWAYS  # it works while the game is paused
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -WIDTH
	panel.theme = Theme.new()
	panel.theme.default_font_size = FONT_SIZE
	add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var bar := HBoxContainer.new()
	column.add_child(bar)
	for b: Array in [[_save, "Save", _save_file, "Write the values the game uses now into the file."],
			[_reset_all, "Reset all", _reset_every_value, "Every value back to its default. Save to keep it."],
			[_reload, "Reload", refresh, "Read the file's labels and ranges again. F5 also loads its values."]]:
		var button: Button = b[0]
		button.text = b[1]
		button.pressed.connect(b[2])
		button.tooltip_text = b[3]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.add_child(button)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_message)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_sections.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_sections)
	_say("")
	_no_focus(self)


## Shows `tuning`, with the labels, ranges and groups of the file at `path`.
func bind(tuning: Tuning, path: String = Tuning.PATH) -> void:
	_tuning = tuning
	_path = path
	refresh()


## Reads the file again and shows the tuning object's values. A missing or broken file shows what is wrong,
## and no rows.
func refresh() -> void:
	if _tuning == null:
		return
	var open := {}  # the groups the owner unfolded stay unfolded
	for section: FoldableContainer in _sections.get_children():
		if not section.folded:
			open[section.title] = true
		section.free()  # safe: refresh() never runs inside a signal of a row
	_rows.clear()
	var problems := PackedStringArray()
	var entries := _entries(problems)
	_say("" if problems.is_empty() else
		"No sliders until the tuning file is fixed. Then press Reload, or F5 in the game.\n" + "\n".join(problems))
	var boxes := {}  # group -> the box its rows go in
	for e: Dictionary in entries:
		var group: String = e["group"]
		if not boxes.has(group):
			var section := FoldableContainer.new()
			section.title = group
			section.folded = not open.has(group)
			boxes[group] = VBoxContainer.new()
			section.add_child(boxes[group])
			_sections.add_child(section)
		(boxes[group] as VBoxContainer).add_child(_row(e))
	_save.disabled = _rows.is_empty()
	_reset_all.disabled = _rows.is_empty()
	_no_focus(_sections)


## The file's entries; or none, with every problem in `problems`, naming the key and the field.
func _entries(problems: PackedStringArray) -> Array:
	problems.append_array(Tuning.from_file(_path).errors)  # the game's own loader checks key, value, min and max
	if not problems.is_empty():
		return []
	var json := JSON.new()
	json.parse(FileAccess.get_file_as_string(_path))
	var entries: Array = json.data["entries"]
	for e: Dictionary in entries:
		var problem := _panel_problem(e)
		if problem != "":
			problems.append("%s: %s" % [_path.get_file(), problem])
	return entries if problems.is_empty() else []


## What is wrong with the fields only the panel reads, or "".
static func _panel_problem(e: Dictionary) -> String:
	var key: String = e["key"]
	for field: String in ["label", "group", "unit", "default", "step"]:
		if not e.has(field):
			return "\"%s\" has no %s." % [key, field]
	for field: String in ["label", "group", "unit"]:
		if typeof(e[field]) != TYPE_STRING:
			return "\"%s\": %s must be text in quotes." % [key, field]
	for field: String in ["default", "step"]:
		if not _whole(e[field]):
			return "\"%s\": %s must be a whole number (it is %s)." % [key, field, str(e[field])]
	if int(e["step"]) < 1:
		return "\"%s\": step must be 1 or more (it is %d)." % [key, int(e["step"])]
	if int(e["default"]) < int(e["min"]) or int(e["default"]) > int(e["max"]):
		return "\"%s\": default is %d, outside its own range %d to %d." % [key, int(e["default"]), int(e["min"]),
			int(e["max"])]
	return ""


## JSON hands every number over as a float, also 150.
static func _whole(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or (typeof(v) == TYPE_FLOAT and v == int(v))


## One entry: its label and value, then "−", the slider, "+" and its reset button.
func _row(e: Dictionary) -> Control:
	var row := Row.new()
	row.key = StringName(e["key"])
	row.unit = e["unit"]
	row.lo = int(e["min"])
	row.hi = int(e["max"])
	row.step = int(e["step"])
	row.default_value = int(e["default"])
	_rows[row.key] = row
	var label := Label.new()
	label.text = e["label"]
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.slider.min_value = row.lo
	row.slider.max_value = row.hi
	row.slider.step = row.step
	row.slider.scrollable = false  # the mouse wheel scrolls the panel; it never changes a value by accident
	row.slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.slider.tooltip_text = "%s: %d to %d, in steps of %d" % [row.key, row.lo, row.hi, row.step]
	row.minus.text = "−"
	row.plus.text = "+"
	row.reset.text = "Reset"
	row.reset.tooltip_text = "Back to the default: " + _shown(row.default_value, row.unit)
	_show(row)
	row.slider.value_changed.connect(func(v: float) -> void: _change(row, roundi(v)))
	row.minus.pressed.connect(func() -> void: _change(row, _tuning.get_value(row.key) - row.step))
	row.plus.pressed.connect(func() -> void: _change(row, _tuning.get_value(row.key) + row.step))
	row.reset.pressed.connect(func() -> void: _change(row, row.default_value))
	var top := HBoxContainer.new()
	top.add_child(label)
	top.add_child(row.shown)
	var bottom := HBoxContainer.new()
	for c: Control in [row.minus, row.slider, row.plus, row.reset]:
		bottom.add_child(c)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.add_child(top)
	box.add_child(bottom)
	return box


## Every change goes through here: into the tuning at once, then onto the row, then the signal.
func _change(row: Row, value: int) -> void:
	var wanted := clampi(value, row.lo, row.hi)
	var before := _tuning.get_value(row.key)
	_tuning.set_value(row.key, wanted)
	var now := _tuning.get_value(row.key)
	_say("" if now == wanted else _tuning.errors[_tuning.errors.size() - 1])  # a refusal says why
	_show(row)
	if now != before:
		value_changed.emit(row.key, now)


func _show(row: Row) -> void:
	var value := _tuning.get_value(row.key)
	row.slider.set_value_no_signal(value)
	row.shown.text = _shown(value, row.unit)


## The value in the owner's terms (MVP §11 Track E).
static func _shown(value: int, unit: String) -> String:
	match unit:
		"subpx":
			return "%.2f px/frame (%d)" % [value / 256.0, value]
		"x1000":
			return String.num(value / 1000.0, 3)
		"hp":
			return String.num(value / 1000.0, 3) + " HP"
		"x100":
			return String.num(value / 100.0, 2)
		"frames":
			return "%d frame%s" % [value, "" if value == 1 else "s"]
		"px":
			return "%d px" % value
		"percent":
			return "%d %%" % value
		"stick":
			return "%d of 127" % value
	return str(value)


func _reset_every_value() -> void:
	for row: Row in _rows.values():
		_change(row, row.default_value)


## Writes the values the game uses now into the file. Only the number after each "value" changes, so every
## other field, the order and the layout stay as they are. A file with problems is never written over.
func _save_file() -> void:
	var problems := PackedStringArray()
	var values := PackedStringArray()
	for e: Dictionary in _entries(problems):
		values.append(str(_tuning.get_value(StringName(e["key"]))))
	if not problems.is_empty():
		_say("Not saved: the file has problems.\n" + "\n".join(problems))
		return
	var text := _with_values(FileAccess.get_file_as_string(_path), values)
	if text == "":
		_say("Not saved: %s has a \"value\" that is not one of its entries'." % _path.get_file())
		return
	var file := FileAccess.open(_path, FileAccess.WRITE)
	if file == null:
		_say("Not saved: %s cannot be written (%s)." % [_path, error_string(FileAccess.get_open_error())])
		return
	file.store_string(text)
	file.close()
	_say("Saved to %s." % _path.get_file())


## `text` with the number after each "value" key replaced by `values`, in order; "" when there are not
## exactly as many "value" keys as values.
func _with_values(text: String, values: PackedStringArray) -> String:
	var found := _value.search_all(text)
	if found.size() != values.size():
		return ""
	var parts := PackedStringArray()
	var at := 0
	for i in found.size():
		parts.append(text.substr(at, found[i].get_start(1) - at))
		parts.append(values[i])
		at = found[i].get_end(1)
	parts.append(text.substr(at))
	return "".join(parts)


func _say(text: String) -> void:
	_message.text = text
	_message.visible = text != ""


## Mouse only (MVP §11 Track E): no control can take the keyboard focus, so a game key never reaches the panel.
static func _no_focus(node: Node) -> void:
	if node is Control:
		(node as Control).focus_mode = Control.FOCUS_NONE
	for child in node.get_children(true):
		_no_focus(child)
