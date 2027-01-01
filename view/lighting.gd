class_name Lighting
extends Node2D
## The map's light on the fight, all of it in one place: the fighters' key light (art/shaders/fighter_light.gdshader,
## through of()), their cast shadows, the light's shafts behind them, the haze and the darker foreground and corners
## (in the stage layers' own shader, art/shaders/stage_grade.gdshader),
## and a hit's light on the two fighters and the floor. One block a map: stage.json "mood"; what it leaves out comes
## from BASE. A map without one keeps the light it had. The player's setting: Full, Simple (the fighters' light without
## a look at their outline, the shadows by one read a px, no corners: about the old cost) or Off (the light as it was, and
## those shadows).
## View only: it reads the sim and never writes it.

enum {OFF, SIMPLE, FULL}
const NAMES := ["Off", "Simple", "Full"]
const BASE := {"dir": [0.5, -0.87], "key": "#ffffff", "key_strength": 1.0, "rim_px": 3, "lit": 1.1, "lit_tint": 0.65,
	"ambient": "#808080", "ambient_strength": 0.4, "exposure": 0.75, "shadow": "#202020", "shade": 0.4, "outline": 0.0,
	"cast": {"lean": 0.4, "fall": 0.28, "alpha": 0.5}, "haze": ["#ffffff", 0.0], "edges": 0.4, "front": 0.3, "pool": 0.14,
	"mute": 0.0, "contrast": 0.0, "sink": 0.0, "sky": 0.0}  # the last four: 0 = as update 15 was
## How strong the fighters' light by form is, 0 calm to 1 dramatic: art/shaders/fighter_light.gdshader `drama`.
const DRAMA := 0.6
## What keeps the fight readable (tests/view/test_lighting.gd): [least, most].
const LIMITS := {"exposure": [0.55, 1.0], "shade": [0.0, 0.6], "rim_px": [1, 3], "edges": [0.0, 0.7], "front": [0.0, 0.5], "outline": [0.0, 0.7], "pool": [0.0, 0.4], "sky": [0.0, 0.5], "mute": [0.0, 0.4], "contrast": [0.0, 0.6], "sink": [0.0, 0.35]}
# The screens outside a fight, one mood each: the painting sinks under the fighters and the words, which stay as they are
const SCREENS := {
	"title": {"contrast": 0.4, "sink": 0.12, "edges": 0.55},
	"menu": {"mute": 0.05, "contrast": 0.4, "sink": 0.18, "edges": 0.55},
	"storm": {"mute": 0.05, "contrast": 0.4, "sink": 0.22, "edges": 0.6}}  # behind the plain menu pages, the map select and the versus screen
const VIEW := 2.0  # view px a world px, as main.gd's VIEW_SCALE
const QUAD := Vector2(400, 21)  # a shadow's piece of floor: 3 px over the floor line, 18 under it
const THIN := 7.0  # px of a thin platform's top before him
const LEAN := 1.1  # the most a shadow leans away from a near light: longer ones thinned out into streaks
const DARK := 0.6  # the least a shadow has at his feet: it alone ties him to the ground
const HIGH := 300.0  # px over the floor where his shadow is at its smallest and faintest
const WARM := Color(1.0, 0.72, 0.42)  # a spark's light, whatever the map's
const GHOST := Color(0.6, 0.86, 1.0)  # the light of the blow of the Highlander's ghost bear
const FLASH_REACH := 80.0
const FLASH_FRAMES := 8
const CLOUD := 0.89  # a cloud before the sun takes the map to 95 % at the deepest (`day` in follow()): deeper read as a fault, the whole map going dark every 16 s
const BLEND := 5  # frames a body takes from one light to another
const RISE := 0.26  # of what is missing, each frame
const FALL := 0.11
const BROKEN := [[1.0, 1.0], [0.5, 0.6], [0.8, 1.35], [0.4, 0.8]]  # the shafts of a sun or moon: how strong and how wide each is
const GLOWS := "res://content/attack_lights.json"
const SHARP := preload("res://view/sharp_pixels.gdshader")
const GRADE := preload("res://art/shaders/stage_grade.gdshader")

static var mode := FULL
static var moving := true  # the map's sources light each fighter from where they stand; false: one direction for the whole map, as before (a film shows both)
static var path: String = "" if DisplayServer.get_name() == "headless" or OS.has_feature("movie") else "user://lighting.json"  # "": nothing read or kept; tests point it elsewhere
static var _loaded := false

signal relit  ## the level changed: the fighters need their light anew (main.gd)

var _id := ""
var _mood: Dictionary = {}  # the block shown; {} = none
var _level := -1
var _floor := Rect2()  # the main floor's top line, view px: x and width, y; its height is the face a shadow falls on
var _flash := {}  # {at: view px, f: the frame it came, life, strength}
var _ticks := 0  # frames drawn: the flicker's clock, which goes on in a hit's freeze
var _lights: Array = []  # the map's own sources (stage.json mood "lights"), the main one first: {at: view px, colour, reach, strength, wave, fire, far}
var _seen: Array = []  # each fighter's light as he had it last frame, so it turns and fades and never jumps: {dir, near, lean, key}
var _shown: Array = []  # the light each fighter's body showed last frame (_lit_by)
var _fires := {}  # every light the fighters throw now, each eased by itself: "<fighter>/body" or "<fighter>/shot" -> as _fire. One for all had to go out for the next to rise, or slid between them
var _one := {}  # _fire as it is shown, also while it is too faint to draw (_over)
var _fire := {}  # the strongest light an attack throws now: {at: view px, colour, strength, reach}; {} = none
static var _glows: Dictionary = {}  # content/attack_lights.json, read once
var _now := 0
var _bear := -1  # whose ghost bear stands (_bear_of)
var grade: ShaderMaterial = null  # the stage's layers' material (main.gd): on Full its shader also makes the haze, the darker foreground and corners
var _pool := Node2D.new()  # the main light's pool on the deck, added
var _front := Node2D.new()  # the shafts once more, faint, over the fighters
var _beams := Node2D.new()  # its shafts, added
var wave := {}  # a finishing blow's shockwave (Finisher.wave())
var _glow := Node2D.new()  # a hit's light on the floor, added
var _shadows: Array[Shade] = []
var _buf := SubViewport.new()  # the light picture: every light now, drawn small once a frame; the map's layers read it once (stage_grade.gdshader)
var _lamps := Lamps.new()
static var rays := false  # a trial, off: the light picture is made with rays, so fighters and the deck throw shadows over the map (art/shaders/light_rays.gdshader)
var _occ := SubViewport.new()  # what blocks light, as small as the light picture
var _blocks := Blocks.new()
var _ray := ColorRect.new()
const KEPT := 3.0  # the picture holds a third of each light (art/shaders/stage_grade.gdshader reads it times 3): a strong one clipped to yellow-green
const BUF := Vector2i(240, 135)


