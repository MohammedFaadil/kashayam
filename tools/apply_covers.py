# -*- coding: utf-8 -*-
"""Adds the hand-reviewed cover photos (from find_covers.py candidates) and removes rejected images. Run finalize_herbs.py after."""
import json, os, shutil
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, "app", "assets", "data", "herbs.json")
PICKS = {'amla':0,'ginger':0,'turmeric':1,'curryleaf':1,'cumin':0,'clove':4,'fennel':3,'garlic':0,'cinnamon':1,'lemongrass':1,'rosemary':0,'sage':4,
         'peppermint':1,'carrot':2,'spinach':4,'vetiver':0,'gotukola':0,'borage':0,'chia':2,'flaxseed':3,'jamun':4,'dates':1,'ajwain':1,'nigella':1,'sesame':0}
REJECT_OLD_COVER = ['lemongrass','rosemary','cumin','clove','spinach','peppermint','fennel']  # micrographs, drawings, diseased leaf, lab shots
found = json.load(open(os.path.join(ROOT, "tools", "candidates", "found.json"), encoding="utf-8"))
herbs = json.load(open(PATH, encoding="utf-8"))
for h in herbs:
    i = PICKS.get(h["id"])
    if i is None:
        continue
    name = "%s_c.webp" % h["id"]
    if any(p["file"].endswith(name) for p in h["photos"]):
        continue
    if h["id"] in REJECT_OLD_COVER and h["photos"]:
        h["photos"] = h["photos"][1:]
    c = found[h["id"]][i]
    shutil.copyfile(os.path.join(ROOT, "tools", "candidates", "%s_%d.webp" % (h["id"], i)), os.path.join(ROOT, "app", "assets", "herbs", name))
    h["photos"].insert(0, {"file": "assets/herbs/" + name, "label": c["label"], "credit": c["credit"], "licence": c["licence"], "source": c["source"], "provider": c["provider"]})
    h["photos"] = h["photos"][:4]
json.dump(herbs, open(PATH, "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
print("covers applied")
