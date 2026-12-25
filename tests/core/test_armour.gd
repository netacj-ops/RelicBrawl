extends GutTest
## Super armour by weight (the owner, 2026-12-24: "the heavier of the characters should have a lot more super armor"): a slow
## ground move of a heavy fighter takes a blow unmoved up to so much knockback; 2500 is all of it. Lightest first.

const TABLE := {
	"shinobi": {}, "monk": {},
	"ronin": {"fsmash": 40},
	"chief": {"fsmash": 80}, "medjay": {"fsmash": 80},
	"gladiator": {"fsmash": 80, "usmash": 80}, "celtic_champion": {"fsmash": 80, "usmash": 80},
	"huscarl": {"fsmash": 2500, "usmash": 2500, "dsmash": 110, "ftilt": 80, "dash_attack": 80},
	"jaguar": {"fsmash": 2500, "usmash": 2500, "dsmash": 110, "ftilt": 80, "dash_attack": 80},
	"knight": {"fsmash": 2500, "usmash": 2500, "dsmash": 2500, "ftilt": 110, "dash_attack": 110}}
const SLOW: PackedStringArray = ["fsmash", "usmash", "dsmash", "ftilt", "dash_attack"]


func _moves(who: String) -> Moves:
	return Moves.from_file(Sim.MOVES_DIR + String(Sim.fighter_def(who).moves) + ".json")


func test_the_table() -> void:
	for who: String in TABLE:
		var m: Moves = _moves(who)
		assert_eq(m.errors, PackedStringArray(), who)
		for move in SLOW:
			var mv: Moves.Move = m.get_move(Moves.id_of(move))
			assert_eq(mv.armour_kb, int(TABLE[who].get(move, 0)), "%s %s" % [who, move])
			if mv.armour_kb == 0:
				continue
			var first: int = mv.hitboxes[0].first
			for h in mv.hitboxes:
				first = mini(first, h.first)
			assert_between(mv.armour_from, mv.charge + 1 if mv.kind == Moves.Kind.SMASH else 1, first - 1, "%s %s: not while he charges, and before it strikes" % [who, move])
			assert_between(mv.armour_to, first, mv.len - 1, "%s %s: until it has struck" % [who, move])


## Nobody has more than a heavier fighter.
func test_the_heavier_the_more() -> void:
	var was := {}
	var was_weight := 0
	for who: String in TABLE:
		var weight: int = int(Sim.fighter_def(who).tuning.get("weight", 100))
		assert_true(weight >= was_weight, "%s stands in the order of weight" % who)
		was_weight = weight
		for move in SLOW:
			assert_true(int(TABLE[who].get(move, 0)) >= int(was.get(move, 0)), "%s %s" % [who, move])
		was = TABLE[who]
