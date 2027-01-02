class_name TitleScreen
extends CanvasLayer
## The title (the owner's direction B, made calm: "more subtle"; then "the new Causeway map. The new fighters fighting
## each other"): the Causeway as in a fight, recorded CPU matches on it, drawn by the
## fight's own StageView and Lighting, the camera still, the logo with
## the light running over it (view/title_shine.gd), and a gently pulsing PRESS START. Any key, click or pad button goes on to the menu, on a blade drawn into a clash. view/main.gd opens it first.

signal start

const MAP := "causeway"
const DOWN := 26.0  # px the map stands lower than in a fight seen whole: more sky for the name, PRESS START just under the deck
const BLOODY := "han_vanguard_chief"  # ends in a finishing blow: not for who has those or the blood off
## The close picture's own light in the clouds (view/menu_scene.gd): the menu's, the map here has its own.
const LIT: Texture2D = preload("res://art/ui/bg/title_lit.png")  # the plate's clouds alight from within, 320 rows, over its wet deck's shine
const LIT_SKY := 320

var _t := 0.0
var _press := CloseView.word("PRESS START", 30, "metal", 480.0, 475.0, true)
var _warm := Node2D.new()  # the light behind it
var _place := Node2D.new()
var _stage := StageView.new()  # the map as a fight shows it: the same picture, sea, rain and light
var _lighting := Lighting.new()
var _rain: Array[TitleRain] = [TitleRain.new(), TitleRain.new(), TitleRain.new()]  # behind the bridge, where it lands, before everything; the map has its own between
var _still := false  # what lives of the map (its sea, its moving clouds: 40 MB) is not here yet: it stands still
var _alive: Array = []  # it is here, and goes to the graphics card a picture at a time before it is shown
static var _plates: Array = []  # the map's still pictures, kept: a title opens on them at once
var _duel: Duel
var _pair := -1  # which of PAIRS fights now
var _from := 0  # the frame it began on

## The fight behind the logo (the owner: "this should be animated where they are fighting in the backround", then
## "record a real cpu fight to use"): real CPU matches recorded by tools/art/ui/record_duel.gd and cut out by pack_duel.py,
## played back here on the bridge at the card's size, one pair after the other, fading out and in at the seam. The first is
## read under the loading page, every other beside the game: read as the title opened, all of them held it for 1.5 s in a browser.
const PAIRS: PackedStringArray = ["legionary_huscarl", "ronin_knight", "han_vanguard_chief", "impi_monk"]
const DIR := "res://art/ui/title/"
const SEAM := 24  # frames of fade out and in where one pair makes way for the other
## The owner on the press: "the sounds of ching of like two swords". The file may not be in git (its licence): without it, the menu's own sound.
const START := "res://art/sfx/own/ui_start_0.wav"
const CLASH := 2  # frames from the press to its clash: the light crosses the name there
const LEAVE := 9  # and to the change of screen, which the ring outlasts; a second press goes at once
var _shine: TitleShine
static var _task := -1  # a fight that arrived behind the title (view/packs.gd) is being read, beside the game
static var _came: Array = []  # what it read. Both outlive a title left meanwhile; the pictures do not, if no title is up by then
static var _kept := {}  # a fight's path: its recording, parsed once a run (Duel.words). Nobody changes it
static var _first: Array = []  # the first fight as read, its pictures too (20 MB): every title opens on it at once
static var _stop := false  # the title is being left: no more pictures go to the graphics card under the glide
const LATER := 4.0  # s the first fight runs before the others are read
static var _up := 0  # how many titles there are
static var reading := false  # a thread reads a fight now, also when its title has gone: no pack is mounted meanwhile (view/packs.gd)
var _pressed := -1  # the frame of the press; -1: none yet
var _gone := false
var _column := VBoxContainer.new()  # the name
var under: CanvasLayer = null  # the menu that waits under it: not drawn while the title covers it, but for its first pictures
const WARM := 10
var _frames := 0
var level := Lighting.level()  # the light it was built for
var _less := false  # let_go: what only a title on the screen needs is given back
var _shown := -1  # the frame that is drawn now: a screen faster than the fight draws none twice


