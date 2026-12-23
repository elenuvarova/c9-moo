#!/usr/bin/env python3
"""Flash check after WCAG 2.3.1 (general flash).

Usage: tools/check_flashes.py <frames.json>   filmed by tools/web_play.cjs (scenario flashes):
                                              [[seconds, [r, g, b, ...] for 32x18 cells], ...]
       tools/check_flashes.py <take dir>      frames from tools/record_take.sh (f%08d.png, 60 a second)
A flash is a pair of opposing changes of relative luminance of at least 0.1 whose darker side is
below 0.8. Fails if at least a quarter of any 10-degree field (a third of the screen each way)
flashes more than 3 times in the same second; smaller areas, such as a sprite walking past, are
allowed by the rule. Also prints the busiest single cell.
"""
import json
import subprocess
import sys

W, H = 32, 18
FIELD_W, FIELD_H = 11, 6
NEED = FIELD_W * FIELD_H // 4
source = sys.argv[1]
if source.endswith(".json"):
    frames = json.load(open(source))
    step = len(frames[0][1]) // (W * H)
else:
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-framerate", "60", "-i", source + "/f%08d.png",
        "-vf", f"scale={W}:{H}:flags=area,format=rgb24", "-f", "rawvideo", "-"], capture_output=True, check=True).stdout
    step, size = 3, W * H * 3
    frames = [(i / 60.0, raw[i * size:(i + 1) * size]) for i in range(len(raw) // size)]
lin = [(c / 255 / 12.92 if c <= 10 else ((c / 255 + 0.055) / 1.055) ** 2.4) for c in range(256)]
times = [f[0] for f in frames]
lum = [[0.2126 * lin[d[i]] + 0.7152 * lin[d[i + 1]] + 0.0722 * lin[d[i + 2]] for i in range(0, len(d), step)] for _, d in frames]
if max(max(f) for f in lum) < 0.05:
    sys.exit("the frames are all dark: nothing was measured")

changes = []  # per cell: [(time, +1 brighter / -1 darker)]
for cell in range(W * H):
    lo = hi = lum[0][cell]
    direction, events = 0, []
    for t, frame in zip(times, lum):
        v = frame[cell]
        if direction >= 0 and v <= hi - 0.1 and v < 0.8:
            events.append((t, -1))
            direction, lo = -1, v
        elif direction <= 0 and v >= lo + 0.1 and lo < 0.8:
            events.append((t, 1))
            direction, hi = 1, v
        hi, lo = (max(hi, v), lo) if direction >= 0 else (hi, min(lo, v))
    changes.append(events)

# Per cell, the flashes in the second that starts at each change.
fast = {}  # rounded start time -> cells flashing more than 3 times in that second
peak = 0.0
for cell, events in enumerate(changes):
    for i, (t, _) in enumerate(events):
        n = sum(1 for u, _ in events[i:] if u < t + 1) / 2
        peak = max(peak, n)
        if n > 3:
            for k in (round(t * 10), round(t * 10) + 1):
                fast.setdefault(k, set()).add(cell)
most, at = 0, 0
for k, cells in fast.items():
    for y in range(H - FIELD_H + 1):
        for x in range(W - FIELD_W + 1):
            n = sum(1 for c in cells if x <= c % W < x + FIELD_W and y <= c // W < y + FIELD_H)
            if n > most:
                most, at = n, k / 10
print(f"{len(frames)} frames over {times[-1]:.0f} s: at most {most} of {FIELD_W * FIELD_H} cells of a field flash more than "
      f"3 times a second ({NEED} would fail){f', at {at:.1f} s' if most else ''}; busiest single cell {peak:.1f}/s")
sys.exit(1 if most >= NEED else 0)
