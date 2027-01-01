extends SceneTree
## Records the title's background fights (view/title_screen.gd; the owner: "record a real cpu fight to use", then "actual
## matches of level 9s"): real matches, level 9 CPU against level 9 CPU, played by the game's own sim and bots on the Causeway.
## For each pair it plays seeds until its time is up, picks the liveliest stretch in which both stay on the bridge, under the
## logo and alive, plays that match again with the game's own view, and writes down what the view shows of the stretch: every
## drawing from the back forward, wakes, shield bubbles. One stretch is one uncut piece of one match, at its own
## speed. Nothing is drawn here.
##   godot --headless --path . -s res://tools/art/ui/record_duel.gd -- stage=causeway cpu=1,2 players=2 lives=3 minutes=7
##   python -B tools/art/ui/pack_duel.py          cuts the pieces it names into art/ui/title/<pair>.png and .json
## Both again whenever a fighter's drawings or moves change. pair=monk,knight: only that one, a+b two; seed=7 from=600 length=1500: that
## stretch, unsearched. A new pair: a line in PAIRS here and in view/title_screen.gd.
## wake=900 need=bull_charge: every so many frames the first man's spirit animals have come as far as the last of them, as after three hits,
## and the stretch shows that move.
## lives=1 end=1: the stretch is the match's last, in which the first man wins by a finishing blow.

const PAIRS := ["legionary,huscarl", "ronin,immortal", "han_vanguard,chief", "impi,monk"]
const LEVEL := 9  # both CPUs
const LENGTHS := [1800, 1500, 1200]  # 30 s if there is one good enough, never under 20: longer ones come out coarse (pack_duel.py)
const ENDS := [1200, 960, 780, 660, 540]  # with end=: late in a match they are thrown high and far
const NEEDED := [1200, 960, 780]  # with need=: a rare move is worth a shorter fight
static var AT_ONCE := clampi(OS.get_processor_count(), 1, 3)  # matches searched side by side
const MATCH := 3 * 60 * 60
const STEP := 30  # frames between two stretches looked at
const IDLE := 100  # frames with no move begun and no blow: longer is a lull
const SIDE := 14.0  # world px both keep from the bridge's ends
const AFTER := 90  # frames after the win that still show: the pieces come to rest
const FALL := 170  # and before it, in which the beaten one may be anywhere
const MIDDLE := 130.0  # world px to each side of the middle: a fight that keeps there is the better one
const TOP := 100.0  # world y of the highest ground point: over it a head would reach the logo
const OUT := "res://build/duel_%s.json"
const S := Fighter.State
const SPECIALS: PackedStringArray = ["nspecial", "sspecial", "uspecial", "dspecial"]
enum Kind { PLAIN, LIT, STRIPE, GLOW, SPENT }  # which of the game's materials a piece has: TitleScreen.Duel.Kind

var game: Node2D
var cells: Array = []  # [picture, x, y, w, h, ground x, ground y in it, game px a texel, room for his shadow]
var _cell_at: Dictionary = {}
var tints: Array = []
var rules: Array = []  # the entries of content/move_fx.json that showed, as they were
var wakes: Array = []  # {side, points}: every joint a wake ever had
var floors: Array = []  # what blood lay on the floor, each time it changed: numbers in `stains`
var stains: Array = []  # [piece, ...]
var sheets := {}  # the fighters' own sheets that the bursts and wakes need: name -> its path
var chain := ""  # the fighter with a flying chain (ChainView), if one is in it
var _born := 0
var wake := int(_arg("wake", "-1"))
var ending := _arg("end", "") != ""
var _known: Array = []  # [MoveFx's wake, its number in `wakes`, its last joint]


func _initialize() -> void:
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	_run.call_deferred()


