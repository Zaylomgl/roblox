"""Massue réaliste de Grimmulf : tronc noueux, fers rouillés, cuir ; textures photo CC0.
Usage : python massue_realiste.py DOSSIER_TEXTURES DOSSIER_SORTIE   (1 unité = 1 stud, hauteur 25)"""
import math, random, sys
import bpy, bmesh
from mathutils import Vector, Matrix, noise

TEX, SORTIE = sys.argv[-2], sys.argv[-1]
random.seed(11)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

def image(nom, donnees):
    i = bpy.data.images.load(f"{TEX}/{nom}.jpg")
    if donnees: i.colorspace_settings.name = "Non-Color"
    return i

def matiere(nom, echelle, metal, teinte, relief=1.5):
    m = bpy.data.materials.new(nom); m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    bsdf = n["Principled BSDF"]
    co = n.new("ShaderNodeTexCoord"); mp = n.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = echelle
    l.new(co.outputs["Object"], mp.inputs["Vector"])
    def tex(suffixe, donnees):
        t = n.new("ShaderNodeTexImage"); t.image = image(f"{nom}_{suffixe}", donnees)
        t.projection = "BOX"; t.projection_blend = 0.35
        l.new(mp.outputs["Vector"], t.inputs["Vector"]); return t
    mult = n.new("ShaderNodeMix"); mult.data_type = "RGBA"; mult.blend_type = "MULTIPLY"
    mult.inputs[0].default_value = 1; mult.inputs[7].default_value = (*teinte, 1)
    l.new(tex("couleur", False).outputs["Color"], mult.inputs[6])
    l.new(mult.outputs[2], bsdf.inputs["Base Color"])
    l.new(tex("rugosite", True).outputs["Color"], bsdf.inputs["Roughness"])
    bosse = n.new("ShaderNodeBump"); bosse.inputs["Strength"].default_value = 0.8
    bosse.inputs["Distance"].default_value = relief * 0.2
    gris = tex("couleur", True)
    l.new(gris.outputs["Color"], bosse.inputs["Height"])
    l.new(bosse.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Metallic"].default_value = metal
    return m

ecorce = matiere("ecorce", (0.22, 0.22, 0.11), 0.0, (0.75, 0.66, 0.58), 3)
rouille = matiere("rouille", (0.35, 0.35, 0.35), 0.75, (0.36, 0.33, 0.33), 1)
cuir = matiere("cuir", (0.45, 0.45, 0.45), 0.0, (0.5, 0.4, 0.33), 1)

def objet(nom, bm, mat):
    me = bpy.data.meshes.new(nom); bm.to_mesh(me); bm.free(); me.materials.append(mat)
    o = bpy.data.objects.new(nom, me); scene.collection.objects.link(o); return o

def axe(z):  # le tronc n'est pas droit
    return Vector((0.35 * math.sin(z * 0.23) + 0.12 * math.sin(z * 0.71), 0.3 * math.sin(z * 0.17 + 1), 0))

PROFIL = [(0, .55), (.5, 1.05), (1.3, .85), (3, .68), (8, .75), (12, .95), (14.5, 1.3), (16, 2.0),
          (17.5, 2.65), (19.5, 3.0), (21, 3.3), (22.5, 3.05), (23.8, 2.5), (24.6, 1.6), (25, .5)]
def rayon(z):
    for (a, ra), (b, rb) in zip(PROFIL, PROFIL[1:]):
        if a <= z <= b:
            t = (z - a) / (b - a); return ra + (rb - ra) * t
    return PROFIL[-1][1]

NOEUDS = [(random.uniform(0, 6.28), random.uniform(16.5, 23.5), random.uniform(.5, 1.1)) for _ in range(9)]
NOEUDS += [(random.uniform(0, 6.28), random.uniform(7, 15), random.uniform(.25, .4)) for _ in range(4)]
def peau(a, z):
    r = rayon(z)
    c = Vector((math.cos(a) * r, math.sin(a) * r, z))
    fort = min(1, max(.25, (z - 8) / 8))
    r *= 1 + fort * (.16 * noise.noise(c * .45) + .07 * noise.noise(c * 1.3))
    r += .09 * fort * abs(noise.noise(Vector((a * 5, z * .35, 3))))  # sillons en longueur
    for na, nz, h in NOEUDS:
        d = math.atan2(math.sin(a - na), math.cos(a - na)) * rayon(z)
        r += h * math.exp(-(d * d + (z - nz) ** 2) / .75)
    return axe(z) + Vector((math.cos(a) * r, math.sin(a) * r, z))

def surface(nom, zs, cotes, mat, f):
    bm = bmesh.new()
    an = [[bm.verts.new(f(2 * math.pi * i / cotes, z)) for i in range(cotes)] for z in zs]
    for b, h in zip(an, an[1:]):
        for i in range(cotes):
            j = (i + 1) % cotes; bm.faces.new((b[i], b[j], h[j], h[i]))
    bm.faces.new(an[0][::-1]); bm.faces.new(an[-1])
    return objet(nom, bm, mat)

surface("tronc", [25 * i / 110 for i in range(111)], 48, ecorce, peau)

def collier(z, haut, ep, mat, cotes, penche=0.0):
    def f(dz):
        def p(a, _):
            zz = z + dz + penche * math.cos(a)
            q = peau(a, zz); c = axe(zz) + Vector((0, 0, zz)); d = q - c
            e = ep if 0 < dz < haut else -0.05
            return q + d.normalized() * e * (1 + .25 * noise.noise(q * 2))
        return p
    bm = bmesh.new()
    dzs = [-.04, haut * .12, haut * .5, haut * .88, haut + .04]
    an = [[bm.verts.new(f(d)(2 * math.pi * i / cotes, 0)) for i in range(cotes)] for d in dzs]
    for b, h in zip(an, an[1:]):
        for i in range(cotes):
            j = (i + 1) % cotes; bm.faces.new((b[i], b[j], h[j], h[i]))
    return objet("collier", bm, mat)

# poignée : lanières de cuir croisées
for k in range(14):
    collier(1.6 + k * .37, .34, .1 + random.uniform(0, .05), cuir, 24, (-1) ** k * .09)
for z in (1.35, 6.9):
    collier(z, .3, .2, rouille, 28)

def clou(a, z, rayon_c, longueur, courbe):
    base = peau(a, z); n = (base - axe(z) - Vector((0, 0, z))).normalized()
    n = (n + Vector((0, 0, random.uniform(-.2, .3)))).normalized()
    lat = n.orthogonal().normalized()
    bm = bmesh.new(); an = []
    for k in range(7):
        t = k / 6
        c = base + n * (t * longueur - .3) + lat * courbe * t * t
        r = rayon_c * (1 - t) + .02
        u = lat; v = n.cross(u).normalized()
        an.append([bm.verts.new(c + (u * math.cos(q) + v * math.sin(q)) * r)
                   for q in (i * math.pi / 2 + .4 for i in range(4))])
    for b, h in zip(an, an[1:]):
        for i in range(4):
            j = (i + 1) % 4; bm.faces.new((b[i], b[j], h[j], h[i]))
    bm.faces.new(an[0][::-1]); bm.faces.new(an[-1])
    objet("clou", bm, rouille)

# cerclages de fer et rivets
for z, h in ((17.0, .8), (22.6, .65)):
    collier(z, h, .28, rouille, 48, .12)
    for i in range(11):
        a = 2 * math.pi * i / 11 + random.uniform(-.1, .1)
        zz = z + h / 2 + .12 * math.cos(a); q = peau(a, zz)
        d = (q - axe(zz) - Vector((0, 0, zz))).normalized()
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=.22)
        o = objet("rivet", bm, rouille); o.location = q + d * .3
