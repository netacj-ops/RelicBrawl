extends GutTest
## The stages (view/stage_view.gd) and the stage select (view/stage_select.gd): every art/stages/<id>/stage.json loads
## with its layers and matches core/stage.gd's layout for its id; the select moves, picks and goes back by keys, pad, stick and
## mouse; and view/main.gd goes menu, stage select, fight, rematch, stage select, menu. The keyboards' confirm and back
## keys are their Attack and Special bindings (view/bindings.gd): the defaults here, never the owner's saved file.

var _controls_path := ""


func before_all() -> void:
	_controls_path = Bindings.path
	Bindings.path = "user://test_stages_no_controls_%d.json" % OS.get_process_id()  # main.gd loads it: missing, the defaults
	Bindings.players = Bindings.defaults()


func after_all() -> void:
	Bindings.path = _controls_path


func _press(sel: StageSelect, event: InputEvent) -> void:
	sel._input(event)


func _key(sel: StageSelect, code: Key, pressed := true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = pressed
	_press(sel, e)


func _button(sel: StageSelect, b: JoyButton, pressed := true) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = pressed
	_press(sel, e)


## A made-up layer on a picture of `size`, as stage.json would give it.
func _layer(view: StageView, size: Vector2i, l: Dictionary) -> StageView.Layer:
	var layer := StageView.Layer.new(ImageTexture.create_from_image(Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)), l, false)
	view.add_child(layer)
	return layer


func test_a_layer_follows_its_platform() -> void:
	var view: StageView = autofree(StageView.new())
	view.use_layout("quay")  # no art yet: the layout alone, with its moving platform (show_stage sets it too)
	assert_eq(view.stage.platforms.size(), 1)
	var sling := _layer(view, Vector2i(160, 320), {"at": [330, 0], "follow": 0})
	var deck := _layer(view, Vector2i(620, 150), {"at": [170, 384]})
	var lost := _layer(view, Vector2i(8, 8), {"at": [0, 0], "follow": 3})  # no such platform: it stays
	var sim := Sim.new(1, 1, 3, null, null, PackedStringArray(), "quay")
	for f: int in [0, 1, 201, 451, 901, 1351]:
		while sim.frame < f:
			sim.step(PackedInt32Array([InputFrame.NEUTRAL]))
		view.at_frame(sim.frame)
		var moved: float = (sim.stage.platforms[0].x - 204 * Stage.SUB) * 2.0 / Stage.SUB
		assert_almost_eq(sling._shift.x, moved, 0.001, "frame %d: 2 art px for each px the sim's platform has moved" % f)
		assert_eq(deck._shift, Vector2.ZERO, "a layer without follow stays")
		assert_eq(lost._shift, Vector2.ZERO)
	assert_almost_eq(sling._shift.x, 200.0, 0.001, "at the right stop: 100 px right of its rest place")
	view.stage.hazards = false
	view.at_frame(1351)
	assert_eq(sling._shift.x, 0.0, "hazards off: it stands at its rest place")
	view.show_stage("swamp")
	assert_false(view.stage.hazards, "the setting stays over a new stage")
	assert_eq(view.stage.platforms.size(), 0)


## Some web devices take no picture over 4096 px a side.
func test_no_stage_picture_is_too_large_for_a_web_device() -> void:
	for id: String in StageView.IDS:
		for l: Dictionary in StageView.info(id).layers:
			var size: Vector2 = (load(StageView.DIR % id + String(l.file)) as Texture2D).get_size()
			assert_true(size.x <= 4096 and size.y <= 4096, "%s %s: %s" % [id, l.file, size])