func _run() -> void:
	await process_frame  # the game's _ready has run: its sim and tuning exist
	FighterSelect.levels.fill(LEVEL)
	Finisher.force = ending
	if game.cpu_mode != Bot.Mode.FIGHT or not game._is_cpu(0) or not game._is_cpu(1):
		push_error("both have to be the CPU, fighting: cpu=1,2")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("res://build")
	var pairs: Array = _arg("pair", "").split("+") if _arg("pair", "") != "" else PAIRS
	for pair: String in pairs:
		var best := {score = -1.0}
		if _arg("from", "") != "":
			best = {score = 0.0, seed = int(_arg("seed", "1")), from = int(_arg("from", "0")), length = int(_arg("length", "1500"))}
			_start(pair, best.seed)
			for n in best.from + best.length:
				_wake(game.sim, n)
				_think(game.sim)
			best.sum = _sum(game.sim)
		else:
			var until: int = Time.get_ticks_msec() + int(float(_arg("minutes", "7")) * 60000.0)
			var s := 0
			while Time.get_ticks_msec() < until and s < int(_arg("seeds", "9999")):
				var threads: Array[Thread] = []
				for k in AT_ONCE:
					s += 1
					_start(pair, s)
					threads.append(Thread.new())
					threads[-1].start(_look_for.bind(game.sim, s))
				for t in threads:
					var got: Dictionary = t.wait_to_finish()
					print("  %s" % got)
					if got.score > best.score:
						best = got
		print("%s: %s" % [pair, best])
		if best.score >= 0.0:
			_record(pair, best)
	quit()


func _record(pair: String, best: Dictionary) -> void:
	for a: Array in [cells, tints, rules, wakes, _known, floors, stains]:
		a.clear()
	_cell_at.clear()
	sheets.clear()
	game.gore.clear()
	chain = ""
	_start(pair, best.seed)
	for n in best.from:
		_wake(game.sim, n)
		_step()
	var ticks: Array = []
	var shown := 0
	for n in best.length:
		_wake(game.sim, best.from + n)
		_step()
		shown += int(not game.finisher._show.is_empty())
		ticks.append(_seen())
	if ending:
		print("  finishing blow shown for %d ticks, winner %d" % [shown, game.sim.winner()])
	elif best.sum != _sum(game.sim):  # the match watched is the match found
		push_error("%s: the match did not play the same twice" % pair)
		return
	var file := FileAccess.open(OUT % pair.replace(",", "_"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"match": {"stage": game.stage_id, "seed": best.seed, "from": best.from, "levels": FighterSelect.levels.slice(0, 2)},
			"cells": cells, "tints": tints, "rules": rules, "wakes": wakes, "floors": floors, "stains": stains, "sheets": sheets, "chain": chain, "ticks": ticks}))
	print("  level %d v level %d, %d ticks, %d pieces" % [FighterSelect.levels[0], FighterSelect.levels[1], ticks.size(), cells.size()])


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
	game._draw_over()


## The match alone, one step on: main.gd _advance() without the view, which the sim never reads.
func _think(sim: Sim) -> void:
	var inputs := PackedInt32Array([0, 0])
	for i in 2:
		inputs[i] = Bot.think(sim, i, Bot.Mode.FIGHT, FighterSelect.levels[i])
	sim.step(inputs)


func _wake(sim: Sim, n: int) -> void:
	if wake > 0 and n % wake == 0:
		sim.fighters[0].charges = Fighter.CHARGES - 3


func _sum(sim: Sim) -> Array:
	return sim.fighters.map(func(f: Fighter) -> Array: return [f.x, f.y, f.state, f.state_frame, f.percent, f.lives])


