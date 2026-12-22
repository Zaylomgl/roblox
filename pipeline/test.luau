--[[
	Lance tous les tests du pipeline : lune run pipeline/test
	Un seul fichier : lune run pipeline/test mondes. Tous sauf un : lune run pipeline/test -mondes
	Seulement les tests dont le nom contient un texte : lune run pipeline/test boutique "élan"
	(ou TEST=élan lune run pipeline/test boutique).
	Une part sur quatre, pour en lancer quatre à la fois : PART=1/4 lune run pipeline/test
	Chaque fichier pipeline/tests/*.test.luau renvoie une table { [nom] = function(t) }.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")

local echecs, reussites, rang = 0, 0, 0
local motif = process.args[2] or process.env.TEST
local part, parts = string.match(process.env.PART or "1/1", "^(%d+)/(%d+)$")
assert(part, "PART doit s'écrire 1/4")

-- Ce test est-il à lancer ici ? Appelée une fois par test, dans l'ordre.
local function retenu(nom: string): boolean
	if motif and not string.find(nom, motif, 1, true) then
		return false
	end
	rang += 1
	return rang % tonumber(parts) == tonumber(part) % tonumber(parts)
end

local function verificateur()
	local t = {}
	function t.egal(obtenu, attendu)
		if obtenu ~= attendu then
			error(`attendu {tostring(attendu)}, obtenu {tostring(obtenu)}`, 2)
		end
	end
	function t.vrai(v)
		if not v then
			error(`attendu vrai, obtenu {tostring(v)}`, 2)
		end
	end
	function t.faux(v)
		if v then
			error(`attendu faux, obtenu {tostring(v)}`, 2)
		end
	end
	return t
end

local fichiers = {}
for _, nom in fs.readDir("pipeline/tests") do
	local court = string.match(nom, "^(.*)%.test%.luau$")
	local filtre = process.args[1]
	local garde = not filtre or filtre == court or (string.sub(filtre, 1, 1) == "-" and string.sub(filtre, 2) ~= court)
	if court and garde then
		table.insert(fichiers, nom)
	end
end
table.sort(fichiers)

for _, fichier in fichiers do
	local module = require("./tests/" .. string.gsub(fichier, "%.luau$", ""))
	print(`▶ {fichier}`)
	local noms = {}
	for nom in module do
		table.insert(noms, nom)
	end
	table.sort(noms)
	for _, nom in noms do
		if not retenu(nom) then
			continue
		end
		local ok, err = pcall(module[nom], verificateur())
		if ok then
			reussites += 1
			print(`  ✔ {nom}`)
		else
			echecs += 1
			print(`  ✖ {nom}\n      {err}`)
		end
	end
end

print(`\n{reussites} réussi(s), {echecs} échoué(s)`)
if echecs > 0 then
	process.exit(1)
end
