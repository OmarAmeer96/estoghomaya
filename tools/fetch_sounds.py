#!/usr/bin/env python3
"""Recorded CC0 sounds into tools/sounds/raw/ (committed, small). Used by the workflow "Fetch assets", since some machines cannot reach these sites.
fetch_sounds.py list      prints CC0 recordings on Wikimedia Commons that could fit
fetch_sounds.py           downloads the Kenney packs and the Commons files named in tools/sounds/wanted.json"""
import io, json, os, re, sys, zipfile
import requests
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); OUT = ROOT + "/tools/sounds/raw"; os.makedirs(OUT, exist_ok=True)
S = requests.Session(); S.headers["User-Agent"] = "estoghomaya-asset-fetcher/1.0 python-requests/" + requests.__version__
API = "https://commons.wikimedia.org/w/api.php"
def info(titles=None, search=None):
    q = {"action": "query", "format": "json", "prop": "imageinfo", "iiprop": "url|size|mime|extmetadata"}
    q |= {"titles": "|".join(titles)} if titles else {"generator": "search", "gsrsearch": f"{search} filetype:audio", "gsrnamespace": 6, "gsrlimit": 40}
    r = S.get(API, params=q, timeout=60)
    if not r.headers.get("content-type", "").startswith("application/json"): print("Commons answers", r.status_code, r.text[:300]); return
    for p in (r.json().get("query", {}).get("pages", {}) or {}).values():
        i = (p.get("imageinfo") or [{}])[0]; m = i.get("extmetadata", {}); lic = m.get("LicenseShortName", {}).get("value", ""); yield p["title"], lic, i.get("size", 0), i.get("url", ""), re.sub("<[^>]+>", "", m.get("Artist", {}).get("value", ""))[:60], i.get("duration", 0)
if "list" in sys.argv:
    for s in ("refrigerator hum", "electric fan", "ceiling fan", "street traffic city ambience", "Cairo street", "cardboard box", "wind-up toy", "clockwork ticking", "winding clock", "spring boing", "whistle human", "whistling short", "referee whistle", "slide whistle", "metal shutter", "burlap sack drop", "toy gun", "dart gun", "pop cork", "scraping wood floor", "dragging box", "rubber stamp", "page turn paper", "pen writing"):
        print("==", s)
        for t, lic, size, url, who, dur in info(search=s):
            if lic.lower() in ("cc0", "public domain") and size < 9e6: print(f"{t} | {lic} | {size//1000} kB | {dur}s | {who}")
    sys.exit()
done = []
for pack in ("impact-sounds", "rpg-audio", "interface-sounds"):
    page = S.get(f"https://kenney.nl/assets/{pack}", timeout=60).text; found = re.search(r"(https?:)?(//[^\"' ]*kenney\.nl)?/?media/[^\"' ]+\.zip", page)
    if not found: print("no download found for", pack, len(page), re.findall(r"[^\"' ]*\.zip", page)[:5], page[:200]); continue
    url = requests.compat.urljoin("https://kenney.nl/", found.group(0))
    if "creative commons cc0" not in page.lower() and "cc0" not in page.lower(): print("no CC0 on the page of", pack); continue
    z = zipfile.ZipFile(io.BytesIO(S.get(url, timeout=120).content)); os.makedirs(f"{OUT}/{pack}", exist_ok=True)
    for n in z.namelist():
        if n.lower().endswith((".ogg", "license.txt")): open(f"{OUT}/{pack}/{os.path.basename(n)}", "wb").write(z.read(n))
    done.append({"source": "Kenney", "name": pack, "page": f"https://kenney.nl/assets/{pack}", "license": "CC0 1.0"})
w = ROOT + "/tools/sounds/wanted.json"
if os.path.exists(w):
    want = json.load(open(w))
    for t, lic, size, url, who, dur in info(titles=list(want)):
        if lic.lower() not in ("cc0", "public domain"): print("not free enough:", t, lic); continue
        f = want[t] + os.path.splitext(url.split("?")[0])[1]; open(f"{OUT}/{f}", "wb").write(S.get(url, timeout=120).content); done.append({"source": "Wikimedia Commons", "name": t, "page": "https://commons.wikimedia.org/wiki/" + t.replace(" ", "_"), "license": lic, "author": who, "file": f})
json.dump(done, open(ROOT + "/tools/sounds/sources.json", "w"), indent=1, ensure_ascii=False); print(len(done), "sources")
