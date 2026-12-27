#!/usr/bin/env python3
"""Photo des classements officiels Roblox (page Charts) + fiche de chaque jeu.

Sources (API publiques de roblox.com, celles qu'utilise le site) :
- https://apis.roblox.com/explore-api/v1/get-sorts        : classements par appareil
- https://games.roblox.com/v1/games?universeIds=...       : date de création, visites, favoris, joueurs
- https://games.roblox.com/v1/games/votes?universeIds=... : votes positifs / négatifs
Bibliothèque standard uniquement. Sortie : donnees/<horodatage>.json
"""
import datetime as dt
import json
import pathlib
import sys
import time
import urllib.parse
import urllib.request
import uuid

ICI = pathlib.Path(__file__).resolve().parent
DONNEES = ICI / "donnees"
APPAREILS = ["computer", "high_end_phone", "low_end_phone", "high_end_tablet", "console"]
PAYS = sys.argv[1:] or ["all"]


def lire(url, essais=4):
    for i in range(essais):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0", "Accept": "application/json"})
            with urllib.request.urlopen(req, timeout=40) as r:
                return json.loads(r.read())
        except Exception as e:  # noqa: BLE001
            derniere = e
            time.sleep(2 + 3 * i)
    raise RuntimeError(f"{url[:90]} : {derniere}")


def classements(appareil, pays):
    session = str(uuid.uuid4())
    base = f"https://apis.roblox.com/explore-api/v1/get-sorts?sessionId={session}&device={appareil}&country={pays}"
    sorts, jeton, pages = [], None, 0
    while pages < 12:
        url = base + (f"&sortsPageToken={urllib.parse.quote(jeton)}" if jeton else "")
        d = lire(url)
        sorts += [s for s in d.get("sorts", []) if s.get("contentType") == "Games"]
        jeton = d.get("nextSortsPageToken")
        pages += 1
        if not jeton:
            break
    return sorts


def main():
    DONNEES.mkdir(exist_ok=True)
    pris = dt.datetime.now(dt.timezone.utc)
    releves, ids = [], set()
    for pays in PAYS:
        for appareil in APPAREILS:
            try:
                sorts = classements(appareil, pays)
            except Exception as e:  # noqa: BLE001
                print("ECHEC", appareil, pays, e)
                continue
            for s in sorts:
                jeux = s.get("games", [])
                for g in jeux:
                    ids.add(g.get("universeId"))
                releves.append({"pays": pays, "appareil": appareil, "sortId": s.get("sortId"),
                                "nom": s.get("sortDisplayName"), "jeux": jeux})
            print(pays, appareil, len(sorts), "classements")
    ids = sorted(i for i in ids if i)
    fiches, votes = {}, {}
    for i in range(0, len(ids), 50):
        lot = ",".join(map(str, ids[i:i + 50]))
        for g in lire(f"https://games.roblox.com/v1/games?universeIds={lot}").get("data", []):
            fiches[str(g["id"])] = g
        for v in lire(f"https://games.roblox.com/v1/games/votes?universeIds={lot}").get("data", []):
            votes[str(v["id"])] = v
        time.sleep(0.4)
    sortie = DONNEES / (pris.strftime("%Y-%m-%dT%H%MZ") + "-" + "-".join(PAYS) + ".json")
    sortie.write_text(json.dumps({"pris": pris.isoformat(), "pays": PAYS, "releves": releves,
                                  "fiches": fiches, "votes": votes}, ensure_ascii=False))
    print("jeux uniques", len(ids), "fiches", len(fiches), "votes", len(votes), "->", sortie)


if __name__ == "__main__":
    main()