func test_a_strip_of_cells_plays_by_the_game_frame() -> void:
	var view: StageView = autofree(StageView.new())
	var flag := _layer(view, Vector2i(96, 20), {"at": [100, 50], "frames": {"cells": 4, "ticks": 6}})
	assert_eq(flag.cell_size(), Vector2(24, 20), "four equal cells side by side")
	for c: Array in [[0, 0], [5, 0], [6, 1], [23, 3], [24, 0], [6 * 4 * 100 + 13, 2]]:  # [game frame, cell]
		view.at_frame(c[0])
		assert_eq(flag._cell, c[1], "frame %d" % c[0])
	view.at_frame(7)
	view.at_frame(7)
	assert_eq(flag._cell, 1, "the same frame again (a pause): the same cell")
	var grass := _layer(view, Vector2i(72, 20), {"at": [100, 50], "frames": {"cells": 3, "ticks": 6, "back": true}})
	for c: Array in [[0, 0], [6, 1], [12, 2], [18, 1], [23, 1], [24, 0]]:
		view.at_frame(c[0])
		assert_eq(grass._cell, c[1], "there and back, frame %d" % c[0])
	var water := _layer(view, Vector2i(1920, 40), {"at": [0, 500], "frames": {"cells": 2, "ticks": 10}})
	view.at_frame(10)
	assert_eq(water.pieces().slice(0, 3).map(func(p: Array) -> Rect2: return p[1]), [Rect2(960, 0, -16, 40), Rect2(960, 0, 960, 40), Rect2(1904, 0, -16, 40)],
		"a screen-wide strip mirrors the shown cell's own edge, not the strip's")
	var still := _layer(view, Vector2i(64, 64), {"at": [0, 0]})
	assert_eq([still.cells, still.ticks, still.follow], [1, 1, -1], "no keys: one picture, as before")
	assert_eq(still.cell_size(), Vector2(64, 64))
	var rain := _layer(view, Vector2i(200, 50), {"at": [0, 0], "scroll": 1.0, "frames": {"cells": 2, "ticks": 4}})
	view.at_frame(150)
	assert_almost_eq(rain._shift.x, 50.0, 0.001, "a scrolling strip wraps at one cell's width")


