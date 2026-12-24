// A player who sees, and a referee who watches every frame, for tools/web_play.cjs (which runs
// the scenarios at the end of this file). The game runs with --qa and reports what is on screen
// once a frame (Main.qa_state): the player reads it late, as a person would, and holds real keys;
// the referee compares each frame with the rules in docs/design.md. The numbers below are copied
// from the design on purpose: a rule the code breaks, or a tuning value that drifts from the
// document, shows up as a broken rule here.
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const D = {
	lives: 3, hours: 5, stun: 1.0, grace: 1.5, idle: 20,
	startX: 160, minX: 20, maxX: 300, speed: 90, moonSpeed: 45,
	beamHalf: 9, grab: 1.2, sink: 0.5, lit: 2, comboMin: 2, relight: 0.35,
	points: { calf: 1, cow: 2, prize: 5, chicken: 0, scarecrow: 0, laundry: 0, dog: 0 },
	lift: { calf: 1.2, cow: 2.0, prize: 3.2, chicken: 0.4, scarecrow: 1.5, laundry: 0.6, dog: 1.5 },
	letGoEvery: 2.0, letGoAfter: 0.5, wordTime: 1.0, // Arena.LET_GO_EVERY, LET_GO_AFTER, POPUP_TIME
	walk: { calf: 14, cow: 9, prize: 5, chicken: 25, scarecrow: 0, laundry: 0, dog: 20 },
	herd: 4, entryX: 330, pasture: [64, 312], prizeAt: [58, 110], prizeFrom: 1, chickenFrom: 1, chickenMax: 2,
	dogFrom: 3, dogX: 190, scarecrowX: 250, laundryX: [72, 88],
	gap: [[5, 7], [4.5, 6.5], [4, 6], [3.5, 5], [3, 4.5]], firstLook: 6,
	lamp: [0.5, 0.9], fakeFrom: 1, shadow: [0.8, 0.75, 0.7, 0.65, 0.6], minWarning: 0.6,
	look: { farmer: [1.2, 1.8], grandma: [0.8, 1.2] }, catchGrace: 0.1, angry: 1.0,
	grandmaFrom: 2, partnerDelay: [0.8, 1.4], dogRadius: 28, barkTime: 0.6, dogRest: 4,
	cargoWord: { calf: "CALF", cow: "COW", prize: "PRIZE COW", chicken: "CHICKEN", scarecrow: "SCARECROW", laundry: "LONG JOHNS", dog: "DOG" },
};
const TICK = 1 / 60, EPS = 0.002;
const COWS = ["calf", "cow", "prize"];
const isCow = (kind) => COWS.includes(kind);

// ---------------------------------------------------------------- the referee
// Feed it every frame of a night in order. `broken` collects what did not follow the design,
// `seen` counts how often each rule had something to judge (a rule never met proves nothing),
// `events` is the night's story for the report.
class Referee {
	constructor(cap = 90) {
		this.cap = cap; this.broken = []; this.seen = {}; this.events = []; this.prev = null; this.frames = 0;
		this.watch = { farmer: null, grandma: null }; // {state, min, max}: when the state began, at the earliest and the latest
		this.beamOffAt = null; this.holdCows = 0; this.lastBark = -99; this.farmerLookEnd = null; this.barkAt = -99;
		this.overlaps = {}; this.fps = []; this.maxDt = 0; this.pendingCombo = 0; this.dogSeen = false;
	}
	count(rule, n = 1) { this.seen[rule] = (this.seen[rule] || 0) + n; }
	bad(rule, what, c, extra) { this.broken.push({ rule, what, t: c ? +c.elapsed.toFixed(3) : null, ...(extra || {}) }); }
	event(c, kind, more) { this.events.push({ t: +c.elapsed.toFixed(2), kind, ...(more || {}) }); }

