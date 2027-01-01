"""Adds a second part to the four-player check: after the usual 60 s everybody walks off until the match ends, the room opens again,
a newcomer takes the free seat and all play the rematch. The usual result stays as it was; this part prints its own REJOIN line."""
import sys
p = sys.argv[1]
t = open(p, encoding="utf-8").read()


def put(before, new):
    global t
    assert t.count(before) == 1, before
    t = t.replace(before, new + before)


def swap(old, new):
    global t
    assert t.count(old) == 1, old
    t = t.replace(old, new)


# "random" as a fighter: the medallion at the roster's right (fighter_select.gd RANDOM_SLOT); whoever it gives must be the same on every machine
swap("const GRID = {", "const GRID = { random: 20,")
swap("const tile = (f) => (", 'const tile = (f) => f === "random" ? { x: 790, y: 98 } : (')
swap("p.split(',').sort().join() === want.split(',').sort().join()", "fits(p, want)")
swap("const picksOk = ", """const fits = (got, asked) => { const left = got.split(",");  // each one asked for is there; "random" takes any that is left
  for (const w of asked.split(",").filter((f) => f !== "random")) { const k = left.indexOf(w); if (k < 0) return false; left.splice(k, 1); }
  return left.length === asked.split(",").filter((f) => f === "random").length && !left.includes("random"); };
const picksOk = """)
put("  const net = ${JSON.stringify(process.env.NET", """  const say = WebSocket.prototype.send;  // the host tells the room server that people may join again: the match is decided
  WebSocket.prototype.send = function (d) {
    try { if ((typeof d === "string" ? d : new TextDecoder().decode(new Uint8Array(d.buffer || d).slice())).includes('"lock":0')) console.log("NET room open again"); } catch {}
    return say.call(this, d); };
""")
swap("""    await sleep(60);
    for (let i = 0; i < live; i++) key(games[i], "keyUp", "k");""",
     """    await sleep(process.env.HOLD && k === 0 && t % 4 === 3 ? 700 : 60);
    for (let i = 0; i < live; i++) key(games[i], "keyUp", "k");""")
