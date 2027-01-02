class_name MenuScene
extends Control
## What the main menu shows (view/menu.gd has its buttons and what they do; the owner, 2026-12-23: "in the style of kind of the
## title screen ... but make it better", then "Do menu A"): the title's camera has come down onto the wet stones of the
## Causeway, in the same rain. The choices are free-standing letters on the left, the chosen one in bright metal over a
## blade; fighters on the right answer it. From the title it fades in (arrive()), and a press counts from its first frame.
## All its pictures are small ones made for it by tools/art/ui/pack_menu.py: no fighter's sheets are read. View only. The map, blades, small
## words, hints and rain it shares with the win screen: view/close_view.gd.

const DIR := "res://art/ui/menu/"
const PLATE: Texture2D = preload(CloseView.DIR + "dusk.png")
const SHINE: Texture2D = preload(CloseView.DIR + "dusk_shine.png")
const SHADE: Texture2D = preload(DIR + "shade.png")
const WORDS: Texture2D = preload(DIR + "words.png")
const MEN: Texture2D = preload(DIR + "men.png")
const FORMS: Texture2D = preload(DIR + "men_light.png")  # their light maps, a quarter of it

const X := CloseView.X
const EDGE := CloseView.EDGE
const STAND := 464.0  # where the fighters stand, midway on the deck: wet stone before them to mirror them
const FAR := 445.0  # and the ones further back in the mist
const NOTE_Y := 470.0
const FOOT_Y := 513.0
const CALM := Color(0.9, 0.87, 0.87)  # over the words not chosen
const DIM := Color("8d7a77")
const ERROR := Color("f0a070")

## The title's picture is this one from NEAR times further off, about the point EYE of the screen; it fades over in GLIDE frames, neither moves.
const NEAR := 1.68697
const EYE := Vector2(450.65, 415.8)
const GLIDE := 30
const IN: Array[int] = [-24, -14, -8, -4, -2, 0]  # px a word comes in from, a held drawing each
const FADE := 4  # held drawings in which the fighters sink into the mist, and the next come out of it
const REST := 8  # frames a choice stands before its fighters come: running down the list brings only the last one's
const HASTE := 2.5  # the way in from the title runs so much faster than its frames below say: the lines are there in a sixth of a second
const STRIKE := 5  # frames the blade takes to its full length: it is under the chosen word from the press on
const GLINT := 21  # frames the light takes over the chosen word
const NAME_EVERY := 480  # and the frames from one shimmer over the name to the next
const NAME_PASS := 60

const SCENES := {"Local play": "local", "Conquest": "solo", "Squire Conquest": "squire", "Training": "training", "How to play": "how", "Online": "online", "Random match": "online", "Host": "online", "Join": "join", "Friends": "online", "Profile": "own",
	RulesScreen.LINEUP_NAME: "local", "On this screen": "local"}  # else "rest"
## Who stands there: [fighter, x, his acts, turned to the left, how much of the mist's dark is on him, ticks he is ahead].
## An act: [animation, times, from its tick, how many times slower]. Who has come to rest holds his last drawing: the ones before
## it move his seat or his feet. With any dark on him he stands further back.
const CAST := {
	"local": [["impi", 486, [["idle", 1]], false, 0.8, 10], ["han_vanguard", 690, [["idle", 1]], true, 0.8, 30], ["legionary", 892, [["idle", 1]], true, 0.8, 0],
		["ronin", 592, [["idle", 1]], false, 0.0, 0], ["medjay", 812, [["idle", 1]], true, 0.0, 40]],
	"solo": [["monk", 908, [["idle", 1]], true, 0.88, 40], ["chief", 806, [["idle", 1]], true, 0.88, 20], ["knight", 696, [["idle", 1]], true, 0.88, 0],
		["legionary", 530, [["idle", 1]], false, 0.0, 0]],
	"squire": [["huscarl", 650, [["idle", 1]], true, 0.0, 0]],
	"training": [["impi", 620, [["idle", 1]], false, 0.0, 0]],
	"how": [["ronin", 630, [["idle", 1]], false, 0.0, 0]],
	"online": [["celtic_champion", 846, [["idle", 1]], true, 0.86, 0], ["jaguar", 560, [["idle", 1]], false, 0.0, 20]],
	"join": [["celtic_champion", 846, [["idle", 1]], true, 0.01, 0], ["jaguar", 560, [["idle", 1]], false, 0.0, 20]],
	"own": [["han_vanguard", 640, [["idle", 1]], false, 0.0, 0]],
	"rest": [["pirate", 640, [["idle", 1]], false, 0.0, 0]]}