func _stick(sel: StageSelect, device: int, axis: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = device
	e.axis = axis
	e.axis_value = value
	_press(sel, e)


func before_each() -> void:
	StageSelect.random_pick = ""  # a static an earlier test's Random pick leaves behind


func _select(current := "colosseum") -> StageSelect:
	var sel := StageSelect.new(current)
	add_child_autofree(sel)
	watch_signals(sel)
	return sel


func test_every_stage_matches_its_layout_in_the_sim() -> void:
	var sub: int = Stage.SUB
	for id in StageView.IDS:
		var st := Stage.new(id)
		var main := PackedInt32Array([st.floor_left / sub, st.floor_y / sub, st.floor_right / sub, st.floor_bottom / sub])
		var d: Dictionary = StageView.info(id)
		assert_false(String(d.get("name", "")).is_empty(), "%s has a name" % id)
		var thumb: Texture2D = load(StageView.DIR % id + String(d.get("thumb", "")))
		assert_eq(thumb.get_size() if thumb != null else Vector2.ZERO, StageSelect.TILE, "%s: a 160 x 90 thumb" % id)
		var g: Dictionary = d.get("geometry", {})
		assert_eq(PackedInt32Array(g.get("main", [])), main, "%s: core/stage.gd's main platform" % id)
		var ledges: Array = g.get("ledges", [])
		assert_eq(ledges.size(), 0 if st.walk_off else 2, "%s: two ledges, or none on a walk-off" % id)
		if ledges.size() == 2:
			assert_eq(PackedInt32Array(ledges[0]), PackedInt32Array([main[0], main[1]]), "%s: the left ledge" % id)
			assert_eq(PackedInt32Array(ledges[1]), PackedInt32Array([main[2], main[1]]), "%s: the right ledge" % id)
		assert_eq(Array(g.get("platforms", [null])).size(), st.platforms.size(), "%s: no thin platforms" % id)


func test_every_stage_draws_its_layers() -> void:
	for id in StageView.IDS:
		var view: StageView = autofree(StageView.new())
		view.show_stage(id)
		var layers: Array = StageView.layers(id).filter(func(l: Dictionary) -> bool: return not l.has("bits") and not l.has("loop"))  # those only in a fight
		assert_gt(layers.size(), 0, id)
		assert_eq(view.get_child_count(), layers.size(), "%s: one node a layer" % id)
		for c in view.get_children():
			assert_not_null((c as StageView.Layer).tex, "%s: every picture loads" % id)
	var view: StageView = autofree(StageView.new())
	view.show_stage("swamp")
	view.show_stage("fjord")
	assert_eq(view.get_child_count(), StageView.layers("fjord").filter(func(l: Dictionary) -> bool: return not l.has("bits") and not l.has("loop")).size(), "a new stage replaces the old layers")


func test_trial_looks_are_one_switch() -> void:
	for id in StageView.IDS:
		var all: Array = StageView.info(id).get("layers", [])
		var off: Array = StageView.layers(id, false)
		var on: Array = StageView.layers(id, true)
		assert_eq(off, all.filter(func(l: Dictionary) -> bool: return not l.get("trial", false) and l.get("platforms", true)), "%s: off, no trial layer" % id)
		assert_eq(on[0], all[0], "%s: the plate stays the first layer" % id)
		for l: Dictionary in on:
			assert_not_null(load(StageView.DIR % id + String(l.file)), "%s: %s loads" % [id, l.file])


func test_pulse_and_scroll_follow_the_game_frame() -> void:
	var view: StageView = autofree(StageView.new())
	view.show_stage("swamp")
	var named := func(file: String) -> StageView.Layer:
		return view.get_children().filter(func(l: StageView.Layer) -> bool: return l.tex.resource_path.ends_with("/" + file))[0]
	var glow: StageView.Layer = named.call("glow.png")  # period 1080, alpha 0.1 to 0.45: a quarter period in, the top
	view.at_frame(270)
	assert_almost_eq(glow.modulate.a, 0.45, 0.0001)
	view.at_frame(810)
	assert_almost_eq(glow.modulate.a, 0.1, 0.0001)
	assert_string_contains((glow.material as ShaderMaterial).shader.code, "render_mode blend_add;")
	assert_eq(named.call("main.png").modulate.a, 1.0, "a layer without pulse stays opaque")
	view.at_frame(100)
	var mist: StageView.Layer = named.call("mist.png")  # 0.15 px a frame sideways only
	assert_almost_eq(mist._shift.x, 15.0, 0.001)
	assert_eq(mist._shift.y, 0.0)
	view.show_stage("causeway")  # far, rain and more (docs/handoff/stages-v2.md)
	view.at_frame(1)
	var rain: StageView.Layer = view.get_children().filter(func(l: StageView.Layer) -> bool: return l.tex.resource_path.ends_with("/rain.png"))[0]  # 0.6 px left and 9 down a frame, on a 960 x 540 tile
	assert_almost_eq(rain._shift.x, 959.4, 0.001)
	assert_almost_eq(rain._shift.y, 9.0, 0.001)
	view.at_frame(60)
	assert_almost_eq(rain._shift.y, 0.0, 0.001, "540 px down wraps to the start")


func test_the_select_moves_and_wraps() -> void:
	var sel := _select("temple")  # 4 columns: colosseum fjord temple castle / pyramid ... / malbork grove fleet Random
	assert_eq(sel.cursor, 2, "it opens on the last stage played")
	_key(sel, KEY_RIGHT)
	_key(sel, KEY_RIGHT)
	assert_eq(sel.cursor, 0, "right twice from the third column: round to the first, colosseum")
	_key(sel, KEY_S)
	assert_eq(sel.cursor, 4, "down: pyramid")
	_button(sel, JOY_BUTTON_DPAD_DOWN)
	assert_eq(sel.cursor, 8, "down: hot gates")
	_key(sel, KEY_DOWN)
	_key(sel, KEY_DOWN)
	assert_eq(sel.cursor, 16, "down twice: malbork, in the last row")
	_key(sel, KEY_DOWN)
	assert_eq(sel.cursor, 0, "down from the last row: the top")
	_key(sel, KEY_W)
	assert_eq(sel.cursor, 16, "up from the top: the last row")
	_key(sel, KEY_LEFT)
	assert_eq(sel.cursor, 19, "left from malbork: round to Random")
	_key(sel, KEY_RIGHT, false)
	assert_eq(sel.cursor, 19, "a release moves nothing")


func test_the_select_picks_on_the_confirm_press() -> void:
	var sel := _select("colosseum")
	_key(sel, KEY_KP_1, false)
	assert_signal_not_emitted(sel, "chosen", "a release with no press here (keyboard 2's Attack held from the fight) picks nothing")
	_key(sel, KEY_ENTER)
	assert_signal_emitted_with_parameters(sel, "chosen", ["colosseum"])
	_key(sel, KEY_ENTER, false)
	assert_signal_emit_count(sel, "chosen", 1, "and not again on the release")
	_button(sel, JOY_BUTTON_DPAD_RIGHT)
	_button(sel, JOY_BUTTON_DPAD_LEFT)
	_button(sel, JOY_BUTTON_DPAD_DOWN)
	_button(sel, JOY_BUTTON_B)  # Attack, the right face button
	_button(sel, JOY_BUTTON_B, false)
	assert_signal_emitted_with_parameters(sel, "chosen", ["pyramid"])
	assert_signal_emit_count(sel, "chosen", 2)
	sel.cursor = StageView.IDS.size()  # Random, after the stages
	_key(sel, KEY_KP_1)  # keyboard 2's Attack
	_key(sel, KEY_KP_1, false)
	var params: Array = get_signal_parameters(sel, "chosen")
	assert_true(StageView.IDS.has(params[0]), "Random picks one of the stages, got %s" % params[0])


func test_the_select_goes_back_on_special_or_esc() -> void:
	var sel := _select()
	_key(sel, KEY_ESCAPE)
	_key(sel, KEY_K)  # keyboard 1's Special
	_button(sel, JOY_BUTTON_A)  # Special, the bottom button
	assert_signal_emit_count(sel, "back", 3)
	assert_signal_not_emitted(sel, "chosen")


func test_one_stick_push_moves_one_tile() -> void:
	var sel := _select()
	_stick(sel, 0, JOY_AXIS_LEFT_X, 0.9)
	assert_eq(sel.cursor, 1, "pushed right: one tile")
	_stick(sel, 0, JOY_AXIS_LEFT_X, 1.0)
	_stick(sel, 1, JOY_AXIS_LEFT_X, 0.02)  # another pad's idle stick
	_stick(sel, 0, JOY_AXIS_LEFT_X, 0.95)
	assert_eq(sel.cursor, 1, "held: still one tile, whatever another pad sends")
	_stick(sel, 0, JOY_AXIS_LEFT_X, 0.1)
	_stick(sel, 0, JOY_AXIS_LEFT_X, 0.9)
	assert_eq(sel.cursor, 2, "back to the centre and pushed again: the next tile")
	_stick(sel, 0, JOY_AXIS_LEFT_X, 0.0)
	_stick(sel, 0, JOY_AXIS_LEFT_X, 0.9)
	_stick(sel, 0, JOY_AXIS_LEFT_X, 0.0)
	_stick(sel, 0, JOY_AXIS_LEFT_X, 0.9)
	assert_eq(sel.cursor, 0, "and twice more: round")
	_stick(sel, 0, JOY_AXIS_LEFT_X, 0.0)
	_stick(sel, 0, JOY_AXIS_LEFT_Y, 0.8)
	assert_eq(sel.cursor, 4, "pushed down: the row below")


func test_the_mouse_points_and_clicks() -> void:
	var sel := _select()
	var hover := InputEventMouseMotion.new()
	hover.position = sel._tile(4).get_center()
	_press(sel, hover)
	assert_eq(sel.cursor, 4, "pointing at pyramid's tile")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = hover.position
	click.pressed = true
	_press(sel, click)
	click.pressed = false
	_press(sel, click)
	assert_signal_emitted_with_parameters(sel, "chosen", ["pyramid"])


## Releases of presses that went to another screen, or beside the tiles.
func test_a_stray_release_picks_nothing() -> void:
	var sel := _select()
	var before: int = sel.cursor
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = Vector2(4, 4)
	click.pressed = true
	_press(sel, click)
	click.position = sel._tile(before).get_center()  # let go over a tile
	click.pressed = false
	_press(sel, click)
	_key(sel, KEY_ENTER, false)  # a stray release: Enter held from before
	_button(sel, JOY_BUTTON_B, false)
	assert_signal_not_emitted(sel, "chosen")


## The cursor and its tile's picture are there with the step; the big preview is read and played once the cursor rests.
func test_a_step_waits_for_no_preview() -> void:
	var sel := _select()
	_key(sel, KEY_RIGHT)
	assert_false(sel._clip.visible, "the step builds no stage")
	for k in StageSelect.REST:
		sel._physics_process(1.0 / 60.0)
	assert_false(sel._clip.visible)
	for k in 40:
		sel._physics_process(1.0 / 60.0)
	assert_true(sel._clip.visible, "then it plays")
	assert_gt(sel._preview.get_child_count(), 0)


## A sea's big sheets are read once the preview stands, not before it.
func test_the_preview_does_not_wait_for_a_sea() -> void:
	var sel := _select()
	sel._ids = PackedStringArray(["fleet"])
	sel.cursor = 0
	sel._read.clear()
	sel._rest = 0
	var sea: String = StageView.DIR % "fleet" + "sea_0.png"
	while not sel._clip.visible:
		assert_false(sel._read.has(sea))
		sel._physics_process(1.0 / 60.0)
	for k in 60:
		sel._physics_process(1.0 / 60.0)
	assert_true(sel._read.has(sea), "and is there at the press")
	Ahead.alone = true
	sel._read.erase(sea)
	for k in 60:
		sel._physics_process(1.0 / 60.0)
	assert_false(sel._read.has(sea), "in the browser no big sheet is read here")
	sel.online = true
	for k in 60:
		sel._physics_process(1.0 / 60.0)
	assert_true(sel._read.has(sea), "but for training, which has no splash")
	Ahead.alone = OS.has_feature("web")


func test_the_game_goes_menu_select_fight_rematch_and_back() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	assert_not_null(game.menu, "no command-line words: the menu")
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))  # the fighter select: as they were
	assert_null(game.menu)
	assert_not_null(game.picker, "Local play opens the fighter select, then the stage select")
	var frame: int = game.sim.frame
	for n in 3:
		game._physics_process(1.0 / 60.0)
	assert_eq(game.sim.frame, frame, "the fight waits while the stage select is open")
	game.picker.chosen.emit("castle")
	assert_null(game.picker)
	assert_eq(game.stage_id, "castle")
	assert_eq(game.stage.get_child_count(), StageView.layers("castle").size(), "the castle's layers draw")
	game._physics_process(1.0 / 60.0)
	assert_eq(game.sim.frame, 1, "a new fight runs")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	game._unhandled_input(esc)
	assert_null(game.picker, "Esc in the middle of a fight: no stage select")
	assert_not_null(game.pause, "but the pause panel (MVP §2.5)")
	game.pause.resume.emit()
	game.sim.fighters[1].lives = 0  # player 1 wins
	assert_string_contains(game.hud.after_win, "choose a stage")
	var first: Sim = game.sim
	var enter := InputEventKey.new()
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	game._unhandled_input(enter)
	assert_ne(game.sim, first, "Enter after a win: a rematch")
	assert_eq(game.stage_id, "castle", "on the same stage")
	game.sim.fighters[1].lives = 0
	for k in 152:  # Esc waits for the results (play audit #3): 150 frames after the KO
		game._physics_process(1.0 / 60.0)
	game._unhandled_input(esc)
	assert_not_null(game.picker, "Esc after a win: the stage select")
	assert_eq(game.picker.cursor, StageView.IDS.find("castle"), "on the stage just played")
	game.picker.back.emit()
	assert_null(game.picker)
	assert_not_null(game.chooser, "back from the stage select: the fighter select (attack audit #33)")


