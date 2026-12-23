"""Sculpte le cheval dans Blender et l'écrit pour le jeu : mondes/moteur/Sculptures.luau

    python3 -m venv ~/blender && ~/blender/bin/pip install bpy==5.3.1 scikit-image scipy
    ~/blender/bin/python mondes/sculpture/sculpter.py

1. cheval.py donne les volumes ; 2. Blender allège les peaux ; 3. la peau est coupée aux articulations.
Chaque membre se prolonge sous son voisin, avec les mêmes normales au bord : la coupe ne se voit pas.
"""
import sys
from pathlib import Path

import bpy  # avant bmesh, qui en vient
import bmesh
import numpy as np

ICI = Path(__file__).resolve().parent
sys.path.insert(0, str(ICI))
import cheval as C  # noqa: E402
from scipy.ndimage import map_coordinates  # noqa: E402

ROBE, CRIN, SABOT, CUIR, ACCENT, METAL = range(6)
PI = 3.1416

# Articulations : membre, parent, point du plan de coupe (et pivot), normale vers le membre,
# où couper, longueur et profondeur de ce qui passe sous le parent.
COUPES = [
    ("tete", "cou", (0, 6.38, -2.86), (0, 0.8, -0.6), lambda x, y, z: y > 5, 0.45, 0.08),
    ("cou", "corps", (0, 4.75, -1.7), (0, 0.72, -0.69), lambda x, y, z: (y > 3.6) & (z < -0.6), 0.6, 0.15),
    ("patteA", "corps", (0.61, 2.75, -1.45), (0, -1, 0), lambda x, y, z: (z < -0.95) & (x > 0.12), 0.45, 0.24),
    ("canonA", "patteA", (0.61, 1.7, -1.53), (0, -1, 0), lambda x, y, z: (z < -0.95) & (x > 0.12) & (y < 2.3), 0.3, 0.13),
    ("patteP", "corps", (0.64, 2.86, 1.72), (0, -0.96, 0.28), lambda x, y, z: (z > 0.8) & (x > 0.12), 0.5, 0.26),
    ("jarretP", "patteP", (0.63, 2.36, 1.98), (0, -0.85, 0.52), lambda x, y, z: (z > 0.8) & (x > 0.12) & (y < 2.9), 0.32, 0.15),
    ("canonP", "jarretP", (0.62, 1.78, 2.33), (0, -1, 0), lambda x, y, z: (z > 0.8) & (x > 0.12) & (y < 2.2), 0.3, 0.11),
]


def alleger(s, f, cible, miroir=False):
    """Blender retire les facettes les moins utiles."""
    m = bpy.data.meshes.new("m")
    m.from_pydata(s.tolist(), [], f.tolist())
    o = bpy.data.objects.new("o", m)
    bpy.context.collection.objects.link(o)
    lissage = o.modifiers.new("l", "SMOOTH")
    lissage.factor, lissage.iterations = 0.5, 2
    d = o.modifiers.new("d", "DECIMATE")
    d.ratio = min(1, cible / len(f))
    d.use_collapse_triangulate = True
    d.use_symmetry, d.symmetry_axis = miroir, "X"
    r = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    return r


def lire(m):
    m.calc_loop_triangles()
    p = np.array([v.co[:] for v in m.vertices])
    n = np.array([v.normal[:] for v in m.vertices])
    t = np.array([q.vertices[:] for q in m.loop_triangles])
    return p, n, t


def distance(pate, q):
    c = [(q[:, i] - pate.bas[i]) / pate.pas for i in range(3)]
    return map_coordinates(pate.d, c, order=1, mode="nearest")


def normales(pate, p, n, e):
    """Celles de la pâte, plus justes que celles des facettes ; `n` là où elle n'en donne pas."""
    g = np.stack([distance(pate, p + np.eye(3)[i] * e) - distance(pate, p - np.eye(3)[i] * e) for i in range(3)], 1)
    long = np.linalg.norm(g, axis=1, keepdims=True)
    g = np.where(long > e * 0.3, g / np.maximum(1e-9, long), n)
    return np.where(np.linalg.norm(g, axis=1, keepdims=True) > 0.5, g, [[0.0, 1.0, 0.0]])


def ombre(pate, p, n, loin):
    """Creux plus sombres : la matière voisine cache une part du ciel."""
    libre = np.mean([np.clip(distance(pate, p + n * h) / h, 0, 1) for h in (loin * 0.4, loin)], axis=0)
    return np.clip((0.35 + 0.65 * libre) * (0.9 + 0.1 * n[:, 1]), 0, 1)


