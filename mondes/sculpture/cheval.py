"""Le cheval, en pâte : pieds à y = 0, tête vers -Z, un stud = une unité."""
import numpy as np
from formes import Pate, courbe

OEIL = (0.435, 6.62, -3.66)


def corps():
    p = Pate((-1.7, 0.1, -5.6), (1.7, 7.6, 3.2), 0.05)
    # tronc : poitrail, côtes, flanc remonté, croupe ronde
    p.chaine([(0, 3.95, -1.45, 0.98), (0, 3.86, -0.5, 1.1), (0, 3.95, 0.5, 1.04), (0, 4.1, 1.4, 1.0)], 0.3, 0.9)
    p.fondre(p.os((0.3, 4.2, 1.45), (0.36, 4.05, 2.05), 0.8, 0.7), 0.35)
    p.fondre(p.os((0, 4.75, -1.35), (0, 4.62, -0.4), 0.36, 0.2), 0.45)  # garrot
    p.fondre(p.os((0.32, 3.75, -2.0), (0.42, 3.3, -1.8), 0.52, 0.42), 0.35)  # poitrine en deux masses
    # épaules et bras
    p.fondre(p.os((0.48, 4.5, -1.15), (0.58, 3.45, -1.8), 0.5, 0.44), 0.3)
    p.fondre(p.os((0.6, 3.4, -1.7), (0.6, 2.95, -1.4), 0.42, 0.43), 0.3)
    p.chaine([(0.61, 3.0, -1.42, 0.43), (0.61, 2.4, -1.5, 0.33), (0.61, 1.78, -1.52, 0.25)], 0.2)
    p.fondre(p.oeuf((0.61, 1.68, -1.56), (0.235, 0.27, 0.255)), 0.14)  # genou
    p.chaine([(0.61, 1.5, -1.52, 0.2), (0.61, 0.85, -1.5, 0.185)], 0.12)
    p.fondre(p.oeuf((0.61, 0.72, -1.48), (0.215, 0.2, 0.235)), 0.12)  # boulet
    p.fondre(p.os((0.61, 0.7, -1.5), (0.61, 0.38, -1.62), 0.19, 0.24), 0.1)
    # cuisses, jambes et jarrets
    p.fondre(p.os((0.5, 4.15, 1.75), (0.66, 3.15, 1.45), 0.8, 0.52), 0.25)
    p.fondre(p.os((0.5, 4.0, 2.15), (0.62, 3.0, 2.0), 0.6, 0.4), 0.25)
    p.chaine([(0.66, 3.05, 1.55, 0.5), (0.64, 2.4, 1.95, 0.36), (0.62, 1.85, 2.28, 0.235)], 0.18)
    p.fondre(p.os((0.62, 2.02, 2.44), (0.62, 1.7, 2.34), 0.1, 0.18), 0.16)  # pointe du jarret
    p.chaine([(0.62, 1.7, 2.32, 0.23), (0.62, 0.9, 2.18, 0.195)], 0.12)
    p.fondre(p.oeuf((0.62, 0.74, 2.17), (0.22, 0.2, 0.24)), 0.12)
    p.fondre(p.os((0.62, 0.72, 2.15), (0.62, 0.38, 2.02), 0.195, 0.245), 0.1)
    # encolure : crête arrondie, gorge nette
    p.chaine([(0, 4.35, -1.65, 0.92), (0, 5.15, -2.15, 0.76), (0, 5.95, -2.62, 0.6), (0, 6.6, -3.02, 0.47)], 0.32, 0.62)
    p.chaine([(0, 5.05, -1.55, 0.3), (0, 6.0, -2.2, 0.3), (0, 6.75, -2.75, 0.28)], 0.25, 0.7)
    # tête : crâne, ganache, chanfrein, naseaux, lèvres
    p.fondre(p.oeuf((0, 6.72, -3.32), (0.46, 0.46, 0.55), rot=0.5), 0.2)
    p.fondre(p.oeuf((0.17, 6.32, -3.42), (0.24, 0.47, 0.5), rot=0.7), 0.14)
    p.chaine([(0, 6.6, -3.55, 0.43), (0, 6.15, -4.1, 0.35), (0, 5.82, -4.5, 0.305)], 0.2, 0.86)
    p.fondre(p.oeuf((0, 5.7, -4.62), (0.3, 0.3, 0.34), rot=0.75), 0.16)
    p.fondre(p.oeuf((0.15, 5.8, -4.79), (0.14, 0.16, 0.14)), 0.12)
    p.fondre(p.oeuf((OEIL[0] - 0.09, OEIL[1] + 0.1, OEIL[2] + 0.02), (0.13, 0.13, 0.24), rot=0.6), 0.1)  # arcade
    p.creuser(p.oeuf((OEIL[0] + 0.03, OEIL[1], OEIL[2]), (0.14, 0.135, 0.17), rot=0.5), 0.05)
    p.creuser(p.oeuf((0.2, 5.82, -4.93), (0.055, 0.1, 0.09), rot=-0.6), 0.04)  # naseaux
    p.creuser(p.os((0.34, 5.76, -4.2), (0.0, 5.5, -4.86), 0.01, 0.01), 0.05)  # bouche
    p.creuser(p.os((0.0, 3.9, -2.75), (0, 3.2, -2.45), 0.05, 0.05), 0.2)  # sillon du poitrail
    return p