## One left click at `at`, through the viewport as a real click goes: every _input first, then the GUI.
func _click(view: Viewport, at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = pressed
		view.push_input(e)


## The full audit's VIEW-2: the stage select covers the screen, so a click on a tile is the select's alone. Before, it
## also pressed whatever the F4 panel had under that point, and the next fight ran with a changed number.
func test_a_click_on_a_tile_moves_no_slider_of_the_tuning_panel_left_open_under_the_select() -> void:
	var view := SubViewport.new()  # the game's own viewport: GUT's window would take the click
	view.size = Vector2i(StageView.SCREEN)
	add_child_autofree(view)
	var game: Node2D = load("res://view/main.tscn").instantiate()
	view.add_child(game)
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))  # the fighter select: as they were
	game.picker.chosen.emit("swamp")
	var f4 := InputEventKey.new()
	f4.physical_keycode = KEY_F4
	f4.pressed = true
	game._unhandled_input(f4)
	assert_true(game.panel.visible, "F4 in the fight: the panel is open")
	for section: FoldableContainer in game.panel._sections.get_children():
		section.folded = false  # the owner was tuning: the groups are open
	game.sim.fighters[1].lives = 0  # player 1 wins
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	for k in 152:  # Esc waits for the results (play audit #3): 150 frames after the KO
		game._physics_process(1.0 / 60.0)
	game._unhandled_input(esc)
	assert_not_null(game.picker, "Esc after the win: the stage select, over the panel")
	await wait_process_frames(2)  # the panel lays its rows out
	var sel: StageSelect = game.picker
	var at := Vector2.ZERO
	var tile := -1
	for row: TuningPanel.Row in game.panel._rows.values():
		var p: Vector2 = row.plus.get_global_rect().get_center()
		if tile < 0 and sel._tile_at(p) >= 0 and game.tuning.get_value(row.key) < row.hi:
			at = p
			tile = sel._tile_at(p)
	assert_gt(tile, -1, "a row's + button lies under a stage tile")
	var before := PackedInt32Array()
	for key in Tuning.KEYS:
		before.append(game.tuning.get_value(key))
	var fight: Sim = game.sim
	_click(view, at)
	assert_null(game.picker, "the click picks the tile")
	assert_ne(game.sim, fight, "and starts a fight")
	var changed := PackedStringArray()
	for i in Tuning.KEYS.size():
		if game.tuning.get_value(Tuning.KEYS[i]) != before[i]:
			changed.append("%s %d -> %d" % [Tuning.KEYS[i], before[i], game.tuning.get_value(Tuning.KEYS[i])])
	assert_eq(", ".join(changed), "", "and changes no tuning value")


