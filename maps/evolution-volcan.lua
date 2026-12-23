--------------------------------------------------------------------------------
-- ✦ Magma Evolution Simulator ✦
--
-- Jeu Roblox créé par la Fabrique (fabrique/README.md).
-- Format : evolution · thème : Volcan · graine : 2026 · étapes : 8
-- Tendances : 21 relevés des classements Roblox, du 2026-10-31 au 2026-11-13 (recherche/rapport-niche.md).
--
-- NE PAS MODIFIER À LA MAIN : ce fichier est réécrit par la Fabrique. Pour le
-- changer, modifier fabrique/gabarits/ ou fabrique/themes.luau puis relancer :
--   lune run fabrique/creer -- --format evolution --theme volcan --graine 2026 --etapes 8 --remplacer
--
-- UTILISATION DANS STUDIO : View → Command Bar, coller TOUT ce script, Entrée, puis Play.
-- Relancer le script reconstruit la map proprement (l'ancienne est supprimée).
--------------------------------------------------------------------------------

local FABRIQUE = {
	etapes = 8,
	format = "evolution",
	graine = 2026,
	nom = "evolution-volcan",
	theme = {
		cle = "volcan",
		couleurs = {
			accent = { 255, 140, 46 },
			accent2 = { 255, 208, 92 },
			bois = { 62, 44, 36 },
			danger = { 255, 78, 24 },
			piece = { 255, 205, 80 },
			sol = { 96, 84, 82 },
			solAlt = { 132, 104, 90 },
			structure = { 50, 44, 48 },
			structureAlt = { 108, 64, 48 },
			vegetal = { 70, 56, 50 },
		},
		decor = {
			arbre = "mort",
			lampe = "brasero",
			special = "geyser",
		},
		dessous = {
			couleur = "danger",
			genre = "lueur",
			materiau = "CrackedLava",
		},
		emoji = "🌋",
		heure = 18.4,
		lumiere = {
			ambiance = { 96, 62, 58 },
			atmosphere = {
				brume = 2.2,
				couleur = { 214, 128, 96 },
				decalage = 0.1,
				declin = { 120, 52, 40 },
				densite = 0.38,
				eblouissement = 0.5,
			},
			bloom = {
				intensite = 0.5,
				seuil = 1.1,
				taille = 26,
			},
			correction = {
				contraste = 0.12,
				saturation = 0.1,
				teinte = { 255, 236, 224 },
			},
			exterieur = { 120, 84, 76 },
			luminosite = 2.1,
			nuages = {
				couleur = { 120, 84, 80 },
				couverture = 0.62,
				densite = 0.5,
			},
		},
		materiaux = {
			bois = "Wood",
			sol = "Basalt",
			solAlt = "Slate",
			structure = "Basalt",
			structureAlt = "CrackedLava",
		},
		motsTendance = { "lava", "volcano", "magma" },
		motsTitre = { "Volcano", "Lava", "Magma" },
		nom = "Volcan",
		vide = {
			couleur = { 232, 84, 30 },
			genre = "lave",
			materiau = "CrackedLava",
			transparence = 0,
		},
	},
	titre = "Magma Evolution Simulator",
}

local SOURCE_JEU = [==[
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
]==]

local SOURCE_REGLES = [==[
local REGLAGES = {
	formes = { "Ember", "Spark", "Flame", "Blaze", "Magma Beast", "Inferno", "Volcano Titan", "Lava God" },
	zones = 8,
}

-- Règles chiffrées du format « +1 / évolution » (ModuleScript ReplicatedStorage.Parcours_Regles).
-- Module PUR : le serveur, l'interface, la construction de la map et le simulateur
-- d'équilibrage (fabrique/lib/equilibrage.luau) utilisent tous CES formules. Changer un
-- nombre ici change donc le jeu ET la mesure de sa durée.
-- `REGLAGES` (nombre de zones, noms des formes) est écrit au-dessus par la Fabrique.

local R = {}

R.NB_ZONES = REGLAGES.zones
R.FORMES = REGLAGES.formes
R.PUISSANCE_MAX = 1e15 -- au-delà, un nombre Luau n'est plus exact à l'unité près

-- Une orbe rapporte trois fois plus d'une zone à la suivante, mais le passage coûte sept
-- fois plus : chaque zone dure plus longtemps que la précédente, et renaître devient
-- nécessaire. Valeurs choisies en comparant 48 réglages avec le simulateur.
local GAIN_PAR_ZONE = 3
local PREMIER_PASSAGE = 60
local COUT_PAR_ZONE = 7
R.VALEUR_GROSSE_ORBE = 5 -- une grosse orbe vaut cinq petites
R.PART_PASSIVE = 0.2 -- gain par seconde sans rien ramasser, en part d'une orbe

function R.valeurOrbe(zone)
	return GAIN_PAR_ZONE ^ (zone - 1)
end

-- Puissance à atteindre pour quitter `zone`. Celle de la dernière zone est le prix du trophée.
function R.coutPassage(zone)
	return math.floor(PREMIER_PASSAGE * COUT_PAR_ZONE ^ (zone - 1))
end

-- Formes : la 2e arrive au bout de quelques secondes, la dernière juste avant le trophée.
local SEUILS = { 0 }
do
	local premier, dernier = 10, R.coutPassage(R.NB_ZONES) * 0.5
	local nb = #R.FORMES
	for k = 2, nb do
		SEUILS[k] = math.floor(premier * (dernier / premier) ^ ((k - 2) / math.max(1, nb - 2)))
	end
end
R.SEUILS = SEUILS

function R.forme(puissance)
	local k = 1
	while SEUILS[k + 1] and puissance >= SEUILS[k + 1] do
		k += 1
	end
	return k
end

-- Taille du personnage (1 = normale).
function R.taille(forme)
	return 1 + 0.22 * (forme - 1)
end

-- Renaissance : on repart de zéro, avec un multiplicateur définitif (×2, ×3, ×4…).
function R.coutRenaissance(renaissances)
	return math.floor(3 * R.coutPassage(math.min(3, R.NB_ZONES)) * 3.2 ^ renaissances)
end

R.AMELIORATIONS = {
	puissance = { ordre = 1, icone = "⚡", max = 10, prix = 20, hausse = 1.5, pas = 0.25 },
	vitesse = { ordre = 2, icone = "👟", max = 8, prix = 15, hausse = 1.5, pas = 1.5 },
	aimant = { ordre = 3, icone = "🧲", max = 8, prix = 15, hausse = 1.5, pas = 1.25 },
}

-- Prix (en monnaie du noyau) pour passer du niveau `niveau` au suivant ; nil au maximum.
function R.prixAmelioration(cle, niveau)
	local a = R.AMELIORATIONS[cle]
	if not a or niveau >= a.max then
		return nil
	end
	return math.floor(a.prix * a.hausse ^ niveau)
end

function R.multiplicateur(renaissances, niveauPuissance)
	return (1 + renaissances) * (1 + R.AMELIORATIONS.puissance.pas * niveauPuissance)
end

function R.vitesse(forme, niveauVitesse)
	return 16 + 0.5 * (forme - 1) + R.AMELIORATIONS.vitesse.pas * niveauVitesse
end

-- Distance à laquelle les orbes sont attirées.
function R.rayon(forme, niveauAimant)
	return 4 + R.taille(forme) + R.AMELIORATIONS.aimant.pas * niveauAimant
end

-- Monnaie gagnée aux grands moments.
function R.gainForme(forme)
	return 4 * forme
end
function R.gainPassage(zone)
	return 8 * zone
end
R.GAIN_RENAISSANCE = 40
R.GAIN_TROPHEE = 150
R.GAIN_CRISTAL = 3

local SUFFIXES = { "K", "M", "B", "T", "Qa" }
function R.abreger(n)
	n = math.floor(n)
	if n < 1000 then
		return tostring(n)
	end
	local rang = 0
	while n >= 1000 and rang < #SUFFIXES do
		n /= 1000
		rang += 1
	end
	n = math.floor(n * 10) / 10 -- arrondi vers le bas : on n'affiche jamais plus que ce que le joueur a
	return (n % 1 == 0 and string.format("%d", n) or string.format("%.1f", n)) .. SUFFIXES[rang]
end

return R
]==]

local SOURCE_INTERFACE = [==[
-- Interface du format « +1 / évolution » (LocalScript installé par le script de construction).
-- Elle affiche ce que le serveur envoie et transmet les demandes du joueur ; elle ne décide
-- de rien. Pensée pour le téléphone : gros boutons, tailles relatives, pouce à droite.
-- Français si le compte Roblox est en français, anglais sinon.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local joueur = Players.LocalPlayer
local R = require(ReplicatedStorage:WaitForChild("Parcours_Regles"))
local dossierMessages = ReplicatedStorage:WaitForChild("Evolution")
local versJoueur = dossierMessages:WaitForChild("VersJoueur")
local versServeur = dossierMessages:WaitForChild("VersServeur")
local map = workspace:WaitForChild("Parcours")
local barrieres = map:WaitForChild("Barrieres")
local collectibles = map:WaitForChild("Collectibles")

local TEXTES = {
	en = {
		ramasse = "Walk into the orbs to get stronger ⚡",
		objectifForme = "Next form: %s",
		objectifPortail = "Reach %s ⚡ to open the gate",
		objectifPortailOuvert = "Gate open! Go to zone %d ➜",
		objectifTrophee = "Reach %s ⚡ and touch the trophy 🏆",
		objectifTropheeOuvert = "Touch the trophy! 🏆",
		objectifFin = "Rebirth to win again 🔄",
		renaitre = "Rebirth ×%d",
		renaitrePrix = "%s ⚡",
		renaitrePret = "READY!",
		ameliorations = "Upgrades",
		puissance = "Power +25%",
		vitesse = "Speed",
		aimant = "Magnet",
		niveau = "Lv %d / %d",
		max = "MAX",
		evolution = "EVOLVED! %s",
		renaissance = "REBIRTH! Power ×%d forever",
		portailFerme = "Locked: you need %s ⚡",
		nouvelleZone = "Zone %d unlocked!",
		pasAssez = "You need %d crystals",
		amelioration = "Upgraded!",
		trophee = "YOU WIN! 🏆 %d",
	},
	fr = {
		ramasse = "Marche sur les orbes pour devenir plus fort ⚡",
		objectifForme = "Prochaine forme : %s",
		objectifPortail = "Atteins %s ⚡ pour ouvrir le portail",
		objectifPortailOuvert = "Portail ouvert ! Va dans la zone %d ➜",
		objectifTrophee = "Atteins %s ⚡ et touche le trophée 🏆",
		objectifTropheeOuvert = "Touche le trophée ! 🏆",
		objectifFin = "Renais pour regagner 🔄",
		renaitre = "Renaître ×%d",
		renaitrePrix = "%s ⚡",
		renaitrePret = "PRÊT !",
		ameliorations = "Améliorer",
		puissance = "Puissance +25 %",
		vitesse = "Vitesse",
		aimant = "Aimant",
		niveau = "Niv. %d / %d",
		max = "MAX",
		evolution = "ÉVOLUTION ! %s",
		renaissance = "RENAISSANCE ! Puissance ×%d pour toujours",
		portailFerme = "Fermé : il faut %s ⚡",
		nouvelleZone = "Zone %d débloquée !",
		pasAssez = "Il faut %d cristaux",
		amelioration = "Amélioré !",
		trophee = "GAGNÉ ! 🏆 %d",
	},
}
local T = TEXTES.en
do
	local ok, langue = pcall(function()
		return joueur.LocaleId
	end)
	if ok and type(langue) == "string" and string.sub(langue, 1, 2) == "fr" then
		T = TEXTES.fr
	end
end

local FOND = Color3.fromRGB(26, 24, 38)
local FOND_CLAIR = Color3.fromRGB(48, 44, 68)
local BLANC = Color3.fromRGB(255, 255, 255)
local OR = Color3.fromRGB(255, 205, 84)
local VERT = Color3.fromRGB(96, 214, 140)
local GRIS = Color3.fromRGB(150, 146, 170)
local ACCENT = map:GetAttribute("CouleurAura") or OR
local POLICE = Enum.Font.FredokaOne

local etat = nil

--------------------------------------------------------------------------------
-- Construction de l'interface
--------------------------------------------------------------------------------

local function creer(classe, props, enfants)
	local objet = Instance.new(classe)
	for cle, valeur in pairs(props) do
		if cle ~= "Parent" then
			objet[cle] = valeur
		end
	end
	for _, enfant in ipairs(enfants or {}) do
		enfant.Parent = objet
	end
	objet.Parent = props.Parent
	return objet
end

local function arrondi(rayon)
	return creer("UICorner", { CornerRadius = UDim.new(0, rayon) })
end

local function contour(couleur, epaisseur)
	return creer("UIStroke", { Color = couleur, Thickness = epaisseur, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function texte(props, tailleMax)
	props.BackgroundTransparency = 1
	props.Font = POLICE
	props.TextScaled = true
	props.TextColor3 = props.TextColor3 or BLANC
	props.TextStrokeColor3 = FOND
	props.TextStrokeTransparency = 0.4
	return creer("TextLabel", props, { creer("UITextSizeConstraint", { MaxTextSize = tailleMax or 28 }) })
end

local ecran = creer("ScreenGui", {
	Name = "InterfaceEvolution",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = joueur:WaitForChild("PlayerGui"),
})

-- Bas de l'écran : puissance, barre jusqu'à la prochaine forme, objectif en clair.
local panneau = creer("Frame", {
	Name = "Puissance",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -14),
	Size = UDim2.new(0.5, 0, 0, 96),
	BackgroundTransparency = 1,
	Parent = ecran,
}, { creer("UISizeConstraint", { MaxSize = Vector2.new(460, 96), MinSize = Vector2.new(230, 96) }) })
local textePuissance = texte({ Name = "Valeur", Size = UDim2.new(1, 0, 0, 40), Text = "0 ⚡", TextColor3 = OR, Parent = panneau }, 38)
local fondBarre = creer("Frame", {
	Name = "Barre",
	Position = UDim2.new(0, 0, 0, 42),
	Size = UDim2.new(1, 0, 0, 24),
	BackgroundColor3 = FOND,
	BackgroundTransparency = 0.15,
	Parent = panneau,
}, { arrondi(12), contour(FOND_CLAIR, 2) })
local jauge = creer("Frame", { Name = "Jauge", Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = ACCENT, BorderSizePixel = 0, Parent = fondBarre }, { arrondi(12) })
local texteForme = texte({ Name = "Forme", Size = UDim2.new(1, 0, 1, 0), Text = R.FORMES[1], ZIndex = 2, Parent = fondBarre }, 18)
local texteObjectif = texte({ Name = "Objectif", Position = UDim2.new(0, 0, 0, 70), Size = UDim2.new(1, 0, 0, 24), Text = T.ramasse, Parent = panneau }, 20)

-- Droite : renaître, améliorer.
local function grosBouton(nom, icone, hauteur)
	local b = creer("TextButton", {
		Name = nom,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, hauteur),
		Size = UDim2.new(0, 112, 0, 72),
		BackgroundColor3 = FOND,
		BackgroundTransparency = 0.1,
		Text = "",
		AutoButtonColor = true,
		Parent = ecran,
	}, { arrondi(14) })
	local trait = contour(FOND_CLAIR, 3)
	trait.Parent = b
	texte({ Name = "Icone", Position = UDim2.new(0, 0, 0, 4), Size = UDim2.new(1, 0, 0, 26), Text = icone, Parent = b }, 24)
	local titre = texte({ Name = "Titre", Position = UDim2.new(0, 4, 0, 30), Size = UDim2.new(1, -8, 0, 20), Text = "", Parent = b }, 17)
	local sous = texte({ Name = "Sous", Position = UDim2.new(0, 4, 0, 50), Size = UDim2.new(1, -8, 0, 18), Text = "", TextColor3 = GRIS, Parent = b }, 15)
	return b, titre, sous, trait
end
local boutonRenaitre, titreRenaitre, sousRenaitre, traitRenaitre = grosBouton("Renaitre", "🔄", -120)
local boutonAmeliorer, titreAmeliorer, sousAmeliorer = grosBouton("Ameliorer", "⬆", -36)
titreAmeliorer.Text = T.ameliorations
sousAmeliorer.Text = "⚡ 👟 🧲"

-- Panneau des trois améliorations.
local volet = creer("Frame", {
	Name = "Ameliorations",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -134, 0.5, -36),
	Size = UDim2.new(0, 270, 0, 204),
	BackgroundColor3 = FOND,
	BackgroundTransparency = 0.08,
	Visible = false,
	Parent = ecran,
}, { arrondi(16), contour(ACCENT, 2) })
local lignes = {}
for cle, amelioration in pairs(R.AMELIORATIONS) do
	local cadre = creer("Frame", {
		Name = cle,
		Position = UDim2.new(0, 10, 0, 10 + (amelioration.ordre - 1) * 62),
		Size = UDim2.new(1, -20, 0, 58),
		BackgroundColor3 = FOND_CLAIR,
		Parent = volet,
	}, { arrondi(12) })
	texte({ Position = UDim2.new(0, 6, 0, 8), Size = UDim2.new(0, 40, 0, 40), Text = amelioration.icone, Parent = cadre }, 32)
	texte({ Position = UDim2.new(0, 50, 0, 6), Size = UDim2.new(0, 108, 0, 24), Text = T[cle], TextXAlignment = Enum.TextXAlignment.Left, Parent = cadre }, 20)
	local niveau = texte({ Position = UDim2.new(0, 50, 0, 31), Size = UDim2.new(0, 108, 0, 20), Text = "", TextColor3 = GRIS, TextXAlignment = Enum.TextXAlignment.Left, Parent = cadre }, 16)
	local acheter = creer("TextButton", {
		Name = "Acheter",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.new(0, 78, 0, 44),
		BackgroundColor3 = OR,
		TextColor3 = FOND,
		Font = POLICE,
		TextScaled = true,
		Text = "",
		Parent = cadre,
	}, { arrondi(10), creer("UITextSizeConstraint", { MaxTextSize = 20 }) })
	acheter.Activated:Connect(function()
		versServeur:FireServer("ameliorer", cle)
	end)
	lignes[cle] = { niveau = niveau, acheter = acheter }
end
boutonAmeliorer.Activated:Connect(function()
	volet.Visible = not volet.Visible
end)
boutonRenaitre.Activated:Connect(function()
	if etat and etat.puissance >= R.coutRenaissance(etat.renaissances) then
		versServeur:FireServer("renaitre")
	end
end)

--------------------------------------------------------------------------------
-- Sensations : sons, chiffres qui s'envolent, bandeau, zoom
--------------------------------------------------------------------------------

local function son(nom, volume)
	return creer("Sound", { Name = nom, SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = volume, Parent = ecran })
end
local sonOrbe, sonGrand = son("SonOrbe", 0.12), son("SonGrand", 0.3)
local serie, derniereOrbe = 0, 0

-- Le son monte quand on enchaîne les orbes, et redescend si l'on s'arrête.
local function sonnerOrbe()
	local maintenant = os.clock()
	serie = (maintenant - derniereOrbe < 1.2) and math.min(serie + 1, 12) or 0
	derniereOrbe = maintenant
	sonOrbe.PlaybackSpeed = 1.3 + serie * 0.07
	sonOrbe:Play()
end

local volants = 0
local function envoler(message, couleur)
	if volants >= 6 then
		return -- pas plus de six à la fois : l'écran reste lisible
	end
	volants += 1
	local decalage = ((volants * 37) % 90) - 45
	local label = texte({
		Name = "Gain",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, decalage * 2, 0.62, 0),
		Size = UDim2.new(0, 150, 0, 34),
		Text = message,
		TextColor3 = couleur,
		Parent = ecran,
	}, 30)
	local mouvement = TweenService:Create(label, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, decalage * 2, 0.5, 0),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	mouvement.Completed:Connect(function()
		volants -= 1
		label:Destroy()
	end)
	mouvement:Play()
end

local bandeau = texte({
	Name = "Bandeau",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0.16, 0),
	Size = UDim2.new(0.7, 0, 0.1, 0),
	Text = "",
	Visible = false,
	Parent = ecran,
}, 60)
local numeroBandeau = 0
local function afficherBandeau(message, couleur, duree)
	numeroBandeau += 1
	local numero = numeroBandeau
	bandeau.Text = message
	bandeau.TextColor3 = couleur
	bandeau.Visible = true
	task.delay(duree or 2.2, function()
		if numero == numeroBandeau then
			bandeau.Visible = false
		end
	end)
