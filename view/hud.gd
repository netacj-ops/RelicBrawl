class_name Hud
extends CanvasLayer
## The HUD (MVP §2.5, §11 Track D): the fighters' heads, numbers and stock signs along the bottom, the winner banner, the key hint, the
## off-screen arrows, short messages, load errors and the F1 overlay's text. Its own CanvasLayer, so the screen
## shake never moves it. Draws in view px (960 x 540); main.gd sets the fields every frame.

const VIEW := Vector2(960, 540)
const WORLD_SCALE := 2.0  # view px per world px (main.gd VIEW_SCALE)
const CARD_HEAD := 26  # the online card's heading, in Cinzel
const CARD_ROOM := 540.0  # and the width it has on the 600 px plate
## The hint's second line; the first is player 1's controls (Bindings.hint), the third the gamepads (pad_hint).
const DEV_KEYS := "F2 freeze   . step   F4 tuning   F5 reload   F7 players   "  # the developer's: a release build has none (style audit #5; F7 there only after a win)
const DEBUG_KEYS := "F1 boxes   " + DEV_KEYS + "F6 CPU   F9 pad stick jump   F11 full screen   Esc pause   Enter restart"
const ONLINE_KEYS := "F1 boxes   F8 sound and controls   F9 pad stick jump   F11 full screen   Esc leave"  # online F2, the period and F4 to F7 do nothing
const WEB_CLICK := "   (click the game first)"  # a browser sends the mouse and the pads only to a page that was clicked
const RED := Color(0.95, 0.12, 0.08)
const MAROON := Color(0.42, 0.0, 0.06)
const METER := Vector2(176, 58)
## The fight display (the owner's pick A, 23 Dec 2026: no frames): made by tools/art/ui/hud_busts.py, drawn 1:1.
const BUST := "res://art/ui/portraits/hud/%s_head.png"  # 3 cells: his head and shoulders, the blood on them, grey
const STOCK := "res://art/ui/portraits/hud/%s_sign.png"  # 3 cells: his stock sign, and its two halves
const BUST_SIZE := Vector2(100, 66)
const SIGN := 22.0
const SIGN_STEP := 20.0
const BLADE: Texture2D = preload("res://art/ui/fx/hud_blade.png")
const WHIRL: Texture2D = preload("res://art/ui/fx/hud_whirl.png")  # 2 cells of 7 x 12: one he has, one he spent
const FIGURE_ART: Texture2D = preload("res://art/ui/fx/hud_figures.png")
const FIGURES := "0123456789.%+-×HPNDRTSOU"
const FIGURE_STEPS := [  # how far each figure steps on, large (40 px) and small (20 px)
	[26, 16, 24, 22, 25, 21, 25, 22, 25, 25, 10, 30, 20, 15, 16, 35, 26, 34, 33, 30, 27, 23, 35, 33],
	[13, 8, 13, 11, 13, 11, 13, 11, 13, 13, 5, 15, 9, 8, 8, 16, 13, 17, 16, 14, 14, 11, 18, 16]]
const CROWN := 31.0  # view px his head and name stand over his card
## From six fighters on the cards are narrow: the name over the whole of it, his head at its edge, the number beside it.
const TIGHT := 5  # the most the wide cards have room for
const TIGHT_CROWN := 47.0
const TIGHT_HEAD := -24.0
const TIGHT_NUMBER := 46.0  # where the number starts; "100%" shrinks into what the next man's shoulders leave
const TIGHT_NAME := 13
const NAME_SIZE := 14
const NAME_EDGE := 5  # the dark edge about a card's name, as the numbers have (the letters' own is 3)
const NAME_X := 70.0  # where his name starts on the card; it ends before the next card's head
const BLOODY := 100000  # his percent from which he bleeds
const SHAKE_FRAMES := 12

static var dev := OS.is_debug_build()  # F2, the period, F4 and the online ping line: an exported release has none; tests flip it
const TAG_SIZE := 11  # the name tag's font size: very small, as asked
const RESPAWN_HEADROOM := 36.0  # world px over a respawning head: his tag (~22) and a 12 px (24 view px) margin
const TAG_LIFT := 24.0  # view px from the top of his body box to the tag's point: clear of the head in tall poses (the Ronin's fall)
## The reacting HUD (VFX_KO_SPEC_v2 §7, decisions 34, 35, 119): each a look the owner samples, so each has a switch.
const STOCK_LOSS := true  # a lost stock pales, drops and fades; the card nudges (35)
const KO_GLINT := true  # a glint on the card of whoever scored the KO (34)
const CARD_FADE := true  # a card fades while a fighter stands behind it (119)
const LOST_PALE := 6  # sim frames the lost stock pales before it breaks
const LOST_FRAMES := 20  # then its halves fall and fade out over the other 14
const NUDGE_FRAMES := 8  # the card's 2 px nudge eases back over these
const FX := "res://art/ui/fx/%s"  # pixelfx sheets: <name>.png, cells in a row, <name>.json gives the count and size
const FX_ALPHA := 0.4
const FX_FRAMES := 5  # sim frames per cell: the sheets' 90 ms
const BURST_SCALE := 0.5  # the burst sheet is 112 px wide; over a 22 px sign at full size it reads loud
const FADED := 0.45  # a card's alpha with a fighter behind it
const NEVER := -(1 << 30)
## Match flow and the meter's feel (decisions 45, 46, 120, 123, 124): each a look the owner samples, so each has a switch.
const COUNTDOWN := true  # 3, 2, 1, GO from the sim's start_left (45)
const COUNT_EMBER := true  # the ember sheet behind each numeral; drop it if the sample reads loud
const GAME_BEAT := true  # "GAME" 12 frames after the final KO, the winner's name 30 after (46); off: the old band
const GAME_AT := 12
const NAME_AT := 42
const RESULTS_AT := 150  # game_age as the results open (view/main.gd RESULTS_AT): the cards have faded out by then, so none shows through them
const BEAT_OUT := 12  # ticks the GAME beat fades out over as the results fade in, not cut in one frame
const POP := 0.25  # a numeral or GAME pops in at 1.25x and settles to 1.0 over POP_FRAMES
const POP_FRAMES := 8
const PERCENT_FEEL := true  # the meter's pop and shake grow with the hit; the tenths and % sign smaller (120)
const LAST_STOCK_PULSE := true  # his blade pulses on the last stock (124)
const PULSE_FRAMES := 40
## What the screen tells besides (the Smash gaps, smash/PLAN.md part 5): each behind its one switch.
const LENS := true  # a fighter off screen shows in a round lens at the edge, his own drawing at half size; false: the old arrow
const LENS_IN := 56.0  # view px the lens's centre keeps inside the screen's edge (28 px of the 480 x 270 screen)
const LENS_TOP := 90.0  # and from the top edge while the clock or the corner's words stand there: its big ring clears both
const LENS_R := 44.0  # its radius at the screen's edge (22)
const LENS_R_FAR := 28.0  # and at the blast line (14)
const LENS_WARN := 0.75  # of the way to the blast line: from here its ring is RED, thicker and edged in white (seat 1's own colour is a red)
const LENS_SCALE := 0.5
const RING := 2.0  # the ring's width in view px, and with the warning on
const RING_WARN := 6.0
const LENS_TAG := 16.0  # view px under the lens that his tag takes
const TALLY := true  # one on one with stocks: after a KO both stock rows show mid-screen for a moment
const TALLY_IN := 6  # sim frames it comes in over, is held, goes out over
const TALLY_HOLD := 48
const TALLY_OUT := 12
const TALLY_ALPHA := 0.8
const TALLY_Y := 192.0  # view px (96 of the screen's)
const RULES := true  # the cards read the match's rules (Sim.rules): score, HP, team colours; false: stocks, % and his own colour always
const WIN_DOTS := true  # a set's wins (`wins`) as small gold dots under the card
const DECIDER_BAND := true  # a decider: a soft dark band from the screen's edge to a blast line that has come inside it
const BAND_ALPHA := 0.35
const MODE_TIME := 1  # MatchRules.Mode by number: the HUD runs on a sim without rules too
const MODE_STAMINA := 2
## The meter's colour ramp at 0, 60, 110, 160 and 300 %: white, gold, ember, red, maroon (Ultimate's, warmer).
const RAMP: Array[Color] = [Color.WHITE, Color("ecc46e"), Color("e07a3c"), RED, MAROON]
const RAMP_AT: Array[int] = [0, 60000, 110000, 160000, 300000]

