"""Player cards and Blood Oath in the online check.
oath.py game <game folder>: in the test's copy only: ?card=3 gives the page a player of its own (name, title, card, numbers), and every page logs the cards and lines
its match has. After duel.py, whose ?duel=oath has the host's room play Blood Oath and the CPU's head play each page's fighters.
oath.py gate <gate.mjs>: OATH=1: two pages, three fighters each, picked by clicks; a rematch on other lines; one leaves, another comes in and they play again.
oath.py cards <log> <pages of each match, as 4,4>: every page of a match had the same cards, one a seat and no two alike."""
import json, re, sys

do, p = sys.argv[1:3]


def patch(path, old, new):
    t = open(path, encoding="utf-8").read()
    assert t.count(old) == 1, (path, old, t.count(old))
    open(path, "w", encoding="utf-8", newline="\n").write(t.replace(old, new))


def cards(text, want):
    groups = []
    for when, seat, said in re.findall(r"^NET cards (start|later) seat (\d) (\[.*\])$", text, re.M):
        if when == "start":
            if not groups or seat in groups[-1]:
                groups.append({})
            groups[-1][seat] = json.loads(said)
        elif groups and groups[-1].get(seat) != json.loads(said):
            print("CARDS note: seat %s had other cards at the start of match %d than 5 s later: %s" % (seat, len(groups), said))
    good = [len(g) for g in groups] == want
    for k, g in enumerate(groups):
        seen = [json.dumps(v, sort_keys=True) for v in g.values()]
        first = list(g.values())[0]
        ok = all(v == first for v in g.values()) and len(first) == len(g) and len({json.dumps(c, sort_keys=True) for c in first}) == len(first) and all(c[1].get("title") and c[1].get("wins") for c in first)
        print("CARDS match %d: %d pages, %s: %s" % (k + 1, len(g), "the same on all" if ok else "NOT RIGHT", "; ".join("%s %s/%s" % (c[0], c[1].get("title"), c[1].get("card")) for c in first)))
        if not ok:
            print("\n".join("  seat %s: %s" % x for x in zip(g, seen)))
        good = good and ok
    print("CARDS %s (%d matches)" % ("alike" if good else "FAILED, wanted matches of %s pages" % want, len(groups)))
    return good


if do == "cards":
    sys.exit(0 if cards(open(p, encoding="utf-8").read(), [int(n) for n in sys.argv[3].split(",")]) else 1)

if do == "game":
    patch(p + "/view/main.gd", '\tmatch _opening(_param("join")', '''\tif _param("card") != "":
\t\tvar nth: int = int(_param("card"))
\t\tPlayerNames.list[0] = "CARD%d" % nth
\t\tvar titled: Array = Records.feats().filter(func(f: Dictionary) -> bool: return f.has("title"))
\t\tRecords.read()["feats"].append(titled[nth]["id"])
\t\tRecords.entry("CARD%d" % nth, true).merge({"matches": 20 * nth, "wins": 11 * nth, "kos": 30 * nth, "title": titled[nth]["id"], "card": Profile.cards()[nth]}, true)
\tmatch _opening(_param("join")''')
    patch(p + "/view/main.gd", "\tchooser = FighterSelect.new(_start_picks(), who, _line_size(), lineup)\n", "\tchooser = FighterSelect.new(_start_picks(), who, _line_size(), lineup)\n\tprint(\"NET fire line %d\" % _line_size())\n")
    patch(p + "/view/fighter_select.gd", "\t\tlines[p].append(_ids[cursor[p]])\n", "\t\tlines[p].append(_ids[cursor[p]])\n\t\tprint(\"NET picked %s\" % \",\".join(lines[p]))\n")
    n = p + "/net/net_game.gd"
    patch(n, '\tprint("NET seat %d stage %s fighters %s" % [net.me, stage_id, ",".join(picks)])\n', '''\tprint("NET seat %d stage %s fighters %s" % [net.me, stage_id, ",".join(picks)])
\t_say_cards("start")
\tprint("NET lines seat %d %s" % [net.me, JSON.stringify(rules.lines.map(func(l: PackedStringArray) -> Array: return Array(l)))])
''')
    patch(n, "\tif stepped and session.sim.frame % 300 == 0:", "\tif stepped and session.sim.frame == 300:\n\t\t_say_cards(\"later\")\n\tif stepped and session.sim.frame % 300 == 0:")
    t = open(n, encoding="utf-8").read()
    open(n, "w", encoding="utf-8", newline="\n").write(t + '''

func _say_cards(when: String) -> void:
	var all: Array = []
	for i in _seats.size():
		all.append([name_of(i), card_of(i)])
	print("NET cards %s seat %d %s" % [when, net.me, JSON.stringify(all)])
''')

