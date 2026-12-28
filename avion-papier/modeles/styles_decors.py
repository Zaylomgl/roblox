"""Planche d'essai des décors : arbre, sapin, buisson, rocher, champignon, nuage et barrière,
dans les trois styles des essais d'animaux. Formes originales, faites à la main dans ce script.
Usage : python3 styles_decors.py <dossier de sortie>
Les fabriques (rond, cube, papier) sont aussi importées par styles_scene.py."""
import sys, os, math, json
import bpy
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
MATS = {}

def mat(nom, rgb, rugosite=0.6):
    if nom not in MATS:
        m = bpy.data.materials.new(nom); m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (*rgb, 1); b.inputs["Roughness"].default_value = rugosite
        MATS[nom] = m
    return MATS[nom]

def fini(o, m, lisse, rot=None):
    if rot: o.rotation_euler = rot
    o.data.materials.append(m)
    for p in o.data.polygons: p.use_smooth = lisse
    return o

def boule(pos, ech, m, rot=None):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, location=pos)
    o = bpy.context.object; o.scale = ech; return fini(o, m, True, rot)

def bloc(pos, ech, m, arrondi=0.18, rot=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos)
    o = bpy.context.object; o.scale = ech; bpy.ops.object.transform_apply(scale=True)
    bv = o.modifiers.new("b", "BEVEL"); bv.width = arrondi; bv.segments = 4
    return fini(o, m, True, rot)

def facette(pos, ech, m, sub=1, rot=None):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, location=pos)
    o = bpy.context.object; o.scale = ech; return fini(o, m, False, rot)

def cone(pos, r, h, m, sommets=24, lisse=True, rot=None, r2=0.0):
    bpy.ops.mesh.primitive_cone_add(vertices=sommets, radius1=r, radius2=r2, depth=h, location=pos)
    return fini(bpy.context.object, m, lisse, rot)

def tube(pos, r, h, m, sommets=24, lisse=True, r2=None, rot=None):
    return cone(pos, r, h, m, sommets, lisse, rot, r if r2 is None else r2)

VERT, VERT2, SAPIN = (0.22, 0.6, 0.2), (0.4, 0.75, 0.25), (0.08, 0.38, 0.22)
TRONC, ROC, ROUGE, BLANC, BOIS = (0.36, 0.22, 0.12), (0.5, 0.52, 0.56), (0.85, 0.15, 0.12), (0.92, 0.92, 0.92), (0.62, 0.42, 0.24)

def rond(p):
    v, v2, s, t = mat("Av", VERT), mat("Av2", VERT2), mat("As", SAPIN), mat("At", TRONC)
    x = -7.5   # arbre
    tube((x, 0, 1.1), 0.38, 2.2, t, r2=0.28)
    for dx, dy, dz, r in ((0, 0, 3.1, 1.5), (-0.9, 0.2, 2.6, 1.05), (0.9, -0.1, 2.7, 1.1), (0.1, 0.3, 4.1, 1.0)):
        boule((x + dx, dy, dz), (r, r, r * 0.92), v if dz < 4 else v2)
    x = -4.3   # sapin
    tube((x, 0, 0.5), 0.26, 1.0, t)
    for i, (r, h, z) in enumerate(((1.35, 1.7, 1.6), (1.05, 1.5, 2.6), (0.72, 1.3, 3.5))):
        cone((x, 0, z), r, h, s)
        boule((x, 0, z - h / 2 + 0.05), (r, r, 0.22), s)
    x = -1.6   # buisson
    for dx, dy, r in ((0, 0, 0.8), (-0.65, 0.1, 0.6), (0.7, -0.05, 0.62)):
        boule((x + dx, dy, r * 0.8), (r, r, r * 0.85), v2)
    for dx, dz in ((-0.3, 1.05), (0.35, 0.9), (0.75, 0.65)):
        boule((x + dx, -0.55, dz), (0.11, 0.11, 0.11), mat("Ab", ROUGE))
    x = 1.0    # rocher
    boule((x, 0, 0.45), (0.95, 0.8, 0.6), mat("Ar", ROC)); boule((x + 0.8, -0.2, 0.28), (0.5, 0.45, 0.36), mat("Ar", ROC))
    x = 3.3    # champignon
    tube((x, 0, 0.45), 0.22, 0.9, mat("Ac", BLANC), r2=0.17)
    boule((x, 0, 0.95), (0.75, 0.75, 0.5), mat("Ach", ROUGE))
    for a in range(5):
        boule((x + 0.45 * math.cos(a * 1.26 - 1.2), 0.45 * math.sin(a * 1.26 - 1.2), 1.36), (0.12, 0.12, 0.06), mat("Ac", BLANC))
    x = 5.9    # barrière
    for dx in (-0.9, 0, 0.9):
        tube((x + dx, 0, 0.55), 0.13, 1.1, mat("Abo", BOIS)); boule((x + dx, 0, 1.12), (0.16, 0.16, 0.16), mat("Abo", BOIS))
    for z in (0.4, 0.85):
        tube((x, 0, z), 0.07, 2.2, mat("Abo", BOIS), rot=(0, math.pi / 2, 0))
    for dx, dz, r in ((0, 0, 0.9), (-0.9, -0.1, 0.65), (0.95, -0.1, 0.7), (0.3, 0.25, 0.75)):   # nuage
        boule((-3.2 + dx, 3.5, 6.0 + dz), (r, r * 0.8, r * 0.75), mat("An", BLANC))

