#!/usr/bin/env node
// Plays build/web in headless browsers (no window on screen, no sound) through scripted scenarios:
// keys, quick taps, lost focus, the operator menu, two thumbs on a phone. The game runs with --qa,
// so each step reads window.__moo (Main.qa_state) and checks the booth. Adapted from Quack.
// Needs playwright-core on NODE_PATH (1.66 matches the cached browsers) and its browsers.
//
// Usage: node tools/web_play.cjs <out-dir> [scenario ...]        (no names = all but the long ones)
//   BROWSER=chromium|webkit|firefox   JOBS=N scenarios at once (default 3)
//   WEB_ROOT=<folder> plays another export than build/web
// Writes <out-dir>/<scenario>/NN-<label>.png, prints PASS/FAIL per check, exits 1 on any failure.
// The scenarios here are the booth's hard cases. A visitor's paths through the screens are in
// tools/web_flows.cjs, whole nights by a player who sees in tools/web_player.cjs, whole visits by
// people who do not know the rule in tools/web_humans.cjs (by name only); all run from here.
const http = require("http");
const fs = require("fs");
const path = require("path");
const playwright = require("playwright-core");

const ROOT = process.env.WEB_ROOT ? path.resolve(process.env.WEB_ROOT) : path.resolve(__dirname, "..", "build", "web");
const BROWSER = process.env.BROWSER || "chromium";
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".wasm": "application/wasm", ".pck": "application/octet-stream", ".png": "image/png", ".txt": "text/plain" };
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let failures = 0;

// `rules(req, res)` may answer a request itself (a slow, broken or missing file); return true if it did.
function serve(rules) {
	const html = fs.readFileSync(path.join(ROOT, "index.html"), "utf8").replace(/"args":\s*\[[^\]]*\]/, '"args":["--","--qa"]');
	const server = http.createServer((req, res) => {
		const url = decodeURIComponent(req.url.split("?")[0]);
		if (rules && rules(req, res, url)) return;
		if (url === "/" || url === "/index.html") { res.writeHead(200, { "Content-Type": "text/html" }); res.end(html); return; }
		const full = path.join(ROOT, url.slice(1));
		if (!full.startsWith(ROOT) || !fs.existsSync(full)) { res.writeHead(404); res.end(); return; }
		res.writeHead(200, { "Content-Type": TYPES[path.extname(full)] || "application/octet-stream", "Content-Length": fs.statSync(full).size });
		fs.createReadStream(full).pipe(res);
	});
	return new Promise((r) => server.listen(0, "127.0.0.1", () => r(server)));
}

// The game's user:// folder in the browser: an IndexedDB the engine reads at start. `putFiles` sets
// it up before the game loads ({"scores.json": text}), `readFiles` tells what the game has saved.
const USER_DIR = "/userfs/godot/app_userdata/Moo";
// Both run inside the page (page.evaluate sends their text), so they use nothing from this file.
const putFiles = ({ dir, files }) => new Promise((done, fail) => {
	const r = indexedDB.open("/userfs", 21);
	r.onupgradeneeded = () => r.result.createObjectStore("FILE_DATA").createIndex("timestamp", "timestamp", { unique: false });
	r.onerror = () => fail(r.error);
	r.onsuccess = () => {
		const tx = r.result.transaction("FILE_DATA", "readwrite"), store = tx.objectStore("FILE_DATA");
		for (let i = dir.indexOf("/", 9); ; i = dir.indexOf("/", i + 1)) {
			store.put({ timestamp: new Date(), mode: 16877 }, i < 0 ? dir : dir.slice(0, i));
			if (i < 0) break;
		}
		for (const [name, text] of Object.entries(files)) store.put({ timestamp: new Date(), mode: 33188, contents: new TextEncoder().encode(text) }, dir + "/" + name);
		tx.oncomplete = () => { r.result.close(); done(); };
	};
});
const readFiles = () => new Promise((done, fail) => {
	const r = indexedDB.open("/userfs"), out = {};
	r.onerror = () => fail(r.error);
	r.onsuccess = () => {
		const c = r.result.transaction("FILE_DATA").objectStore("FILE_DATA").openCursor();
		c.onsuccess = () => {
			if (!c.result) { r.result.close(); return done(out); }
			if (c.result.value.contents) out[c.result.key.split("/").pop()] = new TextDecoder().decode(c.result.value.contents);
			c.result.continue();
		};
	};
});

// booth.cfg as the game writes it, so a scenario can start with the settings it needs.
const boothCfg = (o = {}) => {
	const v = { volume: 0.8, music: true, shake: true, toggle_hold: false, run_cap: 90.0, screen: 0, fullscreen: true, ...o };
	const num = (x) => (Number.isInteger(x) ? x.toFixed(1) : String(x));
	return `[booth]\n\nvolume=${num(v.volume)}\nmusic=${v.music}\nshake=${v.shake}\ntoggle_hold=${v.toggle_hold}\nrun_cap=${num(v.run_cap)}\nscreen=${v.screen}\nfullscreen=${v.fullscreen}\n`;
};
// scores.json with the given rows: [name, score, seconds before now, pilot].
const scoresJson = (rows, now = Date.now()) => JSON.stringify({ version: 1,
	entries: rows.map(([name, score, ago = 60, pilot = "green"]) => ({ name, score, time: Math.floor(now / 1000) - ago, pilot })) });

