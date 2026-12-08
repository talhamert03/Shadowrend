#!/usr/bin/env python3
"""Kahraman animasyon hattı (Meshy v2 rig + animasyon) — yalnız stdlib.

Anahtar betikte yok: istekler 'Authorization: Bearer x' ile gider, ağ vekili gerçek anahtarı ekler
(ya da MESHY_API_KEY ortam değişkeni). Çalışma klasörü: --work (her kahraman <work>/<id>/).

  static <glb> <id>               oyundaki iskeletli GLB → iskeletsiz, animasyonsuz duruş modeli
  rig <id> [--fingers]            static.glb → Meshy iskeleti (meshyrig) → rig.glb      (5 kredi)
  anim <id> <action_id>...        rig görevine kütüphane animasyonları → anim.glb       (3 kredi/klip)
  merge <id> <out.glb>            anim.glb (iskelet+klipler) + rig.glb dokusu → oyun GLB'si
"""
import argparse, base64, json, os, struct, sys, time, urllib.request, urllib.error

API = "https://api.meshy.ai/openapi"

def call(m, p, body=None):
    k = os.environ.get("MESHY_API_KEY", "x")
    r = urllib.request.Request(API + p, data=json.dumps(body).encode() if body is not None else None, method=m,
                               headers={"Authorization": "Bearer " + k, "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(r, timeout=300) as f: return f.status, json.loads(f.read() or b"{}")
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read() or b"{}")

def post(p, body, tries=120):
    """POST; Meshy kuyruk sınırına (429) takılırsa bekleyip yeniden dener"""
    for _ in range(tries):
        s, r = call("POST", p, body)
        if s != 429: return s, r
        time.sleep(15)
    return s, r

def wait(tid, every=6, maxs=1800):
    t0 = time.time()
    while time.time() - t0 < maxs:
        s, d = call("GET", "/v2/tasks/" + tid)
        st = d.get("status")
        if st in ("SUCCEEDED", "FAILED", "CANCELED", "EXPIRED"): return d
        time.sleep(every)
    return d

def rd(f):
    b = open(f, "rb").read(); l = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + l]); o = 20 + l
    bl = struct.unpack("<I", b[o:o + 4])[0]; return j, bytearray(b[o + 8:o + 8 + bl])

def wr(f, j, bin_):
    while len(bin_) % 4: bin_.append(0)
    j["buffers"] = [{"byteLength": len(bin_)}]
    js = json.dumps(j, separators=(",", ":")).encode(); js += b" " * ((4 - len(js) % 4) % 4)
    open(f, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(bin_)) + struct.pack("<II", len(js), 0x4E4F534A) + js
                        + struct.pack("<II", len(bin_), 0x004E4942) + bytes(bin_))

def compact(j, b):
    """kullanılmayan bufferView/accessor'ları atıp ikiliyi yeniden paketler"""
    used_acc = set()
    for me in j.get("meshes", []):
        for p in me["primitives"]:
            used_acc.update(p["attributes"].values())
            if "indices" in p: used_acc.add(p["indices"])
            for t in p.get("targets", []): used_acc.update(t.values())
    for sk in j.get("skins", []):
        if "inverseBindMatrices" in sk: used_acc.add(sk["inverseBindMatrices"])
    for an in j.get("animations", []):
        for s in an["samplers"]: used_acc.update([s["input"], s["output"]])
    used_bv = {j["accessors"][a]["bufferView"] for a in used_acc if "bufferView" in j["accessors"][a]}
    for im in j.get("images", []):
        if "bufferView" in im: used_bv.add(im["bufferView"])
    nb = bytearray(); bvmap = {}; nbv = []
    for i in sorted(used_bv):
        bv = dict(j["bufferViews"][i]); o = bv.get("byteOffset", 0)
        while len(nb) % 8: nb.append(0)
        bv["byteOffset"] = len(nb); bv["buffer"] = 0
        nb.extend(b[o:o + bv["byteLength"]]); bvmap[i] = len(nbv); nbv.append(bv)
    accmap = {}; nacc = []
    for i in sorted(used_acc):
        a = dict(j["accessors"][i])
        if "bufferView" in a: a["bufferView"] = bvmap[a["bufferView"]]
        accmap[i] = len(nacc); nacc.append(a)
    for me in j.get("meshes", []):
        for p in me["primitives"]:
            p["attributes"] = {k: accmap[v] for k, v in p["attributes"].items()}
            if "indices" in p: p["indices"] = accmap[p["indices"]]
            if "targets" in p: p["targets"] = [{k: accmap[v] for k, v in t.items()} for t in p["targets"]]
    for sk in j.get("skins", []):
        if "inverseBindMatrices" in sk: sk["inverseBindMatrices"] = accmap[sk["inverseBindMatrices"]]
    for an in j.get("animations", []):
        for s in an["samplers"]: s["input"] = accmap[s["input"]]; s["output"] = accmap[s["output"]]
    for im in j.get("images", []):
        if "bufferView" in im: im["bufferView"] = bvmap[im["bufferView"]]
    j["accessors"] = nacc; j["bufferViews"] = nbv
    return j, nb

