#!/usr/bin/env python3
"""One-shot tool: synthesizes Numetrail's sound effects + music loops.

Run with:  python tools/render_audio.py

Everything is generated from stdlib math (no samples, no licensing, no
credits) so the app ships with offline, public-domain-by-construction
audio. Swap in nicer CC0 tracks later by dropping files over these.

Produces (mono 16-bit PCM WAV, 22050 Hz):
  assets/audio/sfx/tap.wav       — soft UI click (corridor / button)
  assets/audio/sfx/correct.wav   — cheerful rising 3-note chime
  assets/audio/sfx/wrong.wav     — gentle two-note "aw" (never harsh)
  assets/audio/sfx/walk.wav      — muffled footstep on grass
  assets/audio/music/lobby_loop.wav — calm major-key loop (menus)
  assets/audio/music/play_loop.wav  — bouncier loop (in maze)
"""

import math
import os
import struct
import wave

SR = 22050


def _root():
    d = os.path.dirname(os.path.abspath(__file__))
    for _ in range(6):
        if os.path.exists(os.path.join(d, "pubspec.yaml")):
            return d
        d = os.path.dirname(d)
    raise RuntimeError("project root not found")


def write_wav(path, samples):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        out = bytearray()
        for s in samples:
            v = int(max(-1.0, min(1.0, s)) * 32767)
            out += struct.pack("<h", v)
        w.writeframes(bytes(out))


def note_freq(name):
    """Note name like 'C4', 'A#4', 'rest' -> frequency in Hz (0 for rest)."""
    if name == "rest":
        return 0.0
    table = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5,
             "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}
    octave = int(name[-1])
    semis = table[name[:-1]]
    midi = (octave + 1) * 12 + semis
    return 440.0 * (2 ** ((midi - 69) / 12.0))


def tone(freq, dur, vol=0.5, wave_type="sine", attack=0.01, release=0.06):
    """A single enveloped note -> list of float samples."""
    n = int(dur * SR)
    out = [0.0] * n
    if freq <= 0:  # rest
        return out
    a = max(1, int(attack * SR))
    r = max(1, int(release * SR))
    for i in range(n):
        t = i / SR
        ph = 2 * math.pi * freq * t
        if wave_type == "sine":
            s = math.sin(ph)
        elif wave_type == "triangle":
            s = 2 / math.pi * math.asin(math.sin(ph))
        elif wave_type == "soft_square":
            s = math.tanh(2.5 * math.sin(ph)) * 0.7
        else:
            s = math.sin(ph)
        # ADSR-ish: linear attack, slight decay to sustain, linear release.
        if i < a:
            env = i / a
        elif i > n - r:
            env = (n - i) / r
        else:
            env = 1.0 - 0.25 * ((i - a) / max(1, n - a - r))
        out[i] = s * env * vol
    return out


def mix(*layers):
    """Sum equal-or-different-length sample lists into one."""
    n = max(len(l) for l in layers)
    out = [0.0] * n
    for l in layers:
        for i, s in enumerate(l):
            out[i] += s
    return out


def seq(notes, bpm, vol=0.5, wave_type="sine", gap=0.0):
    """notes: list of (name, beats). -> concatenated samples."""
    spb = 60.0 / bpm
    out = []
    for name, beats in notes:
        dur = beats * spb
        out += tone(note_freq(name), dur, vol=vol, wave_type=wave_type,
                    release=min(0.12, dur * 0.4))
        if gap:
            out += [0.0] * int(gap * SR)
    return out


def loop_edges(samples, fade=0.012):
    """Tiny fade in/out so the loop seam doesn't click."""
    f = int(fade * SR)
    for i in range(min(f, len(samples))):
        samples[i] *= i / f
        samples[-1 - i] *= i / f
    return samples


# ---------------------------------------------------------------------------
# SFX
# ---------------------------------------------------------------------------

def sfx_tap():
    s = tone(900, 0.05, vol=0.45, attack=0.002, release=0.045)
    s = mix(s, tone(1350, 0.04, vol=0.18, attack=0.002, release=0.038))
    return s


def sfx_correct():
    # Rising C5–E5–G5 major arpeggio, bright and short.
    return seq([("C5", 0.5), ("E5", 0.5), ("G5", 0.9)], bpm=200,
               vol=0.5, wave_type="triangle")


def sfx_wrong():
    # Gentle descending two-note "aw" — soft, never a harsh buzzer.
    return seq([("E4", 0.6), ("C4", 1.0)], bpm=200, vol=0.42,
               wave_type="sine")


def sfx_walk():
    # Low muffled thump for a footstep on grass.
    s = tone(170, 0.06, vol=0.4, attack=0.003, release=0.05)
    s = mix(s, tone(95, 0.07, vol=0.3, attack=0.003, release=0.06))
    return s


# ---------------------------------------------------------------------------
# Music loops
# ---------------------------------------------------------------------------

def music_lobby():
    bpm = 96
    lead = seq([
        ("C5", 1), ("E5", 1), ("G5", 1), ("E5", 1),
        ("A4", 2), ("G4", 2),
        ("F4", 1), ("A4", 1), ("C5", 1), ("A4", 1),
        ("G4", 2), ("rest", 2),
    ], bpm=bpm, vol=0.34, wave_type="sine")
    bass = seq([
        ("C3", 4), ("A2", 4), ("F2", 4), ("G2", 4),
    ], bpm=bpm, vol=0.22, wave_type="triangle")
    return loop_edges(mix(lead, bass))


def music_play():
    bpm = 124
    lead = seq([
        ("C5", .5), ("E5", .5), ("G5", .5), ("C6", .5),
        ("G5", .5), ("E5", .5), ("G5", .5), ("E5", .5),
        ("F5", .5), ("A5", .5), ("C6", .5), ("A5", .5),
        ("G5", .5), ("E5", .5), ("D5", .5), ("G5", .5),
        ("C5", .5), ("E5", .5), ("G5", .5), ("C6", .5),
        ("A5", .5), ("F5", .5), ("D5", .5), ("B4", .5),
        ("C5", 1), ("rest", 1),
    ], bpm=bpm, vol=0.30, wave_type="triangle")
    bass = seq([
        ("C3", 2), ("C3", 2), ("A2", 2), ("A2", 2),
        ("F2", 2), ("F2", 2), ("G2", 2), ("G2", 2),
        ("C3", 4),
    ], bpm=bpm, vol=0.22, wave_type="soft_square")
    return loop_edges(mix(lead, bass))


def main():
    root = _root()
    sfx = os.path.join(root, "assets", "audio", "sfx")
    music = os.path.join(root, "assets", "audio", "music")
    write_wav(os.path.join(sfx, "tap.wav"), sfx_tap())
    write_wav(os.path.join(sfx, "correct.wav"), sfx_correct())
    write_wav(os.path.join(sfx, "wrong.wav"), sfx_wrong())
    write_wav(os.path.join(sfx, "walk.wav"), sfx_walk())
    write_wav(os.path.join(music, "lobby_loop.wav"), music_lobby())
    write_wav(os.path.join(music, "play_loop.wav"), music_play())
    print("audio written to assets/audio/{sfx,music}")


if __name__ == "__main__":
    main()
