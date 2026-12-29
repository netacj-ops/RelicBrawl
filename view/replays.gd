class_name Replays
extends RefCounted
## Replays: every offline match (not Training) records each seat's packed input per frame, the CPU seats as the bot
## produced them (record(), from view/main.gd's _advance); an online one is taken from its session when it ends. The
## last match is held in `last`. "Save replay" on the results (on_match_over()) writes it to
## user://replays/<yyyymmdd_hhmmss>.json; view/replay_screen.gd lists the files.
## Watching (watch()) starts the same fight and feeds the recorded inputs in place of the InputReader and the bots:
## seed + inputs is the whole match (core/sim.gd). A file of another build is refused: its numbers would not fit.
## At most CAP files; none is ever deleted but by the player's Yes on the list. Nothing is written headless or in a
## film run.

const DIR := "user://replays"
const CAP := 50
const MAX_FRAMES := 216000  # an hour: a fight left running longer is not kept
const LOST := 600  # a watched match with no winner this long after its last input does not fit this game: it ends
const FULL := "The replay list is full (50). Delete one first."
const OTHER_BUILD := "Made with another version of the game: it cannot be played."
const BROKEN := "This replay cannot be read."
const SAVED := "Replay saved"
const UNSAVED := "The replay could not be saved."
const NOTHING := "There is no match to save."
const NOT_HERE := "Replays are not saved in this run."
const SPEEDS: Array = [[1, 1], [1, 2], [2, 1]]  # [sim steps, every this many frames]
const SPEED_NAMES: PackedStringArray = ["1", "1/2", "2"]
const RULES := "res://core/match_rules.gd"  # MatchRules, once it is in: a Sim then takes the match's rules as its last argument

static var results_screen: GDScript = load("res://view/results_screen.gd")  # tests point it at a script that has `more` and `notes`
static var dir := DIR  # tests point it elsewhere (and may then write headless)
static var last: Dictionary = {}  # the match being recorded, or the last one: the file's keys, "inputs" still packed ints
static var play: Dictionary = {}  # the replay being watched; empty = none
static var play_sim: Sim = null  # the sim that plays it: another sim in the game means the fight was started again
static var at := 0  # frames fed
static var speed := 0  # into SPEEDS
static var paused := false  # the watcher's own pause panel is open
static var screen: CanvasLayer = null  # the list (view/replay_screen.gd), while it is open
static var _of: Sim = null  # the sim `last` is of
static var _tick := 0
static var _before: Dictionary = {}  # the game's own fighters and stage, put back when the watching ends
static var _build := ""


static func build() -> String:
	if _build == "":
		_build = BuildId.value()
		if OS.has_feature("editor"):  # run from source no build_id.json names the code, and another core plays another fight
			for file in DirAccess.get_files_at("res://core/"):
				if file.ends_with(".gd"):
					_build = (_build + FileAccess.get_sha256("res://core/" + file)).sha256_text().left(16)
	return _build


static func may_write() -> bool:
	return dir != DIR or (DisplayServer.get_name() != "headless" and not OS.has_feature("movie"))


static func watching(sim: Sim) -> bool:
	return play_sim != null and sim == play_sim


## True in a ladder, a horde or a trial (part 7): there each seat has its own stocks and a horde changes them in
## mid-match, which seed + inputs cannot play back, so these matches are not kept.
static func in_solo(main: Node) -> bool:
	var solo: Variant = main.get("solo")
	return solo is String and solo != ""


## Before a step of an offline fight: this frame's inputs are kept. A new sim is a new match; one not seen from its
## first frame, a training fight, a solo match and a watched replay are not recorded.
static func record(main: Node, inputs: PackedInt32Array) -> void:
	var sim: Sim = main.sim
	if Training.on or play_sim != null:
		return
	if in_solo(main):
		last = {}
		_of = null
		return
	if sim != _of:
		_of = sim
		last = {}
		if sim.frame == 0:
			last = _head(sim, main.seed_value, main.stage_id, sim.start_left, range(sim.fighters.size()).map(
				func(i: int) -> String: return "" if main._is_cpu(i) else PlayerNames.shown(i)))
	if last.is_empty() or sim.winner() != -1:  # after the last KO every input is neutral
		return
	if last.frames >= MAX_FRAMES:
		last = {}
		return
	last.inputs.append_array(inputs)
	last.frames += 1