def cmd_static(a):
    j, b = rd(a.glb)
    mesh_nodes = [n for n in j["nodes"] if "mesh" in n]
    nodes = []
    for n in mesh_nodes:
        nn = {"name": n.get("name", "mesh"), "mesh": n["mesh"]}
        if "skin" not in n:
            for k in ("translation", "rotation", "scale", "matrix"):
                if k in n: nn[k] = n[k]
        nodes.append(nn)
    for me in j["meshes"]:
        for p in me["primitives"]:
            for k in [k for k in p["attributes"] if k.startswith("JOINTS") or k.startswith("WEIGHTS")]: del p["attributes"][k]
    j["nodes"] = [{"name": a.id, "children": list(range(1, len(nodes) + 1))}] + nodes
    j["scenes"] = [{"name": "Scene", "nodes": [0]}]; j["scene"] = 0
    j.pop("skins", None); j.pop("animations", None)
    j, b = compact(j, b)
    d = os.path.join(a.work, a.id); os.makedirs(d, exist_ok=True)
    wr(os.path.join(d, "static.glb"), j, b)
    print("static", os.path.join(d, "static.glb"), len(b) // 1024, "KB")

def dl(url, dst):
    with urllib.request.urlopen(url, timeout=600) as f, open(dst, "wb") as o: o.write(f.read())

def cmd_rig(a):
    d = os.path.join(a.work, a.id)
    raw = open(os.path.join(d, "static.glb"), "rb").read()
    body = {"model_url": "data:application/octet-stream;base64," + base64.b64encode(raw).decode(),
            "height_meters": a.height, "skeleton_template": "meshyrig"}
    if a.fingers: body["include_fingers"] = True
    s, r = post("/v2/rigging", body)
    if s >= 300: sys.exit(f"rig HTTP {s}: {r}")
    tid = r.get("result") or r.get("id")
    if not tid: sys.exit(f"rig yanıtı: {s} {r}")
    open(os.path.join(d, "rig_id.txt"), "w").write(tid)
    t = wait(tid)
    json.dump(t, open(os.path.join(d, "rig_task.json"), "w"))
    if t.get("status") != "SUCCEEDED": sys.exit(f"rig {t.get('status')}: {t.get('task_error')}")
    dl(t["result"]["rigged_character_glb_url"] if "result" in t and t["result"] else t["output"]["rigged_character_glb_url"], os.path.join(d, "rig.glb"))
    print("rig ok", a.id, "kredi", t.get("consumed_credits"))

def cmd_anim(a):
    d = os.path.join(a.work, a.id)
    rid = open(os.path.join(d, "rig_id.txt")).read().strip()
    s, r = post("/v2/animations", {"rig_task_id": rid, "action_ids": [int(x) for x in a.actions]})
    if s >= 300: sys.exit(f"anim HTTP {s}: {r}")
    tid = r.get("result") or r.get("id"); open(os.path.join(d, "anim_id.txt"), "w").write(tid)
    t = wait(tid)
    json.dump(t, open(os.path.join(d, "anim_task.json"), "w"))
    if t.get("status") != "SUCCEEDED": sys.exit(f"anim {t.get('status')}: {t.get('task_error')}")
    out = t.get("output") or t.get("result") or {}
    dl(out["animation_glb_url"], os.path.join(d, "anim.glb"))
    print("anim ok", a.id, "kredi", t.get("consumed_credits"))

def cmd_merge_rigmesh(a):
    """çok malzemeli modeller: anim.glb ağı tek parçaya indirger (dokular karışır) —
    rig.glb'nin ağ/malzemesi korunur, klipler anim.glb'den ad eşlemesiyle aktarılır"""
    d = os.path.join(a.work, a.id)
    R, rb = rd(os.path.join(d, "rig.glb")); A, ab = rd(os.path.join(d, "anim.glb"))
    rn = {n.get("name"): i for i, n in enumerate(R["nodes"])}
    def copy_acc(ai):
        acc = dict(A["accessors"][ai]); bv = A["bufferViews"][acc["bufferView"]]
        o = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
        comp = {5126: 4, 5121: 1, 5123: 2, 5125: 4}[acc["componentType"]]
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[acc["type"]]
        ln = comp * n * acc["count"]
        stride = bv.get("byteStride", comp * n)
        data = bytearray()
        for i in range(acc["count"]): data += ab[o + i * stride:o + i * stride + comp * n]
        while len(rb) % 8: rb.append(0)
        R["bufferViews"].append({"buffer": 0, "byteOffset": len(rb), "byteLength": ln})
        rb.extend(data)
        acc["bufferView"] = len(R["bufferViews"]) - 1; acc.pop("byteOffset", None)
        R["accessors"].append(acc)
        return len(R["accessors"]) - 1
    # iskelet düğümlerinin dönüşümleri (anim.glb Z-yukarı kök dönüşü taşır) anim.glb'den alınır
    for n in A["nodes"]:
        nm = n.get("name")
        if nm in rn and "mesh" not in n:
            rn_ = R["nodes"][rn[nm]]
            for k in ("translation", "rotation", "scale", "matrix"):
                rn_.pop(k, None)
                if k in n: rn_[k] = n[k]
    R["animations"] = []
    for an in A.get("animations", []):
        smap = {}; ns = []; nc = []
        for c in an["channels"]:
            nm = A["nodes"][c["target"]["node"]].get("name")
            if nm not in rn: continue
            si = c["sampler"]
            if si not in smap:
                s0 = an["samplers"][si]
                smap[si] = len(ns)
                ns.append({"input": copy_acc(s0["input"]), "output": copy_acc(s0["output"]), "interpolation": s0.get("interpolation", "LINEAR")})
            nc.append({"sampler": smap[si], "target": {"node": rn[nm], "path": c["target"]["path"]}})
        R["animations"].append({"name": an.get("name"), "channels": nc, "samplers": ns})
    for i, im in enumerate(R.get("images", [])):
        if a.img != "keep": im["name"] = a.img % i if "%" in a.img else a.img
    R, rb = compact(R, rb)
    wr(a.out, R, rb)
    print("merge(rig ağı)", a.out, len(rb) // 1024, "KB", "klipler:", [x["name"] for x in R["animations"]])

def cmd_merge(a):
    if a.rigmesh: return cmd_merge_rigmesh(a)
    d = os.path.join(a.work, a.id)
    R, rb = rd(os.path.join(d, "rig.glb")); A, ab = rd(os.path.join(d, "anim.glb"))
    # anim.glb: iskelet + klipler (dokusuz) — rig.glb'nin görsel/doku/malzemesini kopyala
    for k in ("samplers", "images", "textures", "materials"):
        A[k] = []
    for i, im in enumerate(R.get("images", [])):
        im = dict(im); bv = R["bufferViews"][im["bufferView"]]; o = bv.get("byteOffset", 0)
        while len(ab) % 8: ab.append(0)
        A.setdefault("bufferViews", []).append({"buffer": 0, "byteOffset": len(ab), "byteLength": bv["byteLength"]})
        ab.extend(rb[o:o + bv["byteLength"]]); im["bufferView"] = len(A["bufferViews"]) - 1
        if a.img != "keep": im["name"] = a.img % i if "%" in a.img else a.img
        A["images"].append(im)
    A["samplers"] = R.get("samplers", []); A["textures"] = R.get("textures", []); A["materials"] = R.get("materials", [])
    nm = len(A["materials"])
    for me in A["meshes"]:
        for p in me["primitives"]:
            if nm and p.get("material", 0) >= nm: p["material"] = 0
    ext = set(A.get("extensionsUsed", [])) | set(R.get("extensionsUsed", []))
    if ext: A["extensionsUsed"] = sorted(ext)
    req = set(A.get("extensionsRequired", [])) | set(R.get("extensionsRequired", []))
    if req: A["extensionsRequired"] = sorted(req)
    A, ab = compact(A, ab)
    wr(a.out, A, ab)
    print("merge", a.out, len(ab) // 1024, "KB", "klipler:", [x["name"] for x in A.get("animations", [])])

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--work", default="meshy_heroes")
    sp = ap.add_subparsers(dest="cmd", required=True)
    p = sp.add_parser("static"); p.add_argument("glb"); p.add_argument("id")
    p = sp.add_parser("rig"); p.add_argument("id"); p.add_argument("--fingers", action="store_true"); p.add_argument("--height", type=float, default=1.8)
    p = sp.add_parser("anim"); p.add_argument("id"); p.add_argument("actions", nargs="+")
    p = sp.add_parser("merge"); p.add_argument("id"); p.add_argument("out"); p.add_argument("--img", default="Image_%d", help="gömülü doku adı (Godot <glb>_<ad> olarak çıkarır; mevcut dokuyu yeniden kullanmak için; 'keep' = rig'deki adı koru)")
    p.add_argument("--rigmesh", action="store_true", help="ağ/malzeme rig.glb'den (çok parçalı modeller)")
    a = ap.parse_args()
    {"static": cmd_static, "rig": cmd_rig, "anim": cmd_anim, "merge": cmd_merge}[a.cmd](a)

if __name__ == "__main__":
    main()
