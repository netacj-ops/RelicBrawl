class_name ChainView
extends Node2D
## The free end of the Shinobi's chain and the ball on it: from the hand his drawing ends at to the ball, link by link
## (the owner, 22 Dec 2026: the chain in his hands is drawn with him, the flying end is laid by the game). Its places are
## in art/frames/<fighter>/chain.json, one row a game frame (tools/art/atlas/shinobi.py); this lays them. A child of
## FramePlayer.body, so it is in his texels, turns and fades with him. View only: the blow is the move's own hitbox.

const STEPS := 48  # pieces the line is measured in
enum { HAND_X, HAND_Y, BALL_X, BALL_Y, BOW_X, BOW_Y, BEHIND, TRAIL, PIECE, ON_FOE, WAVE, PHASE }  # WAVE: how far a wave on the chain swings out, texels, PHASE: where it is, 0 to 1; PIECE: of "pieces" at the end instead of the ball; ON_FOE: 1, the end is that far from the foe he holds

var _d: Dictionary
var _tex: Texture2D
var _row: Array = []
var _ball := Vector2.ZERO
var foe := Vector2.ZERO  # the fight sets it before play(): the ground point of the one he holds, texels from his, ahead is right; INF: he was knocked off the sickle, no chain
var _behind := Node2D.new()  # what of it lies behind him: the trail, and all of it on some frames


func _init(data: Dictionary, tex: Texture2D) -> void:
	_d = data
	_tex = tex
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_behind.show_behind_parent = true
	_behind.use_parent_material = true
	add_child(_behind)
	draw.connect(func() -> void: _lay(self, false))
	_behind.draw.connect(func() -> void: _lay(_behind, true))
	show_behind_parent = false


## Frame t of an animation; `held`: how long its charge was held (Fighter.charge), which the ball remembers after it.
func show_on(anim: String, t: int, held: int) -> void:
	var rows: Array = _d.anims.get(anim, [])
	var row: Variant = rows[clampi(t, 0, rows.size() - 1)] if not rows.is_empty() else 0
	_row = row if row is Array else []
	if _row.size() > ON_FOE and int(_row[ON_FOE]) == 1 and foe == Vector2.INF:
		_row = []
	visible = not _row.is_empty()
	if visible:
		_ball = ball(anim, t, held) + (foe if _row.size() > ON_FOE and int(_row[ON_FOE]) == 1 else Vector2.ZERO)
	queue_redraw()
	_behind.queue_redraw()


## Where the ball is, texels from his ground point. Let go in the middle of a turn it does not jump: it is ahead of the
## throw by the angle between, and loses that lead before the blow.
func ball(anim: String, t: int, held: int) -> Vector2:
	var row: Array = _d.anims[anim][clampi(t, 0, _d.anims[anim].size() - 1)]
	var at := Vector2(row[BALL_X], row[BALL_Y])
	var r: Dictionary = _d.release.get(anim, {})
	var k: int = t - int(r.get("from", 0))
	if r.is_empty() or held <= 0 or k < 0 or k >= int(r.over):
		return at
	var turns: Array = _d.anims[anim + "_charge"]
	var lead: float = wrapf(_angle(r, turns[mini(held, turns.size() - 1)]) - _angle(r, turns[0]), -PI, PI)
	lead *= 1.0 - float(k) / float(r.over)
	var pivot := _pivot(r, row)
	var flat := Vector2(1.0, r.get("flat", 1.0))
	return pivot + ((at - pivot) / flat).rotated(lead) * flat


static func _pivot(r: Dictionary, row: Array) -> Vector2:
	return Vector2(r.pivot[0], r.pivot[1]) if r.has("pivot") else Vector2(row[HAND_X], row[HAND_Y])


static func _angle(r: Dictionary, row: Array) -> float:
	return ((Vector2(row[BALL_X], row[BALL_Y]) - _pivot(r, row)) / Vector2(1.0, r.get("flat", 1.0))).angle()


## His light, without the parts that go by a place on his body.
func set_light(body: ShaderMaterial) -> void:
	var m: ShaderMaterial = body.duplicate()
	for part: String in ["rim_strength", "shade", "feet_dark", "key_strength", "outline"]:
		m.set_shader_parameter(part, 0.0)
	m.set_shader_parameter("form_size", Vector2.ZERO)  # the map is of his body's sheet, not of this one
	m.set_shader_parameter("reach", -1.0)  # the key light (view/lighting.gd): its colour and level, no lit or shaded side
	material = m


func _lay(on: Node2D, back: bool) -> void:
	if _row.is_empty():
		return
	if back and int(_row[TRAIL]) >= 0:
		var r: Array = _d.trails[int(_row[TRAIL])]
		var size := Vector2(r[2], r[3]) * (float(r[6]) if r.size() > 6 else 2.0)
		on.draw_texture_rect_region(_tex, Rect2(Vector2(r[4], r[5]), size), Rect2(r[0], r[1], r[2], r[3]))
	if (int(_row[BEHIND]) == 1) != back:
		return
	var hand := Vector2(_row[HAND_X], _row[HAND_Y])
	var bow := Vector2(_row[BOW_X], _row[BOW_Y])
	var wave: float = float(_row[WAVE]) if _row.size() > PHASE else 0.0
	var side := (_ball - hand).normalized().orthogonal()
	var line := PackedVector2Array()
	var far := PackedFloat32Array([0.0])
	for i in STEPS + 1:
		var u := float(i) / STEPS
		line.append(hand + (_ball - hand) * u + bow * 4.0 * u * (1.0 - u)
				+ (side * wave * sin(PI * u) * sin(TAU * (1.5 * u - float(_row[PHASE]))) if wave > 0.0 else Vector2.ZERO))
		if i > 0:
			far.append(far[-1] + line[i].distance_to(line[i - 1]))
	var piece: int = int(_row[PIECE]) if _row.size() > PIECE else -1
	var end: float = far[-1] - (float(_d.cap) if piece < 0 else 0.0)
	var count := roundi(end / float(_d.pitch))
	for i in count:
		var s := (i + 0.5) * end / count
		var way := _along(line, far, s + 3.5) - _along(line, far, s - 3.5)
		_put(on, _d.links[posmod(roundi(rad_to_deg(-way.angle()) / 4.0), 45)], _along(line, far, s))
	if piece >= 0:
		var p: Array = _d.pieces[piece]
		_put(on, p, _ball + Vector2(p[4], p[5]))
		return
	var back_way := _along(line, far, maxf(far[-1] - float(_d.cap) * 1.6, 0.0)) - _ball
	_put(on, _d.balls[posmod(roundi(rad_to_deg(-back_way.angle()) / 90.0), 4)], _ball)


static func _along(line: PackedVector2Array, far: PackedFloat32Array, s: float) -> Vector2:
	var i := clampi(far.bsearch(s), 1, far.size() - 1)
	return line[i - 1].lerp(line[i], clampf((s - far[i - 1]) / maxf(far[i] - far[i - 1], 0.001), 0.0, 1.0))


## A piece round its middle, on whole texels as the drawings are.
func _put(on: Node2D, r: Array, at: Vector2) -> void:
	var size := Vector2(r[2], r[3])
	on.draw_texture_rect_region(_tex, Rect2((at - size / 2.0).round(), size), Rect2(r[0], r[1], r[2], r[3]))
