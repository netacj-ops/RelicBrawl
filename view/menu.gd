class_name Menu
extends CanvasLayer
## The first screen: Local play, Online, Blood Oath, Conquest, Training and Profile as large words, How to play, Controls and sound, Credits, Archive
## and Quit in a quiet row at the foot (view/menu_scene.gd draws them and what stands beside them). Online opens in the same
## place: Host, Join and the friend's code (docs/net/DESIGN.md). Conquest and Archive are two plain lists that open over it.
## Every line is a real button that does not draw itself. Keyboard, mouse or gamepad: the pad's right face button confirms
## (Ultimate's A), on its press, like the stage select; the bottom one, Esc and the pad's Back go back, here to the title.
## Its helpers below also build the pause panel and the controls screen.
## Every other menu has one back (Esc, a pad's bottom button: is_back()) and a hint bar along its foot (HintBar); Quit on
## desktop only, as a browser tab cannot close itself (decision 152).

signal local
signal host
signal join(code: String)
signal controls
signal back
signal training  # view/training.gd
signal how  # view/moves_screen.gd: how to play, and every fighter's moves
signal credits  # view/credits_screen.gd
const PITCH := 54.0  # from one large word to the next: more air between them than they are high
const CARD_AT := Vector2(700, 26)
signal oath(hosting: bool)  # a line-up match (RulesScreen.LINEUP_NAME): at this computer, or in a room he hosts
signal invite(id: int)  # a friend is called into a new room (view/friends_screen.gd)
signal random  # online: anybody who looks too
signal solo  # Conquest was started on its page (view/solo_screen.gd)

const HINT_BAR := true  # decision 152's hint bar on every menu (false: none)

static var seat := Callable()  # view/main.gd's _pad_join(device): a pad's first press seats it before it changes a screen (take())
static var web := OS.has_feature("web")  # no Quit in a browser; tests flip it
static var online := WebRtcTransport.works()  # no WebRTC (desktop): Host and Join greyed out at once; tests flip it
const FOOT := 36.0  # px at the screen's foot kept for the hint line (HintBar)
const LINE := 47.0  # from one of the first list's lines to the next
const NO_ONLINE := "Online play: browser version only"

const NOTES := {"Local play": "Up to 8 fighters, one screen", "Conquest": "Beat every fighter, one by one", "Squire Conquest": "Your Squire's place among everybody's",
	"Training": "Try any move, in your own time",
	"How to play": "The rules, and every move", RulesScreen.LINEUP_NAME: "Each brings several fighters, one after the other", "On this screen": "Everybody at this computer",
	"Online": "Play somebody far away", "Random match": "Anyone else looking for a fight: 3 lives, 1 on 1", "Host": "Get a code and send it to a friend",
	"Join": "Type the code your friend sent", "Friends": "Who is there, and call them to a fight", "Controls and sound": "Buttons, rumble, music, full screen", "Credits": "The people behind the game",
	"Profile": "Your card, titles and colours", "Archive": "Your fights, records and feats", "Quit": "Close the game"}

static var last_code := ""  # the last code joined with: back on the menu (refused, dropped) it is in the field again
static var left := ""  # the line it was last left by: it opens on it again
var scene := MenuScene.new()
var _rest := Vector2.INF  # where the mouse was first heard on this menu, and whether it has moved since
var _awake := false
var _main := Control.new()  # the first list, and what Online opens in its place
var _net := Control.new()
var _code := LineEdit.new()
var _why := Label.new()  # what is wrong with a refused code: carried here, drawn by the scene
var _first: Button = null
var _online: Button = null
var _oath: Button = null
var _card: PlayerCard = null  # his own, in the upper corner
var _sworn := false  # Online's list is open as the line-up match's: with a line for this computer, and only Host and Join
var _here: Button = null  # that line
var _others: Array[Button] = []  # the lines it has not


