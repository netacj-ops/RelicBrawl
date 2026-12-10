extends GutTest
## view/main.gd's own decisions that the walk through the screens in tests/view/test_stages.gd does not reach: what
## the game opens on, the data an online match fights with, and the victory's clock
## (docs/supervision/reviews/full-audit.md).

const Main := preload("res://view/main.gd")


func _game() -> Node2D:
	return add_child_autofree(load("res://view/main.tscn").instantiate())


## A friend's link (?join=CODE) joins once. When he leaves, or the room refuses him, the scene loads again with the
## same address: it must open the menu, not join the room he just left, which would only refuse him again.
func test_a_link_joins_or_hosts_once_then_the_menu() -> void:
	var none := PackedStringArray()
	assert_eq(Main._opening("ABCD", "", none, false), "join")
	assert_eq(Main._opening("", "1", none, false), "host")
	assert_eq(Main._opening("ABCD", "", none, true), "menu", "after leaving: not the same room again")
	assert_eq(Main._opening("", "1", PackedStringArray(["host=1", "stage=temple"]), true), "menu")
	assert_eq(Main._opening("", "", none, false), "menu", "no word: the menu")
	assert_eq(Main._opening("", "", PackedStringArray(["rooms=ws://127.0.0.1:8787"]), false), "menu", "rooms= keeps the menu")
	assert_eq(Main._opening("", "", PackedStringArray(["cpu=1,2"]), false), "", "any other word: straight into the fight")


## The F4 panel changes the live tuning, and the build id that lets two games into one room hashes the files. So an
## online match fights with the files' values: with the panel's, the two games differ and stop as a desync.
func test_an_online_match_fights_with_the_files_values() -> void:
	var game := _game()
	var row: TuningPanel.Row = game.panel._rows[&"gravity"]
	var file: int = Tuning.from_file().gravity
	var other: int = row.hi if file != row.hi else row.lo
	game.panel._change(row, other)
	assert_eq(game.sim.tuning.gravity, other, "the slider reaches the local fight")
	game._go_online("", LoopbackTransport.new(LoopbackTransport.hub(1, 0, 0, 0), 0))
	assert_eq(game.net._tuning.gravity, file, "online: the file's gravity")


## Online, a win can be a guess that the next packets take back (docs/net/DESIGN.md §3). The victory animation counts
## from the win that stands, not from the guess.
func test_the_victory_counts_from_the_win_that_stands() -> void:
	var game := _game()
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))  # the fighter select: as they were
	game.picker.chosen.emit("swamp")
	game.sim.fighters[1].lives = 0
	game._physics_process(1.0 / 60.0)
	assert_eq(game._won_at, game.sim.frame, "the win's frame")
	game.sim.fighters[1].lives = 1  # what a rollback does: the win is gone
	game._physics_process(1.0 / 60.0)
	assert_eq(game._won_at, -1, "no win, no clock")
	game._physics_process(1.0 / 60.0)
	game.sim.fighters[1].lives = 0
	game._physics_process(1.0 / 60.0)
	assert_eq(game._won_at, game.sim.frame, "the real win starts the victory from its first frame")