var sim: Sim
var colours: Array[Color] = []
var labels := PackedStringArray()  # "P1", "CPU FIGHT", ...
var tags := PackedStringArray()  # the name over each fighter's head (view/player_names.gd), "CPU" for a bot
var bots: Array[bool] = []  # who is a CPU (ResultsScreen.fighter_name)
var hint := false
var results := false  # the results screen is up (view/results_screen.gd): no winner band then
var _results_for := 0  # ticks the results have been up: the GAME beat fades out over BEAT_OUT
var debug := false  # the F1 overlay is on: the hint shows the keys and the dev keys too
var pad_hint := ""  # the hint's third line: who holds which gamepad, or how to join
var lobby := false  # online, no match yet: the fight behind the lobby is not the picked one, so its cards stay away
var online := false  # the second line is ONLINE_KEYS then
var errors := PackedStringArray()
var overlay := PackedStringArray()  # the F1 text, top left
var banner := ""  # online: the lobby's, a stalled match's or the ending's lines, mid-screen
var after_win := ""  # the keys under the winner's name (the old band, GAME_BEAT off)
var gone := Callable()  # func(i) -> true while the finishing blow shows fighter i instead (view/finisher.gd): no tag, no arrow
var game_age := -1  # sim frames since the final KO, once the win stands (main.gd); -1 = none
var corner := ""  # online: the room's code (a debug build adds ping and rollback), top right
var world := Transform2D(0.0, Vector2(WORLD_SCALE, WORLD_SCALE), 0.0, Vector2.ZERO)  # world px to view px: the camera's (main.gd)
var shown := Callable()  # func(i) -> where fighter i is drawn, world px (main.gd: eased online); unset: his sim position
var raised := Callable()  # func(i) -> world px his drawing stands over a man's height: his tag goes up with it (main.gd _raised); unset: 0
var shake := Vector2.ZERO  # the screen shake in view px that `world` carries (main.gd _look): the arrows leave it out
var lens_of := Callable()  # func(i) -> [texture, region, offset, scale, material, modulate]: fighter i's drawing now (main.gd lens_of); unset or []: his arrow
var wins := PackedInt32Array()  # a set's wins per seat, with teams per team (the match flow sets it); empty: no dots
var look := ""  # the pause camera's hint (FightCamera.Look): while it is set, no cards, lenses, arrows, tally or key hint, this line at the foot
var _lenses: Array[Lens] = []  # a lens per fighter, over the canvas: made when first needed
var _tally_at := NEVER  # the sim frame of the last KO heard
var _final_heard := ""  # the last-seconds numeral last sounded
var _canvas := Node2D.new()
var _faces := {}  # fighter -> [his head, his stock sign (either may be null), whether he has whirls to count]
var _font: Font = Tempest.BODY
var _head: Font = Tempest.HEAD  # the damage, the winner, the lobby: Cinzel
var wait := Ticker.new(Vector2(VIEW.x / 2, 150))  # an online match that stands still: for whom (view/main.gd), in the banner's place
var _message := ""
var _message_left := 0
var _seen := PackedInt32Array()  # each fighter's % last frame, to shake the meter on a hit
var _frame: StyleBoxTexture = Tempest.frame_box(true)
var _frame_l: StyleBoxTexture = Tempest.frame_box()
var _shake_at := PackedInt32Array()  # the sim frame each meter's shake began: it plays out on stepped frames only
var _shake_p := PackedInt32Array()  # the percent that started it: a rollback that drops below it cuts the shake
var _shake_hit := PackedInt32Array()  # the damage of the hit that started it, which sizes the pop and the shake
var _lives_seen := PackedInt32Array()  # each fighter's lives last frame: a drop starts the lost-stock animation
var muted := false  # the versus splash hides the count: it is not heard either
var _count_heard := ""  # the countdown step last sounded
var _count_frame := 0  # the sim frame it was checked on
var _stale := true  # a step was taken since the last painting
var _game_heard := false  # the GAME sting has played for this win: once, however the ticks fall
var _lost_at := PackedInt32Array()  # the sim frame his last stock was lost, NEVER once a rollback gave it back
var _glint_at := {}  # fighter -> the sim frame a KO he scored was heard
var kos := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0])  # the match's KOs each fighter scored, for the results (heard())
var sds := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0])  # and his falls that nobody caused
var _fade := PackedFloat32Array()  # each card's alpha, easing to FADED while a fighter is behind it
var _alpha := 1.0  # the card being drawn's alpha, for every colour in it
var _sheets := {}  # fx name -> [texture, cells, cell size]


func _init() -> void:
	layer = 5
	add_child(_canvas)
	wait.centred = true
	add_child(wait)
	_canvas.draw.connect(_paint)


## A line in the middle of the screen for a while, e.g. "Stick jump off" (2 s).
func show_message(text: String, frames := 120) -> void:
	_message = text
	_message_left = frames


## That line while it shows, else "": the results lie over this screen and say it for it (ResultsScreen.tell).
func message() -> String:
	return _message if _message_left > 0 else ""


## Once per physics frame, after the sim stepped (or not, when paused).
func _t_tick() -> void:
	_message_left = maxi(_message_left - 1, 0)
	_results_for = _results_for + 1 if results else 0
	var n: int = sim.fighters.size()
	if _seen.size() != n:
		_seen.resize(n)
		_shake_at.resize(n)
		_shake_at.fill(-SHAKE_FRAMES)
		_shake_p.resize(n)
		_shake_hit.resize(n)
		_lives_seen.resize(n)
		_lost_at.resize(n)
		_lost_at.fill(NEVER)
		_fade.resize(n)
		_fade.fill(1.0)
		for i in n:
			_seen[i] = sim.fighters[i].percent
			_lives_seen[i] = sim.fighters[i].lives
	for i in n:
		var l: int = sim.fighters[i].lives
		if l < _lives_seen[i]:
			_lost_at[i] = sim.frame
		elif l > _lives_seen[i]:  # a rollback took the KO back
			_lost_at[i] = NEVER
		_lives_seen[i] = l
		_fade[i] = move_toward(_fade[i], card_alpha(i), 0.08)
	if sim.frame == 0:  # not begun: held behind a screen or the cloud
		_count_frame = 0
		_count_heard = ""
	elif sim.frame != _count_frame:  # only a running fight counts aloud: not the one held behind the menu
		_count_frame = sim.frame
		var count: String = countdown(sim.start_left)[0] if COUNTDOWN else ""
		if count != _count_heard and count != "" and not muted:
			var heavy: bool = count == "GO" and (sim.rules.sudden or sim.start_lives == 1)  # all hangs on one stock
			if not (heavy and Moments.play("count_go_last")):
				Sfx.ui("count_go" if count == "GO" else "count_" + count)
			if count == "GO":
				Announcer.say("fight")
		_count_heard = count
		var last: String = MatchClock.final_count(sim)[0] if sim.winner() == -1 else ""
		if last != _final_heard and last != "" and not muted:
			Sfx.ui("count_%d" % mini(int(last), 3), 1.0 - int(last) if not Moments.takes("count_1").is_empty() else 0.0)  # the countdown's tick: 5 and 4 take 3's
		_final_heard = last
	if GAME_BEAT and game_age >= GAME_AT and sim.winner() != -1:
		if not _game_heard:  # a paused or stalled tick holds game_age; a late-decided win skips past GAME_AT
			Sfx.ui("game")
			_game_heard = true
	elif game_age < 0:
		_game_heard = false
	for i in n:
		var p: int = sim.fighters[i].percent
		if p > _seen[i]:
			_shake_at[i] = sim.frame
			_shake_p[i] = p
			_shake_hit[i] = p - _seen[i]
		elif p < _shake_p[i]:
			_shake_at[i] = -SHAKE_FRAMES
		_seen[i] = p
	_stale = true


## Painted once a picture, not once a game step: a slow picture takes two steps, and the first painting was thrown away.
func _t__process(_delta: float) -> void:
	if _stale:
		_stale = false
		_place_lenses()
		_canvas.queue_redraw()


## Forget the last match's numbers (a restart).
func reset() -> void:
	_seen.clear()
	_glint_at.clear()
	kos.fill(0)  # a rematch counts from none
	sds.fill(0)
	_count_heard = ""  # the new fight counts from its own 3, and the one held behind the menu stays silent
	_count_frame = sim.frame
	_game_heard = false
	_tally_at = NEVER
	_final_heard = ""


## Each step's events (main.gd): a KO's scorer glints. Online a "ko" comes only once confirmed (net/rollback.gd
## _held), so no rollback takes a glint back. Before the sim sends `attacker`, or for a fall nobody caused (-1), none.
func _t_heard(events: Array[Dictionary]) -> void:
	for e in events:
		if e.type == "ko":
			Sfx.ui("stock_pop")  # from the event, not the predicted lives: a rollback cannot take the sound back
			_tally_at = sim.frame  # the stock tally (TALLY)
			Music.ko()  # nor the music's duck
		if e.type == "ko" and int(e.get("attacker", -1)) >= 0:
			_glint_at[int(e.attacker)] = sim.frame
			Sfx.ui("ko_glint")
		if e.type == "ko":
			var by: int = int(e.get("attacker", -1))
			var who: int = by if by >= 0 else int(e.get("player", -1))  # nobody's doing: his own
			if who >= 0 and who < kos.size():
				if by >= 0:
					kos[who] += 1
				else:
					sds[who] += 1


## Sim frames since fighter i lost a stock; huge when he has not, or a rollback gave it back. Holds while paused.
func lost_age(i: int) -> int:
	return sim.frame - _lost_at[i] if _lost_at.size() > i else -NEVER


