class_name NetGame
extends RefCounted
## One online session for 2 to 8 players (docs/net/DESIGN.md): the lobby, the start, a Rollback session ticked at
## 60 Hz, the ping, the rematch, and a CPU taking over a player who drops. view/main.gd calls tick() every physics
## frame and draws `session.sim`; this never draws. A seat is a place in the room (0 = the host); a player is a
## fighter's number in the match (the seats in order). A seat may bring several players, friends on one computer
## (`more`): it stands in _seats once for each, side by side, and the first of them speaks for it. The lowest seat still playing is in charge: it starts
## matches and settles who dropped.

const ROOMS := "wss://relic-brawl-rooms.scratch-2026-11-27-0a6e7c.workers.dev"
const MOST := MatchRules.SEATS  # the players a match can have, all computers together
const TIMEOUT_MS := 5000  # this long without a packet from a player: he dropped. Real time, not ticks: after a
# hitch the game runs several ticks a frame to catch up, and they must not count as silence
const LEFT_MS := 1000  # this long without a packet from a player the room says left: he dropped (his tab closed)
const TIME_MAX := 60 * 3600  # the longest time limit (MatchRules.time): an hour
const TAIL := 40  # a dropped player's last inputs passed around, far more than peers can differ by
const SLOW_TICKS := 120  # ticks (2 s) of running ahead of one player before the others read that his computer is slow
const SLOW_FPS := 50.0
const SLOW_ME := "Your computer is running slow: close other tabs, plug it in"
## Physics ticks one frame may run to catch up, online (Godot's default is 8). A 4-player rollback can take most of
## a frame (the audit's #22); 8 of them in one frame on the single-threaded web build make that frame so long that
## the next is due at once, and the page never gets to its network messages. A late game waits for the others
## (Rollback's time sync), so fewer catch-up ticks cost only a moment of slow motion.
const CATCH_UP := 2
static var _sessions := 0  # NetGames alive: the first one lowers Godot's catch-up, the last one puts it back
static var _catch_up_before := 8
## Shown in every lobby: a browser stops a hidden tab, and after TIMEOUT_MS the others hand his fighter to the CPU.
const KEEP_IN_FRONT := "Keep this window in front: hidden for 5 s, you drop out"
const ALONE := "The room waits 10 minutes for a friend, even behind another window"  # net/worker HOST_DEAD_MS
const WAIT_MS := 1000  # a player silent this long: the banner names him and counts down to the CPU (decision 166)
const GAP_MS := 300  # a player silent this long: a picture in two is left undrawn (needs_gap)
const PAGE_MS := 500  # between two answers to one who asks for a page
const GAP_FRESH_MS := 1500  # this long while pictures wait to reach the graphics card: an undrawn one would lose them
const OPEN_MS := 15000  # after the first Again the others have this long to open the fighter select (the owner), unless all press Again
const CHOOSE_MS := 20000  # and who has it open has this long to choose
const READ_MS := 10000  # and then the new fighters' art this long to be read
const STILL_MS := 40000  # a start waits this long for a friend who is not ready and gets no further (_waits_for): longer than two
# players may take to link (WebRtcTransport.RETRY_MS + LINK_MS), or a link that fails puts both of them out
const MOST_MS := 180000  # and this long in all, however well he gets on
const PING := 2
const TICK_WAIT_MS := 17  # the old reading (lowest_ping off): the smoothed mean less a tick's wait at each end
static var lowest_ping := true  # the switch back, should rooms feel worse with it
const PING_KEEP := 8  # a ping waits for a drawn frame at each end before it is read, long on a slow page: the lowest of
# this many (4 s) waited least and is the link's own round trip, at any frame rate (the 4-player lag hunt, 23 Dec)
const PONG := 3
const HIDDEN := "This window was hidden too long, so you dropped out"

var net: Transport
var session: Rollback = null  # null until the match starts; a new one for each rematch
var me := -1  # this player's number in the match
var more: Array[Dictionary] = []  ## the other players on this computer, in order: [{"fighter", "name", "alt"}], in a LINEUP match "line" too; carried like his own
var status := ""  # what the lobby is doing, for the screen
var stage_id: String = StageView.IDS[0]  ## the host sets his pick before the start; guests get it in the start message, and every sim is built on it
var rules := MatchRules.new()  ## the room's rules, the host's as the stage is: every start (a rematch and a decider too) carries them whole, guests take them clamped
var lives: int:  ## the room's stocks (rules.lives): 0 = the tuning's
	get: return rules.lives
	set(v): rules.lives = clampi(v, 0, StageSelect.STOCKS_MAX)  # capped as a guest caps them: lives=150 on the command line must not split host and guests
var time_frames: int:  ## the room's time limit as Sim.time_frames counts it, the countdown in it (rules.time has none): 0 = no clock
	get: return rules.time + Sim.START_COUNT - Sim.GO_FRAMES if rules.time > 0 else 0
	set(v): rules.time = clampi(v - Sim.START_COUNT + Sim.GO_FRAMES, 0, TIME_MAX)
var fighter := "knight"  ## this player's pick (content/fighters): guests tell the host, whose start message carries every seat's
var line := PackedStringArray()  ## LINEUP (MatchRules.lines): this player's fighters in order as far as he has picked them, `fighter` the first; carried like it
var fighters := PackedStringArray()  # the last start's, one per seat in _seats: a rematch keeps them
var player_name := ""  ## this player's name (view/player_names.gd), "" = "P1"...; carried like his fighter
var card := {}  ## his player card (Profile.card): only shown, in no start, rule or checksum; each in `more` may have one too
var own_page := Callable()  ## own_page.call(k): the page of the k-th player of this computer as others may see it (Profile.page), {}: closed
var _shown_pages := {}  # [seat, k] -> the page asked for, checked; null: no answer yet
var _page_told := {}  # seat -> when his last question was answered, ms
var room_cards: Array = []  # everybody's in the room, as the host last told it: [seat, name, card] each, friends on one computer side by side
var _cards: Dictionary = {}  # guest seat -> his, checked
var names := PackedStringArray()  # the last start's, one per seat, each cleaned ("" = the default)
var rated: Rated  # the room's fights for rating
var _own_rules: MatchRules = null  # the host's, while such a fight is played by its own
var stranger := false  ## the other one was found by random match (net/random_match.gd): two players, its rules and maps, and both must want the rematch
var _agreed: Dictionary = {}  # then: seat -> he pressed Rematch
var notice := ""  # a one-off line for the screen ("Player 3 left..."); the view empties it
var over := ""  # why the session ended (an error, everyone left, a desync); empty while it is alive
var ping_ms := -1  # the worst round trip among the players
var alt := -1  ## the colour he picked for his fighter, 0 to 5 (MatchRules.alts), -1 = dealt out; carried like his fighter
var delay_choice := -1  ## the host's input delay, 0 to 4 (the lobby's setting); -1 = from the ping (Rollback.delay_for)
var room_delay := ""  # a guest's lobby: the room's input delay as the host last told it, "2 frames (set by host)"
var loading := false  ## the view is still reading art (view/main.gd): this player is not ready, so no match starts and stalls on it
var progress := 0  ## the view's: grows with every byte and picture read while `loading`; the host is told, so he can tell slow from stuck
var choosing := false  ## this player has the fighter select open after a match, or the stage select (_mapping); set with choose()
var _mapping := false  # it is the stage select: only whoever is in charge
var next_map := ""  ## in charge only: the stage picked on the results for the next match, "" = none (set_next_map; _start() takes it)
var _next_thin := true  # and its platforms on or off: the rules get them only with it
var slow := ""  # in a match: "<name>'s computer is running slow", or that this one is; else empty. Each game works it out itself
var waiting := ""  # in a match: "Waiting for <name>, CPU takes over in 3", while a player is silent; else empty
var _tuning: Tuning
var _moves: Moves
var _bot: Callable
var _seats := PackedInt32Array()  # the match's seats, in player order
var _gone: Dictionary = {}  # seat -> true: dropped in this match, the CPU plays him
var _frozen: Dictionary = {}  # seat -> true: being dropped, his packets are no longer taken
var _drops: Dictionary = {}  # in charge only: seat being dropped -> {seat: [known, tail]} answers so far
var _told: Dictionary = {}  # frozen seat -> the seat in charge that was told about it
var _heard: Dictionary = {}  # seat -> when his last packet came, ms
var _pings: Dictionary = {}  # seat -> round trip, ms: the lowest of his last PING_KEEP
var _ping_log: Dictionary = {}  # seat -> those round trips, oldest first
var _links: Dictionary = {}  # the host's lobby: guest seat -> how many players he is connected to
var _picks: Dictionary = {}  # the host's lobby: guest seat -> his fighter
var _lines: Dictionary = {}  # and guest seat -> his line so far, checked (MatchRules.line)
var _has: Dictionary = {}  # and guest seat -> the fighters he has read
var room_stage := ""  # the next match's stage as the host last told it, in the lobby and after a match: the view reads its pictures ahead
var room_platforms := true  # and with its platforms or without: a map picked on the results has its own, which are not in the rules (next_platforms)
var _drawn := ""  # the host's: the stage the rules' Random drew for the next rematch (_next_stage)
var room_picks := PackedStringArray()  # everyone's fighters as the host last told, for the view to read; the host's own list
var room_lines: Dictionary = {}  # LINEUP: seat -> the lines of who plays there, as far as picked, for every screen: as the host last told, his own list on the host
var has := Sim.fighter_list()  # the fighters this player has read: all, for a game with no view; view/main.gd empties it and fills it
var _names: Dictionary = {}  # the host's lobby: guest seat -> his name, cleaned
var _alts: Dictionary = {}  # and guest seat -> the colour he picked
var _more: Dictionary = {}  # and guest seat -> the other players on his computer, as `more`, checked
var _people := 0  # a guest's lobby: the players in the room, as the host last told
var _choosing: Dictionary = {}  # seat -> he has the fighter select open after the match, or (true) the stage select
var _open_until := 0  # in charge only: the rematch was asked for, and until when (ms) somebody may still open the select; 0: not asked
var _until := 0  # and until when it waits for people, later if somebody opened it in time
var _done: Dictionary = {}  # seat -> true: he pressed Again, or was choosing after it was pressed
var _given: Dictionary = {}  # seat -> true: he has had his CHOOSE_MS
var _unready: Dictionary = {}  # in charge only: seat linked but not ready -> [since when a start waits for him, when he last got further], ms
var _parts: Dictionary = {}  # the host's: seat still loading -> the `progress` he last told
var _hurry := 0  # the others: hurry(), as whoever is in charge last told
var _their_pings: Dictionary = {}  # seat -> the worst round trip he reported, ms: the input delay covers guest-to-guest links
var _room_start := PackedInt32Array()  # the host's: rules.start and rules.teams as picked, for the next lobby; _reseat() cuts them to who plays
var _room_teams := PackedInt32Array()
var _setup: Dictionary = {}  # the match's seed, delay, seats, stage, fighters and rules: with the inputs, a full replay
var _host_seen := false
var _start_wanted := false  # the host pressed Enter while someone was still connecting
var _said_ready := 0
var _said_room := false
var _began := 0  # when the match began, ms
var _ticked := 0  # when this game last ticked, ms
var _match := 0
var _ticks := 0
var _slowest := 0  # the longest session tick since the last NET line, in usec (re-stepped frames included)
var _since: Dictionary = {}  # the host's lobby: seat still connecting -> since when, ms
var _reopened := false  # the match is decided and the room takes players again, for the rematch (decision 167)
var _behind: Dictionary = {}  # player -> ticks (with a slow decay) this game has run ahead of him; -1: this game's own slow frames
var _stood_at := 0  # when this game last came back from standing still for over TIMEOUT_MS (a hidden tab), ms


