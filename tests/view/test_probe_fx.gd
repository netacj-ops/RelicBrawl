extends GutTest
## The hand-drawn layers (view/fx_layers.gd, content/fx_layers.json): a move's own, what a blow knocks loose and the
## trail of a launch. The pictures here are stand-ins, so the tests run before and after the art is there.

const S := Fighter.State
const SUB := Fighter.SUB
const NONE: Array[Dictionary] = []

var _missing := PackedStringArray()  # sheets a test leaves out


func _names(rules: Dictionary) -> Dictionary:
	var out := {}  # sheet -> how many drawings its rule times
	for move: String in rules.moves:
		for r: Dictionary in rules.moves[move]:
			out[r.sheet] = r.ticks.size() - 1
	for n: String in rules.hits:
		out[n] = rules.hits[n].ticks.size() - 1
	for r: Dictionary in rules.trail.sheets:
		out[r.sheet] = r.ticks.size() - 1
	return out


func _effects(names: PackedStringArray) -> Effects:
	var fx := Effects.new()
	var colours: Array[Color] = [Color.RED, Color.BLUE, Color.GREEN, Color.YELLOW]
	fx.colours = colours
	fx.names = names
	fx.layers.rules = JSON.parse_string(FileAccess.get_file_as_string(FxLayers.RULES))  # with those still switched off
	fx.layers.sheets.clear()
	var tex := PlaceholderTexture2D.new()
	tex.size = Vector2(60, 90)
	var all := _names(fx.layers.rules)
	for n: String in all:
		if not _missing.has(n):
			fx.layers.sheets[n] = {tex = tex, cell = Vector2(10, 10), frames = all[n], anchor = Vector2(0, 5), rows = 9, angles = [-90, -45, 0, 15, 40, 90]}
	add_child_autofree(fx)
	return fx


func _sim(names: PackedStringArray) -> Sim:
	var sim := Sim.new(names.size(), 1, 3, Tuning.new(), null, names)
	for i in names.size():
		sim.fighters[i].spawn(150 + i * 40, 200)
		sim.fighters[i].ground = 0
		sim.fighters[i].state = S.IDLE
	return sim


func _one(e: Dictionary) -> Array[Dictionary]:
	var events: Array[Dictionary] = [e]
	return events


func _blow(sim: Sim, move: String, kb: int, extra := {}) -> Array[Dictionary]:
	var e := {"type": "hit", "attacker": 0, "target": 1, "x": 180 * SUB, "y": 180 * SUB, "damage": 100, "kb": kb, "angle": 4500,
		"hitlag": 10, "move": sim.fighters[0]._moves.names.find(move), "tumble": false, "tags": PackedStringArray()}
	e.merge(extra, true)
	return _one(e)


func _do(f: Fighter, move: String, at: int) -> void:
	f.move = f._moves.names.find(move)
	f.state = S.SPECIAL if f._moves.get_move(f.move).kind == Moves.Kind.SPECIAL else S.ATTACK
	f.state_frame = at


func _live(fx: Effects) -> Array:
	return fx.layers._live.map(func(l: Dictionary) -> String: return l.sheet)


func _own(fx: Effects) -> Array:
	return fx.layers._moves.map(func(l: Dictionary) -> String: return l.sheet)


func _fly(g: Fighter, speed := 9 * SUB) -> void:
	g.state = S.TUMBLE
	g.stun = 60
	g.launched = 1
	g.kb_speed = speed
	g.ground = -1


func _flight(fx: Effects, sim: Sim, per: Vector2i, n: int) -> Array:
	var g: Fighter = sim.fighters[1]
	var most := 0
	for k in n:
		g.x += per.x
		g.y += per.y
		fx.step(NONE, sim.fighters)
		var pieces := fx.layers._live.filter(func(l: Dictionary) -> bool: return l.has("trail"))
		most = maxi(most, pieces.size())
		for p: Dictionary in pieces:
			assert_true(p.behind, "behind all fighters")
			if p.age == 0:
				assert_gte((Vector2(g.x, g.y - Fighter.HEIGHT / 2) / SUB).distance_to(p.at), 16.99, "34 art px past its middle")
	return [_live(fx).filter(func(s: String) -> bool: return s.begins_with("T")), most]




func _run_seed(s: int) -> void:
	var names := PackedStringArray(["knight", "ronin"])
	var fx := _effects(names)
	var hub := LoopbackTransport.hub(13, 4, 3, 150)
	var peers: Array[Rollback] = []
	var nets: Array[LoopbackTransport] = []
	for p in 2:
		peers.append(Rollback.new(Sim.new(2, s, 3, Tuning.new(), null, names), p, 1))
		peers[p].bot = Bot.think.bind(Bot.Mode.FIGHT)
		nets.append(LoopbackTransport.new(hub, p))
	var gone := {}
	var took := 0  # layers up as their hit was taken back
	var bad := []
	for t in 2400:
		LoopbackTransport.step(hub)
		for p in 2:
			for m: Array in nets[p].poll():
				peers[p].read_packet(m[0], m[1])
			peers[p].tick(Bot.think(peers[p].sim, p, Bot.Mode.FIGHT))
			nets[p].send(1 - p, peers[p].make_packet(1 - p))
		var sim: Sim = peers[0].sim
		var events := peers[0].take_events()
		for e in events:
			gone.erase(e.key)
		fx.stage = sim.stage
		fx.finish_hold = sim.finish_hold
		fx.step(events, sim.fighters, sim.frame)
		var back := peers[0].take_withdrawn()
		took += fx.layers._live.filter(func(l: Dictionary) -> bool: return back.has(l.key)).size()
		fx.withdraw(back)
		for key: String in back:
			gone[key] = true
		var seen := {}
		for l in fx.layers._live:
			if gone.has(l.key):
				bad.append("left behind: %s" % l)
			var id := [l.sheet, l.key, l.flip]
			if not l.has("trail") and seen.has(id):
				bad.append("twice: %s" % l)
			seen[id] = true
		for l in fx.layers._moves:
			if not sim.fighters.any(func(f: Fighter) -> bool: return f.attacking() and f.state_frame == l.age):
				bad.append("no such move now: %s" % l)
	gut.p("PROBE fx seed %d: took %d, bad %d" % [s, took, bad.size()])


func test_seeds() -> void:
	for s in range(1, 21):
		_run_seed(s)
	assert_true(true)
