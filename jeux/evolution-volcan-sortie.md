# Sortie de « Magma Evolution Simulator »

**Verdict : À ESSAYER : tous les contrôles automatiques passent, il reste 10 point(s) à vérifier en jouant.**

Écrit par `lune run fabrique/qualite -- evolution-volcan`. Fiche du jeu : [`evolution-volcan.md`](evolution-volcan.md) · déroulé de la journée : [`JOUR-J.md`](../JOUR-J.md).

## Vérifié par la machine

| | Contrôle | Mesuré | Attendu |
|---|---|---|---|
| ✔ | Erreurs et avertissements du validateur | 0 et 0 | 0 et 0 |
| ✔ | Objets à ramasser atteignables | 253 / 253 | tous |
| ✔ | Pièces (fluidité sur téléphone) | 2185 | moins de 4000 |
| ✔ | Lumières avec ombres (coûteuses) | 0 | 0 |
| ✔ | Première évolution (simulé) | 8 s | ≤ 20 s |
| ✔ | Première nouvelle zone (simulé) | 43 s | ≤ 90 s |
| ✔ | Première renaissance (simulé) | 7 min | ≤ 12 min |
| ✔ | Plus longue attente sans récompense (simulé) | 3 min | ≤ 5 min |
| ✔ | Trophée final (simulé) | 49 min | 20 min à 90 min |
| ✔ | Aperçu en images | présent | présent |

Les durées sont simulées avec les vraies règles du jeu et un joueur prudent (1,2 orbe par seconde). Un joueur rapide ira jusqu'à deux fois plus vite. Les valeurs attendues sont des choix du projet, pas des chiffres de Roblox.

## À vérifier en jouant dans Roblox Studio

Remplacer `[ ]` par `[x]` quand c'est bon ; écrire au bout de la ligne ce qui ne va pas.

- [ ] L'image est nette et lisible, ni trop sombre ni trop lumineuse
- [ ] En arrivant, je comprends quoi faire en moins de 10 secondes sans explication
- [ ] Quand j'évolue, le personnage grandit sans être projeté ni coincé dans le sol
- [ ] Le portail me bloque, puis s'ouvre quand j'ai assez de puissance
- [ ] Renaître me remet au départ, et je progresse nettement plus vite ensuite
- [ ] Aucune erreur rouge dans la fenêtre Output pendant 10 minutes de jeu
- [ ] Les sons sont supportables au bout de 10 minutes
- [ ] Sur téléphone (Studio : Device Emulator), les boutons se lisent et ne se chevauchent pas
- [ ] Une chute me ramène au bon endroit
- [ ] Quelqu'un d'autre a joué 10 minutes et avait envie de continuer

## Page Roblox

Pas encore créée. Tant que ce jeu n'a pas sa page, le publier est refusé : il remplacerait un autre jeu.
