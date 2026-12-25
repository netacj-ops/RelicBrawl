extends GutTest
## The CPU (view/bot.gd) as the Shinobi: it uses his four specials, aims the bomb, and his teleport brings him home.

const S := Fighter.State
const SUB := Fighter.SUB
const N := InputFrame.NEUTRAL
const FIGHT := Bot.Mode.FIGHT


func _sim(seed_value: int) -> Sim:
	var sim := Sim.new(2, seed_value, 3, Tuning.from_file(), null, PackedStringArray(["shinobi", "knight"]))
	sim.start_left = 0
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = (180 + i * 100) * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1 - 2 * i
	return sim


func test_he_uses_all_four() -> void:
	var used := {}
	var bursts := 0
	for seed_value in range(1, 13):
		var sim := _sim(seed_value)
		for k in 3600:
			sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT), Bot.think(sim, 1, FIGHT)]))
			var f: Fighter = sim.fighters[0]
			if f.state == S.SPECIAL:
				used[f._moves.names[f.move]] = true
			bursts += sim.events.filter(func(e: Dictionary) -> bool: return e.type == "bomb_burst").size()
			if sim.fighters[0].lives == 0 or sim.fighters[1].lives == 0:
				break
	for move: String in ["nspecial", "sspecial", "reel", "dspecial"]:
		assert_true(used.has(move), move + str(used.keys()))
	gut.p(used.keys())
	assert_gt(bursts, 0)


func test_his_teleport_brings_him_home() -> void:
	var home := 0
	var tries := 0
	for side in 2:
		for out: int in [30, 60, 90]:
			for under: int in [0, 40, 70]:
				var sim := _sim(3)
				var f: Fighter = sim.fighters[0]
				f.x = sim.stage.floor_left - out * SUB if side == 0 else sim.stage.floor_right + out * SUB
				f.y = sim.stage.floor_y + under * SUB
				f.ground = -1
				f.state = S.AIR
				f.jumps_left = 0
				sim.fighters[1].x = sim.stage.floor_left + 150 * SUB
				tries += 1
				for k in 240:
					sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT), N]))
					if f.ground >= 0 or f.state == S.LEDGE_HANG:
						home += 1
						break
					if f.lives < 3:
						break
	assert_gte(home, tries - 2, "%d of %d" % [home, tries])
