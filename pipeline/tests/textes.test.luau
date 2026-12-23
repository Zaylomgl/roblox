--[[
	Textes des mondes : chaque phrase montrée au joueur existe en français ET en anglais, sans
	oubli ni version recopiée, et reste assez courte pour un téléphone. Lecture du code source.
]]

local fs = require("@lune/fs")

local M = {}

local DOSSIERS =
	{ "mondes/moteur/", "mondes/moteur/Modes/", "mondes/moteur/Systemes/", "mondes/definitions/", "mondes/lib/" }
local NOTE_MAX, TITRE_MAX = 96, 60 -- lettres ; une note tient sur deux lignes de téléphone

-- Position du guillemet qui ferme le texte commencé en `i` ; les `{…}` peuvent contenir d'autres textes.
local function finTexte(source: string, i: number): number
	local c, j, creux = string.sub(source, i, i), i + 1, 0
	while j <= #source do
		local d = string.sub(source, j, j)
		if d == "\\" then
			j += 1
		elseif creux > 0 and (d == '"' or d == "`" or d == "'") then
			j = finTexte(source, j)
		elseif c == "`" and d == "{" then
			creux += 1
		elseif creux > 0 and d == "}" then
			creux -= 1
		elseif creux == 0 and d == c then
			return j
		end
		j += 1
	end
	error(`texte jamais fermé vers « {string.sub(source, i, i + 40)} »`)
end