## Decision 149: the stocks picker. It starts at the lives given, steps by keys, the pad's shoulders and clicks on its
## halves, stays in 1-99, and is gone when hosting.
func test_the_stocks_picker_sets_the_lives() -> void:
	var sel := StageSelect.new("colosseum", 3)
	add_child_autofree(sel)
	assert_eq(sel.stocks, 3, "the lives given")
	watch_signals(sel)
	_key(sel, KEY_E)
	_key(sel, KEY_E, false)
	assert_eq(sel.stocks, 4, "E adds one")
	assert_signal_not_emitted(sel, "back", "though it is keyboard 1's Special")
	_key(sel, KEY_Q)
	_key(sel, KEY_Q)
	assert_eq(sel.stocks, 2, "Q takes one each press")
	var held := InputEventKey.new()  # menus-music review #5: a held key repeats, so 3 to 99 is no 96 presses
	held.physical_keycode = KEY_E
	held.pressed = true
	held.echo = true
	for k in 3:
		_press(sel, held)
	assert_eq(sel.stocks, 5, "E held: each repeat adds one")
	for k in 3:
		_key(sel, KEY_Q)
	_button(sel, JOY_BUTTON_RIGHT_SHOULDER)
	assert_eq(sel.stocks, 3, "the right shoulder adds one")
	_button(sel, JOY_BUTTON_LEFT_SHOULDER)
	_button(sel, JOY_BUTTON_LEFT_SHOULDER)
	_button(sel, JOY_BUTTON_LEFT_SHOULDER)
	assert_eq(sel.stocks, 1, "one at least")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = StageSelect.STOCKS.get_center() + Vector2(40, 0)
	_press(sel, click)
	assert_eq(sel.stocks, 2, "a click on the right half adds one")
	click.position = StageSelect.STOCKS.get_center() - Vector2(40, 0)
	_press(sel, click)
	assert_eq(sel.stocks, 1, "the left half takes one")
	assert_eq(sel.cursor, 0, "no stage moved")
	assert_eq(add_child_autofree(StageSelect.new("colosseum", 500)).stocks, StageSelect.STOCKS_MAX, "99 at most")
	sel.online = true
	_key(sel, KEY_E)
	assert_eq(sel.stocks, 1, "hosting: the room's rules")


