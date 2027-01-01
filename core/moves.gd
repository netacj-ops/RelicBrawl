class_name Moves
extends RefCounted
## One class's moves (MVP §3.1, §8.3), loaded once and never changed after: several sims may share one.
## The loader checks everything a formula of §5 or §6 relies on, so no file can crash or overflow the sim.
## Any problem: `errors` says which move and field, in plain English, and `list` stays empty.

const PATH := "res://content/moves/short_sword.json"
const NAMES: PackedStringArray = ["jab1", "jab2", "jab3", "ftilt", "utilt", "dtilt", "dash_attack",
	"fsmash", "usmash", "dsmash", "nair", "fair", "bair", "uair", "dair", "getup_attack"]  # the index is the move id
## The file's optional "specials" list: these four are ids 16 to 19, and any other name in it is a follow-up move of this
## fighter's own (a "next"), ids 20 to 30 in the file's order. A fighter without a special does nothing on its press.
const SPECIALS: PackedStringArray = ["nspecial", "sspecial", "uspecial", "dspecial"]
## One more optional name in "specials", which no special goes on to: Attack on the ledge starts it (Fighter._hang).
## It is written as a special with a "climb". A fighter whose file has none has no ledge attack.
const LEDGE_ATTACK := "ledge_attack"
const KIND_NAMES: PackedStringArray = ["jab", "tilt", "dash", "smash", "aerial", "getup", "special"]  # in Kind order
const FLIP_NAMES: PackedStringArray = ["F", "B", "POS"]  # in Flip order

enum Kind { JAB, TILT, DASH, SMASH, AERIAL, GETUP, SPECIAL }
enum Branch { ATTACK, SHIELD, GRAB, END }
enum Aim { STRAIGHT, UP, DOWN }  # Fighter.aim
enum Way { AHEAD, BACK, UP, DOWN }  # Move.throws
enum Flip { F, B, POS }

const NAME_KINDS: Array[int] = [Kind.JAB, Kind.JAB, Kind.JAB, Kind.TILT, Kind.TILT, Kind.TILT, Kind.DASH, Kind.SMASH,
	Kind.SMASH, Kind.SMASH, Kind.AERIAL, Kind.AERIAL, Kind.AERIAL, Kind.AERIAL, Kind.AERIAL, Kind.GETUP]  # by id
const WAY_NAMES: PackedStringArray = ["ahead", "back", "up", "down"]  # in Way order
const PLACE_NAMES: PackedStringArray = ["ground", "air"]  # "in": where an entry counts
const AIM_NAMES: PackedStringArray = ["straight", "up", "down"]  # in Aim order
const BRANCH_NAMES: PackedStringArray = ["attack", "shield", "grab", "end"]  # in Branch order
const NONE := Vector2i(1, 0)  # a frame window nothing is in
const TAGS: PackedStringArray = ["sweetspot", "sourspot", "late", "meteor", "back", "spirit"]  # MVP §3.1; spirit: a drawn animal strikes, not the weapon
const MAX_IDS := 63  # the stale queue keeps id + 1 in 6 bits (Combat.push_stale), so ids 0 to 62
## Not moves, but they go stale as moves do: the pummel and the four throws have the five ids after his last move's
## (`grab_id` on, in this order). They are in no list: `names` and `list` stay the moves alone.
const GRAB_NAMES: PackedStringArray = ["pummel", "throw_f", "throw_b", "throw_u", "throw_d"]

var list: Array[Move] = []  # by id, or empty; null for a special he does not have
var names := PackedStringArray(NAMES)  # by id: NAMES, then SPECIALS and his follow-ups when the file has "specials"
var has_specials := false  # a value, not a call: every fighter asks it several times a step
var has_windows := false   # some move of his has a "low", "safe" or "no_body" window
var has_close_in := false
var has_stop := false
var pets := false  # some thrown thing of his is alive: it runs back to him (Move.pet)
var soaks := false  # some blow of his soaks whom it hits (Hitbox.soak)
var taunt := 0  # the taunt's frames; 0 = none
var horns := -1  # the special that leaves a ghost warrior (Move.horns); -1 = none
var falcon := -1  # the special that throws his falcon (Move.falcon); -1 = none
var cools := false  # some special of his has a cooldown
var lifts := false  # some move of his has a "lift"
var sun := -1  # the special that sets off the full bar of a fighter who gathers the sun's power (Move.sun); -1 = he gathers none
var ledge_attack := -1  # LEDGE_ATTACK's id; -1 = none
var grab_id := NAMES.size()  # the pummel's stale id; throw k's (Fighter.grab_kind in THROW) is grab_id + 1 + k
var grab := Grab.new()  # the grab, pummel and throws: the file's "grab" section, else Ultimate's sword-fighter defaults
var errors := PackedStringArray()  # empty = good


