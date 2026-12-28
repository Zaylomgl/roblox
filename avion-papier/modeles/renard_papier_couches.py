"""Renard en papier en couches : essai dans la direction donnée par Théo le 28/12/2026.

Théo a envoyé une image d'exemple (reference/exemple-theo-renard-papier.png) : un renard
fait de bandes de papier superposées, très détaillé, posé sur un socle. Ce script n'en copie
ni la pose ni la composition : il reprend la TECHNIQUE (des centaines de « pétales » de
papier posés en couches sur des volumes) pour un renard assis, original, fait à la main ici.

Tout est de la vraie 3D : chaque pétale est une petite maille. Le script compte les triangles.

Usage : python3 renard_papier_couches.py <dossier de sortie> [brouillon]
Écrit renard-papier-couches.png et renard-papier-couches.json. Rendu Blender : rien n'est
dans le jeu.
"""
import json
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
COLLECTION = bpy.context.collection
HASARD = random.Random(11)
SOCLE = 0.24  # hauteur du dessus du socle

ORANGE, ORANGE_FONCE, ROUX = (0.92, 0.3, 0.04), (0.66, 0.16, 0.02), (0.98, 0.45, 0.08)
CREME, BRUN, OR = (0.97, 0.91, 0.78), (0.11, 0.07, 0.06), (1.0, 0.72, 0.2)
VERT_SOCLE, HERBE, ROUGE, JAUNE = (0.03, 0.16, 0.14), (0.55, 0.62, 0.1), (0.75, 0.1, 0.06), (1.0, 0.78, 0.1)

_MATIERES = {}


def papier(nom, rgb, rugosite=0.82, variation=0.1):
    """Papier mat, grain fin en relief, teinte légèrement différente d'un pétale à l'autre."""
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
    grain = arbre.nodes.new("ShaderNodeTexNoise")
    grain.inputs["Scale"].default_value = 38
    grain.inputs["Detail"].default_value = 9
    relief = arbre.nodes.new("ShaderNodeBump")
    relief.inputs["Strength"].default_value = 0.35
    relief.inputs["Distance"].default_value = 0.03
    arbre.links.new(reperes.outputs["Object"], grain.inputs["Vector"])
    arbre.links.new(grain.outputs["Fac"], relief.inputs["Height"])
    arbre.links.new(relief.outputs["Normal"], surface.inputs["Normal"])
    _MATIERES[nom] = m
    return m


def metal(nom, rgb):
    if nom not in _MATIERES:
        m = bpy.data.materials.new(nom)
        m.use_nodes = True
        surface = m.node_tree.nodes["Principled BSDF"]
        surface.inputs["Base Color"].default_value = (*rgb, 1)
        surface.inputs["Metallic"].default_value = 1.0
        surface.inputs["Roughness"].default_value = 0.28
        _MATIERES[nom] = m
    return _MATIERES[nom]


def verre(nom, rgb):
    if nom not in _MATIERES:
        m = bpy.data.materials.new(nom)
        m.use_nodes = True
        surface = m.node_tree.nodes["Principled BSDF"]
        surface.inputs["Base Color"].default_value = (*rgb, 1)
        surface.inputs["Roughness"].default_value = 0.05
        _MATIERES[nom] = m
    return _MATIERES[nom]


def lumiere(nom, rgb, force):
    cle = f"{nom}{force}"
    if cle not in _MATIERES:
        m = bpy.data.materials.new(cle)
        m.use_nodes = True
        surface = m.node_tree.nodes["Principled BSDF"]
        surface.inputs["Base Color"].default_value = (*rgb, 1)
        surface.inputs["Emission Color"].default_value = (*rgb, 1)
        surface.inputs["Emission Strength"].default_value = force
        _MATIERES[cle] = m
    return _MATIERES[cle]


