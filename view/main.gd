extends Node2D
## The game (MVP §2, §8, §11 Track D): runs the Sim at a fixed 60 Hz and draws it: the stage's art
## (view/stage_view.gd), the fighters as drawn frames (view/frame_player.gd) with the paper doll (view/doll.gd) for
## anything not drawn yet, the hit effects (view/effects.gd), the HUD (view/hud.gd), the CPU (view/bot.gd) and the
## tuning panel. Keys (MVP §2.5): F1 boxes, F2 freeze, . step, F3 drawn frames or doll, F4 tuning, F5 reload the data
## and restart, F6 CPU mode, F7 fighters, F8 online the controls screen with the volumes, F9 pad stick jump, F11 full screen (on every screen); Esc or Start in a local
## fight opens the pause panel (view/pause_panel.gd); after a win Enter or Start is a rematch on the same stage, and Esc
## or the pad's Back goes to the stage select.
## Starts on the menu (view/menu.gd): Local play (then the stage select, view/stage_select.gd, and the versus splash,
## view/versus_screen.gd), Host online, Join, Controls (view/controls_screen.gd, also from the pause panel). The controls are loaded at start (view/bindings.gd).
## Online (docs/net/DESIGN.md) a NetGame owns the sim and this only draws it; the keys that change the sim (F2, ., F4
## to F7) are off; Esc or the pad's Back leaves, after asking (_ask_leave()).
## The camera (view/fight_camera.gd) moves and zooms this node, so the world moves under it, and the HUD and the
## screens, on their own canvas layers, do not.
## Command line, after "--" (for test runs and recordings):
##   godot --path . res://view/main.tscn -- cpu=1,2 players=3 lives=1 seed=7 overlay=1 stage=fjord
##   stage=ID    fight on this stage: an id of StageView.IDS, such as fjord
##   cpu=1,2     these players (counted from 1) are CPUs, in the CPU mode (FIGHT at the start; F6 changes it)
##   players=N   2 to 8 fighters (F7 changes it)
##   lives=N     Lives each, instead of the tuning's
##   seed=N      the sim's seed (12345)
##   overlay=1   start with the F1 overlay on (its frame time too)
##   join=CODE   join that online room at once (in a browser: ?join=CODE in the address; the host's link has it), or
##               the menu, saying what is wrong with the code (view/menu.gd)
##   host=1      host an online room at once
##   norender=1  draw nothing (tools/net/two_tab_test.mjs: several games on one PC)
##   rooms=URL   another rooms server, e.g. ws://127.0.0.1:8787 for a local `cf dev` (browser: ?rooms=)
## Any word but rooms= skips the menu.

## Once a match, when the results open, online a win a little earlier (_tell_match): {"winner": seat or -2, "frames", "stage", "mode", "solo",
## "seats": [{"seat", "fighter", "name", "cpu", "place", "kos", "falls", "sds", "dealt", "taken", "won"}]}, damage in whole %.
signal match_over(summary: Dictionary)

const PLAYER_COLOURS: Array[Color] = [Color("d94040"), Color("4070d9"), Color("e0c030"), Color("40b050"),  # PLAN §2.1
	Color("f0ece4"), Color("7fdcf0"), Color("e8843a"), Color("8a97a8")]  # five to eight, as the fighter select has them
const PAUSE_HOLD := 60  # the rules' Pause off: Start or Esc held this many frames still opens the pause, so nobody is trapped
const DECIDER_WAIT := 120  # online: this long after the results were due and no sudden death came (the one in charge saw somebody go or come): a draw
const DECIDERS := 2  # a tie starts a sudden death, and that one's tie one more; then it is a draw
const FOCUS_PAUSE := true  # leaving the window or the tab pauses a local fight that runs; false: it runs on
const VIEW_SCALE := 2.0  # the 960x540 view draws the world x2 and the art at its native size (PLAN §2.2)
const WARRIOR := "knight"  # until loadouts exist (M6)
const MAX_PLAYERS := MatchRules.SEATS
const BUBBLE := preload("res://art/shaders/shield_bubble.gdshader")
const PLANTS := {"gladiator": 0.8, "ronin": 0.4}  # where in each half of his run a foot comes down (0.3: the others)
const ROLLS_BEHIND: PackedStringArray = ["huscarl"]  # drawn behind the others in his forward roll: he steps round the foe's back (the owner's pick)
const JUMP_BACK := true  # a jump off the ground against his facing shows his jump_back drawings (Warchief, Jarl); false: the one jump for both ways
const BUBBLE_TWINKLE := preload("res://art/fx/shield_twinkle.png")  # its two pixelfx sheets (tools/art/fx/shield_fx.py)
const BUBBLE_RIPPLE := preload("res://art/fx/shield_ripple.png")
const HINT_FRAMES := 600 + Sim.START_COUNT  # the key hint shows through the countdown and the first 10 s of fighting
const ENTRANCE_SLACK := 12  # a fighter in IDLE since the first frames (he lands on his spawn point first) has stood since the start
const VERSUS_OFF := 120  # online: the versus splash is gone once the count is this low, well before GO
const WAIT_FRAMES := 30  # online: a match that stands still this long says why, and how to leave
const ASK_FRAMES := 120  # online: a second Esc or Back within 2 s leaves
const RESULTS_AT := 150  # decision 46: the results this many sim frames after the final KO (the GAME beat plays first)
const READY_FOR := 8  # frames before the results open in which they are made ready, a part a picture: in one go they stopped the game for 120 ms
const SKIP_FROM := 60  # Enter or Start skips the GAME beat to the results only from here: the last hit is read first
const WARM_USEC := 4000  # a frame's share of reading the next fight's art (_warm_some): a quarter of it
const LOAD_USEC := 24000  # and while the loading screen or the shut tempest waits for nothing else
const LOAD_FROM := 6  # files still to read from which it comes up: fewer are read under the shut tempest, or it would only flash
const MODE_NAMES: PackedStringArray = ["OFF", "STAND", "SHIELD", "FIGHT", "JUMP", "CROUCH", "WALK"]  # Bot.Mode
const F6_ORDER: Array[int] = [Bot.Mode.FIGHT, Bot.Mode.STAND, Bot.Mode.SHIELD, Bot.Mode.OFF]  # F6 steps through these, OFF last
const BUDGET_MS := 1000.0 / 60.0  # the overlay's frame-time alarm
const S := Fighter.State
## The doll's walk and run cycles were drawn for 618 and RUN_SPEED sub-px a frame: art px a frame at 1x, the
## planted speed P of MVP §8.6. Not Fighter.WALK_SPEED: the drawn cycle does not change when the walk does.
const DOLL_GROUND := {"walk": 618 * 2.0 / 256.0, "run": Fighter.RUN_SPEED * 2.0 / 256.0}
## States shown by state_frame with one animation (MVP §8.6); the rest are worked out in _anim().
## The Jarl's body slam and the foe his leap drives into the floor: where each fighter is drawn (art/frames/huscarl/carry.json).
static var CARRY: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/huscarl/carry.json"))
const BLOWN := Fighter.BLOWN
const BALL_LOW := 4.6
const SQUASH := Vector2(1.12, 0.84)  # and pressed flat
const TURN_DIP := Vector2(0.88, 0.95)  # turning round in a special (Moves.Move.turns)
const HOP := {21: 4.0, 22: 6.0, 23: 4.0, 24: 1.0}  # frame of his body slam -> world px
const HOLE := 6.0  # art px he shows below the floor's line in his hole: its front edge covers the cut (view/buried.gd)
const OWN_HOLE := 20.0  # and in a drawing made for it ("stuck"), which is cut already: his hands and his weapon lie before the hole
const ANIMS: Dictionary = {S.CROUCH: "crouch", S.JUMPSQUAT: "jumpsquat", S.SKID: "skid", S.TEETER: "teeter",
	S.TRUMPED: "tumble", S.LEDGE_HANG: "ledge_hang", S.LEDGE_CLIMB: "ledge_climb", S.LEDGE_ROLL: "ledge_roll",
	S.SHIELD: "shield", S.SHIELD_STUN: "shield", S.DIZZY: "dizzy", S.DIZZY_END: "dizzy", S.ROLL_F: "roll_f",
	S.ROLL_B: "roll_b", S.SPOT_DODGE: "spot_dodge", S.AIR_DODGE: "air_dodge", S.GETUP_ROLL_F: "getup_roll_f",
	S.GETUP_ROLL_B: "getup_roll_b", S.EDGE_SLIP: "tumble", S.TREAD_FALL: "tumble", S.STOOLED: "crouch", S.REBOUND: "hit"}

## A missing reaction stays on this fighter's own strips. Teeter is not his idle, dizzy is not a calm
## stand, and nothing here may fall through to the other fighter's paper doll (the owner: the Ronin
## "turns into the gladiator" when he is popped into the daze).
const STAND_FOR: Dictionary = {"teeter": "hit", "shield_break": "tumble", "dizzy": "hit",
	"getup": "knockdown", "getup_attack": "knockdown", "getup_roll_f": "knockdown", "getup_roll_b": "knockdown",
	"down_wait": "knockdown"}

var tuning: Tuning  # one object for the whole session, so the panel stays bound across restarts
var moves: Moves
var sim: Sim
var count := 2
var seed_value := 12345
var _seed_given := false  # seed= on the command line: every match that seed; else each local match its own (_restart)
var _f11_at := -99  # the physics frame of the last F11: a change of window mode may blink the focus (_notification)
## Where the fighters, stocks and stage last picked are kept (_load_last, _save_last); "" keeps none: headless, so a
## test that opens the scene neither reads the owner's file nor leaves one (tests point it elsewhere), nor does a
## --write-movie run, whose capture tools pick for themselves and must start the same every time.
static var last_path: String = "" if DisplayServer.get_name() == "headless" or OS.has_feature("movie") else "user://last.json"
var lives_arg := 0  # 0 = the tuning's
var _unplugged: Array[int] = []  # seats whose pad came out mid-fight: they stand idle, not the CPU, till one rejoins
var _want := 0  # the seats picked on the fighter select, taken by the next _restart; 0 = none (count changes with the sim only)
var _joining := 0  # the fighter count gamepads seated mid-fight wait for: the next match
static var human_seats: Array[int] = []  # seats 2-8 a person took on the fighter select without a pad (audit #32)
static var cpu_mode: int = Bot.Mode.FIGHT  # static: F6's choice stays across _leave()'s new scene, as the seats do
var cpu_args: Array[int] = []
var paused := false
var overlay_on := false
var use_doll := false
var inputs := PackedInt32Array()
var panel := TuningPanel.new()
var hud := Hud.new()
var effects := Effects.new()
var run_through: RunThrough  # the blood of the Highlander's counter (view/run_through.gd)
var gore: Gore  # and of every other hit, on them and on the floor (view/gore.gd)
var finisher := Finisher.new()  # the heavy blow that ends the match (view/finisher.gd)
var decisive := Decisive.new()  # the rare last knockout into the screen (view/decisive.gd)
var ko_show := KoShow.new()  # the KOs into the distance and into the screen (view/ko_show.gd)
var _here := 0  # how many others are in the online room
var birds := BirdView.new()
var ambience := Ambience.new()  # the map's wind, water or crickets
var camera := FightCamera.new()
var draw_size := DrawSize.new()
var over := Node2D.new()  # shield bubbles and the F1 boxes, over the fighters
const BUBBLE_OPEN := [0.3, 0.6, 0.88, 1.06, 1.03]  # the bubble's size as it goes up, a sim frame each, then whole
const BUBBLE_CLOSE := [0.8, 0.55, 0.32, 0.14]  # and as it is dropped; a broken one has its own burst
var _shield_on: PackedInt32Array = [-99, -99, -99, -99, -99, -99, -99, -99]  # the sim frame each player last had a bubble
var _shield_r: PackedInt32Array = [0, 0, 0, 0, 0, 0, 0, 0]  # and its radius then: letting go is a parry, which the sim counts as full size
var _shield_off: PackedInt32Array = [0, 0, 0, 0, 0, 0, 0, 0]  # the sim frame each player last had no bubble: it goes up in 2 drawings
var bubbles: Array[ColorRect] = []  # the shield bubbles (art/shaders/shield_bubble.gdshader), one a player, children of `over`
var dolls: Array[DollPlayer] = []
var _doll_who := PackedStringArray()  # who each paper doll was built as; a stale one is the Gladiator
var frames: Array[FramePlayer] = []
var props: Array[FighterProps] = []  # what a fighter's own drawing does not hold (view/fighter_props.gd), or null
var _phase := PackedFloat64Array()  # each fighter's place in his walk or run cycle (MVP §8.6), view only
var _cycle := PackedStringArray()
var _skid_from := PackedInt32Array()  # the run drawing each fighter left his run on, -1: he has walked or run since
var _air_anim := PackedStringArray()  # the AIR animation shown and the sim frame it began on
var _aerial: PackedStringArray = ["", "", "", "", "", "", "", ""]  # his last aerial, for its own landing
var _air_from := PackedInt32Array()
var _jumps := PackedInt32Array()  # each fighter's jumps_left at the last _anim(): a drop is a double jump starting
## The drawing his run or walk begins on, by the state before: the one whose feet stand as the last drawing of that state (0: the others).
const CYCLE_FROM := {
	"knight": {"run": {S.DASH: 23, S.RUN_TURN: 10}}, "chief": {"run": {S.DASH: 4}, "walk": {S.IDLE: 16}}, "monk": {"run": {S.DASH: 5, S.RUN_TURN: 8}}, "ronin": {"run": {S.DASH: 3, S.RUN_TURN: 3}},
	"shinobi": {"run": {S.DASH: 13}}, "medjay": {"run": {S.DASH: 6}}, "jaguar": {"run": {S.DASH: 3}, "walk": {S.IDLE: 6}},
	"celtic_champion": {"run": {S.DASH: 3, S.RUN_TURN: 11}, "walk": {S.IDLE: 1}},
}
const BRIEF: Array = [S.WALK, S.SKID, S.LANDING, S.HITSTUN]  # the states a one-tick stand or walk hides behind; not a stand: a press to walk shows at once
const LEDGE_EASE := [0.66, 0.36, 0.14]  # at a ledge: how much of the way from the last drawing's body is still open, a sim frame each; [] is off
const LEDGE_STEP := 24.0  # art px between two drawings' bodies from which it is a jump
var _seen: Array[Dictionary] = [{}, {}, {}, {}, {}, {}, {}, {}]  # each fighter's body as last shown (_ledge_ease), view only
var _held_at: Array[Vector3] = []  # each fighter's last place in the Ronin's hand (at_fist) and its sim frame, view only: _shown_pos
var _states: Array[Vector2i] = []  # each fighter's state at the last _anim() and the one before it, view only: the step between a stand and a walk
var _won_at := -1
var _unsure := false  # online, stamina: the last blow is still a guess, so the finisher has not heard it
var _skip := false  # the GAME beat was skipped: the results open now
var _ticks := 0
var _gap := false  # online: this picture is left undrawn, for the network messages (NetGame.needs_gap)
var _stalled := 0  # online: ticks in a row the match has stood still (the others are silent)
const TAP_KEEP := 6  # online: a tap made on a skipped tick is kept this many skipped ticks (0.1 s), not into a long wait's end
var _leave_asked := 0  # online: frames left in which a second Esc or Back leaves
var looking: Looking = null  # random match: from the search to the end of that room (view/looking.gd)
var net: NetGame = null  # an online match, or null
var banner: CallBanner = null  # a friend calls him into a room (view/call_banner.gd)
var menu: Menu = null
var _top := ""  # the screen on top last frame (_process)
var results: ResultsScreen = null  # after a win (view/results_screen.gd)
var title: TitleScreen = null  # the title, first thing in a run (view/title_screen.gd)
var picker: StageSelect = null
var versus: CanvasLayer = null  # a VersusScreen, or Conquest's TowerScreen
var room: RoomScreen = null  # online without a match: the lobby, or how it ended (view/room_screen.gd)
var duel: DuelScreen = null  # online, over the room or the results: the stake of a fight for rating, to be accepted or not
var _lined := false  # he came by the link of a line-up room and has picked his line for it
var _asked := ""  # the code this player typed; "": he made the room
var loader: LoadScreen = null  # after it, while the fighters' art is still being read (view/load_screen.gd)
static var splash: bool = DisplayServer.get_name() != "headless"  # headless (the tests) goes straight to the fight
var _met := ""  # online: the players and fighters the splash last showed, so a rematch of the same ones has none
var chooser: FighterSelect = null
var _hurry: Label = null  # online: the countdown on it (_change_online)
var pause: PausePanel = null
var controls: ControlsScreen = null
var guide: MovesScreen = null  # how to play and the moves (view/moves_screen.gd), from the menu or the pause panel
var credits: CreditsScreen = null  # from the menu (view/credits_screen.gd)
var _solo_kept := {}  # what Local play had picked, while a solo match runs (_solo)
var _entrance := false  # this match began with a countdown: who has an entrance drawn kneels and rises under it (view/poses.gd)
var stage := StageView.new()
var lighting := Lighting.new()  # the map's light on the fight: shadows, haze, corners (view/lighting.gd)
var stage_id: String = StageView.IDS[0]
var picks := PackedStringArray(["knight", "huscarl", "shinobi", "medjay", "monk", "chief", "jaguar", "celtic_champion"])  # each player's fighter (view/fighter_select.gd)
var _chosen := 0  # how many seats the fighter select has picked for: a CPU seat past them starts on Random
var _together := false  # online every pad and keyboard at this computer is a player of its own (the fire's "invite online" and "more players here"); else all of them are one player's
var _party := 1  # and how many of them play
var invites := WebRtcTransport.works()  # the fire offers it; the tests turn it on, with a pretend network
var _camp := false  # the room is open and the fire is its lobby (_invite), until the map is picked
var _told_code := false
var _reads := 0  # pictures read so far by _warm_some: with Packs.came, how far this game is (NetGame.progress)
const OWN_FX := {"knight": ["res://art/fx/knight/fire.png", "res://art/fx/knight/tongues.png", "res://art/fx/knight/heat.png"], "medjay": ["res://art/fx/medjay/light.png", "res://art/fx/move/mdj_0.png"], "jaguar": ["res://art/fx/move/jag.png"], "celtic_champion": ["res://art/fx/move/hl.png"], "pirate": ["res://art/fx/move/bb.png"],
	"legionary": ["res://art/fx/move/lg.png", "res://art/fx/move/lg_beasts.png", "res://art/fx/move/lg_dust.png", "res://art/fx/move/lg_dust2.png", "res://art/fx/move/lg_wheel.png", "res://art/fx/move/lg_fine.png", "res://art/fx/move/lg_fine2.png"],
	"ronin": ["res://art/fx/move/rn.png", "res://art/fx/move/rn_ash.png", "res://art/fx/move/rn_beasts.png", "res://art/fx/move/rn_serpent.png", "res://art/fx/move/rn_snake.png"],
	"han_vanguard": ["res://art/fx/move/vg.png", "res://art/fx/move/vg_beasts.png", "res://art/fx/move/vg_fall.png", "res://art/fx/move/vg_low.png", "res://art/fx/move/vg_side.png", "res://art/fx/move/vg_upb.png"],
	"immortal": ["res://art/fx/move/im_beasts.png", "res://art/fx/move/im_dust.png"],
	"impi": ["res://art/fx/move/ip_beasts.png", "res://art/fx/move/ip_dust.png"]}  # large sheets of one fighter (his hits, his dust, the sun): read with his strips, let go with him
var _ahead := {}  # path -> picture: a fighter's small pictures, read with his strips and held (_extras): few and small, kept
var _stage_ahead := {}  # the same for the one stage the host has told (NetGame.room_stage): let go when he tells another
var _stage_told := ""
var _stage_files := PackedStringArray()
var _still := false  # the map was shown before what lives of it had come in (Packs, "map/<id>") or was read (_spread)
var _warming := PackedStringArray()  # fighters whose strips are still being read, a few a frame (_warm_some)
var _warmed := {}  # those of them with nothing left to read: not looked through again for each file of the others
var _unpack := ""  # who has just come in of a line, while his first drawings are unpacked (_after_step)
var lineup: Array[PackedStringArray] = []  # the lines as last picked, one a seat (LINEUP)
var _booted := false  # _ready is done: a fight made after this is warmed up (_warm_up)
var _moves_at := 0  # the next pick whose moves the stage select reads (Sim.read_ahead)
var _figure_at := 0  # the next seat whose standing drawings the menu reads for the fighter select
var _waiting: Ticker = null  # shown while a fight waits for a fighter still downloading and no tempest hides it (_process)
var _trickle := false  # the stage was just picked and the versus splash comes next: _warm_up leaves the art to _warm_some under it
static var holds_start := DisplayServer.get_name() != "headless"  # the count's first tick waits for the cloud to be made (_process); tests step without one
var _held := false  # a paused fight is behind the controls or the fighter select: its music plays on
static var ask_rules: bool = DisplayServer.get_name() != "headless"  # headless (the tests) goes from the menu straight to the fighter select, as before
var rules := MatchRules.new()  # what the rules screen edits (view/rules_screen.gd); each sim fights by a copy (_match_rules)
var ruler: RulesScreen = null
var stats := MatchStats.new()  # the match's numbers, for the results and match_over
var wins := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0])  # the set's wins by seat, with teams by team (rules.first_to)
var solo := ""  # "ladder" or "replay" while such a match runs (its own module sets it): no decider, no set
var pause_down: Callable = _pause_down  # tests put their own in: no key can be held headless
var _pausing := {}  # seat, or PausePanel.KEYBOARD -> its bound Pause was held last tick
var _hold := 0  # the rules' Pause off: counts the presses of Start or Esc, so only the one still held opens the pause
var _deciders := 0  # sudden deaths played for this match so far
var _decide := PackedInt32Array()  # the seats of the decider the next _restart makes; empty: a match as picked
var _first := {}  # the first match's places, stocks at the start and length, shown after its decider
var _counted := false  # this match's win is in `wins`
var _told := {}  # _tell_match()'s, told before the results opened
var _made: ResultsScreen = null  # made by _ready_results(), not yet on screen: its tweens wait until it is
var _close := {}  # path -> picture: the map's from close by, for the results; one map's
var _turn := 0  # stage choice "Take turns": how many stages have been picked
var _room: Array = []  # online: the last match's seats, [] once somebody dropped or the room is a lobby again: the set's wins are theirs only
var _loser := -1  # stage choice "Loser picks": the lowest-placed person of the last match; -1 = anyone
static var _left := false  # an online session was left in this run; kept across _leave()'s new scene


## A cloud transition (view/transition.gd) whenever the screen on top changes; checked after input and the step, so
## it is there before the new screen is first drawn. The pause panel is part of the fight: none for it.
func _t__process(_delta: float) -> void:
	var drew: bool = not _gap  # never two undrawn in a row
	_end_gap()
	# in a menu offline a thread reads, and nothing at all for a moment after a press
	Ahead.beside = Transition.touching and net == null and loader == null and not Transition.waits() \
			and (title != null or menu != null or ruler != null or chooser != null or picker != null or versus != null)
	var player: bool = Ahead.beside and versus == null and Ahead.player_first()
	if Packs.on and not player and Engine.get_process_frames() % Packs.EVERY == 0:
		_packs_in(Packs.poll())
	draw_size.busy = not _warming.is_empty()
	draw_size.covered = _top_screen() != "fight" or (net != null and net.session == null) or Transition.covering()
	if versus != null:
		versus.wait.say("Loading the fighters" if draw_size.busy else "")
	if not draw_size.busy:
		Packs.waits = ""  # nothing is read, so nothing is waited for
	var said: String = Packs.waits if not Transition.covering() and chooser == null and title == null and menu == null else ""
	if said != "" and _waiting == null:  # no tempest to say it (reduced motion): the small chain ticker (view/ticker.gd), on the HUD's layer
		_waiting = Ticker.new(StageView.SCREEN / 2.0)
		_waiting.centred = true
		hud.add_child(_waiting)
	if _waiting != null:
		_waiting.say(said)
	var breeze: bool = is_instance_valid(Transition.current) and Transition.current.kind != Transition.Kind.COVER \
			and (Transition.current.shot != null or (Transition.current.kind == Transition.Kind.PUFF and Transition.touching))  # on screen
	if player or (breeze and (net == null or not draw_size.busy)):
		pass  # 0.4 s at most: nothing is read under it, a frame stopped by a sheet would eat it (online the lobby's reading goes on: the room waits for it)
	elif picker != null and _moves_at < picks.size():
		Sim.read_ahead(picks[_moves_at])  # one fighter a frame: read as the fight is made, all four held the press on the stage
		_moves_at += 1
	elif draw_size.busy:
		_warm_some()
		if loader != null:
			loader.read()
			if _warming.is_empty():
				_close_versus()
	elif _come_alive() or _read_stage_ahead():
		draw_size.busy = true  # a frame spent reading says nothing of this computer's speed
	elif (title != null or menu != null or ruler != null) and not FighterSelect.warm_next() and not StageSelect.warm_next() and _figure_at < MAX_PLAYERS:
		var id: String = _start_picks()[_figure_at]  # then the fighters who will stand on it, one a frame
		Packs.want(id)  # last time's fighters first (view/packs.gd)
		if id == FighterSelect.RANDOM or FramePlayer.warm_idle(id):
			_figure_at += 1
	if RenderingServer.render_loop_enabled:  # norender=1 hides both for good
		hud.visible = chooser == null and picker == null
		visible = hud.visible and versus == null and loader == null and room == null and title == null and menu == null and Packs.waits == ""  # these screens are opaque: the fight under them is not drawn (play audit #5)
		hud.visible = hud.visible and not decisive.plays()
	var top: String = _top_screen()
	if top != _top and chooser == null and not (top == "fight" and pause != null) and not (net != null and net.session != null and "controls" in [top, _top]):  # back to the pause panel: no tempest over it, nor over an online fight for F8's screen; the fighter select fades in by itself
		Transition.change(self, _top, top)
	_top = top
	if not drew:
		draw_size.busy = true  # it times the undrawn picture now: that one says nothing of this computer's speed
	if drew and net != null and RenderingServer.render_loop_enabled \
			and net.needs_gap(NetGame.GAP_MS if Transition.fresh.is_empty() else NetGame.GAP_FRESH_MS):  # norender=1 stays off for good
		RenderingServer.render_loop_enabled = false
		_gap = true


func _end_gap() -> void:
	if _gap:
		RenderingServer.render_loop_enabled = true
		_gap = false


## The screen the music follows: a paused fight keeps its own behind its controls, and the lobby has the menu's.
func _music_screen() -> String:
	if _held:
		return "fight"
	var top: String = _top_screen()
	return "menu" if top == "fight" and net != null and net.session == null else top


func _top_screen() -> String:
	if title != null:
		return "title"
	for pair: Array in [[menu, "menu"], [ruler, "fighters"], [controls, "controls"], [guide, "controls"], [credits, "controls"], [chooser, "fighters"], [picker, "stages"], [versus, "versus"], [loader, "versus"], [results, "results"]]:
		if pair[0] != null:
			return pair[1]
	return "menu" if is_instance_valid(Replays.screen) else "fight"  # the replay list


