class_name ShockWave
extends MultiMeshInstance2D
## The wave of dust and embers that runs out behind a finishing blow's burst (view/finisher.gd, whose wave() says where and
## when): in front of the map, under the fighters. What the map has loose answers it (StageView.shoved(), stirred()), and a soft
## light goes with it (Lighting.wave). One draw call; its grains move in art/shaders/shock_wave.gdshader. View only.

const GRAINS := 4200
const REACH := 330.0  # art px, a whole one's
const LIFE := 32.0
const PACE := 0.12  # how soon it is spent: the way left shrinks by this share a frame
const STIRS := 90  # frames until the map is still again

static var _all: MultiMesh


func _init() -> void:
	if _all == null:
		var dice := RandomNumberGenerator.new()
		dice.seed = 5
		_all = MultiMesh.new()
		_all.use_custom_data = true
		_all.mesh = QuadMesh.new()
		_all.instance_count = GRAINS
		_all.custom_aabb = AABB(Vector3(-2000, -2000, -1), Vector3(4000, 4000, 2))
		for k in GRAINS:
			_all.set_instance_transform_2d(k, Transform2D.IDENTITY)
			_all.set_instance_custom_data(k, Color(fposmod(k * 0.618034, 1.0), dice.randf(), dice.randf(), 0.25 if k % 41 == 0 else [0.0, 0.75, 0.0, 1.0, 0.0, 0.0, 0.75, 0.0, 1.0, 0.0, 0.5, 0.0, 0.0][k % 13]))
	multimesh = _all
	material = ShaderMaterial.new()
	material.shader = preload("res://art/shaders/shock_wave.gdshader")


## Shows `wave` ({at, way, age, size, light, blood} or {}) over `stage`; `ground` is the map's id.
func _t_place(wave: Dictionary, stage: Stage, ground: String) -> void:
	visible = not wave.is_empty() and wave.age < LIFE
	if not visible:
		return
	_all.visible_instance_count = int(GRAINS * (0.6 if wave.size < 1.0 else 1.0) * (1.0 if Lighting.level() == Lighting.FULL and not DrawSize.low else 0.5))
	position = wave.at
	var m := material as ShaderMaterial
	m.set_shader_parameter("age", float(wave.age))
	m.set_shader_parameter("way", wave.way)
	m.set_shader_parameter("pace", PACE)
	m.set_shader_parameter("reach", REACH * wave.size)
	m.set_shader_parameter("life", LIFE * lerpf(0.5, 1.0, wave.size))
	m.set_shader_parameter("deck", Vector2(stage.floor_left, stage.floor_right) * 2.0 / Stage.SUB - Vector2.ONE * wave.at.x)
	m.set_shader_parameter("ground", stage.floor_y * 2.0 / Stage.SUB - wave.at.y)
	m.set_shader_parameter("warm", (wave.light as Color).lerp(Color("e0a060"), 0.45))
	m.set_shader_parameter("dust", (Effects.GROUNDS[ground][1] if Effects.GROUNDS.has(ground) else Color("cbb48e")) * Color(wave.light, 1.0).lerp(Color.WHITE, 0.5))
	m.set_shader_parameter("red", Color8(70, 5, 9, 255 if wave.blood else 0))


func place(wave: Dictionary, stage: Stage, ground: String) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_place(wave, stage, ground)
	preload("res://view/_probe.gd").add("shock_wave.place", Time.get_ticks_usec() - _t0)
