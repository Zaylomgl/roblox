"""Banc de présentation commun aux deux auteurs (Claude et Astra) — auteur de ce fichier : Claude.

Même studio, mêmes caméras et mêmes mesures pour tous les animaux : on compare les modèles,
pas les éclairages. Fonctionne avec Blender en arrière-plan et avec le module Python `bpy`.

Contrat pour le script d'un auteur :
    import os, sys
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "commun"))
    import presenter
    sortie, brouillon = presenter.arguments()
    presenter.vider()                       # scène vide
    animaux = presenter.collection()        # collection « ANIMAL » : tout l'animal va dedans
    ... construire l'animal : debout sur le plan z = 0, tourné vers -Y, hauteur libre ...
    presenter.marquer(objet, groupe="queue", papier=True)   # pour les comptes
    presenter.tout(sortie, brouillon)       # heros.png, tour.png, petit.png, comptes.json

Lancement :
    blender -b --factory-startup -t 8 -P <auteur>/renard_<auteur>.py -- <dossier de sortie> [brouillon]
    python3 <auteur>/renard_<auteur>.py <dossier de sortie> [brouillon]        (module bpy)
"""

import json
import math
import os
import sys

import bpy
import bmesh
import numpy as np
from mathutils import Vector

NOM = "ANIMAL"
LIMITE_ROBLOX = 20000  # triangles par maillage, page « General specifications » de Roblox


def arguments():
    a = sys.argv
    a = a[a.index("--") + 1 :] if "--" in a else a[1:]
    sortie = a[0] if a else "sortie"
    return sortie, "brouillon" in a[1:]


def vider():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for bloc in (bpy.data.meshes, bpy.data.materials, bpy.data.curves, bpy.data.images):
        for element in list(bloc):
            bloc.remove(element)


def collection():
    c = bpy.data.collections.get(NOM)
    if c is None:
        c = bpy.data.collections.new(NOM)
        bpy.context.scene.collection.children.link(c)
    return c


def marquer(objet, groupe="autre", papier=False):
    """Range l'objet dans un groupe pour les comptes ; `papier=True` : c'est une vraie feuille découpée."""
    objet["groupe"] = groupe
    objet["papier"] = 1 if papier else 0
    return objet


def _objets():
    return [o for o in collection().all_objects if o.type == "MESH"]


def boite():
    graphe = bpy.context.evaluated_depsgraph_get()
    mini, maxi = Vector((1e9, 1e9, 1e9)), Vector((-1e9, -1e9, -1e9))
    for o in _objets():
        e = o.evaluated_get(graphe)
        for coin in e.bound_box:
            p = e.matrix_world @ Vector(coin)
            mini = Vector(map(min, mini, p))
            maxi = Vector(map(max, maxi, p))
    return mini, maxi


def comptes():
    graphe = bpy.context.evaluated_depsgraph_get()
    groupes, total, feuilles, ouvertes, plus_gros = {}, 0, 0, 0, 0
    objets = _objets()
    for o in objets:
        e = o.evaluated_get(graphe)
        m = e.to_mesh()
        bm = bmesh.new()
        bm.from_mesh(m)
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        n = len(bm.faces)
        if o.get("papier"):
            feuilles += 1
            if any(not a.is_manifold for a in bm.edges):
                ouvertes += 1
        bm.free()
        e.to_mesh_clear()
        total += n
        plus_gros = max(plus_gros, n)
        g = o.get("groupe", "autre")
        groupes[g] = groupes.get(g, 0) + n
    mini, maxi = boite()
    return {
        "triangles_total": total,
        "triangles_par_groupe": dict(sorted(groupes.items())),
        "objets": len(objets),
        "feuilles_de_papier": feuilles,
        "feuilles_non_fermees": ouvertes,
        "plus_gros_maillage": plus_gros,
        "limite_roblox_par_maillage": LIMITE_ROBLOX,
        "taille": [round(maxi[i] - mini[i], 3) for i in range(3)],
    }


def _matiere_sol():
    m = bpy.data.materials.new("_studio_sol")
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (0.5, 0.51, 0.53, 1)
    b.inputs["Roughness"].default_value = 0.95
    return m


