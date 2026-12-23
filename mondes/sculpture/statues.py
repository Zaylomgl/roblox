"""Statues de pierre : lion gardien, tête de serpent à plumes, visage géant. Regard vers -Z, sol à y = 0."""
import numpy as np

from formes import Pate, courbe
from pierres import bruit, eclats, smax


def pave(p, c, t, r, miroir=False):
    """Boîte de demi-tailles t autour de c, arêtes arrondies de r."""
    x = np.abs(p.x) if miroir else p.x
    q = [np.abs(v - a) - b + r for v, a, b in zip((x, p.y, p.z), c, t)]
    return np.sqrt(sum(np.maximum(v, 0) ** 2 for v in q)) + np.minimum(np.maximum(np.maximum(q[0], q[1]), q[2]), 0) - r


def vieillir(p, graine, combien, rayon, force=0.02, sauf=None):
    p.d = p.d + force * bruit(p.x * 2, p.y * 2, p.z * 2, graine) + force * 0.4 * bruit(p.x * 6, p.y * 6, p.z * 6, graine)
    p.d = eclats(p, p.d, np.random.default_rng(graine), combien, rayon, rayon * 0.08, sauf)


def meche(p, a, b, r, k=0.03):
    """Boucle de crinière : une goutte, roulée au bout."""
    p.fondre(p.os(a, b, r, r * 0.55), k)
    p.fondre(p.oeuf(b, (r * 0.72,) * 3), 0.01)


def boucle(p, c, r):
    """Boucle ronde de crinière, à demi noyée, creusée d'un petit rond au milieu."""
    p.fondre(p.oeuf(c, (r, r, r)), 0.02)
    v = np.array(c) - np.array((0, 4.4, 0.1))
    v = v / np.linalg.norm(v)
    p.creuser(p.oeuf(tuple(np.array(c) + v * r * 1.02), (r * 0.36,) * 3), 0.05)


