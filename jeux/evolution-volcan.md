# 🌋 Magma Evolution Simulator

Jeu créé par la Fabrique le 2026-12-21 — script de construction : [`maps/evolution-volcan.lua`](../maps/evolution-volcan.lua).

| | |
|---|---|
| Format | +1 / évolution — On gagne +1 à chaque action, on grandit, on renaît (rebirth). |
| Thème | Volcan |
| Étapes | 8 |
| Graine | 2026 |
| Genre à choisir sur Roblox | Simulation |

## Pourquoi ce format

Tendances : 21 relevés des classements Roblox, du 2026-10-31 au 2026-11-13 (recherche/rapport-niche.md).

Nombre de jeux du classement « En pleine ascension » dont le nom contient chaque mot du format :

| Mot | Jeux en ascension |
|---|---|
| evolution | 11 |
| simulator | 9 |

Un mot à 0 n'est pas dans les 25 mots les plus fréquents du rapport ; cela ne veut pas dire qu'aucun jeu ne le porte.

Genre « Simulation » sur la période : 485 jeux classés, 41 % des joueurs connectés relevés, 263 jeux en ascension, 89 parmi les plus revisités, 89 % de votes positifs (médiane).

## Ce que ces chiffres ne disent pas

Ils montrent ce qui monte dans les classements, pas ce qui marchera pour ce jeu : aucun de ces chiffres ne garantit des joueurs. Le rendu réel (lumières, matériaux) et le plaisir de jeu ne se vérifient que dans Roblox Studio, en jouant.

## Page Roblox (proposition)

- **Nom** : 🌋 Magma Evolution Simulator
- **Description** : Collect orbs, get +1 stronger and EVOLVE into bigger and bigger forms! Open the gates of 8 Volcano islands, rebirth to multiply your power forever and claim the final trophy. Your progress is saved!

Le titre et la description sont en anglais, comme les noms relevés dans les classements. La boutique et la récompense du jour s'affichent en français pour un compte Roblox en français, en anglais sinon.

## Construire, valider, tester

```bash
./pipeline/run.sh maps/evolution-volcan.lua
```

Le rapport de validation est écrit dans `reports/evolution-volcan.md`, la place dans `build/evolution-volcan.rbxl` (ouvrable dans Roblox Studio).
