-- Pages Roblox des mondes : textes dans les deux langues, à la bonne taille, sans fausse promesse, et à jour.
local fs = require("@lune/fs")

local lancement = require("../../mondes/lib/lancement")
local monde = require("../../mondes/lib/monde")

local M = {}

-- Taille d'une image, lue dans son en-tête (PNG ou JPEG).
local function taille(chemin)
	local b = buffer.fromstring(fs.readFile(chemin))
	local function n16(p)
		return buffer.readu8(b, p) * 256 + buffer.readu8(b, p + 1)
	end
	if buffer.readu8(b, 0) == 137 then
		return n16(18), n16(22)
	end
	local p = 2
	while p < buffer.len(b) do
		local marque = buffer.readu8(b, p + 1)
		if marque >= 0xC0 and marque <= 0xC2 then
			return n16(p + 7), n16(p + 5)
		end
		p += 2 + n16(p + 2)
	end
	error(`{chemin} : image illisible`)
end

for _, nom in monde.noms() do
	M[`{nom} : page Roblox prête`] = function(t)
		local p = lancement.page(nom)
		t.vrai(utf8.len(p.titre) <= lancement.NOM)
		for _, texte in { p.en, p.fr } do
			t.vrai(utf8.len(texte) <= lancement.DESCRIPTION and utf8.len(texte) > 150)
			t.faux(string.find(texte, "[{}]"))
			for _, mot in { "robux", "free", "gratuit", "http", "best", "meilleur", "n°1" } do
				local trouve = string.find(string.lower(texte), "%f[%w]" .. mot .. "%f[%W]")
				t.faux(trouve and mot)
			end
		end
		t.vrai(p.en ~= p.fr)
		t.vrai(fs.readFile(`mondes/lancement/{nom}.md`) == lancement.fiche(nom)) -- sinon : lune run mondes/fiches
		local l, h = taille(`mondes/affiches/{nom}-icone.png`)
		t.egal(`{l}×{h}`, "512×512")
		l, h = taille(`mondes/affiches/{nom}-miniature.jpg`)
		t.egal(`{l}×{h}`, "1920×1080")
	end
end

return M
