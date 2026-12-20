# -*- coding: utf-8 -*-
"""Builds app/assets/data/herbs.json and herb photos from public sources.
Facts: GBIF (family), Wikipedia (description). Photos: iNaturalist and Wikimedia Commons, reusable licences only (no NC / ND).
Re-runnable: downloads and API responses are cached in tools/cache."""
import io, json, os, re, sys, time, hashlib, html
import urllib.parse, urllib.request
from PIL import Image, ImageOps
from catalog import parse, RESEARCH, SAFETY_REVIEW, NOT_SUITABLE, PLAN_EXCLUDE, SAFETY, EXTRA_REFS, WIKI

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CACHE = os.path.join(ROOT, "tools", "cache")
IMGDIR = os.path.join(ROOT, "app", "assets", "herbs")
DATADIR = os.path.join(ROOT, "app", "assets", "data")
for d in (CACHE, IMGDIR, DATADIR):
    os.makedirs(d, exist_ok=True)
UA = "HerbCatalogueBuilder/1.0 (educational app data build)"
LAST = {}

def raw(url, gap=1.0):
    key = os.path.join(CACHE, hashlib.sha1(url.encode()).hexdigest())
    if os.path.exists(key):
        with open(key, "rb") as f:
            return f.read()
    host = urllib.parse.urlparse(url).netloc
    for attempt in range(4):
        wait = gap - (time.time() - LAST.get(host, 0))
        if wait > 0:
            time.sleep(wait)
        LAST[host] = time.time()
        try:
            req = urllib.request.Request(url, headers={"User-Agent": UA})
            with urllib.request.urlopen(req, timeout=40) as r:
                data = r.read()
            with open(key, "wb") as f:
                f.write(data)
            return data
        except urllib.error.HTTPError as e:
            if e.code in (429, 500, 502, 503):
                time.sleep(8 * (attempt + 1)); continue
            return None
        except Exception:
            time.sleep(4 * (attempt + 1))
    return None

def api(url, gap=1.0):
    b = raw(url, gap)
    if not b:
        return None
    try:
        return json.loads(b.decode("utf-8"))
    except Exception:
        return None

Q = urllib.parse.quote

def gbif(bot):
    d = api("https://api.gbif.org/v1/species/match?kingdom=Plantae&name=" + Q(bot.replace("×", "x")), 0.3)
    if not d or d.get("matchType") == "NONE":
        return {}
    return {"family": d.get("family", ""), "gbifKey": d.get("usageKey"), "match": d.get("matchType")}

def wiki(title):
    d = api("https://en.wikipedia.org/api/rest_v1/page/summary/" + Q(title.replace(" ", "_")) + "?redirect=true", 0.6)
    if not d or d.get("type") != "standard":
        return {}
    return {"text": d.get("extract", "").strip(), "url": d.get("content_urls", {}).get("desktop", {}).get("page", ""),
            "title": d.get("title", ""), "image": (d.get("originalimage") or {}).get("source", "")}

OK_LIC = {"cc0": "CC0", "cc-by": "CC BY", "cc-by-sa": "CC BY-SA", "pd": "Public domain"}

def inat(bot):
    name = bot.replace("× ", "× ")
    d = api("https://api.inaturalist.org/v1/taxa?per_page=8&q=" + Q(bot.replace("× ", "")), 1.1)
    if not d:
        return []
    target = bot.replace("× ", "").replace("×", "").lower()
    pick = None
    for t in d.get("results", []):
        n = (t.get("name") or "").replace("× ", "").replace("×", "").lower()
        if t.get("iconic_taxon_name") != "Plantae":
            continue
        if n == target:
            pick = t; break
        if not pick and (t.get("matched_term") or "").lower() == target:
            pick = t
    if not pick:
        return []
    full = api("https://api.inaturalist.org/v1/taxa/%d" % pick["id"], 1.1)
    out = []
    for tp in ((full or {}).get("results") or [{}])[0].get("taxon_photos", []):
        p = tp.get("photo", {})
        lic = p.get("license_code")
        if lic not in OK_LIC:
            continue
        url = p.get("large_url") or (p.get("medium_url") or "").replace("/medium.", "/large.")
        if not url:
            continue
        out.append({"url": url, "credit": p.get("attribution", "iNaturalist contributor"), "licence": OK_LIC[lic],
                    "source": "https://www.inaturalist.org/photos/%s" % p.get("id"), "provider": "iNaturalist"})
    return out

