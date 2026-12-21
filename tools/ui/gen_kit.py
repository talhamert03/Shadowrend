#!/usr/bin/env python3
"""Arayüz kiti atlası: parlak düğme, panel, oyuk, altın çerçeve, ışıma (hepsi dokuz parçalı).
Gövdeler gri tonludur ve oyunda renklendirilir; parlaklık/çerçeve ayrı parçadır. Tek doku = toplu çizim.
Çıktı: godot/assets/ui/kit/kit.png — yerleşim ComicSkin.KIT ile birebir aynı olmalı."""
import os
import numpy as np
from PIL import Image

K = 3                       # doku / mantıksal px
RW, RH = 72, 76             # bölge (mantıksal)
BX, BY, BS = 8, 6, 56       # kutu konumu ve boyu
R = 14.0
OUT = os.path.join(os.path.dirname(__file__), "../../godot/assets/ui/kit/kit.png")

yy, xx = np.mgrid[0:RH * K, 0:RW * K]
X = (xx + 0.5) / K - BX
Y = (yy + 0.5) / K - BY


def sdf(l, t, r, b, rad):
    cx, cy = (l + r) / 2, (t + b) / 2
    qx = np.abs(X - cx) - (r - l) / 2 + rad
    qy = np.abs(Y - cy) - (b - t) / 2 + rad
    return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - rad


def cov(d, soft=1.0 / K):
    return np.clip(0.5 - d / soft, 0, 1)


