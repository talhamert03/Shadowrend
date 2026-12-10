#!/usr/bin/env python3
"""Modele gömülü, yanlış kemiğe bağlı silah/aksesuar parçalarını siler (üçgenleri dejenere eder).

Meshy bazı modellerde eldeki silahı gövdeyle tek ağ olarak üretip yanlış zincire (ör. başa) bağlıyor:
oyunda parça elden başa/dize gerilip "üçüncü bacak" gibi görünür. Oyun silahı elde ayrı model olarak
çizdiği için bu parçalar güvenle silinebilir.

  cut_parts.py <glb> --bones Bone_021,... [--thr 0.5] [--line x,y,z:x,y,z:r] [--dry]
  --bones: bu kemikler ve alt ağaçları; köşe ağırlığı toplamı > thr olan üçgen silinir
  --line : ek olarak bir doğru parçasına r'den yakın köşelerden oluşan üçgenler de silinir"""
import argparse, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from hero_anim import rd, wr
from cape_fix import acc_arr, put


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("glb"); ap.add_argument("--bones", default="")
    ap.add_argument("--thr", type=float, default=0.5); ap.add_argument("--line", action="append", default=[])
    ap.add_argument("--dry", action="store_true")
    a = ap.parse_args()
    j, b = rd(a.glb)
    sk = j["skins"][0]; joints = sk["joints"]
    names = [j["nodes"][n].get("name", "") for n in joints]
    node2k = {n: k for k, n in enumerate(joints)}
    sel = set()
    q = [joints[names.index(x)] for x in a.bones.split(",") if x]
    while q:
        n = q.pop(); sel.add(node2k[n])
        q += [c for c in j["nodes"][n].get("children", []) if c in node2k]
    tot = 0
    for me in j["meshes"]:
        for p in me["primitives"]:
            at = p["attributes"]
            if "JOINTS_0" not in at: continue
            P = np.array(acc_arr(j, b, at["POSITION"])[0])
            J = np.array(acc_arr(j, b, at["JOINTS_0"])[0], int); W = np.array(acc_arr(j, b, at["WEIGHTS_0"])[0])
            Il, im = acc_arr(j, b, p["indices"]); I = np.array(Il, int).reshape(-1, 3)
            w = np.zeros(len(P))
            for k in sel: w += ((J == k) * W).sum(1)
            vm = w > a.thr
            for ln in a.line:
                A, B, r = ln.split(":"); A = np.array(A.split(","), float); B = np.array(B.split(","), float)
                AB = B - A; t = np.clip(((P - A) @ AB) / (AB @ AB), 0, 1)
                vm |= np.linalg.norm(P - (A + t[:, None] * AB), axis=1) < float(r)
            tm = vm[I].all(1)
            tot += int(tm.sum())
            print("%s: %d/%d üçgen siliniyor (%d köşe)" % (os.path.basename(a.glb), tm.sum(), len(I), vm.sum()))
            if a.dry: continue
            for t in np.where(tm)[0]:
                v0 = int(I[t, 0])
                for c in range(3): put(b, im, t * 3 + c, [v0])
    if not a.dry and tot: wr(a.glb, j, b)


if __name__ == "__main__":
    main()
