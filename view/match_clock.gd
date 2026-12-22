class_name MatchClock
extends RefCounted
## The match clock (core/sim.gd time_frames): the stage select's TIME pick, the limit it gives the sim, and the clock
## the HUD shows top centre. The sim only knows a frame to stop on; minutes and seconds are the view's.

const CLOCK := true  # false: no TIME picker and no clock, every match is untimed as before
const MINUTES: PackedInt32Array = [0, 3, 5, 8]  # the picker's steps; 0 = off
const LOW := 10  # the clock turns gold for its last seconds
const FINAL := 5  # its last seconds are counted mid-screen, as the start is (view/hud.gd); 0: they are not

static var minutes := 0  # the last pick, kept for the next match as the stocks are (view/main.gd)


## The sim's limit for a match of `mins` minutes: its fighting time and the countdown before GO, which `frame` counts too.
static func frames(mins: int) -> int:
	return mins * 3600 + Sim.START_COUNT - Sim.GO_FRAMES if CLOCK and mins > 0 else 0


## The pick after `mins`, `d` steps along MINUTES, round and round.
static func step(mins: int, d: int) -> int:
	return MINUTES[posmod(maxi(MINUTES.find(mins), 0) + d, MINUTES.size())]


## The picker's words: "TIME  off", "TIME  3:00".
static func label(mins: int) -> String:
	return "TIME  %d:00" % mins if mins > 0 else "TIME  off"


## Whole seconds left, counted up so 0 shows only when the time is out; -1 for a match without a limit. It holds
## through the countdown, as nobody fights yet.
static func seconds_left(sim: Sim) -> int:
	if sim == null or sim.time_frames <= 0:
		return -1
	var left: int = maxi(sim.time_frames - maxi(sim.frame, Sim.START_COUNT - Sim.GO_FRAMES), 0)
	return (left + 59) / 60


## The last FINAL seconds as the HUD counts them: ["5", age] down to ["1", age], `age` the sim frames that numeral has
## shown, 60 each; ["", 0] before them, once the time is out, and for a match without a limit.
static func final_count(sim: Sim) -> Array:
	var left: int = sim.time_frames - sim.frame if sim != null and sim.time_frames > 0 else 0
	if left <= 0 or left > FINAL * 60 or sim.frame < Sim.START_COUNT - Sim.GO_FRAMES:
		return ["", 0]
	return [str((left + 59) / 60), (FINAL * 60 - left) % 60]


## "4:59", or "" for a match without a limit.
static func text(sim: Sim) -> String:
	var s: int = seconds_left(sim)
	return "%d:%02d" % [s / 60, s % 60] if s >= 0 else ""