def machoire():  # lèvre du bas et menton : s'ouvre et se ferme
    p = Pate((-0.5, 5.2, -5.0), (0.5, 6.5, -3.4), 0.03)
    p.chaine([(0, 6.15, -3.75, 0.2), (0, 5.62, -4.4, 0.19), (0, 5.52, -4.58, 0.16)], 0.08, 1.2)
    p.creuser(p.os((0.4, 5.68, -4.55), (0, 5.62, -4.8), 0.03, 0.03), 0.05)
    return p


def oreilles():
    p = Pate((-0.75, 6.8, -3.6), (0.75, 7.95, -2.7), 0.025)
    p.fondre(p.oeuf((0.29, 7.36, -3.12), (0.135, 0.42, 0.12)), 0.03)
    p.fondre(p.os((0.29, 7.45, -3.13), (0.27, 7.84, -3.17), 0.1, 0.015), 0.09)
    p.fondre(p.os((0.24, 6.95, -3.1), (0.27, 7.15, -3.12), 0.12, 0.1), 0.08)
    p.creuser(p.oeuf((0.3, 7.38, -3.26), (0.07, 0.27, 0.09)), 0.03)
    return p


def meches(p, liste, k):
    for pts, r0, r1, plat in liste:
        c = courbe(pts, 5)
        n = len(c) - 1
        for i in range(n):
            f = lambda t: (r0 + (r1 - r0) * t ** 1.6) * (0.75 + 0.25 * np.sin(np.pi * min(1, t * 1.6)))
            p.fondre(p.os(c[i], c[i + 1], f(i / n), f((i + 1) / n), plat, False), k)


def criniere():
    """Mèches posées sur la crête, tombant du côté droit ; quelques-unes passent à gauche."""
    p = Pate((-1.0, 4.2, -3.9), (1.25, 7.5, -0.7), 0.04)
    h = np.random.default_rng(7)
    crete = courbe([(0, 5.28, -1.32), (0, 5.95, -1.72), (0, 6.6, -2.25), (0, 7.05, -2.7), (0, 7.17, -3.05)], 6)
    l = []
    for i, t in enumerate(np.linspace(0.02, 0.98, 12)):
        c = crete[int(t * (len(crete) - 1))]
        w = np.interp(t, [0, 0.5, 1], [0.66, 0.54, 0.42])
        long = np.interp(t, [0, 0.3, 1], [0.75, 1.25, 1.15]) * h.uniform(0.85, 1.15)
        d = h.uniform(-0.08, 0.1)
        l.append(([(-0.1, c[1] - 0.05, c[2] + 0.02), (0.1, c[1] + 0.1, c[2]), (w * 0.85, c[1] - 0.22, c[2] - 0.03 + d),
                   (w + 0.09, c[1] - long * 0.65, c[2] + 0.06 + d), (w + 0.02, c[1] - long, c[2] + 0.22 + d)], 0.17, 0.03, 0.62))
    meches(p, l, 0.05)
    return p


