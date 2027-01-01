class_name Rollback
extends RefCounted
## One peer's rollback session (docs/net/DESIGN.md §3, §4; PLAN §8.3). It owns a Sim, every player's inputs and the
## last few saved states. Local inputs go in with a delay, remote ones arrive in packets; missing ones are
## predicted (the player's last known input) and a wrong guess is rolled back and re-stepped. Integers only, no
## clock, no devices, no network: the caller ticks it and carries its packets, so two of them can be tested exactly.

const MAX_ROLLBACK := 8  # frames (PLAN §8.3): past this the game waits
const RING := MAX_ROLLBACK + 2  # saved states kept
const CHECK_EVERY := 30  # frames between sync checks
const MAX_INPUTS := 32  # inputs in one packet
const HEAD := 22  # packet bytes before the inputs
const INPUT_MASK := 0x0FFFFFFF  # bits 28 to 31 of an input are always 0 (MVP §8.7)
const MASK := 0xFFFFFFFF
const HELD: PackedStringArray = ["ko", "bird"]  # events that cannot be taken back once shown: handed out once their frame is confirmed
const LEADS := 16  # ticks of leads the time sync looks back over
## Per mille of its ticks a game skips for each frame it is ahead: an eighth, so 1 frame ahead skips every 8th tick and
## 8 skip all. The same as before at 1, 2 and 4 frames, but 3 skip 3 in 8 (was every 2nd) and 5 to 7 no longer stand
## still (were every tick): the others slow down evenly instead of stopping and going.
const SKIP_PER_LEAD := 125
## A remote fighter moved by a correction is drawn easing from where he was shown to where he is over this many
## frames (decision 168), in calm states only. View only: the sim is never touched. 0 = off, he snaps.
const EASE_FRAMES := 3
const EASE_MAX := 48 * Fighter.SUB  # a correction farther than this (a respawn, a throw) snaps: easing would lie
const EASE_NEAR := 12 * Fighter.SUB  # a longer one is eased from here on, 8 px off on its first frame: nobody is drawn far from where he can be hit
const EASE_STATES := [Fighter.State.IDLE, Fighter.State.WALK, Fighter.State.DASH, Fighter.State.RUN, Fighter.State.RUN_TURN,
	Fighter.State.CROUCH, Fighter.State.JUMPSQUAT, Fighter.State.LANDING, Fighter.State.AIR, Fighter.State.SKID,
	Fighter.State.TURN, Fighter.State.TURN_DASH, Fighter.State.TEETER]

var sim: Sim
var local: int  # the player this peer plays, the first of them if it plays several
var locals := PackedInt32Array()  # all it plays: friends on one computer (NetGame)
var delay: int  # input delay in frames
var match_id := 1  # every packet's first byte: a packet from the match before a rematch is dropped
var waits_for := -1  # the player this peer runs ahead of and slows for (the time sync), -1 = nobody
var stalled := false  # the last tick() did not step: the wait at MAX_ROLLBACK, or the time sync
var rollbacks := 0  # how many times it rolled back
var last_rollback := 0  # frames re-stepped by the newest rollback
var desync: Dictionary = {}  # empty, or {frame, mine, theirs, peer}: the first failed sync check
var sums: Dictionary = {}  # check frame -> this peer's checksum of the confirmed state at its start
var _inputs: Array[PackedInt32Array] = []  # per player, by frame: the input used (real up to _known, else predicted)
var _known := PackedInt32Array()  # per player: the newest frame whose real input is here
var _acked := PackedInt32Array()  # per player: the newest of our frames that peer has
var _their_frame := PackedInt32Array()  # per player: that peer's frame and lag, from its newest packet
var _their_lag := PackedInt32Array()
var _their_sums: Array[Dictionary] = []
var _states: Array[PackedInt64Array] = []
var _page: Array[PackedInt32Array] = []  # per player: everybody who plays at his computer, himself first; empty for all but the first of them
var bot: Callable  # func(sim, player) -> input: plays a dropped player's fighter; a pure function of the sim
var _bot_from := PackedInt32Array()  # per player: the first frame the CPU plays him, -1 = a human
var _dirty := -1  # the earliest frame stepped with a wrong guess, -1 = none
var _won := -1  # the frame the winner first showed, as this peer steps it now; -1 = no winner
var _who_won := -1  # who it was on that frame, as sim.winner() says it
var _next_check := CHECK_EVERY
var _ticks := 0
var _events: Array[Dictionary] = []  # events of the frames stepped since take_events(), re-steps' too
var _shown: Dictionary = {}  # event_key() -> its frame: events already made, so a re-step's copy is not handed out again
var _held: Array[Dictionary] = []  # HELD events made but not yet confirmed: a KO boom cannot be taken back
var _blows: Array[Dictionary] = []  # copies of the hits and throws as last stepped, their frame `f` in each, for take_blows()
var _withdrawn: PackedStringArray = []  # keys handed out that a re-step did not make again, for take_withdrawn()
var _stale: Dictionary = {}  # during a re-step: keys made from the dirty frame on that it has not made again yet
var _owed := 0  # per mille of a skipped tick saved up (_skip)
var _leads := PackedInt32Array()  # the last LEADS ticks' leads: the time sync waits on their least, not on one late packet
var _ease: Array[PackedInt32Array] = []  # per player: [dx, dy, frames left] of his drawn offset after a correction