const MIST := Color("2c181b")

static var _cut: Dictionary = {}  # words.json and men.json, read once

var quiet: Array[Button] = []  # the row at the foot
var note := ""  # the line that explains the choice
var error := ""  # in its place: what is wrong with a code
var news := 0:  # how much is new on his profile, beside PROFILE
	set(n):
		news = n
		_stale = true
var apart := false  # Host and Join have a small "Online" beside them
var offline := ""  # beside ONLINE where there is none
var back_word := "Title"
var go_word := "Confirm"  # "": nothing to confirm (view/room_screen.gd)
var code: LineEdit = null  # its line and name are drawn while it is shown
var _rows: Array = []  # [button, Sprite2D, baseline, the frame it comes in from]
var _clock := 0.0  # the weather's seconds, the title's going on
var _t := 1000.0  # frames since the menu came up; it starts where all has come in
var _drawn := -1
var _shown := false  # a first drawing was made
var _stale := false  # another choice or list: not only at the next held drawing
var _title: TitleScreen = null
var _place := Node2D.new()
var _wet := Sprite2D.new()
var _bolt := [Sprite2D.new(), Sprite2D.new()]
var _rain := [CloseView.Rain.new(), CloseView.Rain.new()]
var _dark := TextureRect.new()
var _men := Node2D.new()
var _name := Sprite2D.new()
var _big: VBoxContainer = null  # the title's name as it goes
var _blade := Sprite2D.new()
var _warm := Sprite2D.new()  # the soft light behind the chosen word
var _drop := 0.0  # how far off the blade still hangs on its way there
var _text := Control.new()
var _sharp := ShaderMaterial.new()
var _light := ShaderMaterial.new()
var _shimmer := ShaderMaterial.new()
var _on: Button = null
var _since := 0.0  # the frame it was chosen
var _scene := ""  # who stands there now
var _want := "local"  # until the first choice
var _fade := FADE  # held drawings they are out of the mist


func _init() -> void:
	size = StageView.SCREEN
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # with CloseView.SHARP: even pixels at any window size
	_sharp.shader = CloseView.SHARP
	for m: ShaderMaterial in [_light, _shimmer]:
		m.shader = Transition.shader(TitleShine.LIGHT)
		m.set_shader_parameter("lean", TitleShine.LEAN)
	add_child(_place)
	_lay(_place, Sprite2D.new(), PLATE, Rect2(Vector2.ZERO, StageView.SCREEN), Vector2.ZERO)
	if Lighting.level() == Lighting.FULL:
		(_place.get_child(0) as Sprite2D).material = Lighting.picture("menu")
	for k in 2:  # the title's own light within the clouds, from here
		_lay(_place, _bolt[k], TitleScreen.LIT, Rect2(480 * k, 0, 480, TitleScreen.LIT_SKY), EYE + (Vector2(480 * k, 0) - EYE) * NEAR)
		_bolt[k].scale = Vector2(NEAR, NEAR)
	_lay(_place, _wet, SHINE, Rect2(Vector2.ZERO, SHINE.get_size()), Vector2(0, EDGE - SHINE.get_height()))
	_rain[0].depth = TitleRain.Depth.FAR
	add_child(_rain[0])
	add_child(_men)
	add_child(_rain[1])
	_dark.texture = SHADE
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)
	_warm.texture = MenuFx.LIGHT
	_warm.region_enabled = true
	_warm.region_rect = Rect2(64, 0, 64, 128)
	_warm.centered = false
	_warm.material = MenuFx.additive()
	_warm.modulate = Color(MenuFx.EMBER, 0.3)
	add_child(_warm)
	_lay(self, _name, WORDS, Rect2(), Vector2.ZERO)
	_put(_name, "NAME", 62)
	_lay(self, _blade, CloseView.BLADE, Rect2(), Vector2.ZERO)
	_blade.hide()
	_text.size = size
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_text.draw.connect(_write)
	add_child(_text)


