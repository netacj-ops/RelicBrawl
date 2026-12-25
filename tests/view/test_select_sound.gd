extends GutTest
## The fighter select and UI sound fixes of the select-sound review (overhaul/reviews_w2b/select-sound.md): which UI
## sound a press makes, the countdown and GAME stings, the chips' places, and Tempest.Motion's last drawing.

const ATTACK := InputFrame.NEUTRAL | InputFrame.ATTACK

var cpu: Array[bool] = [false, false, true]
var screen: FighterSelect
var _player: AudioStreamPlayer
var _was_player: AudioStreamPlayer


func before_each() -> void:
	cpu = [false, false, true]
	screen = FighterSelect.new(PackedStringArray(["gladiator", "gladiator", "gladiator", "gladiator"]), func() -> Array[bool]: return cpu)
	add_child_autofree(screen)
	screen.set_physics_process(false)
	_was_player = Tempest.Sound.player
	_player = AudioStreamPlayer.new()
	add_child_autofree(_player)
	Tempest.Sound.player = _player  # Sound.play needs a voice in the tree (the FocusSweep's, in the game)
	Tempest.Sound._at = -1000
	Sfx._ui_frame = -1  # each test starts as a fresh frame for the one-press-one-sound rule
	Sfx.last_ui = ""


func after_each() -> void:
	Tempest.Sound.player = _was_player if is_instance_valid(_was_player) else null


## Review #1: a cursor move played the 0.9 s confirm pluck.
func test_a_chip_step_and_a_stage_move_play_the_move_sound() -> void:
	screen.step(0, 1, 0)
	assert_eq(Sfx.last_ui, "menu_move")
	var sel := StageSelect.new("swamp")
	add_child_autofree(sel)
	Tempest.Sound._at = -1000
	Sfx._ui_frame = -1
	Sfx.last_ui = ""
	sel.move(1, 0)
	assert_eq(Sfx.last_ui, "menu_move")


## Review #4: a menu click in the same frame as a press's own sound gives way to it, whichever came first.
func test_one_press_makes_one_sound() -> void:
	Sfx.ui("chip_drop")
	Sfx.ui("menu_confirm")
	assert_eq(Sfx.last_ui, "chip_drop", "the drop's click is dropped")
	await wait_physics_frames(2)
	Sfx.ui("menu_back")
	var next: int = Sfx._ui_next
	Sfx.ui("chip_lift")
	assert_eq(Sfx._ui_next, next, "the lift took the back's voice")
	assert_eq(Sfx._ui[(next + Sfx.UI_VOICES - 1) % Sfx.UI_VOICES].stream, Sfx._ui_streams["chip_lift"])


## Review #4: back from Controls (or the fighter select) to the pause is no second pause_in.
func test_back_from_controls_to_the_pause_plays_no_pause_in() -> void:
	var game: Node = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	game.picker.chosen.emit("swamp")
	game._open_pause()
	assert_eq(Sfx.last_ui, "pause_in")
	Sfx.last_ui = ""
	game.pause.controls.emit()
	game.controls.back.emit()
	assert_not_null(game.pause)
	assert_ne(Sfx.last_ui, "pause_in")
	InputReader.seats.fill(-1)


## Review #11: a fifth quick sound takes a free voice, not the long sting.
func test_a_quick_sound_does_not_cut_a_long_one_while_a_voice_is_free() -> void:
	Sfx.ui("menu_move")
	await wait_physics_frames(2)
	for p: AudioStreamPlayer in Sfx._ui:
		p.stop()
	Sfx.ui("game")
	var game: AudioStreamPlayer = Sfx._ui[(Sfx._ui_next + Sfx.UI_VOICES - 1) % Sfx.UI_VOICES]
	for k in Sfx.UI_VOICES:
		await wait_physics_frames(1)
		for p: AudioStreamPlayer in Sfx._ui:
			if p != game:
				p.stop()  # the moves have rung out; only GAME still plays
		Sfx.ui("menu_move")
	assert_eq(game.stream, Sfx._ui_streams["game"])


## Review #2: the countdown's 3 sounded behind the menu after a win, then the next match had none.
func test_a_new_fight_counts_its_own_3_and_not_behind_the_menu() -> void:
	var hud := Hud.new()
	add_child_autofree(hud)
	hud.sim = Sim.new(2, 1, 3)
	hud.colours = [Color.RED, Color.BLUE] as Array[Color]
	hud.sim.frame = 900  # the last match, won and over
	hud.tick()
	hud.sim = Sim.new(2, 1, 3)  # main.gd _restart: a fresh fight behind the menu
	hud.sim.start_left = Sim.START_COUNT
	hud.reset()
	Sfx.last_ui = ""
	hud.tick()
	assert_eq(Sfx.last_ui, "", "nothing counts while the fight waits")
	hud.sim.frame += 1
	hud.sim.start_left -= 1
	hud.tick()
	assert_eq(Sfx.last_ui, "count_3")


