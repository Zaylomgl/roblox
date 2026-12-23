"""Massue de Grimmulf : modèle, texture unique et aperçu. Usage : python massue.py DOSSIER_SORTIE
1 unité Blender = 1 stud (hauteur totale ≈ 25 studs, comme la massue actuelle)."""
import math, random, sys
import bpy, bmesh
import mathutils
from mathutils import Vector, noise

SORTIE = sys.argv[-1]
random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

def matiere(nom, a, b, echelle, etire=(1, 1, 1), rugosite=0.8, metal=0.0):
    m = bpy.data.materials.new(nom); m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    bsdf = n["Principled BSDF"]
    coord = n.new("ShaderNodeTexCoord"); carte = n.new("ShaderNodeMapping")
    bruit = n.new("ShaderNodeTexNoise"); rampe = n.new("ShaderNodeValToRGB")
    carte.inputs["Scale"].default_value = etire
    bruit.inputs["Scale"].default_value = echelle
    bruit.inputs["Detail"].default_value = 8
    rampe.color_ramp.elements[0].position, rampe.color_ramp.elements[0].color = 0.35, (*a, 1)
    rampe.color_ramp.elements[1].position, rampe.color_ramp.elements[1].color = 0.68, (*b, 1)
    l.new(coord.outputs["Object"], carte.inputs["Vector"])
    l.new(carte.outputs["Vector"], bruit.inputs["Vector"])
    l.new(bruit.outputs["Fac"], rampe.inputs["Fac"])
    l.new(rampe.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = rugosite
    bsdf.inputs["Metallic"].default_value = metal
    return m

bois = matiere("bois", (0.035, 0.018, 0.008), (0.22, 0.12, 0.055), 1.4, (3, 3, 0.25), 0.85)
fer = matiere("fer", (0.03, 0.033, 0.038), (0.2, 0.21, 0.23), 0.9, rugosite=0.45, metal=0.8)
cuir = matiere("cuir", (0.025, 0.012, 0.006), (0.11, 0.05, 0.025), 2.5, rugosite=0.7)

def objet(nom, bm, mat):
    me = bpy.data.meshes.new(nom); bm.to_mesh(me); bm.free()
    me.materials.append(mat)
    o = bpy.data.objects.new(nom, me); scene.collection.objects.link(o)
    return o

def revolution(nom, profil, cotes, mat, bosses=0.0, graine=0):
    """profil = [(z, rayon)] ; surface de révolution fermée, légèrement irrégulière."""
    bm = bmesh.new()
    anneaux = []
    for z, r in profil:
        anneau = []
        for i in range(cotes):
            a = 2 * math.pi * i / cotes
            p = Vector((math.cos(a) * 1.7, math.sin(a) * 1.7, z * 0.35 + graine))
            k = 1 + bosses * noise.noise(p)
            anneau.append(bm.verts.new((math.cos(a) * r * k, math.sin(a) * r * k, z)))
        anneaux.append(anneau)
    for bas, haut in zip(anneaux, anneaux[1:]):
        for i in range(cotes):
            j = (i + 1) % cotes
            bm.faces.new((bas[i], bas[j], haut[j], haut[i]))
    bm.faces.new(list(reversed(anneaux[0]))); bm.faces.new(anneaux[-1])
    return objet(nom, bm, mat)

def pointe(centre, direction, rayon, longueur, mat):
    d = Vector(direction).normalized()
    for nom, r1, r2, h, decal in (("socle", rayon * 1.5, rayon * 1.25, 0.35, 0.1), ("pointe", rayon, 0.0, longueur, longueur / 2)):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=10, radius1=r1, radius2=r2, depth=h)
        o = objet(nom, bm, mat)
        o.rotation_mode = "QUATERNION"; o.rotation_quaternion = d.to_track_quat("Z", "Y")
        o.location = Vector(centre) + d * decal

# Manche, poignée gainée de cuir, pommeau
revolution("manche", [(z, r) for z, r in ((0.6, .72), (3, .66), (6, .7), (9, .78), (12, .9), (15, 1.15), (16.5, 1.35))], 20, bois, 0.12, 3)
for k in range(11):
    z = 1.7 + k * 0.52
    revolution("lien", [(z, .78), (z + .12, .95), (z + .36, .95), (z + .48, .78)], 18, cuir, 0.05, k)
revolution("pommeau", [(0, .5), (.25, 1.15), (.9, 1.35), (1.45, .95)], 18, fer, 0.06, 1)
# Tête : billot de bois noueux cerclé de fer
tete = [(16.2, 1.4), (16.8, 2.7), (18, 3.25), (19.5, 3.4), (21, 3.5), (22.5, 3.4), (23.8, 2.9), (24.6, 1.7), (25, .6)]
revolution("billot", tete, 28, bois, 0.16, 11)
for z, r in ((17.6, 3.3), (22.9, 3.45)):
    revolution("cerclage", [(z, r), (z + .1, r + .28), (z + .9, r + .28), (z + 1, r)], 32, fer, 0.03, z)
    for i in range(8):
        a = 2 * math.pi * (i + .5) / 8
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=2, radius=.24)
        o = objet("rivet", bm, fer); o.location = ((r + .3) * math.cos(a), (r + .3) * math.sin(a), z + .5)
for rang, (z, n) in enumerate(((19.3, 7), (21.4, 7))):
    for i in range(n):
        a = 2 * math.pi * (i + rang * .5) / n + random.uniform(-.08, .08)
        d = (math.cos(a), math.sin(a), random.uniform(-.12, .18))
        pointe((3.25 * math.cos(a), 3.25 * math.sin(a), z + random.uniform(-.15, .15)), d, .55, random.uniform(1.6, 2.1), fer)
