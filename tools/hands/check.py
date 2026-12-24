#!/usr/bin/env python3
"""Plays the exported Moo.app or Moo.exe like a booth visitor: real key events, a virtual gamepad
that is plugged in and out and a virtual second monitor (both Windows only). The game runs with
--qa and writes what it is doing to qa.jsonl; every step checks that.

It takes over the screen, the keyboard and the displays, so it refuses to run anywhere but on a
throwaway CI machine (.github/workflows/stand-ins.yml).

Usage: check.py <path to the game> <out dir> <monitor> [scenario ...]
  <monitor> on Windows: the instance id of the virtual display device, switched off; on a Mac: -
"""
import json
import os
import subprocess
import sys
import threading
import time

if os.environ.get("CI") != "true":
    sys.exit("check.py takes over the screen and keyboard: CI machines only")

WIN = sys.platform == "win32"
GAME, OUT, MONITOR = sys.argv[1], sys.argv[2], sys.argv[3]
DATA = os.path.join(os.environ["APPDATA"], "Godot", "app_userdata", "Moo") if WIN else \
    os.path.expanduser("~/Library/Application Support/Godot/app_userdata/Moo")
QA = os.path.join(DATA, "qa.jsonl")
RUN_CAP, SCREEN = 4, 5  # OperatorMenu.Item
COWS = ("calf", "cow", "prize")
os.makedirs(OUT, exist_ok=True)
failures = 0
shots = 0
trails = 0


# The hands must not be slower than a person's: on a machine that draws the game without a
# graphics card every core is busy, and a script that asks for 0.09 s can get a whole second.
# They run above the game's priority, and every wait says how late it came back.
late = 0.0


def nap(seconds):
    global late
    t = time.perf_counter()
    time.sleep(seconds)
    late = max(late, time.perf_counter() - t - seconds)


def lateness(label):
    global late
    print("      %s: the hands were at most %.2f s late" % (label, late), flush=True)
    late = 0.0


if WIN:
    try:
        import psutil
        psutil.Process().nice(psutil.HIGH_PRIORITY_CLASS)
    except Exception as e:  # the checks still run, only less exactly
        print("      priority not raised:", e, flush=True)


def check(ok, what, detail=""):
    global failures
    print(("PASS " if ok else "FAIL ") + what, detail if detail != "" else "", flush=True)
    failures += not ok
    if not ok:
        trail()
    return ok


TRAIL = ("screen", "cause", "elapsed", "x", "move_x", "button", "beam", "run_score", "lives", "menu", "item", "focused",
         "screens", "window", "window_screen", "board", "pads", "fps", "quit_asked")


def trail():
    """Beside the screenshots: the game's own account of the minutes before a check failed, ten
    lines a second, so a failure can be told from a slow machine without running it again."""
    global trails
    trails += 1
    try:
        with open(QA, "rb") as f:
            f.seek(0, 2)
            f.seek(max(0, f.tell() - 3000000))
            lines = f.read().decode("utf-8", "replace").split("\n")[1:]
        with open(os.path.join(OUT, "fail-%02d.trail.txt" % trails), "w", encoding="utf-8") as out:
            for line in lines:
                try:
                    st = json.loads(line)
                except ValueError:
                    continue
                out.write(json.dumps({k: st[k] for k in TRAIL if k in st}) + "\n")
    except OSError as e:
        print("      no trail:", e, flush=True)


# --- keyboard ---------------------------------------------------------------------------------
if WIN:
    import ctypes
    VK = dict(space=0x20, enter=0x0D, esc=0x1B, left=0x25, up=0x26, right=0x27, down=0x28, alt=0x12, f4=0x73)

    def key(name, down):
        vk = VK[name]
        flags = (0 if down else 2) | (1 if name in ("left", "up", "right", "down") else 0)
        ctypes.windll.user32.keybd_event(vk, ctypes.windll.user32.MapVirtualKeyW(vk, 0), flags, 0)