## Decision 147: Random never draws the stage just played, nor the one it drew last time.
func test_random_never_repeats_a_stage() -> void:
	var sel := _select("castle")
	sel.cursor = StageView.IDS.size()  # Random
	var last := "castle"
	for n in 60:
		sel.confirm()
		var got: String = get_signal_parameters(sel, "chosen", n)[0]
		assert_ne(got, last, "draw %d repeated %s" % [n, last])
		last = got
	StageSelect.random_pick = ""


## Decision 147: after Random the select opens on Random again; after a stage picked by hand, on that stage.
func test_the_select_reopens_on_random_after_random() -> void:
	var sel := _select("castle")
	sel.cursor = StageView.IDS.size()
	sel.confirm()
	var drawn: String = get_signal_parameters(sel, "chosen")[0]
	assert_eq(_select(drawn).cursor, StageView.IDS.size(), "Random again")
	var again := _select("castle")
	again.confirm()
	assert_eq(_select("castle").cursor, StageView.IDS.find("castle"), "picked by hand: that stage")
	StageSelect.random_pick = ""


## Decision 147: the layout tag reads the sim's own layout.
func test_the_layout_tag_says_ledges_or_walk_off() -> void:
	assert_string_contains(StageSelect.layout_tag("causeway"), "Walk-off")
	assert_string_contains(StageSelect.layout_tag("colosseum"), "Ledges")
	assert_string_contains(StageSelect.layout_tag(StageSelect.RANDOM), "just played")
	for id in StageView.IDS:
		assert_eq(StageSelect.layout_tag(id).contains("Walk-off"), Stage.new(id).walk_off or Stage.OPEN_LEFT.has(id), id)


