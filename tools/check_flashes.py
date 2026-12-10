#!/usr/bin/env python3
# Usage: tools/check_flashes.py <take dir>   (frames from tools/record_take.sh)
# WCAG 2.3.1-style general flash check on a take: per cell of a 16x9 grid, count pairs of
# opposing relative-luminance changes of at least 0.1 where the darker side is below 0.8;
# report the worst count in any one-second window.
import subprocess, sys, array
W, H, FPS = 16, 9, 60
raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-framerate", "60", "-i", sys.argv[1] + "/f%08d.png",
    "-vf", f"scale={W}:{H}:flags=area,format=rgb24", "-f", "rawvideo", "-"], capture_output=True, check=True).stdout
lin = [((c / 255) / 12.92 if c / 255 <= 0.04045 else ((c / 255 + 0.055) / 1.055) ** 2.4) for c in range(256)]
n = len(raw) // (W * H * 3)
lum = []
for f in range(n):
    b = raw[f * W * H * 3:(f + 1) * W * H * 3]
    lum.append([0.2126 * lin[b[i]] + 0.7152 * lin[b[i + 1]] + 0.0722 * lin[b[i + 2]] for i in range(0, len(b), 3)])
worst = (0, 0, 0)
for cell in range(W * H):
    events = []  # frames of qualifying direction changes
    ref, ref_f, direction = lum[0][cell], 0, 0
    lo, hi = ref, ref
    for f in range(1, n):
        v = lum[f][cell]
        if direction >= 0 and v <= hi - 0.1 and min(v, hi) < 0.8:
            if direction == 1: events.append(f)
            direction, lo = -1, v
        elif direction <= 0 and v >= lo + 0.1 and min(v, lo) < 0.8:
            if direction == -1: events.append(f)
            direction, hi = 1, v
        hi, lo = (max(hi, v), lo) if direction >= 0 else (hi, min(lo, v))
    # a flash = two opposing changes; count changes/2 in any 60-frame window
    for i, f in enumerate(events):
        k = sum(1 for g in events[i:] if g < f + FPS)
        if k / 2 > worst[0]: worst = (k / 2, cell, f)
print(f"{sys.argv[1].split('/')[-1]}: {n} frames, worst {worst[0]:.1f} flashes/s (cell {worst[1] % W},{worst[1] // W} at frame {worst[2]})")
