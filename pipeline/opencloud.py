#!/usr/bin/env python3
"""
Roblox Open Cloud : boutique, publication de la place, tests dans le vrai moteur.

La clé API est lue dans la variable d'environnement ROBLOX_API_KEY : elle ne
doit jamais être écrite dans le repo. Les identifiants (publics) de
l'expérience sont dans pipeline/experience.json.

Usage :
    python3 pipeline/opencloud.py cle
        Vérifie la clé (active, non expirée) et ses droits.
    python3 pipeline/opencloud.py relier dinos https://www.roblox.com/games/123456/Nom
        Associe un jeu (de la Fabrique ou monde ouvert) à SON expérience Roblox : le lien
        de sa page, ou son placeId. À faire une fois par jeu : les autres commandes visent
        ensuite la bonne page.
    python3 pipeline/opencloud.py boutique [--jeu dinos]
        Crée sur Roblox les passes et produits de Configuration.luau dont l'id
        vaut 0 (nom, description, prix, mis en vente), puis écrit leur id dans
        Configuration.luau. Ne crée jamais de doublon : un objet du même nom
        déjà présent sur Roblox est réutilisé. Avec --jeu : dans l'expérience de
        ce jeu, avec les articles de son mode pour un monde (mondes/moteur/Boutique.luau),
        noms en anglais, identifiants écrits dans pipeline/experience.json.
    python3 pipeline/opencloud.py badges --jeu dinos
        Retrouve par leur nom les badges créés à la main sur le Creator Hub et écrit leurs
        identifiants dans pipeline/experience.json. N'en crée jamais : au-delà de cinq par
        jour et par jeu, un badge coûte des Robux.
    python3 pipeline/opencloud.py publier build/iles-celestes.rbxl [--brouillon]
        Publie la place (version « Published », visible des joueurs). Avec
        --brouillon : version « Saved », enregistrée mais PAS publiée, pour la
        tester dans le vrai moteur avant de la rendre visible. Un jeu sans expérience
        à lui ne peut pas être publié : il remplacerait Les Îles Célestes.
    python3 pipeline/opencloud.py tester [--version N] [--map iles-celestes]
        Lance pipeline/reel/tests.luau dans le vrai moteur Roblox (API « Luau
        Execution ») sur la version publiée, affiche les journaux et écrit
        reports/<map>-moteur-reel.md et .json. Un parcours de la Fabrique a ses tests
        (tests-parcours.luau), un monde ouvert les siens (tests-monde.luau).

Documentation officielle utilisée (lue le 31/10/2026) :
    https://create.roblox.com/docs/cloud/reference/features/game-passes.md
    https://create.roblox.com/docs/cloud/reference/features/developer-products.md
    https://create.roblox.com/docs/cloud/reference/features/places.md
    https://create.roblox.com/docs/cloud/guides/usage-place-publishing
    https://create.roblox.com/docs/cloud/reference/features/luau-execution.md

Bibliothèque standard uniquement (+ lune pour lire Configuration.luau).
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import os
import pathlib
import re
import subprocess
import sys
import time
import urllib.error
import urllib.request
import uuid

RACINE = pathlib.Path(__file__).resolve().parent.parent
EXPERIENCE = RACINE / "pipeline" / "experience.json"
CONFIGURATION = RACINE / "src" / "ReplicatedStorage" / "Partage" / "Configuration.luau"
TESTS_REELS = RACINE / "pipeline" / "reel" / "tests.luau"
TESTS_REELS_PARCOURS = RACINE / "pipeline" / "reel" / "tests-parcours.luau"
TESTS_REELS_MONDE = RACINE / "pipeline" / "reel" / "tests-monde.luau"
SCRIPT_JEU_PARCOURS = RACINE / "fabrique" / "gabarits" / "jeu.server.lua"
CATALOGUE_FABRIQUE = RACINE / "jeux" / "catalogue.json"
MONDES = RACINE / "mondes" / "definitions"
JEU_PAR_DEFAUT = "iles-celestes"  # le seul fichier qui va sur la page par défaut d'experience.json
TESTS_NOYAU = RACINE / "pipeline" / "tests" / "noyau.test.luau"
DERNIERE_PUBLICATION = RACINE / "build" / "derniere-publication.json"
RAPPORTS = RACINE / "reports"

API = "https://apis.roblox.com"
BADGES = "https://badges.roblox.com"  # liste publique des badges ; non essayée depuis ce dépôt

# Droits nécessaires (noms exacts renvoyés par api-keys/v1/introspect).
DROITS = {
    "game-pass": {"read", "write"},
    "developer-product": {"read", "write"},
    "universe-places": {"write"},
    "universe.place.luau-execution-session": {"read", "write"},
}


class ErreurApi(Exception):
    def __init__(self, code: int, texte: str):
        super().__init__(f"HTTP {code} : {texte[:800]}")
        self.code = code


def cle_api() -> str:
    cle = os.environ.get("ROBLOX_API_KEY", "").strip()
    if not cle:
        sys.exit("✖ Variable d'environnement ROBLOX_API_KEY absente.")
    return cle


def experience(jeu: str | None = None) -> dict:
    """Expérience Roblox d'un jeu : la sienne si elle existe, sinon celle par défaut."""
    exp = json.loads(EXPERIENCE.read_text())
    return (exp.get("jeux") or {}).get(jeu) or exp


