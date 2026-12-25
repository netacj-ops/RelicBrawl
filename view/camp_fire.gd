class_name CampFire
extends Node2D
## The select's fire pit, before the fighters (the owner: "as people join the fire pit, whoosh, it gets more hot ... reactive ...
## multi-layered"). The flames' foot is this node's place. `want` is its heat, 0 low embers to 1 a roaring pit; hotter it is taller, whiter
## at heart, throws more sparks and lights farther (fire()). It answers: whoosh() when somebody joins (the flames duck, shoot up, a
## wave of light runs out), puff() for a chip put down, in the player's colour for a moment, gust() for a pointer passing fast.
## Back to front: light on the ground, the pit, the wide slow flames, the main ones, tongues, the stones before them, sparks,
## smoke, shimmer. The flames stay in the gap between the two inner fighters. All of it eases and may be started again any time.
## Reduced motion: a still flame of the right height. A slow PC: no smoke, no shimmer, fewer sparks.

const ROOM := Vector2(176, 264)  # the flames', px: two to a dot
const COALS := 2.0  # the flames' lowest row over their foot
const DUCK := 6  # ticks the flames draw in before they shoot up
const TONGUES: Texture2D = preload("res://art/fx/kn_fire_1.png")  # the Knight's small fire: a tongue tears off now and then
const TONGUE := Vector2(35, 67)
## The air over it wavers.
const SHIMMER := """shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float t = 0.0;
uniform float much = 0.0;
void fragment() {
	float edge = smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x) * smoothstep(0.0, 0.5, UV.y) * smoothstep(1.0, 0.85, UV.y);
	float x = sin(UV.y * 34.0 + t * 5.0) + 0.6 * sin(UV.y * 71.0 + t * 8.3);
	COLOR = vec4(textureLod(screen, SCREEN_UV + vec2(x * 0.0011 * much * edge, 0.0), 0.0).rgb, edge > 0.01 ? 1.0 : 0.0);
}"""

var pit: Texture2D
var want := 0.3
var heat := 0.1
var hush := 0  # ticks it holds its breath
var tint := MenuFx.EMBER  # a player's colour, for a moment
var _tinted := 0.0
var _whooshed := -999
var _puffed := -999
var _bend := 0.0
var _bend_by := 0.0
var _t := 0
var _burn := 0  # the flames' own time: it stops while they hold their breath
var _calm := Transition.reduced
var _ground := Node2D.new()
var _bed := Node2D.new()
var _flames := Node2D.new()
var _front := Node2D.new()
var _light := Node2D.new()
var _smoke := Node2D.new()
var _shimmer: ColorRect = null


func _init(picture: Texture2D) -> void:
	pit = picture
	for n: Node2D in [_ground, _light]:
		n.material = MenuFx.additive()
	for n: Node2D in [_bed, _front]:
		var sharp := ShaderMaterial.new()
		sharp.shader = CloseView.SHARP
		n.material = sharp
	var burning := ShaderMaterial.new()
	burning.shader = Transition.shader(SelectScene.FIRE_CODE)
	burning.set_shader_parameter("dots", ROOM / 2.0)
	_flames.material = burning
	_ground.draw.connect(_draw_ground)
	_bed.draw.connect(_draw_pit.bind(_bed, false))
	_flames.draw.connect(_draw_flames)
	_front.draw.connect(_draw_pit.bind(_front, true))
	_light.draw.connect(_draw_light)
	_smoke.draw.connect(_draw_smoke)
	if not _calm and not DrawSize.low:
		_shimmer = ColorRect.new()
		_shimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var air := ShaderMaterial.new()
		air.shader = Transition.shader(SHIMMER)
		_shimmer.material = air
		_shimmer.size = Vector2(150, 150)
		add_child(_shimmer)
	for n: Node2D in [_ground, _bed, _flames, _front, _light, _smoke]:
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(n)


## Somebody joined.
func whoosh() -> void:
	_whooshed = _t


## A chip came down: a puff in his colour.
func puff(colour: Color) -> void:
	_puffed = _t
	tint = colour
	_tinted = 1.0


## The wind of a pointer that passes by, px a tick.
func gust(by: float) -> void:
	if not _calm:
		_bend_by += clampf(by * 0.0016, -0.05, 0.05)


## What a whoosh adds now: under 0 while the flames draw in.
func surge() -> float:
	var age: int = _t - _whooshed
	if _calm:
		return 0.0
	if age < DUCK:
		return -0.6 * heat * sin(PI / 2.0 * age / DUCK)
	return 0.85 * minf((age - DUCK + 1) / 3.0, 1.0) * exp(-maxf(age - DUCK - 3, 0.0) / 13.0)


## How bright it burns now, flicker and all, 0 to 1.6.
func fire() -> float:
	var f: float = 0.0 if _calm else 0.07 * sin(_t * 0.13) + 0.05 * sin(_t * 0.31 + 5.0) + 0.04 * sin(_t * 0.53)
	return clampf((heat * (1.0 + f) + surge() + (0.0 if _calm else 0.24 * exp(-(_t - _puffed) / 9.0))) * (0.6 if hush > 0 else 1.0), 0.05, 1.6)


func tick() -> void:
	_t += 1
	hush = maxi(hush - 1, 0)
	_burn += int(hush == 0)
	heat = lerpf(heat, want, 0.05)
	_tinted *= 0.94
	_bend_by = (_bend_by - _bend * 0.09) * 0.86
	_bend += _bend_by
	for n: Node2D in [_ground, _bed, _flames, _front, _light, _smoke]:
		n.queue_redraw()
	if _shimmer != null:
		var hot: float = clampf((fire() - 0.45) * 1.6, 0.0, 1.0)
		_shimmer.visible = hot > 0.0
		_shimmer.position = Vector2(-75, -COALS - _high() - 90.0)
		(_shimmer.material as ShaderMaterial).set_shader_parameter("much", hot)
		(_shimmer.material as ShaderMaterial).set_shader_parameter("t", fmod(_t / 60.0, 600.0))


