"""Version de jeu du renard fusionné — auteur : Claude (28/12/2026).

Le renard haute définition d'Astra (`astra/renard_v2.py`, 67 600 triangles, 251 objets) ne peut
pas entrer tel quel dans Roblox. Ce script le reconstruit SANS toucher aux fichiers d'Astra :
il rappelle ses fonctions avec moins de segments, éclaircit les familles de feuilles les plus
nombreuses, puis soude le tout en UN maillage qui porte ses couleurs de deux façons (couleurs
de sommets, et coordonnées de texture vers une petite image de palette).

Lancer (module bpy, ou Blender sans fenêtre) :
    python3 claude/renard_jeu.py <dossier de sortie> [brouillon]
    blender -b --factory-startup -t 8 -P claude/renard_jeu.py -- <dossier de sortie> [brouillon]

Sorties : heros.png, tour.png, petit.png, visage.png, comptes.json (banc commun), puis
renard-jeu.fbx, renard-jeu.glb, palette.png et jeu.json (comptes de la version soudée).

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
import renard_v2 as v2  # noqa: E402

base = v2.base
presenter = base.presenter

LIMITE_ROBLOX = 20000  # triangles par maillage (spécifications générales, page officielle)

# ── Réglages de la version de jeu ────────────────────────────────────────────────────────────
# Segments des feuilles : (facteur sur la longueur, minimum en longueur, maximum en largeur),
# par famille d'abord, par groupe sinon.
FEUILLES = {
    "Ruban de queue": (.45, 8, 2),  # longs rubans courbes : en dessous, la queue devient anguleuse
    "Feuille de flanc": (.40, 5, 2),
    "Paupière": (.60, 8, 3),
    "regard": (.50, 5, 3),
    "museau": (.40, 4, 2),
    "tête": (.34, 3, 2),
    "oreilles": (.34, 3, 2),
    "*": (.24, 3, 2),
}
# Gardées telles quelles : l'iris est calculé par Astra sur la grille d'origine de la cornée.
PLEINES = {"Cornée"}
# Volumes porteurs : (facteur en longueur, facteur en tour, minimum en longueur, minimum en tour).
VOLUMES = {"regard": (.6, .6, 4, 8), "museau": (.5, .5, 3, 6), "*": (.5, .42, 4, 7)}
# Familles éclaircies : motif garder/jeter répété, et élargissement des feuilles gardées pour
# refermer les jours. Les autres familles sont gardées entières.
ECLAIRCIR = {
    "Manche": ((1, 0), 1.5),
    "Culotte": ((1, 0), 1.5),
    "Col": ((1, 1, 0), 1.25),
    "Ruban de queue": ((1, 1, 0), 1.25),
    "Feuille de flanc": ((1, 1, 1, 0), 1.15),
}
# Trop petits pour se voir en jeu (sillons des pieds, pli du nez, second éclat de l'œil).
RETIRER = {"Sillon": (0,), "Philtrum": (0,), "Éclat": (1, 0)}

compte = {}
bilan = {"feuilles_gardees": 0, "feuilles_retirees": 0, "volumes_gardes": 0, "volumes_retires": 0}
feuille_hd, volume_hd = base.feuille, base.volume


def _garder(nom, table):
    """Vrai si cette occurrence de la famille `nom` est gardée ; l'élargissement en second."""
    if nom not in table:
        return True, 1.0
    regle = table[nom]
    motif, large = (regle if isinstance(regle[0], tuple) else (regle, 1.0))
    rang = compte.get(nom, 0)
    compte[nom] = rang + 1
    return bool(motif[rang % len(motif)]), large


def feuille(nom, groupe, c, surface, n=10, k=4, ep=2.3, bord=None):
    garder, large = _garder(nom, {**ECLAIRCIR, **RETIRER})
    if not garder:
        bilan["feuilles_retirees"] += 1
        return None
    bilan["feuilles_gardees"] += 1
    if nom in PLEINES:
        return feuille_hd(nom, groupe, c, surface, n, k, ep, bord)
    facteur, mini, travers = FEUILLES.get(nom) or FEUILLES.get(groupe, FEUILLES["*"])
    forme = surface if large == 1 else (lambda u, v: surface(u, v * large))
    # Un peu plus épaisse : à la taille d'un animal de l'enclos, la tranche claire doit rester visible.
    return feuille_hd(nom, groupe, c, forme, min(n, max(mini, round(n * facteur))), max(2, min(k, travers)),
                      ep * 1.25, bord)


def volume(nom, groupe, c, surface, n=12, k=20, zones=None):
    garder, _ = _garder(nom, RETIRER)
    if not garder:
        bilan["volumes_retires"] += 1
        return None
    bilan["volumes_gardes"] += 1
    fn, fk, nmin, kmin = VOLUMES.get(groupe, VOLUMES["*"])
    return volume_hd(nom, groupe, c, surface, max(nmin, round(n * fn)), max(kmin, round(k * fk)), zones)


def construire():
    """Le renard d'Astra, reconstruit léger. Rend les objets de la collection."""
    compte.clear()
    for cle in bilan:
        bilan[cle] = 0
    base.feuille, base.volume = feuille, volume
    try:
        v2.construire()
    finally:
        base.feuille, base.volume = feuille_hd, volume_hd
    return [o for o in presenter.collection().all_objects if o.type == "MESH"]


