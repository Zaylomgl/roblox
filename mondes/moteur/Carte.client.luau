--[[
	Carte, boussole, mode photo et aide (client). La carte est calculée à la construction
	(module Carte) : ici, des bandes de couleur, des repères et la flèche du joueur.
]]

local CaptureService = game:GetService("CaptureService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local joueur = Players.LocalPlayer
local dossier = ReplicatedStorage:WaitForChild("MondeEcran")
local messages = ReplicatedStorage:WaitForChild("MondeMessages")
local versServeur = messages:WaitForChild("VersServeur")
local O = require(dossier:WaitForChild("Outils")).pour(joueur)
local Donnees = require(dossier:WaitForChild("Carte"))
local dire, creer, texte, arrondi = O.dire, O.creer, O.texte, O.arrondi

local ecran = O.ecran("Carte", 10)
local etat = nil

local function racine()
	local perso = joueur.Character
	return perso and perso:FindFirstChild("HumanoidRootPart")
end

local function versCarte(x, z)
	return math.clamp(x / Donnees.taille + 0.5, 0.01, 0.99), math.clamp(z / Donnees.taille + 0.5, 0.01, 0.99)
end

--------------------------------------------------------------------------------
-- Carte
--------------------------------------------------------------------------------

local panneau = O.fenetre(creer("Frame", {
	Name = "Panneau",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.9, 0.9),
	BackgroundColor3 = O.FOND,
	Visible = false,
	ZIndex = 10,
	Parent = ecran,
}, {
	arrondi(18),
	creer("UIAspectRatioConstraint", { AspectRatio = 0.92 }),
	creer("UISizeConstraint", { MaxSize = Vector2.new(620, 674) }),
}))
local titreCarte = texte({
	Name = "Titre",
	Position = UDim2.fromOffset(16, 8),
	Size = UDim2.new(1, -190, 0, 32),
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = dire("🗺️ Carte", "🗺️ Map"),
	Parent = panneau,
}, 24)
local fond = creer("Frame", {
	Name = "Fond",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -12),
	Size = UDim2.new(1, -24, 1, -60),
	BackgroundColor3 = Color3.fromRGB(40, 80, 104),
	ClipsDescendants = true,
	Parent = panneau,
}, { arrondi(10) })
local fleche = texte({
	Name = "Moi",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Size = UDim2.fromOffset(30, 30),
	Text = "▲",
	TextColor3 = O.BLANC,
	TextStrokeTransparency = 0,
	ZIndex = 8,
	Parent = fond,
}, 28)
local epingles = creer("Frame", {
	Name = "Epingles",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	ZIndex = 5,
	Parent = fond,
})

local cadreCarte = {
	rapport = panneau.UIAspectRatioConstraint,
	limite = panneau.UISizeConstraint,
}
local COTE = 550 -- côté de la carte à l'écran, en pixels (à peu près) : sert à écarter les épingles
O.format(function(petit, v)
	-- téléphone couché : la carte prend toute la hauteur, titre et boutons passent à droite
	panneau.Size = if petit then UDim2.fromScale(0.98, 0.98) else UDim2.fromScale(0.9, 0.9)
	cadreCarte.rapport.AspectRatio = if petit then 1.42 else 0.92
	cadreCarte.limite.MaxSize = if petit then Vector2.new(900, 640) else Vector2.new(620, 674)
	fond.AnchorPoint = if petit then Vector2.new(0, 0.5) else Vector2.new(0.5, 1)
	fond.Position = if petit then UDim2.new(0, 8, 0.5, 0) else UDim2.new(0.5, 0, 1, -12)
	fond.Size = if petit then UDim2.new(0.7, -10, 1, -16) else UDim2.new(1, -24, 1, -60)
	COTE = if petit then (v.Y - 58) * 0.95 else math.min(550, v.Y * 0.75)
end)

-- Écarte les épingles trop proches pour que chacune reste visible et facile à toucher.
local function ecarter(points, mini)
	for _ = 1, 30 do
		local bouge = false
		for i, a in points do
			for j = i + 1, #points do
				local b = points[j]
				local dx, dy = b.x - a.x, b.y - a.y
				local d = math.sqrt(dx * dx + dy * dy)
				if d < mini then
					bouge = true
					if d < 1e-4 then
						dx, dy, d = 1e-4, 0, 1e-4
					end
					local k = (mini - d) / 2 / d
					a.x, a.y, b.x, b.y = a.x - dx * k, a.y - dy * k, b.x + dx * k, b.y + dy * k
				end
			end
			a.x, a.y = math.clamp(a.x, 0.05, 0.95), math.clamp(a.y, 0.05, 0.93)
		end
		if not bouge then
			break
		end
	end