func _lay(on: Node, s: Sprite2D, tex: Texture2D, part: Rect2, at: Vector2) -> void:
	s.texture = tex
	s.centered = false
	s.region_enabled = true
	s.region_rect = part
	s.position = at
	s.material = _sharp
	on.add_child(s)


static func cut(file: String) -> Dictionary:
	if not _cut.has(file):
		_cut[file] = JSON.parse_string(FileAccess.get_file_as_string(DIR + file + ".json"))
	return _cut[file]


## Word `key` of the sheet with its first letter at X, its foot on row `base`. Returns how far it reaches.
func _put(s: Sprite2D, key: String, base: float) -> float:
	var c: Array = cut("words")[key]
	s.region_rect = Rect2(c[0], c[1], c[2], c[3])
	s.position = Vector2(X + c[4], base + c[5])
	return c[6]


## Button `b` is one of the large words, its foot on row `base`.
func add_word(b: Button, base: float) -> void:
	var s := Sprite2D.new()
	_lay(self, s, WORDS, Rect2(), Vector2.ZERO)
	_rows.append([b, s, base, 0.0])
	b.visibility_changed.connect(func() -> void:
		for i in _rows.size():
			if _rows[i][0] == b and _shown and b.is_visible_in_tree():
				_rows[i][3] = _t - 4.0 + i % 5  # all to be seen at once, in place after 10 frames
		_stale = true)


## The choice moved to `b`. What it says and who stands there follow; before the first frame at once.
func choose(b: Button, of: String) -> void:
	var was: float = _blade_to(_on).y if _on != null else 0.0
	var now: float = _blade_to(b).y if b != null else 0.0
	_drop = was - now if was > 0.0 and now > 0.0 and not Transition.reduced else 0.0
	_on = b
	_since = _t
	_want = SCENES.get(of, "rest")
	if not _shown:
		_since = -1000.0
		_enter()
	_stale = true


## The title gives way: its picture fades into this one, its fighters go into the mist, its name goes,
## and the words come in. The title waits under this menu from then on. With reduced motion it is only gone.
func arrive(title: TitleScreen) -> void:
	_clock = title._t
	set_process(true)
	title.set_process_input(false)  # the next press is the menu's
	if Transition.reduced:
		title.away()
		return
	_title = title
	_t = 0.0
	_since = 0.0
	_drawn = 0
	if _scene == _want and _men.get_child_count() > 0:  # they stood there, under the title
		for m: Man in _men.get_children():
			m.born = -m._who[5]
	else:
		_enter()
	_fade = 0
	title.set_process(false)
	title.remove_from_group(&"cover")
	title.layer = get_canvas_layer_node().layer - 1
	_big = title._column  # the same letters: others would be cut anew from the font, at the press
	_big.reparent(self)
	title._shine.hide()
	title._shine._light.set_shader_parameter("band", -999.0)
	for c in title.get_children():
		if c is TitleRain or c is Control and not c is TextureRect:
			c.hide()  # the rain goes on here, the name too
	for i in _rows.size():
		_rows[i][3] = 12.0 + 2.4 * i  # the name is out of their way by then
	_process(0.0)


## It stands still under the title, arrived: one still gliding away is the next one too.
func rest() -> void:
	if _title != null:
		_t = GLIDE + 4
		_glide()
	set_process(false)


func _exit_tree() -> void:
	if is_instance_valid(_title):
		_title.queue_free()


func _process(delta: float) -> void:
	_clock += delta
	_t += delta * 60.0 * (HASTE if _title != null else 1.0)
	if _title != null:
		_glide()
	var held := int(_t) / Tempest.Motion.TICKS
	if is_visible_in_tree():
		var now := int(_clock * 60.0)
		for r: TitleRain in _rain:
			r.at(now)
		_sky(now)
	if held != _drawn:
		_drawn = held
		_mist()
		_step()
	elif _stale:
		_step()
	elif _on != null and _t - _since < 60.0:  # what follows a press is smooth
		_strike()