## The liveliest stretch of `sim`, match `number`: {score, seed, from, length, sum, hits, lull, moves}. Every special each man shows
## counts most, then his other moves, the blows, the Shaolin's aura; a lull costs.
func _look_for(sim: Sim, number: int) -> Dictionary:
	var best := {score = -1.0, seed = number, longest = 0}
	var did: Array = []  # per frame: null when it may not be shown, else what began on it
	var sums: Array = []
	var last := ["", ""]
	for n in MATCH:
		_wake(sim, n)
		_think(sim)
		if sim.winner() != -1:
			best.won = sim.winner()
			if ending and sim.winner() == 0:
				for k in range(maxi(did.size() - FALL, 0), did.size()):
					if did[k] == null:
						did[k] = PackedStringArray()
				for k in AFTER:
					did.append(PackedStringArray())
					sums.append([])
				best.clean = did.size() - 1 - did.rfind(null)
			break
		var row := PackedStringArray()
		var fine := true
		for i in 2:
			var f: Fighter = sim.fighters[i]
			var at := Vector2(f.x, f.y) / Fighter.SUB
			fine = fine and f.state not in [S.OUT, S.RESPAWN] and at.x > SIDE and at.x < 480 - SIDE and at.y > (TOP if not ending else 80.0) and at.y < 201.0
			var now := ""
			if f.state in [S.ATTACK, S.AIR_ATTACK, S.SPECIAL] and f.move >= 0 and f.move < f._moves.names.size():
				now = "%d %s" % [i, f._moves.names[f.move]]
			if now != "" and now != last[i]:
				row.append(now)
			last[i] = now
			if absf(at.x - 240.0) > MIDDLE:
				row.append("aside")
			if Combat.aura(f.percent, f._t):
				row.append("aura")
		for e: Dictionary in sim.events:
			if e.type == "hit":
				row.append("hit")
		did.append(row if fine else null)
		sums.append(_sum(sim))
	var need := "" if _arg("need", "") == "" else "0 " + _arg("need", "")
	var run := 0
	for row: Variant in did:
		run = run + 1 if row != null else 0
		best.longest = maxi(best.longest, run)
	for length: int in ENDS if ending else LENGTHS if need == "" else NEEDED:
		for from in range(0, did.size() - length, STEP) if not ending else [did.size() - length]:
			if from < 0 or (ending and (sums.is_empty() or sums[-1] != [])):
				continue
			var part: Array = did.slice(from, from + length)
			if part.has(null):
				continue
			if need != "" and not part.slice(60, -120).any(func(row: PackedStringArray) -> bool: return row.has(need)):
				continue
			var got := _worth(part)
			if got.score > best.score:
				best.merge(got, true)
				best.merge({from = from, length = length, sum = sums[from + length - 1]}, true)
	return best


func _worth(part: Array) -> Dictionary:
	var moves := {}
	var hits := 0
	var aura := 0
	var aside := 0
	var quiet := 0
	var lull := 0
	for row: PackedStringArray in part:
		quiet += 1
		for w in row:
			if w == "aura":
				aura += 1
				continue
			if w == "aside":
				aside += 1
				continue
			quiet = 0
			if w == "hit":
				hits += 1
			else:
				moves[w] = moves.get(w, 0) + 1
		lull = maxi(lull, quiet)
	var score: float = minf(hits, 25) * 0.4 + (5.0 if aura > 120 else 0.0) - maxf(lull - IDLE, 0.0) * 0.1 + part.size() / 300.0 - 15.0 * aside / part.size()
	for m: String in moves:
		score += 8.0 if m.get_slice(" ", 1).trim_suffix("_air") in SPECIALS else 0.7
	return {score = score, hits = hits, lull = lull, aura = aura, moves = moves}


## What the game shows now, in its own order from the back forward: [pieces under the shield bubbles, pieces over them, the rest].
## The rest, only what there is: "wakes" [number, first joint, last, behind by, alive], "bursts", "bubbles".
func _seen() -> Array:
	var under: Array = []
	var over: Array = []
	var fx: Effects = game.effects
	var dark: Array = fx.dark()
	if not dark.is_empty():  # StageView.darken(): behind the floor, so nothing of it under the walking line
		var size: Vector2 = dark[0].get_size()
		var at: Vector2 = dark[1] * 2.0
		_piece(under, dark[0], Rect2(Vector2.ZERO, Vector2(size.x, minf(size.y, 400.0 - at.y + size.y / 2.0))), -size / 2.0, at, Vector2.ONE, 0.0, Color(1, 1, 1, dark[2]))
	_layers(true, under)
	_broken(-1, under)
	for i in 2:
		var p: FighterProps = game.props[i]
		if p != null and p.visible:
			_props(p, under)
	var order: Array = [game.frames[0], game.frames[1]]
	order.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.z_index < b.z_index)
	for n: FramePlayer in order:
		_broken(4 + game.frames.find(n), under)
		_man(n, under, Kind.LIT, true)
		_broken(game.frames.find(n), under)
	_torn(under, over)
	for i in 2:
		var p: FighterProps = game.props[i]
		if p != null:
			_props(p.front, under)
	for e: Dictionary in fx._fx:  # as Effects._draw(); a KO's burst never comes here
		var s: Dictionary = fx.sheets.get(e.get("sheet", e.kind), {})
		if s.is_empty() or e.kind == "truce_dark" or e.has("blast"):
			continue
		var k: int = fx._cell(e, s) if e.has("tail") else mini(int(e.age) / int(s.ticks), int(s.frames) - 1)
		var src := Rect2(Vector2(s.cell.x * k, s.cell.y * int(e.get("row", 0)) * (2 if s.under else 1)), s.cell)
		var size: Vector2 = Vector2(e.flip, 1.0) * fx.spark_scale(e) * float(e.get("scale", 1.0))
		if e.has("edge"):
			for o: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				_piece(over, s.tex, src, -s.anchor, e.at * 2.0 + (o * size).rotated(e.angle), size, e.angle, Color(Tempest.INK, Effects.DARK_EDGE))
		_piece(over, s.tex, src, -s.anchor, e.at * 2.0, size, e.angle, Color(e.colour, e.colour.a * float(s.alpha)))
	_layers(false, over)
	_drops(over)
	var rest := {}
	_lies(rest)
	_lights(rest)
	_moving(fx.moving, rest)
	_bubbles(rest)
	return [under, over, rest]


