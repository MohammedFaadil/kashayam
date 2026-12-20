# -*- coding: utf-8 -*-
"""Finds candidate cover photos on Wikimedia Commons for herbs whose automatic cover was weak.
Candidates are reviewed by eye; the chosen ones are listed in photo_choices.json and added by apply_covers.py."""
import json, os, re, sys
from PIL import Image, ImageDraw
from build_herbs import api, save, strip, Q, ROOT

OUT = os.path.join(ROOT, "tools", "candidates")
os.makedirs(OUT, exist_ok=True)

# id -> (label, search queries, words one of which must appear in the file title)
WANT = {
    "amla": ("Fruit", ["Phyllanthus emblica fruit", "amla fruits Indian gooseberry"], ["amla", "emblica", "gooseberr"]),
    "ginger": ("Rhizome", ["fresh ginger rhizome", "ginger root"], ["ginger"]),
    "turmeric": ("Rhizome", ["turmeric rhizome", "Curcuma longa roots"], ["turmeric", "curcuma"]),
    "curryleaf": ("Leaf", ["Murraya koenigii leaves", "curry leaves"], ["curry", "murraya"]),
    "cumin": ("Seed", ["cumin seeds", "Cuminum cyminum seeds"], ["cumin", "cuminum", "jeera"]),
    "clove": ("Dried flower bud", ["dried cloves spice", "Syzygium aromaticum cloves"], ["clove"]),
    "fennel": ("Seed", ["fennel seeds", "saunf fennel seed"], ["fennel", "saunf"]),
    "garlic": ("Bulb", ["garlic bulbs", "Allium sativum bulb cloves"], ["garlic"]),
    "cinnamon": ("Bark", ["Ceylon cinnamon sticks", "Cinnamomum verum bark quills"], ["cinnamon", "cinnamomum"]),
    "lemongrass": ("Leaf and stem", ["Cymbopogon citratus plant", "lemongrass stalks"], ["lemongrass", "lemon grass", "cymbopogon"]),
    "rosemary": ("Leaf", ["rosemary sprigs", "Salvia rosmarinus leaves"], ["rosemary", "rosmarin"]),
    "sage": ("Leaf", ["Salvia officinalis leaves", "common sage plant"], ["sage", "salvia officinalis"]),
    "peppermint": ("Leaf", ["peppermint leaves plant", "Mentha piperita leaves"], ["peppermint", "piperita"]),
    "carrot": ("Root", ["fresh carrots", "carrot roots harvest"], ["carrot"]),
    "spinach": ("Leaf", ["fresh spinach leaves", "Spinacia oleracea leaves"], ["spinach", "spinacia"]),
    "vetiver": ("Root", ["vetiver roots", "Chrysopogon zizanioides roots"], ["vetiver", "vettiver", "khus", "zizanioides"]),
    "gotukola": ("Leaf", ["Centella asiatica leaves"], ["centella", "gotu", "pennywort"]),
    "borage": ("Leaf", ["Coleus amboinicus leaves", "Plectranthus amboinicus leaves"], ["amboinicus", "borage"]),
    "chia": ("Seed", ["chia seeds Salvia hispanica"], ["chia"]),
    "flaxseed": ("Seed", ["flax seeds linseed"], ["flax", "linseed"]),
    "jamun": ("Fruit", ["Syzygium cumini fruit", "jamun fruit"], ["jamun", "cumini", "jambul", "java plum"]),
    "lemon": ("Fruit", ["ripe lemons fruit"], ["lemon"]),
    "dates": ("Fruit", ["dried dates fruit", "date fruits Phoenix dactylifera"], ["dates", "date fruit", "dattes"]),
    "ajwain": ("Seed", ["ajwain seeds", "Trachyspermum ammi seeds"], ["ajwain", "ajowan", "trachyspermum"]),
    "nigella": ("Seed", ["Nigella sativa seeds"], ["nigella", "kalonji"]),
    "sesame": ("Seed", ["sesame seeds"], ["sesam"]),
}
BAD = ("map", "diagram", "illustration", "drawing", "kohler", "köhler", "herbarium", "microscop", "pollen", "stamp", "logo", "chart", "packet", "bottle", "capsule", "oil", "dish", "recipe", "cake", "bread", "soup", "tea ", "disease", "µm", "specimen", "market", "shop", "painting", "plate")

def candidates(label, queries, words, limit=5):
    out, seen = [], set()
    for q in queries:
        u = ("https://commons.wikimedia.org/w/api.php?action=query&format=json&generator=search&gsrnamespace=6&gsrlimit=25&gsrsearch="
             + Q(q + " filetype:bitmap") + "&prop=imageinfo&iiprop=url|extmetadata|size&iiurlwidth=960")
        d = api(u, 1.0)
        for p in sorted(((d or {}).get("query", {}).get("pages", {}) or {}).values(), key=lambda p: p.get("index", 99)):
            title = p.get("title", "").lower()
            ii = (p.get("imageinfo") or [{}])[0]
            meta = ii.get("extmetadata", {})
            lic = meta.get("LicenseShortName", {}).get("value", "")
            if not re.match(r"^(CC0|CC BY|Public domain)", lic) or "NC" in lic or "ND" in lic:
                continue
            if title in seen or any(w in title for w in BAD) or not any(w in title for w in words) or ii.get("width", 0) < 700:
                continue
            seen.add(title)
            out.append({"title": p["title"], "url": ii.get("thumburl") or ii.get("url"), "label": label, "licence": lic,
                        "credit": strip(meta.get("Artist", {}).get("value", ""))[:80] or "Wikimedia Commons contributor",
                        "source": ii.get("descriptionurl", ""), "provider": "Wikimedia Commons"})
            if len(out) >= limit:
                return out
    return out

def main():
    found = {}
    path = os.path.join(OUT, "found.json")
    for hid, spec in WANT.items():
        good = []
        for c in candidates(*spec, limit=5):
            f = os.path.join(OUT, "%s_%d.webp" % (hid, len(good)))
            if save(c, f, 760):
                good.append(c)
        found[hid] = good
        json.dump(found, open(path, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
        print(hid, len(good), flush=True)
    ids = list(found)
    for n in range(0, len(ids), 7):
        chunk = ids[n:n + 7]
        sheet = Image.new("RGB", (5 * 250, len(chunk) * 274), (30, 30, 30))
        d = ImageDraw.Draw(sheet)
        for r, hid in enumerate(chunk):
            for i in range(len(found[hid])):
                im = Image.open(os.path.join(OUT, "%s_%d.webp" % (hid, i))).convert("RGB")
                m = min(im.size)
                im = im.crop(((im.width - m) // 2, (im.height - m) // 2, (im.width + m) // 2, (im.height + m) // 2)).resize((246, 246))
                sheet.paste(im, (i * 250 + 2, r * 274 + 24))
                d.text((i * 250 + 5, r * 274 + 7), "%s #%d" % (hid, i), fill=(255, 255, 0))
        sheet.save(os.path.join(OUT, "sheet_%d.png" % (n // 7 + 1)))
    print("DONE")

if __name__ == "__main__":
    main()
