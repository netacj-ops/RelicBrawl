class_name Decisive
extends Node2D
## Very rarely, the knockout that ends a close match: he is thrown against the screen, dragged down it, and his body scrapes
## DECISIVE VICTORY out of the blood; then the words hit the same glass. Then the results. main.gd owns one and steps it.
## View only. Its pictures and the sample clips: redesigns/finisher/decisive/round4 (bake.py, film.py).

const SHADER := preload("res://art/shaders/decisive.gdshader")
const FILES := {"blood": "decisive_blood.png", "map": "decisive_map.png", "words": "decisive_words.png"}  # in Finisher.PATH, by the shader's names
const HIS := "decisive_%s.png"  # the loser's body; a fighter without one gets the usual finishing blow
const S := 2.0 / 3.0  # squares of the grid a px of the table
const HITS := 10  # he is on the glass
const SLIPS := 23
const BAM := 38  # the words are
const LONG := 156  # then the results
const SOUNDS := [[0, "show_wha", 12.0], [BAM, "show_bam", 12.0]]  # frame, sound, dB: his way to the glass and down it, the words. Only in an export (Sfx.OWN)
const STAND_INS := [[0, "whiff_heavy", 2.0], [HITS, "ko", 0.0], [HITS, "body_fall", 4.0], [BAM, "ko", 2.0], [BAM + 6, "ko_crowd", 0.0]]  # without those files
## Every value by frame: [frame, value], straight from one to the next, or by a power (a third number: over 1 slow at first);
## before the first and after the last it stays. The screen is 480 x 270 here, drawn on a grid of 320 x 180. Each is the shader's k_ of that name, but
## leak (the blood out of his face), fly and fly2 (rags thrown past the edges at the two blows).
const TABLE := {
	"dark": [[0, 0.55], [5, 0.7], [9, 0.8], [10, 0.97]],
	"x": [[6, 240], [9, 240], [10, 240], [23, 240], [24, 241], [34, 292, 2.4]],
	"y": [[6, 26], [7, 58], [8, 124], [9, 196], [10, 226], [23, 227], [24, 229], [34, 600, 2.4]],
	"size": [[5, 0], [6, 0.12], [7, 0.22], [8, 0.45], [9, 0.85], [10, 1.12], [11, 1.04], [12, 1.05], [14, 1], [34, 1], [35, 0]],
	"wide": [[10, 1], [11, 1.06], [13, 1]],
	"high": [[10, 1], [11, 0.97], [13, 1]],
	"turn": [[6, -30], [10, -8], [11, -7], [23, -7], [24, -5], [34, 14, 1.8]],
	"lit": [[6, 0.55], [9, 0.8], [10, 1.08], [24, 1], [34, 0.8]],
	"soak": [[10, 0.36], [23, 0.56]],
	"leak": [[11, 0], [23, 1], [30, 1.3]],
	"splash": [[10, 0], [11, 1]],
	"fill": [[12, 0.12], [18, 0.55, 0.8], [23, 1]],
	"flow": [[11, 0.1], [156, 2]],
	"over": [[10, 0], [11, 1], [24, 1], [28, 0]],
	"fly": [[10, 0], [15, 1, 0.7]],
	"wipe": [[24, -40], [34, 330, 2.4]],
	"dim": [[10, 1], [33, 1], [34, 0.4], [37, 0.3], [38, 0.62], [43, 0.62], [68, 0.45]],
	"race": [[33, -1], [34, 0], [37, 260, 0.8], [38, -1]],
	"word": [[33, 1], [34, 0.84], [37, 0.84], [38, 1.08], [42, 1.08], [43, 1]],
	"up": [[37, 0], [38, 1]],
	"band": [[47, -60], [62, 640, 1.2]],
	"drip": [[44, 0], [156, 2.9]],
	"burst": [[37, 0], [38, 0.92], [39, 1.04], [43, 1.18], [64, 1.26, 0.5]],
	"burst_a": [[37, 0], [38, 1], [47, 1], [82, 0.25]],
	"fly2": [[37, 0], [44, 1, 0.7]],
	"drain": [[60, 0], [84, 1, 0.6]],
	"close": [[145, 0], [154, 1, 1.5]],
	"shift_y": [[9, 0], [10, 7], [11, -6], [12, 4], [13, -2.5], [14, 1.5], [15, 0], [24, 0], [25, 1], [26, -1.5], [27, 1.5], [28, -1], [29, 1.5], [30, -1.5], [31, 1], [32, -1.5], [33, 0], [37, 0], [38, 9], [39, -7], [40, 5], [41, -3], [42, 1.5], [43, 0]],
	"shift_x": [[9, 0], [10, 1.5], [11, -2.5], [12, 2], [13, -1], [14, 0.5], [15, 0], [37, 0], [38, -1.5], [39, 3], [40, -2], [41, 1], [42, -0.5], [43, 0]],
	"locked": [[38, 0], [39, 1], [42, 1], [43, 0]],
}

