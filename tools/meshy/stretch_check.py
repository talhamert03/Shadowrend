#!/usr/bin/env python3
"""Deri gerilme ölçer — kahraman GLB'sinin tüm kliplerini örnekleyip doğrusal deri (LBS) ile
köşeleri hareket ettirir, üçgen kenarlarının dinlenme boyuna oranını ölçer. Bozuk rig (ölü
kemiğe bağlı pelerin, eksik kol ağırlığı) burada 3×+ gerilen kenar olarak görünür.

  stretch_check.py <a.glb> [b.glb …] [--n 8]
Çıktı: dosya, en kötü klip, %99,9 oran, 3×'ten fazla gerilen kenar sayısı (en kötü kare)."""
import argparse, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from hero_anim import rd
from cape_fix import acc_arr

def q2m(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])

def trs(t, r, s):
    m = np.eye(4); m[:3, :3] = q2m(r) * np.array(s); m[:3, 3] = t; return m

def node_local(n):
    if "matrix" in n: return np.array(n["matrix"]).reshape(4, 4).T
    return trs(n.get("translation", [0, 0, 0]), n.get("rotation", [0, 0, 0, 1]), n.get("scale", [1, 1, 1]))

def sample(times, vals, t, path):
    if t <= times[0]: return vals[0]
    if t >= times[-1]: return vals[-1]
    i = np.searchsorted(times, t) - 1; f = (t - times[i]) / (times[i + 1] - times[i])
    a, b = vals[i], vals[i + 1]
    if path == "rotation":
        if np.dot(a, b) < 0: b = -b
        q = a * (1 - f) + b * f; return q / np.linalg.norm(q)
    return a * (1 - f) + b * f

where = [""]
def check(f, n):
    j, b = rd(f)
    sk = j["skins"][0]; joints = sk["joints"]
    ibm = np.array(acc_arr(j, b, sk["inverseBindMatrices"])[0]).reshape(-1, 4, 4).transpose(0, 2, 1)
    par = {}
    for i, nd in enumerate(j["nodes"]):
        for c in nd.get("children", []): par[c] = i
    order = []
    def visit(i):
        order.append(i)
        for c in j["nodes"][i].get("children", []): visit(c)
    for r in [i for i in range(len(j["nodes"])) if i not in par]: visit(r)
    prims = []
    for me in j["meshes"]:
        for p in me["primitives"]:
            at = p["attributes"]
            if "JOINTS_0" not in at: continue
            P = np.array(acc_arr(j, b, at["POSITION"])[0]); J = np.array(acc_arr(j, b, at["JOINTS_0"])[0], dtype=int)
            W = np.array(acc_arr(j, b, at["WEIGHTS_0"])[0]); I = np.array(acc_arr(j, b, p["indices"])[0], dtype=int).reshape(-1, 3)
            E = np.unique(np.sort(np.concatenate([I[:, [0, 1]], I[:, [1, 2]], I[:, [0, 2]]]), axis=1), axis=0)
            L0 = np.linalg.norm(P[E[:, 0]] - P[E[:, 1]], axis=1)
            keep = L0 > 1e-4
            prims.append((P, J, W, E[keep], L0[keep]))
    worst = (0.0, 0, "", 0.0)
    where[0] = ""
    for an in j.get("animations", []):
        ch = []
        T = 0.0
        for c in an["channels"]:
            s = an["samplers"][c["sampler"]]
            tt = np.array(acc_arr(j, b, s["input"])[0]).ravel(); vv = np.array(acc_arr(j, b, s["output"])[0])
            T = max(T, tt[-1]); ch.append((c["target"]["node"], c["target"]["path"], tt, vv))
        for t in np.linspace(0, T, n):
            loc = {}
            for i, nd in enumerate(j["nodes"]):
                loc[i] = [nd.get("translation", [0, 0, 0]), nd.get("rotation", [0, 0, 0, 1]), nd.get("scale", [1, 1, 1])]
            for ni, path, tt, vv in ch:
                k = {"translation": 0, "rotation": 1, "scale": 2}[path]
                loc[ni][k] = sample(tt, vv, t, path)
            G = {}
            for i in order:
                m = trs(*loc[i]) if "matrix" not in j["nodes"][i] else node_local(j["nodes"][i])
                G[i] = G[par[i]] @ m if i in par else m
            # iskelet kökünün dünya dönüşü deri uzayından çıkarılır (yalnız göreli gerilme önemli)
            Sm = np.array([G[jn] @ ibm[k] for k, jn in enumerate(joints)])
            for P, J, W, E, L0 in prims:
                M = np.einsum("vk,vkij->vij", W, Sm[J])
                Q = np.einsum("vij,vj->vi", M[:, :3, :3], P) + M[:, :3, 3]
                L = np.linalg.norm(Q[E[:, 0]] - Q[E[:, 1]], axis=1)
                # ölçek bağımsız: genel ölçek oranına böl
                sc = np.median(L / L0)
                r = L / L0 / max(sc, 1e-6)
                bad = int((r > 3.0).sum()); p = float(np.percentile(r, 99.9))
                if bad > worst[1] or (bad == worst[1] and p > worst[0]):
                    worst = (p, bad, an.get("name", "?"), float(t))
                    # bozuk kenar köşelerinin baskın kemikleri (nerede yırtılıyor)
                    vb = np.unique(E[r > 3.0].ravel())
                    cnt = {}
                    for v in vb:
                        k = int(np.argmax(W[v])); nm = j["nodes"][joints[J[v][k]]].get("name", "?")
                        cnt[nm] = cnt.get(nm, 0) + 1
                    where[0] = " ".join("%s:%d" % x for x in sorted(cnt.items(), key=lambda x: -x[1])[:5])
    return worst

def main():
    ap = argparse.ArgumentParser(); ap.add_argument("glb", nargs="+"); ap.add_argument("--n", type=int, default=8)
    a = ap.parse_args()
    for f in a.glb:
        p, bad, nm, t = check(f, a.n)
        print("%-14s kötü=%5d  p99.9=%5.2f  %s @%.2f  %s" % (os.path.basename(f), bad, p, nm, t, where[0]), flush=True)

if __name__ == "__main__":
    main()
