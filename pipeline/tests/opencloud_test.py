"""Tests de pipeline/opencloud.py sans réseau ni clé : une expérience Roblox par jeu.

Lancés par ./pipeline/run.sh, ou seuls : python3 pipeline/tests/opencloud_test.py
"""

import argparse
import contextlib
import io
import json
import pathlib
import shutil
import sys
import tempfile
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
import opencloud  # noqa: E402

JEU, AUTRE = "tour-volcan", "tour-glace"


class UneExperienceParJeu(unittest.TestCase):
    def setUp(self):
        # Copie de travail : le vrai pipeline/experience.json n'est jamais touché.
        (opencloud.RACINE / "build").mkdir(exist_ok=True)  # absent d'une copie neuve
        self.dossier = pathlib.Path(tempfile.mkdtemp(dir=opencloud.RACINE / "build"))
        fichier = self.dossier / "experience.json"
        donnees = json.loads(opencloud.EXPERIENCE.read_text())
        donnees["jeux"] = {}
        fichier.write_text(json.dumps(donnees))
        self.anciens = (opencloud.EXPERIENCE, opencloud.requete, opencloud.lister, opencloud.DERNIERE_PUBLICATION)
        self.defaut = int(donnees["placeId"])
        self.appels = []
        opencloud.EXPERIENCE = fichier
        opencloud.DERNIERE_PUBLICATION = self.dossier / "publication.json"
        opencloud.requete = self.repondre
        opencloud.lister = lambda _url, _champ: []

    def tearDown(self):
        (opencloud.EXPERIENCE, opencloud.requete, opencloud.lister, opencloud.DERNIERE_PUBLICATION) = self.anciens
        shutil.rmtree(self.dossier)

    def repondre(self, methode, url, **_):
        self.appels.append((methode, url))
        if url.endswith("/universe"):
            return {"universeId": 555}
        n = 900 + len(self.appels)
        return {"gamePassId": n, "productId": n, "versionNumber": 3, "isForSale": True}

    def lancer(self, commande, **arguments):
        with contextlib.redirect_stdout(io.StringIO()):
            return commande(argparse.Namespace(**arguments))

    def relier(self, jeu=JEU, lien="https://www.roblox.com/games/42/Mon-Jeu?x=1"):
        return self.lancer(opencloud.commande_relier, jeu=jeu, lien=lien)

    def test_publier_un_jeu_sans_experience_est_refuse(self):
        place = self.dossier / f"{JEU}.rbxl"
        place.write_bytes(b"x")
        with self.assertRaisesRegex(SystemExit, "remplacerait Les Îles Célestes"):
            self.lancer(opencloud.commande_publier, fichier=str(place), brouillon=False)
        self.assertEqual(self.appels, [])
        self.relier()
        self.lancer(opencloud.commande_publier, fichier=str(place), brouillon=False)
        self.assertIn("/universes/v1/555/places/42/", self.appels[-1][1])

    def test_relier_refuse_une_page_deja_prise_ou_un_lien_faux(self):
        for lien in (str(self.defaut), "bonjour"):
            with self.assertRaises(SystemExit):
                self.relier(lien=lien)
        self.relier()
        with self.assertRaisesRegex(SystemExit, "déjà celle de"):
            self.relier(jeu=AUTRE)
        with self.assertRaises(SystemExit):
            self.relier(jeu="jeu-inconnu", lien="77")

    def test_boutique_d_un_jeu_ne_touche_pas_a_celle_des_iles_celestes(self):
        avant = opencloud.CONFIGURATION.read_text()
        with self.assertRaises(SystemExit):
            self.lancer(opencloud.commande_boutique, jeu=JEU)
        self.relier()
        # Le message final affiche un chemin relatif à la racine : le dossier de test y est.
        self.assertEqual(self.lancer(opencloud.commande_boutique, jeu=JEU), 0)
        self.assertEqual(opencloud.CONFIGURATION.read_text(), avant)
        self.assertEqual(len(opencloud.experience(JEU)["boutique"]), 3)
        crees = len(self.appels)
        opencloud.lister = lambda _url, champ: [
            {"gamePassId": i, "productId": i} for i in opencloud.experience(JEU)["boutique"].values()
        ]
        self.lancer(opencloud.commande_boutique, jeu=JEU)  # relancer ne crée pas de doublon
        self.assertEqual(len(self.appels), crees)

    def test_badges_relies_par_leur_nom_sans_jamais_en_creer(self):
        with self.assertRaisesRegex(SystemExit, "relier"):
            self.lancer(opencloud.commande_badges, jeu="dinos")
        self.relier(jeu="dinos")
        voulus = opencloud.lire_configuration("dinos")["BADGES_A_CREER"]
        self.assertEqual(len(voulus), 5)
        pages = [
            {"data": [{"id": 71, "name": voulus[0]["en"].upper()}, {"id": 9, "name": "Autre"}], "nextPageCursor": "x"},
            {"data": [{"id": 72, "name": voulus[1]["en"], "enabled": False}], "nextPageCursor": None},
        ]
        demandes = []
        opencloud.requete = lambda methode, url, **_: demandes.append((methode, url)) or pages[len(demandes) - 1]
        self.assertEqual(self.lancer(opencloud.commande_badges, jeu="dinos"), 1)  # il en manque trois
        self.assertEqual(opencloud.experience("dinos")["badges"], {voulus[0]["cle"]: 71, voulus[1]["cle"]: 72})
        self.assertEqual({m for m, _ in demandes}, {"GET"})
        self.assertIn("/universes/555/badges", demandes[0][1])
        self.assertIn("cursor=x", demandes[1][1])
        opencloud.requete = self.repondre
        self.relier(jeu="dinos")  # la même page : rien n'est oublié
        self.assertEqual(len(opencloud.experience("dinos")["badges"]), 2)

    def test_un_jeu_evolution_n_est_pas_teste_avec_les_tests_des_parcours(self):
        evolution = [j["nom"] for j in json.loads(opencloud.CATALOGUE_FABRIQUE.read_text()) if j["format"] == "evolution"]
        for nom in evolution:
            with self.assertRaisesRegex(SystemExit, "évolution"):
                self.lancer(opencloud.commande_tester, map=nom, version=1)
        self.assertEqual(self.appels, [])

    def publier(self, nom, brouillon=False):
        place = self.dossier / f"{nom}.rbxl"
        place.write_bytes(b"x")
        sortie = io.StringIO()
        with contextlib.redirect_stdout(sortie):
            opencloud.commande_publier(argparse.Namespace(fichier=str(place), brouillon=brouillon))
        return sortie.getvalue()

    def test_un_monde_ou_un_fichier_inconnu_ne_remplace_jamais_les_iles_celestes(self):
        for nom in ("dinos", "copie-de-travail"):
            with self.assertRaisesRegex(SystemExit, "remplacerait Les Îles Célestes"):
                self.publier(nom)
        self.assertEqual(self.appels, [])
        self.publier("iles-celestes")
        self.assertIn(f"/places/{self.defaut}/", self.appels[-1][1])
        self.relier(jeu="dinos")
        self.publier("dinos")
        self.assertIn("/universes/v1/555/places/42/", self.appels[-1][1])

    def test_un_brouillon_sur_la_page_par_defaut_rappelle_de_remettre_le_bon_jeu(self):
        self.assertIn("build/iles-celestes.rbxl --brouillon", self.publier("dinos", brouillon=True))
        self.assertNotIn("build/iles-celestes.rbxl", self.publier("iles-celestes", brouillon=True))

    def test_boutique_d_un_monde_cree_ses_propres_articles_en_anglais(self):
        corps = []
        vrai = opencloud.multipart
        opencloud.multipart = lambda champs: corps.append(champs) or vrai(champs)
        self.addCleanup(setattr, opencloud, "multipart", vrai)
        self.relier(jeu="mine")
        self.assertEqual(self.lancer(opencloud.commande_boutique, jeu="mine"), 0)
        noms = [c["name"] for c in corps]
        attendus = opencloud.lire_configuration("mine")
        self.assertEqual(noms, [a["nomEn"] for a in attendus["PASSES"] + attendus["PRODUITS"]])
        self.assertIn("Giant backpack", noms)
        self.assertEqual(len(opencloud.experience("mine")["boutique"]), len(noms))
        # Un article renommé dans le code est signalé : le montant est écrit dans son nom.
        ids = opencloud.experience("mine")["boutique"]
        opencloud.lister = lambda _url, _champ: [{"gamePassId": i, "productId": i, "name": "Ancien"} for i in ids.values()]
        sortie = io.StringIO()
        with contextlib.redirect_stdout(sortie):
            opencloud.commande_boutique(argparse.Namespace(jeu="mine"))
        self.assertIn("il s'y appelle « Ancien »", sortie.getvalue())

    def test_un_monde_est_teste_avec_ses_propres_controles(self):
        self.relier(jeu="dinos")
        script = opencloud.assembler_script("dinos", 12)
        self.assertNotIn("--@@ATTENDU@@\n", script)
        self.assertIn('nom = "dinos"', script)
        self.assertIn("placeVersion = 12", script)
        self.assertIn("placeId = 42", script)
        self.assertIn("SetMaterialColor", script)


if __name__ == "__main__":
    unittest.main()
