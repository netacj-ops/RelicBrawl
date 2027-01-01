// Tests for random match and the relay's keeper (the Lobby in net/worker/src/index.js), against a small stand-in for the
// runtime, as rooms.test.mjs. Run: node test/random.test.mjs. Each check prints PASS or FAIL; any FAIL exits 1.
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { dirname, join } from "node:path";

const src = readFileSync(join(dirname(fileURLToPath(import.meta.url)), "..", "src", "index.js"), "utf8").replace(/^import \{ DurableObject \} from "cloudflare:workers";/m,
  "class DurableObject { constructor(ctx, env) { this.ctx = ctx; this.env = env; } }");

class Sock {
  constructor() { this.out = []; }
  accept() {}
  send(text) { if (this.shut || this.gone) throw new TypeError("closed"); this.out.push(JSON.parse(text)); }
  close(code, reason) { this.shut = { code, reason }; this.gone = true; }
  serializeAttachment(a) { this.a = structuredClone(a); }
  deserializeAttachment() { return structuredClone(this.a); }
}
globalThis.WebSocketPair = function () { const a = new Sock(), b = new Sock(); a.peer = b; b.peer = a; return [a, b]; };
globalThis.Response = class { constructor(body, init = {}) { this.status = init.status ?? 200; this.webSocket = init.webSocket; } };
globalThis.Request = class { constructor(url, init) { this.url = String(url); this.headers = init.headers; } };
globalThis.WebSocketRequestResponsePair = class {};
const clock = { skip: 0 }, realNow = Date.now.bind(Date);
Date.now = () => realNow() + clock.skip;

const cloud = { gb: 0, heavy: [], usage: "ok", fails: 0, revoke: "ok", turn: "ok", logins: 0, revoked: [], asked: 0 };
globalThis.fetch = async (url, init) => {
  if (url.includes("graphql")) {
    cloud.asked++;
    cloud.span = JSON.parse(init.body).variables;
    if (cloud.usage !== "ok" || cloud.fails-- > 0) throw new Error("network");
    return { ok: true, json: async () => ({ data: { viewer: { accounts: [{ callsTurnUsageAdaptiveGroups: cloud.gb ? [{ sum: { egressBytes: cloud.gb * 1e9 } }] : [], top: cloud.heavy.map(([username, gb]) => ({ dimensions: { username }, sum: { egressBytes: gb * 1e9 } })) }] } }, errors: null }) };
  }
  if (url.endsWith("/revoke") && cloud.revoke === "hang") return new Promise(() => {});
  if (url.endsWith("/revoke")) { cloud.revoked.push(url.split("/").at(-2)); return { ok: true }; }
  if (cloud.turn !== "ok") throw new Error("network");
  cloud.last = JSON.parse(init.body);
  return { ok: true, json: async () => ({ iceServers: [{ urls: ["stun:stun.cloudflare.com:3478"] }, { urls: ["turn:turn.cloudflare.com:3478"], username: "u" + ++cloud.logins, credential: "c" }] }) };
};
const mod = await import("data:text/javascript;base64," + Buffer.from(src).toString("base64"));

