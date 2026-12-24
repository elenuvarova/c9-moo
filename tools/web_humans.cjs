// Whole visits by people who do not know the rule (tools/humans.json), for tools/web_play.cjs.
// The referee of web_player.cjs asks whether the game keeps its rules; this asks what a visitor
// goes through, from the loading screen to the title again, at the speed of life and on film.
//
//   node tools/web_play.cjs <out-dir> visit_first_night        (none of these run unless named)
//
// visit_*    a filmed visit: visit.webm, a storyboard (one picture every 2 s, 6 across) and
//            visit.json with the second each screen and word appeared. A film shot on a busy
//            machine says so ("the film counts": false) and has to be shot again.
// words_*    every remark of base and every stamp, fetched by a pilot who knows what to steal.
// screens_*  every screen at one window size.
// odd_*      the paths beside the road: mouse only, key repeat, other keyboards, zoom, hidden tab.
const fs = require("fs");
const path = require("path");
const { execFileSync } = require("child_process");
const { play, verdict, keyboardHands, touchHands, padHands, PAD_INIT } = require("./web_player.cjs");
const { PILOTS } = require("./web_flows.cjs");

const PEOPLE = JSON.parse(fs.readFileSync(path.join(__dirname, "humans.json"), "utf8")).people;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
// Asked for late: web_play.cjs loads this file while it is being loaded itself.
const kit = () => require("./web_play.cjs");
const ms = (v) => (Array.isArray(v) ? v.map((x) => x * 1000) : v === undefined ? undefined : v * 1000);
const person = (id) => { const p = PEOPLE[id]; return { ...p, react: ms(p.react), think: ms(p.think), after_catch: ms(p.after_catch), ride: ms(p.ride), taps: ms(p.taps) }; };
// Ten better nights today, so that an ordinary one stays off the board.
const FULL = Array.from({ length: 10 }, (_, i) => ["ANN BOB CAT DAN EVE FAY GUS HAL IDA JOE".split(" ")[i], 99 - i, 600 + i * 60, PILOTS[i % 4]]);

// ---------------------------------------------------------------- hands for the screens
// A press as long as a person's, and one letter up or down on the name screen.
const keys = (s) => ({ hands: keyboardHands(s), press: () => s.press("Space", 120), letter: (up) => s.press(up ? "ArrowUp" : "ArrowDown", 90) });
async function finger(s) {
	const hands = await touchHands(s);
	const stick = await s.page.evaluate(() => { const r = document.getElementById("stick").getBoundingClientRect(); return { x: Math.round(r.x + r.width / 2), y: Math.round(r.y + r.height / 2), id: 2 }; });
	return { hands, press: async () => { await hands.hold(0, true); await sleep(120); await hands.hold(0, false); },
		letter: async (up) => { await s.touches("touchStart", [stick]); await s.touches("touchMove", [{ ...stick, y: stick.y + (up ? -50 : 50) }]); await sleep(90); await s.touches("touchEnd", []); } };
}
function pad(s) {
	const hands = padHands(s);
	return { hands, press: async () => { await hands.hold(0, true); await sleep(120); await hands.hold(0, false); }, letter: async (up) => { await hands.hold(0, false, up ? -1 : 1); await sleep(90); await hands.hold(0, false); } };
}

// ---------------------------------------------------------------- a filmed visit
// Notes every change of what a visitor can read, with the second it came.
function watch(s, t0) {
	const log = [], was = {}, open = new Map(); let on = true, blind = 0;
	const now = () => +((Date.now() - t0) / 1000).toFixed(1);
	const note = (what, detail) => log.push({ t: now(), what, ...(detail === undefined ? {} : { detail }) });
	const loop = (async () => {
		while (on) {
			const asked = Date.now(), st = await s.state().catch(() => null);
			// How long the browser left the player's eyes and hands without an answer during a night.
			if (st && st.screen === "play") blind = Math.max(blind, Date.now() - asked);
			if (st) {
				const screen = st.screen === "attract" ? `title: ${st.phase}` : st.screen;
				if (screen !== was.screen) { was.screen = screen; note(screen, st.screen === "result" ? { score: st.score, stamp: st.stamp, remark: st.remark, haul: st.report } : st.screen === "board" ? { rank: st.rank, today: st.today, score: st.score } : undefined); }
				if ((st.caption || "") !== (was.caption || "")) { was.caption = st.caption; if (st.caption) note("caption", st.caption); }
				const words = new Set(st.screen === "play" ? (st.popups || []).map((w) => w.text) : []);
				for (const w of words) if (!open.has(w)) { open.set(w, now()); note("word", w); }
				for (const w of [...open.keys()]) if (!words.has(w)) open.delete(w);
			}
			await sleep(60);
		}
	})();
	return { log, note, blind: () => blind, stop: async () => { on = false; await loop; } };
}