def smooth(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def decouper(q, cible):
    """La peau du corps, coupée en membres : { nom: (p, n, t, ombre) }, pattes du côté droit seulement."""
    m = alleger(*q.peau(), cible, True)
    b = bmesh.new()
    b.from_mesh(m)
    for _, _, c, nr, zone, _, _ in COUPES:
        for cote in (1, -1) if c[0] else (1,):
            fs = [f for f in b.faces if zone(*(lambda v: (np.float64(v.x * cote), v.y, v.z))(f.calc_center_median()))]
            tout = set(fs)
            for f in fs:
                tout.update(f.edges)
                tout.update(f.verts)
            bmesh.ops.bisect_plane(b, geom=list(tout), dist=1e-4, plane_co=(c[0] * cote, c[1], c[2]), plane_no=nr)
    bmesh.ops.triangulate(b, faces=b.faces)
    b.to_mesh(m)
    b.free()
    p, n, t = lire(m)
    n = normales(q, p, n, 0.06)
    o = ombre(q, p, n, 0.45)
    centre = p[t].mean(1)
    qui = np.full(len(t), "corps", dtype=object)
    regles = {}
    for nom, _, c, nr, zone, _, _ in COUPES:
        for cote in (1, -1) if c[0] else (1,):
            v = centre * [cote, 1, 1]
            d = (v - c) @ np.array(nr)
            ici = zone(v[:, 0], v[:, 1], v[:, 2]) & (d > 0)
            regles[nom, cote] = ici
    # du tronc vers les bouts : le dernier qui convient l'emporte
    for nom in ("cou", "tete", "patteA", "canonA", "patteP", "jarretP", "canonP"):
        for cote in (1, -1):
            if (nom, cote) in regles:
                qui[regles[nom, cote]] = nom if (nom, -1) not in regles else nom + ("D" if cote > 0 else "G")
    membres = {}
    for nom in sorted(set(qui)):
        if nom.endswith("G"):
            continue
        court = nom[:-1] if nom.endswith("D") else nom
        garde = qui == nom
        coupe = next((k for k in COUPES if k[0] == court), None)
        pp = p.copy()
        if coupe:
            _, _, c, nr, zone, long, fond = coupe
            v = centre
            d = (v - c) @ np.array(nr)
            garde = garde | (zone(v[:, 0], v[:, 1], v[:, 2]) & (d <= 0) & (d > -long))
            dv = -((p - c) @ np.array(nr))
            k = smooth(dv / long)[:, None] * (dv > 1e-3)[:, None]
            pp = p - n * (0.012 * (dv > 1e-3)[:, None] + fond * k)
            if court in ("cou", "tete"):  # se referme en boule autour du pivot : rien ne ressort en broutant
                pp = pp + (np.array(c) - pp) * k * 0.7
        tt = t[garde]
        utiles, tt = np.unique(tt, return_inverse=True)
        membres[court + ("D" if nom.endswith("D") else "")] = (pp[utiles], n[utiles], tt.reshape(-1, 3), o[utiles])
    return membres


def piece(pate, cible, loin=0.12, miroir=False, corps=None):
    p, n, t = lire(alleger(*pate.peau(), cible, miroir))
    n = normales(pate, p, n, pate.pas)
    o = ombre(pate, p, n, loin)
    if corps is not None:
        o = o * 0.5 + ombre(corps, p, n, 0.4) * 0.5
    return p, n, t, o


class Membre:
    def __init__(self, nom, parent, pivot, phase=None, miroir=False):
        self.nom, self.parent, self.pivot, self.phase, self.miroir = nom, parent, pivot, phase, miroir
        self.p, self.n, self.t, self.o, self.m = [], [], [], [], []
        self.nb = 0

    def ajouter(self, morceau, matiere):
        p, n, t, o = morceau
        self.p.append(p), self.n.append(n), self.t.append(t + self.nb), self.o.append(o)
        self.m.append(np.full(len(p), matiere))
        self.nb += len(p)
        return self


# Rotules : une boule dans le parent, à la place du vide que laisse un membre qui pivote.
ROTULES = {
    "tete": (0.27, 0.36, 0.44), "cou": (0.5, 0.62, 0.72), "patteA": (0.37, 0.34, 0.4), "canonA": (0.21, 0.22, 0.22),
    "patteP": (0.4, 0.36, 0.46), "jarretP": (0.29, 0.28, 0.33), "canonP": (0.18, 0.18, 0.19),
}


def rotule(nom, c):
    x, y, z = ROTULES[nom]
    p = C.Pate((c[0] - x - 0.1, c[1] - y - 0.1, c[2] - z - 0.1), (c[0] + x + 0.1, c[1] + y + 0.1, c[2] + z + 0.1), 0.05)
    p.fondre(p.oeuf(c, (x, y, z), miroir=False), 0)
    return piece(p, 90)


def fabriquer(loin=False):
    k = 0.09 if loin else 0.66
    q = C.corps()
    peau = decouper(q, 4400 * k)
    pivots = {nom: c for nom, _, c, _, _, _, _ in COUPES}
    m = {}

    def creer(nom, parent, pivot, *reste):
        m[nom] = Membre(nom, parent, pivot, *reste)
        if nom in peau:
            m[nom].ajouter(peau[nom], ROBE)
        return m[nom]

    creer("corps", None, (0, 3.9, 1.6))
    creer("cou", "corps", pivots["cou"]).ajouter(piece(C.criniere(), 1300 * k), CRIN)
    tete = creer("tete", "cou", pivots["tete"]).ajouter(piece(C.toupet(), 300 * k), CRIN)
    if loin:
        tete.ajouter(piece(C.machoire(), 40), ROBE)
    else:
        creer("machoire", "tete", (0, 6.15, -3.75)).ajouter(piece(C.machoire(), 150, corps=q), ROBE)
    if not loin:
        m["corps"].ajouter(rotule("cou", pivots["cou"]), ROBE)
        m["cou"].ajouter(rotule("tete", pivots["tete"]), ROBE)
    oreille = piece(C.oreilles(), 40 if loin else 260, 0.1, True)
    p, n, t, o = oreille
    droite = np.all(p[t][:, :, 0] > 0, axis=1)
    u, tt = np.unique(t[droite], return_inverse=True)
    creer("oreilleD", "tete", (0.27, 7.02, -3.1), None, True).ajouter((p[u], n[u], tt.reshape(-1, 3), o[u]), ROBE)
    creer("queue", "corps", (0, 4.5, 2.55)).ajouter(piece(C.queue(), 1200 * k), CRIN)
    m["corps"].ajouter(piece(C.tapis(q), 520 * k, corps=q, miroir=True), ACCENT)
    m["corps"].ajouter(piece(C.selle(q), 1100 * k, miroir=True), CUIR)
    if not loin:
        tete.ajouter(piece(C.bride(q), 620, miroir=True), CUIR)
        m["cou"].ajouter(piece(C.renes(), 220), CUIR)
        creer("etrierD", "corps", (1.24, 3.86, -0.3), None, True).ajouter(piece(C.etriers(), 130), METAL)
    for nom, parent, c, *_ in COUPES[2:]:
        a = nom.endswith("A")
        court = parent if parent == "corps" else parent + "D"
        creer(nom + "D", court, c, PI if a else 0, True)  # trot : pattes en diagonale
        if not loin:
            m[court].ajouter(rotule(nom, c), ROBE)
            if parent == "corps":
                m[court].ajouter(rotule(nom, (-c[0], c[1], c[2])), ROBE)
        if nom.startswith("canon"):
            m[nom + "D"].ajouter(piece(C.sabot(-1.62 if a else 2.02), 24 if loin else 90, 0.1), SABOT)
    return m


# Écriture : 91 signes par chiffre, deux chiffres par coordonnée. Un sommet = 10 signes.
SIGNES = " !" + "".join(chr(c) for c in range(35, 127) if chr(c) not in "-:\\")  # « -- » et « :nom( » se liraient comme du code
BASE = len(SIGNES)
BAS, ETENDUE = -6.0, 15.0


def chiffres(v, combien):
    v, s = int(v), ""
    for _ in range(combien):
        s = SIGNES[v % BASE] + s
        v //= BASE
    return s


def octaedre(n):
    n = n / np.abs(n).sum()
    x, y = n[0], n[1]
    if n[2] < 0:
        x, y = (1 - abs(n[1])) * (1 if n[0] >= 0 else -1), (1 - abs(n[0])) * (1 if n[1] >= 0 else -1)
    return "".join(SIGNES[int(round((v * 0.5 + 0.5) * (BASE - 1)))] for v in (x, y))


def ecrire(m):
    p, n, o, mat = np.concatenate(m.p), np.concatenate(m.n), np.concatenate(m.o), np.concatenate(m.m)
    t = np.concatenate(m.t)
    entier = np.round((p - BAS) / ETENDUE * (BASE * BASE - 1)).astype(int)
    assert entier.min() >= 0 and entier.max() < BASE * BASE
    s = "".join(
        "".join(chiffres(v, 2) for v in entier[i]) + octaedre(n[i]) + SIGNES[mat[i]] + SIGNES[int(round(o[i] * (BASE - 1)))]
        for i in range(len(p))
    )
    tri = "".join(chiffres(v, 2) for v in t.reshape(-1))
    champs = [f'nom = "{m.nom}"']
    if m.parent:
        champs.append(f'parent = "{m.parent}"')
    champs.append("pivot = { " + ", ".join(f"{v:.4g}" for v in m.pivot) + " }")
    if m.phase is not None:
        champs.append(f"phase = {m.phase:.4g}")
    if m.miroir:
        champs.append("miroir = true")
    champs += [f's = "{s}"', f't = "{tri}"']
    return "\t\t\t{\n" + "".join(f"\t\t\t\t{c},\n" for c in champs) + "\t\t\t},\n", len(p), len(t) * (2 if m.miroir else 1)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    corps = ""
    for cle, loin in (("pres", False), ("loin", True)):
        corps += f"\t\t{cle} = {{\n"
        total = 0
        for m in fabriquer(loin).values():
            texte, _, faces = ecrire(m)
            corps += texte
            total += faces
        corps += "\t\t},\n"
        print(cle, total, "triangles")
    gabarit = (ICI / "Sculptures.gabarit.luau").read_text()
    sortie = ICI.parent / "moteur" / "Sculptures.luau"
    sortie.write_text(gabarit.replace("\t--@FORMES@\n", "\tcheval = {\n" + corps + "\t},\n"))
    print(sortie, sortie.stat().st_size // 1000, "ko")


main()