class Move:
	var id: int
	var name: String
	var kind: int
	var len: int
	var iasa: int
	var iasa_hit := -1    # on a hit the move may end this soon (the whiff keeps iasa); -1 = iasa
	var charge := -1             # the frame a smash waits on while charging; -1 if none
	var lift := Vector3i.ZERO   # a blow on the ground: (first frame, last, px) of the arc that carries his body up with it
	var next := -1               # move id, -1 if none
	var next_from := -1          # after this jab hit a fighter or a shield
	var next_from_whiff := -1    # after a miss; equals next_from when the file has none
	var finish := -1             # a jab: it ends in this one, unless the next was called for
	var next_ways := PackedInt32Array()  # a special's `next` by the way the stick is held at the press, in Way order; empty = always `next`
	var landing_lag := 0
	var hop := Vector2i(-1, 0)   # an aerial: (frame, speed) of a spring up in it, once until he lands
	var shove := 0               # and how hard it pushes him along: v carries him v * v / 13800 px, over v / 27 frames
	var shove_bit := 0           # each such push has its own mark past Fighter.HOPPED
	var autocancel_before := 0
	var autocancel_from := 0
	var hitboxes: Array[Hitbox] = []  # file order: by id, then by first
	var movement: Array[Vector3i] = []  # (from, to, vx)
	var rise: Array[Vector2i] = []  # beside each movement entry: (vy, 1) if it sets vy
	var fuller: Array[Vector2i] = []  # beside each movement entry: what the longest hold adds to (vx, vy), a shorter one its share
	var move_aim: Array[int] = []  # -1 = every aim
	var move_in: Array[int] = []  # 0 = only on the ground, 1 = only in the air, -1 = both
	var steer: Array[int] = []  # the speed a full stick adds to vx, either way
	var steer_y: Array[int] = []  # and to vy
	var aim_frame := -1          # the stick is read once on this frame, into Fighter.aim; -1 = never
	var rehit := PackedInt32Array()  # on these frames it may hit everyone again
	var marks := false           # one of its hitboxes is "marked"
	var ticks := false           # it has an aim_frame or a rehit: Fighter._move_tick() has something to do
	var no_body := NONE          # his push body is off, on the ground and in the air
	var low := NONE              # his hurtboxes are the crouch's,
	var flat := false            # or, lower still, those of one who slides on the floor feet first
	var safe := NONE             # intangible
	var hold_at := -1            # specials: the frame it waits on while Special is held, `hold_max` frames at most
	var hold_max := 0
	var hold_go := -1            # held for all of hold_max, it goes on to this one instead of its own next frame
	var hold_keep := false       # held for all of hold_max he goes on holding it, no stronger, until he lets go
	var hold_shield := false     # the shield, the roll or the air dodge ends it, as they do before a whirl
	var hold_glide := 9999       # and so many frames of the hold `slow_fall` and `drift` count; held longer he falls and drifts as ever
	var whirl_to := -1           # specials: let go of, he whirls from the frame after hold_at to this one at most (Fighter._whirl); it costs a
	var whirl_len := PackedInt32Array()    # charge (Fighter.charges). For how many frames, at how much speed and with
	var whirl_speed := PackedInt32Array()  # which charge it is full: [let go of at once, full]
	var whirl_full := 0
	var whirl_stick := false     # he goes only as fast as the stick is held and looks the same way; never over an edge. Whom he strikes is his "drag"'s
	var whirl_air := 100         # % of that speed in the air
	var whirl_fall := 0          # the fastest he falls in it
	var whirl_lift := PackedInt32Array()   # a press in it: [the speed it lifts him at, frames it adds, how many count]
	var spent := -1              # without a charge the press starts this one instead
	var helpless := false        # specials: ending in the air it leaves him helpless
	var hit_frees := false       # and not even that if it struck a body
	var hold_lands := false      # specials: landing while he still holds it, it goes on on the ground for all its landing_lag
	var meet := NONE             # specials: on these frames the first foe within meet_reach px ahead of him takes him to frame meet_go: the cut
	var meet_reach := 0
	var meet_go := 0
	var drag_ahead := 0          # px before him where a "drag" keeps the struck one: on the blade. 0 = close beside him, as a whirl does
	var drag_pull := 0           # it pulls hard: this part of the way each frame, up and down with him, whom it struck on the ground too, never under the floor's edge. 0 = loosely, as a whirl
	var drag := NONE             # specials: on these frames he carries along whom he has struck, as a whirl does (Sim._drag_along)
	var again := false           # specials: begun a second time before he lands, its aim is DOWN: the weaker hitboxes
	var fresh := false           # specials: it gives him back at full strength the "again" it comes from, once before he lands
	var air_once := false        # specials: once until he lands, takes a ledge or is hit
	var aim_turn := false        # a back stick on aim_frame turns him round
	var next_attack := false     # an Attack press goes on to `next` too
	var next_waits := false      # specials: a press that came before next_from waits for it, however early
	var on_land := -1            # specials: landing in it starts this one
	var on_hit := -1             # specials: once it has struck a body, or slammed the one it holds, it goes on to this one,
	var on_block := -1           # and once only a shield, or a counter, has stopped it, to this one
	var air_len := 0             # specials: it ends here in the air; 0 = at iasa
	var helpless_drift := 100    # specials: % of his air speed in the helpless fall after it
	var ledge_front_from := -1   # specials: as ledge_from, but only a ledge he faces
	var ledge_from := -1         # specials: from this frame it takes a ledge, whichever way he moves
	var drift := 0               # specials: % of the air control between its movement entries
	var branch: Array[int] = [-1, -1, -1, -1]  # specials: the move Attack, Shield, Grab and its own end go on to, by Branch
	var branch_from := 0         # the presses count from this frame
	var counter := NONE          # specials: a blow from the front is caught here, and `answer` gives it back
	var answer := -1
	var answer_share := 0        # % of the blow, from answer_least to answer_most (tenths of a %)
	var answer_least := 0
	var answer_most := 0
	var pockets := false         # the counter takes thrown weapons only, and what it took stays in his sleeve (Fighter.sleeve):
	var full := -1               # until it is given back, or lost, his press starts this one instead
	var shot_at := -1            # specials: the frame `shot` leaves his hand at (shot_x, shot_y) px; it is a move of its
	var shot := -1               # own, whose hitboxes and movement (vx, vy) count the frames of its flight
	var shot_air := -1           # and this instead when he is off the floor (-1: the same)
	var shot_held := 0           # it leaves only if the move was held this many frames,
	var shot_long := -1          # held for shot_long_at frames or more it is this one that leaves instead: another beast of the hunt
	var shot_long_at := 0
	var shot_more := -1          # and flies so many more frames at the longest hold, its share at a shorter one (-1: one for each frame held)
	var shot_spares := false     # whom the move itself has struck, it passes by
	var shot_x := 0
	var shot_y := 0
	var shot_life := 0           # frames it flies, and as many more as he held the move
	var burst := -1              # a shot that falls, bounces and rolls (Sim._roll_bomb): it goes off as this one, touched or at the end of its life
	var bomb := PackedInt32Array()        # [fall, keep_up, keep_along, hops, slow, r]: sub-px a frame it falls faster; % of its speeds a bounce keeps;
	var throws: Array[Vector2i] = []      # bounces before it rolls; what the roll loses a frame; px. And its speeds, sub-px, by Way: the stick's as he lets go
	var any_way := false         # its movement "along" goes the stick's way, any of them, read once on the first frame of it
	var gone := NONE             # specials: there is nothing to see of him on these frames
	var throw_at := -1           # specials: its movement "along" goes one way, throw_angle degrees up, set on this frame, the first of it;
	var throw_angle := 0         # until then a floor under him does not end the move
	var throw_steer := false     # the tuning switch "steer": the stick tilts it, from throw_low to throw_high
	var throw_low := 0
	var throw_high := 0
	var chain := NONE            # specials: thrown up ahead on these frames, it bites a ledge in front of him within chain_reach px of his hand
	var chain_reach := 0         # (all of it after chain_out frames) and he goes on to chain_go. Whom it catches is a "seize" (Fighter._chain_bites)
	var chain_out := 1
	var chain_over := 24         # px his feet may be over the floor then
	var chain_go := -1
	var pull := NONE             # with a climb: still until the first frame, drawn in under the ledge by the second
	var wait := -1               # what the chain drew in from afar: he stands on this frame for Fighter.charge more
	var climb := -1              # specials: over the edge to stand Fighter.LINE_INSIDE in on this frame
	var hold_place := -1         # as move_in: where it can be held
	var branch_to := 999         # the last frame its branches' presses count
	var along: Array[int] = []   # beside each movement entry: a speed along Fighter.hook_angle, which the stick aims on its first frame
	var slow_fall := 0           # specials: the fastest he falls in it, the first time in the air
	var air := -1                # specials: started instead of this one when he is in the air
	var turn := -1               # specials: the frame he turns round on
	var turns := NONE            # specials: on these frames the stick the other way turns him round, as often as he likes
	var answer_stop := 0         # the counter only stops the blow: its giver freezes this long, he does not
	var drop := NONE             # specials, a rolling ball: in the air it goes round and round on these frames as long as there is a
	var drop_first := 0          # floor under it; from drop_first to drop.y a landing starts `on_land`, before and after it the move
	var drop_near := 0           # goes on. Falling fast within drop_near px of that floor its aim is DOWN: the harder hitboxes
	var drop_pull := 0           # over that floor it comes down by so much more speed each frame,
	var drop_fall := 0           # this much at most
	var bounce := 0              # specials: begun by such a landing, it leaves the floor at this speed,
	var bounce_hold := 0         # after this many frames on it
	var bounce_turn := 0         # and turns on from the drawing he landed in (Fighter.charge): the ball's round is so many frames,
	var bounce_open := 0         # and ends on this frame of the bounce
	var own_leap := false        # specials: he leaps in it himself, so off the ground too it keeps its own drawings, not those of its "_air"
	var air_wait := false        # specials: over in the air, he holds its last frame until he lands, and may only call his up special
	var ledge_up := 0            # specials: px higher than usual a ledge may be
	var edge := -1               # specials: at the end of a floor without ledges, the climb a ledge would have been
	var seize := NONE            # specials: it catches a fighter as a grab does, in seize_box: [x, y, x2, y2, r] px
	var seize_box := PackedInt32Array()
	var seize_air := PackedInt32Array()  # the same off the ground; empty: seize_box
	var seize_go := -1           # the special he goes on to, holding him
	var seize_marked := false    # it catches only whom hit_mask names: the one whose blow the counter took
	var seize_damage := 0        # tenths of a %
	var seize_shield := false    # it opens a raised shield
	var seize_below := false     # it also catches one who is lower than he is: a slow fall holds him up over him
	var seize_blows := false     # it catches with its own blows, whom they would strike, while he is over the main floor; who is not caught is struck
	var seize_beneath := false   # it catches only one right under him, all round, and never through the floor of the stage
	var seize_above := false     # it catches only one over him, all round, and he keeps looking the way he goes
	var seize_under := false     # it catches a fighter on a floor under him, all round, and he stands on that one's head
	var carry := NONE            # specials, holding a fighter: the frames that bring him in; he is let go on the last,
	var carry_damage := 0        # with this damage, tenths of a %
	var carry_at: Array[Vector3i] = []  # where to: [frame, px ahead of the way he faced at its start, px], the last on carry.y,
	var carry_inside := false   # and never over an edge of the main floor: where that is too near, all after the first point is so much nearer
	var carry_step := 0         # and until the first point at least so many px a frame ahead, never back
	var carry_hang := 0                 # or: until this frame the two draw together, one right under the other: the foe comes up, never down, or he goes up himself
	var carry_hits := PackedInt32Array()       # on these frames he strikes the one he holds,
	var carry_hit := 0                  # so hard, tenths of a %
	var slam := PackedInt32Array()      # and how he is launched there, as a throw's row: [0, 0, damage, angle, bkb, kbg]
	var slam_lag := 0                   # both freeze this long, if he is on a floor
	var stone_to := -1           # the carry is the Stepping Stone (Sim._stone): the boot lifts him until this frame
	var rungs := PackedInt32Array()  # specials: the press starts one of these, the next stronger one each time one has struck (Fighter.wake)
	var rung := false            # it is one of them
	var wall := NONE             # specials: on these frames every blow and shot, from any side, stops on his comrades' shields (Sim._wall_blow).
	var wall_least := 0          # Fighter.caught begins at this, tenths of a %, and takes wall_share % of each blow; at wall_most he goes on to
	var wall_most := 0           # wall_break. What an "answer" after it deals is what is in it
	var wall_share := 0
	var wall_break := -1
	var wall_walk := 0           # held, he walks at a full stick's speed, sub-px a frame
	var spikes := PackedInt32Array()  # an attack that throws caltrops: [frame, px ahead where they come down, frames they stay (Fighter.resting), damage, stun]
	var skewer := -1             # a shot: gathered in full, it goes on as this one with the foe it has run through on its point,
	var bears := false           # which bears him on until its first hitbox, that flings him off (Sim._on_the_point)
	var sun := -1                # specials: held, it fills his bar (Fighter.sun_bar); with the bar full the press starts this one instead
	var brakes := 100           # specials: % of its movement's speed that is left once it has struck somebody
	var jump_off := NONE         # specials: on these frames a jump gets him off: from the ground, or his air jump
	var horns := PackedInt32Array()  # specials: he leaves a ghost warrior where he stands (core/horns.gd), the row in Horns.Row order
	var calls := 0               # specials: on this frame his ghost warriors run to him
	var falcon := PackedInt32Array()  # specials: he throws his falcon (core/falcon.gd), the row in Falcon.Row order
	var herd := PackedInt32Array()  # specials, a run: on each of these frames one more buffalo runs beside him. They, and the ghosts he runs through,
	var leap := -1               # come along into the end of it (Fighter.charge, Horns.led). A jump on its branch frames starts this one
	var led := false             # it is such an end: its hitboxes' "held" is the herd that came along
	var cooldown := 0            # specials: frames after its end before he has it again, or another one with a cooldown (Fighter.cooling)
	var rest := 0                # the same with a counter of its own (Fighter.resting): it and a cooldown do not lock each other
	var rest_home := false       # off the stage it is his in spite of its rest: his way back
	var keeps_floor := false     # a shot that runs along the floor, and falls where there is none (Sim._step_shots)
	var stands := false          # a shot that stays where it rose: its first frame is 0, and when it is over he has nothing to catch
	var balls: Array[PackedInt32Array] = []  # a shot of balls in one straight throw each: [the frame it leaves, x, y px, vx, vy sub-px a
								 # frame]. Its first hitbox is a ball in flight, its second the burst (Sim._throw_balls)
	var pet := false             # a shot that is alive (Sim._step_pet): it has one of these:
	var home := -1               # its flight over, it goes on to this one,
	var cling := -1              # or, on a body it has struck, to this one,
	var scratches := PackedInt32Array()  # in which it rides him and scratches him on these frames,
	var scratch := 0             # so hard, tenths of a %;
	var scratch_more := 0        # so many times more when he threw it with all he could gather;
	var runs := Vector2i(-1, 0)  # and in this one, from its first frame at its second, sub-px a frame, it comes back to who threw it,
	var runs_up := false         # straight through the air, else along the floor
	var delay_at := -1           # a smash waits here while Attack is held, `delay_max` frames at most
	var delay_max := 0
	var stop := 0  # px from his middle to that of a foe before him where his step ends; 0 = it does not look (Sim._stop_short)
	var close_in := NONE  # (from, to): he and a fighter in front stop at Sim.PUSH_CLOSE, not chest to chest; none
	var guard := NONE            # on these frames his shield takes one blow of guard_most at most from the front, for half its damage, and the move goes on;
	var guard_most := 0          # his next blow with an `owed` hitbox within guard_owed frames is then OWED_MORE % harder (Fighter.resting counts them,
	var guard_all := false       # ... or any blow, from any side, for its whole damage,
	var guard_more := 0          # and this move's own blow is then so much harder, tenths of a %
	var guard_owed := 0          # so nobody has both a guard and a `rest`)
	var mirror := NONE           # on these frames its hitboxes turn round a thrown weapon they meet: it is his now (Sim._clank_shots)
	var armour_from := -1        # heavy armour on frames armour_from to armour_to (Combat.armoured); -1 if none
	var armour_to := -1
	var armour_kb := 0           # the knockback it takes unmoved; Combat.KB_CAP's 2500 is super armour