async function visit(open, id, o = {}) {
	const { boothCfg, scoresJson, BROWSER } = kit();
	const p = PEOPLE[id], t0 = Date.now(), nights = [], cap = o.cap || 90;
	const files = { "booth.cfg": boothCfg({ run_cap: cap, ...(o.booth || {}) }), ...(o.scores ? { "scores.json": scoresJson(o.scores) } : {}) };
	// Two film pixels to one of the game: a full-size film keeps the encoder busy for minutes after the visit.
	const s = await open({ size: "1280x720", video: true, film: (o.open || {}).size ? undefined : { width: 640, height: 360 }, unready: true, files, ...(o.open || {}) });
	await s.loaded();
	const w = watch(s, t0);
	w.note("the loader: cow aboard");
	await sleep(1500);
	// The loader takes any press, click or tap.
	if (o.loader) await o.loader(s); else await s.press("Space", 120);
	await s.page.waitForSelector("#boot", { timeout: 10000, state: "detached" });
	await s.until((x) => x && x.screen === "attract", 15, "the title");
	if (o.title) await o.title(s);
	const by = o.by ? await o.by(s) : keys(s); // a phone's stick and button are on the page only now
	for (let n = 0; n < (o.nights || 1); n++) {
		await sleep(Math.max(p.reads * 1000, 700));
		if (n === 0 && o.pilot) for (let i = 0; i < o.pilot; i++) { await s.press("ArrowRight", 90); await sleep(450); }
		if (o.stuck) await s.down("Space"); else await by.press();
		await s.until((x) => x.screen === "play", 3, "a night starts");
		const manner = o.manner || person(id);
		const referee = await play(s, manner, { hands: by.hands, seed: (o.seed || 1) + n, seconds: cap + 45, until: o.until });
		if (o.stuck) await s.up("Space");
		nights.push({ ...verdict(s, referee, `${id}, night ${n + 1}`), events: referee.events });
		if (o.leaves) { w.note("the visitor walks away"); await s.until((x) => x.screen !== "play", 40, "the night left alone ends"); }
		let st = await s.state();
		if (st.screen === "result" && o.leaves) st = await s.until((x) => x.screen !== "result", 9, "the report goes by itself");
		if (st.screen === "result") {
			w.note("reads the report"); await sleep(o.report || 3000);
			if ((await s.state()).screen === "result") { w.note("presses"); await by.press(); }
			st = await s.until((x) => x.screen !== "result", 8, "the report goes");
		}
		if (st.screen === "name") {
			await sleep(1200);
			if (o.name === "leaves") await s.until((x) => x.screen !== "name", 25, "the name saves itself");
			else for (let i = 0; i < 3; i++) { for (let j = 0; j < (o.name || [4, 11, 4])[i]; j++) { await by.letter(true); await sleep(130); } await sleep(250); await by.press(); await sleep(500); }
			st = await s.until((x) => x.screen !== "name", 25, "the name is saved");
		}
		if (st.screen === "board") {
			if (n + 1 < (o.nights || 1)) { await sleep(2500); w.note("presses"); await by.press(); }
			await s.until((x) => x.screen === "attract", 12, "the title again");
		}
	}
	await sleep(2500);
	await w.stop();
	const real = nights.every((n) => n.fps >= 50 && n.longest_frame_ms <= 134) && w.blind() < 400;
	s.info("the film counts", { real, longest_without_an_answer_ms: w.blind(), fps: nights.map((n) => n.fps), longest_frame_ms: nights.map((n) => n.longest_frame_ms) });
	const film = await s.page.video().path(), to = path.join(s.dir, "visit.webm");
	await s.close();
	fs.renameSync(film, to);
	fs.writeFileSync(path.join(s.dir, "visit.json"), JSON.stringify({ person: p.label, browser: BROWSER, cap, real, nights, log: w.log }, null, 1));
	const tall = (o.open || {}).size && Number(o.open.size.split("x")[1]) > Number(o.open.size.split("x")[0]);
	try { execFileSync("ffmpeg", ["-v", "error", "-y", "-i", to, "-vf", `fps=1/2,scale=${tall ? 200 : 320}:-1:flags=area,tile=${tall ? "10x4" : "6x8"}:padding=4`, path.join(s.dir, "story-%d.png")]); } catch (e) { s.info("no storyboard", e.message.split("\n")[0]); }
	return nights;
}

