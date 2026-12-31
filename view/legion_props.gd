class_name LegionProps
extends FighterProps
## What leaves the Legionary's hand: his javelin, and the caltrops that lie where he threw them. From the sim's state alone.

const FLIES := 6.0  # ticks from his hand to the floor
const HAND := Vector2(26, 30)  # view px: his open hand is so far behind the place they come down on, and over it
const DROPS := 12  # ticks a spent javelin takes to fall away
const FADES := 24.0  # the caltrops' last ticks
var _pilum: FramePlayer
var _spikes: FramePlayer


func _init(who: FramePlayer) -> void:
	super("")
	_pilum = FramePlayer.new(who.warrior)
	_spikes = FramePlayer.new(who.warrior)
	add_child(_spikes)
	add_child(front)
	front.add_child(_pilum)
	z_index = 1
	front.z_as_relative = false
	front.z_index = Doll.Z_SPAN * 5 - 1
	hide_all()


func hide_all() -> void:
	_pilum.visible = false
	_spikes.visible = false


func set_light(light: Dictionary) -> void:
	_pilum.set_light(light)
	_spikes.set_light(light)


func in_hand(_f: Fighter, anim: String, t: int) -> Array:
	return [anim, t]


func show_for(f: Fighter, _at: Vector2, _anim: String, _t: float, _entry: Dictionary, _frame: int) -> void:
	hide_all()
	if f.shot != 0:
		var p := Vector2(f.shot_x, f.shot_y) / Fighter.SUB * 2.0
		var gone: int = Fighter.SHOT_REST + f.shot_left if f.shot_left < 0 else 0
		if gone < DROPS:
			_put(_pilum, "pilum_fly", 0, p + Vector2(0, gone * gone * 0.25), f.shot_dir, 1.0 - 0.33 * (gone / 4))
			var by: Vector2i = Sim._shot_step(f)
			_pilum.rotation = atan2(by.y, absi(by.x)) * f.shot_dir if by.x != 0 else 0.0
	var thrown: PackedInt32Array = f._moves.get_move(Sim.SPIKES).spikes
	if f.resting > 0 and not thrown.is_empty():
		var age: int = thrown[2] - f.resting
		var p := Vector2(f.hook_x, f.hook_y) / Fighter.SUB * 2.0
		if age < FLIES:
			var back_by: float = 1.0 - age / FLIES
			_put(_spikes, "caltrops", age, p - Vector2(HAND.x * f.facing, HAND.y * back_by) * Vector2(back_by, 1), f.facing)
		else:
			_put(_spikes, "caltrops_lie", 0, p, 1, minf(f.resting / FADES, 1.0))
