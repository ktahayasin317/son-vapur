"""Procedurally compose the original audio for Son Vapur.

No samples are downloaded: every pad, ney phrase, plucked kanun note, bell,
gull call, ferry horn and UI cue is synthesised here so the game can be
distributed with its soundtrack under the project's own terms.
"""
from __future__ import annotations

import math
import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "audio"
OUT.mkdir(parents=True, exist_ok=True)
SR = 44100


def midi(n: float) -> float:
    return 440.0 * 2.0 ** ((n - 69.0) / 12.0)


def sec(s: float) -> int:
    return int(round(s * SR))


def add_wrap(buf: np.ndarray, t: float, sig: np.ndarray, gain: float = 1.0):
    """Add sig to circular stereo buffer at time t (seconds)."""
    if sig.ndim == 1:
        sig = np.stack([sig, sig], axis=1)
    idx = int(round(t * SR)) % len(buf)
    n = len(sig)
    first = min(n, len(buf) - idx)
    buf[idx:idx + first] += sig[:first] * gain
    if first < n:
        rest = n - first
        while rest > 0:
            m = min(rest, len(buf))
            buf[:m] += sig[first:first + m] * gain
            first += m
            rest -= m


def stereo(sig: np.ndarray, pan_value: float = 0.0):
    """Constant-power pan: -1 left, +1 right."""
    p = max(-1.0, min(1.0, pan_value))
    a = (p + 1.0) * math.pi / 4.0
    return np.stack([sig * math.cos(a), sig * math.sin(a)], axis=1)


def fade_env(n: int, attack: int, release: int):
    env = np.ones(n, dtype=np.float64)
    if attack > 0:
        a = min(attack, n)
        env[:a] = 0.5 - 0.5 * np.cos(np.linspace(0, math.pi, a))
    if release > 0:
        r = min(release, n)
        env[-r:] *= 0.5 + 0.5 * np.cos(np.linspace(0, math.pi, r))
    return env


