class_name SoundTest
extends CanvasLayer
## The sound test: every piece of art/music/adaptive.json at the fight's three rows, and every effect of view/sfx.gd,
## each a plain button. Enter (or the pad's right button) plays the focused one; Esc, the pad's Back or its bottom
## button stop the music and go back. The Music and Effects sliders are the pause panel's (PausePanel.add_sound()),
## saved at once. Opened from the Archive (view/archive_screen.gd).

signal back

const ROWS := {"Calm": "fight_start", "Close": "close", "Last stock": "last_stock"}  # what a row is called here -> the table's
const COLUMNS := 2  # the effects' names side by side: three run off the 960 px screen
const NAME_WIDTH := 200  # every piece's name: the rows' buttons line up, so Right goes on to the effects
const HEIGHT := 284  # both lists scroll under it
const KEYS_HINT := "Arrows: pick      Enter: play      Esc: stop and back"
const PAD_HINT := "D-pad: pick      Right button: play      Bottom button: stop and back"

var sound := Sfx.new()  # its own voices, on the SFX bus as the fight's
var playing := ""  # "piece/row" of the music held, or "" (tests)
var last := ""  # the last effect played (tests)
var _first: Button = null


func _init() -> void:
	add_child(sound)
	var box: VBoxContainer = Menu.panel(self, "Sound test", true)
	var sides := HBoxContainer.new()
	sides.add_theme_constant_override("separation", 48)
	box.add_child(sides)
	box.position.x = MapScreen.LABEL_X
	var music := VBoxContainer.new()
	music.add_theme_constant_override("separation", 6)
	var ends: Array[Button] = []  # each line's last button
	_scroll(sides, "Music").add_child(music)
	for id: String in pieces():
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 24)
		var title := CloseView.Small.new(id.capitalize(), Tempest.CREAM, Vector2.ZERO)
		title.custom_minimum_size = Vector2(NAME_WIDTH, 16)
		title.add_theme_font_size_override("font_size", 8)  # its hidden words' height
		title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(title)
		for row: String in ROWS:
			var b: Button = Menu.add_word(line, row, play_music.bind(id, ROWS[row]))
			if _first == null:
				_first = b
		music.add_child(line)
		ends.append(line.get_child(-1))
	ends.append(Menu.add_word(music, "Stop the music", stop))
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 6)
	_scroll(sides, "Effects").add_child(grid)
	for slot: String in Sfx.SLOTS:
		Menu.add_word(grid, slot.replace("_", " "), play_effect.bind(slot))
	for b in ends:  # said, not found: a line scrolled down lies beside the sliders
		b.focus_neighbor_right = b.get_path_to(grid.get_child(0))
	var end := HBoxContainer.new()
	end.add_theme_constant_override("separation", 28)
	box.add_child(end)
	var leave: Button = Menu.add_word(end, "Back", _leave)
	var foot: Array = [leave] + PausePanel.add_sound(end, func(place: float, bus: String) -> void: Music.set_volume(bus, place), 110)
	foot.append(end.get_child(-1))  # full screen
	for k in foot.size() - 1:  # down goes along the foot: left and right turn a slider
		foot[k].focus_neighbor_bottom = foot[k].get_path_to(foot[k + 1])
	add_child(Menu.HintBar.new(KEYS_HINT, PAD_HINT))
	if _first == null:
		_first = leave
	_first.grab_focus.call_deferred()


## A list under its name that scrolls down with the focus; two small arrows say where there is more.
static func _scroll(parent: Node, name: String) -> ScrollContainer:
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 6)
	parent.add_child(side)
	var head := Control.new()
	head.custom_minimum_size = Vector2(0, 34)
	head.add_child(CloseView.word(name.to_upper(), 24, "metal", 0.0, 26.0))
	side.add_child(head)
	var s := ScrollContainer.new()
	s.custom_minimum_size = Vector2(0, HEIGHT)
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	s.follow_focus = true
	side.add_child(s)
	var more := Control.new()
	more.custom_minimum_size = Vector2(0, 14)
	side.add_child(more)
	var bar: VScrollBar = s.get_v_scroll_bar()
	bar.value_changed.connect(more.queue_redraw.unbind(1))
	bar.changed.connect(more.queue_redraw)
	more.draw.connect(func() -> void:
		if bar.value + bar.page < bar.max_value - 1.0:
			PixelLetters.say(more, 0.0, 7.0, "↓", Tempest.PLAQUE_INK)
		if bar.value > 1.0:
			PixelLetters.say(more, 18.0, 7.0, "↑", Tempest.PLAQUE_INK))
	return s


## The pieces of the music table, in its order.
static func pieces() -> PackedStringArray:
	var t: Variant = JSON.parse_string(FileAccess.get_file_as_string(Music.TABLE))
	return PackedStringArray((t as Dictionary).get("pieces", {}).keys()) if t is Dictionary else PackedStringArray()


func play_music(id: String, row: String) -> void:
	playing = "%s/%s" % [id, row]
	Music.player().hold(id, row)


func play_effect(slot: String) -> void:
	last = slot
	sound.play(slot, -1, -1, 0.0)


## The music back to the screen's own row.
func stop() -> void:
	playing = ""
	Music.player().release()


func _leave() -> void:
	stop()
	back.emit()


func _exit_tree() -> void:
	if playing != "":  # closed some other way: the held piece must not play on
		stop()


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	var key := event as InputEventKey
	var button := event as InputEventJoypadButton
	if (key != null and key.physical_keycode == KEY_ESCAPE) or (button != null and button.button_index in [JOY_BUTTON_BACK, JOY_BUTTON_A]):
		get_viewport().set_input_as_handled()  # the bottom button is ui_accept too: it must not press the focused button
		if event.is_pressed() and not event.is_echo():
			Tempest.Sound.play("back")
			_leave()
		return
	if Menu.refocus(event, get_viewport(), _first):
		return
	Menu.wasd(event, get_viewport())
	Menu.pad_confirm(event, get_viewport())
