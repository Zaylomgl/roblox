--[[
	Pose du pilote sur son avion : une seule formule, utilisée par le serveur (Serveur/Vol)
	et contrôlée hors Roblox par essais/pilote.luau.

	Avant le 28/12/2026, l'essai recopiait la formule du serveur : il pouvait réussir alors
	que le jeu avait changé (revue indépendante, fil commun, ROBLOX-R1-NUIT-ETAPE1).

	Le pilote est allongé à plat ventre, tête vers le nez de l'avion : le « haut » du siège
	pointe vers l'avant de l'avion et sa « face » vers le dessous.
]]

local Pose = {}

Pose.SIEGE = {
	hauteur = 0.9, -- au-dessus du centre de l'avion
	recul = 2.2, -- derrière le centre de l'avion (l'avant est -Z)
	bascule = -math.pi / 2, -- tour autour de l'axe X : négatif = le haut du siège part vers l'avant
}

-- `bibliotheque` est la bibliothèque CFrame de l'environnement : la globale `CFrame` dans
-- Roblox, celle de Lune hors Roblox. La formule, elle, n'existe qu'ici.
function Pose.siegePilote(avion: any, bibliotheque: any): any
	local s = Pose.SIEGE
	return avion * bibliotheque.new(0, s.hauteur, s.recul) * bibliotheque.Angles(s.bascule, 0, 0)
end

return Pose