def toupet():
    p = Pate((-0.5, 6.2, -4.3), (0.5, 7.6, -2.8), 0.03)
    meches(p, [
        ([(0, 7.12, -3.0), (0.02, 7.22, -3.3), (0.03, 6.98, -3.72), (0.05, 6.6, -4.02)], 0.15, 0.025, 1),
        ([(0.08, 7.1, -3.0), (0.14, 7.18, -3.28), (0.2, 6.95, -3.66), (0.2, 6.68, -3.9)], 0.12, 0.02, 1),
        ([(-0.08, 7.1, -3.0), (-0.12, 7.18, -3.28), (-0.15, 6.98, -3.66), (-0.13, 6.75, -3.9)], 0.12, 0.02, 1),
    ], 0.04)
    return p


def queue():
    p = Pate((-0.85, 0.5, 2.1), (0.85, 5.1, 4.3), 0.04)
    l = [([(0, 4.55, 2.4), (0, 4.62, 2.85), (0, 3.9, 3.25), (0, 2.6, 3.32), (0, 1.0, 3.55)], 0.3, 0.07, 1)]
    for i in range(9):
        a = i / 9 * 2 * np.pi
        x, z = 0.3 * np.cos(a), 0.24 * np.sin(a)
        bas = 0.8 + 0.55 * ((i * 4) % 9) / 9
        l.append(([(x * 0.25, 4.5, 2.45 + z * 0.25), (x * 0.5, 4.55, 2.88 + z * 0.5), (x * 1.1, 3.7, 3.28 + z),
                   (x * 1.45, 2.3, 3.36 + z * 1.4), (x * 1.1, bas, 3.68 + z)], 0.17, 0.03, 1))
    meches(p, l, 0.07)
    return p


def sabot(z):
    p = Pate((0.1, -0.05, z - 0.65), (1.1, 0.65, z + 0.55), 0.03)
    p.fondre(p.os((0.61, 0.44, z + 0.03), (0.61, 0.02, z - 0.07), 0.25, 0.37), 0.02)
    p.d = np.maximum(p.d, -p.y)  # semelle plate
    p.d = np.maximum(p.d, p.y - 0.46)
    return p


def moule(p, q):
    """Distance au corps `q`, relue dans le bloc plus fin `p` : ce qui s'y pose l'épouse."""
    from scipy.ndimage import map_coordinates

    c = [(v - b) / q.pas for v, b in zip((p.x, p.y, p.z), q.bas)]
    return map_coordinates(q.d, c, order=1, mode="nearest")


