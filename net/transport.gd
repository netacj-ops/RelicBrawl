class_name Transport
extends RefCounted
## What a match needs from a network (docs/net/DESIGN.md §5). WebRTC and the test loopback implement it; ENet and
## Steam can later. A peer's id is the player number he plays.

var me := -1  # this peer's seat, once the room gave one
var code := ""  # the room's code
var error := ""  # set once when the network fails for good
var route := ""  # "direct", "relay" or "" (not known): how the players' packets travel
var rated := false  # the room can hold fights for rating (net/rated.gd)
var key := ""  # this player's account, told to the room then; "": none
var told: Array[Dictionary] = []  # what the room said about them, for Rated to take
var friends := false  # the room can make friends of two of its players (net/friends.gd); it needs `key` too
var bonds := {}  # seat -> [what he is: "asked", "asks" or "friends", his number on the server], or ["", why not]
var bonded: Array[int] = []  # the seats the room has just said that of, for view/main.gd to take
var left: Dictionary = {}  # seat -> true: in a match, the room said he left. A hint: it may only be his room socket closing


func send(_peer: int, _data: PackedByteArray, _reliable := false) -> void:
	pass


## Words for the room itself.
func tell_room(_text: String) -> void:
	pass


## Asks the one in `seat` to be a friend, or says yes to him.
func befriend(seat: int) -> void:
	tell_room(JSON.stringify({"befriend": seat}))


## The room's word on it, every field checked.
func take_bond(msg: Dictionary) -> void:
	if not (msg.get("befriend") is float or msg.get("befriend") is int):
		return
	var seat := int(msg.befriend)
	if seat < 0 or seat >= NetGame.MOST or seat == me:
		return
	if msg.get("is") is String and msg.get("is") in ["asked", "asks", "friends"]:
		bonds[seat] = [msg.get("is"), MatchRules._int(msg.get("id"), 0, 0, 1 << 40)]
	else:
		bonds[seat] = ["", str(msg.get("why", "")).left(80)]
	bonded.append(seat)


## Everything received since the last call: [[peer, data, reliable], ...].
func poll() -> Array:
	return []


## The peers that are connected now.
func peers() -> PackedInt32Array:
	return PackedInt32Array()


## The seats the room says are here whose connection to this player is not open yet.
func joining() -> PackedInt32Array:
	return PackedInt32Array()


## Stops talking to one peer (he dropped).
func drop(_peer: int) -> void:
	pass


## The match began: the room takes no more players, and is no longer needed.
func lock() -> void:
	pass


## The match is decided: the room takes players again, for the rematch.
func unlock() -> void:
	pass


## The last other player left the match: the room is a lobby again, and whoever of the match's `seats` still sits
## in it is put out (his game is alone too: it has ended, or will when it wakes). The host's only. False if the
## room can take nobody, its socket being gone.
func reopen(_seats: PackedInt32Array) -> bool:
	return true


func close() -> void:
	pass
