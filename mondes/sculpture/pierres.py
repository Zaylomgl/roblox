"""Formes de pierre : rochers cassés, menhirs gravés, blocs et poutres taillés.

Chaque forme rend (pâte, creux) : `creux` est ce qui brille au fond de la gravure, ou None.
Repère du jeu : sol à y = 0 pour les menhirs et les blocs, centre pour les rochers.
"""
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates

from formes import Pate


def bruit(x, y, z, graine):
    """Relief doux et irrégulier, entre -1 et 1, une bosse par unité."""
    g = np.random.default_rng(graine).uniform(-1, 1, (16, 16, 16)).astype(np.float32)
    c = []
    for v in (x, y, z):
        i = np.floor(v)
        f = v - i
        c.append((i + f * f * (3 - 2 * f)) % 16)
    return map_coordinates(g, c, order=1, mode="grid-wrap")


def smax(a, b, k):
    """Le plus grand des deux, arête adoucie sur une largeur k."""
    h = np.clip(0.5 + 0.5 * (a - b) / k, 0, 1)
    return b + (a - b) * h + k * h * (1 - h)


def cassures(p, plans, al, k, marche, rugueux):
    """Matière restée entre des plans de cassure. Un plan sur trois casse en marches d'escalier."""
    d = np.full(p.x.shape, -9.0, np.float32)
    for i, (n, recul) in enumerate(plans):
        n = np.array(n, float) / np.linalg.norm(n)
        u = np.cross(n, [0.31, 1, 0.17])
        u /= np.linalg.norm(u)
        v = np.cross(n, u)
        a = p.x * u[0] + p.y * u[1] + p.z * u[2]
        b = p.x * v[0] + p.y * v[1] + p.z * v[2]
        dist = p.x * n[0] + p.y * n[1] + p.z * n[2] - recul
        dist = dist + rugueux * bruit(a * 2.2 + i, b * 2.2, dist * 0 + i, i + 3) * 0.6
        if marche and i % 3 != 2:
            pente = al.uniform(-0.5, 0.5)
            cran = np.floor((b + a * pente) * al.uniform(1.4, 2.2) + bruit(a * 1.3, b * 0.3, dist * 0, i + 40) * 0.35 + al.uniform(0, 1))
            hauteur = np.random.default_rng(i + 7).uniform(0, marche, 64)
            dist = dist + hauteur[cran.astype(int) % 64]
        d = smax(d, dist, k)
    return d


def eclats(p, d, al, combien, rayon, k, sauf=None):
    """Arêtes ébréchées : une petite cassure plate, tournée vers le dehors, là où la pierre est vive.

    `sauf` : là où rien ne casse (un visage)."""
    flou = gaussian_filter(d, rayon * 0.5 / p.pas)
    vif = np.where(np.abs(d) < p.pas, flou - d, -9.0)  # une arête s'éloigne vite de sa version adoucie
    if sauf is not None:
        vif[sauf] = -9.0
    bords = np.argwhere(vif > np.quantile(vif[vif > -9], 0.93))
    pente = np.gradient(flou, p.pas)
    for _ in range(combien):
        i, j, l = bords[al.integers(len(bords))]
        c = np.array([p.x[i, j, l], p.y[i, j, l], p.z[i, j, l]])
        r = rayon * al.uniform(0.5, 1.4)
        n = np.array([g[i, j, l] for g in pente]) + al.normal(size=3) * 0.15
        n /= np.linalg.norm(n)
        q = (p.x - c[0]) * n[0] + (p.y - c[1]) * n[1] + (p.z - c[2]) * n[2]
        loin = np.sqrt((p.x - c[0]) ** 2 + (p.y - c[1]) ** 2 + (p.z - c[2]) ** 2)
        d = smax(d, np.minimum(q + r * 0.34, r * 1.9 - loin), k)
    return d