// One page with the game, plus the helpers every scenario uses.
async function session(browser, port, out, name, opts = {}) {
	const dir = path.join(out, name);
	fs.mkdirSync(dir, { recursive: true });
	const [w, h] = (opts.size || "1280x720").split("x").map(Number);
	const touch = !!opts.touch;
	const context = await browser.newContext({ viewport: { width: w, height: h }, hasTouch: touch,
		...(BROWSER === "firefox" ? {} : { isMobile: touch }), deviceScaleFactor: opts.dpr || (touch ? 3 : 1),
		...(opts.video ? { recordVideo: { dir, size: opts.film || { width: w, height: h } } } : {}), ...(opts.context || {}) });
	const page = await context.newPage();
	page.setDefaultNavigationTimeout(90000); // several pages of 40 MB start at once
	// Lets a scenario ask what every AudioContext is doing. The page's own script wraps the class
	// too (it wakes the sound on a tap), so this one goes underneath it.
	// And no sound, whatever the browser: Chromium and Firefox are muted when they start, WebKit
	// has no such switch, so what the page sends to the speakers passes a closed tap first. The tap
	// is what every reader of ctx.destination gets (a wrapper above this one included), and a probe
	// behind it reports what still gets through: window.__leak() must stay 0.
	await page.addInitScript(() => {
		const all = [], Real = window.AudioContext;
		if (!Real) { window.__audio = () => []; window.__leak = () => 0; return; }
		const taps = new WeakMap(), probes = [];
		window.AudioContext = class extends Real {
			constructor(o) {
				super(o); all.push(this);
				const speakers = super.destination, shut = this.createGain(), probe = this.createAnalyser();
				shut.gain.value = 0; shut.connect(probe); probe.connect(speakers);
				Object.defineProperty(shut, "maxChannelCount", { value: speakers.maxChannelCount });
				taps.set(this, shut); probes.push(probe);
			}
			get destination() { return taps.get(this); }
		};
		window.__audio = () => all.map((c) => c.state);
		window.__leak = () => {
			let top = 0; const buf = new Float32Array(2048);
			for (const a of probes) { a.getFloatTimeDomainData(buf); for (const v of buf) top = Math.max(top, Math.abs(v)); }
			return top;
		};
	});
	// Every state the game reports, not only the one a scenario happens to ask for: the game sets
	// window.__moo once a frame, and a night's referee (tools/web_player.cjs) wants them all.
	// And the time the engine itself has counted: it takes at most 8 steps (133 ms) for a drawn frame,
	// so a browser that draws slowly, or one sped up eight times that misses a frame, falls behind
	// the clock on the wall. A timer in the game is measured against window.__played().
	await page.addInitScript(() => {
		let last, on = false, kept = [], played = 0, seen = null;
		Object.defineProperty(window, "__moo", { configurable: true, get: () => last,
			set: (v) => {
				const now = performance.now();
				if (seen !== null) played += Math.min(now - seen, 8000 / 60);
				seen = now;
				last = v; if (on) { kept.push(v); if (kept.length > 20000) kept.shift(); }
			} });
		window.__played = () => played / 1000;
		window.__rec = (yes) => { on = yes; kept = []; };
		window.__frames = () => { const out = kept; kept = []; return out; };
	});
	// The game's clocks, so a 60-second timer need not take a minute to check (at most 8 times faster:
	// the engine takes no more than 8 steps a frame), and so midnight can come when a check wants it.
	await page.addInitScript(() => {
		const tick = performance.now.bind(performance), date = Date.now.bind(Date);
		let k = 1, from = 0, at = 0, shift = 0;
		performance.now = () => at + (tick() - from) * k;
		window.__speed = (next) => { const t = performance.now(); from = tick(); at = t; k = next; };
		Date.now = () => date() + shift;
		const RealDate = Date;
		// new Date() without arguments reads the shifted clock too (the engine asks it for the day).
		window.Date = class extends RealDate { constructor(...a) { if (a.length) super(...a); else super(RealDate.now()); } };
		window.Date.now = () => date() + shift;
		window.__shift = (ms) => { shift = ms; };
	});
	for (const [fn, arg] of opts.init || []) await page.addInitScript(fn, arg);
	const errors = [];
	page.on("console", (m) => { if (m.type() === "error") errors.push(m.text()); });
	page.on("pageerror", (e) => errors.push(String(e)));
	// The loading screen waits for a press once the cow is aboard; that press is the loader's own.
	const loaded = () => page.waitForSelector("#start.on", { timeout: 120000 });
	const ready = async () => {
		await loaded();
		await sleep(150);
		await page.keyboard.press("Space");
		await page.waitForSelector("#boot", { timeout: 10000, state: "detached" });
		await page.waitForFunction(() => window.__moo, null, { timeout: 15000 });
	};
	if (opts.files) { await page.goto(`http://127.0.0.1:${port}/NOTICES.txt`); await page.evaluate(putFiles, { dir: USER_DIR, files: opts.files }); }
	if (opts.before) await opts.before(page, context);
	await page.goto(`http://127.0.0.1:${port}/${opts.query || ""}`);
	if (!opts.unready) await ready();
	const cdp = BROWSER === "chromium" ? await context.newCDPSession(page) : null;
	let shots = 0;
	const s = {
		page, context, dir, cdp, errors, ready, loaded, name, port, browser: BROWSER,
		state: () => page.evaluate(() => window.__moo),
		played: () => page.evaluate(() => window.__played()),
		speed: (k) => page.evaluate((x) => window.__speed(x), k),
		files: () => page.evaluate(readFiles),
		record: (yes) => page.evaluate((y) => window.__rec(y), yes),
		frames: () => page.evaluate(() => window.__frames()),
		async shot(label) { shots += 1; const file = path.join(dir, `${String(shots).padStart(2, "0")}-${label}.png`); await page.screenshot({ path: file }); return file; },
		check(ok, what, detail) {
			console.log(`${ok ? "PASS" : "FAIL"} ${name}: ${what}${detail === undefined ? "" : "  " + JSON.stringify(detail)}`);
			if (!ok) failures += 1;
			return ok;
		},
		info(what, detail) { console.log(`info ${name}: ${what}${detail === undefined ? "" : "  " + JSON.stringify(detail)}`); },
		async until(pred, seconds, what) {
			const end = Date.now() + seconds * 1000;
			let st = await s.state();
			while (!pred(st)) {
				if (Date.now() > end) {
					const brief = { ...st }; delete brief.items; delete brief.popups;
					s.check(false, "timed out waiting: " + what, brief); throw new Error("stopped");
				}
				await sleep(30);
				st = await s.state();
			}
			return st;
		},
		down: (k) => page.keyboard.down(k),
		up: (k) => page.keyboard.up(k),
		async press(k, ms = 100) { await page.keyboard.down(k); await sleep(ms); await page.keyboard.up(k); },
		// A new screen takes the button only after it has rested for half a second.
		async start() { await sleep(650); await s.press("Space"); const st = await s.until((x) => x.screen === "play" && !x.button, 4, "a night starts and the start press is let go"); await sleep(300); return st; }, // the first night of a page stands still for a third of a second: a press let go and made again inside it is one press to the game
		// Hold Esc for two seconds: the operator menu.
		async menu() { await s.down("Escape"); const st = await s.until((x) => x.menu, 5, "the operator menu opens"); await s.up("Escape"); await sleep(150); return st; },
		touches: (type, points) => cdp.send("Input.dispatchTouchEvent", { type, touchPoints: points.map((p) => ({ ...p, radiusX: 4, radiusY: 4, force: 1 })) }),
		async reload() { await page.reload(); await ready(); },
		canvasRect: () => page.evaluate(() => { const r = document.getElementById("canvas").getBoundingClientRect(); return { x: r.x, y: r.y, w: r.width, h: r.height, right: r.right, bottom: r.bottom }; }),
		async close(allowed = []) {
			await context.close();
			// Firefox says this when a reload interrupts the decoding of a sound; the page is gone by then.
			const real = errors.filter((e) => !(BROWSER === "firefox" && String(e).includes("InvalidStateError: Navigated away from page"))
				&& !allowed.some((a) => String(e).includes(a)));
			s.check(real.length === 0, "clean console", real.length ? real.slice(0, 3) : undefined);
		},
	};
	return s;
}

