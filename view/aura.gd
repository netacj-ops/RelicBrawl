class_name Aura
extends Node2D
## The Chi Aura (Combat.aura): strips of soft gold light that circle a fighter, before him and behind, while they rise
## from his feet to his shoulders, and a gold edge round him with a faint shine. The strips are drawn frames
## (tools/art/fx/monk_aura.py), the edge is his own outline (art/shaders/aura_edge.gdshader). Both hang on his
## FramePlayer, so they go where he goes, blink when he does and are gone when he is not drawn. View only.

const SHEET := preload("res://art/fx/monk/aura.png")
const EDGE := preload("res://art/shaders/aura_edge.gdshader")
const BODIES := "res://art/fx/monk/aura.json"
const CELL := Vector2(142, 68)
const ART := 0.5  # view px a sheet px, for a fighter of size 100
const TURN := 64  # ticks for once round him
const LIFE := 96  # ticks a strip lives while it rises
const STRIPS := 3
const START := 26  # ticks of the first beat: a stronger edge that settles
const FRONT := 0.8
const BACK := 0.62
const BUSY := 0.55  # the share left before him in a move: his drawing stays readable
const CALM: PackedStringArray = ["idle", "idle2", "walk", "walk_plain", "run"]
const LINE := 0.62
const SHINE := 0.3
const CLEARER := 0.25  # this much stronger on the brightest maps
const LAG := 5  # ticks his middle is averaged over: no jumps between drawings

static var _bodies: Dictionary = {}

var _of: FramePlayer
var _glow := Sprite2D.new()
var _back := Node2D.new()
var _since := -1  # the sim frame it began on; -1: he has none
var _lives := 0
var _middle: Array[Vector3] = []  # the last ticks' middle, feet and height, view px from his ground point
var _strips: Array[Dictionary] = []


func _init(of: FramePlayer) -> void:
	_of = of
	var sharp := ShaderMaterial.new()
	sharp.shader = FramePlayer.SHARP
	for n: Node2D in [self, _back]:
		n.material = sharp
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_glow.material = ShaderMaterial.new()
	(_glow.material as ShaderMaterial).shader = EDGE
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_glow.centered = false
	_glow.region_enabled = true
	_glow.show_behind_parent = true
	_back.show_behind_parent = true
	_back.draw.connect(_draw_on.bind(_back, true))
	of.add_child(_glow)
	of.add_child(_back)
	of.add_child(self)
	of.move_child(self, of.body.get_index() + 1 if of.body != of else 0)  # over him, under his weapon's trail


## Read before the fight: neither may stop it the moment he passes his 170 %.
static func warm() -> ShaderMaterial:
	if _bodies.is_empty():
		_bodies = JSON.parse_string(FileAccess.get_file_as_string(BODIES)).bodies
	var m := ShaderMaterial.new()
	m.shader = EDGE
	return m


## Once a step, after he is placed: `shown` false hides it whatever his damage (the paper doll, the winner).
static func follow(drawn: FramePlayer, f: Fighter, anim: String, t: int, frame: int, shown: bool) -> void:
	var has: bool = Combat.aura(f.percent, f._t)
	if drawn.aura == null:
		if not has or not shown:
			return
		warm()
		drawn.aura = Aura.new(drawn)
	var a: Aura = drawn.aura
	if not has:
		a._since = -1
	elif a._since < 0 or a._since > frame or a._lives != f.lives:
		a._since = frame
		a._middle.clear()
	a._lives = f.lives
	for n: Node2D in [a, a._back, a._glow]:
		n.visible = has and shown
	if has and shown:
		a._show(f, anim, t, frame - a._since, 1.0 + CLEARER * drawn.bright)


func _show(f: Fighter, anim: String, t: int, age: int, clear: float) -> void:
	var face: float = _of.scale.x
	scale.x = face  # the light goes round the same way whichever way he looks
	_back.scale.x = face
	var at := _body(f, anim, t)
	_middle.append(Vector3(at.x * face, at.y, at.z))
	if _middle.size() > LAG:
		_middle.pop_front()
	var mid: Vector3 = _middle.reduce(func(s: Vector3, v: Vector3) -> Vector3: return s + v) / _middle.size()
	var first: float = maxf(0.0, 1.0 - float(age) / START)
	var grow: float = minf(1.0, age / 5.0)
	var breath: float = 0.5 + 0.5 * sin(age / 60.0 * TAU / 1.6)
	var b: Sprite2D = _of.body
	_glow.texture = b.texture
	_glow.region_rect = b.region_rect
	_glow.offset = b.offset
	_glow.scale = b.scale if b != _of else Vector2.ONE
	var m := _glow.material as ShaderMaterial
	m.set_shader_parameter("box", Vector4(b.region_rect.position.x, b.region_rect.position.y, b.region_rect.size.x, b.region_rect.size.y))
	m.set_shader_parameter("px", 1.0 / _glow.scale.y)
	m.set_shader_parameter("line", minf(1.0, (LINE * (0.75 + 0.25 * breath) + 0.35 * first) * clear) * grow)
	m.set_shader_parameter("shine", minf(1.0, (SHINE * (0.8 + 0.2 * breath) + 0.35 * first) * clear) * grow)
	var art: float = ART * f._t.size / 100.0
	_strips.clear()
	for n in STRIPS:
		var u: int = age - n * LIFE / STRIPS
		if u < 0:
			continue
		u %= LIFE
		var turn: float = fposmod(float(age) / TURN + float(n) / STRIPS, 1.0)
		var k := int(turn * 16.0)
		var behind: bool = k >= 8
		var glide: float = (fposmod(turn * 2.0, 1.0) - 0.5) * 14.0 * art  # it glides on between the drawings
		var strength: float = minf(1.0, minf(u / 14.0, (LIFE - u) / 22.0)) * (BACK if behind else FRONT * (1.0 if anim in CALM else BUSY))
		_strips.append({behind = behind, cell = 15 - k if behind else k, strength = minf(1.0, strength * clear),
			at = Vector2(mid.x + (-glide if behind else glide), mid.y - mid.z * (0.1 + 0.66 * u / LIFE) + (-7.0 if behind else 3.0) * art), art = art})
	queue_redraw()
	_back.queue_redraw()


## [middle, feet, height] of his body in the drawing on show, without his staff; one that has not been measured: the body that can be hit.
func _body(f: Fighter, anim: String, t: int) -> Vector3:
	var rows: Array = _bodies.get(anim, [])
	var i: int = FramePlayer.frame_at(_of.anims[anim], t)
	if i < rows.size():
		return Vector3(rows[i][0], rows[i][1], rows[i][2])
	var top := 0.0
	for h in f.hurtboxes():
		top = minf(top, float(mini(h[1], h[3]) - h[4] - f.y) / Fighter.SUB * 2.0)
	return Vector3(0.0, 0.0, -top)


func _draw() -> void:
	_draw_on(self, false)


func _draw_on(canvas: Node2D, behind: bool) -> void:
	for s: Dictionary in _strips:
		if s.behind == behind:
			canvas.draw_set_transform(s.at, 0.0, Vector2.ONE * s.art)
			canvas.draw_texture_rect_region(SHEET, Rect2(-CELL / 2.0, CELL), Rect2(Vector2(s.cell, int(behind)) * CELL, CELL), Color(1.0, 1.0, 1.0, s.strength))
	canvas.draw_set_transform(Vector2.ZERO)
