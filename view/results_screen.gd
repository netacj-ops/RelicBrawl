class_name ResultsScreen
extends CanvasLayer
## The results (the owner: "the rest of the ui like this player wins needs to be in our theme"): over the frozen fight,
## a slow plum fade; the winner large, in his victory pose, graded into the dusk; his name in Cinzel in his colour
## between thin rules, like THE TEMPEST; every player's place, stocks left and falls; and two themed buttons:
## again (Enter or Start) and choose a stage (Esc or Back) — online, again and leave. view/main.gd opens it a second
## after the last KO and acts on its signals. Calm: a fade and the light rain, nothing loud.

signal again
signal back
signal fighters  # the fighter select: offline for everyone, with no trip through the stage select; online for this player

const GRADE := Color(0.9, 0.85, 0.9)
const FADE := 0.6  # seconds the screen fades in over the frozen fight
const POSE_AFTER_FADE := true  # decision 52: the winner's pose starts once the fade is done, so all of it is seen
const KEYS_HINT := "Arrows: choose      Enter: confirm      %s"
const PAD_HINT := "D-pad or stick: choose      Right button: confirm      Start: %s      Bottom button: back"
const PLACES: PackedStringArray = ["1st", "2nd", "3rd", "4th"]

## Set before the screen is made, by whoever hears view/main.gd's `match_over` (the ladder, a replay): main puts them
## back to these values before each match_over.
static var next_label := "Again"  # the first button's word
static var notes := PackedStringArray()  # lines under the rows
static var more: Array = []  # extra buttons: [label: String, pressed: Callable] each

var _stats: MatchStats = null  # the match's numbers (view/match_stats.gd), or null: the old one-line rows

var line: Label = null  # online: who is choosing a fighter, who has taken another (view/main.gd writes it)
var _figure: FramePlayer
var _loser: FramePlayer  # the beaten fighter of a two-player match in his drawn defeat, if he has one (view/poses.gd)
var _tally: Array = []  # [KOs scored, falls nobody caused] by player (the HUD's count), or empty
var _hurt := PackedInt32Array()  # each player's damage when the clock ended the match (it decides between level stocks), or empty
var _names := PackedStringArray()
var _sim_names := PackedStringArray()  # each player's fighter, "gladiator"
var _bots: Array[bool] = []  # who is a CPU: a typed name may start with "CPU" too
var _online := false
var _t := 0.0
var _armed: BaseButton = null
var _buttons: Array[Button] = []  # again, back, offline change fighters: disabled until the reveal ends


