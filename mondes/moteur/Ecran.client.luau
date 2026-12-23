--[[
	Interface et effets d'un monde (client). Affiche ce que le serveur envoie, transmet les
	demandes, et anime ce qui n'a pas besoin d'être partagé : éclats, repères,
	mini-jeu de pêche, vol plané. Français si le compte Roblox est en français, sinon anglais.
	Pensée d'abord pour le téléphone : gros boutons à droite, le pouce ne couvre rien.
]]

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local joueur = Players.LocalPlayer
local messages = ReplicatedStorage:WaitForChild("MondeMessages")
local versJoueur = messages:WaitForChild("VersJoueur")
local versServeur = messages:WaitForChild("VersServeur")
local monde = workspace:WaitForChild("Monde")

-- Boîte à outils partagée par tous les écrans du monde (voir Outils.luau)
local O = require(ReplicatedStorage:WaitForChild("MondeEcran"):WaitForChild("Outils")).pour(joueur)
local fr, dire, creer, arrondi, texte = O.fr, O.dire, O.creer, O.arrondi, O.texte
local FOND, FOND_CLAIR, BLANC, GRIS, OR, VERT, ROUGE, POLICE =
	O.FOND, O.FOND_CLAIR, O.BLANC, O.GRIS, O.OR, O.VERT, O.ROUGE, O.POLICE

local ecran = creer("ScreenGui", {
	Name = "Monde",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = joueur:WaitForChild("PlayerGui"),
})

