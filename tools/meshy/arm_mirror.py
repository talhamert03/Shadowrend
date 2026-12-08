#!/usr/bin/env python3
"""Kol deri ağırlığı aynalayıcı — Meshy bazen bir kolu eksik ağırlıklandırır (kol köşeleri gövdeye
bağlı kalır; el oynayınca deri yelpaze gibi gerilir). Sağlam taraftaki köşe ağırlıkları X'te
aynalanıp bozuk tarafa kopyalanır; kemikler aynalanmış konuma en yakın eklemle eşlenir.

  arm_mirror.py <oyun.glb> --fix Right [--tol 0.03] [--xmin 0.12] [--dry]
Ölçüler rig biriminde (model 1,8 boyunda)."""
import argparse, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from hero_anim import rd, wr
from cape_fix import acc_arr, put, inv_t

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("glb"); ap.add_argument("--fix", default="Right", choices=["Left", "Right"])
    ap.add_argument("--tol", type=float, default=0.03); ap.add_argument("--xmin", type=float, default=0.12)
    ap.add_argument("--dry", action="store_true")
    a = ap.parse_args()
    j, b = rd(a.glb)
    sk = j["skins"][0]; joints = sk["joints"]
    names = [j["nodes"][n].get("name", "") for n in joints]
    ibm, _ = acc_arr(j, b, sk["inverseBindMatrices"])
    jp = [inv_t(m) for m in ibm]
    good = "Left" if a.fix == "Right" else "Right"
    # bozuk taraf eksi mi artı mı X'te?
    sgn = 1.0 if jp[names.index(a.fix + "Arm")][0] > 0 else -1.0
    # eklem aynası: aynalanmış konuma en yakın eklem (parmak kemikleri adsız olsa da eşleşir)
    def near(p):
        return min(range(len(jp)), key=lambda k: sum((jp[k][i] - p[i]) ** 2 for i in range(3)))
    jm = [near([-q[0], q[1], q[2]]) for q in jp]
    def desc(root):
        out = set(); st = [root]
        while st:
            n = st.pop(); out.add(n); st.extend(j["nodes"][n].get("children", []))
        return out
    gidx = {k for k, n in enumerate(joints) if n in desc(joints[names.index(good + "Arm")])}
    bidx = {k for k, n in enumerate(joints) if n in desc(joints[names.index(a.fix + "Arm")])}
    tot = 0
    for me in j["meshes"]:
        for p in me["primitives"]:
            at = p["attributes"]
            if "JOINTS_0" not in at: continue
            P, _ = acc_arr(j, b, at["POSITION"]); J, jmeta = acc_arr(j, b, at["JOINTS_0"]); W, wmeta = acc_arr(j, b, at["WEIGHTS_0"])
            # sağlam taraf köşeleri için ızgara
            cell = a.tol; grid = {}
            for v, q in enumerate(P):
                if q[0] * -sgn > a.xmin * 0.8:
                    grid.setdefault((int(q[0] // cell), int(q[1] // cell), int(q[2] // cell)), []).append(v)
            fixed = {}; miss = []
            for v, q in enumerate(P):
                if q[0] * sgn <= a.xmin: continue
                m = [-q[0], q[1], q[2]]
                ci = (int(m[0] // cell), int(m[1] // cell), int(m[2] // cell))
                best = None; bd = a.tol
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        for dz in (-1, 0, 1):
                            for u in grid.get((ci[0] + dx, ci[1] + dy, ci[2] + dz), ()):
                                d = sum((P[u][i] - m[i]) ** 2 for i in range(3)) ** 0.5
                                if d < bd: bd = d; best = u
                if best is None:
                    miss.append(v); continue
                ga = sum(W[best][k] for k in range(4) if J[best][k] in gidx)
                ba = sum(W[v][k] for k in range(4) if J[v][k] in bidx)
                if ga < 0.02 and ba < 0.02: continue
                w = {}
                for k in range(4):
                    if W[best][k] > 0: w[jm[J[best][k]]] = w.get(jm[J[best][k]], 0.0) + W[best][k]
                top = sorted(w.items(), key=lambda x: -x[1])[:4]
                s = sum(x for _, x in top) or 1.0
                top = [(jj, x / s) for jj, x in top] + [(0, 0.0)] * (4 - len(top))
                tot += 1; fixed[v] = top
                if not a.dry:
                    put(b, jmeta, v, [jj for jj, _ in top]); put(b, wmeta, v, [x for _, x in top])
            # aynada eşi olmayan kol köşeleri: en yakın düzeltilmiş köşenin ağırlığı
            fl = list(fixed)
            for v in miss:
                if not fl: break
                u = min(fl, key=lambda u: sum((P[u][i] - P[v][i]) ** 2 for i in range(3)))
                if sum((P[u][i] - P[v][i]) ** 2 for i in range(3)) ** 0.5 > 0.08: continue
                top = fixed[u]; tot += 1
                if not a.dry:
                    put(b, jmeta, v, [jj for jj, _ in top]); put(b, wmeta, v, [x for _, x in top])
    print("%s: %d köşe %s koldan aynalandı" % (os.path.basename(a.glb), tot, good))
    if not a.dry: wr(a.glb, j, b)

if __name__ == "__main__":
    main()
