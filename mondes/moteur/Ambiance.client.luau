--[[
	Ambiance (client) : météo, couleurs selon l'heure, éclairs, aurores, étoiles filantes, oiseaux,
	papillons, lucioles et sons. Rien ici ne change le jeu : tout peut être coupé dans les réglages.
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local joueur = Players.LocalPlayer
local monde = workspace:WaitForChild("Monde")
local O = require(ReplicatedStorage:WaitForChild("MondeEcran"):WaitForChild("Outils")).pour(joueur)
local Definition = require(ReplicatedStorage:WaitForChild("MondeNature"):WaitForChild("Definition"))
local creer = O.creer
local hasard = Random.new()

local dossier = creer("Folder", { Name = "Ambiance", Parent = workspace })
local rgb = Color3.fromRGB

local function piece(props)
	props.Anchored, props.CanCollide, props.CanTouch, props.CanQuery, props.CastShadow =
		true, false, false, false, false
	props.Parent = props.Parent or dossier
	return creer("Part", props)
end

local function ici()
	local perso = joueur.Character
	local r = perso and perso:FindFirstChild("HumanoidRootPart")
	return r and r.CFrame.Position
end

local function nuit() -- 0 en plein jour, 1 en pleine nuit
	local h = Lighting.ClockTime
	return math.clamp(math.max((6.4 - h) / 1.4, (h - 17.8) / 1.4), 0, 1)
end

--------------------------------------------------------------------------------
-- Particules de météo : un plafond invisible suit le joueur
--------------------------------------------------------------------------------

local FUMEE, ETINCELLE =
	"rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/sparkles_main.dds"
local PLUIE = {
	texture = ETINCELLE,
	couleur = rgb(190, 208, 228),
	taille = 0.28,
	etire = 3,
	debit = 700,
	vie = 0.9,
	vitesse = 90,
	transparence = 0.45,
	poussee = Vector3.new(-6, -40, 0),
}
-- densite : air plus épais ; couvert : nuages ; gris : lumière plus faible ; vent : direction des particules
local TEMPS = {
	clair = { densite = 0, couvert = 0, gris = 0 },
	nuageux = { densite = 0.04, couvert = 0.35, gris = 0.12 },
	pluie = { densite = 0.1, couvert = 0.45, gris = 0.2, particules = PLUIE, son = "pluie" },
	orage = { densite = 0.13, couvert = 0.55, gris = 0.32, particules = PLUIE, eclairs = true, son = "pluie" },
	brume = { densite = 0.26, couvert = 0.2, gris = 0.06 },
	neige = {
		densite = 0.1,
		couvert = 0.4,
		gris = 0.04,
		particules = {
			texture = ETINCELLE,
			couleur = rgb(255, 255, 255),
			taille = 0.34,
			debit = 260,
			vie = 6,
			vitesse = 6,
			transparence = 0.1,
			poussee = Vector3.new(1, -1, 0.6),
		},
	},
	cendres = {
		densite = 0.12,
		couvert = 0.4,
		gris = 0.14,
		particules = {
			texture = FUMEE,
			couleur = rgb(92, 88, 88),
			taille = 0.3,
			debit = 170,
			vie = 6,
			vitesse = 6,
			transparence = 0.25,
			poussee = Vector3.new(0.8, -1, -0.8),
		},
	},
	sable = {
		densite = 0.24,
		couvert = 0.05,
		gris = 0.05,
		teinte = rgb(255, 226, 186),
		particules = {
			texture = FUMEE,
			couleur = rgb(214, 160, 106),
			taille = 5,
			debit = 26,
			vie = 4,
			vitesse = 8,
			transparence = 0.86,
			poussee = Vector3.new(26, -1, 6),
		},
	},
	feuilles = {
		densite = 0,
		couvert = 0.1,
		gris = 0,
		particules = {
			texture = FUMEE,
			couleur = rgb(214, 96, 40),
			taille = 0.45,
			debit = 60,
			vie = 6,
			vitesse = 5,
			transparence = 0,
			poussee = Vector3.new(5, -1, 2),
		},
	},
}

local plafond = piece({ Name = "Plafond", Transparency = 1, Size = Vector3.new(90, 1, 90) })
local emetteur = nil
local courant = TEMPS.clair
local sources = {} -- [ParticleEmitter] = débit normal

local meteo = nil
local function changer()
	meteo = monde:GetAttribute("Meteo") or "clair"
	courant = TEMPS[meteo] or TEMPS.clair
	if emetteur then
		sources[emetteur] = nil
		emetteur:Destroy()
		emetteur = nil
	end
	O.silence("vent")
	local p = courant.particules
	if not p or not O.reglages.meteo then
		return
	end
	emetteur = creer("ParticleEmitter", {
		Name = "Temps",
		Texture = p.texture,
		Color = ColorSequence.new(p.couleur),
		Size = NumberSequence.new(p.taille),
		Squash = NumberSequence.new(p.etire or 0),
		Orientation = if p.etire
			then Enum.ParticleOrientation.VelocityParallel
			else Enum.ParticleOrientation.FacingCamera,
		Transparency = NumberSequence.new(p.transparence),
		Lifetime = NumberRange.new(p.vie * 0.8, p.vie),
		Speed = NumberRange.new(p.vitesse),
		EmissionDirection = Enum.NormalId.Bottom,
		Rotation = NumberRange.new(0, if p.etire then 0 else 360),
		SpreadAngle = Vector2.new(if p.etire then 2 else 18, if p.etire then 2 else 18),
		Acceleration = p.poussee,
		LightInfluence = 0.8,
		Rate = p.debit * ({ 0.35, 0.7, 1 })[O.reglages.finesse],
		Parent = plafond,
	})
	sources[emetteur] = emetteur.Rate
	local vent = O.son("vent", true)
	if vent then
		vent.Volume = if courant.son then 0.22 else 0.12
	end
end
table.insert(O.auChangement, changer)

--------------------------------------------------------------------------------
-- Couleurs selon l'heure et la météo
--------------------------------------------------------------------------------

local air = Lighting:FindFirstChildOfClass("Atmosphere")
local nuages = workspace.Terrain:FindFirstChildOfClass("Clouds")
local base = {
	densite = air and air.Density or 0.3,
	brume = air and air.Haze or 1,
	couleur = air and air.Color or rgb(200, 210, 225),
	declin = air and air.Decay or rgb(120, 140, 170),
	couvert = nuages and nuages.Cover or 0.5,
}
local etalonnage = creer("ColorCorrectionEffect", { Name = "Heure", Parent = Lighting })
local eclair = creer("ColorCorrectionEffect", { Name = "Eclair", Parent = Lighting })

-- Teintes de la journée : { heure, teinte, saturation }
local HEURES = {
	{ 0, rgb(206, 218, 255), -0.1 },
	{ 5, rgb(214, 216, 248), -0.06 },
	{ 6.6, rgb(255, 226, 206), 0.06 }, -- aube rosée
	{ 9, rgb(255, 252, 244), 0.02 },
	{ 14, rgb(255, 255, 255), 0 },
	{ 16.6, rgb(255, 244, 222), 0.05 },
	{ 18, rgb(255, 214, 176), 0.1 }, -- heure dorée
	{ 19.4, rgb(214, 208, 244), -0.03 },
	{ 24, rgb(206, 218, 255), -0.1 },
}
local BLEU = rgb(58, 70, 104)
-- Couleur de l'air au ras de l'horizon, et brume en plus : { heure, couleur, force, brume }
local HORIZON = {
	{ 0, BLEU, 0, 0.02 },
	{ 4.8, rgb(150, 150, 190), 0.3, 0.07 },
	{ 6.4, rgb(255, 206, 176), 0.62, 0.11 }, -- brume du matin dans les creux
	{ 8.6, rgb(255, 236, 210), 0.2, 0.03 },
	{ 10.5, rgb(255, 255, 255), 0, 0 },
	{ 15.5, rgb(255, 240, 214), 0.05, 0 },
	{ 17.8, rgb(255, 188, 128), 0.6, 0.03 }, -- couchant
	{ 19, rgb(206, 140, 160), 0.5, 0.05 },
	{ 20.5, BLEU, 0, 0.03 },
	{ 24, BLEU, 0, 0.02 },
}
local NUITS = { rouge = rgb(255, 128, 112), etoiles = rgb(206, 226, 255) } -- nuits spéciales du jeu des nuits
local melange = { densite = 0, couvert = 0, gris = 0, teinte = rgb(255, 255, 255) }

-- Les deux lignes qui encadrent l'heure `h`, et la part de la seconde.
local function encadrer(table_, h)
	local a, b = table_[1], table_[#table_]
	for k = 1, #table_ - 1 do
		if h >= table_[k][1] and h <= table_[k + 1][1] then
			a, b = table_[k], table_[k + 1]
		end
	end
	return a, b, (h - a[1]) / math.max(0.01, b[1] - a[1])
end

local function colorer(dt, p)
	local h = Lighting.ClockTime
	local a, b, t = encadrer(HEURES, h)
	local k = math.min(1, dt / 6) -- le temps change en quelques secondes, jamais d'un coup
	for _, cle in { "densite", "couvert", "gris" } do
		melange[cle] += (courant[cle] - melange[cle]) * k
	end
	local lune = NUITS[monde:GetAttribute("NuitSpeciale") or ""]
	melange.teinte = melange.teinte:Lerp(lune or courant.teinte or rgb(255, 255, 255), k)
	local teinte = a[2]:Lerp(b[2], t)
	etalonnage.TintColor =
		Color3.new(teinte.R * melange.teinte.R, teinte.G * melange.teinte.G, teinte.B * melange.teinte.B)
	etalonnage.Saturation = a[3] + (b[3] - a[3]) * t - melange.gris * 0.5
	etalonnage.Brightness = -melange.gris * 0.16
	if air then
		local n = nuit()
		local c, d, u = encadrer(HORIZON, h)
		local force, matin = c[3] + (d[3] - c[3]) * u, c[4] + (d[4] - c[4]) * u
		-- en montant on sort de la brume : du sommet, le regard porte plus loin
		local altitude = math.clamp((p.Y - 60) / 340, 0, 1)
		air.Density = math.clamp((base.densite + matin) * (1 - 0.28 * altitude) + melange.densite, 0, 0.75)
		air.Haze = base.brume + (melange.densite + matin * (1 - altitude)) * 6
		local lueur = c[2]:Lerp(d[2], u)
		air.Color = base.couleur:Lerp(BLEU, n * 0.85):Lerp(lueur, force * (1 - melange.gris))
		air.Decay = base.declin:Lerp(BLEU, n * 0.85):Lerp(lueur, force * 0.45 * (1 - melange.gris))
	end
	if nuages then
		nuages.Cover = math.min(0.95, base.couvert + melange.couvert)
	end
end

--------------------------------------------------------------------------------
-- Éclairs
--------------------------------------------------------------------------------

local prochainEclair = 4

local function foudre(p)
	local a = hasard:NextNumber(0, math.pi * 2)
	local d = hasard:NextNumber(260, 700)
	local haut = Vector3.new(p.X + math.cos(a) * d, p.Y + 320, p.Z + math.sin(a) * d)
	local traits = {}
	for _ = 1, 9 do
		local bas = haut + Vector3.new(hasard:NextNumber(-26, 26), -38, hasard:NextNumber(-26, 26))
		table.insert(
			traits,
			piece({
				Name = "Foudre",
				Material = Enum.Material.Neon,
				Color = rgb(226, 232, 255),
				Size = Vector3.new(1.6, 1.6, (haut - bas).Magnitude),
				CFrame = CFrame.lookAt((haut + bas) / 2, bas),
			})
		)
		haut = bas
	end
	if O.reglages.mouvement then -- pas de flash pour qui a coupé les animations
		eclair.Brightness = 0.22
	end
	task.delay(0.09, function()
		eclair.Brightness = 0
	end)
	task.delay(0.22, function()
		for _, o in traits do
			o:Destroy()
		end
	end)
	task.delay(d / 340, function() -- le son arrive après la lumière
		O.son("tonnerre")
	end)
end

--------------------------------------------------------------------------------
-- Aurores et étoiles filantes
--------------------------------------------------------------------------------

local AURORES = { fjord = true, volcan = true, nuits = true }
local rubans = {}
if AURORES[Definition.nom] or Definition.aurore then
	local couleurs = { rgb(90, 255, 170), rgb(80, 220, 230), rgb(170, 110, 255) }
	for k = 1, 5 do
		local ancre = piece({ Name = "Aurore", Transparency = 1, Size = Vector3.new(1, 1, 1) })
		local a = creer("Attachment", { Position = Vector3.new(-900, 0, 0), Parent = ancre })
		local b = creer("Attachment", { Position = Vector3.new(900, 0, 0), Parent = ancre })
		local ruban = creer("Beam", {
			Attachment0 = a,
			Attachment1 = b,
			Width0 = 190,
			Width1 = 150,
			CurveSize0 = 320,
			CurveSize1 = -320,
			Segments = 40,
			LightEmission = 1,
			LightInfluence = 0,
			FaceCamera = false,
			Color = ColorSequence.new(couleurs[(k - 1) % 3 + 1], couleurs[k % 3 + 1]),
			Transparency = NumberSequence.new(1),
			Parent = ancre,
		})
		table.insert(rubans, { ancre = ancre, ruban = ruban, k = k, voile = 1 })
	end
end

local function animerAurores(p, temps)
	local force = if meteo == "clair" then nuit() else nuit() * 0.25
	for _, r in rubans do
		r.ancre.CFrame = CFrame.new(p.X, p.Y + 560 + r.k * 34, p.Z - 700 - r.k * 130)
			* CFrame.Angles(math.rad(70), math.sin(temps * 0.05 + r.k) * 0.25, 0)
		r.ruban.CurveSize0 = 320 + math.sin(temps * 0.21 + r.k * 1.7) * 160
		r.ruban.CurveSize1 = -320 + math.cos(temps * 0.17 + r.k) * 160
		local voile = 1 - force * (0.42 + 0.14 * math.sin(temps * 0.4 + r.k * 2))
		if math.abs(voile - r.voile) > 0.01 then
			r.voile = voile
			r.ruban.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.25, voile),
				NumberSequenceKeypoint.new(0.75, voile),
				NumberSequenceKeypoint.new(1, 1),
			})
		end
	end
