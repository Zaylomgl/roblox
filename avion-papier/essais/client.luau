--[[
	Essai hors Roblox du vol CÔTÉ JOUEUR : le vrai code de Client/VolClient.luau et de
	Client/Eclosion.luau tourne dans le moteur simulé du dépôt (pipeline/lib/moteur.luau),
	du lancer jusqu'au retour au repos, y compris quand ça se passe mal : erreur en plein vol,
	erreur dans l'éclosion, réapparition du personnage à chaque moment, avion posé d'office.

	Ce qui est vrai ici : VolClient, Eclosion, Essais, et tout Partage sauf Bestiaire.
	Ce qui est doublé (essais/doublures/) : l'interface, les effets, les sons, l'état du
	joueur (pas de réseau), la fabrique de créatures et les commandes du personnage.

	Ce que cet essai attrape : erreurs d'exécution, choses laissées derrière soi (anneaux,
	voile, écoutes), caméra ou commandes non rendues, boutons tactiles restés enfoncés.
	Ce qu'il n'attrape pas : le rendu, la physique, le réseau, la sensation de jeu. Une
	réussite ici ne dit pas que c'est beau ni que Roblox se comporte pareil.

	Depuis la racine du dépôt :
	  rojo build avion-papier -o /tmp/avion-papier.rbxl
	  lune run avion-papier/essais/client /tmp/avion-papier.rbxl
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Moteur = require("../../pipeline/lib/moteur")

local Vector3, CFrame, Enum, Instance = roblox.Vector3, roblox.CFrame, roblox.Enum, roblox.Instance

local chemin = process.args[1] or "/tmp/avion-papier.rbxl"
local game = roblox.deserializePlace(fs.readFile(chemin))

--------------------------------------------------------------------------------
-- Ce que Lune n'a pas : coquilles minimales
--------------------------------------------------------------------------------
local function methode(classe, nom, f)
	pcall(roblox.implementMethod, classe, nom, f)
end
local function propriete(classe, nom, lire, ecrire)
	pcall(roblox.implementProperty, classe, nom, lire, ecrire)
end
for _, classe in { "Model", "Part" } do
	methode(classe, "PivotTo", function(self, cf)
		if self.ClassName ~= "Model" then
			self.CFrame = cf
		elseif self.PrimaryPart then
			self.PrimaryPart.CFrame = cf
		end
	end)
end
local touchesClavier: { [string]: boolean } = {}
methode("UserInputService", "IsKeyDown", function(_, code)
	return touchesClavier[code.Name] == true
end)
methode("UserInputService", "GetGamepadState", function()
	return {}
end)
local moteur = Moteur.nouveau(game, { studio = true })
propriete("Player", "CharacterAdded", function(instance)
	return moteur:signal(instance, "CharacterAdded")
end)
propriete("UserInputService", "InputBegan", function(instance)
	return moteur:signal(instance, "InputBegan")
end)

local workspace = game:GetService("Workspace")
local players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
UserInputService.TouchEnabled = true -- écran tactile : les flèches de pilotage s'affichent
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Client
local Partage = game:GetService("ReplicatedStorage").Partage

--------------------------------------------------------------------------------
-- Doublures : on remplace le source de cinq modules, le reste est celui du jeu
--------------------------------------------------------------------------------
local function lire(fichier: string): string
	local reussi, texte = pcall(fs.readFile, "avion-papier/essais/doublures/" .. fichier .. ".luau")
	assert(reussi, "doublure introuvable (" .. fichier .. ") : lancer l'essai depuis la racine du dépôt")
	return texte
end
Client.UI.Source = lire("UI")
Client.Effets.Source = lire("Effets")
Client.Sons.Source = lire("Sons")
Client.Etat.Source = lire("Etat")
Partage.Bestiaire.Source = lire("Bestiaire")

--------------------------------------------------------------------------------
-- Le joueur, son personnage, sa caméra, son terrain
--------------------------------------------------------------------------------
local ID = 1001
local joueur = Instance.new("Player")
joueur.Name = "Essai"
joueur.UserId = ID
local scripts = Instance.new("Folder")
scripts.Name = "PlayerScripts"
scripts.Parent = joueur
local moduleCommandes = Instance.new("ModuleScript")
moduleCommandes.Name = "PlayerModule"
moduleCommandes.Source = lire("PlayerModule")
moduleCommandes.Parent = scripts
joueur.Parent = players
players.LocalPlayer = joueur

local camera = Instance.new("Camera")
camera.Parent = workspace
workspace.CurrentCamera = camera

local terrains = Instance.new("Folder")
terrains.Name = "Terrains"
terrains.Parent = workspace
local terrain = Instance.new("Folder")
terrain.Name = "Terrain1"
terrain:SetAttribute("Proprietaire", ID)
terrain:SetAttribute("Indice", 1)
terrain.Parent = terrains

local Ambiances = moteur:requerir(Partage.Ambiances)
local Catalogue = moteur:requerir(Partage.Catalogue)
local Decollage = moteur:requerir(Partage.Decollage)
local M = Ambiances.MONDE
local cx = Ambiances.xTerrain(1)
local pasDeTir = Vector3.new(cx, M.hauteurPasDeTir, M.zPasDeTir)
local depart = Vector3.new(cx, 7, M.zPasDeTir + 5)

local humanoide
local function nouveauPersonnage()
	local ancien = joueur.Character
	local perso = Instance.new("Model")
	perso.Name = "Essai"
	local racine = Instance.new("Part")
	racine.Name = "HumanoidRootPart"
	racine.Position = pasDeTir
	racine.Parent = perso
	perso.PrimaryPart = racine
	humanoide = Instance.new("Humanoid")
	humanoide.Parent = perso
	perso.Parent = workspace
	joueur.Character = perso
	if ancien then
		ancien:Destroy()
		moteur:signal(joueur, "CharacterAdded"):Fire(perso) -- réapparition
	end
end
nouveauPersonnage()

local UI = moteur:requerir(Client.UI)
local Effets = moteur:requerir(Client.Effets)
local Etat = moteur:requerir(Client.Etat)
local Bestiaire = moteur:requerir(Partage.Bestiaire)
local commandes = moteur:requerir(moduleCommandes).journal
local VolClient = moteur:requerir(Client.VolClient)

--------------------------------------------------------------------------------
-- Outils de l'essai
--------------------------------------------------------------------------------
local echecs, controles = 0, 0
local scenario = ""
local function attendre(nom: string, condition: boolean, detail: any?)
	controles += 1
	if not condition then
		echecs += 1
		print("ÉCHEC [" .. scenario .. "] " .. nom .. (if detail ~= nil then " (" .. tostring(detail) .. ")" else ""))
	end
end

local PAS = 1 / 30
local signalImage = moteur:signal(RunService, "RenderStepped")
local signalAppui = moteur:signal(UserInputService, "InputBegan")
local function avancer(secondes: number, aChaqueImage: (() -> ())?)
	for _ = 1, math.floor(secondes / PAS + 0.5) do
		moteur:avancer(PAS, PAS)
		signalImage:Fire(PAS)
		if aChaqueImage then
			aChaqueImage()
		end
	end
end
local function branchees(signal): number
	local nombre = 0
	for _, connexion in signal._connexions do
		if connexion.Connected then
			nombre += 1
		end
	end
	return nombre
end
local function journalContient(texte: string, apres: number?): boolean
	for i = (apres or 0) + 1, #moteur.journal do
		local ligne = moteur.journal[i]
		if string.find(ligne, texte, 1, true) then
			return true
		end
	end
	return false
end
local function dossier(nom: string)
	return workspace:FindFirstChild(nom)
end

moteur:spawn(VolClient.demarrer)
avancer(0.5)
scenario = "mise en place"
attendre("le client démarre sans erreur", #moteur.erreurs == 0, moteur.erreurs[1])
attendre("le joueur est vu sur son pas de tir", VolClient.surPasDeTir == true)
local baseImage, baseAppui = branchees(signalImage), branchees(signalAppui)

-- Une espèce de la rareté la plus courante : l'éclosion la plus courte (environ 3,7 s).
local especes = {}
for id, espece in Catalogue.ESPECES do
	if espece.rarete == Catalogue.RARETES[1].id then
		table.insert(especes, id)
	end
end
table.sort(especes)
assert(#especes > 0, "aucune espèce de la rareté la plus courante dans le catalogue")
local function resultatVol()
	return {
		distance = 410,
		creature = { espece = especes[1], taille = "normal", mutation = "aucune" },
		destination = "enclos",
	}
end

-- L'état « au repos, tout rendu » : ce que le joueur doit retrouver après CHAQUE sortie.
local function propre(sauf: { [string]: boolean }?)
	sauf = sauf or {}
	attendre("phase au repos", VolClient.phase == "repos", VolClient.phase)
	attendre("plus « en vol »", Etat.enVol == false)
	attendre("anneaux du vol détruits (plus de dossier AnneauxLocaux)", dossier("AnneauxLocaux") == nil)
	attendre("scène d'éclosion détruite (plus de dossier Eclosion)", dossier("Eclosion") == nil)
	local voile = UI.trouver("Eclosion")
	attendre("voile d'écran de l'éclosion détruit", voile == nil or voile.Detruit == true)
	attendre("caméra rendue au joueur", camera.CameraType == Enum.CameraType.Custom, camera.CameraType)
	attendre("champ de vision normal", camera.FieldOfView == 70, camera.FieldOfView)
	if not sauf.sujet then
		attendre("la caméra suit le personnage du moment", camera.CameraSubject == humanoide)
	end
	if not sauf.commandes then
		attendre("commandes du personnage rendues", commandes.actives == true)
	end
	attendre("traits de vitesse remis à zéro", Effets.derniereVitesse == 0, Effets.derniereVitesse)
	attendre("affichage du vol caché", UI.trouver("Vol").Visible == false)
	attendre(
		"flèches tactiles cachées",
		UI.trouver("Gauche").Visible == false and UI.trouver("Droite").Visible == false
	)
	attendre(
		"écoute de l'appui débranchée (rien ne reste branché)",
		branchees(signalAppui) == baseAppui,
		branchees(signalAppui)
	)
	attendre(
		"suivi de caméra débranché (rien ne reste branché)",
		branchees(signalImage) == baseImage,
		branchees(signalImage)
	)
	attendre("aucune erreur non rattrapée", #moteur.erreurs == 0, moteur.erreurs[1])
end

local numeroVol = 0
local coque
-- Lance un vol : deux appuis sur THROW (jauge, puis lancer). Le « serveur » répond aussitôt,
-- ou après une attente si options.attenteAtterrir ou options.attenteLancer est donné.
local function lancerVol(options: { attenteAtterrir: number?, attenteLancer: number?, avionNonReplique: boolean? }?)
	local attente = options and options.attenteAtterrir
	local attenteLancer = options and options.attenteLancer
	numeroVol += 1
	local numero = numeroVol
	local ancien = dossier("Avion_" .. ID)
	if ancien then
		ancien:Destroy()
	end
	local avion = Instance.new("Model")
	avion.Name = "Avion_" .. ID
	coque = Instance.new("Part")
	coque.Name = "Coque"
	coque.CFrame = CFrame.new(depart)
	coque.Parent = avion
	avion.PrimaryPart = coque
	if not (options and options.avionNonReplique) then
		avion.Parent = workspace
	end
	Etat.repondre = function(nom)
		if nom == "lancer" then
			if attenteLancer then
				moteur:wait(attenteLancer)
			end
			return true,
				{
					avion = avion,
					depart = depart,
					distanceBase = 400,
					anneauxMax = 3,
					cibles = { 400, 410, 420, 430 },
					duree = 3,
					numero = numero,
				}
		elseif nom == "atterrir" then
			if attente then
				moteur:wait(attente)
			end
			return true, resultatVol()
		end
		return false, "non_prevu"
	end
	local bouton = UI.trouver("Lancer")
	moteur:spawn(bouton.Action)
	avancer(0.3)
	attendre("la jauge s'ouvre", VolClient.phase == "jauge", VolClient.phase)
	moteur:spawn(bouton.Action)
	return numero
end
local function derniereDemande()
	return Etat.demandes[#Etat.demandes]
end

local DUREE_VOL = 3
local DECOLLAGE = Decollage.DUREE

--------------------------------------------------------------------------------
scenario = "1. vol normal, décollage compris, puis éclosion"
do
	local numero = lancerVol()
	-- Décollage : l'avion recule, ne saute pas, et se retrouve sur son point de départ.
	local zMin, sautMax, precedente = depart.Z, 0, coque.CFrame.Position
	avancer(DECOLLAGE - PAS, function()
		local p = coque.CFrame.Position
		zMin = math.min(zMin, p.Z)
		sautMax = math.max(sautMax, (p - precedente).Magnitude)
		precedente = p
	end)
	attendre("décollage : l'avion recule d'au moins 2 studs", depart.Z - zMin >= 2, depart.Z - zMin)
	attendre("décollage : le recul reste sous sa borne", depart.Z - zMin <= Decollage.RECUL + 0.5, depart.Z - zMin)
	attendre("décollage : aucun saut de plus de 3,5 studs par image", sautMax <= 3.5, sautMax)
	avancer(3 * PAS)
	attendre("après le décollage l'avion a repris sa trajectoire", coque.CFrame.Position.Z > depart.Z)
	attendre("en vol : phase « vol »", VolClient.phase == "vol", VolClient.phase)
	local anneaux = dossier("AnneauxLocaux")
	attendre("en vol : trois anneaux dans le monde", anneaux ~= nil and #anneaux:GetChildren() == 3)
	attendre("en vol : caméra prise par le jeu", camera.CameraType == Enum.CameraType.Scriptable)
	attendre("en vol : commandes du personnage coupées", commandes.actives == false)
	attendre("en vol : affichage du vol visible", UI.trouver("Vol").Visible == true)
	avancer(DUREE_VOL + 0.3)
	attendre("après le vol : éclosion en cours", VolClient.phase == "eclosion", VolClient.phase)
	attendre("après le vol : anneaux déjà détruits", dossier("AnneauxLocaux") == nil)
	attendre("éclosion : sa scène existe", dossier("Eclosion") ~= nil)
	attendre("éclosion : l'appui est écouté", branchees(signalAppui) == baseAppui + 1, branchees(signalAppui))
	attendre("éclosion : la caméra est suivie", branchees(signalImage) == baseImage + 1, branchees(signalImage))
	local demande = derniereDemande()
	attendre("le joueur a demandé l'atterrissage", demande.nom == "atterrir", demande.nom)
	attendre("avec le numéro du vol", demande.args[2] == numero, demande.args[2])
	avancer(5)
	propre()
end

--------------------------------------------------------------------------------
scenario = "2. erreur au milieu du vol (panne d'essai « vol »)"
do
	workspace:SetAttribute("EssaiPanne", "vol")
	lancerVol()
	avancer(DECOLLAGE + DUREE_VOL * 0.3 + 0.3)
	workspace:SetAttribute("EssaiPanne", nil)
	attendre("l'erreur est signalée dans la console", journalContient("vol interrompu"))
	attendre("aucune demande d'atterrissage n'est partie", derniereDemande().nom == "lancer", derniereDemande().nom)
	propre()
	avancer(2)
	propre()
end

--------------------------------------------------------------------------------
scenario = "3. erreur d'un effet au milieu du vol"
do
	Effets.pannes.camera = (Effets.appels.camera or 0) + 45
	lancerVol()
	avancer(DECOLLAGE + 1.5)
	attendre("la panne a bien eu lieu", Effets.pannes.camera == nil)
	propre()
end

--------------------------------------------------------------------------------
scenario = "4. erreur au milieu de l'éclosion (panne d'essai « eclosion »)"
do
	workspace:SetAttribute("EssaiPanne", "eclosion")
	lancerVol()
	avancer(DECOLLAGE + DUREE_VOL + 1.6)
	workspace:SetAttribute("EssaiPanne", nil)
	attendre("l'erreur est signalée dans la console", journalContient("éclosion interrompue"))
	propre()
end

--------------------------------------------------------------------------------
scenario = "5. erreur au début de l'éclosion (la créature ne se fabrique pas)"
do
	Bestiaire.panne = "creer"
	lancerVol()
	avancer(DECOLLAGE + DUREE_VOL + 1.6)
	Bestiaire.panne = nil
	propre()
end

--------------------------------------------------------------------------------
scenario = "6. réapparition du personnage pendant le décollage"
do
	lancerVol()
	avancer(DECOLLAGE * 0.5)
	nouveauPersonnage()
	avancer(0.2)
	propre()
	avancer(DUREE_VOL + 2)
	attendre("aucune éclosion ne démarre ensuite", derniereDemande().nom == "lancer", derniereDemande().nom)
	propre()
end

--------------------------------------------------------------------------------
scenario = "7. réapparition du personnage en plein vol"
do
	lancerVol()
	avancer(DECOLLAGE + 1)
	nouveauPersonnage()
	avancer(0.2)
	propre()
	avancer(DUREE_VOL + 2)
	propre()
end

--------------------------------------------------------------------------------
scenario = "8. réapparition du personnage pendant l'éclosion"
do
	lancerVol()
	avancer(DECOLLAGE + DUREE_VOL + 1.2)
	attendre("l'éclosion est en cours", VolClient.phase == "eclosion", VolClient.phase)
	nouveauPersonnage()
	avancer(0.2)
	-- Choix voulu : l'éclosion va à son terme, rien n'est rendu à moitié.
	attendre("pendant l'éclosion : la phase ne change pas", VolClient.phase == "eclosion", VolClient.phase)
	attendre("pendant l'éclosion : la caméra reste au jeu", camera.CameraType == Enum.CameraType.Scriptable)
	attendre("pendant l'éclosion : sa scène est toujours là", dossier("Eclosion") ~= nil)
	avancer(5)
	propre()
end

--------------------------------------------------------------------------------
scenario = "9. réapparition pendant l'attente de la réponse d'atterrissage"
do
	lancerVol({ attenteAtterrir = 1.5 })
	avancer(DECOLLAGE + DUREE_VOL + 0.4)
	attendre("le joueur attend le serveur", VolClient.phase == "envoi", VolClient.phase)
	nouveauPersonnage()
	avancer(0.2)
	attendre(
		"la main est rendue tout de suite",
		VolClient.phase == "repos" and camera.CameraType == Enum.CameraType.Custom
	)
	avancer(1.5)
	attendre("la réponse arrivée, l'éclosion se joue quand même", VolClient.phase == "eclosion", VolClient.phase)
	avancer(5)
	propre()
end

--------------------------------------------------------------------------------
scenario = "10. avion posé d'office par le serveur en plein vol"
do
	local numeroPose = lancerVol()
	avancer(DECOLLAGE + 1)
	Etat.prevenir("annonce", "atterrissage_force", resultatVol(), numeroPose)
	avancer(0.3)
	attendre("l'éclosion se joue", VolClient.phase == "eclosion", VolClient.phase)
	attendre("les anneaux sont détruits", dossier("AnneauxLocaux") == nil)
	attendre("aucune demande d'atterrissage n'est partie", derniereDemande().nom == "lancer", derniereDemande().nom)
	avancer(5)
	propre()
end

--------------------------------------------------------------------------------
scenario = "11. doigt resté sur la flèche gauche à la fin du vol"
do
	lancerVol()
	avancer(DECOLLAGE + 0.3)
	UI.trouver("Gauche").MouseButton1Down:Fire() -- le doigt se pose et ne se relève jamais
	local ecartPendant = 0
	avancer(1.5, function()
		ecartPendant = math.max(ecartPendant, math.abs(coque.CFrame.Position.X - cx))
	end)
	attendre("la flèche pilote bien l'avion pendant ce vol", ecartPendant > 3, ecartPendant)
	avancer(DUREE_VOL + 6)
	propre()
	-- vol suivant, sans toucher à rien : l'avion doit aller tout droit
	lancerVol()
	avancer(DECOLLAGE + 0.2)
	local derive = 0
	avancer(DUREE_VOL - 0.5, function()
		derive = math.max(derive, math.abs(coque.CFrame.Position.X - cx))
	end)
	attendre("au vol suivant l'avion ne dérive pas tout seul", derive < 0.01, derive)
	avancer(6)
	propre()
end

--------------------------------------------------------------------------------
scenario = "12. erreur en vol, puis deux réapparitions (restaurations répétées)"
do
	workspace:SetAttribute("EssaiPanne", "vol")
	lancerVol()
	avancer(DECOLLAGE + DUREE_VOL * 0.3 + 0.3)
	workspace:SetAttribute("EssaiPanne", nil)
	nouveauPersonnage()
	avancer(0.2)
	nouveauPersonnage()
	avancer(0.2)
	-- Au repos, notre code ne touche pas à la caméra quand le personnage réapparaît : la
	-- rattacher au nouveau personnage est laissé à Roblox (non vérifié ici, à voir dans
	-- Studio : essais/PROCEDURE-STUDIO.md). On ne juge donc pas le sujet de la caméra.
	propre({ sujet = true })
end

--------------------------------------------------------------------------------
scenario = "13. une étape de la restauration échoue : les autres sont faites quand même"
do
	workspace:SetAttribute("EssaiPanne", "vol")
	commandes.panne = true -- le PlayerModule lèvera une erreur au prochain Enable
	lancerVol()
	avancer(DECOLLAGE + DUREE_VOL * 0.3 + 0.3)
	workspace:SetAttribute("EssaiPanne", nil)
	attendre("la panne des commandes a bien eu lieu", commandes.panne == false)
	attendre("l'étape en échec est signalée", journalContient("restauration, étape « commandes »"))
	propre({ commandes = true })
	-- un vol complet remet les commandes d'aplomb
	lancerVol()
	avancer(DECOLLAGE + DUREE_VOL + 6)
	propre()
end

--------------------------------------------------------------------------------
scenario = "14. réapparition pendant l'attente de l'atterrissage, puis nouveau lancer avant l'ancienne réponse"
do
	-- Relecture indépendante du 28/12/2026 : la réponse tardive du premier vol finissait le second.
	lancerVol({ attenteAtterrir = 3 })
	avancer(DECOLLAGE + DUREE_VOL + 0.4)
	attendre("le joueur attend le serveur", VolClient.phase == "envoi", VolClient.phase)
	nouveauPersonnage()
	avancer(0.2)
	attendre("la main est rendue", VolClient.phase == "repos", VolClient.phase)
	lancerVol() -- second vol, pendant que la réponse du premier est encore en route
	avancer(2.6) -- la réponse du premier vol est arrivée entre-temps
	attendre("l'ancienne réponse ne touche pas au vol en cours", VolClient.phase == "vol", VolClient.phase)
	attendre("le second vol est toujours « en vol »", Etat.enVol == true)
	attendre("les anneaux du second vol sont toujours là", dossier("AnneauxLocaux") ~= nil)
	attendre("la caméra reste au vol en cours", camera.CameraType == Enum.CameraType.Scriptable, camera.CameraType)
	attendre("aucune éclosion de l'ancien vol par-dessus", dossier("Eclosion") == nil)
	avancer(DECOLLAGE + DUREE_VOL - 2.6 + 0.2)
	attendre("le second vol finit par sa propre éclosion", VolClient.phase == "eclosion", VolClient.phase)
	avancer(5)
	propre()
end

--------------------------------------------------------------------------------
scenario = "15. réapparition pendant l'attente du lancer, puis nouvelle jauge avant l'ancienne réponse"
do
	lancerVol({ attenteLancer = 1.5 })
	avancer(0.3)
	attendre("le joueur attend la réponse du lancer", VolClient.phase == "envoi", VolClient.phase)
	nouveauPersonnage()
	avancer(0.2)
	attendre("la main est rendue", VolClient.phase == "repos", VolClient.phase)
	local bouton = UI.trouver("Lancer")
	moteur:spawn(bouton.Action)
	avancer(0.3)
	attendre("une nouvelle jauge est ouverte", VolClient.phase == "jauge", VolClient.phase)
	avancer(1.2) -- la réponse de l'ancien lancer est arrivée entre-temps
	attendre("l'ancienne réponse ne démarre pas un vol dans la jauge", VolClient.phase == "jauge", VolClient.phase)
	attendre("toujours pas « en vol »", Etat.enVol == false)
	attendre("la caméra reste au joueur", camera.CameraType == Enum.CameraType.Custom, camera.CameraType)
	moteur:spawn(bouton.Action) -- le nouveau lancer part ; sa réponse met encore 1,5 s
	avancer(1.7)
	attendre("le nouveau lancer démarre bien son vol", VolClient.phase == "vol", VolClient.phase)
	avancer(DECOLLAGE + DUREE_VOL + 0.4 + 5)
	propre()
end

--------------------------------------------------------------------------------
scenario = "16. annonce de pose d'office d'un ancien vol, reçue en retard pendant un nouveau vol"
do
	-- Relecture indépendante du 28/12/2026 : l'annonce (RemoteEvent) ne portait pas de numéro de
	-- vol ; arrivée en retard, elle finissait le vol du moment.
	local ancien = lancerVol()
	avancer(DECOLLAGE + 1)
	nouveauPersonnage()
	avancer(0.2)
	attendre("la main est rendue", VolClient.phase == "repos", VolClient.phase)
	local nouveau = lancerVol()
	avancer(DECOLLAGE + 1)
	attendre("le second vol est en cours", VolClient.phase == "vol" and nouveau ~= ancien, VolClient.phase)
	Etat.prevenir("annonce", "atterrissage_force", resultatVol(), ancien) -- l'annonce en retard
	avancer(0.3)
	attendre("l'annonce de l'ancien vol ne finit pas le nouveau", VolClient.phase == "vol", VolClient.phase)
	attendre("les anneaux du nouveau vol sont toujours là", dossier("AnneauxLocaux") ~= nil)
	attendre("aucune éclosion de l'ancien vol", dossier("Eclosion") == nil)
	Etat.prevenir("annonce", "atterrissage_force", resultatVol()) -- sans numéro
	avancer(0.3)
	attendre("une annonce sans numéro ne finit rien", VolClient.phase == "vol", VolClient.phase)
	Etat.prevenir("annonce", "atterrissage_force", resultatVol(), nouveau) -- celle du vol en cours
	avancer(0.3)
	attendre("l'annonce du vol en cours le finit", VolClient.phase == "eclosion", VolClient.phase)
	avancer(5)
	propre()
end

--------------------------------------------------------------------------------
scenario = "17. réapparition entre la réception de l'annonce et sa suite différée"
do
	local numero = lancerVol()
	avancer(DECOLLAGE + 1)
	Etat.prevenir("annonce", "atterrissage_force", resultatVol(), numero)
	nouveauPersonnage() -- avant que la suite différée ne tourne
	VolClient.phase = "jauge" -- le joueur est déjà occupé à autre chose (simulé)
	avancer(0.3)
	attendre("la suite différée n'agit pas sur un joueur occupé", VolClient.phase == "jauge", VolClient.phase)
	attendre("aucune éclosion par-dessus", dossier("Eclosion") == nil)
	VolClient.phase = "repos"
	propre()
	-- Au repos, l'éclosion de l'ancien vol se joue quand même : même choix que le scénario 9.
	numero = lancerVol()
	avancer(DECOLLAGE + 1)
	Etat.prevenir("annonce", "atterrissage_force", resultatVol(), numero)
	nouveauPersonnage()
	avancer(0.3)
	attendre("au repos, l'éclosion se joue quand même", VolClient.phase == "eclosion", VolClient.phase)
	avancer(5)
	propre()
end

--------------------------------------------------------------------------------
scenario = "18. une ancienne boucle de vol ne continue pas dans le tour suivant"
do
	lancerVol()
	avancer(DECOLLAGE + 1)
	local demandes = #Etat.demandes
	local lignes = #moteur.journal
	nouveauPersonnage() -- main rendue : le tour change
	VolClient.phase = "vol" -- le tour suivant est déjà en vol quand l'ancienne boucle se réveille (simulé)
	avancer(DUREE_VOL + 2)
	attendre("aucune erreur de vol après la réapparition", not journalContient("vol interrompu", lignes))
	attendre("elle n'a pas demandé d'atterrissage", #Etat.demandes == demandes, #Etat.demandes)
	attendre("elle n'a pas touché à la phase du tour suivant", VolClient.phase == "vol", VolClient.phase)
	VolClient.phase = "repos"
	propre()
end

--------------------------------------------------------------------------------
scenario = "19. avion posé d'office avant sa réplication"
do
	local numero = lancerVol({ avionNonReplique = true })
	avancer(0.2)
	local avion = coque.Parent
	attendre("en attente de l'avion", VolClient.phase == "vol" and dossier("AnneauxLocaux") == nil)
	Etat.prevenir("annonce", "atterrissage_force", resultatVol(), numero)
	avion.Parent = workspace
	avancer(0.4)
	attendre("l'éclosion se joue", VolClient.phase == "eclosion", VolClient.phase)
	attendre("aucun anneau créé pendant l'éclosion", dossier("AnneauxLocaux") == nil)
	attendre("l'affichage du vol reste caché", UI.trouver("Vol").Visible == false)
	avancer(4)
	attendre("aucune demande d'atterrissage", derniereDemande().nom == "lancer")
	propre()
end

--------------------------------------------------------------------------------
scenario = "20. réapparition avant la réplication de l'avion"
do
	lancerVol({ avionNonReplique = true })
	avancer(0.2)
	local avion = coque.Parent
	attendre("en attente de l'avion", VolClient.phase == "vol" and dossier("AnneauxLocaux") == nil)
	nouveauPersonnage()
	propre()
	avion.Parent = workspace
	avancer(0.4)
	propre()
	avancer(4)
	attendre("aucune demande d'atterrissage", derniereDemande().nom == "lancer")
	propre()
end

--------------------------------------------------------------------------------
scenario = "21. la réplication du nouvel avion réveille aussi le vol précédent"
do
	lancerVol({ avionNonReplique = true })
	avancer(0.2)
	nouveauPersonnage()
	propre()
	lancerVol({ avionNonReplique = true })
	avancer(0.2)
	local appels = #commandes.appels
	local avion = coque.Parent
	avion.Parent = workspace
	avancer(0.4)
	attendre("seul le nouveau vol coupe les commandes", #commandes.appels == appels + 1 and not commandes.actives)
	avancer(DECOLLAGE + DUREE_VOL + 5)
	propre()
end

--------------------------------------------------------------------------------
scenario = "22. une erreur tardive de l'ancien vol ne rend pas la main pendant le suivant"
do
	lancerVol()
	avancer(0.2)
	Etat.repondre = function()
		moteur:wait(2)
		error("panne tardive de l'ancien vol")
	end
	avancer(DECOLLAGE + DUREE_VOL)
	attendre("le premier vol attend sa réponse", VolClient.phase == "envoi", VolClient.phase)
	nouveauPersonnage()
	lancerVol()
	avancer(2)
	attendre("la panne tardive est signalée", journalContient("panne tardive de l'ancien vol"))
	attendre("la panne laisse le second vol actif", VolClient.phase == "vol" and Etat.enVol, VolClient.phase)
	avancer(DECOLLAGE + DUREE_VOL + 5)
	propre()
end

if echecs > 0 then
	-- pour comprendre un échec : ce que le jeu a écrit dans sa console (sans doublons)
	local vues = {}
	for _, ligne in moteur.journal do
		if not vues[ligne] then
			vues[ligne] = true
			print("console : " .. ligne)
		end
	end
	for _, erreur in moteur.erreurs do
		print("erreur non rattrapée : " .. tostring(erreur))
	end
	print("client : " .. echecs .. " échec(s) sur " .. controles .. " contrôles")
	process.exit(1)
end
print("client : 22 scénarios, " .. controles .. " contrôles réussis")