def a_son_experience(jeu: str) -> bool:
    return jeu in (json.loads(EXPERIENCE.read_text()).get("jeux") or {})


def enregistrer_experience(jeu: str, champs: dict) -> None:
    exp = json.loads(EXPERIENCE.read_text())
    exp.setdefault("jeux", {}).setdefault(jeu, {}).update(champs)
    EXPERIENCE.write_text(json.dumps(exp, indent=2, ensure_ascii=False) + "\n")


def requete(
    methode: str,
    url: str,
    *,
    corps: bytes | None = None,
    type_contenu: str | None = None,
    json_corps: dict | None = None,
    rejouable: bool | None = None,
    avec_cle: bool = True,
):
    """Requête HTTP vers Open Cloud. Réessaie sur 429 (toujours) et sur 5xx (GET seulement,
    pour ne jamais créer deux fois le même objet)."""
    entetes = {"x-api-key": cle_api()} if avec_cle else {}
    if json_corps is not None:
        corps = json.dumps(json_corps).encode()
        type_contenu = "application/json"
    if type_contenu:
        entetes["Content-Type"] = type_contenu
    if rejouable is None:
        rejouable = methode == "GET"
    for essai in range(6):
        req = urllib.request.Request(url, data=corps, headers=entetes, method=methode)
        try:
            with urllib.request.urlopen(req, timeout=180) as reponse:
                donnees = reponse.read()
                return json.loads(donnees) if donnees.strip() else None
        except urllib.error.HTTPError as e:
            texte = e.read().decode(errors="replace")
            if essai < 5 and (e.code == 429 or (rejouable and e.code >= 500)):
                attente = 2 ** (essai + 1)
                print(f"  … HTTP {e.code}, nouvel essai dans {attente} s")
                time.sleep(attente)
                continue
            raise ErreurApi(e.code, texte) from None
    raise AssertionError("inatteignable")


def multipart(champs: dict[str, str]) -> tuple[bytes, str]:
    frontiere = uuid.uuid4().hex
    morceaux = []
    for nom, valeur in champs.items():
        morceaux.append(
            f'--{frontiere}\r\nContent-Disposition: form-data; name="{nom}"\r\n\r\n{valeur}\r\n'.encode()
        )
    morceaux.append(f"--{frontiere}--\r\n".encode())
    return b"".join(morceaux), f"multipart/form-data; boundary={frontiere}"


