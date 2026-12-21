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

    def test_un_jeu_evolution_n_est_pas_teste_avec_les_tests_des_parcours(self):
        evolution = [j["nom"] for j in json.loads(opencloud.CATALOGUE_FABRIQUE.read_text()) if j["format"] == "evolution"]
        for nom in evolution:
            with self.assertRaisesRegex(SystemExit, "évolution"):
                self.lancer(opencloud.commande_tester, map=nom, version=1)
        self.assertEqual(self.appels, [])


if __name__ == "__main__":
    unittest.main()