## Card i's alpha now: FADED while any fighter's box overlaps it.
func card_alpha(i: int) -> float:
	if not CARD_FADE:
		return 1.0
	for f: Fighter in sim.fighters:
		# shortcut: a 28 x 40 world px box on his feet stands in for the drawn cell; pass the cells in if a pose pokes out
		var feet := Rect2(_still() * (Vector2(f.x, f.y) / float(Fighter.SUB) + Vector2(-14, -Fighter.HEIGHT_PX)), world.basis_xform(Vector2(28, Fighter.HEIGHT_PX)))
		if f.state != Fighter.State.OUT and f.state != Fighter.State.RESPAWN and feet.intersects(card(i)):
			return FADED
	return 1.0


## Sim frames since fighter i's last KO was heard; huge if none. His card glints while it is under the sheet's 4 cells.
func glint_age(i: int) -> int:
	return sim.frame - int(_glint_at.get(i, NEVER)) if KO_GLINT else -NEVER


## The middle of fighter i on the screen, view px.
func middle(i: int) -> Vector2:
	var f: Fighter = sim.fighters[i]
	return _still() * (Vector2(f.x, f.y) / float(Fighter.SUB) - Vector2(0, Fighter.HEIGHT_PX / 2.0))


## Card i's plate in view px, along the bottom.
func card(i: int) -> Rect2:
	var n: int = sim.fighters.size()
	var size := Vector2(_pitch() - 8.0, METER.y) if tight() else METER
	var centre := Vector2(VIEW.x * (i + 1) / (n + 1) if n < TIGHT else VIEW.x * (i + 0.5) / n, VIEW.y - METER.y / 2 - 8)
	return Rect2((centre - size / 2).round() if tight() else centre - size / 2, size)


func tight() -> bool:
	return sim.fighters.size() > TIGHT


## From one card to the next.
func _pitch() -> float:
	var n: int = sim.fighters.size()
	return VIEW.x / (n + 1 if n < TIGHT else n)


## Frames of meter i's shake still to play, SHAKE_FRAMES as the hit lands, then down to 0.
func shake_left(i: int) -> int:
	return clampi(SHAKE_FRAMES - (sim.frame - _shake_at[i]), 0, SHAKE_FRAMES) if _shake_at.size() > i else 0


## Meter i's offset in view px, fading; from a hash of the frame and the player, so replays and peers agree. Up to 3 px,
## or with PERCENT_FEEL 2 px for a tap up to 5 px for a 15 % hit (decision 120).
func jiggle(i: int) -> Vector2:
	var left: int = shake_left(i)
	if left == 0:
		return Vector2.ZERO
	var h: int = hash([sim.frame, i]) & 0xffff
	return Vector2((h & 0xff) / 127.5 - 1.0, (h >> 8) / 127.5 - 1.0) * shake_size(i) * left / SHAKE_FRAMES


## Meter i's shake at its start, in view px, from the damage of the hit that started it.
func shake_size(i: int) -> float:
	return clampf(2.0 + _shake_hit[i] / 5000.0, 2.0, 5.0) if PERCENT_FEEL else 3.0


## Meter i's number's scale: a hit pops it to 1.05x (a tap) up to 1.2x (20 % and more), back to 1.0 over 4 frames.
func percent_scale(i: int) -> float:
	var age: int = SHAKE_FRAMES - shake_left(i)
	if not PERCENT_FEEL or age >= 4:
		return 1.0
	return 1.0 + clampf(_shake_hit[i] / 100000.0, 0.05, 0.2) * (4 - age) / 4.0


## The meter's colour along RAMP: white, gold, ember, red, maroon at 300 %.
static func percent_colour(percent: int) -> Color:
	for k in range(1, RAMP_AT.size()):
		if percent < RAMP_AT[k]:
			return RAMP[k - 1].lerp(RAMP[k], float(maxi(percent - RAMP_AT[k - 1], 0)) / (RAMP_AT[k] - RAMP_AT[k - 1]))
	return MAROON


## "78.9%": tenths cut, never above 999.0.
static func percent_text(percent: int) -> String:
	var p: int = mini(percent, 999000)
	return "%d.%d%%" % [p / 1000, (p / 100) % 10]


## percent_text split where the meter draws it smaller: ["78", ".9%"].
static func percent_parts(percent: int) -> PackedStringArray:
	var t: String = percent_text(percent)
	var dot: int = t.find(".")
	return PackedStringArray([t.left(dot), t.substr(dot)])


## The countdown from the sim's start_left (saved state, so a rollback or a late joiner draws it right): ["3", age] with
## the sim frames that numeral has shown, 60 each, then ["GO", age] for Sim.GO_FRAMES; ["", 0] when there is none.
static func countdown(start_left: int) -> Array:
	if start_left <= 0:
		return ["", 0]
	if start_left <= Sim.GO_FRAMES:
		return ["GO", Sim.GO_FRAMES - start_left]
	var step: int = (Sim.START_COUNT - Sim.GO_FRAMES) / 3
	var k: int = start_left - Sim.GO_FRAMES - 1
	return [str(k / step + 1), step - 1 - k % step]


## Fighter i's place while he is OUT ("3rd"): the results' rule (ResultsScreen.placings), so the card and the results agree.
func placing(i: int) -> String:
	for row: Array in ResultsScreen.placings(sim, sim.start_lives):
		if row[1] == i:
			return ResultsScreen.PLACES[row[0] - 1]
	return ""


## 0 to 1: the pulse on fighter i's blade on his last stock, from the sim frame (it holds while paused); 0 with more
## stocks, out, or in a one-stock match, where every stock is the last.
func last_pulse(i: int) -> float:
	var f: Fighter = sim.fighters[i]
	if not LAST_STOCK_PULSE or f.lives != 1 or sim.start_lives <= 1 or f.state == Fighter.State.OUT:
		return 0.0
	return 0.5 - 0.5 * cos(sim.frame * TAU / PULSE_FRAMES)


## A value of the match's rules (core/match_rules.gd, Sim.rules), or `otherwise` on a sim that has none.
func rule(key: StringName, otherwise: Variant) -> Variant:
	var r: Variant = sim.get(&"rules") if sim != null and RULES else null
	return r.get(key) if r is Object and key in r else otherwise


## The match's mode, MatchRules.Mode: 0 stocks, MODE_TIME, MODE_STAMINA.
func mode() -> int:
	return int(rule(&"mode", 0))


## Fighter i's score in a time match (the sim's `score`); 0 on a sim that keeps none.
func score(i: int) -> int:
	var s: Variant = sim.get(&"score")
	return int(s[i]) if (s is Array or s is PackedInt32Array) and i < s.size() else 0


## What fighter i has left in a stamina match, whole and never under 0 (1 until the last tenth is gone); -1 in any other.
func hp_left(i: int) -> int:
	return maxi((int(rule(&"hp", 150)) * 1000 - sim.fighters[i].percent + 999) / 1000, 0) if mode() == MODE_STAMINA else -1


## Fighter i's colour on the screen: his own, or with teams his team's (Tempest.seat_colour). The card, the tag, the
## lens and the arrow take it here; main.gd's marker and shield bubble ask for it too.
func seat_colour(i: int) -> Color:
	var teams: Variant = rule(&"teams", null)
	return Tempest.seat_colour(colours, teams if teams is PackedInt32Array else PackedInt32Array(), i)


func _won_colour(w: int) -> Color:
	return Tempest.CREAM if w < 0 else seat_colour(w).lightened(0.45)


## The winner's line, as the results name him: with teams his team.
func _won(w: int) -> String:
	var teams: Variant = rule(&"teams", null)
	if teams is PackedInt32Array and w < teams.size():
		return "TEAM %s WINS" % "AB"[teams[w]]
	return "%s WINS" % ResultsScreen.fighter_name(ResultsScreen.standing(sim), tags, w, bots).to_upper()


## The set's wins of fighter i, or with teams of his team: `wins` as the match flow counts it.
func set_wins(i: int) -> int:
	var teams: Variant = rule(&"teams", null)
	var side: int = clampi(teams[i], 0, 1) if teams is PackedInt32Array and i < teams.size() else i
	return wins[side] if side < wins.size() else 0


## The stock tally's alpha now (TALLY): two fighters, stocks, a KO heard that did not end the match: in over TALLY_IN
## sim frames, held TALLY_HOLD, out over TALLY_OUT; 0 otherwise, in Training too: its dummy falls all the time. From the
## sim's frame, so it holds while paused.
func tally_alpha() -> float:
	var age: int = sim.frame - _tally_at
	var whole: int = TALLY_IN + TALLY_HOLD + TALLY_OUT
	if not TALLY or Training.on or look != "" or sim.fighters.size() != 2 or mode() != 0 or sim.winner() != -1 or age < 0 or age >= whole:
		return 0.0
	return TALLY_ALPHA * minf(minf(float(age + 1) / TALLY_IN, 1.0), float(whole - age) / TALLY_OUT)


