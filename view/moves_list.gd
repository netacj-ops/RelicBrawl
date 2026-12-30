class_name MovesList
extends RefCounted
## A fighter's moves in words a player reads, made from his moves file (content/moves, core/moves.gd) and never typed
## by hand: a changed number or a new special shows here by itself. Only the way each move is entered is fixed, as
## it is the same for every fighter (MVP §2.3). view/moves_screen.gd shows the rows.

## The moves shown, in order, each with its action (view/bindings.gd) and how it is entered. Follow-ups (jab2, a
## special's second part) are told on the row of the move they follow.
const SHOWN: Array[Array] = [["jab1", "attack", ""], ["ftilt", "attack", "side"], ["utilt", "attack", "up"],
	["dtilt", "attack", "down"], ["dash_attack", "attack", "running"], ["fsmash", "smash", "side"],
	["usmash", "smash", "up"], ["dsmash", "smash", "down"], ["nair", "attack", "in the air"],
	["fair", "attack", "air, forward"], ["bair", "attack", "air, back"], ["uair", "attack", "air, up"],
	["dair", "attack", "air, down"], ["nspecial", "special", ""], ["sspecial", "special", "side"],
	["uspecial", "special", "up"], ["dspecial", "special", "down"]]
const THROWS: PackedStringArray = ["forward", "back", "up", "down"]  # Moves.Grab.throws' order
const BETWEEN := " · "