if do == "gate":
    patch(p, "{ url: page(word) }", '{ url: page(word + "&card=" + (games.length + 1)) }')
    patch(p, "console.log(text.slice(0, 200));", "console.log(text.slice(0, /^NET (cards|lines)/.test(text) ? 4000 : 200));")
    patch(p, "  if (m.method === \"Runtime.consoleAPICalled\") {\n", """  if (m.method === "Runtime.consoleAPICalled") {
    (said[m.sessionId] ??= []).push(new Date().toISOString().slice(11, 23) + " " + m.params.type + " " + m.params.args.map((a) => a.value ?? a.description ?? "").join(" "));
""")
    patch(p, "    console.log(`UNCAUGHT in ", """    (said[m.sessionId] ??= []).push(new Date().toISOString().slice(11, 23) + " UNCAUGHT " + JSON.stringify(d)); crashed.add(m.sessionId);
    console.log(`UNCAUGHT in """)
    patch(p, "const lines = [];\n", """const lines = [];
const said = {}, crashed = new Set(); // every page's whole console, kept as a file of its own for one that crashed
process.on("exit", () => { for (const s of crashed) writeFileSync(`r/crash_${process.env.OATH ? "oath" : "usual"}_${games.findIndex((g) => g.sessionId === s) + 1}.txt`, said[s].join("\\n")); });
""")
    patch(p, "// The host opens a room and prints its code;", r"""if (process.env.OATH) {
  const LINES = { a: ["impi", "knight", "monk"], b: ["legionary", "chief", "huscarl"], c: ["immortal", "ronin", "jaguar"], d: ["pirate", "shinobi", "medjay"], e: ["celtic_champion", "knight", "impi"] };
  const since = (m, re) => lines.slice(m).filter((l) => re.test(l)).length;
  const wait = async (m, re, k, secs, act) => { const end = Date.now() + secs * 1000;
    while (since(m, re) < k && Date.now() < end) { if (act) await act(); await sleep(1000); }
    if (since(m, re) < k) { console.log(`OATH FAILED: waited ${secs} s for ${re} x${k}, came ${since(m, re)}`); browser.kill(); process.exit(1); } };
  const press = async (g, ...keys) => { for (const k of keys) { key(g, "keyDown", k); await sleep(60); key(g, "keyUp", k); await sleep(400); } };
  const left = ["a", "a", "a", "a", "a", "a"]; // to Rematch
  const pick = async (g, line, m) => { // on the fire that opened after mark m: a click on each face, again while his art still comes, then Enter
    await wait(m, /^NET fire line 3/, 1, 180, async () => { if (since(m, /^NET fire line 0/)) { await hold(g); await press(g, "Enter"); for (let i = 0; i < 24 && !since(m, /^NET fire line 3/); i++) await sleep(500); } }); // who joins picks one fighter before his game knows the room's rules, then his line
    for (let k = 1; k <= 3; k++) { const p = tile(line[k - 1]);
      await wait(m, new RegExp(`^NET picked ${line.slice(0, k).join(",")}$`), 1, 90, async () => {
        const r = JSON.parse((await call("Runtime.evaluate", { expression: "JSON.stringify(document.querySelector('canvas').getBoundingClientRect())", returnByValue: true }, g.sessionId)).result.value);
        const z = Math.min(r.width / 960, r.height / 540), at = { x: r.x + (r.width - 960 * z) / 2 + p.x * z, y: r.y + (r.height - 540 * z) / 2 + p.y * z, button: "left", clickCount: 1 };
        const was = lines.length;
        call("Input.dispatchMouseEvent", { type: "mousePressed", ...at }, g.sessionId); await sleep(120);
        call("Input.dispatchMouseEvent", { type: "mouseReleased", ...at }, g.sessionId); for (let i = 0; i < 16 && !since(was, /^NET picked/); i++) await sleep(500); }); }
    await press(g, "Enter");
  };
  const verdict = (name, m, asked) => { // one match: both pages, the lines asked for, the same check frames
    const part = lines.slice(m), sums = {}, told = part.map((l) => l.match(/^NET lines seat \d (.*)/)?.[1]).filter(Boolean);
    for (const l of part) { const x = l.match(/^NET seat (\d) frame \d+\s+check (\d+) (\w+)/); if (x && x[2] !== "0") (sums[x[2]] ??= {})[x[1]] = x[3]; }
    const shared = Object.values(sums).filter((s) => Object.keys(s).length === 2), bad = shared.filter((s) => new Set(Object.values(s)).size > 1).length;
    const wrong = part.filter((l) => /^DESYNC/.test(l) || !/^NET/.test(l)).length, linesOk = told.length === 2 && told.every((t) => t === JSON.stringify(asked));
    const ok = linesOk && shared.length >= 2 && bad === 0 && wrong === 0;
    console.log(`OATH ${name} ${ok ? "passed" : "FAILED"}: lines ${linesOk ? "as picked on both pages" : "WRONG: " + told.join(" | ") + " wanted " + JSON.stringify(asked)} ${JSON.stringify(asked)}, check frames compared: ${shared.length}, mismatches: ${bad}, desync and error lines: ${wrong}`);
    return ok;
  };
  const frames = /^NET seat \d frame (600|900|1200) /;
  await open("norender=1&host=1&duel=oath");
  const code = (await until(/^NET room (\w+)/, 120))?.[1];
  if (!code) { console.log("OATH FAILED: no room"); browser.kill(); process.exit(1); }
  await pick(games[0], LINES.a, 0);
  let m = lines.length;
  await open("norender=1&duel=oath&join=" + code);
  await pick(games[1], LINES.b, m);
  await wait(m, /lobby 2 players ready/, 1, 120);
  let start = lines.length;
  await wait(start, /^NET seat \d stage/, 2, 60, async () => press(games[0], "Enter"));
  await wait(start, /^NET over/, 2, 420);
  const first = verdict("match", start, [LINES.a, LINES.b]);
  await sleep(6000);
  for (const [g, line, steps] of [[games[0], LINES.c, 2], [games[1], LINES.d, 1]]) { // the host has Change map between Rematch and Change fighter
    m = lines.length;
    await press(g, ...left, ...Array(steps).fill("d"), "Enter");
    await pick(g, line, m);
    await sleep(2500);
  }
  start = lines.length;
  await press(games[1], ...left, "Enter"); await press(games[0], ...left, "Enter");
  await wait(start, /^NET seat \d stage/, 2, 90);
  await wait(start, frames, 4, 120);
  const second = verdict("rematch on other lines", start, [LINES.c, LINES.d]);
  m = lines.length;
  await call("Target.closeTarget", { targetId: games[1].targetId });
  await wait(m, /is alone: the room is a lobby again/, 1, 90);
  m = lines.length;
  await open("norender=1&duel=oath&join=" + code);
  await pick(games[2], LINES.e, m);
  await wait(m, /lobby 2 players ready/, 1, 120);
  start = lines.length;
  await wait(start, /^NET seat \d stage/, 2, 60, async () => press(games[0], "Enter"));
  await wait(start, frames, 4, 120);
  const third = verdict("after the rejoin", start, [LINES.c, LINES.e]);
  browser.kill();
  process.exit(first && second && third ? 0 : 1);
}
// The host opens a room and prints its code;""")