def cube(p):
    v, v2, s, t = mat("Bv", VERT), mat("Bv2", VERT2), mat("Bs", SAPIN), mat("Bt", TRONC)
    x = -7.5
    bloc((x, 0, 1.1), (0.6, 0.6, 2.2), t, 0.1)
    bloc((x, 0, 3.2), (2.6, 2.6, 2.2), v, 0.35); bloc((x + 0.2, 0.1, 4.5), (1.6, 1.6, 1.2), v2, 0.28)
    x = -4.3
    bloc((x, 0, 0.5), (0.5, 0.5, 1.0), t, 0.08)
    for w, h, z in ((2.4, 0.9, 1.4), (1.8, 0.9, 2.2), (1.2, 0.9, 3.0), (0.6, 0.8, 3.75)):
        bloc((x, 0, z), (w, w, h), s, 0.16)
    x = -1.6
    bloc((x, 0, 0.55), (1.5, 1.2, 1.1), v2, 0.25); bloc((x + 0.75, -0.1, 0.4), (0.9, 0.9, 0.8), v, 0.2)
    for dx, dz in ((-0.4, 0.9), (0.3, 0.75)):
        bloc((x + dx, -0.62, dz), (0.2, 0.1, 0.2), mat("Bb", ROUGE), 0.04)
    x = 1.0
    bloc((x, 0, 0.45), (1.6, 1.3, 0.9), mat("Br", ROC), 0.22, rot=(0, 0, 0.3)); bloc((x + 0.9, -0.2, 0.28), (0.8, 0.7, 0.56), mat("Br", ROC), 0.16, rot=(0, 0, -0.2))
    x = 3.3
    bloc((x, 0, 0.45), (0.4, 0.4, 0.9), mat("Bc", BLANC), 0.08)
    bloc((x, 0, 1.1), (1.4, 1.4, 0.6), mat("Bch", ROUGE), 0.18)
    for dx, dy in ((-0.4, -0.4), (0.4, -0.4), (0, 0.3)):
        bloc((x + dx, dy, 1.42), (0.24, 0.24, 0.06), mat("Bc", BLANC), 0.02)
    x = 5.9
    for dx in (-0.9, 0, 0.9):
        bloc((x + dx, 0, 0.6), (0.24, 0.24, 1.2), mat("Bbo", BOIS), 0.05)
    for z in (0.4, 0.85):
        bloc((x, 0, z), (2.2, 0.12, 0.16), mat("Bbo", BOIS), 0.03)
    bloc((-3.2, 3.5, 6.0), (2.6, 1.2, 0.9), mat("Bn", BLANC), 0.3); bloc((-2.8, 3.5, 6.6), (1.4, 1.0, 0.7), mat("Bn", BLANC), 0.25)

