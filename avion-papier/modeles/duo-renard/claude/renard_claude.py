"""Renard de référence en vraie 3D, version de Claude (mission D93) — auteur de ce fichier : Claude.

D'après les images d'Astra (`../../reference/astra-D92/01` à `03`) et sa critique du premier renard.
Méthode : le corps est une forme lisse (volumes fondus), la pose est décidée d'abord ; ensuite
de grandes feuilles de papier, fermées et épaisses, sont posées dessus en suivant des lignes
de sens (vers l'arrière sur le dos, vers le bas sur le poitrail, vers l'extérieur sur les joues),
et la queue est faite de grandes bandes guidées par une courbe.

Lancement :
    blender -b --factory-startup -t 8 -P claude/renard_claude.py -- claude/sortie [brouillon]
    python3 claude/renard_claude.py claude/sortie [brouillon]            (module bpy)
"""

import math
import os
import random
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "commun"))

import bpy  # avant bmesh : avec le module Python `bpy`, bmesh n'existe qu'après lui
import bmesh
from mathutils import Matrix, Quaternion, Vector

import presenter

HASARD = random.Random(20261228)
PARTIES = set(filter(None, os.environ.get("RENARD_PARTIES", "").split(",")))  # vide = tout


def voulu(nom):
    return not PARTIES or nom in PARTIES


# ---- Matières -----------------------------------------------------------------------------

_MATIERES = {}


def papier(nom, rgb, rugosite=0.88, variation=0.07, grain=0.3):
    """Papier mat à grain fin ; la teinte varie un peu d'une feuille à l'autre."""
    if nom in _MATIERES:
        return _MATIERES[nom]
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    arbre = m.node_tree
    surface = arbre.nodes["Principled BSDF"]
    surface.inputs["Roughness"].default_value = rugosite
    objet = arbre.nodes.new("ShaderNodeObjectInfo")
    plage = arbre.nodes.new("ShaderNodeMapRange")
    plage.inputs["To Min"].default_value = 1 - variation
    plage.inputs["To Max"].default_value = 1 + variation
    teinte = arbre.nodes.new("ShaderNodeHueSaturation")
    teinte.inputs["Color"].default_value = (*rgb, 1)
    arbre.links.new(objet.outputs["Random"], plage.inputs["Value"])
    arbre.links.new(plage.outputs["Result"], teinte.inputs["Value"])
    arbre.links.new(teinte.outputs["Color"], surface.inputs["Base Color"])
    reperes = arbre.nodes.new("ShaderNodeTexCoord")
    bruit = arbre.nodes.new("ShaderNodeTexNoise")
    bruit.inputs["Scale"].default_value = 46
    bruit.inputs["Detail"].default_value = 8
    relief = arbre.nodes.new("ShaderNodeBump")
    relief.inputs["Strength"].default_value = grain
    relief.inputs["Distance"].default_value = 0.02
    arbre.links.new(reperes.outputs["Object"], bruit.inputs["Vector"])
    arbre.links.new(bruit.outputs["Fac"], relief.inputs["Height"])
    arbre.links.new(relief.outputs["Normal"], surface.inputs["Normal"])
    _MATIERES[nom] = m
    return m


def lisse(nom, rgb, rugosite=0.06, lueur=0.0):
    if nom not in _MATIERES:
        m = bpy.data.materials.new(nom)
        m.use_nodes = True
        surface = m.node_tree.nodes["Principled BSDF"]
        surface.inputs["Base Color"].default_value = (*rgb, 1)
        surface.inputs["Roughness"].default_value = rugosite
        if lueur:
            surface.inputs["Emission Color"].default_value = (*rgb, 1)
            surface.inputs["Emission Strength"].default_value = lueur
        _MATIERES[nom] = m
    return _MATIERES[nom]


# Chaque teinte de papier : (face, liseré plus clair).
TEINTES = {
    "orange": ((0.78, 0.22, 0.04), (0.96, 0.5, 0.2)),
    "clair": ((0.88, 0.33, 0.07), (0.98, 0.62, 0.3)),
    "roux": ((0.62, 0.13, 0.03), (0.9, 0.38, 0.14)),
    "creme": ((0.9, 0.79, 0.57), (1.0, 0.95, 0.82)),
    "ivoire": ((0.96, 0.88, 0.7), (1.0, 0.97, 0.88)),
    "brun": ((0.055, 0.03, 0.022), (0.2, 0.11, 0.07)),
}
ORANGES = ("orange", "clair", "roux", "orange", "clair")


def teinte(nom):
    face, bord = TEINTES[nom]
    return papier("papier_" + nom, face), papier("bord_" + nom, bord, variation=0.03)


# ---- Formes lisses : le corps sous les feuilles -------------------------------------------


def _fondu(a, b, k):
    h = max(k - abs(a - b), 0.0) / k
    return min(a, b) - h * h * k * 0.25


