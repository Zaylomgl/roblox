"""Version de jeu du Sunbloom Kirin : regroupement et export — auteur : Claude (28/12/2026).

Le dessin est d'Astra (`astra/kirin.py`, mission D102). Son script construit lui-même la
géométrie légère (mode « jeu » : 11 962 triangles, 156 objets) et pose la teinte de chaque face.
Ce script ne change rien à son dessin : il appelle sa construction et son contrôle, puis soude
les objets en UN maillage qui porte ses couleurs de deux façons (couleurs de sommets « Col »,
et coordonnées de texture vers une petite image de palette), et l'écrit en FBX et en GLB.

Lancer (module bpy, ou Blender sans fenêtre) :
    python3 claude/kirin_jeu.py <dossier de sortie> [brouillon]
    blender -b --factory-startup -t 8 -P claude/kirin_jeu.py -- <dossier de sortie> [brouillon]

Sorties : heros.png, tour.png, petit.png, visage.png, comptes.json (banc commun), puis
kirin-jeu.fbx, kirin-jeu.glb, palette.png et jeu.json (comptes de la version soudée).

Rien ici n'a été importé dans Roblox : l'échelle à l'import, le rendu des couleurs de sommets
et le coût réel sur téléphone sont « non vérifié ».
"""

import json
import os
import sys

import bpy  # avant bmesh : dans le module Python, bmesh n'existe qu'après bpy
import bmesh

sys.dont_write_bytecode = True
ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(ICI, "..", "astra"))
import kirin  # noqa: E402