## Smash plan 4.2: from 9 tiles the grid is three across, 15 places; the cursor wraps by the real count. A made-up
## list of 14 names (13 stages and Random).
func test_fourteen_tiles_make_a_grid_of_three() -> void:
	var sel := _select("colosseum")
	var made := PackedStringArray()
	for n in 13:
		made.append("made_up_%d" % n)
	made.append(StageSelect.RANDOM)
	sel._ids = made
	sel._names = made
	sel.cursor = 0
	assert_eq(sel._tile(0), Rect2(540, 80, 122, 68), "the first corner, the small tile")
	assert_eq(sel._tile(4).position, Vector2(540 + 129, 80 + 82), "the second row's middle")
	assert_lt(sel._tile(13).end.y, 540.0 - 34.0, "the last row is clear of the hint bar")
	assert_lt(sel._tile(2).end.x, 960.0, "and three fit across")
	_key(sel, KEY_RIGHT)
	_key(sel, KEY_RIGHT)
	assert_eq(sel.cursor, 2, "right twice: the third column")
	_key(sel, KEY_RIGHT)
	assert_eq(sel.cursor, 0, "and round")
	_key(sel, KEY_UP)
	assert_eq(sel.cursor, 12, "up from the top: the last row (12, 13)")
	_key(sel, KEY_RIGHT)
	_key(sel, KEY_RIGHT)
	assert_eq(sel.cursor, 12, "right from Random, the short last row's end: round to its first")
	_key(sel, KEY_LEFT)
	assert_eq(sel.cursor, 13, "and left from there: Random")
	sel.cursor = 11
	_key(sel, KEY_DOWN)
	assert_eq(sel.cursor, 13, "down into the short last row: the tile nearest")
	_key(sel, KEY_DOWN)
	assert_eq(sel.cursor, 1, "down from the last row: the top, the same column")
	assert_eq(sel._tile_at(Vector2(590, 90 + 82 * 4)), 12, "the mouse finds a tile of the fifth row")
	sel._ids = PackedStringArray(["a", "b", "c", "d", "e", "f", "g", StageSelect.RANDOM])
	assert_eq(sel._tile(1), Rect2(580 + 184, 84, 160, 90), "8 tiles: two across, as before")


## Smash plan 4.2: X or the pad's left face button takes a tile out of Random's pool; Random and the last two stay.
func test_random_draws_only_from_its_pool() -> void:
	StageSelect.random_out = PackedStringArray()
	var sel := _select("colosseum")
	var all: Array = Array(StageView.IDS)
	sel.cursor = all.size()
	_key(sel, KEY_X)
	assert_eq(StageSelect.random_out.size(), 0, "Random itself cannot be taken out")
	sel.cursor = all.find("fjord")
	_key(sel, KEY_X)
	assert_eq(Array(StageSelect.random_out), ["fjord"])
	_button(sel, JOY_BUTTON_X)
	assert_eq(StageSelect.random_out.size(), 0, "again: back in")
	for k in all.size():
		sel.cursor = k
		_key(sel, KEY_X)
	assert_eq(StageSelect.random_out.size(), all.size() - StageSelect.POOL_MIN, "the last two cannot be taken out")
	var left: Array = all.filter(func(id: String) -> bool: return not id in StageSelect.random_out)
	sel.cursor = all.size()
	var last := "colosseum"  # the one the select was opened on
	for n in 20:
		sel.confirm()
		var got: String = get_signal_parameters(sel, "chosen", n)[0]
		assert_true(got in left, "%s is out of the pool" % got)
		assert_ne(got, last, "nor the stage just played")
		last = got
	StageSelect.random_out = PackedStringArray(all)  # a bad saved list: everything out
	assert_true(StageSelect.draw("castle") in all, "still a stage")
	StageSelect.random_out = PackedStringArray()
	StageSelect.random_pick = ""


## A thin layer draws only its `filled` parts: no pixel of the picture lies outside them.
func test_the_filled_parts_hold_the_whole_picture() -> void:
	var seen := 0
	for id in StageView.IDS:
		for l: Dictionary in StageView.info(id).layers:
			if not l.has("filled"):
				continue
			seen += 1
			if l.has("loop"):  # each of its pictures, 0 is clear, and what a deck drawn after it hides need not be drawn
				var layers: Array = StageView.info(id).layers
				var hides := Image.create_empty(int(l.loop.cell[0]), int(l.loop.cell[1]), false, Image.FORMAT_RGBA8)  # solid where a deck is
				for deck: Dictionary in layers.slice(layers.find(l) + 1):
					if String(deck.file) == "main.png":
						var solid := Image.load_from_file(ProjectSettings.globalize_path(StageView.DIR % id + "main.png"))
						solid.convert(Image.FORMAT_RGBA8)
						var px: PackedByteArray = solid.get_data()
						for k in range(3, px.size(), 4):
							px[k] = 255 if px[k] == 255 else 0
						solid.set_data(solid.get_width(), solid.get_height(), false, Image.FORMAT_RGBA8, px)
						hides.blit_rect(solid, Rect2i(Vector2i.ZERO, solid.get_size()), Vector2i(int(deck.at[0]) - int(l.at[0]), int(deck.at[1]) - int(l.at[1])))
				var none := Image.create_empty(hides.get_width(), hides.get_height(), false, Image.FORMAT_L8)
				var left := int(l.loop.count)
				var n := 0
				while left > 0:
					var sheet := Image.load_from_file(ProjectSettings.globalize_path(StageView.DIR % id + String(l.file).trim_suffix("0.png") + "%d.png" % n))
					n += 1
					sheet.convert(Image.FORMAT_L8)
					var across := sheet.get_width() / int(l.loop.cell[0])
					var held := mini(left, across * (sheet.get_height() / int(l.loop.cell[1])))
					for c in held:
						sheet.blit_rect_mask(none, hides, Rect2i(Vector2i.ZERO, hides.get_size()), Vector2i(c % across * int(l.loop.cell[0]), c / across * int(l.loop.cell[1])))
						for k in range(0, l.filled.size(), 4):
							sheet.fill_rect(Rect2i(c % across * l.loop.cell[0] + l.filled[k], c / across * l.loop.cell[1] + l.filled[k + 1], l.filled[k + 2], l.filled[k + 3]), Color.BLACK)
					if held == across * (sheet.get_height() / int(l.loop.cell[1])):
						assert_eq(sheet.get_data().count(0), sheet.get_data().size(), "%s/%s changed: run tools/art/stages/filled.py" % [id, l.file])
					left -= held
				continue
			var img := Image.load_from_file(ProjectSettings.globalize_path(StageView.DIR % id + String(l.file)))
			img.convert(Image.FORMAT_RGBA8)
			for k in range(0, l.filled.size(), 4):
				img.fill_rect(Rect2i(l.filled[k], l.filled[k + 1], l.filled[k + 2], l.filled[k + 3]), Color(0, 0, 0, 0))
			assert_true(img.is_invisible(), "%s/%s changed: run tools/art/stages/filled.py" % [id, l.file])
	assert_gt(seen, 10)


