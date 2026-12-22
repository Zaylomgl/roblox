-- Écrit mondes/lancement/<nom>.md, la fiche de chaque page Roblox : lune run mondes/fiches
local fs = require("@lune/fs")

local lancement = require("./lib/lancement")
local monde = require("./lib/monde")

fs.writeDir("mondes/lancement")
for _, nom in monde.noms() do
	fs.writeFile(`mondes/lancement/{nom}.md`, lancement.fiche(nom))
end
print(`✔ {#monde.noms()} fiches dans mondes/lancement/`)
