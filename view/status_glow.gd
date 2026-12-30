class_name StatusGlow
extends Node2D
## The state a fighter is in, on his body: armour, a dodge, the protection after a KO, a counter's guard, a charge, a launch that
## kills, a helpless fall. look() reads it off the fighter alone, so it is there on exactly those frames, and a rollback cannot
## leave it behind; it is also the one place another body light can take it from. Hangs on his FramePlayer as the Aura does. View
## only. The sparks and sounds: view/status_cues.gd.

const GLOW := preload("res://art/shaders/status_glow.gdshader")
## The owner: "almost see-through ... a minor colored effect, so it doesn't take away from what else is happening": a faint edge, a
## tint of a tenth at most, his own drawing always the stronger. No two alike in colour nor in brightness (tests/view/test_status_fx.gd).
const ARMOUR := Color(0.94, 0.40, 0.05)
const DODGE := Color(0.80, 0.94, 1.0)
const SAFE := Color(0.36, 0.80, 0.55)
const COUNTER := Color(0.25, 0.62, 0.85)
const CHARGE := Color(1.0, 0.86, 0.42)
const DEADLY := Color(0.72, 0.08, 0.04)
const HELPLESS := Color(0.12, 0.11, 0.18)
const TIRED := 0.4  # what is left of a dodge's look when it is used up
const HURRY := 24  # the protection's last frames: it beats twice as fast
const FLASH := 7  # frames of the armour's flash
const GHOSTS := 3
const GHOST_EVERY := 3  # frames between two after-images
const PALE := 0.11  # how much of the ice lies on a fresh dodge
const GHOST_ALPHA := 0.11

var _of: FramePlayer
var _body := Sprite2D.new()
var _ghosts: Array[Sprite2D] = []
var _past: Array[Dictionary] = []  # the drawings of his roll or dodge in the last frames


func _init(of: FramePlayer) -> void:
	_of = of
	for n in GHOSTS + 1:
		var s := _body if n == GHOSTS else Sprite2D.new()
		s.material = ShaderMaterial.new()
		(s.material as ShaderMaterial).shader = GLOW
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		s.centered = false
		s.region_enabled = true
		s.visible = false
		if n < GHOSTS:
			s.show_behind_parent = true
			_ghosts.append(s)
			of.add_child(s)
	add_child(_body)
	of.add_child(self)


## What his state looks like now: {what, colour, edge, fill, band}; {} for none. `full`: the frames his neutral special is held
## until it is full, 0 when it has no such charge.
static func look(f: Fighter, full := 0) -> Dictionary:
	const S := Fighter.State
	if f.lives <= 0 or f.state == S.OUT:
		return {}
	if f.doomed == 1 and f.state == S.TUMBLE:
		return {what = "deadly", colour = DEADLY, edge = 0.5, fill = 0.05, band = -1.0}
	if f.intangible() and (f._dodging() or f.attacking()):
		var s: float = tired(f)
		return {what = "dodge", colour = DODGE, edge = 0.3 * s, fill = PALE * s, band = fposmod(f.state_frame / 16.0, 1.0) if s > 0.6 else -1.0}
	if f.intangible() or f.invincibility > 0:
		var left: int = maxi(f.invuln, f.invincibility)
		var beat: float = 0.5 + 0.5 * cos((left if left > 0 else f.state_frame) * TAU / (12.0 if left > 0 and left <= HURRY else 24.0))
		return {what = "safe", colour = SAFE, edge = 0.24 + 0.22 * beat, fill = 0.01 + 0.03 * beat, band = -1.0}
	var mv: Moves.Move = f._now()
	if mv != null and f.clanks() and Combat.armoured(0, mv, f.state_frame):
		return {what = "armour", colour = ARMOUR, edge = 0.48, fill = 0.05, band = -1.0}
	if f.countering():
		return {what = "counter", colour = COUNTER, edge = 0.42, fill = 0.04, band = -1.0}
	var much: float = charged(f, full)
	if much > 0.0:
		return {what = "charge", colour = CHARGE, edge = 0.08 + 0.34 * much, fill = 0.03 * much, band = -1.0}
	if f.state == S.HELPLESS:
		return {what = "helpless", colour = HELPLESS, edge = 0.0, fill = 0.12, band = -1.0}
	return {}