## Both players' stocks in a row with a dash between, mid-screen: seat 1's run left from it, seat 2's right.
func _tally() -> void:
	_alpha = tally_alpha()
	var mid := Vector2(VIEW.x / 2, TALLY_Y)
	if _alpha > 0.0:
		_text_centred(mid + Vector2(0, 6), "-", 17, _a(Tempest.CREAM), true)
	for i in (2 if _alpha > 0.0 else 0):
		var face: Texture2D = _heads(sim.who(i))[1]
		var lives: int = sim.fighters[i].lives
		var n: int = lives if lives <= 5 else 1  # above 5, one sign and "×N", as on the card
		var step: float = SIGN_STEP if face != null else 12.0
		var words: String = "×%d" % lives if lives > 5 else ""
		var at := mid + Vector2(14.0 if i == 1 else -16.0 - n * step - _span(words, false), 0)
		for k in n:
			_stock(k, at, seat_colour(i), face)
		_figures(at + Vector2(step + 4.0, 8), words, false, _a(Color.WHITE))
	_alpha = 1.0


## A decider's bands in view px (DECIDER_BAND): from the screen's edge to each blast line that has come inside it, as the
## sim moves them in a sudden death (rules.sudden); none in any other match. The top and bottom ones between the side lines.
func bands() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if not DECIDER_BAND or sim == null or not rule(&"sudden", false):
		return out
	var s: Stage = sim.stage
	var a: Vector2 = (_still() * (Vector2(s.blast_left, s.blast_top) / float(Fighter.SUB))).max(Vector2.ZERO)
	var b: Vector2 = (_still() * (Vector2(s.blast_right, s.blast_bottom) / float(Fighter.SUB))).min(VIEW)
	for r: Rect2 in [Rect2(0, 0, a.x, VIEW.y), Rect2(b.x, 0, VIEW.x - b.x, VIEW.y), Rect2(a.x, 0, b.x - a.x, a.y), Rect2(a.x, b.y, b.x - a.x, VIEW.y - b.y)]:
		if r.has_area():
			out.append(r)
	return out


## Fighter i's lens (LENS), or {} when he has his arrow or neither: {at: its centre in view px, where the arrow sat but
## LENS_IN inside the edge, lifted clear of a card (_over_cards); r: its radius, LENS_R at the screen's edge down to LENS_R_FAR at the blast line; colour: its
## ring's, his own, RED over the last quarter of that way, where warn is true; drawing: main.gd's lens_of}. No damage in it: Smash's 1 % a
## second is left out.
func lens(i: int) -> Dictionary:
	if not LENS or lobby or look != "" or not lens_of.is_valid() or arrow(i).is_empty():
		return {}
	var drawing: Array = lens_of.call(i)
	if drawing.is_empty():
		return {}
	var f: Fighter = sim.fighters[i]
	var mid := Vector2(f.x, f.y - Fighter.HEIGHT / 2) / float(Fighter.SUB)
	var way: float = lens_way(mid)
	var r: float = lerpf(LENS_R, LENS_R_FAR, way)
	var at: Vector2 = (_still() * mid).clamp(Vector2(LENS_IN, LENS_TOP if corner != "" or MatchClock.text(sim) != "" else LENS_IN), VIEW - Vector2(LENS_IN, LENS_IN))
	var warn: bool = way >= LENS_WARN
	return {at = _over_cards(i, at, r), r = r, colour = RED if warn else seat_colour(i), warn = warn, drawing = drawing}


## Fighter i's lens centre, lifted so that the lens and the tag under it stand over the cards when they would cover one:
## with 3 or 4 fighters the outer cards stand beside the ledges, where people fall.
func _over_cards(i: int, at: Vector2, r: float) -> Vector2:
	var wide: float = maxf(r, _font.get_string_size(tags[i], HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_SIZE).x / 2.0 if i < tags.size() else 0.0)
	var foot: float = r + LENS_TAG
	for k in sim.fighters.size():
		var c: Rect2 = card(k).grow_side(SIDE_TOP, TIGHT_CROWN if tight() else CROWN)
		if c.intersects(Rect2(at.x - wide, at.y - r, wide * 2.0, r + foot)):
			return Vector2(at.x, c.position.y - foot)  # all cards stand at one height
	return at


## How far world point `mid` is from the screen's edge to the blast line beyond it, 0 to 1; the stage's lines as they
## are now, so a decider's moved lines count.
func lens_way(mid: Vector2) -> float:
	var back: Transform2D = _still().affine_inverse()
	var a: Vector2 = back * Vector2.ZERO  # the screen in world px
	var b: Vector2 = back * VIEW
	var s: Stage = sim.stage
	var k := float(Fighter.SUB)
	var way := 0.0
	for side: Array in [[a.x - mid.x, a.x - s.blast_left / k], [mid.x - b.x, s.blast_right / k - b.x], [a.y - mid.y, a.y - s.blast_top / k], [mid.y - b.y, s.blast_bottom / k - b.y]]:
		if side[0] > 0.0:
			way = maxf(way, side[0] / maxf(side[1], 1.0))
	return minf(way, 1.0)


## The lens's picture: his drawing cut to a circle. The node draws the circle and is not seen; its child shows only
## inside it. No fill behind him and no box: the ring is drawn by the canvas under it (_arrow).
class Lens extends Node2D:
	var r := 0.0
	var body := Sprite2D.new()

	func _init() -> void:
		clip_children = CanvasItem.CLIP_CHILDREN_ONLY
		visible = false
		body.centered = false
		body.region_enabled = true
		body.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # as in the fight (FramePlayer.set_light)
		add_child(body)

	func _draw() -> void:
		draw_circle(Vector2.ZERO, r, Color.WHITE)


## Before each painting: every lens on show gets its place, its size and his drawing of this frame, with the material
## he is drawn with in the fight (his light and colour ramp); the others hide.
func _place_lenses() -> void:
	for i in (sim.fighters.size() if sim != null else 0):
		var l: Dictionary = lens(i)
		if l.is_empty() and i >= _lenses.size():
			continue
		while _lenses.size() <= i:
			_lenses.append(Lens.new())
			add_child(_lenses[-1])
		var node: Lens = _lenses[i]
		node.visible = not l.is_empty()
		if node.visible:
			var d: Array = l.drawing
			node.position = l.at
			node.r = l.r - (RING_WARN if l.warn else RING)  # inside the ring
			node.queue_redraw()
			node.body.texture = d[0]
			node.body.region_rect = d[1]
			node.body.offset = d[2]
			node.body.scale = d[3] * LENS_SCALE
			node.body.material = d[4]
			node.body.modulate = d[5]
			node.body.position = Vector2(0, Fighter.HEIGHT_PX * WORLD_SCALE / 2.0 * LENS_SCALE)  # his feet: his middle is the lens's
	for i in range(sim.fighters.size() if sim != null else 0, _lenses.size()):
		_lenses[i].visible = false


