// A visitor's paths through the booth's screens, for tools/web_play.cjs (which runs them):
// loading and its failures, the title's three parts and its four pilots, the mission report, the
// name, the board, the day turning over, the operator menu from every screen, keyboard, gamepad
// and phone. Each scenario gets `open(opts)`, which loads the game in a fresh browser profile.
const { sleep, boothCfg, scoresJson } = require("./web_play.cjs");

const DAY = 24 * 3600;
const SHORT = { "booth.cfg": boothCfg({ run_cap: 60 }) }; // the shortest night, for scenarios about what comes after it
const TEN = [["ANN", 990], ["BOB", 980], ["CAT", 970], ["DAN", 960], ["EVE", 950], ["FAY", 940], ["GUS", 930], ["HAL", 920], ["IDA", 910], ["JOE", 900]];
const FAST = 6;
const PILOTS = ["green", "pink", "blue", "orange"];

// A night played badly and fast: the beam stays on, so three windows catch it. Stops on the first
// frame of the mission report (or wherever the night led).
async function quickNight(s, opts = {}) {
	await s.start();
	await s.speed(opts.speed || FAST);
	await s.down("Space");
	const st = await s.until((x) => x.screen !== "play", 60, "the night ends");
	await s.up("Space");
	await s.speed(1);
	return st;
}
// Press the button once the screen takes it.
async function next(s, want) {
	const from = (await s.state()).screen;
	await sleep(from === "result" ? 1700 : 700);
	await s.press("Space");
	return s.until((x) => (want ? x.screen === want : x.screen !== from), 3, `${from} gives way${want ? " to " + want : ""}`);
}
async function toName(s) { await quickNight(s); return next(s, "name"); }
// Three presses, once the name screen takes the button (press_rest, 0.5 s).
async function saveName(s) { await sleep(650); for (let i = 0; i < 3; i++) { await s.press("Space"); await sleep(150); } }

// ---------------------------------------------------------------- loading
async function failures(open, labels) {
	const noWebgl = () => { const real = HTMLCanvasElement.prototype.getContext; HTMLCanvasElement.prototype.getContext = function (kind, ...a) { return kind === "webgl2" ? null : real.call(this, kind, ...a); }; };
	// The connection drops after the first megabyte.
	const breakOff = (ending) => { const real = window.fetch; window.fetch = async (url, ...a) => {
		const r = await real(url, ...a); if (!String(url).endsWith(ending)) return r;
		const from = r.body.getReader(); let sent = 0;
		return new Response(new ReadableStream({ async pull(c) { const { value, done } = await from.read(); if (done || sent > 1e6) return c.error(new TypeError("network error")); sent += value.length; c.enqueue(value); } }), { status: 200, headers: r.headers });
	}; };
	const cases = [
		["wasm missing", { before: (p) => p.route("**/*.wasm", (r) => r.fulfill({ status: 404, body: "" })) }],
		["pck missing", { before: (p) => p.route("**/*.pck", (r) => r.fulfill({ status: 404, body: "" })) }],
		["engine script missing", { before: (p) => p.route("**/index.js", (r) => r.fulfill({ status: 404, body: "" })) }],
		["network cut", { before: (p) => p.route("**/*.wasm", (r) => r.abort("connectionreset")) }],
		["wasm breaks off", { init: [[breakOff, ".wasm"]] }],
		["pck breaks off", { init: [[breakOff, ".pck"]] }],
		["no WebGL 2", { init: [[noWebgl]] }],
	];
	for (const [label, opts] of cases.filter(([l]) => labels.includes(l))) {
		const s = await open({ ...opts, unready: true });
		const failed = await s.page.waitForSelector("#boot.failed", { timeout: 15000 }).then(() => true, () => false);
		await sleep(1500); // the page is still drawing itself in when a quick failure comes
		const seen = await s.page.evaluate(() => ({
			text: [document.getElementById("phase").textContent, ...[...document.querySelectorAll("#boot .sub")].map((d) => d.textContent)],
			pct: document.getElementById("pct").textContent,
			start: document.getElementById("start").classList.contains("on"),
			busy: document.getElementById("boot").getAttribute("aria-busy"),
		}));
		s.check(failed, `${label}: the page says it failed`, seen.text);
		s.check(seen.text.some((t) => t.includes(label === "no WebGL 2" ? "try Chrome" : "reload the page")), `${label}: and what to do about it`, seen.text);
		s.check(seen.pct === "" && !seen.start && seen.busy === "false", `${label}: no percentage and no PRESS TO START are left on a failed page`, seen);
		await s.shot(label.replace(/ /g, "-"));
		await s.context.close(); // its console is meant to be red
	}
}

