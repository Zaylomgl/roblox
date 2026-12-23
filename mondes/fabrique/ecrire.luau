--[[
	Écrit une définition de monde en Luau lisible. Un morceau de code (fonction, table déjà mise en
	forme) se glisse avec E.code("…") ; tout le reste est une table ordinaire. StyLua range ensuite
	le fichier : ici, seule la justesse compte.
]]

local E = {}

function E.code(texte: string)
	return { __code = texte }
end

-- Ordre de lecture d'une définition ; les champs inconnus suivent, par ordre alphabétique.
local ORDRE = {
	"nom",
	"titre",
	"titres",
	"emoji",
	"mode",
	"fabrique",
	"graine",
	"taille",
	"mer",
	"tyroliennes",
	"thermiques",
	"bateaux",
	"moulin",
	"cascades",
	"grottes",
	"arches",
	"aurore",
	"sousSol",
	"solChemin",
	"herbeVillage",
	"bloc",
	"ravines",
	"falaises",
	"forme",
	"matiere",
	"mailleArbres",
	"nature",
	"especes",
	"foret",
	"volumes",
	"photos",
	"vues",
	"affiche",
	"lieux",
	"largeurChemin",
	"chemins",
	"jeu",
	"reliques",
	"monture",
	"robe",
	"monnaie",
	"climat",
	"prenoms",
	"plantes",
	"faune",
	"plume",
	"recit",
	"page",
	"style",
	"couleurs",
	"eau",
	"lumiere",
	-- dans un lieu, une espèce, un animal…
	"cle",
	"nomEn",
	"fr",
	"en",
	"x",
	"h",
	"z",
	"r",
	"y",
}
local RANG = {}
for k, cle in ORDRE do
	RANG[cle] = k
end

local function texte(s: string): string
	return '"' .. string.gsub(s, '[\\"\n\t]', { ["\\"] = "\\\\", ['"'] = '\\"', ["\n"] = "\\n", ["\t"] = "\\t" }) .. '"'
end

local function nombre(v: number): string
	return if v % 1 == 0 then string.format("%d", v) else (string.gsub(string.format("%.4f", v), "0+$", ""))
end

local function valeur(v): string
	if type(v) == "string" then
		return texte(v)
	elseif type(v) == "number" then
		return nombre(v)
	elseif type(v) == "boolean" then
		return tostring(v)
	end
	assert(type(v) == "table", `valeur impossible à écrire : {typeof(v)}`)
	if v.__code then
		return v.__code
	end
	local r = {}
	if #v > 0 or next(v) == nil then
		for _, x in ipairs(v) do
			table.insert(r, valeur(x))
		end
		return `\{ {table.concat(r, ", ")} }`
	end
	local cles = {}
	for cle in v do
		table.insert(cles, cle)
	end
	table.sort(cles, function(a, b)
		local ra, rb = RANG[a] or 1000, RANG[b] or 1000
		return if ra == rb then a < b else ra < rb
	end)
	for _, cle in cles do
		local ecrite = if string.match(cle, "^[%a_][%w_]*$") then cle else `[{texte(cle)}]`
		table.insert(r, `{ecrite} = {valeur(v[cle])}`)
	end
	return `\{ {table.concat(r, ", ")} }`
end
E.valeur = valeur

-- Fichier complet : commentaire, lignes d'en-tête (rivières…), puis la définition.
function E.definition(def, commentaire: string, entete: string?): string
	local cles = {}
	for cle in def do
		table.insert(cles, cle)
	end
	table.sort(cles, function(a, b)
		local ra, rb = RANG[a] or 1000, RANG[b] or 1000
		return if ra == rb then a < b else ra < rb
	end)
	local lignes = { commentaire, "" }
	if entete then
		table.insert(lignes, entete)
		table.insert(lignes, "")
	end
	table.insert(lignes, "return {")
	for _, cle in cles do
		table.insert(lignes, `\t{cle} = {valeur(def[cle])},`)
	end
	table.insert(lignes, "}\n")
	return table.concat(lignes, "\n")
end

return E
