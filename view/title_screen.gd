class_name TitleScreen
extends CanvasLayer
## The title (the owner's direction B, made calm: "more subtle"): the causeway at dusk, the Gladiator and the Ronin
## fighting on it (a recorded CPU match), light pixelfx rain, a slow swell of light in the far clouds, the logo, and a
## gently pulsing PRESS START. Any key, click or pad button goes on to the menu. view/main.gd opens it first.

signal start

const DECK := 437.0  # the causeway's walking line on the plate, in view px
const GRADE := Color(0.86, 0.8, 0.88)  # the fighters, toned into the dusk (the approved sample's grade)
const SIZE := 0.85  # the fighters' size on the card (art/reference/owner_title_target.png): small, far out on the bridge
const FOG := Color(0.31, 0.26, 0.28)  # the veil over the sea, the bridge and the fighters (measured off the target)

var _t := 0.0
var _press := Label.new()
var _glow := ColorRect.new()
var _fighters: Array[FramePlayer] = []
var _duel: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DUEL))  # {anims, ticks}

## The fight behind the logo (the owner: "this should be animated where they are fighting in the backround", then
## "record a real cpu fight to use"): a real CPU match, Gladiator against Ronin, recorded by tools/art/ui/record_duel.gd
## and played back here on the bridge at the card's size. It loops, the fighters fading out and in at the seam.
const DUEL := "res://art/ui/title/duel.json"
const MID := Vector2(240, 200)  # the fight's floor centre, in world px (core/stage.gd), set on the bridge's middle
const SEAM := 24  # frames of fade out and in where the recording loops
## Only the duel's opening 20 s loop (the owner: "the title screen has an artifact that flys across for no reason"):
## after tick 1235 the Ronin is launched off the top, later KO'd off the side, and respawns sliding down out of the
## sky in his idle pose across the logo. Up to here both stay on the bridge, on screen.
const LOOP := 1230
var _gone := false


func _init() -> void:
	layer = 10
	add_to_group(&"cover")  # the focus sweep stays off the menu waiting under it (Tempest.FocusSweep.covered)
	var bg := TextureRect.new()
	bg.texture = Tempest.TITLE_BG
	add_child(bg)
	_glow.color = Color(1.0, 0.72, 0.6, 0.0)  # the swell in the clouds: a faint warm wash, no bolt
	_glow.size = Vector2(960, 330)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_glow)
	var stage := Node2D.new()  # the two warriors, at their drawn size, on the deck
	add_child(stage)
	var light: Dictionary = StageView.info("causeway").get("light", {})
	for warrior: String in ["gladiator", "ronin"]:
		var f := FramePlayer.new(warrior)
		f.set_light(light)
		f.scale = Vector2(SIZE, SIZE)
		f.modulate = GRADE
		for anim: String in _duel.anims:  # only the duel's strips, now, under the loading page (FramePlayer.strip)
			f.strip(anim)
		stage.add_child(f)
		_fighters.append(f)
	Transition.warm(self)  # the first transition, to the menu, has its shader ready
	var veil := TextureRect.new()  # the fog: none in the sky, thickening down to the sea
	var ramp := Gradient.new()
	ramp.set_color(0, Color(FOG, 0.0))
	ramp.set_color(1, Color(FOG, 0.34))
	ramp.add_point(0.45, Color(FOG, 0.3))
	var tex := GradientTexture2D.new()
	tex.gradient = ramp
	tex.fill_from = Vector2(0, 0.42)
	tex.fill_to = Vector2(0, 0.72)
	tex.width = 4
	tex.height = 540
	veil.texture = tex
	veil.stretch_mode = TextureRect.STRETCH_SCALE
	veil.size = Vector2(960, 540)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	var rain := Tempest.Rain.new()
	rain.alpha = 0.3
	add_child(rain)
	var column := VBoxContainer.new()
	column.position = Vector2(0, 62)
	column.size = Vector2(960, 0)
	add_child(column)
	Tempest.logo(column, 62)
	_press.text = "P R E S S   S T A R T"
	_press.add_theme_font_override("font", Tempest.HEAD)
	_press.add_theme_font_size_override("font_size", 16)
	_press.add_theme_color_override("font_color", Tempest.CREAM)
	_press.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_press.position = Vector2(0, 455)
	_press.size = Vector2(960, 24)
	if touch_only():  # a phone: say so before anyone tries to play with a thumb (attack audit #72)
		var note := Label.new()
		note.text = "Bloodlines needs a keyboard or a gamepad"
		note.add_theme_font_size_override("font_size", 15)
		note.add_theme_color_override("font_color", Tempest.MUTED)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.position = Vector2(0, 484)
		note.size = Vector2(960, 20)
		add_child(note)
	add_child(_press)


func _ready() -> void:
	Music.follow("title", null, 0)  # the title theme from the first frame (view/music.gd)


func _process(delta: float) -> void:
	_t += delta
	var ticks: Array = _duel.ticks
	var count: int = mini(LOOP, ticks.size())
	var n: int = int(_t * 60.0) % count
	var fade: float = clampf(minf(n, count - 1 - n) / float(SEAM), 0.0, 1.0)
	for k in _fighters.size():
		var f: FramePlayer = _fighters[k]
		var row: Array = ticks[n][k]  # [anim, anim frame, facing, x, y (world px x10), shake]
		f.visible = not row.is_empty()
		if row.is_empty():
			continue
		var world := Vector2(row[3], row[4]) / 10.0 - MID
		f.position = Vector2(480, DECK) + world * 2.0 * SIZE + Vector2((1.0 if n % 2 == 0 else -1.0) * row[5], 0)
		f.scale.x = SIZE * row[2]
		f.modulate = Color(GRADE, fade)
		f.play(_duel.anims[int(row[0])], int(row[1]))
	_press.modulate.a = 0.8 + 0.2 * cos(_t * TAU / 2.4)  # a slow breath, 2.4 s
	var w := fposmod(_t, 9.0) - 6.0  # every 9 s, a 1/3 s swell of light far off
	_glow.color.a = 0.08 * sin(PI * w / 0.33) if w >= 0.0 and w < 0.33 else 0.0


func _input(event: InputEvent) -> void:
	if _gone or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_F11:
		return  # full screen, main.gd's (attack audit #68)
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton:
		_gone = true
		get_viewport().set_input_as_handled()
		Tempest.Sound.play("click")
		start.emit()  # main.gd's transition (a far bolt, the veil draining like rain) takes it to the menu


## True on a web page with a touchscreen and no fine pointer: a phone or a tablet, not a touch laptop.
static func touch_only() -> bool:
	if not OS.has_feature("web") or not DisplayServer.is_touchscreen_available():
		return false
	return bool(JavaScriptBridge.eval("window.matchMedia('(pointer: fine)').matches === false"))