## All that FighterProps shows, in its own order; what has no light of the stage on it is no body of this world.
func _props(of: Node2D, to: Array) -> void:
	for n: Node in of.get_children():
		if n is FramePlayer:
			_man(n, to, Kind.LIT if (n.body.material as ShaderMaterial).get_shader_parameter("ambient") != null else Kind.PLAIN)


func _layers(back: bool, to: Array) -> void:  # as FxLayers._draw_on()
	var l: FxLayers = game.effects.layers
	for e: Dictionary in l._moves + l._live:
		if e.behind != back or not l.sheets.has(e.sheet):
			continue
		var s: Dictionary = l.sheets[e.sheet]
		var k: int = mini(l._stage(e), int(s.frames) - 1)
		_piece(to, s.tex, Rect2(Vector2(s.cell.x * k, s.cell.y * e.row), s.cell), -s.anchor, e.at * 2.0, Vector2(e.flip, 1.0) * game.effects.spark_scale(e), 0.0,
				Color(e.colour, e.strength[k] if k < e.strength.size() else 1.0))


func _broken(layer: int, to: Array) -> void:  # the floor round a man driven into it, as Buried._draw_on()
	for p: Array in game.effects.buried.pieces(layer):
		_piece(to, p[0], p[1], p[2], p[3] * 2.0, Vector2.ONE, p[4], p[5])


## The light the two throw (Lighting.attack_lights) and where a blow landed: the title's own Lighting plays them again.
func _lights(rest: Dictionary) -> void:
	for l: Dictionary in game.lighting.attack_lights(game.frames, game.sim).values():
		_add(rest, "lights", [l.src, roundi(l.at.x * 10.0), roundi(l.at.y * 10.0), (l.colour as Color).to_html(false), snappedf(l.strength, 0.001), l.reach, int(l.own), int(l.flicker)])
	for e: Dictionary in game.sim.events:
		if e.type == "hit" and int(e.get("damage", 0)) > 0:
			_add(rest, "hits", [int(e.get("x", 0)), int(e.get("y", 0)), int(e.damage), int(e.get("hitlag", 0))])