def lister(url: str, champ: str) -> list[dict]:
    elements, jeton = [], ""
    while True:
        separateur = "&" if "?" in url else "?"
        page = requete("GET", f"{url}{separateur}pageSize=50" + (f"&pageToken={jeton}" if jeton else ""))
        elements += page.get(champ) or []
        jeton = page.get("nextPageToken")
        if not jeton:
            return elements


def lire_configuration(jeu: str | None = None) -> dict:
    """Configuration de la boutique ; un monde ouvert a ses propres articles."""
    sortie = subprocess.run(
        ["lune", "run", "pipeline/configuration"] + ([jeu] if jeu and est_monde(jeu) else []),
        cwd=RACINE, capture_output=True, text=True, check=True,
    )
    config = json.loads(sortie.stdout)
    if jeu:
        # Les identifiants de Configuration.luau sont ceux de l'expérience par défaut.
        boutique = experience(jeu).get("boutique") or {}
        for section in ("PASSES", "PRODUITS"):
            for objet in config.get(section) or []:
                objet["id"] = int(boutique.get(objet["cle"]) or 0)
    return config


def ecrire_id(cle: str, nouvel_id: int) -> None:
    """Remplace `id = …` de l'objet `cle = "<cle>"` dans Configuration.luau."""
    texte = CONFIGURATION.read_text()
    motif = re.compile(r'(cle = "' + re.escape(cle) + r'",\s*id = )\d+')
    nouveau, n = motif.subn(lambda m: m.group(1) + str(nouvel_id), texte)
    if n != 1:
        sys.exit(f"✖ Impossible de trouver l'id de « {cle} » dans {CONFIGURATION} ({n} occurrence(s)).")
    CONFIGURATION.write_text(nouveau)


################################################################################ Commandes


def commande_cle(_args) -> int:
    infos = requete("POST", f"{API}/api-keys/v1/introspect", json_corps={"apiKey": cle_api()}, avec_cle=False)
    print(f"Clé « {infos.get('name')} » — active : {infos.get('enabled')}, expirée : {infos.get('expired')}")
    droits = {d["name"]: set(d.get("operations") or []) for d in infos.get("scopes") or []}
    univers = str(experience()["universeId"])
    manquants = []
    for nom, operations in DROITS.items():
        portee = next((d for d in infos.get("scopes") or [] if d["name"] == nom), None)
        ok = nom in droits and operations <= droits[nom]
        ok = ok and portee is not None and ("*" in portee.get("universeIds", []) or univers in portee["universeIds"])
        print(f"  {'✔' if ok else '✖'} {nom} : {', '.join(sorted(operations))}")
        if not ok:
            manquants.append(nom)
    if not infos.get("enabled") or infos.get("expired") or manquants:
        print("✖ Clé inutilisable pour le pipeline (droits manquants ou clé inactive).")
        return 1
    print("✔ Clé utilisable pour la boutique, la publication et les tests dans le vrai moteur.")
    return 0


def commande_relier(args) -> int:
    """Associe un jeu à son expérience, à partir du lien de sa page ou de son placeId."""
    if not est_jeu_fabrique(args.jeu) and not est_monde(args.jeu):
        sys.exit(f"✖ « {args.jeu} » n'est ni dans jeux/catalogue.json ni dans mondes/definitions/.")
    trouve = re.search(r"/games/(\d+)", args.lien) or re.fullmatch(r"(\d+)", args.lien.strip())
    if not trouve:
        sys.exit("✖ Lien non reconnu : attendu https://www.roblox.com/games/<numéro>/… ou le numéro seul.")
    place = int(trouve.group(1))
    exp = json.loads(EXPERIENCE.read_text())
    if place == int(exp["placeId"]):
        sys.exit("✖ Cette page est celle des Îles Célestes : créer une nouvelle expérience pour ce jeu.")
    for autre, infos in (exp.get("jeux") or {}).items():
        if autre != args.jeu and int(infos["placeId"]) == place:
            sys.exit(f"✖ Cette page est déjà celle de « {autre} ».")
    univers = requete("GET", f"{API}/universes/v1/places/{place}/universe", avec_cle=False)["universeId"]
    if not univers:
        sys.exit(f"✖ Roblox ne connaît pas la place {place}.")
    ancien = (exp.get("jeux") or {}).get(args.jeu) or {}
    meme = int(ancien.get("placeId") or 0) == place
    enregistrer_experience(
        args.jeu,
        {
            "universeId": int(univers),
            "placeId": place,
            "boutique": (ancien.get("boutique") or {}) if meme else {},
            "badges": (ancien.get("badges") or {}) if meme else {},
        },
    )
    print(f"✔ {args.jeu} → place {place}, univers {univers} (pipeline/experience.json)")
    print("  Reconstruire le jeu ensuite : sa boutique reste masquée tant qu'elle n'est pas créée.")
    return 0


