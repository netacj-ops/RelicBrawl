class_name SunLight
extends Node2D
## The Medjay's own light: the golden sand that swirls round him in his moves (how strong: content/sand_aura.json), the sun he
## gathers over his sword with its bar, and the blaze round him, his golden eyes too, as long as the sun's power is in him. Only
## particles (pixelfx, laid by the tick on art/fx/medjay/light.png) and his own outline as a rim (aura_edge.gdshader). Hangs on
## his FramePlayer as the Shaolin's Aura does. View only.

const DIR := "res://art/fx/medjay/"
const TABLE := "res://content/sand_aura.json"
const ZOOM := 0.4432  # view px a sheet px
const LOOP := 3  # ticks a drawing of the swirl stays
const FADES := 90  # the last ticks of the power: it flickers and thins out
const PUFF := 14  # ticks its last puff takes
const SUN_AT := Vector2(-31, -346)  # sheet px from his ground point: over the tip of his sword
const SUN_AT_AIR := Vector2(0, -350)
const LIT := 34  # ticks of the charge until the sun is there; before: motes from 8, threads from 18, a point from 26
const BAR := Vector2(30, 4)  # view px

static var _light: Dictionary = {}
static var _eyes: Dictionary = {}
static var _table: Dictionary = {}
static var _tex: Texture2D = null

var _of: FramePlayer
var _glow := Sprite2D.new()
var _back := Node2D.new()
var _parts: Array[Array] = []  # [behind, name, cell, at (sheet px), strength]
var _bar := -1.0  # how full; under 0: none
var _bar_y := 0.0
var _gold_eyes: Array = []
var _lit := 0  # ticks the sun he holds has burned
var _powered := false
var _ended := -999  # the sim frame his power ran out
var _lives := 0


func _init(of: FramePlayer) -> void:
	_of = of
	var sharp := ShaderMaterial.new()
	sharp.shader = FramePlayer.SHARP
	for n: Node2D in [self, _back]:
		n.material = sharp
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_glow.material = ShaderMaterial.new()
	(_glow.material as ShaderMaterial).shader = Aura.EDGE
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_glow.centered = false
	_glow.region_enabled = true
	_glow.show_behind_parent = true
	_back.show_behind_parent = true
	_back.draw.connect(_draw_on.bind(_back, true))
	of.add_child(_glow)
	of.add_child(_back)
	of.add_child(self)
	of.move_child(self, of.body.get_index() + 1 if of.body != of else 0)


## Read before the fight.
static func warm() -> void:
	if _tex == null and ResourceLoader.exists(DIR + "light.png"):
		_tex = load(DIR + "light.png")
		_light = JSON.parse_string(FileAccess.get_file_as_string(DIR + "light.json"))
		_eyes = JSON.parse_string(FileAccess.get_file_as_string(DIR + "eyes.json"))
		_table = JSON.parse_string(FileAccess.get_file_as_string(TABLE)).moves


## Once a step, after he is placed. Another fighter's drawings have none.
static func follow(drawn: FramePlayer, f: Fighter, anim: String, t: int, frame: int, shown: bool) -> void:
	if drawn.warrior != "medjay":
		return
	if drawn.sun == null:
		warm()
		if _tex == null:
			return
		drawn.sun = SunLight.new(drawn)
	for n: Node2D in [drawn.sun, drawn.sun._back, drawn.sun._glow]:
		n.visible = shown
	if shown:
		drawn.sun._show(f, anim, t, frame)


## How strong the sand flows round him, 0 to 1.5, on tick `t` of an animation: [tick, strength] by turns, even between them.
static func sand(anim: String, t: int) -> float:
	var keys: Array = _table.get(anim, [])
	var was: Array = []
	for k: Array in keys:
		if t <= int(k[0]):
			return float(k[1]) if was.is_empty() else lerpf(float(was[1]), float(k[1]), inverse_lerp(float(was[0]), float(k[0]), float(t)))
		was = k
	return 0.0 if was.is_empty() else float(was[1])


