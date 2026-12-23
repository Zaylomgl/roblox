--[[
	Merveilles (client) : drapeaux des sommets, perles, esprits et plantes (dessinés seulement
	quand on en est proche), pierres chantantes, barque, air sous l'eau, sentier lumineux,
	chapitres de l'histoire, et les onglets « Histoire », « Découvertes », « Cuisine », « Photos ».
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local joueur = Players.LocalPlayer
local monde = workspace:WaitForChild("Monde")
local messages = ReplicatedStorage:WaitForChild("MondeMessages")
local versServeur = messages:WaitForChild("VersServeur")
local O = require(ReplicatedStorage:WaitForChild("MondeEcran"):WaitForChild("Outils")).pour(joueur)
local dire, creer, texte, arrondi = O.dire, O.creer, O.texte, O.arrondi
local Definition = require(ReplicatedStorage:WaitForChild("MondeNature"):WaitForChild("Definition"))
local rgb = Color3.fromRGB

local ecran = O.ecran("Merveilles", 13)
local dossier = creer("Folder", { Name = "Merveilles", Parent = workspace })
local etat = nil

local function racine()
	local perso = joueur.Character
	return perso and perso:FindFirstChild("HumanoidRootPart")
end

local function piece(props)
	props.Anchored, props.CanCollide, props.CanTouch, props.CanQuery = true, false, false, false
	props.CastShadow = props.CastShadow == true
	return creer("Part", props)
end

local function luire(p, couleur, portee)
	return creer("PointLight", { Color = couleur, Range = portee, Brightness = 1.6, Parent = p })
end

local function paillettes(p, couleur, debit)
	return creer("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(couleur),
		Size = NumberSequence.new(0.35, 0),
		LightEmission = 0.8,
		Lifetime = NumberRange.new(1, 2),
		Speed = NumberRange.new(0.6, 1.8),
		SpreadAngle = Vector2.new(180, 180),
		Rate = debit,
		Parent = p,
	})
end

--------------------------------------------------------------------------------
-- Objets à trouver
--------------------------------------------------------------------------------

local OBJETS = {} -- { genre, k, p, dossier (si visible), pris, retour }
local PORTEES = { sommets = 900, perles = 190, esprits = 340, plantes = 190 }
local couleursPlantes = {}
local DESSINS = {}

function DESSINS.sommets(o, d)
	local couleur = if o.pris then O.OR else rgb(196, 200, 210)
	piece({
		Material = Enum.Material.Wood,
		Color = rgb(120, 92, 64),
		Size = Vector3.new(0.4, 12, 0.4),
		CFrame = CFrame.new(o.p + Vector3.new(0, 5.4, 0)),
		CastShadow = true,
		Parent = d,
	})
	for n = 0, 4 do -- étoffe en bandes, prête à onduler
		local b = piece({
			Name = "Etoffe",
			Material = Enum.Material.Fabric,
			Color = couleur,
			Size = Vector3.new(1.1, 3 - n * 0.12, 0.12),
			CFrame = CFrame.new(o.p + Vector3.new(0.75 + n * 1.05, 9.6, 0)),
			Parent = d,
		})
		b:SetAttribute("N", n)
	end
	for a = 0, 4 do -- tas de pierres au pied
		piece({
			Shape = Enum.PartType.Ball,
			Material = Enum.Material.Slate,
			Color = rgb(120, 122, 126),
			Size = Vector3.new(1.7, 1.7, 1.7),
			CFrame = CFrame.new(o.p + Vector3.new(math.cos(a * 1.256) * 1.1, 0.2, math.sin(a * 1.256) * 1.1)),
			Parent = d,
		})
	end
end

function DESSINS.perles(o, d)
	piece({
		Shape = Enum.PartType.Ball,
		Material = Enum.Material.Sandstone,
		Color = rgb(214, 190, 170),
		Size = Vector3.new(3.4, 3.4, 3.4),
		CFrame = CFrame.new(o.p - Vector3.new(0, 1.7, 0)),
		Parent = d,
	})
	local perle = piece({
		Shape = Enum.PartType.Ball,
		Material = Enum.Material.Neon,
		Color = rgb(236, 240, 255),
		Size = Vector3.new(1.2, 1.2, 1.2),
		CFrame = CFrame.new(o.p + Vector3.new(0, 0.5, 0)),
		Parent = d,
	})
	luire(perle, rgb(200, 220, 255), 22)
	paillettes(perle, rgb(220, 236, 255), 5)
end

function DESSINS.esprits(o, d)
	local corps = piece({
		Name = "Esprit",
		Shape = Enum.PartType.Ball,
		Material = Enum.Material.Neon,
		Color = rgb(170, 246, 226),
		Transparency = 0.15,
		Size = Vector3.new(1.8, 1.8, 1.8),
		CFrame = CFrame.new(o.p),
		Parent = d,
	})
	luire(corps, rgb(150, 240, 220), 30)
	paillettes(corps, rgb(190, 255, 236), 12)
	for _, x in { -0.34, 0.34 } do
		local oeil = piece({
			Name = "Oeil",
			Shape = Enum.PartType.Ball,
			Material = Enum.Material.SmoothPlastic,
			Color = rgb(30, 50, 60),
			Size = Vector3.new(0.3, 0.3, 0.3),
			CFrame = CFrame.new(o.p),
			Parent = d,
		})
		oeil:SetAttribute("X", x)
	end
end

function DESSINS.plantes(o, d)
	local c = couleursPlantes[o.espece] or O.OR
	for n = 0, 5 do -- feuilles en rosette
		local a = n * math.pi / 3 + o.k
		piece({
			Material = Enum.Material.Grass,
			Color = rgb(74 + n * 6, 128 + n * 5, 58),
			Size = Vector3.new(0.5, 0.12, 2.1),
			CFrame = CFrame.new(o.p + Vector3.new(0, 0.5, 0))
				* CFrame.Angles(0, a, 0)
				* CFrame.Angles(0.5, 0, 0)
				* CFrame.new(0, 0, -0.9),
			Parent = d,
		})
	end
	for n = 0, 3 do
		local a = n * 1.57 + o.k
		local fruit = piece({
			Shape = Enum.PartType.Ball,
			Material = Enum.Material.SmoothPlastic,
			Color = c,
			Size = Vector3.new(0.7, 0.7, 0.7),
			CFrame = CFrame.new(o.p + Vector3.new(math.cos(a) * 0.55, 1.3 + n % 2 * 0.4, math.sin(a) * 0.55)),
			Parent = d,
		})
		if n == 0 then
			paillettes(fruit, c, if o.espece == 4 then 8 else 2)
			if o.espece == 4 then
				luire(fruit, c, 14)
			end
		end
	end
end

local function nuit()
	return Lighting.ClockTime > 19 or Lighting.ClockTime < 5.2
end

local function visible(o, ici)
	if (o.p - ici).Magnitude > PORTEES[o.genre] or os.clock() < (o.retour or 0) then
		return false
	elseif o.genre == "sommets" then
		return true
	elseif o.genre == "esprits" and not nuit() then
		return false
	end
	return not o.pris
end

local function effacer(o)
	if o.dossier then
		o.dossier:Destroy()
		o.dossier = nil
	end
end

local function montrer(ici)
	for _, o in OBJETS do
		local oui = visible(o, ici)
		if oui and not o.dossier then
			o.dossier = creer("Folder", { Name = o.genre, Parent = dossier })
			DESSINS[o.genre](o, o.dossier)
		elseif not oui then
			effacer(o)
		end
	end
end

local function recevoirPlaces(m)
	for _, o in OBJETS do
		effacer(o)
	end
	OBJETS = {}
	for k, e in m.especes do
		couleursPlantes[k] = rgb(e[3][1], e[3][2], e[3][3])
	end
	for genre in PORTEES do
		for k, p in m.places[genre] or {} do
			table.insert(OBJETS, {
				genre = genre,
				k = k,
				p = Vector3.new(p.x, p.y, p.z),
				espece = p.espece,
				pris = m.faits[genre] ~= nil and m.faits[genre][tostring(k)] == true,
			})
		end
	end
end

local function changer(m)
	for _, o in OBJETS do
		if o.genre == m.genre and o.k == m.k then
			effacer(o)
			if m.attente then
				o.retour = os.clock() + m.attente
			elseif m.pris then
				o.pris = true
			else
				o.retour = os.clock() + 45 -- esprit effrayé
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Pierres chantantes
--------------------------------------------------------------------------------

local TONS = { 0.75, 0.84, 1, 1.12, 1.34 } -- gamme de cinq notes

local function sonner(k)
	local pierres = monde:FindFirstChild("Pierres")
	local m = pierres and pierres:FindFirstChild("Pierre" .. k)
	if not m then
		return
	end
	if O.reglages.sons then
		local s = creer("Sound", {
			SoundId = "rbxasset://sounds/electronicpingshort.wav",
			Volume = 0.8,
			PlaybackSpeed = TONS[k],
			RollOffMaxDistance = 90,
			Parent = m.PrimaryPart,
		})
		s:Play()
		task.delay(2, function()
			s:Destroy()
		end)
	end
	for _, rune in m:GetChildren() do
		if rune.Name == "Rune" then
			rune.Transparency = 0
			O.glisser(rune, 0.7, { Transparency = 0.75 })
		end
	end
	local lueur = luire(m.PrimaryPart, m.Rune.Color, 22)
	task.delay(0.5, function()
		lueur:Destroy()
	end)
end

local function chanter(m)
	task.spawn(function()
		for _, k in m.suite do
			sonner(k)
			task.wait(0.75)
		end
		O.noterIci("🎵 À toi : refais la mélodie", "🎵 Your turn: play it back", "bien")
	end)
end

--------------------------------------------------------------------------------
-- Barque
--------------------------------------------------------------------------------

local barque = nil
local sousEau = RaycastParams.new()
sousEau.FilterType = Enum.RaycastFilterType.Include
sousEau.FilterDescendantsInstances = { workspace.Terrain }
sousEau.IgnoreWater = true

local quitter = O.bouton({
	Name = "Debarquer",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -60),
	Size = UDim2.fromOffset(190, 46),
	BackgroundColor3 = O.OR,
	Text = dire("🛶 Débarquer", "🛶 Get off"),
	Visible = false,
	Parent = joueur:WaitForChild("PlayerGui"):WaitForChild("Monde"),
}, function()
	versServeur:FireServer("debarquer")
end)

