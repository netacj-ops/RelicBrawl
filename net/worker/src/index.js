// Relic Brawl rooms: WebRTC signalling only (docs/net/DESIGN.md §6). A host opens /room/new and gets a short
// code; friends open /room/CODE. The Durable Object checks the build, hands out seats and relays offers, answers
// and ICE candidates between seats. No game data passes through here.
// Accounts and the rating (the Ledger at the end): POST /account keeps a player's numbers under a silent key, and two
// seats of a room may fight for rating, which the room witnesses. Without the LEDGER binding all of it is off.
// Random match (the Lobby, last): /random is the line of who looks for anybody. Two of them get a room of their own.
import { DurableObject } from "cloudflare:workers";

const SEATS = 8; // the most a room can hold; the host's hello says how many his build plays with (2 if it does not say)
const LETTERS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"; // no I, O, 0, 1
const MAX_MESSAGE = 16384;
const SILENT_MS = 15000; // a socket this old that never said hello gives its seat back (the game itself gives up at 10 s)
const DEAD_MS = 45000; // a seated socket this long without the game's "ping" (sent every 20 s in the lobby) is dead
const HOST_DEAD_MS = 600000; // the host's limit: his tab is hidden (so it cannot ping) while he sends the code in a chat
const ICE = [{ urls: ["stun:stun.cloudflare.com:3478"] }];
// The pages that may use the rooms: the game's two links, and a local build for tests. A browser always sends its
// page's Origin, so another site's page cannot get a room. A script can make an Origin up: the per-address limit
// (env.JOINS, cloudflare.config.ts) slows it, but one TURN login lasts 4 hours, so the paid relay is still open to
// anyone who scripts it. There is no billing alert (the owner's call).
const ORIGINS = /^(https:\/\/relic-brawl-(mvp|online)\.scratch-2026-11-27-0a6e7c\.workers\.dev|http:\/\/(localhost|127\.0\.0\.1)(:\d+)?)$/;

const KEY = /^[0-9a-f]{32}$/; // a player's silent key: 128 random bits made by his game. Only its hash is kept
const MAX_DATA = 16000; // bytes of a player's numbers, titles, cards and colours
const KINDS = { ranked: { k: 32, daily: 3 }, duel: { k: 200, daily: 1 } }; // the most points one fight moves (Elo's K); fights a day for one pair
const FIRST = 1200; // a new player's rating
const DUE_MS = 15000; // after the first word that a rated fight ended, the other game has this long to say so too
const ALIVE_MS = 12000; // in a rated fight each game pings every 5 s: one silent this long is gone
const BEGIN_MS = 60000; // after both said yes, both games have this long to say that they began
const OFFERS = 20; // offers of a rated fight a host's socket gets: each fight costs the room's storage some writes
const TRIES = 5; // times a result is taken to the Ledger again when it cannot be reached
const DAY_MS = 86400000;
const DISPUTES = 5; // so many different players with whom a fight ended in dispute within a week: then no rated fight for a week
const NEWCOMERS = 2000; // new accounts a day at most, so that junk ones cannot use up WRITES
const DAILY_OFFERS = 40; // offers a player gets a day in all rooms: each costs the rooms some writes, and a fight for nobody counts for no pair
const UNUSED_MS = 180 * DAY_MS; // an account that never fought for rating and was not used for so long is deleted
const FRIENDS = 100; // friends and open asks a player may have
const ASKS = 20; // players he may ask a day
const AWAY_MS = 150000; // a friend's game pings every 50 s: one silent this long is not there
const CALL_MS = 5000; // from one invitation to the next
const BONDS = 20; // asks a seat may send the room: each is a call to the Ledger, and those count against the day's free ones
const CARD = 800; // letters a card may have on the friends' line: what a socket keeps of its player is limited
const WORDS = 20; // words a game may say in a minute on the friends' line
const SLATE = 1; // the same number as the game's (view/records.gd): all accounts began anew with it. One more, in both, and they do again
const OLD = { error: "There is a new version: load the page again" }; // to a page of an older slate: what it holds must not come back
const SQUIRE = 8192; // bytes of a Squire's table: this and what fits() asks are the game's own limits (view/squire.gd from_data)
const FIGHTERS = ["celtic_champion", "chief", "han_vanguard", "huscarl", "immortal", "impi", "jaguar", "knight", "legionary", "medjay", "monk", "pirate", "ronin", "shinobi"];
const BEGINNER = 400; // so far under his player's rating stands a Squire nobody has sent yet
const CLIMBS = 30; // fights a day for one climber
const SHORT_MS = 20000; // nobody wins sooner
const TOWER = { calls: 20000, reads: 1000000, rows: 15000 }; // what all of Squire Conquest may use a day; its rows are also part of WRITES
const RESTS = { error: "Squire Conquest rests until tomorrow" };
// The tower's own fighters, a floor each hundred points: always there, never moved, no account (ids below 0).
const HOUSE = ["jaguar", "monk", "impi", "legionary", "chief", "pirate", "shinobi", "medjay", "huscarl", "han_vanguard", "celtic_champion", "immortal", "ronin", "knight"]
  .map((fighter, k) => ({ id: -1 - k, fighter, level: Math.min(50, 1 + 4 * k), rating: 750 + 100 * k, open: true, won: 0, lost: 0, name: "", card: {}, alt: 0 }));
const HOLD = 100; // rows, and calls, the tower's count is written ahead of their use at most
const WRITES = 40000; // rows the Ledger writes a day at most: the free plan's 100,000 are shared with the rooms

// The relay costs money past 1000 GB a month, for the whole account, and Cloudflare has no cap on it. So the Lobby reads what
// was used and, at RELAY_GB, gives out no more logins and takes back those that are out. Today and the 30 days before it are
// counted, as they hold any month of a bill.
const RELAY_GB = 800;
const LOGIN_GB = 2; // a login that used more is taken back: no fight needs so much
const BLIND_MS = 600000; // this long without a reading: no more logins for strangers. Three times that: theirs are taken back. Friends keep theirs
const LOOK_MS = 60000; // it is read at most this often, and this often while a login is out
const AGAIN_MS = 10000; // after a reading that failed the next one may be tried so soon
const LOGINS = { strangers: { all: 80, one: 4, left: 1800 }, friends: { all: 200, one: 8, left: 10800 } }; // logins out at once, in all and to one address; one that lasts `left` seconds more is given to its address again
const REVOKES = 40; // logins taken back in one go: the free plan allows a Worker 50 calls
const STRANGERS_TTL = 3600; // seconds a stranger's login lasts; he always has 30 minutes of it left, and the game offers no rematch past 18
const PASS_MS = 60000; // two strangers have this long to come into their room
const LOOKING_MS = 900000; // nobody looks for longer
const QUIET_MS = 90000; // one who looks and has not pinged for so long is gone (a hidden tab is slowed to one a minute)
const NEVERS = 100; // players one may have put out for ever
const PAIR = /^[0-9a-f]{16}$/;
const FLOOD = 300; // messages a seat may send the room in a minute: a host who links with seven friends needs about 150

const hashed = async (key) => Array.from(new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(key))), (b) => b.toString(16).padStart(2, "0")).join("");
const ledger = (env) => env.LEDGER.get(env.LEDGER.idFromName("ledger"));
const whole = (v, low, high) => Number.isInteger(v) && v >= low && v <= high;

// What a fight of `kind` moves if `mine` beats `theirs`: no more than the loser has, so nobody falls below 0.
const gain = (kind, mine, theirs) => Math.min(Math.round(KINDS[kind].k * (1 - 1 / (1 + 10 ** ((theirs - mine) / 400)))), theirs);

// A Squire's table as his game writes it, or null. It goes to other players' games, which check it again.
function fits(text) {
  if (typeof text !== "string" || text.length > SQUIRE) return null;
  let d;
  try {
    d = JSON.parse(text);
  } catch {}
  const acts = 27, cells = 1440 * acts, most = 99999;
  const keys = ["v", "fighter", "exp", "react", "charge", "pairs", "cells", "fights", "won", "beaten"];
  if (d === null || typeof d !== "object" || Object.keys(d).length !== keys.length || !keys.every((k) => Object.hasOwn(d, k))) return null;
  if (d.v !== 2 || !FIGHTERS.includes(d.fighter) || !whole(d.exp, 0, 1000000) || !whole(d.react, 12, 24) || !whole(d.fights, 0, most) || !whole(d.won, 0, d.fights)) return null;
  if (![d.charge, d.pairs, d.cells].every(Array.isArray) || d.charge.length !== 3 || !d.charge.every((n) => whole(n, 0, 60)) || d.pairs.length > 100 || d.cells.length > 1200) return null;
  if (d.beaten === null || typeof d.beaten !== "object" || Array.isArray(d.beaten) || !Object.entries(d.beaten).every(([who, n]) => FIGHTERS.includes(who) && whole(n, 1, most))) return null;
  let at = -1;
  for (const v of d.pairs) {
    if (!whole(v, 0, acts * acts * 256 - 1) || v >> 8 <= at || (v & 255) < 4) return null;
    at = v >> 8;
  }
  at = -1;
  for (const v of d.cells) { // more than 32 bits: no shifts
    if (!whole(v, 2 ** 22, (cells + 1) * 2 ** 22)) return null;
    at += Math.floor(v / 2 ** 22);
    const low = v % 2 ** 22;
    if (at >= cells || low >> 12 === 0 || low % 4096 === 0) return null;
  }
  return { fighter: d.fighter, level: Math.min(50, 1 + Math.floor(Math.sqrt(Math.floor(d.exp / 5)))), data: JSON.stringify(d) };
}

// A refusal is sent as a message and a close: a browser cannot read the status of a failed WebSocket.
function refused(why) {
  const pair = new WebSocketPair();
  pair[1].accept();
  pair[1].send(JSON.stringify({ error: why }));
  pair[1].close(1000, "refused");
  return new Response(null, { status: 101, webSocket: pair[0] });
}

