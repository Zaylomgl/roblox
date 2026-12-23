"""Matières vues de près : python3 mondes/visite/matieres.py (NumPy et Pillow).

Écrit build/visite/site/matieres.webp : une colonne d'images répétables de 512 × 512, à gauche la
hauteur, à droite la clarté. Tout est calculé : aucune photo, aucun droit à demander. L'ordre des
images est celui de COUCHES, repris dans rendu.js.
"""

import numpy as np
from PIL import Image, ImageDraw

N = 512
D = np.random.default_rng(7)
Y, X = np.mgrid[0:N, 0:N] / N
fx, fy = np.meshgrid(np.fft.fftfreq(N) * N, np.fft.fftfreq(N) * N)


def bruit(bas, haut, pente=1.0, ex=1.0, ey=1.0):
    """Bruit répétable : fréquences de `bas` à `haut` par image ; ex, ey étirent."""
    r = np.hypot(fx * ex, fy * ey)
    s = np.where((r >= bas) & (r <= haut), 1.0 / np.maximum(r, 1) ** pente, 0)
    v = np.fft.ifft2(np.fft.fft2(D.standard_normal((N, N))) * s).real
    return regler(v)


def regler(v, bas=0.5, haut=99.5):
    a, b = np.percentile(v, [bas, haut])
    return np.clip((v - a) / (b - a + 1e-9), 0, 1)


