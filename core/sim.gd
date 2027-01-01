class_name Sim
extends RefCounted
## The whole game simulation (PLAN §12.2). Fixed 60 Hz: step() takes one packed input per player and
## advances exactly one frame. Inputs are the only outside influence, so seed + inputs = an exact replay,
## and save_state()/load_state() are all rollback netcode needs (§8.3). Rendering only reads this.

const MASK := 0xFFFFFFFF
const FNV_OFFSET := 2166136261
const FNV_PRIME := 16777619
const HEADER := 8  # frame, rng state, fighter count, then STATE
const STATE: Array[StringName] = [&"start_left", &"finish_hold", &"finish_left", &"finish_target", &"finish_frame"]
const SWEEP_MAX := 32768  # a hitbox sweeps only this far on each axis (128 px), so a teleport draws no line
const SWEEP_LINE := 10240  # a stretched one 40 px: a blade that goes from his front to his back strikes twice, not through him
# The match's presentation state (VFX_KO_SPEC_v2 §4.1, §5). Frames; "ours" where Ultimate gives no number.
const BOUNCES := 8        # a thrown bomb's bounces stand in Fighter.shot_mask from this bit (_roll_bomb)
const BALL_BITS := 6      # a shot's balls (Moves.Move.balls): Fighter.hook_x counts those thrown, hook_y keeps in so many bits each the frame of its way it burst on
const BALL_BURST := 9     # frames a burst is there to be seen
const BOMB_FALL := 1280   # the fastest it falls, 5 px a frame,
const BOMB_REST := 130    # and a bounce slower than this is its last
const PET_HEAD := 34 * Fighter.SUB  # the monkey over the feet of the one it rides,
const PET_HAND := 24 * Fighter.SUB  # and of the one it comes home to,
const PET_NEAR := 10 * Fighter.SUB  # there once it is this near
const PET_FALL := 1100
const POINT_LIFT := 3 * Fighter.SUB  # one on a javelin's point (_on_the_point): so far off the floor,
const POINT_PAST := 6 * Fighter.SUB  # and the point so far past him
const SPIKES := 5  # the down tilt, whose caltrops they are (Moves.NAMES)
const SPIKE_FALL := 5 * Fighter.SUB
const SPIKE_REACH := 18 * Fighter.SUB  # four of them over 24 px, and half a foot
const TREADS: Array[int] = [Fighter.State.IDLE, Fighter.State.WALK, Fighter.State.DASH, Fighter.State.RUN, Fighter.State.CROUCH, Fighter.State.TURN,
	Fighter.State.TURN_DASH, Fighter.State.RUN_TURN, Fighter.State.SKID, Fighter.State.TEETER, Fighter.State.LANDING]  # feet down on the floor
const BURN_EVERY := 10  # one who burns takes BURN_HIT, thousandths of a %, this often
const BURN_HIT := 1500
const LIT_MORE := 25  # % more damage of the blow that lights him
const START_COUNT := 220   # a real match's countdown (decision 45): 3, 2, 1 at 60 frames each, then GO for GO_FRAMES
const GO_FRAMES := 40      # inputs are locked while start_left is above this
const FINISH_FREEZE := 20  # the finishing blow (decision 26): the whole sim holds this long (ours),
const FINISH_TAIL := 8     # its look lasts the hold, the hit's own freeze and this (ours),
const FINISH_GAP := 240    # and there is at most one in this many frames (ours)
const KO_CREDIT := 10800   # a KO is his last hitter's for this long after the hit: Ultimate's ~3 minutes (decision 34)
const CHECK_MAX := 180     # the kill check steps the victim alone at most this far
const MEMO_MAX := 256      # verdicts the kill check remembers
enum Line { LEFT, RIGHT, TOP, BOTTOM }  # a "ko" event's `line`: the blast line he crossed ("hp": a stamina match's HP ran out)
const TIME_DEFAULT := 10800       # a Time match with no time picked lasts this long (3 minutes)
const SUDDEN_PERCENT := 300000    # a decider (rules.sudden): everybody starts at 300 %
const SUDDEN_SHRINK_FROM := 1200  # a decider: from this frame every blast line comes in 1 px each SUDDEN_SHRINK_EVERY frames,
const SUDDEN_SHRINK_EVERY := 3  # so the side and top lines, farther out since the bigger maps, arrive about as soon as before (the bottom one 60 frames later)
const SUDDEN_SIDE := 20 * Fighter.SUB    # until the side lines are this far outside the main platform's ends,
const SUDDEN_TOP := 40 * Fighter.SUB     # the top line is at this y,
const SUDDEN_BOTTOM := 30 * Fighter.SUB  # and the bottom line this far under the main platform's underside
# What a step leaves on a fighter beside FIELDS: the kill check puts these back too, so it changes nothing at all.
const SCRATCH: Array[StringName] = [&"_set_vy", &"_x0", &"_y0", &"_f0", &"_move0", &"_facing0", &"_ground0", &"_stunned", &"_landed_now",
	&"_froze", &"_bounce", &"_stool", &"_stooled", &"_teched", &"_wall", &"_off_stage", &"_wall_jumped", &"_input", &"_sx", &"_sy"]

var frame: int = 0
# Saved with the frame (STATE). The view reads these every frame; nothing rides on an event (a rollback re-makes those).
var start_left := 0      # the countdown's frames left, 0 = none (tests, training, the title duel). A real match sets
						 # START_COUNT before its first step: 3 above 160, 2 above 100, 1 above GO_FRAMES, then GO
var finish_hold := 0     # frames left of the finishing blow's hold: step() moves nothing but the frame
var finish_left := 0     # frames left of the finishing blow's look (close-up, dim): the hold, the freeze, the tail
var finish_target := -1  # whom the last finishing blow hit: his position, kb_angle and kb_from say the rest
var finish_frame := -1   # the frame of that hit, -1 = none yet
var rng: Rng
var stage: Stage
var fighters: Array[Fighter] = []
# Settings, not state: like the stage, they are not saved. The panel may change the tuning between steps.
var tuning: Tuning
var moves: Moves
var start_lives := 2  # start state: each fighter's lives at the start (the results' falls, attack audit #53)
var time_frames := 0  # start state: the match's time limit as a value of `frame` (the countdown is in it); 0 = none
var fighter_names := PackedStringArray()  # start state, like the seed: who each player is ("" = the sim's own moves and tuning); in a LINEUP match the first of his line: who()
var lines: Array[PackedStringArray] = []  # start state: a LINEUP match's lines (MatchRules.lines), one per player; else empty. Who is in the fight follows from his lives: place()
var _kits: Dictionary = {}  # fighter -> what he brings (_kit): of everybody in the match, whole lines, so a change reads no file
var _fits: Dictionary = {}  # LINEUP: fighter -> his tuning, as apply_tuning() gives it
var _worn := PackedStringArray()  # LINEUP: whom _dress() has last made of each player. Not state: load_state() sets it anew
var rules: MatchRules  # start state: the match's rules (core/match_rules.gd), the sim's own copy; never null, a new one = the game without rules
var score := PackedInt32Array()  # a Time match's score per fighter: +1 a KO of his, -1 a fall. Saved and hashed in a Time match only
var _overrides: Array[Dictionary] = []  # per fighter: his tuning values that differ from `tuning` (content/fighters)
var events: Array[Dictionary] = []  # this step's events, for the view only: nothing in core/ reads them back
var _clanked: Array[int] = []  # this step: bit t of _clanked[a] when a and t clanked (they can't hit each other)
var _catches: Array[int] = []  # this step: whom each fighter's grab, or a special like one, catches (Sim._find_grabs); no blow of his hits that one
var _clank_lag: Array[int] = []  # this step: each fighter's clank freeze, kept over a bystander's hitlag (audit #47)
var _rebound: Array[int] = []  # this step: a clank loser's rebound frames, applied after the hits
var _hit_now: Array[int] = []  # this step: who took a hit or a throw, for the kill check
var _memo: Dictionary = {}  # the kill check's verdicts by the victim's whole state: a rollback's re-step costs nothing
var _probe_state := PackedInt64Array()  # the kill check's copy of the victim, then its input and his number
var _steps := 0  # this step: fighter steps the kill check ran, for the tests' cap


## No tuning = the defaults in code, never the file (MVP §3.4). No moves, or moves with errors = no moves:
## Attack and Smash do nothing.
## `names`: one fighter per player (content/fighters/<name>.json): his own moves file and tuning overrides.
## Without names every player uses `moves` and `tuning`. `stage_id`: the stage's layout (core/stage.gd).
func _init(player_count: int = 4, seed_value: int = 1, lives: int = 2, tuning: Tuning = null, moves: Moves = null,
		names := PackedStringArray(), stage_id := "", time_limit := 0, rules: MatchRules = null) -> void:
	assert(player_count >= 1 and player_count <= MatchRules.SEATS)
	var r: MatchRules = MatchRules.from_dict(rules.to_dict()) if rules != null else MatchRules.new()  # a copy, clamped: the menus' own may change
	self.rules = r
	if r.sudden:  # a decider is one life each and no clock, whatever the match was; after a LINEUP `names` must be who() of it, not its fighter_names
		r.mode = MatchRules.Mode.STOCK
		r.time = 0
		time_limit = 0
		lives = 1
	elif r.lives > 0:
		lives = r.lives
	if r.mode == MatchRules.Mode.LINEUP and (names.is_empty() or player_count > MatchRules.LINE_MOST):
		r.mode = MatchRules.Mode.STOCK  # nobody has a name: no line to make; or too many players for it
	if r.mode == MatchRules.Mode.LINEUP:
		r.teams.clear()
		lines = r.lines.duplicate()
		if lines.size() != player_count:
			if not lines.is_empty():  # none at all: the fight behind an online lobby, where nobody has picked yet
				push_error("A line-up match for %d players has %d good lines: each plays his first fighter" % [player_count, lines.size()])
			lines.clear()
			for who in names:
				var one := PackedStringArray()
				one.resize(r.line_size)
				one.fill(who)
				lines.append(one)
		names = PackedStringArray(lines.map(func(l: PackedStringArray) -> String: return l[0]))
		lives = r.line_size
		_worn = names.duplicate()
	if r.mode == MatchRules.Mode.TIME and r.time == 0:
		r.time = TIME_DEFAULT
	time_frames = r.time + START_COUNT - GO_FRAMES if r.time > 0 else time_limit  # the clock starts on GO, as view/match_clock.gd's does
	r.start.resize(player_count)  # one per fighter: a short list's rest is 0
	if not r.teams.is_empty():
		r.teams.resize(player_count)
		if not (0 in r.teams and 1 in r.teams):  # everybody on one team: nobody to fight, so a free for all
			r.teams.clear()
	score.resize(player_count)
	assert(names.is_empty() or names.size() == player_count)
	self.tuning = tuning if tuning != null else Tuning.new()
	self.moves = moves if moves != null else Moves.new()
	fighter_names = names
	rng = Rng.new(seed_value)
	stage = Stage.new(stage_id, r.platforms)
	stage.set("hazards", r.hazards)  # a stage that has them (the moving platform) holds still without
	if player_count == 3:  # 150, 240, 330 px: evenly spread, as 4 players' 150, 210, 270, 330 are
		stage.spawns_px[2] = Vector2i(240, stage.floor_y / Fighter.SUB)
		if stage.platforms.is_empty() or not Stage.RESPAWN_X.has(stage_id):  # a stage with its own row: its third seat is clear of the platforms already
			stage.respawns_px[2] = Vector2i(240, 76)
	elif player_count > 4:
		stage.crowd(player_count)
	for i in player_count:
		var f := Fighter.new()
		f._moves = self.moves
		f._arena = stage
		fighters.append(f)
		_overrides.append({})
		if not names.is_empty():
			_wear(i, names[i])
	for l in lines:
		for who in l:
			_kit(who)
	apply_tuning()  # gives each fighter his _t, before spawn(), which reads it
	for i in player_count:
		var f: Fighter = fighters[i]
		f.lives = lives
		start_lives = lives
		f.spawn(stage.spawns_px[i].x, stage.spawns_px[i].y)
		f.facing = 1 if f.x < (stage.deck_left() + stage.floor_right) / 2 else -1  # toward the middle: the start is its own mirror
		f.percent = _start_damage(i)
		if r.sudden and not r.seats.is_empty() and not i in r.seats:  # not in the decider: out from the start, off the stage
			f.ko(stage.respawns_px[i])
			f.out_frame = 0


## What fighter `who` brings: his moves, his tuning's overrides and his bodies, read once: two players with one fighter share them.
func _kit(who: String) -> Dictionary:
	if not _kits.has(who):
		var def: Dictionary = fighter_def(who)
		if def.is_empty():
			push_error("Unknown fighter \"%s\": he uses the default moves" % who)
			_kits[who] = {"moves": moves, "tuning": {}, "body": null, "taunt": null}
		else:
			_kits[who] = {"moves": _read[def.moves] if _read.has(def.moves) else Moves.from_file(MOVES_DIR + def.moves + ".json"),
				"tuning": def.tuning, "body": Boxes.of(who), "taunt": Boxes.of_taunt(who)}
	return _kits[who]


func _wear(i: int, who: String) -> void:
	var kit: Dictionary = _kit(who)
	var f: Fighter = fighters[i]
	f._moves = kit.moves
	f._body = kit.body
	f._taunt_body = kit.taunt
	_overrides[i] = kit.tuning


## LINEUP: which of his line player i has in the fight, from 0, with `left` lives (not given: as many as he has); the last one once he has none.
func place(i: int, left := -1) -> int:
	return clampi(start_lives - (left if left >= 0 else fighters[i].lives), 0, lines[i].size() - 1)


## Who player i is now, in any match: in a LINEUP match the one of his line who fights. "" = the sim's own moves.
func who(i: int) -> String:
	if not lines.is_empty():
		return lines[i][place(i)]
	return fighter_names[i] if i < fighter_names.size() else ""


## LINEUP: makes player i the one whose turn it is with `left` lives. His state is not touched: a KO spawns him after it,
## a load has it already.
func _dress(i: int, left: int) -> void:
	var next: String = lines[i][place(i, left)]
	if _worn[i] == next:
		return
	_worn[i] = next
	_wear(i, next)
	fighters[i]._t = _fits[next]
	fighters[i]._hurt_for = []  # its key does not say whose body it was
	_memo.clear()  # nor do the kill check's verdicts


## Fighter i's damage at the start and after each fall: his handicap (rules.start), 300 % in a decider, none in a
## stamina match (its HP is the damage).
func _start_damage(i: int) -> int:
	if rules.sudden:
		return SUDDEN_PERCENT
	return 0 if rules.mode == MatchRules.Mode.STAMINA else rules.start[i] * 1000


## Copies the blast lines into the stage (the tuning has px, the stage keeps sub-pixels) and gives each fighter his
## tuning: `tuning` itself, or a copy with his overrides on top. Call after changing one. The tuning's side lines are
## for the usual main platform; a longer one (the causeway) moves them out as far as its ends go (MVP §1.3).
func apply_tuning() -> void:
	_memo.clear()  # the verdicts were for the old numbers
	_shrink_blast()
	if not lines.is_empty():
		for who: String in _kits:
			_fits[who] = _fit(_kits[who].tuning, who)
		for i in fighters.size():
			fighters[i]._t = _fits[_worn[i]]
		return
	for i in fighters.size():
		fighters[i]._t = _fit(_overrides[i], who(i))


## The tuning of fighter `who` with `over` on top of everybody's.
func _fit(over: Dictionary, who: String) -> Tuning:
	if over.is_empty() and rules.launch == 100:
		return tuning  # shared, so a change to `tuning` reaches him at once
	var t := Tuning.new()
	for key: StringName in Tuning.KEYS:
		t.set(key, tuning.get(key))
	for key: String in over:
		var v: Variant = over[key]
		if not Tuning._whole(v):  # int() would quietly cut 1.5 to 1, or read "abc" as 0
			t.errors.append("\"%s\" must be a whole number (it is %s)." % [key, str(v)])
			continue
		t.set_value(StringName(key), int(v))
	if not t.errors.is_empty():
		push_error("Fighter %s's tuning: %s" % [who, "; ".join(t.errors)])
	t.launch_rate = t.launch_rate * rules.launch / 100  # the rules' launch rate, on his own copy: the shared tuning stays as it is
	if rules.sudden or rules.mode == MatchRules.Mode.STAMINA:
		t.aura_from = 0  # a decider starts at 300 %, and in stamina the damage is his HP: no aura
	return t


## The stage's blast lines: the tuning's, and in a decider (rules.sudden) each one moved in by 1 px for every
## SUDDEN_SHRINK_EVERY frames since SUDDEN_SHRINK_FROM, down to a small box round the main platform. From the frame
## alone, so there is nothing to save: step() and load_state() call it.
func _shrink_blast() -> void:
	var by: int = maxi(frame - SUDDEN_SHRINK_FROM, 0) / SUDDEN_SHRINK_EVERY * Fighter.SUB if rules.sudden else 0
	var left: int = tuning.blast_left * Fighter.SUB + stage.deck_left() - Stage.FLOOR_LEFT
	var right: int = tuning.blast_right * Fighter.SUB + stage.floor_right - Stage.FLOOR_RIGHT
	var top: int = tuning.blast_top * Fighter.SUB
	var bottom: int = tuning.blast_bottom * Fighter.SUB
	if by > 0:
		left = maxi(left, mini(left + by, stage.deck_left() - SUDDEN_SIDE))  # never out again: lines a tuning set tighter stay
		right = mini(right, maxi(right - by, stage.floor_right + SUDDEN_SIDE))
		top = maxi(top, mini(top + by, SUDDEN_TOP))
		bottom = mini(bottom, maxi(bottom - by, stage.floor_bottom + SUDDEN_BOTTOM))
	if left != stage.blast_left or right != stage.blast_right or top != stage.blast_top or bottom != stage.blast_bottom:
		_memo.clear()  # the kill check's verdicts were for the old lines; a rollback moves them back out, too
	stage.blast_left = left
	stage.blast_right = right
	stage.blast_top = top
	stage.blast_bottom = bottom


