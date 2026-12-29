--[[
	Contrôle hors Roblox du bestiaire (apparence provisoire des créatures).

	Lancer depuis la racine du dépôt :
	    rojo build avion-papier -o build/avion-papier.rbxl
	    lune run avion-papier/essais/bestiaire build/avion-papier.rbxl

	Ce qui est vérifié : les lignes de l'index montrent chaque espèce une seule fois et les six
	d'une zone sont celles qui la complètent pour les règles ; chaque espèce du catalogue a sa
	propre recette (aucune ne retombe en silence sur celle du lapin) ; aucune recette n'est
	orpheline ; chaque option d'une recette change vraiment le modèle ; chaque créature se
	construit dans toutes les finitions et toutes les tailles ; les finitions légères ne posent
	ni lueur ni particules, ne touchent pas aux pièces lumineuses et se voient quand même.
	Le panneau de l'index lui-même n'est pas ouvert par cet essai : il suit ces lignes.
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

-- 1 bis. Lignes de l'index (Bestiaire.lignesIndex, que le panneau suit telles quelles) : chaque
-- espèce une fois ; les six d'une zone sont exactement celles qui la complètent pour les règles.
local Formules = moteur:requerir(Partage.Formules)
local Profil = moteur:requerir(Partage.Profil)
local lignes = Bestiaire.lignesIndex()
local montrees, cartes = {}, 0
verifier(#lignes.zones == #Catalogue.ZONES, `index : {#lignes.zones} lignes de zone pour {#Catalogue.ZONES} zones`)
for rangZone, entree in lignes.zones do
	verifier(entree.zone == Catalogue.ZONES[rangZone], `index : la ligne {rangZone} n'est pas dans l'ordre des zones`)
	verifier(#entree.especes == 6, `index : {#entree.especes} cartes dans la zone {entree.zone.id}, 6 attendues`)
	-- les six cartes de la ligne sont les six premières espèces de CETTE zone, dans l'ordre
	local reference = Catalogue.especesDe(entree.zone.id)
	for rangCarte, espece in entree.especes do
		verifier(
			reference[rangCarte] ~= nil and reference[rangCarte].id == espece.id,
			`index : la carte {rangCarte} de {entree.zone.id} est {espece.id}, pas une espèce de cette zone à ce rang`
		)
	end
	local profil = Profil.nouveau(0)
	for _, espece in entree.especes do
		cartes += 1
		verifier(montrees[espece.id] == nil, `index : {espece.id} montrée deux fois`)
		montrees[espece.id] = true
		profil.index[espece.id] = { vues = 1 }
	end
	verifier(
		Formules.zonesCompletes(profil) == 1,
		`index : les six cartes de {entree.zone.id} ne complètent pas la zone pour les règles`
	)
	-- une carte en moins : la zone n'est plus complète (les six comptent toutes)
	profil.index[entree.especes[#entree.especes].id] = nil
	verifier(Formules.zonesCompletes(profil) == 0, `index : {entree.zone.id} complète avec cinq espèces`)
end
local aPart = lignes.aPart
local rangDe = {}
for _, rarete in Catalogue.RARETES do
	rangDe[rarete.id] = rarete.rang
end
verifier(#aPart <= 8, `index : {#aPart} cartes sur la ligne à part, 8 au plus tiennent dans le panneau`)
local horsZones = Profil.nouveau(0)
for rang, espece in aPart do
	cartes += 1
	verifier(montrees[espece.id] == nil, `index : {espece.id} montrée deux fois`)
	montrees[espece.id] = true
	horsZones.index[espece.id] = { vues = 1 }
	if rang > 1 then
		verifier(
			rangDe[aPart[rang - 1].rarete] <= rangDe[espece.rarete],
			`index : la ligne à part n'est pas rangée de la moins rare à la plus rare ({espece.id})`
		)
	end
end
verifier(Formules.zonesCompletes(horsZones) == 0, "index : la ligne à part complète une zone")
verifier(cartes == especes, `index : {cartes} cartes pour {especes} espèces`)

-- 2. Chaque option d'une recette change vraiment le modèle. Une option mal écrite, mise dans
-- le mauvais champ, ou que le plan de l'animal ignore, serait sans effet en silence : on
-- construit la créature avec et sans elle, et les deux modèles doivent différer.
local function signature(modele): string
	local lignes = {}
	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") then
			local p, t = d.CFrame.Position, d.Size
			table.insert(
				lignes,
				string.format(
					"%s %.3f %.3f %.3f | %.3f %.3f %.3f | %s | %s",
					d.ClassName,
					t.X,
					t.Y,
					t.Z,
					p.X,
					p.Y,
					p.Z,
					tostring(d.Color),
					d.Material.Name
				)
			)
		elseif d:IsA("ParticleEmitter") then
			table.insert(lignes, string.format("particules %s debit %.2f", tostring(d.Color), d.Rate))
		elseif d:IsA("PointLight") then
			table.insert(lignes, string.format("lampe %s portee %.2f", tostring(d.Color), d.Range))
		else
			table.insert(lignes, d.ClassName)
		end
	end
	return table.concat(lignes, "\n")
end
local function construireRecette(recette): string
	Bestiaire.RECETTES.__essai = recette
	local ok, modele = pcall(Bestiaire.creer, "__essai", "normal", "aucune", true)
	Bestiaire.RECETTES.__essai = nil
	if not ok then
		return "erreur : " .. tostring(modele)
	end
	local resultat = signature(modele)
	modele:Destroy()
	return resultat
end
local function sans(recette, champ: string, extra: string?)
	local copie = table.clone(recette)
	if extra then
		copie.x = {}
		for _, nom in recette.x do
			if nom ~= extra then
				table.insert(copie.x, nom)
			end
		end
	else
		copie[champ] = nil
	end
	return copie
end
local optionsVerifiees = 0
-- La liste des recettes est figée d'abord : `construireRecette` ajoute puis retire une clé dans
-- la table, ce qu'un parcours en cours ne supporte pas.
local recettes = {}
for id, recette in Bestiaire.RECETTES do
	table.insert(recettes, { id = id, recette = recette })
end
table.sort(recettes, function(a, b)
	return a.id < b.id
end)
for _, entree in recettes do
	local id, recette = entree.id, entree.recette
	local entiere = construireRecette(recette)
	for _, champ in { "o", "m", "q", "w" } do
		if recette[champ] ~= nil then
			optionsVerifiees += 1
			verifier(
				construireRecette(sans(recette, champ)) ~= entiere,
				`recette {id} : l'option {champ} = « {recette[champ]} » ne change rien au modèle`
			)
		end
	end
	for _, extra in recette.x or {} do
		optionsVerifiees += 1
		verifier(
			construireRecette(sans(recette, "x", extra)) ~= entiere,
			`recette {id} : l'extra « {extra} » ne change rien au modèle`
		)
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
					if taille == "normal" then
						-- Pièce par pièce, face au modèle sans finition : ce qui brille ne change
						-- ni de matière ni de couleur, et le reste change bien quelque part.
						local reference = Bestiaire.creer(id, "normal", "aucune", true)
						local avant, apres = reference:GetDescendants(), modele:GetDescendants()
						verifier(
							#avant == #apres,
							`{id} / {mutation} : la finition légère change le nombre de pièces`
						)
						local visibles = 0
						for rang, piece in avant do
							local autre = apres[rang]
							if piece:IsA("BasePart") and autre and autre:IsA("BasePart") then
								local memeTeinte = piece.Color == autre.Color and piece.Material == autre.Material
								if piece.Material.Name == "Neon" or piece.Material.Name == "ForceField" then
									verifier(memeTeinte, `{id} / {mutation} : une pièce lumineuse est modifiée`)
								elseif not memeTeinte then
									visibles += 1
								end
								verifier(piece.Size == autre.Size, `{id} / {mutation} : la finition change une taille`)
								verifier(
									piece.CFrame == autre.CFrame and piece.ClassName == autre.ClassName,
									`{id} / {mutation} : la finition déplace, tourne ou remplace une pièce`
								)
							elseif piece.ClassName ~= (autre and autre.ClassName) then
								verifier(
									false,
									`{id} / {mutation} : la finition change un élément ({piece.ClassName})`
								)
							elseif piece:IsA("SpecialMesh") then
								verifier(
									piece.MeshType == autre.MeshType and piece.Scale == autre.Scale,
									`{id} / {mutation} : la finition change la forme d'une pièce`
								)
							elseif piece:IsA("ParticleEmitter") then
								verifier(
									tostring(piece.Color) == tostring(autre.Color) and piece.Rate == autre.Rate,
									`{id} / {mutation} : la finition change un effet de l'espèce`
								)
							end
						end
						verifier(visibles > 0, `{id} / {mutation} : la finition légère ne se voit sur aucune pièce`)
						reference:Destroy()
					end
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
print(`bestiaire : {especes} espèces, {optionsVerifiees} options de recette, {construites} créatures construites`)
if echecs > 0 then
	print(`bestiaire : {echecs} échec(s) sur {controles} contrôles`)
	process.exit(1)
end
print(`bestiaire : {controles} contrôles réussis`)