def rocher(graine, haut=1.0):
    """Rayon 1. Couches de roche penchées : deux faces se répondent, les autres cassent en marches."""
    al = np.random.default_rng(graine)
    p = Pate((-1.7, -1.35, -1.6), (1.7, 1.6, 1.6), 0.035)
    lit = np.array([al.uniform(-0.45, 0.45), 1, al.uniform(-0.45, 0.45)])
    plans = [(lit, 0.74 * haut), (-lit, 0.66 * haut)]
    depart = al.uniform(0, 6.28)
    for i in range(6):
        a = depart + i * 6.28 / 6 + al.uniform(-0.35, 0.35)
        plans.append(((np.cos(a), al.uniform(-0.1, 0.5), np.sin(a)), al.uniform(0.74, 1.02)))
    for i in range(4):
        a = depart + i * 1.57 + al.uniform(-0.5, 0.5)
        plans.append(((np.cos(a) * 0.8, al.uniform(0.6, 1.0), np.sin(a) * 0.8), al.uniform(0.7, 0.9) * (0.55 + 0.45 * haut)))
    d = cassures(p, plans, al, 0.022, 0.2, 0.05)
    # un second bloc fendu, plus petit, tombé contre le premier
    a = al.uniform(0, 6.28)
    c = np.array([np.cos(a) * 0.86, -0.3 * haut, np.sin(a) * 0.86])
    x, y, z = p.x, p.y, p.z
    p.x, p.y, p.z = x - c[0], y - c[1], z - c[2]
    petits = [((np.cos(i * 1.1 + a), al.uniform(-0.3, 0.6), np.sin(i * 1.1 + a)), al.uniform(0.34, 0.5)) for i in range(6)]
    petits += [((0.2, 1, -0.2), 0.36), ((0, -1, 0), 0.5)]
    e = cassures(p, petits, al, 0.02, 0.09, 0.03)
    p.x, p.y, p.z = x, y, z
    d = np.minimum(d, e)
    d = eclats(p, d, al, 14, 0.2, 0.015)
    p.d = gaussian_filter(d, 0.9) + 0.016 * bruit(x * 6, y * 6, z * 6, graine)
    return p, None


# Signes gravés, tracés dans le plan (x, y) autour de 0 : lignes d'épaisseur 0.13.
def spirale(x, y):
    r, a = np.hypot(x, y), np.arctan2(y, x)
    tour = r / 0.42 - a / 6.2832
    d = np.abs(tour - np.round(tour)) * 0.42
    return np.where((np.round(tour) * 0.42 + a / 6.2832 * 0.42 < 1.16) & (r < 1.2), d, 9.0)


def soleil(x, y):
    r, a = np.hypot(x, y), np.arctan2(y, x)
    d = np.minimum(np.abs(r - 0.62), np.where(r < 0.3, 0.06, 9.0))
    q = (a / 6.2832 * 8) % 1 - 0.5
    return np.minimum(d, np.where((r > 0.84) & (r < 1.3), np.abs(np.sin(q * 6.2832 / 8)) * r, 9.0))


def vagues(x, y):
    d = np.full(x.shape, 9.0)
    for k in range(4):
        d = np.minimum(d, np.abs(y - (k - 1.5) * 0.6 - 0.2 * np.abs((x * 1.6) % 1 * 2 - 1) + 0.1) * 0.85)
    return np.where(np.abs(x) < 0.95, d, 9.0)


def lune(x, y):
    dehors = np.abs(np.hypot(x, y) - 1.05)
    dedans = np.abs(np.hypot(x - 0.42, y - 0.1) - 0.78)
    d = np.minimum(np.where(np.hypot(x - 0.42, y - 0.1) > 0.74, dehors, 9.0), np.where(np.hypot(x, y) < 1.1, dedans, 9.0))
    return np.minimum(d, np.where(np.hypot(x - 0.46, y - 0.1) < 0.2, 0.05, 9.0))


SIGNES_GRAVES = [spirale, soleil, vagues, lune]


