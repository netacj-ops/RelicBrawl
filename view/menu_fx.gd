class_name MenuFx
## Layered effects for a menu, as the fights have them (the owner, 2026-12-25: "In the menus multi layer fx like the game"):
## Drift, the small things in the air at one depth of three, and Bursts, what an action knocks loose, each made of several
## parts at once: a drawn sheet of the fights' dust, specks, a ring and a glow; and Ribbon, the crimson one a word to press stands on. Small, soft and in the colour given. A screen
## puts a Drift at each depth it wants, one Bursts over its choices, and calls add(). First used by view/fighter_select.gd.
## With reduced motion the air stands empty and a burst is its glow alone; on a slow PC (DrawSize.low) there are fewer specks.

const LIGHT: Texture2D = preload("res://art/ui/select/light.png")  # a soft disc, a thin ring, 128 px each
const EMBER := Color(1.0, 0.56, 0.22)
const PALE := Color(1.0, 0.9, 0.62)
## The fights' ground dust (art/fx/dyn/fx.json): [picture, cell, drawings, the ground point in a cell]; white, two takes under each other.
const SHEETS := {
	"soft": [preload("res://art/fx/dyn/gnd_soft_land.png"), Vector2(49, 23), 19, Vector2(29, 22)],
	"powder": [preload("res://art/fx/dyn/gnd_powder_land.png"), Vector2(60, 35), 23, Vector2(29, 34)],
	"grit": [preload("res://art/fx/dyn/gnd_grit_land.png"), Vector2(66, 12), 13, Vector2(29, 11)]}
const DUST := Color(0.78, 0.68, 0.64)
## An action's parts. dust: [sheet, size, alpha, ticks it waits]. specks: [how many, px a tick to the sides, up at least, up at
## most, what pulls them down, ticks they live]. ring, glow: [px across, ticks, strength].
const PARTS := {
	"lift": {"dust": [["soft", 1.0, 0.5, 0]], "specks": [5, 0.9, 0.6, 1.8, 0.05, 20], "glow": [84, 14, 0.45]},
	"land": {"dust": [["powder", 1.0, 0.55, 2], ["grit", 1.0, 0.9, 0]], "specks": [10, 2.4, 0.8, 3.0, 0.13, 24], "ring": [104, 22, 0.7], "glow": [136, 20, 0.55]},
	"colour": {"specks": [12, 1.6, 0.8, 2.6, 0.02, 34], "glow": [190, 20, 0.35]},
	"join": {"dust": [["powder", 2.0, 0.5, 0], ["soft", 2.0, 0.5, 5]], "specks": [16, 1.8, 1.0, 3.4, 0.03, 40], "glow": [230, 26, 0.4]},
	"snap": {"specks": [14, 3.4, 0.4, 3.2, 0.14, 26], "glow": [110, 12, 0.6]},
	"whoosh": {"specks": [34, 2.6, 2.4, 6.4, 0.05, 56], "ring": [420, 24, 0.5], "glow": [420, 26, 0.5]},
	"embers": {"specks": [12, 0.8, 1.2, 3.2, -0.01, 48], "glow": [120, 22, 0.4]}}


static func additive() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


## A soft light (`ring`: a thin ring) of this size about `at`, on an additive node.
static func glow(on: CanvasItem, at: Vector2, size: Vector2, ink: Color, much: float, ring := false) -> void:
	if much > 0.004:
		on.draw_texture_rect_region(LIGHT, Rect2(at - size / 2.0, size), Rect2(128 if ring else 0, 0, 128, 128), Color(ink, minf(much, 1.0)))


## A speck on the pictures' 2 px grid.
static func speck(on: CanvasItem, at: Vector2, ink: Color) -> void:
	on.draw_rect(Rect2((at / 2.0).round() * 2.0, Vector2(2, 2)), ink)


