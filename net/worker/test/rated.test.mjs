// Tests for the accounts and the fights for rating in net/worker/src/index.js. Run:  node test/rated.test.mjs
// As rooms.test.mjs it runs the Worker's real source against a small stand-in for the runtime, here with node's own
// SQLite under the Ledger. No network, no Cloudflare. Any FAIL exits 1.
import { readFileSync, readdirSync } from "node:fs";
import { DatabaseSync } from "node:sqlite";

const src = readFileSync(new URL("../src/index.js", import.meta.url), "utf8")
  .replace(/^import \{ DurableObject \} from "cloudflare:workers";/m, "class DurableObject { constructor(ctx, env) { this.ctx = ctx; this.env = env; } }")
  + "\nexport { gain, FIGHTERS };";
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

function world(db = new DatabaseSync(":memory:"), line = [], mark = { slate: 1 }) { // `mark`: what its pages tell of their slate
  const run = (q, ...v) => {
    const rows = v.length || /^\s*(SELECT|PRAGMA)/i.test(q) ? db.prepare(q).all(...v) : (db.exec(q), []);
    return { toArray: () => rows, one: () => rows[0] };
  };
  const books = new mod.Ledger({ acceptWebSocket: (s) => line.push(s), getWebSockets: () => line.filter((s) => !s.closed && !s.gone), setWebSocketAutoResponse() {},
    getWebSocketAutoResponseTimestamp: (s) => s.pong ?? null, storage: { sql: { exec: run }, transactionSync(f) {
    db.exec("BEGIN");
    try { const r = f(); db.exec("COMMIT"); return r; } catch (e) { db.exec("ROLLBACK"); throw e; }
  } } }, {});
  const w = { db, books, down: false, writes: 0, rooms: new Map() };
  const stub = new Proxy({}, { get: (_, f) => f === "fetch" ? () => books.fetch() : async (...a) => { if (w.down) throw new Error("unreachable"); return structuredClone(books[f](...structuredClone(a))); } });
  w.env = {
    LEDGER: { idFromName: (n) => n, get: () => stub },
    ROOM: { idFromName: (n) => n, get: (n) => {
      if (!w.rooms.has(n)) {
        const kept = new Map();
        const ctx = { socks: [], acceptWebSocket(s) { this.socks.push(s); }, getWebSockets() { return this.socks.filter((s) => !s.closed && !s.gone); },
          setWebSocketAutoResponse() {}, getWebSocketAutoResponseTimestamp: (s) => s.pong ?? null, alarm: null,
          storage: { kv: { get: (k) => structuredClone(kept.get(k)), put: (k, v) => { w.writes++; kept.set(k, structuredClone(v)); } },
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
    if (account) await c.say({ account, ...mark });
    return c;
  };
  // A game on the friends' line.
  w.game = async (hello, more = {}) => {
    const s = (await mod.default.fetch({ url: "https://rooms.test/friends", headers: new Headers({ Upgrade: "websocket", Origin: PAGE }) }, w.env)).webSocket.peer;
    const c = { s, say: (m) => w.books.webSocketMessage(s, JSON.stringify(m)), last: (k) => s.out.findLast((m) => k in m), leave: () => { s.gone = true; return w.books.webSocketClose(s); } };
    await c.say({ hello, ...mark, name: "N" + parseInt(hello, 16), card: { title: "" }, show: true, ...more });
    return c;
  };
  // The alarm, if it is due `ms` from now.
  w.wait = async (ms, room) => {
    skip += ms;
    if (room.ctx.alarm && room.ctx.alarm <= Date.now()) { room.ctx.alarm = null; await room.alarm(); }
  };
  w.post = async (body, headers = {}) => {
    const text = typeof body === "string" ? body : JSON.stringify(Array.isArray(body) ? body : { ...mark, ...body });
    return (await mod.default.fetch({ url: "https://rooms.test/account", method: "POST", headers: new Headers({ Origin: PAGE, "Content-Length": String(Buffer.byteLength(text)), ...headers }), text: async () => text }, w.env)).json();
  };
  w.notes = (n) => db.prepare("SELECT count(*) AS n FROM dispute WHERE player = ?").get(n).n;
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
  check("cut off from each other, both still here: no contest, noted for both", same([...await settled(f), w.notes(3)], [-1, 0, 1]));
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
  const notes = w.notes;
  let f = await quiet(key(1), key(2), false);
  check("quiet to the end: no contest, noted against him alone", same([f.host.last("result").winner, notes(1), notes(2)], [-1, 0, 1]), f.host.s.out);
  f = await quiet(key(1), key(2), true);
  check("the same with his room socket closed; one player can note him only once", same([f.host.last("result").winner, notes(1), notes(2)], [-1, 0, 1]), f.host.s.out);
  for (const k of [3, 4, 5]) await quiet(key(k), key(2), k === 3);
  check("noted by four players he may still fight for rating", notes(2) === 4 && !!(await quiet(key(6), key(2), false)).offer);
  check("by five he may not", notes(2) === 5 && !(await quiet(key(7), key(2), false)).offer);
  check("the others may", !!(await fight(w, "ranked", key(1), key(3))).offer);
  const before = w.db.prepare("SELECT count(*) AS n FROM dispute").get().n;
  f = await fight(w, "ranked", key(6), key(7), false);
  await f.host.say({ began: f.id }); await f.host.say(end(f.id, 1));
  check("one who tells his own loss accuses nobody", same([f.host.last("result").winner, w.db.prepare("SELECT count(*) AS n FROM dispute").get().n], [-1, before]));
}

// 3c. A loser who would rather have no contest, and a room that may not be held or used up.
{
  const w = world();
  let f = await fight(w, "duel", key(1), key(2));
  await f.guest.say({ report: f.id, lost: 1 });
  skip += 15500; f.host.ping(); f.guest.ping();
  await w.wait(0, f.room);
  check("he says the other is lost, who is here and fights on: noted", same([f.host.last("result")?.winner, w.notes(1), w.notes(2)], [-1, 1, 1]), f.host.s.out);
  f = await fight(w, "duel", key(3), key(4));
  skip += 90000; f.host.ping();
  await f.host.say({ report: f.id, lost: 1 });
  skip += 15500; f.guest.ping(); f.host.ping();
  await w.wait(0, f.room);
  check("he cuts the players' link and says nothing: noted", same([f.host.last("result")?.winner, w.notes(4)], [-1, 1]), f.host.s.out);

  f = await fight(w, "duel", key(5), key(6), false);
  await f.host.say({ began: f.id });
  await w.wait(59000, f.room);
  check("one game has not begun: a minute's time", !f.host.last("result"));
  await w.wait(1500, f.room);
  check("then the fight is off, and nothing is noted", same([f.host.last("result")?.winner, w.notes(5), w.notes(6)], [-1, 0, 0]));
  await f.guest.say({ began: f.id }); await f.guest.say(end(f.id, 1));
  check("beginning once he is winning comes too late", w.rating(5) === 1200);
  await f.host.say({ kind: "ranked" });
  check("the host may pick again", f.host.last("offer").kind === "ranked");

  f = await fight(w, "duel", key(7), key(8));
  await w.wait(61000, f.room);
  check("both began: they fight as long as they like", !f.host.last("result"));
  f.host.ping();
  await f.host.say(end(f.id, 0)); await f.guest.say(end(f.id, 0));
  check("and it counts", f.host.last("result")?.winner === 0);
  f = await fight(w, "duel", key(9), key(10));
  await f.host.say({ report: f.id, lost: 1 }); await f.guest.leave();
  check("a report in the first minute has its own 15 s", f.host.last("result")?.winner === 0);
  f = await fight(w, "duel", key(11), key(12));
  await f.host.say({ report: f.id, lost: 1 }); f.host.ping();
  skip += 15500; f.host.ping(); await w.wait(0, f.room);
  check("also when the other only falls silent", f.host.last("result")?.winner === 0, f.host.s.out);

  f = await fight(w, "duel", key(13), key(14));
  await f.guest.leave();
  check("his room socket drops: the other is not told he left", !f.host.last("left") && !f.host.last("result"));
  check("and nobody takes his seat", (await w.join(f.host.last("you").code)).s.out[0].error === "That match has already started");
  await f.host.say(end(f.id, 0));
  check("the fight goes on to its end, then he is told", same(f.host.s.out.slice(-3).map((m) => Object.keys(m)[0]), ["result", "mmr", "left"]), f.host.s.out);

  f = await fight(w, "duel", key(15), key(16));
  const was = w.writes;
  for (let i = 0; i < 50; i++) { await f.host.say({ began: f.id }); await f.host.say(end(f.id, 0)); }
  check("the same word fifty times is written once", w.writes === was + 1, w.writes - was);

  // A report that comes in while the Ledger is asked.
  f = await fight(w, "duel", key(17), key(18));
  await f.host.say({ report: f.id, lost: 1 });
  skip += 15500; f.host.ping();
  const asked = f.room.alarm();
  await Promise.all([asked, f.guest.say(end(f.id, 1))]);
  check("a word during the settling changes nothing and is noted for nobody", same([f.host.last("result")?.winner, w.notes(17), w.notes(18), w.rating(16)], [0, 0, 0, 1300]), f.host.s.out);

  const host = await w.join("new", key(19)), guest = await w.join(host.last("you").code, key(20));
  for (let i = 0; i < 30; i++) await host.say({ kind: i % 2 ? "duel" : "ranked" });
  check("twenty offers a room's host, no more", guest.s.out.filter((m) => m.offer).length === 20 && /new one/.test(host.last("why")?.why));
  await host.say({ kick: 1 });
  check("without a fight he may put a guest out", !!guest.s.closed);
}

// 4. Disputed ends with five players in a week.
{
  const w = world();
  for (let i = 0; i < 6; i++) { const f = await fight(w, "ranked", key(1), key(i < 2 ? 2 : 1 + i)); await f.host.say(end(f.id, 0)); await f.guest.say(end(f.id, 1)); }
  const f = await fight(w, "ranked", key(1), key(9));
  check("after five no rated fight", !f.offer && /disputed/.test(f.host.last("why")?.why), f.host.s.out);
  check("who had one may go on", !!(await fight(w, "ranked", key(2), key(9))).offer);
  skip += 7 * DAY;
  check("a week later he may again", !!(await fight(w, "ranked", key(1), key(9))).offer);
  let g = await fight(w, "ranked", key(1), key(9));
  await g.host.say(end(g.id, 0)); skip += 16000; g.guest.ping(); await g.room.alarm();
  check("one tells the end, the other is here and says nothing: disputed too", g.host.last("result")?.winner === -1 && w.db.prepare("SELECT count(*) AS n FROM dispute WHERE player = 1").get().n === 6);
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
// What the second reading found.
{
  const w = world();
  w.books.seat("old", 1);
  w.books.made = 2000;
  for (let i = 0; i < 30000; i++) try { w.books.seat("junk" + i, 1); } catch {}
  check("refused newcomers use up nothing: the others can still save", w.books.spent < 10 && !w.books.save("old", 0, "{}", 1).error);
  const two = world(), a = two.books.seat("a", 1).id, b = two.books.seat("b", 1).id, c = two.books.seat("c", 1).id;
  for (let i = 0; i < 40; i++) two.books.offer("ranked", a, b);
  check("forty offers a day for one player, whoever it is with", !two.books.offer("ranked", a, c).gains && !two.books.offer("ranked", c, b).gains);
  skip += DAY;
  check("and the next day again", !!two.books.offer("ranked", a, c).gains);
}
{
  const w = world(), f = await fight(w, "ranked", key(1), key(2));
  await f.host.say(end(f.id, 0));
  await f.room.webSocketClose(f.guest.s); // as the runtime may do it: the socket is still listed while it closes
  check("the host hears that he left, though his closing socket is still listed", f.host.last("left")?.left === 1 && f.host.last("result")?.winner === 0, f.host.s.out);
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
  await w.post({ do: "delete", key: K });
  const left = (q) => w.db.prepare(`SELECT count(*) AS n FROM ${q}`).get().n;
  check("delete leaves nothing of him", left("player") === 1 && left("player WHERE id = 1") === 0 && left("result") === 0 && left("dispute WHERE player = 1") === 0);
  check("the other keeps his number", w.db.prepare("SELECT rating FROM player WHERE id = 2").get().rating === 1100);
  check("gone for his other device too", (await w.post({ do: "save", key: K, rev: 2, data })).gone === 1 && !!(await w.post({ do: "load", key: K })).error);
  check("a body of unknown length is not read", (await w.post({ do: "load", key: K }, { "Content-Length": "" })).error === "Too much");
  check("its size is counted in bytes", !!(await w.post({ do: "save", key: key(70), rev: 0, data: JSON.stringify({ a: "\u00e9".repeat(9000) }) })).error);
  await w.post({ do: "save", key: key(71), rev: 0, data });
  await w.post({ do: "save", key: key(72), rev: 0, data });
  skip += 170 * DAY;
  await w.post({ do: "load", key: key(72) });
  skip += 11 * DAY;
  await w.post({ do: "save", key: key(73), rev: 0, data });
  check("unused for half a year and never fought: deleted; who came by or has fought stays", !!(await w.post({ do: "load", key: key(71) })).error &&
    !(await w.post({ do: "load", key: key(72) })).error && !(await w.post({ do: "load", key: key(2) })).error);
  w.books.made = 2000;
  check("past the day's new accounts only they are refused", !!(await w.post({ do: "save", key: key(77), rev: 0, data })).error && (await w.post({ do: "save", key: key(73), rev: 1, data: '{"wins":7}' })).rev === 2);
  w.books.spent = 40000;
  check("past the day's writes saves are refused, results still count", !!(await w.post({ do: "save", key: key(77), rev: 0, data })).error && !!w.books.settle("x", "ranked", 2, 2, 0));
  w.down = true;
  check("unreachable is said in words", /cannot be reached/.test((await w.post({ do: "load", key: K })).error));
}

{ // friends
  const w = world();
  const host = await w.join("new", key(1)), code = host.last("you").code;
  const guest = await w.join(code, key(2));
  const mute = await w.join(code);
  const a = host.s.attachment.player, b = guest.s.attachment.player;
  check("the room says that it knows friends", host.last("you").friends === 1);
  await mute.say({ befriend: 0 });
  check("without an account nobody asks", !!mute.last("befriend").why && !host.last("befriend"));
  await host.say({ befriend: 2 });
  check("nor is one without asked", !!host.last("befriend").why);
  const on = await w.game(key(2));
  check("nobody yet", same(on.last("all").all, []));
  await host.say({ befriend: 1 });
  check("asked, and the other is told", same(host.last("befriend"), { befriend: 1, is: "asked", id: b }) && same(guest.last("befriend"), { befriend: 0, is: "asks", id: a }));
  check("his list too, without the asker's presence or rating", same(on.last("friend").friend, { id: a, is: "asks" }), on.s.out);
  const me = await w.game(key(1));
  check("asked alone shows nothing of the other", same(me.last("all").all, [{ id: b, is: "asked" }]), me.s.out);
  await on.say({ yes: 999 });
  await me.say({ yes: b });
  check("nobody says yes for somebody else", me.s.out.length === 1);
  await on.say({ yes: a });
  check("yes: friends, with card, rating and presence", same(me.last("friend").friend, { id: b, is: "friends", on: true, mmr: 1200, name: "N2", card: { title: "" } }) && on.last("friend").friend.name === "N1", me.s.out);
  check("the account says that there is somebody", (await w.post({ do: "load", key: key(1) })).friends === 1);

  await me.say({ call: b, code: "ABCDE" });
  check("an invitation arrives", same(on.last("call"), { call: a, code: "ABCDE" }) && me.last("called").there);
  await me.say({ call: b, code: "ABCDF" });
  check("not two at once", on.last("call").code === "ABCDE" && !me.last("called").there);
  skip += 6000;
  await on.say({ me: { name: "N2", card: {}, show: false } });
  check("switched off he is not there", same(me.last("friend").friend, { id: b, is: "friends", on: false, mmr: 1200 }));
  await me.say({ call: b, code: "ABCDG" });
  check("and cannot be called", on.last("call").code === "ABCDE" && !me.last("called").there);
  await on.say({ me: { name: "N2", card: {}, show: true } });
  skip += 200000;
  me.s.pong = new Date(Date.now());
  check("one who does not ping is not there", w.books.entry(a, b).on === false && w.books.entry(b, a).on === true);
  await on.leave();
  check("nor one who left", me.last("friend").friend.on === false);

  await host.say({ befriend: 1 });
  check("asked again: still friends", host.last("befriend").is === "friends");
  const again = await w.game(key(2));
  await again.say({ block: a });
  check("blocked: off the other's list, as if removed", same(me.last("friend").friend, { id: b, is: "" }) && again.last("friend").friend.is === "blocked");
  const told = guest.s.out.length, heard = again.s.out.length;
  await host.say({ befriend: 1 });
  check("he may ask, and learns nothing", same(host.last("befriend"), { befriend: 1, is: "asked", id: b }) && same(me.last("friend").friend, { id: b, is: "asked" }));
  check("and the other hears nothing of it", guest.s.out.length === told && again.s.out.slice(heard).every((m) => m.friend.is === "blocked"));
  await me.say({ remove: b });
  check("his taking it back leaves the block", w.books.between(b, a) === "blocked" && w.books.between(a, b) === "");
  await again.say({ remove: a });
  check("unblocked", w.books.between(b, a) === "" && w.db.prepare("SELECT count(*) AS n FROM friend").get().n === 0);

  await host.say({ befriend: 5 });
  check("nobody in that seat", host.last("befriend").why === "That player has left");
  const many = Array.from({ length: 125 }, (_, i) => w.books.seat("h" + i, 1).id);
  w.books.asks.clear();
  const r = many.slice(0, 21).map((id) => w.books.befriend(a, id));
  check("20 asks a day", r[19].is === "asked" && !!r[20].why);
  for (const id of many.slice(21)) { w.books.asks.clear(); w.books.befriend(a, id); }
  check("100 friends at most", w.db.prepare("SELECT count(*) AS n FROM friend WHERE player = ?").get(a).n === 100 && w.books.befriend(a, b).why === "Your list is full");
  check("never oneself", !!w.books.befriend(a, a).why);
  w.books.befriend(b, a);
  await w.post({ do: "delete", key: key(1) });
  check("delete takes every pair out and closes his line", w.db.prepare("SELECT count(*) AS n FROM friend").get().n === 0 && !!me.s.closed && same(again.last("friend").friend, { id: a, is: "" }));

  skip += 86400000;
  const near = await w.game(key(2));
  w.books.befriend(many[0], b);
  skip += 181 * 86400000;
  w.books.seat("new one", 1);
  check("an account that is swept takes its pairs along", w.db.prepare("SELECT count(*) AS n FROM friend").get().n === 0);
  check("a wrong first word closes the line", !!(await w.game("x")).s.closed);
  check("who has no account gets an empty list and no account", same((await w.game(key(99))).last("all").all, []) && (await w.post({ do: "load", key: key(99) })).error);
  await near.leave();

  w.env.LOBBY = { idFromName: (n) => n, get: () => ({ login: async () => [{ urls: ["turn:x"] }] }) };
  await w.env.ROOM.get("ABCDEFGH").strangers(["p1", "p2"]);
  const one = await w.join("ABCDEFGH?pass=p1", key(5)), two = await w.join("ABCDEFGH?pass=p2", key(6));
  check("strangers are never rated, nor shown a rating", one.last("you").friends === 1 && !one.last("you").rated && !one.last("mmr") && !two.last("mmr"));
  await one.say({ kind: "duel" });
  await one.say({ befriend: 1 }); await two.say({ befriend: 0 });
  check("but may be friends", one.last("befriend").is === "friends" && two.last("befriend").is === "friends" && !one.last("kind"), one.s.out);
}

{ // random match is closed without the relay's counter, and the menu hears it from the first answer
  const w = world(), load = () => w.post({ do: "load", key: key(5) });
  check("closed: said to a newcomer too", (await load()).closed === 1);
  Object.assign(w.env, { LOBBY: {}, USAGE_TOKEN: "u", ACCOUNT_ID: "a" });
  check("open: nothing is said", !("closed" in (await load())));
}

{ // friends: what somebody could do on purpose
  const w = world();
  const a = await w.join("new", key(1)), b = await w.join(a.last("you").code, key(2));
  const real = w.books.befriend.bind(w.books);
  let calls = 0;
  w.books.befriend = (...x) => { calls++; return real(...x); };
  for (let i = 0; i < 50; i++) await a.say({ befriend: 1 });
  check("a seat's asks reach the Ledger 20 times at most", calls === 20, calls);
  await b.say({ befriend: 0 });
  check("the other one may still say yes", b.last("befriend").is === "friends");
  const none = await w.game(key(77)), out = none.s.out.length;
  check("without an account the line is closed", none.s.closed);
  await none.say({ hello: key(1), slate: 1, name: "X", card: {}, show: true });
  check("and a closed line is not heard again", none.s.out.length === out && !w.books.here.get(1));
  const one = await w.game(key(1)), two = await w.game(key(2), { card: { title: "x".repeat(900) } });
  check("too large a card is left out, its player is not", same(one.last("friend").friend.card, {}) && one.last("friend").friend.on, one.s.out);
  const mute = (await mod.default.fetch({ url: "https://rooms.test/friends", headers: new Headers({ Upgrade: "websocket", Origin: PAGE }) }, w.env)).webSocket.peer;
  skip += 61000;
  await w.game(key(2));
  check("who never says hello is put out, the others stay", mute.closed && !one.s.closed && !two.s.closed);
}

{ // a new slate: the accounts made before it go once, and what an old page still holds does not come back
  const db = new DatabaseSync(":memory:"), line = [];
  const count = () => ["player", "result", "dispute", "swept", "friend"].map((name) => db.prepare(`SELECT count(*) AS n FROM ${name}`).get().n);
  let w = world(db, line);
  const f = await fight(w, "ranked");
  await f.host.say(end(f.id, 0)); await f.guest.say(end(f.id, 0));
  await f.host.say({ befriend: 1 }); await f.guest.say({ befriend: 0 });
  await w.post({ do: "save", key: key(1), rev: 0, data: '{"wins":9}' });
  w.books.dispute([[1, 2]]);
  const online = await w.game(key(1));
  db.exec("DROP TABLE slate"); // as the version before it left the books
  check("the old books hold something everywhere", count().every((n) => n > 0) && !online.s.closed, count());
  const real = db.exec.bind(db);
  db.exec = (q) => { if (/^INSERT INTO slate/.test(q)) throw new Error("full"); return real(q); };
  const prepare = db.prepare.bind(db);
  db.prepare = (q) => { if (/^INSERT INTO slate/.test(q)) throw new Error("full"); return prepare(q); };
  const before = count();
  let broke = false;
  try { world(db, line); } catch { broke = true; }
  delete db.exec; delete db.prepare;
  check("broken off in the middle: nothing is gone", broke && same(count(), before), count());
  w = world(db, line);
  check("the first start empties everything", same(count(), [0, 0, 0, 0, 0]), count());
  check("and puts the friends' lines out", online.s.closed?.reason === "no account");
  const old = world(db, line, {});
  const words = /load the page again/;
  for (const body of [{ do: "load", key: key(1) }, { do: "save", key: key(1), rev: 0, data: '{"wins":9}' }, { do: "save", key: key(1), rev: 1, data: '{"wins":9}' }, { do: "delete", key: key(1) }])
    for (const told of [{}, { slate: 0 }, { slate: 2 }, { slate: "1" }, { slate: [1] }]) {
      const r = await old.post({ ...body, ...told });
      check(`an old page's ${body.do} is refused with ${JSON.stringify(told)}`, words.test(r.error) && !r.gone && r.closed === (body.do === "load" ? 1 : undefined), r);
    }
  const host = await old.join("new", key(1)), guest = await old.join(host.last("you").code, key(2));
  await host.say({ kind: "ranked" });
  check("its room stays open for a friendly fight, no rated one", !host.s.closed && !guest.s.closed && !host.last("offer") && !host.last("mmr"), host.s.out);
  await host.say({ befriend: 1 });
  check("and it makes no friends", host.last("befriend").why === "It needs your account");
  const look = await old.game(key(1));
  check("its friends' line closes for good", same(look.last("all").all, []) && look.s.closed?.reason === "no account");
  check("the old page left nothing behind", same(count(), [0, 0, 0, 0, 0]), count());
  await w.post({ do: "save", key: key(8), rev: 0, data: '{"wins":1}' });
  const g = await fight(w, "duel", key(8), key(9));
  await g.host.say(end(g.id, 0)); await g.guest.say(end(g.id, 0));
  check("an old id is nobody's any more", db.prepare("SELECT min(id) AS n FROM player").get().n > 2 && w.books.settle("late", "ranked", 1, 2, 16) === null);
  const now = count(), mine = await w.post({ do: "load", key: key(8) });
  for (let start = 0; start < 3; start++) w = world(db, line);
  check("a restart or another deploy empties nothing", same(count(), now) && now[0] === 2 && now[1] === 1, count());
  check("the new account is as it was", same(await w.post({ do: "load", key: key(8) }), mine) && mine.data === '{"wins":1}' && mine.rating === 1300, mine);
  check("nothing asks for it from outside", !/empty\(/.test(src.replace("const emptied = this.empty();", "").replace("\n  empty() {", "")) && /const emptied = this\.empty\(\);/.test(src));
}

// Squire Conquest.
{
  const fighters = readdirSync(new URL("../../../content/fighters/", import.meta.url)).filter((f) => f.endsWith(".json") && !readFileSync(new URL("../../../content/fighters/" + f, import.meta.url), "utf8").includes('"draft": true')).map((f) => f.slice(0, -5)).sort();
  check("the server knows the game's fighters", same(mod.FIGHTERS, fighters), fighters);
  const cell = 5 * 2 ** 22 + 612 * 4096 + 3 * 32 + 2;
  const good = { v: 2, fighter: "knight", exp: 500, react: 14, charge: [0, 9, 0], pairs: [5 * 256 + 4], cells: [cell, 2 ** 22 + 4096 + 1], fights: 4, won: 3, beaten: { ronin: 3 } };
  const squire = (more = {}, rev = 0, as = {}) => ({ data: JSON.stringify({ ...good, ...more }), rev, name: "ANNA", card: { card: "fjord" }, alt: 2, open: true, ...as });
  let w = world();
  const climb = (n, what, more = {}) => w.post({ do: "climb", key: key(n), what, ...more });
  const join = (n) => w.post({ do: "save", key: key(n), rev: 0, data: "{}" });
  check("without an account there is no tower", (await climb(1, "page")).error === "No such account");
  for (const n of [1, 2, 3]) await join(n);
  const first = await climb(1, "page");
  check("every account is in it, and the tower's own", first.all === 17 && first.me.rating === 800 && first.me.rev === 0 && first.floors.filter((f) => f.id > 0 && !f.name).length === 3, first);
  check("no fight before his own is there", (await climb(1, "start")).error);
  for (const bad of [{ v: 1 }, { fighter: "gladiator" }, { exp: -1 }, { exp: 1.5 }, { react: 11 }, { charge: [0, 0, 61] }, { pairs: [3] }, { pairs: [5, 5] }, { cells: [1] }, { cells: [(1440 * 27 + 1) * 2 ** 22 + 4097] }, { cells: [2 ** 22] },
    { cells: Array(1201).fill(2 ** 22 + 4097) }, { cells: Array(900).fill(cell) }, { won: 5 }, { beaten: { nobody: 1 } }, { beaten: [] }, { more: 1 }])
    check("a bad table is refused: " + JSON.stringify(bad).slice(0, 50), (await climb(1, "page", { squire: squire(bad) })).error === "Not understood");
  for (const as of [{ name: 4 }, { card: null }, { card: { x: "y".repeat(900) } }, { alt: 9 }, { open: 1 }, { rev: -1 }, { data: good }]) check("and bad words about him: " + Object.keys(as), (await climb(1, "page", { squire: squire({}, 0, as) })).error === "Not understood");
  const sent = await climb(1, "page", { squire: squire() });
  check("he enters at his player's rating", sent.me.rating === 1200 && sent.me.rev === 1 && sent.me.level === 11 && sent.me.name === "ANNA" && !sent.newer, sent.me);
  const rows = w.books.used_up.rows;
  check("sent again as he was, nothing but the count is written", (await climb(1, "page", { squire: squire({}, 1) })).me.rev === 1 && w.books.used_up.rows <= rows + 1);
  const late = await climb(1, "page", { squire: squire({ exp: 1 }) });
  check("an older device gets the newer one", late.newer === JSON.stringify(good) && late.me.level === 11, late);
  await climb(2, "page", { squire: squire({ fighter: "monk" }, 0, { name: "BO" }) });
  w.db.prepare("UPDATE squire SET rating = 1230 WHERE player = 2").run();
  w.books.tower = null;
  // The climb.
  let on = await climb(1, "start");
  check("the next above is his foe, with his table", on.foe.id === 2 && on.foe.name === "BO" && JSON.parse(on.foe.data).fighter === "monk" && on.next === 2 && !on.foe.hash, on.foe);
  check("nobody wins in a moment", (await climb(1, "result", { ticket: on.ticket, won: true })).error);
  skip += 30000;
  check("a made-up ticket moves nobody", !(await climb(1, "result", { ticket: "x", won: true })).moved);
  let end = await climb(1, "result", { ticket: on.ticket, won: true });
  check("he goes up over whom he beat, who goes down", end.moved.to === end.moved.from - 1 && end.me.rating === 1217 && w.db.prepare("SELECT rating, fell FROM squire WHERE player = 2").get().rating === 1213 && end.me.won === 1, [end.moved, end.me]);
  check("the same result counts once", !(await climb(1, "result", { ticket: on.ticket, won: true })).moved);
  check("the players' own ratings stay", w.rating(0) === 1200 && w.rating(1) === 1200);
  on = await climb(1, "start");
  check("not the same Squire again that day", on.foe.id < 0 && on.foe.rating === 1250, on.foe);
  end = await climb(1, "result", { ticket: on.ticket, won: false });
  check("a loss takes him down a floor at least", end.moved.to > end.moved.from && end.me.rating < 1213, [end.moved, end.me]);
  on = await climb(1, "start");
  const left = await climb(1, "start");
  check("a fight he left is lost", left.me.lost === 2 && left.ticket !== on.ticket, left.me);
  check("he who was away sees what happened", (await climb(2, "page")).me.fell === 1);
  await climb(2, "page", { squire: squire({ fighter: "monk" }, 1, { name: "BO", open: false }) });
  check("who wants no fights is out of the others' tower, not of his own", (await climb(1, "page")).floors.every((f) => f.id !== 2) && (await climb(2, "page")).floors.some((f) => f.id === 2));
  const shut = w.db.prepare("SELECT name, card FROM squire WHERE player = 2").get();
  check("and his name and card are off the server", shut.name === "" && shut.card === "{}", shut);
  const top = await climb(1, "page", { from: 0, count: 100 });
  check("the whole list, by rating", top.floors.length === top.all && top.floors.every((f, k) => !k || top.floors[k - 1].rating >= f.rating) && top.floors[top.me.place - 1].id === 1);
  const same2 = (await climb(1, "page")).me;
  w = world(w.db);
  check("the object may sleep", same((await climb(1, "page")).me, same2));
  for (const gone of ["climbs", "day"]) w.db.exec(`ALTER TABLE squire DROP COLUMN ${gone}`);
  w.db.exec("DROP TABLE tower_use");
  w = world(w.db);
  check("a tower from before the counts were kept goes on", same((await climb(1, "page")).me, same2));
  // At the top there is still a fight.
  w.db.prepare("UPDATE squire SET rating = 3000, ticket = '' WHERE player = 1").run();
  w.books.tower = null;
  on = await climb(1, "start");
  check("from the top he meets the next below", on.me.place === 1 && on.foe.id === -14, on.foe);
  end = await climb(1, "result", { ticket: on.ticket, won: false });
  check("and falls under him", end.me.place > 1, end.moved);
  for (let n = 0; n < 40; n++) on = await climb(1, "start");
  check("there is an end to a day's climbs", on.why && !on.ticket, on.why);
  w = world(w.db);
  on = await climb(1, "start");
  check("a sleep gives him no new ones", on.why && !on.ticket, on);
  skip += 86400000;
  check("the next day does", (await climb(1, "start")).ticket && w.books.used_up.rows < 20);
  // The day's count outlives a sleep: never less than was used, at most twice what a waking used, and few rows for it.
  const kept = () => w.db.prepare("SELECT calls, reads, rows FROM tower_use").get();
  let over = 0;
  for (let n = 0; n < 60; n++) {
    w = world(w.db);
    for (let k = 0; k <= n % 3; k++) {
      await climb(1, k % 2 ? "page" : "start", { from: 0 });
      const u = w.books.used_up, h = kept();
      if (h.calls < u.calls || h.rows < u.rows || h.reads + 10000 < u.reads) over++;
    }
  }
  check("after every call the row holds what was used", over === 0, [over, kept()]);
  w = world(w.db);
  await climb(1, "page");
  let writes = 0;
  const own = w.books.hold, before = { ...w.books.used_up };
  w.books.hold = function () { const was = this.held; own.call(this); writes += this.held !== was ? 1 : 0; };
  for (let n = 0; n < 1000; n++) await climb(1, "page");
  check("a thousand calls in one waking write it about ten times", writes <= 20 && w.books.used_up.calls === before.calls + 1000, writes);
  w.db.prepare("UPDATE tower_use SET rows = 15000").run();
  w = world(w.db);
  check("and to what the tower may cost a day, the accounts go on", /rests/.test((await climb(1, "page")).error) && (await w.post({ do: "load", key: key(1) })).rev === 1);
  await w.post({ do: "delete", key: key(1) });
  check("with the account he is gone", w.db.prepare("SELECT (SELECT count(*) FROM squire WHERE player = 1) + (SELECT count(*) FROM squire_result WHERE player = 1 OR foe = 1) AS n").get().n === 0);
}

console.log(fails === 0 ? "\nall checks passed" : `\n${fails} check(s) FAILED`);
process.exit(fails === 0 ? 0 : 1);