def menhir(graine, signe):
    """Demi-largeur 2.2, demi-épaisseur 1.3, haut de 11 ; gravé devant (+Z), à mi-hauteur."""
    al = np.random.default_rng(graine)
    p = Pate((-2.9, -1.0, -2.1), (2.9, 11.5, 2.1), 0.085)
    pointe = al.uniform(-0.5, 0.5)
    plans = [
        ((0.03, 0.02, 1), 1.12), ((al.uniform(-0.1, 0.1), 0.06, -1), 1.15),
        ((1, 0.1 + al.uniform(0, 0.08), 0.1), 2.35), ((-1, 0.1 + al.uniform(0, 0.08), -0.1), 2.35),
        ((0.75, 0.05, 0.7), 2.2), ((-0.75, 0.05, 0.7), 2.2), ((0.7, 0.05, -0.7), 2.1), ((-0.7, 0.05, -0.7), 2.1),
        ((pointe, 1, al.uniform(-0.3, 0.1)), 10.6), ((pointe + 0.7, 1, 0.2), 9.4), ((pointe - 0.7, 1, -0.2), 9.4),
        ((0, -1, 0), 0.8),
    ]
    d = cassures(p, plans, al, 0.1, 0, 0.12)
    d = d + 0.16 * bruit(p.x * 0.7, p.y * 0.35, p.z * 0.7, graine) + 0.045 * bruit(p.x * 2.6, p.y * 1.5, p.z * 2.6, graine + 1)
    d = eclats(p, d, al, 22, 0.55, 0.05)
    y = p.y - 5.4
    trait = signe(p.x, y) - 0.1
    entaille = np.maximum(trait, -(d + 0.22))  # suit la surface, 0.22 de profond
    entaille = np.where(p.z > 0, entaille, 9.0)
    lueur = Pate((-1.6, 3.6, 0.2), (1.6, 7.2, 2.1), 0.085)
    c = [(v - b) / p.pas for v, b in zip((lueur.x, lueur.y, lueur.z), p.bas)]
    fond = map_coordinates(d, c, order=1)
    lueur.d = np.maximum(signe(lueur.x, lueur.y - 5.4) - 0.085, np.maximum(fond + 0.12, -(fond + 0.32)))
    p.d = np.maximum(d, -entaille)
    return p, lueur


def bloc(graine, x, y, z, usure):
    """Pierre taillée posée sur sa base : arêtes épaufrées, faces piquées à la broche."""
    al = np.random.default_rng(graine)
    m = 0.25
    p = Pate((-x / 2 - m, -m, -z / 2 - m), (x / 2 + m, y + m, z / 2 + m), min(x, y, z) / 26)
    plans = []
    for i, (n, r) in enumerate([((1, 0, 0), x / 2), ((-1, 0, 0), x / 2), ((0, 0, 1), z / 2), ((0, 0, -1), z / 2)]):
        plans.append((np.array(n) + al.uniform(-0.025, 0.025, 3), r))
    plans += [((al.uniform(-0.02, 0.02), 1, al.uniform(-0.03, 0.03)), y), ((0, -1, 0), 0.0)]
    petit = min(x, y, z)
    d = cassures(p, plans, al, 0.05 * petit, 0, 0)
    d = d + 0.02 * petit * bruit(p.x * 1.1, p.y * 1.1, p.z * 1.1, graine) + 0.006 * petit * bruit(p.x * 5, p.y * 5, p.z * 5, graine)
    p.d = eclats(p, d, al, int(usure * (x + z) / petit * 2.4), 0.17 * petit, 0.015 * petit)
    return p, None


# nom → (forme, triangles de près, de loin, portée des ombres)
FORMES = {}
for i, (g, h) in enumerate([(3, 1.0), (11, 0.95), (24, 1.1), (37, 1.55)]):
    FORMES[f"rocher{i + 1}"] = (lambda g=g, h=h: rocher(g, h), (660, 210, 80), 0.3)
for i, s in enumerate(SIGNES_GRAVES):
    FORMES[f"menhir{i + 1}"] = (lambda i=i, s=s: menhir(50 + i * 7, s), (850, 170), 0.8)
for i, (x, y, z, u) in enumerate([(2, 1.6, 2, 2.2), (2, 1.5, 1.8, 1.6), (2.2, 1.7, 1.9, 2.8)]):
    FORMES[f"bloc{i + 1}"] = (lambda i=i, t=(x, y, z, u): bloc(80 + i, *t), (320, 96), 0.4)
for i in range(2):
    FORMES[f"poutre{i + 1}"] = (lambda i=i: bloc(90 + i, 12.5, 2, 2.6, 1.8), (540, 110), 0.5)
