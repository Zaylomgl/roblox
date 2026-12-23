# Roblox — la Fabrique de jeux

## Quoi
Un outil, « la Fabrique », qui crée des jeux Roblox complets à partir des
tendances des classements Roblox : il choisit un format de jeu qui monte et un
thème, écrit la map et le script de jeu, puis fait construire, tester et valider
le tout par le pipeline du dépôt. Les jeux créés ne sont pas tous les mêmes :
format, thème et graine changent le tracé, les obstacles et le décor.

Il y a deux fabriques : celle des petits jeux (`fabrique/`) et celle des mondes
ouverts sur vrai relief (`mondes/fabrique/`), qui en propose un nouveau chaque semaine.

## Pour qui / pourquoi
Pour le propriétaire du dépôt, qui veut construire en continu des maps belles et
qui rapportent : agréables à regarder, détaillées, où tout fonctionne.
Aucun chiffre du projet ne garantit des joueurs ni des revenus ; les tendances
servent à choisir, pas à promettre.

## Périmètre V8 (livré, à essayer dans Roblox Studio)
- **Refuges** : nourrir des animaux sauvages, les ramener, les faire grandir, les monter ; deux mondes (`savane-refuge`, `oasis-refuge`), jouables aussi dans la visite du navigateur

## Périmètre V7 (livré, à essayer dans Roblox Studio)
- **Jardins** : semer, arroser, récolter, revenir ; deux mondes (`lavande-jardin`, `pastel-jardin`), jouables aussi dans la visite du navigateur
- **Contrôle de types** : chaque script confronté à la description officielle du moteur Roblox

## Périmètre V6 (livré, à essayer dans Roblox Studio)
- **En continu** : la fabrique de mondes (`mondes/fabrique/`) compose un monde ouvert complet à partir de 8 paysages et 6 modes de jeu (33 mélanges) ; un travail GitHub en propose un chaque jeudi, dans une pull request à approuver
- **Qui plaisent** : le mode suivant est choisi d'après les jeux qui montent dans les classements, sans refaire un mélange tant qu'il en reste un neuf
- **Belles** : chaque monde est noté avant et après le dessin ; sans belle image, il est refusé
- **Qui peuvent rapporter** : chaque monde a sa boutique et sa page Roblox prête à recopier ; rien de payant n'est tiré au sort ni n'augmente une chance
- Six premiers mondes fabriqués : œufs de pingouin, œufs d'oie, pêche sous les cerisiers, mine de jade, deux jeux de survie

## Périmètre V5 (livré, à essayer dans Roblox Studio)
- Dix mondes ouverts sur vrai Terrain (`mondes/`), choisis d'après `recherche/rapport-revenus-et-decors.md`
- Cinq jeux pensés pour plaire : œufs de dinosaures, mine et forge, pêche, nuits en forêt, vie en ville
- Cinq paysages de 4096 studs à explorer : fjord, canyon, jungle, automne, volcan
- Hors périmètre pour l'instant : sons choisis à l'oreille

## Périmètre V4 (livré, à essayer dans Roblox Studio)
- But : pouvoir sortir un jeu de qualité **en une journée** (`JOUR-J.md`, commande `/jour-j`)
- Troisième format constructible : « +1 / évolution » (orbes, huit formes, portails, renaissances, améliorations), avec un simulateur qui mesure la durée de la partie
- Grille de qualité par jeu : contrôles automatiques et points à vérifier en jouant
- Une expérience Roblox et une boutique par jeu ; publier par-dessus un autre jeu est refusé
- Interface en français ou en anglais selon le compte du joueur

## Périmètre V3 (livré après le premier essai en jeu)
- Vrais sauts (vides de 4,6 à 6,9 studs), plus aucun obstacle franchissable en marchant
- Chute : retour à la dernière borne sans mourir ; filet de sécurité si l'on apparaît hors de la map
- Lumière plafonnée (brume, éblouissement, halo) pour une image nette
- Gemmes à facettes, coupe, reliques et plateformes modélisées
- Rejouabilité : chronomètre et record, cinq reliques secrètes par jeu, traînée des vainqueurs
- Le jeu collé dans Studio est exactement celui que le pipeline a validé (générateur de hasard maison)

## Périmètre V2 (livré)
- La Fabrique : choix d'après les tendances, 2 formats constructibles (tour à grimper, évasion), 6 thèmes, 10 obstacles, étapes sauvegardées, gemmes, victoires
- 6 jeux créés (un par thème), validés par le pipeline ; 2 testés dans le vrai moteur Roblox
- Une commande pour créer un jeu de bout en bout (`./fabrique/nouveau-jeu.sh`)
- Aperçu en images de chaque jeu (rendu approximatif, hors Roblox)
- Tests automatiques : jeux générés, parcours joueur, vrai moteur (Open Cloud)
- Workflow GitHub hebdomadaire qui crée un jeu et ouvre une pull request
- Hérité de la V1 : map « Les Îles Célestes d'Aurora », noyau commun (sauvegarde, récompense quotidienne, achats, boutique), pipeline, recherche de niche

## Hors périmètre (plus tard)
- Formats repérés dans les tendances mais pas encore constructibles : ragdoll, vol entre bases, construction
- Publication automatique sur Roblox (elle reste une décision du propriétaire)
- Tests du format « évolution » dans le vrai moteur (Open Cloud)
- Badges, produit « passer l'étape », vraies photos pour les pages Roblox (maquettes : `mondes/affiches/`)
- « L'Île d'Auraciel » dans le pipeline (script autonome)
- RPG Givrecendre (pull request séparée, non fusionnée)

## Look & feel
Mondes flottants très lisibles, une identité forte par thème (volcan, glace,
jungle, bonbon, néon, prison) : cinq familles de couleurs au plus, matériaux
texturés de Roblox, lumières d'accent, un grand repère visible de partout
(tour couronnée de cristaux, porte de sortie monumentale).

## Stack / outils
Luau, Lune 0.11.1, selene, StyLua (avec la syntaxe Luau), Python (Open Cloud,
recherche de niche), Node.js + three.js + Playwright (aperçu), GitHub Actions.
Tous gratuits.

## Où ça vit
Racine du dépôt : `PROJECT.md`, `DECISIONS.md`, `PROGRESS.md`, `CLAUDE.md`,
et `BESOINS.md` (le seul document qui liste ce que le projet attend du propriétaire).