class Forme:
    """Union lisse de capsules et d'ellipsoïdes, dans un repère local placé par `matrice`."""

    def __init__(self, nom, matrice=None, fondu=0.09):
        self.nom, self.fondu = nom, fondu
        self.matrice = matrice or Matrix.Identity(4)
        self.pieces = []

    def capsule(self, a, b, ra, rb=None):
        self.pieces.append(("c", Vector(a), Vector(b), ra, ra if rb is None else rb))
        return self

    def ellipsoide(self, centre, rayons):
        self.pieces.append(("e", Vector(centre), Vector(rayons)))
        return self

    def valeur(self, p):
        d = 1e9
        for piece in self.pieces:
            if piece[0] == "c":
                _, a, b, ra, rb = piece
                ab = b - a
                h = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
                v = (p - a - ab * h).length - (ra + (rb - ra) * h)
            else:
                _, c, r = piece
                q = p - c
                k0 = Vector((q.x / r.x, q.y / r.y, q.z / r.z)).length
                k1 = Vector((q.x / (r.x * r.x), q.y / (r.y * r.y), q.z / (r.z * r.z))).length
                v = k0 * (k0 - 1.0) / k1 if k1 > 1e-9 else -min(r)
            d = v if d > 1e8 else _fondu(d, v, self.fondu)
        return d

    def normale(self, p):
        e, v = 0.004, self.valeur(p)
        g = Vector(
            (
                self.valeur(p + Vector((e, 0, 0))) - v,
                self.valeur(p + Vector((0, e, 0))) - v,
                self.valeur(p + Vector((0, 0, e))) - v,
            )
        )
        return g.normalized() if g.length > 1e-9 else Vector((0, 0, 1))

    def projeter(self, p, niveau=0.0):
        p = Vector(p)
        for _ in range(5):
            p = p - self.normale(p) * (self.valeur(p) - niveau)
        return p

    def maillage(self, voxel, matiere, groupe, retrait=0.004):
        """Le volume lui-même, en un seul maillage fermé et lisse, légèrement en retrait des feuilles."""
        bm = bmesh.new()
        for piece in self.pieces:
            if piece[0] == "c":
                _, a, b, ra, rb = piece
                axe = b - a
                tourne = axe.to_track_quat("Z", "Y").to_matrix().to_4x4()
                for centre, rayon in ((a, ra), (b, rb)):
                    bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=10, radius=rayon, matrix=Matrix.Translation(centre))
                bmesh.ops.create_cone(
                    bm, cap_ends=True, segments=16, radius1=ra, radius2=rb, depth=axe.length,
                    matrix=Matrix.Translation((a + b) / 2) @ tourne,
                )
            else:
                _, c, r = piece
                bmesh.ops.create_uvsphere(
                    bm, u_segments=20, v_segments=12, radius=1.0, matrix=Matrix.Translation(c) @ Matrix.Diagonal((*r, 1.0))
                )
        brut = bpy.data.meshes.new("_brut")
        bm.to_mesh(brut)
        bm.free()
        objet = bpy.data.objects.new("_brut", brut)
        presenter.collection().objects.link(objet)
        modif = objet.modifiers.new("fusion", "REMESH")
        modif.mode = "VOXEL"
        modif.voxel_size = voxel
        graphe = bpy.context.evaluated_depsgraph_get()
        fini = bpy.data.meshes.new_from_object(objet.evaluated_get(graphe))
        bpy.data.objects.remove(objet)
        bpy.data.meshes.remove(brut)
        for sommet in fini.vertices:
            sommet.co = self.projeter(sommet.co, -retrait)
        fini.materials.append(matiere)
        for face in fini.polygons:
            face.use_smooth = True
        fini.update()
        resultat = bpy.data.objects.new("volume_" + self.nom, fini)
        resultat.matrix_world = self.matrice
        presenter.collection().objects.link(resultat)
        return presenter.marquer(resultat, groupe, False)


# ---- La feuille de papier : un volume fermé, avec son liseré ------------------------------


def profil(t, base=0.5, ventre=0.35, pointe=1.5, bout=0.06):
    """Largeur relative d'une feuille le long de sa nervure (0 = attache, 1 = pointe)."""
    montee = base + (1 - base) * math.sin(min(t / ventre, 1.0) * math.pi / 2)
    descente = 1.0 - max(0.0, (t - ventre) / (1 - ventre)) ** pointe
    return max(montee * descente, bout)


FLAMME = dict(base=0.45, ventre=0.3, pointe=1.25)
GOUTTE = dict(base=0.3, ventre=0.62, pointe=2.2)
ECAILLE = dict(base=0.7, ventre=0.5, pointe=3.0, bout=0.2)
RUBAN = dict(base=0.8, ventre=0.2, pointe=6.0, bout=0.45)
LOSANGE = dict(base=0.06, ventre=0.5, pointe=1.0, bout=0.05)


