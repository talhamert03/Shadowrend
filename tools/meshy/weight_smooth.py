#!/usr/bin/env python3
"""Deri ağırlığı yumuşatıcı — Meshy otomatik ağırlıkları kumaşta (pelerin/cübbe) kemikler arası
sert geçişler bırakır; kol/bacak oynayınca kumaş yırtılır, kanat gibi kalkar. Ağırlıklar örgü
komşuluğunda (UV dikişleri konumla birleştirilerek) Laplace ile yayılır. Kemiğe yakın (uzuv
içindeki) köşeler sabit tutulur; uzaklaştıkça yumuşatma artar.

  weight_smooth.py <oyun.glb> [--it 12] [--a 0.5] [--near 0.06] [--far 0.16] [--dry]"""
import argparse, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from hero_anim import rd, wr
from cape_fix import acc_arr, put, inv_t

def seg_dist(P, A, B):
    AB = B - A; L = max(float(AB @ AB), 1e-9)
    t = np.clip(((P - A) @ AB) / L, 0, 1)
    return np.linalg.norm(P - (A + t[:, None] * AB), axis=1)

def main():
    ap = argparse.ArgumentParser(); ap.add_argument("glb")
    ap.add_argument("--it", type=int, default=12); ap.add_argument("--a", type=float, default=0.5)
    ap.add_argument("--near", type=float, default=0.06); ap.add_argument("--far", type=float, default=0.16)
    ap.add_argument("--dry", action="store_true")
    a = ap.parse_args()
    j, b = rd(a.glb)
    sk = j["skins"][0]; joints = sk["joints"]; nJ = len(joints)
    names = [j["nodes"][n].get("name", "") for n in joints]
    jp = np.array([inv_t(m) for m in acc_arr(j, b, sk["inverseBindMatrices"])[0]])
    # iskelet parçaları (ebeveyn→çocuk eklem)
    jset = set(joints); idx = {n: k for k, n in enumerate(joints)}
    segs = []
    for k, n in enumerate(joints):
        for c in j["nodes"][n].get("children", []):
            if c in jset: segs.append((k, idx[c]))
    for me in j["meshes"]:
        for p in me["primitives"]:
            at = p["attributes"]
            if "JOINTS_0" not in at: continue
            P = np.array(acc_arr(j, b, at["POSITION"])[0]); J, jm = acc_arr(j, b, at["JOINTS_0"]); W, wm = acc_arr(j, b, at["WEIGHTS_0"])
            J = np.array(J, int); W = np.array(W, float)
            I = np.array(acc_arr(j, b, p["indices"])[0], int).reshape(-1, 3)
            V = len(P)
            D = np.zeros((V, nJ))
            for k in range(4): np.add.at(D, (np.arange(V), J[:, k]), W[:, k])
            # konum birleştirme (dikiş köşeleri tek düğüm)
            key = np.round(P / 1e-5).astype(np.int64)
            _, gid = np.unique(key, axis=0, return_inverse=True); gid = gid.ravel(); G = gid.max() + 1
            E = np.concatenate([I[:, [0, 1]], I[:, [1, 2]], I[:, [2, 0]]])
            E = gid[E]; E = E[E[:, 0] != E[:, 1]]
            E = np.unique(np.sort(E, axis=1), axis=0)
            deg = np.bincount(E.ravel(), minlength=G).astype(float)
            cnt = np.bincount(gid, minlength=G).astype(float)
            Dg = np.zeros((G, nJ)); np.add.at(Dg, gid, D); Dg /= cnt[:, None]
            Pg = np.zeros((G, 3)); np.add.at(Pg, gid, P); Pg /= cnt[:, None]
            # iskelete uzaklık → yumuşatma payı (uzuv içi sabit, kumaş serbest)
            dmin = np.full(G, 9.0)
            for s0, s1 in segs: dmin = np.minimum(dmin, seg_dist(Pg, jp[s0], jp[s1]))
            m = np.clip((dmin - a.near) / max(1e-6, a.far - a.near), 0, 1); m = m * m * (3 - 2 * m)
            m = m * a.a
            for _ in range(a.it):
                S = np.zeros_like(Dg)
                np.add.at(S, E[:, 0], Dg[E[:, 1]]); np.add.at(S, E[:, 1], Dg[E[:, 0]])
                avg = S / np.maximum(deg, 1)[:, None]
                Dg = Dg * (1 - m[:, None]) + avg * m[:, None]
            D2 = Dg[gid]
            top = np.argsort(-D2, axis=1)[:, :4]
            tw = np.take_along_axis(D2, top, 1); tw = np.where(tw < 0.01, 0, tw)
            tw /= np.maximum(tw.sum(1, keepdims=True), 1e-9)
            ch = int((np.abs(D2 - D).sum(1) > 0.05).sum())
            print("%s: %d köşe, %d değişti (kumaş payı ort. %.2f)" % (os.path.basename(a.glb), V, ch, float(m.mean())))
            if not a.dry:
                for v in range(V):
                    put(b, jm, v, [int(x) for x in top[v]]); put(b, wm, v, [float(x) for x in tw[v]])
    if not a.dry: wr(a.glb, j, b)

if __name__ == "__main__":
    main()