# pointes forgées, irrégulières
for rang, z in enumerate((18.8, 20.4, 21.8)):
    for i in range(6):
        a = 2 * math.pi * (i + .5 * rang) / 6 + random.uniform(-.22, .22)
        clou(a, z + random.uniform(-.3, .3), random.uniform(.32, .5), random.uniform(1.1, 2.3), random.uniform(-.35, .35))
for a in (0.5, 2.6, 4.7):
    clou(a, 24.2, .42, 1.7, .2)

bpy.ops.object.select_all(action="SELECT")
bpy.context.view_layer.objects.active = bpy.data.objects["tronc"]
bpy.ops.object.join()
massue = bpy.context.view_layer.objects.active; massue.name = "Massue"
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.normals_make_consistent(inside=False)
bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.003)
bpy.ops.object.mode_set(mode="OBJECT")
massue.data.calc_loop_triangles()
print("TRIANGLES", len(massue.data.loop_triangles), "DIMENSIONS", [round(v, 2) for v in massue.dimensions])

# Rendu d'aperçu (avec les matières d'origine)
scene.render.engine = "CYCLES"
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); scene.collection.objects.link(cam); scene.camera = cam
def viser(o, p): o.rotation_euler = (Vector(p) - o.location).to_track_quat("-Z", "Y").to_euler()
for pos, e, c in (((20, -18, 32), 15000, (1, .82, .62)), ((-24, -8, 14), 5000, (.55, .72, 1)), ((-6, 20, 28), 11000, (.7, .82, 1))):
    la = bpy.data.lights.new("l", "AREA"); la.energy = e; la.color = c; la.size = 6
    o = bpy.data.objects.new("l", la); scene.collection.objects.link(o); o.location = pos; viser(o, (0, 0, 14))
