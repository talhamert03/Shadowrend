#!/usr/bin/env python3
"""Deri onarımı — Meshy otomatik iskeletinin iki hatasını ölçerek düzeltir:

 1) Yanlış zincire bağlı ek kemik (Bone_0xx): ör. eldeki bıçak/bumerang başa bağlı bir zincirin
    ucuna bağlanmış → el oynayınca parça başta kalır, elden başa şerit gibi gerilir. Ek kemiğe
    bağlı köşelerin çoğu oyunda kullanılan kliplerde 2×'ten fazla geriliyorsa, ağırlık en yakın
    standart kemik parçasına (bind uzayında kemik çizgisine uzaklık) aktarılır.
 2) Sert ağırlık geçişleri: kalan gerilen bölgeler (kenar oranı > --thr) iki halka genişletilip
    ağırlıkları komşulardan Laplace ile yeniden hesaplanır (weight inpainting); sağlam köşeler
    sabit kalır. Kaynak köşeler (UV dikişi) konumla birleştirilir → dikişte yırtılma olmaz.

Ölçüm: oyunda kullanılan klipler (models_meta anims: idle, run, attacks) her biri --n karede,
doğrusal deri (LBS) ile; kenar oranı max(L/L0, L0/L), genel ölçeğe göre normalize.

  skin_repair.py <kahraman_id …> [--thr 1.8] [--n 10] [--dry]"""
import argparse, json, os, sys
import numpy as np
import scipy.sparse as sp
import scipy.sparse.linalg as spla
import scipy.sparse.csgraph as csgraph
sys.path.insert(0, os.path.dirname(__file__))
from hero_anim import rd, wr
from cape_fix import acc_arr, put
from stretch_check import trs, node_local, sample

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
META = os.path.join(ROOT, "godot/assets/models/models_meta.json")


def load(j, b):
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
    return joints, ibm, par, order


def poses(j, b, joints, ibm, par, order, clips, n):
    """her klip için n karede deri matrisleri (nJ,4,4)"""
    out = []
    for an in j.get("animations", []):
        if clips and an.get("name") not in clips: continue
        ch = []; T = 0.0
        for c in an["channels"]:
            s = an["samplers"][c["sampler"]]
            tt = np.array(acc_arr(j, b, s["input"])[0]).ravel(); vv = np.array(acc_arr(j, b, s["output"])[0])
            T = max(T, tt[-1]); ch.append((c["target"]["node"], c["target"]["path"], tt, vv))
        for t in np.linspace(0, T, n):
            loc = {i: [nd.get("translation", [0, 0, 0]), nd.get("rotation", [0, 0, 0, 1]), nd.get("scale", [1, 1, 1])]
                   for i, nd in enumerate(j["nodes"])}
            for ni, path, tt, vv in ch:
                loc[ni][{"translation": 0, "rotation": 1, "scale": 2}[path]] = sample(tt, vv, t, path)
            G = {}
            for i in order:
                m = trs(*loc[i]) if "matrix" not in j["nodes"][i] else node_local(j["nodes"][i])
                G[i] = G[par[i]] @ m if i in par else m
            out.append(np.array([G[jn] @ ibm[k] for k, jn in enumerate(joints)]))
    return out


def edge_ratio(P, J, W, E, L0, Sms):
    worst = np.ones(len(E))
    for Sm in Sms:
        M = np.einsum("vk,vkij->vij", W, Sm[J])
        Q = np.einsum("vij,vj->vi", M[:, :3, :3], P) + M[:, :3, 3]
        L = np.linalg.norm(Q[E[:, 0]] - Q[E[:, 1]], axis=1)
        r = L / L0
        r = r / max(np.median(r), 1e-6)
        r = np.maximum(r, 1.0 / np.maximum(r, 1e-6))
        worst = np.maximum(worst, r)
    return worst


def seg_dist(P, A, B):
    AB = B - A; L = max(float(AB @ AB), 1e-12)
    t = np.clip(((P - A) @ AB) / L, 0, 1)
    return np.linalg.norm(P - (A + t[:, None] * AB), axis=1)


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / max(e1 - e0, 1e-9), 0, 1); return t * t * (3 - 2 * t)