## `seats`: per player the computer he plays at, friends on one side by side; empty: each at his own. A computer sends one
## packet for all its players, and its first player stands for it: every `peer` here is one of those.
func _init(sim: Sim, local: int, delay: int, seats := PackedInt32Array()) -> void:
	self.sim = sim
	self.local = local
	self.delay = delay
	_states.resize(RING)
	for p in sim.fighters.size():
		_inputs.append(PackedInt32Array())
		_known.append(-1)
		_acked.append(-1)
		_their_frame.append(0)
		_their_lag.append(0)
		_their_sums.append({})
		_bot_from.append(-1)
		_ease.append(PackedInt32Array([0, 0, 0]))
		_page.append(PackedInt32Array([p]))
		var first: int = seats.find(seats[p]) if p < seats.size() else p
		if first != p:
			_page[p].clear()
			_page[first].append(p)
	locals = _page[local]
	for p in locals:
		for f in delay:  # the frames before the first delayed input: neutral
			_inputs[p].append(InputFrame.NEUTRAL)
		_known[p] = delay - 1


## The newest frame with every player's real input: the state up to its end is final on every peer.
func confirmed() -> int:
	var c: int = _known[local]
	for p in _known.size():
		if _bot_from[p] < 0:  # a CPU's inputs are never waited for
			c = mini(c, _known[p])
	return c


## True once the result is final on every peer: every real input up to the frame the winner showed is here.
## sim.winner() alone can be a guess that a late packet takes back.
func decided() -> bool:
	if _dirty >= 0 and _dirty < _won:
		return false  # the inputs are here, but the next tick() has yet to re-step them: the win may go
	return _won >= 0 and confirmed() >= _won - 1


## The decided match's end, the same on every peer: [the winner (-1: nobody), the frame he showed, that frame's checksum].
func verdict() -> Array[int]:
	return [maxi(_who_won, -1), _won, checksum(sim.save_state() if _won == sim.frame else _states[_won % RING])]


## One 60 Hz tick: fix any wrong guesses, then step one frame with this peer's input. False if it waited instead
## (no input was taken): the peers are MAX_ROLLBACK frames apart, or this one is ahead and lets the other catch up.
## `more`: the inputs of the other players at this computer, in order.
func _t_tick(local_input: int, more := PackedInt32Array()) -> bool:
	_ticks += 1
	for p in _ease.size():
		_ease[p][2] = maxi(_ease[p][2] - 1, 0)
	_resim()
	_check()
	_leads.append(_lead())
	if _leads.size() > LEADS:
		_leads.remove_at(0)
	var lead: int = Array(_leads).min()  # wait more often the further ahead: 1 frame ahead every 8th tick, 8 every tick
	if lead == 0:
		waits_for = -1  # ahead for a tick or two only, by the wire's jitter: it slows for nobody (NetGame's slow line reads this)
	var skip: bool = _skip(lead)
	stalled = sim.frame - confirmed() > MAX_ROLLBACK or skip
	if stalled or not desync.is_empty():
		return false
	for k in locals.size():  # for frame sim.frame + delay
		_inputs[locals[k]].append((local_input if k == 0 else (more[k - 1] if k <= more.size() else InputFrame.NEUTRAL)) & INPUT_MASK)
		_known[locals[k]] += 1
	_step()
	return true


## True on the ticks a game `lead` frames ahead leaves out: SKIP_PER_LEAD of them, spread evenly.
func _skip(lead: int) -> bool:
	_owed += maxi(lead, 0) * SKIP_PER_LEAD  # kept while it is level for a moment: a lead that flickers between 1 and 0 is still worked off
	if _owed < 1000:
		return false
	_owed = mini(_owed - 1000, 999)  # further ahead than 8: nothing saved up for when it is level again
	return true