# ---- Le pétale de papier : la brique de tout le modèle --------------------------------
def petale(origine, direction, normale, longueur, largeur, m, courbe=0.25, creux=0.18, torsion=0.0, n=6, epaisseur=0.014):
    """Bande de papier en forme de feuille : part de `origine`, s'étire vers `direction`, sa
    face regarde `normale`. `courbe` relève la pointe, `creux` marque le pli du milieu."""
    sommets, faces = [], []
    for i in range(n):
        t = i / n
        w = largeur * ((1 - t) ** 0.6) * (0.42 + 0.58 * min(1.0, t / 0.3))
        z = courbe * longueur * t * t
        sommets += [(-w, t * longueur, z - creux * w), (0.0, t * longueur, z), (w, t * longueur, z - creux * w)]
    sommets.append((0.0, longueur, courbe * longueur))
    for i in range(n - 1):
        a = 3 * i
        faces += [(a, a + 1, a + 4, a + 3), (a + 1, a + 2, a + 5, a + 4)]
    a = 3 * (n - 1)
    faces += [(a, a + 1, 3 * n), (a + 1, a + 2, 3 * n)]
    maille = bpy.data.meshes.new("petale")
    maille.from_pydata(sommets, [], faces)
    maille.update()
    maille.materials.append(m)
    for face in maille.polygons:
        face.use_smooth = True
    objet = bpy.data.objects.new("petale", maille)
    COLLECTION.objects.link(objet)
    y = Vector(direction).normalized()
    z = Vector(normale)
    z = z - y * z.dot(y)
    if z.length < 1e-5:
        z = y.orthogonal()
    z.normalize()
    x = y.cross(z)
    matrice = Matrix((x, y, z)).transposed().to_4x4()
    matrice.translation = Vector(origine)
    if torsion:
        matrice = matrice @ Matrix.Rotation(torsion, 4, "Y")
    objet.matrix_world = matrice
    plein = objet.modifiers.new("epaisseur", "SOLIDIFY")
    plein.thickness = epaisseur
    return objet


def boule(centre, rayons, m, lisse=True, segments=28):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=segments // 2, location=centre)
    objet = bpy.context.object
    objet.scale = rayons
    objet.data.materials.append(m)
    for face in objet.data.polygons:
        face.use_smooth = lisse
    return objet


def fuseau(a, b, rayon_a, rayon_b, m, sommets=14):
    a, b = Vector(a), Vector(b)
    bpy.ops.mesh.primitive_cone_add(vertices=sommets, radius1=rayon_a, radius2=rayon_b, depth=(b - a).length, location=(a + b) / 2)
    objet = bpy.context.object
    objet.rotation_euler = (b - a).to_track_quat("Z", "Y").to_euler()
    objet.data.materials.append(m)
    for face in objet.data.polygons:
        face.use_smooth = True
    return objet


def habiller(centre, rayons, sens, rangs, par_rang, longueur, largeur, matieres, zone=None, debut=2.5, fin=0.55, courbe=0.16, leve=0.05):
    """Couvre un ellipsoïde de pétales en rangs, comme des tuiles : ils coulent vers `sens`."""
    c, r = Vector(centre), Vector(rayons)
    d = Vector(sens).normalized()
    u = d.orthogonal().normalized()
    v = d.cross(u)
    poses = 0
    for rang in range(rangs):
        phi = debut + (fin - debut) * rang / max(1, rangs - 1)
        nombre = max(3, int(par_rang * math.sin(phi) + 0.5))
        for k in range(nombre):
            theta = (k + 0.5 * (rang % 2) + HASARD.uniform(-0.15, 0.15)) / nombre * 2 * math.pi
            autour = u * math.cos(theta) + v * math.sin(theta)
            p = d * math.cos(phi) + autour * math.sin(phi)
            point = c + Vector((p.x * r.x, p.y * r.y, p.z * r.z))
            if zone and not zone(p, point):
                continue
            normale = Vector((p.x / r.x, p.y / r.y, p.z / r.z)).normalized()
            tangente = d * math.sin(phi) - autour * math.cos(phi)
            tangente = Vector((tangente.x * r.x, tangente.y * r.y, tangente.z * r.z)).normalized()
            petale(
                point + normale * 0.02,
                tangente + normale * leve,
                normale,
                longueur * HASARD.uniform(0.82, 1.2),
                largeur * HASARD.uniform(0.85, 1.15),
                HASARD.choice(matieres),
                courbe * HASARD.uniform(0.6, 1.3),
                torsion=HASARD.uniform(-0.25, 0.25),
            )
            poses += 1
    return poses


