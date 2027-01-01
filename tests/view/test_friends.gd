extends GutTest
## Friends (net/friends.gd): what the server's words make of the list, its screen, the key on the results and a page, and a friend's call.
## The server's own rules: net/worker/test/rated.test.mjs.


## A line whose words are kept.
class Line:
	extends Friends
	var sent: Array = []

	func _process(_delta: float) -> void:
		pass

	func _tell(msg: Dictionary) -> void:
		sent.append(msg)

	func say(msg: Dictionary) -> void:
		_take(JSON.parse_string(JSON.stringify(msg)))  # JSON's numbers are floats


class RoomWire:
	extends LoopbackTransport
	var said: Array = []

	func tell_room(text: String) -> void:
		said.append(JSON.parse_string(text) if text != "ping" else {})


var _was: Dictionary
var f: Line


func before_each() -> void:
	_was = Records.data.duplicate(true)
	f = add_child_autofree(Line.new("ws://localhost:1"))
	Friends.now = f
	f._same_player()  # else the first look finds another one and begins anew
	f.say({"all": [{"id": 3, "is": "friends", "on": false, "mmr": 1500}, {"id": 4, "is": "friends", "on": true, "mmr": 1000, "name": "Bo", "card": {"title": "x", "card": "fjord"}},
		{"id": 5, "is": "asks", "name": "Al", "card": {}}, {"id": 6, "is": "blocked"}, {"id": 7, "is": "odd"}, {"id": -2, "is": "asks"}, "x"]})


func after_each() -> void:
	Friends.now = null
	Friends.inviting = 0
	Records.data = _was


func test_the_list_is_checked_and_a_name_stays_on_this_device() -> void:
	assert_eq(f.sorted(), [5, 4, 3, 6], "who asks first, then who is there")
	assert_eq([f.list[4].card.card, f.list[4].card.title, f.list[3].mmr], ["fjord", "", 1500])
	f.say({"friend": {"id": 4, "is": "friends", "on": false, "mmr": 1010}})
	assert_eq([f.name_of(4), f.list[4].on, f.knows("Bo"), f.knows("Al")], ["Bo", false, true, false], "gone, his name is kept")
	var copy: Dictionary = Profile.to_copy(Profile.name_of())
	assert_false(JSON.stringify(copy).contains("Bo"), "and is never sent to the server")
	assert_eq(Records.clean(JSON.parse_string(JSON.stringify(Records.data)))["players"][Profile.name_of()]["friends"]["4"]["name"], "Bo", "the file keeps it")
	f.say({"friend": {"id": 4, "is": ""}})
	assert_false(f.list.has(4) or Profile.look(Profile.name_of())["friends"].has("4"), "off the list, forgotten")


func test_the_screen_asks_twice_before_it_removes() -> void:
	var screen: FriendsScreen = add_child_autofree(FriendsScreen.new())
	watch_signals(screen)
	assert_eq([screen.lines.size(), screen._cards.size()], [5, 4])
	assert_eq(Friends.own().show, true)
	screen.step_line(0, 1)
	assert_eq(Friends.own().show, false, "his friends do not see him")
	screen._open(4)
	var one: FriendsScreen.One = screen.get_children().filter(func(c: Node) -> bool: return c is FriendsScreen.One)[0]
	assert_eq(one.lines.map(func(b: Button) -> String: return b.text), ["Invite", "Remove", "Block"])
	one.lines[0].pressed.emit()
	assert_signal_emitted_with_parameters(screen, "invite", [4])
	one._choose(1)
	one.lines[1].pressed.emit()
	assert_eq(f.sent, [], "not at once")
	one.lines[1].pressed.emit()
	assert_eq(f.sent, [{"remove": 4}])
	f.say({"friend": {"id": 4, "is": ""}})
	await wait_process_frames(2)
	assert_eq(screen.ids, [5, 3, 6], "his page has closed")
	assert_false(is_instance_valid(one))


func _room() -> Array:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	var hub := LoopbackTransport.hub(5, 0, 0, 0)
	var wire := RoomWire.new(hub, 0)
	wire.friends = true
	wire.key = "%032x" % 1
	game._go_online("", wire)
	game.net.room_cards = [[0, "Me", {}], [1, "Cy", {}]]
	return [game, wire]


func test_the_key_asks_the_only_other_one() -> void:
	var made := _room()
	var game: Node2D = made[0]
	var wire: RoomWire = made[1]
	assert_eq(game._other(), 1)
	assert_eq(game._bond(1), ["Add friend", true])
	assert_eq(game._bond(0), [], "not himself")
	game._befriend(1)
	assert_eq(wire.said[-1], {"befriend": 1.0})
	wire.take_bond({"befriend": 1.0, "is": "asked", "id": 9.0})
	game._tick_friends()
	assert_eq(game._bond(1), ["Asked", false])
	assert_eq(Profile.look(Profile.name_of())["friends"]["9"]["name"], "Cy")
	wire.take_bond({"befriend": 1.0, "is": "asks", "id": 9.0})
	assert_eq(game._bond(1)[1], true, "he may say yes")
	wire.take_bond({"befriend": 1.0, "is": "friends", "id": 9.0})
	assert_eq(game._bond(1), ["Friends", false])
	wire.take_bond({"befriend": 0.0, "is": "asks"})
	wire.take_bond({"befriend": 99.0, "is": "asks"})
	assert_eq(wire.bonds.keys(), [1], "only a real seat")
	wire.key = ""
	assert_eq(game._bond(1), [], "without an account there are no friends")
	game.net.room_cards.append([2, "Di", {}])
	assert_eq(game._other(), -1, "with more of them by their pages")
	await wait_process_frames(1)


func test_a_call_hangs_on_the_menu_and_goes_to_the_room() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	f.say({"call": 5, "code": "ABCDE"})
	assert_eq(f.call_from, {}, "only a friend calls")
	f.say({"call": 4, "code": "AB/DE"})
	assert_eq(f.call_from, {}, "and only to a room")
	f.say({"call": 4, "code": "ABCDE"})
	game._close_menu()
	game._tick_friends()
	assert_null(game.banner, "not in a fight")
	game._open_menu()
	game._tick_friends()
	assert_eq(game.banner.code, "ABCDE")
	assert_true(game._friend_key())
	assert_not_null(game.chooser, "his fighter, then the room")
	game._tick_friends()
	assert_null(game.banner)
	await wait_process_frames(1)


func test_who_is_invited_is_called_once_the_room_is_open() -> void:
	var made := _room()
	Friends.inviting = 4
	made[1].code = ""
	made[0]._tick_friends()
	assert_eq(f.sent, [], "no room yet")
	made[1].code = "QWERT"
	made[0]._tick_friends()
	made[0]._tick_friends()
	assert_eq(f.sent, [{"call": 4, "code": "QWERT"}], "once")
	made[0]._open_menu()
	assert_eq(Friends.inviting, 0)
	await wait_process_frames(1)