const phone = (size) => ({ open: { size, touch: true, dpr: 2 }, by: finger, loader: async (s) => { const [w, h] = size.split("x").map(Number); await s.touches("touchStart", [{ x: w / 2, y: h / 2, id: 9 }]); await sleep(80); await s.touches("touchEnd", []); } });
const SCENARIOS = {
	visit_first_night: (open) => visit(open, "first_night", { nights: 2 }),
	visit_reader: (open) => visit(open, "reader"),
	visit_usual: (open) => visit(open, "usual", { pilot: 1, seed: 3 }),
	visit_greedy_full_board: (open) => visit(open, "greedy", { scores: FULL, seed: 5 }),
	visit_tapper: (open) => visit(open, "tapper"),
	// Presses to start and never lets go: the beam waits for a new press.
	visit_never_lets_go: (open) => visit(open, "never_learns", { stuck: true, cap: 60, manner: { direct: (st) => ({ dir: Math.floor(st.elapsed / 2) % 2 ? 1 : -1, beam: true }) } }),
	visit_phone: (open) => visit(open, "first_night", { ...phone("844x390"), cap: 60 }),
	visit_phone_upright: (open) => visit(open, "second_night", { ...phone("390x844"), cap: 60, name: [0, 0, 0] }),
	visit_pad: (open) => visit(open, "second_night", { open: { init: [[PAD_INIT]] }, by: pad, cap: 60, title: async (s) => { await s.page.evaluate(() => window.__pad.plug(true)); await sleep(300); } }),
	visit_toggle_hold: (open) => visit(open, "second_night", { cap: 60, booth: { toggle_hold: true }, by: toggled }),
	visit_short_night: (open) => visit(open, "usual", { cap: 60, seed: 7 }),
	visit_long_night: (open) => visit(open, "usual", { cap: 150, seed: 9 }),
	// Leaves in the middle of a night with cows aboard.
	visit_walks_away: (open) => visit(open, "usual", { leaves: true, until: (st) => st.elapsed > 25 && st.run_score > 0 }),
};

// Toggle-hold: one press lights the beam, the next puts it out. The player presses at each change of
// mind and looks at the beam, not at a latch: a catch has already let go of it.
async function toggled(s) {
	const by = keys(s), flying = keyboardHands(s); let busy = 0;
	return { ...by, hands: { async hold(x, beam) {
		await flying.hold(x, false);
		const st = await s.state();
		if (st.screen === "play" && Date.now() > busy && beam !== !!st.beam && !(st.stun > 0)) { busy = Date.now() + 420; await s.press("Space", 60); }
	}, letGo: () => flying.letGo() } };
}