end

local prochaineEtoile = 6
local function etoileFilante(p)
	local a = hasard:NextNumber(0, math.pi * 2)
	local depart = p + Vector3.new(math.cos(a) * 900, 620, math.sin(a) * 900)
	local arrivee = depart + Vector3.new(hasard:NextNumber(-420, 420), -170, hasard:NextNumber(-420, 420))
	local o = piece({
		Name = "Etoile",
		Material = Enum.Material.Neon,
		Color = rgb(255, 250, 226),
		Size = Vector3.new(2, 2, 60),
		CFrame = CFrame.lookAt(depart, arrivee),
	})
	O.glisser(o, 0.8, { CFrame = CFrame.lookAt(arrivee, arrivee + (arrivee - depart)), Transparency = 1 })
	task.delay(0.9, function()
		o:Destroy()
	end)
end

--------------------------------------------------------------------------------
-- Oiseaux
--------------------------------------------------------------------------------

local PLUMES = {
	peche = rgb(240, 240, 244),
	ville = rgb(236, 236, 240),
	jungle = rgb(206, 62, 48),
	nuits = rgb(26, 24, 30),
	dinos = rgb(120, 92, 66),
}
local volees = {}
for v = 1, 2 do
	local volee = { oiseaux = {}, angle = v * 2.4, rayon = 130 + v * 70, haut = 70 + v * 26, centre = Vector3.new() }
	for k = 1, 7 do
		local plume = Definition.plume
		local couleur = if plume then rgb(plume[1], plume[2], plume[3]) else PLUMES[Definition.nom] or rgb(52, 52, 60)
		local o = { decale = Vector3.new((k % 2 * 2 - 1) * k * 2.4, hasard:NextNumber(-2, 2), k * 3), phase = k * 0.7 }
		o.corps = piece({ Name = "Oiseau", Color = couleur, Size = Vector3.new(0.7, 0.6, 2.2) })
		o.ailes = {}
		for _, x in { -1, 1 } do
			table.insert(o.ailes, {
				x = x,
				piece = piece({ Name = "Aile", Color = couleur, Size = Vector3.new(2.6, 0.12, 1.1) }),
			})
		end
		volee.oiseaux[k] = o
	end
	volees[v] = volee
