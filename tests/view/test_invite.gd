extends GutTest
## The fire's "invite online" (view/main.gd _invite, view/fighter_select.gd): the room opens under who sits there, a friend
## online comes to a seat of his own, all fight; and the room closed again leaves everybody at the fire.

const Main := preload("res://view/main.gd")
const PADS := [71, 72, 73]

var _hub: Dictionary
var _game: Node2D


func before_each() -> void:
	InputReader.seats.fill(-1)
	InputReader._left.clear()
	_hub = LoopbackTransport.hub(5, 0, 0, 0)
	_game = add_child_autofree(load("res://view/main.tscn").instantiate())
	_game.last_path = ""
	_game.invites = true


func after_each() -> void:
	if _game.net != null:
		_game.net.leave()
	InputReader.seats.fill(-1)
	InputReader._left.clear()
	FighterSelect.alts.fill(-1)


## The fire of Local play with `pads` pads: the first beside keyboard 1.
func _fire(pads: int) -> FighterSelect:
	for k in pads:
		InputReader.seats[k] = PADS[k]
	_game._pick_fighters(_game._pick_stage)
	_step()
	return _game.chooser


func _step(times := 1, guests: Array = []) -> void:
	for k in times:
		LoopbackTransport.step(_hub)
		_game._physics_process(1.0 / 60.0)
		if _game.chooser != null:
			_game.chooser._physics_process(1.0 / 60.0)
		for g: NetGame in guests:
			if g.over == "":
				g.tick(InputFrame.NEUTRAL)


func _guest(seat: int) -> NetGame:
	var g := NetGame.new(Tuning.from_file(), Moves.from_file(), LoopbackTransport.new(_hub, seat), Bot.think.bind(Bot.Mode.FIGHT))
	g.fighter = "huscarl"
	g.player_name = "Cy"
	return g


func test_two_friends_invite_a_third_and_all_fight() -> void:
	var fire := _fire(2)
	assert_true("invite online" in fire.foot().map(func(h: Array) -> String: return h[2]))
	fire.hold(1, fire._tile(fire._ids.find("chief")).get_center())
	assert_true(fire.drop(1))
	_game._open_camp(LoopbackTransport.new(_hub, 0))
	_step(2)
	assert_eq(_game.chooser, fire, "nobody leaves his seat")
	assert_true(fire.picked[1], "nor his pick")
	assert_eq([fire.own, fire._cpu.size(), fire.code, fire.wait], [2, 2, "TEST", "Waiting for a friend"])
	var guest := _guest(1)
	_step(80, [guest])
	assert_eq([fire._cpu.size(), fire.picked[2], fire._ids[fire.cursor[2]], fire._says(2)[0]], [3, true, "huscarl", "Cy"], "he sits at the fire")
	assert_false(fire.all_ready(), "player 1 has not picked")
	fire.drop(0)
	fire.confirm()
	assert_not_null(_game.picker, "the map")
	assert_null(_game.room, "the room's screen stays away")
	_step(5, [guest])
	assert_not_null(_game.picker)
	_game.picker.chosen.emit(_game.stage_id)
	assert_null(_game.picker)
	for k in 400:
		_game._warm_some()
		_step(1, [guest])
		if guest.session != null and _game.net.session != null:
			break
	assert_not_null(guest.session, "the fight began by itself: %s" % _game.net.status)
	_step(5, [guest])
	assert_eq(guest._seats, PackedInt32Array([0, 0, 1]))
	assert_eq([_game.sim, _game.count, _game.sim.fighter_names[1], _game.sim.fighter_names[2]], [_game.net.session.sim, 3, "chief", "huscarl"])
	assert_eq([_game._pads_of(0), _game._pads_of(1), _game._pads_of(2)], [[PADS[0]], [PADS[1]], []], "each his own pad's rumble")
	guest.leave()


