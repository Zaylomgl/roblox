"""Sculpte pierres et statues dans Blender et les écrit pour le jeu :
mondes/moteur/Pierres.luau et mondes/moteur/Statues.luau

    ~/blender/bin/python mondes/sculpture/tailler.py            (même installation que sculpter.py)
    ~/blender/bin/python mondes/sculpture/tailler.py --voir rocher menhir1   → build/monuments.json
"""
import json
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import bpy
import numpy as np
from scipy.ndimage import label

ICI = Path(__file__).resolve().parent
sys.path.insert(0, str(ICI))
from commun import BASE, SIGNES, alleger, chiffres, lire, lire_vif, octaedre, ombre  # noqa: E402
from pierres import FORMES  # noqa: E402
from statues import STATUES  # noqa: E402

FORMES.update(STATUES)


def fabriquer(nom):
    """Un maillage par niveau de détail : (points, normales, triangles, ombre, matière)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    forme, cibles, loin = FORMES[nom]
    pate, creux = forme()
    ilots, combien = label(pate.d < 0)
    if combien > 1:  # une miette détachée flotterait en l'air
        gros = np.argmax(np.bincount(ilots.reshape(-1))[1:]) + 1
        pate.d[(ilots > 0) & (ilots != gros)] = pate.pas
    niveaux = []
    peau = pate.peau()
    for i, cible in enumerate(cibles):
        p, n, t = lire_vif(alleger(*peau, cible), 1.15 if nom == "lion" else 0.85 if nom in STATUES else 0.6)
        o = ombre(pate, p, n, loin)
        m = np.zeros(len(p), int)
        if creux is not None:
            q, _, u = lire(alleger(*creux.peau(), 240 if i == 0 else 50))
            t = np.concatenate([t, u + len(p)])
            n = np.concatenate([n, np.tile([0.0, 0, 1], (len(q), 1))])
            o, m = np.concatenate([o, np.ones(len(q))]), np.concatenate([m, np.ones(len(q), int)])
            p = np.concatenate([p, q])
        niveaux.append((p, n, t, o, m))
    return nom, niveaux


def ecrire(nom, niveaux):
    tout = np.concatenate([v[0] for v in niveaux])
    bas = float(np.floor(tout.min() * 10) / 10)
    etendue = float(np.ceil((tout.max() - bas) * 10) / 10)
    s = f"\t{nom} = {{\n\t\tbas = {bas:.4g},\n\t\tetendue = {etendue:.4g},\n\t\tniveaux = {{\n"
    for p, n, t, o, m in niveaux:
        e = np.round((p - bas) / etendue * (BASE * BASE - 1)).astype(int)
        v = "".join(
            "".join(chiffres(c, 2) for c in e[i]) + octaedre(n[i]) + SIGNES[m[i]] + SIGNES[int(round(o[i] * (BASE - 1)))]
            for i in range(len(p))
        )
        s += f'\t\t\t{{\n\t\t\t\ts = "{v}",\n\t\t\t\tt = "{"".join(chiffres(c, 2) for c in t.reshape(-1))}",\n\t\t\t}},\n'
    return s + "\t\t},\n\t},\n"


def montrer(resultats):
    """Planche d'essai, lue par mondes/apercu/creatures.mjs monuments."""
    planche = []
    for _, niveaux in resultats:
        p, n, t, o, m = niveaux[0]
        if (m == 1).any():  # la gravure est derrière : on fait demi-tour
            p, n = p * [-1, 1, -1], n * [-1, 1, -1]
        pierre = np.array([0.55, 0.54, 0.5]) * (0.5 + 0.55 * o)[:, None]
        k = np.where(m[:, None] == 1, [1.0, 0.8, 0.45], pierre)
        for z in (0, 1):
            ici = m[t][:, 0] == z
            if ici.any():
                planche.append((len(planche), dict(f="Peau", p=p.reshape(-1).round(4).tolist(), n=n.reshape(-1).round(4).tolist(),
                                k=k.reshape(-1).round(3).tolist(), t=(t[ici] + 1).reshape(-1).tolist(), m="Neon" if z else "lisse")))
        planche[-1 - int((m == 1).any()):] = [[x[1] for x in planche[-1 - int((m == 1).any()):]]]
    (ICI.parents[1] / "build" / "monuments.json").write_text(json.dumps(planche))


def main():
    voir = "--voir" in sys.argv
    voulus = [a for a in sys.argv[1:] if a != "--voir"]
    noms = [n for n in FORMES if not voulus or any(n.startswith(v) for v in voulus)]
    with ProcessPoolExecutor(3) as ex:
        resultats = list(ex.map(fabriquer, noms))
    for nom, niveaux in resultats:
        print(nom, [f"{len(v[0])} sommets, {len(v[2])} triangles" for v in niveaux])
    if voir:
        return montrer(resultats)
    assert not voulus, "tout s'écrit d'un coup : sans nom, ou avec --voir"
    for fichier, ici in (("Pierres", lambda n: n not in STATUES), ("Statues", lambda n: n in STATUES)):
        gabarit = (ICI / f"{fichier}.gabarit.luau").read_text()
        sortie = ICI.parent / "moteur" / f"{fichier}.luau"
        sortie.write_text(gabarit.replace("\t--@FORMES@\n", "".join(ecrire(*r) for r in resultats if ici(r[0]))))
        assert sortie.stat().st_size < 190_000, "trop long pour un seul script : en faire deux"
        print(sortie, sortie.stat().st_size // 1000, "ko")


if __name__ == "__main__":
    main()