## Fighter `fighter`'s rows, each {move, action, input, facts}: `move` is the move's name in his files (his drawing's
## too), "" on a row that is no move; `action` the binding to show; `input` and `facts` the words. Empty for a fighter
## whose files cannot be read.
static func rows(fighter: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var def: Dictionary = Sim.fighter_def(fighter)
	if def.is_empty():
		return out
	var m: Moves = Moves.from_file(Sim.MOVES_DIR + String(def.moves) + ".json")
	if m.is_empty():
		return out
	for entry: Array in SHOWN:
		var id: int = m.names.find(entry[0])
		if id < 0 or id >= m.list.size() or m.list[id] == null:
			continue
		var words: String = Bindings.action_name(entry[1])
		out.append({"move": entry[0], "action": entry[1], "input": words if entry[2] == "" else "%s, %s" % [words, entry[2]],
			"facts": facts(m, m.list[id])})
	var throws := PackedStringArray()
	for k in mini(THROWS.size(), m.grab.throws.size()):
		throws.append("%s %s" % [THROWS[k], percent(m.grab.throws[k][2])])
	out.append({"move": "grab", "action": "grab", "input": "Grab, then a direction",
		"facts": "through a shield" + BETWEEN + "throws: " + ", ".join(throws)})
	if not m.has_specials:
		out.append({"move": "", "action": "special", "input": "Special", "facts": "none: he has no special moves"})
	return out


## Damage in the sim's tenths of a % as shown: "9%", "13.5%".
static func percent(tenths: int) -> String:
	return "%d%%" % (tenths / 10) if tenths % 10 == 0 else "%d.%d%%" % [tenths / 10, tenths % 10]


## What move `mv` of moves `m` does, from its data, in few words (the page is narrow): its damage (with the parts it
## goes on to), the frame it first hits on, "charge" for a smash that can be held, and whatever sets it apart.
static func facts(m: Moves, mv: Moves.Move) -> String:
	var parts: Array[Moves.Move] = [mv]
	var on: Moves.Move = m.list[mv.next] if mv.kind == Moves.Kind.SPECIAL and mv.next >= 0 else null
	while on != null and on.next >= 0 and not m.list[on.next] in parts:  # a chain, to its last blow
		on = m.list[on.next]
		parts.append(on)
	for to: int in [mv.next, mv.seize_go, mv.on_land, mv.answer, mv.shot] + mv.branch:
		if to >= 0 and to < m.list.size() and m.list[to] != null and not m.list[to] in parts:
			parts.append(m.list[to])
	var most := 0
	var least := 1 << 30
	var meteor := false
	for part in parts:
		for d: int in [part.seize_damage, part.carry_damage, part.slam[2] + part.carry_hit * part.carry_hits.size() if not part.slam.is_empty() else 0]:
			most = maxi(most, d)
		for h in part.hitboxes:
			most = maxi(most, h.damage)
			least = mini(least, h.damage)
			meteor = meteor or h.tags.has("meteor")
	var first := -1
	for h in mv.hitboxes:
		first = h.first if first < 0 else mini(first, h.first)
	var said := PackedStringArray()
	if mv.whirl_to >= 0:  # every small blow of a full one, and the last
		most += least * (1 + Array(mv.rehit).filter(func(at: int) -> bool: return at <= mv.hold_at + mv.whirl_len[1]).size())
	var ride: Moves.Move = m.list[m.list[mv.shot].cling] if mv.shot >= 0 and m.list[mv.shot].cling >= 0 else null
	if ride != null:  # his monkey: its touch, every scratch and its kick, let go at once and with all he can gather
		var kicks: Array = ride.hitboxes.map(func(h: Moves.Hitbox) -> int: return h.damage)
		least += ride.scratch * ride.scratches.size() + kicks.min()
		most += ride.scratch * (ride.scratches.size() + ride.scratch_more) + kicks.max()
	if mv.counter != Moves.NONE:
		said.append("counter: gives a blow caught from the front back at %d%%" % mv.answer_share)
	elif most > 0:
		said.append((percent(least) + ", " if ride != null else "") + ("up to " if parts.size() > 1 or least < most else "") + percent(most))
	if first >= 0:
		said.append("frame %d" % (first + 1))
	if mv.kind == Moves.Kind.JAB and mv.next >= 0:
		said.append("a chain of %d" % _chain(m, mv))
	if mv.charge >= 0:
		said.append("charge")
	if mv.hold_at >= 0:
		var gathers: bool = mv.shot >= 0 or mv.sun >= 0 or mv.whirl_to >= 0 or mv.hitboxes.any(func(h: Moves.Hitbox) -> bool: return h.held != Vector2i(0, 999))
		said.append("hold to charge" if gathers else "hold for more")
	if mv.whirl_to >= 0:
		said.append("steer the whirl, press again to rise" + BETWEEN + "%d in each life" % Fighter.CHARGES)
	if mv.kind == Moves.Kind.TILT and mv.next >= 0:
		said.append("press again when it lands")
	if mv.shot >= 0:
		said.append("throws his monkey" if m.list[mv.shot].pet else "held past half: a blade of light" if mv.shot_held > 0 else "throws his weapon")
	if mv.seize != Moves.NONE:
		said.append("comes down on a head, not on a shield" if mv.seize_under else "seizes one right under him" if mv.seize_beneath else "takes one in the air down with him" if mv.seize_blows else "catches like a grab" + (", shield or not" if mv.seize_shield else ""))
	if mv.drop != Moves.NONE:
		said.append("from the air a harder bounce")
	if mv.on_land >= 0:  # its landing, told only if it strikes softer
		var landing: int = m.list[mv.on_land].hitboxes.reduce(func(a: int, h: Moves.Hitbox) -> int: return maxi(a, h.damage), 0)
		if landing > 0 and landing < most:
			said.append("the landing " + percent(landing))
	if mv.throw_at >= 0:
		said.append("a vulture lifts him and throws him up and ahead")
	if mv.kind == Moves.Kind.SPECIAL and ["sweetspot", "sourspot"].all(func(tag: String) -> bool: return mv.hitboxes.any(func(h: Moves.Hitbox) -> bool: return h.tags.has(tag))):
		said.append("hardest with the tip")
	if meteor:
		said.append("spikes")
	if mv.armour_from >= 0:
		said.append("armoured")
	var then := PackedStringArray()
	for k in Moves.Branch.END:
		if mv.branch[k] >= 0:
			then.append(Moves.BRANCH_NAMES[k].capitalize())
	if not then.is_empty():
		said.append("then %s" % " or ".join(then))
	elif mv.kind == Moves.Kind.SPECIAL and mv.next >= 0:
		said.append("press again" if parts.all(func(part: Moves.Move) -> bool: return part.next_ways.is_empty()) else "press again, the last one any way")
	if mv.air >= 0:  # another move in the air, told only if it strikes harder or softer
		var there: int = m.list[mv.air].hitboxes.reduce(func(a: int, h: Moves.Hitbox) -> int: return maxi(a, h.damage), 0)
		if there > 0 and there != most:
			said.append("in the air " + percent(there))
	if mv.helpless:
		said.append("helpless after")
	elif mv.air_once:
		said.append("once in the air")
	return BETWEEN.join(said)


## How many blows a jab's chain has: itself and every `next` after it.
static func _chain(m: Moves, mv: Moves.Move) -> int:
	var n := 1
	var at: Moves.Move = mv
	var seen: Array[int] = [mv.id]
	while at.next >= 0 and not at.next in seen and at.next < m.list.size() and m.list[at.next] != null and n < Moves.NAMES.size():
		at = m.list[at.next]
		seen.append(at.id)
		n += 1
	return n


## The signs of the inputs player `p` has for `action`, as his device names them (["K"], ["Right button"]), `most` of
## them: his pad's if one is seated, else his keyboard's; none for a player with neither.
static func keys(p: int, action: String, most: int) -> PackedStringArray:
	var pad: bool = InputReader.has_pad(p)
	if not pad and p >= Bindings.KEYBOARDS:
		return PackedStringArray()
	var dev: Dictionary = Bindings.device(p, "pad" if pad else "keys")
	var binds: Dictionary = dev.binds
	if action == "jump" and binds.jump.is_empty() and dev.tap_jump and not pad:
		action = "up"  # up jumps
	var said := PackedStringArray()
	if action == "move":
		if pad and dev.left_stick:
			return PackedStringArray(["L stick"])
		if pad and Bindings.move_name(dev) == "D-pad":
			return PackedStringArray(["D-pad"])
		for side: Array in [binds.left, binds.right]:
			if not side.is_empty():
				said.append(Bindings.code_name(side[0], InputReader.seats[p] if pad else -1))
	elif not binds.get(action, []).is_empty():
		said = Bindings.codes_name(binds[action], " / ", InputReader.seats[p] if pad else -1).split(" / ").slice(0, most)
	elif pad and action == {"smash": "smash", "tilt": "attack", "special": "special"}.get(dev.right_stick, ""):
		said.append("R stick")
	for k in said.size():
		said[k] = said[k].replace(" bumper", "B").replace(" trigger", "T").replace("Numpad ", "Num ")
	return said
