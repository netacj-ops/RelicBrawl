class_name FloorBlood
extends Node2D
## The blood that stays on the main floor and down its front after a finishing blow (view/finisher.gd): every stain is
## painted once into one picture as wide as the floor, so a hundred of them cost what one does. View only.

const TEXEL := 0.4432  # as Finisher.TEXEL
const OVER := 10  # drawn px of the picture above the floor's line
const DEEP := 60  # and under it: the stage's front
const RUN_EVERY := 2.0  # frames a run needs for a drawn px
const MOST_RUNS := 10  # running at once

var pale := 1.0  # how strongly it shows
var _view: SubViewport
var _brush: Node2D
var _wet: Array[Dictionary] = []  # to be painted: {tex, from, to}
var _runs: Array[Dictionary] = []  # {to, cell, tall, down}
var _left := Vector2.ZERO  # the picture's top left, world px
var _count := 0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func clear() -> void:
	if _view != null:
		_view.queue_free()
		_view = null
	_wet.clear()
	_runs.clear()
	_count = 0
	pale = 1.0
	queue_redraw()


## A drop or a piece came down at `at` (world px) with speed v: cell k of `sheet`, specks on along its way, and down the front now and then.
func stain(stage: Stage, sheets: Dictionary, at: Vector2, sheet: String, k: int, v: Vector2) -> void:
	if _view == null:
		_left = Vector2(stage.floor_left, stage.floor_y) / Fighter.SUB - Vector2(0, OVER * TEXEL / 2.0)
		_view = SubViewport.new()
		_view.size = Vector2i(mini(ceili((stage.floor_right - stage.floor_left) / float(Fighter.SUB) * 2.0 / TEXEL), 4096), OVER + DEEP)
		_view.transparent_bg = true
		_view.disable_3d = true
		_view.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		_brush = Node2D.new()
		_brush.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_brush.draw.connect(_paint)
		_view.add_child(_brush)
		add_child(_view)
	var s: Dictionary = sheets[sheet]
	var tall: int = 5 if sheet == "gore_pool" else 3
	var p := Vector2i(((at - _left) * 2.0 / TEXEL).round())
	_put(s.tex, Rect2i(k * int(s.cell.x), int(s.cell.y) - tall, int(s.cell.x), tall), Vector2i(p.x - int(s.anchor.x), OVER - tall + 2))
	_count += 1
	var flat: Dictionary = sheets.get("gore_stains", {})
	if not flat.is_empty():
		var n: int = _count * 5 % int(flat.frames)
		_put(flat.tex, Rect2i(n * int(flat.cell.x), 0, int(flat.cell.x), int(flat.cell.y)), Vector2i(p.x - (int(flat.anchor.x) if v.x >= 0.0 else int(flat.cell.x) - int(flat.anchor.x)), OVER - 1 + _count * 7 % 9), v.x < 0.0)
	var runs: Dictionary = sheets.get("gore_runs", {})
	var edge: bool = p.x < 30 or p.x > _view.size.x - 30  # over the side
	if not runs.is_empty() and _runs.size() < MOST_RUNS and (edge or sheet == "gore_pool" or _count % 3 == 0):
		var n: int = _count * 3 % int(runs.frames)
		_runs.append({to = Vector2i(clampi(p.x, 3, _view.size.x - 4) - int(runs.anchor.x) + _count * 11 % 17 - 8, OVER + 1), cell = n, down = 0.0, sheet = runs})


func _put(tex: Texture2D, from: Rect2i, to: Vector2i, flip := false) -> void:
	_wet.append({tex = tex, from = from, to = to, flip = flip})


## Every drawn frame: the runs creep on, a run's tip first; what is new is painted.
func _process(_delta: float) -> void:
	if _view == null:
		return
	for r: Dictionary in _runs:
		var cell: Vector2i = Vector2i(r.sheet.cell)
		var was: int = int(r.down)
		r.down += 1.0 / RUN_EVERY
		if int(r.down) > was:  # one row more of it, from the top: what is painted stays
			_put(r.sheet.tex, Rect2i(r.cell * cell.x, was, cell.x, 1), r.to + Vector2i(0, was))
	_runs = _runs.filter(func(r: Dictionary) -> bool: return r.down < r.sheet.cell.y)
	if not _wet.is_empty():
		_brush.queue_redraw()
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


func _paint() -> void:
	for w: Dictionary in _wet:
		var size := Vector2(w.from.size)
		_brush.draw_texture_rect_region(w.tex, Rect2(Vector2(w.to), Vector2(-size.x if w.flip else size.x, size.y)), Rect2(w.from))
	_wet.clear()


func _draw() -> void:
	if _view != null:
		draw_set_transform((_left * 2.0).round(), 0.0, Vector2(TEXEL, TEXEL))
		draw_texture(_view.get_texture(), Vector2.ZERO, Color(1, 1, 1, pale))