	feed(c) {
		if (c.screen !== "play" || c.elapsed === undefined || c.menu || c.demo) return;
		const p = this.prev;
		if (p && c.elapsed < p.elapsed) { this.prev = null; return this.feed(c); } // a new night
		if (!p) { this.prev = c; this.start(c); return; }
		if (c.elapsed === p.elapsed) return; // a drawn frame without a step of the game
		this.frames += 1;
		const dt = c.elapsed - p.elapsed, tol = TICK + EPS;
		// The calf a night starts with stands under the saucer's first place until the beam first
		// lights, so that a first hold takes it however long the visitor looks first.
		// (A beam lit in front of a face is caught within the same frame: the catch says it was on.)
		this.lit = this.lit || c.beam || p.beam || c.caught > 0;
		if (!this.lit) { this.count("the first calf waits for the first beam"); if (!c.items.some((d) => d.kind === "calf" && Math.abs(d.x - D.startX) <= 0.01)) this.bad("start", "the first calf left its place before the beam first lit", c); }
		this.maxDt = Math.max(this.maxDt, dt);
		this.fps.push(c.fps);
		const sfx = c.sfx_n - p.sfx_n > 0 ? c.sfx.slice(-Math.min(c.sfx_n - p.sfx_n, c.sfx.length)) : [];
		const heard = (name) => sfx.filter((x) => x === name).length;
		const words = c.popups.map((w) => w.text);
		const had = new Map(p.items.map((d) => [d.id, d])), has = new Map(c.items.map((d) => [d.id, d]));
		const looking = (s) => s.farmer === "look" || s.grandma === "look";
		const perHour = this.cap / D.hours;

		// ---- things only go one way
		if (c.lives > p.lives) this.bad("lives", "a life came back", c);
		if (c.run_score < p.run_score) this.bad("score", "the score went down", c);
		if (c.haul < p.haul) this.bad("haul", "something left the saucer", c);
		if (c.hour < p.hour) this.bad("clock", "the hour went back", c);
		// (The last catch is played out, past the rooster if need be.)
		if (c.elapsed > this.cap + 2 * TICK + (c.lives === 0 ? D.stun : 0)) this.bad("cap", `the night is ${c.elapsed.toFixed(2)} s long, the cap is ${this.cap}`, c);
		if (c.cap !== this.cap) this.bad("cap", `the night's length changed to ${c.cap} on the way`, c);

		// ---- the clock: 00:00 to 05:00 over the night, five hours
		this.count("clock follows the night");
		const hour = Math.min(D.hours - 1, Math.floor((c.elapsed + 0.0001) / perHour));
		if (c.hour !== hour) this.bad("clock", `hour ${c.hour} at ${c.elapsed.toFixed(2)} s of ${this.cap}; the design says ${hour}`, c);
		const minutes = Math.floor(300 * Math.min(1, c.elapsed / this.cap) + 0.0001);
		const clock = String(Math.floor(minutes / 60)).padStart(2, "0") + ":" + String(minutes % 60).padStart(2, "0");
		if (c.clock !== clock) this.bad("clock", `the clock shows ${c.clock}; ${c.elapsed.toFixed(2)} s of ${this.cap} is ${clock}`, c);
		if (c.hour > p.hour) { this.count("hour chimes"); this.event(c, "hour", { hour: c.hour }); if (!heard("hour")) this.bad("sound", "an hour began without its chime", c, { sfx }); }

		// ---- the watchers at their windows
		for (const who of ["farmer", "grandma"]) this.watcher(who, p, c, dt, heard);
		const double = ["lamp", "shadow"].includes(c.farmer) || ["lamp", "shadow"].includes(c.grandma);
		this.count("double time is a warning with nobody looking");
		if (c.double !== (double && !looking(c))) this.bad("double", `double time is ${c.double} with the farmer at ${c.farmer} and grandma at ${c.grandma}`, c);

		// ---- a catch
		const caught = c.caught - p.caught, lost = p.lives - c.lives;
		if (lost !== caught) this.bad("lives", `${lost} life lost with ${caught} catch`, c);
		if (caught > 1) this.bad("catch", `${caught} catches in ${dt.toFixed(3)} s`, c);
		if (caught === 1) this.catch(p, c, dt, heard, words, sfx);
		else {
			// A look past its first 0.1 s with the beam lit and no safety left must catch.
			for (const who of ["farmer", "grandma"]) {
				const w = this.watch[who];
				if (c[who] === "look" && p[who] === "look" && p.beam && c.beam && p.grace === 0 && c.elapsed - w.max > D.catchGrace + 3 * dt + tol)
					this.bad("catch", `the beam stayed lit ${(c.elapsed - w.max).toFixed(2)} s into ${who}'s look and nobody threw a slipper`, c);
			}
		}

		// ---- the saucer
		this.count("saucer stays over the farm");
		if (c.x < D.minX - EPS || c.x > D.maxX + EPS) this.bad("saucer", `the saucer is at x ${c.x.toFixed(1)}`, c);
		if (c.y !== undefined && c.y !== p.y) this.bad("saucer", "the saucer changed height", c);
		const went = Math.abs(c.x - p.x);
		const top = looking(p) && looking(c) ? D.moonSpeed : D.speed;
		this.count("saucer never faster than the design");
		if (went > top * dt + 0.02) this.bad("speed", `the saucer went ${went.toFixed(2)} px in ${dt.toFixed(3)} s${top === D.moonSpeed ? " as the moon" : ""}`, c);
		if (p.beam && c.beam) { this.count("saucer stays put while the beam is on"); if (went > 0.001) this.bad("beam", `the saucer moved ${went.toFixed(2)} px with the beam on`, c); }
		if (p.stun > dt + EPS) { this.count("no control while tumbling"); if (went > 0.001) this.bad("tumble", `the saucer moved ${went.toFixed(2)} px while tumbling`, c); }

		// ---- the beam
		if (c.beam && c.stun > EPS) this.bad("tumble", "the beam is on while the saucer tumbles", c);
		if (c.beam && c.waits) this.bad("beam", "the beam is on while it waits for the button to be let go", c);
		if (c.beam && !c.button && !p.button && !c.toggle_hold) this.bad("beam", "the beam is on with the button up", c);
		// The beam went off somewhere inside this frame, at its first step at the earliest: in a
		// frame of eight steps that is a tenth of a second before the frame was drawn.
		if (p.beam && !c.beam) this.beamOffAt = Math.min(c.elapsed, p.elapsed + TICK);
		if (!p.beam && c.beam) {
			this.count("beam relights no sooner than 0.35 s");
			if (this.beamOffAt !== null && c.elapsed - this.beamOffAt < D.relight - tol) this.bad("flashes", `the beam came back within ${(c.elapsed - this.beamOffAt).toFixed(3)} s of going off`, c);
		}
		if (c.humming !== undefined && c.humming !== c.beam && p.beam === c.beam && p.humming !== c.humming) this.bad("sound", `the hum is ${c.humming ? "on" : "off"} with the beam ${c.beam ? "on" : "off"}`, c);

		// ---- what the beam pulls
		this.cargo(p, c, dt, had, has, heard, words, caught, sfx);

		// ---- the dog
		if (heard("bark")) {
			this.count("dog barks"); this.event(c, "bark");
			if (c.hour < D.dogFrom) this.bad("dog", `a bark at hour ${c.hour}`, c);
			if (c.elapsed - this.lastBark < D.dogRest + D.barkTime - dt - tol) this.bad("dog", `two barks ${(c.elapsed - this.lastBark).toFixed(2)} s apart`, c);
			if (Math.abs(c.x - D.dogX) >= D.dogRadius + EPS) this.bad("dog", `a bark with the beam ${Math.abs(c.x - D.dogX).toFixed(1)} px from the kennel`, c);
			if (p.bark < D.barkTime - dt - tol) this.bad("dog", `a bark after ${p.bark.toFixed(2)} s of beam, the design says ${D.barkTime}`, c);
			if (!words.includes("WOOF")) this.bad("words", 'a bark without "WOOF"', c);
			if (["sleep", "lamp"].includes(p.farmer) && c.farmer !== "shadow") this.bad("dog", `the farmer was at ${p.farmer} when the dog barked and is at ${c.farmer}, not at the shadow`, c);
			this.lastBark = c.elapsed; this.barkAt = c.elapsed;
		}
		if (c.bark > p.bark + EPS) {
			this.count("bark fills only by a lit beam near a sleeping dog");
			const dog = c.items.find((d) => d.kind === "dog");
			if (!(p.beam || c.beam || c.caught > p.caught) || Math.abs(c.x - D.dogX) >= D.dogRadius + EPS || !dog) this.bad("dog", "the bark filled with no lit beam by the kennel", c);
		}

		// ---- the words: on the screen, under the top strip; which ones cover each other
		for (const w of c.popups) {
			this.count("words on screen");
			const name = w.text.replace(/\d+/g, "N");
			if (w.x < -0.5 || w.x + w.w > 320.5) this.count(`"${name}" runs off the side`);
			if (w.y < 12 - 0.5) this.count(`"${name}" rises over the top strip`);
			if (w.y + w.h > 180.5) this.count(`"${name}" runs off the bottom`);
		}
		for (let i = 0; i < c.popups.length; i++) for (let j = i + 1; j < c.popups.length; j++) {
			const a = c.popups[i], b = c.popups[j];
			const ox = Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x), oy = Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y);
			if (ox > 2 && oy > 2) {
				const key = [a.text.replace(/\d+/g, "N"), b.text.replace(/\d+/g, "N")].sort().join(" + ");
				if (!this.overlaps[key]) this.event(c, "words overlap", { words: key });
				this.overlaps[key] = (this.overlaps[key] || 0) + dt;
			}
		}
		// "LET GO" comes at once when the tumble is over, floats up and fades, and comes again
		// every two seconds for as long as the button stays down: the screen is never bare for
		// longer than that.
		if (c.waits && c.stun === 0 && !(p.waits && p.stun === 0)) { this.waitFrom = c.elapsed; this.lastLetGo = null; }
		if (words.includes("LET GO")) this.lastLetGo = c.elapsed;
		if (c.waits && c.stun === 0 && p.waits && p.stun === 0) {
			this.count('"LET GO" while the beam waits');
			const bare = c.elapsed - (this.lastLetGo === null ? this.waitFrom : this.lastLetGo);
			if (bare > (this.lastLetGo === null ? 0.2 : D.letGoEvery + 0.2)) this.bad("words", `the beam waits for the button to be let go and no "LET GO" has shown for ${bare.toFixed(1)} s`, c);
		}
		// The press that started the night (or closed the menu) and is still down: a tap is
		// never told anything; a press that stays down is told after half a second.
		const held = c.beam_blocked && c.button;
		if (held && !(p.beam_blocked && p.button)) this.heldFrom = p.elapsed;
		if (held && c.elapsed - this.heldFrom > D.letGoAfter + D.letGoEvery + 0.3 && (this.lastLetGo === null || this.lastLetGo === undefined || c.elapsed - this.lastLetGo > D.letGoEvery + 0.2)) this.bad("words", 'a start press stays down and no "LET GO" shows', c);
		// "LET GO" is never said to somebody who is not holding on.
		if ((c.waits && c.stun === 0) || (held && c.elapsed - this.heldFrom >= D.letGoAfter - TICK - EPS)) this.askedFor = c.elapsed;
		if (words.includes("LET GO")) { this.count('"LET GO" only for a button that stays down'); if (this.askedFor === undefined || c.elapsed - this.askedFor > D.wordTime + 0.1) this.bad("words", '"LET GO" shows and nobody is holding a button the beam waits for', c); }
		this.prev = c;
	}

	start(c) {
		this.event(c, "start");
		this.lit = !!c.beam;
		// A night begins with its start press: if that is still down, it has been since 0.
		this.heldFrom = c.beam_blocked && c.button ? 0 : undefined;
		this.askedFor = undefined; this.lastLetGo = null; this.waitFrom = undefined;
		this.count("a night starts as the design says");
		if (c.lives !== D.lives) this.bad("start", `a night starts with ${c.lives} lives`, c);
		if (c.run_score !== 0 || c.haul !== 0 || c.caught !== 0) this.bad("start", `a night starts with score ${c.run_score}, haul ${c.haul}, catches ${c.caught}`, c);
		if (c.elapsed < 1) {
			if (Math.abs(c.x - D.startX) > D.speed * c.elapsed + 0.01) this.bad("start", `the saucer starts at ${c.x.toFixed(1)}`, c);
			const herd = c.items.filter((d) => d.kind === "calf" || d.kind === "cow");
			if (herd.length !== D.herd) this.bad("start", `${herd.length} calves and cows at the start, the design says about ${D.herd}`, c);
			if (!c.items.some((d) => d.kind === "calf" && Math.abs(d.x - D.startX) <= D.walk.calf * c.elapsed + 0.01)) this.bad("start", "no calf under the saucer at the start", c);
			if (!c.items.some((d) => d.kind === "scarecrow" && d.x === D.scarecrowX)) this.bad("start", "no scarecrow on the right", c);
			if (c.items.filter((d) => d.kind === "laundry").map((d) => d.x).join() !== D.laundryX.join()) this.bad("start", "the long johns are not on the line", c);
			if (c.items.some((d) => ["prize", "chicken", "dog"].includes(d.kind))) this.bad("start", "a prize cow, chicken or dog at midnight", c);
			if (c.farmer !== "sleep" || c.grandma !== "sleep") this.bad("start", `the night starts with the farmer at ${c.farmer} and grandma at ${c.grandma}`, c);
		}
		for (const who of ["farmer", "grandma"]) this.watch[who] = { state: c[who], min: 0, max: c.elapsed };
	}

	// One window: lamp, shadow, look, in order and for as long as the design says.
	watcher(who, p, c, dt, heard) {
		const w = this.watch[who], tol = TICK + EPS, hour = p.hour;
		if (c[who] === "shadow" && p[who] === "shadow") {
			this.count("the shadow counts down to the look");
			if (Math.abs((p[who + "_left"] - c[who + "_left"]) - dt) > EPS) this.bad("shadow", `${who}'s shadow lost ${(p[who + "_left"] - c[who + "_left"]).toFixed(3)} s in ${dt.toFixed(3)} s`, c);
		}
		if (c[who] === p[who]) return;
		const from = p[who], to = c[who];
		// How long the state that just ended lasted: between `shortest` and `longest`.
		const shortest = p.elapsed - w.max, longest = c.elapsed - w.min;
		const within = (lo, hi) => longest >= lo - tol && shortest <= hi + tol;
		const barked = heard("bark") > 0 || c.elapsed - this.barkAt < 2 * dt + tol;
		const legal = who === "farmer"
			? { sleep: ["lamp", "shadow"], lamp: ["shadow", "sleep"], shadow: ["look"], look: ["sleep", "angry"], angry: ["sleep"] }
			: { sleep: ["shadow"], shadow: ["look"], look: ["sleep", "angry"], angry: ["sleep"] };
		this.count(`${who}: ${from} to ${to}`);
		// A catch needs a tenth of a second of a look. A starved browser steps the game up to eight
		// times before it draws, and a frame that long can hold the whole look, unseen.
		const unseenLook = from === "shadow" && to === "angry" && dt >= D.catchGrace - tol;
		if (!(legal[from] || []).includes(to) && !unseenLook) this.bad("stages", `${who} went from ${from} to ${to}`, c);
		if (from === "sleep" && who === "farmer") {
			if (to === "shadow" && !barked) this.bad("stages", "the farmer's shadow came with no lamp and no bark", c);
			if (this.firstLamp === undefined) {
				this.firstLamp = c.elapsed; this.count("the first check comes no earlier than 6 s in");
				if (c.elapsed < D.firstLook - tol && !barked) this.bad("first check", `the first lamp came ${c.elapsed.toFixed(2)} s in`, c);
			} else if (!barked) {
				// Quiet between checks: by the hour he went to bed in; after a catch at least the tumble and the safety.
				const [lo, hi] = D.gap[w.hour === undefined ? hour : w.hour];
				this.count("gap between checks");
				if (!(longest >= lo - tol && shortest <= Math.max(hi, w.afterAngry ? D.stun + D.grace : 0) + tol)) this.bad("gap", `the farmer slept ${shortest.toFixed(2)}–${longest.toFixed(2)} s at hour ${w.hour}; the design says ${lo}–${hi}`, c);
			}
		}
		if (from === "sleep" && who === "grandma") {
			this.count("grandma looks out only from 02:00, after the farmer");
			if (c.hour < D.grandmaFrom) this.bad("grandma", `grandma's shadow at hour ${c.hour}`, c);
			const since = this.farmerLookEnd === null ? null : [p.elapsed - this.farmerLookEnd.max, c.elapsed - this.farmerLookEnd.min];
			if (!since || since[1] < D.partnerDelay[0] - tol || since[0] > D.partnerDelay[1] + tol) this.bad("grandma", `grandma's shadow came ${since ? since.map((x) => x.toFixed(2)).join("–") : "?"} s after the farmer's look; the design says ${D.partnerDelay.join("–")}`, c);
		}
		if (from === "lamp") {
			if (to === "sleep") { this.count("fake lamp"); this.event(c, "fake lamp"); if (hour < D.fakeFrom && c.hour < D.fakeFrom) this.bad("fake lamp", "a lamp went out at midnight; fakes start at 01:00", c); }
			this.count("lamp lasts 0.5–0.9 s");
			if (!barked && !within(D.lamp[0], D.lamp[1])) this.bad("lamp", `${who}'s lamp lasted ${shortest.toFixed(2)}–${longest.toFixed(2)} s`, c);
		}
		if (from === "shadow") {
			this.count("the shadow never lasts less than 0.6 s");
			if (longest < D.minWarning - EPS) this.bad("warning", `${who}'s shadow lasted at most ${longest.toFixed(3)} s`, c);
			const wants = [D.shadow[w.hour], D.shadow[Math.max(0, w.hour - 1)]];
			if (!wants.some((x) => within(x, x)) && !w.barked) this.bad("shadow", `${who}'s shadow lasted ${shortest.toFixed(2)}–${longest.toFixed(2)} s at hour ${w.hour}; the design says ${wants[0]}`, c);
			this.event(c, who + " looks");
		}
		if (from === "look") {
			const [lo, hi] = D.look[who];
			this.count(`${who}'s look lasts ${lo}–${hi} s`);
			if (to === "sleep") {
				if (!within(lo, hi)) this.bad("look", `${who}'s look lasted ${shortest.toFixed(2)}–${longest.toFixed(2)} s`, c);
				this.count('a look without a catch ends in "Hm."');
				if (!c.popups.some((x) => x.text === "Hm.")) this.bad("words", `${who}'s look ended without "Hm."`, c);
				if (!heard("hm") || !heard("shutters")) this.bad("sound", `${who}'s look ended without the murmur and the shutters`, c);
				if (who === "farmer") this.farmerLookEnd = { min: p.elapsed, max: c.elapsed };
			// (The least the look can have lasted: it began and the catch came somewhere inside two frames.)
			} else if (shortest > hi + tol) this.bad("look", `${who} caught the saucer at least ${shortest.toFixed(2)} s into a look of at most ${hi} s`, c);
		}
		if (from === "angry") { this.count("angry for a second"); if (!within(D.angry, D.angry)) this.bad("angry", `${who} stayed angry ${shortest.toFixed(2)}–${longest.toFixed(2)} s`, c); }
		if (to === "lamp" && !heard("lamp")) this.bad("sound", "a lamp without its click", c);
		if (to === "shadow" && !heard("shutters")) this.bad("sound", "a shadow without the shutters", c);
		this.watch[who] = { state: to, min: p.elapsed, max: c.elapsed, hour: c.hour, barked: to === "shadow" && barked, afterAngry: from === "angry" };
	}

	catch(p, c, dt, heard, words, sfx) {
		const tol = TICK + EPS;
		const who = c.farmer === "angry" && p.farmer !== "angry" ? "farmer" : c.grandma === "angry" && p.grandma !== "angry" ? "grandma" : null;
		this.count("catch"); this.event(c, "caught", { by: who, left: c.lives });
		if (!who) { this.bad("catch", `a life went with the farmer at ${c.farmer} and grandma at ${c.grandma}`, c); return; }
		const w = this.watch[who]; // already "angry": its look began before
		this.count("a catch needs the beam lit in front of a look");
		// A press in the middle of a look lights the beam and is caught in the same step.
		if (!p.beam && !p.button && !c.button) this.bad("catch", "caught with the beam off and the button up", c);
		if (p[who] !== "look" && dt < D.catchGrace) this.bad("catch", `${who} caught straight from ${p[who]}`, c);
		this.count("no catch during the safety after a catch");
		if (p.grace > dt + EPS) this.bad("grace", `caught with ${p.grace.toFixed(2)} s of safety left`, c);
		this.count("the first 0.1 s of a look never catches");
		if (this.lookFrom && this.lookFrom[who] !== undefined && c.elapsed - this.lookFrom[who].min < D.catchGrace - EPS) this.bad("catch grace", `caught ${(c.elapsed - this.lookFrom[who].min).toFixed(3)} s into the look`, c);
		this.count("after a catch: a second of tumble, then 1.5 s of safety");
		{
			if (c.stun < D.stun - dt - EPS || c.stun > D.stun + EPS) this.bad("tumble", `${c.stun.toFixed(2)} s of tumble after a catch, the design says ${D.stun}`, c);
			if (c.grace < D.stun + D.grace - dt - EPS || c.grace > D.stun + D.grace + EPS) this.bad("grace", `${c.grace.toFixed(2)} s before the next catch can come, the design says ${D.stun + D.grace}`, c);
		}
		if (c.beam) this.bad("catch", "the beam is still on after a catch", c);
		if (c.items.some((d) => d.held)) this.bad("catch", "something is still held after a catch", c);
		if (c.button && !c.waits) this.bad("catch", "the button is down after a catch and the beam does not wait for it to be let go", c);
		// The first catch of a night says why; later ones name the highest thing in the beam and how far it had got.
		const stamp = words.find((x) => x.startsWith("CAUGHT – "));
		this.count("the stamp names the cargo");
		// (What went aboard in this very step is no longer in the beam.)
		const still = new Set(c.items.map((d) => d.id));
		const held = p.items.filter((d) => d.held && still.has(d.id)).sort((a, b) => b.p - a.p)[0];
		if (!stamp) this.bad("words", "a catch without its stamp", c);
		else if (c.caught === 1) {
			const why = `CAUGHT – ${who === "farmer" ? "HE" : "SHE"} SAW THE BEAM`;
			if (stamp !== why) this.bad("words", `the first catch says "${stamp}", not "${why}"`, c);
		}
		else if (!held) {
			// In a long frame something can walk into the beam, rise a little, be named by the stamp
			// and sink back, all unseen: no further than the beam lifts it in that time.
			const m = /^CAUGHT – (.+) AT (\d+)%$/.exec(stamp);
			const kind = m && Object.keys(D.cargoWord).find((k) => D.cargoWord[k] === m[1]);
			const unseen = kind && dt > tol && +m[2] <= Math.ceil(dt / D.lift[kind] * 100);
			if (stamp !== "CAUGHT – EMPTY BEAM" && !c.items.some((d) => d.p > 0) && !unseen) this.bad("words", `the stamp says "${stamp}" for an empty beam`, c);
		}
		else {
			const m = /^CAUGHT – (.+) AT (\d+)%$/.exec(stamp);
			const lo = Math.floor(held.p * 100 - 0.5), hi = Math.floor((held.p + dt / D.lift[held.kind]) * 100 + 0.5);
			const others = p.items.filter((d) => d.held).map((d) => D.cargoWord[d.kind]);
			if (!m || !others.includes(m[1]) || +m[2] < lo - 1 || +m[2] > hi + 1) this.bad("words", `the stamp says "${stamp}"; the highest in the beam was a ${held.kind} at ${(held.p * 100).toFixed(0)}%`, c);
		}
		if (!heard("slipper")) this.bad("sound", "a catch without the slipper", c, { sfx });
		this.holdCows = 0; // a hold ended by a catch pays no bonus
	}

	cargo(p, c, dt, had, has, heard, words, caught, sfx) {
		const tol = TICK + EPS;
		const looking = (s) => s.farmer === "look" || s.grandma === "look";
		const heldBefore = p.items.filter((d) => d.held), heldNow = c.items.filter((d) => d.held);
		if (!p.beam && c.beam) this.holdCows = 0;
		// ---- arrivals
		for (const d of c.items) {
			if (had.has(d.id)) continue;
			this.count(`${d.kind} arrives`);
			if (d.value !== D.points[d.kind]) this.bad("cast", `a ${d.kind} worth ${d.value}, the design says ${D.points[d.kind]}`, c);
			if (d.kind === "prize") {
				if (c.hour < D.prizeFrom) this.bad("cast", `the prize cow at hour ${c.hour}`, c);
				if (p.items.some((x) => x.kind === "prize" && has.has(x.id))) this.bad("cast", "a second prize cow", c);
				if (Math.abs(d.x - D.prizeAt[0]) > D.walk.prize * dt + 0.01) this.bad("cast", `the prize cow came out at x ${d.x.toFixed(1)}, not from behind the house`, c);
			} else {
				if (d.kind === "chicken" && c.hour < D.chickenFrom) this.bad("cast", `a chicken at hour ${c.hour}`, c);
				if (d.kind === "dog") { if (c.hour < D.dogFrom) this.bad("cast", `the dog at hour ${c.hour}`, c); if (this.dogSeen) this.bad("cast", "a second dog", c); this.dogSeen = true; }
				if (["scarecrow", "laundry"].includes(d.kind)) this.bad("cast", `a new ${d.kind} appeared`, c);
				if (Math.abs(d.x - D.entryX) > D.walk[d.kind] * dt + 0.01) this.bad("cast", `a ${d.kind} appeared at x ${d.x.toFixed(1)}, not walking in from the right`, c);
			}
			// First seen after a long frame, it may have had the beam on it for all but one step.
			if (d.p > (dt - TICK) / D.lift[d.kind] + EPS || (d.held && dt <= tol)) this.bad("cast", `a ${d.kind} arrived in mid-air`, c);
		}
		this.count("about four cows, at most two chickens");
		if (c.items.filter((d) => d.kind === "calf" || d.kind === "cow").length > D.herd) this.bad("cast", "more than four calves and cows on the field", c);
		if (c.items.filter((d) => d.kind === "chicken").length > D.chickenMax) this.bad("cast", "more than two chickens", c);

		// ---- what reached the saucer
		let points = [0], aboard = 0, cowsUp = 0;
		for (const d of p.items) {
			if (has.has(d.id)) continue;
			aboard += 1;
			this.count(`${d.kind} aboard`);
			const share = Math.max(1, heldBefore.length);
			if (!d.held && !(p.beam || c.beam)) this.bad("cargo", `a ${d.kind} left the field with the beam off`, c);
			if (d.p + dt / D.lift[d.kind] + dt * 2 < 1 - 0.02) this.bad("cargo", `a ${d.kind} went aboard from ${(d.p * 100).toFixed(0)}%`, c);
			if (dt <= TICK * 2.5 && d.p + (dt - TICK) / D.lift[d.kind] / share > 1 + 0.02) this.bad("cargo", `a ${d.kind} at ${(d.p * 100).toFixed(0)}% took another ${dt.toFixed(3)} s to go aboard`, c);
			const value = D.points[d.kind];
			// Double if a window warned and nobody looked at that moment: either side of the frame may be it.
			const lit = [...new Set([p.double, c.double])];
			points = points.flatMap((x) => lit.map((yes) => x + value * (yes ? D.lit : 1)));
			if (isCow(d.kind)) { cowsUp += 1; if (!heard("moo")) this.bad("sound", "a cow aboard without a moo", c, { sfx }); } else if (!heard("pop")) this.bad("sound", `a ${d.kind} aboard without a pop`, c, { sfx });
			const said = words.filter((x) => /^\+\d+$/.test(x) || x === "?");
			if (value === 0 ? !said.includes("?") : !said.some((x) => x === "+" + value || x === "+" + value * D.lit)) this.bad("words", `a ${d.kind} aboard and the words are ${JSON.stringify(said)}`, c);
			if (isCow(d.kind) && p.double && c.double) { this.count("a cow under a lit window scores double"); if (!words.includes("NERVES ×2")) this.bad("words", 'double points without "NERVES ×2"', c); if (!heard("nerves")) this.bad("sound", "double points without their sound", c, { sfx }); }
			this.event(c, "aboard", { what: d.kind, lit: p.double && c.double });
		}
		if (c.haul - p.haul !== aboard) this.bad("haul", `${aboard} left the field and the haul grew by ${c.haul - p.haul}`, c);
		this.holdCows += cowsUp;
		// ---- the bonus for two or more cows in one hold, paid on letting go
		let bonus = [0];
		if (p.beam && !c.beam && !caught) {
			const n = this.holdCows;
			this.holdCows = 0;
			if (n >= D.comboMin) {
				this.count("two cows in one hold pay a bonus"); this.event(c, "combo", { cows: n });
				bonus = [n];
				const word = n === 2 ? "DOUBLE MOO" : `${n}× MOO`;
				if (!words.includes(word)) this.bad("words", `${n} cows in one hold without "${word}"`, c);
				if (!heard("combo")) this.bad("sound", "a bonus without its sound", c, { sfx });
			} else { this.count("a hold with fewer than two cows pays no bonus"); if (words.some((x) => x.endsWith(" MOO")) && !p.popups.some((x) => x.text.endsWith(" MOO"))) this.bad("combo", `a bonus word after ${n} cow in the hold`, c); }
		}
		const gained = c.run_score - p.run_score;
		this.count("every point is accounted for");
		if (!points.some((x) => bonus.some((b) => x + b === gained))) this.bad("score", `the score grew by ${gained}; cargo gives ${[...new Set(points)].join(" or ")}, the bonus ${bonus[0]}`, c);
		this.pendingCombo = c.beam && this.holdCows >= D.comboMin ? this.holdCows : 0;

		// ---- rising, sinking, hanging, walking
		for (const d of c.items) {
			const was = had.get(d.id);
			if (d.p < 0 || d.p >= 1) this.bad("cargo", `a ${d.kind} at ${(d.p * 100).toFixed(1)}%`, c);
			const reach = D.beamHalf + d.half * (D.grab - 1);
			if (d.held) {
				this.count("held only under a lit beam");
				if (!c.beam) this.bad("cargo", `a ${d.kind} is held with the beam off`, c);
				if (Math.abs(d.x - c.x) > reach + 0.01) this.bad("cargo", `a ${d.kind} is held ${Math.abs(d.x - c.x).toFixed(1)} px from the beam's middle; it reaches ${reach.toFixed(1)}`, c);
			} else if (c.beam && p.beam && was && Math.abs(d.x - c.x) < reach - D.walk[d.kind] * dt - 0.05 && Math.abs(was.x - p.x) < reach - 0.05) {
				this.bad("cargo", `a ${d.kind} stands in the lit beam and is not held`, c);
			}
			if (!was) continue;
			const rose = d.p - was.p;
			if (was.held && d.held && heldBefore.length === heldNow.length && heldBefore.every((x) => has.has(x.id) && has.get(x.id).held)) {
				// The pull is shared: with two things in the beam each rises at half speed.
				this.count(heldNow.length > 1 ? "the beam's pull is shared" : "cargo rises by its lift time");
				const want = dt / D.lift[d.kind] / heldNow.length;
				if (Math.abs(rose - want) > 0.002 + want * 0.02) this.bad("lift", `a ${d.kind} rose ${(rose * 100).toFixed(2)}% in ${dt.toFixed(3)} s with ${heldNow.length} in the beam; the design says ${(want * 100).toFixed(2)}%`, c);
			} else if (!was.held && !d.held && was.p > 0 && !p.beam && !c.beam) {
				if (looking(p) && looking(c)) { this.count("cargo hangs still while anyone looks"); if (Math.abs(rose) > 0.0005) this.bad("hang", `a ${d.kind} moved ${(rose * 100).toFixed(2)}% while someone looked out`, c); }
				else if (!looking(p) && !looking(c)) { this.count("cargo sinks half the way in a second"); const want = -Math.min(was.p, D.sink * dt); if (Math.abs(rose - want) > 0.002) this.bad("sink", `a ${d.kind} sank ${(-rose * 100).toFixed(2)}% in ${dt.toFixed(3)} s; the design says ${(-want * 100).toFixed(2)}%`, c); }
			}
			// On the ground animals walk no faster than their kind; in the air and in the beam nothing walks.
			const walked = Math.abs(d.x - was.x);
			// (A frame longer than one step of the game may hide a landing: down, a step or two on the
			// grass, up again. The most it can have walked is its speed for all but one of those steps.)
			if (was.p > 0 || was.held) { if (d.p > 0 || d.held) { this.count("nothing walks in mid-air"); if (walked > 0.001 + D.walk[d.kind] * Math.max(0, dt - TICK)) this.bad("walk", `a ${d.kind} moved ${walked.toFixed(2)} px sideways in mid-air`, c); } }
			else if (walked > D.walk[d.kind] * dt + 0.01) this.bad("walk", `a ${d.kind} walked ${walked.toFixed(2)} px in ${dt.toFixed(3)} s`, c);
			if (d.p === 0 && !d.held) {
				const [lo, hi] = d.kind === "prize" ? D.prizeAt : D.pasture;
				if (isCow(d.kind) || d.kind === "chicken") { if (d.x < lo - 0.01 || (d.x > hi + 0.01 && d.x > was.x)) this.bad("walk", `a ${d.kind} is at x ${d.x.toFixed(1)}, outside ${lo}–${hi}`, c); }
			}
		}
	}

	// The night is over: `after` is the first state past it (the mission report, or the title).
	finish(after) {
		const p = this.prev;
		if (!p) return;
		this.count("the night ends for a reason");
		if (after.cause === "no_lives") {
			this.count("the last catch is played out");
			const at = this.events.filter((e) => e.kind === "caught").pop();
			if (!at || p.lives !== 0 || p.stun > 9 * TICK) this.bad("end", `the report came ${p.stun.toFixed(2)} s before the last tumble was over`, p);
		}
		const want = p.lives === 0 || (after.cause === "no_lives") ? "no_lives" : p.elapsed >= this.cap - 9 * TICK ? "dawn" : "idle";
		this.cause = after.cause; this.score = after.score;
		if (after.screen === "play") return; // stopped by the scenario, not by the game
		if (after.cause !== want && !(want === "idle" && after.cause === "")) this.bad("end", `the night ended by "${after.cause}" at ${p.elapsed.toFixed(2)} s of ${this.cap} with ${p.lives} lives`, p);
		if (after.cause === "dawn" || after.cause === "no_lives") {
			this.count("the report shows the night's score");
			// A hold still on when the rooster crows is paid; the last frames before it may hold a cow more.
			const most = p.run_score + (after.cause === "dawn" ? this.pendingCombo + 12 : 0);
			if (after.score < p.run_score || after.score > most) this.bad("end", `the report says ${after.score}; the night's last frame had ${p.run_score}`, p);
			if (after.caught_total !== undefined && after.caught_total < p.caught) this.bad("end", `the report counts ${after.caught_total} catches, the night had ${p.caught}`, p);
		}
		this.event(p, "end", { cause: after.cause, score: after.score });
	}

	// One line for the log.
	summary() {
		const n = (k) => this.events.filter((e) => e.kind === k).length;
		const fps = this.fps.length ? Math.round(this.fps.reduce((a, b) => a + b, 0) / this.fps.length) : 0;
		return { frames: this.frames, score: this.score, cause: this.cause, aboard: n("aboard"), caught: n("caught"), combos: n("combo"), fakes: n("fake lamp"), barks: n("bark"), fps, longest_frame_ms: Math.round(this.maxDt * 1000) };
	}
}

