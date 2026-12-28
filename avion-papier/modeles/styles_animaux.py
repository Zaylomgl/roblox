"""Planche d'essai : le même lapin et le même renard dans trois styles, pour que Théo choisisse.
Usage : python3 styles_animaux.py <dossier de sortie>
Les fabriques (rond, cube, papier) sont aussi importées par styles_scene.py."""
import sys, math
import bpy
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
MATS = {}

def mat(nom, rgb, rugosite=0.55, brillant=False):
    if nom in MATS:
        return MATS[nom]
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Roughness"].default_value = 0.08 if brillant else rugosite
    MATS[nom] = m
    return m

def fini(o, m, lisse=True, niveaux=0, rot=None):
    if rot:
        o.rotation_euler = rot
    o.data.materials.append(m)
    for p in o.data.polygons:
        p.use_smooth = lisse
    if niveaux:
        s = o.modifiers.new("s", "SUBSURF"); s.levels = niveaux; s.render_levels = niveaux
    return o

def boule(pos, ech, m, seg=32, rot=None):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=seg // 2, location=pos)
    o = bpy.context.object; o.scale = ech
    return fini(o, m, True, 0, rot)

def bloc(pos, ech, m, arrondi=0.18, rot=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos)
    o = bpy.context.object; o.scale = ech
    bpy.ops.object.transform_apply(scale=True)
    bv = o.modifiers.new("b", "BEVEL"); bv.width = arrondi; bv.segments = 6
    return fini(o, m, True, 0, rot)

def facette(pos, ech, m, sub=1, rot=None):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, location=pos)
    o = bpy.context.object; o.scale = ech
    return fini(o, m, False, 0, rot)

def cone(pos, r, h, m, sommets=4, lisse=False, rot=None, r2=0.0):
    bpy.ops.mesh.primitive_cone_add(vertices=sommets, radius1=r, radius2=r2, depth=h, location=pos)
    return fini(bpy.context.object, m, lisse, 0, rot)

NOIR = lambda: mat("noir", (0.015, 0.015, 0.02), brillant=True)
BLANC = lambda: mat("blanc", (0.9, 0.9, 0.9))
ROSE = lambda: mat("rose", (1.0, 0.55, 0.65))

def yeux(x, y, z, ecart, r, haut=1.0):
    for s in (-1, 1):
        boule((x + s * ecart, y, z), (r, r * 0.55, r * haut), NOIR())
        boule((x + s * ecart + r * 0.3, y - r * 0.45, z + r * 0.35 * haut), (r * 0.3, r * 0.2, r * 0.3), BLANC())

# ---- Style A : rond et mignon -------------------------------------------------
def rond(x, espece):
    lapin = espece == "lapin"
    c = mat("A" + espece, (0.86, 0.83, 0.8) if lapin else (0.9, 0.3, 0.05))
    clair = BLANC()
    boule((x, 0, 0.72), (0.78, 0.72, 0.7), c)                      # corps
    boule((x, -0.08, 1.75), (1.0, 0.92, 0.9), c)                   # grosse tête
    yeux(x, -0.86, 1.78, 0.42, 0.21, 1.15)
    for s in (-1, 1):
        boule((x + s * 0.68, -0.7, 1.5), (0.17, 0.08, 0.11), ROSE())  # joues
        boule((x + s * 0.36, -0.38, 0.12), (0.26, 0.34, 0.16), clair if lapin else mat("Apatte", (0.25, 0.14, 0.1)))
    boule((x, -0.97, 1.55), (0.09, 0.07, 0.07), ROSE() if lapin else NOIR())  # truffe
    if lapin:
        for s in (-1, 1):
            boule((x + s * 0.4, 0.05, 3.0), (0.22, 0.14, 0.72), c, rot=(0, s * 0.18, 0))
            boule((x + s * 0.4, -0.06, 3.0), (0.12, 0.08, 0.55), ROSE(), rot=(0, s * 0.18, 0))
        boule((x, 0.72, 0.62), (0.22, 0.22, 0.22), clair)
    else:
        boule((x, -0.72, 1.45), (0.5, 0.3, 0.34), clair)             # museau blanc
        for s in (-1, 1):
            cone((x + s * 0.62, 0.0, 2.72), 0.34, 0.7, c, 24, True, rot=(0, s * 0.3, 0))
            cone((x + s * 0.62, -0.1, 2.68), 0.2, 0.48, mat("Aoreille", (0.25, 0.14, 0.1)), 24, True, rot=(0, s * 0.3, 0))
        boule((x + 0.55, 0.85, 0.75), (0.34, 0.6, 0.34), c, rot=(0.9, 0, 0.4))
        boule((x + 0.72, 1.2, 1.08), (0.24, 0.3, 0.24), clair, rot=(0.9, 0, 0.4))