func _init() -> void:
	layer = 10
	add_child(scene)
	for box: Control in [_main, _net]:
		box.size = StageView.SCREEN
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(box)
	_net.hide()
	_first = _word(_main, "Local play", 150, local.emit, LINE)
	_online = _word(_main, "Online", 197, func() -> void: _show_net(true), LINE)
	_oath = _word(_main, RulesScreen.LINEUP_NAME, 244, func() -> void: _show_net(true, true), LINE)
	_word(_main, "Conquest", 291, func() -> void:
		var list := SoloScreen.new()
		list.play.connect(solo.emit)
		over(self, list), LINE)
	_word(_main, "Squire Conquest", 338, func() -> void:
		var page := ClimbScreen.new()
		page.play.connect(solo.emit)
		over(self, page), LINE)
	_word(_main, "Training", 385, training.emit, LINE)
	_word(_main, "Profile", 432, _profile, LINE)
	_news()
	_quiet("How to play", how.emit)
	_quiet("Controls and sound", controls.emit)  # the volumes and full screen are on that screen too
	if CreditsScreen.SHOWN:
		_quiet("Credits", credits.emit)
	_quiet("Archive", func() -> void: over(self, ArchiveScreen.new()))
	if not web:
		_quiet("Quit", func() -> void: get_tree().quit())
	_here = _word(_net, "On this screen", 150, func() -> void:
		left = RulesScreen.LINEUP_NAME
		oath.emit(false))
	_here.hide()
	var anybody: Button = _word(_net, "Random match", 150, func() -> void:
		if RandomMatch.closed:
			_wrong(RandomMatch.CLOSED)
		else:
			random.emit())
	var hosting: Button = _word(_net, "Host", 210, func() -> void:
		if _sworn:
			left = RulesScreen.LINEUP_NAME
			oath.emit(true)
		else:
			host.emit())
	var joining: Button = _word(_net, "Join", 264, func() -> void:
		if _code.text == "" and on_pad:
			over(self, Letters.new(_code))
		else:
			join_code(_code.text))
	var friends: Button = _word(_net, "Friends", 420, func() -> void:
		var list := FriendsScreen.new()
		list.invite.connect(invite.emit)
		over(self, list))
	_code.placeholder_text = "Friend's code"
	_code.text = last_code  # shown only, never joined by itself: a refused code would be refused again, with no way out
	_code.position = Vector2(MenuScene.X, 316)
	_code.size = Vector2(230, 40)
	for look: StringName in [&"normal", &"focus", &"read_only"]:  # free letters: the scene draws the line under them
		_code.add_theme_stylebox_override(look, StyleBoxEmpty.new())
	_code.add_theme_font_override("font", Tempest.crisp())
	_code.add_theme_font_size_override("font_size", 28)
	_code.add_theme_color_override("font_color", Tempest.CREAM)
	_code.add_theme_color_override("caret_color", Tempest.PLAQUE_INK)
	_code.add_theme_color_override("font_placeholder_color", Color.TRANSPARENT)  # its name stands over it
	_code.text_submitted.connect(join_code)
	_code.text_changed.connect(func(_now: String) -> void: _wrong(""))
	_code.focus_entered.connect(func() -> void: _choose(null, "Join"))
	_net.add_child(_code)
	_net.move_child(friends, -1)
	_others = [anybody, friends]
	scene.code = _code
	_why.self_modulate.a = 0.0
	_why.hide()
	add_child(_why)
	if not online:  # play audit 15: said here, not after the fighter and stage selects
		_wrong(NO_ONLINE)
		for b: BaseButton in [_online, anybody, hosting, joining, friends]:
			b.disabled = true
			b.focus_mode = Control.FOCUS_NONE
		_code.editable = false
		_code.focus_mode = Control.FOCUS_NONE
	var out := Control.new()  # the foot's last hint, for the mouse and a finger
	out.position = Vector2(790, 496)
	out.size = Vector2(170, 44)
	out.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	out.gui_input.connect(func(event: InputEvent) -> void:
		var hit := event as InputEventMouseButton
		if hit != null and hit.pressed and hit.button_index == MOUSE_BUTTON_LEFT:
			_go_back())
	add_child(out)
	_first.grab_focus.call_deferred()


func _ready() -> void:
	var lines := []
	for b: Button in _main.get_children():
		if not b.disabled and (not b in scene.quiet or b == scene.quiet[0]):
			lines.append(b)
	_ring(lines)
	_ring(_net_lines())
	for i in scene.quiet.size():
		var b: Button = scene.quiet[i]
		b.focus_neighbor_top = b.get_path_to(lines[-2])
		b.focus_neighbor_bottom = b.get_path_to(lines[0])
		b.focus_neighbor_left = b.get_path_to(scene.quiet[i - 1])
		b.focus_neighbor_right = b.get_path_to(scene.quiet[(i + 1) % scene.quiet.size()])


## The lines of Online's list as it is open now.
func _net_lines() -> Array:
	return _net.get_children().filter(func(c: Control) -> bool: return c.visible and c.focus_mode != Control.FOCUS_NONE)


## Up and down go round and round through `list`.
static func _ring(list: Array) -> void:
	for i in list.size():
		var c: Control = list[i]
		c.focus_neighbor_top = c.get_path_to(list[i - 1])
		c.focus_neighbor_bottom = c.get_path_to(list[(i + 1) % list.size()])
		c.focus_neighbor_left = ^"."
		c.focus_neighbor_right = ^"."


## A line of the menu: a button that does not draw itself. The mouse moving over it chooses it, as the arrows do.
func _line(on: Control, text: String, where: Rect2, pressed: Callable) -> Button:
	var b: Button = add_button(on, text, func() -> void:
		left = text
		pressed.call())
	b.self_modulate.a = 0.0
	b.set_meta(CloseView.OWN_LIGHT, true)
	b.clip_text = true
	b.add_theme_font_size_override("font_size", 8)  # never taller than its line
	b.position = where.position
	b.size = where.size
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.focus_entered.connect(_choose.bind(b, text))
	b.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion and _moved(event.global_position) and not b.disabled and not b.has_focus():
			b.grab_focus())
	return b


## The mouse chooses only once it has moved on this menu: where it lay as the title was clicked away, it lies over a line.
func _moved(now: Vector2) -> bool:
	if is_inside_tree() and get_tree().has_group(&"cover"):
		return false
	if _rest == Vector2.INF:
		_rest = now
	_awake = _awake or now.distance_to(_rest) > 4.0
	return _awake


## The title is over it again.
func rest() -> void:
	_rest = Vector2.INF
	_awake = false
	scene.rest()


func _profile() -> void:
	var page := ProfileScreen.new()
	page.invite.connect(invite.emit)
	page.spar.connect(solo.emit)
	over(self, page)
	page.back.connect(_news)


