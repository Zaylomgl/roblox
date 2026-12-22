--[[
	Aventure (client) : dialogues des habitants, courses, trésors, événements, service en cours,
	course à pied, compagnons et traînées de tous les joueurs, onglets « Compagnons » et « Classement ».
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local joueur = Players.LocalPlayer
local messages = ReplicatedStorage:WaitForChild("MondeMessages")
local versServeur = messages:WaitForChild("VersServeur")
local O = require(ReplicatedStorage:WaitForChild("MondeEcran"):WaitForChild("Outils")).pour(joueur)
local dire, creer, texte, arrondi = O.dire, O.creer, O.texte, O.arrondi

local ecran = O.ecran("Aventure", 12)
local etat = nil

local function racine(j)
	local perso = (j or joueur).Character
	return perso and perso:FindFirstChild("HumanoidRootPart")
end

local function piece(props)
	props.Anchored, props.CanCollide, props.CanTouch, props.CanQuery, props.CastShadow =
		true, false, false, false, false
	props.Parent = props.Parent or workspace
	return creer("Part", props)
end

--------------------------------------------------------------------------------
-- Dialogue
--------------------------------------------------------------------------------

local bulle = O.fenetre(creer("Frame", {
	Name = "Dialogue",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -46),
	Size = UDim2.new(0.7, 0, 0, 142),
	BackgroundColor3 = O.FOND,
	BackgroundTransparency = 0.08,
	Visible = false,
	ZIndex = 20,
	Parent = ecran,
}, { arrondi(16), creer("UISizeConstraint", { MaxSize = Vector2.new(560, 142) }) }))
local qui = texte({
	Name = "Qui",
	Position = UDim2.fromOffset(16, 8),
	Size = UDim2.new(1, -32, 0, 20),
	TextColor3 = O.OR,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "",
	ZIndex = 21,
	Parent = bulle,
}, 17)
local paroles = texte({
	Name = "Paroles",
	Position = UDim2.fromOffset(16, 30),
	Size = UDim2.new(1, -32, 0, 62),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextWrapped = true,
	Text = "",
	ZIndex = 21,
	Parent = bulle,
}, 18)
local ouParle = nil -- position du joueur au début : s'éloigner ferme la bulle
local function taire()
	bulle.Visible = false
	ouParle = nil
end
local accepter = O.bouton({
	Name = "Accepter",
	Position = UDim2.new(0, 14, 1, -46),
	Size = UDim2.new(0.5, -20, 0, 38),
	BackgroundColor3 = O.VERT,
	Text = dire("D'accord !", "Sure!"),
	ZIndex = 21,
	Parent = bulle,
}, function()
	versServeur:FireServer("accepter")
	taire()
end)
local refuser = O.bouton({
	Name = "Fermer",
	Position = UDim2.new(0.5, 6, 1, -46),
	Size = UDim2.new(0.5, -20, 0, 38),
	BackgroundColor3 = O.FOND_CLAIR,
	TextColor3 = O.BLANC,
	Text = dire("À bientôt", "See you"),
	ZIndex = 21,
	Parent = bulle,
}, taire)

local function dialogue(m)
	qui.Text = `{m.nom} · {dire(m.roleFr, m.roleEn)}`
	paroles.Text = dire(m.fr, m.en) .. (if m.offreFr then "\n" .. dire(m.offreFr, m.offreEn) else "")
	accepter.Visible = m.offreFr ~= nil
	refuser.Position = UDim2.new(if m.offreFr then 0.5 else 0.25, 6, 1, -46)
	bulle.Visible = true
	local r = racine()
	ouParle = r and r.CFrame.Position
end

--------------------------------------------------------------------------------
-- Fiche « en cours » : indice du trésor et service, sous les premiers pas
--------------------------------------------------------------------------------

local fiche = creer("Frame", {
	Name = "EnCours",
	Size = UDim2.new(1, 0, 0, 74),
	LayoutOrder = 3,
	BackgroundTransparency = 1,
	Visible = false,
	Parent = O.gauche(),
}, { creer("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })
local function ligneFiche(nom, ordre, couleur)
	return texte({
		Name = nom,
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundColor3 = O.FOND,
		BackgroundTransparency = 0.35,
		TextColor3 = couleur,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = ordre,
		Text = "",
		Parent = fiche,
	}, 14)
end
local indice = ligneFiche("Indice", 1, O.OR)
local service = ligneFiche("Service", 2, O.BLEU)
for _, l in { indice, service } do
	arrondi(8).Parent = l
	O.marges(8, 3).Parent = l
end

--------------------------------------------------------------------------------
-- Bandeau d'événement
--------------------------------------------------------------------------------

local bandeau = texte({
	Name = "Bandeau",
	Size = UDim2.new(1, 0, 0, 28),
	LayoutOrder = 3,
	BackgroundColor3 = Color3.fromRGB(92, 62, 140),
	BackgroundTransparency = 0.15,
	Visible = false,
	Text = "",
	Parent = O.haut(),
}, 17)
arrondi(10).Parent = bandeau
local evenement = nil

--------------------------------------------------------------------------------
-- Courses
--------------------------------------------------------------------------------

local chrono = texte({
	Name = "Chrono",
	Size = UDim2.new(1, 0, 0, 44),
	LayoutOrder = 4,
	TextStrokeTransparency = 0.3,
	Visible = false,
	Text = "",
	Parent = O.haut(),
}, 38)
local course = nil

local function porte(p)
	local dossier = creer("Folder", { Name = "Porte", Parent = workspace })
	local o = CFrame.new(p.x, p.y, p.z) * CFrame.Angles(0, p.cap, 0)
	for _, x in { -9, 9 } do
		piece({
			Material = Enum.Material.Neon,
			Color = O.OR,
			Size = Vector3.new(0.7, 14, 0.7),
			CFrame = o * CFrame.new(x, 6, 0),
			Parent = dossier,
		})
	end
	piece({
		Material = Enum.Material.Neon,
		Color = O.OR,
		Size = Vector3.new(18.7, 0.7, 0.7),
		CFrame = o * CFrame.new(0, 13, 0),
		Parent = dossier,
	})
	piece({
		Material = Enum.Material.ForceField,
		Color = O.OR,
		Transparency = 0.5,
		Size = Vector3.new(18, 13, 0.3),
		CFrame = o * CFrame.new(0, 6.5, 0),
		Parent = dossier,
	})
	return dossier
end

-- Montre la porte à franchir et la suivante, plus pâle.
local function montrerPortes(k)
	for _, d in course.dossiers do
		d:Destroy()
	end
	course.dossiers = {}
	for i = k, math.min(k + 1, #course.portes) do
		local d = porte(course.portes[i])
		if i > k then
			for _, p in d:GetChildren() do
				p.Transparency = 0.7
			end
		end
		table.insert(course.dossiers, d)
	end
end

local function lancerCourse(m)
	if course then
		for _, d in course.dossiers do
			d:Destroy()
		end
		course = nil
	end
	chrono.Visible = m.portes ~= nil
	if m.portes then
		course = { portes = m.portes, dossiers = {}, debut = os.clock() + m.attente, m = m }
		montrerPortes(1)
	end
end

--------------------------------------------------------------------------------
-- Trésor : une croix au sol quand on est tout près
--------------------------------------------------------------------------------

local croix = nil

local function tresor(m)
	if croix then
		croix:Destroy()
		croix = nil
	end
	if m.point then
		croix = creer("Folder", { Name = "Croix", Parent = workspace })
		for _, a in { 0.785, -0.785 } do
			piece({
				Material = Enum.Material.Neon,
				Color = O.ROUGE,
				Size = Vector3.new(7, 0.4, 1.2),
				CFrame = CFrame.new(m.point + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, a, 0),
				Parent = croix,
			})
		end
	elseif m.ouvert then
		local coffre = piece({
			Name = "CoffreTresor",
			Material = Enum.Material.WoodPlanks,
			Color = Color3.fromRGB(126, 84, 48),
			Size = Vector3.new(4, 2.6, 2.8),
			CFrame = CFrame.new(m.ouvert - Vector3.new(0, 2, 0)),
		})
		local modele = Instance.new("Model") -- Betes.client lui donne la forme d'un vrai coffre
		modele.Name = "Tresor"
		modele.Parent = coffre.Parent
		coffre.Parent = modele
		coffre:SetAttribute("Chair", true)
		modele.PrimaryPart = coffre
		modele:SetAttribute("Chair", "g=coffre")
		modele:SetAttribute("Repere", CFrame.new(0, -1.3, 0))
		modele:AddTag("Chair")
		creer("PointLight", { Color = O.OR, Range = 22, Brightness = 3, Parent = coffre })
		local eclats = creer("ParticleEmitter", {
			Texture = "rbxasset://textures/particles/sparkles_main.dds",
			Color = ColorSequence.new(O.OR),
			Rate = 60,
			Lifetime = NumberRange.new(0.8, 1.6),
			Speed = NumberRange.new(8, 16),
			SpreadAngle = Vector2.new(40, 40),
			Parent = coffre,
		})
		O.glisser(coffre, 0.8, { CFrame = CFrame.new(m.ouvert + Vector3.new(0, 1.4, 0)) })
		task.delay(1.6, function()
			eclats.Enabled = false
		end)
		task.delay(5, function()
			modele:Destroy()
		end)
	end
end

--------------------------------------------------------------------------------
-- Course à pied
--------------------------------------------------------------------------------

local court, endurance = false, 100
local jauge = creer("Frame", {
	Name = "Endurance",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -42),
	Size = UDim2.fromOffset(150, 6),
	BackgroundColor3 = O.FOND,
	BackgroundTransparency = 0.4,
	Visible = false,
	Parent = joueur:WaitForChild("PlayerGui"):WaitForChild("Monde"),
}, {
	arrondi(3),
	creer("Frame", { Name = "Plein", Size = UDim2.fromScale(1, 1), BackgroundColor3 = O.VERT }, { arrondi(3) }),
})

local function courir(oui)
	if court ~= oui and etat and etat.course then
		court = oui
		versServeur:FireServer("courir", oui)
	end
end
local boutonCourir = O.boutonColonne("Courir", "🏃", 5, function()
	courir(not court)
end)
boutonCourir.Visible = false
UserInputService.InputBegan:Connect(function(entree, pris)
	if not pris and (entree.KeyCode == Enum.KeyCode.LeftShift or entree.KeyCode == Enum.KeyCode.ButtonL3) then
		courir(true)
	end
end)
UserInputService.InputEnded:Connect(function(entree)
	if entree.KeyCode == Enum.KeyCode.LeftShift then
		courir(false)
	end
end)

--------------------------------------------------------------------------------
-- Compagnons et traînées de tous les joueurs
--------------------------------------------------------------------------------

local COULEURS = {
	poussiere = Color3.fromRGB(255, 214, 120),
	feuilles = Color3.fromRGB(130, 214, 120),
	glace = Color3.fromRGB(150, 226, 255),
	braise = Color3.fromRGB(255, 126, 60),
	nuit = Color3.fromRGB(160, 120, 255),
	comete = Color3.fromRGB(255, 240, 190),
}
local suivent = {} -- [Player] = { cle, modele, point }
local sol = RaycastParams.new()
sol.FilterType = Enum.RaycastFilterType.Include
sol.FilterDescendantsInstances = { workspace.Terrain, workspace:WaitForChild("Monde") }

local function animerCompagnon(j, dt, temps)
	local cle, r = j:GetAttribute("Compagnon"), racine(j)
	local c = suivent[j]
	if c and (c.cle ~= cle or not r) then
		c.modele:Destroy()
		suivent[j] = nil
		c = nil
	end
	if not cle or not r then
		return
	end
	if not c then
		local modeles = ReplicatedStorage:FindFirstChild("Compagnons")
		local m = modeles and modeles:FindFirstChild(cle)
		if not m then
			return
		end
		c = { cle = cle, modele = m:Clone(), point = r.CFrame.Position }
		c.haut = c.modele.PrimaryPart.CFrame.Position.Y
		c.vole = cle == "hibou" or cle == "dragonnet"
		c.modele.Parent = workspace
		suivent[j] = c
	end
	local but = (r.CFrame * CFrame.new(3.4, 0, 3.6)).Position
	if (but - c.point).Magnitude > 60 then
		c.point = but
	end
	local avant = c.point
	c.point = avant:Lerp(but, math.min(1, dt * 4))
	local vers = Vector3.new(but.X - avant.X, 0, but.Z - avant.Z)
	local bouge = vers.Magnitude > 0.8
	local y
	if c.vole then
		y = r.CFrame.Position.Y + 2.4 + math.sin(temps * 3) * 0.4
	else
		c.attente = (c.attente or 0) - dt
		if c.attente <= 0 then -- quatre mesures du sol par seconde suffisent
			c.attente = 0.25
			local t = workspace:Raycast(c.point + Vector3.new(0, 8, 0), Vector3.new(0, -30, 0), sol)
			c.bas = if t then t.Position.Y else r.CFrame.Position.Y - 3
		end
		c.y = (c.y or c.bas) + (c.bas - (c.y or c.bas)) * math.min(1, dt * 10)
		y = c.y + c.haut + (if bouge then math.abs(math.sin(temps * 11)) * 0.5 else 0)
	end
	local regard = if bouge then vers.Unit else r.CFrame.LookVector
	c.cap = if c.cap then c.cap:Lerp(regard, math.min(1, dt * 8)) else regard
	local p = Vector3.new(c.point.X, y, c.point.Z)
	local cap = Vector3.new(c.cap.X, 0, c.cap.Z)
	c.modele.PrimaryPart.CFrame = CFrame.lookAt(p, p + (if cap.Magnitude > 0.05 then cap else Vector3.new(0, 0, -1)))
end

local function trainer(j)
	local r = racine(j)
	local cle = j:GetAttribute("Trainee")
	if not r then
		return
	end
	local t = r:FindFirstChild("Trainee")
	if t and t:GetAttribute("Cle") ~= cle then
		t:Destroy()
		t = nil
	end
	if cle and COULEURS[cle] and not t then
		local haut = creer("Attachment", { Name = "Haut", Position = Vector3.new(0, 1, 0.6), Parent = r })
		local bas = creer("Attachment", { Name = "Bas", Position = Vector3.new(0, -2, 0.6), Parent = r })
		t = creer("Trail", {
			Name = "Trainee",
			Attachment0 = haut,
			Attachment1 = bas,
			Color = ColorSequence.new(COULEURS[cle]),
			Transparency = NumberSequence.new(0.35, 1),
			LightEmission = 0.8,
			Lifetime = 0.9,
			FaceCamera = true,
			Parent = r,
		})
		t:SetAttribute("Cle", cle)
	end
end
Players.PlayerRemoving:Connect(function(j)
	if suivent[j] then
		suivent[j].modele:Destroy()
		suivent[j] = nil
	end
end)

--------------------------------------------------------------------------------
-- Onglets
--------------------------------------------------------------------------------

local function collection(genre, base)
	return function(l)
		for k, c in etat and etat.collection and etat.collection[genre] or {} do
			local bonus = if c.bonus then `  +{math.floor(c.bonus * 100 + 0.5)} %` else ""
			l(base + k, {
				nom = c.cle,
				haut = `{c.icone} {dire(c.fr, c.en)}{bonus}`,
				bas = if c.eu
					then dire("À toi", "Yours")
					elseif not c.prix then dire("Pass « Ami du monde »", "“World supporter” pass")
					else dire(`Niveau {c.niveau}`, `Level {c.niveau}`),
				action = if c.porte
					then dire("Retirer", "Remove")
					elseif c.eu then dire("Prendre", "Use")
					else tostring(c.prix or "🛒"),
				fond = if c.porte then O.GRIS else nil,
				f = function()
					versServeur:FireServer(genre, c.cle)
				end,
			})
		end
	end
end
O.onglet(4, "compagnons", "🐾", "Compagnons et traînées", "Companions and trails", function(l, e)
	collection("compagnon", 0)(l, e)
	collection("trainee", 20)(l, e)
end)
O.onglet(4.5, "tenues", "🎩", "Chapeaux et capes", "Hats and capes", function(l, e)
	collection("chapeau", 0)(l, e)
	collection("cape", 20)(l, e)
end)

-- « Mon jeu » : lignes décrites par le mode de jeu (collection, commandes, maison…).
local confirme, confirmeA = nil, 0
O.onglet(1.5, "jeu", "⭐", "Mon jeu", "My game", function(l)
	local jeu = etat and etat.jeu
	for k, x in jeu and jeu.lignes or {} do
		local sur = confirme == x.cle and os.clock() - confirmeA < 6
		l(k, {
			nom = x.cle,
			haut = dire(x.fr, x.en),
			bas = dire(x.basFr or "", x.basEn or ""),
			part = x.part,
			couleur = x.couleur and Color3.fromRGB(x.couleur[1], x.couleur[2], x.couleur[3]),
			action = if sur then dire("Sûr ?", "Sure?") elseif x.boutonFr then dire(x.boutonFr, x.boutonEn) else nil,
			fond = if sur then O.ROUGE else nil,
			f = if x.action
				then function()
					if x.confirmer and not sur then -- décision importante : deux appuis
						confirme, confirmeA = x.cle, os.clock()
						return O.dessinerCarnet()
					end
					confirme = nil
					versServeur:FireServer(x.action, x.argument)
				end
				else nil,
		})
	end
	if not jeu then
		l(1, { haut = dire("Explore, il n'y a rien à gérer ici 🌿", "Just explore, nothing to manage here 🌿") })
	end
end)

local classement = {}
O.onglet(6, "classement", "📊", "Meilleurs aventuriers", "Top adventurers", function(l)
	for k, c in classement do
		l(k, {
			nom = "Rang" .. k,
			haut = `{k}. {c.nom}`,
			bas = dire(`Niveau {c.niveau}`, `Level {c.niveau}`) .. `  ·  {c.xp} XP`,
		})
	end
	if #classement == 0 then
		l(1, { haut = dire("Le classement arrive dans un instant…", "Rankings are on their way…") })
	end
end)

--------------------------------------------------------------------------------
-- Messages et boucle
--------------------------------------------------------------------------------

local RECEPTION = {
	dialogue = dialogue,
	tresor = tresor,
	course = lancerCourse,
	porte = function(m)
		if course then
			O.son("bien")
			montrerPortes(m.k)
		end
	end,
	essouffle = function()
		court = false
	end,
	bandeau = function(m)
		evenement = m.fr and { m = m, fin = os.clock() + m.duree }
		bandeau.Visible = evenement ~= nil
		if evenement then
			O.son("rare")
		end
	end,
	rebond = function(m) -- trampoline : seul l'appareil du joueur peut pousser son personnage
		local r = racine(joueur)
		if r then
			r.AssemblyLinearVelocity = Vector3.new(r.AssemblyLinearVelocity.X, m.force, r.AssemblyLinearVelocity.Z)
			O.son("bien")
		end
	end,
	classement = function(m)
		classement = m.lignes
	end,
	etat = function(m)
		m = O.fusion(m)
		etat = m
		boutonCourir.Visible = m.course == true
		indice.Visible = m.tresor ~= nil
		if m.tresor then
			indice.Text = `🧭 {dire(m.tresor.fr, m.tresor.en)}`
		end
		service.Visible = m.service ~= nil
		if m.service then
			local reste = if m.service.reste
				then dire(` (reste {m.service.reste})`, ` ({m.service.reste} left)`)
				else ""
			service.Text = `🤝 {dire(m.service.fr, m.service.en)}{reste}`
		end
		fiche.Visible = true
		if O.carnetOuvert and O.dessinerCarnet then
			O.dessinerCarnet()
		end
	end,
}
messages:WaitForChild("VersJoueur").OnClientEvent:Connect(function(m)
	local f = RECEPTION[m.type]
	if f then
		f(m)
	end
end)

local temps, lent = 0, 0
RunService.RenderStepped:Connect(function(dt)
	temps += dt
	lent += dt
	for _, j in Players:GetPlayers() do
		animerCompagnon(j, dt, temps)
	end
	endurance = math.clamp(endurance + (if court then -14 else 11) * dt, 0, 100)
	if course then
		local t = os.clock() - course.debut
		local objectif = course.m
		chrono.Text = if t < 0 then tostring(math.ceil(-t)) else string.format("%.1f  🥇 %d s", t, objectif.tempsOr)
		chrono.TextColor3 = if t < 0 then O.OR elseif t <= objectif.tempsOr then O.VERT else O.BLANC
	end
	if lent < 0.2 then
		return
	end
	lent = 0
	for _, j in Players:GetPlayers() do
		trainer(j)
	end
	jauge.Visible = court or endurance < 99
	jauge.Plein.Size = UDim2.fromScale(endurance / 100, 1)
	jauge.Plein.BackgroundColor3 = if endurance < 25 then O.ROUGE else O.VERT
	boutonCourir.BackgroundColor3 = if court then O.VERT else O.FOND_CLAIR
	if evenement then
		local reste = math.ceil(evenement.fin - os.clock())
		bandeau.Text = `  {dire(evenement.m.fr, evenement.m.en)}  {math.max(0, reste)} s  `
		if reste < -2 then
			evenement = nil
			bandeau.Visible = false
		end
	end
	local r = racine()
	if ouParle and r and (r.CFrame.Position - ouParle).Magnitude > 16 then
		taire()
	end
end)
