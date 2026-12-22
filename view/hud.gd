class_name Hud
extends CanvasLayer
## The HUD (MVP §2.5, §11 Track D): a meter per fighter along the bottom, the winner banner, the key hint, the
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
## Each fighter's HUD bust (on his damage card) and stock head, cut 1:1 from the select's portraits by tools/art/ui/hud_heads.py.
const BUST := "res://art/ui/portraits/hud/%s_bust.png"  # 42 x 42, drawn 1:1 (style audit #2: no scaling to mush)
const STOCK := "res://art/ui/portraits/hud/%s_stock.png"  # 15 x 15, drawn 1:1
const SHAKE_FRAMES := 12

static var dev := OS.is_debug_build()  # F2, the period, F4 and the online ping line: an exported release has none; tests flip it
const TAG_SIZE := 11  # the name tag's font size: very small, as asked
const RESPAWN_HEADROOM := 36.0  # world px over a respawning head: his tag (~22) and a 12 px (24 view px) margin
const TAG_LIFT := 24.0  # view px from the top of his body box to the tag's point: clear of the head in tall poses (the Ronin's fall)
## The reacting HUD (VFX_KO_SPEC_v2 §7, decisions 34, 35, 119): each a look the owner samples, so each has a switch.
const STOCK_LOSS := true  # a lost stock pales, drops and fades; the card nudges (35)
const KO_GLINT := true  # a glint on the card of whoever scored the KO (34)
const CARD_FADE := true  # a card fades while a fighter stands behind it (119)
const LOST_PALE := 6  # sim frames the lost stock pales before it drops
const LOST_FRAMES := 20  # then it drops 6 px and fades out over the other 14
const NUDGE_FRAMES := 8  # the card's 2 px nudge eases back over these
const FX := "res://art/ui/fx/%s"  # pixelfx sheets: <name>.png, cells in a row, <name>.json gives the count and size
const FX_ALPHA := 0.4
const FX_FRAMES := 5  # sim frames per cell: the sheets' 90 ms
const BURST_SCALE := 0.5  # the burst sheet is 112 px wide; over a 15 px head at full size it reads loud
const FADED := 0.45  # a card's alpha with a fighter behind it
const NEVER := -(1 << 30)
## Match flow and the meter's feel (decisions 45, 46, 120, 123, 124): each a look the owner samples, so each has a switch.
const COUNTDOWN := true  # 3, 2, 1, GO from the sim's start_left (45)
const COUNT_EMBER := true  # the ember sheet behind each numeral; drop it if the sample reads loud
const GAME_BEAT := true  # "GAME" 12 frames after the final KO, the winner's name 30 after (46); off: the old band
const GAME_AT := 12
const NAME_AT := 42
const BEAT_OUT := 12  # ticks the GAME beat fades out over as the results fade in, not cut in one frame
const POP := 0.25  # a numeral or GAME pops in at 1.25x and settles to 1.0 over POP_FRAMES
const POP_FRAMES := 8
const PERCENT_FEEL := true  # the meter's pop and shake grow with the hit; the tenths and % sign smaller (120)
const PLACE_ON_OUT := true  # an OUT card shows the place he went out in (123)
const LAST_STOCK_PULSE := true  # the last stock's ring pulses (124)
const PULSE_FRAMES := 40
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
var game_age := -1  # sim frames since the final KO, once the win stands (main.gd); -1 = none
var corner := ""  # online: the room's code (a debug build adds ping and rollback), top right
var world := Transform2D(0.0, Vector2(WORLD_SCALE, WORLD_SCALE), 0.0, Vector2.ZERO)  # world px to view px: the camera's (main.gd)
var shown := Callable()  # func(i) -> where fighter i is drawn, world px (main.gd: eased online); unset: his sim position
var shake := Vector2.ZERO  # the screen shake in view px that `world` carries (main.gd _look): the arrows leave it out
var _canvas := Node2D.new()
var _faces := {}  # fighter -> [his 42 px bust, his 15 px stock head] (either may be null)
var _font: Font = Tempest.BODY
var _head: Font = Tempest.HEAD  # the damage, the winner, the lobby: Cinzel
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
var kos := PackedInt32Array([0, 0, 0, 0])  # the match's KOs each fighter scored, for the results (heard())
var sds := PackedInt32Array([0, 0, 0, 0])  # and his falls that nobody caused
var _fade := PackedFloat32Array()  # each card's alpha, easing to FADED while a fighter is behind it
var _alpha := 1.0  # the card being drawn's alpha, for every colour in it
var _sheets := {}  # fx name -> [texture, cells, cell size]