else:
    import Quartz
    CODE = dict(space=49, enter=36, esc=53, left=123, right=124, down=125, up=126, q=12)

    def key(name, down, flags=0):
        e = Quartz.CGEventCreateKeyboardEvent(None, CODE[name], down)
        Quartz.CGEventSetFlags(e, flags)  # always: Cmd would stay down after Cmd+Q
        Quartz.CGEventPost(Quartz.kCGHIDEventTap, e)


def tap(name, hold=0.09, rest=0.15):
    key(name, True)
    nap(hold)
    key(name, False)
    nap(rest)


def shot(label):
    global shots
    shots += 1
    base = os.path.join(OUT, "%02d-%s" % (shots, label))
    if WIN:
        import mss
        import mss.tools
        with mss.mss() as s:
            for i, m in enumerate(s.monitors[1:], 1):
                g = s.grab(m)
                mss.tools.to_png(g.rgb, g.size, output="%s-%d.png" % (base, i))
    else:
        subprocess.run(["screencapture", "-x", base + "-1.png", base + "-2.png"], timeout=30)


# --- the game ---------------------------------------------------------------------------------
proc = None


def state():
    for _ in range(40):
        try:
            with open(QA, "rb") as f:  # bytes: the cut may fall inside a letter
                f.seek(0, 2)
                f.seek(max(0, f.tell() - 16000))
                lines = f.read().decode("utf-8", "replace").split("\n")
            if len(lines) >= 2:
                return json.loads(lines[-2])
        except (OSError, ValueError):
            pass
        nap(0.1)
    raise RuntimeError("no qa state")


def until(pred, seconds, what):
    end = time.time() + seconds
    s = state()
    while not pred(s):
        if time.time() > end:
            check(False, "timed out waiting: " + what, json.dumps({k: v for k, v in s.items() if k not in ("items", "popups", "sfx")}))
            shot("timeout")
            raise RuntimeError(what)
        nap(0.1)
        s = state()
    return s


def launch():
    global proc
    if os.path.exists(QA):
        os.remove(QA)
    log = open(os.path.join(OUT, "game.log"), "ab")
    proc = subprocess.Popen([GAME, "--", "--qa"], stdout=log, stderr=log)
    nap(4)
    if not WIN:  # a program started from a terminal does not come to the front by itself
        subprocess.run(["osascript", "-e", 'tell application "System Events" to set frontmost of (first process whose unix id is %d) to true' % proc.pid], timeout=30)
        nap(2)
    return until(lambda s: s["screen"] == "attract", 30, "the title")


def quit_keys():
    if WIN:
        key("alt", True)
        tap("f4")
        key("alt", False)
    else:
        key("q", True, Quartz.kCGEventFlagMaskCommand)
        nap(0.1)
        key("q", False, Quartz.kCGEventFlagMaskCommand)


def leave():
    """Quits as an operator would: Alt+F4 or Cmd+Q, twice. Once only asks."""
    quit_keys()
    try:
        code = proc.wait(2)
        check(False, "the quit keys pressed once only ask", code)
        return
    except subprocess.TimeoutExpired:
        check(state()["quit_asked"], "the quit keys pressed once only ask")
        shot("quit")
    # The question waits five seconds. If the screenshot took longer on a slow machine, the next
    # press only asks again, and the one after it answers.
    code, presses = "still running", 0
    while presses < 3 and code == "still running":
        quit_keys()
        presses += 1
        try:
            code = proc.wait(4)
        except subprocess.TimeoutExpired:
            pass
    if code == "still running":
        proc.kill()
    check(code == 0, "pressed again, they close it cleanly", "%s after %d more" % (code, presses))


def fresh_start():
    for f in ("scores.json", "scores.json.bak", "scores.json.tmp", "sessions.csv", "booth.cfg"):
        if os.path.exists(os.path.join(DATA, f)):
            os.remove(os.path.join(DATA, f))
    return launch()