## Titles and cards won since he last looked through them, beside Profile; his card, a click on which opens the page too.
func _news() -> void:
	if _card != null:
		_card.queue_free()
	_card = PlayerCard.put(self, Profile.card(Profile.name_of(), Ladder.roster()[0]), PlayerNames.shown(0), CARD_AT, Color.TRANSPARENT, PlayerCard.MIDDLE)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_card.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_profile())
	scene.news = Profile.news("title").size() + Profile.news("card").size()


func _word(on: Control, text: String, base: float, pressed: Callable, tall := PITCH) -> Button:
	var b: Button = _line(on, text, Rect2(0, base + 13.0 - tall, 430, tall), pressed)
	scene.add_word(b, base)
	return b


func _quiet(text: String, pressed: Callable) -> void:
	var x: float = scene.quiet[-1].position.x + scene.quiet[-1].size.x if not scene.quiet.is_empty() else MenuScene.X - 13.0
	scene.quiet.append(_line(_main, text, Rect2(x, 494, MapScreen._width(text) + 26.0, 46), pressed))


func _choose(b: Button, text: String) -> void:
	scene.note = RandomMatch.CLOSED if text == "Random match" and RandomMatch.closed else NOTES[text]
	scene.choose(b, text)


## Starts on the line named `text`: back from the screen it opened.
func at(text: String) -> void:
	for b: Button in find_children("*", "Button", true, false):
		if b.text == text and not b.disabled:
			if b.get_parent() == _net:
				_show_net(true)
			b.grab_focus.call_deferred()


## Online's own list in the first one's place (`sworn`: see _sworn), or the first one again.
func _show_net(on: bool, sworn := false) -> void:
	var from: Button = _oath if _sworn else _online
	_sworn = on and sworn
	_here.visible = _sworn
	for b in _others:
		b.visible = not _sworn
	scene.apart = _sworn
	_net.visible = on
	_main.visible = not on
	scene.back_word = "Back" if on else "Title"
	_wrong("" if online else NO_ONLINE)
	_ring(_net_lines())
	_first = _net_lines()[0] if on else _main.get_child(0)
	(_first if on else from).grab_focus()


## `text`: what is wrong with the code, or with online here; "": nothing.
func _wrong(text: String) -> void:
	_why.visible = text != ""
	_why.text = text
	scene.offline = "Browser version only" if text == NO_ONLINE else ""
	# the pixel letters have no quotes and not every sign: there it says only what may be in a code
	scene.error = "" if text == NO_ONLINE else text.get_slice(", no ", 0)


func _go_back() -> void:
	Tempest.Sound.play("back")
	if _net.visible:
		_show_net(false)
	else:
		back.emit()


func _input(event: InputEvent) -> void:
	saw(event)
	var pad := event as InputEventJoypadButton
	if is_back(event) or (pad != null and pad.pressed and pad.button_index == JOY_BUTTON_BACK):
		get_viewport().set_input_as_handled()
		_go_back()
		return
	if pad != null and pad.button_index == JOY_BUTTON_A:  # its release: ui_accept too, so never the engine's
		get_viewport().set_input_as_handled()
		return
	if refocus(event, get_viewport(), _first):
		return
	if pad != null and not pad.pressed and pad.button_index == JOY_BUTTON_B and _code.has_focus():
		get_viewport().set_input_as_handled()
		over(self, Letters.new(_code))  # a pad has no keys to type the code with
		return
	wasd(event, get_viewport())
	pad_confirm(event, get_viewport())


## A move, confirm or pad press with no button focused (a click on the backdrop drops it): `first` again, F11 untouched.
## True when the press was used up so.
static func refocus(event: InputEvent, view: Viewport, first: Button) -> bool:
	var pad := event as InputEventJoypadButton
	var nav := pad != null and pad.pressed
	for action: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_accept", &"ui_focus_next"]:
		nav = nav or event.is_action_pressed(action)
	if not nav or first == null or view.gui_get_focus_owner() != null:
		return false
	view.set_input_as_handled()
	first.grab_focus()
	return true


## A screen on layer 10 with free words under a title, at the plain screens' places (view/map_screen.gd): the letters for a pad,
## the replay's panel, the training options, the sound test. `art`: the storm behind it; else the fight shows through a veil.
static func panel(screen: CanvasLayer, title: String, art := false) -> VBoxContainer:
	screen.layer = 10
	if art:
		var storm := MenuStorm.new([])
		screen.add_child(storm)
		screen.add_child(storm.front)
	else:
		var dim := ColorRect.new()
		dim.color = Color(Tempest.INK, 0.88)
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		screen.add_child(dim)
	screen.add_child(CloseView.word(title.to_upper(), 36, "metal", MapScreen.LABEL_X, 61.0))
	var box := VBoxContainer.new()
	box.position = Vector2(MapScreen.LABEL_X - 8.0, 84.0)  # a word stands 8 px in
	box.add_theme_constant_override("separation", 8)
	box.theme = words()
	screen.add_child(box)
	return box


static var _words: Theme = null


