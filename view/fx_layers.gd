class_name FxLayers
extends Node2D
## The hand-drawn layers over an attack (the owner: "a small detail that adds to the game"): a move's own, what a blow
## knocks loose from the one it strikes, and the torn air behind a fighter sent flying. content/fx_layers.json says
## which sheet shows when; the sheets are drawn frames in art/fx/layers/ (tools/art/fx/layers/take.py). Here they are
## only placed, mirrored, tinted and timed: a direction is a row of the sheet, no picture is turned. A missing picture
## is not shown. A child of Effects, which hands it the events. View only.

const DIR := "res://art/fx/layers/"
const RULES := "res://content/fx_layers.json"
const ART := Effects.ART
const TODAY := "today"  # choice(): the new picture is not there, Effects' own spray stays
const LIMIT := 12  # layers alive in all, and with three or more fighters alive
const CROWD_LIMIT := 8
const CROWD_TICKS := 8  # with three or more alive nothing a blow knocks loose outlives this
const CROWD_PIECES := 2
const TOO_LOW := 30.0  # degrees a blow may point below a sheet's lowest row: further down (a meteor) Effects' own spray, which has rows for it
const TRAIL_WAIT := 8  # ticks the trail holds back when the blow already shows two layers

var sheets: Dictionary = {}  # name -> sheet, as Effects.sheets
var rules: Dictionary = {}
var back := Node2D.new()  # draws the layers behind all fighters
var _fx: Effects
var _moves: Array[Dictionary] = []  # the moves' own layers, made anew each step from the fighters' state alone: a rollback cannot double one or leave it behind
var _live: Array[Dictionary] = []  # what blows knocked loose, and the pieces of trail (those have `trail`, his number)
var _drawn := false
var _did := PackedStringArray()  # what each fighter did at the end of the last step: a clank ends his move in the step that tells of it
var _trails: Dictionary = {}  # fighter -> {key, wait, flying, last, laid}: his flight, and the pieces he is not far enough past


func _init(fx: Effects) -> void:
	_fx = fx
	sheets = Effects.load_sheets(DIR)
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(RULES))
	rules = data if data is Dictionary else {}
	for m: String in rules.get("moves", {}):
		rules.moves[m] = rules.moves[m].filter(func(r: Dictionary) -> bool: return not r.get("off", false))
	for n: String in rules.get("hits", {}):
		if rules.hits[n].get("off", false):
			sheets.erase(n)
	use_parent_material = true
	back.use_parent_material = true
	back.z_as_relative = false  # over the stage, under every fighter (they start at z 1)
	back.draw.connect(_draw_on.bind(back, true))
	add_child(back)


func _draw() -> void:
	_draw_on(self, false)


func _draw_on(canvas: Node2D, behind: bool) -> void:
	for l: Dictionary in _moves + _live:
		if l.behind != behind or not sheets.has(l.sheet):
			continue
		var s: Dictionary = sheets[l.sheet]
		var k: int = mini(_stage(l), int(s.frames) - 1)
		canvas.draw_set_transform(l.at, 0.0, Vector2(ART * l.flip, ART) * _fx.spark_scale(l))
		canvas.draw_texture_rect_region(s.tex, Rect2(-s.anchor, s.cell), Rect2(s.cell.x * k, s.cell.y * l.row, s.cell.x, s.cell.y),
				Color(l.colour, l.strength[k] if k < l.strength.size() else 1.0))
	canvas.draw_set_transform(Vector2.ZERO)


## The drawing a layer shows: the last whose tick has come. A crowd's shorter life runs through all of them faster.
func _stage(l: Dictionary) -> int:
	var u: int = int(l.age) * int(l.ticks[-1]) / int(l.life) if l.has("life") else int(l.age)
	var k := 0
	while k < l.ticks.size() - 2 and u >= int(l.ticks[k + 1]):
		k += 1
	return k


## Before a step's events: what is loose ages, but not while the one it came from is frozen.
func age(fighters: Array) -> void:
	for l in _live:
		if not _fx._frozen(l.target, fighters) and not (l.has("trail") and _fx.finish_hold > 0):
			l.age += 1
	_live = _live.filter(func(l: Dictionary) -> bool: return l.age < l.life)


