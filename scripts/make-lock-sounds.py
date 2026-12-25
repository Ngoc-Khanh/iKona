#!/usr/bin/env python3
"""Makes iKona's lock and unlock sounds from sine waves and noise; no recording is used.

Usage: scripts/make-lock-sounds.py [output folder]
"""
import math
import pathlib
import random
import struct
import sys
import wave

RATE = 48_000
LENGTH = 0.24
PEAK = 0.28
RESOURCES = pathlib.Path(__file__).parent.parent / "Packages/IKonaKit/Sources/IKonaInfrastructure/Resources"

# Per click: start (s), level, ringing tones (Hz, decay ms, level), noise level, noise decay (s), thud level,
# noise high-pass.
SOUNDS = {
    # The catch, the bolt going home, then a soft seat: falls in pitch.
    "lock": [
        (0.002, 1.0, [(2850, 2.2, 1), (4350, 1.6, 0.8), (5900, 1.1, 0.6)], 0.9, 0.0016, 0, 0.6),
        (0.034, 0.62, [(3700, 2.4, 0.7), (6400, 1.8, 0.8), (8800, 1.2, 0.5)], 0.9, 0.0030, 0, 0.6),
        (0.078, 0.34, [(1500, 3.5, 0.8), (3100, 2.5, 0.5)], 0.54, 0.0045, 0.5, 0.2),
    ],
    # The release, then the bolt springing clear: rises in pitch.
    "unlock": [
        (0.002, 0.72, [(2400, 2.4, 1), (3900, 1.8, 0.7)], 0.72, 0.0018, 0, 0.6),
        (0.060, 1.0, [(3500, 2.2, 0.9), (5500, 1.6, 0.9), (7600, 1.0, 0.5)], 0.9, 0.0016, 0, 0.6),
    ],
}


def add_click(samples, rng, start, level, tones, noise, noise_decay, thud, high_pass):
    phases = [rng.uniform(0, 6.28) for _ in tones]
    click, previous, smooth = [], 0, 0
    for i in range(int(0.06 * RATE)):
        t = i / RATE
        value = 0
        for (frequency, decay, tone_level), phase in zip(tones, phases):
            value += tone_level * math.sin(2 * math.pi * frequency * t + phase) * math.exp(-t / (decay / 1000))
        white = rng.uniform(-1, 1)
        smooth += 0.65 * (white - high_pass * previous - smooth)
        previous = white
        value += noise * smooth * math.exp(-t / noise_decay)
        value += thud * math.sin(2 * math.pi * 190 * t) * math.exp(-t / 0.011)
        click.append(value * min(1, i / 10))
    peak = max(map(abs, click))
    for i, value in enumerate(click, int(start * RATE)):
        if i < len(samples):
            samples[i] += level * value / peak


def main():
    folder = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else RESOURCES
    for name, clicks in SOUNDS.items():
        rng = random.Random(f"ikona 1-gon {name}")  # Fixed, so the same files come out every time.
        samples = [0.0] * int(LENGTH * RATE)
        for click in clicks:
            add_click(samples, rng, *click)
        fade = int(0.02 * RATE)
        for i in range(fade):
            samples[-1 - i] *= i / fade
        peak = max(map(abs, samples))
        with wave.open(str(folder / f"{name}.wav"), "w") as file:
            file.setnchannels(1)
            file.setsampwidth(2)
            file.setframerate(RATE)
            file.writeframes(b"".join(struct.pack("<h", int(32767 * PEAK * s / peak)) for s in samples))


if __name__ == "__main__":
    main()
