class_name Profile
## A player's profile, kept on this device alone with his numbers (view/records.gd): a name is a profile (view/player_names.gd), the
## first player's is the one the Archive shows (view/profile_screen.gd). It has a silent key of its own, made when it is
## first needed and told to nobody, the title and card he wears, his colour for each fighter and, if he pins one, his best fighter.
## card() is what the others see of it, and all that leaves this device; checked() is the only way one gets in. View only.

const SHOWN := 3  # titles he can show off on his page
const LOOKS: PackedStringArray = ["Everyone", "My room", "Nobody"]  # who may look at his page
const PLAIN := ""  # the card of who has picked none: dark cloth without a picture, none of CARDS
const DRAWN := "as drawn"  # a colour's name: none
const WERE_FREE: PackedStringArray = ["longships", "camp", "rain_banners", "causeway"]  # an older page wears them unearned
const CARDS := {  # id: [its name, the map its strip is cut from until it has a picture of its own (tools/art/ui/card_strips.py)]; each given by a feat (content/feats.json)
	"longships": ["Longships at Dawn", "fjord"],
	"camp": ["Camp on the Steppe", "steppe"],
	"rain_banners": ["Banners in the Rain", "causeway"],
	"causeway": ["The Drowned Causeway", "causeway"],
	"fjord": ["Under the Ice", "fjord"],
	"temple": ["Steps of the Sun", "temple"],
	"castle": ["Blossoms on the Moat", "castle"],
	"swamp": ["Lights in the Marsh", "swamp"],
	"citadel": ["City of Lamps", "citadel"],
	"cloudstep": ["Above the Clouds", "cloudstep"],
	"oldstones": ["The Old Stones", "oldstones"],
	"quay": ["Smugglers' Landing", "quay"],
	"hohenwerfen": ["The Winter Pass", "hohenwerfen"],
	"malbork": ["The Red Fortress", "malbork"],
	"harlech": ["The Sea Castle", "harlech"],
	"triumph": ["The Triumph Road", "colosseum"],
	"throne": ["The Empty Throne", "temple"],
	"signal_fires": ["Signal Fires", "harlech"],
	"shield_wall": ["Shield Wall", "oldstones"],
	"falcons": ["Falcons over the Field", "steppe"],
	"hall_of_arms": ["Hall of Arms", "malbork"],
	"evening_field": ["Evening after Battle", "grove"],
	"ravens": ["The Ravens' Field", "swamp"],
	"oath_ring": ["The Oath Ring", "hotgates"],
	"b_knight": ["The Vigil", "montsaintmichel"],
	"b_chief": ["The War Pony", "steppe"],
	"b_huscarl": ["The Dragon Prow", "fjord"],
	"b_monk": ["Ten Thousand Blows", "cloudstep"],
	"b_shinobi": ["No Moon", "castle"],
	"b_medjay": ["The River Watch", "pyramid"],
	"b_jaguar": ["Eyes in the Leaves", "grove"],
	"b_celtic_champion": ["The Cairn", "oldstones"],
	"b_pirate": ["Dead Man's Share", "quay"],
	"b_ronin": ["The Last Master", "castle"],
	"b_han_vanguard": ["The Ten Thousand Li", "steppe"],
	"b_immortal": ["The Glazed Wall", "citadel"],
	"b_legionary": ["The Eagle", "colosseum"],
	"b_impi": ["The Horns of the Buffalo", "grove"],
	"labyrinth": ["The Labyrinth", "pyramid"],
	"honor": ["Blood on the Gauntlet", "causeway"],
}


static var rating := -1  # the first player's MMR as our server last said it, -1: none known


## The profile seat `i` of this computer plays under, "" none: only the first player has one without a name.
static func name_of(i := 0) -> String:
	var name: String = PlayerNames.list[i] if i < PlayerNames.list.size() else ""
	return name if Records.named(name) else (Records.NOBODY if i == 0 else "")


## It, to be read only: a new player's if nothing is kept.
static func look(name: String) -> Dictionary:
	var p: Dictionary = (Records.read()["players"].get(name, {}) as Dictionary).duplicate()
	p.merge(Records.fresh())
	return p


## One line of profile `name` written: `part` of Records.fresh() that is the player's own choice.
static func put(name: String, part: String, to: Variant) -> void:
	var p: Dictionary = Records.entry(name, name == name_of())
	if not p.is_empty():
		p[part] = to
		Records.save_file()


## He is called `to` from now on and keeps all he has. False: somebody on this device is, or it is no name.
static func rename(from: String, to: String) -> bool:
	var all: Dictionary = Records.read()["players"]
	if not Records.named(to) or all.has(to) or Records.entry(from).is_empty():
		return false
	all[to] = all[from]
	all.erase(from)
	Records.save_file()
	SquireKeep.moved(from, to)
	return true


