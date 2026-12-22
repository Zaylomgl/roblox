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
local pieces = require("./lib/pieces")

local nom = process.args[1]
local debut = os.clock()
local game, R, nombre = assembler.place(nom)
fs.writeDir("build")
fs.writeFile(`build/{nom}.rbxl`, roblox.serializePlace(game))

if table.find(process.args, "--pieces") then
	fs.writeDir("build/mondes")
	fs.writeFile(
		`build/mondes/{nom}-pieces.json`,
		serde.encode("json", (pieces(R.def, game:GetService("Workspace").Monde)))
	)
end
print(
	`✔ build/{nom}.rbxl — {R.def.titre} : {nombre} pièces, {#monde.noms()} mondes connus, {string.format(
		"%.1f",
		os.clock() - debut
	)} s`
)
