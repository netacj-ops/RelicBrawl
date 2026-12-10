class_name PlayerNames
extends RefCounted
## Each player's name (the owner: "pick your name ... name tags that float over each player like smash"): set on
## the fighter select (view/fighter_select.gd), kept in user://names.json, shown on his tag and his meter. A name is
## at most MAX letters, digits and spaces; clean() is the only way one gets in, from the keyboard, the file or
## another player online. "" = the default, "P1" to "P4".

const MAX := 10
const SCAN := 64  # clean() reads at most this many characters
const PRESETS: PackedStringArray = ["", "ACE", "BLADE", "VIPER", "TITAN", "GHOST", "RAVEN", "STORM", "WOLF", "NOVA"]  # a pad picks from these ("" = P1...)

static var path := "user://names.json"  # tests point it elsewhere
static var list := PackedStringArray(["", "", "", ""])
static var _typed := PackedStringArray(["", "", "", ""])  # each player's last typed name, kept in the cycle


## Letters, digits and single spaces, at most MAX, trimmed. Anything else is dropped, so nothing odd ever shows.
## Only the first SCAN characters are read: another player's name 100 000 letters long took the host 4 s, twice a second.
static func clean(text: String) -> String:
	var out := ""
	for c in text.left(SCAN):
		var ok: bool = (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or (c >= "0" and c <= "9") or c == " "
		if ok and not (c == " " and (out == "" or out.ends_with(" "))):
			out += c
	return out.substr(0, MAX).strip_edges()


## What player i is called: his name, or "P1" to "P4".
static func shown(i: int) -> String:
	return list[i] if i < list.size() and list[i] != "" else "P%d" % (i + 1)


static func rename(i: int, text: String) -> void:
	list[i] = clean(text)


## The next or previous preset after this player's name (a pad has no keyboard).
## A typed name stays in the cycle, after the presets (audit #67: the stick erased it).
static func cycle(i: int, step: int) -> void:
	if not list[i] in PRESETS:
		_typed[i] = list[i]
	var options := PRESETS.duplicate()
	if _typed[i] != "":
		options.append(_typed[i])
	list[i] = options[posmod(options.find(list[i]) + step, options.size())]


## Reads `path`: no file or a bad one = the defaults. Every name goes through clean().
static func load_file() -> void:
	list = PackedStringArray(["", "", "", ""])
	var json := JSON.new()  # not JSON.parse_string: a bad file is no error worth printing
	if not FileAccess.file_exists(path) or json.parse(FileAccess.get_file_as_string(path)) != OK:
		return
	var data: Variant = json.data
	if data is Array:
		for i in mini(data.size(), 4):
			list[i] = clean(data[i]) if data[i] is String else ""


static func save_file() -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(Array(list)))
	return true