def solide(points, normales, largeurs, nom_teinte, groupe, matrice=None, epaisseur=0.012, creux=0.16, bord=0.2, papier_vrai=True, double=False):
    """Feuille fermée : dessus bombé avec un liseré clair sur chaque bord, tranche, dessous.
    `double` : le dessous suit la courbure du dessus (pour une feuille creusée, creux négatif)."""
    n = len(points)
    dessus = (-1.0, -(1 - bord), 0.0, 1 - bord, 1.0)
    dessous = (1.0, 1 - bord, 0.0, -(1 - bord), -1.0) if double else (1.0, -1.0)
    tour = len(dessus) + len(dessous)
    sommets, cote_avant = [], None
    for i in range(n):
        tangente = (points[min(i + 1, n - 1)] - points[max(i - 1, 0)]).normalized()
        cote = tangente.cross(normales[i])
        if cote.length < 1e-6:
            cote = cote_avant or tangente.orthogonal()
        cote.normalize()
        if cote_avant is not None and cote.dot(cote_avant) < 0:
            cote = -cote
        cote_avant = cote
        w, nor = largeurs[i], normales[i]
        for u in dessus:
            sommets.append(points[i] + cote * (u * w) - nor * (creux * w * u * u))
        for u in dessous:
            fond = creux * w * u * u if double else creux * w
            sommets.append(points[i] + cote * (u * w) - nor * (fond + epaisseur))
    clair = {0, 3, 4, tour - 1}  # deux liserés du dessus, deux tranches
    faces, matieres = [], []
    for i in range(n - 1):
        for j in range(tour):
            a, b = i * tour + j, i * tour + (j + 1) % tour
            faces.append((a, b, b + tour, a + tour))
            matieres.append(1 if j in clair else 0)
    faces.append(tuple(range(tour - 1, -1, -1)))
    faces.append(tuple(range((n - 1) * tour, n * tour)))
    matieres += [1, 1]
    maille = bpy.data.meshes.new("feuille")
    maille.from_pydata(sommets, [], faces)
    face, lisere = teinte(nom_teinte)
    maille.materials.append(face)
    maille.materials.append(lisere)
    for polygone, indice in zip(maille.polygons, matieres):
        polygone.material_index = indice
        polygone.use_smooth = True
    bm = bmesh.new()
    bm.from_mesh(maille)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(maille)
    bm.free()
    try:
        maille.set_sharp_from_angle(angle=math.radians(48))
    except Exception:
        pass
    objet = bpy.data.objects.new("feuille_" + groupe, maille)
    if matrice is not None:
        objet.matrix_world = matrice
    presenter.collection().objects.link(objet)
    return presenter.marquer(objet, groupe, papier_vrai)


def feuille_sur(forme, depart, sens, longueur, largeur, nom_teinte, groupe, n=11, courbure=0.0, pose=0.008,
                leve=0.05, libre=1.0, chute=0.0, forme_feuille=FLAMME, **options):
    """Feuille couchée sur une forme : part de `depart`, file dans le `sens` donné en épousant le
    volume, se soulève vers la pointe ; après la part `libre`, elle quitte le volume (pointe en l'air)."""
    p = forme.projeter(depart)
    d = Vector(sens).normalized()
    pas = longueur / (n - 1)
    points, normales, largeurs = [], [], []
    g = forme.normale(p)
    hors = None
    for i in range(n):
        t = i / (n - 1)
        if hors is None:
            g = forme.normale(p)
        points.append((hors if hors is not None else p) + g * (pose + leve * t**1.6))
        normales.append(g.copy())
        largeurs.append(largeur * profil(t, **forme_feuille))
        d = d - g * d.dot(g)
        if d.length < 1e-6:
            d = g.orthogonal()
        d.normalize()
        if courbure:
            d = Quaternion(g, courbure / (n - 1)) @ d
        if t >= libre:
            hors = (hors if hors is not None else p) + d * pas + Vector((0, 0, -chute * pas))
        else:
            p = forme.projeter(p + d * pas)
    return solide(points, normales, largeurs, nom_teinte, groupe, forme.matrice, **options)


def feuille_libre(depart, sens, face, longueur, largeur, nom_teinte, groupe, matrice=None, n=11, cambrure=0.0,
                  vrille=0.0, forme_feuille=FLAMME, **options):
    """Feuille en l'air (oreilles) : file dans `sens`, sa face regarde `face`, se cambre vers `face`."""
    d = Vector(sens).normalized()
    g = Vector(face)
    g = (g - d * g.dot(d)).normalized()
    p = Vector(depart)
    pas = longueur / (n - 1)
    points, normales, largeurs = [], [], []
    for i in range(n):
        t = i / (n - 1)
        points.append(p.copy())
        normales.append(g.copy())
        largeurs.append(largeur * profil(t, **forme_feuille))
        axe = d.cross(g).normalized()
        tourne = Quaternion(axe, -cambrure / (n - 1))
        d, g = tourne @ d, tourne @ g
        if vrille:
            g = Quaternion(d, vrille / (n - 1)) @ g
        p = p + d * pas
    return solide(points, normales, largeurs, nom_teinte, groupe, matrice, **options)


def courbe(points, n):
    """Courbe lisse passant par les points (Catmull-Rom), échantillonnée en n positions."""
    pts = [Vector(p) for p in points]
    pts = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    morceaux = len(pts) - 3
    sortie = []
    for i in range(n):
        x = i / (n - 1) * morceaux
        k = min(int(x), morceaux - 1)
        t = x - k
        a, b, c, d = pts[k : k + 4]
        sortie.append(0.5 * ((b * 2) + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t * t + (b * 3 - a - c * 3 + d) * t**3))
    return sortie


