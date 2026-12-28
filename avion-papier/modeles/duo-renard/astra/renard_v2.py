"""D94 — Renard fusionné. Les volumes, la pose et les yeux viennent de D93.

La géométrie des feuilles épouse les mêmes sections que les volumes
porteurs. Les repères des patrons sont ceux de renard_astra.py.
"""

import os
import sys
from math import cos, pi, sin

import bpy  # En Python, bpy enregistre bmesh avant l'import du modèle D93.
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import renard_astra as base

presenter = base.presenter
PALETTE_FLANC = ("roux", "mandarine", "feu", "roux", "brique")


def manteau():
    """Feuilles courtes en quinconce, orientées vers la croupe."""
    for rang, (depart, longueur, angles, largeur) in enumerate((
        (.61, .315, (-2.08, -1.30, -.52, .26, 1.04, 1.82), .63),
        (.38, .419, (-1.88, -1.11, -.36, .40, 1.17, 1.95), .66),
        (.20, .411, (-2.13, -1.39, -.63, .13, .96, 1.70), .66),
        (.09, .361, (-1.83, -1.06, -.33, .46, 1.21, 1.98), .65),
    )):
        for i, angle in enumerate(angles):
            cote = 1 if angle > 0 else -1
            amplitude = .15 + .46 * abs(sin(angle))
            avance = longueur * (.91 + .045 * ((2 * i + rang) % 4))

            def surface(u, v):
                t = depart + avance*u + .065*abs(sin(angle))*sin(pi*u)
                w = .02 + largeur*(.69 + .38*sin(pi*u))*(1-u**2.25)**1.11
                a = angle + cote*(amplitude*u - .24*sin(pi*u)) + v*w
                relief = -16*(1-u)**7 + 7*sin(pi*u) + 13*u*u
                relief += rang*2.7 + (7*(1-v*v) + cote*5*v)*w
                return base.tronc(t, a, relief)

            teinte = PALETTE_FLANC[(2*rang+i) % len(PALETTE_FLANC)]
            base.feuille("Feuille de flanc", "corps", teinte, surface, 11, 5)

    for cote in (-1, 1):
        for i, depart in enumerate((.52, .30, .14)):
            def ventre(u, v):
                w = .01 + .61*(1-u**2.1)
                a = cote*(2.68 + .15*sin(pi*u) + v*w)
                t = depart + .38*u
                h = -10*(1-u)**4 + 8*sin(pi*u) + 7*u
                return base.tronc(t, a, h)

            base.feuille("Feuille du ventre", "corps", ("lin", "ble", "lin")[i], ventre, 9, 4)


def portrait():
    """Adoucir les bords libres en gardant les attaches et les yeux."""
    base.visage()
    base.finitions()
    origine = base.tete((0, 0, 0))
    vers_crane = base.TETE.transposed()
    vers_modele = base.AXE.transposed()
    for piece in base.animaux.objects:
        nom = piece.name.split(".", 1)[0]
        if nom not in {"Joue", "Favori", "Tempe basse", "Tempe haute", "Nuque"}:
            continue
        for sommet in piece.data.vertices:
            p = vers_crane @ ((vers_modele @ sommet.co) / base.ECHELLE - origine)
            cote = 1 if p.x > 0 else -1
            exterieur = min(1., max(0., (abs(p.x)-80)/126))**2.1
            if nom == "Joue":
                p.x -= cote * 11 * exterieur
                p.y += 16 * exterieur
                p.z += (p.z+66) * .72 * exterieur
            elif nom == "Nuque":
                # Rentrer les pointes des rangées latérales vers le col.
                p.x *= .87
                p.y *= .96
                p.z += 12 * exterieur
            else:
                p.x -= cote * 24 * exterieur
                p.y -= 12 * exterieur
                p.z += (p.z+20) * .23 * exterieur
            sommet.co = base.AXE @ (origine + base.TETE @ p) * base.ECHELLE
        piece.data.update()