# ── Couleurs : une seule matière, la teinte vient des sommets ────────────────────────────────
# La palette d'Astra, plus deux teintes pour l'iris (lues dans sa rampe de l'œil).
PALETTE = {**base.PALETTE, "iris": "FFB127", "iris_fonce": "CA6410"}
NOMS = sorted(PALETTE)
CASE, COLONNES, LIGNES = 32, 8, 4  # image de palette de 256 × 128 px, cases de 32 px
assert len(NOMS) <= COLONNES * LIGNES


def _srgb(nom):
    code = PALETTE[nom]
    return tuple(int(code[i:i + 2], 16) / 255 for i in (0, 2, 4))


def _uv(nom):
    rang = NOMS.index(nom)
    return ((rang % COLONNES + .5) / COLONNES, 1 - (rang // COLONNES + .5) / LIGNES)


def _iris(rayon):
    """La rampe de l'iris d'Astra, ramenée à des aplats : pupille, iris, cerne, blanc."""
    if rayon < .31:
        return "encre"
    if rayon < .44:
        return "iris"
    if rayon < .50:
        return "iris_fonce"
    if rayon < .54:
        return "cafe"
    return "creme"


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
        matieres = [NOMS.index(s.material.name) for s in o.material_slots]
        debut_f, debut_v = len(bm.faces), len(bm.verts)
        bm.from_mesh(o.data)
        bm.faces.ensure_lookup_table()
        bm.verts.ensure_lookup_table()
        iris = bm.verts.layers.float_vector.get("Iris") if o.name.startswith("Cornée") else None
        for f in bm.faces[debut_f:]:
            f[couche] = matieres[f.material_index]
            if iris is not None and f.material_index == 0:
                # Face de la cornée : sa teinte vient de la distance au centre de l'iris.
                centre = sum((v[iris] for v in f.verts), start=f.verts[0][iris] * 0) / len(f.verts)
                f[couche] = NOMS.index(_iris(centre.length))
            f.material_index = 0
        bmesh.ops.transform(bm, matrix=o.matrix_world, verts=bm.verts[debut_v:])
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    maillage = bpy.data.meshes.new(nom)
    bm.to_mesh(maillage)
    indices = [f[couche] for f in bm.faces]
    bm.free()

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
    return objet


def regrouper(objets):
    """Un objet par groupe du banc (corps, tête, queue…) : le banc garde ses cadrages."""
    groupes = {}
    for o in objets:
        groupes.setdefault(o.get("groupe", "autre"), []).append(o)
    soudes = [souder(liste, "Renard " + g, g) for g, liste in sorted(groupes.items())]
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
    m = objet.data
    bm = bmesh.new()
    bm.from_mesh(m)
    ouvertes = sum(1 for a in bm.edges if not a.is_manifold)
    iles = 0
    vus = set()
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


def exporter(soudes, sortie):
    """Soude les groupes en un seul maillage et l'écrit en FBX et en GLB."""
    unique = souder_tout(soudes)
    donnees = mesures(unique)
    for o in bpy.context.scene.objects:
        o.select_set(False)
    unique.select_set(True)
    bpy.context.view_layer.objects.active = unique
    fbx = os.path.join(sortie, "renard-jeu.fbx")
    glb = os.path.join(sortie, "renard-jeu.glb")
    bpy.ops.export_scene.fbx(filepath=fbx, use_selection=True, object_types={"MESH"}, mesh_smooth_type="FACE",
                             colors_type="SRGB", add_leaf_bones=False, bake_anim=False, path_mode="STRIP")
    bpy.ops.export_scene.gltf(filepath=glb, use_selection=True, export_format="GLB", export_apply=True,
                              export_animations=False, export_materials="EXPORT")
    donnees["fichiers"] = {os.path.basename(f): os.path.getsize(f) for f in (fbx, glb)}
    bpy.data.objects.remove(unique, do_unlink=True)
    return donnees


def souder_tout(soudes):
    bm = bmesh.new()
    for o in soudes:
        debut = len(bm.verts)
        bm.from_mesh(o.data)
        bm.verts.ensure_lookup_table()
        bmesh.ops.transform(bm, matrix=o.matrix_world, verts=bm.verts[debut:])
    maillage = bpy.data.meshes.new("RenardJeu")
    bm.to_mesh(maillage)
    bm.free()
    maillage.materials.append(matiere_jeu())
    objet = bpy.data.objects.new("RenardJeu", maillage)
    bpy.context.scene.collection.objects.link(objet)
    return objet


if __name__ == "__main__":
    sortie, brouillon = presenter.arguments()
    os.makedirs(sortie, exist_ok=True)
    pieces = construire()
    avant = presenter.comptes()
    soudes = regrouper(pieces)
    presenter.tout(sortie, brouillon)
    jeu = exporter(soudes, sortie)
    jeu["palette_px"] = palette(os.path.join(sortie, "palette.png"))
    jeu["couleurs"] = len(NOMS)
    jeu["avant_soudure"] = {"triangles": avant["triangles_total"], "objets": avant["objets"]}
    jeu["haute_definition"] = {"triangles": 67600, "objets": 251, "source": "astra/sortie-v2-pc/comptes.json"}
    jeu["limite_roblox_par_maillage"] = LIMITE_ROBLOX
    jeu.update(bilan)
    jeu["brouillon"] = bool(brouillon)
    with open(os.path.join(sortie, "jeu.json"), "w", encoding="utf-8") as f:
        json.dump(jeu, f, ensure_ascii=False, indent=1)
    print("JEU", json.dumps(jeu, ensure_ascii=False))
    if jeu["triangles"] > LIMITE_ROBLOX:
        raise SystemExit("Le maillage dépasse la limite de Roblox.")
