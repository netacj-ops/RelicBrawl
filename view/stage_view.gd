class_name StageView
extends Node2D
## A stage's art (MVP §11): art/stages/<id>/stage.json in `fable-refine`'s format (its `_note`), its layers in order, in
## view px, behind the fighters and the effects. A layer with `scroll` or `scroll_y` moves that many px a game frame and
## wraps; `alpha` fades it (the weather: QA style #14); `pulse` sets its alpha; `blend` "add" adds its light; `trial` true draws it only with
## TRIAL_LOOKS on, false only with it off (layers()); `parallax` is its share of the camera's move and zoom
## (look()). `follow`: k draws it moved with thin platform k (the moving one: Stage.MOVING); `frames`: {"cells": n,
## "ticks": t} shows cell (game frame / t) % n of a strip of n equal cells side by side, so a pause stops it; "back": true plays it there and back. `gust`: {"px", "period"} lets its scroll run ahead and fall back, as wind does.
## The fight's layout is core/stage.gd's for the id (Sim.new takes it), which each `geometry` must equal
## (tests/view/test_stages.gd).

const IDS: PackedStringArray = ["colosseum", "fjord", "temple", "castle", "pyramid", "causeway", "swamp",
	"montsaintmichel", "hotgates", "citadel", "cloudstep", "oldstones", "steppe", "quay"]  # the stage select's order: the Tempest's maps first, then the original, then the maps of tools/art/stages/build_maps6.py
const DIR := "res://art/stages/%s/"
const SCREEN := Vector2(960, 540)
const OVERSCAN := 1.05  # the far plate (the first layer) is drawn this much larger, so the 12 px shake shows no edge
const SHAKE_PAD := 12.0  # px the screen shake moves the world at most: a layer's screen-wide edges reach this far past
## The swarm's trial looks (tools/art/stages/stage_touches.py): haze behind the causeway's fighters, softer petals on the
## castle, drifting dust on the colosseum and blown snow on the fjord. Off until the owner has seen the before and after.
const TRIAL_LOOKS := false

## The view's own copy of the layout, for the layers that follow a platform: never the sim's, which only the sim
## moves. Its `hazards` is set as the sim's stage's is.
var stage := Stage.new()
var _rest := PackedInt32Array()  # each thin platform's left end as built, sub-pixels


## Stage `id`'s stage.json, or {} if it cannot be read.
static func info(id: String) -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR % id + "stage.json"))
	return v if v is Dictionary else {}


## Stage `id`'s layers as drawn: one with "trial" only when the trial looks are on (true) or off (false).
static func layers(id: String, trial: bool = TRIAL_LOOKS) -> Array:
	var all: Array = info(id).get("layers", [])
	return all.filter(func(l: Dictionary) -> bool: return bool(l.get("trial", trial)) == trial)


## World px stage `id`'s camera may show: the screen, grown by its art's "wide" (art px, 2 a world px): to each side, and
## upward on a map with platforms, where two jumps from one leave the screen's top.
static func span(id: String) -> Rect2:
	var wide: Dictionary = info(id).get("wide", {})
	var each: float = float(wide.get("art_px_each_side", 0)) / 2.0
	return FightCamera.FRAME.grow_individual(each, float(wide.get("art_px_top", 0)) / 2.0, each, 0.0)


static var _add_shader: Shader = null