local function finirBarque()
	if barque then
		barque = nil
		local h = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.PlatformStand = false
		end
	end
	quitter.Visible = false
end

local function piloter(m)
	finirBarque()
	local r = racine()
	local h = r and r.Parent:FindFirstChildOfClass("Humanoid")
	if not m.eau or not h then
		return
	end
	local vue = r.CFrame.LookVector
	barque = { p = r.CFrame.Position, cap = math.atan2(-vue.X, -vue.Z), v = 0, eau = m.eau, max = m.vitesse }
	h.PlatformStand = true
	quitter.Visible = true
end

-- Assez d'eau à cet endroit ? Le fond doit être plus bas que la coque.
local function navigable(x, z)
	local t = workspace:Raycast(Vector3.new(x, barque.eau + 14, z), Vector3.new(0, -16.5, 0), sousEau)
	return t == nil and math.max(math.abs(x), math.abs(z)) < Definition.taille / 2 - 60
end

local function naviguer(r, dt, temps)
	local h = r.Parent:FindFirstChildOfClass("Humanoid")
	local vers = h and h.MoveDirection or Vector3.new()
	local avant = Vector3.new(-math.sin(barque.cap), 0, -math.cos(barque.cap))
	if vers.Magnitude > 0.1 then
		local but = math.atan2(-vers.X, -vers.Z)
		local ecart = (but - barque.cap + math.pi) % (2 * math.pi) - math.pi
		barque.cap += math.clamp(ecart, -1.5 * dt, 1.5 * dt)
		barque.v += (barque.max * vers.Magnitude * math.max(0.2, math.cos(ecart)) - barque.v) * math.min(1, dt * 0.9)
	else
		barque.v *= 1 - math.min(1, dt * 0.7)
	end
	local pas = avant * barque.v * dt
	local proue = barque.p + pas + avant * 6.9
	if navigable(proue.X, proue.Z) then
		barque.p += pas
	else
		barque.v = -barque.v * 0.25 -- petit choc contre la rive
	end
	local y = barque.eau + 2.17 + math.sin(temps * 1.7) * 0.22
	barque.p = Vector3.new(barque.p.X, y, barque.p.Z)
	r.CFrame = CFrame.new(barque.p)
		* CFrame.Angles(0, barque.cap, 0)
		* CFrame.Angles(math.sin(temps * 1.3) * 0.025, 0, math.sin(temps * 1.1) * 0.04)
	r.AssemblyLinearVelocity = Vector3.new()