// STUN, plus Cloudflare's TURN relay for players whose routers block a direct connection (two homes often do).
// The login is made here, lasts 4 hours and is all the game ever sees: the key stays in the Worker's secrets
// (TURN_KEY_ID, TURN_TOKEN). Without them, or if the call fails, the game gets STUN only. Where the use of the relay is
// read (USAGE_TOKEN, ACCOUNT_ID) the Lobby gives the logins out, or none.
async function iceServers(env, from) {
  if (!metered(env)) return (await turnLogin(env, 14400)) || ICE;
  try {
    return (await keeper(env).login("friends", 14400, from)) || ICE;
  } catch {
    return ICE;
  }
}

const metered = (env) => Boolean(env.LOBBY && env.USAGE_TOKEN && env.ACCOUNT_ID);
const lobby = (env) => env.LOBBY.get(env.LOBBY.idFromName("lobby"));
const keeper = (env) => env.LOBBY.get(env.LOBBY.idFromName("keeper")); // an object of its own: a flood of the line must not hold up friends' logins
const turnApi = (env, path, init) => fetch(`https://rtc.live.cloudflare.com/v1/turn/keys/${env.TURN_KEY_ID}/credentials/${path}`, {
  method: "POST",
  ...init,
  headers: { Authorization: `Bearer ${env.TURN_TOKEN}`, "Content-Type": "application/json" },
  signal: AbortSignal.timeout(3000), // a hung call must not hold the hello: the game gives up on the room at 10 s
});

async function turnLogin(env, ttl) {
  if (!env.TURN_KEY_ID || !env.TURN_TOKEN) return null;
  try {
    const r = await turnApi(env, "generate-ice-servers", { body: JSON.stringify({ ttl }) });
    const list = (await r.json()).iceServers;
    if (!r.ok || !Array.isArray(list)) return null;
    // Browsers refuse port 53, and a whole list that has a server with no address left.
    return list.map((s) => ({ ...s, urls: [].concat(s.urls).filter((u) => !/:53(\?|$)/.test(u)) })).filter((s) => s.urls.length);
  } catch {
    return null;
  }
}

// The relay's use, or null: {gb, heavy: the logins that used more than LOGIN_GB}. Of the whole account: the allowance is one for all.
async function relayUsed(env) {
  const day = (ago) => new Date(Date.now() - ago * DAY_MS).toISOString().slice(0, 10);
  try {
    const r = await fetch("https://api.cloudflare.com/client/v4/graphql", {
      method: "POST",
      headers: { Authorization: `Bearer ${env.USAGE_TOKEN}`, "Content-Type": "application/json" },
      body: JSON.stringify({
        query: "query($a: String!, $from: Date!, $late: Date!, $to: Date!) { viewer { accounts(filter: { accountTag: $a }) { callsTurnUsageAdaptiveGroups(limit: 1, filter: { date_geq: $from, date_leq: $to }) { sum { egressBytes } } top: callsTurnUsageAdaptiveGroups(limit: 100, orderBy: [sum_egressBytes_DESC], filter: { date_geq: $late, date_leq: $to }) { dimensions { username } sum { egressBytes } } } } }",
        variables: { a: env.ACCOUNT_ID, from: day(30), late: day(1), to: day(0) }, // a span of more than 31 days may be refused
      }),
      signal: AbortSignal.timeout(2000), // read twice at most and a login made after it: still within the game's 10 s
    });
    const told = await r.json();
    const mine = told.data?.viewer?.accounts?.[0], rows = mine?.callsTurnUsageAdaptiveGroups;
    if (!r.ok || told.errors?.length || !Array.isArray(rows)) return null;
    const bytes = rows.length ? rows[0].sum?.egressBytes : 0; // nothing used: no row
    const heavy = (mine.top || []).filter((t) => t.sum?.egressBytes > LOGIN_GB * 1e9 && t.dimensions?.username).map((t) => t.dimensions.username);
    return Number.isFinite(bytes) ? { gb: bytes / 1e9, heavy } : null;
  } catch {
    return null;
  }
}

// A stranger learns no address but the relay's, whatever the other game sends.
const relayOnly = (sdp) => sdp.replace(/^a=candidate:(?!.* typ relay).*(\r?\n|$)/gm, "").replace(/^(c=IN IP[46]) .*$/gm, (_, c) => c + (c.endsWith("4") ? " 0.0.0.0" : " ::")).replace(/ raddr \S+ rport \d+/g, " raddr 0.0.0.0 rport 0");

// An IPv6 home or server picks its address from a whole /64: count the /64 (the first 4 of its 8 groups).
function address(request, groups = 4) {
  const ip = request.headers.get("CF-Connecting-IP") || "";
  const [h, t = ""] = ip.split("::"), head = h ? h.split(":") : [], tail = t ? t.split(":") : [];
  return ip.includes(":") ? [...head, ...Array(Math.max(0, 8 - head.length - tail.length)).fill("0"), ...tail].slice(0, groups).join(":") : ip;
}

// POST /account {do: "load" | "save" | "delete" | "climb", key, rev, data, slate}: always 200 with JSON, {error} if it did not work.
async function account(request, env) {
  const origin = request.headers.get("Origin") || "";
  if (!ORIGINS.test(origin)) return new Response("This page may not use the accounts", { status: 403 });
  const headers = { "Access-Control-Allow-Origin": origin, "Access-Control-Allow-Headers": "Content-Type", "Access-Control-Max-Age": "7200", Vary: "Origin", "Cache-Control": "no-store", "Content-Type": "application/json" };
  const say = (o) => new Response(JSON.stringify(o), { headers });
  if (request.method === "OPTIONS") return say({});
  if (request.method !== "POST" || !env.LEDGER) return say({ error: "No accounts here" });
  const from = address(request);
  if (env.ACCOUNTS && from && !(await env.ACCOUNTS.limit({ key: from })).success) return say({ error: "Too many tries: wait a minute and try again" });
  const long = Number(request.headers.get("Content-Length")); // without it a body of any size would be read
  if (!(long > 0 && long <= 4 * MAX_DATA)) return say({ error: "Too much" });
  let msg;
  try {
    msg = JSON.parse(await request.text());
  } catch {}
  if (!msg || typeof msg !== "object" || typeof msg.key !== "string" || !KEY.test(msg.key)) return say({ error: "No such account" });
  try {
    const hash = await hashed(msg.key);
    if (msg.do === "load") return say({ ...((await ledger(env).load(hash, msg.slate)) || { error: "No such account" }), ...(metered(env) ? {} : { closed: 1 }) }); // every game asks this at its start: its menu says that random match is closed
    if (msg.do === "delete") return say(await ledger(env).remove(hash, msg.slate));
    if (msg.do === "climb") return say(await ledger(env).climb(hash, msg.slate, { what: msg.what, from: msg.from, count: msg.count, ticket: msg.ticket, won: msg.won, squire: msg.squire }));
    if (msg.do !== "save" || !whole(msg.rev, 0, 2 ** 31) || typeof msg.data !== "string" || new TextEncoder().encode(msg.data).length > MAX_DATA || msg.data.includes(msg.key)) return say({ error: "Not understood" });
    const data = JSON.parse(msg.data);
    if (data === null || typeof data !== "object" || Array.isArray(data)) return say({ error: "Not understood" });
    return say(await ledger(env).save(hash, msg.rev, JSON.stringify(data), msg.slate));
  } catch (e) {
    return say({ error: e instanceof SyntaxError ? "Not understood" : "The accounts cannot be reached now" });
  }
}

export default {
  async fetch(request, env) {
    if (new URL(request.url).pathname === "/account") return account(request, env);
    const m = new URL(request.url).pathname.match(/^\/(?:room\/([A-Za-z0-9]{3,8})|random|friends)$/);
    if (!m) return new Response("Relic Brawl rooms", { status: 404 });
    if (request.headers.get("Upgrade") !== "websocket") return new Response("WebSocket only", { status: 426 });
    if (!ORIGINS.test(request.headers.get("Origin") || "")) return refused("This page may not use the Relic Brawl room server");
    if (new URL(request.url).pathname === "/friends") {
      const from = address(request);
      if (!env.LEDGER) return refused("No accounts here");
      if (env.ACCOUNTS && from && !(await env.ACCOUNTS.limit({ key: from })).success) return refused("Too many tries: wait a minute and try again");
      return ledger(env).fetch(request);
    }
    // 20 joins a minute from one address: a few friends behind one router retrying, not a script collecting logins.
    // Cloudflare counts loosely and per location: it brakes bursts (60 at once: 40 seated), it is not an exact cap.
    const from = address(request);
    if (env.JOINS && from && !(await env.JOINS.limit({ key: from })).success) return refused("Too many tries: wait a minute and try again");
    if (!m[1] && env.LOOKS && from && !(await env.LOOKS.limit({ key: from })).success) return refused("Too many tries: wait a minute and try again");
    if (!m[1]) return env.LOBBY ? lobby(env).fetch(request) : refused("Random match is not open yet");
    const pass = new URL(request.url).searchParams.get("pass") || "";
    const host = m[1] === "new";
    let code = m[1].toUpperCase();
    if (host) {
      const r = crypto.getRandomValues(new Uint8Array(5));
      code = Array.from(r, (b) => LETTERS[b % 32]).join("");
    }
    const url = new URL(request.url);
    url.pathname = "/" + code;
    url.search = host ? "?host=1" : pass ? "?pass=" + encodeURIComponent(pass) : "";
    return env.ROOM.get(env.ROOM.idFromName(code)).fetch(new Request(url, request));
  },
};