end

local function animerOiseaux(p, dt, temps)
	local montre = O.reglages.finesse > 1 and (nuit() < 0.6 or Definition.mode == "nuits")
	for _, v in volees do
		v.angle += dt * 26 / v.rayon
		v.centre = v.centre:Lerp(Vector3.new(p.X, p.Y + v.haut, p.Z), math.min(1, dt * 0.15))
		if (v.centre - p).Magnitude > 700 then
			v.centre = Vector3.new(p.X, p.Y + v.haut, p.Z)
		end
		local tete = v.centre
			+ Vector3.new(math.cos(v.angle), math.sin(temps * 0.3) * 0.08, math.sin(v.angle)) * v.rayon
		local cap = CFrame.lookAt(tete, tete + Vector3.new(-math.sin(v.angle), 0, math.cos(v.angle)))
			* CFrame.Angles(0, 0, 0.35)
		for _, o in v.oiseaux do
			local q = if montre then cap * CFrame.new(o.decale) else CFrame.new(0, -350, 0)
			o.corps.CFrame = q
			-- quelques battements, puis plané
			local bat = math.sin(temps * 9 + o.phase) * math.max(0, math.sin(temps * 0.8 + o.phase * 0.3)) * 0.8
			for _, a in o.ailes do
				a.piece.CFrame = q * CFrame.Angles(0, 0, a.x * bat) * CFrame.new(a.x * 1.5, 0.1, 0)
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Papillons le jour, lucioles la nuit
--------------------------------------------------------------------------------