## 0 to 1 over `long` frames from frame `from` of the arrival, in held steps.
func _come(from: float, long: float) -> float:
	return clampf((floorf(_t / 2.0) * 2.0 - from) / long, 0.0, 1.0)


func _glide() -> void:
	_place.modulate.a = _come(0, 26)
	_title._duel._world.hide()  # its shield knows no fading
	_title._duel.modulate.a = 1.0 - _come(0, 16)
	_rain[1].lands = _t >= 26
	_big.modulate.a = 1.0 - _come(0, 12)
	_name.modulate.a = _come(12, 12)
	_dark.modulate.a = _come(6, 24)
	_text.modulate.a = _come(24, 12)
	if _t >= GLIDE + 4:
		_title.away()
		_title = null


## The light in the clouds and the wet stones, as on the title.
func _sky(now: int) -> void:
	var w := fposmod(_clock, 9.0) - 5.0
	var flash: float = (0.5 * exp(-pow((w - 0.25) / 0.12, 2.0)) + exp(-pow((w - 0.75) / 0.22, 2.0))) * 0.5
	var side: int = int(_clock / 9.0) % 2
	_bolt[side].modulate.a = flash
	_bolt[1 - side].modulate.a = 0.0
	_wet.modulate.a = 0.6 + 0.12 * sin(_clock * 1.7) + 0.2 * StageView.gust(now).x + 0.3 * flash


## The words, the blade, the lights on them, the fighters, as they are now.
func _step() -> void:
	_shown = true
	_stale = false
	for r: Array in _rows:
		var b: Button = r[0]
		var s: Sprite2D = r[1]
		s.visible = b.is_visible_in_tree()
		if not s.visible:
			continue
		var n: int = clampi(int((_t - r[3]) / 2.0), -1, IN.size() - 1)
		_put(s, b.text.to_upper() + ("-" if b.disabled else "+" if b == _on else ""), r[2])
		s.position.x += IN[maxi(n, 0)]
		s.modulate = Color(Color.WHITE if b == _on else CALM, (n + 1.0) / IN.size())
		s.material = _sharp
	_name.material = _sharp
	var pass_at: float = fmod(_clock * 60.0, NAME_EVERY)
	if pass_at < NAME_PASS and _title == null and not Transition.reduced:
		_name.material = _shimmer
		_shimmer.set_shader_parameter("band", floorf(lerpf(60.0, 380.0, pass_at / NAME_PASS)))
		_shimmer.set_shader_parameter("wide", 0.6)
	_strike()
	for m: Man in _men.get_children():
		m.show_tick(int(_t - m.born), float(_fade) / FADE)
	_text.queue_redraw()


## One held drawing on for who stands there: they sink into the mist, and the next come out of it once the choice rests.
func _mist() -> void:
	if _scene in ["online", "join"] and _want in ["online", "join"]:  # the same two: the friend steps out of the dark, or back
		_scene = _want
		(_men.get_child(0) as Man).dark = CAST[_want][0][4]
	if _scene != _want:
		_fade = maxi(_fade - 2, 0)
		if _fade == 0 and _t - _since >= REST:
			_enter()
	elif _fade < FADE and _come(16, 1) == 1.0:
		_fade += 1


