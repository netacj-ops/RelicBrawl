// Tests for the accounts and the fights for rating in net/worker/src/index.js. Run:  node test/rated.test.mjs
// As rooms.test.mjs it runs the Worker's real source against a small stand-in for the runtime, here with node's own
// SQLite under the Ledger. No network, no Cloudflare. Any FAIL exits 1.
import { readFileSync } from "node:fs";
import { DatabaseSync } from "node:sqlite";

const src = readFileSync(new URL("../src/index.js", import.meta.url), "utf8")
  .replace(/^import \{ DurableObject \} from "cloudflare:workers";/m, "class DurableObject { constructor(ctx, env) { this.ctx = ctx; this.env = env; } }")
  + "\nexport { gain };";
class Sock {
  out = [];
  accept() {}
  send(text) { if (this.closed) throw new TypeError("closed"); this.out.push(JSON.parse(text)); }
  close(code, reason) { this.closed = { code, reason }; }
  serializeAttachment(a) { this.attachment = structuredClone(a); }
  deserializeAttachment() { return structuredClone(this.attachment); }
}
globalThis.WebSocketPair = function () { const a = new Sock(), b = new Sock(); a.peer = b; return [a, b]; };
globalThis.WebSocketRequestResponsePair = class {};
const RealResponse = globalThis.Response;
globalThis.Response = class { constructor(body, init = {}) { if (!init.webSocket) return new RealResponse(body, init); this.webSocket = init.webSocket; this.status = init.status; } };
globalThis.Request = class { constructor(url, init) { this.url = String(url); this.headers = init.headers; } };
let skip = 0;
const realNow = Date.now.bind(Date);
Date.now = () => realNow() + skip;
const mod = await import("data:text/javascript;base64," + Buffer.from(src).toString("base64"));

const PAGE = "https://relic-brawl-online.scratch-2026-11-27-0a6e7c.workers.dev";
const DAY = 86400000;
const key = (n) => n.toString(16).padStart(32, "0");

function world() {
  const db = new DatabaseSync(":memory:");
  const run = (q, ...v) => {
    const rows = v.length || /^\s*SELECT/i.test(q) ? db.prepare(q).all(...v) : (db.exec(q), []);
    return { toArray: () => rows, one: () => rows[0] };
  };
  const books = new mod.Ledger({ storage: { sql: { exec: run }, transactionSync(f) {
    db.exec("BEGIN");
    try { const r = f(); db.exec("COMMIT"); return r; } catch (e) { db.exec("ROLLBACK"); throw e; }
  } } }, {});
  const w = { db, books, down: false, rooms: new Map() };
  const stub = new Proxy({}, { get: (_, f) => async (...a) => { if (w.down) throw new Error("unreachable"); return structuredClone(books[f](...structuredClone(a))); } });
  w.env = {
    LEDGER: { idFromName: (n) => n, get: () => stub },
    ROOM: { idFromName: (n) => n, get: (n) => {
      if (!w.rooms.has(n)) {
        const kept = new Map();
        const ctx = { socks: [], acceptWebSocket(s) { this.socks.push(s); }, getWebSockets() { return this.socks.filter((s) => !s.closed && !s.gone); },
          setWebSocketAutoResponse() {}, getWebSocketAutoResponseTimestamp: (s) => s.pong ?? null, alarm: null,
          storage: { kv: { get: (k) => structuredClone(kept.get(k)), put: (k, v) => kept.set(k, structuredClone(v)) },
            getAlarm: async () => ctx.alarm, setAlarm: async (t) => { ctx.alarm = t; }, deleteAll: async () => { kept.clear(); ctx.alarm = null; }, kept } };
        w.rooms.set(n, new mod.Room(ctx, w.env));
      }
      return w.rooms.get(n);
    } },
  };
  w.join = async (path, account) => {
    const res = await mod.default.fetch({ url: "https://rooms.test/room/" + path, headers: new Headers({ Upgrade: "websocket", Origin: PAGE }) }, w.env);
    const s = res.webSocket.peer, room = [...w.rooms.values()].find((r) => r.ctx.socks.includes(s));
    const c = { s, room, say: (m) => room.webSocketMessage(s, JSON.stringify(m)), last: (k) => s.out.findLast((m) => k in m),
      leave: () => { s.gone = true; return room.webSocketClose(s); }, ping: () => { s.pong = new Date(Date.now()); } };
    if (!room) return c;
    await c.say({ hello: "b", seats: 8 });
    if (account) await c.say({ account });
    return c;
  };
  // The alarm, if it is due `ms` from now.
  w.wait = async (ms, room) => {
    skip += ms;
    if (room.ctx.alarm && room.ctx.alarm <= Date.now()) { room.ctx.alarm = null; await room.alarm(); }
  };
  w.post = async (body, headers = {}) => (await mod.default.fetch({ url: "https://rooms.test/account", method: "POST", headers: new Headers({ Origin: PAGE, ...headers }),
    text: async () => (typeof body === "string" ? body : JSON.stringify(body)) }, w.env)).json();
  w.rating = (n) => db.prepare("SELECT rating FROM player ORDER BY id").all()[n].rating;
  w.set = (n, r) => db.prepare("UPDATE player SET rating = ? WHERE id = ?").run(r, n + 1);
  return w;
}
// Two players in a room with an accepted fight of `kind`, both games begun.
async function fight(w, kind, a = key(1), b = key(2), begun = true) {
  const host = await w.join("new", a), guest = await w.join(host.last("you").code, b);
  await host.say({ kind });
  const offer = host.last("offer");
  if (!offer) return { host, guest };
  await host.say({ answer: offer.offer, yes: true });
  await guest.say({ answer: offer.offer, yes: true });
  const id = host.last("go")?.go;
  if (begun) for (const c of [host, guest]) await c.say({ began: id });
  return { host, guest, offer, id, room: host.room };
}
const end = (id, winner, more = {}) => ({ report: id, winner, frame: 4000, sum: 77, ...more });
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
let fails = 0;
const check = (name, ok, detail) => { if (!ok) fails++; console.log(`${ok ? "PASS" : "FAIL"}  ${name}${ok ? "" : "\n      " + JSON.stringify(detail)}`); };

