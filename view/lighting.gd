class_name Lighting
extends Node2D
## The map's light on the fight, all of it in one place: the fighters' key light (art/shaders/fighter_light.gdshader,
## through of()), their cast shadows, the light's shafts behind them, the haze and the darker foreground and corners
## (in the stage layers' own shader, art/shaders/stage_grade.gdshader),
## and a hit's light on the two fighters and the floor. One block a map: stage.json "mood"; what it leaves out comes
## from BASE. A map without one keeps the light it had. The player's setting: Full, Simple (the fighters' light without
## a look at their outline, no cast shadows, no corners: about the old cost) or Off (the light as it was).
## View only: it reads the sim and never writes it.

enum {OFF, SIMPLE, FULL}
const NAMES := ["Off", "Simple", "Full"]
const BASE := {"dir": [0.5, -0.87], "key": "#ffffff", "key_strength": 1.0, "rim_px": 3, "lit": 1.1, "lit_tint": 0.65,
	"ambient": "#808080", "ambient_strength": 0.4, "exposure": 0.75, "shadow": "#202020", "shade": 0.4, "outline": 0.0,
	"cast": {"lean": 0.4, "fall": 0.28, "alpha": 0.5, "contact": 0.65}, "haze": ["#ffffff", 0.0], "edges": 0.4, "front": 0.3, "pool": 0.14}
## What keeps the fight readable (tests/view/test_lighting.gd): [least, most].
const LIMITS := {"exposure": [0.55, 1.0], "shade": [0.0, 0.5], "rim_px": [1, 3], "edges": [0.0, 0.7], "front": [0.0, 0.5], "outline": [0.0, 0.7], "pool": [0.0, 0.2]}
const VIEW := 2.0  # view px a world px, as main.gd's VIEW_SCALE
const QUAD := Vector2(400, 21)  # a shadow's piece of floor: 3 px over the floor line, 18 under it
const WARM := Color(1.0, 0.72, 0.42)  # a spark's light, whatever the map's
const GHOST := Color(0.6, 0.86, 1.0)  # the light of the Highlander's ghost bear, and of its blow
const BEAR_LIT: Array[float] = [0.2, 0.35, 0.55, 0.8]  # how strong, by its step
const BEAR_OUT := 34  # the frame it begins to go
const FLASH_REACH := 80.0
const FLASH_FRAMES := 8
const SHARP := preload("res://view/sharp_pixels.gdshader")
const GRADE := preload("res://art/shaders/stage_grade.gdshader")

static var mode := FULL
static var path: String = "" if DisplayServer.get_name() == "headless" or OS.has_feature("movie") else "user://lighting.json"  # "": nothing read or kept; tests point it elsewhere
static var _loaded := false

signal relit  ## the level changed: the fighters need their light anew (main.gd)

var _id := ""
var _mood: Dictionary = {}  # the block shown; {} = none
var _level := -1
var _floor := Rect2()  # the main floor's top line, view px: x and width, y; its height is the face a shadow falls on
var _flash := {}  # {at: view px, f: the frame it came, life, strength}
var _now := 0
var _bear := -1  # whose ghost bear stands (_bear_of)
var grade: ShaderMaterial = null  # the stage's layers' material (main.gd): on Full its shader also makes the haze, the darker foreground and corners
var _beams := Node2D.new()  # the light's shafts, added
var _glow := Node2D.new()  # a hit's light on the floor, added
var _shadows: Array[Shade] = []


static func load_file() -> void:
	if _loaded:
		return
	_loaded = true
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if data is Dictionary and NAMES.has(data.get("mode")):
		mode = NAMES.find(data.mode)


static func set_mode(value: int) -> void:
	_loaded = true
	mode = value
	if path == "":
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"mode": NAMES[mode]}))


## What is shown: the player's setting, and no more than Simple on a PC that turned out slow (view/draw_size.gd).
static func level() -> int:
	load_file()
	return mini(mode, SIMPLE) if DrawSize.low else mode  # shortcut: the slow PC's step for the picture's size is reused; its own step before that one, once the cost is measured on a real graphics card