end

local function secousse()
	local camera = workspace.CurrentCamera
	if camera then
		camera.FieldOfView = 82
		TweenService:Create(camera, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { FieldOfView = 70 }):Play()
	end
	sonGrand.PlaybackSpeed = 0.8
	sonGrand:Play()
end

local ANNONCES = {
	evolution = function(forme)
		afficherBandeau(string.format(T.evolution, R.FORMES[forme]), ACCENT, 2.5)
		secousse()
	end,
	renaissance = function(multiplicateur)
		afficherBandeau(string.format(T.renaissance, multiplicateur), VERT, 3)
		secousse()
	end,
	nouvelleZone = function(zone)
		afficherBandeau(string.format(T.nouvelleZone, zone), OR)
		secousse()
	end,
	trophee = function(nb)
		afficherBandeau(string.format(T.trophee, nb), OR, 5)
		secousse()
	end,
	portailFerme = function(cout)
		afficherBandeau(string.format(T.portailFerme, R.abreger(cout)), BLANC, 1.6)
	end,
	pasAssez = function(prix)
		afficherBandeau(string.format(T.pasAssez, prix), BLANC, 1.6)
	end,
	amelioration = function()
		afficherBandeau(T.amelioration, VERT, 1.2)
		sonGrand.PlaybackSpeed = 1.4
		sonGrand:Play()
	end,
	cristal = function(nb)
		envoler("+" .. nb .. " 🔮", Color3.fromRGB(206, 170, 255))
		sonnerOrbe()
	end,
}

--------------------------------------------------------------------------------
-- Affichage de l'état envoyé par le serveur
--------------------------------------------------------------------------------

-- Une seule consigne à la fois : c'est le tutoriel, et il ne s'arrête jamais.
local function objectif()
	local p = etat
	if p.renaissances == 0 and p.zone == 1 and p.forme == 1 then
		return T.ramasse
	end
	local cout = R.coutPassage(p.zone)
	if p.zone < R.NB_ZONES then
		if p.puissance >= cout then
			return string.format(T.objectifPortailOuvert, p.zone + 1)
		end
		return string.format(T.objectifPortail, R.abreger(cout))
	end
	if p.tropheeDuCycle then
		return T.objectifFin
	elseif p.puissance >= cout then
		return T.objectifTropheeOuvert
	end
	return string.format(T.objectifTrophee, R.abreger(cout))
end

local function afficher()
	local p = etat
	textePuissance.Text = R.abreger(p.puissance) .. " ⚡"
	local bas, haut = R.SEUILS[p.forme], R.SEUILS[p.forme + 1]
	local part = haut and math.clamp((p.puissance - bas) / (haut - bas), 0, 1) or 1
	jauge.Size = UDim2.new(part, 0, 1, 0)
	texteForme.Text = R.FORMES[p.forme] .. (haut and ("  ➜  " .. R.FORMES[p.forme + 1]) or "")
	texteObjectif.Text = objectif()

	local prixRenaitre = R.coutRenaissance(p.renaissances)
	local pret = p.puissance >= prixRenaitre
	titreRenaitre.Text = string.format(T.renaitre, p.renaissances + 2)
	sousRenaitre.Text = pret and T.renaitrePret or string.format(T.renaitrePrix, R.abreger(prixRenaitre))
	sousRenaitre.TextColor3 = pret and VERT or GRIS
	traitRenaitre.Color = pret and VERT or FOND_CLAIR

	for cle, ligne in pairs(lignes) do
		local niveau = p.niveaux[cle] or 0
		local prix = R.prixAmelioration(cle, niveau)
		ligne.niveau.Text = string.format(T.niveau, niveau, R.AMELIORATIONS[cle].max)
		ligne.acheter.Text = prix and ("🔮 " .. prix) or T.max
		ligne.acheter.BackgroundColor3 = prix and OR or GRIS
	end

	-- Les portails déjà payés s'ouvrent à l'écran de ce joueur seulement.
	for _, rideau in ipairs(barrieres:GetChildren()) do
		local ouvert = rideau:GetAttribute("Numero") < p.zone or p.puissance >= R.coutPassage(rideau:GetAttribute("Numero"))
		rideau.Transparency = ouvert and 1 or 0.55
	end
end