def covers(rect, screen):
    """A full-screen window may be placed below a notch or taskbar-free strip: allow 40 px."""
    return all(abs(a - b) <= 40 for a, b in zip(rect, screen))


def open_menu(item):
    key("esc", True)
    until(lambda s: s["menu"], 6, "the operator menu")
    key("esc", False)
    nap(0.3)
    for _ in range(12):
        at = state()["item"]
        if at == item:
            return
        tap("down")
        # The state file is a little behind the game, more so at a low frame rate: wait to see the
        # step, or the next look reads the old row and the hands walk past the one they want.
        until(lambda s: s["item"] != at, 3, "the menu to step down")
    check(False, "the menu reaches item", item)


def night_length(seconds):
    """Sets the night's length from the operator menu, as an operator would."""
    open_menu(RUN_CAP)
    for _ in range(4):
        tap("left")
    for _ in range((60, 90, 120, 150).index(seconds)):
        tap("right")
    shot("menu")
    check(state()["run_cap"] == seconds, "operator menu sets a %d s night" % seconds, state()["run_cap"])
    tap("esc")
    until(lambda s: not s["menu"], 3, "the menu to close")
    nap(0.7)


class Keys:
    name = "keyboard"

    def __init__(self):
        self.way = 0

    def beam(self, down):
        key("space", down)

    def fly(self, way):
        if way == self.way:
            return
        if self.way:
            key("left" if self.way < 0 else "right", False)
        if way:
            key("left" if way < 0 else "right", True)
        self.way = way

    def up(self):
        tap("up")


def fly_night(hands, seconds, pred=None):
    """A careful visitor: beams what is under the saucer while the house sleeps, flies to the
    nearest cow otherwise, and lets go as soon as a lamp lights. The state on disk is a tenth of
    a second old, so the saucer is flown in measured pushes, not steered by eye."""
    end, beam = time.time() + seconds, False
    while time.time() < end:
        s = state()
        if s["screen"] != "play" or s.get("over") or (pred and pred(s)):
            break
        safe = s["farmer"] == "sleep" and s["grandma"] == "sleep" and s["stun"] <= 0
        cows = [i for i in s["items"] if i["kind"] in COWS and 24 <= i["x"] <= 296]
        rising = [i for i in cows if i["p"] > 0.05]
        target = min(rising or cows, key=lambda i: abs(i["x"] - s["x"]), default=None)
        off = target["x"] - s["x"] if target else 0.0
        want_beam = target is not None and abs(off) <= 6 and safe
        if want_beam != beam:
            hands.beam(want_beam)
            beam = want_beam
        if not beam and abs(off) > 6 and s["stun"] <= 0:
            hands.fly(-1 if off < 0 else 1)
            nap(min(abs(off) / 90.0, 0.8))  # Tuning.ufo_speed
            hands.fly(0)
            nap(0.25)
        else:
            nap(0.05)
    hands.fly(0)
    if beam:
        hands.beam(False)
    return state()


def brief(s):
    return [s.get("name"), s.get("slot"), s.get("move_x"), s.get("move_y"), s.get("button"), s.get("fps"), round(s.get("screen_time", 0), 1)]


def press(hands):
    hands.beam(True)
    nap(0.12)
    hands.beam(False)