def papier(p):
    v, v2, s, t = mat("Cv", VERT, 0.85), mat("Cv2", VERT2, 0.85), mat("Cs", SAPIN, 0.85), mat("Ct", TRONC, 0.85)
    x = -7.5
    tube((x, 0, 1.1), 0.36, 2.2, t, 5, False, r2=0.24)
    facette((x, 0, 3.3), (1.6, 1.6, 1.5), v, 1, rot=(0.2, 0.3, 0.5)); facette((x + 0.5, 0.2, 4.3), (0.95, 0.95, 0.9), v2, 1, rot=(0.6, 0.1, 0.2))
    x = -4.3
    tube((x, 0, 0.5), 0.24, 1.0, t, 5, False)
    for i, (r, h, z) in enumerate(((1.4, 1.6, 1.6), (1.1, 1.5, 2.55), (0.75, 1.4, 3.5))):
        cone((x, 0, z), r, h, s, 6, False, rot=(0, 0, i * 0.5))
    x = -1.6
    facette((x, 0, 0.6), (0.95, 0.85, 0.7), v2, 1, rot=(0.3, 0.2, 0.1)); facette((x + 0.8, -0.1, 0.42), (0.6, 0.55, 0.5), v, 1, rot=(0.1, 0.5, 0.9))
    x = 1.0
    facette((x, 0, 0.45), (1.0, 0.8, 0.62), mat("Cr", ROC, 0.85), 1, rot=(0.4, 0.2, 0.7)); facette((x + 0.85, -0.2, 0.28), (0.5, 0.45, 0.38), mat("Cr", ROC, 0.85), 1, rot=(0.9, 0.1, 0.2))
    x = 3.3
    tube((x, 0, 0.45), 0.2, 0.9, mat("Cc", BLANC, 0.85), 5, False, r2=0.14)
    cone((x, 0, 1.15), 0.85, 0.7, mat("Cch", ROUGE, 0.85), 7, False)
    x = 5.9
    for dx in (-0.9, 0, 0.9):
        cone((x + dx, 0, 0.65), 0.17, 1.3, mat("Cbo", BOIS, 0.85), 4, False, r2=0.1)
    for z in (0.4, 0.85):
        tube((x, 0, z), 0.07, 2.2, mat("Cbo", BOIS, 0.85), 3, False, rot=(0, math.pi / 2, 0))
    facette((-3.2, 3.5, 6.0), (1.4, 0.8, 0.6), mat("Cn", BLANC, 0.85), 1, rot=(0.2, 0.1, 0.4)); facette((-2.3, 3.5, 6.2), (0.8, 0.6, 0.45), mat("Cn", BLANC, 0.85), 1, rot=(0.5, 0.3, 0.1))

def principal(sortie):
    os.makedirs(sortie, exist_ok=True)
    comptes = {}
    for nom, f in (("rond", rond), ("cube", cube), ("papier", papier)):
        for o in list(bpy.data.objects):
            bpy.data.objects.remove(o, do_unlink=True)
        f(None)
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get(); total = 0
        for o in bpy.data.objects:
            m = o.evaluated_get(dg).to_mesh(); m.calc_loop_triangles(); total += len(m.loop_triangles); o.evaluated_get(dg).to_mesh_clear()
        comptes[nom] = {"triangles": total, "pieces": len(bpy.data.objects)}
        bpy.ops.mesh.primitive_plane_add(size=120, location=(0, 0, 0)); fini(bpy.context.object, mat("sol", (0.3, 0.62, 0.3), 0.9), False)
        monde = bpy.data.worlds.get("m") or bpy.data.worlds.new("m"); monde.use_nodes = True
        monde.node_tree.nodes["Background"].inputs[0].default_value = (0.7, 0.85, 1.0, 1)
        monde.node_tree.nodes["Background"].inputs[1].default_value = 0.45
        scene.world = monde
        bpy.ops.object.light_add(type="SUN", location=(4, -6, 10)); so = bpy.context.object
        so.data.energy = 2.2; so.data.angle = 0.3; so.rotation_euler = (0.85, 0.1, 0.5)
        bpy.ops.object.camera_add(location=(-0.8, -22.5, 7.4)); cam = bpy.context.object
        d = Vector((-0.8, 0, 2.9)) - cam.location
        cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler(); cam.data.lens = 40
        scene.camera = cam
        scene.render.engine = "CYCLES"; scene.cycles.samples = 36; scene.cycles.use_denoising = True
        scene.render.resolution_x, scene.render.resolution_y = 1100, 520
        scene.view_settings.view_transform = "Standard"
        scene.render.filepath = os.path.join(sortie, nom + ".png")
        bpy.ops.render.render(write_still=True)
    json.dump(comptes, open(os.path.join(sortie, "comptes.json"), "w"), indent=1)
    print(json.dumps(comptes))


if __name__ == "__main__":
    principal(sys.argv[-1])