## A lambda left in a static var is freed after the engine's own parts: that broke the memory on closing.
func _exit_tree() -> void:
	_end_gap()
	_drop_made()
	Transition.wait = Callable()
	Menu.seat = Callable()
	ManageScreen.account = null
	RulesScreen.aside = null


func _ready() -> void:
	var sweep_layer := CanvasLayer.new()  # the selection sweep over the focused button, on every screen
	sweep_layer.layer = 55
	sweep_layer.add_child(Tempest.FocusSweep.new())
	add_child(sweep_layer)
	add_child(draw_size)
	Transition.warm(self)
	for m in lighting.warm():
		Transition.prime(get_node("PictureWarmUp"), m)
	for m in lighting.warm(true):
		Transition.prime(get_node("PictureWarmUp"), m, true)
	if not get_window().window_input.is_connected(Ahead.heard):  # it stays: one listener for every game of a run
		get_window().window_input.connect(Ahead.heard)
	Menu.seat = _pad_join
	for sound: String in ["menu_move", "menu_confirm", "menu_back", "storm_drift", "storm_pass",
			"count_3", "count_2", "count_1", "count_go", "stock_pop", "ko_glint", "game", "pause_in", "pause_out", "whiff_light_0",
			"title_unlock", "card_unlock", "legendary_unlock", "line_next"]:  # and the fight's
		Sfx.ui_stream(sound)
		Moments.takes(sound)  # Sfx.ui() asks there first: looked for at the first knockout, that alone was a long picture
	Transition.wait = func() -> bool: return net == null and (not _warming.is_empty() or not Transition.fresh.is_empty())
	_read_args()
	_load_last()
	var kept: MatchRules = RulesScreen.load_file()  # the four sets too
	if OS.get_cmdline_user_args().is_empty():  # a test run or a recording says what it wants, as for _load_last
		rules = kept
		MatchClock.minutes = kept.time / 3600  # the rules screen and the stage select show and set this one
	for s in MAX_PLAYERS:
		if InputReader.has_pad(s):
			count = maxi(count, s + 1)  # after _leave() the pads keep their seats: each keeps a fighter
	tuning = Tuning.from_file()
	InputReader.tuning = tuning
	moves = Moves.from_file()
	_set_errors(tuning.errors, moves.errors)
	PlayerNames.load_file()
	_open_account()
	var bad_controls: String = Bindings.load_file()
	if bad_controls != "":
		hud.show_message(bad_controls, 300)
	Input.joy_connection_changed.connect(_on_pad)
	match_over.connect(_solo_over)
	match_over.connect(Replays.on_match_over.bind(self))  # after _solo_over, which sets the notes anew
	_for_this_visit(_param("size"), _param("light"), _param("off"))
	var pixels := ShaderMaterial.new()  # even pixels at any zoom of the camera, for the stage's art and the fighters
	pixels.shader = preload("res://view/sharp_pixels.gdshader")
	stage.living = not Lighting.off.has("living")
	stage.material = pixels  # its layers take it, but an additive light (view/stage_view.gd)
	stage.texture_filter = TEXTURE_FILTER_LINEAR
	stage.show_behind_parent = true  # under _draw's respawn plate and colour marks, and so under everything
	add_child(stage)
	birds.material = pixels
	birds.texture_filter = TEXTURE_FILTER_LINEAR
	add_child(birds)  # over the map, under every fighter (their z_index)
	add_child(ambience)
	lighting.relit.connect(_relight)
	lighting.grade = pixels
	add_child(lighting)  # over the birds, under every fighter too
	_set_stage(stage_id)
	for i in MAX_PLAYERS:
		var doll := DollPlayer.new(WARRIOR)
		doll.doll.z_index = Doll.Z_SPAN * mini(i + 1, 4)  # a doll fills its whole band: from the fifth on they share one
		add_child(doll.doll)
		dolls.append(doll)
		_doll_who.append(WARRIOR)
		var drawn := FramePlayer.new(WARRIOR)
		drawn.slash_untinted = true  # the slash keeps the weapon's colours
		drawn.z_index = Doll.layer(i)
		drawn.set_light(Lighting.of(stage_id))
		add_child(drawn)
		frames.append(drawn)
		props.append(null)
	over.z_index = Doll.Z_SPAN * 5
	over.scale = Vector2(VIEW_SCALE, VIEW_SCALE)
	over.draw.connect(_draw_over)
	add_child(over)
	for i in MAX_PLAYERS:
		var b := ColorRect.new()
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.visible = false
		var m := ShaderMaterial.new()
		m.shader = BUBBLE
		var c: Color = PLAYER_COLOURS[i]
		m.set_shader_parameter("colour", Vector3(c.r, c.g, c.b))
		m.set_shader_parameter("twinkle", BUBBLE_TWINKLE)
		m.set_shader_parameter("ripple", BUBBLE_RIPPLE)
		b.material = m
		over.add_child(b)
		bubbles.append(b)
	effects.z_index = over.z_index + 1
	var sharp := ShaderMaterial.new()  # even pixels at the camera's fractional zoom (attack audit #38)
	sharp.shader = preload("res://view/sharp_pixels.gdshader")
	effects.material = sharp
	effects.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	effects.scale = Vector2(VIEW_SCALE, VIEW_SCALE)
	effects.colours = PLAYER_COLOURS
	add_child(effects)
	ko_show.fx = effects
	ko_show.camera = camera
	add_child(ko_show)
	Finisher.load_saved()
	finisher.fx = effects
	camera.show = finisher
	hud.gone = finisher.has
	add_child(finisher)
	run_through = RunThrough.new(effects, finisher.floor_blood)
	add_child(run_through)
	gore = Gore.new(effects)
	add_child(gore)
	decisive.fx = effects
	add_child(decisive)
	hud.colours = PLAYER_COLOURS
	hud.shown = _shown_pos
	hud.raised = _raised
	hud.lens_of = lens_of
	add_child(hud)
	add_child(panel)
	panel.value_changed.connect(func(_key: StringName, _value: int) -> void: sim.apply_tuning())
	_restart()
	add_child(Menu.Held.new(func() -> bool:  # the fighter select repeats its own, each player's
		return title == null and versus == null and loader == null and (chooser == null or chooser._edit != null) and (_screen_open() or results != null)))
	if _param("norender") != "":
		RenderingServer.render_loop_enabled = false  # the headless test runs several games on one PC
		visible = false  # and nothing is drawn either: the Compatibility renderer builds GL buffers for every circle and
		hud.visible = false  # polygon as it is drawn, even with the render loop off, and in software GL that ate the frame
	Finisher.force = _param("duel") != ""
	if _param("card") != "":
		var nth: int = int(_param("card"))
		PlayerNames.list[0] = "CARD%d" % nth
		var titled: Array = Records.feats().filter(func(f: Dictionary) -> bool: return f.has("title"))
		Records.read()["feats"].append(titled[nth]["id"])
		Records.entry("CARD%d" % nth, true).merge({"matches": 20 * nth, "wins": 11 * nth, "kos": 30 * nth, "title": titled[nth]["id"], "card": Profile.cards()[nth]}, true)
	match _opening(_param("join"), _param("host"), OS.get_cmdline_user_args(), _left):
		"join":
			_open_menu()
			menu.join_code(_param("join"))  # a good code goes online at once; a bad one stays on the menu, which says why
		"host":
			if _param("duel") != "":
				lives_arg = 1
				rules.hp = 30
				rules.start = PackedInt32Array([150, 150])
				rules.mode = MatchRules.Mode.STAMINA if _param("duel") == "stamina" else MatchRules.Mode.LINEUP if _param("duel") == "oath" else MatchRules.Mode.STOCK
			if _param("stage") in StageView.IDS:
				_set_stage(_param("stage"))  # a test page hosts on a stage of its choice: ?host=1&stage=temple
			if _param("fighter") in Sim.fighter_list():
				picks[0] = _param("fighter")  # and as a fighter of its choice
			if _param("people") != "":  # and with friends beside it (view/fighter_select.gd has them come by pad)
				_party = clampi(int(_param("people")), 1, NetGame.MOST - 1)
				_together = _party > 1
			_go_online("")
			if _param("duel") != "":
				net.rules = _match_rules()
		"menu":
			if _left:
				_open_menu()
				if Looking.go_on:
					_look_for()
			else:
				_open_title()
	_booted = true
	if _param("lines") != "":
		_measure(_param("lines"))
	if OS.has_feature("web"):  # the loading page (tools/net/web_shell.html) stays up until this first frame is drawn
		if RenderingServer.render_loop_enabled:  # norender=1 never draws one
			await RenderingServer.frame_post_draw
		JavaScriptBridge.eval("window.relicReady && window.relicReady()")


## For measuring: ?lines=knight,chief,monk|impi,ronin,medjay starts that line-up match at once, CPU against CPU. Anything that is no whole line does nothing.
func _measure(words: String) -> void:
	var lines: Array = Array(words.split("|")).map(func(l: String) -> Array: return Array(l.split(",")))
	var r := MatchRules.from_dict({"mode": MatchRules.Mode.LINEUP, "line_size": lines[0].size(), "lines": lines})
	if r.lines.size() < 2 or r.lines.size() > MatchRules.LINE_MOST:
		return
	rules = r
	lineup.assign(r.lines)
	_want = lineup.size()
	cpu_args.assign(range(_want))
	_fill_lines(r.line_size)
	_close_menu()
	_trickle = splash
	_restart()
	_trickle = false
	_open_versus()


## What the game opens on: "join" or "host" from the link or the command line, "menu", or "" (the fight at once, for
## test runs). `left`: an online session was left in this run, so the link's room is behind him and he gets the menu;
## joining it again would only be refused again, with no way out.
static func _opening(join: String, host: String, words: PackedStringArray, left: bool) -> String:
	if left:
		return "menu"
	if join != "":
		return "join"
	if host != "":
		return "host"
	return "menu" if Array(words).all(func(a: String) -> bool: return a.begins_with("rooms=")) else ""


## The title screen, over the menu at the start of a run; any key, click or pad button lifts it off the menu.
func _open_title() -> void:
	_open_menu()
	title = TitleScreen.new()
	title.layer = menu.layer + 1
	menu.scene.set_process(false)  # it stands still under the title
	title.start.connect(func() -> void:
		menu.scene.arrive(title)  # it frees the title once it has glided in
		title = null)
	add_child(title)


func _open_menu(line := Menu.left) -> void:
	_close_menu()
	_together = false
	_want = 0  # seats picked and then backed out of: not for the next restart
	_solo_leave()
	_unswear()
	if looking != null:
		looking.stop()
	Friends.inviting = 0  # backed out of the room he was called into
	if Training.on:
		cpu_mode = Training.leave()  # the dummy's mode is a static: the next fight meets a CPU that fights again
		hud.corner = ""
	_end_set()
	if sim.winner() != -1:
		_restart()  # a fresh fight behind the menu, as at the start, not the last one's win banner
	menu = Menu.new()
	menu.local.connect(_pick_rules)
	menu.host.connect(_pick_rules.bind(true))
	menu.oath.connect(_swear)
	menu.join.connect(func(code: String) -> void: _guest(code, int(_param("line")) if code == _param("join").to_upper() else 0))
	menu.invite.connect(func(id: int) -> void:
		Friends.inviting = id
		_pick_rules(true))
	menu.random.connect(func() -> void:
		_party = 1
		_pick_fighters(_look_for, true)
		chooser.invites = false)
	menu.controls.connect(_open_controls.bind(_open_menu.bind("Controls and sound")))
	menu.training.connect(_train)
	menu.solo.connect(_solo)
	menu.how.connect(_open_moves.bind(_open_menu.bind("How to play")))
	menu.credits.connect(_open_credits)
	menu.back.connect(_open_title)  # Esc on the menu: the title, the screen before it (play audit #14)
	add_child(menu)
	menu.at(line)
	_figure_at = 0  # a fight since then has dropped the standing drawings (FramePlayer.keep)


## The pause panel: Esc or Start in a running local fight (MVP §2.5).
func _open_pause(by := -1, sound := true) -> void:
	_close_menu()
	pause = PausePanel.new(by, range(count).filter(func(i: int) -> bool: return not _is_cpu(i)))
	var people: Array = range(count).filter(func(i: int) -> bool: return not _is_cpu(i))
	var who: int = by if by >= 0 else (people[0] if people.size() == 1 else -1)
	if who >= 0 and who < sim.fighters.size():
		pause.hero = hud.middle(who)
	pause.pauser = by if by < 0 or not _is_cpu(by) else -1  # only his own Start or Esc resumes (view/pause_panel.gd)
	pause.resume.connect(func() -> void:
		Sfx.ui("pause_out")
		_close_menu())
	pause.restart.connect(func() -> void:
		_close_menu()
		_restart())
	pause.fighters.connect(func() -> void:
		var was: Array = [picks.duplicate(), wins.duplicate(), _want, _loser, _turn, _unplugged.duplicate()]
		var back := func() -> void:  # to this pause: the fight goes on as it was, whatever was chosen on the way to the stage select
			picks = was[0]
			wins = was[1]
			_want = was[2]
			_loser = was[3]
			_turn = was[4]
			for s: int in was[5]:
				if not InputReader.has_pad(s) and not s in _unplugged:
					_unplugged.append(s)
			_unplugged.sort()
			_open_pause(by, false)
		_pick_fighters(_pick_stage.bind(false, true, back), false, back)  # as the button there says; this fight's stage is marked, so one more press stays on it
		chooser.again = true
		_held = true)
	pause.volume_changed.connect(Music.set_volume.bind(false))  # the bus at once, saved once the panel closes (decision 127)
	pause.tree_exiting.connect(func() -> void:
		if Music.unsaved:
			Music.save())
	pause.controls.connect(func() -> void:
		_open_controls(_open_pause.bind(by, false))
		_held = true)  # back to a fight still paused: no second pause_in
	pause.menu.connect(_open_menu)
	pause.camera.connect(_pause_camera)
	pause.moves.connect(func() -> void:
		var p: int = by if by >= 0 and by < count else 0  # a pad that waits for the next match has no fighter yet
		_open_moves(_open_pause.bind(by, false), _who(p), p)  # the pauser's fighter, in his own keys
		_held = true)
	if Training.on:
		Training.add_rows(pause, cpu_mode, func(mode: int) -> void: cpu_mode = mode)
	Rumble.stop()
	add_child(pause)
	_solo_pause()
	if sound:
		Sfx.ui("pause_in")


## The controls screen, from the menu or the pause panel; its back opens `back_to` again.
func _open_controls(back_to: Callable) -> void:
	_close_menu()
	controls = ControlsScreen.new()
	controls.back.connect(back_to)
	add_child(controls)


## How to play and every fighter's moves (view/moves_screen.gd), from the menu or the pause panel; its back opens
## `back_to` again. `fighter`: the page it opens on ("": the rules); `player`: whose keys its rows name.
func _open_moves(back_to: Callable, fighter := "", player := 0) -> void:
	_close_menu()
	guide = MovesScreen.new(fighter, player)
	guide.back.connect(back_to)
	# one page's fighter at a time: all five are 630 MB of drawings
	guide.turned.connect(func(id: String) -> void: FramePlayer.keep(cast() + _warming + PackedStringArray([id])))
	guide.tree_exiting.connect(func() -> void: FramePlayer.keep(cast() + _warming))
	add_child(guide)


## The credits (view/credits_screen.gd), from the menu.
func _open_credits() -> void:
	_close_menu()
	credits = CreditsScreen.new()
	credits.back.connect(_open_menu.bind("Credits"))
	add_child(credits)


## Training (view/training.gd), from the menu: the fighter select and the stage select as for a local fight, then a
## fight that does not end against a dummy that stands. Left by the menu (_open_menu), which puts the CPU back.
func _train() -> void:
	cpu_mode = Training.start()
	_pick_fighters(_pick_stage)


## Solo (view/solo_screen.gd), from the menu: Conquest was started there. What Local play had picked
## is kept and put back when solo is left (_solo_leave); the match is made as any other, from what _solo_setup sets.
func _solo() -> void:
	if _solo_kept.is_empty():
		_solo_kept = {"count": count, "picks": picks.duplicate(), "stage": stage_id, "lives": lives_arg, "minutes": MatchClock.minutes,
				"cpu": cpu_args.duplicate(), "mode": cpu_mode, "levels": FighterSelect.levels.duplicate(), "alts": FighterSelect.alts.duplicate(), "rules": rules}
	solo = SoloScreen.kind()
	_close_menu()
	paused = false
	_trickle = splash and _param("norender") == ""  # as _pick_stage: the art is read under the versus splash
	_solo_setup()
	_restart()
	_trickle = false
	_open_versus()


## Before a solo match's sim is made (first thing in _restart: the ladder's Next and every Again come through there):
## its fighters, with every seat but the first a CPU that fights at the game's own level, its stage and its stocks;
## nothing of Local play's rules screen (_match_rules copies `rules`).
func _solo_setup() -> void:
	var s: Dictionary = SoloScreen.setup()
	if s.is_empty():
		return
	var who: PackedStringArray = s["picks"]
	_want = who.size()
	_joining = 0  # a pad that joined waits for a match that has a seat for it
	for i in who.size():
		picks[i] = who[i]
	cpu_args.assign(range(1, MAX_PLAYERS))
	cpu_mode = Bot.Mode.FIGHT
	FighterSelect.levels.fill(9)  # as it is before anybody picks one: a record is worth the same for all
	rules = MatchRules.new()
	rules.alts = PackedInt32Array([FighterSelect.alts[0], -1, -1, -1])  # his own colour; his foes are dealt theirs
	lives_arg = Array(s["lives"]).max()
	MatchClock.minutes = 0
	if s["stage"] != stage_id:
		_set_stage(s["stage"])


## Solo is left (_open_menu, after its `_want = 0`): Local play finds what it had picked, and a fresh fight of its own
## behind the menu, so `count` is its seats again and not the solo match's.
func _solo_leave() -> void:
	SoloScreen.leave()
	solo = ""
	if _solo_kept.is_empty():
		return
	_want = _solo_kept["count"]
	picks = _solo_kept["picks"]
	lives_arg = _solo_kept["lives"]
	MatchClock.minutes = _solo_kept["minutes"]
	cpu_args = _solo_kept["cpu"]
	cpu_mode = _solo_kept["mode"]
	FighterSelect.levels = _solo_kept["levels"]
	FighterSelect.alts = _solo_kept["alts"]
	rules = _solo_kept["rules"]
	if _solo_kept["stage"] != stage_id:
		_set_stage(_solo_kept["stage"])
	_solo_kept = {}
	_restart()


## After a step (_after_step): the solo mode counts its lost stocks; its words top right.
func _t__solo_heard(events: Array[Dictionary]) -> void:
	SoloScreen.heard(sim, events)
	if SoloScreen.kind() != "":
		hud.corner = SoloScreen.corner()


## The page of the k-th in the room (NetGame.room_cards), -1: of the first of the others, over `under`, the room or the results: whoever
## closes those closes it. It stops nothing: the host can begin all the while.
func _look_at(under: CanvasLayer, k: int) -> void:
	if net == null:
		return  # the connection is gone, its button still stands on the results
	var people: Array = net.room_cards
	if k < 0:
		k = people.find_custom(func(one: Array) -> bool: return one[0] != net.net.me)
	if k < 0 or people.is_empty():
		return
	k %= people.size()
	var seat: int = people[k][0]
	var beside: int = people.slice(0, k).filter(func(one: Array) -> bool: return one[0] == seat).size()
	net.ask_page(seat, beside)
	Tempest.Sound.play("click")
	var screen := PageScreen.new(people[k][1] if people[k][1] != "" else "P%d" % (k + 1), people[k][2], net.page_of.bind(seat, beside), people.size() > 1)
	screen.bond = _bond.bind(seat)
	screen.befriend.connect(_befriend.bind(seat))
	screen.next.connect(func() -> void:
		screen.back.emit()
		_look_at(under, k + 1))
	Menu.over(under, screen)


## match_over's listener: the records count the match (online this PC's own player only), and the results get their
## lines, after those of any other listener, and in solo Next for Again.
func _solo_over(summary: Dictionary) -> void:
	Records.on_match_over(summary, net.session.local if net != null and net.session != null else -1, _party)
	ResultsScreen.notes = ResultsScreen.notes + Records.notes
	if net != null and net.room_cards.size() > 1:
		ResultsScreen.more.append(["Players", func() -> void:
			if results != null:
				_look_at(results, -1)])
	if SoloScreen.kind() != "":
		ResultsScreen.next_label = SoloScreen.next_label()


## The results are open (where they are made): in solo the foes and the stage are set, so its buttons are Again (or
## Next) and Leave, which is the menu (_solo_back), and Change fighter where a new run begins (SoloScreen.can_change).
func _t__solo_results() -> void:
	if results == null or SoloScreen.kind() == "":
		return
	results.only_leave()
	results._buttons[2].text = "Change fighter"
	results._buttons[2].visible = SoloScreen.can_change()


## The pause panel is open (_open_pause): no Change fighters in solo, for the same reason.
func _solo_pause() -> void:
	if SoloScreen.kind() == "":
		return
	for b in pause.lines:
		if b.text == "Change fighters":
			pause.drop(b)
			return


## Esc after a win (_back): the stage select, or in solo the menu.
func _solo_back() -> void:
	if SoloScreen.kind() != "":
		_open_menu()
	else:
		_pick_stage(false, true)


## True while a screen is open over the fight: it does not step, and its keys wait.
func _screen_open() -> bool:
	return menu != null or picker != null or pause != null or controls != null or chooser != null or versus != null or loader != null \
			or guide != null or credits != null or ruler != null or duel != null or is_instance_valid(Replays.screen) or Replays.paused


## The stage select: from the menu's Local play or Host online, or Esc after a win. A pick starts a fight there, or
## hosts a room that fights there; back, the fighter select. The rules' Random skips it on the way to a fight, but not
## for who asks to see it (`ask`: the results' Choose a stage, Esc after a win, the pause). `back`: the fighter select's back.
func _pick_stage(hosting := false, ask := false, back := Callable()) -> void:
	_close_menu()
	var pick: int = MatchRules.StagePick.PLAYERS if Training.on else rules.stage_pick
	var many: int = net.people(Array(net.net.peers())) if _camp else (_party + 1 if hosting else (_want if _want > 0 else count))
	var maps := PackedStringArray(Array(StageView.IDS).filter(func(id: String) -> bool: return Stage.holds(id, many)))
	if pick == MatchRules.StagePick.RANDOM and not ask:  # the rules' stage choice: no screen, a stage is drawn
		_stage_chosen(StageSelect.draw(stage_id, maps), hosting)
		return
	var by_score: bool = rules.mode == MatchRules.Mode.TIME and not Training.on
	if back.is_valid():
		StageSelect.random_pick = ""  # from a fight: its own stage is marked, though Random drew it
	picker = StageSelect.new(stage_id, lives_arg if lives_arg > 0 else tuning.lives, MatchClock.minutes, by_score, maps)
	picker.platforms = rules.platforms
	picker.lined = _line_size() > 0
	picker.online = Training.on  # training has no rules to pick; a host picks the room's, which his start message carries
	picker.picker_seat = _picker_seat(pick)
	var keep := func() -> void:
		rules.platforms = picker.platforms
		lives_arg = picker.stocks  # the stocks picked (decision 149); _restart and _go_online read lives_arg
		MatchClock.minutes = picker.minutes  # and the time limit
		if ask_rules and not Training.on and OS.get_cmdline_user_args().is_empty():  # as _ready reads it
			RulesScreen.save_file(_match_rules())
	picker.chosen.connect(func(id: String) -> void:
		keep.call()
		_stage_chosen(id, hosting))
	picker.back.connect(func() -> void:  # back a step, as on Ultimate (audit #33), keeping the stocks and the time picked
		keep.call()
		_pick_fighters(_pick_stage.bind(hosting, ask and back.is_valid(), back), hosting, back if back.is_valid() else _rules_back(hosting))
		chooser.again = back.is_valid()
		_held = back.is_valid())
	add_child(picker)
	_cards_here(picker.picker_seat)
	_held = back.is_valid()  # from the pause: its fight still waits under this screen


## A stage is picked, on the select or by the rules' Random: the fight there, or the room that fights there.
func _stage_chosen(id: String, hosting: bool, link: Transport = null) -> void:
	_turn += 1
	_close_menu()
	paused = false
	_trickle = hosting or _camp or (splash and _param("norender") == "" and not Training.on)  # there is a lobby or, as _open_versus, a splash to read under
	_set_stage(id)
	_save_last()
	if _camp:
		_camp = false
		net.stage_id = id
		net.rules = _match_rules()
		_show_room()  # it says who is still loading, or that nobody has come yet
		net.confirm()
	elif hosting:
		_go_online("", link)
		net.set("rules", _match_rules())  # the room's rules go out in the host's start message (net/net_game.gd)
		_take_pick()  # again: only under these rules does his whole line count
	else:
		_restart()
		if not Training.on:
			_open_versus()
	_trickle = false


## The rules screen (view/rules_screen.gd), from the menu's Local play and Host online, before the fighter select;
## back, the menu. Not on a rematch, in Training or in a solo mode. The stocks and the time are also the stage
## select's pickers: both show lives_arg and MatchClock.minutes.
func _pick_rules(hosting := false) -> void:
	if not ask_rules:
		_pick_fighters(_pick_stage.bind(hosting), hosting)
		return
	_close_menu()
	var shown := MatchRules.from_dict(rules.to_dict())
	shown.lives = lives_arg
	shown.time = MatchClock.minutes * 3600
	ruler = RulesScreen.new(shown, tuning.lives, picks.slice(0, 2), count)
	ruler.online = hosting
	ruler.done.connect(func() -> void:
		var picked: MatchRules = ruler.rules
		lives_arg = picked.lives
		MatchClock.minutes = picked.time / 3600
		if picked.to_dict() != shown.to_dict():
			_end_set()  # other rules: a new set
		rules = picked
		_pick_fighters(_pick_stage.bind(hosting), hosting, _rules_back(hosting)))
	ruler.back.connect(_open_menu)
	add_child(ruler)


## The menu's line-up match: straight to the fighters with that mode set, in the rules he has; back from there, the rules, where he
## picks how many fighters each brings. His own rules come back with the menu (_unswear).
func _swear(hosting: bool) -> void:
	_lend_line(rules.line_size)
	_end_set()
	_pick_fighters(_pick_stage.bind(hosting), hosting, _rules_back(hosting))


## Who joins by a code. `line`: how many fighters each brings there, as the host's link says (_copy_link), so that he picks them at once.
func _guest(code: String, line := 0) -> void:
	_lined = line in MatchRules.LINE_SIZES
	if _lined:
		_lend_line(line)
	_pick_fighters(_go_online.bind(code), true)


func _lend_line(size: int) -> void:
	var own := MatchRules.from_dict(rules.to_dict())
	own.lives = lives_arg
	own.time = MatchClock.minutes * 3600
	RulesScreen.aside = own
	rules = MatchRules.from_dict(own.to_dict())
	rules.mode = MatchRules.Mode.LINEUP
	rules.line_size = size