## Buttons as free words in cut letters, the focused one bright over a thin gold line.
static func words() -> Theme:
	if _words == null:
		_words = Theme.new()
		_words.default_font = Tempest.crisp()
		_words.default_font_size = 16
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			var free := StyleBoxFlat.new()
			free.draw_center = false
			free.border_color = Tempest.GOLD
			free.border_width_bottom = int(state == "focus")
			free.content_margin_left = 8.0
			free.content_margin_right = 8.0
			free.content_margin_top = 4.0
			free.content_margin_bottom = 5.0
			_words.set_stylebox(state, "Button", free)
		for ink: String in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			_words.set_color(ink, "Button", Tempest.PLAQUE_INK)
		_words.set_color("font_color", "Button", CloseView.QUIET)
		_words.set_color("font_color", "Label", Tempest.CREAM)
		var name := StyleBoxEmpty.new()
		name.content_margin_left = 8.0  # as a button's word
		_words.set_stylebox("normal", "Label", name)
		for part: Array in [["slider", CloseView.QUIET], ["grabber_area", Tempest.GOLD], ["grabber_area_highlight", Tempest.GOLD]]:
			var bar := StyleBoxFlat.new()
			bar.bg_color = part[1]
			bar.content_margin_top = 2.0
			bar.content_margin_bottom = 2.0
			_words.set_stylebox(part[0], "HSlider", bar)
		var knob := Image.create_empty(8, 19, false, Image.FORMAT_RGBA8)  # a slider's, as MapScreen.draw_level
		knob.fill(Tempest.CREAM)
		var lit: Image = knob.duplicate()
		lit.fill(Tempest.PLAQUE_INK)
		for part: Array in [["grabber", knob], ["grabber_disabled", knob], ["grabber_highlight", lit]]:
			_words.set_icon(part[0], "HSlider", ImageTexture.create_from_image(part[1]))
		for kind: String in ["Button", "Label"]:
			_words.set_color("font_outline_color", kind, CloseView.UNDER)
			_words.set_constant("outline_size", kind, 2)
	return _words