func _init() -> void:
	_up += 1
	layer = 10
	add_to_group(&"cover")  # the focus sweep stays off the menu waiting under it (Tempest.FocusSweep.covered)
	_place.position.y = DOWN
	add_child(_place)
	var pixels := ShaderMaterial.new()
	pixels.shader = preload("res://view/sharp_pixels.gdshader")
	_stage.living = not Lighting.off.has("living")
	_stage.material = pixels
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_place.add_child(_stage)
	for k in 3:
		_rain[k].depth = [TitleRain.Depth.SKY, TitleRain.Depth.LAND, TitleRain.Depth.NEAR][k]
	_place.add_child(_rain[0])
	_lighting.grade = pixels
	_place.add_child(_lighting)
	_still = not _first.is_empty() or Packs.coming("map/" + MAP)  # read as the title opens again, the sea alone held it
	Packs.hurry("map/" + MAP)
	_stage.show_stage(MAP, true, _still)
	if _plates.is_empty():
		_plates = StageView.layers(MAP, StageView.TRIAL_LOOKS, true, true).map(func(l: Dictionary) -> Texture2D: return load(StageView.DIR % MAP + String(l.file)))
	_stage.look(Rect2(0, -DOWN, 960, 540))
	_lighting.show_stage(MAP, _stage.stage)
	_duel = Duel.new()
	_duel.lighting = _lighting
	_place.add_child(_duel)
	_place.add_child(_rain[1])
	add_child(_rain[2])
	if _first.is_empty():  # the game starts, under the loading page
		_first = Duel.read(DIR + PAIRS[0], [])
	_duel.take(_first)
	_next()
	_from = -SEAM  # the men stand there in the first picture: no fading in
	_column.position = Vector2(0, 62)
	_column.size = Vector2(960, 0)
	add_child(_column)
	Tempest.logo(_column, 62)
	_shine = TitleShine.new(_column)
	_warm.material = MenuFx.additive()
	_warm.draw.connect(func() -> void:
		var breath: float = 0.5 + 0.5 * cos(_t * TAU / 2.4)
		MenuFx.glow(_warm, Vector2(480, 464), Vector2(520, 110), MenuFx.EMBER, 0.24 + 0.22 * breath))
	_warm.show_behind_parent = true
	_warm.position = -_press.position
	_press.add_child(_warm)
	if touch_only():  # a phone: say so before anyone tries to play with a thumb (attack audit #72)
		var note := Label.new()
		note.text = "Bloodlines needs a keyboard or a gamepad"
		note.add_theme_font_size_override("font_size", 15)
		note.add_theme_color_override("font_color", Tempest.MUTED)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.position = Vector2(0, 492)
		note.size = Vector2(960, 20)
		add_child(note)
	add_child(_press)


## The menu has come in: it waits under it as it is, hidden and still. Built anew, each way back to it stopped the picture.
func away() -> void:
	hide()
	set_process(false)
	set_process_input(false)
	if is_in_group(&"cover"):
		remove_from_group(&"cover")
	if _column.get_parent() != self:  # view/menu_scene.gd arrive() took it
		_column.reparent(self, false)
		move_child(_column, 2)


## And it is the title again, over the menu `under`.
func back() -> void:
	add_to_group(&"cover")
	_column.modulate.a = 1.0
	_shine.show()
	_duel._world.show()
	for c in get_children():
		if c is CanvasItem:
			c.show()
	_pressed = -1
	_gone = false
	_stop = false
	_less = false
	_frames = 0
	_shown = -1
	if PAIRS[_pair] == BLOODY and not Finisher.shows():
		_next()
	show()
	set_process(true)
	set_process_input(true)
	_ready()


