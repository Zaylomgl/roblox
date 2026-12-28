"""Animaux poussés : le renard des essais, retravaillé dans les trois styles.

Demande de Théo du 28/12/2026 : « travaille encore plus les animaux, je veux des animaux
extraordinaires, avec des effets, des détails ».

Pour chaque style (rond, cube, papier plié), trois images du même renard :
  1. l'essai d'hier, tel quel (fabriques de styles_animaux.py) ;
  2. la version détaillée : jabot, joues, vrais yeux, oreilles doublées, queue touffue,
     pattes avec coussinets, moustaches, une patte levée ;
  3. la version légendaire : la même, avec ses effets (marques lumineuses, gemme, collier,
     couronne flottante, aura au sol, étincelles, trois queues).

Usage : python3 animaux_pousses.py <dossier de sortie> [brouillon]
Écrit neuf images et la planche animaux-pousses.jpg. Rendus Blender : rien n'est dans le jeu.
Toutes les formes sont faites à la main dans ce script ; le renard à plusieurs queues est un
motif de conte ancien, sans rapport avec un personnage existant.
"""
import json
import math
import os
import random
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import styles_animaux as A  # noqa: E402

boule, bloc, facette, cone, mat = A.boule, A.bloc, A.facette, A.cone, A.mat

ORANGE, CREME, BRUN = (0.93, 0.34, 0.05), (0.97, 0.92, 0.82), (0.2, 0.1, 0.06)
AMBRE, OR, TURQUOISE, VIOLET = (1.0, 0.62, 0.1), (1.0, 0.72, 0.18), (0.1, 0.95, 0.85), (0.72, 0.4, 1.0)


def lueur(nom, rgb, force=3.0, alpha=1.0):
    """Matière lumineuse (les effets). alpha < 1 : voile de lumière traversé par le regard."""
    cle = f"{nom}_{force}_{alpha}"
    if cle in A.MATS:
        return A.MATS[cle]
    m = bpy.data.materials.new(cle)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Emission Color"].default_value = (*rgb, 1)
    b.inputs["Emission Strength"].default_value = force
    b.inputs["Alpha"].default_value = alpha
    b.inputs["Roughness"].default_value = 0.4
    A.MATS[cle] = m
    return m


def metal(nom, rgb):
    cle = "metal_" + nom
    if cle not in A.MATS:
        m = bpy.data.materials.new(cle)
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (*rgb, 1)
        b.inputs["Metallic"].default_value = 1.0
        b.inputs["Roughness"].default_value = 0.22
        A.MATS[cle] = m
    return A.MATS[cle]


def tore(pos, grand, petit, m, rot=None, lisse=True):
    bpy.ops.mesh.primitive_torus_add(major_radius=grand, minor_radius=petit, location=pos, major_segments=48, minor_segments=10)
    return A.fini(bpy.context.object, m, lisse, 0, rot)


def tige(a, b, rayon, m, sommets=8):
    """Cylindre fin entre deux points (moustaches)."""
    a, b = Vector(a), Vector(b)
    bpy.ops.mesh.primitive_cylinder_add(vertices=sommets, radius=rayon, depth=(b - a).length, location=(a + b) / 2)
    o = bpy.context.object
    o.rotation_euler = (b - a).to_track_quat("Z", "Y").to_euler()
    return A.fini(o, m, True)


def maille(nom, sommets, faces, m, lisse=False):
    donnees = bpy.data.meshes.new(nom)
    donnees.from_pydata(sommets, [], faces)
    donnees.update()
    o = bpy.data.objects.new(nom, donnees)
    bpy.context.collection.objects.link(o)
    donnees.materials.append(m)
    for face in donnees.polygons:
        face.use_smooth = lisse
    return o


def gemme(pos, taille, m, etire=1.5):
    """Octaèdre : gemme, éclat, étoile de papier."""
    x, y, z = pos
    t = taille
    s = [(x + t, y, z), (x - t, y, z), (x, y + t, z), (x, y - t, z), (x, y, z + t * etire), (x, y, z - t * etire)]
    f = [(0, 2, 4), (2, 1, 4), (1, 3, 4), (3, 0, 4), (2, 0, 5), (1, 2, 5), (3, 1, 5), (0, 3, 5)]
    return maille("gemme", s, f, m)


