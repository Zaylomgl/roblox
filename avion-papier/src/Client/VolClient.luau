--[[
	Le lancer et le vol, côté client : bouton THROW sur le pas de tir, jauge de
	précision, pilotage de l'avion le long d'une trajectoire en cloche, anneaux
	qui allongent le vol, caméra de poursuite, puis éclosion.

	Le serveur fixe la distance de base et calcule le résultat ; ici on ne fait
	que montrer et déplacer l'avion dont ce client est le propriétaire réseau.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Ambiances = require(Partage.Ambiances)
local Catalogue = require(Partage.Catalogue)
local Decollage = require(Partage.Decollage)
local Formules = require(Partage.Formules)
local Menage = require(Partage.Menage)
local Textes = require(Partage.Textes)
local Eclosion = require(script.Parent.Eclosion)
local Effets = require(script.Parent.Effets)
local Essais = require(script.Parent.Essais)
local Etat = require(script.Parent.Etat)
local Sons = require(script.Parent.Sons)
local UI = require(script.Parent.UI)

-- Seuil du lancer parfait : strictement plus de 0,95, comme les règles du serveur
-- (Regles.atterrir). Avant, l'écran félicitait à 0,95 pile alors que le serveur non.
local PARFAIT = 0.95

local VolClient = {}

local joueur = Players.LocalPlayer
local M = Ambiances.MONDE
local RAYON_ANNEAU = 8
local LATERAL_MAX = 42
local VITESSE_LATERALE = 46

VolClient.phase = "repos" -- repos | jauge | envoi | vol | eclosion
VolClient.surPasDeTir = false

local boutonLancer: TextButton
local cadreJauge: Frame
local marqueur: Frame
local cadreVol: Frame
local texteDistance: TextLabel
local texteZone: TextLabel
local texteAnneaux: TextLabel
local flecheG: TextButton
local flecheD: TextButton
local toucheG, toucheD = false, false
local debutJauge = 0

-- Ce que le vol en cours a créé dans le monde (le dossier des anneaux) : rendu par
-- restaurer() quelle que soit la sortie du vol (relecture indépendante du 28/12/2026).
local menageVol = Menage.nouveau()
-- Numéro du tour en cours : il change chaque fois que la main est rendue au joueur. Une réponse
-- du serveur demandée pendant un tour et arrivée pendant un autre n'est plus la sienne.
-- (Relecture indépendante du 28/12/2026 : après une réapparition suivie d'un nouveau lancer, la
-- réponse tardive de l'ancien vol finissait ou démarrait le vol du moment.)
local tour = 0
-- Numéro (donné par le serveur) du vol que ce client est en train de jouer, ou nil.
local volEnCours: number? = nil

local function indiceTerrain(): number?
	local terrains = workspace:FindFirstChild("Terrains")
	if not terrains then
		return nil
	end
	for _, terrain in terrains:GetChildren() do
		if terrain:GetAttribute("Proprietaire") == joueur.UserId then
			return terrain:GetAttribute("Indice")
		end
	end
	return nil
end

local function commandes(actives: boolean)
	local scripts = joueur:FindFirstChild("PlayerScripts")
	local module = scripts and scripts:FindFirstChild("PlayerModule")
	if module then
		local ok, controles = pcall(function()
			return (require(module) :: any):GetControls()
		end)
		if ok and controles then
			if actives then
				controles:Enable()
			else
				controles:Disable()
			end
		end
	end
end

local function positionJauge(): number
	-- va-et-vient doux entre 0 et 1, un aller-retour en 1,7 seconde
	return 0.5 + 0.5 * math.sin((os.clock() - debutJauge) * 3.7 - math.pi / 2)
end

local function distancePrevue(base: number, qualite: number, anneaux: number): number
	local p = Etat.profil
	local ok, d =
		pcall(Formules.distance, p.puissance, p.avion, p.renaissances, qualite, anneaux, Etat.session.evenement)
	if ok and type(d) == "number" and d == d then
		return d
	end
	return base * (0.6 + 0.4 * qualite) * (1 + 0.025 * anneaux)
end

local function creerAnneau(parent: Instance): Model
	local modele = Instance.new("Model")
	local centre = Instance.new("Part")
	centre.Size = Vector3.one
	centre.Transparency = 1
	centre.Anchored = true
	centre.CanCollide = false
	centre.CanQuery = false
	centre.CanTouch = false
	centre.Parent = modele
	modele.PrimaryPart = centre
	for i = 1, 14 do
		local angle = i / 14 * math.pi * 2
		local segment = Instance.new("Part")
		segment.Size = Vector3.new(3.8, 1.1, 1.1)
		segment.Material = Enum.Material.Neon
		segment.Color = Color3.fromRGB(255, 214, 80)
		segment.Anchored = true
		segment.CanCollide = false
		segment.CanQuery = false
		segment.CanTouch = false
		segment.CastShadow = false
		segment.CFrame = CFrame.new(math.cos(angle) * RAYON_ANNEAU, math.sin(angle) * RAYON_ANNEAU, 0)
			* CFrame.Angles(0, 0, angle + math.pi / 2)
		segment.Parent = modele
	end
	modele.Parent = parent
	return modele
end

local function avancement(tau: number): number
	return 1 - (1 - tau) ^ 1.45
end

-- Pose du pilote pendant le vol : allongé (le siège basculé s'en charge côté serveur),
-- jambes tendues (on arrête l'animation « assis ») et bras vers l'avant. Purement visuel :
-- tout est protégé, une erreur ici ne gêne pas le vol. Non vérifié dans le moteur.
local EPAULES = { "RightShoulder", "LeftShoulder" }
local epaulesDuVol: { Motor6D } = {}
local poseActive = false

local function poserPilote(actif: boolean)
	pcall(function()
		if actif and not poseActive then
			-- une seule recherche par vol : animations arrêtées, épaules retenues
			poseActive = true
			table.clear(epaulesDuVol)
			local personnage = joueur.Character
			local humanoide = personnage and personnage:FindFirstChildOfClass("Humanoid")
			local animateur = humanoide and humanoide:FindFirstChildOfClass("Animator")
			if personnage and animateur then
				for _, piste in animateur:GetPlayingAnimationTracks() do
					piste:Stop(0.1)
				end
				for _, nom in EPAULES do
					local joint = personnage:FindFirstChild(nom, true)
					if joint and joint:IsA("Motor6D") then
						table.insert(epaulesDuVol, joint)
					end
				end
			end
		elseif not actif then
			poseActive = false
		end
		for _, joint in epaulesDuVol do
			if joint.Parent then
				joint.Transform = if actif then CFrame.Angles(math.rad(170), 0, 0) else CFrame.identity
			end
		end
		if not actif then
			table.clear(epaulesDuVol)
		end
	end)
end

-- Sortie unique du vol côté joueur : rend le monde, l'affichage, la caméra et les commandes,
-- quoi qu'il se soit passé avant (fin normale, erreur en vol ou pendant l'éclosion,
-- réapparition). Peut être appelée plusieurs fois. Chaque étape est protégée : une étape qui
-- échoue n'empêche pas les suivantes, et l'état « au repos » est toujours rétabli.
-- (Relecture D86, important 1 ; relecture indépendante du 28/12/2026 : les anneaux du vol,
-- les traits de vitesse et les boutons tactiles restaient en l'état après une erreur.)
local function etapeSure(nom: string, etape: () -> ())
	local reussi, erreur = pcall(etape)
	if not reussi then
		warn("[avion-papier] restauration, étape « " .. nom .. " » : " .. tostring(erreur))
	end
end

local function restaurer()
	etapeSure("anneaux du vol", function()
		menageVol:nettoyer()
	end)
	-- un doigt encore posé quand les flèches disparaissent ne doit pas piloter le vol suivant
	toucheG, toucheD = false, false
	etapeSure("traits de vitesse", function()
		Effets.vitesse(0)
	end)
	etapeSure("pose du pilote", function()
		poserPilote(false)
	end)
	etapeSure("affichage du vol", function()
		cadreVol.Visible = false
		flecheG.Visible = false
		flecheD.Visible = false
	end)
	etapeSure("caméra", function()
		local camera = workspace.CurrentCamera
		if camera then
			camera.CameraType = Enum.CameraType.Custom
			camera.FieldOfView = 70
			local humanoide = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
			if humanoide then
				camera.CameraSubject = humanoide
			end
		end
	end)
	etapeSure("commandes", function()
		commandes(true)
	end)
	Etat.enVol = false
	VolClient.phase = "repos"
	volEnCours = nil
	tour += 1
end

local function finirVol(resultat, position: Vector3)
	poserPilote(false)
	cadreVol.Visible = false
	flecheG.Visible = false
	flecheD.Visible = false
	VolClient.phase = "eclosion"
	if resultat then
		-- Une erreur dans l'éclosion ne doit pas laisser le joueur sans caméra ni commandes.
		local reussi, erreur = pcall(Eclosion.jouer, resultat, position)
		if not reussi then
			warn("[avion-papier] éclosion interrompue : " .. tostring(erreur))
			Eclosion.nettoyer()
		end
	end
	restaurer()
end

local function voler(info, qualite: number)
	-- Ce vol appartient au tour en cours. Si la main est rendue pendant qu'il attend une image
	-- (réapparition), cette coroutine s'arrête sans rien nettoyer : restaurer() l'a déjà fait,
	-- et ce qui existe ensuite appartient au tour suivant.
	local monTour = tour
	volEnCours = info.numero
	local profil = Etat.profil
	local avion = info.avion
	if typeof(avion) ~= "Instance" or not avion.Parent then
		avion = workspace:WaitForChild("Avion_" .. joueur.UserId, 3)
	end
	-- Pendant la réplication, le personnage a pu réapparaître ou le serveur poser l'avion.
	if tour ~= monTour or VolClient.phase ~= "vol" then
		return
	end
	local racine = avion and (avion :: Model).PrimaryPart
	local camera = workspace.CurrentCamera
	local indice = indiceTerrain() or 1
	local cx = Ambiances.xTerrain(indice)
	local depart: Vector3 = if typeof(info.depart) == "Vector3"
		then info.depart
		else Vector3.new(cx, 7, M.zPasDeTir + 5)

	-- distanceBase est le lancer parfait sans anneau ; la jauge décide de la distance réelle.
	local base = info.distanceBase
	local nombreAnneaux = math.clamp(info.anneauxMax or 0, 0, 20)
	-- Distances et durée annoncées par le serveur (une distance par nombre d'anneaux) ;
	-- l'ancien calcul local ne sert plus que de secours.
	local cibles: { number }? = if type(info.cibles) == "table" then info.cibles else nil
	local function cibleAvec(anneaux: number): number
		local annoncee = cibles and cibles[anneaux + 1]
		return if type(annoncee) == "number" then annoncee else distancePrevue(base, qualite, anneaux)
	end
	local cible = cibleAvec(0)
	local affichee = cible
	local duree = if type(info.duree) == "number" and info.duree > 0 then info.duree else Ambiances.dureeVol(cible)
	menageVol:nettoyer() -- par prudence : rien ne doit rester d'un vol précédent
	local scene = menageVol:suivre(Instance.new("Folder"))
	scene.Name = "AnneauxLocaux"
	scene.Parent = workspace

	-- Anneaux : position le long du vol et décalage latéral
	local hasard = Random.new()
	local premiersVols = (profil.lancers or 0) < 3
	local anneaux = {}
	local decalage = 0
	for i = 1, nombreAnneaux do
		decalage = if premiersVols then 0 else math.clamp(decalage + hasard:NextNumber(-22, 22), -34, 34)
		anneaux[i] = {
			tau = 0.14 + (i - 0.5) / nombreAnneaux * 0.66,
			decalage = decalage,
			modele = creerAnneau(scene),
			etat = "attente",
		}
	end
	local pris = 0

	commandes(false)
	camera.CameraType = Enum.CameraType.Scriptable
	cadreVol.Visible = true
	local tactile = UserInputService.TouchEnabled
	flecheG.Visible = tactile
	flecheD.Visible = tactile
	texteAnneaux.Text = if nombreAnneaux > 0 then "0/" .. nombreAnneaux else ""

	local lateral, vitesseLaterale = 0, 0
	local zoneSurvolee: string? = nil
	local tau, precedent = 0, 0
	local debut = os.clock()
	local position = depart
	local cameraCF = camera.CFrame

	local function point(t: number, d: number, cote: number): Vector3
		local f = avancement(t)
		local hauteur = math.clamp(16 + d * 0.05, 22, 230)
		local y = depart.Y * (1 - f) + 1.6 * f + hauteur * math.sin(math.pi * f ^ 0.8)
		local z = depart.Z + (d - depart.Z) * f
		local x = math.clamp(cx + cote, -M.demiLargeur + 14, M.demiLargeur - 14)
		return Vector3.new(x, y, z)
	end

	-- Décollage (demande de Théo du 27/12/2026 : « une animation lors du lancement ») :
	-- l'avion recule sur le pas de tir, se cabre et tremble, puis repart d'un coup et rejoint
	-- le début de sa trajectoire. Les courbes viennent de Partage/Decollage ; ici on les
	-- traduit en position, en angle, en cadrage et en effets. La trajectoire et son
	-- chronomètre ne commencent qu'ensuite. Non vérifié dans le moteur.
	local force = Decollage.force(qualite)
	local elan = point(0.01, cible, 0) - depart -- première direction de la trajectoire
	if elan.Magnitude < 0.01 then
		elan = Vector3.new(0, 0.2, 1)
	end
	local aPlat = Vector3.new(elan.X, 0, elan.Z)
	aPlat = if aPlat.Magnitude > 0.01 then aPlat.Unit else Vector3.new(0, 0, 1)
	local cabreDuVol = math.asin(math.clamp(elan.Unit.Y, -1, 1))
	local champDuVol = math.clamp(((cible / duree) * 1.45) / 14, 0, 22)
	local solDepart = Vector3.new(depart.X, 0, depart.Z)
	local debutDecollage = os.clock()
	local detendu = false
	Effets.onde(solDepart, Color3.fromRGB(255, 214, 80), 7, Decollage.ARMEMENT)
	Effets.secouer(0.35 * force, Decollage.ARMEMENT)
	while racine and racine.Parent do
		-- on attend d'abord : après une réapparition, restaurer() a déjà tout rendu et rien
		-- ne doit plus toucher à la caméra ni aux effets
		local dtDecollage = RunService.Heartbeat:Wait()
		if VolClient.phase ~= "vol" or tour ~= monTour then
			break
		end
		local ecoule = os.clock() - debutDecollage
		local pose = Decollage.pose(ecoule)
		if pose.finie then
			break
		end
		if pose.detente > 0 and not detendu then
			-- l'instant où l'avion part : son, éclat, onde au sol, poussière, coup de zoom
			detendu = true
			Sons.jouer("lancer")
			if qualite > PARFAIT then
				Sons.jouer("parfait")
			end
			Effets.eclat(depart, Color3.new(1, 1, 1), 22, 34)
			Effets.onde(solDepart, Color3.new(1, 1, 1), 16 * force, 0.45)
			Effets.poussiere(solDepart, Color3.new(1, 1, 1))
			Effets.secouer(1.1 * force, 0.3)
			Effets.coupDeZoom(12, 0.5)
		end
		local tremble = pose.tremblement * 0.18 * force
		local cabre = Decollage.CABRE * force * pose.cabre + cabreDuVol * pose.detente
		local nez = aPlat * math.cos(cabre) + Vector3.new(0, math.sin(cabre), 0)
		local ici = depart
			- aPlat * (Decollage.RECUL * force * pose.recul)
			+ Vector3.new(0, math.sin(ecoule * 70) * tremble, 0)
		racine.CFrame = CFrame.lookAt(ici, ici + nez) * CFrame.Angles(0, 0, math.sin(ecoule * 61) * tremble * 0.25)
		racine.AssemblyLinearVelocity = Vector3.zero
		racine.AssemblyAngularVelocity = Vector3.zero
		poserPilote(true)
		-- la caméra se resserre derrière l'avion pendant l'armement, puis s'ouvre à la détente
		local voulue = CFrame.lookAt(
			ici - aPlat * (24 - 7 * pose.serrage) + Vector3.new(0, 8 - 2.5 * pose.serrage, 0),
			ici + aPlat * 16 + Vector3.new(0, 2, 0)
		)
		cameraCF = cameraCF:Lerp(voulue, math.clamp(dtDecollage * 10, 0, 1))
		local secousse, zoom = Effets.camera()
		camera.CFrame = cameraCF * secousse
		camera.FieldOfView = 70 - 9 * force * pose.serrage + champDuVol * pose.detente + zoom
		Effets.vitesse(pose.detente)
	end
	if not detendu and VolClient.phase == "vol" and tour == monTour then
		-- décollage écourté (avion introuvable) : le son du lancer part quand même
		Sons.jouer("lancer")
	end
	debut = os.clock() -- le chronomètre de la trajectoire démarre après le décollage

	while tau < 1 do
		local dt = RunService.Heartbeat:Wait()
		if VolClient.phase ~= "vol" or tour ~= monTour then
			break -- atterrissage forcé par le serveur, ou main rendue entre-temps
		end
		if not racine or not racine.Parent then
			break
		end
		precedent = tau
		tau = math.min(1, (os.clock() - debut) / duree)
		if tau >= 0.3 then
			Essais.panne("vol") -- Studio uniquement, voir Essais.luau
		end
		poserPilote(true)
		affichee += (cible - affichee) * math.clamp(dt * 5, 0, 1)

		-- Pilotage : clavier, manette, boutons tactiles
		local sens = 0
		if
			UserInputService:IsKeyDown(Enum.KeyCode.A)
			or UserInputService:IsKeyDown(Enum.KeyCode.Q)
			or UserInputService:IsKeyDown(Enum.KeyCode.Left)
			or toucheG
		then
			sens += 1
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) or toucheD then
			sens -= 1
		end
		for _, etat in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
			if etat.KeyCode == Enum.KeyCode.Thumbstick1 and math.abs(etat.Position.X) > 0.2 then
				sens = -etat.Position.X
			end
		end
		vitesseLaterale += (sens * VITESSE_LATERALE - vitesseLaterale) * math.clamp(dt * 7, 0, 1)
		lateral = math.clamp(lateral + vitesseLaterale * dt, -LATERAL_MAX, LATERAL_MAX)

		-- Anneaux
		for _, anneau in anneaux do
			if anneau.etat == "attente" then
				local centre = point(anneau.tau, affichee, anneau.decalage)
				anneau.modele:PivotTo(CFrame.new(centre) * CFrame.Angles(0, 0, os.clock() * 0.8))
				if precedent < anneau.tau and tau >= anneau.tau then
					if math.abs(lateral - anneau.decalage) <= RAYON_ANNEAU + 1.5 then
						anneau.etat = "pris"
						pris += 1
						cible = cibleAvec(pris)
						texteAnneaux.Text = pris .. "/" .. nombreAnneaux
						Sons.jouer("anneau", 1 + pris * 0.06)
						Effets.eclat(centre, Color3.fromRGB(255, 214, 80), 18, 30)
						Effets.texte(
							Textes.t("anneau", math.floor(pris * 2.5 + 0.5)),
							UI.C.jaune,
							Vector2.new(0.5, 0.3),
							40,
							0.8
						)
						Effets.coupDeZoom(7, 0.25)
						Effets.secouer(0.5, 0.2)
						Effets.rebond(texteAnneaux)
						for _, segment in anneau.modele:GetChildren() do
							if segment:IsA("BasePart") and segment ~= anneau.modele.PrimaryPart then
								segment.Color = Color3.fromRGB(120, 255, 150)
								TweenService
									:Create(
										segment,
										TweenInfo.new(0.35),
										{ Transparency = 1, Size = segment.Size * 2.2 }
									)
									:Play()
							end
						end
					else
						anneau.etat = "rate"
						for _, segment in anneau.modele:GetChildren() do
							if segment:IsA("BasePart") then
								segment.Transparency = math.max(segment.Transparency, 0.8)
							end
						end
					end
				end
			end
		end

		-- Avion
		local suivant = point(math.min(1, tau + 0.01), affichee, lateral + vitesseLaterale * 0.05)
		position = point(tau, affichee, lateral)
		local direction = suivant - position
		if direction.Magnitude < 0.01 then
			direction = Vector3.new(0, -0.2, 1)
		end
		local cf = CFrame.lookAt(position, position + direction)
			* CFrame.Angles(0, 0, math.rad(-vitesseLaterale / VITESSE_LATERALE * 28))
		racine.CFrame = cf
		racine.AssemblyLinearVelocity = direction.Unit * (direction.Magnitude / math.max(0.01 * duree, 1e-3))
		racine.AssemblyAngularVelocity = Vector3.zero

		-- Caméra de poursuite
		local vitesse = (affichee / duree) * 1.45 * (1 - tau) ^ 0.45
		local voulue =
			CFrame.lookAt(position - direction.Unit * 26 + Vector3.new(0, 9, 0), position + direction.Unit * 18)
		cameraCF = cameraCF:Lerp(voulue, math.clamp(dt * 9, 0, 1))
		local secousse, zoom = Effets.camera()
		camera.CFrame = cameraCF * secousse
		camera.FieldOfView = 70 + math.clamp(vitesse / 14, 0, 22) + zoom
		Effets.vitesse(math.clamp((vitesse - 40) / 260, 0, 1))

		-- Compteur
		local z = math.max(0, position.Z)
		texteDistance.Text = Textes.t("distance", tostring(math.floor(z)))
		local zone = Catalogue.zoneDe(z)
		if zone then
			texteZone.Text = zone.nom
			texteZone.TextColor3 = Ambiances.de(zone.id).accent
			if zoneSurvolee and zoneSurvolee ~= zone.id then
				-- entrée dans une nouvelle zone : son nom claque et l'écran prend sa couleur
				Effets.texte(zone.nom, Ambiances.de(zone.id).accent, Vector2.new(0.5, 0.24), 48, 1.3)
				Effets.eclair(Ambiances.de(zone.id).accent, 0.2, 0.45)
				-- un seul son, à la transition seulement (il partait à chaque image : D86)
				Sons.jouer("zone")
			end
			zoneSurvolee = zone.id
		end
	end
	if tour ~= monTour then
		return -- ancien tour : rien ici ne lui appartient plus
	end
	Effets.vitesse(0)
	menageVol:nettoyer() -- détruit les anneaux du vol
	if VolClient.phase ~= "vol" then
		return -- le serveur a déjà posé l'avion ; l'annonce se charge de la suite
	end
	VolClient.phase = "envoi"
	local zoneArrivee = Catalogue.zoneDe(math.max(0, position.Z))
	Effets.poussiere(
		Vector3.new(position.X, 0, position.Z),
		if zoneArrivee then Ambiances.de(zoneArrivee.id).sol else Color3.new(1, 1, 1)
	)
	Effets.onde(Vector3.new(position.X, 0, position.Z), Color3.new(1, 1, 1), 14, 0.5)
	Effets.secouer(1.4, 0.4)
	local ok, resultat = Etat.action("atterrir", pris, info.numero)
	if tour ~= monTour and VolClient.phase ~= "repos" then
		-- La main a été rendue pendant l'attente (réapparition) et le joueur a déjà recommencé :
		-- cette réponse ne doit ni finir ni animer ce qu'il fait maintenant. Le serveur a compté
		-- le vol ; la créature arrive avec l'état. Au repos, l'éclosion se joue quand même.
		return
	end
	if ok and type(resultat) == "table" then
		local z = if type(resultat.distance) == "number" then resultat.distance else position.Z
		finirVol(resultat, Vector3.new(position.X, 0, z))
	else
		finirVol(nil, position)
	end
end

local function lancer()
	if VolClient.phase == "repos" then
		if not VolClient.surPasDeTir or UI.panneauOuvert() or not Etat.pret then
			return
		end
		VolClient.phase = "jauge"
		debutJauge = os.clock()
		cadreJauge.Visible = true
		boutonLancer.Text = Textes.t("lancer")
		Sons.jouer("clic")
	elseif VolClient.phase == "jauge" then
		local qualite = math.clamp(1 - math.abs(positionJauge() - 0.5) * 2, 0, 1)
		VolClient.phase = "envoi"
		cadreJauge.Visible = false
		boutonLancer.Visible = false
		local verdict = if qualite > PARFAIT
			then "parfait"
			elseif qualite >= 0.8 then "super"
			elseif qualite >= 0.5 then "bien"
			else "rate"
		Effets.texte(
			Textes.t(verdict),
			if qualite >= 0.8 then UI.C.vert elseif qualite >= 0.5 then UI.C.jaune else UI.C.rouge,
			Vector2.new(0.5, 0.4),
			if qualite > PARFAIT then 86 else 60,
			1.1
		)
		if qualite > PARFAIT then
			Effets.eclair(UI.C.jaune, 0.35, 0.5)
			Effets.secouer(1.2, 0.35)
		end
		local monTour = tour
		local ok, info = Etat.action("lancer", qualite)
		if tour ~= monTour then
			-- La main a été rendue pendant l'attente (réapparition) : cette réponse n'est plus
			-- celle du tour en cours. Si le serveur a quand même ouvert un vol, il le pose seul
			-- au bout de son délai et le compte.
			return
		end
		if ok and type(info) == "table" then
			Etat.enVol = true
			VolClient.phase = "vol"
			-- Une erreur pendant le vol rend quand même la main au joueur ; le serveur pose
			-- l'avion tout seul au bout de son délai et crédite le vol.
			local reussi, erreur = pcall(voler, info, qualite)
			if not reussi then
				warn("[avion-papier] vol interrompu : " .. tostring(erreur))
				if tour == monTour then
					restaurer()
				end
			end
		else
			VolClient.phase = "repos"
			UI.message(Textes.t("erreur_generique"), UI.C.rouge)
		end
	end
end

function VolClient.demarrer()
	local racine = UI.racine()
	boutonLancer = UI.bouton({
		Name = "Lancer",
		Text = Textes.t("lancer"),
		BackgroundColor3 = UI.C.jaune,
		TextColor3 = UI.C.blanc,
		TextSize = 44,
		Size = UDim2.fromOffset(300, 104),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -34),
		Visible = false,
		ZIndex = 10,
		Parent = racine,
		Action = lancer,
	})

	cadreJauge = UI.cadre({
		Name = "Jauge",
		BackgroundColor3 = UI.C.sombre,
		Size = UDim2.fromOffset(460, 54),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -160),
		Visible = false,
		ZIndex = 10,
		Parent = racine,
	})
	local barre = UI.creer("Frame", {
		BackgroundColor3 = UI.C.rouge,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.new(1, -12, 1, -12),
		ZIndex = 11,
		Parent = cadreJauge,
	})
	UI.coin(barre, 8)
	UI.creer("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, UI.C.rouge),
			ColorSequenceKeypoint.new(0.25, UI.C.jaune),
			ColorSequenceKeypoint.new(0.4, UI.C.vert),
			ColorSequenceKeypoint.new(0.6, UI.C.vert),
			ColorSequenceKeypoint.new(0.75, UI.C.jaune),
			ColorSequenceKeypoint.new(1, UI.C.rouge),
		}),
		Parent = barre,
	})
	UI.creer("Frame", {
		BackgroundColor3 = UI.C.blanc,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(0.05, 0, 1, 0),
		ZIndex = 12,
		Parent = barre,
	})
	marqueur = UI.creer("Frame", {
		BackgroundColor3 = UI.C.blanc,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(0, 10, 1, 22),
		ZIndex = 13,
		Parent = barre,
	})
	UI.coin(marqueur, 5)
	UI.trait(marqueur, 3)
	UI.texte({
		Text = Textes.t("lancer_aide"),
		TextSize = 24,
		Size = UDim2.new(1, 0, 0, 30),
		Position = UDim2.fromOffset(0, -40),
		ZIndex = 11,
		Parent = cadreJauge,
	})

	cadreVol = UI.creer("Frame", {
		Name = "Vol",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 64),
		Size = UDim2.fromOffset(520, 150),
		Visible = false,
		ZIndex = 10,
		Parent = racine,
	})
	UI.ancrerHaut(cadreVol, -2)
	texteDistance =
		UI.texte({ Text = "0", TextSize = 60, Size = UDim2.new(1, 0, 0, 66), ZIndex = 11, Parent = cadreVol })
	texteZone = UI.texte({
		Text = "",
		TextSize = 30,
		Size = UDim2.new(1, 0, 0, 36),
		Position = UDim2.fromOffset(0, 66),
		ZIndex = 11,
		Parent = cadreVol,
	})
	texteAnneaux = UI.texte({
		Text = "",
		TextSize = 30,
		TextColor3 = UI.C.jaune,
		Size = UDim2.new(1, 0, 0, 36),
		Position = UDim2.fromOffset(0, 104),
		ZIndex = 11,
		Parent = cadreVol,
	})

	flecheG = UI.bouton({
		Name = "Gauche",
		Text = "<",
		BackgroundColor3 = UI.C.bleu,
		TextSize = 60,
		Size = UDim2.fromOffset(130, 130),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 30, 1, -40),
		Visible = false,
		ZIndex = 10,
		Parent = racine,
	})
	flecheD = UI.bouton({
		Name = "Droite",
		Text = ">",
		BackgroundColor3 = UI.C.bleu,
		TextSize = 60,
		Size = UDim2.fromOffset(130, 130),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -30, 1, -40),
		Visible = false,
		ZIndex = 10,
		Parent = racine,
	})
	flecheG.MouseButton1Down:Connect(function()
		toucheG = true
	end)
	flecheD.MouseButton1Down:Connect(function()
		toucheD = true
	end)
	for _, fleche in { flecheG, flecheD } do
		for _, signal in { fleche.MouseButton1Up, fleche.MouseLeave } do
			signal:Connect(function()
				if fleche == flecheG then
					toucheG = false
				else
					toucheD = false
				end
			end)
		end
	end

	UserInputService.InputBegan:Connect(function(entree, traite)
		if traite then
			return
		end
		if
			entree.KeyCode == Enum.KeyCode.E
			or entree.KeyCode == Enum.KeyCode.ButtonX
			or entree.KeyCode == Enum.KeyCode.Return
		then
			lancer()
		end
	end)

	-- Le bouton THROW n'apparaît que sur le pas de tir de son terrain.
	task.spawn(function()
		while true do
			task.wait(0.15)
			local indice = indiceTerrain()
			local personnage = joueur.Character
			local corps = personnage and personnage:FindFirstChild("HumanoidRootPart")
			local dessus = false
			if indice and corps and corps:IsA("BasePart") then
				local ecart = corps.Position - Vector3.new(Ambiances.xTerrain(indice), M.hauteurPasDeTir, M.zPasDeTir)
				dessus = math.abs(ecart.X) < 10 and math.abs(ecart.Z) < 8
			end
			VolClient.surPasDeTir = dessus
			if VolClient.phase == "jauge" and not dessus then
				VolClient.phase = "repos"
				cadreJauge.Visible = false
			end
			boutonLancer.Visible = dessus
				and (VolClient.phase == "repos" or VolClient.phase == "jauge")
				and not UI.panneauOuvert()
		end
	end)

	RunService.RenderStepped:Connect(function()
		if VolClient.phase == "jauge" then
			marqueur.Position = UDim2.fromScale(positionJauge(), 0.5)
		end
	end)

	-- Le serveur a posé l'avion lui-même (vol trop long) : montrer quand même l'éclosion.
	-- L'annonce porte le numéro du vol posé. Elle peut arriver en retard, après une réapparition
	-- et un nouveau lancer : elle ne finit que le vol qu'elle nomme (relecture du 28/12/2026).
	Etat.ecouter(function(genre, nom, resultat, numero)
		if genre ~= "annonce" or nom ~= "atterrissage_force" then
			return
		end
		if VolClient.phase ~= "vol" or numero == nil or numero ~= volEnCours then
			return
		end
		local monTour = tour
		VolClient.phase = "envoi"
		local z = if type(resultat) == "table" and type(resultat.distance) == "number" then resultat.distance else 0
		local position = Vector3.new(Ambiances.xTerrain(indiceTerrain() or 1), 0, z)
		task.defer(function()
			-- Entre la réception et cette suite, la main a pu être rendue. Même règle que pour une
			-- réponse tardive : occupé à autre chose, on écarte ; au repos, l'éclosion se joue.
			if VolClient.phase ~= "repos" and tour ~= monTour then
				return
			end
			finirVol(resultat, position)
		end)
	end)

	-- Réapparition du personnage. En vol ou en attente du serveur : on rend tout de suite la
	-- main. Pendant l'éclosion : on ne fait rien, exprès. L'éclosion ne se sert pas du
	-- personnage, elle se termine seule (ou d'un appui), et finirVol appelle alors restaurer(),
	-- qui lit le personnage du moment. La restaurer ici laisserait l'éclosion tourner avec une
	-- caméra à moitié rendue. (Vérifié hors Roblox : essais/client.luau, scénario 5.)
	joueur.CharacterAdded:Connect(function()
		if VolClient.phase == "vol" or VolClient.phase == "envoi" then
			restaurer()
		end
	end)
end

return VolClient
