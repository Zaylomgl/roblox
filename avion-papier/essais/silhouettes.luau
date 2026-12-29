-- Lune, depuis la racine : lune run avion-papier/essais/silhouettes place.rbxl
-- Le moteur double les transformations et le signal d'attribut, sans simuler le rendu.
local r = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Moteur = require("../../pipeline/lib/moteur")
local jeu = r.deserializePlace(fs.readFile(assert(require("@lune/process").args[1])))
local moteur = Moteur.nouveau(jeu, { studio = true })
local partage = jeu:GetService("ReplicatedStorage").Partage
local catalogue = moteur:requerir(partage.Catalogue)
local bestiaire = moteur:requerir(partage.Bestiaire)
local function methode(classe, nom, f)
	pcall(r.implementMethod, classe, nom, f)
end
methode("Model", "ScaleTo", function() end)
methode("Model", "PivotTo", function() end)
methode("Model", "GetBoundingBox", function()
	return r.CFrame.new(), r.Vector3.new(4, 5, 6)
end)
methode("Instance", "GetAttributeChangedSignal", function(objet, nom)
	return moteur:signal(objet, nom)
end)
methode("HttpService", "JSONDecode", function(_, texte)
	return serde.decode("json", texte)
end)

local function compter(modele)
	local visibles, plis, cout = 0, {}, 0
	for _, p in modele:GetDescendants() do
		if p:IsA("BasePart") then
			cout += 1
			if p.Transparency < 1 then
				visibles += 1
				if p:IsA("WedgePart") then
					table.insert(plis, p)
				end
			end
		end
	end
	return visibles, plis, cout
end

local function verifier(modele, id, mutation)
	local visibles, plis, cout = compter(modele)
	assert(visibles == 11 and cout == 12, `{id} : {visibles} visibles, {cout} pièces au total`)
	assert(#plis == 4, id .. " : quatre plis attendus")
	local gauche, droite, queue = {}, {}, {}
	for _, p in plis do
		local pos = p.CFrame.Position
		local lien = p:FindFirstChildOfClass("WeldConstraint")
		assert(lien and lien.Part0 == modele.PrimaryPart and lien.Part1 == p and not p.CanCollide)
		if pos.Z < -2 then
			table.insert(queue, p)
		else
			assert(pos.Z > 1 and pos.Y > (if id == "renard" then 4 else 5), id .. " : pli sous la tête")
			table.insert(if pos.X < 0 then gauche else droite, p)
		end
	end
	if id == "renard" then
		assert(#gauche == 1 and #droite == 1 and #queue == 2, "oreilles ou queue manquantes")
		assert(math.abs(queue[1].CFrame.Z - queue[2].CFrame.Z) > 1, "queue repliée sur elle-même")
		assert(mutation ~= "aucune" or queue[1].Color ~= queue[2].Color, "pointe de queue sans contraste")
	else
		for _, bois in { gauche, droite } do
			assert(#bois == 2, "bois absent ou non ramifié")
			assert(math.abs(bois[1].CFrame.UpVector:Dot(bois[2].CFrame.UpVector)) < 0.9, "bois parallèles")
		end
	end
end

local cas = 0
for _, id in { "renard", "kirin_fleuri" } do
	for taille in catalogue.TAILLES do
		for mutation in catalogue.MUTATIONS do
			local modele = bestiaire.creer(id, taille, mutation, false)
			verifier(modele, id, mutation)
			modele:Destroy()
			cas += 1
		end
	end
end
print("Silhouettes visiteur validées", cas)

-- Simuler un changement de propriétaire sans changer la liste des créatures.
local function ajouter(parent, classe, nom)
	local objet = r.Instance.new(classe)
	objet.Name = nom
	objet.Parent = parent
	return objet
end
local joueurs = jeu:GetService("Players")
local joueur = ajouter(joueurs, "Player", "Essai")
joueur.UserId = 1001
joueurs.LocalPlayer = joueur
local monde = jeu:GetService("Workspace")
local terrain = ajouter(ajouter(monde, "Folder", "Terrains"), "Model", "Terrain")
local enclos = ajouter(terrain, "Folder", "Enclos")
local liste = {}
for i, id in { "renard", "kirin_fleuri" } do
	ajouter(enclos, "Part", "Emplacement" .. i).Position = r.Vector3.new(8 * i, 0, 0)
	table.insert(liste, { e = id, t = "normal", m = "aucune" })
end
terrain:SetAttribute("Enclos", serde.encode("json", liste))
terrain:SetAttribute("Proprietaire", 1002)
local client = jeu:GetService("StarterPlayer").StarterPlayerScripts.Client
client.Effets.Source = "return {}"
client.Etat.Source = "return { profil = {} }"
local appels = {}
local creer = bestiaire.creer
bestiaire.creer = function(id, taille, mutation, detail)
	table.insert(appels, detail)
	return creer(id, taille, mutation, detail)
end
moteur:spawn(moteur:requerir(client.EnclosClient).demarrer)
for rang, proprietaire in { 1002, 1001, 1002 } do
	if rang > 1 then
		terrain:SetAttribute("Proprietaire", proprietaire)
		moteur:signal(terrain, "Proprietaire"):Fire()
	end
	moteur:avancer(0.2)
	assert(#moteur.erreurs == 0, moteur.erreurs[1])
	local dossier = monde.CreaturesLocales
	assert(#dossier:GetChildren() == 2 and #appels == 2 * rang, "modèle absent ou dupliqué")
	for i, creature in liste do
		local modele = dossier:FindFirstChild(creature.e)
		local mien = proprietaire == joueur.UserId
		assert(appels[2 * (rang - 1) + i] == mien, "niveau de détail incorrect")
		if mien then
			assert(compter(modele) == (if i == 1 then 17 else 29), "détail propriétaire modifié")
		else
			verifier(modele, creature.e, creature.m)
		end
	end
	print("EnclosClient", rang, "detail", appels[2 * rang], "modèles", #dossier:GetChildren())
end
