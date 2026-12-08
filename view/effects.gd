class_name Effects
extends Node2D
## Hit sparks, shield rings, flashes, dust and KO bursts from the sim's events, drawn in code, and the screen
## shake (MVP §11 Track D). The shake thresholds are Ultimate's (LIKELY); the sizes and lengths are ours.
## Draws in world px: main.gd scales this node by VIEW_SCALE. View only, so floats and randf() are fine.

const SCREEN := Rect2(0, 0, 480, 270)
const SPARK := Color("fff4c0")
const METEOR := Color("c060ff")

var colours: Array[Color] = []  # player colours, set by main.gd
var flash := 0  # frames of white screen flash left
var _fx: Array[Dictionary] = []  # {kind, at, age, life, size, colour, angle}
var _shake_px := 0.0
var _shake_left := 0


## Once per sim step: ages the effects, adds this step's events and returns this frame's shake, in world px.
## New effects show from their first frame, so the 2-frame flash shows twice.
func step(events: Array[Dictionary]) -> Vector2:
	for fx in _fx:
		fx.age += 1
	_fx = _fx.filter(func(fx: Dictionary) -> bool: return fx.age < fx.life)
	flash = maxi(flash - 1, 0)
	for e in events:
		var at := Vector2(float(e.get("x", 0)), float(e.get("y", 0))) / Fighter.SUB
		match String(e.type):
			"hit":
				_hit(e, at)
			"shield_hit":
				_spawn("ring", at, 10, 10.0, colours[int(e.target)].lightened(0.5))
			"shield_break":
				_spawn("flash", at, 20, 50.0, Color.WHITE)
			"bounce":
				_spawn("dust", at, 16, 8.0, Color("c8b8a0"), 90.0 if int(e.surface) == 1 else 0.0)
			"ko":
				_spawn("ko", at.clamp(SCREEN.position, SCREEN.end), 36, 90.0, colours[int(e.player)])
				_shake(6.0, 18)
	queue_redraw()
	if _shake_left <= 0:
		return Vector2.ZERO
	_shake_left -= 1
	return Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized() * _shake_px


func _hit(e: Dictionary, at: Vector2) -> void:
	var kb: int = int(e.kb)
	if int(e.damage) == 0:
		_spawn("small", at, 8, 5.0, Color(0.85, 0.85, 0.85))
		return
	var tags: PackedStringArray = e.get("tags", PackedStringArray())
	var size: float = minf(8.0 + kb / 8.0, 36.0)
	_spawn("meteor" if tags.has("meteor") else "spark", at, 10, size, METEOR if tags.has("meteor") else SPARK, randf() * TAU)
	if e.get("tumble", false):  # Ultimate's 50 and 70 frames of hitstun
		if kb >= 175:
			_shake(5.0, 12)
		elif kb >= 125:
			_shake(2.0, 6)
	if kb >= 160:
		flash = 2


func _spawn(kind: String, at: Vector2, life: int, size: float, colour: Color, angle := 0.0) -> void:
	_fx.append({kind = kind, at = at, age = 0, life = life, size = size, colour = colour, angle = angle})


func _shake(px: float, frames: int) -> void:
	_shake_px = maxf(_shake_px if _shake_left > 0 else 0.0, px)
	_shake_left = maxi(_shake_left, frames)


func clear() -> void:
	_fx.clear()
	flash = 0
	_shake_left = 0
	queue_redraw()


func _draw() -> void:
	for fx in _fx:
		var u: float = float(fx.age) / float(fx.life)  # 0 to 1 over its life
		var c: Color = fx.colour
		c.a = 1.0 - u * u
		var at: Vector2 = fx.at
		var s: float = fx.size
		match String(fx.kind):
			"spark":
				_rays(at, 8, s * (0.5 + u), s * 0.25 * (1.0 + u), fx.angle, c, 2.0)
				draw_circle(at, s * 0.3 * (1.0 - u), Color(1, 1, 1, c.a))
			"meteor":  # rays only downward: the hit sends him down
				for k in 5:
					var dir := Vector2.from_angle(deg_to_rad(50.0 + 20.0 * k))
					draw_line(at + dir * s * 0.2, at + dir * s * (0.6 + u), c, 2.0)
				draw_arc(at, s * 0.4 * (0.5 + u), 0.0, TAU, 16, c, 1.5)
			"small":
				_rays(at, 4, s * (0.6 + u), 1.0, PI / 4.0, c, 1.0)
			"ring":
				draw_arc(at, 4.0 + s * u, 0.0, TAU, 24, c, 2.0)
			"flash":  # a bright pop, then a ring running out
				if u < 0.3:
					draw_circle(at, 10.0 + s * u, Color(1, 1, 1, 0.9 * (1.0 - u / 0.3)))
				draw_arc(at, 8.0 + s * 1.2 * u, 0.0, TAU, 32, c, 3.0)
			"dust":
				var along := Vector2.from_angle(deg_to_rad(fx.angle))
				for k in [-1.0, 1.0]:
					for n in 3:
						var p: Vector2 = at + along * k * (3.0 + n * 4.0) * (0.4 + u) - along.orthogonal() * k * u * 2.0
						draw_circle(p, (4.5 - n * 0.9) * (1.0 - u * 0.4), Color(c, c.a * 0.85))
			"ko":  # a fan of long rays from the blast line into the screen
				var inward := (SCREEN.get_center() - at).normalized()
				for k in 9:
					var dir := inward.rotated(deg_to_rad(-40.0 + 10.0 * k))
					var reach: float = s * (0.4 + u) * (1.0 if k % 2 == 0 else 0.6)
					draw_line(at, at + dir * reach, c, 4.0 * (1.0 - u) + 1.0)
				draw_circle(at, 14.0 * (1.0 - u) + 2.0, Color(1, 1, 1, c.a))
	if flash > 0:
		draw_rect(SCREEN.grow(80.0), Color(1, 1, 1, 0.55))


## n rays around a centre, from `inner` out to `outer`.
func _rays(at: Vector2, n: int, outer: float, inner: float, angle: float, c: Color, width: float) -> void:
	for k in n:
		var dir := Vector2.from_angle(angle + TAU * k / n)
		draw_line(at + dir * inner, at + dir * outer, c, width)
