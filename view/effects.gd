class_name Effects
extends Node2D
## Hit sparks, shield rings, flashes, dust and KO bursts from the sim's events, and the screen shake (MVP §11
## Track D). The drawn sheets of art/fx/ (code-drawn by pixelfx) show where they exist; code draws any sheet that
## is missing. The shake thresholds are Ultimate's (LIKELY); the sizes and lengths are ours.
## Draws in world px: main.gd scales this node by VIEW_SCALE. View only, so floats are fine, but no random
## numbers: peers and replays show the same.

const SCREEN := Rect2(0, 0, 480, 270)
const SPARK := Color("fff4c0")
const METEOR := Color("c060ff")
const FX_DIR := "res://art/fx/"
const ART := 0.5  # world px per art px: the world is drawn at VIEW_SCALE 2, the art at 1 (MVP §8.6)
const MEDIUM_KB := 60  # hit_medium from here, hit_strong from STRONG_KB (fable-refine's bands, ours)
const STRONG_KB := 120
const BACK_FOOT := 3.0  # world px behind the ground point, where a dash or a skid kicks up dust (ours)
const GLINT_UP := 24.0  # world px above the feet: the fast-fall glint shows at his chest (ours)
const GLINT_COLOUR := Color(0.78, 0.72, 1.0)  # pale blue-violet like Ultimate's twinkle, no player's colour
const WITHDRAW_AGE := 8  # frames: a rollback's wrong guess is taken back sooner than this (FINAL_PLAN row 14)
## hit_light is a fist recording, kept for the pummel. A sword connects with a swish and the blade's metal.
const HEAVY_SLASH: PackedStringArray = ["jab3", "dash_attack", "fsmash", "usmash", "dsmash", "fair", "bair", "dair",
	"getup_attack"]

var colours: Array[Color] = []  # player colours, set by main.gd
var view := SCREEN:  # the camera's view in world px (main.gd): a KO bursts on its edge and stays there as it moves
	set(v):
		view = v
		for fx in _fx:
			if fx.has("blast"):
				_on_edge(fx)
var flash := 0  # frames of white screen flash left
var _flash_key: Variant = null  # the key of the event that set it, so withdraw() can take a wrong guess's flash back
var sheets: Dictionary = {}  # name -> {tex, cell, frames, ticks, anchor} from art/fx/fx.json; {} without it
var _fx: Array[Dictionary] = []  # {kind, at, age, life, size, colour, angle, flip}; a KO's also its blast point
var _was: PackedInt32Array = []  # each fighter's state at the last step: a dash or a skid is no event
var _was_f: PackedInt32Array = []  # and his state_frame: a re-dash starts DASH again from 0
var _was_ff: PackedInt32Array = []  # and his fast_fall: the glint shows as one starts
var sound := Sfx.new()  # the fight's sounds: takes, pitch, level and pan per play
var names := PackedStringArray()  # who each player is, set by main.gd: the Gladiator's bronze, the Ronin's steel
var _frame := -1  # the sim frame being stepped: it picks each sound's take
var plays := 0  # sounds started, for the tests
var _heard: Dictionary = {}  # [slot, fighter, the frame he entered the state] -> true: a rollback's re-step is not heard twice
var _shakes: Array[Dictionary] = []  # {px, left, age, key}: each its own size and end, a weak one never takes a strong one's
var _key: Variant = null  # the event being shown's key (net/rollback.gd), put on what it starts so withdraw() finds it


func _init() -> void:
	sheets = load_sheets(FX_DIR)
	add_child(sound)


## A sound slot for fighter who, panned to world point at; Sfx picks the take from the sim frame.
func _play(slot: String, db := 0.0, who := -1, at := Vector2.INF) -> void:
	if not sound.takes.has(slot):
		return
	plays += 1
	if not is_inside_tree():  # the tests step effects outside the game
		return
	var x := 0.0 if at == Vector2.INF else (at.x - view.get_center().x) / (view.size.x / 2.0)
	sound.play(slot, who, _frame, x, db)


## The fighter's kind for his sounds: the Gladiator until main.gd names them (WARRIOR there).
func _kind(i: int) -> String:
	return names[i] if i >= 0 and i < names.size() and names[i] != "" else "gladiator"