// ---------------------------------------------------------------- hands
// What presses: a keyboard, two thumbs on a phone, or a gamepad. All take a direction (-1, 0, 1)
// and whether the button is down.
function keyboardHands(s, keys = { left: "ArrowLeft", right: "ArrowRight", beam: "Space" }) {
	const held = new Set();
	const set = async (name, down) => {
		if (down === held.has(name)) return;
		if (down) { held.add(name); await s.page.keyboard.down(keys[name]); } else { held.delete(name); await s.page.keyboard.up(keys[name]); }
	};
	return {
		async hold(x, beam) { await set("left", x < 0); await set("right", x > 0); await set("beam", beam); },
		async letGo() { for (const n of [...held]) await set(n, false); },
	};
}

// Left thumb drags the stick, right thumb presses BEAM (web/shell.src.html). Chromium only.
async function touchHands(s) {
	const at = await s.page.evaluate(() => {
		const mid = (id) => { const r = document.getElementById(id).getBoundingClientRect(); return { x: Math.round(r.x + r.width / 2), y: Math.round(r.y + r.height / 2) }; };
		return { stick: mid("stick"), beam: mid("bbtn") };
	});
	const left = { ...at.stick, id: 2 }, right = { ...at.beam, id: 1 };
	let dir = 0, stick = false, button = false;
	const points = () => [...(stick ? [{ ...left, x: left.x + dir * 50 }] : []), ...(button ? [right] : [])];
	return {
		async hold(x, beam) {
			if (x !== dir || (x !== 0) !== stick) {
				if (x !== 0 && !stick) { stick = true; dir = 0; await s.touches("touchStart", points()); dir = x; await s.touches("touchMove", points()); }
				else if (x === 0 && stick) { stick = false; dir = 0; await s.touches(button ? "touchEnd" : "touchEnd", points()); }
				else if (x !== 0) { dir = x; await s.touches("touchMove", points()); }
			}
			if (beam !== button) { button = beam; await s.touches(beam ? "touchStart" : "touchEnd", points()); }
		},
		async letGo() {
			const down = stick || button; stick = false; button = false; dir = 0;
			if (down) await s.touches("touchEnd", []); // no finger down: Chromium calls lifting one an error
		},
	};
}