local TEINTES = { rgb(255, 180, 60), rgb(110, 180, 255), rgb(250, 246, 236), rgb(236, 110, 160) }
local papillons = {}
for k = 1, 8 do
	local o = { phase = k * 1.9, point = nil, ailes = {} }
	for _, x in { -1, 1 } do
		table.insert(o.ailes, {
			x = x,
			piece = piece({ Name = "Papillon", Color = TEINTES[k % #TEINTES + 1], Size = Vector3.new(0.5, 0.04, 0.6) }),
		})
	end
	papillons[k] = o
end
local terre = RaycastParams.new()
terre.FilterType = Enum.RaycastFilterType.Include
terre.FilterDescendantsInstances = { workspace.Terrain }
local HERBE = { [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true }

local lucioles = creer("ParticleEmitter", {
	Name = "Lucioles",
	Texture = ETINCELLE,
	Color = ColorSequence.new(rgb(226, 255, 130)),
	Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, 0.32),
		NumberSequenceKeypoint.new(0.6, 0.08),
		NumberSequenceKeypoint.new(1, 0),
	}),
	LightEmission = 1,
	Lifetime = NumberRange.new(4, 7),
	Speed = NumberRange.new(0.4, 1.4),
	SpreadAngle = Vector2.new(180, 180),
	Rate = 0,
	Parent = piece({ Name = "Lucioles", Transparency = 1, Size = Vector3.new(80, 10, 80) }),
})

-- Pollen et poussières qui dérivent dans la lumière du jour
local pollen = creer("ParticleEmitter", {
	Name = "Pollen",
	Texture = ETINCELLE,
	Color = ColorSequence.new(rgb(255, 244, 214)),
	Size = NumberSequence.new(0.09),
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.45),
		NumberSequenceKeypoint.new(0.7, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	}),
	LightEmission = 0.4,
	LightInfluence = 1, -- à l'ombre, on ne les voit pas
	Lifetime = NumberRange.new(6, 10),
	Speed = NumberRange.new(0.3, 1.1),
	Acceleration = Vector3.new(0.12, -0.02, 0.05),
	SpreadAngle = Vector2.new(180, 180),
	Rate = 0,
	Parent = piece({ Name = "Pollen", Transparency = 1, Size = Vector3.new(56, 16, 56) }),
})

