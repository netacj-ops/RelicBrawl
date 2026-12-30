class_name StageView
extends Node2D
## A stage's art (MVP §11): art/stages/<id>/stage.json in `fable-refine`'s format (its `_note`), its layers in order, in
## view px, behind the fighters and the effects. A layer with `scroll` or `scroll_y` moves that many px a game frame and
## wraps; `alpha` fades it (the weather: QA style #14); `pulse` sets its alpha; `blend` "add" adds its light; `trial` true draws it only with
## TRIAL_LOOKS on, false only with it off (layers()); `platforms` true draws it only with the stage's platforms on, false only with them off; `parallax` is its share of the camera's move and zoom
## (look()). `follow`: k draws it moved with thin platform k (the moving one: Stage.MOVING); `frames`: {"cells": n,
## "ticks": t} shows cell (game frame / t) % n of a strip of n equal cells side by side, so a pause stops it; "back": true plays it there and back. `gust`: {"px", "period"} lets its scroll run ahead and fall back, as wind does.
## The gusts (gust()), one wind for the whole map: `wind`: {"push", "alpha"} adds that many px a frame and that much alpha at a
## gust's height; a strip's "hurry" plays it that much faster then, its "gust": k plays it once, k frames into each gust,
## and "phase" starts it that many cells on; `filled` lists the parts of a thin picture that are not empty
## (tools/art/stages/filled.py), so only those are drawn; `wrap` is how far a small moving picture goes before it comes round.
## Living maps (the owner, 2026-12-29: "the grass needs to blow high detailed in the wind ... waves that swash ... the clouds need
## to move ... multi-layered VFX"), in a fight only (`living`): "way": -1 in the map's file turns its wind to the left. A gust
## travels over the map (blow()), and all of this goes by it:
## `alive`, on far.png: {"mask": file, "light": [least, most, period], "sky": file, "clouds": {"file", "at": [x, y], "drift"}}: its light swells and
##   its clouds pass (over "sky", the same painting without them, shown instead of it) inside its own draw (view/living.gdshaderinc) where the mask (tools/art/stages/moves.py) says so, `at` in far.png's px, `drift` px a frame.
## `loop`: a closed loop of whole pictures of a part of the painting, in full light only (tools/art/stages/loops.py makes it): {"cell": [w, h],
##   "count": n, "ticks": game frames a picture stays, "palette": file}; `file` is the first sheet, "<name>_0.png", the next is "_1".
## `bits`: many small drawings of one strip (`frames`), each on its own way, from the frame alone: {"count": n, "area": [x, y, w, h]}
##   strews them, "spots": [[x, y], ...] puts them (its "foot", px of the cell from the left, else the middle, and the cell's lower edge, "under" px deeper, are there). "does": "fly" drifts at "speed": [x, y] px a frame,
##   a gust adds "push" and they flutter by "flutter": [px, period]; "bend" is a tuft of 8 cells, 1 at rest, 5 bent furthest, 6 to 8 on its way back: it sways by itself, leans in the wind there (bend_of()) and shakes when someone lands or dashes by; "loop" plays;
##   "once" plays, drifting at "speed", and starts again elsewhere after up to "rest" frames; "plunge" plays where a fighter falls through the row "row".
##   "flip" mirrors, "sizes": [least, most].
## "full": true is left out below full Lighting and with reduced motion; not for a layer that blinks by itself ("wind" "alpha", a strip's "gust").
## The fight's layout is core/stage.gd's for the id (Sim.new takes it), which each `geometry` must equal
## (tests/view/test_stages.gd).

const IDS: PackedStringArray = ["colosseum", "fjord", "temple", "castle", "pyramid", "causeway", "swamp",
	"montsaintmichel", "hotgates", "citadel", "cloudstep", "oldstones", "steppe", "quay",
	"harlech", "hohenwerfen", "malbork", "grove", "fleet"]  # the stage select's order: the Tempest's maps first, then the original, then the maps of tools/art/stages/build_maps6.py
const DIR := "res://art/stages/%s/"
const SCREEN := Vector2(960, 540)
const SHAKE_PAD := 16.0  # art px the screen shake moves the widest view at most: a layer's screen-wide edges reach this far past
## A map whose "wide" reaches FightCamera.FRAME is painted to the edge of the widest view. Until the others are, their
## pictures end at SCREEN and the view at UNPAINTED: the picture's
## outer bands are stretched to its edge, SIDE_BAND px at each side, clear of every deck, and a band of open sky, by map
## where the usual one would pull a moon or a sun long. No new art, no mirrored cloud.
const UNPAINTED := Rect2(-24, -27, 528, 297)  # world px
const SIDE_BAND := 140.0
const SKY_BAND := Vector2(0, 130)
const SKY_BANDS := {}
## The swarm's trial looks (tools/art/stages/stage_touches.py): haze behind the causeway's fighters, softer petals on the
## castle, drifting dust on the colosseum and blown snow on the fjord. Off until the owner has seen the before and after.
const TRIAL_LOOKS := false
const GUST_FIRST := 120  # game frames before the first gust, from one to the next, and how long one blows
const GUST_EVERY := 600
const GUST_LONG := 330
const GUST_FORCE: Array[float] = [1.0, 0.6, 0.85]  # one after the other, so they are not all the same