## A plain list in the match rules' look (view/map_screen.gd): Conquest, Archive, Records and Feats
## (view/solo_screen.gd, archive_screen.gd, records_screen.gd). Each line is a real button that does not draw itself, so
## focus, the mouse and the pad work as on any menu; the screen draws its words. Down on a page's last line turns the
## page. Esc, the pad's Back or its bottom button: back; its right button confirms.
class ListScreen extends MapScreen:
	signal back

	var lines: Array[Button] = []
	var chosen := 0  # the line the band is on
	var title := ""
	var pages := PackedInt32Array([0])  # each page's first line
	var besides := PackedStringArray()  # a page's word beside the title
	var confirms := true  # false: the lines are only read, and the foot has no Confirm
	var top := 80.0
	var pitch := 58.0
	var mark_y := FOOT.position.y - 15.0  # the middle of the page mark
	var _first: Button = null  # the chosen line: refocus() goes back to it

	func _init(heading: String, fighter: String, storm := true, x := 740.0) -> void:
		super(storm, fighter, x)
		title = heading

	func _ready() -> void:
		link()
		if not lines.is_empty():
			band_to(rect_of(chosen), true)
			lines[chosen].grab_focus()

	## The lines' order for the focus, and their places: after one came or went.
	func link() -> void:
		var n: int = lines.size()
		for i in n:
			lines[i].focus_neighbor_top = lines[i].get_path_to(lines[i - 1])  # round and round
			lines[i].focus_neighbor_bottom = lines[i].get_path_to(lines[(i + 1) % n])
			lines[i].focus_neighbor_left = ^"."
			lines[i].focus_neighbor_right = ^"."
		_lay()
		if n == 0:
			band_to(Rect2(), true)
		_canvas.queue_redraw()

	## Takes line `b` out, or every line.
	func drop(b: Button = null) -> void:
		for old: Button in ([b] if b != null else lines.duplicate()):
			lines.erase(old)
			_canvas.remove_child(old)
			old.queue_free()
		chosen = clampi(chosen, 0, maxi(lines.size() - 1, 0)) if b != null else 0
		_first = null
		if b != null and is_inside_tree():
			link()
			lines[chosen].grab_focus()

	## A new line, the last or at place `at`.
	func row(text: String, pressed := Callable(), at := -1) -> Button:
		var b := Button.new()
		b.text = text
		b.self_modulate.a = 0.0
		b.set_meta(CloseView.OWN_LIGHT, true)  # else the sweep of light crosses a box nobody sees
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 8)  # never taller than its line
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if pressed.is_valid():
			b.pressed.connect(pressed)
		b.focus_entered.connect(func() -> void: _choose(lines.find(b)))
		_canvas.add_child(b)
		if at < 0:
			lines.append(b)
			return b
		_canvas.move_child(b, lines[at].get_index())
		lines.insert(at, b)
		if is_inside_tree():
			chosen += int(chosen >= at)
			link()
			band_to(rect_of(chosen), true)
		return b

	## A line with a bus's volume: left and right set it, and the mouse drags it. `changed(place, bus)` hears it.
	func add_slider(text: String, bus: String, changed: Callable, x: float) -> HSlider:
		var b: Button = row(text)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var s := HSlider.new()
		s.max_value = 1.0
		s.step = 0.05
		s.focus_mode = Control.FOCUS_NONE
		s.self_modulate.a = 0.0
		s.position = Vector2(x, 0)
		s.size = Vector2(SLIDER_W, 30)
		var i: int = AudioServer.get_bus_index(bus)
		s.value = sqrt(db_to_linear(AudioServer.get_bus_volume_db(i))) if i >= 0 else 1.0  # its place (Music.to_db())
		s.value_changed.connect(changed.bind(bus))
		s.value_changed.connect(func(_v: float) -> void:
			b.grab_focus()
			_canvas.queue_redraw())
		b.add_child(s)
		return s

	func add_full_screen() -> Button:
		return row("Full screen (F11)", func() -> void:
			var w: Window = get_window()
			w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN)

	func slider_of(k: int) -> HSlider:
		return lines[k].get_child(0) as HSlider if lines[k].get_child_count() > 0 else null

	## Left (-1) or right (1) on line k; false: nothing there takes it.
	func step_line(k: int, d: int) -> bool:
		var s: HSlider = slider_of(k)
		if s != null:
			s.value += s.step * d
		return s != null

	func page_of(k: int) -> int:
		return pages.bsearch(k, false) - 1

	func rect_of(k: int) -> Rect2:
		return line_rect(k - pages[page_of(k)], 1, top, pitch)

	func _choose(k: int) -> void:
		var turned: bool = page_of(k) != page_of(chosen)
		chosen = k
		_first = lines[k]
		var who: String = who_of(k)
		if who != "":
			stand(who)
		if turned:
			_lay()
			come()
		band_to(rect_of(k), turned)

	## The buttons of the page shown on their lines, the others off the screen, where the focus still reaches them.
	func _lay() -> void:
		for k in lines.size():
			var r: Rect2 = rect_of(k)
			lines[k].position = r.position if page_of(k) == page_of(chosen) else Vector2(-2000, 0)
			lines[k].size = r.size

	func _draw_screen() -> void:
		var p: int = page_of(chosen)
		draw_scene(title, besides[p] if p < besides.size() else "")
		draw_head(p)
		for k in lines.size():
			if page_of(k) == p and lines[k].visible:
				draw_line(k, rect_of(k), k == chosen)
		if pages.size() > 1:
			draw_page_mark(p + 1, pages.size(), _turn_to.bind((p + 1) % pages.size()), mark_y)
		draw_foot(hints())

	## Page p, on its first line that takes the focus.
	func _turn_to(p: int) -> void:
		for k in range(pages[p], lines.size()):
			if lines[k].visible and lines[k].focus_mode != Control.FOCUS_NONE:
				lines[k].grab_focus.call_deferred()
				return

	func hints() -> Array:
		var out: Array = [["D-pad" if Menu.on_pad else "Up, down", "pick"]]
		if confirms:
			out.append([button(JOY_BUTTON_B) if Menu.on_pad else "Enter", "confirm"])
		out.append([button(JOY_BUTTON_A) if Menu.on_pad else "Esc", "back", _go_back])
		return out

	## What page p shows besides its lines.
	func draw_head(_p: int) -> void:
		pass

	## The fighter who comes to stand there with line k; "": who is there stays.
	func who_of(_k: int) -> String:
		return ""

	func draw_line(k: int, r: Rect2, on: bool) -> void:
		draw_word(r, lines[k].text, 28, Tempest.PLAQUE_INK if on else Tempest.CREAM)

	func _go_back() -> void:
		Tempest.Sound.play("back")
		back.emit()

	func _input(event: InputEvent) -> void:
		if is_queued_for_deletion():
			return
		seen(event)
		var key := event as InputEventKey
		var pad := event as InputEventJoypadButton
		if (key != null and key.physical_keycode == KEY_ESCAPE) or (pad != null and pad.button_index in [JOY_BUTTON_BACK, JOY_BUTTON_A]):
			get_viewport().set_input_as_handled()  # the bottom button is ui_accept too: it must not press a row as well
			if event.is_pressed() and not event.is_echo():
				_go_back()
			return
		var d: int = side(event)
		if d != 0 and chosen < lines.size() and lines[chosen].has_focus() and step_line(chosen, d):
			get_viewport().set_input_as_handled()
			return
		if Menu.refocus(event, get_viewport(), _first):
			return
		Menu.wasd(event, get_viewport())
		Menu.pad_confirm(event, get_viewport())
		clicked(event)


## Opens `sub` over `screen` (the menu, or a list): what is under it is hidden and deaf until sub's `back`, which
## closes it and gives the focus back. sub is screen's child, so whoever frees the screen frees it too.
static func over(screen: CanvasLayer, sub: CanvasLayer) -> void:
	var focused: Control = screen.get_viewport().gui_get_focus_owner() if screen.is_inside_tree() else null  # before hide() drops it
	var hidden: Array[CanvasItem] = []
	for c in screen.get_children():
		if c is CanvasItem and c.visible:
			hidden.append(c)
			c.hide()
	screen.set_process_input(false)
	sub.layer = screen.layer + 1
	screen.add_child(sub)
	var close := func() -> void:
		sub.queue_free()
		for c: Variant in hidden:
			if is_instance_valid(c):  # the screen may have changed under it meanwhile
				c.show()
		screen.set_process_input(true)
		if is_instance_valid(focused):
			focused.grab_focus()
	sub.connect(&"back", close, CONNECT_ONE_SHOT)


