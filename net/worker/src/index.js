// Relic Brawl rooms: WebRTC signalling only (docs/net/DESIGN.md §6). A host opens /room/new and gets a short
// code; friends open /room/CODE. The Durable Object checks the build, hands out seats and relays offers, answers
// and ICE candidates between seats. No game data passes through here.
import { DurableObject } from "cloudflare:workers";

const SEATS = 4; // the most a room can hold; the host's hello says how many his build plays with (2 if it does not say)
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
// (TURN_KEY_ID, TURN_TOKEN). Without them, or if the call fails, the game gets STUN only.
async function iceServers(env) {
  if (!env.TURN_KEY_ID || !env.TURN_TOKEN) return ICE;
  try {
    const r = await fetch(`https://rtc.live.cloudflare.com/v1/turn/keys/${env.TURN_KEY_ID}/credentials/generate-ice-servers`, {
      method: "POST",
      headers: { Authorization: `Bearer ${env.TURN_TOKEN}`, "Content-Type": "application/json" },
      body: JSON.stringify({ ttl: 14400 }),
      signal: AbortSignal.timeout(3000), // a hung call must not hold the hello: the game gives up on the room at 10 s
    });
    const list = (await r.json()).iceServers;
    if (!r.ok || !Array.isArray(list)) return ICE;
    // Browsers refuse port 53, and a whole list that has a server with no address left.
    return list.map((s) => ({ ...s, urls: [].concat(s.urls).filter((u) => !/:53(\?|$)/.test(u)) })).filter((s) => s.urls.length);
  } catch {
    return ICE;
  }
}

export default {
  async fetch(request, env) {
    const m = new URL(request.url).pathname.match(/^\/room\/([A-Za-z0-9]{3,8})$/);
    if (!m) return new Response("Relic Brawl rooms", { status: 404 });
    if (request.headers.get("Upgrade") !== "websocket") return new Response("WebSocket only", { status: 426 });
    if (!ORIGINS.test(request.headers.get("Origin") || "")) return refused("This page may not use the Relic Brawl room server");
    // 20 joins a minute from one address: a few friends behind one router retrying, not a script collecting logins.
    // Cloudflare counts loosely and per location: it brakes bursts (60 at once: 40 seated), it is not an exact cap.
    const ip = request.headers.get("CF-Connecting-IP") || "";
    // An IPv6 home or server picks its address from a whole /64: count the /64 (the first 4 of its 8 groups).
    const [h, t = ""] = ip.split("::"), head = h ? h.split(":") : [], tail = t ? t.split(":") : [];
    const from = ip.includes(":") ? [...head, ...Array(Math.max(0, 8 - head.length - tail.length)).fill("0"), ...tail].slice(0, 4).join(":") : ip;
    if (env.JOINS && from && !(await env.JOINS.limit({ key: from })).success) return refused("Too many tries: wait a minute and try again");
    const host = m[1] === "new";
    let code = m[1].toUpperCase();
    if (host) {
      const r = crypto.getRandomValues(new Uint8Array(5));
      code = Array.from(r, (b) => LETTERS[b % 32]).join("");
    }
    const url = new URL(request.url);
    url.pathname = "/" + code;
    url.search = host ? "?host=1" : "";
    return env.ROOM.get(env.ROOM.idFromName(code)).fetch(new Request(url, request));
  },
};

export class Room extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    // The lobby's heartbeat, answered by the runtime itself: the room is not woken from hibernation for it.
    ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair("ping", "pong"));
  }

  async fetch(request) {
    const url = new URL(request.url);
    const host = url.searchParams.has("host");
    const all = this.ctx.getWebSockets().map((ws) => [ws, ws.deserializeAttachment()]);
    const locked = all.some(([, a]) => a.locked);
    const seated = [];
    for (const [ws, a] of all) {
      if (a.seat < 0) continue; // closed below, on an earlier join
      const pong = this.ctx.getWebSocketAutoResponseTimestamp(ws)?.getTime() || 0;
      if (a.build && !locked && Date.now() - Math.max(a.at, pong) > (a.seat === 0 ? HOST_DEAD_MS : DEAD_MS)) {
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
    if (host && taken.length > 0) refuse = "Could not make a room: try again";
    else if (!host && !taken.includes(0)) refuse = "No room with that code";
    else if (seated.some((a) => a.locked)) refuse = "That match has already started";
    else if (taken.length >= (seated.find((a) => a.seat === 0)?.seats || SEATS)) refuse = "That room is full";
    if (refuse) return refused(refuse);
    const pair = new WebSocketPair();
    let seat = 0;
    while (taken.includes(seat)) seat++;
    this.ctx.acceptWebSocket(pair[1]);
    pair[1].serializeAttachment({ seat, code: url.pathname.slice(1), build: "", at: Date.now() });
    return new Response(null, { status: 101, webSocket: pair[0] });
  }

  async webSocketMessage(ws, text) {
    if (typeof text !== "string" || text.length > MAX_MESSAGE) return ws.close(1009, "too big");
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
        const host = me.seat === 0 ? me : (others.find(([, a]) => a.seat === 0) || [])[1];
        return !host || (me.seat !== 0 && host.build !== msg.hello) ? "Different game version: both of you refresh the page" : "";
      };
      let refuse = refusal(); // before the TURN login is paid for
      let ice;
      if (!refuse) {
        me.asked = true;
        ws.serializeAttachment(me);
        // Fetched before anyone is told he is here: the room can take other messages while this waits.
        ice = await iceServers(this.env);
        others = seats();
        refuse = refusal(); // the host may have left or started during the wait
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
      ws.send(JSON.stringify({ you: me.seat, code: me.code, peers: ready.map(([, a]) => a.seat), ice }));
      for (const [o] of ready) o.send(JSON.stringify({ joined: me.seat }));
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
      if (him) this.free(him[0], him[1], "kicked", "The host could not connect to you: join again with the same code");
      return;
    }
    // After hello: only relays, {"to": seat, "sdp" | "ice": ...}, and only those fields: a player's message must
    // never read as the room's own ({"error"}, {"you"}, {"left"}).
    const to = others.find(([, a]) => a.seat === msg.to && a.build);
    if (!to) return;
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

  webSocketClose(ws) {
    const me = ws.deserializeAttachment();
    if (!me.build || me.seat < 0) return; // never got past hello, or freed above: nobody to tell, or told already
    this.tellLeft(ws, me.seat);
  }

  webSocketError(ws) {
    this.webSocketClose(ws);
  }
}
