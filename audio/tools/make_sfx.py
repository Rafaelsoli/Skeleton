"""Sintetiza todos os sons do Ossuário (sem arquivos externos, sem licença de terceiros).

Uso:  python audio/tools/make_sfx.py
Gera audio/sfx/*.wav e audio/music/ambiente.ogg (precisa de numpy; ffmpeg para o .ogg).
Cada som é uma "receita" pequena: ruído filtrado + tons + envelopes. Mexa à vontade.
"""
import os
import subprocess
import wave

import numpy as np

SR = 44100
ROOT = os.path.join(os.path.dirname(__file__), "..")
rng = np.random.default_rng(7)


# ---------------- blocos básicos ----------------

def t(dur):
    return np.arange(int(SR * dur)) / SR


def noise(dur):
    return rng.uniform(-1, 1, int(SR * dur))


def brown(dur):
    w = rng.normal(0, 1, int(SR * dur))
    b = np.cumsum(w)
    b -= np.convolve(b, np.ones(2000) / 2000, mode="same")   # tira a deriva
    return b / (np.max(np.abs(b)) + 1e-9)


def lowpass(x, cutoff):
    """Filtro de 1 polo; cutoff pode ser número ou array (varredura)."""
    c = np.broadcast_to(np.asarray(cutoff, dtype=float), x.shape)
    a = 1.0 - np.exp(-2 * np.pi * c / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += a[i] * (x[i] - acc)
        y[i] = acc
    return y


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def bandpass(x, lo, hi):
    return lowpass(highpass(x, lo), hi)


def sweep(f0, f1, dur, shape="exp"):
    n = int(SR * dur)
    if shape == "exp":
        f = f0 * (f1 / f0) ** np.linspace(0, 1, n)
    else:
        f = np.linspace(f0, f1, n)
    return f


def tone(freq, dur, kind="sine"):
    f = np.broadcast_to(np.asarray(freq, dtype=float), (int(SR * dur),))
    ph = 2 * np.pi * np.cumsum(f) / SR
    if kind == "sine":
        return np.sin(ph)
    if kind == "tri":
        return 2 / np.pi * np.arcsin(np.sin(ph))
    if kind == "saw":
        return 2 * ((ph / (2 * np.pi)) % 1.0) - 1
    if kind == "square":
        return np.sign(np.sin(ph))


def env(dur, attack=0.002, decay=None, curve=4.0):
    n = int(SR * dur)
    e = np.ones(n)
    a = max(int(SR * attack), 1)
    e[:a] = np.linspace(0, 1, a)
    d = np.linspace(0, 1, n - a)
    e[a:] = np.exp(-curve * d) * (1 - d)
    return e


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:len(p)] += p
    return out


def at(x, delay):
    return np.concatenate([np.zeros(int(SR * delay)), x])


def bell(freq, dur, bright=1.0):
    """Sino/carrilhão: parciais inarmônicas com decaimento."""
    parts = [(1.0, 1.0), (2.76, 0.45 * bright), (5.4, 0.25 * bright), (8.9, 0.12 * bright)]
    out = np.zeros(int(SR * dur))
    for ratio, amp in parts:
        out += amp * tone(freq * ratio, dur) * env(dur, 0.002, curve=3 + ratio)
    return out


def crackle(dur, density=60, cutoff=3000):
    """Estalos de osso: impulsos aleatórios filtrados."""
    n = int(SR * dur)
    x = np.zeros(n)
    for _ in range(int(density * dur)):
        i = rng.integers(0, n - 200)
        x[i:i + 60] += rng.uniform(-1, 1, 60) * np.linspace(1, 0, 60) * rng.uniform(0.3, 1)
    return bandpass(x, 400, cutoff)


def norm(x, peak=0.9):
    m = np.max(np.abs(x))
    return x * (peak / m) if m > 0 else x


def fade(x, ms=4):
    n = int(SR * ms / 1000)
    x = x.copy()
    x[-n:] *= np.linspace(1, 0, n)
    return x


MELLOW_HZ = 2400   # tudo passa por um passa-baixa íngreme: som mais grave e sem chiado


