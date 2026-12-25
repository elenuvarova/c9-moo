// A visitor's paths through the booth's screens, for tools/web_play.cjs (which runs them):
// loading and its failures, the title's three parts and its four pilots, the mission report, the
// name, the board, the day turning over, the operator menu from every screen, keyboard, gamepad
// and phone. Each scenario gets `open(opts)`, which loads the game in a fresh browser profile.
const fs = require("fs"), path = require("path");
const { spawnSync } = require("child_process");
const { sleep, boothCfg, scoresJson, BROWSER } = require("./web_play.cjs");
const { PAD_INIT } = require("./web_player.cjs");

const DAY = 24 * 3600;
const SHORT = { "booth.cfg": boothCfg({ run_cap: 60 }) }; // the shortest night, for scenarios about what comes after it
const TEN = [["ANN", 990], ["BOB", 980], ["CAT", 970], ["DAN", 960], ["EVE", 950], ["FAY", 940], ["GUS", 930], ["HAL", 920], ["IDA", 910], ["JOE", 900]];
const FAST = 6;
const PILOTS = ["green", "cyclops", "grey", "jelly"];

// A night played badly and fast: the beam stays on, so three windows catch it. Stops on the first
// frame of the mission report (or wherever the night led).
async function quickNight(s, opts = {}) {
	await s.start();
	await s.down("Space");
	// The calf that waits under the saucer goes aboard first: a night without a point has no name screen.
	await s.until((x) => x.run_score >= 1 || x.screen !== "play", 8, "the first calf goes aboard");
	await s.speed(opts.speed || FAST);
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
		s.check(seen.pct === "" && !seen.start && seen.busy === "false", `${label}: no percentage and no PRESS TO CONTINUE are left on a failed page`, seen);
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

	// The game runs a little before the loader lets go. A press in that moment starts no night behind
	// the loader, and the same key or button works on the title.
	async loading_early(open) {
		for (const who of ["Space", "the pad's A"]) {
			const s = await open({ unready: true, init: [[PAD_INIT]] });
			await s.page.evaluate(() => window.__pad.plug(true));
			const pad = (buttons) => s.page.evaluate((b) => window.__pad.set([0, 0], b), buttons);
			const press = async () => { if (who === "Space") return s.press("Space", 120); await pad([0]); await sleep(120); await pad([]); };
			const loader = (part) => s.page.evaluate((p) => !!document.querySelector(p), part);
			await s.page.waitForFunction(() => window.__moo, null, { timeout: 120000, polling: 20 });
			// A new screen takes no press for half a second, so they go on until the prompt is there.
			let n = 0;
			for (; await loader("#start:not(.on)"); n++) { await press(); await sleep(60); }
			let at = (await s.state()).screen;
			s.check(n > 2 && at === "attract", `${who}, pressed before the loader lets go, starts no night`, { presses: n, screen: at });
			if (await loader("#boot:not(.gone)")) await s.press("Space"); // the last early press may have come as the prompt did
			await s.page.waitForSelector("#boot", { timeout: 10000, state: "detached" });
			await sleep(800);
			at = (await s.state()).screen;
			s.check(at === "attract", "and the loader opens on the title", at);
			await press();
			await s.until((x) => x.screen === "play", 2, `${who} starts a night there`);
			await s.close();
		}
	},

	// What is held down while something else closes the loader starts no night until it is let go
	// and pressed again.
	async loading_held(open) {
		for (const who of ["Space", "the pad's A"]) {
			const s = await open({ unready: true, init: [[PAD_INIT]] });
			await s.page.evaluate(() => window.__pad.plug(true));
			const pad = (buttons) => s.page.evaluate((b) => window.__pad.set([0, 0], b), buttons);
			await s.page.waitForFunction(() => window.__moo, null, { timeout: 120000, polling: 20 });
			if (who === "Space") await s.down("Space"); else await pad([0]);
			await s.loaded();
			if (who === "Space") await s.page.mouse.click(400, 300); else await s.press("Enter");
			for (let i = 0; i < 30; i++) { if (who === "Space") await s.down("Space"); await sleep(50); } // a held key repeats
			let at = (await s.state()).screen;
			s.check(at === "attract", `${who}, held while the loader closes, starts no night`, at);
			if (who === "Space") await s.up("Space"); else await pad([]);
			await sleep(700);
			at = (await s.state()).screen;
			s.check(at === "attract", "nor does letting go", at);
			if (who === "Space") await s.press("Space"); else { await pad([0]); await sleep(120); await pad([]); }
			await s.until((x) => x.screen === "play", 2, `${who}, pressed again, starts one`);
			await s.close();
		}
		for (const stuck of [false, true]) {
			const s = await open({ unready: true, init: [[PAD_INIT]] });
			if (stuck) await s.page.evaluate(() => { window.__pad.plug(true); window.__pad.set([0, 0], [3]); });
			await s.ready(); await sleep(700);
			await s.page.evaluate((yes) => { window.__pad.set([0, 0], yes ? [3, 0] : [0]); if (!yes) window.__pad.plug(true); }, stuck);
			await s.until((x) => x.screen === "play", 2, stuck ? "with one button stuck since the loader, another starts a night" : "a pad that wakes on the title starts a night at its first press");
			await s.close();
		}
	},

	// On a slow computer a held key keeps the page's timers waiting while its frames go on. The
	// prompt comes all the same.
	async loading_timers(open) {
		const s = await open({ unready: true, init: [[() => {
			const real = window.setTimeout;
			window.setTimeout = (f, ms, ...rest) => {
				const phase = document.querySelector("#boot .phase");
				return phase && phase.textContent === "cow aboard" && ms > 0 ? 0 : real(f, ms, ...rest);
			};
		}]] });
		const came = await s.page.waitForSelector("#start.on", { timeout: 30000 }).then(() => true, () => false);
		s.check(came, "the prompt comes while the timers stand still");
		await s.close();
	},
};


// What the game has saved, once the browser has written it (Safari takes a moment).
async function saved(s, name, pred = (t) => t.length > 0) {
	let text = "";
	for (const end = Date.now() + 5000; Date.now() < end;) { text = (await s.files())[name] || ""; if (pred(text)) break; await sleep(200); }
	return text;
}
const entries = async (s, n) => { const t = await saved(s, "scores.json", (x) => { try { return JSON.parse(x).entries.length >= n; } catch (e) { return false; } }); try { return JSON.parse(t).entries; } catch (e) { return []; } };
async function openMenu(s) { await s.down("Escape"); await s.until((x) => x.menu, 5, "the menu opens"); await s.up("Escape"); await sleep(150); }
// Nobody at the controls: the night ends by itself and the title returns.
async function walkAway(s) { await s.speed(8); const st = await s.until((x) => x.screen === "attract", 12, "an abandoned night returns to the title"); await s.speed(1); return st; }