func test_filled_parts_lie_where_the_whole_picture_would() -> void:
	var to := [[Rect2(-34, 0, 14, 40), Rect2(0, 0, -14, 40)], [Rect2(-20, 0, 40, 40), Rect2(0, 0, 20, 40)]]  # a mirrored edge, a stretched band
	var got: Array = StageView.Layer.mesh_of([4, 8, 6, 16], Vector2(100, 40), to).surface_get_arrays(0)
	assert_eq(Array(got[Mesh.ARRAY_VERTEX]).map(func(p: Variant) -> Vector2: return Vector2(p.x, p.y)), [Vector2(-24, 8), Vector2(-30, 8), Vector2(-30, 24), Vector2(-24, 24),
		Vector2(-12, 8), Vector2(0, 8), Vector2(0, 24), Vector2(-12, 24)])
	assert_almost_eq(got[Mesh.ARRAY_TEX_UV][0], Vector2(0.04, 0.2), Vector2(0.001, 0.001))


## The far painting's parts overlap by a px, so that none shows between them while the world leans: the still ones first,
## each with its own mark, none past the picture.
func test_a_living_paintings_parts_overlap() -> void:
	var whole := Rect2(0, 0, 20, 10)
	var got: Array = StageView.Layer.mesh_of([0, 0, 8, 10, 8, 0, 12, 10], whole.size, [[whole, whole]], 4).surface_get_arrays(0)
	assert_eq(Array(got[Mesh.ARRAY_VERTEX]).map(func(p: Variant) -> Vector2: return Vector2(p.x, p.y)), [Vector2(7, 0), Vector2(20, 0), Vector2(20, 10), Vector2(7, 10),
		Vector2(0, 0), Vector2(9, 0), Vector2(9, 10), Vector2(0, 10)])
	assert_eq(Array(got[Mesh.ARRAY_CUSTOM0]), [1.0, 1.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0], "the still one is marked, the moving one is not")


## The stage select reads ahead whatever the fight will show of the map under its cursor: nothing is left for the press.
func test_the_select_reads_all_that_a_living_map_shows() -> void:
	for id in StageView.IDS:
		var told := PackedStringArray(StageView.layers(id).map(func(l: Dictionary) -> String: return StageView.DIR % id + String(l.file)))
		told.append_array(StageView.living_files(id, true))
		var stage: StageView = add_child_autofree(StageView.new())
		stage.material = ShaderMaterial.new()
		(stage.material as ShaderMaterial).shader = Lighting.SHARP
		stage.living = true
		stage.show_stage(id)
		for layer in stage.get_children().filter(func(n: Node) -> bool: return n is StageView.Layer):
			var shown: Array = [layer.tex, layer.clouds] + layer.sheets
			if layer.material != null:
				shown.append_array(["moves", "palette"].map(func(key: String) -> Variant: return (layer.material as ShaderMaterial).get_shader_parameter(key)))
			for tex: Variant in shown:
				if tex is Texture2D and (tex as Texture2D).resource_path != "":
					assert_has(told, (tex as Texture2D).resource_path)
