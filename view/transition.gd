class_name Transition
extends CanvasLayer
## The cloud transitions between screens (the owner: "I want spinning and swirling clouds"; "clouds passing by like a
## time theme because it's history"). One shader turns a painted cloud plate into a turning, swirling storm and cuts
## it to a shape. The new screen is already there and takes input: this layer only draws over it, never delays it and
## reads nothing of the sim. view/main.gd calls change() when the screen on top changes.
##   DRIFT   a breeze, 24 frames: a band of curling cloud crosses; the old screen ahead of it, the new one behind
##   COVER   the tempest, 44 frames: winds in to its eye, one calm beat at night, unwinds into dawn light (into a fight)
##   PUFF    between two menu screens, 10 frames: a small breeze over the new screen, which is there from the first; no old
##           screen, as reading that back from the graphics card stops a browser for a moment
##   DITHER  reduced motion (Transition.reduced): the old screen dithers away in 8 frames, nothing moves
## Pixel rules: drawn on the 960 x 540 grid, colours stepped to 32 levels, every edge hard; the turn, the swirl and
## the shape change once a drawing (Tempest.Motion.TICKS frames), never in between; a PUFF is too quick for that and has one a frame. Any press plays the rest at 3x.
## The plates are painted (docs/ai_assets.md, "Cloud transitions"), finished by tools/art/ui/vortex_plates.py.
## Calm, below, is the pause panel's and the results' still treatment of the frozen fight.

enum Kind { DRIFT, COVER, DITHER, PUFF }