def tube(points, rayons, matiere, groupe, segments=14, nom="tube", matrice=None):
    """Tube fermé le long d'une suite de points (pattes, cœur de la queue)."""
    reperes = _reperes(points)
    sommets, faces = [], []
    for p, r, (u, v) in zip(points, rayons, reperes):
        for j in range(segments):
            a = 2 * math.pi * j / segments
            sommets.append(p + (u * math.cos(a) + v * math.sin(a)) * r)
    for i in range(len(points) - 1):
        for j in range(segments):
            a, b = i * segments + j, i * segments + (j + 1) % segments
            faces.append((a, b, b + segments, a + segments))
    faces.append(tuple(range(segments - 1, -1, -1)))
    faces.append(tuple(range((len(points) - 1) * segments, len(points) * segments)))
    maille = bpy.data.meshes.new(nom)
    maille.from_pydata(sommets, [], faces)
    maille.materials.append(matiere)
    for polygone in maille.polygons:
        polygone.use_smooth = True
    bm = bmesh.new()
    bm.from_mesh(maille)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(maille)
    bm.free()
    objet = bpy.data.objects.new(nom, maille)
    if matrice is not None:
        objet.matrix_world = matrice
    presenter.collection().objects.link(objet)
    return presenter.marquer(objet, groupe, False)


def _reperes(points):
    """Deux axes perpendiculaires à la courbe en chaque point, sans à-coup (transport parallèle)."""
    n = len(points)
    tangentes = [(points[min(i + 1, n - 1)] - points[max(i - 1, 0)]).normalized() for i in range(n)]
    u = tangentes[0].orthogonal().normalized()
    sortie = []
    for i in range(n):
        if i:
            axe = tangentes[i - 1].cross(tangentes[i])
            if axe.length > 1e-8:
                angle = tangentes[i - 1].angle(tangentes[i])
                u = Quaternion(axe.normalized(), angle) @ u
        u = (u - tangentes[i] * u.dot(tangentes[i])).normalized()
        sortie.append((u, tangentes[i].cross(u).normalized()))
    return sortie


def boule(centre, rayons, matiere, groupe, matrice=None, nom="boule", segments=20):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segments, v_segments=segments // 2, radius=1.0,
                              matrix=Matrix.Translation(Vector(centre)) @ Matrix.Diagonal((*rayons, 1.0)))
    maille = bpy.data.meshes.new(nom)
    bm.to_mesh(maille)
    bm.free()
    maille.materials.append(matiere)
    for polygone in maille.polygons:
        polygone.use_smooth = True
    objet = bpy.data.objects.new(nom, maille)
    if matrice is not None:
        objet.matrix_world = matrice
    presenter.collection().objects.link(objet)
    return presenter.marquer(objet, groupe, False)


# ---- Le renard ----------------------------------------------------------------------------
# Repère : debout sur z = 0, tourné vers -Y. Sa gauche est +X : c'est le côté que voit la caméra.

TETE = Vector((0.03, -0.84, 1.72))
M_TETE = (
    Matrix.Translation(TETE)
    @ Matrix.Rotation(math.radians(24), 4, "Z")   # la tête se tourne vers la caméra
    @ Matrix.Rotation(math.radians(-9), 4, "Y")   # et se penche un peu
    @ Matrix.Rotation(math.radians(-6), 4, "X")
    @ Matrix.Scale(1.2, 4)                        # grosse tête expressive : environ un tiers de la hauteur
)


def corps():
    f = Forme("corps", fondu=0.12)
    f.capsule((0, -0.36, 1.03), (0, 0.42, 0.99), 0.29, 0.26)          # poitrine -> croupe
    f.capsule((0, -0.40, 1.14), (0.01, -0.66, 1.50), 0.21, 0.17)      # cou
    for s in (1, -1):
        f.capsule((s * 0.17, -0.37, 0.98), (s * 0.17, -0.38, 0.66), 0.15, 0.10)   # épaules
        f.ellipsoide((s * 0.19, 0.36, 0.86), (0.15, 0.25, 0.27))                  # cuisses
        f.capsule((s * 0.19, 0.40, 0.74), (s * 0.19, 0.47, 0.50), 0.13, 0.09)
    return f


def tete():
    f = Forme("tete", M_TETE, fondu=0.1)
    f.ellipsoide((0, 0, 0), (0.33, 0.30, 0.27))
    for s in (1, -1):
        f.ellipsoide((s * 0.2, -0.06, -0.09), (0.18, 0.2, 0.15))     # pommettes larges
    f.capsule((0, -0.20, -0.10), (0, -0.43, -0.13), 0.15, 0.066)    # museau court
    return f


