--[[
	Ménage : le registre de ce qu'une séquence (un vol, une éclosion) a créé ou branché,
	pour tout rendre à la fin quelle que soit la sortie : fin normale, erreur au milieu,
	réapparition du personnage.

	  local menage = Menage.nouveau()
	  local dossier = menage:suivre(Instance.new("Folder"))        -- sera détruit
	  menage:suivre(signal:Connect(fonction))                      -- sera débranché
	  menage:suivre(function() ... end)                            -- sera appelée
	  menage:nettoyer()                                            -- rend tout, une fois

	Garanties, contrôlées hors Roblox par essais/menage.luau :
	  • nettoyer() peut être appelée plusieurs fois : chaque chose n'est rendue qu'une fois ;
	  • une chose qui échoue à se rendre n'empêche pas de rendre les autres ;
	  • les choses sont rendues dans l'ordre inverse de leur enregistrement ;
	  • ce qui est enregistré pendant un nettoyage est rendu au nettoyage suivant.

	Module pur : il ne connaît ni le vol ni l'éclosion (relecture indépendante du 28/12/2026 :
	anneaux du vol et connexions de l'éclosion laissés en place après une erreur).
]]

local Menage = {}
Menage.__index = Menage

export type Menage = typeof(setmetatable({} :: { _aRendre: { any } }, Menage))

function Menage.nouveau(): Menage
	return setmetatable({ _aRendre = {} }, Menage)
end

-- Rend une chose selon sa nature. Dans Roblox : Instance, RBXScriptConnection, fonction.
-- Les tables (doublures des essais, objets maison) sont jugées sur leurs méthodes.
local function rendre(chose: any)
	local genre = typeof(chose)
	if genre == "function" then
		chose()
	elseif genre == "RBXScriptConnection" then
		chose:Disconnect()
	elseif genre == "Instance" then
		chose:Destroy()
	elseif genre == "table" then
		if type(chose.Disconnect) == "function" then
			chose.Disconnect(chose)
		elseif type(chose.Destroy) == "function" then
			chose.Destroy(chose)
		end
	end
end

-- Enregistre une chose à rendre et la renvoie telle quelle (pour écrire sur une ligne).
function Menage.suivre<T>(self: Menage, chose: T): T
	if chose ~= nil then
		table.insert(self._aRendre, chose)
	end
	return chose
end

-- Nombre de choses encore à rendre.
function Menage.enAttente(self: Menage): number
	return #self._aRendre
end

-- Rend tout ce qui est enregistré et renvoie le nombre de rendus qui ont échoué.
-- Le registre est vidé AVANT de rendre : un second appel, même pendant le premier, ne
-- rend rien deux fois.
function Menage.nettoyer(self: Menage): number
	local aRendre = self._aRendre
	self._aRendre = {}
	local echecs = 0
	for rang = #aRendre, 1, -1 do
		if not pcall(rendre, aRendre[rang]) then
			echecs += 1
		end
	end
	return echecs
end

return Menage
