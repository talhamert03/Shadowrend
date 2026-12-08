#!/usr/bin/env python3
"""Oyun GLB'sine aynı rig görevinden gelen yeni klip(ler)i ekler (düğüm adıyla eşler).
  splice_clip.py <oyun.glb> <anim.glb> [--drop Idle_5] [--out yeni.glb]
Meshy aynı rig_task_id'den üretilen anim.glb'lerde iskelet düğüm adları aynıdır; kanallar ada göre
oyun GLB'sindeki düğümlere bağlanır. --drop ile eski klip çıkarılır (kullanılmayan veriyi compact atar)."""
import argparse, os, struct, sys
sys.path.insert(0, os.path.dirname(__file__))
from hero_anim import rd, wr, compact

def main():
    p = argparse.ArgumentParser()
    p.add_argument("game"); p.add_argument("anim")
    p.add_argument("--drop", action="append", default=[])
    p.add_argument("--out")
    a = p.parse_args()
    R, rb = rd(a.game); A, ab = rd(a.anim)
    rn = {n.get("name"): i for i, n in enumerate(R["nodes"])}

    def copy_acc(ai):
        acc = dict(A["accessors"][ai]); bv = A["bufferViews"][acc["bufferView"]]
        o = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
        comp = {5126: 4, 5121: 1, 5123: 2, 5125: 4}[acc["componentType"]]
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[acc["type"]]
        stride = bv.get("byteStride", comp * n)
        data = bytearray()
        for i in range(acc["count"]): data += ab[o + i * stride:o + i * stride + comp * n]
        while len(rb) % 8: rb.append(0)
        R["bufferViews"].append({"buffer": 0, "byteOffset": len(rb), "byteLength": len(data)})
        rb.extend(data)
        acc["bufferView"] = len(R["bufferViews"]) - 1; acc.pop("byteOffset", None)
        R["accessors"].append(acc)
        return len(R["accessors"]) - 1

    # kök (Armature) dönüşü farklıysa (eski anim.glb Z-yukarı, yeni Y-yukarı) kökün çocuklarının
    # (Hips) konum/dönüş kanalları oyun GLB'sinin kök uzayına çevrilir: q' = inv(Rg)·Ra·q, t' = inv(Rg)·Ra·t
    def qmul(a, b):
        ax, ay, az, aw = a; bx, by, bz, bw = b
        return (aw*bx + ax*bw + ay*bz - az*by, aw*by - ax*bz + ay*bw + az*bx, aw*bz + ax*by - ay*bx + az*bw, aw*bw - ax*bx - ay*by - az*bz)
    def qinv(q): return (-q[0], -q[1], -q[2], q[3])
    def qrot(q, v):
        r = qmul(qmul(q, (v[0], v[1], v[2], 0.0)), qinv(q)); return r[:3]
    def par_of(J):
        return {c: i for i, n in enumerate(J["nodes"]) for c in n.get("children", [])}
    pa, pr = par_of(A), par_of(R)
    fix = {}
    for i, n in enumerate(A["nodes"]):
        nm = n.get("name")
        if nm not in rn or i not in pa or rn[nm] not in pr: continue
        ap_, gp_ = A["nodes"][pa[i]], R["nodes"][pr[rn[nm]]]
        if pa[i] in pa or pr[rn[nm]] in pr: continue  # yalnızca kök düğümün (adı farklı olabilir) doğrudan çocukları
        ra = tuple(ap_.get("rotation", [0, 0, 0, 1])); rg = tuple(gp_.get("rotation", [0, 0, 0, 1]))
        if max(abs(x - y) for x, y in zip(ra, rg)) > 1e-4: fix[nm] = qmul(qinv(rg), ra)
    if fix: print("kök dönüşü düzeltmesi:", list(fix))
    anims = [x for x in R.get("animations", []) if x.get("name") not in a.drop]
    have = {x.get("name") for x in anims}
    miss = 0
    for an in A.get("animations", []):
        if an.get("name") in have: continue
        smap = {}; ns = []; nc = []
        for c in an["channels"]:
            nm = A["nodes"][c["target"]["node"]].get("name")
            if nm not in rn: miss += 1; continue
            si = c["sampler"]
            if nm in fix and c["target"]["path"] in ("rotation", "translation"):
                s0 = an["samplers"][si]
                oi = copy_acc(s0["output"]); acc = R["accessors"][oi]; bv = R["bufferViews"][acc["bufferView"]]
                o = bv["byteOffset"]; k = 4 if c["target"]["path"] == "rotation" else 3
                for j in range(acc["count"]):
                    v = struct.unpack_from("<%df" % k, rb, o + j * 4 * k)
                    w = qmul(fix[nm], v) if k == 4 else qrot(fix[nm], v)
                    struct.pack_into("<%df" % k, rb, o + j * 4 * k, *w)
                acc.pop("min", None); acc.pop("max", None)
                ns.append({"input": copy_acc(s0["input"]), "output": oi, "interpolation": s0.get("interpolation", "LINEAR")})
                nc.append({"sampler": len(ns) - 1, "target": {"node": rn[nm], "path": c["target"]["path"]}})
                continue
            if si not in smap:
                s0 = an["samplers"][si]
                smap[si] = len(ns)
                ns.append({"input": copy_acc(s0["input"]), "output": copy_acc(s0["output"]),
                           "interpolation": s0.get("interpolation", "LINEAR")})
            nc.append({"sampler": smap[si], "target": {"node": rn[nm], "path": c["target"]["path"]}})
        anims.append({"name": an.get("name"), "channels": nc, "samplers": ns})
    R["animations"] = anims
    R, rb = compact(R, rb)
    out = a.out or a.game
    wr(out, R, rb)
    print("splice", os.path.basename(out), len(rb) // 1024, "KB", [x["name"] for x in anims], "eşlenmeyen kanal:", miss)

if __name__ == "__main__":
    main()