## fx.json's sheets: each is `frames` cells of `cell` art px in a row, `anchor` (art px in the cell) goes on the
## effect's point, and each cell shows for `ticks` game frames.
static func load_sheets(dir: String) -> Dictionary:
	var out := {}
	if not FileAccess.file_exists(dir + "fx.json"):
		return out
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "fx.json"))
	for fx_name: String in man.fx:
		var e: Dictionary = man.fx[fx_name]
		var tex: Texture2D = load(dir + String(e.file))
		if tex == null:  # not imported (a fresh clone run headless): its code effect draws instead (attack audit #55)
			continue
		out[fx_name] = {tex = tex, cell = Vector2(e.cell[0], e.cell[1]), frames = int(e.frames),
			ticks = int(e.ticks), anchor = Vector2(e.anchor[0], e.anchor[1])}
	return out


## Once per sim step: ages the effects, adds this step's events and the fighters' dust, and returns this frame's
## shake, in world px. New effects show from their first frame, so the 2-frame flash shows twice.
func step(events: Array[Dictionary], fighters: Array = [], frame := -1) -> Vector2:
	_frame = frame
	for fx in _fx:
		fx.age += 1
	_fx = _fx.filter(func(fx: Dictionary) -> bool: return fx.age < fx.life)
	flash = maxi(flash - 1, 0)
	for e in events:
		_frame = int(e.get("f", frame))  # its own frame: an event a rollback hands out late still picks the same take
		_key = e.get("key")
		var at := Vector2(float(e.get("x", 0)), float(e.get("y", 0))) / Fighter.SUB
		match String(e.type):
			"hit":
				_hit(e, at)
			"shield_hit":
				_play("shield_block", 4.5, int(e.target), at)
				var ring: Color = colours[int(e.target)].lightened(0.5)
				if not _sheet("shield_ring", at, ring):
					_spawn("ring", at, 10, 10.0, ring)
			"parry":  # the perfect shield: a white flash and a short screen flash (fable-refine's "parry" sheet when it lands)
				_play("parry", 2.5, int(e.target), at)
				if not _sheet("parry", at, Color.WHITE):
					_spawn("flash", at, 12, 30.0, Color.WHITE)
				_flash(4)
			"grab":  # fable-refine's grey catch, tinted with the grabber's colour, at the grab
				_play("grab", 0.0, int(e.attacker), at)
				if not _sheet("grab_catch", at, colours[int(e.attacker)]):
					_spawn("ring", at, 8, 8.0, colours[int(e.attacker)])
			"pummel":
				_play("hit_light", -6.0, int(e.get("attacker", -1)), at)
				_spawn("small", at, 6, 6.0, Color.WHITE)
			"throw":  # dust at the thrower's back foot, turned with him
				_play("throw", 6.5, int(e.get("attacker", -1)), at)
				if not _sheet("dash_dust", at, Color.WHITE, 0.0, float(int(e.get("facing", 1)))):  # as the dash puffs it
					_spawn("dust", at, 16, 8.0, Color("c8b8a0"))
				var t: int = int(e.get("target", -1))  # and the hit on him: spark, shake and flash as any hit (attack audit #39)
				if t >= 0 and t < fighters.size():
					var g: Fighter = fighters[t]
					_hit(e, Vector2(float(g.x), float(g.y - Fighter.HEIGHT / 2)) / Fighter.SUB)
			"clank":
				_play("clank", 3.0, -1, at)
				if not _sheet("clank", at, Color.WHITE):
					_spawn("small", at, 8, 8.0, Color.WHITE)
				_flash(2)
			"rebound":
				_sheet("rebound", at, Color.WHITE)
			"footstool":  # the puff under the jumper's feet, the hit on the head he used
				_play("footstool", -1.0, int(e.attacker), at)
				_sheet("footstool_hit", at, colours[int(e.attacker)])
				var feet := Vector2(float(e.feet_x), float(e.feet_y)) / Fighter.SUB
				if not _sheet("footstool_puff", feet, Color.WHITE):
					_spawn("dust", feet, 12, 8.0, Color("c8b8a0"))
			"edge_slip":
				if not _sheet("edge_slip", at, Color.WHITE, 0.0, float(int(e.facing))):
					_spawn("dust", at, 12, 8.0, Color("c8b8a0"))
			"grab_clash", "release":
				if not _sheet("rebound", at, Color.WHITE):
					_spawn("small", at, 6, 6.0, Color.WHITE)
			"shield_break":
				_play("shield_break", 4.0, int(e.target), at)
				if not _sheet("shield_break", at, colours[int(e.target)].lightened(0.5)):
					_spawn("flash", at, 20, 50.0, Color.WHITE)
			"land":  # the dust under his feet; a rollback hands a landing out late: its dust starts where it would be by now
				if _sheet("land_dust", at) and e.has("f") and frame >= 0:
					_fx[-1].age = maxi(frame - 1 - int(e.f), 0)
				var hard: bool = int(e.state) != Fighter.State.LANDING
				_play("body_fall" if hard else "land", -2.5 if hard else 2.5, int(e.player), at)
			"bounce":  # the sheet puffs up off a floor: turned away from a side wall (1) or down off the underside (2)
				if int(e.surface) == 2:
					at.y -= Fighter.HEIGHT_PX  # the event is at his feet; his head touched the underside
				var turn: float = [0.0, PI / 2.0 * signf(at.x - SCREEN.get_center().x), PI][clampi(int(e.surface), 0, 2)]
				if not _sheet("land_dust", at, Color.WHITE, turn):
					_spawn("dust", at, 16, 8.0, Color("c8b8a0"), 90.0 if int(e.surface) == 1 else 0.0)
			"ko":  # the sheet is drawn pointing right: turned to point from the blast line into the screen
				_play("ko", 0.0, int(e.player), at)
				_play("thump", 0.0, int(e.player), at)  # the owner approved the KO thump with the dynamic sounds
				if not _sheet("ko_burst", at, colours[int(e.player)].lightened(0.3)):
					_spawn("ko", at, 36, 90.0, colours[int(e.player)])
				_fx[-1].blast = at
				_on_edge(_fx[-1])
				_shake(6.0, 18)
	_frame = frame
	_key = null
	_dust(fighters, frame)
	queue_redraw()
	var px := 0.0
	for s in _shakes:
		px = maxf(px, s.px)
		s.left -= 1
		s.age += 1
	_shakes = _shakes.filter(func(s: Dictionary) -> bool: return s.left > 0)
	if px == 0.0:
		return Vector2.ZERO
	return Vector2.from_angle(_unit(frame) * TAU) * px