def commande_boutique(args) -> int:
    if args.jeu and not a_son_experience(args.jeu):
        sys.exit(f"✖ « {args.jeu} » n'a pas encore son expérience : commande `relier` d'abord.")
    univers = experience(args.jeu)["universeId"]
    config = lire_configuration(args.jeu)
    url_passes = f"{API}/game-passes/v1/universes/{univers}/game-passes"
    url_produits = f"{API}/developer-products/v2/universes/{univers}/developer-products"
    sorte = {
        "pass": ("PASSES", f"{url_passes}/creator", "gamePasses", "gamePassId", url_passes),
        "produit": ("PRODUITS", f"{url_produits}/creator", "developerProducts", "productId", url_produits),
    }
    for genre, (section, url_liste, champ_liste, champ_id, url_creation) in sorte.items():
        existants = lister(url_liste, champ_liste)
        for objet in config.get(section) or []:
            # La fenêtre d'achat de Roblox montre ce nom à tout le monde : en anglais pour les
            # jeux à titre anglais. La page des Îles Célestes garde ses noms français.
            en = "En" if args.jeu else ""
            nom, ident = objet.get("nom" + en) or objet["nom"], int(objet.get("id") or 0)
            if ident != 0:
                trouve = next((e for e in existants if int(e[champ_id]) == ident), None)
                etat = "présent sur Roblox" if trouve else "INTROUVABLE sur Roblox (supprimé ? autre univers ?)"
                ancien = trouve.get("name") if trouve else None
                if args.jeu and ancien and ancien != nom:
                    etat += f", mais il s'y appelle « {ancien} » : corriger le nom sur le Creator Hub"
                print(f"  {'✔' if trouve else '✖'} {genre} « {nom} » (id {ident}) : {etat}")
                continue
            meme_nom = next((e for e in existants if e.get("name") == nom), None)
            if meme_nom:
                ident = int(meme_nom[champ_id])
                print(f"  ↺ {genre} « {nom} » existe déjà sur Roblox (id {ident}) : réutilisé")
            else:
                if not objet.get("prix"):
                    sys.exit(f"✖ {genre} « {nom} » : pas de `prix` dans Configuration.luau.")
                corps, type_contenu = multipart(
                    {
                        "name": nom,
                        "description": objet.get("description" + en) or objet.get("description", ""),
                        "price": str(int(objet["prix"])),
                        "isForSale": "true",
                    }
                )
                cree = requete("POST", url_creation, corps=corps, type_contenu=type_contenu)
                ident = int(cree[champ_id])
                print(
                    f"  + {genre} « {nom} » créé : id {ident}, en vente : {cree.get('isForSale')}, "
                    f"prix : {json.dumps(cree.get('priceInformation'), ensure_ascii=False)}"
                )
            if args.jeu:
                boutique = dict(experience(args.jeu).get("boutique") or {})
                boutique[objet["cle"]] = ident
                enregistrer_experience(args.jeu, {"boutique": boutique})
            else:
                ecrire_id(objet["cle"], ident)
    # Vérification : relire la configuration écrite.
    for section in ("PASSES", "PRODUITS"):
        for objet in lire_configuration(args.jeu).get(section) or []:
            if int(objet.get("id") or 0) == 0:
                print(f"✖ « {objet['nom']} » a toujours l'id 0")
                return 1
    fichier = EXPERIENCE if args.jeu else CONFIGURATION
    print(f"✔ Boutique à jour, identifiants écrits dans {fichier.relative_to(RACINE)}")
    return 0