## `net` is already opening its room. `bot` is func(sim, player) -> input, for a dropped player's fighter.
func _init(tuning: Tuning, moves: Moves, net_: Transport, bot: Callable) -> void:
	_tuning = tuning
	_moves = moves
	net = net_
	rated = Rated.new(net_)
	rated.go.connect(confirm)
	_bot = bot
	if _sessions == 0:
		_catch_up_before = Engine.max_physics_steps_per_frame
		Engine.max_physics_steps_per_frame = mini(CATCH_UP, _catch_up_before)
	_sessions += 1


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_sessions -= 1
		if _sessions == 0:
			Engine.max_physics_steps_per_frame = _catch_up_before


## One 60 Hz tick with this player's input, and those of `more` in order. True when the sim stepped a new frame (its events are fresh).
func tick(local_input: int, others_input := PackedInt32Array()) -> bool:
	if over != "":
		if rated.id != "":  # only the room's word on that fight is still to come
			net.poll()
			rated.tick()
		return false
	var now: int = Time.get_ticks_msec()
	if _ticked > 0 and now - _ticked > 1000:
		# This game itself stood still (a hidden tab, a busy PC): that is not the others' silence.
		print("NET seat %d stood still for %d ms" % [net.me, now - _ticked])
		for seat: int in _heard:
			_heard[seat] = now
		_began = now
		if now - _ticked > TIMEOUT_MS:
			_stood_at = now  # long enough for the others to have dropped this player: if they did, he is told why
	_ticked = now
	for m: Array in net.poll():
		_read(m[0], m[1], m[2])
	if net.error != "":
		# In a match the room's only word is the host's kick (Transport.reopen): if this window stood still, that is why.
		return _end(_out(net.error, _back_in(true)) if session != null else net.error)
	if over != "":
		return false
	if net.me < 0:
		status = "Connecting to the room..."
		return false
	rated.tick()
	var others: PackedInt32Array = net.peers()
	_ticks += 1
	if session == null or _reopened:  # his silence starts when he links: not at the last word of whoever had the seat before
		for seat: int in _heard.keys():
			if not seat in others and (session == null or not seat in _seats or _gone.has(seat)):
				_heard.erase(seat)
				for told: Dictionary in [_links, _picks, _lines, _names, _has, _alts, _more, _cards, _choosing, _pings, _ping_log]:  # nor is he ready by what they said, or as near
					told.erase(seat)
		for waited: Dictionary in [_unready, _parts]:  # however he went: back on his seat, his time starts afresh
			for seat: int in waited.keys():
				if not seat in others:
					waited.erase(seat)
	if _ticks % 30 == 1:
		for seat in others:
			net.send(seat, _stamp(PING, Time.get_ticks_msec()))
	if session == null:
		_lobby(others)
		return false
	if _open_until > 0 and _in_charge() == net.me:
		_again()
	return _play(others, local_input, others_input)


## True when the host may start: someone joined, every guest says he is connected to everyone, and nobody the room
## seated is still connecting.
func can_start() -> bool:
	var others: PackedInt32Array = net.peers()
	if net.me != 0 or loading or session != null or others.is_empty() or not net.joining().is_empty():
		return false
	return Array(others).all(_is_ready) and _lined_up(net.me) and not _too_many(people(Array(others))) and _read_all(has)


## The player on `seat` has reached everyone and read every fighter picked. Only the host is told what he has read.
func _is_ready(seat: int) -> bool:
	return _links.get(seat, -1) == net.peers().size() and (net.me != 0 or (_lined_up(seat) and _read_all(_has.get(seat, []))))


## Asked each tick once a start is wanted: does it still wait for the player on `seat`? Not for ever: a first visit on a
## slow line may take MOST_MS from when it was asked for or he linked, but one who gets no further is given up after STILL_MS.
func _waits_for(seat: int) -> bool:
	if _is_ready(seat):
		_unready.erase(seat)
		return false
	var now: int = Time.get_ticks_msec()
	var since: Array = _unready.get_or_add(seat, [now, now])
	return now - since[0] <= MOST_MS and now - since[1] <= STILL_MS


## The lines of who plays at `seat`'s computer, as far as picked: one each, himself first. None outside a LINEUP match.
func _lines_of(seat: int) -> Array:
	if rules.mode != MatchRules.Mode.LINEUP:
		return []
	return [line if seat == net.me else _lines.get(seat, PackedStringArray())] + _more_of(seat).map(func(one: Dictionary) -> PackedStringArray:
		return one.get("line", PackedStringArray()))


## Everybody at `seat`'s computer has picked his whole line, or needs none.
func _lined_up(seat: int) -> bool:
	return _lines_of(seat).all(func(l: PackedStringArray) -> bool: return l.size() >= rules.line_size)


func _too_many(many: int) -> bool:
	return many > most()


## The players this room's match can have: fewer in a LINEUP match.
func most() -> int:
	return 2 if stranger else MatchRules.LINE_MOST if rules.mode == MatchRules.Mode.LINEUP else MOST


## True when `read` holds every fighter picked in the room.
func _read_all(read: Variant) -> bool:
	return _picked().all(func(id: String) -> bool: return id in read)


## The host's: every fighter picked in the room.
func _picked() -> Array:
	var out: Array = [fighter]
	for id: String in _picks.values() + ([more] + _more.values()).reduce(func(all: Array, page: Array) -> Array:
			return all + page.map(func(one: Dictionary) -> String: return one.fighter), []):
		if not id in out:
			out.append(id)
	for seat: int in [net.me] + _links.keys():
		for l: PackedStringArray in _lines_of(seat):
			for id in l:
				if not id in out:
					out.append(id)
	return out