## 0 to 1 from a hash of the sim frame and a salt: the same frames shake and turn the same.
func _unit(frame: int, salt: Variant = 0) -> float:
	return float(hash([frame, salt]) & 0xffff) / 65536.0


## The sparks are drawn with their long ray pointing right, along the blow: mirrored when the event's world `angle`
## (centidegrees) sends him leftward, which a bair does with the attacker facing right.
func _hit(e: Dictionary, at: Vector2) -> void:
	var angle: int = int(e.get("angle", 0))
	var flip: float = -1.0 if angle > 9000 and angle < 27000 else 1.0
	# turned along the launch (attack audit #60): world angles go up, the screen's y down; a mirrored sheet already points left
	var turn: float = -deg_to_rad(angle / 100.0) - (PI if flip < 0.0 else 0.0)
	var kb: int = int(e.kb)
	var who: int = int(e.get("attacker", -1))
	var drop := 6.0 if int(e.damage) == 0 else 0.0
	if e.has("move"):  # a sword: a quiet second swish, then the bronze or the steel. No fist.
		var slot := _slash_slot(int(e.move))
		var heavy := slot == "whiff_heavy"
		_play(slot, (-8.0 if heavy else -1.0) - drop, who, at)
		_play("mat_bronze" if _kind(who) == "gladiator" else "mat_steel", (-4.0 if heavy else -4.5) - drop, who, at)
		if kb >= STRONG_KB:  # a low thump under a strong hit (the owner approved it with the dynamic sounds)
			_play("thump", -drop, who, at)
	else:  # a throw's release: the body, under the throw's own sound
		_play("thump", -2.5 - drop, who, at)
	if int(e.damage) == 0:
		if not _sheet("hit_weak", at, Color.WHITE, turn, flip):
			_spawn("small", at, 8, 5.0, Color(0.85, 0.85, 0.85))
		return
	var tags: PackedStringArray = e.get("tags", PackedStringArray())
	var sheet: String = "hit_weak" if kb < MEDIUM_KB else ("hit_medium" if kb < STRONG_KB else "hit_strong")
	if not _sheet("hit_meteor" if tags.has("meteor") else sheet, at, Color.WHITE, turn, flip):
		var size: float = minf(8.0 + kb / 8.0, 36.0)
		_spawn("meteor" if tags.has("meteor") else "spark", at, 10, size, METEOR if tags.has("meteor") else SPARK,
			_unit(_frame, at) * TAU)
	if e.get("tumble", false):  # Ultimate's 50 and 70 frames of hitstun
		if kb >= 175:
			_shake(5.0, 12)
		elif kb >= 125:
			_shake(2.0, 6)
	if kb >= 160:
		_flash(2)


