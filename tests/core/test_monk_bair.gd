extends GutTest
## The Shaolin's back air: a kick with the back foot (content/moves/staff.json).

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB


func _sim(gap: int, foe := "gladiator") -> Sim:
	var sim := Sim.new(2, 1, 99, Tuning.from_file(), null, PackedStringArray(["monk", foe]))
	sim.start_left = 0
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = (240 - i * gap) * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1
	return sim


## Both in the air, level; the foe comes into the foot on move frame `at` and stays: [frame, damage unstaled, sent left].
func _kick(at: int, gap := 30) -> Array:
	var sim := _sim(gap)
	for f: Fighter in sim.fighters:
		f.y -= 100 * SUB
		f.ground = -1
		f.state = S.AIR
	var f: Fighter = sim.fighters[0]
	var g: Fighter = sim.fighters[1]
	f._start_attack(Moves.id_of("bair"), 1)
	for k in 34:
		g.x = f.x - (gap if f.state_frame + 1 >= at else 100) * SUB
		g.y = f.y
		g.vy = 0
		sim.step(PackedInt32Array([N, N]))
		for e in sim.events:
			if e.type == "hit":
				return [f.state_frame, int(e.damage) * 100 / 126, int(e.angle) > 9000 and int(e.angle) < 27000]
	return []


## Counted from 1 it hits from tick 11: strong on 11 and 12, late to 18, and never after.
func test_strong_for_two_ticks_then_late() -> void:
	assert_eq(_kick(1), [10, 12000, true])
	assert_eq(_kick(11), [11, 12000, true])
	assert_eq(_kick(12), [12, 8000, true])
	assert_eq(_kick(17), [17, 8000, true])
	assert_eq(_kick(18), [])


func test_it_reaches_behind_him_and_not_ahead() -> void:
	assert_false(_kick(1, 12).is_empty(), "against his back")
	assert_false(_kick(1, 36).is_empty(), "at the foot")
	assert_true(_kick(1, 46).is_empty(), "past the foot")
	assert_true(_kick(1, -24).is_empty(), "in front of him")


## Kicked at the top of a short hop it comes down on whoever stands behind him. (On the way up the foot passes over his head.)
func test_a_short_hop_kick_hits_a_standing_fighter() -> void:
	for foe: String in Sim.fighter_list():
		for gap: int in [20, 34]:
			var sim := _sim(gap, foe)
			var hits := PackedStringArray()
			for i in 60:
				var press: int = InputFrame.JUMP if i == 0 else (InputFrame.ATTACK if i == 20 else 0)
				sim.step(PackedInt32Array([InputFrame.pack(press, -127 if i == 20 else 0, 0), N]))
				for e in sim.events:
					if e.type == "hit" and e.attacker == 0:
						hits.append(Moves.NAMES[e.move])
			assert_eq(hits, PackedStringArray(["bair"]), "%s from %d px" % [foe, gap])
