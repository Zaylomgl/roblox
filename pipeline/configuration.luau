--[[
	Affiche en JSON la configuration partagée du jeu : celle du noyau
	(src/ReplicatedStorage/Partage/Configuration.luau), ou celle d'un monde ouvert, qui a sa
	monnaie et ses articles (mondes/lib/boutique.luau). Utilisé par pipeline/opencloud.py, qui ne
	sait pas lire le Luau.

	Usage : lune run pipeline/configuration [monde]
]]

local process = require("@lune/process")
local serde = require("@lune/serde")

local Commune = require("../src/ReplicatedStorage/Partage/Configuration")
local boutique = require("../mondes/lib/boutique")
local monde = require("../mondes/lib/monde")

local nom = process.args[1]
local config = Commune
if nom then
	local def = monde.definition(nom)
	config = boutique.configuration(def)
	config.BADGES_A_CREER = boutique.Contenu.badges(def.mode) -- noms à retrouver sur la page du jeu
end
print(serde.encode("json", config))