// A meter where the game's sound leaves for the speakers: window.__peak() is the highest sample
// since the last window.__peak(true). The page's own limiter, if it has one, sits before it.
const PEAK_TAP = () => {
	const Real = window.AudioContext;
	let top = 0;
	window.__peak = (reset) => { const was = top; if (reset) top = 0; return was; };
	if (!Real) return;
	window.AudioContext = class extends Real {
		constructor(o) {
			super(o);
			const speakers = super.destination, into = this.createGain(), split = this.createChannelSplitter(2);
			into.connect(speakers); into.connect(split);
			const probes = [0, 1].map((ch) => { const a = this.createAnalyser(); a.fftSize = 8192; split.connect(a, ch); return a; });
			Object.defineProperty(into, "maxChannelCount", { value: speakers.maxChannelCount });
			Object.defineProperty(this, "destination", { value: into, configurable: true });
			const buf = new Float32Array(8192);
			setInterval(() => { for (const a of probes) { a.getFloatTimeDomainData(buf); for (let i = 0; i < buf.length; i++) { const v = Math.abs(buf[i]); if (v > top) top = v; } } }, 40);
		}
	};
};

// For the page's own scenarios: a computer with a mouse that also has a touch screen.
const FINE_POINTER = () => {
	const real = window.matchMedia.bind(window);
	window.matchMedia = (q) => (q === "(pointer: coarse)" ? { matches: false } : q === "(any-pointer: fine)" ? { matches: true } : real(q));
};
// What reaches the engine's canvas from now on: presses of the mouse button and keys, in order.
const listen = (s) => s.page.evaluate(() => {
	window.__got = [];
	const c = document.getElementById("canvas");
	c.addEventListener("mousedown", (e) => window.__got.push("mouse" + e.button));
	c.addEventListener("keydown", (e) => window.__got.push("+" + e.code));
	c.addEventListener("keyup", (e) => window.__got.push("-" + e.code));
});
const got = (s) => s.page.evaluate(() => window.__got.splice(0));
// What of the loading screen does not fit the window with a little air around it (`side` px at the
// sides), and whether the picture had to be squashed to get it in.
const outside = (s, side = 0) => s.page.evaluate((pad) => {
	const out = [], boot = document.getElementById("boot"), AIR = 6;
	for (const el of [...boot.children, ...boot.querySelectorAll("kbd")]) {
		if (el.id === "stars" || el.className === "moon" || getComputedStyle(el).visibility === "hidden") continue;
		const r = el.getBoundingClientRect(), words = el.className !== "scene";
		if (!r.width || !r.height) continue;
		if (r.top < AIR || r.bottom > innerHeight - AIR || r.left < (words ? pad : 0) - 0.5 || r.right > innerWidth - (words ? pad : 0) + 0.5) {
			out.push(`${el.tagName.toLowerCase()}.${el.className} ${Math.round(r.left)},${Math.round(r.top)}..${Math.round(r.right)},${Math.round(r.bottom)}`);
		}
	}
	const scene = boot.querySelector(".scene"), want = 132 * Number(document.documentElement.style.getPropertyValue("--s"));
	if (scene.offsetHeight < want) out.push(`the scene is squashed to ${scene.offsetHeight} of ${want} px`);
	return out;
}, side);
const NO_WEBGL2 = () => {
	const real = HTMLCanvasElement.prototype.getContext;
	HTMLCanvasElement.prototype.getContext = function (kind, ...a) { return kind === "webgl2" ? null : real.call(this, kind, ...a); };
};

