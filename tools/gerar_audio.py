"""Gera todos os sons do Gravidade Zero (músicas e efeitos) por síntese.

Uso:  python tools/gerar_audio.py
Saída: assets/audio/*.wav (22.050 Hz, 16 bits, mono)

Todos os sons são criados por este script (ondas senoidais, ruído e envelopes),
portanto não há dependência de bibliotecas de áudio de terceiros nem de licenças.
Só usa a biblioteca padrão do Python.
"""
import math
import os
import random
import struct
import wave

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
random.seed(7)


def save(name, samples, peak=0.85):
    """Normaliza e grava a lista de floats como WAV mono 16 bits."""
    top = max(1e-9, max(abs(s) for s in samples))
    scale = peak / top
    frames = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s * scale)) * 32767)) for s in samples)
    path = os.path.join(OUT, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(frames)
    print("ok", name, "%.2fs" % (len(samples) / SR))


def silence(dur):
    return [0.0] * int(SR * dur)


def env(i, n, attack=0.01, release=0.08):
    """Envelope linear de ataque/soltura (em segundos)."""
    t = i / SR
    total = n / SR
    a = min(1.0, t / attack) if attack > 0 else 1.0
    r = min(1.0, (total - t) / release) if release > 0 else 1.0
    return max(0.0, min(a, r))


def tone(freq, dur, vol=1.0, attack=0.005, release=0.06, freq_end=None, shape="sin"):
    n = int(SR * dur)
    out = []
    phase = 0.0
    for i in range(n):
        f = freq if freq_end is None else freq + (freq_end - freq) * (i / n)
        phase += 2 * math.pi * f / SR
        if shape == "sin":
            v = math.sin(phase)
        elif shape == "square":
            v = 0.6 if math.sin(phase) >= 0 else -0.6
        elif shape == "tri":
            v = 2 / math.pi * math.asin(math.sin(phase))
        else:  # soft: senoide com um harmônico
            v = math.sin(phase) + 0.3 * math.sin(2 * phase)
        out.append(v * vol * env(i, n, attack, release))
    return out


def noise(dur, vol=1.0, attack=0.005, release=0.05, lowpass=0.2):
    n = int(SR * dur)
    out = []
    last = 0.0
    for i in range(n):
        last += lowpass * (random.uniform(-1, 1) - last)
        out.append(last * vol * env(i, n, attack, release))
    return out


def mix(*tracks):
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for t in tracks:
        for i, v in enumerate(t):
            out[i] += v
    return out


def seq(*parts):
    out = []
    for p in parts:
        out.extend(p)
    return out


def add_at(base, part, at_sec):
    start = int(at_sec * SR)
    n = len(base)
    for i, v in enumerate(part):
        base[(start + i) % n] += v  # dá a volta: mantém o loop sem emenda


# ---------------------------------------------------------------- efeitos
def make_sfx():
    save("passos.wav", mix(noise(0.07, 0.8, 0.002, 0.05, 0.12), tone(90, 0.07, 0.6, 0.002, 0.05, 55)), 0.5)
    save("interacao.wav", seq(tone(620, 0.05, 0.8), tone(930, 0.08, 0.8)), 0.6)
    save("acao.wav", seq(tone(440, 0.04, 0.7, shape="tri"), tone(660, 0.07, 0.7, shape="tri")), 0.55)
    save("ui_mover.wav", tone(520, 0.035, 0.6, 0.002, 0.025, shape="tri"), 0.4)
    save("coleta.wav", seq(tone(880, 0.05, 0.8), tone(1175, 0.05, 0.8), tone(1568, 0.12, 0.8, release=0.1)), 0.6)
    save("sucesso.wav", seq(tone(523, 0.09, 0.8, shape="soft"), tone(659, 0.09, 0.8, shape="soft"),
                            tone(784, 0.09, 0.8, shape="soft"), tone(1047, 0.22, 0.8, release=0.18, shape="soft")), 0.65)
    save("erro.wav", mix(tone(196, 0.32, 0.8, freq_end=110, shape="square", release=0.12),
                         tone(203, 0.32, 0.5, freq_end=114, shape="square", release=0.12)), 0.5)
    save("porta.wav", mix(noise(0.55, 0.6, 0.05, 0.3, 0.35), tone(70, 0.55, 0.8, 0.03, 0.3, 140),
                          seq(silence(0.42), tone(240, 0.12, 0.5, release=0.1))), 0.65)
    save("dano.wav", mix(noise(0.28, 1.0, 0.002, 0.2, 0.6), tone(300, 0.28, 0.8, 0.002, 0.2, 70, "square")), 0.6)
    save("alarme.wav", seq(tone(988, 0.11, 0.8, shape="square"), silence(0.07), tone(988, 0.11, 0.8, shape="square")), 0.4)
    save("propulsor.wav", noise(0.22, 0.8, 0.03, 0.15, 0.08), 0.35)
    save("energia.wav", mix(tone(80, 1.0, 0.7, 0.05, 0.3, 320, "soft"), tone(160, 1.0, 0.4, 0.3, 0.3, 640),
                            seq(silence(0.75), tone(1047, 0.25, 0.6, release=0.2))), 0.65)
    save("laser.wav", tone(1400, 0.16, 0.7, 0.002, 0.12, 500, "square"), 0.35)
    save("texto.wav", tone(740, 0.022, 0.5, 0.002, 0.015, shape="tri"), 0.22)
    notes = [(523, 0.14), (659, 0.14), (784, 0.14), (1047, 0.2), (784, 0.12), (1047, 0.5)]
    save("vitoria.wav", seq(*[mix(tone(f, d, 0.8, release=min(0.3, d * 0.6), shape="soft"),
                                  tone(f / 2, d, 0.4, release=min(0.3, d * 0.6))) for f, d in notes]), 0.7)
    notes = [(392, 0.22), (349, 0.22), (311, 0.22), (262, 0.6)]
    save("derrota.wav", seq(*[tone(f, d, 0.8, release=min(0.4, d * 0.6), shape="soft") for f, d in notes]), 0.6)


# ---------------------------------------------------------------- músicas
def pad(freqs, dur, vol):
    """Acorde longo e suave, com ataque e soltura lentos."""
    n = int(SR * dur)
    out = [0.0] * n
    for k, f in enumerate(freqs):
        det = 1.0 + 0.0015 * (k - 1)
        for i in range(n):
            t = i / SR
            e = min(1.0, t / 2.0, (dur - t) / 2.0)
            trem = 0.85 + 0.15 * math.sin(2 * math.pi * 0.25 * t + k)
            out[i] += (math.sin(2 * math.pi * f * det * t) + 0.25 * math.sin(4 * math.pi * f * t)) * vol * e * trem
    return out


def pluck(freq, dur=1.2, vol=0.5):
    n = int(SR * dur)
    return [math.sin(2 * math.pi * freq * i / SR) * vol * math.exp(-3.2 * i / SR) * min(1.0, i / 120) for i in range(n)]


def make_ambient():
    """Trilha calma de exploração: 32 s, Lá menor, pads e arpejo esparso."""
    total = 32.0
    base = silence(total)
    chords = [  # (baixo, tríade)
        (55.0, [220.0, 261.63, 329.63]),    # Am
        (43.65, [174.61, 220.0, 261.63]),   # F
        (65.41, [196.0, 261.63, 329.63]),   # C
        (49.0, [196.0, 246.94, 293.66]),    # G
    ]
    for c, (bass, tri) in enumerate(chords):
        t0 = c * 8.0
        add_at(base, pad(tri, 9.5, 0.16), t0 - 0.75 if c else total - 0.75)
        add_at(base, pad([bass, bass * 2], 9.5, 0.2), t0 - 0.75 if c else total - 0.75)
        arp = [tri[0] * 2, tri[2] * 2, tri[1] * 2, tri[2] * 2, tri[0] * 4, tri[2] * 2]
        for k, f in enumerate(arp):
            add_at(base, pluck(f, 1.4, 0.11), t0 + 1.0 + k * 1.0)
    save("musica_ambiente.wav", base, 0.6)


def make_tension():
    """Trilha tensa da fase final: 16 s, pulso de baixo e tique de relógio."""
    total = 16.0
    base = silence(total)
    beat = 0.5  # 120 bpm
    roots = [55.0, 55.0, 51.91, 51.91, 46.25, 46.25, 49.0, 51.91]  # A A G# G# F# F# G G#
    for bar, root in enumerate(roots):
        t0 = bar * 2.0
        for b in range(8):  # colcheias
            v = 0.5 if b % 2 == 0 else 0.3
            add_at(base, tone(root, 0.2, v, 0.004, 0.12, shape="soft"), t0 + b * beat / 2)
        for b in range(4):  # tique
            add_at(base, noise(0.03, 0.22, 0.001, 0.02, 0.9), t0 + b * beat)
        add_at(base, pad([root * 4, root * 4 * 1.189, root * 6], 2.4, 0.07), t0 - 0.2 if bar else total - 0.2)
        if bar % 2 == 1:
            add_at(base, pluck(root * 8, 0.8, 0.12), t0 + 1.0)
            add_at(base, pluck(root * 8 * 1.189, 0.8, 0.1), t0 + 1.5)
    save("musica_tensao.wav", base, 0.6)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    make_sfx()
    make_ambient()
    make_tension()
    print("Áudio gerado em", os.path.normpath(OUT))