## The other players on `seat`'s computer, as it told them, or (it told nothing yet) as many as it had in the match.
func _more_of(seat: int) -> Array:
	if seat == net.me:
		return more
	var had := []
	had.resize(maxi(_seats.count(seat) - 1, 0) if not _gone.has(seat) else 0)
	return _more.get(seat, had.map(func(_n: Variant) -> Dictionary: return {}))


## How many play in this room, this computer's own and those of `seats`.
func people(seats: Array) -> int:
	return seats.reduce(func(sum: int, seat: int) -> int: return sum + 1 + _more_of(seat).size(), 1 + more.size())


## "Player 3", or for several on one computer "Players 3 and 4". Counted seat by seat once a computer brings several;
## else a seat's own number, as always. `is_so`: and "is" or "are".
func who_is(seat: int, is_so := false) -> String:
	var first: int = _first(seat) + 1
	var last: int = first + _more_of(seat).size()
	if first == last:
		return "Player %d%s" % [first, " is" if is_so else ""]
	return "Players %s and %d%s" % [", ".join(range(first, last).map(func(k: int) -> String: return str(k))), last, " are" if is_so else ""]


## The number, from 0, of the first player on `seat`'s computer among all in the room.
func _first(seat: int) -> int:
	var here: Array = Array(net.peers()) + Array(net.joining()) + [net.me]
	if people(here.filter(func(s: int) -> bool: return s != net.me)) == here.size():
		return seat
	return here.reduce(func(n: int, s: int) -> int: return n + (1 + _more_of(s).size() if s < seat else 0), 0)


## The host tells the room who is picked, so each player reads those fighters' art before the start, and no others.
func _tell_picks(others: PackedInt32Array) -> void:
	room_picks = PackedStringArray(_picked())
	room_stage = _next_stage(people(Array(others)))
	room_platforms = next_platforms(people(Array(others)))
	room_lines = _told_lines(others)
	room_cards = _told_cards(others)
	if _ticks % 30 == 2:
		for seat in others:
			_tell(seat, {"picks": Array(room_picks), "lines": room_lines, "cards": room_cards, "rules": rules.to_dict(), "delay": _delay(Array(others) + [net.me]),
				"set": delay_choice >= 0, "stage": room_stage, "platforms": room_platforms, "people": people(Array(others))})


func _told_cards(others: PackedInt32Array) -> Array:
	var out: Array = []
	var all: Array = Array(others) + [net.me]
	all.sort()
	for seat: int in all:
		out.append([seat, _clean(player_name) if seat == net.me else _names.get(seat, ""), card if seat == net.me else _cards.get(seat, {})])
		for one in _more_of(seat):
			out.append([seat, _clean(one.get("name", "")), one.get("card", {})])
	return out


## Asks for the page of the k-th player of `seat`'s computer; page_of() has it once it is there. Only somebody in the room is asked.
func ask_page(seat: int, k := 0) -> void:
	if seat == net.me:
		_shown_pages[[seat, k]] = own_page.call(k) if own_page.is_valid() else {}
	else:
		_shown_pages[[seat, k]] = null
		_tell(seat, {"look": k})


## null: no answer yet; {}: closed.
func page_of(seat: int, k := 0) -> Variant:
	return _shown_pages.get([seat, k])


## The card of player i of this match, {}: not told.
func card_of(i: int) -> Dictionary:
	var beside: Array = rated.on(room_cards).filter(func(one: Array) -> bool: return one[0] == _seats[i]) if i < _seats.size() else []
	var k: int = i - _seats.find(_seats[i]) if not beside.is_empty() else 0
	return beside[k][2] if k < beside.size() else {}


func _told_lines(others: PackedInt32Array) -> Dictionary:
	var out := {}
	if rules.mode == MatchRules.Mode.LINEUP:
		for seat: int in Array(others) + [net.me]:
			out[seat] = _lines_of(seat)
	return out


## The stage of the next match, known before it starts so the host can tell it: one picked on the results, his pick, or under the rules' Random
## the one drawn for the rematch (once: _start() takes it).
func _next_stage(many: int) -> String:
	if _map_counts(many):
		return next_map
	var maps: Array = Array(StageView.IDS).filter(func(id: String) -> bool: return Stage.holds(id, many))
	if _seats.is_empty() or rules.stage_pick != MatchRules.StagePick.RANDOM or rules.sudden:
		return stage_id if stage_id in maps else maps[0]  # a friend came after the pick: the first map with room for all
	if _drawn == "" or _drawn == stage_id or not _drawn in maps:
		_drawn = StageSelect.draw(stage_id, PackedStringArray(maps))
	return _drawn


## On the results, whoever is in charge picked the next match's map; `thin`: with its platforms.
func set_next_map(id: String, thin: bool) -> void:
	if in_charge() and id in StageView.IDS:
		next_map = id
		_next_thin = thin
		room_stage = id  # to read it ahead: once the host is gone nobody tells it (_tell_picks)
		room_platforms = thin


## The map picked on the results is the next match's: a decider stays where it is, and it must hold everybody.
func _map_counts(many: int) -> bool:
	return next_map != "" and not rules.sudden and Stage.holds(next_map, many)


## Has the next match's stage its platforms?
func next_platforms(many := people(Array(net.peers()))) -> bool:
	return _next_thin if _map_counts(many) else rules.platforms


## The lobby's seats for a screen to draw, lowest first: [{"seat": 0, "you": true, "ready": true}, ...].
## Seat 0 is the host. On the host, ready means that player has reached everyone; a guest only sees who it reached.
func players() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if net.me < 0:
		return out
	var others: PackedInt32Array = net.peers()
	var joining: PackedInt32Array = net.joining() if net.me == 0 else PackedInt32Array()  # a guest lists only who it reached
	var seats: Array = Array(others) + Array(joining) + [net.me]
	seats.sort()
	for seat: int in seats:
		out.append({"seat": seat, "you": seat == net.me, "ready": seat == net.me or (not seat in joining and (net.me != 0 or _links.get(seat, -1) == others.size()))})
	return out


## Enter or Start: in the lobby the host starts the match; after a win anyone asks for another.
func confirm() -> void:
	if over != "":
		return
	if session == null:
		if net.me == 0 and rated.want != "" and rated.going == "" and rated.offered(rules, people(Array(net.peers()))):
			if can_start():
				rated.ask(rated.want)
		elif can_start():
			_start(net.peers())
		else:
			_start_wanted = net.me == 0 and not (net.peers().is_empty() and net.joining().is_empty())  # _lobby starts it once all are ready
	elif session.decided():  # not sim.winner(): that can be a guess, and a rematch would end a live match for all
		if _in_charge() == net.me:
			_again(net.me)
		else:
			_tell(_in_charge(), {"again": 1, "ping": ping_ms})


## What player i is called in this match: his name, or "P1" to "P4".
func name_of(player: int) -> String:
	return names[player] if player >= 0 and player < names.size() and names[player] != "" else "P%d" % (player + 1)


## Is this player's fighter played by the CPU now (he dropped)?
func is_bot(player: int) -> bool:
	return player >= 0 and player < _seats.size() and _gone.has(_seats[player])


## A name as it is shown. A stranger's goes through the list of slurs too; "" is "P2".
func _clean(text: String) -> String:
	return PlayerNames.decent(text) if stranger else PlayerNames.clean(text)


func leave() -> void:
	net.close()


func _end(why: String) -> bool:
	over = why
	rated.broke(_out("") != "")
	if rated.id == "":
		net.close()  # else leave() does, or the room, once it has settled the fight
	return false


## Why this player is out: his own window stood still just before (the others dropped him, they did not leave), or
## else `why`. `more` is added to the first: how he gets back in, if he can.
func _out(why: String, more := "") -> String:
	return HIDDEN + more if _stood_at > 0 and Time.get_ticks_msec() - _stood_at < 2 * TIMEOUT_MS else why


## How a dropped guest gets back in, while the room is `open` (open_to_join()). Never for the host: the room server
## holds a room only while he is in it.
func _back_in(open: bool, when := "") -> String:
	return "\nJoin again with code %s%s" % [net.code, when] if open and net.me != 0 else ""


## Can a friend still join with the room's code? Not once the host is gone: the room server holds the room for him.
func open_to_join() -> bool:
	if stranger:
		return false
	if net.me == 0:
		return over == ""  # ended: his room is closed
	return session == null or (0 in _seats and not _gone.has(0) and not net.left.has(0))