## Letters and digits to pick with a pad, for the box `edit` (a friend's code on the menu, a name on the fighter select):
## open it with over(). Done, or Start, hands the text in as Enter does; the bottom button goes back and changes nothing.
class Letters extends CanvasLayer:
	signal back

	const CHARS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
	const HINT := "D-pad: choose      Right button: type      Left button: erase      Start: done      Bottom button: back"
	const CELL := Vector2(70, 48)

	var _edit: LineEdit
	var _pad: int = Menu.last_pad if Menu.on_pad else -1  # whose name it is: no other pad types here
	var _shown := CloseView.word("", 60, "metal", MapScreen.LABEL_X, 150.0)  # what is typed so far, large over the letters
	var _first: Button = null

	func _init(edit: LineEdit) -> void:
		_edit = edit
		var box: VBoxContainer = Menu.panel(self, edit.placeholder_text, true)
		var line := Control.new()
		line.draw.connect(func() -> void: CloseView.edge(line, MapScreen.LABEL_X, MapScreen.LABEL_X + CELL.x * 9.0, 166.0))
		add_child(line)
		add_child(_shown)
		box.position = Vector2(MapScreen.LABEL_X - 22.0, 190.0)  # the first column's letters under the title's left edge
		var grid := GridContainer.new()
		grid.columns = 9
		box.add_child(grid)
		for c in CHARS:
			var b := CloseView.Choice.new(c, func() -> void: _write(_shown.text + c), false, 34)
			b.least = CELL
			b.custom_minimum_size = CELL
			grid.add_child(b)
			_first = b if _first == null else _first
		var end := HBoxContainer.new()
		end.add_theme_constant_override("separation", 40)
		box.add_child(end)
		for pair: Array in [["Erase", _erase], ["Done", _done]]:
			var b := CloseView.Choice.new(pair[0], pair[1])
			b.least = Vector2(130, 44)
			b.custom_minimum_size = b.least
			end.add_child(b)
		add_child(Menu.HintBar.new(HINT, HINT))
		_write(edit.text)

	func _ready() -> void:
		_first.grab_focus()

	func _write(text: String) -> void:
		_shown.text = text if _edit.max_length <= 0 else text.left(_edit.max_length)

	func _erase() -> void:
		_shown.text = _shown.text.left(-1)

	func _done() -> void:
		back.emit()
		_edit.text_submitted.emit(_shown.text)

	func _input(event: InputEvent) -> void:
		if is_queued_for_deletion():
			return
		var pad := event as InputEventJoypadButton
		if _pad >= 0 and (pad != null or event is InputEventJoypadMotion) and event.device != _pad:
			if event.is_pressed() and pad != null:
				Menu.take(event, get_viewport())  # it still gets its seat
			else:
				get_viewport().set_input_as_handled()
			return
		if Menu.is_back(event) or (pad != null and pad.button_index in [JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_START]):
			get_viewport().set_input_as_handled()
			if event.is_pressed() and not event.is_echo():
				Tempest.Sound.play("back" if pad == null or pad.button_index != JOY_BUTTON_START else "click")
				if pad != null and pad.button_index == JOY_BUTTON_X:
					_erase()
				elif pad != null and pad.button_index == JOY_BUTTON_START:
					_done()
				else:
					back.emit()
			return
		if Menu.refocus(event, get_viewport(), _first):
			return
		Menu.pad_confirm(event, get_viewport())


