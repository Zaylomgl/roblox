--[[
	Construit un monde : lune run mondes/construire <nom> [--pieces]
	→ build/<nom>.rbxl, à ouvrir dans Roblox Studio.

	Le fichier contient les constructions, les réglages de lumière et les scripts. Le relief,
	lui, est calculé par le serveur au démarrage (moteur/Relief.luau) : dans Studio, il
	n'apparaît donc qu'après avoir cliqué sur « Play ».
	`--pieces` écrit aussi build/mondes/<nom>-pieces.json, pour l'aperçu.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local assembler = require("./lib/assembler")
local monde = require("./lib/monde")
local peaux = require("./lib/peaux")

local nom = process.args[1]
local debut = os.clock()
local game, R, nombre = assembler.place(nom)
fs.writeDir("build")
fs.writeFile(`build/{nom}.rbxl`, roblox.serializePlace(game))

if table.find(process.args, "--pieces") then
	local liste = {}
	local M = game:GetService("Workspace").Monde
	-- arbres et rochers de secours : l'aperçu montre les modèles 3D qui les remplacent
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
	local rue = {} -- arbres de rue : leur emplacement, pour y dessiner le vrai modèle
	for _, a in M:GetDescendants() do
		local espece = a:IsA("Model") and a:GetAttribute("Espece")
		if espece and remplacees[espece] then
			local pied = a:GetAttribute("Pied")
			table.insert(rue, { espece, pied.X, pied.Y, pied.Z })
			for _, p in a:GetDescendants() do
				caches[p] = true
			end
		end
	end
	for _, p in M:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.97 and not caches[p] and not p:GetAttribute("Chair") then
			local forme = if p.ClassName == "WedgePart"
				then "Wedge"
				elseif p.ClassName == "CornerWedgePart" then "CornerWedge"
				elseif p:IsA("Part") then p.Shape.Name
				else "Block"
			table.insert(liste, {
				f = forme,
				s = { p.Size.X, p.Size.Y, p.Size.Z },
				c = { p.CFrame:GetComponents() },
				k = { math.round(p.Color.R * 255), math.round(p.Color.G * 255), math.round(p.Color.B * 255) },
				m = p.Material.Name,
				t = p.Transparency,
				x = if p.CanCollide then nil else true, -- on passe au travers
			})
		end
	end
	fs.writeDir("build/mondes")
	fs.writeFile(`build/mondes/{nom}-pieces.json`, serde.encode("json", liste))
	fs.writeFile(`build/mondes/{nom}-pieces-peaux.json`, serde.encode("json", peaux.liste(M)))
	fs.writeFile(`build/mondes/{nom}-rue.json`, serde.encode("json", rue))
	fs.writeFile(`build/mondes/{nom}-emprises.txt`, M:GetAttribute("Emprises"))
end
print(
	`✔ build/{nom}.rbxl — {R.def.titre} : {nombre} pièces, {#monde.noms()} mondes connus, {string.format(
		"%.1f",
		os.clock() - debut
	)} s`
)
