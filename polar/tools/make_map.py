# План станции: рисунок от руки на мятом листе, положенный под углом на стол. python3 tools/make_map.py
import json, random, math, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
rnd = random.Random(11)
K = 2; PW, PH = 1600, 1040
INK = (29, 23, 18, 255); RED = (166, 43, 32, 255); BLUE = (44, 66, 110, 255); PENCIL = (90, 84, 80, 190)

def font(s, bold=True):
    f = ImageFont.truetype('fonts/hand.ttf', s * K)
    try: f.set_variation_by_name('Bold' if bold else 'Regular')
    except Exception: pass
    return f

# бумага: тёплый тон, пятна, сгибы
n = np.random.default_rng(3)
base = np.zeros((PH*K, PW*K, 3)) + [232, 217, 180]
low = np.array(Image.fromarray((n.random((26, 40))*255).astype(np.uint8)).resize((PW*K, PH*K), Image.BICUBIC)).astype(float)/255 - .5
base += low[..., None]*[22, 22, 20] + n.normal(0, 4.5, (PH*K, PW*K, 1))
yy, xx = np.mgrid[0:PH*K, 0:PW*K]
edge = np.minimum(np.minimum(xx, PW*K-xx), np.minimum(yy, PH*K-yy))/(90.0*K)
base -= np.clip(1-edge, 0, 1)[..., None]*[40, 52, 62]
for x in (PW*K//3, 2*PW*K//3): base += np.exp(-((xx-x)/6.0)**2)[..., None]*16 - np.exp(-((xx-x-14)/10.0)**2)[..., None]*18
base += np.exp(-((yy-PH*K//2)/6.0)**2)[..., None]*16 - np.exp(-((yy-PH*K//2-14)/10.0)**2)[..., None]*18
paper = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)).convert('RGBA')
ink = Image.new('RGBA', paper.size); d = ImageDraw.Draw(ink)

def line(a, b, col=INK, w=4, j=2.2, twice=False):
    for t in range(2 if twice else 1):
        L = max(2, int(math.dist(a, b)/28))
        pts = [((a[0]+(b[0]-a[0])*i/L+rnd.uniform(-j, j))*K, (a[1]+(b[1]-a[1])*i/L+rnd.uniform(-j, j))*K) for i in range(L+1)]
        d.line(pts, fill=col, width=int((w if t == 0 else w*.5)*K), joint='curve')
def rect(r, col=INK, w=4, j=2.0, twice=False):
    x0, y0, x1, y1 = r
    for a, b in (((x0-4, y0), (x1+4, y0)), ((x1, y0-4), (x1, y1+4)), ((x1+4, y1), (x0-4, y1)), ((x0, y1+4), (x0, y0-4))):
        line(a, b, col, w, j, twice)
def dashed(a, b, col, w=3):
    L = int(math.dist(a, b)/22)
    for i in range(0, L, 2):
        line((a[0]+(b[0]-a[0])*i/L, a[1]+(b[1]-a[1])*i/L), (a[0]+(b[0]-a[0])*(i+1)/L, a[1]+(b[1]-a[1])*(i+1)/L), col, w, 1)
def circle(x, y, r, col=INK, w=3):
    pts = [((x+math.cos(t/24*6.5)*r+rnd.uniform(-1, 1))*K, (y+math.sin(t/24*6.5)*r+rnd.uniform(-1, 1))*K) for t in range(25)]
    d.line(pts, fill=col, width=w*K, joint='curve')
def text(x, y, s, size=34, col=INK, anchor='mm', angle=0):
    if angle:
        f = font(size); tmp = Image.new('RGBA', (int(f.getlength(s))+40*K, size*K*2)); ImageDraw.Draw(tmp).text((20*K, size*K), s, font=f, fill=col, anchor='lm')
        tmp = tmp.rotate(angle, expand=True, resample=Image.BICUBIC); ink.alpha_composite(tmp, (int(x*K-tmp.width/2), int(y*K-tmp.height/2)))
    else: d.text((x*K, y*K), s, font=font(size), fill=col, anchor=anchor)
def hatch(r, step=16, col=PENCIL):
    x0, y0, x1, y1 = r
    for k in range(int(x0-(y1-y0)), int(x1), step):
        a = (max(x0, k), y1-max(0, x0-k)); b = (min(x1, k+(y1-y0)), y1-min(y1-y0, x1-k))
        if a[0] < b[0]: line(a, b, col, 1.5, .8)

ROOMS = {  # прямоугольник, подпись
    'kitchen': ((150, 190, 500, 440), 'Кухня'), 'radio': ((500, 190, 740, 440), 'Радиорубка'), 'generator': ((740, 190, 1030, 440), 'Дизельная'),
    'corridor': ((150, 440, 1200, 570), 'Коридор'), 'storeroom': ((150, 570, 410, 850), 'Склад'), 'medbay': ((410, 570, 660, 850), 'Медпункт'),
    'lab': ((660, 570, 950, 850), 'Лаборатория'), 'photolab': ((950, 570, 1200, 850), 'Фото'), 'outside': ((1265, 250, 1520, 790), 'Метеоплощадка'),
}
rect((138, 178, 1212, 862), w=7, j=2.6, twice=True)
for rid, (r, name) in ROOMS.items():
    if rid not in ('outside', 'corridor'): rect(r, w=4)
    if rid == 'corridor': line((150, 440), (1200, 440)); line((150, 570), (1200, 570))
    else: text((r[0]+r[2])/2, r[1]+34, name, 40 if len(name) < 11 else 36)
text(560, 505, 'к о р и д о р', 38, BLUE)
# двери: разрыв стены и дуга
for x, y, up in ((300, 440, 1), (610, 440, 1), (880, 440, 1), (1080, 440, 1), (270, 570, 0), (530, 570, 0), (800, 570, 0), (1070, 570, 0)):
    d.line([(x*K, y*K), ((x+54)*K, y*K)], fill=(230, 215, 178, 255), width=9*K)
    line((x, y), (x+38, y+(-38 if up else 38)), w=3)
    d.arc([(x-54)*K, (y-54)*K, (x+54)*K, (y+54)*K], 315 if up else 0, 360 if up else 45, fill=PENCIL, width=2*K)
rect((1030, 190, 1200, 440)); text(1115, 224, 'Жилой блок', 30)
for k in range(3): rect((1050, 260+k*56, 1150, 296+k*56), w=2.5); rect((1054, 264+k*56, 1076, 292+k*56), w=2)
# обстановка
rect((200, 290, 420, 370), w=3); [circle(225+i*42, 272, 13, w=2) for i in range(5)]; [circle(225+i*42, 390, 13, w=2) for i in range(5)]; rect((158, 250, 182, 400), w=2)
rect((540, 340, 700, 390), w=3); [circle(565+i*36, 365, 11, w=2) for i in range(4)]; line((620, 340), (620, 290)); [d.arc([(620-r)*K, (290-r)*K, (620+r)*K, (290+r)*K], 200, 340, fill=INK, width=3*K) for r in (12, 24, 36)]
rect((790, 300, 930, 390), w=3); circle(960, 345, 36); [line((960, 345), (960+36*math.cos(a), 345+36*math.sin(a)), w=2) for a in (0, 1.57, 3.14, 4.71)]; circle(780, 405, 17, w=2); circle(820, 408, 17, w=2)
for y in (660, 720, 780): rect((172, y, 390, y+26), w=2.5); [line((188+i*34, y), (188+i*34, y+26), w=1.5) for i in range(6)]
rect((430, 700, 520, 810), w=3); rect((440, 710, 510, 735), w=2); line((590, 690), (590, 750), RED, 9); line((560, 720), (620, 720), RED, 9)
rect((700, 700, 850, 750), w=3); circle(890, 790, 20); circle(728, 790, 14, w=2); circle(766, 792, 14, w=2); rect((736, 660, 800, 700), w=2)
for i in range(4): rect((975+i*52, 660, 1012+i*52, 708), w=2)
line((975, 648), (1180, 652), w=2); rect((990, 760, 1150, 810), w=3)
# площадка снаружи
for a, b in (((1265, 250), (1520, 250)), ((1520, 250), (1520, 790)), ((1520, 790), (1265, 790)), ((1265, 790), (1265, 250))): dashed(a, b, INK, 3)

line((1212, 490), (1265, 490)); line((1212, 540), (1265, 540)); [line((1218+i*11, 490), (1218+i*11, 540), w=2) for i in range(5)]; text(1240, 468, 'шлюз', 24, BLUE)
circle(1440, 390, 12); [line((1440, 390), (1440+60*math.cos(a), 390+60*math.sin(a)), PENCIL, 2) for a in (.5, 2.6, 4.7)]; text(1440, 470, 'мачта', 26, BLUE)
rect((1315, 640, 1470, 718), w=3); rect((1315, 630, 1470, 646), w=2); rect((1315, 712, 1470, 730), w=2); rect((1415, 655, 1465, 702), w=2); text(1392, 758, 'вездеход', 26, BLUE)
for i in range(7): circle(1300+i*7+(i % 2)*16, 540+i*13, 5, PENCIL, 2)
# пометки от руки
rect((55, 455, 138, 560), RED, 3, 4); hatch((60, 460, 132, 556), 14, (166, 43, 32, 150)); text(95, 510, '?', 70, RED)
text(235, 915, 'за стеной помещение,', 30, RED, angle=4); text(260, 950, 'которого нет!!', 34, RED, angle=5); line((140, 885), (92, 575), RED, 2.5)
text(150, 92, 'Станция «Полярная»', 74, INK, 'lm'); line((150, 135), (770, 130), INK, 3, 3)
text(800, 104, 'план, 1 этаж · смена 1984', 34, BLUE, 'lm')
text(760, 925, 'Тимуру: проверить топливо в вездеходе', 30, BLUE, angle=-2)
text(700, 975, 'ключи от склада только у П. С. (!!)', 30, INK, angle=1)
circle(1430, 910, 56); line((1430, 838), (1430, 982), w=3); line((1360, 910), (1500, 910), w=2); d.polygon([(1430*K, 836*K), (1418*K, 910*K), (1442*K, 910*K)], fill=RED); text(1430, 815, 'С', 38)
line((1180, 975), (1330, 975)); [line((1180+i*30, 966), (1180+i*30, 984), w=2) for i in range(6)]; text(1255, 1000, '10 м', 26)
for x, y, r in ((1335, 130, 78), (1352, 142, 70)):
    d.arc([(x-r)*K, (y-r)*K, (x+r)*K, (y+r)*K], 20, 330, fill=(140, 92, 44, 70), width=9*K)
ink = Image.fromarray((np.array(ink).astype(float)*[1, 1, 1, 1]).astype(np.uint8))
a = np.array(ink).astype(float); a[..., 3] *= np.clip(.9 + n.normal(0, .12, a.shape[:2]), .6, 1); ink = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
paper.alpha_composite(ink)
for cx, cy, ang in ((70, 40, 40), (PW-70, 40, -40), (70, PH-40, -38), (PW-70, PH-40, 36)):
    tape = Image.new('RGBA', (190*K, 58*K), (206, 190, 140, 165)).rotate(ang, expand=True, resample=Image.BICUBIC)
    paper.alpha_composite(tape, (max(0, int(cx*K-tape.width/2)), max(0, int(cy*K-tape.height/2))))
paper = paper.resize((PW, PH), Image.LANCZOS)

# стол и перспектива
QUAD = [(318, 150), (1610, 122), (1800, 1020), (112, 1000)]
def solve(src, dst):
    A = []; b = []
    for (x, y), (u, v) in zip(src, dst):
        A += [[x, y, 1, 0, 0, 0, -u*x, -u*y], [0, 0, 0, x, y, 1, -v*x, -v*y]]; b += [u, v]
    return np.append(np.linalg.solve(A, b), 1).reshape(3, 3)
corners = [(0, 0), (PW, 0), (PW, PH), (0, PH)]
H = solve(corners, QUAD); Hi = solve(QUAD, corners)
table = np.zeros((1080, 1920, 3)) + [78, 50, 32]
planks = np.arange(1920)//210
table += np.array([rnd.uniform(-10, 10) for _ in range(10)])[planks][None, :, None]
grain = np.array(Image.fromarray((n.random((1080, 90))*255).astype(np.uint8)).resize((1920, 1080), Image.BICUBIC)).astype(float)/255-.5
table += grain[..., None]*[34, 24, 16] + n.normal(0, 3, (1080, 1920, 1))
table[:, (np.arange(1920) % 210) < 4] *= .55
scene = Image.fromarray(np.clip(table, 0, 255).astype(np.uint8)).convert('RGBA')
warped = paper.transform((1920, 1080), Image.PERSPECTIVE, tuple(Hi.flatten()[:8]), Image.BICUBIC)
sh = Image.new('RGBA', (1920, 1080)); ImageDraw.Draw(sh).polygon([(x+22, y+30) for x, y in QUAD], fill=(0, 0, 0, 150))
scene.alpha_composite(sh.filter(ImageFilter.GaussianBlur(18))); scene.alpha_composite(warped)
# карандаш и кружка
o = Image.new('RGBA', (1920, 1080)); od = ImageDraw.Draw(o)
od.line([(1668, 370), (1868, 760)], fill=(20, 12, 8, 110), width=30)
od.line([(1650, 352), (1848, 740)], fill=(214, 158, 52, 255), width=24); od.line([(1650, 352), (1848, 740)], fill=(240, 196, 96, 255), width=7)
od.polygon([(1640, 360), (1661, 348), (1626, 306)], fill=(232, 205, 160, 255)); od.polygon([(1630, 318), (1638, 314), (1626, 306)], fill=(50, 40, 36, 255))
od.ellipse([24, 40, 244, 250], fill=(0, 0, 0, 90)); od.ellipse([10, 20, 224, 232], fill=(233, 228, 214, 255)); od.ellipse([34, 44, 200, 208], fill=(150, 70, 30, 255)); od.ellipse([58, 62, 150, 140], fill=(178, 92, 40, 255))
od.arc([182, 160, 290, 268], 300, 160, fill=(233, 228, 214, 255), width=22)
scene.alpha_composite(o)
g = np.array(scene).astype(float)
yy, xx = np.mgrid[0:1080, 0:1920]
light = 1.12 - .55*np.clip(np.hypot((xx-760)/1300, (yy-380)/850), 0, 1)**1.4
g[..., :3] *= light[..., None]*[1.03, 1.0, .94]
Image.fromarray(np.clip(g, 0, 255).astype(np.uint8)).convert('RGB').save('art/map.png')

def proj(x, y):
    v = H @ [x, y, 1]; return [round(float(v[0]/v[2])), round(float(v[1]/v[2]))]
out = {}
for rid, ((x0, y0, x1, y1), _) in ROOMS.items():
    cy = (y0+y1)/2 + (0 if rid == 'corridor' else 34)
    out[rid] = {'poly': [proj(x0, y0), proj(x1, y0), proj(x1, y1), proj(x0, y1)], 'center': proj((x0+x1)/2 if rid != 'corridor' else 900, cy)}
json.dump(out, open('data/map.json', 'w'))