const PLATES := {  # each kind's two plates and their mean light (vortex_plates.py prints the art; the light is its mean)
	Kind.DRIFT: [preload("res://art/ui/transition/vortex_band.png"), preload("res://art/ui/transition/vortex_band.png"), 0.211, 0.211],
	Kind.COVER: [preload("res://art/ui/transition/vortex_dusk.png"), preload("res://art/ui/transition/vortex_night.png"), 0.283, 0.134],
	Kind.PUFF: [preload("res://art/ui/transition/vortex_band.png"), preload("res://art/ui/transition/vortex_band.png"), 0.211, 0.211],
}
const FRAMES := {Kind.DRIFT: Tempest.Motion.DRIFT, Kind.COVER: Tempest.Motion.COVER, Kind.DITHER: Tempest.Motion.DITHER, Kind.PUFF: Tempest.Motion.PUFF}
const CUES := {Kind.DRIFT: "storm_drift", Kind.COVER: "storm_pass", Kind.PUFF: "storm_drift"}
const HURRY := 3.0
# COVER: the eye's radius, a drawing, in units of 2 px. In 7, shut for 5 (the calm beat), out 10; big steps first.
const EYE := [250, 190, 140, 95, 55, 20, -20, -90, -90, -90, -90, -90, 40, 105, 160, 205, 240, 268, 290, 306, 318, 326]
const WOUND := 7  # the drawing at which it is shut
const CALM_BEAT := 5
const FLICKERS := {8: Vector2(-14, 6), 10: Vector2(16, -9)}  # lightning deep in the eye: one drawing each, dim
const DEPTH := {"title": 0, "menu": 1, "controls": 2, "fighters": 2, "stages": 3, "versus": 4, "fight": 4, "results": 4}
const MENUS := ["title", "menu", "controls", "fighters", "stages"]
const SHADER := """
shader_type canvas_item;
uniform sampler2D plate_a : filter_nearest, repeat_enable;
uniform sampler2D plate_b : filter_nearest, repeat_enable;
uniform vec2 span_a;   // units the whole plate would span: its centre square covers 600
uniform vec2 span_b;
uniform float ref_a;   // the plate's mean light: lit billows push the edge out
uniform float ref_b;
uniform float base;    // a fixed turn of the plate (the band is painted lying down)
uniform float spread;  // 1: the three depths start at different turns; 0: they stay aligned
uniform vec2 centre;   // all lengths are in units of 2 px
uniform vec2 metric;   // (1,1) a round eye, (1,0) an upright band
uniform float open;    // the shape's radius
uniform bool inside;   // cloud inside the shape (the band) or outside it (the eye)
uniform float angle;   // the turn so far
uniform float twist;   // extra turn at the centre: the swirl
uniform float night;   // 0..1, plate_a to plate_b
uniform float dawn;    // 0..1, a rose light
uniform float blood;   // 0 or 1: dark blood red, its lit parts only a brighter red
uniform float arms;    // how far the spiral arms push the edge
uniform float reach;   // how far the cloud's own light pushes it
uniform float wisps;   // how far curls reach off the edge
uniform vec3 key;      // the light of the scene it leads to, from the upper right, as on the fighters
uniform float n;       // the drawing's number: motes and curls move by it
uniform float motes;   // 0..1, how much dust
uniform vec3 flicker;  // x, y from the centre, and its strength
const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

vec3 layer(vec2 p, float a, float zoom) {
	float t = base + a + twist * (1.0 - clamp(length(p) / 300.0, 0.0, 1.0));
	vec2 q = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * p * zoom;
	vec3 c = texture(plate_a, 0.5 + q / span_a).rgb;
	return night > 0.0 ? mix(c, texture(plate_b, 0.5 + q / span_b).rgb, night) : c;
}

float lum(vec3 c) { return dot(c, vec3(0.3, 0.6, 0.1)); }

void fragment() {
	vec2 px = floor(UV * vec2(960.0, 540.0));
	vec2 p = (px + 0.5) * 0.5 - centre;
	float d = length(p * metric);
	float turn = atan(p.y, p.x) * metric.y + p.y * 0.02 * (1.0 - metric.y) + angle + d * 0.03;
	float wave = 0.7 * sin(2.0 * turn) + 0.3 * sin(5.0 * turn + 1.0);
	float side = inside ? -1.0 : 1.0;
	if (side * (d - open) < -arms - reach * (inside ? 0.23 : 0.5) - wisps) discard;  // clear of any cloud (the band's lightest texel is 0.227 over its mean): no plate is read
	vec3 mid = layer(p, angle, 1.0);                       // middle: its dark masses stand in front
	float edge = max(open + arms * wave - side * reach * (lum(mid) - mix(ref_a, ref_b, night)), inside ? 6.0 : -999.0);
	float depth = side * (d - edge);                       // above 0: in the cloud
	float dither = BAYER[int(px.x) % 4 + int(px.y) % 4 * 4] / 16.0;
	float curl = pow(max(0.0, sin(7.0 * turn + d * 0.12 - n * 0.4)), 3.0);
	bool wisp = depth <= 0.0 && depth > -wisps * curl && dither < 0.3 + 0.6 * curl + depth / (wisps + 0.01);
	if (depth <= 0.0 && !wisp) discard;
	vec3 c = layer(p, angle * 0.6 + 4.0 * spread, 1.35);   // far: smaller, slower
	if (lum(mid) < lum(c) - 0.01) c = mid;
	vec3 near = layer(p, angle * 1.7 + 2.0 * spread, 0.7); // near: larger, faster; only its lit parts show
	if (lum(near) > lum(c) + 0.03) c = near;
	c = mix(c, mix(vec3(0.27, 0.20, 0.22), vec3(0.78, 0.60, 0.55), clamp(lum(c) * 2.0, 0.0, 1.0)), 0.7 * dawn);
	vec2 cell = floor((px - vec2(-6.0, 3.0) * n) / vec2(2.0, 1.0));
	if (fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453) > 1.0 - 0.0016 * motes) c += 0.09;
	if (wisp) c += 0.05;
	c = mix(c, lum(c) * mix(vec3(1.12, 0.98, 0.90), key * 1.15, 0.35), 0.8);  // the plates are violet: storm grey in that light
	float faces = dot(p / max(d, 1.0) * metric, vec2(0.5, -0.87)) * (inside ? 1.0 : -1.0);
	faces = metric.y > 0.0 ? faces : clamp(p.x / 45.0, -0.8, 0.8);  // the upright band has a right side and a left one
	float cut = exp(-max(depth, 0.0) / 7.0) * (0.75 + 0.5 * lum(mid));
	c += key * max(faces, 0.0) * cut * 0.5;  // a bright edge where it faces the light,
	c *= 1.0 - 0.45 * max(-faces, 0.0) * exp(-max(depth, 0.0) / 26.0);  // a soft shadow on the other side,
	c += key * 0.05 * exp(-abs(depth - 30.0) / 30.0) * lum(c);  // and lit air within
	c = mix(c, mix(vec3(0.09, 0.0, 0.01), vec3(0.46, 0.04, 0.045), clamp(lum(c) * 2.0, 0.0, 1.0)), blood);
	c += flicker.z * vec3(0.06, 0.06, 0.09) * clamp(1.0 - length(p - flicker.xy) / 34.0, 0.0, 1.0);
	COLOR = vec4(floor(c * 32.0 + 0.5) / 32.0, 1.0);       // stepped tones, as the game's skies are painted
}
"""
## The outgoing screen is drawn a little way into the swirl, less than the clouds, so it sits behind them.
const PULL := """
shader_type canvas_item;
uniform float pull;
void fragment() {
	vec2 px = vec2(textureSize(TEXTURE, 0)) / vec2(960.0, 540.0);  // the shot's own pixels in one of the layout's
	vec2 p = UV * vec2(960.0, 540.0) - vec2(480.0, 270.0);
	float t = -0.35 * pull * (1.0 - clamp(length(p) / 600.0, 0.0, 1.0));
	vec2 q = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * p / (1.0 + 0.05 * pull);
	COLOR = texture(TEXTURE, ((floor(q * px) + 0.5) / px + vec2(480.0, 270.0)) / vec2(960.0, 540.0));
}
"""
const CALM := """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float amount;
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	COLOR = vec4(mix(c, vec3(dot(c, vec3(0.3, 0.6, 0.1))), 0.45 * amount), 1.0);  // the screen's own shade does the darkening
}
"""

