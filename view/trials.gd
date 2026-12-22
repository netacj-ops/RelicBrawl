class_name Trials
extends RefCounted
## The set trials (the menu's Solo > Trials): content/trials.json, a row each: id, words, fighter, stage, foes, stocks
## (a seat each, the player first), time (frames of fighting, 0 = none), start (% a seat starts at) and launch (the
## launch rate, 100 = as ever). Cleared by winning. A cleared trial is kept in the records (view/records.gd).

const PATH := "res://content/trials.json"

static var on := false
static var id := ""
static var _rows: Array[Dictionary] = []


## The file's rows. One that names a fighter or a stage the game does not have, or has no seat's stocks, is left out.
static func list() -> Array[Dictionary]:
	if not _rows.is_empty():
		return _rows
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(PATH)) != OK or typeof(json.data) != TYPE_ARRAY:
		return _rows
	var known: PackedStringArray = Sim.fighter_list()
	for raw: Variant in json.data:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw
		var who: Variant = row.get("foes")
		var stocks: Variant = row.get("stocks")
		if typeof(row.get("id")) != TYPE_STRING or typeof(row.get("words")) != TYPE_STRING \
				or typeof(row.get("fighter")) != TYPE_STRING or not row["fighter"] in known \
				or typeof(row.get("stage")) != TYPE_STRING or not row["stage"] in StageView.IDS or typeof(who) != TYPE_ARRAY or typeof(stocks) != TYPE_ARRAY \
				or who.is_empty() or who.size() > 3 or stocks.size() != who.size() + 1 \
				or not who.all(func(f: Variant) -> bool: return typeof(f) == TYPE_STRING and f in known):
			continue
		_rows.append(row)
	return _rows


static func ids() -> PackedStringArray:
	var out := PackedStringArray()
	for row in list():
		out.append(row["id"])
	return out


static func row_of(trial: String) -> Dictionary:
	for row in list():
		if row["id"] == trial:
			return row
	return {}


static func begin(trial: String) -> void:
	SoloScreen.leave()
	on = not row_of(trial).is_empty()
	id = trial


static func setup() -> Dictionary:
	var row: Dictionary = row_of(id)
	var picks: Array = [row["fighter"]]
	picks.append_array(row["foes"])
	var start: Variant = row.get("start")
	return SoloScreen.match_of(picks, row["stage"], row["stocks"], int(row.get("time", 0)),
			start if typeof(start) == TYPE_ARRAY else [], int(row.get("launch", 100)))


static func notes(summary: Dictionary) -> PackedStringArray:
	var words: String = row_of(id).get("words", "")
	return PackedStringArray(["Trial cleared: " + words if int(summary.get("winner", -1)) == 0 else "Trial: " + words])