def habiller_corps(f):
    A, B = Vector((0, -0.36, 1.03)), Vector((0, 0.42, 0.99))
    # Dos et flancs : rangées qui filent vers l'arrière, les pointes un peu vers le bas.
    rangs = [(-0.04, 6, 0.56), (0.22, 6, 0.6), (0.5, 6, 0.6), (0.78, 5, 0.52)]
    for r, (u, combien, longueur) in enumerate(rangs):
        for k in range(combien):
            angle = math.radians(-112 + 224 * (k + 0.5 * (r % 2)) / combien)
            if angle > math.radians(116):
                continue
            cote = math.sin(angle)
            depart = A + (B - A) * u + Vector((math.sin(angle), 0, math.cos(angle))) * 0.5
            sens = Vector((0.12 * cote, 1.0, -0.4 * abs(cote) - 0.05))
            feuille_sur(
                f, depart, sens, longueur * HASARD.uniform(0.92, 1.1), HASARD.uniform(0.17, 0.2),
                ORANGES[(k + 2 * r) % 5], "dos", courbure=-math.copysign(0.75, cote) * abs(cote) + HASARD.uniform(-0.15, 0.15),
                leve=0.09, libre=0.74, chute=0.3, n=12,
            )
    # Crinière : du haut du cou vers le dos et les épaules.
    for k in range(7):
        angle = math.radians(-105 + 210 * k / 6)
        depart = Vector((0.01, -0.62, 1.46)) + Vector((math.sin(angle) * 0.3, 0.12, math.cos(angle) * 0.3))
        sens = Vector((0.3 * math.sin(angle), 0.8, -0.75 + 0.2 * math.cos(angle)))
        feuille_sur(f, depart, sens, 0.5, 0.15, ORANGES[(k + 1) % 5], "criniere",
                    courbure=-math.copysign(0.45, math.sin(angle) or 1), leve=0.085, libre=0.8, chute=0.3)
    # Poitrail crème : quatre rangées vers le bas, en pointe douce au milieu.
    for r, (z, combien, longueur, large) in enumerate([(1.02, 4, 0.36, 0.125), (1.16, 5, 0.36, 0.13), (1.3, 4, 0.34, 0.125), (1.43, 3, 0.3, 0.12)]):
        for k in range(combien):
            x = (k - (combien - 1) / 2) * 0.115
            depart = Vector((x, -0.9, z - 0.1 * abs(x)))
            sens = Vector((x * 1.1, 0.25, -1.0))
            feuille_sur(f, depart, sens, longueur * (1.12 - 0.9 * abs(x)), large, "creme" if (k + r) % 2 else "ivoire", "poitrail",
                        courbure=-2.2 * x, leve=0.075, libre=0.72, chute=0.45, forme_feuille=GOUTTE)
    # Épaules : feuilles rousses qui encadrent le poitrail.
    for s in (1, -1):
        for k in range(4):
            depart = Vector((s * (0.2 + 0.03 * k), -0.52 + 0.07 * k, 1.28 - 0.1 * k))
            sens = Vector((s * 0.25, 0.3 + 0.12 * k, -1.0))
            feuille_sur(f, depart, sens, 0.42, 0.14, ORANGES[(k + 3) % 5], "epaules", courbure=s * 0.45, leve=0.07, libre=0.75, chute=0.4)
        # Manchettes des pattes avant : des pointes vers le bas, par-dessus le brun.
        for k in range(5):
            a = 2 * math.pi * k / 5 + 0.3
            depart = Vector((s * 0.17 + 0.2 * math.cos(a), -0.375 + 0.2 * math.sin(a), 0.84))
            feuille_sur(f, depart, (0.1 * math.cos(a), 0.1 * math.sin(a), -1), 0.4, 0.1, ORANGES[k], "manchettes",
                        leve=0.06, libre=0.5, chute=0.1, n=9)
        # Cuisses : grandes feuilles vers le bas et l'arrière, puis pointes sur le jarret.
        for k in range(5):
            depart = Vector((s * 0.36, 0.2 + 0.08 * k, 1.0 - 0.05 * k))
            sens = Vector((0, 0.35 + 0.1 * k, -1.0))
            feuille_sur(f, depart, sens, 0.46, 0.15, ORANGES[(k + 1) % 5], "cuisses", courbure=s * 0.5, leve=0.07, libre=0.72, chute=0.3)
        for k in range(5):
            a = 2 * math.pi * k / 5
            depart = Vector((s * 0.19 + 0.18 * math.cos(a), 0.44 + 0.18 * math.sin(a), 0.66))
            feuille_sur(f, depart, (0.1 * math.cos(a), 0.15 + 0.1 * math.sin(a), -1), 0.34, 0.095, ORANGES[(k + 2) % 5], "manchettes",
                        leve=0.06, libre=0.5, chute=0.1, n=9)
        # Ventre crème, visible sous le flanc.
        for k in range(3):
            depart = Vector((s * 0.2, -0.05 + 0.2 * k, 0.6))
            feuille_sur(f, depart, (s * 0.15, 1.0, -0.1), 0.3, 0.1, "creme", "ventre", courbure=s * 0.3, leve=0.05, libre=0.8, n=9)