## Stage `id`'s block, whole; {} for a map that has none yet.
static func block(id: String) -> Dictionary:
	var own: Variant = StageView.info(id).get("mood")
	if not own is Dictionary:
		return {}
	var out: Dictionary = BASE.merged(own, true)
	out.cast = (BASE.cast as Dictionary).merged(own.get("cast", {}), true)
	return out


## The light on a fighter's drawing on stage `id`, for FramePlayer.set_light().
static func of(id: String) -> Dictionary:
	var m: Dictionary = block(id)
	if m.is_empty() or level() == OFF:
		return StageView.info(id).get("light", {})
	var full: bool = level() == FULL
	return {"strong": 1.0, "reach": 1.0 if full else 0.0, "ambient": m.ambient, "ambient_strength": m.ambient_strength,
		"exposure": m.exposure, "rim_dir": m.dir, "key": m.key, "key_strength": m.key_strength, "lit": m.lit,
		"lit_tint": m.lit_tint, "shadow_c": m.shadow, "shade": m.shade, "rim_px": int(m.rim_px),
		"outline": m.outline if full else 0.0, "contact": 0.0 if full else float(m.cast.contact) * 0.7}  # full: the cast shadow has the oval


func _init() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_beams.material = add
	_beams.draw.connect(_draw_beams)
	add_child(_beams)
	for i in 4:
		var s := Shade.new()
		s.material = ShaderMaterial.new()
		(s.material as ShaderMaterial).shader = preload("res://art/shaders/cast_shadow.gdshader")
		s.visible = false
		add_child(s)
		_shadows.append(s)
	_glow.material = add
	_glow.draw.connect(_draw_glow)
	add_child(_glow)


## The materials main.gd draws once under the loading cloud, so no shader is built in the fight's first frame.
func warm() -> Array[Material]:
	var graded := ShaderMaterial.new()
	graded.shader = GRADE
	return [_shadows[0].material, graded]


## Stage `id` is shown, with this layout.
func show_stage(id: String, layout: Stage) -> void:
	_id = id
	_level = level()
	_mood = block(id) if _level != OFF else {}
	var k: float = VIEW / Fighter.SUB
	_floor = Rect2(layout.floor_left * k, layout.floor_y * k, (layout.floor_right - layout.floor_left) * k, 0.0)
	_flash = {}
	if grade != null:
		var on: bool = _level == FULL and not _mood.is_empty()
		grade.shader = GRADE if on else SHARP
		if on:
			grade.set_shader_parameter("edges", float(_mood.edges))
			grade.set_shader_parameter("front", float(_mood.front))
			grade.set_shader_parameter("haze", Color(String(_mood.haze[0]), float(_mood.haze[1])))
	for s in _shadows:
		s.visible = false
	for n: Node2D in [_beams, _glow]:
		n.queue_redraw()


func _process(_delta: float) -> void:
	if _id != "" and level() != _level:  # the setting, or the PC turned out slow
		_level = level()
		relit.emit()


## A hit's light starts where it landed.
func heard(events: Array[Dictionary], frame: int) -> void:
	_now = frame
	for e in events:
		if String(e.type) == "hit" and int(e.get("damage", 0)) > 0:
			_flash = {at = Vector2(float(e.get("x", 0)), float(e.get("y", 0))) / Fighter.SUB * VIEW, f = int(e.get("f", frame)),
				life = FLASH_FRAMES + mini(int(e.get("hitlag", 0)), 12), strength = clampf(int(e.damage) / 12.0, 0.5, 1.0), colour = GHOST if _bear >= 0 and int(e.get("attacker", -1)) == _bear else WARM}
	_glow.queue_redraw()


## How strong the hit's light is now: three flat steps over its life.
func flash_now() -> float:
	if _flash.is_empty() or _mood.is_empty():
		return 0.0
	var age: float = float(_now - int(_flash.f)) / int(_flash.life)
	return float(_flash.strength) * (0.0 if age < 0.0 or age >= 1.0 else 1.0 if age < 0.5 else 0.6 if age < 0.75 else 0.3)


