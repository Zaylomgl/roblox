"""D102 — Sunbloom Kirin. Ajouter « jeu » pour choisir la géométrie légère."""
import math
import os
import sys
from math import cos, pi, sin

import bpy
import bmesh
from mathutils import Matrix, Vector as V
from mathutils.bvhtree import BVHTree

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import renard_astra as base

presenter = base.presenter
PALETTE = {
    "ivoire":"FAE6BC", "perle":"FFF1D6", "champagne":"D4AE77", "lin":"ECD0A0",
    "rose":"D48775", "blush":"EDA793", "ombre":"442320", "bouche":"63322C",
    "langue":"DD8072", "bronze":"9D5A1F", "ambre":"CC731B", "or":"EA9A22",
    "soleil":"F5B830", "miel":"FFD16A", "tranche":"FFE8A2", "olive":"929746",
    "sauge":"638653", "feuille":"42754A", "pin":"28563F", "pupille":"10221B",
    "cerne":"204032", "iris":"348858", "jade":"79CA83", "éclat":"FFFDF0",
}
# (sections longitudinales, travers). Les variantes partagent les patrons.
FEUILLES = {
    "Crinière": ((12,4),(8,2)), "Jabot": ((11,4),(5,2)),
    "Écaille de selle": ((11,4),(4,2)), "Feuille de queue": ((22,4),(14,2)),
    "Oreille": ((13,5),(6,2)), "Pavillon": ((11,4),(5,2)),
    "Pétale": ((5,2),(3,1)), "Feuille de bois": ((8,3),(3,1)),
    "Volute de jambe": ((10,4),(4,1)), "Découpe du visage": ((9,3),(4,2)),
}
VOLUMES = {
    "tronc": ((21,22),(11,12)), "cou": ((17,18),(8,11)), "tête": ((24,24),(12,14)),
    "jambe": ((21,16),(10,8)), "sabot": ((10,16),(4,8)), "bois": ((22,10),(12,7)),
    "andouiller": ((12,9),(7,6)), "trait": ((12,7),(8,5)), "fleur": ((4,8),(3,6)),
    "œil": ((6,40),(6,24)),
}
TETE = Matrix.Rotation(math.radians(61),3,'Z') @ Matrix.Rotation(math.radians(12),3,'Y')
ORIGINE = V((0,-235,866))
Z = V((0,0,1))
X = V((1,0,0))


def tete(x,d,z):
    return ORIGINE + TETE @ V((x,-d,z))


def courbe(points,t):
    return V(base.courbe(points,t))


def profil_z(profils,z):
    i=next((i for i in range(len(profils)-1) if z<=profils[i+1][0]),len(profils)-2)
    a,b=profils[i][0],profils[i+1][0]
    return base.courbe(profils,(i+max(0.,min(1.,(z-a)/(b-a))))/(len(profils)-1))


