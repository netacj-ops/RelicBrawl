extends GutTest
const S := Fighter.State
const SUB := Fighter.SUB
const N := InputFrame.NEUTRAL
# place: [x of the foe, px up]
const PLACES := {"centre": [240, 0], "40": [350, 0], "5": [385, 0], "centre air": [240, 25], "40 air": [350, 25], "5 air": [385, 25], "off +15": [405, 25], "off +30": [420, 10]}
var who_all := ["huscarl", "knight", "gladiator", "ronin", "chief", "monk"]
var steps := {}   # held -> [damage, angle, bkb, kbg, over]
var tun := Tuning.from_file()

func blow(who: String, place: Array, percent: int, stale: int, charge: int, bot := true) -> Dictionary:
	var sim := Sim.new(2, 1, 99, tun, null, PackedStringArray(["knight", who]), "")
	sim.start_left = 0
	var f: Fighter = sim.fighters[0]
	var g: Fighter = sim.fighters[1]
	for i in 2:
		var o: Fighter = sim.fighters[i]
		o.spawn(0, 0)
		o.y = sim.stage.floor_y
		o.ground = 0
		o.state = S.IDLE
		o.facing = 1 if i == 0 else -1
	f.x = mini(int(place[0]) - 41, 386) * SUB
	g.x = 460 * SUB
	g.ground = -1
	g.state = S.AIR
	f._start_special(f._moves.names.find("nspecial"))
	var mv: Moves.Move = f._moves.get_move(f.move)
	for h: Moves.Hitbox in mv.hitboxes:
		if steps.has(h.held.x):
			var r: Array = steps[h.held.x]
			h.damage = r[0]
			h.over = 0
			h.angle = r[1]
			h.bkb = r[2]
			h.kbg = r[3]
			if percent > 100000 and r.size() > 4:
				h.damage = int(r[0]) * (100 + int(r[4])) / 100
	f.charge = charge
	f.state_frame = 25
	f.stale = stale
	g.x = int(place[0]) * SUB
	g.y = sim.stage.floor_y - int(place[1]) * SUB
	g.vy = 0
	g.vx = 0
	if place[1] == 0:
		g.ground = 0
		g.state = S.IDLE
	g.percent = percent
	var out := {}
	for t in 420:
		var inp := N
		if not out.is_empty():
			inp = Bot.think(sim, 1, Bot.Mode.STAND)
		sim.step(PackedInt32Array([N, inp]))
		for e: Dictionary in sim.events:
			if e.type == "hit" and out.is_empty():
				out = {p = g.percent, kb = int(e.kb), stale = f.stale, lag = int(e.hitlag), alone = sim._dies(1, N), steer = true, bot = false}
				for a in 16:
					var s := Vector2.RIGHT.rotated(a * TAU / 16) * 127
					if not sim._dies(1, InputFrame.pack(0, int(s.x), int(s.y))):
						out.steer = false
						break
		if out.is_empty():
			if t > 8:
				return {}
			continue
		if not bot:
			return out
		if g.state == S.RESPAWN or g.state == S.OUT:
			out.bot = true
			return out
		if t > 40 and (g.ground >= 0 or g.state == S.LEDGE_HANG) and g.state != S.TUMBLE and g.state != S.HITSTUN:
			return out
	return out

func mark(o: Dictionary) -> String:
	return "%s%s%s" % ["L" if o.alone else "", "S" if o.steer else "", "B" if o.bot else ""]

func table(label: String, charge: int) -> void:
	gut.p("== %s charge %d %s" % [label, charge, steps])
	for pl: String in PLACES:
		var line := "%-11s" % pl
		for who: String in who_all:
			var p := 0
			var st := 0
			line += " | " + who.left(4)
			for k in 5:
				var o := blow(who, PLACES[pl], p, st, charge)
				if o.is_empty():
					line += " miss"
					break
				p = o.p
				st = o.stale
				line += " %d%s" % [p / 1000, mark(o)]
				if o.bot or o.steer:
					break
		gut.p(line)

func test_measure() -> void:
	for r: Array in [[260, 37, 34, 57, 25], [260, 38, 34, 57, 25], [260, 38, 34, 58, 25], [260, 40, 34, 58, 25]]:
		steps = {90: r}
		table("try", 130)
		var line := "kb at 0, 50, 100 of 10, 30, 60, 130:"
		for p: int in [0, 50000, 100000]:
			for c: int in [10, 30, 60, 130]:
				line += " %d" % blow("huscarl", [240, 0], p, 0, c, false).kb
			line += " ;"
		gut.p(line)
	assert_true(true)
