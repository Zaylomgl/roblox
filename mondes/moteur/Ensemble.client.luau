--[[
	Jouer ensemble (client) : onglet « Ensemble » du carnet (amis, invitation, gestes, feux
	d'artifice, codes cadeaux), onglet « Statistiques », et ajustement automatique de la finesse
	du décor quand l'appareil peine.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")

local joueur = Players.LocalPlayer
local messages = ReplicatedStorage:WaitForChild("MondeMessages")
local versServeur = messages:WaitForChild("VersServeur")
local O = require(ReplicatedStorage:WaitForChild("MondeEcran"):WaitForChild("Outils")).pour(joueur)
local dire, creer, texte, arrondi = O.dire, O.creer, O.texte, O.arrondi

local ecran = O.ecran("Ensemble", 4)
local etat, carnet = nil, nil

--------------------------------------------------------------------------------
-- Code cadeau : une petite fenêtre à part, que les mises à jour ne redessinent pas
--------------------------------------------------------------------------------

local fenetre = creer("Frame", {
	Name = "Code",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.4),
	Size = UDim2.new(0.8, 0, 0, 150),
	BackgroundColor3 = O.FOND,
	Visible = false,
	ZIndex = 30,
	Parent = ecran,
}, { arrondi(16), creer("UISizeConstraint", { MaxSize = Vector2.new(380, 150) }) })
texte({
	Position = UDim2.fromOffset(16, 10),
	Size = UDim2.new(1, -32, 0, 24),
	Text = dire("🎟️ Code cadeau", "🎟️ Gift code"),
	ZIndex = 31,
	Parent = fenetre,
}, 19)
local champ = creer("TextBox", {
	Name = "Champ",
	Position = UDim2.fromOffset(16, 42),
	Size = UDim2.new(1, -32, 0, 40),
	BackgroundColor3 = O.FOND_CLAIR,
	TextColor3 = O.BLANC,
	PlaceholderText = dire("Écris ton code ici", "Type your code here"),
	PlaceholderColor3 = O.GRIS,
	Font = O.POLICE,
	TextSize = 20,
	Text = "",
	ClearTextOnFocus = false,
	ZIndex = 31,
	Parent = fenetre,
}, { arrondi(10) })
local function fermerCode()
	fenetre.Visible = false
end
local function valider()
	if #champ.Text > 0 then
		versServeur:FireServer("code", string.sub(champ.Text, 1, 40))
		champ.Text = ""
		fermerCode()
	end
end
O.bouton({
	Name = "Valider",
	Position = UDim2.new(0, 16, 1, -54),
	Size = UDim2.new(0.5, -22, 0, 42),
	BackgroundColor3 = O.VERT,
	Text = dire("Valider", "Redeem"),
	ZIndex = 31,
	Parent = fenetre,
}, valider)
O.bouton({
	Name = "Annuler",
	Position = UDim2.new(0.5, 6, 1, -54),
	Size = UDim2.new(0.5, -22, 0, 42),
	BackgroundColor3 = O.FOND_CLAIR,
	TextColor3 = O.BLANC,
	Text = dire("Annuler", "Cancel"),
	ZIndex = 31,
	Parent = fenetre,
}, fermerCode)
O.declarerPanneau("code", fermerCode)

--------------------------------------------------------------------------------
-- Gestes : ceux que Roblox fournit à tous les personnages
--------------------------------------------------------------------------------

local GESTES = {
	{ "wave", "👋", "Saluer", "Wave" },
	{ "cheer", "🎉", "Applaudir", "Cheer" },
	{ "dance", "💃", "Danser", "Dance" },
	{ "dance2", "🕺", "Danser autrement", "Another dance" },
	{ "laugh", "😂", "Rire", "Laugh" },
	{ "point", "👉", "Montrer du doigt", "Point" },
	{ "assis", "🪑", "S'asseoir par terre", "Sit down" },
}

local function geste(nom)
	local perso = joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	if not h or perso:GetAttribute("Monture") then
		return
	end
	if nom == "assis" then
		h.Sit = true
		return
	end
	-- le script « Animate » de Roblox, présent dans chaque personnage, sait jouer ces gestes
	local animer = perso:FindFirstChild("Animate")
	local jouer = animer and animer:FindFirstChild("PlayEmote")
	if jouer and jouer:IsA("BindableFunction") then
		pcall(jouer.Invoke, jouer, nom)
	end
end

local function inviter()
	task.spawn(function()
		local ok, permis = pcall(SocialService.CanSendGameInviteAsync, SocialService, joueur)
		if ok and permis then
			pcall(SocialService.PromptGameInvite, SocialService, joueur)
		else
			O.noterIci("Roblox ne permet pas d'inviter ici", "Roblox doesn't allow invites here", "mal")
		end
	end)
end

O.onglet(5, "ensemble", "👥", "Ensemble", "Together", function(l)
	local e = etat and etat.ensemble
	l(1, {
		nom = "Inviter",
		haut = dire("Inviter des amis", "Invite friends"),
		bas = dire("+10 % de gains par ami présent", "+10% earnings per friend here"),
		action = dire("Inviter", "Invite"),
		f = inviter,
	})
	l(2, {
		nom = "SaisirCode",
		haut = dire("Code cadeau", "Gift code"),
		bas = dire("Annoncés sur la page du jeu", "Announced on the game page"),
		action = "🎟️",
		f = function()
			O.fermerAutres("code")
			fenetre.Visible = true
			O.viser(champ)
		end,
	})
	l(3, {
		nom = "Fusee",
		haut = dire("Feu d'artifice", "Firework"),
		bas = dire("Tout le monde le voit", "Everyone can see it"),
		action = "🎆 " .. tostring(e and e.fusee or 0),
		f = function()
			versServeur:FireServer("fusee")
		end,
	})
	for k, j in e and e.joueurs or {} do
		l(10 + k, {
			nom = "Joueur" .. k,
			haut = (if j.ami then "👫 " else "🙂 ") .. j.nom,
			bas = dire(`Niveau {j.niveau}`, `Level {j.niveau}`),
			action = if j.ami then dire("Rejoindre", "Join") else nil,
			f = if j.ami
				then function()
					versServeur:FireServer("rejoindre", j.id)
				end
				else nil,
		})
	end
	for k, g in GESTES do
		l(50 + k, {
			nom = "Geste_" .. g[1],
			haut = `{g[2]} {dire(g[3], g[4])}`,
			action = dire("Faire", "Do it"),
			f = function()
				O.fermerAutres(nil)
				geste(g[1])
			end,
		})
	end
end)

O.onglet(8, "stats", "📈", "Statistiques", "Statistics", function(l)
	for k, x in carnet and carnet.stats or {} do
		l(k, { nom = "Stat" .. k, haut = `{x.icone} {dire(x.fr, x.en)}`, bas = x.texte })
	end
end)

--------------------------------------------------------------------------------
-- Feux d'artifice
--------------------------------------------------------------------------------

local function fusee(m)
	local couleur = Color3.fromRGB(m.couleur[1], m.couleur[2], m.couleur[3])
	local tete = creer("Part", {
		Name = "Fusee",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(0.8, 0.8, 0.8),
		CFrame = CFrame.new(m.point),
		Color = couleur,
		Material = Enum.Material.Neon,
		Anchored = true,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
		Parent = workspace,
	})
	local lumiere = creer("PointLight", { Color = couleur, Range = 14, Brightness = 2, Parent = tete })
	local gerbe = creer("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(couleur),
		LightEmission = 1,
		Size = NumberSequence.new(2.4, 0),
		Lifetime = NumberRange.new(1, 1.9),
		Speed = NumberRange.new(26, 44),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 1.6,
		Acceleration = Vector3.new(0, -14, 0),
		Enabled = false,
		Parent = tete,
	})
	O.glisser(tete, 1.1, { CFrame = CFrame.new(m.point + Vector3.new(0, m.haut, 0)) })
	O.son("coup")
	task.delay(1.1, function()
		if tete.Parent then
			tete.Transparency = 1
			lumiere.Range, lumiere.Brightness = 60, 5
			gerbe:Emit(({ 40, 90, 160 })[O.reglages.finesse])
			O.son("tonnerre")
		end
	end)
	task.delay(1.5, function()
		lumiere.Enabled = false
	end)
	task.delay(3.4, function()
		tete:Destroy()
	end)
end

--------------------------------------------------------------------------------
-- Finesse automatique : si le jeu reste saccadé, on allège une fois, puis on observe
--------------------------------------------------------------------------------

local SACCADE, PATIENCE = 24, 12 -- images par seconde, secondes de suite
local images, depuis, lent = 0, 0, 0
local debut = nil -- fin du chargement

-- Appelée chaque seconde avec le nombre d'images affichées.
local function juger(ips)
	if not O.reglages.auto or O.reglages.finesse <= 1 or not debut or os.clock() - debut < 45 then
		lent = 0
		return
	end
	lent = if ips < SACCADE then lent + 1 else math.max(0, lent - 2)
	if lent >= PATIENCE then
		lent, debut = 0, os.clock()
		local v = O.reglages.finesse - 1
		O.appliquer({ finesse = v })
		versServeur:FireServer("reglage", { cle = "finesse", valeur = v })
		O.noterIci("🍃 Décor allégé pour un jeu plus fluide", "🍃 Scenery lightened for smoother play", "bien")
	end
end
O.jugerFluidite = juger

RunService.RenderStepped:Connect(function(dt)
	images += 1
	depuis += dt
	if depuis >= 1 then
		juger(images / depuis)
		images, depuis = 0, 0
	end
end)

messages:WaitForChild("VersJoueur").OnClientEvent:Connect(function(m)
	if m.type == "etat" then
		etat = m
	elseif m.type == "carnet" then
		carnet = m
	elseif m.type == "monde" then
		debut = debut or os.clock()
	elseif m.type == "fusee" then
		fusee(m)
	end
end)
