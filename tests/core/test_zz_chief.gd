extends GutTest
## The CPU (view/bot.gd) as the Warchief and against him, on the real content/. The other fighters' CPU is unchanged:
## tests/view/test_bot.gd holds it, and the last test here their play against each other.

const S := Fighter.State
const SUB := Fighter.SUB
const N := InputFrame.NEUTRAL
const FIGHT := Bot.Mode.FIGHT
const NSP := 16  # the four specials' ids, in Moves.SPECIALS order
const USP := 18
const DSP := 19


func _sim(names: Array, seed_value := 1, lives := 3, stage := "") -> Sim:
	return Sim.new(names.size(), seed_value, lives, Tuning.from_file(), null, PackedStringArray(names), stage)


## Fighter 0 at x 150 and fighter 1 `gap` px to his right, standing face to face.
func _pair(names: Array, gap: int, seed_value := 1) -> Sim:
	var sim := _sim(names, seed_value)
	sim.start_left = 0
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = (150 + i * gap) * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1 - 2 * i
	return sim


## Moves the clock on to an even frame on which CPU `me` rolls lo to hi.
func _roll(sim: Sim, me: int, lo: int, hi: int) -> void:
	for n in 20000:
		var d: int = Bot._dice(sim.frame, me, Bot._salt(sim))
		if sim.frame % 2 == 0 and d >= lo and d <= hi:
			return
		sim.frame += 1
	fail_test("no roll from %d to %d" % [lo, hi])


## With and without his air jump, off both ends, above and under the floor, with and without ledges.
func test_the_others_among_themselves_play_as_before() -> void:
	var ends := []
	for seed_value in range(1, 4):
		var sim := _sim(["gladiator", "knight"], seed_value, 1)
		for n in 3600:
			if sim.winner() != -1:
				break
			sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT, 9), Bot.think(sim, 1, FIGHT, 5)]))
		var a: Fighter = sim.fighters[0]
		var b: Fighter = sim.fighters[1]
		ends.append([sim.frame, a.x, a.y, a.percent, a.lives, b.x, b.y, b.percent, b.lives])
	gut.p(ends)
	assert_eq(str(ends), "", "CHIEF " + str(ends))