local function animerPapillons(p, dt, temps)
	local montre = nuit() < 0.4 and not courant.particules and O.reglages.finesse > 1
	for _, o in papillons do
		if o.point and (o.point - p).Magnitude > 60 then
			o.point = nil
		end
		o.attente = (o.attente or 0) - dt
		if montre and not o.point and o.attente <= 0 then
			o.attente = 1.5
			local a, d = hasard:NextNumber(0, math.pi * 2), hasard:NextNumber(12, 45)
			local t =
				workspace:Raycast(p + Vector3.new(math.cos(a) * d, 30, math.sin(a) * d), Vector3.new(0, -80, 0), terre)
			o.point = t and HERBE[t.Material] and t.Position or nil
		end
		for _, a in o.ailes do
			if o.point and montre then
				local q = o.point
					+ Vector3.new(
						math.sin(temps * 0.7 + o.phase) * 5,
						2.2 + math.sin(temps * 2.3 + o.phase) * 1.1,
						math.cos(temps * 0.9 + o.phase * 2) * 5
					)
				local bat = math.sin(temps * 16 + o.phase) * 1.1
				a.piece.CFrame = CFrame.new(q)
					* CFrame.Angles(0, temps * 0.8 + o.phase, 0)
					* CFrame.Angles(0, 0, a.x * bat)
					* CFrame.new(a.x * 0.27, 0, 0)
			elseif a.piece.CFrame.Position.Y > -300 then
				a.piece.CFrame = CFrame.new(0, -350, 0)
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Boucle
--------------------------------------------------------------------------------