## The grab, its pummel and the four throws (research [04]). Frames are state_frame (Ultimate's frame minus 1),
## distances px in front of his centre (negative: behind), damage in tenths of a %, angles in degrees as a hitbox's
## (from his facing: a back throw is past 90).
class Grab:
	# stand, dash, pivot: [first, last, len, x, x2, y, r]. Marth's: 6/9/10 out, 34/42/37 long, 23/26/35 px reach.
	var boxes: Array[PackedInt32Array] = [PackedInt32Array([5, 6, 34, 8, 16, -17, 7]),
		PackedInt32Array([8, 9, 42, 8, 20, -15, 6]), PackedInt32Array([9, 10, 37, -8, -28, -15, 7])]
	var pummel := PackedInt32Array([13, 6, 210])  # [damage, len after its hitlag, hitlag %]: Marth's 1.3 %
	# forward, back, up, down: [release, len, damage, angle, bkb, kbg, his step's frame and px, he turns, px ahead of him where he lets go (0: as held)]. Marth's.
	var throws: Array[PackedInt32Array] = [PackedInt32Array([17, 34, 40, 50, 100, 50, -1, 0, 0, 0]),
		PackedInt32Array([18, 44, 40, 140, 80, 60, -1, 0, 0, 0]), PackedInt32Array([12, 44, 50, 93, 70, 102, -1, 0, 0, 0]),
		PackedInt32Array([19, 46, 40, 100, 95, 57, -1, 0, 0, 0])]


class Hitbox:
	var id: int                  # 0 to 7; the lowest wins; repeats for a late hit
	var first: int               # "from" in the file
	var last: int                # "to" in the file
	var x: int
	var y: int
	var r: int
	var x2: int                  # the second centre of a stretched hitbox; equal to x, y if none
	var y2: int
	var damage: int
	var angle: int
	var bkb: int
	var kbg: int
	var hitlag: int
	var flip: int                # Flip
	var tags := PackedStringArray()
	var place := -1              # as move_in
	var on := -1                 # as place, but the target's
	var marked := false          # it strikes only whom this move has cut before, body not shield, and once: the cuts that open
	var sticks := false          # it drives a man on the main floor into it (Fighter.stick)
	var held := Vector2i(0, 999)  # it is out only if the move was held this many frames
	var aim := -1                # it is out only with this Fighter.aim; -1 = always
	var set_kb := 0              # Ultimate's set knockback (Combat.hit_knockback); 0 = none
	var steady := false          # its base knockback and no more, whatever the match's launch rate: it is there to hold him
	var stun := 0                # frames he cannot act at least, however small the push: a chain's slow next blow finds him; 0 = by the push alone
	var plain := true            # no aim, place, hold or ancestor decides whether it is out: Fighter.box_on() is not asked
	var gain := false            # landing on a body it earns the coup
	var ghost := false           # it is out only in a smash the ancestor repeats
	var echo := 0                # tenths of a % the ancestor adds to it, Fighter.ECHO_LAG later
	var answer := false          # its damage is the blow he caught
	var apart := false           # not on his own arms (the ancestor, the vulture): it never clanks
	var sdi := 100               # SDI strength in hundredths (Ultimate's per-hitbox SDI multiplier)
	var push := 0                # the speed it pushes a raised shield away at, sub-pixels per frame; 0 = by its damage (Combat.shield_push)
	var guard := 0               # % more damage to a raised shield
	var pet := -1                # it is out only with his pet at hand (1), or away (0)
	var soak := 0                # frames it leaves him soaked
	var burn := 0                # frames one whom it finds soaked burns
	var floor_at := 0            # it is out only where his floor reaches this many px before him: a fire that runs along it; 0 = anywhere
	var grow := 0                # % bigger at a full charge, away from him: a blast stays at the muzzle
	var fuller := Vector2i(0, 1)  # (tenths of a %, frames): what holding the move for so many frames adds to its damage, a shorter hold its share
	var owed := false            # harder after his shield has taken a blow (Move.guard)
	var graze := false           # it hurts and no more: no push, no flinch
	var over := 0                # % more damage on one who already has more than 100 %; never on a shield


## Never crashes: a missing or broken file gives an empty list and the problem in `errors`.
static func from_file(path: String = PATH) -> Moves:
	var m := Moves.new()
	if not FileAccess.file_exists(path):
		m.errors.append("%s was not found." % path)
		return m
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		m.errors.append("%s, line %d: %s" % [path.get_file(), json.get_error_line() + 1, json.get_error_message()])
		return m
	if typeof(json.data) != TYPE_DICTIONARY:
		m.errors.append("%s is not a moves file." % path.get_file())
		return m
	return from_dict(json.data)


## The parsed JSON. Tests build theirs in code.
static func from_dict(data: Dictionary) -> Moves:
	var m := Moves.new()
	var moves: Variant = data.get("moves")
	if typeof(moves) != TYPE_DICTIONARY:
		m.errors.append("There is no \"moves\" list.")
		return m
	check_id_count(NAMES.size() + GRAB_NAMES.size(), m.errors)
	for key: Variant in moves:
		if not str(key).begins_with("_") and id_of(str(key)) < 0:
			m.errors.append("\"%s\" is not one of the %d moves (%s)." % [str(key), NAMES.size(), ", ".join(NAMES)])
	var specials: Variant = data.get("specials", {})
	if typeof(specials) != TYPE_DICTIONARY:
		m.errors.append("\"specials\" is not written as { ... }.")
		return m
	if data.has("taunt"):
		m.taunt = _num(data, "taunt", 1, 300, "taunt", m.errors)
	if not specials.is_empty():
		m.names.append_array(SPECIALS)
		for key: Variant in specials:
			if NAMES.has(str(key)):
				m.errors.append("\"%s\" in \"specials\" is the name of an attack." % str(key))
			elif not SPECIALS.has(str(key)) and not str(key).begins_with("_"):
				m.names.append(str(key))
		check_id_count(m.names.size() + GRAB_NAMES.size(), m.errors)
	m.grab_id = m.names.size()
	var found: Array[Move] = []
	for id in NAMES.size():
		if not moves.has(NAMES[id]):
			m.errors.append("%s is missing." % NAMES[id])
		elif typeof(moves[NAMES[id]]) != TYPE_DICTIONARY:
			m.errors.append("%s is not written as { ... }." % NAMES[id])
		else:
			found.append(_read_move(id, moves[NAMES[id]], m.errors, m.names))
	for id in range(NAMES.size() + SPECIALS.size(), m.names.size()):
		if m.names[id] == LEDGE_ATTACK:
			if specials[LEDGE_ATTACK] is Dictionary and not specials[LEDGE_ATTACK].has("climb"):
				m.errors.append("%s needs a \"climb\": the frame he stands on the stage." % LEDGE_ATTACK)
		elif not (specials.values() + moves.values()).any(func(d: Variant) -> bool: return d is Dictionary and _names_move(d, m.names[id])):
			m.errors.append("\"%s\" is not one of %s, and no special goes on to it." % [m.names[id], ", ".join(SPECIALS)])
	for id in range(NAMES.size(), m.names.size()):
		if not specials.has(m.names[id]):
			found.append(null)
		elif typeof(specials[m.names[id]]) != TYPE_DICTIONARY:
			m.errors.append("%s is not written as { ... }." % m.names[id])
		else:
			found.append(_read_move(id, specials[m.names[id]], m.errors, m.names))
	for mv in found:
		for to: int in ([mv.next, mv.finish, mv.home, mv.cling, mv.air, mv.edge, mv.seize_go, mv.on_land, mv.on_hit, mv.on_block, mv.answer, mv.full, mv.spent, mv.shot, mv.shot_air, mv.shot_long, mv.burst, mv.sun, mv.chain_go, mv.hold_go, mv.leap] + mv.branch + Array(mv.horns.slice(Horns.Row.STRIKE)) + Array(mv.falcon.slice(Falcon.Row.CALL)) + Array(mv.next_ways) if mv != null else []):
			if to >= 0 and to < found.size() and found[to] == null:
				m.errors.append("%s goes on to \"%s\", which he does not have." % [mv.name, m.names[to]])
	if data.has("grab"):
		_read_grab(m.grab, data.grab, m.errors)
	if m.errors.is_empty():
		m.list = found
		m.has_specials = found.size() > NAMES.size()
		m.ledge_attack = m.names.find(LEDGE_ATTACK)
		for mv in found:
			if mv != null and mv.sun >= 0:
				m.sun = mv.sun
			if mv != null and not mv.horns.is_empty():
				m.horns = mv.id
			if mv != null and not mv.falcon.is_empty():
				m.falcon = mv.id
			m.cools = m.cools or (mv != null and mv.cooldown > 0)
			m.lifts = m.lifts or (mv != null and mv.lift != Vector3i.ZERO)
			for to: int in (mv.rungs if mv != null else PackedInt32Array()):
				found[to].rung = true
		if found.any(func(mv: Move) -> bool: return mv != null and mv.guard != NONE) and found.any(func(mv: Move) -> bool: return mv != null and mv.rest > 0):
			m.errors.append("A fighter with a \"guard\" cannot have a \"rest\": both count in Fighter.resting.")
		if found.any(func(mv: Move) -> bool: return mv != null and not mv.spikes.is_empty()) and found.any(func(mv: Move) -> bool: return mv != null and (mv.guard != NONE or mv.rest > 0)):
			m.errors.append("A fighter with \"caltrops\" cannot have a \"guard\" or a \"rest\": all count in Fighter.resting.")
		_check_horns(m, found)
		_check_falcon(m, found)
		m.has_windows = found.any(func(mv: Move) -> bool: return mv != null and (mv.low != NONE or mv.safe != NONE or mv.no_body != NONE))
		for mv in found:
			if mv != null:
				m.pets = m.pets or mv.pet
				m.soaks = m.soaks or mv.hitboxes.any(func(h: Hitbox) -> bool: return h.soak > 0)
				for to: int in ([mv.next, mv.finish] if mv.kind == Kind.JAB else []):
					if to >= 0 and found[to].kind != Kind.JAB:
						m.errors.append("%s goes on to \"%s\", which is no jab." % [mv.name, found[to].name])
		if not m.errors.is_empty():
			m.list = []
		m.has_stop = found.any(func(mv: Move) -> bool: return mv != null and mv.stop > 0)
		m.has_close_in = found.any(func(mv: Move) -> bool: return mv != null and mv.close_in != NONE)
	return m


## The ghost warriors' own moves have what core/horns.gd reads, and nothing else of his uses the values they are kept in.
static func _check_horns(m: Moves, found: Array[Move]) -> void:
	if m.horns < 0:
		return
	var row: PackedInt32Array = found[m.horns].horns
	for k: int in [Horns.Row.STRIKE, Horns.Row.SPEAR, Horns.Row.SHUT]:
		var mv: Move = found[row[k]]
		if mv.hitboxes.is_empty() or (k == Horns.Row.SPEAR and mv.movement.is_empty()):
			m.errors.append("%s: the ghost warriors need a hitbox in it, and the spear a movement too." % mv.name)
		if k != Horns.Row.SHUT and mv.hitboxes.any(func(h: Hitbox) -> bool: return not h.apart):
			m.errors.append("%s: a ghost warrior's blow is \"apart\", or it takes his spear with it." % mv.name)
	if found.any(func(mv: Move) -> bool: return mv != null and (mv.guard != NONE or mv.rest > 0 or not mv.spikes.is_empty() or not mv.balls.is_empty() or not mv.bomb.is_empty()
			or mv.pet or mv.sun >= 0 or mv.chain != NONE or mv.hitboxes.any(func(h: Hitbox) -> bool: return h.soak > 0))):
		m.errors.append("A fighter with \"horns\" has no guard, rest, caltrops, balls, bomb, pet, sun, chain or soak: they are kept in the same values.")


