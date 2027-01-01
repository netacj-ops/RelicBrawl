class_name TitleShine
extends Node2D
## The light on the title's name (the owner: "have like a shimmer or like an effect on it, like some kind of little FX"):
## every few seconds a narrow band of light runs over the letters' own pixels, in the game's pixel grid, and two small
## twinkles show where it passes a sharp corner; rain splashes on the letters. On the press the band crosses fast and
## strong, with the Knight's glint at both ends. The twinkle and the glint are the fight's own drawings. View only.

const EVERY := 420  # frames from one band to the next
const FIRST := 120
const CROSSING := 80
const FAST := 9  # frames the strong one takes
const FROM := 180.0  # view px
const TO := 850.0
const LEAN := 0.4  # px the band lies back for each px down
const CORNERS: Array[Vector2] = [Vector2(203, 80), Vector2(259, 123), Vector2(451, 80), Vector2(610, 80), Vector2(653, 123), Vector2(706, 82), Vector2(757, 82)]
const TWINKLE := 30  # frames a corner's glint lasts: a small diamond, 2 px to 6 px and back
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
varying vec2 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	vec2 p = floor(at);
	float d = abs(floor(p.x + p.y * lean) - band) / wide;
	if (max(c.r, max(c.g, c.b)) > 0.45) {
		c.rgb = d < 6.0 ? vec3(1.0) : (d < 9.0 ? mix(c.rgb, vec3(1.0, 0.93, 0.7), 0.7) : (d < 20.0 ? c.rgb * vec3(1.0, 0.84, 0.56) : (d < 26.0 ? c.rgb * vec3(1.0, 0.93, 0.79) : c.rgb)));
	}
	COLOR = c;
}
"""

var _light := ShaderMaterial.new()
var _drops := TitleRain.new()
var _f := 0
var _clash := -1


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
	column.add_child(self)


## `f`: the title's frame; `clash`: the one on which the two blades meet, -1 before the press.
func at(f: int, clash: int) -> void:
	_f = f
	_clash = clash
	_drops.at(f)
	var x := -999.0
	if clash >= 0 and f >= clash and not Transition.reduced:
		x = lerpf(FROM, TO, float(f - clash) / FAST)
	elif f >= FIRST and not Transition.reduced:
		x = lerpf(FROM, TO, float((f - FIRST) % EVERY) / CROSSING)
	_light.set_shader_parameter("band", floorf(x))
	_light.set_shader_parameter("wide", 2.5 if clash >= 0 else 1.0)
	queue_redraw()


func _draw() -> void:
	if _clash >= 0 and _f >= _clash:
		var k := 0
		while k < TIP_TICKS.size() - 2 and _f - _clash >= TIP_TICKS[k + 1]:
			k += 1
		if _f - _clash < TIP_TICKS[-1]:
			for at_px: Vector2 in TIPS:
				draw_texture_rect_region(TIP, Rect2(at_px - Vector2(36, 38), Vector2(72, 76)), Rect2(36 * k, 0, 36, 38))
		return
	if _f < FIRST or Transition.reduced:
		return
	var pass_no: int = (_f - FIRST) / EVERY
	for j in 2:
		var c: Vector2 = CORNERS[(pass_no * 2 + j * 3) % CORNERS.size()]
		var met: float = (c.x + c.y * LEAN - FROM) / (TO - FROM) * CROSSING  # the band's frame on this corner
		var age: int = (_f - FIRST) % EVERY - int(met)
		if age >= 0 and age < TWINKLE:
			var half: int = mini(mini(age, TWINKLE - 1 - age) / 4 + 1, 3)
			for k in half:
				for y: int in [k - half, half - 1 - k]:
					draw_rect(Rect2(c + Vector2(-k - 1, y), Vector2(2 * k + 2, 1)), Color.WHITE)