## An online match that is decided, from its session: the inputs every peer agreed on, up to the win.
static func take_online(net: NetGame) -> void:
	var s: Rollback = net.session
	last = _head(s.sim, net._setup.seed, net.stage_id, Sim.START_COUNT, range(s.sim.fighters.size()).map(
		func(i: int) -> String: return "" if net.is_bot(i) else net.name_of(i)))
	var seats: Array[PackedInt32Array] = s.replay().inputs
	last.frames = s._won
	for f: int in s._won:
		for own in seats:
			last.inputs.append(own[f])


## A replay with no frames yet: all a Sim is made from. `names`: who plays each seat, "" = the CPU.
static func _head(sim: Sim, seed_value: int, stage: String, start: int, names: Array) -> Dictionary:
	var values := {}
	for key: StringName in Tuning.KEYS:
		values[String(key)] = sim.tuning.get(key)
	var rules: Variant = sim.get("rules")
	return {"build": build(), "seed": seed_value, "stage": stage, "fighters": Array(sim.fighter_names),
		"names": names.map(func(n: String) -> String: return n if n != "" else "CPU"), "cpus": names.map(func(n: String) -> bool: return n == ""),
		"lives": sim.start_lives, "time": sim.time_frames, "rules": rules.to_dict() if rules != null else {},
		"tuning": values, "start": start, "frames": 0, "inputs": PackedInt32Array()}


## The files, newest first.
static func files() -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir) if DirAccess.dir_exists_absolute(dir) else PackedStringArray():  # no folder before the first save
		if f.ends_with(".json"):
			out.append(dir + "/" + f)
	out.sort()
	out.reverse()
	return out


## Writes the last match. Returns the line to tell the player.
static func save() -> String:
	if last.is_empty() or last.frames == 0:
		return NOTHING
	if last.has("path"):  # a second press keeps no second copy
		return SAVED
	if not may_write():
		return NOT_HERE
	DirAccess.make_dir_recursive_absolute(dir)
	if files().size() >= CAP:
		return FULL
	var path: String = "%s/%s.json" % [dir, Time.get_datetime_string_from_system().replace("-", "").replace(":", "").replace("T", "_")]
	var out: Dictionary = last.duplicate()
	out.inputs = Marshalls.raw_to_base64(last.inputs.to_byte_array())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return UNSAVED
	var kept: bool = file.store_string(JSON.stringify(out))
	file.close()
	if not kept:  # a full disk: no half file stays in the list
		DirAccess.remove_absolute(path)
		return UNSAVED
	last.path = path
	return SAVED


