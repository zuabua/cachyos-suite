#!/usr/bin/env python3
"""Write the desktop's sounds. Run it again after changing a recipe.

Every sound is built from the same soft bell voice on one pentatonic scale
(D major: D E F# A B), so they belong together however they overlap.
"""

from __future__ import annotations

import math
import struct
import wave
from pathlib import Path

RATE = 44100
HERE = Path(__file__).resolve().parent
NOTE = {"D4": 293.66, "A4": 440.0, "B4": 493.88, "D5": 587.33, "E5": 659.25,
        "F#5": 739.99, "A5": 880.0, "B5": 987.77, "D6": 1174.66}


def bell(frequency: float, length: float, level: float = 1.0) -> list[float]:
    """A sine with two quiet overtones, a 6 ms attack, and a long natural decay."""
    samples = []
    for index in range(int(RATE * length)):
        time = index / RATE
        attack = min(1.0, time / 0.006)
        decay = math.exp(-time * 5.5 / length)
        tail = min(1.0, (length - time) / 0.03)
        tone = (math.sin(2 * math.pi * frequency * time)
                + 0.22 * math.sin(2 * math.pi * frequency * 2 * time) * math.exp(-time * 14)
                + 0.08 * math.sin(2 * math.pi * frequency * 3 * time) * math.exp(-time * 24))
        samples.append(level * attack * decay * tail * tone)
    return samples


def mix(*parts: tuple[float, list[float]]) -> list[float]:
    """Lay each (start_seconds, samples) part onto one track."""
    total = max(int(start * RATE) + len(samples) for start, samples in parts)
    track = [0.0] * total
    for start, samples in parts:
        offset = int(start * RATE)
        for index, value in enumerate(samples):
            track[offset + index] += value
    return track


def write(name: str, track: list[float], peak: float) -> None:
    loudest = max(abs(value) for value in track) or 1.0
    with wave.open(str(HERE / f"{name}.wav"), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(RATE)
        output.writeframes(b"".join(
            struct.pack("<h", int(32767 * peak * value / loudest)) for value in track))


def notes(*sequence: tuple[float, str, float, float]) -> list[float]:
    return mix(*((start, bell(NOTE[name], length, level))
                 for start, name, length, level in sequence))


RECIPES = {
    # name: (track, peak loudness)
    "tick": (bell(NOTE["A5"], 0.07), 0.30),
    "notify": (notes((0, "A4", 0.5, 1), (0.11, "D5", 0.7, 0.9)), 0.42),
    "connect": (notes((0, "D5", 0.3, 0.9), (0.09, "A5", 0.55, 1)), 0.38),
    "disconnect": (notes((0, "A5", 0.3, 0.9), (0.09, "D5", 0.55, 1)), 0.34),
    "plug": (notes((0, "D5", 0.25, 1), (0.07, "F#5", 0.5, 0.9)), 0.34),
    "unplug": (notes((0, "F#5", 0.25, 1), (0.07, "D5", 0.5, 0.9)), 0.30),
    "capture": (notes((0, "B5", 0.09, 1), (0.05, "D6", 0.22, 0.7)), 0.32),
    "low": (notes((0, "B4", 0.45, 1), (0.22, "A4", 0.45, 1), (0.44, "D4", 0.9, 1)), 0.42),
    "complete": (notes((0, "D5", 0.5, 1), (0.14, "F#5", 0.5, 0.9), (0.28, "A5", 0.6, 0.9),
                       (0.46, "D6", 1.2, 0.8)), 0.42),
    "morning": (notes((0, "D4", 2.2, 0.8), (0.16, "A4", 2.0, 0.8), (0.32, "D5", 1.9, 0.8),
                      (0.48, "F#5", 1.8, 0.7), (0.7, "B5", 1.8, 0.5)), 0.40),
}

if __name__ == "__main__":
    for name, (track, peak) in RECIPES.items():
        write(name, track, peak)
        print(f"{name}.wav  {len(track) / RATE:.2f}s")