func _init() -> void:
	layer = 5
	add_child(_canvas)
	_canvas.draw.connect(_paint)


## A line in the middle of the screen for a while, e.g. "Stick jump off" (2 s).
func show_message(text: String, frames := 120) -> void:
	_message = text
	_message_left = frames


## Once per physics frame, after the sim stepped (or not, when paused).
func tick() -> void:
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
			Sfx.ui("count_go" if count == "GO" else "count_" + count)
		_count_heard = count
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
func _process(_delta: float) -> void:
	if _stale:
		_stale = false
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


## Each step's events (main.gd): a KO's scorer glints. Online a "ko" comes only once confirmed (net/rollback.gd
## _held), so no rollback takes a glint back. Before the sim sends `attacker`, or for a fall nobody caused (-1), none.
func heard(events: Array[Dictionary]) -> void:
	for e in events:
		if e.type == "ko":
			Sfx.ui("stock_pop")  # from the event, not the predicted lives: a rollback cannot take the sound back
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


## Card i's plate in view px, along the bottom.
func card(i: int) -> Rect2:
	var centre := Vector2(VIEW.x * (i + 1) / (sim.fighters.size() + 1), VIEW.y - METER.y / 2 - 8)
	return Rect2(centre - METER / 2, METER)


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


## 0 to 1: the pulse on fighter i's ring round his last stock, from the sim frame (it holds while paused); 0 with more
## stocks, out, or in a one-stock match, where every stock is the last.
func last_pulse(i: int) -> float:
	var f: Fighter = sim.fighters[i]
	if not LAST_STOCK_PULSE or f.lives != 1 or sim.start_lives <= 1 or f.state == Fighter.State.OUT:
		return 0.0
	return 0.5 - 0.5 * cos(sim.frame * TAU / PULSE_FRAMES)