// ---------------------------------------------------------------- every remark and stamp
const reach = (d) => 9 + d.half * 0.2 - 2;
const COWS = ["calf", "cow", "prize"];
const patrol = (st) => ({ dir: Math.floor(st.elapsed / 1.5) % 2 ? 1 : -1, beam: false });
const nearest = (st, kinds) => (st.items || []).filter((d) => kinds.includes(d.kind) && d.x > 14 && d.x < 306).sort((a, b) => Math.abs(a.x - st.x) - Math.abs(b.x - st.x))[0];
const alert = (st) => [st.farmer, st.grandma].some((x) => x === "shadow" || x === "look");
// Steals what `want(bag, state)` names, lets go for every shadow and drops what it did not come for.
const thief = (want, bag, nerve = false) => (st) => {
	const kinds = want(bag, st);
	const rising = (st.items || []).filter((x) => kinds.includes(x.kind) && x.p > 0.05).sort((a, b) => b.p - a.p)[0];
	const d = rising || (kinds.length ? nearest(st, kinds) : null);
	if (!d) return patrol(st);
	const late = nerve && ![st.farmer, st.grandma].includes("look") && (st.farmer !== "shadow" || st.farmer_left > 0.2) && (st.grandma !== "shadow" || st.grandma_left > 0.2);
	if ((alert(st) && !late) || st.waits) return { dir: Math.abs(d.x - st.x) <= reach(d) ? 0 : Math.sign(d.x - st.x), beam: false };
	if ((st.items || []).some((x) => x.held && !kinds.includes(x.kind) && x.kind !== "chicken" && x.p > 0.45)) return { dir: 0, beam: false };
	return Math.abs(d.x - st.x) <= reach(d) ? { dir: 0, beam: true } : { dir: Math.sign(d.x - st.x), beam: false };
};
// Lights the beam in front of a face: caught with order[0], then order[1], order[2] ("" = nothing).
const fool = (order) => (st) => {
	const kind = order[Math.min(st.caught, order.length - 1)], look = st.farmer === "look" || st.grandma === "look";
	if (kind === "") {
		const near = [...(st.items || [])].sort((a, b) => Math.abs(a.x - st.x) - Math.abs(b.x - st.x))[0];
		const free = !near || Math.abs(near.x - st.x) > 24;
		return { dir: free ? 0 : patrol(st).dir, beam: look && free && !(st.grace > 0) };
	}
	const d = nearest(st, [kind]);
	// The stamp names what hangs highest. The prize cow grazes among the washing, which is lighter: she
	// gets a head start. Anything else waits until it stands alone.
	if (d && kind === "prize" && !(st.grace > 0)) return Math.abs(d.x - st.x) > reach(d) ? { dir: Math.sign(d.x - st.x), beam: false } : { dir: 0, beam: look || (!alert(st) && d.p < 0.6) };
	if (!d || st.grace > 0 || st.items.some((x) => x.id !== d.id && Math.abs(x.x - d.x) < 16 && x.kind !== kind)) return patrol(st);
	return Math.abs(d.x - st.x) <= reach(d) ? { dir: 0, beam: look } : { dir: Math.sign(d.x - st.x), beam: false };
};
const has = (bag, kind) => (bag[kind] || 0) > 0;
const once = (...kinds) => (bag) => kinds.filter((k) => !has(bag, k));
const REMARKS = {
	dog: ["The dog has taken command of the ship.", once("dog"), 150], // home from 03:00, so a long night gives a minute for it
	none_moos: ["None of this moos.", once("scarecrow", "laundry", "chicken")],
	out_of_cows: ["Earth is out of cows. Well done.", () => COWS, 60, true, 12], // rare, so it gets more nights
	ribbon: ["The one with the ribbon outranks you now.", once("prize")],
	trousers: ["The crew thanks you for the long johns.", once("calf", "laundry")],
	does_not_moo: ["It does not moo. We checked.", once("calf", "scarecrow")],
	wrong_animal: ["Wrong animal. Please re-read the briefing.", (bag) => (has(bag, "calf") ? ["chicken"] : ["calf"]), 90],
	acceptable: ["Acceptable. The cows seem unbothered.", once("calf")],
};
async function steal(open, name, want, cap, line, nerve, nights = 4) {
	const { boothCfg } = kit();
	for (let go = 1; go <= nights; go++) {
		const s = await open({ files: { "booth.cfg": boothCfg({ run_cap: cap }) } }), bag = {}, shots = new Set();
		await s.start();
		const onEvent = async (ev) => {
			if (ev.kind === "aboard") bag[ev.what] = (bag[ev.what] || 0) + 1;
			const label = ev.kind === "combo" ? `combo-${ev.cows}` : ev.kind === "aboard" && ev.lit ? "nerves" : ev.kind === "aboard" && !COWS.includes(ev.what) ? "question-mark" : ev.kind === "bark" ? "woof" : "";
			if (label && !shots.has(label)) { shots.add(label); await s.shot(label); }
		};
		const referee = await play(s, { react: 0, direct: thief(want, bag, nerve) }, { seconds: cap + 40, onEvent, speed: nerve ? 1 : 2 });
		const st = await s.until((x) => x.screen === "result", 5, "the report");
		await sleep(900); await s.shot(`report-${go}`);
		const said = st.remark === line;
		if (said || go === nights) { verdict(s, referee, name); s.check(said, `base says "${line}"`, { said: st.remark, haul: st.report, night: go }); await s.close(); return; }
		s.info(`night ${go}: "${st.remark}"`, st.report);
		await s.close();
	}
}
for (const [name, [line, want, cap, nerve, nights]] of Object.entries(REMARKS)) SCENARIOS["words_" + name] = (open) => steal(open, name, want, cap || 60, line, nerve, nights);