## What hangs in the air at one depth: ASH far behind, small, pale and slow; EMBERS rising in the middle; a few large soft
## SPARKS near the eye, before everything. They lean against `look` (-1 to 1, where the hand is), the nearer the more.
class Drift:
	extends Node2D

	enum Depth { ASH, EMBERS, SPARKS }
	const MANY: Array[int] = [44, 20, 7]
	const LEAN: Array[float] = [5.0, 16.0, 42.0]
	const LIFE: Array[float] = [900.0, 420.0, 520.0]  # ticks one takes through the room
	const WIND: Array[float] = [-0.12, 0.2, 0.42]
	const WIDE := 1040.0
	var depth: int
	var look := 0.0
	var ink := EMBER
	var strength := 1.0
	var room := Rect2(0, 0, 960, 540)  # they fade over its last 50 px at the head and the foot
	var _t := 0
	var _lean := 0.0

	func _init(which: Depth) -> void:
		depth = which
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		if depth != Depth.ASH:
			material = MenuFx.additive()

	func _physics_process(_delta: float) -> void:
		_t += 1
		_lean += (look - _lean) * 0.05
		queue_redraw()

	func _draw() -> void:
		if Transition.reduced:
			return
		for k in MANY[depth] / (2 if DrawSize.low else 1):
			var a := fposmod(k * 0.618034, 1.0)  # each its own, the same every time
			var b := fposmod(k * 0.754878 + 0.31, 1.0)
			var c := fposmod(k * 0.569840 + 0.73, 1.0)
			var u := fposmod(_t / (LIFE[depth] * (0.7 + 0.6 * b)) + c, 1.0)
			var x: float = a * WIDE + sin(_t * (0.008 + 0.012 * c) + k) * (10.0 + 16.0 * b) + _t * WIND[depth] - _lean * LEAN[depth] * (0.7 + 0.6 * b)
			var y: float = room.position.y + room.size.y * (u if depth == Depth.ASH else 1.0 - u)
			var at := Vector2(fposmod(x, WIDE) - 40.0, y)
			var seen: float = strength * clampf(minf(y - room.position.y, room.end.y - y) / 50.0, 0.0, 1.0)
			match depth:
				Depth.ASH:
					MenuFx.speck(self, at, Color(0.85, 0.72, 0.68, seen * (0.14 + 0.2 * b)))
				Depth.EMBERS:
					MenuFx.speck(self, at, Color(ink.lerp(PALE, c * 0.6), seen * (0.45 + 0.3 * sin(_t * 0.09 + k * 2.0))))
				Depth.SPARKS:
					var size: float = 12.0 + 16.0 * b
					MenuFx.glow(self, at, Vector2(size, size), ink.lerp(PALE, c * 0.5), seen * (0.26 + 0.1 * sin(_t * 0.05 + k)))
					MenuFx.glow(self, at, Vector2(5, 5), PALE, seen * 0.5)


## What the actions knock loose. add() starts one of PARTS; all of it runs by itself and never holds anything up.
class Bursts:
	extends Node2D

	const LIMIT := 12  # at once: the oldest goes
	const LAST := 60  # ticks the longest takes
	var live: Array[Dictionary] = []
	var _t := 0
	var _light := Node2D.new()

	func _init() -> void:
		_light.material = MenuFx.additive()
		_light.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_light.draw.connect(_draw_light)
		add_child(_light)

	func add(what: String, at: Vector2, ink: Color) -> void:
		var specks := []
		var s: Array = PARTS[what].specks
		if not Transition.reduced:
			for k in int(s[0]) / (2 if DrawSize.low else 1):
				specks.append([Vector2(randf_range(-s[1], s[1]), -randf_range(s[2], s[3])), randf_range(0.6, 1.0), ink.lerp(PALE, randf_range(0.2, 0.8))])
		live.append({"what": what, "at": at, "ink": Color(ink, 1.0), "from": _t, "specks": specks, "take": randi() % 2})
		if live.size() > LIMIT:
			live.pop_front()

	func _physics_process(_delta: float) -> void:
		_t += 1
		live = live.filter(func(b: Dictionary) -> bool: return _t - int(b.from) < LAST)
		queue_redraw()
		_light.queue_redraw()

	func _draw() -> void:
		if Transition.reduced:
			return
		for b in live:
			for d: Array in PARTS[b.what].get("dust", []):
				var sheet: Array = SHEETS[d[0]]
				var k: int = (_t - int(b.from) - int(d[3])) / 2
				if k < 0 or k >= int(sheet[2]):
					continue
				var cell: Vector2 = sheet[1]
				var size: float = d[1]
				draw_texture_rect_region(sheet[0], Rect2(b.at - sheet[3] * size + Vector2(0, 8.0 * size), cell * size), Rect2(Vector2(k, b.take) * cell, cell),
						Color(DUST.lerp(b.ink, 0.3), d[2]))

	func _draw_light() -> void:
		for b in live:
			var parts: Dictionary = PARTS[b.what]
			var age: float = _t - int(b.from)
			var g: Array = parts.glow
			if age < g[1]:
				var u: float = age / g[1]
				MenuFx.glow(_light, b.at, Vector2(1.0, 0.8) * float(g[0]) * (0.8 + 0.3 * u), b.ink, g[2] * (1.0 - u) * minf(1.0, (age + 1.0) / 3.0))
			if parts.has("ring") and age < parts.ring[1] and not Transition.reduced:
				var u: float = 1.0 - pow(1.0 - age / parts.ring[1], 3.0)
				MenuFx.glow(_light, b.at, Vector2(1.0, 0.62) * lerpf(24.0, parts.ring[0], u), b.ink, parts.ring[2] * (1.0 - u), true)
			var s: Array = parts.specks
			for p: Array in b.specks:
				var life: float = s[5] * p[1]
				if age < life:
					MenuFx.speck(_light, b.at + p[0] * age * (1.0 - 0.3 * age / life) + Vector2(0, s[4] * age * age), Color(p[2], 1.0 - pow(age / life, 2.0)))