## The falcon's blow and her call have what core/falcon.gd reads, and nothing else of his uses the values she is kept in.
static func _check_falcon(m: Moves, found: Array[Move]) -> void:
	if m.falcon < 0:
		return
	var row: PackedInt32Array = found[m.falcon].falcon
	var blow: Move = found[row[Falcon.Row.STRIKE]]
	if m.falcon != NAMES.size() or blow.hitboxes.is_empty() or not blow.hitboxes[0].apart or found[row[Falcon.Row.CALL]].calls <= found[row[Falcon.Row.CALL]].hold_at:
		m.errors.append("The falcon is thrown by nspecial, her blow has a hitbox that is \"apart\", and her call a \"calls\" after its hold.")
	if m.horns >= 0 or found.any(func(mv: Move) -> bool: return mv != null and (not mv.spikes.is_empty() or not mv.balls.is_empty() or not mv.bomb.is_empty()
			or mv.pet or mv.chain != NONE or mv.stone_to >= 0 or mv.pull != NONE)):
		m.errors.append("A fighter with a \"falcon\" has no horns, caltrops, balls, bomb, pet, chain, pull or stepping stone: they are kept in the same values.")


## A special's data names the move `who` somewhere: as its next, or in a part of it.
static func _names_move(d: Dictionary, who: String) -> bool:
	return d.values().any(func(v: Variant) -> bool: return (v is String and v == who) or (v is Dictionary and _names_move(v, who)))


const GRAB_KINDS: PackedStringArray = ["stand", "dash", "pivot"]
const THROW_DIRS: PackedStringArray = ["f", "b", "u", "d"]


## The "grab" section: every part it names replaces the default; a part it leaves out keeps it.
static func _read_grab(g: Grab, v: Variant, errors: PackedStringArray) -> void:
	if typeof(v) != TYPE_DICTIONARY:
		errors.append("grab is not written as { ... }.")
		return
	var d: Dictionary = v
	for k in GRAB_KINDS.size():
		var b: Variant = d.get(GRAB_KINDS[k])
		if b == null:
			continue
		var at := "grab.%s" % GRAB_KINDS[k]
		if typeof(b) != TYPE_DICTIONARY:
			errors.append("%s is not written as { ... }." % at)
			continue
		var length: int = _num(b, "len", 2, 120, at, errors)
		var first: int = _num(b, "from", 0, length - 1, at, errors)
		g.boxes[k] = PackedInt32Array([first, _num(b, "to", first, length - 1, at, errors), length,
			_num(b, "x", -100, 100, at, errors), _num(b, "x2", -100, 100, at, errors), _num(b, "y", -100, 0, at, errors),
			_num(b, "r", 1, 40, at, errors)])
	var pm: Variant = d.get("pummel")
	if typeof(pm) == TYPE_DICTIONARY:
		g.pummel = PackedInt32Array([_num(pm, "damage", 0, 200, "grab.pummel", errors), _num(pm, "len", 1, 60, "grab.pummel", errors),
			_num(pm, "hitlag", 0, 300, "grab.pummel", errors)])
	elif pm != null:
		errors.append("grab.pummel is not written as { ... }.")
	var th: Variant = d.get("throws", {})
	if typeof(th) != TYPE_DICTIONARY:
		errors.append("grab.throws is not written as { ... }.")
		return
	for k in THROW_DIRS.size():
		var w: Variant = th.get(THROW_DIRS[k])
		if w == null:
			continue
		var at := "grab.throws.%s" % THROW_DIRS[k]
		if typeof(w) != TYPE_DICTIONARY:
			errors.append("%s is not written as { ... }." % at)
			continue
		var length: int = _num(w, "len", 2, 120, at, errors)
		g.throws[k] = PackedInt32Array([_num(w, "release", 0, length - 1, at, errors), length,
			_num(w, "damage", 0, 400, at, errors), _num(w, "angle", 0, 361, at, errors), _num(w, "bkb", 0, 300, at, errors),
			_num(w, "kbg", 0, 300, at, errors), -1, 0, int(w.get("turn", false) == true), _num(w, "lets_go", -40, 40, at, errors) if w.has("lets_go") else 0])
		if typeof(w.get("step")) == TYPE_DICTIONARY:
			g.throws[k][6] = _num(w["step"], "at", 1, length - 1, at + ", step", errors)
			g.throws[k][7] = _num(w["step"], "x", -40, 40, at + ", step", errors)


## More ids than the stale queue's 6 bits hold would silently mix up staling: refuse them. `count`: his moves and
## the five of GRAB_NAMES.
static func check_id_count(count: int, errors: PackedStringArray) -> void:
	if count > MAX_IDS:
		errors.append("There are %d moves, but the stale queue holds ids for at most %d." % [count - GRAB_NAMES.size(), MAX_IDS - GRAB_NAMES.size()])


static func id_of(move_name: String) -> int:
	return NAMES.find(move_name)


func is_empty() -> bool:
	return list.is_empty()


func get_move(id: int) -> Move:
	return list[id] if id >= 0 and id < list.size() else null


static func _read_move(id: int, d: Dictionary, errors: PackedStringArray, all: PackedStringArray) -> Move:
	var mv := Move.new()
	mv.id = id
	mv.name = all[id]
	var kind: int = NAME_KINDS[id] if id < NAME_KINDS.size() else int(Kind.SPECIAL)
	if id >= NAMES.size() and str(d.get("kind", "")) == KIND_NAMES[Kind.JAB]:
		kind = Kind.JAB  # one more cut of a jab that goes on
	var at: String = mv.name
	var before: int = errors.size()
	mv.kind = KIND_NAMES.find(str(d.get("kind", "")))
	if mv.kind < 0:
		errors.append("%s: \"kind\" must be one of %s." % [at, ", ".join(KIND_NAMES)])
	elif mv.kind != kind:  # the kind sets landing lag, shieldstun and how it starts
		errors.append("%s: \"kind\" must be \"%s\"." % [at, KIND_NAMES[kind]])
	mv.len = _num(d, "len", 1, 300, at, errors)
	mv.iasa = _num(d, "iasa", 0, 300, at, errors)
	var boxes: Variant = d.get("hitboxes")
	if typeof(boxes) != TYPE_ARRAY or (boxes.is_empty() and kind != Kind.SPECIAL):
		errors.append("%s: \"hitboxes\" must be a list with at least one hitbox." % at)
	if errors.size() > before:
		return mv  # the rest is checked against len and the hitboxes
	var first_frame: int = mv.len
	var last_frame := 0
	for i in boxes.size():
		var h := _read_hitbox(boxes[i], mv.len, "%s, hitbox %d" % [at, i + 1], errors)
		if h == null:
			continue
		if not mv.hitboxes.is_empty():
			var p: Hitbox = mv.hitboxes.back()
			if h.id < p.id or (h.id == p.id and h.first < p.first):
				errors.append("%s, hitbox %d: the list must be in id order, and by \"from\" within one id." % [at, i + 1])
			elif mv.hitboxes.any(func(o: Hitbox) -> bool: return o.id == h.id and h.first <= o.last and o.first <= h.last and _together(o, h)):
				errors.append("%s, hitbox %d: two hitboxes with id %d cannot share a frame." % [at, i + 1, h.id])
		first_frame = mini(first_frame, h.first)
		last_frame = maxi(last_frame, h.last)
		mv.hitboxes.append(h)
	if mv.iasa <= last_frame or mv.iasa > mv.len:
		errors.append("%s: \"iasa\" is %d, but it must come after the last hitbox frame (%d) and be at most len (%d)."
				% [at, mv.iasa, last_frame, mv.len])
	# An earlier end on a hit would cut the later hitboxes for every other target.
	mv.iasa_hit = _num(d, "iasa_hit", last_frame + 1, mv.iasa, at, errors) if d.has("iasa_hit") else mv.iasa
	if d.has("charge"):
		if mv.kind != Kind.SMASH:
			errors.append("%s: only a smash has a \"charge\"." % at)
		mv.charge = _num(d, "charge", 0, first_frame - 1, at, errors)
	if d.has("next"):
		mv.next = all.find(str(d["next"]))
		if mv.next < 0:
			errors.append("%s: \"next\" is \"%s\", which is not a move." % [at, str(d["next"])])
		elif (mv.next >= NAMES.size()) != (kind == Kind.SPECIAL) and kind != Kind.TILT and kind != Kind.JAB:  # a tilt's may be a follow-up of his own, a jab's another jab
			errors.append("%s: \"next\" must be %s." % [at, "another special" if kind == Kind.SPECIAL else "an attack"])
		mv.next_attack = d.get("next_attack", false) == true
		mv.next_waits = d.get("next_waits", false) == true
		mv.next_from = _num(d, "next_from", 0, mv.iasa - 1, at, errors)
		mv.next_from_whiff = mv.next_from
		if d.has("next_from_whiff"):
			mv.next_from_whiff = _num(d, "next_from_whiff", mv.next_from, mv.iasa - 1, at, errors)
	elif d.has("next_from_whiff"):
		errors.append("%s: \"next_from_whiff\" needs a \"next\"." % at)
	if d.has("finish"):
		mv.finish = all.find(str(d["finish"]))
		if mv.finish < 0 or mv.next < 0 or mv.kind != Kind.JAB:
			errors.append("%s: a \"finish\" is a jab's, beside its \"next\"." % at)
	if mv.kind == Kind.AERIAL:
		mv.landing_lag = _num(d, "landing_lag", 1, 60, at, errors)
		mv.autocancel_before = _num(d, "autocancel_before", 0, mv.len, at, errors)
		mv.autocancel_from = _num(d, "autocancel_from", 0, mv.len, at, errors)
		if d.has("hop"):
			var hop: Dictionary = d["hop"] if typeof(d["hop"]) == TYPE_DICTIONARY else {}
			mv.hop = Vector2i(_num(hop, "at", 1, mv.len - 1, at + ", hop", errors), _num(hop, "vy", 0 if hop.has("vx") else 1, 1500, at + ", hop", errors) if hop.has("vy") or not hop.has("vx") else 0)
			if hop.has("vx"):
				mv.shove = _num(hop, "vx", -600, 600, at + ", hop", errors)
				mv.shove_bit = 1 + NAMES.find(mv.name) - NAMES.find("nair")
	elif d.has("lift"):
		var up: Dictionary = d["lift"] if typeof(d["lift"]) == TYPE_DICTIONARY else {}
		var first := _num(up, "from", maxi(mv.charge + 1, 0), mv.len - 2, at + ", lift", errors)
		mv.lift = Vector3i(first, _num(up, "to", first + 2, mv.len, at + ", lift", errors), _num(up, "px", 1, 30, at + ", lift", errors))
	if d.has("caltrops"):
		var c: Dictionary = d["caltrops"] if typeof(d["caltrops"]) == TYPE_DICTIONARY else {}
		for field: Array in [["at", 1, mv.len - 1], ["x", 0, 100], ["life", 1, 600], ["damage", 1, 100], ["stun", 1, 40]]:
			mv.spikes.append(_num(c, field[0], field[1], field[2], at + ", caltrops", errors))
	if mv.kind == Kind.DASH and d.has("on_hit"):
		mv.on_hit = _special_id(d, "on_hit", at, errors, all)
	if d.has("movement"):
		_read_movement(mv, d["movement"], errors)
	if d.has("aim_frame"):
		mv.aim_frame = _num(d, "aim_frame", 1, mv.len - 1, at, errors)
		mv.aim_turn = d.get("aim_turn", false) == true
	elif d.has("aim_turn"):
		errors.append("%s: \"aim_turn\" needs \"aim_frame\"." % at)
	for aimed in mv.move_aim:
		if aimed >= 0 and mv.aim_frame < 0:
			errors.append("%s: a movement entry has an \"aim\", but the move has no \"aim_frame\"." % at)
	for h in mv.hitboxes:
		if h.aim >= 0 and not d.has("drop") and not d.has("again") and (mv.aim_frame < 0 or h.first < mv.aim_frame):
			errors.append("%s: a hitbox has an \"aim\", so \"aim_frame\" must come first." % at)
	if d.has("rehit"):
		if typeof(d["rehit"]) != TYPE_ARRAY:
			errors.append("%s: \"rehit\" must be a list of frames." % at)
		else:
			for i in d["rehit"].size():
				mv.rehit.append(_num({"rehit": d["rehit"][i]}, "rehit", 1, mv.len - 1, at, errors))
	mv.ticks = mv.aim_frame >= 0 or not mv.rehit.is_empty()
	mv.marks = mv.hitboxes.any(func(h: Hitbox) -> bool: return h.marked)
	mv.no_body = _window(d, "no_body", mv.len, at, errors)
	mv.low = _window(d, "low", mv.len, at, errors)
	mv.flat = mv.low != NONE and d["low"].get("flat", false) == true
	mv.safe = _window(d, "safe", mv.len, at, errors)
	mv.mirror = _window(d, "mirror", mv.len, at, errors)
	mv.guard = _window(d, "guard", mv.len, at, errors)
	if mv.guard != NONE:
		mv.guard_all = d["guard"].get("all", false) == true
		if mv.guard_all:
			mv.guard_more = _num(d["guard"], "more", 0, 300, at + ", guard", errors)
		else:
			mv.guard_most = _num(d["guard"], "most", 1, 300, at + ", guard", errors)
			mv.guard_owed = _num(d["guard"], "owed", 1, 300, at + ", guard", errors)
	if kind == Kind.SPECIAL:
		_read_special(mv, d, at, errors, all)
	mv.close_in = _window(d, "close_in", mv.len, at, errors)
	if d.has("stop"):
		mv.stop = _num(d, "stop", 1, 200, at, errors)
	if d.has("delay"):
		if mv.kind != Kind.SMASH or typeof(d["delay"]) != TYPE_DICTIONARY:
			errors.append("%s: \"delay\" is a smash's, written as { ... }." % at)
		else:
			mv.delay_at = _num(d["delay"], "at", maxi(mv.charge + 1, 1), mv.len - 2, at + ", delay", errors)
			mv.delay_max = _num(d["delay"], "max", 1, 60, at + ", delay", errors)
			var on: int = mv.delay_at
			if on in mv.rehit or mv.hitboxes.any(func(h: Hitbox) -> bool: return on >= h.first and on <= h.last) or mv.movement.any(func(m: Vector3i) -> bool: return on >= m.x and on <= m.y):
				errors.append("%s: it hits or moves on the frame it is held back on (%d)." % [at, on])
	for h in mv.hitboxes:
		if (h.ghost or h.echo > 0) and mv.kind != Kind.SMASH:
			errors.append("%s: only a smash is repeated (\"ghost\", \"echo\")." % at)
	if d.has("armour"):
		var ar: Variant = d["armour"]
		if typeof(ar) != TYPE_DICTIONARY:
			errors.append("%s: \"armour\" is not written as { ... }." % at)
		else:
			mv.armour_from = _num(ar, "from", 0, mv.len - 1, at + ", armour", errors)
			mv.armour_to = _num(ar, "to", mv.armour_from, mv.len - 1, at + ", armour", errors)
			mv.armour_kb = _num(ar, "kb", 1, Combat.KB_CAP / 1000, at + ", armour", errors)
	return mv


