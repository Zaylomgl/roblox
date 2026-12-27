# Sons du jeu

Recherche du 27/12/2026 dans la boutique de créateurs de Roblox (`apis.roblox.com/toolbox-service/v2/assets:search`, catégorie Audio, filtre `creator=user/1`, c'est-à-dire le compte « Roblox »). Les douze sons retenus sont dans `src/Client/Sons.luau`, avec leur nom d'origine.

- **Fiabilité** : l'identifiant, le nom, la durée et le prix (0) viennent de la réponse de Roblox. Le choix a été fait d'après le nom ; aucun son n'a été écouté.
- **Musique** : aucune piste retenue pour l'instant (la même recherche n'a renvoyé aucune musique du compte « Roblox » sur dix mots-clés).
- **À vérifier dans Studio** : que chaque son se charge (`Sound.IsLoaded`) et qu'il convient à l'oreille.
