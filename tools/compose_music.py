"""Composes the game's original background music with simple synthesis.

Run:  python3 tools/compose_music.py   (needs numpy + ffmpeg)
Writes assets/music/{map,battle,victory}.ogg. Everything here is original,
so there is no licence or attribution to manage.
"""
import os, subprocess, wave
import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "music")
NOTE = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}


def hz(name):
    """'D4' -> frequency."""
    n, o = name[:-1], int(name[-1])
    return 440.0 * 2 ** ((NOTE[n] + (o - 4) * 12 - 9) / 12)


def env(n, a, r):
    e = np.ones(n)
    a = max(1, int(a * SR)); r = max(1, int(r * SR))
    e[:a] = np.linspace(0, 1, a)
    e[-r:] *= np.linspace(1, 0, r)
    return e


def pluck(f, dur, vol=0.3):
    n = int(dur * SR); t = np.arange(n) / SR
    tone = np.sin(2 * np.pi * f * t) + 0.5 * np.sin(4 * np.pi * f * t) + 0.25 * np.sin(6 * np.pi * f * t)
    return vol * tone * np.exp(-t * 4.5) * env(n, 0.003, 0.05)


def pad(f, dur, vol=0.08):
    n = int(dur * SR); t = np.arange(n) / SR
    tone = sum(np.sin(2 * np.pi * f * d * t) for d in (1.0, 1.003, 0.997)) / 3
    return vol * tone * env(n, dur * 0.3, dur * 0.4)


def brass(f, dur, vol=0.18):
    n = int(dur * SR); t = np.arange(n) / SR
    saw = sum(np.sin(2 * np.pi * f * k * t) / k for k in range(1, 7))
    vib = 1 + 0.003 * np.sin(2 * np.pi * 5 * t)
    saw = sum(np.sin(2 * np.pi * f * k * t * vib) / k for k in range(1, 7))
    return vol * saw * env(n, 0.03, min(0.15, dur * 0.4))


def string(f, dur, vol=0.12):
    n = int(dur * SR); t = np.arange(n) / SR
    s = sum(np.sin(2 * np.pi * f * k * t) / (k * k) for k in range(1, 5))
    return vol * s * env(n, 0.02, 0.05)


def drum(kind, vol=0.5):
    rng = np.random.default_rng(len(kind))
    if kind == "kick":
        n = int(0.25 * SR); t = np.arange(n) / SR
        return vol * np.sin(2 * np.pi * (90 - 50 * t / 0.25) * t) * np.exp(-t * 14)
    if kind == "tom":
        n = int(0.3 * SR); t = np.arange(n) / SR
        return vol * 0.7 * np.sin(2 * np.pi * (150 - 40 * t) * t) * np.exp(-t * 10)
    n = int(0.12 * SR); t = np.arange(n) / SR  # snare / tambourine-ish
    return vol * 0.35 * rng.uniform(-1, 1, n) * np.exp(-t * 30)


def place(buf, sound, at):
    i = int(at * SR)
    j = min(len(buf), i + len(sound))
    if i < len(buf):
        buf[i:j] += sound[: j - i]


