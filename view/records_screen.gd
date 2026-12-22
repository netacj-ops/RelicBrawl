class_name RecordsScreen
extends Menu.ListScreen
## The Archive's two pages of view/records.gd, plain text: Records (a row a named player, most matches first, then
## the solo bests) and Feats (every feat, the done ones lit; nothing is locked).

const ROWS := 6  # shortcut: only the players with the most matches are shown, scroll the list if more are wanted


func _init(feats: bool) -> void:
	super("FEATS" if feats else "RECORDS")
	if feats:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 40)
		box.add_child(grid)
		for f in Records.feats():
			line(f["words"], Tempest.GOLD if Records.done(f["id"]) else Tempest.MUTED, grid)
	else:
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 0)  # a full page (ROWS names, a ladder a fighter) stays on the screen
		box.add_child(page)
		for text in rows(Records.read()):
			line(text, Tempest.CREAM, page)
	row("Back", back.emit)


## The Records page's lines.
static func rows(d: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var names: Array = d["players"].keys()
	names.sort_custom(func(a: String, b: String) -> bool:
		return int(d["players"][a]["matches"]) > int(d["players"][b]["matches"]) or (d["players"][a]["matches"] == d["players"][b]["matches"] and a < b))
	for name: String in names.slice(0, ROWS):
		var p: Dictionary = d["players"][name]
		var most := ""
		for id: String in p["fighters"]:
			if most == "" or int(p["fighters"][id]["matches"]) > int(p["fighters"][most]["matches"]):
				most = id
		out.append("%s    Matches %d   Wins %d   KOs %d   Falls %d   SD %d   Time %s   Most played %s" % [name, p["matches"], p["wins"],
				p["kos"], p["falls"], p["sds"], Records.clock(p["frames"]), FighterSelect.shown(most) if most != "" else "-"])
	if names.is_empty():
		out.append("No matches yet by a player with a name of his own (the fighter select sets it)")
	out.append("")
	for id: String in d["ladder"]:
		out.append("Ladder, %s    Stocks lost %d   Time %s" % [FighterSelect.shown(id), d["ladder"][id]["stocks_lost"], Records.clock(d["ladder"][id]["frames"])])
	var h: Dictionary = d["horde"]
	out.append("Hundred    %s" % (Records.clock(h["hundred"]) if int(h["hundred"]) > 0 else "-"))
	for k in range(1, Horde.MODES.size()):
		out.append("%s    %d KOs" % [Horde.NAMES[k], h[Horde.MODES[k]]])
	out.append("Trials    %d of %d" % [d["trials"].size(), Trials.list().size()])
	return out