def soft_pass(Wd, Pu, jpos, names, idx, joints, j, chain, target, r0, r1, amt):
    """render3d._soft_pass ile aynı: zincir kemiklerine bağlı ama kemik çizgisinden r0..r1 uzak
    köşelerin zincir ağırlığı hedef kemiğe (kalça/göğüs) kayar — etek/pelerin bacağa/kola takılmaz"""
    tk = names.index(target)
    chs = [[names.index(sd + nm) for nm in chain if sd + nm in names] for sd in ["Left", "Right"]]
    segs = []; chain_k = set()
    node2k = {jn: k for k, jn in enumerate(joints)}
    for ch in chs:
        chain_k |= set(ch)
        for a_, b_ in zip(ch, ch[1:]): segs.append((jpos[a_], jpos[b_]))
        if len(ch) >= 2: segs.append((jpos[ch[-1]], jpos[ch[-1]] + (jpos[ch[-1]] - jpos[ch[-2]]) * 0.7))
        # zincirin altındaki ek kemikler (eldeki bıçak, parmaklar): çizgileri de "uzuv" sayılır
        q = [ch[-1]] if ch else []
        while q:
            k = q.pop()
            for c in j["nodes"][joints[k]].get("children", []):
                if c in node2k:
                    segs.append((jpos[k], jpos[node2k[c]])); q.append(node2k[c])
    if not segs: return Wd
    ck = np.array(sorted(chain_k))
    legw = Wd[:, ck].sum(1)
    D = np.min(np.stack([seg_dist(Pu, A, B) for A, B in segs], 1), 1)
    sf = smoothstep(r0, r1, D) * amt * (legw > 0.01)
    W = Wd.copy()
    W[:, ck] *= (1 - sf)[:, None]
    W[:, tk] += legw * sf
    return W


def stats(r):
    return "2×:%d 3×:%d p99.9:%.2f max:%.1f" % ((r > 2).sum(), (r > 3).sum(), np.percentile(r, 99.9), r.max())