def save(name, x, peak=0.9, cutoff=MELLOW_HZ):
    for _ in range(3):              # 3 estágios = corte de ~18 dB/oitava
        x = lowpass(x, cutoff)
    x = fade(norm(x, peak))
    path = os.path.join(ROOT, "sfx", name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())


# ---------------- efeitos ----------------

def sfx():
    """Versão grave e sutil: cortes de frequência baixos, ataques macios, nada de cliques agudos."""
    # passos: só o "tum" abafado
    for i in range(3):
        d = 0.11
        body = lowpass(lowpass(noise(d), 260 + i * 40), 400) * env(d, 0.004, curve=8)
        save(f"step_{i + 1}", body, 0.4)

    d = 0.2
    save("jump", lowpass(bandpass(noise(d), 120, sweep(300, 900, d)), 1200) * env(d, 0.02, curve=3), 0.38)

    d = 0.5
    whoosh = lowpass(bandpass(noise(d), 120, sweep(250, 1100, d)), 1400) * env(d, 0.02, curve=3)
    chime = mix(bell(330, 0.5, 0.25) * 0.35, at(bell(494, 0.45, 0.25) * 0.22, 0.05))
    save("double_jump", mix(whoosh, chime), 0.45)

    d = 0.22
    thud = lowpass(lowpass(noise(d), 160), 220) * env(d, 0.003, curve=7) * 2.0
    thump = tone(sweep(80, 38, d), d) * env(d, 0.003, curve=7)
    save("land", mix(thud, thump, at(lowpass(crackle(0.12, 50, 1500), 1200) * 0.25, 0.012)), 0.55)

    d = 0.26
    save("dash", lowpass(bandpass(noise(d), 120, sweep(1400, 250, d)), 1600) * env(d, 0.012, curve=2.5), 0.45)

    d = 0.17
    body = tone(sweep(150, 70, d), d) * env(d, 0.01, curve=5) * 0.4
    save("swing", mix(lowpass(bandpass(noise(d), 200, sweep(1800, 450, d)), 2000) * env(d, 0.012, curve=3), body), 0.42)

    d = 0.38
    swoosh = lowpass(bandpass(noise(d), 100, sweep(1300, 260, d)), 1600) * env(d, 0.015, curve=2.5)
    shimmer = (tone(440 + 8 * np.sin(2 * np.pi * 6 * t(d)), d) * 0.5 + tone(660, d) * 0.25) * env(d, 0.03, curve=5)
    low = tone(sweep(110, 42, d), d) * env(d, 0.01, curve=4) * 0.7
    save("swing_scythe", mix(swoosh, shimmer * 0.22, low), 0.5)

    d = 0.2
    crunch = lowpass(lowpass(noise(d), 1100), 1400) * env(d, 0.002, curve=10)
    thump = tone(sweep(95, 40, d), d) * env(d, 0.002, curve=6) * 1.3
    save("hit", mix(crunch * 0.8, thump), 0.65)

    d = 0.28
    save("pogo", mix(lowpass(noise(0.08), 700) * env(0.08, 0.002, curve=8),
                     tone(sweep(220, 330, d), d, "tri") * env(d, 0.004, curve=6) * 0.45), 0.45)

    d = 0.5
    crunch = lowpass(crackle(0.25, 110, 2200), 1800)
    low = tone(sweep(110, 38, d), d) * env(d, 0.003, curve=4) * 1.2
    sting = mix(tone(146.8, d), tone(155.6, d)) * env(d, 0.01, curve=6) * 0.18
    save("hurt", mix(crunch * 0.7, low, sting), 0.7)

    d = 0.3
    save("rib_break", lowpass(crackle(0.24, 150, 2600), 2000), 0.45)

    d = 0.45
    snap = lowpass(bandpass(noise(0.04), 400, 2500), 2200) * env(0.04, 0.002, curve=3)
    save("bone_break", mix(snap, lowpass(crackle(0.35, 100, 2200), 1800), tone(sweep(70, 32, d), d) * env(d, 0.003, curve=5)), 0.7)

    d = 1.5
    parts = [at(lowpass(crackle(0.25, 120, 2000), 1600) * (1 - k / 7), k * 0.12) for k in range(7)]
    boom = lowpass(lowpass(noise(d), 120), 160) * env(d, 0.02, curve=4) * 1.8
    fall = tone(sweep(180, 40, d), d, "tri") * env(d, 0.02, curve=3) * 0.25
    save("death", mix(boom, fall, *parts), 0.75)

    d = 1.0
    rumble = lowpass(brown(d), 140) * np.sin(np.linspace(0, np.pi, int(SR * d))) * 1.5
    crumbles = mix(*[at(lowpass(crackle(0.12, 70, 1500), 1000) * 0.6, k * 0.13) for k in range(6)])
    save("rise", mix(rumble, crumbles), 0.6)

    notes = [523.3, 659.3, 784.0]
    save("pickup", mix(*[at(bell(f, 0.7, 0.25) * 0.6, i * 0.07) for i, f in enumerate(notes)]), 0.45)

    d = 2.2
    arp = mix(*[at(bell(f, 1.3, 0.3) * 0.5, i * 0.11) for i, f in enumerate([261.6, 329.6, 392.0, 523.3, 659.3])])
    low = bell(65.4, d, 0.3) * 0.9
    air = lowpass(highpass(noise(d), 1500), 3000) * env(d, 0.4, curve=3) * 0.06
    save("pickup_legendary", mix(arp, low, air), 0.55)

    for i, f in enumerate([880, 988]):
        d = 0.16
        save(f"fragment_{i + 1}", mix(tone(f, d), tone(f * 2, d) * 0.15) * env(d, 0.003, curve=9), 0.22)

    d = 0.25
    save("cross_hit", mix(tone(sweep(170, 120, d), d) * env(d, 0.003, curve=8),
                          lowpass(bandpass(noise(d), 250, 1200), 1400) * env(d, 0.002, curve=12), lowpass(crackle(0.15, 50, 1800), 1500) * 0.4), 0.6)
    d = 1.0
    save("cross_break", mix(*[at(lowpass(crackle(0.3, 120, 2200), 1800) * (1 - k / 5), k * 0.08) for k in range(5)],
                            lowpass(noise(d), 200) * env(d, 0.004, curve=5), bell(196, 0.9, 0.3) * 0.3), 0.7)
    d = 0.5
    save("dummy_break", mix(lowpass(bandpass(noise(d), 150, 1500), 1600) * env(d, 0.004, curve=6), lowpass(crackle(0.3, 70, 1800), 1500) * 0.5), 0.6)

    d = 0.06
    save("ui_move", mix(tone(sweep(420, 380, d), d) * env(d, 0.002, curve=10), lowpass(noise(d), 900) * env(d, 0.001, curve=12) * 0.3), 0.22)
    d = 0.45
    save("ui_equip", mix(lowpass(noise(0.06), 700) * env(0.06, 0.002, curve=8), at(bell(330, 0.4, 0.2) * 0.45, 0.02)), 0.42)
    d = 0.35
    save("ui_open", lowpass(bandpass(noise(d), 100, sweep(200, 800, d)), 1000) * env(d, 0.04, curve=3), 0.3)
    save("ui_close", lowpass(bandpass(noise(d), 100, sweep(800, 200, d)), 1000) * env(d, 0.02, curve=3), 0.3)

    d = 0.8
    save("heal", mix(*[at(tone(f, 0.5) * env(0.5, 0.02, curve=5) * 0.5, i * 0.06) for i, f in enumerate([330, 392, 494, 587])]), 0.38)

    d = 3.5
    drone = mix(*[lowpass(tone(f * (1 + det), d, "saw"), 400) for f in (55, 82.4) for det in (-0.004, 0.004)])
    swell = np.sin(np.linspace(0, np.pi, int(SR * d))) ** 0.7
    toll = mix(bell(110, 3.0, 0.5), at(bell(103.8, 2.4, 0.5) * 0.6, 0.9))
    save("death_sting", mix(drone * swell * 0.4, toll * 0.7), 0.7)

    # --- magias ---
    d = 0.32   # osso arremessado: whoosh girando + estalo seco
    whirl = lowpass(bandpass(noise(d), 180, 900), 1100) * (0.6 + 0.4 * np.sin(2 * np.pi * 22 * t(d))) * env(d, 0.01, curve=3)
    save("spell_bone", mix(whirl, lowpass(noise(0.05), 900) * env(0.05, 0.001, curve=10) * 0.7), 0.5)
    d = 0.7    # corte espectral: varredura fantasma descendo + coro grave
    ghost = mix(*[tone(sweep(f, f * 0.6, d), d) * env(d, 0.02, curve=3) * 0.25 for f in (220, 277, 330)])
    rush = lowpass(bandpass(noise(d), 150, sweep(1600, 300, d)), 1700) * env(d, 0.01, curve=3)
    save("spell_spectral", mix(ghost, rush * 0.8), 0.6)
    d = 0.9    # tremor: estrondo grave + pedras
    boom = tone(sweep(60, 28, d), d) * env(d, 0.004, curve=4)
    rubble = mix(*[at(lowpass(crackle(0.25, 90, 1600), 1300) * (0.6 - k * 0.1), k * 0.09) for k in range(5)])
    save("spell_quake", mix(boom, lowpass(noise(d), 300) * env(d, 0.005, curve=5) * 0.8, rubble), 0.75)
    d = 1.4    # costela nova: estalo + sino grave crescendo
    toll = mix(bell(147, d, 0.3) * 0.7, at(bell(220, d - 0.2, 0.25) * 0.45, 0.12), at(bell(294, d - 0.3, 0.2) * 0.35, 0.24))
    swell = tone(sweep(55, 82, d), d) * env(d, 0.25, curve=2) * 0.5
    save("rib_take", mix(lowpass(crackle(0.12, 140, 2000), 1600) * 0.6, at(toll, 0.03), swell), 0.65)
    d = 0.5    # batida de coração (vida baixa)
    beat = lambda: tone(sweep(62, 40, 0.16), 0.16) * env(0.16, 0.004, curve=6)
    save("heartbeat", mix(beat(), at(beat() * 0.7, 0.2)), 0.6)
    d = 0.45   # brasa pronta: brilho curto e quente
    save("ember_ready", mix(bell(392, d, 0.2) * 0.5, lowpass(crackle(d, 40, 1800), 1500) * env(d, 0.01, curve=4) * 0.4), 0.32)

    # --- cemitério / descanso ---
    d = 1.1    # fogueira acendendo: sopro grave + estalos
    whoomp = lowpass(bandpass(noise(d), 60, sweep(300, 1400, d)), 1500) * env(d, 0.05, curve=3)
    save("fire_light", mix(whoomp, at(lowpass(crackle(0.9, 50, 2400), 1900) * 0.5, 0.15), tone(sweep(50, 70, d), d) * env(d, 0.1, curve=3) * 0.5), 0.6)
    d = 3.0    # crepitar contínuo (o jogo põe em loop): sem ataque/fade para emendar
    loop = lowpass(crackle(d, 35, 2200), 1700) * 0.6 + lowpass(brown(d), 260) * 0.35
    edge = int(SR * 0.05)
    loop[:edge] *= np.linspace(0, 1, edge); loop[-edge:] *= np.linspace(1, 0, edge)
    save("fire_loop", loop, 0.45)
    d = 0.6    # tampa do caixão: rangido de madeira
    creak = bandpass(noise(d), 300, 900) * (0.5 + 0.5 * np.sin(2 * np.pi * sweep(14, 30, d) * 0 + 2 * np.pi * 26 * t(d))) * env(d, 0.05, curve=2)
    save("coffin_open", mix(lowpass(creak, 1100), at(lowpass(noise(0.08), 500) * env(0.08, 0.002, curve=8), d - 0.1)), 0.45)
    d = 0.35   # corvo: grasnado rouco
    caw = bandpass(tone(sweep(620, 420, d), d, "saw"), 400, 1600) * env(d, 0.02, curve=3)
    save("crow_caw", mix(caw, at(caw * 0.7, 0.4)), 0.4)
    d = 0.5    # asas batendo
    flaps = mix(*[at(lowpass(noise(0.07), 700) * env(0.07, 0.005, curve=6), k * 0.09) for k in range(5)])
    save("crow_flap", flaps, 0.4)
    d = 3.5    # sino da capela
    save("bell", mix(bell(196, d, 0.6), bell(392.5, d * 0.8, 0.4) * 0.4, bell(587, d * 0.6, 0.3) * 0.2, tone(98, d) * env(d, 0.01, curve=3) * 0.3), 0.7)
    d = 6.0    # vento (loop)
    wind = lowpass(bandpass(noise(d), 120, 700), 800) * (0.55 + 0.45 * np.sin(2 * np.pi * 0.33 * t(d)) ** 2)
    edge = int(SR * 0.3)
    wind[:edge] *= np.linspace(0, 1, edge); wind[-edge:] *= np.linspace(1, 0, edge)
    save("wind_loop", wind, 0.5)