# ---- Style B : cube -----------------------------------------------------------
def cube(x, espece):
    lapin = espece == "lapin"
    c = mat("B" + espece, (0.86, 0.83, 0.8) if lapin else (0.9, 0.3, 0.05))
    clair = BLANC()
    bloc((x, 0, 1.3), (1.9, 1.7, 1.75), c, 0.32)                    # gros cube
    for s in (-1, 1):
        for a in (-1, 1):
            bloc((x + s * 0.55, a * 0.45, 0.25), (0.5, 0.5, 0.5), clair if lapin else mat("Bpatte", (0.25, 0.14, 0.1)), 0.14)
        bloc((x + s * 0.42, -0.86, 1.45), (0.24, 0.1, 0.52), NOIR(), 0.05)   # yeux hauts
        bloc((x + s * 0.42 + 0.05, -0.92, 1.6), (0.09, 0.04, 0.12), BLANC(), 0.02)
        bloc((x + s * 0.72, -0.86, 1.0), (0.26, 0.06, 0.14), ROSE(), 0.03)
    bloc((x, -0.88, 1.05), (0.2, 0.08, 0.12), ROSE() if lapin else NOIR(), 0.03)
    if lapin:
        for s in (-1, 1):
            bloc((x + s * 0.5, 0.2, 2.9), (0.42, 0.3, 1.4), c, 0.13)
            bloc((x + s * 0.5, 0.04, 2.9), (0.2, 0.06, 1.0), ROSE(), 0.03)
        bloc((x, 0.95, 0.9), (0.45, 0.3, 0.45), clair, 0.13)
    else:
        bloc((x, -0.86, 0.82), (1.1, 0.1, 0.62), clair, 0.04)
        for s in (-1, 1):
            cone((x + s * 0.62, 0.2, 2.5), 0.45, 0.7, c, 4, False, rot=(0, 0, math.pi / 4))
        bloc((x + 0.5, 1.15, 1.0), (0.5, 0.9, 0.5), c, 0.14, rot=(0.5, 0, 0.3))
        bloc((x + 0.62, 1.55, 1.25), (0.42, 0.36, 0.42), clair, 0.12, rot=(0.5, 0, 0.3))

