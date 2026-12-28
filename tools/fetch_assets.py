#!/usr/bin/env python3
"""Downloads the assets listed in tools/assets.json into raw/ (never committed).
fetch_assets.py [polyhaven] [ambientcg]
ambientCG textures are also packed the way Poly Haven packs them (diff, nor, arm = occlusion, roughness, metal) into tools/materials/,
which is committed, because some machines cannot reach its download server: the workflow "Fetch assets" does it there."""
import io, json, os, sys, time, zipfile
from concurrent.futures import ThreadPoolExecutor
import requests
from PIL import Image
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); RAW = os.path.join(ROOT, "raw")
S = requests.Session(); S.headers["User-Agent"] = "estoghomaya-asset-fetcher/1.0"
want = [a.lower() for a in sys.argv[1:]] or ["polyhaven", "ambientcg"]
def get(url):
    for t in range(4):
        try:
            r = S.get(url, timeout=120); r.raise_for_status(); return r.content
        except Exception as e:
            if t == 3: raise
            time.sleep(2 ** t)
def save(job):
    url, path = job
    if not os.path.exists(path):
        os.makedirs(os.path.dirname(path), exist_ok=True); data = get(url)
        open(path + ".tmp", "wb").write(data); os.replace(path + ".tmp", path)
jobs = []
for a in json.load(open(os.path.join(ROOT, "tools/assets.json"))):
    if a["source"] == "Poly Haven" and "polyhaven" in want:
        for size, urls in a["sizes"].items():
            for u in urls:
                name = u.rsplit("/", 1)[1]; sub = "textures/" if a["kind"] == "model" and name.endswith((".jpg", ".png", ".exr")) else ""
                jobs.append((u, os.path.join(RAW, a["kind"] + "s", a["name"], size, sub + name)))
with ThreadPoolExecutor(8) as p: list(p.map(save, jobs))
print(len(jobs), "Poly Haven files")
if "ambientcg" in want:
    out = os.path.join(ROOT, "tools/materials"); os.makedirs(out, exist_ok=True)
    for a in json.load(open(os.path.join(ROOT, "tools/assets.json"))):
        if a["source"] != "ambientCG" or os.path.exists(f"{out}/{a['name']}_arm.jpg"): continue
        try: z = zipfile.ZipFile(io.BytesIO(get([*a["sizes"].values()][0][0])))
        except Exception as e: print("MISSING", a["name"], e); continue
        def m(end, mode):
            n = [x for x in z.namelist() if x.endswith(end + ".jpg")]
            return Image.open(io.BytesIO(z.read(n[0]))).convert(mode) if n else None
        col, nor, rough, metal, ao = m("_Color", "RGB"), m("_NormalGL", "RGB"), m("_Roughness", "L"), m("_Metalness", "L"), m("_AmbientOcclusion", "L")
        base = rough or col.convert("L")
        if col: col.save(f"{out}/{a['name']}_diff.jpg", quality=92)
        if nor: nor.save(f"{out}/{a['name']}_nor.jpg", quality=92)
        Image.merge("RGB", (ao or Image.new("L", base.size, 255), base, metal or Image.new("L", base.size, 0))).save(f"{out}/{a['name']}_arm.jpg", quality=92)
        print(a["name"], base.size, "colour" if col else "", "metal" if metal else "")
