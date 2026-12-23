--[[
	Demande par mode de jeu, d'après les classements Roblox enregistrés dans recherche/donnees/
	(`python3 recherche/niche.py` en ajoute un) : combien de jeux « En pleine ascension » portent
	dans leur nom un mot du mode (`mots`, en tête de chaque modes/<mode>.luau).

	Ce que ce chiffre dit : dans quelles idées des jeux récents percent en ce moment. Ce qu'il ne dit
	pas : qu'un nouveau monde de ce mode attirera des joueurs, ni ce qu'il gagnera.
]]

local fs = require("@lune/fs")
local serde = require("@lune/serde")

local D = {}

D.JOURS = 30 -- on ne garde que les classements du dernier mois connu
-- Un mode ne prend jamais plus de deux mondes sur cinq, ni moins d'un sur quatorze : la série reste
-- variée, et une mode qui passe ne laisse pas tout le catalogue sur la même idée.
D.MIN, D.MAX = 0.07, 0.4

local function jour(fichier: string): number?
	local a, m, j = string.match(fichier, "^(%d%d%d%d)-(%d%d)-(%d%d)T")
	return if a
		then os.time({ year = tonumber(a) :: number, month = tonumber(m) :: number, day = tonumber(j) :: number }) / 86400
		else nil
end

-- Les jeux en ascension : { jeux = { [identifiant] = { nom, joueurs } }, releves, debut, fin }.
function D.lire(dossier: string?)
	local ou = dossier or "recherche/donnees"
	local fichiers = {}
	for _, f in if fs.isDir(ou) then fs.readDir(ou) else {} do
		if jour(f) then
			table.insert(fichiers, f)
		end
	end
	table.sort(fichiers)
	local r = { jeux = {}, releves = 0, debut = nil :: string?, fin = nil :: string? }
	local dernier = fichiers[#fichiers]
	for _, f in fichiers do
		if (jour(dernier) :: number) - (jour(f) :: number) <= D.JOURS then
			r.releves += 1
			r.debut, r.fin = r.debut or string.sub(f, 1, 10), string.sub(f, 1, 10)
			for _, classements in serde.decode("json", fs.readFile(`{ou}/{f}`)).appareils do
				for _, j in classements["up-and-coming"] or {} do
					local avant = r.jeux[j.universeId]
					if not j.sponsorise then -- une place achetée ne dit rien de la demande
						r.jeux[j.universeId] =
							{ nom = j.nom, joueurs = math.max(j.joueurs, if avant then avant.joueurs else 0) }
					end
				end
			end
		end
	end
	return r
end

-- `mots` : { [mode] = { mot, … } }. Rend { [mode] = { nombre, exemples } }, les plus joués d'abord.
function D.mesurer(jeux, mots: { [string]: { string } })
	local r = {}
	for mode, liste in mots do
		local trouves = {}
		for _, j in jeux do
			for mot in string.gmatch(string.lower(j.nom), "%a+") do
				if table.find(liste, mot) then
					table.insert(trouves, j)
					break
				end
			end
		end
		table.sort(trouves, function(a, b)
			return if a.joueurs == b.joueurs then a.nom < b.nom else a.joueurs > b.joueurs
		end)
		local exemples = {}
		for k = 1, math.min(3, #trouves) do
			exemples[k] = trouves[k].nom
		end
		r[mode] = { nombre = #trouves, exemples = exemples }
	end
	return r
end

function D.compter(n: number): string
	return if n == 0 then "aucun jeu" elseif n == 1 then "1 jeu" else `{n} jeux`
end

-- Part de chaque mode dans la série : D.MIN pour chacun, le reste selon la demande, D.MAX au plus.
function D.parts(mesures): { [string]: number }
	local ordre, total = {}, 0
	for mode, m in mesures do
		table.insert(ordre, mode)
		total += 1 + m.nombre
	end
	table.sort(ordre, function(a, b)
		local x, y = mesures[a].nombre, mesures[b].nombre
		return if x == y then a < b else x > y
	end)
	local r, reste = {}, 1 - D.MIN * #ordre
	for _, mode in ordre do -- du plus demandé au moins demandé : ce qui dépasse va aux suivants
		local poids = 1 + mesures[mode].nombre
		local plus = math.min(D.MAX - D.MIN, reste * poids / total)
		r[mode] = D.MIN + plus
		reste -= plus
		total -= poids
	end
	return r
end

return D