## How fresh his dodge is, 1 to TIRED. A move's own safe frames never tire.
static func tired(f: Fighter) -> float:
	return lerpf(1.0, TIRED, float(f.dodge_stale) / Fighter.DODGE_STALE_MAX) if f._dodging() else 1.0


## How far the smash or the neutral special he is holding is charged, 0 to 1.
static func charged(f: Fighter, full: int) -> float:
	if f.charging():
		return minf(1.0, float(f.charge) / maxi(f._t.charge_max, 1))
	if full > 0 and f.charge > 0 and f.state == Fighter.State.SPECIAL and f.state_frame == f._now().hold_at:
		return minf(1.0, float(f.charge) / full)
	return 0.0


## Once a step, after he is placed. `flash`: frames since his armour took a blow, under 0 or past FLASH for none.
static func follow(drawn: FramePlayer, f: Fighter, frame: int, shown: bool, full := 0, flash := -1) -> void:
	var is_now: Dictionary = look(f, full) if shown else {}
	if shown and flash >= 0 and flash < FLASH:
		is_now = {what = "struck", colour = ARMOUR, edge = 0.62, fill = 0.22 * (1.0 - float(flash) / FLASH), band = -1.0}
	if drawn.status == null:
		if is_now.is_empty():
			return
		drawn.status = StatusGlow.new(drawn)
	drawn.status._show(f, is_now, frame, shown)


func _show(f: Fighter, now: Dictionary, frame: int, shown: bool) -> void:
	_body.visible = not now.is_empty()
	if _body.visible:
		_copy(_body, _picture(frame))
		_paint(_body, now)
	_past = _past.filter(func(p: Dictionary) -> bool: return p.frame < frame and p.frame >= frame - GHOSTS * GHOST_EVERY)  # a rollback's later ones go too
	if not shown:
		_past.clear()
	for n in GHOSTS:
		var g: Sprite2D = _ghosts[n]
		var at: int = _past.find_custom(func(p: Dictionary) -> bool: return p.frame == frame - (n + 1) * GHOST_EVERY)
		g.visible = at >= 0
		if g.visible:
			var p: Dictionary = _past[at]
			_copy(g, p)
			g.position = (p.at - _of.position) / _of.scale
			g.scale = p.zoom * p.turn / _of.scale
			_paint(g, {colour = DODGE, edge = 0.0, fill = GHOST_ALPHA * p.strong * (1.0 - float(n) / GHOSTS), band = -1.0})
	if now.get("what", "") == "dodge" and f._dodging() and (f.state != Fighter.State.SPOT_DODGE and (f.state != Fighter.State.AIR_DODGE or f.dodged == 2)):
		var p := _picture(frame)
		p.strong = tired(f)
		_past.append(p)


## The drawing he shows and where.
func _picture(frame: int) -> Dictionary:
	var b: Sprite2D = _of.body
	return {frame = frame, tex = b.texture, box = b.region_rect, offset = b.offset, zoom = b.scale if b != _of else Vector2.ONE,
		at = _of.position, turn = _of.scale, strong = 1.0}


func _copy(s: Sprite2D, p: Dictionary) -> void:
	s.texture = p.tex
	s.region_rect = p.box
	s.offset = p.offset
	s.scale = p.zoom
	var m := s.material as ShaderMaterial
	m.set_shader_parameter("box", Vector4(p.box.position.x, p.box.position.y, p.box.size.x, p.box.size.y))
	m.set_shader_parameter("px", 1.0 / p.zoom.y)


static func _paint(s: Sprite2D, now: Dictionary) -> void:
	var m := s.material as ShaderMaterial
	var c: Color = now.colour
	m.set_shader_parameter("colour", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("edge", now.edge)
	m.set_shader_parameter("fill", now.fill)
	m.set_shader_parameter("band", now.band)
