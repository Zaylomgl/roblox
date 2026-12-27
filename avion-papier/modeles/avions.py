"""Modèles Blender des douze avions en papier, de l'anneau et de l'œuf.

Usage (Blender 5.x en module Python, `pip install bpy`) :
    python3 avion-papier/modeles/avions.py            # exporte glb/*.glb
    python3 avion-papier/modeles/avions.py --rendu    # et dessine planche.png

Repère Blender : X à droite, Y vers le nez, Z vers le haut. Unité : 1 = 1 stud.
Chaque avion est une feuille pliée (une seule nappe de faces, épaissie par un
modificateur Solidify) avec des UV à plat vus du dessus : une texture de papier
s'y pose comme sur la vraie feuille avant pliage.
"""
import math
import os
import sys

import bpy
import bmesh

ICI = os.path.dirname(os.path.abspath(__file__))
SORTIE = os.path.join(ICI, "glb")

# l = longueur, e = demi-envergure, q = profondeur de la quille, d = dièdre (hauteur du bout d'aile),
# a = ailette de bout d'aile, n = nez tronqué (0 = pointu), s = second pli d'aile (0..1), c = empennage
AVIONS = {
    "fleche":      dict(l=7.0,  e=3.2, q=1.2, d=0.55, a=0.0, n=0.0, s=0.0, c=0.0, couleur=(1.00, 1.00, 1.00)),
    "cahier":      dict(l=7.5,  e=3.8, q=1.2, d=0.60, a=0.0, n=0.0, s=0.45, c=0.0, couleur=(0.99, 0.98, 0.94)),
    "journal":     dict(l=7.5,  e=4.4, q=1.3, d=0.70, a=0.0, n=0.18, s=0.5, c=0.0, couleur=(0.84, 0.83, 0.79)),
    "carton":      dict(l=8.5,  e=4.2, q=1.5, d=0.50, a=0.0, n=0.25, s=0.0, c=1.2, couleur=(0.76, 0.60, 0.42)),
    "origami":     dict(l=8.0,  e=4.6, q=1.2, d=0.90, a=0.9, n=0.0, s=0.55, c=0.0, couleur=(0.94, 0.33, 0.24)),
    "balsa":       dict(l=8.5,  e=5.2, q=1.0, d=0.45, a=0.8, n=0.3, s=0.0, c=1.4, couleur=(0.91, 0.81, 0.61)),
    "cerf_volant": dict(l=7.0,  e=5.6, q=0.9, d=1.10, a=0.0, n=0.0, s=0.6, c=0.0, couleur=(0.24, 0.77, 0.95)),
    "alu":         dict(l=9.5,  e=5.0, q=1.4, d=0.60, a=1.0, n=0.0, s=0.4, c=1.5, couleur=(0.83, 0.86, 0.90)),
    "carbone":     dict(l=10.5, e=4.6, q=1.5, d=0.40, a=1.1, n=0.0, s=0.5, c=1.6, couleur=(0.16, 0.18, 0.22)),
    "reacteur":    dict(l=10.5, e=5.4, q=1.6, d=0.55, a=1.2, n=0.12, s=0.5, c=1.8, couleur=(0.96, 0.96, 0.98)),
    "stellaire":   dict(l=11.0, e=6.0, q=1.5, d=0.95, a=1.3, n=0.0, s=0.6, c=1.6, couleur=(0.18, 0.16, 0.42)),
    "legende":     dict(l=12.0, e=6.4, q=1.7, d=1.00, a=1.5, n=0.0, s=0.65, c=2.0, couleur=(1.00, 0.78, 0.24)),
}


def vider():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def matiere(nom, couleur, metal=0.0, rugosite=0.6):
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*couleur, 1)
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Roughness"].default_value = rugosite
    return m


