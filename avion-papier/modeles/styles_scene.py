"""Planche de choix pour Théo : la MÊME petite scène du jeu (lapin, renard, avion en papier,
arbres, buisson, rocher, champignon, barrière, nuage) rendue dans les trois styles des essais.

Les animaux et les décors viennent des fabriques de styles_animaux.py et styles_decors.py,
sans retouche : même caméra, même lumière, mêmes couleurs, mêmes places dans les trois rendus.
Seul l'avion est ajouté ici (trois versions simples, une par style).

Usage : python3 styles_scene.py <dossier de sortie>
Écrit rond.png, cube.png, papier.png, comptes-scene.json et planche-styles.jpg.
Ce sont des rendus Blender : rien de cela n'est encore dans le jeu.
"""
import json
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import styles_animaux as A  # noqa: E402
import styles_decors as D  # noqa: E402

STYLES = (("rond", "A — Rond et lisse"), ("cube", "B — Cube"), ("papier", "C — Papier plié"))
ECHELLE_ANIMAUX = 0.62  # dans le jeu les créatures sont plus petites que les arbres
LARGEUR, HAUTEUR, ECHANTILLONS = 1200, 675, 48


def nouveaux(avant):
    return [o for o in bpy.data.objects if o not in avant]


def avion(style, position):
    """Un avion en papier simple par style, nez vers +Y avant d'être orienté."""
    avant = set(bpy.data.objects)
    blanc = D.mat("avion_blanc", (0.93, 0.93, 0.9), 0.7)
    accent = D.mat("avion_accent", (0.93, 0.33, 0.22), 0.6)
    if style == "papier":
        sommets = [(0, 1.6, 0), (-1.05, -1.0, 0.14), (-0.2, -1.0, 0), (0, -1.0, -0.48), (0.2, -1.0, 0), (1.05, -1.0, 0.14)]
        faces = [(0, 1, 2), (0, 2, 3), (0, 3, 4), (0, 4, 5)]
        maille = bpy.data.meshes.new("avion_papier")
        maille.from_pydata(sommets, [], faces)
        maille.update()
        objet = bpy.data.objects.new("avion_papier", maille)
        bpy.context.collection.objects.link(objet)
        maille.materials.append(blanc)
        maille.materials.append(accent)
        for rang, face in enumerate(maille.polygons):
            face.use_smooth = False
            face.material_index = 1 if rang in (1, 2) else 0  # la quille en couleur
    elif style == "cube":
        D.bloc((0, 0, 0), (0.5, 2.4, 0.4), blanc, 0.1)
        D.bloc((0, -0.2, 0.05), (2.6, 1.0, 0.16), blanc, 0.06)
        D.bloc((0, -1.05, 0.38), (0.16, 0.5, 0.6), accent, 0.05)
        D.bloc((0, 1.05, 0.0), (0.52, 0.5, 0.42), accent, 0.1)
    else:
        D.boule((0, 0, 0), (0.32, 1.35, 0.3), blanc)
        D.boule((0, -0.15, 0.02), (1.45, 0.55, 0.07), blanc)
        D.boule((0, -1.05, 0.3), (0.07, 0.3, 0.34), accent)
        D.boule((0, 1.15, 0.0), (0.24, 0.3, 0.22), accent)
    pieces = nouveaux(avant)
    bpy.ops.object.empty_add(location=(0, 0, 0))
    pivot = bpy.context.object
    for piece in pieces:
        piece.parent = pivot
    pivot.location = position
    # nez vers la droite de l'image, légèrement cabré et incliné vers la caméra
    pivot.rotation_euler = (math.radians(14), math.radians(-16), math.radians(-72))
    return pieces


def triangles():
    graphe = bpy.context.evaluated_depsgraph_get()
    total = 0
    for objet in bpy.data.objects:
        if objet.type != "MESH" or objet.name.startswith("_decor_"):
            continue
        maille = objet.evaluated_get(graphe).to_mesh()
        maille.calc_loop_triangles()
        total += len(maille.loop_triangles)
        objet.evaluated_get(graphe).to_mesh_clear()
    return total


