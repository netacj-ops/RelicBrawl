class_name Wisps
extends Node2D
## The Highlander's ghostly particles: one stream that belongs to him, not to a drawing, so it goes on through every state. Soft
## motes glow up near him, drift a little up and fade out where he left them, a little behind him. In a blow fewer and fainter,
## by a slow change. Hangs on his FramePlayer as the Shaolin's Aura does, but lies still in the world. View only.

const SHEET := "res://art/fx/celtic_champion/wisps.png"
const CELL := 48  # sheet px; a row a size (two of haze, three soft, two fine), a column a step of its glow
const STEPS := 8
const ZOOM := 0.4432  # view px a sheet px
const BAKED: PackedStringArray = ["idle", "idle2", "walk", "respawn"]  # their own loops on the slash sheets rest while he has the stream
const RATE := 0.62  # born a tick when he is calm
const BUSY := 0.35  # the share of it in a blow, a throw, a special or the taunt
const EASE := 0.03  # how much that share changes in a tick
const LAG := 0.3  # the last of its life a mote has stayed this much of his way behind
const JUMP := 160.0  # view px in a tick: he was put somewhere else, the motes stay
const GAP := 30  # ticks he was not drawn
const QUIET: Array = [Fighter.State.ATTACK, Fighter.State.AIR_ATTACK, Fighter.State.SPECIAL, Fighter.State.THROW, Fighter.State.GRAB,
	Fighter.State.GRAB_HOLD, Fighter.State.GRAB_PUMMEL, Fighter.State.TAUNT]

static var _tex: Texture2D = null

var born := 0  # how many so far, for the test
var _motes: Array[Dictionary] = []
var _back := Node2D.new()
var _dice := RandomNumberGenerator.new()  # its own: the fight's is not touched
var _share := 0.0  # 0 to 1: how much of the stream flows now
var _due := 0.0
var _at := Vector2.INF
var _frame := -1


func _init(of: FramePlayer) -> void:
	var sharp := ShaderMaterial.new()
	sharp.shader = FramePlayer.SHARP
	for n: Node2D in [self, _back]:
		n.material = sharp
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_back.show_behind_parent = true
	_back.draw.connect(_draw_on.bind(_back, true))
	of.add_child(_back)
	of.move_child(_back, 0)
	of.add_child(self)


## Read before the fight.
static func warm() -> void:
	if _tex == null and ResourceLoader.exists(SHEET):
		_tex = load(SHEET)


## Once a step, after he is placed. Another fighter has none.
static func follow(drawn: FramePlayer, f: Fighter, anim: String, frame: int) -> void:
	if drawn.warrior != "celtic_champion":
		return
	if drawn.wisps == null:
		warm()
		if _tex == null:
			return
		drawn.wisps = Wisps.new(drawn)
	if anim in BAKED and drawn.slash != null:
		drawn.slash.visible = false
		if drawn.back != null:
			drawn.back.visible = false
	drawn.wisps._go(drawn, f, frame)


func _go(drawn: FramePlayer, f: Fighter, frame: int) -> void:
	var tint: Color = drawn.modulate
	for n: Node2D in [self, _back]:  # neither turned, squashed, tinted nor blinking with him
		n.transform = drawn.transform.affine_inverse()
		n.modulate = Color(FramePlayer._undo(tint.r), FramePlayer._undo(tint.g), FramePlayer._undo(tint.b), FramePlayer._undo(tint.a))
	if absi(frame - _frame) > GAP:  # back from a knockout, or another fight: it begins softly again
		_motes.clear()
		_share = 0.0
		_at = Vector2.INF
	for k in clampi(frame - _frame, 0, 4):  # paused or waiting online: none; a rollback's step back: none until the frame is new
		_step(drawn.position, f, frame)
	_frame = frame if absi(frame - _frame) > GAP else maxi(frame, _frame)
	queue_redraw()
	_back.queue_redraw()


func _step(pos: Vector2, f: Fighter, frame: int) -> void:
	var move := Vector2.ZERO
	if _at.distance_to(pos) > JUMP:
		_at = pos
	else:  # eased: a mote takes no part in his tremble, nor in the step of a drawing at the ledge
		move = (pos - _at) * 0.35
		_at += move
	_share = move_toward(_share, BUSY if f.state in QUIET else 1.0, EASE)
	for m in _motes:
		m.age += 1
		m.at += m.drift + move * (1.0 - LAG * m.age / m.life)
	_motes = _motes.filter(func(m: Dictionary) -> bool: return m.age < m.life)
	_due += RATE * _share * (1.0 + 0.35 * sin(frame * TAU / 150.0))  # it breathes, and never stops
	var tall: float = 20.0
	for h in f.column():
		tall = maxf(tall, float(f.y - mini(h[1], h[3]) + h[4]) / Fighter.SUB * 2.0)
	while _due >= 1.0:
		_due -= 1.0
		_bear(pos, f.facing, tall)


func _bear(pos: Vector2, facing: int, tall: float) -> void:
	born += 1
	var front: bool = _dice.randf() < 0.17
	var x: float = clampf(_dice.randfn(-6.0, 23.0), -48.0, 37.0)
	var kind: int = [0, 1, 2, 3, 3, 4, 4, 5, 5, 6, 6, 6][_dice.randi() % 12]
	var y: float = -_dice.randf_range(2.0, tall * (0.42 if front else 1.05))  # before him only low: off his face and blade
	_motes.append({at = pos + Vector2(x * facing, y), front = front, kind = kind, age = 0,
		life = _dice.randi_range(76, 110) if kind < 2 else _dice.randi_range(44, 84),
		drift = Vector2(_dice.randf_range(-0.015, 0.015), _dice.randf_range(-0.09, -0.03)), seed = _dice.randf()})


func _draw() -> void:
	_draw_on(self, false)


func _draw_on(canvas: Node2D, behind: bool) -> void:
	var light := Color(1.0, 1.0, 1.0, 0.5 + 0.5 * _share)
	for m in _motes:
		if m.front == behind:
			continue
		var glow: float = pow(sin(PI * pow(float(m.age) / m.life, 0.8)), 1.4) * (0.9 + 0.1 * sin(m.age * 0.21 + m.seed * TAU))
		var step := roundi(glow * STEPS) - 1
		if step >= 0:
			canvas.draw_texture_rect_region(_tex, Rect2(m.at - Vector2.ONE * CELL * ZOOM / 2.0, Vector2.ONE * CELL * ZOOM),
					Rect2(step * CELL, int(m.kind) * CELL, CELL, CELL), light)