const SCENARIOS = {
	// A file that does not arrive, a browser without WebGL 2: the page must say so and offer a way out.
	async loading_fail(open) { await failures(open, ["wasm missing", "pck missing", "engine script missing", "network cut", "no WebGL 2"]); },
	async loading_breaks_off(open) { await failures(open, ["wasm breaks off", "pck breaks off"]); },

	// A connection that stays open and sends nothing raises no error: the page says it is slow.
	async loading_stalls(open) {
		const s = await open({ unready: true, before: (p) => p.route("**/*.pck", () => {}) });
		const said = () => s.page.evaluate(() => [...document.querySelectorAll("#boot .sub")].map((d) => d.textContent).join(" | "));
		await sleep(3000);
		s.check(!(await said()).includes("reload"), "three seconds without a byte is not yet a slow connection");
		await s.speed(8);
		const told = await s.page.waitForFunction(() => [...document.querySelectorAll("#boot .sub")].some((d) => d.textContent.includes("reload the page")), null, { timeout: 8000 }).then(() => true, () => false);
		s.check(told, "after twenty seconds without a byte the page says the connection is slow", await said());
		await s.shot("stalled");
		await s.context.close();
	},

	// A slow line: the cow rises with the real download and never goes back down.
	async loading_slow(open) {
		const s = await open({ unready: true, before: async (page, context) => {
			if (context.browser().browserType().name() !== "chromium") return;
			const cdp = await context.newCDPSession(page);
			await cdp.send("Network.enable");
			await cdp.send("Network.emulateNetworkConditions", { offline: false, latency: 60, downloadThroughput: 5e6, uploadThroughput: 1e6 });
		} });
		const seen = []; const t0 = Date.now(); let shot = false;
		while (Date.now() - t0 < 90000) {
			const at = await s.page.evaluate(() => { const p = document.getElementById("pct"), b = document.getElementById("start"); return !p || (b && b.classList.contains("on")) ? null : parseInt(p.textContent, 10); });
			if (at === null) break;
			if (!Number.isNaN(at)) seen.push(at);
			if (!shot && at >= 45) { shot = true; await s.shot("half-way"); }
			await sleep(150);
		}
		s.check(seen.every((x, i) => i === 0 || x >= seen[i - 1]), "progress never goes back", [seen[0], seen[seen.length - 1]]);
		s.check(new Set(seen).size > 8, "progress moves in small steps", new Set(seen).size);
		await s.ready();
		s.check((await s.state()).screen === "attract", `the title comes after ${((Date.now() - t0) / 1000).toFixed(0)} s`);
		await s.close();
	},

	// The press that leaves the loading screen is the loader's own: it starts no night.
	async loading_press(open) {
		const s = await open({ unready: true });
		await s.loaded();
		await s.shot("cow-aboard");
		await s.down("Space"); await sleep(1200);
		const gone = await s.page.evaluate(() => !document.getElementById("boot"));
		s.check(gone, "a press opens the game");
		await sleep(800);
		s.check((await s.state()).screen === "attract", "and a button still held from the loader starts no night", (await s.state()).screen);
		await s.up("Space"); await sleep(700);
		await s.press("Space");
		await s.until((x) => x.screen === "play", 2, "the next press starts the night");
		await s.close();
	},
};

module.exports = { SCENARIOS, LONG: [], quickNight, next, toName, saveName, DAY, SHORT, TEN, FAST, PILOTS };