def etincelle(pos, taille, m):
    """Étoile à quatre branches, vue de face."""
    x, y, z = pos
    for dx, dz in ((1.0, 0.16), (0.16, 1.0)):
        s = [
            (x + taille * dx, y, z), (x - taille * dx, y, z), (x, y + taille * 0.1, z),
            (x, y - taille * 0.1, z), (x, y, z + taille * dz), (x, y, z - taille * dz),
        ]
        f = [(0, 2, 4), (2, 1, 4), (1, 3, 4), (3, 0, 4), (2, 0, 5), (1, 2, 5), (3, 1, 5), (0, 3, 5)]
        maille("etincelle", s, f, m)


# ---- Effets de la version légendaire (formes propres à chaque style) -----------------
def effets(style):
    hasard = random.Random(7)
    or_l, turq, viol = lueur("or", OR, 2.1), lueur("turquoise", TURQUOISE, 2.1), lueur("violet", VIOLET, 2.1)
    # aura au sol : deux anneaux et un disque de lumière
    if style == "rond":
        tore((0, 0.1, 0.03), 1.75, 0.045, turq)
        tore((0, 0.1, 0.03), 2.15, 0.025, or_l)
    elif style == "cube":
        for demi, e, m in ((1.75, 0.09, turq), (2.15, 0.05, or_l)):
            for sx, sy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                taille = (e, 2 * demi + e, e) if sx else (2 * demi + e, e, e)
                bloc((sx * demi, 0.1 + sy * demi, 0.04), taille, m, 0.01)
    else:
        for k in range(12):
            a = k / 12 * 2 * math.pi
            cone((1.9 * math.cos(a), 0.1 + 1.9 * math.sin(a), 0.06), 0.2, 0.34, turq if k % 2 else or_l, 3, rot=(math.pi / 2, 0, a + math.pi / 2))
    bpy.ops.mesh.primitive_circle_add(vertices=48, radius=1.7, fill_type="NGON", location=(0, 0.1, 0.015))
    A.fini(bpy.context.object, lueur("disque", TURQUOISE, 0.45, 0.12), True)
    # colonne de lumière très légère
    bpy.ops.mesh.primitive_cone_add(vertices=32, radius1=1.6, radius2=1.2, depth=3.4, location=(0, 0.1, 1.7), end_fill_type="NOTHING")
    A.fini(bpy.context.object, lueur("colonne", TURQUOISE, 0.5, 0.025), True)
    # étincelles et éclats autour de l'animal
    for _ in range(18):
        a = hasard.uniform(0, 2 * math.pi)
        d = hasard.uniform(1.5, 2.5)
        p = (d * math.cos(a), 0.1 + d * math.sin(a) * 0.7, hasard.uniform(0.4, 3.9))
        t = hasard.uniform(0.08, 0.2)
        m = hasard.choice((or_l, turq, viol))
        if style == "rond":
            etincelle(p, t * 1.3, m) if hasard.random() < 0.6 else boule(p, (t * 0.4,) * 3, m, 12)
        elif style == "cube":
            if hasard.random() < 0.5:
                bloc(p, (t * 0.7,) * 3, m, 0.01, rot=(a, a * 0.5, 0.4))
            else:
                bloc(p, (t * 1.5, t * 0.35, t * 0.35), m, 0.01)
                bloc(p, (t * 0.35, t * 0.35, t * 1.5), m, 0.01)
        else:
            gemme(p, t * 0.6, m, 1.8)
    # couronne flottante au-dessus de la tête
    if style == "rond":
        tore((0, -0.1, 3.95), 0.5, 0.045, metal("or", OR))
        for k in range(5):
            a = k / 5 * 2 * math.pi
            boule((0.5 * math.cos(a), -0.1 + 0.5 * math.sin(a), 4.08), (0.085,) * 3, turq if k % 2 else viol, 12)
    elif style == "cube":
        for k in range(8):
            a = k / 8 * 2 * math.pi
            haut = 0.34 if k % 2 == 0 else 0.2
            bloc((0.55 * math.cos(a), -0.1 + 0.55 * math.sin(a), 3.85 + haut / 2), (0.2, 0.2, haut), metal("or", OR), 0.02, rot=(0, 0, a))
        bloc((0, -0.66, 4.02), (0.14, 0.1, 0.14), turq, 0.02)
    else:
        for k in range(6):
            a = k / 6 * 2 * math.pi
            cone((0.5 * math.cos(a), -0.1 + 0.5 * math.sin(a), 3.98), 0.17, 0.5, metal("or", OR), 3, rot=(0, 0, a))


