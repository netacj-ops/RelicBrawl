class_name ImpiProps
extends FighterProps
## The Impi's ghost warriors with the small spears they throw, the spear he throws, and the herd beside him and running on. From the
## sim's state alone (core/horns.gd).

const COMES := 10.0  # ticks a ghost takes to be there whole
const GOES := 30.0  # its last ticks
const THROWS := 16  # ticks of a ghost's throw
const DROPS := 12  # ticks a spent spear takes to fall away
const HERD: Array[Vector2] = [Vector2(24, -44), Vector2(-22, -30), Vector2(4, -62), Vector2(48, -28)]  # view px from him: the buffalo beside him
var _ghosts: Array[FramePlayer] = []
var _small: Array[FramePlayer] = []
var _herd: Array[FramePlayer] = []
var _spear: FramePlayer


func _init(who: FramePlayer) -> void:
	super("")
	for k in 2:
		_ghosts.append(FramePlayer.new(who.warrior))
		_small.append(FramePlayer.new(who.warrior))
		add_child(_ghosts[k])
		front.add_child(_small[k])
	for k in HERD.size():
		_herd.append(FramePlayer.new(who.warrior))
		add_child(_herd[k])
	_spear = FramePlayer.new(who.warrior)
	front.add_child(_spear)
	add_child(front)
	z_index = 1
	front.z_as_relative = false
	front.z_index = Doll.Z_SPAN * 5 - 1
	hide_all()


func hide_all() -> void:
	for n: FramePlayer in _ghosts + _small + _herd + [_spear]:
		n.visible = false


func set_light(light: Dictionary) -> void:
	_spear.set_light(light)
	for n: FramePlayer in _ghosts + _small + _herd:  # no bodies of this world
		n.set_light({})


func in_hand(_f: Fighter, anim: String, t: int) -> Array:
	return [anim, t]


func show_for(f: Fighter, at: Vector2, _anim: String, _t: float, _entry: Dictionary, frame: int) -> void:
	hide_all()
	var life: int = Horns._row(f)[Horns.Row.LIFE]
	for k in 2:
		var h: PackedInt32Array = Horns.read(f, k)
		if h.is_empty():
			continue
		var p := Vector2(h[Horns.X], h[Horns.Y]) / Fighter.SUB * 2.0
		if h[Horns.RUNS] == 1:
			_put(_ghosts[k], "ghost_run", frame, p, h[Horns.DIR])
			continue
		var there: float = minf(minf((life - h[Horns.LEFT] + 1) / COMES, h[Horns.LEFT] / GOES), 1.0)
		if h[Horns.AGE] == 0 or h[Horns.AGE] >= THROWS:
			_put(_ghosts[k], "ghost_stand", 0, p, h[Horns.DIR], there)
		else:
			_put(_ghosts[k], "ghost_throw", h[Horns.AGE], p, h[Horns.DIR], there)
		if h[Horns.AGE] > 0:
			var way: float = deg_to_rad(h[Horns.WAY] * Horns.TURN / 100.0)
			_put(_small[k], "spear_small", 0, Vector2(Horns.spear_at(f, h, h[Horns.AGE])) / Fighter.SUB * 2.0, 1)
			_small[k].rotation = -way
	for k in mini(Horns.led(f), HERD.size()):
		_put(_herd[k], "herd", 0, at + HERD[k] * Vector2(f.facing, 1), f.facing, 0.8)
	if f.shot == 0:
		return
	var gone: int = Fighter.SHOT_REST + f.shot_left if f.shot_left < 0 else 0
	var s := Vector2(f.shot_x, f.shot_y) / Fighter.SUB * 2.0
	if f._moves.names[f.shot] == "herd":
		if f.shot_left > 0:
			_put(_herd[0], "herd", 0, s, f.shot_dir, 0.9)
			_put(_herd[1], "herd", 0, s - Vector2(26 * f.shot_dir, 10), f.shot_dir, 0.7)
	elif gone < DROPS:
		_put(_spear, "spear_fly", 0, s + Vector2(0, gone * gone * 0.25), f.shot_dir, 1.0 - 0.33 * (gone / 4))
		var by: Vector2i = Sim._shot_step(f)
		_spear.rotation = atan2(by.y, absi(by.x)) * f.shot_dir if by.x != 0 else 0.0