def habiller_tete(f):
    g = "tete"
    # Arrière du crâne et nuque : rangées qui filent vers l'arrière.
    for k in range(5):
        x = (k - 2) * 0.12
        feuille_sur(f, (x, 0.02, 0.3), (x * 0.9, 1, -0.55), 0.42, 0.115, ORANGES[k], g, courbure=-2.0 * x, leve=0.05, libre=0.8, chute=0.3)
    for s in (1, -1):
        for k in range(3):
            feuille_sur(f, (s * 0.31, 0.0 + 0.03 * k, 0.12 - 0.13 * k), (s * 0.35, 1, -0.15 - 0.2 * k), 0.4, 0.11, ORANGES[k + 2], g,
                        courbure=s * 0.3, leve=0.05, libre=0.75, chute=0.25)
    # Chanfrein : une plaque rousse du front à la truffe.
    feuille_sur(f, (0, -0.2, 0.2), (0, -1, -0.25), 0.33, 0.07, "clair", g, leve=0.01, forme_feuille=RUBAN, n=9)
    for s in (1, -1):
        # Front : plaques courbes qui montent et s'ouvrent vers les oreilles.
        for k, (x, z, dx, long_, large) in enumerate([(0.035, 0.16, 0.18, 0.44, 0.1), (0.1, 0.17, 0.5, 0.44, 0.105), (0.17, 0.15, 0.95, 0.42, 0.1)]):
            feuille_sur(f, (s * x, -0.27, z), (s * dx, 0.75, 0.75 - 0.25 * k), long_, large, ("clair", "orange", "roux")[k], g,
                        courbure=-s * (0.35 + 0.25 * k), leve=0.045, libre=0.86)
        # Arcade : un croissant roux qui suit le dessus de l'œil et file vers la tempe.
        feuille_sur(f, (s * 0.05, -0.3, 0.125), (s * 1.0, 0.2, 0.38), 0.46, 0.065, "roux", g, courbure=s * 0.9, leve=0.06, libre=0.8, chute=-0.2)
        # Pommettes rousses : pointes qui dépassent de la silhouette.
        for k in range(4):
            feuille_sur(f, (s * (0.21 + 0.03 * k), -0.2 + 0.05 * k, -0.03 - 0.05 * k), (s * 1.0, 0.5, 0.05 - 0.16 * k), 0.36 - 0.02 * k, 0.08,
                        ORANGES[k + 1], g, courbure=s * (0.25 - 0.2 * k), leve=0.06, libre=0.6, chute=0.15 * k)
        # Bas du visage crème : deux plaques qui partent du museau et suivent la joue, sous l'œil.
        for k in range(2):
            feuille_sur(f, (s * 0.05, -0.4, -0.125 - 0.065 * k), (s * 1.0, 0.75, -0.02 - 0.12 * k), 0.38, 0.07, "creme" if k else "ivoire", g,
                        courbure=-s * 0.15, pose=0.006, leve=0.02, n=10, creux=0.08, forme_feuille=dict(base=0.6, ventre=0.35, pointe=1.6))
        # Collerette crème : pointes en éventail qui dépassent de la joue, vers l'extérieur et l'arrière.
        for k in range(5):
            angle = math.radians(-12 + 13 * k)
            feuille_sur(f, (s * (0.17 + 0.025 * k), -0.24 + 0.05 * k, -0.1 - 0.035 * k), (s * math.cos(angle), 0.55, -math.sin(angle)),
                        0.34 - 0.015 * k, 0.065, "ivoire" if k % 2 else "creme", g, courbure=s * 0.2, leve=0.055, libre=0.45, chute=0.12 + 0.05 * k,
                        forme_feuille=dict(base=0.45, ventre=0.3, pointe=1.05))
        # Côtés du museau, crème, plaqués.
        feuille_sur(f, (s * 0.03, -0.46, -0.15), (s * 0.5, 1.0, -0.05), 0.24, 0.07, "ivoire", g, courbure=-s * 0.3, pose=0.005, leve=0.008,
                    forme_feuille=ECAILLE, n=9, creux=0.05)
    # Menton et gorge.
    for k in range(3):
        x = (k - 1) * 0.08
        feuille_sur(f, (x, -0.3, -0.25), (x * 1.5, 0.45, -1), 0.24, 0.08, "creme", g, courbure=-3 * x, leve=0.05, libre=0.55, chute=0.5, forme_feuille=GOUTTE, n=9)
    # Trois losanges crème sur le front, posés à plat sur les plaques.
    for x, long_, penche in ((-0.06, 0.1, 0.45), (0.0, 0.15, 0.0), (0.06, 0.1, -0.45)):
        feuille_sur(f, (x, -0.275, 0.175), (-penche, 0.5, 1), long_, 0.036, "ivoire", g, pose=0.045, leve=0.0, forme_feuille=LOSANGE, n=7, creux=0.0, bord=0.14,
                    epaisseur=0.007)
    # Truffe, sourire.
    m = M_TETE
    boule((0, -0.487, -0.112), (0.043, 0.032, 0.032), lisse("truffe", (0.035, 0.018, 0.014), 0.35), "tete", m, "truffe", 16)
    for s in (1, -1):
        points = [f.projeter(Vector((s * x, y, z))) for x, y, z in ((0.0, -0.49, -0.165), (0.02, -0.47, -0.195), (0.045, -0.445, -0.2), (0.064, -0.415, -0.186))]
        sourire = courbe(points, 8)
        normales = [f.normale(p) for p in sourire]
        solide([p + n_ * 0.024 for p, n_ in zip(sourire, normales)], normales, [0.007] * 8, "brun", "tete", m, epaisseur=0.006, creux=0.0, papier_vrai=False)
    yeux(f)
    oreilles()