## sim: the ended match; colours: the players'; start_lives: each one's stocks at the start; online: the buttons say
## leave, not choose a stage.
## `names`: what each player is called (the HUD's tags: his name, or "CPU"); none = "Player N". `bots`: who is a CPU.
## `tally`: [KOs each player scored, his falls nobody caused] as the HUD counted them, shown with 3 or 4 fighters
## (with 2 they only repeat the other's falls); view only: online a late joiner may have heard fewer.
## `extra`, all optional: "stats": MatchStats, every row gets its numbers; "frames": the fight's length, shown as
## Time m:ss; "header": a line of the set ("Set 1 - 0"); "rows": the places to show instead of this sim's (a
## decider: the first match's, its winner first).
func _init(sim: Sim, colours: Array[Color], start_lives: int, online: bool, names := PackedStringArray(), bots: Array[bool] = [],
		tally: Array = [], extra := {}) -> void:
	_stats = extra.get("stats")
	_tally = tally if sim.fighters.size() > 2 and tally.size() == 2 else []
	if sim.timed_out():
		for f: Fighter in sim.fighters:
			_hurt.append(f.percent)
	_names = names
	_bots = bots
	_online = online
	for n in sim.fighter_names:
		_sim_names.append(String(n))
	layer = 8  # over the HUD (5), under the menus (10)
	add_child(Transition.Calm.new())  # the frozen fight, drained a little, under the fade
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.modulate.a = 0.0
	add_child(root)
	create_tween().tween_property(root, "modulate:a", 1.0, FADE)
	var dim := ColorRect.new()
	dim.color = Color(Tempest.INK, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	Tempest.stone(root, 0.18)
	var rain := Tempest.Rain.new()
	rain.alpha = 0.18
	root.add_child(rain)
	var w: int = sim.winner()
	if w >= 0:  # the winner, twice his size, in a soft pool of warm light, on a soft shadow
		var glow := TextureRect.new()
		var ramp := Gradient.new()
		ramp.set_color(0, Color(Tempest.GOLD, 0.16))
		ramp.set_color(1, Color(Tempest.GOLD, 0.0))
		var light := GradientTexture2D.new()
		light.gradient = ramp
		light.fill = GradientTexture2D.FILL_RADIAL
		light.fill_from = Vector2(0.5, 0.5)
		light.fill_to = Vector2(0.5, 0.0)
		light.width = 64
		light.height = 64
		glow.texture = light
		glow.stretch_mode = TextureRect.STRETCH_SCALE
		glow.position = Vector2(80, 180)
		glow.size = Vector2(360, 330)
		root.add_child(glow)
		var shadow := Panel.new()
		var oval := StyleBoxFlat.new()
		oval.bg_color = Color(0, 0, 0, 0.28)
		oval.set_corner_radius_all(8)
		shadow.add_theme_stylebox_override("panel", oval)
		shadow.position = Vector2(196, 438)
		shadow.size = Vector2(128, 12)
		root.add_child(shadow)
		var name: String = sim.fighter_names[w] if not sim.fighter_names.is_empty() else "gladiator"
		_figure = FramePlayer.new(name)
		_figure.position = Vector2(260, 446)
		var face: int = sim.fighters[w].facing
		_figure.scale = Vector2(2.0 if face >= 0 else -2.0, 2.0)  # twice his size, turned the way he won
		_figure.modulate = GRADE
		var holder := Node2D.new()
		holder.add_child(_figure)
		root.add_child(holder)
		if Poses.DEFEAT and sim.fighters.size() == 2:  # the loser sits beaten at his own size, turned to the winner; clear of the plate at x 452
			_loser = FramePlayer.new(sim.fighter_names[1 - w] if not sim.fighter_names.is_empty() else "gladiator")
			if _loser.anims.has("lose"):
				_loser.position = Vector2(402, 446)
				_loser.scale = Vector2(-1.0, 1.0)
				_loser.modulate = GRADE.darkened(0.2)
				holder.add_child(_loser)
			else:
				_loser.free()
				_loser = null
	var plate := PanelContainer.new()  # the filigree frame round the places (the theme's panel)
	var tall: bool = _stats != null and sim.fighters.size() > 2  # three lines a row: less air round them, and no beaten fighter to keep clear of
	plate.position = Vector2(372, 40) if tall else Vector2(452, 56)
	plate.custom_minimum_size = Vector2(574 if tall else 494, 0)
	root.add_child(plate)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3 if tall else 6)
	plate.add_child(col)
	var title: String = "DRAW" if w < 0 else "%s WINS" % _fighter(w).to_upper()
	if w >= 0 and w < sim.rules.teams.size():
		title = "TEAM %s WINS" % "AB"[sim.rules.teams[w]]
	var run: String = Horde.heading(w)  # a lost horde run: its KOs, and nobody's victory
	if run != "":
		title = run
	var who := Tempest.heading(title, 48 if title.length() <= 12 else 36)  # a 10-letter name still fits the column
	if w >= 0 and run == "":
		who.material = null  # his colour, not gilt: the emboss shadow stays
		who.add_theme_color_override("font_color", colours[w].lightened(0.45))
	col.add_child(who)
	var sub := Tempest.heading(Horde.NAMES[Horde.MODES.find(Horde.mode)].to_upper() if run != "" else ("V I C T O R Y" if w >= 0 else "N O   V I C T O R"), 14)
	var sprig: Texture2D = Tempest.painted("results_laurel_small")
	if w >= 0 and run == "" and sprig != null:  # a gilt laurel sprig either side of VICTORY
		var victory := HBoxContainer.new()
		victory.alignment = BoxContainer.ALIGNMENT_CENTER
		victory.add_theme_constant_override("separation", 10)
		victory.add_child(_sprig(sprig, true))
		victory.add_child(sub)
		victory.add_child(_sprig(sprig, false))
		col.add_child(victory)
	else:
		col.add_child(sub)
	col.add_child(Tempest.divider(220))
	var head := PackedStringArray()
	if extra.has("frames"):
		head.append("Time %d:%02d" % [int(extra.frames) / 3600, int(extra.frames) / 60 % 60])
	if str(extra.get("header", "")) != "":
		head.append(str(extra.header))
	if not head.is_empty():
		col.add_child(_quiet("      ".join(head), Tempest.CREAM))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 4 if tall else 18)
	col.add_child(gap)
	var score: Variant = extra.get("score")  # after a decider the first match's, as its rows
	if score == null and sim.rules.mode == MatchRules.Mode.TIME:
		score = sim.get("score")  # part 2's, a number a fighter
	for row: Array in extra.get("rows", placings(sim, start_lives)):
		col.add_child(_row(row, colours, score))
	for note in notes:
		col.add_child(_quiet(note, Tempest.MUTED))
	if online:
		line = _quiet("", Tempest.CREAM)  # always two lines high, and cut, never wrapped: the buttons under it do not move
		line.add_theme_font_size_override("font_size", 12)
		line.add_theme_constant_override("line_spacing", -2)
		line.custom_minimum_size.y = 32
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		col.add_child(line)
	else:
		var gap2 := Control.new()
		gap2.custom_minimum_size = Vector2(0, 4 if tall else 22)
		col.add_child(gap2)
	var buttons := HFlowContainer.new()  # a longer word or an extra button goes to a second row, not off the screen
	buttons.alignment = FlowContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("h_separation", 14)
	buttons.add_theme_constant_override("v_separation", 4)
	col.add_child(buttons)
	_buttons = [Menu.add_button(buttons, next_label, again.emit), Menu.add_button(buttons, "Leave" if online else "Choose a stage", back.emit)]
	_buttons.append(Menu.add_button(buttons, "Change fighter" if online else "Change fighters", fighters.emit))
	buttons.move_child(_buttons[2], 1)  # right beside Again, which stays first: the focus and Enter or Start do not change
	visibility_changed.connect(func() -> void:  # back from the fighter select (view/main.gd _show_results)
		if visible and not _buttons[0].disabled:
			_buttons[0].grab_focus())
	for pair: Array in more:
		_buttons.append(Menu.add_button(buttons, str(pair[0]), pair[1]))
	if online:  # Esc and Back ask first (view/main.gd _ask_leave): one press by mistake must not end the session
		root.add_child(Menu.HintBar.new(KEYS_HINT % "Esc twice: leave", PAD_HINT % "again", true))
	else:  # decision 152; at the top, as the HUD's cards are along the foot
		root.add_child(Menu.HintBar.new(KEYS_HINT % "Esc: choose a stage", PAD_HINT % "again", true))
	for b: Button in _buttons:
		b.disabled = true  # unseen results are not skipped: both wait for the reveal
	var reveal := create_tween().set_parallel()  # the reveal: the name, then the places one by one, the buttons
	for k in col.get_child_count():
		var part: Control = col.get_child(k)
		part.modulate.a = 0.0
		reveal.tween_property(part, "modulate:a", 1.0, 0.3).set_delay(0.35 + k * 0.09)
	reveal.finished.connect(_unlock)
	Sfx.ui("results_reveal")


