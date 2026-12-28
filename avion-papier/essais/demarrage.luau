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
-- Amitiés de la doublure : paires "petit:grand" amies, compteur d'appels, panne simulée.
-- Seul IsFriendsWithAsync existe ici : IsFriendsWith est déprécié dans Roblox.
local amitiesEssai: { [string]: boolean } = {}
local appelsAmitie = 0
local amitieEnPanne = false
implementer("Player", "IsFriendsWithAsync", function(self, autreId)
	appelsAmitie += 1
	if amitieEnPanne then
		error("HTTP 500 (panne simulée)")
	end
	local a, b = math.min(self.UserId, autreId), math.max(self.UserId, autreId)
	return amitiesEssai[a .. ":" .. b] == true
end)
implementer("Player", "Kick", function(self, message)
	error("Kick : " .. tostring(message))
end)
implementer("Lighting", "ClearAllChildren", function(self)
	for _, enfant in self:GetChildren() do
		enfant:Destroy()
	end
end)

-- Deuxième argument « public » : le serveur démarre hors de Studio et l'essai ne contrôle que
-- ce qui en dépend (les attributs d'essai des événements doivent être ignorés), puis s'arrête.
local public = process.args[2] == "public"
-- Événement que le serveur public tire de lui-même avec la graine fixée ci-dessous. Si le serveur
-- change l'usage de son générateur, cette valeur change : relancer le mode public sans attribut
-- (troisième argument « temoin ») et la mettre à jour.
local TIRAGE_NATUREL = "lucky_skies"
if public then
	-- Tirage connu d'avance : sans cela, un attribut lu à tort pourrait passer pour le hasard.
	require("../../pipeline/lib/rbxenv").graineParDefaut = 20261228
	if process.args[3] ~= "temoin" then
		-- Posés avant le démarrage : la boucle des événements lit sa période dès son premier
		-- tour. Les deux identifiants forcés diffèrent du tirage naturel.
		local monde = game:GetService("Workspace")
		monde:SetAttribute("EssaiPeriode", 100)
		monde:SetAttribute("EssaiEvenement", "tailwind")
		monde:SetAttribute("EssaiTirage", 0.99) -- Celestial Eclipse
	end
end
local moteur = Moteur.nouveau(game, { studio = not public, debut = 20_000 * 86400 + 36000 })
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

if public then
	assert(#moteur.erreurs == 0, "erreur au démarrage du serveur public : " .. tostring(moteur.erreurs[1]))
	local CatalogueJeu = moteur:requerir(game:GetService("ReplicatedStorage").Partage.Catalogue)
	local reglage = CatalogueJeu.EVENEMENTS
	local canal = game:GetService("ReplicatedStorage"):FindFirstChild("Annonce", true)
	assert(canal, "RemoteEvent Annonce introuvable")
	local vus = {}
	moteur:signal(canal, "OnClientEvent"):Connect(function(nom, id)
		if nom == "evenement" or nom == "evenement_annonce" then
			table.insert(vus, { nom = nom, id = id, horloge = moteur.horloge })
		end
	end)
	-- Avec la période d'essai de 100 s, une annonce viendrait à 25 s : il ne doit rien venir.
	moteur:avancer(300)
	assert(#vus == 0, `serveur public : {#vus} annonce(s) avec la période d'essai, les attributs sont lus hors Studio`)
	moteur:avancer(reglage.intervalle - 300)
	assert(#vus >= 2, "serveur public : aucun événement à la période du catalogue")
	local attendue = reglage.intervalle - reglage.duree - 15
	assert(
		vus[1].nom == "evenement_annonce" and math.abs(vus[1].horloge - attendue) < 3,
		`serveur public : première annonce à {vus[1].horloge} s, {attendue} attendues`
	)
	assert(reglage.parId[vus[1].id], "serveur public : événement tiré hors du catalogue : " .. tostring(vus[1].id))
	if process.args[3] == "temoin" then
		print("TEMOIN : tirage naturel du serveur public = " .. vus[1].id)
		process.exit(0)
	end
	assert(
		vus[1].id == TIRAGE_NATUREL,
		`serveur public : événement {vus[1].id} au lieu de {TIRAGE_NATUREL} : EssaiEvenement ou EssaiTirage est lu hors Studio (ou le générateur du serveur a changé : voir TIRAGE_NATUREL)`
	)
	assert(
		vus[2].nom == "evenement" and vus[2].id == vus[1].id,
		"serveur public : l'événement lancé n'est pas celui annoncé"
	)
	assert(#moteur.erreurs == 0, "erreur du serveur public : " .. tostring(moteur.erreurs[1]))
	print("FIN (serveur public) : attributs d'essai ignorés, événement tiré à la période du catalogue")
	process.exit(0)
end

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
-- Rend le résumé, la session (amis, heure…) et le rang de l'envoi. Les envois sont
-- reconnus à leur forme : un résumé (table avec « lancers ») suivi d'une table de session.
local function dernierEnvoi(pour)
	for rang = #moteur.evenementsClient, 1, -1 do
		local envoi = moteur.evenementsClient[rang]
		local resume, seance = envoi.args[1], envoi.args[2]
		if envoi.joueur == pour and type(resume) == "table" and resume.lancers ~= nil and type(seance) == "table" then
			return resume, seance, rang
		end
	end
	return nil, nil, 0
end
local function etat()
	local resume = dernierEnvoi(joueur)
	assert(type(resume) == "table", "aucun état reçu par le joueur")
	return resume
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
local ok2, raison2 = action(joueur, "atterrir", 2, info.numero)
assert(ok2 == false and raison2 == "trop_tot", "un atterrissage immédiat doit être refusé : " .. tostring(raison2))
moteur:avancer(6)
local ok3, resultat = action(joueur, "atterrir", 99, info.numero)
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
local ok4 = action(joueur, "atterrir", 0, info.numero)
assert(ok4 == false, "un atterrissage sans vol doit être refusé")

-- Le résumé reçu par le joueur dit la même chose que le résultat du vol
do
	local e = etat()
	assert(e.lancers == 1, "le lancer n'est pas compté : " .. tostring(e.lancers))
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
-- Une demande en retard, partie avec le numéro du premier vol, ne pose pas ce vol-ci.
assert(type(info.numero) == "number" and type(infoB.numero) == "number", "numéro de vol absent")
assert(infoB.numero ~= info.numero, "deux vols portent le même numéro")
local okPerime, raisonPerime = action(joueur, "atterrir", 1, info.numero)
assert(okPerime == false, "un atterrissage avec un numéro de vol périmé a été accepté")
assert(raisonPerime == "vol_perime", "refus inattendu pour un numéro périmé : " .. tostring(raisonPerime))
-- Le vol en cours n'a pas été fermé par la demande périmée : la bonne demande, juste après,
-- est acceptée (le résumé envoyé au joueur ne contient pas le billet de vol : rien à y lire).
local okC, resultatB = action(joueur, "atterrir", 1, infoB.numero)
assert(okC, "deuxième atterrissage refusé : " .. tostring(resultatB))
assert(
	math.abs(resultatB.distance - infoB.cibles[2]) < 1e-6,
	("distance créditée %s différente de la distance annoncée pour un anneau %s"):format(
		tostring(resultatB.distance),
		tostring(infoB.cibles[2])
	)
)
assert(etat().lancers == 2, "le deuxième lancer n'est pas compté")
verifier("deuxième vol : un anneau, distance créditée = distance annoncée, numéro périmé refusé")

-- Troisième vol, sans aucun retour du joueur : au bout de son délai, le serveur le pose
-- lui-même, une seule fois, sans anneau, et le crédite. (Le 28/12/2026, l'ajout du numéro de
-- vol avait cassé ce chemin sans qu'aucun essai ne le voie : d'où ce contrôle.)
aller(terrain.PasDeTir)
local okD, infoD = action(joueur, "lancer", 0.5)
assert(okD, "troisième lancer refusé : " .. tostring(infoD))
-- Tant que ce vol est ouvert côté serveur, un autre lancer est refusé sans rien changer : c'est
-- ce que rencontre un joueur dont le client a écarté la réponse du lancer (réapparition). Le vol
-- est rendu au délai ci-dessous, et les lancers suivants de cet essai réussissent.
moteur:avancer(5)
local okDouble, raisonDouble = action(joueur, "lancer", 0.5)
assert(
	okDouble == false and raisonDouble == "deja_en_vol",
	`second lancer pendant un vol ouvert : {tostring(okDouble)} / {tostring(raisonDouble)}`
)
assert(etat().lancers == 2, "le lancer refusé a été compté")
local avantDelai = #moteur.evenementsClient
moteur:avancer(45)
local posesDOffice, resultatD = 0, nil
for rang = avantDelai + 1, #moteur.evenementsClient do
	local envoi = moteur.evenementsClient[rang]
	if envoi.joueur == joueur and envoi.args[1] == "atterrissage_force" then
		assert(
			envoi.args[3] == infoD.numero,
			`l'annonce de pose d'office ne porte pas le numéro du vol : {tostring(envoi.args[3])}`
		)
		posesDOffice += 1
		resultatD = envoi.args[2]
	end
end
assert(posesDOffice == 1, "le vol sans retour doit être posé une fois par le serveur : " .. posesDOffice)
assert(
	type(resultatD) == "table" and math.abs(resultatD.distance - infoD.cibles[1]) < 1e-6,
	"vol posé d'office : la distance sans anneau était attendue"
)
assert(etat().lancers == 3, "le vol posé d'office n'est pas compté : " .. tostring(etat().lancers))
local okTard, raisonTard = action(joueur, "atterrir", 0, infoD.numero)
assert(okTard == false and raisonTard == "pas_en_vol", "atterrissage tardif après un vol posé d'office")
verifier("troisième vol : sans retour du joueur, posé et crédité une fois par le serveur")

-- Le terrain montre la créature
moteur:avancer(2)
assert(
	string.find(terrain:GetAttribute("Enclos"), resultat.creature.espece, 1, true),
	"la créature n'apparaît pas sur le terrain"
)

-- Soufflerie puis encaissement : la puissance puis l'argent doivent réellement monter.
-- « synchroniser » redemande le résumé complet (et prouve au passage que l'action existe).
local function resumeFrais()
	local avant = #moteur.evenementsClient
	local okSync = action(joueur, "synchroniser")
	assert(okSync == true, "l'action synchroniser est refusée")
	local resume, _, rang = dernierEnvoi(joueur)
	assert(rang > avant, "synchroniser n'a renvoyé aucun état")
	return resume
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

-- Frontière de chaque action (relecture D86, important 3). La liste est écrite ici, à part
-- du serveur : nom → nombre d'arguments attendu.
local FRONTIERE = {
	lancer = 1,
	atterrir = 2,
	collecter = 0,
	synchroniser = 0,
	acheterAvion = 1,
	equiperAvion = 1,
	ameliorerSalle = 0,
	acheterEmplacement = 0,
	placer = 1,
	ranger = 1,
	vendre = 1,
	vendreTout = 1,
	meilleurEnclos = 0,
	renaitre = 0,
	reclamerQuete = 1,
	utiliserCode = 1,
	reclamerQuotidien = 0,
	reclamerPalier = 1,
	quetesDuJour = 0,
	tutoriel = 1,
	reglage = 2,
}
-- Toute action déclarée par le serveur doit figurer dans la liste (lecture du source).
do
	local lu, source = pcall(fs.readFile, "avion-papier/src/Serveur/Principal.server.luau")
	assert(lu, "source du serveur introuvable : lancer l'essai depuis la racine du dépôt")
	local declarees = {}
	for nom in string.gmatch(source, "function ACTIONS%.([%a_]+)") do
		declarees[nom] = true
	end
	local simples = string.match(source, "local SIMPLES = (%b{})")
	assert(simples, "table SIMPLES introuvable dans le serveur")
	for nom in string.gmatch(simples, "([%a_]+) = Regles%.") do
		declarees[nom] = true
	end
	local nombre = 0
	for nom in declarees do
		nombre += 1
		assert(FRONTIERE[nom] ~= nil, "action du serveur sans contrôle de frontière : " .. nom)
	end
	for nom in FRONTIERE do
		assert(declarees[nom], "action contrôlée mais absente du serveur : " .. nom)
	end
	print("     frontière : " .. nombre .. " actions déclarées, toutes contrôlées")
end
-- Hors des dalles : le temps peut avancer (pour la réserve de demandes) sans encaissement.
placer(roblox.Vector3.new(0, 3, -60))
moteur:avancer(3)
local function photo()
	local e = resumeFrais()
	local avions = 0
	for _ in e.avions do
		avions += 1
	end
	return table.concat({
		e.argent,
		e.emplacements,
		e.avion,
		avions,
		#e.enclos,
		#e.sac,
		e.puissance,
		e.renaissances,
		e.niveauSalle,
		e.lancers,
	}, "|")
end
local avantFrontiere = photo()
local demandes = 0
local function refuse(raisonAttendue: string?, ...)
	demandes += 1
	if demandes % 6 == 0 then
		moteur:avancer(1) -- la réserve de demandes se recharge
	end
	local reussi, raison = action(joueur, ...)
	local nom = tostring((...))
	assert(reussi == false, "demande acceptée à tort : " .. nom)
	if raisonAttendue then
		assert(
			raison == raisonAttendue,
			("%s : refus « %s » au lieu de « %s »"):format(nom, tostring(raison), raisonAttendue)
		)
	end
end
for nom, arite in FRONTIERE do
	-- un argument de trop
	local trop = { nom }
	for k = 1, arite + 1 do
		trop[k + 1] = 1
	end
	refuse("arguments_invalides", table.unpack(trop))
	-- un argument de moins
	if arite >= 1 then
		local moins = { nom }
		for k = 1, arite - 1 do
			moins[k + 1] = 1
		end
		refuse("arguments_invalides", table.unpack(moins))
	end
end
refuse("hors_encaissement", "collecter")
refuse("filtre_invalide", "vendreTout", "tout")
refuse(nil, "equiperAvion", "inconnu")
refuse(nil, "equiperAvion", "cahier") -- avion réel, non possédé
refuse(nil, "acheterAvion", "inconnu")
refuse(nil, "acheterAvion", "legende") -- avion réel, hors de prix à ce stade
refuse(nil, "placer", 999)
refuse(nil, "ranger", 999)
refuse(nil, "vendre", 999)
refuse(nil, "renaitre")
refuse(nil, "reclamerQuete", "inconnue")
refuse(nil, "reclamerPalier", 0)
refuse("valeur_invalide", "tutoriel", 1.5)
refuse("valeur_invalide", "tutoriel", 4)
refuse(nil, "reglage", "inconnu", true)
refuse(nil, "lancer", 0.5)
refuse("pas_en_vol", "atterrir", 1, 1)
assert(photo() == avantFrontiere, "une demande refusée a changé le profil : " .. avantFrontiere .. " → " .. photo())
verifier("frontière : arguments en trop ou en moins refusés, aucun effet d'une demande refusée")

-- Réserve de demandes : une rafale est freinée, puis le joueur est de nouveau servi.
moteur:avancer(5)
local freinees = 0
for _ = 1, 40 do
	local _, raison = action(joueur, "synchroniser")
	if raison == "trop_de_demandes" then
		freinees += 1
	end
end
assert(freinees >= 15 and freinees <= 20, "rafale de 40 demandes : " .. freinees .. " freinées (20 attendues)")
moteur:avancer(5)
assert(action(joueur, "synchroniser") == true, "le joueur n'est plus servi après une rafale")
verifier("réserve de demandes : rafale freinée (" .. freinees .. " sur 40), service rétabli ensuite")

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

-- Amis présents (relecture D86, important 5)
local function amisAnnonces(): number
	local _, seance = dernierEnvoi(joueur)
	return seance.amis
end
assert(amisAnnonces() == 0, "aucun ami ne devrait être compté pour un joueur seul")
local revenuSeul = resumeFrais().revenu
amitiesEssai["1001:1002"] = true
local ami = ajouterJoueur("Ami", 1002)
moteur:avancer(2)
assert(amisAnnonces() == 1, "l'ami présent n'est pas compté : " .. tostring(amisAnnonces()))
assert(appelsAmitie == 1, "une paire de joueurs doit être demandée une seule fois : " .. appelsAmitie)
assert(etat().revenu > revenuSeul, "le revenu n'augmente pas avec un ami présent")
-- Panne passagère à l'arrivée d'un troisième joueur : l'amitié connue n'est pas perdue.
amitieEnPanne = true
ajouterJoueur("Inconnu", 1003)
moteur:avancer(2)
assert(amisAnnonces() == 1, "une panne passagère a fait perdre l'ami présent : " .. tostring(amisAnnonces()))
-- Tant que la panne dure, les deux paires restées inconnues (1001-1003 et 1002-1003) sont
-- redemandées, mais trois fois au plus : pas de boucle sans fin.
local appelsPendantPanne = appelsAmitie
moteur:avancer(300)
local rappels = appelsAmitie - appelsPendantPanne
assert(rappels > 0, "les paires inconnues ne sont jamais redemandées")
assert(rappels <= 6, "le rappel d'amitié ne s'arrête jamais : " .. rappels .. " appels")
assert(amisAnnonces() == 1, "les rappels ont changé le décompte à tort")
amitieEnPanne = false
-- L'ami s'en va : le décompte retombe.
moteur:retirerJoueur(ami)
moteur:avancer(2)
assert(amisAnnonces() == 0, "l'ami parti est encore compté : " .. tostring(amisAnnonces()))
verifier("amis présents : paire demandée une fois, panne sans perte, rappel borné, départ")

-- Vols et créatures que le contrôle des événements ajoute au joueur (comptés à la sauvegarde).
local volsEvenements, creaturesEvenements = 0, 0

-- Événements de serveur (D95) : tirage au sort, annonce quinze secondes avant, bonus de revenus
-- payé pour les seules secondes de l'événement. Les règles des fenêtres sont essayées à part
-- (`essais/evenements.luau`) ; ici on vérifie que le serveur les branche bien.
-- Les comptes se font sur l'état complet du joueur (« synchroniser ») : il porte l'heure exacte
-- du dernier calcul des gains, ce qui rend le contrôle indépendant de l'ordre des tâches.
do
	local CatalogueJeu = moteur:requerir(game:GetService("ReplicatedStorage").Partage.Catalogue)
	local reglage = CatalogueJeu.EVENEMENTS
	-- Chaque événement du catalogue a son bandeau en clair (sinon le joueur lirait une clé).
	local TextesJeu = moteur:requerir(game:GetService("ReplicatedStorage").Partage.Textes)
	for _, id in reglage.ordre do
		assert(TextesJeu.t("evenement_" .. id) ~= "evenement_" .. id, "bandeau absent pour l'événement " .. id)
	end
	assert(
		TextesJeu.t("evenement_annonce", "Coin Shower", 15) == "Coin Shower in 15 s!",
		"texte d'annonce inattendu : " .. TextesJeu.t("evenement_annonce", "Coin Shower", 15)
	)
	local annonce = game:GetService("ReplicatedStorage"):FindFirstChild("Annonce", true)
	assert(annonce, "RemoteEvent Annonce introuvable")
	local annonces = {}
	moteur:signal(annonce, "OnClientEvent"):Connect(function(nom, a, b)
		if nom == "evenement" or nom == "evenement_annonce" then
			table.insert(annonces, { nom = nom, id = a, heure = b, horloge = moteur.horloge })
		end
	end)
	local function attendre(nom, id, limite)
		local depuis = #annonces
		for _ = 1, limite do
			moteur:avancer(1)
			for rang = depuis + 1, #annonces do
				local vu = annonces[rang]
				if vu.nom == nom and (id == false or vu.id == id) then
					return vu
				end
			end
		end
		error(`événement : « {nom} » ({tostring(id)}) jamais reçu en {limite} s`)
	end
	local function releve(pour)
		local accepte = action(pour or joueur, "synchroniser")
		assert(accepte, "synchroniser refusé pendant le contrôle des événements")
		local resume, seance = dernierEnvoi(pour or joueur)
		return {
			heure = resume.dernierPassage,
			fortune = resume.argent + resume.tirelire,
			revenu = resume.revenu,
			evenement = seance.evenement,
			fin = seance.finEvenement,
			annonce = seance.annonce,
			heureAnnonce = seance.heureAnnonce,
			horloge = seance.heure,
			secondes = seance.secondes,
		}
	end

	-- A. Coin Shower forcé : annonce, début, revenu, fin, et le compte exact des gains
	local _, seance = dernierEnvoi(joueur)
	if seance and seance.evenement then
		moteur:avancer(reglage.duree + 2)
	end
	workspace:SetAttribute("EssaiEvenement", "coin_shower")
	local prevenu = attendre("evenement_annonce", "coin_shower", 2 * reglage.intervalle)
	local avant = releve()
	assert(avant.evenement == nil, "l'événement est actif dès son annonce")
	assert(
		avant.annonce == "coin_shower" and avant.heureAnnonce == prevenu.heure,
		"l'état complet ne porte pas l'annonce en attente"
	)
	assert(avant.revenu > 0, "revenu ordinaire attendu avant l'événement")
	local debut = attendre("evenement", "coin_shower", 20)
	local delai = debut.horloge - prevenu.horloge
	assert(math.abs(delai - 15) < 0.01, `annonce {delai} s avant le début, 15 attendues`)
	assert(debut.heure - prevenu.heure == reglage.duree, "l'heure annoncée n'est pas celle du début")
	moteur:avancer(30)
	local pendant = releve()
	assert(pendant.evenement == "coin_shower", "l'état envoyé au joueur ne porte pas l'événement")
	assert(pendant.annonce == nil, "l'annonce reste dans l'état après le début de l'événement")
	assert(pendant.fin == debut.heure, "l'état et l'annonce ne donnent pas la même heure de fin")
	assert(
		pendant.revenu > avant.revenu
			and math.abs(pendant.revenu - avant.revenu * reglage.parId.coin_shower.revenu) <= 0.5,
		`revenu pendant Coin Shower : {pendant.revenu} pour {avant.revenu} d'ordinaire`
	)
	local fin = attendre("evenement", nil, 40)
	local dure = fin.horloge - debut.horloge
	assert(
		dure > reglage.duree - 0.01 and dure < reglage.duree + 1.01,
		`fin de l'événement {dure} s après son début, {reglage.duree} attendues`
	)
	moteur:avancer(10)
	local apres = releve()
	assert(apres.evenement == nil, "l'événement fini est encore annoncé dans l'état")
	assert(apres.revenu == avant.revenu, "le revenu ne revient pas à l'ordinaire après l'événement")
	-- Le bonus est payé pour la durée de l'événement exactement, ni plus ni moins.
	assert(avant.heure < debut.heure - reglage.duree and apres.heure > debut.heure, "relevés mal placés")
	local gagne = apres.fortune - avant.fortune
	local attendu = (apres.heure - avant.heure) * avant.revenu + reglage.duree * (pendant.revenu - avant.revenu)
	assert(gagne == attendu, `gain sur la période : {gagne}, attendu {attendu}`)
	-- Jamais d'événement dans l'état à partir de son heure de fin
	assert(not (apres.evenement and apres.horloge >= debut.heure), "événement périmé dans l'état")

	-- B. Période d'essai et tirage par les chances du catalogue. Avec 100 s de période, l'annonce
	-- suivante vient 25 s après la fin de l'événement en cours, soit 85 s après son début.
	-- Tirage 0,31 : Lucky Skies (Tailwind couvre [0 ; 0,30[, Lucky Skies [0,30 ; 0,55[).
	workspace:SetAttribute("EssaiEvenement", nil)
	workspace:SetAttribute("EssaiTirage", 0.31)
	local tire = attendre("evenement_annonce", "lucky_skies", reglage.intervalle + 5)
	workspace:SetAttribute("EssaiPeriode", 100)
	-- Un joueur qui arrive pendant l'annonce la reçoit dans son état
	moteur:avancer(4)
	local arrivant = ajouterJoueur("Arrivant", 1004)
	moteur:avancer(2)
	local _, accueil = dernierEnvoi(arrivant)
	assert(type(accueil) == "table", "l'arrivant n'a reçu aucun état")
	assert(
		accueil.annonce == "lucky_skies" and accueil.heureAnnonce == tire.heure and accueil.evenement == nil,
		"l'arrivant ne reçoit pas l'annonce en attente : " .. tostring(accueil.annonce)
	)
	local lance = attendre("evenement", "lucky_skies", 20)
	assert(math.abs(lance.horloge - tire.horloge - 15) < 0.01, "le tirage n'est pas annoncé 15 s avant")
	local _, enCours = dernierEnvoi(arrivant)
	assert(
		enCours.evenement == "lucky_skies" and enCours.annonce == nil,
		"l'arrivant ne reçoit pas le début de l'événement"
	)
	moteur:retirerJoueur(arrivant)

	-- C. Tirage sans résultat (nombre hors de [0 ; 1[) : le tour passe sans annonce ni événement,
	-- puis la boucle reprend. Tirage 0 : Tailwind.
	-- Un identifiant forcé inconnu du catalogue est ignoré en même temps : aucune fenêtre ne
	-- peut porter un événement que les règles refuseraient (relecture indépendante du 28/12).
	workspace:SetAttribute("EssaiEvenement", "fete_inconnue")
	workspace:SetAttribute("EssaiTirage", 2)
	local avantVide = #annonces
	moteur:avancer(100) -- jusqu'à 100 s après le début : fin de Lucky Skies comprise
	for rang = avantVide + 1, #annonces do
		local vu = annonces[rang]
		assert(
			vu.nom == "evenement" and vu.id == nil,
			"tirage sans résultat : un événement a été annoncé ou lancé"
		)
	end
	workspace:SetAttribute("EssaiEvenement", nil)
	workspace:SetAttribute("EssaiTirage", 0)
	local reprise = attendre("evenement_annonce", "tailwind", 100)
	local ecart = reprise.horloge - lance.horloge
	assert(
		math.abs(ecart - 185) < 0.01,
		`période d'essai : annonce {ecart} s après le début précédent, 185 attendues`
	)
	attendre("evenement", "tailwind", 20)
	attendre("evenement", nil, reglage.duree + 5)

	-- D. Frontières de temps (relecture D101, deuxième passage). L'horloge du serveur avance d'une
	-- seconde sans que le battement passe (`moteur.debut += 1`) : une seconde de gains est alors
	-- due au moment où l'action arrive. La période d'essai de 100 s reste en place.
	local function secondeSansBattement()
		moteur.debut += 1
	end
	local function jusqua(heure)
		while moteur:maintenant() < heure do
			moteur:avancer(1)
		end
	end
	local function voler(qualite)
		aller(terrain.PasDeTir)
		local accepte, info = action(joueur, "lancer", qualite)
		assert(accepte, "lancer refusé pendant le contrôle des événements : " .. tostring(info))
		volsEvenements += 1
		return info
	end
	local function poser(info)
		local accepte, resultat = action(joueur, "atterrir", 0, info.numero)
		assert(accepte, "atterrissage refusé pendant le contrôle des événements : " .. tostring(resultat))
		creaturesEvenements += 1
		return resultat
	end

	-- D1. Récompense qui ajoute une créature (palier de 20 minutes : un géant) avec une seconde
	-- due : cette seconde est payée à l'ancien taux, avant que l'enclos change.
	workspace:SetAttribute("EssaiTirage", nil)
	workspace:SetAttribute("EssaiEvenement", "tailwind") -- sans effet sur le revenu
	while releve().secondes < 1201 do
		moteur:avancer(5)
	end
	local avantPalier = releve()
	secondeSansBattement()
	local heurePalier = moteur:maintenant()
	assert(heurePalier > avantPalier.heure, "aucune seconde due avant la récompense : contrôle sans objet")
	local okPalier, lotPalier = action(joueur, "reclamerPalier", 3)
	assert(okPalier, "palier de 20 minutes refusé : " .. tostring(lotPalier))
	creaturesEvenements += 1
	moteur:avancer(2)
	local apresPalier = releve()
	assert(
		apresPalier.revenu > avantPalier.revenu,
		"le géant du palier n'augmente pas le revenu : contrôle sans objet"
	)
	-- Jusqu'à l'heure de la récompense : l'ancien taux. Ensuite : le nouveau.
	local attenduPalier = (heurePalier - avantPalier.heure) * avantPalier.revenu
		+ (apresPalier.heure - heurePalier) * apresPalier.revenu
	assert(
		apresPalier.fortune - avantPalier.fortune == attenduPalier,
		`récompense : gain {apresPalier.fortune - avantPalier.fortune}, attendu {attenduPalier} (les secondes dues se paient à l'ancien taux)`
	)

	-- D2. Lancer à l'heure de fin de Tailwind, avant le battement : distance ordinaire.
	local vent = attendre("evenement", "tailwind", 220)
	jusqua(vent.heure - 1)
	assert(releve().evenement == "tailwind", "Tailwind devrait être actif à sa dernière seconde")
	secondeSansBattement()
	assert(moteur:maintenant() == vent.heure, "l'horloge d'essai n'est pas à l'heure de fin")
	local auBord = voler(0.5)
	moteur:avancer(8)
	poser(auBord)
	assert(releve().evenement == nil, "Tailwind encore actif après sa fin")
	local temoin = voler(0.5)
	assert(
		auBord.cibles[1] == temoin.cibles[1],
		`lancer à l'heure de fin : distance {auBord.cibles[1]}, ordinaire {temoin.cibles[1]} (le vent expiré ne doit plus compter)`
	)
	moteur:avancer(8)
	poser(temoin)

	-- D3. Atterrissage à l'heure de fin de Coin Shower, avant le battement : la dernière seconde
	-- est payée au tarif de l'événement, avec l'enclos d'avant l'atterrissage.
	workspace:SetAttribute("EssaiEvenement", "coin_shower")
	local pluie = attendre("evenement", "coin_shower", 220)
	jusqua(pluie.heure - 12)
	local enVol = voler(0.5)
	jusqua(pluie.heure - 1)
	local avantPose = releve()
	assert(
		avantPose.evenement == "coin_shower" and avantPose.heure < pluie.heure,
		"relevé d'avant l'atterrissage mal placé"
	)
	secondeSansBattement()
	assert(moteur:maintenant() == pluie.heure, "l'horloge d'essai n'est pas à l'heure de fin de Coin Shower")
	poser(enVol)
	local apresPose = releve()
	assert(apresPose.heure == pluie.heure, "l'atterrissage n'a pas soldé les gains jusqu'à son heure")
	local attenduPose = (pluie.heure - avantPose.heure) * avantPose.revenu
	assert(
		apresPose.fortune - avantPose.fortune == attenduPose,
		`atterrissage à l'heure de fin : gain {apresPose.fortune - avantPose.fortune}, attendu {attenduPose} (jusqu'à la fin au tarif de l'événement, avec l'enclos d'avant)`
	)

	-- D4. Solde refusé (l'heure du serveur est en retard sur le profil) : toute action qui
	-- change le revenu est refusée, rien n'est perdu, et tout repart quand le solde repasse.
	workspace:SetAttribute("EssaiEvenement", "tailwind")
	attendre("evenement", nil, 80)
	local crochet = game:GetService("ServerStorage"):FindFirstChild("EssaiStudio")
	assert(crochet, "crochet EssaiStudio introuvable")
	local _, vivant = moteur:callback(crochet, "OnInvoke")(joueur, "lire")
	assert(type(vivant) == "table" and vivant.dernierPassage, "profil vivant illisible")
	-- Un vol est en cours quand le solde tombe en panne : son atterrissage doit être refusé.
	local volPanne = voler(0.5)
	moteur:avancer(8)
	local avantPanne = releve()
	local enclosAvant, sacAvant = #vivant.enclos, #vivant.sac
	vivant.dernierPassage = moteur:maintenant() + 3600
	for _, essai in
		{ { "meilleurEnclos" }, { "reclamerPalier", 1 }, { "reclamerQuotidien" }, { "vendreTout", "commun" } }
	do
		local accepte, raison = action(joueur, table.unpack(essai))
		assert(
			accepte == false and raison == "gains_non_calcules",
			`solde refusé : l'action {essai[1]} devait être refusée, reçu {tostring(accepte)} / {tostring(raison)}`
		)
	end
	-- Atterrissage pendant le solde refusé (relecture indépendante du 28/12/2026) : les règles le
	-- refusent pour la même raison, aucune créature n'est ajoutée et le joueur n'est pas laissé en vol.
	local pose, raisonPose = action(joueur, "atterrir", 0, volPanne.numero)
	assert(
		pose == false,
		`solde refusé : l'atterrissage devait être refusé, reçu {tostring(pose)} / {tostring(raisonPose)}`
	)
	assert(vivant.vol == nil, "solde refusé : le joueur est resté en vol après l'atterrissage refusé")
	volsEvenements -= 1 -- vol annulé : il n'est pas compté dans les lancers de la fiche
	moteur:avancer(3) -- trois battements en échec pour ce joueur : le serveur continue
	assert(
		#moteur.erreurs == 0,
		"le battement d'une session en échec a levé une erreur : " .. tostring(moteur.erreurs[1])
	)
	assert(#vivant.enclos == enclosAvant and #vivant.sac == sacAvant, "l'enclos a changé pendant un solde refusé")
	vivant.dernierPassage = avantPanne.heure
	moteur:avancer(1)
	local apresPanne = releve()
	assert(
		apresPanne.fortune - avantPanne.fortune == (apresPanne.heure - avantPanne.heure) * avantPanne.revenu,
		`solde refusé puis repris : gain {apresPanne.fortune - avantPanne.fortune} pour {apresPanne.heure - avantPanne.heure} s à {avantPanne.revenu}`
	)
	-- Départ pendant un solde refusé (même relecture) : la fiche part telle quelle, sans erreur ;
	-- rien n'est dû quand l'heure du serveur est en retard sur le profil.
	local partant = ajouterJoueur("Partant", 1005)
	moteur:avancer(1)
	local _, fichePartant = moteur:callback(crochet, "OnInvoke")(partant, "lire")
	assert(type(fichePartant) == "table" and fichePartant.dernierPassage, "profil du partant illisible")
	local enclosPartant, argentPartant = #fichePartant.enclos, fichePartant.argent
	local horsDelai = moteur:maintenant() + 3600
	fichePartant.dernierPassage = horsDelai
	moteur:retirerJoueur(partant)
	moteur:avancer(2)
	assert(
		#moteur.erreurs == 0,
		"le départ pendant un solde refusé a levé une erreur : " .. tostring(moteur.erreurs[1])
	)
	local fichesPartant = 0
	for nom, magasin in moteur.datastores do
		local enregistrement = magasin.donnees["joueur_1005"]
		assert(enregistrement, "départ pendant un solde refusé : profil non sauvegardé dans " .. nom)
		local fiche = enregistrement.donnees
		assert(
			fiche.dernierPassage == horsDelai and #fiche.enclos == enclosPartant and fiche.argent == argentPartant,
			"départ pendant un solde refusé : la fiche enregistrée a été modifiée"
		)
		fichesPartant += 1
	end
	assert(fichesPartant > 0, "départ pendant un solde refusé : aucun magasin de données")
	workspace:SetAttribute("EssaiPeriode", nil)
	workspace:SetAttribute("EssaiEvenement", nil)
	workspace:SetAttribute("EssaiTirage", nil)
end
verifier(
	"événements : annonce, état des arrivants, bonus borné, tirage par les chances, tour vide, frontières de temps, solde refusé"
)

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
	assert(fiche.lancers == 3 + volsEvenements, "fiche : lancers = " .. tostring(fiche.lancers))
	assert(fiche.vol == nil, "fiche : un vol en cours a été enregistré")
	assert(fiche.puissance >= puissanceGagnee, "fiche : puissance perdue (" .. tostring(fiche.puissance) .. ")")
	assert(fiche.argentTotal >= argentGagne, "fiche : gains perdus (" .. tostring(fiche.argentTotal) .. ")")
	assert(fiche.emplacements == emplacementsFinaux, "fiche : emplacements = " .. tostring(fiche.emplacements))
	assert(fiche.index[resultat.creature.espece] ~= nil, "fiche : la collection a perdu l'espèce obtenue")
	assert(fiche.index[resultatB.creature.espece] ~= nil, "fiche : la collection a perdu la deuxième espèce")
	assert(
		#fiche.enclos + #fiche.sac == 3 + creaturesEvenements and fiche.enclos[1].espece == resultat.creature.espece,
		"fiche : les trois créatures obtenues ne sont pas toutes enregistrées"
	)
end
assert(magasins > 0, "aucun DataStore utilisé")
moteur:fermer()
verifier("fermeture du serveur")
print("FIN : le serveur démarre, un joueur vole, s'entraîne, encaisse, part, et rien n'échoue")
