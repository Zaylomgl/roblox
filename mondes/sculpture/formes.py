"""Pâte à modeler : formes simples fondues entre elles (distance signée), puis peau tirée de l'ensemble."""
import numpy as np
from skimage import measure


class Pate:
    """Un bloc d'espace découpé en petits cubes, où l'on ajoute ou creuse de la matière."""

    def __init__(self, bas, haut, pas):
        axes = [np.arange(a, b + pas, pas, dtype=np.float32) for a, b in zip(bas, haut)]
        self.bas, self.pas = np.array(bas), pas
        self.x, self.y, self.z = np.meshgrid(*axes, indexing="ij")
        self.d = np.full(self.x.shape, 9.0, dtype=np.float32)
        self.miroir = True

    def _x(self, miroir):
        return np.abs(self.x) if miroir else self.x

    def fondre(self, d, k):
        h = np.clip(0.5 + 0.5 * (self.d - d) / k, 0, 1) if k > 0 else (d < self.d).astype(np.float32)
        self.d = self.d * (1 - h) + d * h - (k * h * (1 - h) if k > 0 else 0)

    def creuser(self, d, k):
        h = np.clip(0.5 - 0.5 * (self.d + d) / k, 0, 1)
        self.d = self.d * (1 - h) - d * h + k * h * (1 - h)

    def os(self, a, b, ra, rb, plat=1.0, miroir=True, axe=0):
        """Capsule de rayon ra en a et rb en b ; `plat` : largeur rapportée à la hauteur."""
        p = [self._x(miroir), self.y, self.z]
        a, b = np.array(a, float), np.array(b, float)
        e = np.ones(3)
        e[axe] = 1 / plat
        q = [(p[i] - a[i]) * e[i] for i in range(3)]
        v = (b - a) * e
        l2 = max(1e-9, float(v @ v))
        t = np.clip((q[0] * v[0] + q[1] * v[1] + q[2] * v[2]) / l2, 0, 1)
        s = np.sqrt(sum((q[i] - v[i] * t) ** 2 for i in range(3)))
        return (s - (ra + (rb - ra) * t)) * min(1, plat)

    def oeuf(self, c, r, miroir=True, rot=0.0):
        """Ellipsoïde ; `rot` : penché autour de l'axe X (radians, positif = l'avant descend)."""
        x, y, z = self._x(miroir) - c[0], self.y - c[1], self.z - c[2]
        ca, sa = np.cos(rot), np.sin(rot)
        y, z = y * ca - z * sa, y * sa + z * ca
        k0 = np.sqrt((x / r[0]) ** 2 + (y / r[1]) ** 2 + (z / r[2]) ** 2)
        k1 = np.sqrt((x / r[0] ** 2) ** 2 + (y / r[1] ** 2) ** 2 + (z / r[2] ** 2) ** 2) + 1e-6
        return k0 * (k0 - 1) / k1

    def chaine(self, points, k, plat=1.0, miroir=True):
        for a, b in zip(points, points[1:]):
            self.fondre(self.os(a[:3], b[:3], a[3], b[3], plat, miroir), k)

    def peau(self):
        s, f, _, _ = measure.marching_cubes(self.d, 0, spacing=(self.pas,) * 3)
        return s + self.bas, f


def courbe(points, n):
    """Points d'une courbe lisse (Catmull-Rom) passant par `points`."""
    p = np.array([points[0]] + list(points) + [points[-1]], float)
    sortie = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1:i + 3]
        for t in np.linspace(0, 1, n, endpoint=i == len(p) - 3):
            sortie.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(sortie)
