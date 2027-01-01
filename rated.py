"""Ranked and Honor Duel in the online check, against this commit's own Worker on the same machine.
rated.py game <game folder>: in the test's copy only: every page logs the room's words on ratings (never an account's key), the stake page, the slider, the lives.
rated.py gate <gate.mjs>: RATED=1: two pages, each in a browser store of its own, so each with its own account: Ranked, a plain Rematch, Honor Duel, then a page closed in a Ranked match (once the guest's, once the host's).
rated.py ledger <worker folder>: what the Ledger has written down. After oath.py."""
import glob, sqlite3, sys

do, p = sys.argv[1:3]


def patch(path, old, new):
    t = open(path, encoding="utf-8").read()
    assert t.count(old) == 1, (path, old, t.count(old))
    open(path, "w", encoding="utf-8", newline="\n").write(t.replace(old, new))


if do == "game":
    r = p + "/net/rated.gd"
    patch(r, "func _read(msg: Dictionary) -> void:\n", 'func _read(msg: Dictionary) -> void:\n\tprint("NET room says %s" % JSON.stringify(msg))\n')
    patch(r, "func _tell(msg: Dictionary) -> void:\n", 'func _tell(msg: Dictionary) -> void:\n\tif not msg.has("account"):\n\t\tprint("NET tells room %s" % JSON.stringify(msg))\n')
    patch(r, "\twant = KINDS[posmod(KINDS.find(want) + way, KINDS.size())]\n", '\twant = KINDS[posmod(KINDS.find(want) + way, KINDS.size())]\n\tprint("NET match for %s" % want)\n')
    patch(p + "/net/net_game.gd", "\trated.began()\n", '\trated.began()\n\tprint("NET lives %d hazards %s rated %s" % [rules.lives, rules.hazards, rated.id != ""])\n')
    s = p + "/view/rating_line.gd"
    patch(s, '\t_voice.bus = &"SFX"\n', '\t_voice.bus = &"SFX"\n\tprint("NET slider opens %s me %d foe %d" % [kind, mine, his])\n')
    patch(s, "\t_won = r.won\n", '\t_won = r.won\n\tprint("NET slider told won %d me %d to %d foe %d to %d" % [r.won, r.from, r.now, r.foe_from, r.foe_now])\n')
    patch(s, "\t\tset_process(false)\n", '\t\tset_process(false)\n\t\tprint("NET slider stands me %d foe %d" % [_sides[0].at, _sides[1].at])\n')
    patch(p + "/view/duel_screen.gd", "\t_offer = offer\n", '\t_offer = offer\n\tprint("NET stake page %s me %d them %d win %d lose %d" % [offer.kind, offer.me, offer.them, offer.win, offer.lose])\n')
    m = p + "/view/main.gd"
    patch(m, "\tadd_child(results)\n", '\tadd_child(results)\n\tprint("NET results open")\n')
    patch(m, '\t\tnet.over += "\\n" + r.line()\n', '\t\tnet.over += "\\n" + r.line()\n\t\tprint("NET shown %s" % r.line())\n')
    patch(m, "\t\thud.show_message(r.line(), 600)\n", '\t\thud.show_message(r.line(), 600)\n\t\tprint("NET shown %s" % r.line())\n')

if do == "ledger":
    for f in glob.glob(p + "/.cloudflare/state/v3/do/*Ledger/*.sqlite"):
        d = sqlite3.connect("file:%s?mode=ro" % f, uri=True)
        if d.execute("SELECT 1 FROM sqlite_master WHERE name = 'player'").fetchall():
            n = d.execute("SELECT count(*), sum(rating) FROM player").fetchone()
            print("LEDGER %d players, all ratings together %d (%d each on average)" % (n[0], n[1] or 0, (n[1] or 0) / (n[0] or 1)))
            for x in d.execute("SELECT id, rating, won, lost FROM player WHERE won + lost > 0"):
                print("LEDGER player %d: MMR %d, won %d, lost %d" % x)
            for x in d.execute("SELECT kind, winner, loser, points FROM result ORDER BY kind, points"):
                print("LEDGER result %s: %d beat %d for %d" % x)
            print("LEDGER disputes: %d" % d.execute("SELECT count(*) FROM dispute").fetchone()[0])

