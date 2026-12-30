extends GutTest
## The Shaolin's down special (content/moves/staff.json): the slide, its kick, the dive in the air, and what they end in.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL


func _in(buttons: int, sx := 0, sy := 0) -> int:
	return InputFrame.pack(buttons, sx, sy)


func _sim(px := 200, other := 420, stage := "", foe := "gladiator") -> Sim:
	var sim := Sim.new(2, 1, 99, Tuning.from_file(), null, PackedStringArray(["monk", foe]), stage)
	sim.start_left = 0
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = [px, other][i] * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1 if i == 0 else -1
	return sim


func _up(f: Fighter, px: int) -> void:
	f.y -= px * SUB
	f.ground = -1
	f.state = S.AIR


func _name(f: Fighter) -> String:
	return f._moves.names[f.move] if f.state == S.SPECIAL else ""


## Presses down and Special, a second time on frame `again`, and steps until he is free; `each` sees every step.
func _slide(sim: Sim, again := -1, other := N, each := Callable()) -> Dictionary:
	var f: Fighter = sim.fighters[0]
	var g: Fighter = sim.fighters[1]
	var out := {names = [], hits = [], blocks = 0, free = -1, foe_free = -1, x = f.x, top = f.y}
	for k in 160:
		sim.step(PackedInt32Array([_in(SP, 0, 127) if k == 0 else (_in(SP) if k == again else N), other]))
		for e in sim.events:
			if e.type == "hit" and e.attacker == 0:
				out.hits.append([_name(f), int(e.damage) * 100 / 126, bool(e.tumble)])
			elif e.type == "shield_hit" and e.attacker == 0:
				out.blocks += 1
		if _name(f) != "" and (out.names.is_empty() or out.names[-1] != _name(f)):
			out.names.append(_name(f))
		out.top = mini(out.top, f.y)
		if k == 0 or g.state == S.SHIELD_STUN or g.hitlag > 0:
			out.foe_free = -1
		elif out.blocks > 0 and out.foe_free < 0 and g.state != S.SHIELD_STUN and g.hitlag == 0:
			out.foe_free = k
		if each.is_valid():
			each.call(f)
		if f.state != S.SPECIAL and f.hitlag == 0:
			out.free = k
			break
	out.went = (f.x - out.x) / SUB
	return out


func test_the_slide_goes_a_third_of_the_deck_and_ends() -> void:
	var r := _slide(_sim(150, 420))
	assert_eq(r.names, ["dspecial", "slide_up"])
	assert_eq(r.free, 40)
	assert_between(r.went, 90, 108)


## Hit it does 6 and slows him; pressed at once the kick follows for sure, at any damage, and does 8.
func test_the_kick_follows_the_slide_for_sure() -> void:
	for foe: String in Sim.fighter_list():
		for percent: int in [0, 60, 120, 170]:  # at 170 he has his aura, too, where it is in: the first push is a set one
			for gap: int in [30, 60, 85]:
				var sim := _sim(150, 150 + gap, "", foe)
				sim.fighters[1].percent = percent * 1000
				sim.fighters[0].percent = 170000 if percent % 120 == 50 or gap == 60 else 0
				var press := [-1]
				var freed := [false]
				var landed := [false]
				var r: Dictionary
				# the press comes in the freeze of the first hit
				var f: Fighter = sim.fighters[0]
				var g: Fighter = sim.fighters[1]
				var hits := []
				for k in 90:
					sim.step(PackedInt32Array([_in(SP, 0, 127) if k == 0 else (_in(SP) if hits.size() == 1 and press[0] < 0 else N), N]))
					if hits.size() == 1:
						press[0] = k
						freed[0] = freed[0] or g.hitlag == 0 and g.state not in [S.HITSTUN, S.TUMBLE]
						landed[0] = landed[0] or g.state == S.TUMBLE and g.stun == 0
					for e in sim.events:
						if e.type == "hit" and e.attacker == 0:
							hits.append([_name(f), int(e.damage) * 100 / 126])
				assert_eq(hits.size(), 2, "%s %d %% from %d px: %s" % [foe, percent, gap, hits])
				assert_false(freed[0] or landed[0], "%s %d %% from %d px: he was free before the kick" % [foe, percent, gap])
				assert_true(hits.size() == 2 and hits[0][0] == "dspecial" and hits[1][0] == "slide_kick", str(hits))