end

--------------------------------------------------------------------------------
-- Air restant sous l'eau
--------------------------------------------------------------------------------

local air = creer("Frame", {
	Name = "Souffle",
	Size = UDim2.fromOffset(190, 14),
	LayoutOrder = 5,
	BackgroundColor3 = O.FOND,
	BackgroundTransparency = 0.3,
	Visible = false,
	Parent = O.haut(),
}, { arrondi(7) })
local reste = creer(
	"Frame",
	{ Name = "Plein", Size = UDim2.fromScale(1, 1), BackgroundColor3 = O.BLEU, Parent = air },
	{ arrondi(7) }
)

local function souffler(m)
	air.Visible = m.part < 1
	reste.Size = UDim2.fromScale(m.part, 1)
	reste.BackgroundColor3 = if m.part < 0.3 then O.ROUGE else O.BLEU
end

--------------------------------------------------------------------------------
-- Sentier lumineux : quelques points au sol vers l'objectif
--------------------------------------------------------------------------------

local lueurs = {}

local function eteindre()
	for _, l in lueurs do
		l:Destroy()
	end
	lueurs = {}
end

local function tracer(m)
	eteindre()
	local r = racine()
	if not r or not m.points then
		return
	end
	local reste0 = 10
	for i = 2, #m.points do
		local a, b = m.points[i - 1], m.points[i]
		local d = Vector3.new(b.X - a.X, 0, b.Z - a.Z).Magnitude
		while reste0 < d and #lueurs < 14 do
			local p = a:Lerp(b, reste0 / d)
			local t = workspace:Raycast(p + Vector3.new(0, 24, 0), Vector3.new(0, -60, 0), sousEau)
			local sol = if t and p.Y - t.Position.Y < 9 then t.Position.Y else p.Y
			table.insert(
				lueurs,
				piece({
					Name = "Lueur",
					Shape = Enum.PartType.Ball,
					Material = Enum.Material.Neon,
					Color = O.OR,
					Transparency = 0.25 + 0.045 * #lueurs,
					Size = Vector3.new(0.6, 0.6, 0.6),
					CFrame = CFrame.new(p.X, sol + 0.7, p.Z),
					Parent = dossier,
				})
			)
			reste0 += 10
		end
		reste0 -= d
	end
