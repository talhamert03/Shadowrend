"""Katmanlı PBR zemin için splat maskesi: R=yol G=meydan B=çamur A=1-gölet.
Yol/meydan: layout.json 'clears' (yol merkez çizgileri + açıklıklar). Gölet ve ek meydanlar: macro.png renginden.
Kullanım: python3 tools/arena_pbr/splat.py <dünya no>  → godot/assets/arena/w<n>/pbr/splat.png"""
import json, sys
import numpy as np
from PIL import Image, ImageFilter
w = int(sys.argv[1]); D = f'godot/assets/arena/w{w}/'
L = json.load(open(D + 'layout.json'))
try: O = json.load(open(D + 'pbr/pbr.json')).get('splat', {})
except FileNotFoundError: O = {}
HEUR = O.get('macro_heur', w <= 2)   # renkten gölet/ek meydan sezgisi (yalnız D1–D2 renklerine göre ayarlı)
MUD = O.get('mud', 1.0)
play, border = L['play'], L['border']; half = play / 2 + border; size = 2 * half
N = 2048; k = N / size
ys, xs = np.mgrid[0:N, 0:N].astype(np.float32)
X = xs / k - half; Y = ys / k - half
rng = np.random.default_rng(w)
def noise(scale, oct=3):
    out = np.zeros((N, N), np.float32); amp = 1.0; tot = 0
    for o in range(oct):
        n = max(2, int(N / scale * 2 ** o))
        g = Image.fromarray((rng.random((n, n)) * 255).astype(np.uint8)).resize((N, N), Image.BICUBIC)
        out += np.asarray(g, np.float32) / 255 * amp; tot += amp; amp *= 0.5
    return out / tot
n1 = noise(256); n2 = noise(96)
path = np.zeros((N, N), np.float32); plaza = np.zeros((N, N), np.float32)
for c in L['clears']:
    ax, ay, bx, by, r = c['x0'], c['y0'], c['x1'], c['y1'], c['r']
    vx, vy = bx - ax, by - ay; ll = vx * vx + vy * vy
    t = np.clip(((X - ax) * vx + (Y - ay) * vy) / ll, 0, 1) if ll > 1e-6 else 0.0
    d = np.hypot(X - (ax + vx * t), Y - (ay + vy * t))
    if r >= 150:   # açıklık → taş meydan (kenarı düzensiz)
        rr = r * (0.82 if r > 300 else 0.95)
        plaza = np.maximum(plaza, np.clip((rr + (n2 - 0.5) * 70 - d) / 26, 0, 1))
    else:
        rr = r * 0.78
        path = np.maximum(path, np.clip((rr + (n2 - 0.5) * 34 - d) / 14, 0, 1))
m = np.asarray(Image.open(D + 'macro.png').convert('RGB').resize((N, N)).filter(ImageFilter.GaussianBlur(3)), np.float32)
r_, g_, b_ = m[..., 0], m[..., 1], m[..., 2]; Lm = (r_ + g_ + b_) / 3
pond = np.clip(((b_ - r_) - 12) / 8, 0, 1) if HEUR else np.zeros_like(Lm)
pl2 = np.clip(((b_ - g_) + 1) / 4, 0, 1) * np.clip((Lm - 48) / 8, 0, 1) * (1 - pond) if HEUR else np.zeros_like(Lm)
pl2 = np.asarray(Image.fromarray((pl2 * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(5)), np.float32) / 255
plaza = np.maximum(plaza, np.clip(pl2 * 1.3, 0, 1) * (1 - path))
# çamur: düşük frekanslı lekeler + yol kenarlarında aşınma + haritanın koyu yerleri
edge = np.asarray(Image.fromarray((path * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(14)), np.float32) / 255
mud = np.clip((n1 - 0.52) / 0.12, 0, 1) * 0.85 + np.clip(edge * 1.6 - path, 0, 1) * 0.7 + np.clip((np.median(Lm) - 6 - Lm) / 10, 0, 1) * 0.4
mud = np.clip(mud * MUD, 0, 1) * (1 - plaza)
pond = np.asarray(Image.fromarray((pond * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(4)), np.float32) / 255
out = np.stack([path, plaza, mud, 1.0 - pond], -1)   # A ters: kayıplı sıkıştırma saydam pikselin rengini atmasın
Image.fromarray((out * 255).astype(np.uint8), 'RGBA').save(D + 'pbr/splat.png', optimize=True)
Image.fromarray((out[..., :3] * 255).astype(np.uint8)).resize((512, 512)).save(f'/tmp/splat_prev_w{w}.jpg')
print('ok', D + 'pbr/splat.png')
