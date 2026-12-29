# Бормотание персонажей: формантный синтез слогов. python3 tools/make_voices.py
import numpy as np, subprocess, wave, os
from scipy.signal import lfilter, butter
SR = 22050
os.makedirs('audio/voice', exist_ok=True)
# высота (Гц), длина голосового тракта, дрожание, придыхание, темп
V = {'artem': (90, .88, .012, .05, 1.15), 'maxim': (138, 1.0, .005, .04, .9), 'ilya': (102, .94, .035, .13, 1.1), 'timur': (86, .87, .008, .03, 1.2),
     'kostya': (162, 1.07, .018, .07, .85), 'pasha': (118, .97, .022, .09, 1.0), 'stranger': (106, .98, 0, .02, 1.25), 'me': (128, 1.02, .005, .04, 1.0),
     'olya': (208, 1.17, .006, .08, 1.05), 'vera': (184, 1.12, .004, .03, .95), 'dasha': (255, 1.21, .008, .05, .82), 'nina': (170, 1.1, .03, .11, 1.1),
     'lera': (228, 1.17, .006, .15, .95), 'sonya': (272, 1.26, .012, .06, .88)}
VOWELS = {'а': (730, 1100, 2500), 'о': (520, 900, 2450), 'у': (340, 800, 2350), 'ы': (330, 1450, 2450), 'э': (540, 1700, 2500), 'и': (300, 2200, 2900)}
SYL = ['бы', 'ра', 'ло', 'мы', 'ва', 'бу', 'рэ', 'ни', 'вло', 'мьо']

def reson(x, f, bw):
    r = np.exp(-np.pi * bw / SR); th = 2 * np.pi * min(f, SR * .45) / SR
    return lfilter([1 - r], [1, -2 * r * np.cos(th), r * r], x)

def syllable(cid, syl, rng):
    f0, tract, jit, breath, tempo = V[cid]
    cons, vow = syl[:-1], syl[-1]
    dur = .15 * tempo; n = int(SR * dur); t = np.arange(n) / SR
    wob = lfilter(*butter(1, 40 / (SR / 2)), rng.normal(0, 1, n)) * 6
    pitch = f0 * (1 + .09 * np.sin(np.pi * t / dur) * rng.uniform(-.5, 1) + jit * wob + (.025 * np.sin(2 * np.pi * 6 * t) if jit > .02 else 0))
    ph = np.cumsum(pitch) / SR % 1
    glot = np.where(ph < .6, .5 - .5 * np.cos(np.pi * ph / .6), np.cos(np.pi * (ph - .6) / .8).clip(0))  # импульс гортани
    src = np.diff(glot, prepend=0) * 12 + rng.normal(0, breath, n)
    fr = np.array(VOWELS[vow]) * tract
    y = reson(src, fr[0], 90) * 1.0 + reson(src, fr[1], 110) * .65 + reson(src, fr[2], 170) * .3
    env = np.minimum(1, t / .018) * np.minimum(1, (dur - t) / .045)
    c = int(SR * .045)
    for ch in cons:
        if ch == 'б': env[:c // 2] *= .08; y[c // 2:c // 2 + 120] += rng.normal(0, .25, 120)
        elif ch == 'р': env[:c * 2] *= .45 + .55 * np.abs(np.sin(2 * np.pi * 15 * t[:c * 2]))
        elif ch in 'мн': y[:c] = reson(src[:c], 270 * tract, 60) * .8
        elif ch == 'л': y[:c] = reson(src[:c], 380 * tract, 80) + reson(src[:c], 1100 * tract, 120) * .4
        elif ch == 'в': y[:c] = y[:c] * .4 + lfilter(*butter(2, [900 / (SR / 2), 3200 / (SR / 2)], 'band'), rng.normal(0, .5, c)) * .35
    y = lfilter(*butter(2, 4800 / (SR / 2)), y) * env
    return y / (np.abs(y).max() + 1e-9) * .6

for k, cid in enumerate(V):
    rng = np.random.default_rng(100 + k)
    for i, syl in enumerate(SYL):
        y = syllable(cid, syl, rng)
        with wave.open('/tmp/v.wav', 'wb') as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y * 32767).astype(np.int16).tobytes())
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', '/tmp/v.wav', '-c:a', 'libvorbis', '-q:a', '3', f'audio/voice/{cid}_{i}.ogg'], check=True)
