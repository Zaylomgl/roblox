--[[
	Boîte à outils de construction : pièces, maisons, ruines, arbres, animaux.
	Tout est fait de pièces Roblox et de matériaux intégrés : aucun modèle à importer.

	`o` désigne toujours un CFrame posé au sol, face vers -Z (l'avant d'un objet Roblox).
	`s` désigne un style : { mur, murM, bois, toit, toitM, pierre, pierreM, accent, lumiere, verre }.
]]

local roblox = require("@lune/roblox")
local CFrame, Vector3, Color3, Enum, Instance =
	roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum, roblox.Instance
local Chair = require("../moteur/Chair")
Chair.pierres, Chair.statues = require("../moteur/Pierres"), require("../moteur/Statues")
require("../moteur/Gens")(Chair)
require("../moteur/Pelages")(Chair)
require("../moteur/Sculptures")(Chair)
require("../moteur/Objets")(Chair)
require("../moteur/Places")(Chair)
require("../moteur/Monuments")(Chair)

local B = {}

local parent, hasard = nil, nil
local numero = 0 -- objets posés depuis B.graine : le même monde redonne toujours les mêmes formes
B.nombre = 0

function B.dans(objet)
	parent = objet
end

function B.courant() -- le dossier où l'on construit en ce moment
	return parent
end

-- Suite de nombres pseudo-aléatoires, toujours la même pour une graine donnée.
function B.graine(graine: number)
	numero, B.maisons = 0, 0
	B.emprises = {}
	local etat = graine % 2147483647
	hasard = function(a: number?, b: number?)
		etat = (etat * 48271 + 11) % 2147483647
		local v = etat / 2147483647
		return if a then a + (b :: number - a) * v else v
	end
	B.hasard = hasard
end

function B.rvb(c)
	return if typeof(c) == "Color3" then c else Color3.fromRGB(c[1], c[2], c[3])
end

function B.nuance(c, k: number) -- plus clair (k > 1) ou plus sombre
	return { math.clamp(c[1] * k, 0, 255), math.clamp(c[2] * k, 0, 255), math.clamp(c[3] * k, 0, 255) }
end

function B.sol(x, y, z, cap)
	return CFrame.new(x, y, z) * CFrame.Angles(0, cap or 0, 0)
end

-- Matériaux que le vrai Roblox rend presque noirs sur une pièce : ils ne gardent que 15 à 22 % de la
-- couleur demandée, contre 60 à 85 % pour les autres (nuancier mesuré dans Studio, 23/12/2026).
local ECLAIRCIS = { Fabric = "Carpet", LeafyGrass = "Carpet", Ground = "Slate" }