## A fight or a select is up: the sea and every fight but the first go (over 200 MB); they are read again behind the title.
func let_go() -> void:
	if _less or reading:
		return
	_less = true
	settle()
	_alive = []
	_still = true
	_stage.show_stage(MAP, true, true)
	_stage.look(Rect2(0, -DOWN, 960, 540))
	_duel.forget(DIR + PAIRS[0])
	_pair = -1
	_next()
	_from -= SEAM


func _ready() -> void:
	Music.follow("title", null, 0)  # the title theme from the first frame (view/music.gd)


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	_up -= 1
	if _up == 0 and not reading:
		_came = []
	_draw_under(true)


## Only the drawing: for the nodes the menu is there, its buttons and its focus too.
func _draw_under(on: bool) -> void:
	if is_instance_valid(under):
		for n in under.get_children():
			if n is CanvasItem:
				RenderingServer.canvas_item_set_visible(n.get_canvas_item(), on and n.visible)


## The next pair comes on, of those that are here: the first always is.
func _next() -> void:
	for _k in PAIRS.size():
		_pair = (_pair + 1) % PAIRS.size()
		if _duel.has(DIR + PAIRS[_pair]) and (PAIRS[_pair] != BLOODY or Finisher.shows()):
			_from = int(_t * 60.0)
			_duel.turn(DIR + PAIRS[_pair])
			return


## Reads the fights, one at a time and beside the game: the rain goes on. One that is read has its turn at the next
## change-over.
func _take_in() -> void:
	if not _alive.is_empty() and Transition.fresh.is_empty() and _pressed < 0:
		_still = false
		_stage.show_stage(MAP, true, false, true)
		_stage.look(Rect2(0, -DOWN, 960, 540))
		_stage.at_frame(int(_t * 60.0))
		_alive = []  # the map holds them now
	if _task < 0:
		if _still and _alive.is_empty() and _pressed < 0 and not Packs.coming("map/" + MAP):
			reading = true
			_stop = false
			_task = WorkerThreadPool.add_task(_read_map)
			return
		if _t < LATER or _pressed >= 0:
			return
		for pair in PAIRS:
			if not _duel.has(DIR + pair) and not Packs.coming("title/" + pair):
				reading = true
				_stop = false
				_task = WorkerThreadPool.add_task(_read_beside.bind(DIR + pair, _kept.get(DIR + pair, [])))
				return
	elif WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		if _came.is_empty():  # no title was up as it came, or it was being left
			return
		if _came[0] == MAP:
			_alive = _came[1]
			_alive.map(Transition.read)
			_came = []
			return
		_duel.take(_came)
		for t: Texture2D in [_came[2], _came[4]] + _came[3].values() + _came[1][5].slice(1):  # drawn once now, not first at the change-over
			Transition.read(t)
		_came = []


## Waits for the fight being read: the game must not close under its thread.
static func settle() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	_came = []


static func _read_map() -> void:
	var got: Array = []
	for l: Dictionary in StageView.layers(MAP):
		if l.has("loop"):
			got.append(StageView.DIR % MAP + String(l.file))
	got.append_array(StageView.living_files(MAP, true))
	for k in got.size():
		if _stop or _up == 0:
			break
		got[k] = load(got[k])
		OS.delay_msec(Duel.REST)
	_came = [] if _stop or _up == 0 else [MAP, got]
	reading = false


static func _read_beside(path: String, kept: Array) -> void:
	_came = Duel.read(path, kept, true)
	reading = false
	if _up == 0:
		_came = []


