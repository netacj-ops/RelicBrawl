extends GutTest
## Out of jumps, the CPU gets home where it can: every fighter, both sides. The Knight pressed his air dodge at the ledge
## he was about to take or land on, and from 120 px out aimed it level (15 deaths in 234 matches, 2026-12-22).

const S := Fighter.State
const SUB := Fighter.SUB


func test_the_cpu_gets_home_from_a_slip_and_from_far_out() -> void:
	var lost := PackedStringArray()
	for who in Sim.fighter_list():
		for at: Array in [["slipped, his air jump left", 7, 63, 1], ["over the end, no jump", 2, -9, 0], ["far out, no jump", 118, -36, 0]]:
			for side: int in [-1, 1]:
				var sim := Sim.new(2, 1, 3, Tuning.from_file(), null, PackedStringArray(["gladiator", who]))
				var f: Fighter = sim.fighters[1]
				f.spawn((sim.stage.floor_right if side > 0 else sim.stage.floor_left) / SUB + side * int(at[1]), sim.stage.floor_y / SUB + int(at[2]))
				f.jumps_left = at[3]
				f.vy = f._t.fall_max
				f.facing = -side
				for n in 240:
					sim.step(PackedInt32Array([InputFrame.NEUTRAL, Bot.think(sim, 1, Bot.Mode.FIGHT)]))
					if f.lives < 3 or f.ground >= 0 or f.state == S.LEDGE_HANG:
						break
				if f.lives < 3 or not (f.ground >= 0 or f.state == S.LEDGE_HANG):
					lost.append("%s %s, side %d" % [who, at[0], side])
	assert_eq(", ".join(lost), "", "fell with a way home")