class Kirin:
    def __init__(self,jeu):
        self.jeu=jeu
        self.materiaux={}

    def matiere(self,nom):
        if nom in self.materiaux:
            return self.materiaux[nom]
        mat=self.materiaux[nom]=bpy.data.materials.new(nom)
        rgb=base.couleur(PALETTE[nom])
        mat.diffuse_color=rgb
        if mat.node_tree is None:
            mat.use_nodes=True
        nodes=mat.node_tree.nodes
        b=nodes.get("Principled BSDF")
        b.inputs["Base Color"].default_value=rgb
        oeil=nom in {"iris","jade","pupille","cerne"}
        b.inputs["Roughness"].default_value=.24 if oeil else .76
        b.inputs["Specular IOR Level"].default_value=.30 if oeil else .20
        if not self.jeu and not oeil and nom!="éclat":
            bruit=nodes.new("ShaderNodeTexNoise")
            bruit.inputs["Scale"].default_value=40
            bruit.inputs["Detail"].default_value=3
            uv=nodes.new("ShaderNodeTexCoord")
            relief=nodes.new("ShaderNodeBump")
            relief.inputs["Distance"].default_value=.017
            relief.inputs["Strength"].default_value=.39
            mix=nodes.new("ShaderNodeMixRGB")
            mix.inputs[1].default_value=(*(c*.83 for c in rgb[:3]),1)
            mix.inputs[2].default_value=(*(c*1.17 for c in rgb[:3]),1)
            lien=mat.node_tree.links.new
            lien(uv.outputs["Object"],bruit.inputs["Vector"])
            lien(bruit.outputs["Fac"],relief.inputs["Height"])
            lien(bruit.outputs["Fac"],mix.inputs[0])
            lien(relief.outputs["Normal"],b.inputs["Normal"])
            lien(mix.outputs[0],b.inputs["Base Color"])
        return mat

    def feuille(self,famille,groupe,couleur,surface,secondaire=False,bord="tranche",ep=2.8):
        if self.jeu and secondaire:
            return
        n,k=FEUILLES[famille][self.jeu]
        objet=base.feuille(famille,groupe,couleur,surface,n,k,ep,bord)
        objet["famille"]=famille

    def volume(self,nom,groupe,famille,couleur,surface,zones=None):
        n,k=VOLUMES[famille][self.jeu]
        base.volume(nom,groupe,couleur,surface,n,k,zones)

    def fuseau(self,nom,groupe,famille,couleur,profils,repere):
        def surface(t,a):
            z,d,rx,ry=base.courbe(profils,t)
            return repere(rx*cos(a),d+ry*sin(a),z)
        self.volume(nom,groupe,famille,couleur,surface)

    def ruban(self,famille,groupe,couleur,trajet,largeur,face,secondaire=False,
              ep=2.8,bord="tranche",racine=.27,fin=.018,pli=.16,courbure=0.):
        """Ruban incurvé à largeur variable, repère calculé sur sa trajectoire."""
        def surface(t,v):
            p=courbe(trajet,t)
            tangent=(courbe(trajet,t+.002)-courbe(trajet,t-.002)).normalized()
            travers=tangent.cross(face).normalized()
            normale=travers.cross(tangent).normalized()
            forme=(racine+(1-racine)*sin(pi*t)**.75)*(1-t**2.5)**.70
            w=largeur*(fin+forme)
            return p+travers*(w*v)+normale*w*(pli*(1-abs(v)**.74)+courbure*v)
        self.feuille(famille,groupe,couleur,surface,secondaire,bord,ep)

    def lame(self, famille, groupe, couleur, trajet, largeur, face, secondaire=False, ep=2.8):
        """Ruban fermé à six points de section, relèvement vers la rive libre."""
        if self.jeu and secondaire:
            return
        n=FEUILLES[famille][self.jeu][0]
        k=6 if self.jeu else 8
        abscisses=[i/n for i in range(n+1)]
        if self.jeu and famille=="Feuille de queue":
            # Réserver des sections à la fin de la boucle, là où le rayon
            # est le plus court. Les grandes lignes du départ sont plus simples.
            abscisses=[1-(1-t)**1.39 for t in abscisses]
        centres=[courbe(trajet,t) for t in abscisses]
        directions=[(centres[min(n,i+1)]-centres[max(0,i-1)]).normalized() for i in range(n+1)]
        axes=[d.cross(face).normalized() for d in directions]
        normales=[a.cross(d).normalized() for a,d in zip(axes,directions)]
        largeurs=[]
        for i,t in enumerate(abscisses):
            w=largeur*(.008+(.26+.74*sin(pi*t)**.65)*(1-t**1.95)**1.13)
            if 0<i<n:
                a,b,c=centres[i-1:i+2]
                aire=(a-b).cross(c-b).length
                if aire>1e-5:
                    r=(a-b).length*(b-c).length*(a-c).length/(2*aire)
                    w=min(w,.48*r)
            largeurs.append(w)
        # Diagonale constante sur les deux faces. Les arêtes du contour sont
        # les deux intervalles les plus proches du plan de la fibre neutre.
        angle_rive=math.acos(.88)
        angles=[0,angle_rive,pi-angle_rive,pi,pi+angle_rive,2*pi-angle_rive]
        if k==8:
            angles=sorted(angles+[pi/2,3*pi/2])
        faces=[]
        indices=[]
        for i in range(n):
            for j in range(k):
                a,b=i*k+j,i*k+(j+1)%k
                faces.extend(((a,b,a+k),(b,b+k,a+k)))
                indices.extend((int(j in (0,k-1,k//2-1,k//2)),)*2)
        faces.extend((tuple(reversed(range(k))),tuple(range(n*k,(n+1)*k))))
        indices.extend((1,1))
        def maillage(facteurs):
            points=[]
            for i,(p,travers,normale,w) in enumerate(zip(centres,axes,normales,largeurs)):
                w*=facteurs[i]
                for a in angles:
                    u=cos(a)
                    points.append(p+travers*(w*u)+normale*(w*.16*(1-u*u)+ep*sin(a)))
            arbre=BVHTree.FromPolygons(points,faces)
            replis=[(i,j) for i,j in arbre.overlap(arbre)
                    if i<j and not set(faces[i]).intersection(faces[j])]
            return points,replis

        facteurs=[1.]*(n+1)
        if self.jeu and famille=="Feuille de queue":
            for _ in range(5):
                _,replis=maillage(facteurs)
                if not replis:
                    break
                sections={v//k for ij in replis for i in ij for v in faces[i]}
                for i in sections:
                    facteurs[i]*=.74
        for reduction in (1.,.80,.64,.46,.33,.23):
            points,replis=maillage([f*reduction for f in facteurs])
            if not replis:
                break
        objet=base.objet(famille,groupe,points,faces,couleur,zones=(["tranche"],indices.__getitem__))
        presenter.marquer(objet,groupe,True)
        objet["famille"]=famille
        objet["largeur_relative"]=min(facteurs)*reduction

    def tube(self,nom,groupe,famille,couleur,profils,axe=X,liseres=False):
        points=[p[:3] for p in profils]
        def surface(t,a):
            x,y,z,r,s=base.courbe(profils,t)
            direction=(courbe(points,t+.004)-courbe(points,t-.004)).normalized()
            u=(axe-direction*axe.dot(direction)).normalized()
            v=u.cross(direction).normalized()
            return V((x,y,z))+r*cos(a)*u+s*sin(a)*v
        zones=None
        if liseres:
            n,k=VOLUMES[famille][self.jeu]
            zones=(["miel","bronze"],lambda i: (1 if i%k in {1,k//2+1} else
                   2 if i%k in {k//2,k//2-1} else 0) if i<n*k else 0)
        self.volume(nom,groupe,famille,couleur,surface,zones)

    def ovale(self,nom,groupe,famille,couleur,centre,u,v,profondeur):
        normale=u.cross(v).normalized()*profondeur
        def surface(t,a):
            b=(t-.5)*3.105
            return centre+cos(b)*(u*cos(a)+v*sin(a))+normale*sin(b)
        self.volume(nom,groupe,famille,couleur,surface)


DOS=[
    (-295,535,14,29),(-250,526,93,102),(-165,517,110,125),(-52,518,99,103),
    (61,519,86,88),(147,526,94,103),(226,515,105,117),(293,507,78,91),(333,528,13,30),
]
COU=[
    (452,-177,80,83),(524,-201,111,121),(595,-219,100,103),(663,-241,76,80),
    (733,-247,57,57),(797,-250,46,49),(846,-240,37,39),
]
CRANE=[
    (-119,108,16,20),(-101,109,43,42),(-81,105,58,60),(-56,73,63,83),
    (-25,33,72,93),(7,8,89,87),(38,-3,86,80),(68,-9,65,65),
    (89,-12,35,38),(96,-8,8,10),
]


def tronc(t,a,h=0):
    y,z,rx,rz=base.courbe(DOS,t)
    return V(((rx+h)*sin(a),y,z+(rz+h)*cos(a)))


def encolure(z,a,h=0):
    _,y,rx,ry=profil_z(COU,z)
    return V(((rx+h)*sin(a),y-(ry+h)*cos(a),z))


def anatomie(k):
    k.volume("Tronc","corps","tronc","ivoire",tronc)
    k.fuseau("Encolure","corps","cou","ivoire",COU,lambda x,y,z: V((x,y,z)))
    for cote,y_sol in [(1,321),(-1,113)]:
        x=cote*88
        membres=[
            (cote*57,207,583,52,60),(x,195,487,76,77),
            (x,183+(y_sol-220)*.40,353,47,51),(x,y_sol+31,245,31,34),
            (x,y_sol+18,166,25,25),(x,y_sol+15,76,24,23),(x,y_sol+4,35,22,22),
        ]
        k.tube("Postérieur","pattes","jambe","ivoire",membres)
        sabot(k,x,y_sol)
        jambe_feuilles(k,membres,cote)
    anterieure=[
        (64,-166,578,49,63),(83,-163,449,58,67),(85,-181,320,32,36),
        (84,-210,206,26,29),(84,-244,92,23,24),(84,-257,39,23,22),
    ]
    k.tube("Antérieur porteur","pattes","jambe","ivoire",anterieure)
    sabot(k,84,-260)
    jambe_feuilles(k,anterieure,1)
    libre=[
        (-64,-176,566,53,65),(-79,-200,449,48,48),(-90,-269,389,34,32),
        (-92,-368,386,27,24),(-93,-399,360,23,23),(-93,-399,297,22,21),(-93,-384,264,21,22),
    ]
    k.tube("Antérieur levé","pattes","jambe","ivoire",libre)
    sabot(k,-93,-391,leve=True)
    jambe_feuilles(k,libre,-1)


def sabot(k,x,y,leve=False):
    sections=[(0,0,30,32),(9,0,32,33),(28,4,27,28),(57,12,19,20)]
    def surface(t,a):
        z,d,w,l=base.courbe(sections,t)
        dx,dy=w*sin(a),d-l*cos(a)
        dy+=7*max(0.,cos(a))**13*(1-t)
        if leve:
            return V((x+dx,y+.55*(z-12)+.8*dy,241+.8*z-.4*dy))
        return V((x+dx,y+dy,z))
    n,m=VOLUMES["sabot"][k.jeu]
    zones=(["miel","bronze"],lambda i: (2 if i%m==0 else 1 if i%m in (1,m-1) else 0)
           if i<n*m else 0)
    k.volume("Sabot d'or","pattes","sabot","or",surface,zones)


def jambe_feuilles(k,profils,cote):
    for i,t0 in enumerate((.31,.56,.71)):
        chemin=[]
        for j in range(5):
            u=j/4
            x,y,z,r,l=base.courbe(profils,t0+u*(.275 if i<2 else .26))
            a=-.95+1.6*u+.32*i
            chemin.append((x+cote*(r+4)*cos(a),y+(l+4)*sin(a),z+5*sin(pi*u)))
        k.ruban("Volute de jambe","pattes",("champagne","perle","miel")[i],
                chemin,(17,21,13)[i],V((cote,-.25,0)),secondaire=i==1,ep=2)


def visage(k):
    k.fuseau("Crâne sculpté", "tête", "tête", "ivoire", CRANE, tete)
    for cote in (-1, 1):
        oreille(k, cote)
        regard(k, cote)
        p = [(cote*21, 148, -95), (cote*48, 134, -66),
             (cote*66, 104, -48), (cote*87, 52, -38), (cote*94, 29, -26)]
        k.ruban("Découpe du visage", "museau", "perle", [tete(*q) for q in p],
                12, TETE @ V((cote*.48, -1, 0)), bord="lin")
        for i in range(2):
            p = [(cote*(58+i*4), 117-i*10, -45+i*9),
                 (cote*(66+i*6), 111-i*9, -42+i*7),
                 (cote*(78+i*5), 92-i*9, -37+i*10)]
            k.ruban("Découpe du visage", "museau", "soleil", [tete(*q) for q in p],
                    5, TETE @ V((cote*.65, -1, 0)), ep=1.6, secondaire=i==1)
        k.ovale("Narine", "museau", "fleur", "bouche", tete(cote*28, 158, -75),
                TETE@V((9, 4*cote, 3*cote)), TETE@V((-2*cote, 0, 5)), 5.2)

    # La découpe de la bouche épouse la saillie du chanfrein et ouvre au milieu.
    def levres(t, v):
        x = -42+84*t
        z = -97 + 17*(abs(x)/42)**1.75 + v*(1+12*sin(pi*t)**.86)
        d = 161 - .0080*x*x - .060*max(0., -93-z)**2
        return tete(x, d, z)
    k.feuille("Découpe du visage", "museau", "bouche", levres, bord="ombre", ep=4)
    def langue(t, v):
        x = -14+28*t
        return tete(x, 158-.005*x*x, -102+5*v*(.1+sin(pi*t)))
    k.feuille("Découpe du visage", "museau", "langue", langue, bord="bouche", ep=3)
    # Pendentif végétal au front. Ses racines restent sous le cabochon.
    for i, (x, z) in enumerate(((0, 104), (-41, 79), (42, 76), (-31, 37), (30, 34), (2, 14))):
        trajet = [tete(0, 84, 55), tete(.55*x, 95, 55+.52*(z-55)),
                  tete(x, 84 if z < 79 else 64, z)]
        k.ruban("Découpe du visage", "tête", "miel" if i%2 else "soleil",
                trajet, 13 if i==0 else 10, TETE@V((0,-1,0)), ep=2)
    k.ovale("Cœur du diadème", "tête", "fleur", "or", tete(0, 91, 56),
            TETE@V((13,0,0)), TETE@V((0,0,18)), 9)


def regard(k, cote):
    n, m = VOLUMES["œil"][k.jeu]
    rayons = (.014, .39, .595, .76, .815, .94, 1.)
    def plan(x, z):
        return 89-.57*(x-49)-.073*(z-15)
    def facade(a):
        return 32*cos(a), (37+.09*32*cos(a))*sin(a)+9*cos(a)
    def oeil(t, a):
        i = round(t*n)
        r = rayons[i]
        xx, zz = facade(a)
        # Iris concentré vers le centre du visage, sclère fine à l'extérieur.
        x = 56 + xx*r - 3.0*(1-r)
        z = 18 + zz*r + 3*(1-r)
        saillie = 12*(1-r*r)
        return tete(cote*x, plan(x, z)+saillie, z)

    # Face bombée, anneaux colorés jusqu'au cerne, puis fermeture par l'arrière.
    points = [oeil(i/n, 2*pi*j/m) for i in range(n+1) for j in range(m)]
    points += [tete(cote*(56+24*cos(2*pi*j/m)), 57,
                    18+25*sin(2*pi*j/m)+4*cos(2*pi*j/m)) for j in range(m)]
    faces = [tuple(reversed(range(m)))]
    for i in range(n+1):
        for j in range(m):
            a, b = i*m+j, i*m+(j+1)%m
            faces.append((a, b, b+m, a+m))
    faces.append(tuple(range((n+1)*m,(n+2)*m)))
    def teinte(i):
        if i == 0 or i > (n+1)*m:
            return 0
        rang, j = divmod(i-1, m)
        if rang == 0:
            return 0
        if rang == 1:
            return 0
        if rang == 2:
            return 2 if sin(2*pi*(j+.5)/m)<-.15 else 1
        return (3, 1, 3, 3)[rang-3]
    base.objet("Cornée à anneaux", "regard", points, faces, "pupille",
               zones=(["iris", "jade", "cerne", "perle"], teinte))
    for haut in (-1, 1):
        pts = []
        for j in range(9):
            t=j/8
            angle=haut*(.10+(pi-.20)*t)
            xx,zz=facade(angle)
            x,z=56+xx,18+zz
            p=tete(cote*x,plan(x,z)+1.4,z)
            r=(5 if haut>0 else 2.45)*(.24+.76*sin(pi*t)**.66)
            pts.append((*p,r,r*.79))
        k.tube("Paupière","regard","trait","ombre",pts,TETE@V((0,-1,0)))
    p = [(cote*22, 104, 51), (cote*38, 101, 65), (cote*62, 89, 68),
         (cote*79, 74, 56), (cote*87, 67, 51)]
    k.ruban("Découpe du visage","tête","bronze",[tete(*p0) for p0 in p], 6,
            TETE@V((cote*.4,-1,0)), bord="champagne", ep=2)
    for i, (x,z,r) in enumerate(((45,35,6.1),(63,21,3.0))):
        if k.jeu and i:
            continue
        d = plan(x,z)+11-5*((x-53)/30)**2-5*((z-18)/35)**2
        k.ovale("Éclat", "regard", "fleur", "éclat", tete(cote*x,d,z),
                TETE@V((r,-cote*r*.3,0)), TETE@V((0,0,r)), 3.5)


def oreille(k, cote):
    def nappe(t,v,interieur=False):
        a,b = (.13,.89) if interieur else (0.,1.)
        s = a+(b-a)*t
        x,d,z = base.courbe([(50,-19,35),(86,-12,56),(137,-5,115),(168,7,167)],s)
        w = (1.4+30*sin(pi*s)**.90)*(0.72 if interieur else 1.)
        d += (-8+18*v*v)*sin(pi*s) + (4 if interieur else 0)
        return tete(cote*(x-.54*w*v), d+v*5, z+.84*w*v)
    k.feuille("Oreille","oreilles","ivoire",nappe,bord="perle", ep=6)
    k.feuille("Pavillon","oreilles","rose",lambda t,v: nappe(t,v,True),bord="blush",ep=8)
    for i in range(2):
        pts = [(cote*73,-11,48),(cote*(104+9*i), -14, 81+i*16),
               (cote*(125+11*i),-7,95+i*19)]
        k.ruban("Pavillon","oreilles","perle",[tete(*p) for p in pts], 9-i*2,
                TETE@V((0,-1,0)), secondaire=i>0, bord="lin", ep=3)


def marguerite(k, centre, face, taille, numero, or_=False):
    face = face.normalized()
    u = face.cross(Z).normalized()
    if u.length < .1:
        u = X
    v = u.cross(face).normalized()
    nb = (7 if or_ else 5) if k.jeu else (9 if or_ else 7)
    for i in range(nb):
        a = 2*pi*i/nb + numero*.43
        d = cos(a)*u+sin(a)*v
        p = [centre + taille*(d*x+face*y) for x,y in
             ((.055,0),(.49,.09),(.84,.24),(1,.40))]
        k.ruban("Pétale", "fleurs", "soleil" if or_ else ("perle","ivoire")[i%2],
                p, taille*(.27 if or_ else .25), face,
                bord="miel" if or_ else "perle", fin=.075, pli=.15, ep=2.2)
    k.ovale("Disque floral","fleurs","fleur","or" if or_ else "soleil",
            centre+face*taille*.095, u*taille*.35, v*taille*.35, taille*.22)
    if not k.jeu:
        for i in range(3):
            a=2*pi*i/3
            p=centre+taille*(face*.27 + .205*(sin(a)*u+cos(a)*v))
            k.ovale("Étamine","fleurs","fleur","miel",p,u*taille*.068,v*taille*.068,taille*.10)


def ramure(k):
    base_bois = [(37,-16,56,24,21),(73,-26,112,23,17),(131,-35,148,19,13),
                 (204,-35,168,15,12),(274,-26,204,11,8),(319,-18,263,7,6),
                 (310,-15,307,3.8,3.1),(290,-12,315,1.8,1.7)]
    rameaux = [
        [(98,-32,130,16,13),(131,-27,188,12,10),(143,-26,253,8,7),
         (167,-21,296,5,4),(199,-18,301,2,2),(206,-14,280,1.6,1.4)],
        [(162,-32,154,14,12),(194,-43,215,10,8),(213,-36,276,6.5,5),
         (200,-29,327,3.7,3.5),(176,-23,351,1.7,1.4)],
        [(226,-34,175,12.5,11),(259,-36,167,10,8),(282,-19,177,6,6),
         (296,-2,197,2,2),(288,2,212,1.5,1.4)],
        [(252,-33,189,12,9),(273,-39,230,8,7),(272,-42,278,5,5),
         (258,-34,302,2.1,2.1)],
    ]
    for cote in (-1,1):
        def point(x,d,z):
            return tete(cote*(x+.10*max(0.,x-40)),d+ (13 if cote<0 else -4)*x/320,
                        z+ (17 if cote<0 else 0)*x/320)
        def convertir(profil):
            return [(*point(x,d,z),r*1.12,s*1.09) for x,d,z,r,s in profil]
        axe = TETE@V((0,-1,0))
        k.tube("Bois principal","bois","bois","or",convertir(base_bois),axe,liseres=True)
        for i,p in enumerate(rameaux):
            k.tube("Andouiller","bois","andouiller","or",convertir(p),axe,liseres=True)
        fleurs = [(rameaux[0][3], 23), (rameaux[1][2], 25), (base_bois[5],26),
                  (rameaux[2][3],20), (rameaux[3][-2],17)]
        for i, ((x,d,z,_,_),taille) in enumerate(fleurs):
            if k.jeu and i >= 3:
                continue
            centre = point(x,d+4,z)
            face = (axe*.85+V((.28*cote,0,.22+.08*i))).normalized()
            marguerite(k,centre,face,taille*1.14,i)
            pts = [point(x,d,z),point(x+cote*13,d-9,z-15),point(x+cote*27,d-2,z-16),
                   point(x+cote*35,d+7,z-7)]
            k.ruban("Feuille de bois","bois",("sauge","olive")[i%2],pts,8,face,
                    secondaire=i>=1,ep=2.1)


def criniere(k):
    # Les boucles montent vers les bois ou retombent sur l'épaule. Deux
    # profondeurs en quinconce partagent les mêmes attaches sur l'encolure.
    patrons = [
        (831, 1.22, 151, -42, 100, 34, "miel"),
        (813, 1.90, 187, 25, 115, 44, "soleil"),
        (777, 2.43, 216, 107, 100, 51, "or"),
        (718, 2.53, 201, 140, 62, 54, "ambre"),
        (672, 2.16, 174, 170, 2, 51, "soleil"),
        (608, 2.11, 144, 158, -26, 44, "or"),
        (557, 1.66, 122, 132, -50, 36, "ambre"),
        (813, .98, 137, 8, 24, 43, "soleil"),
        (767, 1.22, 179, 54, 53, 48, "miel"),
        (697, 1.48, 165, 111, 32, 54, "or"),
        (627, 1.35, 136, 123, -40, 48, "soleil"),
        (563, 1.10, 112, 121, -47, 42, "miel"),
    ]
    for cote in (-1,1):
        for i, (z,a,x,dy,dz,w,c) in enumerate(patrons):
            p = encolure(z,cote*a,-4)
            # Fixation à l'arrière du crâne des deux flammes supérieures.
            if i in (0,1,7):
                p=p.lerp(tete(cote*38,-71,-44 if i==7 else 12),.49)
            x *= 1+.055*cote
            if i>=7:
                dy+=86
            elif i in (0,1,2,3):
                dy+=29
                dz+=23
            y0=p.y
            arrivee_z=z+dz+12
            trajet=[p]
            for t in (.25,.51,.76,1.):
                dx=abs(p.x)+(x-abs(p.x))*t
                y=y0+dy*t+43*sin(pi*t*.8)
                h=p.z+(arrivee_z-p.z)*t-(36 if i<4 else 26)*sin(pi*t)
                trajet.append((cote*dx,y,h))
            k.lame("Crinière","crinière",c,trajet,w,V((cote*.89,-.42,.09)),
                   secondaire=i in (3,6,8,11),ep=2.05)
    for i, (x0,y0,z0,z1) in enumerate(((-20,-234,790,946),(16,-222,812,983),(19,-200,741,866))):
        k.lame("Crinière","crinière",("or","miel","ambre")[i],
                [(x0,y0,z0),(x0*.74,y0+36,z0+58),(x0*.54,y0+118,z1-27),(x0*.7,y0+157,z1)],
                38,V((1,-.4,0)),secondaire=i==2,ep=2.1)
    for i, z in enumerate((586, 679, 771)):
        for j in (-1,0,1):
            a = .57*j+.12*(-1)**i
            def jabot(t,v):
                b = a + .44*j*t + v*(.012+.52*(1-t**1.85)**1.17)
                h = -11*(1-t)**5 + 13*sin(pi*t*.75)+ 8*(1-v*v)*sin(pi*t)
                return encolure(z-(133+10*(j==0))*t,b,h)
            k.feuille("Jabot","poitrail",("ivoire","perle","lin")[(i+j)%3],jabot,
                      secondaire=(i==1 and j!=0),bord="miel")
    face=V((.47,-1,.17)).normalized()
    centre=encolure(580,.41,13)
    k.tube("Attache du tournesol","fleurs","fleur","lin",
           [(*(centre-face*25),14,15),(*centre,12,12),(*(centre+face*7),8,8)])
    marguerite(k, centre, face, 51, 0, or_=True)


def selle(k):
    # Les trois rangs se terminent à des abscisses et des angles différents.
    for i, (debut, angles) in enumerate((
        (.615,(-1.06,-.53,.02,.57,1.10)),
        (.435,(-1.20,-.61,-.04,.52,1.05)),
        (.265,(-.98,-.40,.17,.73)),
        (.135,(-.62,.04,.68)),
    )):
        for j,a in enumerate(angles):
            sens = 1 if a>0 else -1
            def ecaille(t,v):
                angle = a+sens*.32*t+v*(.017+.43*(1-t**1.95)**.90)
                h = -11*(1-t)**6 + i*4.6 + (12+6*(1-abs(v)))*sin(pi*t*.89)+6*t**3
                u = debut + (.265+.040*(j%3))*t
                return tronc(u,angle,h)
            c = ("pin","feuille","sauge","feuille","olive")[(2*i+j)%5]
            k.feuille("Écaille de selle","corps",c,ecaille,secondaire=i==3 or (i==2 and j in (0,3)))
    for cote in (-1,1):
        for i in range(2):
            pts=[(cote*95,-197+i*376,502),(cote*129,-164+i*361,488),
                 (cote*123,-125+i*358,449),(cote*101,-149+i*402,424)]
            k.ruban("Volute de jambe","corps","miel",pts,15,V((cote,-.23,.10)),
                    ep=2.5,secondaire=i==1)


def queue(k):
    # Bouquets dans le plan du profil, étagés en profondeur. Les boucles
    # ont leurs propres rives et un ancrage commun dans la croupe.
    bouquets = [
        ([(10,282,580),(22,391,580),(27,531,633),(41,638,697),(67,755,698),
          (90,789,630),(101,754,602),(105,733,628)], 63, "pin"),
        ([(2,294,583),(17,402,592),(31,530,687),(49,643,777),(66,755,802),
          (83,842,754),(92,833,686),(102,790,666),(105,776,695)], 62, "or"),
        ([(13,289,572),(28,420,563),(43,555,586),(58,667,529),(63,686,425),
          (78,642,346),(88,665,305),(99,716,303),(101,740,338)], 62, "feuille"),
        ([(12,291,576),(25,403,572),(39,524,624),(65,652,620),(97,749,534),
          (108,774,449),(121,724,402),(123,696,427)], 77, "lin"),
        ([(34,297,582),(47,427,581),(63,555,633),(89,657,688),(113,752,675),
          (124,797,603),(124,775,563),(125,733,583)], 63, "sauge"),
        ([(27,286,588),(46,416,607),(67,541,703),(80,634,801),(95,724,853),
          (108,767,915),(118,735,951),(122,674,938),(126,665,909),(128,691,897)], 51, "soleil"),
        ([(40,286,575),(59,413,564),(78,557,573),(98,688,536),(116,730,453),
          (127,711,370),(137,675,330),(143,689,284),(147,739,271),
          (153,779,306),(156,759,335)], 61, "or"),
        ([(12,293,569),(25,411,545),(28,538,539),(46,603,480),(58,590,431),
          (64,559,400),(68,582,365),(72,611,389)], 46, "miel"),
        ([(-13,279,581),(-39,390,581),(-43,505,638),(-50,577,725),(-52,650,769),
          (-47,729,752),(-38,747,702),(-22,715,658)], 70, "pin"),
        ([(-12,293,570),(-35,409,556),(-47,535,576),(-61,626,553),(-63,689,483),
          (-53,680,422),(-42,643,399),(-39,629,420)], 70, "soleil"),
        ([(-4,287,578),(-23,398,599),(-42,503,689),(-54,566,788),(-42,632,827),
          (-35,674,892),(-24,645,923),(-13,602,900),(-7,614,871)], 51, "perle"),
        ([(0,292,565),(-23,407,549),(-42,527,538),(-47,612,493),(-43,636,422),
          (-38,624,358),(-28,669,326),(-18,719,327),(-15,715,365)], 61, "feuille"),
    ]
    for i,(trajectoire,largeur,c) in enumerate(bouquets):
        cote=1 if i<8 else -1
        retenue=trajectoire[:]
        # Le dernier coude serre un peu plus que celui du dessin de base,
        # et le décalage évite de placer plusieurs rives au même endroit.
        if cote==1:
            retenue=[(x+10*sin(pi*j/(len(retenue)-1)),y,z) for j,(x,y,z) in enumerate(retenue)]
        k.lame("Feuille de queue","queue",c,retenue,largeur,V((cote,-.1,.10)),
               secondaire=i in (0,7,10),ep=2.2)
    k.tube("Racine du panache","queue","andouiller","olive",
           [(0,259,562,38,33),(9,322,574,36,26),(19,396,579,24,17),
            (30,489,620,12,10),(43,538,646,2,2)])


def aspects(k):
    """Couleurs de coins tirées des teintes d'aplat, prêtes au regroupement."""
    if not k.jeu:
        return
    for o in base.animaux.objects:
        m=o.data
        col=m.color_attributes.new(name="Col",type="BYTE_COLOR",domain="CORNER")
        for f in m.polygons:
            code=PALETTE[m.materials[f.material_index].name]
            rgb=tuple(int(code[i:i+2],16)/255 for i in (0,2,4))
            for j in f.loop_indices:
                col.data[j].color_srgb=(*rgb,1)


def controle():
    """Contrôle des volumes et des contacts dans la collection ANIMAL."""
    objets=list(base.animaux.objects)
    arbres=[]
    replis=[]
    appuis=[]
    triangles=0
    for o in objets:
        m=o.data
        m.calc_loop_triangles()
        triangles+=len(m.loop_triangles)
        bm=bmesh.new()
        bm.from_mesh(m)
        propre=all(e.is_manifold and e.is_contiguous for e in bm.edges)
        bm.free()
        if not propre or len(m.loop_triangles)>20000:
            raise ValueError(f"Volume non conforme {o.name}")
        points=[v.co for v in m.vertices]
        faces=[f.vertices[:] for f in m.polygons]
        arbre=BVHTree.FromPolygons(points,faces)
        arbres.append(arbre)
        if any(not set(faces[i]).intersection(faces[j]) for i,j in arbre.overlap(arbre)):
            replis.append(o.name)
        if min(p.z for p in points) == 0:
            appuis.append(o.name)
    attaches={0}
    while True:
        touches={i for i in range(len(objets)) if i not in attaches
                 and any(arbres[i].overlap(arbres[j]) for j in attaches)}
        if not touches:
            break
        attaches.update(touches)
    sol=presenter.boite()[0].z
    isoles=[p.name for i,p in enumerate(objets) if i not in attaches]
    largeurs={o.name:round(o["largeur_relative"],2) for o in objets if o.get("largeur_relative",1)<1}
    print("CONTROLE",dict(appuis=appuis,z=sol,isoles=isoles,replis=replis,triangles=triangles),flush=True)
    if largeurs:
        print("LARGEURS",largeurs,flush=True)
    return triangles,isoles,replis,sol,len(appuis)


def construire(jeu):
    presenter.vider()
    base.MAT.clear()
    base.animaux=presenter.collection()
    bpy.context.scene.cycles.seed=102
    k=Kirin(jeu)
    materiau_d93=base.mat
    base.mat=k.matiere
    try:
        anatomie(k)
        visage(k)
        criniere(k)
        ramure(k)
        selle(k)
        queue(k)
        aspects(k)
    finally:
        base.mat=materiau_d93
    return base.animaux


if __name__ == "__main__":
    sortie,brouillon=presenter.arguments()
    args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else sys.argv[1:]
    jeu="jeu" in args[1:]
    construire(jeu)
    triangles,isoles,replis,sol,appuis=controle()
    if not brouillon and (isoles or replis or sol != 0 or appuis != 3):
        raise ValueError("Corriger les raccords ou les appuis avant le rendu final.")
    if jeu and triangles>12000:
        raise ValueError(f"Budget jeu dépassé : {triangles} triangles.")
    presenter.tout(sortie,brouillon)