def repair(hid, a):
    meta = json.load(open(META))["heroes"][hid]
    f = os.path.join(ROOT, "godot/assets/models", meta["file"])
    j, b = rd(f)
    joints, ibm, par, order = load(j, b)
    names = [j["nodes"][n].get("name", "") for n in joints]
    an = meta.get("anims", {})
    clips = {an.get("idle"), an.get("run")} | {x["clip"] for x in an.get("attacks", [])}
    Sms = poses(j, b, joints, ibm, par, order, clips, a.n)
    # standart iskelet parçaları (bind uzayında): ebeveyn eklemi → çocuk eklemi
    jpos = np.array([np.linalg.inv(m)[:3, 3] for m in ibm])
    idx = {n: k for k, n in enumerate(joints)}
    std = [k for k, nm in enumerate(names) if not nm.startswith("Bone")]
    segs = []
    for k in std:
        ch = [idx[c] for c in j["nodes"][joints[k]].get("children", []) if c in idx and not names[idx[c]].startswith("Bone")]
        for c in ch: segs.append((k, jpos[k], jpos[c]))
        if not ch: segs.append((k, jpos[k], jpos[k]))
    report = []
    for me in j["meshes"]:
        for p in me["primitives"]:
            at = p["attributes"]
            if "JOINTS_0" not in at: continue
            P = np.array(acc_arr(j, b, at["POSITION"])[0])
            Jl, jm = acc_arr(j, b, at["JOINTS_0"]); Wl, wm = acc_arr(j, b, at["WEIGHTS_0"])
            J = np.array(Jl, dtype=int); W = np.array(Wl, dtype=float)
            I = np.array(acc_arr(j, b, p["indices"])[0], dtype=int).reshape(-1, 3)
            nV = len(P); nJ = len(joints)
            # kaynak: konuma göre birleştir
            key = np.round(P * 4000).astype(np.int64)
            _, wid, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
            inv = inv.ravel(); nU = len(wid)
            Iu = inv[I]
            E = np.unique(np.sort(np.concatenate([Iu[:, [0, 1]], Iu[:, [1, 2]], Iu[:, [0, 2]]]), axis=1), axis=0)
            E = E[E[:, 0] != E[:, 1]]
            Pu = P[wid]
            L0 = np.linalg.norm(Pu[E[:, 0]] - Pu[E[:, 1]], axis=1); keep = L0 > 1e-5; E = E[keep]; L0 = L0[keep]
            # yoğun ağırlık matrisi (birleşik köşe başına)
            Wd = np.zeros((nU, nJ)); cnt = np.bincount(inv, minlength=nU).astype(float)
            for k in range(J.shape[1]):
                np.add.at(Wd, (inv, J[:, k]), W[:, k])
            Wd /= cnt[:, None]

            def ratio(Wd_):
                top = np.argsort(-Wd_, axis=1)[:, :4]
                tw = np.take_along_axis(Wd_, top, axis=1); tw /= np.maximum(tw.sum(1, keepdims=True), 1e-9)
                return edge_ratio(Pu, top, tw, E, L0, Sms)

            def vbad(r):
                vb = np.ones(nU)
                np.maximum.at(vb, E[:, 0], r); np.maximum.at(vb, E[:, 1], r)
                return vb

            r00 = ratio(Wd); raw = stats(r00)
            sk_cfg = meta.get("skirt")
            if isinstance(sk_cfg, dict):
                Wd = soft_pass(Wd, Pu, jpos, names, idx, joints, j, ["UpLeg", "Leg", "Foot", "ToeBase"], "Hips",
                               sk_cfg.get("r0", 0.09), sk_cfg.get("r1", 0.22), sk_cfg.get("amt", 0.85))
                ac = sk_cfg.get("arm", {"r0": 0.075, "r1": 0.17, "amt": 0.9})
                if isinstance(ac, dict) and ac.get("amt", 0) > 0:
                    tgt = next((x for x in ["Spine02", "Spine01", "Spine"] if x in names), None)
                    if tgt: Wd = soft_pass(Wd, Pu, jpos, names, idx, joints, j, ["Shoulder", "Arm", "ForeArm", "Hand"], tgt,
                                           ac.get("r0", 0.075), ac.get("r1", 0.17), ac.get("amt", 0.9))
            r0 = ratio(Wd); before = stats(r0)
            # Laplace (kenar boyu tersiyle ağırlıklı) — harmonik ağırlık boyama
            wl = 1.0 / np.maximum(L0, 1e-5)
            rows = np.concatenate([E[:, 0], E[:, 1]]); cols = np.concatenate([E[:, 1], E[:, 0]]); vals = np.concatenate([wl, wl])
            A = sp.csr_matrix((vals, (rows, cols)), shape=(nU, nU))
            Dg = np.asarray(A.sum(1)).ravel()
            Lap = sp.diags(Dg) - A

            def inpaint(Wd_, U):
                U = np.where(U)[0]
                if len(U) == 0: return Wd_
                Bm = np.ones(nU, bool); Bm[U] = False
                LUU = Lap[U][:, U].tocsc(); LUB = Lap[U][:, np.where(Bm)[0]]
                rhs = -(LUB @ Wd_[Bm])
                # sınıra hiç değmeyen kopuk bileşen (ada): ağırlığı korunur
                ncomp, lab = csgraph.connected_components(LUU != 0, directed=False)
                touch = np.zeros(ncomp, bool)
                np.logical_or.at(touch, lab, np.asarray(abs(LUB).sum(1)).ravel() > 0)
                lone = ~touch[lab]
                LUU = (LUU + sp.diags(np.where(lone, 1.0, 0.0))).tocsc()
                rhs = np.asarray(rhs); rhs[lone] = Wd_[U[lone]]
                if lone.any():
                    LUU = LUU.tolil(); 
                    for i in np.where(lone)[0]: LUU[i, :] = 0; LUU[i, i] = 1.0
                    LUU = LUU.tocsc()
                X = spla.splu(LUU).solve(np.asarray(rhs))
                X = np.clip(X, 0, None); X /= np.maximum(X.sum(1, keepdims=True), 1e-9)
                out = Wd_.copy(); out[U] = X
                return out

            # 1) yanlış bağlı ek kemik zinciri: köşeler kökün alt ağacına/ebeveynine değil, başka bir
            #    uzva en yakınsa (ör. sağ eldeki bıçak → baş zinciri) bölge çevreden harmonik boyanır
            node2k = {jn: k for k, jn in enumerate(joints)}
            def root_std(k):
                n = joints[k]
                while n in par and names[node2k.get(n, k)].startswith("Bone"):
                    n = par[n]
                return node2k.get(n, -1)
            def subtree(k):
                st = {k}; q = [joints[k]]
                while q:
                    n = q.pop()
                    for c in j["nodes"][n].get("children", []):
                        if c in node2k: st.add(node2k[c]); q.append(c)
                return st
            moved = []; U = np.zeros(nU, bool)
            segk = np.array([sg[0] for sg in segs])
            for k, nm in enumerate(names):
                if not nm.startswith("Bone"): continue
                vs = np.where(Wd[:, k] > 0.02)[0]
                if len(vs) < 3: continue
                rk = root_std(k)
                if rk < 0: continue
                ok = subtree(rk) | ({node2k[par[joints[rk]]]} if joints[rk] in par and par[joints[rk]] in node2k else set())
                D = np.stack([seg_dist(Pu[vs], A_, B_) for _, A_, B_ in segs], 1)
                near = segk[np.argmin(D, 1)]
                dmin = D.min(1)
                okm = np.array([x in ok for x in near])
                # kendi zincirine uzaklık: kök uzvun parçaları içinden en yakın
                own = np.array([i for i, sg in enumerate(segs) if sg[0] in ok])
                down = D[:, own].min(1) if len(own) else np.full(len(vs), 9.0)
                foreign = (~okm) & (down > dmin + 0.06)
                # ek kemiğin kendi çizgisi (ebeveyn→kemik→çocuklar): köşe bu çizgiden en yakın standart
                # parçaya göre çok uzaksa (ör. sol bıçak ucu kemiği göğüs köşelerini çekiyor) etki yabancıdır
                eseg = []
                if joints[k] in par and par[joints[k]] in node2k: eseg.append((jpos[node2k[par[joints[k]]]], jpos[k]))
                for c in j["nodes"][joints[k]].get("children", []):
                    if c in node2k: eseg.append((jpos[k], jpos[node2k[c]]))
                if not eseg: eseg.append((jpos[k], jpos[k]))
                de = np.min(np.stack([seg_dist(Pu[vs], A_, B_) for A_, B_ in eseg], 1), 1)
                foreign |= de > dmin + 0.12
                if foreign.sum() < 3: continue
                U[vs[foreign]] = True
                moved.append("%s<%s>(%d/%d)" % (nm, names[rk], int(foreign.sum()), len(vs)))
            if U.any():
                # ilk tahmin: ek kemik ağırlığı silinir; harmonik çözüm sınırdan doldurur
                for k, nm in enumerate(names):
                    pass
                Wd = inpaint(Wd, U)
            r1 = ratio(Wd) if moved else r0
            mid = stats(r1)
            # 2) kalan gerilen bölgeler: iki halka genişletilip harmonik boyanır (sağlam köşeler sabit)
            painted = 0
            for rnd in range(a.rounds):
                vb = vbad(r1)
                bad = vb > a.thr
                for _ in range(2):
                    g = bad.copy(); g[rows[bad[cols]]] = True; bad = g
                if not bad.any(): break
                Wn = inpaint(Wd, bad)
                r2 = ratio(Wn)
                if (r2 > 2).sum() < (r1 > 2).sum() and r2.max() <= r1.max() * 1.05:
                    Wd = Wn; r1 = r2; painted += int(bad.sum())
                else:
                    break
            after = stats(r1)
            if a.why:
                o = np.argsort(-r1)[:a.why]
                for e in o:
                    x, y = E[e]
                    tb = lambda u: ",".join("%s:%.2f" % (names[q], Wd[u, q]) for q in np.argsort(-Wd[u])[:3] if Wd[u, q] > 0.02)
                    print("   r=%.1f  p=%s  [%s] <-> [%s]" % (r1[e], np.round((Pu[x] + Pu[y]) / 2, 2), tb(x), tb(y)))
            report.append("%s: ham %s | etek/pelerin sonrası %s | ek-kemik sonrası %s | sonra %s | yanlış bağlı %s | boyanan köşe %d"
                          % (hid, raw, before, mid, after, ",".join(moved) or "-", painted))
            if a.dry: continue
            # en güçlü 4 etki, normalize, geri yaz (tüm kaynak kopyalarına aynı)
            top = np.argsort(-Wd, axis=1)[:, :4]
            tw = np.take_along_axis(Wd, top, axis=1); tw /= np.maximum(tw.sum(1, keepdims=True), 1e-9)
            for v in range(nV):
                u = inv[v]
                put(b, jm, v, [int(x) for x in top[u]])
                put(b, wm, v, [float(x) for x in tw[u]])
    if not a.dry:
        wr(f, j, b)
    return report


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("heroes", nargs="+")
    ap.add_argument("--thr", type=float, default=1.8); ap.add_argument("--n", type=int, default=10)
    ap.add_argument("--it", type=int, default=40); ap.add_argument("--dry", action="store_true")
    ap.add_argument("--why", type=int, default=0); ap.add_argument("--rounds", type=int, default=8)
    a = ap.parse_args()
    for h in a.heroes:
        for line in repair(h, a): print(line, flush=True)


if __name__ == "__main__":
    main()