Object.assign(SCENARIOS, {
	// ---------------------------------------------------------------- the title
	// Title 7 s, the bot's night 8 s, and today's board 5 s only when someone has scored today.
	async attract_cycle(open) {
		for (const [label, files, want] of [
			["no scores", {}, { title: 7, demo: 15 }],
			["scores today", { "scores.json": scoresJson([["ELE", 31, 60, "jelly"], ["BOB", 27, 120]]) }, { title: 7, demo: 15, board: 20 }],
			["only yesterday's", { "scores.json": scoresJson([["ELE", 31, DAY * 1.5]]) }, { title: 7, demo: 15 }],
		]) {
			const s = await open({ files });
			await s.speed(4);
			// A part ends between the last sample that saw it and the next one. On a busy machine the
			// two can be a second apart, so the end is known only as closely as the samples came:
			// `slack` is the most the game (four times as fast) can have moved in between.
			const FRAME = 0.2; // the picture reaches this script up to a slow frame late
			const ends = {}, slack = {}; let last = "title", at = 0, seen = Date.now(); const t0 = Date.now();
			while (Date.now() - t0 < 14000) {
				const st = await s.state(), now = Date.now();
				if (st.phase !== last) {
					if (ends[last] !== undefined) break; // one whole cycle seen
					ends[last] = +at.toFixed(1); slack[last] = +((now - seen) / 1000 * 4).toFixed(1); last = st.phase;
					await s.speed(1); await sleep(250); await s.shot(`${label.replace(/\W+/g, "-")}-${last}`); await s.speed(4);
				}
				// A picture the game has not moved on from is no newer than when it was first seen.
				if (st.screen_time !== at) { at = st.screen_time; seen = Date.now(); }
				await sleep(15);
			}
			s.check(JSON.stringify(Object.keys(ends)) === JSON.stringify(Object.keys(want)), `${label}: the title shows ${Object.keys(want).join(", ")}`, ends);
			s.check(Object.keys(want).every((k) => ends[k] !== undefined && ends[k] < want[k] + 0.6 && ends[k] + Math.max(slack[k], 0.6) + FRAME > want[k]),
				`${label}: each part for as long as the design says`, { ends, slack });
			const st = await s.state();
			s.check(st.demo === true && st.screen === "attract", `${label}: a bot's night plays behind the title`);
			await s.close();
		}
	},

	// The button starts a night from the title, the bot's night and the board alike.
	async attract_start(open) {
		const s = await open({ files: { "scores.json": scoresJson([["ELE", 31]]) } });
		for (const phase of ["title", "demo", "board"]) {
			await s.speed(8);
			await s.until((x) => x.screen === "attract" && x.phase === phase && x.screen_time > 0.6, 12, `the title reaches its ${phase} part`);
			await s.speed(1); await sleep(700);
			if ((await s.state()).phase !== phase) { s.info(`${phase} passed before the press; trying again`); continue; }
			await s.press("Space");
			const st = await s.until((x) => x.screen === "play", 2, `a press on the ${phase} part starts a night`);
			// The bot's night is older than this at any part of the title; a slow machine may need a second to see the new one.
			s.check(st.elapsed < 3 && st.lives === 3 && st.run_score === 0 && !st.demo, `from the ${phase} part: a fresh night, not the bot's`, { elapsed: st.elapsed, lives: st.lives });
			await walkAway(s);
		}
		await s.close();
	},

	// Left and right on the title pick one of four pilots; the pilot flies the night and signs the board.
	async pilots(open) {
		const s = await open({ files: SHORT });
		await sleep(700);
		const seen = [(await s.state()).pilot];
		for (let i = 0; i < 4; i++) { await s.press("ArrowRight", 80); await sleep(200); seen.push((await s.state()).pilot); await s.shot("pilot-" + seen[seen.length - 1]); }
		s.check(JSON.stringify(seen) === JSON.stringify([...PILOTS, PILOTS[0]]), "right goes through the four pilots and round again", seen);
		await s.press("ArrowLeft", 80); await sleep(200);
		s.check((await s.state()).pilot === "jelly", "left goes the other way round", (await s.state()).pilot);
		await s.down("ArrowLeft"); await sleep(1500);
		let st = await s.state();
		s.check(st.pilot === "grey", "a held arrow picks one pilot, not a spin", st.pilot);
		s.check(st.phase === "title" && st.screen_time < 1.7, "and picking shows the title again", { phase: st.phase, t: st.screen_time });
		await s.up("ArrowLeft");
		// The night is flown by that pilot; a stick still pushed from the night picks no other.
		await quickNight(s);
		st = await next(s, "name");
		await saveName(s);
		st = await s.until((x) => x.screen === "board", 3, "the name is saved");
		await s.shot("board-grey");
		const rows = await entries(s, 1);
		s.check(rows.length === 1 && rows[0].pilot === "grey", "the board keeps the pilot beside the name", rows);
		await s.down("ArrowRight");
		st = await s.until((x) => x.screen === "attract", 9, "the board gives way to the title");
		await sleep(600);
		s.check((await s.state()).pilot === "grey", "an arrow held since the board picks no pilot, and the last pilot stays for the next visitor", (await s.state()).pilot);
		await s.up("ArrowRight");
		await s.close();
	},

	// ---------------------------------------------------------------- after a night
	// The mission report: no press skips it in the first second, a later press does, and it leaves by itself.
	async result_screen(open) {
		const s = await open({ files: SHORT });
		let st = await quickNight(s);
		s.check(st.screen === "result" && st.cause === "dawn" && st.score >= 1, "a night held to the end closes with the rooster and a score", { cause: st.cause, score: st.score });
		await s.press("Space", 60); await sleep(200);
		s.check((await s.state()).screen === "result", "a press in the first second does not skip the report");
		await sleep(1200);
		await s.shot("report");
		const files = await saved(s, "sessions.csv", (t) => t.includes(",dawn,"));
		s.check(files.includes(",dawn,"), "the session log has the night", files.trim().split("\n").pop());
		const t0 = Date.now();
		await s.speed(4);
		st = await s.until((x) => x.screen !== "result", 4, "the report leaves by itself");
		await s.speed(1);
		s.check(st.screen === "name", "to the name, for a score in today's ten", st.screen);
		// The other end of a night: three catches.
		await saveName(s); await s.until((x) => x.screen === "board", 3, "the board"); await next(s, "attract");
		await s.start();
		await s.speed(FAST);
		for (const end = Date.now() + 40000; Date.now() < end && (await s.state()).screen === "play";) { await s.press("Space", 120); await sleep(60); }
		await s.speed(1);
		st = await s.state();
		s.check(st.screen === "result" && (st.cause === "no_lives" || st.cause === "dawn"), "a night of presses ends busted or at dawn", { cause: st.cause, caught: st.caught_total });
		if (st.cause === "no_lives") { s.check(st.caught_total === 3, "busted after exactly three catches", st.caught_total); await sleep(1300); await s.shot("busted"); }
		await s.close();
	},

	// Letters: up and down with wrap and repeat, left and right with wrap, the button, the save.
	async name_letters(open) {
		const s = await open({ files: SHORT });
		let st = await toName(s);
		s.check(st.place === 1, "the name screen knows it is for the first place today", st.place);
		s.check(st.name === "AAA" && st.slot === 0, "the name starts at AAA, first letter", [st.name, st.slot]);
		await sleep(600);
		await s.press("ArrowUp", 60); await sleep(120);
		s.check((await s.state()).name === "BAA", "up is the next letter", (await s.state()).name);
		await s.press("ArrowDown", 60); await sleep(120); await s.press("ArrowDown", 60); await sleep(120);
		s.check((await s.state()).name === "ZAA", "down wraps from A to Z", (await s.state()).name);
		await s.press("ArrowLeft", 60); await sleep(120);
		s.check((await s.state()).slot === 2, "left wraps to the last letter", (await s.state()).slot);
		await s.press("ArrowRight", 60); await sleep(120); await s.press("ArrowRight", 60); await sleep(120);
		s.check((await s.state()).slot === 1, "right moves on", (await s.state()).slot);
		await s.down("ArrowUp"); await sleep(1300); await s.up("ArrowUp"); await sleep(120);
		st = await s.state();
		const n = st.name.charCodeAt(1) - 65;
		s.check(n >= 6 && n <= 10, "a held arrow repeats: about eight letters in 1.3 s", st.name);
		await s.shot("letters");
		await s.press("Space"); await sleep(150);
		s.check((await s.state()).slot === 2 && (await s.state()).screen === "name", "the button moves to the next letter");
		await s.press("Space");
		st = await s.until((x) => x.screen === "board", 2, "the button on the last letter saves");
		s.check(st.rank === 1 && st.today === 1, "the name is first on today's board", { rank: st.rank, today: st.today });
		const rows = await entries(s, 1);
		s.check(rows.length === 1 && rows[0].name === "Z" + String.fromCharCode(65 + n) + "A", "and in the scores file as typed", rows);
		await s.shot("board");
		await s.close();
	},

	// Nobody touches the name screen; then somebody never stops touching it.
	async name_timers(open) {
		const s = await open({ files: SHORT });
		let st = await toName(s);
		s.check(st.name_left === 15, "the name screen counts down from 15", st.name_left);
		await s.speed(8);
		st = await s.until((x) => x.screen === "board", 30, "a name nobody types is saved by itself");
		await s.speed(1);
		const rows = await entries(s, 1);
		s.check(rows.length === 1 && rows[0].name === "AAA", "as the letters shown", rows);
		await next(s, "attract");
		// A stick that never rests (or a child who never lets go) still ends within a minute.
		st = await toName(s);
		await s.speed(8);
		// By the game's own clock as last seen on the screen; `slack` is the most it can have moved
		// on (eight times as fast) between that look and the one that found the screen gone.
		let shown = 0, at = Date.now(), slack = 0;
		for (const end = Date.now() + 60000; Date.now() < end;) {
			st = await s.state();
			if (st.screen !== "name") { slack = (Date.now() - at) / 1000 * 8; break; }
			shown = st.screen_time; at = Date.now();
			await s.press("ArrowUp", 40); await s.press("ArrowDown", 40);
		}
		await s.speed(1);
		s.check(st.screen !== "name" && shown <= 60.05 && shown + Math.max(slack, 2) > 60, "a name screen that is always touched closes after a minute", { last_seen_at: +shown.toFixed(1), slack: +slack.toFixed(1) });
		await s.close();
	},

	// A rude three letters are saved as MOO.
	async name_rude(open) {
		const s = await open({ files: SHORT });
		await toName(s);
		await sleep(600);
		await s.press("Space"); await sleep(150);
		for (let slot = 0; slot < 2; slot++) {
			for (let i = 0; i < 8; i++) { await s.press("ArrowDown", 50); await sleep(90); }
			if (slot === 0) s.check((await s.state()).name === "ASA", "A, then S", (await s.state()).name);
			await s.press("Space"); await sleep(150);
		}
		await s.until((x) => x.screen === "board", 2, "the name is saved");
		const rows = await entries(s, 1);
		s.check(rows.length === 1 && rows[0].name === "MOO", "ASS goes on the board as MOO", rows);
		await s.shot("board");
		await s.close();
	},

	// Ten better scores today: no name screen. Ten better ones yesterday: they do not count.
	async not_in_top_ten(open) {
		let s = await open({ files: { ...SHORT, "scores.json": scoresJson(TEN.map(([n, v], i) => [n, v, 60 + i, PILOTS[i % 4]])) } });
		await quickNight(s);
		let st = await next(s);
		s.check(st.screen === "board" && st.rank === 0, "a score outside today's ten goes straight to the board", { screen: st.screen, rank: st.rank });
		await s.shot("full-board");
		s.check((await entries(s, 10)).length === 10, "and is not added to it");
		await s.close();
		s = await open({ files: { ...SHORT, "scores.json": scoresJson(TEN.map(([n, v]) => [n, v, DAY * 1.5])) } });
		await quickNight(s);
		st = await next(s);
		s.check(st.screen === "name", "yesterday's ten do not keep today's first visitor off the board", st.screen);
		await s.close();
	},

	// The board: how long it stays, and the next visitor's first press.
	async board_screen(open) {
		const s = await open({ files: { ...SHORT, "scores.json": scoresJson([["ANN", 1], ["BOB", 1, 120], ["CAT", 500, 180]]) } });
		await toName(s); await saveName(s);
		let st = await s.until((x) => x.screen === "board", 3, "the board");
		s.check(st.today === 4 && st.rank >= 2, "the new score takes its place among today's", { rank: st.rank, today: st.today, score: st.score });
		await s.shot("board");
		const t0 = await s.played();
		st = await s.until((x) => x.screen === "attract", 20, "the board leaves by itself");
		const stayed = (await s.played()) - t0;
		s.check(stayed > 4.5 && stayed < 7.5, "after six seconds", stayed.toFixed(1) + " s");
		s.check(st.phase === "title", "back on the title");
		// The press that leaves the board starts no night; the next one does.
		await toName(s); await saveName(s);
		await s.until((x) => x.screen === "board", 3, "the board again");
		await sleep(700); await s.down("Space");
		await s.until((x) => x.screen === "attract", 2, "a press leaves the board");
		await sleep(900);
		s.check((await s.state()).screen === "attract", "and, still held, starts no night");
		await s.up("Space"); await sleep(600); await s.press("Space");
		await s.until((x) => x.screen === "play", 2, "the next press starts one");
		await s.close();
	},

	// Midnight at the booth: yesterday's board is no longer shown, and today's first score is first.
	async new_day(open) {
		const s = await open({ files: { ...SHORT, "scores.json": scoresJson([["ELE", 500], ["BOB", 400, 120]]) } });
		let st = await s.state();
		s.check(st.today === 2, "two scores today", st.today);
		await s.page.evaluate((ms) => window.__shift(ms), DAY * 1000);
		st = await s.until((x) => x.today === 0, 5, "after midnight today's board is empty");
		await s.speed(8);
		const phases = new Set();
		for (const end = Date.now() + 4000; Date.now() < end;) { phases.add((await s.state()).phase); await sleep(40); }
		await s.speed(1);
		s.check(!phases.has("board"), "and the title no longer shows it", [...phases]);
		await toName(s); await saveName(s);
		st = await s.until((x) => x.screen === "board", 3, "the board");
		s.check(st.rank === 1 && st.today === 1, "the first score of the new day is first", { rank: st.rank, today: st.today });
		s.check((await entries(s, 3)).length === 3, "yesterday's scores stay in the file");
		await s.close();
	},

	// ---------------------------------------------------------------- the operator
	// The menu opens on every screen, stops it, and gives it back as it was.
	async operator_everywhere(open) {
		const s = await open({ files: SHORT });
		const check = async (screen) => {
			await openMenu(s);
			const a = await s.state(); await sleep(900); const b = await s.state();
			s.check(b.menu && b.screen === screen && b.screen_time === a.screen_time, `${screen}: the menu opens and the screen stands still`, { screen: b.screen, t: [a.screen_time, b.screen_time] });
			await s.shot("menu-" + screen);
			await s.press("Escape"); await sleep(300);
			const c = await s.state();
			s.check(!c.menu && c.screen === screen, `${screen}: Esc closes the menu and the screen is still there`, c.screen);
		};
		await check("attract");
		// The calf under the saucer first: a night without a point has no name screen.
		await s.start(); await s.down("Space"); await s.until((x) => x.run_score >= 1, 5, "a calf goes aboard"); await s.up("Space");
		await check("play");
		await s.speed(FAST); await s.down("Space"); await s.until((x) => x.screen === "result", 60, "the night ends"); await s.up("Space"); await s.speed(1);
		await check("result");
		await next(s, "name"); await check("name");
		await saveName(s); await s.until((x) => x.screen === "board", 3, "the board"); await check("board");
		await s.close();
	},

	// Every row of the menu does what it says, and the booth remembers it.
	async operator_settings(open) {
		const s = await open();
		await openMenu(s);
		const row = async (n) => { for (let i = (await s.state()).item; i !== n; i = (await s.state()).item) { await s.press(i < n ? "ArrowDown" : "ArrowUp", 60); await sleep(90); } };
		let st = await s.state();
		await s.press("ArrowLeft", 60); await sleep(120);
		s.check(Math.abs((await s.state()).volume - (st.volume - 0.1)) < 0.001, "left turns the volume down a step", [(await s.state()).volume]);
		for (let i = 0; i < 12; i++) { await s.press("ArrowLeft", 40); await sleep(60); }
		s.check((await s.state()).volume === 0, "down to silence and no further", (await s.state()).volume);
		for (let i = 0; i < 14; i++) { await s.press("ArrowRight", 40); await sleep(60); }
		s.check((await s.state()).volume === 1, "up to full and no further", (await s.state()).volume);
		await row(1); await s.press("Space", 60); await sleep(120);
		s.check((await s.state()).music === false, "the button turns the music off");
		await row(2); await s.press("ArrowRight", 60); await sleep(120);
		s.check((await s.state()).shake === false, "an arrow turns the shake off");
		await row(3); await s.press("Space", 60); await sleep(120);
		s.check((await s.state()).toggle_hold === true, "the beam button becomes press-to-hold");
		await row(4);
		const caps = [];
		for (let i = 0; i < 5; i++) { await s.press("ArrowLeft", 50); await sleep(80); }
		for (let i = 0; i < 5; i++) { caps.push((await s.state()).run_cap); await s.press("ArrowRight", 50); await sleep(80); }
		s.check(JSON.stringify(caps) === "[60,90,120,150,150]", "the night is 1:00, 1:30, 2:00 or 2:30 and stops at both ends", caps);
		await s.shot("settings");
		await row(8); await s.press("Space", 60); await sleep(300);
		s.check(!(await s.state()).menu, "Close closes");
		await sleep(700); await s.reload();
		st = await s.state();
		s.check(st.volume === 1 && st.music === false && st.shake === false && st.toggle_hold === true && st.run_cap === 150, "every setting survives a reload", { volume: st.volume, music: st.music, shake: st.shake, hold: st.toggle_hold, cap: st.run_cap });
		// Press to hold, press again to let go.
		await s.start();
		s.check((await s.state()).music_on === false, "no music in the night when it is off");
		await s.press("Space", 80); await sleep(500);
		st = await s.state();
		s.check(st.beam && !st.button, "press-to-hold: one press and the beam stays on with the button up", { beam: st.beam, button: st.button });
		await s.press("Space", 80); await sleep(200);
		s.check(!(await s.state()).beam, "the next press lets go");
		await s.close();
	},

	// Reset scores asks twice, and clears today's board.
	async operator_reset(open) {
		const s = await open({ files: { "scores.json": scoresJson([["ELE", 31], ["BOB", 27, 120]]) } });
		s.check((await s.state()).today === 2, "two scores to start with");
		await openMenu(s);
		for (let i = (await s.state()).item; i !== 7; i = (await s.state()).item) { await s.press("ArrowDown", 60); await sleep(90); }
		await s.press("Space", 60); await sleep(200);
		let st = await s.state();
		s.check(st.reset_armed && st.today === 2, "the first press only asks", { armed: st.reset_armed, today: st.today });
		await s.shot("reset-asks");
		await s.press("ArrowUp", 60); await sleep(150); await s.press("ArrowDown", 60); await sleep(150);
		s.check(!(await s.state()).reset_armed, "moving away takes the question back");
		await s.press("Space", 60); await sleep(200); await s.press("Space", 60); await sleep(300);
		st = await s.state();
		s.check(st.today === 0 && !st.reset_armed, "the second press clears the scores", { today: st.today });
		const text = await saved(s, "scores.json", (t) => { try { return JSON.parse(t).entries.length === 0; } catch (e) { return false; } });
		s.check(JSON.parse(text).entries.length === 0, "in the file too");
		await s.close();
	},

	// ---------------------------------------------------------------- hands
	// The button held from the title through every screen: nothing is skipped, nothing hangs.
	async held_through(open) {
		const s = await open({ files: SHORT });
		// (Held since the title, the start press itself keeps the beam off all night: "LET GO", no
		// points, no name. So: one tap to start, then the button goes down and stays down.)
		await s.start();
		await s.down("Space");
		let st = await s.until((x) => x.run_score >= 1, 5, "a calf goes aboard");
		await s.speed(FAST);
		// How long each screen stayed, by the game's own clock as last seen on it.
		// `slack`: the most the game can have moved on between the last look at a screen and the
		// look that found the next one (a busy machine leaves gaps).
		const seen = ["play"]; const stay = {}, slack = {}; let last = "play", shown = 0, at = Date.now();
		for (const end = Date.now() + 90000; Date.now() < end;) {
			st = await s.state();
			if (st.screen !== last) { stay[last] = shown; slack[last] = (Date.now() - at) / 1000 * FAST; seen.push(st.screen); last = st.screen; if (st.screen === "attract") break; }
			shown = st.screen_time; at = Date.now();
			await sleep(20);
		}
		await s.speed(1);
		s.check(JSON.stringify(seen) === '["play","result","name","board","attract"]', "a button held all the way goes through every screen in order", seen);
		const full = (k, want, least) => stay[k] <= want + 0.05 && stay[k] + Math.max(slack[k], least) > want;
		s.check(full("result", 6, 1) && full("name", 15, 2) && full("board", 6, 1), "and skips none: each stays its full time, and no longer", { stay, slack });
		await sleep(1500);
		s.check((await s.state()).screen === "attract", "held on the title, it starts no night");
		const rows = await entries(s, 1);
		s.check(rows.length === 1 && rows[0].name === "AAA", "the score is kept under the letters shown", rows);
		await s.up("Space"); await sleep(600); await s.press("Space");
		await s.until((x) => x.screen === "play", 2, "let go and pressed again, it starts one");
		await s.close();
	},

	// The press that starts the night, never let go: the night is kept, "LET GO" shows, no beam.
	async start_press_held(open) {
		const s = await open({ files: SHORT });
		await sleep(700);
		await s.down("Space");
		await s.until((x) => x.screen === "play", 2, "the press starts a night");
		// The word comes half a second into the hold and is shown for a second of every two.
		let st = await s.until((x) => x.screen !== "play" || (x.popups || []).some((w) => w.text === "LET GO"), 15, 'the screen says "LET GO"');
		s.check(!st.beam && st.beam_blocked && st.popups.some((w) => w.text === "LET GO"), 'held on, it lights no beam and the screen says "LET GO"', { beam: st.beam, blocked: st.beam_blocked, words: st.popups.map((w) => w.text) });
		await s.shot("let-go");
		await s.speed(8);
		st = await s.until((x) => x.screen !== "play" || x.elapsed > 22, 40, "22 s of the night pass");
		await s.speed(1);
		s.check(st.screen === "play" && st.elapsed > 22, "and the night is not thrown away as abandoned", { screen: st.screen, elapsed: st.elapsed });
		await s.up("Space"); await sleep(500); await s.down("Space");
		st = await s.until((x) => x.beam, 2, "let go and pressed again, the beam lights");
		await s.up("Space");
		await s.close();
	},

	// Every key the game answers to.
	async every_key(open) {
		const s = await open();
		await s.start();
		for (const [k, want] of [["ArrowLeft", (x) => x.move_x < -0.5], ["ArrowRight", (x) => x.move_x > 0.5], ["KeyA", (x) => x.move_x < -0.5], ["KeyD", (x) => x.move_x > 0.5], ["Space", (x) => x.button], ["KeyZ", (x) => x.button], ["Enter", (x) => x.button], ["NumpadEnter", (x) => x.button]]) {
			await s.down(k);
			const ok = await s.until(want, 1.5, `${k} is heard`).then(() => true, () => false);
			await s.up(k);
			// A slow machine draws a frame in a tenth of a second or more: wait for the frame that saw it.
			const free = await s.until((x) => !x.button && x.move_x === 0, 1.5, `${k} is let go`).then(() => true, () => false);
			s.check(ok && free, `${k} works and lets go`);
		}
		await s.down("ArrowLeft"); await s.down("ArrowRight");
		// (The frame in which the second key goes down may still fly by the first.)
		const both = await s.until((x) => x.move_x === 0, 1.5, "both keys are heard").then((x) => x, () => null);
		await sleep(200);
		s.check(both !== null && (await s.state()).move_x === 0, "left and right together cancel out", (await s.state()).move_x);
		await s.up("ArrowLeft"); await s.up("ArrowRight");
		await s.close();
	},

	// A gamepad alone: stick or d-pad, any of its buttons, pulled out and put back, and a second one.
	async gamepad(open) {
		const s = await open({ files: SHORT, init: [[PAD_INIT]] });
		const pad = (axes, buttons, index = 0) => s.page.evaluate(([a, b, i]) => window.__pad.set(a, b, i), [axes, buttons, index]);
		await s.page.evaluate(() => window.__pad.plug(true));
		await sleep(900);
		await pad([0, 0], [0]); await sleep(120); await pad([0, 0], []);
		await s.until((x) => x.screen === "play", 2, "the pad's A starts a night");
		await sleep(300);
		await pad([0, 0], [0]); await s.until((x) => x.run_score >= 1, 5, "held, A beams the calf up"); await pad([0, 0], []);
		await sleep(450);
		await pad([1, 0], []); await s.until((x) => x.move_x > 0.5, 2, "the stick flies right");
		await pad([-1, 0], []); await s.until((x) => x.move_x < -0.5, 2, "and left");
		await pad([0.2, 0], []); await sleep(150);
		s.check((await s.state()).move_x === 0, "a stick a little off centre does not fly", (await s.state()).move_x);
		await pad([0, 0], [15]); await s.until((x) => x.move_x > 0.5, 2, "the d-pad flies too");
		await pad([0, 0], []); await sleep(450);
		for (const b of [0, 1, 2, 3, 4, 5, 9]) {
			await pad([0, 0], [b]);
			const ok = await s.until((x) => x.button, 1.5, `button ${b} is the beam`).then(() => true, () => false);
			await pad([0, 0], []); await sleep(450);
			s.check(ok && !(await s.state()).button, `pad button ${b} lights the beam and lets go`);
		}
		// Pulled out with the beam held: the button is let go, the night goes on, and it comes back.
		await pad([1, 0], [0]); await s.until((x) => x.button, 2, "the button is down");
		await s.page.evaluate(() => window.__pad.plug(false)); await sleep(400);
		let st = await s.state();
		s.check(!st.button && !st.beam && st.screen === "play", "a pad pulled out holds nothing", { button: st.button, beam: st.beam });
		await s.page.evaluate(() => { window.__pad.set([0, 0], []); window.__pad.plug(true); }); await sleep(500);
		// (The farmer may have caught the saucer meanwhile: the button is what is asked about.)
		await pad([0, 0], [0]); await s.until((x) => x.button, 2, "put back, it works again"); await pad([0, 0], []);
		// A second pad plays as well (an arcade button may sit on another input).
		await s.page.evaluate(() => window.__pad.plug(true, 1)); await sleep(500);
		await pad([-1, 0], [1], 1);
		st = await s.until((x) => x.move_x < -0.5 && x.button, 2, "the second pad flies and beams");
		await pad([0, 0], [], 1);
		// The rest of the visit without a keyboard: report, name with the stick, board.
		// Fast only while the night is far from over: the report stays 6 s, which a slow machine at
		// eight times the speed can miss altogether, and then "A" would land on the name screen.
		await s.speed(FAST); await pad([0, 0], [0]);
		await s.until((x) => x.screen !== "play" || x.lives <= 1 || x.elapsed > x.cap - 4, 60, "the night nears its end");
		await s.speed(1);
		await s.until((x) => x.screen === "result", 75, "the night ends"); await pad([0, 0], []);
		await sleep(1700); await pad([0, 0], [0]); await sleep(100); await pad([0, 0], []);
		await s.until((x) => x.screen === "name", 3, "A leaves the report");
		await sleep(650);
		await pad([0, -1], []); await sleep(120); await pad([0, 0], []); await sleep(120);
		s.check((await s.state()).name === "BAA", "the stick picks a letter", (await s.state()).name);
		for (let i = 0; i < 3; i++) { await pad([0, 0], [0]); await sleep(120); await pad([0, 0], []); await sleep(160); }
		await s.until((x) => x.screen === "board", 3, "A saves the name");
		s.check((await entries(s, 1))[0].name === "BAA", "the name typed on the pad is on the board");
		await s.close();
	},

	// ---------------------------------------------------------------- phones
	// The whole visit with two thumbs.
	async phone_visit(open) {
		if (BROWSER !== "chromium") return;
		const s = await open({ files: SHORT, size: "844x390", touch: true });
		const at = await s.page.evaluate(() => { const mid = (id) => { const r = document.getElementById(id).getBoundingClientRect(); return { x: Math.round(r.x + r.width / 2), y: Math.round(r.y + r.height / 2) }; }; return { stick: mid("stick"), beam: mid("bbtn") }; });
		const right = { ...at.beam, id: 1 }, left = { ...at.stick, id: 2 };
		const tap = async (p, ms = 120) => { await s.touches("touchStart", [p]); await sleep(ms); await s.touches("touchEnd", []); };
		await sleep(700);
		// Anywhere on the right half is the beam, anywhere on the left the stick.
		await tap({ x: 700, y: 80, id: 1 });
		await s.until((x) => x.screen === "play", 3, "a tap anywhere on the right starts a night");
		// The first calf first: a night without points goes past the name screen.
		await sleep(300); await s.touches("touchStart", [right]);
		await s.until((x) => x.run_score > 0, 6, "a thumb on BEAM takes the first calf"); await s.touches("touchEnd", []); await sleep(100);
		await s.touches("touchStart", [{ x: 200, y: 120, id: 2 }]); await s.touches("touchMove", [{ x: 150, y: 120, id: 2 }]);
		await s.until((x) => x.move_x < -0.5, 2, "a thumb anywhere on the left flies");
		await s.touches("touchEnd", []);
		await s.speed(FAST); await s.touches("touchStart", [right]);
		await s.until((x) => x.screen === "result", 60, "the night ends"); await s.touches("touchEnd", []); await s.speed(1);
		await s.shot("report");
		await sleep(1700); await tap(right);
		await s.until((x) => x.screen === "name", 3, "a tap leaves the report");
		await sleep(650);
		await s.touches("touchStart", [left]); await s.touches("touchMove", [{ ...left, y: left.y - 50 }]); await sleep(150); await s.touches("touchEnd", []); await sleep(150);
		s.check((await s.state()).name === "BAA", "the stick pushed up picks a letter", (await s.state()).name);
		await s.shot("name");
		for (let i = 0; i < 3; i++) { await tap(right); await sleep(180); }
		const st = await s.until((x) => x.screen === "board", 3, "three taps save the name");
		s.check(st.rank === 1, "and it is on the board");
		await s.shot("board");
		await s.close();
	},

	// ---------------------------------------------------------------- interruptions
	// The page reloaded at every point of a visit: nothing is stuck, and a saved score stays saved.
	async reloads(open) {
		const s = await open({ files: SHORT });
		await s.start(); await s.down("Space"); await sleep(1500);
		await s.reload();
		let st = await s.state();
		s.check(st.screen === "attract" && !st.button && st.today === 0, "reloaded mid-night: the title, nothing held, no score", { screen: st.screen, button: st.button });
		await s.up("Space");
		await toName(s);
		await s.reload();
		st = await s.state();
		s.check(st.screen === "attract" && st.today === 0, "reloaded on the name screen: the score is not kept (no name was given)", st.today);
		await toName(s); await saveName(s);
		await s.until((x) => x.screen === "board", 3, "the board");
		await entries(s, 1);
		await s.reload();
		st = await s.state();
		s.check(st.today === 1, "reloaded on the board: the saved score is still there", st.today);
		await s.close();
	},

	// Two visitors one after the other: both on the board, both in the log.
	async two_visitors(open) {
		const s = await open({ files: SHORT });
		await sleep(700); await s.press("ArrowRight", 80); await sleep(300);
		await toName(s); await sleep(650); await s.press("ArrowUp", 60); await sleep(120); await saveName(s);
		await s.until((x) => x.screen === "board", 3, "the first is on the board"); await next(s, "attract");
		await sleep(700); await s.press("ArrowRight", 80); await sleep(300);
		await toName(s); await saveName(s);
		const st = await s.until((x) => x.screen === "board", 3, "the second is on the board");
		await s.shot("board");
		const rows = await entries(s, 2);
		s.check(rows.length === 2 && rows.map((r) => r.pilot).sort().join() === "cyclops,grey" && rows.map((r) => r.name).sort().join() === "AAA,BAA", "both scores are kept, each with its pilot and name", rows);
		const log = await saved(s, "sessions.csv", (t) => t.trim().split("\n").length >= 3);
		s.check(log.trim().split("\n").length === 3, "the session log has a line for each", log.trim().split("\n").length - 1);
		s.check(st.today === 2, "today's board counts two");
		await s.close();
	},

	// ---------------------------------------------------------------- the clock on the wall
	// Midnight passes while a visitor is choosing letters: the score goes on the new day's board.
	async midnight_on_name(open) {
		const s = await open({ files: { ...SHORT, "scores.json": scoresJson([["ELE", 500], ["BOB", 400, 120]]) } });
		let st = await toName(s);
		s.check(st.today === 2, "two scores on today's board when the name screen opens", st.today);
		await s.page.evaluate((ms) => window.__shift(ms), DAY * 1000);
		await sleep(1300);
		st = await s.state();
		s.check(st.screen === "name" && st.name === "AAA", "midnight leaves the name screen as it was", { screen: st.screen, name: st.name });
		await saveName(s);
		st = await s.until((x) => x.screen === "board", 3, "the name is saved");
		s.check(st.rank === 1 && st.today === 1, "the score is first on the new day's board", { rank: st.rank, today: st.today });
		await s.shot("board-after-midnight");
		s.check((await entries(s, 3)).length === 3, "and yesterday's two stay in the file");
		await s.close();
	},

	// The booth's clock is put right by a day (it ran ahead): the scores saved "tomorrow" do not
	// stand in today's visitors' way, and nothing is lost.
	async clock_back(open) {
		const s = await open({ files: { ...SHORT, "scores.json": scoresJson(TEN.map(([n, v], i) => [n, v, 60 + i])) } });
		let st = await s.state();
		s.check(st.today === 10, "ten scores today", st.today);
		await s.page.evaluate((ms) => window.__shift(ms), -DAY * 1000);
		st = await s.until((x) => x.today === 0, 5, "with the clock a day back, today's board is empty");
		await toName(s); await saveName(s);
		st = await s.until((x) => x.screen === "board", 3, "the name is saved");
		s.check(st.rank === 1 && st.today === 1, "a visitor gets on the board", { rank: st.rank, today: st.today });
		s.check((await entries(s, 11)).length === 11, "and the ten are still in the file");
		// An hour back (summer time ends): today's scores are still today's.
		await s.page.evaluate((ms) => window.__shift(ms), -DAY * 1000 - 3600 * 1000);
		await sleep(1500);
		st = await s.state();
		s.check(st.today === 1 || st.today === 0, "an hour back breaks nothing", st.today);
		await s.close();
	},

	// ---------------------------------------------------------------- eyes
	// Thirteen screens a booth or a visitor may have: the field fits each and keeps its shape.
	async sizes(open) {
		if (BROWSER !== "chromium") return;
		const SIZES = [[1920, 1080, 1], [3840, 2160, 1], [2560, 1440, 1], [1366, 768, 1], [1280, 800, 1], [1024, 768, 1], [1512, 945, 2],
			[2560, 1080, 1], [844, 390, 3], [667, 375, 2], [932, 430, 3], [390, 844, 3], [1180, 820, 2]];
		for (const [w, h, dpr] of SIZES) {
			const s = await open({ size: `${w}x${h}`, dpr });
			await sleep(500);
			const f = await s.canvasRect(), k = f.w / 320;
			s.check(f.x >= -0.5 && f.y >= -0.5 && f.right <= w + 0.5 && f.bottom <= h + 0.5 && Math.abs(f.w / f.h - 16 / 9) < 0.01, `${w}x${h}@${dpr}: the field fits and keeps its shape`, f);
			s.check(Number.isInteger(Math.round(k * dpr * 100) / 100), `${w}x${h}@${dpr}: a game pixel is a whole number of screen pixels`, k * dpr);
			s.info(`${w}x${h}@${dpr}: x${(k * dpr).toFixed(0)} (${k} CSS px), the field is ${Math.round(f.w / w * 100)}% of the width and ${Math.round(f.h / h * 100)}% of the height`);
			await s.shot(`${w}x${h}-title`);
			await s.start(); await s.down("Space"); await sleep(1500);
			await s.shot(`${w}x${h}-night`);
			await s.up("Space");
			await s.close();
		}
	},

	// The brightest things the game does, filmed at the canvas 60 times a second and judged by
	// tools/check_flashes.py (WCAG 2.3.1): the title, a night of mashing with its catches, and the
	// screens after it.
	async flashes(open) {
		if (BROWSER !== "chromium") return;
		const s = await open({ files: SHORT, size: "640x360" });
		await s.page.evaluate(() => {
			const c = document.getElementById("canvas"), k = document.createElement("canvas"); k.width = 32; k.height = 18;
			const g = k.getContext("2d", { willReadFrequently: true }); g.imageSmoothingQuality = "high"; // average the pixels
			let list = null, t0 = 0;
			requestAnimationFrame(function tick(t) {
				if (list) {
					g.drawImage(c, 0, 0, 32, 18);
					const d = g.getImageData(0, 0, 32, 18).data, row = new Array(1728);
					for (let i = 0, j = 0; i < d.length; i += 4) { row[j++] = d[i]; row[j++] = d[i + 1]; row[j++] = d[i + 2]; }
					list.push([(t - t0) / 1000, row]);
				}
				requestAnimationFrame(tick);
			});
			window.__film = (yes) => { if (yes) { t0 = document.timeline.currentTime; list = []; return null; } const out = list; list = null; return out; };
		});
		const film = () => s.page.evaluate(() => window.__film(true));
		// A part the end of the night cut short is judged all the same; `least` frames say the film ran.
		const judge = async (label, least = 300) => {
			const frames = await s.page.evaluate(() => window.__film(false));
			const file = path.join(s.dir, `frames-${label}.json`);
			fs.writeFileSync(file, JSON.stringify(frames));
			const r = spawnSync("python3", [path.join(__dirname, "check_flashes.py"), file], { encoding: "utf8" });
			const said = (r.stdout + r.stderr).trim();
			s.check(r.status === 0 && frames.length > least, `${label}: nothing flashes more than three times a second`, said);
			s.info(`${label}: ${said}`);
			fs.unlinkSync(file);
			return frames.length;
		};
		await film(); await sleep(16000); await judge("title");
		await s.start();
		let filmed = 0;
		for (let part = 1; part <= 4 && (await s.state()).screen === "play"; part++) {
			await film();
			for (const end = Date.now() + 18000; Date.now() < end && (await s.state()).screen === "play";) { await s.press("Space", 70); await sleep(50); }
			filmed += await judge(`mashing, part ${part}`, 30);
		}
		const st = await s.until((x) => x.screen !== "play", 30, "the night ends");
		s.check(filmed > 600 && st.caught_total >= 1, "the mashed night was filmed, catches and all", { frames: filmed, cause: st.cause, caught: st.caught_total, score: st.score });
		await film();
		await sleep(2500);
		if ((await s.state()).screen === "result") await s.press("Space");
		await sleep(1200);
		if ((await s.state()).screen === "name") { for (let i = 0; i < 6; i++) { await s.press("ArrowUp", 60); await sleep(80); } await saveName(s); }
		await sleep(7500);
		await judge("report, name and board");
		await s.close();
	},

	// The moments a player has to read, as three kinds of colour-blindness see them: pictures to
	// look at (the warning must not rest on red against green alone).
	async colour_blind(open) {
		if (BROWSER !== "chromium") return;
		const s = await open({ files: { ...SHORT, "scores.json": scoresJson(TEN.slice(0, 4).map(([n, v], i) => [n, v - 900, 60 + i, PILOTS[i]])) } });
		// Machado, Oliveira and Fernandes (2009), severity 1.0; feColorMatrix works in linear RGB.
		const KINDS = { protan: [0.152286, 1.052583, -0.204868, 0.114503, 0.786281, 0.099216, -0.003882, -0.048116, 1.051998],
			deutan: [0.367322, 0.860646, -0.227968, 0.280085, 0.672501, 0.047413, -0.011820, 0.042940, 0.968881],
			tritan: [1.255528, -0.076749, -0.178779, -0.078411, 0.930809, 0.147602, 0.004733, 0.691367, 0.303900] };
		await s.page.evaluate((kinds) => {
			const rows = (m) => `${m[0]} ${m[1]} ${m[2]} 0 0 ${m[3]} ${m[4]} ${m[5]} 0 0 ${m[6]} ${m[7]} ${m[8]} 0 0 0 0 0 1 0`;
			document.body.insertAdjacentHTML("beforeend", `<svg width="0" height="0" style="position:absolute">${Object.entries(kinds).map(([k, m]) =>
				`<filter id="cb-${k}" color-interpolation-filters="linearRGB"><feColorMatrix type="matrix" values="${rows(m)}"/></filter>`).join("")}</svg>`);
		}, KINDS);
		const views = async (label) => {
			await s.speed(0.02); // the moment stands still for the four pictures
			await s.shot(label + "-as-is");
			for (const k of Object.keys(KINDS)) {
				await s.page.evaluate((id) => { document.getElementById("canvas").style.filter = `url(#cb-${id})`; }, k);
				await sleep(120);
				await s.shot(`${label}-${k}`);
			}
			await s.page.evaluate(() => { document.getElementById("canvas").style.filter = ""; });
			await s.speed(1);
		};
		await sleep(600); await views("title");
		await s.start(); await s.down("Space");
		await s.until((x) => x.beam && x.items.some((i) => i.p > 0.3), 6, "cargo rising in the beam");
		await views("beam");
		await s.up("Space");
		await s.speed(4);
		await s.until((x) => x.farmer === "lamp", 30, "a lamp lights"); await s.speed(1); await sleep(150); await views("lamp");
		await s.speed(2);
		await s.until((x) => x.farmer === "shadow", 30, "a shadow at the window"); await s.speed(1); await sleep(150); await views("shadow");
		await s.down("Space");
		await s.until((x) => x.caught >= 1, 30, "a catch"); await sleep(350); await views("caught");
		// The clock runs fast only while the night lasts: a report that passes at six times the
		// speed can be over between two looks at a busy machine.
		// Let go and hold again: a button nobody touches ends the night as abandoned, with no report.
		await s.up("Space"); await sleep(250); await s.down("Space");
		await s.speed(4);
		await s.until((x) => x.screen !== "play" || x.elapsed > x.cap - 4, 70, "the night nears its end"); await s.speed(1);
		await s.until((x) => x.screen === "result", 12, "the night ends"); await s.up("Space");
		await sleep(1500); await views("report");
		await s.close();
	},
});

module.exports = { SCENARIOS, LONG: [], quickNight, next, toName, saveName, DAY, SHORT, TEN, FAST, PILOTS };
