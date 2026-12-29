"""Propositions de Claude pour le Sunbloom Kirin : crinière en soleil et selle dense (28/12/2026).

Le Kirin est d'Astra (`astra/kirin.py`, mission D102). Face à l'image cible, ce qui manque le
plus est la couronne de flammes autour de la tête, puis la selle dense de feuilles nervurées
(`claude/NOTATION-KIRIN.md`). Ce script ne touche pas à son fichier : il appelle sa construction
telle quelle et ajoute, avec SES constructeurs (`Kirin.lame`, `Kirin.feuille`, `Kirin.ruban`) et
dans SES teintes :
  - après sa crinière, une couronne de trois rangs de flammes derrière les oreilles ;
  - après sa selle, un rang d'écailles claires entre deux de ses rangs et une nervure dorée
    sur chacune de ses écailles.
Les bois ne sont pas traités.

Ce sont des propositions à lui soumettre, pas une version retenue.

Lancer (module bpy, ou Blender sans fenêtre) :
    python3 claude/kirin_claude.py <dossier de sortie> [jeu] [brouillon]
"""

import os
import sys
from math import cos, pi, radians, sin

import bpy  # noqa: F401  (avant bmesh : dans le module Python, bmesh n'existe qu'après bpy)

sys.dont_write_bytecode = True
ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(ICI, "..", "astra"))
import kirin  # noqa: E402

V = kirin.V
presenter = kirin.presenter
# Dans le repère de la tête d'Astra : x de côté, d vers l'avant du visage, z vers le haut.
AVANT = (kirin.TETE @ V((0, -1, 0))).normalized()
CENTRE_Z = 8  # hauteur du centre de la couronne, au niveau des yeux

# Un rang : (nombre de feuilles, premier et dernier angle en degrés (0 = côté, 90 = dessus),
#            rayon d'attache, longueur, recul de l'attache (positif = vers l'arrière du crâne),
#            recul ajouté au milieu de la feuille, largeur,
#            teintes en alternance, décalage d'angle du rang, feuilles sautées en jeu).
RANGS = (
    (11, -30, 210, 66, 236, 30, 70, 62, ("ambre", "or", "soleil"), 0.5, (0, 2, 4, 6, 8, 10)),
    (13, -38, 218, 64, 190, 12, 56, 56, ("or", "ambre", "soleil"), 0.0, ()),
    (12, -28, 208, 60, 132, -6, 36, 46, ("miel", "soleil", "or"), 0.5, (1, 3, 5, 7, 9, 11)),
)


def _point(rayon, angle, recul):
    return kirin.tete(rayon * cos(angle), -recul, CENTRE_Z + rayon * sin(angle))


def couronne(k):
    """Trois rangs de flammes autour de la tête, la pointe enroulée vers le haut."""
    for rang, (nombre, debut, fin, attache, longueur, recul0, recul1, largeur, teintes, decalage, sautees) in enumerate(RANGS):
        for i in range(nombre):
            angle = radians(debut + (fin - debut) * (i + decalage * (i < nombre - 1)) / (nombre - 1))
            # Les flammes du dessus sont plus longues, celles du bas plus courtes (le cou est là).
            hauteur = max(0., sin(angle))
            l = longueur * (.78 + .34 * hauteur) * (1 + .07 * sin(2.3 * i + rang))
            sens = 1 if cos(angle) > 0 else -1  # la pointe s'enroule vers le dessus de la tête
            tour = .52 * sens * (1 - .50 * hauteur)
            trajet = [
                _point(attache, angle, recul0),
                _point(attache + .34 * l, angle + .12 * tour, recul0 + .55 * recul1),
                _point(attache + .72 * l, angle + .40 * tour, recul0 + recul1),
                _point(attache + .97 * l, angle + tour, recul0 + .55 * recul1),
            ]
            k.lame("Crinière", "crinière", teintes[i % len(teintes)], trajet, largeur * (.9 + .2 * hauteur),
                   AVANT, secondaire=i in sautees, ep=2.05)


