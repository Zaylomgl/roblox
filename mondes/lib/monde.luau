--[[ Charge un monde (définition + relief) hors de Roblox, avec le même code que le jeu. ]]

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local M = {}

function M.module(chemin: string, env: { [string]: any }?)
	return luau.load(
		fs.readFile(chemin),
		{ debugName = chemin, codegenEnabled = true, environment = env, injectGlobals = true }
	)()
end

M.Relief = M.module("mondes/moteur/Relief.luau")
M.Nature = M.module("mondes/moteur/Nature.luau")
M.Chair = M.module("mondes/moteur/Chair.luau")
M.Nature.pierres = M.module("mondes/moteur/Pierres.luau")
M.Chair.pierres, M.Chair.statues = M.Nature.pierres, M.module("mondes/moteur/Statues.luau")
M.module("mondes/moteur/Gens.luau")(M.Chair)
M.module("mondes/moteur/Pelages.luau")(M.Chair)
M.module("mondes/moteur/Sculptures.luau")(M.Chair)
M.module("mondes/moteur/Objets.luau")(M.Chair)
M.module("mondes/moteur/Places.luau")(M.Chair)
M.module("mondes/moteur/Monuments.luau")(M.Chair)
M.module("mondes/moteur/Bestiaire.luau")(M.Chair)
M.module("mondes/moteur/Cultures.luau")(M.Chair)
M.Parcours = M.module("mondes/moteur/Parcours.luau")
M.Paroles = M.module("mondes/moteur/Paroles.luau")

-- Paysage d'un monde composé par la fabrique (« boreal », « oasis »…) ; vide pour un monde écrit à la main.
function M.paysage(def): string
	return def.fabrique and def.fabrique.paysage or ""
end

-- Mode de jeu : pour lire ses nombres (améliorations, renaissance…) sans lancer le jeu.
function M.mode(nom: string)
	return M.module(`mondes/moteur/Modes/{nom}.luau`, {
		CFrame = roblox.CFrame,
		Color3 = roblox.Color3,
		Enum = roblox.Enum,
		Vector3 = roblox.Vector3,
	})
end

function M.definition(nom: string)
	return M.module(`mondes/definitions/{nom}.luau`)
end

function M.relief(nom: string)
	local R = M.Relief.nouveau(M.definition(nom))
	M.Parcours.merveilles(R)
	return R
end

-- Espèces dont les arbres sont des modèles 3D (voir Nature) : pas de houppier en Terrain.
function M.remplacees(def): { [string]: boolean }
	local r = {}
	for nom, e in def.especes or {} do
		r[nom] = M.Nature.essence(e) ~= nil
	end
	return r
end

function M.noms(): { string }
	local noms = {}
	for _, fichier in fs.readDir("mondes/definitions") do
		local nom = string.match(fichier, "^([%w%-]+)%.luau$")
		if nom then
			table.insert(noms, nom)
		end
	end
	table.sort(noms)
	return noms
end

-- Matériaux de Terrain, numérotés pour l'aperçu et les mesures.
M.MATIERES = {
	"Air",
	"Water",
	"Grass",
	"Slate",
	"Concrete",
	"Brick",
	"Sand",
	"WoodPlanks",
	"Rock",
	"Glacier",
	"Snow",
	"Sandstone",
	"Mud",
	"Basalt",
	"Ground",
	"CrackedLava",
	"Asphalt",
	"Cobblestone",
	"Ice",
	"LeafyGrass",
	"Salt",
	"Limestone",
	"Pavement",
}
M.PALETTE = {}
for i, nom in M.MATIERES do
	M.PALETTE[nom] = i - 1
end

return M