## How high the flames stand, px.
func _high() -> float:
	return ROOM.y * minf(0.34 + 0.3 * fire(), 0.72)


func _draw_ground() -> void:
	var f := maxf(fire() - 0.15, 0.0)  # a low fire's is in the picture
	var ink := MenuFx.EMBER.lerp(tint, 0.45 * _tinted)
	MenuFx.glow(_ground, Vector2(0, -8), Vector2(560 + 420 * f, 120 + 60 * f), ink, 0.5 * f)
	var age: float = (_t - _whooshed - DUCK) / 26.0
	if age > 0.0 and age < 1.0 and not _calm:  # the wave of hot light
		var u: float = 1.0 - pow(1.0 - age, 2.0)
		MenuFx.glow(_ground, Vector2(0, -8), Vector2(200 + 1700 * u, 60 + 420 * u), MenuFx.EMBER, 0.3 * (1.0 - age), true)
		MenuFx.glow(_ground, Vector2(0, -8), Vector2(200 + 1500 * u, 60 + 380 * u), MenuFx.EMBER, 0.45 * (1.0 - age))


## The pit's picture; `front`: only its stones before the flames.
func _draw_pit(on: Node2D, front: bool) -> void:
	var lit: float = 0.86 + 0.4 * fire()
	var ink := Color(lit, lit * 0.96, lit * 0.9)
	var at := SelectScene.place("camp_pit") - SelectScene.HEARTH
	var size := Vector2(pit.get_size())
	if front:
		on.draw_texture_rect_region(pit, Rect2(at.x, 4, size.x, size.y + at.y - 4.0), Rect2(0, 4.0 - at.y, size.x, size.y + at.y - 4.0), ink)
		return
	on.draw_texture(pit, at, ink)
	for k in 14:  # the coals
		var spot := Vector2((k * 37 % 80) - 40, -14 + (k * 23 % 15))
		MenuFx.speck(on, spot, Color(1.0, 0.32 + 0.3 * sin(_t * 0.03 + k * 1.7) * fire(), 0.12, 0.7))


func _draw_flames() -> void:
	var m := _flames.material as ShaderMaterial
	m.set_shader_parameter("t", 0.4 if _calm else fmod(_burn / 3 / 20.0, 200.0))  # 20 drawings a second
	m.set_shader_parameter("bend", _bend)
	m.set_shader_parameter("hot", clampf(fire() - 0.35, 0.0, 1.0))
	m.set_shader_parameter("tint", 0.4 * _tinted)
	# which (8 and up: the wide slow ones), how far beside, how far down, how high
	for f: Array in [[8.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.0, 1.0], [1.0, -17.0, 2.0, 0.5], [2.0, 18.0, 2.0, 0.44], [3.0, -8.0, 4.0, 0.26], [4.0, 10.0, 4.0, 0.22]]:
		var r := Rect2(Vector2(f[1] - ROOM.x / 2.0, f[2] - COALS - ROOM.y), ROOM)
		var ink := Color(MenuFx.EMBER.lerp(tint, 0.7 * _tinted), clampf((_high() / ROOM.y - 0.18) / 0.55 * f[3] / 1.6, 0.0, 1.0))
		_flames.draw_polygon([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [ink, ink, ink, ink],
				[Vector2(f[0], 0), Vector2(f[0] + 0.999, 0), Vector2(f[0] + 0.999, 1), Vector2(f[0], 1)])


## The heart, the sparks and what tears off.
func _draw_light() -> void:
	var f := fire()
	MenuFx.glow(_light, Vector2(0, -COALS - 24.0), Vector2(150, 150 + 40 * f), MenuFx.EMBER.lerp(MenuFx.PALE, 0.4), 0.34 * f)
	if _calm:
		return
	for k in int((8 + 34 * minf(f, 1.0)) / (2 if DrawSize.low else 1)):
		var life: int = 80 + (k * 37) % 70
		var u: float = float((_t + k * 53) % life) / life
		var at := Vector2(((k * 17) % 53) - 26 + sin(_t * 0.04 + k * 2.0) * 12.0 * u + _bend * 160.0 * u, -COALS - 20.0 - u * (_high() * 0.8 + (k * 13) % 80))
		MenuFx.speck(_light, at, Color(MenuFx.EMBER.lerp(MenuFx.PALE, 1.0 - u), sin(u * PI) * clampf(0.3 + f, 0.0, 1.0)))
	var cell: int = (_t / 5) % 13  # six drawings of a tongue, then a rest
	if cell < 6 and f > 0.4:
		_light.draw_texture_rect_region(TONGUES, Rect2(Vector2([-22, 14, 2, -8][(_t / 65) % 4] - 35.0 + _bend * 90.0, -COALS - _high() * 0.62 - 134.0 * 0.7), TONGUE * 2.0), Rect2(Vector2(cell * TONGUE.x, 0), TONGUE), Color(1, 1, 1, 0.6 * clampf(f, 0.0, 1.0)))


func _draw_smoke() -> void:
	if _calm or DrawSize.low:
		return
	for k in 5:
		var u: float = fposmod(_t / 230.0 + k / 5.0, 1.0)
		var wide: float = 34.0 + 70.0 * u
		MenuFx.glow(_smoke, Vector2(sin(u * 5.0 + k * 2.0) * 12.0 + 24.0 * u + _bend * 200.0 * u, -COALS - _high() * 0.75 - 80.0 * u), Vector2(wide, wide), Color("8c9490"), 0.10 * sin(u * PI))
