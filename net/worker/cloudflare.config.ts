import { bindings, defineConfig, exports } from "cf/config";
import * as entrypoint from "./src/index.js" with { type: "cf-worker" };

export default defineConfig({
  worker: {
    name: "relic-brawl-rooms",
    entrypoint,
    compatibilityDate: "2026-11-01",
    exports: {
      Room: exports.durableObject({ storage: "sqlite" }),
    },
    env: {
      ROOM: bindings.durableObject({ worker: "relic-brawl-rooms", exportName: "Room" }),
    },
  },
});
