class_name Sim
extends RefCounted
## The whole game simulation (PLAN §12.2). Fixed 60 Hz: step() takes one packed input per player and
## advances exactly one frame. Inputs are the only outside influence, so seed + inputs = an exact replay,
## and save_state()/load_state() are all rollback netcode needs (§8.3). Rendering only reads this.

const MASK := 0xFFFFFFFF
const FNV_OFFSET := 2166136261
const FNV_PRIME := 16777619
const HEADER := 3  # frame, rng state, fighter count

var frame: int = 0
var rng: Rng
var stage: Stage
var fighters: Array[Fighter] = []


func _init(player_count: int = 4, seed_value: int = 1, lives: int = 2) -> void:
	assert(player_count >= 1 and player_count <= 4)
	rng = Rng.new(seed_value)
	stage = Stage.new()
	for i in player_count:
		var f := Fighter.new()
		f.lives = lives
		f.spawn(stage.spawns_px[i].x, stage.spawns_px[i].y)
		fighters.append(f)


func step(inputs: PackedInt32Array) -> void:
	assert(inputs.size() == fighters.size())
	for i in fighters.size():
		fighters[i].step(inputs[i], stage)
	_resolve_ledges()
	for i in fighters.size():
		var f: Fighter = fighters[i]
		if f.state != Fighter.State.OUT and f.state != Fighter.State.RESPAWN and stage.outside_blast_zone(f):
			f.ko(stage.respawns_px[i])  # lose a Life; Gold and KO credit come later (PLAN §3.1)
	frame += 1


## One fighter per ledge: the newest grab keeps it and pushes the holder off (ledge trump).
## Two grabs on the same frame: the lower player number keeps it.
func _resolve_ledges() -> void:
	for l in 2:
		var keeper: Fighter = null
		for f in fighters:
			if f.state == Fighter.State.LEDGE_HANG and f.ledge == l and (keeper == null or f.state_frame < keeper.state_frame):
				keeper = f
		for f in fighters:
			if f != keeper and f.state == Fighter.State.LEDGE_HANG and f.ledge == l:
				f.trumped(stage)


func save_state() -> PackedInt64Array:
	var size: int = Fighter.FIELDS.size()
	var out := PackedInt64Array()
	out.resize(HEADER + fighters.size() * size)
	out[0] = frame
	out[1] = rng.state
	out[2] = fighters.size()
	for i in fighters.size():
		fighters[i].write_state(out, HEADER + i * size)
	return out


func load_state(src: PackedInt64Array) -> void:
	assert(src[2] == fighters.size(), "state is for a different player count")
	frame = src[0]
	rng.state = src[1]
	for i in fighters.size():
		fighters[i].read_state(src, HEADER + i * Fighter.FIELDS.size())


## FNV-1a over 32-bit words of the state. Peers compare this to catch desyncs (§8.3).
func checksum() -> int:
	var h: int = FNV_OFFSET
	for v in save_state():
		h = ((h ^ (v & MASK)) * FNV_PRIME) & MASK
		h = ((h ^ ((v >> 32) & MASK)) * FNV_PRIME) & MASK
	return h
