"""D93 • Renard en papier découpé, Astra. Blender -b ou Python avec bpy.

Les cotes des patrons sont en millièmes de la hauteur visée. Tous les
sommets passent dans le même repère avant la construction des maillages.
"""
import math
import os
import sys
from math import cos, sin, pi, radians, sqrt

import bmesh
import bpy
from mathutils import Matrix, Vector as V

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "commun"))
import presenter

ECHELLE = .005
TOUR = 2 * pi
AXE = Matrix.Rotation(radians(-16), 3, 'Z')
MAT = {}
PALETTE = {
    'brique': 'BD4321', 'roux': 'DC5222',
    'mandarine': 'F26A29', 'feu': 'FA7932',
    'ble': 'F5CF95', 'lin': 'FFE2B3', 'creme': 'FFF0CE',
    'ivoire': 'FFF6E0', 'cacao': '55312A', 'cafe': '2E1919', 'encre': '190E12',
    'chataigne': '683327', 'tranche': 'FFB361', 'paille': 'FFF8DE',
    'cuir': '985332', 'brillant': 'FFFCF2',
    'ambre': 'E67E13'
}


def couleur(code):
    def lineaire(x):
        return x/12.92 if x <= .04045 else ((x+.055)/1.055)**2.4
    return tuple(lineaire(int(code[i:i+2], 16)/255) for i in (0, 2, 4)) + (1,)


def mat(nom):
    if nom in MAT:
        return MAT[nom]
    m = MAT[nom] = bpy.data.materials.new(nom)
    if m.node_tree is None:
        m.use_nodes = True
    nodes, lien = m.node_tree.nodes, m.node_tree.links.new
    b = nodes.get("Principled BSDF")
    rgb = couleur(PALETTE[nom])
    b.inputs["Base Color"].default_value = m.diffuse_color = rgb
    verre = nom in ('ambre', 'brillant')
    b.inputs["Roughness"].default_value = .14 if verre else .82
    b.inputs["Specular IOR Level"].default_value = .34 if verre else .21
    if nom == 'brillant':
        b.inputs["Emission Color"].default_value = rgb
        b.inputs["Emission Strength"].default_value = .75
    if not verre:
        coord = nodes.new("ShaderNodeTexCoord")
        grain = nodes.new("ShaderNodeTexNoise")
        grain.inputs["Scale"].default_value = 31
        grain.inputs["Detail"].default_value = 3
        grain.inputs["Roughness"].default_value = .69
        lien(coord.outputs["Object"], grain.inputs["Vector"])
        bosse = nodes.new("ShaderNodeBump")
        bosse.inputs["Strength"].default_value = .54
        bosse.inputs["Distance"].default_value = .024
        lien(grain.outputs["Fac"], bosse.inputs["Height"])
        lien(bosse.outputs["Normal"], b.inputs["Normal"])
        # Fibres pressées dans la pâte et face légèrement blanchie au
        # voisinage des coupes. La distance aux rives vient de la maille.
        teinte = nodes.new("ShaderNodeMixRGB")
        teinte.inputs[1].default_value = tuple(x*.68 for x in rgb[:3]) + (1,)
        teinte.inputs[2].default_value = tuple(x*1.52 for x in rgb[:3]) + (1,)
        lien(grain.outputs["Fac"], teinte.inputs[0])
        distance = nodes.new("ShaderNodeAttribute")
        distance.attribute_name = "Coupe"
        seuil = nodes.new("ShaderNodeMath")
        seuil.operation = "GREATER_THAN"
        seuil.inputs[1].default_value = .25
        lien(distance.outputs["Fac"], seuil.inputs[0])
        filet = nodes.new("ShaderNodeMixRGB")
        filet.inputs[2].default_value = tuple(1.48*x+y for x, y in zip(rgb, (.35, .18, .07, 0)))
        lien(seuil.outputs[0], filet.inputs[0])
        profondeur = nodes.new("ShaderNodeAttribute")
        profondeur.attribute_name = "Patine"
        patine = nodes.new("ShaderNodeHueSaturation")
        lien(teinte.outputs[0], patine.inputs["Color"])
        intensite = nodes.new("ShaderNodeMath")
        intensite.operation = "ADD"
        intensite.inputs[1].default_value = 1
        lien(profondeur.outputs["Fac"], intensite.inputs[0])
        lien(intensite.outputs[0], patine.inputs["Value"])
        lien(patine.outputs[0], filet.inputs[1])
        lien(filet.outputs[0], b.inputs["Base Color"])
    return m


def courbe(points, t):
    """Catmull-Rom interpolante, poignées par prolongement aux extrémités."""
    u = min(1., max(0., t)) * (len(points)-1)
    i = min(int(u), len(points)-2)
    u -= i
    a, b = points[i:i+2]
    p, q = points[max(0, i-1)], points[min(i+2, len(points)-1)]
    return [x + u * .5 * ((y-w) + u * (2*w-5*x+4*y-z + u*(3*(x-y)+z-w)))
            for w, x, y, z in zip(p, a, b, q)]


