--[[
	Chaque méthode, propriété, événement et énumération de Roblox utilisée par les scripts existe-t-elle
	vraiment ? Un nom faux ne se voit pas à la lecture et arrête le jeu au premier lancement.

	lune run pipeline/test conformite

	Sources : la base de Lune (propriétés, énumérations) et api-roblox.json (méthodes, événements).
	Limite : le type des objets n'est pas suivi. « Le nom existe quelque part dans Roblox » est
	vérifié, « il existe sur cet objet-là » ne l'est pas.
]]

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local API = serde.decode("json", fs.readFile("pipeline/api-roblox.json"))
local base = roblox.getReflectionDatabase()
local evenements, depreciees = {}, {}
for _, n in API.evenements do
	evenements[n] = true
end
for _, n in API.depreciees do
	depreciees[n] = true
end

-- [propriété] = "libre", "lecture" (seulement) ou "interne" (hors de portée des scripts)
local proprietes = {}
for _, classe in base:GetClassNames() do
	for nom, p in base:GetClass(classe).Properties do
		local s = p.Scriptability
		local etat = if s == "ReadWrite"
				or s == "Write"
				or s == "Custom"
			then "libre"
			elseif s == "Read" then "lecture"
			else "interne"
		if proprietes[nom] ~= "libre" and not (proprietes[nom] == "lecture" and etat == "interne") then
			proprietes[nom] = etat
		end
	end
end

-- Écrites par le constructeur, hors du jeu, et protégées par un pcall si le script tourne dans Roblox.
local TOLEREES = { ["fabrique/gabarits/kit.lua"] = "Technology" }

local M = {}

-- Retire commentaires et textes, sans changer les numéros de ligne.
local function nettoyer(source)
	source = string.gsub(source, "%-%-%[%[.-%]%]", function(c)
		return (string.gsub(c, "[^\n]", ""))
	end)
	return (string.gsub(source, "%-%-[^\n]*", ""))
end

-- Nombre d'arguments d'un appel dont la parenthèse s'ouvre juste avant `i` ; nil si une fonction y est écrite.
local function arguments(s, i)
	local n, niveau, vide, guillemet = 0, 0, true, nil
	while i <= #s do
		local c = string.sub(s, i, i)
		if guillemet then
			if c == "\\" then
				i += 1
			elseif c == guillemet then
				guillemet = nil
			end
		elseif c == '"' or c == "'" or c == "`" then
			guillemet, vide = c, false
		elseif c == "(" or c == "[" or c == "{" then
			niveau += 1
			vide = false
		elseif c == ")" or c == "]" or c == "}" then
			if niveau == 0 then
				return if vide then 0 else n + 1
			end
			niveau -= 1
		elseif c == "," and niveau == 0 then
			n += 1
		elseif string.find(c, "%S") then
			vide = false
		end
		if not guillemet and string.sub(s, i, i + 7) == "function" then
			return nil
		end
		i += 1
	end
	return nil
end

local TEXTE = {}
for n in string do
	TEXTE[n] = true
end

-- Fautes d'un script. `maison` : fonctions définies dans le projet.
function M.fautes(source, maison)
	local s, fautes = nettoyer(source), {}
	local function faute(i, mot)
		local _, lignes = string.gsub(string.sub(s, 1, i), "\n", "")
		table.insert(fautes, `{lignes + 1} : {mot}`)
	end
	for i, nom, j in string.gmatch(s, "():([%a_][%w_]*)%(()") do
		local a = API.methodes[nom]
		if maison[nom] or TEXTE[nom] then
			continue
		elseif not a then
			faute(i, `la méthode {nom} n'existe pas`)
		elseif depreciees[nom] then
			faute(i, `la méthode {nom} est abandonnée par Roblox`)
		else
			local n = arguments(s, j)
			if n and (n < a[1] or n > a[2]) then
				faute(i, `{nom} reçoit {n} valeurs au lieu de {a[1]} à {a[2]}`)
			end
		end
	end
	for i, nom in string.gmatch(s, "()%.(%u%l[%w]*)%s*[%+%-%*/%.]*=[^=]") do
		if proprietes[nom] == "lecture" then
			faute(i, `la propriété {nom} ne se modifie pas`)
		elseif proprietes[nom] == "interne" then
			faute(i, `la propriété {nom} est interdite aux scripts`)
		end
	end
	for i, enum, choix in string.gmatch(s, "()Enum%.(%w+)%.(%w+)") do
		local e = base:GetEnum(enum)
		if not e then
			faute(i, `Enum.{enum} n'existe pas`)
		elseif e.Items[choix] == nil and choix ~= "GetEnumItems" and choix ~= "FromName" then
			faute(i, `Enum.{enum}.{choix} n'existe pas`)
		end
	end
	for i, nom, m in string.gmatch(s, "()%.(%u%w*):(%u%l+)%(") do
		if (m == "Connect" or m == "Once") and not evenements[nom] then
			faute(i, `l'événement {nom} n'existe pas`)
		end
	end
	return fautes
end

local function lister(dossier, liste)
	for _, nom in fs.readDir(dossier) do
		local chemin = `{dossier}/{nom}`
		if fs.isDir(chemin) then
			lister(chemin, liste)
		elseif string.find(nom, "%.luau$") or string.find(nom, "%.lua$") then
			table.insert(liste, chemin)
		end
	end
	return liste
end

-- Toutes les fautes des scripts du jeu : { "fichier:ligne : explication" }, nombre de scripts lus.
function M.tout()
	local fichiers = {}
	for _, d in { "src", "mondes/moteur", "fabrique/gabarits" } do
		lister(d, fichiers)
	end
	local maison, sources = {}, {}
	for _, f in fichiers do
		local s = nettoyer(fs.readFile(f))
		sources[f] = s
		for nom in string.gmatch(s, "function [%w_%.]+[:%.]([%w_]+)%(") do
			maison[nom] = true
		end
		for nom in string.gmatch(s, "([%w_]+) = function") do
			maison[nom] = true
		end
	end
	local toutes = {}
	for _, f in fichiers do
		for _, x in M.fautes(sources[f], maison) do
			if not (TOLEREES[f] and string.find(x, `la propriété {TOLEREES[f]} `, 1, true)) then
				table.insert(toutes, `{f}:{x}`)
			end
		end
	end
	return toutes, #fichiers
end

return M