end

local BANDES = 4
local dessinee = false
local function dessinerFond()
	dessinee = true
	local lignes = Donnees.lignes
	local colonnes = #lignes[1] / 6
	local pas = (colonnes - 1) / BANDES
	for i, ligne in lignes do
		local function couleur(j)
			local d = j * 6
			return Color3.fromRGB(
				tonumber(string.sub(ligne, d + 1, d + 2), 16),
				tonumber(string.sub(ligne, d + 3, d + 4), 16),
				tonumber(string.sub(ligne, d + 5, d + 6), 16)
			)
		end
		for b = 0, BANDES - 1 do
			local points = {}
			for k = 0, pas do
				points[k + 1] = ColorSequenceKeypoint.new(k / pas, couleur(b * pas + k))
			end
			creer("Frame", {
				Name = "Bande",
				BorderSizePixel = 0,
				BackgroundColor3 = O.BLANC,
				Position = UDim2.fromScale(b / BANDES, (i - 1) / #lignes),
				Size = UDim2.new(1 / BANDES, 1, 1 / #lignes, 1),
				Parent = fond,
			}, { creer("UIGradient", { Color = ColorSequence.new(points) }) })
		end
		if i % 12 == 0 then
			task.wait()
		end
	end
end

local function fermer()
	panneau.Visible = false
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panneau) then
		GuiService.SelectedObject = nil
	end
end
O.declarerPanneau("carte", fermer)

local function epingler()
	epingles:ClearAllChildren()
	if not etat then
		return nil
	end
	local premier = nil
	local points = {}
	for _, l in etat.lieux do
		local p = Donnees.lieux[l.cle]
		if p then
			local x, y = versCarte(p.x, p.z)
			table.insert(points, { l = l, x = x, y = y })
		end
	end
	ecarter(points, 40 / COTE)
	for _, q in points do
		local l, x, y = q.l, q.x, q.y
		do
			local b = creer("TextButton", {
				Name = l.cle,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(x, y),
				Size = UDim2.fromOffset(30, 30),
				BackgroundColor3 = if l.trouve then O.VERT else O.FOND,
				Text = if l.trouve then "📍" else "?",
				TextColor3 = O.BLANC,
				TextScaled = true,
				Font = O.POLICE,
				AutoButtonColor = l.trouve,
				ZIndex = 6,
				Parent = epingles,
			}, { arrondi(15) })
			if l.trouve then
				texte({
					Name = "Nom",
					AnchorPoint = Vector2.new(if x > 0.8 then 1 elseif x < 0.2 then 0 else 0.5, 0),
					Position = UDim2.new(if x > 0.8 then 1 elseif x < 0.2 then 0 else 0.5, 0, 1, 0),
					Size = UDim2.fromOffset(130, 16),
					Text = dire(l.fr, l.en),
					TextStrokeTransparency = 0.2,
					ZIndex = 6,
					Parent = b,
				}, 14)
				b.Activated:Connect(function()
					fermer()
					versServeur:FireServer("voyager", l.cle)
				end)
				premier = premier or b
			end
		end
	end
	for cle, r in O.reperes do
		local x, y = versCarte(r.point.X, r.point.Z)
		texte({
			Name = "Repere_" .. cle,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromOffset(26, 26),
			Text = "⭐",
			ZIndex = 7,
			Parent = epingles,
		}, 24)
	end
	return premier
end

O.format(function() -- l'écran a changé de taille : les épingles se placent autrement
	if panneau.Visible then
		epingler()
	end
end)

local function basculer()
	if panneau.Visible then
		return fermer()
	end
	O.fermerAutres("carte")
	panneau.Visible = true
	if not dessinee then
		task.spawn(dessinerFond)
	end
	O.viser(epingler())
end

local boutonListe = O.bouton({
	Name = "Liste",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -60, 0, 7),
	Size = UDim2.fromOffset(104, 36),
	BackgroundColor3 = O.FOND_CLAIR,
	TextColor3 = O.BLANC,
	Text = dire("☰ Liste", "☰ List"),
	Parent = panneau,
}, function()
	fermer()
	if O.ouvrirLieux then
		O.ouvrirLieux()
	end
end)
O.bouton({
	Name = "Fermer",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 7),
	Size = UDim2.fromOffset(42, 36),
	BackgroundColor3 = O.ROUGE,
	TextColor3 = O.BLANC,
	Text = "X",
	Parent = panneau,
}, fermer)
O.format(function(petit)
	titreCarte.Position = if petit then UDim2.new(0.7, 8, 0, 60) else UDim2.fromOffset(16, 8)
	titreCarte.Size = if petit then UDim2.new(0.3, -18, 0, 32) else UDim2.new(1, -190, 0, 32)
	boutonListe.Position = if petit then UDim2.new(1, -10, 0, 104) else UDim2.new(1, -60, 0, 7)
end)
O.boutonColonne("Carte", "🗺️", 2, basculer, "M")
O.raccourci({ Enum.KeyCode.M, Enum.KeyCode.DPadLeft }, basculer)

