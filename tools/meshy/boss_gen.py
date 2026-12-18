#!/usr/bin/env python3
"""Boss modeli üretimi (Meshy metin→3B): preview (20 kredi) → refine (10 kredi) → <work>/<id>/model.glb
Sonra: hero_anim.py static/rig/anim/merge ile iskelet + klipler.
  boss_gen.py preview <id> "<prompt>"      (zaten başlatılmış görev için: --task <id>)
  boss_gen.py refine <id>
"""
import json, os, sys, time, urllib.request
sys.path.insert(0, os.path.dirname(__file__))
from hero_anim import call, post, dl

def wait(path, tid, maxs=2400):
    t0 = time.time()
    while time.time() - t0 < maxs:
        s, d = call("GET", path + "/" + tid)
        if d.get("status") in ("SUCCEEDED", "FAILED", "CANCELED", "EXPIRED"): return d
        time.sleep(10)
    return d

def main():
    cmd, bid = sys.argv[1], sys.argv[2]
    work = os.environ.get("WORK", "meshy_bosses"); d = os.path.join(work, bid); os.makedirs(d, exist_ok=True)
    P = "/v2/text-to-3d"
    if cmd == "preview":
        if "--task" in sys.argv: tid = sys.argv[sys.argv.index("--task") + 1]
        else:
            s, r = post(P, {"mode": "preview", "prompt": sys.argv[3], "art_style": "realistic", "ai_model": "latest",
                            "topology": "triangle", "target_polycount": 30000, "should_remesh": True,
                            "symmetry_mode": "auto", "pose_mode": "t-pose"})
            if s >= 300: sys.exit(f"HTTP {s} {r}")
            tid = r["result"]
        open(os.path.join(d, "preview_id.txt"), "w").write(tid)
        t = wait(P, tid)
        json.dump(t, open(os.path.join(d, "preview.json"), "w"))
        if t["status"] != "SUCCEEDED": sys.exit(f"preview {t['status']} {t.get('task_error')}")
        dl(t["model_urls"]["glb"], os.path.join(d, "preview.glb"))
        if t.get("thumbnail_url"): dl(t["thumbnail_url"], os.path.join(d, "preview.png"))
        print("preview ok", bid)
    elif cmd == "refine":
        pid = open(os.path.join(d, "preview_id.txt")).read().strip()
        s, r = post(P, {"mode": "refine", "preview_task_id": pid, "enable_pbr": False, "ai_model": "latest"})
        if s >= 300: sys.exit(f"HTTP {s} {r}")
        tid = r["result"]; open(os.path.join(d, "refine_id.txt"), "w").write(tid)
        t = wait(P, tid)
        json.dump(t, open(os.path.join(d, "refine.json"), "w"))
        if t["status"] != "SUCCEEDED": sys.exit(f"refine {t['status']} {t.get('task_error')}")
        dl(t["model_urls"]["glb"], os.path.join(d, "model.glb"))
        if t.get("thumbnail_url"): dl(t["thumbnail_url"], os.path.join(d, "model.png"))
        print("refine ok", bid)

if __name__ == "__main__":
    main()
