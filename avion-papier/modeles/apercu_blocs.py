"""Aperçu hors Roblox des créatures en blocs — auteur : Claude (28/12/2026).

Dessine avec Blender les pièces écrites par `essais/apercu.luau` : mêmes formes, tailles,
positions et couleurs que dans le jeu. Sert tant que personne ne peut ouvrir Roblox Studio.

    lune run avion-papier/essais/apercu <place.rbxl> bestiaire.json
    python3 avion-papier/modeles/apercu_blocs.py bestiaire.json <dossier de sortie> [taille en px]

Écrit une vignette PNG par créature (`<id>.png`) et par finition du renard (`finition-<id>.png`).

Ce n'est PAS une capture du jeu : éclairage, matières et particules du moteur ne sont pas
reproduits (une pièce Neon est seulement rendue lumineuse). L'orientation des pièces en coin
(WedgePart : pente du haut de la face arrière vers le bas de la face avant) est « non vérifiée ».
"""

import json
import math
import os
import sys

import bpy  # avant bmesh
import bmesh
from mathutils import Matrix, Vector

# Roblox : Y en haut, l'animal regarde vers +Z. Blender : Z en haut, on le regarde depuis -Y.
REPERE = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
MATIERES = {}


def lineaire(x):
    return x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4


def matiere(couleur, nom, opacite):
    cle = (tuple(round(c, 3) for c in couleur), nom, round(opacite, 2))
    if cle in MATIERES:
        return MATIERES[cle]
    m = MATIERES[cle] = bpy.data.materials.new("%s-%d" % (nom, len(MATIERES)))
    if m.node_tree is None:
        m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    rgb = tuple(lineaire(c) for c in couleur) + (1,)
    b.inputs["Base Color"].default_value = rgb
    b.inputs["Roughness"].default_value = {"Metal": .28, "Slate": .9, "Fabric": .95, "Cardboard": .95}.get(nom, .42)
    if nom == "Metal":
        b.inputs["Metallic"].default_value = .9
    if nom == "Neon":
        b.inputs["Emission Color"].default_value = rgb
        b.inputs["Emission Strength"].default_value = 2.2
    if nom == "Glass" or opacite > 0:
        b.inputs["Alpha"].default_value = max(.25, 1 - max(opacite, .45 if nom == "Glass" else 0))
    return m


def construire(pieces, nom):
    bm = bmesh.new()
    liste = []
    for p in pieces:
        r, t = p["r"], p["t"]
        monde = Matrix(((r[0], r[3], r[6], p["p"][0]), (r[1], r[4], r[7], p["p"][1]),
                        (r[2], r[5], r[8], p["p"][2]), (0, 0, 0, 1)))
        m = REPERE @ monde @ Matrix.Diagonal((t[0] / 2, t[1] / 2, t[2] / 2, 1))
        mat = matiere(p["c"], p["m"], p.get("o", 0))
        if mat not in liste:
            liste.append(mat)
        avant = set(bm.faces)
        if p["f"] == "boule":
            bmesh.ops.create_uvsphere(bm, u_segments=28, v_segments=16, radius=1, matrix=m)
        elif p["f"] == "bloc":
            bmesh.ops.create_cube(bm, size=2, matrix=m)
        elif p["f"] == "cylindre":
            # Dans Roblox, l'axe d'un cylindre est l'axe X de la pièce.
            couche = Matrix.Rotation(math.radians(90), 4, "Y")
            bmesh.ops.create_cone(bm, cap_ends=True, segments=28, radius1=1, radius2=1, depth=2, matrix=m @ couche)
        else:
            # Coin : base entière, face arrière (+Z) entière, pente vers l'avant (-Z).
            s = [bm.verts.new(m @ Vector(v)) for v in
                 ((-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1), (-1, 1, 1), (1, 1, 1))]
            for f in ((0, 1, 2, 3), (3, 2, 5, 4), (0, 4, 5, 1), (0, 3, 4), (1, 5, 2)):
                bm.faces.new([s[i] for i in f])
        for f in set(bm.faces) - avant:
            f.material_index = liste.index(mat)
            f.smooth = p["f"] == "boule"
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    maillage = bpy.data.meshes.new(nom)
    bm.to_mesh(maillage)
    bm.free()
    for mat in liste:
        maillage.materials.append(mat)
    objet = bpy.data.objects.new(nom, maillage)
    bpy.context.scene.collection.objects.link(objet)
    return objet


def studio(taille):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 40
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 4
    scene.render.resolution_x = scene.render.resolution_y = taille
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "Standard"
    monde = bpy.data.worlds.new("Monde")
    monde.use_nodes = True
    fond = monde.node_tree.nodes["Background"]
    fond.inputs[0].default_value = (.62, .65, .72, 1)
    fond.inputs[1].default_value = .75
    scene.world = monde
    sol = bpy.data.meshes.new("Sol")
    sol.from_pydata([(-80, -80, 0), (80, -80, 0), (80, 80, 0), (-80, 80, 0)], [], [(0, 1, 2, 3)])
    sol.materials.append(matiere((.74, .76, .80), "Sol", 0))
    scene.collection.objects.link(bpy.data.objects.new("Sol", sol))
    soleil = bpy.data.lights.new("Soleil", "SUN")
    soleil.energy = 3.2
    soleil.angle = math.radians(18)
    lampe = bpy.data.objects.new("Soleil", soleil)
    lampe.rotation_euler = (math.radians(48), 0, math.radians(-38))
    scene.collection.objects.link(lampe)
    camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    camera.data.lens = 70
    scene.collection.objects.link(camera)
    scene.camera = camera
    return scene, camera


def cadrer(camera, objet):
    coins = [objet.matrix_world @ Vector(c) for c in objet.bound_box]
    mini = Vector((min(c[i] for c in coins) for i in range(3)))
    maxi = Vector((max(c[i] for c in coins) for i in range(3)))
    centre = (mini + maxi) / 2
    rayon = (maxi - mini).length / 2 * 1.08
    azimut, hauteur = math.radians(34), math.radians(13)
    direction = Vector((math.sin(azimut) * math.cos(hauteur), -math.cos(azimut) * math.cos(hauteur), math.sin(hauteur)))
    angle = 2 * math.atan(camera.data.sensor_width / 2 / camera.data.lens)
    camera.location = centre + direction * (rayon / math.tan(angle / 2))
    camera.rotation_euler = (-direction).to_track_quat("-Z", "Y").to_euler()


def rendre(scene, camera, pieces, chemin):
    objet = construire(pieces, "Creature")
    bpy.context.view_layer.update()
    cadrer(camera, objet)
    scene.render.filepath = chemin
    bpy.ops.render.render(write_still=True)
    maillage = objet.data
    bpy.data.objects.remove(objet, do_unlink=True)
    bpy.data.meshes.remove(maillage)


if __name__ == "__main__":
    arguments = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    donnees = json.load(open(arguments[0], encoding="utf-8"))
    sortie = arguments[1]
    seulement = set(arguments[3].split(",")) if len(arguments) > 3 else None
    os.makedirs(sortie, exist_ok=True)
    scene, camera = studio(int(arguments[2]) if len(arguments) > 2 else 420)
    for espece in donnees["especes"]:
        if seulement is None or espece["id"] in seulement:
            rendre(scene, camera, espece["pieces"], os.path.join(sortie, espece["id"] + ".png"))
    for finition in donnees["finitions"]:
        if seulement is None or "finitions" in seulement:
            rendre(scene, camera, finition["pieces"], os.path.join(sortie, "finition-" + finition["id"] + ".png"))
    print("APERCU", len(donnees["especes"]), "espèces")
