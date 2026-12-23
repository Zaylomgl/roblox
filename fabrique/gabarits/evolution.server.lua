-- Script de jeu du format « +1 / évolution » (installé par le script de construction).
-- Gère : orbes, puissance, formes, portails, renaissances, améliorations, trophée.
--
-- Tout repose sur la POSITION des joueurs, lue dix fois par seconde par le serveur :
-- aucun contact physique n'est nécessaire et l'interface du joueur ne décide de rien
-- (elle demande une renaissance ou une amélioration, le serveur vérifie).
--
-- Avec le noyau commun (build du pipeline avec --src src) : progression sauvegardée et
-- cristaux dans la monnaie du joueur. Sans lui (script collé seul dans Studio) : tout
-- marche, sans sauvegarde.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local map = workspace:WaitForChild("Parcours")
local R = require(ReplicatedStorage:WaitForChild("Parcours_Regles"))
local depart = map:WaitForChild("Depart")
local arrivee = map:WaitForChild("Arrivee")
local dossierBijoux = map:WaitForChild("Bijoux")

local NOM_JEU = map:GetAttribute("Nom") or "evolution"
local AURA = map:GetAttribute("CouleurAura") or Color3.fromRGB(255, 200, 80)
local AURA2 = map:GetAttribute("CouleurAura2") or Color3.fromRGB(255, 255, 255)
local RETOUR_ORBE = 3 -- secondes avant qu'une orbe revienne
local RETOUR_GROSSE_ORBE = 10
local RETOUR_CRISTAL = 25
local MARGE_CHUTE = 14 -- tombé plus bas que ça sous le sol : retour sur l'île
local RAYON_TROPHEE = 14

local dossierNoyau = game:GetService("ServerScriptService"):FindFirstChild("Noyau")
local API = dossierNoyau and dossierNoyau:FindFirstChild("API") and require(dossierNoyau.API)

local zones, portails = {}, {}
for _, marqueur in ipairs(map:WaitForChild("Etapes"):GetChildren()) do
	zones[marqueur:GetAttribute("Numero")] = marqueur
end
for _, marqueur in ipairs(map:WaitForChild("Portails"):GetChildren()) do
	portails[marqueur:GetAttribute("Numero")] = marqueur.CFrame
end

-- Messages serveur → joueur ("etat", "annonce") et demandes joueur → serveur.
local ancienDossier = ReplicatedStorage:FindFirstChild("Evolution")
if ancienDossier then
	ancienDossier:Destroy()
end
local dossierMessages = Instance.new("Folder")
dossierMessages.Name = "Evolution"
local versJoueur = Instance.new("RemoteEvent")
versJoueur.Name = "VersJoueur"
versJoueur.Parent = dossierMessages
local versServeur = Instance.new("RemoteEvent")
versServeur.Name = "VersServeur"
versServeur.Parent = dossierMessages
dossierMessages.Parent = ReplicatedStorage

--------------------------------------------------------------------------------
-- Progression de chaque joueur
--------------------------------------------------------------------------------