def objet(nom, groupe, points, faces, teinte, tranche=None, limite=0, zones=None):
    m = bpy.data.meshes.new(nom)
    m.from_pydata([AXE @ V(p) * ECHELLE for p in points], [], faces)
    m.materials.append(mat(teinte))
    if tranche:
        m.materials.append(mat(tranche))
    if zones:
        for c in zones[0]:
            m.materials.append(mat(c))
    for f in m.polygons:
        bord = tranche and f.index >= limite
        f.use_smooth = not bord and len(f.vertices) <= 4
        if bord:
            f.material_index = 1
        if zones:
            f.material_index = zones[1](f.index)
    bm = bmesh.new()
    bm.from_mesh(m)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    if not all(e.is_manifold and e.is_contiguous for e in bm.edges):
        raise ValueError("Maillage non fermé ou incohérent " + nom)
    bm.to_mesh(m)
    bm.free()
    m.update()
    o = bpy.data.objects.new(nom, m)
    animaux.objects.link(o)
    presenter.marquer(o, groupe, bool(tranche))
    return o


def feuille(nom, groupe, c, surface, n=10, k=4, ep=2.3, bord=None):
    """Deux peaux autour de la fibre neutre et tranche sur le périmètre.

    u va de la base à la pointe, v de -1 à 1. Le matériau du chant
    est indépendant du grain des deux faces.
    """
    if not bord:
        bord = ('paille' if c in ('lin', 'ivoire', 'creme', 'ble') else
                'cuir' if c in ('cacao', 'cafe', 'chataigne', 'encre') else 'tranche')
    grille = [[V(surface(i/n, 2*j/k-1)) for j in range(k+1)] for i in range(n+1)]
    haut, bas, faces = [], [], []
    w = k+1
    for i, ligne in enumerate(grille):
        for j, p in enumerate(ligne):
            a = grille[min(i+1, n)][j] - grille[max(0, i-1)][j]
            b = ligne[min(j+1, k)] - ligne[max(0, j-1)]
            normale = a.cross(b).normalized()
            # À la pointe les rives convergent. Garder une seule normale
            # de section évite de croiser le recto et le verso.
            if (ligne[-1]-ligne[0]).length < 16:
                tangent = (grille[min(i+1, n)][k//2] - grille[max(0, i-1)][k//2])
                normale = tangent.cross(ligne[-1]-ligne[0]).normalized()
            d = normale * (ep/2)
            haut.append(p+d)
            bas.append(p-d)
            if i < n and j < k:
                coin = i*w+j
                faces.append((coin, coin+w, coin+w+1, coin+1))
    nb = len(haut)
    # Faces gauches des rubans torsadés : imposer la même diagonale
    # sur les deux couches, sinon la triangulation peut les faire se croiser.
    triangles = []
    milieu = [p for ligne in grille for p in ligne]
    for a, b, c1, d in faces:
        if (milieu[a]-milieu[c1]).length < (milieu[b]-milieu[d]).length:
            triangles.extend([(a, b, c1), (a, c1, d)])
        else:
            triangles.extend([(a, b, d), (b, c1, d)])
    faces = triangles + [tuple(h+nb for h in reversed(f)) for f in triangles]
    tour = ([i*w for i in range(n)] + [n*w+j for j in range(k)] +
            [i*w+k for i in range(n, 0, -1)] + list(range(k, 0, -1)))
    for a, b in zip(tour, tour[1:] + tour[:1]):
        faces.append((a, a+nb, b+nb, b))
    o = objet(nom, groupe, haut+bas, faces, c, bord, 4*n*k)
    if groupe != "regard" and c not in ("cafe", "cacao"):
        coupe = o.data.attributes.new("Coupe", 'FLOAT', 'POINT')
        patine = o.data.attributes.new("Patine", 'FLOAT', 'POINT')
        coupe = o.data.attributes["Coupe"]
        for index, valeur in enumerate(coupe.data):
            i, j = divmod(index % nb, w)
            ligne = grille[i]
            distance = min((ligne[j]-ligne[l]).length for l in (0, k))
            valeur.value = 1-distance/(ep*1.39)
            patine.data[index].value = -.21 + .45*i/n + .05*abs(2*j/k-1)
    return o


def volume(nom, groupe, c, surface, n=12, k=20, zones=None):
    """Volume cousu sur des sections transversales fermées et deux fonds."""
    pts = [surface(i/n, TOUR*j/k) for i in range(n+1) for j in range(k)]
    faces = []
    for i in range(n):
        for j in range(k):
            a, b = i*k+j, i*k+(j+1) % k
            faces.append((a, b, b+k, a+k))
    faces.extend([tuple(reversed(range(k))), tuple(range(n*k, (n+1)*k))])
    return objet(nom, groupe, pts, faces, c, zones=zones)


def fuseau(nom, groupe, c, profils, n=10, k=12, repere=V):
    def section(t, a):
        x, y, z, rx, ry = courbe(profils, t)
        return repere((x+rx*cos(a), y+ry*sin(a), z))
    volume(nom, groupe, c, section, n, k)


def trait(nom, groupe, c, chemin, r, n=12, k=7):
    def section(t, a):
        d = (chemin(min(t+.002, 1))-chemin(max(t-.002, 0))).normalized()
        guide = V((1, 0, 0)) if nom == 'Sillon' else V((0, 1, 0))
        u = d.cross(guide).normalized()
        return chemin(t) + r * (cos(a)*u + sin(a)*d.cross(u))
    volume(nom, groupe, c, section, n, k)


# Le tronc est défini dans le plan sagittal, de l'épaule à la croupe.
DOS = [(-284, 396, 22, 38), (-242, 391, 90, 103), (-162, 390, 111, 121),
       (-60, 381, 86, 89), (32, 384, 74, 77), (124, 392, 89, 92),
       (198, 379, 106, 109), (260, 365, 75, 79), (290, 360, 12, 21)]
COU = [(0, -161, 331, 84, 83), (0, -185, 415, 114, 110),
       (0, -191, 493, 101, 90), (0, -198, 565, 78, 71), (0, -203, 658, 75, 73)]


def tronc(t, a, h=0):
    y, z, rx, rz = courbe(DOS, t)
    return V(((rx+h)*sin(a), y, z+(rz+h)*cos(a)))


def anatomie():
    volume("Taille", "corps", "brique", tronc, 16, 16)
    fuseau("Encolure", "corps", "roux", COU, 12, 16)
    for s in (-1, 1):
        # Cuisse, grasset, jarret et pied porteur.
        decal = 82 if s > 0 else -52
        x = s*85
        y = 206+decal
        fuseau("Cuisse", "pattes", "roux", [
            (s*54, 177, 456, 26, 29), (s*64, 170, 395, 62, 87),
            (x, 165+decal*.65, 316, 54, 70), (x, y-15, 260, 43, 53),
            (x, y+21, 196, 33, 39), (x, y+27, 159, 24, 26)])
        fuseau("Jarret", "pattes", "cacao", [
            (x, y+14, 220, 32, 32), (x, y+34, 151, 34, 36),
            (x, y+25, 99, 32, 33), (x, y-1, 38, 35, 40),
            (x, y-10, 8, 29, 34)])
        pied(x, y-24)
    fuseau("Épaule en charge", "pattes", "roux", [
        (63, -159, 450, 41, 54), (74, -171, 361, 57, 72),
        (74, -161, 283, 47, 51), (75, -181, 202, 32, 38)])
    fuseau("Canon", "pattes", "cacao", [
        (75, -167, 274, 40, 43), (75, -180, 193, 36, 41),
        (76, -225, 103, 32, 33), (76, -250, 38, 36, 38), (76, -250, 9, 29, 32)])
    pied(76, -274)
    fuseau("Épaule libre", "pattes", "roux", [
        (-67, -169, 441, 46, 60), (-76, -171, 351, 53, 65),
        (-79, -198, 294, 47, 59), (-83, -245, 271, 38, 42)])
    coude = [(-81, -205, 281, 33), (-84, -262, 288, 33),
             (-86, -316, 289, 31), (-87, -351, 266, 30),
             (-88, -357, 225, 28), (-88, -349, 198, 27)]
    def pli(t, a):
        x, y, z, r = courbe(coude, t)
        p, q = [courbe(coude, t+h) for h in (-.01, .01)]
        b = V((0, q[2]-p[2], p[1]-q[1])).normalized()
        return V((x+r*cos(a), y, z)) + r*sin(a)*b
    volume("Poignet replié", "pattes", "cacao", pli, 18, 16)
    pied(-88, -348, True)


def pied(x, y, leve=False):
    # Le même pied trilobé tourne avec le poignet. Les creux se
    # prolongent sur le dessus sans rapporter trois billes sur le pied.
    def local(dx, dy, z):
        if leve:
            return V((x+.90*dx+.32*z-11, y+31-.87*z+.54*dx+.29*dy, 202+.94*dy+.22*z))
        return V((x+1.20*dx, y+1.03*dy, z))
    profils = [(0, 0, 38, 51), (6, -2, 46, 59), (25, -2, 46, 59),
               (43, 0, 41, 52), (56, 9, 33, 39), (64, 17, 18, 20), (66, 20, 4, 5)]
    def sabot(t, a):
        z, d, w, l = courbe(profils, t)
        creux = math.exp(-((abs(sin(a))-.38)/.09)**2)*max(0, cos(a))
        return local(w*sin(a), d-l*cos(a)+7*creux, z*(1-.09*creux))
    volume("Pied trilobé", "pattes", "cacao", sabot, 8, 32)
    for s in (-1, 1):
        trait("Sillon", "pattes", "encre", lambda t: sabot(.133+.67*t, s*.393), 3.2, 10, 6)


# Visage. Dans ce repère la deuxième coordonnée est la saillie vers
# l'avant. Les deux côtés s'enroulent autour d'un même crâne.
TETE = (Matrix.Rotation(radians(69), 3, 'Z') @ Matrix.Rotation(radians(21), 3, 'Y')
        @ Matrix.Rotation(radians(-10), 3, 'X'))


def tete(p):
    x, d, z = p
    return V((0, -202, 684)) + TETE @ V((x, -d, z))


def plaque(s, nom, groupe, c, patron, pli=6, n=14, k=4, ep=2.4, bord=None):
    """Patron à doubles rives. Chaque repère donne x, saillie, hauteur
    puis les demi-écarts des deux rives en x, profondeur et hauteur."""
    def nappe(t, v):
        x, d, z, dx, dd, dz = courbe(patron, t)
        return tete((s*(x+dx*v), d+dd*v+pli*(1-v*v)*sin(pi*t)**.6, z+dz*v))
    return feuille(nom, groupe, c, nappe, n, k, ep, bord)


def visage():
    fuseau("Crâne", "tête", "roux", [
        (0, 0, -96, 40, 35), (0, 3, -79, 99, 73), (0, -1, -42, 141, 98),
        (0, -3, 5, 147, 106), (0, -5, 49, 130, 99),
        (0, -7, 85, 96, 80), (0, -8, 109, 55, 49), (0, -5, 116, 10, 9)],
        15, 24, tete)
    for s in (-1, 1):
        oreille(s)
        # Chevelure des tempes et bandes ramenées vers l'arrière.
        for x, z, c in [(168, -82, 'brique'), (195, -49, 'roux'),
                                       (206, -11, 'roux'), (189, 25, 'mandarine')]:
            plaque(s, "Favori", "tête", c, [
                (50, -79, z+57, -8, -8, 20), (108, -76, z+29, -13, -2, 34),
                (148, -55, z+3, -10, 7, 23), (x, -34, z, 0, 0, .6)], -9, 10)
        plaque(s, "Tempe basse", "tête", "brique", [
            (53, 89, -34, 0, 0, 18), (110, 75, -24, -4, 2, 37),
            (159, 46, -31, -8, 7, 25), (207, 7, -20, 0, 0, .5)])
        plaque(s, "Tempe haute", "tête", "roux", [
            (65, 77, 41, -11, -9, 23), (119, 68, 23, -12, -6, 39),
            (163, 46, 1, -8, 0, 20), (204, 16, 11, 0, 0, .6)])
        plaque(s, "Pomme", "tête", "mandarine", [
            (12, 118, -38, 0, 2, 15), (69, 108, -29, -3, 0, 14),
            (121, 93, -20, 1, -5, 17), (160, 68, -26, 0, 0, .6)])
        plaque(s, "Arcade", "tête", "feu", [
            (20, 134, -21, 6, 0, 1), (35, 130, 33, 22, -1, -13),
            (77, 117, 54, 4, 4, -22), (117, 94, 40, -8, 3, -12),
            (149, 62, 35, 0, 0, -.5)], 7, 19, 5)
        plaque(s, "Diadème", "tête", "mandarine", [
            (1, 127, 26, 1, 0, -14), (26, 108, 78, 28, 12, -28),
            (70, 85, 87, 12, 17, -25), (112, 71, 61, -2, 14, -24),
            (153, 63, 30, -7, 4, -16), (191, 47, 46, 0, 0, -.5)], 6, 20, 5)
        oeil(s)
        joue(s)
    plaque(1, "Chanfrein", "tête", "mandarine", [
        (0, 1, 121, 2, 0, 0), (0, 67, 102, 47, 0, 0),
        (0, 110, 66, 42, 0, 0), (0, 125, 22, 27, 0, 0),
        (0, 138, -14, 24, 0, 0), (0, 175, -33, 29, 0, 0),
        (0, 192, -39, 14, 0, 0)], 8, 22, 8)
    # Entretoise sous le motif central, au-dessus du pli du front.
    fuseau("Attache", "tête", "mandarine", [(0, 121, 57, 3, 10),
           (0, 122, 67, 8, 12), (0, 117, 77, 3, 10)], 4, 8, tete)
    for x, z, w, h, d in [(0, 67, 17, 30, 131), (-33, 59, 11, 17, 133), (33, 59, 11, 17, 133)]:
        def bijou(t, v):
            a = (2*t-1)
            return tete((x+v*(.6+w*(1-abs(a))), d-14*a*h/30+3*(1-abs(v))*(1-abs(a))-5*abs(a)**2, z+a*h))
        feuille("Losange", "tête", "ivoire", bijou, 6, 2, 6, "ble")
    museau()


def oreille(s):
    # Le fond chocolat est creusé entre deux lèvres relevées.
    plaque(s, "Conque", "oreilles", "cafe", [
        (92, -8, 36, 44, -15, 0), (116, -11, 89, 73, -13, 0),
        (135, -17, 161, 60, -8, 0), (143, -20, 221, 36, -4, 0),
        (148, -16, 276, 2, 0, 0)], -35, 14, 8, 6, 'chataigne')
    plaque(s, "Extérieur", "oreilles", "brique", [
        (94, -21, 21, 49, -10, 0), (116, -28, 82, 77, -13, 0),
        (133, -31, 138, 67, -10, 0), (146, -37, 202, 40, -3, 0),
        (149, -48, 224, .6, 0, 0)], -39, 12, 6)
    for x, z, w, d, c in [
        (145, 235, 40, 4, 'ble'), (111, 201, 25, 10, 'creme'),
        (163, 180, 22, 18, 'lin'), (178, 125, 23, 24, 'creme'),
        (165, 73, 16, 28, 'lin')]:
        a, b = x-91, z-64
        l = math.hypot(a, b)
        dx, dz = w*b/l, -w*a/l
        plaque(s, "Plumet", "oreilles", c, [
            (91, 24, 64, dx*.22, 0, dz*.22),
            (91+a*.43, d+6, 64+b*.43, dx, -4, dz),
            (91+a*.76-4, d, 64+b*.76+6, dx*.69, 0, dz*.69),
            (x, d+2, z, dx*.02, 0, dz*.02)], 10, 10, 4)
    for i, (x, z, d, c) in enumerate([(65, 168, 30, 'roux'), (192, 154, 1, 'roux'),
                                       (197, 92, 12, 'mandarine')]):
        j = -1 if i == 0 else 1
        plaque(s, "Revers", "oreilles", c, [
            (91, 26, 36, 20, 0, -10*j), (111+36*j, 30, 66, 22, -9*j, -15*j),
            (x-10*j, d+9, z-38, 14, -6*j, -12*j), (x, d, z, .6, 0, 0)], 6, 10)


def joue(s):
    # Cinq croissants étagés, les racines plongent sous la truffe.
    for c, patron in [
        ("ble", [(18, 123, -81, 0, 7, 17), (87, 92, -66, -2, 4, 36),
                 (142, 41, -70, -5, 2, 24), (193, -7, -68, 0, 0, .5)]),
        ("lin", [(8, 147, -84, 0, 7, 14), (74, 120, -73, 0, 2, 28),
                 (114, 100, -73, 0, 0, 16), (153, 69, -97, 0, 0, .5)]),
        ("creme", [(15, 162, -65, 0, 2, 20), (77, 131, -57, 0, 0, 26),
                   (125, 100, -60, 0, 1, 22), (168, 66, -66, 0, 0, .5)]),
        ("lin", [(27, 159, -54, 0, 2, 10), (92, 115, -45, 0, 1, 22),
                 (157, 71, -55, 0, 1, 25), (213, 20, -44, 0, 0, .5)]),
        ("ivoire", [(9, 181, -57, 0, 1, 9), (57, 153, -49, 0, 2, 17),
                    (105, 121, -40, 0, 0, 17), (154, 90, -51, 0, 0, 15),
                    (202, 52, -34, 0, 0, .5)])
    ]:
        plaque(s, "Joue", "museau", c, patron, 6, 14)


def museau():
    fuseau("Menton", "museau", "lin", [
        (0, 98, -56, 70, 60), (0, 110, -79, 71, 61),
        (0, 117, -98, 53, 45), (0, 109, -105, 20, 25)], 10, 24, tete)
    # Une seule peau continue avec deux bombés de part et d'autre du philtrum.
    def levre(x, z):
        return 183 - .010*x*x - .028*(z+62)**2 + 5*sin(pi*abs(x)/65)
    def babine(t, v):
        x = (2*t-1)*76
        z = -64 + 31*v*sqrt(1-.98*(x/76)**2) + 10*(x/76)**2
        return tete((x, levre(x, z), z))
    feuille("Babines", "museau", "creme", babine, 21, 8, 4)
    for s in (-1, 1):
        def sourire(t):
            x = (61 if s < 0 else 49)*t
            z = -70-9*sin(t*pi)+(16 if s < 0 else 11)*t**3
            return tete((s*x, levre(x, z)+2.5, z))
        trait("Sourire", "museau", "cafe", sourire, 2.5, 12)
    trait("Philtrum", "museau", "cafe", lambda t: tete((0, 185+3*t, -70+21*t)), 2, 5)
    fuseau("Truffe", "museau", "cafe", [
        (0, 185, -32, 6, 4), (0, 186, -35, 17, 10), (0, 187, -42, 20, 13),
        (0, 188, -51, 14, 11), (0, 187, -60, 4, 5)], 12, 20, tete)


def ambre():
    """Coordonnées polaires de l'iris sur la cornée réellement bombée."""
    m = mat('ambre')
    nodes, lien = m.node_tree.nodes, m.node_tree.links.new
    uv = nodes.new("ShaderNodeAttribute")
    uv.attribute_name = "Iris"
    r = nodes.new("ShaderNodeVectorMath")
    r.operation = 'LENGTH'
    lien(uv.outputs["Vector"], r.inputs[0])
    sep = nodes.new("ShaderNodeSeparateXYZ")
    lien(uv.outputs["Vector"], sep.inputs[0])
    def gamme(entree, valeurs):
        rampe = nodes.new("ShaderNodeValToRGB")
        el = rampe.color_ramp.elements
        el.remove(el[1])
        for i, (p, code) in enumerate(valeurs):
            e = el.new(p) if i else el[0]
            e.position, e.color = p, couleur(code)
        lien(entree, rampe.inputs[0])
        return rampe.outputs[0]
    iris = gamme(r.outputs["Value"], [(0, '090408'), (.30, '12070A'), (.32, 'BA5009'),
              (.42, 'FFB127'), (.47, 'CA6410'), (.50, '4A1908'), (.525, '35140A'),
              (.54, 'DCB480'), (.74, 'FFE7BB')])
    degrade = gamme(sep.outputs["Y"], [(0, 'FFFFFF'), (.42, '8A4324')])
    mix = nodes.new("ShaderNodeMixRGB")
    mix.blend_type = 'MULTIPLY'
    mix.inputs[0].default_value = 1
    lien(iris, mix.inputs[1])
    lien(degrade, mix.inputs[2])
    b = nodes.get("Principled BSDF")
    lien(mix.outputs[0], b.inputs["Base Color"])


def oeil(s):
    def amande(t, v):
        x = 25+91*t
        z = -16+43*t-5*sin(pi*t) + v*(1+28.5*sin(pi*t)**.86)
        return x, z
    def galbe(x, z):
        return 130-.00245*x*x + 17*(1-((x-67)/49)**2-((z-1)/44)**2)
    def globe(t, v):
        x, z = amande(t, v)
        return tete((s*x, galbe(x, z), z))
    n, k = 17, 8
    o = feuille("Cornée", "regard", "ambre", globe, n, k, 4, 'encre')
    presenter.marquer(o, "regard", False)
    uv = o.data.attributes.new("Iris", 'FLOAT_VECTOR', 'POINT')
    for i, a in enumerate(uv.data):
        x, z = amande((i//(k+1) % (n+1))/n, 2*(i % (k+1))/k-1)
        a.vector = ((x-62+s*4)/63, (z-3)/64, 0)
    for signe in (-1, 1):
        def paupiere(t, v):
            x, z = amande(t, signe)
            largeur = (.7+sin(t*pi)**.65 * (12 if signe > 0 else 6))
            z += signe*(v+.67)*largeur*.5
            return tete((s*x, galbe(x, z)+5+1.6*sin(pi*t)*(1-v*v), z))
        feuille("Paupière", "regard", "encre", paupiere, 17, 3, 2.6, 'cafe')
    plaque(s, "Cil", "regard", "encre", [
        (72, 127, 32, 0, 0, 1), (93, 120, 37, 0, -3, 6),
        (115, 102, 30, 1, -3, 7), (137, 89, 36, 0, 0, .4)], 2, 10, 3, 3, "cafe")
    for x, z, r in [(62-12*s, 13, 5.4), (62+4*s, 9, 2.5)]:
        def eclat(t, a):
            b = (t-.5)*3
            return tete((s*x+r*cos(b)*cos(a), galbe(x, z)+2+r*cos(b)*sin(a), z+r*sin(b)))
        volume("Éclat", "regard", "brillant", eclat, 5, 9)


# Chaque paire de points décrit les deux rives de la queue dans le
# plan du S. Les sections obliques évitent de pincer le creux du coude.
QUEUE = [
    (-22, 415, -20, 300, 54),
    (40, 421, 65, 249, 77),
    (104, 442, 185, 225, 112),
    (147, 479, 304, 260, 135),
    (159, 522, 375, 352, 139),
    (138, 565, 394, 479, 134),
    (93, 604, 364, 582, 124),
    (53, 656, 304, 646, 114),
    (33, 724, 248, 690, 104),
    (46, 791, 237, 732, 93),
    (98, 862, 254, 766, 80),
    (173, 897, 288, 791, 65),
    (254, 900, 331, 792, 49),
    (334, 876, 365, 779, 29),
    (382, 827, 384, 784, 12),
    (394, 768, 392, 767, 2),
]
LONG = V((.36, .933, 0)).normalized()
FACE = V((LONG.y, -LONG.x, 0))


def panache(t, a, h=0):
    x, z, x2, z2, r = courbe(QUEUE, t)
    centre = V((0, 238, 0)) + .5*(LONG*(x+x2)+V((0, 0, z+z2)))
    travers = .5*(LONG*(x2-x)+V((0, 0, z2-z)))
    centre.z += 30*t
    return centre + sin(a)*(travers+h*travers.normalized()) + cos(a)*(r+h)*FACE


def queue():
    volume("Âme en S", "queue", 'brique', panache, 34, 18,
           (['ble'], lambda i: int(i//18 >= 20 and i != 34*18)))
    # Patron de chaque ruban en coordonnées de la section du panache.
    # Entrée et sortie sur le S, trois angles directeurs, demi-largeur,
    # hauteur du pli puis couleur. Les paires partagent une rive dorsale.
    patrons = [
        (.006, .246, -1.19, -.27, .18, .35, 44, "mandarine"),
        (.012, .378, -.52, .48, 1.31, .46, 32, "roux"),
        (.013, .288, .19, 1.13, 1.69, .65, 16, "brique"),
        (.085, .290, -.96, -.73, -1.22, .43, 21, "roux"),
        (.111, .553, -.94, -.075, -1.06, .37, 30, "feu"),
        (.118, .603, -1.06, -.49, -1.17, .50, 14, "mandarine"),
        (.164, .617, -.34, .29, -.44, .44, 32, "roux"),
        (.180, .608, .29, .89, .36, .65, 19, "mandarine"),
        (.191, .487, .09, .54, 1.13, .39, 43, "feu"),
        (.473, .854, -1.06, -1.21, -1.45, .56, 13, "lin"),
        (.462, .880, -.42, -.42, -1.08, .51, 26, "creme"),
        (.465, .984, .31, .06, -.38, .52, 23, "ivoire"),
        (.472, .892, .90, .85, .91, .69, 24, "creme"),
    ]
    for s in (-1, 1):
        for i, (debut, fin, a0, a1, a2, w, haut, c) in enumerate(patrons):
            def flamme(u, v):
                t = debut+(fin-debut)*u
                angle = courbe([(a0,), (a1,), (a2,)], u)[0]
                largeur = .007+w*(1-u**2.25)**1.1
                a = angle+v*largeur
                if s < 0:
                    a = pi-a+.02
                h = -8*(1-u)**5 + haut*(1-(1-u)**3)
                h += (8*(1-v*v)+12*v)*largeur*1.6
                h += (11 if i < 9 else 13)*u**5
                if i >= 9:
                    h *= 1-.52*u**5
                elif i in (0, 1, 2):
                    h += 8*sin(pi*u)
                if i in (4, 8):
                    h -= 27*(1-u)**3
                if i == 4:
                    h += 6*sin(pi*u)
                if i == 7:
                    a += .32*s*sin(pi*u)
                if i == 3:
                    h += 9*u**4
                return panache(t, a, h)
            feuille("Volute %02d" % (i+1), "queue", c, flamme, 18, 5, 2.8)


def poitrail():
    # Jabot en trois rangs imbriqués. Les côtés se retroussent vers
    # l'extérieur et la pointe médiane descend entre les deux épaules.
    for i, (largeur, nombre, debut, fin) in enumerate([
        (.46, 5, 492, 263), (.41, 6, 551, 357), (.38, 7, 628, 436)]):
        for j in range(nombre):
            a = (j-(nombre-1)/2)*.40
            c = [('lin', 'creme'), ('creme', 'lin'), ('ivoire', 'creme')][i][j % 2]
            def goutte(t, v):
                z = debut+(fin-debut+abs(a)**1.6*62)*t
                b = a*(.78+.48*t*t)+.22*sin(2*pi*t+.55*j)*t
                w = largeur*(1-t**1.55)**1.28 + .005
                b += v*w
                _, y, _, rx, ry = courbe(COU, max(0, (z-331)/327))
                h = 6 - 30*(1-t)**6 + i*10 + (21+8*(j % 2))*sin(pi*t*.8) + 34*t**4*abs(a)
                h += 9*(1-abs(v))*sin(pi*t) - 7*v*w
                r = 1-max(0, (368-z)/150)**1.25*.52
                return V(((rx+h)*sin(b)*r, y-(ry+h+21)*cos(b) + 46*max(0,(424-z)/162)**1.2, z))
            feuille("Jabot %d" % (i+1), "poitrail", c, goutte, 10, 4)
    for i in range(3):
        for j in range(7):
            a = pi+(j-3)*.65
            def col(t, v):
                z = 577+i*30-(194-34*i)*t+30*cos(a)*t
                b = a + .28*t*t*sin(a)+.11*sin(t*2*pi)+v*(.54*(1-t*t)+.01)
                _, y, _, rx, ry = courbe(COU, (z-331)/327)
                h = -10*(1-t)**4+6*i+13*sin(pi*t)+t**4*22-7*v*(1-t*t)
                return V(((rx+h)*sin(b), y-(ry+h)*cos(b), z))
            feuille("Col", "corps", ['brique', 'roux', 'mandarine'][(i+j%2) % 3], col, 8, 3)


def manteau():
    for s in (-1, 1):
        for j, (a, debut, fin, torsion, teinte) in enumerate([
            (2.88, .19, .82, -.08, 'ble'), (2.46, .22, .76, .14, 'lin'),
            (2.02, .18, .68, .28, 'roux'), (1.54, .19, .73, .24, 'brique'),
            (1.04, .15, .84, .45, 'mandarine'), (.60, .12, .93, .61, 'roux'),
            (.17, .18, .90, .28, 'feu')]):
            def cape(t, v):
                b = a + torsion*t + .18*sin(2*pi*t+.19*j)+v*(.45*(1-t**3.8)+.012)
                h = 5+2.9*j+4*sin(pi*t)*(1-v*v)-27*t**4+7*v*(1-t*t)
                return tronc(debut+(fin-debut)*t, s*b, h-26*(1-t)**5)
            feuille("Selle", "corps", teinte, cape, 12, 4)


def pantalons():
    for s in (-1, 1):
        x, y = s*85, (288 if s == 1 else 154)
        profils = [(s*54, 177, 456, 30, 36), (s*64, 170, 395, 62, 87),
                   (x, y-70, 316, 54, 70), (x, y-15, 260, 43, 53),
                   (x, y+21, 196, 33, 39), (x, y+29, 135, 32, 34)]
        if s == -1:
            profils[2] = (x, 131, 316, 54, 70)
        avant = ([(63, -159, 445, 45, 54), (74, -171, 361, 57, 72),
                  (74, -161, 283, 47, 51), (75, -181, 202, 36, 41), (76, -225, 103, 32, 33)]
                 if s > 0 else
                 [(-67, -169, 441, 46, 60), (-76, -171, 351, 53, 65),
                  (-79, -198, 294, 47, 59), (-83, -245, 271, 38, 42)])
        for arriere, guide in enumerate([avant, profils]):
            for rang in range(2):
                for i in range(6):
                    angle = i*pi/3+.32*rang
                    debut = .014 if rang else .28
                    fin = (.70 if rang else .94)-.15*(i % 3)/2
                    if not arriere and s == 1:
                        fin -= .17 if i == 3 else .132
                    if not arriere and s == -1:
                        fin += .02
                    def ecaille(t, v):
                        x0, y0, z, rx, ry = courbe(guide, debut+(fin-debut)*t)
                        a = angle + (.76 if rang else -.74)*t + .27*sin(2*pi*t)+ v*(.78*(1-t**1.54)**1.28+.009)
                        h = -5*(1-t)**4 + 8*rang + 9*sin(pi*t) + 6*t**3 - 7*v*(1-t**1.54)**1.28
                        if not arriere and s == -1:
                            z -= 11*t**4
                        return V((x0+s*(rx+h)*sin(a), y0-(ry+h)*cos(a), z))
                    c = (['brique', 'roux', 'mandarine'] if rang == 0 else
                         ['mandarine', 'feu', 'roux'])[i % 3]
                    feuille("Culotte" if arriere else "Manche", "pattes", c, ecaille, 8, 3)


def finitions():
    for s in (-1, 1):
        for j in range(3):
            a = .26+.55*j
            def nuque(t, v):
                b = a + .46*t*t + v*(.53*(1-t*t)+.005)
                r = 28+82*sin(t*pi*.7)+13*t-10*v*(1-t)
                return tete((s*r*sin(b)*1.31, -r*cos(b), 112-154*t-15*j))
            feuille("Nuque", "tête", ["mandarine", "roux", "brique"][j], nuque, 10, 4)
    for i in range(3):
        def guetre(t, v):
            angle = i*1.52-1.6-1.28*t+.17*sin(2*pi*t)+v*(.92*(1-t*t)+.01)
            _, y, z, r = courbe([(0, -172, 246, 36), (0, -194, 179, 44),
                                 (0, -216, 128, 35)], t)
            return V((76+(r+5)*sin(angle), y-(r+4)*cos(angle), z+13*i))
        feuille("Guêtre", "pattes", "cacao", guetre, 10, 4, 2, "cuir")


def construire():
    global animaux
    presenter.vider()
    MAT.clear()
    animaux = presenter.collection()
    bpy.context.scene.cycles.seed = 93
    ambre()
    anatomie()
    poitrail()
    manteau()
    pantalons()
    visage()
    finitions()
    queue()


def controle():
    """Mesurer aussi les raccords que le comptage des arêtes ne teste pas."""
    from mathutils.bvhtree import BVHTree

    pieces = list(animaux.objects)
    arbres = []
    replis = []
    appuis = []
    for o in pieces:
        points = [v.co for v in o.data.vertices]
        faces = [p.vertices[:] for p in o.data.polygons]
        arbre = BVHTree.FromPolygons(points, faces)
        arbres.append(arbre)
        if any(not set(faces[i]).intersection(faces[j]) for i, j in arbre.overlap(arbre)):
            replis.append(o.name)
        if min(p.z for p in points) == 0:
            appuis.append(o.name)
    # Connexité du graphe des contacts réels, à partir du tronc.
    lies = {0}
    while True:
        suite = lies | {i for i in range(len(pieces)) if i not in lies and
                        any(arbres[i].overlap(arbres[j]) for j in lies)}
        if suite == lies:
            break
        lies = suite
    isoles = [p.name for i, p in enumerate(pieces) if i not in lies]
    sol = presenter.boite()[0].z
    print("CONTROLE", dict(isoles=isoles, replis=replis, sol=sol, appuis=appuis))
    if isoles or replis or sol != 0 or len(appuis) != 3:
        raise ValueError("Revoir les raccords et les appuis avant le rendu.")


if __name__ == "__main__":
    sortie, brouillon = presenter.arguments()
    construire()
    controle()
    presenter.tout(sortie, brouillon)