def badges_publics(univers: int) -> list[dict]:
    """Badges visibles d'une expérience : { id, name, enabled }. Lecture publique, sans clé."""
    trouves, curseur = [], ""
    while True:
        url = f"{BADGES}/v1/universes/{univers}/badges?limit=100&sortOrder=Asc" + (f"&cursor={curseur}" if curseur else "")
        page = requete("GET", url, avec_cle=False) or {}
        trouves += page.get("data") or []
        curseur = page.get("nextPageCursor")
        if not curseur:
            return trouves


def commande_badges(args) -> int:
    """Relie les badges créés sur le Creator Hub à un monde, d'après leur nom. N'en crée jamais : cela peut coûter des Robux."""
    if not est_monde(args.jeu):
        sys.exit(f"✖ « {args.jeu} » n'est pas dans mondes/definitions/.")
    if not a_son_experience(args.jeu):
        sys.exit(f"✖ « {args.jeu} » n'a pas encore son expérience : commande `relier` d'abord.")
    crees = {b["name"].strip().casefold(): b for b in badges_publics(experience(args.jeu)["universeId"])}
    relies, manquants = {}, 0
    for voulu in lire_configuration(args.jeu)["BADGES_A_CREER"]:
        badge = crees.get(voulu["en"].casefold())
        if badge is None:
            manquants += 1
            print(f"  ✖ « {voulu['en']} » : à créer sur le Creator Hub ({voulu['detailEn']})")
            continue
        relies[voulu["cle"]] = int(badge["id"])
        etat = "" if badge.get("enabled", True) else " — désactivé sur le Creator Hub, donc jamais donné"
        print(f"  ✔ « {voulu['en']} » : id {badge['id']}{etat}")
    enregistrer_experience(args.jeu, {"badges": relies})
    print(f"✔ {len(relies)} badge(s) reliés (pipeline/experience.json). Reconstruire le jeu ensuite.")
    return 1 if manquants else 0


def commande_publier(args) -> int:
    fichier = pathlib.Path(args.fichier)
    if fichier.suffix not in (".rbxl", ".rbxlx"):
        sys.exit("✖ Fichier .rbxl ou .rbxlx attendu.")
    sur_la_page_par_defaut = fichier.stem != JEU_PAR_DEFAUT and not a_son_experience(fichier.stem)
    if not args.brouillon and sur_la_page_par_defaut:
        sys.exit(
            f"✖ « {fichier.stem} » n'a pas son expérience Roblox : le publier remplacerait Les Îles Célestes.\n"
            f"  Créer une expérience, puis : python3 pipeline/opencloud.py relier {fichier.stem} <lien de sa page>"
        )
    exp = experience(fichier.stem)
    type_contenu = "application/octet-stream" if fichier.suffix == ".rbxl" else "application/xml"
    type_version = "Saved" if args.brouillon else "Published"
    url = f"{API}/universes/v1/{exp['universeId']}/places/{exp['placeId']}/versions?versionType={type_version}"
    action = "Envoi en brouillon (non publié)" if args.brouillon else "Publication"
    print(f"▶ {action} de {fichier} ({fichier.stat().st_size / 1024:.0f} Ko) sur la place {exp['placeId']}")
    reponse = requete("POST", url, corps=fichier.read_bytes(), type_contenu=type_contenu)
    version = reponse.get("versionNumber") if isinstance(reponse, dict) else reponse
    if version is None:
        print(f"✖ Réponse inattendue : {reponse!r}")
        return 1
    DERNIERE_PUBLICATION.parent.mkdir(parents=True, exist_ok=True)
    DERNIERE_PUBLICATION.write_text(
        json.dumps(
            {
                "versionNumber": int(version),
                "fichier": str(fichier),
                "map": fichier.stem,
                "publiee": not args.brouillon,
                "date": dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds"),
            },
            indent=2,
        )
    )
    if args.brouillon:
        print(f"✔ Brouillon enregistré : version {version} (invisible des joueurs) — à tester avec `tester`")
        if sur_la_page_par_defaut:
            print(
                "  Ce brouillon est sur la page des Îles Célestes. Une fois l'essai fini, y remettre le bon jeu :\n"
                f"  python3 pipeline/opencloud.py publier build/{JEU_PAR_DEFAUT}.rbxl --brouillon"
            )
    else:
        print(f"✔ Publiée : version {version} — https://www.roblox.com/games/{exp['placeId']}")
    return 0