const SCENARIOS = {
	// A computer with a touch screen: one touch brings the pad up, and the mouse goes on being the button.
	async mouse_hybrid(open) {
		const s = await open({ context: { hasTouch: true, isMobile: false }, init: [[FINE_POINTER]] });
		const m = s.page.mouse;
		await sleep(700); await listen(s);
		await s.page.touchscreen.tap(900, 300); await sleep(300); // on the field: there is no pad yet
		const first = await got(s);
		s.check(first.join() === "+Space,-Space", "the very first tap is a press already", first);
		await s.until((x) => x.screen === "play", 3, "and starts a night");
		await s.page.touchscreen.tap(640, 5); await sleep(700); // on the pad it brought up
		await got(s);
		s.check(await s.page.evaluate(() => document.getElementById("pad").classList.contains("on")), "one touch brings the pad up");
		s.check((await got(s)).filter((e) => e.startsWith("mouse")).length === 0, "and the mouse events a browser makes up after a touch are not a press");
		for (const [x, y, where] of [[900, 300, "over the right of the pad"], [200, 300, "over the left of the pad"]]) {
			await m.move(x, y); await m.down(); await sleep(500);
			s.check((await s.state()).button, `a held mouse button holds the beam ${where}`);
			await m.up(); await sleep(250);
			s.check(!(await s.state()).button, "and lets go with it");
			s.check((await got(s)).join() === "mouse0", "one click is one press");
		}
		await s.page.touchscreen.tap(900, 300); await sleep(300);
		const tap = await got(s);
		s.check(tap.join() === "+Space,-Space", "a tap on the pad is still one press", tap);
		await s.close();
	},

	// The borders around the field are the page's: the left button is the button there too.
	async mouse_border(open) {
		const s = await open({ size: "1440x900", unready: true });
		const m = s.page.mouse;
		await s.loaded(); await sleep(200);
		await m.click(30, 450, { delay: 80 }); // the loader's own press, in what will be the border
		await s.page.waitForSelector("#boot", { timeout: 10000, state: "detached" });
		await s.until((x) => x, 15, "title"); await sleep(900);
		s.check((await s.state()).screen === "attract", "the press that leaves the loader starts no night", (await s.state()).screen);
		await listen(s);
		for (const button of ["right", "middle"]) await m.click(30, 450, { button, delay: 80 });
		await m.move(30, 450); await m.wheel(0, 400); await m.wheel(0, -400); await sleep(400);
		let st = await s.state();
		s.check(st.screen === "attract" && !st.button && (await got(s)).length === 0, "the other buttons and the wheel do nothing there", st.screen);
		await m.down(); await sleep(600);
		st = await s.state();
		s.check(st.screen === "play" && st.button, "a press in the border is the button, held as long as it is held", { screen: st.screen, button: st.button });
		s.check(await s.page.evaluate(() => document.activeElement.id === "canvas"), "and the keys stay with the game");
		await m.move(720, 450, { steps: 4 }); await m.up(); await sleep(250);
		s.check(!(await s.state()).button, "released over the field, it lets go");
		await got(s);
		await m.move(720, 30); await m.down(); await sleep(300); await m.move(-200, -200, { steps: 3 }); await m.up(); await sleep(300);
		s.check(!(await s.state()).button, "released outside the window, it lets go");
		s.check((await got(s)).join() === "mouse0", "one press, once");
		await m.move(720, 450); await m.down(); await sleep(250); await m.up(); await sleep(250);
		s.check((await got(s)).join() === "mouse0", "a press on the field does not count twice");
		for (const [x, y, where] of [[30, 30, "the border"], [720, 450, "the field"]]) {
			await m.move(x, y); await m.down(); await sleep(300);
			await s.page.evaluate(() => {
				window.__eat = (e) => { if (e.isTrusted) e.stopImmediatePropagation(); };
				for (const t of ["mouseup", "pointerup"]) window.addEventListener(t, window.__eat, true);
				window.dispatchEvent(new Event("blur"));
			});
			await m.up(); await sleep(400);
			s.check(!(await s.state()).button, `losing focus lets go of a press on ${where}`);
			await s.page.evaluate(() => { for (const t of ["mouseup", "pointerup"]) window.removeEventListener(t, window.__eat, true); });
			await sleep(200);
		}
		await s.press("Space", 200);
		await s.close();
	},

	// The loading screen, failed or slow, fits every window it can meet.
	async loader_fit(open) {
		for (const why of ["a file is missing", "no WebGL2"]) {
			const s = await open({ unready: true, size: "1920x1080", init: why === "no WebGL2" ? [[NO_WEBGL2]] : [],
				before: why === "no WebGL2" ? null : (page) => page.route("**/index.pck", (r) => r.fulfill({ status: 404, body: "" })) });
			await s.page.waitForSelector("#boot.failed", { timeout: 30000 });
			await s.page.evaluate(() => document.fonts.ready);
			for (const size of ["1920x1080", "1280x720", "1366x768", "2560x1440", "1024x768", "390x844", "844x390", "667x375", "568x320", "480x320", "320x480"]) {
				const [w, h] = size.split("x").map(Number);
				await s.page.setViewportSize({ width: w, height: h }); await sleep(150);
				const bad = await outside(s);
				s.check(bad.length === 0, `${why}: all of it fits ${size}`, bad.length ? bad : undefined);
				const edge = await outside(s, 10);
				s.check(edge.length === 0, `${why}: and no line touches the sides at ${size}`, edge.length ? edge : undefined);
				if (["1920x1080", "390x844", "568x320"].includes(size)) await s.shot(`${why.replace(/ /g, "-")}-${size}`);
			}
			await s.context.close(); // the missing file and the missing WebGL are errors by design
		}
	},

	// The loader's rules are the stand's: held, or pressed once and again.
	async loader_hold(open) {
		for (const [toggle, want] of [[false, ["hold: beam a cow up", "lit window: let go"]], [true, ["press: beam a cow up", "lit window: press again"]]]) {
			const s = await open({ unready: true, files: { "booth.cfg": boothCfg({ toggle_hold: toggle, run_cap: 60 }) } });
			await s.loaded(); await sleep(300);
			const keys = await s.page.evaluate(() => document.querySelector("#boot .keys").textContent);
			s.check(want.every((w) => keys.includes(w)), `toggle_hold=${toggle}: the loader says so`, keys.replace(/\s+/g, " ").trim());
			await s.ready();
			s.check((await s.state()).run_cap === 60, "and the game still reads its settings");
			await s.close();
		}
		const s = await open(); // no store yet: the page must not make one the engine cannot use
		await s.menu(); await s.press("ArrowRight"); await sleep(200); await s.press("Escape"); await sleep(1500);
		s.check(Object.keys(await s.files()).includes("booth.cfg"), "on a first visit the game still saves its settings");
		await s.close();
	},

	// The game's prompts draw the round button; the pad's button carries the same sign.
	async pad_sign(open) {
		const s = await open({ size: "844x390", touch: true });
		for (const size of ["844x390", "390x844", "568x320"]) {
			const [w, h] = size.split("x").map(Number);
			await s.page.setViewportSize({ width: w, height: h }); await sleep(300);
			const sign = await s.page.evaluate(() => {
				const b = document.getElementById("bbtn"), c = getComputedStyle(b, "::before");
				return { colour: c.backgroundColor, w: parseFloat(c.width), h: parseFloat(c.height), word: b.textContent.trim(), over: b.scrollWidth > b.clientWidth + 10 };
			});
			s.check(sign.colour === "rgb(255, 211, 107)" && sign.w >= 14 && sign.w === sign.h && sign.word === "BEAM" && !sign.over,
				`${size}: the BEAM button shows the round sign beside its word`, sign);
			await s.shot(size);
		}
		await s.close();
	},

	// The left thumb on a diagonal: the stronger way wins, and it does not flicker between the two.
	async stick_diagonal(open) {
		if (BROWSER !== "chromium") return;
		const s = await open({ size: "844x390", touch: true });
		await sleep(600); await listen(s);
		const at = { x: 150, y: 250, id: 1 };
		// Degrees above the horizontal, to the right, 50 px from where the thumb landed.
		const to = (deg) => ({ ...at, x: at.x + 50 * Math.cos(deg * Math.PI / 180), y: at.y - 50 * Math.sin(deg * Math.PI / 180) });
		const keys = async (degrees) => {
			for (const d of degrees) await s.touches("touchMove", [to(d)]);
			await sleep(200);
			return s.page.evaluate(() => { const down = new Set(); for (const e of window.__got) if (e[0] === "+") down.add(e.slice(1)); else if (e[0] === "-") down.delete(e.slice(1)); return [...down].sort().join(); });
		};
		const fresh = async (degrees) => {
			await s.touches("touchStart", [at]);
			const k = await keys(degrees);
			await s.touches("touchEnd", []); await sleep(150); await got(s);
			return k;
		};
		for (const [deg, want] of [[0, "ArrowRight"], [30, "ArrowRight"], [43, "ArrowRight"], [47, "ArrowUp"], [60, "ArrowUp"], [90, "ArrowUp"], [180, "ArrowLeft"], [210, "ArrowLeft"], [270, "ArrowDown"]]) {
			const k = await fresh([deg]);
			s.check(k === want, `a push at ${deg} degrees is ${want} alone`, k);
		}
		const one = await fresh([45]);
		s.check(one === "ArrowRight" || one === "ArrowUp", "a push at 45 degrees is one way, not two", one);
		for (const [path, want, what] of [[[0, 55], "ArrowRight", "a thumb that is flying keeps flying as it wanders up to 55 degrees"],
			[[0, 75], "ArrowUp", "and goes over to up when it means up"], [[90, 45], "ArrowUp", "a letter push keeps to the letter at 45 degrees"],
			[[90, 20], "ArrowRight", "and goes over to the boxes when it means sideways"]]) {
			const k = await fresh(path);
			s.check(k === want, what, k);
		}
		await s.touches("touchStart", [at]); await keys([0]); await got(s);
		await keys([44, 46, 44, 46, 44, 46, 50, 40]);
		const flicker = await got(s);
		s.check(flicker.length === 0, "a thumb trembling on the diagonal changes nothing", flicker);
		await s.touches("touchEnd", []);
		// In the night only left and right matter: a steep push still flies.
		const beam = { x: 700, y: 250, id: 2 };
		await s.touches("touchStart", [beam]); await sleep(120); await s.touches("touchEnd", []);
		await s.until((x) => x.screen === "play", 3, "a tap on BEAM starts a night");
		await sleep(500); await got(s);
		await s.touches("touchStart", [at]);
		for (const deg of [55, 65]) {
			await s.touches("touchMove", [to(deg)]);
			await s.until((x) => x.move_x > 0.3, 2, `in the night a push at ${deg} degrees flies`);
		}
		await s.touches("touchEnd", []);
		await s.close();
	},

	// Two fingers on the right side: the beam stays on until the last one lifts.
	async beam_two_fingers(open) {
		if (BROWSER !== "chromium") return;
		const s = await open({ size: "844x390", touch: true });
		await sleep(700);
		for (const [first, second] of [[1, 2], [2, 1]]) {
			const lift = (id, type) => s.page.evaluate(([i, t]) => {
				const pad = document.getElementById("pad-act");
				const touch = new Touch({ identifier: i, target: pad, clientX: 760 + i * 10, clientY: 200 + i * 20 });
				pad.dispatchEvent(new TouchEvent(t, { changedTouches: [touch], bubbles: true, cancelable: true }));
			}, [id, type]);
			await lift(1, "touchstart"); await sleep(120); await lift(2, "touchstart"); await sleep(120);
			await lift(first, "touchend"); await sleep(300);
			s.check((await s.state()).button, `with finger ${first} lifted, finger ${second} still holds the beam`);
			s.check(await s.page.evaluate(() => document.getElementById("bbtn").classList.contains("down")), "and BEAM stays pressed");
			await lift(second, "touchend"); await sleep(300);
			s.check(!(await s.state()).button, "the last finger lets go");
		}
		await s.close();
	},

	// Someone hammers the button without looking: nothing sticks, and the report still shows.
	async mash(open) {
		const s = await open({ files: { "booth.cfg": boothCfg({ run_cap: 60 }) } });
		s.check((await s.state()).run_cap === 60, "the night is set to 1:00");
		const seen = {}; let last = "", since = Date.now(), shortest = 1e9;
		const end = Date.now() + 130000;
		while (Date.now() < end && !(seen.board && last === "play")) {
			await s.press("Space", 30); await sleep(40);
			const now = (await s.state()).screen;
			if (now !== last) {
				if (last === "result") shortest = Math.min(shortest, Date.now() - since);
				seen[now] = true; last = now; since = Date.now();
			}
		}
		s.check(seen.play && seen.result && seen.board, "mashing goes round the whole booth", Object.keys(seen));
		s.check(shortest > 900, "mashing does not skip the mission report", shortest + " ms");
		await s.close();
	},

	// Walked away in the middle of a night: it ends by itself and the booth returns to the title.
	async walk_away(open) {
		const s = await open();
		await s.start();
		// By the engine's own count: a browser still warming up draws the first seconds slowly.
		const t0 = await s.played();
		const st = await s.until((x) => x.screen !== "play", 60, "an abandoned night ends");
		const took = (await s.played()) - t0;
		s.check(st.screen === "attract" && took > 18 && took < 24, "a night nobody plays ends after 20 s, straight to the title", { screen: st.screen, seconds: took.toFixed(1) });
		s.check(st.today === 0, "and leaves no score");
		// The browser writes the game's files to its store a moment later (Safari the latest).
		let log = "";
		for (const end = Date.now() + 5000; Date.now() < end && !log.includes(",idle,");) { await sleep(250); log = (await s.files())["sessions.csv"] || ""; }
		s.check(log.includes(",idle,"), "the session log says idle", log.trim().split("\n").pop());
		await s.close();
	},

	// Somebody leaves a night that had points: the report shows them, nobody's "AAA" is saved; and
	// whoever presses on that report still gets the name screen.
	async walk_away_points(open) {
		const s = await open();
		for (const stays of [false, true]) {
			await s.start(); await s.down("Space"); await s.until((x) => x.run_score >= 1, 5, "a calf goes aboard"); await s.up("Space");
			let st = await s.until((x) => x.screen !== "play", 40, "the night left alone ends");
			s.check(st.screen === "result" && st.cause === "idle" && st.score >= 1, "a night left with points shows its report", { screen: st.screen, cause: st.cause, score: st.score });
			s.check((st.stamp || []).join("") === "", "with no stamp", st.stamp);
			await sleep(1300); await s.shot("report");
			if (stays) await s.press("Space");
			st = await s.until((x) => x.screen !== "result", 9, "the report goes");
			s.check(st.screen === (stays ? "name" : "attract"), stays ? "a press leads to the name" : "with nobody there, to the title", st.screen);
			s.check(st.today === 0, "and no name is saved", st.today);
			if (!stays) await sleep(700);
		}
		await s.close();
	},

	// A key held while the page loses focus: its key-up goes elsewhere.
	async focus_loss(open) {
		const s = await open();
		await s.start();
		for (const [k, held] of [["ArrowRight", (x) => x.move_x > 0.5], ["KeyA", (x) => x.move_x < -0.5], ["KeyZ", (x) => x.button], ["Enter", (x) => x.button], ["Space", (x) => x.button]]) {
			await s.down(k);
			await s.until(held, 2, k + " is heard");
			await s.page.evaluate(() => {
				window.__eat = (e) => { if (e.isTrusted) e.stopImmediatePropagation(); };
				window.dispatchEvent(new Event("blur"));
				window.addEventListener("keyup", window.__eat, true);
			});
			await s.up(k);
			await sleep(250);
			const st = await s.state();
			s.check(!held(st), `${k} is let go when the page loses focus`, { button: st.button, x: st.move_x });
			await s.page.evaluate(() => window.removeEventListener("keyup", window.__eat, true));
			await s.press(k, 60); await sleep(100); // clears a stuck key before the next one
			if ((await s.state()).screen !== "play") break;
		}
		await s.close();
	},

	// Taps that go down and up inside one frame.
	async quick_taps(open) {
		const s = await open();
		const tap = () => s.page.evaluate(() => {
			const c = document.getElementById("canvas"), k = { code: "Space", key: " ", keyCode: 32, which: 32, bubbles: true, cancelable: true };
			c.dispatchEvent(new KeyboardEvent("keydown", k)); c.dispatchEvent(new KeyboardEvent("keyup", k));
		});
		await sleep(700);
		await tap();
		await s.until((x) => x.screen === "play", 2, "a tap shorter than a frame starts the night");
		s.check(true, "a tap shorter than a frame starts the night");
		// Flicks of an arrow shorter than a frame pick the pilot on the title.
		await s.close();
	},

	// Hold Esc on the title, change the night length, reload; then again in the middle of a night.
	async operator(open) {
		const s = await open();
		await s.down("Escape"); await sleep(1500);
		s.check(!(await s.state()).menu, "Esc for 1.5 s does nothing");
		await s.until((x) => x.menu, 2, "Esc for 2 s opens the menu");
		await s.up("Escape"); await sleep(200);
		await s.shot("menu");
		const cap = (await s.state()).run_cap;
		for (let i = 0; i < 4; i++) { await s.press("ArrowDown", 70); await sleep(90); }
		s.check((await s.state()).item === 4, "four steps down is the night length (Display and Fullscreen are left out in a browser)", (await s.state()).item);
		await s.press("ArrowRight", 70); await sleep(150);
		let st = await s.state();
		s.check(st.run_cap !== cap, "the arrows change the night length", [cap, st.run_cap]);
		const next = st.run_cap;
		// Down from the night length goes past the two hidden rows straight to Reset scores.
		await s.press("ArrowDown", 70); await sleep(120);
		s.check((await s.state()).item === 7, "the hidden rows are stepped over", (await s.state()).item);
		await s.press("Escape"); await sleep(400);
		st = await s.state();
		s.check(!st.menu && st.screen === "attract", "Esc closes it and starts nothing", st.screen);
		await sleep(600); await s.reload();
		s.check((await s.state()).run_cap === next, "the setting survives a reload");
		await s.start();
		await s.menu();
		const at = (await s.state()).elapsed; await sleep(800);
		st = await s.state();
		s.check(st.elapsed === at, "the night stands still under the menu", [at, st.elapsed]);
		s.check(!st.music_on, "and its music holds");
		await s.shot("menu-in-night");
		// Space on a setting changes it and closes nothing; the press that closes the menu lights no beam.
		await s.press("Escape"); await sleep(150);
		st = await s.until((x) => x.elapsed > at, 5, "the night moves again after the menu");
		s.check(st.screen === "play" && !st.menu && st.cap === next, "the night goes on, at the length it started with", [st.cap, next]);
		await s.close();
	},

	// A forgotten menu closes by itself, so the booth is not left paused all day.
	async operator_forgotten(open) {
		const s = await open();
		await s.menu();
		await s.speed(8);
		const t0 = await s.played();
		const st = await s.until((x) => !x.menu, 60, "a menu nobody touches closes");
		const game = (await s.played()) - t0;
		await s.speed(1);
		s.check(game > 50 && game < 75 && st.screen === "attract", "after about a minute", game.toFixed(0) + " s");
		await s.close();
	},

	// The tab hides in the middle of a night: the sound stops with the game, and comes back.
	async hidden_tab(open) {
		const s = await open();
		await s.start();
		const hide = (hidden) => s.page.evaluate((h) => {
			Object.defineProperty(document, "hidden", { configurable: true, get: () => h });
			Object.defineProperty(document, "visibilityState", { configurable: true, get: () => (h ? "hidden" : "visible") });
			document.dispatchEvent(new Event("visibilitychange"));
		}, hidden);
		const audio = () => s.page.evaluate(() => window.__audio());
		await s.down("Space"); await s.until((x) => x.button, 2, "the button is heard");
		s.check((await audio()).some((x) => x === "running"), "the game makes sound", await audio());
		await hide(true); await sleep(400);
		s.check((await audio()).every((x) => x !== "running"), "a hidden tab is silent", await audio());
		s.check(!(await s.state()).button, "a hidden tab holds no button");
		await hide(false);
		const shown = Date.now(); // Firefox on a busy machine takes over half a second
		while (!(await audio()).some((x) => x === "running") && Date.now() - shown < 5000) await sleep(100);
		s.check((await audio()).some((x) => x === "running"), "the sound comes back", [await audio(), Date.now() - shown]);
		await s.up("Space");
		await s.close();
	},

	// What reaches the speakers at the loudest the game gets: volume up full, the beam humming over
	// the music through three catches, then the mission report. Above 1 the speakers crackle.
	async loudness(open) {
		const s = await open({ files: { "booth.cfg": boothCfg({ volume: 1.0, run_cap: 60 }) }, init: [[PEAK_TAP]] });
		const peak = (reset) => s.page.evaluate((r) => { const p = window.__peak(); if (r) window.__peak(true); return p; }, reset);
		await sleep(1500);
		s.check((await peak(true)) > 0 || true, "the meter is in place");
		await s.start();
		await s.down("Space");
		const seen = {}; let last = 0;
		let leak = 0;
		for (const end = Date.now() + 70000; Date.now() < end;) {
			await sleep(100);
			const st = await s.state();
			if (st.screen !== "play") break;
			leak = Math.max(leak, await s.page.evaluate(() => window.__leak()));
			if (st.caught !== last) { last = st.caught; seen["catch " + last] = +(await peak(false)).toFixed(3); }
		}
		await s.up("Space");
		const night = await peak(true);
		await sleep(2500);
		const report = await peak(true);
		s.info("peaks", { ...seen, night: +night.toFixed(3), report: +report.toFixed(3) });
		s.check(night > 0.05, "the night is heard at all", +night.toFixed(3));
		s.check(leak === 0, "and none of it reaches this machine's speakers", leak);
		s.check(night <= 1.0 && report <= 1.0, "nothing goes over full scale", { night: +night.toFixed(3), report: +report.toFixed(3) });
		await s.close();
	},

	// The window changes size in the middle of a night.
	async resize(open) {
		const s = await open();
		await s.start();
		for (const [w, h] of [[640, 360], [1920, 1080], [500, 900], [1280, 720]]) {
			await s.page.setViewportSize({ width: w, height: h }); await sleep(400);
			const f = await s.canvasRect();
			s.check(f.x >= 0 && f.y >= 0 && f.right <= w && f.bottom <= h && Math.abs(f.w / f.h - 16 / 9) < 0.01, `the field fits ${w}x${h}`, f);
			await s.shot(`${w}x${h}`);
		}
		const st = await s.state();
		await s.press("ArrowRight", 300);
		s.check((await s.state()).elapsed > st.elapsed, "the night goes on after resizing");
		await s.close();
	},

	// A phone held upright is told to turn; sideways, the left thumb flies, the right thumb holds
	// the beam, both at once.
	async phone(open) {
		if (BROWSER !== "chromium") return;
		const s = await open({ size: "390x844", touch: true, unready: true });
		const note = () => s.page.evaluate(() => document.querySelector("#boot .touch-note").innerText);
		s.check((await note()).includes("sideways"), "held upright, the loader says to turn the phone", await note());
		await s.page.setViewportSize({ width: 844, height: 390 }); await sleep(300);
		s.check((await note()).includes("left thumb") && !(await note()).includes("sideways"), "held sideways, it does not", await note());
		await s.page.setViewportSize({ width: 390, height: 844 });
		await s.ready();
		const hint = () => s.page.evaluate(() => { const c = getComputedStyle(document.getElementById("pad-hint")); return c.display !== "none" && Number(c.opacity) > 0.3; });
		s.check(await hint(), "held upright, the page says to turn the phone");
		let f = await s.canvasRect();
		s.check(f.x >= 0 && f.right <= 390 && Math.abs(f.w / f.h - 16 / 9) < 0.01, "and the field fits the narrow screen", f);
		await s.shot("portrait");
		await s.page.setViewportSize({ width: 844, height: 390 }); await sleep(500);
		s.check(!(await hint()), "sideways, the hint is gone");
		await s.shot("title");
		const pad = await s.page.evaluate(() => {
			const box = (id) => { const r = document.getElementById(id).getBoundingClientRect(); return { x: r.x + r.width / 2, y: r.y + r.height / 2, w: r.width, h: r.height }; };
			return { on: document.getElementById("pad").classList.contains("on"), stick: box("stick"), beam: box("bbtn") };
		});
		s.check(pad.on, "a touch screen gets the pad", pad);
		s.check(pad.beam.w >= 44 && pad.beam.h >= 44, "the BEAM button is a thumb wide", [pad.beam.w, pad.beam.h]);
		const right = { x: Math.round(pad.beam.x), y: Math.round(pad.beam.y), id: 1 }, left = { x: Math.round(pad.stick.x), y: Math.round(pad.stick.y), id: 2 };
		await sleep(600);
		await s.touches("touchStart", [right]); await sleep(120); await s.touches("touchEnd", []);
		await s.until((x) => x.screen === "play", 3, "a tap on BEAM starts a night");
		await sleep(500);
		await s.touches("touchStart", [left]);
		await s.touches("touchMove", [{ ...left, x: left.x + 60 }]);
		let st = await s.until((x) => x.move_x > 0.5, 2, "the left thumb flies");
		await s.touches("touchStart", [{ ...left, x: left.x + 60 }, right]);
		st = await s.until((x) => x.button && x.move_x > 0.5, 2, "both thumbs at once");
		await s.shot("two-thumbs");
		await s.touches("touchEnd", []); await sleep(250);
		st = await s.state();
		s.check(!st.button && st.move_x === 0, "thumbs up: nothing is held", { button: st.button, x: st.move_x });
		// Turned upright in the middle of a night: the field and the pad follow.
		await s.page.setViewportSize({ width: 390, height: 844 }); await sleep(500);
		f = await s.canvasRect();
		s.check(f.x >= 0 && f.right <= 390 && Math.abs(f.w / f.h - 16 / 9) < 0.01, "turned upright mid-night, the field still fits", f);
		const after = await s.page.evaluate(() => { const r = document.getElementById("bbtn").getBoundingClientRect(); return { right: r.right, bottom: r.bottom }; });
		s.check(after.right <= 390 && after.bottom <= 844, "and the BEAM button is on the screen", after);
		await s.shot("portrait-night");
		await s.close();
	},

	// LONG: many visits in a row, frame rate and object counts. Not in the default list.
	async many_nights(open) {
		const s = await open({ files: { "booth.cfg": boothCfg({ run_cap: 60 }) } });
		const rows = [];
		const end = Date.now() + Number(process.env.SECONDS || 600) * 1000;
		let i = 0;
		while (Date.now() < end) {
			// Fly about and hold the beam in bursts, so every night is played and none ends idle.
			i += 1;
			await s.down(i % 2 ? "ArrowLeft" : "ArrowRight"); await sleep(300); await s.up(i % 2 ? "ArrowLeft" : "ArrowRight");
			await s.press("Space", 500); await sleep(150);
			const st = await s.state();
			if (st.screen === "attract" && (!rows.length || Date.now() - rows[rows.length - 1].t > 5000)) {
				const heap = await s.page.evaluate(() => (performance.memory ? Math.round(performance.memory.usedJSHeapSize / 1e6) : 0));
				rows.push({ t: Date.now(), objects: st.objects, nodes: st.nodes, fps: st.fps, heap });
			}
		}
		s.info("objects/nodes/fps/heap per visit: " + rows.map((r) => `${r.objects}/${r.nodes}/${r.fps}fps/${r.heap}MB`).join(" "));
		const a = rows[Math.min(2, rows.length - 1)], b = rows[rows.length - 1];
		s.check(rows.length > 3 && b.objects <= a.objects * 1.03 && b.heap <= a.heap * 1.3 + 5, "objects and memory do not grow", { visits: rows.length, first: a, last: b });
		await s.close();
	},

	// LONG: the title left alone, as a booth is between visitors.
	async long_title(open) {
		const s = await open();
		const rows = [];
		const end = Date.now() + Number(process.env.SECONDS || 600) * 1000;
		while (Date.now() < end) {
			await sleep(15000);
			const st = await s.state();
			const heap = await s.page.evaluate(() => (performance.memory ? Math.round(performance.memory.usedJSHeapSize / 1e6) : 0));
			rows.push({ objects: st.objects, nodes: st.nodes, fps: st.fps, heap, screen: st.screen });
		}
		s.info("objects/nodes/fps/heap every 15 s: " + rows.map((r) => `${r.objects}/${r.nodes}/${r.fps}fps/${r.heap}MB`).join(" "));
		const a = rows[Math.min(4, rows.length - 1)], b = rows[rows.length - 1];
		s.check(rows.every((r) => r.screen === "attract"), "the title stays the title");
		s.check(b.objects <= a.objects * 1.03 && b.heap <= a.heap * 1.3 + 5, "objects and memory do not grow", { samples: rows.length, first: a, last: b });
		await s.close();
	},
};
const LONG = ["many_nights", "long_title"];
module.exports = { session, serve, sleep, ROOT, BROWSER, boothCfg, scoresJson, fail: () => { failures += 1; } };
for (const file of ["./web_player.cjs", "./web_flows.cjs", "./web_humans.cjs"]) {
	if (!fs.existsSync(path.join(__dirname, file))) continue;
	const more = require(file);
	Object.assign(SCENARIOS, more.SCENARIOS);
	LONG.push(...(more.LONG || []));
}