def spline(points, t):
    """Courbe douce (Catmull-Rom) passant par les points, t de 0 à 1 ; rend le point et la tangente."""
    n = len(points) - 1
    x = min(max(t, 0.0), 0.9999) * n
    i = int(x)
    f = x - i
    p0, p1, p2, p3 = (Vector(points[max(0, min(n, i + k))]) for k in (-1, 0, 1, 2))
    point = 0.5 * ((2 * p1) + (-p0 + p2) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f * f + (-p0 + 3 * p1 - 3 * p2 + p3) * f ** 3)
    tangente = 0.5 * ((-p0 + p2) + 2 * (2 * p0 - 5 * p1 + 4 * p2 - p3) * f + 3 * (-p0 + 3 * p1 - 3 * p2 + p3) * f * f)
    return point, tangente.normalized()


# ---- Le renard ----------------------------------------------------------------------
def renard():
    o, fo, rx = papier("orange", ORANGE), papier("orange_fonce", ORANGE_FONCE), papier("roux", ROUX)
    cr, br, gold = papier("creme", CREME, 0.86, 0.05), papier("brun", BRUN, 0.7, 0.12), metal("or", OR)
    z0 = SOCLE

    # Volumes de dessous : ils bouchent les jours entre les pétales.
    boule((0, 0.45, z0 + 0.95), (0.84, 1.0, 0.98), fo)  # arrière-train
    boule((0, -0.2, z0 + 1.45), (0.62, 0.62, 0.8), fo)  # poitrail
    for s in (-1, 1):
        boule((s * 0.7, 0.4, z0 + 0.62), (0.4, 0.66, 0.6), fo)  # cuisses

    # Corps : rangs de pétales roux qui coulent vers le bas et l'arrière.
    habiller((0, 0.45, z0 + 0.95), (0.86, 1.02, 1.0), (0, 0.35, -1), 7, 15, 0.56, 0.2, (o, o, rx, fo),
             zone=lambda p, pt: pt.z > z0 + 0.25 and not (pt.y < -0.1 and abs(pt.x) < 0.5))
    for s in (-1, 1):
        habiller((s * 0.7, 0.4, z0 + 0.62), (0.42, 0.68, 0.62), (0, 0.5, -1), 4, 9, 0.44, 0.17, (o, rx, fo),
                 zone=lambda p, pt, s=s: pt.z > z0 + 0.2 and pt.x * s > 0.35)
    # Jabot : longs pétales crème en couches sur le poitrail.
    habiller((0, -0.2, z0 + 1.45), (0.64, 0.64, 0.82), (0, -0.3, -1), 6, 11, 0.74, 0.2, (cr,),
             zone=lambda p, pt: pt.y < 0.05 and pt.z > z0 + 0.7, debut=2.3, fin=0.7, courbe=0.3, leve=0.14)
    # Épaules et encolure rousses.
    habiller((0, -0.1, z0 + 1.6), (0.68, 0.7, 0.8), (0, 0.4, -1), 4, 12, 0.5, 0.19, (o, rx, fo),
             zone=lambda p, pt: pt.y > -0.05, debut=2.4, fin=1.2)

    # Pattes avant sombres, avec doigts.
    for s in (-1, 1):
        fuseau((s * 0.34, -0.58, z0 + 1.2), (s * 0.36, -0.72, z0 + 0.22), 0.2, 0.14, br)
        boule((s * 0.36, -0.86, z0 + 0.12), (0.19, 0.27, 0.12), br)
        for k in (-1, 0, 1):
            boule((s * 0.36 + k * 0.11, -1.07, z0 + 0.09), (0.062, 0.1, 0.075), br, segments=12)
        for k in range(4):  # manchettes rousses qui retombent sur la patte
            a = (k - 1.5) * 0.5
            petale((s * 0.34 + math.sin(a) * 0.2, -0.6 - math.cos(a) * 0.16, z0 + 1.15), (math.sin(a) * 0.25, -0.2, -1),
                   (math.sin(a), -math.cos(a), 0), 0.5, 0.15, HASARD.choice((o, rx)), 0.2)
        boule((s * 0.72, -0.28, z0 + 0.12), (0.2, 0.34, 0.12), br)  # pied arrière
        for k in (-1, 0, 1):
            boule((s * 0.72 + k * 0.11, -0.58, z0 + 0.09), (0.062, 0.1, 0.075), br, segments=12)

    # Tête, levée et tournée vers la gauche de l'image.
    tete = Vector((-0.12, -0.6, z0 + 2.62))
    face = Vector((-0.3, -0.86, 0.34)).normalized()
    cote = face.cross(Vector((0, 0, 1))).normalized()  # droite du renard
    haut = cote.cross(face).normalized()
    boule(tete, (0.74, 0.76, 0.68), o)
    habiller(tete, (0.76, 0.78, 0.7), -face, 5, 14, 0.42, 0.17, (o, o, rx),
             zone=lambda p, pt: (pt - tete).dot(face) < 0.38, debut=2.75, fin=0.9, courbe=0.2)
    def devant(pt):
        return (pt - tete).normalized().dot(face)

    def hauteur_visage(pt):
        return (pt - tete).dot(haut)

    habiller(tete, (0.77, 0.79, 0.71), -face, 3, 18, 0.27, 0.11, (o, rx, o),
             zone=lambda p, pt: 0.36 <= devant(pt) < 0.84 and hauteur_visage(pt) > -0.08, debut=2.62, fin=2.05, courbe=0.12, leve=0.03)
    habiller(tete, (0.77, 0.79, 0.71), -face, 3, 18, 0.3, 0.12, (cr,),
             zone=lambda p, pt: 0.3 <= devant(pt) < 0.84 and hauteur_visage(pt) <= -0.08, debut=2.62, fin=2.0, courbe=0.14, leve=0.04)
    # Museau crème et truffe.
    museau = fuseau(tete + face * 0.4 - haut * 0.2, tete + face * 1.1 - haut * 0.1, 0.31, 0.085, cr, 6)
    for facette in museau.data.polygons:
        facette.use_smooth = False  # museau à pans, comme du papier plié
    boule(tete + face * 1.12 - haut * 0.07, (0.105, 0.105, 0.09), verre("truffe", (0.02, 0.015, 0.015)), segments=16)
    fuseau(tete + face * 1.04 - haut * 0.17, tete + face * 0.78 - haut * 0.3, 0.012, 0.008, br, 5)  # trait de la bouche
    for s in (-1, 1):
        for k in (-1, 0, 1):  # moustaches
            fuseau(tete + face * 0.86 + cote * s * 0.14 - haut * 0.14, tete + face * 0.8 + cote * s * 0.78 - haut * (0.12 - k * 0.13), 0.009, 0.004, br, 5)
    petale(tete + face * 0.3 + haut * 0.2, face + haut * 0.05, haut, 0.82, 0.16, o, -0.12, 0.3)  # chanfrein roux
    for s in (-1, 1):
        # Joues : éventail de pétales crème vers l'arrière et le bas.
        for k in range(5):
            a = -0.5 + k * 0.38
            sens = cote * s * 1.0 - face * 0.25 - haut * (0.15 + 0.3 * k / 5) + haut * math.sin(a) * 0.2
            petale(tete + face * (0.42 - 0.05 * k) + cote * s * 0.36 - haut * (0.1 + 0.07 * k), sens, face * 0.5 + cote * s,
                   0.5 - 0.03 * k, 0.14, cr, 0.3, torsion=s * 0.2)
        # Œil : contour sombre en amande, iris ambre brillant, pupille, reflet.
        oeil = tete + face * 0.62 + cote * s * 0.3 + haut * 0.1
        amande = boule(oeil, (0.24, 0.06, 0.15), br, segments=20)
        # l'amande est penchée : le coin extérieur de l'œil remonte, comme chez un renard
        amande.rotation_euler = (face.to_track_quat("-Y", "Z") @ Quaternion((0, 1, 0), -s * 0.32)).to_euler()
        boule(oeil + face * 0.03, (0.135, 0.135, 0.135), verre("iris", (0.62, 0.26, 0.02)), segments=20)
        boule(oeil + face * 0.085, (0.1, 0.1, 0.1), verre("pupille", (0.01, 0.01, 0.01)), segments=14)
        boule(oeil + face * 0.17 + cote * 0.05 + haut * 0.055, (0.04,) * 3, lumiere("reflet", (1, 1, 1), 2), segments=10)
        petale(oeil + cote * s * 0.14, cote * s + haut * 0.42 - face * 0.15, face, 0.34, 0.06, br, 0.1, 0.1)  # trait de l'œil
        petale(oeil + haut * 0.18 - cote * s * 0.1, cote * s + haut * 0.1, face + haut * 0.4, 0.32, 0.06, o, 0.05, 0.2)  # arcade
        # Oreille : fond sombre, pavillon roux, éventail crème à l'intérieur.
        pied = tete + cote * s * 0.44 + haut * 0.5 - face * 0.08
        pointe = (haut * 1.0 + cote * s * 0.42 - face * 0.12).normalized()
        petale(pied - face * 0.05, pointe, face, 1.22, 0.47, br, -0.08, 0.34, n=7)
        petale(pied + face * 0.01, pointe, face, 1.08, 0.4, o, -0.08, 0.36, n=7)
        for k in range(4):
            ecart = (k - 1.5) * 0.22
            petale(pied + face * 0.05 + haut * 0.06, pointe + cote * ecart * 0.9, face, 0.62 - abs(ecart) * 0.5, 0.11, cr, -0.1, 0.2)
    # Losange doré du front et mèche.
    petale(tete + face * 0.64 + haut * 0.36, haut, face, 0.2, 0.07, gold, 0, 0.0, n=3, epaisseur=0.02)
    petale(tete + face * 0.64 + haut * 0.36, -haut, face, 0.14, 0.07, gold, 0, 0.0, n=3, epaisseur=0.02)
    for k in (-1, 0, 1):
        petale(tete + haut * 0.62 + face * 0.18 + cote * k * 0.1, haut * 0.6 + face * 0.5 + cote * k * 0.25, face, 0.4, 0.1, HASARD.choice((o, rx)), 0.5)

    # Queue : une grande volute de bandes, pointes crème, quelques-unes doublées d'or.
    trace = [(0.3, 1.15, z0 + 0.75), (1.55, 1.6, z0 + 1.0), (2.7, 1.35, z0 + 2.0), (2.85, 1.0, z0 + 3.3), (2.05, 0.85, z0 + 4.15), (0.95, 0.8, z0 + 4.25), (0.4, 0.8, z0 + 3.7)]
    bandes = 110
    for i in range(bandes):
        t = i / bandes
        point, tangente = spline(trace, t * 0.98)
        a = tangente.orthogonal().normalized()
        b = tangente.cross(a)
        angle = i * 2.399963 + HASARD.uniform(-0.2, 0.2)
        dehors = a * math.cos(angle) + b * math.sin(angle)
        epaisseur_queue = 0.16 + 0.36 * math.sin(math.pi * min(1.0, t * 1.15)) ** 0.7
        longueur = (0.9 + 1.0 * math.sin(math.pi * t) ** 0.6) * HASARD.uniform(0.85, 1.15)
        if t > 0.74:
            m = cr
        elif t > 0.66:
            m = HASARD.choice((cr, rx))
        else:
            m = HASARD.choice((o, o, rx, fo))
        depart = point + dehors * epaisseur_queue * 0.55
        sens = tangente * 1.0 + dehors * 0.3
        petale(depart, sens, dehors, longueur, 0.2 + 0.1 * math.sin(math.pi * t), m, 0.3, 0.22, torsion=HASARD.uniform(-0.3, 0.3), n=7)
        if i % 6 == 0 and t < 0.7:
            petale(depart - dehors * 0.012, sens, dehors, longueur * 1.03, 0.235 + 0.1 * math.sin(math.pi * t), gold, 0.3, 0.22, n=7, epaisseur=0.008)
    for i in range(16):  # âme de la queue
        point, _ = spline(trace, i / 16)
        r = 0.16 + 0.3 * math.sin(math.pi * min(1.0, i / 16 * 1.15)) ** 0.7
        boule(point, (r, r, r), fo, segments=14)