def doux(a, b, k=0.05):  # ce qui est commun aux deux, bords adoucis
    h = np.clip(0.5 - 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h + k * h * (1 - h)


def bande(p, c, n, demi):
    """Tranche d'épaisseur 2 × demi, passant par c, perpendiculaire à n."""
    n = np.array(n, float) / np.linalg.norm(n)
    return np.abs(p.x * n[0] + (p.y - c[1]) * n[1] + (p.z - c[2]) * n[2]) - demi


def tapis(q):
    p = Pate((-1.6, 3.2, -1.3), (1.6, 5.4, 1.15), 0.04)
    x = np.abs(p.x)
    zone = np.maximum(np.abs(p.z + 0.1) - 0.92 - 0.12 * (p.y - 4), 3.72 + 0.12 * (p.z + 0.1) ** 2 - p.y)
    p.d = doux(moule(p, q) - 0.1, zone, 0.08)
    p.d = np.maximum(p.d, -moule(p, q) - 0.06)
    return p


def selle(q):
    p = Pate((-1.65, 1.9, -1.2), (1.65, 5.9, 1.05), 0.035)
    m = moule(p, q)
    # quartiers, sangle, puis siège creusé entre le pommeau et le troussequin
    rond = np.sqrt(((p.z + 0.18) / 0.62) ** 2 + ((p.y - 4.55) / 0.98) ** 2) * 0.62 - 0.62
    p.d = doux(m - 0.17, rond, 0.06)
    p.fondre(doux(m - 0.13, np.maximum(np.abs(p.z + 0.35) - 0.11, p.y - 4.2), 0.04), 0.03)
    p.fondre(p.oeuf((0, 5.13, 0.02), (0.5, 0.17, 0.75)), 0.14)
    p.fondre(p.os((0, 5.42, 0.72), (0.36, 5.26, 0.58), 0.13, 0.11), 0.14)
    p.fondre(p.os((0, 5.5, -0.72), (0.2, 5.2, -0.62), 0.12, 0.13), 0.12)
    p.d = np.maximum(p.d, -m - 0.04)
    p.fondre(p.os((1.17, 4.5, -0.28), (1.26, 4.02, -0.3), 0.045, 0.045), 0.03)  # étrivière
    return p


def etriers():
    x, y = 1.26, 3.52
    p = Pate((x - 0.35, y - 0.25, -0.75), (x + 0.4, y + 0.7, 0.15), 0.025)
    for s in (-1, 1):
        p.chaine([(x, y + 0.5, -0.3, 0.035), (x, y + 0.33, -0.3 + s * 0.22, 0.035), (x, y, -0.3 + s * 0.26, 0.035)], 0.03, miroir=False)
    p.fondre(np.maximum(np.maximum(np.abs(p.y - y) - 0.035, np.abs(p.z + 0.3) - 0.28), np.abs(p.x - x) - 0.17), 0.02)
    return p


def bride(q):
    p = Pate((-0.75, 5.2, -5.1), (0.75, 7.4, -2.6), 0.03)
    m = moule(p, q)
    axe = (0, -0.63, -0.78)  # du front au bout du nez
    muserolle = bande(p, (0, 6.02, -4.22), axe, 0.055)
    frontal = np.maximum(bande(p, (0, 6.98, -3.45), (0, 0.55, -0.83), 0.045), 6.72 - p.y)
    montant = np.full(p.d.shape, 9.0)  # de la nuque à la muserolle, en passant derrière l'œil
    trace = [(6.98, -3.2), (6.55, -3.36), (6.3, -3.72), (6.02, -4.2)]
    for (ya, za), (yb, zb) in zip(trace, trace[1:]):
        t = np.clip(((p.y - ya) * (yb - ya) + (p.z - za) * (zb - za)) / ((yb - ya) ** 2 + (zb - za) ** 2), 0, 1)
        montant = np.minimum(montant, np.hypot(p.y - ya - (yb - ya) * t, p.z - za - (zb - za) * t) - 0.045)
    nuque = np.maximum(bande(p, (0, 6.8, -3.14), (0, 0.35, -0.94), 0.045), 6.2 - p.y)
    for z in (muserolle, frontal, montant, nuque):
        p.fondre(np.maximum(doux(m - 0.045, z, 0.02), -m - 0.04), 0.02)
    return p


def renes():
    p = Pate((-1.0, 5.0, -4.6), (1.0, 6.4, -0.5), 0.035)
    for s in (1, -1):
        c = courbe([(s * 0.33, 5.86, -4.2), (s * 0.62, 5.62, -3.2), (s * 0.68, 5.55, -2.2), (s * 0.42, 5.5, -1.35), (0, 5.36, -0.95)], 6)
        for a, b in zip(c, c[1:]):
            p.fondre(p.os(a, b, 0.035, 0.035, miroir=False), 0.01)
    return p