def avion(nom, p):
    l, e, q, d, a, n, s, c = (p[k] for k in "leqdansc")
    bm = bmesh.new()
    V = lambda x, y, z: bm.verts.new((x, y, z))
    nez = l / 2 - n * l          # un nez tronqué recule la pointe
    faces = []
    haut_nez = V(0, nez, 0)
    haut_queue = V(0, -l / 2, 0)
    bas_queue = V(0, -l / 2, -q)
    bas_nez = V(0, nez - 0.6, -q * 0.15) if n > 0 else None
    for cote in (-1, 1):
        bout = V(cote * e, -l / 2, d)
        if n > 0:  # nez large de planeur
            epaule = V(cote * e * 0.45, nez, d * 0.2)
            pointe = [haut_nez, epaule]
        else:
            pointe = [haut_nez]
        if s > 0:  # second pli : l'aile se casse le long d'une ligne nez → bord de fuite
            pli = V(cote * e * s, -l / 2, -0.18)
            faces.append(([*pointe[:1], pli, haut_queue] if cote > 0 else [*pointe[:1], haut_queue, pli]))
            ext = [*pointe, bout, pli] if cote > 0 else [*pointe[::-1], pli, bout][::-1][::-1]
            if cote > 0:
                faces.append([pointe[0], *pointe[1:], bout, pli])
            else:
                faces.append([pointe[0], pli, bout, *pointe[1:][::-1]])
        else:
            if cote > 0:
                faces.append([pointe[0], *pointe[1:], bout, haut_queue])
            else:
                faces.append([pointe[0], haut_queue, bout, *pointe[1:][::-1]])
        if a > 0:  # ailette relevée en bout d'aile
            a1 = V(cote * (e + a * 0.25), -l / 2, d + a)
            a2 = V(cote * e * 0.72, -l / 2 + l * 0.32, d * 0.72)
            faces.append([bout, a1, a2] if cote > 0 else [bout, a2, a1])
    # quille (le pli central)
    if bas_nez:
        faces.append([haut_nez, haut_queue, bas_queue, bas_nez])
    else:
        faces.append([haut_nez, haut_queue, bas_queue])
    if c > 0:  # empennage vertical
        d1 = V(0, -l / 2, c)
        d2 = V(0, -l / 2 + c * 1.3, 0)
        faces.append([haut_queue, d2, d1])
    for f in faces:
        try:
            bm.faces.new(f)
        except ValueError:
            pass
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    # UV à plat : vue du dessus, la feuille remplit le carré
    uv = bm.loops.layers.uv.new("UVMap")
    for face in bm.faces:
        for loop in face.loops:
            x, y, _ = loop.vert.co
            loop[uv].uv = (0.5 + x / (2 * (e + a + 0.2)), 0.5 + y / l)
    maillage = bpy.data.meshes.new(nom)
    bm.to_mesh(maillage)
    bm.free()
    objet = bpy.data.objects.new(nom, maillage)
    bpy.context.collection.objects.link(objet)
    epais = objet.modifiers.new("Epaisseur", "SOLIDIFY")
    epais.thickness = 0.09
    epais.offset = 0
    maillage.materials.append(matiere(nom, p["couleur"], metal=0.9 if nom in ("alu", "legende") else 0.0, rugosite=0.35 if nom in ("alu", "legende", "stellaire") else 0.7))
    return objet


def anneau():
    bpy.ops.mesh.primitive_torus_add(major_radius=8, minor_radius=0.55, major_segments=40, minor_segments=10)
    o = bpy.context.object
    o.name = "anneau"
    o.rotation_euler = (math.radians(90), 0, 0)
    o.data.materials.append(matiere("anneau", (1.0, 0.84, 0.31), metal=0.6, rugosite=0.3))
    return o


def oeuf():
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1.6, segments=24, ring_count=14)
    o = bpy.context.object
    o.name = "oeuf"
    for v in o.data.vertices:  # sphère étirée vers le haut, plus étroite au sommet
        t = (v.co.z + 1.6) / 3.2
        v.co.x *= 1 - 0.22 * t
        v.co.y *= 1 - 0.22 * t
        v.co.z *= 1.32
    bpy.ops.object.shade_smooth()
    o.data.materials.append(matiere("oeuf", (1.0, 0.98, 0.94), rugosite=0.5))
    return o


def exporter(objet):
    bpy.ops.object.select_all(action="DESELECT")
    objet.select_set(True)
    bpy.context.view_layer.objects.active = objet
    chemin = os.path.join(SORTIE, objet.name + ".glb")
    bpy.ops.export_scene.gltf(filepath=chemin, use_selection=True, export_apply=True, export_format="GLB", export_yup=True)
    deps = bpy.context.evaluated_depsgraph_get()
    m = objet.evaluated_get(deps).to_mesh()
    m.calc_loop_triangles()
    return len(m.loop_triangles), os.path.getsize(chemin)


def construire():
    vider()
    os.makedirs(SORTIE, exist_ok=True)
    objets = [avion(nom, p) for nom, p in AVIONS.items()] + [anneau(), oeuf()]
    for o in objets:
        triangles, taille = exporter(o)
        print(f"{o.name:12s} {triangles:5d} triangles  {taille / 1024:6.1f} Ko")
    return objets


def rendu(objets):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.cycles.device = "CPU"
    scene.render.resolution_x, scene.render.resolution_y = 1600, 900
    scene.render.film_transparent = False
    monde = bpy.data.worlds.new("Ciel")
    monde.use_nodes = True
    monde.node_tree.nodes["Background"].inputs[0].default_value = (0.16, 0.36, 0.72, 1)
    monde.node_tree.nodes["Background"].inputs[1].default_value = 0.7
    scene.view_settings.view_transform = "Standard"
    scene.world = monde
    for i, o in enumerate(objets[:12]):  # grille 4 x 3, vue de trois quarts
        o.location = ((i % 4 - 1.5) * 17, (1 - i // 4) * 15, 0)
        o.rotation_euler = (math.radians(12), 0, math.radians(-28))
    objets[12].location = (-12, -27, 0)
    objets[12].scale = (0.5, 0.5, 0.5)
    objets[13].location = (12, -27, 0)
    objets[13].scale = (2.2, 2.2, 2.2)
    soleil = bpy.data.objects.new("Soleil", bpy.data.lights.new("Soleil", "SUN"))
    soleil.data.energy = 2.6
    soleil.rotation_euler = (math.radians(50), 0, math.radians(30))
    scene.collection.objects.link(soleil)
    cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    cam.location = (0, -62, 70)
    cam.rotation_euler = (math.radians(38), 0, 0)
    cam.data.lens = 34
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.render.filepath = os.path.join(ICI, "planche.png")
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    liste = construire()
    if "--rendu" in sys.argv:
        rendu(liste)