## After a step's events: the moves' own layers, the trails, and the limit.
func follow(fighters: Array) -> void:
	_moves.clear()
	_did.resize(fighters.size())
	for i in fighters.size():
		_own(i, fighters[i])
		_did[i] = _fx._doing(fighters[i])
	for i: int in _trails.keys():
		if i >= fighters.size() or not _fly(i, fighters[i]):
			_trails.erase(i)
	while _moves.size() + _live.size() > (CROWD_LIMIT if _crowd() else LIMIT) and not _live.is_empty():
		_live.remove_at(maxi(_live.find_custom(func(l: Dictionary) -> bool: return l.has("trail")), 0))  # the oldest air first
	var any: bool = not (_moves.is_empty() and _live.is_empty())
	if any or _drawn:  # nothing up, nothing redrawn
		queue_redraw()
		back.queue_redraw()
	_drawn = any


func _crowd() -> bool:
	return _fx._alive >= 3


## The layers of what he does now, on its own frames; once the match is won his frame stands still, and they run out by the clock.
func _own(i: int, f: Fighter) -> void:
	var doing := _fx._doing(f)
	if doing == "" or _fx.moving.replaces("%s/%s" % [_fx._kind(i), doing]):
		return
	var now: int = f.state_frame + _fx.over
	for r: Dictionary in rules.get("moves", {}).get("%s/%s" % [_fx._kind(i), doing], []):
		if not sheets.has(r.sheet) or now < int(r.ticks[0]) or now >= int(r.ticks[-1]):
			continue
		var off := Vector2(r.at[0] * f.facing, r.at[1]) * ART
		if r.get("floor", false) and (f.ground < 0 or (_fx.stage != null and not _fx.stage.on_surface(f.ground, f.x + int(off.x) * Fighter.SUB))):
			continue
		_moves.append({sheet = r.sheet, at = Vector2(f.x, f.y) / Fighter.SUB + off, age = now, ticks = r.ticks, row = 0,
			flip = float(-f.facing if r.get("mirror", false) else f.facing), behind = r.get("behind", false), strength = r.get("strength", []),
			colour = Effects.GROUNDS[_fx.ground][1] if r.get("tint", false) and Effects.GROUNDS.has(_fx.ground) else Color.WHITE})


## Whether "fighter/move" has a layer of its own with a picture.
func has_own(move: String) -> bool:
	return rules.get("moves", {}).get(move, []).any(func(r: Dictionary) -> bool: return sheets.has(r.sheet))


## What a blow of size `step` by `move` ("fighter/move", "" for a throw or a pummel) knocks loose from `struck`: a sheet,
## "" for nothing, or TODAY. `final`: it knocks him out.
func choice(struck: String, move: String, step: int, crowd := false, final := false) -> String:
	var pick := ""
	if move == "" or rules.get("blunt", []).has(move):
		pick = rules.get("clap", "")
	else:
		var row: Array = rules.get("struck", {}).get(struck, [])
		if step == 0 or row.is_empty():
			return TODAY
		pick = row[0 if step < 3 else (1 if step == 3 else 2)]
		if crowd and not final:
			pick = rules.get("crowd", {}).get(pick, pick)
		if pick.begins_with("S") and rules.get("pale", []).has(move):
			return TODAY
		if pick == "":
			return "" if row.any(func(n: String) -> bool: return sheets.has(n)) else TODAY
	if Gore.mode == Gore.OFF and rules.get("hits", {}).get(pick, {}).get("blood", false):
		return TODAY
	return pick if sheets.has(pick) else TODAY


