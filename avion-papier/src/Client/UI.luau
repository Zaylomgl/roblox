--[[
	Petite boîte à outils d'interface : un seul ScreenGui mis à l'échelle de
	l'écran (conçu pour 720 px de haut), des boutons, des panneaux, des messages.
	Les cibles tactiles font au moins 72 px de conception, soit 44 px réels à
	la plus petite échelle.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local UI = {}

local function rgb(hex: number): Color3
	return Color3.fromRGB(bit32.rshift(hex, 16), bit32.band(bit32.rshift(hex, 8), 255), bit32.band(hex, 255))
end
UI.rgb = rgb

UI.C = {
	fond = rgb(0x1B2040),
	panneau = rgb(0x283060),
	carte = rgb(0x343E7A),
	blanc = rgb(0xFFFFFF),
	gris = rgb(0xB8C0E0),
	sombre = rgb(0x12152C),
	vert = rgb(0x3FCB62),
	rouge = rgb(0xF2553C),
	jaune = rgb(0xFFC83C),
	bleu = rgb(0x3C8AF2),
	violet = rgb(0xA05CF2),
	rose = rgb(0xFF6BA8),
}
UI.POLICE = Enum.Font.FredokaOne

local joueur = Players.LocalPlayer
local ecran: ScreenGui
local racine: Frame
local echelle: UIScale
local pile: Frame -- messages

function UI.creer(classe: string, proprietes: { [string]: any }?, enfants: { Instance }?): any
	local objet = Instance.new(classe)
	for cle, valeur in proprietes or {} do
		if cle ~= "Parent" then
			(objet :: any)[cle] = valeur
		end
	end
	for _, enfant in enfants or {} do
		enfant.Parent = objet
	end
	if proprietes and proprietes.Parent then
		objet.Parent = proprietes.Parent
	end
	return objet
end

function UI.coin(parent: Instance, rayon: number?)
	return UI.creer("UICorner", { CornerRadius = UDim.new(0, rayon or 14), Parent = parent })
end

function UI.trait(parent: Instance, epaisseur: number?, couleur: Color3?)
	return UI.creer("UIStroke", {
		Thickness = epaisseur or 3,
		Color = couleur or UI.C.sombre,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

function UI.cadre(proprietes): Frame
	local p = table.clone(proprietes)
	local rayon = p.Rayon
	local trait = p.Trait
	p.Rayon = nil
	p.Trait = nil
	p.BorderSizePixel = 0
	p.BackgroundColor3 = p.BackgroundColor3 or UI.C.panneau
	local cadre = UI.creer("Frame", p)
	if rayon ~= 0 then
		UI.coin(cadre, rayon)
	end
	if trait ~= false then
		UI.trait(cadre, 3, if typeof(trait) == "Color3" then trait else nil)
	end
	return cadre
end

function UI.texte(proprietes): TextLabel
	local p = table.clone(proprietes)
	local contour = p.Contour
	p.Contour = nil
	p.BackgroundTransparency = p.BackgroundTransparency or 1
	p.Font = p.Font or UI.POLICE
	p.TextColor3 = p.TextColor3 or UI.C.blanc
	p.TextSize = p.TextSize or 22
	if p.TextScaled == nil and p.Ajuste then
		p.TextScaled = true
	end
	p.Ajuste = nil
	local texte = UI.creer("TextLabel", p)
	if contour ~= false then
		UI.creer("UIStroke", { Thickness = 2.5, Color = UI.C.sombre, Parent = texte })
	end
	if texte.TextScaled then
		UI.creer("UITextSizeConstraint", { MaxTextSize = p.TextSize or 22, MinTextSize = 14, Parent = texte })
	end
	return texte
end

-- Bouton avec un petit rebond à l'appui. proprietes.Action est appelée au clic.
function UI.bouton(proprietes): TextButton
	local p = table.clone(proprietes)
	local action = p.Action
	local rayon = p.Rayon
	p.Action = nil
	p.Rayon = nil
	p.BorderSizePixel = 0
	p.AutoButtonColor = false
	p.Font = p.Font or UI.POLICE
	p.TextColor3 = p.TextColor3 or UI.C.blanc
	p.TextSize = p.TextSize or 24
	p.BackgroundColor3 = p.BackgroundColor3 or UI.C.vert
	p.TextScaled = true
	local bouton = UI.creer("TextButton", p)
	UI.coin(bouton, rayon or 14)
	UI.trait(bouton, 3)
	-- Un seul UIStroke par objet (le contour du bouton) : le texte prend le contour classique.
	bouton.TextStrokeTransparency = 0
	bouton.TextStrokeColor3 = UI.C.sombre
	UI.creer("UITextSizeConstraint", { MaxTextSize = p.TextSize or 24, MinTextSize = 12, Parent = bouton })
	UI.creer("UIPadding", {
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 4),
		Parent = bouton,
	})
	local taille = UI.creer("UIScale", { Parent = bouton })
	bouton.MouseButton1Down:Connect(function()
		TweenService:Create(taille, TweenInfo.new(0.06), { Scale = 0.93 }):Play()
	end)
	local function relacher()
		TweenService:Create(taille, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			:Play()
	end
	bouton.MouseButton1Up:Connect(relacher)
	bouton.MouseLeave:Connect(relacher)
	if action then
		bouton.Activated:Connect(function()
			if bouton.Active then
				action(bouton)
			end
		end)
	end
	return bouton
end

function UI.activer(bouton: TextButton, actif: boolean, couleur: Color3?)
	bouton.Active = actif
	bouton.BackgroundColor3 = if actif then (couleur or UI.C.vert) else rgb(0x5A6080)
	bouton.TextTransparency = if actif then 0 else 0.35
end

-- Les éléments du haut de l'écran passent sous la barre de Roblox, quelle que soit
-- l'échelle : leur hauteur est recalculée à chaque changement de taille d'écran.
local GuiService = game:GetService("GuiService")
local ancres: { [GuiObject]: number } = {}
local hautActuel = 66

function UI.haut(): number
	return hautActuel
end

function UI.ancrerHaut(objet: GuiObject, decalage: number?)
	ancres[objet] = decalage or 0
	local p = objet.Position
	objet.Position = UDim2.new(p.X.Scale, p.X.Offset, 0, hautActuel + (decalage or 0))
end

function UI.demarrer(): Frame
	ecran = UI.creer("ScreenGui", {
		Name = "Interface",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 5,
		Parent = joueur:WaitForChild("PlayerGui"),
	})
	racine =
		UI.creer("Frame", { Name = "Racine", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = ecran })
	echelle = UI.creer("UIScale", { Parent = racine })
	local camera = workspace.CurrentCamera
	local function ajuster()
		local h = camera.ViewportSize.Y
		local e = math.clamp(h / 720, 0.62, 1.5)
		echelle.Scale = e
		-- La racine garde une taille de conception : largeur = largeur réelle / échelle
		racine.Size = UDim2.fromOffset(camera.ViewportSize.X / e, camera.ViewportSize.Y / e)
		local barre = GuiService.TopbarInset.Height
		if barre <= 0 then
			barre = 58
		end
		hautActuel = math.max(66, (barre + 8) / e)
		for objet, decalage in ancres do
			if objet.Parent then
				local p = objet.Position
				objet.Position = UDim2.new(p.X.Scale, p.X.Offset, 0, hautActuel + decalage)
			else
				ancres[objet] = nil
			end
		end
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(ajuster)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(ajuster)
	ajuster()
	pile = UI.creer("Frame", {
		Name = "Messages",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 150),
		Size = UDim2.fromOffset(520, 300),
		ZIndex = 50,
		Parent = racine,
	})
	UI.ancrerHaut(pile, 84)
	UI.creer("UIListLayout", {
		Padding = UDim.new(0, 6),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = pile,
	})
	return racine
end

function UI.racine(): Frame
	return racine
end

function UI.echelle(): number
	return echelle.Scale
end

local compteur = 0
function UI.message(texte: string, couleur: Color3?, duree: number?)
	compteur += 1
	local bulle = UI.cadre({
		BackgroundColor3 = couleur or UI.C.panneau,
		Size = UDim2.fromOffset(480, 44),
		LayoutOrder = compteur,
		Parent = pile,
	})
	UI.texte({
		Text = texte,
		Size = UDim2.new(1, -20, 1, -8),
		Position = UDim2.fromOffset(10, 4),
		Ajuste = true,
		TextSize = 22,
		Parent = bulle,
	})
	local taille = UI.creer("UIScale", { Scale = 0.6, Parent = bulle })
	TweenService:Create(taille, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	task.delay(duree or 3, function()
		local sortie = TweenService:Create(taille, TweenInfo.new(0.2), { Scale = 0 })
		sortie:Play()
		sortie.Completed:Wait()
		bulle:Destroy()
	end)
end

-- Panneau modal avec titre et croix. Rend (panneau, contenu). Un seul ouvert à la fois.
local ouvert: Frame? = nil
local nomOuvert: string? = nil

-- Le tableau des joueurs de Roblox occupe le coin en haut à droite et prend les clics :
-- il est masqué tant qu'un panneau est ouvert (constaté dans Studio le 27/12/2026 : il
-- recouvrait le bouton de fermeture).
local function tableauDesJoueurs(visible: boolean)
	pcall(function()
		game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, visible)
	end)
end

function UI.fermer()
	if ouvert then
		ouvert:Destroy()
		ouvert = nil
		nomOuvert = nil
		tableauDesJoueurs(true)
	end
end

function UI.panneauOuvert(): string?
	return nomOuvert
end

function UI.panneau(nom: string, titre: string, couleur: Color3?, largeur: number?, hauteur: number?): (Frame, Frame)
	local memePanneau = nomOuvert == nom
	UI.fermer()
	local voile = UI.creer("TextButton", {
		Name = "Panneau_" .. nom,
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = UI.C.sombre,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 20,
		Parent = racine,
	})
	local l, h = largeur or 660, hauteur or 500
	local panneau = UI.cadre({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromOffset(l, h),
		BackgroundColor3 = UI.C.fond,
		ZIndex = 21,
		Parent = voile,
	})
	-- Un clic sur le panneau ne traverse pas ; un clic à côté ferme.
	panneau.Active = true
	voile.Activated:Connect(function()
		if ouvert == voile then
			UI.fermer()
		end
	end)
	tableauDesJoueurs(false)
	UI.creer("UISizeConstraint", { MaxSize = Vector2.new(l, h), Parent = panneau })
	local bandeau = UI.cadre({
		BackgroundColor3 = couleur or UI.C.bleu,
		Size = UDim2.new(1, 0, 0, 58),
		ZIndex = 22,
		Parent = panneau,
	})
	UI.texte({
		Text = titre,
		Size = UDim2.new(1, -90, 1, 0),
		Position = UDim2.fromOffset(18, 0),
		TextSize = 30,
		TextXAlignment = Enum.TextXAlignment.Left,
		Ajuste = true,
		ZIndex = 23,
		Parent = bandeau,
	})
	UI.bouton({
		Text = "X",
		BackgroundColor3 = UI.C.rouge,
		Size = UDim2.fromOffset(72, 72),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 10, 0, -12),
		TextSize = 30,
		ZIndex = 24,
		Parent = panneau,
		Action = UI.fermer,
	})
	local contenu = UI.creer("Frame", {
		Name = "Contenu",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, 70),
		Size = UDim2.new(1, -28, 1, -84),
		ZIndex = 22,
		Parent = panneau,
	})
	if not memePanneau then
		-- pas d'animation quand le même panneau se redessine après un message du serveur
		local taille = UI.creer("UIScale", { Scale = 0.7, Parent = panneau })
		TweenService:Create(taille, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			:Play()
	end
	-- Sur un écran étroit, le panneau se réduit pour tenir dans la largeur.
	local dispo = racine.AbsoluteSize.X / echelle.Scale
	if dispo < l + 24 then
		UI.creer("UIScale", { Scale = (dispo - 24) / l, Parent = voile }).Name = "Etroit"
	end
	ouvert = voile
	nomOuvert = nom
	return panneau, contenu
end

-- Liste défilante verticale ou grille.
function UI.liste(parent: Instance, grille: Vector2?, espace: number?): ScrollingFrame
	local liste = UI.creer("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = UI.C.gris,
		ZIndex = 22,
		Parent = parent,
	})
	if grille then
		UI.creer("UIGridLayout", {
			CellSize = UDim2.fromOffset(grille.X, grille.Y),
			CellPadding = UDim2.fromOffset(espace or 10, espace or 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = liste,
		})
	else
		UI.creer(
			"UIListLayout",
			{ Padding = UDim.new(0, espace or 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = liste }
		)
	end
	UI.creer("UIPadding", {
		PaddingTop = UDim.new(0, 4),
		PaddingLeft = UDim.new(0, 4),
		PaddingRight = UDim.new(0, 12),
		PaddingBottom = UDim.new(0, 8),
		Parent = liste,
	})
	return liste
end

return UI