def full_circle(hands, label):
    nap(0.7)
    press(hands)
    s = until(lambda s: s["screen"] == "play", 5, "a night to start")
    started = time.time() - s["elapsed"]
    check(s["lives"] == 3 and s["run_score"] == 0, "%s: the button starts a fresh night" % label, [s["lives"], s["run_score"]])
    nap(0.5)
    x = state()["x"]
    hands.fly(1)
    nap(0.6)
    hands.fly(0)
    nap(0.2)
    s = state()
    check(s.get("x", x) > x + 20, "%s: the saucer flies" % label, [x, s.get("x")])
    s = fly_night(hands, 20, lambda s: s["run_score"] >= 1)
    shot(label + "-night")
    check(s.get("run_score", 0) >= 1, "%s: the beam lifts a cow aboard" % label, s.get("run_score"))
    check(s["fps"] >= 20, "%s: frames a second on a machine without a graphics card" % label, s["fps"])
    s = fly_night(hands, 80)
    s = until(lambda s: s["screen"] == "result", 12, "the mission report")
    took = time.time() - started - s["screen_time"]
    check(s["cause"] in ("dawn", "no_lives"), "%s: the night ends at dawn or with three catches" % label, s["cause"])
    if s["cause"] == "dawn":
        check(58 <= took <= 68, "%s: a 60 s night takes a minute by the clock on the wall" % label, round(took, 1))
    check(s["score"] >= 1, "%s: the report has the score" % label, s["score"])
    nap(1.7)
    shot(label + "-report")
    press(hands)
    s = until(lambda s: s["screen"] == "name", 5, "the name screen")
    nap(0.7)
    # One push up, watched: what the game saw of it goes in the log if the letter is not B.
    seen, took = [], []

    def push():
        t = time.time()
        hands.up()
        took.append(round(time.time() - t, 2))

    t0, hand = time.time(), threading.Thread(target=push)
    seen.append(("before", brief(state())))
    hand.start()
    while time.time() - t0 < 0.9:
        now = brief(state())
        if not seen or seen[-1][1] != now:
            seen.append((round(time.time() - t0, 2), now))
        nap(0.02)
    hand.join()
    if not check(state()["name"] == "BAA", "%s: up picks the next letter" % label, state()["name"]):
        print("      the push took", took, "s; name, slot, move, button, fps, seconds on the screen:")
        for at, what in seen:
            print("     ", at, what, flush=True)
    lateness(label + ", up to the name screen")
    shot(label + "-name")
    for slot in range(3):
        press(hands)
        until(lambda s: s["screen"] == "board" or s["slot"] > slot, 4, "letter %d to set" % (slot + 1))
        nap(0.2)
    s = until(lambda s: s["screen"] == "board", 5, "the board")
    check(s["today"] == 1 and s["rank"] == 1, "%s: the name is first on today's board" % label, [s["today"], s["rank"]])
    nap(0.5)
    shot(label + "-board")
    until(lambda s: s["screen"] == "attract", 12, "the title again")


# --- scenarios --------------------------------------------------------------------------------
def visit():
    s = fresh_start()
    print("     ", json.dumps({k: s[k] for k in ("screens", "window", "window_mode", "fps", "focused", "pads")}))
    shot("title")
    check(covers(s["window"], s["screens"][s["window_screen"]]), "starts full screen", [s["window"], s["screens"]])
    check(s["focused"], "has the keyboard")
    if not WIN and not s["focused"]:
        return
    night_length(60)
    full_circle(Keys(), "keyboard")
    leave()
    s = launch()
    check(s["today"] == 1, "the board survives a restart", s["today"])
    check(s["run_cap"] == 60, "the setting survives a restart", s["run_cap"])
    with open(os.path.join(DATA, "sessions.csv"), encoding="utf-8") as f:
        rows = f.read().strip().split("\n")
    check(len(rows) == 2, "the session log has the night", rows[-1])
    network()
    leave()


def network():
    import psutil
    seen = []
    for _ in range(20):
        seen += [str(c.raddr) for c in psutil.Process(proc.pid).net_connections() if c.raddr]
        nap(0.1)
    check(not seen, "opens no network connection", seen)


def plug(on):
    """Windows only: a CI Mac accepts no second monitor, not even a virtual one."""
    r = subprocess.run(["pnputil", "/enable-device" if on else "/disable-device", MONITOR], capture_output=True, text=True, timeout=60)
    print("     ", " ".join(r.stdout.split())[:200])
    if on:  # a new monitor may start as a mirror
        nap(2)
        subprocess.run(["DisplaySwitch.exe", "/extend"], timeout=30)