pointe((0, 0, 24.7), (0.1, 0.05, 1), .65, 2.0, fer)

# Un seul maillage, une seule texture (Roblox : un MeshPart = une texture)
bpy.ops.object.select_all(action="SELECT")
bpy.context.view_layer.objects.active = bpy.data.objects["manche"]
bpy.ops.object.join()
massue = bpy.context.view_layer.objects.active; massue.name = "Massue"
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.normals_make_consistent(inside=False)
bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.004)
bpy.ops.object.mode_set(mode="OBJECT")
h = max(v.co.z for v in massue.data.vertices) - min(v.co.z for v in massue.data.vertices)
massue.data.transform(mathutils.Matrix.Scale(25 / h, 4))  # hauteur de la massue actuelle
bpy.context.view_layer.update()
massue.data.calc_loop_triangles()
print("TRIANGLES", len(massue.data.loop_triangles), "DIMENSIONS", [round(v, 2) for v in massue.dimensions])

# Cuisson de la couleur
scene.render.engine = "CYCLES"; scene.cycles.samples = 8
image = bpy.data.images.new("massue_couleur", 1024, 1024)
metals = {}
for m in massue.data.materials:
    bsdf = m.node_tree.nodes["Principled BSDF"]
    metals[m.name] = bsdf.inputs["Metallic"].default_value
    bsdf.inputs["Metallic"].default_value = 0  # sinon la couleur du métal est cuite en noir
    t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = image; m.node_tree.nodes.active = t
bpy.ops.object.bake(type="DIFFUSE", pass_filter={"COLOR"}, margin=8)
image.filepath_raw = SORTIE + "/massue_couleur.png"; image.file_format = "PNG"; image.save()
# Métal et rugosité : une image chacun (SurfaceAppearance : MetalnessMap, RoughnessMap)
rugosites = {m.name: m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value for m in massue.data.materials}

def cuire_valeur(nom, valeurs):
    img = bpy.data.images.new(nom, 1024, 1024); img.colorspace_settings.name = "Non-Color"
    for m in massue.data.materials:
        n = m.node_tree.nodes
        emi = n.new("ShaderNodeEmission"); v = valeurs[m.name]
        emi.inputs["Color"].default_value = (v, v, v, 1)
        sortie = n["Material Output"]
        m.node_tree.links.new(emi.outputs["Emission"], sortie.inputs["Surface"])
        t = n.new("ShaderNodeTexImage"); t.image = img; n.active = t
    bpy.ops.object.bake(type="EMIT", margin=8)
    img.filepath_raw = SORTIE + "/" + nom + ".png"; img.file_format = "PNG"; img.save()
    for m in massue.data.materials:
        m.node_tree.links.new(m.node_tree.nodes["Principled BSDF"].outputs["BSDF"], m.node_tree.nodes["Material Output"].inputs["Surface"])
    return img

img_metal = cuire_valeur("massue_metal", metals)
img_rugosite = cuire_valeur("massue_rugosite", rugosites)
for m in massue.data.materials:
    m.node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value = metals[m.name]

# Export GLB avec la texture cuite (copie du maillage à une seule matière)
copie = massue.copy(); copie.data = massue.data.copy(); scene.collection.objects.link(copie)
cuite = bpy.data.materials.new("massue"); cuite.use_nodes = True
t = cuite.node_tree.nodes.new("ShaderNodeTexImage"); t.image = image
cuite.node_tree.links.new(t.outputs["Color"], cuite.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
for img, entree in ((img_metal, "Metallic"), (img_rugosite, "Roughness")):
    tn = cuite.node_tree.nodes.new("ShaderNodeTexImage"); tn.image = img
    cuite.node_tree.links.new(tn.outputs["Color"], cuite.node_tree.nodes["Principled BSDF"].inputs[entree])
copie.data.materials.clear(); copie.data.materials.append(cuite)
for p in copie.data.polygons: p.material_index = 0
bpy.ops.object.select_all(action="DESELECT"); copie.select_set(True)
bpy.ops.export_scene.gltf(filepath=SORTIE + "/massue.glb", use_selection=True, export_format="GLB")
bpy.data.objects.remove(copie)

# Aperçu
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); scene.collection.objects.link(cam); scene.camera = cam
cam.location = (30, -38, 22); cam.data.lens = 62
cam.rotation_euler = (Vector((0, 0, 13)) - cam.location).to_track_quat("-Z", "Y").to_euler()
for pos, e, c in (((20, -15, 35), 14000, (1, .9, .8)), ((-22, -10, 15), 6000, (.6, .75, 1)), ((-5, 20, 30), 9000, (.7, .8, 1))):
    lampe = bpy.data.lights.new("l", "AREA"); lampe.energy = e; lampe.color = c; lampe.size = 8
    o = bpy.data.objects.new("l", lampe); scene.collection.objects.link(o); o.location = pos
    o.rotation_euler = (Vector((0, 0, 13)) - o.location).to_track_quat("-Z", "Y").to_euler()
monde = bpy.data.worlds.new("m"); scene.world = monde; monde.use_nodes = True
monde.node_tree.nodes["Background"].inputs["Color"].default_value = (0.05, 0.065, 0.09, 1)
scene.cycles.samples = 48; scene.cycles.use_denoising = True
scene.render.resolution_x, scene.render.resolution_y = 700, 900
scene.render.filepath = SORTIE + "/massue_apercu.png"
bpy.ops.render.render(write_still=True)