def yeux(f):
    m = M_TETE
    ambre = lisse("iris", (0.86, 0.36, 0.02), 0.05)
    noir = lisse("pupille", (0.004, 0.003, 0.003), 0.05)
    eclat = lisse("eclat", (1, 1, 1), 0.2, 2.5)
    for s in (1, -1):
        centre = f.projeter(Vector((s * 0.15, -0.3, 0.03)))
        dehors = f.normale(centre)
        regard = (dehors + Vector((0, -0.55, 0.0))).normalized()
        tourne = regard.to_track_quat("-Y", "Z").to_matrix().to_4x4()
        plan = tourne.to_3x3()

        def pose(objet, recul, taille):
            objet.matrix_world = m @ Matrix.Translation(centre - dehors * recul) @ tourne @ Matrix.Diagonal((*taille, 1.0))
            return objet

        pose(boule((0, 0, 0), (1, 1, 1), lisse("tour_oeil", (0.03, 0.016, 0.012), 0.5), "yeux", nom="tour_oeil"), 0.03, (0.081, 0.05, 0.091))
        pose(boule((0, 0, 0), (1, 1, 1), ambre, "yeux", nom="iris"), 0.022, (0.072, 0.05, 0.082))
        pose(boule((0, 0, 0), (1, 1, 1), noir, "yeux", nom="pupille", segments=16), 0.012, (0.042, 0.046, 0.05))
        for dx, dz, r in ((-0.024, 0.03, 0.012), (0.022, -0.026, 0.006)):
            boule(centre + dehors * 0.028 + plan @ Vector((dx, 0, dz)), (r, r * 0.6, r), eclat, "yeux", m, "eclat", 10)
        # Paupière du dessus : un ruban brun continu, épais au milieu, devant l'œil : il mord sur le haut de l'iris
        # et finit en pointe vers la tempe.
        ligne, largeurs = [], []
        for k in range(11):
            a = math.radians(192 - 200 * k / 10)
            ouvert = max(0.0, math.sin(a))
            ligne.append(centre + plan @ Vector((s * math.cos(a) * 0.092, 0, -0.004 + math.sin(a) * 0.054)) + regard * (0.004 + 0.03 * ouvert))
            largeurs.append(0.007 + 0.02 * ouvert**0.7)
        for dx, dz, w in ((0.035, 0.016, 0.008), (0.065, 0.045, 0.005)):
            ligne.append(ligne[10] + plan @ Vector((s * dx, 0, dz)) - regard * 0.004)
            largeurs.append(w)
        solide(ligne, [regard] * len(ligne), largeurs, "brun", "yeux", m, epaisseur=0.016, creux=0.1, bord=0.3)


def oreilles():
    m = M_TETE
    for s in (1, -1):
        pied = Vector((s * 0.2, 0.06, 0.19))
        haut = Vector((s * 0.36, 0.05, 1.0)).normalized()
        avant = Vector((s * 0.45, -1.0, 0.1)).normalized()
        cote = haut.cross(avant).normalized()
        # Coque brune : grande feuille creusée, ouverte vers l'avant.
        feuille_libre(pied - haut * 0.06 - avant * 0.02, haut, avant, 0.62, 0.21, "brun", "oreilles", m, cambrure=0.22,
                      forme_feuille=dict(base=0.78, ventre=0.42, pointe=1.45), creux=-0.5, epaisseur=0.02, bord=0.12, double=True)
        # Pavillon crème : quatre feuilles larges en éventail, dans le creux.
        for k, (ecart, long_) in enumerate(((-0.42, 0.28), (-0.14, 0.42), (0.13, 0.4), (0.4, 0.26))):
            sens = (haut + cote * ecart).normalized()
            feuille_libre(pied + avant * (0.012 + 0.008 * (k % 2)) + cote * ecart * 0.12, sens, avant, long_, 0.085, "ivoire" if k % 2 else "creme",
                          "oreilles", m, cambrure=0.2, creux=-0.25, n=9, double=True, forme_feuille=dict(base=0.5, ventre=0.4, pointe=1.3))
        # Base rousse : deux feuilles qui recouvrent le pied du pavillon.
        for ecart, teinte_ in ((-0.75, "orange"), (0.75, "roux")):
            sens = (haut * 0.8 + cote * ecart).normalized()
            feuille_libre(pied - haut * 0.07 + avant * 0.045 + cote * ecart * 0.07, sens, avant, 0.26, 0.1, teinte_, "oreilles", m, cambrure=-0.15, creux=0.2, n=9)


