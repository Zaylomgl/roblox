--[[
	Propose les quatre plus belles photos d'un monde : lune run mondes/cadrer <nom>
	Affiche une ligne `photos = …` à coller dans sa définition, et la note de chaque cadre. Pour un
	monde écrit à la main, ou retouché : un monde fabriqué a déjà les siennes.
]]

local process = require("@lune/process")

local cadrage = require("./fabrique/cadrage")
local carte = require("./fabrique/carte")
local composer = require("./fabrique/composer")
local monde = require("./lib/monde")
local voyage = require("./lib/voyage")

local nom = process.args[1]
assert(nom, "usage : lune run mondes/cadrer <nom>")
local def = monde.definition(nom)
local R = monde.Relief.nouveau(def)
local mode = if table.find(composer.MODES, def.mode) then composer.mode(def.mode) else {}
local portes = {}
for _, course in monde.Parcours.courses(R) do
	table.insert(portes, course.portes[1])
end
local cadres = cadrage.choisir(R, carte.nouvelle(R), cadrage.soleil(def.lumiere), portes, {
	vedettes = mode.vedettes,
	cables = voyage.chercherTyros(R, def.tyroliennes),
	ras = mode.ras,
	cote = 1,
})
local photos = {}
for _, k in cadres do
	table.insert(photos, `\{ photo = \{ {table.concat(k.cadre, ", ")} } }`)
	print(`{k.lieu} : note {string.format("%.2f", k.note)}`)
end
print(`photos = \{ {table.concat(photos, ", ")} },`)