var _slash_at: Dictionary = {}  # "gladiator/jab1" -> the trail's first state_frame (art/fx/<fighter>/slash.json)


## The frame the drawn trail starts. A move with no sheet swings on frame 0.
func _slash_start(i: int, move_id: int) -> int:
	if move_id < 0 or move_id >= Moves.NAMES.size():
		return 0
	var who := _kind(i)
	var key := "%s/%s" % [who, Moves.NAMES[move_id]]
	if not _slash_at.has(key):
		var path := "res://art/fx/%s/slash.json" % who
		if FileAccess.file_exists(path):
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if data is Dictionary:
				for move: String in (data as Dictionary).slash:
					_slash_at["%s/%s" % [who, move]] = int((data as Dictionary).slash[move].start)
		if not _slash_at.has(key):
			_slash_at[key] = 0
	return int(_slash_at[key])


## Light swish, or the heavier one for a finisher, a smash, a dash attack, or a strong aerial.
func _slash_slot(move_id: int) -> String:
	if move_id >= 0 and move_id < Moves.NAMES.size() and HEAVY_SLASH.has(Moves.NAMES[move_id]):
		return "whiff_heavy"
	return "whiff_light"


func _spawn(kind: String, at: Vector2, life: int, size: float, colour: Color, angle := 0.0) -> void:
	_fx.append({kind = kind, at = at, age = 0, life = life, size = size, colour = colour, angle = angle, key = _key})


## A KO burst on the camera's view's edge nearest its blast point, pointing at the view's centre.
func _on_edge(fx: Dictionary) -> void:
	fx.at = (fx.blast as Vector2).clamp(view.position, view.end)
	fx.angle = (view.get_center() - fx.at).angle()


## Starts a drawn sheet with its anchor on `at`, turned by `angle` (radians) and mirrored when `flip` is −1.
## False when there is no such sheet, so the caller draws its code effect instead.
func _sheet(fx_name: String, at: Vector2, colour := Color.WHITE, angle := 0.0, flip := 1.0) -> bool:
	if not sheets.has(fx_name):
		return false
	var s: Dictionary = sheets[fx_name]
	_fx.append({kind = fx_name, at = at, age = 0, life = s.frames * s.ticks, size = 0.0, colour = colour, angle = angle,
		flip = flip, key = _key})
	return true


## Dust, the fast-fall glint and the ledge catch for changes the sim sends no event for: behind the back foot when a dash
## starts moving (a re-dash too) or a skid starts, and on the ledge's corner once a grab's hand is on it. A landing's dust
## comes from the sim's keyed "land" event, so a rollback's re-step can add it or take it back.
func _dust(fighters: Array, frame := -1) -> void:
	if _was.size() != fighters.size():
		_was.resize(fighters.size())
		_was_f.resize(fighters.size())
		_was_ff.resize(fighters.size())
		for i in fighters.size():
			_was[i] = fighters[i].state
			_was_f[i] = fighters[i].state_frame
			_was_ff[i] = fighters[i].fast_fall
	for i in fighters.size():
		var f: Fighter = fighters[i]
		if f.state != _was[i] or (f.state == Fighter.State.DASH and f.state_frame < _was_f[i]):
			var feet := Vector2(f.x, f.y) / Fighter.SUB
			match f.state:
				Fighter.State.JUMPSQUAT:
					_play_once("jump", 3.0, i, f, frame)
				Fighter.State.DASH, Fighter.State.SKID:  # a dash back stands still in TURN_DASH, then moves in DASH
					_sheet("dash_dust", feet - Vector2(BACK_FOOT * f.facing, 0.0), Color.WHITE, 0.0, f.facing)
		if (f.state == Fighter.State.ATTACK or f.state == Fighter.State.AIR_ATTACK) and not f.charging() and f.state_frame == _slash_start(i, f.move):
			var slot := _slash_slot(f.move)
			_play_once(slot, 4.0 if slot == "whiff_heavy" else 2.0, i, f, frame)  # with the trail, not as the attack is chosen
		if f.state == Fighter.State.LEDGE_HANG and f.state_frame >= 1 and (_was[i] != Fighter.State.LEDGE_HANG or _was_f[i] < 1):
			# state_frame 1 ends the snap with the hand home: Ultimate's catch effect is on its frame 2 (MVP §11)
			_sheet("ledge_catch", Vector2(f.x + f.facing * Fighter.HANG_X, f.y - Fighter.HANG_Y) / Fighter.SUB)
		if f.fast_fall == 1 and _was_ff[i] == 0:  # Ultimate's twinkle as a fast fall starts; it stays where he was
			var glint_at := Vector2(f.x, f.y) / Fighter.SUB - Vector2(0.0, GLINT_UP)
			if not _sheet("fastfall_glint", glint_at):  # drawn pale violet: untinted
				_spawn("glint", glint_at, 10, 9.0, GLINT_COLOUR)
		_was[i] = f.state
		_was_f[i] = f.state_frame
		_was_ff[i] = f.fast_fall


