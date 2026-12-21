"""Zafer / yenilgi ekranı parçaları (kurdele, yıldız, yuva, madalyon) → assets/ui/kit/end.png
3× yoğunluk; 2× üst örnekleme. Kullanım: python3 gen_end.py cikti.png"""
import sys, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
D, SS = 3, 2
K = D * SS
def C(h, a=255): h = h.lstrip('#'); return tuple(int(h[i:i+2], 16) for i in (0, 2, 4)) + (a,)
def new(w, h): return Image.new('RGBA', (int(w*K), int(h*K)), (0, 0, 0, 0))
def mask_poly(size, pts):
    m = Image.new('L', size, 0); ImageDraw.Draw(m).polygon([(x*K, y*K) for x, y in pts], fill=255); return m
def grow(m, px): return m.filter(ImageFilter.GaussianBlur(px*K*0.55)).point(lambda v: 255 if v > 18 else 0).filter(ImageFilter.GaussianBlur(K*0.25))
def vgrad(size, stops, y0, y1):
    ys = np.linspace(0, size[1]/K, size[1]); t = np.clip((ys-y0)/(y1-y0), 0, 1)
    arr = np.zeros((size[1], size[0], 4), np.uint8)
    for c in range(3): arr[..., c] = np.interp(t, [s[0] for s in stops], [C(s[1])[c] for s in stops])[:, None]
    arr[..., 3] = 255
    return Image.fromarray(arr)