function world(metered = true) {
  const made = new Map();
  const space = (kind) => ({ idFromName: (n) => n, get: (n) => {
    if (!made.has(kind + n)) {
      const kept = new Map();
      const storage = { writes: 0, alarm: null, kv: { get: (k) => structuredClone(kept.get(k)), put(k, v) { storage.writes++; kept.set(k, structuredClone(v)); } },
        setAlarm: async (at) => { storage.writes++; storage.alarm = at; }, getAlarm: async () => storage.alarm, deleteAll: async () => kept.clear() };
      const ctx = { storage, socks: [], acceptWebSocket(ws) { this.socks.push(ws); }, getWebSockets() { return this.socks.filter((s) => !s.gone); }, setWebSocketAutoResponse() {},
        getWebSocketAutoResponseTimestamp: (ws) => ws.pong ?? null, blockConcurrencyWhile: (f) => f() };
      made.set(kind + n, new mod[kind](ctx, env));
    }
    return made.get(kind + n);
  } });
  const env = { TURN_KEY_ID: "k", TURN_TOKEN: "t", ...(metered ? { USAGE_TOKEN: "u", ACCOUNT_ID: "a" } : {}), ROOM: space("Room"), LOBBY: space("Lobby"), LEDGER: {} };
  const open = async (path, ip) => {
    const h = { upgrade: "websocket", origin: "http://localhost", "cf-connecting-ip": ip };
    const ws = (await mod.default.fetch({ url: "https://rooms.test" + path, headers: { get: (k) => h[k.toLowerCase()] ?? null } }, env)).webSocket.peer;
    const at = [...made.values()].find((o) => o.ctx.socks.includes(ws));
    return { ws, at, get msgs() { return ws.out; }, last: (k) => [...ws.out].reverse().find((m) => k in m), say: (m) => at.webSocketMessage(ws, JSON.stringify(m)), leave: () => { ws.gone = true; return at.webSocketClose(ws); } };
  };
  const look = async (who, more = {}) => { const c = await open("/random"); await c.say({ look: "b1", id: String(who).repeat(32), ...more }); return c; };
  return { env, open, look, lobby: () => env.LOBBY.get("lobby"), keeper: () => env.LOBBY.get("keeper") };
}
let fails = 0;
const check = (name, ok, detail) => { if (!ok) fails++; console.log(`${ok ? "PASS" : "FAIL"}  ${name}${ok || detail === undefined ? "" : "\n      " + JSON.stringify(detail)}`); };