func _show(f: Fighter, anim: String, t: int, frame: int) -> void:
	_parts.clear()
	_bar = -1.0
	_gold_eyes = []
	var on: bool = f.powered()
	if _lives != f.lives:  # a new life: nothing of the last one is left
		_ended = -999
	elif _powered and not on:
		_ended = frame
	_powered = on
	_lives = f.lives
	var left := Vector2(INF, -INF)
	var tall := Vector2(INF, -INF)
	for h in f.hurtboxes():  # where his body is: the swirl stands under his feet, wherever the drawing holds them
		left = Vector2(minf(left.x, mini(h[0], h[2]) - h[4]), maxf(left.y, maxi(h[0], h[2]) + h[4]))
		tall = Vector2(minf(tall.x, mini(h[1], h[3]) - h[4]), maxf(tall.y, maxi(h[1], h[3]) + h[4]))
	var to_sheet: float = 2.0 / Fighter.SUB / ZOOM
	var feet := Vector2(((left.x + left.y) / 2.0 - f.x) * f.facing, minf(tall.y - f.y, 0.0)) * to_sheet
	_bar_y = (tall.x - f.y) * 2.0 / Fighter.SUB - 12.0
	var cell: int = posmod(frame, 48) / LOOP
	var line := 0.0
	var charging: bool = anim.begins_with("nspecial") and f.state == Fighter.State.SPECIAL and f.state_frame <= 16
	if on:
		var last: int = f.sun_bar()
		var strong: float = 1.0 if last > FADES else float(last) / FADES * (0.55 + 0.45 * (last / 4 % 2))
		var blow: bool = f.hitlag > 0 and f.attacking()  # a blow of his lands: it flares
		_swirl("blaze", cell, feet, minf(1.0, strong * (1.0 if blow else 0.88)))
		line = strong * (1.0 if blow else 0.6 + 0.12 * sin(frame * TAU / 48.0))
		_bar = float(last) / Fighter.SUN_POWER
	elif frame - _ended >= 0 and frame - _ended < PUFF:
		var k: float = float(frame - _ended) / PUFF
		_swirl("blaze", cell, feet - Vector2(0, 26.0 * k), 0.6 * (1.0 - k))
	else:
		var strong: float = sand(anim, t)
		if f.charging():  # a held smash: more the longer he holds
			strong = 0.55 + 0.95 * minf(1.0, float(f.charge) / f._t.charge_max)
		if charging:
			strong = maxf(strong, 1.5 * f.sun_bar() / Fighter.SUN_FULL)
		if strong > 0.02:
			_swirl("sand", cell, feet, strong)
		line = 0.45 * minf(strong, 1.0) if anim == "dspecial" or charging else 0.0
	if on or (anim == "sun_burst" and t >= 6):
		var rows: Array = _eyes.get(anim, [])
		var i: int = FramePlayer.frame_at(_of.anims[anim], t) if _of.anims.has(anim) else 0
		_gold_eyes = rows[i] if i < rows.size() else []
	_sun(f, anim, t, frame, charging)
	_rim(line)
	queue_redraw()
	_back.queue_redraw()


func _swirl(what: String, cell: int, feet: Vector2, strong: float) -> void:
	for k in 1 if strong <= 1.0 else 2:  # over 1: a second one, half a turn on
		for side: String in ["_back", "_front"]:
			_parts.append([side == "_back", what + side, (cell + 8 * k) % 16, feet, minf(1.0, strong - k)])


