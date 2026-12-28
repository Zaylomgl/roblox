--[[
	Pannes volontaires pour les essais, dans Roblox Studio uniquement.

	Dans un jeu publié, RunService:IsStudio() vaut faux : ce module ne fait rien.
	Dans Studio, poser l'attribut « EssaiPanne » sur Workspace (côté serveur, pour qu'il soit
	transmis au joueur) déclenche une erreur à l'endroit nommé :

	  workspace:SetAttribute("EssaiPanne", "vol")        -- au milieu du vol
	  workspace:SetAttribute("EssaiPanne", "eclosion")   -- au milieu de l'éclosion
	  workspace:SetAttribute("EssaiPanne", nil)          -- retour à la normale

	Cela sert à vérifier que le joueur retrouve caméra, commandes et écran propre après une
	erreur (procédure : essais/PROCEDURE-STUDIO.md ; mêmes pannes hors Roblox : essais/client.luau).
]]

local RunService = game:GetService("RunService")

local EN_STUDIO = RunService:IsStudio()

local Essais = {}

function Essais.panne(point: string)
	if EN_STUDIO and workspace:GetAttribute("EssaiPanne") == point then
		error("panne d'essai demandée : " .. point, 0)
	end
end

return Essais