## The titles he may wear, by their feats' ids.
static func titles() -> PackedStringArray:
	var out := PackedStringArray()
	for f in Records.feats():
		if f.has("title") and Records.done(f["id"]):
			out.append(f["id"])
	return out


## The cards he may show: those of feats done.
static func cards() -> PackedStringArray:
	var out := PackedStringArray()
	for f in Records.feats():
		if f.has("card") and Records.done(f["id"]):
			out.append(f["card"])
	return out


## The feats done since he last looked through the titles ("title") or the cards ("card").
static func news(part: String) -> Array:
	var since: Array = Records.read()["feats"].slice(int(look(name_of())["looked"].get(part, 0)))
	return Records.feats().filter(func(f: Dictionary) -> bool: return f.has(part) and f["id"] in since).map(func(f: Dictionary) -> String: return f["id"])


## The fighter he pinned, else the one with the most wins, then the most matches; "" before his first match.
static func best(p: Dictionary) -> String:
	var known: PackedStringArray = Sim.fighter_list()
	if p["pin"] in known:
		return p["pin"]
	var top := ""
	var most := -1
	for id in known:
		var f: Dictionary = p["fighters"].get(id, {})
		var much: int = int(f.get("wins", 0)) * (Records.TOP + 1) + int(f.get("matches", 0))
		if much > maxi(most, 0):
			top = id
			most = much
	return top


## The names of `fighter`'s colours, by their numbers (FighterSelect.alts): kept by name, so a colour more or less moves nobody's.
static func colours(fighter: String) -> PackedStringArray:
	var all: Dictionary = FighterSelect._main().ALTS
	return PackedStringArray([DRAWN]) + PackedStringArray(all[fighter].dyes if all.has(fighter) else [])


## The colour profile `name` keeps for `fighter`, `or_else` if none.
static func colour(name: String, fighter: String, or_else := 0) -> int:
	var at: int = colours(fighter).find(look(name)["colours"].get(fighter, ""))
	return at if at >= 0 else or_else


static func keep_colour(name: String, fighter: String, c: int) -> void:
	if name == "" or Records.path == "" or c < 0 or c >= colours(fighter).size():
		return
	var worn: Dictionary = look(name)["colours"].duplicate()
	worn[fighter] = colours(fighter)[c]
	put(name, "colours", worn)


## All of profile `name` that a copy of it elsewhere needs, without its key and what the account keeps of itself.
static func to_copy(name: String) -> Dictionary:
	var out: Dictionary = look(name).duplicate(true)
	out.erase("key")
	out.erase("account")
	out.erase("career")  # these two stay on this device, and with them every name of somebody else
	out.erase("friends")
	out.erase("looked")
	return {"profile": out, "ladder": Records.read()["ladder"].duplicate(true), "feats": Records.read()["feats"].duplicate()}


## A copy (to_copy()'s, from anywhere) into profile `name`: each value is checked, no number gets lower and nothing done is lost.
## What he chose here stays; what he has not chosen here comes from the copy.
static func merge(name: String, raw: Variant) -> bool:
	var d: Dictionary = raw if raw is Dictionary else {}
	var got: Dictionary = Records.clean({"players": {name: d.get("profile")}, "ladder": d.get("ladder"), "feats": d.get("feats")})
	var all: Dictionary = Records.read()
	var p: Dictionary = Records.entry(name)
	if p.is_empty() or not got["players"].has(name):
		return false
	got["players"][name].erase("account")
	got["players"][name].erase("career")
	got["players"][name].erase("friends")
	got["players"][name].erase("looked")
	_higher(p, got["players"][name])
	for id: String in got["feats"]:
		if not id in all["feats"]:
			all["feats"].append(id)
	for id: String in got["ladder"]:
		var run: Dictionary = got["ladder"][id]
		var mine: Variant = all["ladder"].get(id)
		if mine == null or int(run["stocks_lost"]) < int(mine["stocks_lost"]) or (int(run["stocks_lost"]) == int(mine["stocks_lost"]) and int(run["frames"]) < int(mine["frames"])):
			all["ladder"][id] = run
	return Records.save_file()


static func _higher(mine: Dictionary, other: Dictionary) -> void:
	for k: String in other:
		if other[k] is Array:
			if mine.get(k, []).is_empty():
				mine[k] = other[k]
		elif other[k] is Dictionary and mine.get(k) is Dictionary:
			_higher(mine[k], other[k])
		elif not mine.has(k) or (mine[k] is String and mine[k] == "" and k != "key"):
			mine[k] = other[k]
		elif not mine[k] is String:
			mine[k] = maxi(int(mine[k]), int(other[k]))