const FIGHTERS_DIR := "res://content/fighters/"
const MOVES_DIR := "res://content/moves/"


static var _list := PackedStringArray()  # fighter_list(), read from the files once: the lobby asks with every message
static var _read := {}  # moves file name -> Moves, read before the fight by read_ahead(); a sim never writes to one


## Reads fighter `who`'s moves and boxes before his fight, so its start does not stop for them. False: they were read.
static func read_ahead(who: String) -> bool:
	var def: Dictionary = fighter_def(who)
	if def.is_empty() or _read.has(def.moves):
		return false
	_read[def.moves] = Moves.from_file(MOVES_DIR + def.moves + ".json")
	Boxes.of(who)
	Boxes.of_taunt(who)
	return true


## The fighters there are to pick, by file name, sorted: ["gladiator", "ronin"]. A file marked "draft": true is left
## out (a fighter whose drawings are not in yet: the Knight); fighter_def() still reads him, so a sim can name him.
static func fighter_list() -> PackedStringArray:
	if not _list.is_empty():
		return _list.duplicate()  # a packed array is handed on as itself
	var out := PackedStringArray()
	for file in DirAccess.get_files_at(FIGHTERS_DIR):
		if file.ends_with(".json") and not '"draft": true' in FileAccess.get_file_as_string(FIGHTERS_DIR + file):
			out.append(file.get_basename())
	out.sort()
	_list = out
	return out.duplicate()


## content/fighters/<name>.json as {"moves": String, "tuning": Dictionary}, or {} if it is missing or wrong.
static func fighter_def(fighter: String) -> Dictionary:
	if not fighter.is_valid_filename() or not FileAccess.file_exists(FIGHTERS_DIR + fighter + ".json"):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIGHTERS_DIR + fighter + ".json"))
	if not (data is Dictionary and data.get("moves") is String and data.get("tuning", {}) is Dictionary):
		return {}
	return {"moves": data.moves, "tuning": data.get("tuning", {})}


## The stage's moving platform (Stage.MOVING) goes to its place at frame `at`.
func _place_platforms(at: int) -> void:
	var was: Array[Vector3i] = stage.platforms.duplicate()
	stage.at_frame(at)
	if stage.platforms != was:
		_memo.clear()  # the kill check's verdicts were for the platform's old place


## A step's first act: the moving platform goes on and carries whoever stands on it by its step. Both come from the
## frame number alone: nothing is saved. It never pushes, lifts or drops anybody.
func _move_platforms() -> void:
	var k: int = Stage.MOVING.get(stage.id, -1)
	if k < 0:
		return
	_place_platforms(frame)
	var d: int = stage.moving_left(frame) - stage.moving_left(frame - 1) if frame > 0 else 0
	for f in fighters:
		if f.ground == k + 1:
			f.x += d


## One frame, in the order of MVP §5.
func _t_step(inputs: PackedInt32Array) -> void:
	assert(inputs.size() == fighters.size())
	_move_platforms()
	events = []
	_hit_now.clear()
	_steps = 0
	if rules.sudden:
		_shrink_blast()
	if finish_left > 0:
		finish_left -= 1
	if winner() != -1:  # the match is over: only the frame counts on (§5 step 1), and a finish's look ends with it
		finish_left = 0
		finish_hold = 0
		frame += 1
		return
	if finish_hold > 0:  # the finishing blow: nothing steps, so no SDI, no DI read, and a press in it is fresh after it
		finish_hold -= 1
		frame += 1
		return
	var locked: bool = start_left > GO_FRAMES  # the countdown: nobody acts before GO
	start_left = maxi(start_left - 1, 0)
	var held_to_break: Array[bool] = []  # a shield that holding emptied this step: hits break shields only below
	var before := PackedInt32Array()  # each fighter's state before the step, for the "land" events
	for f in fighters:
		before.append(f.state)
	var had: Array[bool] = []  # who had a push body on the ground as the step began
	for i in fighters.size():
		fighters[i]._stool = _stool_target(i)
		had.append(fighters[i].pushes())
	for i in fighters.size():
		var was: bool = fighters[i].state == Fighter.State.SHIELD_BREAK
		var real: int = fighters[i].prev_input  # in the count, the real input of the frame before
		var kept: int = fighters[i].buffer
		var near: bool = locked and start_left < GO_FRAMES + tuning.buffer  # the count's last `buffer` frames
		if near:
			fighters[i].buffer = Fighter.BUFFER_EMPTY  # what waits for GO must not act in the count
		fighters[i].step(InputFrame.NEUTRAL if locked else inputs[i], stage)
		if near:
			fighters[i].count_in(inputs[i], real, kept)
		if locked:
			_count_in(fighters[i], inputs[i])
		held_to_break.append(not was and fighters[i].state == Fighter.State.SHIELD_BREAK)
	_stop_short()
	_meet()
	_drag_along()
	_push_in_air()
	_push_on_ground(had)
	_step_shots()
	_step_spikes()
	Horns.step(self)
	_step_wet()
	for f in fighters:
		if f.state == Fighter.State.TEETER and f.ground >= 0 and f.x != stage.surface_end(f.ground, f.facing):
			f._enter(Fighter.State.IDLE)  # pushed in from the edge; after both pushes, so one that puts him back does not restart it
	for i in fighters.size():
		var f: Fighter = fighters[i]
		if f._bounce >= 0:
			events.append({"type": "bounce", "player": i, "x": f.x, "y": f.y, "surface": f._bounce})
		if f.state == Fighter.State.EDGE_SLIP and f.state_frame == 0 and f.hitlag == 0:  # once, not each frozen frame (#48)
			events.append({"type": "edge_slip", "player": i, "x": f.x, "y": f.y, "facing": f.facing})
		if f._stooled >= 0:
			_footstool(i, f._stooled)
		if f._teched >= 0:  # kind: 0 the floor, 1 a wall, 2 under the stage
			events.append({"type": "tech", "player": i, "kind": f._teched, "x": f.x, "y": f.y})
		if f._wall_jumped != 0:  # side: the face of the main platform he left, -1 its left, 1 its right
			events.append({"type": "walljump", "player": i, "side": f._wall_jumped, "x": f.x, "y": f.y})
		if f._moves.sun >= 0 and f.sleeve_blow >= Fighter.SUN_FULL and f._sun0 < Fighter.SUN_FULL:
			events.append({"type": "sun_full", "player": i, "x": f.x, "y": f.y})
		if f._moves.sun >= 0 and f.sleeve_blow == 0 and f._sun0 < 0:
			events.append({"type": "sun_end", "player": i, "x": f.x, "y": f.y})
		if f.state == Fighter.State.SPECIAL and f.state_frame == 0 and f.hitlag == 0 and f._now().pull != Moves.NONE:
			events.append({"type": "chain", "player": i, "x": f.hook_x, "y": f.hook_y, "foe": -1})
		if held_to_break[i]:
			var c: Vector3i = f.shield_circle()
			events.append({"type": "shield_break", "target": i, "x": c.x, "y": c.y})
	for f in fighters:
		_set_down(f)
	_resolve_ledges()
	var catches: Array[int] = _find_grabs()  # before the hits: a hit on the grabber this frame beats his grab
	_resolve_clanks()
	_catches = catches
	_resolve_hits(_find_hits())
	_apply_rebounds()
	_resolve_grabs(catches)
	_hit_birds()
	var were := PackedStringArray()  # LINEUP: who did all this: after a knock-out below the next one is there already
	if not lines.is_empty():
		for i in fighters.size():
			were.append(who(i))
	for i in fighters.size():
		var f: Fighter = fighters[i]
		var past: bool = stage.outside_blast_zone(f)
		var spent: bool = rules.mode == MatchRules.Mode.STAMINA and f.percent >= rules.hp * 1000  # no HP left: he falls where he stands
		if f.state != Fighter.State.OUT and f.state != Fighter.State.RESPAWN and (past or spent):
			var line: Variant = "hp"
			if past:
				line = Line.LEFT if f.x < stage.blast_left else (Line.RIGHT if f.x > stage.blast_right
					else (Line.BOTTOM if f.y > stage.blast_bottom else Line.TOP))
			var by: int = f.hit_by - 1 if f.hit_by > 0 and frame - f.hit_frame <= KO_CREDIT else -1
			if rules.mode == MatchRules.Mode.TIME:  # nobody loses a life: the fall and the KO are counted
				f.lives += 1
				score[i] -= 1
				if by >= 0:
					score[by] += 1
			# dx, dy: how he moved this step, screen y. attacker: his last hitter, if recent.
			# net/rollback.gd's event key reads player first: one per victim
			events.append({"type": "ko", "player": i, "target": i, "x": f.x, "y": f.y, "lives": f.lives - 1, "line": line,
				"dx": f.x - f._x0, "dy": f.y - f._y0, "attacker": by})
			if not lines.is_empty():
				events[-1].who = were[i]  # who fell
				_dress(i, f.lives - 1)  # before spawn(), which reads his tuning
				f.parry_lock = 0  # all that spawn() leaves of the one before him, but for the stick and the buttons
				f.grab_kind = 0
			f.ko(stage.respawns_px[i])  # lose a Life; Gold comes later (PLAN §3.1)
			f.percent = _start_damage(i)
			f.facing = 1 if f.x < (stage.deck_left() + stage.floor_right) / 2 else -1  # toward the middle, as at the start
			if f.lives <= 0:
				f.out_frame = frame
	for i in fighters.size():  # view-only: the landing dust, keyed like any event so a rollback can take it back
		var f: Fighter = fighters[i]
		var tech: bool = f._teched == 0  # he met the floor too
		if tech or f.state != before[i] and f.state in [Fighter.State.LANDING, Fighter.State.KNOCKDOWN, Fighter.State.BREAK_DOWN] \
				and before[i] != Fighter.State.DOWN_DAMAGE:  # a jab lock ends lying: he never left the floor
			events.append({"type": "land", "player": i, "x": f.x, "y": f.y, "state": f.state})
		if not lines.is_empty() and f.state == Fighter.State.RESPAWN and f.state_frame == Fighter.RESPAWN_GONE:  # he comes into view
			events.append({"type": "next", "player": i, "at": place(i), "x": f.x, "y": f.y})
	if not lines.is_empty():
		for e in events:
			e.names = were  # by player: an event's `move` is a number of that fighter's moves, not of the next one's
	_judge()
	frame += 1


const MEET_UP := 26  # px above his feet: a foe higher up is over the cut


## A dash with a "meet" that comes upon a foe, ahead of him and at his height, cuts there and then: he goes to the frame of the cut.
func _meet() -> void:
	for a in fighters.size():
		var f: Fighter = fighters[a]
		if f.state != Fighter.State.SPECIAL or f.hitlag > 0 or f._now().meet == Moves.NONE or not f._within(f._now().meet):
			continue
		for t in fighters.size():
			var g: Fighter = fighters[t]
			var ahead: int = (g.x - f.x) * f.facing
			if (t != a and not _mates(a, t) and g.state != Fighter.State.OUT and g.state != Fighter.State.RESPAWN and not g.intangible()
					and ahead >= 0 and ahead <= f._now().meet_reach * Fighter.SUB and f.y - g.y <= MEET_UP * Fighter.SUB and g.y - f.y < Fighter.HEIGHT):
				f.state_frame = f._now().meet_go - 1  # his next step makes it the frame itself
				break


const DRAG_REACH := Vector2i(40, 48)  # px: he loses whom he is farther from
const PULL_REACH := Vector2i(60, 84)  # px: a hard pull's (Moves.Move.drag_pull); across, only on one who does not steer
const DRAG_AT := Vector2i(8, 6)  # px beside him and above his feet: where the struck one is drawn to
const DRAG_WAY := 170  # sub-pixels a frame: a full stick takes him out of it, after three blows or so
const DRAG_OUT := 16  # px past the floor's end: from here he takes nobody farther out


## A whirl (Moves.Move.whirl_to), or a move on its "drag" frames, carries along whom it has struck while the blow's hitstun lasts: he goes where the whirl
## goes, drawn to it if he does not steer, along it and out at its side if he does. All of it from saved state.
func _drag_along() -> void:
	for a in fighters.size():
		var f: Fighter = fighters[a]
		var out_left: bool = f.x < stage.deck_left() - DRAG_OUT * Fighter.SUB and (f.x <= f._x0 or not Stage.OPEN_LEFT.has(stage.id))  # on a floor that runs on, back inward he takes them
		var out_right: bool = f.x > stage.floor_right + DRAG_OUT * Fighter.SUB
		var loose: bool = f.whirling() and not f._now().whirl_stick
		if not loose:  # a dash on its "drag" frames keeps whom he has back to the stage and straight up; carried farther out, a foe of 40 % was lost
			out_left = f.x < stage.deck_left() - DRAG_OUT * Fighter.SUB and f.x < f._x0
			out_right = out_right and f.x > f._x0
		if f.hitlag > 0 or not (f.whirling() or f.state == Fighter.State.SPECIAL and f._within(f._now().drag)):
			continue
		var pull: int = 0 if loose else f._now().drag_pull
		if out_left or out_right or (pull > 0 and f.y > stage.floor_y):
			for g in fighters:
				if pull > 0 and g.state == Fighter.State.HITSTUN and g.kb_from == a + 1 and (g.y > stage.floor_y or g.x < stage.floor_left or g.x > stage.floor_right):
					g.stun = 0  # let go beside the stage he can act at once: stunned on he fell too deep to come back
			continue
		for g in fighters:
			var far: Vector2i = DRAG_REACH if pull == 0 else Vector2i(PULL_REACH.x if g._left_x() == 0 else DRAG_REACH.x, PULL_REACH.y)
			if (g.state != Fighter.State.HITSTUN or g.kb_from != a + 1 or g.hitlag > 0 or (g.ground >= 0 and pull == 0)
					or absi(g.x - f.x) > far.x * Fighter.SUB or absi(g.y - f.y) > far.y * Fighter.SUB):
				continue
			var px: int = g.x
			var py: int = g.y
			var ahead: int = 0 if loose else f._now().drag_ahead
			var side: int = signi(g.x - f.x) if ahead == 0 and g.x != f.x else f.facing
			g.kb_speed = 0
			g.vx = 0
			g.vy = 0
			g.x += f.x - f._x0 + (g._left_x() * DRAG_WAY / 127 if g._left_x() != 0 else (f.x + side * (ahead if ahead > 0 else DRAG_AT.x) * Fighter.SUB - g.x) / (4 if pull == 0 else pull))
			if pull > 0:
				g.ground = -1
				g.kb_angle = 0  # Fighter.drawn(): bent over the blade
				g.y += f.y - f._y0
			g.y += (f.y - DRAG_AT.y * Fighter.SUB - g.y) / (4 if pull == 0 else pull)
			if stage.platforms.any(func(p: Vector3i) -> bool: return py <= p.z and g.y > p.z and g.x >= p.x and g.x <= p.y):
				g.y = py  # not down through a thin platform
			if pull > 0 and py <= stage.floor_y and g.x >= stage.floor_left and g.x <= stage.floor_right:
				g.y = mini(g.y, stage.floor_y)  # a hair under it he would be pushed out at the stage's side
			g._push_out_of_main_platform(stage, px, py, false)


## A move with a `stop`: this step takes him no nearer than that to a fighter before him, struck or not (one just struck has no push
## body, and he would step into him). One who was nearer already stays where he is. Back, off a shield, he goes freely.
func _stop_short() -> void:
	if not fighters.any(func(f: Fighter) -> bool: return f._moves.has_stop):
		return
	var to := PackedInt32Array()  # read from all before anyone is set back: player numbers decide nothing
	for f in fighters:
		var x: int = f.x
		if f.state == Fighter.State.ATTACK and f._moves.get_move(f.move).stop > 0 and (f.x - f._x0) * f.facing > 0:
			for g in fighters:
				if g != f and g.state != Fighter.State.OUT and g.state != Fighter.State.RESPAWN and absi(g.y - f.y) < Fighter.HEIGHT and (g.x - f._x0) * f.facing > 0:
					x = f.facing * maxi(f._x0 * f.facing, mini(x * f.facing, g.x * f.facing - f._moves.get_move(f.move).stop * Fighter.SUB))
		to.append(x)
	for i in fighters.size():
		fighters[i].x = to[i]


const PUSH_CLOSE := 4 * Fighter.SUB  # on a move's `close_in` frames
const PUSH_PASSES := 8  # four fighters in a chain against an edge
const WALL_WEIGHT := 4  # his comrades push with him
const PUSH_AIR_BY_GROUND := 321  # 0.6 u a frame: an airborne fighter over a grounded one ...
const PUSH_GROUND_BY_AIR := 80   # ... 0.15 u: and the grounded one
const PUSH_AIR_BY_AIR := 214     # 0.4 u: each of two airborne ones