## A blow landed, a throw let go or a pummel. True when its new effect is there, or none is meant to be: then Effects leaves its spray out.
func hit(e: Dictionary, at: Vector2, fighters: Array, step: int, final := false) -> bool:
	var t: int = int(e.get("target", -1))
	if t < 0 or t >= fighters.size():
		return false
	var who: int = int(e.get("attacker", -1))
	var by: Fighter = fighters[who] if who >= 0 and who < fighters.size() else null
	var move := ""  # "fighter/move"
	if e.has("move"):
		var names: PackedStringArray = by._moves.names if by != null and by._moves != null else Moves.NAMES
		var id: int = int(e.move)
		move = "%s/%s" % [_fx._kind(who), names[id] if id >= 0 and id < names.size() else ""]
	var own: bool = has_own(move if move != "" or by == null else "%s/%s" % [_fx._kind(who), _fx._doing(by)])
	var pick := choice(_fx._kind(t), move, step, _crowd(), final)
	if own and pick != TODAY and pick != "" and not rules.hits[pick].get("blood", false):
		pick = ""  # the move's own layer speaks: no extra sparks
	if pick != TODAY and pick != "":
		var rows: Array = sheets[pick].angles
		if rows.size() > 1 and up(int(e.get("angle", 0))) < float(rows.min()) - TOO_LOW:
			pick = TODAY
	var shown: bool = pick != TODAY and pick != ""
	if shown:
		loose(pick, at, int(e.get("angle", 0)), t, t)
		_live[-1].finish = _fx.finish_hold > 0
	if _trails.has(t) and _trails[t].flying:
		_trails.erase(t)  # hit again: that flight is over
	if bool(e.get("tumble", false)) and trails() and not rules.trail.get("not", []).has(move):  # "not": moves whose own grains are enough
		_trails[t] = {key = _fx._key, wait = TRAIL_WAIT if own and shown else 0, flying = false, last = Vector2.ZERO, laid = []}
	return pick != TODAY


## A blow on a raised shield: sparks from the metal, away from the attacker. Its event has no knockback: its freeze says how hard.
func shield(e: Dictionary, at: Vector2, fighters: Array) -> void:
	var t: int = int(e.target)
	var who: int = int(e.get("attacker", -1))
	var lag: int = int(e.get("hitlag", 0))
	if _blunt(who, fighters):
		return
	var step: int = 4 if lag >= Effects.HEAVY_LAG else (3 if lag >= Effects.SOLID_LAG else 1)
	var pick := choice(_fx._kind(t) + "/shield", "/", step, _crowd())
	if pick == TODAY:
		pick = choice("shield", "/", step, _crowd())
	if pick != TODAY and pick != "":
		var from_right: bool = maxi(t, who) < fighters.size() and who >= 0 and fighters[who].x > fighters[t].x
		loose(pick, at, 18000 if from_right else 0, t, t)


## Whether fighter i strikes with something that has no edge.
func _blunt(i: int, fighters: Array) -> bool:
	if i < 0 or i >= fighters.size():
		return false
	var doing := _fx._doing(fighters[i])
	if doing == "" and i < _did.size():
		doing = _did[i]
	return rules.get("blunt", []).has("%s/%s" % [_fx._kind(i), doing])


## Two weapons meet: sparks to both sides. False without the picture, or when one of them is no blade.
func clash(at: Vector2, who: int, target: int, fighters: Array) -> bool:
	var pick: String = rules.get("clash", "")
	if not sheets.has(pick) or _blunt(who, fighters) or _blunt(target, fighters):
		return false
	loose(pick, at, 0, target)
	loose(pick, at, 18000, target)
	return true


## A grab, a footstool: the air clapped out. False without the picture.
func clap(at: Vector2) -> bool:
	var pick: String = rules.get("clap", "")
	if not sheets.has(pick):
		return false
	loose(pick, at, 0)
	return true


## Starts sheet `pick` at a world point along a world `angle` (centidegrees). It rests while fighter `target` is frozen;
## on a `victim` it takes the place of the blow before.
func loose(pick: String, at: Vector2, angle: int, target := -1, victim := -1) -> void:
	if victim >= 0:
		_live = _live.filter(func(l: Dictionary) -> bool: return l.get("victim", -1) != victim)
	var r: Dictionary = rules.hits[pick]
	var life: int = int(r.ticks[-1])
	_put(pick, at, angle, r, {target = target, victim = victim, life = mini(life, CROWD_TICKS + 1) if _crowd() else life, behind = false})


## Piece `row` of a ribbon that stays in the air behind all fighters (the Knight's climb).
func piece(pick: String, at: Vector2, row: int, flip: float) -> void:
	if sheets.has(pick):
		var ticks: Array = range(0, int(sheets[pick].frames) * 2 + 1, 2)
		_put(pick, at, 0, {ticks = ticks}, {target = -1, life = ticks[-1], behind = true, row = row, flip = flip})


