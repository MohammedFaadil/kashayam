# -*- coding: utf-8 -*-
"""Post-processes herbs.json (safe to run repeatedly):
 - English mode shows English names only (regional-origin names stay searchable)
 - removes other-language text from English descriptions
 - applies reviewed photo choices from photo_overrides.json"""
import json, os, re
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, "app", "assets", "data", "herbs.json")
IMG = os.path.join(ROOT, "app", "assets", "herbs")

RENAME = {
    "ajwain": "Carom (Ajwain)", "nannari": "Indian Sarsaparilla", "mudakkathan": "Balloon Vine", "pirandai": "Veldt Grape",
    "thoothuvalai": "Climbing Brinjal", "ponnanganni": "Sessile Joyweed", "avarampoo": "Tanner’s Cassia",
    "agathi": "Hummingbird Tree", "neermulli": "Marsh Barbel", "sirupeelai": "Mountain Knotgrass",
    "keelanelli": "Stonebreaker", "manathakkali": "Black Nightshade", "thuthi": "Indian Mallow", "poduthalai": "Frog Fruit",
    "thumbai": "Common Leucas", "vetpalai": "Sweet Indrajao", "kuppaimeni": "Indian Nettle", "ammanpacharisi": "Asthma Weed",
    "roselle": "Roselle", "pasalai": "Malabar Spinach", "sirukeerai": "Tropical Amaranth", "araikeerai": "Spleen Amaranth",
    "mulaikeerai": "Purple Amaranth", "pongam": "Pongam",
}
LANGS = r"(Tamil|Telugu|Kannada|Malayalam|Marathi|Sanskrit|Bengali|Hindi|Gujarati|Punjabi|Urdu|Odia|Sinhala|Konkani|Assamese)"
CLAIMS = re.compile(r"(curing|cures|pain relief|asthma|hypertension|dengue|malaria)", re.I)  # unverified treatment claims
NON_LATIN = re.compile(r"[ऀ-෿฀-๿؀-ۿ぀-鿿가-힯Ѐ-ӿ]")

def drop_parens(text):
    # innermost-first so nested brackets are handled
    for _ in range(4):
        text = re.sub(r"\s*\(([^()]*)\)", lambda m: "" if (NON_LATIN.search(m.group(1)) or re.search(LANGS, m.group(1))) else m.group(0), text)
    return text

def clean(text):
    text = drop_parens(text)
    sentences = re.split(r"(?<=[.!?])\s+(?=[A-Z])", text)
    kept = [s for i, s in enumerate(sentences) if not CLAIMS.search(s) and (i == 0 or not (re.search(LANGS, s) or NON_LATIN.search(s)))]
    text = NON_LATIN.sub("", " ".join(kept))
    return re.sub(r"\s{2,}", " ", text).replace(" ,", ",").replace("( ", "(").replace("()", "").strip()

def main():
    herbs = json.load(open(PATH, encoding="utf-8"))
    ov_path = os.path.join(ROOT, "tools", "photo_overrides.json")
    overrides = json.load(open(ov_path, encoding="utf-8")) if os.path.exists(ov_path) else {}
    for h in herbs:
        new = RENAME.get(h["id"])
        if new and h["name"] != new:
            old = h["name"]
            h["name"] = new
            if old.lower() not in h["aka"].lower():
                h["aka"] = (h["aka"] + ", " if h["aka"] else "") + old
        h["description"] = clean(h["description"])
        h["traditional"] = h["traditional"].replace(" Local identity should be confirmed.", "")  # internal note, not for customers
        ov = overrides.get(h["id"], {})
        drop = set(ov.get("drop", []))
        h["photos"] = [p for p in h["photos"] if os.path.basename(p["file"]) not in drop]
        cover = ov.get("cover")
        if cover:
            h["photos"].sort(key=lambda p: 0 if os.path.basename(p["file"]) == cover else 1)
        if h["photos"]:
            im = Image.open(os.path.join(ROOT, "app", h["photos"][0]["file"])).convert("RGB")
            im.thumbnail((420, 420), Image.LANCZOS)
            im.save(os.path.join(IMG, h["id"] + "_t.webp"), "WEBP", quality=68, method=5)
            h["thumb"] = "assets/herbs/%s_t.webp" % h["id"]
        else:
            h["thumb"] = ""
    json.dump(herbs, open(PATH, "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
    # remove image files nothing points at any more
    used = {os.path.basename(p["file"]) for h in herbs for p in h["photos"]} | {os.path.basename(h["thumb"]) for h in herbs if h["thumb"]}
    removed = 0
    for f in os.listdir(IMG):
        if f.endswith(".webp") and f not in used:
            os.remove(os.path.join(IMG, f)); removed += 1
    size = sum(os.path.getsize(os.path.join(IMG, f)) for f in os.listdir(IMG)) / 1e6
    print("herbs=%d photos=%d without_photo=%d no_description=%d removed=%d images=%.1f MB" % (
        len(herbs), sum(len(h["photos"]) for h in herbs), sum(not h["photos"] for h in herbs), sum(not h["description"] for h in herbs), removed, size))
    print("no photo:", [h["id"] for h in herbs if not h["photos"]])
    print("no description:", [h["id"] for h in herbs if not h["description"]])
    print("no family:", [h["id"] for h in herbs if not h["family"]])

if __name__ == "__main__":
    main()