def panache(t, a, h=0):
    p = base.panache(t, a, h)
    # Affiner transversalement et écarter la volute des oreilles de face.
    p -= base.FACE * (p - Vector((0, 238, 0))).dot(base.FACE) * .085
    p.x += 44 * sin(pi*t*.5)**1.4
    return p


def coeur_queue():
    """Un fuseau fermé jusqu'au bout crème, sous les bandes."""
    n, k = 50, 28
    debut_creme = .606

    def section(t, a):
        # La frontière du crème varie autour de la section et se glisse
        # entre les pointes des feuilles, sans anneau de couleur droit.
        fenetre = max(0., 1-abs(t-debut_creme)/.21)
        t += fenetre * (.038*sin(3*a+.44) + .019*sin(5*a))
        relief = -2.5 + 12 * max(0., sin(pi*(t-.55)/.45))
        relief *= min(1., (1-t)*16)
        return panache(t, a, relief)

    def matiere(index):
        return int(index != n*k and index >= round(n*debut_creme)*k)

    base.volume("Cœur continu de queue", "queue", "roux", section, n, k,
                (["lin"], matiere))


def queue():
    coeur_queue()
    # Début, fin, angle aux trois sections, largeur, relief, couleur.
    # Les fins et les hauteurs sont décalées entre le dessous et le dos.
    patrons = [
        (.008, .238, -1.17, -.30, .15, .41, 28, "feu"),
        (.014, .356, -.52, .49, 1.35, .59, 24, "roux"),
        (.029, .344, .34, 1.12, 1.64, .69, 14, "brique"),
        (.085, .419, -.94, -.70, -1.49, .51, 22, "mandarine"),
        (.107, .527, -.81, -.12, -.94, .43, 28, "feu"),
        (.145, .558, -.97, -.53, -1.12, .48, 17, "mandarine"),
        (.173, .613, -.35, .23, -.41, .47, 21, "roux"),
        (.215, .625, .17, .82, .27, .61, 17, "mandarine"),
        (.242, .515, .21, .64, 1.20, .43, 28, "feu"),
        (.311, .622, 1.07, 1.60, 1.21, .53, 12, "roux"),
        (.450, .809, -1.12, -1.26, -1.54, .58, 13, "lin"),
        (.458, .870, -.53, -.43, -1.03, .59, 16, "creme"),
        (.466, .994, .20, -.03, -.35, .53, 14, "ivoire"),
        (.494, .930, .89, .91, .70, .62, 16, "creme"),
        (.515, .902, 1.24, 1.55, 1.47, .53, 12, "lin"),
    ]
    for cote in (1, -1):
        for i, (depart, fin, a0, a1, a2, largeur, relief, teinte) in enumerate(patrons):
            creme = i >= 10
            decalage = 0 if cote == 1 else .018*sin(1.7*i)

            def ruban(u, v):
                t = depart + (fin-depart)*u + decalage*sin(pi*u)
                angle = base.courbe(((a0,), (a1,), (a2,)), u)[0]
                w = .01 + largeur*(1-u**2.15)**1.06
                a = angle+v*w
                if cote < 0:
                    a = pi-a+.13*sin(pi*t)
                h = -21*(1-u)**5 + relief*(1-(1-u)**2)
                h += w*(10*(1-v*v)+12*v)
                if creme:
                    # Les feuilles se résorbent sur le fuseau à la pointe.
                    h = h*(1-.56*u**3) + 6*sin(pi*u)
                else:
                    h += 9*u**3
                return panache(t, a, h)

            base.feuille("Ruban de queue", "queue", teinte, ruban, 18, 5, 2.65)


def construire():
    presenter.vider()
    base.MAT.clear()
    base.animaux = presenter.collection()
    bpy.context.scene.cycles.seed = 93
    base.ambre()
    base.anatomie()
    base.poitrail()
    manteau()
    base.pantalons()
    portrait()
    queue()


if __name__ == "__main__":
    sortie, brouillon = presenter.arguments()
    construire()
    base.controle()
    presenter.tout(sortie, brouillon)