presenter = kirin.presenter
PALETTE = kirin.PALETTE
NOMS = list(PALETTE)
COLONNES, CASE = 8, 32
LIGNES = -(-len(NOMS) // COLONNES)
LIMITE_ROBLOX = 20000  # triangles par maillage, documentation officielle de Roblox
TEINTES_VUES = set()


def _srgb(nom):
    code = PALETTE[nom]
    return tuple(int(code[i:i + 2], 16) / 255 for i in (0, 2, 4))


def _uv(nom):
    rang = NOMS.index(nom)
    return ((rang % COLONNES + .5) / COLONNES, 1 - (rang // COLONNES + .5) / LIGNES)


def _teinte(materiau):
    """Nom de la teinte d'une matière d'Astra (Blender peut ajouter « .001 » à un nom déjà pris)."""
    nom = materiau.name
    if nom not in PALETTE:
        nom = nom.rsplit(".", 1)[0]
    return NOMS.index(nom)


def matiere_jeu():
    m = bpy.data.materials.get("PapierJeu")
    if m:
        return m
    m = bpy.data.materials.new("PapierJeu")
    if m.node_tree is None:
        m.use_nodes = True
    noeuds, lien = m.node_tree.nodes, m.node_tree.links.new
    b = noeuds.get("Principled BSDF")
    teinte = noeuds.new("ShaderNodeVertexColor")
    teinte.layer_name = "Col"
    lien(teinte.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = .82
    return m


def souder(objets, nom, groupe):
    """Réunit des objets en un maillage : couleurs de sommets « Col » et UV vers la palette."""
    # La teinte voyage dans une couche de faces : elle survit à la triangulation.
    bm = bmesh.new()
    couche = bm.faces.layers.int.new("teinte")
    for o in objets:
        teintes = [_teinte(s.material) for s in o.material_slots]
        debut_f, debut_v = len(bm.faces), len(bm.verts)
        bm.from_mesh(o.data)
        bm.faces.ensure_lookup_table()
        bm.verts.ensure_lookup_table()
        for f in bm.faces[debut_f:]:
            f[couche] = teintes[f.material_index]
            f.material_index = 0
        bmesh.ops.transform(bm, matrix=o.matrix_world, verts=bm.verts[debut_v:])
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    maillage = bpy.data.meshes.new(nom)
    bm.to_mesh(maillage)
    indices = [f[couche] for f in bm.faces]
    bm.free()

    # Les couleurs de coins posées par Astra sont réécrites après la triangulation.
    for attribut in list(maillage.color_attributes):
        maillage.color_attributes.remove(attribut)
    maillage.materials.append(matiere_jeu())
    couleurs = maillage.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    uv = maillage.uv_layers.new(name="Palette")
    for poly, indice in zip(maillage.polygons, indices):
        r, g, b = _srgb(NOMS[indice])
        u, v = _uv(NOMS[indice])
        for boucle in poly.loop_indices:
            couleurs.data[boucle].color_srgb = (r, g, b, 1)
            uv.data[boucle].uv = (u, v)
    maillage.update()
    objet = bpy.data.objects.new(nom, maillage)
    presenter.collection().objects.link(objet)
    presenter.marquer(objet, groupe, False)
    TEINTES_VUES.update(NOMS[i] for i in indices)
    return objet


def regrouper(objets):
    """Un objet par groupe du banc (corps, tête, queue…) : le banc garde ses cadrages."""
    groupes = {}
    for o in objets:
        groupes.setdefault(o.get("groupe", "autre"), []).append(o)
    soudes = [souder(liste, "Kirin " + g, g) for g, liste in sorted(groupes.items())]
    for o in objets:
        bpy.data.objects.remove(o, do_unlink=True)
    return soudes


def palette(chemin):
    largeur, hauteur = COLONNES * CASE, LIGNES * CASE
    image = bpy.data.images.new("palette", largeur, hauteur, alpha=False)
    pixels = [1.0] * (largeur * hauteur * 4)
    for rang, nom in enumerate(NOMS):
        r, g, b = _srgb(nom)
        colonne, ligne = rang % COLONNES, rang // COLONNES
        for y in range(hauteur - (ligne + 1) * CASE, hauteur - ligne * CASE):
            for x in range(colonne * CASE, (colonne + 1) * CASE):
                p = 4 * (y * largeur + x)
                pixels[p:p + 3] = (r, g, b)
    image.pixels = pixels
    image.colorspace_settings.name = "sRGB"
    image.filepath_raw = chemin
    image.file_format = "PNG"
    image.save()
    return largeur, hauteur


def mesures(objet):
    bm = bmesh.new()
    bm.from_mesh(objet.data)
    ouvertes = sum(1 for a in bm.edges if not a.is_manifold)
    iles, vus = 0, set()
    for v in bm.verts:
        if v.index in vus:
            continue
        iles += 1
        pile = [v]
        while pile:
            s = pile.pop()
            if s.index in vus:
                continue
            vus.add(s.index)
            pile.extend(a.other_vert(s) for a in s.link_edges)
    resultat = {"triangles": len(bm.faces), "sommets": len(bm.verts), "aretes_ouvertes": ouvertes, "pieces_fermees": iles}
    bm.free()
    return resultat


def souder_tout(soudes):
    bm = bmesh.new()
    for o in soudes:
        debut = len(bm.verts)
        bm.from_mesh(o.data)
        bm.verts.ensure_lookup_table()
        bmesh.ops.transform(bm, matrix=o.matrix_world, verts=bm.verts[debut:])
    maillage = bpy.data.meshes.new("KirinJeu")
    bm.to_mesh(maillage)
    bm.free()
    maillage.materials.append(matiere_jeu())
    objet = bpy.data.objects.new("KirinJeu", maillage)
    bpy.context.scene.collection.objects.link(objet)
    return objet


def exporter(soudes, sortie):
    """Soude les groupes en un seul maillage et l'écrit en FBX et en GLB."""
    unique = souder_tout(soudes)
    donnees = mesures(unique)
    donnees["attributs"] = {"couleurs": [c.name for c in unique.data.color_attributes], "uv": [u.name for u in unique.data.uv_layers]}
    for o in bpy.context.scene.objects:
        o.select_set(False)
    unique.select_set(True)
    bpy.context.view_layer.objects.active = unique
    fbx = os.path.join(sortie, "kirin-jeu.fbx")
    glb = os.path.join(sortie, "kirin-jeu.glb")
    bpy.ops.export_scene.fbx(filepath=fbx, use_selection=True, object_types={"MESH"}, mesh_smooth_type="FACE",
                             colors_type="SRGB", add_leaf_bones=False, bake_anim=False, path_mode="STRIP")
    bpy.ops.export_scene.gltf(filepath=glb, use_selection=True, export_format="GLB", export_apply=True,
                              export_animations=False, export_materials="EXPORT")
    donnees["fichiers"] = {os.path.basename(f): os.path.getsize(f) for f in (fbx, glb)}
    bpy.data.objects.remove(unique, do_unlink=True)
    return donnees


if __name__ == "__main__":
    sortie, brouillon = presenter.arguments()
    os.makedirs(sortie, exist_ok=True)
    kirin.construire(True)
    triangles, isoles, replis, sol, appuis = kirin.controle()
    if not brouillon and (isoles or replis or sol != 0 or appuis != 3):
        raise SystemExit("Le contrôle d'Astra échoue : raccords ou appuis à corriger avant la soudure.")
    avant = presenter.comptes()
    soudes = regrouper(list(kirin.base.animaux.objects))
    presenter.tout(sortie, brouillon)
    jeu = exporter(soudes, sortie)
    jeu["palette_px"] = palette(os.path.join(sortie, "palette.png"))
    jeu["couleurs"] = len(NOMS)
    jeu["teintes_utilisees"] = len(TEINTES_VUES)
    jeu["avant_soudure"] = {"triangles": avant["triangles_total"], "objets": avant["objets"]}
    jeu["controle_astra"] = {"triangles": triangles, "isoles": len(isoles), "replis": len(replis), "sol": sol, "appuis": appuis}
    jeu["haute_definition"] = {"triangles": 46730, "objets": 274, "source": "astra/sortie-kirin/comptes.json"}
    jeu["limite_roblox_par_maillage"] = LIMITE_ROBLOX
    jeu["brouillon"] = bool(brouillon)
    jeu["blender"] = bpy.app.version_string
    with open(os.path.join(sortie, "jeu.json"), "w", encoding="utf-8") as f:
        json.dump(jeu, f, ensure_ascii=False, indent=1)
    print("JEU", json.dumps(jeu, ensure_ascii=False))
    if jeu["triangles"] > LIMITE_ROBLOX:
        raise SystemExit("Le maillage dépasse la limite de Roblox.")
