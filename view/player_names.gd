class_name PlayerNames
extends RefCounted
## Each player's name (the owner: "pick your name ... name tags that float over each player like smash"): set on
## the fighter select (view/fighter_select.gd), kept in user://names.json, shown on his tag and his meter. A name is
## at most MAX letters, digits and spaces; clean() is the only way one gets in, from the keyboard, the file or
## another player online. "" = the default, "P1" to "P8".
## `names` is the saved list a player steps through (up to KEPT; a typed name joins it): a name is a profile, his
## controls can follow it (view/bindings.gd, `named`).

const MAX := 10
const SCAN := 64  # clean() reads at most this many characters
const PRESETS: PackedStringArray = ["", "ACE", "BLADE", "VIPER", "TITAN", "GHOST", "RAVEN", "STORM", "WOLF", "NOVA"]  # a pad picks from these ("" = P1...)

static var path: String = "" if DisplayServer.get_name() == "headless" or OS.has_feature("movie") else "user://names.json"  # "": nothing read or kept; tests point it elsewhere
static var list := _nobody()
const VERSION := 2  # 2: {"version", "seats", "names"}; before it the file was the seats' names alone
const KEPT := 16
static var names: PackedStringArray = PRESETS.slice(1)  # the saved list; a file from before it has the presets


static func _nobody() -> PackedStringArray:
	var out := PackedStringArray()
	out.resize(MatchRules.SEATS)
	return out


## Letters, digits and single spaces, at most MAX, trimmed. Anything else is dropped, so nothing odd ever shows.
## Only the first SCAN characters are read: another player's name 100 000 letters long took the host 4 s, twice a second.
static func clean(text: String) -> String:
	var out := ""
	for c in text.left(SCAN):
		var ok: bool = (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or (c >= "0" and c <= "9") or c == " "
		if ok and not (c == " " and (out == "" or out.ends_with(" "))):
			out += c
	return out.substr(0, MAX).strip_edges()


## The stems a stranger's name may not hold, in base64: nobody needs to read them here.
const SLURS := "bmlnZyBubGdnIG5pcXEgZmFnZ290IGZhZ290IGtpa2Uga3lrZSB3ZXRiYWNrIGJlYW5lciBnb29rIGNoaW5rIHRyYW5ueSB0cmFubmllIHJldGFyZCBwYWtpIGNvb24gc3BpYyBuYXppIGhpdGxlciByYXBlIHJhcGlzdCBwZWRvIHBhZWRvIGppaGFkIGtraw=="
const WHOLE: PackedStringArray = ["fag", "fags", "coon", "spic", "rape", "paki"]  # part of plain names too ("Raccoon", "Spicy", "Grape", "Pakistan"): only alone
const LOOKS := {"0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t", "8": "b", "9": "g"}


## A stranger's name as it is shown: clean(), or "" if it is or hides a slur.
static func decent(text: String) -> String:
	var name := clean(text)
	var plain := name.to_lower()
	for sign: String in LOOKS:
		plain = plain.replace(sign, LOOKS[sign])
	var close := plain.replace(" ", "")
	if close in WHOLE or Array(plain.split(" ")).any(func(word: String) -> bool: return word in WHOLE):
		return ""
	for stem in Marshalls.base64_to_utf8(SLURS).split(" "):
		if not stem in WHOLE and close.contains(stem):
			return ""
	return name


## What player i is called: his name, or "P1" to "P8".
static func shown(i: int) -> String:
	return list[i] if i < list.size() and list[i] != "" else "P%d" % (i + 1)


static func rename(i: int, text: String) -> void:
	list[i] = clean(text)
	keep(list[i])


## A name joins the saved list, at its end. Full: the oldest one that nobody in a seat is called goes.
static func keep(name: String) -> void:
	if name == "" or name in names:
		return
	for k in names.size():
		if names.size() >= KEPT and not names[k] in list:
			names.remove_at(k)
			break
	if names.size() < KEPT:
		names.append(name)


## The next or previous name of the saved list after this player's (a pad has no keyboard); "" (P1...) comes first.
## A typed name is in the list, so it stays in the cycle (audit #67: the stick erased it).
static func cycle(i: int, step: int) -> void:
	keep(list[i])
	var options := PackedStringArray([""]) + names
	list[i] = options[posmod(options.find(list[i]) + step, options.size())]


## Reads `path`: no file or a bad one = the defaults. Every name goes through clean().
static func load_file() -> void:
	list = _nobody()
	names = PRESETS.slice(1)
	var json := JSON.new()  # not JSON.parse_string: a bad file is no error worth printing
	if not FileAccess.file_exists(path) or json.parse(FileAccess.get_file_as_string(path)) != OK:
		return
	var data: Variant = json.data
	var old: bool = not data is Dictionary or Records._num(data.get("slate")) < Records.SLATE
	if data is Dictionary and data.get("names") is Array:  # version 2: his own list, in his order
		names = PackedStringArray()
		for name: Variant in data.names:
			if name is String and names.size() < KEPT:
				keep(clean(name))
		data = data.get("seats")
	if data is Array:  # the seats (four in an older file); all there was in a file from before the list
		for i in mini(data.size(), list.size()):
			list[i] = clean(data[i]) if data[i] is String else ""
			keep(list[i])
	if old:  # everybody began anew (Records.SLATE): the names go once, the controls that hung on them stay
		Bindings.names_go()
		list = _nobody()
		names = PRESETS.slice(1)
		save_file()


static func save_file() -> bool:
	if path == "":
		return true
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"version": VERSION, "slate": Records.SLATE, "seats": Array(list), "names": Array(names)}))
	return true
