class_name Decisive
extends Node2D
## Very rarely, the knockout that ends a close match: he is thrown against the screen, dragged down it, and his body scrapes
## DECISIVE VICTORY out of the blood; then the words hit the same glass. Then the results. main.gd owns one and steps it.
## View only. Its pictures and the sample clips: redesigns/finisher/decisive/round5 (bake.py, film.py).

const SHADER := preload("res://art/shaders/decisive.gdshader")
const FILES := {"blood": "decisive_blood.png", "map": "decisive_map.png", "words": "decisive_words.png"}  # in Finisher.PATH, by the shader's names
const HIS := "decisive_%s.png"  # the loser's body; a fighter without one gets the usual finishing blow
const S := 2.0 / 3.0  # squares of the grid a px of the table
const HITS := 96  # he is on the glass
const SLIPS := 145
const BAM := 190  # the words are
const LONG := 300  # then the results
const SOUNDS := [[0, "show_wha", 12.0], [BAM, "show_bam", 12.0]]  # frame, sound, dB: his way to the glass and down it, the words. Only in an export (Sfx.OWN)
const STAND_INS := [[0, "ko", 0.0], [HITS - 6, "whiff_heavy", 2.0], [HITS, "ko", 0.0], [HITS, "body_fall", 4.0], [BAM, "ko", 2.0], [BAM + 6, "ko_crowd", 0.0]]  # without those files
## Every value by frame: [frame, value], straight from one to the next, or by a power (a third number: over 1 slow at first);
## before the first and after the last it stays. The screen is 480 x 270 here, drawn on a grid of 320 x 180. Each is the shader's k_ of that name, but
## leak (the blood out of his face), hang (drops in the air round him), fly and fly2 (rags thrown past the edges at the two blows).
const TABLE := {
	"dark": [[0, 0], [42, 0.6], [93, 0.88], [96, 0.97]],
	"hang": [[36, 0], [93, 1], [97, 5]],
	"x": [[36, 240], [145, 240], [146, 241], [160, 292, 2.4]],
	"y": [[36, 14], [93, 112, 1.3], [94, 150], [95, 196], [96, 226], [144, 233], [146, 236], [160, 600, 2.4]],
	"size": [[36, 0], [37, 0.07], [93, 0.46, 1.7], [94, 0.6], [95, 0.9], [96, 1.16], [97, 1.04], [98, 1.06], [100, 1], [160, 1], [161, 0]],
	"wide": [[96, 1], [97, 1.08], [100, 1]],
	"high": [[96, 1], [97, 0.96], [100, 1]],
	"turn": [[36, -62], [93, -26], [96, -8], [97, -7], [144, -7], [146, -5], [160, 14, 1.8]],
	"lit": [[37, 0.3], [93, 0.72], [96, 1.08], [145, 1], [160, 0.8]],
	"soak": [[96, 0.36], [144, 0.62]],
	"leak": [[97, 0], [144, 1.05], [156, 1.3]],
	"splash": [[96, 0], [97, 1]],
	"fill": [[98, 0.08], [112, 0.4, 0.8], [144, 1]],
	"flow": [[97, 0.1], [300, 2]],
	"over": [[96, 0], [97, 1], [145, 1], [150, 0]],
	"fly": [[96, 0], [102, 1, 0.7]],
	"wipe": [[146, -40], [160, 330, 2.4]],
	"dim": [[96, 1], [158, 1], [162, 0.2], [165, 0.04], [189, 0.04], [190, 0.72], [196, 0.62], [230, 0.48]],
	"word": [[187, 1], [188, 1.08], [195, 1.08], [196, 1]],
	"up": [[187, 0], [188, 1]],
	"push": [[188, 1.9], [189, 1.35], [190, 1], [203, 1], [204, 1.035], [208, 1], [212, 1], [298, 1.07]],
	"band": [[212, -60], [234, 640, 1.2]],
	"drip": [[196, 0], [300, 2.9]],
	"burst": [[189, 0], [190, 0.92], [191, 1.06], [196, 1.2], [203, 1.23], [204, 1.31], [300, 1.5, 0.7]],
	"burst_a": [[189, 0], [190, 1], [215, 1], [290, 0.4]],
	"fly2": [[189, 0], [197, 1, 0.7]],
	"drain": [[240, 0], [274, 1, 0.6]],
	"close": [[289, 0], [298, 1, 1.5]],
	"shift_y": [[95, 0], [96, 12], [97, -10], [98, 8], [99, -6], [100, 4.5], [101, -3], [102, 1.5], [103, 0], [145, 0], [146, 1], [147, -1.5], [148, 1.5], [149, -1], [150, 1.5], [151, -1.5], [152, 1], [153, 1], [154, -1.5], [155, 1.5], [156, -1], [157, 1.5], [158, -1.5], [160, 0], [189, 0], [190, 15], [191, -13], [192, 10], [193, -8], [194, 6], [195, -4.5], [196, 3], [197, -1.5], [198, 0], [203, 0], [204, 7], [205, -6], [206, 4], [207, -3], [208, 1.5], [209, 0]],
	"shift_x": [[95, 0], [96, 2], [97, -4], [98, 3], [99, -2], [100, 1], [101, 0], [189, 0], [190, -3], [191, 6], [192, -5], [193, 3.5], [194, -2], [195, 1], [196, 0], [203, 0], [204, 2], [205, -2], [206, 1], [207, 0]],
	"locked": [[190, 0], [191, 1], [195, 1], [196, 0]],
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
## A row of finish.json with "decisive": false (his body on the glass is still to be drawn) gets the normal end.
static func due(sim: Sim, who: int) -> bool:
	var kind: String = Finisher._name(sim, who)
	if not Finisher.shows() or Training.on or sim.start_lives < 2 or not sim.rules.mode in [MatchRules.Mode.STOCK, MatchRules.Mode.LINEUP] or not Finisher.drawn().has(kind) or not Finisher.drawn()[kind].get("decisive", true) or not ResourceLoader.exists(Finisher.PATH + HIS % kind):
		return false
	for i in sim.fighters.size():
		if i != who and sim.fighters[i].lives > 1:
			return false
	return force or posmod(hash([sim.rng.state, who, "decisive"]), 100) < int(Finisher.drawn().get("chance", {}).get("decisive", 0))


func clear() -> void:
	if _f >= 0:
		for cue: Array in SOUNDS:
			fx.sound.stop(cue[1])
		Music.silence(0.0)
	_f = -1
	_heard = 0
	_layer.visible = false


## Its pictures and fighter `who`'s, one a call, before the fight; false once all are there.
static func _t_warm_next(who: String) -> bool:
	for file: String in FILES.values() + [HIS % who]:
		if not Finisher._art.has(file) and ResourceLoader.exists(Finisher.PATH + file):
			if Ahead.come(Finisher.PATH + file):
				Finisher._art[file] = preload("res://view/_probe.gd").got(Finisher.PATH + file)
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
func _t_step(events: Array[Dictionary], sim: Sim) -> void:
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


func _t__start(e: Dictionary, sim: Sim) -> void:
	_f = int(e.get("f", sim.frame - 1))
	_who = Finisher._name(sim, int(e.player))
	Music.silence(LONG / 60.0)
	while Finisher.warm_next(_who) or warm_next(_who):  # read before the countdown (main.gd _warm_next): nothing is left here
		pass
	for key: String in FILES:
		_ink.set_shader_parameter(key, Finisher._art[FILES[key]])
	_ink.set_shader_parameter("body", Finisher._art[HIS % _who])


## Every drawn frame.
func _t_place(sim: Sim) -> void:
	_layer.visible = _f >= 0
	if _f < 0:
		return
	_t = sim.frame - _f
	for key: String in TABLE:
		if not key in ["leak", "hang", "fly", "fly2"]:
			var v: float = at(key, _t)
			_ink.set_shader_parameter("k_" + key, roundf(v * S) if key.begins_with("shift") else v)
	_loose.queue_redraw()


## The camera behind the blood: the winner stands under the words when it runs off.
func _t_frame(camera: FightCamera, sim: Sim) -> void:
	if _f < 0 or sim.winner() < 0 or sim.frame - _f <= HITS:
		return
	var size: Vector2 = FightCamera.FRAME.size * camera.widest() / FightCamera.FRAME.size.x
	var him: Vector2 = camera._centre(sim, sim.winner())
	camera.view = Rect2(clampf(him.x - size.x / 2.0, camera.span.position.x, camera.span.end.x - size.x), him.y - size.y * 0.86, size.x, size.y)
	_ink.set_shader_parameter("him", (him.x - camera.view.position.x) / size.x * 480.0)


func _t__draw_loose() -> void:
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
	var hang: float = at("hang", _t)
	if hang > 0.0 and hang < 5.0:
		for i in 26:
			var turn: float = i * 2.39996
			var far: float = (50.0 + i * i * 7 % 113) * (0.35 + 0.65 * hang)
			var n := 1 + int(i % 5 * minf(hang, 1.5))
			var drop: Vector2 = ((Vector2(240, 120) + Vector2(cos(turn) * 1.4, sin(turn)) * far) * S).floor()
			_loose.draw_rect(Rect2(drop, Vector2(n, n + n / 2)), Color8(92, 10, 16))
			if n > 2:
				_loose.draw_rect(Rect2(drop, Vector2(n - 2, 1)), Color8(172, 38, 34))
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


func step(events: Array[Dictionary], sim: Sim) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_step(events, sim)
	preload("res://view/_probe.gd").add("decisive.step", Time.get_ticks_usec() - _t0)


func place(sim: Sim) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_place(sim)
	preload("res://view/_probe.gd").add("decisive.place", Time.get_ticks_usec() - _t0)


func _start(e: Dictionary, sim: Sim) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__start(e, sim)
	preload("res://view/_probe.gd").add("decisive._start", Time.get_ticks_usec() - _t0)


func frame(camera: FightCamera, sim: Sim) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_frame(camera, sim)
	preload("res://view/_probe.gd").add("decisive.frame", Time.get_ticks_usec() - _t0)


func _draw_loose() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__draw_loose()
	preload("res://view/_probe.gd").add("decisive._draw_loose", Time.get_ticks_usec() - _t0)


static func warm_next(who: String) -> bool:
	var _t0 := Time.get_ticks_usec()
	var _r: bool = _t_warm_next(who)
	preload("res://view/_probe.gd").add("decisive.warm_next", Time.get_ticks_usec() - _t0)
	return _r