def assembler_script(map_nom: str, version: int | None = None) -> str:
    """Script de tests + chiffres attendus (rapport du validateur, version publiée) + tests du noyau.

    Un jeu de la Fabrique (présent dans jeux/catalogue.json) est testé avec
    pipeline/reel/tests-parcours.luau, un monde ouvert avec tests-monde.luau, les autres
    maps avec tests.luau.
    """
    fabrique, ouvert = est_jeu_fabrique(map_nom), est_monde(map_nom)
    script = (TESTS_REELS_PARCOURS if fabrique else TESTS_REELS_MONDE if ouvert else TESTS_REELS).read_text()
    rapport = RAPPORTS / f"{map_nom}.json"
    if rapport.exists():
        donnees = json.loads(rapport.read_text())
        stats, monde = donnees["statistiques"], donnees["monde"]
        champs = {k: stats[k] for k in ("pieces", "piecesNonAncrees", "lumieres", "emetteursParticules", "sons",
                                        "collectibles", "spawns")}
        champs["hauteurSaut"] = monde["hauteurSautTheorique"]
        champs["vitesseMarche"] = monde["vitesseMarche"]
        champs["fallenPartsDestroyHeight"] = monde["fallenPartsDestroyHeight"]
    else:
        champs = {}
    if version:
        champs["placeVersion"] = int(version)
    if fabrique or ouvert:
        champs["placeId"] = int(experience(map_nom)["placeId"])
        champs["nom"] = map_nom
    attendu = "{ " + ", ".join(f"{k} = {json.dumps(v)}" for k, v in champs.items()) + " }" if champs else "nil"
    noyau = re.sub(
        r'require\("\.\./\.\./src/ServerScriptService/Noyau/(\w+)"\)',
        r'require(game:GetService("ServerScriptService"):WaitForChild("Noyau"):WaitForChild("\1"))',
        TESTS_NOYAU.read_text(),
    )
    if "require(\"" in noyau:
        sys.exit("✖ noyau.test.luau contient un require non adaptable au vrai moteur.")
    lignes = []
    for ligne in script.splitlines():
        if "--@@ATTENDU@@" in ligne:
            lignes.append(f"local ATTENDU = {attendu}")
        elif "--@@SCRIPT_JEU@@" in ligne:
            lignes.append("local function scriptDeJeu()")
            lignes += ["\t" + l if l else l for l in SCRIPT_JEU_PARCOURS.read_text().splitlines()]
            lignes.append("end")
        elif "--@@TESTS_NOYAU@@" in ligne:
            lignes.append("local function testsNoyau()")
            lignes += ["\t" + l if l else l for l in noyau.splitlines()]
            lignes.append("end")
        else:
            lignes.append(ligne)
    return "\n".join(lignes) + "\n"