func _unswear() -> void:
	if RulesScreen.aside == null:
		return
	rules = RulesScreen.aside
	RulesScreen.aside = null
	lives_arg = rules.lives
	MatchClock.minutes = rules.time / 3600
	if net == null:
		_restart()  # as _solo_leave: a fight of his own behind the menu


## Where the fighter select's back goes: the rules screen it came from, or (none) the menu.
func _rules_back(hosting: bool) -> Callable:
	return _pick_rules.bind(hosting) if ask_rules and not Training.on else Callable()


## The rules the next sim fights by: a copy, so the menus never change a match that runs. Training keeps the game as
## it ships; a solo mode sets `rules` itself. `_decide`: this one is a sudden death between those seats.
func _match_rules() -> MatchRules:
	if Training.on:
		var free := MatchRules.new()
		free.platforms = rules.platforms
		return free
	var r := MatchRules.from_dict(rules.to_dict())
	r.lives = lives_arg
	r.time = MatchClock.minutes * 3600
	r.sudden = not _decide.is_empty()
	r.seats = _decide.duplicate()
	if r.mode == MatchRules.Mode.LINEUP:
		r.teams.clear()
		if r.sudden:
			r.mode = MatchRules.Mode.STOCK  # the ordinary decider, between those who stood at the end
		elif net == null:  # online the room's own (NetGame)
			_fill_lines(r.line_size)
			r.lines = lineup.slice(0, count)
	return r


## How many fighters each one picks in order: 3 or 5 in a line-up match, else 0. Online by the room's rules.
func _line_size() -> int:
	var r: MatchRules = rules if net == null else net.rules
	return r.line_size if r.mode == MatchRules.Mode.LINEUP and not Training.on and solo == "" else 0


## How many can sit at the fire online.
func _most() -> int:
	return MatchRules.LINE_MOST if _line_size() > 0 else NetGame.MOST


## Every seat a whole line of `n`: one that has none yet, or one of the other length, gets his pick first and the rest at random.
func _fill_lines(n: int) -> void:
	lineup.resize(MAX_PLAYERS)
	for i in MAX_PLAYERS:
		if lineup[i].size() != n:
			var rest: Array = Array(Sim.fighter_list()).filter(func(id: String) -> bool: return id != picks[i])
			rest.shuffle()
			lineup[i] = PackedStringArray([picks[i]] + rest.slice(0, n - 1))
		picks[i] = lineup[i][0]


## A new sim is on screen (_reset_view), offline or online: the match's numbers start again, but a decider keeps the
## first match's.
func _new_match() -> void:
	_counted = false
	Records.gained = PackedStringArray()
	_told = {}
	_drop_made()
	ResultsScreen.more = []
	if net != null:  # the wins go by place in the match: when somebody left or came they would be the wrong people's
		if Array(net._seats) != _room:
			_end_set()
		_room = Array(net._seats)
	if sim.rules.sudden and solo != "replay":  # a decider that is watched is a match of its own
		_deciders += 1
	else:
		_deciders = 0
		_first = {}
		stats.clear()
		if _set_won():
			wins.fill(0)  # a set that is won starts again, online too
	if net == null:
		hud.banner = ""  # SUDDEN DEATH
	hud.set("wins", wins)  # view/hud.gd draws the set's wins


## A step's events to the match's numbers; a decider's are not counted: the results show the first match's.
func _t__heard(events: Array[Dictionary]) -> void:
	if not sim.rules.sudden or solo == "replay":
		stats.heard(events, sim)
		stats.watch(sim)


## The set is over or left: its wins and the stage turns start again (the menu, other rules, more or fewer players).
func _end_set() -> void:
	wins.fill(0)
	_turn = 0
	_loser = -1


## Whose pick the stage is, by the rules' stage choice: -1 = anyone (Players pick, nobody to ask, or no match yet).
func _picker_seat(pick: int) -> int:
	var people: Array = range(count).filter(func(i: int) -> bool: return not _is_cpu(i))
	if pick == MatchRules.StagePick.TURNS and not people.is_empty():
		return people[_turn % people.size()]
	return _loser if pick == MatchRules.StagePick.LOSER and _loser in people else -1


## The versus splash over a match about to start (view/versus_screen.gd). Offline the fight waits for it, as under any
## screen; online the match goes on under it, untouched.
func _open_versus() -> void:
	if not splash or _param("norender") != "":
		return
	_close_versus()
	var seats: Array[Dictionary] = []
	for i in count:
		var cpu: bool = net == null and _is_cpu(i)
		seats.append({"fighter": _who(i), "colour": PLAYER_COLOURS[i], "cpu": cpu, "alt": alt_swap(i), "words": "LV %d" % FighterSelect.levels[i] if cpu
			else (net.name_of(i) if net != null else PlayerNames.shown(i))})
		seats[i]["card"] = _card_of(i)
	if Ladder.on and not Packs.coming(TowerScreen.PACK):  # a slow line: the plain splash till the tower is here
		versus = TowerScreen.new(stage_id, seats, Ladder.index, TowerScreen.Kind.CLIMB) if Ladder.climbs() else TowerScreen.new(stage_id, seats, Ladder.index)
		versus.back.connect(_solo_back)
	else:
		versus = VersusScreen.new(stage_id, seats)
	versus.done.connect(_end_versus)
	add_child(versus)
	hud.muted = true


## Player i's card: the room's word online, here his own; {} for a CPU and for who has no name.
func _t__card_of(i: int) -> Dictionary:
	if net != null:
		return net.card_of(i)
	return Profile.card(PlayerNames.list[i], _who(i)) if not _is_cpu(i) and Records.named(PlayerNames.list[i]) else {}


## The stage select's cards: whose pick it is, or everybody's where they are one or two.
func _cards_here(pick := -1) -> void:
	var here: Array = []
	if net != null:
		here = net.room_cards.map(func(one: Array) -> Array: return [one[2], one[1]])
	else:
		here = range(count).filter(func(i: int) -> bool: return pick < 0 or i == pick).map(func(i: int) -> Array: return [_card_of(i), PlayerNames.shown(i)])
	here = here.filter(func(one: Array) -> bool: return not one[0].is_empty())
	for k in here.size() if here.size() <= 2 else 0:
		PlayerCard.put(picker, here[k][0], here[k][1] if here[k][1] != "" else "P%d" % (k + 1), StageSelect.CARD_AT - Vector2((here.size() - 1 - k) * (PlayerCard.MIDDLE.x + 8.0), 0), Color.TRANSPARENT, PlayerCard.MIDDLE)


## The splash is over or skipped. What is not read yet is read behind the loading screen, never in one block that looks frozen.
func _end_versus() -> void:
	if versus == null:
		return  # a second press before it was gone
	var rest := 0
	for id in _warming:
		rest += FramePlayer.left(id)
	if net != null or _warming.is_empty() or (rest < LOAD_FROM and Transition.holds()):
		_close_versus()
		return
	versus.queue_free()
	versus = null
	loader = LoadScreen.new(_warming, stage_id)
	add_child(loader)


func _close_versus() -> void:
	if versus != null or loader != null:
		for screen: CanvasLayer in [versus, loader]:
			if screen != null:
				screen.queue_free()
		versus = null
		loader = null
		draw_size.new_fight()  # its first seconds count from here: those under the screen were not the fight's
		hud.muted = false
		if net == null and not _warming.is_empty() and not Transition.holds():
			_warm_all()  # closed by a press before all was read: the rest now, never in the fight
		# else the tempest stays shut over it (Transition.wait) while _warm_some reads on, a few a frame: no stopped frame


## The fighter select (view/fighter_select.gd), from the menu: the picks, then `then` (the stage select, or going
## online, where only player 1 picks). Back, `back` (the menu if none).
func _pick_fighters(then: Callable, online := false, back := Callable()) -> void:
	_close_menu()
	var pulled: Array[int] = _unplugged.duplicate()
	_unplugged.clear()  # a pad pulled in the last fight must not leave a seat that nobody can pick for
	# the seats wanted, a pad seated mid-fight too; count follows only on chosen, as the sim behind has count fighters
	var want: Array[int] = [maxi(_want if _want > 0 else count, _joining)]
	var after: bool = net != null and net.session != null  # a match was played: its players, nobody else
	var who := func() -> Array[bool]:
		if _together and not (after and _party == 1):
			var people: Array[bool] = []
			people.resize(_party if after else mini(_people_here(), _most() - (chooser.away.size() if chooser != null else 0)))
			return people  # no CPU goes online
		for s in MAX_PLAYERS:  # a pad that joined while the select is up has a seat on it, and a fighter in the fight
			if not online and InputReader.has_pad(s):
				want[0] = maxi(want[0], s + 1)
		if _line_size() > 0:
			want[0] = mini(want[0], MatchRules.LINE_MOST)
		var cpu: Array[bool] = []
		for i in (1 if online else want[0]):
			# a pad-only seat whose pad came out here has nobody to pick for it: the CPU's, which can be taken away
			cpu.append(not online and (_is_cpu(i) or (i in _unplugged and i >= Bindings.KEYBOARDS)))
		return cpu
	chooser = FighterSelect.new(_start_picks(), who, _line_size(), lineup)
	print("NET fire line %d" % _line_size())
	chooser.colours = PLAYER_COLOURS
	chooser.together = _together and not (after and _party == 1)
	chooser.online = online and not chooser.together
	chooser.invites = invites and solo == "" and not Training.on and not after
	chooser.invite.connect(_invite)
	chooser.seats.connect(func(n: int) -> void: want[0] = n)  # a CPU seat added or taken away (decision 150)
	chooser.chosen.connect(func(chose: PackedStringArray) -> void:
		_party = chooser.own if _together else 1
		var all := chose.duplicate()  # and the rest of everybody's lines
		if _together:
			chose = chose.slice(0, _party)  # the friends online choose for themselves
			for s in range(_party, FighterSelect.alts.size()):
				FighterSelect.alts[s] = -1
		if _camp:
			_want = maxi(_party, 2)  # should the room be lost, they fight here
		elif not online:
			if want[0] != count:
				_end_set()
			elif range(chose.size()).any(func(i: int) -> bool: return chose[i] != picks[i]):
				wins.fill(0)  # new fighters: a new set, but the same people: whose turn it is and who lost stay
			_want = want[0]  # the next _restart takes it
		for i in chose.size():
			picks[i] = chose[i]
			if chooser.line > 0:
				lineup.resize(MAX_PLAYERS)
				lineup[i] = chooser.lines[i]
				for id in chooser.lines[i]:
					if not id in all:
						all.append(id)
		_chosen = maxi(_chosen, chose.size())
		if solo == "" and net == null:  # solo's foes are not Local play's picks, nor a room's stage his own
			_save_last()
		_moves_at = 0
		if _camp:
			_take_pick()
		if net == null:  # with a room open _read_picks sizes the sheets by everybody in it
			FramePlayer.fit(all)
		_warmed.clear()
		_warming = all  # read while the next screen (the stage select, the lobby) is up
		_close_menu()
		(_pick_stage if _camp else then).call())
	chooser.back.connect(func() -> void:
		if _camp:  # a friend may be on his way: asked first, and nobody here loses his seat
			if _leave_asked == 0:
				_leave_asked = ASK_FRAMES
				chooser.tell("Once more closes the room")
				return
			_leave_asked = 0
			_break_camp()
			chooser.tell("The room is closed")
			return
		if online and _together and not after:  # everything here is one player's again
			_together = false
			chooser.online = true
			chooser.together = false
			return
		if back.is_valid():
			for s in pulled:  # the same fight goes on: his seat stands idle, not the CPU's (audit #34), unless his pad is back
				if not InputReader.has_pad(s) and not s in _unplugged:
					_unplugged.append(s)
			back.call()
		else:
			_open_menu())
	chooser.seat_toggled.connect(func(p: int) -> void:
		if p in human_seats or p in _unplugged:  # his pad came out while he chose: the seat is the CPU's again
			human_seats.erase(p)
			_unplugged.erase(p)
		else:
			human_seats.append(p))
	chooser.seat_freed.connect(func(p: int) -> void:
		human_seats.erase(p)
		_unplugged.erase(p))
	add_child(chooser)


## Where the select's cursors start: the last picks, but a CPU seat never picked for starts on Random, which the
## select settles into a fighter (not always the Gladiator that `picks` holds for the sim).
func _start_picks() -> PackedStringArray:
	var start := picks.duplicate()
	for i in range(_chosen, MAX_PLAYERS):
		if _is_cpu(i):
			start[i] = FighterSelect.RANDOM
	return start


## The fighters, stocks and stage last picked (last_path), so they outlive _leave()'s new scene and the game's end.
## Every value is checked, and a file that cannot be read changes nothing. Not with players=, lives= or stage=: a
## test run or a recording says what it wants.
func _load_last() -> void:
	FighterSelect.alts.fill(-1)  # a new game: the colours are dealt out until somebody picks one
	if last_path == "" or not FileAccess.file_exists(last_path):
		return
	if Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.get_slice("=", 0) in ["players", "lives", "stage"]):
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(last_path)) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return
	var got: Dictionary = json.data
	var known: PackedStringArray = Sim.fighter_list()
	var saved: Variant = got.get("picks")
	if typeof(saved) == TYPE_ARRAY and saved.size() in [4, MAX_PLAYERS]:  # four, till there were eight seats
		for i in saved.size():  # each for himself: one who has left the roster takes no other along
			if typeof(saved[i]) == TYPE_STRING and saved[i] in known:
				picks[i] = saved[i]
	var where: Variant = got.get("stage")
	if typeof(where) == TYPE_STRING and where in StageView.IDS:
		stage_id = where
	var lives: Variant = got.get("lives")
	if typeof(lives) == TYPE_FLOAT and lives >= 1 and lives <= StageSelect.STOCKS_MAX and lives == floorf(lives):  # JSON hands every number over as a float
		lives_arg = int(lives)
	var cloth: Variant = got.get("alts")  # absent in a file from before the colour pick
	if typeof(cloth) == TYPE_ARRAY and cloth.size() in [4, MAX_PLAYERS] and cloth.all(func(c: Variant) -> bool: return typeof(c) == TYPE_FLOAT and int(c) == c and c >= -1 and c < MAX_PLAYERS):
		for i in cloth.size():
			FighterSelect.alts[i] = cloth[i]
	var out: Variant = got.get("random_out")  # the stages taken out of Random (part 4)
	if typeof(out) == TYPE_ARRAY:
		StageSelect.random_out = PackedStringArray(out.filter(func(id: Variant) -> bool: return typeof(id) == TYPE_STRING and id in StageView.IDS))


## Written whenever the fighters or the stage are picked. A browser keeps the file in IndexedDB.
func _save_last() -> void:
	var r: Variant = get("rules")
	if r != null and "alts" in r:  # MatchRules carries the colours into the match, the room and a replay
		r.alts = FighterSelect.alts.duplicate()
	if last_path == "":
		return
	var file := FileAccess.open(last_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"picks": Array(picks), "lives": lives_arg, "stage": stage_id, "alts": Array(FighterSelect.alts), "random_out": Array(StageSelect.random_out)}))
		file.close()


func _set_stage(id: String, thin: bool = rules.platforms) -> void:
	stage_id = id
	_still = Packs.coming("map/" + id)
	if _still and _booted:  # not the one behind the title: the fighters go before it
		Packs.hurry("map/" + id)
	if _spread() and not Array(StageView.living_files(id, thin)).all(func(path: String) -> bool: return ResourceLoader.has_cached(path)):
		_still = true  # its big sheets in one block held the picture for over a second: _come_alive reads them
	stage.show_stage(id, thin, _still)
	if net == null:
		_stage_ahead.clear()  # the map holds them now
	birds.clear()  # the old map's, over a held fight
	ambience.show_map(id)
	lighting.show_stage(id, stage.stage)
	camera.span = StageView.span(id)  # the causeway's art reaches 64 px past each side (the owner's option B)
	for drawn: FramePlayer in frames:  # the stage's light on the fighters (none before they are made)
		drawn.set_light(Lighting.of(id))
	for p in props:
		if p != null:
			p.set_light(Lighting.of(id))
	effects.dust_tint = Effects.dust_of(StageView.info(id))  # its ground's dust
	_look()  # the new layers take the camera's view


## For measuring: ?size=full keeps the large picture, ?light=full, simple or off sets the light, both until the page is
## closed. ?off=pool,shadows leaves parts of the fight's picture out (Lighting.off). Nothing is saved or sent; any other word does nothing.
static func _for_this_visit(size: String, light: String, off := "") -> void:
	Lighting.off = off.split(",", false)
	if Lighting.off.has("blood"):
		Gore._loaded = true  # the kept choice is not read, and stays as it is
		Gore.mode = Gore.OFF
	DrawSize.held = size == "full"
	Lighting.only = Lighting.NAMES.find(light.capitalize())


## A word from the page's address in a browser (?name=value), or from the command line (name=value).
static func _param(key: String) -> String:
	if OS.has_feature("web"):
		var v: Variant = JavaScriptBridge.eval("new URLSearchParams(location.search).get('%s') || ''" % key)
		return str(v) if v != null else ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(key + "="):
			return arg.trim_prefix(key + "=")
	return ""


## Closes the menu, the stage select, the pause panel and the controls screen. A mouse button held across a screen
## needs a new click on the fight, and a press that went to a screen is no tap (InputReader.taps).
func _close_menu() -> void:
	for screen: CanvasLayer in [menu, picker, pause, controls, chooser, title, guide, credits, ruler]:
		if screen != null:
			screen.queue_free()
	_close_versus()
	_held = false
	title = null
	menu = null
	picker = null
	chooser = null
	pause = null
	controls = null
	guide = null
	credits = null
	ruler = null
	InputReader.mouse_down.clear()
	InputReader.hush()


## Hosts a new room (code "") or joins one. The local fight stays on screen, frozen, until the match starts.
## `link` is a test's pretend network; without one, the rooms server.
func _go_online(code: String, link: Transport = null) -> void:
	_close_menu()
	_open_net(code, link)
	_show_room()


## Random match: looks for anybody who looks too.
func _look_for() -> void:
	_close_menu()
	looking = Looking.new(self)


func _open_net(code: String, link: Transport = null) -> void:
	panel.visible = false
	paused = false  # online F2 is off: nothing could undo it
	if link == null:
		var rooms: String = _param("rooms")
		var web := WebRtcTransport.new()
		if Account.trusts(rooms):
			web.key = Account.key()
		web.open("%s/room/%s" % [rooms if rooms != "" else NetGame.ROOMS, code if code != "" else "new"], BuildId.value())
		link = web
	# The files' values, not the F4 panel's or an older load's: the build id that lets games into one room hashes the files.
	var files := Tuning.from_file()
	InputReader.tuning = files  # light attack's memory keeps a click as long as this sim's buffer (_leave() reloads the panel's)
	net = NetGame.new(files, Moves.from_file(), link, Bot.think.bind(Bot.Mode.FIGHT))
	_take_pick()  # the host's start message carries everyone's
	net.has.clear()
	_read_picks()
	if code == "":
		net.stage_id = stage_id  # the host's pick goes out in the start message; a guest takes the host's
		net.lives = lives_arg  # and the room's rules, from his stage select: his stocks (0: the tuning's) and time limit
		net.time_frames = MatchClock.frames(MatchClock.minutes)
	_asked = code
	_told_code = false


## The fire's "invite online" (view/fighter_select.gd): the first press opens a room, which nobody leaves his seat for; the
## next ones copy its link. At a fire that goes online anyway: from here on everybody at this computer has a seat of his own.
func _invite() -> void:
	if net != null:
		if net.session == null and net.net.code != "" and OS.has_feature("web"):
			_copy_link()
			chooser.tell("Link copied: send it to your friend")
		return
	if chooser.online:
		_together = true
		chooser.online = false
		chooser.together = true
		return
	_party = _people_here()
	if _party >= _most():
		chooser.tell("The fire is full: nobody can join")
		return
	_open_camp()


func _open_camp(link: Transport = null) -> void:
	if sim.winner() != -1:
		_restart()  # as _open_menu: the last fight's results must not open under the room
	_open_net("", link)
	net.rules = _match_rules()
	_camp = true
	_together = true
	chooser.together = true


## The people at this computer, side by side from seat 1 on: a pad beside an empty seat moves up, his pick with him.
func _people_here() -> int:
	var n := 1
	for s in range(1, InputReader.seats.size()):
		if InputReader.has_pad(s) or (s < Bindings.KEYBOARDS and s in human_seats):
			if s > n:
				InputReader.move(s, n)
				if chooser != null:
					chooser.shift(s, n)
			n += 1
	return n


## A tick of the room whose lobby is the fire: who has come sits down there, the code stands over it.
func _tick_camp() -> void:
	if net.over != "":
		var why: String = net.over
		_break_camp()
		if picker != null:  # back to the fire, which says why: else a CPU stands in for the friend without a word
			_pick_fighters(_pick_stage, false, _rules_back(false))
		if chooser != null:
			chooser.tell(why.get_slice("\n", 0))
		return
	if net.notice != "" and chooser != null:
		chooser.tell(net.notice)
		net.notice = ""
	if chooser == null:
		return
	net.card = Profile.card(Profile.name_of(), net.fighter)
	net.more.clear()  # the host counts them, or too many come in; their fighters are told once they are picked (_take_pick)
	for s in range(1, chooser.own):
		net.more.append({"fighter": net.fighter, "name": PlayerNames.list[s], "alt": -1, "card": Profile.card(Profile.name_of(s), net.fighter)})
	_tell_lines(chooser.lines, _line_size() - 1)  # as far as picked; whole only once they are sure of it
	var guests: Array[Dictionary] = []
	var linked: PackedInt32Array = net.net.peers()
	linked.sort()  # they come as they were linked; the match goes by seat
	for seat in linked:
		if net._links.has(seat):
			guests.append({"fighter": net._picks.get(seat, "knight"), "name": net._names.get(seat, ""), "alt": net._alts.get(seat, -1), "line": net._lines.get(seat, PackedStringArray()), "card": net._cards.get(seat, {})})
			guests.append_array(net._more_of(seat))
	chooser.away = guests
	chooser.code = net.net.code
	var said: Dictionary = RoomScreen.of(net, true)
	chooser.wait = said.wait if not guests.is_empty() or net.net.me < 0 or not net.net.joining().is_empty() else "Waiting for a friend"


## The room is closed, and everybody here goes on sitting at the fire, for a local fight.
func _break_camp() -> void:
	net.leave()
	net = null
	_camp = false
	_together = false
	_party = 1
	InputReader.tuning = tuning
	hud.lobby = false
	hud.banner = ""
	hud.corner = ""
	if chooser != null:
		chooser.together = false
		chooser.away = []
		chooser.code = ""
		chooser.wait = ""


## This computer's fighters, names and colours, as picked: before the first match and after each (_open_results). NetGame tells the others.
func _take_pick() -> void:
	net.fighter = picks[0]
	net.player_name = PlayerNames.list[0]
	net.alt = FighterSelect.alts[0]
	net.card = Profile.card(Profile.name_of(), picks[0])
	net.own_page = Profile.page
	net.more.clear()
	for s in range(1, _party):
		net.more.append({"fighter": picks[s], "name": PlayerNames.list[s], "alt": FighterSelect.alts[s], "card": Profile.card(Profile.name_of(s), picks[s])})
	_tell_lines(lineup)


## Everybody's line at this computer to the room, `most` fighters of each: its rules may ask for lines of another length than the
## last ones here, and then none is told and he is asked to pick (_net_tick).
func _tell_lines(all: Array[PackedStringArray], most := MatchRules.LINE_SIZES[-1]) -> void:
	for s in 1 + net.more.size():
		var his := PackedStringArray()
		if _line_size() > 0 and s < all.size() and (most < _line_size() or all[s].size() == _line_size()):
			for id in all[s].slice(0, most):
				if id != FighterSelect.RANDOM:
					his.append(id)
		if s > 0:
			net.more[s - 1].line = his
		else:
			net.line = his


## Reads the art of every fighter picked in the room that is not read yet: his own at once, the others' as the host tells.
func _read_picks() -> void:
	var all: PackedStringArray = PackedStringArray([net.fighter] + net.more.map(func(one: Dictionary) -> String: return one.fighter)) + net.room_picks
	if _line_size() > 0:
		for his: PackedStringArray in [net.line] + net.more.map(func(one: Dictionary) -> PackedStringArray: return one.get("line", PackedStringArray())):
			all.append_array(his)
		for seat: int in net.room_lines:
			for his: PackedStringArray in net.room_lines[seat]:
				all.append_array(his)
	if FramePlayer.fit(all):
		net.has.clear()  # to be read again, in the other size
		_warmed.clear()
	for id: String in all:
		if not id in net.has and not id in _warming:
			_warming.append(id)
			net.loading = net.session == null