--------------------------------------------------------------------------------
-- Boussole : une bande qui tourne avec la caméra, avec les repères du moment
--------------------------------------------------------------------------------

local LARGE, CHAMP = 300, math.rad(120)
local boussole = creer("Frame", {
	Name = "Boussole",
	Size = UDim2.fromOffset(LARGE, 22),
	LayoutOrder = 1,
	BackgroundColor3 = O.FOND,
	BackgroundTransparency = 0.5,
	ClipsDescendants = true,
	Visible = false,
	Parent = O.haut(),
}, { arrondi(8) })
creer("Frame", {
	Name = "Milieu",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.new(0, 2, 1, 0),
	BackgroundColor3 = O.OR,
	BorderSizePixel = 0,
	Parent = boussole,
})
local function marque(nom, t, couleur, taille)
	return texte({
		Name = nom,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(28, 20),
		Text = t,
		TextColor3 = couleur,
		Visible = false,
		Parent = boussole,
	}, taille)
end
local vents = {}
for k, nom in
	if O.fr then { "N", "NE", "E", "SE", "S", "SO", "O", "NO" } else { "N", "NE", "E", "SE", "S", "SW", "W", "NW" }
do
	vents[k] = marque(
		nom,
		nom,
		if k == 1 then O.ROUGE elseif k % 2 == 1 then O.BLANC else O.GRIS,
		if k % 2 == 1 then 17 else 13
	)
end
local etoiles = {}
local coeurs = {} -- [UserId] = marque d'un coéquipier