## MVP §5 step 2b. Two push bodies on one surface that did not overlap when the step began do not when it ends: what
## the step's moves made is taken back, each fighter moved by the other's share of the two push weights, and one held
## at an edge not at all. An overlap that was there already (a landing on top, a roll that ended inside) closes by
## push_speed a frame. All pairs are read before anyone moves, so player numbers decide nothing but a full tie.
func _push_on_ground(had: Array[bool]) -> void:
	if tuning.push_speed <= 0:
		return
	var n: int = fighters.size()
	var met := false  # most steps nobody touches: out before anything is built
	for i in n:
		for j in range(i + 1, n):
			var a: Fighter = fighters[i]
			var b: Fighter = fighters[j]
			var d: int = b.x - a.x
			var sd: int = 1 if d >= 0 else -1
			met = met or absi(d) < _push_room(a, b, sd) or (b._x0 - a._x0) * sd < 0
	if not met:
		return
	var solid: Array[bool] = []
	var blocked: Array[int] = []  # the way an edge holds him this step, or 0
	for f in fighters:
		solid.append(f.pushes())
		blocked.append(0)
	var side: Array[int] = []  # per pair i < j: 1 when j is on i's right
	var keep: Array[int] = []  # per pair: the overlap it may still have after this step
	for i in n:
		for j in range(i + 1, n):
			var a: Fighter = fighters[i]
			var b: Fighter = fighters[j]
			var sd: int = _push_side(a, b, b._x0 - a._x0, b.x - a.x)
			if b._x0 == a._x0 and b.x == a.x and a.facing == b.facing and had[i] != had[j]:
				sd = -a.facing if had[j] else b.facing  # he who rolled onto a cornered fighter's spot goes the way he now faces: inside
			var was: int = b._x0 - a._x0 if had[i] and had[j] else b.x - a.x  # a new body's overlap counts as old
			side.append(sd)
			keep.append(maxi(_push_room(a, b, sd) - was * sd - tuning.push_speed, 0))
	for pass_n in PUSH_PASSES:
		var move: Array[int] = []
		move.resize(n)
		var held: Array[int] = blocked.duplicate()  # as this pass began: no pair sees what an earlier one decided
		var k := -1
		var any := false
		for i in n:
			for j in range(i + 1, n):
				k += 1
				var a: Fighter = fighters[i]
				var b: Fighter = fighters[j]
				var sd: int = side[k]
				if not (solid[i] and solid[j]) or a.ground != b.ground:
					continue
				var need: int = _push_room(a, b, sd) - keep[k] - (b.x - a.x) * sd
				if need <= 0 or (held[i] == -sd and held[j] == sd):
					continue
				var wa: int = a._t.push_weight * (WALL_WEIGHT if a.walled() else 1)
				var wb: int = b._t.push_weight * (WALL_WEIGHT if b.walled() else 1)
				var ma: int = need * wb / (wa + wb)  # both rounded down: a left-over sub-pixel favours nobody
				var mb: int = need * wa / (wa + wb)
				if held[i] == -sd:  # an edge holds him: the other takes it all, and is held in turn
					ma = 0
					mb = need
					blocked[j] = -sd
				elif held[j] == sd:
					mb = 0
					ma = need
					blocked[i] = sd
				move[i] -= sd * ma
				move[j] += sd * mb
				any = true
		if not any:
			return
		for i in n:
			if move[i] != 0:
				if fighters[i].pushed(move[i], stage, tuning.push_off_edge != 0):
					blocked[i] = signi(move[i])
				solid[i] = fighters[i].pushes()


## The soft push where at least one of the two is airborne: each slides away from the other and nobody is blocked.
func _push_in_air() -> void:
	if tuning.push_speed <= 0 or tuning.push_air == 0:
		return
	var n: int = fighters.size()
	var move: Array[int] = []
	move.resize(n)
	for i in n:
		for j in range(i + 1, n):
			var a: Fighter = fighters[i]
			var b: Fighter = fighters[j]
			if (a.ground >= 0 and b.ground >= 0) or absi(a.y - b.y) >= Fighter.HEIGHT:
				continue
			var sd: int = _push_side(a, b, b.x - a.x, b._x0 - a._x0)
			var over: int = _push_room(a, b, sd) / 2 - (b.x - a.x) * sd  # half as wide as on the ground: an aerial aimed at a body still meets it
			if over <= 0:
				continue
			var up_a: bool = a.pushes_in_air()
			var up_b: bool = b.pushes_in_air()
			if (up_a and (up_b or b.pushes())) or (up_b and a.pushes()):
				move[i] -= sd * mini(over, PUSH_AIR_BY_AIR if up_a and up_b else (PUSH_AIR_BY_GROUND if up_a else PUSH_GROUND_BY_AIR))
				move[j] += sd * mini(over, PUSH_AIR_BY_AIR if up_a and up_b else (PUSH_AIR_BY_GROUND if up_b else PUSH_GROUND_BY_AIR))
	for i in n:
		if move[i] == 0:
			continue
		if fighters[i].ground < 0:
			fighters[i].pushed_in_air(move[i], stage)
		else:
			fighters[i].pushed(move[i], stage, tuning.push_off_edge != 0)


## How far apart a and b rest, b on side `sd` of a: chest to chest, or PUSH_CLOSE while either one's move closes in.
static func _push_room(a: Fighter, b: Fighter, sd: int) -> int:
	return PUSH_CLOSE if a.closing_in() or b.closing_in() else a.push_reach(sd) + b.push_reach(-sd)


## 1 when b is on a's right, else -1: by the first distance that is not 0, then so that two who face each other stay
## face to face. A full tie: the lower player number goes left (MVP §13).
static func _push_side(a: Fighter, b: Fighter, d: int, then: int) -> int:
	if d == 0:
		d = then
	if d == 0:
		d = a.facing - b.facing
	return 1 if d >= 0 else -1


## A locked countdown frame for fighter f (decision 45): what is held through the count does nothing on GO (a press in
## its last `buffer` frames waits for GO in Fighter.count_in, like any buffered press).
func _count_in(f: Fighter, input: int) -> void:
	f.prev_input = input  # the real one: a button held through the count is no press on GO
	if Fighter._deadzone(InputFrame.stick_y(input)) != 0:
		f.y_age = Fighter.AGE_CAP  # nor a stick: no stick jump or spot dodge on GO
	if InputFrame.held(input, InputFrame.SHIELD) and Fighter._deadzone(InputFrame.stick_x(input)) != 0:
		f.x_age = Fighter.AGE_CAP  # no roll; held sideways alone it still dashes on GO (the CPU's opening run)


## Fighter t took a hit or a throw from player a: a scores his KO for KO_CREDIT frames, and the kill check judges it
## at the step's end.
func _struck(t: int, a: int = -1) -> void:
	_credit(t, a)
	Horns.startled(self, t)
	fighters[t].doomed = 0
	if not _hit_now.has(t):
		_hit_now.append(t)


## Fighter a's blows, grabs and footstool pass fighter t: his team mate, with team attack off (rules.teams).
func _mates(a: int, t: int) -> bool:
	return not rules.team_attack and _same_team(a, t)


## Fighter a is another fighter of fighter t's team.
func _same_team(a: int, t: int) -> bool:
	return a >= 0 and a != t and not rules.teams.is_empty() and rules.teams[a] == rules.teams[t]


## Fighter i's side: his team, or himself in a free for all.
func _side(i: int) -> int:
	return i if rules.teams.is_empty() else rules.teams[i]


## Whose blow an event tells of: "attacker" has the move, and a thrown weapon turned round is another one's by now.
static func striker(e: Dictionary) -> int:
	return int(e.get("by", e.get("attacker", -1)))


## Player a scores fighter t's KO for KO_CREDIT frames from now (decision 34); grabs count, as in Ultimate.
## Never a team mate, whose blows land with team attack on: the foe who hit him last keeps it.
func _credit(t: int, a: int) -> void:
	if _same_team(a, t):
		return
	fighters[t].hit_frame = frame
	fighters[t].hit_by = a + 1


## The kill check (VFX_KO_SPEC_v2 §4.1), with exactly two fighters alive: a fighter launched this step is `doomed` if
## the launch KOs him with no one steering. On his last life, if it also KOs him with the stick held full to either
## side of the launch, it is the finishing blow, and the whole sim holds. Never on a trade, nor two close together.
func _t__judge() -> void:
	var alive := 0
	var lag := 0
	for f in fighters:
		if f.doomed == 1 and (f.stun == 0 or f.state != Fighter.State.TUMBLE):
			f.doomed = 0  # the launch is over
		alive += 1 if f.lives > 0 else 0
		lag = maxi(lag, f.hitlag)
	if alive != 2:
		return
	for t in _hit_now:
		var f: Fighter = fighters[t]
		if f.state != Fighter.State.TUMBLE or f.stun == 0 or not _dies(t, InputFrame.NEUTRAL):
			continue
		f.doomed = 1
		if f.lives != 1 or rules.mode == MatchRules.Mode.TIME or _hit_now.size() != 1 or finish_left > 0 or (finish_frame >= 0 and frame - finish_frame < FINISH_GAP):
			continue
		var sx: int = 127 * Fixed.icos(f.kb_angle + 9000) / 10000  # the stick's y is down, the angle's up
		var sy: int = -127 * Fixed.isin(f.kb_angle + 9000) / 10000
		# a throw's launch has read his stick already (launched): he has steered, and it killed him
		if f.launched == 1 or (_dies(t, InputFrame.pack(0, sx, sy)) and _dies(t, InputFrame.pack(0, -sx, -sy))):
			finish_hold = FINISH_FREEZE
			finish_left = FINISH_FREEZE + lag + FINISH_TAIL
			finish_target = t
			finish_frame = frame


## True if fighter t's launch takes him past a blast line before his hitstun ends, holding `input` (a stick, no
## buttons). The verdict depends on his state, the input and the tuning alone, so it is remembered by them.
func _dies(t: int, input: int) -> bool:
	var f: Fighter = fighters[t]
	if not _can_reach(f):
		return false
	var n: int = Fighter.FIELDS.size()
	_probe_state.resize(n + 2)
	f.write_state(_probe_state, 0)
	_probe_state[n] = input
	_probe_state[n + 1] = t  # his own tuning and moves
	if _memo.has(_probe_state):
		return _memo[_probe_state]
	var out: bool = _flies_out(f, input)
	if _memo.size() >= MEMO_MAX:
		_memo.clear()
	_memo[_probe_state.duplicate()] = out
	return out


## The cheap reject: false if a launched fighter cannot reach any blast line in his hitstun, by an over-estimate of
## his travel (the launch slowing by its decay, LSI and the gravity boost at their most, his fall at its cap). The
## main platform is solid: over it he cannot fall past it. _flies_out asks again as he flies, so a launch that dies
## out over the stage is stepped for a few frames only.
func _can_reach(f: Fighter) -> bool:
	var t: int = f.fly_f / 1000 + f.stun + 7  # frames of travel: the speed-up runs several a step (Combat.balloon_rate)
	var v: int = f.kb_speed
	if f.launched == 0:  # launch_start is still to come
		v = v * 11 / 10 + absi(5 * (f._t.gravity * 1000 - Fighter.BOOST_BASE) / 1000) + 1
	var d: int = maxi(mini(f._t.launch_decay, f._t.traction) - 1, 0)
	var n: int = t if d == 0 else mini(t, v / d + 4)  # frames until the launch has stopped
	var far: int = n * v - d * (n * (n - 1) / 2 - 3 * n) + v
	var side: int = far + t * (absi(f.vx) + absi(f.rebound))
	var down: int = far + t * maxi(maxi(f.vy, Fighter.VERTICAL_FALL_MAX), f._t.fall_max)  # no fast fall in hitstun
	if f.x - side < stage.blast_left or f.x + side > stage.blast_right or f.y - far - t * maxi(-f.vy, 0) < stage.blast_top:
		return true
	return f.y + down > stage.blast_bottom and (f.y > stage.floor_y or f.x - side < stage.floor_left or f.x + side > stage.floor_right)


## The kill check's look ahead: steps this fighter alone, from his launch's start, until he is past a blast line
## (true) or his hitstun is over (false: Ultimate judges the launch alone, after it he can recover). No other fighter,
## no events, no rng, and no SDI, which Ultimate does not judge either. Every field and scratch value is put back.
## _probe_state holds his FIELDS (_dies wrote them).
func _flies_out(f: Fighter, input: int) -> bool:
	var scratch: Array = []
	for key in SCRATCH:
		scratch.append(f.get(key))
	f.hitlag = mini(f.hitlag, 1)  # one frozen step, which starts the launch with this input's DI
	f.sdi_wait = -1
	f.buffer = Fighter.BUFFER_EMPTY  # no press waits: his input is read once, here, and holds no button
	f.flicks = Fighter.FLICKS_EMPTY
	f._stool = -1
	f._read(input)
	f._probe = true
	var out := false
	for k in CHECK_MAX:
		_steps += 1
		f.step(input, stage)
		if stage.outside_blast_zone(f):
			out = true
			break
		if f.stun == 0 or f.state != Fighter.State.TUMBLE or (k % 4 == 3 and not _can_reach(f)):
			break
	f._probe = false
	f.read_state(_probe_state, 0)  # it also clears _move0, which is one of SCRATCH: put back just below
	for i in SCRATCH.size():
		f.set(SCRATCH[i], scratch[i])
	return out


## Damage outside a hit, pummel or throw (the grab's 1 % and 3 %), with a "damage" event so the % always adds up; `by`: whose doing it is, if anybody's.
func _extra(t: int, d: int, by := -1) -> void:
	var dealt: int = _hurt(t, d)
	var before: int = events.filter(func(e: Dictionary) -> bool: return e.type == "damage" and e.target == t and e.get("by", -1) == by).size()
	# a burn and a scratch at once are two (Rollback.event_key); `by` in it, so that a late input's new one of another's renumbers neither
	events.append({"type": "damage", "target": t, "n": (by + 1) * 100 + before, "damage": dealt, "x": fighters[t].x, "y": fighters[t].y})
	if by >= 0:
		events[-1].by = by


## Damage `d`, as shown, lands on fighter t: what he takes of it. Twice as much with the sun's power on; one who still
## gathers it, or has the full bar and has not set it off, loses all of it.
func _hurt(t: int, d: int) -> int:
	var f: Fighter = fighters[t]
	if f.powered():
		d *= 2
	elif f._moves.sun >= 0 and f.sleeve_blow > 0 and d > 0:
		f.sleeve_blow = 0
		events.append({"type": "sun_lost", "player": t, "x": f.x, "y": f.y})
	f.percent = mini(f.percent + d, 999000)
	return d


## [09] N1: two grounded attacks whose hitboxes touch clank. Damage within 9 % (before the 1v1 x1.2): both moves end
## and both rebound; else the weaker one does. Both freeze for the stronger hit's hitlag and can't hit each other
## this frame. Aerials never clank; nothing here yet is transcendent or a projectile.
func _resolve_clanks() -> void:
	var n: int = fighters.size()
	_clanked.resize(n)
	_clanked.fill(0)
	_clank_lag.resize(n)
	_clank_lag.fill(0)
	_rebound.resize(n)
	_rebound.fill(0)
	for a in n:  # every pair from the frame's start, then the results: no port order (attack audit #6)
		for t in range(a + 1, n):
			var f: Fighter = fighters[a]
			var g: Fighter = fighters[t]
			if ((f.state != Fighter.State.ATTACK and f.state != Fighter.State.SPECIAL) or (g.state != Fighter.State.ATTACK and g.state != Fighter.State.SPECIAL)
					or f.hitlag > 0 or g.hitlag > 0
					or f.ground < 0 or g.ground < 0 or (f.hit_mask >> t) & 1 != 0 or (g.hit_mask >> a) & 1 != 0 or _mates(a, t)):
				continue
			var touch: Array[PackedInt32Array] = []
			var fm: Moves.Move = f._moves.get_move(f.move)
			var gm: Moves.Move = g._moves.get_move(g.move)
			var da := 0  # of several touching boxes each fighter's strongest counts, so who is player 1 changes nothing
			var dt := 0
			var la := 0  # the hitlag multiplier of that box
			var lt := 0
			var theirs := hitboxes(t)  # once, not once for each of a's boxes
			for ha in hitboxes(a):
				for ht in theirs:
					var ba: Moves.Hitbox = fm.hitboxes[ha[5]]
					var bt: Moves.Hitbox = gm.hitboxes[ht[5]]
					if ba.apart or bt.apart or ba.marked or bt.marked or not Combat.touches(ha, ht):
						continue
					if touch.is_empty():
						touch = [ha, ht]
					var d: int = _clank_damage(f, ha[5])
					if d > da or (d == da and ba.hitlag > la):
						da = d
						la = ba.hitlag
					d = _clank_damage(g, ht[5])
					if d > dt or (d == dt and bt.hitlag > lt):
						dt = d
						lt = bt.hitlag
			if touch.is_empty():
				continue
			var top: int = maxi(da, dt)
			var lag: int = Combat.hitlag(top, maxi(la, lt) if da == dt else (la if da > dt else lt), false, fighters.size(), false, false, tuning)
			var frames: int = mini((top + 4000) * 15 / 8000, Fighter.REBOUND_MAX)
			_clanked[a] |= 1 << t
			_clanked[t] |= 1 << a
			events.append({"type": "clank", "attacker": a, "target": t, "x": (touch[0][0] + touch[1][0]) / 2,
				"y": (touch[0][1] + touch[1][1]) / 2})
			for pair in [[a, t, da, dt], [t, a, dt, da]]:
				var k: int = pair[0]
				_clank_lag[k] = maxi(_clank_lag[k], lag)
				if pair[2] - pair[3] <= Fighter.CLANK_RANGE:  # it lost, or tied: the move ends, he rebounds
					_rebound[k] = maxi(_rebound[k], frames)
	for k in n:
		var f: Fighter = fighters[k]
		if _clank_lag[k] == 0:
			continue
		for t in n:  # the winner's frozen hitbox never hits the loser after it (attack audit #5)
			if (_clanked[k] >> t) & 1 != 0:
				f.hit_mask |= 1 << t
		f.hitlag = maxi(f.hitlag, _clank_lag[k])
	_clank_shots()


