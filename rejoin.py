"""Adds a second part to the four-player check: after the usual 60 s everybody walks off until the match ends, the room opens again,
a newcomer takes the free seat and all play the rematch. The usual result stays as it was; this part prints its own REJOIN line."""
import sys
p = sys.argv[1]
t = open(p, encoding="utf-8").read()


def put(before, new):
    global t
    assert t.count(before) == 1, before
    t = t.replace(before, new + before)


put("  const net = ${JSON.stringify(process.env.NET", """  const say = WebSocket.prototype.send;  // the host tells the room server that people may join again: the match is decided
  WebSocket.prototype.send = function (d) {
    try { if ((typeof d === "string" ? d : new TextDecoder().decode(new Uint8Array(d.buffer || d).slice())).includes('"lock":0')) console.log("NET room open again"); } catch {}
    return say.call(this, d); };
""")
put("browser.kill();\n// Every seat prints", r"""const main = lines.length;
{
  const fresh = (re) => lines.slice(main).filter((l) => re.test(l)).length;
  const wait = async (re, k, secs, act) => { const end = Date.now() + secs * 1000;
    while (fresh(re) < k && Date.now() < end) { if (act) await act(); await sleep(1000); } return fresh(re) >= k; };
  const tap = async (g) => { key(g, "keyDown", "Enter"); await sleep(60); key(g, "keyUp", "Enter"); };
  const alive = games.slice(0, live);
  let at = "the match did not end";
  const gone = lines.findIndex((l) => /^NET seat \d lost seat/.test(l)), opened = lines.findIndex((l) => /^NET room open again/.test(l));
  console.log(opened >= 0 && opened < gone ? "-- NOTE: the match was over BEFORE game 4 left: a CPU taking over in a live fight is not shown" : "-- the match still ran when game 4 left");
  console.log("-- rejoin: everybody walks off");
  let ok = !!find(/^NET room open again/) || await wait(/^NET room open again/, 1, 240, () => alive.forEach((g) => key(g, "keyDown", "a")));
  alive.forEach((g) => key(g, "keyUp", "a"));
  if (ok) {
    at = "the newcomer did not reach everybody";
    await open("norender=1&join=" + room[1]);
    const late = games[games.length - 1];
    const enter = async () => { await hold(late); await tap(late); };
    ok = await wait(/^NET link to seat \d open/, 2 * live, 75, enter);
    for (let i = 0; ok && i < 4; i++) { await enter(); await sleep(1500); }
    const all = [...alive, late];
    if (ok) { at = "the rematch did not start"; ok = await wait(/^NET seat \d stage/, live + 1, 75, async () => { for (const g of alive) await tap(g); }); }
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
  const extra = lines.splice(main); // the usual result below counts the first part alone
  const from = extra.findIndex((l) => /^NET seat \d stage/.test(l)), sums = {}, seats = new Set();
  for (const l of from < 0 ? [] : extra.slice(from)) {
    const m = l.match(/^NET seat (\d) frame \d+\s+check (\d+) (\w+)/);
    if (m && m[2] !== "0") { (sums[m[2]] ??= {})[m[1]] = m[3]; seats.add(m[1]); }
  }
  const shared = Object.values(sums).filter((s) => Object.keys(s).length >= 2);
  console.log(`REJOIN ${ok ? "played" : "NOT SHOWN: " + at}; seats in the rematch: ${[...seats].sort().join(" ") || "none"}, check frames compared: ${shared.length}, mismatches: ${
    shared.filter((s) => new Set(Object.values(s)).size > 1).length}, desync lines: ${extra.filter((l) => l.startsWith("DESYNC")).length}, error lines: ${extra.filter((l) => !/^(NET|DESYNC)/.test(l)).length}`);
}
""")
open(p, "w", encoding="utf-8", newline="\n").write(t)
