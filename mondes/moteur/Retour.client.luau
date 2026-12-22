--[[ Envie de revenir (client) : fenêtre « Bon retour », éclats du jour dessinés près du joueur. ]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local joueur = Players.LocalPlayer
local O = require(ReplicatedStorage:WaitForChild("MondeEcran"):WaitForChild("Outils")).pour(joueur)
local dire, creer, texte, arrondi = O.dire, O.creer, O.texte, O.arrondi

local ecran = O.ecran("Retour", 15)
local fenetre = O.fenetre(creer("Frame", {
	Name = "Fenetre",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.46),
	Size = UDim2.new(0.86, 0, 0, 240),
	BackgroundColor3 = O.FOND,
	BackgroundTransparency = 0.06,
	Visible = false,
	ZIndex = 30,
	Parent = ecran,
}, {
	arrondi(18),
	creer("UIStroke", { Color = O.OR, Thickness = 2 }),
	creer("UISizeConstraint", { MaxSize = Vector2.new(520, 240) }),
}))
local titre = texte({
	Name = "Titre",
	Position = UDim2.fromOffset(20, 14),
	Size = UDim2.new(1, -40, 0, 30),
	TextColor3 = O.OR,
	Text = "",
	ZIndex = 31,
	Parent = fenetre,
}, 24)
local corps = texte({
	Name = "Lignes",
	Position = UDim2.fromOffset(20, 52),
	Size = UDim2.new(1, -40, 0, 124),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextWrapped = true,
	Text = "",
	ZIndex = 31,
	Parent = fenetre,
}, 18)

local function noyau(nom)
	local gui = joueur:FindFirstChildOfClass("PlayerGui")
	local fenetres = gui and gui:FindFirstChild("FenetresNoyau")
	return fenetres and fenetres:FindFirstChild(nom)
end

local function fermer()
	fenetre.Visible = false
end
O.bouton({
	Name = "Continuer",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -14),
	Size = UDim2.fromOffset(190, 42),
	BackgroundColor3 = O.OR,
	Text = dire("C'est parti !", "Let's go!"),
	ZIndex = 31,
	Parent = fenetre,
}, function()
	fermer()
	local cadeau = noyau("OuvrirCadeau") -- le cadeau du jour s'ouvre ensuite, s'il est prêt
	if cadeau then
		cadeau:Fire()
	end
end)
O.declarerPanneau("retour", fermer)

local function accueillir(m)
	O.fermerAutres("retour")
	local ranger = noyau("RangerCadeau")
	if ranger then
		ranger:Fire()
	end
	titre.Text = dire(`Bon retour, {m.nom} !`, `Welcome back, {m.nom}!`)
	local lignes = {}
	for k, l in m.lignes do
		lignes[k] = dire(l.fr, l.en)
	end
	corps.Text = table.concat(lignes, "\n")
	fenetre.Visible = true
	O.son("rare")
end

--------------------------------------------------------------------------------
-- Éclats du jour
--------------------------------------------------------------------------------

local DORE = Color3.fromRGB(255, 206, 92)
local eclats = {} -- [k] = { point, piece? }

local function effacer(k)
	if eclats[k] then
		if eclats[k].piece then
			eclats[k].piece:Destroy()
		end
		eclats[k] = nil
	end
end

local RECEPTION = {
	retour = accueillir,
	eclats_jour = function(m)
		for k in table.clone(eclats) do
			effacer(k)
		end
		for k, point in m.points do
			if not m.pris[tostring(k)] then
				eclats[k] = { point = point }
			end
		end
	end,
	eclat_jour = function(m)
		effacer(m.k)
		O.son("bien")
	end,
}
ReplicatedStorage:WaitForChild("MondeMessages"):WaitForChild("VersJoueur").OnClientEvent:Connect(function(m)
	local f = RECEPTION[m.type]
	if f then
		f(m)
	end
end)

local temps = 0
RunService.RenderStepped:Connect(function(dt)
	temps += dt
	local racine = next(eclats) and joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
	if not racine then
		return
	end
	for _, e in eclats do
		local loin = (e.point - racine.CFrame.Position).Magnitude
		if loin < 420 and not e.piece then
			e.piece = creer("Part", {
				Name = "EclatDuJour",
				Anchored = true,
				CanCollide = false,
				CanTouch = false,
				CanQuery = false,
				CastShadow = false,
				Material = Enum.Material.Neon,
				Color = DORE,
				Size = Vector3.new(1.6, 3, 1.6),
				CFrame = CFrame.new(e.point),
				Parent = workspace,
			}, {
				creer("PointLight", { Color = DORE, Range = 20, Brightness = 1.8 }),
				creer("ParticleEmitter", {
					Texture = "rbxasset://textures/particles/sparkles_main.dds",
					Color = ColorSequence.new(DORE),
					Size = NumberSequence.new(0.6, 0),
					LightEmission = 1,
					Lifetime = NumberRange.new(1.5, 3),
					Speed = NumberRange.new(2, 5),
					SpreadAngle = Vector2.new(20, 20),
					Rate = 8,
				}),
			})
		elseif loin > 460 and e.piece then
			e.piece:Destroy()
			e.piece = nil
		end
		if e.piece then
			e.piece.CFrame = CFrame.new(e.point + Vector3.new(0, math.sin(temps * 2 + e.point.X) * 0.5, 0))
				* CFrame.Angles(0.35, temps * 2, 0)
		end
	end
end)