static var reduced := false  # reduced motion (the user arg reduced_motion=1): DITHER for every change, Calm at once
static var current: Transition = null
static var ground := "dusk"  # whose light (content/lighting) is on the cloud: the map of the fight, the Causeway's in the menus (view/main.gd)
static var bloody := false  # the next breeze follows a Decisive Victory: it is blood (view/main.gd _open_results)
static var compiled := 0  # shaders made so far: each of the texts above once in a run, never once a transition
static var _shaders := {}

var kind: Kind
var dir := 1  # DRIFT: -1 crosses left to right (back)
var blood := false
var shot: Texture2D = null  # the last drawn frame: the old screen, or the transition it interrupts
var at := 0.0  # game frames played
var _held := 0.0  # game frames the tempest has stayed shut for `wait`
var _words: Control = null  # what it waits for, in words (_say)
var _said := ""
var _extra := 0  # drawings it turned on meanwhile
var _old := TextureRect.new()
var _storm := ColorRect.new()
var _speed := 1.0
var _drawn := 0  # the drawing on screen: it is set up once, not once a frame


static func shader(code: String) -> Shader:
	if not _shaders.has(code):
		var made := Shader.new()
		made.code = code
		_shaders[code] = made
		compiled += 1
	return _shaders[code]


const BUBBLE := preload("res://art/shaders/shield_bubble.gdshader")  # view/main.gd's, the same resource


## Draws `mat` on one pixel for one frame, so it is compiled at a moment of our choosing (view/main.gd's shield
## bubble). Give it parameters that draw nothing. `mesh`: for what is drawn as a mesh, which is built apart.
static func prime(parent: Node, mat: Material, mesh := false) -> void:
	var dot: CanvasItem = Tri.new() if mesh else ColorRect.new()
	if dot is ColorRect:
		dot.size = Vector2.ONE
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.material = mat
	parent.add_child(dot)
	RenderingServer.frame_post_draw.connect(dot.queue_free, CONNECT_ONE_SHOT)