def two(s):
    return len(s["screens"]) == 2 and s["board"] and s["board_screen"] == 1 - s["window_screen"] and covers(s["board"], s["screens"][s["board_screen"]])


def monitor():
    fresh_start()
    night_length(150)  # the plugging below takes a while, and it has to happen during a night
    hands = Keys()
    plug(True)
    s = until(two, 25, "the leaderboard to open on the second monitor")
    check(True, "the leaderboard fills the second monitor", [s["window"], s["board"]])
    nap(1)
    shot("two-title")
    s = state()
    check(covers(s["window"], s["screens"][s["window_screen"]]), "the game still fills its own", s["window"])
    check(s["focused"], "the game keeps the keyboard")
    nap(0.7)
    press(hands)
    until(lambda s: s["screen"] == "play", 5, "a night to start")
    fly_night(hands, 15, lambda s: s["run_score"] >= 1)
    nap(0.3)
    s = state()
    check(s["live"] == s.get("run_score") and s["live"] > 0, "the board shows the live score", [s["live"], s.get("run_score")])
    shot("two-night")
    before = s.get("elapsed", 0)
    # The visitor plays on meanwhile: twenty quiet seconds would end the night by the rules.
    pulling = threading.Thread(target=plug, args=(False,))
    pulling.start()
    gone = lambda s: len(s["screens"]) == 1 and not s["board"]
    # For as long as Windows takes to let go of the monitor (seconds, or most of a minute on a
    # slow machine): hands that stopped while it was still busy left the night to end by itself.
    end = time.time() + 100
    while time.time() < end and (pulling.is_alive() or not gone(state())):
        fly_night(hands, 3)
        if state()["screen"] != "play":
            break
    pulling.join()
    until(gone, 20, "the board window to close after unplugging")
    fly_night(hands, 4)
    s = state()
    # (A night that ended has no saucer and no clock: ask with get.)
    check(s["screen"] == "play" and s.get("elapsed", 0) > before + 2, "the night goes on after unplugging", [before, s.get("elapsed"), s["screen"], s["cause"]])
    x = s.get("x", 160)
    hands.fly(-1 if x > 160 else 1)
    nap(0.6)
    hands.fly(0)
    nap(0.2)
    check(abs(state().get("x", x) - x) > 15, "keys still fly the saucer", [x, state().get("x")])
    check(covers(s["window"], s["screens"][0]), "the game still fills the screen", [s["window"], s["screens"]])
    shot("unplugged")
    plug(True)
    s = until(two, 25, "the board to come back")
    check(True, "the board comes back", s["board"])
    nap(2)
    s = state()
    check(s["focused"], "the game still has the keyboard")
    # Swap the two monitors from the operator menu.
    home = state()["window_screen"]
    open_menu(SCREEN)
    tap("right")
    s = until(lambda s: s["window_screen"] == 1 - home, 10, "the game to move to the other monitor")
    shot("menu-moved")
    s = until(two, 20, "the board to swap places with the game")
    nap(2)
    s = state()
    check(two(s) and covers(s["window"], s["screens"][s["window_screen"]]), "Display swaps the game and the board", [s["window"], s["board"]])
    check(s["focused"], "the keyboard follows the game")
    shot("swapped")
    tap("esc")
    until(lambda s: not s["menu"], 3, "the menu to close")
    # The game's own monitor goes away and comes back.
    if s["window_screen"] == 1:
        plug(False)
        s = until(lambda s: len(s["screens"]) == 1 and s["window_screen"] == 0, 20, "the game to flee to the monitor that is left")
        nap(3)
        s = state()
        check(covers(s["window"], s["screens"][0]), "the game fills the monitor that is left", [s["window"], s["screens"]])
        shot("game-monitor-gone")
        plug(True)
        s = until(lambda s: s["window_screen"] == 1 and two(s), 30, "the game to go back to its monitor")
        check(True, "the game goes back to its own monitor", [s["window"], s["board"]])
        shot("game-monitor-back")
    leave()
    plug(False)


