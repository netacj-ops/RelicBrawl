import { bindings, defineConfig, exports } from "cf/config";
import * as entrypoint from "./src/index.js" with { type: "cf-worker" };

export default defineConfig({
  worker: {
    name: "relic-brawl-rooms",
    entrypoint,
    compatibilityDate: "2026-11-01",
    exports: {
      Room: exports.durableObject({ storage: "sqlite" }),
      Ledger: exports.durableObject({ storage: "sqlite" }), // accounts and ratings, one object for all
      Lobby: exports.durableObject({ storage: "sqlite" }), // random match and the relay's keeper, one object for all
    },
    env: {
      ROOM: bindings.durableObject({ worker: "relic-brawl-rooms", exportName: "Room" }),
      // Joins per address (src/index.js). The namespace is any number of our own; limits are counted per Cloudflare location.
      JOINS: bindings.rateLimit({ namespace: "7301", simple: { limit: 20, period: 60 } }),
      // Take this line out and the accounts and the rated fights are off; the rooms go on as before.
      LEDGER: bindings.durableObject({ worker: "relic-brawl-rooms", exportName: "Ledger" }),
      // Random match is open only with the secrets USAGE_TOKEN (an API token that may only read Account Analytics) and ACCOUNT_ID
      // there too: with them the relay's use is read and stopped before it costs anything. Without them the rooms go on as before.
      LOBBY: bindings.durableObject({ worker: "relic-brawl-rooms", exportName: "Lobby" }),
      ACCOUNTS: bindings.rateLimit({ namespace: "7302", simple: { limit: 20, period: 60 } }),
      LOOKS: bindings.rateLimit({ namespace: "7303", simple: { limit: 5, period: 60 } }), // searches for a random match
    },
  },
});