if do == "gate":
    patch(p, "// The host opens a room and prints its code;", r"""if (process.env.RATED) {
  const ctx = [];
  for (let i = 0; i < 2; i++) ctx.push((await call("Target.createBrowserContext")).browserContextId);
  let bad = 0;
  const save = () => games.forEach((g, i) => writeFileSync(`r/rated_page_${i + 1}.txt`, (said[g.sessionId] ?? []).join("\n")));
  const tell = (ok, what) => { if (!ok) bad++; console.log(`RATED ${ok ? "ok    " : "FAILED"} ${what}`); };
  const enter = async (i, word, port = "8787") => { // player i's own store, so the same account each time he comes
    const { targetId } = await call("Target.createTarget", { url: "about:blank", newWindow: true, browserContextId: ctx[i] });
    const { sessionId } = await call("Target.attachToTarget", { targetId, flatten: true });
    await call("Runtime.enable", {}, sessionId); await call("Page.enable", {}, sessionId);
    await call("Page.addScriptToEvaluateOnNewDocument", { source: spy }, sessionId);
    await call("Page.navigate", { url: page(word + "&card=" + (i + 1)).replace("8787", port) }, sessionId);
    const g = { targetId, sessionId }; games.push(g); said[sessionId] ??= []; return g; };
  const all = (g, re, from = 0) => said[g.sessionId].slice(from).map((l) => l.match(re)).filter(Boolean);
  const mark = (g) => said[g.sessionId].length;
  const wait = async (g, re, from, secs, act) => { const end = Date.now() + secs * 1000;
    while (!all(g, re, from).length && Date.now() < end) { if (act) await act(); await sleep(500); }
    const got = all(g, re, from)[0];
    if (!got) { tell(false, `waited ${secs} s on page ${games.indexOf(g) + 1} for ${re}`); save(); browser.kill(); process.exit(1); }
    return got; };
  const press = async (g, k) => { const e = { key: k, code: k, windowsVirtualKeyCode: { Enter: 13, ArrowDown: 40 }[k] };
    await call("Input.dispatchKeyEvent", { type: "keyDown", ...e }, g.sessionId); await sleep(80); await call("Input.dispatchKeyEvent", { type: "keyUp", ...e }, g.sessionId); await sleep(700); };
  const clickAt = async (g, px, py) => {
    const r = JSON.parse((await call("Runtime.evaluate", { expression: "JSON.stringify(document.querySelector('canvas').getBoundingClientRect())", returnByValue: true }, g.sessionId)).result.value);
    const z = Math.min(r.width / 960, r.height / 540), at = { x: r.x + (r.width - 960 * z) / 2 + px * z, y: r.y + (r.height - 540 * z) / 2 + py * z, button: "left", clickCount: 1 };
    await call("Input.dispatchMouseEvent", { type: "mouseMoved", x: at.x, y: at.y }, g.sessionId); await sleep(150); // as a real mouse: it comes before it clicks
    await call("Input.dispatchMouseEvent", { type: "mousePressed", ...at }, g.sessionId); await sleep(120); await call("Input.dispatchMouseEvent", { type: "mouseReleased", ...at }, g.sessionId); await sleep(700); };
  const said1 = (g, k, from) => all(g, /NET room says (\{.*\})/, from).map((m) => JSON.parse(m[1])).filter((m) => k in m);
  const room = async () => {
    const host = await enter(0, "norender=1&host=1&stage=colosseum&fighter=chief");
    const code = (await wait(host, /NET room (\w{5})$/, 0, 120))[1];
    const guest = await enter(1, "norender=1&join=" + code);
    await wait(host, /lobby 2 players ready/, 0, 150, async () => { await hold(guest); key(guest, "keyDown", "Enter"); await sleep(60); key(guest, "keyUp", "Enter"); await sleep(1000); });
    await wait(host, /NET room says \{"mmr":\[\[0[^\]]*\],\[1/, 0, 30);
    click(host); click(guest); await sleep(1500);
    return [host, guest]; };
  const begin = async (two, kind) => { // the kind, the stake on both pages, both accept, the match; gives back both offers
    const [host] = two, from = two.map(mark);
    await wait(host, new RegExp(`NET match for ${kind}$`), from[0], 40, () => press(host, "ArrowDown"));
    await wait(host, /NET tells room \{"kind":"\w+/, from[0], 40, () => press(host, "Enter"));
    const pages = [];
    for (const [i, g] of two.entries()) pages.push((await wait(g, /NET stake page (\w+) me (\d+) them (\d+) win (\d+) lose (\d+)/, from[i], 40)).slice(1, 6));
    const [a, b] = pages.map((x) => ({ kind: x[0], me: +x[1], them: +x[2], win: +x[3], lose: +x[4] }));
    tell(a.kind === kind && b.kind === kind && a.me === b.them && a.them === b.me && a.win === b.lose && a.lose === b.win, `${kind}: the same stake on both pages: host ${JSON.stringify(a)}, guest ${JSON.stringify(b)}`);
    for (const [i, g] of two.entries()) await wait(g, /NET tells room .*"yes":true/, from[i], 40, () => clickAt(g, 150, 409));
    for (const [i, g] of two.entries()) await wait(g, /NET seat \d stage/, from[i], 90);
    const lives = two.map((g, i) => all(g, /NET lives (.*)/, from[i])[0]?.[1]);
    tell(lives.every((l) => l === "3 hazards false rated true"), `${kind}: both play by the fixed rules: ${lives.join(" | ")}`);
    return { offers: [a, b], from }; };
  const walkOff = async (g, way, until1) => { const end = Date.now() + 300000; // he runs off the stage till the match is over
    while (!until1() && Date.now() < end) { key(g, "keyDown", way); await sleep(1000); }
    key(g, "keyUp", way); };
  const ended = async (two, kind, { offers, from }, won) => { // both told the same once, the numbers as the stake said
    for (const [i, g] of two.entries()) await wait(g, /NET slider stands/, from[i], 90);
    await sleep(3000);
    const points = offers[won].win, want = offers.map((o, i) => o.me + (i === won ? points : -points));
    const res = two.map((g, i) => said1(g, "result", from[i])), told = two.map((g, i) => all(g, /NET slider told won (-?\d+) me (\d+) to (\d+) foe (\d+) to (\d+)/, from[i]));
    tell(res.every((r) => r.length === 1 && r[0].winner === won && r[0].points === points), `${kind}: the room's result came once to both: seat ${won} won, ${points} points: ${JSON.stringify(res)}`);
    tell(told.every((t, i) => t.length === 1 && +t[0][1] === +(i === won) && +t[0][2] === offers[i].me && +t[0][3] === want[i] && +t[0][5] === want[1 - i]), `${kind}: the slider tells it once on both: ${told.map((t) => t.map((x) => x[0].slice(4)).join(" and ")).join(" | ")}`);
    const stands = two.map((g, i) => all(g, /NET slider stands me (\d+) foe (\d+)/, from[i]));
    tell(stands.every((s, i) => s.length === 1 && +s[0][1] === want[i] && +s[0][2] === want[1 - i]), `${kind}: it stands at the new numbers: ${stands.map((s) => s.map((x) => x[0]).join(" and ")).join(" | ")}`);
    return want; };
  const leave = async (two) => { for (const g of two) await call("Target.closeTarget", { targetId: g.targetId }); await sleep(4000); };
  const reported = (two, from) => () => two.every((g, i) => all(g, /NET tells room \{.*"report"/, from[i]).length);

  // 1 Ranked: the guest walks off
  let two = await room();
  let m = await begin(two, "ranked");
  await walkOff(two[1], "d", reported(two, m.from));
  let now = await ended(two, "ranked", m, 0);
  const small = m.offers[0].win;
  // FRIENDS
  // 3 a plain Rematch: no number moves
  let from = two.map(mark);
  const secondStage = () => two.every((g, i) => all(g, /NET seat \d stage/, from[i]).length);
  for (let i = 0; i < 40 && !secondStage(); i++) { for (const g of two) await press(g, "Enter"); await sleep(1000); }
  for (const [i, g] of two.entries()) await wait(g, /NET seat \d stage/, from[i], 5);
  await walkOff(two[1], "d", () => two.every((g, i) => all(g, /NET results open/, from[i]).length));
  for (const [i, g] of two.entries()) await wait(g, /NET results open/, from[i], 5);
  await sleep(20000);
  const moved = two.flatMap((g, i) => [...said1(g, "result", from[i]), ...said1(g, "mmr", from[i]), ...all(g, /NET (slider|stake page|tells room).*/, from[i]).map((x) => x[0])]);
  const plain = two.map((g, i) => all(g, /NET lives (.*)/, from[i])[0]?.[1]);
  tell(moved.length === 0 && plain.every((l) => / rated false$/.test(l)), `plain Rematch: played to its end, nothing for rating was said or shown: ${plain.join(" | ")} ${JSON.stringify(moved)}`);
  await leave(two);
  // 2 Honor Duel: the host walks off. Its stake page also shows that the Rematch moved nothing and that both kept their account
  two = await room();
  m = await begin(two, "duel");
  tell(m.offers[0].me === now[0] && m.offers[1].me === now[1], `after the plain Rematch, in a new room, the numbers are the Ranked match's: ${m.offers.map((o) => o.me)} (were ${now})`);
  tell(m.offers.every((o) => o.win > small * 3 && o.lose > small * 3), `duel: the larger stake: ${m.offers[0].win} and ${m.offers[1].win} against ${small}`);
  await walkOff(two[0], "a", reported(two, m.from));
  now = await ended(two, "duel", m, 1);
  await leave(two);
  // 4 a page closed in the middle
  for (const gone of [1, 0]) {
    const who = gone ? "the guest" : "the host";
    two = await room();
    m = await begin(two, "ranked");
    tell(m.offers[0].me === now[0] && m.offers[1].me === now[1], `the numbers so far: ${m.offers.map((o) => o.me)} (wanted ${now})`);
    const stays = two[1 - gone];
    for (const [i, g] of two.entries()) await wait(g, /NET seat \d frame 600 /, m.from[i], 60);
    const at = mark(stays), t = Date.now();
    await call("Target.closeTarget", { targetId: two[gone].targetId });
    await wait(stays, /NET room says .*"result"/, at, 180);
    const secs = ((Date.now() - t) / 1000).toFixed(1);
    await sleep(5000);
    const res = said1(stays, "result", at), points = m.offers[1 - gone].win;
    now = m.offers.map((o, i) => o.me + (i === gone ? -points : points));
    tell(res.length === 1 && res[0].winner === 1 - gone && res[0].points === points, `${who} closes his page: the other has his result after ${secs} s: ${JSON.stringify(res)}`);
    const shown = all(stays, /NET (shown .*|slider told .*)/, at).map((x) => x[1]);
    tell(shown.length === 1, `${who} closes his page: it is shown to the other once: ${JSON.stringify(shown)}`);
    console.log(`RATED log after the page closed: ${JSON.stringify(all(stays, /^(\S+) log (NET .*)/, at).map((x) => x[1] + " " + x[2].slice(0, 160)).slice(0, 14))}`);
    await leave([stays]);
  }
  console.log(`RATED numbers at the end: host ${now[0]}, guest ${now[1]}`);
  const other = lines.filter((l) => /^DESYNC/.test(l) || !/^NET/.test(l)).length;
  tell(other === 0, `desync and error lines: ${other}`);
  console.log(`RATED ${bad ? "FAILED: " + bad : "passed"}`);
  save(); browser.kill(); process.exit(bad ? 1 : 0);
}
// The host opens a room and prints its code;""")
