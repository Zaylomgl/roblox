--[[
	Règle d'affichage de la consigne du guide (fonctions pures, testées hors Roblox
	par essais/guide.luau).

	Constat de Théo et captures du 27/12/2026 : pendant un vol, la consigne restait
	au milieu de l'écran (« Throw again! … », « Train your Power… ») et cachait l'avion.
	Désormais, pendant la jauge et le vol, seules les consignes du tout premier lancer
	(étape 0) s'affichent, et en vol la consigne descend en bas de l'écran.
]]

local Guide = {}

-- phase : repos | jauge | envoi | vol | eclosion (voir VolClient)
function Guide.visible(etape: number, phase: string, aConsigne: boolean, panneauOuvert: boolean): boolean
	if not aConsigne or panneauOuvert or phase == "eclosion" then
		return false
	end
	if phase == "jauge" or phase == "envoi" or phase == "vol" then
		return etape == 0
	end
	return true
end

-- Vrai quand la consigne doit quitter le centre de l'écran.
function Guide.enBas(phase: string): boolean
	return phase == "envoi" or phase == "vol"
end

-- La flèche au-dessus d'une dalle n'a de sens qu'à pied.
function Guide.fleche(phase: string): boolean
	return phase == "repos"
end

return Guide