## The host's, when the last other player has gone: the lobby again under the same code, so a friend's 5 s Wi-Fi gap
## does not cost a new room and a new code. Nothing of the match is kept; who is linked says who he is again.
func _to_lobby() -> void:
	if stranger:
		_end(_out("Your opponent left"))
		return
	print("NET seat %d is alone: the room is a lobby again" % net.me)
	rated.broke(_out("") != "")
	_give_back_rules()
	session = null
	me = -1
	_seats = PackedInt32Array()
	rules.start = _room_start.duplicate()
	rules.teams = _room_teams.duplicate()
	rules.lines.clear()
	room_lines = {}
	room_cards = []
	fighters = PackedStringArray()
	names = PackedStringArray()
	for told: Dictionary in [_gone, _frozen, _drops, _told, _heard, _links, _picks, _lines, _has, _names, _alts, _more, _cards, _choosing, _their_pings, _since, _pings, _ping_log]:
		told.clear()
	_forget_choice()
	_reopened = false
	_start_wanted = false
	delay_choice = -1  # set for the friends who left, on their lines: the next ones get it from theirs
	_said_ready = 0
	ping_ms = -1  # the next friend on that seat is not the one who left
	waiting = ""
	status = ""  # the lobby writes it on the next tick
	room_picks = PackedStringArray([fighter])  # nobody reads art for a friend who is gone
	notice = ("This window was hidden too long" if _out("") != "" else "Nobody else is left") + ": the room is open again, same code"


func _lobby(others: PackedInt32Array) -> void:
	if net.me == 0:
		var now: int = Time.get_ticks_msec()
		for seat in others:  # linked but silent (his tab stopped before he said "links"): he would block the start for ever
			if not _heard.has(seat):
				_heard[seat] = now
			elif now - _heard[seat] > TIMEOUT_MS:
				net.drop(seat)
				_heard.erase(seat)
				_pings.erase(seat)
				_ping_log.erase(seat)
				notice = "%s did not answer and was dropped" % who_is(seat)
				print("NET seat %d dropped silent seat %d in the lobby" % [net.me, seat])
		others = net.peers()
		for seat: int in _links.keys():  # he left: the room gives his seat to the next friend, who must not get his pick
			if not seat in others and not seat in net.joining():
				_links.erase(seat)
				_picks.erase(seat)
				_lines.erase(seat)
				_has.erase(seat)
				_names.erase(seat)
				_alts.erase(seat)
				_more.erase(seat)
				_cards.erase(seat)
				_their_pings.erase(seat)
		_tell_picks(others)
		var lines := PackedStringArray(["Room code:  %s" % net.code])
		for seat in others:
			lines.append("%s %s   %s" % [who_is(seat, true), "in" if _links.get(seat, -1) == others.size() else "connecting...",
				quality(_pings.get(seat, -1))])
		for seat: int in _since.keys():
			if not seat in net.joining():
				_since.erase(seat)
		for seat in net.joining():  # he has his seat in the room; starting now would leave him out
			lines.append("%s connecting... %d s" % [who_is(seat, true), (now - _since.get_or_add(seat, now)) / 1000])
		lines.append("Waiting for a friend to join..." if others.is_empty() and net.joining().is_empty() else
			("This match is for %d players at most" % most() if _too_many(people(Array(others))) else
			"Press Enter to start with %d players" % people(Array(others)) if can_start() else
			("Starting as soon as everyone is connected..." if _start_wanted else "Connecting everyone...")))
		if not others.is_empty():
			lines.append("Input delay: %s" % _delay_words(_delay(Array(others) + [net.me]), delay_choice >= 0))
		if others.size() > 1:
			lines.append("3 to 8 players is in testing: it may drop players")
		lines.append(ALONE if others.is_empty() and net.joining().is_empty() else KEEP_IN_FRONT)
		status = "\n".join(lines)
		if not _said_room:
			_said_room = true
			print("NET room %s" % net.code)
		if can_start() and people(Array(others)) != _said_ready:  # for tools/net/two_tab_test.mjs, which cannot read the screen
			_said_ready = people(Array(others))
			print("NET lobby %d players ready" % _said_ready)
		if others.is_empty() and net.joining().is_empty():
			_start_wanted = false  # the friend he waited for is gone
		elif _start_wanted and _too_many(people(Array(others))):
			_start_wanted = false  # the status says why
		elif _start_wanted and not loading and net.joining().is_empty() and _lined_up(net.me) and _read_all(has):
			var waited: Array = Array(others).filter(_waits_for)
			var ready: Array = Array(others).filter(_is_ready)
			if waited.is_empty() and not ready.is_empty():  # with nobody ready there is no match to start: it waits on
				_start(PackedInt32Array(ready))
		return
	if 0 in others:
		_host_seen = true
		if _ticks % 30 == 2:  # loading, he says only how far he is: the host does not take him for ready, and his pings keep his seat
			_tell(0, {"part": progress} if loading else _myself())
		status = "In room %s with %d players\n%s\n%sWaiting for the host to start...\n%s" % [net.code, maxi(_people, others.size() + 1),
			quality(ping_ms), "Input delay: %s\n" % room_delay if room_delay != "" else "", KEEP_IN_FRONT]
	elif _host_seen:
		_end(_out("The host left the room", _back_in(true)))
	else:
		status = "Joining room %s..." % net.code


func _play(others: PackedInt32Array, local_input: int, others_input := PackedInt32Array()) -> bool:
	for seat in _live():
		var silence: int = Time.get_ticks_msec() - _heard.get(seat, _began)
		if not _frozen.has(seat) and (not seat in others or silence > (LEFT_MS if net.left.has(seat) else TIMEOUT_MS)):
			_frozen[seat] = true  # this peer stopped hearing from him
			print("NET seat %d lost seat %d at frame %d: %s" % [net.me, seat, session.sim.frame, "silent" if seat in others else "disconnected"])
	# one other person: once he is gone nobody plays on in this room; nor once it is decided and all left together
	var alone: bool = _live().is_empty()  # friends here fighting on already: nobody is left who could drop them
	var last: bool = _live().size() == 1 or (_reopened and _out("") == "")
	var open: bool = open_to_join()  # before the drops are settled: with everyone gone the host is always among them
	_settle_drops()
	if over != "":
		return false
	# Friends on one computer fight on, with the CPU in the others' places; not when it was their own window that stood still.
	if _live().is_empty() and (session.locals.size() == 1 or (not alone and _out("") != "")):
		if last and net.me == 0 and net.reopen(_pages(_seats)):
			_to_lobby()
			return false
		# A guest may get back in: the host goes back to his lobby (above), or their match goes on without him.
		var later: String = " when their match ends" if _seats.size() - session.locals.size() > 1 else ""  # two or more play on
		return _end(_out("Everyone else left the game" + ("\nIf it was only the connection, join again with code %s%s" % [net.code, later] if open and net.me != 0 else ""),
			_back_in(open, later)))
	if _live().is_empty() and net.me != 0 and net.peers().is_empty():
		net.close()  # cut off, and they fight on: their seat in the room is free for the others' rematch
	_say_waiting(others)
	if not _reopened and session.decided():
		if rated.running():
			var end: Array[int] = session.verdict()
			rated.decided(_seats[end[0]] if end[0] >= 0 else -1, end[1], end[2])
		_reopen()
	if _reopened and net.me == 0:
		_tell_picks(others)
		var now: int = Time.get_ticks_msec()
		for seat in others:  # joined after the match, linked, silent: as in the lobby, he must not hold the rematch
			if (not seat in _seats or _gone.has(seat)) and now - _heard.get_or_add(seat, now) > TIMEOUT_MS:
				net.drop(seat)
				_heard.erase(seat)
				_links.erase(seat)
				notice = "%s did not answer and was dropped" % who_is(seat)
	if _reopened and _ticks % 30 == 3:
		_tell_myself()
	var began: int = Time.get_ticks_usec()
	var stepped: bool = session.tick(local_input, others_input)
	_slowest = maxi(_slowest, Time.get_ticks_usec() - began)
	_note_slow(session.waits_for)
	for seat in _live():
		net.send(seat, session.make_packet(_seats.find(seat)))
	if stepped and session.sim.frame == 300:
		_say_cards("later")
	if stepped and session.sim.frame % 300 == 0:  # a line every 5 s for bug reports: every player's lines must agree
		var at: int = session.sums.keys().max() if not session.sums.is_empty() else 0
		print("NET seat %d frame %d  check %d %08x  ping %d  rollbacks %d  slowest tick %d us  cpus %d" % [net.me, session.sim.frame,
			at, session.sums.get(at, 0), ping_ms, session.rollbacks, _slowest, _gone.size()])
		_slowest = 0
	if not session.desync.is_empty():
		print("DESYNC ", desync_report())
		return _end("The two games fell out of step, so the match was stopped.\nPress C to copy a report")
	return stepped


