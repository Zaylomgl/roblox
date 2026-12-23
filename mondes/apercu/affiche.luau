--[[
	Scène d'une affiche : lune run mondes/apercu/affiche <nom> <icone|miniature>
	Écrit build/mondes/<nom>-<vue>.json : les pièces du monde, plus les personnages placés
	devant l'appareil photo. Affiche la caméra, au format de rendre.mjs (--camera=).

	Un sujet : { modèle, distance devant la caméra, décalage à droite, tour (degrés), hauteur }.
	Tour 0 : il regarde la caméra. « heros » est un explorateur, les autres sont des modèles du jeu.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local assembler = require("../lib/assembler")
local batir = require("../lib/batir")
local monde = require("../lib/monde")
local peaux = require("../lib/peaux")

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
			camera = { 20, 6, 562, -10, 16, 440, 58 },
			sujets = { { "apprenti", 13, 5, -24 }, { "heros", 12, -3, 22 }, { "marchand", 28, -13, 24 } },
		},
		icone = { camera = { 14, 3.4, 545, 0, 8, 440, 48 }, sujets = { { "apprenti", 8.5, 0.6, -20 } } },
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
			camera = { 22, 4, 26, -40, 24, -60, 58 },
			sujets = { { "bete", 25, 3, 0 }, { "torche", 12, -4, 0 } },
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
			sujets = { { "cheval", 15, 5, -52 }, { "heros", 15, 5, -52, 3.6 } },
		},
		icone = {
			camera = { 712, 5, 150, 570, 60, -300, 50 },
			sujets = { { "cheval", 13, 0.6, -40 }, { "heros", 13, 0.6, -40, 3.6 } },
		},
	},
	canyon = {
		miniature = {
			camera = { -520, 6, 660, -590, 40, 900, 60 },
			sujets = { { "cheval", 15, -5.5, 48 }, { "heros", 15, -5.5, 48, 3.6 } },
		},
		icone = {
			camera = { -520, 5, 660, -590, 40, 900, 50 },
			sujets = { { "cheval", 17, -1.4, 44 }, { "heros", 17, -1.4, 44, 3.6 } },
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
			sujets = { { "cheval", 17, 6, -46 }, { "heros", 17, 6, -46, 3.6 } },
		},
		icone = {
			camera = { 420, 5, 20, -120, 22, 330, 50 },
			sujets = { { "cheval", 17, 1.4, -44 }, { "heros", 17, 1.4, -44, 3.6 } },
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
local affiche = AFFICHES[nom][vue]
local game, R = assembler.place(nom)
local M = game:GetService("Workspace").Monde
local reserve = game:GetService("ServerStorage").Montures

batir.dans(reserve)
batir.personnage("heros", roblox.CFrame.new(), {
	peau = { 224, 176, 140 },
	cheveux = { 92, 54, 32 },
	haut = { 214, 84, 52 },
	bas = { 54, 66, 96 },
	echarpe = { 250, 206, 78 },
})
-- écharpe et sac : on le reconnaît même en tout petit
local sac = roblox.Instance.new("Model")
sac.Name = "Sac"
sac.Parent = reserve.heros
batir.dans(sac)
batir.piece({ 1.25, 1.5, 0.6 }, roblox.CFrame.new(0, 3.15, 0.68), { 122, 84, 50 }, "Leather")

local remplacees, caches = monde.remplacees(R.def), {}
for _, a in M.Arbres:GetChildren() do
	if remplacees[a.Name] then
		for _, p in a:GetChildren() do
			caches[p] = true
		end
	end
end
for _, p in M.Bords:GetChildren() do
	caches[p] = next(remplacees) ~= nil
end
for _, a in M:GetDescendants() do -- arbres de rue
	if a:IsA("Model") and remplacees[a:GetAttribute("Espece") or ""] then
		for _, p in a:GetDescendants() do
			caches[p] = true
		end
	end
end

local liste, chairs = {}, peaux.liste(M)
local function ajouter(p, place)
	if not p:IsA("BasePart") or p.Transparency >= 0.97 or caches[p] or p:GetAttribute("Chair") then
		return
	end
	local forme = if p.ClassName == "WedgePart"
		then "Wedge"
		elseif p.ClassName == "CornerWedgePart" then "CornerWedge"
		elseif p:IsA("Part") then p.Shape.Name
		else "Block"
	table.insert(liste, {
		f = forme,
		s = { p.Size.X, p.Size.Y, p.Size.Z },
		c = { (place * p.CFrame):GetComponents() },
		k = { math.round(p.Color.R * 255), math.round(p.Color.G * 255), math.round(p.Color.B * 255) },
		m = p.Material.Name,
		t = p.Transparency,
	})
end
for _, p in M:GetDescendants() do
	ajouter(p, roblox.CFrame.new())
end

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
	for _, q in peaux.liste(reserve[s[1]], place) do
		table.insert(chairs, q)
	end
end
fs.writeDir("build/mondes")
fs.writeFile(`build/mondes/{nom}-{vue}.json`, serde.encode("json", liste))
fs.writeFile(`build/mondes/{nom}-{vue}-peaux.json`, serde.encode("json", chairs))
print(table.concat(c, ","))