def queue():
    controle = [(0.0, 0.50, 0.98), (0.03, 0.84, 0.80), (0.08, 1.26, 0.78), (0.10, 1.62, 1.10), (0.06, 1.70, 1.56),
                (-0.02, 1.48, 2.0), (-0.07, 1.1, 2.2), (-0.06, 0.8, 2.12)]
    N = 60
    axe = courbe(controle, N)
    reperes = _reperes(axe)

    def rayon(s):
        s = min(max(s, 0.0), 1.0)
        gonfle = max(0.0, math.sin(math.pi * min(1.0, s / 0.6))) ** 0.8
        return 0.11 + 0.25 * gonfle * (1 - 0.7 * max(0.0, (s - 0.5) / 0.5) ** 1.3) - 0.07 * max(0.0, (s - 0.8) / 0.2)

    coupe = int(N * 0.6)
    tube(axe[: coupe + 2], [rayon(i / (N - 1)) * 0.92 for i in range(coupe + 2)], papier("dessous", (0.36, 0.08, 0.02)), "queue", 16, "coeur_queue")
    bout = N - 5  # le cœur s'arrête avant le bout et s'effile : il ne doit pas dépasser des feuilles crème
    tube(axe[coupe:bout], [rayon(i / (N - 1)) * 0.9 * (1 - 0.8 * ((i - coupe) / (bout - 1 - coupe)) ** 2) for i in range(coupe, bout)],
         papier("dessous_creme", (0.8, 0.68, 0.46)), "queue", 16, "coeur_bout")

    def sur(s, phi, hauteur):
        x = min(max(s, 0.0), 1.0) * (N - 1)
        i = min(int(x), N - 2)
        t = x - i
        centre = axe[i].lerp(axe[i + 1], t)
        if s > 1.0:  # au-delà du bout : on prolonge tout droit
            centre = axe[-1] + (axe[-1] - axe[-2]).normalized() * (s - 1.0) * 3.2
        u = reperes[i][0].lerp(reperes[i + 1][0], t).normalized()
        v = reperes[i][1].lerp(reperes[i + 1][1], t).normalized()
        dehors = u * math.cos(phi) + v * math.sin(phi)
        return centre + dehors * (rayon(s) + hauteur), dehors

    # Grandes bandes : sept couronnes décalées, peu vrillées ; les pointes se décollent comme des flammes.
    couronnes = [(-0.04, 4, 0.4), (0.08, 5, 0.4), (0.2, 5, 0.4), (0.32, 5, 0.4), (0.44, 5, 0.38), (0.56, 4, 0.34), (0.66, 4, 0.33)]
    numero = 0
    for c, (debut, combien, etendue) in enumerate(couronnes):
        for k in range(combien):
            phi0 = 2 * math.pi * (k + 0.5 * (c % 2)) / combien + 0.35 * c
            vrille = HASARD.uniform(0.35, 0.6)
            fin = debut + etendue
            n = 16
            points, normales, largeurs = [], [], []
            for i in range(n):
                t = i / (n - 1)
                s = debut + (fin - debut) * t
                creme = debut >= 0.5
                p, dehors = sur(s, phi0 + vrille * t, 0.012 + 0.01 * c + (0.07 if creme else 0.15) * t**2.0)
                points.append(p)
                normales.append(dehors)
                largeurs.append(max(0.07 if creme else 0.1, rayon(min(s, 1.0)) * 1.15) * profil(t, base=0.55, ventre=0.42, pointe=1.25))
            nom = ("ivoire" if numero % 2 else "creme") if debut >= 0.5 else ORANGES[numero % 5]
            solide(points, normales, largeurs, nom, "queue", epaisseur=0.014, creux=0.28, bord=0.15)
            numero += 1


def pattes():
    brun = papier("papier_brun", TEINTES["brun"][0])
    posees = [
        ("avant_droite", [(-0.17, -0.38, 0.70), (-0.17, -0.39, 0.36), (-0.17, -0.405, 0.075)], (-0.17, -0.475, 0.0), 0.0),
        ("arriere_gauche", [(0.19, 0.45, 0.56), (0.19, 0.57, 0.33), (0.19, 0.5, 0.075)], (0.19, 0.43, 0.0), 0.0),
        ("arriere_droite", [(-0.19, 0.37, 0.56), (-0.19, 0.49, 0.33), (-0.19, 0.42, 0.075)], (-0.19, 0.35, 0.0), 0.0),
    ]
    for nom, os_, pied, _ in posees:
        ligne = courbe(os_, 12)
        tube(ligne, [0.118 - 0.036 * (i / 11) ** 0.7 for i in range(12)], brun, "pattes", 12, "patte_" + nom)
        patte_pied(Vector(pied), Vector((0, -1, 0)), brun)
    # Patte avant gauche levée : le coude part vers l'avant, le poignet retombe.
    ligne = courbe([(0.17, -0.4, 0.74), (0.185, -0.64, 0.7), (0.19, -0.78, 0.56), (0.185, -0.76, 0.42)], 14)
    tube(ligne, [0.12 - 0.04 * (i / 13) ** 0.7 for i in range(14)], brun, "pattes", 12, "patte_levee")
    patte_pied(Vector((0.185, -0.745, 0.33)), Vector((0, 0.35, -1)).normalized(), brun, pose=False)


def patte_pied(centre, avant, matiere, pose=True):
    """Pied : une forme commune large, trois doigts séparés par deux rainures."""
    avant = avant.normalized()
    cote = avant.cross(Vector((0, 0, 1)) if pose else Vector((1, 0, 0)))
    if cote.length < 1e-6:
        cote = Vector((1, 0, 0))
    cote.normalize()
    dessus = cote.cross(avant).normalized()
    if pose and dessus.z < 0:
        dessus, cote = -dessus, -cote
    repere = Matrix((cote, avant, dessus)).transposed().to_4x4()
    base = centre + (Vector((0, 0, 0.062)) if pose else Vector((0, 0, 0)))
    f = Forme("pied", Matrix.Translation(base) @ repere, fondu=0.03)
    f.ellipsoide((0, -0.02, 0), (0.108, 0.125, 0.062))
    for x in (-0.064, 0.0, 0.064):
        f.ellipsoide((x, 0.088 - abs(x) * 0.25, -0.008), (0.041, 0.066, 0.05))
    f.maillage(0.014, matiere, "pattes", retrait=0.0)


def construire():
    orange_dessous = papier("dessous", (0.36, 0.08, 0.02))
    if voulu("corps"):
        c = corps()
        c.maillage(0.03, orange_dessous, "corps")
        habiller_corps(c)
    if voulu("tete"):
        t = tete()
        t.maillage(0.02, papier("dessous_tete", (0.7, 0.2, 0.04)), "tete")
        habiller_tete(t)
    if voulu("queue"):
        queue()
    if voulu("pattes"):
        pattes()


if __name__ == "__main__":
    sortie, brouillon = presenter.arguments()
    presenter.vider()
    presenter.collection()
    construire()
    presenter.tout(sortie, brouillon)