# ---- Style A : rond, façon peluche ---------------------------------------------------
def renard_rond(niveau):
    o, cr, br = mat("Porange", ORANGE, 0.5), mat("Pcreme", CREME, 0.6), mat("Pbrun", BRUN, 0.5)
    rose, noir, blanc = A.ROSE(), A.NOIR(), A.BLANC()
    legendaire = niveau >= 3
    bout = lueur("turquoise", TURQUOISE, 2.1) if legendaire else cr
    boule((0, 0.05, 0.8), (0.74, 0.7, 0.76), o)  # corps
    boule((0, -0.32, 0.72), (0.5, 0.42, 0.56), cr)  # ventre
    for dx, dz, r in ((0, 1.2, 0.21), (-0.18, 1.12, 0.17), (0.18, 1.12, 0.17), (-0.1, 0.99, 0.15), (0.1, 0.99, 0.15), (0, 0.88, 0.13)):
        boule((dx, -0.64, dz), (r, r * 0.8, r * 1.15), cr)  # jabot
    boule((0, -0.1, 1.9), (1.0, 0.9, 0.88), o)  # tête
    boule((0, -0.8, 1.56), (0.46, 0.34, 0.3), cr)  # museau
    boule((0, -1.11, 1.65), (0.1, 0.07, 0.075), noir)  # truffe
    boule((0, -1.05, 1.44), (0.075, 0.04, 0.03), br)  # bouche
    boule((0, -1.03, 1.38), (0.055, 0.04, 0.05), rose)  # langue
    for s in (-1, 1):
        for k, (dx, dz, longueur) in enumerate(((0.9, 1.68, 0.5), (0.97, 1.5, 0.42), (0.82, 1.36, 0.34))):
            cone((s * dx, -0.42, dz), 0.17, longueur, cr, 16, True, rot=(0, s * (1.85 + 0.22 * k), 0))  # mèches des joues
        boule((s * 0.42, -0.83, 1.95), (0.25, 0.14, 0.29), mat("Pambre", AMBRE, 0.3))  # iris
        boule((s * 0.42, -0.9, 1.95), (0.19, 0.1, 0.23), noir)  # pupille
        boule((s * 0.42 + 0.08, -0.99, 2.05), (0.07, 0.04, 0.08), blanc)
        boule((s * 0.42 - 0.07, -0.98, 1.87), (0.035, 0.02, 0.04), blanc)
        boule((s * 0.46, -0.8, 2.3), (0.17, 0.05, 0.045), br, rot=(0, s * 0.3, 0))  # sourcil
        boule((s * 0.72, -0.66, 1.64), (0.16, 0.07, 0.1), rose)  # pommette
        cone((s * 0.6, 0.0, 2.92), 0.37, 0.95, o, 24, True, rot=(0, s * 0.28, 0))  # oreille
        cone((s * 0.6, -0.13, 2.86), 0.22, 0.62, cr, 24, True, rot=(0, s * 0.28, 0))  # intérieur
        cone((s * 0.72, 0.0, 3.3), 0.15, 0.36, lueur("turquoise", TURQUOISE, 2.1) if legendaire else br, 24, True, rot=(0, s * 0.28, 0))
        boule((s * 0.48, -0.18, 2.52), (0.1, 0.08, 0.1), cr)  # touffe au pied de l'oreille
        boule((s * 0.42, -0.34, 0.14), (0.26, 0.36, 0.15), br)  # pied
        for k in (-1, 0, 1):
            boule((s * 0.42 + k * 0.1, -0.66, 0.13), (0.05, 0.04, 0.05), rose)  # doigts
        for k in (-1, 0, 1):
            tige((s * 0.3, -0.98, 1.52), (s * 0.98, -1.02, 1.5 + k * 0.13), 0.011, br)  # moustaches
    for dx, dz, r, inclinaison in ((-0.1, 2.78, 0.12, -0.5), (0.02, 2.84, 0.15, -0.3), (0.14, 2.77, 0.11, -0.1)):
        cone((dx, -0.5, dz), r, 0.34, o, 12, True, rot=(inclinaison, 0.2 * dx, 0))  # mèche du front
    boule((-0.6, -0.42, 0.9), (0.2, 0.2, 0.36), o, rot=(0.2, 0.25, 0))  # bras posé
    boule((-0.66, -0.52, 0.6), (0.17, 0.17, 0.15), br)
    boule((0.78, -0.42, 1.18), (0.19, 0.19, 0.42), o, rot=(0.1, -0.9, 0))  # bras levé qui salue
    boule((1.08, -0.5, 1.5), (0.19, 0.15, 0.2), br)
    boule((1.08, -0.64, 1.47), (0.085, 0.04, 0.075), rose)  # coussinet
    for k in (-1, 0, 1):
        boule((1.08 + k * 0.09, -0.62, 1.62), (0.04, 0.03, 0.045), rose)
    # (départ en x, recul, écartement, hauteur) : une queue, ou trois en éventail
    queues = ((0.55, 0.0, 1.0, 1.0),) if not legendaire else ((0.55, 0.0, 1.7, 0.95), (-0.55, 0.0, 1.7, 0.95), (0.0, 0.3, 0.0, 1.2))
    for depart, recul, ecart, haut in queues:
        signe = 1 if depart >= 0 else -1
        chaine = ((0.0, 0.62, 0.62, 0.3), (0.28, 0.9, 0.95, 0.42), (0.5, 1.05, 1.42, 0.47), (0.58, 1.02, 1.9, 0.4))
        for dx, dy, dz, r in chaine:
            boule((depart + signe * dx * ecart, dy + recul, dz * haut), (r, r, r * 1.08), o)
        boule((depart + signe * 0.56 * ecart, 0.95 + recul, 2.26 * haut), (0.3, 0.3, 0.32), bout)
        boule((depart + signe * 0.5 * ecart, 0.9 + recul, 2.52 * haut), (0.19, 0.19, 0.22), bout)
    if legendaire:
        gemme((0, -0.98, 2.38), 0.11, lueur("turquoise", TURQUOISE, 2.1), 1.6)  # gemme du front
        for s in (-1, 1):
            boule((s * 0.6, -0.78, 1.78), (0.045, 0.03, 0.045), lueur("turquoise", TURQUOISE, 2.1), 12)
        tore((0, -0.2, 1.22), 0.62, 0.06, metal("or", OR), rot=(0.25, 0, 0))  # collier
        gemme((0, -0.84, 1.02), 0.1, lueur("violet", VIOLET, 2.1), 1.5)
        effets("rond")