func _put(pick: String, at: Vector2, angle: int, r: Dictionary, more: Dictionary) -> void:
	var flip: float = -1.0 if angle > 9000 and angle < 27000 else 1.0
	var off: Array = r.get("at", [0, 0])
	var l := {sheet = pick, at = at + Vector2(off[0] * flip, off[1]) * ART, age = 0, ticks = r.ticks, row = row(angle, sheets[pick].angles), flip = flip, strength = r.get("strength", []), colour = Color.WHITE, key = _fx._key}
	l.merge(more, true)
	_live.append(l)


## How many degrees a world `angle` (centidegrees) points up, the left half mirrored: -90 straight down.
static func up(angle: int) -> float:
	return (angle if angle <= 9000 else (18000 - angle if angle <= 27000 else angle - 36000)) / 100.0


## The row of a sheet whose rows point `angles` degrees up from the right, nearest a world `angle` (centidegrees); the left half is the same row mirrored.
static func row(angle: int, angles: Array) -> int:
	var way := up(angle)
	var best := 0
	for k in angles.size():
		if absf(angles[k] - way) < absf(angles[best] - way):
			best = k
	return best


## Whether there is a picture of the trail: then it takes the place of Effects' launch puffs.
func trails() -> bool:
	return rules.has("trail") and rules.trail.sheets.any(func(r: Dictionary) -> bool: return sheets.has(r.sheet))


## His flight goes on: a piece of torn air every so far along his path, shown once he is past it. False when the hard flight is over.
func _fly(i: int, f: Fighter) -> bool:
	if f.hitlag > 0 or _fx.finish_hold > 0:
		return true
	var tr: Dictionary = _trails[i]
	var v: float = float(f.kb_speed) / Fighter.SUB
	if f.state != Fighter.State.TUMBLE or f.stun <= 0 or f.launched != 1 or v < float(rules.trail.sheets[0].from):
		return false
	var body := Vector2(f.x, f.y - Fighter.HEIGHT / 2) / Fighter.SUB
	if not tr.flying or tr.wait > 0:
		tr.wait -= int(tr.flying)
		tr.flying = true
		tr.last = body
		return true
	var every: float = float(rules.trail.every) * ART
	if body.distance_to(tr.last) > every * 6.0:  # a rollback moved him: no line of air across the jump
		tr.last = body
		tr.laid.clear()
	while body.distance_to(tr.last) >= every:
		var way: Vector2 = (body - tr.last).normalized()
		tr.laid.append([tr.last + way * every / 2.0, way])
		tr.last += way * every
	var by_speed: Dictionary = rules.trail.sheets[0]
	for r: Dictionary in rules.trail.sheets:
		if v >= float(r.from):
			by_speed = r
	while not tr.laid.is_empty() and body.distance_to(tr.laid[0][0]) >= float(rules.trail.past) * ART:
		_piece(i, tr, tr.laid.pop_front(), by_speed)
	return true


## One more piece behind fighter i. Those before it are at least as far gone as their place says, so the ribbon narrows however fast he flies.
func _piece(i: int, tr: Dictionary, laid: Array, r: Dictionary) -> void:
	if not sheets.has(r.sheet):
		return
	_put(r.sheet, laid[0], posmod(roundi(-rad_to_deg((laid[1] as Vector2).angle()) * 100.0), 36000), r,
			{target = -1, trail = i, life = int(r.ticks[-1]), behind = true, key = tr.key})
	var places: Array = rules.trail.places
	var mine := _live.filter(func(l: Dictionary) -> bool: return l.get("trail", -1) == i)
	mine.reverse()
	for k in mine.size():
		if k >= (CROWD_PIECES if _crowd() else places.size()):
			mine[k].age = mine[k].life
		else:
			mine[k].age = maxi(mine[k].age, int(mine[k].ticks[mini(int(places[k]), mine[k].ticks.size() - 1)]))
	_live = _live.filter(func(l: Dictionary) -> bool: return l.age < l.life)


## A rollback took these events back: all they started goes, however old.
func withdraw(keys: Array) -> void:
	_live = _live.filter(func(l: Dictionary) -> bool: return l.key == null or not keys.has(l.key))
	for i: int in _trails.keys():
		if _trails[i].key != null and keys.has(_trails[i].key):
			_trails.erase(i)
	queue_redraw()
	back.queue_redraw()


func clear() -> void:
	_moves.clear()
	_live.clear()
	_trails.clear()
	_did.clear()
	queue_redraw()
	back.queue_redraw()
