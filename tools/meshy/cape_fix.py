#!/usr/bin/env python3
"""Pelerin/cübbe deri ağırlığı düzeltici — Meshy otomatik iskeleti kola yakın pelerin/etek
köşelerini kol kemiklerine bağlar; kol inince pelerin kanat gibi kalkar. Kol kemik çizgisinden
uzak (r0..r1 arası yumuşak geçiş) köşelerin kol ağırlığı gövdeye (Spine02) aktarılır.

  cape_fix.py <oyun.glb> [--r0 0.10] [--r1 0.18] [--dry]
Ölçüler rig biriminde (model 1,8 boyunda)."""
import argparse, struct, sys, os
sys.path.insert(0, os.path.dirname(__file__))
from hero_anim import rd, wr

def acc_arr(j, b, ai):
    a = j["accessors"][ai]; bv = j["bufferViews"][a["bufferView"]]
    n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
    fmt = {5126: "f", 5121: "B", 5123: "H"}[a["componentType"]]
    sz = struct.calcsize(fmt)
    stride = bv.get("byteStride", n * sz)
    off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    out = []
    for i in range(a["count"]):
        o = off + i * stride
        out.append(list(struct.unpack_from("<%d%s" % (n, fmt), b, o)))
    return out, (off, stride, fmt, n)

def put(b, meta, i, vals):
    off, stride, fmt, n = meta
    struct.pack_into("<%d%s" % (n, fmt), b, off + i * stride, *vals)

def inv_t(m):
    # sütun-öncelikli 4x4 afin matrisin tersinden öteleme (eklem konumu, model uzayında)
    R = [[m[0], m[4], m[8]], [m[1], m[5], m[9]], [m[2], m[6], m[10]]]
    t = [m[12], m[13], m[14]]
    # R ortonormal varsayılmaz: genel 3x3 ters
    a, b_, c = R[0]; d, e, f = R[1]; g, h, k = R[2]
    det = a * (e * k - f * h) - b_ * (d * k - f * g) + c * (d * h - e * g)
    inv = [[(e * k - f * h) / det, (c * h - b_ * k) / det, (b_ * f - c * e) / det],
           [(f * g - d * k) / det, (a * k - c * g) / det, (c * d - a * f) / det],
           [(d * h - e * g) / det, (b_ * g - a * h) / det, (a * e - b_ * d) / det]]
    return [-(inv[r][0] * t[0] + inv[r][1] * t[1] + inv[r][2] * t[2]) for r in range(3)]