func _paint() -> void:
	if sim == null:
		return
	for r: Rect2 in bands():
		_canvas.draw_rect(r, Color(Tempest.INK, BAND_ALPHA))  # soft: no rule along it
	for i in (0 if lobby else sim.fighters.size()):
		_tag(i)  # under the meters: a fighter low on the screen has his tag where they stand
	for i in (sim.fighters.size() if look == "" and not lobby and cards_left() > 0.0 else 0):
		_meter(i)
	for i in (sim.fighters.size() if look == "" and not lobby else 0):
		_arrow(i)  # over every meter: with 3 or 4 fighters, one falling beside a ledge has his arrow where they stand
	var top := 6.0
	if (hint or debug) and look == "":  # keyboard 1's keys and the pads (MVP §2.5); with the F1 overlay the dev keys too
		if not debug:
			_signs_hint()
			top = 62.0
	if debug and look == "":
		var lines := PackedStringArray([_keys_hint(), ONLINE_KEYS if online else (DEBUG_KEYS if dev else DEBUG_KEYS.replace(DEV_KEYS, ""))])
		_band(Rect2(0, 0, VIEW.x, 19 + lines.size() * 15))
		for n in lines.size():
			_text(Vector2(10, 14 + n * 15), lines[n], _fit(lines[n]), Color(1, 1, 1, 0.9))
		_text(Vector2(10, 14 + lines.size() * 15), pad_hint, _fit(pad_hint), Color(Tempest.GOLD, 0.9))
		top = 25.0 + lines.size() * 15
	if not overlay.is_empty():  # no band: respawn platforms come down behind this text
		var colour := Color.WHITE
		for n in overlay.size():
			var who: int = int(overlay[n][1]) - 1 if overlay[n].begins_with("P") else -1
			if who >= 0 and who < colours.size():
				colour = colours[who].lightened(0.55)  # a fighter's lines in his colour
			_text(Vector2(8, top + 8 + n * 13), overlay[n], 11, colour)
		top += overlay.size() * 13 + 8
	if not errors.is_empty():
		var lines := PackedStringArray(["Could not load the data files (F5 tries again):"])
		lines.append_array(errors)
		_band(Rect2(0, top, VIEW.x, lines.size() * 15 + 6), 0.7)
		for n in lines.size():
			_text(Vector2(10, top + 14 + n * 15), lines[n], 12, Color(1, 0.55, 0.45))
	if corner != "":
		var lines := corner.split("\n")
		var was: Font = _font
		_font = Tempest.HEAD if Training.on else was  # as the training tools' own words
		for n in lines.size():
			_text(Vector2(VIEW.x - 12 - _font.get_string_size(lines[n], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, top + 16 + n * 20), lines[n], 16, Tempest.CREAM)
		_font = was
	var clock: String = MatchClock.text(sim)
	if clock != "" and banner == "" and not results and (sim.winner() == -1 or sim.timed_out()):  # top centre, under the hint's band; quiet until its last seconds; gone once a knockout has won, as `frame` counts on
		_text_centred(Vector2(VIEW.x / 2, top + 20), clock, 22, Tempest.GOLD if MatchClock.seconds_left(sim) <= MatchClock.LOW else Tempest.CREAM, true)
	var last: Array = MatchClock.final_count(sim)
	if last[0] != "" and look == "" and banner == "" and not results and sim.winner() == -1:  # the countdown's numerals at 60 % and fainter, in the upper third
		_pop(Vector2(VIEW.x / 2, 160), last[0], 43, Color(Tempest.GOLD, 0.7), last[1])
	_tally()
	if look != "":
		_text_centred(Vector2(VIEW.x / 2, VIEW.y - 14), look, 15, Color(Tempest.MUTED, 0.9))
	if wait.visible:  # a strip, no card
		_band(Rect2(0, 136, VIEW.x, 62), 0.7)
		Tempest.pixels(_canvas, Vector2(VIEW.x / 2, 182), "ESC OR BACK: LEAVE", Tempest.MUTED, Tempest.INK, 2)
	elif banner != "":
		_card(banner.split("\n"))
	if _message_left > 0:  # a short note on a small plate
		var mw: float = _font.get_string_size(_message, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 40
		_plate(Rect2(VIEW.x / 2 - mw / 2, 90, mw, 32))
		_text_centred(Vector2(VIEW.x / 2, 112), _message, 18, Tempest.CREAM)
	var count: Array = countdown(sim.start_left)
	if COUNTDOWN and count[0] != "" and banner == "":
		var middle := Vector2(VIEW.x / 2, 236)
		if COUNT_EMBER:
			_fx("ember", middle, count[1], 6.0)  # the 9 px sheet, at a numeral's size
		var fade: float = clampf(sim.start_left / 10.0, 0.0, 1.0) if count[0] == "GO" else 1.0  # GO fades its last 10
		_pop(Vector2(VIEW.x / 2, 262), count[0], 72, Color(Tempest.GOLD, fade), count[1])
	var w: int = sim.winner()
	if GAME_BEAT and w != -1 and banner == "" and _results_for < BEAT_OUT:
		var out: float = 1.0 - float(_results_for) / BEAT_OUT
		if game_age >= GAME_AT:  # the final KO's burst plays first
			_band(Rect2(0, 196, VIEW.x, 120), 0.55 * out)
			_pop(Vector2(VIEW.x / 2, 268), "DRAW" if w == -2 else ("TIME" if sim.timed_out() else "GAME"), 64, Color(Tempest.GOLD, out), game_age - GAME_AT)
		if w >= 0 and game_age >= NAME_AT:
			var won: String = _won(w)
			_text_centred(Vector2(VIEW.x / 2, 298), won, 22, Color(_won_colour(w), out), true)
	elif w != -1 and banner == "" and not results:
		_band(Rect2(0, 200, VIEW.x, 100), 0.7)
		var won: String = "DRAW" if w == -2 else _won(w)
		_text_centred(Vector2(VIEW.x / 2, 250), won, 38, _won_colour(w), true)
		_text_centred(Vector2(VIEW.x / 2, 284), after_win, 16, Tempest.MUTED)


## The online lobby's and ending's lines as a composed card, like the title: the fight dimmed, a framed plate, the
## first line in Cinzel between thin rules, the rest in Alegreya.
func _card(rows: PackedStringArray) -> void:
	_canvas.draw_rect(Rect2(Vector2.ZERO, VIEW), Color(Tempest.INK, 0.55))
	rows = card_rows(rows)
	var high: float = 88 + rows.size() * 28
	var r := Rect2(VIEW.x / 2 - 300, minf(150, (VIEW.y - high) / 2), 600, high)  # a tall lobby card stays on the screen
	_plate(r)
	var head: String = rows[0].to_upper()
	var size: int = _head_size(head)
	var hw: float = _head.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_text_centred(Vector2(VIEW.x / 2, r.position.y + 46), head, size, Tempest.CREAM, true)
	for side: float in [-1.0, 1.0]:  # thin rules either side of the heading, as around THE TEMPEST
		var x0: float = VIEW.x / 2 + side * (hw / 2 + 14)
		_canvas.draw_rect(Rect2(minf(x0, x0 + side * 40), r.position.y + 37, 40, 1), Color(Tempest.BRONZE, 0.9))
	_canvas.draw_texture(Tempest.DIVIDER, Vector2(VIEW.x / 2 - Tempest.DIVIDER.get_width() / 2.0, r.position.y + 54))
	for n in range(1, rows.size()):
		_text_centred(Vector2(VIEW.x / 2, r.position.y + 68 + n * 28), rows[n], 18, Tempest.MUTED)


## The card's rows: a heading too wide for the plate at its full size gives its second clause ("...: check your
## internet and try again") to a row of its own. The longest online errors ran off both edges of the screen.
func card_rows(rows: PackedStringArray) -> PackedStringArray:
	var cut: int = rows[0].find(": ")
	if cut <= 0 or _head.get_string_size(rows[0].to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, CARD_HEAD).x <= CARD_ROOM:
		return rows
	return PackedStringArray([rows[0].left(cut), rows[0].substr(cut + 2)]) + rows.slice(1)


## The heading's size: CARD_HEAD, or as much smaller as fits the plate.
## shortcut: never under 16, so a heading of one clause over about 60 letters still passes the plate; split it where it is written.
func _head_size(head: String) -> int:
	var size := CARD_HEAD
	while size > 16 and _head.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > CARD_ROOM:
		size -= 1
	return size


## A plum plate with a bronze frame (the theme's panel).
func _plate(r: Rect2) -> void:
	_canvas.draw_style_box(_frame_l if r.size.y > 60 else _frame, r)  # the bronze filigree frame


## The key hint: what player 1's buttons do, a sign and a word each, and under it who holds which gamepad, on a soft shade.
func _signs_hint() -> void:
	for y in 16:
		_canvas.draw_rect(Rect2(0, y * 4.0, VIEW.x, 4), Color(Tempest.INK, 0.62 * (1.0 - pow(y / 16.0, 2.0))))
	var all: Array = signs(0)
	var x: float = roundf((VIEW.x - signs_wide(all)) / 2.0)
	for s: Array in all:
		for b: String in s[0]:
			x = PixelLetters.sign(_canvas, x, 17.0, b) + 4.0
		x = PixelLetters.say(_canvas, x + 3.0, 17.0, s[1], Tempest.CREAM) + 17.0
	var under: String = pad_hint
	if PixelLetters.wide(under) > VIEW.x - 40.0:
		under = under.get_slice("   (", 0)  # who holds them is enough
	while PixelLetters.wide(under) > VIEW.x - 40.0:
		under = under.left(-1)
	if OS.has_feature("web") and not InputReader.has_pad(0) and not under.contains("click the game"):
		under = "Click the game first"
	PixelLetters.say(_canvas, roundf((VIEW.x - PixelLetters.wide(under)) / 2.0), 42.0, under, Tempest.GOLD)


## Player `p`'s buttons as signs: [[the signs], the word]; none for an action without one. As many as the screen holds.
static func signs(p: int) -> Array:
	var out: Array = []
	for action: String in ["move", "jump", "attack", "smash", "special", "shield", "grab"]:
		var said: PackedStringArray = MovesList.keys(p, action, 1)
		if said.is_empty():
			continue
		out.append([said, "Move" if action == "move" else Bindings.action_name(action)])
		if signs_wide(out) > VIEW.x - 20.0:
			out.pop_back()
			break
	return out


static func signs_wide(all: Array) -> float:
	var wide := -17.0
	for s: Array in all:
		for b: String in s[0]:
			wide += PixelLetters.sign_wide(b) + 4.0
		wide += 3.0 + PixelLetters.wide(s[1]) + 17.0
	return wide


## Player 1's controls, as they are bound now: his gamepad's if he holds one (as the pause's card), else keyboard 1's;
## in a browser with the mouse in them, the click it needs if it fits.
func _keys_hint() -> String:
	var pad: bool = InputReader.has_pad(0)
	var line: String = Bindings.hint(0, "pad" if pad else "keys")
	var mouse: bool = not pad and "mouse:" in str(Bindings.device(0, "keys").binds)
	if OS.has_feature("web") and mouse and _font.get_string_size(line + WEB_CLICK, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x < VIEW.x - 20:
		line += WEB_CLICK
	return line


## A hint line's text size: 12, or smaller for a line the screen cannot hold (four long gamepad names).
## shortcut: never under 8, so a longer line still runs off the edge; shorten the line if pad names ever get that long.
func _fit(s: String) -> int:
	var size := 12
	while size > 8 and _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > VIEW.x - 20:
		size -= 1
	return size


## How much of the cards is left: they fade out over the last BEAT_OUT frames before the results, not before a sudden death.
func cards_left() -> float:
	if results:
		return 0.0
	return 1.0 if game_age < 0 or banner != "" else clampf(float(RESULTS_AT - game_age) / BEAT_OUT, 0.0, 1.0)


func _meter(i: int) -> void:
	var f: Fighter = sim.fighters[i]
	var box: Rect2 = card(i)
	var lost: int = lost_age(i) if STOCK_LOSS else -NEVER
	if lost < NUDGE_FRAMES:  # the card dips 2 px as the stock goes, and eases back
		box.position.y += roundf(2.0 * (NUDGE_FRAMES - lost) / NUDGE_FRAMES)
	_alpha = (_fade[i] if _fade.size() > i else 1.0) * cards_left()
	if i == 0:  # under all of them the screen's foot goes softly dark
		var foot := Color(Tempest.INK, 0.5 * cards_left())
		_canvas.draw_polygon(PackedVector2Array([Vector2(0, 460), Vector2(VIEW.x, 460), VIEW, Vector2(0, VIEW.y)]), PackedColorArray([Color(foot, 0.0), Color(foot, 0.0), foot, foot]))
	var narrow: bool = tight()
	var out: bool = f.state == Fighter.State.OUT
	var hit: float = float(shake_left(i)) / SHAKE_FRAMES  # 1 as a hit lands, then 0
	var jolt: Vector2 = jiggle(i).round()
	var art: Array = _heads(sim.who(i))
	if art[0] != null:  # he stands behind the blade: a hit jolts him sideways and down, so his foot never shows
		var seen := Rect2(Vector2.ZERO, BUST_SIZE - Vector2(0, absf(jolt.y)))
		for cell: int in ([2] if out else [0, 1] if f.percent >= BLOODY and Gore.mode != Gore.OFF else [0]):
			_canvas.draw_texture_rect_region(art[0], Rect2(box.position + Vector2(jolt.x + (TIGHT_HEAD if narrow else -6.0), absf(jolt.y) - CROWN), seen.size), Rect2(Vector2(cell * BUST_SIZE.x, 0), seen.size), _a(Color.WHITE))
	var his: Color = seat_colour(i)  # his colour, or his team's
	var line: Color = his.lightened(0.25).lerp(Tempest.INK, 0.5) if out else his.lightened(0.25).lerp(Color.WHITE, 0.6 * last_pulse(i))
	_canvas.draw_texture_rect(BLADE, Rect2(box.position + Vector2(0, 34), Vector2(box.size.x, BLADE.get_height())), false, _a(line))
	var who_label: String = labels[i] if i < labels.size() else "P%d" % (i + 1)
	var letters: Font = Tempest.crisp()
	who_label = who_label.replace("  ", " ").to_upper()
	var room: float = box.size.x if narrow else minf(_pitch() - 6.0, VIEW.x - 4.0 - box.position.x) - NAME_X  # the fifth's ends at the screen's edge
	var size := NAME_SIZE
	if narrow:  # one size for all of them, so the longest fits
		size = TIGHT_NAME if sim.fighters.size() == 6 else TIGHT_NAME - 1
		if sim.fighters.size() > 7:
			who_label = who_label.replace(" CPU ", " ")
	var too_wide := func(s: String, px: int) -> bool: return letters.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room
	if too_wide.call(who_label, size):
		size -= 1
	if too_wide.call(who_label, size):
		who_label = who_label.replace(" CPU ", " ")  # "HIGHLANDER 4"
	if too_wide.call(who_label, size) and not narrow:
		size -= 1
	if too_wide.call(who_label, size) and i < tags.size() and not (i < bots.size() and bots[i]):
		who_label = tags[i].to_upper()  # a player's own long name: his face tells the fighter
	var ink: Color = his.lightened(0.4)
	who_label = _clip(who_label, size, room, letters)
	var name_at: Vector2 = box.position + (Vector2(0, 14.0 - TIGHT_CROWN) if narrow else Vector2(NAME_X, -1))
	_edge(name_at, who_label, size, letters)
	_text(name_at, who_label, size, _a(ink.lerp(Tempest.INK, 0.45) if out else ink), Tempest.INK, letters)
	var at: Vector2 = box.position + Vector2(TIGHT_NUMBER if narrow else 69.0, 32) + jolt
	if out:  # the place he went out in, "4TH", and a small OUT after it
		var grey := _a(Color(0.6, 0.56, 0.62))
		var place: String = placing(i).to_upper()
		_figures(at, place.left(1), true, grey)
		at.x += _span(place.left(1), true)
		_figures(at, place.substr(1), false, grey)
		if not narrow:  # his grey face says it
			_figures(at + Vector2(_span(place.substr(1), false) + 6, 0), "OUT", false, grey)
	else:
		var c: Color = percent_colour(f.percent)
		c = c.lerp(Color.WHITE, 0.22 * clampf((f.percent - 160000) / 100000.0, 0.0, 1.0))  # maroon alone is lost on a dark stage
		c = _a(c.lerp(Color.WHITE, 0.6 * hit))  # a flash as it rises
		var hp: int = hp_left(i)  # a stamina match: what he has left, in place of the %
		var parts: PackedStringArray = percent_parts(f.percent) if hp < 0 else PackedStringArray([str(hp), "HP"])
		if narrow and hp < 0:
			parts[1] = "%"  # no room for the tenths
		var big: float = _span(parts[0], true)
		var k: float = percent_scale(i) if hp < 0 else 1.0  # popping about the number's middle
		var mid := at + Vector2(big / 2, -14)
		var fit: float = minf(1.0, (box.size.x - TIGHT_NUMBER - 8.0) / (big + 1.0 + _span(parts[1], false))) if narrow else 1.0
		k *= fit
		_canvas.draw_set_transform(at.lerp(mid, fit) - mid * k, 0.0, Vector2(k, k))
		_figures(at, parts[0], true, c)
		_figures(at + Vector2(big + 1, 0), parts[1], false, c)
		_canvas.draw_set_transform(Vector2.ZERO)
	_fx("glint", box.position + Vector2(56, -6), glint_age(i))  # he scored a KO: a glint at his brow, beside his face
	if mode() == MODE_TIME:  # a time match: nobody loses a stock, the signed score stands where they did
		_figures(box.position + Vector2(2, 56), "%+d" % score(i) if score(i) != 0 else "0", false, _a(Tempest.CREAM))
	else:
		if sim.lines.is_empty():
			_lives(f.lives, box.position + Vector2(0, 47), line, art[1], lost)
		else:
			_line_up(i, box, his, lost)
	for k in (Fighter.CHARGES if art[2] and not out else 0):  # the whirls he has left in this life, right of the signs
		_canvas.draw_texture_rect_region(WHIRL, Rect2(box.position + (Vector2(box.size.x - 8 * Fighter.CHARGES + k * 8, -14) if narrow else Vector2(maxf(130.0, 4.0 + 30.0 * sim.rules.line_size if not sim.lines.is_empty() else 0.0) + k * 8, 41)), Vector2(7, 12)), Rect2(0 if k < f.charges else 7, 0, 7, 12), _a(Color.WHITE))
	for k in (set_wins(i) if WIN_DOTS else 0):  # a set's wins: small gold dots under the card
		_dot(Vector2(box.position.x + 9 + k * 7, box.end.y + 4))
	_alpha = 1.0


func _dot(at: Vector2) -> void:
	_canvas.draw_circle(at, 2.0, _a(Tempest.GOLD))


## [his head, his stock sign, whether he has whirls to count] for fighter `who`, either picture null; loaded once and
## kept: a texture loaded in _draw is freed before the frame draws it.
func _heads(who: String) -> Array:
	if who != "" and not _faces.has(who):
		_faces[who] = [preload("res://view/_probe.gd").got(BUST % who) if ResourceLoader.exists(BUST % who) else null, load(STOCK % who) if ResourceLoader.exists(STOCK % who) else null, FileAccess.file_exists(FramePlayer.PATH % [who, "stripes.json"])]
	return _faces[who] if who != "" else [null, null, false]


## A line-up match: the small heads of player i's line in order, where his stocks would stand. Those who fell are grey, one in his
## colour runs under who fights; while he waits to come back "Next" stands over the name, which is the next one's already.
func _line_up(i: int, box: Rect2, his: Color, lost: int) -> void:
	var now: int = sim.rules.line_size - sim.fighters[i].lives  # the line's length once all fell
	var step: float = minf(30.0, floorf((_pitch() - 6.0) / sim.lines[i].size()))
	for k in sim.lines[i].size():
		var at: Vector2 = box.position + Vector2(k * step, 36)
		LineRow.head(_canvas, at, sim.lines[i][k], k < now, _a(Color.WHITE))
		if k == now - 1 and lost < LOST_FRAMES:
			LineRow.head(_canvas, at, sim.lines[i][k], false, _a(Color(1, 1, 1, 1.0 - float(maxi(lost, 0)) / LOST_FRAMES)))
		if k == now:
			_canvas.draw_rect(Rect2(at + Vector2(2, LineRow.SIZE.y + 1), Vector2(LineRow.SIZE.x - 4, 1)), _a(his.lightened(0.25)))
	var f: Fighter = sim.fighters[i]
	if f.state == Fighter.State.RESPAWN and sim.winner() == -1:
		var ink: float = minf(1.0, f.state_frame / 10.0)
		PixelLetters.say(_canvas, box.position.x + NAME_X, box.position.y - 23.0, "Next", _a(Color(Tempest.CREAM, ink)), _a(Color(PixelLetters.EDGE, ink)))


## Lives as his signs from `at`, the row's left end and middle, or as gems when he has none; the lost ones' places stay
## dark; above 5, one sign and "×N". `lost`: sim frames since he lost one, which pales, then breaks in two.
func _lives(lives: int, at: Vector2, colour: Color, face: Texture2D = null, lost := -NEVER) -> void:
	for k in (range(lives, mini(sim.start_lives, 5)) if face != null else []):
		_canvas.draw_texture_rect_region(face, Rect2(at + Vector2(k * SIGN_STEP, -SIGN / 2), Vector2(SIGN, SIGN)), Rect2(0, 0, SIGN, SIGN), _a(Color(0.08, 0.055, 0.063, 0.55)))
	for k in (1 if lives > 5 else lives):
		_stock(k, at, colour, face)
	if lost < LOST_FRAMES:  # at 6+ it breaks right of the count, at 6 to 5 right of the five (look review #6)
		var t: float = clampf(float(lost - LOST_PALE) / (LOST_FRAMES - LOST_PALE), 0.0, 1.0)
		var card_alpha_now: float = _alpha
		_alpha *= 1.0 - t
		var c: Vector2 = _stock(lives if lives <= 5 else 1, at + Vector2(40 if lives > 5 else 0, 0), colour.lerp(Color(0.85, 0.83, 0.8), 0.7), face, t)
		_alpha = card_alpha_now
		_fx("burst", c, lost, BURST_SCALE)
	if lives > 5:
		_figures(at + Vector2(24 if face != null else 16, 8), "×%d" % lives, false, _a(Color.WHITE))


## Stock k of the row that starts at `at`: his sign (face) or a gem. `lost`, 0 to 1: the one just lost, on its way out.
## Returns its centre.
func _stock(k: int, at: Vector2, colour: Color, face: Texture2D, lost := -1.0) -> Vector2:
	if face != null:
		var r := Rect2(at + Vector2(k * SIGN_STEP, -SIGN / 2), Vector2(SIGN, SIGN))
		if lost < 0.0:
			_canvas.draw_texture_rect_region(face, r, Rect2(0, 0, SIGN, SIGN), _a(Color.WHITE))
		for half in (2 if lost >= 0.0 else 0):  # its halves part and fall, the right one faster
			var to := Vector2((half * 2 - 1) * 5.0 * lost, (7.0 + 4.0 * half) * lost * lost).round()
			_canvas.draw_texture_rect_region(face, Rect2(r.position + to, r.size), Rect2((half + 1) * SIGN, 0, SIGN, SIGN), _a(Color(1.25, 1.25, 1.25)))
		return r.get_center()
	var c := at + Vector2(k * 12 + 6, roundf(6.0 * maxf(lost, 0.0)))  # a small gem: dark rim, his colour, a lit facet
	_canvas.draw_circle(c, 5.0, _a(Color(0.12, 0.08, 0.06)))
	_canvas.draw_circle(c, 4.0, _a(colour.darkened(0.15)))
	_canvas.draw_circle(c + Vector2(0, 1), 2.5, _a(colour))
	_canvas.draw_rect(Rect2(c + Vector2(-2, -3), Vector2(2, 1)), _a(Color(1, 1, 1, 0.75)))
	_canvas.draw_arc(c, 5.0, 0.0, TAU, 14, _a(Color(Tempest.BRONZE, 0.9)), 1.0)
	return c


## The number's figures (FIGURE_ART) from `at`, their foot: `big` 40 px, else 20.
func _figures(at: Vector2, s: String, big: bool, colour: Color) -> void:
	var cell: float = 48.0 if big else 28.0
	for ch in s:
		var k: int = FIGURES.find(ch)
		_canvas.draw_texture_rect_region(FIGURE_ART, Rect2(at + Vector2(-3, 8.0 - cell), Vector2(cell, cell)), Rect2(k * cell, 0 if big else 48, cell, cell), colour)
		at.x += FIGURE_STEPS[0 if big else 1][k]


func _span(s: String, big: bool) -> float:
	var wide := 0.0
	for ch in s:
		wide += FIGURE_STEPS[0 if big else 1][FIGURES.find(ch)]
	return wide


## The dark edge and low shadow the numbers have, under a card's name: on a bright map its light colour alone is lost.
func _edge(at: Vector2, s: String, size: int, font: Font) -> void:
	for by: Vector2 in [Vector2(1, 1), Vector2.ZERO]:
		_canvas.draw_string_outline(font, at + by, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, NAME_EDGE, _a(Tempest.INK))


## A colour in the card being drawn, at its alpha.
func _a(c: Color) -> Color:
	return Color(c, c.a * _alpha)


## A pixelfx sheet played once: cell `age / FX_FRAMES`, centred on `at`, at FX_ALPHA; nothing once it has played.
func _fx(fx_name: String, at: Vector2, age: int, zoom := 1.0) -> void:
	if not _sheets.has(fx_name):  # kept, as _faces: loaded once
		var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(FX % fx_name + ".json"))
		var ok: bool = meta is Dictionary and ResourceLoader.exists(FX % fx_name + ".png")
		_sheets[fx_name] = [preload("res://view/_probe.gd").got(FX % fx_name + ".png"), int(meta.effect.frames), Vector2(meta.effect.frameSize[0], meta.effect.frameSize[1])] if ok else []
	var s: Array = _sheets[fx_name]
	var cell: int = age / FX_FRAMES
	if s.is_empty() or age < 0 or cell >= s[1]:
		return
	var size: Vector2 = s[2]
	_canvas.draw_texture_rect_region(s[0], Rect2(at - size * zoom / 2, size * zoom), Rect2(Vector2(cell * size.x, 0), size), _a(Color(1, 1, 1, FX_ALPHA)))


## Ultimate's name tag: a small plate in his colour with a point down at his head. It stays on screen near an edge;
## off screen his arrow shows instead.
func _tag(i: int) -> void:
	var tip: Vector2 = tag_tip(i)
	if i >= tags.size() or not tip.is_finite():
		return
	var plate: Rect2 = tag_plate(i)
	var his: Color = seat_colour(i)
	_canvas.draw_rect(plate, Tempest.PANEL)  # the theme's plum plate, the player's colour along its foot and in the point
	_canvas.draw_rect(Rect2(plate.position.x, plate.end.y - 2, plate.size.x, 2), his)
	_canvas.draw_colored_polygon(PackedVector2Array([tip - Vector2(4, 5), tip - Vector2(-4, 5), tip]), his)
	_canvas.draw_string(_font, plate.position + Vector2(4, 11), tags[i], HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_SIZE, Tempest.CREAM)


## His tag's plate in view px: over the point, nudged up past a lower player's plate it would overlap, as Ultimate
## stacks tags that meet. Only for a fighter whose tag_tip is finite.
func tag_plate(i: int) -> Rect2:
	var plates: Array[Rect2] = []  # the lower players' first, each once: asking itself for them took 80 ms with eight in a crowd
	for k in i + 1:
		var tip: Vector2 = tag_tip(k) if k < tags.size() else Vector2.INF
		if not tip.is_finite():
			plates.append(Rect2(-1e6, 0, 0, 0))  # none: it meets nobody's
			continue
		var w: float = _font.get_string_size(tags[k], HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_SIZE).x + 8.0
		var plate := Rect2(Vector2(clampf(tip.x - w / 2.0, 2.0, VIEW.x - w - 2.0), tip.y - 19.0), Vector2(w, 14))
		var moved := true
		var down := false  # once up would leave the top, stack below instead: each way only moves on, so it ends
		while moved:
			moved = false
			for other in plates:
				if plate.intersects(other):
					down = down or other.position.y - plate.size.y - 1.0 < 2.0
					plate.position.y = other.end.y + 1.0 if down else other.position.y - plate.size.y - 1.0
					moved = true
		plates.append(plate)
	return plates[i]


## Where his tag points, in view px; INF = no tag. Exactly when he has no arrow (his body's middle on screen), held
## 22 px under the top. Respawning, it rides the platform down with him and shows only once he does, as main.gd
## _place() draws him.
func tag_tip(i: int) -> Vector2:
	if gone.is_valid() and gone.call(i):
		return Vector2.INF
	var f: Fighter = sim.fighters[i]
	var lifted: bool = f.state == Fighter.State.RESPAWN and sim.winner() != i  # the winner stands at his point
	if f.state == Fighter.State.OUT or (lifted and f.state_frame < Fighter.RESPAWN_GONE) or sim.winner() != -1:  # no tags over the victory poses
		return Vector2.INF
	var feet: Vector2 = shown.call(i) if shown.is_valid() else Vector2(f.x, f.y) / float(Fighter.SUB)
	if not lifted and not on_screen(f):  # his arrow instead
		return Vector2.INF
	var head: Vector2 = world * (feet - Vector2(0, Fighter.HEIGHT_PX + (respawn_lift(f) if lifted else 0.0) + (raised.call(i) if raised.is_valid() else 0.0)))
	if f.state == Fighter.State.STUCK:  # he is in the floor to his thighs (carry.json)
		head.y += 20.0 * world.y.y
	return Vector2(head.x, maxf(head.y - TAG_LIFT, 22.0))


## World px a respawning fighter is drawn above his point: the platform coming down (MVP §8.6), held so his head
## stays RESPAWN_HEADROOM under the top of the world, room for his tag and a 24 view px margin (attack audit #36; the
## visual audit: the crest was cut and the tag pressed onto his head). The camera frames him where he is drawn.
static func respawn_lift(f: Fighter) -> float:
	var room: float = maxf(f.y / float(Fighter.SUB) - Fighter.HEIGHT_PX - RESPAWN_HEADROOM, 0.0)
	return minf(maxi(Fighter.RESPAWN_WAIT - f.state_frame, 0) * 2.0, room)


## A fighter who is alive and off screen gets his lens at the nearest edge (LENS: a 1 screen px ring here, his drawing
## inside it by _place_lenses, his tag under it), or the old triangle pointing at him (MVP §2.5).
func _arrow(i: int) -> void:
	var l: Dictionary = lens(i)
	if not l.is_empty():
		_ring(l.at, l.r, l.colour, l.warn)
		if i < tags.size():
			_text_centred(Vector2(l.at.x, minf(l.at.y + l.r + 12.0, VIEW.y - 6.0)), tags[i], TAG_SIZE, Tempest.CREAM)
		return
	var tri: PackedVector2Array = arrow(i)
	if tri.is_empty():
		return
	_canvas.draw_colored_polygon(tri, seat_colour(i))
	_canvas.draw_polyline(tri + PackedVector2Array([tri[0]]), Color(1, 1, 1, 0.9), 1.5)
	var at: Vector2 = arrow_label(i)
	if at.is_finite():
		_text_centred(at + Vector2(0, 4), tags[i], TAG_SIZE, Tempest.CREAM)


## The middle of his tag's words beside his arrow, inward past its foot, in view px; INF with no arrow or tag. Off screen
## he is told apart by his name or CPU number as well as his colour (QA style audit #10).
func arrow_label(i: int) -> Vector2:
	var tri: PackedVector2Array = arrow(i)
	if tri.is_empty() or i >= tags.size():
		return Vector2.INF
	var half: float = _font.get_string_size(tags[i], HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_SIZE).x / 2.0
	var foot: Vector2 = (tri[1] + tri[2]) / 2.0
	var inward: Vector2 = (foot - tri[0]).normalized()
	var at: Vector2 = foot + inward * (absf(inward.x) * half + absf(inward.y) * 6.0 + 4.0)
	return at.clamp(Vector2(half + 2.0, 10.0), VIEW - Vector2(half + 2.0, 6.0))


## Whether his whole body (WIDTH_PX x HEIGHT_PX round his middle) is in the camera's view. Once any part leaves it, his
## arrow shows and his tag goes (the visual audit: half off the edge with no marker).
func on_screen(f: Fighter) -> bool:
	return Rect2(Vector2.ZERO, VIEW).grow(0.5).encloses(_body_box(f))


## His body box in view px, from the camera's view without the screen shake.
func _body_box(f: Fighter) -> Rect2:
	var mid := Vector2(f.x, f.y - Fighter.HEIGHT / 2) / float(Fighter.SUB)
	var body := Rect2(-Fighter.WIDTH_PX / 2.0, -Fighter.HEIGHT_PX / 2.0, Fighter.WIDTH_PX, Fighter.HEIGHT_PX)  # his own body, not the camera's margin (wave1 review #2)
	return Rect2(_still() * (mid + body.position), world.basis_xform(body.size))


## `world` without the screen shake: the arrows are the anchor that finds a launched fighter, so they hold still.
func _still() -> Transform2D:
	return Transform2D(world.x, world.y, world.origin - shake)


## Fighter i's arrow in view px, or none: he is OUT, respawning (gone, or on a platform the camera brings into view),
## or his centre is in the camera's view.
func arrow(i: int) -> PackedVector2Array:
	var f: Fighter = sim.fighters[i]
	if (gone.is_valid() and gone.call(i)) or f.state == Fighter.State.OUT or f.state == Fighter.State.RESPAWN:
		return PackedVector2Array()
	var body: Vector2 = _still() * (Vector2(f.x, f.y - Fighter.HEIGHT / 2) / float(Fighter.SUB))
	if on_screen(f):
		return PackedVector2Array()
	var edge := body.clamp(Vector2(14, 14), VIEW - Vector2(14, 14))
	var dir := (body - edge).normalized()
	if dir == Vector2.ZERO:  # his middle well in view, part of his box off: point past the side it leaves by
		var box: Rect2 = _body_box(f)
		dir = Vector2(maxf(box.end.x - VIEW.x, 0.0) - maxf(-box.position.x, 0.0), maxf(box.end.y - VIEW.y, 0.0) - maxf(-box.position.y, 0.0)).normalized()
		edge = Vector2(edge.x if dir.x == 0.0 else (VIEW.x - 14.0 if dir.x > 0.0 else 14.0), edge.y if dir.y == 0.0 else (VIEW.y - 14.0 if dir.y > 0.0 else 14.0))
	var side := dir.orthogonal() * 9.0
	return PackedVector2Array([edge + dir * 13.0, edge - dir * 5.0 + side, edge - dir * 5.0 - side])


## The lens's ring, its outside at `r`; with `warn` three times as thick, white outside its colour.
func _ring(at: Vector2, r: float, c: Color, warn := false) -> void:
	if warn:
		_canvas.draw_arc(at, r - RING / 2.0, 0.0, TAU, 48, Color.WHITE, RING)
		r -= RING
	var w: float = RING_WARN - RING if warn else RING
	_canvas.draw_arc(at, r - w / 2.0, 0.0, TAU, 48, c, w)


func _band(r: Rect2, alpha := 0.5) -> void:
	_canvas.draw_rect(r, Color(Tempest.INK, alpha))
	_canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), Color(Tempest.BRONZE, alpha * 0.8))
	_canvas.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 1), Vector2(r.size.x, 1)), Color(Tempest.BRONZE, alpha * 0.8))


