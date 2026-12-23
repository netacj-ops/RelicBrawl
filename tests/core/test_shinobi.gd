extends GutTest
## The Shinobi (content/moves/kusarigama.json), not in the game yet: his file, the reach of his smashes, the longest there
## is, and that they kill later than everybody's (the owner, 23 Dec 2026).

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const OTHERS: PackedStringArray = ["chief", "gladiator", "huscarl", "knight", "monk", "ronin"]
const SMASHES := {"fsmash": InputFrame.C_RIGHT, "usmash": InputFrame.C_UP, "dsmash": InputFrame.C_DOWN}  # the right stick


func _sim(who: String, gap: int, percent := 0, at := 240) -> Sim:
	var sim := Sim.new(2, 1, 2, Tuning.from_file(), null, PackedStringArray([who, "gladiator"]))
	sim.start_left = 0
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = (at + i * gap) * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.invincibility = 0
		f.facing = 1 if i == 0 and gap > 0 else -1
	sim.fighters[0].facing = 1
	sim.fighters[1].percent = percent * 1000
	return sim


## The smash held `hold` frames; the foe does nothing. [his damage, the strongest launch, whether it threw him out: up or to a side, not a fall
## beside the stage, for this foe never tries to come back]
func _blow(who: String, smash: String, gap: int, percent: int, hold: int, at := 240, frames := 260) -> Array:
	var sim := _sim(who, gap, percent, at)
	var foe: Fighter = sim.fighters[1]
	var me: Fighter = sim.fighters[0]
	var launch := 0
	var last := 0
	for k in frames:
		sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SMASH, 0, 0, SMASHES[smash]) if k == 0 or (k < hold + 30 and me.charge < hold) else N, N]))
		if foe.lives < 2:
			return [0, launch, last < sim.stage.floor_y + 60 * SUB]
		last = foe.y
		launch = maxi(launch, foe.kb_speed)
	return [foe.percent / 1000 - percent, launch, false]


func test_his_file_is_good_and_he_is_not_in_the_game_yet() -> void:
	assert_eq(Moves.from_file("res://content/moves/kusarigama.json").errors, PackedStringArray())
	assert_false(Sim.fighter_def("shinobi").is_empty())
	assert_false(Sim.fighter_list().has("shinobi"), "a draft: nobody can pick him")


func _reach(who: String, smash: String) -> Vector3i:  # ahead, up, behind: the edge of the hit boxes, px
	var m := Moves.from_file(Sim.MOVES_DIR + Sim.fighter_def(who).moves + ".json")
	var out := Vector3i.ZERO
	for h: Moves.Hitbox in m.get_move(m.names.find(smash)).hitboxes:
		out = Vector3i(maxi(out.x, maxi(h.x, h.x2) + h.r), maxi(out.y, h.r - mini(h.y, h.y2)), maxi(out.z, h.r - mini(h.x, h.x2)))
	return out


func test_his_smashes_reach_farthest_of_all() -> void:
	assert_gte(_reach("shinobi", "fsmash").x, 82)
	assert_gte(_reach("shinobi", "usmash").y, 104)
	assert_gte(mini(_reach("shinobi", "dsmash").x, _reach("shinobi", "dsmash").z), 68)
	for who in OTHERS:
		assert_gt(_reach("shinobi", "fsmash").x, _reach(who, "fsmash").x, who)
		assert_gt(_reach("shinobi", "usmash").y, _reach(who, "usmash").y, who)
		assert_gt(_reach("shinobi", "dsmash").x, _reach(who, "dsmash").x, who)
		assert_gt(_reach("shinobi", "dsmash").z, _reach(who, "dsmash").z, who)


func test_each_blow_lands_near_and_far() -> void:
	for c: Array in [["fsmash", 20], ["fsmash", 60], ["fsmash", 90], ["usmash", 14], ["dsmash", 30], ["dsmash", 72], ["dsmash", -30], ["dsmash", -70]]:
		assert_gt(int(_blow("shinobi", c[0], c[1], 0, 0, 240, 70)[0]), 0, "%s at %d px" % c)


## The lowest percent at which it takes the Gladiator's life, from the place where it launches him hardest; 400: never.
func _kills(who: String, smash: String, hold: int, at: int) -> int:
	var best := [0, 0]
	for gap: int in ([14, 22, 30, 38, 46, 56, 68, 80] if smash == "fsmash" else [10, 16, 24, 34, 48, 62, -12, -20, -30, -44, -60]):
		var got: int = _blow(who, smash, gap, 100, hold, at, 75 + hold)[1]
		if got > best[0]:
			best = [got, gap]
	var lo := 0
	var hi := 400
	while hi - lo > 3:
		var mid := (lo + hi) / 2
		if _blow(who, smash, best[1], mid, hold, at)[2]:
			hi = mid
		else:
			lo = mid
	return hi


func test_his_smashes_kill_latest_of_all() -> void:
	for c: Array in [["fsmash", 0, 240], ["fsmash", 60, 240], ["fsmash", 0, 330], ["dsmash", 0, 330], ["usmash", 0, 240], ["usmash", 60, 240], ["dsmash", 0, 240], ["dsmash", 60, 240]]:
		var his: int = _kills("shinobi", c[0], c[1], c[2])
		var line := "%s held %d at x %d: he %d" % [c[0], c[1], c[2], his]
		for who in OTHERS:
			var other: int = _kills(who, c[0], c[1], c[2])
			line += ", %s %d" % [who, other]
			assert_gt(his, other, "%s, held %d, x %d: %s" % [c[0], c[1], c[2], who])
		gut.p(line)