## The packet for `peer`, to send every tick (DESIGN §4): our frame, what we have of theirs, every input of ours
## they have not acked (MAX_INPUTS frames at most; each player's here in turn), and our newest checksum.
func make_packet(peer: int) -> PackedByteArray:
	var first: int = _acked[peer] + 1
	var count: int = clampi(_known[local] - first + 1, 0, MAX_INPUTS)
	var out := PackedByteArray()
	out.resize(HEAD + count * 4 * locals.size())
	out.encode_u8(0, match_id)
	out.encode_u32(1, sim.frame)
	out.encode_s32(5, _known[peer])
	out.encode_u32(9, first)
	out.encode_u8(13, count)
	var check: int = _next_check - CHECK_EVERY
	out.encode_u32(14, check if sums.has(check) else 0)
	out.encode_u32(18, sums.get(check, 0))
	for k in locals.size():
		for i in count:
			out.encode_u32(HEAD + (k * count + i) * 4, _inputs[locals[k]][first + i])
	return out


## A packet from `peer`. Anything malformed is dropped whole.
func read_packet(peer: int, data: PackedByteArray) -> void:
	if peer < 0 or peer >= _known.size() or peer == local or _page[peer].is_empty() or _bot_from[peer] >= 0 or data.size() < HEAD or data.decode_u8(0) != match_id:
		return
	var count: int = data.decode_u8(13)
	var page: PackedInt32Array = _page[peer]
	if count > MAX_INPUTS or data.size() != HEAD + count * 4 * page.size():
		return
	var frame: int = data.decode_u32(1)
	var ack: int = data.decode_s32(5)
	var first: int = data.decode_u32(9)
	if ack > _known[local] or first > _known[peer] + 1:
		return  # an ack for an input never sent, or a gap: not from an honest peer
	if frame >= _their_frame[peer]:  # packets arrive in any order: only the newest tells the time
		_their_frame[peer] = frame
		_their_lag[peer] = frame - ack
	_acked[peer] = maxi(_acked[peer], ack)
	for k in page.size():
		for i in count:
			if first + i == _known[page[k]] + 1:
				_add_remote(page[k], first + i, data.decode_u32(HEAD + (k * count + i) * 4) & INPUT_MASK)
	var check: int = data.decode_u32(14)
	if check > 0:
		_their_sums[peer][check] = data.decode_u32(18)
		_compare(check)


func _add_remote(p: int, f: int, input: int) -> void:
	if f < _inputs[p].size():
		if f < sim.frame and _inputs[p][f] != input:
			_dirty = f if _dirty < 0 else mini(_dirty, f)
		_inputs[p][f] = input
	else:
		_inputs[p].append(input)
	_known[p] = f


## How many frames this peer runs ahead of the slowest other: half of how much staler our view of him is than his
## of us. 0 = not ahead. A slow device (50 Hz against 60) keeps it up, so the wait grows with it (the audit's #21).
func _lead() -> int:
	var lead := 0
	waits_for = -1
	for p in _known.size():
		if p != local and _bot_from[p] < 0 and _their_frame[p] > 0:
			var ahead: int = ((sim.frame - _known[p]) - _their_lag[p]) / 2
			if ahead > lead:
				lead = ahead
				waits_for = p
	return lead


func _step() -> void:
	var f: int = sim.frame
	_states[f % RING] = sim.save_state()
	var inputs := PackedInt32Array()
	for p in _known.size():
		if _bot_from[p] >= 0 and f >= _bot_from[p]:  # the CPU: worked out again on every step, re-steps too
			var think: int = int(bot.call(sim, p)) & INPUT_MASK
			if f < _inputs[p].size():
				_inputs[p][f] = think
			else:
				_inputs[p].append(think)
		elif f > _known[p]:  # a guess: his last known input, written down so a late real one can be compared
			var guess: int = _inputs[p][_known[p]] if _known[p] >= 0 else InputFrame.NEUTRAL
			if f < _inputs[p].size():
				_inputs[p][f] = guess
			else:
				_inputs[p].append(guess)
		inputs.append(_inputs[p][f])
	sim.step(inputs)
	while not _blows.is_empty() and _blows[-1].f >= f:  # a re-step makes this frame's anew
		_blows.pop_back()
	for e in sim.events:
		if e.type in ["hit", "throw"]:
			_blows.append({"f": f, "move": sim.fighters[int(e.attacker)].move}.merged(e))  # a throw names no move: read later it may be another
		var key: String = event_key(f, e)
		_stale.erase(key)  # made again by this re-step: it stands
		if not _shown.has(key):
			_shown[key] = f
			e["f"] = f
			e["key"] = key
			if e.type in HELD:
				_held.append(e)
			else:
				_events.append(e)
		elif e.type in HELD:  # the same KO by a corrected way out: its show (KoShow.kind()) goes by the true line and speed; a bird's kill too
			for was in _held:
				if was.key == key:
					was.merge(e, true)
	if sim.winner() == -1:
		_won = -1
	elif _won < 0:
		_won = sim.frame
		_who_won = sim.winner()


