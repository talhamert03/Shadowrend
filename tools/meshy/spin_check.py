#!/usr/bin/env python3
"""Kemik savrulma ölçer — kliplerde kol/baş kemiklerinin kalçaya göre açısal hızını ölçer
(60 kare/sn). Normal kol salınımı ~400-600°/sn; 1200°/sn üstü ani dönme/takla demektir.
  spin_check.py <a.glb> [--clip Run_02] [--bones LeftArm,...]"""
import argparse, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from hero_anim import rd
from cape_fix import acc_arr
from stretch_check import trs, sample

def qang(a, b):
    d = abs(float(np.dot(a, b)))
    return np.degrees(2 * np.arccos(min(1.0, d)))

def m2q(m):
    from scipy.spatial.transform import Rotation as R
    return R.from_matrix(m).as_quat()

def run(f, clips, bones, fps):
    j, b = rd(f)
    nodes = j["nodes"]
    par = {}
    for i, nd in enumerate(nodes):
        for c in nd.get("children", []): par[c] = i
    name = {nd.get("name", ""): i for i, nd in enumerate(nodes)}
    res = []
    for an in j.get("animations", []):
        if clips and an.get("name") not in clips: continue
        ch = []; T = 0.0
        for c in an["channels"]:
            s = an["samplers"][c["sampler"]]
            tt = np.array(acc_arr(j, b, s["input"])[0]).ravel(); vv = np.array(acc_arr(j, b, s["output"])[0])
            T = max(T, tt[-1]); ch.append((c["target"]["node"], c["target"]["path"], tt, vv))
        prev = {}; worst = {}
        for t in np.arange(0, T + 1e-6, 1.0 / fps):
            loc = {i: [nd.get("translation", [0, 0, 0]), nd.get("rotation", [0, 0, 0, 1]), nd.get("scale", [1, 1, 1])] for i, nd in enumerate(nodes)}
            for ni, path, tt, vv in ch:
                loc[ni][{"translation": 0, "rotation": 1, "scale": 2}[path]] = sample(tt, vv, t, path)
            G = {}
            def g(i):
                if i in G: return G[i]
                m = trs(*loc[i]); G[i] = g(par[i]) @ m if i in par else m; return G[i]
            H = g(name["Hips"])[:3, :3]
            H = H / np.linalg.norm(H, axis=0)
            for bn in bones:
                if bn not in name: continue
                M = g(name[bn])[:3, :3]; M = M / np.linalg.norm(M, axis=0)
                q = m2q(H.T @ M)
                if bn in prev:
                    v = qang(prev[bn], q) * fps
                    if v > worst.get(bn, (0, 0))[0]: worst[bn] = (v, t)
                prev[bn] = q
        res.append((an.get("name"), worst))
    return res

def main():
    ap = argparse.ArgumentParser(); ap.add_argument("glb", nargs="+"); ap.add_argument("--clip", default="")
    ap.add_argument("--bones", default="Spine02,Head,LeftArm,LeftForeArm,LeftHand,RightArm,RightForeArm,RightHand")
    ap.add_argument("--fps", type=float, default=60)
    a = ap.parse_args()
    clips = [c for c in a.clip.split(",") if c]
    for f in a.glb:
        for nm, w in run(f, clips, a.bones.split(","), a.fps):
            s = " ".join("%s=%.0f@%.2f" % (k, v[0], v[1]) for k, v in w.items() if v[0] > 700)
            mx = max([v[0] for v in w.values()] or [0])
            print("%-12s %-26s max=%5.0f  %s" % (os.path.basename(f)[:-4], nm, mx, s), flush=True)

if __name__ == "__main__":
    main()
