extends GutTest
## A line-up match on the screen: everybody of every line is read before the start, and who is drawn, heard and coloured
## follows who fights now.

const Main := preload("res://view/main.gd")
const A: PackedStringArray = ["knight", "chief", "monk"]
const B: PackedStringArray = ["huscarl", "monk", "knight"]

var _alts := FighterSelect.alts.duplicate()


func before_each() -> void:
	RulesScreen.path = ""
	MatchClock.minutes = 0


func after_each() -> void:
	FighterSelect.alts = _alts.duplicate()
	Main.cpu_mode = Bot.Mode.FIGHT


func _game() -> Node2D:
	Main.cpu_mode = Bot.Mode.OFF
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.rules = MatchRules.from_dict({"mode": MatchRules.Mode.LINEUP, "line_size": 3})
	game.lineup.assign([A, B])
	game.count = 2
	game._close_menu()
	game._restart()
	game.sim.start_left = 0
	return game


func _tick(game: Node, frames := 1) -> void:
	for k in frames:
		game._physics_process(1.0 / 60.0)


func _fall(game: Node, i: int) -> void:
	var f: Fighter = game.sim.fighters[i]
	f.y = game.sim.stage.blast_bottom + Fighter.SUB
	f.ground = -1
	f.state = Fighter.State.AIR
	_tick(game)


func test_the_next_one_is_drawn_and_heard_after_a_fall() -> void:
	var game := _game()
	assert_eq(game.cast(), PackedStringArray(["knight", "huscarl", "chief", "monk"]), "who fights first, then the rest, each once")
	assert_eq(game.picks.slice(0, 2), PackedStringArray(["knight", "huscarl"]))
	_tick(game, 3)
	_fall(game, 0)
	assert_eq(game.frames[0].warrior, "chief", "the next one's drawings at once: he is out of view")
	assert_eq(game.effects.names[0], "knight", "the sounds of a fall are his who fell")
	var loads: int = FramePlayer.loads
	_tick(game, Fighter.RESPAWN_GONE + 2)
	assert_eq(game.effects.names[0], "chief")
	assert_eq(FramePlayer.loads, loads, "no file is read on the way")
	assert_eq(game.frames[1].warrior, "huscarl")
	assert_eq(ResultsScreen.standing(game.sim), PackedStringArray(["chief", "huscarl"]))


func test_nobody_changes_colour_as_the_lines_go_on() -> void:
	var game := _game()
	FighterSelect.alts[0] = 2
	FighterSelect.alts[1] = 2
	var before: Array = [game.alt_swap(0, "monk"), game.alt_swap(1, "monk")]
	assert_ne(before[0], before[1], "two with him in their lines: two colours")
	_tick(game, 3)
	_fall(game, 0)
	assert_eq([game.alt_swap(0, "monk"), game.alt_swap(1, "monk")], before)


func test_a_seat_without_a_line_gets_one() -> void:
	var game := _game()
	game.rules.line_size = 5
	game._restart()
	for line: PackedStringArray in game.sim.lines:
		assert_eq(line.size(), 5)
	assert_eq(game.sim.lines[0][0], "knight", "his pick first")
	assert_true(RulesScreen._plain(game._match_rules()).lines.is_empty(), "the kept rules hold nobody's picks")


func test_a_decider_is_between_those_who_stood_at_the_end() -> void:
	var game := _game()
	_tick(game, 3)
	_fall(game, 0)
	game._decide = PackedInt32Array([0, 1])
	game._restart()
	assert_true(game.sim.lines.is_empty())
	assert_eq(game.sim.fighter_names, PackedStringArray(["chief", "huscarl"]))