## Parts left out for this visit, to measure what each costs (main.gd _for_this_visit): pool (and the shafts), moving (the
## map's sources), living (the map stands still), picture (the light picture), fighters (the light on them), shadows, grade, blood.
static var off := PackedStringArray()
static var only := -1  # this visit's own, from the page's address (main.gd _for_this_visit): never saved, and the player's next choice ends it


static func load_file() -> void:
	if _loaded:
		return
	_loaded = true
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if data is Dictionary and NAMES.has(data.get("mode")):
		mode = NAMES.find(data.mode)


static func set_mode(value: int) -> void:
	_loaded = true
	only = -1
	mode = value
	if path == "":
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"mode": NAMES[mode]}))


## What is shown: the player's own setting (or the page's ?light=) and nothing else. A PC that turns out slow in a fight keeps
## its light: the whole map changing by itself, in and out, was worse than the pace it won. A slow PC's player chooses Simple.
static func level() -> int:
	load_file()
	return mode if only < 0 else only


## Stage `id`'s block, whole; {} for a map that has none yet.
static func block(id: String) -> Dictionary:
	var own: Variant = StageView.info(id).get("mood")
	if not own is Dictionary:
		return {}
	var out: Dictionary = BASE.merged(own, true)
	out.cast = (BASE.cast as Dictionary).merged(own.get("cast", {}), true)
	return _lift(out)


## How much light a map's air and shafts take, 0.25 to 1: a pale day has its light already, a night or a sunset takes all of it.
static func room(m: Dictionary) -> float:
	return clampf(1.45 - 1.9 * Color(String(m.ambient)).get_luminance(), 0.25, 1.0)


## The map's own mood with its source's light added: a brighter pool on the deck from the source's side, the haze in the
## key's colour, longer shadows away from it, the key's colour in the lights and the shade's in the darks. Each a step from
## the map's own values, so every map keeps its character.
static func _lift(m: Dictionary) -> Dictionary:
	m.pool = minf(float(m.pool) + 0.16, float(LIMITS.pool[1]))
	m.shade = minf(float(m.shade) + 0.06, float(LIMITS.shade[1]))
	m.lit = float(m.lit) + 0.08
	m.haze = ["#" + Color(String(m.haze[0])).lerp(Color(String(m.key)), 0.5).to_html(false), float(m.haze[1]) + 0.1 * room(m)]
	m.cast = (m.cast as Dictionary).merged({"alpha": minf(float(m.cast.alpha) + 0.1, 0.85), "fall": float(m.cast.fall) * 1.5,
		"lean": clampf(float(m.cast.lean) * 1.8, -LEAN, LEAN)}, true)
	m.tone = 0.14  # the colour script (art/shaders/stage_grade.gdshader)
	return m


## The light on a fighter's drawing on stage `id`, for FramePlayer.set_light().
static func of(id: String) -> Dictionary:
	var m: Dictionary = block(id)
	if m.is_empty() or level() == OFF or off.has("fighters"):
		return StageView.info(id).get("light", {})
	return key_light(m, level() == FULL)


## The map's light on a fighter, by his form (art/shaders/fighter_light.gdshader, his light map): from the side the cast shadows fall away from.
static func key_light(m: Dictionary, full: bool) -> Dictionary:
	return {"strong": 1.0, "reach": 1.0 if full else 0.0, "ambient": m.ambient, "ambient_strength": m.ambient_strength,
		"exposure": m.exposure, "rim_dir": m.dir, "key": m.key, "key_strength": m.key_strength, "lit": m.lit,
		"lit_tint": m.lit_tint, "shadow_c": m.shadow, "shade": m.shade, "rim_px": int(m.rim_px),
		"drama": DRAMA, "bold": 1.0 if full else 0.0, "outline": m.outline if full else 0.0}


func _init() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_pool.material = add
	_pool.draw.connect(_draw_pool)
	add_child(_pool)
	_beams.material = add
	_beams.draw.connect(_draw_beams)
	add_child(_beams)
	_front.material = add
	_front.z_index = Doll.Z_SPAN * 5
	add_child(_front)
	for i in MatchRules.SEATS:
		var s := Shade.new()
		s.visible = false
		add_child(s)
		_shadows.append(s)
	_glow.material = add
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	_buf.size = BUF
	_buf.transparent_bg = true  # cleared to nothing: no light
	_buf.disable_3d = true
	_buf.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_lamps.material = add
	_buf.add_child(_lamps)
	_occ.size = BUF
	_occ.transparent_bg = true
	_occ.disable_3d = true
	_occ.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_occ.add_child(_blocks)
	add_child(_occ)  # before the light picture: it is drawn first
	var m := ShaderMaterial.new()
	m.shader = load("res://art/shaders/light_rays.gdshader")
	m.set_shader_parameter("occ", _occ.get_texture())
	_ray.material = m
	_ray.size = BUF
	_ray.visible = false
	_buf.add_child(_ray)
	add_child(_buf)


## The materials main.gd draws once at the start, under the loading page, so no shader is built after the map pick or in the fight.
## `meshes`: those it draws as meshes, which a shader is built for once more: the maps' far paintings (StageView.Layer.mesh_of).
func warm(meshes := false) -> Array[Material]:
	var graded := ShaderMaterial.new()
	graded.shader = GRADE
	var all: Array[Material] = []
	if not meshes:
		var loop := ShaderMaterial.new()
		loop.shader = StageView.Layer.PICTURE
		all.assign([_shadows[0].material, graded, loop])
	for of: Array in [[GRADE, false], [SHARP, false], [GRADE, true], [SHARP, true]]:  # the maps' paintings and the loops, both, as a slow PC goes from Full to Simple in the fight
		var living := ShaderMaterial.new()
		living.shader = StageView._alive(of[0], of[1])
		all.append(living)
	return all


## content/attack_lights.json, once, while a map is set up: nothing is read in a fight.
static func load_glows() -> void:
	if _glows.is_empty():
		var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(GLOWS))
		_glows = read if read is Dictionary else {"_note": ""}


