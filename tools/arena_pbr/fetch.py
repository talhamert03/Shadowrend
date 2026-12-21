"""Poly Haven (CC0) dokularını katmanlı zemin için indirip paketler.
Kullanım: python3 tools/arena_pbr/fetch.py <dünya> <yol_doku> <meydan_doku> <çamur_doku>
Çıktı: godot/assets/arena/w<n>/pbr/{p,q,m}_col.png (RGB renk + A yükseklik, 1024) ve {p,q,m}_nor.jpg (GL normal, 1024).
İçe aktarma ayarları w1'den kopyalanır (VRAM: ASTC/BPTC, yüksek kalite)."""
import io, json, os, sys, urllib.request
from PIL import Image
import numpy as np
w = int(sys.argv[1]); names = dict(zip('pqm', sys.argv[2:5]))
D = f'godot/assets/arena/w{w}/pbr/'; os.makedirs(D, exist_ok=True)
N = 1024
def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'arena-pbr-fetch'})) as r: return r.read()
def tmpl(src, dst):
    lines = [l for l in open(src).read().split('\n') if not l.startswith(('uid=', 'path', 'dest_files', 'source_file'))]
    open(dst, 'w').write('\n'.join(lines))
def norm(col, hgt):
    """Doku seti farkı olmasın: açıklık ort. 0.38 / sapma 0.10 (palet rampasının ortasına oturur),
    yükseklik %5–50–95 = 0.30–0.50–0.70 (derz mürekkebi ve geçiş eşikleri her dokuda aynı çalışır)."""
    c = np.asarray(col, np.float32) / 255; L = c @ np.array([.299, .587, .114], np.float32)
    Ln = np.clip((L - L.mean()) / max(L.std(), 1e-3) * 0.10 + 0.38, 0.02, 0.98)
    c = np.clip(c * (Ln / np.maximum(L, 1e-3))[..., None], 0, 1)
    h = np.asarray(hgt, np.float32) / 255; p5, p50, p95 = np.percentile(h, [5, 50, 95])
    h = np.where(h < p50, 0.5 - (p50 - h) / max(p50 - p5, 1e-3) * 0.2, 0.5 + (h - p50) / max(p95 - p50, 1e-3) * 0.2)
    return Image.fromarray((c * 255 + 0.5).astype(np.uint8)), Image.fromarray((np.clip(h, 0, 1) * 255 + 0.5).astype(np.uint8))
if sys.argv[2] == '--renorm':   # mevcut 1024 dosyaları yeniden dengele (indirmeden)
    for k in 'pqm':
        im = Image.open(f'godot/assets/arena/w{w}/pbr/{k}_col.png'); col, hgt = norm(im.convert('RGB'), im.getchannel('A'))
        col.putalpha(hgt); col.save(f'godot/assets/arena/w{w}/pbr/{k}_col.png', optimize=True); print(w, k, 'renorm')
    sys.exit()
for k, nm in names.items():
    f = json.loads(get(f'https://api.polyhaven.com/files/{nm}'))
    img = lambda key: Image.open(io.BytesIO(get(f[key]['2k']['jpg']['url'])))
    col = img('Diffuse').convert('RGB').resize((N, N), Image.LANCZOS)
    hgt = img('Displacement').convert('L').resize((N, N), Image.LANCZOS)
    nor = img('nor_gl').convert('RGB').resize((N, N), Image.LANCZOS)
    col, hgt = norm(col, hgt)
    col.putalpha(hgt); col.save(D + f'{k}_col.png', optimize=True)
    nor.save(D + f'{k}_nor.jpg', quality=92)
    for ext in ('_col.png', '_nor.jpg'):
        if not os.path.exists(D + k + ext + '.import'): tmpl(f'godot/assets/arena/w1/pbr/{k}{ext}.import', D + k + ext + '.import')
    print(w, k, nm)