def put(im, m, fill):
    lay = fill if isinstance(fill, Image.Image) else Image.new('RGBA', im.size, fill)
    a = Image.fromarray((np.asarray(m, np.uint16) * np.asarray(lay.getchannel('A'), np.uint16) // 255).astype(np.uint8))
    lay = lay.copy(); lay.putalpha(a); im.alpha_composite(lay)
def shadow(im, m, dy, blur, a):
    s = Image.new('L', im.size, 0); s.paste(m, (0, int(dy*K))); s = s.filter(ImageFilter.GaussianBlur(blur*K)).point(lambda v: int(v*a))
    out = Image.new('RGBA', im.size, (0, 0, 0, 0)); put(out, s, (6, 4, 10, 255)); out.alpha_composite(im); return out

def ribbon(W, H, hi, mid, lo, trim, trim2, tail_hi, tail_lo):
    im = new(W, H); sz = im.size
    y0, bh = 18, 62               # ana bant
    x0, x1 = 34, W-34
    tails = []
    for s in (0, 1):
        f = (lambda x: x) if s == 0 else (lambda x: W-x)
        tails.append([(f(4), y0+17), (f(x0+30), y0+17), (f(x0+30), y0+bh+15), (f(4), y0+bh+15), (f(19), y0+bh/2+16)])
    mt = Image.new('L', sz, 0)
    for p in tails: mt.paste(255, None, mask_poly(sz, p))
    put(im, grow(mt, 3), C('#0d0912'))
    put(im, mt, vgrad(sz, [(0, tail_hi), (1, tail_lo)], y0+17, y0+bh+15))
    # kuyruk kenar çizgisi
    for yy in (y0+22, y0+bh+8):
        l = Image.new('L', sz, 0); ImageDraw.Draw(l).rectangle([0, yy*K, sz[0], (yy+2)*K], fill=150)
        put(im, Image.fromarray(np.minimum(np.asarray(l), np.asarray(mt))), C(trim2))
    # katlanma üçgeni
    for s in (0, 1):
        f = (lambda x: x) if s == 0 else (lambda x: W-x)
        m = mask_poly(sz, [(f(x0), y0+bh-1), (f(x0+30), y0+bh-1), (f(x0+30), y0+bh+15)])
        put(im, grow(m, 1.5), C('#0d0912')); put(im, m, C('#1c070d') if trim == '#ffe08a' else C('#14161f'))
    m = Image.new('L', sz, 0); ImageDraw.Draw(m).rounded_rectangle([x0*K, y0*K, x1*K, (y0+bh)*K], radius=5*K, fill=255)
    put(im, grow(m, 3.4), C('#0d0912'))
    put(im, m, vgrad(sz, [(0, hi), (.48, mid), (.52, lo), (1, lo)], y0, y0+bh))
    # alt gölge, üst parlaklık
    g = Image.new('L', sz, 0); ImageDraw.Draw(g).rectangle([x0*K, y0*K, x1*K, (y0+bh*.46)*K], fill=22)
    put(im, Image.fromarray(np.minimum(np.asarray(g), np.asarray(m))), (255, 255, 255, 255))
    for yy, hh, col in ((y0+4, 3, trim), (y0+4+3, 1, trim2), (y0+bh-8, 3, trim), (y0+bh-5, 1, trim2)):
        l = Image.new('L', sz, 0); ImageDraw.Draw(l).rectangle([x0*K, yy*K, x1*K, (yy+hh)*K], fill=255)
        put(im, Image.fromarray(np.minimum(np.asarray(l), np.asarray(m))), C(col))
    # yan karartı (silindirik his)
    ys = np.asarray(m, np.float32); xs = np.linspace(-1, 1, sz[0]); sh = (np.abs(xs)**5*95)[None, :]
    put(im, Image.fromarray(np.minimum(ys, sh).astype(np.uint8)), (0, 0, 0, 255))
    # yay: ortası yukarıda
    a = np.asarray(im); out = np.zeros_like(a); cx = sz[0]/2; sag = 11*K
    for x in range(sz[0]):
        dy = int(sag*((x-cx)/cx)**2)
        out[dy:, x] = a[:sz[1]-dy, x] if dy else a[:, x]
    im = Image.fromarray(out)
    return shadow(im, im.getchannel('A'), 4, 4, .6)

def star_pts(c, R, r, rot=-math.pi/2):
    return [(c[0]+math.cos(rot+i*math.pi/5)*(R if i % 2 == 0 else r), c[1]+math.sin(rot+i*math.pi/5)*(R if i % 2 == 0 else r)) for i in range(10)]
def star(W, filled):
    im = new(W, W); sz = im.size; c = (W/2, W/2+2); R = W*0.40
    P = star_pts(c, R, R*0.56)
    m = mask_poly(sz, P).filter(ImageFilter.GaussianBlur(3.2*K)).point(lambda v: 255 if v > 118 else 0)   # yuvarlak köşe
    m = m.filter(ImageFilter.GaussianBlur(K*.3))
    put(im, grow(m, 4.2), C('#0d0912'))
    if filled:
        put(im, grow(m, 1.6), vgrad(sz, [(0, '#c98a1e'), (1, '#7a4508')], W*.1, W*.9))
        put(im, m, vgrad(sz, [(0, '#ffe98a'), (.5, '#ffc02e'), (1, '#f08a12')], W*.12, W*.86))
        # yüzeyler: ışık sol üstten
        for i in range(10):
            a, b = P[i], P[(i+1) % 10]; mx, my = (a[0]+b[0])/2-c[0], (a[1]+b[1])/2-c[1]
            nx, ny = b[1]-a[1], a[0]-b[0]; n = math.hypot(nx, ny); l = (nx*-0.5+ny*-0.86)/n
            t = mask_poly(sz, [c, a, b]); t = Image.fromarray(np.minimum(np.asarray(t), np.asarray(m)))
            put(im, t, (255, 255, 235, int(max(0, l)*105)) if l > 0 else (150, 60, 0, int(-l*80)))
        g = Image.new('L', sz, 0); ImageDraw.Draw(g).ellipse([(c[0]-R*.62)*K, (c[1]-R*.92)*K, (c[0]+R*.5)*K, (c[1]-R*.02)*K], fill=62)
        put(im, Image.fromarray(np.minimum(np.asarray(g.filter(ImageFilter.GaussianBlur(K))), np.asarray(m))), (255, 255, 255, 255))
    else:
        put(im, grow(m, 1.6), C('#4b4759'))
        put(im, m, vgrad(sz, [(0, '#15131c'), (1, '#2a2734')], W*.12, W*.86))
    return shadow(im, im.getchannel('A'), 3, 3, .55)

def ring(W, a, b, c_, d):
    """madalyon çerçevesi: iç boşluk saydam, üç kademeli metal"""
    im = new(W, W); sz = im.size; c = W/2; R = W*.44
    def disc(r):
        m = Image.new('L', sz, 0); ImageDraw.Draw(m).ellipse([(c-r)*K, (c-r)*K, (c+r)*K, (c+r)*K], fill=255); return m
    for r, f in ((R+3, C('#0d0912')), (R, vgrad(sz, [(0, a), (.5, b), (1, c_)], c-R, c+R)), (R-4.5, vgrad(sz, [(0, c_), (1, a)], c-R, c+R)), (R-7, vgrad(sz, [(0, b), (1, d)], c-R, c+R)), (R-10, C('#0d0912'))):
        put(im, disc(r), f)
    # perçinler
    for i in range(12):
        an = i*math.tau/12; x, y = c+math.cos(an)*(R-5.6), c+math.sin(an)*(R-5.6)
        for rr, col in ((2.3, C(d)), (1.5, C(a))):
            m = Image.new('L', sz, 0); ImageDraw.Draw(m).ellipse([(x-rr)*K, (y-rr)*K, (x+rr)*K, (y+rr)*K], fill=255); put(im, m, col)
    im = shadow(im, im.getchannel('A'), 4, 4, .6)
    arr = np.array(im); hole = np.asarray(disc(R-12), np.uint16); arr[..., 3] = (arr[..., 3].astype(np.uint16)*(255-hole)//255).astype(np.uint8)
    return Image.fromarray(arr)

if __name__ == '__main__':
    parts = {
        'rib_win': ((0, 0), ribbon(370, 124, '#f0344a', '#cf1c31', '#a80f22', '#ffe08a', '#a8651a', '#a01024', '#5e0816')),
        'rib_lose': ((0, 126), ribbon(370, 124, '#7d8597', '#5f6678', '#474d5e', '#c3cad8', '#2f3442', '#444a5a', '#262a36')),
        'star': ((0, 252), star(104, True)), 'star0': ((106, 252), star(104, False)),
        'ring_win': ((372, 0), ring(186, '#fff0b8', '#f2b53c', '#a2611a', '#6d3c0c')),
        'ring_lose': ((372, 188), ring(186, '#d5dae6', '#8d95a8', '#4c5265', '#2b2f3c')),
    }
    A = Image.new('RGBA', (560*D, 376*D), (0, 0, 0, 0))
    for n, ((x, y), im) in parts.items():
        im = im.resize((im.width//SS, im.height//SS), Image.LANCZOS); A.alpha_composite(im, (x*D, y*D)); print(n, x*D, y*D, im.size)
    A.save(sys.argv[1], optimize=True)