## What only a special may have.
static func _read_special(mv: Move, d: Dictionary, at: String, errors: PackedStringArray, all: PackedStringArray) -> void:
	if d.has("next_ways"):
		if mv.next < 0 or typeof(d["next_ways"]) != TYPE_DICTIONARY:
			errors.append("%s: \"next_ways\" needs a \"next\", and is written as { ... }." % at)
		else:
			for way: String in WAY_NAMES:
				mv.next_ways.append(_special_id(d["next_ways"], way, at + ", next_ways", errors, all) if d["next_ways"].has(way) else mv.next)
	mv.helpless = d.get("helpless", false) == true
	mv.air_once = d.get("air_once", false) == true
	mv.again = d.get("again", false) == true
	mv.fresh = d.get("fresh", false) == true
	mv.hit_frees = d.get("hit_frees", false) == true
	mv.hold_lands = d.get("hold_lands", false) == true
	mv.drag = _window(d, "drag", mv.len, at, errors)
	if mv.drag != NONE and d["drag"].has("ahead"):
		mv.drag_ahead = _num(d["drag"], "ahead", 1, 40, at + ", drag", errors)
	if mv.drag != NONE and d["drag"].has("pull"):
		mv.drag_pull = _num(d["drag"], "pull", 1, 4, at + ", drag", errors)
	mv.meet = _window(d, "meet", mv.len, at, errors)
	if mv.meet != NONE:
		mv.meet_reach = _num(d["meet"], "reach", 1, 100, at + ", meet", errors)
		mv.meet_go = _num(d["meet"], "go", mv.meet.y + 1, mv.iasa - 1, at + ", meet", errors)
	if d.has("landing_lag"):  # without one it goes on when he lands
		mv.landing_lag = _num(d, "landing_lag", 1, 60, at, errors)
	elif mv.helpless:
		errors.append("%s: a helpless fall needs a \"landing_lag\"." % at)
	if d.has("ledge_from"):
		mv.ledge_from = _num(d, "ledge_from", 0, mv.len - 1, at, errors)
	if d.has("ledge_front_from"):
		mv.ledge_front_from = _num(d, "ledge_front_from", 0, mv.len - 1, at, errors)
	if d.has("helpless_drift"):
		mv.helpless_drift = _num(d, "helpless_drift", 0, 100, at, errors)
	if d.has("air_len"):
		mv.air_len = _num(d, "air_len", 1, mv.iasa, at, errors)
	if d.has("on_land"):
		mv.on_land = all.find(str(d["on_land"]))
		if mv.on_land < NAMES.size():
			errors.append("%s: \"on_land\" is \"%s\", which is not a special." % [at, str(d["on_land"])])
	for go: String in ["on_hit", "on_block"]:
		if d.has(go):
			mv.set(go, _special_id(d, go, at, errors, all))
	if d.has("drift"):
		mv.drift = _num(d, "drift", 0, 100, at, errors)
	mv.own_leap = d.get("own_leap", false) == true
	mv.air_wait = d.get("air_wait", false) == true
	mv.drop = _window(d, "drop", mv.len, at, errors)
	if mv.drop != NONE:
		mv.drop_first = _num(d["drop"], "first", 0, mv.drop.x, at + ", drop", errors)
		mv.drop_near = _num(d["drop"], "near", 0, 100, at + ", drop", errors)
		mv.drop_pull = _num(d["drop"], "pull", 1, 1000, at + ", drop", errors)
		mv.drop_fall = _num(d["drop"], "fall", 1, 3000, at + ", drop", errors)
		if mv.on_land < 0 or mv.drop.y >= mv.iasa - 1:
			errors.append("%s: a \"drop\" needs an \"on_land\", and an end after it." % at)
	if d.has("bounce"):
		if typeof(d["bounce"]) != TYPE_DICTIONARY:
			errors.append("%s: \"bounce\" is not written as { ... }." % at)
		else:
			mv.bounce = _num(d["bounce"], "up", 1, 2000, at + ", bounce", errors)
			mv.bounce_hold = _num(d["bounce"], "hold", 0, 10, at + ", bounce", errors)
			mv.bounce_turn = _num(d["bounce"], "turn", 1, 60, at + ", bounce", errors)
			mv.bounce_open = _num(d["bounce"], "open", mv.bounce_turn, mv.len - 1, at + ", bounce", errors)
	_read_parts(mv, d, at, errors, all)
	_read_pet(mv, d, at, errors, all)
	_read_ranks(mv, d, at, errors, all)
	_read_catch(mv, d, at, errors, all)
	_read_horns(mv, d, at, errors, all)
	if d.has("hold"):
		if typeof(d["hold"]) != TYPE_DICTIONARY:
			errors.append("%s: \"hold\" is not written as { ... }." % at)
		else:
			mv.hold_at = _num(d["hold"], "at", 0, mv.len - 2, at + ", hold", errors)
			mv.hold_max = _num(d["hold"], "max", 1, 1600, at + ", hold", errors)
			mv.hold_place = _read_place(d["hold"], at + ", hold", errors)
			mv.hold_keep = d["hold"].get("keep", false) == true
			mv.hold_shield = d["hold"].get("shield", false) == true
			if d["hold"].has("go"):
				mv.hold_go = _special_id(d["hold"], "go", at + ", hold", errors, all)
			if d["hold"].has("glide"):
				mv.hold_glide = _num(d["hold"], "glide", 0, mv.hold_max, at + ", hold", errors)
			var on: int = mv.hold_at  # it would go on, or come again, for the whole hold
			if (mv.movement.any(func(m: Vector3i) -> bool: return on >= m.x and on <= m.y) or (on >= mv.safe.x and on <= mv.safe.y)
					or on in mv.rehit or on == mv.aim_frame or mv.hitboxes.any(func(h: Hitbox) -> bool: return on >= h.first and on <= h.last)):
				errors.append("%s: it moves, hits, aims or is safe on the frame it is held on (%d)." % [at, on])
	if d.has("sun"):
		mv.sun = _special_id(d, "sun", at, errors, all)
		if mv.hold_at < 0:
			errors.append("%s: \"sun\" needs a \"hold\"." % at)
	if d.has("cooldown"):
		mv.cooldown = _num(d, "cooldown", 1, 600, at, errors)
	if d.has("rest"):
		mv.rest = _num(d, "rest", 1, 600, at, errors)
		mv.rest_home = d.get("rest_home", false) == true
	mv.stands = d.get("stands", false) == true
	mv.keeps_floor = d.get("keeps_floor", false) == true
	if d.has("balls"):
		_read_balls(mv, d["balls"], at, errors)
	if d.has("whirl"):
		if typeof(d["whirl"]) != TYPE_DICTIONARY or mv.hold_at < 0:
			errors.append("%s: \"whirl\" is written as { ... } and needs a \"hold\"." % at)
		else:
			var w: Dictionary = d["whirl"]
			var where := at + ", whirl"
			mv.whirl_to = _num(w, "to", mv.hold_at + 1, mv.iasa - 2, where, errors)
			mv.whirl_full = _num(w, "full", 1, mv.hold_max, where, errors)
			mv.whirl_len = PackedInt32Array([_num(w, "short", 1, 200, where, errors), _num(w, "long", 1, 200, where, errors)])
			mv.whirl_speed = PackedInt32Array([_num(w, "slow", 1, 1600, where, errors), _num(w, "fast", 1, 1600, where, errors)])
			mv.whirl_stick = w.get("stick", false) == true
			mv.whirl_air = _num(w, "air", 1, 100, where, errors)
			mv.whirl_fall = _num(w, "fall", 1, 900, where, errors)
			mv.whirl_lift = PackedInt32Array([_num(w, "lift", 1, 1600, where, errors), _num(w, "more", 0, 30, where, errors), _num(w, "lifts", 0, 9, where, errors)])
			if w.has("spent"):
				mv.spent = _special_id(w, "spent", where, errors, all)
			if maxi(mv.whirl_len[0], mv.whirl_len[1]) + mv.whirl_lift[1] * mv.whirl_lift[2] > mv.whirl_to - mv.hold_at:
				errors.append("%s: with every lift it lasts longer than to frame %d." % [where, mv.whirl_to])
	if mv.hold_at < 0 and not mv.pet and mv.skewer < 0 and mv.fuller.any(func(more: Vector2i) -> bool: return more != Vector2i.ZERO):
		errors.append("%s: a movement entry has a \"full_\" speed, but the move has no \"hold\"." % at)
	for h in mv.hitboxes:
		if mv.pet or mv.skewer >= 0 or mv.led:  # what he had gathered as he threw it (Sim.shot_boxes)
			continue
		if h.held != Vector2i(0, 999) and mv.hold_at < 0:
			errors.append("%s: a hitbox has \"held\", but the move has no \"hold\"." % at)
		elif h.held.x > maxi(mv.hold_max, 0):
			errors.append("%s: a hitbox is \"held\" from %d, longer than he can hold it." % [at, h.held.x])
	if mv.air_len > 0:
		var air: Array = mv.hitboxes.filter(func(h: Hitbox) -> bool: return h.place != 0)
		if mv.air_len <= mv.hold_at or (not air.is_empty() and air.all(func(h: Hitbox) -> bool: return h.first >= mv.air_len)):
			errors.append("%s: \"air_len\" ends it before it is held or hits." % at)
	if mv.on_land >= 0 and all[mv.on_land] == mv.name:
		errors.append("%s: \"on_land\" is the move itself." % at)
	for pair: Array in [["next_attack", "next"], ["next_waits", "next"], ["helpless_drift", "helpless"], ["hit_frees", "helpless"]]:
		if d.has(pair[0]) and not d.has(pair[1]):
			errors.append("%s: \"%s\" needs \"%s\"." % [at, pair[0], pair[1]])


