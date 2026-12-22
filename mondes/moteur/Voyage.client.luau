--[[
	Voyage (client) : glissade en tyrolienne, courants d'air chaud pour le planeur, ailes des
	moulins et faisceaux des phares, montgolfières, voiliers et circulation, pas et poussière,
	arc-en-ciel. Rien ici ne rapporte quoi que ce soit : le serveur décide de tout.
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local joueur = Players.LocalPlayer
local monde = workspace:WaitForChild("Monde")
local messages = ReplicatedStorage:WaitForChild("MondeMessages")
local O = require(ReplicatedStorage:WaitForChild("MondeEcran"):WaitForChild("Outils")).pour(joueur)
local Definition = require(ReplicatedStorage:WaitForChild("MondeNature"):WaitForChild("Definition"))
local creer = O.creer
local rgb = Color3.fromRGB
local hasard = Random.new()

local dossier = creer("Folder", { Name = "Voyage", Parent = workspace })

local function racine()
	local perso = joueur.Character
	return perso and perso:FindFirstChild("HumanoidRootPart")
end

local function piece(props)
	props.Anchored, props.CanCollide, props.CanTouch, props.CanQuery, props.CastShadow =
		true, false, false, false, false
	props.Parent = props.Parent or dossier
	return creer("Part", props)
end

--------------------------------------------------------------------------------
-- Tyrolienne : le personnage suit le câble, suspendu par les mains
--------------------------------------------------------------------------------

local glisse = nil

local function lacher()
	if glisse then
		local h = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.PlatformStand = false
		end
		glisse = nil
		O.silence("vent")
	end
end

local function tyrolienne(m)
	local perso = joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	if not h then
		return
	end
	local cumul, long = { 0 }, 0
	for i = 2, #m.points do
		long += (m.points[i] - m.points[i - 1]).Magnitude
		cumul[i] = long
	end
	glisse = { points = m.points, cumul = cumul, long = long, duree = m.duree, debut = os.clock() }
	h.PlatformStand = true
	O.son("vent", true)
end

local function suivreCable(r)
	local t = (os.clock() - glisse.debut) / glisse.duree
	if t >= 1 then
		local n = #glisse.points
		local elan = (glisse.points[n] - glisse.points[n - 1]).Unit * 18
		lacher()
		r.AssemblyLinearVelocity = elan
		return
	end
	local s = glisse.long * (t * t * (2.2 - 1.2 * t)) -- départ doux
	local k = 2
	while k < #glisse.points and glisse.cumul[k] < s do
		k += 1
	end
	local a, b = glisse.points[k - 1], glisse.points[k]
	local p = a:Lerp(b, math.clamp((s - glisse.cumul[k - 1]) / (glisse.cumul[k] - glisse.cumul[k - 1]), 0, 1))
	local vers = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local balance = math.sin(os.clock() * 2.4) * 0.07
	r.CFrame = CFrame.lookAt(p, p + vers) * CFrame.Angles(0, 0, balance) * CFrame.new(0, -4.6, 0)
	r.AssemblyLinearVelocity = Vector3.new()
end

--------------------------------------------------------------------------------
-- Courants d'air chaud : une colonne de poussière dorée, qui soulève le planeur
--------------------------------------------------------------------------------

local LARGEUR, PORTEE, HAUTEUR = 26, 520, 230
local chauds = {}
do
	local f = monde:WaitForChild("Thermiques", 10)
	for i = 1, 40 do
		local p = f and f:GetAttribute("T" .. i)
		if not p then
			break
		end
		table.insert(chauds, { p = p })
	end
end

-- Vitesse de montée du planeur à cet endroit, ou nil. Utilisée par Ecran.client.
function O.portance(p)
	for _, c in chauds do
		local d = Vector3.new(p.X - c.p.X, 0, p.Z - c.p.Z).Magnitude
		if d < LARGEUR and p.Y > c.p.Y - 5 and p.Y < c.p.Y + HAUTEUR then
			return 30 * (1 - 0.6 * d / LARGEUR) * math.clamp((c.p.Y + HAUTEUR - p.Y) / 40, 0.1, 1)
		end
	end
	return nil
end

local function montrerChauds(p)
	for _, c in chauds do
		local pres = Vector3.new(p.X - c.p.X, 0, p.Z - c.p.Z).Magnitude < PORTEE
		if pres and not c.piece then
			c.piece = piece({
				Name = "AirChaud",
				Transparency = 1,
				Size = Vector3.new(LARGEUR * 1.3, 1, LARGEUR * 1.3),
				CFrame = CFrame.new(c.p + Vector3.new(0, 2, 0)),
			})
			creer("ParticleEmitter", {
				Texture = "rbxasset://textures/particles/sparkles_main.dds",
				Color = ColorSequence.new(rgb(255, 226, 160)),
				Size = NumberSequence.new(0.9, 0.3),
				Transparency = NumberSequence.new(0.35, 1),
				LightEmission = 0.7,
				Lifetime = NumberRange.new(6, 9),
				Speed = NumberRange.new(20, 26),
				RotSpeed = NumberRange.new(-60, 60),
				SpreadAngle = Vector2.new(4, 4),
				EmissionDirection = Enum.NormalId.Top,
				Rate = 9 * O.reglages.finesse,
				Parent = c.piece,
			})
		elseif not pres and c.piece then
			c.piece:Destroy()
			c.piece = nil
		end
	end
end

--------------------------------------------------------------------------------
-- Ce qui tourne : ailes de moulin, faisceaux de phare
--------------------------------------------------------------------------------

local function tourner(p, temps)
	for _, m in monde.Tournants:GetChildren() do
		local base, axe = m:GetAttribute("Base"), m:GetAttribute("Axe")
		if base and axe and m.PrimaryPart and (base.Position - p).Magnitude < 900 then
			m:PivotTo(base * CFrame.Angles(axe.X * temps, axe.Y * temps, axe.Z * temps))
		end
	end
end

--------------------------------------------------------------------------------
-- Montgolfières, voiliers et voitures
--------------------------------------------------------------------------------

local mobiles = {} -- { modele, pas(temps, dt) → CFrame }

local function placer(modele, cf)
	modele.PrimaryPart.CFrame = cf * modele:GetAttribute("Relatif")
end

local function ajouter(nom, f)
	local source = ReplicatedStorage:FindFirstChild("Lointain")
	local m = source and source:FindFirstChild(nom)
	if m and m.PrimaryPart then
		m = m:Clone()
		m:SetAttribute("Relatif", m.PrimaryPart.CFrame) -- de l'origine du modèle à sa pièce principale
		m.Parent = dossier
		table.insert(mobiles, { modele = m, pas = f })
	end
end

local function peupler()
	if Definition.mode ~= "nuits" and Definition.mode ~= "mine" then
		for k = 1, 3 do
			local r = Definition.taille * (0.14 + 0.09 * k)
			local a0, haut = k * 2.3, 250 + k * 45
			ajouter("ballon" .. k, function(temps)
				local a = a0 + temps * 5 / r
				return CFrame.new(math.cos(a) * r, haut + math.sin(temps * 0.12 + k) * 14, math.sin(a) * r)
					* CFrame.Angles(0, temps * 0.03, 0)
			end)
		end
	end
	local large = monde:FindFirstChild("Large")
	for k = 1, 3 do
		local l = large and large:GetAttribute("L" .. k)
		if l then
			ajouter("voilier", function(temps)
				local a = k * 2 + temps * 9 / l.Y
				return CFrame.new(
					l.X + math.cos(a) * l.Y,
					Definition.mer + math.sin(temps * 0.9 + k) * 0.35,
					l.Z + math.sin(a) * l.Y
				) * CFrame.Angles(0, -a + math.pi, 0) * CFrame.Angles(
					math.sin(temps * 0.7) * 0.03,
					0,
					math.sin(temps * 0.8 + k) * 0.06
				)
			end)
		end
	end
end

-- Voitures : elles roulent à droite, le long des boucles de la ville, et s'arrêtent devant un joueur.
local function circulation()
	local n = 0
	for _, tour in Definition.tours or {} do
		local points = table.clone(tour.points)
		table.insert(points, points[1])
		local cumul, long = { 0 }, 0
		for i = 2, #points do
			local a, b = points[i - 1], points[i]
			long += math.abs(b[1] - a[1]) + math.abs(b[2] - a[2])
			cumul[i] = long
		end
		local nombre = math.floor(long / 330)
		for k = 1, nombre do
			n += 1
			local s, v = long * k / nombre, 0
			local ici, cap = nil, nil
			ajouter("auto" .. (n % 6 + 1), function(_, dt)
				local r = racine()
				local devant = false
				if r and ici and cap then
					local e = r.CFrame.Position - ici
					local loin = e:Dot(cap)
					devant = loin > -4 and loin < 22 and (e - cap * loin).Magnitude < 6
				end
				v += math.clamp((if devant then 0 else 30) - v, -60 * dt, 14 * dt)
				s = (s + v * dt) % long
				local i = 2
				while cumul[i] < s do
					i += 1
				end
				local a, b = points[i - 1], points[i]
				local t = (s - cumul[i - 1]) / math.max(1, cumul[i] - cumul[i - 1])
				local dir = Vector3.new(b[1] - a[1], 0, b[2] - a[2]).Unit
				local droite = Vector3.new(-dir.Z, 0, dir.X)
				ici = Vector3.new(a[1] + (b[1] - a[1]) * t, tour.y, a[2] + (b[2] - a[2]) * t) + droite * 6
				cap = if cap then cap:Lerp(dir, math.min(1, dt * 5)) else dir
				if cap.Magnitude < 0.1 then
					cap = dir
				end
				return CFrame.lookAt(ici, ici + cap)
			end)
		end
	end
end

--------------------------------------------------------------------------------
-- Pas : son et poussière selon le sol
--------------------------------------------------------------------------------

local SOLS = {
	Sand = { rgb(222, 200, 150), 0.8 },
	Sandstone = { rgb(206, 160, 116), 0.95 },
	Snow = { rgb(244, 248, 252), 0.72 },
	Ground = { rgb(146, 118, 88), 0.85 },
	Mud = { rgb(110, 88, 66), 0.7 },
	Basalt = { rgb(92, 90, 92), 1 },
	LeafyGrass = { rgb(150, 150, 96), 0.82 },
	Grass = { rgb(150, 160, 110), 0.82 },
	Asphalt = { nil, 1.05 },
	Pavement = { nil, 1.08 },
	Cobblestone = { nil, 1.12 },
	WoodPlanks = { nil, 1.25 },
	Wood = { nil, 1.25 },
}
local poussiere = nil

local function marcher(r)
	local h = r.Parent:FindFirstChildOfClass("Humanoid")
	if not h then
		return
	end
	local v = r.AssemblyLinearVelocity
	local allure = Vector3.new(v.X, 0, v.Z).Magnitude
	local sol = SOLS[h.FloorMaterial.Name]
	local bruit = r:FindFirstChild("Running") -- son de marche fourni par Roblox
	if bruit and bruit:IsA("Sound") then
		bruit.PlaybackSpeed = (if sol then sol[2] else 1) * 1.6
	end
	if not poussiere or poussiere.Parent == nil or poussiere.Parent.Parent ~= r then
		local pied = creer("Attachment", { Name = "Pieds", Position = Vector3.new(0, -2.8, 0.6), Parent = r })
		poussiere = creer("ParticleEmitter", {
			Texture = "rbxasset://textures/particles/smoke_main.dds",
			Size = NumberSequence.new(0.5, 1.7),
			Transparency = NumberSequence.new(0.72, 1),
			Lifetime = NumberRange.new(0.4, 0.8),
			Speed = NumberRange.new(1, 2.5),
			SpreadAngle = Vector2.new(40, 40),
			LightInfluence = 1,
			Rate = 0,
			Parent = pied,
		})
	end
	if sol and sol[1] and allure > 20 and O.reglages.finesse > 1 then
		poussiere.Color = ColorSequence.new(sol[1])
		poussiere.Rate = math.min(22, allure * 0.5)
	else
		poussiere.Rate = 0
	end
end

--------------------------------------------------------------------------------
-- Arc-en-ciel : quand la pluie cesse en plein jour, à l'opposé du soleil
--------------------------------------------------------------------------------

local PLUIES = { pluie = true, orage = true }
local BANDES = {
	rgb(255, 70, 70),
	rgb(255, 150, 60),
	rgb(255, 230, 90),
	rgb(110, 220, 110),
	rgb(80, 180, 255),
	rgb(90, 100, 240),
	rgb(170, 90, 230),
}
local arc = nil
local meteo = monde:GetAttribute("Meteo")

local function surveillerPluie(p)
	local nouvelle = monde:GetAttribute("Meteo")
	local h = Lighting.ClockTime
	if nouvelle ~= meteo then
		local apres = PLUIES[meteo] and not PLUIES[nouvelle]
		meteo = nouvelle
		if apres and h > 7 and h < 17.5 and O.reglages.meteo and not arc then
			local cap = if h < 12 then 0 else math.pi -- le matin, le soleil est à l'est
			local ancre = piece({ Name = "ArcEnCiel", Transparency = 1, Size = Vector3.new(1, 1, 1) })
			arc = { ancre = ancre, cap = cap, fin = os.clock() + 100, bandes = {} }
			for k, c in BANDES do
				local rayon = 620 - k * 11
				local a = creer("Attachment", {
					CFrame = CFrame.new(-rayon, 0, 0) * CFrame.Angles(0, 0, math.pi / 2),
					Parent = ancre,
				})
				local b = creer("Attachment", {
					CFrame = CFrame.new(rayon, 0, 0) * CFrame.Angles(0, 0, -math.pi / 2),
					Parent = ancre,
				})
				arc.bandes[k] = creer("Beam", {
					Attachment0 = a,
					Attachment1 = b,
					-- une courbe de Bézier de poignée 4/3 du rayon dessine presque un demi-cercle
					CurveSize0 = rayon * 4 / 3,
					CurveSize1 = rayon * 4 / 3,
					Width0 = 12,
					Width1 = 12,
					Segments = 48,
					Color = ColorSequence.new(c),
					LightEmission = 0.6,
					LightInfluence = 0,
					FaceCamera = true,
					Transparency = NumberSequence.new(1),
					Parent = ancre,
				})
			end
		end
	end
	if arc then
		local reste = arc.fin - os.clock()
		if reste <= 0 then
			arc.ancre:Destroy()
			arc = nil
			return
		end
		arc.ancre.CFrame = CFrame.new(p.X, p.Y - 60, p.Z)
			* CFrame.Angles(0, arc.cap + math.pi / 2, 0)
			* CFrame.new(0, 0, -900)
		local voile = 1 - 0.32 * math.clamp(math.min(reste / 20, (100 - reste) / 12), 0, 1)
		for _, b in arc.bandes do
			b.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.16, voile),
				NumberSequenceKeypoint.new(0.84, voile),
				NumberSequenceKeypoint.new(1, 1),
			})
		end
	end
end

--------------------------------------------------------------------------------
-- Messages et boucle
--------------------------------------------------------------------------------

task.spawn(function()
	peupler()
	circulation()
end)

messages:WaitForChild("VersJoueur").OnClientEvent:Connect(function(m)
	if m.type == "tyrolienne" then
		tyrolienne(m)
	end
end)
joueur.CharacterAdded:Connect(lacher)

local temps, lent = hasard:NextNumber(0, 60), 1
RunService.RenderStepped:Connect(function(dt)
	temps += dt
	lent += dt
	local r = racine()
	if not r then
		return
	end
	if glisse then
		suivreCable(r)
	end
	local p = r.CFrame.Position
	tourner(p, temps)
	for _, m in mobiles do
		placer(m.modele, m.pas(temps, dt))
	end
	if lent > 0.25 then
		lent = 0
		montrerChauds(p)
		marcher(r)
		surveillerPluie(p)
	end
end)