## The finishing blow's pieces as view/finisher.gd place() and _draw_air() have them. Not its liquid: each drop of it is a drawn one here;
## not what flies at the camera; for the six frames he hangs in two he is shown whole.
func _torn(under: Array, over: Array) -> void:
	var of: Finisher = game.finisher
	if of._show.is_empty():
		return
	var s: Dictionary = of._show
	if s.has("off") and s.chunks.is_empty():  # torn, and hidden for it
		var him: FramePlayer = game.frames[s.who]
		him.visible = true
		_man(him, over, Kind.LIT, true)
		him.visible = false
	for n: Node in s.node.get_children():
		if n is FramePlayer and n.visible:
			_man(n, over if n.z_index > Doll.Z_SPAN else under, Kind.LIT)
	for b: Dictionary in s.bits:
		_piece(over if b.hit > 0 else under, Finisher._art["guts.png"], b.cell, -(b.cell.size / 2.0).round(), (b.at * 2.0).round(), Vector2.ONE * Finisher.TEXEL,
				deg_to_rad(snappedf(b.turn, 30.0)), of._pale if b.bone else of._rush.tint)
	for one: Dictionary in s.sprays:
		var sheet: Dictionary = game.effects.sheets[one.sheet]
		var first: int = int(one.get("first", 0))
		var k: int = first + floori((s.clock - one.since) / sheet.ticks) if one.chunk >= 0 or s.flat < 0 or s.done == 2 else first + of._shown / int(sheet.ticks)
		if k >= first and k < sheet.frames:
			var mist: bool = one.sheet == "gore_mist"
			var at: Vector2 = s.chunks[one.chunk].at if one.chunk >= 0 else one.at + (s.way * (s.clock - one.since) * 1.5 if mist else Vector2.ZERO)
			_blood(over, sheet, k, 0, at * 2.0, Vector2(signf(s.way.x) if mist and s.way.x != 0.0 else float(one.get("side", 1.0)), 1.0), one.angle, one.get("tint", Color.WHITE))
	for d: Dictionary in s.drops:
		var sheet: Dictionary = game.effects.sheets.gore_splash if d.down else game.effects.sheets.gore_drops
		if d.down:
			_blood(over, sheet, int(d.some) * 7 % int(sheet.frames), 0, d.at * 2.0 + Vector2(0, d.off))
		else:
			_blood(over, sheet, clampi(int(d.v.length() / 9.0 * (sheet.frames - 1)), 0, sheet.frames - 1), 0, d.at * 2.0 + Vector2(0, d.off * minf(d.age / 20.0, 1.0)), Vector2.ONE, snappedf(d.v.angle() + Finisher.LEAN, PI / 12.0))


## The fight's blood as view/run_through.gd _draw() has it in the air ...
func _drops(to: Array) -> void:
	for of: RunThrough in [game.gore]:
		for s: Dictionary in of._sprays:
			var sheet: Dictionary = game.effects.sheets[s.sheet]
			_blood(to, sheet, int(s.age) / int(sheet.ticks), int(s.get("row", 0)), s.at * 2.0, Vector2(s.flip, s.get("flip_y", 1.0)), s.angle)
		for d: Dictionary in of._drops:
			if int(d.get("wait", 0)) > 0:
				continue
			if d.has("cell"):
				_blood(to, game.effects.sheets.gore_bits, d.cell, 0, d.at * 2.0)
				continue
			var sheet: Dictionary = game.effects.sheets.gore_splash if d.down else game.effects.sheets.gore_drops
			var k: int = int(d.some) * 7 % int(sheet.frames) if d.down else clampi(int(d.v.length() / 9.0 * (sheet.frames - 1)) + int(d.some) % 2, 0, sheet.frames - 1)
			_blood(to, sheet, k, 0, (d.at + Vector2(0, d.off / 2.0 * (1.0 if d.down else minf(d.age / 20.0, 1.0)))) * 2.0, Vector2.ONE, 0.0 if d.down else snappedf(d.v.angle() + Finisher.LEAN, PI / 12.0))


## ... and as view/gore.gd _draw_low() has it on the floor, in coarse steps of drying, so that it changes seldom. Not what falls in the water.
func _lies(rest: Dictionary) -> void:
	var g: Gore = game.gore
	var now: Array = []
	for m: Dictionary in g.marks:
		if m.on != 0 or m.age < 0 or not game.effects.sheets.has(m.sheet):
			continue
		var dry := snappedf(lerpf(1.0, 0.62, clampf(m.age / float(Gore.DRY), 0.0, 1.0)), 0.05)
		var left := snappedf(m.get("faint", 1.0) * (1.0 - m.gone / float(Gore.FADE)) * (1.0 - clampf((m.age - Gore.WASH[0]) / float(Gore.WASH[1] - Gore.WASH[0]), 0.0, 1.0)), 0.1)
		var at := Vector2(m.x + g._stage.surface_end(0, -1) / float(Fighter.SUB), g._stage.surface_y(0) / float(Fighter.SUB)) * 2.0 + Vector2(0, m.off)
		var one: Array = []
		_blood(one, game.effects.sheets[m.sheet], m.cell, mini(m.age / FloorBlood.GROW, 3) if m.sheet != "gore_bits" else 0, at, Vector2(m.flip, 1.0), 0.0, Color(dry, dry, dry, left))
		if not stains.has(one[0]):
			stains.append(one[0])
		now.append(stains.find(one[0]))
	if floors.is_empty() or floors[-1] != now:
		floors.append(now)
	rest["floor"] = floors.size() - 1