def studio(brouillon):
    scene = bpy.context.scene
    mini, maxi = boite()
    centre = (mini + maxi) / 2
    rayon = max((maxi - mini).length / 2, 0.01)

    monde = bpy.data.worlds.new("_studio_monde")
    monde.use_nodes = True
    fond = monde.node_tree.nodes.get("Background")
    fond.inputs["Color"].default_value = (0.72, 0.73, 0.75, 1)
    fond.inputs["Strength"].default_value = 0.45
    scene.world = monde

    maille = bpy.data.meshes.new("_studio_sol")
    t = rayon * 40
    maille.from_pydata([(-t, -t, 0), (t, -t, 0), (t, t, 0), (-t, t, 0)], [], [(0, 1, 2, 3)])
    sol = bpy.data.objects.new("_studio_sol", maille)
    sol.location = (centre.x, centre.y, min(mini.z, 0.0) - 0.0005)
    sol.data.materials.append(_matiere_sol())
    scene.collection.objects.link(sol)

    pivot = bpy.data.objects.new("_studio_pivot", None)
    pivot.location = centre
    scene.collection.objects.link(pivot)

    def lampe(nom, position, energie, taille, couleur):
        d = bpy.data.lights.new(nom, "AREA")
        d.energy, d.size, d.color = energie * rayon * rayon, taille * rayon, couleur
        o = bpy.data.objects.new(nom, d)
        o.parent = pivot
        o.location = Vector(position) * rayon
        o.rotation_euler = (-o.location).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(o)

    lampe("_studio_cle", (-2.6, -3.0, 3.4), 120, 3.2, (1.0, 0.95, 0.88))
    lampe("_studio_debouche", (3.2, -2.2, 1.2), 32, 4.0, (0.88, 0.93, 1.0))
    lampe("_studio_contre", (0.6, 3.4, 2.6), 60, 2.4, (1.0, 0.97, 0.92))

    donnees = bpy.data.cameras.new("_studio_camera")
    donnees.lens = 85
    donnees.sensor_width = 36
    camera = bpy.data.objects.new("_studio_camera", donnees)
    camera.parent = pivot
    demi = math.atan(18 / 85)
    distance = rayon * 1.12 / math.sin(demi)
    hauteur = math.radians(11)
    camera.location = (0, -distance * math.cos(hauteur), distance * math.sin(hauteur))
    camera.rotation_euler = (-camera.location).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(camera)
    scene.camera = camera

    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 14 if brouillon else 56
    scene.cycles.use_adaptive_sampling = True
    try:
        scene.cycles.use_denoising = True
    except Exception:
        pass
    scene.cycles.max_bounces = 4
    scene.view_settings.view_transform = "Standard"
    scene.render.image_settings.file_format = "PNG"
    scene.render.film_transparent = False
    return pivot


def _rendre(chemin, cote):
    scene = bpy.context.scene
    scene.render.resolution_x = scene.render.resolution_y = cote
    scene.render.resolution_percentage = 100
    scene.render.filepath = chemin
    bpy.ops.render.render(write_still=True)


def _lire(chemin):
    image = bpy.data.images.load(chemin)
    l, h = image.size
    pixels = np.empty(l * h * 4, dtype=np.float32)
    image.pixels.foreach_get(pixels)
    bpy.data.images.remove(image)
    return pixels.reshape(h, l, 4)


def _ecrire(pixels, chemin):
    h, l, _ = pixels.shape
    image = bpy.data.images.new("_planche", l, h, alpha=True)
    image.pixels.foreach_set(np.ascontiguousarray(pixels, dtype=np.float32).ravel())
    image.filepath_raw = chemin
    image.file_format = "PNG"
    image.save()
    bpy.data.images.remove(image)


def tout(sortie, brouillon=False):
    """Rend heros.png (trois quarts), tour.png (huit angles), petit.png (128 px) et écrit comptes.json."""
    os.makedirs(sortie, exist_ok=True)
    sortie = os.path.abspath(sortie)
    mesures = comptes()
    pivot = studio(brouillon)
    grand, vue = (512, 256) if brouillon else (1024, 512)

    pivot.rotation_euler = (0, 0, math.radians(35))
    heros = os.path.join(sortie, "heros.png")
    _rendre(heros, grand)
    pixels = _lire(heros)
    pas = grand // 128
    _ecrire(pixels.reshape(128, pas, 128, pas, 4).mean(axis=(1, 3)), os.path.join(sortie, "petit.png"))

    vues = []
    for i in range(8):
        pivot.rotation_euler = (0, 0, math.radians(45 * i))
        chemin = os.path.join(sortie, f"_vue{i}.png")
        _rendre(chemin, vue)
        vues.append(_lire(chemin))
        os.remove(chemin)
    haut = np.concatenate(vues[:4], axis=1)
    bas = np.concatenate(vues[4:], axis=1)
    _ecrire(np.concatenate([bas, haut], axis=0), os.path.join(sortie, "tour.png"))  # l'image Blender commence en bas

    mesures["brouillon"] = bool(brouillon)
    mesures["blender"] = bpy.app.version_string
    with open(os.path.join(sortie, "comptes.json"), "w", encoding="utf-8") as f:
        json.dump(mesures, f, indent=1, ensure_ascii=False)
    print("COMPTES " + json.dumps(mesures, ensure_ascii=False))
    return mesures
