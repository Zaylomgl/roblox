--[[
	Répétition, dans le moteur simulé, des contrôles prévus pour le vrai moteur Roblox
	(pipeline/reel/tests-monde.luau). Elle prouve que ce script s'exécute jusqu'au bout et sait
	repérer un relief différent ; elle ne dit RIEN du vrai moteur, qui demande la clé Open Cloud.
]]

local fs = require("@lune/fs")

local Moteur = require("../lib/moteur")
local assembler = require("../../mondes/lib/assembler")

local M = {}

local function repeter(nom, avant)
	local game, R = assembler.place(nom)
	local m = Moteur.nouveau(game)
	m.sol, m.modeles3d = R.hauteur, true
	if avant then
		avant(game, m)
	end
	-- Lune ne connaît pas le numéro de la place : ces deux valeurs n'existent que chez Roblox.
	local source = string.gsub(fs.readFile("pipeline/reel/tests-monde.luau"), "game%.Place%a+", "0")
	local bilan = m:evaluer(source, "tests-monde")
	local statuts = {}
	for _, essai in bilan.tests do
		statuts[essai.nom] = essai
	end
	return bilan, statuts
end

M["monde : tous les contrôles s'exécutent"] = function(t)
	local bilan = repeter("volcan")
	for _, essai in bilan.tests do
		if essai.statut == "echec" then
			error(`{essai.nom} : {essai.detail}`)
		end
	end
	for _, essai in bilan.tests do
		-- hors de Roblox, seul le rapport du validateur peut manquer
		if essai.statut == "ignore" and not string.find(essai.detail, "rapport du validateur", 1, true) then
			error(`{essai.nom} ignoré : {essai.detail}`)
		end
	end
	t.vrai(bilan.mesures.blocsEcrits > 20)
	t.vrai(bilan.mesures.modelesNature > 5)
end

M["monde : un relief différent de la construction est signalé"] = function(t)
	local _, statuts = repeter("volcan", function(game)
		local monde = game:GetService("Workspace").Monde
		monde:SetAttribute("Empreinte", monde:GetAttribute("Empreinte") + 50)
	end)
	t.egal(statuts["calculé par Roblox, il est le même qu'à la construction"].statut, "echec")
end

return M
