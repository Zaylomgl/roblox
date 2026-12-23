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
local pieces = require("./lib/pieces")

local nom = process.args[1]
local debut = os.clock()
local game, R, nombre = assembler.place(nom)
fs.writeDir("build")
fs.writeFile(`build/{nom}.rbxl`, roblox.serializePlace(game))

if table.find(process.args, "--pieces") then
	local M = game:GetService("Workspace").Monde
	local liste, _, rue = pieces(R.def, M)
	fs.writeDir("build/mondes")
	fs.writeFile(`build/mondes/{nom}-pieces.json`, serde.encode("json", liste))
	fs.writeFile(`build/mondes/{nom}-pieces-peaux.json`, serde.encode("json", peaux.liste(M)))
	fs.writeFile(`build/mondes/{nom}-rue.json`, serde.encode("json", rue))
	fs.writeFile(`build/mondes/{nom}-emprises.txt`, `{M:GetAttribute("Emprises")};{M:GetAttribute("Sentiers")}`)
end
print(
	`✔ build/{nom}.rbxl — {R.def.titre} : {nombre} pièces, {#monde.noms()} mondes connus, {string.format(
		"%.1f",
		os.clock() - debut
	)} s`
)