// A gamepad the page believes in: put in place with PAD_INIT before the game loads.
const PAD_INIT = () => {
	const pads = [0, 1].map((index) => ({ id: "Stand-in pad (STANDARD GAMEPAD)", index, connected: false, mapping: "standard", timestamp: 0,
		axes: [0, 0, 0, 0], buttons: Array.from({ length: 17 }, () => ({ pressed: false, touched: false, value: 0 })), vibrationActuator: null }));
	navigator.getGamepads = () => [...pads.map((p) => (p.connected ? p : null)), null, null];
	window.__pad = {
		plug(yes, index = 0) {
			const pad = pads[index];
			pad.connected = yes;
			const e = new Event(yes ? "gamepadconnected" : "gamepaddisconnected"); e.gamepad = pad; window.dispatchEvent(e);
		},
		set(axes, buttons, index = 0) {
			const pad = pads[index];
			pad.timestamp = performance.now();
			if (axes) pad.axes = axes.concat([0, 0]).slice(0, 4);
			for (let i = 0; i < pad.buttons.length; i++) { const on = (buttons || []).includes(i); pad.buttons[i] = { pressed: on, touched: on, value: on ? 1 : 0 }; }
		},
	};
};
// how: "stick" or "dpad"; button: which one is the beam (0 = A, 1 = B, 2 = X, 3 = Y, 4 = L1, 5 = R1, 9 = Start).
function padHands(s, how = "stick", button = 0, index = 0) {
	let last = "";
	const send = (x, y, buttons) => s.page.evaluate(([a, b, i]) => window.__pad.set(a, b, i), [how === "stick" ? [x, y] : [0, 0], buttons, index]);
	return {
		async hold(x, beam, y = 0) {
			const key = `${x},${y},${beam}`;
			if (key === last) return;
			last = key;
			const buttons = beam ? [button] : [];
			if (how === "dpad") { if (y < 0) buttons.push(12); if (y > 0) buttons.push(13); if (x < 0) buttons.push(14); if (x > 0) buttons.push(15); }
			await send(x, y, buttons);
		},
		async letGo() { last = ""; await send(0, 0, []); },
	};
}