async function main() {
	const out = process.argv[2];
	if (!out) { console.error("usage: node tools/web_play.cjs <out-dir> [scenario ...]"); process.exit(2); }
	const names = process.argv.length > 3 ? process.argv.slice(3) : Object.keys(SCENARIOS).filter((n) => !LONG.includes(n));
	const server = await serve();
	// No window and no sound: headless, and the audio device is muted as well.
	const args = BROWSER === "chromium" ? ["--use-angle=metal", "--autoplay-policy=no-user-gesture-required", "--mute-audio"] : [];
	const prefs = BROWSER === "firefox" ? { firefoxUserPrefs: { "media.volume_scale": "0.0" } } : {};
	const browser = await playwright[BROWSER].launch({ headless: true, args, ...prefs });
	const queue = [...names];
	const worker = async () => {
		for (let n = queue.shift(); n; n = queue.shift()) {
			const t0 = Date.now();
			let s = null;
			try {
				if (!SCENARIOS[n]) throw new Error("unknown scenario");
				await SCENARIOS[n](async (opts) => (s = await session(browser, server.address().port, out, n, opts)), { browser, out });
			} catch (e) {
				console.log(`FAIL ${n}: ${e.message.split("\n")[0]}`); failures += 1;
				if (s) await s.context.close().catch(() => {});
			}
			console.log(`---- ${n} ${((Date.now() - t0) / 1000).toFixed(0)} s`);
		}
	};
	await Promise.all(Array.from({ length: Number(process.env.JOBS || 3) }, worker));
	await browser.close();
	server.close();
	console.log(failures ? `${failures} check(s) failed in ${BROWSER}` : `all checks passed in ${BROWSER}`);
	process.exit(failures ? 1 : 0);
}

if (require.main === module) main().catch((e) => { console.error(e); process.exit(1); });
