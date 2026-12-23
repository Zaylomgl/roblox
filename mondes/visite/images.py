"""Images de la visite : lit une liste JSON sur l'entrée, écrit des WebP (Pillow).

Chaque élément : { "brut": fichier, "l": largeur, "h": hauteur, "mode": "RGB"|"RGBA", "cote": taille finale, "q": qualité, "sortie": fichier }
"""

import json
import sys

from PIL import Image

for t in json.load(sys.stdin):
    with open(t["brut"], "rb") as f:
        f.seek(t.get("debut", 0))
        im = Image.frombytes(t["mode"], (t["l"], t["h"]), f.read(t["l"] * t["h"] * len(t["mode"])))
    if t.get("cote", t["l"]) != t["l"]:
        im = im.resize((t["cote"], t["cote"]), Image.LANCZOS)
    im.save(t["sortie"], "WEBP", quality=t["q"], method=6, exact=True)