end

local function demanderSentier(ici)
	local but = O.reperes.service or O.reperes.lieu
	if O.reglages.sentier ~= false and but and not barque and (but.point - ici).Magnitude > 70 then
		versServeur:FireServer("sentier", if O.reperes.service then "service" else "lieu")
	else
		eteindre()
	end
end

--------------------------------------------------------------------------------
-- Chapitres
--------------------------------------------------------------------------------

local page = O.fenetre(creer("Frame", {
	Name = "Chapitre",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.42),
	Size = UDim2.new(0.8, 0, 0, 210),
	BackgroundColor3 = rgb(58, 44, 34),
	BackgroundTransparency = 0.04,
	Visible = false,
	ZIndex = 30,
	Parent = ecran,
}, {
	arrondi(18),
	creer("UIStroke", { Color = O.OR, Thickness = 2 }),
	creer("UISizeConstraint", { MaxSize = Vector2.new(520, 210) }),
}))
local pageTitre = texte({
	Name = "Titre",
	Position = UDim2.fromOffset(20, 14),
	Size = UDim2.new(1, -40, 0, 28),
	TextColor3 = O.OR,
	Text = "",
	ZIndex = 31,
	Parent = page,
}, 22)
local pageRecit = texte({
	Name = "Recit",
	Position = UDim2.fromOffset(20, 48),
	Size = UDim2.new(1, -40, 0, 98),
	TextWrapped = true,
	Font = Enum.Font.Merriweather,
	Text = "",
	ZIndex = 31,
	Parent = page,
}, 18)
O.bouton({
	Name = "Fermer",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -14),
	Size = UDim2.fromOffset(170, 40),
	BackgroundColor3 = O.OR,
	Text = dire("Continuer", "Continue"),
	ZIndex = 31,
	Parent = page,
}, function()
	page.Visible = false