local progressions = {} -- [joueur] = progression (celle du profil sauvegardé dès qu'il est chargé)
local sauvegardees = {}
local sessions = {} -- [joueur] = état non sauvegardé (gains à afficher, taille appliquée…)

local function nombre(valeur, defaut, maximum)
	valeur = tonumber(valeur)
	if not valeur or valeur ~= valeur then
		return defaut
	end
	return math.clamp(valeur, 0, maximum or R.PUISSANCE_MAX)
end

local function nouvelleProgression()
	return { jeu = NOM_JEU, puissance = 0, zone = 1, forme = 1, renaissances = 0, trophees = 0, tropheeDuCycle = false, niveaux = {} }
end

local function progression(joueur)
	local p = progressions[joueur]
	if not p then
		p = nouvelleProgression()
		progressions[joueur] = p
	end
	if API and not sauvegardees[joueur] then
		local donnees = API.donneesJeu(joueur)
		if donnees then
			local garde = donnees.evolution
			if type(garde) ~= "table" or garde.jeu ~= NOM_JEU then
				garde = nouvelleProgression() -- première visite, ou sauvegarde d'un autre jeu
			end
			-- On relit chaque champ avec prudence, et on ajoute ce qui a été gagné pendant le chargement.
			garde.puissance = math.min(R.PUISSANCE_MAX, nombre(garde.puissance, 0) + p.puissance)
			garde.zone = math.clamp(math.floor(math.max(nombre(garde.zone, 1), p.zone)), 1, R.NB_ZONES)
			garde.forme = R.forme(garde.puissance)
			garde.renaissances = math.floor(nombre(garde.renaissances, 0, 1e6))
			garde.trophees = math.floor(nombre(garde.trophees, 0, 1e6)) + p.trophees
			garde.tropheeDuCycle = garde.tropheeDuCycle == true or p.tropheeDuCycle
			if type(garde.niveaux) ~= "table" then
				garde.niveaux = {}
			end
			for cle, amelioration in pairs(R.AMELIORATIONS) do
				garde.niveaux[cle] = math.floor(nombre(garde.niveaux[cle], 0, amelioration.max))
			end
			donnees.evolution = garde
			progressions[joueur] = garde
			sauvegardees[joueur] = true
			p = garde
		end
	end
	return p
end

local function niveau(p, cle)
	return p.niveaux[cle] or 0
end

local function valeurStat(joueur, nom)
	local stats = joueur:FindFirstChild("leaderstats")
	if not stats then
		if API then
			return nil -- le noyau crée le dossier quand le profil est chargé
		end
		stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		stats.Parent = joueur
	end
	local valeur = stats:FindFirstChild(nom)
	if not valeur then
		valeur = Instance.new("IntValue")
		valeur.Name = nom
		valeur.Parent = stats
	end
	return valeur
end

local function crediter(joueur, montant, raison)
	if API then
		API.ajouterMonnaie(joueur, montant, raison)
	else
		local cristaux = valeurStat(joueur, "Crystals")
		if cristaux then
			cristaux.Value += montant
		end
	end
end

local function depenser(joueur, montant, raison)
	if API then
		return API.depenserMonnaie(joueur, montant, raison)
	end
	local cristaux = valeurStat(joueur, "Crystals")
	if not cristaux or cristaux.Value < montant then
		return false
	end
	cristaux.Value -= montant
	return true
end

local function annoncer(joueur, cle, valeur)
	versJoueur:FireClient(joueur, "annonce", cle, valeur)
end

-- Envoie à l'interface tout ce qu'elle affiche, et met à jour le classement.
local function envoyerEtat(joueur)
	local p, s = progression(joueur), sessions[joueur]
	for nom, montant in pairs({ Power = p.puissance, Rebirths = p.renaissances, Trophies = p.trophees }) do
		local valeur = valeurStat(joueur, nom)
		if valeur then
			valeur.Value = math.floor(montant)
		end
	end
	versJoueur:FireClient(joueur, "etat", {
		puissance = p.puissance,
		zone = p.zone,
		forme = p.forme,
		renaissances = p.renaissances,
		trophees = p.trophees,
		tropheeDuCycle = p.tropheeDuCycle,
		niveaux = table.clone(p.niveaux),
		gain = s.gain,
		orbes = s.orbes,
	})
	s.gain, s.orbes, s.aEnvoyer = 0, 0, false
end

--------------------------------------------------------------------------------
-- Personnage : déplacement, taille, aura, étiquette
--------------------------------------------------------------------------------

local function corps(joueur)
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	local humanoide = perso and perso:FindFirstChildOfClass("Humanoid")
	if racine and humanoide and humanoide.Health > 0 then
		return perso, racine, humanoide
	end
	return nil
end

local function envoyer(perso, racine, cible)
	if not pcall(function()
		perso:PivotTo(cible)
	end) then
		racine.CFrame = cible
	end
	pcall(function()
		racine.AssemblyLinearVelocity = Vector3.zero -- sinon il garde sa vitesse de chute
	end)
end

local function hauteurCorps(p)
	return 3 * R.taille(p.forme) + 1
end

-- Entrée de l'île où le joueur en est : départ, ou juste après le dernier portail payé.
local function entree(p)
	if p.zone <= 1 then
		return depart.CFrame * CFrame.new(0, hauteurCorps(p), 0)
	end
	return portails[p.zone - 1] * CFrame.new(0, hauteurCorps(p), -12)
end

local function habiller(joueur, racine, humanoide)
	local p = progression(joueur)
	humanoide.WalkSpeed = R.vitesse(p.forme, niveau(p, "vitesse"))
	pcall(function()
		-- Aura : absente à la première forme, de plus en plus dense ensuite.
		local aura = racine:FindFirstChild("Aura")
		if not aura then
			aura = Instance.new("ParticleEmitter")
			aura.Name = "Aura"
			aura.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			aura.Color = ColorSequence.new(AURA, AURA2)
			aura.Lifetime = NumberRange.new(0.6, 1.2)
			aura.Speed = NumberRange.new(1, 3)
			aura.SpreadAngle = Vector2.new(180, 180)
			aura.LightEmission = 0.8
			aura.Parent = racine
		end
		aura.Rate = 4 * (p.forme - 1)
		aura.Size = NumberSequence.new(0.35 * R.taille(p.forme), 0)
		local lueur = racine:FindFirstChild("Lueur")
		if not lueur then
			lueur = Instance.new("PointLight")
			lueur.Name = "Lueur"
			lueur.Color = AURA
			lueur.Shadows = false
			lueur.Parent = racine
		end
		lueur.Range = 6 + 1.5 * p.forme
		lueur.Brightness = 0.15 * (p.forme - 1)
	end)
	-- Nom de la forme et puissance au-dessus de la tête, vus de tous.
	local etiquette = racine:FindFirstChild("Etiquette")
	if not etiquette then
		etiquette = Instance.new("BillboardGui")
		etiquette.Name = "Etiquette"
		etiquette.Size = UDim2.new(0, 200, 0, 46)
		etiquette.MaxDistance = 120
		local label = Instance.new("TextLabel")
		label.Name = "Texte"
		label.Size = UDim2.new(1, 0, 1, 0)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(255, 255, 255)
		label.TextStrokeColor3 = Color3.fromRGB(24, 24, 28)
		label.TextStrokeTransparency = 0.2
		label.Parent = etiquette
		etiquette.Parent = racine
	end
	etiquette.StudsOffset = Vector3.new(0, 3.4 * R.taille(p.forme) + 1, 0)
	etiquette.Texte.Text = R.FORMES[p.forme] .. "\n" .. R.abreger(p.puissance) .. " ⚡"
end

-- Change la taille du personnage. Des développeurs signalent (DevForum, Model:ScaleTo)
-- que changer l'échelle d'un personnage en mouvement peut le projeter : on l'immobilise
-- donc une fraction de seconde, ce qui sert aussi de mise en scène à l'évolution.
local function transformer(joueur)
	local s = sessions[joueur]
	if not s or s.transformation then
		return -- la transformation en cours reprendra la dernière forme
	end
	s.transformation = true
	while joueur.Parent do
		local perso, racine, humanoide = corps(joueur)
		if not perso then
			break
		end
		local voulue = R.taille(progression(joueur).forme)
		if s.corps ~= perso then
			s.corps, s.taille = perso, 1 -- personnage neuf : taille normale
		end
		if s.taille == voulue then
			habiller(joueur, racine, humanoide)
			break
		end
		racine.Anchored = true
		pcall(function()
			perso:ScaleTo(voulue)
			perso:PivotTo(perso:GetPivot() + Vector3.new(0, 3 * math.max(0, voulue - s.taille), 0)) -- garde les pieds au-dessus du sol
		end)
		s.taille = voulue
		habiller(joueur, racine, humanoide)
		task.wait(0.3)
		if racine.Parent then
			racine.Anchored = false
		end
	end
	s.transformation = false
end

--------------------------------------------------------------------------------
-- Orbes et cristaux
--------------------------------------------------------------------------------

local objets = {} -- [zone] = liste d'objets à ramasser
for i = 1, R.NB_ZONES do
	objets[i] = {}
end
for _, piece in ipairs(map:WaitForChild("Collectibles"):GetChildren()) do
	local liste = objets[piece:GetAttribute("Zone")]
	if liste then
		local modele = dossierBijoux:FindFirstChild(piece:GetAttribute("Bijou") or "")
		local visibles = {}
		for _, facette in ipairs(modele and modele:GetChildren() or { piece }) do
			table.insert(visibles, { piece = facette, transparence = facette.Transparency })
		end
		table.insert(liste, {
			piece = piece,
			position = piece.CFrame.Position,
			valeur = piece:GetAttribute("Valeur") or 0,
			cristal = piece:GetAttribute("Cristal") == true,
			visibles = visibles,
			eclat = piece:FindFirstChildOfClass("ParticleEmitter"),
			lumiere = piece:FindFirstChildOfClass("PointLight"),
			disponible = true,
		})
	end
end

local function montrer(objet, visible)
	objet.disponible = visible
	for _, v in ipairs(objet.visibles) do
		v.piece.Transparency = visible and v.transparence or 1
	end
	if objet.lumiere then
		objet.lumiere.Enabled = visible
	end
end

local function prendre(objet)
	montrer(objet, false)
	if objet.eclat then
		objet.eclat:Emit(20)
	end
	local delai = objet.cristal and RETOUR_CRISTAL or (objet.valeur > 1 and RETOUR_GROSSE_ORBE or RETOUR_ORBE)
	task.delay(delai, montrer, objet, true)
end

--------------------------------------------------------------------------------
-- Gains, évolutions, renaissance, améliorations
--------------------------------------------------------------------------------

local function gagner(joueur, montant, nbOrbes)
	local p, s = progression(joueur), sessions[joueur]
	p.puissance = math.min(R.PUISSANCE_MAX, p.puissance + montant)
	s.gain += montant
	s.orbes += nbOrbes
	s.aEnvoyer = true
	local forme = R.forme(p.puissance)
	if forme > p.forme then
		for k = p.forme + 1, forme do
			crediter(joueur, R.gainForme(k), "evolution")
		end
		p.forme = forme
		annoncer(joueur, "evolution", forme)
		task.spawn(transformer, joueur)
	end
end

local function renaitre(joueur)
	local p = progression(joueur)
	local perso, racine = corps(joueur)
	if not perso or p.puissance < R.coutRenaissance(p.renaissances) then
		return
	end
	p.renaissances += 1
	p.puissance, p.zone, p.forme, p.tropheeDuCycle = 0, 1, 1, false
	crediter(joueur, R.GAIN_RENAISSANCE, "renaissance")
	envoyer(perso, racine, entree(p))
	annoncer(joueur, "renaissance", p.renaissances + 1)
	envoyerEtat(joueur)
	task.spawn(transformer, joueur)
end

local function ameliorer(joueur, cle)
	if type(cle) ~= "string" or not R.AMELIORATIONS[cle] then
		return
	end
	local p = progression(joueur)
	local prix = R.prixAmelioration(cle, niveau(p, cle))
	if not prix then
		return
	end
	if not depenser(joueur, prix, "amelioration") then
		annoncer(joueur, "pasAssez", prix)
		return
	end
	p.niveaux[cle] = niveau(p, cle) + 1
	annoncer(joueur, "amelioration", cle)
	envoyerEtat(joueur)
	local perso, racine, humanoide = corps(joueur)
	if perso then
		habiller(joueur, racine, humanoide)
	end
end

versServeur.OnServerEvent:Connect(function(joueur, demande, valeur)
	local s = sessions[joueur]
	if not s then
		return
	end
	if demande == "pret" then
		s.aEnvoyer = true
		return
	end
	-- Anti-spam : cinq demandes par seconde au plus.
	local maintenant = os.clock()
	if maintenant - s.derniereDemande < 0.2 then
		return
	end
	s.derniereDemande = maintenant
	if demande == "renaitre" then
		renaitre(joueur)
	elseif demande == "ameliorer" then
		ameliorer(joueur, valeur)
	end
end)

--------------------------------------------------------------------------------
-- Arrivée et départ des joueurs
--------------------------------------------------------------------------------

local function personnageArrive(joueur, perso)
	-- Roblox pose le personnage au point de départ un peu après sa création : pendant
	-- trois secondes, s'il est au départ alors qu'il en est plus loin, on le remet sur son île.
	local fin = os.clock() + 3
	local habille = false
	while os.clock() < fin and joueur.Parent and joueur.Character == perso and perso.Parent do
		local _, racine = corps(joueur)
		if racine then
			if not habille then
				habille = true
				task.spawn(transformer, joueur)
			end
			local p = progression(joueur)
			if p.zone > 1 and (racine.CFrame.Position - depart.CFrame.Position).Magnitude < 25 then
				envoyer(perso, racine, entree(p))
			end
		end
		task.wait(0.1)
	end
end

local function joueurArrive(joueur)
	sessions[joueur] = { gain = 0, orbes = 0, aEnvoyer = true, derniereDemande = -1, dernierRefus = -10, taille = 1 }
	joueur.CharacterAdded:Connect(function(perso)
		personnageArrive(joueur, perso)
	end)
	if joueur.Character then
		task.spawn(personnageArrive, joueur, joueur.Character)
	end
	task.spawn(function()
		-- Avec le noyau, le profil arrive un peu après le joueur : on attend sa progression.
		local essais = 0
		while API and not sauvegardees[joueur] and joueur.Parent and essais < 60 do
			progression(joueur)
			essais += 1
			task.wait(0.5)
		end
		if not joueur.Parent then
			return
		end
		sessions[joueur].aEnvoyer = true
		local perso, racine = corps(joueur)
		if perso and progression(joueur).zone > 1 then
			envoyer(perso, racine, entree(progression(joueur)))
		end
		transformer(joueur)
	end)
end

Players.PlayerAdded:Connect(joueurArrive)
for _, joueur in ipairs(Players:GetPlayers()) do
	joueurArrive(joueur)
end
Players.PlayerRemoving:Connect(function(joueur)
	progressions[joueur] = nil
	sauvegardees[joueur] = nil
	sessions[joueur] = nil
end)

--------------------------------------------------------------------------------
-- Boucle de jeu : dix fois par seconde
--------------------------------------------------------------------------------

-- Le joueur est-il de l'autre côté du portail qui ferme `zone` ?
local function auDela(zone, position)
	return portails[zone] ~= nil and portails[zone]:PointToObjectSpace(position).Z < 0
end

local function suivre(joueur, s)
	local perso, racine = corps(joueur)
	if not perso or s.transformation then
		return
	end
	local p = progression(joueur)
	local position = racine.CFrame.Position

	-- Tombé d'une île (ou apparu hors de la map) : retour à l'entrée, sans mourir.
	if position.Y < zones[1].CFrame.Position.Y - MARGE_CHUTE then
		envoyer(perso, racine, entree(p))
		return
	end

	-- Portails : on paie une fois, avec la puissance atteinte (elle n'est pas dépensée).
	while p.zone < R.NB_ZONES and auDela(p.zone, position) do
		local cout = R.coutPassage(p.zone)
		if p.puissance < cout then
			envoyer(perso, racine, portails[p.zone] * CFrame.new(0, hauteurCorps(p), 9))
			if os.clock() - s.dernierRefus > 2 then
				s.dernierRefus = os.clock()
				annoncer(joueur, "portailFerme", cout)
			end
			return
		end
		crediter(joueur, R.gainPassage(p.zone), "passage")
		p.zone += 1
		s.aEnvoyer = true
		annoncer(joueur, "nouvelleZone", p.zone)
	end

	-- Île où il se trouve vraiment (il peut revenir en arrière).
	local ici = 1
	while ici < p.zone and auDela(ici, position) do
		ici += 1
	end

	local rayon = R.rayon(p.forme, niveau(p, "aimant"))
	local mult = R.multiplicateur(p.renaissances, niveau(p, "puissance"))
	local montant, nbOrbes = 0, 0
	for _, objet in ipairs(objets[ici]) do
		if objet.disponible then
			local ecart = objet.position - position
			local portee = rayon + (objet.valeur > 1 and -1.5 or 0) -- les grosses orbes se méritent
			if ecart.X * ecart.X + ecart.Z * ecart.Z <= portee * portee and math.abs(ecart.Y) <= 3 + hauteurCorps(p) then
				prendre(objet)
				if objet.cristal then
					crediter(joueur, R.GAIN_CRISTAL, "cristal")
					annoncer(joueur, "cristal", R.GAIN_CRISTAL)
				else
					montant += objet.valeur * R.valeurOrbe(ici) * mult
					nbOrbes += 1
				end
			end
		end
	end
	if montant > 0 then
		gagner(joueur, montant, nbOrbes)
	end

	if p.zone == R.NB_ZONES and not p.tropheeDuCycle and p.puissance >= R.coutPassage(R.NB_ZONES) then
		if (arrivee.CFrame.Position - position).Magnitude < RAYON_TROPHEE + rayon then
			p.tropheeDuCycle = true
			p.trophees += 1
			crediter(joueur, R.GAIN_TROPHEE, "trophee")
			local eclat = arrivee:FindFirstChildOfClass("ParticleEmitter")
			if eclat then
				eclat:Emit(80)
			end
			annoncer(joueur, "trophee", p.trophees)
			s.aEnvoyer = true
		end
	end
end

local barres = {}
for _, danger in ipairs(map:WaitForChild("Dangers"):GetChildren()) do
	if danger:GetAttribute("VitesseRotation") then
		table.insert(barres, { piece = danger, base = danger.CFrame, vitesse = danger:GetAttribute("VitesseRotation") })
	end
end

local function balayer()
	for _, barre in ipairs(barres) do
		local ok, touches = pcall(function()
			return workspace:GetPartsInPart(barre.piece)
		end)
		if ok then
			for _, piece in ipairs(touches) do
				local humanoide = piece.Parent and piece.Parent:FindFirstChildOfClass("Humanoid")
				if humanoide then
					humanoide.Health = 0 -- on revient à l'entrée de l'île, sans rien perdre
				end
			end
		end
	end
end

local depuisSuivi, depuisSeconde, temps = 0, 0, 0
RunService.Heartbeat:Connect(function(dt)
	temps += dt
	for _, barre in ipairs(barres) do
		barre.piece.CFrame = barre.base * CFrame.Angles(0, temps * barre.vitesse, 0)
	end
	depuisSuivi += dt
	if depuisSuivi < 0.095 then
		return
	end
	depuisSuivi = 0
	depuisSeconde += 1
	local seconde = depuisSeconde >= 10
	if seconde then
		depuisSeconde = 0
	end
	balayer()
	for joueur, s in pairs(sessions) do
		suivre(joueur, s)
		if seconde then
			local perso, racine, humanoide = corps(joueur)
			if perso then
				local p = progression(joueur)
				-- Le « +1 » de base : on gagne un peu à chaque seconde, même immobile.
				gagner(joueur, R.PART_PASSIVE * R.valeurOrbe(p.zone) * R.multiplicateur(p.renaissances, niveau(p, "puissance")), 0)
				if not s.transformation then
					habiller(joueur, racine, humanoide)
				end
			end
		end
		if s.aEnvoyer and depuisSeconde % 2 == 0 then
			envoyerEtat(joueur)
		end
	end
end)