// ---------------------------------------------------------------- manners
// react: ms before what happens on screen reaches the hands. think: ms between changes of mind.
// lets_go: at the "lamp", at the "shadow", "late" (rides the shadow as long as the reaction
// allows), or "never". after_catch: ms the button stays down after a catch before the player
// understands "LET GO". wants: what the beam is for. slip: share of warnings the player misses.
// The people of tools/humans.json (web_humans.cjs) add: knows_after, catches before the player
// connects the window with them; slip_far, how much more is missed at the far end of the field;
// "by_eye", rides the seen shadow for `ride` ms and never looks at the game's own countdown;
// taps, [down, up] ms of one who never holds. direct(state) presses by a scenario's own script.
const MANNERS = {
	novice: { react: 500, think: 600, lets_go: "shadow", after_catch: 2500, wants: "nearest", slip: 0.25 },
	casual: { react: 350, think: 350, lets_go: "shadow", after_catch: 900, wants: "cows", slip: 0.08 },
	skilled: { react: 200, think: 150, lets_go: "late", after_catch: 300, wants: "best", slip: 0 },
	cautious: { react: 450, think: 500, lets_go: "lamp", after_catch: 600, wants: "cows", slip: 0 },
	reckless: { react: 300, think: 300, lets_go: "never", after_catch: 400, wants: "cows", slip: 1 },
	glutton: { react: 300, think: 300, lets_go: "shadow", after_catch: 600, wants: "junk", slip: 0.05 },
	masher: { react: 300, think: 400, random: true },
};