func _process(delta: float) -> void:
	_t += delta
	_take_in()
	var now: int = int(_t * 60.0)
	if now - _from >= _duel.ticks.size():
		_next()
	var n: int = now - _from
	_duel.modulate = Color(1, 1, 1, clampf(minf(n, _duel.ticks.size() - 1 - n) / float(SEAM), 0.0, 1.0))
	_duel.show_tick(n)
	_frames += 1
	if _frames == 2 and under is Menu:  # its words and men take their places now and are drawn once, not first as the title goes
		(under as Menu).scene._process(0.0)
	if _frames == WARM:
		_draw_under(false)
	if now != _shown:
		_shown = now
		_stage.at_frame(now)
		_rain[1].men = _duel.shed() if _duel.modulate.a == 1.0 else []
		for r in _rain:
			r.at(now)
		_press.modulate.a = 0.88 + 0.12 * cos(_t * TAU / 2.4)  # a slow breath, 2.4 s
		_warm.queue_redraw()
		_shine.at(now, _pressed + CLASH if _pressed >= 0 else -1)
	if _pressed >= 0 and now - _pressed >= LEAVE:
		_leave()


func _input(event: InputEvent) -> void:
	if _gone or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_F11:
		return  # full screen, main.gd's (attack audit #68)
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton:  # a finger is a mouse button too
		get_viewport().set_input_as_handled()
		if _pressed >= 0:
			_leave()
			return
		_pressed = int(_t * 60.0)
		_stop = true
		if ResourceLoader.exists(START):
			Sfx.ui(START)
		else:
			Tempest.Sound.play("click")


func _leave() -> void:
	if not _gone:
		_gone = true
		_stop = true
		_draw_under(true)
		start.emit()  # main.gd's transition (a far bolt, the veil draining like rain) takes it to the menu


## True on a web page with a touchscreen and no fine pointer: a phone or a tablet, not a touch laptop.
static func touch_only() -> bool:
	if not OS.has_feature("web") or not DisplayServer.is_touchscreen_available():
		return false
	return bool(JavaScriptBridge.eval("window.matchMedia('(pointer: fine)').matches === false"))


