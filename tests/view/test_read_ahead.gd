extends GutTest
## What a match's start read in one block is read before it, a file at a time (view/main.gd stage_files, _extras,
## _read_one, _read_stage_ahead): the stage the host has told, and each fighter's small pictures with his strips.

const Main := preload("res://view/main.gd")

var _controls_path := ""


func before_all() -> void:
	_controls_path = Bindings.path
	Bindings.path = "user://test_read_ahead_%d.json" % OS.get_process_id()  # never the owner's user://controls.json


func after_all() -> void:
	if FileAccess.file_exists(Bindings.path):
		DirAccess.remove_absolute(Bindings.path)
	Bindings.path = _controls_path
	Bindings.players = Bindings.defaults()


func test_a_stages_pictures_are_read_one_a_call_and_its_own_load_finds_them() -> void:
	for id: String in StageView.IDS:
		var files := Main.stage_files(id)
		assert_eq(files.size(), StageView.layers(id).size() + (2 if Birds.KINDS.has(id) else 0) + 3, id)
	var files := Main.stage_files(StageView.IDS[0])
	var held := {}
	var reads := 0
	while Main._read_one(files, held):
		reads += 1
		assert_eq(held.size(), reads, "one a call")
	assert_eq(reads, held.size(), "a picture two layers share is read once")
	for path in files:
		assert_true(held.has(path), path)
	assert_not_null(held[files[0]], "the first layer")
	assert_same(load(files[0]), held[files[0]], "the stage's own load is this picture, not a second reading")


func test_a_fighters_small_pictures_are_read_with_his_strips() -> void:
	for id: String in Sim.fighter_list():
		var held := {}
		while Main._read_one(Main._extras(id), held):
			pass
		assert_eq(held.size(), 4, id + ": stripes, glass, his head and his sign, there or not")
	var one := {}
	assert_true(Main._read_one(Main._extras("knight").slice(2), one))
	assert_same(load(Hud.BUST % "knight"), one[Hud.BUST % "knight"], "the HUD's own load is this picture")


func test_one_stage_is_held_ahead_and_none_after_leaving() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	assert_false(game._read_stage_ahead(), "not online: nothing")
	game._go_online("", LoopbackTransport.new(LoopbackTransport.hub(1, 0, 0, 0), 0))
	game.net.room_stage = StageView.IDS[1]
	assert_true(game._read_stage_ahead())
	assert_true(game._read_stage_ahead())
	assert_eq(game._stage_ahead.size(), 2, "a picture a call")
	game.net.room_stage = StageView.IDS[2]
	assert_true(game._read_stage_ahead())
	assert_eq(game._stage_ahead.keys(), [Main.stage_files(StageView.IDS[2])[0]], "another stage told: the first is let go")
	game.net.room_stage = ""
	assert_false(game._read_stage_ahead())
	assert_eq(game._stage_ahead.size(), 0, "none told: none held")
	game.net.room_stage = "harlech"
	while game._read_stage_ahead():
		pass
	for file: String in ["sky.png", "clouds.png", "moves.png"]:
		assert_not_null(game._stage_ahead.get(StageView.DIR % "harlech" + file), "a living map's " + file)