## Every thrown weapon flies on by its move's own speed, whatever its thrower does, until its time is up or it meets
## the stage; then it rests where it is and is back in his hand.
func _step_shots() -> void:
	for i in fighters.size():
		var f: Fighter = fighters[i]
		if f.shot == 0:
			continue
		if f.shot_left < 0:
			f.shot_left += 1
			if f.shot_left == 0:
				f.shot = 0
				events.append({"type": "shot_back", "player": i, "x": f.x, "y": f.y})
			continue
		var flies: Moves.Move = f._moves.get_move(f.shot)
		if _balls_wait(f, flies):
			continue
		f.shot_age += 1
		if flies.pet and _step_pet(i, flies):
			continue
		if flies.bears and _on_the_point(i, flies):
			continue
		if not flies.balls.is_empty():
			_throw_balls(i, flies)
		if flies.burst >= 0:
			_roll_bomb(i)
			continue
		var by: Vector2i = _shot_step(f)
		f.shot_x += by.x
		f.shot_y += by.y
		f.shot_left -= 1
		if flies.keeps_floor and not _shot_lands(f, 0):
			f.shot_y += PET_FALL
			_shot_lands(f, PET_FALL)
		if flies.pet:
			_shot_lands(f, by.y)  # on the floor before it counts as in the stone: it goes on from there
		if f.shot_x < stage.blast_left or f.shot_x > stage.blast_right or f.shot_y > stage.blast_bottom or f.shot_left == 0 or (f.shot_x > stage.floor_left and f.shot_x < stage.floor_right
				and f.shot_y > stage.floor_y and f.shot_y < stage.floor_bottom) or not flies.keeps_floor and _shot_lands(f, by.y):
			_spend_shot(i, "shot_end")


## The foe the javelin has run through goes on with it, whatever he does, and is flung off where its hitbox begins: sooner at the
## stage's end, and never farther out than he was. shot_mask names everybody else. True: it still bears him.
func _on_the_point(i: int, mv: Moves.Move) -> bool:
	var f: Fighter = fighters[i]
	var g: Fighter = fighters[range(fighters.size()).find_custom(func(t: int) -> bool: return (f.shot_mask >> t) & 1 == 0)]
	if g.hitlag > 0:
		f.shot_age -= 1
		return true
	if g.kb_from != i + 1 or not g.state in [Fighter.State.HITSTUN, Fighter.State.TUMBLE]:
		_spend_shot(i, "shot_end")
		return true
	if f.shot_age >= mv.hitboxes[0].first:
		return false
	var way: int = _shot_step(f).x
	g.vx = 0
	g.vy = 0
	g.kb_speed = 0
	g.kb_angle = 0  # Fighter.drawn(): bent over the point
	g.x = g._x0
	g.y = g._y0 - (POINT_LIFT if g.ground >= 0 else 0)
	g.ground = -1
	var end: int = stage.floor_right if way > 0 else stage.deck_left()
	if (end - g.x - way) * signi(way) <= 0:
		f.shot_age = mv.hitboxes[0].first - 1
		way = end - g.x if (end - g.x) * signi(way) > 0 else 0
	g.x += way
	g._push_out_of_main_platform(stage, g._x0, g._y0, false)
	f.shot_x = g.x + f.shot_dir * POINT_PAST
	return true


## The caltrops a foe has not trodden on yet lie at hook_x, hook_y as long as `resting` runs. They fall where there is no floor under
## them, and are gone with the first foot in them.
func _step_spikes() -> void:
	for i in fighters.size():
		var f: Fighter = fighters[i]
		if f.move >= 0 and f.state == Fighter.State.ATTACK and not f._froze and not f._now().spikes.is_empty() and f.state_frame == f._now().spikes[0]:
			f.hook_x = f.x + f.facing * f._now().spikes[1] * Fighter.SUB
			f.hook_y = f.y
			f.resting = f._now().spikes[2]
			events.append({"type": "caltrops", "player": i, "x": f.hook_x, "y": f.hook_y})
		if f.resting == 0 or f._moves.get_move(SPIKES).spikes.is_empty():
			continue
		var on: int = stage.landing(f.hook_x, f.hook_y, f.hook_y + SPIKE_FALL)
		f.hook_y = stage.surface_y(on) if on >= 0 else f.hook_y + SPIKE_FALL
		if f.hook_y > stage.blast_bottom:
			f.resting = 0
		for t in fighters.size():
			var g: Fighter = fighters[t]
			if (t == i or on < 0 or f.resting == 0 or _mates(i, t) or g.ground != on or g.hitlag > 0 or absi(g.x - f.hook_x) > SPIKE_REACH
					or g.intangible() or g.invincible() or not (g.state in TREADS or g.state == Fighter.State.ATTACK)):
				continue
			var by: PackedInt32Array = f._moves.get_move(SPIKES).spikes
			f.resting = 0
			_extra(t, _shown(by[3] * 100), i)
			_credit(t, i)
			g._enter(Fighter.State.STOOLED)
			g.stun = by[4]
			g.vx = 0
			events.append({"type": "caltrops_hit", "player": i, "target": t, "x": g.x, "y": g.y})


## What he threw meets a floor or a thin platform, by a fall of `down`: it stops there.
func _shot_lands(f: Fighter, down: int) -> bool:
	var k: int = stage.landing(f.shot_x, f.shot_y - down, f.shot_y) if down > 0 or f._moves.get_move(f.shot).keeps_floor else -1
	if k >= 0:
		f.shot_y = stage.surface_y(k)
	return k >= 0


## The monkey rides whom it struck and scratches him, until it is done or he slips out from under it; then it lies where it
## fell, runs back and climbs up him. False: it still flies.
func _step_pet(i: int, mv: Moves.Move) -> bool:
	var f: Fighter = fighters[i]
	if not mv.scratches.is_empty():
		var g: Fighter = fighters[f.hook_x]
		if f.shot_age >= mv.len or g.state == Fighter.State.OUT or g.intangible() or g.invincible():
			_spend_shot(i, "shot_end")
			return true
		f.shot_x = g.x
		f.shot_y = g.y - PET_HEAD
		if mv.scratch_more > 0 and f.shot_age == mv.hitboxes[0].first and f.hook_y / (Fighter.PET_BITS + 1) < mv.scratch_more * f.pet_charge() / Fighter.PET_FULL:
			f.shot_age = mv.scratches[-1]  # once more before the last blow
			f.hook_y += Fighter.PET_BITS + 1
		f.shot_dir = signi(g.x - f.x) if g.x != f.x else f.shot_dir  # on the side of him who threw it: its push is away from him
		if f.shot_age in mv.scratches:
			_extra(f.hook_x, _shown(mv.scratch * 100), i)
			_credit(f.hook_x, i)
		return true
	if mv.runs.x < 0:
		return false
	var to_x: int = f.x - f.shot_x
	var to_y: int = f.y - PET_HAND - f.shot_y
	if f.shot_age >= mv.len or (absi(to_x) <= PET_NEAR and absi(to_y) <= PET_NEAR and f.shot_age >= mv.runs.x):
		f.shot = 0
		events.append({"type": "shot_back", "player": i, "x": f.x, "y": f.y})
		return true
	var runs: bool = f.shot_age >= mv.runs.x
	var round_it: int = _pet_edge(f) if runs else -1
	if round_it >= 0:  # twice as fast: the way round takes about as long as straight through the stone would
		var out: int = stage.ledge_x(round_it) - stage.ledge_side(round_it) * PET_NEAR - f.shot_x
		f.shot_x += clampi(out, -2 * mv.runs.y, 2 * mv.runs.y)
		f.shot_dir = stage.ledge_side(round_it)
		var top: int = stage.floor_y - 1 if out * f.shot_dir >= 0 else stage.floor_bottom  # still under the stone: first out from there
		f.shot_y = maxi(f.shot_y - 2 * mv.runs.y, mini(f.shot_y, top))
		return true
	if runs:
		f.shot_x += clampi(to_x, -mv.runs.y, mv.runs.y)
		f.shot_dir = signi(to_x) if to_x != 0 else f.shot_dir
	if runs and (mv.runs_up or absi(to_x) <= PET_NEAR or stage.landing(f.shot_x, f.shot_y, stage.blast_bottom) < 0):
		f.shot_y += clampi(to_y, -mv.runs.y, mv.runs.y)  # up him, or home over the gap
	else:
		f.shot_y += PET_FALL
		_shot_lands(f, PET_FALL)
	return true


## The edge the monkey comes home round: it is lower than the floor, and the stage lies between it and him. -1: it is not.
func _pet_edge(f: Fighter) -> int:
	if f.shot_y < stage.floor_y or f.shot_x >= stage.floor_left and f.shot_x <= stage.floor_right and f.shot_y == stage.floor_y:
		return -1
	var k := int(f.shot_x * 2 > stage.floor_left + stage.floor_right)
	return k if (f.x - stage.ledge_x(k)) * stage.ledge_side(k) > 0 else -1


func _pet_goes(i: int, id: int) -> void:
	var f: Fighter = fighters[i]
	f.shot = id
	f.shot_age = 0
	f.shot_left = f._moves.get_move(id).len
	f.shot_mask = 0


## The rum on each foe (Fighter.wet) dries; one who burns takes BURN_HIT every BURN_EVERY frames.
func _step_wet() -> void:
	for i in fighters.size():
		var f: Fighter = fighters[i]
		if not f._moves.soaks or f.sleeve_blow == 0:
			continue
		for t in fighters.size():
			var left: int = f.wet(t)
			if left == 0:
				continue
			if fighters[t].state == Fighter.State.OUT or fighters[t].state == Fighter.State.RESPAWN:
				f.set_wet(t, 0)
				continue
			if left < 0:
				f.set_wet(t, left + 1)
			elif frame % Fighter.WET_STEP == 0:
				f.set_wet(t, left - Fighter.WET_STEP)
			if left < 0 and -left % BURN_EVERY == 0:
				_extra(t, _shown(BURN_HIT), i)
				_credit(t, i)


## He throws them right now, in the move they come from. A freeze of his stops them too: they go by his arm.
static func _throwing(f: Fighter) -> bool:
	return f.state == Fighter.State.SPECIAL and f.shot in [f._now().shot, f._now().shot_air]


static func _balls_wait(f: Fighter, mv: Moves.Move) -> bool:
	return not mv.balls.is_empty() and _throwing(f) and f.state_frame == f._f0


## The balls of a shot (Moves.Move.balls): each leaves on its frame if he is still in the move then, flies straight, and
## bursts on the first floor it meets, or on a body (_resolve_hits). Past an edge it falls on.
func _throw_balls(i: int, mv: Moves.Move) -> void:
	var f: Fighter = fighters[i]
	for n in mv.balls.size():
		var flown: int = f.shot_age - mv.balls[n][0]
		var at: Vector2i = _ball_at(f, mv.balls[n], flown)
		if flown == 0 and f.hook_x == n and _throwing(f):
			f.hook_x = n + 1
			events.append({"type": "rain_ball", "player": i, "n": n, "x": at.x, "y": at.y})
		if flown > 0 and n < f.hook_x and _burst_on(f, n) == 0:
			var k: int = stage.landing(at.x, _ball_at(f, mv.balls[n], flown - 1).y, at.y)
			if k >= 0:
				_burst_ball(i, n, at.x, stage.surface_y(k))


static func _ball_at(f: Fighter, ball: PackedInt32Array, flown: int) -> Vector2i:
	return Vector2i(f.shot_x + f.shot_dir * (ball[1] * Fighter.SUB + ball[3] * flown), f.shot_y + ball[2] * Fighter.SUB + ball[4] * flown)


## The frame of its way ball n burst on; 0 = it has not.
static func _burst_on(f: Fighter, n: int) -> int:
	return (f.hook_y >> (n * BALL_BITS)) & 63


func _burst_ball(i: int, n: int, x: int, y: int) -> void:
	var f: Fighter = fighters[i]
	if _burst_on(f, n) == 0:
		f.hook_y |= (f.shot_age - f._moves.get_move(f.shot).balls[n][0]) << (n * BALL_BITS)
		events.append({"type": "rain_burst", "player": i, "n": n, "x": x, "y": y})


## Player's balls that are out, for the view and the CPU: [n, x, y, frames flown, frames since it burst or -1], sub-pixels.
func rain_balls(player: int) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	var f: Fighter = fighters[player]
	if f.shot == 0 or f.shot_left < 0:
		return out
	var balls: Array[PackedInt32Array] = f._moves.get_move(f.shot).balls
	for n in mini(f.hook_x, balls.size()):
		var flown: int = f.shot_age - balls[n][0]
		var burst: int = _burst_on(f, n)
		var at: Vector2i = _ball_at(f, balls[n], burst if burst > 0 else flown)
		if burst > 0:
			var k: int = stage.landing(at.x, _ball_at(f, balls[n], burst - 1).y, at.y)
			if k >= 0:
				at.y = stage.surface_y(k)
		if burst == 0 or flown - burst < BALL_BURST:
			out.append(PackedInt32Array([n, at.x, at.y, flown, flown - burst if burst > 0 else -1]))
	return out


## A thrown bomb's step (Moves.Move.bomb): it falls, bounces, and rolls on slower and slower; over an edge it falls again, a
## side of the stage throws it back. Touched by a foe, or at the end of its life, it goes off. Its speed is hook_x and hook_y,
## the bounces it has had stand in shot_mask above the players' bits; more than `hops`: it rolls.
func _roll_bomb(i: int) -> void:
	var f: Fighter = fighters[i]
	var mv: Moves.Move = f._moves.get_move(f.shot)
	var r: int = mv.bomb[5] * Fighter.SUB
	var had: int = f.shot_mask >> BOUNCES
	var foot: int = f.shot_y + r
	if had > mv.bomb[3] and stage.landing(f.shot_x, foot, foot) < 0:
		had = mv.bomb[3]  # past the edge: the next floor it meets it rolls on
	var from_x: int = f.shot_x
	f.shot_x += f.hook_x
	if had > mv.bomb[3]:
		f.hook_x = signi(f.hook_x) * maxi(absi(f.hook_x) - mv.bomb[4], 0)
	else:
		f.hook_y = mini(f.hook_y + mv.bomb[0], BOMB_FALL)
		f.shot_y += f.hook_y
		var k: int = stage.landing(f.shot_x, foot, f.shot_y + r) if f.hook_y > 0 else -1
		if k >= 0:
			f.shot_y = stage.surface_y(k) - r
			f.hook_y = -f.hook_y * mv.bomb[1] / 100
			f.hook_x = f.hook_x * mv.bomb[2] / 100
			had += 1
			if had > mv.bomb[3] or f.hook_y > -BOMB_REST:
				had = mv.bomb[3] + 1
				f.hook_y = 0
			events.append({"type": "bomb_bounce", "player": i, "x": f.shot_x, "y": f.shot_y})
		elif f.shot_x > stage.floor_left - r and f.shot_x < stage.floor_right + r and f.shot_y + r > stage.floor_y and f.shot_y - r < stage.floor_bottom:
			if foot - 2 * r >= stage.floor_bottom:  # from under the stage
				f.shot_y = stage.floor_bottom + r
				f.hook_y = 0
			else:
				var left: bool = from_x < (stage.floor_left + stage.floor_right) / 2  # out at the nearer end
				f.shot_x = stage.floor_left - r if left else stage.floor_right + r
				if (f.hook_x > 0) == left:
					f.hook_x = -f.hook_x * mv.bomb[2] / 100
	f.shot_mask = had << BOUNCES
	f.shot_left -= 1
	if f.shot_x < stage.blast_left or f.shot_x > stage.blast_right or f.shot_y > stage.blast_bottom:
		_spend_shot(i, "shot_end")
		return
	var ball := PackedInt32Array([f.shot_x, f.shot_y, f.shot_x, f.shot_y, r])
	for t in fighters.size():
		if f.shot_left == 0 or (t != i and not _mates(i, t) and fighters[t].state != Fighter.State.OUT and fighters[t].hurtboxes().any(
				func(h: PackedInt32Array) -> bool: return h[6] != 2 and Combat.touches(ball, h))):  # one who slips through is not touched
			f.shot = mv.burst
			f.shot_age = 0
			f.shot_left = f._moves.get_move(mv.burst).len
			f.shot_mask = 0
			events.append({"type": "bomb_burst", "player": i, "x": f.shot_x, "y": f.shot_y})
			return


static func _shot_step(f: Fighter) -> Vector2i:
	var mv: Moves.Move = f._moves.get_move(f.shot)
	for k in mv.movement.size():
		var m: Vector3i = mv.movement[k]
		if f.shot_age >= m.x and f.shot_age <= m.y:
			var more: int = f.pet_charge()
			return Vector2i(f.shot_dir * (m.z + mv.fuller[k].x * more / Fighter.PET_FULL), mv.rise[k].x + mv.fuller[k].y * more / Fighter.PET_FULL)
	return Vector2i.ZERO


func _spend_shot(i: int, why: String) -> void:
	var f: Fighter = fighters[i]
	var home: int = f._moves.get_move(f.shot).home
	if home >= 0 and f.shot_x >= stage.blast_left and f.shot_x <= stage.blast_right and f.shot_y <= stage.blast_bottom:
		events.append({"type": why, "player": i, "x": f.shot_x, "y": f.shot_y})
		_pet_goes(i, home)
		return
	f.shot_left = -Fighter.SHOT_REST
	if f._moves.get_move(f.shot).stands:
		f.shot = 0
	events.append({"type": why, "player": i, "x": f.shot_x, "y": f.shot_y})


## Fighter i's thrown weapon's hitboxes out now, as hitboxes(): each swept from where it was.
func shot_boxes(i: int) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	var f: Fighter = fighters[i]
	if f.shot == 0 or f.shot_left < 0:
		return out
	var mv: Moves.Move = f._moves.get_move(f.shot)
	if not mv.balls.is_empty():
		return out if _balls_wait(f, mv) else _ball_boxes(f, mv)
	var by: Vector2i = _shot_step(f)
	for n in mv.hitboxes.size():
		var h: Moves.Hitbox = mv.hitboxes[n]
		if f.shot_age >= h.first and f.shot_age <= h.last and (not (mv.pet or mv.skewer >= 0) or (f.pet_charge() >= h.held.x and f.pet_charge() <= h.held.y)):
			var ax: int = f.shot_x + f.shot_dir * h.x * Fighter.SUB
			var ay: int = f.shot_y + h.y * Fighter.SUB
			out.append(PackedInt32Array([ax, ay, ax - by.x + f.shot_dir * (h.x2 - h.x) * Fighter.SUB, ay - by.y + (h.y2 - h.y) * Fighter.SUB, h.r * Fighter.SUB, n]))
	return out