{ // two find each other, and their room
  const w = world();
  const a = await w.look(1);
  check("the first one waits", a.last("looking") && !a.last("found"));
  check("nothing is stored for who waits", w.lobby().ctx.storage.writes === 1 && w.lobby().ctx.storage.kv.get("read"), w.lobby().ctx.storage.writes);
  const other = await w.look(2, { look: "b2" });
  check("another version is not paired", !other.last("found") && !a.last("found"));
  const b = await w.look(3);
  const fa = a.last("found"), fb = b.last("found");
  check("same version: one fresh room for both", fa && fb && fa.found === fb.found && fa.found.length === 8 && fa.pass !== fb.pass && fa.foe === fb.foe, [fa, fb]);
  check("no id is told", !JSON.stringify([a.msgs, b.msgs]).includes("1".repeat(32)));
  const gb = await w.open(`/room/${fb.found}?pass=${fb.pass}`); // the second one first
  await gb.say({ hello: "b1", seats: 8 });
  const ga = await w.open(`/room/${fa.found}?pass=${fa.pass}`);
  await ga.say({ hello: "b1", seats: 8 });
  check("seats by the pass, whoever comes first", ga.last("you")?.you === 0 && gb.last("you")?.you === 1 && gb.last("joined")?.joined === 0, [ga.msgs, gb.msgs]);
  check("no rating there", !("rated" in ga.last("you")));
  check("the login is short", cloud.last.ttl === 3600);
  for (const path of [`/room/${fa.found}`, `/room/${fa.found}?pass=${"0".repeat(32)}`, `/room/${fa.found}?pass=${fa.pass}`]) check("nobody else comes in: " + path.slice(14, 24), (await w.open(path)).msgs[0]?.error);
  await ga.say({ to: 1, mid: "0", index: 0, ice: "candidate:1 1 udp 1 192.168.1.5 5000 typ host" });
  await ga.say({ to: 1, mid: "0", index: 0, ice: "candidate:1 1 udp 1 81.2.3.4 5000 typ srflx raddr 192.168.1.5 rport 5000" });
  check("no address of his is passed on", !gb.last("ice")?.from && !gb.msgs.some((m) => m.mid), gb.msgs);
  await ga.say({ to: 1, mid: "0", index: 0, ice: "candidate:1 1 udp 1 162.159.207.1 5000 typ relay raddr 81.2.3.4 rport 6000" });
  await ga.say({ to: 1, type: "offer", sdp: "v=0\r\nc=IN IP4 81.2.3.4\r\na=candidate:1 1 udp 1 81.2.3.4 5 typ host\r\na=candidate:2 1 udp 1 162.159.207.1 5 typ relay raddr 81.2.3.4 rport 6\r\na=mid:0\r\n" });
  const said = JSON.stringify(gb.msgs);
  check("the relay's is, without his own beside it", said.includes("162.159.207.1") && !said.includes("81.2.3.4") && said.includes("a=mid:0"), said);
  await gb.leave();
  check("a pass is good once", (await w.open(`/room/${fb.found}?pass=${fb.pass}`)).msgs[0]?.error);
  const room = w.env.ROOM.get(fa.found);
  await room.alarm();
  check("the room's note is gone after a minute", room.ctx.storage.kv.get("strangers") === undefined);
}
{ // who is paired with whom
  const w = world();
  const a = await w.look(1), b = await w.look(2);
  const { foe, pass } = a.last("found");
  await new Promise((r) => setTimeout(r, 5));
  const a2 = await w.look(1, { last: foe }), b2 = await w.look(2, { last: foe });
  check("the same two again, if nobody else waits", a2.last("found") && b2.last("found"));
  const c = await w.look(4, { look: "b9" }); // waits alone
  const x = await w.look(1, { never: [foe] }), y = await w.look(2);
  check("never again is for ever", !x.last("found") && !y.last("found"));
  const z = await w.look(3);
  check("the first in line goes first", x.last("found") && z.last("found") && !y.last("found"));
  clock.skip += 1000;
  const back = await w.look(5, { back: pass, look: "b7" }), n = await w.look(6, { look: "b8" });
  check("whose opponent left has his old place", back.ws.a.at < n.ws.a.at, [back.ws.a, n.ws.a]);
  const twice = await w.look(2);
  check("one place a device", y.ws.shut && !twice.ws.shut);
  clock.skip += 100000;
  const late = await w.look(7);
  check("who does not ping is not given to anybody", !late.last("found") && twice.ws.shut);
  late.ws.pong = new Date(Date.now() + 1e9);
  clock.skip += 901000;
  await w.look(8, { look: "bx" });
  check("nobody looks for longer than 15 minutes", late.last("error"));
  const third = world(), p = await third.look(1, { last: foe }), q = await third.look(9, { look: "no" });
  await q.leave();
  check("one who left is not found", !p.last("found"));
  for (const bad of [{ id: "x" }, { look: "" }, { never: ["x"] }, { look: 5 }]) {
    const s = await third.look(1, bad);
    check("refused: " + JSON.stringify(bad), s.ws.shut?.code === 1003);
  }
}
{ // the relay costs nothing
  let w = world(false);
  check("closed while nobody reads the use", (await w.look(1)).last("error"));
  const host = await w.open("/room/new");
  await host.say({ hello: "b1" });
  check("friends' rooms go on as before then", JSON.stringify(host.last("you").ice).includes("turn:"));

  w = world();
  cloud.asked = 0;
  await w.look(1); await w.look(1); await w.look(1);
  check("the use is read once a minute", cloud.asked === 1, cloud.asked);
  const pair = async () => { const a = await w.look(1), b = await w.look(2); return [a.last("found"), b.last("found")]; };
  const enter = async (f) => { const c = await w.open(`/room/${f.found}?pass=${f.pass}`); await c.say({ hello: "b1" }); return c; };
  let got = 0;
  for (let i = 0; i < 41; i++) for (const f of await pair()) got += (await enter(f)).last("you") ? 1 : 0;
  check("at most 80 strangers' logins are out", got === 80, got);
  check("without one he is told, never linked directly", (await enter((await pair())[0])).last("error").error.includes("relay"));
  const friend = await w.open("/room/new");
  await friend.say({ hello: "b1" });
  check("friends have logins of their own", JSON.stringify(friend.last("you").ice).includes("turn:"));
  clock.skip += 3601000;
  check("and they come free again", (await enter((await pair())[0])).last("you"));

  cloud.revoked = [];
  cloud.gb = 801;
  clock.skip += 61000;
  await w.keeper().alarm();
  check("at 800 GB every login out is taken back", cloud.revoked.length === 2, cloud.revoked);
  check("and random match rests", (await w.look(1)).last("error"));
  const stun = await w.open("/room/new");
  await stun.say({ hello: "b1" });
  check("friends' rooms go on without the relay", stun.last("you") && !JSON.stringify(stun.last("you").ice).includes("turn:"));
  cloud.gb = 10;
  clock.skip += 61000;
  check("the month is over: open again", (await w.look(1)).last("looking"));
  cloud.usage = "down";
  clock.skip += 540000;
  check("a short gap in the reading is no matter", (await w.look(1)).last("looking"));
  clock.skip += 120000;
  check("a long one closes it", (await w.look(1)).last("error"));

  // Asleep between two alarms, the Lobby forgets all but its storage.
  w = world();
  cloud.usage = "ok";
  cloud.revoked = [];
  check("a login is out", await w.keeper().login("friends", 14400) && await w.keeper().login("strangers", 14400));
  cloud.usage = "down";
  for (let i = 0; i < 32; i++) {
    clock.skip += 60000;
    await new mod.Lobby(w.keeper().ctx, w.env).alarm();
  }
  check("half an hour without a reading takes the strangers' back, asleep or not", w.keeper().live().map((l) => l.kind).join() === "friends", w.keeper().out());
  check("friends still get one", await w.keeper().login("friends", 14400));

  w = world();
  cloud.usage = "ok";
  const many = await Promise.all(Array.from({ length: 100 }, () => w.keeper().login("strangers", 1800)));
  check("all at once do not pass the limit", many.filter(Boolean).length === 80, many.filter(Boolean).length);

  w = world();
  await w.keeper().login("friends", 14400);
  const taking = w.keeper().takeBack(w.keeper().out());
  w.keeper().ctx.storage.kv.put("out", [...w.keeper().out(), { user: "late", kind: "friends", until: Date.now() + 1e6 }]);
  await taking;
  check("one given out while the others are taken back is not forgotten", w.keeper().live().map((l) => l.user).join() === "late", w.keeper().out());
}
{ // the second reader's list, by its numbers
  const ring = async (w) => { const s = w.keeper().ctx.storage; s.alarm = null; await w.keeper().alarm(); };
  const friend = async (w, ip) => { const c = await w.open("/room/new", ip); await c.say({ hello: "b1" }); return JSON.stringify(c.last("you")?.ice ?? "").includes("turn:"); };
  Object.assign(cloud, { gb: 0, usage: "ok", revoked: [] });
  let w = world();
  await w.look(1);
  check("1 no more than 31 days are asked for", Date.parse(cloud.span.to) - Date.parse(cloud.span.from) === 30 * 86400000, cloud.span);

  let got = 0;
  for (let i = 0; i < 10; i++) got += await friend(w, `2001:db8:7:${i}::1`);
  check("2 ten rooms from one address all have the relay with one login, a /48 is one", got === 10 && w.keeper().out().length === 1, [got, w.keeper().out().length]);
  clock.skip += 10801000;
  const before = cloud.logins;
  check("2 a new one once less than 3 hours are left", await friend(w, "2001:db8:7::1") && cloud.logins === before + 1);
  const burst = await Promise.all(Array.from({ length: 12 }, () => w.keeper().login("friends", 14400, "z")));
  check("2 at most 8 made at once for one address", burst.filter(Boolean).length === 8, burst.filter(Boolean).length);
  check("2 the next address gets its own", await friend(w, "2001:db8:8::1"));
  check("2 no address is kept", !JSON.stringify(w.keeper().out()).includes("2001"));
  const four = await Promise.all(Array.from({ length: 9 }, () => w.keeper().login("strangers", 1800, "x")));
  check("2 and 4 strangers', all at once too", four.filter(Boolean).length === 4);
  const all = await Promise.all(Array.from({ length: 250 }, (_, i) => w.keeper().login("friends", 14400, "y" + i)));
  check("2 friends have 200 in all", all.filter(Boolean).length === 189, all.filter(Boolean).length);

  cloud.gb = 801;
  cloud.revoke = "hang";
  clock.skip += 61000;
  const began = performance.now();
  check("5 at 800 GB a hello does not wait for the taking back", !(await friend(w, "9.9.9.9")) && performance.now() - began < 1000);
  check("5 the alarm is called at once", w.keeper().ctx.storage.alarm <= Date.now());
  cloud.revoke = "ok";
  await ring(w);
  check("5 it takes back 40 at a time, and goes on", cloud.revoked.length === 40 && w.keeper().ctx.storage.alarm < Date.now() + 2000, cloud.revoked.length);
  for (let i = 0; i < 6; i++) await ring(w);
  check("5 until none is left", w.keeper().live().length === 0 && cloud.revoked.length === 204, cloud.revoked.length);

  w = world();
  cloud.gb = 0;
  await w.keeper().login("friends", 14400);
  const s = w.keeper().ctx.storage, put = s.kv.put;
  s.kv.put = () => { throw new Error("daily limit"); };
  clock.skip += 61000;
  await ring(w);
  check("4 an alarm that fails is set again", s.alarm > Date.now());
  s.kv.put = put;
  s.alarm = null;
  await w.keeper().open("friends");
  check("4 a lost one, too", s.alarm > Date.now());
  const talks = await w.look(1);
  await talks.say({ look: "b1" });
  check("4 a second word closes the line's socket", talks.ws.shut);
  const loud = await w.open("/room/new");
  await loud.say({ hello: "b1" });
  for (let i = 0; i < 299; i++) await loud.say({ to: 1, ice: "x" });
  check("4 300 words a minute are heard", !loud.ws.shut);
  await loud.say({ to: 1, ice: "x" });
  check("4 more close the room's socket", loud.ws.shut?.code === 1008);

  w = world();
  cloud.revoked = [];
  const users = [];
  for (const from of ["a", "c", "b"]) users.push((await w.keeper().login("friends", 14400, from)).find((u) => u.username).username);
  cloud.heavy = [[users[0], 2.1], [users[1], 1.9], ["old", 50]];
  clock.skip += 62000;
  await ring(w);
  check("3 a login past 2 GB is taken back, the others stay", cloud.revoked.join() === users[0] && w.keeper().live().length === 2, cloud.revoked);
  check("3 and still counts for its address", w.keeper().out().length === 3);
  check("3 it is not given out again", (await w.keeper().login("friends", 14400, "a")).find((u) => u.username).username !== users[0]);
  cloud.heavy = [];

  w = world();
  cloud.fails = 1;
  check("7 one failed reading is tried again", (await w.look(1)).last("looking"));
  w = world();
  cloud.usage = "down";
  check("7 friends have the relay without any reading", await friend(w, "1.1.1.1"));
  check("7 strangers do not", (await w.look(1)).last("error"));
  cloud.usage = "ok";
  clock.skip += 10000;
  check("7 and are let in 10 seconds after", (await w.look(1)).last("looking"));

  w = world();
  const used = {};
  w.env.LOOKS = { limit: async ({ key }) => ({ success: (used[key] = (used[key] || 0) + 1) <= 5 }) };
  const looks = [];
  for (let i = 0; i < 6; i++) looks.push((await w.open("/random", "1.1.1.1")).last("error"));
  check("6 the sixth search in a minute is refused", !looks[4] && looks[5] && await friend(w, "1.1.1.1"), looks);

  w = world();
  w.lobby().fetch = w.lobby().login = () => { throw new Error("overloaded"); };
  check("a flooded line takes no relay from friends", await friend(w, "1.1.1.1"));
}
console.log(fails ? `${fails} FAILED` : "all passed");
process.exit(fails ? 1 : 0);