## A painted picture's material gets the mood in `values` (a map's block, or a screen's own: the keys of BASE it wants)
## at the level set now: Full the grade, else the picture as it was. `line`: the floor line on the screen (SCREEN_UV) and
## the art px the screen is tall there; left out, the fight sets it each frame (follow). False: shown as it was.
static func dress(material: ShaderMaterial, values: Dictionary, line := Vector2(2.0, 1.0)) -> bool:
	var on: bool = level() == FULL and not values.is_empty() and not off.has("grade")
	material.shader = GRADE if on else SHARP
	if on:
		var haze: Array = values.get("haze", BASE.haze)
		material.set_shader_parameter("edges", clampf(float(values.get("edges", 0.0)), 0.0, LIMITS.edges[1]))
		material.set_shader_parameter("front", clampf(float(values.get("front", 0.0)), 0.0, LIMITS.front[1]))
		material.set_shader_parameter("tone", float(values.get("tone", 0.0)))
		material.set_shader_parameter("bold", 0.45 + 0.55 * room(BASE.merged(values)))
		material.set_shader_parameter("src_c", Color(String(values.get("key", "#ffffff"))))
		material.set_shader_parameter("tone_lo", Color(String(values.get("ambient", "#808080"))))
		material.set_shader_parameter("tone_hi", Color(String(values.get("key", "#ffffff"))))
		material.set_shader_parameter("haze", Color(String(haze[0]), float(haze[1])))
		material.set_shader_parameter("grade", Vector3(float(values.get("mute", 0.0)), float(values.get("contrast", 0.0)), float(values.get("sink", 0.0))))
		material.set_shader_parameter("sky", float(values.get("sky", 0.0)))
		material.set_shader_parameter("glow", Vector4.ZERO)
		material.set_shader_parameter("day", 1.0)
		material.set_shader_parameter("line", line)
	return on


## The sources in a map's block. A sun or moon is far: its light comes from one side for everybody; a fire's or a
## lamp's from where it stands, weaker with the way to it. "wave": [least, most, seconds], how its strength breathes.
## What stands within a light's reach in each map's far painting: [over the floor line, under it], 0 none to 1 all. Over it
## only a wall close behind the deck counts; sky, far buildings and far hills take none. Under it lies the ground at the
## deck's foot or near water, unless the deck stands high over clouds or a valley. A map's mood may name "back" and "under" itself.
const NEAR := {"malbork": [1.0, 1.0], "quay": [0.5, 1.0], "colosseum": [0.3, 1.0], "grove": [0.3, 1.0], "cloudstep": [0.0, 0.0], "hohenwerfen": [0.0, 0.5], "fjord": [0.0, 0.5], "temple": [0.0, 0.67]}


static func back_of(mood: Dictionary, id := "") -> Vector2:
	var near: Array = NEAR.get(id, [0.0, 1.0])
	return Vector2(float(mood.get("back", near[0])), float(mood.get("under", near[1])))


static func sources(mood: Dictionary) -> Array:
	var out: Array = []
	for l: Dictionary in mood.get("lights", []):
		var kind := String(l.get("kind", "sun"))
		out.append({at = Vector2(l.at[0], l.at[1]) * VIEW, colour = Color(String(l.get("colour", mood.key))), reach = float(l.get("reach", 400)) * VIEW,
			strength = clampf(float(l.get("strength", 1.0)), 0.0, 1.0), wave = l.get("wave", []), fire = kind == "fire", far = kind == "sun" or kind == "moon"})
	return out


## How strong source `l` is at frame `ticks`, 0 to 1: a cloud passes the sun on one slow curve, a fire breathes on two
## that never meet in step. No jumps.
static func level_of(l: Dictionary, ticks: int) -> float:
	var w: Array = l.wave
	if w.size() < 3:
		return float(l.strength)
	var t: float = ticks / 60.0 * TAU / maxf(float(w[2]), 0.1)
	var part: float = 0.5 + 0.3 * sin(t) + 0.2 * sin(t * 2.7 + 1.7) if l.fire else 0.5 + 0.5 * cos(t)
	return float(l.strength) * lerpf(maxf(float(w[0]), CLOUD) if l.far else float(w[0]), float(w[1]), part)


## The map's sources as they reach a body at `chest` (view px) on frame `ticks`: {dir: where the light comes from, all of
## them weighed; near: how much reaches him, 0 to 1.2; key: their colours mixed; lean: his shadow's, away from the strongest}.
func light_at(chest: Vector2, ticks: int) -> Dictionary:
	var sum := Vector2.ZERO
	var total := 0.0
	var mixed := Vector3.ZERO
	var most := 0.0
	var wash := 0.0
	var lean: float = float(_mood.cast.lean)
	for l: Dictionary in _lights:
		var to: Vector2 = (l.at as Vector2) - (_floor.get_center() if l.far else chest)
		var part: float = 1.0 if l.far else clampf(1.0 - to.length() / float(l.reach), 0.0, 1.0)
		var w: float = level_of(l, ticks) * part
		if not l.far:
			wash += w
		sum += to.normalized() * w
		total += w
		mixed += Vector3(l.colour.r, l.colour.g, l.colour.b) * w
		if w > most:
			most = w
			lean = float(_mood.cast.lean) if l.far else clampf(-to.x / maxf(45.0 - to.y, 40.0), -LEAN, LEAN)
	var dir: Vector2 = sum.normalized() if total > 0.02 else Vector2(_mood.dir[0], _mood.dir[1])
	dir = Vector2(dir.x, minf(dir.y, -0.2)).normalized()  # never from under him: his face stays readable
	return {dir = dir, near = minf(total, 1.2), key = mixed / maxf(total, 0.001) if total > 0.02 else Vector3(1, 1, 1), lean = lean, wash = minf(wash * 1.4, 1.0)}