def cellules(n, tordre=0.0, graine=None):
    """Cellules de Voronoï sur un tore : distances aux deux plus proches, numéro, vecteur."""
    d = np.random.default_rng(graine if graine is not None else D.integers(1 << 30))
    p = d.random((n, 2))
    x = (X + tordre * (bruit(2, 14) - 0.5)) % 1
    y = (Y + tordre * (bruit(2, 14) - 0.5)) % 1
    d1, d2 = np.full((N, N), 9.0), np.full((N, N), 9.0)
    k1, vx, vy = np.zeros((N, N), int), np.zeros((N, N)), np.zeros((N, N))
    m = min(N // 2, int((3.6 / np.sqrt(n) + tordre) * N) + 2)  # chaque point ne compte que près de lui
    pas = np.arange(-m, m)
    for k, (a, b) in enumerate(p):
        q = np.ix_((int(b * N) + pas) % N, (int(a * N) + pas) % N)
        u, v = (x[q] - a + 0.5) % 1 - 0.5, (y[q] - b + 0.5) % 1 - 0.5
        r = np.hypot(u, v)
        z = r < d1[q]
        d2[q] = np.where(z, d1[q], np.minimum(d2[q], r))
        for t, w in ((k1, k), (vx, u), (vy, v), (d1, r)):
            t[q] = np.where(z, w, t[q])
    s = np.sqrt(n)
    return d1 * s, d2 * s, k1, vx * s, vy * s, d.random((n, 4))


def lisse(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def flou(v, r):
    g = np.exp(-2 * (np.pi * r / N) ** 2 * (fx**2 + fy**2))
    return np.fft.ifft2(np.fft.fft2(v) * g).real


def semis(n, dessin, fond=0):
    """Dessine n formes empilées, recollées aux bords. dessin(d, x, y, k) reçoit deux crayons."""
    M = 2 * N
    h, c = Image.new("L", (M, M), fond), Image.new("L", (M, M), 60)
    dh, dc = ImageDraw.Draw(h), ImageDraw.Draw(c)
    for k in range(n):
        x, y = D.random(2) * M
        formes = dessin(k / n)
        for ox in (-M, 0, M):
            for oy in (-M, 0, M):
                if -90 < x + ox < M + 90 and -90 < y + oy < M + 90:
                    for pts, vh, vc in formes:
                        q = [(x + ox + a, y + oy + b) for a, b in pts]
                        dh.polygon(q, fill=int(vh))
                        dc.polygon(q, fill=int(vc))
    return [np.asarray(i.resize((N, N), Image.LANCZOS)) / 255 for i in (h, c)]


def brin(t):
    a, l, w, v = D.random() * 6.283, D.uniform(26, 78), D.uniform(2.2, 4.6), D.uniform(-0.6, 0.6)
    axe = [(np.cos(a + v * s) * l * s, np.sin(a + v * s) * l * s, w * (1 - s) ** 0.7) for s in np.linspace(0, 1, 6)]
    nx, ny = -np.sin(a), np.cos(a)
    g = [(x + nx * e, y + ny * e) for x, y, e in axe]
    d = [(x - nx * e, y - ny * e) for x, y, e in axe]
    m = [(x, y) for x, y, _ in axe]
    c = 70 + 120 * t + D.uniform(-34, 40)
    return [(g + m[::-1], 40 + 200 * t, min(255, c * 1.12)), (m + d[::-1], 30 + 200 * t, c * 0.86)]


def feuille(t):
    a, l, w = D.random() * 6.283, D.uniform(26, 52), D.uniform(0.3, 0.5)
    s = np.linspace(0, 1, 9)
    e = np.sin(np.pi * s**0.8) * w * l * (1 + 0.18 * np.cos(s * 26))
    ca, sa = np.cos(a), np.sin(a)
    tour = lambda u, v: (u * ca - v * sa, u * sa + v * ca)
    m = [tour(u * l, 0) for u in s]
    c = 80 + 90 * t + D.uniform(-45, 60)
    return [([tour(u * l, v) for u, v in zip(s, e)] + m[::-1], 60 + 170 * t, min(255, c * 1.1)), (m + [tour(u * l, -v) for u, v in zip(s, e)][::-1], 45 + 170 * t, c * 0.8)]


def cailloux(n, part, graine):
    d1, _, k, vx, vy, r = cellules(n, 0.03, graine)
    rayon = 0.18 + 0.26 * r[k, 0]
    la = r[k, 1] * 6.28
    u, v = vx * np.cos(la) + vy * np.sin(la), (vy * np.cos(la) - vx * np.sin(la)) * (1.1 + 0.6 * r[k, 2])
    q = np.hypot(u, v) / rayon
    ici = r[k, 3] < part
    return np.where(ici, np.sqrt(np.clip(1 - q**2, 0, 1)) * rayon, 0), np.where(ici & (q < 1), 0.75 + 0.5 * r[k, 1], 0)


def herbe():
    h, c = semis(5200, brin)
    return h, regler(c) * 0.85 + 0.1 * bruit(2, 9)


def terre():
    b = 0.55 * bruit(2, 60, 1.3) + 0.25 * bruit(40, 220, 0.6)
    p, cp = cailloux(520, 0.34, 3)
    g, cg = cailloux(4200, 0.4, 4)
    d1, d2, *_ = cellules(60, 0.09)
    f = 1 - lisse(0.0, 0.05, d2 - d1) * 1.0
    h = b + p * 1.5 + g * 0.6 - 0.25 * f * (bruit(1, 5) > 0.55)
    c = 0.42 + 0.34 * b + 0.1 * bruit(1, 6) - 0.12 * f * (p == 0)
    c = np.where(cp > 0, 0.62 * cp, np.where(cg > 0, 0.55 * cg, c))
    return regler(h), regler(c, 0.2, 99.8)


def sable():
    vague = 0.5 + 0.5 * np.sin(2 * np.pi * (9 * Y + 2 * X) + 5.5 * (bruit(1, 5, 1.5) - 0.5))
    vague = vague**1.6
    grain = bruit(90, 256, 0.1)
    p, cp = cailloux(700, 0.05, 11)
    h = 0.6 * vague + 0.16 * grain + 0.22 * bruit(2, 16) + p * 0.9
    return regler(h), regler(0.45 + 0.13 * vague + 0.3 * grain + 0.08 * bruit(1, 8) + 0.35 * (cp - 0.7) * (cp > 0), 0.1, 99.9)


def neige():
    g = bruit(100, 256, 0.0)
    h = 0.72 * bruit(1, 14, 1.6) + 0.13 * bruit(20, 90, 0.8) + 0.12 * g
    return regler(h), regler(0.6 + 0.1 * h + 0.08 * g + 0.6 * (bruit(120, 256, 0.0) > 0.93), 0.1, 99.9)


def roche():
    h = np.zeros((N, N))
    for n, p in ((40, 0.8), (170, 0.5), (700, 0.25)):
        d1, d2, k, vx, vy, r = cellules(n, 0.055)
        facette = 0.6 * r[k, 0] + (vx * (r[k, 1] - 0.5) + vy * (r[k, 2] - 0.5)) * 2.4
        h += p * (facette - 0.55 * (1 - lisse(0, 0.09, d2 - d1)))
    h = regler(h) + 0.3 * bruit(8, 200, 1.0) + 0.22 * (1 - np.abs(2 * bruit(3, 40, 1.4) - 1))
    c = 0.5 + 0.32 * (regler(h) - 0.5) + 0.22 * (bruit(1, 30, 1.2) - 0.5) + 0.1 * bruit(80, 256, 0.2)
    lichen = lisse(0.7, 0.82, bruit(3, 60, 1.1))
    return regler(h), regler(c + 0.16 * lichen)


def bitume():
    p, cp = cailloux(6500, 0.8, 21)
    d1, d2, *_ = cellules(9, 0.14)
    f = (1 - lisse(0.0, 0.022, d2 - d1)) * lisse(0.45, 0.6, bruit(1, 6))
    h = p * 1.6 + 0.3 * bruit(2, 30) - 0.7 * f
    return regler(h), regler(0.36 + 0.42 * cp * (cp > 0) + 0.14 * bruit(1, 10) - 0.3 * f, 0.2, 99.8)


def bois():
    noeud = np.zeros((N, N))
    v = X + 0.03 * bruit(1, 7, 1.4, 1, 3)
    for a, b in ((0.2, 0.3), (0.7, 0.78)):
        r = np.hypot((X - a + 0.5) % 1 - 0.5, ((Y - b + 0.5) % 1 - 0.5) * 0.42)
        noeud = np.maximum(noeud, np.exp(-((r / 0.03) ** 2)))
        v = v + 0.03 * np.sign((X - a + 0.5) % 1 - 0.5) * np.exp(-((r / 0.075) ** 2))
    cerne = 0.5 + 0.5 * np.sin(2 * np.pi * 15 * v + 3 * bruit(1, 6, 1.2, 1, 5))
    fil = bruit(30, 256, 0.25, 1, 26)
    fente = lisse(0.86, 0.95, bruit(8, 90, 0.5, 1, 34))
    h = 0.35 * cerne**2 + 0.55 * fil - 0.75 * fente - 0.3 * noeud
    return regler(h), regler(0.6 + 0.2 * cerne + 0.32 * (fil - 0.5) - 0.42 * fente - 0.4 * noeud + 0.12 * bruit(1, 6, 1, 1, 3))


def enduit():
    taloche = bruit(4, 40, 1.1, 1, 2.2)
    trou = lisse(0.8, 0.94, bruit(40, 170, 0.4))
    d1, d2, *_ = cellules(7, 0.2)
    f = (1 - lisse(0.0, 0.012, d2 - d1)) * lisse(0.62, 0.72, bruit(1, 5))
    h = 0.6 * taloche + 0.2 * bruit(60, 256, 0.3) - 0.4 * trou - 0.8 * f
    return regler(h), regler(0.62 + 0.18 * taloche + 0.14 * bruit(1, 6) - 0.16 * trou - 0.3 * f)


def pierre():
    creux = lisse(0.68, 0.9, bruit(14, 120, 0.7))
    taille = bruit(26, 140, 0.4, 1.0, 3.0)
    h = 0.45 * bruit(2, 30, 1.2) + 0.3 * taille + 0.15 * bruit(80, 256, 0.2) - 0.6 * creux
    tache = lisse(0.62, 0.8, bruit(2, 40, 1.2))
    return regler(h), regler(0.6 + 0.2 * (taille - 0.5) + 0.2 * bruit(1, 9) - 0.2 * creux - 0.14 * tache)


def tissu():
    n = 44
    u, v = np.sin(2 * np.pi * n * X), np.sin(2 * np.pi * n * Y)
    damier = np.sign(np.sin(np.pi * n * X) * np.sin(np.pi * n * Y))
    h = np.where(damier > 0, np.abs(np.sin(np.pi * n * X)), np.abs(np.sin(np.pi * n * Y)))
    pli = bruit(1, 5, 1.6)
    return regler(0.3 * h + 1.1 * pli), regler(0.62 + 0.2 * h + 0.12 * pli + 0.12 * bruit(40, 256, 0.2))


def metal():
    raye = bruit(10, 256, 0.2, 26, 1)
    d = bruit(2, 60, 1.1)
    rouille = lisse(0.72, 0.86, d)
    h = 0.3 * bruit(1, 6, 1.6) + 0.18 * raye + 0.45 * rouille * bruit(30, 200, 0.4)
    return regler(h), regler(0.72 + 0.12 * (raye - 0.5) + 0.08 * bruit(1, 8) - 0.34 * rouille)


def litiere():
    h, c = semis(1500, feuille)
    b, cb = semis(1500, brin)
    dessous = h < 0.05
    return np.where(dessous, 0.3 * b, h), regler(np.where(dessous, 0.7 * cb, c))


COUCHES = [roche, herbe, neige, litiere, sable, terre, bitume, bois, enduit, pierre, tissu, metal]

if __name__ == "__main__":
    im = Image.new("L", (2 * N, N * len(COUCHES)))
    for k, f in enumerate(COUCHES):
        h, c = f()
        for e, v in enumerate((h, c)):
            im.paste(Image.fromarray((np.clip(v, 0, 1) * 255).astype("uint8")), (e * N, k * N))
    im.save("build/visite/site/matieres.webp", "WEBP", quality=82, method=6)
