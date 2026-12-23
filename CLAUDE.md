# Projet Roblox — la Fabrique de jeux

Lire d'abord `PROJECT.md` (ce qu'on construit), puis `DECISIONS.md` et `PROGRESS.md`.
Tout le projet est en français : code, commentaires, messages, documentation.

## Fichiers de suivi du projet (convention project-kickoff)

Trois fichiers de suivi vivent à la racine : `PROJECT.md`, `DECISIONS.md`, `PROGRESS.md`.
Les tenir à jour automatiquement à chaque conversation :

- `DECISIONS.md` — à chaque décision explicite, ajouter une entrée EN HAUT
  (date + titre court + 1 à 3 phrases de raison). Une décision = changement de
  périmètre, de direction, d'esthétique, idée écartée. Pas de détails techniques mineurs.
  Si une décision renverse une direction ou une hypothèse déjà notée, utiliser
  le format narratif (Ce qu'on pensait / Pourquoi on a tourné / Ce qui a changé).
- `PROGRESS.md` — quand une unité substantielle (composant, fonctionnalité, jeu)
  est terminée, ajouter une entrée EN HAUT. Pas de petits ajustements ni de corrections de bugs.
- `PROJECT.md` — le mettre à jour quand le périmètre ou la direction change
  nettement (et noter ce changement dans DECISIONS.md aussi).

Après avoir noté, le dire en une phrase (« Noté dans DECISIONS.md : … »).
Ne demander qu'en cas de doute (réfléchir à voix haute ≠ décider).

`BESOINS.md` est le SEUL document qui liste ce que le projet attend du
propriétaire : y ajouter tout nouveau besoin, ne pas en créer un autre.

## Commandes

- Tout vérifier : `./pipeline/run.sh` (tests, lint, formatage, construction, validation).
- Créer un jeu : `./fabrique/nouveau-jeu.sh` (options dans `fabrique/README.md`).
- Mondes ouverts : `./mondes/verifier.sh [noms]`, mode d'emploi dans `mondes/README.md`.
- Fabriquer un monde de plus : `./mondes/nouveau-monde.sh`, mode d'emploi dans `mondes/fabrique/README.md`.
- Sortir un jeu en une journée : `/jour-j`, déroulé dans `JOUR-J.md`.
- Grille de qualité d'un jeu : `lune run fabrique/qualite -- <nom>`. Ne jamais cocher une case « en jouant » à la place du propriétaire.
- Outils : `cargo install --locked lune@0.11.1 selene@0.31.0`, puis
  `cargo install --locked stylua@2.6.0 --features luau` (l'option est obligatoire).

## Essais dans le vrai Roblox

Une autre conversation Claude, reliée au PC de Théo et à Roblox Studio, essaie les mondes. Elle écrit
dans le dépôt `claude-amelioration`, branche `claude/structure-initiale`, dossier `projets/roblox/agent/`.
- Relire ce dossier avant chaque nouvelle série d'améliorations, et traiter la section la plus récente.
- Confirmer la cause d'une erreur avant de la corriger, pousser, puis écrire sous la section
  « Corrigé : commit … », la branche et le monde à retester.
- Ce que la session de code veut voir essayer dans Studio s'écrit aussi là, dans « À essayer ».

## Règles

- Ne pas modifier `maps/<jeu>.lua` à la main pour un jeu de la Fabrique : modifier
  `fabrique/gabarits/` ou `fabrique/themes.luau`, puis régénérer chaque jeu du
  catalogue avec la commande écrite en tête de son fichier.
- Le chemin obligatoire d'un parcours n'utilise que des plateformes fixes ; un
  piège mortel n'est jamais solide (`CanCollide = false`).
- Format évolution : tout chiffre d'équilibrage va dans `evolution.regles.lua`, jamais
  dans le script serveur ni dans l'interface, sinon la durée mesurée devient fausse.
- Mondes ouverts : `moteur/Relief.luau` reste pur (aucun service Roblox) et ne dépend que de la
  graine ; un changement de relief se vérifie avec `mondes/verifier.sh` avant d'être livré.
- Tout nouveau texte affiché au joueur existe en français **et** en anglais.
- La clé `ROBLOX_API_KEY` ne s'écrit jamais dans le dépôt. Publier une version
  visible des joueurs (`opencloud.py publier` sans `--brouillon`) demande l'accord
  du propriétaire. Après un test en brouillon d'un autre jeu sur la place des
  Îles Célestes, remettre `build/iles-celestes.rbxl` en brouillon.
- Ne rien affirmer sur le comportement du vrai moteur Roblox sans l'avoir vérifié
  (test Open Cloud ou documentation officielle) ; sinon écrire « non vérifié ».