## The hitboxes of a shot's balls, each with its ball's number at the end: in flight the first of the two, the second on the
## one frame it bursts.
static func _ball_boxes(f: Fighter, mv: Moves.Move) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	for n in mini(f.hook_x, mv.balls.size()):
		var flown: int = f.shot_age - mv.balls[n][0]
		var burst: int = _burst_on(f, n)
		var h: int = 0 if burst == 0 else 1
		if flown <= 0 or (burst != 0 and burst != flown) or f.shot_age < mv.hitboxes[h].first or f.shot_age > mv.hitboxes[h].last:
			continue
		var at: Vector2i = _ball_at(f, mv.balls[n], flown)
		var from: Vector2i = _ball_at(f, mv.balls[n], flown - 1) if h == 0 else at
		out.append(PackedInt32Array([at.x, at.y, from.x, from.y, mv.hitboxes[h].r * Fighter.SUB, h, n]))
	return out


## A thrown weapon that meets another one, or a blow not more than 9 % weaker, is spent; the blow goes on. All are
## judged before any is spent: no port order.
func _clank_shots() -> void:
	var gone: Array[int] = []
	var turned: Array[PackedInt32Array] = []  # [whose, by whom, where]: a turn beats a clank
	for a in fighters.size():
		if fighters[a].shot == 0:
			continue
		for box in shot_boxes(a):
			var f: Fighter = fighters[a]
			var mv: Moves.Move = f._moves.get_move(f.shot)
			if mv.hitboxes[box[5]].apart:  # a blast: no blow puts it out
				continue
			var d: int = _blow(f, mv, mv.hitboxes[box[5]], 0, f.shot_mask)[2]
			var o: int = f.shot_owner(a)
			for t in fighters.size():
				var g: Fighter = fighters[t]
				var his: int = g.shot_owner(t)
				if t != a and his != o and not _mates(o, his) and shot_boxes(t).any(func(m: PackedInt32Array) -> bool: return Combat.touches(box, m)):
					gone.append(a)
				if t == o or _mates(o, t):
					continue
				if g.hitlag == 0 and g._now() != null and g._within(g._now().mirror) and _turns_round(mv) and hitboxes(t).any(func(m: PackedInt32Array) -> bool: return Combat.touches(box, m)):
					if turned.is_empty() or turned[-1][0] != a:
						turned.append(PackedInt32Array([a, t, box[0], box[1]]))
				elif g.hitlag == 0 and not (g.countering() and g._moves.get_move(g.move).pockets) and hitboxes(t).any(func(o: PackedInt32Array) -> bool:
						return not g._now().hitboxes[o[5]].marked and Combat.touches(box, o) and _clank_damage(g, o[5]) + Fighter.CLANK_RANGE >= d):
					gone.append(a)
	for k in turned:
		var f: Fighter = fighters[k[0]]
		f.shot_dir = -f.shot_dir
		f.shot_mask = (k[1] + 1) << Fighter.TURNED
		f.shot_left += f.shot_age  # and it has its whole way before it again
		f.shot_age = 0
		events.append({"type": "shot_turned", "player": k[1], "target": k[0], "x": k[2], "y": k[3]})
	for a in fighters.size():
		if a in gone and not turned.any(func(k: PackedInt32Array) -> bool: return k[0] == a):
			_spend_shot(a, "shot_clank")


## A blade can turn it round: one plain thing that flies, not a beast, a bomb, a rain or a blast.
static func _turns_round(mv: Moves.Move) -> bool:
	return not mv.pet and not mv.stands and mv.burst < 0 and mv.balls.is_empty()


## After the hits: a clank's loser rebounds, unless a bystander's hit this frame took him out of his move. He could
## still hit that bystander on the clank frame, as in Ultimate (attack audit #46).
func _apply_rebounds() -> void:
	for k in _rebound.size():
		var f: Fighter = fighters[k]
		if _rebound[k] == 0 or not f.clanks():
			continue
		f._enter(Fighter.State.REBOUND)
		f.stun = _rebound[k]
		events.append({"type": "rebound", "player": k, "x": f.x, "y": f.y - 20 * Fighter.SUB})


## A clanking hitbox's damage as a hit would deal it: charged, staled, before the 1v1 x1.2.
func _clank_damage(f: Fighter, n: int) -> int:
	var mv: Moves.Move = f._moves.get_move(f.move)
	return _blow(f, mv, mv.hitboxes[n], f.charge, f.hit_mask)[2]


const OWED_MORE := 115  # % of a blow after his shield has taken one (Moves.Move.guard)


## What hitbox h of his move mv deals: [charged, the stale factor, both]. A counter's answer gives back what he
## caught, and a smash his ancestor repeats has both their blows (`shield`: his own only, the ancestor's comes later).
func _blow(f: Fighter, mv: Moves.Move, h: Moves.Hitbox, charge: int, mask: int, short_hop := false, shield := false) -> PackedInt32Array:
	var base: int = maxi(f.caught, f.sleeve_blow) if h.answer else h.damage * (OWED_MORE if h.owed and f.resting > 0 else 100) / 100 + (h.echo if f.ghost == 1 and not shield else 0)
	var b: int = Combat.charged(base, charge if mv.kind == Moves.Kind.SMASH else 0, short_hop, tuning)
	var s: int = Combat.stale_factor(f.stale, mv.id, mask & Fighter.QUEUED != 0)
	return PackedInt32Array([b, s, Combat.staled(b, s)])


## The fighter whose head fighter i's feet are over, near enough to footstool ([07] 1.10), or -1. Only in the air
## states that take a jump.
func _stool_target(i: int) -> int:
	var f: Fighter = fighters[i]
	if f.ground >= 0 or (f.state != Fighter.State.AIR and f.state != Fighter.State.TUMBLE):
		return -1
	var best := -1
	var near: int = Fighter.STOOL_W * Fighter.SUB + 1
	for t in fighters.size():
		var g: Fighter = fighters[t]
		if t == i or _mates(i, t) or g.state == Fighter.State.OUT or g.state == Fighter.State.RESPAWN or g.intangible() or g.partner != 0:
			continue
		if g.state == Fighter.State.LEDGE_HANG or g.state == Fighter.State.LEDGE_CLIMB or g.state == Fighter.State.LEDGE_ROLL:
			continue  # no endless jumps over a ledge-trapped fighter (attack audit #8)
		if absi(f.x - g.x) >= near:  # the last test below, first: it fails nearly always and needs no hurtboxes built
			continue
		var top: int = g.y
		for hurt in g.column():  # the top of his body in its posture: a lying fighter's is 12 px up (audit #9)
			top = mini(top, mini(hurt[1], hurt[3]) - hurt[4])
		if f.y <= top and f.y >= top - Fighter.STOOL_H * Fighter.SUB and absi(f.x - g.x) < near:
			near = absi(f.x - g.x)
			best = t
	return best


## Fighter a jumped off t's head. A move in progress carries on (the "phantom footstool"); a grounded fighter is
## frozen briefly; one in the air falls, able to act from frame 36, and lies down if he lands before.
func _footstool(a: int, t: int) -> void:
	var g: Fighter = fighters[t]
	events.append({"type": "footstool", "attacker": a, "target": t, "x": g.x, "y": g.y - 40 * Fighter.SUB,
		"feet_x": fighters[a].x, "feet_y": fighters[a].y})
	if g.attacking() or g.invincible() or g.hitlag > 0:
		return
	if g.ground >= 0:
		if g.state in [Fighter.State.IDLE, Fighter.State.WALK, Fighter.State.DASH, Fighter.State.RUN, Fighter.State.CROUCH,
				Fighter.State.TURN, Fighter.State.SKID, Fighter.State.TEETER, Fighter.State.LANDING, Fighter.State.SHIELD]:
			g._enter(Fighter.State.STOOLED)
			g.stun = Fighter.STOOL_GROUND
			g.vx = 0
	elif g.state == Fighter.State.AIR or (g.state == Fighter.State.TUMBLE and g.stun == 0 and g.kb_speed == 0):
		g.stun = 0  # a launch still flying is never cancelled by a footstool (attack audit #7)
		g.kb_speed = 0
		g.vy = tuning.short_hop  # shortcut: the TreadFall push's speed was not found; a short hop's, downward
		g._enter(Fighter.State.TREAD_FALL)


## MVP §5 step 4: every hit this frame, attacker by attacker, then target by target. Changes nothing. A record keeps
## all the hit needs from the attacker, so applying never reads him (he may be hit first).
func _find_hits() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for a in fighters.size():
		if fighters[a].move >= 0 and fighters[a].attacking():  # else hitboxes() has none: no empty list made for it
			var own := hitboxes(a)
			if not own.is_empty():
				_find_hits_of(a, own, false, out)
		if fighters[a].shot != 0:
			_find_hits_of(a, shot_boxes(a), true, out)
		if fighters[a]._moves.horns >= 0:
			for ghost in Horns.blows(self, a):
				_find_hits_of(a, ghost.boxes, true, out, ghost)
	return out


## Who strikes a bird this step (core/birds.gd), for the view only. A blow that stays out tells it every frame: which
## was the first is the view's to keep, since nothing of a bird is saved.
func _hit_birds() -> void:
	if not Birds.KINDS.has(stage.id):
		return
	var birds: Array[PackedInt32Array] = []
	var asked := false  # most steps nobody has a box out: then the birds' places are not worked out at all
	for a in fighters.size():
		var f: Fighter = fighters[a]
		for thrown: bool in [false, true]:
			if (f.shot == 0) if thrown else (f.move < 0 or not f.attacking()):  # neither list would hold a box
				continue
			var boxes: Array[PackedInt32Array] = shot_boxes(a) if thrown else hitboxes(a)
			if boxes.is_empty():
				continue
			if not asked:
				asked = true
				birds = Birds.flying(stage.id, rng.state, frame + 1)  # where this step's picture shows them
			var mv: Moves.Move = f._moves.get_move(f.shot if thrown else f.move)
			for b in birds:
				var body: PackedInt32Array = Birds.body(stage.id, b)
				for box in boxes:
					var h: Moves.Hitbox = mv.hitboxes[box[5]]
					if h.on != 0 and not h.marked and Combat.touches(box, body):  # on 0: only against one on the ground; marked: only whom he has cut
						events.append({"type": "bird", "player": a, "n": b[0], "x": b[1], "y": b[2], "move": mv.id, "damage": h.damage,
							"angle": Combat.world_angle(Combat.launch_angle(h.angle, 0, false), h.flip, f.shot_dir if thrown else f.facing, signi(b[1] - f.x))})
						break


## The hits of fighter a's own boxes, or of his thrown weapon's, or of a ghost of his (Horns.blows).
func _find_hits_of(a: int, boxes: Array[PackedInt32Array], thrown: bool, out: Array[Dictionary], ghost := {}) -> void:
	if not boxes.is_empty():
		var f: Fighter = fighters[a]
		var mv: Moves.Move = f._moves.get_move(ghost.get("move", f.shot) if thrown else f.move)
		var mask: int = ghost.get("mask", f.shot_mask) if thrown else f.hit_mask
		if not thrown and mv.hitboxes[boxes[0][5]].ghost:
			mask &= ~(mask >> Fighter.BLOCKED & Fighter.HIT_PLAYERS)  # who blocked the smash can still be hit by the ancestor
		if thrown and not mv.balls.is_empty():
			mask &= ~Fighter.HIT_PLAYERS  # each ball strikes for itself, and is gone then
		var o: int = f.shot_owner(a) if thrown and ghost.is_empty() else a  # a ghost stays his, whoever turned his spear
		for t in fighters.size():
			var g: Fighter = fighters[t]
			if t == o or _mates(o, t) or (not thrown and f.partner == t + 1) or (not thrown and a < _catches.size() and _catches[a] == t) or (not thrown and (_clanked[a] >> t) & 1 != 0) or g.state == Fighter.State.OUT or g.state == Fighter.State.RESPAWN:
				continue
			if thrown and f.state == Fighter.State.HELD and f.partner == t + 1 and g.state == Fighter.State.SPECIAL and g._now().carry != Moves.NONE:
				continue  # what he threw before he was caught does not free him from a special's grip; others still can
			if (mask >> t) & 1 != 0 and not mv.marks:
				continue
			var hurts: Array[PackedInt32Array] = g.hurtboxes()
			if g.shielding() or g.parrying():  # the bubble is tried first, hitbox by hitbox (part -1)
				var c: Vector3i = g.shield_circle()
				hurts.push_front(PackedInt32Array([c.x, c.y, c.x, c.y, c.z, -1, 0]))
			var touch: Array[PackedInt32Array] = _first_touch(_open_to(mv, boxes, g, mask >> t), hurts)
			if touch.is_empty():
				continue
			var box: PackedInt32Array = touch[0]
			var hurt: PackedInt32Array = touch[1]
			var h: Moves.Hitbox = mv.hitboxes[box[5]]
			var shield: bool = hurt[5] < 0 or g.parrying()  # parrying, a hit on his body is parried too (intangible)
			var blow: PackedInt32Array = _blow(f, mv, h, f.charge, mask, f.short_hop == 1 and mv.kind == Moves.Kind.AERIAL, shield)
			var more: int = h.over if h.over > 0 and not shield and g.percent > 100000 else (LIT_MORE if h.burn > 0 and not shield and f.wet(t) > 0 else 0)
			if more > 0:
				blow[0] = blow[0] * (100 + more) / 100
				blow[2] = Combat.staled(blow[0], blow[1])
			var tx: int = box[0] + (hurt[0] - box[0]) / 2  # a shield hit's touch point: halfway to the bubble's centre
			var ty: int = box[1] + (hurt[1] - box[1]) / 2
			if not shield:
				tx = clampi(box[0], mini(hurt[0], hurt[2]) - hurt[4], maxi(hurt[0], hurt[2]) + hurt[4])
				ty = clampi(box[1], mini(hurt[1], hurt[3]) - hurt[4], maxi(hurt[1], hurt[3]) + hurt[4])
			out.append({"a": a, "by": o, "ball": box[6] if box.size() > 6 else -1, "t": t, "h": h, "n": box[5], "b": blow[0], "s": blow[1], "d": blow[2],
				"a_percent": f.percent, "a_facing": ghost.get("dir", f.shot_dir) if thrown else f.facing, "horn": ghost.get("horn", -1),
				"a_x": ghost.get("x", f.shot_x) - ghost.get("dir", f.shot_dir) * Fighter.HALF_W * 2 if thrown else f.x, "move": mv.id, "kind": mv.kind, "thrown": thrown,
				"echo": Fighter.ECHO_LAG if h.echo > 0 and f.ghost == 1 and not thrown else 0, "first": mask & Fighter.QUEUED == 0 and ghost.is_empty(), "shield": shield, "part": hurt[5], "x": tx, "y": ty, "voided": false,
				"parry": false, "broke": false})


## Those of a move's boxes that may strike g where he is: on a floor, or in the air (Moves.Hitbox.on). `had`: the move's
## hit mask from his bit on. Whom it has struck only a "marked" one strikes, if no shield stopped the blow.
static func _open_to(mv: Moves.Move, boxes: Array[PackedInt32Array], g: Fighter, had: int) -> Array[PackedInt32Array]:
	return boxes.filter(func(b: PackedInt32Array) -> bool:
		var h: Moves.Hitbox = mv.hitboxes[b[5]]
		return (h.on < 0 or h.on == int(g.ground < 0)) and h.marked == (had & 1 != 0) and not (h.marked and (had >> Fighter.BLOCKED) & 1 != 0))


## The first of the attacker's hitboxes, in order, to touch one of the target's hurtboxes (the bubble, body, legs,
## head), skipping intangible ones: [hitbox, hurtbox], or [] if none. The bubble stops a hitbox that meets it anywhere on its way.
static func _first_touch(boxes: Array[PackedInt32Array], hurts: Array[PackedInt32Array]) -> Array[PackedInt32Array]:
	var bubble: bool = not hurts.is_empty() and hurts[0][5] < 0
	for box in boxes:
		if bubble:
			for way in boxes:
				if way[5] == box[5] and Combat.touches(way, hurts[0]):
					var blocked: Array[PackedInt32Array] = [way, hurts[0]]
					return blocked
		for hurt in hurts:
			if hurt[6] != 2 and Combat.touches(box, hurt):
				var pair: Array[PackedInt32Array] = [box, hurt]
				return pair
	return []


