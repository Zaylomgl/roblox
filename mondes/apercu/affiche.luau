--[[
	Scène d'une affiche : lune run mondes/apercu/affiche <nom> <icone|miniature>
	Écrit build/mondes/<nom>-<vue>.json : les pièces du monde, plus les personnages placés
	devant l'appareil photo. Affiche la caméra, au format de rendre.mjs (--camera=).

	Un sujet : { modèle, distance devant la caméra, décalage à droite, tour (degrés), hauteur }.
	Tour 0 : il regarde la caméra. « heros », « amie » et « cavalier » (à poser à 4,1 studs, sur un
	cheval) n'existent que sur les affiches ; les autres sont des modèles du jeu.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local assembler = require("../lib/assembler")
local batir = require("../lib/batir")
local monde = require("../lib/monde")
local pieces = require("../lib/pieces")

local AFFICHES = {
	dinos = {
		miniature = {
			camera = { 28, 6, 640, 0, 14, 480, 58 },
			sujets = {
				{ "selle5", 20, 7, -38 },
				{ "heros", 13, -3.5, 24 },
				{ "oeuf4", 11, -1, 0 },
				{ "selle2", 32, -15, 40 },
			},
		},
		icone = {
			camera = { 20, 4, 600, 0, 9, 480, 50 },
			sujets = { { "selle5", 15, 2.6, -28 }, { "oeuf3", 8.5, -2.4, 0 } },
		},
	},
	mine = {
		miniature = {
			camera = { 74, 9, 166, 0, 62, -180, 60 },
			sujets = { { "apprenti", 13, 5, -24 }, { "heros", 12, -4, 22 } },
		},
		icone = { camera = { 74, 5.2, 166, 0, 50, -180, 52 }, sujets = { { "apprenti", 9.5, 1.2, -20 } } },
	},
	peche = {
		miniature = {
			camera = { 60, 9, 760, 10, 12, 600, 58 },
			sujets = { { "monstre", 60, 14, 0 }, { "poisson5", 12, -4.5, 60, 5 }, { "poisson3", 15, -8, 70, 7 } },
		},
		icone = { camera = { 60, 7, 770, 10, 14, 600, 50 }, sujets = { { "poisson5", 7, 0, 62, 5.6 } } },
	},
	nuits = {
		miniature = {
			camera = { 22, 5, 26, -40, 14, -60, 60 },
			sujets = {
				{ "bete", 27, 10, 0 },
				{ "torche", 12, -1, 0 },
				{ "campeur1", 14, -6, 150 },
				{ "heros", 12, 3, 165 },
			},
		},
		icone = {
			camera = { 30, 4, 40, 60, 38, 140, 56 },
			sujets = { { "bete", 27, 2.6, -28 }, { "torche", 12, -3.4, 0 } },
		},
	},
	ville = {
		miniature = {
			camera = { 34, 5, 76, -40, 16, -60, 60 },
			sujets = { { "voiture1", 19, 6, -52 }, { "heros", 13, -3, 18 }, { "passant", 17, -8, 30 } },
		},
		icone = {
			camera = { 34, 4, 76, -40, 16, -60, 50 },
			sujets = { { "voiture1", 16, 3, -48 }, { "heros", 9.5, -2.2, 14 } },
		},
	},
	fjord = {
		miniature = {
			camera = { 712, 6, 150, 570, 60, -300, 58 },
			sujets = { { "cheval", 15, 5, -52 }, { "cavalier", 15, 5, -52, 4.1 } },
		},
		icone = {
			camera = { 712, 5, 150, 570, 60, -300, 50 },
			sujets = { { "cheval", 13, 0.6, -40 }, { "cavalier", 13, 0.6, -40, 4.1 } },
		},
	},
	canyon = {
		miniature = {
			camera = { -520, 6, 660, -590, 40, 900, 60 },
			sujets = { { "cheval", 15, -5.5, 48 }, { "cavalier", 15, -5.5, 48, 4.1 } },
		},
		icone = {
			camera = { -520, 5, 660, -590, 40, 900, 50 },
			sujets = { { "cheval", 17, -1.4, 44 }, { "cavalier", 17, -1.4, 44, 4.1 } },
		},
	},
	jungle = {
		miniature = {
			camera = { -60, 6, -560, -170, 20, -655, 60 },
			sujets = { { "heros", 11, 4.5, -20 }, { "cheval", 19, 11, -60 } },
		},
		icone = { camera = { -60, 5, -560, -170, 16, -655, 50 }, sujets = { { "heros", 9, 0.4, -16 } } },
	},
	automne = {
		miniature = {
			camera = { 420, 6, 20, -120, 22, 330, 50 },
			sujets = { { "cheval", 17, 6, -46 }, { "cavalier", 17, 6, -46, 4.1 } },
		},
		icone = {
			camera = { 420, 5, 20, -120, 22, 330, 50 },
			sujets = { { "cheval", 17, 1.4, -44 }, { "cavalier", 17, 1.4, -44, 4.1 } },
		},
	},
	volcan = {
		miniature = {
			camera = { 505, 5, 945, 420, 50, 700, 60 },
			sujets = { { "heros", 11, -4.5, 20 }, { "cheval", 18, -11, 56 } },
		},
		icone = { camera = { 505, 4, 945, 420, 44, 700, 50 }, sujets = { { "heros", 9, 0, 14 } } },
	},
}

local nom, vue = process.args[1], process.args[2]
-- Un monde fabriqué (mondes/fabrique/) porte ses cadrages dans sa définition.
local affiche = (monde.definition(nom).affiche or AFFICHES[nom])[vue]
local game, R = assembler.place(nom)
local M = game:GetService("Workspace").Monde
local reserve = game:GetService("ServerStorage").Montures

-- Un explorateur debout qui salue, le même à cheval, et une amie : écharpe et sac, pour qu'on les
-- reconnaisse même en tout petit.
for nom_, c in
	{
		heros = { pose = "salut", haut = { 214, 84, 52 }, cheveux = { 92, 54, 32 }, echarpe = { 250, 206, 78 } },
		cavalier = { pose = "cheval", haut = { 214, 84, 52 }, cheveux = { 92, 54, 32 }, echarpe = { 250, 206, 78 } },
		amie = { pose = "salut", haut = { 66, 142, 196 }, cheveux = { 226, 178, 84 }, echarpe = { 246, 240, 226 } },
	}
do
	batir.dans(reserve)
	c.peau, c.bas = { 224, 176, 140 }, { 54, 66, 96 }
	local m = batir.personnage(nom_, roblox.CFrame.new(), c)
	batir.dans(m)
	batir.piece({ 1.7, 1.8, 0.9 }, roblox.CFrame.new(0, 3.2, 0.95), { 122, 84, 50 }, "Leather")
	batir.piece({ 1.5, 0.5, 1.3 }, roblox.CFrame.new(0, 3.95, 0), c.echarpe, "Fabric")
end

local liste, ajouter = pieces(R.def, M)
local c = affiche.camera
local dx, dz = c[4] - c[1], c[6] - c[3]
local n = math.sqrt(dx * dx + dz * dz)
dx, dz = dx / n, dz / n
for _, s in affiche.sujets do
	local x, z = c[1] + dx * s[2] - dz * s[3], c[3] + dz * s[2] + dx * s[3]
	local y = math.max(R.hauteur(x, z), R.niveauEau(x, z) or -1e9) + (s[5] or 0)
	-- l'avant d'un modèle est -Z : on le tourne vers la caméra
	local place = roblox.CFrame.new(x, y, z) * roblox.CFrame.Angles(0, math.atan2(dx, dz) + math.rad(s[4]), 0)
	for _, p in reserve[s[1]]:GetDescendants() do
		ajouter(p, place)
	end
end
fs.writeDir("build/mondes")
fs.writeFile(`build/mondes/{nom}-{vue}.json`, serde.encode("json", liste))
print(table.concat(c, ","))