const HOLD_MOST := 600.0  # game frames: then it opens whatever `wait` says
static var wait := Callable()  # true while the fight behind the shut tempest is not ready: view/main.gd reads the rest of the art there
static var fresh: Array[Texture2D] = []  # pictures read and not yet drawn (Toucher)
static var touching := DisplayServer.get_name() != "headless"  # tests draw nothing: they would only hold every picture


## A picture was read from the disk: it is drawn once at the next frame, so the graphics card has it before a fight shows it.
static func read(tex: Texture2D) -> void:
	if touching and tex != null:
		fresh.append(tex)


## One see-through triangle of one pixel, drawn as a mesh.
class Tri extends Node2D:
	static var dot: ImageTexture = null

	func _draw() -> void:
		if dot == null:
			dot = ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8))
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array([0, 1, 2]),
				PackedVector2Array([Vector2.ZERO, Vector2(1, 0), Vector2(0, 1)]), PackedColorArray([Color(1, 1, 1, 0.01), Color(1, 1, 1, 0.01), Color(1, 1, 1, 0.01)]),
				PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]), PackedInt32Array(), PackedFloat32Array(), dot.get_rid())
		if material == null:  # a line is a third kind, for the plain shader only: the pause's and the select's
			draw_line(Vector2.ZERO, Vector2(1, 1), Color(1, 1, 1, 0.01))


## Draws each picture just read once, one faint pixel behind everything. A browser may hand a picture to the graphics
## card only when it is first drawn: for a fighter's 16 MB sheet that was a stopped frame in the middle of his move.
class Toucher extends Node2D:
	const BIG := 1024

	func _process(_delta: float) -> void:
		if not Transition.fresh.is_empty():
			queue_redraw()

	func _draw() -> void:
		for tex: Texture2D in take():
			draw_texture_rect(tex, Rect2(0, 0, 1, 1), false, Color(1, 1, 1, 0.01))

	## This frame's share of Transition.fresh, taken out of it: every small picture and one large sheet. Four fighters'
	## sheets at once were one long stopped frame.
	static func take() -> Array[Texture2D]:
		var now: Array[Texture2D] = []
		var later: Array[Texture2D] = []
		var big := false
		for tex: Texture2D in Transition.fresh:
			if maxi(tex.get_width(), tex.get_height()) < BIG or not big:
				big = big or maxi(tex.get_width(), tex.get_height()) >= BIG
				now.append(tex)
			else:
				later.append(tex)
		Transition.fresh = later
		return now