-- Pièce : taille { x, y, z }, position (CFrame), couleur, matériau, options.
function B.piece(taille, cf, couleur, materiau: string?, options)
	local o = options or {}
	local p = Instance.new(o.classe or "Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if o.forme then
		p.Shape = Enum.PartType[o.forme]
	end
	p.Size = Vector3.new(math.max(0.05, taille[1]), math.max(0.05, taille[2]), math.max(0.05, taille[3]))
	p.CFrame = cf
	p.Color = B.rvb(couleur)
	p.Material = Enum.Material[ECLAIRCIS[materiau] or materiau or "SmoothPlastic"]
	p.Transparency = o.transparence or 0
	p.CanCollide = o.solide ~= false
	-- une ombre de quelques centimètres ne se voit pas, mais elle se calcule à chaque image
	local grand = math.max(p.Size.X, p.Size.Y, p.Size.Z) > 1.5 and p.Size.Y > 0.25
	p.CastShadow = o.ombre ~= false and (o.transparence or 0) < 0.5 and grand
	p.CanTouch = false -- rien ne réagit au contact : tout passe par des distances
	p.CanQuery = p.CanCollide -- un rayon n'a pas à s'arrêter sur une fleur ou un rideau
	p.Reflectance = o.reflet or 0
	if o.nom then
		p.Name = o.nom
	end
	for cle, valeur in o.attributs or {} do
		p:SetAttribute(cle, valeur)
	end
	p.Parent = o.parent or parent
	B.nombre += 1
	return p
end
local piece = B.piece

-- Cylindre debout ; `r` rayon, `h` hauteur, `cf` au pied.
function B.colonne(r, h, cf, couleur, materiau, options)
	local o = table.clone(options or {})
	o.forme = "Cylinder"
	return piece(
		{ h, r * 2, r * 2 },
		cf * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
		couleur,
		materiau,
		o
	)
end

-- Milieu de a et b, tourné vers b. `CFrame.lookAt` ne sait pas viser droit vers le haut : dans Lune
-- il rend une orientation vide (NaN), et la pièce disparaît du jeu.
local function viser(a, b)
	local v = b - a
	if math.abs(v.X) + math.abs(v.Z) < 1e-4 * math.abs(v.Y) then
		return CFrame.new((a + b) / 2) * CFrame.Angles(if v.Y > 0 then math.pi / 2 else -math.pi / 2, 0, 0)
	end
	return CFrame.lookAt((a + b) / 2, b)
end

-- Barre entre deux points.
function B.barre(a, b, e, couleur, materiau, options)
	local v = b - a
	return piece({ e, e, v.Magnitude }, viser(a, b), couleur, materiau, options)
end
function B.tuyau(a, b, r, couleur, materiau, options)
	local o = table.clone(options or {})
	o.forme = "Cylinder"
	local v = b - a
	return piece({ v.Magnitude, r * 2, r * 2 }, viser(a, b) * CFrame.Angles(0, math.pi / 2, 0), couleur, materiau, o)
end

function B.boule(r, cf, couleur, materiau, options)
	local o = table.clone(options or {})
	o.forme = "Ball"
	return piece({ r * 2, r * 2, r * 2 }, cf, couleur, materiau, o)
end

function B.lumiere(objet, couleur, portee, force, ombres: boolean?)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = B.rvb(couleur), portee, force, ombres == true
	l.Parent = objet
	return l
end

function B.particules(objet, p)
	local e = Instance.new("ParticleEmitter")
	e.Texture = p.texture or "rbxasset://textures/particles/smoke_main.dds"
	e.Color = roblox.ColorSequence.new(B.rvb(p.couleur))
	e.Size = roblox.NumberSequence.new(p.taille[1], p.taille[2])
	e.Transparency = roblox.NumberSequence.new({
		roblox.NumberSequenceKeypoint.new(0, 1),
		roblox.NumberSequenceKeypoint.new(0.2, p.transparence or 0.5),
		roblox.NumberSequenceKeypoint.new(1, 1),
	})
	e.Lifetime = roblox.NumberRange.new(p.vie[1], p.vie[2])
	e.Speed = roblox.NumberRange.new(p.vitesse[1], p.vitesse[2])
	e.Rate, e.LightEmission = p.debit, p.eclat or 0
	e.SpreadAngle = roblox.Vector2.new(p.angle or 12, p.angle or 12)
	e.Acceleration = Vector3.new(0, p.poussee or 0, 0)
	e.Parent = objet
	return e
end

-- Encre lisible sur une planche de cette couleur : claire sur le bois sombre, foncée sur le bois peint.
function B.encre(planche)
	local clarte = 0
	for k, part in { 0.2126, 0.7152, 0.0722 } do
		clarte += part * (math.min(255, planche[k]) / 255) ^ 2.2
	end
	return if clarte > 0.21 then Color3.fromRGB(28, 38, 50) else Color3.fromRGB(252, 246, 228)
end

-- Panneau de texte sur une planche.
function B.ecriteau(o, texte: string, s)
	B.barre((o * CFrame.new(-3.4, 0, 0)).Position, (o * CFrame.new(-3.4, 5.8, 0)).Position, 0.5, s.bois, "Wood")
	B.barre((o * CFrame.new(3.4, 0, 0)).Position, (o * CFrame.new(3.4, 5.8, 0)).Position, 0.5, s.bois, "Wood")
	local p = piece({ 6.4, 2.2, 0.35 }, o * CFrame.new(0, 4.3, 0), B.nuance(s.bois, 1.25), "WoodPlanks")
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui")
		g.Face = face
		g.CanvasSize = roblox.Vector2.new(512, 176)
		local t = Instance.new("TextLabel")
		t.Size = roblox.UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.Garamond
		t.TextScaled = true
		t.TextColor3 = B.encre(B.nuance(s.bois, 1.25))
		t.TextStrokeTransparency = 1
		t.Text = texte
		t.Parent = g
		g.Parent = p
	end
	return p
end

-- Flèches de direction : `noms` = { { fr, en, cote } }, cote -1 à gauche, 1 à droite.
function B.direction(o, noms, s)
	return B.modele("Panneau", function()
		local mat = B.colonne(0.34, 3.4 + #noms * 1.7, o * CFrame.new(0, -0.6, 0), B.nuance(s.bois, 0.8), "Wood")
		for k, n in noms do
			local q = o * CFrame.new(n[3] * 0.9, 2.2 + #noms * 1.7 - k * 1.7, -0.4)
			local p = piece({ 6.6, 1.4, 0.3 }, q, B.nuance(s.bois, 1.3), "WoodPlanks")
			piece(
				{ 1, 1, 0.3 },
				q * CFrame.new(n[3] * 3.3, 0, 0) * CFrame.Angles(0, 0, math.pi / 4),
				B.nuance(s.bois, 1.3),
				"WoodPlanks"
			)
			local g = Instance.new("SurfaceGui")
			g.Face, g.CanvasSize = Enum.NormalId.Front, roblox.Vector2.new(528, 112)
			local t = Instance.new("TextLabel")
			t.Size, t.Position = roblox.UDim2.fromScale(0.94, 0.8), roblox.UDim2.fromScale(0.03, 0.1)
			t.BackgroundTransparency, t.TextScaled = 1, true
			t.Font, t.TextColor3 = Enum.Font.Garamond, B.encre(B.nuance(s.bois, 1.3))
			t.TextStrokeTransparency = 1
			t.Text = n[2]
			t:SetAttribute("Fr", n[1])
			t.Parent = g
			g.Parent = p
		end
		return mat
	end)
end

-- Tableau d'affichage : un titre et `lignes` lignes nommées Ligne1, Ligne2… remplies par le jeu.
function B.tableau(p, titre: string, lignes: number)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.CanvasSize = roblox.Vector2.new(640, math.floor(640 * p.Size.Y / p.Size.X))
	for k = 0, lignes do
		local t = Instance.new("TextLabel")
		t.Name = if k == 0 then "Titre" else "Ligne" .. k
		t.Size = roblox.UDim2.fromScale(0.92, 0.86 / (lignes + 1))
		t.Position = roblox.UDim2.fromScale(0.04, 0.05 + k * 0.9 / (lignes + 1))
		t.BackgroundTransparency, t.TextScaled = 1, true
		t.Font = Enum.Font.GothamBold
		t.TextXAlignment = if k == 0 then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
		t.TextColor3 = if k == 0 then Color3.fromRGB(255, 206, 96) else Color3.fromRGB(240, 240, 246)
		t.Text = if k == 0 then titre elseif lignes >= 10 then `{k}.  · · ·` else "" -- jamais une ardoise vide
		t.Parent = g
	end
	g.Parent = p
	return g
end

--------------------------------------------------------------------------------
-- Végétation en pièces
--------------------------------------------------------------------------------

-- Arbre décrit par Relief (R.arbres) : tronc, branches, et feuillage quand il est en pièces.
function B.arbre(a, e, couleurs)
	local h, r = a.hauteur, a.rayon
	local o = CFrame.new(a.x, a.y - 1.5, a.z) * CFrame.Angles(0, a.tour, 0)
	local tronc = e.couleurTronc or { 90, 70, 54 }
	local feuille = couleurs[e.matiere or "LeafyGrass"] or { 80, 110, 60 }
	if e.modele == "palmier" then
		local p, incline = o, 0.05 + 0.13 * (r % 1)
		local nb = 5
		for k = 1, nb do
			p *= CFrame.Angles(incline * (if k < 4 then 1 else -0.55), 0, 0)
			B.colonne(1.05 - k * 0.07, h / nb + 0.6, p, B.nuance(tronc, if k % 2 == 0 then 0.9 else 1.05), "Wood")
			p *= CFrame.new(0, h / nb, 0)
		end
		for k = 0, 7 do
			local q = p
				* CFrame.Angles(0, k * math.pi * 2 / 8 + 0.2 * (k % 2), 0)
				* CFrame.Angles(0.34 - 0.16 * (k % 3), 0, 0)
			for m = 0, 1 do -- palme : deux segments qui retombent
				local l = r * 0.58
				piece(
					{ 2.8 - m * 1, 0.22, l },
					q * CFrame.new(0, 0, -l / 2),
					B.nuance(feuille, 1.05 + 0.1 * (k % 3) - m * 0.06),
					"Grass",
					{ solide = false }
				)
				q = q * CFrame.new(0, 0, -l + 0.2) * CFrame.Angles(-0.42, 0, 0)
			end
		end
		for k = 0, 2 do
			B.boule(
				0.62,
				p * CFrame.Angles(0, k * 2.1, 0) * CFrame.new(0, -0.7, -0.9),
				{ 96, 66, 42 },
				"Wood",
				{ solide = false }
			)
		end
	elseif e.modele == "cactus" then
		local c = { 86, 112, 66 }
		B.colonne(1.5, h, o, c, "Grass")
		B.boule(1.5, o * CFrame.new(0, h, 0), c, "Grass")
		for k = 1, 2 do
			local cote = if k == 1 then 1 else -1
			local y = h * (0.32 + 0.16 * k)
			local a1 = (o * CFrame.new(0, y, 0)).Position
			local a2 = (o * CFrame.new(cote * 3.4, y + 0.6, 0)).Position
			B.tuyau(a1, a2, 0.95, c, "Grass")
			B.boule(0.95, CFrame.new(a2), c, "Grass")
			B.colonne(0.95, h * 0.3, CFrame.new(a2), c, "Grass")
			B.boule(0.95, CFrame.new(a2 + Vector3.new(0, h * 0.3, 0)), c, "Grass")
		end
	elseif e.port == "cone" then
		if not a.proche then
			return
		end
		B.colonne(h * 0.013 + 0.25, h * 0.9, o, tronc, "Wood")
		local etages = 7
		for k = 0, etages - 1 do -- sapin : couronnes de branches qui retombent
			local t = k / (etages - 1)
			local l = r * (1.2 - 0.95 * t)
			local y = h * (0.16 + 0.8 * t)
			local nb = if k < 4 then 5 else 4
			for m = 0, nb - 1 do
				local q = o
					* CFrame.new(0, y, 0)
					* CFrame.Angles(0, m * math.pi * 2 / nb + k * 0.55, 0)
					* CFrame.Angles(-0.62 + 0.15 * t, 0, B.hasard(-0.16, 0.16))
				local c = B.nuance(feuille, 0.86 + 0.3 * t + 0.08 * (m % 2))
				piece(
					{ l * 0.5, 0.45, l * B.hasard(0.88, 1.12) },
					q * CFrame.new(0, 0, -l / 2),
					c,
					"Grass",
					{ solide = false }
				)
				if e.neige and k > 3 then
					piece(
						{ l * 0.42, 0.3, l * 0.8 },
						q * CFrame.new(0, 0.38, -l * 0.5),
						{ 236, 242, 250 },
						"Snow",
						{ solide = false }
					)
				end
			end
		end
		piece({ 1, h * 0.09, 1 }, o * CFrame.new(0, h * 0.99, 0), B.nuance(feuille, 1.15), "Grass", { solide = false })
	else
		if not a.proche then
			return
		end
		-- feuillu : tronc effilé, racines, deux ou trois branches maîtresses vers le houppier
		local gros = h * 0.022 + 0.5
		B.colonne(gros, h * 0.42, o, tronc, "Wood")
		local haut = o * CFrame.new(0, h * 0.4, 0) * CFrame.Angles(0.06, 0, 0.05)
		B.colonne(gros * 0.78, h * 0.34, haut, B.nuance(tronc, 1.05), "Wood")
		for k = 0, 2 do
			local q = o * CFrame.new(0, h * 0.34, 0) * CFrame.Angles(0, k * 2.1 + 0.4, 0) * CFrame.Angles(-0.75, 0, 0)
			B.colonne(gros * 0.45, h * 0.32, q, B.nuance(tronc, 0.95), "Wood", { solide = false })
			B.barre(
				(o * CFrame.new(0, 2.6, 0)).Position,
				(o * CFrame.Angles(0, k * 2.1, 0) * CFrame.new(0, 0.6, -gros * 2.6)).Position,
				gros * 0.9,
				B.nuance(tronc, 0.88),
				"Wood",
				{ solide = false }
			)
		end
	end
end

--------------------------------------------------------------------------------
-- Petits objets
--------------------------------------------------------------------------------

function B.lampadaire(o, s)
	B.colonne(0.75, 0.6, o, s.pierre, s.pierreM)
	B.colonne(0.24, 9, o, B.nuance(s.bois, 0.7), "Wood")
	B.barre(
		(o * CFrame.new(0, 8.6, 0)).Position,
		(o * CFrame.new(0, 8.9, -1.9)).Position,
		0.3,
		B.nuance(s.bois, 0.7),
		"Wood"
	)
	local v = piece({ 1, 1.4, 1 }, o * CFrame.new(0, 7.7, -1.8), s.lumiere, "Neon", { solide = false, nom = "Lampe" })
	piece({ 1.5, 0.25, 1.5 }, o * CFrame.new(0, 8.5, -1.8), { 40, 38, 40 }, "Metal")
	B.lumiere(v, s.lumiere, 26, 1.4)
end

function B.lanterne(o, s) -- lanterne de pierre
	B.colonne(1.1, 0.6, o, s.pierre, s.pierreM)
	B.colonne(0.45, 3, o, s.pierre, s.pierreM)
	piece({ 2, 0.4, 2 }, o * CFrame.new(0, 3.1, 0), s.pierre, s.pierreM)
	local v = piece({ 1.1, 1.1, 1.1 }, o * CFrame.new(0, 3.9, 0), s.lumiere, "Neon", { nom = "Lampe" })
	piece(
		{ 2.6, 0.45, 2.6 },
		o * CFrame.new(0, 4.7, 0) * CFrame.Angles(0, 0.78, 0),
		B.nuance(s.pierre, 0.85),
		s.pierreM
	)
	B.boule(0.4, o * CFrame.new(0, 5.1, 0), s.pierre, s.pierreM)
	B.lumiere(v, s.lumiere, 16, 1)
end

function B.banc(o, s)
	for k = 0, 2 do
		piece({ 5.4, 0.25, 0.62 }, o * CFrame.new(0, 1.7, -0.7 + k * 0.7), B.nuance(s.bois, 1.1), "WoodPlanks")
	end
	piece(
		{ 5.4, 1.1, 0.25 },
		o * CFrame.new(0, 2.8, 1.05) * CFrame.Angles(0.18, 0, 0),
		B.nuance(s.bois, 1.1),
		"WoodPlanks"
	)
	for _, x in { -2.2, 2.2 } do
		piece({ 0.4, 1.6, 1.8 }, o * CFrame.new(x, 0.8, 0), B.nuance(s.bois, 0.7), "Wood")
	end
end

function B.tonneau(o, s)
	B.colonne(1.15, 2.9, o, s.bois, "WoodPlanks")
	for _, y in { 0.5, 2.1 } do
		B.colonne(1.22, 0.25, o * CFrame.new(0, y, 0), { 70, 68, 70 }, "Metal")
	end
end

function B.caisse(o, s, t: number?)
	local c = t or 2.6
	piece({ c, c, c }, o * CFrame.new(0, c / 2, 0), B.nuance(s.bois, 1.15), "WoodPlanks")
	for _, y in { 0.16, c - 0.16 } do
		piece({ c + 0.16, 0.32, c + 0.16 }, o * CFrame.new(0, y, 0), B.nuance(s.bois, 0.8), "Wood")
	end
end

function B.cloture(a, b, s) -- barrière de bois entre deux points posés au sol
	local v = b - a
	local nb = math.max(1, math.floor(v.Magnitude / 6))
	for k = 0, nb do
		local p = a + v * (k / nb)
		B.barre(p - Vector3.new(0, 1, 0), p + Vector3.new(0, 3.2, 0), 0.5, s.bois, "Wood")
	end
	for _, y in { 1.3, 2.6 } do
		B.barre(a + Vector3.new(0, y, 0), b + Vector3.new(0, y, 0), 0.3, B.nuance(s.bois, 1.1), "Wood")
	end
end

function B.feu(o, grand: number?)
	local k = grand or 1
	for n = 0, 8 do
		local q = o * CFrame.Angles(0, n * math.pi * 2 / 9, 0) * CFrame.new(0, 0.4 * k, -2.5 * k)
		piece({ 1.5 * k, 1.1 * k, 1.1 * k }, q * CFrame.Angles(0.2, n, 0.1), { 104, 102, 100 }, "Slate")
	end
	for n = 0, 4 do
		local q = o * CFrame.new(0, 0.7 * k, 0) * CFrame.Angles(0, n * 1.26, 0) * CFrame.Angles(-1.05, 0, 0)
		B.colonne(0.32 * k, 2.6 * k, q * CFrame.new(0, -0.6 * k, 0), { 66, 46, 36 }, "Wood")
	end
	local braise = B.boule(
		0.9 * k,
		o * CFrame.new(0, 0.7 * k, 0),
		{ 255, 122, 40 },
		"Neon",
		{ solide = false, nom = "Flamme" }
	)
	B.lumiere(braise, { 255, 150, 70 }, 40 * k, 2.2, true)
	B.particules(braise, {
		texture = "rbxasset://textures/particles/fire_main.dds",
		couleur = { 255, 146, 58 },
		taille = { 2.6 * k, 0.4 },
		vie = { 0.6, 1.1 },
		vitesse = { 4 * k, 7 * k },
		debit = 34,
		eclat = 0.8,
		transparence = 0.2,
		angle = 10,
	})
	B.particules(braise, {
		couleur = { 90, 88, 90 },
		taille = { 1.5 * k, 7 * k },
		vie = { 3, 5 },
		vitesse = { 4, 7 },
		debit = 5,
		transparence = 0.75,
		angle = 8,
	})
	return braise
end

function B.rocher(o, r, couleur, materiau)
	for k = 0, 2 do
		local t = r * (1.5 - 0.35 * k)
		piece(
			{ t, t * hasard(0.6, 0.9), t * hasard(0.8, 1.1) },
			o
				* CFrame.new(hasard(-0.35, 0.35) * r, t * 0.22, hasard(-0.35, 0.35) * r)
				* CFrame.Angles(hasard(-0.4, 0.4), hasard(0, 6), hasard(-0.4, 0.4)),
			B.nuance(couleur, hasard(0.88, 1.1)),
			materiau
		)
	end
end

function B.barque(o, s)
	local c = B.nuance(s.bois, 1.1)
	piece({ 3, 0.4, 9 }, o * CFrame.new(0, 0.5, 0), c, "WoodPlanks")
	for _, x in { -1, 1 } do
		piece({ 0.35, 1.7, 9 }, o * CFrame.new(x * 1.75, 1.2, 0) * CFrame.Angles(0, 0, -x * 0.32), c, "WoodPlanks")
		piece(
			{ 0.35, 1.7, 3.6 },
			o * CFrame.new(x * 0.95, 1.35, -5.8) * CFrame.Angles(0, -x * 0.52, -x * 0.32),
			c,
			"WoodPlanks"
		)
	end
	piece({ 3.6, 1.6, 0.35 }, o * CFrame.new(0, 1.2, 4.5), c, "WoodPlanks")
	piece({ 3.4, 0.25, 1.1 }, o * CFrame.new(0, 1.5, 1.2), B.nuance(c, 0.8), "Wood")
	piece({ 3.4, 0.25, 1.1 }, o * CFrame.new(0, 1.5, -2), B.nuance(c, 0.8), "Wood")
end

function B.etal(o, s, couleur) -- étal de marché
	piece({ 8, 0.4, 3.6 }, o * CFrame.new(0, 3, 0), s.bois, "WoodPlanks")
	piece({ 8, 2.8, 0.3 }, o * CFrame.new(0, 1.5, -1.6), B.nuance(s.bois, 0.85), "WoodPlanks")
	for _, x in { -3.8, 3.8 } do
		for _, z in { -1.6, 2.6 } do
			B.barre(
				(o * CFrame.new(x, 0, z)).Position,
				(o * CFrame.new(x, 8.2 - (z + 1.6) * 0.25, z)).Position,
				0.35,
				B.nuance(s.bois, 0.75),
				"Wood"
			)
		end
	end
	for k = 0, 5 do -- toile rayée, avec son bord qui tombe
		local teinte = if k % 2 == 0 then couleur else { 236, 230, 216 }
		local q = o * CFrame.new(-3.75 + k * 1.5, 7.9, 0.2) * CFrame.Angles(0.2, 0, 0)
		piece({ 1.5, 0.15, 6.4 }, q, teinte, "Carpet", { solide = false })
		piece(
			{ 1.4, 0.9, 0.12 },
			q * CFrame.new(0, -0.4, -3.2) * CFrame.Angles(-0.2, 0, 0),
			B.nuance(teinte, 0.92),
			"Carpet",
			{ solide = false }
		)
	end
	for k = 0, 9 do -- quelques fruits : la belle version (moteur/Objets) a tout l'étalage
		local r = hasard(0.35, 0.55) -- tiré à chaque tour, pour ne pas décaler le reste du décor
		if k % 2 == 0 then
			B.boule(
				r * 1.3,
				o * CFrame.new(-3.2 + k * 0.8, 3.6, (k % 4) * 0.5 - 0.4),
				({ { 206, 70, 50 }, { 226, 160, 60 }, { 120, 160, 70 } })[k % 3 + 1],
				"SmoothPlastic",
				{ solide = false }
			)
		end
	end
end

function B.puits(o, s)
	for n = 0, 9 do
		piece(
			{ 2.1, 2.6, 0.9 },
			o * CFrame.Angles(0, n * math.pi / 5, 0) * CFrame.new(0, 1.3, -2.9),
			B.nuance(s.pierre, 0.9 + 0.05 * (n % 3)),
			s.pierreM
		)
	end
	B.colonne(2.6, 0.2, o * CFrame.new(0, 1.4, 0), { 40, 74, 86 }, "Glass", { reflet = 0.3 })
	for _, x in { -2.9, 2.9 } do
		B.barre((o * CFrame.new(x, 0, 0)).Position, (o * CFrame.new(x, 7.4, 0)).Position, 0.5, s.bois, "Wood")
	end
	B.toit(o * CFrame.new(0, 7, 0), 8, 5.4, 2.6, s, 0.4)
	B.tuyau((o * CFrame.new(-2.9, 5.6, 0)).Position, (o * CFrame.new(2.9, 5.6, 0)).Position, 0.3, s.bois, "Wood")
end

--------------------------------------------------------------------------------
-- Bâtiments
--------------------------------------------------------------------------------

local Details = require("./details")(B)
B.toit, B.pyramide, B.cone = Details.toit, Details.pyramide, Details.cone
local toitJaponais = Details.toitJaponais

local function pignons(o, l, p, h, couleur, materiau)
	for _, x in { -l / 2 + 0.3, l / 2 - 0.3 } do
		piece({ 0.6, h, p / 2 }, o * CFrame.new(x, h / 2, -p / 4), couleur, materiau, { classe = "WedgePart" })
		piece(
			{ 0.6, h, p / 2 },
			o * CFrame.new(x, h / 2, p / 4) * CFrame.Angles(0, math.pi, 0),
			couleur,
			materiau,
			{ classe = "WedgePart" }
		)
	end
end

-- Mur le long de X avec ouvertures { { x, y, largeur, hauteur, "porte" | "fenetre" }, … }.
local function mur(o, l, h, ouvertures, couleur, materiau, s)
	table.sort(ouvertures, function(a, b)
		return a[1] < b[1]
	end)
	local x = -l / 2
	for _, v in ouvertures do
		local gauche, droite, bas, haut = v[1] - v[3] / 2, v[1] + v[3] / 2, v[2], v[2] + v[4]
		if gauche > x then
			piece({ gauche - x, h, 0.6 }, o * CFrame.new((gauche + x) / 2, h / 2, 0), couleur, materiau)
		end
		if bas > 0.05 then
			piece({ v[3], bas, 0.6 }, o * CFrame.new(v[1], bas / 2, 0), couleur, materiau)
		end
		if haut < h - 0.05 then
			piece({ v[3], h - haut, 0.6 }, o * CFrame.new(v[1], (h + haut) / 2, 0), couleur, materiau)
		end
		for _, c in { { gauche, 0.35, v[4] }, { droite, 0.35, v[4] } } do
			piece({ c[2], c[3], 0.9 }, o * CFrame.new(c[1], bas + v[4] / 2, 0), s.bois, "Wood", { solide = false })
		end
		piece({ v[3] + 0.7, 0.35, 0.95 }, o * CFrame.new(v[1], haut, 0), s.bois, "Wood", { solide = false })
		if v[5] == "fenetre" then
			piece({ v[3] + 0.7, 0.3, 1.2 }, o * CFrame.new(v[1], bas, 0), s.bois, "Wood", { solide = false })
			piece(
				{ v[3], v[4], 0.14 },
				o * CFrame.new(v[1], bas + v[4] / 2, 0),
				s.verre or { 255, 214, 150 },
				"Glass",
				{ transparence = 0.35, reflet = 0.1, nom = "Vitre" }
			)
			piece({ 0.18, v[4], 0.3 }, o * CFrame.new(v[1], bas + v[4] / 2, 0), s.bois, "Wood", { solide = false })
			piece({ v[3], 0.18, 0.3 }, o * CFrame.new(v[1], bas + v[4] / 2, 0), s.bois, "Wood", { solide = false })
			for _, c in if s.abandon then {} else { -1, 1 } do -- rideaux, côté pièce
				piece(
					{ v[3] * 0.24, v[4], 0.1 },
					o * CFrame.new(v[1] + c * v[3] * 0.38, bas + v[4] / 2, 0.34),
					s.rideau or { 232, 222, 202 },
					"Carpet",
					{ solide = false, ombre = false }
				)
			end
		end
		x = droite
	end
	if x < l / 2 then
		piece({ l / 2 - x, h, 0.6 }, o * CFrame.new((x + l / 2) / 2, h / 2, 0), couleur, materiau)
	end
end

-- Mobilier d'une maison : cheminée allumée, table servie, bibliothèque, cuisine, tapis, tableau.
local TRANCHES = { { 150, 60, 50 }, { 60, 96, 130 }, { 196, 156, 70 }, { 84, 116, 76 }, { 120, 80, 120 } }
local function meubler(base, l, p, s, k)
	local clair, libre = B.nuance(s.bois, 1.35), { solide = false }
	local gauche, fond = -l / 2 + 1.2, p / 2 - 1.2
	piece({ l * 0.36, 0.08, p * 0.4 }, base * CFrame.new(-l * 0.04, 0.24, -p * 0.08), s.accent, "Carpet", libre)
	piece(
		{ l * 0.3, 0.09, p * 0.33 },
		base * CFrame.new(-l * 0.04, 0.25, -p * 0.08),
		B.nuance(s.accent, 1.35),
		"Carpet",
		libre
	)
	if s.abandon then -- village déserté : les meubles sont partis
		return
	end
	-- chaises et repas
	for _, z in { -1, 1 } do
		local c = base * CFrame.new(-l * 0.2, 0, p * 0.1 + z * 2.5) * CFrame.Angles(0, if z > 0 then 0 else math.pi, 0)
		piece({ 1.5, 0.25, 1.5 }, c * CFrame.new(0, 1.7, 0), clair, "WoodPlanks", libre)
		piece({ 1.5, 2, 0.22 }, c * CFrame.new(0, 2.8, 0.65), clair, "WoodPlanks", libre)
		piece({ 1.3, 1.6, 1.3 }, c * CFrame.new(0, 0.9, 0), B.nuance(s.bois, 0.8), "Wood", libre)
		B.colonne(
			0.5,
			0.12,
			base * CFrame.new(-l * 0.2, 3.2, p * 0.1 + z * 0.8),
			{ 238, 234, 226 },
			"SmoothPlastic",
			libre
		)
	end
	B.colonne(0.28, 0.7, base * CFrame.new(-l * 0.2 + 1.3, 3.2, p * 0.1), { 196, 120, 60 }, "SmoothPlastic", libre)
	-- bibliothèque au fond
	local b = base * CFrame.new(-l * 0.02, 0, fond)
	piece({ 4.4, 6, 0.3 }, b * CFrame.new(0, 3.2, 0.5), B.nuance(s.bois, 0.75), "WoodPlanks", libre)
	for n = 0, 3 do
		piece({ 4.4, 0.2, 1.2 }, b * CFrame.new(0, 0.6 + n * 1.8, 0), clair, "WoodPlanks", libre)
		if n < 3 then
			for m = 0, 2 do
				piece(
					{ 1.1, 1.1 + ((n + m + k) % 3) * 0.15, 0.8 },
					b * CFrame.new(-1.4 + m * 1.35, 1.3 + n * 1.8, 0),
					TRANCHES[(n * 2 + m + k) % 5 + 1],
					"Carpet",
					libre
				)
			end
		end
	end
	-- âtre de pierre et sa braise
	local a = base * CFrame.new(l * 0.28, 0, fond + 0.1)
	for _, x in { -1.5, 1.5 } do
		piece({ 0.8, 3.4, 1.4 }, a * CFrame.new(x, 1.9, 0), s.pierre, s.pierreM)
	end
	piece({ 4.4, 0.6, 1.8 }, a * CFrame.new(0, 3.8, 0), clair, "Wood", libre)
	local braise = piece({ 1.8, 0.5, 0.8 }, a * CFrame.new(0, 0.6, 0.1), { 255, 120, 40 }, "Neon", libre)
	B.lumiere(braise, { 255, 150, 70 }, 14, 1.2)
	-- cuisine le long du mur de gauche
	local c = base * CFrame.new(gauche, 0, p * 0.24)
	piece({ 1.8, 2.8, p * 0.3 }, c * CFrame.new(0, 1.6, 0), B.nuance(s.bois, 1.1), "WoodPlanks")
	piece({ 2, 0.25, p * 0.3 + 0.2 }, c * CFrame.new(0, 3.1, 0), s.pierre, s.pierreM, libre)
	for n = 0, 1 do
		B.colonne(
			0.4,
			0.6,
			c * CFrame.new(0, 3.2, -0.8 + n * 1.5),
			if n == 0 then { 70, 70, 76 } else { 176, 96, 60 },
			"Metal",
			libre
		)
	end
	-- tableau, lampe de chevet et table de nuit
	piece({ 0.15, 2, 2.8 }, base * CFrame.new(gauche - 0.5, 6, -p * 0.28), clair, "Wood", libre)
	piece({ 0.18, 1.6, 2.4 }, base * CFrame.new(gauche - 0.46, 6, -p * 0.28), TRANCHES[k % 5 + 1], "Carpet", libre)
	piece({ 1.2, 1.7, 1.2 }, base * CFrame.new(l * 0.3 - 2.9, 1, p * 0.2 + 2.2), clair, "WoodPlanks", libre)
	local lampe = B.boule(
		0.34,
		base * CFrame.new(l * 0.3 - 2.9, 2.3, p * 0.2 + 2.2),
		s.lumiere,
		"Neon",
		{ solide = false, nom = "Lampe" }
	)
	B.lumiere(lampe, s.lumiere, 9, 0.9)
end

-- Volets et jardinière fleurie d'une fenêtre de façade.
local FLEURS = { { 220, 70, 70 }, { 240, 180, 70 }, { 214, 110, 180 }, { 246, 240, 236 } }
local function habillerSimple(o, large, haut, s, k)
	local libre = { solide = false }
	for _, x in if s.abandon then { 1 } else { -1, 1 } do -- un volet sur deux est tombé
		piece({ 1.3, haut, 0.2 }, o * CFrame.new(x * (large / 2 + 0.95), 0, -0.45), s.accent, "WoodPlanks", libre)
	end
	piece(
		{ large + 0.4, 0.7, 0.9 },
		o * CFrame.new(0, -haut / 2 - 0.5, -0.9),
		B.nuance(s.bois, 0.9),
		"WoodPlanks",
		libre
	)
	for n = 0, if s.abandon then -1 else 3 do
		B.boule(
			0.36,
			o * CFrame.new(-large / 2 + 0.4 + n * (large - 0.8) / 3, -haut / 2 + 0.05, -0.9),
			if n % 2 == 0 then FLEURS[k % 4 + 1] else { 84, 122, 62 },
			"Grass",
			libre
		)
	end
end
local function habiller(o, large, haut, s, k)
	local plan = { g = "facade", large = large, haut = haut, accent = s.accent, bois = s.bois, graine = k % 7 + 1 }
	plan.volets, plan.vide = if s.abandon then 1 else 2, if s.abandon then 1 else nil
	plan.fleur, plan.fleur2 = FLEURS[k % 4 + 1], FLEURS[(k + 2) % 4 + 1]
	B.objet("Facade", o, plan, function()
		habillerSimple(o, large, haut, s, k)
	end)
end

B.pignonsPleins = pignons
B.Rue = require("./rue")(B, Details)
B.immeuble, B.voiture = B.Rue.immeuble, B.Rue.voiture
B.haie, B.suite = Details.haie, Details.suite

-- Maison où l'on peut entrer. Renvoie le CFrame du pas de la porte.
-- Quatre silhouettes se suivent : simple, à étage, avec appentis, avec porche.
B.maisons = 0
B.emprises = {} -- « x,z,cap,demi-longueur,avant,arrière » : rien ne pousse dans une maison
-- Réserve la place d'un bâtiment : demi-longueur, puis distance devant et derrière.
function B.emprise(o, demi: number, avant: number, arriere: number)
	local _, cap = o:ToOrientation()
	table.insert(B.emprises, string.format("%.0f,%.0f,%.2f,%.1f,%.1f,%.1f", o.X, o.Z, cap, demi, avant, arriere))
end

function B.maison(o, l, p, s, options)
	local op = options or {}
	local h = 9.5
	local base = o * CFrame.new(0, 1, 0)
	local alea = Details.suite(o)
	local variante = op.variante or B.maisons % 4
	local rang = B.maisons
	B.maisons += 1
	local aile = op.aile ~= false and variante == 0 and l >= 17
	B.emprise(o, l / 2 + 0.8, p / 2 + 3, p / 2 + (if aile then 8.5 else 0.8))
	piece({ l + 1.6, 5, p + 1.6 }, o * CFrame.new(0, -1.5, 0), s.pierre, s.pierreM)
	piece({ l - 1, 0.2, p - 1 }, o * CFrame.new(0, 1.1, 0), B.nuance(s.bois, 1.2), "WoodPlanks")
	for k = 0, 1 do
		piece({ 5, 0.5, 1.4 }, o * CFrame.new(0, 0.75 - k * 0.5, -p / 2 - 1.4 - k * 1.2), s.pierre, s.pierreM)
	end
	local c, m = s.mur, s.murM
	mur(
		base * CFrame.new(0, 0, -p / 2),
		l,
		h,
		{ { 0, 0, 4, 7.4, "porte" }, { -l * 0.32, 3, 3, 3.4, "fenetre" }, { l * 0.32, 3, 3, 3.4, "fenetre" } },
		c,
		m,
		s
	)
	mur(
		base * CFrame.new(0, 0, p / 2) * CFrame.Angles(0, math.pi, 0),
		l,
		h,
		if aile
			then { { -l * 0.22, 3, 3, 3.4, "fenetre" } }
			else {
				{ -l * 0.22, 3, 3, 3.4, "fenetre" },
				{ l * 0.22, 3, 3, 3.4, "fenetre" },
			},
		c,
		m,
		s
	)
	for _, x in { -1, 1 } do
		mur(
			base * CFrame.new(x * (l / 2 - 0.3), 0, 0) * CFrame.Angles(0, -x * math.pi / 2, 0),
			p - 0.6,
			h,
			{ { 0, 3, 3.4, 3.4, "fenetre" } },
			c,
			m,
			s
		)
	end
	for _, x in { -l / 2, l / 2 } do
		for _, z in { -p / 2, p / 2 } do
			piece({ 0.95, h - 0.5, 0.95 }, base * CFrame.new(x, h / 2 - 0.35, z), s.bois, "Wood") -- le toit y descend déjà
		end
	end
	for _, z in { -p / 2, p / 2 } do
		piece({ l + 1, 0.8, 0.85 }, base * CFrame.new(0, h - 0.75, z), s.bois, "Wood") -- sous le toit, jamais à travers
	end
	Details.soubassement(o * CFrame.new(0, 0.2, 0), l, p, s, alea)
	Details.porte(base * CFrame.new(0, 0, -p / 2), s)
	meubler(base, l, p, s, rang)
	for _, x in { -l * 0.32, l * 0.32 } do
		habiller(base * CFrame.new(x, 4.7, -p / 2), 3, 3.4, s, rang)
	end
	if variante == 1 then -- étage en encorbellement, fenêtres et balcon
		local e = base * CFrame.new(0, h + 0.4, 0)
		piece({ l - 1, 0.4, p - 1 }, e, s.bois, "WoodPlanks")
		local teinte = B.nuance(c, 1.06)
		piece({ l + 1.4, 7, p + 1.4 }, e * CFrame.new(0, 3.6, 0), teinte, m)
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				piece({ 0.8, 6.5, 0.8 }, e * CFrame.new(x * (l / 2 + 0.6), 3.25, z * (p / 2 + 0.6)), s.bois, "Wood")
			end
		end
		for _, z in { -1, 1 } do
			for n = -1, 1 do
				if z > 0 or n ~= 0 then
					local q = e * CFrame.new(n * l * 0.3, 3.8, z * (p / 2 + 0.74))
					piece({ 3.4, 3.8, 0.2 }, q, s.bois, "Wood", { solide = false })
					piece(
						{ 2.8, 3.2, 0.3 },
						q,
						s.verre or { 255, 214, 150 },
						"Glass",
						{ solide = false, reflet = 0.1, nom = "Vitre" }
					)
					if z < 0 or n == 0 then
						local o_ = if z > 0 then q * CFrame.Angles(0, math.pi, 0) else q
						local plan =
							{ g = "facade", large = 2.8, haut = 3.2, accent = s.accent, bois = s.bois, croisee = 1 }
						plan.volets = if s.abandon then 1 else 2
						B.objet("Volets", o_, plan, function()
							for _, x in { -1, 1 } do
								piece(
									{ 1.3, 3.2, 0.2 },
									o_ * CFrame.new(x * 2.35, 0, -0.1),
									s.accent,
									"WoodPlanks",
									{ solide = false }
								)
							end
						end)
					end
				end
			end
		end
		-- balcon au-dessus de la porte
		local q = e * CFrame.new(0, 0.4, -p / 2 - 2)
		piece({ 7, 0.4, 3 }, q, B.nuance(s.bois, 1.15), "WoodPlanks")
		piece({ 3, 5.6, 0.3 }, q * CFrame.new(0, 3, 1.3), B.nuance(s.bois, 0.8), "WoodPlanks", { solide = false })
		piece({ 7, 0.3, 0.3 }, q * CFrame.new(0, 2.4, -1.4), s.bois, "Wood")
		for n = 0, 6 do
			piece({ 0.2, 2.3, 0.2 }, q * CFrame.new(-3.3 + n * 1.1, 1.3, -1.4), s.bois, "Wood", { solide = false })
		end
		h += 7.4
	elseif variante == 2 then -- appentis et réserve de bois
		local q = base * CFrame.new(l / 2 + 3.2, 0, p * 0.12)
		Details.pan(
			q * CFrame.new(-3.13, 7.3, 0) * CFrame.Angles(0, -math.pi / 2, 0),
			p * 0.68,
			6.6 * math.cos(0.32),
			6.6 * math.sin(0.32),
			s
		)
		for _, z in { -1, 1 } do
			piece({ 0.6, 5.6, 0.6 }, q * CFrame.new(2.6, 2.4, z * p * 0.3), s.bois, "Wood")
		end
		for n = 0, 11 do
			B.colonne(
				0.55,
				p * 0.4,
				q
					* CFrame.new(-1.8 + (n % 4) * 1.12, 0.2 + math.floor(n / 4) * 1.02, p * 0.2)
					* CFrame.Angles(-math.pi / 2, 0, 0),
				B.nuance({ 142, 108, 76 }, 0.85 + (n % 3) * 0.12),
				"Wood",
				{ solide = n < 4 }
			)
		end
	elseif variante == 3 then -- porche sur toute la façade, avec un banc
		local q = base * CFrame.new(0, 0, -p / 2 - 2.8)
		piece({ l, 0.5, 5 }, q * CFrame.new(0, -0.15, 0), B.nuance(s.bois, 1.1), "WoodPlanks")
		Details.pan(q * CFrame.new(0, 8.75, 2.9), l + 1.4, 5.9, 1.2, s)
		for n = 0, 3 do
			if n ~= 1 or l > 26 then
				piece({ 0.6, 7.8, 0.6 }, q * CFrame.new((n / 3 - 0.5) * (l - 1), 3.7, -2.1), s.bois, "Wood")
			end
		end
		B.banc(q * CFrame.new(-l * 0.32, 0.1, 0.9), s)
		piece({ 5, 0.5, 1.4 }, q * CFrame.new(0, -0.5, -3.2), s.pierre, s.pierreM)
	end
	local ht = op.toit or p * alea(0.38, 0.52)
	local L, P = l, p
	if variante == 1 then -- le toit couvre l'étage, plus large que le bas
		L, P = l + 1.4, p + 1.4
	end
	local faite = base * CFrame.new(0, h, 0)
	pignons(faite, L, P, ht, B.nuance(c, 0.95), m)
	Details.pignons(faite, L, P, ht, s)
	B.toit(faite, L, P, ht, s)
	if s.toitM ~= "Grass" and s.toitM ~= "WoodPlanks" and not s.abandon then -- descente d'eau et son coude
		local x, z = L / 2 + 0.2, -P / 2 - 0.35
		local gris = { 92, 88, 84 }
		local libre = { solide = false }
		local pente, long = math.atan2(ht, P / 2), 1.82 -- la gouttière, au bout du débord
		local gy = -long * math.sin(pente) - 0.12 * math.cos(pente)
		local gz = -P / 2 - long * math.cos(pente) + 0.12 * math.sin(pente)
		B.tuyau(
			(faite * CFrame.new(x, gy - 0.9, z)).Position,
			(o * CFrame.new(x, 0.9, z)).Position,
			0.2,
			gris,
			"Metal",
			libre
		)
		B.tuyau(
			(faite * CFrame.new(x, gy - 0.9, z)).Position,
			(faite * CFrame.new(x, gy, gz)).Position,
			0.2,
			gris,
			"Metal",
			libre
		)
	end
	if L > 19 and ht > 5.5 then
		for _, x in if L > 28 then { -L * 0.27, L * 0.27 } else { -L * 0.2 } do
			Details.lucarne(faite, x, P, ht, s)
		end
	end
	if aile then -- aile basse à l'arrière
		local q = base * CFrame.new(-l / 2 + 4.6, 0, p / 2 + 3.7) * CFrame.Angles(0, math.pi / 2, 0)
		piece({ 8, 5, 9.4 }, q * CFrame.new(0, -2.5, 0), s.pierre, s.pierreM)
		piece({ 7.4, 7, 8.6 }, q * CFrame.new(0, 3.5, 0), B.nuance(c, 0.97), m)
		pignons(q * CFrame.new(0, 7, 0), 7.4, 8.6, 3.2, B.nuance(c, 0.93), m)
		B.toit(q * CFrame.new(0, 7, 0), 7.4, 8.6, 3.2, s, 0.9)
		Details.fenetre(q * CFrame.new(-3.75, 3.8, 0) * CFrame.Angles(0, math.pi / 2, 0), 2.4, 2.6, s)
	end
	if rang % 3 == 1 then
		local cote = if rang % 2 == 0 then 1 else -1
		Details.lierre(
			base * CFrame.new(cote * (l / 2 + 0.05), 0, p * 0.2) * CFrame.Angles(0, -cote * math.pi / 2, 0),
			2.6,
			7.4,
			alea
		)
	end
	if op.jardin ~= false and not s.abandon then
		Details.jardin(o * CFrame.new(l * 0.2, 0, p / 2 + 4.6), rang % 3, s, alea)
	end
	-- cheminée qui fume
	local ch = base * CFrame.new(l * 0.28, h + ht * 0.45, p * 0.18)
	piece({ 2, ht * 0.9 + 2, 2 }, ch * CFrame.new(0, ht * 0.3, 0), s.pierre, s.pierreM)
	local conduit = Details.chemine(ch * CFrame.new(0, ht * 0.75 + 1, 0), s)
	if op.fumee ~= false and not s.abandon then
		local f = piece({ 0.5, 0.1, 0.5 }, conduit, { 30, 28, 28 }, "Slate", { solide = false })
		B.particules(f, {
			couleur = { 200, 200, 204 },
			taille = { 1.2, 6 },
			vie = { 4, 7 },
			vitesse = { 3, 5 },
			debit = 3,
			transparence = 0.75,
			angle = 6,
		})
	end
	-- lanterne au-dessus de la porte (l'avant-toit, le balcon ou le porche l'abritent) et intérieur
	local ql = base * CFrame.new(0, 7.6, -p / 2 - 1)
	local v = piece({ 0.36, 0.66, 0.36 }, ql, s.lumiere, "Neon", { solide = false, nom = "Lampe" })
	B.objet("Applique", ql, { g = "applique" }, function()
		piece({ 0.8, 0.14, 0.8 }, ql * CFrame.new(0, 0.4, 0), { 58, 52, 50 }, "Metal", { solide = false })
		piece({ 0.14, 0.14, 0.7 }, ql * CFrame.new(0, 0.5, 0.35), { 58, 52, 50 }, "Metal", { solide = false })
	end)
	B.lumiere(v, s.lumiere, 18, 1.1)
	local plafonnier = B.boule(0.5, base * CFrame.new(0, 8.4, 0), s.lumiere, "Neon", { solide = false })
	B.lumiere(plafonnier, s.lumiere, 22, 1)
	piece({ 5, 0.35, 3 }, base * CFrame.new(-l * 0.2, 3, p * 0.1), B.nuance(s.bois, 1.15), "WoodPlanks")
	for _, x in { -2, 2 } do
		piece({ 0.35, 2.8, 2.4 }, base * CFrame.new(-l * 0.2 + x, 1.4, p * 0.1), s.bois, "Wood")
	end
	piece({ 4.2, 1.4, 6.4 }, base * CFrame.new(l * 0.3, 0.8, p * 0.2), s.bois, "Wood")
	piece({ 4, 0.7, 6 }, base * CFrame.new(l * 0.3, 1.8, p * 0.2), s.accent, "Carpet")
	piece({ 3.4, 0.6, 1.4 }, base * CFrame.new(l * 0.3, 2.3, p * 0.2 + 2.2), { 236, 232, 222 }, "Carpet")
	return o * CFrame.new(0, 0, -p / 2 - 5)
end

function B.phare(o, s)
	local h = 49.5
	B.emprise(o, 9, 13, 9)
	B.objet("Phare", o, { g = "phare", accent = s.accent, pierre = s.pierre, bois = s.bois }, function()
		B.colonne(9, 3, o * CFrame.new(0, -1.5, 0), s.pierre, s.pierreM)
		for k = 0, 7 do
			local r = 6.6 - k * 0.42
			B.colonne(
				r,
				6.1,
				o * CFrame.new(0, 1.5 + k * 6, 0),
				if k % 2 == 0 then { 234, 230, 222 } else s.accent,
				"Concrete"
			)
		end
		piece({ 4, 7, 0.8 }, o * CFrame.new(0, 5, -6.3), s.bois, "WoodPlanks")
		B.colonne(6, 0.8, o * CFrame.new(0, h, 0), { 60, 58, 60 }, "Metal")
		for n = 0, 11 do
			local q = o * CFrame.new(0, h + 0.8, 0) * CFrame.Angles(0, n * math.pi / 6, 0) * CFrame.new(0, 1.4, -5.6)
			piece({ 0.2, 2.8, 0.2 }, q, { 50, 48, 50 }, "Metal")
			piece({ 3, 0.2, 0.2 }, q * CFrame.new(0, 1.3, 0), { 50, 48, 50 }, "Metal")
		end
		B.colonne(3.7, 0.5, o * CFrame.new(0, h + 5.7, 0), B.nuance(s.accent, 0.8), "Metal")
		B.cone(o * CFrame.new(0, h + 6.2, 0), 3.7, 2.8, s.accent, "Metal")
		B.boule(0.6, o * CFrame.new(0, h + 9, 0), B.nuance(s.accent, 0.8), "Metal")
		B.colonne(0.1, 2.6, o * CFrame.new(0, h + 9.4, 0), { 60, 58, 60 }, "Metal", { solide = false })
	end)
	for k = 0, 2 do
		piece(
			{ 1.6, 2.4, 0.4 },
			o * CFrame.new(0, 12 + k * 12, -6.1 + k * 0.85),
			s.verre or { 255, 220, 160 },
			"Glass",
			{ solide = false, nom = "Vitre" }
		)
	end
	B.colonne(3, 5, o * CFrame.new(0, h + 0.8, 0), { 220, 236, 240 }, "Glass", { transparence = 0.55 })
	local feu = B.boule(1.5, o * CFrame.new(0, h + 3.4, 0), { 255, 236, 190 }, "Neon", { solide = false })
	B.lumiere(feu, { 255, 232, 180 }, 60, 3)
	-- faisceaux : ils tournent chez chaque joueur
	local ancien = parent
	parent = B.tournants or parent
	local axe = o * CFrame.new(0, h + 3.4, 0)
	local m = B.modele("Faisceau", function()
		local centre = B.boule(0.4, axe, { 255, 240, 200 }, "Neon", { solide = false })
		for _, cap in { 0, math.pi } do
			piece(
				{ 5, 5, 90 },
				axe * CFrame.Angles(0, cap + 0.6, 0) * CFrame.new(0, 0, -47),
				{ 255, 240, 200 },
				"Neon",
				{ transparence = 0.94, solide = false, ombre = false }
			)
		end
		return centre
	end)
	m:SetAttribute("Base", axe)
	m:SetAttribute("Axe", Vector3.new(0, 0.45, 0))
	parent = ancien
end

-- Tour de guet : quatre poteaux croisillonnés en bois, ou un fût de pierre ; une lampe en haut.
function B.tourGuet(o, s)
	B.emprise(o, 8.5, 9, 8.5)
	local h = 31
	local sombre = B.nuance(s.bois, 0.8)
	B.objet("TourDeGuet", o, {
		g = "guet",
		haut = h + 1.65,
		pied = 6.4,
		tete = if s.tour == "pierre" then 5 else 4.6,
		plate = 7,
		bois = s.bois,
		toit = s.toit,
		accent = s.accent,
		pierre = if s.tour == "pierre" then s.pierre else nil,
	}, function()
		if s.tour == "pierre" then
			B.colonne(8.4, 3, o * CFrame.new(0, -1.5, 0), B.nuance(s.pierre, 0.9), s.pierreM)
			for k = 0, 4 do
				B.colonne(
					6 - k * 0.28,
					h / 5 + 0.2,
					o * CFrame.new(0, 1 + k * h / 5, 0),
					B.nuance(s.pierre, 1 - (k % 2) * 0.07),
					s.pierreM
				)
			end
			piece({ 4, 7, 0.8 }, o * CFrame.new(0, 4.5, -5.9), s.bois, "WoodPlanks")
			for k = 0, 2 do
				piece(
					{ 1.4, 2.6, 0.5 },
					o * CFrame.Angles(0, k * 1.9, 0) * CFrame.new(0, 13 + k * 6, -5.4 + k * 0.4),
					{ 255, 206, 130 },
					"Neon",
					{ solide = false }
				)
			end
		else
			for _, x in { -1, 1 } do
				for _, z in { -1, 1 } do
					B.barre(
						(o * CFrame.new(x * 6.4, -1.5, z * 6.4)).Position,
						(o * CFrame.new(x * 4.4, h, z * 4.4)).Position,
						1.2,
						s.bois,
						"Wood"
					)
				end
			end
			for k = 0, 3 do
				local q = o * CFrame.Angles(0, k * math.pi / 2, 0)
				for n = 0, 2 do
					local y1, y2 = 2 + n * 9.4, 11 + n * 9.4
					local e1, e2 = 6.3 - y1 / h * 2, 6.3 - y2 / h * 2
					for _, x in { -1, 1 } do
						B.barre(
							(q * CFrame.new(x * e1, y1, -e1)).Position,
							(q * CFrame.new(-x * e2, y2, -e2)).Position,
							0.4,
							sombre,
							"Wood",
							{ solide = false }
						)
					end
				end
			end
			-- l'échelle longe le bord du plancher : posée dessous, on se cognait la tête
			piece({ 2.2, h + 3.2, 1 }, o * CFrame.new(0, h / 2 + 1.4, -7.5), sombre, "Wood", { classe = "TrussPart" })
		end
		-- plate-forme, rambarde, toit et lampe
		piece({ 14, 0.9, 14 }, o * CFrame.new(0, h + 1.2, 0), B.nuance(s.bois, 1.1), "WoodPlanks")
		for k = 0, 3 do
			local q = o * CFrame.Angles(0, k * math.pi / 2, 0)
			piece({ 0.8, 9, 0.8 }, q * CFrame.new(6.2, h + 6, -6.2), s.bois, "Wood")
			piece(
				{ if k == 0 then 4.6 else 12.4, 0.4, 0.4 },
				q * CFrame.new(if k == 0 then -3.8 else 0, h + 4.6, -6.4),
				sombre,
				"Wood"
			)
			piece(
				{ if k == 0 then 4.6 else 12.4, 0.4, 0.4 },
				q * CFrame.new(if k == 0 then -3.8 else 0, h + 3, -6.4),
				sombre,
				"Wood"
			)
			piece({ 1.6, 1.8, 0.2 }, q * CFrame.new(0, h + 8.6, -7.2), s.accent, "Carpet", { solide = false })
		end
		for k = 0, 3 do
			B.piece(
				{ 17 - k * 4.4, 1.5, 17 - k * 4.4 },
				o * CFrame.new(0, h + 11 + k * 1.3, 0),
				B.nuance(s.toit, 1 - k * 0.05),
				s.toitM or "WoodPlanks",
				{ solide = false }
			)
		end
	end)
	local lampe = B.boule(
		1.1,
		o * CFrame.new(0, h + 8.4, 0),
		s.lumiere or { 255, 214, 140 },
		"Neon",
		{ solide = false, nom = "LampeDeGuet" }
	)
	B.lumiere(lampe, s.lumiere or { 255, 214, 140 }, 60, 2.4)
end

function B.tente(o, couleur, s)
	local h, l, p = 5.4, 8, 9.5
	local rampe = math.atan2(h, l / 2)
	local long = math.sqrt(h * h + l * l / 4)
	for _, x in { -1, 1 } do
		piece(
			{ long, 0.2, p },
			o * CFrame.new(x * l / 4, h / 2, 0) * CFrame.Angles(0, 0, -x * rampe),
			couleur,
			"Carpet"
		)
	end
	for _, z in { -p / 2, p / 2 } do
		B.barre((o * CFrame.new(0, 0, z)).Position, (o * CFrame.new(0, h + 0.7, z)).Position, 0.3, s.bois, "Wood")
	end
	for _, x in { -1, 1 } do
		piece(
			{ 0.15, h * 0.98, l / 2 },
			o * CFrame.new(x * l / 4, h / 2, p / 2 - 0.2) * CFrame.Angles(0, x * math.pi / 2, 0),
			B.nuance(couleur, 0.85),
			"Carpet",
			{ classe = "WedgePart" }
		)
	end
	piece({ 3, 0.5, 7 }, o * CFrame.new(-1.6, 0.3, 0), s.accent, "Carpet", { solide = false })
end

function B.camp(o, s)
	B.feu(o)
	local toiles = { { 176, 122, 70 }, { 96, 112, 88 }, { 150, 74, 60 } }
	for k = 0, 2 do
		B.tente(o * CFrame.Angles(0, 0.7 + k * 1.75, 0) * CFrame.new(0, 0, -15), toiles[k + 1], s)
	end
	for k = 0, 2 do -- troncs pour s'asseoir
		local q = o * CFrame.Angles(0, 1.6 + k * 1.75, 0) * CFrame.new(0, 0.8, -6)
		piece({ 5.6, 1.6, 1.6 }, q, { 98, 76, 58 }, "Wood", { forme = "Cylinder" })
	end
	local q = o * CFrame.Angles(0, -1.2, 0) * CFrame.new(0, 0, -13)
	B.caisse(q, s)
	B.caisse(q * CFrame.new(3, 0, 0.6) * CFrame.Angles(0, 0.4, 0), s, 2.1)
	B.caisse(q * CFrame.new(0.4, 2.6, 0) * CFrame.Angles(0, 0.7, 0), s, 1.8)
	B.tonneau(q * CFrame.new(-3.2, 0, 0.4), s)
	B.lampadaire(o * CFrame.Angles(0, 2.6, 0) * CFrame.new(0, 0, -14), s)
end

-- Pierre taillée puis usée. `forme` : une des trois usures ; sans elle, au hasard.
function B.bloc(t, o, couleur, matiere, forme: number?)
	local function dixieme(v)
		return math.floor(v * 5 + 0.5) / 5
	end
	local plan = { g = "pierre", long = dixieme(t[1]), haut = dixieme(t[2]), prof = dixieme(t[3]), couleur = couleur }
	plan.graine = forme or math.floor(hasard(1, 3.99))
	return B.objet("Pierre", o * CFrame.new(0, -t[2] / 2, 0), plan, function()
		return piece(t, o, couleur, matiere)
	end)
end

-- Statue (moteur/Monuments, « statue »). La pièce simple qui la remplace de loin suit sa carrure.
local CARRURES = { lion = { 2.6, 5.6, 3.2 }, serpent = { 3.6, 3.8, 5.4 }, geant = { 7.4, 11.6, 7 } }
function B.statue(sorte: string, o, couleur, matiere, options: any?)
	local t = CARRURES[sorte]
	local plan = { g = "statue", sorte = sorte, couleur = couleur }
	for k, v in options or {} do
		plan[k] = v
	end
	local e = plan.ech or 1
	plan.ech = nil
	B.objet("Statue", o, plan, function()
		piece(
			{ t[1] * e, t[2] * e, t[3] * e },
			o * CFrame.new(0, t[2] * e / 2, if sorte == "serpent" then -0.6 * e else 0),
			couleur,
			matiere
		)
	end, e)
end

function B.ruines(o, s)
	local c, m = s.pierre, s.pierreM
	piece({ 46, 2.4, 34 }, o * CFrame.new(0, -0.4, 0), c, m)
	piece({ 40, 1.4, 28 }, o * CFrame.new(0, 1.4, 0), B.nuance(c, 1.06), m)
	for k = 0, 2 do
		piece({ 14, 0.7, 2 }, o * CFrame.new(0, 1.7 - k * 0.65, -15 - k * 1.7), B.nuance(c, 0.95), m)
	end
	for k = 0, 4 do
		for _, z in { -10.5, 10.5 } do
			local q = o * CFrame.new(-16 + k * 8, 2.1, z)
			local h = if (k + (if z > 0 then 1 else 0)) % 3 == 0 then hasard(5, 9) else 16
			local entiere = h == 16
			local plan = { g = "colonne", haut = if entiere then 17.8 else math.floor(h * 2) / 2 + 0.8, couleur = c }
			plan.casse, plan.graine = if entiere then nil else 1, 1 + (k + (if z > 0 then 1 else 0)) % 3
			B.objet("Colonne", q, plan, function()
				piece({ 3.6, 0.9, 3.6 }, q * CFrame.new(0, 0.4, 0), B.nuance(c, 0.9), m)
				for n = 0, math.ceil(h / 4) - 1 do
					B.colonne(
						1.35 - n * 0.04,
						math.min(4.05, h - n * 4),
						q * CFrame.new(hasard(-0.08, 0.08), 0.8 + n * 4, hasard(-0.08, 0.08)),
						B.nuance(c, hasard(0.92, 1.08)),
						m
					)
				end
				if h == 16 then
					piece({ 3.6, 1, 3.6 }, q * CFrame.new(0, 17.3, 0), B.nuance(c, 0.95), m)
				end
			end)
		end
	end
	for _, z in { -10.5, 10.5 } do
		B.bloc({ 17, 2, 3 }, o * CFrame.new(4, 20.9, z), c, m, 1)
	end
	-- colonnes tombées et blocs
	for k = 0, 2 do
		local a, b =
			(o * CFrame.new(-14 + k * 11, 3.1, -4 + k * 3)).Position,
			(o * CFrame.new(-9 + k * 11, 3.1, -1 + k * 4)).Position
		local couche = CFrame.lookAt(a, b) * CFrame.Angles(-math.pi / 2, 0, 0)
		B.objet("Colonne", couche, { g = "colonne", haut = 6.4, couleur = c, casse = 1, graine = k + 1 }, function()
			B.tuyau(a, b, 1.3, B.nuance(c, 0.92), m)
		end)
	end
	for _ = 1, 8 do
		local t = hasard(1.6, 3.4)
		B.bloc(
			{ t, t * 0.8, t },
			o
				* CFrame.new(hasard(-24, 24), t * 0.3, hasard(-20, 20))
				* CFrame.Angles(hasard(0, 1), hasard(0, 3), hasard(0, 1)),
			B.nuance(c, hasard(0.85, 1.05)),
			m
		)
	end
	-- visage géant d'un dieu oublié, à demi enfoncé derrière l'autel
	local mousse = { 92, 116, 62 }
	local pose = o * CFrame.new(-1, -0.6, 26) * CFrame.Angles(-0.08, 0.1, 0.06)
	B.statue("geant", pose, B.nuance(c, 1.03), m, { mousse = mousse, ech = 1.7 })
	-- autel et trône
	B.bloc({ 7, 3, 4 }, o * CFrame.new(0, 3.6, 8), B.nuance(c, 1.1), m, 2)
	local g = B.boule(1, o * CFrame.new(0, 6.6, 8), s.lumiere, "Neon", { solide = false })
	B.lumiere(g, s.lumiere, 28, 1.6)
end

function B.pierresLevees(o, s, haut: number?)
	local h = haut or 11
	for n = 0, 8 do
		local q = o * CFrame.Angles(0, n * math.pi * 2 / 9, 0) * CFrame.new(0, 0, -17)
		local t = h * hasard(0.8, 1.2)
		local px, py, pz = hasard(-0.07, 0.07), hasard(-0.2, 0.2), hasard(-0.06, 0.06)
		if n % 3 < 2 then -- deux pierres sur trois portent un linteau : droites, et juste à sa hauteur
			t = h * 1.02 + 0.6
			px, py, pz = 0, py * 0.4, 0
		end
		local debout = q * CFrame.Angles(px, py, pz)
		B.objet("Menhir", debout, {
			g = "menhir",
			haut = t - 1,
			couleur = B.nuance(s.pierre, hasard(0.95, 1.12)),
			graine = n + 1,
			lueur = s.lumiere,
		}, function()
			piece(
				{ 4.2, t, 2.4 },
				debout * CFrame.new(0, t / 2 - 1, 0),
				B.nuance(s.pierre, hasard(0.85, 1.05)),
				s.pierreM
			)
			piece( -- de loin, le signe gravé n'est qu'une lueur
				{ 1.4, 2.6, 0.12 },
				debout * CFrame.new(0, t * 0.5, 1.32),
				s.lumiere,
				"Neon",
				{ solide = false, transparence = 0.25 }
			)
		end)
		if n % 3 == 0 then
			B.bloc(
				{ 12.5, 2, 2.6 },
				q * CFrame.Angles(0, math.pi / 9, 0) * CFrame.new(-6, h * 1.02, 0.6),
				B.nuance(s.pierre, 0.95),
				s.pierreM
			)
		end
	end
	B.colonne(6, 1.2, o * CFrame.new(0, -0.5, 0), s.pierre, s.pierreM)
	local coeur = o * CFrame.new(0, 0.7, 0)
	local plan = { g = "cristaux", couleur = s.lumiere, roche = s.pierre, graine = 2, nb = 6 }
	B.objet("Cristaux", coeur, plan, function()
		B.lumiere(
			piece({ 2.2, 4.4, 2.2 }, coeur * CFrame.new(0, 2.3, 0) * CFrame.Angles(0, 0.7, 0), s.lumiere, "Neon", {
				transparence = 0.15,
			}),
			s.lumiere,
			34,
			1.8
		)
	end, 2.2)
end

local function epaveSimple(s, q)
	local c = B.nuance(s.bois, 0.9)
	local L = 44
	B.barre(
		(q * CFrame.new(0, -2, L / 2)).Position,
		(q * CFrame.new(0, -2, -L / 2)).Position,
		1.6,
		B.nuance(c, 0.7),
		"Wood"
	)
	for k = 0, 10 do -- membrures
		local z = -L / 2 + 2 + k * 4
		local w = 7.2 * math.sqrt(math.max(0.06, 1 - (math.abs(z) / (L / 2)) ^ 2.2))
		for _, x in { -1, 1 } do
			local a1, a2, a3 =
				(q * CFrame.new(0, -1.8, z)).Position,
				(q * CFrame.new(x * w * 0.8, 1, z)).Position,
				(q * CFrame.new(x * w, 6.5, z)).Position
			B.barre(a1, a2, 0.7, c, "Wood")
			B.barre(a2, a3, 0.7, c, "Wood")
		end
	end
	for k = 0, 9 do -- bordés, avec des trous
		local z = -L / 2 + 4 + k * 4
		local w = 7.2 * math.sqrt(math.max(0.06, 1 - (math.abs(z) / (L / 2)) ^ 2.2))
		for r = 0, 3 do
			for _, x in { -1, 1 } do
				if hasard() > (if x > 0 then 0.2 else 0.45) then
					local t = 0.35 + r * 0.2
					piece(
						{ 0.4, 1.7, 4.2 },
						q
							* CFrame.new(x * w * (0.62 + t * 0.42), -0.4 + r * 1.75, z)
							* CFrame.Angles(0, 0, -x * (0.75 - r * 0.2)),
						B.nuance(c, hasard(0.9, 1.15)),
						"WoodPlanks"
					)
				end
			end
		end
	end
	piece({ 9, 0.4, 20 }, q * CFrame.new(0, 3.6, 8), B.nuance(c, 1.15), "WoodPlanks")
	B.barre((q * CFrame.new(0, 0, 0)).Position, (q * CFrame.new(1.5, 25, -2)).Position, 1.1, c, "Wood")
	B.barre((q * CFrame.new(-8, 18, -1.6)).Position, (q * CFrame.new(10, 19.5, -1.6)).Position, 0.6, c, "Wood")
	piece(
		{ 11, 9, 0.15 },
		q * CFrame.new(1.4, 14, -2.2) * CFrame.Angles(0.12, 0.05, 0.08),
		{ 206, 196, 176 },
		"Carpet",
		{ solide = false }
	)
	-- figure de proue
	B.barre((q * CFrame.new(0, 2, -L / 2)).Position, (q * CFrame.new(0, 12, -L / 2 - 5)).Position, 1.2, c, "Wood")
	B.boule(1.4, q * CFrame.new(0, 12.6, -L / 2 - 5.6), s.accent, "Wood")
end

function B.epave(o, s) -- navire échoué, couché sur le flanc
	local q = o * CFrame.new(0, 2.5, 0) * CFrame.Angles(0, 0, 0.34)
	local plan = { g = "epave", couleur = B.nuance(s.bois, 1.1), accent = s.accent }
	B.objet("Navire", q * CFrame.new(0, -2.4, 0), plan, function()
		epaveSimple(s, q)
	end)
	for k = 0, 3 do
		B.caisse(o * CFrame.new(12 + (k % 2) * 3.4, 0, 4 + k * 3) * CFrame.Angles(0, k, 0), s, 2 + (k % 2))
	end
end

function B.avion(o, s)
	local q = o * CFrame.new(0, 4, 0) * CFrame.Angles(-0.05, 0, 0.16)
	local c = { 206, 208, 210 }
	for k = 0, 5 do
		B.tuyau(
			(q * CFrame.new(0, 0, -16 + k * 6)).Position,
			(q * CFrame.new(0, 0, -10.2 + k * 6)).Position,
			3.9,
			B.nuance(c, 0.92 + 0.04 * (k % 3)),
			if k == 2 then "CorrodedMetal" else "Metal"
		)
		if k > 0 and k < 5 then
			for _, x in { -3.75, 3.75 } do
				piece(
					{ 0.5, 1.3, 1.3 },
					q * CFrame.new(x, 0.8, -13 + k * 6),
					{ 46, 56, 66 },
					"Glass",
					{ solide = false }
				)
			end
		end
	end
	B.boule(3.85, q * CFrame.new(0, 0, -16), B.nuance(c, 0.95), "Metal")
	piece(
		{ 5, 1.8, 2 },
		q * CFrame.new(0, 2, -18.2) * CFrame.Angles(0.5, 0, 0),
		{ 40, 54, 66 },
		"Glass",
		{ solide = false }
	)
	piece({ 26, 0.8, 7 }, q * CFrame.new(-15, -1, -2) * CFrame.Angles(0, 0.14, 0.05), c, "Metal")
	piece({ 13, 0.8, 7 }, q * CFrame.new(9.5, -1, -2) * CFrame.Angles(0, -0.14, -0.1), c, "Metal")
	piece({ 12, 0.8, 7 }, o * CFrame.new(26, 0.8, 9) * CFrame.Angles(0.1, 0.8, 0.12), c, "CorrodedMetal")
	B.tuyau(
		(q * CFrame.new(-14, -1.6, -8)).Position,
		(q * CFrame.new(-14, -1.6, -1)).Position,
		1.7,
		{ 90, 92, 96 },
		"Metal"
	)
	piece({ 0.8, 9, 6 }, q * CFrame.new(0, 7, 17) * CFrame.Angles(-0.2, 0, 0), s.accent, "Metal")
	piece({ 16, 0.6, 4 }, q * CFrame.new(0, 2, 18), c, "Metal")
	for _ = 1, 9 do
		piece(
			{ hasard(1, 4), 0.3, hasard(1, 3) },
			o
				* CFrame.new(hasard(-26, 26), 0.2, hasard(-22, 24))
				* CFrame.Angles(hasard(-0.3, 0.3), hasard(0, 6), hasard(-0.3, 0.3)),
			c,
			"CorrodedMetal",
			{ solide = false }
		)
	end
end

function B.temple(o, s) -- pyramide à degrés que l'on peut gravir
	local c, m = s.pierre, s.pierreM
	local mousse = if m == "Sandstone" then nil else 1 -- pas de mousse dans le désert
	for k = 0, 5 do -- un étage : le bloc, sa corniche (moteur/Monuments, « gradin »)
		local t = 60 - k * 8.6
		local plan = { g = "gradin", taille = t, couleur = c, graine = k + 1, decor = 1 - k % 2, mousse = mousse }
		if k == 0 then
			plan.pied = 1
		elseif k == 5 then
			plan.sommet = 1
		end
		B.objet("Gradin", o * CFrame.new(0, k * 6 - 2, 0), plan, function()
			piece({ t, 6, t }, o * CFrame.new(0, 2 + k * 6 - 1, 0), B.nuance(c, 0.92 + 0.03 * (k % 3)), m)
			piece({ t + 1.2, 0.9, t + 1.2 }, o * CFrame.new(0, 4.6 + k * 6, 0), B.nuance(c, 1.08), m)
		end)
	end
	B.objet("Degres", o, { g = "degres", couleur = c, mousse = mousse }, function()
		for k = 0, 35 do
			piece(
				{ 12, 1.05, 2.4 },
				o * CFrame.new(0, 0.5 + k, -36.5 + k * 0.66),
				B.nuance(c, 1.02 + 0.05 * (k % 2)),
				m
			)
		end
		for _, x in { -7.2, 7.2 } do
			B.barre(
				(o * CFrame.new(x, 0.8, -37.5)).Position,
				(o * CFrame.new(x, 36.6, -13.6)).Position,
				2.2,
				B.nuance(c, 0.95),
				m
			)
		end
		for k = 0, 5 do -- massif plein sous les marches ; le dernier sert de palier
			local avant, fond = -33.4 + 3.96 * k, -29.6 + 4.3 * k
			piece({ 16.4, 6, fond - avant }, o * CFrame.new(0, 2 + k * 6, (avant + fond) / 2), B.nuance(c, 0.9), m)
		end
	end)
	for _, x in { -7.2, 7.2 } do
		B.statue("serpent", o * CFrame.new(x * 1.06, 0, -40), B.nuance(c, 1.05), m, { ech = 1.5 })
	end
	local h = o * CFrame.new(0, 35, 0)
	B.objet("Naos", h, { g = "naos", couleur = c, mousse = mousse }, function()
		piece({ 15.6, 0.4, 13.6 }, h * CFrame.new(0, 0.2, 0), B.nuance(c, 0.95), m)
		for _, x in { -6, 6 } do
			for _, z in { -5, 5 } do
				piece({ 2.4, 9, 2.4 }, h * CFrame.new(x, 4.9, z), B.nuance(c, 1.04), m)
			end
		end
		piece({ 17, 2.4, 15 }, h * CFrame.new(0, 10.6, 0), c, m)
		piece({ 13, 2.6, 11 }, h * CFrame.new(0, 13.1, 0), B.nuance(c, 0.95), m)
		piece({ 9, 5.6, 1.4 }, h * CFrame.new(0, 17.2, 0), B.nuance(c, 1.02), m)
		piece({ 5, 3, 3 }, h * CFrame.new(0, 1.9, 3), B.nuance(c, 1.1), m)
	end)
	local g = B.boule(1.1, h * CFrame.new(0, 5, 3), s.lumiere, "Neon", { solide = false })
	B.lumiere(g, s.lumiere, 40, 2)
	for k = 0, 8 do -- lianes qui tombent d'un gradin
		local gradin = k % 3
		local t = 60 - gradin * 8.6
		local q = o
			* CFrame.Angles(0, (1 + k // 3) * math.pi / 2, 0)
			* CFrame.new(hasard(-t / 2 + 4, t / 2 - 4), -0.4 + gradin * 6, -t / 2 - 0.75)
		local plan = { g = "lianes", haut = 5.4, couleur = { 66, 96, 48 }, graine = 1 + k % 3 }
		B.objet("Lianes", q, plan, function()
			piece({ 1.6, 5, 0.3 }, q * CFrame.new(0, 2.7, 0), { 66, 96, 48 }, "Grass", { solide = false })
		end)
	end
end

function B.pagode(o, s)
	B.emprise(o, 13, 19, 13)
	piece({ 26, 3, 26 }, o * CFrame.new(0, 0, 0), s.pierre, s.pierreM)
	for k = 0, 2 do
		piece({ 7, 0.8, 1.8 }, o * CFrame.new(0, 1.1 - k * 0.7, -13.8 - k * 1.6), s.pierre, s.pierreM)
	end
	local y = 1.5
	for n = 0, 4 do
		local t, h = 17 - n * 2.5, 7.4 - n * 0.6
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				piece({ 1, h, 1 }, o * CFrame.new(x * t / 2, y + h / 2, z * t / 2), s.accent, "Wood")
			end
		end
		if n > 0 then
			piece({ t - 1, h, t - 1 }, o * CFrame.new(0, y + h / 2, 0), s.mur, s.murM)
			for k = 0, 3 do
				piece(
					{ t * 0.4, h * 0.5, 0.3 },
					o
						* CFrame.new(0, y + h / 2, 0)
						* CFrame.Angles(0, k * math.pi / 2, 0)
						* CFrame.new(0, 0, -t / 2 + 0.4),
					s.lumiere,
					"Neon",
					{ transparence = 0.35, solide = false }
				)
				-- claire-voie de bois devant le papier, garde-corps devant la claire-voie
				local face = o
					* CFrame.new(0, y + h / 2, 0)
					* CFrame.Angles(0, k * math.pi / 2, 0)
					* CFrame.new(0, 0, -t / 2 + 0.2)
				local lp, hp = t * 0.4, h * 0.5
				for i = 0, 4 do
					piece({ 0.16, hp, 0.16 }, face * CFrame.new((i / 4 - 0.5) * lp, 0, 0), s.bois, "Wood", {
						solide = false,
					})
				end
				for i = 0, 3 do
					piece({ lp + 0.3, 0.16, 0.18 }, face * CFrame.new(0, (i / 3 - 0.5) * hp, 0), s.bois, "Wood", {
						solide = false,
					})
				end
				for _, haut in { 1.35, 1.95 } do
					piece(
						{ t + 1.2, 0.18, 0.18 },
						face * CFrame.new(0, -h / 2 + haut, -0.75),
						s.accent,
						"Wood",
						{ solide = false }
					)
				end
			end
		else
			piece({ t - 1, 0.3, t - 1 }, o * CFrame.new(0, y + 0.15, 0), B.nuance(s.bois, 1.2), "WoodPlanks")
			for _, k in { 1, 2, 3 } do
				piece(
					{ t - 1, h, 0.5 },
					o
						* CFrame.new(0, y + h / 2, 0)
						* CFrame.Angles(0, k * math.pi / 2, 0)
						* CFrame.new(0, 0, -t / 2 + 0.3),
					s.mur,
					s.murM
				)
			end
			local g = B.boule(1, o * CFrame.new(0, y + 5, 3), s.lumiere, "Neon", { solide = false })
			B.lumiere(g, s.lumiere, 24, 1.4)
			-- linteau et colombage des murs pleins
			piece({ t, 0.7, 0.7 }, o * CFrame.new(0, y + h - 1, -t / 2), s.accent, "Wood")
			for _, k in { 1, 2, 3 } do
				local mur_ = o * CFrame.new(0, y, 0) * CFrame.Angles(0, k * math.pi / 2, 0) * CFrame.new(0, 0, -t / 2)
				for _, x in { -t / 6, t / 6 } do
					piece({ 0.5, h, 0.3 }, mur_ * CFrame.new(x, h / 2, 0), s.bois, "Wood", { solide = false })
				end
				for _, haut in { 0.4, h * 0.55, h - 1 } do
					piece({ t, 0.45, 0.3 }, mur_ * CFrame.new(0, haut, 0), s.bois, "Wood", { solide = false })
				end
			end
		end
		toitJaponais(o * CFrame.new(0, y + h, 0), t + 8, s)
		y += h + 2
	end
	B.colonne(0.4, 9, o * CFrame.new(0, y, 0), { 206, 168, 84 }, "Metal")
	for k = 0, 3 do
		B.colonne(1.2 - k * 0.2, 0.3, o * CFrame.new(0, y + 2 + k * 1.5, 0), { 206, 168, 84 }, "Metal")
	end
	for _, x in { -9, 9 } do
		B.lanterne(o * CFrame.new(x, -0.3, -19), s)
		B.statue("lion", o * CFrame.new(x * 0.62, 1.4, -11.2), s.pierre, s.pierreM, {
			miroir = if x < 0 then 1 else nil,
		})
	end
end

function B.torii(o, s, t: number?)
	local k = t or 1
	for _, x in { -5, 5 } do
		B.colonne(0.75 * k, 13 * k, o * CFrame.new(x * k, -0.6, 0), s.accent, "Wood")
		B.colonne(1.05 * k, 1.4 * k, o * CFrame.new(x * k, -0.6, 0), { 40, 36, 36 }, "Slate")
	end
	piece({ 13 * k, 0.9 * k, 1 * k }, o * CFrame.new(0, 9.6 * k, 0), s.accent, "Wood")
	piece({ 15 * k, 1.1 * k, 1.4 * k }, o * CFrame.new(0, 12.4 * k, 0), s.accent, "Wood")
	piece({ 17 * k, 0.6 * k, 2 * k }, o * CFrame.new(0, 13.2 * k, 0), { 44, 38, 38 }, "Slate")
	piece({ 1.2 * k, 2 * k, 0.6 * k }, o * CFrame.new(0, 11 * k, 0), { 44, 38, 38 }, "Wood")
end

function B.sanctuaire(o, s)
	for k = 0, 5 do
		B.torii(o * CFrame.new(0, 0, -34 + k * 6), s, 1 - k * 0.03)
	end
	for k = 0, 3 do
		for _, x in { -8, 8 } do
			B.lanterne(o * CFrame.new(x, 0, -32 + k * 9), s)
		end
	end
	piece({ 20, 2, 16 }, o * CFrame.new(0, 0.6, 14), s.pierre, s.pierreM)
	piece({ 16, 0.4, 12 }, o * CFrame.new(0, 1.8, 14), B.nuance(s.bois, 1.2), "WoodPlanks")
	for _, x in { -7, 7 } do
		for _, z in { 9, 19 } do
			B.colonne(0.6, 9, o * CFrame.new(x, 1.8, z), s.accent, "Wood")
		end
	end
	piece({ 14, 8.6, 0.5 }, o * CFrame.new(0, 6, 19), s.mur, s.murM)
	local faite = o * CFrame.new(0, 10.6, 14)
	B.objet("ToitJaponais", faite, {
		g = "toitjaponais",
		long = 23.5,
		prof = 19.5,
		haut = 6.4,
		pas = 1.2,
		couleur = s.toit,
		bois = s.bois,
	}, function()
		Details.toitPlat(faite, 18, 14, 5, s, 2.4)
	end)
	for _, x in { -6, 6 } do
		B.statue("lion", o * CFrame.new(x, 0, 3.4), s.pierre, s.pierreM, { miroir = if x < 0 then 1 else nil })
	end
	local g = B.boule(0.9, o * CFrame.new(0, 7, 14), s.lumiere, "Neon", { solide = false })
	B.lumiere(g, s.lumiere, 26, 1.5)
	piece({ 5, 2.6, 3 }, o * CFrame.new(0, 3.2, 16.5), s.bois, "Wood")
end

function B.eglise(o, s) -- église en bois debout
	piece({ 24, 3, 32 }, o * CFrame.new(0, 0, 0), s.pierre, s.pierreM)
	local tourne = o * CFrame.Angles(0, math.pi / 2, 0)
	local bas = tourne * CFrame.new(0, 1.5, 0)
	for _, z in { -9, 9 } do
		piece({ 26, 7, 0.7 }, bas * CFrame.new(0, 3.5, z), s.mur, s.murM)
	end
	piece({ 0.7, 7, 18 }, bas * CFrame.new(-13, 3.5, 0), s.mur, s.murM)
	for _, z in { -5.7, 5.7 } do
		piece({ 0.7, 7, 6.6 }, bas * CFrame.new(13, 3.5, z), s.mur, s.murM)
	end
	local ecailles = if (s.toitM or "Slate") == "Slate" or s.toitM == "RoofShingles" then "Slate" else "Wood"
	-- toits couverts d'écailles, une par une
	local function couvrir(q, l, p, h, debord)
		B.objet("ToitEcailles", q, {
			g = "ecailles",
			long = l,
			prof = p,
			haut = h,
			debord = debord,
			couleur = s.toit,
			bois = s.bois,
			matiere = ecailles,
		}, function()
			Details.toitPlat(q, l, p, h, s, debord)
		end)
	end
	couvrir(bas * CFrame.new(0, 7, 0), 26, 18, 6, 2)
	piece({ 20, 9, 10 }, bas * CFrame.new(0, 14, 0), s.mur, s.murM)
	couvrir(bas * CFrame.new(0, 18.4, 0), 20, 10, 6.5, 1.6)
	pignons(bas * CFrame.new(0, 18.4, 0), 20, 10, 6.5, s.mur, s.murM)
	pignons(bas * CFrame.new(0, 7, 0), 26, 18, 6, s.mur, s.murM)
	piece({ 6, 8, 6 }, bas * CFrame.new(0, 27, 0), s.mur, s.murM)
	-- clocher : abat-son sur chaque face, jupe, puis flèche
	for k = 0, 3 do
		local q = bas * CFrame.new(0, 28.6, 0) * CFrame.Angles(0, k * math.pi / 2, 0) * CFrame.new(0, 0, -3.02)
		piece({ 2.6, 3, 0.3 }, q, B.nuance(s.bois, 0.6), "Wood", { solide = false })
		for n = -1, 1 do
			piece({ 2.6, 0.2, 0.7 }, q * CFrame.new(0, n * 0.9, -0.2) * CFrame.Angles(0.5, 0, 0), s.bois, "Wood", {
				solide = false,
			})
		end
	end
	piece({ 8.4, 0.5, 8.4 }, bas * CFrame.new(0, 31.1, 0), s.bois, "Wood")
	local dore = { 206, 168, 84 }
	B.objet("Fleche", bas * CFrame.new(0, 31.5, 0), {
		g = "fleche",
		haut = 17,
		rayon = 4.5,
		couleur = s.toit,
		dore = dore,
		matiere = ecailles,
	}, function()
		B.pyramide(bas * CFrame.new(0, 31.3, 0), 4.5, 5, s.toit, s.toitM or "Slate")
		B.pyramide(bas * CFrame.new(0, 32.6, 0), 2.7, 14.4, B.nuance(s.toit, 0.95), s.toitM or "Slate")
		piece({ 0.3, 4, 0.3 }, bas * CFrame.new(0, 48, 0), dore, "Metal")
		piece({ 0.3, 0.3, 2 }, bas * CFrame.new(0, 48.6, 0), dore, "Metal")
	end)
	-- abside ronde au chevet, comme à Borgund : murs de planches, trois fenêtres, toit pointu
	local abside = bas * CFrame.new(-13.4, 0, 0)
	B.colonne(5.4, 3, abside * CFrame.new(0, -3, 0), s.pierre, s.pierreM)
	B.colonne(4.4, 5, abside, s.mur, s.murM)
	for _, h in { 0, 4.6 } do
		B.colonne(4.62, 0.4, abside * CFrame.new(0, h, 0), s.bois, "Wood", { solide = false })
	end
	for n = -3, 3 do -- montants, une fenêtre un intervalle sur deux
		local q = abside * CFrame.Angles(0, math.pi / 2 + n * 0.46, 0) * CFrame.new(0, 2.5, -4.42)
		if n % 2 == 0 then
			Details.fenetre(q, 1.1, 2.4, s)
		else
			piece({ 0.45, 4.6, 0.45 }, q, s.bois, "Wood", { solide = false })
		end
	end
	local toit = abside * CFrame.new(0, 5.2, 0)
	B.objet("ToitAbside", toit, {
		g = "fleche",
		rond = true,
		haut = 6,
		rayon = 5.3,
		couleur = s.toit,
		dore = dore,
		matiere = ecailles,
	}, function()
		B.pyramide(toit, 3.8, 6, s.toit, s.toitM or "Slate")
	end)
	-- rosace au-dessus de l'entrée, et une plus petite derrière
	for _, v in { { 10.15, 1 }, { -10.15, -1 } } do
		local q = bas * CFrame.new(v[1], 16.6, 0) * CFrame.Angles(0, -v[2] * math.pi / 2, 0)
		B.objet("Rosace", q, { g = "rosace", rayon = 1.9, couleur = B.nuance(s.bois, 0.9) }, function()
			piece({ 2.6, 2.6, 0.2 }, q * CFrame.Angles(0, 0, math.pi / 4), s.lumiere, "Neon", { solide = false })
		end)
	end
	-- hautes fenêtres et contreforts des murs longs
	for _, z in { -1, 1 } do
		for n = -2, 2 do
			local q = bas * CFrame.new(n * 4.8, 3.7, z * 9.42) * CFrame.Angles(0, if z > 0 then math.pi else 0, 0)
			if n % 2 == 0 then
				Details.fenetre(q, 1.5, 3.8, s)
			else
				piece({ 1.1, 5.4, 1.5 }, q * CFrame.new(0, -1, -0.5), s.bois, "Wood")
			end
		end
	end
	-- poteaux d'angle et sablières : le squelette d'une église en bois debout
	for _, z in { -1, 1 } do
		for _, x in { -1, 1 } do
			piece({ 0.8, 7, 0.8 }, bas * CFrame.new(x * 13.05, 3.5, z * 9.05), s.bois, "Wood")
			piece({ 0.7, 9, 0.7 }, bas * CFrame.new(x * 9.85, 14, z * 4.85), s.bois, "Wood", { solide = false })
		end
		for n = -3, 3 do -- croix de Saint-André sous le haut toit
			local q = bas * CFrame.new(n * 2.7, 16.4, z * 5.06)
			for _, a in { -0.72, 0.72 } do
				piece({ 0.28, 3.4, 0.2 }, q * CFrame.Angles(0, 0, a), s.bois, "Wood", { solide = false })
			end
		end
		piece({ 20, 0.4, 0.3 }, bas * CFrame.new(0, 15.1, z * 5.06), s.bois, "Wood", { solide = false })
	end
	-- porche devant l'entrée
	local porche = bas * CFrame.new(15, 0, 0) * CFrame.Angles(0, 0, 0)
	for _, z in { -3, 3 } do
		piece({ 0.8, 6, 0.8 }, porche * CFrame.new(1.4, 3, z), s.bois, "Wood")
	end
	couvrir(porche * CFrame.new(-0.4, 6, 0), 3.4, 7, 2.8, 0.7)
	for _, x in { -11, 11 } do -- têtes de dragon
		local q = bas * CFrame.new(x * 0.93, 24.4, 0) * CFrame.Angles(0, if x > 0 then 0 else math.pi, 0)
		B.objet("Dragon", q, { g = "figure", couleur = s.bois }, function()
			B.barre(
				(bas * CFrame.new(x, 25, 0)).Position,
				(bas * CFrame.new(x * 1.3, 28.5, 0)).Position,
				0.7,
				s.bois,
				"Wood"
			)
		end)
	end
	for k = 0, 3 do
		for _, z in { -4, 4 } do
			piece({ 1.4, 0.4, 5.6 }, bas * CFrame.new(-7 + k * 4.4, 1.6, z), s.bois, "WoodPlanks")
		end
	end
	local g = B.boule(0.9, bas * CFrame.new(0, 11, 0), s.lumiere, "Neon", { solide = false })
	B.lumiere(g, s.lumiere, 32, 1.6)
end

function B.sourceChaude(o, s, couleur)
	local c = couleur or { 90, 190, 190 }
	for k, v in { { 0, 0, 11 }, { 15, 7, 6 }, { -13, 9, 7 }, { 9, -13, 5 } } do
		local q = o * CFrame.new(v[1], 0, v[2])
		local eau
		B.objet("Vasque", q, { g = "vasque", rayon = v[3], couleur = c, graine = k }, function()
			B.colonne(v[3], 0.7, q * CFrame.new(0, -0.35, 0), { 222, 206, 170 }, "Limestone", { solide = false })
			eau = B.colonne(
				v[3] * 0.86,
				0.72,
				q * CFrame.new(0, -0.3, 0),
				c,
				"Glass",
				{ transparence = 0.25, reflet = 0.2, solide = false }
			)
		end)
		B.particules(eau, {
			couleur = { 236, 240, 244 },
			taille = { 3, 9 },
			vie = { 3, 5 },
			vitesse = { 2, 4 },
			debit = 6 - k,
			transparence = 0.72,
			angle = 14,
		})
		for n = 0, math.floor(v[3] * 1.3) do
			local a = n * math.pi * 2 / (math.floor(v[3] * 1.3) + 1)
			B.rocher(
				q * CFrame.Angles(0, a, 0) * CFrame.new(0, -0.35, -v[3]) * CFrame.Angles(0, hasard(0, 6), 0),
				hasard(1, 1.75),
				B.nuance(s.pierre, hasard(0.9, 1.08)),
				s.pierreM
			)
		end
	end
	B.banc(o * CFrame.new(-3, 0, -16) * CFrame.Angles(0, math.pi, 0), s)
end

function B.station(o, s)
	for k = -1, 1 do
		local q = o * CFrame.new(k * 17, 3.4, if k == 0 then 0 else 6)
		local peinture = if k == 0 then { 214, 92, 52 } else { 226, 228, 230 }
		B.objet("Cabine", q * CFrame.new(0, -3.4, 0), { g = "cabine", couleur = peinture }, function()
			piece({ 15, 8, 11 }, q * CFrame.new(0, 2, 0), peinture, "Metal")
			piece({ 15.6, 0.6, 11.6 }, q * CFrame.new(0, 6.2, 0), { 80, 84, 88 }, "Metal")
			for _, x in { -6, 6 } do
				for _, z in { -4, 4 } do
					B.colonne(0.45, 4.5, q * CFrame.new(x, -6, z), { 80, 84, 88 }, "Metal")
				end
			end
			for x = -1, 1 do
				piece(
					{ 2.6, 2.4, 0.3 },
					q * CFrame.new(x * 4.4, 2.8, -5.5),
					s.verre or { 255, 220, 160 },
					"Glass",
					{ solide = false }
				)
			end
		end)
	end
	local coupole = o * CFrame.new(-28, 0, -14)
	B.objet("Coupole", coupole, { g = "coupole" }, function()
		B.colonne(4.6, 5, coupole, { 226, 228, 230 }, "Metal")
		B.boule(4.6, coupole * CFrame.new(0, 5, 0), { 236, 238, 240 }, "SmoothPlastic")
	end)
	local mat = o * CFrame.new(26, 0, -14)
	B.objet("Mat", mat, { g = "mat", haut = 34 }, function()
		B.colonne(0.5, 34, mat, { 170, 60, 50 }, "Metal")
		for k = 0, 3 do
			piece(
				{ 5 - k, 0.3, 0.3 },
				mat * CFrame.new(0, 12 + k * 6, 0) * CFrame.Angles(0, k, 0),
				{ 220, 220, 222 },
				"Metal"
			)
		end
	end)
	local feu = B.boule(0.7, o * CFrame.new(26, 34.6, -14), { 255, 60, 40 }, "Neon", { solide = false })
	B.lumiere(feu, { 255, 60, 40 }, 30, 2)
	for k = 0, 3 do
		local q = o * CFrame.new(-9 + k * 7, 0, -18)
		B.objet("Solaire", q, { g = "solaire" }, function()
			piece(
				{ 6, 0.3, 4.6 },
				q * CFrame.new(0, 2.6, 0) * CFrame.Angles(0.68, 0, 0),
				{ 34, 52, 92 },
				"Glass",
				{ reflet = 0.25 }
			)
			B.colonne(0.3, 3, q, { 80, 84, 88 }, "Metal")
		end)
	end
	for k = 0, 2 do
		B.caisse(o * CFrame.new(12 + k * 3.4, 0, -8) * CFrame.Angles(0, k * 0.4, 0), s)
	end
end

function B.belvedere(o, s)
	local c = B.nuance(s.bois, 1.15)
	for k = 0, 9 do
		piece(
			{ 20, 0.5, 1.8 },
			o * CFrame.new(0, 0.9, -8.6 + k * 1.9),
			B.nuance(c, 0.94 + 0.04 * (k % 3)),
			"WoodPlanks"
		)
	end
	for _, x in { -9, 9 } do
		for _, z in { -8.5, 8.5 } do
			B.colonne(0.6, 6, o * CFrame.new(x, -5, z), s.bois, "Wood")
		end
	end
	local coins = { { -9.6, 9 }, { -9.6, -9 }, { 9.6, -9 }, { 9.6, 9 } }
	for k = 1, 3 do
		local a, b = coins[k], coins[k + 1]
		B.cloture((o * CFrame.new(a[1], 1.1, a[2])).Position, (o * CFrame.new(b[1], 1.1, b[2])).Position, s)
	end
	B.banc(o * CFrame.new(-4, 1.1, 2), s)
	local vue = o * CFrame.new(5, 1.1, -6)
	B.objet("LongueVue", vue, { g = "longuevue" }, function()
		B.colonne(0.3, 3.8, vue, { 60, 62, 66 }, "Metal")
		B.tuyau(
			(vue * CFrame.new(0, 4.2, -1.8)).Position,
			(vue * CFrame.new(0, 4.7, 1.6)).Position,
			0.55,
			{ 170, 140, 70 },
			"Metal"
		)
	end)
	B.lampadaire(o * CFrame.new(-8.2, 1.1, -7) * CFrame.Angles(0, 0.8, 0), s)
	-- kiosque : charpente ouverte sur la vue, sous le même toit que les maisons du pays
	local kiosque = o * CFrame.new(0, 1.15, 2.4)
	B.objet("Kiosque", kiosque, { g = "kiosque", bois = B.nuance(s.bois, 1.1), pierre = s.pierre }, function()
		for _, x in { -6, 6 } do
			for _, z in { -4, 4 } do
				piece({ 0.7, 7.8, 0.7 }, kiosque * CFrame.new(x, 3.9, z), s.bois, "Wood")
			end
			piece({ 0.6, 0.7, 9.4 }, kiosque * CFrame.new(x, 7.8, 0), s.bois, "Wood", { solide = false })
		end
		for _, z in { -4, 4 } do
			piece({ 13.4, 0.7, 0.6 }, kiosque * CFrame.new(0, 7.4, z), s.bois, "Wood", { solide = false })
		end
	end)
	B.toit(kiosque * CFrame.new(0, 8, 0), 12.6, 8.6, 3.4, s, 1.3)
	for k = 0, 1 do -- marches du côté ouvert
		piece({ 7, 0.4, 1.3 }, o * CFrame.new(0, 0.65 - k * 0.45, 10.1 + k * 1.1), B.nuance(c, 0.92), "WoodPlanks")
	end
end

-- Ponton de bois qui part de `o` vers -Z.
function B.ponton(o, longueur, s)
	for k = 0, math.floor(longueur / 2) - 1 do
		piece(
			{ 8, 0.45, 1.85 },
			o * CFrame.new(0, 0, -k * 2 - 1),
			B.nuance(s.bois, 1.05 + 0.08 * (k % 3)),
			"WoodPlanks"
		)
		if k % 6 == 0 then
			for _, x in { -3.8, 3.8 } do
				B.colonne(0.55, 24, o * CFrame.new(x, -21.5, -k * 2 - 1), B.nuance(s.bois, 0.75), "Wood")
			end
		end
	end
	B.lampadaire(o * CFrame.new(3.2, 0.2, -longueur + 2) * CFrame.Angles(0, 1.57, 0), s)
end

-- Village : maisons en cercle, place avec puits, marché, lampadaires. Renvoie les portes.
function B.village(o, r, s, nb: number?)
	local portes = {}
	local n = nb or 6
	for k = 0, n - 1 do
		local a = (k + 0.5) * math.pi * 2 / n
		local l, p = hasard(18, 23), hasard(15, 18)
		-- la porte (avant, -Z) regarde le centre
		local q = o
			* CFrame.Angles(0, a, 0)
			* CFrame.new(0, 0, -(r - 14))
			* CFrame.Angles(0, math.pi + hasard(-0.18, 0.18), 0)
		local style = table.clone(s)
		style.mur = B.nuance((s.murs or { s.mur })[k % #(s.murs or { 1 }) + 1], hasard(0.95, 1.05))
		table.insert(portes, B.maison(q, l, p, style))
		if not s.abandon then
			B.tonneau(q * CFrame.new(l / 2 + 2, 0, -p / 2 + 2), s)
		end
		if k % 2 == 0 then
			B.caisse(q * CFrame.new(-l / 2 - 2.4, 0, -p / 2 + 2) * CFrame.Angles(0, 0.3, 0), s)
		end
		B.lampadaire(
			o * CFrame.Angles(0, a + math.pi / n, 0) * CFrame.new(0, 0, -(r * 0.52)) * CFrame.Angles(0, math.pi, 0),
			s
		)
	end
	B.puits(o * CFrame.new(r * 0.2, 0, r * 0.12), s)
	local toiles = { { 176, 60, 48 }, { 58, 106, 130 }, { 196, 148, 62 } }
	for k = 0, 2 do
		B.etal(
			o * CFrame.Angles(0, 2.2 + k * 0.62, 0) * CFrame.new(0, 0, -r * 0.36) * CFrame.Angles(0, math.pi, 0),
			s,
			toiles[k + 1]
		)
	end
	for k = 0, 2 do
		B.banc(o * CFrame.Angles(0, -0.6 + k * 0.8, 0) * CFrame.new(0, 0, -r * 0.3), s)
	end
	return portes
end

--------------------------------------------------------------------------------
-- Animaux (modèles animés par l'interface des joueurs, voir Ecran)
--------------------------------------------------------------------------------

-- Quadrupède, tête vers -Z. t = { long, haut, large, cou, tete, queue, bois, couleur, ventre }.
local CHAMPS = {
	"long",
	"haut",
	"large",
	"cou",
	"tete",
	"queue",
	"bois",
	"cornes",
	"couleur",
	"ventre",
	"pattes",
	"taches",
	"criniere",
	"sabots",
	"griffes",
	"oreilles",
	"touffue",
	"bout",
	"leve",
	"fin",
	"museau",
	"epais",
	"grosses",
	"nez",
	"iris",
	"yeux",
	"laine",
	"face",
	"felin",
	"rondes",
	"masqueClair",
	"mignon",
}

-- Une créature : ses pièces simples (secours) et le plan de sa vraie peau, posée chez chaque joueur
-- par moteur/Betes.client.luau. `o` = pieds de la créature. Les pièces lumineuses restent visibles,
-- sauf si la peau a ses propres lueurs (`tout`).
function B.chair(m, o, plan, tout: boolean?)
	m:SetAttribute("Chair", Chair.ecrire(plan))
	m:SetAttribute("Repere", m.PrimaryPart.CFrame:Inverse() * o)
	m:AddTag("Chair")
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and (tout or p.Material ~= Enum.Material.Neon) then
			p:SetAttribute("Chair", true)
		end
	end
	return m
end

-- Objet : habille un modèle déjà bâti de sa belle version (moteur/Objets).
-- e = échelle, pour les genres dessinés à la taille 1. gardees : les pièces lumineuses restent.
function B.habiller(m, o, plan, e: number?, gardees: boolean?)
	B.chair(m, o, plan)
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- ses pièces arrivent toutes ensemble
	m:SetAttribute("Pose", true) -- immobile, sauf si `souder` en fait un objet qui se déplace
	if not gardees then
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p:SetAttribute("Chair", true)
			end
		end
	end
	if e and e ~= 1 then
		local r = m:GetAttribute("Repere")
		m:SetAttribute("Echelle", e)
		m:SetAttribute("Repere", CFrame.new(r.Position / e) * r.Rotation)
	end
	return m
end

function B.objet(nom: string, o, plan, f, e: number?, gardees: boolean?)
	local rendu
	local m = B.modele(nom, function(modele)
		rendu = f()
		return modele:FindFirstChildWhichIsA("BasePart")
	end)
	B.habiller(m, o, plan, e, gardees)
	return rendu
end

function B.quadrupede(o, t, parentModele)
	local ancien = parent
	local m = Instance.new("Model")
	parent = m
	local c, v = t.couleur, t.ventre or B.nuance(t.couleur, 1.2)
	local L, H, W = t.long, t.haut, t.large
	local opt = { solide = false }
	local corps = piece({ W, W * 1.05, L }, o * CFrame.new(0, H, 0), c, t.materiau or "Carpet", opt)
	B.boule(W * 0.56, o * CFrame.new(0, H + W * 0.02, -L / 2), c, t.materiau or "Carpet", opt)
	B.boule(W * 0.58, o * CFrame.new(0, H, L / 2), c, t.materiau or "Carpet", opt)
	piece({ W * 0.8, W * 0.3, L * 0.9 }, o * CFrame.new(0, H - W * 0.45, 0), v, t.materiau or "Carpet", opt)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local a = (o * CFrame.new(x * W * 0.36, H - W * 0.3, z * L * 0.42)).Position
			local g = (o * CFrame.new(x * W * 0.38, H * 0.42, z * L * 0.42 + W * 0.14)).Position
			local p = (o * CFrame.new(x * W * 0.38, 0, z * L * 0.42 - W * 0.04)).Position
			B.tuyau(a, g, W * 0.19, c, t.materiau or "Carpet", opt)
			B.tuyau(g, p, W * 0.12, B.nuance(c, 0.8), t.materiau or "Carpet", opt)
		end
	end
	local base = (o * CFrame.new(0, H + W * 0.3, -L / 2 - W * 0.1)).Position
	local tete = (o * CFrame.new(0, H + W * 0.3 + t.cou, -L / 2 - W * 0.3 - t.cou * 0.45)).Position
	B.tuyau(base, tete, W * 0.27, c, t.materiau or "Carpet", opt)
	local q = CFrame.lookAt(tete, tete + o.LookVector)
	piece({ t.tete * 0.72, t.tete * 0.8, t.tete }, q, c, t.materiau or "Carpet", opt)
	piece(
		{ t.tete * 0.5, t.tete * 0.5, t.tete * 0.9 },
		q * CFrame.new(0, -t.tete * 0.12, -t.tete * 0.8),
		B.nuance(c, 1.1),
		t.materiau or "Carpet",
		opt
	)
	for _, x in { -1, 1 } do
		B.boule(
			t.tete * 0.09,
			q * CFrame.new(x * t.tete * 0.37, t.tete * 0.12, -t.tete * 0.28),
			t.yeux or { 16, 14, 14 },
			if t.yeux then "Neon" else "SmoothPlastic",
			opt
		)
		piece(
			{ t.tete * 0.18, t.tete * 0.5, t.tete * 0.12 },
			q * CFrame.new(x * t.tete * 0.38, t.tete * 0.6, t.tete * 0.3) * CFrame.Angles(0, 0, -x * 0.5),
			c,
			t.materiau or "Carpet",
			opt
		)
		if t.bois then
			local a = q * CFrame.new(x * t.tete * 0.2, t.tete * 0.4, t.tete * 0.1)
			local p1, p2 =
				(a * CFrame.new(x * t.bois * 0.35, t.bois * 0.45, t.bois * 0.2)).Position,
				(a * CFrame.new(x * t.bois * 0.5, t.bois, -t.bois * 0.05)).Position
			B.tuyau(a.Position, p1, 0.14 * t.tete, { 176, 154, 122 }, "Wood", opt)
			B.tuyau(p1, p2, 0.11 * t.tete, { 176, 154, 122 }, "Wood", opt)
			B.tuyau(
				p1,
				(a * CFrame.new(x * t.bois * 0.75, t.bois * 0.7, t.bois * 0.3)).Position,
				0.09 * t.tete,
				{ 176, 154, 122 },
				"Wood",
				opt
			)
			B.tuyau(
				p1:Lerp(p2, 0.5),
				(a * CFrame.new(x * t.bois * 0.2, t.bois * 0.95, -t.bois * 0.3)).Position,
				0.08 * t.tete,
				{ 176, 154, 122 },
				"Wood",
				opt
			)
		end
	end
	if t.queue then
		B.tuyau(
			(o * CFrame.new(0, H + W * 0.25, L / 2 + W * 0.4)).Position,
			(o * CFrame.new(0, H - t.queue * 0.4, L / 2 + W * 0.4 + t.queue * 0.7)).Position,
			W * 0.12,
			B.nuance(c, 0.75),
			t.materiau or "Carpet",
			opt
		)
	end
	m.PrimaryPart = corps
	local plan = { g = t.genre or "quadrupede" }
	for _, cle in CHAMPS do
		plan[cle] = if t[cle] == true then 1 else t[cle]
	end
	if t.yeux then
		plan.iris = { 255, 90, 50 }
	end
	B.chair(m, o, plan, true)
	m.Parent = parentModele or ancien
	parent = ancien
	return m
end

-- Dinosaure sur deux pattes (allosaure), tête vers -Z. `k` : échelle (1 = 9 studs de haut).
function B.dinosaure(o, k, couleur, raie, parentModele, options)
	local ancien = parent
	local m = Instance.new("Model")
	parent = m
	local opt = { solide = false }
	local c, v, mat = couleur, B.nuance(couleur, 1.35), "Leather"
	local function p(x, y, z)
		return (o * CFrame.new(x * k, y * k, z * k)).Position
	end
	local corps =
		piece({ 3 * k, 3.2 * k, 5.4 * k }, o * CFrame.new(0, 6 * k, 0) * CFrame.Angles(0.12, 0, 0), c, mat, opt)
	piece({ 2.4 * k, 1.1 * k, 5 * k }, o * CFrame.new(0, 4.5 * k, 0) * CFrame.Angles(0.12, 0, 0), v, mat, opt)
	B.boule(1.55 * k, CFrame.new(p(0, 6.4, -2.6)), c, mat, opt)
	B.boule(1.6 * k, CFrame.new(p(0, 5.8, 2.6)), c, mat, opt)
	B.tuyau(p(0, 6.6, -2.8), p(0, 8.8, -4.4), 1.05 * k, c, mat, opt)
	local rayons, points =
		{ 1.25, 0.95, 0.65, 0.35 }, { { 5.9, 3 }, { 5.6, 5.4 }, { 5.8, 7.8 }, { 6.3, 10 }, { 7, 12 } }
	for n = 1, 4 do
		B.tuyau(
			p(0, points[n][1], points[n][2]),
			p(0, points[n + 1][1], points[n + 1][2]),
			rayons[n] * k,
			B.nuance(c, 1 - n * 0.03),
			mat,
			opt
		)
	end
	-- crâne, mâchoire ouverte, dents
	local t = o * CFrame.new(0, 9.4 * k, -5.4 * k)
	piece({ 1.9 * k, 1.5 * k, 2 * k }, t, c, mat, opt)
	piece({ 1.5 * k, 1 * k, 2.6 * k }, t * CFrame.new(0, -0.05 * k, -2 * k), c, mat, opt)
	piece({ 1.35 * k, 0.45 * k, 3 * k }, t * CFrame.new(0, -1 * k, -1.7 * k) * CFrame.Angles(-0.2, 0, 0), v, mat, opt)
	for n = 0, 4 do
		for _, x in { -1, 1 } do
			piece(
				{ 0.14 * k, 0.38 * k, 0.16 * k },
				t * CFrame.new(x * 0.62 * k, -0.65 * k, (-1 - n * 0.5) * k),
				{ 240, 234, 214 },
				"SmoothPlastic",
				opt
			)
		end
	end
	for _, x in { -1, 1 } do
		B.boule(0.2 * k, t * CFrame.new(x * 0.93 * k, 0.35 * k, -0.4 * k), { 255, 190, 60 }, "Neon", opt)
		piece({ 0.3 * k, 0.35 * k, 1.1 * k }, t * CFrame.new(x * 0.75 * k, 0.8 * k, -0.4 * k), raie, mat, opt)
		-- pattes : cuisse, tibia, pied
		B.tuyau(p(x * 1.5, 5.8, 1), p(x * 1.75, 3.2, -0.5), 0.95 * k, c, mat, opt)
		B.tuyau(p(x * 1.75, 3.3, -0.5), p(x * 1.75, 1, 1.1), 0.52 * k, c, mat, opt)
		B.tuyau(p(x * 1.75, 1, 1.1), p(x * 1.75, 0.3, 0), 0.36 * k, B.nuance(c, 0.85), mat, opt)
		piece(
			{ 1.1 * k, 0.45 * k, 1.9 * k },
			o * CFrame.new(x * 1.75 * k, 0.22 * k, -0.7 * k),
			B.nuance(c, 0.85),
			mat,
			opt
		)
		B.tuyau(p(x * 1.3, 6, -2.6), p(x * 1.6, 5, -3.7), 0.26 * k, c, mat, opt)
	end
	for n = 0, 6 do -- crête dorsale
		local z = -2.6 + n * 1.7
		piece(
			{ 0.3 * k, (1.3 - math.abs(n - 2) * 0.17) * k, 0.9 * k },
			o
				* CFrame.new(0, (if z < 2.6 then 7.9 - z * 0.12 else 6.9 - (z - 2.6) * 0.09) * k, z * k)
				* CFrame.Angles(0.4, 0, 0),
			raie,
			mat,
			opt
		)
	end
	m.PrimaryPart = corps
	local plan = { g = "dino", k = k, couleur = couleur, raie = raie }
	for cle, valeur in options or {} do
		plan[cle] = valeur
	end
	B.chair(m, o, plan, true) -- la peau a ses propres yeux, qui tournent avec la tête
	m.Parent = parentModele or ancien
	parent = ancien
	return m
end

--------------------------------------------------------------------------------
-- Pièces des jeux
--------------------------------------------------------------------------------

-- Réunit un modèle en un seul bloc mobile : seule la pièce principale est ancrée, les
-- autres lui sont soudées. Le serveur n'a alors qu'une position à envoyer aux joueurs.
function B.souder(modele, ancre: boolean?)
	local p = modele.PrimaryPart
	modele:SetAttribute("Pose", nil)
	for _, d in modele:GetDescendants() do
		if d:IsA("Model") then
			d:SetAttribute("Pose", nil)
		end
		if d:IsA("BasePart") then
			d.CanCollide, d.CanTouch, d.CanQuery, d.Massless = false, false, false, true
			d.Anchored = d == p and ancre ~= false
			if d ~= p then
				local w = Instance.new("Weld")
				w.Part0, w.Part1 = p, d
				w.C0 = p.CFrame:Inverse() * d.CFrame
				w.Parent = d
			end
		end
	end
	return modele
end

function B.modele(nom: string, f)
	local ancien, m = parent, Instance.new("Model")
	m.Name = nom
	parent = m
	local principale = f(m)
	parent = ancien
	m.PrimaryPart = principale
	m.Parent = ancien
	return m
end

function B.cristaux(o, r, couleur, nb: number?)
	for k = 0, (nb or 5) - 1 do
		local h = r * hasard(1.1, 2.4)
		local q = o
			* CFrame.Angles(0, k * 2.4, 0)
			* CFrame.new(0, 0, -r * 0.4 * (if k == 0 then 0 else 1))
			* CFrame.Angles(if k == 0 then 0 else -hasard(0.25, 0.7), 0, 0)
		piece(
			{ r * 0.42, h, r * 0.42 },
			q * CFrame.new(0, h / 2 - r * 0.2, 0) * CFrame.Angles(0, hasard(0, 1.5), 0),
			B.nuance(couleur, hasard(0.8, 1.15)),
			"Glass",
			{ reflet = 0.12, transparence = 0.12 }
		)
		piece(
			{ r * 0.3, r * 0.3, r * 0.3 },
			q * CFrame.new(0, h - r * 0.2, 0) * CFrame.Angles(0.78, 0, 0.62),
			B.nuance(couleur, 1.2),
			"Neon",
			{ solide = false }
		)
	end
end

-- Bloc de minerai à piocher.
function B.filon(o, couleur, roche)
	return B.modele("Filon", function()
		local base = piece(
			{ 5.4, 4.6, 5 },
			o * CFrame.new(0, 1.8, 0) * CFrame.Angles(0.2, hasard(0, 6), 0.12),
			roche,
			"Slate",
			{ nom = "Roche" }
		)
		piece(
			{ 4, 3.4, 4.2 },
			o * CFrame.new(1.7, 1.2, 0.8) * CFrame.Angles(-0.2, hasard(0, 6), 0.3),
			B.nuance(roche, 0.88),
			"Slate"
		)
		for k = 0, 6 do
			local a = k * 0.9
			piece(
				{ 1.1, 1.1, 1.1 },
				o * CFrame.new(math.cos(a) * 2.5, 1.2 + (k % 4) * 0.95, math.sin(a) * 2.4) * CFrame.Angles(k, a, 0.6),
				couleur,
				if k % 3 == 0 then "Neon" else "Glass",
				{ solide = false, reflet = 0.15 }
			)
		end
		return base
	end)
end

local function nidSimple(o, paille)
	for ring = 0, 1 do
		for k = 0, 13 do
			local a = k * math.pi * 2 / 14 + ring * 0.2
			piece(
				{ 1.5, 1.5, 7.4 },
				o
					* CFrame.Angles(0, a, 0)
					* CFrame.new(0, 0.6 + ring * 1.1, -10 + ring * 0.9)
					* CFrame.Angles(0, math.pi / 2 + hasard(-0.25, 0.25), hasard(-0.2, 0.2)),
				B.nuance(paille, hasard(0.8, 1.15)),
				"Wood",
				{ forme = nil }
			)
		end
	end
	B.colonne(9.6, 0.8, o * CFrame.new(0, -0.3, 0), B.nuance(paille, 0.9), "Grass")
end

function B.nid(o, couleur, paille, pierre)
	B.objet("Branchages", o, { g = "nid", couleur = paille }, function()
		nidSimple(o, paille)
	end)
	for k = 0, 4 do
		B.rocher(o * CFrame.Angles(0, k * 1.26 + 0.4, 0) * CFrame.new(0, 0, -19), 3.4, pierre, "Slate")
	end
	local balise = B.boule(0.6, o * CFrame.new(0, 13, 0), couleur, "Neon", { solide = false, transparence = 0.2 })
	B.lumiere(balise, couleur, 40, 1.2)
end

function B.oeuf(o, r, couleur, tache)
	return B.modele("Oeuf", function()
		local bas = B.boule(r, o * CFrame.new(0, r, 0), couleur, "SmoothPlastic", { nom = "Coquille" })
		B.boule(r * 0.82, o * CFrame.new(0, r * 1.52, 0), couleur, "SmoothPlastic", { solide = false })
		for k = 0, 6 do
			local q = o * CFrame.new(0, r, 0) * CFrame.Angles(0, k * 0.95, 0) * CFrame.Angles((k % 3 - 1) * 0.6, 0, 0)
			B.boule(r * 0.24, q * CFrame.new(0, 0, -r * 0.84), tache, "Neon", { solide = false })
		end
		return bas
	end)
end

-- Guirlande de fanions et d'ampoules entre deux points, qui pend au milieu.
function B.guirlande(a, b, couleurs, s)
	local n = math.max(6, math.floor((b - a).Magnitude / 4.6))
	local avant = a
	for k = 1, n do
		local t = k / n
		local p = a:Lerp(b, t) - Vector3.new(0, 4 * (b - a).Magnitude * 0.07 * t * (1 - t), 0)
		B.tuyau(avant, p, 0.07, B.nuance(s.bois, 0.6), "Carpet", { solide = false })
		if k < n then
			local cf = CFrame.lookAt(p, p + (b - a):Cross(Vector3.new(0, 1, 0)))
			if k % 3 == 0 then
				B.boule(0.42, cf * CFrame.new(0, -0.5, 0), s.lumiere, "Neon", { solide = false })
			else
				piece(
					{ 1.5, 1.5, 0.12 },
					cf * CFrame.new(0, -0.9, 0) * CFrame.Angles(0, 0, math.pi / 4),
					couleurs[k % #couleurs + 1],
					"Carpet",
					{ solide = false }
				)
			end
		end
		avant = p
	end
end

-- Bac à fleurs : `couleurs` des fleurs, `feuille` du feuillage.
local function bacSimple(o, couleurs, feuille, s)
	piece({ 6, 1.7, 2.6 }, o * CFrame.new(0, 0.7, 0), B.nuance(s.bois, 1.05), "WoodPlanks")
	piece({ 5.4, 0.3, 2 }, o * CFrame.new(0, 1.6, 0), { 92, 70, 52 }, "Ground", { solide = false })
	for k = 0, 4 do
		local q = o * CFrame.new(-2.1 + k * 1.05, 1.7, hasard(-0.4, 0.4))
		B.boule(0.78, q, B.nuance(feuille, hasard(0.85, 1.15)), "LeafyGrass", { solide = false })
		B.boule(
			0.5,
			q * CFrame.new(hasard(-0.2, 0.2), hasard(0.7, 1.1), hasard(-0.3, 0.3)),
			couleurs[k % #couleurs + 1],
			"Carpet",
			{ solide = false }
		)
	end
end

function B.bac(o, couleurs, feuille, s)
	local plan = { g = "bac", bois = B.nuance(s.bois, 1.05), feuille = feuille, graine = math.floor(hasard(1, 3.99)) }
	for k = 1, 5 do
		plan["fleur" .. k] = couleurs[(k - 1) % #couleurs + 1]
	end
	B.objet("BacFleuri", o, plan, function()
		bacSimple(o, couleurs, feuille, s)
	end)
end

-- Statue d'un œuf au milieu d'un bassin : le cœur du camp.
function B.fontaineOeuf(o, couleur, tache, s)
	B.colonne(11, 1.4, o * CFrame.new(0, -0.3, 0), s.pierre, s.pierreM)
	B.colonne(9.8, 0.3, o * CFrame.new(0, 1, 0), { 90, 180, 206 }, "Glass", {
		transparence = 0.3,
		reflet = 0.25,
		solide = false,
	})
	B.colonne(4.6, 3.4, o, B.nuance(s.pierre, 1.1), s.pierreM)
	B.colonne(5.4, 0.6, o * CFrame.new(0, 3.2, 0), B.nuance(s.pierre, 0.9), s.pierreM)
	B.oeuf(o * CFrame.new(0, 3.6, 0), 4, couleur, tache)
	local coeur = B.boule(0.5, o * CFrame.new(0, 13.4, 0), couleur, "Neon", { solide = false })
	B.lumiere(coeur, couleur, 34, 1)
	B.particules(coeur, {
		couleur = B.nuance(couleur, 1.2),
		taille = { 0.25, 0.7 },
		vie = { 2, 3.4 },
		vitesse = { 2, 5 },
		debit = 9,
		transparence = 0.2,
		angle = 180,
		poussee = -2,
		eclat = 0.8,
	})
end

-- Planche au nom du propriétaire, lisible des deux côtés ; le mode écrit dans « Nom ».
function B.enseigne(o, s)
	local planche = piece({ 20, 4, 0.6 }, o, B.nuance(s.bois, 1.2), "WoodPlanks", { nom = "Enseigne" })
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui")
		g.Face, g.CanvasSize = face, roblox.Vector2.new(600, 120)
		local t = Instance.new("TextLabel")
		t.Name = "Nom"
		t.Size, t.BackgroundTransparency, t.TextScaled = roblox.UDim2.fromScale(1, 1), 1, true
		t.Font, t.TextColor3, t.Text = Enum.Font.FredokaOne, B.encre(B.nuance(s.bois, 1.2)), "Libre · Open" -- dans les deux langues : le serveur l'écrit pour tous
		t.Parent = g
		g.Parent = planche
	end
	return planche
end

-- Enclos d'un joueur : dalle, clôture, huit socles à œufs, enseigne au nom du propriétaire.
function B.enclos(o, s, couleur)
	return B.modele("Enclos", function(m)
		local dalle = piece({ 46, 1, 40 }, o * CFrame.new(0, 0.1, 0), { 166, 148, 116 }, "Pavement", { nom = "Dalle" })
		piece({ 47.5, 0.7, 41.5 }, o * CFrame.new(0, -0.1, 0), couleur, "SmoothPlastic")
		for _, x in { -23, 23 } do
			B.cloture((o * CFrame.new(x, 0.5, -20)).Position, (o * CFrame.new(x, 0.5, 20)).Position, s)
		end
		B.cloture((o * CFrame.new(-23, 0.5, 20)).Position, (o * CFrame.new(23, 0.5, 20)).Position, s)
		for k = 0, 7 do
			local q = o * CFrame.new(-16.5 + (k % 4) * 11, 0.6, 9 - math.floor(k / 4) * 15)
			B.colonne(3.6, 0.7, q, B.nuance(s.pierre, 0.9), "Slate", { nom = "Socle" .. (k + 1) })
			-- un nid de paille cerclé de la couleur du joueur : le disque entier en Neon éblouissait (vu dans Studio)
			B.colonne(3.1, 0.78, q, couleur, "SmoothPlastic", { solide = false })
			B.objet(
				"NidPaille",
				q * CFrame.new(0, 0.76, 0) * CFrame.Angles(0, k * 1.3, 0),
				{ g = "nidpaille", couleur = { 222, 190, 124 } },
				function()
					B.colonne(2.6, 0.5, q * CFrame.new(0, 0.2, 0), { 222, 190, 124 }, "Sand", { solide = false })
				end
			)
		end
		for _, x in { -9, 9 } do
			B.colonne(0.7, 12, o * CFrame.new(x, 0.5, -20), s.bois, "Wood")
		end
		B.enseigne(o * CFrame.new(0, 11, -20), s)
		m:SetAttribute("Porte", (o * CFrame.new(0, 0.6, -14)).Position)
		return dalle
	end)
end

function B.forge(o, s)
	piece({ 24, 1.2, 20 }, o * CFrame.new(0, 0.2, 0), s.pierre, s.pierreM)
	for _, x in { -10.5, 10.5 } do
		for _, z in { -8.5, 8.5 } do
			piece({ 1.3, 11, 1.3 }, o * CFrame.new(x, 6, z), s.bois, "Wood")
		end
	end
	B.toit(o * CFrame.new(0, 11.4, 0), 23, 19, 6, s, 1.6)
	piece({ 9, 6, 5 }, o * CFrame.new(0, 3.8, 6), s.pierre, "Brick")
	piece({ 5, 14, 4 }, o * CFrame.new(0, 13, 6.4), s.pierre, "Brick")
	local braise = piece({ 5.4, 2, 0.6 }, o * CFrame.new(0, 3.6, 3.4), { 255, 116, 36 }, "Neon", { solide = false })
	B.lumiere(braise, { 255, 136, 60 }, 34, 2.4)
	B.particules(braise, {
		texture = "rbxasset://textures/particles/fire_main.dds",
		couleur = { 255, 140, 60 },
		taille = { 1.6, 0.3 },
		vie = { 0.5, 1 },
		vitesse = { 2, 4 },
		debit = 18,
		eclat = 0.8,
		transparence = 0.3,
	})
	local enclume = B.objet("Billot", o * CFrame.new(0, 0.8, -2), { g = "enclume" }, function()
		local table_ = piece(
			{ 3.6, 1.2, 1.5 },
			o * CFrame.new(0, 3.4, -2),
			{ 66, 68, 74 },
			"Metal",
			{ nom = "Enclume" }
		)
		piece({ 1.5, 1.8, 1.3 }, o * CFrame.new(0, 1.9, -2), { 54, 56, 62 }, "Metal")
		B.tuyau(
			(o * CFrame.new(1.7, 3.5, -2)).Position,
			(o * CFrame.new(3.2, 3.6, -2)).Position,
			0.36,
			{ 66, 68, 74 },
			"Metal"
		)
		return table_
	end)
	for k = 0, 4 do
		piece(
			{ 0.35, 4.6, 0.8 },
			o * CFrame.new(-9.4, 3.6, -5 + k * 1.8) * CFrame.Angles(0, 0, 0.25),
			{ 186, 192, 204 },
			"Metal"
		)
	end
	B.tonneau(o * CFrame.new(8, 0.8, -5), s)
	return enclume
end

-- Personnage immobile (campeur, passant, voleur). Couleurs : peau, haut, bas, cheveux.
-- `c.pose` : rien (bras tendus devant), "salut" (un bras levé, l'autre le long du corps) ou
-- "cheval" (assis, mains sur les rênes). Les deux dernières laissent voir le visage et le sourire.
function B.personnage(nom, o, c)
	local m = B.modele(nom, function()
		local torse = piece({ 2, 2, 1 }, o * CFrame.new(0, 3, 0), c.haut, "Carpet")
		piece({ 1.2, 1.2, 1.2 }, o * CFrame.new(0, 4.6, 0), c.peau, "SmoothPlastic")
		piece({ 1.35, 0.5, 1.35 }, o * CFrame.new(0, 5.2, 0.05), c.cheveux, "Carpet")
		for _, x in { -1, 1 } do
			local bras = CFrame.new(x * 1.45, 3.4, -0.4) * CFrame.Angles(-0.9, 0, 0)
			local jambe = CFrame.new(x * 0.5, 1, 0)
			if c.pose == "cheval" then
				bras = CFrame.new(x * 1.2, 3.2, -0.75) * CFrame.Angles(1, 0, -x * 0.25)
				jambe = CFrame.new(x * 1.15, 1.5, -0.35) * CFrame.Angles(0.5, 0, x * 0.42)
			elseif c.pose == "salut" then
				bras = if x > 0
					then CFrame.new(1.75, 4.55, 0) * CFrame.Angles(0, 0, math.pi - 0.4)
					else CFrame.new(-1.5, 3, 0) * CFrame.Angles(0, 0, -0.14)
			end
			piece({ 0.9, 2, 0.95 }, o * jambe, c.bas, "Carpet")
			piece({ 0.8, 2, 0.9 }, o * bras, c.haut, "Carpet")
			local main = if c.pose
				then bras * CFrame.new(0, -1.2, 0)
				else CFrame.new(x * 1.45, 4.1, -1.2) * bras.Rotation
			piece({ 0.8, 0.5, 0.9 }, o * main, c.peau, "SmoothPlastic")
			B.boule(if c.pose then 0.15 else 0.12, o * CFrame.new(x * 0.28, 4.7, -0.6), { 24, 22, 22 }, "SmoothPlastic")
			if c.pose then
				local sourire = CFrame.new(x * 0.17, 4.33, -0.61) * CFrame.Angles(0, 0, x * 0.35)
				piece({ 0.36, 0.1, 0.06 }, o * sourire, { 120, 52, 44 }, "SmoothPlastic")
			end
		end
		return torse
	end)
	local plan = table.clone(c)
	plan.g = "humain"
	return B.chair(m, o, plan)
end

-- Oiseau posé au sol. `t` : haut (dos), corps, cou, pattes, bec et leurs couleurs.
function B.echassier(o, t, parentModele)
	local ancien = parent
	local m = Instance.new("Model")
	parent = m
	local opt = { solide = false }
	local r = t.corps
	local dos = piece({ r * 1.1, r * 1.1, r * 2 }, o * CFrame.new(0, t.haut, 0), t.couleur, "Carpet", opt)
	B.boule(r * 0.62, o * CFrame.new(0, t.haut, -r * 0.9), t.ventre or t.couleur, "Carpet", opt)
	piece(
		{ r * 0.8, r * 0.3, r * 1.2 },
		o * CFrame.new(0, t.haut + r * 0.2, r * 1.3) * CFrame.Angles(0.25, 0, 0),
		t.queue or t.couleur,
		"Carpet",
		opt
	)
	for _, x in { -1, 1 } do
		piece(
			{ r * 0.2, r * 0.8, r * 1.7 },
			o * CFrame.new(x * r * 0.62, t.haut + r * 0.1, r * 0.15),
			t.aile or t.couleur,
			"Carpet",
			opt
		)
		B.tuyau(
			(o * CFrame.new(x * r * 0.3, t.haut - r * 0.4, 0)).Position,
			(o * CFrame.new(x * r * 0.3, 0, 0)).Position,
			0.08 * r + 0.05,
			t.pattes,
			"SmoothPlastic",
			opt
		)
	end
	local base = (o * CFrame.new(0, t.haut + r * 0.3, -r * 1.1)).Position
	local tete = o * CFrame.new(0, t.haut + r * 0.5 + t.cou, -r * 1.3 - t.cou * 0.3)
	B.tuyau(base, tete.Position, r * 0.24, t.ventre or t.couleur, "Carpet", opt)
	B.boule(r * 0.42, tete, t.tete or t.couleur, "Carpet", opt)
	piece(
		{ r * 0.22, r * 0.24, t.longBec },
		tete * CFrame.new(0, -r * 0.05, -r * 0.3 - t.longBec / 2),
		t.bec,
		"SmoothPlastic",
		opt
	)
	for _, x in { -1, 1 } do
		B.boule(r * 0.08, tete * CFrame.new(x * r * 0.34, r * 0.1, -r * 0.2), { 18, 16, 16 }, "SmoothPlastic", opt)
	end
	m.PrimaryPart = dos
	local plan = table.clone(t)
	plan.g = "oiseau"
	B.chair(m, o, plan)
	m.Parent = parentModele or ancien
	parent = ancien
	return m
end

-- Cascade : rideaux d'eau le long de la pente entre les points { x, y, z }, écume en bas.
function B.cascade(points, large: number)
	return B.modele("Cascade", function()
		local socle = nil
		for k = 1, #points - 1 do
			local a, b = points[k], points[k + 1]
			local p, q = Vector3.new(a.x, a.y + 0.5, a.z), Vector3.new(b.x, b.y + 0.5, b.z)
			local raide = (a.y - b.y) / math.max(1, math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)) > 0.8
			local nappe = piece(
				{ large * hasard(0.85, 1.1), 1.4, (p - q).Magnitude + 2.5 },
				CFrame.lookAt((p + q) / 2, q),
				if raide then { 226, 240, 246 } else { 150, 196, 212 },
				if raide then "Carpet" else "Glass",
				{
					solide = false,
					transparence = if raide then 0.32 else 0.25,
					reflet = 0.08,
					ombre = false,
					nom = "Eau",
				}
			)
			socle = socle or nappe
			if raide then
				local suite = Details.suite(CFrame.new(p), k)
				for n = -1, 1 do -- filets plus épais, jamais alignés : la chute n'est plus une planche
					local c, r = n * large * 0.3 + suite(-0.8, 0.8), suite(0.5, 1.1)
					local o = CFrame.lookAt(p, q)
					B.tuyau(
						(o * CFrame.new(c, 0.5, suite(0, 1.5))).Position,
						(o * CFrame.new(c + suite(-0.7, 0.7), 0.5, -(p - q).Magnitude - suite(0.5, 2))).Position,
						r,
						{ 240, 247, 250 },
						"Carpet",
						{ solide = false, transparence = suite(0.25, 0.5), ombre = false, nom = "Eau" }
					)
				end
				B.particules(nappe, {
					couleur = { 240, 248, 252 },
					taille = { 2.4, 5 },
					vie = { 0.8, 1.6 },
					vitesse = { 1, 4 },
					debit = 9,
					transparence = 0.62,
					angle = 40,
					poussee = -26,
				})
			end
			for _, x in { -1, 1 } do -- rochers de rive
				if hasard() < 0.6 then
					B.rocher(
						CFrame.lookAt(q, q + Vector3.new(p.X - q.X, 0, p.Z - q.Z) + Vector3.new(0.01, 0, 0))
							* CFrame.new(x * (large / 2 + hasard(1, 2.5)), -1.4, 0),
						hasard(1.8, 3.6),
						{ 104, 106, 104 },
						"Slate"
					)
				end
			end
		end
		local fin = points[#points]
		for k = 0, 6 do -- vasque : pierres mouillées, plus sombres, autour du pied de la chute
			local a = k * math.pi * 2 / 7 + hasard(-0.3, 0.3)
			local r = hasard(1.6, 3.2)
			B.rocher(
				CFrame.new(fin.x + math.cos(a) * large * 0.95, fin.y - r * 0.45, fin.z + math.sin(a) * large * 0.95)
					* CFrame.Angles(0, a, 0),
				r,
				{ 74, 78, 78 },
				"Slate"
			)
		end
		local ecume = B.colonne(
			large * 0.9,
			0.5,
			CFrame.new(fin.x, fin.y, fin.z),
			{ 206, 230, 236 },
			"Glass",
			{ solide = false, transparence = 0.3, ombre = false, nom = "Eau" }
		)
		B.particules(ecume, {
			couleur = { 236, 244, 248 },
			taille = { 5, 14 },
			vie = { 2, 4 },
			vitesse = { 3, 8 },
			debit = 12,
			transparence = 0.78,
			angle = 70,
		})
		-- embruns : un voile qui monte et dérive au-dessus de la vasque
		local voile = piece(
			{ large * 1.6, 0.2, large * 1.6 },
			CFrame.new(fin.x, fin.y + 3, fin.z),
			{ 236, 244, 248 },
			"Glass",
			{ solide = false, transparence = 1, ombre = false }
		)
		B.particules(voile, {
			couleur = { 240, 246, 250 },
			taille = { 9, 24 },
			vie = { 5, 9 },
			vitesse = { 1, 3 },
			debit = 4,
			transparence = 0.9,
			angle = 50,
		})
		return socle
	end)
end

-- Arbre de rue. Le tronc et le feuillage forment un modèle : le serveur les remplace par un
-- arbre 3D (espèce « Espece ») quand Roblox permet d'en fabriquer.
function B.arbreVille(o, couleur, espece: string?)
	piece({ 6, 0.4, 6 }, o * CFrame.new(0, 0.2, 0), { 92, 72, 54 }, "Ground")
	local m = B.modele("ArbreVille", function()
		local tronc = B.colonne(0.7, 10, o, { 96, 76, 60 }, "Wood")
		for k = 0, 3 do
			local r = if k == 0 then 5.4 else 3.8
			B.boule(
				r,
				o
					* CFrame.new(0, 13 + (k % 2) * 1.5, 0)
					* CFrame.Angles(0, k * 2.1, 0)
					* CFrame.new(0, 0, if k == 0 then 0 else -3),
				B.nuance(couleur, hasard(0.88, 1.12)),
				"Grass",
				{ solide = false }
			)
		end
		return tronc
	end)
	m:SetAttribute("Espece", espece or if couleur[1] > 200 then "cerisier" else "tilleul")
	m:SetAttribute("Pied", o.Position)
end

--------------------------------------------------------------------------------
-- Belles versions : chaque objet garde ses pièces simples et gagne un plan (moteur/Objets)
--------------------------------------------------------------------------------

do
	local simple = table.clone(B)
	local function graine(n: number) -- peu de formes différentes : elles sont fabriquées une seule fois
		numero += 1
		return numero % n + 1
	end
	function B.banc(o, s)
		B.objet("Banc", o, { g = "banc", couleur = s.bois }, function()
			simple.banc(o, s)
		end)
	end
	function B.tonneau(o, s)
		B.objet("Tonneau", o, { g = "tonneau", couleur = s.bois }, function()
			simple.tonneau(o, s)
		end)
	end
	function B.caisse(o, s, t: number?)
		B.objet("Caisse", o, { g = "caisse", couleur = s.bois }, function()
			simple.caisse(o, s, t)
		end, t or 2.6)
	end
	function B.lampadaire(o, s)
		B.objet("Lampadaire", o, { g = "lampadaire" }, function()
			simple.lampadaire(o, s)
		end, nil, true)
	end
	function B.lanterne(o, s)
		B.objet("Lanterne", o, { g = "lanterne", couleur = s.pierre }, function()
			simple.lanterne(o, s)
		end, nil, true)
	end
	function B.feu(o, grand: number?)
		return B.objet("FeuDeCamp", o, { g = "feu" }, function()
			return simple.feu(o, grand)
		end, grand, true)
	end
	function B.rocher(o, r, couleur, materiau, herbe) -- herbe : teinte des brins qui poussent au pied
		local c = B.rvb(couleur)
		-- couleurs arrondies : les rochers voisins partagent la même forme fabriquée
		local function arrondi(v)
			return math.round(v * 255 / 12) * 12
		end
		B.objet("Rocher", o, {
			g = "rocher",
			couleur = { arrondi(c.R), arrondi(c.G), arrondi(c.B) },
			graine = graine(4),
			lichen = B.lichen,
			mousse = B.mousse,
			herbe = herbe,
		}, function()
			simple.rocher(o, r, couleur, materiau)
		end, r)
	end
	B.barqueSimple, B.rocherSimple = simple.barque, simple.rocher
	function B.barque(o, s)
		B.objet("Coque", o, { g = "barque", couleur = B.nuance(s.bois, 1.1) }, function()
			simple.barque(o, s)
		end)
	end
	function B.etal(o, s, couleur, contenu: string?) -- contenu : « taxi », « facteur », « jardinier », sinon des fruits
		B.objet("Etal", o, { g = "etal", bois = s.bois, couleur = couleur, contenu = contenu }, function()
			simple.etal(o, s, couleur)
		end)
	end
	function B.puits(o, s)
		B.objet("Puits", o, { g = "puits", pierre = s.pierre, bois = s.bois, toit = s.toit }, function()
			simple.puits(o, s)
		end)
	end
	function B.tente(o, couleur, s)
		B.objet("Tente", o, { g = "tente", couleur = couleur, bois = s.bois, accent = s.accent }, function()
			simple.tente(o, couleur, s)
		end)
	end
	function B.torii(o, s, t: number?)
		B.objet("Torii", o, { g = "torii", couleur = s.accent }, function()
			simple.torii(o, s, t)
		end, t)
	end
	function B.avion(o, s)
		B.objet(
			"Avion",
			o * CFrame.new(0, 4, 0) * CFrame.Angles(-0.05, 0, 0.16),
			{ g = "avion", accent = s.accent },
			function()
				simple.avion(o, s)
			end
		)
	end
	function B.cristaux(o, r, couleur, nb: number?)
		B.objet("Cristaux", o, { g = "cristaux", couleur = couleur, nb = nb or 5, graine = graine(3) }, function()
			simple.cristaux(o, r, couleur, nb)
		end, r)
	end
	function B.filon(o, couleur, roche)
		local m = simple.filon(o, couleur, roche)
		return B.habiller(m, o, { g = "filon", couleur = couleur, roche = roche, graine = graine(4) })
	end
	function B.oeuf(o, r, couleur, tache, motif: number?) -- motif : voir Bestiaire
		local m = simple.oeuf(o, r, couleur, tache)
		return B.habiller(m, o, { g = "oeuf", couleur = couleur, tache = tache, motif = motif }, r)
	end
	for nom, genre in { borneIncendie = "borne", poubelle = "corbeille", boiteLettres = "lettres", feu = "signal" } do
		local f = B.Rue[nom]
		B.Rue[nom] = function(o)
			B.objet("Mobilier", o, { g = genre }, function()
				f(o)
			end, nil, true)
		end
	end
	local voiture = B.voiture
	function B.voiture(o, couleur, toit: boolean?)
		local plan = { g = "voiture", couleur = couleur, toit = if toit then 1 else nil }
		return B.habiller(voiture(o, couleur), o, plan)
	end
	B.Rue.voiture = B.voiture
end

return B