const caughtWith = (order, line, cap = 90) => async (open) => {
	const { boothCfg } = kit();
	const s = await open({ files: { "booth.cfg": boothCfg({ run_cap: cap }) } });
	await s.start();
	const w = watch(s, Date.now()); let shots = 0;
	const onEvent = async (ev) => { if (ev.kind === "caught") await s.shot("caught-" + ++shots); };
	const referee = await play(s, { react: 0, direct: fool(order) }, { seconds: cap + 40, onEvent });
	const st = await s.until((x) => x.screen === "result", 5, "the report");
	await sleep(900); await s.shot("report");
	verdict(s, referee, "caught with " + order.map((x) => x || "nothing").join(", "));
	await w.stop();
	const stamps = w.log.filter((x) => x.what === "word" && x.detail.startsWith("CAUGHT")).map((x) => x.detail);
	s.info("the stamps a visitor saw for three catches", stamps);
	s.check(st.stamp[0] === "BUSTED" && (!line || st.remark === line), "the report says how it ended", { stamp: st.stamp, remark: st.remark });
	await s.close();
};
Object.assign(SCENARIOS, {
	words_caught_empty: caughtWith(["", "", ""], "You had one job."),
	words_caught_a: caughtWith(["scarecrow", "laundry", "cow"]),
	words_caught_b: caughtWith(["calf", "prize", "chicken"]),
	words_caught_dog: caughtWith(["cow", "dog", "dog"], "", 150),
	// Two catches and a plain cow: the slipper is filed as evidence.
	async words_slipper(open) {
		const { boothCfg } = kit(), bag = {};
		const s = await open({ files: { "booth.cfg": boothCfg({ run_cap: 60 }) } });
		await s.start();
		const trap = fool(["cow", "cow"]), take = thief(once("calf"), bag);
		await play(s, { react: 0, direct: (st) => (st.caught < 2 ? trap(st) : take(st)) }, { seconds: 100, onEvent: async (ev) => { if (ev.kind === "aboard") bag[ev.what] = 1; } });
		const st = await s.until((x) => x.screen === "result", 5, "the report");
		await sleep(900); await s.shot("report");
		s.check(st.remark === "The slipper has been filed as evidence.", 'base says "The slipper has been filed as evidence."', { said: st.remark, haul: st.report });
		await s.close();
	},
});

// Stops the game's drawing the moment a state comes, however late this script gets to look at it.
const STILL = () => {
	const real = window.requestAnimationFrame.bind(window); let kept = null;
	window.__still = null;
	window.__stopped = () => kept !== null;
	window.requestAnimationFrame = (f) => real((t) => { if (kept) kept.push(f); else if (window.__still && window.__moo && window.__still(window.__moo)) kept = [f]; else f(t); });
	window.__on = () => { const run = kept || []; kept = null; window.__still = null; for (const f of run) real(f); };
};
async function still(s, label, when, act) {
	await s.page.evaluate((w) => { window.__still = eval(w); }, when.toString());
	await act(() => s.page.evaluate(() => window.__stopped()));
	const stopped = await s.page.evaluate(() => window.__stopped());
	s.check(stopped, `${label}: the moment came`);
	const st = await s.state();
	if (stopped) { await sleep(150); await s.shot(label); }
	await s.page.evaluate(() => window.__on());
	return st;
}
Object.assign(SCENARIOS, {
	// What a night teaches, each word and mark stopped on the frame it stands on.
	async words_that_teach(open) {
		const { boothCfg } = kit();
		const s = await open({ init: [[STILL]], files: { "booth.cfg": boothCfg({ run_cap: 60 }) } });
		const words = (st) => (st.popups || []).map((w) => w.text);
		await s.start();
		// Three short taps with nothing aboard.
		let st = await still(s, "hold", (m) => m.popups.some((w) => w.text === "HOLD" && w.y > 13), async (done) => { for (let i = 0; i < 25 && !(await done()); i++) { await s.press("Space", 90); await sleep(420); } });
		s.check(st.run_score === 0 && words(st).includes("HOLD"), "a tapper is told to hold", words(st));
		// A cow on its way up under a lit window.
		const lit = (m) => m.double && m.beam && m.items.some((d) => d.held && ["calf", "cow", "prize"].includes(d.kind) && d.p > 0.25);
		const take = thief(() => COWS, {}, true);
		st = await still(s, "times-two", lit, async () => { await play(s, { react: 0, direct: take }, { seconds: 70, until: lit }); });
		s.check(st.double && st.beam, "a cow on its way under a lit window", { farmer: st.farmer, grandma: st.grandma });
		await s.close();
	},
	// The third catch has its stamp, slipper and tumble before the report.
	async words_third_catch(open) {
		const s = await open({ init: [[STILL]] });
		await s.start();
		const st = await still(s, "third-catch", (m) => m.lives === 0 && m.stun < 0.7, async (done) => { await s.down("Space"); for (let i = 0; i < 600 && !(await done()); i++) { const x = await s.state(); if (x.waits && !(x.stun > 0)) { await s.up("Space"); await sleep(60); await s.down("Space"); } await sleep(80); } await s.up("Space"); });
		s.check(st.screen === "play" && st.stun > 0 && (st.popups || []).some((w) => w.text.startsWith("CAUGHT")), "the third catch is on the field, stamp and all", { screen: st.screen, stun: st.stun, words: (st.popups || []).map((w) => w.text) });
		const end = await s.until((x) => x.screen === "result", 5, "then the report");
		s.check(end.cause === "no_lives" && end.stamp[0] === "BUSTED", "which says BUSTED", end.stamp);
		await sleep(1400); await s.shot("report");
		await s.close();
	},
});