versJoueur.OnClientEvent:Connect(function(genre, a, b)
	if genre == "etat" then
		etat = a
		if a.orbes > 0 and a.gain >= 1 then
			envoler("+" .. R.abreger(a.gain), OR)
			sonnerOrbe()
		end
		afficher()
	elseif genre == "annonce" and ANNONCES[a] then
		ANNONCES[a](b)
	end
end)
versServeur:FireServer("pret")

--------------------------------------------------------------------------------
-- Orbes de l'île où l'on est : elles flottent (dessiné ici, pour ne rien coûter au serveur)
--------------------------------------------------------------------------------

-- Sur une grande map, Roblox peut n'envoyer les pièces lointaines que plus tard (streaming) :
-- on suit donc celles qui arrivent et celles qui repartent.
local orbes = {} -- [zone] = { [pièce] = position de repos }
local function suivreOrbe(piece)
	if piece.Name == "Orbe" then
		local zone = piece:GetAttribute("Zone")
		orbes[zone] = orbes[zone] or {}
		orbes[zone][piece] = piece.CFrame
	end
end
for _, piece in ipairs(collectibles:GetChildren()) do
	suivreOrbe(piece)
end
collectibles.ChildAdded:Connect(suivreOrbe)
collectibles.ChildRemoved:Connect(function(piece)
	local liste = orbes[piece:GetAttribute("Zone")]
	if liste then
		liste[piece] = nil
	end
end)
local temps = 0
RunService.Heartbeat:Connect(function(dt)
	temps += dt
	local liste = etat and orbes[etat.zone]
	for piece, repos in pairs(liste or {}) do
		piece.CFrame = repos * CFrame.new(0, 0.45 * math.sin(temps * 2.4 + repos.Position.X * 0.5), 0)
	end
end)
]==]

local REGLES = (function()
local REGLAGES = {
	formes = { "Ember", "Spark", "Flame", "Blaze", "Magma Beast", "Inferno", "Volcano Titan", "Lava God" },
	zones = 8,
}

-- Règles chiffrées du format « +1 / évolution » (ModuleScript ReplicatedStorage.Parcours_Regles).
-- Module PUR : le serveur, l'interface, la construction de la map et le simulateur
-- d'équilibrage (fabrique/lib/equilibrage.luau) utilisent tous CES formules. Changer un
-- nombre ici change donc le jeu ET la mesure de sa durée.
-- `REGLAGES` (nombre de zones, noms des formes) est écrit au-dessus par la Fabrique.

local R = {}

R.NB_ZONES = REGLAGES.zones
R.FORMES = REGLAGES.formes
R.PUISSANCE_MAX = 1e15 -- au-delà, un nombre Luau n'est plus exact à l'unité près

-- Une orbe rapporte trois fois plus d'une zone à la suivante, mais le passage coûte sept
-- fois plus : chaque zone dure plus longtemps que la précédente, et renaître devient
-- nécessaire. Valeurs choisies en comparant 48 réglages avec le simulateur.
local GAIN_PAR_ZONE = 3
local PREMIER_PASSAGE = 60
local COUT_PAR_ZONE = 7
R.VALEUR_GROSSE_ORBE = 5 -- une grosse orbe vaut cinq petites
R.PART_PASSIVE = 0.2 -- gain par seconde sans rien ramasser, en part d'une orbe

function R.valeurOrbe(zone)
	return GAIN_PAR_ZONE ^ (zone - 1)
end

-- Puissance à atteindre pour quitter `zone`. Celle de la dernière zone est le prix du trophée.
function R.coutPassage(zone)
	return math.floor(PREMIER_PASSAGE * COUT_PAR_ZONE ^ (zone - 1))
end

-- Formes : la 2e arrive au bout de quelques secondes, la dernière juste avant le trophée.
local SEUILS = { 0 }
do
	local premier, dernier = 10, R.coutPassage(R.NB_ZONES) * 0.5
	local nb = #R.FORMES
	for k = 2, nb do
		SEUILS[k] = math.floor(premier * (dernier / premier) ^ ((k - 2) / math.max(1, nb - 2)))
	end
end
R.SEUILS = SEUILS

function R.forme(puissance)
	local k = 1
	while SEUILS[k + 1] and puissance >= SEUILS[k + 1] do
		k += 1
	end
	return k
end

-- Taille du personnage (1 = normale).
function R.taille(forme)
	return 1 + 0.22 * (forme - 1)
end

-- Renaissance : on repart de zéro, avec un multiplicateur définitif (×2, ×3, ×4…).
function R.coutRenaissance(renaissances)
	return math.floor(3 * R.coutPassage(math.min(3, R.NB_ZONES)) * 3.2 ^ renaissances)
end

R.AMELIORATIONS = {
	puissance = { ordre = 1, icone = "⚡", max = 10, prix = 20, hausse = 1.5, pas = 0.25 },
	vitesse = { ordre = 2, icone = "👟", max = 8, prix = 15, hausse = 1.5, pas = 1.5 },
	aimant = { ordre = 3, icone = "🧲", max = 8, prix = 15, hausse = 1.5, pas = 1.25 },
}

-- Prix (en monnaie du noyau) pour passer du niveau `niveau` au suivant ; nil au maximum.
function R.prixAmelioration(cle, niveau)
	local a = R.AMELIORATIONS[cle]
	if not a or niveau >= a.max then
		return nil
	end
	return math.floor(a.prix * a.hausse ^ niveau)
end

function R.multiplicateur(renaissances, niveauPuissance)
	return (1 + renaissances) * (1 + R.AMELIORATIONS.puissance.pas * niveauPuissance)
end

function R.vitesse(forme, niveauVitesse)
	return 16 + 0.5 * (forme - 1) + R.AMELIORATIONS.vitesse.pas * niveauVitesse
end

-- Distance à laquelle les orbes sont attirées.
function R.rayon(forme, niveauAimant)
	return 4 + R.taille(forme) + R.AMELIORATIONS.aimant.pas * niveauAimant
end

-- Monnaie gagnée aux grands moments.
function R.gainForme(forme)
	return 4 * forme
end
function R.gainPassage(zone)
	return 8 * zone
end
R.GAIN_RENAISSANCE = 40
R.GAIN_TROPHEE = 150
R.GAIN_CRISTAL = 3

local SUFFIXES = { "K", "M", "B", "T", "Qa" }
function R.abreger(n)
	n = math.floor(n)
	if n < 1000 then
		return tostring(n)
	end
	local rang = 0
	while n >= 1000 and rang < #SUFFIXES do
		n /= 1000
		rang += 1
	end
	n = math.floor(n * 10) / 10 -- arrondi vers le bas : on n'affiche jamais plus que ce que le joueur a
	return (n % 1 == 0 and string.format("%d", n) or string.format("%.1f", n)) .. SUFFIXES[rang]
end

return R

end)()

--------------------------------------------------------------------------------
-- KIT DE CONSTRUCTION (commun à tous les formats de la Fabrique)
-- Outils, palette du thème, ambiance et décors. Ne dépend que de `FABRIQUE`.
--------------------------------------------------------------------------------

local Lighting = game:GetService("Lighting")
local ServerScriptService = game:GetService("ServerScriptService")

local THEME = FABRIQUE.theme

-- Générateur pseudo-aléatoire maison (Park–Miller). Le `Random` de Roblox ne donne
-- pas les mêmes tirages hors de Roblox : avec celui-ci, le jeu construit dans
-- Studio est exactement celui que le pipeline a construit et validé.
local rng = { etat = math.floor(FABRIQUE.graine) % 2147483646 + 1 }
function rng:suivant()
	self.etat = (self.etat * 48271) % 2147483647
	return (self.etat - 1) / 2147483646
end
function rng:NextNumber(a, b)
	local mini, maxi = a or 0, b or 1
	return mini + (maxi - mini) * self:suivant()
end
function rng:NextInteger(a, b)
	return math.floor(a + (b - a + 1) * self:suivant())
end

local TEXTURE_ETINCELLE = "rbxasset://textures/particles/sparkles_main.dds"
local TEXTURE_FUMEE = "rbxasset://textures/particles/smoke_main.dds"
local TEXTURE_FEU = "rbxasset://textures/particles/fire_main.dds"
local SON_COLLECTE = "rbxasset://sounds/electronicpingshort.wav"

-- Couleurs et matériaux du thème, convertis une fois pour toutes.
local C = {}
for cle, rvb in pairs(THEME.couleurs) do
	C[cle] = Color3.fromRGB(rvb[1], rvb[2], rvb[3])
end
C.blanc = Color3.fromRGB(250, 250, 250)
C.noir = Color3.fromRGB(24, 24, 28)
local MAT = {}
for cle, nom in pairs(THEME.materiaux) do
	MAT[cle] = Enum.Material[nom]
end

local K = {}

function K.rvb(t)
	return Color3.fromRGB(t[1], t[2], t[3])
end

-- Mélange de deux couleurs (t = 0 → a, t = 1 → b).
function K.melange(a, b, t)
	return Color3.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t)
end

-- Variation légère d'une couleur, pour éviter les aplats uniformes.
function K.nuance(c, force)
	local d = rng:NextNumber(-force, force)
	return Color3.new(math.clamp(c.R + d, 0, 1), math.clamp(c.G + d, 0, 1), math.clamp(c.B + d, 0, 1))
end

function K.hasard(a, b)
	return rng:NextNumber(a, b)
end