end)
O.declarerPanneau("chapitre", function()
	page.Visible = false
end)

local function lire(c, k)
	O.fermerAutres("chapitre")
	pageTitre.Text = dire(`Chapitre {k} · {c.fr}`, `Chapter {k} · {c.en}`)
	pageRecit.Text = dire(c.recitFr, c.recitEn)
	page.Visible = true
end

--------------------------------------------------------------------------------
-- Onglets
--------------------------------------------------------------------------------

O.onglet(1.2, "histoire", "📖", "L'histoire de ce monde", "The story of this world", function(l)
	for k, c in etat and etat.histoire or {} do
		if c.ferme then
			l(k, { nom = "Chapitre" .. k, haut = dire(`🔒 Chapitre {k}`, `🔒 Chapter {k}`) })
		else
			l(k, {
				nom = "Chapitre" .. k,
				haut = (if c.fini then "✅ " else "📖 ") .. dire(c.fr, c.en),
				bas = `{dire(c.butFr, c.butEn)}  ·  {c.fait}/{c.n}`,
				part = c.fait / c.n,
				action = dire("Lire", "Read"),
				fond = O.BLEU,
				f = function()
					O.fermerAutres(nil)
					lire(c, k)
				end,
			})
		end
	end
end)

local DECOUVERTES = {
	sommets = {
		"🚩",
		"Sommets",
		"Summits",
		"Monte tout en haut et plante ton drapeau",
		"Climb to the very top and plant your flag",
	},
	perles = {
		"💧",
		"Perles",
		"Pearls",
		"Au fond de l'eau, là où ça brille",
		"At the bottom of the water, where it glows",
	},
	esprits = {
		"✨",
		"Esprits de la nuit",
		"Night Spirits",
		"La nuit, approche en marchant, sans courir",
		"At night, walk up to them, don't run",
	},
	grottes = { "🕯️", "Grottes", "Caves", "Deux lanternes montrent l'entrée", "Two lanterns mark the entrance" },
	chant = {
		"🎶",
		"Mélodies des pierres",
		"Stone melodies",
		"Écoute, puis refais la mélodie",
		"Listen, then play it back",
	},
}
O.onglet(3.2, "decouvertes", "🧭", "Découvertes", "Discoveries", function(l)
	for k, m in etat and etat.merveilles or {} do
		local d = DECOUVERTES[m.cle]
		l(k, {
			nom = m.cle,
			haut = `{d[1]} {dire(d[2], d[3])}  {m.fait}/{m.n}`,
			bas = dire(d[4], d[5]),
			part = m.fait / m.n,
		})
	end
end)