## "balls": a list of [frame, x, y, vx, vy], in the order they leave. Sim keeps the frame each burst on in 6 bits.
static func _read_balls(mv: Move, list: Variant, at: String, errors: PackedStringArray) -> void:
	if typeof(list) != TYPE_ARRAY or list.is_empty() or list.size() > 8 or mv.len > 63 or not mv.stands or mv.hitboxes.size() != 2:
		errors.append("%s: \"balls\" are 1 to 8 rows in a shot that \"stands\", 63 frames at most, with two hitboxes: the ball and its burst." % at)
		return
	for row: Variant in list:
		if typeof(row) != TYPE_ARRAY or row.size() != 5 or not row.all(Tuning._whole):
			errors.append("%s: a ball is [frame, x, y, vx, vy], whole numbers." % at)
			return
		mv.balls.append(PackedInt32Array(row))
		if mv.balls.size() > 1 and mv.balls[-1][0] <= mv.balls[-2][0]:
			errors.append("%s: the balls must be in the order they leave." % at)


## The parts a special may have: branches, a counter, a thrown weapon, a throw of himself, a climb.
static func _read_parts(mv: Move, d: Dictionary, at: String, errors: PackedStringArray, all: PackedStringArray) -> void:
	for part: String in ["branch", "counter", "shot", "throw", "bomb"]:
		if d.has(part) and typeof(d[part]) != TYPE_DICTIONARY:
			errors.append("%s: \"%s\" is not written as { ... }." % [at, part])
			return
	if d.has("branch"):
		var b: Dictionary = d["branch"]
		mv.branch_from = _num(b, "from", 0, mv.iasa - 1, at + ", branch", errors)
		if b.has("to"):
			mv.branch_to = _num(b, "to", mv.branch_from, mv.iasa - 1, at + ", branch", errors)
		for k in BRANCH_NAMES.size():
			if b.has(BRANCH_NAMES[k]):
				mv.branch[k] = _special_id(b, BRANCH_NAMES[k], at + ", branch", errors, all)
	if d.has("counter"):
		var c: Dictionary = d["counter"]
		mv.counter = _window(d, "counter", mv.len, at, errors)
		mv.answer = _special_id(c, "answer", at + ", counter", errors, all)
		mv.answer_share = _num(c, "share", 1, 300, at + ", counter", errors)
		mv.answer_least = _num(c, "least", 0, 999, at + ", counter", errors)
		mv.answer_most = _num(c, "most", mv.answer_least, 999, at + ", counter", errors)
		if c.has("stop"):
			mv.answer_stop = _num(c, "stop", 1, 30, at + ", counter", errors)
		if c.has("full"):
			mv.pockets = true
			mv.full = _special_id(c, "full", at + ", counter", errors, all)
	if d.has("shot"):
		var s: Dictionary = d["shot"]
		mv.shot = _special_id(s, "move", at + ", shot", errors, all)
		if s.has("air"):
			mv.shot_air = _special_id(s, "air", at + ", shot", errors, all)
		mv.shot_at = _num(s, "at", mv.hold_at + 1, mv.iasa - 1, at + ", shot", errors)
		mv.shot_x = _num(s, "x", -100, 100, at + ", shot", errors)
		mv.shot_y = _num(s, "y", -100, 0, at + ", shot", errors)
		mv.shot_life = _num(s, "life", 1, 200, at + ", shot", errors)
		if s.has("held"):
			mv.shot_held = _num(s, "held", 0, mv.hold_max if mv.hold_at >= 0 else 600, at + ", shot", errors)
		if s.has("long"):
			mv.shot_long = _special_id(s, "long", at + ", shot", errors, all)
			mv.shot_long_at = _num(s, "long_at", 1, 120, at + ", shot", errors)
		if s.has("more"):
			mv.shot_more = _num(s, "more", 0, 200, at + ", shot", errors)
		mv.shot_spares = s.get("spares", false) == true
	if d.has("bomb"):
		var b: Dictionary = d["bomb"]
		mv.burst = _special_id(b, "burst", at + ", bomb", errors, all)
		for field: Array in [["fall", 1, 400], ["keep_up", 0, 100], ["keep_along", 0, 100], ["hops", 0, 20], ["slow", 0, 400], ["r", 1, 20]]:
			mv.bomb.append(_num(b, field[0], field[1], field[2], at + ", bomb", errors))
		for way in WAY_NAMES:
			var v: Variant = b.get(way)
			if typeof(v) != TYPE_ARRAY or v.size() != 2:
				errors.append("%s, bomb: \"%s\" must be [vx, vy]." % [at, way])
			else:
				mv.throws.append(Vector2i(clampi(int(v[0]), -2000, 2000), clampi(int(v[1]), -2000, 2000)))
	mv.gone = _window(d, "gone", mv.len, at, errors)
	mv.any_way = d.get("any_way", false) == true
	if mv.any_way and not mv.along.any(func(v: int) -> bool: return v > 0):
		errors.append("%s: \"any_way\" needs a movement \"along\"." % at)
	if d.has("throw"):
		var t: Dictionary = d["throw"]
		var flight: int = mv.along.find_custom(func(v: int) -> bool: return v > 0)
		if flight < 0:
			errors.append("%s: a \"throw\" needs a movement \"along\"." % at)
		else:
			mv.throw_at = mv.movement[flight].x
		mv.throw_low = _num(t, "low", 0, 90, at + ", throw", errors)
		mv.throw_high = _num(t, "high", mv.throw_low, 90, at + ", throw", errors)
		mv.throw_angle = _num(t, "angle", mv.throw_low, mv.throw_high, at + ", throw", errors)
		mv.throw_steer = t.get("steer", false) == true
	if d.has("climb"):
		mv.climb = _num(d, "climb", 1, mv.iasa - 1, at, errors)
	mv.pull = _window(d, "pull", mv.len, at, errors)
	if d.has("wait"):
		mv.wait = _num(d, "wait", 1, mv.iasa - 1, at, errors)
	if mv.pull != NONE and mv.pull.y >= mv.climb - 6:
		errors.append("%s: \"pull\" must be over before the climb's last frames." % at)
	mv.chain = _window(d, "chain", mv.len, at, errors)
	if mv.chain != NONE:
		var c: Dictionary = d["chain"]
		mv.chain_go = _special_id(c, "go", at + ", chain", errors, all)
		mv.chain_reach = _num(c, "reach", 1, 200, at + ", chain", errors)
		if c.has("over"):
			mv.chain_over = _num(c, "over", 0, 100, at + ", chain", errors)
		mv.chain_out = _num(c, "out", 1, 60, at + ", chain", errors)