## Without a press the slide has struck once, and he does not pass under the one he pushes.
func test_he_strikes_once_and_stays_behind_him() -> void:
	var sim := _sim(150, 200)
	var under := [false]
	var r := _slide(sim, -1, N, func(f: Fighter) -> void: under[0] = under[0] or f.x > sim.fighters[1].x)
	assert_eq(r.hits, [["dspecial", 6000, false]])
	assert_eq(r.names, ["dspecial", "slide_on", "slide_up"])
	assert_false(under[0])


## On a shield he stops in front of it; both ways he can be punished.
func test_a_shield_stops_him() -> void:
	for foe: String in Sim.fighter_list():
		for row: Array in [[-1, 1, 12, 16], [14, 2, 8, 12]]:  # no second press; pressed: blows on the shield, frames he is behind
			var sim := _sim(150, 200, "", foe)
			var g: Fighter = sim.fighters[1]
			g.state = S.SHIELD
			var past := [false]
			var r := _slide(sim, row[0], _in(InputFrame.SHIELD), func(f: Fighter) -> void: past[0] = past[0] or f.x > g.x)
			assert_eq([r.blocks, r.hits], [row[1], []], "%s %s" % [foe, r.names])
			assert_false(past[0], "through a shield")
			assert_between(r.free - r.foe_free, row[2], row[3], "%s, behind, press %d" % [foe, row[0]])


## The slide never leaves its floor, whichever end and whichever floor; the kick may.
func test_the_slide_stops_at_every_edge() -> void:
	for stage: String in [""] + Stage.DECKS.keys():
		var probe := _sim(200, 420, stage)
		for s in probe.stage.platforms.size() + 1:
			for dir: int in [1, -1]:
				if dir < 0 and s == 0 and Stage.OPEN_LEFT.has(stage):
					continue  # that end lies past the kill line
				for gap: int in [2, 30, 70]:
					var sim := _sim(200, 420, stage)
					var f: Fighter = sim.fighters[0]
					sim.fighters[1].state = S.OUT
					f.ground = s
					f.y = sim.stage.surface_y(s)
					f.x = sim.stage.surface_end(s, dir) - dir * gap * SUB
					if not sim.stage.on_surface(s, f.x):
						continue
					f.facing = dir
					var left := [false]
					var r := _slide(sim, -1, N, func(g: Fighter) -> void: left[0] = left[0] or g.ground != s)
					assert_false(left[0], "%s floor %d way %d from %d px" % [stage, s, dir, gap])
					assert_eq(r.free, 40)


func test_the_kick_carries_him_over_the_edge_with_his_jump_left() -> void:
	for side in 2:
		var sim := _sim()
		var dir: int = 1 if side == 1 else -1
		var f: Fighter = sim.fighters[0]
		sim.fighters[1].x = 240 * SUB
		f.x = sim.stage.surface_end(0, dir) - dir * 20 * SUB
		f.facing = dir
		var r := _slide(sim, 10)
		assert_eq(r.names, ["dspecial", "slide_kick"])
		assert_eq([f.state, f.ground, f.jumps_left, f.has_up_special()], [S.AIR, -1, f._t.air_jumps, true])
		assert_gt((f.x - sim.stage.surface_end(0, dir)) * dir, 0)


## On level ground: 32 frames after the press he is free, and he never rises above his own knee.
func test_the_kick_is_low_and_lands() -> void:
	var sim := _sim(120, 420)
	var r := _slide(sim, 14)
	assert_eq(r.names, ["dspecial", "slide_kick", "kick_land"])
	assert_between(r.free - 14, 30, 34)
	assert_lt(sim.stage.floor_y - r.top, 13 * SUB)


## What flies at his head goes over him; it hits him where he stands.
func test_he_slides_under_a_thrown_axe() -> void:
	for low: bool in [false, true]:
		var sim := _sim(150, 250, "", "chief")
		var f: Fighter = sim.fighters[0]
		sim.fighters[1].shot = 0
		sim.step(PackedInt32Array([N, _in(SP)]))
		for k in 90:
			var g: Fighter = sim.fighters[1]
			var near: bool = g.shot != 0 and absi(g.shot_x - f.x) < 60 * SUB
			sim.step(PackedInt32Array([_in(SP, 0, 127) if low and near and f.state != S.SPECIAL else N, N]))
		assert_eq(f.percent > 0, not low)