## A state's sound, once for fighter i entering it on a given sim frame: online a rollback re-steps the frames and
## can show him entering it again (the events are kept to once by net/rollback.gd take_events). frame -1: always.
func _play_once(slot: String, db: float, i: int, f: Fighter, frame: int) -> void:
	if frame >= 0:
		var key := [slot, i, frame - f.state_frame]
		if _heard.has(key):
			return
		_heard[key] = true
		if _heard.size() > 256:  # only frames a rollback can still reach need remembering
			for k: Array in _heard.keys():
				if k[2] < frame - 120:
					_heard.erase(k)
	_play(slot, db, i, Vector2(f.x, f.y) / Fighter.SUB)


## A screen flash of n frames unless a longer one is on; it carries the event's key, so withdraw() can take it back.
func _flash(n: int) -> void:
	if n >= flash:
		flash = n
		_flash_key = _key


func _shake(px: float, frames: int) -> void:
	_shakes.append({px = px, left = frames, age = 0, key = _key})


## Online, the keys of events a rollback showed but did not make again: their spark, dust and shake go if under
## WITHDRAW_AGE frames old (older ones have been seen; taking them back would flicker). Sounds are never cut.
func withdraw(keys: Array) -> void:
	if keys.is_empty():
		return
	var keep := func(x: Dictionary) -> bool: return x.age >= WITHDRAW_AGE or x.key == null or not keys.has(x.key)
	_fx = _fx.filter(keep)
	_shakes = _shakes.filter(keep)
	if _flash_key != null and keys.has(_flash_key):  # a flash lasts at most 4 frames: always young
		flash = 0
	queue_redraw()


## Paused or on a screen: no flash, no shake. True when there was one to drop, so the caller re-places the camera.
func calm() -> bool:
	var had: bool = flash > 0 or not _shakes.is_empty()
	flash = 0
	_shakes.clear()
	if had:
		queue_redraw()
	return had


func clear() -> void:
	_fx.clear()
	_was.clear()
	_was_f.clear()
	_was_ff.clear()
	_heard.clear()  # a rematch restarts the sim frames: its first landing is not an old one
	flash = 0
	_shakes.clear()
	queue_redraw()


func _draw() -> void:
	for fx in _fx:
		if sheets.has(fx.kind):  # one cell of the sheet every `ticks` game frames, drawn at 1 art px a screen px
			var s: Dictionary = sheets[fx.kind]
			var cell: Vector2 = s.cell
			var k: int = mini(int(fx.age) / int(s.ticks), int(s.frames) - 1)
			draw_set_transform(fx.at, fx.angle, Vector2(ART * fx.flip, ART))
			draw_texture_rect_region(s.tex, Rect2(-s.anchor, cell), Rect2(cell.x * k, 0.0, cell.x, cell.y), fx.colour)
			draw_set_transform(Vector2.ZERO)
			continue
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
			"glint":  # a four-point star that flares and fades
				var r: float = s * (0.6 + 0.4 * sin(PI * u))
				_rays(at, 4, r, 0.0, 0.0, c, 1.5)
				_rays(at, 4, r * 0.45, 0.0, PI / 4.0, c, 1.0)
				draw_circle(at, 1.5, c)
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
				var inward := Vector2.from_angle(fx.angle)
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