def lion():
    """Lion gardien des sanctuaires, assis sur son socle : 6.4 de haut."""
    p = Pate((-1.75, -0.15, -2.35), (1.75, 6.5, 2.35), 0.05)
    # corps
    p.fondre(p.oeuf((0, 2.25, 0.75), (0.98, 0.98, 1.0)), 0)
    p.fondre(p.oeuf((0, 3.15, -0.2), (0.88, 1.2, 0.82), rot=-0.25), 0.45)
    p.fondre(p.oeuf((0, 3.1, -0.75), (0.62, 0.75, 0.45)), 0.2)
    p.fondre(p.oeuf((0.82, 2.0, 0.55), (0.45, 0.8, 0.92)), 0.12)
    p.fondre(p.oeuf((0.92, 1.42, -0.2), (0.36, 0.27, 0.58)), 0.1)
    p.fondre(p.os((0.6, 3.0, -0.7), (0.62, 1.5, -1.1), 0.42, 0.31), 0.15)
    p.fondre(p.oeuf((0.62, 1.42, -1.32), (0.38, 0.29, 0.5)), 0.1)
    for x in (0.4, 0.62, 0.84):  # doigts
        p.fondre(p.os((x, 1.38, -1.62), (x, 1.34, -1.76), 0.15, 0.13), 0.02)
        p.fondre(p.os((x + 0.28, 1.36, -0.6), (x + 0.28, 1.32, -0.74), 0.14, 0.12), 0.02)
    # tête
    p.fondre(p.oeuf((0, 4.75, -0.75), (0.92, 0.86, 0.9)), 0.25)
    p.fondre(p.oeuf((0, 4.5, -1.5), (0.62, 0.42, 0.55)), 0.12)
    p.fondre(p.oeuf((0, 3.98, -1.32), (0.5, 0.26, 0.55), rot=0.25), 0.08)
    p.fondre(p.oeuf((0.27, 4.42, -1.9), (0.3, 0.24, 0.22)), 0.06)
    p.fondre(p.oeuf((0, 4.68, -1.98), (0.27, 0.18, 0.2)), 0.04)
    p.creuser(p.oeuf((0.14, 4.66, -2.16), (0.07, 0.06, 0.1)), 0.02)
    p.creuser(p.oeuf((0, 4.16, -1.85), (0.46, 0.12, 0.62), rot=0.12), 0.05)
    p.fondre(p.os((0.36, 4.28, -1.93), (0.36, 4.06, -1.9), 0.09, 0.03), 0.01)
    p.creuser(p.oeuf((0.44, 4.86, -1.52), (0.27, 0.2, 0.2)), 0.05)
    p.fondre(p.oeuf((0.43, 4.86, -1.42), (0.2, 0.17, 0.17)), 0.01)
    p.fondre(p.os((0.16, 5.08, -1.62), (0.74, 5.2, -1.32), 0.15, 0.12), 0.05)
    p.fondre(p.oeuf((0.82, 5.28, -0.72), (0.16, 0.34, 0.3), rot=0.4), 0.05)
    p.creuser(p.oeuf((0.95, 5.28, -0.82), (0.1, 0.2, 0.17), rot=0.4), 0.03)
    # crinière : une masse ronde, couverte de grosses boucles roulées, sur trois rangs
    p.fondre(p.oeuf((0, 4.6, -0.1), (1.0, 1.0, 0.72)), 0.15)
    p.fondre(p.oeuf((0, 3.75, -0.15), (0.92, 0.7, 0.75)), 0.15)
    for z, r, y, angles in (
        (-0.72, 0.98, 4.62, (-1.25, -0.72, -0.2, 0.3, 1.02, 1.5)),
        (-0.2, 1.08, 4.55, (-1.2, -0.72, -0.24, 0.24, 0.72, 1.2)),
        (0.3, 0.9, 4.5, (-1.3, -0.8, -0.3, 0.25, 0.8, 1.35)),
        (0.62, 0.42, 4.45, (-1.2, -0.1, 1.1)),
    ):
        for a in angles:
            boucle(p, (np.cos(a) * r, y + np.sin(a) * r, z), 0.3)
    for x, y, z in ((0.25, 3.55, -0.98), (0.66, 3.6, -0.72), (0.9, 3.62, -0.2), (0.62, 3.5, 0.42), (0.2, 3.62, 0.62)):
        boucle(p, (x, y, z), 0.28)
    # queue en flamme
    p.chaine(courbe([(0, 2.1, 1.55, 0.3), (0, 3.0, 1.78, 0.42), (0, 3.9, 1.5, 0.3), (0, 4.5, 1.65, 0.1)], 5), 0.05, 1.0)
    for y in (2.75, 3.3):
        p.fondre(p.os((0.15, y, 1.7), (0.55, y + 0.6, 1.55), 0.27, 0.1), 0.04)
    # socle mouluré
    p.fondre(pave(p, (0, 0.25, 0), (1.6, 0.25, 2.15), 0.05), 0.0)
    p.fondre(pave(p, (0, 0.62, 0), (1.35, 0.45, 1.9), 0.04), 0.02)
    p.fondre(pave(p, (0, 1.1, 0), (1.52, 0.13, 2.05), 0.05), 0.02)
    p.creuser(pave(p, (0, 0.68, -1.95), (1.0, 0.17, 0.12), 0.02), 0.01)
    p.creuser(pave(p, (1.38, 0.68, 0), (0.1, 0.17, 1.5), 0.02, True), 0.01)
    vieillir(p, 5, 14, 0.16, 0.012, p.y > 1.2)
    return p, None