def ss(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class L:
    def __init__(s):
        s.c = np.zeros((RH * K, RW * K, 3)); s.a = np.zeros((RH * K, RW * K))

    def over(s, col, a):
        col = np.asarray(col, float)
        if col.ndim == 0: col = np.repeat(col[None], 3)
        if col.ndim == 1: col = np.broadcast_to(col, s.c.shape)
        elif col.ndim == 2: col = np.repeat(col[..., None], 3, 2)
        na = a + s.a * (1 - a)
        s.c = np.where(na[..., None] > 1e-5, (col * a[..., None] + s.c * (s.a * (1 - a))[..., None]) / np.maximum(na, 1e-5)[..., None], s.c)
        s.a = na

    def img(s):
        return np.dstack([s.c, s.a])


def grad(stops, v):
    ps = [p for p, _ in stops]
    return np.dstack([np.interp(v, ps, [c[i] for _, c in stops]) for i in range(3)])


V = Y / BS                  # 0 üst … 1 alt
box = sdf(0, 0, BS, BS, R)
OUTL = 2.2
LIP = 6.5


def shadow(l, dy, blur, al):
    d = sdf(0, dy, BS, BS + dy, R)
    l.over(0.0, al * (1 - ss(-blur * 0.6, blur, d)))


def btn_body():
    l = L(); shadow(l, 4, 6, 0.55)
    l.over(0.045, cov(box))
    lip = sdf(OUTL, OUTL, BS - OUTL, BS - OUTL, R - OUTL)
    l.over(np.interp(V, [0.7, 0.88, 1.0], [0.56, 0.52, 0.38]), cov(lip))
    face = sdf(OUTL, OUTL, BS - OUTL, BS - OUTL - LIP, R - OUTL)
    l.over(np.interp(V, [0, 0.35, 0.9], [1.0, 0.95, 0.80]), cov(face))
    # yüzün alt pahı: yüz ile kalın etek arasında ince koyu geçiş
    l.over(0.0, cov(face) * (1 - cov(face + 2.2, 1.6)) * np.interp(V, [0.6, 0.86], [0.0, 0.22]))
    return l.img()


def btn_gloss():
    l = L()
    face = sdf(OUTL, OUTL, BS - OUTL, BS - OUTL - LIP, R - OUTL)
    sheen = sdf(OUTL + 2, OUTL + 1.8, BS - OUTL - 2, OUTL + 1.8 + 34, R - OUTL - 2)
    l.over(1.0, cov(sheen) * np.interp(Y, [3, 17.5, 19.2, 20], [0.36, 0.13, 0.03, 0.0]))
    # üst kenar parıltısı (iç kontur, aşağı doğru söner)
    ring = cov(face) * (1 - cov(face + 1.5, 0.8))
    l.over(1.0, ring * np.interp(Y, [0, 6, 20, 40, 52], [0.85, 0.55, 0.14, 0.06, 0.16]))
    return l.img()


# seçim çerçevesi: kalın, düz, şeker gibi altın — ince metal çizgi değil
SOLID = [(0.0, (1.0, 0.93, 0.55)), (0.12, (1.0, 0.83, 0.32)), (0.6, (1.0, 0.70, 0.18)), (0.9, (0.93, 0.52, 0.10)), (1.0, (0.80, 0.40, 0.08))]


def rim_solid():
    l = L()
    band = cov(box + OUTL) * (1 - cov(box + OUTL + 3.8))
    l.over(grad(SOLID, V), band)
    l.over(1.0, cov(box + OUTL) * (1 - cov(box + OUTL + 1.2, 0.7)) * np.interp(Y, [0, 10, 30], [0.75, 0.3, 0.0]))
    l.over(0.03, cov(box + OUTL + 3.8) * (1 - cov(box + OUTL + 5.2)) * 0.7)
    return l.img()


def rim_soft():
    """ikincil kenar: renksiz yumuşak pah (altın çizgi yerine)"""
    l = L()
    band = cov(box + 1.6) * (1 - cov(box + 3.8, 1.0))
    l.over(np.dstack([np.full_like(V, .86), np.full_like(V, .84), np.full_like(V, .98)]), band * np.interp(Y, [0, 10, 34, 56], [0.62, 0.40, 0.22, 0.14]))
    return l.img()


def panel_body():
    l = L(); shadow(l, 5, 8, 0.6)
    l.over(0.035, cov(box))
    face = sdf(1.6, 1.6, BS - 1.6, BS - 1.6, R - 1.6)
    l.over(np.interp(V, [0, 0.3, 0.75, 1], [1.0, 0.92, 0.80, 0.70]), cov(face))
    return l.img()


def panel_gloss():
    l = L()
    face = sdf(1.6, 1.6, BS - 1.6, BS - 1.6, R - 1.6)
    l.over(1.0, cov(face) * np.interp(Y, [0, 18], [0.085, 0.0]))
    ring = cov(face) * (1 - cov(face + 1.1, 0.6))
    l.over(1.0, ring * np.interp(Y, [0, 8, 30, 56], [0.42, 0.22, 0.09, 0.05]))
    return l.img()


def inset():
    l = L()
    l.over(0.0, cov(box) * 0.50)
    l.over(0.0, cov(box) * (1 - ss(0, 7, Y + 0 * X)) * 0.45)
    ring = cov(box) * (1 - cov(box + 1.0, 0.6))
    l.over(1.0, ring * np.interp(Y, [0, 40, 56], [0.0, 0.04, 0.20]))
    return l.img()


def glow():
    l = L()
    g = np.where(box > 0, np.exp(-(np.maximum(box, 0) / 3.0) ** 1.1), 1 - cov(box + 2.0, 1.2))
    edge = np.minimum(np.minimum(X + BX, RW - BX - X), np.minimum(Y + BY, RH - BY - Y))
    l.over(1.0, g * np.clip(edge / 2.5, 0, 1))
    return l.img()


def disc(n=128):
    y, x = np.mgrid[0:n, 0:n]
    d = np.hypot(x + .5 - n / 2, y + .5 - n / 2) / (n / 2)
    a = np.clip(1 - d, 0, 1); a = a * a * (3 - 2 * a)
    return np.dstack([np.ones((n, n, 3)), a])


def star(n=128):
    y, x = np.mgrid[0:n, 0:n]
    x = np.abs(x + .5 - n / 2) / (n / 2); y = np.abs(y + .5 - n / 2) / (n / 2)
    a = np.exp(-x * 26 * (0.25 + y)) * np.clip(1 - y, 0, 1) ** 1.5 + np.exp(-y * 26 * (0.25 + x)) * np.clip(1 - x, 0, 1) ** 1.5
    a = a + 0.6 * np.exp(-(x * x + y * y) * 60)
    return np.dstack([np.ones((n, n, 3)), np.clip(a, 0, 1)])


def main():
    G = 4
    W, H = 4 * (RW * K + G), 2 * (RH * K + G) + 128 + G
    A = np.zeros((H, W, 4))
    parts = [btn_body(), btn_gloss(), rim_solid(), glow(), panel_body(), panel_gloss(), rim_soft(), inset()]
    for i, p in enumerate(parts):
        x = (i % 4) * (RW * K + G); y = (i // 4) * (RH * K + G)
        A[y:y + p.shape[0], x:x + p.shape[1]] = p
    y = 2 * (RH * K + G)
    A[y:y + 128, 0:128] = disc(); A[y:y + 128, 132:260] = star()
    # saydam komşu piksellerin rengi süzmede kenar yapmasın
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    Image.fromarray((np.clip(A, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(OUT, optimize=True)
    print(OUT, W, H)


main()