# ---------------- música ambiente ----------------

def music(dur=48.0, xfade=4.0):
    total = dur + xfade
    n = int(SR * total)
    tt = np.arange(n) / SR
    # pad grave: Ré menor, serras desafinadas e filtradas, respirando devagar
    pad = np.zeros(n)
    for f in (73.4, 110.0, 146.8, 174.6):
        for det in (-0.003, 0.003):
            pad += tone(f * (1 + det), total, "saw")
    lfo = 0.5 + 0.5 * np.sin(2 * np.pi * tt / 16.0)
    pad = lowpass(pad, 220 + 260 * lfo) * (0.6 + 0.4 * lfo) * 0.12
    # vento
    wind = bandpass(noise(total), 150, 600 + 300 * np.sin(2 * np.pi * tt / 11.0)) \
        * (0.5 + 0.5 * np.sin(2 * np.pi * tt / 7.3 + 1)) * 0.25
    # sinos distantes (pentatônica de Ré menor) e gotas
    scale = [293.7, 349.2, 392.0, 440.0, 523.3, 587.3]
    bells = np.zeros(n)
    tpos = 2.0
    while tpos < total - 6:
        f = scale[rng.integers(0, len(scale))]
        b = bell(f, 5.0, 0.5) * rng.uniform(0.15, 0.3)
        i = int(SR * tpos)
        bells[i:i + len(b)] += b[:n - i]
        tpos += rng.uniform(3.0, 7.0)
    drips = np.zeros(n)
    tpos = 1.0
    while tpos < total - 1:
        f = rng.uniform(1400, 2600)
        d = tone(sweep(f, f * 1.6, 0.08), 0.08) * env(0.08, 0.001, curve=9) * rng.uniform(0.05, 0.12)
        i = int(SR * tpos)
        drips[i:i + len(d)] += d
        tpos += rng.uniform(1.5, 5.0)
    # um "eco" simples para dar espaço de catacumba
    wet = bells + drips
    for delay, g in ((0.23, 0.35), (0.41, 0.25), (0.67, 0.15)):
        k = int(SR * delay)
        wet[k:] += (bells + drips)[:-k] * g
    x = pad + wind + wet
    # loop sem emenda: o final entra por cima do começo
    m = int(SR * xfade)
    body = x[:int(SR * dur)].copy()
    ramp = np.linspace(0, 1, m)
    body[:m] = body[:m] * ramp + x[int(SR * dur):int(SR * dur) + m] * (1 - ramp)
    body = norm(body, 0.6)
    wav = os.path.join(ROOT, "music", "_ambiente.wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(body, -1, 1) * 32767).astype(np.int16).tobytes())
    ogg = os.path.join(ROOT, "music", "ambiente.ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "4", ogg], check=True)
    os.remove(wav)


if __name__ == "__main__":
    import sys
    os.makedirs(os.path.join(ROOT, "sfx"), exist_ok=True)
    os.makedirs(os.path.join(ROOT, "music"), exist_ok=True)
    sfx()
    if "--sem-musica" not in sys.argv:
        music()
    print("ok")