def est_monde(nom: str) -> bool:
    return re.fullmatch(r"[a-z0-9-]+", nom) is not None and (MONDES / f"{nom}.luau").exists()


def est_jeu_fabrique(map_nom: str) -> bool:
    if not CATALOGUE_FABRIQUE.exists():
        return False
    return any(jeu.get("nom") == map_nom for jeu in json.loads(CATALOGUE_FABRIQUE.read_text()))


def format_fabrique(map_nom: str) -> str | None:
    if not CATALOGUE_FABRIQUE.exists():
        return None
    return next((j["format"] for j in json.loads(CATALOGUE_FABRIQUE.read_text()) if j.get("nom") == map_nom), None)


def commande_tester(args) -> int:
    publication = json.loads(DERNIERE_PUBLICATION.read_text()) if DERNIERE_PUBLICATION.exists() else {}
    version = args.version or publication.get("versionNumber")
    map_nom = args.map or publication.get("map") or "iles-celestes"
    if format_fabrique(map_nom) == "evolution":
        sys.exit(
            "✖ Pas encore de tests dans le vrai moteur pour le format « +1 / évolution » : ceux des parcours\n"
            "  chercheraient des bornes et des reliques qui n'existent pas ici. À essayer dans Roblox Studio (JOUR-J.md)."
        )
    exp = experience(map_nom)
    script = assembler_script(map_nom, version)
    if len(script.encode()) > 4 * 1024 * 1024:
        sys.exit("✖ Script de test > 4 Mo (limite Luau Execution).")
    base = f"{API}/cloud/v2/universes/{exp['universeId']}/places/{exp['placeId']}"
    url = f"{base}/versions/{version}/luau-execution-session-tasks" if version else f"{base}/luau-execution-session-tasks"
    print(f"▶ Tests dans le vrai moteur Roblox — place {exp['placeId']}, version {version or 'la plus récente'}")
    tache = requete("POST", url, json_corps={"script": script, "timeout": "300s"}, rejouable=False)
    chemin = tache["path"]
    print(f"  tâche : {chemin}")
    debut = time.time()
    while tache.get("state") not in ("COMPLETE", "FAILED", "CANCELLED"):
        time.sleep(3)
        tache = requete("GET", f"{API}/cloud/v2/{chemin}")
        print(f"  … {tache.get('state')} ({time.time() - debut:.0f} s)")

    journaux = []
    for page in [requete("GET", f"{API}/cloud/v2/{chemin}/logs?maxPageSize=10000")]:
        for bloc in page.get("luauExecutionSessionTaskLogs") or []:
            journaux += bloc.get("messages") or []
    print("──── Journal du serveur Roblox")
    for ligne in journaux:
        print("  " + ligne)
    print("────")

    sortie = tache.get("output") or {}
    resultats = (sortie.get("results") or [None])[0] if isinstance(sortie, dict) else None
    rapport = {
        "date": dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds"),
        "placeId": exp["placeId"],
        "versionTestee": version,
        "map": map_nom,
        "tache": chemin,
        "etat": tache.get("state"),
        "erreur": tache.get("error"),
        "resultats": resultats,
        "journal": journaux,
    }
    RAPPORTS.mkdir(exist_ok=True)
    (RAPPORTS / f"{map_nom}-moteur-reel.json").write_text(json.dumps(rapport, indent=1, ensure_ascii=False) + "\n")
    ecrire_rapport_md(rapport, RAPPORTS / f"{map_nom}-moteur-reel.md")

    if tache.get("state") != "COMPLETE":
        print(f"✖ Tâche {tache.get('state')} : {json.dumps(tache.get('error'), ensure_ascii=False)}")
        return 1
    if not isinstance(resultats, dict):
        print(f"✖ Sortie inattendue : {json.dumps(sortie, ensure_ascii=False)[:1000]}")
        return 1
    print(
        f"{resultats.get('reussis')} réussi(s), {resultats.get('echoues')} échoué(s), "
        f"{resultats.get('ignores')} non vérifiable(s) dans cet environnement"
    )
    print(f"Rapport : reports/{map_nom}-moteur-reel.md")
    return 0 if resultats.get("echoues") == 0 else 1


