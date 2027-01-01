class_name Rank
extends RefCounted
## The ranks by MMR: names, where each begins, and its sign. This is their only place. None of the names is a title (view/profile.gd).

const ALL := [["Footman", 800], ["Spearman", 1000], ["Shield Bearer", 1150], ["Veteran", 1300], ["Champion", 1450], ["Warlord", 1600],
	["King", 1800], ["Immortalized", 2000]]  # [name, the MMR it begins at]; the first takes whoever is lower too
const TOP := 2400  # where the last one's line ends
const SIDE := 11  # a sign's dots
const INKS := {"o": Color("7d5426"), "g": Color("c89548"), "l": Color("f0cf86")}
const DARK := {"o": Color("33302f"), "g": Color("57514e"), "l": Color("736c67")}  # of a rank lost
## shortcut: signs in plain dots, upgrade when the emblems are drawn.
const SIGNS := [
	["........oo.", ".......oggo", "......ogglo", ".....oggglo", "....ogggo..", "...ogggo...", "...oggo....", "..ogo......", ".ogo.......", "ogo........", "oo........."],
	["........ool", ".......oglo", "......oglo.", "......ogo..", ".....ogo...", "....ogo....", "...ogo.....", "..ogo......", ".ogo.......", "ogo........", "oo........."],
	["...ooooo...", "..ogggggo..", ".ogglllggo.", "oggl...lggo", "ogl..o..lgo", "ogl.ogo.lgo", "ogl..o..lgo", "oggl...lggo", ".ogglllggo.", "..ogggggo..", "...ooooo..."],
	["....olo....", "....olo....", "....ogo....", "....og.....", "....ogo....", ".....go....", "....ogo....", ".oooogoooo.", ".ogggggggo.", "....ogo....", "....olo...."],
	[".o.......o.", "ogo.....ogo", "oglo...olgo", ".ogo...ogo.", "ogo.....ogo", "oglo...olgo", ".ogo...ogo.", "..ogo.ogo..", "..oglolgo..", "...ogogo...", "....o.o...."],
	["........ooo", ".......ogll", "......oggll", ".....ogggll", "ol..ogggoll", "oglogggo.oo", "ogggggo....", ".ogggo.....", "..ooo......", "...........", "..........."],
	["...........", "o....o....o", "lo..olo..ol", "go..ogo..og", "ggoogggoogg", "ogggggggggo", "ogglgggglgo", "ogggggggggo", "ooooooooooo", "oglllllllgo", "ooooooooooo"],
	["...ooooo...", "..oglllgo..", ".ogllllggo.", ".ogoglogo..", ".ogglllgo..", ".oglollgo..", "..ogooggo..", "..ogllgo...", "...ogggo...", "..oggggo...", ".oggo.oggo."]]


static func of(mmr: int) -> int:
	var k := 0
	while k + 1 < ALL.size() and mmr >= ALL[k + 1][1]:
		k += 1
	return k


static func name_of(mmr: int) -> String:
	return ALL[of(mmr)][0]


static func begins(k: int) -> int:
	return ALL[k][1] if k < ALL.size() else TOP


## The sign of rank k with its middle at `at`, `dot` view px a dot.
static func draw(on: CanvasItem, k: int, at: Vector2, dot: float, lost := false) -> void:
	var from: Vector2 = (at - Vector2.ONE * SIDE * dot / 2.0).round()
	for y in SIDE:
		for x in SIDE:
			var c: String = SIGNS[k][y][x].to_lower()
			if INKS.has(c):
				on.draw_rect(Rect2(from + Vector2(x, y) * dot, Vector2.ONE * dot), (DARK if lost else INKS)[c])