## The match is decided: the room takes players again, so a dropped friend (or a new one) can join the rematch
## through the same invite (decision 167). What a dropped seat said in the lobby is old: his new link tells again.
func _reopen() -> void:
	_reopened = true
	net.unlock()
	for seat: int in _gone:
		_links.erase(seat)
		_picks.erase(seat)
		_lines.erase(seat)
		_has.erase(seat)
		_names.erase(seat)
		_alts.erase(seat)
		_more.erase(seat)
		_cards.erase(seat)
		_choosing.erase(seat)
		_heard.erase(seat)  # a rejoin on his seat is heard afresh
		_pings.erase(seat)
		_ping_log.erase(seat)


## The rematch's seats: those still playing, and anyone who joined the reopened room and reached everyone.
func _rematch() -> PackedInt32Array:
	var out: PackedInt32Array = _live()
	for seat in net.peers():
		if _reopened and not seat in out and _is_ready(seat):
			out.append(seat)
	return out


## Starts the rematch, unless someone who joined the reopened room is still connecting or reading (_waits_for): he would be left out. It also
## waits until everyone pressed Again (`from`: the seat that did, -1: the tick asks), OPEN_MS at most; for who opened the
## fighter select by then, CHOOSE_MS; and for the new fighters' art, READ_MS more. Then it starts by itself with the
## fighters last confirmed. A decider changes no fighter, so it waits for none of this.
func _again(from := -1) -> void:
	var now: int = Time.get_ticks_msec()
	if not rules.sudden:
		var first: bool = _open_until == 0
		if first:
			_open_until = now + OPEN_MS
			_until = _open_until
		if from >= 0:
			_done[from] = true
			_agreed[from] = true
		for seat: int in _choosing.keys() + ([net.me] if choosing else []):
			_done[seat] = true
			if not _given.has(seat) and now < _open_until:
				_given[seat] = true
				_until = now + CHOOSE_MS
		if first:
			_tell_myself()
		if stranger and not (Array(_live()) + [net.me]).all(func(seat: int) -> bool: return _agreed.has(seat)):
			return
	var ready: bool = net.joining().is_empty()
	for seat in net.peers():
		if _reopened and not seat in _live():
			ready = not _waits_for(seat) and ready  # each one is asked: his time runs from the first tick
			ready = ready and (net.me != 0 or not _is_ready(seat) or _read_all(has))  # he plays: the host must see him
	if ready and (rules.sudden or (_people_ready() and (_all_read() or now >= _until + READ_MS))):
		_start(_rematch())
	elif not ready:
		if from >= 0:
			notice = "A player is joining: the rematch waits for him"
		rules.sudden = false  # asked for again each tick while it can be (view/main.gd _start_decider); if never, the next match is a plain one
		rules.seats = PackedInt32Array()


## The rematch was asked for and waits for nobody of this match any more.
func _people_ready() -> bool:
	var now: int = Time.get_ticks_msec()
	if _open_until == 0 or now >= _until:
		return _open_until > 0
	return not choosing and _choosing.is_empty() and (now >= _open_until or (Array(_live()) + [net.me]).all(func(seat: int) -> bool:
		return _done.has(seat)))


## Everybody of this match has read the fighters that are new.
func _all_read() -> bool:
	var had := Array(fighters)
	for l in session.sim.lines:
		had.append_array(Array(l))
	var fresh: Array = _picked().filter(func(id: String) -> bool: return not id in had)
	return fresh.all(func(id: String) -> bool: return id in has and Array(_live()).all(func(seat: int) -> bool: return id in _has.get(seat, [])))


## The view opened or closed the fighter select after a match, or (`map`) the stage select: the others are told at once, with the fighter he has now.
func choose(on: bool, map := false) -> void:
	if (on != choosing or map != _mapping) and _reopened:
		choosing = on
		_mapping = map
		_tell_myself()


## What this player says of himself: to the host in the lobby, and to everyone once a match is decided.
func _myself() -> Dictionary:
	return {"links": net.peers().size(), "fighter": fighter, "line": Array(line), "has": Array(has), "name": player_name, "alt": alt, "card": card, "ping": ping_ms,
		"choosing": choosing, "map": _mapping, "hurry": hurry(), "more": more}


## To everyone, not to the host alone: whoever is in charge once he has left knows the picks too.
func _tell_myself() -> void:
	for seat in net.peers():
		_tell(seat, _myself())


## The seconds until a rematch that was asked for waits for nobody any more; -1: it only waits for the art, or for who
## is joining; 0: none was asked for.
func hurry() -> int:
	if _in_charge() != net.me:
		return _hurry
	return 0 if _open_until == 0 else (-1 if _people_ready() else ceili((_until - Time.get_ticks_msec()) / 1000.0))


## The results' two lines: who is choosing a fighter or the map and who has taken which one for the next match; what Again waits for.
func choice_line() -> String:
	if stranger:
		return "Rematch: both of you must press it" if hurry() != 0 else ""
	var busy := PackedStringArray()
	var mapper := ""
	var out := PackedStringArray()
	for i in _seats.size():
		var seat: int = _seats[i]
		if _gone.has(seat) or i >= fighters.size():
			continue
		var k: int = i - _seats.find(seat)
		var beside: Array = _more_of(seat)
		var pick: String = (fighter if seat == net.me else _picks.get(seat, fighters[i])) if k == 0 else (beside[k - 1].get("fighter", fighters[i]) if k <= beside.size() else fighters[i])
		if _choosing.get(seat, false):
			mapper = name_of(_seats.find(seat))  # with friends on his computer: he himself
		elif _choosing.has(seat):
			busy.append(name_of(i))
		elif rules.mode == MatchRules.Mode.LINEUP:
			var next: PackedStringArray = _whole_line(seat, k, i)
			if i >= rules.lines.size() or next != rules.lines[i]:
				out.append("%s: %s next" % ["You" if seat == net.me and more.is_empty() else name_of(i), ", ".join(Array(next).map(FighterSelect.shown))])
		elif pick != fighters[i]:
			out.append("%s: %s next" % ["You" if seat == net.me and more.is_empty() else name_of(i), FighterSelect.shown(pick)])
	if not busy.is_empty():
		out.insert(0, "%s choosing a fighter" % (busy[0] + " is" if busy.size() == 1 else ", ".join(busy) + " are"))
	if mapper != "":
		out.insert(0, "%s is picking the map" % mapper)
	var left: int = hurry()
	var late: String = "Waiting for player %s to load" % ", ".join(_unready.keys().map(func(seat: int) -> String: return who_is(seat).trim_prefix("Players ").trim_prefix("Player ")))
	return ",  ".join(out) + "\n" + ("" if left == 0 else (("Getting the match ready..." if _unready.is_empty() else late) if left < 0 else
		("The match starts in %d s at most" % left if not busy.is_empty() or mapper != "" else "Starts in %d s, or all press Rematch" % left)))


func _forget_choice() -> void:
	choosing = false
	_mapping = false
	next_map = ""
	_choosing.clear()
	_open_until = 0
	_agreed.clear()
	_until = 0
	_done.clear()
	_given.clear()
	_unready.clear()
	_parts.clear()
	_hurry = 0


## The banner while a player is silent (decision 166): who, and the seconds until he is dropped. Empty otherwise.
func _say_waiting(others: PackedInt32Array) -> void:
	waiting = ""
	var worst := WAIT_MS - 1
	for seat in _live():
		var silence: int = Time.get_ticks_msec() - _heard.get(seat, _began)
		if seat in others and not _frozen.has(seat) and silence > worst:
			worst = silence
			var left: int = ceili((TIMEOUT_MS - silence) / 1000.0)
			waiting = "Waiting for %s, %s in %d" % [name_of(_seats.find(seat)), "CPU takes over" if _live().size() > 1 or session.locals.size() > 1 else
				"the match ends", maxi(left, 1)]


## True while a player of the match has been silent for over `ms`. A browser page that never rests from drawing may be kept
## from its network messages while keys are pressed; an undrawn picture gives it the moment to read them (view/main.gd).
func needs_gap(ms := GAP_MS) -> bool:
	return session != null and over == "" and Array(_live()).any(func(seat: int) -> bool:
		return not _frozen.has(seat) and Time.get_ticks_msec() - _heard.get(seat, _began) > ms)


