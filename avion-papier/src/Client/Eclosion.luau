--[[
	L'éclosion à l'atterrissage : un œuf tombe, tremble, s'ouvre, et la créature
	apparaît. La mise en scène grandit avec la rareté (à partir de « Epic » :
	colonne de lumière, éclair d'écran, confettis, texte plus grand).
	Eclosion.jouer(resultat, position) rend la main quand le joueur continue.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Ambiances = require(Partage.Ambiances)
local Bestiaire = require(Partage.Bestiaire)
local Catalogue = require(Partage.Catalogue)
local Formules = require(Partage.Formules)
local Menage = require(Partage.Menage)
local Textes = require(Partage.Textes)
local Effets = require(script.Parent.Effets)
local Essais = require(script.Parent.Essais)
local Etat = require(script.Parent.Etat)
local Sons = require(script.Parent.Sons)
local UI = require(script.Parent.UI)

local Eclosion = {}

-- Ce que l'éclosion en cours a créé ou branché : la scène, le voile d'écran, le suivi de
-- caméra et l'écoute de l'appui qui passe la scène. Eclosion.nettoyer() rend tout, même si
-- la séquence s'est arrêtée sur une erreur : sans cela le voile resterait sur l'écran, la
-- caméra resterait prise et l'écoute de l'appui resterait branchée (relecture D86,
-- important 1 ; relecture indépendante du 28/12/2026 pour l'écoute de l'appui).
-- Peut être appelée plusieurs fois.
local menage = Menage.nouveau()
local function suivre<T>(chose: T): T
	return menage:suivre(chose)
end

function Eclosion.nettoyer()
	menage:nettoyer()
end

local function rareteDe(id: string?)
	for _, rarete in Catalogue.RARETES do
		if rarete.id == id then
			return rarete
		end
	end
	return Catalogue.RARETES[1]
end

function Eclosion.jouer(resultat, position: Vector3)
	local creature = resultat.creature or {}
	local espece = Catalogue.ESPECES[creature.espece]
	if not espece then
		return
	end
	local rarete = rareteDe(resultat.rarete or espece.rarete)
	local teinte = Ambiances.couleur(rarete.couleur)
	local rang = rarete.rang or 1
	-- Trois niveaux de spectacle : 1 = courant, 2 = rare (rare, épique, grande taille, mutation),
	-- 3 = exceptionnel (légendaire et au-dessus, géant, arc-en-ciel, origami).
	local mute = creature.mutation ~= nil and creature.mutation ~= "aucune"
	local niveau = 1
	if
		rang >= 5
		or creature.taille == "geant"
		or creature.mutation == "arc_en_ciel"
		or creature.mutation == "origami"
	then
		niveau = 3
	elseif rang >= 3 or mute or creature.taille == "grand" then
		niveau = 2
	end
	local grande = niveau >= 2
	local camera = workspace.CurrentCamera
	local sol = Vector3.new(position.X, 0.3, position.Z)

	Eclosion.nettoyer() -- par prudence : rien ne doit rester d'une éclosion précédente
	local scene = suivre(Instance.new("Folder"))
	scene.Name = "Eclosion"
	scene.Parent = workspace

	local passe = false
	suivre(UserInputService.InputBegan:Connect(function(entree, traite)
		if traite then
			return
		end
		local t = entree.UserInputType
		if
			t == Enum.UserInputType.MouseButton1
			or t == Enum.UserInputType.Touch
			or entree.KeyCode == Enum.KeyCode.Space
			or entree.KeyCode == Enum.KeyCode.ButtonA
			or entree.KeyCode == Enum.KeyCode.E
		then
			passe = true
		end
	end))

	-- Caméra qui tourne autour du point d'atterrissage
	local angle = 0
	local recul = 20
	local cible = sol + Vector3.new(0, 3, 0)
	suivre(RunService.RenderStepped:Connect(function(dt)
		angle += dt * 0.5
		local secousse, zoom = Effets.camera()
		camera.CFrame = CFrame.lookAt(cible + Vector3.new(math.sin(angle) * recul, 7, -math.cos(angle) * recul), cible)
			* secousse
		camera.FieldOfView = 70 - zoom
	end))

	-- L'œuf tombe et tremble
	local oeuf = Bestiaire.oeuf(teinte)
	oeuf:PivotTo(CFrame.new(sol + Vector3.new(0, 26, 0)))
	oeuf.Parent = scene
	local chute = 0
	while chute < 1 and not passe do
		chute = math.min(1, chute + RunService.RenderStepped:Wait() * 3)
		local rebond = if chute < 0.75 then 1 - (chute / 0.75) ^ 2 else math.sin((chute - 0.75) / 0.25 * math.pi) * 0.08
		oeuf:PivotTo(CFrame.new(sol + Vector3.new(0, 2.1 + rebond * 24, 0)))
	end
	Sons.jouer("atterrissage")
	Effets.poussiere(sol, Color3.new(1, 1, 1))
	Effets.secouer(0.8, 0.3)
	local secousses = if niveau == 3 then 2.2 elseif niveau == 2 then 1.3 else 0.5
	local prochainEclat = 0
	local debut = os.clock()
	while os.clock() - debut < secousses and not passe do
		local t = os.clock() - debut
		local force = 0.08 + t / secousses * 0.22
		oeuf:PivotTo(
			CFrame.new(sol + Vector3.new(0, 2.1, 0))
				* CFrame.Angles(math.sin(t * 38) * force, 0, math.cos(t * 31) * force)
		)
		if niveau >= 2 and t >= prochainEclat then
			-- l'œuf laisse échapper des étincelles de plus en plus vite
			prochainEclat = t + math.max(0.12, 0.45 - t * 0.15)
			Effets.eclat(sol + Vector3.new(0, 3, 0), teinte, 6, 14, 0.8)
			Effets.secouer(0.3 + t * 0.4, 0.15)
		end
		RunService.RenderStepped:Wait()
	end

	-- Ouverture : le spectacle grandit avec le niveau
	local coeur = sol + Vector3.new(0, 3, 0)
	oeuf:Destroy()
	Sons.jouer(if grande then "eclosion_rare" else "eclosion")
	Effets.eclat(
		coeur,
		teinte,
		if niveau == 3 then 90 elseif niveau == 2 then 50 else 24,
		if niveau == 3 then 44 else 28,
		if niveau == 3 then 1.8 else 1.2
	)
	Effets.onde(sol, teinte, if niveau == 3 then 46 elseif niveau == 2 then 28 else 14, 0.7)
	Effets.secouer(if niveau == 3 then 3 elseif niveau == 2 then 1.6 else 0.6, if niveau == 3 then 0.8 else 0.4)
	if niveau >= 2 then
		Effets.colonne(sol, teinte, if niveau == 3 then 12 else 6, if niveau == 3 then 2.4 else 1.4)
		Effets.eclair(teinte, if niveau == 3 then 0.7 else 0.4, if niveau == 3 then 1 else 0.6)
		Effets.confettis(sol, if niveau == 3 then 120 else 50)
		Effets.coupDeZoom(if niveau == 3 then 16 else 8, 0.6)
	end
	if niveau == 3 then
		task.delay(0.5, Effets.confettis, sol + Vector3.new(6, 0, 4), 80)
		task.delay(0.9, Effets.confettis, sol + Vector3.new(-6, 0, -4), 80)
		task.delay(0.35, Effets.onde, sol, Color3.new(1, 1, 1), 70, 1)
	end

	local modele = Bestiaire.creer(creature.espece, creature.taille, creature.mutation, true)
	local echelleFinale = modele:GetScale()
	modele:PivotTo(CFrame.new(sol) * CFrame.Angles(0, math.rad(180), 0))
	modele.Parent = scene
	local _, etendue = modele:GetBoundingBox()
	cible = sol + Vector3.new(0, etendue.Y * 0.5, 0)
	recul = math.max(16, etendue.Magnitude * 1.5)

	-- Interface
	local racine = UI.racine()
	local voile = suivre(UI.creer("Frame", {
		Name = "Eclosion",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 30,
		Parent = racine,
	}))
	if niveau == 3 then
		Effets.rayons(voile, teinte, 900).Position = UDim2.new(0.5, 0, 0, 150)
	end
	local bloc = UI.creer("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 70),
		Size = UDim2.fromOffset(640, 190),
		ZIndex = 31,
		Parent = voile,
	})
	local taille = UI.creer("UIScale", { Scale = 0.3, Parent = bloc })
	TweenService:Create(
		taille,
		TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = if niveau == 3 then 1.3 elseif niveau == 2 then 1.12 else 1 }
	):Play()
	UI.texte({
		Text = string.upper(rarete.nom),
		TextColor3 = teinte,
		TextSize = 30,
		Size = UDim2.new(1, 0, 0, 36),
		ZIndex = 32,
		Parent = bloc,
	})
	UI.texte({
		Text = espece.nom,
		TextSize = 54,
		Ajuste = true,
		Size = UDim2.new(1, 0, 0, 62),
		Position = UDim2.fromOffset(0, 36),
		ZIndex = 32,
		Parent = bloc,
	})
	local etiquettes = {}
	local infoTaille = Catalogue.TAILLES[creature.taille or "normal"]
	if infoTaille and creature.taille ~= "normal" then
		table.insert(etiquettes, string.upper(infoTaille.nom))
	end
	local infoMutation = Catalogue.MUTATIONS[creature.mutation or "aucune"]
	if infoMutation and creature.mutation ~= "aucune" then
		table.insert(etiquettes, string.upper(infoMutation.nom))
	end
	local okRevenu, revenu = pcall(Formules.revenuCreature, creature, Etat.profil)
	if okRevenu and type(revenu) == "number" then
		table.insert(etiquettes, Textes.t("par_seconde", "$" .. Formules.abreger(revenu)))
	end
	UI.texte({
		Text = table.concat(etiquettes, "  •  "),
		TextColor3 = UI.C.jaune,
		TextSize = 28,
		Size = UDim2.new(1, 0, 0, 34),
		Position = UDim2.fromOffset(0, 100),
		ZIndex = 32,
		Parent = bloc,
	})
	local ligne = {}
	if resultat.nouvelleEspece then
		table.insert(ligne, Textes.t("nouveau"))
	end
	if resultat.record then
		table.insert(ligne, Textes.t("record"))
	end
	if resultat.destination == "sac" then
		table.insert(ligne, Textes.t("enclos_plein"))
	elseif resultat.destination == "vendue" then
		table.insert(ligne, Textes.t("sac_plein", Formules.abreger(resultat.vente or 0)))
	end
	if #ligne > 0 then
		UI.texte({
			Text = table.concat(ligne, "   "),
			TextColor3 = UI.C.vert,
			TextSize = 26,
			Ajuste = true,
			Size = UDim2.new(1, 0, 0, 32),
			Position = UDim2.fromOffset(0, 138),
			ZIndex = 32,
			Parent = bloc,
		})
	end
	local continuer = UI.bouton({
		Text = Textes.t("continuer"),
		Size = UDim2.fromOffset(280, 78),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -40),
		TextSize = 32,
		ZIndex = 32,
		Parent = voile,
		Action = function()
			passe = true
		end,
	})
	continuer.Visible = false
	Essais.panne("eclosion") -- Studio uniquement, voir Essais.luau

	-- Apparition : la créature grossit puis tourne. Un seul appui passe toute la scène :
	-- « passe » n'est plus remis à faux ici (relecture D86, important 6).
	local apparition = 0
	local fin = os.clock() + (if niveau == 3 then 7 elseif niveau == 2 then 4.5 else 2.8)
	if passe then
		-- scène passée avant la révélation : un reçu bref dit quand même ce qui est sorti
		UI.message(espece.nom, teinte, 1.5)
	end
	local debutTour = os.clock()
	while os.clock() < fin and not passe do
		local dt = RunService.RenderStepped:Wait()
		if apparition < 1 then
			apparition = math.min(1, apparition + dt * 3.2)
			local k = 1 + 2.7 * (apparition - 1) ^ 3 + 1.7 * (apparition - 1) ^ 2 -- rebond
			modele:ScaleTo(math.max(0.05, echelleFinale * k))
		end
		modele:PivotTo(CFrame.new(sol) * CFrame.Angles(0, math.rad(180) + (os.clock() - debutTour) * 0.9, 0))
		if os.clock() - debutTour > 0.5 then
			continuer.Visible = true
		end
	end

	camera.FieldOfView = 70
	Eclosion.nettoyer() -- débranche l'appui et la caméra, détruit le voile et la scène
end

return Eclosion