## Review #3: GAME played on every tick that held game_age at GAME_AT, and never when the win came late.
func test_the_game_sting_plays_once_even_when_late() -> void:
	var hud := Hud.new()
	add_child_autofree(hud)
	hud.sim = Sim.new(2, 1, 3)
	hud.colours = [Color.RED, Color.BLUE] as Array[Color]
	hud.sim.fighters[1].lives = 0
	hud.sim.fighters[1].state = Fighter.State.OUT
	assert_ne(hud.sim.winner(), -1)
	hud.game_age = Hud.GAME_AT + 5  # decided late: it never equals GAME_AT
	hud.tick()
	assert_eq(Sfx.last_ui, "game")
	await wait_physics_frames(1)
	Sfx.last_ui = ""
	hud.tick()
	hud.tick()
	assert_eq(Sfx.last_ui, "", "once")


## Review #5: the lost stock is heard from the confirmed "ko" event, not from the predicted lives.
func test_the_stock_pop_comes_from_the_ko_event() -> void:
	var hud := Hud.new()
	add_child_autofree(hud)
	hud.sim = Sim.new(2, 1, 3)
	hud.colours = [Color.RED, Color.BLUE] as Array[Color]
	hud.tick()
	hud.sim.fighters[0].lives -= 1
	hud.tick()
	assert_eq(Sfx.last_ui, "", "a predicted lost stock is silent")
	hud.heard([{"type": "ko", "player": 0, "attacker": -1}] as Array[Dictionary])
	assert_eq(Sfx.last_ui, "stock_pop", "even a fall nobody caused")


## Review #6: a CPU that started on Random held his chip on the Random tile while his pick was a fighter.
func test_a_cpu_seat_holds_its_chip_on_its_fighter() -> void:
	cpu = [false, true]
	var s := FighterSelect.new(PackedStringArray(["gladiator", FighterSelect.RANDOM, "gladiator", "gladiator"]), func() -> Array[bool]: return cpu)
	add_child_autofree(s)
	s.set_physics_process(false)
	assert_ne(s._ids[s.cursor[1]], FighterSelect.RANDOM)
	assert_eq(s._free[1], s._slot(s._at[1]).get_center())


## Review #7: the mouse let go of a lifted CPU chip only on its next click.
func test_the_mouse_lets_go_of_a_cpu_chip_whose_seat_changes() -> void:
	screen._mouse_cpu = 2
	cpu = [false, false]
	screen._refresh()
	assert_eq(screen._mouse_cpu, -1)


## Review #9: a chip steered by the stick or the mouse sits on its point; a key step still glides.
func test_a_steered_chip_follows_at_once_and_a_key_step_glides() -> void:
	screen.hold(1, Vector2(300.4, 120.2))
	screen._physics_process(1.0 / 60.0)
	assert_eq(screen._coins[1], Vector2(300, 120))
	screen.step(0, 1, 0)
	screen._physics_process(1.0 / 60.0)
	assert_ne(screen._coins[0], screen._coin_at(0), "the key step glides")


## Review #10: Attack on a chip already down did the drop and its sound again. It asks whoever still has to pick instead.
func test_attack_on_a_chip_already_down_drops_nothing() -> void:
	screen.feed(0, ATTACK)
	screen.feed(0, InputFrame.NEUTRAL)
	assert_true(screen.picked[0])
	await wait_physics_frames(1)
	Sfx.last_ui = ""
	var at: int = screen._dropped[0]
	screen.feed(0, ATTACK)
	assert_eq(Sfx.last_ui, "chip_blocked", "not the drop's sound")
	assert_eq(screen._dropped[0], at)


## Review #13: four chips on one tile dock in one row across the bust's chest, clear of the face and the name.
func test_four_chips_dock_in_one_row() -> void:
	cpu = [false, false, false, false]
	screen._refresh()
	for p in 4:
		screen.cursor[p] = 0
		screen.picked[p] = true
	var r: Rect2 = screen._tile(0)
	for p in 4:
		var at: Vector2 = screen._coin_at(p)
		assert_eq(at.y, r.position.y + FighterSelect.DOCK_Y)
		assert_true(at.x > r.position.x and at.x < r.end.x, "its number inside the tile")


## The words for one more player keep clear of the hints.
func test_the_words_to_join_fit() -> void:
	assert_true(screen.join_rows().size() == 2)
	var w := 24.0
	for h: Array in screen.join_rows():
		w += MapScreen._width(h[0]) + MapScreen._width(h[1]) + 36.0
	assert_lt(w, 500.0)


## Review #8: a control stepped in before it is shown waits for the tree, and ends on its rest, not 1 px low.
func test_motion_step_in_waits_for_the_tree_and_ends_on_its_rest() -> void:
	var c := ColorRect.new()
	c.position = Vector2(40, 50)
	Tempest.Motion.step_in(c, 4, 8)
	await wait_physics_frames(3)
	add_child_autofree(c)
	await wait_physics_frames(4 * Tempest.Motion.TICKS + 2)
	assert_null(c.material, "the dither is gone")
	assert_eq(c.position, Vector2(40, 50))
