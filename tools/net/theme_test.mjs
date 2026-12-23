// The loading page's music (tools/net/web_shell.html, relicTheme), run without a browser:  node tools/net/theme_test.mjs
// It takes the page's own block and gives it a pretend <audio>, and checks: it starts at once where the browser lets
// it, else on the first touch, and says so meanwhile; the game's take-over gets the place, the copy fades out and
// never plays again; no Ogg, a failed file or no touch at all answer -1 and leave nothing behind.
import { readFileSync } from "node:fs";
import assert from "node:assert/strict";

const page = readFileSync(new URL("./web_shell.html", import.meta.url), "utf8");
const from = page.indexOf("window.relicTheme = (() => {"), to = page.indexOf("})();", from) + 5;
assert(from > 0 && to > from, "the page's music block was not found");
assert(from < page.indexOf("$GODOT_URL"), "the theme is asked for before the engine");

function setUp({ ogg = true, allowed = true, kept = null } = {}) {
	const seen = { notes: [], listeners: new Map(), audio: null, resumed: 0 };
	class Audio {
		constructor() { this.paused = true; this.currentTime = 0; this.duration = 100; this.volume = 1; this.on = {}; seen.audio = this; }
		canPlayType() { return ogg ? "probably" : ""; }
		addEventListener(name, f) { this.on[name] = f; }
		play() { if (!seen.allowed) return Promise.reject(new Error("NotAllowedError")); this.paused = false; return Promise.resolve(); }
		pause() { this.paused = true; }
		removeAttribute() { this.src = ""; }
		load() {}
	}
	seen.allowed = allowed;
	class Context { constructor() { this.state = "suspended"; } resume() { seen.resumed++; this.state = "running"; return Promise.resolve(); } }
	const window = { AudioContext: Context };
	const run = new Function("window", "Audio", "Loader", "localStorage", "addEventListener", "removeEventListener", "performance", "setInterval", "clearInterval",
		page.slice(from, to) + "\nreturn window;");
	run(window, Audio, { note: (text) => seen.notes.push(text) }, { getItem: () => kept },
		(name, f) => seen.listeners.set(name, f), (name) => seen.listeners.delete(name), performance, setInterval, clearInterval);
	return { seen, theme: window.relicTheme, window };
}
const tick = (ms = 5) => new Promise((r) => setTimeout(r, ms));

{  // sound allowed at once: it plays from 2 s before the end, at the default level; the game takes over
	const { seen, theme } = setUp();
	seen.audio.on.loadedmetadata();
	await tick();
	assert.equal(seen.audio.src, "theme.ogg");
	assert(!seen.audio.paused && seen.audio.loop && seen.audio.currentTime === 98);
	assert(Math.abs(seen.audio.volume - 0.72 * 0.84 * 0.84) < 1e-9);
	assert.deepEqual(seen.notes, [""]);
	seen.audio.currentTime = 12.5;
	assert.equal(theme.handOver(0.05), 12.5);
	assert.equal(seen.listeners.size, 0, "no touch starts it again");
	await tick(120);
	assert(seen.audio.paused && seen.audio.src === "", "faded out and stopped for good");
	assert.equal(theme.handOver(0.05), -1, "only once");
}
{  // sound refused: it says so, the first touch starts it and wakes the engine's own sound
	const { seen, theme, window } = setUp({ allowed: false, kept: "0.5" });
	await tick();
	assert.deepEqual(seen.notes, ["Click for sound"]);
	assert(seen.audio.paused);
	const engines = new window.AudioContext();
	seen.allowed = true;
	seen.listeners.get("click")();
	await tick();
	assert(!seen.audio.paused && seen.notes.at(-1) === "" && seen.resumed === 1 && engines.state === "running");
	assert(Math.abs(seen.audio.volume - 0.72 * 0.25) < 1e-9, "the saved volume counts");
	assert(theme.handOver(0.05) >= 0);
}
{  // the game is loaded before any touch: -1, and the page's copy never starts later
	const { seen, theme } = setUp({ allowed: false });
	await tick();
	assert.equal(theme.handOver(0.15), -1);
	assert(seen.listeners.size === 0 && seen.audio.paused && seen.notes.at(-1) === "");
}
{  // no Ogg in this browser, or the music switched off: nothing is fetched, the game is as it was
	for (const options of [{ ogg: false }, { kept: "0" }]) {
		const { seen, theme } = setUp(options);
		assert.equal(theme.handOver(0.15), -1);
		assert(seen.audio.src === undefined && seen.listeners.size === 0);
	}
}
{  // the file does not come: silence, -1, nothing left listening
	const { seen, theme } = setUp({ allowed: false });
	await tick();
	seen.audio.on.error();
	assert(seen.listeners.size === 0 && seen.notes.at(-1) === "");
	assert.equal(theme.handOver(0.15), -1);
}
console.log("theme_test: all passed");