# La selle d'Astra : quatre rangs d'écailles posées sur le tronc (abscisse de départ, angles).
RANGS_SELLE = (
    (.615, (-1.06, -.53, .02, .57, 1.10)),
    (.435, (-1.20, -.61, -.04, .52, 1.05)),
    (.265, (-.98, -.40, .17, .73)),
    (.135, (-.62, .04, .68)),
)


def _hauteur_ecaille(i, t):
    """Hauteur de la ligne médiane d'une écaille du rang i d'Astra (sa formule, pour v = 0)."""
    return -11 * (1 - t) ** 6 + i * 4.6 + 18 * sin(pi * t * .89) + 6 * t ** 3


def selle_dense(k):
    """Deuxième proposition : une selle plus dense. Un rang d'écailles claires glissé entre deux
    rangs d'Astra, et une nervure dorée sur chacune de ses écailles."""
    # Rangs intermédiaires, plus étroits et plus clairs, décalés d'une demi-écaille.
    for i in range(len(RANGS_SELLE) - 1):
        debut = (RANGS_SELLE[i][0] + RANGS_SELLE[i + 1][0]) / 2
        angles = RANGS_SELLE[i][1]
        for j in range(len(angles) - 1):
            a = (angles[j] + angles[j + 1]) / 2
            sens = 1 if a > 0 else -1

            def ecaille(t, v, a=a, sens=sens, debut=debut, i=i):
                angle = a + sens * .26 * t + v * (.014 + .27 * (1 - t ** 1.95) ** .90)
                h = -9 * (1 - t) ** 6 + (i + .5) * 4.6 + (9 + 4 * (1 - abs(v))) * sin(pi * t * .89) + 4 * t ** 3
                return kirin.tronc(debut + .20 * t, angle, h)

            k.feuille("Écaille de selle", "corps", ("jade", "olive", "sauge")[(i + j) % 3], ecaille,
                      secondaire=j % 2 == 1, bord="miel")
    # Nervures : un filet doré au milieu de chaque écaille d'Astra, juste au-dessus d'elle.
    for i, (debut, angles) in enumerate(RANGS_SELLE):
        for j, a in enumerate(angles):
            sens = 1 if a > 0 else -1
            longueur = .265 + .040 * (j % 3)
            trajet = []
            for t in (.10, .32, .54, .74, .90):
                angle = a + sens * .32 * t
                trajet.append(tuple(kirin.tronc(debut + longueur * t, angle, _hauteur_ecaille(i, t) + 2.2)))
            milieu = a + sens * .16
            k.ruban("Volute de jambe", "corps", "miel", trajet, 6.5, V((sin(milieu), 0, cos(milieu))),
                    ep=1.8, secondaire=i == 3 or j % 2 == 1)


_criniere_astra = kirin.criniere
_selle_astra = kirin.selle


def _criniere(k):
    _criniere_astra(k)
    couronne(k)


def _selle(k):
    _selle_astra(k)
    selle_dense(k)


def construire(jeu):
    """Le Kirin d'Astra, avec la couronne après sa crinière et la selle dense après sa selle."""
    kirin.criniere, kirin.selle = _criniere, _selle
    try:
        return kirin.construire(jeu)
    finally:
        kirin.criniere, kirin.selle = _criniere_astra, _selle_astra


if __name__ == "__main__":
    sortie, brouillon = presenter.arguments()
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    jeu = "jeu" in args[1:]
    os.makedirs(sortie, exist_ok=True)
    construire(jeu)
    triangles, isoles, replis, sol, appuis = kirin.controle()
    print("COURONNE", {"jeu": jeu, "triangles": triangles, "isoles": len(isoles), "replis": len(replis), "sol": sol, "appuis": appuis})
    presenter.tout(sortie, brouillon)
