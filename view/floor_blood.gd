class_name FloorBlood
extends Node2D
## The blood that lies on the main floor after a finishing blow (view/finisher.gd): puddles, some nearer and some farther
## back on the drawn deck. Each is painted into one picture as big as the deck's top, so a hundred cost what one does,
## and those that meet are one puddle (art/shaders/puddles.gdshader). View only.

const TEXEL := 0.4432  # as Finisher.TEXEL
## The top of each stage's drawn deck, art px from the floor's line: its back, its front edge, and how far in from the
## floor's ends it is free (the quay's posts). The old stones' and the citadel's pillars stand on the back of theirs.
const DECK := {"castle": [-21, 16, 0], "causeway": [-10, 6, 0], "citadel": [-19, 13, 0], "cloudstep": [-17, 21, 0],
	"colosseum": [-15, 15, 0], "fjord": [-18, 19, 0], "swamp": [-18, 14, 0], "hotgates": [-19, 14, 0], "montsaintmichel": [-14, 13, 0],
	"oldstones": [-4, 15, 0], "pyramid": [-21, 21, 0], "quay": [-21, 21, 0], "steppe": [-22, 14, 0], "temple": [-16, 13, 0],
	"harlech": [-19, 19, 0], "hohenwerfen": [-15, 15, 0], "malbork": [-10, 11, 0], "grove": [-14, 10, 0], "fleet": [-22, 20, 12]}
const EDGE := [0, 3, 0]  # a deck without an entry
const SLANT := 1.4  # the deck is this much narrower at each end for a px farther back
const STEPS := 4  # sizes each puddle grows through, under one another in the sheet
const GROW := 5  # frames from one to the next
const DRIP := 14  # drawn px a drip runs down the front
const MOST_DRIPS := 5
const DRIES := 260.0  # frames till it has settled: darker, its shine nearly gone

var pale := 1.0  # how strongly it shows
var _view: SubViewport  # null: no blood lies here
var _spare: SubViewport  # the same one while none does: making it in the blow stops the browser until the graphics card is done
var _brush: Node2D
var _wet: Array[Dictionary] = []  # to be painted: {tex, from, to}
var _growing: Array[Dictionary] = []  # {sheet, cell, to, age}
var _drips: Array[Dictionary] = []  # {sheet, cell, to, down}
var _dripped := 0
var spouts: Array[Vector2] = []  # where runs over the edge end, art px: from there it drips
var light := Color.WHITE  # the map's, on what is wet
var _still := 0.0  # frames since the last came down
var _drew := true  # the last picture was drawn
var _left := Vector2.ZERO  # the picture's top left, art px
var _rows := 0  # the deck's, without the drips' under it


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	material = ShaderMaterial.new()
	material.shader = preload("res://art/shaders/puddles.gdshader")
	material.set_shader_parameter("rim", Vector3(44, 2, 6) / 255.0)  # as cut_floor.py paints them
	material.set_shader_parameter("middle", Vector3(92, 5, 11) / 255.0)


func _t_clear() -> void:
	if _view != null:
		_spare = _view
		_view = null
		_brush.queue_redraw()  # nothing of this fight in the next one's first picture
	_wet.clear()
	_growing.clear()
	_drips.clear()
	spouts.clear()
	_dripped = 0
	_still = 0.0
	pale = 1.0
	queue_redraw()


## How far before (or, below 0, behind) the floor's line the `some`th drop comes down, art px: evenly over the deck.
static func deep(id: String, some: int) -> float:
	var d: Array = DECK.get(id, EDGE)
	return lerpf(d[0] + 1.0, d[1] - 1.0, fposmod(some * 0.618, 1.0))


## The drawing for a puddle: `big` under a piece, else a drop's; never higher than `rows` drawn px. Low to high in the sheet.
static func pick(s: Dictionary, big: bool, some: int, rows: int) -> int:
	var fits: Array = range(s.sizes.size()).filter(func(k: int) -> bool: return s.sizes[k][1] <= rows and (s.sizes[k][0] >= 30) == big)
	return fits[posmod(some, fits.size())] if not fits.is_empty() else 0


## The picture for `stage`'s deck, made ahead of the first blood.
func _t_ahead(stage: Stage) -> void:
	var deck: Array = DECK.get(stage.id, EDGE)
	var size := Vector2i(mini(ceili((stage.floor_right - stage.floor_left) * 2.0 / Fighter.SUB / TEXEL), 4096), int((deck[1] - deck[0]) / TEXEL) + DRIP)
	if _spare == null:
		_spare = SubViewport.new()
		_spare.transparent_bg = true
		_spare.disable_3d = true
		_spare.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_brush = Node2D.new()
		_brush.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_brush.draw.connect(_paint)
		_spare.add_child(_brush)
		add_child(_spare)
	if _spare.size != size:
		_spare.size = size