## A material for a screen's painting in its mood (SCREENS); null below Full: the painting as it was.
static func picture(screen: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	return m if dress(m, SCREENS.get(screen, {})) else null


## A light on a dressed picture: `at` in SCREEN_UV, `reach` in art px, `wide` the screen's width over its height.
static func glow_on(material: ShaderMaterial, at: Vector2, reach: float, colour: Color, strength: float, wide := 1.7778) -> void:
	material.set_shader_parameter("wide", wide)
	material.set_shader_parameter("glow", Vector4(at.x, at.y, 1.0 / maxf(reach * reach, 1.0), strength))
	material.set_shader_parameter("glow_c", Vector3(colour.r, colour.g, colour.b))


## Stage `id` is shown, with this layout.
func show_stage(id: String, layout: Stage) -> void:
	load_glows()
	_id = id
	_level = level()
	_mood = block(id) if _level != OFF else {}
	var k: float = VIEW / Fighter.SUB
	_floor = Rect2(layout.floor_left * k, layout.floor_y * k, (layout.floor_right - layout.floor_left) * k, 0.0)
	_flash = {}
	_fire = {}
	_one = {}
	_fires = {}
	_shown = []
	_lights = sources(_mood) if _level == FULL and moving and not off.has("moving") else []
	_seen = []
	if grade != null:
		dress(grade, _mood)
	for s in _shadows:
		s.visible = false
		s.tone(id, _level == FULL)
	_breathe()
	_pool.visible = not off.has("pool")
	_beams.visible = _pool.visible
	for n: Node2D in [_pool, _beams, _glow]:
		n.queue_redraw()


func _process(_delta: float) -> void:
	if _id != "" and level() != _level:  # the player changed the setting
		_level = level()
		relit.emit()


## A new fight on the same map: the old one's lights are gone.
func forget() -> void:
	_flash = {}
	_fire = {}
	_one = {}
	_fires = {}
	_shown = []
	_glow.queue_redraw()


## A hit's light starts where it landed.
func heard(events: Array[Dictionary], frame: int) -> void:
	_now = frame
	for e in events:
		if String(e.type) == "hit" and int(e.get("damage", 0)) > 0:
			_flash = {at = Vector2(float(e.get("x", 0)), float(e.get("y", 0))) / Fighter.SUB * VIEW, f = int(e.get("f", frame)),
				life = 2 * (FLASH_FRAMES + mini(int(e.get("hitlag", 0)), 12)), strength = clampf(int(e.damage) / 12.0, 0.5, 1.0), colour = GHOST if _bear >= 0 and int(e.get("attacker", -1)) == _bear else WARM}
	_glow.queue_redraw()


## The strongest light a fighter throws now: {} = none.
func attack_light(frames: Array, sim: Sim) -> Dictionary:
	return _strongest(attack_lights(frames, sim))


static func _strongest(of: Dictionary) -> Dictionary:
	var best := {}
	for l: Dictionary in of.values():
		if float(l.strength) > float(best.get("strength", 0.0)):
			best = l
	return best


## The light each fighter throws now, and each one's shot (content/attack_lights.json): a burning sword, a ghost, a bomb. The strongest
## of each, by "<fighter>/body" or "<fighter>/shot". From the sim's state alone, so every player sees the same.
func attack_lights(frames: Array, sim: Sim) -> Dictionary:
	var out := {}
	if not wave.is_empty() and wave.age < ShockWave.LIFE:  # a finishing blow's: it widens with the front
		var spent: float = wave.age / ShockWave.LIFE
		out.wave = {src = "wave", at = wave.at, colour = wave.light, strength = 0.38 * wave.size * (1.0 - spent * spent), reach = lerpf(70.0, 260.0, 1.0 - exp(-wave.age * ShockWave.PACE)) * wave.size, own = false, flicker = false}
	for i in mini(mini(frames.size(), sim.fighters.size()), sim.fighter_names.size()):
		var f: Fighter = sim.fighters[i]
		var drawn: FramePlayer = frames[i]
		if drawn == null or not drawn.visible:
			continue
		var who: String = sim.who(i)
		var names: PackedStringArray = f._moves.names
		var busy: bool = f.move >= 0 and f.move < names.size() and f.state in [Fighter.State.ATTACK, Fighter.State.AIR_ATTACK, Fighter.State.SPECIAL]
		# what he may be doing that gives light: [the rule's name, its age in frames, where: his own place or his shot's]
		var left: int = MoveFx.alight(i, sim.fighters)
		if left > 0:  # the flames on him (view/burning.gd): on his front, on the floor under him
			out["%d/burns" % i] = {src = "%d/burns" % i, at = drawn.position + Vector2(26.0 * (-1.0 if drawn.scale.x < 0.0 else 1.0), -58.0), colour = Color("ffa040"), strength = 0.8 * Burning.glow(left, sim.frame), reach = 110.0, own = false, flicker = true}
		var doing: Array = [["aura", 99, false]] if Combat.aura(f.percent, f._t) else []
		if busy:
			doing.append([names[f.move], f.state_frame, false])
			if f.ghost == 1:
				doing.append(["ghost", f.state_frame, false])
		if f.shot > 0 and f.shot < names.size() and f.shot_left > 0:
			doing.append(["shot:" + names[f.shot], f.shot_age, true])
		for d: Array in doing:
			var rule: Variant = _glows.get("%s/%s" % [who, d[0]])
			if not rule is Dictionary or int(d[1]) < int(rule.get("from", 0)) or int(d[1]) >= int(rule.get("to", 100000)):
				continue
			var strength := float(rule.get("strength", 1.0))
			var at: Vector2 = Vector2(f.shot_x, f.shot_y) / float(Fighter.SUB) * VIEW if d[2] \
				else drawn.position + MoveFx._spot(rule.at, int(d[1]), -1 if drawn.scale.x < 0.0 else 1) / MoveFx.ART * VIEW
			if rule.get("sword_fire", false):  # the fire's own place and power (view/sword_fire.gd), which also lights the fighters
				var lamp: Array = SwordFire.lamp_of(f)
				strength = float(lamp[1])
				at = (lamp[0] as Vector2) * VIEW
			elif rule.has("held"):
				strength = 0.0
				for step: Array in rule.held:
					if f.charge >= int(step[0]):
						strength = float(step[1])
			var src := "%d/%s" % [i, "shot" if d[2] else "body"]
			if strength > float(out.get(src, {}).get("strength", 0.0)):
				out[src] = {src = src, at = at, colour = Color(String(rule.colour)), strength = strength, reach = float(rule.reach), own = bool(rule.get("sword_fire", false)),
					flicker = bool(rule.get("flicker", false))}
	return out


## The lights the fighters throw, a frame on: each eased by itself (_fires), and the one the floor and the map show (_fire). Apart
## from follow(), which hands them out: three names of its own were declared a second time there.
func _throw(frames: Array, sim: Sim) -> void:
	_ticks += 1
	var throws: bool = _level == FULL and not _mood.is_empty()
	var thrown: Dictionary = attack_lights(frames, sim) if throws else {}
	if not throws:
		_fires = {}
	for src: String in thrown:
		if not _fires.has(src):
			_fires[src] = {}
	for src: String in _fires.keys():  # each rises and dies away by itself, where it is: none goes out for another, none slides to another
		_fires[src] = _eased(_fires[src], thrown.get(src, {}))
		if _fires[src].is_empty():
			_fires.erase(src)
	var top: Dictionary = _strongest(_fires)  # the floor under it, and the map where it has no lights of its own, have room for one
	_one = _over(_one, String(top.get("src", "")), top)  # which goes over to the next as on the bodies: the strongest taken afresh each frame jumped across the map
	_fire = _one if float(_one.strength) >= 0.01 else {}


## The one light fighter `i`'s body shows now, his chest at `chest` (view px): of the hit's and of all the fighters throw, the one that
## reaches him most, strength times how near. Not a fire of a sword (`own`): that lights the bodies itself (view/sword_fire.gd). So a
## strong light far off never takes a near one from him. Where the choice changes it goes over in BLEND frames, place and colour too:
## written straight in, his body blinked while two lights of about one strength took turns.
func _lit_by(i: int, chest: Vector2, lit: float) -> Dictionary:
	var all: Dictionary = _fires.duplicate()
	if lit > 0.0:
		all["hit"] = {at = _flash.at, colour = _flash.get("colour", WARM), strength = lit, reach = FLASH_REACH, own = false}
	var best := {}
	var from := ""
	var most := 0.0
	for src: String in all:
		var l: Dictionary = all[src]
		var away: float = chest.distance_to(l.at) / maxf(float(l.reach), 1.0)
		var reaches: float = 0.0 if l.own else float(l.strength) * (clampf(1.0 - away, 0.0, 1.0) + 0.001 / (1.0 + away))  # the little more: the nearness only chooses between lights. Past every one's reach he still has the likeliest, as before: the edge of it may be on his near arm (the shader fades it by the px)
		if reaches > most:
			most = reaches
			best = l
			from = src
	while _shown.size() <= i:
		_shown.append({})
	_shown[i] = _over(_shown[i], from, best)
	return _shown[i]


## The one light shown where there is room for one, a frame on: `best` (named `from`; {} and "": none) in the place of `had`. A new
## one takes the old one's place, colour, strength and reach over BLEND frames; from no light at all it is there at once, as a hit's is.
static func _over(had: Dictionary, from: String, best: Dictionary) -> Dictionary:
	if had.is_empty():
		had = {src = "", at = best.get("at", Vector2.ZERO), colour = WARM, strength = 0.0, reach = FLASH_REACH, left = 0}
	var now := {src = from, at = best.get("at", had.at), colour = best.get("colour", had.colour), strength = float(best.get("strength", 0.0)), reach = float(best.get("reach", had.reach)),
		left = maxi(int(had.left) - 1, 0) if had.src == from else (BLEND if float(had.strength) >= 0.05 else 0)}
	if int(now.left) > 0:
		var k: float = 1.0 / int(now.left)
		now.at = (had.at as Vector2).lerp(now.at, k)
		now.colour = (had.colour as Color).lerp(now.colour, k)
		now.strength = lerpf(float(had.strength), float(now.strength), k)
		now.reach = lerpf(float(had.reach), float(now.reach), k)
	return now


## The light shown, a frame nearer to the one wanted: it rises in about 8 frames and dies away in about 25, slower toward its
## end, also after its move is over or was cut off; a new light takes the old one's place and colour over a few frames.
func _eased(have: Dictionary, want: Dictionary) -> Dictionary:
	var base: float = float(have.get("base", 0.0))
	var goal: float = float(want.get("strength", 0.0))
	base += (goal - base) * (RISE if goal > base else FALL)
	if base < 0.01 and goal <= 0.0:
		return {}
	if have.is_empty():
		have = want.duplicate()
	elif not want.is_empty():
		have.at = (have.at as Vector2).lerp(want.at, 0.3)
		have.colour = (have.colour as Color).lerp(want.colour, 0.2)
		have.reach = lerpf(float(have.reach), float(want.reach), 0.2)
		have.own = want.own
		have.flicker = want.flicker
	have.base = base
	have.strength = base * (1.0 - 0.07 * (0.5 + 0.5 * sin(_ticks * 0.31) * sin(_ticks * 0.113))) if have.flicker else base  # a fire breathes: no jumps
	return have


## How strong the hit's light is now: there at once, then dying away, slower toward its end.
func flash_now() -> float:
	if _flash.is_empty() or _mood.is_empty():
		return 0.0
	var age: float = float(_now - int(_flash.f)) / int(_flash.life)
	return float(_flash.strength) * (0.0 if age < 0.0 or age >= 1.0 else (1.0 - age) * (1.0 - age))


## The fighter whose ghost bear stands now, -1: none. shortcut: the first of two in a mirror match, the other one's blow is warm.
func _bear_of(sim: Sim) -> int:
	for i in sim.fighters.size():
		var f: Fighter = sim.fighters[i]
		if f.state == Fighter.State.SPECIAL and f.state_frame >= 9 and f._moves.names[f.move] == "nspecial" and sim.who(i) == "celtic_champion":
			return i
	return -1


## After the fighters are placed: each one's shadow under him, and the hit's light on him.
func follow(frames: Array, sim: Sim) -> void:
	var lit: float = flash_now()
	_bear = _bear_of(sim)
	var was: bool = not _fire.is_empty()
	_throw(frames, sim)
	if was or not _fire.is_empty():
		_glow.queue_redraw()
	if grade != null and grade.shader == GRADE:  # where the floor line is on the screen now, for the haze and the foreground
		var t: Transform2D = get_global_transform()
		var view: Vector2 = get_viewport_rect().size
		grade.set_shader_parameter("line", Vector2((t * Vector2(0.0, _floor.position.y)).y / view.y, view.y / t.get_scale().y))
		grade.set_shader_parameter("wide", view.x / view.y)
		for far: bool in [true, false] if not _lights.is_empty() else []:  # the first sun or moon dims the whole map behind a cloud, the first fire lights the painting round it
			for l: Dictionary in _lights:
				if l.far == far:
					var now: float = level_of(l, sim.frame)
					if far:
						grade.set_shader_parameter("day", 0.55 + 0.45 * now / maxf(float(l.strength), 0.01))
					break
		if not _lights.is_empty():
			grade.set_shader_parameter("src", t * (_lights[0].at as Vector2) / view)
			_breathe()
		if rays and _level == FULL:  # what blocks light now: every fighter's drawing and the deck, where the screen shows them
			var k2: Vector2 = Vector2(BUF) / view
			var by: Transform2D = Transform2D(0.0, k2, 0.0, Vector2.ZERO) * t
			_blocks.pieces = []  # shortcut: the deck blocks nothing, its own top would lie in its shadow; its side and foot when the look is kept
			for drawn: FramePlayer in frames:
				if drawn != null and drawn.visible and drawn.body.texture != null:
					var r: Rect2 = drawn.body.region_rect
					var own := Rect2(drawn.body.offset * drawn._zoom, r.size * drawn._zoom)
					if drawn.scale.x < 0.0:  # mirrored with him
						own = Rect2(-own.end.x, own.position.y, own.size.x, own.size.y)
					var on := by * Rect2(drawn.position + own.position, own.size)
					_blocks.pieces.append([drawn.body.texture, r, Rect2(on.end.x, on.position.y, -on.size.x, on.size.y) if drawn.scale.x < 0.0 else on])
			_blocks.queue_redraw()
		if off.has("picture"):
			grade.set_shader_parameter("any_light", 0.0)
		else:
			_picture(t, view, lit, sim.frame)
		if _fire.is_empty() or not _lights.is_empty():  # with the map's own lights the attack's is in the picture
			grade.set_shader_parameter("glow", Vector4.ZERO)
		else:
			var on: Vector2 = t * (_fire.at as Vector2) / view
			grade.set_shader_parameter("glow", Vector4(on.x, on.y, 1.0 / (float(_fire.reach) * float(_fire.reach) * 4.0), 0.55 * float(_fire.strength)))
			grade.set_shader_parameter("glow_c", Vector3(_fire.colour.r, _fire.colour.g, _fire.colour.b))
	for i in _shadows.size():
		var s: Shade = _shadows[i]
		s.visible = false
		var drawn: FramePlayer = frames[i] if i < frames.size() else null
		if drawn == null:
			continue
		var m: ShaderMaterial = null if off.has("fighters") else drawn.body.material as ShaderMaterial
		var mine: Dictionary = _lit_by(i, drawn.position + Vector2(0.0, -45.0), lit)  # one light a fighter: the one that reaches him most
		if m != null and not _mood.is_empty():
			m.set_shader_parameter("flash", Color(mine.colour, float(mine.strength)))
			m.set_shader_parameter("flash_at", Vector3(mine.at.x - drawn.position.x, mine.at.y - drawn.position.y, float(mine.reach)) if float(mine.strength) > 0.0 else Vector3.ZERO)
		var lean := NAN
		if m != null and not _lights.is_empty():  # the map's sources on him: from their side, as strong as they reach him now
			var want: Dictionary = light_at(drawn.position + Vector2(0.0, -45.0), sim.frame)
			if float(mine.strength) > 0.0:  # the light on him pushes his shadow away from it too
				var by: Vector2 = (mine.at as Vector2) - drawn.position
				var pull: float = float(mine.strength) * clampf(1.0 - by.length() / (float(mine.reach) * 2.0), 0.0, 1.0)
				want.lean = lerpf(want.lean, clampf(-by.x / 40.0, -LEAN, LEAN), 0.7 * pull)
			while _seen.size() <= i:
				_seen.append({})
			var have: Dictionary = _seen[i]
			if not have.is_empty() and drawn.visible:
				want = {dir = (have.dir as Vector2).lerp(want.dir, 0.2).normalized(), near = lerpf(have.near, want.near, 0.2),
					key = (have.key as Vector3).lerp(want.key, 0.2), lean = lerpf(have.lean, want.lean, 0.2), wash = lerpf(have.wash, want.wash, 0.2)}
			_seen[i] = want
			m.set_shader_parameter("rim_dir", want.dir)
			m.set_shader_parameter("key_near", maxf(want.near, 0.7))  # his form stays, also far from every light
			m.set_shader_parameter("key", want.key)
			m.set_shader_parameter("key_wash", want.wash)
			m.set_shader_parameter("exposure", clampf(float(_mood.exposure) * (0.85 + 0.3 * minf(want.near, 1.0)), 0.55, 1.0))  # dimmer far from every light, never unreadable
			lean = want.lean
		if not drawn.visible or i >= sim.fighters.size() or drawn.body.texture == null or off.has("shadows"):
			continue
		var f: Fighter = sim.fighters[i]
		# what lies under him: the floor or platform he stands on, else the first one below; none past the ledge
		var at := Vector2i(drawn.position / VIEW * Fighter.SUB)
		var on: int = f.ground if f.ground >= 0 else sim.stage.landing(at.x, mini(f.y, at.y), sim.stage.blast_bottom)
		if on < 0:
			continue
		var k: float = VIEW / Fighter.SUB
		var top: float = sim.stage.surface_y(on) * k
		s.position = Vector2(drawn.position.x, top).round()
		s.visible = true
		s.show_of(drawn.body.texture, drawn.body.region_rect, drawn.body.offset, drawn._zoom, drawn.scale.x < 0.0, drawn.position.y - top)
		var sm := s.material as ShaderMaterial
		if not is_nan(lean):  # away from the strongest light on him, and fainter where little of it reaches
			sm.set_shader_parameter("lean", lean)
			sm.set_shader_parameter("dark", float(sm.get_shader_parameter("dark")) * (0.45 + 0.55 * minf(float(_seen[i].near), 1.0)))
		sm.set_shader_parameter("deep", THIN if on > 0 else QUAD.y - 3.0)
		sm.set_shader_parameter("span", Vector2(sim.stage.surface_end(on, -1), sim.stage.surface_end(on, 1)) * k - Vector2.ONE * s.position.x)


## The light picture for this frame: the map's fires and lamps, an attack's light and a hit's, each a soft pool of its colour
## times its strength, where it is on the screen. Nothing to draw: the picture is not drawn at all.
func _picture(t: Transform2D, view: Vector2, lit: float, ticks: int) -> void:
	var spots: Array = []
	var k: Vector2 = Vector2(BUF) / view
	var wide: float = t.get_scale().x * k.x
	for l: Dictionary in _lights:
		if not l.far:
			spots.append([t * (l.at as Vector2) * k, float(l.reach) * 0.7 * wide, (l.colour as Color) * (0.6 * level_of(l, ticks))])
			spots.append([t * (l.at as Vector2) * k, maxf(float(l.reach) * 0.25, 44.0) * wide, (l.colour as Color) * (0.9 * level_of(l, ticks))])  # and its glow close round it: a torch, a fire, a window
	if not _lights.is_empty():
		for fire: Dictionary in _fires.values():
			var burn: float = float(fire.strength) * (0.9 + 0.1 * sin(ticks * 0.7) * sin(ticks * 0.23))  # the flame's own slight flicker, as on the bodies (view/sword_fire.gd)
			spots.append([t * (fire.at as Vector2) * k, 170.0 * wide, (fire.colour as Color) * (2.7 * burn)])  # a pool round the blade, seen at once
			spots.append([t * (fire.at as Vector2) * k, float(fire.reach) * 3.5 * wide, (fire.colour as Color) * (0.7 * burn)])  # and a faint breath of it over the room, down to the grass before the deck
		if lit > 0.0:
			spots.append([t * (_flash.at as Vector2) * k, FLASH_REACH * 2.0 * wide, (_flash.get("colour", WARM) as Color) * (1.0 * lit)])
	grade.set_shader_parameter("lights", _buf.get_texture())
	grade.set_shader_parameter("any_light", 0.0 if spots.is_empty() else 1.0)
	var lit_part := Rect2()
	for s: Array in spots:
		var pool := Rect2(s[0], Vector2.ZERO).grow(float(s[1]) + 1.0)  # 1 px more: the picture is read smoothly
		lit_part = lit_part.merge(pool) if lit_part.has_area() else pool
	grade.set_shader_parameter("lit", Vector4(lit_part.position.x / BUF.x, lit_part.position.y / BUF.y, lit_part.end.x / BUF.x, lit_part.end.y / BUF.y))
	var near: Vector2 = back_of(_mood, _id) if moving else Vector2.ONE
	grade.set_shader_parameter("back", near.x)
	grade.set_shader_parameter("under", near.y)
	grade.set_shader_parameter("shadows", 0.0)
	_ray.visible = rays and _level == FULL
	_lamps.visible = not _ray.visible
	if _ray.visible:  # the same lights, each along its rays: the first 8
		var at := PackedVector4Array()
		var colours := PackedColorArray()
		for n in 8:
			var spot: Array = spots[n] if n < spots.size() else [Vector2.ZERO, 1.0, Color.BLACK]
			at.append(Vector4(spot[0].x / BUF.x, spot[0].y / BUF.y, float(spot[1]) / BUF.y, 0.0))
			colours.append(spot[2])
		var rm := _ray.material as ShaderMaterial
		rm.set_shader_parameter("count", mini(spots.size(), 8))
		rm.set_shader_parameter("at", at)
		rm.set_shader_parameter("colour", colours)
		rm.set_shader_parameter("wide", view.x / view.y)
		var far: Dictionary = _lights[0] if not _lights.is_empty() and _lights[0].far else {}
		var high: Vector2 = t * (far.at as Vector2) / view if not far.is_empty() else Vector2(2.0, 2.0)
		rm.set_shader_parameter("sun", Vector4(high.x, high.y, 0.0 if far.is_empty() else 0.12 * level_of(far, ticks), 0.0))
		rm.set_shader_parameter("sun_c", far.colour if not far.is_empty() else Color.WHITE)
		grade.set_shader_parameter("any_light", 1.0)
		grade.set_shader_parameter("shadows", 0.4)
		grade.set_shader_parameter("lit", Vector4(0.0, 0.0, 1.0, 1.0))
		grade.set_shader_parameter("back", maxf(near.x, 0.6))  # the wall behind takes the shadows
		_occ.render_target_update_mode = SubViewport.UPDATE_ONCE
		_buf.render_target_update_mode = SubViewport.UPDATE_ONCE
		return
	if spots.is_empty() and _lamps.spots.is_empty():
		return
	_lamps.spots = spots
	_lamps.queue_redraw()
	_buf.render_target_update_mode = SubViewport.UPDATE_ONCE


## The pool on the deck is as bright as the main source is now.
func _breathe() -> void:
	_pool.self_modulate.a = 1.0 if _lights.is_empty() else level_of(_lights[0], Engine.get_physics_frames()) / maxf(float(_lights[0].strength), 0.01)


## The pool, drawn once as the map is shown.
func _draw_pool() -> void:
	if _mood.is_empty() or _level != FULL:
		return
	# the pool of light on the deck, toward the light's side: an oval, full in its middle, out to nothing at its edge
	var pool := Color(String(_mood.key), float(_mood.pool))
	var mid := Vector2(_floor.get_center().x + float(_mood.dir[0]) * 0.2 * _floor.size.x, _floor.position.y + 3.0)
	if not _lights.is_empty() and not _lights[0].far:  # under a fire
		mid.x = clampf(_lights[0].at.x, _floor.position.x + 0.2 * _floor.size.x, _floor.end.x - 0.2 * _floor.size.x)
	var reach := Vector2(0.36 * _floor.size.x, 13.0)
	var pieces: Array = []
	for n in 24:
		var a := Vector2.from_angle(TAU * n / 24.0) * reach
		var b := Vector2.from_angle(TAU * (n + 1) / 24.0) * reach
		pieces.append([PackedVector2Array([mid, mid + a * 0.5, mid + b * 0.5]), PackedColorArray([pool, pool, pool])])
		pieces.append([PackedVector2Array([mid + a * 0.5, mid + a, mid + b, mid + b * 0.5]), PackedColorArray([pool, Color(pool, 0.0), Color(pool, 0.0), pool])])
	_lay(_pool, pieces)


## The key light's shafts through the haze: soft-edged, fading in from their start and out over the floor.
func _draw_beams() -> void:
	var beams: Dictionary = _mood.get("shafts", {})
	RenderingServer.canvas_item_clear(_front.get_canvas_item())
	var own: bool = beams.is_empty() and not _lights.is_empty() and _lights[0].far and _floor.position.y - _lights[0].at.y > 230.0
	if own:  # a sun or moon high over the deck: four shafts from it down to the deck, none alike, as through broken cloud
		var at: Vector2 = _lights[0].at
		beams = {"from": [at.x, at.y], "wide": 60, "alpha": 0.085 * room(_mood) * float(_mood.get("beam", 1.0)), "slope": []}
		for n in BROKEN.size():
			beams.slope.append((_floor.position.x + _floor.size.x * (0.22 + 0.19 * n) - 60.0 * n - at.x) / (_floor.position.y - at.y))
	if beams.is_empty() or _level != FULL:
		return
	var y: float = _floor.position.y
	var pieces: Array = []
	var from := Vector2(beams.from[0], beams.from[1])
	var wide: float = float(beams.get("wide", 80))
	var light := Color(String(_mood.key))
	var slopes: Array = beams.slope
	# it fades in from its start and out to the floor line; across, full in its middle half and out to nothing at `wide`
	var rows: Array = [[from.y + 20.0, 0.0], [from.y + 110.0, 1.0], [y - 50.0, 1.0], [y - 2.0, 0.0]]
	if own:  # thinner where it passes the clouds, full over the fight
		rows = [[from.y + 20.0, 0.0], [from.y + 90.0, 0.55], [lerpf(from.y, y, 0.5), 0.35], [y - 90.0, 1.0], [y - 40.0, 0.8], [y - 2.0, 0.0]]  # shortcut: it ends at the floor line; in the sample the map's own floor covered its last third
	var across: Array = [[-1.0, 0.0], [-0.25, 1.0], [0.25, 1.0], [1.0, 0.0]]
	for i in slopes.size():
		for k in rows.size() - 1:
			for j in across.size() - 1:
				var pts := PackedVector2Array()
				var cols := PackedColorArray()
				for c: Array in [[k, j], [k, j + 1], [k + 1, j + 1], [k + 1, j]]:
					var row: Array = rows[c[0]]
					var col: Array = across[c[1]]
					var part: Array = BROKEN[i] if own else [1.0, 1.0]
					pts.append(Vector2(from.x + float(slopes[i]) * (float(row[0]) - from.y) + 60.0 * i + wide * float(part[1]) * float(col[0]), row[0]))
					cols.append(Color(light, float(beams.alpha) * float(part[0]) * float(row[1]) * float(col[1])))
				pieces.append([pts, cols])
	_lay(_beams, pieces)
	if own:  # and a breath of them over the fighters
		var faint: Array = []
		for piece: Array in pieces:
			var cols := PackedColorArray()
			for c: Color in piece[1]:
				cols.append(Color(c, c.a * 0.3))
			faint.append([piece[0], cols])
		_lay(_front, faint)


## Many polygons ([points, colours]) as one drawing, cut into the triangles draw_polygon() cuts them into.
static func _lay(on: Node2D, pieces: Array) -> void:
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var corners := PackedInt32Array()
	for piece: Array in pieces:
		for n in Geometry2D.triangulate_polygon(piece[0]):
			corners.append(points.size() + n)
		points.append_array(piece[0])
		colours.append_array(piece[1])
	if not corners.is_empty():
		RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), corners, points, colours)


