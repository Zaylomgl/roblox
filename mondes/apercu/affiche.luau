--[[
	Scène d'une affiche : lune run mondes/apercu/affiche <nom> <icone|miniature>
	Écrit build/mondes/<nom>-<vue>.json : les pièces du monde, plus les personnages placés
	devant l'appareil photo. Affiche la caméra, au format de rendre.mjs (--camera=).

	Un sujet : { modèle, distance devant la caméra, décalage à droite, tour (degrés), hauteur }.
	Tour 0 : il regarde la caméra. « heros », « amie » et « cavalier » (à poser à 3,35 studs, sur un
	cheval) n'existent que sur les affiches ; les autres sont des modèles du jeu.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local assembler = require("../lib/assembler")
local batir = require("../lib/batir")
local monde = require("../lib/monde")
local peaux = require("../lib/peaux")
local pieces = require("../lib/pieces")

local AFFICHES = {
	dinos = {
		miniature = {
			camera = { 28, 6, 640, 0, 14, 480, 58 },
			sujets = {
				{ "selle5", 20, 7, -38 },
				{ "voleur", 12.5, -3, 20 },
				{ "oeuf4", 12.5, -3, 0, 5.8 },
				{ "selle2", 32, -15, 40 },
			},
		},
		icone = {
			camera = { 20, 4, 600, 0, 9, 480, 50 },
			sujets = { { "selle5", 17, 3.6, -28 }, { "voleur", 13, -2.9, 18 }, { "oeuf3", 13, -2.9, 0, 5.8 } },
		},
	},
	mine = {
		miniature = {
			camera = { -99, 6, -434, 196, -42, -486, 58 },
			sujets = { { "apprenti", 13, 6, -24 }, { "heros", 12, -5, 22 } },
		},
		icone = { camera = { -99, 5, -434, 196, -42, -486, 50 }, sujets = { { "apprenti", 9.5, 1, -20 } } },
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
			camera = { 191, 6, -596, 384, -76, -826, 58 },
			sujets = {
				{ "bete", 40, -15, 20 },
				{ "torche", 16, -2.5, 0 },
				{ "campeur1", 19, 1.5, 160 },
				{ "heros", 18, 7, 165 },
			},
		},
		icone = {
			camera = { 191, 5, -596, 384, -84, -826, 50 },
			sujets = { { "bete", 34, -3, 10 }, { "torche", 13, 4, 0 } },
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
			camera = { -157, 6, -1486, 138, 24, -1434, 58 },
			sujets = { { "cheval", 17, 7, -52 }, { "cavalier", 17, 7, -52, 3.35 } },
		},
		icone = {
			camera = { -157, 5, -1486, 138, 24, -1434, 50 },
			sujets = { { "cheval", 16, 1.6, -40 }, { "cavalier", 16, 1.6, -40, 3.35 } },
		},
	},
	canyon = {
		miniature = {
			camera = { -520, 6, 660, -590, 40, 900, 60 },
			sujets = { { "cheval", 15, -5.5, 48 }, { "cavalier", 15, -5.5, 48, 3.35 } },
		},
		icone = {
			camera = { -520, 5, 660, -590, 40, 900, 50 },
			sujets = { { "cheval", 17, -1.4, 44 }, { "cavalier", 17, -1.4, 44, 3.35 } },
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
			camera = { 489, 6, 753, 296, 24, 983, 58 },
			sujets = { { "cheval", 18, -9, 46 }, { "cavalier", 18, -9, 46, 3.35 } },
		},
		icone = {
			camera = { 489, 5, 753, 296, 24, 983, 50 },
			sujets = { { "cheval", 17, -1.6, 44 }, { "cavalier", 17, -1.6, 44, 3.35 } },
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

-- Un explorateur debout qui salue, le même à cheval, le même qui s'enfuit avec un œuf, et une amie :
-- écharpe et sac, pour qu'on les reconnaisse même en tout petit.
for nom_, c in
	{
		heros = { pose = "salut", haut = { 214, 84, 52 }, cheveux = { 92, 54, 32 }, echarpe = { 250, 206, 78 } },
		cavalier = { pose = "cheval", haut = { 214, 84, 52 }, cheveux = { 92, 54, 32 }, echarpe = { 250, 206, 78 } },
		voleur = { pose = "porte", haut = { 214, 84, 52 }, cheveux = { 92, 54, 32 }, echarpe = { 250, 206, 78 } },
		amie = {
			pose = "salut",
			coiffure = 2,
			carrure = 0.9,
			haut = { 66, 142, 196 },
			cheveux = { 226, 178, 84 },
			echarpe = { 246, 240, 226 },
		},
	}
do
	batir.dans(reserve)
	c.peau, c.bas = { 224, 176, 140 }, { 54, 66, 96 }
	batir.dans(batir.personnage(nom_, roblox.CFrame.new(), c))
	batir.piece({ 1.25, 1.5, 0.6 }, roblox.CFrame.new(0, 3.15, 0.68), { 122, 84, 50 }, "Leather")
end

-- Où poser les pieds : l'eau, le terrain, ou la dalle posée dessus (chaussée, trottoir, place).
local function pose(x, z)
	local sol, eau = R.hauteur(x, z), R.niveauEau(x, z)
	if eau and eau > sol then
		return eau
	end
	local y = sol
	for _, p in M:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide and p.Size.Y < 1.5 and p.CFrame.UpVector.Y > 0.99 then
			local o = p.CFrame:PointToObjectSpace(roblox.Vector3.new(x, p.CFrame.Y, z))
			local dessus = p.CFrame.Y + p.Size.Y / 2
			if math.abs(o.X) < p.Size.X / 2 and math.abs(o.Z) < p.Size.Z / 2 and dessus < sol + 1.5 then
				y = math.max(y, dessus)
			end
		end
	end
	return y
end

local liste, ajouter = pieces(R.def, M)
local chairs = peaux.liste(M)
local c = affiche.camera
local dx, dz = c[4] - c[1], c[6] - c[3]
local n = math.sqrt(dx * dx + dz * dz)
dx, dz = dx / n, dz / n
for _, s in affiche.sujets do
	local x, z = c[1] + dx * s[2] - dz * s[3], c[3] + dz * s[2] + dx * s[3]
	local y = pose(x, z) + (s[5] or 0)
	-- l'avant d'un modèle est -Z : on le tourne vers la caméra
	local place = roblox.CFrame.new(x, y, z) * roblox.CFrame.Angles(0, math.atan2(dx, dz) + math.rad(s[4]), 0)
	for _, p in reserve[s[1]]:GetDescendants() do
		ajouter(p, place)
	end
	for _, q in peaux.liste(reserve[s[1]], place) do
		table.insert(chairs, q)
	end
end
fs.writeDir("build/mondes")
fs.writeFile(`build/mondes/{nom}-{vue}.json`, serde.encode("json", liste))
fs.writeFile(`build/mondes/{nom}-{vue}-peaux.json`, serde.encode("json", chairs))
print(table.concat(c, ","))