## Draws each shader once, one pixel behind everything, at the start of a run (under the title): a browser takes 50 to
## 560 ms to compile one at its first draw, which would land on the first breeze, tempest and pause.
static func warm(host: Node) -> void:
	var layer := CanvasLayer.new()
	layer.name = "TransitionWarmUp"
	layer.layer = -100  # the fight, the menu and the title all cover it
	# and the swamp's adding light (StageView._sharp_add), else compiled on the swamp's first draw
	# and what a fight draws with: compiled at its first use, each stopped the first match for a moment (the fighters'
	# light, the even pixels of slashes and effects, the move trails, the aura's edge, the glow of his state, the spent stripe, the shield)
	var speck := ImageTexture.create_from_image(Image.create(3, 3, false, Image.FORMAT_RGBA8))
	for made: Shader in [shader(SHADER), shader(PULL), shader(CALM), shader(Tempest.DITHER), shader(Tempest.GILT_SHADER), StageView._sharp_add(),
			FramePlayer.LIGHT, FramePlayer.SHARP, MoveFx.GRID, Aura.EDGE, StatusGlow.GLOW, Stripes.SPEND, BUBBLE,
			shader(CloseView.LETTERS), shader(ResultsScreen.DARK), shader(TitleShine.LIGHT), shader(MapScreen.CARVED), shader(MenuStorm.FIRE_CODE),
			shader(PausePanel.SHADE), shader(CreditsScreen.FADE), shader(CampFire.FLAMES), shader(SelectScene.FIRE_CODE), shader(SelectScene.CAMP_LIGHT), shader(FighterSelect.FACES),
			preload("res://art/shaders/liquid.gdshader"), preload("res://art/shaders/puddles.gdshader"), ImpiProps.GHOST, Decisive.SHADER]:
		var dot := TextureRect.new()  # a smoothed picture, as nearly every one of them draws: some drivers build once more for it
		dot.texture = speck
		dot.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		dot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		dot.size = Vector2.ONE
		dot.material = ShaderMaterial.new()
		(dot.material as ShaderMaterial).shader = made
		layer.add_child(dot)
	var plain := TextureRect.new()
	plain.texture = speck
	plain.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	plain.material = MenuFx.additive()
	layer.add_child(plain)
	host.add_child(layer)
	RenderingServer.frame_post_draw.connect(layer.queue_free, CONNECT_ONE_SHOT)
	# a shader is built once for rectangles and once more for triangle meshes: the move effects draw only meshes, so the
	# dot above did not make theirs ready (a freeze at the Knight's first effect move, and at the Vanguard's first tiger), nor the plain one's (first HUD arrow)
	# nor the fires' (the first rules screen and the first camp)
	var meshes := CanvasLayer.new()
	meshes.name = "MeshWarmUp"
	meshes.layer = -100
	# nor the finishing blow's: the two halves, the blood added up, the wave
	for made: Shader in [MoveFx.GRID, preload("res://art/shaders/spirit.gdshader"), Beast.SHADER, FramePlayer.LIGHT, null, shader(MenuStorm.FIRE_CODE), shader(SelectScene.FIRE_CODE), shader(CampFire.FLAMES)]:
		var tri := Tri.new()
		if made != null:
			tri.material = ShaderMaterial.new()
			(tri.material as ShaderMaterial).shader = made
		meshes.add_child(tri)
	var adds := Tri.new()
	adds.material = MenuFx.additive()
	meshes.add_child(adds)
	meshes.add_child(ShockWave.new())  # its age is under 0: nothing is seen
	var lens := Hud.Lens.new()  # what is cut to a shape has shaders of its own, two of them: the first fighter struck out of the view stopped the game for 80 to 120 ms
	lens.r = 2.0
	lens.body.texture = speck
	lens.body.region_rect = Rect2(0, 0, 3, 3)
	lens.visible = true
	meshes.add_child(lens)
	host.add_child(meshes)
	RenderingServer.frame_post_draw.connect(meshes.queue_free, CONNECT_ONE_SHOT)
	var under := CanvasLayer.new()  # stays: pictures are read all through a run
	under.name = "PictureWarmUp"
	under.layer = -100
	under.add_child(Toucher.new())
	host.add_child(under)



## The transition for the screen on top changing: [] for none, else [kind, dir].
static func between(from: String, to: String) -> Array:
	if from == "" or from == to or not DEPTH.has(from) or not DEPTH.has(to):
		return []
	if reduced:
		return [Kind.DITHER, 1]
	if from == "title":
		return []  # the menu glides in by itself (MenuScene.arrive)
	if to == "fight":
		return [Kind.COVER, 1]
	return [Kind.PUFF if to in MENUS else Kind.DRIFT, -1 if DEPTH[to] < DEPTH[from] else 1]


## Called by view/main.gd after the screens were swapped, before the new one is first drawn.
static func change(host: Node, from: String, to: String) -> Transition:
	var how := between(from, to)
	return null if how.is_empty() else play(host, how[0], how[1])


## Never awaited; nothing waits on it. One read of the last frame, at the window's size (headless has none: it plays without).
static func play(host: Node, k: Kind, direction := 1) -> Transition:
	var made := Transition.new()
	made.kind = k
	made.dir = direction
	made.blood = bloody and k == Kind.DRIFT
	bloody = false
	if k != Kind.PUFF and DisplayServer.get_name() != "headless":
		var image: Image = host.get_viewport().get_texture().get_image()
		if image != null and not image.is_empty():
			made.shot = ImageTexture.create_from_image(image)
	if is_instance_valid(current):
		current.free()  # the shot already holds its last frame: no jump
	current = made
	host.add_child(made)
	if CUES.has(k):
		Sfx.ui(CUES[k])
	return made