w = bpy.data.worlds.new("m"); scene.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.045, 0.055, 0.075, 1)
scene.cycles.samples = 48; scene.cycles.use_denoising = True
for nom, pos, cible, focale, res in (("massue_realiste_apercu", (28, -40, 22), (0, 0, 12.6), 62, (700, 1000)),
                                     ("massue_realiste_detail", (13, -18, 24), (0, 0, 20), 60, (900, 800))):
    cam.location = pos; cam.data.lens = focale; viser(cam, cible)
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.filepath = f"{SORTIE}/{nom}.png"; bpy.ops.render.render(write_still=True)

# Cuisson des textures PBR (un MeshPart Roblox = un jeu de textures)
scene.cycles.samples = 4
def cuire(nom, type_, donnees):
    img = bpy.data.images.new(nom, 1024, 1024)
    if donnees: img.colorspace_settings.name = "Non-Color"
    for m in massue.data.materials:
        t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = img; m.node_tree.nodes.active = t
    kw = {"pass_filter": {"COLOR"}} if type_ == "DIFFUSE" else {}
    bpy.ops.object.bake(type=type_, margin=8, **kw)
    img.filepath_raw = f"{SORTIE}/{nom}.png"; img.file_format = "PNG"; img.save(); return img
metals = {m.name: m.node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value for m in massue.data.materials}
for m in massue.data.materials: m.node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value = 0
couleur = cuire("massue_realiste_couleur", "DIFFUSE", False)
rug = cuire("massue_realiste_rugosite", "ROUGHNESS", True)
nor = cuire("massue_realiste_normale", "NORMAL", True)
for m in massue.data.materials:
    n = m.node_tree.nodes; emi = n.new("ShaderNodeEmission"); v = metals[m.name]
    emi.inputs["Color"].default_value = (v, v, v, 1)
    m.node_tree.links.new(emi.outputs["Emission"], n["Material Output"].inputs["Surface"])
met = cuire("massue_realiste_metal", "EMIT", True)

fin = bpy.data.materials.new("massue"); fin.use_nodes = True
n, l = fin.node_tree.nodes, fin.node_tree.links; b = n["Principled BSDF"]
for img, entree in ((couleur, "Base Color"), (rug, "Roughness"), (met, "Metallic"), (nor, "Normal")):
    t = n.new("ShaderNodeTexImage"); t.image = img
    if entree == "Normal":
        nm = n.new("ShaderNodeNormalMap"); l.new(t.outputs["Color"], nm.inputs["Color"]); l.new(nm.outputs["Normal"], b.inputs["Normal"])
    else:
        l.new(t.outputs["Color"], b.inputs[entree])
massue.data.materials.clear(); massue.data.materials.append(fin)
for p in massue.data.polygons: p.material_index = 0
bpy.ops.object.select_all(action="DESELECT"); massue.select_set(True)
bpy.ops.export_scene.gltf(filepath=SORTIE + "/massue_realiste.glb", use_selection=True, export_format="GLB")
