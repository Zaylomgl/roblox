--[[
	Essai de démarrage hors Roblox : le fichier de place construit par Rojo est
	chargé dans le moteur simulé du dépôt (pipeline/lib/moteur.luau), le serveur
	démarre, un joueur arrive, joue un vol complet et achète.

	Ce que cet essai attrape : fautes de nom de propriété, mauvais types, erreurs
	d'exécution des scripts serveur. Ce qu'il n'attrape pas : physique, rendu,
	réseau, interface (les méthodes du moteur absentes de Lune sont remplacées
	par des coquilles vides, listées ci-dessous).

	Depuis la racine du dépôt :
	  rojo build avion-papier -o /tmp/avion-papier.rbxl
	  lune run avion-papier/essais/demarrage /tmp/avion-papier.rbxl
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Moteur = require("../../pipeline/lib/moteur")

local chemin = process.args[1] or "/tmp/avion-papier.rbxl"
local game = roblox.deserializePlace(fs.readFile(chemin))

-- Méthodes du moteur absentes de Lune : coquilles minimales.
local pivots = {}
local function implementer(classe, nom, f)
	pcall(roblox.implementMethod, classe, nom, f)
end
for _, classe in { "Model", "Part", "WedgePart", "Seat", "MeshPart" } do
	implementer(classe, "PivotTo", function(self, cf)
		pivots[self] = cf
		if self.ClassName ~= "Model" then
			self.CFrame = cf
		elseif self.PrimaryPart then
			self.PrimaryPart.CFrame = cf
		end
	end)
	implementer(classe, "GetPivot", function(self)
		return pivots[self] or roblox.CFrame.new()
	end)
end
implementer("Model", "ScaleTo", function() end)
implementer("Model", "GetScale", function()
	return 1
end)
implementer("Model", "GetBoundingBox", function()
	return roblox.CFrame.new(), roblox.Vector3.new(4, 4, 4)
end)
for _, classe in { "Part", "WedgePart", "Seat" } do
	implementer(classe, "SetNetworkOwner", function() end)
end
-- « siegeEnPanne » sert à la régression du bloquant 2 de la relecture D86.
local siegeEnPanne = false
implementer("Seat", "Sit", function()
	if siegeEnPanne then
		error("panne de siège simulée")
	end
end)
local serde = require("@lune/serde")
implementer("HttpService", "JSONEncode", function(_, valeur)
	return serde.encode("json", valeur)
end)
implementer("HttpService", "JSONDecode", function(_, texte)
	return serde.decode("json", texte)
end)
implementer("Player", "IsFriendsWith", function()
	return false
end)
implementer("Player", "Kick", function(self, message)
	error("Kick : " .. tostring(message))
end)
implementer("Lighting", "ClearAllChildren", function(self)
	for _, enfant in self:GetChildren() do
		enfant:Destroy()
	end
end)

local moteur = Moteur.nouveau(game, { studio = true, debut = 20_000 * 86400 + 36000 })
pcall(roblox.implementProperty, "Player", "CharacterAdded", function(instance)
	return moteur:signal(instance, "CharacterAdded")
end)
pcall(roblox.implementProperty, "Player", "CharacterRemoving", function(instance)
	return moteur:signal(instance, "CharacterRemoving")
end)
pcall(roblox.implementProperty, "Humanoid", "Died", function(instance)
	return moteur:signal(instance, "Died")
end)
moteur:demarrerServeur()
moteur:avancer(2)

local function verifier(etape)
	if #moteur.erreurs > 0 then
		print("ECHEC à l'étape : " .. etape)
		for _, e in moteur.erreurs do
			print(e)
			print("---")
		end
		for _, ligne in moteur.journal do
			print("journal : " .. ligne)
		end
		process.exit(1)
	end
	print("OK  " .. etape)
end
verifier("démarrage du serveur")

local workspace = game:GetService("Workspace")
local monde = workspace:FindFirstChild("Monde")
local terrains = workspace:FindFirstChild("Terrains")
assert(monde and terrains, "Monde ou Terrains absent")
local pieces = 0
for _, d in monde:GetDescendants() do
	if d:IsA("BasePart") then
		pieces += 1
		assert(d.Size.X <= 2048 and d.Size.Y <= 2048 and d.Size.Z <= 2048, "pièce trop grande : " .. d:GetFullName())
	end
end
print(("     monde : %d pièces, %d terrains"):format(pieces, #terrains:GetChildren()))
assert(#terrains:GetChildren() == 6, "six terrains attendus")

-- Un joueur arrive. On ne lance pas les scripts du client : l'interface ne tourne pas hors Roblox.
local starter = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
if starter then
	starter:ClearAllChildren()
end
-- Même chose que Moteur:ajouterJoueur, avec DisplayName (sans valeur par défaut dans Lune).
local function ajouterJoueur(nom: string, userId: number)
	local players = game:GetService("Players")
	local nouveau = roblox.Instance.new("Player")
	nouveau.Name = nom
	nouveau.DisplayName = nom
	nouveau.UserId = userId
	roblox.Instance.new("PlayerGui").Parent = nouveau
	local perso = roblox.Instance.new("Model")
	perso.Name = nom
	local racine = roblox.Instance.new("Part")
	racine.Name = "HumanoidRootPart"
	racine.Position = roblox.Vector3.new(0, 3, -60)
	racine.Parent = perso
	perso.PrimaryPart = racine
	local humanoide = roblox.Instance.new("Humanoid")
	humanoide.Health = 100
	humanoide.JumpHeight = 7.2
	humanoide.JumpPower = 50
	humanoide.Sit = false
	humanoide.Parent = perso
	perso.Parent = workspace
	nouveau.Character = perso
	nouveau.Parent = players
	moteur:signal(players, "PlayerAdded"):Fire(nouveau)
	return nouveau
end
local joueur = ajouterJoueur("Essai", 1001)
moteur:avancer(2)
verifier("arrivée d'un joueur")

local canaux = game:GetService("ReplicatedStorage"):FindFirstChild("Reseau")
local action = moteur:callback(canaux.Action, "OnServerInvoke")
assert(action, "OnServerInvoke absent")
-- Le dernier résumé envoyé au joueur (copie du profil faite par les règles) et le nombre
-- d'envois : c'est ce que le joueur voit. Avant le 28/12/2026 cette lecture ne trouvait
-- jamais rien et l'essai ne jugeait ni l'argent ni la puissance (relecture D86, important 10).
local dernierEtat, envoisEtat = nil, 0
moteur:signal(canaux.Etat, "OnClientEvent"):Connect(function(resume)
	dernierEtat = resume
	envoisEtat += 1
end)
local function etat()
	assert(type(dernierEtat) == "table", "aucun état reçu par le joueur")
	return dernierEtat
end

local terrain
for _, t in terrains:GetChildren() do
	if t:GetAttribute("Proprietaire") == 1001 then
		terrain = t
	end
end
assert(terrain, "aucun terrain attribué au joueur")
local corps = joueur.Character.HumanoidRootPart
-- Dans Lune, Position n'est pas déduite de CFrame : on écrit les deux.
local function placer(position)
	corps.CFrame = roblox.CFrame.new(position)
	corps.Position = position
end
local function aller(piece)
	placer(piece.CFrame.Position + roblox.Vector3.new(0, 3, 0))
end
placer(roblox.Vector3.new(0, 3, -60))

-- Lancer hors du pas de tir : refusé
local ok, raison = action(joueur, "lancer", 1)
assert(
	ok == false and raison == "hors_pas_de_tir",
	"un lancer hors du pas de tir doit être refusé : " .. tostring(raison)
)

-- Vol complet
aller(terrain.PasDeTir)
-- Régression D86, bloquant 2 : une panne pendant la pose de l'avion annule la tentative,
-- ne laisse aucun avion et n'empêche pas de relancer.
siegeEnPanne = true
local okPanne, raisonPanne = action(joueur, "lancer", 1)
siegeEnPanne = false
assert(
	okPanne == false and raisonPanne == "installation_interrompue",
	"une panne de siège doit annuler le lancer : " .. tostring(raisonPanne)
)
for _, enfant in workspace:GetChildren() do
	assert(string.sub(enfant.Name, 1, 6) ~= "Avion_", "un avion est resté après la panne de siège")
end
verifier("panne de siège : tentative annulée, aucun avion résiduel")
local ok1, info = action(joueur, "lancer", 1)
if not ok1 then
	for _, ligne in moteur.journal do
		print("journal : " .. ligne)
	end
end
assert(ok1, "lancer refusé : " .. tostring(info))
assert(type(info.distanceBase) == "number" and info.distanceBase > 0, "distance de base absente")
-- Les distances annoncées : une par nombre d'anneaux, croissantes, et une durée de vol.
assert(type(info.cibles) == "table" and #info.cibles == info.anneauxMax + 1, "distances annoncées absentes")
for k = 2, #info.cibles do
	assert(info.cibles[k] >= info.cibles[k - 1], "les distances annoncées doivent croître avec les anneaux")
end
assert(type(info.duree) == "number" and info.duree > 0, "durée de vol annoncée absente")
local ok2, raison2 = action(joueur, "atterrir", 2)
assert(ok2 == false and raison2 == "trop_tot", "un atterrissage immédiat doit être refusé : " .. tostring(raison2))
moteur:avancer(6)
local ok3, resultat = action(joueur, "atterrir", 99)
assert(ok3, "atterrissage refusé : " .. tostring(resultat))
assert(
	resultat.distance <= info.distanceBase * (1 + 0.025 * info.anneauxMax) + 1,
	"les anneaux déclarés ne sont pas plafonnés"
)
-- Ce que le joueur a vu à l'écran est ce qu'il gagne : 99 anneaux déclarés sont ramenés au
-- maximum, et la distance créditée est exactement la distance annoncée pour ce maximum.
assert(
	math.abs(resultat.distance - info.cibles[info.anneauxMax + 1]) < 1e-6,
	("distance créditée %s différente de la distance annoncée %s"):format(
		tostring(resultat.distance),
		tostring(info.cibles[info.anneauxMax + 1])
	)
)
print(
	("     vol : %d studs, zone %s, créature %s (%s), destination %s"):format(
		resultat.distance,
		tostring(resultat.zone),
		resultat.creature.espece,
		resultat.rarete,
		resultat.destination
	)
)
verifier("vol complet, anneaux plafonnés")

-- Deuxième atterrissage sans vol : refusé
local ok4 = action(joueur, "atterrir", 0)
assert(ok4 == false, "un atterrissage sans vol doit être refusé")

-- Le résumé reçu par le joueur dit la même chose que le résultat du vol
do
	local e = etat()
	assert(e.lancers == 1, "le lancer n'est pas compté : " .. tostring(e.lancers))
	assert(e.vol == nil, "un vol reste ouvert après l'atterrissage")
	assert(
		math.abs(e.meilleureDistance - resultat.distance) < 1e-6,
		"meilleure distance différente du vol : " .. tostring(e.meilleureDistance)
	)
	assert(e.index[resultat.creature.espece] ~= nil, "l'espèce obtenue n'est pas dans la collection")
end
verifier("résumé du joueur conforme au vol")

-- Deuxième vol, posé avec UN anneau : la distance créditée est celle annoncée pour un
-- anneau, ni celle de zéro ni celle de deux. (Le premier vol, posé au maximum, ne voit pas
-- une liste décalée d'un cran : l'essai de mutation l'a montré le 27/12/2026.)
aller(terrain.PasDeTir)
local okB, infoB = action(joueur, "lancer", 0.5)
assert(okB, "deuxième lancer refusé : " .. tostring(infoB))
assert(infoB.anneauxMax >= 2, "ce vol devait proposer au moins deux anneaux")
assert(
	infoB.cibles[1] < infoB.cibles[2] and infoB.cibles[2] < infoB.cibles[3],
	"un anneau de plus doit allonger le vol"
)
moteur:avancer(6)
local okC, resultatB = action(joueur, "atterrir", 1)
assert(okC, "deuxième atterrissage refusé : " .. tostring(resultatB))
assert(
	math.abs(resultatB.distance - infoB.cibles[2]) < 1e-6,
	("distance créditée %s différente de la distance annoncée pour un anneau %s"):format(
		tostring(resultatB.distance),
		tostring(infoB.cibles[2])
	)
)
assert(etat().lancers == 2, "le deuxième lancer n'est pas compté")
verifier("deuxième vol : un anneau, distance créditée = distance annoncée")

-- Le terrain montre la créature
moteur:avancer(2)
assert(
	string.find(terrain:GetAttribute("Enclos"), resultat.creature.espece, 1, true),
	"la créature n'apparaît pas sur le terrain"
)

-- Soufflerie puis encaissement : la puissance puis l'argent doivent réellement monter.
-- « synchroniser » redemande le résumé complet (et prouve au passage que l'action existe).
local function resumeFrais()
	local avant = envoisEtat
	local okSync = action(joueur, "synchroniser")
	assert(okSync == true, "l'action synchroniser est refusée")
	assert(envoisEtat > avant, "synchroniser n'a renvoyé aucun état")
	return etat()
end
local puissanceAvant = resumeFrais().puissance
aller(terrain.Soufflerie)
moteur:avancer(5)
local apresSoufflerie = resumeFrais()
assert(
	apresSoufflerie.puissance > puissanceAvant,
	("la soufflerie n'a pas augmenté la puissance : %s → %s"):format(
		tostring(puissanceAvant),
		tostring(apresSoufflerie.puissance)
	)
)
local argentAvant = apresSoufflerie.argent
aller(terrain.Encaissement)
moteur:avancer(30)
local apresEncaissement = resumeFrais()
assert(
	apresEncaissement.argent > argentAvant,
	("l'encaissement n'a rien rapporté : %s → %s"):format(tostring(argentAvant), tostring(apresEncaissement.argent))
)
print(
	("     puissance %s → %s, argent %s → %s"):format(
		tostring(puissanceAvant),
		tostring(apresSoufflerie.puissance),
		tostring(argentAvant),
		tostring(apresEncaissement.argent)
	)
)
verifier("soufflerie et encaissement : puissance et argent en hausse")
local puissanceGagnee, argentGagne = apresSoufflerie.puissance, apresEncaissement.argent

-- Actions inconnues ou fausses
for _, essai in
	{
		{ "inexistante" },
		{ 42 },
		{ "acheterAvion", "nimporte" },
		{ "acheterAvion", {} },
		{ "vendre", 0 / 0 },
		{ "reclamerPalier", 1e308 },
		{ "utiliserCode", string.rep("x", 500) },
		{ "tutoriel", -1 },
		{ "reglage", "musique", "oui" },
	}
do
	local reussi = action(joueur, table.unpack(essai))
	assert(reussi == false, "action fausse acceptée : " .. tostring(essai[1]))
end
verifier("demandes fausses refusées sans erreur")

-- Achat d'un emplacement quand l'argent suffit
local okPlace, placeOuRaison = action(joueur, "acheterEmplacement")
print("     achat d'un emplacement : " .. tostring(okPlace) .. " (" .. tostring(placeOuRaison) .. ")")
-- Un achat réussi coûte vraiment de l'argent et ajoute vraiment une place
local emplacementsFinaux = etat().emplacements
if okPlace then
	assert(etat().argent < apresEncaissement.argent, "l'emplacement acheté n'a rien coûté")
	assert(emplacementsFinaux == apresEncaissement.emplacements + 1, "l'emplacement acheté n'a pas été ajouté")
else
	assert(emplacementsFinaux == apresEncaissement.emplacements, "un achat refusé a changé les emplacements")
end

-- Départ : le profil est sauvegardé
moteur:retirerJoueur(joueur)
moteur:avancer(2)
verifier("départ du joueur")
local magasins = 0
for nom, magasin in moteur.datastores do
	magasins += 1
	local enregistrement = magasin.donnees["joueur_1001"]
	assert(enregistrement, "profil non sauvegardé dans " .. nom)
	-- La fiche enregistrée dit la même chose que ce que le joueur a vécu
	local fiche = enregistrement.donnees
	assert(type(fiche) == "table", "fiche enregistrée illisible dans " .. nom)
	assert(fiche.lancers == 2, "fiche : lancers = " .. tostring(fiche.lancers))
	assert(fiche.vol == nil, "fiche : un vol en cours a été enregistré")
	assert(fiche.puissance >= puissanceGagnee, "fiche : puissance perdue (" .. tostring(fiche.puissance) .. ")")
	assert(fiche.argentTotal >= argentGagne, "fiche : gains perdus (" .. tostring(fiche.argentTotal) .. ")")
	assert(fiche.emplacements == emplacementsFinaux, "fiche : emplacements = " .. tostring(fiche.emplacements))
	assert(fiche.index[resultat.creature.espece] ~= nil, "fiche : la collection a perdu l'espèce obtenue")
	assert(fiche.index[resultatB.creature.espece] ~= nil, "fiche : la collection a perdu la deuxième espèce")
	assert(
		#fiche.enclos + #fiche.sac == 2 and fiche.enclos[1].espece == resultat.creature.espece,
		"fiche : les deux créatures obtenues ne sont pas toutes enregistrées"
	)
end
assert(magasins > 0, "aucun DataStore utilisé")
moteur:fermer()
verifier("fermeture du serveur")
print("FIN : le serveur démarre, un joueur vole, s'entraîne, encaisse, part, et rien n'échoue")