function K.choisir(liste)
	return liste[rng:NextInteger(1, #liste)]
end

--------------------------------------------------------------------------------
-- Nettoyage : le script est relançable (l'ancienne map est supprimée)
--------------------------------------------------------------------------------

do
	local ancienne = workspace:FindFirstChild("Parcours")
	if ancienne then
		ancienne:Destroy()
	end
	-- Les scripts aussi, y compris ceux d'un jeu d'un autre format collé avant dans la même place.
	local joueurScripts = game:GetService("StarterPlayer"):FindFirstChildOfClass("StarterPlayerScripts")
	for _, endroit in ipairs({
		{ ServerScriptService, "Parcours_Jeu" },
		{ game:GetService("ReplicatedStorage"), "Parcours_Regles" },
		{ joueurScripts, "Parcours_Interface" },
	}) do
		local ancien = endroit[1] and endroit[1]:FindFirstChild(endroit[2])
		if ancien then
			ancien:Destroy()
		end
	end
	for _, enfant in ipairs(Lighting:GetChildren()) do
		if string.sub(enfant.Name, 1, 4) == "Fab_" then
			enfant:Destroy()
		end
	end
	local nuages = workspace.Terrain:FindFirstChildOfClass("Clouds")
	if nuages then
		nuages:Destroy()
	end
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	local vieuxSpawn = workspace:FindFirstChild("SpawnLocation")
	if vieuxSpawn then
		vieuxSpawn:Destroy()
	end
end

--------------------------------------------------------------------------------
-- Dossiers
--------------------------------------------------------------------------------

local map = Instance.new("Folder")
map.Name = "Parcours"
map:SetAttribute("Nom", FABRIQUE.nom)
map:SetAttribute("Titre", FABRIQUE.titre)
map:SetAttribute("Format", FABRIQUE.format)
map:SetAttribute("Theme", THEME.cle)
map:SetAttribute("Graine", FABRIQUE.graine)

local D = {}
for _, nom in ipairs({
	"Structure", -- tout ce sur quoi on marche
	"Decor", -- purement visuel
	"Etapes", -- bornes de sauvegarde (attribut Numero)
	"Collectibles", -- gemmes à ramasser (attribut Valeur)
	"Dangers", -- tue au contact
	"Mobiles", -- tournent sur eux-mêmes (attribut VitesseRotation)
	"Fragiles", -- s'effacent quand on marche dessus
	"Tapis", -- tapis roulants (attribut VitesseTapis)
	"Bijoux", -- modèles visibles des gemmes, du trophée et des reliques (un dossier par objet)
	"Secrets", -- reliques cachées (attribut Secret = numéro)
}) do
	local dossier = Instance.new("Folder")
	dossier.Name = nom
	dossier.Parent = map
	D[nom] = dossier
end

--------------------------------------------------------------------------------
-- Pièces de base
--------------------------------------------------------------------------------

function K.piece(props)
	local p = Instance.new(props.Classe or "Part")
	p.Anchored = true
	p.CastShadow = props.CastShadow ~= false
	p.CanCollide = props.CanCollide ~= false
	if props.CanTouch ~= nil then
		p.CanTouch = props.CanTouch
	end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props.Shape then
		p.Shape = props.Shape
	end
	p.Size = props.Size or Vector3.new(1, 1, 1)
	p.CFrame = props.CFrame or CFrame.new(props.Position or Vector3.zero)
	p.Color = props.Color or C.structure
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Transparency = props.Transparency or 0
	p.Reflectance = props.Reflectance or 0
	p.Name = props.Name or "Decor"
	p.Parent = props.Parent or D.Decor
	return p
end

-- Pièce purement décorative : ni collision ni contact (on ne s'y coince pas).
function K.deco(props)
	props.CanCollide = false
	props.CanTouch = false
	props.Parent = props.Parent or D.Decor
	return K.piece(props)
end

-- Cylindre d'axe vertical (les cylindres Roblox ont leur axe sur X).
function K.cylindre(position, hauteur, diametre, props)
	props = props or {}
	props.Shape = Enum.PartType.Cylinder
	props.Size = Vector3.new(hauteur, diametre, diametre)
	props.CFrame = (props.CFrame or CFrame.new(position)) * CFrame.Angles(0, 0, math.rad(90))
	return K.piece(props)
end

function K.boule(position, diametre, props)
	props = props or {}
	props.Shape = Enum.PartType.Ball
	props.Size = Vector3.new(diametre, diametre, diametre)
	props.CFrame = CFrame.new(position)
	return K.piece(props)
end

-- Repère posé en `position`, dont l'axe -Z regarde dans la direction `vers`.
function K.repere(position, vers)
	return CFrame.new(position, position + vers)
end

function K.lumiere(parent, couleur, portee, luminosite)
	local l = Instance.new("PointLight")
	l.Color = couleur
	-- Volontairement modérées : trop de lumières fortes noient l'image dans un voile.
	l.Range = portee * 0.8
	l.Brightness = luminosite * 0.5
	l.Shadows = false
	l.Parent = parent
	return l
end

function K.emetteur(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Texture = props.Texture or TEXTURE_ETINCELLE
	e.Color = props.Color or ColorSequence.new(Color3.new(1, 1, 1))
	e.Size = props.Size or NumberSequence.new(1)
	e.Transparency = props.Transparency or NumberSequence.new(0.2, 1)
	e.Lifetime = props.Lifetime or NumberRange.new(2, 3)
	e.Rate = props.Rate or 5
	e.Speed = props.Speed or NumberRange.new(1, 2)
	e.SpreadAngle = props.SpreadAngle or Vector2.new(15, 15)
	e.Acceleration = props.Acceleration or Vector3.zero
	e.LightEmission = props.LightEmission or 0
	e.RotSpeed = props.RotSpeed or NumberRange.new(-40, 40)
	e.Rotation = NumberRange.new(0, 360)
	e.EmissionDirection = props.EmissionDirection or Enum.NormalId.Top
	e.Enabled = props.Enabled ~= false
	e.Parent = parent
	return e
end

-- Texte affiché sur une face d'une pièce.
function K.texte(piece, face, texte, couleurTexte)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = piece
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = texte
	label.TextColor3 = couleurTexte or C.blanc
	label.TextStrokeColor3 = C.noir
	label.TextStrokeTransparency = 0.3
	label.Parent = gui
	return gui
end

-- Texte flottant, toujours face à la caméra.
function K.etiquette(piece, texte, hauteur, couleurTexte)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.new(0, 280, 0, 64)
	gui.StudsOffset = Vector3.new(0, hauteur, 0)
	gui.MaxDistance = 260
	gui.Parent = piece
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = texte
	label.TextColor3 = couleurTexte or C.blanc
	label.TextStrokeColor3 = C.noir
	label.TextStrokeTransparency = 0.25
	label.Parent = gui
	return gui
end

--------------------------------------------------------------------------------
-- Ambiance : éclairage, atmosphère, nuages, étalonnage (tout vient du thème)
--------------------------------------------------------------------------------

function K.ambiance()
	local L = THEME.lumiere
	pcall(function()
		Lighting.Technology = Enum.Technology.Future
	end)
	Lighting.ClockTime = THEME.heure
	Lighting.GeographicLatitude = 28
	Lighting.Brightness = L.luminosite
	Lighting.ExposureCompensation = 0
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.Ambient = K.rvb(L.ambiance)
	Lighting.OutdoorAmbient = K.rvb(L.exterieur)
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.25

	local ciel = Instance.new("Sky") -- ciel physique par défaut de Roblox (pas de texture externe)
	ciel.Name = "Fab_Ciel"
	ciel.StarCount = 3000
	ciel.Parent = Lighting

	-- Netteté d'abord : la brume, l'éblouissement et le halo sont plafonnés, quel que
	-- soit le thème (retour de jeu : « trop de lumière, on ne voit rien »).
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Name = "Fab_Atmosphere"
	atmosphere.Density = math.min(L.atmosphere.densite, 0.26)
	atmosphere.Offset = L.atmosphere.decalage
	atmosphere.Color = K.rvb(L.atmosphere.couleur)
	atmosphere.Decay = K.rvb(L.atmosphere.declin)
	atmosphere.Glare = math.min(L.atmosphere.eblouissement, 0.1)
	atmosphere.Haze = math.min(L.atmosphere.brume, 0.6)
	atmosphere.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Name = "Fab_Bloom"
	bloom.Intensity = math.min(L.bloom.intensite, 0.12)
	bloom.Size = math.min(L.bloom.taille, 14)
	bloom.Threshold = math.max(L.bloom.seuil, 2)
	bloom.Parent = Lighting

	local correction = Instance.new("ColorCorrectionEffect")
	correction.Name = "Fab_Couleurs"
	correction.Brightness = 0
	correction.Contrast = L.correction.contraste
	correction.Saturation = L.correction.saturation
	correction.TintColor = K.rvb(L.correction.teinte)
	correction.Parent = Lighting

	local nuages = Instance.new("Clouds")
	nuages.Cover = L.nuages.couverture
	nuages.Density = L.nuages.densite
	nuages.Color = K.rvb(L.nuages.couleur)
	nuages.Parent = workspace.Terrain
end

--------------------------------------------------------------------------------
-- Décors
--------------------------------------------------------------------------------

-- Rocher : trois blocs imbriqués, tournés au hasard.
function K.rocher(position, taille, couleurRoche)
	couleurRoche = couleurRoche or C.structure
	for i = 1, 3 do
		local t = taille * (1.1 - i * 0.2)
		K.deco({
			Size = Vector3.new(t * K.hasard(0.9, 1.3), t * K.hasard(0.6, 1), t * K.hasard(0.9, 1.3)),
			CFrame = CFrame.new(position + Vector3.new(K.hasard(-0.3, 0.3) * taille, t * 0.3, K.hasard(-0.3, 0.3) * taille))
				* CFrame.Angles(K.hasard(-0.4, 0.4), K.hasard(0, 6.28), K.hasard(-0.4, 0.4)),
			Color = K.nuance(couleurRoche, 0.04),
			Material = MAT.structure,
			Name = "Rocher",
		})
	end
end

-- Grappe de cristaux lumineux (verre éclairé de l'intérieur).
function K.cristaux(position, hauteur, couleurCristal)
	couleurCristal = couleurCristal or C.accent
	for i = 1, 4 do
		local h = hauteur * (i == 1 and 1 or K.hasard(0.35, 0.7))
		local incline = (i == 1) and 0.08 or K.hasard(0.25, 0.5)
		local cap = K.hasard(0, 6.28)
		local cristal = K.deco({
			Size = Vector3.new(h * 0.22, h, h * 0.22),
			CFrame = CFrame.new(position)
				* CFrame.Angles(0, cap, 0)
				* CFrame.Angles(incline, 0, 0)
				* CFrame.new(0, h * 0.45, 0)
				* CFrame.Angles(0, math.rad(45), 0),
			Color = K.nuance(couleurCristal, 0.05),
			Material = Enum.Material.Glass,
			Transparency = 0.15,
			Reflectance = 0.1,
			CastShadow = false,
			Name = "Cristal",
		})
		if i == 1 then
			K.lumiere(cristal, couleurCristal, hauteur * 3 + 6, 1.6)
		end
	end
end

local ARBRES = {}

function ARBRES.feuillu(p, e)
	local h = 6 * e
	K.cylindre(p + Vector3.new(0, h / 2, 0), h, 1.1 * e, { Color = C.bois, Material = MAT.bois, Name = "Tronc", CanCollide = false, CanTouch = false })
	for i = 1, 4 do
		local a = i * 1.6 + K.hasard(0, 1)
		K.boule(
			p + Vector3.new(math.cos(a) * 1.6 * e, h + K.hasard(-0.6, 1.4) * e, math.sin(a) * 1.6 * e),
			K.hasard(3.6, 5) * e,
			{ Color = K.nuance(C.vegetal, 0.05), Material = Enum.Material.LeafyGrass, Name = "Feuillage", CanCollide = false, CanTouch = false }
		)
	end
end

function ARBRES.sapin(p, e)
	local h = 3 * e
	K.cylindre(p + Vector3.new(0, h / 2, 0), h, 0.9 * e, { Color = C.bois, Material = MAT.bois, Name = "Tronc", CanCollide = false, CanTouch = false })
	local y = h
	for i = 1, 4 do
		local d = (6.4 - i * 1.4) * e
		local epaisseur = 2 * e
		K.cylindre(p + Vector3.new(0, y + epaisseur / 2, 0), epaisseur, d, { Color = K.nuance(C.vegetal, 0.04), Material = Enum.Material.LeafyGrass, Name = "Etage", CanCollide = false, CanTouch = false })
		K.cylindre(p + Vector3.new(0, y + epaisseur + 0.1 * e, 0), 0.25 * e, d * 0.82, { Color = C.sol, Material = Enum.Material.Snow, Name = "Neige", CanCollide = false, CanTouch = false, CastShadow = false })
		y += epaisseur * 0.85
	end
end

function ARBRES.palmier(p, e)
	local position = CFrame.new(p) * CFrame.Angles(0, K.hasard(0, 6.28), 0)
	local segment = 2 * e
	for i = 1, 5 do
		position = position * CFrame.Angles(math.rad(5), 0, 0) * CFrame.new(0, segment, 0)
		K.deco({
			Size = Vector3.new((1.2 - i * 0.1) * e, segment * 1.1, (1.2 - i * 0.1) * e),
			CFrame = position * CFrame.new(0, -segment / 2, 0),
			Color = K.nuance(C.bois, 0.04),
			Material = MAT.bois,
			Name = "Tronc",
		})
	end
	for i = 1, 7 do
		local feuille = position * CFrame.Angles(0, i * 0.9, 0) * CFrame.Angles(math.rad(-28), 0, 0)
		K.deco({
			Size = Vector3.new(1.5 * e, 0.25 * e, 6 * e),
			CFrame = feuille * CFrame.new(0, 0, -3 * e),
			Color = K.nuance(C.vegetal, 0.05),
			Material = Enum.Material.LeafyGrass,
			Name = "Palme",
		})
	end
	K.boule(position.Position + Vector3.new(0.5 * e, -0.4 * e, 0), 0.9 * e, { Color = C.bois, Material = MAT.bois, Name = "Noix", CanCollide = false, CanTouch = false })
end

function ARBRES.mort(p, e)
	local h = 5.5 * e
	local tronc = CFrame.new(p) * CFrame.Angles(K.hasard(-0.1, 0.1), K.hasard(0, 6.28), K.hasard(-0.1, 0.1))
	K.deco({ Size = Vector3.new(0.9 * e, h, 0.9 * e), CFrame = tronc * CFrame.new(0, h / 2, 0), Color = C.bois, Material = MAT.bois, Name = "Tronc" })
	for i = 1, 3 do
		local branche = tronc * CFrame.new(0, h * (0.5 + i * 0.15), 0) * CFrame.Angles(0, i * 2.1, 0) * CFrame.Angles(math.rad(48), 0, 0)
		local longueur = (3.4 - i * 0.5) * e
		K.deco({ Size = Vector3.new(0.4 * e, longueur, 0.4 * e), CFrame = branche * CFrame.new(0, longueur / 2, 0), Color = C.bois, Material = MAT.bois, Name = "Branche" })
		K.deco({
			Size = Vector3.new(0.5 * e, 0.5 * e, 0.5 * e),
			CFrame = branche * CFrame.new(0, longueur, 0),
			Color = C.accent,
			Material = Enum.Material.Neon,
			CastShadow = false,
			Name = "Braise",
		})
	end
end

function ARBRES.sucette(p, e)
	local h = 7 * e
	K.cylindre(p + Vector3.new(0, h / 2, 0), h, 0.5 * e, { Color = C.blanc, Name = "Baton", CanCollide = false, CanTouch = false })
	local face = CFrame.new(p + Vector3.new(0, h + 1.6 * e, 0)) * CFrame.Angles(0, K.hasard(0, 6.28), 0)
	local teintes = { K.choisir({ C.accent, C.accent2, C.structureAlt }), C.blanc }
	for i = 1, 4 do
		K.deco({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.7 * e + i * 0.12 * e, (5 - i * 1.1) * e, (5 - i * 1.1) * e),
			CFrame = face,
			Color = teintes[(i % 2) + 1],
			Name = "Sucette",
		})
	end
end

function ARBRES.antenne(p, e)
	local h = 9 * e
	K.cylindre(p + Vector3.new(0, h / 2, 0), h, 0.5 * e, { Color = C.structureAlt, Material = Enum.Material.Metal, Name = "Mat", CanCollide = false, CanTouch = false })
	for i = 1, 3 do
		K.cylindre(p + Vector3.new(0, h * (0.35 + i * 0.18), 0), 0.25 * e, (3.6 - i * 0.8) * e, {
			Color = (i % 2 == 0) and C.accent2 or C.accent,
			Material = Enum.Material.Neon,
			Name = "Anneau",
			CanCollide = false,
			CanTouch = false,
			CastShadow = false,
		})
	end
	local tete = K.boule(p + Vector3.new(0, h + 0.4 * e, 0), 0.9 * e, { Color = C.accent2, Material = Enum.Material.Neon, Name = "Balise", CanCollide = false, CanTouch = false, CastShadow = false })
	K.lumiere(tete, C.accent2, 16, 1.4)
end

function K.arbre(position, echelle)
	local fabriquer = ARBRES[THEME.decor.arbre] or ARBRES.feuillu
	fabriquer(position, echelle or 1)
end

local LAMPES = {}

function LAMPES.brasero(p)
	K.cylindre(p + Vector3.new(0, 1.5, 0), 3, 1.1, { Color = C.structure, Material = MAT.structure, Name = "Pied", CanCollide = false, CanTouch = false })
	local coupe = K.cylindre(p + Vector3.new(0, 3.3, 0), 0.7, 2.6, { Color = C.structureAlt, Material = Enum.Material.Metal, Name = "Coupe", CanCollide = false, CanTouch = false })
	K.cylindre(p + Vector3.new(0, 3.7, 0), 0.2, 2.1, { Color = C.accent, Material = Enum.Material.Neon, Name = "Braises", CanCollide = false, CanTouch = false, CastShadow = false })
	K.lumiere(coupe, C.accent, 22, 2)
	K.emetteur(coupe, {
		Texture = TEXTURE_FEU,
		Color = ColorSequence.new(C.accent2, C.danger),
		Size = NumberSequence.new(1.6, 0.2),
		Lifetime = NumberRange.new(0.6, 1.1),
		Rate = 9,
		Speed = NumberRange.new(2, 4),
		LightEmission = 1,
	})
end

function LAMPES.cristal(p)
	K.cristaux(p, 4.2, C.accent)
end

function LAMPES.lanterne(p)
	K.deco({ Size = Vector3.new(0.5, 6, 0.5), Position = p + Vector3.new(0, 3, 0), Color = C.bois, Material = MAT.bois, Name = "Poteau" })
	K.deco({ Size = Vector3.new(0.35, 0.35, 2), Position = p + Vector3.new(0, 5.8, 0.8), Color = C.bois, Material = MAT.bois, Name = "Bras" })
	local verre = K.deco({ Size = Vector3.new(0.9, 1.2, 0.9), Position = p + Vector3.new(0, 4.8, 1.6), Color = C.accent, Material = Enum.Material.Neon, CastShadow = false, Name = "Lanterne" })
	K.deco({ Size = Vector3.new(1.2, 0.2, 1.2), Position = p + Vector3.new(0, 5.5, 1.6), Color = C.structureAlt, Material = Enum.Material.Metal, Name = "Chapeau" })
	K.lumiere(verre, C.accent, 20, 1.6)
end

function LAMPES.sucre(p)
	for i = 0, 5 do
		K.cylindre(p + Vector3.new(0, 0.5 + i, 0), 1, 0.7, { Color = (i % 2 == 0) and C.danger or C.blanc, Name = "Sucre", CanCollide = false, CanTouch = false })
	end
	local globe = K.boule(p + Vector3.new(0, 6.9, 0), 1.8, { Color = C.accent2, Material = Enum.Material.Neon, Name = "Globe", CanCollide = false, CanTouch = false, CastShadow = false })
	K.lumiere(globe, C.accent2, 18, 1.2)
end

function LAMPES.tube(p)
	K.deco({ Size = Vector3.new(0.6, 7, 0.6), Position = p + Vector3.new(0, 3.5, 0), Color = C.structure, Material = Enum.Material.Metal, Name = "Poteau" })
	local teinte = K.choisir({ C.accent, C.accent2 })
	local tube = K.deco({ Size = Vector3.new(0.3, 5, 0.3), Position = p + Vector3.new(0.45, 4, 0), Color = teinte, Material = Enum.Material.Neon, CastShadow = false, Name = "Tube" })
	K.lumiere(tube, teinte, 20, 1.8)
end

function LAMPES.projecteur(p)
	K.deco({ Size = Vector3.new(0.5, 8, 0.5), Position = p + Vector3.new(0, 4, 0), Color = C.structureAlt, Material = Enum.Material.Metal, Name = "Mat" })
	local tete = K.deco({
		Size = Vector3.new(1.4, 1, 1.8),
		CFrame = CFrame.new(p + Vector3.new(0, 8.2, 0.5)) * CFrame.Angles(math.rad(-40), 0, 0),
		Color = C.structureAlt,
		Material = Enum.Material.Metal,
		Name = "Projecteur",
	})
	K.deco({
		Size = Vector3.new(1.1, 0.7, 0.2),
		CFrame = tete.CFrame * CFrame.new(0, 0, -0.95),
		Color = C.accent2,
		Material = Enum.Material.Neon,
		CastShadow = false,
		Name = "Lentille",
	})
	local faisceau = Instance.new("SpotLight")
	faisceau.Color = C.accent2
	faisceau.Range = 34
	faisceau.Angle = 70
	faisceau.Brightness = 2.4
	faisceau.Face = Enum.NormalId.Front
	faisceau.Shadows = false
	faisceau.Parent = tete
end

function K.lampe(position)
	local fabriquer = LAMPES[THEME.decor.lampe] or LAMPES.lanterne
	fabriquer(position)
end

local SPECIAUX = {}

function SPECIAUX.geyser(p)
	for i = 1, 6 do
		local a = i * 1.05
		K.rocher(p + Vector3.new(math.cos(a) * 2.6, -0.4, math.sin(a) * 2.6), 1.8, C.structure)
	end
	local bassin = K.cylindre(p + Vector3.new(0, 0.25, 0), 0.5, 4, { Color = C.danger, Material = Enum.Material.Neon, Name = "Magma", CanCollide = false, CanTouch = false, CastShadow = false })
	K.lumiere(bassin, C.accent, 26, 2.2)
	K.emetteur(bassin, {
		Texture = TEXTURE_FEU,
		Color = ColorSequence.new(C.accent2, C.danger),
		Size = NumberSequence.new(1.4, 0.1),
		Lifetime = NumberRange.new(0.8, 1.6),
		Rate = 12,
		Speed = NumberRange.new(10, 18),
		Acceleration = Vector3.new(0, -24, 0),
		SpreadAngle = Vector2.new(12, 12),
		LightEmission = 1,
	})
end

function SPECIAUX.stalagmite(p)
	K.cristaux(p, 7, C.solAlt)
	K.cristaux(p + Vector3.new(2.4, 0, 1.2), 4, C.accent)
end

function SPECIAUX.idole(p)
	K.deco({ Size = Vector3.new(4.4, 1, 4.4), Position = p + Vector3.new(0, 0.5, 0), Color = C.structureAlt, Material = MAT.structureAlt, Name = "Socle" })
	K.deco({ Size = Vector3.new(3.2, 4.4, 3), Position = p + Vector3.new(0, 3.2, 0), Color = C.structure, Material = MAT.structure, Name = "Tete" })
	K.deco({ Size = Vector3.new(3.8, 0.8, 3.4), Position = p + Vector3.new(0, 5.6, 0), Color = C.structureAlt, Material = MAT.structureAlt, Name = "Coiffe" })
	for _, cote in ipairs({ -0.8, 0.8 }) do
		local oeil = K.deco({ Size = Vector3.new(0.7, 0.5, 0.3), Position = p + Vector3.new(cote, 3.9, -1.5), Color = C.accent, Material = Enum.Material.Neon, CastShadow = false, Name = "Oeil" })
		K.lumiere(oeil, C.accent, 8, 1)
	end
	K.deco({ Size = Vector3.new(1.8, 0.4, 0.3), Position = p + Vector3.new(0, 2.2, -1.5), Color = C.noir, Name = "Bouche" })
	K.deco({ Size = Vector3.new(0.7, 1.4, 0.6), Position = p + Vector3.new(0, 3.1, -1.6), Color = C.structureAlt, Material = MAT.structureAlt, Name = "Nez" })
end

function SPECIAUX.gateau(p)
	local teintes = { C.structure, C.accent, C.structure }
	for i = 1, 3 do
		local d = 6.4 - i * 1.5
		K.cylindre(p + Vector3.new(0, (i - 1) * 1.7 + 0.75, 0), 1.5, d, { Color = teintes[i], Name = "Etage", CanCollide = false, CanTouch = false })
		K.cylindre(p + Vector3.new(0, (i - 1) * 1.7 + 1.6, 0), 0.3, d + 0.3, { Color = C.blanc, Name = "Glacage", CanCollide = false, CanTouch = false, CastShadow = false })
	end
	local cerise = K.boule(p + Vector3.new(0, 5.9, 0), 1.2, { Color = C.danger, Reflectance = 0.2, Name = "Cerise", CanCollide = false, CanTouch = false })
	K.lumiere(cerise, C.accent, 10, 0.6)
end

function SPECIAUX.hologramme(p)
	K.cylindre(p + Vector3.new(0, 0.3, 0), 0.6, 3.4, { Color = C.structureAlt, Material = Enum.Material.Metal, Name = "Socle", CanCollide = false, CanTouch = false })
	K.cylindre(p + Vector3.new(0, 0.65, 0), 0.12, 2.8, { Color = C.accent, Material = Enum.Material.Neon, Name = "Anneau", CanCollide = false, CanTouch = false, CastShadow = false })
	local cube = K.deco({
		Size = Vector3.new(2.2, 2.2, 2.2),
		CFrame = CFrame.new(p + Vector3.new(0, 3.6, 0)) * CFrame.Angles(math.rad(35), 0, math.rad(35)),
		Color = C.accent2,
		Material = Enum.Material.ForceField,
		CastShadow = false,
		Parent = D.Mobiles,
		Name = "Hologramme",
	})
	cube:SetAttribute("VitesseRotation", 0.9)
	K.lumiere(cube, C.accent2, 16, 1.4)
end

function SPECIAUX.mirador(p)
	for _, coin in ipairs({ { -1.6, -1.6 }, { 1.6, -1.6 }, { -1.6, 1.6 }, { 1.6, 1.6 } }) do
		K.deco({ Size = Vector3.new(0.5, 9, 0.5), Position = p + Vector3.new(coin[1], 4.5, coin[2]), Color = C.structureAlt, Material = Enum.Material.Metal, Name = "Pied" })
	end
	K.deco({ Size = Vector3.new(4.6, 0.5, 4.6), Position = p + Vector3.new(0, 9.2, 0), Color = C.bois, Material = MAT.bois, Name = "Plancher" })
	for _, cote in ipairs({ { 0, -2.2, 4.6, 0.3 }, { 0, 2.2, 4.6, 0.3 }, { -2.2, 0, 0.3, 4.6 }, { 2.2, 0, 0.3, 4.6 } }) do
		K.deco({ Size = Vector3.new(cote[3], 1.6, cote[4]), Position = p + Vector3.new(cote[1], 10.2, cote[2]), Color = C.structure, Material = MAT.structure, Name = "Garde" })
	end
	K.deco({ Size = Vector3.new(5.6, 0.5, 5.6), Position = p + Vector3.new(0, 13.2, 0), Color = C.structureAlt, Material = Enum.Material.Metal, Name = "Toit" })
	for _, coin in ipairs({ { -2, -2 }, { 2, -2 }, { -2, 2 }, { 2, 2 } }) do
		K.deco({ Size = Vector3.new(0.3, 2.6, 0.3), Position = p + Vector3.new(coin[1], 11.8, coin[2]), Color = C.structureAlt, Material = Enum.Material.Metal, Name = "Montant" })
	end
	local phare = K.boule(p + Vector3.new(0, 13.9, 0), 1.1, { Color = C.danger, Material = Enum.Material.Neon, Name = "Gyrophare", CanCollide = false, CanTouch = false, CastShadow = false })
	K.lumiere(phare, C.danger, 24, 1.8)
end

function K.special(position)
	local fabriquer = SPECIAUX[THEME.decor.special]
	if fabriquer then
		fabriquer(position)
	else
		K.cristaux(position, 5, C.accent)
	end
end

-- Un décor tiré au hasard parmi ceux du thème, posé sur `position` (au sol).
function K.decorHasard(position)
	local tirage = rng:NextNumber()
	if tirage < 0.34 then
		K.arbre(position, K.hasard(0.8, 1.3))
	elseif tirage < 0.58 then
		K.rocher(position, K.hasard(1.6, 3.2))
	elseif tirage < 0.78 then
		K.lampe(position)
	elseif tirage < 0.9 then
		K.cristaux(position, K.hasard(2.4, 4.2), K.choisir({ C.accent, C.accent2 }))
	else
		K.special(position)
	end
end

--------------------------------------------------------------------------------
-- Formes à facettes
--------------------------------------------------------------------------------

-- Pyramide à base carrée (côté 2 × demi) faite de quatre pièces en coin.
-- `cf` : centre de la base ; la pointe est à `hauteur` au-dessus (en dessous si `inverse`).
-- Orientation vérifiée dans le vrai moteur : le sommet d'une CornerWedgePart est
-- au coin (+X, +Y, -Z) de sa boîte.
function K.pyramide(cf, demi, hauteur, props, inverse)
	local base = inverse and (cf * CFrame.Angles(math.pi, 0, 0)) or cf
	local pieces = {}
	for quart = 0, 3 do
		local p = Instance.new("CornerWedgePart")
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CastShadow = props.CastShadow == true
		p.Size = Vector3.new(demi, hauteur, demi)
		p.CFrame = base * CFrame.new(0, hauteur / 2, 0) * CFrame.Angles(0, quart * math.pi / 2, 0) * CFrame.new(-demi / 2, 0, demi / 2)
		p.Color = props.Color
		p.Material = props.Material or Enum.Material.Glass
		p.Transparency = props.Transparency or 0
		p.Reflectance = props.Reflectance or 0
		p.Name = props.Name or "Facette"
		p.Parent = props.Parent or D.Decor
		table.insert(pieces, p)
	end
	return pieces
end

-- Gemme taillée : deux pyramides tête-bêche (huit facettes).
function K.joyau(centre, taille, teinte, parent)
	local cf = CFrame.new(centre)
	local haut, bas = taille * 0.75, taille * 1.15
	local demi = taille * 0.62
	K.pyramide(cf * CFrame.new(0, (bas - haut) / 2, 0), demi, haut, { Color = K.melange(teinte, C.blanc, 0.3), Reflectance = 0.25, Parent = parent, Name = "Couronne" })
	K.pyramide(cf * CFrame.new(0, (bas - haut) / 2, 0), demi, bas, { Color = teinte, Reflectance = 0.2, Parent = parent, Name = "Culasse" }, true)
end

-- Coupe de vainqueur : pied, tige, vasque évasée, deux anses, joyau au sommet.
function K.coupe(centre, teinte, parent)
	local function disque(y, hauteur, diametre, couleurDisque, materiau)
		return K.cylindre(centre + Vector3.new(0, y, 0), hauteur, diametre, {
			Color = couleurDisque or teinte,
			Material = materiau or Enum.Material.Metal,
			Reflectance = 0.25,
			CanCollide = false,
			CanTouch = false,
			Parent = parent,
			Name = "Coupe",
		})
	end
	disque(-1.75, 0.4, 2.3, C.structureAlt, MAT.structureAlt)
	disque(-1.45, 0.25, 1.7)
	disque(-0.95, 0.8, 0.5)
	K.boule(centre + Vector3.new(0, -0.5, 0), 0.8, { Color = teinte, Material = Enum.Material.Metal, Reflectance = 0.25, CanCollide = false, CanTouch = false, Parent = parent, Name = "Noeud" })
	disque(-0.15, 0.3, 1.2)
	disque(0.2, 0.5, 1.8)
	disque(0.7, 0.6, 2.3)
	disque(1.25, 0.6, 2.7)
	disque(1.6, 0.14, 2.95, K.melange(teinte, C.blanc, 0.4))
	disque(1.5, 0.1, 2.3, C.noir, Enum.Material.SmoothPlastic) -- l'intérieur, sombre : la vasque paraît creuse
	for _, cote in ipairs({ -1, 1 }) do
		for _, barre in ipairs({ { 1.75, 1.2, 0.9, 0.22 }, { 1.75, 0.3, 0.9, 0.22 }, { 2.1, 0.75, 0.22, 1.1 } }) do
			K.deco({
				Size = Vector3.new(barre[3], barre[4], 0.3),
				Position = centre + Vector3.new(cote * barre[1], barre[2], 0),
				Color = teinte,
				Material = Enum.Material.Metal,
				Reflectance = 0.25,
				Parent = parent,
				Name = "Anse",
			})
		end
	end
	K.joyau(centre + Vector3.new(0, 2.5, 0), 0.7, C.accent, parent)
end

-- Relique secrète : un joyau dans un anneau, sur un petit socle.
function K.relique(centre, parent)
	K.joyau(centre, 0.9, C.accent2, parent)
	for _, angle in ipairs({ 0, math.pi / 2 }) do
		K.deco({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.14, 2.9, 2.9),
			CFrame = CFrame.new(centre) * CFrame.Angles(0, angle, 0),
			Color = C.piece,
			Material = Enum.Material.Metal,
			Transparency = 0.55,
			Reflectance = 0.2,
			CastShadow = false,
			Parent = parent,
			Name = "Anneau",
		})
	end
end

--------------------------------------------------------------------------------
-- Gemmes à ramasser (1, 5 ou 25 points) et reliques secrètes
--
-- Chaque objet a une pièce invisible dans `Collectibles` (c'est elle qu'on touche)
-- et un modèle visible dans `Bijoux/<Id>`, que le script de jeu soude à la pièce
-- invisible : ainsi tout le modèle tourne et flotte d'un bloc.
--------------------------------------------------------------------------------

local prochainBijou = 0

function K.bijou(position, taille, options)
	prochainBijou += 1
	local id = "B" .. prochainBijou
	local coeur = K.piece({
		Size = taille,
		Position = position,
		Transparency = 1,
		CanCollide = false,
		CastShadow = false,
		Parent = options.Parent or D.Collectibles,
		Name = options.Name or "Gemme",
	})
	coeur:SetAttribute("Bijou", id)
	local dossier = Instance.new("Folder")
	dossier.Name = id
	dossier.Parent = D.Bijoux
	local son = Instance.new("Sound")
	son.SoundId = SON_COLLECTE
	son.Volume = 0.22 -- discret : le son d'origine, plus fort et plus grave, était pénible
	son.PlaybackSpeed = options.pitch or 1.8
	son.RollOffMaxDistance = 60
	son.Parent = coeur
	K.emetteur(coeur, {
		Color = ColorSequence.new(options.couleur, Color3.new(1, 1, 1)),
		Size = NumberSequence.new(0.7, 0.1),
		Lifetime = NumberRange.new(0.4, 0.8),
		Rate = 0,
		Speed = NumberRange.new(4, 8),
		SpreadAngle = Vector2.new(180, 180),
		LightEmission = 0.6,
		Enabled = false,
	})
	return coeur, dossier
end

function K.gemme(position, valeur)
	local infos = {
		[1] = { couleur = C.piece, taille = 1.15, pitch = 1.9 },
		[5] = { couleur = C.accent2, taille = 1.6, pitch = 1.6 },
		[25] = { couleur = C.piece, taille = 2.6, pitch = 1.25 },
	}
	local info = infos[valeur] or infos[1]
	local boite = (valeur == 25) and Vector3.new(4.4, 5.6, 4.4) or Vector3.new(info.taille * 1.7, info.taille * 2.4, info.taille * 1.7)
	local coeur, dossier = K.bijou(position, boite, { couleur = info.couleur, pitch = info.pitch })
	coeur:SetAttribute("Valeur", valeur)
	if valeur == 25 then
		K.coupe(position, info.couleur, dossier)
		K.lumiere(coeur, info.couleur, 14, 1.6)
	else
		K.joyau(position, info.taille, info.couleur, dossier)
		if valeur > 1 then
			K.lumiere(coeur, info.couleur, 9, 1.4)
		end
	end
	return coeur
end

-- Relique secrète : comptée une fois par joueur, pour toujours (attribut Secret = numéro).
function K.secret(position, numero)
	local coeur, dossier = K.bijou(position, Vector3.new(3, 3.4, 3), { couleur = C.accent2, pitch = 1.05, Parent = D.Secrets, Name = "Relique" })
	coeur:SetAttribute("Secret", numero)
	coeur:SetAttribute("Collectible", true) -- le validateur vérifie ainsi qu'on peut l'atteindre
	K.relique(position, dossier)
	K.lumiere(coeur, C.accent2, 12, 1.6)
	return coeur
end

--------------------------------------------------------------------------------
-- Vide mortel sous la map, brume, point d'apparition, îlots de décor
--------------------------------------------------------------------------------

function K.vide(centre, taille)
	local V = THEME.vide
	-- Une pièce Roblox ne dépasse pas 2048 studs de côté : on pave en longueur si besoin.
	local nb = math.ceil(taille.Z / 1800)
	local longueur = taille.Z / nb
	for n = 1, nb do
		local milieu = centre + Vector3.new(0, 0, -taille.Z / 2 + (n - 0.5) * longueur)
		local dalle = Vector3.new(taille.X, taille.Y, longueur)
		K.piece({
			Size = dalle,
			Position = milieu,
			Color = K.rvb(V.couleur),
			Material = Enum.Material[V.materiau],
			Transparency = V.transparence,
			Reflectance = (V.genre == "eau") and 0.25 or 0,
			CanCollide = false,
			CastShadow = false,
			Parent = D.Dangers,
			Name = "Vide",
		})
		if V.genre == "eau" then
			K.deco({ Size = dalle, Position = milieu - Vector3.new(0, 6, 0), Color = K.melange(K.rvb(V.couleur), C.noir, 0.6), Name = "Fond" })
		end
	end
	workspace.FallenPartsDestroyHeight = centre.Y - 30
end

-- Brume qui monte du vide, autour d'un point.
function K.brume(position, teinte)
	local source = K.deco({ Size = Vector3.new(30, 1, 30), Position = position, Transparency = 1, CastShadow = false, Name = "Brume" })
	K.emetteur(source, {
		Texture = TEXTURE_FUMEE,
		Color = ColorSequence.new(teinte),
		Size = NumberSequence.new(9, 14),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.8), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(6, 9),
		Rate = 1.5,
		Speed = NumberRange.new(1.5, 3),
		SpreadAngle = Vector2.new(30, 30),
	})
end

-- Point d'apparition (un seul : les étapes suivantes sont gérées par le script de jeu).
function K.spawn(cf)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Depart"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = cf * CFrame.new(0, 0.5, 0)
	spawn.Color = C.accent
	spawn.Material = Enum.Material.Neon
	spawn.Transparency = 0.3
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = map
	K.deco({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, 13, 13),
		CFrame = cf * CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = C.structureAlt,
		Material = MAT.structureAlt,
		Name = "Rosace",
	})
	return spawn
end

-- Îlot flottant purement décoratif (sans collision : on ne peut pas s'y coincer).
function K.ilot(centre, rayon)
	K.cylindre(centre + Vector3.new(0, -1.2, 0), 2.4, rayon * 2, { Color = K.nuance(C.sol, 0.03), Material = MAT.sol, CanCollide = false, CanTouch = false, Name = "Ilot" })
	local y = -2.4
	for i, part in ipairs({ { 4, 1.6 }, { 5, 1 }, { 6, 0.45 } }) do
		K.cylindre(centre + Vector3.new(K.hasard(-0.6, 0.6), y - part[1] / 2, K.hasard(-0.6, 0.6)), part[1], rayon * part[2], {
			Color = K.nuance((i == 1) and C.structure or C.structureAlt, 0.04),
			Material = (i == 1) and MAT.structure or MAT.structureAlt,
			CanCollide = false,
			CanTouch = false,
			Name = "Roche",
		})
		y -= part[1] * 0.85
	end
	K.decorHasard(centre)
	if rayon > 8 then
		local a = K.hasard(0, 6.28)
		K.rocher(centre + Vector3.new(math.cos(a) * rayon * 0.6, 0, math.sin(a) * rayon * 0.6), 2.2)
	end
end

--------------------------------------------------------------------------------
-- MAP DU FORMAT « +1 / ÉVOLUTION »
--
-- Une chaîne d'îles : on ramasse des orbes, on grandit, on paie en puissance le
-- passage vers l'île suivante. Chaque île a son monument, son dessin d'orbes et sa
-- teinte. Le script de jeu (evolution.server.lua) ne se sert que de positions : ni
-- physique ni contact, donc tout le jeu se teste hors de Roblox.
--------------------------------------------------------------------------------

local R = REGLES -- mêmes règles que dans le jeu : les prix affichés sur les portails en viennent

local Y_SOL = 40 -- altitude du sol des îles
local RAYON = 44 -- rayon d'une île
local LARGEUR_PONT = 14
local ECART = 104 -- distance entre deux centres d'île, le long de la chaîne
local NB = FABRIQUE.etapes

local D_PORTAILS = Instance.new("Folder")
D_PORTAILS.Name = "Portails" -- marqueurs invisibles : attributs Numero (zone quittée)
D_PORTAILS.Parent = map
local D_BARRIERES = Instance.new("Folder")
D_BARRIERES.Name = "Barrieres" -- rideaux visibles, effacés par l'interface de chaque joueur
D_BARRIERES.Parent = map

local centres = {}
for i = 1, NB do
	centres[i] = Vector3.new((i == 1) and 0 or 17 * math.sin(i * 1.35), Y_SOL, (i - 1) * ECART)
end

-- Repère du centre d'une île, tourné vers la suivante (la dernière garde la direction d'arrivée).
local function repereIle(i)
	local vers = (i < NB) and (centres[i + 1] - centres[i]) or (centres[i] - centres[i - 1])
	return K.repere(centres[i], vers.Unit)
end

--------------------------------------------------------------------------------
-- Île : sol, roche dessous, muret (ouvert devant les ponts), décor du pourtour
--------------------------------------------------------------------------------

local function ile(i)
	local centre = centres[i]
	-- Du sol du thème vers l'accent, île après île : on voit que l'on avance.
	local avance = (i - 1) / math.max(1, NB - 1)
	local base = (i % 2 == 1) and C.sol or C.solAlt
	local materiau = (i % 2 == 1) and MAT.sol or MAT.solAlt
	local teinte = K.melange(base, C.accent, 0.28 * avance)

	local sol = K.cylindre(centre + Vector3.new(0, -3, 0), 6, RAYON * 2, { Color = teinte, Material = materiau, Parent = D.Structure, Name = "Ile" .. i })
	sol:SetAttribute("Zone", i)
	K.cylindre(centre + Vector3.new(0, -3.2, 0), 5.6, RAYON * 2 + 1.6, { Color = C.structureAlt, Material = MAT.structureAlt, CanCollide = false, CanTouch = false, Name = "Bordure" })
	-- Dallage en cercles : le sol guide l'œil vers le monument, et les orbes s'y détachent.
	for n, cercle in ipairs({
		{ 74, K.melange(teinte, C.structure, 0.35) },
		{ 71, K.melange(teinte, C.solAlt, 0.5) },
		{ 48, K.melange(teinte, C.accent, 0.3) },
		{ 46.5, K.melange(teinte, C.blanc, 0.06) },
		{ 30, K.melange(teinte, C.structureAlt, 0.55) },
	}) do
		K.cylindre(centre + Vector3.new(0, 0.04 * n - 0.05, 0), 0.1, cercle[1], { Color = cercle[2], Material = (n % 2 == 0) and MAT.sol or MAT.solAlt, CanCollide = false, CanTouch = false, CastShadow = false, Name = "Dallage" })
	end
	local y = -6
	for n, part in ipairs({ { 9, 74 }, { 10, 52 }, { 12, 28 }, { 10, 11 } }) do
		K.cylindre(centre + Vector3.new(K.hasard(-1.5, 1.5), y - part[1] / 2, K.hasard(-1.5, 1.5)), part[1], part[2], {
			Color = K.nuance((n % 2 == 1) and C.structure or C.structureAlt, 0.03),
			Material = (n % 2 == 1) and MAT.structure or MAT.structureAlt,
			CanCollide = false,
			CanTouch = false,
			Name = "Roche",
		})
		y -= part[1] * 0.9
	end

	-- Directions des ponts, pour laisser le passage libre.
	local ouvertures = {}
	for _, voisin in ipairs({ i - 1, i + 1 }) do
		if centres[voisin] then
			local d = centres[voisin] - centre
			table.insert(ouvertures, math.atan2(d.Z, d.X))
		end
	end
	local versPonts = table.clone(ouvertures)
	local function libre(angle, marge)
		for _, ouverture in ipairs(ouvertures) do
			local ecart = math.abs((angle - ouverture + math.pi) % (2 * math.pi) - math.pi)
			if ecart < marge then
				return false
			end
		end
		return true
	end

	-- Muret du bord, avec un filet lumineux : on ne tombe pas en ramassant.
	local nbPans = 22
	local corde = 2 * (RAYON - 1) * math.tan(math.pi / nbPans)
	for n = 1, nbPans do
		local angle = n * 2 * math.pi / nbPans
		if libre(angle, math.rad(19)) then
			local cf = CFrame.new(centre) * CFrame.Angles(0, -angle, 0) * CFrame.new(RAYON - 1, 0, 0)
			K.piece({ Size = Vector3.new(1.4, 2.6, corde), CFrame = cf * CFrame.new(0, 1.3, 0), Color = K.nuance(C.structure, 0.03), Material = MAT.structure, Parent = D.Structure, Name = "Muret" })
			K.deco({ Size = Vector3.new(1.7, 0.3, corde), CFrame = cf * CFrame.new(0, 2.75, 0), Color = (n % 2 == 0) and C.accent or C.structureAlt, Material = (n % 2 == 0) and Enum.Material.Neon or MAT.structureAlt, CastShadow = false, Name = "Chaperon" })
		end
	end

	if i == 1 then -- rien non plus derrière le joueur qui arrive
		table.insert(ouvertures, ouvertures[1] + math.pi)
	end
	-- Décor contre le muret, jamais au milieu : la zone de jeu reste lisible.
	local nbDecors = 13
	for n = 1, nbDecors do
		local angle = n * 2 * math.pi / nbDecors + K.hasard(-0.12, 0.12)
		if libre(angle, math.rad(24)) then
			K.decorHasard(centre + Vector3.new(math.cos(angle) * 38.5, 0, math.sin(angle) * 38.5))
		end
	end
	-- Grands cristaux dressés derrière le muret : il y en a plus, et de plus hauts, à chaque île.
	local nbPics = 3 + math.floor(i / 2)
	for n = 1, nbPics do
		local angle = (n + 0.5) * 2 * math.pi / nbPics + i
		if libre(angle, math.rad(26)) then
			K.cristaux(centre + Vector3.new(math.cos(angle) * (RAYON + 1.5), -3, math.sin(angle) * (RAYON + 1.5)), 14 + 1.6 * i + K.hasard(0, 4), (n % 2 == 0) and C.accent or C.accent2)
		end
	end
	-- Allée lumineuse du monument vers chaque pont : on sait toujours où aller.
	for _, ouverture in ipairs(versPonts) do
		local cf = CFrame.new(centre) * CFrame.Angles(0, -ouverture, 0)
		for _, cote in ipairs({ -1, 1 }) do
			K.deco({ Size = Vector3.new(26, 0.12, 0.6), CFrame = cf * CFrame.new(29, 0.16, cote * 4.5), Color = C.accent, Material = Enum.Material.Neon, CastShadow = false, Name = "Allee" })
		end
		K.deco({ Size = Vector3.new(26, 0.1, 8.4), CFrame = cf * CFrame.new(29, 0.16, 0), Color = K.melange(teinte, C.structure, 0.45), Material = MAT.solAlt, CastShadow = false, Name = "Allee" })
	end
	-- Petits îlots au loin, de chaque côté
	for _, cote in ipairs({ -1, 1 }) do
		K.ilot(centre + Vector3.new(cote * K.hasard(78, 112), K.hasard(-16, 18), K.hasard(-34, 34)), K.hasard(7, 13))
	end

	local zone = K.deco({ -- marqueur de zone : centre de l'île, tourné vers la suite
		Size = Vector3.new(1, 1, 1),
		CFrame = repereIle(i),
		Transparency = 1,
		CastShadow = false,
		Parent = D.Etapes,
		Name = "Zone" .. i,
	})
	zone:SetAttribute("Numero", i)
	zone:SetAttribute("Rayon", RAYON)
end

--------------------------------------------------------------------------------
-- Orbes et cristaux
--------------------------------------------------------------------------------

local function orbe(i, position)
	local o = K.boule(position + Vector3.new(0, 2.2, 0), 1.7, {
		Color = (i % 2 == 1) and C.accent or C.accent2, -- pas de mélange : deux teintes vives donnent souvent un gris
		Material = Enum.Material.Neon,
		CanCollide = false,
		CanTouch = false,
		CastShadow = false,
		Parent = D.Collectibles,
		Name = "Orbe",
	})
	o:SetAttribute("Zone", i)
	o:SetAttribute("Valeur", 1)
	return o
end

-- Grosse orbe (×5) : un joyau taillé, posé en hauteur ou gardé par une barre.
local function grosseOrbe(i, position)
	local centre = position + Vector3.new(0, 3, 0)
	local coeur, dossier = K.bijou(centre, Vector3.new(3, 4, 3), { couleur = C.accent2, pitch = 1.5, Name = "GrosseOrbe" })
	coeur:SetAttribute("Zone", i)
	coeur:SetAttribute("Valeur", 5)
	K.joyau(centre, 1.7, C.accent2, dossier)
	K.lumiere(coeur, C.accent2, 12, 1.4)
end

local function cristal(i, position)
	local centre = position + Vector3.new(0, 2.4, 0)
	local coeur, dossier = K.bijou(centre, Vector3.new(2, 3, 2), { couleur = C.piece, pitch = 1.9, Name = "Cristal" })
	coeur:SetAttribute("Zone", i)
	coeur:SetAttribute("Cristal", true)
	K.joyau(centre, 1.1, C.piece, dossier)
end

-- Trois dessins d'orbes, entre le monument (rayon 13) et le décor (rayon 36).
local DESSINS = {
	function(phase) -- deux anneaux
		local points = {}
		for n = 1, 10 do
			table.insert(points, { phase + n * 2 * math.pi / 10, 18 })
		end
		for n = 1, 16 do
			table.insert(points, { phase + n * 2 * math.pi / 16, 29 })
		end
		return points
	end,
	function(phase) -- spirale à deux bras
		local points = {}
		for bras = 0, 1 do
			for n = 0, 12 do
				table.insert(points, { phase + bras * math.pi + n * 0.36, 16 + n * 1.35 })
			end
		end
		return points
	end,
	function(phase) -- étoile à six branches
		local points = {}
		for branche = 1, 6 do
			for n = 0, 3 do
				table.insert(points, { phase + branche * math.pi / 3 + (n % 2) * 0.12, 16 + n * 5.4 })
			end
		end
		table.insert(points, { phase + math.pi / 6, 26 })
		table.insert(points, { phase + math.pi * 7 / 6, 26 })
		return points
	end,
}

--------------------------------------------------------------------------------
-- Monuments (rayon 13 au plus)
--------------------------------------------------------------------------------

local MONUMENTS = {}

-- Pyramide à trois gradins : on saute dessus, une grosse orbe au sommet.
function MONUMENTS.pyramide(i, cf)
	local hauteur = 0
	for n, diametre in ipairs({ 23, 16, 9 }) do
		K.cylindre(cf.Position + Vector3.new(0, hauteur + 1.3, 0), 2.6, diametre, { Color = (n % 2 == 1) and C.structure or C.structureAlt, Material = (n % 2 == 1) and MAT.structure or MAT.structureAlt, Parent = D.Structure, Name = "Gradin" })
		K.cylindre(cf.Position + Vector3.new(0, hauteur + 2.45, 0), 0.25, diametre + 0.4, { Color = C.accent, Material = Enum.Material.Neon, CanCollide = false, CanTouch = false, CastShadow = false, Name = "Filet" })
		hauteur += 2.6
	end
	grosseOrbe(i, cf.Position + Vector3.new(0, hauteur, 0))
	for n = 1, 2 do
		grosseOrbe(i, (cf * CFrame.Angles(0, n * math.pi, 0) * CFrame.new(9.7, 2.6, 0)).Position)
	end
end

-- Cercle de colonnes : une grosse orbe sur trois d'entre elles.
function MONUMENTS.colonnes(i, cf)
	for n = 1, 6 do
		local pied = (cf * CFrame.Angles(0, n * math.pi / 3, 0) * CFrame.new(9, 0, 0)).Position
		local h = (n % 2 == 0) and 4 or 2.4
		K.cylindre(pied + Vector3.new(0, h / 2, 0), h, 5, { Color = K.nuance(C.structure, 0.03), Material = MAT.structure, Parent = D.Structure, Name = "Colonne" })
		K.cylindre(pied + Vector3.new(0, h - 0.2, 0), 0.5, 5.5, { Color = C.structureAlt, Material = MAT.structureAlt, CanCollide = false, CanTouch = false, Name = "Chapiteau" })
		if n % 2 == 0 then
			grosseOrbe(i, pied + Vector3.new(0, h, 0))
		end
	end
	K.special(cf.Position)
end

-- Bassin gardé par une barre tournante : trois grosses orbes à portée de la barre.
function MONUMENTS.bassin(i, cf)
	K.cylindre(cf.Position + Vector3.new(0, 0.2, 0), 0.4, 14, { Color = K.rvb(THEME.vide.couleur), Material = Enum.Material[THEME.vide.materiau], Transparency = THEME.vide.transparence, CanCollide = false, CanTouch = false, CastShadow = false, Name = "Bassin" })
	for n = 1, 9 do
		local a = n * 2 * math.pi / 9
		K.rocher(cf.Position + Vector3.new(math.cos(a) * 7.4, -0.5, math.sin(a) * 7.4), 1.7)
	end
	local mat = K.cylindre(cf.Position + Vector3.new(0, 4, 0), 8, 1.6, { Color = C.structureAlt, Material = Enum.Material.Metal, CanCollide = false, CanTouch = false, Name = "Mat" })
	K.lumiere(mat, C.danger, 20, 1.4)
	K.cristaux(cf.Position + Vector3.new(0, 8, 0), 5, C.accent)
	local barre = K.piece({
		Size = Vector3.new(26, 0.9, 0.9),
		CFrame = cf * CFrame.new(0, 1.2, 0),
		Color = C.danger,
		Material = Enum.Material.Neon,
		CanCollide = false,
		CastShadow = false,
		Parent = D.Dangers,
		Name = "Barre",
	})
	barre:SetAttribute("VitesseRotation", 1.1)
	for n = 1, 3 do
		grosseOrbe(i, (cf * CFrame.Angles(0, n * 2 * math.pi / 3, 0) * CFrame.new(11, 0, 0)).Position)
	end
end

-- Dernière île : le trophée, sur un grand socle visible de loin.
function MONUMENTS.trophee(i, cf)
	for n, disque in ipairs({ { 1.4, 24 }, { 1.4, 18 }, { 1.4, 12 } }) do
		K.cylindre(cf.Position + Vector3.new(0, (n - 1) * 1.4 + 0.7, 0), disque[1], disque[2], { Color = (n == 2) and C.structureAlt or C.structure, Material = (n == 2) and MAT.structureAlt or MAT.structure, Parent = D.Structure, Name = "Marche" })
	end
	local haut = cf.Position + Vector3.new(0, 4.2, 0)
	K.cylindre(haut + Vector3.new(0, 1.6, 0), 3.2, 4, { Color = C.structureAlt, Material = MAT.structureAlt, Parent = D.Structure, Name = "Socle" })
	K.coupe(haut + Vector3.new(0, 5.4, 0), C.piece, D.Decor)
	for n = 1, 6 do
		local pied = (cf * CFrame.Angles(0, n * math.pi / 3, 0) * CFrame.new(10.4, 1.4, 0)).Position
		K.cristaux(pied, 7 + (n % 2) * 4, (n % 2 == 0) and C.accent or C.accent2)
	end
	local zone = K.deco({ Size = Vector3.new(20, 14, 20), Position = haut + Vector3.new(0, 4, 0), Transparency = 1, CastShadow = false, Parent = map, Name = "Arrivee" })
	K.etiquette(zone, "🏆 " .. R.abreger(R.coutPassage(i)) .. " ⚡", 9, C.accent2)
	K.emetteur(zone, {
		Color = ColorSequence.new(C.accent, C.accent2),
		Size = NumberSequence.new(1, 0.2),
		Lifetime = NumberRange.new(1, 2),
		Rate = 0,
		Speed = NumberRange.new(10, 18),
		SpreadAngle = Vector2.new(180, 180),
		LightEmission = 1,
		Enabled = false,
	})
end

--------------------------------------------------------------------------------
-- Pont et portail entre deux îles
--------------------------------------------------------------------------------

local function pont(i)
	local vers = centres[i + 1] - centres[i]
	local milieu = K.repere((centres[i] + centres[i + 1]) / 2, vers.Unit)
	local longueur = vers.Magnitude - 2 * RAYON + 6
	K.piece({ Size = Vector3.new(LARGEUR_PONT, 1.2, longueur), CFrame = milieu * CFrame.new(0, -0.62, 0), Color = C.solAlt, Material = MAT.solAlt, Parent = D.Structure, Name = "Pont" })
	for _, cote in ipairs({ -1, 1 }) do
		K.piece({ Size = Vector3.new(0.9, 3, longueur - 3), CFrame = milieu * CFrame.new(cote * (LARGEUR_PONT / 2 - 0.4), 1.4, 0), Color = C.structureAlt, Material = MAT.structureAlt, Parent = D.Structure, Name = "Parapet" })
		-- Pilier du portail, assez haut pour les plus grandes formes
		K.deco({ Size = Vector3.new(3, 22, 3), CFrame = milieu * CFrame.new(cote * (LARGEUR_PONT / 2 + 0.8), 9, 0), Color = C.structure, Material = MAT.structure, Name = "Pilier" })
		K.deco({ Size = Vector3.new(3.8, 1.2, 3.8), CFrame = milieu * CFrame.new(cote * (LARGEUR_PONT / 2 + 0.8), 20.4, 0), Color = C.structureAlt, Material = MAT.structureAlt, Name = "Chapeau" })
		K.deco({ Size = Vector3.new(0.4, 16, 0.5), CFrame = milieu * CFrame.new(cote * (LARGEUR_PONT / 2 - 0.8), 10, 1.2), Color = C.accent, Material = Enum.Material.Neon, CastShadow = false, Name = "Filet" })
		K.cristaux((milieu * CFrame.new(cote * (LARGEUR_PONT / 2 + 0.8), 21, 0)).Position, 5, C.accent2)
	end
	local linteau = K.deco({ Size = Vector3.new(LARGEUR_PONT + 6, 4, 2.2), CFrame = milieu * CFrame.new(0, 18, 0), Color = C.structureAlt, Material = MAT.structureAlt, Name = "Linteau" })
	-- On arrive par l'arrière du repère (+Z local) : c'est la face Back que l'on voit.
	K.texte(linteau, Enum.NormalId.Back, R.abreger(R.coutPassage(i)) .. " ⚡", C.accent2)
	K.texte(linteau, Enum.NormalId.Front, "◀ " .. i, C.blanc)

	local rideau = K.deco({
		Size = Vector3.new(LARGEUR_PONT - 1.6, 16, 0.4),
		CFrame = milieu * CFrame.new(0, 8, 0),
		Color = C.accent,
		Material = Enum.Material.Neon,
		Transparency = 0.55,
		CastShadow = false,
		Parent = D_BARRIERES,
		Name = "Rideau" .. i,
	})
	rideau:SetAttribute("Numero", i)
	local marqueur = K.deco({ Size = Vector3.new(1, 1, 1), CFrame = milieu, Transparency = 1, CastShadow = false, Parent = D_PORTAILS, Name = "Portail" .. i })
	marqueur:SetAttribute("Numero", i)
end

--------------------------------------------------------------------------------
-- Construction
--------------------------------------------------------------------------------

K.ambiance()
local ORDRE_MONUMENTS = { "pyramide", "colonnes", "bassin" }
for i = 1, NB do
	ile(i)
	local cf = repereIle(i)
	local genre = (i == NB) and "trophee" or ORDRE_MONUMENTS[(i - 1) % #ORDRE_MONUMENTS + 1]
	MONUMENTS[genre](i, cf)
	local phase = K.hasard(0, 6.28)
	for _, point in ipairs(DESSINS[(i + FABRIQUE.graine) % #DESSINS + 1](phase)) do
		orbe(i, centres[i] + Vector3.new(math.cos(point[1]) * point[2], 0, math.sin(point[1]) * point[2]))
	end
	for n = 1, 3 do
		local angle = phase + 0.5 + n * 2 * math.pi / 3
		cristal(i, centres[i] + Vector3.new(math.cos(angle) * 34.5, 0, math.sin(angle) * 34.5))
	end
	if i < NB then
		pont(i)
	end
end

-- Départ : au bord de la première île, face à la suite ; enseigne du jeu derrière.
local depart = repereIle(1) * CFrame.new(0, 0, 33)
K.spawn(depart)
local enseigne = K.deco({ Size = Vector3.new(24, 5, 0.8), CFrame = depart * CFrame.new(0, 13, 8.6), Color = C.structureAlt, Material = MAT.structureAlt, Name = "Enseigne" })
K.texte(enseigne, Enum.NormalId.Front, FABRIQUE.titre, C.accent2)
for _, cote in ipairs({ -10, 10 }) do
	K.deco({ Size = Vector3.new(1, 13, 1), CFrame = depart * CFrame.new(cote, 6, 8.6), Color = C.bois, Material = MAT.bois, Name = "Poteau" })
end

local longueurMap = (NB - 1) * ECART
K.vide(Vector3.new(0, Y_SOL - 60, longueurMap / 2), Vector3.new(1400, 2, longueurMap + 1000))
for i = 1, NB, 2 do
	K.brume(Vector3.new(60, Y_SOL - 57, centres[i].Z), K.rvb(THEME.vide.couleur))
end

map:SetAttribute("NombreEtapes", NB)
map:SetAttribute("CouleurAura", C.accent)
map:SetAttribute("CouleurAura2", C.accent2)
map.Parent = workspace

local function installer(classe, nom, source, parent)
	local s = Instance.new(classe)
	s.Name = nom
	s.Source = source
	s.Parent = parent
end
installer("ModuleScript", "Parcours_Regles", SOURCE_REGLES, game:GetService("ReplicatedStorage"))
installer("Script", "Parcours_Jeu", SOURCE_JEU, ServerScriptService)
do
	local starter = game:GetService("StarterPlayer")
	local scripts = starter:FindFirstChildOfClass("StarterPlayerScripts")
	if not scripts then -- toujours présent dans Studio ; à créer hors de Roblox
		scripts = Instance.new("StarterPlayerScripts")
		scripts.Parent = starter
	end
	installer("LocalScript", "Parcours_Interface", SOURCE_INTERFACE, scripts)
end

local nbPieces = 0
for _, objet in ipairs(map:GetDescendants()) do
	if objet:IsA("BasePart") then
		nbPieces += 1
	end
end
print("=====================================================")
print("✦ " .. FABRIQUE.titre .. " — construit par la Fabrique ✦")
print("• Format : " .. FABRIQUE.format .. " · thème : " .. THEME.nom .. " · graine : " .. FABRIQUE.graine)
print("• Zones : " .. NB .. " · pièces : " .. nbPieces .. " · orbes et cristaux : " .. #D.Collectibles:GetChildren())
print("• Scripts installés : Parcours_Jeu (serveur), Parcours_Interface (joueur), Parcours_Regles")
print("=====================================================")