func _paint() -> void:
	if sim == null:
		return
	for i in 0 if lobby else sim.fighters.size():
		_tag(i)  # under the meters: a fighter low on the screen has his tag where they stand
	for i in 0 if lobby else sim.fighters.size():
		_meter(i)
	for i in 0 if lobby else sim.fighters.size():
		_arrow(i)  # over every meter: with 3 or 4 fighters, one falling beside a ledge has his arrow where they stand
	var top := 6.0
	if hint or debug:  # keyboard 1's keys and the pads (MVP §2.5); with the F1 overlay the dev keys too
		var lines := PackedStringArray([_keys_hint()])
		if debug:
			lines.append(ONLINE_KEYS if online else (DEBUG_KEYS if dev else DEBUG_KEYS.replace(DEV_KEYS, "")))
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
		_text(Vector2(VIEW.x - 12 - _font.get_string_size(corner, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, top + 16), corner, 16, Tempest.CREAM)
	var clock: String = MatchClock.text(sim)
	if clock != "" and banner == "" and not results and (sim.winner() == -1 or sim.timed_out()):  # top centre, under the hint's band; quiet until its last seconds; gone once a knockout has won, as `frame` counts on
		_text_centred(Vector2(VIEW.x / 2, top + 20), clock, 22, Tempest.GOLD if MatchClock.seconds_left(sim) <= MatchClock.LOW else Tempest.CREAM, true)
	if banner != "":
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
			var won: String = "%s WINS" % ResultsScreen.fighter_name(sim.fighter_names, tags, w, bots).to_upper()
			_text_centred(Vector2(VIEW.x / 2, 298), won, 22, Color(colours[w].lightened(0.45), out), true)
	elif w != -1 and banner == "" and not results:
		_band(Rect2(0, 200, VIEW.x, 100), 0.7)
		var won: String = "DRAW" if w == -2 else "%s WINS" % ResultsScreen.fighter_name(sim.fighter_names, tags, w, bots).to_upper()  # as the results name him
		_text_centred(Vector2(VIEW.x / 2, 250), won, 38, Tempest.CREAM if w < 0 else colours[w].lightened(0.45), true)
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


func _meter(i: int) -> void:
	var f: Fighter = sim.fighters[i]
	var box: Rect2 = card(i)
	var lost: int = lost_age(i) if STOCK_LOSS else -NEVER
	if lost < NUDGE_FRAMES:  # the card dips 2 px as the stock goes, and eases back
		box.position.y += roundf(2.0 * (NUDGE_FRAMES - lost) / NUDGE_FRAMES)
	_alpha = _fade[i] if _fade.size() > i else 1.0
	var out: bool = f.state == Fighter.State.OUT
	var dim: float = 0.4 if out else 1.0
	var hit: float = float(shake_left(i)) / SHAKE_FRAMES  # 1 as a hit lands, then 0
	_frame.modulate_color = _a(Color.WHITE)
	_canvas.draw_style_box(_frame, box)  # the bronze filigree plate (Tempest.frame_box), dimmed when he is out
	_frame.modulate_color = Color.WHITE  # _plate draws with it too
	if out:
		_canvas.draw_rect(box.grow(-3), _a(Color(Tempest.INK, 0.5)))
	var inner := box.grow(-5)
	if not out:  # heat: a warm glow behind the number, growing with his damage
		var heat: float = clampf(f.percent / 150000.0, 0.0, 1.0)  # percent is in thousandths
		var hc: Color = percent_colour(f.percent)
		for k in 3:
			var g := Rect2(inner.position + Vector2(8 - k * 3, 20 - k * 3), Vector2(90 + k * 6, 26 + k * 6))
			_canvas.draw_rect(g.intersection(inner), _a(Color(hc, (0.05 + 0.1 * heat) * (1.0 - k * 0.3))))
	_canvas.draw_rect(Rect2(inner.position, Vector2(inner.size.x, 1)), _a(Color(1, 0.94, 0.8, 0.08 * dim)))  # bevel light
	_canvas.draw_rect(Rect2(inner.position + Vector2(0, inner.size.y - 1), Vector2(inner.size.x, 1)), _a(Color(0, 0, 0, 0.35)))
	_canvas.draw_rect(Rect2(box.position + Vector2(3, 6), Vector2(3, box.size.y - 12)), _a(Color(colours[i], dim)))  # his colour
	if hit > 0.0:  # an ember edge as the hit lands
		_canvas.draw_rect(box.grow(-2), _a(Color(Tempest.EMBER.lightened(0.2), 0.7 * hit)), false, 1.0)
	var who_label: String = labels[i] if i < labels.size() else "P%d" % (i + 1)
	_text(box.position + Vector2(14, 15), _clip(who_label, 13, box.size.x - 70.0), 13, _a(Color(colours[i].lightened(0.4), dim)))
	var at := box.position + Vector2(14, 48) + jiggle(i).round()
	var grey := _a(Color(0.6, 0.56, 0.62))
	if out and PLACE_ON_OUT:  # the place he went out in, "4th", and a small OUT after it
		var place: String = placing(i)
		_text(at, place, 28, grey, Color.BLACK, _head)
		_text(at + Vector2(_head.get_string_size(place, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 6, 0), "OUT", 13, grey, Color.BLACK, _head)
	elif out:
		_text(at, "OUT", 28, grey, Color.BLACK, _head)
	else:
		var c := percent_colour(f.percent).lerp(Color.WHITE, 0.6 * hit)  # a flash as it rises
		var line := Color(1, 0.85, 0.8, 0.9) if c.get_luminance() < 0.3 else Color.BLACK
		if PERCENT_FEEL:  # the whole number large, the tenths and % sign smaller, popping about the number's middle
			var parts: PackedStringArray = percent_parts(f.percent)
			var big: float = _head.get_string_size(parts[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
			var k: float = percent_scale(i)
			var mid := at + Vector2(big / 2, -10)
			_canvas.draw_set_transform(mid * (1.0 - k), 0.0, Vector2(k, k))
			_text(at, parts[0], 28, _a(c), line, _head)
			_text(at + Vector2(big + 1, 0), parts[1], 17, _a(c), line, _head)
			_canvas.draw_set_transform(Vector2.ZERO)
		else:
			_text(at, percent_text(f.percent), 28, _a(c), line, _head)
	var who: String = String(sim.fighter_names[i]) if i < sim.fighter_names.size() else ""
	if who != "" and not _faces.has(who):  # kept: a texture loaded in _draw is freed before the frame draws it
		_faces[who] = [load(BUST % who) if ResourceLoader.exists(BUST % who) else null, load(STOCK % who) if ResourceLoader.exists(STOCK % who) else null]
	var face: Texture2D = _faces[who][0] if who != "" else null
	var head: Texture2D = _faces[who][1] if who != "" else null
	var bust := Rect2(box.end.x - 47, box.position.y + 8, 42, 42)  # the 42 px bust at 1 : 1
	if face != null:  # his bust on the card's right, in a thin bronze frame
		_canvas.draw_texture(face, bust.position, _a(Color(1, 1, 1, dim)))
		_canvas.draw_rect(bust, _a(Color(Tempest.BRONZE, 0.8 * dim)), false, 1.0)
	_fx("glint", bust.position + Vector2(9, 9), glint_age(i))  # he scored a KO: a glint on the helm's corner, not his face (look review #9)
	var ring: Color = colours[i].lerp(Color.WHITE, 0.6 * last_pulse(i))  # the last stock's ring pulses (124)
	_lives(f.lives, box.position + Vector2(box.size.x - 13, -1), ring, head, Rect2(0, 0, 15, 15) if head != null else Rect2(), lost)
	_alpha = 1.0


## Lives as icons from the right, his head when there is a portrait, else a gem; above 5, one icon and "×N". `lost`:
## sim frames since he lost one, which pales, then drops 6 px and fades in the next icon's place.
func _lives(lives: int, at: Vector2, colour: Color, face: Texture2D = null, head := Rect2(), lost := -NEVER) -> void:
	var heads: bool = face != null and head.size.x > 0.0
	for k in (1 if lives > 5 else lives):
		_stock(k, at, colour, face if heads else null, head)
	if lost < LOST_FRAMES:  # at 6+ the pale one drops beside the single icon, at 6 to 5 left of the five (look review #6)
		var slot: int = lives if lives <= 5 else 1
		var t: float = clampf(float(lost - LOST_PALE) / (LOST_FRAMES - LOST_PALE), 0.0, 1.0)
		var card_alpha_now: float = _alpha
		_alpha *= 1.0 - t
		var c: Vector2 = _stock(slot, at + Vector2(0, roundf(6.0 * t)), colour.lerp(Color(0.85, 0.83, 0.8), 0.7), face if heads else null, head, true)
		_alpha = card_alpha_now
		_fx("burst", c, lost, BURST_SCALE)
	if lives > 5:
		_text(at + Vector2(-46 if heads else -44, 5), "×%d" % lives, 13, _a(Color.WHITE))


## Stock icon k from the right, his head (face) or a gem; pale = the one just lost. Returns its centre.
func _stock(k: int, at: Vector2, colour: Color, face: Texture2D, head: Rect2, pale := false) -> Vector2:
	if face != null:
		var r := Rect2(at - Vector2(k * 18 + 8, 7), Vector2(15, 15))
		_canvas.draw_rect(r.grow(2), _a(colour))  # his colour round it, then a dark line, the head lifted to read
		_canvas.draw_rect(r.grow(1), _a(Color(0.12, 0.08, 0.06)))
		_canvas.draw_texture_rect_region(face, r, head, _a(Color(1.25, 1.25, 1.25) if pale else Color.WHITE))  # levels baked into the 15 px head
		return r.get_center()
	var c := at - Vector2(k * 12, 0)  # a small gem: dark rim, his colour, a lit facet
	_canvas.draw_circle(c, 5.0, _a(Color(0.12, 0.08, 0.06)))
	_canvas.draw_circle(c, 4.0, _a(colour.darkened(0.15)))
	_canvas.draw_circle(c + Vector2(0, 1), 2.5, _a(colour))
	_canvas.draw_rect(Rect2(c + Vector2(-2, -3), Vector2(2, 1)), _a(Color(1, 1, 1, 0.75)))
	_canvas.draw_arc(c, 5.0, 0.0, TAU, 14, _a(Color(Tempest.BRONZE, 0.9)), 1.0)
	return c


## A colour in the card being drawn, at its alpha.
func _a(c: Color) -> Color:
	return Color(c, c.a * _alpha)


## A pixelfx sheet played once: cell `age / FX_FRAMES`, centred on `at`, at FX_ALPHA; nothing once it has played.
func _fx(fx_name: String, at: Vector2, age: int, zoom := 1.0) -> void:
	if not _sheets.has(fx_name):  # kept, as _faces: loaded once
		var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(FX % fx_name + ".json"))
		var ok: bool = meta is Dictionary and ResourceLoader.exists(FX % fx_name + ".png")
		_sheets[fx_name] = [load(FX % fx_name + ".png"), int(meta.effect.frames), Vector2(meta.effect.frameSize[0], meta.effect.frameSize[1])] if ok else []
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
	var colour: Color = colours[i]
	_canvas.draw_rect(plate, Tempest.PANEL)  # the theme's plum plate, the player's colour along its foot and in the point
	_canvas.draw_rect(Rect2(plate.position.x, plate.end.y - 2, plate.size.x, 2), colour)
	_canvas.draw_colored_polygon(PackedVector2Array([tip - Vector2(4, 5), tip - Vector2(-4, 5), tip]), colour)
	_canvas.draw_string(_font, plate.position + Vector2(4, 11), tags[i], HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_SIZE, Tempest.CREAM)


## His tag's plate in view px: over the point, nudged up past a lower player's plate it would overlap, as Ultimate
## stacks tags that meet. Only for a fighter whose tag_tip is finite.
func tag_plate(i: int) -> Rect2:
	var tip: Vector2 = tag_tip(i)
	var w: float = _font.get_string_size(tags[i], HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_SIZE).x + 8.0
	var plate := Rect2(Vector2(clampf(tip.x - w / 2.0, 2.0, VIEW.x - w - 2.0), tip.y - 19.0), Vector2(w, 14))
	var moved := true
	var down := false  # once up would leave the top, stack below instead: each way only moves on, so it ends
	while moved:
		moved = false
		for j in i:
			if j < tags.size() and tag_tip(j).is_finite() and plate.intersects(tag_plate(j)):
				var other: Rect2 = tag_plate(j)
				down = down or other.position.y - plate.size.y - 1.0 < 2.0
				plate.position.y = other.end.y + 1.0 if down else other.position.y - plate.size.y - 1.0
				moved = true
	return plate


## Where his tag points, in view px; INF = no tag. Exactly when he has no arrow (his body's middle on screen), held
## 22 px under the top. Respawning, it rides the platform down with him and shows only once he does, as main.gd
## _place() draws him.
func tag_tip(i: int) -> Vector2:
	var f: Fighter = sim.fighters[i]
	var lifted: bool = f.state == Fighter.State.RESPAWN and sim.winner() != i  # the winner stands at his point
	if f.state == Fighter.State.OUT or (lifted and f.state_frame < Fighter.RESPAWN_GONE) or sim.winner() != -1:  # no tags over the victory poses
		return Vector2.INF
	var feet: Vector2 = shown.call(i) if shown.is_valid() else Vector2(f.x, f.y) / float(Fighter.SUB)
	if not lifted and not on_screen(f):  # his arrow instead
		return Vector2.INF
	var head: Vector2 = world * (feet - Vector2(0, Fighter.HEIGHT_PX + (respawn_lift(f) if lifted else 0.0)))
	if f.state == Fighter.State.STUCK:  # he is in the floor to his thighs (carry.json)
		head.y += 20.0 * world.y.y
	return Vector2(head.x, maxf(head.y - TAG_LIFT, 22.0))


## World px a respawning fighter is drawn above his point: the platform coming down (MVP §8.6), held so his head
## stays RESPAWN_HEADROOM under the top of the world, room for his tag and a 24 view px margin (attack audit #36; the
## visual audit: the crest was cut and the tag pressed onto his head). The camera frames him where he is drawn.
static func respawn_lift(f: Fighter) -> float:
	var room: float = maxf(f.y / float(Fighter.SUB) - Fighter.HEIGHT_PX - RESPAWN_HEADROOM, 0.0)
	return minf(maxi(Fighter.RESPAWN_WAIT - f.state_frame, 0) * 2.0, room)


## A fighter who is alive and off screen gets a triangle at the nearest edge, pointing at him (MVP §2.5).
func _arrow(i: int) -> void:
	var tri: PackedVector2Array = arrow(i)
	if tri.is_empty():
		return
	_canvas.draw_colored_polygon(tri, colours[i])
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
	if f.state == Fighter.State.OUT or f.state == Fighter.State.RESPAWN:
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


func _band(r: Rect2, alpha := 0.5) -> void:
	_canvas.draw_rect(r, Color(Tempest.INK, alpha))
	_canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), Color(Tempest.BRONZE, alpha * 0.8))
	_canvas.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 1), Vector2(r.size.x, 1)), Color(Tempest.BRONZE, alpha * 0.8))


## The meter name stops before the bust. A ten-letter name after the fighter is wider than that gap.
func _clip(s: String, size: int, room: float) -> String:
	if _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= room:
		return s
	var cut := s
	while cut.length() > 1 and _font.get_string_size(cut + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		cut = cut.substr(0, cut.length() - 1)
	return cut + "…"  # one ellipsis glyph, not two full stops (style audit #26)


## Outlined text; a dark colour (the meter near 300 %) gets a light outline so it still reads.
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