## A name cut to `room` view px: a long one would run into the next card's head.
func _clip(s: String, size: int, room: float, font: Font = null) -> String:
	var f: Font = font if font != null else _font
	if f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= room:
		return s
	var cut := s
	while cut.length() > 1 and f.get_string_size(cut + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		cut = cut.substr(0, cut.length() - 1)
	return cut + "…"  # one ellipsis glyph, not two full stops (style audit #26)


## Outlined text.
func _text(at: Vector2, s: String, size: int, colour: Color, outline := Color.BLACK, font: Font = null) -> void:
	var f: Font = font if font != null else _font
	_canvas.draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, Color(outline, outline.a * colour.a))
	_canvas.draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)


## A Cinzel callout centred on `at` that pops in: POP larger at `age` 0, settled by POP_FRAMES.
func _pop(at: Vector2, s: String, size: int, colour: Color, age: int) -> void:
	var k: float = 1.0 + POP * maxi(POP_FRAMES - age, 0) / POP_FRAMES
	_canvas.draw_set_transform(at * (1.0 - k), 0.0, Vector2(k, k))  # scaled about `at`
	_text_centred(at, s, size, colour, true)
	_canvas.draw_set_transform(Vector2.ZERO)


## head: in Cinzel (titles, the winner); else Alegreya.
func _text_centred(at: Vector2, s: String, size: int, colour: Color, head := false) -> void:
	var f: Font = _head if head else _font
	var w: float = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_text(at - Vector2(w / 2, 0), s, size, colour, Color.BLACK, f)


func tick() -> void:
	var _t0 := Time.get_ticks_usec()
	_t_tick()
	preload("res://view/_probe.gd").add("hud.tick", Time.get_ticks_usec() - _t0)


func heard(events: Array[Dictionary]) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_heard(events)
	preload("res://view/_probe.gd").add("hud.heard", Time.get_ticks_usec() - _t0)


func _process(_delta: float) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__process(_delta)
	preload("res://view/_probe.gd").add("hud._process", Time.get_ticks_usec() - _t0)