## Something came down at `at` (world px), `off` art px before the floor's line.
func _t_stain(stage: Stage, sheets: Dictionary, at: Vector2, off: float, big: bool, some: int) -> void:
	var deck: Array = DECK.get(stage.id, EDGE)
	if _view == null:
		_left = Vector2(stage.floor_left, stage.floor_y) * 2.0 / Fighter.SUB + Vector2(0, deck[0])
		_rows = int((deck[1] - deck[0]) / TEXEL)
		ahead(stage)
		_view = _spare
		_spare = null
		_view.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE  # the last fight's blood out of it
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var s: Dictionary = sheets.gore_puddles
	var k: int = pick(s, big, some, _rows)
	var half := Vector2i(int(s.sizes[k][0]) / 2 + 1, int(s.sizes[k][1]) / 2)
	var p := Vector2i(((at * 2.0 + Vector2(0, off) - _left) / TEXEL).round())
	var brim: int = _rows - half.y  # the nearest it can lie
	var over: bool = p.y >= brim and int(s.sizes[k][0]) >= 14 and _rows > 20 and int(deck[2]) == 0  # the quay's picture ends behind its posts
	p.y = clampi(p.y, mini(half.y, brim), brim)
	var inn: int = half.x + int(deck[2] / TEXEL) + ceili(SLANT * maxf(-deck[0] / TEXEL - (p.y - half.y), 0.0))
	p.x = clampi(p.x, inn, maxi(_view.size.x - inn, inn))
	_still = 0.0
	_growing.append({sheet = s, cell = k, to = p - Vector2i(s.anchor), age = 0})
	if over and _dripped < MOST_DRIPS and some % 3 == 0:
		_dripped += 1
		var runs: Dictionary = sheets.gore_runs
		_drips.append({sheet = runs, cell = _dripped % 2, to = Vector2i(p.x - int(runs.cell.x) / 2, _rows), down = 0})
		spouts.append(_left + Vector2(p.x, _rows + DRIP) * TEXEL)


func _put(tex: Texture2D, from: Rect2i, to: Vector2i) -> void:
	_wet.append({tex = tex, from = from, to = to})


## Every drawn frame: the puddles spread a size at a time, then what goes over the edge creeps down; what is new is painted.
func _t__process(_delta: float) -> void:
	var skip: bool = _drew and not RenderingServer.render_loop_enabled  # one undrawn picture (view/main.gd) would lose what is painted
	_drew = RenderingServer.render_loop_enabled  # two in a row: norender=1, where it goes on as ever, so its lists empty
	if _view == null or skip:
		return
	_still += 1.0
	material.set_shader_parameter("wet", 1.0 - smoothstep(30.0, DRIES, _still))
	material.set_shader_parameter("light", Vector3(light.r, light.g, light.b))
	for g: Dictionary in _growing:
		if g.age % GROW == 0:
			var cell := Vector2i(g.sheet.cell)
			_put(g.sheet.tex, Rect2i(Vector2i(g.cell, g.age / GROW) * cell, cell), g.to)
		g.age += 1
	_growing = _growing.filter(func(g: Dictionary) -> bool: return g.age < GROW * STEPS)
	for d: Dictionary in _drips:
		d.down += 1
		var row: int = d.down / 4 - GROW  # once its puddle is there; from the top: what is painted stays
		if d.down % 4 == 0 and row >= 0:
			_put(d.sheet.tex, Rect2i(d.cell * int(d.sheet.cell.x), row, int(d.sheet.cell.x), 1), d.to + Vector2i(0, row))
	_drips = _drips.filter(func(d: Dictionary) -> bool: return d.down < (DRIP + GROW) * 4)
	if not _wet.is_empty():
		_brush.queue_redraw()
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


func _t__paint() -> void:
	for w: Dictionary in _wet:
		_brush.draw_texture_rect_region(w.tex, Rect2(w.to, w.from.size), Rect2(w.from))
	_wet.clear()


func _t__draw() -> void:
	if _view != null:
		draw_set_transform(_left.round(), 0.0, Vector2(TEXEL, TEXEL))
		draw_texture(_view.get_texture(), Vector2.ZERO, Color(1, 1, 1, pale))


func _process(_delta: float) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__process(_delta)
	preload("res://view/_probe.gd").add("floor_blood._process", Time.get_ticks_usec() - _t0)


func _paint() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__paint()
	preload("res://view/_probe.gd").add("floor_blood._paint", Time.get_ticks_usec() - _t0)


func stain(stage: Stage, sheets: Dictionary, at: Vector2, off: float, big: bool, some: int) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_stain(stage, sheets, at, off, big, some)
	preload("res://view/_probe.gd").add("floor_blood.stain", Time.get_ticks_usec() - _t0)


func _draw() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__draw()
	preload("res://view/_probe.gd").add("floor_blood._draw", Time.get_ticks_usec() - _t0)


func ahead(stage: Stage) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_ahead(stage)
	preload("res://view/_probe.gd").add("floor_blood.ahead", Time.get_ticks_usec() - _t0)


func clear() -> void:
	var _t0 := Time.get_ticks_usec()
	_t_clear()
	preload("res://view/_probe.gd").add("floor_blood.clear", Time.get_ticks_usec() - _t0)