# ---- Style B : cube ------------------------------------------------------------------
def renard_cube(niveau):
    o, cr, br = mat("Porange", ORANGE, 0.5), mat("Pcreme", CREME, 0.6), mat("Pbrun", BRUN, 0.5)
    rose, noir, blanc = A.ROSE(), A.NOIR(), A.BLANC()
    legendaire = niveau >= 3
    lum = lueur("turquoise", TURQUOISE, 2.1)
    bout = lum if legendaire else cr
    bloc((0, 0.1, 0.85), (1.3, 1.5, 1.0), o, 0.2)  # corps
    bloc((0, -0.62, 0.78), (0.9, 0.12, 0.7), cr, 0.05)  # ventre
    for dx, dz, t in ((0, 1.22, 0.3), (-0.26, 1.12, 0.24), (0.26, 1.12, 0.24), (0, 0.98, 0.22)):
        bloc((dx, -0.72, dz), (t, 0.16, t), cr, 0.05)  # jabot en gradins
    bloc((0, -0.15, 2.05), (1.8, 1.55, 1.5), o, 0.28)  # tête
    bloc((0, -1.0, 1.72), (0.82, 0.42, 0.52), cr, 0.1)  # museau qui avance
    bloc((0, -1.24, 1.9), (0.24, 0.12, 0.16), noir, 0.04)  # truffe
    bloc((0, -1.22, 1.58), (0.3, 0.05, 0.06), br, 0.02)  # bouche
    bloc((0, -1.21, 1.5), (0.12, 0.05, 0.1), rose, 0.02)  # langue
    for s in (-1, 1):
        for dx, dz, t in ((0.96, 1.62, 0.3), (1.0, 1.4, 0.2)):
            bloc((s * dx, -0.74, dz), (t, 0.2, t * 0.8), cr, 0.05)  # joues en gradins
        bloc((s * 0.46, -0.94, 2.15), (0.34, 0.06, 0.48), mat("Pambre", AMBRE, 0.3), 0.04)  # iris
        bloc((s * 0.46, -0.97, 2.13), (0.22, 0.06, 0.36), noir, 0.03)
        bloc((s * 0.46 + 0.06, -1.0, 2.26), (0.1, 0.04, 0.12), blanc, 0.02)
        bloc((s * 0.46 - 0.06, -1.0, 2.02), (0.06, 0.04, 0.06), blanc, 0.01)
        bloc((s * 0.48, -0.94, 2.5), (0.4, 0.07, 0.09), br, 0.02, rot=(0, s * 0.18, 0))  # sourcil
        bloc((s * 0.76, -0.94, 1.72), (0.22, 0.05, 0.13), rose, 0.02)  # pommette
        bloc((s * 0.6, 0.1, 2.96), (0.74, 0.4, 0.4), o, 0.1)  # oreille en pyramide à gradins
        bloc((s * 0.66, 0.1, 3.28), (0.52, 0.36, 0.3), o, 0.08)
        bloc((s * 0.72, 0.1, 3.54), (0.3, 0.3, 0.26), lum if legendaire else br, 0.06)
        bloc((s * 0.62, -0.12, 3.02), (0.4, 0.06, 0.3), cr, 0.03)  # intérieur
        bloc((s * 0.67, -0.11, 3.26), (0.22, 0.06, 0.18), cr, 0.03)
        for a in (-1, 1):
            bloc((s * 0.42, 0.1 + a * 0.5, 0.2), (0.42, 0.42, 0.42), br, 0.1)  # pattes
            if a < 0:
                for k in (-1, 0, 1):
                    bloc((s * 0.42 + k * 0.13, -0.63, 0.1), (0.09, 0.06, 0.12), rose, 0.02)  # doigts
        for k in (-1, 0, 1):
            bloc((s * 1.0, -1.02, 1.62 + k * 0.1), (0.3, 0.025, 0.025), br, 0.008)  # moustaches
    for dx, haut in ((-0.22, 0.2), (0.0, 0.32), (0.22, 0.16)):
        bloc((dx, -0.6, 2.82 + haut / 2), (0.2, 0.2, haut), o, 0.04)  # mèche
    bloc((1.0, -0.5, 1.45), (0.34, 0.34, 0.7), o, 0.08, rot=(0, -0.6, 0))  # patte levée
    bloc((1.26, -0.5, 1.84), (0.36, 0.3, 0.36), br, 0.08)
    bloc((1.26, -0.67, 1.82), (0.16, 0.04, 0.14), rose, 0.02)
    queues = ((0.5, 0.0, 1.0, 1.0),) if not legendaire else ((0.5, 0.0, 2.2, 0.95), (-0.5, 0.0, 2.2, 0.95), (0.0, 0.3, 0.0, 1.2))
    for depart, recul, ecart, haut in queues:
        signe = 1 if depart >= 0 else -1
        for dx, dy, dz, t in ((0.0, 0.95, 0.7, 0.5), (0.2, 1.3, 1.1, 0.62), (0.36, 1.45, 1.62, 0.66), (0.44, 1.4, 2.12, 0.54)):
            bloc((depart + signe * dx * ecart, dy + recul, dz * haut), (t, t, t), o, 0.12)
        bloc((depart + signe * 0.44 * ecart, 1.35 + recul, 2.56 * haut), (0.42, 0.42, 0.4), bout, 0.1)
        bloc((depart + signe * 0.4 * ecart, 1.3 + recul, 2.86 * haut), (0.26, 0.26, 0.26), bout, 0.07)
    for k in range(3):
        bloc((0, 0.5 + k * 0.32, 1.38), (0.34, 0.2, 0.08), br, 0.02)  # rayures du dos
    if legendaire:
        bloc((0, -0.95, 2.62), (0.2, 0.08, 0.2), lum, 0.03, rot=(0, math.pi / 4, 0))  # gemme du front
        for s in (-1, 1):
            bloc((s * 0.78, -0.95, 1.95), (0.08, 0.04, 0.08), lum, 0.01)
        bloc((0, -0.2, 1.4), (1.42, 1.62, 0.14), metal("or", OR), 0.04)  # collier
        bloc((0, -1.02, 1.3), (0.2, 0.1, 0.2), lueur("violet", VIOLET, 2.1), 0.03, rot=(0, math.pi / 4, 0))
        effets("cube")