function mulberry(a) { return () => { a |= 0; a = (a + 0x6d2b79f5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }

// Plays the night on screen until it ends (or `opts.until(state)` says stop, or `opts.seconds`
// pass). Returns the referee with the night's story. `opts.hands` presses; `opts.onEvent(event,
// state)` is called for catches, hours and the like so a scenario can take a picture.
// `opts.speed`: how many times faster than life the game's clock runs (the hands keep up).
// `opts.reads`: ms the player looks at the screen before touching anything.
async function play(s, manner, opts = {}) {
	const m = typeof manner === "string" ? MANNERS[manner] : manner;
	const hands = opts.hands || keyboardHands(s);
	const rng = mulberry(opts.seed || 1);
	const k = opts.speed || 1;
	const first = await s.state();
	const referee = opts.referee || new Referee(first.cap || first.run_cap);
	const past = [];
	referee.kept = [];
	const take = (f) => { referee.feed(f); if (process.env.FRAMES) referee.kept.push(f); };
	let dir = 0, beam = false, thinkAt = 0, told = 0, drainAt = 0, target = null, blind = false, warnedBy = "", holdUntil = 0, caughtSeen = first.caught || 0, mash = [0, false], wasLit = false, rideUntil = 0, tapAt = 0, tapDown = false;
	const t0 = Date.now(), endAt = t0 + (opts.seconds || 200) * 1000;
	await s.record(true);
	if (k !== 1) await s.speed(k);
	let st = first;
	while (Date.now() < endAt) {
		st = await s.state();
		const now = Date.now();
		if (st.screen !== "play" || st.demo || (opts.until && opts.until(st))) break;
		if (st.menu) { await sleep(50); continue; }
		past.push({ t: now, st });
		while (past.length > 2 && past[1].t <= now - m.react / k) past.shift();
		const seen = past[0].st; // what the player has taken in by now
		if (now >= drainAt) {
			drainAt = now + 400;
			for (const f of await s.frames()) take(f);
			for (; told < referee.events.length; told++) if (opts.onEvent) await opts.onEvent(referee.events[told], st);
		}
		if (now < t0 + (opts.reads || 0) / k) { await hands.hold(0, false); await sleep(22); continue; }
		if (m.direct) { const c = m.direct(st); await hands.hold(c.dir, c.beam); await sleep(22); continue; }
		if (m.random) {
			if (now >= thinkAt) { thinkAt = now + m.think * (0.3 + 1.4 * rng()) / k; mash = [Math.floor(rng() * 3) - 1, rng() < 0.6]; }
			await hands.hold(mash[0], mash[1]);
			await sleep(22);
			continue;
		}
		// ---- the windows: what the player has seen of them
		const warn = [seen.farmer, seen.grandma];
		const lit = warn.some((w) => w === "lamp" || w === "shadow" || w === "look");
		const key = warn.join();
		if (key !== warnedBy) { // each new warning is noticed or missed once
			if (lit && (m.slip_far === undefined || !wasLit)) blind = rng() < m.slip + (m.slip_far || 0) * Math.min(Math.abs(seen.x - 45) / 255, 1);
			if (m.ride && key.includes("shadow") && !warnedBy.includes("shadow")) rideUntil = now + (m.ride[0] + (m.ride[1] - m.ride[0]) * rng()) / k;
			warnedBy = key; wasLit = lit;
		}
		const knows = (seen.caught || 0) >= (m.knows_after || 0);
		let danger = m.knows_after < 99 && knows && warn.includes("look"); // nobody who knows lights up in front of a face
		if (!blind && knows) {
			if (m.lets_go === "lamp") danger = lit;
			else if (m.lets_go === "shadow") danger = warn.some((w) => w === "shadow" || w === "look");
			else if (m.lets_go === "late") {
				// Hold on through the shadow until the look is one reaction (and a little) away.
				const margin = (m.react + 120) / 1000;
				danger = warn.includes("look") || (seen.farmer === "shadow" && seen.farmer_left < margin) || (seen.grandma === "shadow" && seen.grandma_left < margin);
			} else if (m.lets_go === "by_eye") danger = warn.includes("look") || (warn.includes("shadow") && now >= rideUntil);
		}
		// ---- a catch: the button stays down until "LET GO" sinks in
		if (seen.caught > caughtSeen) { caughtSeen = seen.caught; holdUntil = now + m.after_catch / k; }
		// ---- where to fly and when to hold
		if (now >= thinkAt) {
			thinkAt = now + m.think * (0.7 + 0.6 * rng()) / k;
			target = choose(seen, st, m, target);
		}
		const t = target && (st.items || []).find((d) => d.id === target);
		const reach = t ? D.beamHalf + t.half * (D.grab - 1) - 2 : 0;
		const over = t && Math.abs(t.x - st.x) <= reach;
		if (now < holdUntil) { beam = true; dir = 0; }
		else if (danger) { beam = false; dir = 0; }
		else if (st.waits) { beam = false; }
		else if (over) { beam = true; dir = 0; }
		else if (t) { beam = (st.items || []).some((d) => d.held && d.p > 0.5 && isCow(d.kind)); dir = beam ? 0 : Math.sign(t.x - st.x); }
		else { beam = false; dir = 0; }
		if (m.taps && beam) {
			if (now >= tapAt) { tapDown = !tapDown; tapAt = now + m.taps[tapDown ? 0 : 1] / k; }
			beam = tapDown;
		}
		await hands.hold(dir, beam);
		await sleep(22);
	}
	await hands.letGo();
	if (k !== 1) await s.speed(1);
	await sleep(120);
	for (const f of await s.frames()) take(f);
	referee.finish(await s.state());
	if (opts.onEvent) for (; told < referee.events.length; told++) await opts.onEvent(referee.events[told], st);
	await s.record(false);
	referee.wallSeconds = (Date.now() - t0) / 1000;
	return referee;
}

// What to go for: something already half-way up, else the best by the player's taste.
function choose(seen, now, m, current) {
	const items = seen.items || [];
	const rising = items.filter((d) => d.p > 0.05 && (m.wants === "junk" || isCow(d.kind) || m.wants === "nearest")).sort((a, b) => b.p - a.p)[0];
	if (rising) return rising.id;
	let best = null, bestScore = -Infinity;
	for (const d of items) {
		if (d.x > 318) continue; // still walking in
		const far = Math.abs(d.x - now.x);
		let score;
		if (m.wants === "nearest") score = -far;
		else if (m.wants === "junk") score = (isCow(d.kind) ? 0 : 60) - far;
		else if (m.wants === "best") score = isCow(d.kind) ? d.value * 40 / D.lift[d.kind] - far * 0.5 : -Infinity;
		else score = isCow(d.kind) ? -far : -Infinity;
		if (d.id === current) score += 15; // a mind once made up stays a while
		if (score > bestScore) { bestScore = score; best = d.id; }
	}
	return best;
}

// The referee's verdict as checks: nothing broken, and the rules that must have had something to judge.
function verdict(s, referee, label, must = []) {
	const sum = referee.summary();
	s.info(`${label}: ${JSON.stringify(sum)}`);
	const kinds = {};
	for (const b of referee.broken) kinds[b.rule] = (kinds[b.rule] || 0) + 1;
	s.check(referee.broken.length === 0, `${label}: every frame follows the design (${referee.frames} frames)`, referee.broken.length ? { kinds, first: referee.broken.slice(0, 4) } : undefined);
	for (const rule of must) s.check((referee.seen[rule] || 0) > 0, `${label}: the referee met "${rule}"`, referee.seen[rule] || 0);
	const strays = Object.keys(referee.seen).filter((x) => / runs off | rises over /.test(x));
	if (strays.length) s.info(`${label}: words off the field`, Object.fromEntries(strays.map((x) => [x, referee.seen[x]])));
	const over = Object.entries(referee.overlaps).filter(([, t]) => t > 0.15).map(([x, t]) => `${x} (${t.toFixed(1)} s)`);
	if (over.length) s.info(`${label}: words over each other`, over);
	return sum;
}

// ---------------------------------------------------------------- scenarios
const NIGHTS = 3;
const night = (manner, cap, hands, more = {}) => async (open) => {
	const { boothCfg } = require("./web_play.cjs"); // asked for here: that file loads this one
	const must = more.must || [];
	// A rule that lives late in the night needs a pilot who lasts that long. One caught three times
	// before it had anything to show is no fault of the game: that pilot gets another night, three
	// at most. Every night's frames are judged; a night that reached dawn without the rule fails.
	for (let go = 1; ; go++) {
		const s = await open({ files: { "booth.cfg": boothCfg({ run_cap: cap }) }, ...(more.open || {}) });
		await s.start();
		let shots = 0;
		// SHOOT=combo,caught takes a picture at those events too.
		const shoot = [...(more.shoot || []), ...(process.env.SHOOT ? process.env.SHOOT.split(",") : [])];
		const onEvent = async (ev) => { if (shoot.includes(ev.kind) && shots < 8) { shots += 1; await s.shot(`${ev.kind.replace(/ /g, "-")}-${String(ev.words || ev.what || ev.by || "").replace(/[^A-Za-z0-9]+/g, "-")}`); } };
		const referee = await play(s, manner, { seed: (more.seed || 7) + go - 1, hands: hands ? await hands(s) : undefined, speed: more.speed, seconds: cap + 40, onEvent, reads: more.reads });
		const again = anotherNight(referee, must, go);
		verdict(s, referee, `${manner} ${cap} s`, again ? [] : must);
		if (again) s.info(`${manner} ${cap} s: caught three times before ${JSON.stringify(unmet(referee, must))} had anything to show; night ${go + 1} of ${NIGHTS}`);
		if (process.env.STORY) console.log(JSON.stringify(referee.events));
		await s.close();
		if (!again) return referee;
	}
};
const unmet = (referee, must) => must.filter((rule) => !(referee.seen[rule] > 0));
const anotherNight = (referee, must, go) => go < NIGHTS && referee.cause === "no_lives" && unmet(referee, must).length > 0;

const SCENARIOS = {
	// One whole night by each kind of player, every frame against the design.
	referee_novice: night("novice", 60),
	referee_casual: night("casual", 90, null, { shoot: ["words overlap"], must: ["the shadow never lasts less than 0.6 s", "every point is accounted for", "clock follows the night"] }),
	referee_skilled: night("skilled", 90, null, { must: ["cargo hangs still while anyone looks", "cargo sinks half the way in a second", "beam relights no sooner than 0.35 s"] }),
	referee_cautious: night("cautious", 60),
	referee_reckless: night("reckless", 90, null, { must: ["catch", "after a catch: a second of tumble, then 1.5 s of safety", "the stamp names the cargo"] }),
	referee_glutton: night("glutton", 120, null, { seed: 3 }),
	referee_masher: night("masher", 60),
	// A visitor who reads the screen for five seconds first: the calf must still be there.
	referee_reader: night("casual", 60, null, { seed: 5, reads: 5000, must: ["the first calf waits for the first beam"] }),
	// The longest night, which is where the dog, grandma and the fast farmer live.
	referee_long: night("skilled", 150, null, { seed: 11, must: ["grandma looks out only from 02:00, after the farmer", "dog arrives"] }),
};

module.exports = { D, Referee, MANNERS, play, verdict, anotherNight, keyboardHands, touchHands, padHands, PAD_INIT, SCENARIOS, LONG: [] };