-- Mots de Luau : { genre = "texte"|"mot"|"signe", v, ligne }. Les commentaires sont sautés.
local function decouper(source: string)
	local r, i, ligne = {}, 1, 1
	while i <= #source do
		local c = string.sub(source, i, i)
		if c == "\n" then
			ligne += 1
			i += 1
		elseif string.match(c, "%s") then
			i += 1
		elseif string.sub(source, i, i + 1) == "--" then
			local fin = if string.sub(source, i, i + 3) == "--[["
				then select(2, string.find(source, "]]", i, true))
				else (string.find(source, "\n", i, true) or #source + 1) - 1
			ligne += select(2, string.gsub(string.sub(source, i, fin), "\n", ""))
			i = fin + 1
		elseif string.sub(source, i, i + 1) == "[[" then
			local fin = select(2, string.find(source, "]]", i, true)) :: number
			ligne += select(2, string.gsub(string.sub(source, i, fin), "\n", ""))
			i = fin + 1
		elseif c == '"' or c == "'" or c == "`" then
			local j = finTexte(source, i)
			table.insert(r, { genre = "texte", v = string.sub(source, i + 1, j - 1), ligne = ligne })
			i = j + 1
		else
			local mot = string.match(source, "^[%w_]+", i) or c
			table.insert(
				r,
				{ genre = if #mot > 1 or string.match(mot, "%w") then "mot" else "signe", v = mot, ligne = ligne }
			)
			i += #mot
		end
	end
	return r
end

-- Retire les parties calculées : il reste les mots écrits.
local function mots(v: string): string
	return (string.gsub(v, "%b{}", ""))
end
local function lettres(v: string): number
	return utf8.len(v) or #v
end

-- Paires français / anglais du code : `dire(a, b)`, `noter(x, a, b)`, `fr = a, en = b`, `xFr = a, xEn = b`.
local function paires(jetons)
	local r = {}
	for k, j in jetons do
		local function a(n)
			return jetons[k + n]
		end
		if
			j.genre == "mot"
			and (j.v == "dire" or j.v == "noterIci")
			and a(1)
			and a(1).v == "("
			and a(2).genre == "texte"
			and a(3).v == ","
		then
			table.insert(r, { fr = a(2), en = a(4), genre = "ecran" })
		elseif j.v == "noter" and a(1) and a(1).v == "(" then
			local n = 2
			while a(n) and a(n).v ~= "," and n < 12 do
				n += 1
			end
			if a(n + 1) and a(n + 1).genre == "texte" and a(n + 2).v == "," then
				table.insert(r, { fr = a(n + 1), en = a(n + 3), genre = "note" })
			end
		elseif j.genre == "mot" and a(1) and a(1).v == "=" and a(2) and a(2).genre == "texte" then
			local base = if j.v == "fr" then "" else string.match(j.v, "^(%l+)Fr$")
			if base and a(3) and a(3).v == "," then
				local voulu = if base == "" then "en" else base .. "En"
				local n = 4 -- la version anglaise suit, parfois après un autre champ court
				if a(-4) and a(-4).v == voulu then -- ou elle précède
					n = -4
				end
				while a(n) and a(n).v ~= voulu and n < 12 do
					n += 1
				end
				local ok = a(n) and a(n).v == voulu and a(n + 1).v == "="
				table.insert(r, { fr = a(2), en = if ok then a(n + 2) else nil, genre = "champ" })
			end
		end
	end
	return r
end

local FRANCAIS =
	{ " le ", " la ", " les ", " des ", " une ", " pour ", " avec ", " ton ", " ta ", " tes ", " est ", " dans " }

M["chaque texte a sa version anglaise, différente et assez courte"] = function(t)
	local fautes, vues = {}, 0
	for _, dossier in DOSSIERS do
		for _, fichier in fs.readDir(dossier) do
			if string.find(fichier, "%.luau$") then
				for _, p in paires(decouper(fs.readFile(dossier .. fichier))) do
					vues += 1
					local function faute(quoi)
						table.insert(fautes, `{fichier}:{p.fr.ligne} {quoi} : « {string.sub(p.fr.v, 1, 70)} »`)
					end
					if not p.en then
						faute("sans version anglaise")
					elseif p.en.genre == "texte" then
						local fr, en = mots(p.fr.v), mots(p.en.v)
						if string.match(fr, "%a") and not string.match(p.en.v, "%a") then
							faute("version anglaise vide")
						end
						local bas = " " .. string.lower(en) .. " "
						for _, m in FRANCAIS do
							if string.find(bas, m, 1, true) then
								faute(`mot français « {m} » dans l'anglais`)
							end
						end
						if fr == en and select(2, string.gsub(fr, "%a+", "")) >= 3 then
							faute("anglais recopié du français")
						end
						local max = if p.genre == "note" then NOTE_MAX else math.huge
						if lettres(fr) > max or lettres(en) > max then
							faute(`trop long ({math.max(lettres(fr), lettres(en))} lettres)`)
						end
					end
				end
			end
		end
	end
	t.vrai(vues > 450) -- le lecteur trouve bien les textes
	if #fautes > 0 then
		error(`{#fautes} texte(s) à revoir\n` .. table.concat(fautes, "\n"))
	end
end

M["missions, premiers pas et succès : phrases complètes dans les deux langues"] = function(t)
	local Contenu = require("../../mondes/moteur/Contenu")
	for _, mode in { "exploration", "peche", "mine", "oeufs", "nuits", "ville", "jardin", "refuge" } do
		local listes = { Contenu.guide(mode), Contenu.missions(mode, 3), { Contenu.semaine(mode, 2) } }
		for jour = 0, 30 do
			table.insert(listes, Contenu.missions(mode, jour))
			table.insert(listes, { Contenu.semaine(mode, jour) })
		end
		for _, liste in listes do
			for _, m in liste do
				t.vrai(#m.fr > 3 and #m.en > 3 and m.fr ~= m.en)
				t.faux(string.find(m.fr .. m.en, "%", 1, true) ~= nil) -- quantité bien écrite
				t.vrai(lettres(m.fr) <= TITRE_MAX and lettres(m.en) <= TITRE_MAX)
			end
		end
		for _, s in Contenu.succes(mode) do
			t.vrai(#s.fr > 1 and #s.en > 1 and #s.detailFr > 3 and #s.detailEn > 3)
			for k = 2, #s.paliers do
				t.vrai(s.paliers[k] > s.paliers[k - 1])
			end
		end
	end
end

return M
