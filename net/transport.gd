class_name Transport
extends RefCounted
## What a match needs from a network (docs/net/DESIGN.md §5). WebRTC and the test loopback implement it; ENet and
## Steam can later. A peer's id is the player number he plays.


func send(_peer: int, _data: PackedByteArray, _reliable := false) -> void:
	pass


## Everything received since the last call: [[peer, data, reliable], ...].
func poll() -> Array:
	return []


## The peers that are connected now.
func peers() -> PackedInt32Array:
	return PackedInt32Array()