func _blood(to: Array, s: Dictionary, k: int, row: int, at: Vector2, flip := Vector2.ONE, turn := 0.0, tint := Color.WHITE) -> void:
	_piece(to, s.tex, Rect2(Vector2(k, row) * s.cell, s.cell), -s.anchor, at.round(), flip * Finisher.TEXEL, turn, tint)


func _add(rest: Dictionary, key: String, what: Array) -> void:
	if not rest.has(key):
		rest[key] = []
	rest[key].append(what)


## What MoveFx draws: the title hands the same wakes and bursts to a MoveFx of its own, which draws them (TitleScreen.Duel).
func _moving(m: MoveFx, rest: Dictionary) -> void:
	rest["men"] = m._men.map(func(p: Vector2) -> Array: return [snappedf(p.x, 0.05), snappedf(p.y, 0.05)])
	for w: Dictionary in m._wakes.values():
		var own: Array = []
		for k: Array in _known:
			if is_same(k[0], w):
				own = k
		if own.is_empty():
			own = [w, wakes.size(), null]
			_known.append(own)
			wakes.append({"side": w.side, "points": []})
		var points: Array = wakes[own[1]].points
		for k in range(w.points.rfind(own[2]) + 1 if own[2] != null else 0, w.points.size()):
			var p: Vector3 = w.points[k]
			points.append([roundi(p.x * 20), roundi(p.y * 20), int(p.z)])
			own[2] = p
		_add(rest, "wakes", [own[1], points.size() - w.points.size(), points.size(), w.off, int(w.live), _rule(w.rule)])
	for b: Dictionary in m._bursts:
		if b.has("way"):  # drawn meanwhile: not in this tool
			push_error("a spirit animal was drawn while it was recorded")
		var more := {}  # what only some have, and how MoveFx knows it again from one tick to the next
		for key: String in ["row", "big", "left", "handed", "reach"]:
			if b.has(key):
				more[key] = snappedf(b[key], 0.001)
		if b.rule.has("spirit") or b.rule.has("grains"):
			if not b.has("said") or absi(b.age - b.said[1]) > 1:  # it broke up: its way begins anew
				_born += 1
				b.said = [_born, b.age]
			b.said[1] = b.age
			more.merge({"n": b.said[0], "id": b.id, "who": b.who})
			if b.has("rest"):
				more.rest = [snappedf(b.rest.x, 0.01), snappedf(b.rest.y, 0.01)]
		_add(rest, "bursts", [_rule(b.rule), roundi(b.at.x * 20), roundi(b.at.y * 20), b.side, b.age, b.colour.to_html(), roundi(float(b.get("turn", b.rule.get("turn", 0.0)))), int(b.get("over", false)), b.get("frame", -1)] + ([more] if not more.is_empty() else []))


func _rule(r: Dictionary) -> int:
	var s: Dictionary = game.effects.moving.sheets.get(r.sheet, {})
	if s.get("who", "") != "":
		sheets[r.sheet] = s.path
	if not rules.has(r):
		rules.append(r)
	return rules.find(r)


func _bubbles(rest: Dictionary) -> void:
	for b: ColorRect in game.bubbles:
		if not b.visible:
			continue
		var m := b.material as ShaderMaterial
		var says := {}
		for key: String in ["px", "health", "tick", "age", "hit_age"]:
			says[key] = snappedf(m.get_shader_parameter(key), 0.001)
		var c: Vector3 = m.get_shader_parameter("colour")
		var d: Variant = m.get_shader_parameter("hit_dir")
		_add(rest, "bubbles", [b.position.x, b.position.y, b.size.x, says, [c.x, c.y, c.z], [d.x, d.y] if d != null else [1, 0]])