## The fighter whose ghost bear stands now, -1: none. shortcut: the first of two in a mirror match, each has his own light once the shader takes two.
func _bear_of(sim: Sim) -> int:
	for i in sim.fighters.size():
		var f: Fighter = sim.fighters[i]
		if f.state == Fighter.State.SPECIAL and f.state_frame >= 9 and f._moves.names[f.move] == "nspecial" and i < sim.fighter_names.size() and sim.fighter_names[i] == "celtic_champion":
			return i
	return -1


## After the fighters are placed: each one's shadow under him, and the hit's light on him.
func follow(frames: Array, sim: Sim) -> void:
	var lit: float = flash_now()
	var light := Color(_flash.get("colour", WARM), lit)
	var at: Vector2 = _flash.get("at", Vector2.ZERO)
	_bear = _bear_of(sim)
	if _bear >= 0 and lit <= 0.0 and not _mood.is_empty():  # a hit's light goes before the bear's
		var by: Fighter = sim.fighters[_bear]
		light = Color(GHOST, BEAR_LIT[Effects.bear_step(by.charge)] * (1.0 - clampf((by.state_frame - BEAR_OUT) / 6.0, 0.0, 1.0)))
		at = Vector2(by.x - 14 * by.facing * Fighter.SUB, by.y - 46 * Fighter.SUB) / Fighter.SUB * VIEW
	var cast: Dictionary = _mood.get("cast", {})
	if grade != null and grade.shader == GRADE:  # where the floor line is on the screen now, for the haze and the foreground
		var t: Transform2D = get_global_transform()
		var tall: float = get_viewport_rect().size.y
		grade.set_shader_parameter("line", Vector2((t * Vector2(0.0, _floor.position.y)).y / tall, tall / t.get_scale().y))
	for i in _shadows.size():
		var s: Shade = _shadows[i]
		s.visible = false
		var drawn: FramePlayer = frames[i] if i < frames.size() else null
		if _mood.is_empty() or drawn == null:
			continue
		var m := drawn.body.material as ShaderMaterial
		if m != null:
			m.set_shader_parameter("flash", light)
			m.set_shader_parameter("flash_at", Vector3(at.x - drawn.position.x, at.y - drawn.position.y, FLASH_REACH) if light.a > 0.0 else Vector3.ZERO)
		if _level != FULL or not drawn.visible or i >= sim.fighters.size() or drawn.body.texture == null:
			continue
		var f: Fighter = sim.fighters[i]
		# shortcut: in the air only the main floor takes his shadow; a thin platform's once a lit map has one
		var top: float = sim.stage.surface_y(maxi(f.ground, 0)) / float(Fighter.SUB) * VIEW
		var air: float = 0.0 if f.ground >= 0 else top - drawn.position.y
		if air < 0.0 or air > 150.0:
			continue
		var ends := Vector2(sim.stage.surface_end(maxi(f.ground, 0), -1), sim.stage.surface_end(maxi(f.ground, 0), 1)) / float(Fighter.SUB) * VIEW
		s.position = Vector2(drawn.position.x, top).round()
		s.visible = true
		if s.tex != drawn.body.texture:
			s.tex = drawn.body.texture
			s.queue_redraw()
		var r: Rect2 = drawn.body.region_rect
		var sm := s.material as ShaderMaterial
		sm.set_shader_parameter("ground", r.position - drawn.body.offset)
		sm.set_shader_parameter("region", Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
		sm.set_shader_parameter("zoom", drawn._zoom)
		sm.set_shader_parameter("facing", -1.0 if drawn.scale.x < 0.0 else 1.0)
		sm.set_shader_parameter("lean", float(cast.lean))
		sm.set_shader_parameter("fall", float(cast.fall))
		sm.set_shader_parameter("dark", float(cast.alpha) if f.ground <= 0 else 0.0)  # shortcut: on a thin platform only the oval at his feet, his shape would hang under it
		sm.set_shader_parameter("contact", float(cast.contact))
		sm.set_shader_parameter("colour", Color(String(_mood.shadow)) * 0.4)
		sm.set_shader_parameter("quad", QUAD)
		sm.set_shader_parameter("span", ends - Vector2.ONE * s.position.x)
		sm.set_shader_parameter("air", air)


## The key light's shafts through the haze: soft-edged, fading in from their start and out over the floor.
func _draw_beams() -> void:
	if _mood.is_empty() or _level != FULL:
		return
	var y: float = _floor.position.y
	# the pool of light on the deck, toward the light's side: an oval, full in its middle, out to nothing at its edge
	var pool := Color(String(_mood.key), float(_mood.pool))
	var mid := Vector2(_floor.get_center().x + float(_mood.dir[0]) * 0.2 * _floor.size.x, y + 3.0)
	var reach := Vector2(0.36 * _floor.size.x, 13.0)
	for n in 24:
		var a := Vector2.from_angle(TAU * n / 24.0) * reach
		var b := Vector2.from_angle(TAU * (n + 1) / 24.0) * reach
		_beams.draw_polygon(PackedVector2Array([mid, mid + a * 0.5, mid + b * 0.5]), PackedColorArray([pool, pool, pool]))
		_beams.draw_polygon(PackedVector2Array([mid + a * 0.5, mid + a, mid + b, mid + b * 0.5]), PackedColorArray([pool, Color(pool, 0.0), Color(pool, 0.0), pool]))
	var beams: Dictionary = _mood.get("shafts", {})
	if beams.is_empty():
		return
	var from := Vector2(beams.from[0], beams.from[1])
	var wide: float = float(beams.get("wide", 80))
	var light := Color(String(_mood.key))
	var slopes: Array = beams.slope
	# it fades in from its start and out to the floor line; across, full in its middle half and out to nothing at `wide`
	var rows: Array = [[from.y + 20.0, 0.0], [from.y + 110.0, 1.0], [y - 50.0, 1.0], [y - 2.0, 0.0]]  # shortcut: it ends at the floor line; in the sample the map's own floor covered its last third
	var across: Array = [[-1.0, 0.0], [-0.25, 1.0], [0.25, 1.0], [1.0, 0.0]]
	for i in slopes.size():
		for k in rows.size() - 1:
			for j in across.size() - 1:
				var pts := PackedVector2Array()
				var cols := PackedColorArray()
				for c: Array in [[k, j], [k, j + 1], [k + 1, j + 1], [k + 1, j]]:
					var row: Array = rows[c[0]]
					var col: Array = across[c[1]]
					pts.append(Vector2(from.x + float(slopes[i]) * (float(row[0]) - from.y) + 60.0 * i + wide * float(col[0]), row[0]))
					cols.append(Color(light, float(beams.alpha) * float(row[1]) * float(col[1])))
				_beams.draw_polygon(pts, cols)


## The hit's light on the floor under it: a small warm oval in three flat steps.
func _draw_glow() -> void:
	var lit: float = flash_now()
	var y: float = _floor.position.y
	if lit <= 0.0 or _level != FULL or _flash.at.y > y + 10.0 or _flash.at.y < y - 140.0 \
			or _flash.at.x < _floor.position.x + 44.0 or _flash.at.x > _floor.end.x - 44.0:  # shortcut: it stays whole on the floor, never cut at its end
		return
	_glow.draw_set_transform(Vector2(_flash.at.x, y + 5.0).round(), 0.0, Vector2(1.0, 7.0 / 44.0))
	for r: float in [1.0, 0.775, 0.548]:  # r squared: 1, 0.6, 0.3
		_glow.draw_circle(Vector2.ZERO, 44.0 * r, Color(_flash.colour, 0.045 * lit))


## A fighter's piece of floor with his texture on it: art/shaders/cast_shadow.gdshader finds his shape.
class Shade extends Node2D:
	var tex: Texture2D = null

	func _draw() -> void:
		if tex != null:
			draw_texture_rect(tex, Rect2(-Lighting.QUAD.x / 2.0, -3.0, Lighting.QUAD.x, Lighting.QUAD.y), false)