def serpent():
    """Tête du serpent à plumes, gueule ouverte, au pied d'un escalier : 4.4 de large, 4.6 de haut."""
    p = Pate((-2.6, -0.2, -4.3), (2.6, 5.0, 2.6), 0.065)
    # cou et mâchoires, taillés dans des blocs
    p.fondre(smax(p.oeuf((0, 1.7, 1.4), (1.75, 2.1, 2.2)), pave(p, (0, 1.6, 0.9), (1.45, 1.6, 1.6), 0.25), 0.1), 0)
    p.fondre(smax(p.oeuf((0, 2.7, -1.1), (1.6, 1.15, 2.7), rot=0.06), pave(p, (0, 2.75, -1.2), (1.35, 0.85, 2.3), 0.3), 0.15), 0.2)
    p.fondre(smax(p.oeuf((0, 0.55, -0.9), (1.5, 0.75, 2.5)), pave(p, (0, 0.5, -1.0), (1.25, 0.5, 2.1), 0.2), 0.1), 0.15)
    p.creuser(p.oeuf((0, 1.55, -2.5), (1.35, 0.52, 2.0), rot=-0.08), 0.1)
    # lèvres, arcades et yeux, naseaux
    p.chaine(courbe([(0, 2.2, -3.45, 0.2), (0.85, 2.14, -3.05, 0.2), (1.25, 2.05, -1.9, 0.18), (1.3, 1.95, -0.7, 0.14)], 5), 0.06)
    p.chaine(courbe([(0, 0.98, -3.0, 0.16), (0.8, 0.98, -2.7, 0.16), (1.18, 1.0, -1.7, 0.15), (1.28, 1.2, -0.7, 0.12)], 5), 0.06)
    p.creuser(p.oeuf((1.22, 2.95, -1.1), (0.4, 0.44, 0.55)), 0.06)
    p.fondre(p.oeuf((1.12, 2.93, -1.1), (0.34, 0.34, 0.42)), 0.01)
    p.chaine(courbe([(1.0, 3.25, -1.95, 0.16), (1.35, 3.5, -1.2, 0.26), (1.3, 3.35, -0.4, 0.2), (1.35, 3.0, -0.2, 0.1)], 5), 0.06)
    p.fondre(p.oeuf((0.5, 3.15, -3.0), (0.36, 0.34, 0.42)), 0.08)
    p.creuser(p.oeuf((0.56, 3.12, -3.42), (0.14, 0.14, 0.16)), 0.04)
    for k in range(3):  # écailles du front
        p.fondre(p.oeuf((0, 3.55 + 0.06 * k, -2.3 + 0.65 * k), (0.42, 0.2, 0.42)), 0.02)
    # crocs et langue fourchue
    p.fondre(p.os((0.72, 2.1, -3.0), (0.74, 1.35, -3.12), 0.2, 0.05), 0.02)
    for z in (-2.45, -1.95, -1.45):
        p.fondre(p.os((1.12, 2.05, z), (1.12, 1.68, z - 0.05), 0.15, 0.05), 0.02)
    p.chaine(courbe([(0, 1.05, -1.2, 0.3), (0, 1.12, -2.6, 0.3), (0, 0.8, -3.5, 0.24)], 5), 0.04, 1.0)
    p.fondre(p.os((0.05, 0.75, -3.4), (0.36, 0.34, -3.95), 0.22, 0.13), 0.04)
    # collerette de plumes
    for rang, (z, r, l) in enumerate([(0.35, 1.75, 0.75), (0.95, 1.7, 0.95)]):
        for k in range(6):
            a = -0.35 + (k + 0.5 * rang) * 1.92 / 5
            c, s = np.cos(a), np.sin(a)
            if c < 0:
                continue
            p.fondre(p.os((c * r * 0.72, 1.7 + s * r * 0.8, z), (c * (r + l * 0.6), 1.7 + s * (r + l), z + 0.35), 0.4, 0.22, 0.55, axe=2), 0.015)
    p.d = np.maximum(p.d, -p.y)
    vieillir(p, 8, 14, 0.22, 0.016, p.z < 0)
    return p, None