def periodic_noise(n: int, fmin: float, fmax: float, seed: int, slope: float = 0.0):
    rng = np.random.default_rng(seed)
    spec = rng.standard_normal(n // 2 + 1) + 1j * rng.standard_normal(n // 2 + 1)
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    mag = np.zeros_like(freqs)
    band = (freqs >= fmin) & (freqs <= fmax)
    mag[band] = 1.0 / np.maximum(freqs[band], 1.0) ** slope
    # soft band edges
    mag *= 0.5 + 0.5 * np.cos(np.linspace(0, math.pi, len(freqs))) if False else 1.0
    sig = np.fft.irfft(spec * mag, n)
    sig /= max(1e-9, np.max(np.abs(sig)))
    return sig


def make_ir(seconds: float, decay: float, seed: int, cutoff: float = 4200.0):
    n = sec(seconds)
    rng = np.random.default_rng(seed)
    t = np.arange(n) / SR
    env = np.exp(-decay * t) * (1.0 - np.exp(-t * 40.0))
    ir = np.zeros((n, 2), dtype=np.float64)
    for ch in range(2):
        noise = rng.standard_normal(n)
        # gentle low-pass in the frequency domain
        X = np.fft.rfft(noise)
        f = np.fft.rfftfreq(n, 1.0 / SR)
        X *= 1.0 / (1.0 + (f / cutoff) ** 2)
        lp = np.fft.irfft(X, n)
        ir[:, ch] = lp * env
    ir /= np.sqrt(np.sum(ir ** 2, axis=0, keepdims=True))
    return ir


def circular_reverb(x: np.ndarray, ir: np.ndarray):
    N = len(x)
    out = np.zeros_like(x)
    for ch in range(2):
        X = np.fft.rfft(x[:, ch])
        H = np.fft.rfft(ir[:, ch], N)
        out[:, ch] = np.fft.irfft(X * H, N)
    return out


def pad_tone(freq: float, dur: float, seed: int, detune: float = 0.0012):
    n = sec(dur)
    t = np.arange(n) / SR
    rng = np.random.default_rng(seed)
    attack = sec(min(2.2, dur * 0.35))
    release = sec(min(3.0, dur * 0.4))
    env = fade_env(n, attack, release)
    phases_l = rng.uniform(0, 2 * math.pi, 6)
    phases_r = rng.uniform(0, 2 * math.pi, 6)
    l = np.zeros(n)
    r = np.zeros(n)
    for h in range(1, 6):
        amp = 1.0 / (h ** 1.75)
        l += amp * np.sin(2 * math.pi * freq * (1 + detune) * h * t + phases_l[h - 1])
        r += amp * np.sin(2 * math.pi * freq * (1 - detune) * h * t + phases_r[h - 1])
    lfo = 0.92 + 0.08 * np.sin(2 * math.pi * 0.09 * t + rng.uniform(0, 6.28))
    return np.stack([l * env * lfo, r * env * lfo], axis=1)


def ney_note(freq: float, dur: float, seed: int):
    n = sec(dur)
    t = np.arange(n) / SR
    rng = np.random.default_rng(seed)
    attack = min(0.14, dur * 0.3)
    release = min(0.45, dur * 0.45)
    env = fade_env(n, sec(attack), sec(release))
    # breathy onset and slight pitch scoop into the note
    vib = 1.0 + 0.0045 * np.sin(2 * math.pi * 5.1 * t + rng.uniform(0, 6.28)) * np.minimum(1.0, t / 0.4)
    scoop = 1.0 - 0.018 * np.exp(-t / 0.08)
    inst_f = freq * vib * scoop
    phase = 2 * math.pi * np.cumsum(inst_f) / SR
    sig = (np.sin(phase) + 0.26 * np.sin(2 * phase + 0.4) + 0.09 * np.sin(3 * phase + 1.1)
           + 0.035 * np.sin(4 * phase + 0.2))
    # breath noise: smooth band-limited noise following the envelope
    breath = periodic_noise(n, 900, 3600, seed + 500, slope=0.2)
    sig = sig + 0.06 * breath * np.exp(-t / 0.22)
    trem = 0.92 + 0.08 * np.sin(2 * math.pi * 4.6 * t + 0.7)
    return sig * env * trem


def pluck(freq: float, dur: float, seed: int, velocity: float = 1.0):
    n = sec(dur)
    t = np.arange(n) / SR
    rng = np.random.default_rng(seed)
    sig = np.zeros(n)
    for h in range(1, 9):
        amp = (1.0 / h ** 1.35) * (0.7 + 0.3 * rng.random())
        decay = 2.4 + 0.55 * h
        sig += amp * np.exp(-decay * t) * np.sin(2 * math.pi * freq * h * t + rng.uniform(0, 6.28))
    # crisp pluck transient
    sig += 0.10 * rng.standard_normal(n) * np.exp(-120 * t)
    env = fade_env(n, sec(0.004), sec(min(0.1, dur * 0.2)))
    return sig * env * velocity * 0.5


def add_pad_progression(dry, wet_send, chords, bar_len, seed_base=10, gain=0.052):
    for i, chord in enumerate(chords):
        start = i * bar_len
        for j, note in enumerate(chord):
            f = midi(note)
            dur = bar_len + 0.8
            tone = pad_tone(f, dur, seed_base + i * 17 + j)
            # wider panning for outer chord tones, centre anchored
            pan = (-0.55 + j * (1.1 / max(1, len(chord) - 1))) if len(chord) > 1 else 0.0
            p = pan
            a = (p + 1) * math.pi / 4
            tone[:, 0] *= math.cos(a) * 1.2
            tone[:, 1] *= math.sin(a) * 1.2
            add_wrap(dry, start, tone, gain)
            add_wrap(wet_send, start, tone, gain)
        # sub bass an octave or two beneath the first note
        root = chord[0]
        while root > 47:
            root -= 12
        n = sec(bar_len + 0.4)
        tt = np.arange(n) / SR
        env = fade_env(n, sec(0.8), sec(1.2))
        bass = (np.sin(2 * math.pi * midi(root) * tt) + 0.22 * np.sin(2 * math.pi * midi(root) * 2 * tt + 0.3)) * env
        add_wrap(dry, start, stereo(bass, 0.0), 0.085)
        add_wrap(wet_send, start, stereo(bass, 0.0), 0.02)


def add_melody(dry, wet_send, events, seed_base=100, gain=0.14, pan=0.18):
    for i, (t, note, dur, vel) in enumerate(events):
        f = midi(note)
        sig = ney_note(f, dur, seed_base + i * 11)
        add_wrap(dry, t, stereo(sig, pan), gain * vel)
        add_wrap(wet_send, t, stereo(sig, pan), gain * vel * 1.25)


def add_arpeggio(dry, wet_send, chords, bar_len, seed_base=300, gain=0.075):
    for ci, chord in enumerate(chords):
        start = ci * bar_len
        notes = [chord[0] + 12, chord[2] + 12 if len(chord) > 2 else chord[0] + 19,
                 chord[1] + 12, chord[-1] + 12, chord[2] + 24 if len(chord) > 2 else chord[0] + 31,
                 chord[1] + 12, chord[0] + 24, chord[3] + 12 if len(chord) > 3 else chord[1] + 19]
        step = bar_len / 10.0
        for k, note in enumerate(notes):
            if k in (1, 4, 6) and ci % 3 == 1:
                continue
            tt = start + 0.35 + k * step
            dur = 1.6
            sig = pluck(midi(note), dur, seed_base + ci * 13 + k, velocity=0.85 - 0.035 * k)
            p = -0.35 if k % 2 == 0 else 0.35
            add_wrap(dry, tt, stereo(sig, p), gain)
            add_wrap(wet_send, tt, stereo(sig, p), gain * 1.2)


def add_soft_drum(buf, t, freq=56.0, gain=0.075, seed=99):
    n = sec(0.55)
    tt = np.arange(n) / SR
    rng = np.random.default_rng(seed)
    f = freq * (1.0 + 0.22 * np.exp(-tt / 0.055))
    phase = 2 * math.pi * np.cumsum(f) / SR
    sig = np.sin(phase) * np.exp(-tt * 9.5)
    sig += 0.035 * rng.standard_normal(n) * np.exp(-tt * 60.0)
    sig *= np.minimum(1.0, tt / 0.008)
    add_wrap(buf, t, stereo(sig, 0.0), gain)


def add_water_bed(dry, wet_send, duration, seed=7, gain=0.035):
    n = sec(duration)
    t = np.arange(n) / SR
    lo = periodic_noise(n, 180, 1200, seed, slope=0.35)
    hi = periodic_noise(n, 900, 3800, seed + 2, slope=0.45)
    mod = 0.55 + 0.25 * np.sin(2 * math.pi * 0.11 * t) + 0.13 * np.sin(2 * math.pi * 0.071 * t + 1.3)
    mod2 = 0.45 + 0.30 * np.sin(2 * math.pi * 0.16 * t + 0.8)
    # slightly different L/R noise keeps the water bed wide and natural
    l = lo * mod + hi * 0.24 * mod2
    r = np.roll(lo, sec(0.7)) * (1.0 - 0.2 * (mod - 0.55)) + np.roll(hi, sec(1.1)) * 0.24 * mod2
    sig = np.stack([l, r], axis=1)
    dry += sig * gain
    wet_send += sig * gain * 0.2


def write_wav(path: Path, stereo_data: np.ndarray, sr: int = SR, target_peak: float = 0.94):
    data = np.asarray(stereo_data, dtype=np.float64)
    if data.ndim == 1:
        data = np.stack([data, data], axis=1)
    peak = float(np.max(np.abs(data))) or 1.0
    data = data / peak * target_peak
    # tiny fade to avoid clicks in one-shots
    n = len(data)
    f = min(sec(0.004), n // 8)
    if f > 0:
        data[:f] *= np.linspace(0, 1, f)[:, None]
        data[-f:] *= np.linspace(1, 0, f)[:, None]
    pcm = np.clip(data * 32767.0, -32768, 32767).astype("<i2")
    with wave.open(str(path), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(pcm.tobytes())
    rms = float(np.sqrt(np.mean(data ** 2)))
    print(f"{path.name:28s} {len(data)/sr:6.1f}s peak={target_peak:.2f} rms={rms:.3f} size={path.stat().st_size/1e6:.2f}MB")


def finish_music(path, dry, wet_send, ir, wet_level=0.34):
    wet = circular_reverb(wet_send, ir)
    mix = dry + wet * wet_level
    # gentle high-pass to remove sub-rumble below ~24 Hz (circular via FFT)
    N = len(mix)
    F = np.fft.rfft(mix, axis=0)
    freqs = np.fft.rfftfreq(N, 1.0 / SR)
    hp = np.clip((freqs - 20.0) / 16.0, 0.0, 1.0)
    F *= hp[:, None]
    mix = np.fft.irfft(F, N, axis=0)
    # target RMS around -17 dBFS then peak-normalise softly with tanh ceiling
    rms = float(np.sqrt(np.mean(mix[: sec(8.0)] ** 2))) or 1.0
    mix *= 0.12 / rms
    mix = np.tanh(mix * 1.15) / 1.15
    write_wav(path, mix, target_peak=0.94)


def compose_nocturne():
    dur = 64.0
    N = sec(dur)
    dry = np.zeros((N, 2))
    wet = np.zeros((N, 2))
    bar = 8.0
    # D minor coloured with Phrygian / Hicaz passing tones (D, Eb, F#, G, A, Bb, C)
    chords = [
        [50, 57, 62, 65, 64],      # Dm(add9)  D3 A3 D4 F4 E4
        [46, 53, 57, 62, 60],      # Bbmaj7    Bb2 F3 A3 D4 C4
        [43, 50, 53, 58, 57],      # Gm9       G2 D3 F3 Bb3 A3
        [45, 52, 55, 62, 61],      # A7sus/Phrygian colour
        [50, 57, 65, 69, 67],      # Dm        D3 A3 F4 A4 G4
        [48, 55, 60, 64, 62],      # C(add9)   C3 G3 C4 E4 D4
        [46, 53, 60, 65, 62],      # Bbmaj7    Bb2 F3 C4 F4 D4
        [45, 52, 57, 62, 60],      # Asus4     A2 E3 A3 D4 C4
    ]
    add_pad_progression(dry, wet, chords, bar, seed_base=20, gain=0.050)
    add_water_bed(dry, wet, dur, seed=7, gain=0.030)
    # Sparse low frame-drum heartbeat, one soft pulse per bar, accent every second bar.
    for i in range(int(dur / bar)):
        add_soft_drum(dry, i * bar + 0.2, freq=54.0, gain=0.060 if i % 2 == 0 else 0.042, seed=90 + i)
        add_soft_drum(dry, i * bar + 4.0, freq=68.0, gain=0.026, seed=200 + i)
    events = [
        (1.4, 74, 3.0, 0.56), (4.5, 77, 1.5, 0.48), (6.2, 76, 1.6, 0.44),
        (8.6, 74, 2.4, 0.50), (11.2, 70, 1.8, 0.45), (13.4, 69, 2.2, 0.44),
        (16.3, 67, 1.8, 0.45), (18.4, 70, 1.2, 0.45), (19.8, 74, 2.4, 0.50), (22.4, 72, 1.8, 0.44),
        (24.5, 69, 2.2, 0.45), (27.0, 73, 1.4, 0.42), (28.8, 76, 2.8, 0.50),
        (32.5, 74, 2.6, 0.50), (35.4, 69, 1.4, 0.40), (37.0, 77, 2.4, 0.48),
        (40.4, 76, 2.0, 0.45), (42.7, 67, 1.5, 0.40), (44.5, 72, 2.7, 0.45),
        (48.3, 74, 2.0, 0.48), (50.5, 77, 1.5, 0.45), (52.2, 70, 2.8, 0.45),
        (56.3, 69, 2.4, 0.45), (58.9, 67, 1.4, 0.42), (60.5, 65, 1.3, 0.38), (61.9, 64, 1.5, 0.35),
    ]
    add_melody(dry, wet, events, seed_base=500, gain=0.105, pan=0.16)
    add_arpeggio(dry, wet, chords, bar, seed_base=700, gain=0.070)
    # Distant ferry horn swells (part of the loop, processed with the same reverb)
    for t0, n0, p in ((12.6, 45, -0.3), (45.2, 42, 0.35)):
        durh = 3.6
        n = sec(durh)
        tt = np.arange(n) / SR
        env = fade_env(n, sec(0.65), sec(1.25))
        f0 = midi(n0)
        horn = (np.sin(2 * math.pi * f0 * tt) + 0.45 * np.sin(2 * math.pi * f0 * 1.5 * tt + 0.5)
                + 0.2 * np.sin(2 * math.pi * f0 * 2.0 * tt + 1.2))
        horn *= env * (0.9 + 0.1 * np.sin(2 * math.pi * 3.1 * tt))
        add_wrap(dry, t0, stereo(horn, p), 0.045)
        add_wrap(wet, t0, stereo(horn, p), 0.10)
    ir = make_ir(2.8, 2.6, seed=41, cutoff=3600)
    finish_music(OUT / "bosphorus_nocturne.wav", dry, wet, ir, wet_level=0.40)


def compose_finale():
    dur = 36.0
    N = sec(dur)
    dry = np.zeros((N, 2))
    wet = np.zeros((N, 2))
    bar = 9.0
    chords = [
        [41, 48, 57, 60, 64],   # Fmaj7
        [36, 43, 52, 55, 62],   # C(add9)
        [38, 45, 53, 57, 62],   # Dm7
        [46, 53, 57, 60, 65],   # Bb
    ]
    add_pad_progression(dry, wet, chords, bar, seed_base=900, gain=0.058)
    add_water_bed(dry, wet, dur, seed=77, gain=0.028)
    events = [
        (0.7, 76, 2.2, 0.45), (3.0, 77, 2.0, 0.48), (5.1, 81, 3.0, 0.5),
        (9.6, 79, 2.4, 0.45), (12.2, 76, 2.2, 0.42), (14.6, 74, 2.8, 0.45),
        (18.4, 74, 2.2, 0.45), (20.8, 77, 1.6, 0.42), (22.6, 81, 2.5, 0.48),
        (27.3, 79, 2.0, 0.45), (29.5, 77, 1.7, 0.42), (31.3, 74, 2.0, 0.4), (33.5, 72, 1.8, 0.38),
    ]
    add_melody(dry, wet, events, seed_base=1300, gain=0.11, pan=-0.12)
    add_arpeggio(dry, wet, chords, bar, seed_base=1500, gain=0.064)
    ir = make_ir(2.8, 2.5, seed=45, cutoff=4200)
    finish_music(OUT / "sabaha_karsi_finale.wav", dry, wet, ir, wet_level=0.42)


# ---------------------------------------------------------------------------
# One-shot cues
# ---------------------------------------------------------------------------

def one_shot(name, sig, target_peak=0.9, pad_tail=0.0, normalize=True):
    sig = np.asarray(sig, dtype=np.float64)
    if pad_tail > 0:
        n = sec(pad_tail)
        sig = np.concatenate([sig, np.zeros(n)])
    if sig.ndim == 1:
        sig = np.stack([sig, sig], axis=1)
    if normalize:
        sig = sig / (np.max(np.abs(sig)) or 1.0) * target_peak
    write_wav(OUT / name, sig, target_peak=1.0)


def simple_reverb_mono(sig, seconds=1.6, seed=1, mix=0.28):
    ir = make_ir(seconds, 3.0, seed, cutoff=4500)
    st = stereo(sig, 0.0)
    # zero-padded linear convolution via FFT
    N = len(st) + len(ir)
    out = np.zeros((N, 2))
    for ch in range(2):
        X = np.fft.rfft(st[:, ch], N)
        H = np.fft.rfft(ir[:, ch], N)
        out[:, ch] = np.fft.irfft(X * H, N)
    wet = np.zeros_like(out)
    wet[:len(st) + len(ir)] = out
    dry = np.zeros_like(wet)
    dry[:len(st)] = st
    return dry + wet * mix


def make_sfx():
    # UI click / hover / back / choose
    for name, f1, f2, dur, gain_decay in (("ui_click.wav", 1480, 2220, 0.10, 55), ("ui_hover.wav", 2100, 2800, 0.055, 85),
                                         ("ui_back.wav", 740, 1110, 0.12, 46)):
        n = sec(dur)
        t = np.arange(n) / SR
        sig = (np.sin(2 * math.pi * f1 * t) + 0.45 * np.sin(2 * math.pi * f2 * t + 0.6)) * np.exp(-gain_decay * t)
        sig += 0.18 * np.random.default_rng(5).standard_normal(n) * np.exp(-300 * t)
        one_shot(name, sig, target_peak=0.55)

    n = sec(0.25)
    t = np.arange(n) / SR
    sig = (np.sin(2 * math.pi * 620 * t) + 0.6 * np.sin(2 * math.pi * 930 * t + 0.4)) * np.exp(-24 * t) * (1 - np.exp(-t * 500))
    one_shot("choose.wav", sig, target_peak=0.65)

    # arrival soft chime + splash
    n = sec(1.3)
    t = np.arange(n) / SR
    sig = sum(a * np.sin(2 * math.pi * f * t) * np.exp(-d * t) for f, a, d in
              ((659.25, 0.5, 4.0), (987.77, 0.3, 5.0), (1318.5, 0.2, 6.0), (1975.5, 0.08, 8.0)))
    splash = np.random.default_rng(11).standard_normal(n) * np.exp(-16 * t) * 0.22
    sig = sig * (1 - np.exp(-t * 90)) + splash
    sig = simple_reverb_mono(sig, 1.2, 12, 0.22)
    one_shot("arrive.wav", sig, target_peak=0.75)

    # water bump
    n = sec(0.35)
    t = np.arange(n) / SR
    noise = np.random.default_rng(13).standard_normal(n)
    X = np.fft.rfft(noise)
    f = np.fft.rfftfreq(n, 1.0 / SR)
    X *= np.exp(-(f / 900.0) ** 2)
    noise = np.fft.irfft(X, n)
    sig = noise * np.exp(-10 * t) * (1 - np.exp(-t * 80)) + 0.3 * np.sin(2 * math.pi * 130 * t) * np.exp(-20 * t)
    one_shot("water_hit.wav", sig, target_peak=0.5)

    # gull call, two descending syllables
    n = sec(1.4)
    t = np.arange(n) / SR
    sig = np.zeros(n)
    for k, (t0, t1, f_hi, f_lo, amp) in enumerate(((0.0, 0.42, 1650, 1020, 1.0), (0.50, 1.05, 1500, 880, 0.8), (1.08, 1.26, 1380, 1050, 0.45))):
        mask = (t >= t0) & (t <= t1)
        lt = t[mask] - t0
        u = lt / (t1 - t0)
        f = f_hi + (f_lo - f_hi) * (u ** 0.7) + 45 * np.sin(2 * math.pi * 26 * lt)
        ph = 2 * math.pi * np.cumsum(f) / SR
        env = np.sin(math.pi * u) ** 0.8 * (0.75 + 0.25 * np.exp(-lt * 4))
        sig[mask] += amp * env * (np.sin(ph) + 0.38 * np.sin(2 * ph + 0.6) + 0.16 * np.sin(3 * ph + 0.3))
    # airy noise breath
    nz = periodic_noise(n, 1400, 4500, 33, slope=0.3) * np.maximum(0, sig) * 0.12
    sig = sig + nz
    sig = simple_reverb_mono(sig, 1.8, 34, 0.28)
    one_shot("gull.wav", sig, target_peak=0.7)

    # distant gull (lower, softer, single call)
    n = sec(1.05)
    t = np.arange(n) / SR
    u = t / (n / SR)
    f = 1160 - 300 * (u ** 0.7) + 25 * np.sin(2 * math.pi * 19 * t)
    ph = 2 * math.pi * np.cumsum(f) / SR
    sig = np.sin(math.pi * u) ** 1.2 * (np.sin(ph) + 0.28 * np.sin(2 * ph + 0.3))
    sig = simple_reverb_mono(sig, 2.0, 35, 0.45)
    one_shot("gull_far.wav", sig, target_peak=0.42)

    # ferry bell, two strikes
    n = sec(2.6)
    t = np.arange(n) / SR
    sig = np.zeros(n)
    for k, t0 in enumerate((0.02, 0.48)):
        lt = t - t0
        mask = lt >= 0
        tt = lt[mask]
        f0 = 720.0 if k == 0 else 728.0
        for ratio, amp, dec in ((1.0, 0.65, 2.4), (2.01, 0.35, 3.1), (2.73, 0.26, 4.2), (4.07, 0.15, 6.0), (5.43, 0.09, 8.0)):
            sig[mask] += amp * np.sin(2 * math.pi * f0 * ratio * tt + ratio * 0.8) * np.exp(-dec * tt)
    sig *= np.minimum(1.0, t / 0.005)
    sig = simple_reverb_mono(sig, 2.2, 50, 0.30)
    one_shot("bell.wav", sig, target_peak=0.8)

    # low ferry horn / foghorn swell
    n = sec(3.7)
    t = np.arange(n) / SR
    env = fade_env(n, sec(0.45), sec(1.2))
    f0 = midi(40)  # E2 ~ 82.4 Hz
    sig = (np.sin(2 * math.pi * f0 * t) + 0.55 * np.sin(2 * math.pi * f0 * 1.5 * t + 0.3)
           + 0.28 * np.sin(2 * math.pi * f0 * 2 * t + 1.0) + 0.16 * np.sin(2 * math.pi * f0 * 2.98 * t + 0.2))
    sig *= env * (0.88 + 0.12 * np.sin(2 * math.pi * 2.6 * t))
    sig += 0.04 * periodic_noise(n, 150, 900, 61, slope=0.4) * env
    sig = simple_reverb_mono(sig, 2.6, 62, 0.35)
    one_shot("horn.wav", sig, target_peak=0.82)

    # lantern ignition: airy rise + shimmering chimes
    n = sec(2.3)
    t = np.arange(n) / SR
    whoosh = periodic_noise(n, 300, 2800, 71, slope=0.25) * (np.exp(-((t - 0.28) / 0.22) ** 2))
    sig = 0.35 * whoosh
    for i, (f, a, d, delay) in enumerate(((587.3, 0.35, 2.2, 0.25), (880.0, 0.28, 2.4, 0.34), (1174.7, 0.22, 2.8, 0.42),
                                          (1479.98, 0.16, 3.2, 0.5), (1760.0, 0.10, 3.8, 0.58), (2349.3, 0.06, 4.5, 0.66))):
        tt = np.maximum(0.0, t - delay)
        sig += a * np.sin(2 * math.pi * f * tt + i) * np.exp(-d * tt) * (t >= delay) * (1 - np.exp(-tt * 180))
    sig += 0.25 * np.sin(2 * math.pi * 110 * t) * np.exp(-((t - 0.35) / 0.3) ** 2)
    sig = simple_reverb_mono(sig, 2.4, 72, 0.38)
    one_shot("lantern.wav", sig, target_peak=0.82)

    # tuning success: bright chord shimmer
    n = sec(1.8)
    t = np.arange(n) / SR
    sig = np.zeros(n)
    for i, (f, a) in enumerate(((587.3, 0.4), (880.0, 0.34), (1174.7, 0.28), (1479.98, 0.22), (1760.0, 0.16), (2349.3, 0.1))):
        tt = np.maximum(0.0, t - i * 0.045)
        sig += a * np.sin(2 * math.pi * f * tt) * np.exp(-3.2 * tt) * (t >= i * 0.045) * (1 - np.exp(-tt * 300))
    sig = simple_reverb_mono(sig, 2.0, 81, 0.34)
    one_shot("tune_hit.wav", sig, target_peak=0.8)

    # tuning miss: muted low note, gentle not punitive
    n = sec(0.65)
    t = np.arange(n) / SR
    sig = np.sin(2 * math.pi * 196 * t) * np.exp(-8 * t) + 0.35 * np.sin(2 * math.pi * 147 * t) * np.exp(-7 * t)
    sig *= 1 - np.exp(-t * 140)
    one_shot("tune_miss.wav", sig, target_peak=0.45)

    # success arpeggio for completing a beacon / finale
    n = sec(2.4)
    t = np.arange(n) / SR
    sig = np.zeros(n)
    for i, (f, a) in enumerate(((293.66, 0.35), (440.0, 0.34), (587.33, 0.30), (698.46, 0.26), (880.0, 0.22), (1174.7, 0.16))):
        ph = (i * 0.11)
        tt = np.maximum(0.0, t - ph)
        sig += a * np.sin(2 * math.pi * f * tt) * np.exp(-1.9 * tt) * (t >= ph) * (1 - np.exp(-tt * 220))
    sig = simple_reverb_mono(sig, 2.6, 91, 0.38)
    one_shot("success.wav", sig, target_peak=0.82)

    # paper / page
    n = sec(0.36)
    t = np.arange(n) / SR
    sig = periodic_noise(n, 900, 5000, 111, slope=0.15) * np.sin(math.pi * t / (n / SR)) ** 1.5
    sig += 0.15 * periodic_noise(n, 2500, 7000, 112, slope=0.1) * np.exp(-((t - 0.15) / 0.07) ** 2)
    one_shot("paper.wav", sig, target_peak=0.38)

    # soft denial
    n = sec(0.22)
    t = np.arange(n) / SR
    sig = np.sin(2 * math.pi * 160 * t) * np.exp(-18 * t) + 0.4 * np.sin(2 * math.pi * 118 * t) * np.exp(-16 * t)
    one_shot("deny.wav", sig, target_peak=0.35)


if __name__ == "__main__":
    print("Composing Bosphorus Nocturne...")
    compose_nocturne()
    print("Composing finale...")
    compose_finale()
    print("Rendering one-shots...")
    make_sfx()
    print("Audio complete.")