# ---- Le socle et son petit décor ------------------------------------------------------
def socle():
    vert, gold = papier("vert_socle", VERT_SOCLE, 0.9, 0.04), metal("or", OR)
    bpy.ops.mesh.primitive_cylinder_add(vertices=72, radius=2.75, depth=SOCLE, location=(0, 0.35, SOCLE / 2))
    bpy.context.object.data.materials.append(vert)
    bpy.ops.mesh.primitive_cylinder_add(vertices=72, radius=3.0, depth=0.2, location=(0, 0.35, -0.1))
    bpy.context.object.data.materials.append(vert)
    for rayon, hauteur in ((2.75, SOCLE), (3.0, 0.0)):
        bpy.ops.mesh.primitive_torus_add(major_radius=rayon, minor_radius=0.022, location=(0, 0.35, hauteur), major_segments=96, minor_segments=8)
        bpy.context.object.data.materials.append(gold)
    herbe, feuille, feuille2 = papier("herbe", HERBE, 0.8, 0.18), papier("feuille", ROUGE, 0.8, 0.2), papier("feuille2", (0.95, 0.5, 0.08), 0.8, 0.2)
    for cx, cy in ((-1.9, -0.6), (1.75, -0.9), (2.1, 0.5), (-2.2, 0.9), (-1.1, -1.55), (1.0, -1.7)):  # touffes d'herbe
        for _ in range(7):
            a = HASARD.uniform(0, 2 * math.pi)
            petale((cx + math.cos(a) * 0.1, cy + math.sin(a) * 0.1, SOCLE), (math.cos(a) * 0.35, math.sin(a) * 0.35, 1),
                   (math.cos(a), math.sin(a), 0), HASARD.uniform(0.35, 0.8), 0.045, herbe, 0.25, 0.3)
    for _ in range(16):  # feuilles tombées, simples, posées à plat
        a = HASARD.uniform(0, 2 * math.pi)
        d = HASARD.uniform(1.3, 2.55)
        b = HASARD.uniform(0, 2 * math.pi)
        petale((math.cos(a) * d, 0.35 + math.sin(a) * d * 0.95, SOCLE + 0.012), (math.cos(b), math.sin(b), 0.04), (0, 0, 1),
               HASARD.uniform(0.3, 0.46), 0.13, HASARD.choice((feuille, feuille2)), 0.12, 0.35)
    fleur, coeur = papier("fleur", (0.45, 0.62, 0.98), 0.8, 0.1), papier("coeur", JAUNE, 0.7, 0.05)
    for cx, cy in ((-1.45, -1.15), (1.5, -1.3), (-2.0, 0.2)):  # petites fleurs bleues
        fuseau((cx, cy, SOCLE), (cx, cy, SOCLE + 0.3), 0.02, 0.02, herbe, 6)
        for k in range(6):
            a = k / 6 * 2 * math.pi
            petale((cx, cy, SOCLE + 0.3), (math.cos(a), math.sin(a), 0.35), (0, 0, 1), 0.2, 0.07, fleur, 0.3, 0.3, n=4)
        boule((cx, cy, SOCLE + 0.33), (0.045, 0.045, 0.035), coeur, segments=10)