func _t__resim() -> void:
	if _dirty < 0:
		return
	var target: int = sim.frame
	var shown := PackedInt32Array()  # where each fighter is drawn now, before the correction
	for p in _ease.size():
		var o: Vector2i = ease_offset(p)
		shown.append_array([sim.fighters[p].x + o.x, sim.fighters[p].y + o.y])
	sim.load_state(_states[_dirty % RING])
	if _won > _dirty:
		_won = -1  # the win came after the wrong guess: the re-stepped frames say whether, and when
	rollbacks += 1
	last_rollback = target - _dirty
	for key: String in _shown:
		if _shown[key] >= _dirty:
			_stale[key] = true
	_dirty = -1
	while sim.frame < target:
		_step()
	for p in _ease.size():
		var f: Fighter = sim.fighters[p]
		var d := Vector2i(shown[p * 2] - f.x, shown[p * 2 + 1] - f.y)
		var calm: bool = not p in locals and f.state in EASE_STATES and absi(d.x) <= EASE_MAX and absi(d.y) <= EASE_MAX
		_ease[p] = PackedInt32Array([clampi(d.x, -EASE_NEAR, EASE_NEAR), clampi(d.y, -EASE_NEAR, EASE_NEAR), EASE_FRAMES - 1 if calm and EASE_FRAMES > 0 and d != Vector2i.ZERO else 0])
	for key: String in _stale:  # made on a wrong guess only
		_shown.erase(key)
		var was := func(e: Dictionary) -> bool: return e.key == key
		if not (_held.any(was) or _events.any(was)):  # a held KO or one not yet taken was never shown
			_withdrawn.append(key)
		_held = _held.filter(func(e: Dictionary) -> bool: return e.key != key)
		_events = _events.filter(func(e: Dictionary) -> bool: return e.key != key)
	_stale.clear()


## Where the view draws player p, in sub-pixels from his sim position: the rest of an eased correction, else 0.
func ease_offset(p: int) -> Vector2i:
	var e: PackedInt32Array = _ease[p]
	return Vector2i(e[0] * e[2] / EASE_FRAMES, e[1] * e[2] / EASE_FRAMES) if e[2] > 0 else Vector2i.ZERO


## An event's identity across re-steps: its frame, type, who and with what, not where or how hard, so a re-step that
## moves a hit by a pixel is the same hit. The player comes first: a KO's attacker is only its credit, and two KOs
## one frame credited to one attacker are two KOs.
static func event_key(f: int, e: Dictionary) -> String:
	return "%d %s %d %d %d %d" % [f, e.type, e.get("player", e.get("attacker", -1)), e.get("target", -1), e.get("move", -1),
		e.get("n", -1)]


## The events (Sim.events) of every frame stepped since the last call, for the effects: a rollback's re-stepped
## frames give theirs too (a KO the late input revealed), each one once, with its frame `f` and `key`
## (event_key()). A "ko" or a "bird" (HELD) comes only once its frame is confirmed (at most MAX_ROLLBACK frames late), so never a false one.
func take_events() -> Array[Dictionary]:
	var out := _events
	_events = []
	var c: int = confirmed()
	out.append_array(_held.filter(func(e: Dictionary) -> bool: return e.f <= c))
	_held = _held.filter(func(e: Dictionary) -> bool: return e.f > c)
	if _withdrawn.size() > 256:  # nobody is taking them
		_withdrawn = _withdrawn.slice(-64)
	if _shown.size() > 256:  # only frames a rollback can still reach need remembering
		for key: String in _shown.keys():
			if _shown[key] < sim.frame - RING:
				_shown.erase(key)
	return out