changer()
local temps, lent = 0, 0
RunService.RenderStepped:Connect(function(dt)
	temps += dt
	lent += dt
	local p = ici()
	if not p then
		return
	end
	plafond.CFrame = CFrame.new(p.X, p.Y + 38, p.Z)
	animerOiseaux(p, dt, temps)
	animerPapillons(p, dt, temps)
	if lent < 0.15 then
		return
	end
	if (monde:GetAttribute("Meteo") or "clair") ~= meteo then
		changer()
	end
	colorer(lent, p)
	if #rubans > 0 then
		animerAurores(p, temps)
	end
	local n = nuit()
	lucioles.Parent.CFrame = CFrame.new(p.X, p.Y + 3, p.Z)
	lucioles.Rate = if n > 0.7 and not courant.particules and O.reglages.finesse > 1 then 14 else 0
	pollen.Parent.CFrame = CFrame.new(p.X, p.Y + 6, p.Z)
	pollen.Rate = if n < 0.3 and not courant.particules and O.reglages.finesse > 1 then 9 else 0
	-- à l'abri d'un toit, il ne pleut pas sur la tête du joueur
	if emetteur then
		local toit = workspace:Raycast(p + Vector3.new(0, 2, 0), Vector3.new(0, 34, 0))
		emetteur.Rate = if toit then 0 else sources[emetteur]
	end
	if courant.eclairs and O.reglages.meteo then
		prochainEclair -= lent
		if prochainEclair <= 0 then
			prochainEclair = hasard:NextNumber(5, 16)
			foudre(p)
		end
	end
	if n > 0.8 and not courant.particules then
		prochaineEtoile -= lent
		if prochaineEtoile <= 0 then
			prochaineEtoile = hasard:NextNumber(9, 26)
			etoileFilante(p)
		end
	end
	lent = 0
end)