## One online tick: this player's input comes from keyboard 1 and every seated gamepad, whichever fighter he is.
func _net_tick() -> void:
	_read_picks()
	var mapping: bool = picker != null and net.session != null  # not the picker of the room's first match
	net.choose(chooser != null or mapping, mapping)
	var memory: Dictionary = InputReader._attack.duplicate()
	var played: bool = net.session != null
	var away: bool = controls != null or chooser != null or mapping  # F8's screen: its keys are not the fighter's
	var mine := PackedInt32Array()
	for k in 1 + net.more.size():
		var he: Fighter = net.session.sim.fighters[net.session.local + k] if net.session != null else null
		var frozen: bool = he != null and he.hitlag > 0
		var in_aerial: bool = he != null and he.state == Fighter.State.AIR_ATTACK
		mine.append(InputFrame.NEUTRAL if away else (InputReader.read_online(frozen, in_aerial) if net.more.is_empty() else InputReader.read(k, frozen, in_aerial)))
	if Finisher.force and net.session != null and net.session.sim.winner() == -1:
		mine[0] = Bot.think(net.session.sim, net.session.local, Bot.Mode.FIGHT)
	var stepped: bool = net.tick(mine[0], mine.slice(1))
	if not stepped:  # the session dropped this read (the lobby, a stall): light attack's memory ages only with the frames the sim gets
		InputReader._attack = memory
	_tick_rated()
	if _camp:
		_tick_camp()
		return
	if _lined and net.session == null and net.net.me >= 0 and _line_size() > 0:  # the room has told its rules: the line he picked for them
		_lined = false
		_take_pick()
	var short: bool = net.session == null and net.over == "" and net.net.me >= 0 and net.line.size() < _line_size()  # the room asks for a line he has not picked yet
	if short and chooser == null and menu == null and controls == null:
		_pick_fighters(_take_pick, true, _leave)
	if short and chooser != null:
		_tell_lines(chooser.lines, _line_size() - 1)
	if (chooser != null or mapping) and (net.over != "" or (net.session == null and not short)):
		_close_menu()  # the room ended or is a lobby again: that is what he must read now
	if played and net.session == null and net.over == "":  # the last friend left: the host is back in his lobby (NetGame._to_lobby)
		_close_versus()
		_met = ""  # the same friend back in: the splash again
		_restart()  # a fresh fight behind the lobby, as when the room was made: no results, no win banner
	if net.session != null and net.session.sim != sim:  # the match, or a rematch, began
		if chooser != null:
			hud.show_message("The match began: you keep your fighter", 240)
		if mapping:
			hud.show_message("The match began: the map stays", 240)
		if controls != null or chooser != null or mapping:
			_close_menu()  # opened in the lobby, or a fighter not chosen in time: he would stand still behind it
		var first: Dictionary = InputReader._attack.duplicate() if stepped else {}  # it took this read as its first input
		sim = net.session.sim
		_set_stage(net.stage_id, sim.rules.platforms)
		count = sim.fighters.size()
		_reset_view()
		for slot: int in first:  # so a held Attack is a fresh press to its fighters, as to the sim (MVP §2.2)
			InputReader._attack[slot] = [0, true] if first[slot][1] else [Fighter.NO_PRESS, false]
		var met := "%s %s" % [net.names, sim.fighter_names]
		if _met != met:
			_met = met
			_open_versus()
	var here: int = net.net.peers().size()
	if here > _here and net.session == null:
		Moments.play("join")
	_here = here
	if net.notice != "":
		hud.show_message(net.notice, 240)
		net.notice = ""
	if stepped:
		_after_step()
	if net.session != null:  # a rollback's taken-back hits leave the screen, on a tick that stepped or not
		var gone: PackedStringArray = net.session.take_withdrawn()
		effects.withdraw(gone)
		stats.withdraw(gone)
		gore.withdraw(gone)
	if results != null and results.line != null:
		results.pick_map(net.in_charge() and not net.stranger)
		results.line.text = net.choice_line() if net.session != null and net.over == "" else "\n".join(PixelLetters.wrap(net.over, 570.0))  # why it ended: clear of the winner
		results.wait.say("Rematch" if net.session != null and net.over == "" and net.hurry() != 0 else "")
		results.line.position.x = CloseView.X + (Ticker.ROOM if results.wait.visible else 0.0)
	if is_instance_valid(_hurry) and (chooser != null or (picker != null and net.session != null)):  # none at the fire of a guest asked for his line
		_hurry.text = "" if net.hurry() <= 0 else "Rematch was pressed: the match starts in %d s" % net.hurry()
	var s: Rollback = net.session
	# the owner: "the multiplay join code is gone and i need it in the game". Not a code that lets nobody in any more.
	hud.corner = "" if s == null or net.stranger or (net.net.me == 0 and net.over != "") else ("Room code:  " + net.net.code if net.open_to_join() else "Host left: nobody new can join")
	hud.corner += "" if s == null or not Hud.dev else "   ping %s ms   rollback %d   delay %d%s%s" % [net.ping_ms if net.ping_ms >= 0 else "?",
		s.last_rollback, s.delay, "   " + net.net.route if net.net.route != "" else "", "   waiting" if s.stalled else ""]
	if s != null:
		net.note_fps(Engine.get_frames_per_second())
		if net.slow != "" and net.over == "" and sim.winner() == -1:
			hud.corner += "\n" + net.slow  # small, under the room's code, clear of the clock: whose computer holds the match up
	_stalled = _stalled + 1 if s != null and s.stalled else 0
	if sim.start_left <= VERSUS_OFF or _stalled >= WAIT_FRAMES or net.over != "":
		_close_versus()  # in time for the fight, and off a message the players must read
	hud.lobby = s == null
	# the lobby's own line names Enter only (net/net_game.gd): a pad's Start does the same
	hud.banner = net.over + "\nEnter or Start: the menu" if net.over != "" else (net.status.replace("Press Enter to start", "Enter or Start: begin") if s == null else
		(net.waiting + "\nEsc or Back: leave" if net.waiting != "" else ("Waiting for the other players…\nEsc or Back: leave" if _stalled >= WAIT_FRAMES else "")))
	hud.wait.say(hud.banner.get_slice("\n", 0).trim_suffix("…") if s != null and net.over == "" else "")
	if s == null or not net._gone.is_empty():
		_room = []  # whoever takes the seat next is not the one who won there
	if s == null and net.over == "":
		hud.banner += "\nF8: sound and controls"  # online has no pause panel (_unhandled_input)
	if net.net.me == 0 and s == null and net.over == "":
		hud.banner += "\nLeft/Right: input delay"  # decision 165: the host's pick
	if net.net.me >= 0 and s == null and net.over == "" and OS.has_feature("web"):  # C works after a match too, but a banner there would hide GAME and the winner
		hud.banner += "\nSend friends the code, or press C to copy a link"
	if s == null and net.over == "":
		hud.banner += "\nEsc or Back: leave"  # the lobby said no way out (a second press leaves: _ask_leave)
	if s == null and net.over == "" and net.get("rules") is MatchRules:  # the room's rules in one line, for the guests too
		hud.banner += "\nRules: " + RulesScreen.line(net.get("rules"), tuning.lives)
	if net.net.me >= 0 and s == null and net.over == "" and OS.has_feature("web"):
		if net.net.me == 0 and not _told_code:  # tools/net's two.html (two games in one tab, for testing) opens the second game with it
			_told_code = true
			JavaScriptBridge.eval("if (parent !== window) parent.postMessage('%s', location.origin)" % net.net.code)
	_show_room()


## The room's own screen while no match runs, and when the session has ended (not over the results, which stay).
func _show_room() -> void:
	if net != null and net.session != null and (net.over == "" or results != null):
		if room != null:
			room.queue_free()
			room = null
		return
	if room == null:
		room = RoomScreen.new(_asked == "", _asked)
		room.begin.connect(_confirm)
		room.leave.connect(_back)
		room.copy.connect(_copy_link)
		room.kind.connect(_turn_room)
		room.look.connect(func(k: int) -> void: _look_at(room, k))
		add_child(room)
	room.show_state(looking.state() if looking != null else RoomScreen.of(net, _asked == "", _asked), hud._message if hud._message_left > 0 else "")


## Up or down in a room: what the host's match is for, or the other word of a room that ended.
func _turn_room(way: int) -> void:
	if room.shown.get("kind", -1) < 0:
		room.turn()
	elif way != 0:
		net.rated.turn(way)
		Tempest.Sound.play("move")


## The fights for rating: the page with the stake while an offer is open, and what came of one.
func _tick_rated() -> void:
	var r: Rated = net.rated
	if r.why != "":
		hud.show_message(r.why, 240)
		r.why = ""
	if duel != null and (r.offer.is_empty() or net.over != ""):
		duel.queue_free()
		duel = null
	elif duel == null and not r.offer.is_empty() and net.over == "" and not _screen_open():
		var people: Array = r.on(net.room_cards).filter(func(one: Array) -> bool: return r.mmr.has(one[0]))
		if people.size() != 2:
			return  # the host tells the cards twice a second
		var inks: Array[Color] = [PLAYER_COLOURS[0], PLAYER_COLOURS[1]]
		for i in 2:
			if people[i][1] == "":
				people[i][1] = "P%d" % (i + 1)
		if people[0][0] != net.net.me:
			people.reverse()
			inks.reverse()
		duel = DuelScreen.new(r.offer, people, inks)
		duel.answered.connect(r.answer)
		add_child(duel)
		Sfx.ui("duel_offer")
	if room != null:
		room.visible = duel == null
	if results != null and results.visible and net.session != null and (r.id != "" or not r.result.is_empty()) and results.get_node_or_null("Rating") == null:
		var line := RatingLine.new(r.kind, net.name_of(net.me), net.name_of(1 - net.me), r.stake.me, r.stake.them)
		line.name = "Rating"
		results.add_child(line)
	if results != null and results.get_node_or_null("Rating") != null and (results.get_node("Rating") as RatingLine).done():
		results.tell_won()  # what the rating gave, after its line
	if r.result.is_empty():
		return
	if results != null:
		if results.get_node_or_null("Rating") == null:
			return  # it opens with them
		(results.get_node("Rating") as RatingLine).take(r.result)
	elif net.over != "":
		net.over += "\n" + r.line()
	elif net.session == null:
		hud.show_message(r.line(), 600)
	else:
		return  # the results are about to open
	r.result = {}


## What the friend's key does for the one in `seat`: [its words, whether it still does something]; []: nobody to befriend.
func _bond(seat: int) -> Array:
	if net == null or not net.net.friends or net.net.key == "" or seat == net.net.me or seat < 0:
		return []
	var he: Array = net.net.bonds.get(seat, [""])
	var known: bool = Friends.now != null and net.room_cards.any(func(one: Array) -> bool: return one[0] == seat and Friends.now.knows(one[1]))
	if he[0] == "friends" or known:
		return ["Friends", false]
	return ["Asked", false] if he[0] == "asked" else ["Say yes: friends" if he[0] == "asks" else "Add friend", true]


## The only other one in the room, -1: none, or more of them (each has his page).
func _other() -> int:
	var seats := {}
	for one: Array in net.room_cards if net != null else []:
		if one[0] != net.net.me:
			seats[one[0]] = true
	return seats.keys()[0] if seats.size() == 1 else -1


func _befriend(seat: int) -> void:
	var words: Array = _bond(seat)
	if not words.is_empty() and words[1]:
		Tempest.Sound.play("click")
		net.net.befriend(seat)


## The friends: what the room says of an ask, the hint on the results, the call into a new room and the one from somebody else's.
func _tick_friends() -> void:
	if net != null:
		while not net.net.bonded.is_empty():
			var seat: int = net.net.bonded.pop_front()
			var he: Array = net.net.bonds[seat]
			var who: Array = net.room_cards.filter(func(one: Array) -> bool: return one[0] == seat)
			var name: String = who[0][1] if not who.is_empty() and who[0][1] != "" else "P%d" % (seat + 1)
			if he[0] == "":
				hud.show_message(he[1], 240)
				continue
			if Friends.now != null and he[1] > 0 and not who.is_empty():
				Friends.now.met(he[1], who[0][1], who[0][2])
			hud.show_message({"asked": "%s is asked", "asks": "%s wants to be your friend", "friends": "%s is your friend now"}[he[0]] % name, 300)
			if he[0] != "asked":
				Sfx.ui("join" if he[0] == "asks" else "ready")
		if Friends.inviting > 0 and looking == null and net.net.me == 0 and net.net.code != "" and net.session == null:
			if Friends.now != null:
				Friends.now.invite(Friends.inviting, net.net.code)
			Friends.inviting = 0
		if Friends.now != null and Friends.now.notice != "":
			hud.show_message(Friends.now.notice, 300)
			Friends.now.notice = ""
	if results != null:
		results.aside(_bond(_other()), func() -> void: _befriend(_other()))
	var call_from: Dictionary = Friends.now.call_from if Friends.now != null and net == null and looking == null and menu != null else {}
	if banner != null and (call_from.is_empty() or call_from.code != banner.code):
		banner.queue_free()
		banner = null
	if banner == null and not call_from.is_empty():
		banner = CallBanner.new(call_from)
		banner.go.connect(_take_call)
		add_child(banner)


func _take_call() -> void:
	var code: String = banner.code
	Friends.now.call_from = {}
	Tempest.Sound.play("click")
	_together = false
	_party = 1
	_pick_fighters(_go_online.bind(code), true)


## The first player's account (net/account.gd), on the web only. It outlives this scene, which is made anew after every room.
func _open_account() -> void:
	var rooms: String = _param("rooms")
	if not OS.has_feature("web") or Records.path == "" or not Account.trusts(rooms):
		return
	var account: Account = get_tree().root.get_node_or_null("Account")
	if account == null:
		account = Account.new(rooms if rooms != "" else NetGame.ROOMS)
		account.name = "Account"
		get_tree().root.add_child.call_deferred(account)
		Friends.now = Friends.new(rooms if rooms != "" else NetGame.ROOMS)  # it outlives the scene too
		Friends.now.name = "Friends"
		get_tree().root.add_child.call_deferred(Friends.now)
	account.told.connect(_account_told)
	_account_told()


func _account_told() -> void:
	var account: Account = get_tree().root.get_node_or_null("Account")
	if account != null and account.there:
		ManageScreen.account = account


## Try again, after a room that gave no answer: the same code once more, or another new room.
func _retry() -> void:
	net.leave()
	_go_online(_asked)


func _copy_link() -> void:
	DisplayServer.clipboard_set(str(JavaScriptBridge.eval("location.origin + location.pathname")) + "?join=" + net.net.code + ("&line=%d" % _line_size() if _line_size() > 0 else ""))
	hud.show_message("Link copied: send it to your friend")


func _read_args() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=")
		if kv.size() != 2:
			continue
		match kv[0]:
			"cpu":
				for n in kv[1].split(","):
					cpu_args.append(int(n) - 1)
			"players":
				count = clampi(int(kv[1]), 2, MAX_PLAYERS)
			"lives":
				lives_arg = maxi(int(kv[1]), 1)
			"seed":
				seed_value = int(kv[1])
				_seed_given = true
			"overlay":
				overlay_on = kv[1] == "1"
			"reduced_motion":
				Transition.reduced = kv[1] == "1"
			"stage":
				if kv[1] in StageView.IDS:
					stage_id = kv[1]


func _restart() -> void:
	_solo_setup()
	ambience.show_map(stage_id)  # a rematch on the same map looks again: its air may have come in since (title first)
	if _want > 0:
		count = _want
		_want = 0
	if _decide.is_empty():  # a sudden death is between the tied seats: who joined waits for the match after it
		count = maxi(count, _joining)  # pads that joined mid-fight (_pad_join)
		_joining = 0
		if _line_size() > 0:
			count = mini(count, MatchRules.LINE_MOST)
	if sim != null and count != sim.fighters.size():
		wins.fill(0)  # more or fewer players: a new set
	if _decide.is_empty():  # a decider is the same fight: who has no pad stands idle in it too
		_unplugged.clear()
	if not _seed_given and DisplayServer.get_name() != "headless" and not OS.has_feature("movie"):  # a test or a film (--write-movie) is the same match every run
		seed_value = randi()  # each local match its own dice, the CPU's too (Bot._salt); the F1 overlay shows it, seed=N plays it again
	var lives: int = Training.LIVES if Training.on else (lives_arg if lives_arg > 0 else tuning.lives)
	sim = Sim.new(count, seed_value, lives, tuning, moves, picks.slice(0, count) if _decide.is_empty() or sim == null else ResultsScreen.standing(sim), stage_id,
			0 if Training.on else MatchClock.frames(MatchClock.minutes), _match_rules())
	SoloScreen.started(sim)
	sim.start_left = 0 if Training.on else Sim.START_COUNT  # the countdown: nobody acts before GO (net_game.gd does the same online); training has none
	_reset_view()


## The view's own memory, for a new sim.
func _reset_view() -> void:
	Announcer.clear()
	InputReader._attack.clear()  # fresh fighters: the next read is their first (online, _net_tick knows if it was this one)
	inputs.resize(count)
	_phase.resize(count)
	_phase.fill(0.0)
	_cycle.resize(count)
	_cycle.fill("")
	_skid_from.resize(count)
	_skid_from.fill(-1)
	_air_anim.resize(count)
	_air_anim.fill("")
	_air_from.resize(count)
	_jumps.resize(count)
	_jumps.fill(0)
	_states.resize(count)
	_states.fill(Vector2i(-1, -1))
	_seen = [{}, {}, {}, {}, {}, {}, {}, {}]
	_held_at.clear()
	_won_at = -1
	_unsure = false
	_skip = false
	_entrance = sim.start_left > 0
	if net == null:
		hud.corner = "Training" if Training.on else ""
	if results != null:
		results.queue_free()
		results = null
	effects.clear()
	ko_show.clear()
	ko_show.warm(cast())
	for id in cast() if not sim.lines.is_empty() else PackedStringArray():
		LineRow.art(id)  # the small heads, for the cards
	birds.clear()
	lighting.forget()  # a hit's light of the old fight would come back at its frame
	SwordFire._shown.clear()
	finisher.clear()
	Finisher.ahead(sim)
	run_through.clear()
	gore.clear()
	decisive.clear()
	camera.reset(sim)
	_look()
	hud.sim = sim
	if stage.platforms != sim.rules.platforms or (_alive_now() and not _spread()):  # a replay's or a solo mode's rules, not the ones picked here; or what lives of the map came in since
		_set_stage(stage_id, sim.rules.platforms)
	stage.stage.hazards = sim.rules.hazards  # the drawn platform stands when the real one does
	_show_fighters()
	if _booted:  # a fight, not the one made behind the title at boot
		draw_size.new_fight()
		_warm_up()
	hud.after_win = "Enter or Start: again      Esc or Back: leave" if net != null else "Enter or Start: again      Esc or Back: choose a stage"
	hud.reset()
	_new_match()


## Each player's drawn frames, and his paper doll, follow his fighter. The doll starts as the Gladiator;
## leaving it there is how the Ronin turned into him whenever a reaction had no strip of its own.
func _show_fighters() -> void:
	for i in sim.fighters.size():
		var fighter: String = _who(i)
		_dress_as(i, fighter)
		if _doll_who[i] != fighter:
			var doll := DollPlayer.new(fighter)
			doll.doll.z_index = dolls[i].doll.z_index
			add_child(doll.doll)
			dolls[i].doll.queue_free()
			dolls[i] = doll
			_doll_who[i] = fighter
	if net == null or net.session != null:
		FramePlayer.fit(cast() + _warming)
	_warmed.clear()  # what goes here may be among theirs
	FramePlayer.keep(cast() + _warming)
	effects.moving.keep(cast())
	for id: String in OWN_FX:
		if not id in cast() + _warming:
			for path: String in OWN_FX[id]:
				_ahead.erase(path)  # large, unlike the rest of _ahead
	if net != null:
		net.has = PackedStringArray(Array(net.has).filter(func(id: String) -> bool: return id in cast()))


## Player i is drawn as `fighter` from now on.
func _dress_as(i: int, fighter: String) -> void:
	if frames[i].warrior != fighter or (frames[i].anims.is_empty() and not Packs.missing(fighter)):  # or his pack came in
		var drawn := FramePlayer.new(fighter)
		drawn.slash_untinted = true  # the slash keeps the weapon's colours
		drawn.z_index = frames[i].z_index
		drawn.set_light(Lighting.of(stage_id))
		add_child(drawn)
		frames[i].queue_free()
		frames[i] = drawn
		if props[i] != null:
			props[i].queue_free()
			props[i] = null
	if props[i] == null:  # looked at each match: the Shaolin's hang on who else is in it (null for most, at no cost)
		props[i] = FighterProps.make(frames[i])
		if props[i] != null:
			props[i].set_light(Lighting.of(stage_id))
			add_child(props[i])


## Reads the next of the _warming fighters' files (and the web's Sample copies) for WARM_USEC, at least one. Online the
## lobby waits for it (NetGame.loading): read in one block as the match began, the others heard nothing from this game
## for seconds and dropped it.
func _t__warm_some() -> void:
	if net != null:
		net.progress = Packs.came + _reads
	if _late():
		return  # online `loading` stays set: this player is not ready, so no match starts without his files
	var until: int = Time.get_ticks_usec() + (LOAD_USEC if loader != null or Transition.waits() else WARM_USEC)
	Ahead.waits = false
	while _warm_next() or _read_stage_ahead():  # the lobby waits for the map too
		_reads += int(not Ahead.waits)
		if Ahead.waits or Time.get_ticks_usec() >= until:
			return
	if net != null:
		for id in _warming:
			if not id in net.has:
				net.has.append(id)
		net.loading = false
	_warming.clear()
	_warmed.clear()


## True while a fighter to be read is still downloading (view/packs.gd): his pack goes first, and the shut tempest
## (or the ticker, where there is no tempest: _process) says how far it is. Nothing of him is read, nor called read, until then.
func _late() -> bool:
	var ids: PackedStringArray = Packs.late(_warming) if Packs.on else PackedStringArray()
	Packs.waits = Packs.words(ids)
	if ids.is_empty():
		return false
	ids.reverse()
	for id in ids:  # the first of them last, so he is next; all of them before the map picked, which stands still without its pack
		Packs.want(id)
	return true


## Fighters whose packs came in: their own sounds, and their drawings where one stands empty in the fight.
func _packs_in(ids: PackedStringArray) -> void:
	for id in ids:
		effects.sound.read_own(id)
	if Array(ids).any(func(id: String) -> bool: return OWN_FX.has(id)):  # his sheets of art/fx/move come with him: unknown until now (tools/net/cut_pck.py)
		effects.moving.sheets = Effects.load_sheets(MoveFx.DIR)
	if not ids.is_empty() and sim != null:
		_show_fighters()


func _warm_next() -> bool:
	for fighter in _warming:
		if _warmed.has(fighter):
			continue
		if FramePlayer.warm_next(fighter) or Finisher.warm_next(fighter) or Decisive.warm_next(fighter) or _read_one(_extras(fighter), _ahead) \
				or (OWN_FX.has(fighter) and _read_one(PackedStringArray(OWN_FX[fighter]), _ahead)):
			return true
		if FramePlayer.unpack_next(fighter):
			return true
		if effects.moving.warm_next(fighter):
			return true
		if fighter == "knight" and SwordFire._tex == null:
			SwordFire.warm()
			return SwordFire._tex != null
		_warmed[fighter] = true
	if effects.sound.warm_next(_warming):
		return true
	if _read_one(stage_files(stage_id).slice(StageView.layers(stage_id).size()), _ahead):  # the map's birds and the HUD's bursts: small, kept
		return true  # they were read at the first bird and the first lost stock, in the fight
	if _read_close() or ResultsScreen.warm_next(hud, _warming, count):
		return true
	return _come_alive()


## The map on screen stands still, and what lives of it is here by now.
func _alive_now() -> bool:
	return _still and not Packs.coming("map/" + stage_id)


## True where a map is shown before its big sheets are read: a splash or a lobby comes next, or an online match, which must not stop.
func _spread() -> bool:
	return _trickle or (net != null and net.session != null)


## What lives of the map is here: read, one picture a call, under the splash, the loading screen, the shut tempest or online the count,
## then shown. False: nothing to do.
func _t__come_alive() -> bool:
	var under: bool = versus != null or loader != null or (sim.start_left > 0 and (not _warming.is_empty() and _top_screen() == "fight" if net == null else net.session != null))
	if not under or not _alive_now():
		return false
	if not _read_one(stage_files(stage_id, stage.platforms) + StageView.living_files(stage_id, stage.platforms), _stage_ahead):
		_still = false
		stage.show_stage(stage_id, stage.platforms, false, versus == null and loader == null and not Transition.covering())  # seen: softly
		stage.stage.hazards = sim.rules.hazards  # the light stays as it is: same map, same mood; set anew, its haze and foreground shade were off for a picture
		_look()  # the new layers take the camera's view
		stage.at_frame(sim.frame)  # show_stage left them at frame 0: every drift and pulse jumped for a picture
		_stage_ahead.clear()  # the map holds them now
	return true


## A fighter's pictures that are no strips, each read at its first use till now: his stripes, his glass drawing,
## his head and his stock sign on the HUD.
static func _extras(id: String) -> PackedStringArray:
	return PackedStringArray([FramePlayer.PATH % [id, "stripes.png"], KoShow.GLASS % id, Hud.BUST % id, Hud.STOCK % id])


## Every picture a match on stage `id` shows that is not a fighter's: its layers, its birds, the HUD's three effects.
static func stage_files(id: String, thin := true) -> PackedStringArray:
	var out := PackedStringArray()
	for l: Dictionary in StageView.layers(id, StageView.TRIAL_LOOKS, thin):
		out.append(StageView.DIR % id + String(l.file))
	if Birds.KINDS.has(id):
		for sheet: String in ["fly", "hit"]:
			out.append(BirdView.DIR % [Birds.KINDS[id][0], sheet])
	for fx: String in ["ember", "glint", "burst"]:
		out.append(Hud.FX % fx + ".png")
	return out


## Reads the map's picture for the results; false: it is here, or its pack is not.
func _t__read_close() -> bool:
	if Packs.coming("map/" + stage_id):
		return false
	var file: String = ResultsScreen.close_up(stage_id, not stage.platforms)
	if not _close.has(file):
		_close.clear()
	return _read_one(PackedStringArray([file]), _close)


## Reads the first of `paths` not in `held` yet and keeps it there (null: no such file), so the load() at its first
## use finds it read; false when none is left.
static func _read_one(paths: PackedStringArray, held: Dictionary) -> bool:
	for path in paths:
		if not held.has(path):
			if Ahead.come(path):
				held[path] = load(path) if ResourceLoader.exists(path) else null
				Transition.read(held[path])
			return true
	return false


## Online, in the lobby and after a match once its results are open (or a screen keeps them from it): one picture a drawn frame of the stage the host has told, so the
## start does not read them in one block (a first match stood still for seconds there). One stage is held ahead,
## never two: with the one on screen that is no more than the start itself held for a moment.
func _read_stage_ahead() -> bool:
	var told: String = net.room_stage if net != null else ""
	var still: bool = told != "" and Packs.coming("map/" + told)
	var thin: bool = net == null or net.room_platforms
	var all: String = told + (" still" if still else "") + ("" if thin else " bare")
	if all != _stage_told:
		_stage_told = all
		if still:
			Packs.hurry("map/" + told)
		_stage_ahead.clear()
		_stage_files = stage_files(told, thin) if told != "" else PackedStringArray()
		if told != "":
			_stage_files.append_array(StageView.living_files(told, thin))
	var more: bool = net != null and (net.session == null or (net.session.decided() and (results != null or _screen_open()))) and _read_one(_stage_files, _stage_ahead)
	if net != null and net.session == null and _warming.is_empty():
		net.loading = more  # who comes in is not ready before the map told is read; who was ready once stays so, and a host's pick at the fire starts at once: the rest is read in the count (_come_alive)
	return more


## Decision EN6: before GO, what the fight will first use is made ready: what _warm_some has not read yet of its
## fighters (never online: the lobby saw to it, and a block there looks like a dropped player), the sound voices, and
## the shield bubble's shader, drawn on the HUD's layer as a dot in the world would be out of the camera's view.
func _warm_up() -> void:
	if net == null:
		_warming = PackedStringArray([WARRIOR]) if sim.fighter_names.is_empty() else cast()
		if not _trickle:  # else in one block here the picture and the music stood still for seconds on the stage select
			_warm_all()
	effects.sound.warm()
	var bubble := ShaderMaterial.new()
	bubble.shader = BUBBLE
	bubble.set_shader_parameter("px", 1.0)  # a bubble 1 art px across draws nothing
	Transition.prime(hud, bubble)
	if sim.fighters.any(func(f: Fighter) -> bool: return f._t.aura_from > 0):
		Transition.prime(hud, Aura.warm())
	if cast().has("celtic_champion"):
		Wisps.warm()
	if cast().has("medjay"):
		SunLight.warm()
		Transition.prime(hud, Aura.warm())


## What is left of the _warming fighters' art, in one block.
func _warm_all() -> void:
	if _late():
		return  # _warm_some goes on once he is here; the fight waits (_physics_process)
	Ahead.beside = false  # all of it now, none by the thread
	while _warm_next():
		pass
	_warming.clear()
	_warmed.clear()


func _who(i: int) -> String:
	return sim.who(i) if not sim.fighter_names.is_empty() else WARRIOR