O.onglet(3.4, "cuisine", "🍲", "Cuisine au feu de camp", "Campfire cooking", function(l)
	local c = etat and etat.cuisine
	if not c then
		return
	end
	local stock = {}
	for k, p in c.plantes do
		stock[k] = `{dire(p.fr, p.en)} {p.n}`
	end
	l(1, {
		nom = "Panier",
		haut = dire("🌿 Mes plantes", "🌿 My plants"),
		bas = table.concat(stock, "  ·  "),
	})
	for k, p in c.plats do
		local besoin, pret = {}, true
		for e, n in p.besoin do
			if n > 0 then
				table.insert(besoin, `{n} {dire(c.plantes[e].fr, c.plantes[e].en)}`)
				pret = pret and c.plantes[e].n >= n
			end
		end
		l(1 + k, {
			nom = p.cle,
			haut = `{p.icone} {dire(p.fr, p.en)}  ·  {dire(p.effetFr, p.effetEn)}`,
			bas = table.concat(besoin, " + "),
			couleur = if p.actif then O.VERT else nil,
			action = if p.actif then dire("En cours", "Active") else dire("Cuisiner", "Cook"),
			f = if pret and not p.actif
				then function()
					versServeur:FireServer("cuisiner", p.cle)
				end
				else nil,
		})
	end
end)

O.onglet(3.6, "photos", "📸", "Défis photo (bouton 📷 de la carte)", "Photo challenges (📷 button)", function(l)
	for k, p in etat and etat.photos or {} do
		l(if p.fait then 50 + k else k, {
			nom = p.cle,
			haut = `{p.icone} {dire(p.fr, p.en)}`,
			bas = if p.fait then dire("Réussi ✅", "Done ✅") else dire("À photographier", "To photograph"),
		})
	end
end)

--------------------------------------------------------------------------------
-- Messages et boucle
--------------------------------------------------------------------------------

local RECEPTION = {
	merveilles = recevoirPlaces,
	merveille = changer,
	chant = chanter,
	note_pierre = function(m)
		sonner(m.k)
	end,
	barque = piloter,
	souffle = souffler,
	sentier = tracer,
	chapitre = function(m)
		lire(m, m.k)
	end,
	etat = function(m)
		etat = O.fusion(m)
		if O.carnetOuvert then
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
joueur.CharacterAdded:Connect(finirBarque)

local temps, lent, sentier = 0, 1, 2
RunService.RenderStepped:Connect(function(dt)
	temps += dt
	lent += dt
	sentier += dt
	local r = racine()
	if not r then
		return
	end
	local ici = r.CFrame.Position
	if barque then
		naviguer(r, dt, temps)
	end
	if lent > 0.4 then
		lent = 0
		montrer(ici)
	end
	if sentier > 2.5 then
		sentier = 0
		demanderSentier(ici)
	end
	for _, o in OBJETS do
		if o.dossier and o.genre == "sommets" and (o.p - ici).Magnitude < 260 then
			for _, b in o.dossier:GetChildren() do
				local n = b:GetAttribute("N")
				if n then -- le drapeau flotte
					local z = math.sin(temps * 4 - n * 0.9) * 0.16 * n
					b.CFrame = CFrame.new(o.p + Vector3.new(0.75 + n * 1.05, 9.6 - n * 0.06, z))
						* CFrame.Angles(0, math.cos(temps * 4 - n * 0.9) * 0.3, 0)
				end
			end
		elseif o.dossier and o.genre == "esprits" then
			local p = o.p
				+ Vector3.new(
					math.sin(temps * 0.5 + o.k) * 2,
					math.sin(temps * 1.3 + o.k) * 0.7,
					math.cos(temps * 0.4) * 2
				)
			local cf = CFrame.lookAt(p, Vector3.new(ici.X, p.Y, ici.Z))
			for _, b in o.dossier:GetChildren() do
				local x = b:GetAttribute("X")
				b.CFrame = if x then cf * CFrame.new(x, 0.2, -0.8) else cf
			end
		end
	end
end)
