class_name ImpiProps
extends FighterProps
## The Impi's ghost warriors with the small spears they throw, and the spear he throws. From the sim's state alone (core/horns.gd).
## The herd is a spirit animal (content/spirits.json).

const GHOST := preload("res://art/shaders/ghost.gdshader")
const COMES := 10.0  # ticks a ghost takes to be there whole
const GOES := 30.0  # its last ticks
const THROWS := 16  # ticks of a ghost's throw
const DROPS := 12  # ticks a spent spear takes to fall away
var _ghosts: Array[FramePlayer] = []
var _small: Array[FramePlayer] = []
var _spear: FramePlayer


func _init(who: FramePlayer) -> void:
	super("")
	for k in 2:
		_ghosts.append(FramePlayer.new(who.warrior))
		_small.append(FramePlayer.new(who.warrior))
		add_child(_ghosts[k])
		front.add_child(_small[k])
	_spear = FramePlayer.new(who.warrior)
	front.add_child(_spear)
	add_child(front)
	z_index = 1
	front.z_as_relative = false
	front.z_index = Doll.Z_SPAN * 5 - 1
	hide_all()


func hide_all() -> void:
	for n: FramePlayer in _ghosts + _small + [_spear]:
		n.visible = false


func set_light(light: Dictionary) -> void:
	_spear.set_light(light)
	for n: FramePlayer in _ghosts + _small:  # no bodies of this world
		n.set_light({})
	for n in _ghosts:
		var m := ShaderMaterial.new()
		m.shader = GHOST
		n.body.material = m
		n.body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func in_hand(_f: Fighter, anim: String, t: int) -> Array:
	return [anim, t]


func show_for(f: Fighter, _at: Vector2, _anim: String, _t: float, _entry: Dictionary, frame: int) -> void:
	hide_all()
	var life: int = Horns._row(f)[Horns.Row.LIFE]
	for k in 2:
		var h: PackedInt32Array = Horns.read(f, k)
		if h.is_empty():
			continue
		var p := Vector2(h[Horns.X], h[Horns.Y]) / Fighter.SUB * 2.0
		if h[Horns.RUNS] == 1:
			_there(k, 1.0)
			_put(_ghosts[k], "ghost_stab" if _struck(f, h) else "ghost_run", frame, p, h[Horns.DIR])
			continue
		var there: float = minf(minf((life - h[Horns.LEFT] + 1) / COMES, h[Horns.LEFT] / GOES), 1.0)
		_there(k, there)
		if h[Horns.AGE] == 0 or h[Horns.AGE] >= THROWS:
			_put(_ghosts[k], "ghost_stand", 0, p, h[Horns.DIR])
		else:
			_put(_ghosts[k], "ghost_throw", h[Horns.AGE], p, h[Horns.DIR])
		if h[Horns.AGE] > 0:
			var way: float = deg_to_rad(h[Horns.WAY] * Horns.TURN / 100.0)
			_put(_small[k], "spear_small", 0, Vector2(Horns.spear_at(f, h, h[Horns.AGE])) / Fighter.SUB * 2.0, 1)
			_small[k].rotation = -way
	if f.shot == 0 or f._moves.names[f.shot] == "herd":
		return
	var gone: int = Fighter.SHOT_REST + f.shot_left if f.shot_left < 0 else 0
	var s := Vector2(f.shot_x, f.shot_y) / Fighter.SUB * 2.0
	if gone < DROPS:
		_put(_spear, "spear_fly", 0, s + Vector2(0, gone * gone * 0.25), f.shot_dir, 1.0 - 0.33 * (gone / 4))
		var by: Vector2i = Sim._shot_step(f)
		_spear.rotation = atan2(by.y, absi(by.x)) * f.shot_dir if by.x != 0 else 0.0


func _there(k: int, much: float) -> void:
	if _ghosts[k].body.material is ShaderMaterial:
		(_ghosts[k].body.material as ShaderMaterial).set_shader_parameter("there", much)


## Whether a running ghost has just met a foe: what he keeps of each says so (Horns._foe) for as long as a blow counts.
static func _struck(f: Fighter, h: PackedInt32Array) -> bool:
	for t in 8:
		var v: int = Horns._foe(f, t)
		if h[Horns.MASK] >> t & 1 and ((v > 0 and v <= 2 * Horns.SIDES) or v > Horns.SHUT_IN + Horns._row(f)[Horns.Row.AGAIN] / Horns.REST_STEP - 2):
			return true
	return false