static var force := false  # tests and films: every one that can be is
var fx: Effects
var _f := -1  # the knockout's frame, -1: none
var _t := 0
var _heard := 0
var _who := ""
var _layer := CanvasLayer.new()
var _glass := ColorRect.new()
var _ink := ShaderMaterial.new()
var _loose := Node2D.new()  # what is no part of the shader's picture: the runs out of his face, the rags


func _init() -> void:
	_layer.layer = 7  # over the HUD (5), under the results (8)
	_layer.visible = false
	_ink.shader = SHADER
	_glass.material = _ink
	_glass.size = FightCamera.VIEW
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loose.scale = Vector2(3, 3)  # a square of the grid
	_loose.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_loose.draw.connect(_draw_loose)
	_layer.add_child(_glass)
	_layer.add_child(_loose)
	add_child(_layer)


## Whether fighter `who`'s last knockout is one if it ends the match over the top: whoever is left is on the last life too,
## and the match's own number says so. The same on every machine, at the blow (view/finisher.gd) and at the line.
static func due(sim: Sim, who: int) -> bool:
	var kind: String = Finisher._name(sim, who)
	if not Finisher.on or Training.on or sim.start_lives < 2 or sim.rules.mode != MatchRules.Mode.STOCK or not Finisher.drawn().has(kind) or not ResourceLoader.exists(Finisher.PATH + HIS % kind):
		return false
	for i in sim.fighters.size():
		if i != who and sim.fighters[i].lives > 1:
			return false
	return force or posmod(hash([sim.rng.state, who, "decisive"]), 100) < int(Finisher.drawn().get("chance", {}).get("decisive", 0))


func clear() -> void:
	if _f >= 0:
		for cue: Array in SOUNDS:
			fx.sound.stop(cue[1])
	_f = -1
	_heard = 0
	_layer.visible = false


## Its pictures and fighter `who`'s, one a call, before the fight; false once all are there.
static func warm_next(who: String) -> bool:
	for file: String in FILES.values() + [HIS % who]:
		if not Finisher._art.has(file) and ResourceLoader.exists(Finisher.PATH + file):
			Finisher._art[file] = load(Finisher.PATH + file)
			Transition.read(Finisher._art[file])
			return true
	return false


## True while it plays: no HUD, no other words, and the results wait for LONG.
func plays() -> bool:
	return _f >= 0


## Row `what` of TABLE at frame t.
static func at(what: String, t: float) -> float:
	var row: Array = TABLE[what]
	if t <= row[0][0]:
		return row[0][1]
	for k in range(1, row.size()):
		var a: Array = row[k - 1]
		var b: Array = row[k]
		if t < b[0]:
			return lerpf(a[1], b[1], pow((t - a[0]) / float(b[0] - a[0]), b[2] if b.size() > 2 else 1.0))
	return row[-1][1]


## Once a sim step, before anyone else hears its events.
func step(events: Array[Dictionary], sim: Sim) -> void:
	for e in events:
		if e.type == "ko" and _f < 0 and not e.has("cut") and e.line is int and int(e.line) == Sim.Line.TOP and sim.winner() >= 0 and due(sim, int(e.player)):
			e["cut"] = true  # its sounds and burst come from here
			_start(e, sim)
	if _f < 0:
		return
	if sim.winner() == -1:  # taken back
		clear()
		return
	var now: int = sim.frame - _f
	for cue: Array in SOUNDS if fx.sound.takes.has("show_wha") else STAND_INS:
		if int(cue[0]) >= _heard and int(cue[0]) <= now and fx.sound.takes.has(cue[1]):
			fx._play(cue[1], cue[2], sim.winner(), Vector2.INF)
	_heard = now + 1


