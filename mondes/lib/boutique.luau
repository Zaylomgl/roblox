--[[
	Configuration du noyau pour un monde : sa monnaie, ses articles (moteur/Boutique.luau), sa
	récompense du jour. Écrite dans la place par assembler.luau, lue par pipeline/configuration.
]]

local fs = require("@lune/fs")
local serde = require("@lune/serde")

local Commune = require("../../src/ReplicatedStorage/Partage/Configuration")
local monde = require("./monde")

local B = {}

B.Boutique = monde.module("mondes/moteur/Boutique.luau")
B.Contenu = monde.module("mondes/moteur/Contenu.luau")

-- Les jeux qui ont leur page Roblox : { [nom] = { placeId, boutique, badges } }.
local function pages()
	return serde.decode("json", fs.readFile("pipeline/experience.json")).jeux or {}
end

-- Identifiants Roblox des articles d'un monde : { [clé] = id }, vides tant qu'il n'a pas sa page.
function B.identifiants(nom: string): { [string]: number }
	local propre = pages()[nom]
	return propre and propre.boutique or {}
end

-- Les autres mondes que l'on peut proposer à un joueur : ceux qui ont leur page Roblox.
function B.autres(nom: string, jeux)
	local r = {}
	for _, autre in monde.noms() do
		local page = jeux[autre]
		if autre ~= nom and page and (page.placeId or 0) ~= 0 then
			local def = monde.definition(autre)
			local g = { en = B.Contenu.guide(def.mode)[2].en, fr = B.Contenu.guide(def.mode)[2].fr }
			table.insert(r, { placeId = page.placeId, titre = def.titre, emoji = def.emoji, fr = g.fr, en = g.en })
		end
	end
	return r
end

-- `ids` et `jeux` remplacent ce que contient pipeline/experience.json (tests).
function B.configuration(def, ids: { [string]: number }?, jeux)
	local articles = B.Boutique.articles(def, monde.mode(def.mode))
	local numeros = ids or B.identifiants(def.nom)
	local publies = jeux or pages()
	for _, liste in { articles.PASSES, articles.PRODUITS } do
		for _, a in liste do
			a.id = numeros[a.cle] or 0 -- à 0 : ni montré, ni vendable
		end
	end
	return {
		-- Un magasin par monde : deux mondes de la même expérience, ou un essai sur la page d'un
		-- autre jeu, ne mélangent jamais leurs sauvegardes.
		NOM_DATASTORE = `Monde_{def.nom}_v1`,
		PREFIXE_CLE = Commune.PREFIXE_CLE,
		MONNAIE = { nom = def.monnaie.nom, nomEn = def.monnaie.nomEn, icone = def.monnaie.icone },
		RECOMPENSES_QUOTIDIENNES = articles.RECOMPENSES_QUOTIDIENNES,
		SAUVEGARDE_AUTO_SECONDES = Commune.SAUVEGARDE_AUTO_SECONDES,
		INTERFACE_COMPACTE = true, -- compteur et boutons sur une ligne : la place est à l'écran du monde
		PASSES = articles.PASSES,
		PRODUITS = articles.PRODUITS,
		BADGES = publies[def.nom] and publies[def.nom].badges or {},
		MONDES = B.autres(def.nom, publies),
	}
end

-- Identifiants fictifs : tous les articles d'un monde sont en vente, pour les tests.
function B.fictifs(nom: string): { [string]: number }
	local ids, n = {}, 5000
	local c = B.configuration(monde.definition(nom), {})
	for _, liste in { c.PASSES, c.PRODUITS } do
		for _, a in liste do
			n += 1
			ids[a.cle] = n
		end
	end
	return ids
end

-- Écrit une valeur en Luau, clés triées : le même contenu donne toujours le même texte.
local function ecrire(v, marge: string): string
	if type(v) == "string" then
		return string.format("%q", v)
	elseif type(v) ~= "table" then
		return tostring(v)
	end
	local lignes, dedans = {}, marge .. "\t"
	if #v > 0 then
		for _, x in ipairs(v) do
			table.insert(lignes, `{dedans}{ecrire(x, dedans)},`)
		end
	else
		local cles = {}
		for cle in v do
			table.insert(cles, cle)
		end
		table.sort(cles)
		for _, cle in cles do
			table.insert(lignes, `{dedans}{cle} = {ecrire(v[cle], dedans)},`)
		end
	end
	return `\{\n{table.concat(lignes, "\n")}\n{marge}}`
end
B.ecrire = ecrire

function B.source(def, ids: { [string]: number }?, jeux): string
	return "-- Écrit par mondes/lib/boutique.luau : ne pas modifier ici.\nreturn "
		.. ecrire(B.configuration(def, ids, jeux), "")
		.. "\n"
end

return B