## A tempest shown here can stay shut for `wait`: not headless (no screen) and not with reduced motion (no tempest).
static func holds() -> bool:
	return DisplayServer.get_name() != "headless" and not reduced


## It is shut and waits: nothing else is to be seen or played.
static func waits() -> bool:
	return is_instance_valid(current) and current._held > 0.0


## The tempest is being drawn over a fight's start (headless has no old screen, so nothing is hidden and no one waits).
static func covering() -> bool:
	return is_instance_valid(current) and current.kind == Kind.COVER and current.shot != null


static func smooth(u: float) -> float:  # a slow start and a settle
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


func _ready() -> void:
	layer = 60  # over every screen
	_old.texture = shot
	_old.expand_mode = TextureRect.EXPAND_IGNORE_SIZE  # the frame is the window's size, the screen 960 x 540
	_old.size = StageView.SCREEN
	_old.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_old.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_old.visible = shot != null
	add_child(_old)
	if kind == Kind.DITHER:
		_old.material = _material(Tempest.DITHER)
		_storm.free()  # no cloud
	else:
		if kind == Kind.COVER:
			_old.material = _material(PULL)
		var look := _material(SHADER)
		var plates: Array = PLATES[kind]
		for i in 2:
			var art: Texture2D = plates[i]
			look.set_shader_parameter("plate_" + "ab"[i], art)
			look.set_shader_parameter("span_" + "ab"[i], Vector2(art.get_size()) * 600.0 / minf(art.get_width(), art.get_height()))
			look.set_shader_parameter("ref_" + "ab"[i], plates[2 + i])
		look.set_shader_parameter("blood", float(blood))
		look.set_shader_parameter("key", Color(String(Lighting.of(ground).get("key", "#ffe2b8"))))
		_storm.material = look
		_storm.size = StageView.SCREEN
		_storm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_storm)
	_show(0)


func _material(code: String) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = shader(code)
	return made


## Small words low on the shut tempest; "" takes them away.
func _say(text: String) -> void:
	if _words == null and text != "":
		_words = Control.new()
		_words.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_words.draw.connect(func() -> void:
			Tempest.pixels(_words, Vector2(StageView.SCREEN.x / 2.0, StageView.SCREEN.y - 40.0), _said, Tempest.CREAM, Color("0c0808")))
		add_child(_words)
	if _words != null and text != _said:
		_said = text
		_words.queue_redraw()


func _process(delta: float) -> void:
	var real: float = minf(delta * 60.0, float(Tempest.Motion.TICKS))  # a stopped frame costs one drawing, not the whole cloud
	var shut: float = float((WOUND + CALM_BEAT) * Tempest.Motion.TICKS)
	if kind == Kind.COVER and at < shut and at + real * _speed >= shut and (_held < HOLD_MOST or Packs.waits != "") and wait.is_valid() and wait.call():
		_held += real  # shut and slowly turning, as in its calm beat, only longer
		_say(Packs.waits)  # a fighter still downloading (view/packs.gd): it stays shut for him, and says how far he is
		if int(_held / Tempest.Motion.TICKS) != _extra:
			_extra = int(_held / Tempest.Motion.TICKS)
			_show(_drawn)
		return
	_say("")
	at += real * _speed
	if at >= FRAMES[kind]:
		if current == self:
			current = null
		queue_free()
	elif int(at / _hold()) != _drawn:
		_drawn = int(at / _hold())
		_show(_drawn)


## Frames a drawing stands.
func _hold() -> int:
	return 1 if kind == Kind.PUFF else Tempest.Motion.TICKS


