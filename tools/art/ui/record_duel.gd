extends SceneTree
## Records the title's background fights (view/title_screen.gd; the owner: "record a real cpu fight to use", "the new
## fighters fighting each other"): real CPU matches, played by the game's own sim and bots on the Causeway. For each pair it
## plays seeds until it has a lively stretch of LENGTH frames in which both stay on the bridge, under the logo and alive,
## and writes down what view/main.gd shows of it: fighters, slashes, thrown things, ancestors, sparks, dust. Nothing is drawn here.
##   godot --headless --path . -s res://tools/art/ui/record_duel.gd -- stage=causeway cpu=1,2 lives=3 seed=1 seeds=40
##   python -B tools/art/ui/pack_duel.py          cuts the pieces it names into art/ui/title/<pair>.png and .json
## Both again whenever a fighter's drawings or moves change. pair=monk,knight: only that one.

const PAIRS := ["chief,huscarl", "monk,knight"]
const LENGTH := 960  # 16 s
const MATCH := 40 * 60
const SIDE := 14.0  # world px both keep from the bridge's ends
const TOP := 100.0  # world y of the highest ground point: over it a head would reach the logo
const OUT := "res://build/duel_%s.json"
const S := Fighter.State

var game: Node2D
var cells: Array = []  # [picture, x, y, w, h, ground x, ground y in it, game px a texel, lit]
var _cell_at: Dictionary = {}
var tints: Array = []


func _initialize() -> void:
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	_run.call_deferred()


func _run() -> void:
	await process_frame  # the game's _ready has run: its sim and tuning exist
	FighterSelect.levels.fill(9)
	var seeds := int(_arg("seeds", "40"))
	DirAccess.make_dir_recursive_absolute("res://build")
	for pair: String in ([_arg("pair", "")] if _arg("pair", "") != "" else PAIRS):
		var best := {score = -1.0}
		for s in range(1, seeds + 1):
			var got := _look_for(pair, s)
			print("  %s" % got)
			if got.score > best.score:
				best = got
		print("%s: %s" % [pair, best])
		if best.score < 0.0:
			continue
		cells.clear()
		_cell_at.clear()
		tints.clear()
		_start(pair, best.seed)
		for n in best.from:
			_step()
		var ticks: Array = []
		for n in LENGTH:
			_step()
			ticks.append(_seen())
		var file := FileAccess.open(OUT % pair.replace(",", "_"), FileAccess.WRITE)
		file.store_string(JSON.stringify({"cells": cells, "tints": tints, "ticks": ticks}))
		print("  %d ticks, %d pieces" % [ticks.size(), cells.size()])
	quit()


