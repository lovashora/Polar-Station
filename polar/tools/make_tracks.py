# Треки для колонки на кухне: звук из маленького приёмника в комнате. python3 tools/make_tracks.py <папка с m4a>
import numpy as np, subprocess, wave, json, sys, glob, os
from scipy.signal import butter, lfilter, fftconvolve
SR = 22050
NAMES = [('LondonNights', 'Cartier God', 'LondonNights'), ('Volga', 'CREAM SODA, ЛАУД', 'Volga'), ('Boulevard', 'Boulevard Depo', 'НИИ'),
         ('Borderline', 'Tame Impala', 'Borderline'), ('SpaceGhost', 'SpaceGhostPurrp', 'Po up'), ('9mice', 'Платина, 9mice', 'На войне как на войне'),
         ('White_Punk', 'Платина, White Punk, Meic', 'Навсегда 2020')]
src = sys.argv[1] if len(sys.argv) > 1 else '/mnt/user-data/uploads'
rng = np.random.default_rng(5)
# импульс маленькой кухни: ранние отражения и короткий хвост
ir = np.zeros(int(SR * .55)); ir[0] = 1
for ms, g in ((7, .42), (13, .35), (19, .3), (29, .22), (41, .18), (57, .12)): ir[int(SR * ms / 1000)] += g * rng.choice([-1, 1])
tail = rng.normal(0, 1, len(ir)) * np.exp(-np.arange(len(ir)) / (SR * .11)); tail = lfilter(*butter(2, 3200 / (SR / 2)), tail)
ir[int(SR * .02):] += tail[int(SR * .02):] * .035
def band(x, lo, hi): return lfilter(*butter(3, [lo / (SR / 2), hi / (SR / 2)], 'band'), x)
tracks = []
for i, (key, artist, title) in enumerate(NAMES):
    path = [f for f in glob.glob(os.path.join(src, '*.m4a')) if key in f][0]
    raw = subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', path, '-ac', '1', '-ar', str(SR), '-f', 's16le', '-'], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.int16).astype(float) / 32768
    x = x / (np.sqrt(np.mean(x ** 2)) + 1e-9) * .16
    y = band(x, 180, 5200) * .9 + band(x, 900, 2600) * .45          # голос приёмника: середина вперёд
    y = np.tanh(y * 2.1) / 2.1                                       # лёгкий перегруз динамика
    y = fftconvolve(y, ir)[:len(x)]                                  # комната
    y = y + band(rng.normal(0, 1, len(y)), 500, 5000) * .0022        # шипение эфира
    y = y / np.abs(y).max() * .75
    with wave.open('/tmp/t.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y * 32767).astype(np.int16).tobytes())
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', '/tmp/t.wav', '-c:a', 'libvorbis', '-q:a', '2', f'audio/track_{i+1}.ogg'], check=True)
    tracks.append({'file': f'track_{i+1}', 'artist': artist, 'title': title, 'length': round(len(y) / SR)})
json.dump(tracks, open('data/tracks.json', 'w'), ensure_ascii=False, indent=1)