// 1. The sums, by hand: expected = 1 / (1 + 10^((theirs - mine) / 400)).
check("equal: ranked 16, duel 100", same([mod.gain("ranked", 1200, 1200), mod.gain("duel", 1200, 1200)], [16, 100]));
check("400 above: expected 10/11, so 3 and 18", same([mod.gain("ranked", 1600, 1200), mod.gain("duel", 1600, 1200)], [3, 18]));
check("400 below: expected 1/11, so 29 and 182", same([mod.gain("ranked", 1200, 1600), mod.gain("duel", 1200, 1600)], [29, 182]));
check("nobody gives more than he has", mod.gain("duel", 1200, 40) === 0 && mod.gain("duel", 50, 60) === 60);

// 2. A duel from the choice to the new numbers, and its messages told twice.
{
  const w = world();
  const { host, guest, offer, id, room } = await fight(w, "duel");
  check("the stake is shown to each from his side", same([offer.me, offer.them, offer.win, offer.lose], [1200, 1200, 100, 100]) && guest.last("offer").win === 100, offer);
  await host.say(end(id, 1));
  check("one word alone counts for nothing yet", w.rating(0) === 1200 && !host.last("result"));
  await host.say(end(id, 0)); // he thinks better of it
  await guest.say(end(id, 1));
  check("both agree: 1100 and 1300, told to both", same([w.rating(0), w.rating(1)], [1100, 1300]) && guest.last("result").winner === 1 && guest.last("result").points === 100 &&
    same(host.last("mmr").mmr, [[0, 1100], [1, 1300]]), host.s.out);
  await guest.say(end(id, 1)); await host.say(end(id, 1)); await room.alarm();
  check("told again: nothing moves", same([w.rating(0), w.rating(1)], [1100, 1300]));
  check("and the same result taken to the Ledger twice counts once", w.books.settle(id, "duel", 2, 1, 100).points === 100 && w.rating(1) === 1300);
  check("nothing of the fight stays in the room", room.ctx.storage.kept.size === 0 && !host.s.attachment.match);
  const again = await fight(w, "duel");
  check("one duel a day for a pair", !again.offer && /today's Honor Duel/.test(again.host.last("why")?.why), again.host.s.out);
  for (let i = 0; i < 3; i++) { const f = await fight(w, "ranked"); await f.host.say(end(f.id, 0)); await f.guest.say(end(f.id, 0)); }
  const fourth = await fight(w, "ranked", key(2), key(1)); // the other one is the host
  check("three ranked matches a day for a pair, whoever hosts", !fourth.offer && /today's ranked/.test(fourth.host.last("why")?.why), fourth.host.s.out);
  check("against somebody else it goes on", !!(await fight(w, "ranked", key(1), key(3))).offer);
  skip += DAY;
  check("and the next day too", !!(await fight(w, "duel")).offer);
}

// 3. Who won, when the games do not simply agree.
{
  const w = world();
  const settled = async (f) => { const r = f.host.last("result") ?? f.guest.last("result"); return r && [r.winner, r.points]; };
  let f = await fight(w, "duel");
  await f.host.say(end(f.id, 0)); await f.guest.say(end(f.id, 1));
  check("both claim the win: no contest", same(await settled(f), [-1, 0]) && w.rating(0) === 1200);
  f = await fight(w, "duel");
  await f.host.say(end(f.id, 0)); await f.guest.say(end(f.id, 0, { sum: 78 }));
  check("another checksum: no contest", same(await settled(f), [-1, 0]));
  f = await fight(w, "duel", key(1), key(3));
  await f.host.say({ report: f.id, lost: 1 }); await f.guest.say({ report: f.id, lost: 1 });
  check("cut off from each other, both still here: no contest", same(await settled(f), [-1, 0]));
  f = await fight(w, "duel", key(1), key(4));
  await f.host.say({ kick: 1 });
  check("a host cannot put the other out of a running fight", !f.guest.s.closed);
  await f.guest.leave();
  check("a closed room socket alone ends nothing", !f.host.last("result"));
  await f.host.say({ report: f.id, lost: 1 });
  check("tab closed: the leaver loses", same(await settled(f), [0, 100]) && w.rating(0) === 1300, f.host.s.out);
  f = await fight(w, "duel", key(5), key(6));
  skip += 60000; f.host.ping();
  await f.host.say({ report: f.id, lost: 1 });
  f.host.ping();
  await w.wait(14000, f.room);
  check("the silent one has 15 s", !f.host.last("result"));
  await w.wait(1500, f.room);
  check("silent (cable out, tab hidden): he loses", same(await settled(f), [0, 100]), f.host.s.out);
  f = await fight(w, "duel", key(7), key(8));
  await f.host.say({ report: f.id, lost: 1 }); await f.guest.say({ report: f.id, left: 1 });
  check("a game that says it stood still loses", same(await settled(f), [0, 100]));
  f = await fight(w, "duel", key(9), key(10));
  await f.guest.leave(); await f.host.say(end(f.id, 1));
  check("the winner closed his game too soon: no contest, not a loss", same(await settled(f), [-1, 0]));
  f = await fight(w, "duel", key(11), key(12), false);
  await f.host.say({ began: f.id }); await f.guest.leave();
  check("his going alone says nothing yet", !f.host.last("result"));
  await f.host.say({ report: f.id, lost: 1 });
  check("left before both games had begun: nothing is lost", same(await settled(f), [-1, 0]) && !f.host.s.attachment.locked);
  f = await fight(w, "duel", key(13), key(14));
  w.down = true;
  await f.host.say(end(f.id, 0)); await f.guest.say(end(f.id, 0));
  await f.host.leave(); await f.guest.leave();
  w.down = false;
  await w.wait(16000, f.room);
  check("the Ledger away at the end: the result is taken there again, though both have gone", w.db.prepare("SELECT count(*) AS n FROM result WHERE id = ?").get(f.id).n === 1);
}

// 3b. A game that never says it began, and so would never lose.
{
  const w = world();
  const quiet = async (a, b, leaves) => {
    const f = await fight(w, "ranked", a, b, false);
    if (!f.offer) return f;
    await f.host.say({ began: f.id });
    if (leaves) await f.guest.leave(); else await f.guest.say(end(f.id, 0));
    await f.host.say(end(f.id, 0));
    return f;
  };
  const notes = (n) => w.db.prepare("SELECT count(*) AS n FROM dispute WHERE player = ?").get(n).n;
  let f = await quiet(key(1), key(2), false);
  check("quiet to the end: no contest, noted against him alone", same([f.host.last("result").winner, notes(1), notes(2)], [-1, 0, 1]), f.host.s.out);
  f = await quiet(key(1), key(2), true);
  check("the same with his room socket closed; one player can note him only once", same([f.host.last("result").winner, notes(1), notes(2)], [-1, 0, 1]), f.host.s.out);
  await quiet(key(3), key(2), true); await quiet(key(4), key(2), false);
  check("after three players he may not fight for rating", notes(2) === 3 && !(await quiet(key(5), key(2), false)).offer);
  check("the others may", !!(await fight(w, "ranked", key(1), key(3))).offer);
  f = await fight(w, "ranked", key(6), key(7), false);
  await f.host.say({ began: f.id }); await f.host.say(end(f.id, 1));
  check("one who tells his own loss accuses nobody", same([f.host.last("result").winner, w.db.prepare("SELECT count(*) AS n FROM dispute WHERE id LIKE 'quiet 6'").get().n], [-1, 0]));
}

// 4. Three disputed ends in a week.
{
  const w = world();
  for (let i = 0; i < 3; i++) { const f = await fight(w, "ranked", key(1), key(2 + i)); await f.host.say(end(f.id, 0)); await f.guest.say(end(f.id, 1)); }
  const f = await fight(w, "ranked", key(1), key(9));
  check("after three no rated fight", !f.offer && /disputed/.test(f.host.last("why")?.why), f.host.s.out);
  check("who had one may go on", !!(await fight(w, "ranked", key(2), key(9))).offer);
  skip += 7 * DAY;
  check("a week later he may again", !!(await fight(w, "ranked", key(1), key(9))).offer);
  let g = await fight(w, "ranked", key(1), key(9));
  await g.host.say(end(g.id, 0)); skip += 16000; g.guest.ping(); await g.room.alarm();
  check("one tells the end, the other is here and says nothing: disputed too", g.host.last("result")?.winner === -1 && w.db.prepare("SELECT count(*) AS n FROM dispute WHERE player = 1").get().n === 4);
}

// 5. The room itself: consent, who may pick, a third player, an old page, no Ledger.
{
  const w = world();
  let host = await w.join("new", key(1)), guest = await w.join(host.last("you").code, key(2));
  check("everybody sees the ratings", same(host.last("mmr").mmr, [[0, 1200], [1, 1200]]));
  await guest.say({ kind: "duel" });
  check("a guest cannot pick", !host.last("offer"));
  await host.say({ kind: "duel" });
  const id = host.last("offer").offer;
  await host.say({ answer: id, yes: true }); await host.say({ answer: id, yes: true });
  check("the host alone starts nothing", !host.last("go"));
  await guest.say({ answer: id, yes: 1 });
  check("a no, or anything that is no yes, calls it off", /declined/.test(host.last("why")?.why) && !host.last("go"));
  await guest.say({ answer: id, yes: true });
  check("an old offer cannot be answered", !host.last("go"));
  await host.say({ kind: "ranked" });
  const third = await w.join(host.last("you").code, key(3));
  check("a third player calls it off", /Only two/.test(host.last("why")?.why) && third.last("you").you === 2);
  for (const bad of [{ kind: "constructor" }, { kind: 5 }, { kind: ["duel"] }, { kind: null }, { answer: {} }, { report: "", winner: 0 }, { began: "" }, { account: 7 }]) await host.say(bad);
  check("nonsense does nothing", !host.s.closed && !host.last("go"));
  host = await w.join("new", key(1)); guest = await w.join(host.last("you").code, key(1));
  await host.say({ kind: "duel" });
  check("the same account twice is refused", /same account/.test(host.last("why")?.why));
  const f = await fight(w, "duel", key(4), key(5));
  for (const r of [{ winner: 1.5 }, { winner: 9 }, { frame: 0 }, { frame: "9" }, { sum: -1 }, { sum: 2 ** 32 }]) await f.guest.say(end(f.id, 0, r));
  await f.host.say(end(f.id, 0));
  check("a report out of range is no report", !f.host.last("result"));
  // A page of before: it says hello, gets its seat, relays and locks, and knows none of this.
  host = await w.join("new"); guest = await w.join(host.last("you").code);
  await guest.say({ to: 0, type: "offer", sdp: "x" }); await host.say({ lock: 1 });
  check("an old page plays as before", host.last("sdp").sdp === "x" && !host.last("mmr") && (await w.join(host.last("you").code)).s.out[0].error === "That match has already started");
  await host.say({ kind: "duel" });
  check("with a friend who has no account there is no offer", !guest.last("offer"));
  w.down = true;
  host = await w.join("new", key(1)); guest = await w.join(host.last("you").code, key(2));
  await host.say({ kind: "duel" });
  check("the Ledger away: the friends' room goes on", guest.last("you").you === 1 && !host.last("offer"));
  delete w.env.LEDGER;
  host = await w.join("new", key(1));
  await host.say({ kind: "duel" });
  check("no Ledger: nothing rated is offered", !("rated" in host.last("you")) && !host.last("kind") && !host.last("mmr"));
}

// 6. Accounts.
{
  const w = world();
  const K = "0123456789abcdef0123456789abcdef";
  const data = JSON.stringify({ name: "BO", wins: 4 });
  let r = await w.post({ do: "save", key: K, rev: 0, data });
  check("made by the first save", r.rev === 1 && r.rating === 1200 && !("data" in r), r);
  r = await w.post({ do: "load", key: K });
  check("the code brings it to another device", r.data === data && r.rev === 1, r);
  check("only the hash is kept, and it is not told", !JSON.stringify(w.db.prepare("SELECT * FROM player").all()).includes(K) && !("hash" in r));
  await w.post({ do: "save", key: K, rev: 1, data: '{"wins":5}' });
  r = await w.post({ do: "save", key: K, rev: 1, data: '{"wins":1}' });
  check("a device that is behind gets the newer one back and overwrites nothing", r.newer === 1 && r.data === '{"wins":5}', r);
  for (const [why, body] of Object.entries({ "no key": { do: "load" }, "a short key": { do: "load", key: "ab" }, "capitals": { do: "load", key: K.toUpperCase() }, "a list": [], "null": "null", "no JSON": "{",
    "data that is no text": { do: "save", key: K, rev: 2, data: {} }, "data that is a list": { do: "save", key: K, rev: 2, data: "[]" }, "broken data": { do: "save", key: K, rev: 2, data: "{" },
    "too much": { do: "save", key: K, rev: 2, data: JSON.stringify({ a: "x".repeat(16000) }) }, "the key in the data": { do: "save", key: K, rev: 2, data: JSON.stringify({ k: K }) },
    "a strange rev": { do: "save", key: K, rev: -1, data }, "nothing known": { do: "rating", key: K, rev: 2, data, rating: 9999 } })) check(`refused: ${why}`, !!(await w.post(body)).error);
  check("and nothing of it was kept", (await w.post({ do: "load", key: K })).rev === 2 && w.rating(0) === 1200);
  let tries = 0;
  w.env.ACCOUNTS = { limit: async () => ({ success: ++tries <= 20 }) };
  let wrong = 0;
  for (let i = 0; i < 30; i++) wrong += (await w.post({ do: "load", key: key(5000 + i) }, { "CF-Connecting-IP": "203.0.113.9" })).error === "No such account";
  check("a wrong code many times: 20, then the door is shut", wrong === 20);
  check("and trying made no accounts", w.db.prepare("SELECT count(*) AS n FROM player").get().n === 1);
  delete w.env.ACCOUNTS;
  const evil = await mod.default.fetch({ url: "https://rooms.test/account", method: "POST", headers: new Headers({ Origin: "https://evil.example" }), text: async () => JSON.stringify({ do: "load", key: K }) }, w.env);
  check("another site's page is refused", evil.status === 403);
  const f = await fight(w, "duel", K, key(2)); await f.host.say(end(f.id, 0)); await f.guest.say(end(f.id, 0));
  const g = await fight(w, "ranked", K, key(2)); await g.host.say(end(g.id, 0)); await g.guest.say(end(g.id, 1));
  // His page: only what may be seen, only while everyone may look, under a code of its own.
  const page = { name: "ACE", card: "camp", title: "win_1", fighter: "huscarl", alt: 2, wins: 4, matches: 9, kos: 11, streak: 3, marks: { huscarl: 2 }, titles: [3, 1, 0], show: ["win_1"] };
  const mine = await w.post({ do: "load", key: K });
  const put = (who, p) => w.post({ do: "save", key: K, rev: mine.rev, data: mine.data, who, page: p });
  check("no page until he says so", mine.code === undefined);
  const open = await put(0, page);
  check("everyone may look: a code of 8 letters", /^[A-Z2-9]{8}$/.test(open.code) && open.who === 0, open);
  const seen = await w.post({ do: "look", code: open.code });
  check("the page is what he showed, with the rating and the duels and nothing else", same(seen, { page, rating: 1300, duels: [1, 0] }), seen);
  check("the code stays when the page changes", (await put(0, { ...page, wins: 5 })).code === open.code && (await w.post({ do: "look", code: open.code })).page.wins === 5);
  for (const [why, bad] of Object.entries({ "an unknown field": { ...page, mail: "x" }, "a long name": { ...page, name: "ABCDEFGHIJK" }, "signs in the name": { ...page, name: "<b>" }, "a wrong number": { ...page, wins: -1 }, "a mark too high": { ...page, marks: { huscarl: 6 } }, "a list": [], "none": undefined }))
    check(`page refused: ${why}`, !!(await put(0, bad)).error);
  check("a strange who is refused", !!(await put(3, page)).error);
  for (const who of [1, 2]) {
    check("shut: no code, and nothing of it kept", (await put(who, page)).code === "" && w.db.prepare("SELECT data FROM page").get().data === "");
    check("the old code opens nothing, in the same words as a wrong one", (await w.post({ do: "look", code: open.code })).error === (await w.post({ do: "look", code: "ABCDEFGH" })).error);
  }
  const again = await put(0, page);
  check("opened again it has another code", again.code !== open.code && !!(await w.post({ do: "look", code: again.code })).page);
  for (const code of [7, null, "", "abc", "' OR 1=1"]) check(`no such code: ${code}`, !!(await w.post({ do: "look", code })).error);
  let tried = 0, door = 0;
  w.env.ACCOUNTS = { limit: async () => ({ success: ++door <= 20 }) };
  for (let i = 0; i < 30; i++) tried += /Too many/.test((await w.post({ do: "look", code: "ABCDEFGH" }, { "CF-Connecting-IP": "203.0.113.77" })).error);
  check("codes cannot be tried for long", tried === 10, tried);
  delete w.env.ACCOUNTS;
  await w.post({ do: "delete", key: K });
  check("deleted: its page is gone", !!(await w.post({ do: "look", code: again.code })).error && w.db.prepare("SELECT count(*) AS n FROM page").get().n === 0);
  const left = (q) => w.db.prepare(`SELECT count(*) AS n FROM ${q}`).get().n;
  check("delete leaves nothing of him", left("player") === 1 && left("player WHERE id = 1") === 0 && left("result") === 0 && left("dispute WHERE player = 1") === 0);
  check("the other keeps his number", w.db.prepare("SELECT rating FROM player WHERE id = 2").get().rating === 1100);
  check("gone for his other device too", (await w.post({ do: "save", key: K, rev: 2, data })).gone === 1 && !!(await w.post({ do: "load", key: K })).error);
  w.books.spent = 40000;
  check("past the day's writes saves are refused, results still count", !!(await w.post({ do: "save", key: key(77), rev: 0, data })).error && !!w.books.settle("x", "ranked", 2, 2, 0));
  w.down = true;
  check("unreachable is said in words", /cannot be reached/.test((await w.post({ do: "load", key: K })).error));
}

console.log(fails === 0 ? "\nall checks passed" : `\n${fails} check(s) FAILED`);
process.exit(fails === 0 ? 0 : 1);