## The blade under the chosen word: it is there at once and shoots out to its point, and one light runs over the letters.
func _strike() -> void:
	var to := _blade_to(_on) if _on != null else Vector2.ZERO
	_blade.visible = to.x > 0.0
	_warm.visible = _blade.visible
	if not _blade.visible:
		return
	var row: Array = _rows.filter(func(r: Array) -> bool: return r[0] == _on)[0]
	var n: float = 1.0 if Transition.reduced else clampf((_t - maxf(_since, row[3]) + 1.0) / STRIKE, 0.0, 1.0)
	n = 1.0 - pow(1.0 - n, 2.0)
	var at := Vector2(to.x * lerpf(0.5, 1.0, n), to.y).round()
	_blade.region_rect = Rect2(CloseView.BLADE.get_width() - at.x, 0, at.x, CloseView.BLADE.get_height())
	_blade.position = Vector2(0, at.y - 4.0)
	_blade.offset.y = roundf(_drop * (1.0 - n))
	_warm.position = Vector2(0, at.y - 82.0 + _blade.offset.y)
	_warm.scale = Vector2(at.x * 1.25 / 64.0, 1.0)
	var g: float = (_t - maxf(_since, row[3]) - 4.0) / GLINT
	if g >= 0.0 and g <= 1.0 and not Transition.reduced:
		row[1].material = _light
		_light.set_shader_parameter("band", floorf(lerpf(X, to.x + 160.0, g)))


## [how far the blade under `b` reaches, its row]; nothing under a small word.
func _blade_to(b: Button) -> Vector2:
	for r: Array in _rows:
		if r[0] == b and is_instance_valid(b) and b.is_visible_in_tree():
			return Vector2(X + cut("words")[b.text.to_upper() + "+"][6] + 74.0, r[2] + 8.0)
	return Vector2.ZERO


## The wanted fighters take the place of the ones who left.
func _enter() -> void:
	for m in _men.get_children():
		_men.remove_child(m)
		m.queue_free()
	_scene = _want
	for who: Array in CAST[_scene]:
		var m := Man.new(who)
		m.born = _t - who[5]
		_men.add_child(m)


## A small gold point with a number on it.
func _point(x: float, y: float, many: String) -> void:
	var wide: float = maxf(PixelLetters.ROUND.size() * PixelLetters.DOT, PixelLetters.wide(many) + 12.0)
	for k in PixelLetters.ROUND.size():
		var less: float = ceilf((PixelLetters.ROUND.size() - PixelLetters.ROUND[k]) / 2.0) * PixelLetters.DOT
		_text.draw_rect(Rect2(x + less, y + k * PixelLetters.DOT, wide - 2.0 * less, PixelLetters.DOT), PixelLetters.GOLD_LIT if k < 2 else PixelLetters.GOLD_LOW if k > 11 else PixelLetters.GOLD)
	PixelLetters.say(_text, x + (wide - PixelLetters.wide(many)) / 2.0, y + 9.0, many, PixelLetters.EDGE, PixelLetters.GOLD)


## The small words, in the pixel letters.
func _write() -> void:
	if error != "":
		CloseView.say(_text, X, NOTE_Y, error, ERROR)
	else:
		CloseView.say(_text, X, NOTE_Y, note, CloseView.QUIET)
	for r: Array in _rows:
		if r[0].text == "Online" and offline != "" and r[0].is_visible_in_tree():
			CloseView.say(_text, X + cut("words")["ONLINE+"][6] + 18.0, r[2] - 12.0, offline, DIM)
		if apart and r[0].text in ["Host", "Join"] and r[0].is_visible_in_tree():
			CloseView.say(_text, X + cut("words")["HOST+"][6] + 18.0, r[2] - 12.0, "Online" if offline == "" else offline, CloseView.QUIET if offline == "" else DIM)
		if r[0].text == "Profile" and news > 0 and r[0].is_visible_in_tree():
			_point(X + cut("words")["PROFILE+"][6] + 18.0, r[2] - 15.0, str(news))
	for b in quiet:
		if not b.is_visible_in_tree():
			continue
		var from: float = b.position.x + 13.0
		CloseView.say(_text, from, FOOT_Y, b.text, Tempest.PLAQUE_INK if b == _on else MapScreen.CALM)
		if b == _on:
			CloseView.edge(_text, from - 14.0, from + MapScreen._width(b.text) + 14.0, 533.0)
	if code != null and code.is_visible_in_tree():
		CloseView.say(_text, X, code.position.y - 17.0, "Friend's code", Tempest.PLAQUE_INK if code.has_focus() else CloseView.QUIET)
		CloseView.edge(_text, X, X + 230.0, code.position.y + 40.0)
	CloseView.hints(_text, 920.0, FOOT_Y, back_word, 0.0, go_word)