put("""  for (let i = 0; i < live; i++) {
    const way""", """  if (process.env.DUEL && t % 6 === 0) {  // the last fight is over: on to the next
    const last = (re) => lines.findLastIndex((l) => re.test(l));
    if (last(/^NET over/) > last(/^NET seat \\d stage/)) for (const g of games) { key(g, "keyDown", "Enter"); await sleep(60); key(g, "keyUp", "Enter"); }
  }
""")
put("browser.kill();\n// Every seat prints", r"""const main = lines.length;
let mapOk = !process.env.MAP;  // the other rounds and runs: not asked
if (drop) {
  let mark = main, late = null;
  const fresh = (re) => lines.slice(mark).filter((l) => re.test(l)).length;
  const wait = async (re, k, secs, act) => { const end = Date.now() + secs * 1000;
    while (fresh(re) < k && Date.now() < end) { if (act) await act(); await sleep(1000); } return fresh(re) >= k; };
  const tap = async (g) => { key(g, "keyDown", "Enter"); await sleep(60); key(g, "keyUp", "Enter"); };
  const alive = games.slice(0, live);
  const gone = lines.findIndex((l) => /^NET seat \d lost seat/.test(l)), opened = lines.findIndex((l) => /^NET room open again/.test(l));
  console.log(opened >= 0 && opened < gone ? "-- NOTE: the match was over BEFORE game 4 left: a CPU taking over in a live fight is not shown" : "-- the match still ran when game 4 left");
  // One rematch for every fighter named after the first n: his player joins, plays to frame 900 and leaves before the next one.
  const rounds = Math.max(1, fighters.length - n);
  for (let round = 1; round <= rounds; round++) {
    mark = round === 1 ? main : lines.length;
    if (late) { await call("Target.closeTarget", { targetId: late.targetId }); console.log("-- the newcomer leaves"); }
    let at = "the match did not end";
    console.log("-- rejoin " + round + ": everybody walks off");
    let ok = (round === 1 && !!find(/^NET room open again/)) || await wait(/^NET room open again/, 1, 240, () => alive.forEach((g) => key(g, "keyDown", "a")));
    alive.forEach((g) => key(g, "keyUp", "a"));
    if (ok) {
      at = "the newcomer did not reach everybody";
      await open("norender=1&join=" + room[1]);
      late = games[games.length - 1];
      const enter = async () => { await hold(late); await tap(late); };
      ok = await wait(/^NET link to seat \d open/, 2 * live, 75, enter);
      for (let i = 0; ok && i < 4; i++) { await enter(); await sleep(1500); }
      const all = [...alive, late];
      if (ok && process.env.MAP && round === 1) {  // the host: back to Rematch, right to Change map, Enter, one map on, Enter
        for (const k of ["a", "a", "a", "a", "a", "d", "Enter", "d", "Enter"]) { key(games[0], "keyDown", k); await sleep(60); key(games[0], "keyUp", k); await sleep(1500); }
      }
      if (ok) { at = "the rematch did not start"; ok = await wait(/^NET seat \d stage/, live + 1, 75, async () => { for (const g of process.env.MAP && round === 1 ? alive.slice(1) : alive) await tap(g); /* his pick was his Rematch: Enter again would open the maps again */ }); }
      if (ok) {
        at = "the rematch did not run to frame 900 for all";
        let t = 0;
        ok = await wait(/^NET seat \d frame 900 /, live + 1, 75, async () => {
          for (const w of ["d", "w", "s", "a", ""]) { t++;
            all.forEach((g, i) => { if (w) key(g, "keyDown", w); key(g, "keyDown", "k"); }); await sleep(60);
            all.forEach((g, i) => { key(g, "keyUp", "k"); if (w) key(g, "keyUp", w); if (t % 3 === i % 3) click(g); }); await sleep(120); }
        });
      }
    }
    const extra = lines.slice(mark);
    const from = extra.findIndex((l) => /^NET seat \d stage/.test(l)), sums = {}, seats = new Set();
    for (const l of from < 0 ? [] : extra.slice(from)) {
      const m = l.match(/^NET seat (\d) frame \d+\s+check (\d+) (\w+)/);
      if (m && m[2] !== "0") { (sums[m[2]] ??= {})[m[1]] = m[3]; seats.add(m[1]); }
    }
    const shared = Object.values(sums).filter((s) => Object.keys(s).length >= 2);
    console.log(`REJOIN ${round} ${ok ? "played" : "NOT SHOWN: " + at}; ${from < 0 ? "no match" : extra[from].replace(/^NET seat \d /, "")}; seats in the rematch: ${[...seats].sort().join(" ") || "none"}, check frames compared: ${shared.length}, mismatches: ${
      shared.filter((s) => new Set(Object.values(s)).size > 1).length}, desync lines: ${extra.filter((l) => l.startsWith("DESYNC")).length}, error lines: ${extra.filter((l) => !/^(NET|DESYNC)/.test(l)).length}`);
    if (process.env.MAP && round === 1) {
      const maps = (all) => all.map((l) => l.match(/^NET seat \d stage (\w+)/)?.[1]).filter(Boolean);
      const was = maps(lines.slice(0, main))[0], now = maps(extra);
      mapOk = ok && now.length === live + 1 && new Set(now).size === 1 && now[0] !== was && shared.length > 0
        && shared.every((s) => new Set(Object.values(s)).size === 1) && !extra.some((l) => l.startsWith("DESYNC"));
      console.log(`MAP ${mapOk ? "changed by the host" : "CHANGE FAILED"}: ${was} -> ${now.join(" ") || "no match"} (${now.length} of ${live + 1} pages)`);
    }
    if (!ok) break;
  }
  lines.splice(main); // the usual result below counts the first part alone
}
""")
swap("&& stageOk && picksOk", "&& stageOk && picksOk && mapOk")
open(p, "w", encoding="utf-8", newline="\n").write(t)
