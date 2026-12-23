"""Commun aux sculptures : Blender allège les peaux, puis on les écrit en texte pour le jeu."""
import bpy  # avant bmesh, qui en vient
import numpy as np
from scipy.ndimage import map_coordinates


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


def lire_vif(m, angle):
    """Comme `lire`, mais les arêtes plus fermées que `angle` (radians) restent franches à la lumière."""
    m.set_sharp_from_angle(angle=angle)
    m.calc_loop_triangles()
    p = np.array([v.co[:] for v in m.vertices])
    coins = np.array([c.vector[:] for c in m.corner_normals])
    qui = np.array([b.vertex_index for b in m.loops])
    cles = np.concatenate([qui[:, None], np.round(coins * 40).astype(int)], 1)
    _, premier, numero = np.unique(cles, axis=0, return_index=True, return_inverse=True)
    numero = numero.reshape(-1)
    t = np.array([q.loops[:] for q in m.loop_triangles])
    return p[qui[premier]], coins[premier], numero[t]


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


# Écriture : 91 signes par chiffre, deux chiffres par coordonnée. Un sommet = 10 signes.
SIGNES = " !" + "".join(chr(c) for c in range(35, 127) if chr(c) not in "-:\\")  # « -- » et « :nom( » se liraient comme du code
BASE = len(SIGNES)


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