def construire(style):
    for objet in list(bpy.data.objects):
        bpy.data.objects.remove(objet, do_unlink=True)
    getattr(D, style)(None)  # sept décors alignés, de x = -8,8 à x = +7,5
    for espece, x, y in (("lapin", -2.55, -4.6), ("renard", 0.2, -5.0)):
        avant = set(bpy.data.objects)
        getattr(A, style)(0, espece)
        for piece in nouveaux(avant):
            piece.location = Vector(piece.location) * ECHELLE_ANIMAUX
            piece.scale = Vector(piece.scale) * ECHELLE_ANIMAUX
            piece.location.x += x
            piece.location.y += y
    avion(style, (3.9, -3.2, 3.9))
    bpy.context.view_layer.update()
    compte = triangles()

    # Décor commun aux trois rendus (non compté) : herbe, chemin, ciel, soleil, caméra.
    bpy.ops.mesh.primitive_plane_add(size=160, location=(0, 0, 0))
    bpy.context.object.name = "_decor_sol"
    D.fini(bpy.context.object, D.mat("sol", (0.3, 0.62, 0.3), 0.9), False)
    bpy.ops.mesh.primitive_plane_add(size=1, location=(0, -2.3, 0.01))
    chemin = bpy.context.object
    chemin.name = "_decor_chemin"
    chemin.scale = (60, 1.9, 1)
    D.fini(chemin, D.mat("chemin", (0.78, 0.69, 0.47), 0.95), False)
    monde = bpy.data.worlds.get("m") or bpy.data.worlds.new("m")
    monde.use_nodes = True
    monde.node_tree.nodes["Background"].inputs[0].default_value = (0.7, 0.85, 1.0, 1)
    monde.node_tree.nodes["Background"].inputs[1].default_value = 0.45
    scene = bpy.context.scene
    scene.world = monde
    bpy.ops.object.light_add(type="SUN", location=(4, -6, 10))
    soleil = bpy.context.object
    soleil.data.energy = 2.2
    soleil.data.angle = 0.3
    soleil.rotation_euler = (0.85, 0.1, 0.5)
    bpy.ops.object.camera_add(location=(0.2, -19.5, 5.6))
    camera = bpy.context.object
    direction = Vector((-0.5, -1.0, 2.5)) - camera.location
    camera.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    camera.data.lens = 36
    scene.camera = camera
    scene.render.engine = "CYCLES"
    scene.cycles.samples = ECHANTILLONS
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y = LARGEUR, HAUTEUR
    scene.view_settings.view_transform = "Standard"
    return compte


def planche(sortie, comptes):
    from PIL import Image, ImageDraw, ImageFont

    def police(taille, gras=True):
        nom = "DejaVuSans-Bold.ttf" if gras else "DejaVuSans.ttf"
        for dossier in ("/usr/share/fonts/truetype/dejavu/", ""):
            try:
                return ImageFont.truetype(dossier + nom, taille)
            except OSError:
                continue
        return ImageFont.load_default()

    fond, clair, doux = (22, 24, 38), (255, 255, 255), (190, 196, 214)
    marge, bandeau, legende, entete = 16, 64, 46, 104
    largeur = LARGEUR + 2 * marge
    hauteur = entete + len(STYLES) * (bandeau + HAUTEUR + legende) + marge
    image = Image.new("RGB", (largeur, hauteur), fond)
    dessin = ImageDraw.Draw(image)
    dessin.text((marge, 14), "Avion en papier : quel style pour tout le jeu ?", font=police(38), fill=(255, 205, 90))
    dessin.text(
        (marge, 64),
        "La même scène dans les trois styles. Rendus Blender du 28/12/2026 : rien n'est encore dans le jeu.",
        font=police(21, False),
        fill=doux,
    )
    y = entete
    reference = min(comptes.values())
    for style, titre in STYLES:
        dessin.text((marge, y + 12), titre, font=police(36), fill=clair)
        y += bandeau
        image.paste(Image.open(os.path.join(sortie, style + ".png")).convert("RGB"), (marge, y))
        y += HAUTEUR
        rapport = comptes[style] / reference
        texte = f"Scène entière : {comptes[style]:,} triangles".replace(",", " ")
        if rapport > 1.05:
            texte += f"  (environ {rapport:.0f} fois le style le plus léger)"
        else:
            texte += "  (le plus léger des trois)"
        dessin.text((marge, y + 10), texte, font=police(22, False), fill=doux)
        y += legende
    image.save(os.path.join(sortie, "planche-styles.jpg"), quality=88)


def principal(sortie):
    os.makedirs(sortie, exist_ok=True)
    comptes = {}
    for style, _ in STYLES:
        comptes[style] = construire(style)
        bpy.context.scene.render.filepath = os.path.join(sortie, style + ".png")
        bpy.ops.render.render(write_still=True)
    json.dump(comptes, open(os.path.join(sortie, "comptes-scene.json"), "w"), indent=1)
    planche(sortie, comptes)
    print(json.dumps(comptes))


if __name__ == "__main__":
    principal(sys.argv[-1])