def save(name, buf, loop_fade=True):
    buf = buf / max(1e-6, np.max(np.abs(buf))) * 0.85
    if loop_fade:
        k = int(0.02 * SR)
        buf[:k] *= np.linspace(0, 1, k); buf[-k:] *= np.linspace(1, 0, k)
    wav_path = os.path.join(OUT, name + ".wav")
    with wave.open(wav_path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((buf * 32000).astype(np.int16).tobytes())
    ogg = os.path.join(OUT, name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav_path, "-c:a", "libvorbis", "-q:a", "1", ogg], check=True)
    os.remove(wav_path)
    print(name, os.path.getsize(ogg) // 1024, "KB")


def map_theme():
    """Gentle pastoral loop in D dorian: plucked lute arpeggios + soft pads + a folk tune."""
    bpm = 96; beat = 60 / bpm; bars = 16
    buf = np.zeros(int(bars * 4 * beat * SR) + SR)
    chords = [["D3", "A3", "D4", "F4"], ["C3", "G3", "C4", "E4"], ["A#2", "F3", "A#3", "D4"], ["C3", "G3", "C4", "E4"]] * 2 + \
             [["F3", "C4", "F4", "A4"], ["C3", "G3", "C4", "E4"], ["D3", "A3", "D4", "F4"], ["A2", "E3", "A3", "C#4"]] * 2
    for b, ch in enumerate(chords):
        t0 = b * 4 * beat
        place(buf, pad(hz(ch[0]) , 4 * beat, 0.07), t0)
        place(buf, pad(hz(ch[2]), 4 * beat, 0.05), t0)
        pattern = [0, 1, 2, 3, 2, 1, 2, 3]
        for k, p in enumerate(pattern):
            place(buf, pluck(hz(ch[p]), beat * 1.5, 0.16), t0 + k * beat / 2)
    melody = ["D5:2", "E5:1", "F5:1", "E5:2", "D5:1", "C5:1", "D5:3", "A4:1", "C5:2", "D5:1", "E5:1", "F5:2", "E5:2",
              "D5:4", "-:4", "F5:2", "G5:1", "A5:1", "G5:2", "F5:1", "E5:1", "F5:3", "D5:1", "E5:2", "C5:2", "D5:2", "C#5:2", "D5:4", "-:4"]
    t = 4 * 4 * beat
    for m in melody:
        n, d = m.split(":"); d = float(d) * beat
        if n != "-":
            place(buf, pluck(hz(n), d * 1.6, 0.22) + 0, t)
        t += d
    save("map", buf[: int(bars * 4 * beat * SR)])


def battle_theme():
    """Driving loop in D minor: war drums, string ostinato and a brass call."""
    bpm = 138; beat = 60 / bpm; bars = 16
    buf = np.zeros(int(bars * 4 * beat * SR) + SR)
    roots = ["D2", "D2", "A#1", "C2", "D2", "D2", "F2", "A1"] * 2
    for b, r in enumerate(roots):
        t0 = b * 4 * beat
        for k in range(8):
            place(buf, string(hz(r) * (2 if k % 2 else 1), beat / 2 * 0.9, 0.16), t0 + k * beat / 2)
        place(buf, drum("kick", 0.7), t0)
        place(buf, drum("kick", 0.6), t0 + 1.5 * beat)
        place(buf, drum("kick", 0.6), t0 + 2 * beat)
        place(buf, drum("snare", 0.5), t0 + beat)
        place(buf, drum("snare", 0.5), t0 + 3 * beat)
        if b % 4 == 3:
            for k in range(4):
                place(buf, drum("tom", 0.6), t0 + 3 * beat + k * beat / 4)
    call = ["D4:1.5", "D4:0.5", "F4:1", "A4:1", "G4:1.5", "F4:0.5", "E4:2", "F4:1.5", "E4:0.5", "D4:1", "C4:1", "D4:4",
            "A4:1.5", "A4:0.5", "C5:1", "A4:1", "A#4:1.5", "A4:0.5", "G4:2", "A4:1.5", "G4:0.5", "F4:1", "E4:1", "D4:4"]
    t = 8 * 4 * beat
    for m in call:
        n, d = m.split(":"); d = float(d) * beat
        place(buf, brass(hz(n), d * 0.95, 0.16), t)
        t += d
    save("battle", buf[: int(bars * 4 * beat * SR)])


def victory():
    """Short bright fanfare in D major."""
    beat = 60 / 120
    buf = np.zeros(int(5 * SR))
    seq = ["D4:0.5", "D4:0.25", "D4:0.25", "F#4:0.5", "A4:0.5", "D5:1.5", "B4:0.5", "D5:2"]
    t = 0.1
    for m in seq:
        n, d = m.split(":"); d = float(d) * beat
        place(buf, brass(hz(n), d * 0.95, 0.2), t)
        place(buf, brass(hz(n) / 2, d * 0.95, 0.08), t)
        t += d
    place(buf, pad(hz("D3"), 2.2, 0.12), t - 2 * beat)
    place(buf, pad(hz("A3"), 2.2, 0.1), t - 2 * beat)
    place(buf, drum("tom", 0.6), 0.1)
    place(buf, drum("kick", 0.7), t - 2 * beat)
    save("victory", buf, loop_fade=False)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    map_theme(); battle_theme(); victory()