# ---- Style C : papier plié -----------------------------------------------------------
def renard_papier(niveau):
    o, cr, br = mat("Corange2", ORANGE, 0.85), mat("Ccreme2", CREME, 0.85), mat("Cbrun2", BRUN, 0.85)
    fonce = mat("Corange3", (0.72, 0.22, 0.03), 0.85)  # l'envers du papier, dans les plis
    noir, blanc = A.NOIR(), A.BLANC()
    legendaire = niveau >= 3
    lum = lueur("turquoise", TURQUOISE, 2.1)
    bout = lum if legendaire else cr
    facette((0, 0.15, 0.82), (0.82, 0.98, 0.76), o, 1, rot=(0.2, 0, 0.3))  # corps
    facette((0, -0.5, 0.86), (0.46, 0.42, 0.56), cr, 1, rot=(0, 0, 0.5))  # poitrail
    for dx, dz, t in ((0, 1.28, 0.22), (-0.2, 1.18, 0.18), (0.2, 1.18, 0.18), (0, 1.02, 0.16)):
        cone((dx, -0.78, dz), t, t * 1.9, cr, 3, rot=(math.pi * 0.62, 0, 0))  # jabot en pointes
    facette((0, -0.5, 1.92), (0.84, 0.8, 0.74), o, 1, rot=(0.1, 0, 0.2))  # tête
    cone((0, -1.28, 1.74), 0.36, 0.86, cr, 4, rot=(math.pi / 2, 0, math.pi / 4))  # museau
    cone((0, -1.74, 1.75), 0.075, 0.13, noir, 4, rot=(math.pi / 2, 0, 0))  # truffe
    for s in (-1, 1):
        for k, (dx, dz, longueur) in enumerate(((0.82, 1.78, 0.62), (0.86, 1.58, 0.5), (0.74, 1.42, 0.4))):
            cone((s * dx, -0.72, dz), 0.2, longueur, cr, 3, rot=(0.2, s * (1.8 + 0.25 * k), 0))  # joues pliées
        # œil : losange sombre, iris et reflet en éclats
        gemme((s * 0.36, -1.14, 1.98), 0.155, mat("Cambre", AMBRE, 0.5), 1.2)
        gemme((s * 0.36, -1.22, 1.98), 0.12, noir, 1.25)
        gemme((s * 0.36 + 0.05, -1.33, 2.05), 0.035, blanc, 1.0)
        cone((s * 0.4, -1.0, 2.27), 0.06, 0.3, br, 3, rot=(0, s * 1.45, 0))  # sourcil
        cone((s * 0.52, -0.4, 2.82), 0.36, 0.95, o, 3, rot=(0, s * 0.28, 0))  # oreille
        cone((s * 0.52, -0.56, 2.76), 0.2, 0.6, cr, 3, rot=(0, s * 0.28, 0))  # intérieur
        cone((s * 0.64, -0.4, 3.22), 0.13, 0.34, lum if legendaire else br, 3, rot=(0, s * 0.28, 0))
        cone((s * 0.42, -0.3, 0.24), 0.24, 0.5, br, 4)  # pattes avant
        cone((s * 0.44, 0.7, 0.24), 0.24, 0.5, br, 4)
        cone((s * 0.42, -0.52, 0.06), 0.2, 0.3, fonce, 3, rot=(math.pi / 2, 0, 0))  # pied plié
        for k in (-1, 0, 1):
            tige((s * 0.24, -1.5, 1.66), (s * 0.86, -1.52, 1.62 + k * 0.14), 0.012, br, 4)  # moustaches
    for dx, haut in ((-0.16, 0.3), (0.0, 0.42), (0.16, 0.26)):
        cone((dx, -0.86, 2.6 + haut / 2), 0.11, haut, fonce, 3, rot=(-0.4, 0, 0))  # mèche
    cone((0.86, -0.42, 1.32), 0.2, 0.8, o, 3, rot=(0, -1.0, 0))  # patte levée
    cone((1.22, -0.46, 1.6), 0.18, 0.32, br, 4, rot=(0, -0.4, 0))
    queues = ((0.5, 0.0, 1.0, 1.0),) if not legendaire else ((0.5, 0.0, 2.4, 0.95), (-0.5, 0.0, 2.4, 0.95), (0.0, 0.3, 0.0, 1.2))
    for depart, recul, ecart, haut in queues:
        signe = 1 if depart >= 0 else -1
        penche = signe * 0.25 * ecart
        cone((depart, 1.1 + recul, 0.95 * haut), 0.42, 1.2, o, 4, rot=(-0.9, penche, 0.3))
        cone((depart + signe * 0.22 * ecart, 1.55 + recul, 1.55 * haut), 0.46, 1.2, fonce, 4, rot=(-0.45, penche, 0.3))
        cone((depart + signe * 0.36 * ecart, 1.72 + recul, 2.25 * haut), 0.36, 0.9, bout, 4, rot=(-0.15, penche, 0.3))
    for k in range(3):
        cone((0, 0.2 + k * 0.36, 1.55), 0.16, 0.3, fonce, 3, rot=(-0.3, 0, 0))  # crête du dos
    if legendaire:
        gemme((0, -1.2, 2.42), 0.12, lum, 1.7)  # gemme du front
        for s in (-1, 1):
            gemme((s * 0.62, -1.08, 1.8), 0.05, lum, 1.2)
        for k in range(10):
            a = k / 10 * 2 * math.pi
            cone((0.72 * math.cos(a), -0.3 + 0.72 * math.sin(a), 1.36), 0.13, 0.3, metal("or", OR), 3, rot=(math.pi, 0, a))  # collier de pointes
        gemme((0, -1.02, 1.12), 0.11, lueur("violet", VIOLET, 2.1), 1.6)
        effets("papier")