def envol():
    """Quelques feuilles de papier et paillettes d'or en suspension : le petit effet de la scène."""
    feuille, feuille2, gold = papier("feuille", ROUGE, 0.8, 0.2), papier("feuille2", (0.95, 0.5, 0.08), 0.8, 0.2), metal("or", OR)
    for x, y, z in ((-1.9, -0.6, 3.5), (2.5, -1.3, 1.7), (-2.4, 0.2, 2.0), (1.3, -1.7, 4.1), (3.7, 0.1, 2.9), (-1.2, -1.5, 1.3), (0.2, -1.2, 4.6)):
        sens = Vector((HASARD.uniform(-1, 1), HASARD.uniform(-1, 1), HASARD.uniform(-0.6, 0.6)))
        petale((x, y, z), sens, (HASARD.uniform(-0.5, 0.5), -1, HASARD.uniform(-0.3, 0.6)), HASARD.uniform(0.28, 0.42), 0.12,
               HASARD.choice((feuille, feuille2)), 0.3, 0.35)
    for _ in range(22):
        a, d = HASARD.uniform(0, 2 * math.pi), HASARD.uniform(1.2, 3.4)
        position = (0.9 + math.cos(a) * d, 0.3 + math.sin(a) * d * 0.5 - 0.6, HASARD.uniform(0.6, 4.9))
        petale(position, (HASARD.uniform(-1, 1), HASARD.uniform(-1, 1), 1), (0, -1, 0.3), HASARD.uniform(0.05, 0.1), 0.03, gold, 0.0, 0.0, n=3, epaisseur=0.006)


