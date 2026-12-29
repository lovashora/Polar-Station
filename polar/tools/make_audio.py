# Синтез всей музыки и звуков. Запуск из корня проекта: python3 tools/make_audio.py
import numpy as np, subprocess, wave, os
from scipy.signal import butter, lfilter, fftconvolve
SR = 32000
rng = np.random.default_rng(3)

def t(d): return np.arange(int(SR * d)) / SR
def noise(d): return rng.uniform(-1, 1, int(SR * d))
def lp(x, f): b, a = butter(2, f / (SR / 2)); return lfilter(b, a, x)
def hp(x, f): b, a = butter(2, f / (SR / 2), 'high'); return lfilter(b, a, x)
def bp(x, lo, hi): return hp(lp(x, hi), lo)
def sin(f, d, ph=0): return np.sin(2 * np.pi * f * t(d) + ph)
def env(x, a=.005, decay=4.0): e = np.exp(-decay * np.arange(len(x)) / SR); n = max(1, int(a * SR)); e[:n] *= np.linspace(0, 1, n); return x * e
def note(m): return 440 * 2 ** ((m - 69) / 12)
def mix(total, parts):
    out = np.zeros(int(SR * total))
    for at, x in parts:
        i = int(at * SR); n = min(len(x), len(out) - i); out[i:i+n] += x[:n]
    return out
def loopable(x, fade=1.0):  # бесшовная петля: хвост плавно переходит в начало
    n = int(fade * SR); body = x[:-n].copy(); k = np.linspace(0, 1, n); body[:n] = body[:n] * k + x[-n:] * (1 - k); return body
def wrap(x, total):  # хвосты реверберации заворачиваются в начало
    n = int(SR * total); out = x[:n].copy(); tail = x[n:]; out[:len(tail)] += tail; return out
def reverb(x, sec=2.0, wet=.3):
    ir = lp(noise(sec), 3500) * np.exp(-4 * t(sec) / sec); ir /= np.sqrt(np.sum(ir ** 2))
    y = fftconvolve(x, ir); dry = np.zeros_like(y); dry[:len(x)] = x; return dry * (1 - wet) + y * wet