FABRIQUES = (
    ("rond", "A — Rond et lisse", A.rond, renard_rond),
    ("cube", "B — Cube", A.cube, renard_cube),
    ("papier", "C — Papier plié", A.papier, renard_papier),
)
COLONNES = (("essai", "Essai d'hier"), ("detail", "Détaillé"), ("legendaire", "Légendaire, avec effets"))


def vider():
    for objet in list(bpy.data.objects):
        bpy.data.objects.remove(objet, do_unlink=True)


def triangles():
    graphe = bpy.context.evaluated_depsgraph_get()
    total = 0
    for objet in bpy.data.objects:
        if objet.type == "MESH" and not objet.name.startswith("_decor_"):
            donnees = objet.evaluated_get(graphe).to_mesh()
            donnees.calc_loop_triangles()
            total += len(donnees.loop_triangles)
            objet.evaluated_get(graphe).to_mesh_clear()
    return total


def studio(cote, echantillons, large):
    """Fond sombre de vitrine, pour que les effets se voient ; le même pour les neuf images."""
    bpy.ops.mesh.primitive_plane_add(size=120, location=(0, 0, 0))
    bpy.context.object.name = "_decor_sol"
    A.fini(bpy.context.object, mat("vitrine", (0.07, 0.09, 0.13), 0.75), False)
    monde = bpy.data.worlds.get("vitrine") or bpy.data.worlds.new("vitrine")
    monde.use_nodes = True
    monde.node_tree.nodes["Background"].inputs[0].default_value = (0.1, 0.13, 0.2, 1)
    monde.node_tree.nodes["Background"].inputs[1].default_value = 0.45
    scene = bpy.context.scene
    scene.world = monde
    lampes = []
    bpy.ops.object.light_add(type="SUN", location=(4, -6, 10))
    soleil = bpy.context.object
    soleil.data.energy = 1.9
    soleil.data.angle = 0.3
    soleil.rotation_euler = (0.8, 0.1, 0.55)
    lampes.append(soleil)
    for position, energie, couleur in (((-3.5, 4.5, 4.5), 320, (0.55, 0.75, 1.0)), ((-5.0, -6.0, 3.0), 260, (1.0, 0.95, 0.88))):
        bpy.ops.object.light_add(type="AREA", location=position)
        lampe = bpy.context.object  # contre-jour bleuté, puis lumière douce de face
        lampe.data.energy = energie
        lampe.data.size = 5
        lampe.data.color = couleur
        lampe.rotation_euler = (Vector((0, 0, 1.6)) - lampe.location).to_track_quat("-Z", "Y").to_euler()
        lampes.append(lampe)
    recul = 8.7 if large else 6.3
    bpy.ops.object.camera_add(location=(0.9, -recul, 3.7))
    camera = bpy.context.object
    camera.rotation_euler = (Vector((0.12, 0, 2.08 if large else 1.78)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.lens = 50
    scene.camera = camera
    scene.render.engine = "CYCLES"
    scene.cycles.samples = echantillons
    scene.cycles.use_denoising = True
    scene.render.resolution_x = scene.render.resolution_y = cote
    scene.view_settings.view_transform = "Standard"
    return lampes, monde


def halo(chemin, chemin_lueur):
    """Lueur autour des parties lumineuses, ajoutée à l'image (comme le « bloom » d'un moteur).
    Le masque vient d'un second rendu, lampes éteintes : seules les matières lumineuses y brillent."""
    import numpy as np
    from PIL import Image, ImageFilter

    image = Image.open(chemin).convert("RGB")
    lueurs = np.asarray(Image.open(chemin_lueur).convert("RGB")).astype(np.int16)
    masque = np.where((lueurs.max(axis=2) > 150)[..., None], lueurs, 0).astype(np.uint8)
    large = Image.fromarray(masque).filter(ImageFilter.GaussianBlur(image.width / 40))
    serre = Image.fromarray(masque).filter(ImageFilter.GaussianBlur(image.width / 130))
    somme = np.clip(np.asarray(image).astype(np.float32) + np.asarray(large) * 0.75 + np.asarray(serre) * 0.45, 0, 255)
    Image.fromarray(somme.astype(np.uint8)).save(chemin)


def planche(sortie, cote, comptes):
    from PIL import Image, ImageDraw, ImageFont

    def police(taille, gras=True):
        nom = "DejaVuSans-Bold.ttf" if gras else "DejaVuSans.ttf"
        try:
            return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/" + nom, taille)
        except OSError:
            return ImageFont.load_default()

    k = cote / 600
    marge, entete, bandeau, legende, ecart = int(16 * k), int(118 * k), int(58 * k), int(64 * k), int(10 * k)
    largeur = 2 * marge + 3 * cote + 2 * ecart
    hauteur = entete + len(FABRIQUES) * (bandeau + cote + legende) + marge
    image = Image.new("RGB", (largeur, hauteur), (16, 18, 28))
    dessin = ImageDraw.Draw(image)
    dessin.text((marge, int(14 * k)), "Le renard, poussé plus loin dans chaque style", font=police(int(40 * k)), fill=(255, 205, 90))
    dessin.text(
        (marge, int(68 * k)),
        "Rendus Blender du 28/12/2026 (lueur ajoutée à l'image) : rien n'est encore dans le jeu.",
        font=police(int(22 * k), False),
        fill=(190, 196, 214),
    )
    y = entete
    for style, titre, _, _ in FABRIQUES:
        dessin.text((marge, y + int(10 * k)), titre, font=police(int(36 * k)), fill=(255, 255, 255))
        y += bandeau
        for rang, (colonne, nom) in enumerate(COLONNES):
            x = marge + rang * (cote + ecart)
            image.paste(Image.open(os.path.join(sortie, f"{style}-{colonne}.png")).convert("RGB"), (x, y))
            dessin.text((x + int(4 * k), y + cote + int(6 * k)), nom, font=police(int(24 * k)), fill=(255, 255, 255))
            texte = f"{comptes[style][colonne]:,} triangles".replace(",", " ")
            dessin.text((x + int(4 * k), y + cote + int(36 * k)), texte, font=police(int(19 * k), False), fill=(170, 176, 196))
        y += cote + legende
    image.save(os.path.join(sortie, "animaux-pousses.jpg"), quality=88)


def principal(sortie, brouillon=False):
    os.makedirs(sortie, exist_ok=True)
    cote, echantillons = (440, 20) if brouillon else (600, 56)
    comptes = {}
    for style, _, ancienne, nouvelle in FABRIQUES:
        comptes[style] = {}
        for colonne, _ in COLONNES:
            vider()
            if colonne == "essai":
                ancienne(0, "renard")
            else:
                nouvelle(3 if colonne == "legendaire" else 1)
            bpy.context.view_layer.update()
            comptes[style][colonne] = triangles()
            lampes, monde = studio(cote, echantillons, colonne == "legendaire")
            chemin = os.path.join(sortie, f"{style}-{colonne}.png")
            scene = bpy.context.scene
            scene.render.filepath = chemin
            bpy.ops.render.render(write_still=True)
            if colonne == "legendaire":
                # second rendu, lampes éteintes, pour savoir où poser la lueur
                for lampe in lampes:
                    lampe.hide_render = True
                monde.node_tree.nodes["Background"].inputs[1].default_value = 0.0
                scene.cycles.samples = max(8, echantillons // 3)
                chemin_lueur = os.path.join(sortie, f"{style}-lueur.png")
                scene.render.filepath = chemin_lueur
                bpy.ops.render.render(write_still=True)
                halo(chemin, chemin_lueur)
    json.dump(comptes, open(os.path.join(sortie, "comptes-pousses.json"), "w"), indent=1)
    planche(sortie, cote, comptes)
    print(json.dumps(comptes))


if __name__ == "__main__":
    arguments = [a for a in sys.argv[1:] if not a.endswith(".py")]
    principal(arguments[0], len(arguments) > 1 and arguments[1] == "brouillon")