def triangles():
    graphe = bpy.context.evaluated_depsgraph_get()
    total = pieces = 0
    for objet in bpy.data.objects:
        if objet.type == "MESH" and not objet.name.startswith("_decor_"):
            donnees = objet.evaluated_get(graphe).to_mesh()
            donnees.calc_loop_triangles()
            total += len(donnees.loop_triangles)
            pieces += 1
            objet.evaluated_get(graphe).to_mesh_clear()
    return total, pieces


def studio(largeur, hauteur, echantillons):
    scene = bpy.context.scene
    bpy.ops.mesh.primitive_plane_add(size=80, location=(0, 0, -0.2))
    table = bpy.context.object
    table.name = "_decor_table"
    table.data.materials.append(papier("table", (0.2, 0.11, 0.06), 0.7, 0.02))
    monde = bpy.data.worlds.new("fond")
    monde.use_nodes = True
    monde.node_tree.nodes["Background"].inputs[0].default_value = (0.02, 0.09, 0.09, 1)
    monde.node_tree.nodes["Background"].inputs[1].default_value = 0.4
    scene.world = monde
    for _ in range(46):  # lumières floues du fond, loin derrière
        x, z = HASARD.uniform(-24, 24), HASARD.uniform(0.5, 22)
        y = HASARD.uniform(26, 48)
        bpy.ops.mesh.primitive_circle_add(vertices=20, radius=HASARD.uniform(0.2, 0.5), fill_type="NGON", location=(x, y, z), rotation=(math.pi / 2, 0, 0))
        disque = bpy.context.object
        disque.name = "_decor_lueur"
        disque.data.materials.append(lumiere("fond" + str(HASARD.randint(0, 2)), HASARD.choice(((1.0, 0.55, 0.12), (1.0, 0.75, 0.25), (0.9, 0.3, 0.08))), HASARD.choice((0.8, 1.4, 2.2))))
    cible = Vector((1.0, 0.45, SOCLE + 2.15))
    for position, energie, couleur, taille in (
        ((-5.5, -5.0, 8.0), 800, (1.0, 0.88, 0.7), 5),  # lumière principale, chaude, en haut à gauche
        ((5.0, 6.5, 5.5), 900, (1.0, 0.72, 0.42), 4),  # contre-jour doré
        ((5.5, -6.0, 2.0), 110, (0.6, 0.8, 1.0), 6),  # appoint froid
    ):
        bpy.ops.object.light_add(type="AREA", location=position)
        lampe = bpy.context.object
        lampe.data.energy = energie
        lampe.data.color = couleur
        lampe.data.size = taille
        lampe.rotation_euler = (cible - lampe.location).to_track_quat("-Z", "Y").to_euler()
    bpy.ops.object.camera_add(location=(-3.0, -13.4, 4.3))
    camera = bpy.context.object
    camera.rotation_euler = (cible - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.lens = 62
    camera.data.dof.use_dof = True
    camera.data.dof.focus_distance = (Vector((-0.1, -0.7, SOCLE + 2.6)) - camera.location).length
    camera.data.dof.aperture_fstop = 0.24  # ouverture irréaliste, voulue : le sujet est grand, on veut un fond très flou
    scene.camera = camera
    scene.render.engine = "CYCLES"
    scene.cycles.samples = echantillons
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y = largeur, hauteur
    scene.view_settings.view_transform = "Standard"


def principal(sortie, brouillon=False):
    os.makedirs(sortie, exist_ok=True)
    renard()
    socle()
    envol()
    bpy.context.view_layer.update()
    total, pieces = triangles()
    largeur, hauteur, echantillons = (520, 650, 20) if brouillon else (1040, 1300, 96)
    studio(largeur, hauteur, echantillons)
    bpy.context.scene.render.filepath = os.path.join(sortie, "renard-papier-couches.png")
    bpy.ops.render.render(write_still=True)
    json.dump({"triangles": total, "pieces": pieces}, open(os.path.join(sortie, "renard-papier-couches.json"), "w"), indent=1)
    print(json.dumps({"triangles": total, "pieces": pieces}))


if __name__ == "__main__":
    arguments = [a for a in sys.argv[1:] if not a.endswith(".py")]
    principal(arguments[0], len(arguments) > 1 and arguments[1] == "brouillon")
