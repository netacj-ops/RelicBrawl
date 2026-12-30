class_name Stripes
extends Node2D
## The five blue stripes on the Shaolin's arm: one for each whirl he has left (Fighter.charges). Each is a small picture
## of its own over his drawing, art/frames/<fighter>/stripes.png, placed by stripes.json under the drawing's name:
## [x, y, w, h, left, top] of each, the shoulder's first, or 0 where it is out of sight. Made by
## redesigns/shaolin/chi/stripes.py bake. The one nearest his hand goes first. A child of FramePlayer.body. View only.

const SPEND := preload("res://view/stripe_spend.gdshader")
const ALL := 5
const SPENT := 24  # frames a used one takes to light up, turn gold and go out
const LIT := Color(0.47, 0.69, 1.0)
const GOLD := Color(1.0, 0.81, 0.41)

var left := ALL
var _used := -SPENT  # the sim frame the last one was used on
var _age := SPENT
var _rects: Dictionary = {}
var _spend := ShaderMaterial.new()
var _lit: Array[ShaderMaterial] = []  # the stage's light on each; none in the menus


func _init(tex: Texture2D, rects: Dictionary) -> void:
	_rects = rects
	_spend.shader = SPEND
	for k in ALL:
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.region_enabled = true
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(s)


## How many he has at this sim frame. One fewer: it goes out. More (a new life, a new match): they are simply there.
func count(now: int, frame: int) -> void:
	if now < left:
		_used = frame
	elif now > left or frame < _used:
		_used = frame - SPENT
	left = now
	_age = frame - _used


## Puts them on this drawing.
func show_on(drawing: String) -> void:
	var rects: Array = _rects.get(drawing, [])
	for k in ALL:
		var s: Sprite2D = get_child(k)
		var going := k == left and _age < SPENT
		s.visible = k < rects.size() and rects[k] is Array and (k < left or going)
		if not s.visible:
			continue
		var r: Array = rects[k]
		s.region_rect = Rect2(r[0], r[1], r[2], r[3])
		s.offset = Vector2(r[4], r[5])
		s.material = _spend if going else _lit[k] if not _lit.is_empty() else null
		if going:
			go(_spend, _age)
		elif not _lit.is_empty():
			_lit[k].set_shader_parameter("ground", s.region_rect.position - s.offset)


## How a used one looks `age` frames on.
static func go(spend: ShaderMaterial, age: int) -> void:
	spend.set_shader_parameter("glow", LIT.lerp(GOLD, clampf((age - 4) / 5.0, 0.0, 1.0)))
	spend.set_shader_parameter("share", minf(age / 4.0, 1.0))
	spend.set_shader_parameter("stay", clampf((SPENT - age) / 13.0, 0.0, 1.0))


func set_light(body: ShaderMaterial) -> void:
	_lit.clear()
	for k in ALL:
		_lit.append(lit(body))


## The light his body has, without its bright edge.
static func lit(body: ShaderMaterial) -> ShaderMaterial:
	var m: ShaderMaterial = body.duplicate()
	m.set_shader_parameter("rim_strength", 0.0)
	for part: String in ["key_strength", "outline", "reach"]:  # and of the key light (view/lighting.gd)
		m.set_shader_parameter(part, 0.0)
	m.set_shader_parameter("form_size", Vector2.ZERO)  # the map is of his body's sheet, not of this one
	return m


func set_sunk(deep: float) -> void:
	for m in _lit:
		m.set_shader_parameter("sunk", deep)