export class Room extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    // The lobby's heartbeat, answered by the runtime itself: the room is not woken from hibernation for it.
    ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair("ping", "pong"));
    this.said = {}; // seat -> {at, n}: its messages in this minute
  }

  // The Lobby's word: this room is for two strangers, each with a pass of his own. Seat 0 is the first one's.
  async strangers(passes) {
    this.ctx.storage.kv.put("strangers", { passes, until: Date.now() + PASS_MS });
    await this.ctx.storage.setAlarm(Date.now() + PASS_MS + 1000);
  }

  async fetch(request) {
    const url = new URL(request.url);
    const host = url.searchParams.has("host");
    const pass = url.searchParams.get("pass");
    const ip = address(request, 3); // a /48: many providers give one customer that much
    const from = ip && (await hashed(`${this.env.TURN_TOKEN} ${ip}`)).slice(0, 16); // whose login it will be. Before the seats are read: others may come in meanwhile
    const two = pass ? this.ctx.storage.kv.get("strangers") : null;
    const place = two && Date.now() < two.until ? two.passes.indexOf(pass) : -1;
    const all = this.ctx.getWebSockets().map((ws) => [ws, ws.deserializeAttachment()]);
    const locked = all.some(([, a]) => a.locked);
    const seated = [];
    for (const [ws, a] of all) {
      if (a.seat < 0) continue; // closed below, on an earlier join
      const pong = this.ctx.getWebSocketAutoResponseTimestamp(ws)?.getTime() || 0;
      if (a.build && !locked && !a.match && Date.now() - Math.max(a.at, pong) > (a.seat === 0 ? HOST_DEAD_MS : DEAD_MS)) {
        this.free(ws, a, "no ping"); // a closed laptop or a lost network: no close ever comes, so his seat would stay taken
        continue;
      }
      // One that said hello and waits for its TURN login is seated: its seat must not be given away under it.
      if (a.build || a.asked || !(Date.now() - a.at > SILENT_MS)) {
        seated.push(a);
        continue;
      }
      // A hidden tab, or someone holding seats: it never said hello, so nobody was told about it.
      ws.serializeAttachment({ ...a, seat: -1 });
      ws.close(1000, "no hello");
    }
    const taken = seated.map((a) => a.seat);
    let refuse = "";
    if (pass) refuse = place < 0 || taken.includes(place) ? "The other player is gone" : "";
    else if (seated.some((a) => a.strangers)) refuse = "No room with that code";
    else if (host && taken.length > 0) refuse = "Could not make a room: try again";
    else if (!host && !taken.includes(0)) refuse = "No room with that code";
    else if (seated.some((a) => a.locked || a.match)) refuse = "That match has already started";
    else if (taken.length >= (seated.find((a) => a.seat === 0)?.seats || SEATS)) refuse = "That room is full";
    if (refuse) return refused(refuse);
    const pair = new WebSocketPair();
    let seat = 0;
    while (taken.includes(seat)) seat++;
    if (pass) seat = place;
    if (pass) this.ctx.storage.kv.put("strangers", { ...two, passes: two.passes.map((p) => (p === pass ? "" : p)) }); // good once: each hello costs a login
    this.ctx.acceptWebSocket(pair[1]);
    pair[1].serializeAttachment({ seat, code: url.pathname.slice(1), build: "", at: Date.now(), from, ...(pass ? { strangers: true } : {}) });
    return new Response(null, { status: 101, webSocket: pair[0] });
  }

  async webSocketMessage(ws, text) {
    if (typeof text !== "string" || text.length > MAX_MESSAGE) return ws.close(1009, "too big");
    const { seat } = ws.deserializeAttachment();
    if (!(Date.now() - this.said[seat]?.at < 60000)) this.said[seat] = { at: Date.now(), n: 0 };
    if (++this.said[seat].n > FLOOD) return ws.close(1008, "too many messages");
    let msg;
    try {
      msg = JSON.parse(text);
    } catch {
      return ws.close(1003, "not JSON");
    }
    if (msg === null || typeof msg !== "object") return ws.close(1003, "not an object");
    const me = ws.deserializeAttachment();
    if (me.seat < 0) return; // closed for never saying hello: its seat may be someone else's by now
    const seats = () => this.ctx.getWebSockets().filter((o) => o !== ws).map((o) => [o, o.deserializeAttachment()]).filter(([, a]) => a.seat >= 0);
    let others = seats();
    if (!me.build) {
      // The first message: {"hello": build}. Everyone must run the host's build (PLAN §8.2).
      if (typeof msg.hello !== "string" || !msg.hello || msg.hello.length > 100) return ws.close(1003, "hello first");
      if (me.asked) return; // one hello a socket: each one costs a TURN login
      // Why this hello is refused, if it is: the match started (his socket was opened before the lock), or his build is not the host's.
      const refusal = () => {
        if (others.some(([, a]) => a.locked)) return "That match has already started";
        if (me.strangers) return ""; // the Lobby pairs one build only, and either may be here first
        const host = me.seat === 0 ? me : (others.find(([, a]) => a.seat === 0) || [])[1];
        return !host || (me.seat !== 0 && host.build !== msg.hello) ? "Different game version: both of you refresh the page" : "";
      };
      let refuse = refusal(); // before the TURN login is paid for
      let ice;
      if (!refuse) {
        me.asked = true;
        ws.serializeAttachment(me);
        // Fetched before anyone is told he is here: the room can take other messages while this waits.
        ice = me.strangers ? await keeper(this.env).login("strangers", STRANGERS_TTL, me.from).catch(() => null) : await iceServers(this.env, me.from);
        others = seats();
        refuse = ice ? refusal() : "No relay is free now"; // the host may have left or started during the wait
      }
      if (refuse) {
        ws.serializeAttachment({ ...me, seat: -1 }); // its seat is free now, not once its close is answered
        ws.send(JSON.stringify({ error: refuse }));
        return ws.close(1000, "refused");
      }
      me.build = msg.hello;
      if (me.seat === 0) me.seats = Math.min(Math.max(msg.seats | 0, 2), SEATS);
      ws.serializeAttachment(me);
      const ready = others.filter(([, a]) => a.build);
      ws.send(JSON.stringify({ you: me.seat, code: me.code, peers: ready.map(([, a]) => a.seat), ice, ...(this.env.LEDGER ? { friends: 1, ...(me.strangers ? {} : { rated: 1 }) } : {}) }));
      for (const [o] of ready) o.send(JSON.stringify({ joined: me.seat }));
      if (ready.length > 1) this.callOff("Only two can fight for rating"); // a third came in over an open offer
      return;
    }
    if (msg.lock === 0 && me.seat === 0) {
      // The match is decided: the room takes players again, for the rematch. Nobody pinged during the match, so
      // every seat's clock restarts now, or the next join would free them all as dead.
      me.locked = false;
      me.at = Date.now();
      ws.serializeAttachment(me);
      for (const [o, a] of seats()) o.serializeAttachment({ ...a, at: Date.now() });
      return;
    }
    if (msg.lock && me.seat === 0) {
      // The host started the match: nobody else comes in.
      me.locked = true;
      return ws.serializeAttachment(me);
    }
    if (msg.kick !== undefined && me.seat === 0) {
      // The host gave up connecting to a newcomer (a hidden tab, a blocked network): his seat must not stay taken.
      const him = others.find(([, a]) => a.seat === msg.kick && a.build);
      if (him?.[1].match) return; // he is in a rated fight: only its end, or he himself, takes him out
      if (him) this.free(him[0], him[1], "kicked", "The host could not connect to you: join again with the same code");
      return;
    }
    if (this.env.LEDGER && msg.befriend !== undefined) return this.befriend(ws, me, msg.befriend);
    if (this.env.LEDGER && msg.to === undefined && (!me.strangers || msg.account !== undefined)) return this.rated(ws, me, msg);
    // After hello: only relays, {"to": seat, "sdp" | "ice": ...}, and only those fields: a player's message must
    // never read as the room's own ({"error"}, {"you"}, {"left"}).
    const to = others.find(([, a]) => a.seat === msg.to && a.build);
    if (!to) return;
    if (me.strangers) {
      if (typeof msg.sdp === "string") msg.sdp = relayOnly(msg.sdp);
      if (typeof msg.ice === "string" && !/ typ relay( |$)/.test(msg.ice)) return;
      if (typeof msg.ice === "string") msg.ice = relayOnly(msg.ice);
    }
    if (typeof msg.sdp === "string" && typeof msg.type === "string") to[0].send(JSON.stringify({ from: me.seat, type: msg.type, sdp: msg.sdp }));
    else if (typeof msg.ice === "string" && typeof msg.mid === "string" && typeof msg.index === "number") {
      to[0].send(JSON.stringify({ from: me.seat, mid: msg.mid, index: msg.index, ice: msg.ice }));
    }
  }

  // Gives a seated player's seat back at once: his socket is told why and closed, the others are told he left.
  free(ws, a, reason, why = "") {
    ws.serializeAttachment({ ...a, seat: -1 });
    try {
      if (why) ws.send(JSON.stringify({ error: why }));
      ws.close(1000, reason);
    } catch {} // already closing
    this.tellLeft(ws, a.seat);
  }

  tellLeft(ws, seat) {
    for (const o of this.ctx.getWebSockets()) {
      if (o === ws) continue;
      try {
        o.send(JSON.stringify({ left: seat }));
      } catch {} // a socket this room closed whose close is not answered yet: the rest must still be told
    }
  }

  async webSocketClose(ws) {
    const me = ws.deserializeAttachment();
    if (me.match && this.ctx.storage.kv.get("match")?.id === me.match) {
      ws.serializeAttachment({ ...me, seat: -1 }); // a closing socket may still be listed: settle must not take him for seated
      // The other is told he left once the fight is settled (settle): the players' own link may still carry it on.
      return this.ended(me, (m, i) => (m.gone[i] = true));
    }
    if (!me.build || me.seat < 0) return; // never got past hello, or freed above: nobody to tell, or told already
    this.tellLeft(ws, me.seat);
    if (me.offer) this.callOff("The other player left");
  }

  webSocketError(ws) {
    return this.webSocketClose(ws);
  }

  // ---- Fights for rating. The host picks the kind, both are shown the stake, both say yes, and the room waits for both
  // games to tell the same end. Nothing here touches the fight itself. The running one is kept in storage, as {id, kind,
  // seats, players, gains, began, report, gone, tries}, the lists in the order of the seats.

  // Everybody past hello, lowest seat first: [[socket, attachment], ...].
  seated() {
    return this.ctx.getWebSockets().map((ws) => [ws, ws.deserializeAttachment()]).filter(([, a]) => a.build && a.seat >= 0).sort((a, b) => a[1].seat - b[1].seat);
  }

  tell(msg, to = this.seated()) {
    for (const [ws] of to) {
      try {
        ws.send(JSON.stringify(msg));
      } catch {} // already closing
    }
  }

  tellRatings() {
    this.tell({ mmr: this.seated().filter(([, a]) => a.player).map(([, a]) => [a.seat, a.mmr]) });
  }

  // One seat asks another to be friends, or says yes to him: the same word. Their numbers are the Ledger's own, never a key.
  async befriend(ws, me, seat) {
    if ((me.bonds || 0) >= BONDS) return;
    ws.serializeAttachment({ ...me, bonds: (me.bonds || 0) + 1 });
    const him = this.seated().find(([, a]) => a.seat === seat && a.seat !== me.seat);
    let r = { why: "The friends cannot be reached now" };
    if (!me.player) r = { why: "It needs your account" };
    else if (!him) r = { why: "That player has left" };
    else if (!him[1].player) r = { why: "No account there" };
    else {
      try {
        r = await ledger(this.env).befriend(me.player, him[1].player);
      } catch {}
    }
    this.tell(r.is ? { befriend: seat, is: r.is, id: him[1].player } : { befriend: seat, why: r.why }, [[ws]]);
    // He may have left during the wait, and his seat may be another's. One who blocked him is told nothing, and the asker not that.
    if (["asks", "friends"].includes(r.his) && him[0].deserializeAttachment().seat === seat) this.tell({ befriend: me.seat, is: r.his, id: me.player }, [him]);
  }

  async rated(ws, me, msg) {
    if (msg.account !== undefined) {
      // One try a socket, so wrong keys are slowed by the limit on joins.
      if (me.knocked || typeof msg.account !== "string" || !KEY.test(msg.account)) return;
      ws.serializeAttachment({ ...me, knocked: true });
      let who = null;
      try {
        who = await ledger(this.env).seat(await hashed(msg.account), msg.slate);
      } catch {}
      if (!who?.id) return me.strangers ? undefined : this.callOff("The ratings cannot be reached now");
      ws.serializeAttachment({ ...ws.deserializeAttachment(), player: who.id, mmr: who.rating });
      if (me.strangers) return; // known for befriend() alone: these two never fight for rating
      this.tellRatings();
      return this.offer();
    }
    if (msg.kind !== undefined && me.seat === 0 && !me.match) {
      if (typeof msg.kind !== "string" || (msg.kind !== "" && !Object.hasOwn(KINDS, msg.kind))) return;
      this.clear({ kind: msg.kind });
      this.tell({ kind: msg.kind });
      return this.offer();
    }
    if (msg.answer !== undefined && me.offer && msg.answer === me.offer.id) {
      if (msg.yes !== true) return this.callOff("The fight for rating was declined");
      ws.serializeAttachment({ ...me, yes: true });
      const two = this.seated();
      if (two.length === 2 && two.every(([, a]) => a.yes && a.offer?.id === msg.answer)) await this.go(two, me.offer);
      return;
    }
    if (!me.match) return;
    if (msg.began === me.match) {
      const m = this.ctx.storage.kv.get("match");
      if (!m || m.began[m.seats.indexOf(me.seat)]) return;
      m.began[m.seats.indexOf(me.seat)] = true;
      this.ctx.storage.kv.put("match", m);
    } else if (msg.report === me.match) {
      // How his game saw it end: {winner: seat or -1, frame, sum}, or {lost} the other, or that he himself {left}.
      const r = msg.lost === 1 ? { lost: 1 } : msg.left === 1 ? { left: 1 } :
        whole(msg.winner, -1, SEATS - 1) && whole(msg.frame, 1, 1e8) && whole(msg.sum, 0, 2 ** 32 - 1) ? { winner: msg.winner, frame: msg.frame, sum: msg.sum } : null;
      if (r) await this.ended(me, (m, i) => (m.report[i] ??= r));
    }
  }

  // Every seat forgets the open offer; `host`: what the host's seat remembers from here on.
  clear(host = {}) {
    for (const [ws, a] of this.seated()) ws.serializeAttachment({ ...a, kind: "", offer: null, yes: false, ...(a.seat === 0 ? host : {}) });
  }

  callOff(why) {
    const host = this.seated().find(([, a]) => a.seat === 0);
    if (!host || !host[1].kind) return;
    this.clear();
    this.tell({ kind: "", why });
  }

  // Once two players with accounts are here and a kind is picked: what each would win and lose, told to both.
  async offer() {
    const two = this.seated();
    const kind = two[0]?.[1].kind;
    if (!kind || two.length < 2) return;
    if (two.length > 2) return this.callOff("Only two can fight for rating");
    const ids = two.map(([, a]) => a.player);
    if (!ids[0] || !ids[1] || two[0][1].offer) return;
    const offers = (two[0][1].offers || 0) + 1;
    if (offers > OFFERS) return this.callOff("Enough rated fights in this room: make a new one");
    two[0][0].serializeAttachment({ ...two[0][1], offers });
    let o = { why: "The ratings cannot be reached now" };
    try {
      o = await ledger(this.env).offer(kind, ids[0], ids[1]);
    } catch {}
    const now = this.seated(); // somebody may have come, gone or picked during the wait
    if (now.length !== 2 || now[0][1].kind !== kind || now[0][1].offer || now.some(([, a], i) => a.player !== ids[i])) return;
    if (o.why) return this.callOff(o.why);
    const offer = { id: crypto.randomUUID(), kind, gains: o.gains };
    now.forEach(([ws, a], i) => {
      ws.serializeAttachment({ ...a, mmr: o.ratings[i], offer, yes: false });
      this.tell({ offer: offer.id, kind, me: o.ratings[i], them: o.ratings[1 - i], win: o.gains[i], lose: o.gains[1 - i] }, [[ws]]);
    });
  }

  // Both said yes: the room is shut and both games begin.
  go(two, offer) {
    this.ctx.storage.kv.put("match", { id: offer.id, kind: offer.kind, seats: two.map(([, a]) => a.seat), players: two.map(([, a]) => a.player),
      gains: offer.gains, began: [false, false], report: [null, null], gone: [false, false], tries: 0 });
    this.clear();
    for (const [ws, a] of this.seated()) ws.serializeAttachment({ ...a, match: offer.id, at: Date.now(), locked: a.seat === 0 });
    this.tell({ go: offer.id, kind: offer.kind });
    return this.ctx.storage.setAlarm(Date.now() + BEGIN_MS);
  }

  // `note` writes down what became of `me` in the running fight; once nothing more is to come, or DUE_MS later, it is settled.
  async ended(me, note) {
    const m = this.ctx.storage.kv.get("match");
    if (!m || m.id !== me.match || m.verdict !== undefined) return; // decided already: only the Ledger is waited for
    const before = JSON.stringify(m);
    note(m, m.seats.indexOf(me.seat));
    if (JSON.stringify(m) === before) return; // told again: nothing to write
    const due = m.began[0] && m.began[1] && !m.due && m.report.some(Boolean);
    if (due) m.due = true;
    this.ctx.storage.kv.put("match", m);
    if (m.began[0] !== m.began[1]) {
      // Only one said it began. The silent one's going decides nothing: his game may be playing on. The other's word does.
      const k = m.began.indexOf(true);
      return m.report[k] || m.gone[k] ? this.settle(m) : undefined;
    }
    if (!m.began[0] || [0, 1].every((k) => m.report[k] || m.gone[k])) return this.settle(m);
    // A closed room socket alone ends nothing: the players' own link may carry the fight on, and the other game will say.
    if (due) await this.ctx.storage.setAlarm(Date.now() + DUE_MS);
  }

  async alarm() {
    if (this.ctx.storage.kv.get("strangers")) return this.ctx.storage.deleteAll(); // both are in, or never come
    const m = this.ctx.storage.kv.get("match");
    if (!m || (m.verdict === undefined && m.began[0] && m.began[1] && !m.report.some(Boolean))) return; // both began in time: they fight on
    await this.settle(m);
  }

  // Whose the fight is: 0 or 1, the place in the match's lists. Both games tell the same end: its winner. Else one of them
  // alone is gone, or says it stood still: it loses. Nobody's: -1, or -2, which is noted (Ledger.dispute), if they are at odds, if both say
  // the other is lost, if one says so or tells the end while the other is here and silent (a loser may have cut the players' link), or if one fought it to the end and won while the other never said it began: else silence would save every loser.
  verdict(m) {
    if (!m.began[0] || !m.began[1]) {
      const k = m.began.indexOf(true);
      return k >= 0 && m.report[k]?.frame && m.report[k].winner === m.seats[k] ? -2 : -1;
    }
    const [a, b] = m.report;
    if (a && b) {
      if (!a.left !== !b.left) return a.left ? 1 : 0;
      if (!a.frame && !b.frame) return a.left ? -1 : -2;
      return a.winner === b.winner && a.frame === b.frame && a.sum === b.sum ? m.seats.indexOf(a.winner) : -2;
    }
    const alive = [0, 1].map((i) => {
      if (m.report[i]) return !m.report[i].left;
      const his = this.seated().find(([, s]) => s.match === m.id && s.seat === m.seats[i]);
      return !m.gone[i] && !!his && Date.now() - Math.max(his[1].at, this.ctx.getWebSocketAutoResponseTimestamp(his[0])?.getTime() || 0) <= ALIVE_MS;
    });
    if (alive[0] === alive[1]) return alive[0] ? -2 : -1;
    const here = alive[0] ? 0 : 1;
    return m.report[here]?.winner === m.seats[1 - here] ? -1 : here; // the other had won and closed his game too soon to say so
  }

  async settle(m) {
    const won = m.verdict ?? this.verdict(m);
    let r = null;
    if (won !== -1) {
      if (m.verdict === undefined) {
        m.verdict = won;
        this.ctx.storage.kv.put("match", m); // before the wait: a report that comes in during it changes nothing
      }
      try {
        // Against both, but against him alone who never said it began.
        if (won < 0) await ledger(this.env).dispute([0, 1].filter((i) => !m.began[i] || m.began[1 - i]).map((i) => [m.players[i], m.players[1 - i]]));
        else r = await ledger(this.env).settle(m.id, m.kind, m.players[won], m.players[1 - won], m.gains[won]);
      } catch {
        if (this.ctx.storage.kv.get("match")?.id !== m.id) return;
        if (m.tries < TRIES) {
          this.ctx.storage.kv.put("match", { ...m, tries: m.tries + 1 });
          return this.ctx.storage.setAlarm(Date.now() + DUE_MS * 2 ** m.tries);
        }
      }
    }
    if (this.ctx.storage.kv.get("match")?.id !== m.id) return; // settled by another message during the wait
    for (const [ws, a] of this.seated()) {
      if (a.match !== m.id) continue;
      ws.serializeAttachment({ ...a, match: "", ...(m.began[0] && m.began[1] ? {} : { locked: false }), ...(r ? { mmr: r.ratings[m.seats.indexOf(a.seat) === won ? 0 : 1] } : {}) });
    }
    this.tell({ result: m.id, winner: r ? m.seats[won] : -1, points: r ? r.points : 0 });
    this.tellRatings();
    for (const seat of m.seats) if (!this.seated().some(([, a]) => a.seat === seat)) this.tell({ left: seat });
    await this.ctx.storage.deleteAll(); // an emptied room leaves nothing behind, as before
  }
}

