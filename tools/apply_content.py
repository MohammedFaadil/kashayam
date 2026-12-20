# -*- coding: utf-8 -*-
"""Writes the herb page content into herbs.json. Run after finalize_herbs.py. Safe to run repeatedly."""
import json, os
from herb_info_a import A
from herb_info_b import B

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, "app", "assets", "data", "herbs.json")
INFO = {**A, **B}

PROCESS = {
    "L": "Fresh, healthy leaves are picked and checked, washed in clean water, drained, and dried in shade or a food dryer below about 45 °C until crisp. They are ground, sieved and sealed in a dry, light-proof sachet.",
    "S": "Whole seeds or spice are sorted to remove stones and dust, cleaned and dried. Many kitchen spices are lightly dry-roasted for aroma. They are cooled, coarsely or finely ground, sieved and sealed at once.",
    "R": "Roots or rhizomes are washed well to remove soil, trimmed and sliced thin. They are dried completely (some, such as dry ginger and turmeric, have their own traditional curing), then ground, sieved and sealed.",
    "F": "Flowers are picked fresh, green or damaged parts are removed, and they are gently cleaned and shade-dried to keep colour and aroma. They are crushed or powdered and sealed away from light and moisture.",
    "B": "Mature bark or stem is cleaned, cut into small pieces and dried thoroughly. It is pounded or milled, sieved and sealed in a dry sachet.",
    "U": "Ripe, sound fruit is washed, deseeded where needed and sliced, then dried until no moisture remains. It is powdered, sieved and packed airtight because fruit powders absorb moisture quickly.",
}
SAFE_NOTE = "This is an ordinary food-style cup for healthy adults, not a medical dose. Not for children, pregnancy or breastfeeding without medical advice."


def home_text(spec):
    if isinstance(spec, str):
        kind, text = spec.split(":", 1)
        if kind == "FOOD":
            return "Used as food: " + text
        return "No home preparation amount is given. " + text + " No established safe general dosage or duration is available. Consult a qualified healthcare professional."
    grams, ml, method, minutes = spec
    spoon = "a pinch to a quarter teaspoon" if grams <= 0.5 else ("about half a teaspoon" if grams <= 1.5 else "about one level teaspoon")
    if method == "boil":
        steps = "1. Add the powder to %d ml of water.\n2. Simmer gently for %d minutes.\n3. Cover for 2 minutes, strain if you like, and sip warm." % (ml, minutes)
    else:
        steps = "1. Put the powder in a cup.\n2. Pour %d ml of hot water over it and stir.\n3. Cover for %d minutes, stir again, strain if you like, and sip warm." % (ml, minutes)
    return "Amount for one cup: %g g of dried powder (%s; weigh it if you can, powders differ) in %d ml of water.\n\n%s\n\n%s" % (grams, spoon, ml, steps, SAFE_NOTE)


def main():
    herbs = json.load(open(PATH, encoding="utf-8"))
    missing = [h["id"] for h in herbs if h["id"] not in INFO]
    if missing:
        raise SystemExit("no content for: %s" % missing)
    for h in herbs:
        trad, research, nutrition, proc, home, timing = INFO[h["id"]]
        h["traditional"] = trad
        h["studied"] = research
        h["nutrition"] = nutrition
        h["preparation"] = PROCESS[proc]
        h["dosage"] = home_text(home)
        h["timing"] = timing + (" There is no proven best time; this reflects common habit." if isinstance(home, tuple) else "")
        h["duration"] = ("No safe duration for daily use has been established. Do not drink one herb continuously; our boxes change herbs week by week. Stop if you feel unwell."
                         if isinstance(home, tuple) else "")
        h["homeDrink"] = isinstance(home, tuple)
        for r in h["refs"]:
            if r["title"].startswith("Search PubMed"):
                r["title"] = "Search published research on PubMed"
    json.dump(herbs, open(PATH, "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
    print("content applied to %d herbs; with a cup recipe: %d; food use: %d; no amount: %d" % (
        len(herbs), sum(isinstance(INFO[h["id"]][4], tuple) for h in herbs),
        sum(str(INFO[h["id"]][4]).startswith("FOOD") for h in herbs), sum(str(INFO[h["id"]][4]).startswith("NO:") for h in herbs)))


if __name__ == "__main__":
    main()
