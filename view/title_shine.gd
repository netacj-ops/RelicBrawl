class_name TitleShine
extends Node2D
## The light on the title's name (the owner: "have like a shimmer or like an effect on it, like some kind of little FX"):
## at random pauses a soft golden gleam runs over the whole name or only over a letter or two, now and then leaving a few gold grains or a
## point of light on a letter's edge; rain splashes on the letters. On the press a white band crosses fast and strong, with the
## Knight's glint at both ends. View only: its chance touches nothing of the game.

const PAUSE: Array[int] = [240, 660]  # frames between two gleams, least and most
const RUN := 40  # frames one takes over the whole name, over a letter or two, and with what it leaves behind
const GLINT := 34
const GLEAM := 58
const GOLD := Color(1.0, 0.8, 0.42)
const FAST := 9  # frames the strong one takes
const FROM := 180.0  # view px
const TO := 850.0
const LEAN := 0.4  # px the band lies back for each px down
const CORNERS: Array[Vector2] = [Vector2(203, 80), Vector2(259, 123), Vector2(451, 80), Vector2(610, 80), Vector2(653, 123), Vector2(706, 82), Vector2(757, 82)]
const POINT := 20  # frames a corner's point of light lasts: a small diamond, 2 px to 6 px and back
const TIP := preload("res://art/fx/move/tip.png")
const TIP_TICKS: Array[int] = [0, 1, 3, 6, 9, 12]
const TIPS: Array[Vector2] = [Vector2(203, 80), Vector2(757, 82)]
const LIGHT := """
shader_type canvas_item;
// A band of light on type: white in the middle, warm gold beside it, in whole view px and hard steps. The letters' dark
// shadow stays as it is.
uniform float band = -999.0;  // view px: where its middle meets the top of the screen
uniform float wide = 1.0;
uniform float lean = 0.4;
uniform float gleam = -999.0;  // the soft golden one: its middle, its strength, how broad it is
uniform float gold = 0.0;
uniform float broad = 30.0;
varying vec2 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	vec2 p = floor(at);
	float d = abs(floor(p.x + p.y * lean) - band) / wide;
	if (max(c.r, max(c.g, c.b)) > 0.45) {
		c.rgb = d < 6.0 ? vec3(1.0) : (d < 9.0 ? mix(c.rgb, vec3(1.0, 0.93, 0.7), 0.7) : (d < 20.0 ? c.rgb * vec3(1.0, 0.84, 0.56) : (d < 26.0 ? c.rgb * vec3(1.0, 0.93, 0.79) : c.rgb)));
	}
	float g = (p.x + p.y * lean - gleam) / broad;
	if (max(c.r, max(c.g, c.b)) > 0.45) {
		c.rgb = mix(c.rgb, vec3(1.0, 0.74, 0.36), gold * exp(-g * g));
	}
	COLOR = c;
}
"""

var _light := ShaderMaterial.new()
var _drops := TitleRain.new()
var _f := 0
var _clash := -1
var _chance := RandomNumberGenerator.new()
var _due := 0  # the frame the next gleam begins
var _whole := true
var _corner := Vector2.ZERO  # where it is strongest, or leaves something
var _leaves := 0  # 0 nothing, 1 grains, 2 a point of light
var _halo := Node2D.new()  # its warmth round the letters


## Over the name in `column`, as Tempest.logo() has just made it.
func _init(column: Control) -> void:
	_light.shader = Transition.shader(LIGHT)
	_light.set_shader_parameter("lean", LEAN)
	for n: Node in column.find_children("*", "Control", true, false):
		if n is Label or n is ColorRect:  # both lines and the two rules
			(n as Control).material = _light
	position = -column.position
	texture_filter = TEXTURE_FILTER_NEAREST
	_drops.depth = TitleRain.Depth.NAME
	add_child(_drops)
	_halo.material = MenuFx.additive()
	_halo.show_behind_parent = true
	_halo.draw.connect(_warmth)
	add_child(_halo)
	_plan(-90)
	column.add_child(self)


## `f`: the title's frame; `clash`: the one on which the two blades meet, -1 before the press.
func at(f: int, clash: int) -> void:
	_f = f
	_clash = clash
	_drops.at(f)
	var x := -999.0
	if clash >= 0 and f >= clash and not Transition.reduced:
		x = lerpf(FROM, TO, float(f - clash) / FAST)
	_light.set_shader_parameter("band", floorf(x))
	_light.set_shader_parameter("wide", 2.5 if clash >= 0 else 1.0)
	if f >= _due + GLEAM:
		_plan(f)
	_light.set_shader_parameter("gleam", _middle())
	_light.set_shader_parameter("gold", _gold())
	_light.set_shader_parameter("broad", 34.0 if _whole else 18.0)
	_halo.queue_redraw()
	queue_redraw()


func _plan(after: int) -> void:
	_due = after + _chance.randi_range(PAUSE[0], PAUSE[1])
	_whole = _chance.randf() < 0.45
	_corner = CORNERS[_chance.randi() % CORNERS.size()]
	_leaves = maxi(_chance.randi_range(-1, 2), 0)


## Where the gleam's middle meets the top of the screen now.
func _middle() -> float:
	var on: float = _corner.x + _corner.y * LEAN
	return lerpf(FROM, TO, float(_f - _due) / RUN) if _whole else on + lerpf(-34.0, 34.0, float(_f - _due) / GLINT)


## How strong it is now: it swells and goes, never a flash.
func _gold() -> float:
	var t: float = float(_f - _due) / (RUN if _whole else GLINT)
	return 0.0 if t <= 0.0 or t >= 1.0 or _clash >= 0 or Transition.reduced else 0.95 * minf(sin(PI * t) * 1.6, 1.0)


func _warmth() -> void:
	if _gold() > 0.0:
		MenuFx.glow(_halo, Vector2(_middle() - 102.0 * LEAN, 102), Vector2(190, 110) if _whole else Vector2(110, 90), GOLD, 0.13 * _gold())


func _draw() -> void:
	if _clash >= 0 and _f >= _clash:
		var k := 0
		while k < TIP_TICKS.size() - 2 and _f - _clash >= TIP_TICKS[k + 1]:
			k += 1
		if _f - _clash < TIP_TICKS[-1]:
			for at_px: Vector2 in TIPS:
				draw_texture_rect_region(TIP, Rect2(at_px - Vector2(36, 38), Vector2(72, 76)), Rect2(36 * k, 0, 36, 38))
		return
	if _leaves == 0 or Transition.reduced or _clash >= 0:
		return
	var met: float = (_corner.x + _corner.y * LEAN - FROM) / (TO - FROM) * RUN if _whole else GLINT / 2.0
	var age: int = _f - _due - int(met)
	if age < 0:
		return
	if _leaves == 2 and age < POINT:
		var half: int = mini(mini(age, POINT - 1 - age) / 3 + 1, 3)
		for k in half:
			for y: int in [k - half, half - 1 - k]:
				draw_rect(Rect2(_corner + Vector2(-k - 1, y), Vector2(2 * k + 2, 1)), Color(1.0, 0.93, 0.74))
	if _leaves == 1:
		for k in 6:  # fine grains that sink and go out
			var life: float = 1.0 - age / (14.0 + k % 3 * 3.0)
			if life > 0.0:
				var at_px := _corner + Vector2(-6.0 + k * 3.0 - age * (0.1 + k * 0.03), (k * 5 % 4) + age * (0.22 + k % 3 * 0.1))
				draw_rect(Rect2(at_px.round(), Vector2.ONE), Color(GOLD, life))