## For every menu at once (view/main.gd has one): a push of the left stick is one press of the d-pad, any
## connected pad's d-pad or stick held on repeats, as a held arrow key does, and a direction pressed with nothing focused (a click beside the buttons, a panel just closed) focuses the first
## button of the screen on top. `on`: whether a menu is up.
class Held extends Node:
	const STICK := 0.6
	const LET_GO := 0.4  # a push lasts until the stick is back under this: a hand shaking about STICK is one push
	const WAIT := Vector2i(14, 4)  # frames before the first repeat, and between the next: every menu's pads
	const DIRS: Array[JoyButton] = [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]
	const AIMS := {JOY_BUTTON_DPAD_UP: Vector2.UP, JOY_BUTTON_DPAD_DOWN: Vector2.DOWN, JOY_BUTTON_DPAD_LEFT: Vector2.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT}

	var on: Callable
	var _was := []  # [the pad, the direction] held last frame, or empty
	var _for := 0
	static var spent: InputEvent = null  # the stick's event that was a d-pad's press already: no screen steps by it again (MapScreen.side)
	static var quiet := false  # the controls screen waits for an input: a push is that, no step
	var _sticks := {}  # each pad's left stick, from its own motion events
	var _aims := {}  # the way it last pointed: one push, one step

	func _init(when: Callable) -> void:
		on = when

	## The engine moves the focus by the stick too, but never for an event read inside a tick (main.gd flushes them there, so
	## on the web always): it asks for a press "of this frame", which it counts as the next one's. So the stick is all ours.
	func _ready() -> void:
		for action: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right"]:
			for e in InputMap.action_get_events(action):
				if e is InputEventJoypadMotion:
					InputMap.action_erase_event(action, e)
		get_window().window_input.connect(_stick)  # before any screen can mark it handled

	## With nothing focused the stage select, the rules and the pages of How to play read the stick themselves.
	func _stick(event: InputEvent) -> void:
		var stick := event as InputEventJoypadMotion
		if stick != null and stick.axis <= JOY_AXIS_RIGHT_Y and not quiet and InputReader.stick_off(stick.device, stick.axis):
			stick.axis_value = 0.0  # a stick its player turned off: the screens get this same event next, and see it at rest; the controls screen, waiting for an input, says that it is off
		if stick == null or stick.axis > JOY_AXIS_LEFT_Y:
			return
		var v: Vector2 = _sticks.get(stick.device, Vector2.ZERO)
		v[stick.axis] = stick.axis_value
		_sticks[stick.device] = v
		var was: int = _aims.get(stick.device, -1)
		var aim := -1
		for d in DIRS:
			if v.dot(AIMS[d]) > (LET_GO if d == was else STICK) and v.dot(AIMS[d]) >= maxf(absf(v.x), absf(v.y)):
				aim = d
		_aims[stick.device] = aim
		if aim < 0 or aim == was or quiet or not on.call():
			return
		var press: InputEventJoypadButton = _press(stick.device, aim)
		if get_viewport().gui_get_focus_owner() != null:
			spent = event
			get_viewport().push_input(press)
		else:
			_unhandled_input(press)

	static func _press(device: int, d: int) -> InputEventJoypadButton:
		var e := InputEventJoypadButton.new()
		e.device = device
		e.button_index = d as JoyButton
		e.pressed = true
		return e

	func _physics_process(_delta: float) -> void:
		var now: Array = held()
		if now != _was or now.is_empty():
			_for = 0
		else:
			_for = _for + 1 if on.call() and not quiet else -1000000  # held since the fight: no push in a menu, until it is let go
		_was = now
		if _for >= WAIT.x and (_for - WAIT.x) % WAIT.y == 0:
			get_viewport().push_input(_press(now[0], now[1]))  # the d-pad's press again: every screen knows it, the stick's too

	static func _pads() -> Array:
		return (InputReader.seats + Input.get_connected_joypads() + [Menu.last_pad]).filter(func(d: int) -> bool: return d >= 0)  # the owner: "Let anyone control the menu if connected"

	## No d-pad held and every left stick let go.
	static func at_rest() -> bool:
		return held().is_empty() and _pads().all(func(d: int) -> bool:
			var v: Vector2 = InputReader.lean(d).abs()
			return maxf(v.x, v.y) < LET_GO)

	static func held() -> Array:
		for device: int in _pads():
			var v: Vector2 = InputReader.lean(device)
			for d in DIRS:
				if Input.is_joy_button_pressed(device, d) or v.dot(AIMS[d]) > STICK:
					return [device, d]
		return []

	func _unhandled_input(event: InputEvent) -> void:
		if get_viewport().gui_get_focus_owner() != null or not on.call():
			return
		var best: Button = null
		for b: Button in get_parent().find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and not b.disabled and b.focus_mode == Control.FOCUS_ALL \
					and (best == null or b.get_canvas_layer_node().layer > best.get_canvas_layer_node().layer):
				best = b
		Menu.refocus(event, get_viewport(), best)


static func add_button(parent: Node, text: String, pressed := Callable()) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.set_meta(CloseView.OWN_LIGHT, true)  # a free word (words()): no band of light over a box that is not there
	if pressed.is_valid():
		b.pressed.connect(pressed)
	parent.add_child(b)
	return b


## A button that is a word in the small letters, bright over the thin gold line while it has the focus.
static func add_word(parent: Node, text: String, pressed: Callable) -> Button:
	var b := CloseView.Choice.new(text, pressed, true)
	b.least = Vector2(0, 30)
	b.custom_minimum_size.y = 30
	parent.add_child(b)
	return b


## The pad's right face button presses the focused button, at once. With `back`, the screen's way back, the bottom one
## moves the focus to that button, and presses it once it is there: nobody who means to confirm leaves by surprise (an
## Xbox pad's A; the results, the pause, a replay's panel). Feed every event. A press that acts is used up (take()): the
## next screen and the engine's own ui_accept (the bottom button) never see it, and the fight not before it is let go
## (InputReader.hush()). A release does nothing.
static func pad_confirm(event: InputEvent, viewport: Viewport, back: Button = null) -> void:
	var b := event as InputEventJoypadButton
	if b == null or not b.pressed or not (b.button_index == JOY_BUTTON_B or (back != null and b.button_index == JOY_BUTTON_A)):
		return
	var focused := viewport.gui_get_focus_owner() as BaseButton
	if b.button_index == JOY_BUTTON_A and focused != back:
		take(event, viewport)
		Tempest.Sound.play("back")
		back.grab_focus()
	elif focused != null and not focused.disabled:
		take(event, viewport)
		if is_instance_valid(focused) and focused.has_focus() and not focused.get_canvas_layer_node().is_queued_for_deletion():  # seating the pad may have started a fight
			click(focused)


## A press that a screen acts on goes no further. A pad without a seat gets it first, as view/main.gd would give it.
static func take(event: InputEvent, viewport: Viewport) -> void:
	var b := event as InputEventJoypadButton
	if b != null and not b.device in InputReader.seats and seat.is_valid():
		seat.call(b.device)
	viewport.set_input_as_handled()


const WASD := {KEY_W: SIDE_TOP, KEY_S: SIDE_BOTTOM, KEY_A: SIDE_LEFT, KEY_D: SIDE_RIGHT}  # keyboard 1's own keys, as the arrows