## Struck in the slide he flies as from anywhere, and nothing of it is left.
func test_a_low_blow_ends_the_slide() -> void:
	var sim := _sim(180, 220)
	var f: Fighter = sim.fighters[0]
	sim.fighters[1]._start_attack(Moves.id_of("ftilt"), -1)
	for k in 40:
		sim.step(PackedInt32Array([_in(SP, 0, 127) if k == 6 else N, N]))  # before his own blow is out
		if f.percent > 0:
			break
	assert_gt(f.percent, 0)
	assert_ne(f.state, S.SPECIAL)


## The dive: a moment still, then down ahead; it lands, on the main floor and on a thin one, also with the stick held down.
func test_the_dive_lands_on_every_floor() -> void:
	for stage: String in [""] + Stage.DECKS.keys():
		var probe := _sim(200, 420, stage)
		for s in probe.stage.platforms.size() + 1:
			for hold: int in [0, 127]:
				var sim := _sim(200, 420, stage)
				var f: Fighter = sim.fighters[0]
				sim.fighters[1].state = S.OUT
				var left: int = sim.stage.surface_end(s, -1)
				f.x = (left + sim.stage.surface_end(s, 1)) / 2 - 15 * SUB
				f.y = sim.stage.surface_y(s)
				_up(f, 40)
				var names := []
				for k in 60:
					sim.step(PackedInt32Array([_in(SP, 0, 127) if k == 0 else _in(0, 0, hold if k < 25 else 0), N]))
					if _name(f) != "" and not _name(f) in names:
						names.append(_name(f))
				assert_eq(names, ["dive", "dive_land"], "%s floor %d, %d held" % [stage, s, hold])
				assert_eq(f.ground, s, "%s floor %d" % [stage, s])


## Whom he strikes flies up and ahead, no spike; he bounces up and is soon free. A shield throws him back.
func test_the_dive_bounces_off_whom_it_hits() -> void:
	for shield: bool in [false, true]:
		for air: bool in [false, true]:
			if shield and air:
				continue
			var sim := _sim(200, 236)
			var f: Fighter = sim.fighters[0]
			var g: Fighter = sim.fighters[1]
			_up(f, 45)
			if air:
				_up(g, 20)
			if shield:
				g.state = S.SHIELD
			var r := _slide(sim, -1, _in(InputFrame.SHIELD) if shield else N)
			assert_eq(r.names, ["dive", "recoil" if shield else "bounce"])
			assert_eq(r.blocks, int(shield))
			if shield:
				assert_between(r.free - r.foe_free, 9, 15, "behind on a shield")
			else:
				assert_eq(r.hits.size(), 1)
				assert_eq(r.hits[0][1], 9000)
				assert_between(g.kb_angle, 3000, 8000)


## Off the stage it ends by itself; not again before he lands; and from the ledge's height he still gets home.
func test_the_dive_off_the_stage_is_not_his_end() -> void:
	for out: int in [20, 60]:
		var sim := _sim()
		var f: Fighter = sim.fighters[0]
		sim.fighters[1].x = 240 * SUB
		f.x = sim.stage.ledge_x(1) + out * SUB
		_up(f, 20)
		f.facing = 1
		var r := _slide(sim)
		assert_eq(r.names, ["dive"])
		assert_eq([r.free, f.state, f.jumps_left, f.has_up_special()], [26, S.AIR, f._t.air_jumps, true])
		sim.step(PackedInt32Array([_in(SP, 0, 127), N]))
		assert_ne(_name(f), "dive")
		var home := false
		for k in 200:
			sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT, 9), N]))
			if f.ground >= 0 or f.state == S.LEDGE_HANG:
				home = true
				break
		assert_true(home and f.lives == 99, "home from %d px out" % out)


## Against the side of the stage he slides down it and is free again.
func test_the_dive_into_the_wall_ends() -> void:
	var sim := _sim()
	var f: Fighter = sim.fighters[0]
	sim.fighters[1].x = 240 * SUB
	f.x = sim.stage.ledge_x(0) - 12 * SUB  # from 30 px lower down it is his end
	f.y += 5 * SUB
	f.ground = -1
	f.state = S.AIR
	var r := _slide(sim)
	assert_eq(r.names, ["dive"])
	assert_eq(r.free, 26)
	assert_eq(f.ground, -1)