## The file as a replay, every value checked: {"error": why} for one that is broken or of another build, without an
## engine error. `inputs` false: the list's rows only, the inputs left as text.
static func read(path: String, inputs := true) -> Dictionary:
	var json := JSON.new()
	if not FileAccess.file_exists(path) or json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {"error": BROKEN, "path": path}
	var d: Dictionary = json.data
	d.path = path
	d.error = BROKEN
	if not d.get("build") is String:
		return d
	if d.build != build():
		d.error = OTHER_BUILD
		return d
	for key: String in ["seed", "frames", "start", "lives", "time"]:
		if not _number(d.get(key)):
			return d
		d[key] = int(d[key])
	for pair: Array in [["stage", TYPE_STRING], ["inputs", TYPE_STRING], ["fighters", TYPE_ARRAY], ["names", TYPE_ARRAY], ["cpus", TYPE_ARRAY],
			["rules", TYPE_DICTIONARY], ["tuning", TYPE_DICTIONARY]]:
		if typeof(d.get(pair[0])) != pair[1]:
			return d
	var n: int = d.fighters.size()
	var known: PackedStringArray = Sim.fighter_list()
	if n < 2 or n > MatchRules.SEATS or d.names.size() != n or d.cpus.size() != n or not d.stage in StageView.IDS or d.frames <= 0 or d.frames > MAX_FRAMES or d.start < 0 or d.lives < 1 or d.time < 0:
		return d
	for i in n:
		if not d.fighters[i] is String or not d.fighters[i] in known or not d.names[i] is String or not d.cpus[i] is bool:
			return d
	for key: StringName in Tuning.KEYS:
		if not _number(d.tuning.get(String(key))):
			return d
	var text: String = d.inputs
	if text.length() != (d.frames * n * 4 + 2) / 3 * 4:  # base64 of that many bytes, padded
		return d
	if inputs:
		for c in text.to_ascii_buffer():  # Marshalls prints an engine error on a wrong letter
			if not ((c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or c in [43, 47, 61]):
				return d
		var bytes: PackedByteArray = Marshalls.base64_to_raw(text)
		if bytes.size() != d.frames * n * 4:
			return d
		d.inputs = bytes.to_int32_array()
	d.erase("error")
	return d


static func _number(v: Variant) -> bool:
	return v is float or v is int


## Every file as its list row (read() without the inputs), newest first.
## shortcut: each file is read whole for its few head values; with 50 long matches the list opens slowly: keep a
## small index file beside them if that is ever felt.
static func list() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for path in files():
		out.append(read(path, false))
	return out


## Only ever from the list's "Delete this replay?  Yes".
static func delete(path: String) -> void:
	if path.begins_with(dir + "/") and path.ends_with(".json"):
		DirAccess.remove_absolute(path)


## A row of the list in one line: date, fighters, stage, length; a file that cannot be played says why.
static func row_text(r: Dictionary) -> String:
	var said: PackedStringArray = row_words(r)
	return "%s   %s" % [said[1], said[0]] if r.has("error") else "%s   %s   %s" % [said[1].get_slice(", ", 0), said[0], said[1].get_slice(", ", 1) + "   " + said[1].get_slice(", ", 2)]


## The same in two: the fighters, with their players when `named`; the date, stage and length.
static func row_words(r: Dictionary, named := true) -> PackedStringArray:
	var stamp: String = String(r.get("path", "")).get_file().get_basename()
	var date: String = stamp
	if stamp.length() == 15:
		date = "%s-%s-%s %s:%s" % [stamp.substr(0, 4), stamp.substr(4, 2), stamp.substr(6, 2), stamp.substr(9, 2), stamp.substr(11, 2)]
	if r.has("error"):
		return PackedStringArray([r.error, date])
	var who := PackedStringArray()
	for i in r.fighters.size():
		who.append(FighterSelect.shown(r.fighters[i]) + (" (%s)" % r.names[i] if named else ""))
	var stage: Dictionary = StageView.info(r.stage)
	if who.size() > 4:  # a line holds no more
		who = PackedStringArray([" v ".join(who.slice(0, 3)) + " and %d more" % (who.size() - 3)])
	return PackedStringArray([" v ".join(who), "%s, %s, %d:%02d" % [date, stage.get("short", stage.get("name", r.stage)), r.frames / 3600, r.frames / 60 % 60]])


## How many sim steps this frame takes: one in a fight; a watched replay by its speed, none while its panel is open.
static func steps() -> int:
	if play_sim == null:
		return 1
	if paused:
		return 0
	_tick += 1
	return SPEEDS[speed][0] if _tick % int(SPEEDS[speed][1]) == 0 else 0


## Whether the CPU played seat `i` of the watched match (view/main.gd _is_cpu).
static func was_cpu(i: int) -> bool:
	return i >= play.cpus.size() or play.cpus[i]


## In place of the pause panel while a replay is watched (view/main.gd _try_pause: Esc, Start, a lost window, a pulled
## pad): the watcher's own. False after the last KO, where those keys are the results' own.
static func hold(main: Node) -> bool:
	if main.sim.winner() != -1:
		return false
	var watch: Node = main.get_node_or_null("ReplayWatch")
	if watch != null and not paused and not main._screen_open():
		watch.open()
	return true


## The watched replay's inputs of the next frame, into `inputs`; neutral once it has ended.
static func feed(inputs: PackedInt32Array) -> void:
	var n: int = play.fighters.size()
	for i in inputs.size():
		var k: int = at * n + i
		inputs[i] = play.inputs[k] if i < n and k < play.inputs.size() else InputFrame.NEUTRAL
	at += 1


## Watches replay `r` (from read()) in the game `main`: a Sim made of the same seed, stage, fighters, rules and tuning,
## started as it was; the menus' own rules are not touched, the picks and the stage are put back by leave(). Also
## "Again" after a replay, and any restart during one (view/main.gd _advance): it plays from its start.
static func watch(main: Node, r: Dictionary) -> void:
	if r.has("error") or not r.get("inputs") is PackedInt32Array:
		return
	if is_instance_valid(screen):
		screen.queue_free()
	screen = null
	main._close_menu()
	if _before.is_empty():
		_before = {"count": main.count, "picks": main.picks.duplicate(), "stage": main.stage_id}
	var tuning := Tuning.new()
	for key: StringName in Tuning.KEYS:
		tuning.set(key, int(r.tuning[String(key)]))
	var n: int = r.fighters.size()
	main._want = 0
	main.count = n
	main._unplugged.clear()
	for i in n:
		main.picks[i] = r.fighters[i]
	main._set_stage(r.stage)
	main.paused = false
	if "solo" in main:
		main.solo = "replay"  # no decider, no set, and nothing counts it
	var made: Array = [n, r.seed, r.lives, tuning, main.moves, PackedStringArray(r.fighters), r.stage, r.time]
	if ResourceLoader.exists(RULES):
		made.append(load(RULES).from_dict(r.rules))
	main.sim = (load("res://core/sim.gd") as GDScript).callv("new", made)
	main.sim.start_left = r.start
	main._reset_view()
	main.hud.corner = "Replay"
	play = r
	play_sim = main.sim
	at = 0
	_tick = 0
	paused = false
	if main.get_node_or_null("ReplayWatch") == null:
		main.add_child(Watch.new())


## The watching ends: the game's own fighters and stage are back, a fresh fight stands behind the list, and the list
## opens.
static func leave(main: Node) -> void:
	play = {}
	play_sim = null
	paused = false
	speed = 0
	main._want = 0
	main.count = _before.count
	main.picks = _before.picks
	main._set_stage(_before.stage)
	_before = {}
	if "solo" in main:
		main.solo = ""
	main._close_menu()
	main._restart()
	open(main)


## The list, over the game. `back_to`: what its back opens (the menu if none is given).
static func open(main: Node, back_to := Callable()) -> void:
	main._close_menu()
	if is_instance_valid(screen):
		screen.queue_free()
	screen = load("res://view/replay_screen.gd").new()
	screen.back.connect(back_to if back_to.is_valid() else main._open_menu)
	main.add_child(screen)


## The results are about to open (view/main.gd `match_over`): those of a match just played get "Save replay"
## (ResultsScreen.more), those of a watched one the line "Replay" (ResultsScreen.notes).
static func on_match_over(_summary: Dictionary, main: Node) -> void:
	var more: Variant = results_screen.get("more")
	if more == null:
		return
	if play_sim != null:
		results_screen.set("notes", results_screen.get("notes") + PackedStringArray(["Replay"]))
		main.get_node("ReplayWatch").dress.call_deferred()  # the screen is made right after this
		return
	if Training.on or in_solo(main):
		return
	if main.net != null and main.net.session != null:
		take_online(main.net)
	if not last.is_empty() and last.frames > 0 and may_write():
		more.append(["Save replay", func() -> void: say(main, save())])



## A line at the foot of the screen for two seconds; on the results in their own place for it.
static func say(main: Node, text: String) -> void:
	if main.get("results") != null and is_instance_valid(main.results):
		main.hud.show_message(text)
		return
	var layer := CanvasLayer.new()
	layer.layer = 9
	var words := Label.new()
	words.text = text
	words.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	words.offset_top = -64
	words.offset_bottom = -40
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_theme_font_override("font", Tempest.crisp())
	words.add_theme_color_override("font_color", Tempest.GOLD)
	layer.add_child(words)
	main.add_child(layer)
	main.get_tree().create_timer(2.0).timeout.connect(layer.queue_free)


## In the game while a replay is watched: Esc or Start opens its own panel in place of the pause panel; a screen
## that leads away from the replay (the menu, the fighter select, the stage select) ends the watching.
class Watch extends Node:
	var _panel: WatchPanel = null

	func _init() -> void:
		name = "ReplayWatch"

	func _process(_delta: float) -> void:
		var main: Node = get_parent()
		if Replays.play_sim == null:
			queue_free()
		elif main.menu != null or main.picker != null or main.chooser != null:
			Replays.leave(main)
		elif Replays.at > Replays.play.frames + Replays.LOST and main.sim.winner() == -1:
			Replays.leave(main)
			Replays.say(main, "The replay ended without a winner: it does not fit this game.")

	## A watched match's results: its fighters and stage are set, so its buttons are Again and Leave.
	func dress() -> void:
		var results: ResultsScreen = get_parent().results
		if Replays.play_sim == null or results == null:
			return
		results.only_leave()
		results._buttons[2].hide()  # Change fighters

	func open() -> void:
		var main: Node = get_parent()
		_panel = WatchPanel.new()
		_panel.leave.connect(func() -> void: Replays.leave(main))
		add_child(_panel)

	func _unhandled_input(event: InputEvent) -> void:
		var key := event as InputEventKey
		var pad := event as InputEventJoypadButton
		var asked: bool = (key != null and key.physical_keycode == KEY_ESCAPE) or (pad != null and pad.button_index == JOY_BUTTON_START)
		if asked and event.is_pressed() and not event.is_echo() and Replays.play_sim != null and Replays.hold(get_parent()):
			get_viewport().set_input_as_handled()


## The watcher's panel: Resume, Speed, Leave, in the pause's look. The replay stands while it is open.
class WatchPanel extends Menu.ListScreen:
	signal leave

	func _init() -> void:
		super("REPLAY", "", false)
		var shade := PausePanel.shade()
		add_child(shade)
		move_child(shade, 0)
		row("Resume", queue_free)
		row(_pace(), _step.bind(1)).mouse_filter = Control.MOUSE_FILTER_IGNORE  # its two arrows take the clicks
		row("Leave", func() -> void:
			queue_free()
			leave.emit())
		Replays.paused = true
		tree_exiting.connect(func() -> void: Replays.paused = false)

	func _pace() -> String:
		return "Speed: " + Replays.SPEED_NAMES[Replays.speed]

	func _step(d: int) -> void:
		Replays.speed = posmod(Replays.speed + d, Replays.SPEEDS.size())
		lines[1].text = _pace()
		lines[1].grab_focus.call_deferred()  # a click beside a button drops the focus
		_canvas.queue_redraw()

	func step_line(k: int, d: int) -> bool:
		if k == 1:
			Tempest.Sound.play("move")
			_step(d)
		return k == 1

	func draw_line(k: int, r: Rect2, on: bool) -> void:
		if k != 1:
			super(k, r, on)
			return
		draw_label(r, "Speed", on, lines[1].grab_focus.call_deferred)
		draw_value(r, 180.0, Replays.SPEED_NAMES[Replays.speed], 28, on, _step)

	func hints() -> Array:
		var out: Array = super()
		if chosen == 1:
			out[1] = ["Left, right", "change"]
		out[-1] = [button(JOY_BUTTON_A) if Menu.on_pad else "Esc", "back" if Menu.on_pad else "resume", _go_back]
		return out

	func _go_back() -> void:
		super()
		queue_free()

	func _input(event: InputEvent) -> void:
		if is_queued_for_deletion():
			return
		var pad := event as InputEventJoypadButton
		if pad != null and pad.button_index == JOY_BUTTON_START:
			get_viewport().set_input_as_handled()
			if event.is_pressed():
				_go_back()
			return
		if pad != null and pad.pressed and pad.button_index == JOY_BUTTON_A:  # to Resume first: nobody leaves by surprise
			seen(event)
			Menu.pad_confirm(event, get_viewport(), lines[0])
			return
		super(event)

	func _unhandled_input(_event: InputEvent) -> void:
		get_viewport().set_input_as_handled()  # nothing falls through to the game's own keys