func test_a_cpu_leaves_the_fire_and_a_pad_moves_up_with_his_pick() -> void:
	InputReader.seats[0] = PADS[0]
	InputReader.seats[2] = PADS[2]
	_game._pick_fighters(_game._pick_stage)
	_step()
	var fire: FighterSelect = _game.chooser
	assert_eq(fire._cpu, [false, true, false] as Array[bool])
	fire.hold(2, fire._tile(fire._ids.find("chief")).get_center())
	fire.drop(2)
	_game._open_camp(LoopbackTransport.new(_hub, 0))
	_step(2)
	assert_eq([fire._cpu, InputReader.seats.slice(0, 3)], [[false, false] as Array[bool], [PADS[0], PADS[2], -1]])
	assert_eq([fire.picked[1], fire._ids[fire.cursor[1]]], [true, "chief"])
	assert_false(fire._open(), "no CPU goes online")


func test_back_twice_closes_the_room_and_a_lost_room_says_so() -> void:
	var fire := _fire(2)
	_game._open_camp(LoopbackTransport.new(_hub, 0))
	_step(2)
	fire.back.emit()
	assert_not_null(_game.net, "asked first")
	fire.back.emit()
	assert_null(_game.net)
	_step(2)
	assert_eq([_game.chooser, fire.code, fire.together, fire._cpu.size()], [fire, "", false, 2], "at the fire still")
	_hub = LoopbackTransport.hub(5, 0, 0, 0)
	_game._open_camp(LoopbackTransport.new(_hub, 0))
	_game.net.net.error = "Could not reach the room server: check your internet and try again"
	_step(2)
	assert_null(_game.net)
	assert_eq([_game.chooser, fire._told], [fire, "Could not reach the room server: check your internet and try again"])


## The room is lost while the host picks the map: back at the fire, which says why, not into a fight with a CPU.
func test_a_room_lost_on_the_stage_select_leads_back_to_the_fire() -> void:
	var fire := _fire(2)
	_game._open_camp(LoopbackTransport.new(_hub, 0))
	_step(2)
	fire.drop(0)
	fire.drop(1)
	fire.confirm()
	assert_not_null(_game.picker)
	_game.net.net.error = "Lost the room server, so nobody can join this room: make a new one"
	_step(2)
	assert_null(_game.net)
	assert_null(_game.picker)
	assert_not_null(_game.chooser)
	assert_eq(_game.chooser._told, "Lost the room server, so nobody can join this room: make a new one")


## After a finished fight the invite starts a fresh one behind the fire: its results do not open under the room.
func test_an_invite_after_a_finished_fight_leaves_its_results_behind() -> void:
	_fire(2)
	_game.sim.fighters[1].lives = 0
	_game._won_at = 0
	assert_ne(_game.sim.winner(), -1)
	_game._open_camp(LoopbackTransport.new(_hub, 0))
	assert_eq([_game.sim.winner(), _game._won_at], [-1, -1])


## A friend online on seat 2 is nobody on keyboard 2: the arrows stay player 1's. The friends sit by seat, not as they were linked.
func test_the_arrows_stay_player_ones_and_friends_sit_by_seat() -> void:
	var fire := _fire(0)
	_game._open_camp(LoopbackTransport.new(_hub, 0))
	var late := _guest(2)
	var early := _guest(1)
	early.player_name = "Di"
	_step(80, [late, early])
	assert_eq([fire.own, fire._says(1)[0], fire._says(2)[0]], [1, "Di", "Cy"])
	fire._played[0] = false
	var key := InputEventKey.new()
	key.physical_keycode = KEY_RIGHT
	key.pressed = true
	fire._input(key)
	assert_true(fire._played[0], "the arrow was his")
	late.leave()
	early.leave()


func test_a_page_that_joins_brings_two_only_when_asked() -> void:
	for k in 2:
		InputReader.seats[k] = PADS[k]
	_game._pick_fighters(func() -> void: _game._go_online("test", LoopbackTransport.new(_hub, 1)), true)
	_step()
	var fire: FighterSelect = _game.chooser
	assert_eq([fire.online, fire._cpu.size(), fire._invites()], [true, 1, "more players here"], "as always: every pad is his")
	fire.invite.emit()
	_step()
	assert_eq([fire.online, fire._cpu.size(), fire._invites()], [false, 2, ""])
	fire.drop(0)
	fire.drop(1)
	fire.confirm()
	assert_eq([_game.net.more.size(), _game._party], [1, 2])


func test_no_invite_after_a_match_in_solo_or_without_a_network() -> void:
	_game.invites = false
	assert_eq(_fire(1)._invites(), "")
