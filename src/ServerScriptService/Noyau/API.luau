--[[
	Point d'entrée du noyau pour les scripts de map / de jeu (côté serveur).

	Exemple, dans un script de map :
		local noyau = game:GetService("ServerScriptService"):FindFirstChild("Noyau")
		local API = noyau and require(noyau.API)
		if API then API.ajouterMonnaie(joueur, 5, "cristal") end

	Le script Principal branche les implémentations au démarrage. Tant qu'il
	ne l'a pas fait (ou si le profil du joueur n'est pas encore chargé), les
	fonctions renvoient false sans erreur.
]]

local API = {}

local implementation = nil

-- Ce que le jeu branche sur le noyau, dans n'importe quel ordre de démarrage des scripts.
API._produits = {} -- [clé du produit] = f(jeu)
API._surPasses = {} -- liste de f(joueur)
API._recompense = nil -- f(joueur) → multiplicateur

function API._brancher(impl)
	implementation = impl
end

-- Ajoute de la monnaie (multiplicateurs des passes appliqués). Renvoie le montant réellement gagné, ou false.
function API.ajouterMonnaie(joueur: Player, montant: number, raison: string?): number | false
	if not implementation then
		return false
	end
	return implementation.ajouterMonnaie(joueur, montant, raison)
end

-- Dépense de la monnaie. Renvoie true si le joueur avait assez.
function API.depenserMonnaie(joueur: Player, montant: number, raison: string?): boolean
	if not implementation then
		return false
	end
	return implementation.depenserMonnaie(joueur, montant, raison)
end

-- Table `jeu` du profil (progression propre au jeu, sauvegardée automatiquement), ou nil.
function API.donneesJeu(joueur: Player): { [any]: any }?
	if not implementation then
		return nil
	end
	return implementation.donneesJeu(joueur)
end

-- Le joueur possède-t-il ce pass ? (clé définie dans Configuration.PASSES)
function API.possedePass(joueur: Player, cle: string): boolean
	if not implementation then
		return false
	end
	return implementation.possedePass(joueur, cle)
end

-- Effet d'un produit qui ne donne pas de monnaie. `f(jeu)` modifie la table `jeu` du profil, sans
-- jamais attendre, et rend true. L'achat n'est confirmé à Roblox qu'une fois ce changement
-- sauvegardé ; si `f` échoue, le profil est remis dans son état d'avant et Roblox réessaiera.
function API.surProduit(cle: string, f: (jeu: { [any]: any }) -> boolean)
	API._produits[cle] = f
end

-- `f(joueur)` est appelée quand les passes d'un joueur sont connus, puis à chaque pass acheté.
function API.surPasses(f: (joueur: Player) -> ())
	table.insert(API._surPasses, f)
end

-- `f(joueur)` rend le multiplicateur de la récompense du jour (elle suit alors la progression).
function API.surRecompense(f: (joueur: Player) -> number)
	API._recompense = f
end

-- Renvoie l'état à l'écran du joueur : monnaie, récompense du jour, passes.
function API.actualiser(joueur: Player)
	if implementation then
		implementation.actualiser(joueur)
	end
end

return API