func _arg(key: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return a.get_slice("=", 1)
	return other


func _start(pair: String, number: int) -> void:
	var who := pair.split(",")
	game.picks = PackedStringArray([who[0], who[1], who[0], who[1]])
	game.seed_value = number
	game._restart()
	game.effects.clear()
	game.sim.start_left = 0


func _step() -> void:
	game._advance()
	for i in 2:
		game._place(i)


## The liveliest stretch of match `number`: {score, seed, from, moves}. A move counts once for each fighter, a special three times.
func _look_for(pair: String, number: int) -> Dictionary:
	_start(pair, number)
	var did: Array = []  # per frame: null when it may not be shown, else what began on it
	var last := ["", ""]
	for n in MATCH:
		_step()
		if game.sim.winner() != -1:
			break
		var row := PackedStringArray()
		var fine := true
		for i in 2:
			var f: Fighter = game.sim.fighters[i]
			var at := Vector2(f.x, f.y) / Fighter.SUB
			fine = fine and f.state not in [S.OUT, S.RESPAWN] and at.x > SIDE and at.x < 480 - SIDE and at.y > TOP and at.y < 201.0
			var now := ""
			if f.state in [S.ATTACK, S.AIR_ATTACK, S.SPECIAL] and f.move >= 0:
				now = f._moves.names[f.move]
			if now != "" and now != last[i]:
				row.append("%d %s%s" % [i, "*" if f.state == S.SPECIAL else "", now])
			last[i] = now
		for e: Dictionary in game.sim.events:
			if e.type == "hit":
				row.append("hit")
		did.append(row if fine else null)
	var best := {score = -1.0, seed = number, from = 0}
	var run := 0
	for row: Variant in did:
		run = run + 1 if row != null else 0
		best.longest = maxi(best.get("longest", 0), run)
	for from in range(0, did.size() - LENGTH, 30):
		var part: Array = did.slice(from, from + LENGTH)
		if part.has(null):
			continue
		var moves := {}
		var hits := 0
		for row: PackedStringArray in part:
			for w in row:
				if w == "hit":
					hits += 1
				else:
					moves[w] = true
		var each := [0.0, 0.0]
		for m: String in moves:
			each[int(m[0])] += 3.0 if "*" in m else 1.0
		var score: float = minf(each[0], each[1]) * 2.0 + maxf(each[0], each[1]) + minf(hits, 14)
		if score > best.score:
			best = {longest = best.longest, score = score, seed = number, from = from, hits = hits, moves = moves.keys()}
	return best


## What the game shows now: [behind the fighters, the fighters, before them], each a list of pieces from the back forward.
func _seen() -> Array:
	var behind: Array = []
	var men: Array = []
	var front: Array = []
	_layers(true, behind)
	for i in 2:
		var p: FighterProps = game.props[i]
		if p != null and p.visible:
			for n: FramePlayer in [p.back, p._arm]:
				_man(n, behind, behind)
	var order: Array = [game.frames[0], game.frames[1]]
	order.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.z_index < b.z_index)
	for n: FramePlayer in order:
		_man(n, men, front, true)
	for i in 2:
		var p: FighterProps = game.props[i]
		if p == null:
			continue
		if p._rope.size() > 1:
			front.append(Array(p._rope).map(func(v: Vector2) -> Array: return [roundi(v.x), roundi(v.y)]))  # a line, not a piece
		for n: FramePlayer in [p._hook, p._loose]:
			_man(n, front, front)
	var fx: Effects = game.effects
	for e: Dictionary in fx._fx:  # as Effects._draw(); a KO's burst never comes here
		var s: Dictionary = fx.sheets.get(e.get("sheet", e.kind), {})
		if s.is_empty() or e.kind == "truce_dark" or e.has("aim"):
			continue
		var k: int = fx._cell(e, s) if e.has("tail") else mini(int(e.age) / int(s.ticks), int(s.frames) - 1)
		var y: float = s.cell.y * int(e.get("row", 0)) * (2 if s.under else 1)
		var big: float = fx.spark_scale(e) * float(e.get("scale", 1.0))
		_piece(front, s.tex, Rect2(Vector2(s.cell.x * k, y), s.cell), -s.anchor, e.at * 2.0, Vector2(e.flip * big, big), e.angle, Color(e.colour, e.colour.a * float(s.alpha)))
	_layers(false, front)
	return [behind, men, front]


func _layers(back: bool, to: Array) -> void:  # as FxLayers._draw_on()
	var l: FxLayers = game.effects.layers
	for e: Dictionary in l._moves + l._live:
		if e.behind != back or not l.sheets.has(e.sheet):
			continue
		var s: Dictionary = l.sheets[e.sheet]
		var k: int = mini(l._stage(e), int(s.frames) - 1)
		_piece(to, s.tex, Rect2(Vector2(s.cell.x * k, s.cell.y * e.row), s.cell), -s.anchor, e.at * 2.0, Vector2(e.flip, 1.0), 0.0,
				Color(e.colour, e.strength[k] if k < e.strength.size() else 1.0))


## A FramePlayer as it stands: his drawing to `to`, his slash to `over`.
func _man(n: FramePlayer, to: Array, over: Array, lit := false) -> void:
	if not n.visible or n.body.texture == null:
		return
	var b: Sprite2D = n.body
	var zoom: float = 1.0 if b == n else b.scale.y
	_piece(to, b.texture, b.region_rect, b.offset, n.position, n.scale * zoom, n.rotation, n.modulate, zoom, lit)
	if n.slash != null and n.slash.visible:
		_piece(over, n.slash.texture, n.slash.region_rect, n.slash.offset, n.position, n.scale, n.rotation, Color.WHITE)


## One piece: [cell, x, y (view px x10), scale x, scale y (x1000), turn (x100), tint].
func _piece(to: Array, tex: Texture2D, src: Rect2, off: Vector2, at: Vector2, size: Vector2, turn: float, tint: Color, zoom := 1.0, lit := false) -> void:
	var cell := [tex.resource_path, int(src.position.x), int(src.position.y), int(src.size.x), int(src.size.y), -off.x, -off.y, zoom, int(lit)]
	var key := str(cell)
	if not _cell_at.has(key):
		_cell_at[key] = cells.size()
		cells.append(cell)
	var hex := tint.to_html()
	if not tints.has(hex):
		tints.append(hex)
	to.append([_cell_at[key], roundi(at.x * 10), roundi(at.y * 10), roundi(size.x * 1000), roundi(size.y * 1000), roundi(turn * 100), tints.find(hex)])