static func _quiet(text: String, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", colour)
	return l


static func _sprig(tex: Texture2D, flip: bool) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.flip_h = flip
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	return r


## The reveal is over: the buttons work, Again has the focus.
func _unlock() -> void:
	for b: Button in _buttons:
		b.disabled = false
	_buttons[0].grab_focus()


## [place, player index, stocks left, falls]: the winner first, then by stocks left, on the clock by damage, then the last one out before the
## first (attack audit #23), then by player. Fighters level on all of those share a place (a draw: a shared 1st).
## With teams the winner's whole side comes first; a time match goes by the score.
static func placings(sim: Sim, start_lives: int) -> Array:
	var rows: Array = []
	var w: int = sim.winner()
	var teams: PackedInt32Array = sim.rules.teams
	var score: Variant = sim.get("score") if sim.rules.mode == MatchRules.Mode.TIME else null
	for i in sim.fighters.size():
		var f: Fighter = sim.fighters[i]
		var left: int = maxi(f.lives, 0)
		var out: int = f.out_frame if f.out_frame >= 0 else 1 << 30  # still in: after everyone out
		var first: bool = i == w or (w >= 0 and w < teams.size() and teams[i] == teams[w])
		var hurt: int = f.percent if sim.timed_out() and left > 0 and score == null else 0  # as Sim._leaders
		rows.append([0, i, left, maxi(start_lives - left, 0), 1 if first else 0, score[i] if score is PackedInt32Array else 0, -hurt, out])
	rows.sort_custom(func(a: Array, b: Array) -> bool:
		if a[4] != b[4]:
			return a[4] > b[4]
		if a[2] != b[2]:
			return a[2] > b[2]
		if a[5] != b[5]:
			return a[5] > b[5]
		if a[6] != b[6]:
			return a[6] > b[6]
		if a[7] != b[7]:
			return a[7] > b[7]
		return a[1] < b[1])
	for k in rows.size():
		var tie: bool = k > 0 and rows[k].slice(4) == rows[k - 1].slice(4) and rows[k][2] == rows[k - 1][2]
		rows[k][0] = rows[k - 1][0] if tie else k + 1
	for r in rows:
		r.resize(4)
	return rows


func _row(row: Array, colours: Array[Color], score: Variant = null) -> Control:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	var chip := ColorRect.new()
	chip.color = colours[row[1]]
	chip.custom_minimum_size = Vector2(4, 26)
	line.add_child(chip)
	var place := Label.new()
	place.text = PLACES[row[0] - 1]
	place.add_theme_font_override("font", Tempest.HEAD)
	place.add_theme_color_override("font_color", Tempest.GOLD if row[0] == 1 else Tempest.CREAM)
	place.custom_minimum_size = Vector2(60, 0)
	line.add_child(place)
	var name := Label.new()
	name.text = _name(row[1])
	name.custom_minimum_size = Vector2(170, 0)  # "Gladiator · CPU 2"
	line.add_child(name)
	var stats := Label.new()
	stats.text = "Stocks %d     Falls %d" % [row[2], row[3]]
	if not _tally.is_empty() and row[1] < _tally[0].size() and row[1] < _tally[1].size():
		stats.text = "Stocks %d   KOs %d   SD %d" % [row[2], _tally[0][row[1]], _tally[1][row[1]]]  # falls = the stocks gone
	var at_end: String = Hud.percent_text(_hurt[row[1]]) if row[1] < _hurt.size() and row[2] > 0 and score == null else ""  # a Time match goes by its score
	if at_end != "":
		stats.text = "Stocks %d     %s" % [row[2], at_end]
	if _stats != null:
		stats.text = stat_lines(_stats, row, _sim_names, score)
		if at_end != "":
			stats.text = stats.text.insert(stats.text.find("\n"), "   At %s" % at_end)
		stats.add_theme_font_size_override("font_size", 12)  # the longer line still fits the plate
		stats.add_theme_constant_override("line_spacing", -2)
		line.add_theme_constant_override("separation", 8)
		place.custom_minimum_size.x = 44
		name.custom_minimum_size.x = 150
	stats.add_theme_color_override("font_color", Tempest.MUTED)
	line.add_child(stats)
	return line


## A row's numbers from the match's stats: stocks, KOs, falls and self-destructs; damage dealt and taken; with 3 or 4
## fighters whom he KO'd. A time match (`score`: each fighter's) starts with his score.
static func stat_lines(stats: MatchStats, row: Array, fighters: PackedStringArray, score: Variant = null) -> String:
	var i: int = row[1]
	var text := "Stocks %d   KOs %d   Falls %d   SD %d" % [row[2], stats.kos[i], stats.falls[i], stats.sds[i]]
	if typeof(score) in [TYPE_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY] and i < score.size():
		text = "Score %+d   " % int(score[i]) + text.get_slice("   ", 1) + text.substr(text.find("   Falls"))  # nobody loses a stock: none shown
	text += "\nDealt %d %%   Taken %d %%" % [MatchStats.percent(stats.dealt[i]), MatchStats.percent(stats.taken[i])]
	var shown := PackedStringArray()
	for f in fighters:
		shown.append(FighterSelect.shown(f))
	var kod: String = stats.kod_line(i, shown)
	return text + ("\n" + kod if fighters.size() > 2 and kod != "" else "")


## A row's name: the fighter, then who played him as the HUD tags him, "Gladiator · CPU", "Gladiator · Neta".
func _name(i: int) -> String:
	var who: String = _names[i] if i < _names.size() and _names[i] != "" else "P%d" % (i + 1)
	var f: String = FighterSelect.shown(_sim_names[i]) if i < _sim_names.size() else "Player %d" % (i + 1)
	return "%s · %s" % [f, who]


## The fighter's name; in a mirror match with the HUD's tag first, "CPU Gladiator" or "P1 Gladiator".
func _fighter(i: int) -> String:
	return fighter_name(_sim_names, _names, i, _bots)


## _fighter's rule for any screen: the HUD's win banner names him the same way. `bots`: who is a CPU.
static func fighter_name(sim_names: PackedStringArray, names: PackedStringArray, i: int, bots: Array[bool] = []) -> String:
	if i >= sim_names.size() or sim_names[i] == "":  # "" = the sim's own moves: no fighter name
		return "Player %d" % (i + 1)
	var f: String = FighterSelect.shown(sim_names[i])
	var tag: String = names[i] if i < names.size() and i < bots.size() and bots[i] else "P%d" % (i + 1)  # "CPU 3" with two CPUs
	return "%s %s" % [tag, f] if sim_names.count(sim_names[i]) > 1 else f


func _process(delta: float) -> void:
	_t += delta
	var t: int = pose_frame()
	if _figure != null and not _figure.play("victory", t):
		_figure.play("idle", t)
	if _loser != null:
		_loser.play("lose", t)  # once, then held on its last drawing


## The frame of the winner's pose now: once in full from the end of the fade (decision 52), held on its first until then.
func pose_frame() -> int:
	return maxi(int((_t - (FADE if POSE_AFTER_FADE else 0.0)) * 60.0), 0)


func _input(event: InputEvent) -> void:
	if not visible:
		return  # the fighter select is up
	if _buttons[0].disabled and _confirms(event):
		get_viewport().set_input_as_handled()  # before view/main.gd's Enter and Start, and the GUI's Space and pad A
		return
	if event is InputEventKey and Menu.is_back(event):  # a pad's bottom button: Menu.pad_confirm, in two steps, so Change fighters is never left by surprise
		if _online:
			return  # online Esc reaches view/main.gd, which asks first; a second press leaves
		get_viewport().set_input_as_handled()
		back.emit()
		return
	if Menu.refocus(event, get_viewport(), _buttons[0]):
		return
	Menu.wasd(event, get_viewport())
	_armed = Menu.pad_confirm(event, get_viewport(), _armed, _buttons[1])


## A press or release that would pick a button: Enter, Space, the pad's A, B or Start.
static func _confirms(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key != null:
		return key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	var b := event as InputEventJoypadButton
	return b != null and b.button_index in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_START]