## A recorded fight: what the game showed of it, piece by piece, in the game's own view px and order (tools/art/ui/record_duel.gd _seen()).
class Duel:
	extends Node2D
	enum Kind { PLAIN, LIT, STRIPE, GLOW, SPENT }  # record_duel.gd's: the material a piece has in the fight
	const GORE: Texture2D = preload("res://art/fx/gore_all.png")
	const REST := 34  # ms: two pictures of the game
	const BUBBLE := preload("res://art/shaders/shield_bubble.gdshader")
	const TWINKLE := preload("res://art/fx/shield_twinkle.png")
	const RIPPLE := preload("res://art/fx/shield_ripple.png")
	var cells: Array = []  # [x, y, w, h, ground x, ground y, view px a texel, scale] in the picture; with a ninth, in that sheet of the effects
	var ticks: Array = []  # [pieces under the shield bubbles, over them, the rest]: pieces [cell, x, y (x10), scale x, y (x1000), turn (x100), tint, kind, its two numbers]
	var tex: Texture2D
	var _tints: Array = []
	var _wakes: Array = []
	var _rules: Array = []
	var _read := {}  # a pair's path: [its cells, ticks, tints, picture, wakes, rules, chain, blood on the floor, sheets, light map, where rain bounces off]
	var _was := {}  # layer: the pieces it shows now, so that only what changed is set
	var _tick := -1
	var forms: Texture2D  # the fighters' light maps, a quarter of the picture; null: a fight recorded without
	var _open: Array = []  # of each cell: [x, y, ...], points of its upper outline from its ground point (tools/art/ui/pack_duel.py)
	var _light: ShaderMaterial = FramePlayer.light_material(Lighting.of(MAP))
	var lighting: Lighting
	const FLOOR := 400.0  # view px: the deck's walking line
	var _floors: Array = []  # the pieces of blood that lay on the floor, each time it changed
	var _animals := {}  # the spirit animals under way, by their number: MoveFx keeps their way in them
	var _shades := Node2D.new()  # the shadows of the fighters' own drawings
	var _lies := Node2D.new()  # the blood on the floor, all of it in one go: a sprite each took the graphics card 50 goes
	var _under := Node2D.new()  # a sprite a piece, made as they are first needed
	var _over := Node2D.new()
	var _world := Node2D.new()  # world px: the broken ground and the bubbles
	var _chain: Node2D = null  # this pair's flying chain (ChainView), hung on its man's piece
	var _moving := MoveFx.new(null)  # it draws the wakes and bursts, as in the fight
	var _broken: Array = []

	func _init() -> void:
		_moving.remove_child(_moving.back)
		_world.draw.connect(_ground)
		_lies.draw.connect(_floor)
		_lies.texture_filter = TEXTURE_FILTER_LINEAR
		for n: Node2D in [_moving.back, _lies, _shades, _under, _world, _over, _moving]:
			add_child(n)
		for n: Node2D in [_moving.back, _world, _moving]:
			n.scale = Vector2(2, 2)
		for k in 2:
			var b := ColorRect.new()
			var m := ShaderMaterial.new()
			m.shader = BUBBLE
			m.set_shader_parameter("twinkle", TWINKLE)
			m.set_shader_parameter("ripple", RIPPLE)
			b.material = m
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_world.add_child(b)

	func has(path: String) -> bool:
		return _read.has(path)

	## A pair's files, read and made ready: [its path, its recording, its picture, its sheets, its light map]. `kept`: the recording
	## from before. Touches no node, so any thread may; `beside` the game it rests after each picture, or the graphics card
	## gets them all at once.
	static func read(path: String, kept: Array, beside := false) -> Array:
		var got: Array = words(path) if kept.is_empty() else kept
		var of := []
		for file: String in [path + ".png", path + "_light.png"] + got[7].values():
			if beside and TitleScreen._stop:
				return []
			of.append(load(file) if ResourceLoader.exists(file) else null)
			if beside:
				OS.delay_msec(REST)
		for r: Dictionary in got[4]:  # the animals' grains: made at the first one they stopped the fight
			var how: Dictionary = MoveFx.told.get("spirits", {}).get(r.get("spirit", ""), {})
			if beside and TitleScreen._stop:
				return []
			if how.has("gait") and not Beast.made(how, MoveFx._rich()):
				Beast.grains(how, MoveFx._rich())
				if beside:
					OS.delay_msec(REST)
		var own := {}
		for name: String in got[7]:
			own[name] = of[2 + got[7].keys().find(name)]
		return [path, got, of[0], own, of[1]]

	static func words(path: String) -> Array:
		var got: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path + ".json"))
		for w: Dictionary in got.wakes:
			w.points = w.points.map(func(p: Array) -> Vector3: return Vector3(p[0] / 20.0, p[1] / 20.0, p[2]))
		for c: Array in got.cells:
			if c.size() > 8:
				c[8] = load(c[8])  # the game has it already (Effects.sheets)
		var chain: Array = []
		if got.get("chain", "") != "":
			var at := "res://art/frames/%s/chain." % got.chain
			chain = [JSON.parse_string(FileAccess.get_file_as_string(at + "json")), load(at + "png")]
		var lie: Array = got.get("floors", []).map(func(f: Array) -> Array: return f.map(func(k: float) -> Array: return got.stains[int(k)]))
		return [got.cells, got.ticks, got.tints.map(func(hex: String) -> Color: return Color(hex)), got.wakes, got.rules, chain, lie, got.get("sheets", {}), got.get("shed", [])]

	func take(got: Array) -> void:
		if not has(got[0]):
			var w: Array = got[1]
			TitleScreen._kept[got[0]] = w
			_read[got[0]] = [w[0], w[1], w[2], got[2], w[3], w[4], _hung(w[5]), w[6], got[3], got[4], w[8]]

	func _hung(chain: Array) -> Node2D:
		if chain.is_empty():
			return null
		var made := ChainView.new(chain[0], chain[1])
		made.set_light(_light)
		made.visible = false
		add_child(made)
		return made

	func turn(path: String) -> void:
		var got: Array = _read[path]
		cells = got[0]
		ticks = got[1]
		_tints = got[2]
		tex = got[3]
		_wakes = got[4]
		_rules = got[5]
		if _chain != null:
			_chain.visible = false
		_chain = got[6]
		_floors = got[7]
		if got[8].keys().any(func(name: String) -> bool: return not _moving.sheets.has(name)):  # they came in with this fight, behind the title
			_moving.sheets = MoveFx.listed(true)
		for name: String in got[8]:
			if _moving.sheets.has(name):
				_moving.sheets[name].tex = got[8][name]
		forms = got[9]
		_open = got[10]
		_animals.clear()
		_was.clear()
		_tick = -1
		lighting.forget()

	## Every fight but `first` goes, with the sprites that hold its pictures.
	func forget(first: String) -> void:
		turn(first)
		if _chain != null:
			_chain.reparent(self, false)
		for on: Node2D in [_under, _over, _shades]:
			for c in on.get_children():
				c.free()
		for path: String in _read.keys():
			if path != first:
				for name: String in _read[path][8]:
					if _moving.sheets.has(name) and not _read[first][8].has(name):
						_moving.sheets[name].tex = null
				if is_instance_valid(_read[path][6]):
					_read[path][6].queue_free()
				_read.erase(path)

	## Where the rain finds the two now, view px: a list a fighter's piece.
	func shed() -> Array:
		var out: Array = []
		for p: Array in _was.get(_shades, []):
			var on := PackedVector2Array()
			if p[0] < _open.size():
				var by := Transform2D(p[5] / 100.0, Vector2(p[3], p[4]) / 1000.0 * cells[p[0]][7], 0.0, Vector2(p[1], p[2]) / 10.0)
				var of: Array = _open[p[0]]
				for k in range(0, of.size(), 2):
					on.append(by * Vector2(of[k], of[k + 1]))
			out.append(on)
		return out

	func show_tick(n: int) -> void:
		if n == _tick:  # a screen faster than the fight
			return
		_tick = n
		if _chain != null:
			_chain.visible = false
		var lie: Array = _floors[ticks[n][2].floor] if not _floors.is_empty() else []
		if not is_same(_was.get(_lies), lie):
			_was[_lies] = lie
			_lies.queue_redraw()
		_show(_under, ticks[n][0])
		_show(_over, ticks[n][1])
		_cast(ticks[n][0] + ticks[n][1])
		var rest: Dictionary = ticks[n][2]
		_moving._clock = n
		_moving._wakes.clear()
		for w: Array in rest.get("wakes", []):
			var of: Dictionary = _wakes[w[0]]
			if _moving.sheets.has(_rules[w[5]].sheet):
				_moving._wakes[w[0]] = {rule = _rules[w[5]], points = of.points.slice(w[1], w[2]), off = w[3], live = w[4] > 0, side = of.side}
		_moving._men.assign(rest.get("men", []).map(func(p: Array) -> Vector2: return Vector2(p[0], p[1])))
		_moving._bursts.clear()
		var were := _animals
		_animals = {}
		for b: Array in rest.get("bursts", []):
			if _moving.sheets.has(_rules[b[0]].sheet):
				_moving._bursts.append({rule = _rules[b[0]], at = Vector2(b[1], b[2]) / 20.0, side = b[3], age = b[4], colour = Color(b[5]), turn = b[6], over = b[7] > 0})
				if b[8] >= 0:
					_moving._bursts[-1].frame = b[8]
				if b.size() > 9:
					_moving._bursts[-1].merge(b[9], true)
				if b.size() > 9 and b[9].has("n"):
					var now: Dictionary = _moving._bursts[-1]
					if now.has("rest"):
						now.rest = Vector2(now.rest[0], now.rest[1])
					now.who = int(now.who)
					var one: Dictionary = were.get(now.n, now)
					one.merge(now, true)
					_moving._bursts[-1] = one
					_animals[now.n] = one
		_moving.queue_redraw()
		_moving.back.queue_redraw()
		_moving.ghosts.queue_redraw()
		_broken = rest.get("ground", [])
		_world.queue_redraw()
		var bubbles: Array = rest.get("bubbles", [])
		for k in 2:
			var c: ColorRect = _world.get_child(k)
			c.visible = k < bubbles.size() and modulate.a == 1.0  # its glass knows no fading: it waits for the seam's end
			if c.visible:
				var b: Array = bubbles[k]
				c.position = Vector2(b[0], b[1])
				c.size = Vector2(b[2], b[2])
				var m := c.material as ShaderMaterial
				for key: String in b[3]:
					m.set_shader_parameter(key, b[3][key] if key in ["px", "health"] else int(b[3][key]))
				m.set_shader_parameter("colour", Vector3(b[4][0], b[4][1], b[4][2]))
				m.set_shader_parameter("hit_dir", Vector2(b[5][0], b[5][1]))
		_relit(n, rest)

	## The fight's own light on the two, the deck and the map: what each threw and where a blow landed is in the recording.
	func _relit(n: int, rest: Dictionary) -> void:
		var hits: Array[Dictionary] = []
		for h: Array in rest.get("hits", []):
			hits.append({type = "hit", x = h[0], y = h[1], damage = h[2], hitlag = h[3]})
		lighting.heard(hits, n)
		var thrown := {}
		for l: Array in rest.get("lights", []):
			thrown[l[0]] = {src = l[0], at = Vector2(l[1], l[2]) / 10.0, colour = Color(l[3]), strength = l[4], reach = l[5], own = l[6] > 0, flicker = l[7] > 0}
		var bodies: Array = []
		for on: Node2D in [_under, _over]:
			for s: Sprite2D in on.get_children():
				if s.visible and s.has_meta("kind_%d" % Kind.LIT) and s.material == s.get_meta("kind_%d" % Kind.LIT):
					bodies.append([s.material, s.position])
		var leans: Array = lighting.replay(thrown, bodies, n)
		for k in leans.size():
			if not is_nan(leans[k]):
				(_shades.get_child(k).material as ShaderMaterial).set_shader_parameter("lean", leans[k])

	## The shadow of every drawing in the map's light, flat on the bridge.
	func _cast(pieces: Array) -> void:
		var lit: Array = pieces.filter(func(p: Array) -> bool: return p.size() > 7 and int(p[7]) == Kind.LIT)
		var was: Array = _was.get(_shades, [])
		_was[_shades] = lit
		for k in range(_shades.get_child_count(), lit.size()):
			var made := Lighting.Shade.new()
			made.tone(MAP, Lighting.level() == Lighting.FULL)
			_shades.add_child(made)
		for k in _shades.get_child_count():
			var s: Lighting.Shade = _shades.get_child(k)
			s.visible = k < lit.size()
			if s.visible and (k >= was.size() or was[k] != lit[k]):
				var p: Array = lit[k]
				var c: Array = cells[p[0]]
				s.position = Vector2(p[1] / 10.0, FLOOR).round()
				s.show_of(c[8] if c.size() > 8 else tex, Rect2(c[0], c[1], c[2], c[3]), -Vector2(c[4], c[5]), absf(p[3]) / 1000.0 * c[7], p[3] < 0,
						minf(p[2] / 10.0 - s.position.y, 0.0))

	func _show(on: Node2D, pieces: Array) -> void:
		var was: Array = _was.get(on, [])
		if _was.has(on) and is_same(was, pieces):
			return
		_was[on] = pieces
		for k in range(on.get_child_count(), pieces.size()):
			var made := Sprite2D.new()
			made.centered = false
			made.region_enabled = true
			made.texture_filter = TEXTURE_FILTER_LINEAR
			on.add_child(made)
		for k in on.get_child_count():
			var s: Sprite2D = on.get_child(k)
			s.visible = k < pieces.size()
			if not s.visible:
				continue
			var p: Array = pieces[k]
			var c: Array = cells[p[0]]
			var old: Array = was[k] if k < was.size() and p.size() <= 10 else []
			if old == p:
				continue
			s.transform = Transform2D(p[5] / 100.0, Vector2(p[3], p[4]) / 1000.0 * c[7], 0.0, Vector2(p[1], p[2]) / 10.0)
			s.modulate = _tints[p[6]]
			if not old.is_empty() and old[0] == p[0] and old.slice(7) == p.slice(7):  # only moved
				continue
			s.texture = c[8] if c.size() > 8 else tex
			s.region_rect = Rect2(c[0], c[1], c[2], c[3])
			s.offset = -Vector2(c[4], c[5])
			_dress(s, p, c)
			if p.size() > 10:
				_chain.reparent(s, false)
				_chain.scale = Vector2.ONE / c[7]  # his piece may be smaller than his drawing, whose texels it goes by
				_chain._row = p[10][0]
				_chain._ball = Vector2(p[10][1], p[10][2])
				_chain.visible = true
				_chain.queue_redraw()
				_chain._behind.queue_redraw()

	## The fight's own material on a piece, one of each kind a sprite, made once.
	func _dress(s: Sprite2D, p: Array, c: Array) -> void:
		var kind: int = int(p[7]) if p.size() > 7 else Kind.PLAIN
		if kind == Kind.PLAIN:
			s.material = null
			return
		if not s.has_meta("kind_%d" % kind):
			var made := ShaderMaterial.new()
			match kind:
				Kind.LIT:
					made = _light.duplicate()
				Kind.STRIPE:
					made = Stripes.lit(_light)
				Kind.GLOW:
					made.shader = Aura.EDGE
				Kind.SPENT:
					made.shader = Stripes.SPEND
			s.set_meta("kind_%d" % kind, made)
		var m: ShaderMaterial = s.get_meta("kind_%d" % kind)
		s.material = m
		match kind:
			Kind.LIT, Kind.STRIPE:
				m.set_shader_parameter("zoom", c[6])
				m.set_shader_parameter("ground", Vector2(c[0] + c[4], c[1] + c[5]))
				m.set_shader_parameter("sunk", p[9])
				if kind == Kind.LIT:
					m.set_shader_parameter("form_map", forms)
					m.set_shader_parameter("form_size", forms.get_size() if forms != null and c.size() <= 8 else Vector2.ZERO)
			Kind.GLOW:
				m.set_shader_parameter("box", Vector4(c[0], c[1], c[2], c[3]))
				m.set_shader_parameter("px", 1.0 / c[6])
				m.set_shader_parameter("line", p[8])
				m.set_shader_parameter("shine", p[9])
			Kind.SPENT:
				Stripes.go(m, int(p[8]))

	func _floor() -> void:
		var points := PackedVector2Array()
		var uvs := PackedVector2Array()
		var colours := PackedColorArray()
		var corners := PackedInt32Array()
		for p: Array in _was.get(_lies, []):
			var c: Array = cells[p[0]]
			var by := Transform2D(p[5] / 100.0, Vector2(p[3], p[4]) / 1000.0 * c[7], 0.0, Vector2(p[1], p[2]) / 10.0)
			var first: int = points.size()
			for k in 4:
				var of := Vector2(c[2] * (k % 2), c[3] * (k / 2))
				points.append(by * (of - Vector2(c[4], c[5])))
				uvs.append((Vector2(c[0], c[1]) + of) / GORE.get_size())
				colours.append(_tints[p[6]])
			for k: int in [0, 1, 2, 2, 1, 3]:
				corners.append(first + k)
		if not points.is_empty():
			RenderingServer.canvas_item_add_triangle_array(_lies.get_canvas_item(), corners, points, colours, uvs, PackedInt32Array(), PackedFloat32Array(), GORE.get_rid())

	func _ground() -> void:
		for slab: Array in _broken:
			var points := PackedVector2Array()
			for k in 4:
				points.append(Vector2(slab[2][2 * k], slab[2][2 * k + 1]))
			_world.draw_colored_polygon(points, Color(slab[0]))
			_world.draw_polyline(points, Color(slab[1]), 0.5)