## MVP §5 steps 5 to 7: the shield hits, then damage, one P per target, the winner's launch (nothing on an
## invincible target), the mask bits, the events in record order, the hitlag, the attackers' rebound and the stale
## queues.
func _resolve_hits(found: Array[Dictionary]) -> void:
	if found.is_empty():
		return
	var n: int = fighters.size()
	var victim_lag: Array[int] = []
	var attacker_lag: Array[int] = []
	var took_hit: Array[bool] = []
	var rebound_from: Array[Dictionary] = []  # each attacker's unbroken shield record with the largest shieldstun
	victim_lag.resize(n)
	victim_lag.fill(-1)
	attacker_lag.resize(n)
	attacker_lag.fill(-1)
	took_hit.resize(n)
	took_hit.fill(false)
	rebound_from.resize(n)
	rebound_from.fill({})
	for t in n:
		var target: Fighter = fighters[t]
		var grounded: bool = target.ground >= 0
		var crouch: bool = target.state == Fighter.State.CROUCH
		if target.walled():
			_wall_blow(found, t, victim_lag, attacker_lag)
		if target.countering():
			_catch_blow(found, t, victim_lag, attacker_lag)
		elif target.guarding() and not target.invincible():
			_guard_blow(found, t, victim_lag, attacker_lag)
		var unhurt: bool = target.invincible()  # his hurtboxes' status 1: hits connect and do nothing to him
		var broken: bool = _resolve_shield_hits(found, t, victim_lag, attacker_lag, rebound_from)
		var had: int = target.percent
		var p: int = had
		for r in found:
			if r.t == t and not r.shield and not r.voided:
				p += r.d
		var best: Dictionary = {}
		var dealt := 0  # the damage shown on him this frame: a held fighter's armour counts it
		for r in found:
			if r.t != t or r.shield or r.voided:
				continue
			var spared: bool = (broken or unhurt) and fighters[r.a]._moves.get_move(r.move).marks  # it cut nobody: nothing opens later
			_mark(r, Fighter.LANDED | int(spared) << (t + Fighter.BLOCKED))
			if broken:
				r.voided = true  # the shield broke this frame: the mask bit and nothing else
				continue
			var h: Moves.Hitbox = r.h
			var lag_a: int = mini(Combat.hitlag(r.d, h.hitlag, false, n, crouch, false, tuning) + r.echo, Combat.HITLAG_CAP)
			if not r.thrown:
				attacker_lag[r.a] = maxi(attacker_lag[r.a], lag_a)
			if unhurt:  # the event says 0 damage and 0 KB; its hitlag is the attacker's, the only freeze there is
				r.shown = 0
				r.kb = 0
				r.angle = Combat.world_angle(Combat.launch_angle(h.angle, 0, grounded), h.flip, r.a_facing, signi(target.x - r.a_x))
				r.lag = lag_a
				continue
			r.shown = _hurt(t, _shown(r.d))  # the 1v1 x1.2, on the % only
			dealt += r.shown
			r.kb = Combat.hit_knockback(h, p, Combat.kb_damage(r.b, r.s), crouch, Combat.force(r.a_percent, fighters[r.a]._t, had, target._t, fighters[r.a]._moves.get_move(r.move).next >= 0, fighters[r.a].powered()), target._t)  # the victim's weight
			r.angle = Combat.world_angle(Combat.launch_angle(h.angle, r.kb, grounded), h.flip, r.a_facing, signi(target.x - r.a_x))
			r.lag = mini(Combat.hitlag(r.d, h.hitlag, false, n, crouch, true, tuning) + r.echo, Combat.HITLAG_CAP)
			r.coup = h.gain
			victim_lag[t] = maxi(victim_lag[t], r.lag)
			if target.powered() or h.graze or target.clanks() and Combat.armoured(r.kb, target._moves.get_move(target.move), target.state_frame):
				_credit(t, r.by)  # the damage counts toward a KO
				r.kb = 0  # the hit event shows no launch
				continue  # heavy armour, or the sun's power: damage and hitlag, no launch (decision 81)
			if best.is_empty() or r.kb > best.kb:  # a tie keeps the lower attacker number
				best = r
		if not best.is_empty() and target.state == Fighter.State.HELD:
			target.hold_armour += dealt  # held, he takes up to 10 % from others unmoved (research [04] 1.9)
			took_hit[t] = true
			if target.hold_armour < Fighter.HOLD_ARMOUR:
				best = {}
			else:  # launched: the hold breaks, with its 3 %; his grabber lets go in _resolve_grabs
				_extra(t, Fighter.GRAB_BREAK_DAMAGE)
				target.partner = 0
				target.grab_immune = Fighter.GRAB_IMMUNE
		if not best.is_empty():
			var toward: int = signi(best.a_x - target.x)
			toward = toward if toward != 0 else -best.a_facing
			if best.h.sticks and target.ground == 0 and target.stuck_wait == 0 and target.state != Fighter.State.STUCK and target.state != Fighter.State.HELD:
				target.stick(best.a + 1, toward, had, victim_lag[t])
				events.append({"type": "stuck", "attacker": best.a, "target": t, "x": target.x, "y": target.y})
			else:
				target.sdi_mult = best.h.sdi
				target.take_hit(best.kb, best.angle, best.by + 1, toward, victim_lag[t], best.h.stun)
			_struck(t, best.by)
			took_hit[t] = true
			# a new launch sets kb_from to this attacker; a stacked hit on someone else's launch leaves it
			best.tumble = target.state == Fighter.State.TUMBLE and target.kb_from == best.by + 1
	for r in found:
		if r.ball >= 0:
			_burst_ball(r.a, r.ball, r.x, r.y)
		if r.voided:
			continue
		if not r.shield and (r.h.soak > 0 or r.h.burn > 0) and not fighters[r.t].invincible():
			var left: int = fighters[r.a].wet(r.t)
			if r.h.soak > 0 and left >= 0:
				fighters[r.a].set_wet(r.t, r.h.soak)
				events.append({"type": "soaked", "player": r.a, "target": r.t, "x": r.x, "y": r.y})
			elif r.h.burn > 0 and left > 0:
				fighters[r.a].set_wet(r.t, -r.h.burn)
				events.append({"type": "ignite", "player": r.a, "target": r.t, "x": r.x, "y": r.y})
		if not r.shield and not r.thrown and not fighters[r.t].invincible() and fighters[r.a]._moves.get_move(r.move).rung and fighters[r.a].hit_mask & (Fighter.WOKE | Fighter.LANDED) == Fighter.LANDED:
			fighters[r.a].wake()
		if r.get("coup", false) and fighters[r.a].state != Fighter.State.TUMBLE:  # after every launch: no port order
			fighters[r.a].coup = Fighter.COUP_FRAMES
			events.append({"type": "coup", "player": r.a, "target": r.t, "x": r.x, "y": r.y})
		if r.shield and r.parry:
			events.append({"type": "parry", "attacker": r.a, "target": r.t, "x": r.x, "y": r.y, "hitlag": r.lag})
		elif r.shield and r.broke:
			events.append({"type": "shield_break", "target": r.t, "x": r.x, "y": r.y})
		elif r.shield:
			events.append({"type": "shield_hit", "attacker": r.a, "target": r.t, "x": r.x, "y": r.y, "damage": r.d,
				"hitlag": r.lag})
		else:
			events.append({"type": "hit", "attacker": r.a, "target": r.t, "x": r.x, "y": r.y, "part": r.part,
				"damage": r.shown, "kb": r.kb / 1000, "angle": r.angle, "hitlag": r.lag,
				"tumble": r.get("tumble", false), "move": r.move, "n": r.n, "tags": r.h.tags})
			if r.by != r.a:
				events[-1].by = r.by
	for i in n:
		var clank: int = _clank_lag[i] if i < _clank_lag.size() else 0
		if victim_lag[i] >= 0:
			fighters[i].hitlag = maxi(fighters[i].hitlag, maxi(victim_lag[i], clank))  # a hit inside a freeze never cuts it short
			if not took_hit[i]:  # armoured: still the attacker too, frozen as long as the one he hit
				fighters[i].hitlag = maxi(fighters[i].hitlag, attacker_lag[i])
		elif attacker_lag[i] >= 0:
			fighters[i].hitlag = maxi(attacker_lag[i], clank)
			fighters[i].sdi_wait = -1
	for a in n:  # written after every target, so the order they were applied in changes nothing
		if not took_hit[a] and not rebound_from[a].is_empty():
			fighters[a].rebound = rebound_from[a].rebound
	for k in n * 2:  # each fighter's own blow, then his thrown weapon's
		var a: int = k / 2
		var thrown: bool = k % 2 == 1
		var first: Dictionary = {}
		var on_shield := true  # a shield entry if every connection this frame was on a shield
		for r in found:
			if r.a == a and r.thrown == thrown and r.horn < 0 and not r.voided:
				on_shield = on_shield and r.shield
				if r.first and first.is_empty():
					first = r
		if not first.is_empty():
			fighters[a].stale = Combat.push_stale(fighters[a].stale, first.move, on_shield)
			if first.h.owed:
				fighters[a].resting = 0  # given
			if not thrown:
				fighters[a].hit_mask |= Fighter.QUEUED  # not set by a void record: that leaves nothing (the Fable audit's L2)
			elif first.ball >= 0:
				fighters[a].shot_mask |= Fighter.QUEUED  # six balls, one use of the move
		if thrown and found.any(func(r: Dictionary) -> bool: return r.thrown and r.a == a and not r.h.apart):  # a blast burns on
			var cling: int = fighters[a]._moves.get_move(fighters[a].shot).cling
			var on: int = found.find_custom(func(r: Dictionary) -> bool: return r.thrown and r.horn < 0 and r.a == a and not r.voided and not r.shield and not fighters[r.t].invincible())
			if cling >= 0 and on >= 0:
				events.append({"type": "shot_hit", "player": a, "x": fighters[a].shot_x, "y": fighters[a].shot_y})
				_pet_goes(a, cling)
				fighters[a].hook_x = found[on].t
			elif on >= 0 and fighters[a]._moves.get_move(fighters[a].shot).skewer >= 0 and fighters[a].pet_charge() >= Fighter.PET_FULL and fighters[found[on].t].kb_from == a + 1 and fighters[found[on].t].state in [Fighter.State.HITSTUN, Fighter.State.TUMBLE]:
				events.append({"type": "shot_hit", "player": a, "x": fighters[a].shot_x, "y": fighters[a].shot_y})
				_pet_goes(a, fighters[a]._moves.get_move(fighters[a].shot).skewer)
				fighters[a].shot_mask = Fighter.HIT_PLAYERS & ~(1 << found[on].t)
			else:
				_spend_shot(a, "shot_hit")
	Horns.met(self, found)


## The bit that says the blow of record r has met its target.
func _mark(r: Dictionary, also := 0) -> void:
	if r.voided and fighters[r.a]._moves.get_move(r.move).marks:  # a wall, a guard or a counter took the cut: nothing opens later
		also |= 1 << (r.t + Fighter.BLOCKED)
	if r.horn >= 0:
		Horns.mark(fighters[r.a], r.horn, r.t)
	elif r.thrown:
		fighters[r.a].shot_mask |= 1 << r.t
	else:
		fighters[r.a].hit_mask = (fighters[r.a].hit_mask & ~(1 << (r.t + Fighter.BLOCKED))) | (1 << r.t) | also | int(r.h.marked) << (r.t + Fighter.BLOCKED)


## Every blow on fighter t stops on his comrades' shields, from any side, and what they have taken grows; at its most they break.
func _wall_blow(found: Array[Dictionary], t: int, victim_lag: Array[int], attacker_lag: Array[int]) -> void:
	var g: Fighter = fighters[t]
	var mv: Moves.Move = g._now()
	for r in found:
		if r.t != t or r.voided:
			continue
		r.voided = true
		_mark(r)
		var lag: int = Combat.hitlag(r.d, r.h.hitlag, true, fighters.size(), false, false, tuning)
		victim_lag[t] = maxi(victim_lag[t], lag)
		if not r.thrown:
			attacker_lag[r.a] = maxi(attacker_lag[r.a], lag)
		g.caught = mini(g.caught + r.d / 100 * mv.wall_share / 100, mv.wall_most)
		events.append({"type": "wall", "player": t, "target": r.a, "x": r.x, "y": r.y})
	if g.caught >= mv.wall_most:
		g._start_special(mv.wall_break)


## Target t stands in his counter: blows from the front only stop there, and he goes on to the answer with the
## strongest of them. One from behind in the same frame beats it.
func _catch_blow(found: Array[Dictionary], t: int, victim_lag: Array[int], attacker_lag: Array[int]) -> void:
	var g: Fighter = fighters[t]
	var mv: Moves.Move = g._moves.get_move(g.move)
	var stop: int = mv.answer_stop
	var best: Dictionary = {}
	var spent: Dictionary = {}  # a thrown weapon that the cloak only swallows: there is nobody to seize
	for r in found:
		if r.t == t and (not mv.pockets or r.thrown):  # a sleeve takes only what flies
			if (r.a_x - g.x) * g.facing < 0:
				return
			if stop > 0 and r.thrown:
				spent = r
			elif best.is_empty() or r.d > best.d:
				best = r
	var seen: Dictionary = spent if best.is_empty() else best
	if seen.is_empty():
		return
	var lag: int = stop if stop > 0 else Combat.hitlag(best.d, best.h.hitlag, false, fighters.size(), false, false, tuning)
	for r in found:
		if r.t == t and (not mv.pockets or (r.thrown and not r.h.apart)):
			r.voided = true
			_mark(r)
			if not r.thrown:
				attacker_lag[r.a] = maxi(attacker_lag[r.a], lag)
	if stop == 0:
		victim_lag[t] = lag
	events.append({"type": "counter", "player": t, "target": seen.a, "x": seen.x, "y": seen.y})
	if best.is_empty():
		return
	g._start_special(mv.answer)
	g.caught = clampi(best.d / 100 * mv.answer_share / 100, mv.answer_least, mv.answer_most)
	if mv.pockets:
		g.sleeve = Fighter.SLEEVE_FRAMES
		g.sleeve_blow = g.caught
		g.caught = 0
	if stop > 0:  # he goes for the one who struck, whom nothing keeps out of reach then: not his getup's safe frames, nor a late throw
		g.hit_mask = 1 << best.a
		fighters[best.a].invuln = 0
		fighters[best.a].grab_immune = 0


## Target t's shield is before him in a move with a `guard`: it takes the blows of this step for half their damage and the move
## goes on. One from behind, or harder than it can take, goes through, and the others with it.
func _guard_blow(found: Array[Dictionary], t: int, victim_lag: Array[int], attacker_lag: Array[int]) -> void:
	var g: Fighter = fighters[t]
	var mv: Moves.Move = g._now()
	var best: Dictionary = {}
	for r in found:
		if r.t != t:
			continue
		if (r.a_x - g.x) * g.facing < 0 or r.d > mv.guard_most * 100:
			return
		if best.is_empty() or r.d > best.d:
			best = r
	if best.is_empty():
		return
	var lag: int = Combat.hitlag(best.d, best.h.hitlag, false, fighters.size(), false, false, tuning)
	for r in found:
		if r.t == t:
			r.voided = true
			_mark(r)
			if not r.thrown:
				attacker_lag[r.a] = maxi(attacker_lag[r.a], lag)
	victim_lag[t] = lag
	g.hit_mask |= Fighter.GUARDED
	g.resting = mv.guard_owed
	_credit(t, best.by)
	_extra(t, _shown(best.d) / 2, best.by)
	events.append({"type": "unbroken", "player": t, "target": best.by, "x": best.x, "y": best.y})


## The shield records on target t, in record order (MVP §5, §6.6): shield damage, the shield hitlag, shield SDI, and
## the kept shieldstun and push, or the break. Records after a break are void. Returns whether it broke.
func _resolve_shield_hits(found: Array[Dictionary], t: int, victim_lag: Array[int], attacker_lag: Array[int],
		rebound_from: Array[Dictionary]) -> bool:
	var target: Fighter = fighters[t]
	var n: int = fighters.size()
	var broken := false
	var kept: Dictionary = {}  # the record whose shieldstun and push he keeps: the largest shieldstun, the earlier on a tie
	for r in found:
		if r.t != t or not r.shield:
			continue
		_mark(r, 1 << (t + Fighter.BLOCKED) if (r.h.echo > 0 and fighters[r.a].ghost == 1 and not r.thrown) or fighters[r.a]._moves.get_move(r.move).marks else 0)
		if broken:
			r.voided = true
			continue
		var h: Moves.Hitbox = r.h
		r.parry = target.parrying()  # every hit of this frame in the window is parried (he leaves it after the loop)
		r.lag = Combat.hitlag(r.d, h.hitlag, true, n, false, true, tuning) + ((Fighter.PARRY_LAG_THROWN if r.thrown else Fighter.PARRY_LAG_DEFENDER) if r.parry else 0)
		victim_lag[t] = maxi(victim_lag[t], r.lag)
		if not r.thrown:
			attacker_lag[r.a] = maxi(attacker_lag[r.a], Combat.hitlag(r.d, h.hitlag, true, n, false, false, tuning)
				+ (Fighter.PARRY_LAG_ATTACKER if r.parry else 0))
		if r.parry:  # no shield damage, no break, no guard count (research [03] 1.6)
			var pside: int = signi(target.x - r.a_x)
			if pside == 0:
				pside = r.a_facing
			r.stun = Combat.shieldstun(r.d, r.kind, tuning, r.thrown)
			r.push = Combat.shield_push(r.d, r.kind, tuning, r.thrown) * pside
			r.rebound = -pside * Combat.shield_rebound(r.d, tuning)
			target.no_grab_from = r.a + 1  # this attacker may not grab him for 0.8 x the shieldstun (research [04] 1.4)
			target.no_grab_wait = Fighter.NO_GRAB_RATE * r.stun / 10
			if kept.is_empty() or r.stun > kept.stun:
				kept = r
			if not r.thrown and (rebound_from[r.a].is_empty() or r.stun > rebound_from[r.a].stun):
				rebound_from[r.a] = r
			continue
		target.shield_hp -= r.d * tuning.shield_damage / 100 * (100 + h.guard) / 100
		target.sdi_wait = 1
		target.sdi_buf = 0
		r.broke = target.shield_hp <= 0
		if r.broke:
			var bside: int = signi(target.x - r.a_x) if target.x != r.a_x else r.a_facing
			target.break_shield(Combat.shield_push(r.d, r.kind, tuning, r.thrown) * bside)  # the breaking hit's push carries him (decision 90)
			_credit(t, r.by)  # a KO from that push is the breaker's
			broken = true
			continue
		target.guard_hits = mini(target.guard_hits + 1, Fighter.GUARD_CANCEL)
		var side: int = signi(target.x - r.a_x)
		if side == 0:
			side = r.a_facing
		r.stun = Combat.shieldstun(r.d, r.kind, tuning, r.thrown)
		r.push = (h.push if h.push > 0 else Combat.shield_push(r.d, r.kind, tuning, r.thrown)) * side
		target.no_grab_from = r.a + 1  # this attacker may not grab him for 0.8 x (shieldstun + the 11-frame drop)
		target.no_grab_wait = Fighter.NO_GRAB_RATE * (r.stun + Fighter.SHIELD_DROP_FRAMES) / 10
		r.rebound = -side * Combat.shield_rebound(r.d, tuning)
		if kept.is_empty() or r.stun > kept.stun:
			kept = r
		if not r.thrown and (rebound_from[r.a].is_empty() or r.stun > rebound_from[r.a].stun):
			rebound_from[r.a] = r
	if not broken and not kept.is_empty():
		if kept.parry:
			target.parry(kept.stun, kept.push)
		else:
			target.block(kept.stun, kept.push)
	return broken