## Who holds the match up (the 4-player lag hunt, 23 Dec: every game waits for the slowest, and nobody could tell whose
## laptop it was). `ahead_of`: the player this game ran ahead of on this tick, -1 = nobody. A hitch is short and says
## nothing; SLOW_TICKS of it within a few seconds names him, and the line goes a second or two after he keeps up again.
func _note_slow(ahead_of: int) -> void:
	for p: int in _behind.keys():
		if p != ahead_of and p >= 0:
			_behind[p] = maxi(_behind[p] - 1, 0)
	if ahead_of >= 0:
		_behind[ahead_of] = mini(_behind.get(ahead_of, 0) + 2, SLOW_TICKS * 2)
	slow = ""
	if _behind.get(-1, 0) >= SLOW_TICKS:
		slow = SLOW_ME
		return
	for p: int in _behind:
		if p >= 0 and _behind[p] >= SLOW_TICKS and not is_bot(p):
			slow = "%s's computer is running slow" % name_of(p)
			return


## The view's drawn frames a second, once a tick: a page under SLOW_FPS for SLOW_TICKS is told it is the slow one.
func note_fps(fps: float) -> void:
	_behind[-1] = clampi(_behind.get(-1, 0) + (1 if fps < SLOW_FPS else -1), 0, SLOW_TICKS * 2)


## A link's round trip for the lobby: "ping 40 ms, good" (good to 50 ms, fair to 110, then slow: Rollback.delay_for's steps).
static func quality(ms: int) -> String:
	return "ping ?" if ms < 0 else "ping %d ms, %s" % [ms, "good" if ms <= 50 else ("fair" if ms <= 110 else "slow")]


## The DESYNC line's JSON: the first failed check, and the match's setup and inputs, which replay it (PLAN §12.2).
func desync_report() -> String:
	return JSON.stringify({"desync": session.desync, "seat": net.me, "build": BuildId.value(), "match": _setup,
		"replay": session.replay()})