## Everybody whose art this match needs: who fights now first, in a line-up match then the rest of each line in turn. All of it is
## read before the start, so that nobody's coming in waits for a file; of the drawings themselves only the last ones stay unpacked (Drawings.ALL).
func cast() -> PackedStringArray:
	if sim.lines.is_empty():
		return sim.fighter_names.duplicate()  # whoever clears his list must not clear the match's
	var out := PackedStringArray()
	for k in sim.rules.line_size:
		for line in sim.lines:
			if not line[k] in out:
				out.append(line[k])
	return out


func _set_errors(a: PackedStringArray, b: PackedStringArray) -> void:
	hud.errors = a + b


## F5: both data files again, then a restart. A file with errors keeps the old data, and its errors stay on
## screen until the next F5 (Tuning.load_file() changes nothing on an error).
func _reload() -> void:
	tuning.load_file()
	Sim._read.clear()
	var fresh := Moves.from_file()
	if fresh.errors.is_empty():
		moves = fresh
	_set_errors(tuning.errors, fresh.errors)
	panel.refresh()
	_restart()


## Fighters 2 to 8 without a gamepad, and any named by cpu= (MVP §9). With the CPU OFF the keyboards' seats are people,
## but a seat with no device at all stays a CPU that stands still: no one could pick for it, so the select never ended.
func _is_cpu(i: int) -> bool:
	if Replays.watching(sim):
		return Replays.was_cpu(i)
	var no_pad: bool = not InputReader.has_pad(i) and not i in _unplugged and not i in human_seats
	if cpu_mode == Bot.Mode.OFF:
		return i >= Bindings.KEYBOARDS and no_pad
	return i in cpu_args or (i >= 1 and no_pad)


## A gamepad's first button press seats it; a seat past the fighters on screen adds fighters (a restart, then true).
## Mid-fight (or paused) the fight goes on: the seat joins the next match (attack audit #3), and its press is used up.
func _pad_join(device: int) -> bool:
	var s: int = InputReader.join(device)
	if s < 0:
		return false
	_unplugged.erase(s)
	hud.show_message("Gamepad joined: P%d" % (s + 1))
	if s >= count and net == null and solo == "":
		if (not _counted) if sim.winner() != -1 else (pause != null or _held or versus != null or loader != null or not _screen_open()):  # won, but its results are still to come
			_joining = maxi(_joining, s + 1)
			hud.show_message("Gamepad joined: P%d joins the next match" % (s + 1))
			return true
		count = s + 1
		paused = false  # the new fight runs, as Enter's rematch does (after a win this Start is the rematch)
		_restart()
		return true
	return false


func _on_pad(device: int, connected: bool) -> void:
	if not connected:
		var s: int = InputReader.leave(device)
		if s >= 0:
			hud.show_message("P%d's gamepad unplugged: plug it in and press a button" % ((net.me if net != null and net.session != null and _party > 1 else 0) + s + 1), 300)
			if net == null and s < count and (sim.winner() == -1 or _ties()):  # as on Ultimate: the fight pauses (audit #34)
				if solo == "" and not s in _unplugged:  # alone, every pad is his: the seat's fighter is the CPU's
					_unplugged.append(s)
				_close_versus()
				_try_pause(s)


## The hint's gamepad line: who holds which pad, or how to join.
func _pad_hint() -> String:
	var who := PackedStringArray()
	for i in MAX_PLAYERS:
		if InputReader.has_pad(i):
			who.append("P%d %s" % [i + 1, Input.get_joy_name(InputReader.seats[i])])
	if not who.is_empty():
		return "Gamepads: " + ",  ".join(who) + "   (another joins with any button; Start skips to the results after a win)"
	return "Gamepad: " + ("click the game, then " if OS.has_feature("web") else "") + "press any button on it to join"


func _t__physics_process(_delta: float) -> void:
	Input.flush_buffered_events()  # Godot's web loop reads the pad after emptying its buffer: without this every press waits a page frame
	InputReader.wake()
	for by: int in [PausePanel.KEYBOARD] + range(InputReader.seats.size()):  # Pause on an input of the player's own; Start and Esc are _unhandled_input's
		var held: bool = InputReader.pausing(by)
		if held and not _pausing.get(by, false):
			_try_pause(by)
		_pausing[by] = held
	_leave_asked = maxi(_leave_asked - 1, 0)
	_tick_friends()
	if looking != null:
		looking.tick()
	if net != null:
		_net_tick()
	elif not paused and not _screen_open() and not (looking != null and not looking.meanwhile):
		if Packs.on and title == null and not Packs.late(cast()).is_empty():  # the one made behind the title is not seen
			_warming = cast()  # a fight begun before its fighters are down: it stands until they are (_late)
		elif not (sim.start_left > 0 and (Transition.covering() or holds_start and _top != "fight")):  # the count waits until the cloud has cleared; never online
			_advance()
	elif effects.calm():  # paused or a screen: the shake would freeze on (attack audit #61)
		_look()
	# a tap counts for one tick, the next, whether the sim stepped on it or not; but online a tick the session skipped
	# (it waits for a slower player) took no input at all, so the tap waits for the next that does, TAP_KEEP ticks at most
	if not (net != null and net.session != null and _stalled > 0 and _stalled <= TAP_KEEP):
		InputReader.taps.clear()
	lighting.wave = finisher.wave(sim)
	StageView.wave = lighting.wave
	stage.at_frame(sim.frame)
	for i in MAX_PLAYERS:
		_place(i)
	SwordFire.light(frames, sim)
	lighting.follow(frames, sim)
	ko_show.place(sim)
	finisher.place(sim, frames)
	decisive.place(sim)
	var labels := PackedStringArray()
	var tags := PackedStringArray()
	var bots: Array[bool] = []
	for i in count:
		bots.append(net.is_bot(i) if net != null else _is_cpu(i))
	var cpus := 0
	for i in count:
		cpus += 1 if bots[i] else 0
		var cpu: String = "CPU %d" % cpus if bots.count(true) > 1 else "CPU"  # two CPUs: numbered in seat order (123, QA style #10)
		tags.append(cpu if bots[i] else (net.name_of(i) if net != null else (Replays.play.names[i] if Replays.watching(sim) else PlayerNames.shown(i))))
		var who: String = FighterSelect.shown(sim.who(i)).to_upper() if i < sim.fighter_names.size() else ""
		labels.append("%s  %s" % [who, tags[i]])  # as on Ultimate: the fighter, then who plays him
	hud.labels = labels
	hud.tags = tags
	hud.bots = bots
	hud.hint = (paused or _ticks < HINT_FRAMES) and pause == null and menu == null and results == null  # the results' hint bar is at the top
	hud.online = net != null
	hud.pad_hint = _pad_hint()
	_duel_log()
	hud.debug = overlay_on
	hud.overlay = _overlay_text() if overlay_on else PackedStringArray()
	hud.tick()
	_show_results()
	Music.follow(_music_screen(), sim, sim.frame if net == null or net.session == null else net.session.confirmed(), stage_id,
			paused or pause != null or (_held and net == null))  # online the fight runs on behind F8's screen: not muffled
	queue_redraw()
	over.queue_redraw()


## The results RESULTS_AT frames after the last KO, after the GAME beat (decision 46), or once a confirm skipped it;
## online only once the win is decided (no guess: docs/net/DESIGN.md §3); gone if the win is taken back or a new
## fight starts. The HUD's GAME beat waits for the same decided win.
func _t__show_results() -> void:
	var won: bool = sim.winner() != -1 and _won_at >= 0 and (net == null or net.session == null or net.session.decided())
	hud.results = results != null
	hud.game_age = (0 if decisive.plays() else maxi(sim.frame - _won_at - finisher.wait(_won_at), 0)) if won else -1
	var aside: bool = (chooser != null and (net != null or solo != "")) or (picker != null and net != null) or duel != null  # the fighter or stage select over the results, which wait behind it
	var decider: bool = won and _ties()
	if decider:
		hud.banner = "SUDDEN DEATH"  # in the GAME beat's place: the HUD shows no beat under a banner
		if _first.is_empty():  # at once: online the decider may start here before this screen's beat is over
			Moments.play("sudden")
			_first = {"mode": sim.rules.mode, "rows": ResultsScreen.placings(sim, sim.start_lives), "frames": _fight_frames(),
					"score": sim.score.duplicate() if sim.rules.mode == MatchRules.Mode.TIME else null}
	if won and net != null and not _counted and not decider and sim.frame - _won_at >= (RESULTS_AT if sim.winner() == -2 else SKIP_FROM):
		_told = _tell_match()  # not with the results: under F8's screen they never open, and the host's rematch may come before them
	var left: int = (Decisive.LONG if decisive.plays() else RESULTS_AT + finisher.wait(_won_at)) - (sim.frame - _won_at)
	if not won:
		_drop_made()
	elif results == null and not decider and not _skip and left > 0 and left <= READY_FOR and not _screen_open():
		_ready_results(left)
	if won and results == null and (left <= 0 or _skip):
		if decider and (net != null or not _screen_open()):  # online the match runs on under F8's screen, and the others wait
			_start_decider()
		elif not decider and not _screen_open():
			_open_results()
	elif (not won or (_screen_open() and not aside)) and results != null:  # a new fight, a taken-back win, or the stage select over it
		results.queue_free()
		results = null
	if results != null:
		results.visible = not aside
		results.tell(hud.message(), hud.corner if net != null else "")


## True when the match that just ended is a tie that a sudden death settles: the rule is on, it is no training and
## no solo mode, and fewer than DECIDERS were played for it. Online only while the same people can fight it, and not
## for ever: whoever is in charge may have seen somebody go or come that this game has not, and then none starts.
func _ties() -> bool:
	return sim.winner() == -2 and sim.rules.sudden_death and not Training.on and solo == "" and _deciders < DECIDERS \
			and not sim.tied().is_empty() and (net == null or (not _counted and _same_room() and sim.frame - _won_at < RESULTS_AT + DECIDER_WAIT))


## Online: nobody has dropped out of this match and nobody new is in the reopened room, so the next start has the same
## seats (NetGame._again, _start).
func _same_room() -> bool:
	return net._gone.is_empty() and net._frozen.is_empty() and net.net.joining().is_empty() \
			and Array(net.net.peers()).all(func(seat: int) -> bool: return seat in net._seats)


## The sudden death after a tie: the same stage and fighters, between the tied seats only (MatchRules.sudden, seats).
## Online whoever is in charge (the host, unless he left) starts it as a rematch; the others wait for his message.
func _start_decider() -> void:
	if net != null:
		if net._in_charge() == net.net.me:  # _ties() has seen that nothing holds it up
			var r: MatchRules = net.get("rules")
			r.sudden = true
			r.seats = sim.tied()
			net.confirm()
		return
	_decide = sim.tied()
	paused = false
	_restart()
	_decide = PackedInt32Array()


## The fight's length in frames, without the countdown.
func _fight_frames() -> int:
	return maxi(_won_at - (0 if Training.on else Sim.START_COUNT - Sim.GO_FRAMES), 0)


## The places the results show: this match's; after a decider the first match's, with the decider's winner first.
func _places() -> Array:
	if not sim.rules.sudden or _first.is_empty():
		return ResultsScreen.placings(sim, sim.start_lives)
	var rows: Array = _first.rows.duplicate(true)
	var w: int = sim.winner()
	if w < 0:
		return rows  # a draw again: as the first match left them
	var teams: PackedInt32Array = sim.rules.teams
	var ahead := func(row: Array) -> bool: return row[1] == w or (w < teams.size() and teams[row[1]] == teams[w])
	rows = rows.filter(ahead) + rows.filter(func(row: Array) -> bool: return not ahead.call(row))  # the others keep their order
	for k in rows.size():
		rows[k][0] = k + 1
	return rows


## The ended match: the set's score counted once and `match_over` sent. Returns what the results show of it.
func _t__tell_match() -> Dictionary:
	var w: int = sim.winner()
	var teams: bool = not sim.rules.teams.is_empty()
	var rows: Array = _places()
	var frames: int = int(_first.frames) if sim.rules.sudden and not _first.is_empty() else _fight_frames()
	var in_set: bool = sim.rules.first_to > 1 and not Training.on and solo == ""
	if not _counted and in_set and w >= 0:
		wins[sim.rules.teams[w] if teams and w < sim.rules.teams.size() else w] += 1
	_counted = true
	for row: Array in rows:  # "Loser picks": the lowest-placed person
		if not hud.bots[row[1]]:
			_loser = row[1]
	ResultsScreen.next_label = "Rematch"
	ResultsScreen.notes = PackedStringArray()
	ResultsScreen.more = []
	var header := ""
	if in_set:
		var sides: int = 2 if teams else count
		header = "Set " + " - ".join(PackedStringArray(Array(wins.slice(0, sides)).map(func(n: int) -> String: return str(n))))
		if _set_won():
			var best: int = Array(wins).find(sim.rules.first_to)
			header = "%s wins the set" % ("Team %s" % "AB"[best] if teams else ResultsScreen.fighter_name(ResultsScreen.standing(sim), hud.tags, best, hud.bots))
		else:
			ResultsScreen.next_label = "Next match"
	var seats: Array = []
	var lives: int = 0 if sim.rules.mode == MatchRules.Mode.TIME else sim.start_lives
	for i in count:
		var place: int = rows.filter(func(row: Array) -> bool: return row[1] == i)[0][0]
		seats.append({"seat": i, "fighter": _who(i), "name": hud.tags[i], "cpu": hud.bots[i], "place": place, "kos": stats.kos[i],
			"falls": stats.falls[i], "sds": stats.sds[i], "dealt": MatchStats.percent(stats.dealt[i]), "taken": MatchStats.percent(stats.taken[i]), "did": stats.did[i],
			"row": stats.best_row(i), "deeds": stats.deeds(i, count, lives), "moves": MatchStats.by_name(stats.struck[i], sim.fighters[i]._moves), "fatal": MatchStats.by_name(stats.fatal[i], sim.fighters[i]._moves),
			"won": w >= 0 and (i == w or (teams and sim.rules.teams[i] == sim.rules.teams[w]))})
	match_over.emit({"winner": w, "frames": frames, "stage": stage_id, "mode": int(_first.get("mode", sim.rules.mode)) if sim.rules.sudden else sim.rules.mode, "teams": teams,
		"decisive": decisive.plays(), "finish": finisher.wait(_won_at) > 0, "solo": "training" if Training.on else solo, "seats": seats})
	return {"stats": stats, "frames": frames, "header": header, "rows": rows, "score": _first.get("score"), "stage": stage_id}


## The next part of what the results need, `left` frames before they open: the map's picture, the match told, the screen made.
## Solo and a replay hang on the moment the match is told: theirs is made as it opens.
func _t__ready_results(left: int) -> void:
	if _read_close() or solo != "" or Ladder.on or Training.on or Replays.play_sim != null:
		return
	if _told.is_empty():
		_told = _tell_match()
	elif _made == null and left <= 3:  # its first sound starts with it
		_made = _make_results(_told)


func _drop_made() -> void:
	if _made != null:
		_made.free()
		_made = null


## The results (view/results_screen.gd) over the ended match, with its numbers.
func _t__open_results() -> void:
	Transition.bloody = decisive.plays()
	decisive.clear()
	var told: Dictionary = _told if not _told.is_empty() else _tell_match()
	_told = {}
	if Ladder.on and not Packs.coming(TowerScreen.PACK) and not Ladder.climbs() and splash and _param("norender") == "" and not told.has("tower"):
		told["tower"] = true
		_told = told  # kept for the results
		_open_tower_end()
		return
	results = _made if _made != null else _make_results(told)
	_made = null
	add_child(results)
	_solo_results()


func _t__make_results(told: Dictionary) -> ResultsScreen:
	if net != null and (net.rated.id != "" or not net.rated.result.is_empty()):
		told["rated"] = true
	var colours: Array[Color] = []  # with teams the team's, as on the HUD
	colours.assign(range(count).map(hud.seat_colour))
	if net != null and net.rated.offered(net.rules, net.people(Array(net.net.peers()))):
		ResultsScreen.more.push_front(["Ranked", net.rated.ask.bind("ranked")])  # its plain Rematch is a friendly one
	if looking != null and net != null:
		ResultsScreen.more = looking.choices()  # alone: the row has no room for more
	told["cards"] = range(count).map(func(i: int) -> Array: return [_card_of(i), net.name_of(i) if net != null else PlayerNames.shown(i)])
	var made := ResultsScreen.new(sim, colours, sim.start_lives, net != null, hud.tags, hud.bots, [hud.kos, hud.sds], told)
	ResultsScreen.more = []  # read; a static must not hold somebody's Callable until the game quits
	for i: int in made.men:
		made.men[i].set_alt(alt_swap(i))  # everybody in the colours he fought in
	if made._figure != null:
		made._figure.set_blood(finisher.stained(sim.winner()))
	made.menu.connect(_open_menu)
	made.again.connect(_confirm)
	if net != null:
		made.fighters.connect(_change_online)
		made.maps.connect(_map_online)
		if looking != null:
			made._buttons[2].hide()  # Change fighter: with the next opponent
	elif solo != "":  # his seat only: the mode picks the foes
		made.fighters.connect(_pick_fighters.bind(func() -> void:
			SoloScreen.change(picks[0])
			_solo(), true, _close_menu))
	else:
		made.fighters.connect(_pick_fighters.bind(_pick_stage, false, _pick_stage.bind(false, true)))  # its back, the stage select: the set goes on
	made.back.connect(func() -> void:
		if net != null:
			_leave()
		else:
			_back())
	return made


## Conquest's tower after a lost fight, in place of the results: on with this floor, or leave; and after a cleared run, before the results.
func _open_tower_end() -> void:
	var seats: Array[Dictionary] = []
	for i in count:
		seats.append({"fighter": _who(i), "colour": PLAYER_COLOURS[i], "alt": alt_swap(i), "words": PlayerNames.shown(i), "card": _card_of(i)})
	versus = TowerScreen.new(stage_id, seats, Ladder.index - int(Ladder.cleared), TowerScreen.Kind.WON if Ladder.cleared else TowerScreen.Kind.LOST)
	versus.back.connect(_solo_back)
	versus.done.connect(func() -> void:
		_close_versus()
		if Ladder.cleared:
			_open_results()
		else:
			_next_match())
	add_child(versus)
	hud.muted = true


## Online, the results' Change fighter: the fighter select for this player's own seat, then the results again. The line on
## it counts down once somebody has asked for the rematch (NetGame.CHOOSE_MS).
func _change_online() -> void:
	_pick_fighters(_take_pick, true, _close_menu)
	_count_on(chooser)


## Online, the results' Change map, for whoever is in charge: the stage select, then the rematch is asked for with that
## map, everything else as it was. Back: the results again.
func _map_online() -> void:
	if not net.in_charge():
		return
	_close_menu()
	var many: int = net.people(Array(net.net.peers()))
	var maps := PackedStringArray(Array(StageView.IDS).filter(func(id: String) -> bool: return Stage.holds(id, many)))
	StageSelect.random_pick = ""  # the map just played is marked, though Random drew it
	picker = StageSelect.new(net.stage_id, 3, 0, false, maps)
	picker.online = true  # the room's stocks and time stay
	picker.platforms = net.next_platforms()
	picker.chosen.connect(func(id: String) -> void:
		net.set_next_map(id, picker.platforms)
		_close_menu()
		net.choose(false)
		net.confirm())
	picker.back.connect(_close_menu)
	add_child(picker)
	_cards_here()
	_count_on(picker)


## The line on a select over the online results: how long the others wait (_net_tick writes it).
func _count_on(select: CanvasLayer) -> void:
	_hurry = ResultsScreen._quiet("", Tempest.GOLD)
	_hurry.position = Vector2(480, 250) if select == chooser else Vector2(68, 424)  # the stage select: under its big picture, off the tiles
	_hurry.size = Vector2(440, 24)
	select.add_child(_hurry)


## True once someone has the wins the rules' "First to" asks for.
func _set_won() -> bool:
	return sim.rules.first_to in wins


## After a local win, Enter, Start or the results' first button: the next match. The
## stage by the rules' stage choice: Players pick keeps this one, as before; the others pick anew.
func _next_match() -> void:
	paused = false
	if Ladder.climbs() or (Ladder.on and Ladder.cleared):
		_solo()  # the tower first, from its foot again once it is cleared
	elif rules.stage_pick == MatchRules.StagePick.PLAYERS or Training.on or solo != "":
		_restart()
	else:
		_pick_stage()


## One sim step: inputs (the CPU's from Bot.think), the step, its events to the effects, the cycles' phases.
## Training (view/training.gd) may hold the step back (its speed and frame step) and hears it; a watched replay
## (view/replays.gd) feeds its recorded inputs in place of the readers and the bots, at its own speed; every other
## offline fight's inputs are recorded for "Save replay".
func _t__advance() -> void:
	if is_instance_valid(Replays.screen):  # the replay list is open over the fight
		return
	if Replays.play_sim != null and sim != Replays.play_sim:  # Again or a restart during a replay: it plays from its start
		Replays.watch(self, Replays.play)
	Training.show(self)
	if not Training.runs():
		return
	for _n in Replays.steps():
		var ended: bool = sim.winner() != -1
		if Replays.watching(sim):
			Replays.feed(inputs)
		else:
			for i in count:
				if ended or i in _unplugged:
					inputs[i] = InputFrame.NEUTRAL  # the fight has stopped (MVP §5 step 1), or his pad is out (audit #34)
				elif _is_cpu(i):
					inputs[i] = Bot.think(sim, i, cpu_mode, FighterSelect.levels[i])
				else:
					var frozen: bool = sim.fighters[i].hitlag > 0
					var in_aerial: bool = sim.fighters[i].state == Fighter.State.AIR_ATTACK
					inputs[i] = InputReader.read(i, frozen, in_aerial) if solo == "" else InputReader.read_online(frozen, in_aerial)  # alone he plays with whatever he holds
		Training.hold_damage(sim)  # the dummy's damage, if one is picked: offline only, as this is
		Replays.record(self, inputs)
		sim.step(inputs)
		_after_step()
		Training.heard(sim, hud.bots, inputs[0])


## After a new frame: the key hint's clock, the win's frame, the step's events to the effects, the camera, the cycles' phases.
func _t__after_step() -> void:
	_ticks += 1  # fight frames only: the menu and the stage select cover the hint
	if sim.winner() == -1:
		_won_at = -1  # online, a guessed win can be taken back (docs/net/DESIGN.md §3)
		_skip = false
	elif _won_at < 0:
		_won_at = sim.frame
	# online, every frame the tick stepped, a rollback's re-steps too (net/rollback.gd take_events)
	var events: Array[Dictionary] = sim.events if net == null or net.session == null else net.session.take_events()
	var sure: Array[Dictionary] = events
	if net != null and net.session != null:  # it rolls from a blow's own numbers: the true ones, the same on every screen
		sure = net.session.take_blows()
		sure.append_array(events.filter(func(e: Dictionary) -> bool: return e.type == "ko"))
	finisher.step(sure, sim, FightCamera.OFFLINE if net == null or net.session == null else net.session.confirmed(), _state_of, _dress)
	_unsure = net != null and net.session != null and sim.rules.mode == MatchRules.Mode.STAMINA and sim.winner() != -1 and not net.session.decided()
	decisive.step(events, sim)
	KoShow.tag(events, sim)
	effects.stage = sim.stage
	effects.sim = sim
	effects.ground = stage_id  # what its floor raises
	var whose := ResultsScreen.standing(sim)
	for e in events:
		if e.type == "ko" and e.has("who"):
			whose[e.player] = e.who  # the step of a fall still belongs to him who fell
	effects.names = whose  # whose sounds: the Gladiator's bronze, the Ronin's steel
	for i in count:
		if frames[i].warrior != _who(i):  # not by an event: online a fall can be taken back
			_dress_as(i, _who(i))
			_unpack = _who(i)
	if _unpack != "" and not FramePlayer.unpack_next(_unpack):  # his first drawings, a few a picture while he is out of view
		_unpack = ""
	effects.over = sim.frame - _won_at if _won_at >= 0 else 0
	effects.finish_hold = sim.finish_hold  # the finishing blow's freeze (decision 26)
	camera.confirmed = FightCamera.OFFLINE if net == null or net.session == null else net.session.confirmed()
	effects.finishing = FightCamera.finishing(sim, camera.confirmed)  # its spark at half under the close-up
	effects.moving.rain = sim.rain_balls
	effects.moving.trail = finisher.trail.bind(sim)
	var shake: Vector2 = effects.step(events, sim.fighters, sim.frame) * VIEW_SCALE
	run_through.step(sim)
	gore.bleed(events, sim, frames, finisher.has)
	effects.sound.moves(events, sim.fighters, sim.frame, effects.view)  # the air jump, bounces, the ledge, rolls and dodges (view/sfx.gd)
	effects.feedback.heard(events, sim, camera.confirmed)  # the tech, wall jumps, steam, the sky twinkle, the gasp (view/feedback.gd)
	effects.status.heard(events, sim)  # armour, dodges, charges, techs (view/status_cues.gd)
	ko_show.heard(events, sim, _dress)
	effects.moments.quiet = hud.muted or Training.on
	effects.moments.heard(events, sim, stage_id, camera.confirmed)
	ambience.step(events, hud.muted or decisive.plays())  # no wind under Decisive Victory
	for e in birds.step(sim, events):
		if BirdView.on:
			effects._play("footstool", -8.0, int(e.player), e.at, 1.5)  # shortcut: the footstool's puff stands in until there is a feather sound
	hud.heard(events)  # the KO glint (decision 34)
	lighting.heard(events, sim.frame)
	_solo_heard(events)
	var dark: Array = effects.dark()
	stage.darken(dark[0] if not dark.is_empty() else null, dark[1] * VIEW_SCALE if not dark.is_empty() else Vector2.ZERO, dark[2] if not dark.is_empty() else 0.0)
	_heard(events)
	Rumble.heard(events, _pads_of)
	stage.feel(sim)
	camera.follow(sim)  # once a frame from this screen's sim, so online a rollback's correction is eased too
	decisive.frame(camera, sim)
	_look(shake)
	for i in count:
		_advance_phase(i)


## The light's setting changed in the middle of a fight: every fighter's light anew.
func _relight() -> void:
	lighting.show_stage(stage_id, stage.stage)
	for i in frames.size():
		frames[i].set_light(Lighting.of(stage_id))
		if i < count:
			frames[i].set_alt(alt_swap(i))  # a paused fight draws him no new picture
		if props[i] != null:
			props[i].set_light(Lighting.of(stage_id))


## Gives a drawing of fighter i the map's light and the colours that fighter wears.
func _dress(i: int, drawn: FramePlayer) -> void:
	drawn.set_light(Lighting.of(stage_id))
	var swap: Dictionary = alt_swap(i, drawn.warrior)  # a KO show can still have the one before him
	drawn.set_alt(swap)
	drawn.modulate = Color.WHITE if not swap.is_empty() else alt_tint(i)


## The saved state frame k started from; online one of the last few, [] for an older one.
func _state_of(k: int) -> PackedInt64Array:
	if k == sim.frame:
		return sim.save_state()
	return net.session._states[k % Rollback.RING] if net != null and net.session != null and k > sim.frame - Rollback.RING else PackedInt64Array()