def ecrire_rapport_md(rapport: dict, chemin: pathlib.Path) -> None:
    res = rapport.get("resultats") or {}
    symboles = {"ok": "✅", "echec": "❌", "ignore": "⚪"}
    lignes = [
        f"# Tests dans le vrai moteur Roblox — {rapport['map']}",
        "",
        f"- Date : {rapport['date']}",
        f"- Place : [{rapport['placeId']}](https://www.roblox.com/games/{rapport['placeId']}), "
        f"version testée : {rapport['versionTestee'] or 'la plus récente'}",
        f"- Tâche Luau Execution : `{rapport['tache']}` — état : **{rapport['etat']}**",
    ]
    if rapport.get("erreur"):
        lignes.append(f"- Erreur : `{json.dumps(rapport['erreur'], ensure_ascii=False)}`")
    if res:
        lignes += [
            f"- **{res.get('reussis')} réussi(s), {res.get('echoues')} échoué(s), "
            f"{res.get('ignores')} non vérifiable(s)** dans cet environnement",
            "",
            "| | Groupe | Test | Détail |",
            "|---|---|---|---|",
        ]
        for t in res.get("tests") or []:
            detail = str(t.get("detail") or "").replace("|", "\\|").replace("\n", " ")
            lignes.append(f"| {symboles.get(t.get('statut'), '?')} | {t.get('groupe')} | {t.get('nom')} | {detail} |")
        if res.get("mesures"):
            lignes += ["", "## Mesures dans le vrai moteur", "", "| Mesure | Valeur |", "|---|---|"]
            for k in sorted(res["mesures"]):
                lignes.append(f"| {k} | {res['mesures'][k]} |")
    lignes += [
        "",
        "---",
        "_Généré par `python3 pipeline/opencloud.py tester` (API Open Cloud « Luau Execution »). "
        "Dans cet environnement, d'après la documentation Roblox, la physique ne tourne pas et les scripts de la "
        "place ne démarrent pas d'eux-mêmes ; il n'y a pas de vrai joueur. Le parcours joueur complet reste couvert "
        "par les tests du moteur simulé (`pipeline/tests/integration.test.luau`, `pipeline/tests/fabrique.test.luau`)._",
    ]
    chemin.write_text("\n".join(lignes) + "\n")


def main() -> int:
    analyseur = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sous = analyseur.add_subparsers(dest="commande", required=True)
    sous.add_parser("cle").set_defaults(fonction=commande_cle)
    lien = sous.add_parser("relier")
    lien.add_argument("jeu")
    lien.add_argument("lien", help="lien de la page Roblox du jeu, ou son placeId")
    lien.set_defaults(fonction=commande_relier)
    b = sous.add_parser("boutique")
    b.add_argument("--jeu", help="jeu de la Fabrique ou monde relié à sa propre expérience")
    b.set_defaults(fonction=commande_boutique)
    g = sous.add_parser("badges")
    g.add_argument("--jeu", required=True, help="monde relié à sa propre expérience")
    g.set_defaults(fonction=commande_badges)
    p = sous.add_parser("publier")
    p.add_argument("fichier")
    p.add_argument("--brouillon", action="store_true", help="version Saved (non publiée)")
    p.set_defaults(fonction=commande_publier)
    t = sous.add_parser("tester")
    t.add_argument("--version", type=int)
    t.add_argument("--map")
    t.set_defaults(fonction=commande_tester)
    args = analyseur.parse_args()
    os.chdir(RACINE)
    try:
        return args.fonction(args)
    except ErreurApi as e:
        print(f"✖ Erreur de l'API Roblox : {e}")
        return 1


if __name__ == "__main__":
    sys.exit(main())
