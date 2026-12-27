--[[
	Point d'entrée du client : démarre l'état, l'interface, le vol, le dessin
	des enclos, l'ambiance et le guide des premières minutes.
]]

local StarterGui = game:GetService("StarterGui")

local Etat = require(script.Parent.Etat)
local UI = require(script.Parent.UI)

UI.demarrer()
Etat.demarrer()
-- Si le premier état ne nous est pas parvenu (canaux publiés avant la fin de la construction
-- du monde), on le redemande : trois essais au plus, à 5, 10 puis 20 secondes.
task.spawn(function()
	for _, attente in { 5, 5, 10 } do
		task.wait(attente)
		if Etat.pret then
			return
		end
		Etat.action("synchroniser")
	end
end)
require(script.Parent.Effets).demarrer()

local AmbianceClient = require(script.Parent.AmbianceClient)
local EnclosClient = require(script.Parent.EnclosClient)
local Interface = require(script.Parent.Interface)
local Tutoriel = require(script.Parent.Tutoriel)
local VolClient = require(script.Parent.VolClient)

Interface.demarrer()
VolClient.demarrer()
EnclosClient.demarrer()
AmbianceClient.demarrer()
Tutoriel.demarrer()

-- Le sac à dos et la liste d'émotes de Roblox ne servent pas ici.
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, false)
end)