# ---- Style C : papier plié ----------------------------------------------------
def papier(x, espece):
    lapin = espece == "lapin"
    c = mat("C" + espece, (0.86, 0.84, 0.8) if lapin else (0.9, 0.3, 0.05), 0.8)
    clair = mat("Cblanc", (0.9, 0.89, 0.86), 0.8)
    facette((x, 0.1, 0.75), (0.85, 1.0, 0.72), c, 1)               # corps facetté
    facette((x, -0.55, 1.75), (0.8, 0.78, 0.72), c, 1)             # tête facettée
    for s in (-1, 1):
        boule((x + s * 0.34, -1.18, 1.82), (0.1, 0.06, 0.13), NOIR(), 16)
        cone((x + s * 0.4, -0.35, 0.22), 0.22, 0.45, clair if lapin else mat("Cpatte", (0.25, 0.14, 0.1), 0.8), 4)
        cone((x + s * 0.4, 0.6, 0.22), 0.22, 0.45, clair if lapin else mat("Cpatte", (0.25, 0.14, 0.1), 0.8), 4)
    if lapin:
        cone((x, -1.28, 1.6), 0.09, 0.14, ROSE(), 3, rot=(math.pi / 2, 0, 0))
    if lapin:
        for s in (-1, 1):
            cone((x + s * 0.34, -0.4, 3.0), 0.26, 1.5, c, 3, rot=(0, s * 0.16, 0))
        facette((x, 1.05, 0.8), (0.24, 0.24, 0.24), clair, 1)
    else:
        cone((x, -1.32, 1.6), 0.34, 0.75, clair, 4, rot=(math.pi / 2, 0, math.pi / 4))   # museau blanc
        cone((x, -1.72, 1.6), 0.07, 0.12, NOIR(), 4, rot=(math.pi / 2, 0, 0))            # truffe
        facette((x, -0.55, 0.78), (0.45, 0.4, 0.5), clair, 1)                            # poitrail
        sombre = mat("Cpatte", (0.25, 0.14, 0.1), 0.8)
        for s in (-1, 1):
            cone((x + s * 0.5, -0.4, 2.6), 0.34, 0.85, c, 3, rot=(0, s * 0.28, 0))
            cone((x + s * 0.61, -0.4, 2.98), 0.12, 0.3, sombre, 3, rot=(0, s * 0.28, 0))
        cone((x + 0.45, 1.3, 1.05), 0.4, 1.5, c, 4, rot=(-1.0, 0, 0.3))
        cone((x + 0.62, 1.88, 1.42), 0.24, 0.55, clair, 4, rot=(-1.0, 0, 0.3))

FAB = [("rond", rond), ("cube", cube), ("papier", papier)]
import json, os
def principal(sortie):
    os.makedirs(sortie, exist_ok=True)
    comptes = {}

    def triangles(objets):
        dg = bpy.context.evaluated_depsgraph_get()
        total = 0
        for o in objets:
            m = o.evaluated_get(dg).to_mesh()
            m.calc_loop_triangles()
            total += len(m.loop_triangles)
            o.evaluated_get(dg).to_mesh_clear()
        return total

    for nom, f in FAB:
        for o in list(bpy.data.objects):
            bpy.data.objects.remove(o, do_unlink=True)
        comptes[nom] = {}
        for espece, dx in (("lapin", -1.75), ("renard", 1.75)):
            debut = set(bpy.data.objects)
            f(0, espece)
            nouveaux = list(set(bpy.data.objects) - debut)
            for o in nouveaux:
                o.location.x += dx
            bpy.context.view_layer.update()
            comptes[nom][espece] = {"triangles": triangles(nouveaux), "pieces": len(nouveaux)}
        bpy.ops.mesh.primitive_plane_add(size=80, location=(0, 0, 0))
        fini(bpy.context.object, mat("sol", (0.3, 0.62, 0.3), 0.9))
        monde = bpy.data.worlds.get("m") or bpy.data.worlds.new("m")
        monde.use_nodes = True
        monde.node_tree.nodes["Background"].inputs[0].default_value = (0.7, 0.85, 1.0, 1)
        monde.node_tree.nodes["Background"].inputs[1].default_value = 0.45
        scene.world = monde
        bpy.ops.object.light_add(type="SUN", location=(4, -6, 10)); soleil = bpy.context.object
        soleil.data.energy = 2.2; soleil.data.angle = 0.3; soleil.rotation_euler = (0.85, 0.1, 0.5)
        bpy.ops.object.camera_add(location=(0, -11.5, 4.6)); cam = bpy.context.object
        cible = Vector((0, 0, 1.6)); d = cible - cam.location
        cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler(); cam.data.lens = 50
        scene.camera = cam
        scene.render.engine = "CYCLES"; scene.cycles.samples = 40; scene.cycles.use_denoising = True
        scene.render.resolution_x, scene.render.resolution_y = 760, 560
        scene.view_settings.view_transform = "Standard"
        scene.render.filepath = os.path.join(sortie, nom + ".png")
        bpy.ops.render.render(write_still=True)
    json.dump(comptes, open(os.path.join(sortie, "comptes.json"), "w"), indent=1)
    print(json.dumps(comptes))


if __name__ == "__main__":
    principal(sys.argv[-1])
