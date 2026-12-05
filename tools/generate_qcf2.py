#!/usr/bin/env python3
"""Line layout + glyph codes of the Madinah mushaf (QCF v2, the 1441 print layout) used by the page view.
  assets/quran/qcf_v2.json - per page, 15 rows: [0,[[glyph,g,end,fontPage],...]] text | [1,surah] header | [2] basmala | [3] blank
The per-page fonts themselves (QCF2NNN) are NOT bundled (≈350 KB x 604): the app downloads each page font
once from https://verses.quran.com/fonts/quran/hafs/v2/ttf/pN.ttf and caches it.  The Quran text files are never touched."""
import json, pathlib, sys, time, urllib.request
from concurrent.futures import ThreadPoolExecutor
ROOT = pathlib.Path(__file__).resolve().parent.parent
def get(url, tries=6):
    for i in range(tries):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "quran-app-build/1.0"}), timeout=60) as r:
                return r.read()
        except Exception as e:
            err = e; time.sleep(1.5 * (i + 1))
    sys.exit(f"FAILED {url}: {err}")
quran = json.load(open(ROOT / "assets/quran/quran.json"))["surahs"]
G = {(s["n"], a["i"]): a["g"] for s in quran for a in s["ayahs"]}
def page(p):
    words, n = [], 1
    while True:
        d = json.loads(get(f"https://api.quran.com/api/v4/verses/by_page/{p}?words=true&word_fields=code_v2,v2_page,line_number&mushaf=1&per_page=50&page={n}"))
        for v in d["verses"]:
            s, a = map(int, v["verse_key"].split(":"))
            for w in v["words"]:
                words.append((w["line_number"], w["code_v2"], G[(s, a)], 1 if w["char_type_name"] == "end" else 0, s, a, w["position"], w["v2_page"]))
        if not d["pagination"].get("next_page"): break
        n = d["pagination"]["next_page"]
    rows = []
    by = {}
    for ln, code, g, e, s, a, pos, vp in words: by.setdefault(ln, []).append((code, g, e, s, a, pos, vp))
    missing = []
    for ln in range(1, 16):
        if ln in by:
            if missing:
                f = by[ln][0]
                if f[4] == 1 and f[5] == 1:   # a surah starts here: header (+ basmala)
                    blk = missing
                    hdr = len(blk) - (1 if f[3] in (1, 9) else 2)
                    for k in range(len(blk)):
                        rows.append([3] if k < hdr else ([1, f[3]] if k == hdr else [2]))
                else:
                    rows += [[3] for _ in missing]
                missing = []
            rows.append([0, [[c, g, e, by[ln][i][6]] for i, (c, g, e, *_) in enumerate(by[ln])]])
        else:
            missing.append(ln)
    rows += [[3] for _ in missing]
    return rows
with ThreadPoolExecutor(16) as ex:
    pages = list(ex.map(page, range(1, 605)))
tot = sum(1 for p in pages for r in p for r2 in ([r] if r[0] == 0 else []) for w in r2[1] if w[2])
assert tot == 6236, tot
assert all(len(p) == 15 for p in pages), [i + 1 for i, p in enumerate(pages) if len(p) != 15][:5]
def hizb(p):
    d = json.loads(get(f"https://api.quran.com/api/v4/verses/by_page/{p}?per_page=50"))
    return d["verses"][0]["hizb_number"]
with ThreadPoolExecutor(8) as ex:
    hz = list(ex.map(hizb, range(1, 605)))
assert hz[0] == 1 and hz[-1] == 60 and hz == sorted(hz), "hizb sequence"
json.dump(hz, open(ROOT / "assets/quran/hizb.json", "w"))
json.dump(pages, open(ROOT / "assets/quran/qcf_v2.json", "w"), ensure_ascii=False, separators=(",", ":"))
print("OK qcf v2: 604 pages x 15 rows, 6236 verse ends")