## view/sharp_pixels.gdshader, blending by adding: an add layer cannot take its parent's material and stay additive.
static func _sharp_add() -> Shader:
	if _add_shader == null:
		_add_shader = Shader.new()
		var code: String = (load("res://view/sharp_pixels.gdshader") as Shader).code
		_add_shader.code = code.replace("shader_type canvas_item;", "shader_type canvas_item;
render_mode blend_add;")
	return _add_shader


## Replaces the layers with stage `id`'s.
func show_stage(id: String) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	use_layout(id)
	var drawn: Array = layers(id)
	for n in drawn.size():
		var l: Dictionary = drawn[n]
		var tex: Texture2D = load(DIR % id + String(l.file))
		if tex == null:
			continue  # Godot has printed which file; the rest of the stage still draws
		var layer := Layer.new(tex, l, n == 0)
		if l.get("blend", "") == "add":  # added light, with the same even pixels as the rest (attack audit #63)
			var add := ShaderMaterial.new()
			add.shader = _sharp_add()
			layer.material = add
		else:
			layer.use_parent_material = true  # main.gd's even pixels under the camera's zoom; the stage select has none
		add_child(layer)
	at_frame(0)


## The layout the following layers go by: stage `id`'s. The hazards setting stays.
func use_layout(id: String) -> void:
	var hazards: bool = stage.hazards
	stage = Stage.new(id)
	stage.hazards = hazards
	_rest.clear()
	for p in stage.platforms:
		_rest.append(p.x)


## Moves and fades the layers to game frame `f`: they follow the sim, so a pause stops them.
func at_frame(f: int) -> void:
	stage.at_frame(maxi(f - 1, 0))  # the sim's last step, the one that made frame f, had the platform there
	for c in get_children():
		var layer := c as Layer
		layer.at_frame(f)
		if layer.follow >= 0 and layer.follow < _rest.size():
			layer.carry((stage.platforms[layer.follow].x - _rest[layer.follow]) * 2.0 / Stage.SUB)  # 2 art px a world px


## The loaded Truce's shade behind the two it holds: `tex` centred on `at` (view px), behind the floor and the fighters.
func darken(tex: Texture2D, at: Vector2, strength: float) -> void:
	for k in range(get_child_count() - 1, -1, -1):
		var layer := get_child(k) as Layer
		if layer.parallax == 1.0 and layer.pulse.is_empty() and not layer.plate and layer.follow < 0 \
				and layer.move == Vector2.ZERO and layer.cells == 1:  # the stage's own floor and walls, not the mist or grass at its foot
			if strength > 0.0 or layer.dark_strength > 0.0:
				layer.dark = tex
				layer.dark_at = at
				layer.dark_strength = strength
				layer.queue_redraw()
			return


## Places the layers for the camera's view (view/fight_camera.gd), `view` in view px of the fixed screen: each layer
## takes its `parallax` share of the camera's move and of its zoom, so one that covers the fixed screen never shows an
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
	var _shift := Vector2.ZERO
	var _cell := 0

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

	## One cell's size: the whole picture without `frames`.
	func cell_size() -> Vector2:
		return Vector2(tex.get_width() / cells, tex.get_height())

	## Art px its platform has moved from its rest place.
	func carry(px: float) -> void:
		if px != _shift.x:
			_shift.x = px
			queue_redraw()

	func at_frame(f: int) -> void:
		if cells > 1:
			var c: int = (f / ticks) % (2 * cells - 2 if back else cells)
			c = mini(c, 2 * cells - 2 - c) if back else c
			if c != _cell:
				_cell = c
				queue_redraw()
		if not pulse.is_empty():
			var wave: float = 0.5 + 0.5 * sin(TAU * (f / float(pulse.period) + float(pulse.phase)))
			modulate.a = float(pulse.min) + (float(pulse.max) - float(pulse.min)) * wave
		if move != Vector2.ZERO:
			var ahead: float = float(gust.px) * sin(TAU * f / float(gust.period)) if not gust.is_empty() else 0.0
			_shift = Vector2(fposmod(move.x * f + ahead, cell_size().x), fposmod(move.y * f, cell_size().y))
			queue_redraw()

	func _draw() -> void:
		if plate:  # true size, so its painted block sits under the platform layer; a larger copy under it fills the shake's edges
			var size0: Vector2 = tex.get_size()
			var s: Vector2 = size0 * OVERSCAN
			draw_texture_rect(tex, Rect2(at - (s - size0) / 2.0, s), false)
			draw_texture(tex, at)
			return
		if dark_strength > 0.0:
			draw_texture(dark, dark_at - dark.get_size() / 2.0, Color(1, 1, 1, dark_strength))
		var size: Vector2 = cell_size()
		for pad: Array in pads():
			draw_texture_rect_region(tex, pad[0], pad[1])
		for ox: float in ([-size.x, 0.0, size.x] if move.x != 0.0 else [0.0]):  # a moving layer wraps: drawn a tile
			for oy: float in ([-size.y, 0.0, size.y] if move.y != 0.0 else [0.0]):  # each side, so the shake finds no edge
				if cells > 1:
					draw_texture_rect_region(tex, Rect2(at + _shift + Vector2(ox, oy), size), Rect2(Vector2(_cell * size.x, 0), size))
				else:
					draw_texture(tex, at + _shift + Vector2(ox, oy))

	## A still layer's edges that reach the screen's edges, each as [where, its edge row or column of the picture]: drawn
	## stretched SHAKE_PAD px further out, so the shake shows no notch where the picture ends (attack audit #62).
	func pads() -> Array:
		if move != Vector2.ZERO or plate or follow >= 0:
			return []
		var size: Vector2 = cell_size()
		var x0: float = _cell * size.x  # the shown cell's left column in the strip
		var out := []
		if at.x <= 0.0:
			out.append([Rect2(at.x - SHAKE_PAD, at.y, SHAKE_PAD, size.y), Rect2(x0, 0, 1, size.y)])
		if at.x + size.x >= SCREEN.x:
			out.append([Rect2(at.x + size.x, at.y, SHAKE_PAD, size.y), Rect2(x0 + size.x - 1, 0, 1, size.y)])
		if at.y + size.y >= SCREEN.y:
			out.append([Rect2(at.x, at.y + size.y, size.x, SHAKE_PAD), Rect2(x0, size.y - 1, size.x, 1)])
		return out
