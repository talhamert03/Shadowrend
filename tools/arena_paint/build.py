"""Boyalı zemin seti: kaynak döşemeler (src_g*, src_p*) → godot/assets/arena/w<n>/ground/{g,p,mask}.png
g = taban, p = taş yol (A = taş yüksekliği), mask: R yol+meydan · G geniş halka (yol omzu/gölge) · B leke · A 1-gölet
Maske bir kez üretildi (mask.png kalıcı kaynak); splat.png artık yok, tekrar çalıştırmak yalnız dokuları yeniler."""
import os, sys, shutil
import numpy as np
from PIL import Image, ImageFilter
H = os.path.dirname(os.path.abspath(__file__)); R = os.path.join(H, '../../godot/assets/arena')
def blur(a, r):
    """dikişsiz bulanıklık (kenarlar sarılır)"""
    p = int(r * 3); a = np.pad(a, p, mode='wrap')
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))
    return np.asarray(im, np.float32)[p:-p, p:-p]
def seamless(a, W=90):
    """karşı kenarların renk farkını kenardan içeri doğru sönen rampayla kapatır (desen zaten tutuyor)"""
    for ax in (1, 0):
        a = np.moveaxis(a, ax, 0)
        d = a[0] - a[-1]
        n = 9; k = np.ones(n) / n
        d = np.stack([np.convolve(np.pad(d[:, c], n // 2, mode='wrap'), k, 'valid') for c in range(3)], 1)
        t = np.clip(1 - np.arange(W) / W, 0, 1) ** 2
        a[:W] -= d[None] * 0.5 * t[:, None, None]; a[-W:] += d[None] * 0.5 * t[::-1][:, None, None]
        a = np.moveaxis(a, 0, ax)
    return np.clip(a, 0, 255)
def load(k, w): return np.asarray(Image.open(f'{H}/src_{k}{w}.png').convert('RGB'), np.float32).copy()
def lum(a): return a @ np.array([.299, .587, .114], np.float32)
def main(w):
    D = f'{R}/w{w}/ground/'; os.makedirs(D, exist_ok=True)
    if w == 4:      # katedral tabanı: kumtaşı plakalar mor-gri tonlara eşlenir
        s = load('p', 7); l = lum(s) / 255; l = (l - l.mean()) * 1.0 + 0.5
        g = np.stack([l * 128 + 12, l * 108 + 10, l * 138 + 14], 2)
    else: g = load('g', w)
    g = seamless(g); p = seamless(load('p', w))
    # yükseklik: taş içi yüksek, derz alçak (w8'de derz karla dolu → ters)
    l = lum(p); lo = blur(l, 26); d = blur(l, 2.2) - lo
    if w == 8: d = -d
    h = np.clip(0.62 + d / 60, 0, 1); h[h > .62] = .62 + (h[h > .62] - .62) * .8
    Image.fromarray(g.astype(np.uint8)).save(D + 'g.png', optimize=True)
    Image.fromarray(np.dstack([p, h * 255]).astype(np.uint8)).save(D + 'p.png', optimize=True)
    sp = f'{R}/w{w}/pbr/splat.png'
    if os.path.exists(sp):
        s = Image.open(sp); r, gg, b, a = [np.asarray(c.resize((1024, 1024), Image.LANCZOS), np.float32) for c in s.split()]
        u = np.maximum(r, gg)
        ui = Image.fromarray(u.astype(np.uint8)).filter(ImageFilter.GaussianBlur(2.0))
        wide = ui.filter(ImageFilter.GaussianBlur(15))
        bl = Image.fromarray(np.clip((b - 90) * 1.55, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(9))
        Image.merge('RGBA', (ui, wide, bl, Image.fromarray(a.astype(np.uint8)))).save(D + 'mask.png', optimize=True)
    src = f'{R}/w{w}/pbr/'
    for o, t in (('g', 'p_col'), ('p', 'p_col'), ('mask', 'splat')):
        i = f'{src}{t}.png.import'
        if os.path.exists(i) and not os.path.exists(D + o + '.png.import'):
            x = open(i).read()
            params = x[x.index('[params]'):]
            open(D + o + '.png.import', 'w').write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://assets/arena/w%d/ground/%s.png"\n\n' % (w, o) + params)
    print(w, 'ok', g.mean((0, 1)).round(), p.mean((0, 1)).round())
for w in ([int(x) for x in sys.argv[1:]] or range(1, 11)): main(w)