BAD_WORDS = ("map", "distribution", "diagram", "illustration", "drawing", "herbarium", "specimen", "kohler", "köhler", "botanical print",
             "temple", "market", "packet", "bottle", "capsule", "product", "stamp", "logo", "chart", "structure", "disease", "pest", "microscop", "pollen")
PART_WORDS = {"leaf": ("leaf", "leaves", "foliage"), "flower": ("flower", "flowers", "bloom", "inflorescence", "bud"),
              "root": ("root", "roots", "rhizome", "tuber", "bulb", "cloves"), "seed": ("seed", "seeds"),
              "fruit": ("fruit", "fruits", "pod", "pods", "berry", "berries"), "bark": ("bark", "sticks", "quill"),
              "stem": ("stem", "stems", "stalk")}

def strip(s):
    return re.sub(r"\s+", " ", html.unescape(re.sub("<[^>]+>", "", s or ""))).strip()

def commons(h, part):
    genus, *rest = h["botanical"].replace("× ", "").split()
    species = rest[0] if rest else ""
    queries = ['"%s" %s' % (h["botanical"], part), "%s %s" % (h["name"].split(" (")[0], part)]
    for qi, q in enumerate(queries):
        u = ("https://commons.wikimedia.org/w/api.php?action=query&format=json&generator=search&gsrnamespace=6&gsrlimit=15&gsrsearch="
             + Q(q + " filetype:bitmap") + "&prop=imageinfo&iiprop=url|extmetadata|size&iiurlwidth=960")
        d = api(u, 0.7)
        pages = sorted(((d or {}).get("query", {}).get("pages", {}) or {}).values(), key=lambda p: p.get("index", 99))
        for p in pages:
            title = p.get("title", "").lower()
            ii = (p.get("imageinfo") or [{}])[0]
            meta = ii.get("extmetadata", {})
            blob = title + " " + strip(meta.get("ImageDescription", {}).get("value", "")).lower() + " " + meta.get("Categories", {}).get("value", "").lower()
            lic = meta.get("LicenseShortName", {}).get("value", "")
            if not re.match(r"^(CC0|CC BY( |-SA)[^C]*|CC BY$|Public domain)", lic) or "NC" in lic or "ND" in lic:
                continue
            if any(w in title for w in BAD_WORDS) or ii.get("width", 0) < 500:
                continue
            # the species must be named; the part must be in the file title
            if species and not (species.lower() in blob and genus.lower() in blob):
                continue
            if not any(re.search(r"\b%s\b" % w, title.replace("_", " ")) for w in PART_WORDS[part]):
                continue
            return {"url": ii.get("thumburl") or ii.get("url"), "credit": strip(meta.get("Artist", {}).get("value", ""))[:80] or "Wikimedia Commons contributor",
                    "licence": lic, "source": ii.get("descriptionurl", ""), "provider": "Wikimedia Commons"}
    return None

def save(photo, path, size):
    b = raw(photo["url"], 0.5)
    if not b:
        return False
    try:
        im = ImageOps.exif_transpose(Image.open(io.BytesIO(b))).convert("RGB")
        im.thumbnail((size, size), Image.LANCZOS)
        if min(im.size) < 200:
            return False
        im.save(path, "WEBP", quality=68, method=5)
        return True
    except Exception:
        return False

def reachable(url):
    return raw(url, 1.0) is not None

