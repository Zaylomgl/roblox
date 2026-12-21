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

local nom = process.args[1]
local debut = os.clock()
local game, R, nombre = assembler.place(nom)
fs.writeDir("build")
fs.writeFile(`build/{nom}.rbxl`, roblox.serializePlace(game))

if table.find(process.args, "--pieces") then
	local liste = {}
	for _, p in game:GetService("Workspace").Monde:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.97 then
			local forme = if p.ClassName == "WedgePart" then "Wedge" else p.Shape.Name
			table.insert(liste, {
				f = forme,
				s = { p.Size.X, p.Size.Y, p.Size.Z },
				c = { p.CFrame:GetComponents() },
				k = { math.round(p.Color.R * 255), math.round(p.Color.G * 255), math.round(p.Color.B * 255) },
				m = p.Material.Name,
				t = p.Transparency,
			})
		end
	end
	fs.writeDir("build/mondes")
	fs.writeFile(`build/mondes/{nom}-pieces.json`, serde.encode("json", liste))
end
print(
	`✔ build/{nom}.rbxl — {R.def.titre} : {nombre} pièces, {#monde.noms()} mondes connus, {string.format(
		"%.1f",
		os.clock() - debut
	)} s`
)
