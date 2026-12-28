"""Essai du banc commun sur des formes simples (auteur : Claude). Ne construit aucun animal."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import presenter

sortie, brouillon = presenter.arguments()
presenter.vider()
c = presenter.collection()


def ranger(objet, groupe, papier=False):
    for k in list(objet.users_collection):
        k.objects.unlink(objet)
    c.objects.link(objet)
    return presenter.marquer(objet, groupe, papier)


bpy.ops.mesh.primitive_uv_sphere_add(radius=0.5, location=(0, 0, 0.5))
ranger(bpy.context.object, "corps")
bpy.ops.mesh.primitive_cone_add(radius1=0.25, depth=0.6, location=(0, -0.55, 0.6), rotation=(1.5708, 0, 0))
ranger(bpy.context.object, "museau", True)
presenter.tout(sortie, brouillon)
