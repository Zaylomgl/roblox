# Migration du travail local Roblox : « ofc » vers DESKTOP-IVCOBID

Préparé le 27/12/2026 depuis « ofc » (nom vérifié : OFC), à la demande de Théo. Cette branche ne sert qu'au transport : elle ne se fusionne nulle part et peut être supprimée une fois la copie vérifiée.

## Ce qu'elle contient
- `fichiers/roblox-mondes/` : le dossier `Documents\roblox-mondes` d'« ofc » (places `.rbxl` des essais du 23/12/2026, captures, notes). Il n'était dans aucun dépôt.
- `fichiers/images-astra-D85/` et `fichiers/images-astra-D89/` : les images brutes d'Astra pour le jeu « avion en papier » (les versions retenues sont déjà dans `avion-papier/images/`).
- `fichiers/essai-studio/` : la copie d'essai de la place du jeu, avec les scripts qui coupent le son.
- `MANIFESTE.txt` : une ligne par fichier, `SHA-256 taille chemin`.
- `installer.ps1` : copie chaque fichier à sa place sur DESKTOP-IVCOBID.

## Ce qu'elle ne contient pas
- Aucun secret : pas de clé, pas de jeton, pas de fichier de connexion. L'intérieur des fichiers `.rbxl` (compressés) n'a pas pu être lu ; ils sortent du pipeline du dépôt, qui n'écrit aucune clé.
- Les fichiers `.lock` de Studio, les clones Git (`Documents\Roblox`, `.duo\travail\roblox-avion-papier`) : ils étaient propres et poussés, un `git clone` les refait.
- Les outils communs (Studio, Git, Codex, serveurs MCP) : c'est le Pilote qui s'en occupe.

## Pour installer (session reliée à DESKTOP-IVCOBID)
1. Vérifier le nom du PC : `$env:COMPUTERNAME` doit valoir `DESKTOP-IVCOBID`. Sinon, ne rien copier.
2. `git clone --single-branch --branch migration/roblox-ofc-2026-12-27 https://github.com/Zaylomgl/roblox <dossier temporaire>`
3. `powershell -NoProfile -ExecutionPolicy Bypass -File <dossier temporaire>\installer.ps1`
4. Lire la dernière ligne : elle compte les fichiers copiés et vérifiés, déjà présents, différents (jamais écrasés), manquants.

L'installateur ne remplace aucun fichier, n'ouvre pas Roblox Studio et ne publie rien. Les originaux restent sur « ofc ».