def save(name, x, peak=.8):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    with wave.open('/tmp/a.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype(np.int16).tobytes())
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', '/tmp/a.wav', '-c:a', 'libvorbis', '-q:a', '4', f'audio/{name}.ogg'], check=True)

def piano(m, d=2.2, v=1.0):
    f = note(m); x = sum(a * sin(f * h * (1 + .0004 * h * h), d) * np.exp(-t(d) * (1.3 + h * .9)) for h, a in ((1, 1), (2, .42), (3, .18), (4, .09), (5, .04)))
    n = int(.006 * SR); x[:n] *= np.linspace(0, 1, n); return x * v
def pad(ms, d, v=1.0):
    x = sum(sin(note(m) * k, d, rng.uniform(0, 6)) for m in ms for k in (.997, 1.003))
    e = np.minimum(1, np.minimum(t(d) / 1.2, (d - t(d)) / 1.2)); return lp(x, 1500) * e * v / len(ms)
def bell(m, d=2.5, v=1.0): return v * sum(a * sin(note(m) * h, d) * np.exp(-t(d) * k) for h, a, k in ((1, 1, 2), (2.76, .35, 4), (5.4, .12, 7)))

def waltz(chords, melody, beat=.62, bell_every=False):
    bar = beat * 3; total = bar * len(chords); parts = []
    for i, ch in enumerate(chords):
        at = i * bar
        parts += [(at, piano(ch[0] - 12, 2.0, .55)), (at, pad(ch[1:], bar + 1.0, .28))]
        for k in (1, 2): parts += [(at + k * beat + .01 * m, piano(n_, 1.1, .16)) for m, n_ in enumerate(ch[1:])]
        for b, n_, ln in melody[i]:
            parts.append((at + b * beat, piano(n_, 2.4, .6)))
            if bell_every: parts.append((at + b * beat, bell(n_ + 12, 2.0, .06)))
    return wrap(reverb(mix(total + 3, parts), 2.4, .34), total)

Am, F, Dm, E, C_, G = (45, 57, 60, 64), (41, 57, 60, 65), (38, 57, 62, 65), (40, 56, 59, 64), (48, 55, 60, 64), (43, 55, 59, 62)
save('music_theme', waltz([Am, F, Dm, E, Am, C_, Dm, E, F, G, C_, Am, Dm, Am, E, Am],
    [[(0,76,1),(2,74,1)],[(0,72,1)],[(0,74,1),(1,72,1),(2,69,1)],[(0,71,1)],[(0,76,1),(2,81,1)],[(0,79,1),(2,76,1)],[(0,77,1),(1,76,1),(2,74,1)],[(0,76,1)],
     [(0,81,1),(2,77,1)],[(0,79,1),(2,74,1)],[(0,76,1),(1,72,1)],[(0,69,1)],[(0,74,1),(2,77,1)],[(0,76,1),(2,72,1)],[(0,71,1),(1,72,1),(2,68,1)],[(0,69,1)]]), .7)
save('music_evening', waltz([F, C_, Dm, Am, F, C_, G, C_], [[(0,69,1)],[(0,72,1),(2,67,1)],[(0,65,1)],[(0,64,1),(2,69,1)],[(0,72,1)],[(0,76,1),(2,72,1)],[(0,74,1),(1,71,1)],[(0,72,1)]], .8, True), .6)

def wind(d=17):
    n = noise(d); g = .55 + .45 * np.sin(2*np.pi*t(d)/8) * np.sin(2*np.pi*t(d)/5.3 + 1)
    howl = bp(n, 420, 560) * (np.clip(np.sin(2*np.pi*t(d)/11), 0, 1) ** 2) * 1.6
    return loopable(lp(n, 380) * g + howl + lp(n, 120) * 1.5, 1.5)
save('amb_wind', wind(), .55)
def gen(d=9):
    base = sum(sin(f, d) * a for f, a in ((42, 1), (84, .6), (126, .3), (168, .15)))
    pulse = .7 + .3 * np.abs(np.sin(2*np.pi*7*t(d))); return loopable(base * pulse + lp(noise(d), 600) * pulse * .5, 1.0)
save('amb_generator', gen(), .5)
save('amb_room', loopable(lp(noise(9), 200) + .08 * sin(50, 9) + .03 * sin(100, 9), 1.0), .25)
d = 9; static = loopable(bp(noise(d), 700, 4200) * (.6 + .4 * rng.uniform(0, 1, int(d*4)).repeat(SR//4)) + sin(1900, d) * .05 * (np.sin(2*np.pi*.4*t(d)) > 0), .8)
save('radio_static', static, .45)
morse = '-.. --- -- .-.-. ... .-.. -.-- ... --. ..'
at, parts = 0, []
for ch in morse:
    if ch == ' ': at += .25; continue
    ln = .09 if ch == '.' else .26; s = sin(720, ln); n = 120; s[:n] *= np.linspace(0,1,n); s[-n:] *= np.linspace(1,0,n); parts.append((at, s)); at += ln + .08
song = [(i * .5, piano(n_, 1.4, .5)) for i, n_ in enumerate([69,72,76,74,72,71,69,0,65,69,72,71,69,68,69,0]) if n_]
save('radio_signal', bp(mix(9, [(a, x*.7) for a, x in parts] + song) + noise(9) * .025, 300, 3200), .6)
save('drone', loopable(sum(sin(f, 9) * a for f, a in ((110, 1), (164.8, .6), (220.5, .4), (329.6, .2), (110.7, .7))) * (.8 + .2 * sin(.5, 9)), 1.0), .5)

save('click', env(bp(noise(.08), 900, 5000), .001, 90) + env(sin(600, .08), .001, 70) * .5, .5)
save('hover', env(sin(1250, .07), .004, 70), .18)
save('blip', env(sin(440, .045) + .25 * sin(880, .045), .004, 75), .3)
save('pickup', mix(.9, [(0, bell(76, .8, 1)), (.09, bell(83, .8, .8))]), .5)
save('paper', env(bp(noise(.5), 1500, 7000) * (rng.uniform(0, 1, int(.5*100)).repeat(SR//100)), .05, 7), .5)
save('door', reverb(mix(.9, [(0, env(lp(noise(.3), 300), .005, 14) * 3), (.02, env(sin(180 - 60*t(.35), .35), .05, 6) * .25), (.3, env(lp(noise(.2), 900), .001, 30) * 2)]), 1.0, .25), .7)
save('step', env(lp(noise(.2), 500), .003, 28), .5)
save('tick', env(bp(noise(.05), 2000, 5000), .001, 130) + env(sin(2100, .05), .001, 120) * .4, .35)
save('metal', reverb(env(sum(sin(f, .5) for f in (523, 1187, 1873, 2551)), .001, 14), 1.2, .3), .5)
save('lever', mix(.45, [(0, env(lp(noise(.1), 1500), .001, 50)), (.1, env(sin(140, .2), .001, 22) * 1.4 + env(noise(.2), .001, 60) * .3)]), .7)
save('pipe', env(sin(300, .14), .001, 30) + env(bp(noise(.14), 800, 3000), .001, 45), .45)
save('success', reverb(mix(1.8, [(i*.13, bell(m, 1.4, .8)) for i, m in enumerate([69, 72, 76, 81])]), 1.8, .3), .65)
save('fail', reverb(mix(.8, [(0, env(sin(110, .4), .01, 7)), (.18, env(sin(92, .5), .01, 7))]), .8, .2), .65)
cough = mix(2.2, [(i*.28 + i*i*.04, env(lp(noise(.3), 400) + sin(55, .3), .005, 14) * (1 - i*.14)) for i in range(5)])
save('gen_cough', reverb(cough, 1.2, .25), .75)
up = 2.6; f = 8 + 34 * np.clip(t(up)/2.2, 0, 1); ph = 2*np.pi*np.cumsum(f)/SR
save('gen_start', (np.sin(ph) + .5*np.sin(2*ph) + .3*np.sin(3*ph) + lp(noise(up), 500) * np.abs(np.sin(ph*.5))) * np.minimum(1, t(up)/.2) * np.minimum(1, (up-t(up))/.5), .7)
w = bp(noise(1.1), 300, 2500) * np.sin(np.pi*t(1.1)/1.1)**2
save('rotate4d', reverb(w + .5 * np.sin(2*np.pi*np.cumsum(120 + 500*(t(1.1)/1.1)**2)/SR) * np.sin(np.pi*t(1.1)/1.1), 1.6, .4), .6)
save('chime', reverb(mix(2.5, [(0, bell(57, 2.4, 1)), (.01, bell(64, 2.4, .6))]), 2.5, .4), .6)