-- Place une marque selon son cap (0 = nord, sens des aiguilles d'une montre).
local function placer(m, cap, regard)
	local ecart = (cap - regard + math.pi) % (2 * math.pi) - math.pi
	m.Visible = math.abs(ecart) < CHAMP / 2
	m.Position = UDim2.fromScale(0.5 + ecart / CHAMP, 0.5)
end

--------------------------------------------------------------------------------
-- Mode photo
--------------------------------------------------------------------------------

local FILTRES = {
	{ "Naturel", "Natural", 0, 0, 0, { 255, 255, 255 } },
	{ "Chaud", "Warm", 0.02, 0.08, 0.15, { 255, 232, 204 } },
	{ "Froid", "Cold", 0, 0.08, -0.05, { 212, 228, 255 } },
	{ "Vif", "Vivid", 0.02, 0.18, 0.4, { 255, 255, 255 } },
	{ "Noir et blanc", "Black & white", 0, 0.2, -1, { 255, 255, 255 } },
	{ "Ancien", "Vintage", 0.03, -0.05, -0.45, { 255, 226, 180 } },
}
local photo = nil
local filtre = 1
local couleurPhoto = creer("ColorCorrectionEffect", { Name = "Photo", Enabled = false, Parent = Lighting })
local flou = creer("DepthOfFieldEffect", {
	Name = "Photo",
	Enabled = false,
	FarIntensity = 0.5,
	NearIntensity = 0,
	InFocusRadius = 24,
	FocusDistance = 14,
	Parent = Lighting,
})
local ecranPhoto = O.ecran("Photo", 20)
ecranPhoto.Enabled = false
local barre = creer("Frame", {
	Name = "Barre",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -14),
	Size = UDim2.fromOffset(388, 48),
	BackgroundTransparency = 1,
	Parent = ecranPhoto,
}, {
	creer("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
local nomFiltre = texte({
	Name = "Filtre",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -66),
	Size = UDim2.fromOffset(260, 22),
	TextStrokeTransparency = 0.4,
	Text = "",
	Parent = ecranPhoto,
}, 17)

local function appliquerFiltre()
	local f = FILTRES[filtre]
	couleurPhoto.Brightness, couleurPhoto.Contrast, couleurPhoto.Saturation = f[3], f[4], f[5]
	couleurPhoto.TintColor = Color3.fromRGB(f[6][1], f[6][2], f[6][3])
	nomFiltre.Text = dire(f[1], f[2])
end

local function quitterPhoto()
	if not photo then
		return
	end
	for _, g in photo.masques do
		g.Enabled = true
	end
	workspace.CurrentCamera.FieldOfView = photo.champ
	photo, O.photo = nil, false
	ecranPhoto.Enabled, couleurPhoto.Enabled, flou.Enabled = false, false, false
end

local function entrerPhoto()
	if photo then
		return quitterPhoto()
	end
	O.fermerAutres(nil)
	O.photo = true
	photo = { masques = {}, champ = workspace.CurrentCamera.FieldOfView }
	for _, g in joueur.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g ~= ecranPhoto and g.Enabled then
			g.Enabled = false
			table.insert(photo.masques, g)
		end
	end
	ecranPhoto.Enabled, couleurPhoto.Enabled = true, true
	appliquerFiltre()
end

local function boutonPhoto(nom, symbole, ordre, f)
	O.bouton({
		Name = nom,
		Size = UDim2.fromOffset(56, 48),
		BackgroundColor3 = O.FOND_CLAIR,
		TextColor3 = O.BLANC,
		Text = symbole,
		LayoutOrder = ordre,
		Parent = barre,
	}, f)
end
local function zoomer(pas)
	return function()
		local c = workspace.CurrentCamera
		c.FieldOfView = math.clamp(c.FieldOfView + pas, 15, 95)
	end
end
boutonPhoto("Filtre", "🎨", 1, function()
	filtre = filtre % #FILTRES + 1
	appliquerFiltre()
end)
boutonPhoto("Flou", "💧", 2, function()
	flou.Enabled = not flou.Enabled
end)
boutonPhoto("Moins", "➖", 3, zoomer(8))
boutonPhoto("Declencher", "📸", 4, function()
	versServeur:FireServer("photo") -- défis photo : seuls le lieu et le moment comptent
	ecranPhoto.Enabled = false
	task.wait(0.1) -- une image sans aucun bouton
	local ok = pcall(function()
		CaptureService:CaptureScreenshot(function(image)
			ecranPhoto.Enabled = photo ~= nil
			-- Roblox demande lui-même l'accord du joueur avant d'enregistrer
			CaptureService:PromptSaveCapturesToGallery({ image }, function() end)
		end)
	end)
	if not ok then
		ecranPhoto.Enabled = photo ~= nil
	end
	task.delay(3, function() -- filet de sécurité si Roblox ne répond pas
		ecranPhoto.Enabled = photo ~= nil
	end)
end)
boutonPhoto("Plus", "➕", 5, zoomer(-8))
boutonPhoto("Quitter", "✖️", 6, quitterPhoto)
O.boutonColonne("Photo", "📷", 6, entrerPhoto, "P")
O.raccourci({ Enum.KeyCode.P }, entrerPhoto)

--------------------------------------------------------------------------------
-- Aide : touches du clavier et de la manette, dans les réglages
--------------------------------------------------------------------------------

-- Une colonne par appareil : seules les commandes utiles à celui du joueur sont montrées.
local DOIGT = {
	{ "Bouger", "Move", "Glisse ton pouce à gauche de l'écran", "Slide your thumb on the left side" },
	{ "Regarder", "Look around", "Glisse à droite de l'écran", "Slide on the right side" },
	{
		"Courir",
		"Run",
		"Bouton 🏃 : une fois pour courir, une fois pour marcher",
		"🏃 button: tap to run, tap to walk",
	},
	{
		"Agir sur un objet",
		"Use something",
		"Garde le doigt sur la bulle qui s'affiche",
		"Hold the bubble that appears",
	},
	{ "Voyager", "Travel", "Bouton 🗺️, puis un lieu 📍", "🗺️ button, then a place 📍" },
	{ "Planer", "Glide", "Saute une 2e fois en l'air, de haut", "Jump again in mid-air, high up" },
}
local TOUCHES = {
	{ "Agir sur un objet", "Use something", "E", "E", "X", "X" },
	{ "Courir", "Run", "Maj", "Shift", "clic du stick gauche", "left stick click" },
	{ "Carte", "Map", "M", "M", "croix gauche", "D-pad left" },
	{ "Améliorations", "Upgrades", "U", "U", "croix droite", "D-pad right" },
	{ "Carnet", "Journal", "J", "J", "croix haut", "D-pad up" },
	{ "Monture ou voiture", "Mount or car", "G", "G", "croix bas", "D-pad down" },
	{ "Action (lancer la ligne…)", "Action (cast the line…)", "F", "F", "X", "X" },
	{ "Mode photo", "Photo mode", "P", "P", "bouton 📷", "📷 button" },
	{ "Fermer une fenêtre", "Close a window", "Retour arrière", "Backspace", "B", "B" },
	{
		"Planer",
		"Glide",
		"Sauter une 2e fois en l'air, de haut",
		"Jump again in mid-air, high up",
		"sauter une 2e fois en l'air",
		"jump again in mid-air",
	},
}
O.onglet(10, "aide", "❔", "Commandes", "Controls", function(l)
	local appareil = O.appareil()
	for k, c in if appareil == "doigt" then DOIGT else TOUCHES do
		local n = if appareil == "manette" then 5 else 3
		l(k, { nom = "Aide" .. k, haut = dire(c[1], c[2]), bas = dire(c[n], c[n + 1]) })
	end
end)

--------------------------------------------------------------------------------
-- Messages et boucle
--------------------------------------------------------------------------------

messages:WaitForChild("VersJoueur").OnClientEvent:Connect(function(m)
	if m.type == "etat" then
		etat = O.fusion(m)
		boussole.Visible = true
		if panneau.Visible then
			epingler()
		end
	end
end)

local lent = 0
RunService.RenderStepped:Connect(function(dt)
	lent += dt
	if lent < 0.03 then
		return
	end
	lent = 0
	local r, camera = racine(), workspace.CurrentCamera
	if not r or not camera then
		return
	end
	local ici, vue = r.CFrame.Position, camera.CFrame.LookVector
	local regard = math.atan2(vue.X, -vue.Z)
	for k, m in vents do
		placer(m, (k - 1) * math.pi / 4, regard)
	end
	for cle, m in etoiles do
		if not O.reperes[cle] then
			m:Destroy()
			etoiles[cle] = nil
		end
	end
	-- coéquipiers : un cœur dans leur direction
	local membres = {}
	for _, j in etat and etat.ensemble and etat.ensemble.joueurs or {} do
		local autre = j.equipe and Players:GetPlayerByUserId(j.id)
		local perso = autre and autre.Character
		local a = perso and perso:FindFirstChild("HumanoidRootPart")
		if a then
			membres[j.id] = a.CFrame.Position
		end
	end
	for id, m in coeurs do
		if not membres[id] then
			m:Destroy()
			coeurs[id] = nil
		end
	end
	for id, la in membres do
		coeurs[id] = coeurs[id] or marque("Equipier", "💙", O.BLEU, 15)
		placer(coeurs[id], math.atan2(la.X - ici.X, -(la.Z - ici.Z)), regard)
	end
	for cle, repere in O.reperes do
		etoiles[cle] = etoiles[cle] or marque("Repere", "⭐", O.OR, 16)
		placer(etoiles[cle], math.atan2(repere.point.X - ici.X, -(repere.point.Z - ici.Z)), regard)
	end
	if panneau.Visible then
		local x, y = versCarte(ici.X, ici.Z)
		fleche.Position = UDim2.fromScale(x, y)
		fleche.Rotation = math.deg(math.atan2(r.CFrame.LookVector.X, -r.CFrame.LookVector.Z))
	end
end)
