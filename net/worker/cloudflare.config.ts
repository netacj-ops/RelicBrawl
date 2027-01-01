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
    },
    env: {
      ROOM: bindings.durableObject({ worker: "relic-brawl-rooms", exportName: "Room" }),
      // Joins per address (src/index.js). The namespace is any number of our own; limits are counted per Cloudflare location.
      JOINS: bindings.rateLimit({ namespace: "7301", simple: { limit: 20, period: 60 } }),
      // Take this line out and the accounts and the rated fights are off; the rooms go on as before.
      LEDGER: bindings.durableObject({ worker: "relic-brawl-rooms", exportName: "Ledger" }),
      ACCOUNTS: bindings.rateLimit({ namespace: "7302", simple: { limit: 20, period: 60 } }),
    },
  },
});
