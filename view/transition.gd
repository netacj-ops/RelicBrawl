class_name Transition
extends CanvasLayer
## The pixel transitions between screens (the owner: "the pxle fx transitions are cool in the menues"). The new screen
## is already there when one starts: a storm veil covers it and clears in 6 px blocks in about 0.4 s, its edge glowing.
## It never delays a screen and never takes input. view/main.gd starts one when the screen on top changes.
## The veil and the shapes it clears in are Higgsfield art (the owner: "have higs make the transitions"), pixelled.
##   DISSOLVE  a storm front rolls off to the right, a gold edge (between menus)
##   RAIN      it drains away in rain streaks (title to menu, after a lightning flash far off)
##   EMBER     an ink bloom opens from the middle, an ember edge (into a fight)

enum Style { DISSOLVE, RAIN, EMBER }

const TIME := 0.42
const BOLT: Texture2D = preload("res://art/ui/fx/lightning.png")  # 4 frames of 105 x 102
const COVER: Texture2D = preload("res://art/ui/transition/cover.png")  # Higgsfield storm, pixelled (tools/art/ui/transition_art.py)
const WASH := Color(1.0, 0.9, 0.78, 0.08)  # the bolt's light on the screen: a warm 8% (was a pale 22%; the owner: no loud flashes)
const MAPS: Texture2D = preload("res://art/ui/transition/maps.png")  # where it clears first: R front, G bloom, B rain
const SHADER := """
shader_type canvas_item;
uniform float t = 0.0;        // 0: covered, 1: clear
uniform int style = 0;
uniform vec4 edge : source_color;
uniform sampler2D cover : filter_nearest;
uniform sampler2D maps : filter_nearest;

void fragment() {
	vec3 m = texture(maps, UV).rgb;
	float v = style == 1 ? m.b : style == 2 ? m.g : m.r;
	float w = 0.06;  // the glowing edge's width
	float k = t * (1.0 + 2.0 * w) - w;
	vec2 drift = vec2(t * 0.04, 0.0);  // the storm rolls a little as it clears
	vec2 px = floor((UV + drift) * vec2(480.0, 270.0)) / vec2(480.0, 270.0);
	if (v < k) {
		COLOR = vec4(0.0);
	} else if (v < k + w) {
		COLOR = vec4(edge.rgb, edge.a * (1.0 - (v - k) / w * 0.6));
	} else {
		COLOR = vec4(texture(cover, fract(px)).rgb, 1.0);
	}
}
"""

var _veil := ColorRect.new()
var _mat := ShaderMaterial.new()
static var _shaders: Dictionary = {}  # source -> Shader: a browser compiles each one once a run, not once a transition


## The one Shader for this source, made on first use and kept for the run (any transition's veil, the cloud one too).
static func shader(code: String = SHADER) -> Shader:
	if not _shaders.has(code):
		var made := Shader.new()
		made.code = code
		_shaders[code] = made
	return _shaders[code]


## The veil's shader drawn once now, clear, so the browser compiles it here and not on the first screen change.
static func warm(parent: Node) -> void:
	var m := ShaderMaterial.new()
	m.shader = shader()
	m.set_shader_parameter("t", 1.0)  # all clear
	prime(parent, m)


## Draws `mat` on one pixel for one frame: a browser compiles a shader when it is first drawn, so this moves that stall
## to a moment of our choosing (under the loading page or a transition's cover). Give it parameters that draw nothing.
static func prime(parent: Node, mat: Material) -> void:
	var dot := ColorRect.new()
	dot.size = Vector2.ONE
	dot.material = mat
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(dot)
	RenderingServer.frame_post_draw.connect(dot.queue_free, CONNECT_ONE_SHOT)


func _init(style: Style) -> void:
	layer = 60  # over every screen
	_mat.shader = shader()
	_mat.set_shader_parameter("style", style)
	_mat.set_shader_parameter("cover", COVER)
	_mat.set_shader_parameter("maps", MAPS)
	_mat.set_shader_parameter("edge", Color(Tempest.EMBER, 0.8) if style == Style.EMBER else Color(Tempest.GOLD, 0.55) if style == Style.DISSOLVE else Color(Tempest.MUTED, 0.5))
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


## A bolt far off over the sea, and a faint warm wash for a moment, as the veil starts to drain.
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
	wash.color = WASH
	wash.size = StageView.SCREEN
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)
	var tween := create_tween()
	for frame in 4:
		tween.tween_callback(func() -> void: atlas.region.position.x = frame * 105.0)
		tween.tween_interval(0.05)
	tween.parallel().tween_property(wash, "color:a", 0.0, 0.2)
	tween.tween_property(bolt, "modulate:a", 0.0, 0.12)