## W, A, S and D move the focus as the arrows do, on every menu (the stage select has its own): a player who fights
## with them pauses and finds them dead. Never while a name or a code is typed; on a slider A and D set it.
static func wasd(event: InputEvent, viewport: Viewport) -> void:
	var key := event as InputEventKey
	var focused: Control = viewport.gui_get_focus_owner()
	if key == null or not key.pressed or not WASD.has(key.physical_keycode) or focused == null or focused is LineEdit:
		return
	var side: int = WASD[key.physical_keycode]
	var slider := focused as Slider
	if slider != null and side in [SIDE_LEFT, SIDE_RIGHT]:
		slider.value += slider.step * (-1.0 if side == SIDE_LEFT else 1.0)
		return
	var next: Control = focused.find_valid_focus_neighbor(side as Side)
	if next != null:
		next.grab_focus()


## True for a press of a menu's one back: Esc, or a pad's bottom button (Special, as the selects' back).
static func is_back(event: InputEvent) -> bool:
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	if not event.is_pressed() or event.is_echo():
		return false
	return (key != null and key.physical_keycode == KEY_ESCAPE) or (pad != null and pad.button_index == JOY_BUTTON_A)


static var on_pad := false  # the last device used was a pad: every hint bar opens on it, not only the one that saw it
static var last_pad := -1  # that pad: the hint bars name its buttons as it prints them (Bindings.pad_words)


## A line of hints at a screen's foot, as the plain screens': `keys` until a pad is used, then
## `pad`, and back on a key or the mouse. Hidden when HINT_BAR is off.
class HintBar extends Label:
	var keys := ""
	var pad := ""

	func _init(on_keys: String, on_pad_text: String) -> void:
		visible = HINT_BAR
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		position = MapScreen.FOOT.position
		size = MapScreen.FOOT.size
		for ink: String in ["font_color", "font_shadow_color", "font_outline_color"]:  # the words are its own drawing
			add_theme_color_override(ink, Color.TRANSPARENT)
		text_overrun_behavior = TextServer.OVERRUN_TRIM_CHAR  # never wider than that; clip_text would cut the signs' tops
		set_texts(on_keys, on_pad_text)

	## Right-aligned, a hint's button bright. Those without room are left out, the first ones first.
	func _draw() -> void:
		var x: float = 920.0
		var all: PackedStringArray = text.split("      ", false)
		all.reverse()
		for hint in all:
			var said: PackedStringArray = hint.split(": ")
			var key: float = PixelLetters.sign_wide(said[0]) + 8.0 if said.size() > 1 else MapScreen._width(said[0])
			x -= key + (MapScreen._width(said[1]) if said.size() > 1 else 0.0)
			if x < 40.0:
				return
			if said.size() == 1:
				CloseView.say(self, x, 1.0, said[0], CloseView.QUIET)
			else:
				PixelLetters.sign(self, x, 8.0, said[0])
				CloseView.say(self, x + key, 1.0, said[1], CloseView.QUIET)
			x -= 24.0

	func set_texts(on_keys: String, on_pad_text: String) -> void:
		keys = on_keys
		pad = on_pad_text
		text = Bindings.pad_words(pad, Menu.last_pad) if Menu.on_pad else keys

	func _input(event: InputEvent) -> void:
		if Menu.saw(event):
			text = Bindings.pad_words(pad, Menu.last_pad) if Menu.on_pad else keys


## Notes the device an event came from (on_pad), for every hint; false for one that says nothing (the mouse moving, a
## stick at rest).
static func saw(event: InputEvent) -> bool:
	var stick := event as InputEventJoypadMotion
	if event is InputEventJoypadButton or (stick != null and absf(stick.axis_value) > 0.5):
		on_pad = true
		last_pad = event.device
	elif event is InputEventKey or event is InputEventMouseButton:
		on_pad = false
	else:
		return false
	return true


## What a click does: a toggle flips (its toggled signal), then pressed.
static func click(b: BaseButton) -> void:
	if b.toggle_mode:
		b.button_pressed = not b.button_pressed
	b.pressed.emit()


## Joins the room in `text`: a code, or the invite link the host copied (...?join=CODE). A code the room server would
## refuse (3 to 8 letters or digits: net/worker/src/index.js, as net/webrtc_transport.gd checks it) is not tried: it
## stays in the field, and the line under the words says what is wrong. view/main.gd sends a link's code here too.
func join_code(text: String) -> void:
	var code: String = (text.get_slice("join=", 1) if text.contains("join=") else text).get_slice("&", 0).get_slice("#", 0)
	code = code.strip_edges().to_upper()
	var bad: RegExMatch = RegEx.create_from_string("[^A-Z0-9]").search(code)
	if bad == null and code.length() >= 3 and code.length() <= 8:
		if online:
			last_code = code
			left = "Join"
			join.emit(code)
			return
	_code.text = code
	if not online:  # a link's ?join= on desktop: the menu says why instead of failing after the fighter select
		_wrong(NO_ONLINE)
		return
	_show_net(true, _sworn)
	_code.grab_focus()
	if code == "":
		_wrong("Type a code or paste the link")
	elif bad != null:
		_wrong("Letters and digits only, no \"%s\"" % bad.get_string())
	else:
		_wrong("Too %s: 3 to 8 letters or digits" % ("short" if code.length() < 3 else "long"))