const MARKED_X := 70 * Fighter.SUB
const MARKED_Y := 60 * Fighter.SUB


## The grabs (research [04] 1.10 step 2): for each fighter, whom his grab box catches this frame, or -1. The
## nearest on its side; the box against a grounded target, half its radius against an airborne one; shields ignored.
func _find_grabs() -> Array[int]:
	var n: int = fighters.size()
	var out: Array[int] = []
	out.resize(n)
	out.fill(-1)
	for a in n:
		var f: Fighter = fighters[a]
		if not f.grabbing() or f.hitlag > 0:
			continue
		var by: Moves.Move = f._now()  # the special that catches, or null in a grab
		var b: PackedInt32Array = f._moves.grab.boxes[f.grab_kind if by == null else 0]  # a throw leaves its own number there
		if by == null and (f.state_frame < b[0] or f.state_frame > b[1]):
			continue
		if by != null and by.seize_go >= 0 and f._moves.get_move(by.seize_go).air_once and (f.air_used >> (by.seize_go - Moves.NAMES.size())) & 1 != 0:
			continue
		var reach: int = f.facing * signi(b[4])  # the side the box reaches: behind him for a pivot grab
		if by != null:
			reach = 0 if by.seize_under or by.seize_beneath or by.seize_above or by.seize_go >= 0 and f._moves.get_move(by.seize_go).stone_to >= 0 else f.facing  # 0: all round him
		if by != null and by.seize_blows and f.y > stage.floor_y:
			continue  # beside the stage or under it: he could only take him down with him
		var best_d := -1
		for t in n:
			var g: Fighter = fighters[t]
			if by != null and by.seize_marked:  # whose blow the cloak took: a dive from above, a swing from below him, one he has drifted past
				if (f.hit_mask >> t) & 1 != 0 and _grabbable(g, a) \
						and absi(g.x - f.x) <= MARKED_X and absi(g.y - f.y) <= MARKED_Y:
					out[a] = t
				continue
			if by != null and by.seize_blows and (f.hit_mask >> t) & 1 != 0:
				continue  # one blow or one catch in the whole move
			if by != null and by.seize_beneath and (f.ground == 0 or g.y - f.y < Fighter.HEIGHT / 2):
				continue
			if by != null and by.seize_above and f.y - g.y < Fighter.HEIGHT / 2:
				continue
			if t == a or _mates(a, t) or not _grabbable(g, a) or (reach != 0 and signi(g.x - f.x) == -reach) or ((g.y > f.y and (by == null or not by.seize_below)) if by == null or not by.seize_under else g.ground < 0) or (by != null and not by.seize_shield and (g.shielding() or g.parrying())):  # never from under his floor
				continue
			var tries: Array[PackedInt32Array] = []
			var r: int = b[6] * Fighter.SUB / (1 if g.ground >= 0 else 2)
			if by != null and by.seize_blows:
				tries = _open_to(by, hitboxes(a), g, 0)
			else:
				tries.append(PackedInt32Array([f.x + f.facing * b[3] * Fighter.SUB, f.y + b[5] * Fighter.SUB,
					f.x + f.facing * b[4] * Fighter.SUB, f.y + b[5] * Fighter.SUB, r]) if by == null else _seize_box(f))
			var hurts: Array[PackedInt32Array] = g.hurtboxes()
			if by != null and by.seize_blows and by.seize_shield and g.shielding():  # else the blow is spent on the bubble before it reaches him
				var c: Vector3i = g.shield_circle()
				hurts.append(PackedInt32Array([c.x, c.y, c.x, c.y, c.z, -1, 0]))
			if tries.any(func(box: PackedInt32Array) -> bool: return hurts.any(func(hurt: PackedInt32Array) -> bool: return Combat.touches(box, hurt))):
				var d: int = absi(g.x - f.x)
				if best_d < 0 or d < best_d:  # a tie keeps the lower player number
					best_d = d
					out[a] = t
	return out


## Where a special that catches does, as a hitbox: [ax, ay, bx, by, r]. While its first blow (id 0) is out it is where that
## blow is: the axe head on its way up hooks whom it meets, instead of hitting him.
static func _seize_box(f: Fighter) -> PackedInt32Array:
	var b: PackedInt32Array = f._now().seize_box
	if f.ground < 0 and not f._now().seize_air.is_empty():
		b = f._now().seize_air
	for h in f._now().hitboxes:
		if h.id == 0 and f.state_frame >= h.first and f.state_frame <= h.last:
			b = PackedInt32Array([h.x, h.y, h.x2, h.y2, h.r])
	if f._now().chain_go >= 0:  # the thrown chain runs out: as long as it is by now
		var part: int = clampi(f.state_frame - f._now().chain.x + 1, 0, f._now().chain_out)
		b = b.duplicate()
		b[2] = b[0] + (b[2] - b[0]) * part / f._now().chain_out
		b[3] = b[1] + (b[3] - b[1]) * part / f._now().chain_out
	return PackedInt32Array([f.x + f.facing * b[0] * Fighter.SUB, f.y + b[1] * Fighter.SUB,
		f.x + f.facing * b[2] * Fighter.SUB, f.y + b[3] * Fighter.SUB, b[4] * Fighter.SUB])


## Fighter g can be grabbed by player a: not out or respawning, lying, intangible or invincible, in a grab already,
## immune after a release or a throw, nor locked against a after blocking his hit.
func _grabbable(g: Fighter, a: int) -> bool:
	match g.state:
		Fighter.State.OUT, Fighter.State.RESPAWN, Fighter.State.KNOCKDOWN, Fighter.State.DOWN_DAMAGE, Fighter.State.BREAK_DOWN, Fighter.State.STUCK:
			return false
	return (not g.intangible() and not g.invincible() and g.partner == 0 and g.grab_immune == 0
		and not (g.no_grab_from == a + 1 and g.no_grab_wait > 0))


## After the hits (research [04] 1.10 steps 3 to 8): the catches (a grabber hit this frame lost his grab, and the
## fighter he reached takes 3 %; two grabs that catch each other clash), then each hold: the pummel's hit, the throw's
## release, the hold running out, and a hold broken by a hit.
func _resolve_grabs(catches: Array[int]) -> void:
	var n: int = fighters.size()
	for a in n:
		var t: int = catches[a]
		if t < 0:
			continue
		var f: Fighter = fighters[a]
		var g: Fighter = fighters[t]
		if catches[t] == a and t < a and not (_slams(g) and f.state == Fighter.State.GRAB):
			continue  # the clash below, settled on the lower player's turn
		if not f.grabbing():  # hit as his grab connected: the hit wins; caught himself, nothing (audit #11)
			if g.partner == 0 and f._move0 < 0 and (f.state == Fighter.State.HITSTUN or f.state == Fighter.State.TUMBLE):
				_extra(t, _shown(Fighter.GRAB_BREAK_DAMAGE))
			continue
		if _slams(f) and range(n).any(func(k: int) -> bool: return catches[k] == a and fighters[k].state == Fighter.State.GRAB):
			continue  # a plain grab beats the hand out of the cloak
		if catches[t] == a and g.grabbing() and not (_slams(g) and f.state == Fighter.State.GRAB):
			if a < t:  # grab against grab: 1 % each and both rebound
				var side: int = (signi(f.x - g.x) if f.x != g.x else -f.facing) if _slams(f) and _slams(g) else 0  # two hands: they reel apart
				for k: int in [a, t]:
					var h: Fighter = fighters[k]
					_extra(k, _shown(Fighter.GRAB_CLASH_DAMAGE))
					h.release(Fighter.GRAB_CLASH_FRAMES, side if k == a else -side, false)
				events.append({"type": "grab_clash", "attacker": a, "target": t, "x": (f.x + g.x) / 2,
					"y": f.y - Fighter.HEIGHT / 2})
			continue
		var launched: bool = (g.state == Fighter.State.HITSTUN or g.state == Fighter.State.TUMBLE) and g.state_frame == 0
		if g.partner != 0 or launched or not _grabbable(g, a):
			continue  # held by a lower player number this frame, or launched by this frame's hits (an older hitstun is
			# grabbable, MVP §2.4a, attack audit #10)
		_catch(a, t)
	for a in n:
		var f: Fighter = fighters[a]
		if not f.holding():
			continue
		var t: int = f.partner - 1
		var g: Fighter = fighters[t]
		if g.state != Fighter.State.HELD or g.partner != a + 1:  # launched out of his hold
			if f.state == Fighter.State.SPECIAL:
				f.partner = 0  # he goes on without him
			else:
				f.release(Fighter.RELEASE_FRAMES, 0, false)
			continue
		if f.state == Fighter.State.SPECIAL:
			_carry(a, t)
			continue
		_hold_at(f, g)
		if f.state == Fighter.State.THROW:
			if f.state_frame == f._moves.grab.throws[f.grab_kind][0] and f.hitlag == 0:
				_throw_release(a, t)
		elif f.state == Fighter.State.GRAB_PUMMEL and f.hit_mask == 0:
			_pummel_hit(a, t)
		elif g.hold <= 0 and g.state_frame >= Fighter.HOLD_MIN and f.hitlag == 0:
			var away: int = signi(g.x - f.x) if g.x != f.x else f.facing
			var air: bool = f.state != Fighter.State.GRAB_PUMMEL and (InputFrame.held(g._input, InputFrame.JUMP)
				or g._sy <= -Fighter.TILT_STICK)  # jump or up held: the air release (W Grab release)
			f.release(Fighter.RELEASE_FRAMES, 0, false)
			g.release(Fighter.RELEASE_FRAMES, away, air)
			g.grab_immune = Fighter.GRAB_IMMUNE
			events.append({"type": "release", "attacker": a, "target": t, "x": g.x, "y": g.y, "air": air})
	for t in n:  # a held fighter whose grabber was launched: let go, with the 3 %
		var g: Fighter = fighters[t]
		if g.state != Fighter.State.HELD:
			continue
		var f: Fighter = fighters[g.partner - 1] if g.partner > 0 else null
		if f == null or not f.holding() or f.partner != t + 1:
			_extra(t, _shown(Fighter.GRAB_BREAK_DAMAGE))
			var seized: bool = g.hold < Fighter.SEIZED / 2
			g.release(1 if seized else Fighter.RELEASE_FRAMES, signi(g.x - f.x) if f != null and not seized else 0, false)
			g.grab_immune = Fighter.GRAB_IMMUNE
	for f in fighters:  # a launched grabber or victim keeps no partner
		if f.partner != 0 and not f.holding() and f.state != Fighter.State.HELD:
			f.partner = 0


## He reaches for a fighter to slam him (the hand out of the cloak), with a special that the Stepping Stone is not.
func _slams(f: Fighter) -> bool:
	return f.state == Fighter.State.SPECIAL and f._now().seize_go >= 0 and f._moves.get_move(f._now().seize_go).stone_to < 0


## A grab's catch: he holds the target in front of him, facing him; the hold is 90 + 1.7 x his % frames.
func _catch(a: int, t: int) -> void:
	var f: Fighter = fighters[a]
	var g: Fighter = fighters[t]
	var by: Moves.Move = f._now()  # the special that caught him, or null
	var woke: bool = f.hit_mask & Fighter.WOKE != 0
	if by != null and by.seize_under:
		f.x = g.x
		f.y = g.y - Fighter.HEIGHT
	elif g.x != f.x and (by == null or not (by.seize_beneath or by.seize_above)):
		f.facing = signi(g.x - f.x)
	if by == null:
		f._enter(Fighter.State.GRAB_HOLD)
	else:
		if f._moves.get_move(by.seize_go).stone_to >= 0:
			_stone(f, g, by)
		else:
			if not by.seize_marked:
				f.caught = 0  # his own reach: no blow to give back
			var had: int = f.hit_mask & Fighter.HIT_PLAYERS if by.seize_blows else 0  # whom the leap struck, the fall with the caught one leaves alone
			f._start_special(by.seize_go)
			f.hit_mask |= had
			if by.chain_go >= 0:
				f.charge = clampi((absi(g.x - f.x) / Fighter.SUB - CHAIN_IN) / 5, 0, 12)
		if by.seize_damage > 0:
			_extra(t, _shown(by.seize_damage * 100), a)
	if by != null and by.rung and not woke:
		f.wake()  # a catch strikes too
	f.partner = t + 1
	f.vx = 0
	g._enter(Fighter.State.HELD)
	g.ledge = -1
	if not g._moves.cools:
		g.sleeve = 0
	g.partner = a + 1
	g.hold = Fighter.HOLD_BASE + g.percent * 17 / 10 if by == null else Fighter.SEIZED
	g.hold_armour = 0
	g.vx = 0
	g.vy = 0
	g.kb_speed = 0
	g.rebound = 0
	g.stun = 0
	if g.ground < 0:  # caught in the air: what a landing gives back (attack audit #1)
		g.jumps_left = g._t.air_jumps
		g.dodged = 0
		g.ledge_grabs = 0
		g.airtime = 0
		g.fast_fall = 0
		g.boost = 0
		g.short_hop = 0
		g.top_fall = 0
	if by == null:
		_hold_at(f, g)
	else:
		g.facing = -f.facing
	_credit(t, a)  # not _struck: a catch is no launch for the kill check or the trade rule
	events.append({"type": "grab", "attacker": a, "target": t, "x": g.x, "y": g.y - Fighter.HEIGHT / 2})
	if by != null and by.chain_go >= 0:
		f.air_used &= ~(1 << (by.id - Moves.NAMES.size()))  # he has it still: a catch on his way home must not be the end of both
		events.append({"type": "chain", "player": a, "x": g.x, "y": g.y - Fighter.HEIGHT / 2, "foe": t})


const CHAIN_IN := 58  # px: one the chain caught farther off than this is drawn in for a frame more for every 5
const STONE_DOWN := 30 * Fighter.SUB      # the Stepping Stone lowers him this far at most
const STONE_SHOULDER := 30 * Fighter.SUB  # his shoulder, over his feet
const STONE_LIFT := 35                    # px it takes the climber higher than his climb would have
const STONE_BOOT := 10                    # px the boot lifts him at least


## The Stepping Stone begins: the two will change places. Where he will stand (hook_x, hook_y: on the other's shoulder,
## once that one is as low as he goes) and how far the boot then lifts him (charge).
func _stone(f: Fighter, g: Fighter, by: Moves.Move) -> void:
	var climb := 0  # what is left of it, sub-px
	for k in by.movement.size():
		if by.along[k] > 0:
			var m: Vector3i = by.movement[k]
			climb += by.along[k] * (m.y - maxi(f.state_frame, m.x - 1)) * (Fixed.isin(f.hook_angle) if f.state_frame >= m.x else 10000) / 10000
	var low: int = g.y + STONE_DOWN
	if g.y <= stage.floor_y and g.x >= stage.floor_left and g.x <= stage.floor_right:
		low = mini(low, stage.floor_y)
	f.ground = -1
	f._start_special(by.seize_go)
	f.hook_x = g.x
	f.hook_y = low - STONE_SHOULDER
	f.charge = maxi(climb / Fighter.SUB + STONE_LIFT - maxi(f.y - f.hook_y, 0) / Fighter.SUB, STONE_BOOT)


## A special holds the fighter it caught: it takes him along, brings him to where he belongs over its carry frames and
## lets go of him on the last.
func _carry(a: int, t: int) -> void:
	var f: Fighter = fighters[a]
	var g: Fighter = fighters[t]
	var mv: Moves.Move = f._now()
	if f.hitlag > 0 or f.state_frame == 0:
		return
	var left: int = mv.carry.y - f.state_frame + 1
	var on: bool = f.state_frame >= mv.carry.x
	var px: int = g.x
	var py: int = g.y
	if mv.stone_to >= 0:
		if on:
			g.y += (f.hook_y + STONE_SHOULDER - g.y) / left
	elif mv.carry_hang > 0:
		_hang(f, g, maxi(mv.carry_hang - f.state_frame + 1, 1))
	else:
		g.x += f.x - f._x0
		g.y += f.y - f._y0
		var late: int = f.charge if mv.wait >= 0 else 0  # frames he will stand still yet
		var ahead: int = -f.facing if mv.turn >= 0 and f.state_frame >= mv.turn else f.facing  # the way he faced at its start
		var short := 0  # what the floor lacks for the farthest point; off its ends there is none to keep to
		if mv.carry_inside and f.x >= stage.floor_left and f.x <= stage.floor_right:
			var room: int = stage.floor_right - f.x if ahead > 0 else f.x - stage.floor_left
			for p in mv.carry_at:
				short = mini(short, room - p.y * Fighter.SUB)
		for p in mv.carry_at:
			if f.state_frame <= p.x:
				var first: bool = p == mv.carry_at[0]
				var on_by: int = (f.x + ahead * (p.y * Fighter.SUB + (0 if first else short)) - g.x) / (p.x - f.state_frame + 1 + late)
				g.x += ahead * maxi(on_by * ahead, mv.carry_step * Fighter.SUB) if first and mv.carry_step > 0 else on_by
				g.y += (f.y + p.z * Fighter.SUB - g.y) / (p.x - f.state_frame + 1 + late)
				break
	if py <= stage.floor_y and px >= stage.floor_left and px <= stage.floor_right and f.y > stage.floor_y:
		g.x = clampi(g.x, stage.floor_left, stage.floor_right)  # a man over the stage is not pulled off it to one under it,
	elif mv.carry_inside and px >= stage.floor_left and px <= stage.floor_right:
		g.x = clampi(g.x, stage.floor_left, stage.floor_right)
	if py <= stage.floor_y and g.x >= stage.floor_left and g.x <= stage.floor_right:
		g.y = mini(g.y, stage.floor_y)  # nor down through it
	g._push_out_of_main_platform(stage, px, py, false)
	g.ground = -1
	for k in stage.platforms.size() + 1:
		if g.y == stage.surface_y(k) and stage.on_surface(k, g.x):
			g.ground = k
			g.airtime = 0
	if f.state_frame in mv.carry_hits:
		var dealt: int = _hurt(t, _shown(mv.carry_hit * 100))
		_credit(t, a)
		events.append({"type": "pummel", "attacker": a, "target": t, "x": g.x, "y": g.y - Fighter.HEIGHT / 2, "damage": dealt, "hitlag": 0})
	if left > 1 and not (on and mv.on_land >= 0 and f.y > stage.floor_y):  # past the floor's height without landing he takes nobody along
		return
	if not mv.slam.is_empty():
		_launch(a, t, mv.slam, maxi(mv.slam[2], f.caught - mv.carry_hits.size() * mv.carry_hit) * 100, mv.slam_lag if g.ground >= 0 or mv.carry_hang > 0 else 0, 0)
		if mv.on_hit >= 0:
			f._start_special(mv.on_hit)
		return
	if mv.carry_damage > 0:
		_extra(t, _shown(mv.carry_damage * 100), a)
	f.partner = 0
	f.hit_mask |= 1 << t  # he has had his damage: the move that let him go does not strike him as well
	g.release(1, 0, false)
	g.grab_immune = Fighter.GRAB_IMMUNE
	events.append({"type": "let_go", "attacker": a, "target": t, "x": g.x, "y": g.y - Fighter.HEIGHT / 2, "stone": mv.stone_to >= 0})


