--[[
	Contrôle hors Roblox du bestiaire (apparence provisoire des créatures).

	Lancer depuis la racine du dépôt :
	    rojo build avion-papier -o build/avion-papier.rbxl
	    lune run avion-papier/essais/bestiaire build/avion-papier.rbxl

	Ce qui est vérifié : l'index montre chaque espèce une seule fois ; chaque espèce du catalogue
	a sa propre recette (aucune ne retombe en silence sur celle du lapin) ; aucune recette n'est
	orpheline ; chaque recette n'emploie que des options que le bestiaire sait dessiner ; chaque
	créature se construit dans toutes les finitions et toutes les tailles ; les finitions légères
	ne posent ni lueur ni particules.
	Ce qui ne l'est pas : l'apparence elle-même, qui ne se juge que dans Roblox Studio.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Moteur = require("../../pipeline/lib/moteur")

local chemin = process.args[1]
assert(chemin, "usage : lune run avion-papier/essais/bestiaire <place.rbxl>")
local game = roblox.deserializePlace(fs.readFile(chemin))
local moteur = Moteur.nouveau(game, { studio = true })
local Partage = game:GetService("ReplicatedStorage").Partage
local Catalogue = moteur:requerir(Partage.Catalogue)
local Bestiaire = moteur:requerir(Partage.Bestiaire)

-- Le moteur simulé ne sait pas agrandir un modèle : l'essai note seulement l'échelle demandée.
pcall(roblox.implementMethod, "Model", "ScaleTo", function(modele, facteur)
	modele:SetAttribute("EchelleDemandee", facteur)
end)

local echecs, controles = 0, 0
local function verifier(condition, message)
	controles += 1
	if not condition then
		echecs += 1
		print("ÉCHEC " .. message)
	end
end

-- 1. Une recette par espèce, ni plus ni moins
local especes = 0
for id in Catalogue.ESPECES do
	especes += 1
	verifier(Bestiaire.RECETTES[id] ~= nil, `l'espèce {id} n'a pas de recette : elle serait dessinée en lapin`)
end
for id in Bestiaire.RECETTES do
	verifier(Catalogue.ESPECES[id] ~= nil, `la recette {id} ne correspond à aucune espèce du catalogue`)
end

-- 1 bis. L'index montre chaque espèce une fois : les six de chaque zone, puis la ligne à part
local montrees, cartes = {}, 0
for _, zone in Catalogue.ZONES do
	local liste = Catalogue.especesDe(zone.id)
	for i = 1, 6 do
		cartes += 1
		verifier(montrees[liste[i].id] == nil, `index : {liste[i].id} montrée deux fois`)
		montrees[liste[i].id] = true
	end
end
local aPart = Bestiaire.horsSerie()
local rangDe = {}
for _, rarete in Catalogue.RARETES do
	rangDe[rarete.id] = rarete.rang
end
verifier(#aPart <= 8, `index : {#aPart} cartes sur la ligne à part, 8 au plus tiennent dans le panneau`)
for rang, espece in aPart do
	cartes += 1
	verifier(montrees[espece.id] == nil, `index : {espece.id} montrée deux fois`)
	montrees[espece.id] = true
	if rang > 1 then
		verifier(
			rangDe[aPart[rang - 1].rarete] <= rangDe[espece.rarete],
			`index : la ligne à part n'est pas rangée de la moins rare à la plus rare ({espece.id})`
		)
	end
end
verifier(cartes == especes, `index : {cartes} cartes pour {especes} espèces`)

-- 2. Chaque recette n'emploie que des options que le code sait dessiner (garde contre une faute
-- de frappe, qui serait ignorée en silence : l'option doit apparaître dans le code qui dessine)
local source = Partage.Bestiaire.Source
local _, finRecettes = string.find(source, "Bestiaire.RECETTES = R", 1, true)
assert(finRecettes, "repère « Bestiaire.RECETTES = R » introuvable dans le bestiaire")
local dessin = string.sub(source, finRecettes + 1)
local function connue(option: string): boolean
	return string.find(dessin, '"' .. option .. '"', 1, true) ~= nil
		or string.find(dessin, "%." .. option .. "%f[^%w_]") ~= nil
end
for id, recette in Bestiaire.RECETTES do
	for _, champ in { "f", "o", "m", "q", "w" } do
		local valeur = recette[champ]
		if valeur ~= nil then
			verifier(connue(valeur), `recette {id} : option {champ} = « {valeur} » inconnue du dessin`)
		end
	end
	for _, extra in recette.x or {} do
		verifier(connue(extra), `recette {id} : extra « {extra} » inconnu du dessin`)
	end
end

-- 3. Chaque créature se construit, dans chaque finition et chaque taille
local construites = 0
local sansFinition = {} -- nombre d'effets (particules, lumières) de chaque espèce sans finition
for id in Catalogue.ESPECES do
	for _, mutation in Catalogue.ORDRE_MUTATIONS do
		for _, taille in Catalogue.ORDRE_TAILLES do
			local ok, modele = pcall(Bestiaire.creer, id, taille, mutation, true)
			verifier(ok, `{id} / {mutation} / {taille} : {tostring(modele)}`)
			if ok then
				construites += 1
				local pieces, effets = 0, 0
				for _, d in modele:GetDescendants() do
					if d:IsA("BasePart") then
						pieces += 1
					elseif d:IsA("ParticleEmitter") or d:IsA("PointLight") then
						effets += 1
					end
				end
				verifier(pieces >= 4, `{id} / {mutation} / {taille} : {pieces} pièce(s) seulement`)
				local legere = mutation == "a_pois" or mutation == "vichy" or mutation == "gaufree"
				if legere then
					verifier(
						effets == sansFinition[id],
						`{id} / {mutation} : une finition légère ajoute {effets - sansFinition[id]} effet(s)`
					)
				elseif mutation == "aucune" then
					sansFinition[id] = effets
				else
					verifier(effets > sansFinition[id], `{id} / {mutation} : la finition rare n'a pas d'effet visible`)
				end
				local echelle = Catalogue.TAILLES[taille].echelle
				local demandee = modele:GetAttribute("EchelleDemandee") or 1
				verifier(
					math.abs(demandee - echelle) < 1e-6
						or modele:GetAttribute("EchelleDemandee") == nil and echelle == 1,
					`{id} / {taille} : échelle {demandee} au lieu de {echelle}`
				)
				modele:Destroy()
			end
		end
	end
end
print(`bestiaire : {especes} espèces, {construites} créatures construites`)
if echecs > 0 then
	print(`bestiaire : {echecs} échec(s) sur {controles} contrôles`)
	process.exit(1)
end
print(`bestiaire : {controles} contrôles réussis`)