## The page of the i-th player of this computer as the others may see it (view/page_screen.gd): his card and more numbers; {}: he
## has none or lets nobody look (`own`: he looks himself).
static func page(i := 0, own := false) -> Dictionary:
	var p: Dictionary = look(name_of(i))
	if name_of(i) == "" or (not own and int(p["look"]) == LOOKS.size() - 1):
		return {}
	var out: Dictionary = card(name_of(i), Ladder.roster()[0])
	var by: Array = [0, 0, 0, 0, 0]
	for id in titles():
		by[Rarity.of(id)] += 1
	var marks := {}
	for id in Ladder.roster():
		if Records.marks(int(p["fighters"].get(id, {}).get("kos", 0))) > 0:
			marks[id] = Records.marks(int(p["fighters"][id]["kos"]))
	return out.merged({"streak": int(p["did"].get("streak", 0)), "titles": by, "marks": marks, "show": p["shown"].filter(Records.done),
		"duels": p["career"]["duels"], "duels_lost": p["career"]["duels_lost"]})


## The first player's page for our server, and who may look at it (a place of LOOKS): with his name, and without what the server
## counts itself.
static func told() -> Dictionary:
	var out: Dictionary = page()
	if not out.is_empty():
		out = checked_page(out)
		out.erase("duels")
		out.erase("duels_lost")
		out["name"] = name_of()
	return {"who": int(look(name_of())["look"]), "page": out}


## Another machine's page, every field checked; {}: he keeps it closed.
static func checked_page(raw: Variant) -> Dictionary:
	var d: Dictionary = raw if raw is Dictionary else {}
	if d.is_empty():
		return {}
	var out: Dictionary = checked(d)
	for k: String in ["streak", "duels", "duels_lost"]:
		out[k] = MatchRules._int(d.get(k), 0, 0, 999999)
	out["titles"] = []
	for r in Rarity.NAMES.size():
		out["titles"].append(MatchRules._int(d["titles"][r], 0, 0, Records.feats().size()) if d.get("titles") is Array and d["titles"].size() > r else 0)
	out["marks"] = {}
	for id in Ladder.roster():
		var n: int = MatchRules._int(d["marks"].get(id), 0, 0, Records.MARKS.size()) if d.get("marks") is Dictionary else 0
		if n > 0:
			out["marks"][id] = n
	out["show"] = checked_shown(d.get("show"))
	return out


## Up to SHOWN titles' ids.
static func checked_shown(raw: Variant) -> Array:
	var out: Array = []
	for id: Variant in raw.slice(0, SHOWN) if raw is Array else []:
		if id is String and Records.title_of(id) != "" and not id in out:
			out.append(id)
	return out


## What everybody in a room sees of profile `name`, who plays `fighter` now.
static func card(name: String, fighter: String) -> Dictionary:
	var p: Dictionary = look(name)
	var own: String = best(p)
	if own == "":
		own = fighter
	return {"title": p["title"] if Records.done(p["title"]) else "", "card": p["card"] if p["card"] in cards() else PLAIN, "fighter": own,
		"alt": colour(name, own), "earned": true, "wins": p["wins"], "matches": p["matches"], "kos": p["kos"]}


## A card that came from another player's machine: known ids, whole numbers in their range; anything else is the plain one's.
## Its numbers are only what he claims. "earned": his page looked; without it (an older one) his numbers must reach a card that was free.
static func checked(raw: Variant) -> Dictionary:
	var d: Dictionary = raw if raw is Dictionary else {}
	var out := {"title": "", "card": PLAIN, "fighter": "knight"}
	if d.get("title") is String and Records.title_of(d["title"]) != "":
		out["title"] = d["title"]
	if d.get("fighter") is String and d["fighter"] in Sim.fighter_list():
		out["fighter"] = d["fighter"]
	out["alt"] = MatchRules._int(d.get("alt"), 0, 0, MatchRules.SEATS - 1)  # one he has not is drawn as none (alt_look); asking for his read all of main.gd, and a room's first ping waited
	for k: String in ["wins", "matches", "kos"]:
		out[k] = MatchRules._int(d.get(k), 0, 0, 999999)
	out["earned"] = d.get("earned") is bool and d["earned"]
	if d.get("card") is String and CARDS.has(d["card"]):
		out["card"] = d["card"]
		if d["card"] in WERE_FREE and not out["earned"]:
			for f in Records.feats():
				if f.get("card") == d["card"] and out[f["record"]] < int(f["number"]):
					out["card"] = PLAIN
	return out


## Everybody in the room as the host tells it: [seat, name, card] each.
static func checked_room(raw: Variant) -> Array:
	var out: Array = []
	for one: Variant in (raw as Array).slice(0, MatchRules.SEATS) if raw is Array else []:
		if one is Array and one.size() == 3 and one[1] is String:
			out.append([MatchRules._int(one[0], 0, 0, MatchRules.SEATS - 1), PlayerNames.clean(one[1]), checked(one[2])])
	return out