## A crimson ribbon with a word to press on it (the owner: "a ribbon goes ching. And then you click it and it turns on"). `on`: it
## shoots across from the left in ACROSS ticks and snaps tight with a ring of steel, then breathes, a slow glint along its
## gold; off, it whips back out the same way, from wherever it is. press(at) calls `pressed` for a click on it; light() makes it light up.
## 42 px high and as wide as `rect`; nothing waits for it.
class Ribbon:
	extends Node2D

	signal snapped
	const TEX: Texture2D = preload("res://art/ui/select/ribbon.png")  # tools/art/ui/select_pack.py; 2 px a dot, 960 px long
	const HIGH := 42.0
	const ACROSS := 7
	const BIG := 32  # its letters
	var rect: Rect2
	var on := false
	var pressed := Callable()
	var out := 0.0  # 0 away, 1 across
	var _t := 0
	var _tight := -999  # the tick it snapped tight
	var _word: Label
	var _gleam := Node2D.new()

	func _init(where: Rect2, text: String) -> void:
		rect = where
		var sharp := ShaderMaterial.new()
		sharp.shader = CloseView.SHARP
		material = sharp
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_word = CloseView.word(text, BIG, "metal", 0.0, rect.position.y + 32.0)
		_word.hide()
		add_child(_word)
		_gleam.material = MenuFx.additive()
		_gleam.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_gleam.draw.connect(_draw_gleam)
		add_child(_gleam)

	func press(at: Vector2) -> bool:
		if not on or not rect.has_point(at):
			return false
		pressed.call()
		return true

	## Pressed: it lights up over whatever comes next, and `blaze` (a CampFire, or null) shoots up with it, sparks off `from` too.
	## False: it was not out.
	func light(blaze: CampFire = null, from: Array = []) -> bool:
		if out <= 0.0 or not is_inside_tree():
			return false
		get_tree().root.add_child(Lit.new(rect, _word.text, blaze, from))
		Sfx.ui("versus_slam")
		return true

	func _physics_process(_delta: float) -> void:
		tick()

	func tick() -> void:
		_t += 1
		var was := out
		out = move_toward(out, float(on), 1.0 if Transition.reduced else 1.0 / ACROSS)
		if out >= 1.0 and was < 1.0:
			_tight = _t
			Sfx.ui("parry_0")  # the ring of steel
			snapped.emit()
		if out <= 0.0 and was <= 0.0:
			return
		var age: int = _t - _tight
		var breath: float = 0.0 if Transition.reduced else 0.5 - 0.5 * cos(age * 0.045)
		_word.visible = out > 0.0
		_word.position.x = roundf(rect.get_center().x - CloseView.wide(_word.text, BIG) / 2.0 - (1.0 - out) * (rect.end.x + 10.0))
		_word.modulate = Color(1.0 + 0.16 * breath, 1.0 + 0.13 * breath, 1.0 + 0.08 * breath)
		var since: int = age % 170
		(_word.material as ShaderMaterial).set_shader_parameter("band", floorf(lerpf(-20.0, _word.size.x + 40.0, float(since) / MenuScene.GLINT)) if out >= 1.0 and since <= MenuScene.GLINT and not Transition.reduced else -999.0)
		queue_redraw()
		_gleam.queue_redraw()

	func _draw() -> void:
		MenuFx.Ribbon.cloth(self, rect, out, _t - _tight)

	## `u` of its way in, `age` ticks since it snapped tight: a wave runs out of it. A little aslant, up to the right. Shorter than its
	## picture, its two ends meet in the middle.
	static func cloth(canvas: CanvasItem, where: Rect2, u: float, age: int, ink := Color.WHITE) -> void:
		if u <= 0.0:
			return
		var x := 0.0
		while x < where.size.x:
			var wide: float = minf(10.0, where.size.x - x)
			var wave := 0.0
			if u < 1.0:
				wave = 3.0 * sin(x * 0.02 + u * 9.0)
			elif not Transition.reduced:
				wave = 4.0 * sin(x * 0.0225 - age * 0.9) * exp(-age / 5.0)
			var from: float = 960.0 - where.size.x + x if x >= where.size.x / 2.0 else x  # its right half, measured from the right end
			canvas.draw_texture_rect_region(TEX, Rect2(where.position.x + x - roundf((1.0 - u) * (where.end.x + 10.0)), where.position.y + rise(x - where.size.x / 2.0) + roundf(wave), wide, HIGH), Rect2(from / 2.0, 0, wide / 2.0, HIGH / 2.0), ink)
			x += wide

	static func rise(from_middle: float) -> float:
		return -roundf(from_middle / 160.0)

	func _draw_gleam() -> void:
		if out < 1.0 or Transition.reduced:
			return
		var age: int = _t - _tight
		var quick: bool = age < 16
		var u: float = age / 16.0 if quick else ((age - 60) % 170) / 60.0
		if u < 0.0 or u > 1.0:
			return
		var x: float = lerpf(rect.position.x + 20.0, rect.end.x - 20.0, u)
		for y: float in [rect.position.y + 6.0, rect.position.y + 35.0]:
			MenuFx.glow(_gleam, Vector2(x, y + rise(x - rect.get_center().x)), Vector2(200 if quick else 150, 14), PALE, (0.9 if quick else 0.5) * minf(1.0, sin(u * PI) * 3.0))


