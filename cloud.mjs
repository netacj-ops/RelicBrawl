// A stand-in for what the Worker asks of Cloudflare, as in net/worker/test/random.test.mjs: nothing used so far, and a login for the relay given as argument ("turn:host:port", user u, password c).
import { createServer } from "node:http";
const turn = process.argv[2];
createServer((q, a) => {
  console.log(`CLOUD asked: ${q.method} ${q.url.replace(/made-up/g, "*")}`);
  a.setHeader("content-type", "application/json");
  a.end(JSON.stringify(q.url === "/graphql" ? { data: { viewer: { accounts: [{ callsTurnUsageAdaptiveGroups: [], top: [] }] } }, errors: null }
    : { iceServers: [{ urls: [turn], username: "u", credential: "c" }] }));
}).listen(8899, "127.0.0.1");