const ROLL := 8.0  # art px a frame a gust travels
const BLOWS := 33  # places the wind is known at, BLOW_STEP art px apart from BLOW_FROM on
const BLOW_STEP := 48.0
const BLOW_FROM := -288.0
const STIR := 80  # frames the grass takes to calm after someone lands or dashes by it
const STIR_FAR := 180.0  # art px it is felt
const BEAT := 5  # game frames a picture stays, for all that sways: 12 a second
const PASSED: PackedStringArray = ["edges", "front", "haze", "sky", "grade", "glow", "glow_c", "wide", "line", "lights", "day", "back", "under"]  # the map's mood, handed on to a living layer's own material

var living := false  # the fight's, set by main.gd: the menus' maps stand still
var _way := 1.0
var _stirs: Array[Vector3] = []  # x art px, the frame, how much: who has just landed or dashed off
var _falls: Array[Vector4] = []  # x, the rows it fell from and to (art px), the frame: a body on its way down
var _under := {}  # fighter -> his feet's row last time, art px

## The view's own copy of the layout, for the layers that follow a platform: never the sim's, which only the sim
## moves. Its `hazards` is set as the sim's stage's is.
var stage := Stage.new()
var platforms := true  # false: the stage is its main deck alone, and so are its pictures (show_stage)
var _rest := PackedInt32Array()  # each thin platform's left end as built, sub-pixels


static var _infos: Dictionary = {}


## Stage `id`'s stage.json, or {} if it cannot be read.
static func info(id: String) -> Dictionary:
	if not _infos.has(id):  # read once: a knockout asks three times
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR % id + "stage.json"))
		_infos[id] = v if v is Dictionary else {}
	return _infos[id]


## Stage `id`'s layers as drawn: one with "trial" only when the trial looks are on (true) or off (false), "platforms" the same.
static func layers(id: String, trial: bool = TRIAL_LOOKS, thin := true) -> Array:
	var all: Array = info(id).get("layers", [])
	return all.filter(func(l: Dictionary) -> bool: return bool(l.get("trial", trial)) == trial and bool(l.get("platforms", thin)) == thin)


## World px stage `id`'s camera may show: UNPAINTED, or its art's "wide" where that is more (art px, 2 a world px).
static func span(id: String) -> Rect2:
	var wide: Dictionary = info(id).get("wide", {})
	var each: float = maxf(float(wide.get("art_px_each_side", 0)) / 2.0, -UNPAINTED.position.x)
	var up: float = maxf(float(wide.get("art_px_top", 0)) / 2.0, -UNPAINTED.position.y)
	return Rect2(Vector2.ZERO, SCREEN / 2.0).grow_individual(each, up, each, float(wide.get("art_px_bottom", 0)) / 2.0)


## Art px stage `id`'s pictures reach at most: SCREEN, and what its "wide" adds.
static func painted(id: String) -> Rect2:
	var wide: Dictionary = info(id).get("wide", {})
	var each: float = wide.get("art_px_each_side", 0)
	return Rect2(Vector2.ZERO, SCREEN).grow_individual(each, wide.get("art_px_top", 0), each, wide.get("art_px_bottom", 0))


## How stage `id`'s still layers are stretched to the widest view: [across, down], each a list of (art px, where it is
## drawn). Between two the picture is stretched evenly, outside them it moves with the nearest.
static func stretch(id: String) -> Array[PackedVector2Array]:
	var wide: Dictionary = info(id).get("wide", {})
	var side: float = maxf(-UNPAINTED.position.x * 2.0 - float(wide.get("art_px_each_side", 0)), 0.0)
	var up: float = maxf(-UNPAINTED.position.y * 2.0 - float(wide.get("art_px_top", 0)), 0.0)
	var sky: Vector2 = SKY_BANDS.get(id, SKY_BAND)
	return [PackedVector2Array([Vector2(0, -side), Vector2(SIDE_BAND, SIDE_BAND), Vector2(SCREEN.x - SIDE_BAND, SCREEN.x - SIDE_BAND), Vector2(SCREEN.x, SCREEN.x + side)]),
		PackedVector2Array([Vector2(sky.x, sky.x - up), Vector2(sky.y, sky.y)])]


static var _add_shader: Shader = null