## The hit's light on the floor under it: a small warm oval in three flat steps.
func _draw_glow() -> void:
	var lit: float = flash_now()
	var y: float = _floor.position.y
	if not _fire.is_empty() and _lights.is_empty() and _level == FULL and _fire.at.x > _floor.position.x and _fire.at.x < _floor.end.x and _fire.at.y > y - 220.0:
		var half: float = float(_fire.reach) * 0.8  # the attack's light on the floor under it
		_glow.draw_set_transform(Vector2(_fire.at.x, y + 4.0).round(), 0.0, Vector2(1.0, 11.0 / half))
		for r: float in [1.0, 0.775, 0.548]:
			_glow.draw_circle(Vector2.ZERO, half * r, Color(_fire.colour, 0.07 * float(_fire.strength)))
	if lit <= 0.0 or _level != FULL or _flash.at.y > y + 10.0 or _flash.at.y < y - 140.0 \
			or _flash.at.x < _floor.position.x + 44.0 or _flash.at.x > _floor.end.x - 44.0:  # shortcut: it stays whole on the floor, never cut at its end
		return
	_glow.draw_set_transform(Vector2(_flash.at.x, y + 5.0).round(), 0.0, Vector2(1.0, 7.0 / 44.0))
	for r: float in [1.0, 0.775, 0.548]:  # r squared: 1, 0.6, 0.3
		_glow.draw_circle(Vector2.ZERO, 44.0 * r, Color(_flash.colour, 0.045 * lit))