## One fighter on the stones, in his own drawings and the Causeway's light, with his mirror image before him.
class Man:
	extends Node2D

	var born := 0.0  # the frame his acts began
	var dark := 0.0  # how much of the mist's dark is to be on him; it comes and goes in steps
	var _is := 0.0
	var _who: Array
	var _body := Sprite2D.new()
	var _shade := Lighting.Shade.new()
	var _cell := -1
	var _k := -1.0

	func _init(who: Array) -> void:
		_who = who
		dark = who[4]
		_is = dark
		texture_filter = TEXTURE_FILTER_NEAREST  # his mirror image
		position = Vector2(who[1], FAR if who[4] > 0.0 else STAND)
		scale.x = -1.0 if who[3] else 1.0
		_body.texture = MEN
		_body.texture_filter = TEXTURE_FILTER_LINEAR
		_body.centered = false
		_body.region_enabled = true
		var light: Dictionary = Lighting.of("dusk").duplicate()
		if who[4] > 0.0:
			light["rim_strength" if Lighting.level() == Lighting.OFF else "key_strength"] = 0.5
		_body.material = FramePlayer.light_material(light)
		_mat("form_map", FORMS)
		_mat("form_size", FORMS.get_size())
		var zoom: float = MenuScene.cut("men").zoom[who[0]]
		_mat("zoom", zoom)
		_shade.tone("dusk", Lighting.level() == Lighting.FULL)
		_shade.scale = Vector2.ONE / zoom  # it counts in game px
		add_child(_shade)
		add_child(_body)

	func _mat(key: String, v: Variant) -> void:
		(_body.material as ShaderMaterial).set_shader_parameter(key, v)

	## `k`: how far he is out of the mist, 0 to 1.
	func show_tick(t: int, k: float) -> void:
		if k != _k or _is != dark:
			_k = k
			_is = move_toward(_is, dark, 0.15)
			_body.modulate.a = k
			_shade.modulate.a = k
			var air: Color = Color("6e4844").lerp(MIST, k)
			_mat("haze", Color(air, maxf(_is, 0.8 * (1.0 - k))))
			queue_redraw()
		var now: int = cell_at(_who[0], _who[2], t)
		if now == _cell:
			return
		_cell = now
		var c: Array = MenuScene.cut("men").cells[now]
		_body.region_rect = Rect2(c[0], c[1], c[2], c[3])
		_body.offset = -Vector2(c[4], c[5])
		_mat("ground", Vector2(c[0] + c[4], c[1] + c[5]))
		_shade.show_of(MEN, _body.region_rect, _body.offset, MenuScene.cut("men").zoom[_who[0]], false)
		(_shade.material as ShaderMaterial).set_shader_parameter("lean", _shade.lean * scale.x)  # it is mirrored with him, the light is not
		queue_redraw()

	## His drawing at tick t of his acts, which go round.
	static func cell_at(who: String, acts: Array, t: int) -> int:
		var anims: Dictionary = MenuScene.cut("men").anims
		var long := 0
		for turn in 2:
			var at: int = posmod(t, maxi(long, 1))
			long = 0
			for act: Array in acts:
				var e: Dictionary = anims[who + "/" + act[0]]
				var from: int = act[2] if act.size() > 2 else 0
				var slow: int = act[3] if act.size() > 3 else 1
				var one: int = (int(e.len) - from) * slow
				if turn == 1 and at < long + one * act[1]:
					var tick: int = from + (at - long) % one / slow
					var n := 0
					while n + 1 < e.at.size() and tick >= e.at[n + 1]:
						n += 1
					return e.cells[n]
				long += one * act[1]
		return 0

	## His mirror image on the wet stones, fainter to their edge, broken in streaks.
	func _draw() -> void:
		if _cell < 0 or _who[4] > 0.0:
			return
		var c: Array = MenuScene.cut("men").cells[_cell]
		CloseView.mirror(self, MEN, Rect2(c[0], c[1], c[2], c[3]), -Vector2(c[4], c[5]), c[6], EDGE - position.y, 1.0, _k)
