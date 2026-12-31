class_name Poses
extends RefCounted
## Drawn poses that were in the files and never shown, and the small rules for showing them (the owner: no body is
## moved by script; these only pick which of his own drawings plays). Each has one switch here.
## - the entrance: a fighter who has a kneel-and-rise drawn (his "respawn") starts the match on one knee and stands up
##   under the countdown (view/main.gd _anim);
## - the second idle ("idle2": the Jarl smooths his hair, the Warchief shifts his tomahawks, the Shaolin twirls his staff) once every two idle loops;
## - the answer: a fighter picked on the select, and both on the versus splash, play that second idle once;
## - the defeat: everybody's "lose" behind the winner on the results screen (view/results_screen.gd).

const ENTRANCES: PackedStringArray = ["huscarl", "chief", "monk", "medjay", "jaguar", "celtic_champion", "pirate", "ronin"]  # who kneels (the Ronin: holds his sword up) and rises at the start; empty = nobody
const ENTRANCE_HOLD := 20  # frames on the knee before he rises
const IDLE2 := true  # the second idle in a fight
const ANSWER := true  # and as the answer to a pick and on the versus splash
const SWISH := {"monk": 22}  # the frame of his second idle his weapon is heard on, and
const SWISH_DB := -10.0  # quietly
## Sounds only he has on a pose outside his moves: [frame, slot, dB]. The Ronin looks along his blade; he flicks it clean and puts it away.
const HEARD := {"ronin/idle2": [[51, "edge_hum", -12.0]], "ronin/victory": [[13, "swing_light", -4.0], [41, "sheathe", 0.0]],
	"immortal/victory": [[4, "cloak", 4.0], [20, "shield_set", 4.0], [44, "rest", 4.0]], "immortal/idle2": [[30, "rim_stroke", 3.0]],
	"han_vanguard/victory": [[4, "gear", 0.0], [9, "jingle", -4.0]], "han_vanguard/idle2": [[16, "jingle", -12.0]],
	"legionary/victory": [[4, "sheathe", 5.0], [34, "shield_set", 4.0], [46, "gear", 3.0]], "legionary/idle2": [[6, "gear", 2.0]]}
const DEFEAT := true  # the beaten ones' pose on the results
const GROUNDED_VICTORY := true  # a winner in the air keeps his own drawing; false: he stands in his victory pose wherever he is


## The entrance of a fighter who has stood idle since the match began: ["respawn", frame] while he kneels and rises,
## else [] with `t` as it was. `rise`: the length of his "respawn". After it his idle starts on its first drawing:
## idle_shift() is what to take off his idle's clock until he first moves.
static func entrance(fighter: String, t: int, rise: int) -> Array:
	if not fighter in ENTRANCES or t >= ENTRANCE_HOLD + rise:
		return []
	return ["respawn", maxi(t - ENTRANCE_HOLD, 0)]


static func idle_shift(fighter: String, rise: int) -> int:
	return ENTRANCE_HOLD + rise if fighter in ENTRANCES else 0


## The second idle's frame at idle frame `t`, or -1 while the first plays: once at the end of every second loop (a long one: rarer) of
## the idle (`idle_len` frames), ending as that loop does, so the idle picks up on its first drawing.
static func idle2_frame(t: int, idle_len: int, idle2_len: int) -> int:
	if not IDLE2 or idle_len <= 0 or idle2_len <= 0:
		return -1
	var all: int = idle_len * (2 if idle2_len < idle_len * 2 else idle2_len / idle_len + 3)
	var p: int = posmod(t, all) - (all - idle2_len)
	return p if p >= 0 else -1


## How he stands outside a fight. Blackbeard's idle holds up a fist for the monkey, and only a fight has one.
static func stand(f: FramePlayer) -> String:
	return "idle_away" if f.anims.has("idle_away") else "idle"


## A preview's answer: `since` frames after his pick (or the splash's slam) he plays his second idle once, if he has
## one drawn; before it, after it and without one, his idle at `t`.
static func answer(f: FramePlayer, since: int, t: int) -> void:
	if ANSWER and since >= 0 and stand(f) == "idle" and f.anims.has("idle2") and since < int(f.anims["idle2"].len) and f.play("idle2", since):
		if since == SWISH.get(f.warrior, -1):
			Sfx.ui("whiff_light_0", SWISH_DB)
		return
	f.play(stand(f), t)