## The gamepads in the hands of whoever plays fighter i himself, for the rumble (view/rumble.gd): his seat's pad;
## online every seated pad, for this player's own fighter only. None for a CPU.
func _pads_of(i: int) -> Array:
	if net != null:
		if net.session != null and _party > 1:
			var s: int = i - net.session.local
			return [InputReader.seats[s]] if s >= 0 and s < _party and InputReader.has_pad(s) and Bindings.rumble(s) else []
		var mine: bool = net.session != null and i == net.session.local and Bindings.rumble(0)  # his name's own switch, or everybody's
		return InputReader.seats.filter(func(device: int) -> bool: return device >= 0) if mine else []
	if solo != "" and i == 0:
		return InputReader.seats.filter(func(device: int) -> bool: return device >= 0) if Bindings.rumble(0) else []
	return [InputReader.seats[i]] if i < InputReader.seats.size() and InputReader.has_pad(i) and not _is_cpu(i) and Bindings.rumble(i) else []


## Shows the camera's view: this node (the world) moves and zooms, the stage's layers by their parallax; the HUD's
## arrows and the KO bursts take its edges. `shake` is the screen shake in view px. Not rounded, and the project does
## not snap 2D to whole px: either would make the layers judder a px against the zoomed world as the view pans.
func _t__look(shake := Vector2.ZERO) -> void:
	var t: Transform2D = camera.transform()
	var lean: float = finisher.tilt(sim)
	var fill: float = 1.0 + absf(lean) * 1.9  # the leaning picture still covers the screen's corners
	var mid := FightCamera.VIEW / 2.0
	shake += finisher.jerk(sim) * t.get_scale()
	scale = t.get_scale() / VIEW_SCALE * fill
	rotation = lean
	position = mid + ((t.origin - mid) * fill).rotated(lean) + shake
	stage.look(Rect2(camera.view.position * VIEW_SCALE, camera.view.size * VIEW_SCALE))
	stage.modulate = Color.WHITE.lerp(Tempest.INK, camera.dim)  # the finish's dim (decision 26)
	birds.modulate = stage.modulate
	lighting.modulate = stage.modulate  # its shafts and pool of light go dark with the map
	hud.world = Transform2D(t.x, t.y, t.origin + shake)  # the tags shake with the world (attack audit #62)
	hud.shake = shake  # the arrows leave the shake out
	effects.view = camera.view


## The walk and run rule of MVP §8.6: the phase moves by the ground covered over the cycle's planted speed P,
## so the planted foot does not slide. It holds while the fighter does not move forward.
func _advance_phase(i: int) -> void:
	var f: Fighter = sim.fighters[i]
	var c := ""
	if f.state == S.WALK:
		c = _walk_name(i, f)
	elif f.state == S.RUN or (f.state == S.DASH and not _has(i, "dash")):
		c = "run"
	var old: String = _cycle[i]
	if c != old:
		_skid_from[i] = int(_phase[i]) % _cycle_frames(i, old) if old == "run" else -1
		if c.begins_with("walk") and old.begins_with("walk"):
			_phase[i] = _phase[i] / _cycle_frames(i, old) * _cycle_frames(i, c)
		else:
			var from: int = CYCLE_FROM.get(_who(i), {}).get(c, {}).get(_states[i].x, 0) if _drawn(i, c) else 0
			_phase[i] = float(from % _cycle_frames(i, c))  # a new cycle, in step with the feet before it
		_cycle[i] = c
	if c != "" and f.vx * f.facing > 0 and _ground(i, c) > 0.0:
		var was: float = _phase[i]
		_phase[i] = FramePlayer.walk_on(frames[i].anims[c].ground if _drawn(i, c) else _ground(i, c), _phase[i], absf(f.vx) * VIEW_SCALE / Fighter.SUB)
		if c == "run":
			var half: float = _cycle_frames(i, c) / 2.0
			var before: float = 1.0 - PLANTS.get(_who(i), 0.3)
			if floorf(was / half + before) != floorf(_phase[i] / half + before):
				effects.foot_down(i, f)


## The frame his trail is on when the second blow of a smash is held back: the first blow's fades out as if he went on, then
## there is none (-2) until the second falls. -1: the drawing's own frame.
static func trail_frame(f: Fighter) -> int:
	var mv: Moves.Move = f._moves.get_move(f.move) if f.attacking() and f.delay > 0 else null
	if mv == null or mv.delay_at < 0 or mv.rehit.is_empty() or f.state_frame >= mv.rehit[0]:
		return -1
	return f.state_frame + f.delay if f.state_frame + f.delay < mv.rehit[0] else -2


## How strong the light round a whirl shows: it comes in five frames and goes in five after the last blow. 1 beside a whirl.
static func whirl_light(f: Fighter) -> float:
	var mv: Moves.Move = f._now() if f.state == S.SPECIAL else null
	if mv == null or mv.whirl_to < 0 or f.state_frame <= mv.hold_at:
		return 1.0
	return clampf(minf((f.state_frame - mv.hold_at) / 5.0, (mv.whirl_to + 7 - f.state_frame) / 5.0), 0.0, 1.0)


## The walk for this speed; the slower two only once they exist (MVP §8.6's switch points, ours).
func _walk_name(i: int, f: Fighter) -> String:
	var v: int = absi(f.vx)
	var w: int = sim.fighters[i]._t.walk_speed
	var want: String = "walk_slow" if v * 3 < w else ("walk_middle" if v * 4 < w * 3 else "walk")
	return want if _has(i, want) else "walk"


func _drawn(i: int, anim: String) -> bool:
	return not use_doll and frames[i].anims.has(anim)


func _has(i: int, anim: String) -> bool:
	if not use_doll and not frames[i].anims.is_empty():  # his own strips; the doll is only the F3 stand-in
		return frames[i].anims.has(anim)
	return not dolls[i].find(anim).is_empty()


## The animation's length in game frames, from whichever shows it.
func _len(i: int, anim: String) -> int:
	if _drawn(i, anim):
		return int(frames[i].anims[anim].len)
	return maxi(int(dolls[i].find(anim).get("len", 1)), 1)


## A cycle's frame count and its planted speed P (0 = unknown: it plays one frame per game frame).
func _cycle_frames(i: int, anim: String) -> int:
	return int(frames[i].anims[anim].frames) if _drawn(i, anim) else _len(i, anim)


func _ground(i: int, anim: String) -> float:
	if _drawn(i, anim):
		var g: Variant = frames[i].anims[anim].get("ground", 0.0)  # a list: each drawing's own (FramePlayer.walk_on)
		return float(g[0]) if g is Array else float(g)
	return float(DOLL_GROUND.get(anim, 0.0))


func _cycle_t(i: int, anim: String, f: Fighter) -> float:
	if _ground(i, anim) <= 0.0:
		return float(f.state_frame)
	var k: int = int(_phase[i]) % _cycle_frames(i, anim)
	return float(frames[i].anims[anim].at[k]) if _drawn(i, anim) else float(k)


## The brake begins on the foot that is ahead: "skid2" is its first drawing with the legs the other way round, for the run's
## drawings in its "after".
func _skid(i: int, t: float) -> String:
	return "skid2" if _drawn(i, "skid2") and t < _len(i, "skid2") and frames[i].anims.skid2.after.has(float(_skid_from[i])) else "skid"


## [animation, frame, facing, shakes in hitlag]: the table of MVP §8.6.
func _anim(i: int, f: Fighter) -> Array:
	var t := float(f.state_frame)
	var face: int = f.facing
	var jumped: bool = f.jumps_left < _jumps[i]  # this tick's double jump, not AIR re-entered on the rise with none left
	_jumps[i] = f.jumps_left
	if f.state != _states[i].x:
		_states[i] = Vector2i(f.state, _states[i].x)
		if f.state == S.LANDING:  # as the rules have it: a move can begin, or end, on the very step he lands
			if f.came >= 0:
				_states[i].y = S.AIR_ATTACK if f.came < Moves.NAMES.size() else S.SPECIAL
				_aerial[i] = f._moves.names[f.came]
			else:
				_states[i].y = S.HELPLESS if f.came == Fighter.FELL else S.AIR
	if f.state != S.AIR:
		_air_anim[i] = ""
	var swing: int = finisher.swing(i, sim)
	if swing >= 0:
		t += swing
	elif sim.winner() == i and (not Poses.GROUNDED_VICTORY or f.ground >= 0 or f.state == S.RESPAWN):
		return ["victory", float(sim.frame - _won_at), face, false]  # a winner in the air keeps his own drawing: he does not stand on nothing
	if sim.start_left == 0 and sim.frame < Sim.START_COUNT:
		_entrance = false  # the countdown was taken away after the reset (tests do): no entrance without one
	if _entrance and f.state == S.IDLE and sim.frame - f.state_frame <= ENTRANCE_SLACK and _has(i, "respawn"):
		var rise: int = _len(i, "respawn")  # idle since the match began: he kneels, rises, and his idle starts on its first drawing
		var kneel: Array = Poses.entrance(_who(i), f.state_frame, rise)
		if not kneel.is_empty():
			return [kneel[0], float(kneel[1]), face, false]
		t -= Poses.idle_shift(_who(i), rise)
	if effects.feedback.teched.has(i) and _has(i, "tech") and f.state in [S.GETUP, S.GETUP_ROLL_F, S.GETUP_ROLL_B]:  # up from a floor tech
		return ["tech", t * _len(i, "tech") / maxi(sim.tuning.getup_frames if f.state == S.GETUP else f.land_lag, 1), face, false]
	if f.state_frame == 0 and sim.frame > 0 and f.state in [S.IDLE, S.WALK] and _states[i].y in BRIEF and not use_doll:
		var last: Array = frames[i].shown  # a stand or walk between two other things is often one tick long: the drawing before it stays that tick
		if not last.is_empty() and frames[i].anims.has(last[0]):
			return [last[0], float(frames[i].anims[last[0]].at[last[1]]), face, false]
	match f.state:
		S.IDLE when _states[i].y == S.WALK and _has(i, "walk_stop") and t < _len(i, "walk_stop"):
			return ["walk_stop", t, face, false]
		S.IDLE when _states[i].y == S.DASH and _has(i, "dash_stop") and t < _len(i, "dash_stop"):  # still sliding: he brakes
			return ["dash_stop", t, face, false]
		S.WALK when _states[i].y == S.IDLE and _has(i, "walk_start") and t < _len(i, "walk_start"):
			return ["walk_start", t, face, false]
		S.WALK:
			var walk := _walk_name(i, f)
			return [walk, _cycle_t(i, walk, f), face, false]
		S.RUN when _states[i].y == S.RUN_TURN and _has(i, "skid_run") and t < _len(i, "skid_run"):  # off again out of the turn
			return ["skid_run", t, face, false]
		S.RUN:
			return ["run", _cycle_t(i, "run", f), face, false]
		S.DASH:
			return ["dash", t, face, false] if _has(i, "dash") else ["run", _cycle_t(i, "run", f), face, false]
		S.TURN:
			return ["turn", t * _len(i, "turn") / f._t.turn_frames, face, false] if _has(i, "turn") else ["idle", t, face, false]
		S.TURN_DASH:  # until a turn_dash is drawn, he turns while he stands still
			if _has(i, "turn_dash"):
				return ["turn_dash", t, face, false]
			if _has(i, "turn"):
				return ["turn", t * _len(i, "turn") / Fighter.TURN_DASH_FRAMES, face, false]
			return ["run", 0.0, face, false]
		S.RUN_TURN:
			if _has(i, "turn_run"):
				return ["turn_run", t, face, false]
			return [_skid(i, t), t, -face if f.vx * f.facing < 0 else face, false]
		S.SKID:
			return [_skid(i, t), t, face, false]
		S.AIR:
			if f.stool_wait > 0 and f.vy < 0 and _has(i, "footstool_jump"):  # the spring off a head, over its 8 frames
				return ["footstool_jump", float(Fighter.STOOL_WAIT - f.stool_wait) * _len(i, "footstool_jump") / Fighter.STOOL_WAIT, face, false]
			if f.fast_fall != 0 and _has(i, "fastfall"):
				return ["fastfall", t, face, false]
			var air: String = "fall" if f.vy >= 0 else ("double_jump" if f.jumps_left == 0 and (jumped or _air_anim[i] == "double_jump") else "jump")
			if air == "jump" and (_air_anim[i] == "jump_back" or JUMP_BACK and _air_anim[i] == "" and _states[i].y == S.JUMPSQUAT and f.vx * f.facing < 0 and _has(i, "jump_back")):
				air = "jump_back"  # picked on his first frame off the ground only: neither a drift forward nor a second rise swaps it
			if _air_anim[i] != air:  # a double jump does not restart AIR's state_frame
				_air_anim[i] = air
				_air_from[i] = sim.frame
			return [air, float(sim.frame - _air_from[i]), face, false]
		S.LANDING when (_states[i].y == S.AIR_ATTACK or (_states[i].y == S.SPECIAL and _aerial[i].ends_with("_air"))) and _has(i, _aerial[i] + "_land"):
			return [_aerial[i] + "_land", t * _len(i, _aerial[i] + "_land") / maxi(f.land_lag, 1), face, false]
		S.LANDING when (_states[i].y == S.HELPLESS or _states[i].y == S.SPECIAL) and _has(i, "special_land"):
			return ["special_land", t * _len(i, "special_land") / maxi(f.land_lag, 1), face, false]
		S.LANDING:
			var land: String = "landing_lag" if f.land_lag > f._t.heavy_landing_frames else "land"
			return [land, t * _len(i, land) / maxi(f.land_lag, 1), face, false]
		S.LEDGE_HANG:  # the catch on the grab's first frames, then the hang from its first drawing
			var catch_len: int = _len(i, "ledge_catch") if _has(i, "ledge_catch") else 0
			if f.state_frame < catch_len:
				return ["ledge_catch", t, face, false]
			return ["ledge_hang", t - catch_len, face, false]
		S.LEDGE_JUMP:
			return ["ledge_jump" if _has(i, "ledge_jump") else "jump", t, face, false]
		S.ATTACK, S.AIR_ATTACK, S.SPECIAL:
			var mv: Moves.Move = f._moves.get_move(f.move)
			if mv == null:
				return ["idle", t, face, false]
			var aimed: String = "%s_%s" % [mv.name, Moves.AIM_NAMES[f.aim]]  # fair_up, fair_down: the same frames as fair
			var strip: String = aimed if f.aim != Moves.Aim.STRAIGHT and _has(i, aimed) else mv.name
			if f.state == S.AIR_ATTACK or f.state == S.SPECIAL:  # the kick in the air has its own landing too: "dspecial_air_land"
				_aerial[i] = mv.name
			if f.state == S.SPECIAL and mv.bounce > 0:
				t = FighterProps.bounce_tick(f, mv)
			if f.charging() and _has(i, strip + "_charge"):
				return [strip + "_charge", float(f.charge), face, false]
			if f.state == S.ATTACK and f.charge > 0 and f.state_frame == mv.charge + 1 and _has(i, strip + "_release"):  # let go: his cloak half fallen
				return [strip + "_release", 0.0, face, false]
			if f.walled() and absi(f.vx) >= Fighter.SUB / 2 and _has(i, strip + "_march"):
				return [strip + "_march", float(f.charge), face, false]
			if f.state == S.SPECIAL and f.charge > 0 and f.state_frame == f._moves.get_move(f.move).hold_at and _has(i, strip + "_hold"):
				return [strip + ("_air_hold" if f.ground < 0 and _has(i, strip + "_air_hold") else "_hold"), float(f.charge), face, false]
			if f.state == S.SPECIAL and mv.steer.any(func(v: int) -> bool: return v > 0) and f.state_frame >= mv.movement[-1].x and absi(f.vx) >= Fighter.SUB / 2 and _has(i, strip + "_fwd"):
				return [strip + ("_fwd" if f.vx * f.facing > 0 else "_bwd"), t - mv.movement[-1].x, face, false]  # he hangs from the scarab: his legs trail the way it goes
			if f.whirling():
				var n: int = f.state_frame - mv.hold_at - 1
				return [strip, float(mv.hold_at + 1 + (n if f.charge * 2 >= mv.whirl_full else n * 2 / 3)), face, false]  # a short one turns slower
			if f.state == S.SPECIAL and f.hit_mask & Fighter.LANDED != 0 and _has(i, strip + "_hit"):
				if mv.drop == Moves.NONE:
					return [strip + "_hit", t, face, false]
				if f.aim == Moves.Aim.STRAIGHT and f.hitlag > 0:  # the ball opens in the freeze; the one that comes down stays a ball
					return [strip + "_hit", maxf(_len(i, strip + "_hit") - f.hitlag, 0.0), face, false]
			return [strip + "_air" if f.state == S.SPECIAL and f.ground < 0 and strip != "pin" and not mv.own_leap and _has(i, strip + "_air") else strip, t, face, false]  # off the one he pinned he leaps in the same drawings
		S.HELPLESS:
			return ["helpless" if _has(i, "helpless") else "fall", t, face, false]
		S.TAUNT:
			return ["taunt", t, face, false]
		S.SHIELD_BREAK:
			return ["shield_break", float(mini(f.state_frame, 39)), face, false]
		S.DIZZY_END when _has(i, "dizzy_out") and f.state_frame >= Fighter.DIZZY_END_FRAMES - _len(i, "dizzy_out"):
			return ["dizzy_out", t - (Fighter.DIZZY_END_FRAMES - _len(i, "dizzy_out")), face, false]  # once, and it ends in his stance
		S.BREAK_DOWN:
			if f.state_frame < 25:
				return ["knockdown", minf(t * _len(i, "knockdown") / 25.0, _len(i, "knockdown") - 1), face, false]
			return ["getup", (t - 25.0) * _len(i, "getup") / maxi(sim.tuning.break_stand_frames, 1), face, false]
		S.ROLL_F, S.ROLL_B, S.SPOT_DODGE, S.AIR_DODGE:  # a stale dodge is longer: its strip slows with it, as Ultimate's does (MVP §8.6); an air dodge's strip spans its own length (47 neutral, 64-103 with a direction)
			var dodge: String = ANIMS[f.state]
			return [dodge, t * _len(i, dodge) / maxi(f._dodge_frames(), 1), face, false]
		S.HITSTUN, S.TUMBLE when _torn(f) and _has(i, _run_through(i, 0)[0]):  # still on the floor while the blade comes out
			return _run_through(i, 0) + [face, true]
		S.HITSTUN:  # steep launches snap his head back, the rest fold him; the sim has already turned him to the attacker
			# and a weak level hit keeps the light one: frames shown + frames left = the whole hitstun, so no pick changes midway
			if f.kb_angle % 18000 == 0 and _has(i, "hurt_low") and f.ground < 0:
				return ["hurt_low", mini(t, 5), face, true]
			if f.ground < 0 and _has(i, "hurt_spike") and absi(f.kb_angle - 27000) <= 4500:
				return ["hurt_spike", t, face, true]
			if f.ground < 0 and _has(i, "hurt_air"):
				return ["hurt_air", t, face, true]
			var hurt := "hurt_high" if absi(f.kb_angle - 9000) <= 2500 else ("hurt_low" if f.state_frame + f.stun >= 18 else "hit")
			return [hurt if _has(i, hurt) else "hit", t, face, true]
		S.TUMBLE:
			if _has(i, "hurt_heavy"):
				var heavy: int = BLOWN.get(frames[i].warrior, _len(i, "hurt_heavy"))
				return ["hurt_heavy", t, face, true] if t < heavy else ["tumble", t - heavy, face, true]
			return ["tumble", t, face, true]
		S.KNOCKDOWN:  # the bound, then lying
			if f.state_frame >= Fighter.DOWN_BOUND and _has(i, "down_wait"):
				return ["down_wait", t - Fighter.DOWN_BOUND, face, false]
			return ["knockdown", t, face, false]
		S.DOWN_DAMAGE:
			return ["knockdown", float(_len(i, "knockdown") - 1), face, true]
		S.GETUP:
			return ["getup", t * _len(i, "getup") / sim.tuning.getup_frames, face, false]
		# The grab's placeholder poses (the owner): the grab a jab1 frame, held idle, the throws the nearest attack.
		S.GRAB:  # a pivot grab reaches behind his facing: he is drawn turned that way
			var grab: String = ["grab", "grab_dash", "grab_pivot"][f.grab_kind]
			if _has(i, grab):  # drawn to the grab's own len (docs/handoff/grab-anims.md)
				return [grab, minf(t, _len(i, grab) - 1), -face if f.grab_kind == 2 else face, false]
			return ["jab1", minf(t, _len(i, "jab1") - 1), -face if f.grab_kind == 2 else face, false]
		S.GRAB_HOLD when _has(i, "grab_pull") and _states[i].y == S.GRAB_PUMMEL:  # a pummel leaves them held: no second pull
			return ["grab_hold", t, face, false]
		S.GRAB_HOLD when _has(i, "grab_pull"):  # he pulls them in, then holds: his hold moves
			return ["grab_pull", t, face, false] if t < _len(i, "grab_pull") else ["grab_hold", t - _len(i, "grab_pull"), face, false]
		S.GRAB_HOLD, S.GRAB_PUMMEL:
			if _has(i, "grab_hold"):
				return ["grab_pummel", minf(t, _len(i, "grab_pummel") - 1), face, false] if f.state == S.GRAB_PUMMEL else ["grab_hold", t, face, false]
			return ["jab1", float(mini(5 + (f.state_frame if f.state == S.GRAB_PUMMEL else 0), _len(i, "jab1") - 1)), face, false]
		S.THROW:
			var drawn: String = ["throw_f", "throw_b", "throw_u", "throw_d"][f.grab_kind]
			if _has(i, drawn):  # already the throw's own len; the back throw's drawings turn him round themselves
				return [drawn, minf(t, _len(i, drawn) - 1), face, false]
			var throw: String = ["ftilt", "ftilt", "utilt", "dtilt"][f.grab_kind]
			var w: PackedInt32Array = f._moves.grab.throws[f.grab_kind]
			return [throw, t * _len(i, throw) / maxi(w[1], 1), -face if f.grab_kind == 1 else face, false]
		S.HELD:
			var holder: Fighter = sim.fighters[f.partner - 1] if f.partner > 0 and f.partner <= sim.fighters.size() else null
			if holder != null and holder.state == S.SPECIAL and holder.state_frame >= 8 and holder._moves.names[holder.move] in ["pin", "pin_air"]:
				var lies: Array = _run_through(i, _shanked(f))
				if _has(i, lies[0]):
					return lies + [face, false]
			if holder != null and holder.state == S.THROW and holder.grab_kind == 3 and holder.state_frame >= {"ronin": 14, "legionary": 6}.get(_who(f.partner - 1), 99) and _has(i, "knockdown"):  # slammed on his back
				var down: Array = _run_through(i, -1)
				if _has(i, down[0]):
					return down + [face, false]
			if holder != null and RunThrough.stab(holder) >= 0 and _has(i, "held"):  # bent over the Vanguard's blade; upright his cloak would hide its point
				return ["held", float(_len(i, "held") - 1), face, false]
			if holder != null and holder.state == S.THROW and _has(i, "thrown"):
				return ["thrown", t, face, false]
			if holder != null and holder.state == S.GRAB_PUMMEL and holder.hit_mask != 0 and _has(i, "held_hit"):
				return ["held_hit", minf(float(holder.state_frame), _len(i, "held_hit") - 1), face, false]
			return ["held", t, face, false] if _has(i, "held") else ["idle", 0.0, face, false]
		S.GETUP_ROLL_F, S.GETUP_ROLL_B:  # a tech's is longer than a getup's
			return [ANIMS[f.state], t * _len(i, ANIMS[f.state]) / maxi(f.land_lag, 1), face, false]
		S.STUCK:
			var deep: Dictionary = CARRY.stuck.get(_who(i), {})
			return ["stuck", float(effects.buried.strains(i)), face, true] if _has(i, "stuck") \
					else ["hit", float(deep.get("push", deep.get("at", 0)) if effects.buried.strains(i) else deep.get("at", 0)), face, true]
		S.STOOLED:
			return ["stooled", minf(t, _len(i, "stooled") - 1), face, false] if _has(i, "stooled") else ["crouch", t, face, false]
		S.TREAD_FALL:
			return ["tread_fall", minf(t, _len(i, "tread_fall") - 1), face, false] if _has(i, "tread_fall") else ["tumble", t, face, false]
		S.RESPAWN when _has(i, "respawn"):
			return ["respawn", maxf(t - Fighter.RESPAWN_GONE, 0.0), face, false]  # he is not shown before
		S.GRAB_RELEASE when _has(i, "grab_release"):
			return ["grab_release", t, face, false]
		S.GRAB_RELEASE:
			return ["hit", t, face, false]
		S.SHIELD_STUN when _has(i, "shield_stun"):
			return ["shield_stun", t, face, false]
		S.SHIELD when _states[i].y == S.SHIELD_STUN and _has(i, "shield_stun"):  # his arms are up already
			return ["shield_stun", float(_len(i, "shield_stun") - 1), face, false]
		S.SHIELD_DROP:  # the parry is the shield pose inside the bubble; the rest of the drop is a stand
			if f.parrying() and _has(i, "shield"):
				return ["parry" if _has(i, "parry") else "shield", t, face, false]
			return ["idle", 0.0, face, false]  # the stand after it begins there too
	if f.state == S.IDLE and _has(i, "idle2"):  # the second idle, once every two loops of the first (view/poses.gd)
		var second: int = Poses.idle2_frame(int(t), _len(i, "idle"), _len(i, "idle2"))
		if second >= 0:
			return ["idle2", float(second), face, false]
	return [ANIMS.get(f.state, "idle"), t, face, false]  # IDLE, RESPAWN and anything new: idle


## Where fighter i is drawn, world px: his sim position plus the rest of an eased online correction. The body, his
## marker and his name plate all use it, so the snap the easing hides is not drawn under him.
func _shown_pos(i: int) -> Vector2:
	var f: Fighter = sim.fighters[i]
	var by: Fighter = sim.fighters[f.partner - 1] if f.state == S.HELD and f.partner > 0 and f.partner <= sim.fighters.size() else null
	return (Vector2(f.x, f.y) + (Vector2(net.session.ease_offset(i)) if net != null and net.session != null else Vector2.ZERO)) / float(Fighter.SUB) + _in_hand(i, by)


## How far fighter i is drawn from the sim's place by the hand that holds him; let go it runs out over four frames, or 4 px a frame from farther out, so he does not jump.
func _in_hand(i: int, by: Fighter) -> Vector2:
	if _held_at.size() != sim.fighters.size():
		_held_at.resize(sim.fighters.size())
		_held_at.fill(Vector3(0, 0, -99))
	if by != null:
		var at := at_fist(by, _who(sim.fighters[i].partner - 1))
		if at != Vector2.ZERO and _who(i) == "han_vanguard":  # he is slim and leans away from the fist
			at.x -= 6.0 * by.facing
		var there: bool = by.state == S.THROW and by._moves.grab.throws[by.grab_kind][9] != 0  # the rules let him go where the hand has him
		_held_at[i] = Vector3(0, 0, sim.frame) if there else Vector3(at.x, at.y, sim.frame)
		return at
	var gone: int = sim.frame - int(_held_at[i].z)
	if gone <= 0:  # a rollback: he was never held then
		_held_at[i].z = -99
	var over: float = maxf(4.0, maxf(absf(_held_at[i].x), absf(_held_at[i].y)) / 4.0)
	return Vector2(_held_at[i].x, _held_at[i].y) * (1.0 - gone / over) if gone > 0 and gone < over else Vector2.ZERO