def main():
    herbs = parse()
    only = set(sys.argv[1:])
    overrides_path = os.path.join(ROOT, "tools", "photo_overrides.json")
    overrides = json.load(open(overrides_path, encoding="utf-8")) if os.path.exists(overrides_path) else {}
    result = []
    for n, h in enumerate(herbs, 1):
        hid = h["id"]
        g = gbif(h["botanical"])
        w = wiki(WIKI.get(hid, h["botanical"]))
        if not w:
            w = wiki(h["name"].split(" (")[0])
            # accept a common-name article only if it mentions the genus
            if w and h["botanical"].split()[0].lower() not in w.get("text", "").lower():
                w = {}
        wanted = []  # (label, photo)
        seen = set()
        def add(label, p):
            if p and p["url"] not in seen:
                seen.add(p["url"]); wanted.append((label, p))
        used = h["parts"][0]
        ov = overrides.get(hid, {})
        inat_photos = inat(h["botanical"])
        for p in inat_photos[:1]:
            add("Plant", p)
        add("Part used: " + used, commons(h, used))
        for part in ["leaf", "flower"] + [x for x in h["parts"][1:] if x not in ("leaf", "flower")]:
            if part != used and len(wanted) < 4:
                add(part.capitalize(), commons(h, part))
        for p in inat_photos[1:]:
            if len(wanted) >= 4:
                break
            add("Plant", p)
        photos = []
        for i, (label, p) in enumerate(wanted):
            fname = "%s_%d.webp" % (hid, i)
            if save(p, os.path.join(IMGDIR, fname), 760):
                photos.append({"file": "assets/herbs/" + fname, "label": label, "credit": p["credit"], "licence": p["licence"],
                               "source": p["source"], "provider": p["provider"]})
        drop = set(ov.get("drop", []))
        photos = [p for p in photos if os.path.basename(p["file"]) not in drop]
        if ov.get("first"):
            photos.sort(key=lambda p: 0 if os.path.basename(p["file"]) == ov["first"] else 1)
        thumb = ""
        if photos:
            src = os.path.join(ROOT, "app", photos[0]["file"])
            im = Image.open(src).convert("RGB")
            im.thumbnail((420, 420), Image.LANCZOS)
            im.save(os.path.join(IMGDIR, hid + "_t.webp"), "WEBP", quality=68, method=5)
            thumb = "assets/herbs/%s_t.webp" % hid

        refs = []
        if w.get("url"):
            refs.append({"title": "Wikipedia: " + w["title"] + " (CC BY-SA)", "url": w["url"]})
        if g.get("gbifKey"):
            refs.append({"title": "GBIF botanical record", "url": "https://www.gbif.org/species/%s" % g["gbifKey"]})
        for u in EXTRA_REFS.get(hid, []):
            if reachable(u):
                refs.append({"title": "NCCIH (US National Institutes of Health) herb fact sheet", "url": u})
        refs.append({"title": "Search PubMed research (not yet reviewed)", "url": "https://pubmed.ncbi.nlm.nih.gov/?term=" + Q('"%s"' % h["botanical"])})

        research = hid in RESEARCH
        status = "notSuitable" if hid in NOT_SUITABLE else ("safetyReview" if hid in SAFETY_REVIEW else "research")
        result.append({
            "id": hid, "name": h["name"], "botanical": h["botanical"], "family": g.get("family", ""), "names": h["names"], "aka": h["aka"],
            "parts": h["parts"], "categories": h["categories"], "traditional": h["traditional"],
            "description": w.get("text", ""), "safety": SAFETY.get(hid, []), "highRisk": hid in SAFETY,
            "research": research, "status": status if research else "", "planExcluded": hid in PLAN_EXCLUDE,
            "photos": photos, "thumb": thumb, "refs": refs})
        print("%3d/%d %-14s family=%-16s wiki=%s photos=%d" % (n, len(herbs), hid, g.get("family", "-"), "y" if w else "n", len(photos)), flush=True)
        with open(os.path.join(DATADIR, "herbs.json"), "w", encoding="utf-8") as f:
            json.dump(result, f, ensure_ascii=False, separators=(",", ":"))
    print("DONE herbs=%d with_photos=%d photos=%d" % (len(result), sum(1 for r in result if r["photos"]), sum(len(r["photos"]) for r in result)))

if __name__ == "__main__":
    main()