func _show(d: int) -> void:
	if kind == Kind.DITHER:
		(_old.material as ShaderMaterial).set_shader_parameter("keep", 1.0 - Tempest.Motion.keep(d, FRAMES[kind] / Tempest.Motion.TICKS))
		return
	var set_to := {"centre": Vector2(240, 135), "metric": Vector2.ONE, "inside": false, "night": 0.0, "dawn": 0.0,
		"base": 0.0, "spread": 1.0, "arms": 26.0, "reach": 160.0, "n": float(d), "motes": 1.0, "wisps": 16.0, "flicker": Vector3.ZERO}
	if kind == Kind.COVER:
		_old.visible = shot != null and d < WOUND
		(_old.material as ShaderMaterial).set_shader_parameter("pull", smooth(d / float(WOUND)))
		var out := (d - WOUND - CALM_BEAT + 1) / 10.0  # 0..1 over the unwinding
		var spot: Vector2 = FLICKERS.get(d, Vector2.ZERO)
		set_to.merge({"open": EYE[mini(d, EYE.size() - 1)],
			"n": float(d + _extra), "angle": 1.3 * smooth(d / float(WOUND)) + 0.03 * (clampi(d - WOUND, 0, CALM_BEAT - 1) + _extra) + 1.3 * smooth(out),
			"twist": 3.0 * smooth(d / float(WOUND)) * (1.0 - smooth(out)),
			"night": clampf((d - 3) / 5.0, 0.0, 1.0), "dawn": 0.8 * clampf((d - WOUND - 1) / 5.0, 0.0, 1.0),
			"flicker": Vector3(spot.x, spot.y, 1.0 if FLICKERS.has(d) else 0.0)}, true)
	elif kind == Kind.PUFF:
		var x := 480 - 60 * d  # from edge to edge
		set_to.merge({"centre": Vector2(x if dir > 0 else 480 - x, 135), "metric": Vector2(1, 0), "inside": true, "open": 6.0, "base": PI / 2.0,
			"spread": 0.0, "arms": 8.0, "reach": 600.0, "angle": 0.05 * d * dir, "twist": 0.9 * dir, "wisps": 24.0, "motes": 0.0}, true)
	else:
		var x := 610 - 62 * (d + 1)  # the band's middle, and the seam between the screens under it
		var seam := clampi(x, 0, 480) * 2
		if dir < 0:
			x = 480 - x
		if shot != null:  # the old screen's own part ahead of the band
			var part := AtlasTexture.new()
			part.atlas = shot
			var px: Vector2 = shot.get_size() / StageView.SCREEN
			part.region = Rect2(Vector2(0 if dir > 0 else 960 - seam, 0) * px, Vector2(seam, 540) * px)
			_old.texture = part
			_old.size = Vector2(seam, 540)
			_old.position.x = 0 if dir > 0 else 960 - seam
			_old.visible = seam > 0  # a region of no width is the whole atlas
		set_to.merge({"centre": Vector2(x, 135), "metric": Vector2(1, 0), "inside": true, "open": 20.0, "base": PI / 2.0,
			"spread": 0.0, "arms": 8.0, "reach": 1100.0, "angle": 0.05 * d * dir, "twist": 0.9 * dir, "wisps": 0.0 if blood else 34.0, "motes": 0.0}, true)  # its dotted curls would look like thin pink
	for key: String in set_to:
		(_storm.material as ShaderMaterial).set_shader_parameter(key, set_to[key])


## Any press plays the rest at 3x. It is not consumed: the screen underneath acts on it in the same frame.
func _input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and not event is InputEventMouseMotion and not event is InputEventJoypadMotion:
		_speed = HURRY


## The pause panel's and the results' treatment of the frozen fight (the owner turned down a cloud frame there): the
## colour drained a little under the screen's own shade, in four held steps; nothing moves. Added first, under the screen's own.
class Calm:
	extends ColorRect

	var _at := 0.0

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var look := ShaderMaterial.new()
		look.shader = Transition.shader(CALM)
		material = look
		_process(0.0)

	func _process(delta: float) -> void:
		_at += delta * 60.0
		var steps: int = Tempest.Motion.PANEL_IN / Tempest.Motion.TICKS
		var n: int = steps if Transition.reduced else mini(int(_at / Tempest.Motion.TICKS) + 1, steps)
		(material as ShaderMaterial).set_shader_parameter("amount", float(n) / steps)
		set_process(n < steps)