// Every account and every rated result, in one object's own SQLite: it does one thing after the other, so a result, its
// winner and its loser are written together or not at all. Of a key only the hash comes here.
export class Ledger extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    this.sql = ctx.storage.sql;
    this.sql.exec(`CREATE TABLE IF NOT EXISTS player (id INTEGER PRIMARY KEY AUTOINCREMENT, hash TEXT NOT NULL UNIQUE, rating INTEGER NOT NULL DEFAULT ${FIRST},
      best INTEGER NOT NULL DEFAULT ${FIRST}, won INTEGER NOT NULL DEFAULT 0, lost INTEGER NOT NULL DEFAULT 0, rev INTEGER NOT NULL DEFAULT 0, data TEXT NOT NULL DEFAULT '{}', seen INTEGER NOT NULL)`);
    this.sql.exec("CREATE TABLE IF NOT EXISTS result (id TEXT PRIMARY KEY, day INTEGER NOT NULL, kind TEXT NOT NULL, winner INTEGER NOT NULL, loser INTEGER NOT NULL, points INTEGER NOT NULL) WITHOUT ROWID");
    this.sql.exec("CREATE INDEX IF NOT EXISTS won ON result (winner, loser, day)");
    this.sql.exec("CREATE INDEX IF NOT EXISTS lost ON result (loser)");
    this.sql.exec("CREATE TABLE IF NOT EXISTS dispute (player INTEGER NOT NULL, foe INTEGER NOT NULL, at INTEGER NOT NULL, PRIMARY KEY (player, foe)) WITHOUT ROWID");
    this.sql.exec("CREATE TABLE IF NOT EXISTS swept (day INTEGER NOT NULL)");
    this.sql.exec("CREATE TABLE IF NOT EXISTS friend (player INTEGER NOT NULL, other INTEGER NOT NULL, blocked INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (player, other)) WITHOUT ROWID");
    this.sql.exec("CREATE INDEX IF NOT EXISTS friend_of ON friend (other)");
    this.sql.exec(`CREATE TABLE IF NOT EXISTS squire (player INTEGER PRIMARY KEY, fighter TEXT NOT NULL, level INTEGER NOT NULL DEFAULT 1, rating INTEGER NOT NULL, won INTEGER NOT NULL DEFAULT 0,
      lost INTEGER NOT NULL DEFAULT 0, held INTEGER NOT NULL DEFAULT 0, fell INTEGER NOT NULL DEFAULT 0, open INTEGER NOT NULL DEFAULT 1, name TEXT NOT NULL DEFAULT '', card TEXT NOT NULL DEFAULT '{}',
      alt INTEGER NOT NULL DEFAULT 0, rev INTEGER NOT NULL DEFAULT 0, ticket TEXT NOT NULL DEFAULT '', against INTEGER NOT NULL DEFAULT 0, at INTEGER NOT NULL DEFAULT 0, data TEXT NOT NULL DEFAULT '')`);
    if (!this.sql.exec("PRAGMA table_info(squire)").toArray().some((c) => c.name === "climbs")) { // the first ones had none
      this.sql.exec("ALTER TABLE squire ADD COLUMN climbs INTEGER NOT NULL DEFAULT 0"); // his fights begun on
      this.sql.exec("ALTER TABLE squire ADD COLUMN day INTEGER NOT NULL DEFAULT 0");
    }
    this.sql.exec("CREATE TABLE IF NOT EXISTS tower_use (one INTEGER PRIMARY KEY, day INTEGER NOT NULL, calls INTEGER NOT NULL, reads INTEGER NOT NULL, rows INTEGER NOT NULL)");
    this.sql.exec("CREATE TABLE IF NOT EXISTS squire_result (player INTEGER NOT NULL, foe INTEGER NOT NULL, day INTEGER NOT NULL, won INTEGER NOT NULL, PRIMARY KEY (player, foe)) WITHOUT ROWID");
    ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair("ping", "pong"));
    this.here = new Map(); // player -> his games' sockets
    this.said = new Map(); // player -> {at, n}: their words in this minute
    const emptied = this.empty();
    for (const ws of ctx.getWebSockets()) emptied ? this.part(ws, "no account") : this.come(ws); // it has slept
  }

  // A new slate: nobody has an account any more. Once: the number is written with it or nothing is. The ids go on from the last one, so that
  // one a room still holds is nobody's.
  empty() {
    this.sql.exec("CREATE TABLE IF NOT EXISTS slate (n INTEGER NOT NULL)");
    if ((this.sql.exec("SELECT max(n) AS n FROM slate").one().n ?? 0) >= SLATE) return false;
    this.ctx.storage.transactionSync(() => {
      for (const table of ["player", "result", "dispute", "swept", "friend", "squire", "squire_result", "slate"]) this.sql.exec(`DELETE FROM ${table}`);
      this.sql.exec("INSERT INTO slate (n) VALUES (?)", SLATE);
    });
    return true;
  }

  // shortcut: counted in memory, so it starts again when the object has slept (only the tower's is kept, by hold()); a table if somebody ever works around it
  spend(rows) {
    const day = Math.floor(Date.now() / DAY_MS);
    if (day !== this.day) {
      [this.day, this.spent, this.made, this.offered, this.asks] = [day, 0, 0, new Map(), new Map()];
      this.used_up = this.sql.exec("SELECT calls, reads, rows FROM tower_use WHERE day = ?", day).toArray()[0] ?? { calls: 0, reads: 0, rows: 0 };
      [this.woke, this.held, this.tower] = [{ ...this.used_up }, null, null];
    }
    if (this.spent + rows > WRITES) throw new Error("daily limit");
    this.spent += rows;
  }

  row(by, value) {
    return this.sql.exec(`SELECT * FROM player WHERE ${by} = ?`, value).toArray()[0];
  }

  // `slate` in these four: the page's. It is asked here, not in front: a deploy does not change all parts at the same moment.
  load(hash, slate) {
    if (slate !== SLATE) return OLD;
    const p = this.row("hash", hash);
    if (p) this.used(p);
    return p ? { rev: p.rev, data: p.data, rating: p.rating, best: p.best, won: p.won, lost: p.lost, friends: this.ties(p.id).length } : null;
  }

  make(hash) {
    this.spend(0); // a new day first
    if (this.made >= NEWCOMERS) throw new Error("daily limit"); // before the rows are counted: who is refused writes none
    this.spend(2);
    this.made++;
    this.sweep();
    this.sql.exec("INSERT INTO player (hash, seen) VALUES (?, ?)", hash, Date.now());
  }

  // Once a day: accounts nobody uses, without a fight for rating.
  sweep() {
    const day = Math.floor(Date.now() / DAY_MS);
    if (this.sql.exec("SELECT day FROM swept WHERE day = ?", day).toArray().length) return;
    this.sql.exec("DELETE FROM swept");
    this.sql.exec("INSERT INTO swept (day) VALUES (?)", day);
    const old = Date.now() - UNUSED_MS;
    this.sql.exec("DELETE FROM dispute WHERE player IN (SELECT id FROM player WHERE seen < ? AND won = 0 AND lost = 0)", old);
    for (const side of ["player", "other"]) this.sql.exec(`DELETE FROM friend WHERE ${side} IN (SELECT id FROM player WHERE seen < ? AND won = 0 AND lost = 0)`, old);
    for (const [table, side] of [["squire", "player"], ["squire_result", "player"], ["squire_result", "foe"]]) this.sql.exec(`DELETE FROM ${table} WHERE ${side} IN (SELECT id FROM player WHERE seen < ? AND won = 0 AND lost = 0)`, old);
    this.sql.exec("DELETE FROM player WHERE seen < ? AND won = 0 AND lost = 0", old);
  }

  // He is still there: written down once in 30 days.
  used(p) {
    if (Date.now() - p.seen > 30 * DAY_MS) this.sql.exec("UPDATE player SET seen = ? WHERE id = ?", Date.now(), p.id);
  }

  // `rev`: the last one this device saw. An older one: another device saved since, and its data goes back to be joined.
  save(hash, rev, data, slate) {
    if (slate !== SLATE) return OLD;
    const p = this.row("hash", hash);
    if (!p && rev > 0) return { gone: 1 }; // deleted from another device
    if (p && p.rev !== rev) return { ...this.load(hash, slate), newer: 1 };
    if (!p) this.make(hash);
    if (p?.data !== data) {
      this.spend(1);
      this.sql.exec("UPDATE player SET data = ?, rev = rev + 1, seen = ? WHERE hash = ?", data, Date.now(), hash);
    }
    const { data: _, ...rest } = this.load(hash, slate);
    return rest;
  }

  remove(hash, slate) {
    if (slate !== SLATE) return OLD;
    const p = this.row("hash", hash);
    if (p) {
      const ties = this.ties(p.id);
      this.ctx.storage.transactionSync(() => {
        this.sql.exec("DELETE FROM friend WHERE player = ? OR other = ?", p.id, p.id);
        this.sql.exec("DELETE FROM result WHERE winner = ? OR loser = ?", p.id, p.id);
        this.sql.exec("DELETE FROM dispute WHERE player = ?", p.id);
        this.sql.exec("DELETE FROM squire WHERE player = ?", p.id);
        this.sql.exec("DELETE FROM squire_result WHERE player = ? OR foe = ?", p.id, p.id);
        this.sql.exec("DELETE FROM player WHERE id = ?", p.id);
      });
      this.tower?.delete(p.id);
      for (const ws of [...(this.here.get(p.id) || [])]) this.part(ws, "deleted");
      for (const id of ties) this.news(id, p.id);
    }
    return { gone: 1 };
  }

  // A player sits down in a room: his number here and his rating.
  seat(hash, slate) {
    if (slate !== SLATE) return OLD;
    if (!this.row("hash", hash)) this.make(hash);
    const p = this.row("hash", hash);
    this.used(p);
    return { id: p.id, rating: p.rating };
  }

  fought(kind, a, b) {
    return this.sql.exec("SELECT count(*) AS n FROM result WHERE ((winner = ? AND loser = ?) OR (winner = ? AND loser = ?)) AND day = ? AND kind = ?",
      a, b, b, a, Math.floor(Date.now() / DAY_MS), kind).one().n;
  }

  // His last DISPUTES disputes lie within a week, and the newest is not a week old.
  barred(player) {
    const at = this.sql.exec("SELECT at FROM dispute WHERE player = ? ORDER BY at DESC LIMIT ?", player, DISPUTES).toArray().map((d) => d.at);
    return at.length === DISPUTES && at[0] - at.at(-1) < 7 * DAY_MS && Date.now() - at[0] < 7 * DAY_MS;
  }

  // A fight ended at odds. Who lied cannot be known, so mostly it is noted for both, [[player, with whom], ...]: the latest one with each
  // other player, so nobody can shut an honest player out by himself.
  dispute(notes) {
    for (const [p, foe] of notes) if (this.row("id", p)) this.sql.exec("INSERT OR REPLACE INTO dispute (player, foe, at) VALUES (?, ?, ?)", p, foe, Date.now());
  }

  offer(kind, a, b) {
    if (a === b) return { why: "Both of you are on the same account" };
    const two = [this.row("id", a), this.row("id", b)];
    if (!two[0] || !two[1]) return { why: "The ratings cannot be reached now" };
    if (this.barred(a) || this.barred(b)) return { why: "Too many disputed results: no rated fight this week" };
    if (this.fought(kind, a, b) >= KINDS[kind].daily) return { why: kind === "duel" ? "You two have fought today's Honor Duel" : "You two have fought today's ranked matches" };
    this.spend(0);
    if ([a, b].some((p) => (this.offered.get(p) || 0) >= DAILY_OFFERS)) return { why: "Enough rated fights for today" };
    for (const p of [a, b]) this.offered.set(p, (this.offered.get(p) || 0) + 1);
    const r = two.map((p) => p.rating);
    return { ratings: r, gains: [gain(kind, r[0], r[1]), gain(kind, r[1], r[0])] };
  }

  // One result, once: told again it only answers again. The winner gets what the loser gives, which both were shown.
  settle(id, kind, winner, loser, points) {
    return this.ctx.storage.transactionSync(() => {
      const done = this.sql.exec("SELECT points FROM result WHERE id = ?", id).toArray()[0];
      const w = this.row("id", winner), l = this.row("id", loser);
      if (done) return { points: done.points, ratings: [w?.rating ?? 0, l?.rating ?? 0] };
      if (!w || !l || this.fought(kind, winner, loser) >= KINDS[kind].daily) return null; // deleted meanwhile, or a second room's fight came first
      const d = Math.min(points, l.rating);
      this.sql.exec("INSERT INTO result (id, day, kind, winner, loser, points) VALUES (?, ?, ?, ?, ?, ?)", id, Math.floor(Date.now() / DAY_MS), kind, winner, loser, d);
      this.sql.exec("UPDATE player SET rating = rating + ?, best = max(best, rating + ?), won = won + 1, seen = ? WHERE id = ?", d, d, Date.now(), winner);
      this.sql.exec("UPDATE player SET rating = rating - ?, lost = lost + 1, seen = ? WHERE id = ?", d, Date.now(), loser);
      return { points: d, ratings: [w.rating + d, l.rating - d] };
    });
  }

  // ---- Squire Conquest: a tower of every account's Squire, a floor each, by their ratings; none of it touches the players' own. A fight runs
  // on the climber's device alone, so its result is only his word: the server picks the foe and gives a ticket for him, each Squire can be
  // met once a day, and the steps are small. The order is never stored.

  charge(rows) {
    this.spend(rows);
    this.used_up.rows += rows;
  }

  // The day's use goes into its one row before it is used, so that a sleep never forgets any: as much ahead as since the object woke,
  // at most HOLD. That is a written row on waking, a few more in a busy hour and then one every HOLD rows; what was held and not used is lost.
  hold() {
    const u = this.used_up, h = this.held;
    if (h && u.calls <= h.calls && u.rows + 6 <= h.rows && u.reads < h.reads + HOLD * 100) return;
    this.charge(1);
    this.held = { calls: u.calls + Math.min(HOLD, u.calls - this.woke.calls - 1), reads: u.reads, rows: u.rows + Math.max(6, Math.min(HOLD, u.rows - this.woke.rows)) };
    this.sql.exec("INSERT OR REPLACE INTO tower_use (one, day, calls, reads, rows) VALUES (1, ?, ?, ?, ?)", this.day, this.held.calls, this.held.reads, this.held.rows);
  }

  // Every Squire without his table, read once while this object is awake (two rows an account) and kept right by what is written below.
  // shortcut: all accounts in memory, and read again after each sleep; from about 10,000 on keep the order in one row
  squires() {
    if (!this.tower) {
      const rows = this.sql.exec(`SELECT p.id, p.rating AS mmr, s.fighter, s.level, s.rating, s.won, s.lost, s.held, s.fell, s.open, s.name, s.card, s.alt, s.rev FROM player p LEFT JOIN squire s ON s.player = p.id`).toArray();
      this.used_up.reads += 2 * rows.length;
      this.tower = new Map(rows.map((r) => [r.id, r.fighter === null ? this.beginner(r.id, r.mmr) : { ...r, open: r.open === 1, card: JSON.parse(r.card) }]));
    }
    return this.tower;
  }

  // Of an account whose game has sent none yet: no name, and a fighter by its number.
  beginner(id, mmr) {
    return { id, mmr, fighter: FIGHTERS[id % FIGHTERS.length], level: 1, rating: Math.max(0, mmr - BEGINNER), won: 0, lost: 0, held: 0, fell: 0, open: true, name: "", card: {}, alt: 0, rev: 0 };
  }

  order(me) {
    return [...this.squires().values()].filter((s) => s.open || s.id === me).concat(HOUSE).sort((a, b) => b.rating - a.rating || a.id - b.id);
  }

  // `s` as it is in memory goes into its row; `more`: what only the row has.
  keep(s, more = {}) {
    this.charge(1);
    const row = { fighter: s.fighter, level: s.level, rating: s.rating, won: s.won, lost: s.lost, held: s.held, fell: s.fell, open: s.open ? 1 : 0, name: s.name, card: JSON.stringify(s.card), alt: s.alt, rev: s.rev, ...more };
    const names = Object.keys(row);
    this.sql.exec(`INSERT INTO squire (player, ${names.join(", ")}) VALUES (?${", ?".repeat(names.length)}) ON CONFLICT (player) DO UPDATE SET ${names.map((n) => `${n} = excluded.${n}`).join(", ")}`, s.id, ...Object.values(row));
  }

  // {what: "page" | "start" | "result", from, count, ticket, won, squire: {data, rev, name, card, alt, open}}: the Squire is sent with any of them
  // when he has changed. The answer is always the floors around him, or `count` from `from` on.
  climb(hash, slate, m) {
    if (slate !== SLATE) return OLD;
    if (!["page", "start", "result"].includes(m.what)) return { error: "Not understood" };
    this.spend(0);
    const u = this.used_up;
    if (++u.calls > TOWER.calls || u.reads >= TOWER.reads || u.rows + 7 > TOWER.rows || this.spent + 7 > WRITES) return RESTS;
    const p = this.row("hash", hash);
    if (!p) return { error: "No such account" };
    this.used(p);
    const all = this.squires();
    this.hold();
    if (!all.has(p.id)) all.set(p.id, this.beginner(p.id, p.rating));
    const me = all.get(p.id);
    me.mmr = p.rating;
    const out = {};
    try {
      return this.ctx.storage.transactionSync(() => {
        if (m.squire !== undefined) {
          const wrong = this.bring(me, m.squire, out);
          if (wrong) return wrong;
        }
        if (m.what !== "page") {
          const mine = this.sql.exec("SELECT rev, ticket, against, at, climbs, day FROM squire WHERE player = ?", me.id).toArray()[0];
          if (!mine?.rev) return { error: "Your Squire is not there yet" };
          if (m.what === "result" && mine.ticket && mine.ticket === m.ticket && typeof m.won === "boolean") {
            if (m.won && Date.now() - mine.at < SHORT_MS) return { error: "Not understood" };
            out.moved = this.judge(me, mine.against, m.won);
          }
          if (m.what === "start") {
            if (mine.ticket) this.judge(me, mine.against, false); // he left that fight
            Object.assign(out, this.challenge(me, mine.day === this.day ? mine.climbs : 0));
          }
        }
        return { ...out, ...this.floors(me, m.from, m.count) };
      });
    } catch (e) {
      this.tower = null; // it may be ahead of what is written
      throw e;
    }
  }

  // His player's Squire, if it is newer than the one here; else the one here goes back as `newer`.
  bring(me, squire, out) {
    const got = squire !== null && typeof squire === "object" ? fits(squire.data) : null;
    if (!got || !whole(squire.rev, 0, 2 ** 31) || typeof squire.open !== "boolean" || !whole(squire.alt, 0, 7) || typeof squire.name !== "string"
      || squire.card === null || typeof squire.card !== "object" || Array.isArray(squire.card) || JSON.stringify(squire.card).length > CARD) return { error: "Not understood" };
    const had = this.sql.exec("SELECT data FROM squire WHERE player = ?", me.id).toArray()[0]?.data || "";
    if (squire.rev !== me.rev) {
      out.newer = had;
      return;
    }
    const now = { fighter: got.fighter, level: got.level, open: squire.open, name: squire.open ? squire.name.slice(0, 10) : "", card: squire.open ? squire.card : {}, alt: squire.alt };
    if (got.data === had && Object.keys(now).every((k) => JSON.stringify(now[k]) === JSON.stringify(me[k]))) return;
    Object.assign(me, now, me.rev ? {} : { rating: me.mmr }, { rev: me.rev + 1 }); // he enters at the height of his player's rating
    this.keep(me, { data: got.data });
  }

  // Who comes next: the first above whom he has not met today, at the top the first below. The tower's own can be met again and again.
  foe(me, list) {
    const day = Math.floor(Date.now() / DAY_MS);
    const rows = this.sql.exec("SELECT foe, day FROM squire_result WHERE player = ?", me.id).toArray();
    this.used_up.reads += rows.length;
    const met = new Set(rows.filter((r) => r.day === day).map((r) => r.foe));
    const at = list.indexOf(me), free = (s) => !met.has(s.id);
    return list.slice(0, at).findLast(free) || list.slice(at + 1).find(free);
  }

  challenge(me, climbs) {
    if (climbs >= CLIMBS) return { why: "Enough climbs for today" };
    const foe = this.foe(me, this.order(me.id));
    if (!foe) return { why: "Nobody is left to meet today" };
    const ticket = crypto.randomUUID();
    this.charge(1);
    this.sql.exec("UPDATE squire SET ticket = ?, against = ?, at = ?, climbs = ?, day = ? WHERE player = ?", ticket, foe.id, Date.now(), climbs + 1, this.day, me.id);
    return { ticket, foe: { ...this.shown(foe), data: this.sql.exec("SELECT data FROM squire WHERE player = ?", foe.id).toArray()[0]?.data || "" } };
  }

  // Both move as by Elo, and he at least a floor: over whom he beat, or under the next below.
  judge(me, against, won) {
    const before = this.order(me.id), at = before.indexOf(me), was = me.rating;
    const foe = before.find((s) => s.id === against) || this.squires().get(against);
    if (foe) {
      const points = won ? gain("ranked", me.rating, foe.rating) : gain("ranked", foe.rating, me.rating);
      const house = foe.id < 0, above = before.indexOf(foe) < at;
      if (!house) foe.rating += won ? -points : points;
      if (won) me.rating = Math.max(me.rating + Math.max(points, 1), above ? foe.rating + 1 : 0);
      else me.rating = Math.max(0, Math.min(me.rating - points, (before[at + 1]?.rating ?? 1) - 1));
      me[won ? "won" : "lost"]++;
      if (!house) {
        foe[won ? "fell" : "held"]++;
        this.keep(foe);
        this.charge(1);
        this.sql.exec("INSERT OR REPLACE INTO squire_result (player, foe, day, won) VALUES (?, ?, ?, ?)", me.id, foe.id, Math.floor(Date.now() / DAY_MS), won ? 1 : 0);
      }
    }
    this.keep(me, { ticket: "", against: 0 });
    return { from: at + 1, to: this.order(me.id).indexOf(me) + 1, points: me.rating - was };
  }

  shown(s) {
    return { id: s.id, fighter: s.fighter, level: s.level, rating: s.rating, name: s.name, card: s.card, alt: s.alt, won: s.won + (s.held || 0), lost: s.lost + (s.fell || 0) };
  }

  floors(me, from, count) {
    const list = this.order(me.id), at = list.indexOf(me);
    const first = whole(from, 0, list.length) ? from : Math.max(0, at - 14);
    return { me: { ...this.shown(me), place: at + 1, rev: me.rev, open: me.open, held: me.held, fell: me.fell }, all: list.length, next: this.foe(me, list)?.id ?? 0,
      from: first, floors: list.slice(first, first + (whole(count, 1, 100) ? count : 20)).map((s) => this.shown(s)) };
  }

  // ---- Friends. A row says that `player` asked `other`, or blocked him; two that ask each other are friends. Nothing else is kept: a
  // friend's name and card come from his game while it runs (the socket's attachment) and stay on the other's device.

  // Everybody he has anything with.
  ties(id) {
    return this.sql.exec("SELECT other AS id FROM friend WHERE player = ? UNION SELECT player FROM friend WHERE other = ?", id, id).toArray().map((r) => r.id);
  }

  // What `other` is to `me`: "friends", "asked" (by me), "asks" (me), "blocked" (by me) or "". Blocked by him looks like an ask without an answer.
  between(me, other) {
    const row = (a, b) => this.sql.exec("SELECT blocked FROM friend WHERE player = ? AND other = ?", a, b).toArray()[0];
    const mine = row(me, other), his = row(other, me);
    if (mine?.blocked) return "blocked";
    if (!his || his.blocked) return mine ? "asked" : "";
    return mine ? "friends" : "asks";
  }

  // {is, his: what it is to the other} or {why}.
  befriend(me, other) {
    if (me === other) return { why: "That is your own account" };
    if (!this.row("id", me) || !this.row("id", other)) return { why: "No account there" };
    const was = this.between(me, other);
    if (was !== "friends" && was !== "asked") {
      this.spend(0);
      if (was !== "asks" && (this.asks.get(me) || 0) >= ASKS) return { why: "Enough asks for today" };
      const count = (side, id) => this.sql.exec(`SELECT count(*) AS n FROM friend WHERE ${side} = ? AND blocked = 0`, id).one().n;
      if (count("player", me) >= FRIENDS) return { why: "Your list is full" };
      if (was !== "asks" && count("other", other) >= 2 * FRIENDS) return { why: "Too many ask there already" };
      this.spend(2);
      if (was !== "asks") this.asks.set(me, (this.asks.get(me) || 0) + 1);
      this.sql.exec("INSERT OR REPLACE INTO friend (player, other, blocked) VALUES (?, ?, 0)", me, other);
      this.news(me, other);
      this.news(other, me);
    }
    return { is: this.between(me, other), his: this.between(other, me) };
  }

  // Off both lists; with `block` he cannot ask again. His own block of me stays.
  unfriend(me, other, block) {
    if (!this.between(me, other)) return;
    this.spend(block ? 4 : 2);
    this.ctx.storage.transactionSync(() => {
      this.sql.exec("DELETE FROM friend WHERE player = ? AND other = ?", me, other);
      this.sql.exec("DELETE FROM friend WHERE player = ? AND other = ? AND blocked = 0", other, me);
      if (block) this.sql.exec("INSERT INTO friend (player, other, blocked) VALUES (?, ?, 1)", me, other);
    });
    this.news(me, other);
    this.news(other, me);
  }

  // What his game says of him, if he is there and lets friends see it.
  live(id) {
    for (const ws of this.here.get(id) || []) {
      const a = ws.deserializeAttachment();
      if (a.show && Date.now() - Math.max(a.at, this.ctx.getWebSocketAutoResponseTimestamp(ws)?.getTime() || 0) < AWAY_MS) return a;
    }
    return null;
  }

  // A line of me's list. Only friends see who is there and his rating; one who asks shows his name.
  entry(me, id) {
    const is = this.between(me, id);
    const now = is === "friends" || is === "asks" ? this.live(id) : null;
    const mmr = is === "friends" ? { on: Boolean(now), mmr: this.sql.exec("SELECT rating FROM player WHERE id = ?", id).toArray()[0]?.rating ?? 0 } : {};
    return { id, is, ...mmr, ...(now ? { name: now.name, card: now.card } : {}) };
  }

  say(id, msg) {
    for (const ws of this.here.get(id) || []) {
      try {
        ws.send(JSON.stringify(msg));
      } catch {} // already closing
    }
  }

  news(me, other) {
    if (this.here.has(me)) this.say(me, { friend: this.entry(me, other) });
  }

  // He came, went, or shows himself otherwise: his friends who are there are told.
  seen(id) {
    for (const other of this.ties(id)) if (this.here.has(other) && this.between(other, id) === "friends") this.news(other, id); // the free plan counts rows read, too
  }

  come(ws) {
    const { id } = ws.deserializeAttachment() || {};
    if (id) this.here.set(id, (this.here.get(id) || new Set()).add(ws));
  }

  part(ws, why) {
    const { id } = ws.deserializeAttachment() || {};
    const all = this.here.get(id);
    ws.serializeAttachment({ gone: true }); // what he still sends until his side closes is not heard
    if (all?.delete(ws) && !all.size) this.here.delete(id);
    try {
      ws.close(1000, why);
    } catch {} // already closed
    return id;
  }

  async fetch() {
    for (const ws of this.ctx.getWebSockets()) {
      const a = ws.deserializeAttachment();
      if (!a.id && !a.gone && Date.now() - a.at > SILENT_MS) this.part(ws, "no hello");
    }
    const pair = new WebSocketPair();
    this.ctx.acceptWebSocket(pair[1]);
    pair[1].serializeAttachment({ at: Date.now() });
    return new Response(null, { status: 101, webSocket: pair[0] });
  }

  // First {hello: key, slate, name, card, show}, then {me: {name, card, show}}, {yes: id}, {remove: id}, {block: id}, {call: id, code}.
  async webSocketMessage(ws, text) {
    if (ws.deserializeAttachment()?.gone) return;
    if (typeof text !== "string" || text.length > 2000) return this.webSocketClose(ws);
    let msg;
    try {
      msg = JSON.parse(text);
    } catch {}
    const a = ws.deserializeAttachment() || {};
    if (msg === null || typeof msg !== "object") return this.webSocketClose(ws);
    const own = (m) => ({ name: typeof m.name === "string" ? m.name.slice(0, 10) : "", card: m.card !== null && typeof m.card === "object" && JSON.stringify(m.card).length <= CARD ? m.card : {}, show: m.show === true });
    if (!a.id) {
      if (a.asked || typeof msg.hello !== "string" || !KEY.test(msg.hello)) return this.webSocketClose(ws);
      ws.serializeAttachment({ ...a, asked: true });
      const p = this.row("hash", await hashed(msg.hello));
      if (ws.deserializeAttachment()?.gone) return; // meanwhile
      if (!p || msg.slate !== SLATE) { // no account yet, so no friends: nothing is made for who only looks
        ws.send(JSON.stringify({ all: [] }));
        return this.part(ws, "no account");
      }
      const games = [...(this.here.get(p.id) || [])];
      if (games.length >= 4) this.part(games[0], "too many");
      ws.serializeAttachment({ at: Date.now(), id: p.id, ...own(msg) });
      this.come(ws);
      ws.send(JSON.stringify({ all: this.ties(p.id).map((id) => this.entry(p.id, id)).filter((e) => e.is) }));
      return this.seen(p.id);
    }
    const now = Date.now(), n = this.said.get(a.id);
    if (!n || now - n.at > 60000) this.said.set(a.id, { at: now, n: 1 });
    else if (++n.n > WORDS) return this.webSocketClose(ws);
    if (msg.me !== null && typeof msg.me === "object") {
      ws.serializeAttachment({ ...a, ...own(msg.me) });
      return this.seen(a.id);
    }
    try {
      if (whole(msg.yes, 1, 2 ** 40) && this.between(a.id, msg.yes) === "asks") {
        const { why } = this.befriend(a.id, msg.yes);
        if (why) this.say(a.id, { why });
      } else if (whole(msg.remove, 1, 2 ** 40)) this.unfriend(a.id, msg.remove, false);
      else if (whole(msg.block, 1, 2 ** 40)) this.unfriend(a.id, msg.block, true);
      else if (whole(msg.call, 1, 2 ** 40) && typeof msg.code === "string" && /^[A-Z0-9]{5}$/.test(msg.code)) {
        const there = now - (a.called || 0) > CALL_MS && this.between(a.id, msg.call) === "friends" && Boolean(this.live(msg.call));
        ws.serializeAttachment({ ...a, called: now });
        if (there) this.say(msg.call, { call: a.id, code: msg.code });
        ws.send(JSON.stringify({ called: msg.call, there }));
      }
    } catch {
      this.say(a.id, { why: "The friends cannot be reached now" }); // the day's rows are used up
    }
  }

  webSocketClose(ws) {
    const id = this.part(ws, "");
    if (id && !this.here.has(id)) this.seen(id);
  }

  webSocketError(ws) {
    return this.webSocketClose(ws);
  }
}