## Where a long arm has the one it holds, for each throw (ahead, back, up, down): [his tick, world px ahead, world px up]. The first is the hold,
## the last near the sim's own place, from where he flies; the Vanguard's back throw lets go behind him ("lets_go" in ring_dao.json).
const IN_HAND := {
	"impi": [
		[[0, 27, 0], [6, 24, 0], [12, 29, 0], [13, 34, 0]],
		[[0, 27, 0], [8, 20, 2], [11, 5, 20], [16, -7, 15], [19, -17, 0]],
		[[0, 27, 0], [14, 24, 0], [25, 29, 5], [26, 29, 0]],
		[[0, 27, 0], [21, 29, 0]]],
	"legionary": [
		[[0, 30, 0], [5, 18, 0], [6, 33, 0], [12, 33, 0], [13, 31, 0]],
		[[0, 30, 0], [6, 21, 3], [9, 7, 26], [14, 2, 26], [16, -12, 14], [17, -19, 0]],
		[[0, 30, 0], [4, 14, 23], [8, 12, 24], [10, 7, 42], [17, 7, 42]],
		[[0, 30, 0], [6, 29, 0], [14, 29, 0], [15, 12, 0], [22, 12, 0]]],
	"ronin": [
		[[0, 28, 0], [7, 25, 0], [11, 24, 3], [13, 19, 4]],
		[[0, 28, 0], [4, 22, 0], [10, 16, 6], [15, 12, 10]],
		[[0, 28, 0], [7, 25, 0], [9, 19, 10], [11, 16, 16]],
		[[0, 28, 0], [6, 24, 7], [12, 23, 8], [14, 24, 0], [17, 20, 0]]],
	"han_vanguard": [
		[[0, 23, 0], [4, 18, 0], [12, 18, 0], [13, 33, 0]],
		[[0, 23, 0], [5, 21, 0], [14, 7, 2], [16, -18, 2], [17, -22, 0]],
		[[0, 23, 0], [5, 20, 0], [11, 17, 0], [13, 19, 0], [14, 10, 22]],
		[[0, 23, 0], [6, 19, 0], [18, 19, 0], [19, 17, 0]]],
	"immortal": [
		[[0, 22, 0], [6, 22, 0], [9, 24, 0], [13, 29, 0]],
		[[0, 22, 0], [5, 21, 0], [10, 18, 0], [15, 2, 4], [18, -16, 2], [19, -18, 0]],
		[[0, 22, 0], [3, 18, 2], [8, 12, 16], [17, 10, 22]],
		[[0, 22, 0], [6, 23, 0], [12, 21, 0], [22, 16, 0]]]}


## World px one held in IN_HAND is drawn from where the sim has him: the arm is long, and nearer their heads would be in one place.
static func at_fist(by: Fighter, who: String) -> Vector2:
	if not IN_HAND.has(who) or RunThrough.stab(by) >= 0:  # on his blade, not in his hand
		return Vector2.ZERO
	var at := Vector2(IN_HAND[who][0][0][1], 0.0)
	if by.state == S.THROW:
		var way: Array = IN_HAND[who][by.grab_kind]
		for k in range(1, way.size()):
			if by.state_frame <= way[k][0] or k == way.size() - 1:
				var part := clampf((by.state_frame - way[k - 1][0]) / float(way[k][0] - way[k - 1][0]), 0.0, 1.0)
				at = Vector2(way[k - 1][1], way[k - 1][2]).lerp(Vector2(way[k][1], way[k][2]), part)
				break
	return Vector2((at.x - Fighter.HOLD_X) * by.facing, -at.y)


## Hud.raised: on top of his staff (a taunt marked "tall") the Shaolin is drawn at twice his height, and his name goes up with him; so it does while the monkey sits on a head.
func _raised(i: int) -> float:
	if sim.fighters.any(func(f: Fighter) -> bool: return f.shot != 0 and f.hook_x == i and f._moves.names[f.shot] == "monkey_down"):
		return 22.0  # over the monkey that sits on his head
	var drawn: FramePlayer = frames[i]
	if sim.fighters[i].state != S.TAUNT or not drawn.visible or not drawn.anims.get("taunt", {}).has("tall"):
		return 0.0
	return maxf(-drawn.body.offset.y * drawn.body.scale.y / VIEW_SCALE - Fighter.HEIGHT_PX, 0.0)


## Hud.LENS: fighter i's drawing as it shows now, for his lens while he is off screen: [texture, region, offset, scale
## (x under 0: he faces left), material, modulate]; [] while he is not drawn or the paper doll shows: the HUD keeps his arrow.
func lens_of(i: int) -> Array:
	var drawn: FramePlayer = frames[i]
	var b: Sprite2D = drawn.body
	if not drawn.visible or b.texture == null:
		return []
	var zoom: float = 1.0 if b == drawn else b.scale.y
	return [b.texture, b.region_rect, b.offset, Vector2(drawn.scale.x * zoom, zoom), b.material, drawn.modulate]


## Ledge drawings made round the stage's corner stay on it, not on his ground point, which the sim moves under them:
## [x, y] from the corner, and the frame from which he is drawn at his own place again, never under the floor.
func _at_corner(f: Fighter, corner: Array, t: float, pos: Vector2) -> Vector2:
	var side: int = 0 if f.facing == 1 else 1
	var at := Vector2(sim.stage.ledge_x(side), sim.stage.floor_y) / float(Fighter.SUB) * VIEW_SCALE
	if corner.size() > 2 and t >= float(corner[2]):
		return Vector2(pos.x, minf(pos.y, at.y))
	return at + Vector2(float(corner[0]) * f.facing, float(corner[1]))


## A ledge drawing whose body is far from the one before comes in over three frames, not one: the whole picture slides, its blows and
## the body that can be hit do not. The body is the middle of the drawn body's own boxes, so a blade held out does not count.
func _ledge_ease(i: int, f: Fighter, anim: String, t: int, pos: Vector2) -> Vector2:
	if f._body == null or not f._body.has(anim) or not _drawn(i, anim):
		_seen[i] = {}
		return pos
	var rows: Array[PackedInt32Array] = f._body.hurt_rows(anim, f._body.cell(anim, t), 0, 0, f.facing)
	var body := Vector2.ZERO
	var low: float = 0.0 if rows.is_empty() else -INF
	for r: PackedInt32Array in rows:
		body += Vector2(r[0] + r[2], r[1] + r[3]) / 2.0 / rows.size()
		low = maxf(low, maxi(r[1], r[3]) + r[4])
	var feet := pos + Vector2(body.x, low) / Fighter.SUB * VIEW_SCALE
	body = pos + body / Fighter.SUB * VIEW_SCALE
	var shown: Array = [anim, FramePlayer.frame_at(frames[i].anims[anim], t)]
	var was: Dictionary = _seen[i]
	var off := Vector2.ZERO
	var from: int = sim.frame
	if anim.begins_with("ledge_") and not was.is_empty() and sim.frame - int(was.frame) in [0, 1, 2]:
		off = was.off
		from = was.from
		if was.shown != shown and body.distance_to(was.at) > LEDGE_STEP and not (f.attacking() and f.state_frame >= 8):
			off = was.at - body
			from = sim.frame
	var k: int = sim.frame - from
	var now: Vector2 = off * LEDGE_EASE[k] if k >= 0 and k < LEDGE_EASE.size() else Vector2.ZERO
	_seen[i] = {frame = sim.frame, shown = shown, at = body + now, off = off, from = from, feet = feet + now}
	return pos + now


## Where the "knockdown" of these has him folded up on his back; the others' begins so. -1: his would hide the blade, he only jerks.
const CURL := {"gladiator": 4, "ronin": 4, "knight": 8, "chief": -1, "monk": -1, "jaguar": -1}


## Fighter i on his back under the Highlander: [animation, its tick]. `hurt` ticks after the blade hurt him he is folded up round it; -1: flat.
func _run_through(i: int, hurt: int) -> Array:
	var curl: int = CURL.get(_who(i), 0)
	if hurt >= 0 and curl >= 0 and _has(i, "knockdown"):
		return ["knockdown", float(curl + (hurt if curl > 0 else 0))]
	var lies: String = KoShow.LIES.get(_who(i), "down_wait")
	return [lies, 0.0 if lies == "down_wait" else float(_len(i, lies) - 1)]


## Ticks since the Highlander's blade hurt the one he holds down, for the first 8; else -1.
func _shanked(f: Fighter) -> int:
	var by: Fighter = sim.fighters[f.partner - 1] if f.state == S.HELD and f.partner > 0 and f.partner <= sim.fighters.size() else null
	var t: int = RunThrough.at(by) if by != null else -1
	for at: int in by._now().carry_hits if t >= 0 else PackedInt32Array():
		if t >= at and t < at + 8:
			return t - at
	return -1


## In the freeze in which the Highlander tears his blade out of him.
func _torn(f: Fighter) -> bool:
	return f.state in [S.HITSTUN, S.TUMBLE] and f.hitlag > 0 and f.kb_from > 0 and f.kb_from <= sim.fighters.size() and RunThrough.at(sim.fighters[f.kb_from - 1]) == RunThrough.TEAR


## Fighter i in the hands of the Jarl's body slam, or lying under it in its freeze: {anim, t, face, pos (world px), behind}; {} is not.
func _carried(i: int, f: Fighter) -> Dictionary:
	var h: int = (f.partner if f.state == S.HELD else (f.kb_from if f.hitlag > 0 and f.grab_immune > 0 else 0)) - 1
	if h < 0 or h >= sim.fighters.size() or h == i or sim.fighters[h].state != S.SPECIAL or _who(h) != "huscarl" or not CARRY.ground.has(_who(i)):
		return {}
	var by: Fighter = sim.fighters[h]
	var mv: Moves.Move = by._now()
	if mv == null or mv.carry_at.is_empty() or mv.on_land >= 0:  # caught in his leap he hangs on the axe where the sim has him
		return {}
	var ahead: int = -by.facing if mv.turn >= 0 and by.state_frame >= mv.turn else by.facing  # the way he faced at its start
	var row: Array = []
	if f.state == S.HELD:
		for r: Array in CARRY["ground" if mv.slam_lag > 0 else "air"][_who(i)]:
			if by.state_frame + 4 >= int(r[0]):
				row = r
		if row.is_empty():  # he has only just got hold of him
			return {anim = "held", t = 0.0, face = -ahead, pos = _shown_pos(i), behind = true}
	elif by.hitlag > 0 and by.state_frame == mv.carry_at[-1].x and mv.slam_lag > 0:
		var lie: Dictionary = CARRY.lie[_who(i)]
		return {anim = lie.anim, t = float(lie.at), face = -ahead, pos = _shown_pos(h) + Vector2(float(lie.x) * ahead, -float(lie.y)), behind = true}
	else:
		return {}
	return {anim = row[1], t = float(row[2]), face = ahead, pos = _shown_pos(h) + Vector2(float(row[3]) * ahead, -float(row[4]) - _hop(by)),
		behind = mv.slam_lag > 0 and int(row[0]) >= 26}


## The small hop of his body slam as he drops him, world px: only drawn.
func _hop(f: Fighter) -> float:
	return HOP.get(f.state_frame, 0.0) if f.state == S.SPECIAL and f._now() != null and f._now().slam_lag > 0 and f._now().turn >= 0 else 0.0


## The ball is drawn a little over his ground point; in the moment it is held on the floor it lies on it. World px.
func _touch(f: Fighter) -> float:
	return BALL_LOW if f.state == S.SPECIAL and f.hitlag > 0 and f._now() != null and f._now().bounce > 0 and f.vy == -f._now().bounce else 0.0


## Shows fighter i with drawn frames when they have the animation, else with the paper doll.
func _t__place(i: int) -> void:
	var drawn: FramePlayer = frames[i]
	var doll: Doll = dolls[i].doll
	if finisher.holds(i, sim):
		if sim.fighters[i].state == S.OUT and _has(i, "hurt_heavy"):  # out of HP: the sim has no freeze for it
			drawn.play("hurt_heavy", 0, false, false)
			StatusGlow.follow(drawn, sim.fighters[i], sim.frame, false)
		drawn.visible = true
		return
	if _unsure and i < count and (sim.fighters[i].state == S.OUT or sim.winner() == i):  # as last drawn: the finishing blow may be to come
		return
	drawn.visible = false
	doll.visible = false
	if props[i] != null:
		props[i].hide_all()
	if i >= count:
		return
	var f: Fighter = sim.fighters[i]
	if finisher.has(i):
		return
	var won: bool = sim.winner() == i  # the fight stopped on its last KO: his fields are frozen, his victory is not (MVP §8.6)
	if f.state == S.OUT or (not won and f.state == S.RESPAWN and f.state_frame < Fighter.RESPAWN_GONE):
		return
	var a: Array = _anim(i, f)
	if a[0] == "idle2" and int(a[1]) == Poses.SWISH.get(_who(i), -1):
		effects._play_once("whiff_light", Poses.SWISH_DB, i, f, sim.frame, f.state_frame)
	for c: Array in Poses.HEARD.get("%s/%s" % [_who(i), a[0]], []):
		if int(a[1]) == c[0]:
			effects._play_own(c[1], c[2], i, f, sim.frame, f.state_frame)
	var carried := _carried(i, f)
	if not carried.is_empty():
		a = [carried.anim, carried.t, carried.face, false]
	var anim: String = a[0]
	if not use_doll and not frames[i].anims.is_empty() and not frames[i].anims.has(anim):
		anim = STAND_FOR.get(anim, "idle")  # his own nearest drawing, never the other fighter
		if not frames[i].anims.has(anim):
			anim = "idle"
	var pos := _shown_pos(i)
	if not carried.is_empty():
		pos = carried.pos
	pos.y += _touch(f) - _hop(f)
	if f.state == S.RESPAWN and not won:
		pos.y -= Hud.respawn_lift(f)
	var deep := 0.0  # world px he is stuck in the floor
	if f.state == S.STUCK and not won:
		deep = float(CARRY.stuck.get(_who(i), {}).get("sink", 0.0))
		effects.buried.own[i] = _has(i, "stuck")
		deep += effects.buried.plunge(i)
		pos += Vector2(0.5 if effects.buried.strains(i) and sim.frame % 2 == 0 else 0.0, deep)  # each press shakes him a px
	pos = pos * VIEW_SCALE + finisher.tremble(i)
	if _drawn(i, anim) and frames[i].anims[anim].has("corner"):
		pos = _at_corner(f, frames[i].anims[anim].corner, float(a[1]), pos)
	pos = _ledge_ease(i, f, anim, int(a[1]), pos)
	if a[3]:
		pos += effects.vibration(f)  # the victim's vibration in his freeze: 1-2 art px along the launch
	if _shanked(f) >= 0:
		pos.x += 1.0 if sim.frame / 2 % 2 == 0 else -1.0
	var node: Node2D = doll
	# His strip wins over a doll built for someone else, including while F3 is on. That doll is the Gladiator
	# until _show_fighters() rebuilds it, and showing it is the daze identity swap.
	var show_frames := _drawn(i, anim) or (not frames[i].anims.is_empty() and frames[i].anims.has(anim) and _doll_who[i] != _who(i))
	if show_frames:
		node = drawn
		drawn.z_index = 1 if f.state == S.ROLL_F and ROLLS_BEHIND.has(_who(i)) else Doll.layer(i)
		if not carried.is_empty():  # just behind the one who carries him, or just before him
			drawn.z_index = Doll.layer((f.partner if f.partner > 0 else f.kb_from) - 1) + (-2 if carried.behind else 2)
		elif f.state == S.HELD and f.partner > 0 and _who(f.partner - 1) == "ronin":  # his fist is on the foe's chest, not behind it
			drawn.z_index = Doll.layer(f.partner - 1) - 2
		if f.state == S.HELD and f.partner > 0 and (RunThrough.at(sim.fighters[f.partner - 1]) >= 8 or RunThrough.stab(sim.fighters[f.partner - 1]) >= 0) or _torn(f):  # before the Highlander or the Vanguard, so the point is in him and not on him
			drawn.z_index = Doll.layer((f.kb_from if f.partner == 0 else f.partner) - 1) + 2
		drawn.position = pos  # before play(): it adds the charge tremble
		if drawn.stripes != null:
			drawn.stripes.count(f.charges, sim.frame)
		var trail := trail_frame(f)
		drawn.slash_fade = whirl_light(f) * finisher.trail(i, sim)
		drawn.held = f.charge if f.state == S.ATTACK else 0
		if drawn.chain != null:
			var g: Fighter = sim.fighters[f.partner - 1] if f.partner > 0 else null
			drawn.chain.foe = Vector2.INF if g == null else Vector2((g.x - f.x) * f.facing, g.y - f.y) / Fighter.SUB * VIEW_SCALE / drawn._zoom
		var held: Array = props[i].in_hand(f, anim, int(a[1])) if props[i] != null else [anim, int(a[1])]
		drawn.play(held[0], held[1], f.charging() and not won, f.attacking() and trail != -2, sim.frame, trail,  # the sim's clock: no tremble while paused
				Effects.bear_trail(anim, f, sim.stage) if _who(i) == "celtic_champion" else Effects.burn_trail(f.charge) if anim == "nspecial" and _who(i) == "knight" else ("nspecial_full" if f.charge >= Effects.TRUCE_FULL else "nspecial_half" if f.charge >= 7 else "") if anim == "nspecial" else "")
		drawn.set_sunk(maxf(deep * VIEW_SCALE - (OWN_HOLE if effects.buried.own[i] else HOLE), 0.0))
		drawn.set_blood(finisher.stained(i))
		drawn.set_gore(gore.on_body(i, f))
	else:
		doll.position = pos
		dolls[i].show(anim, a[1], f.charging() and not won, sim.frame)
	var now := f._now()
	node.visible = now == null or f.state != S.SPECIAL or not f._within(now.gone)
	var press: Vector2 = SQUASH if _touch(f) != 0.0 else (TURN_DIP if f.state == S.SPECIAL and f.lifts > 0 and now.turns != Moves.NONE else Vector2.ONE)
	node.scale = Vector2(a[2] * press.x, press.y)
	var swap: Dictionary = alt_swap(i)
	if show_frames:
		drawn.set_alt(swap)
		if props[i] != null and _drawn(i, anim):
			if props[i] is MonkeyProps:
				props[i].fighters = sim.fighters
			props[i].show_for(f, pos, anim, a[1], frames[i].anims[anim], sim.frame)
			if props[i].mist:
				effects.mist(i, f, sim.frame, (props[i].back.position.x - pos.x) * f.facing / VIEW_SCALE)
	node.modulate = Color.WHITE if show_frames and not swap.is_empty() else alt_tint(i)  # the tint stays for the doll and a fighter with no ramps
	node.modulate.a = 0.5 if not show_frames and not won and f.invincibility > 0 and (f.invincibility / 4) % 2 == 1 else 1.0  # the doll blinks; a drawn fighter has StatusGlow
	StatusGlow.follow(drawn, f, sim.frame, show_frames and node.visible and not won and deep == 0.0, effects.status.full_at(i, f), effects.status.flash(i, sim.frame))
	Aura.follow(drawn, f, anim, int(a[1]), sim.frame, show_frames and not won and deep == 0.0)
	SunLight.follow(drawn, f, anim, int(a[1]), sim.frame, show_frames and not won and deep == 0.0)
	SwordFire.follow(drawn, i, sim, anim, int(a[1]), show_frames and not won and deep == 0.0, f.ground >= 0 and sim.stage.on_surface(f.ground, f.x + int(Effects.BURN_AT) * f.facing * Fighter.SUB))
	# at the ledge his place stands still while his drawn body climbs: they go with the body
	Wisps.follow(drawn, f, anim, sim.frame, _seen[i].feet if anim.begins_with("ledge_") and not _seen[i].is_empty() else drawn.position)


## Ultimate's alternate colours, as a tint for now: the first player on a fighter shows him as drawn; a later player
## on the same fighter has him washed toward the player's colour, so a mirror match reads at a glance.
func alt_tint(i: int) -> Color:
	if sim.fighter_names.is_empty():
		return Color.WHITE
	for j in i:
		if sim.who(j) == sim.who(i):
			return Color.WHITE.lerp(PLAYER_COLOURS[i], 0.45)
	return Color.WHITE


## The dyes (the owner: "less pink and purple. Get cool colors in there"): bold and warlike, but dyed cloth, as they look in the lit folds.
const DYES := {"red": "8a1f22", "blue": "2b4274", "green": "2f5e38", "gold": "b98a2e", "white": "d8cfb8", "black": "2d2c33", "ember": "c2581e", "ice": "93bccd", "steel": "77828f", "dark": "4c5661"}
## Each fighter's seven other colours: a dye for his cloth, and where he has a second cloth or trim a small accent for that. tools/art/atlas/cloth.py
## has marked both in his sheets. `base`: what colour they are as drawn, in their lit folds. The dye nearest his own look is left out.
const ALTS := {
	"knight": {"base": ["f6e1bd"], "dyes": ["red", "blue", "green", "gold", "black", "ember", "ice"]},  # his surcoat, white as drawn
	"chief": {"base": ["ae764f"], "dyes": ["red", "blue", "green", "white", "black", "ember", "ice"]},  # his buckskin
	"huscarl": {"base": ["333133"], "dyes": ["red", "blue", "gold", "green", "white", "ember", "ice"]},  # his cloak, near black
	"monk": {"base": ["835031"], "dyes": ["red", "blue", "green", "gold", "white", "black", "ice"]},  # his robe, saffron
	"shinobi": {"base": ["413f42", "777676"], "dyes": ["red gold", "blue gold", "green gold", "white blue", "gold white", "ember black", "ice dark"]},  # his suit, near black, and what is steel on it
	"medjay": {"base": ["746860", "cc543e"], "dyes": ["red black", "blue white", "green gold", "white blue", "gold black", "ember black", "ice dark"]},  # his kilt, dark, and the red cloth before it
	"jaguar": {"base": ["9d7a5e", "3f664c"], "dyes": ["red black", "blue white", "green gold", "white blue", "black gold", "ember black", "ice dark"]},  # his quilted cotton; his belt, its cloth and his feathers
	"celtic_champion": {"base": ["303c33"], "dyes": ["red", "blue", "gold", "white", "steel", "ember", "ice"]},  # his cloak, dark green
	"pirate": {"base": ["602d2b"], "dyes": ["blue", "green", "gold", "white", "black", "ember", "ice"]},  # his waistcoat and scarf, dark red
	"han_vanguard": {"base": ["732a33"], "dyes": ["blue", "green", "gold", "white", "black", "ember", "ice"]},  # his trousers, sleeves, scarf and plume, dark red
	"legionary": {"base": ["752823"], "dyes": ["blue", "green", "gold", "white", "black", "ember", "ice"]},  # his cloak, tunic and crest, dark red; his shield keeps its red
	"immortal": {"base": ["4c604b"], "dyes": ["red", "blue", "gold", "white", "black", "ember", "ice"]},  # his coat and the band in his turban, dark green
	"impi": {"base": ["3b261d", "c9b087"], "dyes": ["red red", "blue blue", "green green", "gold gold", "black black", "ember ember", "ice ice"]},  # the brown of his shield's hide; his headband, loincloth and tufts
	"ronin": {"base": ["683032", "53565c"], "dyes": ["white red", "gold blue", "gold green", "red gold", "red white", "black ember", "white ice"]},  # his sash and the cords of his armour, dark red; his hakama, grey
}
## The colour of ALTS nearest each seat's own (P3's gold has none: he takes the first one left).
const ALT_SEATS: PackedInt32Array = [1, 2, 0, 3]


## How many colours a player picks from on the fighter select (FighterSelect.alts): as drawn, then ALTS' own.
static func alt_count(fighter: String) -> int:
	return 1 + ALTS[fighter].dyes.size() if ALTS.has(fighter) else 4


## Seat i's picked colour, 0 as drawn or a place in his ALTS from 1 on, or -1: dealt out as before (a later player on a fighter takes a ramp).
## This match's rules carry every seat's (MatchRules.alts, online too) once the sim has them; until then the select's
## own picks count offline, and online nobody's does.
func alt_of(i: int) -> int:
	var r: Variant = sim.get("rules") if sim != null else null
	var picks_now: PackedInt32Array = FighterSelect.alts if net == null else PackedInt32Array()
	if r != null and "alts" in r and not r.alts.is_empty():
		picks_now = r.alts
	return picks_now[i] if i < picks_now.size() and picks_now[i] >= 0 and picks_now[i] < (alt_count(sim.who(i)) if sim.fighters.size() <= 4 else MAX_PLAYERS) else -1


## `fighter` in colour `pick`, as FramePlayer.set_alt() takes it: {from, to, base} as PackedVector3Array and cloth, 1 where it is
## dyed. Colour 0 swaps nothing; {} for a fighter with no other colours.
static func alt_look(fighter: String, pick: int) -> Dictionary:
	if not ALTS.has(fighter) or pick < 0 or pick >= alt_count(fighter):
		return {}
	var to := PackedVector3Array()
	if pick == 0:
		return {from = PackedVector3Array(), to = to}
	for dye: String in (ALTS[fighter].dyes[pick - 1] as String).split(" "):
		to.append(_rgb(DYES[dye]))
	return {from = PackedVector3Array(), to = to, cloth = 1.0, base = PackedVector3Array((ALTS[fighter].base as Array).map(_rgb))}


static func _rgb(hex: String) -> Vector3:
	var c := Color(hex)
	return Vector3(c.r, c.g, c.b)


## A later player on the same fighter has only his cloth recoloured to a ramp, not the whole sprite tinted: the tint
## turned the Gladiator's skin green (QA style audit #22). {from, to} as PackedVector3Array, or {} (as drawn, or no ramps).
## A seat's picked colour (alt_of) counts unless an earlier seat on the same fighter wears it already (picks left from
## other fighters, a replay, two friends online): he and whoever picked none then take the first colours left.
## In a line-up match all who have him anywhere in their lines count, so nobody changes colour on the way; `fighter`: one of
## seat i's line, if not the one he is now.
func alt_swap(i: int, fighter := "") -> Dictionary:
	if i >= sim.fighter_names.size():
		return {}
	if fighter == "":
		fighter = sim.who(i)
	if not ALTS.has(fighter):
		return {}
	var names: Array = Array(sim.fighter_names) if sim.lines.is_empty() else sim.lines.map(func(l: PackedStringArray) -> String: return fighter if fighter in l else "")
	var same: Array = range(names.size()).filter(func(j: int) -> bool: return names[j] == names[i])
	if same.any(func(j: int) -> bool: return alt_of(j) >= 0):
		var worn := {}  # colour -> the seat in it
		for j: int in same:
			if alt_of(j) >= 0 and not worn.has(alt_of(j)):
				worn[alt_of(j)] = j
		for j: int in same:
			if not j in worn.values():
				worn[range(MAX_PLAYERS).filter(func(c: int) -> bool: return not worn.has(c))[0]] = j  # as many colours as seats
		return alt_look(names[i], worn.find_key(i))
	if same.find(i) >= 4:  # past his own three alternates
		return alt_look(names[i], same.find(i))
	var taken := PackedInt32Array()  # the colours the earlier alternates on his fighter took, in seat order
	for j in i:
		if names[j] == names[i] and names.find(names[j]) != j:
			taken.append(_dealt(j, taken))
	if names.find(names[i]) == i:
		return {}
	return alt_look(names[i], _dealt(i, taken))