Object.assign(SCENARIOS, {
	// Picture 4 of docs/img/devpost at 1920x1080: a first catch, stamp and slipper.
	async gallery(open) {
		const s = await open({ size: "1920x1080", init: [[STILL]] });
		await s.start();
		const take = thief(() => COWS, {}, true), hold = fool(["prize"]);
		const st = await still(s, "caught", (m) => m.caught === 1 && m.stun < 0.95 && m.stun > 0.4, async (done) => { await play(s, { react: 0, direct: (x) => (x.hour < 1 ? take(x) : hold(x)) }, { seconds: 80, until: (x) => x.caught > 0 }); for (let i = 0; i < 20 && !(await done()); i++) await sleep(40); });
		s.info("caught", (st.popups || []).map((w) => w.text));
		await s.close();
	},
});

// ---------------------------------------------------------------- every screen at one size
const screens = (size, touch) => async (open) => {
	const { boothCfg, scoresJson } = kit();
	const s = await open({ size, touch, dpr: touch ? 2 : 1, unready: true, files: { "booth.cfg": boothCfg({ run_cap: 60 }), "scores.json": scoresJson(FULL.slice(0, 9).map(([n, v, a, p], i) => [n, i < 5 ? v : 0, a, p])) } });
	await s.loaded(); await sleep(600); await s.shot("loader");
	await s.press("Space"); await s.page.waitForSelector("#boot", { timeout: 10000, state: "detached" });
	await s.until((x) => x && x.screen === "attract", 15, "the title"); await sleep(1500); await s.shot("title");
	const left = new Set(["FLY OVER A COW", "HOLD TO BEAM UP", "LIT WINDOW: LET GO", "SHH. YOU ARE THE MOON"]); let board = false;
	for (const end = Date.now() + 75000; Date.now() < end && (left.size || !board);) {
		const st = await s.state();
		if (left.has(st.caption)) { left.delete(st.caption); await s.shot("demo-" + st.caption.replace(/\W+/g, "-")); }
		if (st.phase === "board" && !board) { board = true; await sleep(300); await s.shot("title-board"); }
		await sleep(40);
	}
	s.info("captions not met", [...left]);
	await s.start(); await s.shot("night-first-second");
	const seen = new Set();
	const snap = async (label) => { if (!seen.has(label)) { seen.add(label); await s.shot("night-" + label); } };
	let last = null;
	const onEvent = async (ev) => { if (ev.kind === "caught") await snap("caught-" + ev.left); if (ev.kind === "hour") await snap("hour-" + ev.hour); };
	const pilot = thief((bag, st) => (st.farmer === "sleep" ? COWS : COWS), {});
	await play(s, { react: 0, direct: (st) => { if (st.farmer !== last) { last = st.farmer; if (["lamp", "shadow", "look"].includes(last)) snap(last).catch(() => {}); } return st.hour === 1 && st.caught === 0 ? fool(["cow"])(st) : pilot(st); } }, { seconds: 100, onEvent });
	await s.until((x) => x.screen === "result", 5, "the report"); await sleep(200); await s.shot("report-first-moment"); await sleep(1300); await s.shot("report");
	const st = await s.until((x) => x.screen !== "result", 8, "the report goes");
	if (st.screen === "name") { await sleep(700); await s.shot("name"); await s.until((x) => x.name_left <= 4, 15, "the countdown"); await s.shot("name-countdown"); await s.until((x) => x.screen === "board", 8, "the board"); }
	await sleep(700); await s.shot("board");
	await s.until((x) => x.screen === "attract", 10, "the title"); await sleep(400);
	await s.menu(); await s.shot("operator-menu");
	await s.close();
};
Object.assign(SCENARIOS, { screens_booth: screens("1920x1080"), screens_laptop: screens("1280x720"), screens_phone: screens("844x390", true), screens_phone_upright: screens("390x844", true) });

