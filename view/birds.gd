class_name BirdView
extends Node2D
## Draws the birds of core/birds.gd behind the fighters, and each struck one going to pieces for HIT_LONG frames: from
## art/birds/ (tools/art/birds/build_birds.py), <bird>_fly.png with the wing beat's stages side by side and
## <bird>_hit.png with a row a look. View only: the switch (`on`) is each player's own and changes nothing in the match.

const DIR := "res://art/birds/%s_%s.png"
enum Look { CUT, BURST, SPIN, APART }  # hit.png's rows
const FLY_CELLS := 8
const HIT_CELLS := 5
const HIT_TICKS := 6
const HIT_LONG := HIT_CELLS * HIT_TICKS
const THROWN := 16.0  # world px the pieces are carried along the blow, slowing, and
const FALL := 9.0     # how far they sink
const LOUD := 110     # tenths of a %: a blow this strong bursts it, one under SOFT only knocks it spinning
const SOFT := 65
const BEAT := 7       # the stages of a wing beat that play; the eighth is the first again
const UP := 130 * Fighter.SUB  # a bird shows only while somebody's feet are above this: over a full hop and the low platforms (y 154), well under where a blow first meets a bird
const FADE := 6        # frames it takes to show or go
const GLIDE := 3      # the stage with level wings
## bird: [game frames a stage shows, wing beats in a row, frames it glides after them]
const WINGS := {"gull": [6, 4, 70], "kite": [6, 2, 150], "raven": [5, 5, 20], "ibis": [5, 4, 40], "crane": [7, 1, 0], "quetzal": [3, 1, 0],
	"cormorant": [3, 1, 0], "owl": [6, 3, 50], "hoopoe": [4, 3, 24], "pigeon": [2, 6, 12], "magpie": [4, 3, 45],
	"lapwing": [5, 1, 0], "eagle": [8, 1, 230], "pelican": [7, 3, 100]}

static var path := "user://birds.json"  # tests point it elsewhere
static var on := true
static var _loaded := false

var struck: Dictionary = {}  # a bird's number -> its first blow: the event, with `seen`, `at`, `look` and `way`
var shown := 0.0  # how much of a flying bird shows, 0 to 1 (the owner: "only see them when someone's up")
var _sim: Sim
var _sheets: Dictionary = {}  # file -> its picture


func _init() -> void:
	load_file()


## Once a step: the sim, the events of that step (online: confirmed ones, net/rollback.gd HELD) and who fights. Returns
## the birds struck just now, for the sound.
func step(sim: Sim, events: Array[Dictionary]) -> Array[Dictionary]:
	_sim = sim
	var up: bool = sim.fighters.any(func(f: Fighter) -> bool: return f.state != Fighter.State.OUT and f.y < UP)
	shown = move_toward(shown, float(up), 1.0 / FADE)
	var fresh: Array[Dictionary] = []
	for e in events:
		if e.type != "bird" or struck.has(e.n):  # his blow stays out for some frames: only the first strikes it
			continue
		var first: Dictionary = e
		for o in events:  # one batch may hold its later frames first, after a rollback
			if o.type == "bird" and o.n == e.n and [int(o.get("f", 0)), o.player] < [int(first.get("f", 0)), first.player]:
				first = o
		var hit: Dictionary = first.duplicate()
		hit.at = Vector2(first.x, first.y) / Fighter.SUB
		for b in Birds.flying(sim.stage.id, sim.rng.state, sim.frame):  # confirmed late: it goes to pieces where it is seen now
			if b[0] == first.n:
				hit.at = Vector2(b[1], b[2]) / Fighter.SUB
		hit.seen = sim.frame
		hit.look = look(first, sim)
		hit.way = Vector2.from_angle(-deg_to_rad(first.angle / 100.0))
		struck[e.n] = hit
		fresh.append(hit)
	queue_redraw()
	return fresh


## How bird goes, by the blow: a special or a thrown weapon tears it apart, a heavy blow bursts it, a light one or one
## without an edge knocks it spinning, any other blade cuts it in two.
static func look(e: Dictionary, sim: Sim) -> Look:
	var move: Moves.Move = sim.fighters[e.player]._moves.get_move(e.move)
	var who: String = sim.fighter_names[e.player] if e.player < sim.fighter_names.size() else ""
	if move.kind == Moves.Kind.SPECIAL:
		return Look.APART
	if move.kind == Moves.Kind.SMASH or int(e.damage) >= LOUD:
		return Look.BURST
	return Look.SPIN if int(e.damage) < SOFT or Effects.METALS.get(who, "") == "wood" else Look.CUT


## A new match.
func clear() -> void:
	struck.clear()
	shown = 0.0
	_sim = null
	queue_redraw()


## The wing stage a bird shows `age` frames into its flight.
static func wing(kind: String, age: int) -> int:
	var w: Array = WINGS[kind]
	var beats: int = int(w[0]) * int(w[1]) * BEAT
	var t: int = age % (beats + int(w[2]))
	return t / int(w[0]) % BEAT if t < beats else GLIDE


func _draw() -> void:
	if not on or _sim == null or not Birds.KINDS.has(_sim.stage.id):
		return
	var kind: String = Birds.KINDS[_sim.stage.id][0]
	for b in Birds.flying(_sim.stage.id, _sim.rng.state, _sim.frame):
		if not struck.has(b[0]):
			_cell(kind, "fly", Vector2i(wing(kind, b[4]), 0), Vector2i(FLY_CELLS, 1), Vector2(b[1], b[2]) / Fighter.SUB, b[3], shown)
	for n: int in struck:
		var h: Dictionary = struck[n]
		var age: int = _sim.frame - int(h.seen)
		if age < 0 or age >= HIT_LONG:
			continue
		var t: float = float(age) / HIT_LONG
		var gone: Vector2 = h.way * THROWN * (1.0 - (1.0 - t) * (1.0 - t)) + Vector2(0, FALL * t * t)
		_cell(kind, "hit", Vector2i(age / HIT_TICKS, h.look), Vector2i(HIT_CELLS, Look.size()), h.at + gone, -1 if h.way.x < -0.01 else 1)


func _cell(kind: String, sheet: String, cell: Vector2i, of: Vector2i, at: Vector2, dir: int, alpha := 1.0) -> void:
	var file: String = DIR % [kind, sheet]
	if not _sheets.has(file):  # kept: a picture nobody holds is gone before the frame is drawn
		_sheets[file] = load(file) if ResourceLoader.exists(file) else null
	var tex: Texture2D = _sheets[file]
	if tex == null:
		return
	var size: Vector2 = tex.get_size() / Vector2(of)
	draw_set_transform(at * 2.0, 0.0, Vector2(dir, 1))  # 2 art px a world px
	draw_texture_rect_region(tex, Rect2(-size / 2.0, size), Rect2(Vector2(cell) * size, size), Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO)


static func load_file() -> void:
	if _loaded:
		return
	_loaded = true
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if data is Dictionary and data.get("on") is bool:
		on = data.on


static func set_on(value: bool) -> void:
	_loaded = true
	on = value
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"on": on}))