## A pressed Ribbon lit: gold runs through its letters from the middle outward. Over the change to the next screen, which has
## begun already; it takes no input and goes by itself.
class Lit:
	extends CanvasLayer

	const LAST := 34
	var _t := 0
	var _rect: Rect2
	var _half: float  # the word's half width
	var _cloth := Node2D.new()
	var _glow := Node2D.new()
	var _open := Control.new()  # as wide as the gold has run
	var _word: Label
	var _sparks := Bursts.new()
	var _blaze: CampFire

	func _init(where: Rect2, text: String, blaze: CampFire, from: Array) -> void:
		layer = 61  # over the clouds (Transition)
		_rect = where
		_half = CloseView.wide(text, Ribbon.BIG) / 2.0 + 10.0
		_word = CloseView.word(text, Ribbon.BIG, "metal", 0.0, 42.0)
		_glow.material = MenuFx.additive()
		_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_cloth.draw.connect(func() -> void: Ribbon.cloth(_cloth, _rect, 1.0, 99, Color(1.25, 1.1, 1.0, _left())))
		_glow.draw.connect(_draw_glow)
		_open.clip_contents = true
		_open.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_open.add_child(_word)
		for n: Node in [_cloth, _open, _glow, _sparks]:
			add_child(n)
		for at: Vector2 in from:
			_sparks.add("embers", at, EMBER)
		_blaze = blaze
		if _blaze != null:
			add_child(_blaze)
			move_child(_blaze, 0)
			_blaze.whoosh()
			for side: float in [-24.0, 24.0]:
				_sparks.add("whoosh", _blaze.position + Vector2(side, -60), EMBER)
		_sparks.add("snap", _rect.get_center(), PALE)
		_run()

	func _left() -> float:
		return clampf((LAST - _t) / 16.0, 0.0, 1.0)

	func _reach() -> float:
		return _half if Transition.reduced else minf(30.0 + _t * _half / 8.0, _half)

	func _physics_process(_delta: float) -> void:
		_t += 1
		if _blaze != null:
			_blaze.tick()
			_blaze.modulate.a = _left()
		if _t >= LAST:
			queue_free()
			return
		_run()

	func _run() -> void:
		var middle: float = roundf(_rect.get_center().x)
		_open.position = Vector2(middle - _reach(), _rect.position.y - 10.0)
		_open.size = Vector2(_reach() * 2.0, 60)
		_word.position.x = roundf(_reach() - _half + 10.0)
		_word.modulate = Color(1.7, 1.5, 1.15, _left())
		_cloth.queue_redraw()
		_glow.queue_redraw()

	func _draw_glow() -> void:
		var u: float = minf(_t / 9.0, 1.0)
		MenuFx.glow(_glow, _rect.get_center(), Vector2(200.0 + _rect.size.x * 0.7 * u, 110), EMBER, 0.55 * _left())
		MenuFx.glow(_glow, _rect.get_center(), Vector2(_reach() * 2.4, 74), PALE, 0.8 * _left())  # the letters themselves
		for side: float in [-1.0, 1.0]:
			MenuFx.glow(_glow, _rect.get_center() + Vector2(side * _reach(), 0), Vector2(90, 60), PALE, 0.6 * (1.0 - u))