## The sun over his sword: motes drawn in, threads, a point, then the sun, larger as the bar fills; let go early it falls apart.
func _sun(f: Fighter, anim: String, t: int, frame: int, charging: bool) -> void:
	var at := (SUN_AT if f.ground >= 0 else SUN_AT_AIR) + Vector2(0, roundf(1.5 * sin(frame * 0.12)))
	if charging:
		var a: int = f.state_frame + f.charge
		_lit = a
		_bar = clampf(float(f.sun_bar()) / Fighter.SUN_FULL, 0.0, 1.0)
		var full: bool = anim == "nspecial_peak" or f.sun_bar() >= Fighter.SUN_FULL
		if a >= 18 and a < 44:
			_parts.append([true, "threads", (a - 18) / 2, at, 0.9])
		if a >= 26 and a < LIT:
			_parts.append([true, "point", 0, at, 1.0])
		if a >= LIT:
			_parts.append([true, "sun", (6 if full else mini(5, f.sun_bar() * 6 / Fighter.SUN_FULL)) * 2 + a / 4 % 2, at, 1.0])
		if a >= 8 and not full and (a < 20 or a >= 40):
			_parts.append([true, "motes_back", (a - 8) % 30 / 2, at, 1.0])
			_parts.append([false, "motes_front", (a - 8) % 30 / 2, at, 1.0])
	elif anim.begins_with("nspecial") and _lit >= LIT and f.state_frame > 16 and f.state_frame <= 32:
		_parts.append([true, "gone", f.state_frame - 17, at, 1.0])
	elif anim == "sun_burst" and t < 2:  # it drops into him: from tick 2 on the slash sheet
		var k := pow((t + 1) / 7.0, 2.0)
		_parts.append([true, "sun", 12, SUN_AT + Vector2(40, 251) * k, 1.0])
	elif not anim.begins_with("nspecial"):
		_lit = 0


func _rim(line: float) -> void:
	_glow.visible = _glow.visible and line > 0.02
	if not _glow.visible:
		return
	var b: Sprite2D = _of.body
	_glow.texture = b.texture
	_glow.region_rect = b.region_rect
	_glow.offset = b.offset
	_glow.scale = b.scale if b != _of else Vector2.ONE
	var m := _glow.material as ShaderMaterial
	m.set_shader_parameter("box", Vector4(b.region_rect.position.x, b.region_rect.position.y, b.region_rect.size.x, b.region_rect.size.y))
	m.set_shader_parameter("px", 1.0 / _glow.scale.y)
	m.set_shader_parameter("line", minf(line, 1.0))
	m.set_shader_parameter("shine", minf(line * 0.45, 1.0))


func _draw() -> void:
	_draw_on(self, false)
	for e: Array in _gold_eyes:  # x, y, width, height on the drawing
		var r := Rect2(Vector2(e[0], e[1]) * ZOOM, Vector2(e[2], e[3]) * ZOOM)
		draw_rect(r.grow(ZOOM), Color(1.0, 0.65, 0.15, 0.45))
		draw_rect(r, Color(1.0, 0.86, 0.35))
	if _bar < 0.0:
		return
	var box := Rect2(Vector2(-BAR.x / 2.0, roundf(_bar_y)), BAR)
	draw_rect(box.grow(1.0), Color(0.12, 0.07, 0.03, 0.8))
	var fill := box
	fill.size.x = roundf(BAR.x * _bar)
	if _of.scale.x < 0.0:  # never mirrored: it fills from the left
		fill.position.x = box.end.x - fill.size.x
	draw_rect(fill, Color(0.95, 0.68, 0.2))
	fill.size.y = 1.0
	draw_rect(fill, Color(1.0, 0.9, 0.55))


func _draw_on(canvas: Node2D, behind: bool) -> void:
	for p: Array in _parts:
		if p[0] != behind:
			continue
		var r: Array = _light[p[1]].rects[p[2]]
		canvas.draw_texture_rect_region(_tex, Rect2((p[3] + Vector2(r[4], r[5])) * ZOOM, Vector2(r[2], r[3]) * ZOOM), Rect2(r[0], r[1], r[2], r[3]), Color(1.0, 1.0, 1.0, p[4]))