## He has landed with the one he caught in the air, in a move that carries nobody: before its first blow is tried that one
## stands free where the blow falls, or as near to there as the floor goes.
func _set_down(f: Fighter) -> void:
	if f.partner == 0 or f.state != Fighter.State.SPECIAL or f.ground < 0 or f._now().carry != Moves.NONE:
		return
	var g: Fighter = fighters[f.partner - 1]
	f.partner = 0
	if g.state != Fighter.State.HELD:
		return
	g.x = clampi(f.x + f.facing * f._now().hitboxes[0].x * Fighter.SUB, stage.surface_end(f.ground, -1), stage.surface_end(f.ground, 1))
	g.y = f.y
	g.ground = f.ground
	g.release(1, 0, false)


## One hangs right under the other `left` frames from now: a foe who is lower comes up to him. One who is nearer is never pressed
## down, into a floor or out of the world: he goes up himself, if he is in the air.
func _hang(f: Fighter, g: Fighter, left: int) -> void:
	g.x += (f.x - g.x) / left
	var near: int = f.y + Fighter.HEIGHT - g.y
	if near < 0:
		g.y += near / left
	elif f.ground < 0:
		var py: int = f.y
		f.y -= near / left
		f._push_out_of_main_platform(stage, f.x, py, false)


## The held fighter is HOLD_X in front of his grabber, facing him, at his height: on his ground, or in the air past
## its end, so a release there drops him instead of snapping him onto the stage.
func _hold_at(f: Fighter, g: Fighter) -> void:
	g.x = (f._x0 if f.state == Fighter.State.THROW and f.stepping_past() else f.x) + f.facing * Fighter.HOLD_X * Fighter.SUB
	g.y = f.y
	g.ground = f.ground if f.ground >= 0 and stage.on_surface(f.ground, g.x) else -1
	g.facing = -f.facing


## The pummel's one hit (research [04] 1.6): its damage, and its hitlag on both. It goes stale as a move does, with
## an id of its own (Moves.GRAB_NAMES).
func _pummel_hit(a: int, t: int) -> void:
	var f: Fighter = fighters[a]
	var g: Fighter = fighters[t]
	var pm: PackedInt32Array = f._moves.grab.pummel
	f.hit_mask = 1 << t  # his bit: bit 0 is player 0's, which made player 0 look already hit by himself
	var d: int = Combat.staled(pm[0] * 100, Combat.stale_factor(f.stale, f._moves.grab_id, false))
	f.stale = Combat.push_stale(f.stale, f._moves.grab_id, false)
	var shown: int = _hurt(t, _shown(d))
	_credit(t, a)
	var lag: int = Combat.hitlag(d, pm[2], false, fighters.size(), false, true, tuning)
	f.hitlag = lag
	g.hitlag = lag
	events.append({"type": "pummel", "attacker": a, "target": t, "x": g.x, "y": g.y - Fighter.HEIGHT / 2,
		"damage": shown, "hitlag": lag})


## The throw lets go (research [04] 1.7): its damage, and a launch by its angle from the thrower's facing, with his
## weight and no hitlag. He can't be grabbed for 60 frames. Each throw goes stale as a move does, with an id of its
## own (Moves.GRAB_NAMES): the damage by the whole factor, the knockback by 0.3 of it, as a hit's.
func _throw_release(a: int, t: int) -> void:
	var f: Fighter = fighters[a]
	var w: PackedInt32Array = f._moves.grab.throws[f.grab_kind]
	var id: int = f._moves.grab_id + 1 + f.grab_kind
	var s: int = Combat.stale_factor(f.stale, id, false)
	f.stale = Combat.push_stale(f.stale, id, false)
	if w[9] != 0:
		var g: Fighter = fighters[t]
		g.x = f.x + f.facing * w[9] * Fighter.SUB
		g.ground = f.ground if f.ground >= 0 and stage.on_surface(f.ground, g.x) else -1
	_launch(a, t, w, w[2] * 100, 0, f.grab_kind, s)


## He lets go of the fighter he holds with a throw's row `w`, its damage `raw` before the stale factor `s`; both freeze
## for `lag`.
func _launch(a: int, t: int, w: PackedInt32Array, raw: int, lag: int, kind: int, s := 100000) -> void:
	var f: Fighter = fighters[a]
	var g: Fighter = fighters[t]
	var d: int = Combat.staled(raw, s)
	var p: int = g.percent + d
	var force: int = Combat.force(f.percent, f._t, g.percent, g._t, false, f.powered())
	var shown: int = _hurt(t, _shown(d))
	f.partner = 0
	g.partner = 0
	var side: int = signi(g.x - f.x) if g.x != f.x else f.facing
	var kb: int = Combat.knockback(p, Combat.kb_damage(raw, s), w[5], w[4], false, force, g._t)
	var angle: int = Combat.world_angle(Combat.launch_angle(w[3], kb, g.ground >= 0), Moves.Flip.F, f.facing, side)
	if g.powered():  # it hurts him, and he stands where he is let go
		kb = 0
		g.release(1, 0, false)
		_credit(t, a)
	else:
		g.hitlag = lag
		f.hitlag = maxi(f.hitlag, lag)
		g.sdi_mult = 100
		g.take_hit(kb, angle, a + 1, -side, lag)
		_struck(t, a)
	g.grab_immune = Fighter.GRAB_IMMUNE
	events.append({"type": "throw", "attacker": a, "target": t, "dir": kind, "x": f.x - f.facing * 8 * Fighter.SUB,
		"y": f.y, "damage": shown, "kb": kb / 1000, "angle": angle, "facing": f.facing,
		"tumble": g.state == Fighter.State.TUMBLE})


## Damage as shown: the 1v1 x1.2.
func _shown(d: int) -> int:
	return d * 12 / 10 if fighters.size() == 2 else d


## Fighter i's hitboxes out now, in file order: [ax, ay, bx, by, r, n], sub-pixels, world space (MVP §5).
## A capsule from the centre now to its second centre (stretched), to its centre on the previous frame (the
## sweep), or to itself (a circle). n is its index in Move.hitboxes. A stretched one that changed since the previous frame
## comes with two more of the same n: the ways its two ends went.
func hitboxes(i: int) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	var f: Fighter = fighters[i]
	if f.move < 0 or not f.attacking():
		return out
	var mv: Moves.Move = f._moves.get_move(f.move)
	if mv == null:
		return out
	var sweeps: bool = f._move0 == f.move and f.facing == f._facing0 and (f.state_frame == f._f0 or f.state_frame == f._f0 + 1)
	for n in mv.hitboxes.size():
		var h: Moves.Hitbox = mv.hitboxes[n]
		if f.state_frame < h.first or f.state_frame > h.last or not (h.plain or f.box_on(h)):
			continue
		if h.floor_at > 0 and (f.ground < 0 or not stage.on_surface(f.ground, f.x + h.floor_at * f.facing * Fighter.SUB)):
			continue
		var more: int = h.r * h.grow * mini(f.charge, tuning.charge_max) * Fighter.SUB / (100 * tuning.charge_max)
		var ax: int = f.x + f.facing * (h.x * Fighter.SUB + more)
		var ay: int = f.y + h.y * Fighter.SUB
		var bx: int = f.x + f.facing * (h.x2 * Fighter.SUB + more)
		var by: int = f.y + h.y2 * Fighter.SUB
		var was: Moves.Hitbox = _out_on(f, mv, h.id, f._f0) if sweeps and h.grow == 0 else null  # a blast hangs in the air: nothing to sweep
		if was == null:
			out.append(PackedInt32Array([ax, ay, bx, by, h.r * Fighter.SUB + more, n]))
			continue
		var px: int = f._x0 + f._facing0 * was.x * Fighter.SUB
		var py: int = f._y0 + was.y * Fighter.SUB
		var circle: bool = h.x2 == h.x and h.y2 == h.y and was.x2 == was.x and was.y2 == was.y
		if circle:
			if absi(px - ax) <= SWEEP_MAX and absi(py - ay) <= SWEEP_MAX:
				bx = px
				by = py
		out.append(PackedInt32Array([ax, ay, bx, by, h.r * Fighter.SUB, n]))
		if circle or was == h:  # the same entry only goes with his body: no gap that a body fits in
			continue
		var qx: int = f._x0 + f._facing0 * was.x2 * Fighter.SUB
		var qy: int = f._y0 + was.y2 * Fighter.SUB
		if absi(qx - ax) + absi(qy - ay) + absi(px - bx) + absi(py - by) < absi(px - ax) + absi(py - ay) + absi(qx - bx) + absi(qy - by):
			var sx: int = px  # its ends are written the other way round
			var sy: int = py
			px = qx
			py = qy
			qx = sx
			qy = sy
		var tx: int = f.x - f._x0  # his own way does not count against the blade's
		var ty: int = f.y - f._y0
		if (maxi(maxi(absi(px + tx - ax), absi(py + ty - ay)), maxi(absi(qx + tx - bx), absi(qy + ty - by))) <= SWEEP_LINE
				and absi(tx) <= SWEEP_MAX and absi(ty) <= SWEEP_MAX):
			out.append(PackedInt32Array([px, py, ax, ay, h.r * Fighter.SUB, n]))
			out.append(PackedInt32Array([qx, qy, bx, by, h.r * Fighter.SUB, n]))
	return out


## The entry with this id that was out on move frame `at`, the previous one, or null: also when it counts only where he then was not.
static func _out_on(f: Fighter, mv: Moves.Move, id: int, at: int) -> Moves.Hitbox:
	for h in mv.hitboxes:
		if h.id == id and at >= h.first and at <= h.last and (h.plain or (f.box_on(h) and (h.place < 0 or h.place == int(f._ground0 < 0)))):
			return h
	return null


## -1 while the fight goes on (always with one fighter), the index of the last fighter with Lives, or -2 when
## the last ones lost their last Lives on the same frame (a draw, or a decider: tied()). With a time limit
## (time_frames), from that frame on: whoever has the most Lives, then the least damage (a Time match: the highest
## score); -2 if those are level too. With teams (rules.teams) the fight goes on while two teams have Lives, and the
## winner is the lowest fighter with Lives of the team left or ahead. No state of its own: it reads the saved `frame`,
## so a rollback and the checksum are as before.
func winner() -> int:
	if fighters.size() < 2:
		return -1
	if _sides_in() < 2:
		return _first_of(_leaders())
	return _ahead() if timed_out() else -1


## How many sides (fighters, or teams) still have Lives.
func _sides_in() -> int:
	var seen := 0
	var n := 0
	for i in fighters.size():
		if fighters[i].lives > 0 and (seen >> _side(i)) & 1 == 0:
			seen |= 1 << _side(i)
			n += 1
	return n


## True once the time limit has ended a match that two sides were still in.
func timed_out() -> bool:
	return time_frames > 0 and frame >= time_frames and _sides_in() >= 2


## The sides in the lead, of those with Lives: by the most Lives, then the least damage, a team's fighters summed;
## in a Time match by the score. One side, or the several that are level.
func _leaders() -> PackedInt32Array:
	var sums := PackedInt64Array()
	sums.resize(MatchRules.SEATS)
	var seen := 0
	for i in fighters.size():
		var f: Fighter = fighters[i]
		if f.lives > 0:
			seen |= 1 << _side(i)
			sums[_side(i)] += score[i] if rules.mode == MatchRules.Mode.TIME else f.lives * 1000000 - mini(f.percent, 999999)
	var out := PackedInt32Array()
	for s in sums.size():
		if (seen >> s) & 1 != 0 and (out.is_empty() or sums[s] >= sums[out[0]]):
			if not out.is_empty() and sums[s] > sums[out[0]]:
				out.clear()
			out.append(s)
	return out


## The lowest fighter with Lives of the one side in `sides`; -2 with none or several.
func _first_of(sides: PackedInt32Array) -> int:
	for i in fighters.size():
		if sides.size() == 1 and fighters[i].lives > 0 and _side(i) == sides[0]:
			return i
	return -2


## Who is ahead when the time runs out; -2 when two sides share the lead.
func _ahead() -> int:
	return _first_of(_leaders())


## When winner() is -2: the fighters who share it, for a decider (rules.sudden with these as rules.seats). The time
## ran out: those with Lives of the sides level in the lead. The last ones fell on one frame: those. Else none.
func tied() -> PackedInt32Array:
	var out := PackedInt32Array()
	if winner() != -2:
		return out
	var lead: PackedInt32Array = _leaders()
	var last := -1
	for f in fighters:
		last = maxi(last, f.out_frame)
	for i in fighters.size():
		if (fighters[i].lives > 0 and _side(i) in lead) if timed_out() else fighters[i].out_frame == last:
			out.append(i)
	return out


## One fighter per ledge: the newest grab keeps it and pushes the holder off (ledge trump).
## Grabs on the same frame: whoever was hit longer ago keeps it, and of those level in that too, the frame number picks one.
func _resolve_ledges() -> void:
	for l in 2:
		var level: Array[Fighter] = []
		for f in fighters:
			if f.state != Fighter.State.LEDGE_HANG or f.ledge != l:
				continue
			if not level.is_empty():
				var k: Fighter = level[0]
				if f.state_frame > k.state_frame or (f.state_frame == k.state_frame and f.hit_frame > k.hit_frame):
					continue
				if f.state_frame < k.state_frame or f.hit_frame < k.hit_frame:
					level.clear()
			level.append(f)
		if level.is_empty():
			continue
		var keeper: Fighter = level[frame % level.size()]
		for f in fighters:
			if f != keeper and f.state == Fighter.State.LEDGE_HANG and f.ledge == l:
				f.trumped(stage)


func _t_save_state() -> PackedInt64Array:
	var size: int = Fighter.FIELDS.size()
	var out := PackedInt64Array()
	out.resize(HEADER + fighters.size() * size)
	out[0] = frame
	out[1] = rng.state
	out[2] = fighters.size()
	for i in STATE.size():
		out[3 + i] = get(STATE[i])
	for i in fighters.size():
		fighters[i].write_state(out, HEADER + i * size)
	if rules.mode == MatchRules.Mode.TIME:  # the score, after the fighters: any other match's state is as it always was
		for s in score:
			out.append(s)
	return out


func _t_load_state(src: PackedInt64Array) -> void:
	assert(src[2] == fighters.size(), "state is for a different player count")
	frame = src[0]
	_place_platforms(maxi(frame - 1, 0))  # where the step that made this state left it: a CPU looks before the next one moves it
	rng.state = src[1]
	for i in STATE.size():
		set(STATE[i], src[3 + i])
	events = []
	for i in fighters.size():
		fighters[i].read_state(src, HEADER + i * Fighter.FIELDS.size())
		if not lines.is_empty():
			_dress(i, fighters[i].lives)
	if rules.mode == MatchRules.Mode.TIME:
		for i in fighters.size():
			score[i] = src[HEADER + fighters.size() * Fighter.FIELDS.size() + i]
	if rules.sudden:
		_shrink_blast()  # the stage is not saved: its lines follow the frame


## FNV-1a over 32-bit words of the state. Peers compare this to catch desyncs (§8.3).
func checksum() -> int:
	var h: int = FNV_OFFSET
	for v in save_state():
		h = ((h ^ (v & MASK)) * FNV_PRIME) & MASK
		h = ((h ^ ((v >> 32) & MASK)) * FNV_PRIME) & MASK
	return h


func step(inputs: PackedInt32Array) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_step(inputs)
	preload("res://view/_probe.gd").add("sim.step", Time.get_ticks_usec() - _t0)


func _judge() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__judge()
	preload("res://view/_probe.gd").add("sim._judge", Time.get_ticks_usec() - _t0)


func save_state() -> PackedInt64Array:
	var _t0 := Time.get_ticks_usec()
	var _r: PackedInt64Array = _t_save_state()
	preload("res://view/_probe.gd").add("sim.save_state", Time.get_ticks_usec() - _t0)
	return _r


func load_state(src: PackedInt64Array) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_load_state(src)
	preload("res://view/_probe.gd").add("sim.load_state", Time.get_ticks_usec() - _t0)