class Pad:
    """A PlayStation 4 pad: a server Windows has no driver for the Xbox one."""
    name = "gamepad"

    def __init__(self):
        import vgamepad
        self.v = vgamepad
        self.x, self.y, self.down = 0.0, 0.0, False
        self.plug()

    def plug(self):
        self.pad = self.v.VDS4Gamepad()
        nap(3)  # Windows needs a moment to plug it in

    def unplug(self):
        self.pad = None

    def send(self):
        """Puts the stick and the button where they should be. The virtual driver can say the pad
        is not plugged in a moment after Windows has shown it: plug it in again, once, and say so."""
        for again in (False, True):
            try:
                self.pad.left_joystick_float(x_value_float=self.x, y_value_float=self.y)
                button = self.v.DS4_BUTTONS.DS4_BUTTON_CROSS
                (self.pad.press_button if self.down else self.pad.release_button)(button=button)
                self.pad.update()
                return
            except Exception as e:
                if again:
                    raise
                print("      the pad's driver:", e, "- plugging it in again", flush=True)
                self.pad = None
                nap(1)
                self.plug()

    def beam(self, down):
        self.down = down
        self.send()

    def fly(self, way):
        self.x, self.y = float(way), 0.0
        self.send()

    def up(self):
        self.x, self.y = 0.0, -1.0
        self.send()
        nap(0.12)
        self.x, self.y = 0.0, 0.0
        self.send()
        nap(0.15)


def gamepad():
    fresh_start()
    night_length(60)
    pad = Pad()
    s = until(lambda s: len(s["pads"]) == 1, 15, "the gamepad to be seen")
    check(True, "the gamepad is seen", s["pads"])
    full_circle(pad, "gamepad")
    # The pad is pulled out in the middle of a night with its button down.
    nap(0.7)
    press(pad)
    until(lambda s: s["screen"] == "play", 5, "a night to start")
    nap(0.5)
    pad.beam(True)
    until(lambda s: s["button"], 3, "the pad's button to be down")
    pad.unplug()
    nap(1.5)
    s = state()
    check(len(s["pads"]) == 0 and not s["button"] and not s.get("beam"), "unplugged, the button is let go", [s["pads"], s["button"], s.get("beam")])
    check(s["screen"] == "play", "and the night goes on", s["screen"])
    key("right", True)  # the keyboard is still there
    s = until(lambda s: s["move_x"] > 0.5, 3, "the keyboard to fly the saucer with the pad gone")
    key("right", False)
    pad.plug()
    until(lambda s: len(s["pads"]) == 1, 15, "the gamepad to come back")
    nap(0.5)
    pad.fly(-1)
    s = until(lambda s: s["move_x"] < -0.5, 3, "plugged back in, the stick to work")
    pad.fly(0)
    pad.beam(True)
    s = until(lambda s: s["button"], 3, "plugged back in, the button to work")
    pad.beam(False)
    check(True, "plugged back in, it works again", [s["move_x"], s["button"]])
    leave()


SCENARIOS = dict(visit=visit, monitor=monitor, gamepad=gamepad)
for name in sys.argv[4:] or ["visit"]:
    print("---- " + name, flush=True)
    try:
        SCENARIOS[name]()
    except Exception as e:  # the next scenario still runs
        check(False, name + " stopped", repr(e))
        if proc and proc.poll() is None:
            proc.kill()
            proc.wait(10)
    lateness(name)
with open(os.path.join(OUT, "game.log"), encoding="utf-8", errors="replace") as f:
    errors = [line.strip() for line in f if "SCRIPT ERROR" in line or "Parse Error" in line]
check(not errors, "no script errors in the game's log", errors[:5])
print("%d failed" % failures)
sys.exit(1 if failures else 0)