## view/sharp_pixels.gdshader, blending by adding: an add layer cannot take its parent's material and stay additive.
static func _sharp_add() -> Shader:
	if _add_shader == null:
		_add_shader = Shader.new()
		var code: String = (load("res://view/sharp_pixels.gdshader") as Shader).code
		_add_shader.code = code.replace("shader_type canvas_item;", "shader_type canvas_item;
render_mode blend_add;")
	return _add_shader


const SAMPLE := "texture(TEXTURE, mix(sharp, floor(uv) + 0.5, step(0.99, fw) * step(fw, vec2(1.01))) / size)"  # both stage shaders' one look at the picture

static var _living := {}  # [a shader, whether for a loop] -> the same with view/living.gdshaderinc in it


## `of` (the stage's own shader, lit or plain) for a layer that lives: far.png's, or a loop's.
static func _alive(of: Shader, loop: bool) -> Shader:
	var key := [of, loop]
	if not _living.has(key):
		var s := Shader.new()
		s.code = of.code.replace("shader_type canvas_item;", "shader_type canvas_item;\n#include \"res://view/living.gdshaderinc\"") \
				.replace(SAMPLE, SAMPLE.replace("texture(TEXTURE, ", "looped(").trim_suffix(" / size)") + ")" if loop else "over(%s, uv, fw)" % SAMPLE)
		_living[key] = s
	return _living[key]


## Fewer layers for a slow PC, the Simple lighting and reduced motion.
static func _full() -> bool:
	return Lighting.level() == Lighting.FULL and not Transition.reduced


## Replaces the layers with stage `id`'s, with or without its platforms (`thin`).
func show_stage(id: String, thin := true) -> void:
	platforms = thin
	for c in get_children():
		remove_child(c)
		c.queue_free()
	use_layout(id)
	_way = float(info(id).get("way", 1.0))
	_stirs.clear()
	_falls.clear()
	_under.clear()
	var drawn: Array = layers(id, TRIAL_LOOKS, thin)
	var knots: Array[PackedVector2Array] = stretch(id)
	for n in drawn.size():
		var l: Dictionary = drawn[n]
		if not living and (l.has("bits") or l.has("loop")):
			continue
		var file: String = l.alive.get("sky", l.file) if living and l.has("alive") else l.file
		var tex: Texture2D = load(DIR % id + file)
		if tex == null:
			continue  # Godot has printed which file; the rest of the stage still draws
		var layer := Layer.new(tex, l, n == 0)
		layer.knots = knots
		layer.edges = painted(id)
		if l.get("blend", "") == "add":  # added light, with the same even pixels as the rest (attack audit #63)
			var add := ShaderMaterial.new()
			add.shader = _sharp_add()
			layer.material = add
		elif living and (l.has("alive") or l.has("loop") or (l.get("bits", {}) as Dictionary).has("bend")):
			layer.material = _own(layer, l, DIR % id)
		else:
			layer.use_parent_material = true  # main.gd's even pixels under the camera's zoom; the stage select has none
		add_child(layer)
	at_frame(0)


## The material of a layer that lives (a tuft's says so to the shader: tuft = 1): _process() keeps it like the stage's own.
func _own(layer: Layer, l: Dictionary, dir: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = layer.shaded((material as ShaderMaterial).shader)
	if layer.bits.has("bend"):
		m.set_shader_parameter("tuft", 1.0)
		return m
	if l.has("loop"):
		m.set_shader_parameter("palette", load(dir + String(l.loop.palette)))
		m.set_shader_parameter("water", 1.0 if l.loop.get("water", false) else 0.0)
		m.set_shader_parameter("cell", Vector2(l.loop.cell[0], l.loop.cell[1]))
		var stem: String = dir + String(l.file).trim_suffix("0.png")
		layer.sheets = [layer.tex]
		while layer.sheets.size() * layer.a_sheet() < int(l.loop.count):
			layer.sheets.append(load("%s%d.png" % [stem, layer.sheets.size()]))
	else:
		m.set_shader_parameter("moves", load(dir + String(l.alive.mask)))
		m.set_shader_parameter("far", 1.0)  # the far painting: a fighter's light reaches it only where the map says so (Lighting.back_of)
		if l.alive.has("clouds"):
			layer.clouds = load(dir + String(l.alive.clouds.file))
			m.set_shader_parameter("clouds", layer.clouds)
	return m


## After main.gd has set the frame's light on the stage's material: the living layers take it over.
func _process(_delta: float) -> void:
	if not living:
		return
	var own := material as ShaderMaterial
	for c in get_children():
		var layer := c as Layer
		if layer.full:
			layer.visible = _full()
		if layer.alive.is_empty() and layer.loop.is_empty() and not layer.bits.has("bend"):
			continue
		var m := layer.material as ShaderMaterial
		var of: Shader = layer.shaded(own.shader)
		if m.shader != of:
			m.shader = of
		for key in PASSED:
			var v: Variant = own.get_shader_parameter(key)
			if v != null:
				m.set_shader_parameter(key, v)


## Once a sim step: a landing or a dash stirs the grass there, and a body falling past the floor may splash (`bits`' "plunge").
func feel(sim: Sim) -> void:
	for i in sim.fighters.size():
		var f: Fighter = sim.fighters[i]
		var at := Vector2(f.x, f.y) * 2.0 / Fighter.SUB
		if f.state_frame == 1 and f.state in [Fighter.State.LANDING, Fighter.State.DASH]:
			_stirs.append(Vector3(at.x, sim.frame, 1.0 if f.state == Fighter.State.LANDING else 0.7))
		if f.ground < 0 and at.y > float(_under.get(i, at.y)) and f.state != Fighter.State.RESPAWN:
			_falls.append(Vector4(at.x, _under[i], at.y, sim.frame))
		_under[i] = at.y
	_stirs = _stirs.filter(func(s: Vector3) -> bool: return sim.frame - s.y < STIR and sim.frame >= s.y)
	_falls = _falls.filter(func(s: Vector4) -> bool: return sim.frame - s.w < 90 and sim.frame >= s.w)


## The wind along the map at game frame `f`, 0 to about 1.2 every BLOW_STEP art px: a light breeze in slow ripples, and the gusts, which travel.
static func blow(f: int, way: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(BLOWS)
	for k in BLOWS:
		var x: float = BLOW_FROM + BLOW_STEP * k
		var late: float = (x - BLOW_FROM if way > 0.0 else BLOW_FROM + BLOW_STEP * (BLOWS - 1) - x) / ROLL
		var t: float = f - late
		out[k] = 0.2 + 0.09 * sin(t * 0.043) + 0.06 * sin(t * 0.091 + 2.0) + 0.9 * gust(roundi(t)).x
	return out


## The wind of blow() at art px `x`.
static func blow_at(winds: PackedFloat32Array, x: float) -> float:
	var k: float = clampf((x - BLOW_FROM) / BLOW_STEP, 0.0, BLOWS - 1.01)
	return lerpf(winds[int(k)], winds[int(k) + 1], k - int(k))


## How far a tuft at art px `x` leans at frame `f`, 0 at rest to 4 furthest: the wind there, its own sway, stronger in a gust, so
## it never stands still, and who has just landed or dashed near it. `own` (0 to 1) sets it apart from its neighbours.
static func bend_of(f: int, winds: PackedFloat32Array, way: float, x: float, own: float, stirs: Array[Vector3]) -> float:
	var w: float = blow_at(winds, x - way * 100.0 * own)  # up to 12 frames after its neighbour
	var turn: float = TAU * own * 7.0
	var sway: float = 0.65 * sin(f * TAU / (66.0 + 24.0 * own) + turn) + 0.35 * sin(f * TAU / (36.0 + 10.0 * own) + turn * 1.7)
	var out: float = 0.5 + 2.0 * w + sway * (1.4 + 0.4 * w)
	for s in stirs:
		var far: float = absf(x - s.x)
		var t: float = f - s.y - far / 6.0  # it runs outward
		if far < STIR_FAR and t >= 0.0:
			out += 3.5 * s.z * (1.0 - far / STIR_FAR) * maxf(1.0 - t / (STIR - STIR_FAR / 6.0), 0.0) * cos(t * 0.24)
	return clampf(out, 0.0, 4.0)


## The layout the following layers go by: stage `id`'s. The hazards setting stays.
func use_layout(id: String) -> void:
	var hazards: bool = stage.hazards
	stage = Stage.new(id, platforms)
	stage.hazards = hazards
	_rest.clear()
	for p in stage.platforms:
		_rest.append(p.x)


## The wind at game frame `f`: x its force now, 0 to 1; y the sum of it over all frames so far, so a layer it pushes never
## jumps; z the frames into this gust. From the frame alone: a pause holds it and a rollback finds the same wind.
static func gust(f: int) -> Vector3:
	var g: int = maxi(f - GUST_FIRST, 0)
	var n: int = g / GUST_EVERY
	var u: int = mini(g % GUST_EVERY, GUST_LONG)
	var sum := 0.0
	for k in GUST_FORCE.size():
		sum += GUST_FORCE[k] * ((n + GUST_FORCE.size() - 1 - k) / GUST_FORCE.size())  # the gusts of this force that are over
	var force: float = GUST_FORCE[n % GUST_FORCE.size()]
	var now: float = force * pow(sin(PI * u / GUST_LONG), 2.0)
	return Vector3(now, sum * GUST_LONG / 2.0 + force * (u / 2.0 - GUST_LONG / (4.0 * PI) * sin(TAU * u / GUST_LONG)), g % GUST_EVERY if f >= GUST_FIRST else -1)


## Moves and fades the layers to game frame `f`: they follow the sim, so a pause stops them.
func at_frame(f: int) -> void:
	stage.at_frame(maxi(f - 1, 0))  # the sim's last step, the one that made frame f, had the platform there
	var wind: Vector3 = gust(f)
	var winds := PackedFloat32Array()
	if living:
		winds = blow(f - f % BEAT, _way)
	for c in get_children():
		var layer := c as Layer
		layer.at_frame(f, wind)
		if living:
			layer.live(f, winds, _way, _falls, _stirs)
		if layer.follow >= 0 and layer.follow < _rest.size():
			layer.carry((stage.platforms[layer.follow].x - _rest[layer.follow]) * 2.0 / Stage.SUB)  # 2 art px a world px


## The loaded Truce's shade behind the two it holds: `tex` centred on `at` (view px), behind the floor and the fighters.
func darken(tex: Texture2D, at: Vector2, strength: float) -> void:
	for k in range(get_child_count() - 1, -1, -1):
		var layer := get_child(k) as Layer
		if layer.parallax == 1.0 and layer.pulse.is_empty() and not layer.plate and layer.follow < 0 \
				and layer.move == Vector2.ZERO and layer.cells == 1 and layer.loop.is_empty():  # the stage's own floor and walls, not the mist or grass at its foot
			if strength > 0.0 or layer.dark_strength > 0.0:
				layer.dark = tex
				layer.dark_at = at
				layer.dark_strength = strength
				layer.queue_redraw()
			return


## Places the layers for the camera's view (view/fight_camera.gd), `view` in view px of the fixed screen: each layer
## takes its `parallax` share of the camera's move and of its zoom, so one that covers the widest view never shows an
## edge. main.gd's node moves and zooms the world; a layer's transform is relative to it.
func look(view: Rect2) -> void:
	var zoom: float = SCREEN.x / view.size.x
	for c in get_children():
		var layer := c as Layer
		var z: float = 1.0 + (zoom - 1.0) * layer.parallax
		var centre: Vector2 = SCREEN / 2.0 + (view.get_center() - SCREEN / 2.0) * layer.parallax
		layer.scale = Vector2(z, z) / zoom
		layer.position = view.get_center() - centre * z / zoom


class Layer extends Node2D:
	var tex: Texture2D
	var at: Vector2
	var move: Vector2  # px a game frame
	var gust: Dictionary  # {"px", "period"}: a slow swell on top of `scroll`, that many px ahead and behind its even drift
	var pulse: Dictionary
	var plate: bool
	var parallax: float  # 1 moves with the stage, 0 stays on the screen
	var dark: Texture2D = null
	var dark_at := Vector2.ZERO
	var dark_strength := 0.0
	var follow: int  # the thin platform it is drawn with, -1 = none
	var cells: int  # the cells of its strip, side by side; 1 = one picture
	var ticks: int  # game frames a cell shows
	var back: bool  # there and back: 0 1 2 1, not 0 1 2
	var hurry: float  # game frames its strip runs ahead at a gust's height, each frame
	var once: int  # the frame of a gust its strip plays once from; -1 = it runs all the time
	var phase: int
	var wrap: float  # px it goes before it comes round, 0 = its own width
	var push: float
	var calm: float  # its alpha without wind, and what a gust adds
	var gale: float
	var knots: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array()]  # StageView.stretch()
	var size_of: float  # how large it is drawn
	var alive: Dictionary
	var bits: Dictionary
	var loop: Dictionary
	var sheets: Array[Texture2D] = []  # the loop's
	var clouds: Texture2D = null
	var full: bool
	var _picture := -1  # the loop's now
	var _f := 0
	var _winds := PackedFloat32Array()
	var _way := 1.0
	var _falls: Array[Vector4] = []
	var _stirs: Array[Vector3] = []
	var edges := Rect2(Vector2.ZERO, SCREEN)  # StageView.painted()
	var _shift := Vector2.ZERO
	var _cell := 0
	var filled: Array
	var _parts: ArrayMesh = null  # the `filled` parts as one mesh, made at the first draw

	func _init(t: Texture2D, l: Dictionary, first: bool) -> void:
		tex = t
		at = Vector2(l.at[0], l.at[1])
		move = Vector2(l.get("scroll", 0.0), l.get("scroll_y", 0.0))
		gust = l.get("gust", {})
		pulse = l.get("pulse", {})
		modulate.a = float(l.get("alpha", 1.0))
		plate = first
		# The plate is painted with the stage block in it (the approved map's look): it moves and zooms with the world,
		# so the block and the gameplay platform stay one image. The owner: "the stage is doubled".
		parallax = 1.0 if first else float(l.get("parallax", 1.0))
		follow = int(l.get("follow", -1))
		var strip: Dictionary = l.get("frames", {})
		cells = maxi(int(strip.get("cells", 1)), 1)
		ticks = maxi(int(strip.get("ticks", 1)), 1)
		back = strip.get("back", false)
		hurry = float(strip.get("hurry", 0.0))
		once = int(strip.get("gust", -1))
		phase = int(strip.get("phase", 0))
		wrap = float(l.get("wrap", 0.0))
		size_of = float(l.get("size", 1.0))
		alive = l.get("alive", {})
		bits = l.get("bits", {})
		loop = l.get("loop", {})
		full = l.get("full", false) or not loop.is_empty()
		var wind: Dictionary = l.get("wind", {})
		push = float(wind.get("push", 0.0))
		gale = float(wind.get("alpha", 0.0))
		calm = modulate.a
		filled = l.get("filled", [])

	## The stage's shader `of` as this layer needs it.
	func shaded(of: Shader) -> Shader:
		return of if bits.has("bend") else StageView._alive(of, not loop.is_empty())

	## The px rects `filled` (x, y, w, h, ...) of a picture `size` large, drawn as its `shown` pieces are (pieces()).
	static func mesh_of(filled: Array, size: Vector2, shown: Array) -> ArrayMesh:
		var at_px := PackedVector2Array()
		var uv := PackedVector2Array()
		var order := PackedInt32Array()
		for piece: Array in shown:
			var to: Rect2 = piece[0]
			var of := Rect2(piece[1].position, piece[1].size.abs())
			for k in range(0, filled.size(), 4):
				var r: Rect2 = of.intersection(Rect2(filled[k], filled[k + 1], filled[k + 2], filled[k + 3]))
				if not r.has_area():
					continue
				var n: int = at_px.size()
				for p: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
					var part: Vector2 = (p - of.position) / of.size
					if piece[1].size.x < 0.0:  # mirrored, as draw_texture_rect_region() does it
						part.x = 1.0 - part.x
					if piece[1].size.y < 0.0:
						part.y = 1.0 - part.y
					at_px.append(to.position + part * to.size)
					uv.append(p / size)
				order.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
		var all := []
		all.resize(Mesh.ARRAY_MAX)
		all[Mesh.ARRAY_VERTEX] = at_px
		all[Mesh.ARRAY_TEX_UV] = uv
		all[Mesh.ARRAY_INDEX] = order
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
		return mesh

	## One cell's size: the whole picture without `frames`.
	func cell_size() -> Vector2:
		return Vector2(tex.get_width() / cells, tex.get_height()) if loop.is_empty() else Vector2(loop.cell[0], loop.cell[1])

	## How many of the loop's pictures a sheet holds, row by row.
	func a_sheet() -> int:
		return tex.get_width() / int(loop.cell[0]) * (tex.get_height() / int(loop.cell[1]))

	## Art px its platform has moved from its rest place.
	func carry(px: float) -> void:
		if px != _shift.x:
			_shift.x = px
			queue_redraw()

	func at_frame(f: int, blow := Vector3(0, 0, -1)) -> void:
		if gale != 0.0:
			modulate.a = calm + gale * blow.x
			visible = modulate.a > 0.004
		if once >= 0:
			var k: int = int(blow.z) - once
			visible = k >= 0 and k < cells * ticks
			if visible and k / ticks != _cell:
				_cell = k / ticks
				queue_redraw()
		elif cells > 1:
			var c: int = (int(f + hurry * blow.y) / ticks + phase) % (2 * cells - 2 if back else cells)
			c = mini(c, 2 * cells - 2 - c) if back else c
			if c != _cell:
				_cell = c
				queue_redraw()
		if not pulse.is_empty():
			var wave: float = 0.5 + 0.5 * sin(TAU * (f / float(pulse.period) + float(pulse.phase)))
			modulate.a = float(pulse.min) + (float(pulse.max) - float(pulse.min)) * wave
		if move != Vector2.ZERO:
			var ahead: float = float(gust.px) * sin(TAU * f / float(gust.period)) if not gust.is_empty() else 0.0
			var gone: float = move.x * f + push * blow.y + ahead
			_shift = Vector2(fposmod(gone, cell_size().x), fposmod(move.y * f, cell_size().y))
			if wrap > 0.0:  # it leaves past one side of the screen and comes back at the other
				_shift.x = fposmod(at.x + cell_size().x * size_of + 80.0 + gone, wrap) - cell_size().x * size_of - 80.0 - at.x  # 80 px out: the wide maps' view reaches 62 past the edge
			queue_redraw()

	## Game frame `f` for what lives here: the wind (StageView.blow()), who fell and who stirs the grass.
	func live(f: int, winds: PackedFloat32Array, way: float, falls: Array[Vector4], stirs: Array[Vector3]) -> void:
		if not loop.is_empty() and f / int(loop.ticks) % int(loop.count) != _picture:
			_picture = f / int(loop.ticks) % int(loop.count)
			var n: int = _picture % a_sheet()
			var across: int = tex.get_width() / int(loop.cell[0])
			(material as ShaderMaterial).set_shader_parameter("sheet", sheets[_picture / a_sheet()])
			(material as ShaderMaterial).set_shader_parameter("corner", Vector2(n % across, n / across) * cell_size())
		if not alive.is_empty():
			var m := material as ShaderMaterial
			if clouds != null:
				var by: float = float(alive.clouds.drift) * f
				var long: float = clouds.get_width()
				m.set_shader_parameter("drift", Vector3(fposmod(alive.clouds.at[0] + by, long), fposmod(alive.clouds.at[0] + 0.45 * long + 0.4 * by, long), alive.clouds.at[1]))
				m.set_shader_parameter("behind", 0.45 if StageView._full() else 0.0)
			if alive.has("light"):
				var l: Array = alive.light  # clouds go by: slow, never even
				var t: float = TAU * f / float(l[2])
				m.set_shader_parameter("swell", lerpf(l[0], l[1], clampf(0.5 + 0.35 * sin(t) + 0.25 * sin(t * 2.3 + 1.0), 0.0, 1.0)))
		if not bits.is_empty():
			_f = f
			_winds = winds
			_way = way
			_falls = falls
			_stirs = stirs
			queue_redraw()

	## A number from 0 to 1 for bit `k`, its `n`th.
	static func _own(k: int, n: int) -> float:
		var v: float = sin(k * 12.9898 + n * 78.233) * 43758.5453
		return v - floorf(v)

	## Each bit of the layer now: [where its foot's middle is, art px, its cell, its size, mirrored].
	func bits_now() -> Array:
		var out := []
		var spots: Array = bits.get("spots", [])
		var area: Array = bits.get("area", [0, 0, 0, 0])
		var does: String = bits.get("does", "fly")
		var sizes: Array = bits.get("sizes", [1.0, 1.0])
		var flip: bool = bits.get("flip", false)
		if does == "plunge":
			for s in _falls:
				var row: float = bits.row
				if s.y < row and s.z >= row and int(_f - s.w) / ticks < cells:
					out.append([Vector2(s.x, row).round(), int(_f - s.w) / ticks, sizes[1], flip])
			return out
		for k in (int(bits.count) if spots.is_empty() else spots.size()):
			var where := Vector2(area[0] + area[2] * _own(k, 1), area[1] + area[3] * _own(k, 2)) if spots.is_empty() else Vector2(spots[k][0], spots[k][1])
			var cell := int(_own(k, 3) * cells)
			match does:
				"fly":
					var own: float = 0.7 + 0.6 * _own(k, 5)  # no two as fast
					var speed: Array = bits.speed
					var gone := Vector2(speed[0], speed[1]) * own * _f
					gone.x += _way * float(bits.get("push", 0.0)) * own * StageView.gust(_f).y
					var sway: Array = bits.get("flutter", [0.0, 60.0])
					var turn: float = TAU * (_f / float(sway[1]) + _own(k, 6))
					where = Vector2(area[0] + fposmod(where.x - area[0] + gone.x, area[2]), area[1] + fposmod(where.y - area[1] + gone.y, area[3]))
					where += Vector2(cos(turn * 0.7), sin(turn)) * float(sway[0])
					cell = (_f / ticks + cell) % cells
				"loop":
					cell = (_f / ticks + cell) % cells
				"bend":
					var beat: int = _f - _f % StageView.BEAT
					var now: float = StageView.bend_of(beat, _winds, _way, where.x, _own(k, 5), _stirs)
					var before: float = StageView.bend_of(beat - StageView.BEAT, _winds, _way, where.x + _way * StageView.BEAT * StageView.ROLL, _own(k, 5), _stirs)  # where this wind was a picture ago is a little downwind
					cell = roundi(now) if now >= before else (8 - roundi(now)) % 8
				"once":
					var long: int = cells * ticks + int(float(bits.get("rest", 0)) * _own(k, 5))
					var t: int = _f + int(_own(k, 6) * long)
					if spots.is_empty():
						var turn: int = k + 97 * (t / long)
						where = Vector2(area[0] + area[2] * _own(turn, 1), area[1] + area[3] * _own(turn, 2))
					cell = t % long / ticks
					where += Vector2(_way * float(bits.get("speed", [0.0])[0]) * (t % long), 0.0)
					if cell >= cells:
						continue
			out.append([where.round(), cell, lerpf(sizes[0], sizes[1], _own(k, 4)), flip])
		return out

	func _draw() -> void:
		if not bits.is_empty():
			var one: Vector2 = cell_size()
			for b: Array in bits_now():
				var big: Vector2 = (one * float(b[2])).round()
				var of := Rect2(Vector2(int(b[1]) * one.x, 0.0), Vector2(-one.x if b[3] else one.x, one.y))
				var foot: float = float(bits.get("foot", one.x / 2.0)) * float(b[2])
				draw_texture_rect_region(tex, Rect2((b[0] as Vector2) - Vector2(roundf(big.x - foot if b[3] else foot), big.y - float(bits.get("under", 0.0))), big), of)
			return
		if dark_strength > 0.0:
			draw_texture(dark, dark_at - dark.get_size() / 2.0, Color(1, 1, 1, dark_strength))
		var still: bool = move == Vector2.ZERO and follow < 0
		if not filled.is_empty() and _parts == null:
			var whole := Rect2(Vector2.ZERO, tex.get_size())
			_parts = mesh_of(filled, whole.size, pieces() if still else [[whole, whole]])
		if still:
			if _parts != null:
				draw_mesh(_parts, tex)
				return
			for piece: Array in pieces():
				draw_texture_rect_region(tex, piece[0], piece[1])
			return
		var size: Vector2 = cell_size()
		var from: Vector2 = at + _shift  # past half a tile, one back: the three tiles then reach half a tile past the screen each way
		if move.x != 0.0 and wrap == 0.0 and _shift.x > size.x / 2.0:
			from.x -= size.x
		if move.y != 0.0 and _shift.y > size.y / 2.0:
			from.y -= size.y
		for ox: float in ([-size.x, 0.0, size.x] if move.x != 0.0 and wrap == 0.0 else [0.0]):  # a moving layer wraps: drawn a tile
			for oy: float in ([-size.y, 0.0, size.y] if move.y != 0.0 else [0.0]):  # each side, so the shake finds no edge
				if cells > 1:
					draw_texture_rect_region(tex, Rect2(from + Vector2(ox, oy), size), Rect2(Vector2(_cell * size.x, 0), size))
				elif _parts != null:
					draw_mesh(_parts, tex, Transform2D(0.0, from + Vector2(ox, oy)))
				elif size_of != 1.0:
					draw_texture_rect(tex, Rect2(from + Vector2(ox, oy), tex.get_size() * size_of), false)
				else:
					draw_texture(tex, from + Vector2(ox, oy))

	## A still layer's picture as drawn, each piece as [where, its part of the picture]: stretched by `knots`, and an edge
	## that reaches its map's painted edge goes on mirrored SHAKE_PAD px further out (a part of negative size: flipped), corners too, so
	## the shake shows no notch where the picture ends (attack audit #62), and no streaks.
	func pieces() -> Array:
		var size: Vector2 = cell_size()
		var out := []
		for y: PackedFloat32Array in _cuts(at.y, size.y, knots[1], edges.position.y, edges.end.y):
			for x: PackedFloat32Array in _cuts(at.x, size.x, knots[0], edges.position.x, edges.end.x):
				out.append([Rect2(x[0], y[0], x[1] - x[0], y[1] - y[0]), Rect2(_cell * size.x + x[2], y[2], x[3], y[3])])  # from the shown cell
		return out

	## One way of pieces(): [drawn from, drawn to, from in the picture, how much of it] for a picture `size` long at `from`.
	static func _cuts(from: float, size: float, ks: PackedVector2Array, first: float, last: float) -> Array[PackedFloat32Array]:
		var ends := PackedFloat32Array([from])
		for k: Vector2 in ks:
			if k.x > from and k.x < from + size:
				ends.append(k.x)
		ends.append(from + size)
		var out: Array[PackedFloat32Array] = []
		if from <= first:
			var a: float = _drawn(from, ks)
			out.append(PackedFloat32Array([a - SHAKE_PAD, a, 0.0, -SHAKE_PAD]))
		for n in ends.size() - 1:
			out.append(PackedFloat32Array([_drawn(ends[n], ks), _drawn(ends[n + 1], ks), ends[n] - from, ends[n + 1] - ends[n]]))
		if from + size >= last:
			var b: float = _drawn(from + size, ks)
			out.append(PackedFloat32Array([b, b + SHAKE_PAD, size - SHAKE_PAD, -SHAKE_PAD]))
		return out

	## Where art px `p` is drawn.
	static func _drawn(p: float, ks: PackedVector2Array) -> float:
		if ks.is_empty():
			return p
		if p <= ks[0].x:
			return p + ks[0].y - ks[0].x
		for n in range(1, ks.size()):
			if p <= ks[n].x:
				return remap(p, ks[n - 1].x, ks[n].x, ks[n - 1].y, ks[n].y)
		return p + ks[-1].y - ks[-1].x