// ---------------------------------------------------------------- beside the road
const field = (s) => s.canvasRect();
const COVER = () => {
	const real = window.requestAnimationFrame.bind(window); let held = null;
	window.requestAnimationFrame = (f) => (held ? (held.push(f), 0) : real(f));
	window.__cover = (yes) => { if (yes) held = held || []; else { const run = held || []; held = null; for (const f of run) real(f); } };
};
const ASLEEP = () => {
	let touched = false;
	for (const t of ["keydown", "pointerdown", "touchend"]) window.addEventListener(t, (e) => { if (e.isTrusted) touched = true; }, true);
	const Real = window.AudioContext, pressed = () => touched;
	window.AudioContext = class extends Real {
		constructor(o) { super(o); if (!pressed()) super.suspend(); }
		resume() { return pressed() ? super.resume() : new Promise(() => {}); }
	};
};
Object.assign(SCENARIOS, {
	// A visitor with a mouse and nothing else.
	async odd_mouse_only(open) {
		const s = await open({ unready: true });
		await s.loaded(); await sleep(400); await s.page.mouse.click(640, 360);
		await s.page.waitForSelector("#boot", { timeout: 10000, state: "detached" });
		await s.until((x) => x && x.screen === "attract", 15, "the title"); s.check(true, "a click opens the game");
		await sleep(900);
		await s.shot("title");
		await s.page.mouse.click(640, 608, { delay: 100 });
		await s.until((x) => x.screen === "play", 3, "a click starts a night"); s.check(true, "a click starts a night");
		await sleep(400); await s.page.mouse.down();
		let st = await s.until((x) => x.run_score >= 1, 5, "the calf goes aboard"); s.check(st.beam, "a held click holds the beam", { beam: st.beam, score: st.run_score });
		await s.page.mouse.up(); await sleep(200); s.check(!(await s.state()).beam, "and lets go of it");
		await s.press("Space", 300); s.check((await s.state()).screen === "play", "the keyboard works beside it");
		await s.close();
	},
	// The computer repeats a held key: it stays one press.
	async odd_key_repeat(open) {
		const s = await open(); await sleep(700);
		for (let i = 0; i < 45; i++) { await s.down("Space"); await sleep(33); }
		let st = await s.state();
		s.check(st.screen === "play" && !st.beam, "a held start press that repeats starts one night and lights no beam", { screen: st.screen, beam: st.beam, words: st.popups.map((w) => w.text) });
		await s.up("Space"); await sleep(150);
		for (let i = 0; i < 12; i++) { await s.down("Space"); await sleep(33); }
		st = await s.state(); s.check(st.beam, "a new held press lights the beam and keeps it", st.beam); await s.up("Space");
		await s.close();
	},
	// Keys are read by their place on the board. What the letters printed there do on other boards.
	async odd_other_keyboards(open) {
		const s = await open(); await sleep(800);
		const send = (type, key, code) => s.page.evaluate(([t, k, c]) => document.getElementById("canvas").dispatchEvent(new KeyboardEvent(t, { key: k, code: c, keyCode: k.length === 1 ? k.toUpperCase().charCodeAt(0) : 0, which: k.length === 1 ? k.toUpperCase().charCodeAt(0) : 0, bubbles: true, cancelable: true })), [type, key, code]);
		for (const [layout, label, code, want] of [["QWERTY", "a", "KeyA", "left"], ["QWERTY", "z", "KeyZ", "button"], ["AZERTY", "q", "KeyA", "left"], ["AZERTY", "a", "KeyQ", ""], ["AZERTY", "z", "KeyW", "up"], ["AZERTY", "w", "KeyZ", "button"], ["QWERTZ", "z", "KeyY", ""], ["QWERTZ", "y", "KeyZ", "button"]]) {
			await send("keydown", label, code); await sleep(700); /* the first night of a page takes a third of a second to appear */ const st = await s.state(); await send("keyup", label, code); await sleep(150);
			// On the title a press of the button starts a night.
			const got = st.button || st.screen === "play" ? "button" : st.move_x < -0.5 ? "left" : st.move_x > 0.5 ? "right" : st.move_y < -0.5 ? "up" : st.move_y > 0.5 ? "down" : "";
			s.check(got === want, `${layout}, the key marked ${label.toUpperCase()}: ${want || "nothing"}`, got);
			if ((await s.state()).screen !== "attract") { await s.reload(); await sleep(800); }
		}
		await s.close();
	},
	async odd_zoom(open) {
		for (const [w, h, dpr, what] of [[320, 180, 1, "the smallest"], [500, 300, 1, "a small window"], [3440, 1440, 1, "ultrawide"], [2560, 1440, 0.5, "zoom 50 %"], [1024, 576, 1.25, "zoom 125 %"], [853, 480, 1.5, "zoom 150 %"], [640, 360, 2, "zoom 200 %"], [1280, 600, 1, "a browser with its bars"], [600, 900, 1, "a tall window"]]) {
			const s = await open({ size: `${w}x${h}`, dpr }), f = await field(s); await sleep(700); await s.shot(`${w}x${h}@${dpr}`);
			s.check(f.x >= -1 && f.y >= -1 && f.right <= w + 1 && f.bottom <= h + 1 && f.w > 0, `${what} (${w}×${h}@${dpr}): the picture is whole`, { w: Math.round(f.w), h: Math.round(f.h), scale: +(Math.min(f.w / 320, f.h / 180)).toFixed(2) });
			await s.close();
		}
	},
	// The browser stops drawing a covered tab: the report, the name and the board wait for the visitor.
	async odd_covered(open) {
		const { boothCfg } = kit();
		const s = await open({ files: { "booth.cfg": boothCfg({ run_cap: 60 }) }, init: [[COVER]] });
		const cover = async (sec) => { const a = await s.state(); await s.page.evaluate(() => window.__cover(true)); await sleep(sec * 1000); await s.page.evaluate(() => window.__cover(false)); await sleep(250); return [a, await s.state()]; };
		await s.start(); await play(s, { react: 0, direct: thief(once("cow"), {}) }, { seconds: 90, speed: 4 });
		await s.until((x) => x.screen === "result", 5, "the report"); let [a, b] = await cover(8);
		s.check(b.screen === "result" && b.screen_time - a.screen_time < 1.5, "the report waits behind another tab", [a.screen_time, b.screen, b.screen_time]);
		await s.until((x) => x.screen === "name", 9, "the name"); [a, b] = await cover(17);
		s.check(b.screen === "name" && a.name_left - b.name_left <= 2, "the name is not saved behind another tab", [a.name_left, b.screen, b.name_left]);
		await s.until((x) => x.screen === "board", 20, "the board"); [a, b] = await cover(8);
		s.check(b.screen === "board", "the board waits too", [a.screen_time, b.screen, b.screen_time]);
		await s.close();
	},
	// The page reloaded on the report, on the name and on the board: what is lost, what stays.
	async odd_reload_after(open) {
		const { boothCfg } = kit();
		for (const at of ["result", "name", "board", "board, at once"]) {
			const s = await open({ files: { "booth.cfg": boothCfg({ run_cap: 60 }) } });
			await s.start(); await play(s, { react: 0, direct: thief(once("cow"), {}) }, { seconds: 90, speed: 4 });
			const before = await s.until((x) => x.screen === at.split(",")[0], 40, "the " + at), t0 = Date.now();
			let took = null; // how long a saved name takes to reach the browser's store
			if (at === "board" && before.rank > 0) {
				for (; Date.now() - t0 < 8000 && took === null; await sleep(50)) if (((await s.files())["scores.json"] || "").includes('"score"')) took = Date.now() - t0;
			} else await sleep(at === "board, at once" ? 100 : 500);
			await s.reload(); await sleep(400); const st = await s.state();
			s.check(st.screen === "attract", `reloaded on the ${at}: the title`, st.screen);
			s.info(`reloaded on the ${at}`, { score: before.score, rank: before.rank, today_after: st.today, ms_until_stored: took });
			await s.close();
		}
	},
	// The operator changes the night's length while a night runs: this night keeps its own.
	async odd_length_midway(open) {
		const { boothCfg } = kit();
		const s = await open({ files: { "booth.cfg": boothCfg({ run_cap: 60 }) } }); await s.start();
		await sleep(1500); await s.menu(); for (let i = 0; i < 4; i++) { await s.press("ArrowDown", 70); await sleep(90); }
		await s.press("ArrowRight", 70); await sleep(150); const set = (await s.state()).run_cap; await s.press("Escape"); await sleep(400);
		let st = await s.state(); if (st.menu) { await s.press("Escape"); await sleep(400); st = await s.state(); }
		s.check(st.screen === "play" && st.cap === 60 && set !== 60, "the night that runs keeps its length, the next gets the new one", { now: st.cap, next: set, menu: st.menu });
		await s.close();
	},
	// Browsers keep a page silent until the first press. They count this script's own questions to the
	// page as one, so the page gets a sound that sleeps, and will not be woken, until a real press.
	async odd_autoplay(open) {
		const s = await open({ unready: true, init: [[ASLEEP]] }); await s.loaded(); await sleep(500);
		const before = await s.page.evaluate(() => window.__audio());
		await s.press("Space"); await s.until((x) => x && x.screen === "attract", 15, "the title"); await sleep(1200);
		const after = await s.page.evaluate(() => window.__audio()), st = await s.state();
		s.check(before.length > 0 && before.every((x) => x === "suspended"), "no sound before the first press", before); s.check(after.length > 0 && after.every((x) => x === "running"), "the first press wakes the sound", after);
		s.check(!st.music_on, "no music on the title: it belongs to the night", st.music_on); s.check((await s.page.evaluate(() => window.__leak())) === 0, "nothing reached the speakers of this machine");
		await s.close();
	},
});

module.exports = { SCENARIOS, LONG: Object.keys(SCENARIOS), visit, person };