## A FramePlayer as it stands, with all that hangs on it: the aura's edge and far strips, the far half of his slash, he, his
## stripes, the aura's near strips, his slash. `fighter`: he casts a shadow and can be stuck in the floor.
func _man(n: FramePlayer, to: Array, kind := Kind.PLAIN, fighter := false) -> void:
	if not n.visible or n.body.texture == null:
		return
	var b: Sprite2D = n.body
	var zoom: float = 1.0 if b == n else b.scale.y
	var a: Aura = n.aura if n.aura != null and n.aura.visible else null
	if a != null:
		var m := a._glow.material as ShaderMaterial
		_piece(to, b.texture, b.region_rect, b.offset, n.position, n.scale * zoom, n.rotation, n.modulate, zoom, fighter,
				[Kind.GLOW, snappedf(m.get_shader_parameter("line"), 0.001), snappedf(m.get_shader_parameter("shine"), 0.001)])
		_strips(a, n, true, to)
	_slash(n, n.back, to)
	var says: Array = [] if kind == Kind.PLAIN else [kind, 0, 0]
	if fighter:
		var m := b.material as ShaderMaterial
		var sunk: Variant = m.get_shader_parameter("sunk")
		says = [kind, 0, sunk if sunk != null else 0]
	var c: Node2D = n.get("chain")
	if c != null and c.visible:  # it hangs on his piece: ChainView's row and where its ball is
		chain = n.warrior
		says.append([c._row, snappedf(c._ball.x, 0.1), snappedf(c._ball.y, 0.1)])
	_piece(to, b.texture, b.region_rect, b.offset, n.position, n.scale * zoom, n.rotation, n.modulate, zoom, fighter, says)
	if n.stripes != null:
		for s: Sprite2D in n.stripes.get_children():
			if s.visible:
				_piece(to, s.texture, s.region_rect, s.offset, n.position, n.scale * zoom, n.rotation, n.modulate, zoom, false,
						[Kind.SPENT, n.stripes._age, 0] if s.material == n.stripes._spend else [Kind.STRIPE, 0, says[2]])
	if a != null:
		_strips(a, n, false, to)
	_slash(n, n.slash, to)


func _slash(n: FramePlayer, s: Sprite2D, to: Array) -> void:
	if s != null and s.visible:  # his own tint and blink are undone on it (FramePlayer.slash_untinted)
		_piece(to, s.texture, s.region_rect, s.offset, n.position, n.scale * s.scale, n.rotation, s.self_modulate)


func _strips(a: Aura, n: FramePlayer, behind: bool, to: Array) -> void:  # as Aura._draw_on(); its node undoes his facing
	for s: Dictionary in a._strips:
		if s.behind == behind:
			_piece(to, Aura.SHEET, Rect2(Vector2(s.cell, int(behind)) * Aura.CELL, Aura.CELL), -Aura.CELL / 2.0, n.position + s.at, Vector2.ONE * s.art, 0.0,
					Color(n.modulate, n.modulate.a * s.strength))


## One piece: [cell, x, y (view px x10), scale x, scale y (x1000), turn (x100), tint], then `says`: its Kind and that one's two numbers
## (LIT: on the ground, stuck so deep; GLOW: its line, its shine; SPENT: its age).
func _piece(to: Array, tex: Texture2D, src: Rect2, off: Vector2, at: Vector2, size: Vector2, turn: float, tint: Color, zoom := 1.0, room := false, says: Array = []) -> void:
	if tex is AtlasTexture:  # the blood's sheets lie in one picture
		src.position += tex.region.position
		tex = tex.atlas
	var cell := [tex.resource_path, int(src.position.x), int(src.position.y), int(src.size.x), int(src.size.y), -off.x, -off.y, zoom, int(room)]
	var key := str(cell)
	if not _cell_at.has(key):
		_cell_at[key] = cells.size()
		cells.append(cell)
	var hex := tint.to_html()
	if not tints.has(hex):
		tints.append(hex)
	to.append([_cell_at[key], roundi(at.x * 10), roundi(at.y * 10), roundi(size.x * 1000), roundi(size.y * 1000), roundi(turn * 100), tints.find(hex)] + says)
