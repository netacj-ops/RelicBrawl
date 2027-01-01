class_name Looking
extends RefCounted
## Random match on screen: the wait for anybody who looks too (net/random_match.gd), a fight against the computer or the
## practice room meanwhile, both cards once somebody is there, and the results' ways on. view/main.gd holds one while it lasts.

const SHOW_MS := 5000  # both cards, before the fight
const QUIET_MS := 60000  # nobody came for so long: that is said
const COME_MS := 20000  # the other one has this long to come into the room
const START_MS := 120000  # and both this long until the fight
const TRIES := 3  # so many rooms in a row that came to nothing

static var go_on := false  # the scene is made anew to look for the next opponent (view/main.gd _leave)

static var connects := true  # the tests have no server

var meanwhile := false  # he trains or fights the computer while the search goes on
var _game: Node
var _search: RandomMatch = null  # null: in a room
var _why := ""  # why it ended
var _since := 0
var _room := {}  # RandomMatch.found
var _room_at := 0
var _met := 0  # since when both are linked
var _tries := 0
var _fought := false


func _init(game: Node) -> void:
	_game = game
	go_on = false
	_since = Time.get_ticks_msec()
	_look()


func _look(back := "") -> void:
	_why = ""
	_search = RandomMatch.new()
	if connects:
		_search.open(_rooms(), BuildId.value(), back)
	_game._asked = ""


func _rooms() -> String:
	var rooms: String = _game._param("rooms")
	return rooms if rooms != "" else NetGame.ROOMS


func tick() -> void:
	if _search != null:
		_search.poll()
		if not _search.found.is_empty():
			_enter()
		elif _search.error != "":
			_fail(_search.error)
	elif _game.net != null:
		_watch()
	if _game.net == null and not meanwhile and _game.looking == self:
		_game._show_room()


func _enter() -> void:
	_room = _search.found
	var wire := WebRtcTransport.new()
	wire.relay_only = true
	if Account.trusts(_game._param("rooms")):
		wire.key = Account.key()  # for befriending alone: nothing is rated there
	wire.open("%s/room/%s?pass=%s" % [_rooms(), _room["code"], _room["pass"]], BuildId.value())
	join(wire)


## Somebody is there: into the room over `wire` (a test has its own).
func join(wire: Transport) -> void:
	Sfx.ui("match_found")
	_search.close()
	_search = null
	_met = 0
	_room_at = Time.get_ticks_msec()
	if meanwhile:
		_leave_practice()
	_game._close_menu()
	_game._open_net("", wire)
	var net: NetGame = _game.net
	net.stranger = true
	net.rules = RandomMatch.rules()
	net.lives = net.rules.lives
	net.time_frames = MatchClock.frames(RandomMatch.MINUTES)
	net.stage_id = StageSelect.draw("", RandomMatch.MAPS)


## The room until the fight: it begins by itself, and who is left alone goes on looking.
func _watch() -> void:
	var net: NetGame = _game.net
	if net.session != null:
		_fought = true
	if _fought:
		return
	var now := Time.get_ticks_msec()
	var here: bool = not net.net.peers().is_empty()
	if here and _met == 0:
		_met = now
	if here and net.net.me == 0 and now - _met >= SHOW_MS and net.can_start():
		net.confirm()
		return
	var gone: bool = not here and net.net.joining().is_empty() and (_met > 0 or now - _room_at > COME_MS)
	if net.over == "" and not gone and now - _room_at < START_MS:
		return
	var why: String = net.over if net.over != "" else "Could not connect to your opponent"
	_drop_room()
	_tries += 1
	if _tries >= TRIES or why.contains("relay"):
		_fail(why)
	else:
		_look(_room.get("pass", ""))  # first in line again


func _drop_room() -> void:
	_game.net.leave()
	_game.net = null
	InputReader.tuning = _game.tuning
	_game.hud.lobby = false
	_game.hud.banner = ""
	_game.hud.corner = ""