// The line of who looks for anybody, first come first served, and the relay's keeper. Who waits is known by his socket alone:
// nothing is stored for it. Two objects for all: "lobby" is the line, "keeper" gives out the logins.
export class Lobby extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair("ping", "pong"));
    this.making = new Set(); // logins being made now, {kind, from}: they count too
    this.was = new Map(); // pass -> since when he had looked: whose opponent left before the fight is first in line again
  }

  async fetch() {
    const pair = new WebSocketPair();
    this.ctx.acceptWebSocket(pair[1]);
    pair[1].serializeAttachment({ at: Date.now() });
    return new Response(null, { status: 101, webSocket: pair[0] });
  }

  // The one message: {look: build, id: his device's own random number, last: the pair he was in last, never: [pairs], back: his pass}.
  // A pair is known by a hash of both ids, so nobody learns a number that tells who another one is.
  async webSocketMessage(ws, text) {
    if (typeof text !== "string" || text.length > MAX_MESSAGE) return ws.close(1009, "too big");
    let msg;
    try {
      msg = JSON.parse(text);
    } catch {}
    const me = ws.deserializeAttachment();
    if (me.asked) return this.away(ws, ""); // the game says one thing only
    const never = Array.isArray(msg?.never) ? msg.never.slice(0, NEVERS) : [];
    if (typeof msg?.look !== "string" || !msg.look || msg.look.length > 100 || typeof msg.id !== "string" || !KEY.test(msg.id) || !never.every((p) => typeof p === "string" && PAIR.test(p))) return ws.close(1003, "not understood");
    ws.serializeAttachment({ ...me, asked: true });
    if (!(await this.open("strangers"))) return this.away(ws, "Random match is closed for now");
    const at = this.was.get(msg.back) ?? Date.now();
    ws.serializeAttachment({ ...me, asked: true, build: msg.look, id: msg.id, last: String(msg.last ?? "").slice(0, 16), never, since: Date.now(), at });
    try {
      ws.send(JSON.stringify({ looking: 1 }));
    } catch {
      return this.webSocketClose(ws); // gone meanwhile
    }
    return this.ctx.blockConcurrencyWhile(() => this.pair());
  }

  away(ws, why) {
    try {
      ws.serializeAttachment({ asked: true });
      if (why) ws.send(JSON.stringify({ error: why }));
      ws.close(1000, "done");
    } catch {} // already closing
  }

  webSocketClose(ws) {
    ws.serializeAttachment({ asked: true }); // it may still be listed
  }

  webSocketError(ws) {
    return this.webSocketClose(ws);
  }

  async pair() {
    const now = Date.now();
    for (const [pass, at] of this.was) if (now - at > LOOKING_MS) this.was.delete(pass);
    let line = [];
    const all = this.ctx.getWebSockets().map((ws) => [ws, ws.deserializeAttachment()]).filter(([, a]) => a.build).reverse().sort((a, b) => b[1].since - a[1].since);
    for (const [ws, a] of all) {
      const pong = this.ctx.getWebSocketAutoResponseTimestamp(ws)?.getTime() || 0;
      if (now - a.since > LOOKING_MS) this.away(ws, "Nobody came in 15 minutes");
      else if (now - Math.max(a.since, pong) > QUIET_MS) this.away(ws, "");
      else if (line.some(([, b]) => b.id === a.id)) this.away(ws, "You look for an opponent in another window");
      else line.push([ws, a]);
    }
    line.reverse().sort((a, b) => a[1].at - b[1].at);
    while (line.length > 1) {
      const [ws, a] = line.shift();
      let found = null;
      for (const other of line) {
        const b = other[1];
        if (b.build !== a.build) continue;
        const both = (await hashed([a.id, b.id].sort().join(" "))).slice(0, 16);
        if (a.never.includes(both) || b.never.includes(both)) continue;
        const again = a.last === both || b.last === both;
        if (!found || !again) found = { other, both };
        if (!again) break; // not the same one twice, if somebody else waits
      }
      if (!found) continue;
      const code = Array.from(crypto.getRandomValues(new Uint8Array(8)), (n) => LETTERS[n % 32]).join("");
      const passes = [0, 1].map(() => Array.from(crypto.getRandomValues(new Uint8Array(16)), (n) => n.toString(16).padStart(2, "0")).join(""));
      try {
        await this.env.ROOM.get(this.env.ROOM.idFromName(code)).strangers(passes);
      } catch {
        return; // no room now: both keep their places until somebody else comes
      }
      line = line.filter((one) => one !== found.other);
      [[ws, a], found.other].forEach(([to, who], i) => {
        this.was.set(passes[i], who.at);
        try {
          to.send(JSON.stringify({ found: code, pass: passes[i], foe: found.both }));
        } catch {} // he has just gone: the other comes back to the front
        this.away(to, "");
      });
    }
  }

  // ---- The relay's keeper.

  // What was last read, {gb, heavy, at}, or undefined. Reads at most once in LOOK_MS.
  async reading() {
    const now = Date.now(), kv = this.ctx.storage.kv;
    if (!this.asked || now - this.asked >= LOOK_MS) {
      this.asked = now;
      this.asking = relayUsed(this.env).then((r) => r || relayUsed(this.env)).then((r) => {
        if (!r) throw new Error("no reading");
        kv.put("read", { ...r, at: now }); // kept: this object is put to sleep between two alarms
      }).catch(() => (this.asked = now - LOOK_MS + AGAIN_MS));
    }
    await this.asking; // one reading for all who ask meanwhile
    return kv.get("read");
  }

  // May one of these have a login now? Strangers only while the use is known. Friends also without a reading: theirs are
  // counted all the same, and a fault in the reading must not take the relay from them.
  async open(kind) {
    if (!metered(this.env)) return false; // nobody counts: strangers, who use nothing but the relay, could cost money
    const read = await this.reading(), full = read?.gb >= RELAY_GB;
    await this.wake(full ? 0 : LOOK_MS).catch(() => {});
    return !full && (kind === "friends" || Date.now() - (read?.at ?? 0) <= BLIND_MS);
  }

  // The alarm alone takes logins back, so that nobody's hello waits for it. Set anew here, should it ever have been lost.
  async wake(ms) {
    if (!this.live().length) return;
    const at = Date.now() + ms, set = await this.ctx.storage.getAlarm();
    if (set === null || set > at + 1000) await this.ctx.storage.setAlarm(at);
  }

  // The logins given out that have not run out. One taken back (`gone`) still counts for its address.
  out() {
    return (this.ctx.storage.kv.get("out") || []).filter((l) => l.until > Date.now());
  }

  live() {
    return this.out().filter((l) => !l.gone);
  }

  async login(kind, ttl, from = "") {
    if (!(await this.open(kind))) return null;
    // Every new room and every page loaded anew asks: an evening of them must not use up what one address may have.
    const has = from && this.live().find((l) => l.kind === kind && l.from === from && l.until - Date.now() >= LOGINS[kind].left * 1000);
    if (has) return has.list;
    const same = [...this.out(), ...this.making].filter((l) => l.kind === kind);
    if (same.length >= LOGINS[kind].all || (from && same.filter((l) => l.from === from).length >= LOGINS[kind].one)) return null;
    const one = { kind, from };
    this.making.add(one);
    try {
      const list = await turnLogin(this.env, ttl);
      const user = list?.find((s) => s.username)?.username;
      if (!user) return null;
      this.ctx.storage.kv.put("out", [...this.out(), { ...one, user, list, until: Date.now() + ttl * 1000 }]);
      await this.wake(LOOK_MS).catch(() => {}); // the next login sets it
      return list;
    } finally {
      this.making.delete(one);
    }
  }

  // How many of these could be taken back.
  async takeBack(logins) {
    const gone = new Set();
    await Promise.all(logins.slice(0, REVOKES).map(async (l) => {
      const r = await turnApi(this.env, `${encodeURIComponent(l.user)}/revoke`, {}).catch(() => null);
      if (r?.ok) gone.add(l.user); // else the next alarm tries again
    }));
    this.ctx.storage.kv.put("out", this.out().map((l) => (gone.has(l.user) ? { ...l, gone: true } : l))); // read anew: one may have been given out meanwhile
    return gone.size;
  }

  async alarm() {
    if (!this.live().length) return;
    await this.ctx.storage.setAlarm(Date.now() + LOOK_MS + 1000); // first: an alarm that fails seven times is never run again
    try {
      const read = await this.reading();
      const blind = Date.now() - (read?.at ?? 0) > 3 * BLIND_MS;
      const back = this.live().filter((l) => read?.gb >= RELAY_GB || read?.heavy.includes(l.user) || (blind && l.kind === "strangers"));
      if ((await this.takeBack(back)) && back.length > REVOKES) await this.ctx.storage.setAlarm(Date.now() + 1000);
    } catch {} // the next one tries again
  }
}
