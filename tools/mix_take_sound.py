#!/usr/bin/env python3
"""Mixes a take's sound from the effects the game logged (sounds.csv).

Each row is the frame an effect started on, its name, pitch and volume. Godot's
pitch_scale changes speed and pitch together, so the effect is resampled the
same way. Effects play SFX_DB below full scale, as in scripts/app/sound.gd.
The beam hum is logged as hum_on / hum_off: its loop is laid under each
stretch at HUM_DB with short fades (at its base pitch; in the game it climbs
as the cow rises). Writes take.wav (48 kHz stereo) next to the frames. Needs ffmpeg.

Usage: tools/mix_take_sound.py <take dir> <frames>
"""
import csv
import pathlib
import subprocess
import sys
import wave

ROOT = pathlib.Path(__file__).resolve().parent.parent
SFX = ROOT / "assets" / "audio" / "sfx"
FPS = 60
SFX_DB = -4.0  # Sound.SFX_DB
HUM_DB = -6.0  # Sound.HUM_DB
HUM_FADE = 0.06  # Sound.HUM_FADE


def rate(path: pathlib.Path) -> int:
    with wave.open(str(path)) as w:
        return w.getframerate()


def main() -> int:
    out = pathlib.Path(sys.argv[1])
    seconds = int(sys.argv[2]) / FPS
    rows = list(csv.DictReader((out / "sounds.csv").open()))
    target = out / "take.wav"
    inputs, filters, labels = [], [], []

    def add(path: pathlib.Path, chain: str) -> None:
        i = len(inputs) // 2
        inputs.extend(["-i", str(path)])
        filters.append(f"[{i}]{chain},aformat=sample_rates=48000:channel_layouts=stereo[s{i}]")
        labels.append(f"[s{i}]")

    hum_from = None
    for row in rows + [{"frame": str(int(seconds * FPS)), "name": "hum_off", "pitch": "1", "volume_db": "0"}]:
        frame, name = int(row["frame"]), row["name"]
        if name == "hum_on":
            hum_from = frame
            continue
        if name == "hum_off":
            if hum_from is not None and frame > hum_from:
                length = (frame - hum_from) / FPS
                delay = int(hum_from * 1000 / FPS)
                add(SFX / "hum.wav",
                    f"aloop=loop=-1:size=2e9,atrim=duration={length:.3f},aresample=48000,"
                    f"afade=t=in:d={HUM_FADE},afade=t=out:st={max(length - HUM_FADE, 0):.3f}:d={HUM_FADE},"
                    f"volume={SFX_DB + HUM_DB}dB,adelay={delay}|{delay}")
            hum_from = None
            continue
        path = SFX / f"{name}.wav"
        delay = int(frame * 1000 / FPS)
        pitch = float(row["pitch"])
        gain = SFX_DB + float(row["volume_db"])
        add(path, f"asetrate={rate(path) * pitch:.1f},aresample=48000,volume={gain}dB,adelay={delay}|{delay}")
    if not labels:
        subprocess.run(["ffmpeg", "-nostdin", "-loglevel", "error", "-y", "-f", "lavfi", "-i",
                        "anullsrc=r=48000:cl=stereo", "-t", f"{seconds:.3f}", str(target)], check=True)
        return 0
    mix = "".join(labels) + f"amix=inputs={len(labels)}:normalize=0:dropout_transition=0,apad=whole_dur={seconds:.3f}[out]"
    graph = out / "mix.ffgraph"
    graph.write_text(";\n".join(filters + [mix]))
    subprocess.run(["ffmpeg", "-nostdin", "-loglevel", "error", "-y", *inputs, "-/filter_complex", str(graph),
                    "-map", "[out]", "-t", f"{seconds:.3f}", "-ar", "48000", str(target)], check=True)
    graph.unlink()
    return 0


if __name__ == "__main__":
    sys.exit(main())