## Seat i's dealt colour: his own, or the first not `taken`.
func _dealt(i: int, taken: PackedInt32Array) -> int:
	var own: int = ALT_SEATS[i % ALT_SEATS.size()]
	if own > 0 and not taken.has(own):
		return own
	for c in range(1, MAX_PLAYERS):
		if not taken.has(c):
			return c
	return 1  # never: from the fifth on one fighter alt_swap() deals the rest


## The window lost focus: a release may never come, so no mouse button or tap stays held (attack audit #65), and a
## local fight that runs is paused (FOCUS_PAUSE; online it cannot be).
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		InputReader.mouse_down.clear()
		InputReader.taps.clear()
		# a local fight that runs and a person plays: nobody is at the keys (never online, nor over a screen). Not on F11's
		# own blink, not in a film, not when CPUs alone fight (a recording runs on)
		if FOCUS_PAUSE and _booted and sim != null and is_inside_tree() and Engine.get_physics_frames() - _f11_at > 30 \
				and not OS.has_feature("movie") and not range(count).all(_is_cpu):
			if net == null and (versus != null or loader != null):
				_close_versus()  # or the fight would begin behind another window
				_warm_all()  # the pause panel comes without a tempest to read the rest under
			_try_pause()


## Every mouse release, before a control can take it: that button no longer counts for the fight.
func _input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse != null and not mouse.pressed:
		InputReader.mouse_down.erase(mouse.button_index)


func _unhandled_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton  # no control took it: a click on the fight
	if mouse != null and mouse.pressed and not mouse.button_index in InputReader.mouse_down:
		InputReader.mouse_down.append(mouse.button_index)
		InputReader.taps.append("mouse:%d" % mouse.button_index)
	var button := event as InputEventJoypadButton
	if button != null and button.pressed:
		if not _screen_open():  # a press shorter than a tick still reaches the sim, as keys and clicks do (audit #64)
			InputReader.taps.append("joy:%d@%d" % [button.button_index, button.device])
		if button.button_index == JOY_BUTTON_X and _friend_key():
			return
		var restarted: bool = _pad_join(button.device)  # that fight starts running: its Start neither pauses nor confirms
		if button.button_index == JOY_BUTTON_START and not restarted and not _try_pause(InputReader.seats.find(button.device)):
			_confirm()
		elif button.button_index == JOY_BUTTON_BACK:
			_back()
		elif room != null and not restarted and not _screen_open() and button.button_index in [JOY_BUTTON_B, JOY_BUTTON_A, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]:
			match button.button_index:  # as in the menus: the right button confirms, the bottom one goes back
				JOY_BUTTON_B:
					_confirm()
				JOY_BUTTON_A:
					_back()
				_:
					_turn_room(1 if button.button_index == JOY_BUTTON_DPAD_DOWN else -1)
		elif net != null and net.net.me == 0 and net.session == null and controls == null and not _screen_open() and button.button_index in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
			net.delay_choice = clampi(net.delay_choice + (1 if button.button_index == JOY_BUTTON_DPAD_RIGHT else -1), -1, 4)  # the lobby's Left/Right on a pad
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_F11:  # full screen on every screen, the menu and the stage select too
		var w := get_window()
		_f11_at = Engine.get_physics_frames()
		w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		return
	if key.physical_keycode == KEY_F and _friend_key():
		return
	if key.physical_keycode == KEY_F8 and (net != null or room != null) and results == null and not _screen_open():  # online has no pause panel: the volumes,
		_open_controls(_close_menu)  # full screen and the controls are on this screen, over the fight, which goes on
		_held = net != null and net.session != null  # with its own music; not over the results, which would be built anew
		return
	if _screen_open():
		return
	InputReader.taps.append("key:%d" % key.physical_keycode)  # held for the next tick, even if let go before it
	if net == null and room != null and key.physical_keycode in [KEY_UP, KEY_DOWN]:
		_turn_room(1)
	if net != null:
		match key.physical_keycode:
			KEY_F2, KEY_PERIOD, KEY_F4, KEY_F5, KEY_F6, KEY_F7:
				return  # these change the sim: both players must step the same one
			KEY_LEFT, KEY_RIGHT:  # the host sets the input delay in the lobby (decision 165)
				if net.net.me == 0 and net.session == null:
					net.delay_choice = clampi(net.delay_choice + (1 if key.physical_keycode == KEY_RIGHT else -1), -1, 4)
			KEY_UP, KEY_DOWN when room != null:
				_turn_room(1 if key.physical_keycode == KEY_DOWN else -1)
			KEY_C:
				if net.session != null and not net.session.desync.is_empty():  # the ending's "Press C to copy a report"
					DisplayServer.clipboard_set(net.desync_report())
					hud.show_message("Report copied: paste it to the game's maker", 240)
				elif net.net.code != "" and net.open_to_join() and (net.session == null or net.session.decided()) and OS.has_feature("web"):
					_copy_link()
	if key.physical_keycode in [KEY_F2, KEY_PERIOD, KEY_F3, KEY_F4, KEY_F5] and not Hud.dev:
		return  # the freeze, its step, the paper doll, the tuning panel and the reload are the developer's (style audit #5)
	if key.physical_keycode == KEY_F7 and not Hud.dev and sim.winner() == -1:
		return  # a stray F7 would throw a running fight away: for players only once it is won
	match key.physical_keycode:
		KEY_F1:
			overlay_on = not overlay_on
		KEY_F2:
			paused = not paused
		KEY_PERIOD:
			paused = true
			_advance()
		KEY_F3:
			use_doll = not use_doll
		KEY_F4:
			if panel._rows.is_empty():
				panel.bind(tuning)  # its rows are built when first asked for: 0.6 s of the web page's boot (play audit #1)
			panel.visible = not panel.visible
		KEY_F5:
			_reload()
		KEY_F6 when SoloScreen.kind() == "":  # not in solo: the CPUs would stand still in a match that counts
			cpu_mode = F6_ORDER[(F6_ORDER.find(cpu_mode) + 1) % F6_ORDER.size()]
			hud.show_message("CPU: " + MODE_NAMES[cpu_mode])
		KEY_F7:
			count = 2 if count == MAX_PLAYERS else count + 1
			_restart()
		KEY_F9:
			hud.show_message("Stick jump on" if Bindings.flip_pad_tap_jump() else "Stick jump off")
		KEY_ENTER, KEY_KP_ENTER:
			if results == null or not get_viewport().gui_get_focus_owner() in results._buttons.slice(1):  # Leave acts as the key comes up and lets the press through: it is not Again too
				_confirm()
		KEY_ESCAPE:
			if not _try_pause(PausePanel.KEYBOARD):
				_back()


## F or a pad's left button: to the friend who calls, or on the results the other one is asked. True: it was for this.
func _friend_key() -> bool:
	if banner != null:
		_take_call()
	elif results != null and results.visible and not _screen_open() and _other() >= 0:
		_befriend(_other())
	else:
		return false
	return true


## Enter or Start: in the GAME beat, the results once SKIP_FROM frames have passed (none before); after a win, again on
## the same stage; after an online session ended, the menu. F2's freeze stops the beat, so there it is again at once.
func _confirm() -> void:
	if looking != null and looking.confirm():
		return
	if net != null and net.over != "":
		if room != null and room.again():
			_retry()
		else:
			_leave()
	elif sim.winner() != -1 and results == null and _won_at >= 0 and not paused and not _screen_open():
		_skip = _skip or sim.frame - _won_at >= SKIP_FROM
	elif net != null:
		if controls == null and chooser == null and picker == null and duel == null and not (net.session != null and _ties()):  # F8's screen is open: a pad's Start starts no match under it; nor a plain rematch in place of a decider
			net.confirm()
	elif sim.winner() != -1 and not _screen_open():
		_next_match()


## Esc or the pad's Back: online, leave (asked first); after a local win, the stage select, once the results are up
## (the GAME beat is not skipped, decision 46) or in F2's freeze, where they never come.
func _back() -> void:
	if looking != null and looking.back():
		return
	if net != null:
		if chooser == null and picker == null:  # its question would be hidden behind the fighter select
			_ask_leave()
	elif Replays.watching(sim) and sim.winner() != -1:
		Replays.leave(self)
	elif sim.winner() != -1 and (results != null or paused) and not _screen_open():
		_solo_back()


## Online, Esc or Back: one press by mistake would end the session, so the first asks and a second within 2 s leaves.
## Once the session has ended, the first leaves.
func _ask_leave() -> void:
	if net.over != "" or _leave_asked > 0:
		_leave()
		return
	_leave_asked = ASK_FRAMES
	hud.show_message("Press Esc or Back again to leave", ASK_FRAMES)


## The pause panel's Camera row (FightCamera.Look): the held fight looked over. The next step puts the camera back.
func _pause_camera() -> void:
	pause.add_child(FightCamera.Look.new(camera, hud, _look))


## Esc or Start in a local fight that runs (no winner yet, no screen open): the pause panel. False if not.
## With the rules' Pause off a tap does nothing; held PAUSE_HOLD frames it still opens ("Hold to pause" in the corner
## meanwhile), so nobody is trapped. A window that lost the focus or a pad pulled out is no press: those pause at once.
func _try_pause(by := -1) -> bool:
	if Replays.watching(sim):
		return Replays.hold(self)
	if net != null or sim.winner() != -1 or _screen_open() or (looking != null and not looking.meanwhile):
		return false
	if not sim.rules.pause and pause_down.call(by):
		_hold += 1
		hud.corner = "Hold to pause"
		get_tree().create_timer(PAUSE_HOLD / 60.0, false, true).timeout.connect(_held_pause.bind(_hold, by))
		return true
	_open_pause(by)
	return true


## PAUSE_HOLD frames after press number `press` of Start or Esc: the pause, if that press is still held.
func _held_pause(press: int, by: int) -> void:
	if press != _hold:
		return  # let go and pressed again: that press has its own count
	hud.corner = ""
	if pause_down.call(by) and net == null and sim.winner() == -1 and not _screen_open():
		_open_pause(by)


## True while the button that pauses is down: `by`'s Start if he has a pad, else Esc, or the one he bound to it.
func _pause_down(by: int) -> bool:
	if by != -1 and InputReader.pausing(by):
		return true
	if by >= 0 and InputReader.has_pad(by):
		return Input.is_joy_button_pressed(InputReader.seats[by], JOY_BUTTON_START)
	return Input.is_physical_key_pressed(KEY_ESCAPE)


## Back to the menu from online: the scene again (the gamepads keep their seats, each with a fighter, and F6 its mode).
func _leave() -> void:
	net.leave()
	_left = true
	get_tree().reload_current_scene()


func _t__draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(VIEW_SCALE, VIEW_SCALE))  # everything below in world pixels
	var st: Stage = sim.stage
	var sub := float(Fighter.SUB)
	if stage.get_child_count() == 0:  # no stage art could be read: the boxes
		draw_rect(Rect2(st.floor_left / sub, st.floor_y / sub, (st.floor_right - st.floor_left) / sub, (st.floor_bottom - st.floor_y) / sub), Color("6b5a44"))
		draw_rect(Rect2(st.floor_left / sub, st.floor_y / sub, (st.floor_right - st.floor_left) / sub, 2), Color("a08a68"))
		for p in st.platforms:
			draw_rect(Rect2(p.x / sub, p.z / sub, (p.y - p.x) / sub, 3), Color("8a7558"))
	for i in count:
		var f: Fighter = sim.fighters[i]
		var won: bool = sim.winner() == i  # as in _place(): the winner stands at his point
		if f.state == S.OUT or (not won and f.state == S.RESPAWN and f.state_frame < Fighter.RESPAWN_GONE):
			continue
		if finisher.has(i) and not finisher.holds(i, sim):  # in pieces, while the sim's own flies on
			continue
		if f.state == S.HELD and not _carried(i, f).is_empty():  # overhead: his mark would hang in the air
			continue
		if f.state in [S.LEDGE_CLIMB, S.LEDGE_ROLL]:  # the sim brings his point up later than his drawing: his mark would hang under the edge
			continue
		var feet := _shown_pos(i)
		if f.state == S.RESPAWN:
			feet.y -= 0.0 if won else Hud.respawn_lift(f)
			draw_rect(Rect2(feet.x - 12, feet.y, 24, 3), Color("d8d8d8"))
		if f.ground >= 0 or f.state == S.RESPAWN:  # in the air it would float under him
			draw_rect(Rect2(feet.x - 6, feet.y - 1, 12, 1), hud.seat_colour(i))  # who is who, under the feet


## Sample S0 (decisions 63, 64): with F1, the boxes baked from the drawings (content/boxes/, core/boxes.gd) are drawn
## beside the sim's, unless the sim uses the same ones (Fighter.hurtboxes). false = F1 shows the sim's boxes only.
const BAKED_BOXES := true
const PART_COLOURS: Array[Color] = [Color("3cdc5a"), Color("3ca0ff"), Color("ffdc3c"), Color("ff8c28"), Color("be6eff")]  # body, legs, head, arm, back leg
var _boxes: Dictionary = {}  # fighter -> Boxes, for the sim they were read for (F5 makes a new sim: read again)
var _boxes_sim: Sim = null


## Fighter i's baked boxes, or null when he has no sidecar or it has errors.
func _baked(i: int) -> Boxes:
	if _boxes_sim != sim:
		_boxes_sim = sim
		_boxes.clear()
	var who: String = _who(i)
	if not _boxes.has(who):
		_boxes[who] = Boxes.from_file(who)
	var b: Boxes = _boxes[who]
	return b if b.errors.is_empty() else null


## The animation and drawing fighter i's strip shows right now, as [name, drawing], or [] when the doll or nothing
## shows. Read off the node, so the boxes are the ones of the picture on screen and _anim()'s memory is not touched.
func _shown(i: int) -> Array:
	var drawn: FramePlayer = frames[i]
	return drawn.shown if drawn.visible else []


## The baked body (outlines, a colour a part), blade (white, the hilt ringed) and in-between blades (orange) of the
## drawing on screen. An animation that is not baked draws nothing: it stays on today's fixed boxes.
func _draw_baked(i: int, f: Fighter) -> void:
	var b: Boxes = _baked(i)
	var shown: Array = _shown(i)
	if b == null or shown.is_empty() or not b.has(shown[0]):
		return
	var sub := float(Fighter.SUB)
	var c: int = 0 if b.anims[shown[0]].steady else shown[1]
	var y: int = f.y - (int(Hud.respawn_lift(f) * sub) if f.state == S.RESPAWN and sim.winner() != i else 0)
	var face: int = int(signf(frames[i].scale.x))
	for h in ([] as Array[PackedInt32Array]) if f._body != null and f._t.drawn_bodies != 0 else b.hurt_rows(shown[0], c, f.x, y, face):
		_capsule(Vector2(h[0], h[1]) / sub, Vector2(h[2], h[3]) / sub, h[4] / sub, PART_COLOURS[h[5] % PART_COLOURS.size()], false)
	for s in b.sweep_rows(shown[0], c, f.x, y, face):
		over.draw_line(Vector2(s[0], s[1]) / sub, Vector2(s[2], s[3]) / sub, Color("ff961e"), 0.5)
	var blade: PackedInt32Array = b.blade_row(shown[0], c, f.x, y, face)
	if not blade.is_empty():
		over.draw_line(Vector2(blade[0], blade[1]) / sub, Vector2(blade[2], blade[3]) / sub, Color.WHITE, 0.5)
		over.draw_arc(Vector2(blade[0], blade[1]) / sub, 1.5, 0.0, TAU, 12, Color.CYAN, 0.5)


## Over the fighters, in world px: the shield bubbles, and with F1 the hurtboxes and hitboxes.
func _draw_over() -> void:
	var sub := float(Fighter.SUB)
	for b: ColorRect in bubbles:  # hidden unless shielding below: OUT, past `count` and after the win too
		b.visible = false
	for i in count:
		var f: Fighter = sim.fighters[i]
		if f.state == S.OUT:
			continue
		if not f.shielding() or _shield_off[i] > sim.frame:  # a new fight or a rollback: the frame is behind the mark
			_shield_off[i] = sim.frame
		if f.shielding() or _shield_on[i] > sim.frame:
			_shield_on[i] = sim.frame if f.shielding() else -99
		var up: int = sim.frame - _shield_off[i] - 1
		var down: int = sim.frame - _shield_on[i] if f.state != S.SHIELD_BREAK else 99  # 0 while it is held
		if down <= BUBBLE_CLOSE.size() and sim.winner() == -1:  # the owner: "also the bubble shield looks bad"; on fable-refine's sample: "Yes, wire it"
			var c: Vector3i = f.shield_circle()
			if down == 0:
				_shield_r[i] = c.z
			var grow: float = BUBBLE_CLOSE[down - 1] if down > 0 else (BUBBLE_OPEN[maxi(up, 0)] if up < BUBBLE_OPEN.size() else 1.0)
			var px: float = roundf(4.0 * _shield_r[i] / sub * grow + 2.0)  # art px across: the diameter at 2 art px a world px, plus 2
			var b: ColorRect = bubbles[i]
			b.visible = true
			b.size = Vector2(px, px) / VIEW_SCALE
			b.position = Vector2(c.x, c.y) / sub - b.size / 2.0
			var m := b.material as ShaderMaterial
			var tc: Color = hud.seat_colour(i)
			m.set_shader_parameter("colour", Vector3(tc.r, tc.g, tc.b))
			m.set_shader_parameter("px", px)
			m.set_shader_parameter("health", float(f.shield_hp) / maxi(sim.tuning.shield_max, 1))  # here, not in core/: core is integers only
			m.set_shader_parameter("tick", effects.shimmer[i] / 2)  # it counts the sim's steps: a pause or his freeze holds it still
			m.set_shader_parameter("age", up / 2 if down == 0 else 99)
			var hit: Dictionary = effects.shield_hits.get(i, {})  # the ripple of his last shield_hit, from the side it came
			m.set_shader_parameter("hit_age", int(hit.age) / 2 if not hit.is_empty() else -1)  # past its 8 drawings the shader shows none
			if not hit.is_empty():
				var dir: Vector2 = (hit.at as Vector2) - Vector2(c.x, c.y) / sub
				m.set_shader_parameter("hit_dir", dir.normalized() if dir.length() > 0.01 else Vector2.RIGHT)
		if not overlay_on and not Training.boxes:
			continue
		for h in f.hurtboxes():
			var col: Color = PLAYER_COLOURS[i]
			if h[6] == 2:
				col = Color(0.35, 0.6, 1.0)  # intangible: blue, as in Ultimate's training mode
			elif h[6] == 1:
				col = Color(0.35, 1.0, 0.45)  # invincible: green
			_capsule(Vector2(h[0], h[1]) / sub, Vector2(h[2], h[3]) / sub, h[4] / sub, col, false)
		for b in sim.hitboxes(i):
			_capsule(Vector2(b[0], b[1]) / sub, Vector2(b[2], b[3]) / sub, b[4] / sub, Color(1.0, 0.15, 0.1), true)
		if BAKED_BOXES and overlay_on:  # the developer's F1 only: training shows the boxes the sim reads
			_draw_baked(i, f)


func _capsule(a: Vector2, b: Vector2, r: float, colour: Color, filled: bool) -> void:
	if r <= 0.0:
		return
	var ang: float = (b - a).angle()
	var pts := PackedVector2Array()
	for k in 9:
		pts.append(b + Vector2.from_angle(ang - PI / 2.0 + PI * k / 8.0) * r)
	for k in 9:
		pts.append(a + Vector2.from_angle(ang + PI / 2.0 + PI * k / 8.0) * r)
	if filled:
		over.draw_colored_polygon(pts, Color(colour, 0.35))
	pts.append(pts[0])
	over.draw_polyline(pts, colour, 0.5)


func _overlay_text() -> PackedStringArray:
	var sub := float(Fighter.SUB)
	var lines := PackedStringArray(["frame %d  checksum %08x%s  (F1 hides)%s" % [sim.frame, sim.checksum(), "  PAUSED" if paused else "",
		"" if net != null else "  seed %d" % seed_value]])
	# the CPU's share of the last frame (scripts and physics); the GPU's is not in it
	var ms: float = (Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
	lines.append("frame time %.1f ms%s" % [ms, "  OVER BUDGET (%.1f)" % BUDGET_MS if ms > BUDGET_MS else ""])
	if BAKED_BOXES:
		lines.append("player colour and red: today's boxes.  baked from the drawing (not used yet): body green, legs blue, head yellow, back leg violet, blade white, in-betweens orange")
	for i in count:
		var f: Fighter = sim.fighters[i]
		var who: String = "CPU " + MODE_NAMES[cpu_mode] if _is_cpu(i) else InputReader.device_name(i)
		if net != null:  # as the HUD's labels: the other players are not on this PC
			who = "YOU" if i == net.me else ("CPU" if net.is_bot(i) else "online")
		var mv: String = f._moves.names[f.move] if f.move >= 0 and f.move < f._moves.names.size() else "-"
		lines.append("P%d %s  %s %d  %s  move %s  hitlag %d  stun %d" % [i + 1, who, S.keys()[f.state],
			f.state_frame, Hud.percent_text(f.percent), mv, f.hitlag, f.stun])
		lines.append("      shield %.1f%s  launch %.2f  guard_hits %d  dodge_stale %d  locks %d  invincible %d" % [
			f.shield_hp / 1000.0, " (up)" if f.shielding() else "", f.kb_speed / sub, f.guard_hits, f.dodge_stale,
			f.locks, f.invincibility])
		if BAKED_BOXES:
			var shown: Array = _shown(i)
			var baked: Boxes = _baked(i)
			var on: bool = baked != null and not shown.is_empty() and baked.has(shown[0])
			lines.append("      drawing %s  baked: %s" % ["-" if shown.is_empty() else "%s f%02d" % shown,
				"no boxes file" if baked == null else ("no, fixed boxes" if not on else ("steady set" if baked.anims[shown[0]].steady else "this drawing"))])
	return lines


func _physics_process(_delta: float) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__physics_process(_delta)
	preload("res://view/_probe.gd").add("main._physics_process", Time.get_ticks_usec() - _t0)


func _process(_delta: float) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__process(_delta)
	preload("res://view/_probe.gd").add("main._process", Time.get_ticks_usec() - _t0)


func _draw() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__draw()
	preload("res://view/_probe.gd").add("main._draw", Time.get_ticks_usec() - _t0)


func _advance() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__advance()
	preload("res://view/_probe.gd").add("main._advance", Time.get_ticks_usec() - _t0)


func _after_step() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__after_step()
	preload("res://view/_probe.gd").add("main._after_step", Time.get_ticks_usec() - _t0)


func _place(i: int) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__place(i)
	preload("res://view/_probe.gd").add("main._place", Time.get_ticks_usec() - _t0)


func _look(shake := Vector2.ZERO) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__look(shake)
	preload("res://view/_probe.gd").add("main._look", Time.get_ticks_usec() - _t0)


func _heard(events: Array[Dictionary]) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__heard(events)
	preload("res://view/_probe.gd").add("main._heard", Time.get_ticks_usec() - _t0)


func _solo_heard(events: Array[Dictionary]) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__solo_heard(events)
	preload("res://view/_probe.gd").add("main._solo_heard", Time.get_ticks_usec() - _t0)


func _warm_some() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__warm_some()
	preload("res://view/_probe.gd").add("main._warm_some", Time.get_ticks_usec() - _t0)


func _come_alive() -> bool:
	var _t0 := Time.get_ticks_usec()
	var _r: bool = _t__come_alive()
	preload("res://view/_probe.gd").add("main._come_alive", Time.get_ticks_usec() - _t0)
	return _r


func _open_results() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__open_results()
	preload("res://view/_probe.gd").add("main._open_results", Time.get_ticks_usec() - _t0)


func _tell_match() -> Dictionary:
	var _t0 := Time.get_ticks_usec()
	var _r: Dictionary = _t__tell_match()
	preload("res://view/_probe.gd").add("main._tell_match", Time.get_ticks_usec() - _t0)
	return _r


func _card_of(i: int) -> Dictionary:
	var _t0 := Time.get_ticks_usec()
	var _r: Dictionary = _t__card_of(i)
	preload("res://view/_probe.gd").add("main._card_of", Time.get_ticks_usec() - _t0)
	return _r


func _solo_results() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__solo_results()
	preload("res://view/_probe.gd").add("main._solo_results", Time.get_ticks_usec() - _t0)


func _show_results() -> void:
	var _t0 := Time.get_ticks_usec()
	_t__show_results()
	preload("res://view/_probe.gd").add("main._show_results", Time.get_ticks_usec() - _t0)


func _ready_results(left: int) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__ready_results(left)
	preload("res://view/_probe.gd").add("main._ready_results", Time.get_ticks_usec() - _t0)


func _make_results(told: Dictionary) -> ResultsScreen:
	var _t0 := Time.get_ticks_usec()
	var _r: ResultsScreen = _t__make_results(told)
	preload("res://view/_probe.gd").add("main._make_results", Time.get_ticks_usec() - _t0)
	return _r


func _read_close() -> bool:
	var _t0 := Time.get_ticks_usec()
	var _r: bool = _t__read_close()
	preload("res://view/_probe.gd").add("main._read_close", Time.get_ticks_usec() - _t0)
	return _r


var _duel_before := ""
var _duel_held := false
var _duel_over := false


func _duel_log() -> void:
	if net == null or net.session == null or not Finisher.force:
		return
	var now := ""
	for i in count:
		now += "%d %s %s; " % [i, frames[i].visible, frames[i].shown]
	if sim.winner() == -1:
		_duel_before = now
		_duel_held = false
		_duel_over = false
		return
	if _unsure:
		var free: bool = range(count).any(func(i: int) -> bool: return finisher.holds(i, sim))  # the blow's own freeze has him: struck, as meant
		if not free and now != _duel_before:
			print("NET last MOVED frame %d: %s was %s" % [sim.frame, now, _duel_before])
		elif not _duel_held:
			print("NET last held frame %d, winner %d: %s" % [sim.frame, sim.winner(), now])
		_duel_held = true
	elif net.session.decided() and not _duel_over:
		_duel_over = true
		print("NET over %s, damage %s, frame %d winner %d: %s" % [MatchRules.Mode.keys()[sim.rules.mode], sim.fighters.map(func(f: Fighter) -> int: return f.percent / 1000), sim.frame, sim.winner(), now])
