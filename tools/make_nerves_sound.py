#!/usr/bin/env python3
"""Writes assets/audio/sfx/nerves.wav: four quick notes, down and up again, the
last one ringing. It is the only sound of the game made by code; the rest are in
assets/ASSETS.md. Run from the project folder: python3 tools/make_nerves_sound.py"""
import math
import struct
import wave

RATE = 44100
# Note (Hz), when it starts and how long it lasts (s).
NOTES = [(1174.7, 0.00, 0.07), (880.0, 0.05, 0.07), (1174.7, 0.10, 0.07), (1480.0, 0.15, 0.27)]
PEAK = 0.45  # about -7 dB, as loud as combo.wav

n = int(RATE * 0.42)
out = [0.0] * n
for freq, start, length in NOTES:
    for i in range(int(length * RATE)):
        at = int(start * RATE) + i
        if at >= n:
            break
        t = i / RATE
        # A soft square: the first odd harmonics only, so it does not hiss.
        tone = sum(math.sin(2 * math.pi * freq * k * t) / k for k in (1, 3, 5) if freq * k < 12000)
        env = min(1.0, t / 0.004) * (1.0 - t / length) ** 1.6
        out[at] += tone * env
top = max(abs(v) for v in out)
with wave.open("assets/audio/sfx/nerves.wav", "wb") as f:
    f.setnchannels(1)
    f.setsampwidth(2)
    f.setframerate(RATE)
    f.writeframes(b"".join(struct.pack("<h", int(v / top * PEAK * 32767)) for v in out))