## `seats`, each once: a match's list has a seat once for every player on that computer.
static func _pages(seats: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for seat in seats:
		if not seat in out:
			out.append(seat)
	return out


## The seats still played by people, without this one.
func _live() -> PackedInt32Array:
	var out := PackedInt32Array()
	for seat in _pages(_seats):
		if seat != net.me and not _gone.has(seat):
			out.append(seat)
	return out


## After a match: does this player start the next one, and so pick its map? The host, or who took over from him.
func in_charge() -> bool:
	return _reopened and session != null and session.decided() and over == "" and _in_charge() == net.me


## The lowest seat still playing and not being dropped: it starts matches and settles drops.
func _in_charge() -> int:
	for seat in _seats:
		if seat == net.me or not (_gone.has(seat) or _frozen.has(seat)):
			return seat
	return net.me


## Players this peer stopped hearing from (frozen). Whoever is in charge asks every other player how many of the
## dropped player's inputs he has; once all have answered, the CPU takes over after the newest real input anyone
## holds, and every player is told that same frame and given those inputs (PLAN §8.2), so all step the same thing.
## Anyone not in charge tells the one who is.
## shortcut: if two players each think they are in charge (each lost the other but not the rest), the rest may be
## told two different frames. As measured (the full audit's NET-1 probe, 3 players, the host-guest link cut) every
## game then ends with "Everyone else left the game". Upgrade to a vote if that shows in play.
func _settle_drops() -> void:
	var boss: int = _in_charge()
	for seat: int in _frozen.keys():
		if boss != net.me:
			if _told.get(seat, -1) != boss:
				_told[seat] = boss
				_tell(boss, {"lost": seat})
			continue
		if not _drops.has(seat):
			_drops[seat] = {}
			for other in _live():
				if not _frozen.has(other):
					_tell(other, {"drop": seat})
		var answers: Dictionary = _drops[seat]
		var index: int = _seats.find(seat)
		var waiting := false
		for other in _live():
			waiting = waiting or (not _frozen.has(other) and not answers.has(other))
		if waiting:
			continue
		var last: int = session.known(index)
		var inputs: PackedInt32Array = _tails(index)
		for other: int in answers:
			if not _frozen.has(other) and answers[other][0] > last:
				last = answers[other][0]
				inputs = answers[other][1]
		for other in _live():
			if not _frozen.has(other):
				_tell(other, {"bot": seat, "last": last, "tail": Array(inputs)})
		_take_over(seat, last, inputs)
		if over != "":
			return


## The last inputs of everybody on the computer whose first player is `index`: each one's TAIL at most, one after the
## other. All are equally long: they came in the same packets.
func _tails(index: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for p in range(index, index + _seats.count(_seats[index])):
		out.append_array(session.tail(p, TAIL))
	return out


func _take_over(seat: int, last: int, inputs: PackedInt32Array) -> void:
	var first: int = _seats.find(seat)
	var n: int = _seats.count(seat)
	var each: int = inputs.size() / n
	for k in n:
		if not session.set_bot(first + k, last, inputs.slice(k * each, (k + 1) * each)):
			_end("Lost sync when a player left")
			return
	_gone[seat] = true
	_hurry = 0  # was he in charge, the rematch asked of him is forgotten
	_frozen.erase(seat)
	_drops.erase(seat)
	net.drop(seat)
	if _reopened:
		net.unlock()  # he closed his tab after the win: the room was shut while his link stood
	var who: Array = range(first + 1, first + n + 1).map(func(p: int) -> String: return str(p))
	notice = "Player%s %s left: the CPU plays on" % ["s" if n > 1 else "", " and ".join(who)]


func _start(others: PackedInt32Array) -> void:
	var pages: Array = Array(others) + [net.me]
	pages.sort()
	var seats: Array = []  # one entry a player: a computer with three friends three times
	for seat: int in pages:
		for k in 1 + _more_of(seat).size():
			if seats.size() < most():
				seats.append(seat)
	if seats.size() < 2:
		_end("Everyone else left the game")
		return
	if rules.sudden and seats != Array(_seats):  # a decider's seats are the last match's fighters: someone came or went, so a plain rematch
		rules.sudden = false
		rules.seats = PackedInt32Array()
	_give_back_rules()
	var lined: Array[PackedStringArray] = []  # LINEUP: the lines, the same way
	var picks := PackedStringArray()  # mine, else what he last told, else the last match's; a decider: those who were in the fight
	var called := PackedStringArray()  # the names, the same way
	var worn := PackedInt32Array()  # and the colours; two alike on one fighter: the lower seat keeps it (view/main.gd alt_swap)
	for i in seats.size():
		var seat: int = seats[i]
		var k: int = i - seats.find(seat)  # 0: himself, else his friend beside him
		var last: int = _place(seat, k)
		var again: bool = last >= 0 and last < fighters.size() and not _gone.has(seat)  # a rejoined seat: his new pick
		if rules.mode == MatchRules.Mode.LINEUP and not rules.sudden:
			lined.append(_whole_line(seat, k, last if again else -1))
		if k > 0 and not rules.sudden:
			var beside: Dictionary = _more_of(seat)[k - 1]
			picks.append(beside.get("fighter", fighters[last] if again else "knight"))
			called.append(_clean(beside.get("name", names[last] if again and last < names.size() else "")))
			worn.append(beside.get("alt", rules.alts[last] if again and last < rules.alts.size() else -1))
			continue
		picks.append(session.sim.who(last) if rules.sudden and last < fighters.size() else (fighter if seat == net.me else _picks.get(seat, fighters[last] if again else "knight")))
		called.append(names[last] if k > 0 and last < names.size() else _clean(player_name) if seat == net.me else _names.get(seat, names[last] if again and last < names.size() else ""))
		var wore: int = rules.alts[last] if again and last < rules.alts.size() else -1
		worn.append(wore if rules.sudden else (alt if seat == net.me else _alts.get(seat, wore)))
	if _seats.is_empty():  # the room's first match
		_room_start = rules.start.duplicate()
		_room_teams = rules.teams.duplicate()
		var picked: Array = range(seats.size()).map(func(i: int) -> int: return _first(seats[i]) + i - seats.find(seats[i]))
		rules.start = _moved(rules.start, picked, 0)  # picked by seat, played by place: a seat between may be left out
		rules.teams = _moved(rules.teams, picked, 0)
	if not lined.is_empty():
		rules.lines = lined
		picks = PackedStringArray(lined.map(func(l: PackedStringArray) -> String: return l[0]))
	if rated.begins(seats.size()):
		_own_rules = rules
		rules = Rated.fixed(rules)
	rules.platforms = next_platforms(seats.size())
	stage_id = _next_stage(seats.size())  # as told ahead
	_drawn = ""
	_reseat(seats)
	rules.alts = worn
	var start := {"start": (randi() & 0x7FFFFFFF) | 1, "delay": _delay(pages),
		"match": _match % 255 + 1, "seats": seats, "stage": stage_id, "fighters": Array(picks), "names": Array(called),
		"rules": rules.to_dict(), "fight": rated.id}
	for seat in others:
		_tell(seat, start)
	for seat in net.peers():
		if not seat in others:  # waited for long enough (_waits_for): told, or he goes on waiting
			_tell(seat, {"started": 1})
			notice = "%s not ready in time: the match starts without him" % who_is(seat, true).replace(" is", " was").replace(" are", " were")
	_begin(start.start, start.delay, start.match, PackedInt32Array(seats), picks, called)


## The line the k-th player on `seat`'s computer plays next: as he told it, his last fighter again for each he has not picked (the
## time was up); nothing told: the one of the match before, if he was the one at place `last`.
func _whole_line(seat: int, k: int, last: int) -> PackedStringArray:
	var told: Array = _lines_of(seat)
	var out: PackedStringArray = told[k].slice(0, rules.line_size) if k < told.size() else PackedStringArray()
	if out.is_empty() and last >= 0 and last < rules.lines.size():
		out = rules.lines[last].duplicate()
	if out.is_empty():
		out.append(fighter if seat == net.me and k == 0 else _picks.get(seat, "knight") if k == 0 else _more_of(seat)[k - 1].get("fighter", "knight"))
	while out.size() < rules.line_size:
		out.append(out[-1])
	return out


## After a fight for rating the room's own rules hold again.
func _give_back_rules() -> void:
	if _own_rules != null:
		rules = _own_rules
		_own_rules = null


## The place in the match so far of the k-th player on `seat`'s computer, -1: he was not in it.
func _place(seat: int, k: int) -> int:
	return _seats.find(seat) + k if k < _seats.count(seat) else -1


## The rules' lists go by place in the match. When someone came or went since the last one, who stayed keeps his start
## damage and team at his new place; a newcomer starts at 0 %, in the smaller team. The colours: _start().
func _reseat(seats: Array) -> void:
	if _seats.is_empty() or seats == Array(_seats):
		return
	var old: Array = range(seats.size()).map(func(i: int) -> int: return _place(seats[i], i - seats.find(seats[i])))
	rules.start = _moved(rules.start, old, 0)
	rules.teams = _moved(rules.teams, old, -1)
	for i in rules.teams.size():
		if rules.teams[i] < 0:
			rules.teams[i] = int(rules.teams.count(0) > rules.teams.count(1))


## `list` with the value of each place in `old`; `none` for a place it has not. An empty list (not in use) stays empty.
static func _moved(list: PackedInt32Array, old: Array, none: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	if not list.is_empty():
		for place: int in old:
			out.append(list[place] if place >= 0 and place < list.size() else none)
	return out


## The lobby's words for the room's input delay, the host's and the guests' alike.
static func _delay_words(frames: int, chosen: bool) -> String:
	return "%d frames (%s)" % [frames, "set by host" if chosen else "auto"]


## The input delay for a match of these computers, the same for friends on one: the host's choice, else from the worst round trip any of them reported.
## shortcut: of three or more, a report may still hold the line to a friend who is left out; upgrade when guests report each link.
func _delay(seats: Array) -> int:
	if seats.size() < 2:
		return 0  # everybody else has gone: nothing to wait for
	if delay_choice >= 0:
		return mini(delay_choice, 4)
	var worst := 0
	var alone: bool = seats.size() == 2 and net.peers().size() > 1  # one link counts, and this game measures it: his report holds others
	for seat: int in seats:
		worst = maxi(worst, maxi(_pings.get(seat, 0), 0 if alone else _their_pings.get(seat, 0)))
	return Rollback.delay_for(worst, seats.size())


func _begin(seed_value: int, delay: int, match_id: int, seats: PackedInt32Array, picks := PackedStringArray(),
		called := PackedStringArray()) -> void:
	_seats = seats
	fighters = picks
	names = called
	me = seats.find(net.me)
	_match = match_id
	_gone.clear()
	_frozen.clear()
	_drops.clear()
	_told.clear()
	_heard.clear()
	_forget_choice()
	_reopened = false
	waiting = ""
	slow = ""
	_behind.clear()
	_began = Time.get_ticks_msec()
	rated.began()
	net.lock()  # every player's game: from here its own links say who left, not the room
	print("NET seat %d stage %s fighters %s" % [net.me, stage_id, ",".join(picks)])
	_say_cards("start")
	print("NET lines seat %d %s" % [net.me, JSON.stringify(rules.lines.map(func(l: PackedStringArray) -> Array: return Array(l)))])
	_setup = {"seed": seed_value, "delay": delay, "seats": Array(seats), "stage": stage_id, "fighters": Array(picks),
		"rules": rules.to_dict(), "start_left": Sim.START_COUNT}
	var sim := Sim.new(seats.size(), seed_value, _tuning.lives, _tuning, _moves, picks, stage_id, 0, rules)
	sim.start_left = Sim.START_COUNT  # the countdown, before the first saved state: every peer and rollback holds the same frames
	session = Rollback.new(sim, me, delay, seats)
	session.match_id = match_id
	session.bot = _bot
	rules.sudden = false  # a decider is one match: whoever starts the next one, it is played by the room's rules again
	rules.seats = PackedInt32Array()


func _tell(seat: int, msg: Dictionary) -> void:
	net.send(seat, JSON.stringify(msg).to_utf8_buffer(), true)


func _read(seat: int, data: PackedByteArray, reliable: bool) -> void:
	if _gone.has(seat) and not _reopened:  # once reopened his seat may be a new link: a rejoin, read as a newcomer
		return
	_heard[seat] = Time.get_ticks_msec()
	if reliable:
		var msg: Variant = JSON.parse_string(data.get_string_from_utf8())
		if msg is Dictionary:
			_control(seat, msg)
	elif data.size() == 5:
		if data.decode_u8(0) == PING:
			net.send(seat, _stamp(PONG, data.decode_u32(1)))
		elif data.decode_u8(0) == PONG:
			var rtt: int = (Time.get_ticks_msec() - data.decode_u32(1)) & 0xFFFFFFFF
			if rtt < 5000:
				var kept: Array = _ping_log.get_or_add(seat, [])
				kept.append(rtt)
				if kept.size() > PING_KEEP:
					kept.remove_at(0)
				var old: int = maxi(rtt - TICK_WAIT_MS, 0)
				_pings[seat] = kept.min() if lowest_ping else old if not _pings.has(seat) else (_pings[seat] * 3 + old) / 4
				ping_ms = 0
				for other in net.peers():
					ping_ms = maxi(ping_ms, _pings.get(other, 0))
	elif session != null and not _frozen.has(seat) and seat in _seats:
		session.read_packet(_seats.find(seat), data)


## What a guest in the lobby, or anyone in the room reopened after a match, says of himself: only ever his own seat's.
func _guest_said(seat: int, msg: Dictionary) -> void:
	_parts.erase(seat)  # he only says this once he has read all he knew of
	var beside: Array[Dictionary] = []
	for one: Variant in (msg.more as Array).slice(0, MOST - 1) if msg.get("more") is Array else []:
		if one is Dictionary:
			beside.append({"fighter": one.fighter if one.get("fighter") is String and one.fighter in Sim.fighter_list() else "knight",
				"line": MatchRules.line(one.get("line"), rules.line_size),
				"name": _clean(one.name) if one.get("name") is String else "", "alt": MatchRules._int(one.get("alt"), -1, -1, MOST - 1),
				"card": Profile.checked(one.get("card"))})
	if net.me == 0:
		var free: int = most() - people(Array(net.peers()).filter(func(s: int) -> bool: return s != seat and (_links.has(s) or s in _live())))
		if 1 + beside.size() > free:
			_links.erase(seat)
			_more.erase(seat)
			_tell(seat, {"full": free})
			return
	_more[seat] = beside
	var had: int = _lines.get(seat, PackedStringArray()).size()
	_lines[seat] = MatchRules.line(msg.get("line"), rules.line_size)
	if _lines[seat].size() > had and _unready.has(seat):
		_unready[seat][1] = Time.get_ticks_msec()  # he gets on with his line: a start waits for him (_waits_for)
	_links[seat] = int(msg.links) if msg.links is float else -1
	_has[seat] = (msg.has as Array).slice(0, 64) if msg.get("has") is Array else []
	if msg.get("fighter") is String and msg.fighter in Sim.fighter_list():
		_picks[seat] = msg.fighter
	if msg.get("name") is String:
		_names[seat] = _clean(msg.name)
	_cards[seat] = Profile.checked(msg.get("card"))
	_alts[seat] = MatchRules._int(msg.get("alt"), -1, -1, MOST - 1)
	if msg.get("choosing") is bool and msg.choosing:
		_choosing[seat] = msg.get("map") is bool and msg.map and seat == _in_charge()
	else:
		_choosing.erase(seat)
	if session != null and seat == _in_charge():
		_hurry = MatchRules._int(msg.get("hurry"), 0, -1, CHOOSE_MS / 1000)


## A control message from another player's machine: every field is checked before use.
func _control(seat: int, msg: Dictionary) -> void:
	if msg.get("ping") is float:
		_their_pings[seat] = clampi(int(msg.ping), 0, 5000)
	if msg.get("look") is float:  # he asks for a page: one answer a half second
		var now: int = Time.get_ticks_msec()
		if own_page.is_valid() and now - int(_page_told.get(seat, -PAGE_MS)) >= PAGE_MS:
			_page_told[seat] = now
			var k: int = clampi(int(msg.look), 0, MOST - 1)
			_tell(seat, {"page": own_page.call(k), "of": k})
		return
	if msg.has("page"):
		var of: Array = [seat, MatchRules._int(msg.get("of"), 0, 0, MOST - 1)]
		if _shown_pages.has(of) and _shown_pages[of] == null:  # none that was not asked for
			_shown_pages[of] = Profile.checked_page(msg.page)
		return
	if net.me == 0 and msg.get("part") is float:
		if (session == null or (_reopened and (not seat in _seats or _gone.has(seat)))) and _parts.get(seat) != msg.part:
			_parts[seat] = msg.part
			if _unready.has(seat):
				_unready[seat][1] = Time.get_ticks_msec()
		return
	if seat == 0 and msg.get("full") is float and session == null:
		_host_seen = false  # he was never in
		_end("That room is full" if msg.full < 1 else "Only %d more can join that room" % int(msg.full))
		return
	if seat == 0 and net.me != 0 and msg.get("picks") is Array:
		_people = MatchRules._int(msg.get("people"), 0, 0, MOST)
		var known: PackedStringArray = Sim.fighter_list()
		if msg.get("rules") is Dictionary:  # the host's rules, for the lobby to show
			rules = MatchRules.from_dict(msg.rules)
		if msg.get("delay") is float:  # and his input delay: it is everyone's, so everyone reads it
			room_delay = _delay_words(clampi(int(msg.delay), 0, 4), msg.get("set") is bool and msg.set)
		if msg.get("stage") is String and msg.stage in StageView.IDS:  # and the next match's stage, to read its pictures ahead
			room_stage = msg.stage
			room_platforms = msg.platforms if msg.get("platforms") is bool else rules.platforms
		room_lines = _read_lines(msg.get("lines"))
		room_cards = Profile.checked_room(msg.get("cards"))
		for one: Array in room_cards:
			one[1] = _clean(one[1])
		room_picks = PackedStringArray((msg.picks as Array).slice(0, 64).filter(func(id: Variant) -> bool: return id is String and id in known))
		return
	if session == null:
		if net.me == 0 and msg.get("links") is float:
			_guest_said(seat, msg)
		elif seat == 0 and msg.has("started"):
			_end("The match started without you")  # his link opened after the host pressed start
		elif seat == 0:
			_take_start(msg)
		return
	if not seat in _seats or _gone.has(seat):
		if msg.has("links") and _reopened and net.me == 0:  # he joined the reopened room: he plays the rematch
			var known: bool = _links.has(seat)
			_guest_said(seat, msg)
			if not known and _links.has(seat):
				notice = "%s joined for the rematch" % who_is(seat)
		elif msg.has("links"):
			_tell(seat, {"started": 1})  # still in the lobby: told, or he waits for the host for ever
		return
	if msg.has("links"):  # a player of this match, after it: his fighter for the next one, or that he is choosing
		if _reopened:
			_guest_said(seat, msg)
			if net.me != 0 and not 0 in _live():
				room_picks = PackedStringArray(_picked())  # the host, who tells it, is gone
				room_lines = _told_lines(_live())
		return
	var who := -1  # the seat a drop message is about
	for key: String in ["lost", "drop", "have", "bot"]:
		if msg.get(key) is float:
			who = int(msg[key])
	if msg.has("again"):
		if _in_charge() == net.me and session.decided():
			_again(seat)
	elif msg.has("start"):
		if seat == _in_charge():
			_take_start(msg)
	elif not who in _seats or who == seat or _gone.has(who):
		return
	elif msg.has("lost"):
		# He cannot hear `who`. If that is this player, he is the one who goes: the rest still hear both.
		if not _frozen.has(seat):  # he is being dropped himself (the other end of his broken link told first): one goes, not both
			_frozen[seat if who == net.me else who] = true
	elif who == net.me:
		_end(_out("You lost the connection to the other players") + _back_in(open_to_join(), " when their match ends"))
	elif msg.has("drop"):
		_frozen[who] = true
		var index: int = _seats.find(who)
		_tell(seat, {"have": who, "known": session.known(index), "tail": Array(_tails(index))})
	elif msg.has("have"):
		if _drops.has(who) and msg.get("known") is float and msg.get("tail") is Array:
			_drops[who][seat] = [int(msg.known), _ints(msg.tail)]
	elif msg.has("bot") and msg.get("last") is float and msg.get("tail") is Array:
		_take_over(who, int(msg.last), _ints(msg.tail))


func _take_start(msg: Dictionary) -> void:
	if not (msg.get("start") is float and msg.get("delay") is float and msg.get("match") is float and msg.get("seats") is Array):
		return
	var seats: PackedInt32Array = _ints(msg.seats)
	for i in seats.size():
		if seats[i] < 0 or seats[i] >= MOST or (i > 0 and seats[i] < seats[i - 1]):
			return
	if seats.size() < 2 or seats.size() > MOST or seats.count(net.me) != 1 + more.size():
		return
	var picks := PackedStringArray()  # every seat's fighter; none at all (an older host) = all Knights
	var known: PackedStringArray = Sim.fighter_list()
	var listed: Variant = msg.get("fighters", Array(seats).map(func(_s: int) -> String: return "knight"))
	if not listed is Array:
		return
	for pick: Variant in listed:
		picks.append(pick if pick is String and pick in known else "")
	if picks.size() != seats.size() or "" in picks:
		return
	var called := PackedStringArray()  # every seat's name, cleaned here: it came from another player's machine.
	var told: Variant = msg.get("names")  # labels only, never in the sim: a bad list means the defaults, not a refusal
	for i in seats.size():
		var text: Variant = told[i] if told is Array and told.size() == seats.size() else ""
		called.append(_clean(text) if text is String else "")
	var stage: Variant = msg.get("stage", StageView.IDS[0])  # none (an older host): the first; one this game lacks: refused
	if not (stage is String and stage in StageView.IDS):
		return
	# the room's rules, from another player's machine: every value clamped (MatchRules.from_dict); none = the game without rules
	var told_rules: Variant = msg.get("rules")
	var taken := MatchRules.from_dict(told_rules if told_rules is Dictionary else {})
	if taken.mode == MatchRules.Mode.LINEUP and not taken.sudden and (seats.size() > MatchRules.LINE_MOST or taken.lines.size() != seats.size()
			or range(seats.size()).any(func(i: int) -> bool: return taken.lines[i][0] != picks[i])):
		return  # not everybody has a whole line of fighters there are
	if stranger and not RandomMatch.fair(taken, stage, seats.size()):
		_end("Your opponent's game did not keep the rules")
		return
	stage_id = stage
	rated.started(msg.fight if msg.get("fight") is String else "")
	rules = Rated.fixed(taken) if rated.begins(seats.size()) else taken  # both play it by the same, whatever he sent
	_begin(int(msg.start) & 0x7FFFFFFF, clampi(int(msg.delay), 0, 4), clampi(int(msg.match), 1, 255), seats, picks, called)


## Everybody's lines as the host told them: seat -> lines, each checked; a wrong one is an empty one.
func _read_lines(told: Variant) -> Dictionary:
	var out := {}
	for seat in MOST if told is Dictionary else 0:
		if told.get(str(seat)) is Array:
			out[seat] = told[str(seat)].slice(0, MOST).map(func(l: Variant) -> PackedStringArray: return MatchRules.line(l, rules.line_size))
	return out


static func _ints(list: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for v: Variant in list.slice(0, TAIL * MOST):
		out.append(int(v) if v is float else 0)
	return out


static func _stamp(kind: int, msec: int) -> PackedByteArray:
	var out := PackedByteArray([kind, 0, 0, 0, 0])
	out.encode_u32(1, msec & 0xFFFFFFFF)
	return out


func _say_cards(when: String) -> void:
	var all: Array = []
	for i in _seats.size():
		all.append([name_of(i), card_of(i)])
	print("NET cards %s seat %d %s" % [when, net.me, JSON.stringify(all)])
