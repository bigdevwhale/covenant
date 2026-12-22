"""Turn source tracks into seamless game loops.

    python tools/music/prepare.py <folder with cover.mp3 road.mp3 ...>

A looped track plays its intro once, then jumps from its end back to the loop
point printed here. Copy those points to LOOPS in music.gd.
"""
import json
import subprocess
import sys
from pathlib import Path

import numpy as np

RATE = 44100
HOP = 1024
SIZE = 4096
LUFS = -20.0
FADE = 1.2
OUT = Path(__file__).resolve().parents[2] / "art" / "music"
TRACKS = ["cover", "road", "battle", "boss", "abyss", "finale", "lost"]


def decode(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-nostdin", "-i", str(path), "-vn", "-ac", "2",
                          "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).astype(np.float64)


def loudness(path):
    text = subprocess.run(["ffmpeg", "-nostdin", "-hide_banner", "-i", str(path), "-vn", "-af",
                           "loudnorm=print_format=json", "-f", "null", "-"],
                          capture_output=True, check=True).stderr.decode("utf8", "replace")
    data = json.loads(text[text.rindex("{"):text.rindex("}") + 1])
    return float(data["input_i"]), float(data["input_tp"])


def features(mono):
    """Pitch-band spectrum per frame, in dB."""
    count = (len(mono) - SIZE) // HOP
    freqs = np.fft.rfftfreq(SIZE, 1 / RATE)
    band = np.round(12 * np.log2(np.maximum(freqs, 1) / 55)).astype(int)
    window = np.hanning(SIZE)
    out = np.zeros((count, 72))
    for i in range(count):
        power = np.abs(np.fft.rfft(mono[i * HOP:i * HOP + SIZE] * window)) ** 2
        for_band = (band >= 0) & (band < 72)
        out[i] = np.bincount(band[for_band], power[for_band], 72)
    return 10 * np.log10(out + 1e-4)


def loop_points(x):
    """The pair of moments whose surroundings sound most alike."""
    mono = x.mean(1)
    f = features(mono)
    span = int(2.5 * RATE / HOP)
    n = len(f)
    first = np.arange(span, int(n * 0.35))
    last = np.arange(int(n * 0.72), n - span)
    # Cost of every pair (a, b), summed over the frames around both.
    lo_a, lo_b = first[0] - span, last[0] - span
    fa, fb = f[lo_a:first[-1] + span], f[lo_b:last[-1] + span]
    cost = (fa ** 2).sum(1)[:, None] + (fb ** 2).sum(1)[None] - 2 * fa @ fb.T
    total = np.zeros((len(first), len(last)))
    for k in range(2 * span):
        total += cost[k:k + len(first), k:k + len(last)]
    i, j = np.unravel_index(np.argmin(total), total.shape)
    score = np.sqrt(total[i, j] / (2 * span * f.shape[1]))
    typical = np.sqrt(np.median(total) / (2 * span * f.shape[1]))
    a, b = int(first[i]) * HOP, int(last[j]) * HOP
    # Align the waveforms within a frame.
    half = RATE // 2
    ref = mono[a - half:a + half]
    best = max(range(-HOP, HOP + 1, 2), key=lambda d: float(ref @ mono[b + d - half:b + d + half]))
    return a, b + best, score, typical


def main():
    source = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    for name in TRACKS:
        path = source / (name + ".mp3")
        x = decode(path)
        level, peak = loudness(path)
        note = ""
        if name != "lost":
            a, b, score, typical = loop_points(x)
            n = int(FADE * RATE)
            t = np.linspace(0, 1, n)[:, None]
            tail, lead = x[b - n:b].copy(), x[a - n:a]
            # Similar material adds up in phase, unrelated material in power.
            r = max(0.0, float((tail * lead).sum() / np.sqrt((tail ** 2).sum() * (lead ** 2).sum() + 1e-12)))
            up, down = np.sin(t * np.pi / 2), np.cos(t * np.pi / 2)
            x = x[:b].copy()
            x[b - n:] = (tail * down + lead * up) / np.sqrt(1 + 2 * r * up * down)
            note = "loop %.4f  match %.1f dB (typical %.1f)  phase %.2f" % (a / RATE, score, typical, r)
        else:
            n = RATE
            x = x.copy()
            x[-n:] *= np.linspace(1, 0, n)[:, None]
        x *= 10 ** ((LUFS - level) / 20)
        target = OUT / (name + ".ogg")
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-",
                        "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "2", str(target)],
                       input=x.astype(np.float32).tobytes(), check=True)
        out_level, out_peak = loudness(target)
        print("%-7s %6.1f s  %.2f MB  %.1f LUFS  peak %.1f  %s" % (
            name, len(x) / RATE, target.stat().st_size / 1e6, out_level, out_peak, note), flush=True)


main()
