class_name LoopbackTransport
extends Transport
## A pretend network for tests: every endpoint made from one hub() shares its wires. Unreliable packets take
## `latency` ticks plus up to `jitter`, in any order, and `loss` in 1000 vanish; all from a seeded Rng, so a test
## run is the same every time. The caller moves time with step().

var id: int
var _hub: Dictionary
var _dropped: Array[int] = []


static func hub(seed_value: int, latency: int, jitter: int, loss: int) -> Dictionary:
	return {"rng": Rng.new(seed_value), "latency": latency, "jitter": jitter, "loss": loss, "tick": 0, "wire": [], "ids": []}


func _init(hub_: Dictionary, id_: int) -> void:
	_hub = hub_
	id = id_
	_hub.ids.append(id)
	me = id
	code = "TEST"


static func step(hub_: Dictionary) -> void:
	hub_.tick += 1


func send(peer: int, data: PackedByteArray, reliable := false) -> void:
	var rng: Rng = _hub.rng
	if peer in _dropped or not id in _hub.ids:
		return
	if not reliable and rng.chance_permille(_hub.loss):
		return
	_hub.wire.append([_hub.tick + _hub.latency + rng.range_int(0, _hub.jitter), peer, id, data, reliable])


func poll() -> Array:
	var out: Array = []
	var rest: Array = []
	for m: Array in _hub.wire:
		if m[1] == id and m[0] <= _hub.tick:
			if not m[2] in _dropped:
				out.append([m[2], m[3], m[4]])
		else:
			rest.append(m)
	_hub.wire = rest
	return out


func peers() -> PackedInt32Array:
	var out := PackedInt32Array()
	for other: int in _hub.ids:
		if other != id and not other in _dropped:
			out.append(other)
	return out


func drop(peer: int) -> void:
	_dropped.append(peer)


## Unplugs this endpoint: the others stop seeing it.
func close() -> void:
	_hub.ids.erase(id)