## A fighter's piece of floor with his texture on it: art/shaders/cast_shadow.gdshader finds his shape.
## What the light picture is drawn from: [where, how far, colour times strength] each, added up.
class Lamps extends Node2D:
	static var _pool: GradientTexture2D = null
	var spots: Array = []

	func _draw() -> void:
		if _pool == null:  # bright at its heart, falling off fast, to nothing at its rim: no edge to see
			var g := Gradient.new()
			g.offsets = PackedFloat32Array([0.0, 0.2, 0.45, 0.75, 1.0])
			g.colors = PackedColorArray([Color.WHITE, Color(0.62, 0.62, 0.62), Color(0.28, 0.28, 0.28), Color(0.07, 0.07, 0.07), Color.BLACK])
			_pool = GradientTexture2D.new()
			_pool.gradient = g
			_pool.fill = GradientTexture2D.FILL_RADIAL
			_pool.fill_from = Vector2(0.5, 0.5)
			_pool.fill_to = Vector2(1.0, 0.5)
			_pool.width = 64
			_pool.height = 64
		for s: Array in spots:
			var r: float = s[1]
			draw_texture_rect(_pool, Rect2((s[0] as Vector2) - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(s[2].r / Lighting.KEPT, s[2].g / Lighting.KEPT, s[2].b / Lighting.KEPT, 1.0))


## What blocks light, for the rays: [texture or null for a plain block, its part, where] each.
class Blocks extends Node2D:
	var pieces: Array = []

	func _draw() -> void:
		for p: Array in pieces:
			if p[0] == null:
				draw_rect(p[2], Color.WHITE)
			else:
				draw_texture_rect_region(p[0], p[2], p[1])


class Shade extends Node2D:
	var tex: Texture2D = null
	var lean := 0.0
	var _dark := 0.0
	var _of: FramePlayer = null

	func _init() -> void:
		var m := ShaderMaterial.new()
		m.shader = preload("res://art/shaders/cast_shadow.gdshader")
		m.set_shader_parameter("quad", Lighting.QUAD)
		material = m

	## As the light of stage `id` throws it.
	func tone(id: String, fine: bool) -> void:
		var mood: Dictionary = Lighting.block(id)
		if mood.is_empty():
			mood = Lighting.BASE
		lean = float(mood.cast.lean)
		_dark = maxf(float(mood.cast.alpha), Lighting.DARK)
		var m := material as ShaderMaterial
		m.set_shader_parameter("lean", lean)
		m.set_shader_parameter("fall", float(mood.cast.fall))
		m.set_shader_parameter("colour", Color(String(mood.shadow)) * 0.4)
		m.set_shader_parameter("fine", fine)

	## The shadow of drawing `r` of `t`, whose ground point is `low` px under the floor line. Below 0 he is in the air: it is
	## smaller and fainter. Above 0 he is stuck in the floor: only what is over it throws one.
	func show_of(t: Texture2D, r: Rect2, offset: Vector2, zoom: float, left: bool, low := 0.0) -> void:
		if tex != t:
			tex = t
			queue_redraw()
		var high: float = clampf(-low / Lighting.HIGH, 0.0, 1.0)
		var m := material as ShaderMaterial
		m.set_shader_parameter("ground", r.position - offset - Vector2(0.0, maxf(low, 0.0) / zoom))
		m.set_shader_parameter("region", Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
		m.set_shader_parameter("zoom", zoom)
		m.set_shader_parameter("facing", -1.0 if left else 1.0)
		m.set_shader_parameter("planted", low > -0.5)
		m.set_shader_parameter("size", lerpf(1.0, 0.5, high))
		m.set_shader_parameter("dark", _dark * lerpf(1.0, 0.35, high))

	## Under `f`, who stands on a screen outside a fight in the light of stage `id`; it goes with him.
	static func under(f: FramePlayer, id: String) -> void:
		var s := Shade.new()
		s.tone(id, Lighting.level() == Lighting.FULL)
		s._of = f
		s.show_behind_parent = true
		f.add_child(s)

	func _process(_delta: float) -> void:
		if _of == null or _of.body.texture == null:
			return
		show_of(_of.body.texture, _of.body.region_rect, _of.body.offset, _of._zoom, false)
		(material as ShaderMaterial).set_shader_parameter("lean", lean * signf(_of.scale.x))  # it is mirrored with him, the light is not

	func _draw() -> void:
		if tex != null:
			draw_texture_rect(tex, Rect2(-Lighting.QUAD.x / 2.0, -3.0, Lighting.QUAD.x, Lighting.QUAD.y), false)
