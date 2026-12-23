--[[ Les scripts n'utilisent que ce qui existe dans Roblox, et le contrôle sait repérer une faute. ]]

local fs = require("@lune/fs")

local conformite = require("../lib/conformite")

local M = {}

M["tous les scripts du jeu : noms et nombre de valeurs conformes à Roblox"] = function(t)
	local fautes, nombre = conformite.tout()
	t.vrai(nombre > 60)
	if #fautes > 0 then
		error(table.concat(fautes, "\n"))
	end
end

M["une faute est repérée, à la bonne ligne"] = function(t)
	local function cas(source, mot)
		local f = conformite.fautes("local a = 1\n" .. source, {})
		t.egal(#f, 1)
		t.vrai(string.find(f[1], mot, 1, true) ~= nil and string.sub(f[1], 1, 1) == "2")
	end
	cas("part:Detruire()", "Detruire n'existe pas")
	cas("joueur:LoadCharacter()", "abandonnée")
	cas("part:GetAttribute()", "0 valeurs au lieu de 1")
	cas("p.Material = Enum.Material.Bois", "Enum.Material.Bois n'existe pas")
	cas("p.Material = Enum.Matiere.Wood", "Enum.Matiere n'existe pas")
	cas("p.Touche:Connect(f)", "Touche n'existe pas")
	cas("p.AbsoluteSize = v", "ne se modifie pas")
	t.egal(#conformite.fautes('-- part:Detruire()\nlocal t = part:GetAttribute("a, b")\nlocal n = ("x"):rep(3)', {}), 0)
end

M["formes 3D : jamais deux dessins sous le même nom, le second remplacerait le premier"] = function(t)
	local ou, n = {}, 0
	for _, fichier in fs.readDir("mondes/moteur") do
		local source = if string.find(fichier, "%.luau$") then fs.readFile(`mondes/moteur/{fichier}`) else ""
		if string.find(source, "return function(Chair)", 1, true) or fichier == "Chair.luau" then
			for _, motif in { '\n%s*ajouter%("(%w+)"', '\n%s*genre%("(%w+)"', "\nfunction GENRES%.(%w+)%(" } do
				for nom in string.gmatch(source, motif) do
					assert(not ou[nom], `« {nom} » est dessiné dans {ou[nom]} et dans {fichier}`)
					ou[nom] = fichier
					n += 1
				end
			end
		end
	end
	t.vrai(n > 80)
end

return M
