"""Vuruş dokuları (fx_comic biçimi): R ton (0.6 gövde → 1 beyaz çekirdek) · G mürekkep · A örtü
→ godot/assets/fx/comic/{hit_star,hit_cut,hit_puff}.png"""
import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
O = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../godot/assets/fx/comic/')
S = 256; K = 4
def mask(polys, circles=()):
    im = Image.new('L', (S * K, S * K), 0); d = ImageDraw.Draw(im)
    for p in polys: d.polygon([(x * K, y * K) for x, y in p], fill=255)
    for x, y, r in circles: d.ellipse([(x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K], fill=255)
    return np.asarray(im.resize((S, S), Image.LANCZOS), np.float32) / 255
def out(name, ink, body, core, soft=1.2):
    b = lambda a: np.asarray(Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(soft)), np.float32) / 255
    r = 0.55 * body + 0.45 * b(core)
    g = np.clip(ink - body, 0, 1)
    Image.fromarray((np.dstack([r, g, np.zeros_like(r), ink]) * 255).clip(0, 255).astype(np.uint8), 'RGBA').save(O + name)
def star(R, r, n, seed, off=0.0):
    rnd = random.Random(seed); P = []
    for i in range(n):
        a = math.tau * i / n + off
        k = R * (1.0 if i % 2 == 0 else 0.74) * rnd.uniform(0.92, 1.0)
        P.append((128 + math.cos(a) * k, 128 + math.sin(a) * k))
        a += math.tau / n / 2
        P.append((128 + math.cos(a) * r, 128 + math.sin(a) * r))
    return P
out('hit_star.png', mask([star(124, 58, 9, 3)]), mask([star(110, 50, 9, 3)]), mask([star(74, 32, 9, 3)]), 3.0)
def lens(L, w, bow=0.0):
    a = [(128 + math.cos(math.pi * i / 40) * -L, 128 - math.sin(math.pi * i / 40) ** 1.4 * w - bow * math.sin(math.pi * i / 40)) for i in range(41)]
    b = [(128 + math.cos(math.pi * i / 40) * L, 128 + math.sin(math.pi * i / 40) ** 1.4 * w - bow * math.sin(math.pi * i / 40)) for i in range(41)]
    return a + b
out('hit_cut.png', mask([lens(125, 58)]), mask([lens(118, 44)]), mask([lens(104, 20)]), 2.0)
C = [(128 + math.cos(i * math.tau / 7) * 56, 128 + math.sin(i * math.tau / 7) * 56, 40 + 9 * math.sin(i * 2.7)) for i in range(7)]
g = lambda k, dy=0: mask([], [(x, y + dy, r + k) for x, y, r in C] + [(128, 128 + dy, 62 + k)])
out('hit_puff.png', g(0), g(-7), mask([], [(x - 5, y - 9, r - 20) for x, y, r in C] + [(122, 118, 44)]), 6.0)
