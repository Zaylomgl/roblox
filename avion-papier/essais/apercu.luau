--[[
	Aperçu hors Roblox du bestiaire : écrit en JSON les pièces de chaque créature (forme, taille,
	position, couleur, matière), pour les dessiner ailleurs que dans le moteur
	(`modeles/apercu_blocs.py`, avec Blender). Sert tant que personne ne peut ouvrir Studio.

	Lancer depuis la racine du dépôt :
	    rojo build avion-papier -o build/avion-papier.rbxl
	    lune run avion-papier/essais/apercu build/avion-papier.rbxl <fichier.json>

	Ce n'est PAS une capture du jeu : l'éclairage, les matières et les particules du moteur ne
	sont pas reproduits. Les formes, les tailles, les positions et les couleurs sont celles du jeu.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Moteur = require("../../pipeline/lib/moteur")

local chemin, sortie = process.args[1], process.args[2]
assert(chemin and sortie, "usage : lune run avion-papier/essais/apercu <place.rbxl> <fichier.json>")
local game = roblox.deserializePlace(fs.readFile(chemin))
local moteur = Moteur.nouveau(game, { studio = true })
local Partage = game:GetService("ReplicatedStorage").Partage
local Catalogue = moteur:requerir(Partage.Catalogue)
local Bestiaire = moteur:requerir(Partage.Bestiaire)
pcall(roblox.implementMethod, "Model", "ScaleTo", function(modele, facteur)
	modele:SetAttribute("EchelleDemandee", facteur)
end)

local function pieces(modele)
	local liste = {}
	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "Racine" then
			local cf = d.CFrame
			local forme = if d:IsA("WedgePart")
				then "coin"
				elseif d:FindFirstChildOfClass("SpecialMesh") then "boule"
				elseif d:IsA("Part") and d.Shape.Name == "Cylinder" then "cylindre"
				elseif d:IsA("Part") and d.Shape.Name == "Ball" then "boule"
				else "bloc"
			local x, y, z = cf.XVector, cf.YVector, cf.ZVector
			table.insert(liste, {
				f = forme,
				t = { d.Size.X, d.Size.Y, d.Size.Z },
				p = { cf.Position.X, cf.Position.Y, cf.Position.Z },
				r = { x.X, x.Y, x.Z, y.X, y.Y, y.Z, z.X, z.Y, z.Z }, -- les trois axes de la pièce
				c = { d.Color.R, d.Color.G, d.Color.B },
				m = d.Material.Name,
				o = d.Transparency,
			})
		end
	end
	return liste
end
local function effets(modele)
	local n = 0
	for _, d in modele:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("PointLight") then
			n += 1
		end
	end
	return n
end

local rang = {}
for _, rarete in Catalogue.RARETES do
	rang[rarete.id] = rarete
end
local donnees = { especes = {}, finitions = {}, tailles = {} }
local lignes = Bestiaire.lignesIndex()
local function fiche(espece, zone)
	local modele = Bestiaire.creer(espece.id, "normal", "aucune", true)
	return {
		id = espece.id,
		nom = espece.nom,
		zone = zone,
		rarete = rang[espece.rarete].nom,
		couleurRarete = rang[espece.rarete].couleur,
		revenu = espece.revenu,
		effets = effets(modele),
		pieces = pieces(modele),
	}
end
for _, entree in lignes.zones do
	for _, espece in entree.especes do
		table.insert(donnees.especes, fiche(espece, entree.zone.nom))
	end
end
for _, espece in lignes.aPart do
	table.insert(donnees.especes, fiche(espece, "Special"))
end
for _, id in Catalogue.ORDRE_MUTATIONS do
	local modele = Bestiaire.creer("renard", "normal", id, true)
	table.insert(
		donnees.finitions,
		{ id = id, nom = Catalogue.MUTATIONS[id].nom, effets = effets(modele), pieces = pieces(modele) }
	)
end
for _, id in Catalogue.ORDRE_TAILLES do
	local info = Catalogue.TAILLES[id]
	table.insert(donnees.tailles, { id = id, nom = info.nom, echelle = info.echelle })
end
fs.writeFile(sortie, serde.encode("json", donnees))
print(`aperçu : {#donnees.especes} espèces, {#donnees.finitions} finitions écrites dans {sortie}`)