## The hits and throws whose frame is confirmed since the last call, each once and in order, with the numbers they truly had
## on every peer (take_events() hands out the first guess at once, and a guess that never was too): for what is worked out
## from a blow's own numbers and must be the same for everybody (view/finisher.gd's roll). At most MAX_ROLLBACK frames late.
func take_blows() -> Array[Dictionary]:
	var c: int = confirmed() if _dirty < 0 else mini(confirmed(), _dirty - 1)  # a frame yet to be re-stepped still has the guess's
	var out: Array[Dictionary] = _blows.filter(func(e: Dictionary) -> bool: return e.f <= c)
	_blows = _blows.slice(out.size())
	return out


## The keys (event_key()) of events handed out by take_events() that a rollback has since shown never happened (a
## wrongly guessed hit), each once, so the effects can drop their sparks. Emptied by the call.
func take_withdrawn() -> PackedStringArray:
	var out := _withdrawn
	_withdrawn = PackedStringArray()
	return out


## Takes the checksum of each check frame once the frames before it are confirmed.
func _check() -> void:
	while _next_check <= sim.frame and confirmed() >= _next_check - 1:
		var state: PackedInt64Array = sim.save_state() if _next_check == sim.frame else _states[_next_check % RING]
		sums[_next_check] = checksum(state)
		_compare(_next_check)
		_next_check += CHECK_EVERY


func _compare(check: int) -> void:
	if not sums.has(check) or not desync.is_empty():
		return
	for p in _their_sums.size():
		if _their_sums[p].has(check) and _their_sums[p][check] != sums[check]:
			desync = {"frame": check, "mine": sums[check], "theirs": _their_sums[p][check], "peer": p}
			return
		_their_sums[p].erase(check)


## The newest frame whose real input from player p is here.
func known(p: int) -> int:
	return _known[p]


## Player p's last real inputs, `count` at most, ending at known(p).
func tail(p: int, count: int) -> PackedInt32Array:
	return _inputs[p].slice(maxi(_known[p] + 1 - count, 0), _known[p] + 1)


## Player p dropped: his real inputs end at frame `last` and the CPU plays him from the next (PLAN §8.2). Every
## peer must be given the same `last`; `inputs` are his real ones ending at `last`, for a peer that has fewer.
## False if this peer cannot get there (it has inputs past `last`, or `inputs` leaves a gap): it is out of sync.
func set_bot(p: int, last: int, inputs: PackedInt32Array) -> bool:
	if p < 0 or p >= _known.size() or p in locals or _bot_from[p] >= 0 or _known[p] > last or last - inputs.size() > _known[p]:
		return false
	while _known[p] < last:
		_add_remote(p, _known[p] + 1, inputs[inputs.size() - 1 - (last - _known[p] - 1)] & INPUT_MASK)
	_bot_from[p] = last + 1
	if last + 1 < sim.frame:
		_dirty = last + 1 if _dirty < 0 else mini(_dirty, last + 1)
	return true


## Sim.checksum() for a saved state: FNV-1a over its 32-bit words.
static func checksum(state: PackedInt64Array) -> int:
	var h: int = Sim.FNV_OFFSET
	for v in state:
		h = ((h ^ (v & MASK)) * Sim.FNV_PRIME) & MASK
		h = ((h ^ ((v >> 32) & MASK)) * Sim.FNV_PRIME) & MASK
	return h


## Input delay from the round trip in ms, plus 1 with 3 or 4 peers. At least 1 frame above 50 ms (decision 165): with
## none, every remote action start is corrected 3 or more frames late and fighters snap.
static func delay_for(ping_ms: int, players: int) -> int:
	return mini((0 if ping_ms <= 50 else (1 if ping_ms <= 110 else (2 if ping_ms <= 180 else 3))) + (1 if players > 2 else 0), 4)


## The match so far as text, for a desync report: seed + inputs is a full replay (PLAN §12.2).
func replay() -> Dictionary:
	return {"frame": sim.frame, "confirmed": confirmed(), "inputs": _inputs}


func tick(local_input: int, more := PackedInt32Array()) -> bool:
	var _t0 := Time.get_ticks_usec()
	var _r: bool = _t_tick(local_input, more)
	preload("res://view/_probe.gd").add("rollback.tick", Time.get_ticks_usec() - _t0)
	return _r


func _resim() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__resim()
	preload("res://view/_probe.gd").add("rollback._resim", Time.get_ticks_usec() - _t0)
