class_name Transition
extends CanvasLayer
## The pixel transitions between screens (the owner: "the pxle fx transitions are cool in the menues"). The new screen
## is already there when one starts: a veil of 6 px ink blocks covers it and clears in about 0.4 s, its edge glowing.
## It never delays a screen and never takes input. view/main.gd starts one when the screen on top changes.
##   DISSOLVE  blocks clear in a noisy sweep from the left, a bronze edge (between menus)
##   RAIN      the veil drains down in rain-streak columns (title to menu, after a lightning flash far off)
##   EMBER     clears from the middle out, an ember edge (into a fight)

enum Style { DISSOLVE, RAIN, EMBER }

const TIME := 0.42
const BOLT: Texture2D = preload("res://art/ui/fx/lightning.png")  # 4 frames of 105 x 102
const SHADER := """
shader_type canvas_item;
uniform float t = 0.0;        // 0: covered, 1: clear
uniform int style = 0;
uniform vec4 ink : source_color;
uniform vec4 edge : source_color;
uniform vec2 cells = vec2(160.0, 90.0);  // 6 px blocks on the 960 x 540 view

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 cell = floor(UV * cells);
	vec2 c = (cell + 0.5) / cells;
	float n = hash(cell);
	float v;
	if (style == 1) {
		float lane = hash(vec2(cell.x, 7.0));  // each column drains at its own pace, like rain
		v = (1.0 - c.y) * 0.55 + lane * 0.35 + n * 0.1;
	} else if (style == 2) {
		v = length((c - 0.5) * vec2(1.6, 1.0)) * 0.75 + n * 0.25;
	} else {
		v = c.x * 0.7 + (1.0 - c.y) * 0.08 + n * 0.22;
	}
	float w = 0.06;  // the glowing edge's width
	float k = t * (1.0 + 2.0 * w) - w;
	if (v < k) {
		COLOR = vec4(0.0);
	} else if (v < k + w) {
		COLOR = vec4(edge.rgb, edge.a * (1.0 - (v - k) / w * 0.6));
	} else {
		COLOR = ink;
	}
}
"""

var _veil := ColorRect.new()
var _mat := ShaderMaterial.new()


func _init(style: Style) -> void:
	layer = 60  # over every screen
	var shader := Shader.new()
	shader.code = SHADER
	_mat.shader = shader
	_mat.set_shader_parameter("style", style)
	_mat.set_shader_parameter("ink", Tempest.INK)
	_mat.set_shader_parameter("edge", Color(Tempest.EMBER, 0.8) if style == Style.EMBER else Color(Tempest.GOLD, 0.55) if style == Style.DISSOLVE else Color(Tempest.MUTED, 0.8))
	_veil.material = _mat
	_veil.size = StageView.SCREEN
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)
	if style == Style.RAIN:
		_flash()
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void: _mat.set_shader_parameter("t", t), 0.0, 1.0, TIME) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.finished.connect(queue_free)


## A bolt far off over the sea, and a pale wash for a moment, as the veil starts to drain.
func _flash() -> void:
	var bolt := Sprite2D.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = BOLT
	atlas.region = Rect2(0, 0, 105, 102)
	bolt.texture = atlas
	bolt.position = Vector2(randf_range(600, 820), 150)
	bolt.scale = Vector2(1.5, 1.5)
	add_child(bolt)
	var wash := ColorRect.new()
	wash.color = Color(0.85, 0.8, 0.9, 0.22)
	wash.size = StageView.SCREEN
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)
	var tween := create_tween()
	for frame in 4:
		tween.tween_callback(func() -> void: atlas.region.position.x = frame * 105.0)
		tween.tween_interval(0.05)
	tween.parallel().tween_property(wash, "color:a", 0.0, 0.2)
	tween.tween_property(bolt, "modulate:a", 0.0, 0.12)