## A shot that is alive: what it goes on to, its scratches, its way back.
static func _read_pet(mv: Move, d: Dictionary, at: String, errors: PackedStringArray, all: PackedStringArray) -> void:
	for go: String in ["home", "cling"]:
		if d.has(go):
			mv.set(go, _special_id(d, go, at, errors, all))
	if d.has("scratch"):
		var s: Variant = d["scratch"]
		if typeof(s) != TYPE_DICTIONARY or typeof(s.get("on")) != TYPE_ARRAY or s["on"].is_empty() or mv.home < 0:
			errors.append("%s: \"scratch\" is written as { \"on\": [frames], \"hit\" } and needs a \"home\"." % at)
		else:
			mv.scratch = _num(s, "hit", 1, 100, at + ", scratch", errors)
			if s.has("more"):
				mv.scratch_more = _num(s, "more", 1, 9, at + ", scratch", errors)
				if mv.hitboxes.is_empty() or mv.hitboxes[0].first <= int(s["on"][-1]):
					errors.append("%s: \"more\" scratches need a last blow after them." % at)
			for k in s["on"].size():
				mv.scratches.append(_num({"on": s["on"][k]}, "on", 1, mv.len - 1, at + ", scratch", errors))
	if d.has("runs"):
		if typeof(d["runs"]) != TYPE_DICTIONARY:
			errors.append("%s: \"runs\" is not written as { ... }." % at)
		else:
			mv.runs = Vector2i(_num(d["runs"], "from", 0, mv.len - 1, at + ", runs", errors), _num(d["runs"], "speed", 1, 4000, at + ", runs", errors))
			mv.runs_up = d["runs"].get("up", false) == true
	if mv.cling >= 0 and mv.home < 0:
		errors.append("%s: \"cling\" needs a \"home\"." % at)
	mv.pet = mv.home >= 0 or mv.runs.x >= 0


## The Legionary's: his standards, his comrades' shields, his javelin.
static func _read_ranks(mv: Move, d: Dictionary, at: String, errors: PackedStringArray, all: PackedStringArray) -> void:
	for part: String in ["rungs", "wall"]:
		if d.has(part) and typeof(d[part]) != TYPE_DICTIONARY:
			errors.append("%s: \"%s\" is not written as { ... }." % [at, part])
			return
	if d.has("rungs"):
		for field: String in d["rungs"]:
			mv.rungs.append(_special_id(d["rungs"], field, at + ", rungs", errors, all))
		if mv.rungs.is_empty() or mv.rungs.size() > Fighter.CHARGES:
			errors.append("%s: \"rungs\" are 1 to %d moves." % [at, Fighter.CHARGES])
	mv.wall = _window(d, "wall", mv.len, at, errors)
	if mv.wall != NONE:
		var w: Dictionary = d["wall"]
		mv.wall_least = _num(w, "least", 0, 999, at + ", wall", errors)
		mv.wall_most = _num(w, "most", mv.wall_least + 1, 999, at + ", wall", errors)
		mv.wall_share = _num(w, "share", 1, 300, at + ", wall", errors)
		mv.wall_walk = _num(w, "walk", 0, 1600, at + ", wall", errors)
		mv.wall_break = _special_id(w, "break", at + ", wall", errors, all)
	if d.has("skewer"):
		mv.skewer = _special_id(d, "skewer", at, errors, all)
	mv.bears = d.get("bears", false) == true
	if mv.bears and mv.hitboxes.is_empty():
		errors.append("%s: it \"bears\" a foe to its first hitbox, and has none." % at)


## The Impi's: his ghost warriors, and the herd that runs with him.
static func _read_horns(mv: Move, d: Dictionary, at: String, errors: PackedStringArray, all: PackedStringArray) -> void:
	if d.has("horns"):
		if typeof(d["horns"]) != TYPE_DICTIONARY or typeof(d.get("hold")) != TYPE_DICTIONARY or not d["hold"].has("go"):
			errors.append("%s: \"horns\" is written as { ... } and needs a \"hold\" that goes on to the call." % at)
			return
		var h: Dictionary = d["horns"]
		for field: Array in [["at", 1, mv.len - 1], ["life", 1, 500], ["rest", 0, 600], ["speed", 1, 4000], ["run", 1, 500], ["again", 4, 380]]:
			mv.horns.append(_num(h, field[0], field[1], field[2], at + ", horns", errors))
		for go: String in ["strike", "spear", "shut", "with"]:
			mv.horns.append(_special_id(h, go, at + ", horns", errors, all))
	if d.has("falcon"):
		if typeof(d["falcon"]) != TYPE_DICTIONARY:
			errors.append("%s: \"falcon\" is not written as { ... }." % at)
			return
		var b: Dictionary = d["falcon"]
		for field: Array in [["at", 1, mv.len - 1], ["life", 20, 500], ["rest", 1, 500], ["again", 1, 500], ["high", 20, 120], ["speed", 1, 4000], ["fold", 1, 60], ["stoop", 1, 8000]]:
			mv.falcon.append(_num(b, field[0], field[1], field[2], at + ", falcon", errors))
		for go: String in ["call", "strike"]:
			mv.falcon.append(_special_id(b, go, at + ", falcon", errors, all))
	if d.has("calls"):
		mv.calls = _num(d, "calls", 1, mv.len - 1, at, errors)
	mv.led = d.get("led", false) == true
	if d.has("leap"):
		mv.leap = _special_id(d, "leap", at, errors, all)
	if d.has("herd"):
		if typeof(d["herd"]) != TYPE_ARRAY or d["herd"].size() > 3:
			errors.append("%s: \"herd\" is a list of at most 3 frames." % at)
			return
		for v: Variant in d["herd"]:
			mv.herd.append(_num({"herd": v}, "herd", 1, mv.len - 1, at, errors))


## A catch that is not the grab, and what he does with the fighter he caught; the reach of a special that hooks a ledge.
static func _read_catch(mv: Move, d: Dictionary, at: String, errors: PackedStringArray, all: PackedStringArray) -> void:
	for pair: Array in [["slow_fall", 900], ["ledge_up", 60], ["turn", mv.len - 1]]:
		if d.has(pair[0]):
			mv.set(pair[0], _num(d, pair[0], 1, pair[1], at, errors))
	mv.turns = _window(d, "turns", mv.len, at, errors)
	mv.jump_off = _window(d, "jump_off", mv.len, at, errors)
	if d.has("brakes"):
		mv.brakes = _num(d, "brakes", 0, 100, at, errors)
	if mv.turns != NONE and (d.has("whirl") or mv.hitboxes.any(func(h: Hitbox) -> bool: return h.first <= mv.turns.y)):
		errors.append("%s: \"turns\" ends before it strikes, and a \"whirl\" turns by itself." % at)
	if d.has("edge"):
		mv.edge = _special_id(d, "edge", at, errors, all)
	if d.has("air"):
		mv.air = _special_id(d, "air", at, errors, all)
		if mv.air >= 0 and all[mv.air] == mv.name:
			errors.append("%s: \"air\" is the move itself." % at)
	mv.seize = _window(d, "seize", mv.len, at, errors)
	if mv.seize != NONE:
		var s: Dictionary = d["seize"]
		mv.seize_blows = s.get("blows", false) == true
		if not mv.seize_blows:
			for field: String in ["x", "y", "x2", "y2"]:
				mv.seize_box.append(_num(s, field, -200, 200, at + ", seize", errors))
			mv.seize_box.append(_num(s, "r", 1, 40, at + ", seize", errors))
			if s.has("air"):
				if typeof(s["air"]) != TYPE_ARRAY or s["air"].size() != 5 or not s["air"].all(func(v: Variant) -> bool: return Tuning._whole(v)) or int(s["air"][4]) < 1:
					errors.append("%s, seize: \"air\" must be [x, y, x2, y2, r] in whole numbers." % at)
				else:
					mv.seize_air = PackedInt32Array(s["air"])
		mv.seize_go = _special_id(s, "go", at + ", seize", errors, all)
		if s.has("damage"):
			mv.seize_damage = _num(s, "damage", 0, 300, at + ", seize", errors)
		mv.seize_shield = s.get("shield", false) == true
		mv.seize_marked = s.get("marked", false) == true
		mv.seize_below = s.get("below", false) == true
		mv.seize_under = s.get("under", false) == true
		mv.seize_beneath = s.get("beneath", false) == true
		mv.seize_above = s.get("above", false) == true
	mv.carry = _window(d, "carry", mv.iasa, at, errors)
	if mv.carry != NONE:
		var c: Dictionary = d["carry"]
		if c.has("damage"):
			mv.carry_damage = _num(c, "damage", 0, 300, at + ", carry", errors)
		if c.has("lift_to"):
			mv.stone_to = _num(c, "lift_to", mv.carry.y + 1, mv.iasa - 1, at + ", carry", errors)
		if int(c.has("lift_to")) + int(c.has("at")) + int(c.has("hang")) != 1:
			errors.append("%s, carry: it needs one of \"at\", \"lift_to\" and \"hang\"." % at)
		mv.carry_inside = c.get("inside", false) == true
		if c.has("step"):
			mv.carry_step = _num(c, "step", 1, 20, at + ", carry", errors)
		if c.has("hang"):
			mv.carry_hang = _num(c, "hang", mv.carry.x + 1, mv.carry.y, at + ", carry", errors)
		if c.has("hits"):
			mv.carry_hit = _num(c, "hit", 1, 300, at + ", carry", errors)
			for k: Variant in c["hits"]:
				if not _whole(k) or k < 1 or k >= mv.carry.y:
					errors.append("%s, carry: \"hits\" are frames before the last of it." % at)
				else:
					mv.carry_hits.append(int(k))
		if c.has("at"):
			_read_points(mv, c["at"], at + ", carry", errors)
		if c.has("slam") and typeof(c["slam"]) == TYPE_DICTIONARY:
			var w: Dictionary = c["slam"]
			var where := at + ", carry, slam"
			mv.slam = PackedInt32Array([0, 0, _num(w, "damage", 1, 300, where, errors), _num(w, "angle", 0, 361, where, errors),
				_num(w, "bkb", 0, 300, where, errors), _num(w, "kbg", 0, 300, where, errors)])
			mv.slam_lag = _num(w, "lag", 0, 30, where, errors)
		elif c.has("slam"):
			errors.append("%s, carry: \"slam\" is not written as { ... }." % at)


## A carry's "at": [frame, x, y] in whole numbers, one after the other in time, the last on the carry's last frame.
static func _read_points(mv: Move, v: Variant, at: String, errors: PackedStringArray) -> void:
	if typeof(v) != TYPE_ARRAY or v.is_empty():
		errors.append("%s: \"at\" must be a list of [frame, x, y]." % at)
		return
	var before: int = mv.carry.x - 1
	for p: Variant in v:
		if typeof(p) != TYPE_ARRAY or p.size() != 3 or p.any(func(k: Variant) -> bool: return (typeof(k) != TYPE_INT and typeof(k) != TYPE_FLOAT) or k != int(k)):
			errors.append("%s: \"at\" must be a list of [frame, x, y], whole numbers." % at)
			return
		if int(p[0]) <= before or absi(int(p[1])) > 120 or absi(int(p[2])) > 100:
			errors.append("%s: \"at\" goes back in time, or farther than 120 px ahead or 100 up." % at)
		before = int(p[0])
		mv.carry_at.append(Vector3i(int(p[0]), int(p[1]), int(p[2])))
	if before != mv.carry.y:
		errors.append("%s: the last point of \"at\" must be on frame %d." % [at, mv.carry.y])


