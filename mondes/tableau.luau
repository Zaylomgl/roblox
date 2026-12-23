-- Rassemble l'état des dix mondes pour le tableau de bord : lune run mondes/tableau → build/tableau.json
local fs = require("@lune/fs")
local serde = require("@lune/serde")

local monde = require("./lib/monde")
local Rythme = require("./lib/rythme")
local Contenu = require("./moteur/Contenu")

local r = {}
for _, nom in monde.noms() do
	local def = require(`./definitions/{nom}`)
	local rapport = `reports/{nom}.md`
	local texte = if fs.isFile(rapport) then fs.readFile(rapport) else ""
	local etapes = {}
	for k, e in Contenu.guide(def.mode) do
		etapes[k] = e.fr
	end
	local rythme = nil
	if table.find(Rythme.MONDES, nom) then
		local j = Rythme.jouer(nom, 6)
		rythme = {
			achat = math.ceil(j.achats[1].t / 60),
			renaissance = math.floor(j.renaissances[1] / 60 + 0.5),
		}
	end
	table.insert(r, {
		cle = nom,
		mode = def.mode,
		titre = def.titre,
		pieces = tonumber(string.match(texte, "| Pièces | (%d+)")),
		erreurs = tonumber(string.match(texte, "(%d+) erreur")),
		lieux = #def.lieux,
		etapes = etapes,
		rythme = rythme,
	})
end
fs.writeFile("build/tableau.json", serde.encode("json", r))
print(`✔ {#r} mondes dans build/tableau.json`)
