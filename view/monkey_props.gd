class_name MonkeyProps
extends FighterProps
## Blackbeard's monkey, a layer of its own over his drawings: on his far fist (each of his drawings says where: "seat"), thrown,
## on the one it scratches, and running home. From the sim's state alone; nothing is written back.

const CALM: PackedStringArray = ["idle", "walk", "turn", "crouch", "shield", "teeter"]  # it sits in these; in all others it holds on tight
const CLINGS := 18.0  # view px: it hangs before the one it rides, not inside him
const STRIPS := {"monkey": "pet_fly", "monkey_on": "pet_on", "monkey_ball": "pet_ball", "monkey_up": "pet_up"}
var _who: FramePlayer  # his own drawing
var _pet: FramePlayer
var _fell := false  # it was on somebody: it comes off on its back; one that struck nobody lands on its hands


func _init(who: FramePlayer) -> void:
	super("")
	_who = who
	_pet = FramePlayer.new(who.warrior)
	_pet.z_as_relative = false
	add_child(_pet)
	hide_all()


func hide_all() -> void:
	_pet.visible = false


func set_light(light: Dictionary) -> void:
	_pet.set_light(light)


func in_hand(_f: Fighter, anim: String, t: int) -> Array:
	return [anim, t]


## [strip, frame] of the monkey away from him. `runs`: the frame of its way home it gets up on; `climbs`: it is at his feet.
static func away(move: String, age: int, runs: int, climbs: bool, fell: bool) -> Array:
	if move != "monkey_home":
		return [STRIPS[move], age]
	if age < runs:
		return ["pet_home" if fell else "pet_miss", age]
	return ["pet_climb" if climbs else "pet_run", age - runs]


func show_for(f: Fighter, _at: Vector2, _anim: String, _t: float, _entry: Dictionary, frame: int) -> void:
	hide_all()
	if not f.pet_home():
		var mv: Moves.Move = f._moves.get_move(f.shot)
		if f.shot_left < 0:
			return
		_fell = mv.name == "monkey_on" or _fell and mv.name == "monkey_home"
		var strip: Array = away(mv.name, f.shot_age, mv.runs.x, absi(f.x - f.shot_x) <= Sim.PET_NEAR, _fell)
		var p := Vector2(f.shot_x, f.shot_y) / Fighter.SUB * 2.0
		p.x -= CLINGS * f.shot_dir if mv.name == "monkey_on" else 0.0
		_pet.z_index = Doll.Z_SPAN * 5 - 1  # as every thrown thing: over the fighters
		_put(_pet, strip[0], strip[1], p, f.shot_dir)
		return
	var e: Dictionary = _who.anims.get(_who.shown[0], {}) if not _who.shown.is_empty() else {}
	if not e.has("seat"):
		return
	var seat: Array = e.seat[_who.shown[1]]
	_pet.z_index = _who.z_index + 1
	_put(_pet, "pet_sit" if _who.shown[0] in CALM else "pet_hug", frame, _who.position + Vector2(seat[0], seat[1]) * _who._zoom * _who.scale, int(signf(_who.scale.x)))
	_pet.modulate.a = _who.modulate.a