func _start(e: Dictionary, sim: Sim) -> void:
	_f = int(e.get("f", sim.frame - 1))
	_who = Finisher._name(sim, int(e.player))
	while Finisher.warm_next(_who) or warm_next(_who):  # read before the countdown (main.gd _warm_next): nothing is left here
		pass
	for key: String in FILES:
		_ink.set_shader_parameter(key, Finisher._art[FILES[key]])
	_ink.set_shader_parameter("body", Finisher._art[HIS % _who])


## Every drawn frame.
func place(sim: Sim) -> void:
	_layer.visible = _f >= 0
	if _f < 0:
		return
	_t = sim.frame - _f
	for key: String in TABLE:
		if not key in ["leak", "fly", "fly2"]:
			var v: float = at(key, _t)
			_ink.set_shader_parameter("k_" + key, roundf(v * S) if key.begins_with("shift") else v)
	_loose.queue_redraw()


## The camera behind the blood: the winner stands under the words when it runs off.
func frame(camera: FightCamera, sim: Sim) -> void:
	if _f < 0 or sim.winner() < 0 or sim.frame - _f <= HITS:
		return
	var size: Vector2 = FightCamera.FRAME.size
	var him: Vector2 = camera._centre(sim, sim.winner())
	camera.view = Rect2(clampf(him.x - size.x / 2.0, camera.span.position.x, camera.span.end.x - size.x), him.y - size.y * 0.86, size.x, size.y)
	_ink.set_shader_parameter("him", (him.x - camera.view.position.x) / size.x * 480.0)


func _draw_loose() -> void:
	if _f < 0:
		return
	var shake := Vector2(roundf(at("shift_x", _t) * S), roundf(at("shift_y", _t) * S))
	var own: Dictionary = Finisher.drawn()[_who]
	var leak: float = at("leak", _t)
	if leak > 0.0 and at("size", _t) > 0.0:
		var his := Transform2D(deg_to_rad(at("turn", _t)), Vector2.ONE * at("size", _t) * S, 0.0, Vector2(at("x", _t), at("y", _t)) * S + shake)
		for run: Array in own.get("leaks", []):  # from his picture's middle, and how long
			var from: Vector2 = (his * Vector2(run[0], run[1])).floor()
			var long := int(float(run[2]) * S * pow(leak, 1.5))
			for y in range(0, long, 4):  # it wavers a square
				_loose.draw_rect(Rect2(from + Vector2(int(1.4 * sin(y / 11.0 + float(run[0]))), y), Vector2(2 if y == 0 else 1, mini(4, long - y))), Color8(62, 6, 12) if y + 4 < long else Color8(128, 18, 21))
	var rags: Array = own.get("bits", []).filter(func(b: Array) -> bool: return b[0] != "bones.png")
	for burst: Array in [["fly", 8, Vector2(240, 150), 110.0], ["fly2", 12, Vector2(240, 138), 178.0]]:
		var k: float = at(burst[0], _t)
		if k <= 0.0 or k >= 1.0 or rags.is_empty():
			continue
		for i: int in int(burst[1]):
			var b: Array = rags[i % rags.size()]
			var a: float = i * TAU / float(burst[1]) + 0.35
			var size := Vector2(b[3], b[4])
			var to: Vector2 = (burst[2] + Vector2(cos(a) * 1.5, sin(a)) * (float(burst[3]) + 130.0 * k + i % 3 * 22)) * S + (shake if burst[0] == "fly" else Vector2.ZERO)
			_loose.draw_set_transform(to.round(), PI / 2.0 * floorf((a * 90.0 + _t * 22.0) / 90.0))  # by quarters: it stays on the grid
			_loose.draw_texture_rect_region(Finisher._art[b[0]], Rect2(-(size / 2.0).floor(), size), Rect2(Vector2(b[1], b[2]), size), Color(0.24, 0.12, 0.11))
	_loose.draw_set_transform(Vector2.ZERO)
