extends GutTest
## The gate (decisions 161 to 164): a higher level beats a lower one. Two-Life matches over fixed seeds, sides swapped
## each seed: level 9 beats level 1 in 30 of 36, level 9 beats level 5 and level 5 beats level 1 in 24 of 36.
## 36, not 12 (it was 11, 8 and 8 of 12): a CPU that truly wins 94 % fails 11 of 12 one time in 6, so any rule change could
## trip it by luck. Over 200 matches (seeds 1-200) before and with the body push: 9 v 1 183 and 185, 9 v 5 165 and 154; over
## 100, 5 v 1 81 and 87. Seeds 201-236 were fixed before anyone had seen their results.
## One file a pair (test_bot_levels_*.gd), so that the suite can run them side by side.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const FIGHT := Bot.Mode.FIGHT
const MATCHES := 36


## Level `high` beats level `low` in `needed` of the 36. It stops once that is certain, either way.
func _beats(high: int, low: int, needed: int) -> void:
	var wins := 0
	var played := 0
	while played < MATCHES and wins < needed and wins + MATCHES - played >= needed:
		wins += int(_level_match(201 + played, high, low) == 0)
		played += 1
	assert_gte(wins, needed, "level %d beat level %d in %d of %d" % [high, low, wins, played])


## A two-Life match on seed `seed_value`: 0 if level `high` won, 1 if `low` did, -1 for none in 5 minutes.
func _level_match(seed_value: int, high: int, low: int) -> int:
	var sim := Sim.new(2, seed_value, 2, Tuning.new(), Fixture.moves())
	var hi: int = seed_value % 2  # the seat the higher level plays
	var levels: Array[int] = [low, low]
	levels[hi] = high
	for n in 5 * 60 * 60:
		if sim.winner() != -1:
			break
		sim.step(PackedInt32Array([Bot.think(sim, 0, FIGHT, levels[0]), Bot.think(sim, 1, FIGHT, levels[1])]))
	var w: int = sim.winner()
	return -1 if w < 0 or w >= 2 else (0 if w == hi else 1)