static func _special_id(d: Dictionary, field: String, at: String, errors: PackedStringArray, all: PackedStringArray) -> int:
	var id: int = all.find(str(d.get(field, "")))
	if id < NAMES.size():
		errors.append("%s: \"%s\" is \"%s\", which is not a special." % [at, field, str(d.get(field, ""))])
		return -1
	return id


## A frame window {"from", "to"}, or NONE when the move has none.
static func _window(d: Dictionary, field: String, move_len: int, at: String, errors: PackedStringArray) -> Vector2i:
	if not d.has(field):
		return NONE
	if typeof(d[field]) != TYPE_DICTIONARY:
		errors.append("%s: \"%s\" is not written as { ... }." % [at, field])
		return NONE
	var from: int = _num(d[field], "from", 0, move_len - 1, "%s, %s" % [at, field], errors)
	return Vector2i(from, _num(d[field], "to", from, move_len - 1, "%s, %s" % [at, field], errors))


## Two hitboxes that can be out in the same use of a move: not for two aims, two places or two lengths of hold.
static func _together(a: Hitbox, b: Hitbox) -> bool:
	return ((a.aim < 0 or b.aim < 0 or a.aim == b.aim) and (a.place < 0 or b.place < 0 or a.place == b.place) and (a.pet < 0 or b.pet < 0 or a.pet == b.pet)
			and a.held.x <= b.held.y and b.held.x <= a.held.y)


## "in": -1 when it counts on the ground and in the air.
static func _read_place(d: Dictionary, at: String, errors: PackedStringArray) -> int:
	if not d.has("in"):
		return -1
	var place: int = PLACE_NAMES.find(str(d["in"]))
	if place < 0:
		errors.append("%s: \"in\" must be \"ground\" or \"air\"." % at)
	return place


## "aim": -1 when it is for every aim.
static func _read_aim(d: Dictionary, at: String, errors: PackedStringArray) -> int:
	if not d.has("aim"):
		return -1
	var aim: int = AIM_NAMES.find(str(d["aim"]))
	if aim < 0:
		errors.append("%s: \"aim\" must be one of %s." % [at, ", ".join(AIM_NAMES)])
	return aim


static func _read_hitbox(v: Variant, move_len: int, at: String, errors: PackedStringArray) -> Hitbox:
	if typeof(v) != TYPE_DICTIONARY:
		errors.append("%s is not written as { ... }." % at)
		return null
	var d: Dictionary = v
	var h := Hitbox.new()
	h.id = _num(d, "id", 0, 7, at, errors)
	h.first = _num(d, "from", 0, move_len - 1, at, errors)
	h.last = _num(d, "to", h.first, move_len - 1, at, errors)
	h.x = _num(d, "x", -200, 200, at, errors)
	h.y = _num(d, "y", -200, 200, at, errors)
	h.r = _num(d, "r", 1, 100, at, errors)
	h.x2 = h.x
	h.y2 = h.y
	if d.has("x2") != d.has("y2"):
		errors.append("%s: \"x2\" and \"y2\" come together, or not at all." % at)
	elif d.has("x2"):
		h.x2 = _num(d, "x2", -200, 200, at, errors)
		h.y2 = _num(d, "y2", -200, 200, at, errors)
		if h.x2 == h.x and h.y2 == h.y:
			errors.append("%s: \"x2\" and \"y2\" are the same point as \"x\" and \"y\"; leave them out." % at)
	h.damage = _num(d, "damage", 0, 999, at, errors)
	h.angle = _num(d, "angle", 0, 361, at, errors)
	if h.angle == 360:
		errors.append("%s: \"angle\" must be 0 to 359, or 361." % at)
	h.bkb = _num(d, "bkb", 0, 300, at, errors)
	h.kbg = _num(d, "kbg", 0, 300, at, errors)
	h.hitlag = _num(d, "hitlag", 0, 300, at, errors)
	h.flip = FLIP_NAMES.find(str(d.get("flip", "")))
	if h.flip < 0:
		errors.append("%s: \"flip\" must be \"F\", \"B\" or \"POS\"." % at)
	var tags: Variant = d.get("tags", [])
	if typeof(tags) != TYPE_ARRAY:
		errors.append("%s: \"tags\" must be a list of words." % at)
	else:
		for tag: Variant in tags:
			if not TAGS.has(str(tag)):  # a misspelt meteor would silently lose its effect
				errors.append("%s: \"%s\" is not a tag (%s)." % [at, str(tag), ", ".join(TAGS)])
			h.tags.append(str(tag))
	h.aim = _read_aim(d, at, errors)
	h.place = _read_place(d, at, errors)
	if d.has("held"):
		if typeof(d["held"]) != TYPE_DICTIONARY:
			errors.append("%s: \"held\" is not written as { ... }." % at)
		else:
			h.held.x = _num(d["held"], "from", 0, 600, at + ", held", errors)
			if d["held"].has("to"):
				h.held.y = _num(d["held"], "to", h.held.x, 999, at + ", held", errors)
	h.steady = d.get("steady", false) == true
	if d.has("stun"):
		h.stun = _num(d, "stun", 1, 60, at, errors)
	if d.has("set_kb"):
		h.set_kb = _num(d, "set_kb", 1, 300, at, errors)
	if d.has("sdi"):
		h.sdi = _num(d, "sdi", 0, 300, at, errors)
	if d.has("push"):
		h.push = _num(d, "push", 1, 1600, at, errors)
	if d.has("guard"):
		h.guard = _num(d, "guard", 1, 300, at, errors)
	if d.has("grow"):
		h.grow = _num(d, "grow", 1, 100, at, errors)
	if d.has("over"):
		h.over = _num(d, "over", 1, 100, at, errors)
	if d.has("soak"):
		h.soak = _num(d, "soak", 1, Fighter.WET_MAX, at, errors)
	if d.has("burn"):
		h.burn = _num(d, "burn", 1, Fighter.WET_MAX, at, errors)
	if d.has("pet"):
		h.pet = int(d["pet"] == true)
	if d.has("floor"):
		h.floor_at = _num(d, "floor", 1, 200, at, errors)
	h.gain = d.get("gain", false) == true
	h.owed = d.get("owed", false) == true
	if d.has("fuller"):
		if typeof(d["fuller"]) != TYPE_ARRAY or d["fuller"].size() != 2 or not d["fuller"].all(_whole) or d["fuller"][1] < 1:
			errors.append("%s: \"fuller\" is [tenths of a %%, frames], whole numbers." % at)
		else:
			h.fuller = Vector2i(d["fuller"][0], d["fuller"][1])
	h.ghost = d.get("ghost", false) == true
	h.answer = d.get("answer", false) == true
	h.apart = h.answer or h.ghost or d.get("apart", false) == true
	if d.has("on"):
		h.on = PLACE_NAMES.find(str(d["on"]))
		if h.on < 0:
			errors.append("%s: \"on\" must be \"ground\" or \"air\"." % at)
	h.marked = d.get("marked", false) == true
	h.sticks = d.get("sticks", false) == true
	h.graze = d.get("graze", false) == true
	if h.sticks and h.on != 0:
		errors.append("%s: \"sticks\" needs \"on\": \"ground\"." % at)
	h.plain = h.aim < 0 and h.pet < 0 and h.place < 0 and not h.ghost and h.held == Vector2i(0, 999)
	if d.has("echo"):
		h.echo = _num(d, "echo", 0, 200, at, errors)
	return h


static func _read_movement(mv: Move, v: Variant, errors: PackedStringArray) -> void:
	if typeof(v) != TYPE_ARRAY:
		errors.append("%s: \"movement\" must be a list." % mv.name)
		return
	for i in v.size():
		var at := "%s, movement %d" % [mv.name, i + 1]
		if typeof(v[i]) != TYPE_DICTIONARY:
			errors.append("%s is not written as { ... }." % at)
			continue
		var from := _num(v[i], "from", 0, mv.len - 1, at, errors)
		var to := _num(v[i], "to", from, mv.len - 1, at, errors)
		if mv.charge >= from and mv.charge <= to:  # he would slide for the whole charge
			errors.append("%s: it covers the charge frame (%d)." % [at, mv.charge])
		mv.movement.append(Vector3i(from, to, _num(v[i], "vx", -5000, 5000, at, errors)))
		mv.move_aim.append(_read_aim(v[i], at, errors))
		mv.move_in.append(_read_place(v[i], at, errors))
		mv.steer.append(_num(v[i], "steer", 0, 4000, at, errors) if v[i].has("steer") else 0)
		mv.steer_y.append(_num(v[i], "steer_y", 0, 4000, at, errors) if v[i].has("steer_y") else 0)
		if v[i].has("steer_y") and not v[i].has("vy"):
			errors.append("%s: \"steer_y\" is for an entry with a \"vy\"." % at)
		if mv.kind != Kind.SPECIAL and (v[i].has("steer") or v[i].has("in") or v[i].has("aim")):
			errors.append("%s: only a special's movement has \"steer\", \"in\" or \"aim\"." % at)
		mv.along.append(_num(v[i], "along", 1, 4000, at, errors) if v[i].has("along") else 0)
		if mv.kind != Kind.SPECIAL and v[i].has("along"):
			errors.append("%s: only a special's movement goes \"along\"." % at)
		mv.rise.append(Vector2i(_num(v[i], "vy", -4000, 4000, at, errors), 1) if v[i].has("vy") else Vector2i.ZERO)
		if v[i].has("vy") and mv.kind != Kind.SPECIAL:
			errors.append("%s: only a special has a \"vy\"." % at)
		mv.fuller.append(Vector2i(_num(v[i], "full_vx", -4000, 4000, at, errors) - mv.movement[-1].z if v[i].has("full_vx") else 0,
				_num(v[i], "full_vy", -4000, 4000, at, errors) - mv.rise[-1].x if v[i].has("full_vy") else 0))
		if (v[i].has("full_vx") or v[i].has("full_vy")) and not v[i].has("vy"):
			errors.append("%s: \"full_vx\" and \"full_vy\" are for an entry with a \"vy\"." % at)


## A whole number from d[field] within lo to hi. A problem goes in errors, naming the place and the field.
static func _num(d: Dictionary, field: String, lo: int, hi: int, at: String, errors: PackedStringArray) -> int:
	if not d.has(field):
		errors.append("%s: \"%s\" is missing." % [at, field])
		return lo
	var v: Variant = d[field]
	if not _whole(v):
		errors.append("%s: \"%s\" must be a whole number (it is %s)." % [at, field, str(v)])
		return lo
	var n := int(v)
	if n < lo or n > hi:
		errors.append("%s: \"%s\" is %d, but it must be %d to %d." % [at, field, n, lo, hi])
	return n


## JSON hands every number over as a float, also 150.
static func _whole(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or (typeof(v) == TYPE_FLOAT and v == int(v))