def seg_d(p, a, b):
    ab = [b[i] - a[i] for i in range(3)]; ap = [p[i] - a[i] for i in range(3)]
    L = sum(x * x for x in ab) or 1e-9
    t = max(0.0, min(1.0, sum(ap[i] * ab[i] for i in range(3)) / L))
    q = [a[i] + ab[i] * t for i in range(3)]
    return sum((p[i] - q[i]) ** 2 for i in range(3)) ** 0.5

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("glb"); ap.add_argument("--r0", type=float, default=0.10); ap.add_argument("--r1", type=float, default=0.18)
    ap.add_argument("--dry", action="store_true"); ap.add_argument("--auto", action="store_true"); ap.add_argument("--target", default="auto"); ap.add_argument("--below", type=float, default=-1.0)
    a = ap.parse_args()
    j, b = rd(a.glb)
    sk = j["skins"][0]; joints = sk["joints"]
    names = [j["nodes"][n].get("name", "") for n in joints]
    ibm, _ = acc_arr(j, b, sk["inverseBindMatrices"])
    jpos = [inv_t(m) for m in ibm]
    def desc(root):
        out = set(); st = [root]
        while st:
            n = st.pop(); out.add(n); st.extend(j["nodes"][n].get("children", []))
        return out
    sides = {}
    for s in ("Left", "Right"):
        ni = {j["nodes"][n].get("name"): n for n in joints}
        arm = ni[s + "Arm"]
        dset = desc(arm)
        idx = {k for k, n in enumerate(joints) if n in dset}
        A = jpos[names.index(s + "Arm")]; F = jpos[names.index(s + "ForeArm")]; H = jpos[names.index(s + "Hand")]
        T = [H[i] + (H[i] - F[i]) * 0.45 for i in range(3)]
        sides[s] = (idx, [(A, F), (F, H), (H, T)])
    # hedef: "auto" → köşenin kol dışı ağırlıklarına oranla; yoksa boyuna en yakın gövde kemiğine
    # (kalça hizasındaki etek kalçaya, göğüs hizasındaki pelerin göğse) — tek kemiğe yığmak
    # komşu köşelerle sert geçiş (siyah diken) yapıyordu
    torso = [names.index(n) for n in ("Hips", "Spine", "Spine01", "Spine02") if n in names]
    def tgt_for(pv):
        if a.target != "auto": return names.index(a.target)
        return min(torso, key=lambda k: abs(jpos[k][1] - pv[1]))
    # kol kalınlığı: kolu ağırlıklı (>0,8) köşelerin kemik çizgisine uzaklığının alt yüzdeliği
    # (kalın kollu kahramanlar yanlışlıkla gövdeye bağlanmasın) → eşikler buna göre ölçeklenir
    if a.auto:
        ds = []
        for me in j["meshes"]:
            for p in me["primitives"]:
                at = p["attributes"]
                if "JOINTS_0" not in at: continue
                P, _ = acc_arr(j, b, at["POSITION"]); J, _ = acc_arr(j, b, at["JOINTS_0"]); W, _ = acc_arr(j, b, at["WEIGHTS_0"])
                for v in range(0, len(P), 3):
                    for s, (idx, segs) in sides.items():
                        wa = sum(W[v][k] for k in range(4) if J[v][k] in idx)
                        if wa > 0.8: ds.append(min(seg_d(P[v], s0, s1) for s0, s1 in segs[:2]))
        ds.sort()
        r = ds[int(len(ds) * 0.3)] if ds else 0.05
        a.r0 = max(a.r0, r * 2.2); a.r1 = max(a.r1, r * 3.4, a.r0 + 0.06)
        print("kol yarıçapı ~%.3f → r0 %.3f r1 %.3f" % (r, a.r0, a.r1))
    tot = moved = 0
    for me in j["meshes"]:
        for p in me["primitives"]:
            at = p["attributes"]
            if "JOINTS_0" not in at: continue
            P, _ = acc_arr(j, b, at["POSITION"])
            J, jm = acc_arr(j, b, at["JOINTS_0"])
            W, wm = acc_arr(j, b, at["WEIGHTS_0"])
            for v in range(len(P)):
                w = {}
                for k in range(4):
                    if W[v][k] > 0: w[J[v][k]] = w.get(J[v][k], 0.0) + W[v][k]
                ch = False
                for s, (idx, segs) in sides.items():
                    other = sides["Right" if s == "Left" else "Left"][0]
                    wa = sum(x for jj, x in w.items() if jj in idx)
                    if wa <= 0.02: continue
                    if a.below >= 0.0:
                        # --below: el hizasının altındaki etek elden koparılır (kol/yen dokunulmaz)
                        if wa > 0.6: continue   # elin/kolun kendi köşesi
                        hy = min(segs[2][1][1], segs[2][0][1]) - 0.03   # parmak ucu hizası
                        f = (hy - P[v][1]) / max(1e-6, a.below)
                        if f <= 0.0: continue
                        f = min(1.0, f); f = f * f * (3 - 2 * f)
                    else:
                        d = min(seg_d(P[v], s0, s1) for s0, s1 in segs)
                        if d <= a.r0: continue
                        f = min(1.0, (d - a.r0) / (a.r1 - a.r0)); f = f * f * (3 - 2 * f)
                    rest = {jj: x for jj, x in w.items() if jj not in idx and jj not in other}
                    rs = sum(rest.values())
                    for jj in list(w):
                        if jj in idx: w[jj] *= (1 - f)
                    if a.target == "auto" and rs > 0.15:
                        for jj, x in rest.items(): w[jj] += wa * f * x / rs
                    else:
                        t = tgt_for(P[v]); w[t] = w.get(t, 0.0) + wa * f
                    ch = True
                    if f > 0.5: moved += 1
                tot += 1
                if not ch: continue
                top = sorted(w.items(), key=lambda x: -x[1])[:4]
                sm = sum(x for _, x in top) or 1.0
                top = [(jj, x / sm) for jj, x in top] + [(0, 0.0)] * (4 - len(top))
                if not a.dry:
                    put(b, jm, v, [jj for jj, _ in top]); put(b, wm, v, [x for _, x in top])
    print("%s: %d / %d köşe gövdeye aktarıldı" % (os.path.basename(a.glb), moved, tot))
    if not a.dry: wr(a.glb, j, b)

if __name__ == "__main__":
    main()