-- Écran d'accueil pendant que le serveur crée le relief : par-dessus tout, barre de Roblox comprise
local ecranAccueil = O.ecran("Accueil", 50)
ecranAccueil.IgnoreGuiInset = true
local accueil = creer(
	"Frame",
	{ Name = "Accueil", Size = UDim2.fromScale(1, 1), BackgroundColor3 = FOND, ZIndex = 50, Parent = ecranAccueil }
)
texte({
	Name = "Titre",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.42),
	Size = UDim2.fromScale(0.8, 0.14),
	Text = monde:GetAttribute("Titre") or "",
	ZIndex = 51,
	Parent = accueil,
}, 60)
local attente = texte({
	Name = "Attente",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.56),
	Size = UDim2.fromScale(0.8, 0.05),
	TextColor3 = GRIS,
	Text = dire("Création du monde…", "Creating the world…"),
	ZIndex = 51,
	Parent = accueil,
}, 22)
creer("UIGradient", {
	Rotation = 90,
	Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 150, 210)),
	Parent = accueil,
})
local progres = creer("Frame", {
	Name = "Progres",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.62),
	Size = UDim2.new(0.5, 0, 0, 8),
	BackgroundColor3 = FOND_CLAIR,
	ZIndex = 51,
	Parent = accueil,
}, {
	arrondi(4),
	creer("UISizeConstraint", { MaxSize = Vector2.new(420, 8) }),
	creer(
		"Frame",
		{ Name = "Plein", Size = UDim2.fromScale(0.02, 1), BackgroundColor3 = OR, ZIndex = 52 },
		{ arrondi(4) }
	),
})
local conseil = texte({
	Name = "Conseil",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.74),
	Size = UDim2.fromScale(0.84, 0.05),
	Text = "",
	ZIndex = 51,
	Parent = accueil,
}, 19)
local CONSEILS = {
	{ "Les habitants avec un ! ont quelque chose à te dire", "Villagers with a ! have something to tell you" },
	{ "Un trésor caché : lis bien l'indice en haut à gauche", "Hidden treasure: read the clue in the top left" },
	{ "Touche 📷 pour prendre une belle photo", "Tap 📷 to take a beautiful photo" },
	{ "Joue avec un ami : vous gagnez tous les deux plus", "Play with a friend: you both earn more" },
	{ "Assieds-toi près d'un feu pour bien te reposer", "Rest near a campfire to feel energized" },
	{ "La carte 🗺️ t'emmène aux lieux déjà découverts", "The map 🗺️ takes you to places you've found" },
	{
		"Ça ralentit ? Carnet 📖, réglages, finesse « Rapide »",
		"Running slow? Journal 📖, settings, detail “Fast”",
	},
}
task.spawn(function()
	local k, debut = math.random(#CONSEILS), os.clock()
	while accueil.Visible do
		conseil.Text = if os.clock() - debut < 60
			then "💡 " .. dire(CONSEILS[k][1], CONSEILS[k][2])
			else dire(
				"C'est plus long que d'habitude… Après 3 minutes, relance le jeu",
				"This is taking longer than usual… After 3 minutes, restart the game"
			)
		k = k % #CONSEILS + 1
		task.wait(4)
	end
end)

-- La discussion de Roblox s'ouvre d'habitude en haut à gauche, sur le compteur et les premiers pas :
-- elle passe en bas à gauche.
task.spawn(function()
	pcall(function()
		local fenetre = game:GetService("TextChatService"):WaitForChild("ChatWindowConfiguration", 10)
		if fenetre then
			fenetre.VerticalAlignment = Enum.VerticalAlignment.Bottom
			fenetre.HeightScale = 0.7
		end
	end)
end)

local objectif = texte({
	Name = "Objectif",
	Size = UDim2.new(1, 0, 0, 30),
	LayoutOrder = 2,
	BackgroundTransparency = 0.35,
	BackgroundColor3 = FOND,
	Text = "",
	Visible = false,
	Parent = O.haut(),
}, 17)
arrondi(10).Parent = objectif

local pile = creer("Frame", {
	Name = "Notes",
	Size = UDim2.new(1, 0, 0, 160),
	LayoutOrder = 9,
	BackgroundTransparency = 1,
	Parent = O.haut(),
}, {
	creer("UIListLayout", {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

local jauges = creer("Frame", {
	Name = "Jauges",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -12),
	Size = UDim2.new(0.5, 0, 0, 26),
	BackgroundTransparency = 1,
	Parent = ecran,
}, {
	creer("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

-- Trois boutons par colonne, la suivante à gauche : le pouce garde le saut et l'action libres
local colonne = creer("Frame", {
	Name = "Boutons",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -10, 0.36, 0),
	Size = UDim2.fromOffset(176, 176),
	BackgroundTransparency = 1,
	Parent = ecran,
}, {
	creer("UIGridLayout", {
		CellSize = UDim2.fromOffset(52, 52),
		CellPadding = UDim2.fromOffset(8, 8),
		FillDirection = Enum.FillDirection.Vertical,
		FillDirectionMaxCells = 3,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		StartCorner = Enum.StartCorner.TopRight,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

O.format(function(petit)
	local cote = if petit then 48 else 52
	colonne.UIGridLayout.CellSize = UDim2.fromOffset(cote, cote)
	colonne.UIGridLayout.CellPadding = UDim2.fromOffset(if petit then 6 else 8, if petit then 6 else 8)
	colonne.AnchorPoint = Vector2.new(1, if petit then 0 else 0.5)
	colonne.Position = if petit then UDim2.new(1, -10, 0, 8) else UDim2.new(1, -10, 0.36, 0)
end)

local bouton = O.boutonColonne

--------------------------------------------------------------------------------
-- Panneaux « Améliorer » et « Carte »
--------------------------------------------------------------------------------

local etat = nil
local ouvert = nil -- "ameliorations", "lieux" ou nil

local panneau = O.fenetre(creer("Frame", {
	Name = "Panneau",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.52),
	Size = UDim2.fromScale(0.86, 0.66),
	BackgroundColor3 = FOND,
	BackgroundTransparency = 0.06,
	Visible = false,
	ZIndex = 10,
	Parent = O.ecran("Ameliorations", 10),
}, {
	arrondi(18),
	creer("UISizeConstraint", { MaxSize = Vector2.new(480, 440) }),
}))
O.format(function(petit) -- sur téléphone, chaque ligne de plus compte
	panneau.Size = if petit then UDim2.fromScale(0.86, 0.96) else UDim2.fromScale(0.86, 0.66)
	panneau.Position = UDim2.fromScale(0.5, if petit then 0.5 else 0.52)
end)
local titrePanneau = texte({
	Name = "Titre",
	Position = UDim2.fromOffset(18, 10),
	Size = UDim2.new(1, -80, 0, 32),
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "",
	ZIndex = 11,
	Parent = panneau,
}, 26)
local fermer = creer("TextButton", {
	Name = "Fermer",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 8),
	Size = UDim2.fromOffset(44, 40),
	BackgroundColor3 = ROUGE,
	Text = "X",
	Font = POLICE,
	TextColor3 = BLANC,
	TextSize = 20,
	ZIndex = 11,
	Parent = panneau,
}, { arrondi(12) })
local liste = creer("ScrollingFrame", {
	Name = "Liste",
	Position = UDim2.fromOffset(12, 56),
	Size = UDim2.new(1, -24, 1, -68),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ZIndex = 11,
	Parent = panneau,
}, {
	creer("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
})

local function ligne(ordre, nom, haut, bas, action, couleur, f)
	local cadre = creer("Frame", {
		Name = nom,
		Size = UDim2.new(1, -8, 0, 62),
		BackgroundColor3 = FOND_CLAIR,
		LayoutOrder = ordre,
		ZIndex = 12,
		Parent = liste,
	}, { arrondi(12) })
	texte({
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -150, 0, 24),
		Text = haut,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 13,
		Parent = cadre,
	}, 19)
	texte({
		Position = UDim2.fromOffset(12, 34),
		Size = UDim2.new(1, -150, 0, 18),
		Text = bas,
		TextColor3 = GRIS,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 13,
		Parent = cadre,
	}, 15)
	local b = creer("TextButton", {
		Name = "Action",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(118, 44),
		BackgroundColor3 = couleur,
		Text = action,
		Font = POLICE,
		TextScaled = true,
		TextColor3 = if couleur == FOND then GRIS else FOND,
		AutoButtonColor = f ~= nil,
		ZIndex = 13,
		Parent = cadre,
	}, {
		arrondi(10),
		creer("UIPadding", {
			PaddingTop = UDim.new(0, 11),
			PaddingBottom = UDim.new(0, 11),
			PaddingLeft = UDim.new(0, 6),
			PaddingRight = UDim.new(0, 6),
		}),
	})
	if f then
		b.Activated:Connect(f)
	end
end

local function dessinerPanneau()
	panneau.Visible = ouvert ~= nil and etat ~= nil
	if not panneau.Visible then
		return
	end
	for _, e in liste:GetChildren() do
		if e:IsA("Frame") then
			e:Destroy()
		end
	end
	if ouvert == "ameliorations" then
		titrePanneau.Text = dire("⬆️ Améliorations", "⬆️ Upgrades")
		for k, a in etat.ameliorations do
			ligne(
				k,
				a.cle,
				`{if a.cle == etat.conseil then "⭐ " else ""}{a.icone} {dire(a.fr, a.en)}  {a.niveau}/{a.max}`,
				dire(a.effetFr, a.effetEn),
				if a.prix then tostring(a.prix) else "MAX",
				if not a.prix then FOND elseif a.prix <= O.argent() then VERT else GRIS,
				if a.prix
					then function()
						versServeur:FireServer("ameliorer", a.cle)
					end
					else nil
			)
		end
	else
		titrePanneau.Text = dire("🗺️ Voyager", "🗺️ Travel")
		for k, l in etat.lieux do
			ligne(
				k,
				l.cle,
				if l.trouve then dire(l.fr, l.en) else "???",
				if l.trouve
					then dire("Balise allumée", "Beacon lit")
					else dire("Pas encore découvert", "Not found yet"),
				if l.trouve then dire("Y aller", "Go") else "🔒",
				if l.trouve then VERT else FOND,
				if l.trouve
					then function()
						ouvert = nil
						dessinerPanneau()
						versServeur:FireServer("voyager", l.cle)
					end
					else nil
			)
		end
	end
end

local function fermerPanneau()
	ouvert = nil
	dessinerPanneau()
end
O.declarerPanneau("ecran", fermerPanneau)
local function basculer(nom)
	if ouvert == nom then
		return fermerPanneau()
	end
	O.fermerAutres("ecran")
	ouvert = nom
	dessinerPanneau()
	O.viser(liste:FindFirstChild("Action", true))
end
fermer.Activated:Connect(fermerPanneau)

local function ameliorer()
	basculer("ameliorations")
end
local boutonAmeliorer = bouton("Ameliorer", "⬆️", 1, ameliorer, "U")
O.raccourci({ Enum.KeyCode.U, Enum.KeyCode.DPadRight }, ameliorer)
function O.ouvrirLieux() -- la carte dessinée est dans Carte.client ; ici, la liste
	basculer("lieux")
end
local boutonMonture = bouton("Monture", "🐎", 3, function()
	versServeur:FireServer("monter")
end, "G")
boutonMonture.Visible = false

-- Grand bouton d'action (lancer la ligne…), au-dessus du bouton de saut des téléphones
local action = creer("TextButton", {
	Name = "Action",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -16, 1, -150),
	Size = UDim2.fromOffset(150, 58),
	BackgroundColor3 = OR,
	Text = "",
	Font = POLICE,
	TextScaled = true,
	TextColor3 = FOND,
	Visible = false,
	Parent = ecran,
}, {
	arrondi(16),
	creer("UIPadding", {
		PaddingTop = UDim.new(0, 14),
		PaddingBottom = UDim.new(0, 14),
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
	}),
})

O.format(function(petit, v) -- juste au-dessus du bouton de saut, dont la taille suit l'écran
	action.Position = UDim2.new(1, -16, 1, if math.min(v.X, v.Y) <= 500 then -98 else -150)
	action.Size = if petit then UDim2.fromOffset(108, 50) else UDim2.fromOffset(150, 58)
end)

--------------------------------------------------------------------------------
-- Notes
--------------------------------------------------------------------------------

local COULEURS_NOTE = { bien = VERT, mal = ROUGE, rare = OR }
local numero = 0

local noter
function O.noterIci(f, e, genre) -- message local, sans passer par le serveur
	noter({ fr = f, en = e, genre = genre })
end
local derniere = nil -- dernier message, pour compter les répétitions au lieu de les empiler
function noter(m)
	local dit = dire(m.fr, m.en)
	if derniere and derniere.dit == dit and derniere.t.Parent and os.clock() - derniere.quand < 2.4 then
		derniere.fois += 1
		derniere.t.Text = `{dit}  ×{derniere.fois}`
		return
	end
	numero += 1
	if COULEURS_NOTE[m.genre] then
		O.son(m.genre)
	end
	local t = texte({
		Name = "Note",
		Size = UDim2.new(1, 0, 0, (if m.genre == "rare" then 34 else 26) + (if O.petit then 6 else 0)),
		Text = dire(m.fr, m.en),
		TextColor3 = COULEURS_NOTE[m.genre] or BLANC,
		TextStrokeTransparency = 0.45,
		LayoutOrder = numero,
		Parent = pile,
	}, if m.genre == "rare" then 27 else 20)
	derniere = { t = t, dit = dit, quand = os.clock(), fois = 1 }
	local notes = {}
	for _, e in pile:GetChildren() do
		if e:IsA("TextLabel") then
			table.insert(notes, e)
		end
	end
	if #notes > 3 then -- plus bas, ils cacheraient le personnage
		table.sort(notes, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		notes[1]:Destroy()
	end
	task.delay(if m.genre == "rare" then 4.5 else 2.6, function()
		if t.Parent then
			local fin = TweenService:Create(t, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 })
			fin.Completed:Once(function()
				t:Destroy()
			end)
			fin:Play()
		end
	end)
end

--------------------------------------------------------------------------------
-- Repères dans le monde
--------------------------------------------------------------------------------

local reperes = O.reperes

local function reperer(m)
	if reperes[m.cle] then
		reperes[m.cle].ancre:Destroy()
		reperes[m.cle] = nil
	end
	if not m.point then
		return
	end
	local ancre = creer("Part", {
		Name = "Repere",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Transparency = 1,
		Size = Vector3.new(1, 1, 1),
		CFrame = CFrame.new(m.point),
		Parent = workspace,
	})
	creer("Part", {
		Name = "Rayon",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Material = Enum.Material.Neon,
		Color = OR,
		Transparency = 0.82,
		Size = Vector3.new(1.6, 260, 1.6),
		CFrame = CFrame.new(m.point + Vector3.new(0, 130, 0)),
		Parent = ancre,
	})
	local g = creer(
		"BillboardGui",
		{ Size = UDim2.fromOffset(170, 44), AlwaysOnTop = true, MaxDistance = 6000, Adornee = ancre, Parent = ancre }
	)
	texte({
		Size = UDim2.fromScale(1, 0.55),
		Text = dire(m.fr, m.en),
		TextColor3 = OR,
		TextStrokeTransparency = 0.4,
		Parent = g,
	}, 18)
	local distance = texte({
		Position = UDim2.fromScale(0, 0.55),
		Size = UDim2.fromScale(1, 0.4),
		Text = "",
		TextStrokeTransparency = 0.4,
		Parent = g,
	}, 15)
	reperes[m.cle] = { ancre = ancre, point = m.point, distance = distance }
end

local function racine()
	local perso = joueur.Character
	return perso and perso:FindFirstChild("HumanoidRootPart")
end

--------------------------------------------------------------------------------
-- Éclats : propres à chaque joueur, donc sans coût pour le serveur
--------------------------------------------------------------------------------

local eclats = {}

local function preparerMonde(m)
	for k, point in m.eclats do
		if not m.pris[tostring(k)] then
			local p = creer("Part", {
				Name = "Eclat",
				Anchored = true,
				CanCollide = false,
				CanTouch = false,
				CastShadow = false,
				Material = Enum.Material.Neon,
				Color = Color3.fromRGB(120, 214, 255),
				Size = Vector3.new(1.3, 2.6, 1.3),
				CFrame = CFrame.new(point),
				Parent = workspace,
			}, {
				creer("PointLight", { Color = Color3.fromRGB(120, 214, 255), Range = 16, Brightness = 1.4 }),
			})
			eclats[k] = { piece = p, point = point }
		end
	end
	accueil.Visible = false
	objectif.Visible = true
end

local rayon = RaycastParams.new()
rayon.FilterType = Enum.RaycastFilterType.Include
rayon.FilterDescendantsInstances = { workspace.Terrain }

--------------------------------------------------------------------------------
-- Pêche : garder le curseur, toucher quand il est dans le vert
--------------------------------------------------------------------------------

local peche = nil
local barre = creer("Frame", {
	Name = "Ferrage",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.66),
	Size = UDim2.new(0.6, 0, 0, 34),
	BackgroundColor3 = FOND,
	Visible = false,
	Parent = ecran,
}, { arrondi(12) })
O.centrer(barre, { part = 0.66, ancre = 0.5 }, 420)
local zone = creer(
	"Frame",
	{ Name = "Zone", Size = UDim2.fromScale(0.3, 1), BackgroundColor3 = VERT, Parent = barre },
	{ arrondi(12) }
)
local curseur = creer("Frame", {
	Name = "Curseur",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0, 0.5),
	Size = UDim2.new(0, 8, 1, 10),
	BackgroundColor3 = BLANC,
	ZIndex = 3,
	Parent = barre,
}, { arrondi(4) })
texte({
	Name = "Aide",
	Position = UDim2.new(0, 0, 0, -28),
	Size = UDim2.new(1, 0, 0, 24),
	Text = dire("ÇA MORD ! Touche dans le vert", "FISH ON! Tap in the green"),
	TextColor3 = OR,
	TextStrokeTransparency = 0.4,
	Parent = barre,
}, 20)

local function positionCurseur()
	local t = (os.clock() - peche.debut) * peche.vitesse % 2
	return if t > 1 then 2 - t else t
end

local function agir()
	if peche and peche.debut then
		local x = positionCurseur()
		local reussi = x >= peche.depart and x <= peche.depart + peche.largeur
		peche.debut = nil
		barre.Visible = false
		versServeur:FireServer("ferrer", reussi)
	elseif etat and etat.action then
		versServeur:FireServer(etat.action.action)
	end
end
action.Activated:Connect(agir)

local function ligneDePeche(m)
	if peche then
		peche.bouchon:Destroy()
		peche.fil:Destroy()
		peche = nil
	end
	barre.Visible = false
	if not m.point then
		return
	end
	local bouchon = creer("Part", {
		Name = "Bouchon",
		Anchored = true,
		CanCollide = false,
		Shape = Enum.PartType.Ball,
		Material = Enum.Material.SmoothPlastic,
		Color = ROUGE,
		Size = Vector3.new(1, 1, 1),
		CFrame = CFrame.new(m.point),
		Parent = workspace,
	})
	local fil = creer("Part", {
		Name = "Fil",
		Anchored = true,
		CanCollide = false,
		CastShadow = false,
		Color = BLANC,
		Transparency = 0.35,
		Size = Vector3.new(0.06, 0.06, 1),
		Parent = workspace,
	})
	peche = { bouchon = bouchon, fil = fil, point = m.point }
end

--------------------------------------------------------------------------------
-- Vol plané : sauter une seconde fois en l'air ouvre l'aile
--------------------------------------------------------------------------------

local plane = false

local function planer(oui)
	if plane ~= oui then
		plane = oui
		versServeur:FireServer("planer", oui)
	end
end

UserInputService.JumpRequest:Connect(function()
	local perso = joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	local r = racine()
	if not h or not r or not etat or not etat.planeur or perso:GetAttribute("Monture") then
		return
	end
	if h:GetState() == Enum.HumanoidStateType.Freefall and not plane and (peche == nil) then
		-- seulement en hauteur : un simple saut ne doit pas ouvrir l'aile
		local bas = workspace:Raycast(r.CFrame.Position, Vector3.new(0, -16, 0), rayon)
		if not bas and r.AssemblyLinearVelocity.Y < 8 then
			planer(true)
		end
	end
end)

UserInputService.InputBegan:Connect(function(entree, pris)
	if pris then
		return
	end
	if entree.KeyCode == Enum.KeyCode.F or entree.KeyCode == Enum.KeyCode.ButtonX then
		agir()
	elseif entree.KeyCode == Enum.KeyCode.G or entree.KeyCode == Enum.KeyCode.DPadDown then
		if boutonMonture.Visible then
			versServeur:FireServer("monter")
		end
	elseif entree.KeyCode == Enum.KeyCode.Backspace or entree.KeyCode == Enum.KeyCode.ButtonB then
		O.fermerAutres(nil)
	elseif O.raccourcis[entree.KeyCode] then
		O.raccourcis[entree.KeyCode]()
	end
end)

--------------------------------------------------------------------------------
-- Boucle d'images
--------------------------------------------------------------------------------

local ASSIS = { -- au volant
	LeftHip = CFrame.Angles(1.35, 0, -0.25),
	RightHip = CFrame.Angles(1.35, 0, 0.25),
	LeftKnee = CFrame.Angles(-1.2, 0, 0),
	RightKnee = CFrame.Angles(-1.2, 0, 0),
}
local AU_BANC = { -- dans une barque : genoux moins pliés, sinon les pieds traversent le fond
	LeftHip = CFrame.Angles(1.35, 0, -0.18),
	RightHip = CFrame.Angles(1.35, 0, 0.18),
	LeftKnee = CFrame.Angles(-0.6, 0, 0),
	RightKnee = CFrame.Angles(-0.6, 0, 0),
}
local EN_SELLE = { -- une jambe de chaque côté, comme la tenue « cheval » de Chair.luau
	LeftHip = CFrame.Angles(0.79, 0, -0.96),
	RightHip = CFrame.Angles(0.79, 0, 0.96),
	LeftKnee = CFrame.Angles(-1.03, 0, 0.42),
	RightKnee = CFrame.Angles(-1.03, 0, -0.42),
}
local SUR_LE_DOS = { -- bête ronde (oie, pingouin…) : jambes posées devant soi, de part et d'autre du cou
	LeftHip = CFrame.Angles(1.6, 0, -0.75),
	RightHip = CFrame.Angles(1.6, 0, 0.75),
	LeftKnee = CFrame.Angles(-0.5, 0, 0.1),
	RightKnee = CFrame.Angles(-0.5, 0, -0.1),
}

RunService.Stepped:Connect(function() -- jambes pliées à cheval et en voiture, après l'animation de marche
	for _, j in Players:GetPlayers() do
		local perso = j.Character
		local sur = perso and perso:GetAttribute("Monture")
		if sur then
			local pose = if sur == "voiture"
				then ASSIS
				elseif sur == "barque" then AU_BANC
				elseif sur == "dino" then SUR_LE_DOS
				else EN_SELLE
			for _, m in perso:GetDescendants() do
				-- Roblox remplace les Motor6D des personnages R15 par des AnimationConstraint : même nom, même réglage
				if pose[m.Name] and (m:IsA("AnimationConstraint") or m:IsA("Motor6D")) then
					m.Transform = pose[m.Name]
				end
			end
		end
	end
end)

local temps, lent = 0, 0
RunService.RenderStepped:Connect(function(dt)
	temps += dt
	lent += dt
	local r = racine()
	if not r then
		return
	end
	local ici = r.CFrame.Position
	for _, e in eclats do
		if (e.point - ici).Magnitude < 260 then
			e.piece.CFrame = CFrame.new(e.point + Vector3.new(0, math.sin(temps * 2 + e.point.X) * 0.4, 0))
				* CFrame.Angles(0.35, temps * 1.6, 0)
		end
	end
	if lent > 0.2 then
		lent = 0
		for _, m in reperes do
			local d = (m.point - ici).Magnitude
			m.distance.Text = `{math.floor(d)} m`
			m.ancre.Rayon.Transparency = if d < 60 then 1 else 0.82
		end
	end
	if peche then
		local main = ici + r.CFrame.LookVector * 3 + Vector3.new(0, 3, 0)
		local plonge = if peche.debut then -0.7 + math.sin(temps * 18) * 0.3 else math.sin(temps * 2) * 0.12
		local b = peche.point + Vector3.new(0, plonge, 0)
		peche.bouchon.CFrame = CFrame.new(b)
		peche.fil.Size = Vector3.new(0.06, 0.06, (b - main).Magnitude)
		peche.fil.CFrame = CFrame.lookAt((b + main) / 2, b)
		if peche.debut then
			curseur.Position = UDim2.fromScale(positionCurseur(), 0.5)
		end
	end
	if plane then
		local h = joueur.Character:FindFirstChildOfClass("Humanoid")
		if not h or h:GetState() ~= Enum.HumanoidStateType.Freefall then
			planer(false)
		else
			local v, camera = r.AssemblyLinearVelocity, workspace.CurrentCamera
			local cap = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
			if cap.Magnitude > 0.05 then
				local pousse = cap.Unit * 52
				local k = math.min(1, dt * 2.4)
				local monte = O.portance and O.portance(r.CFrame.Position) -- air chaud, voir Voyage.client
				r.AssemblyLinearVelocity = Vector3.new(
					v.X + (pousse.X - v.X) * k,
					if monte then v.Y + (monte - v.Y) * math.min(1, dt * 3) else math.max(v.Y, -11),
					v.Z + (pousse.Z - v.Z) * k
				)
			end
		end
	end
end)

--------------------------------------------------------------------------------
-- Boutons d'action du monde, dans la langue du joueur
--------------------------------------------------------------------------------

local function ecrireGeste(p)
	if fr and p:GetAttribute("Fr") then
		p.ActionText, p.ObjectText = p:GetAttribute("Fr"), p:GetAttribute("ObjetFr") or ""
	end
	local maitre = p:GetAttribute("Maitre") -- chez quelqu'un d'autre, le même bouton dit autre chose
	if maitre and maitre ~= joueur.UserId then
		p.ActionText = dire(p:GetAttribute("VoisinFr"), p:GetAttribute("VoisinEn"))
	elseif maitre then
		p.ActionText = dire(p:GetAttribute("Fr"), p:GetAttribute("En"))
	end
	local outil, voulu = p:GetAttribute("Outil"), p:GetAttribute("Niveau")
	if outil and etat then -- pas encore assez fort : on dit ce qu'il manque au lieu de laisser essayer
		for _, a in etat.ameliorations do
			if a.cle == outil then
				local dur = a.niveau < voulu
				p.ActionText = if dur
					then `🔒 {dire(a.fr, a.en)} {dire("niveau", "level")} {voulu}`
					else dire(p:GetAttribute("Fr"), p:GetAttribute("En") or p.ActionText)
			end
		end
	end
end

local montres = {} -- boutons à l'écran : le serveur peut en changer le geste pendant qu'on les regarde
ProximityPromptService.PromptShown:Connect(function(p)
	montres[p] = true
	ecrireGeste(p)
end)
ProximityPromptService.PromptHidden:Connect(function(p)
	montres[p] = nil
end)
task.spawn(function()
	while task.wait(0.3) do
		for p in montres do
			if p.Parent then
				ecrireGeste(p)
			else
				montres[p] = nil
			end
		end
	end
end)

--------------------------------------------------------------------------------
-- Messages du serveur
--------------------------------------------------------------------------------

local function afficherEtat(m)
	m = O.fusion(m)
	etat = m
	objectif.Text = "  " .. dire(m.fr, m.en) .. "  "
	boutonMonture.Visible = m.monture ~= nil
	boutonMonture.Text = m.iconeMonture or ({ voiture = "🚗", dino = "🦖" })[m.monture] or "🐎"
	action.Visible = m.action ~= nil
	if m.action then
		action.Text = dire(m.action.fr, m.action.en)
	end
	for _, e in jauges:GetChildren() do
		if e:IsA("Frame") then
			e:Destroy()
		end
	end
	for k, j in m.jauges do
		local part = math.clamp(j.valeur / math.max(1, j.max), 0, 1)
		local cadre = creer("Frame", {
			Name = "Jauge" .. k,
			Size = UDim2.fromOffset(132, 26),
			BackgroundColor3 = FOND,
			BackgroundTransparency = 0.3,
			LayoutOrder = k,
			Parent = jauges,
		}, { arrondi(10) })
		creer("Frame", {
			Name = "Plein",
			Size = UDim2.fromScale(part, 1),
			BackgroundColor3 = if part < 0.25 then ROUGE else VERT,
			BackgroundTransparency = 0.35,
			Parent = cadre,
		}, { arrondi(10) })
		local lu = if j.minutes then `{j.icone} {j.valeur} min` else `{j.icone} {j.valeur}/{j.max}`
		texte({ Size = UDim2.fromScale(1, 1), Text = lu, ZIndex = 3, Parent = cadre }, 16)
	end
	if ouvert then
		dessinerPanneau()
	end
end

-- Argent : chaque gain s'envole au-dessus du compteur ; pastille quand on peut acheter.
local argent = nil
local function envoler(n)
	local noyau = joueur.PlayerGui:FindFirstChild("InterfaceNoyau")
	local compteur = noyau and noyau:FindFirstChild("Compteur")
	if not compteur then
		return
	end
	local t = texte({
		Name = "Gain",
		Position = UDim2.fromScale(0, 0.1),
		Size = UDim2.fromScale(1, 0.7),
		Text = if n > 0 then `+{n}` else tostring(n),
		TextColor3 = if n > 0 then VERT else ROUGE,
		TextStrokeTransparency = 0.2,
		ZIndex = 5,
		Parent = compteur,
	}, 24)
	O.glisser(t, 0.8, { Position = UDim2.fromScale(0, -0.8) })
	task.delay(0.8, t.Destroy, t)
end
task.spawn(function()
	while true do
		task.wait(0.4) -- les petits gains rapprochés s'additionnent
		local v = O.argent()
		if argent and v ~= argent and not accueil.Visible then
			envoler(v - argent)
		end
		argent = v
		if etat then
			local possible = false
			for _, a in etat.ameliorations do
				possible = possible or (a.prix ~= nil and a.prix <= v)
			end
			if possible ~= (boutonAmeliorer:FindFirstChild("Pastille") ~= nil) then
				O.pastille(boutonAmeliorer, possible)
				if ouvert == "ameliorations" then
					dessinerPanneau()
				end
			end
		end
	end
end)

local RECEPTION = {
	chargement = function(m)
		attente.Text = dire("Création du monde… ", "Creating the world… ") .. `{math.floor(m.part * 100)} %`
		O.glisser(progres.Plein, 0.3, { Size = UDim2.fromScale(math.clamp(m.part, 0.02, 1), 1) })
	end,
	monde = preparerMonde,
	etat = afficherEtat,
	note = noter,
	repere = reperer,
	ligne = ligneDePeche,
	touche = function(m)
		if peche then
			peche.debut, peche.vitesse, peche.largeur = os.clock(), m.vitesse, m.zone
			peche.depart = 0.2 + math.random() * (0.75 - m.zone)
			zone.Position, zone.Size = UDim2.fromScale(peche.depart, 0), UDim2.fromScale(m.zone, 1)
			barre.Visible = true
			O.vibrer("fort")
			action.Text = dire("🎣 FERRE !", "🎣 HOOK!")
		end
	end,
	eclat = function(m)
		if eclats[m.k] then
			eclats[m.k].piece:Destroy()
			eclats[m.k] = nil
		end
	end,
	coup = function(m) -- éclats de roche au point d'impact
		O.vibrer(if m.critique then "fort" else "leger")
		if m.critique then
			O.flotter(m.point + Vector3.new(0, 4, 0), dire("CRITIQUE ×3 !", "CRITICAL ×3!"), O.OR)
			O.son("coup")
		end
		for _ = 1, if m.critique then 10 else 4 do
			local p = creer("Part", {
				Anchored = true,
				CanCollide = false,
				CanQuery = false,
				Material = Enum.Material.Slate,
				Color = GRIS,
				Size = Vector3.new(0.5, 0.5, 0.5),
				CFrame = CFrame.new(m.point),
				Parent = workspace,
			})
			local but = m.point + Vector3.new(math.random(-5, 5), math.random(1, 5), math.random(-5, 5))
			local t = TweenService:Create(p, TweenInfo.new(0.35), { CFrame = CFrame.new(but), Transparency = 1 })
			t.Completed:Once(function()
				p:Destroy()
			end)
			t:Play()
		end
	end,
}

versJoueur.OnClientEvent:Connect(function(m)
	local f = RECEPTION[m.type]
	if f then
		f(m)
	end
end)

versServeur:FireServer("pret")

if fr then -- panneaux de direction traduits, même ceux chargés plus tard
	local panneaux = monde:FindFirstChild("Panneaux")
	local function traduire(t)
		local v = t:IsA("TextLabel") and t:GetAttribute("Fr")
		if v then
			t.Text = v
		end
	end
	if panneaux then
		panneaux.DescendantAdded:Connect(traduire)
		for _, t in panneaux:GetDescendants() do
			traduire(t)
		end
	end
end

--------------------------------------------------------------------------------
-- Fluidité de cet appareil, mesurée une fois en pleine partie (voir Systemes/Mesures)
--------------------------------------------------------------------------------

task.delay(60, function()
	local images = 0
	local compte = RunService.Heartbeat:Connect(function()
		images += 1
	end)
	local debut = os.clock()
	task.wait(20)
	compte:Disconnect()
	versServeur:FireServer("fluidite", images / math.max(1, os.clock() - debut))
end)
