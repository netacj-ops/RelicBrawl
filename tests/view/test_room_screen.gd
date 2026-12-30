extends GutTest
## The online room's screen (view/room_screen.gd): what each wait says, that each has an end in plain words, and the way back.

const Main := preload("res://view/main.gd")


## A room as the rooms server and the links would have it.
class Wire:
	extends Transport
	var in_room := PackedInt32Array()
	var coming := PackedInt32Array()

	func peers() -> PackedInt32Array:
		return in_room

	func joining() -> PackedInt32Array:
		return coming


func _net(seat: int, in_room := [], coming := []) -> NetGame:
	var w := Wire.new()
	w.me = seat
	w.code = "" if seat < 0 else "K7M4Q"
	w.in_room = PackedInt32Array(in_room)
	w.coming = PackedInt32Array(coming)
	return NetGame.new(Tuning.from_file(), Moves.from_file(), w, Bot.think.bind(Bot.Mode.FIGHT))


func test_every_wait_says_what_for() -> void:
	var s := RoomScreen.of(_net(-1), true)
	assert_eq([s.head, s.wait, s.code], ["New room", "Asking the room server", ""], "making a room")
	s = RoomScreen.of(_net(-1), false, "k7m4q")
	assert_eq([s.head, s.wait, s.code], ["Joining", "Asking the room server", "K7M4Q"], "the code typed is seen at once")
	s = RoomScreen.of(_net(0), true)
	assert_eq([s.big, s.code, s.wait, s.friend], [true, "K7M4Q", "Waiting for a friend", false])
	s = RoomScreen.of(_net(0, [], [1]), true)
	assert_eq([s.wait, s.begin], ["Player 2 is connecting", false])
	s = RoomScreen.of(_net(1), false)
	assert_eq([s.head, s.wait], ["Joining", "Reaching your friend"])
	var guest := _net(1, [0])
	s = RoomScreen.of(guest, false)
	assert_eq([s.head, s.wait, s.friend], ["You are in", "Waiting for the host", true])
	guest.loading = true
	assert_eq(RoomScreen.of(guest, false).wait, "Loading the fighters")


func test_the_host_begins_once_all_are_ready() -> void:
	var host := _net(0, [1])
	var s := RoomScreen.of(host, true)
	assert_eq([s.wait, s.begin, s.friend], ["Player 2 is connecting", false, true])
	host._links[1] = 1
	assert_eq(RoomScreen.of(host, true).wait, "Player 2 is loading")
	host._has[1] = [host.fighter]
	s = RoomScreen.of(host, true)
	assert_eq([s.wait, s.begin], ["", true], "nothing to wait for")
	host.loading = true
	assert_eq(RoomScreen.of(host, true).wait, "Loading the fighters")


func test_every_end_has_plain_words_and_no_ticker() -> void:
	for c: Array in [["Could not reach the room server: check your internet and try again", "No answer", true], ["No room with that code", "Not joined", true],
			["Online play works in the browser version only", "Not joined", false]]:
		var net := _net(-1)
		net.over = c[0]
		var s := RoomScreen.of(net, false, "K7M4Q")
		assert_eq([s.head, s.again, s.over, s.wait], [c[1], c[2], true, ""], c[0])
		assert_eq(" ".join(s.lines), c[0])
		for row: String in s.lines:
			assert_lte(row.length(), RoomScreen.ROW)


func test_all_states_can_be_shown() -> void:
	var room: RoomScreen = add_child_autofree(RoomScreen.new(false, "K7M4Q"))
	var ended := _net(-1)
	ended.over = "Could not reach the room server"
	for net: NetGame in [_net(-1), _net(0), _net(0, [1]), _net(1), _net(1, [0]), ended]:
		room.show_state(RoomScreen.of(net, false, "K7M4Q"))
		assert_eq(room.wait.visible, net.over == "")
		await wait_process_frames(2)
	assert_true(room.again(), "Try again is first")
	room.turn()
	assert_false(room.again(), "then To the menu")


func test_the_game_shows_it_and_try_again_joins_the_same_room() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	var hub := LoopbackTransport.hub(5, 0, 0, 0)
	game._go_online("test", LoopbackTransport.new(hub, 1))
	assert_eq(game.room.shown.wait, "Reaching your friend")
	game.net._end("Could not connect to player 1: no answer")
	game._physics_process(1.0 / 60.0)
	assert_eq([game.room.shown.head, game.room.again()], ["No answer", true])
	var old: NetGame = game.net
	game._confirm()
	assert_ne(game.net, old, "a new try")
	assert_eq(game._asked, "test", "of the same code")
	await wait_process_frames(1)


func test_it_is_gone_once_the_match_runs() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	var hub := LoopbackTransport.hub(5, 0, 0, 0)
	game._go_online("", LoopbackTransport.new(hub, 0))
	LoopbackTransport.new(hub, 1)
	assert_not_null(game.room)
	game.net._begin(11, 0, 1, PackedInt32Array([0, 1]))
	game._physics_process(1.0 / 60.0)
	assert_null(game.room)
	game.net._end("Everyone else left the game")
	game._physics_process(1.0 / 60.0)
	assert_eq([game.room.shown.head, game.room.shown.again], ["Room closed", false], "after a match only the menu")
	await wait_process_frames(1)


## "Loading the fighters" alone hid that a newer version is out: no pack of the old one ever comes in.
func test_loading_says_how_far_it_is_or_that_a_new_version_is_out() -> void:
	for net: NetGame in [_net(1, [0]), _net(0, [1])]:
		net.loading = true
		Packs.waits = "LOADING 25 OF 100"
		var s := RoomScreen.of(net, net.net.me == 0)
		assert_eq(s.wait, "Loading the fighters")
		assert_eq(s.lines[-1], "Loading 25 of 100")
		Packs.waits = "A NEW VERSION IS OUT: PLEASE REFRESH THE PAGE"
		s = RoomScreen.of(net, net.net.me == 0)
		assert_string_contains(" ".join(s.lines), "A new version is out: please refresh the page")
		for row: String in s.lines:
			assert_lte(row.length(), RoomScreen.ROW)
		net.loading = false
		assert_does_not_have(Array(RoomScreen.of(net, net.net.me == 0).lines), "A new version is out: please refresh")
	Packs.waits = ""