func _fail(why: String) -> void:
	if _search != null:
		_search.close()
		_search = null
	_why = why
	if meanwhile:  # his fight goes on, without the search
		_game.hud.show_message(why + ": the search has ended", 360)
		_game.looking = null


func _nobody() -> bool:
	return Time.get_ticks_msec() - _since >= QUIET_MS


## What the room's screen shows (RoomScreen.of's words).
func state() -> Dictionary:
	var net: NetGame = _game.net
	if net != null:
		var s := RoomScreen.of(net, false)
		s.code = ""
		if net.over != "":
			s.again = true
			return s
		var left: int = ceili((SHOW_MS - (Time.get_ticks_msec() - _met)) / 1000.0) if _met > 0 else 0
		s.merge({"head": "Challenger", "big": false, "begin": false, "kind": -1, "friend": _met > 0, "lines": PackedStringArray(),
			"wait": "The fight begins in %d" % left if left > 0 else ("Loading the fighters" if _met > 0 else "Connecting"), "note": words()}, true)
		return s
	var out := {"head": "Random match", "code": "", "big": false, "wait": "", "lines": PackedStringArray(), "note": words(), "kind": -1,
		"cards": [[0, PlayerNames.list[0], Profile.card(Profile.name_of(), _game.picks[0])]], "begin": false, "friend": false, "over": _why != "", "again": _why != ""}
	if _why != "":
		out.head = "No opponent"
		out.cards = []
		out.lines = RoomScreen.wrapped(_why)
		return out
	out.lines = PackedStringArray(["Nobody is looking right now" if _nobody() else "Anyone else looking for a fight"])
	out.wait = "Looking for an opponent"
	out.begin = true
	out.act = "Fight the computer" if _nobody() else "Train meanwhile"
	return out


static func words() -> String:
	return "1 on 1, 3 lives, %d minutes, never rated" % RandomMatch.MINUTES


## Enter, Start or the chosen word. True: it was for this.
func confirm() -> bool:
	if _game.net != null:
		if _game.net.over != "" and _game.room != null:
			if _game.room.again():
				next()
			else:
				_game._leave()
			return true
		if _game.results != null and (_game.net.over != "" or Time.get_ticks_msec() - _room_at > RandomMatch.REMATCH_MS):
			next()  # the other one is gone, or the relay's login would run out in the middle of a rematch
			return true
		return not _fought  # the fight begins by itself
	if meanwhile:
		return false
	Tempest.Sound.play("click")
	if _why == "":
		_practise(_nobody())
	elif _game.room != null and _game.room.again():
		_since = Time.get_ticks_msec()
		_tries = 0
		_look()
	else:
		_game._open_menu("Random match")
	return true


## Esc, Back or Leave. True: it was for this.
func back() -> bool:
	if meanwhile or _fought:
		return false
	if _game.net != null:
		_drop_room()
	Tempest.Sound.play("back")
	_game._open_menu("Random match")
	return true


## The practice room, or a fight against the computer, while the search goes on.
func _practise(fight: bool) -> void:
	meanwhile = true
	_game.room.queue_free()
	_game.room = null
	_game.cpu_mode = Bot.Mode.FIGHT if fight else Training.start()
	_game.paused = false
	_game._want = 2
	_game._restart()
	_game.hud.show_message("A drum calls you when somebody is there", 300)


func _leave_practice() -> void:
	meanwhile = false
	if Training.on:
		_game.cpu_mode = Training.leave()
	_game.hud.corner = ""
	_game.paused = false
	_game._restart()  # no results of the fight that is left behind


## The results' small words.
func choices() -> Array:
	return [["Next opponent", next], ["Never again", func() -> void:
		RandomMatch.never_again(_room.get("foe", ""))
		_game.hud.show_message("You two will not meet again", 240)]]


func next() -> void:
	go_on = true
	_game._leave()


## The menu opens: the search is over.
func stop() -> void:
	if _search != null:
		_search.close()
	if _game.room != null:
		_game.room.queue_free()
		_game.room = null
	_game.looking = null
