#!/usr/bin/env python3
"""Yanlış zincire bağlı ek kemiklerin etkisini başka bir kemiğe aktarır (ör. yüz → Head).
  remap_bones.py <glb> Bone_019,Bone_018=Head [Bone_x=Spine02 ...] [--dry]"""
import sys, os
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from hero_anim import rd, wr
from cape_fix import acc_arr, put

f = sys.argv[1]; dry = "--dry" in sys.argv
j, b = rd(f); joints = j["skins"][0]["joints"]; names = [j["nodes"][n].get("name", "") for n in joints]
mp = {}
for a in [x for x in sys.argv[2:] if "=" in x]:
    src, dst = a.split("=")
    for s in src.split(","): mp[names.index(s)] = names.index(dst)
n = 0
for me in j["meshes"]:
    for p in me["primitives"]:
        at = p["attributes"]
        if "JOINTS_0" not in at: continue
        Jl, jm = acc_arr(j, b, at["JOINTS_0"]); Wl, wm = acc_arr(j, b, at["WEIGHTS_0"])
        for v, (jj, ww) in enumerate(zip(Jl, Wl)):
            if not any(x in mp and w > 0 for x, w in zip(jj, ww)): continue
            acc = {}
            for x, w in zip(jj, ww): x = mp.get(x, x); acc[x] = acc.get(x, 0) + w
            it = sorted(acc.items(), key=lambda t: -t[1])[:4]
            while len(it) < 4: it.append((0, 0.0))
            s = sum(w for _, w in it) or 1
            if not dry:
                put(b, jm, v, [int(x) for x, _ in it]); put(b, wm, v, [w / s for _, w in it])
            n += 1
print(os.path.basename(f), "değişen köşe", n)
if not dry: wr(f, j, b)