def geant():
    """Visage colossal d'une cité oubliée, enfoncé dans le sol : 13 de haut, 8 de large."""
    p = Pate((-5.0, -0.6, -5.4), (5.0, 13.6, 4.8), 0.13)
    p.fondre(p.oeuf((0, 6.4, 0), (3.9, 5.9, 3.9)), 0)
    p.fondre(p.oeuf((0, 3.0, -0.9), (2.7, 2.6, 2.8)), 0.8)
    p.fondre(p.oeuf((0, 1.3, 0.3), (2.5, 2.6, 2.6)), 0.6)
    p.d = smax(p.d, -(p.z + 3.75 - 0.05 * np.abs(p.x) ** 2), 0.5)  # visage aplati, comme taillé dans un bloc
    # arcades, yeux clos, nez, bouche, menton
    p.chaine(courbe([(0.35, 7.7, -3.75, 0.3), (1.3, 8.15, -3.65, 0.42), (2.5, 7.85, -3.0, 0.34), (3.2, 7.2, -2.1, 0.2)], 5), 0.3)
    p.creuser(p.oeuf((1.55, 6.95, -3.95), (1.05, 0.6, 0.62)), 0.35)
    p.fondre(p.oeuf((1.52, 6.9, -3.2), (0.95, 0.52, 0.55)), 0.08)
    p.creuser(p.os((0.72, 6.72, -3.75), (2.35, 6.75, -3.3), 0.09, 0.09), 0.05)
    p.fondre(p.os((0, 7.6, -3.75), (0, 5.25, -4.5), 0.4, 0.62), 0.25)
    p.fondre(p.oeuf((0.55, 5.05, -4.15), (0.45, 0.38, 0.5)), 0.12)
    p.creuser(p.oeuf((0.42, 4.78, -4.55), (0.2, 0.14, 0.25)), 0.05)
    p.chaine(courbe([(0, 3.98, -4.12, 0.33), (0.7, 4.05, -4.0, 0.3), (1.5, 3.95, -3.45, 0.14)], 5), 0.08)
    p.chaine(courbe([(0, 3.42, -4.08, 0.38), (0.6, 3.45, -3.95, 0.34), (1.45, 3.8, -3.45, 0.12)], 5), 0.08)
    p.fondre(p.oeuf((0, 2.1, -3.3), (1.0, 0.7, 0.75)), 0.4)
    p.fondre(p.oeuf((2.2, 5.0, -2.7), (1.0, 1.1, 0.8)), 0.6)
    # longues oreilles et leurs disques
    p.fondre(p.oeuf((3.95, 6.6, -0.3), (0.42, 1.4, 0.95)), 0.2)
    p.creuser(p.oeuf((4.35, 6.8, -0.45), (0.25, 0.9, 0.5)), 0.12)
    p.fondre(p.os((3.95, 5.2, -0.4), (3.8, 3.9, -0.5), 0.4, 0.45), 0.15)
    p.fondre(p.os((3.6, 3.55, -0.5), (4.35, 3.55, -0.5), 0.72, 0.72), 0.04)
    p.creuser(p.oeuf((4.95, 3.55, -0.5), (0.35, 0.36, 0.36)), 0.05)
    # diadème : bandeau, perles et grande plaque
    rayon = np.sqrt((p.x / 4.0) ** 2 + ((p.z + 0.05) / 4.05) ** 2)
    p.fondre(smax((rayon - 1) * 3.9, np.abs(p.y - 9.35) - 0.55, 0.08), 0.05)
    for a in np.linspace(0, 1.55, 6):
        c = (np.sin(a) * 4.0, 9.35, -np.cos(a) * 4.05)
        p.fondre(p.oeuf(c, (0.36, 0.36, 0.36)), 0.02)
    p.fondre(pave(p, (0, 10.3, -3.55), (0.95, 1.25, 0.45), 0.12), 0.05)
    p.creuser(pave(p, (0, 10.3, -4.0), (0.6, 0.85, 0.14), 0.05), 0.03)
    p.fondre(p.oeuf((0, 10.3, -3.9), (0.42, 0.55, 0.25)), 0.02)
    p.fondre(smax(np.sqrt(p.x ** 2 + p.z ** 2) - 3.3 + (p.y - 9.6) * 0.35, np.abs(p.y - 10.3) - 0.95, 0.2), 0.1)
    # chignon à étages
    for y, r in ((11.6, 2.3), (12.45, 1.6)):
        p.fondre(smax(np.sqrt(p.x ** 2 + p.z ** 2) - r, np.abs(p.y - y) - 0.42, 0.2), 0.08)
    p.fondre(p.oeuf((0, 13.0, 0), (0.75, 0.5, 0.75)), 0.05)
    # usé, un coin de la coiffe tombé
    n = np.array([0.72, 0.62, -0.2]) / np.linalg.norm([0.72, 0.62, -0.2])
    coin = p.x * n[0] + p.y * n[1] + p.z * n[2] - 8.75
    p.d = smax(p.d, coin + 0.25 * bruit(p.x * 0.9, p.y * 0.9, p.z * 0.9, 9), 0.08)
    vieillir(p, 13, 26, 0.55, 0.04, (p.z < -1.8) & (p.y < 8.6))
    return p, None


