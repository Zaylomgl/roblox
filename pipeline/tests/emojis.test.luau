--[[
	Émojis que le vrai Roblox sait dessiner. Essai du 23/12/2026 : l'oie (Unicode 15) sort en carré
	vide, et la pièce (Unicode 13) en blanc devant le compteur d'argent. Rien de plus récent
	qu'Unicode 12 ne doit donc être écrit dans un jeu.
]]

local fs = require("@lune/fs")

local TROP_RECENTS = { -- d'après https://unicode.org/Public/emoji/ : versions 13 et suivantes
	{ 0x1F6D6, 0x1F6DF },
	{ 0x1F6FB, 0x1F6FF },
	{ 0x1F7F0, 0x1F7F0 },
	{ 0x1F90C, 0x1F90C },
	{ 0x1F972, 0x1F972 },
	{ 0x1F977, 0x1F979 },
	{ 0x1F9A3, 0x1F9A4 },
	{ 0x1F9AB, 0x1F9AD },
	{ 0x1F9CB, 0x1F9CC },
	{ 0x1FA74, 0x1FA77 },
	{ 0x1FA7B, 0x1FA7F },
	{ 0x1FA83, 0x1FA8F },
	{ 0x1FA96, 0x1FAFF },
}

local function recent(code: number): boolean
	for _, plage in TROP_RECENTS do
		if code >= plage[1] and code <= plage[2] then
			return true
		end
	end
	return false
end

local function parcourir(dossier: string, f: (string) -> ())
	for _, nom in fs.readDir(dossier) do
		local chemin = `{dossier}/{nom}`
		if fs.isDir(chemin) then
			parcourir(chemin, f)
		elseif string.find(nom, "%.luau?$") then
			f(chemin)
		end
	end
end

local M = {}

M["émojis : aucun plus récent que ce que Roblox affiche"] = function(t)
	local fautes, lus = {}, 0
	for _, dossier in
		{ "mondes/moteur", "mondes/lib", "mondes/fabrique", "mondes/definitions", "maps", "src", "fabrique" }
	do
		parcourir(dossier, function(chemin)
			lus += 1
			for _, code in utf8.codes(fs.readFile(chemin)) do
				if recent(code) then
					table.insert(fautes, `{chemin} : {utf8.char(code)}`)
				end
			end
		end)
	end
	t.vrai(lus > 60)
	if #fautes > 0 then
		error(table.concat(fautes, "\n"))
	end
end

return M