def dauphin():
    """Dauphin de fontaine, tête en bas, la queue porte la vasque : 5.4 de haut, sol à y = 0.

    Trois autour d'un axe (x = z = 0), museau vers -Z."""
    p = Pate((-1.9, -0.15, -4.7), (1.9, 6.0, 0.5), 0.05)
    corps = courbe([(0, 1.55, -3.3, 0.5), (0, 1.75, -2.65, 0.8), (0, 2.2, -1.85, 0.86), (0, 3.0, -1.25, 0.72), (0, 3.95, -1.1, 0.48),
                    (0, 4.75, -1.4, 0.29), (0, 5.2, -1.95, 0.2)], 6)
    p.chaine(corps, 0.12, 0.92)
    p.fondre(p.oeuf((0, 1.85, -3.25), (0.56, 0.5, 0.55)), 0.15)  # front bombé
    # bec entrouvert, en bouton rond
    p.fondre(p.os((0, 1.46, -3.5), (0, 1.4, -4.3), 0.36, 0.2, 1.25), 0.16)
    p.fondre(p.os((0, 1.12, -3.4), (0, 0.98, -4.05), 0.28, 0.16, 1.25), 0.1)
    p.creuser(p.os((0, 1.24, -3.7), (0, 1.17, -4.6), 0.05, 0.12, 3.0), 0.04)
    # œil bombé dans son creux
    p.creuser(p.oeuf((0.72, 1.7, -3.15), (0.22, 0.24, 0.3)), 0.08)
    p.fondre(p.oeuf((0.52, 1.7, -3.15), (0.14, 0.15, 0.18)), 0.02)

    def lame(points, plat, axe, k):  # nageoire : une lame mince
        for a, b in zip(points, points[1:]):
            p.fondre(p.os(a[:3], b[:3], a[3], b[3], plat, axe=axe), k)

    # aileron du dos en faucille, nageoires, queue en croissant
    lame(courbe([(0, 2.85, -1.75, 0.62), (0, 3.4, -2.2, 0.46), (0, 3.95, -2.42, 0.26), (0, 4.35, -2.35, 0.1)], 5), 0.28, 0, 0.08)
    lame(courbe([(0.62, 1.85, -2.3, 0.46), (1.1, 1.4, -2.05, 0.4), (1.5, 1.05, -1.6, 0.14)], 5), 0.34, 1, 0.08)
    lame(courbe([(0, 5.25, -2.0, 0.42), (0.5, 5.4, -2.15, 0.5), (1.05, 5.45, -1.95, 0.42), (1.6, 5.4, -1.45, 0.12)], 6), 0.3, 1, 0.06)
    # la vague qui le porte, roulée de chaque côté
    p.fondre(p.oeuf((0, 0.3, -1.6), (1.1, 0.95, 1.45)), 0.12)
    for z, r in ((-2.75, 1.0), (-1.55, 1.12), (-0.55, 0.9)):
        volute = [(0.55, 0.15, 0.5), (1.0, 0.55, 0.36), (1.38, 0.72, 0.26), (1.6, 0.5, 0.18), (1.42, 0.3, 0.13), (1.28, 0.42, 0.09)]
        lame(courbe([(x * r, y * r, z + 0.25 * x, e * r) for x, y, e in volute], 5), 1.5, 2, 0.04)
    p.d = np.maximum(p.d, -p.y)
    vieillir(p, 21, 0, 0.1, 0.008)
    return p, None


STATUES = {
    "lion": (lion, (3900, 420), 0.35),
    "serpent": (serpent, (2600, 380), 0.45),
    "dauphin": (dauphin, (1250, 260), 0.35),
    "geant": (geant, (3000, 460), 0.9),
}
