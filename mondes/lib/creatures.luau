--[[
	Créatures du mode « Vole un œuf » : gardiennes des nids, petits dans l'enclos, montures sellées.
	Toutes ont la taille du dinosaure de batir.luau (échelle 1 : dos à 7,75 studs, tête vers -Z) :
	le jeu les pose, les selle et les fait courir sans savoir laquelle c'est.
	Une définition choisit la sienne avec jeu.creature = "dragon" ; sans rien, c'est le dinosaure.
	Et les bêtes du mode « Nuits dans la forêt » (jeu.rodeur), à la fin du fichier.
]]

local roblox = require("@lune/roblox")

local B = require("./batir")

local CFrame, Instance = roblox.CFrame, roblox.Instance

local OPT = { solide = false }
local IVOIRE, OR, ORANGE = { 238, 228, 204 }, { 246, 196, 84 }, { 240, 150, 54 }

-- Outils à l'échelle `k` : positions comptées depuis les pieds, tailles en studs à l'échelle 1.
local function atelier(o, k, mat)
	local a = {}
	function a.q(x, y, z)
		return o * CFrame.new(x * k, y * k, z * k)
	end
	function a.bloc(t, cf, c, m)
		return B.piece({ t[1] * k, t[2] * k, t[3] * k }, cf, c, m or mat, OPT)
	end
	function a.boule(r, x, y, z, c, m)
		return B.boule(r * k, a.q(x, y, z), c, m or mat, OPT)
	end
	function a.tube(p, q, r, c, m)
		return B.tuyau(a.q(p[1], p[2], p[3]).Position, a.q(q[1], q[2], q[3]).Position, r * k, c, m or mat, OPT)
	end
	-- Grands yeux ronds : blanc, pupille, reflet.
	function a.yeux(x, y, z, r, iris)
		for _, s in { -1, 1 } do
			a.boule(r, s * x, y, z, { 250, 250, 246 }, "SmoothPlastic")
			a.boule(r * 0.66, s * (x + r * 0.28), y, z - r * 0.5, iris or { 24, 22, 28 }, "SmoothPlastic")
			a.boule(r * 0.22, s * (x + r * 0.3), y + r * 0.35, z - r * 1.05, { 255, 255, 255 }, "Neon")
		end
	end
	return a
end

-- Peau lisse (moteur/Bestiaire.luau) par-dessus les pièces déjà posées. `haut` : longueur des jambes,
-- pour des pas à la bonne vitesse.
local function vetir(m, o, plan)
	plan.haut = plan.haut or 5 * (plan.k or 1)
	return B.chair(m, o, plan, true)
end

-- Battement des ailes : grandes ailes levées, ou petites ailes qui s'agitent en courant.
local BATTEMENT = { dragon = 1, phenix = 1, griffon = 1, manchot = 1, autruche = 0.6, oie = 0.4 }

local function pattes(a, x, zs, r, c, bout)
	for _, s in { -1, 1 } do
		for _, z in zs do
			a.tube({ s * x, 5.4, z }, { s * (x + 0.12), 2.7, z + 0.35 }, r, c)
			a.tube({ s * (x + 0.12), 2.8, z + 0.35 }, { s * (x + 0.12), 0.4, z }, r * 0.64, B.nuance(c, 0.92))
			a.bloc({ r * 1.7, 0.6, r * 2.1 }, a.q(s * (x + 0.12), 0.3, z - 0.15), bout, "SmoothPlastic")
		end
	end
end

-- Deux ailes levées : un bras, puis trois rangées de plumes (ou de peau tendue) qui se chevauchent.
local function ailes(a, base, c, pointe, m)
	for _, s in { -1, 1 } do
		a.tube({ s * 1.2, base, -0.9 }, { s * 4.6, base + 3.6, -0.2 }, 0.34, c)
		a.tube({ s * 4.6, base + 3.6, -0.2 }, { s * 8.2, base + 3, 1.6 }, 0.24, c)
		for n, t in
			{
				{ 2.9, base + 1.6, 1.1, 4.4, 4, 0.8 },
				{ 5.2, base + 3, 1.9, 3.6, 3.8, 0.42 },
				{ 7.3, base + 2.7, 2.7, 3, 3, -0.2 },
			}
		do
			local q = a.q(s * t[1], t[2], t[3]) * CFrame.Angles(0.12, 0, s * t[6])
			a.bloc({ t[4], 0.2, t[5] }, q, B.nuance(c, 1.12 - n * 0.06), m)
			a.bloc({ t[4] * 0.94, 0.16, 1.1 }, q * CFrame.new(0, -0.02, (t[5] / 2 + 0.4) * a.k), pointe, m)
		end
	end
end

local K = {}

function K.dragon(a, c, raie)
	local v = B.nuance(c, 1.45)
	local corps = a.bloc({ 3, 3.1, 5.6 }, a.q(0, 6, 0), c)
	a.boule(1.7, 0, 6.2, -2.7, c)
	a.boule(1.65, 0, 6.1, 2.7, c)
	a.bloc({ 2.3, 0.8, 5.2 }, a.q(0, 4.5, 0), v)
	pattes(a, 1.25, { -2.5, 2.5 }, 0.78, c, IVOIRE)
	a.tube({ 0, 6.8, -3 }, { 0, 9.6, -4.9 }, 1.05, c)
	a.bloc({ 1.3, 3, 0.5 }, a.q(0, 8, -4.9) * CFrame.Angles(0.6, 0, 0), v)
	-- tête large, museau court, cornes en arrière
	a.boule(1.35, 0, 10.7, -5.7, c)
	a.bloc({ 1.8, 1.1, 1.9 }, a.q(0, 10.4, -7.1), c)
	a.bloc({ 1.6, 0.4, 1.7 }, a.q(0, 9.65, -6.9) * CFrame.Angles(-0.15, 0, 0), v)
	a.yeux(0.92, 11.25, -6.35, 0.5, { 40, 32, 20 })
	for _, s in { -1, 1 } do
		a.tube({ s * 0.75, 11.6, -5.4 }, { s * 1.25, 13.4, -4.1 }, 0.26, IVOIRE, "SmoothPlastic")
		a.boule(0.16, s * 0.45, 10.75, -8, B.nuance(c, 0.6), "SmoothPlastic")
		a.bloc({ 0.24, 0.9, 1.3 }, a.q(s * 1.35, 10.5, -5.2) * CFrame.Angles(0, s * 0.5, 0), raie)
	end
	local points = { { 6.1, 3 }, { 5.6, 5.4 }, { 5.6, 7.6 }, { 6.2, 9.8 } }
	for n = 1, 3 do
		a.tube({ 0, points[n][1], points[n][2] }, { 0, points[n + 1][1], points[n + 1][2] }, 1.25 - n * 0.32, c)
	end
	a.bloc({ 1.7, 0.4, 1.7 }, a.q(0, 6.5, 10.6) * CFrame.Angles(-0.3, math.pi / 4, 0), raie)
	for n, z in { -4.6, -3.4, 2.6, 4.2, 5.8, 7.2 } do -- crête, coupée par la selle
		local y = ({ 9.9, 8.7, 7.9, 7, 6.6, 6.3 })[n]
		a.bloc({ 0.35, 1.2 - n * 0.09, 1 }, a.q(0, y, z) * CFrame.Angles(0.6, 0, 0), raie)
	end
	ailes(a, 7.2, raie, B.nuance(raie, 0.72))
	return corps
end

function K.licorne(a, c, raie)
	local clair = B.nuance(c, 1.12)
	local corps = a.bloc({ 2.6, 2.8, 5.2 }, a.q(0, 6.2, 0), c, "Fabric")
	a.boule(1.55, 0, 6.35, -2.5, c, "Fabric")
	a.boule(1.55, 0, 6.3, 2.5, c, "Fabric")
	pattes(a, 0.98, { -2.3, 2.3 }, 0.62, c, OR)
	a.tube({ 0, 7, -2.8 }, { 0, 10.4, -4.5 }, 0.95, c, "Fabric")
	a.boule(1.15, 0, 10.9, -4.9, c, "Fabric")
	a.bloc({ 1.35, 1.25, 2.1 }, a.q(0, 10.4, -6.2) * CFrame.Angles(-0.35, 0, 0), c, "Fabric")
	a.bloc({ 1.25, 0.95, 0.9 }, a.q(0, 9.95, -7.3) * CFrame.Angles(-0.35, 0, 0), clair, "Fabric")
	a.yeux(0.78, 11.05, -5.75, 0.44, { 70, 44, 110 })
	a.tube({ 0, 11.7, -5.4 }, { 0, 14.6, -6.8 }, 0.26, OR, "Neon")
	a.tube({ 0, 11.6, -5.35 }, { 0, 12.6, -5.8 }, 0.36, OR, "SmoothPlastic")
	for _, s in { -1, 1 } do
		a.bloc({ 0.4, 0.95, 0.28 }, a.q(s * 0.62, 12.1, -4.6) * CFrame.Angles(0, 0, -s * 0.25), c, "Fabric")
	end
	-- crinière et queue en grosses mèches
	for n, m in { { 11.9, -4.4, 0.8 }, { 11.1, -3.6, 0.95 }, { 10, -3.1, 1 }, { 8.9, -2.5, 0.95 }, { 8, -1.9, 0.8 } } do
		a.boule(
			m[3],
			if n % 2 == 0 then 0.35 else -0.25,
			m[1],
			m[2],
			if n % 2 == 0 then raie else B.nuance(raie, 1.25),
			"Fabric"
		)
	end
	for n, x in { -0.4, 0.1, 0.5 } do
		local t = if n == 2 then B.nuance(raie, 1.25) else raie
		a.tube({ x * 0.4, 7.2, 3.6 }, { x, 6, 5.4 }, 0.5, t, "Fabric")
		a.tube({ x, 6.1, 5.3 }, { x * 1.4, 3, 5.9 }, 0.42, t, "Fabric")
	end
	return corps
end

function K.griffon(a, c, raie)
	local plume = B.nuance(raie, 1.1)
	local corps = a.bloc({ 2.8, 2.9, 5.2 }, a.q(0, 6.1, 0.2), c, "Fabric")
	a.boule(1.75, 0, 6.4, -2.4, plume, "Fabric")
	a.boule(1.6, 0, 6.1, 2.6, c, "Fabric")
	pattes(a, 1.2, { -2.4, 2.5 }, 0.76, c, { 90, 74, 58 })
	a.boule(1.5, 0, 7.8, -3.2, plume, "Fabric")
	a.boule(1.4, 0, 9.2, -3.9, plume, "Fabric")
	a.boule(1.42, 0, 10.6, -4.5, B.nuance(plume, 1.15), "Fabric")
	a.bloc({ 0.95, 0.9, 1.3 }, a.q(0, 10.4, -6.1), OR, "SmoothPlastic")
	a.bloc({ 0.6, 1, 0.6 }, a.q(0, 9.9, -6.8) * CFrame.Angles(0.3, 0, 0), B.nuance(OR, 0.85), "SmoothPlastic")
	a.yeux(0.85, 11, -5.35, 0.46, { 60, 40, 16 })
	for _, s in { -1, 1 } do
		a.bloc({ 0.45, 1.5, 0.4 }, a.q(s * 0.85, 12.1, -4.1) * CFrame.Angles(0.5, 0, -s * 0.4), raie, "Fabric")
		a.bloc({ 0.35, 0.3, 1 }, a.q(s * 0.75, 11.6, -5.4) * CFrame.Angles(0.15, s * 0.25, 0), raie, "Fabric")
	end
	a.tube({ 0, 6.4, 3.6 }, { 0, 7.2, 6.2 }, 0.32, c, "Fabric")
	a.tube({ 0, 7.2, 6.2 }, { 0, 9.2, 7.4 }, 0.28, c, "Fabric")
	a.boule(0.85, 0, 9.6, 7.5, raie, "Fabric")
	ailes(a, 7.2, plume, B.nuance(raie, 0.6), "Fabric")
	return corps
end

function K.phenix(a, c, raie)
	local feu, braise = B.nuance(c, 1.25), B.nuance(raie, 1.1)
	local corps = a.boule(2.05, 0, 5.8, 0.2, c, "Fabric")
	a.boule(1.85, 0, 5.9, -1.5, feu, "Fabric")
	a.boule(1.5, 0, 6, 1.9, c, "Fabric")
	a.tube({ 0, 6.8, -2.1 }, { 0, 9.6, -3.2 }, 0.85, feu, "Fabric")
	a.boule(1.2, 0, 10.2, -3.5, feu, "Fabric")
	a.bloc({ 0.7, 0.6, 1.2 }, a.q(0, 10, -4.9), OR, "SmoothPlastic")
	a.bloc({ 0.45, 0.7, 0.4 }, a.q(0, 9.7, -5.45) * CFrame.Angles(0.3, 0, 0), B.nuance(OR, 0.85), "SmoothPlastic")
	a.yeux(0.78, 10.55, -4.15, 0.42, { 70, 26, 10 })
	for n, x in { -0.45, 0, 0.45 } do -- huppe de flammes
		local grand = if n == 2 then 2.4 else 1.7
		a.tube({ x * 0.6, 11.1, -3.3 }, { x * 1.8, 11.1 + grand, -2.3 }, 0.24, braise, "Neon")
	end
	for n = -2, 2 do -- longue queue en éventail
		local x = n * 1.15
		a.tube(
			{ n * 0.25, 6, 2.8 },
			{ x, 6.6 - math.abs(n) * 0.3, 6.4 },
			0.46,
			if n % 2 == 0 then c else raie,
			"Fabric"
		)
		a.tube({ x, 6.6 - math.abs(n) * 0.3, 6.3 }, { x * 1.9, 5.4, 10.4 }, 0.34, raie, "Fabric")
		a.boule(0.62, x * 1.95, 5.3, 10.6, braise, "Neon")
	end
	for _, s in { -1, 1 } do
		a.tube({ s * 0.9, 4.4, 0.3 }, { s * 1, 2.2, 0.9 }, 0.5, c, "Fabric")
		a.tube({ s * 1, 2.3, 0.9 }, { s * 1, 0.3, 0.3 }, 0.22, OR, "SmoothPlastic")
		a.bloc({ 1, 0.3, 1.8 }, a.q(s * 1, 0.2, -0.2), OR, "SmoothPlastic")
	end
	ailes(a, 6.7, c, braise, "Fabric")
	return corps
end

function K.oie(a, c, raie)
	local corps = a.boule(2.45, 0, 5.2, 0.5, c, "Fabric")
	a.boule(2.1, 0, 5.3, -1.1, B.nuance(c, 1.06), "Fabric")
	a.boule(1.6, 0, 5.7, 2.5, c, "Fabric")
	a.bloc({ 1.8, 0.7, 2 }, a.q(0, 6.4, 4) * CFrame.Angles(0.5, 0, 0), raie, "Fabric")
	a.tube({ 0, 6, -2.2 }, { 0, 10.2, -3 }, 0.7, B.nuance(c, 1.06), "Fabric")
	a.boule(1.1, 0, 10.9, -3.2, B.nuance(c, 1.06), "Fabric")
	a.bloc({ 0.95, 0.55, 1.5 }, a.q(0, 10.6, -4.8), ORANGE, "SmoothPlastic")
	a.bloc({ 0.8, 0.3, 1.2 }, a.q(0, 10.25, -4.6), B.nuance(ORANGE, 0.85), "SmoothPlastic")
	a.yeux(0.72, 11.2, -3.85, 0.38)
	a.bloc({ 1.7, 0.5, 1.6 }, a.q(0, 7.6, -2.5) * CFrame.Angles(0.2, 0, 0), raie, "Fabric") -- foulard
	for _, s in { -1, 1 } do
		local q = a.q(s * 2.35, 5.7, 0.9) * CFrame.Angles(0.15, 0, s * 0.22)
		a.bloc({ 0.5, 2.3, 4 }, q, B.nuance(c, 0.94), "Fabric")
		a.bloc({ 0.46, 1.5, 1.8 }, a.q(s * 2.2, 6, 3.4) * CFrame.Angles(0.35, 0, s * 0.2), raie, "Fabric")
		a.tube({ s * 0.95, 3.2, 0.5 }, { s * 1, 0.4, 0.5 }, 0.3, ORANGE, "SmoothPlastic")
		a.bloc({ 1.5, 0.3, 2 }, a.q(s * 1, 0.2, -0.1), ORANGE, "SmoothPlastic")
	end
	return corps
end

function K.autruche(a, c, raie)
	local peau = { 226, 176, 156 }
	local corps = a.boule(2.1, 0, 5.7, 0.4, c, "Fabric")
	a.boule(1.8, 0, 5.8, -1.1, c, "Fabric")
	a.boule(1.6, 0, 6, 1.9, B.nuance(c, 1.15), "Fabric")
	for n = -2, 2 do -- panache
		a.tube({ n * 0.3, 6.2, 2.8 }, { n * 0.8, 7.6 - math.abs(n) * 0.35, 4.8 }, 0.5, raie, "Fabric")
	end
	a.tube({ 0, 6.6, -2 }, { 0, 9.4, -2.9 }, 0.46, peau, "Fabric")
	a.tube({ 0, 9.3, -2.9 }, { 0, 12, -3.1 }, 0.36, peau, "Fabric")
	a.boule(0.95, 0, 12.4, -3.3, peau, "Fabric")
	a.bloc({ 1.05, 0.4, 1.4 }, a.q(0, 12.1, -4.6), ORANGE, "SmoothPlastic")
	a.yeux(0.66, 12.75, -3.85, 0.44)
	for n = -1, 1 do
		a.tube({ n * 0.2, 13.2, -3.1 }, { n * 0.5, 14, -2.7 }, 0.09, raie, "Fabric")
	end
	for _, s in { -1, 1 } do
		a.bloc({ 0.5, 1.9, 3.4 }, a.q(s * 2.05, 6, 0.5) * CFrame.Angles(0.1, 0, s * 0.3), B.nuance(c, 1.1), "Fabric")
		a.bloc({ 0.46, 1.4, 1.5 }, a.q(s * 2.05, 5.8, 2.6) * CFrame.Angles(0.3, 0, s * 0.3), raie, "Fabric")
		a.tube({ s * 0.95, 4.4, 0.3 }, { s * 1.05, 2.7, -0.4 }, 0.62, peau, "Fabric")
		a.tube({ s * 1.05, 2.8, -0.4 }, { s * 1.05, 0.4, 0.5 }, 0.26, peau, "Fabric")
		a.bloc({ 0.8, 0.35, 1.9 }, a.q(s * 1.05, 0.2, -0.1), B.nuance(peau, 0.75), "SmoothPlastic")
	end
	return corps
end

-- Penché en avant, comme quand il court : la selle tient sur son dos.
function K.manchot(a, c, raie)
	local blanc = { 246, 246, 250 }
	local corps = a.boule(2.5, 0, 4.9, 0.3, c, "Fabric")
	a.boule(2.45, 0, 3.3, 1.2, c, "Fabric")
	a.boule(2, 0, 6.7, -1.2, c, "Fabric")
	a.boule(2.3, 0, 2.75, 0.55, blanc, "Fabric")
	a.boule(2.2, 0, 4.4, -0.45, blanc, "Fabric")
	a.boule(1.75, 0, 6.1, -1.85, blanc, "Fabric")
	a.boule(1.7, 0, 9, -2.5, c, "Fabric")
	for _, s in { -1, 1 } do
		a.boule(0.95, s * 0.62, 8.9, -3.3, blanc, "Fabric")
		a.boule(0.55, s * 1.35, 8.5, -2.7, raie, "Fabric") -- joues colorées
		a.bloc(
			{ 0.5, 1.5, 4 },
			a.q(s * 2.7, 5.5, 0.6) * CFrame.Angles(-0.45, s * 0.35, s * 0.3),
			B.nuance(c, 0.85),
			"Fabric"
		)
		a.tube({ s * 1.05, 1.6, 0.2 }, { s * 1.1, 0.3, 0.1 }, 0.55, ORANGE, "SmoothPlastic") -- chevilles
		a.bloc({ 1.6, 0.5, 2.6 }, a.q(s * 1.15, 0.25, -0.5) * CFrame.Angles(0, -s * 0.2, 0), ORANGE, "SmoothPlastic")
		a.tube({ s * 0.4, 10.4, -2.7 }, { s * 1.5, 11.2, -1.8 }, 0.16, raie, "Fabric")
	end
	a.bloc({ 0.8, 0.55, 1.5 }, a.q(0, 8.5, -4.6), ORANGE, "SmoothPlastic")
	a.yeux(0.68, 9.35, -4, 0.42)
	a.bloc({ 1.3, 0.5, 1.6 }, a.q(0, 1.7, 3.6) * CFrame.Angles(-0.4, 0, 0), B.nuance(c, 0.85), "Fabric")
	return corps
end

local C = { NOMS = { "dinosaure" } }
for nom in K do
	table.insert(C.NOMS, nom)
end
table.sort(C.NOMS)

-- Construit une créature aux pieds de `o`. Même signature que B.dinosaure, avec son nom devant.
-- `options` : { motif = 1 à 3, selle = 1, petit = 1 } pour la peau lisse.
function C.batir(nom: string?, o, k, couleur, raie, parentModele, options)
	if nom == nil or nom == "dinosaure" then
		return B.dinosaure(o, k, couleur, raie, parentModele, options)
	end
	local f = assert(K[nom], `créature inconnue : {nom}`)
	local ancien = B.courant()
	local m = Instance.new("Model")
	B.dans(m)
	local a = atelier(o, k, "Leather")
	a.k = k
	m.PrimaryPart = f(a, couleur, raie)
	vetir(m, o, {
		g = nom,
		k = k,
		couleur = couleur,
		raie = raie,
		battement = BATTEMENT[nom],
		petit = options and options.petit,
	})
	m.Parent = parentModele or ancien
	B.dans(ancien)
	return m
end

--------------------------------------------------------------------------------
-- Bêtes de la nuit : une silhouette sombre, des yeux et des détails qui brillent dans le noir
--------------------------------------------------------------------------------

local R = {}
local ROBES =
	{ loup = { 92, 112, 150 }, veilleur = { 124, 128, 130 }, renarde = { 226, 216, 230 }, lion = { 88, 62, 56 } }

-- Tête commune au loup, à la renarde et au lion : une boule de rayon `r` en (h, z), un museau
-- long de `long`, des crocs, et des yeux posés sur la boule, jamais dedans.
local function tete(a, r, h, z, c, oeil, long)
	local avant = z - r * 0.72
	a.boule(r, 0, h, z, c, "Fabric")
	a.bloc({ r * 0.86, r * 0.66, long }, a.q(0, h - r * 0.3, avant - long / 2), B.nuance(c, 1.12), "Fabric")
	a.bloc(
		{ r * 0.7, r * 0.24, long * 0.88 },
		a.q(0, h - r * 0.86, avant - long / 2) * CFrame.Angles(-0.2, 0, 0),
		B.nuance(c, 0.7),
		"Fabric"
	)
	a.boule(r * 0.19, 0, h - r * 0.04, avant - long, { 16, 14, 18 }, "SmoothPlastic")
	for _, s in { -1, 1 } do
		local x, y = s * r * 0.52, r * 0.3
		a.boule(r * 0.25, x, h + y, z - math.sqrt(r * r - x * x - y * y), oeil, "Neon")
		for n = 0, 1 do
			a.bloc(
				{ r * 0.13, r * (0.42 - n * 0.14), r * 0.13 },
				a.q(s * r * 0.33, h - r * 0.72, avant - long * (0.9 - n * 0.4)),
				IVOIRE,
				"SmoothPlastic"
			)
		end
	end
end

-- Loup de givre : pelage bleu nuit, échine de glace.
function R.loup(a)
	local c, glace = ROBES.loup, { 150, 222, 255 }
	local corps = a.bloc({ 2.7, 3, 5.4 }, a.q(0, 6.9, 0.2), c, "Fabric")
	a.boule(2, 0, 7.1, -2.5, c, "Fabric")
	a.boule(1.55, 0, 6.8, 2.8, c, "Fabric")
	a.bloc({ 2.1, 0.9, 4.8 }, a.q(0, 5.5, 0), B.nuance(c, 1.4), "Fabric")
	pattes(a, 1.15, { -2.4, 2.7 }, 0.84, c, B.nuance(c, 0.6))
	a.tube({ 0, 7.7, -2.6 }, { 0, 8.7, -5 }, 1.62, c, "Fabric")
	tete(a, 1.6, 9, -5.9, B.nuance(c, 1.1), { 150, 242, 255 }, 1.7)
	for _, s in { -1, 1 } do
		a.bloc({ 0.85, 1.7, 0.45 }, a.q(s * 1.02, 10.8, -5.6) * CFrame.Angles(0.1, 0, -s * 0.24), c, "Fabric")
		for n = 0, 2 do -- collerette de fourrure
			a.bloc(
				{ 0.9, 1.9, 0.9 },
				a.q(s * (1.5 - n * 0.42), 8.3 - n * 1.1, -4.2 + n * 0.1) * CFrame.Angles(0.5, 0, s * (0.5 - n * 0.3)),
				B.nuance(c, 1.4 - n * 0.1),
				"Fabric"
			)
		end
	end
	a.tube({ 0, 7.4, 3.9 }, { 0, 6.6, 6.2 }, 0.8, c, "Fabric")
	a.tube({ 0, 6.7, 6 }, { 0, 4.9, 7.9 }, 0.56, B.nuance(c, 1.5), "Fabric")
	for n = 0, 6 do
		local z, haut = -4 + n * 1.25, 3 - math.abs(n - 2) * 0.32
		local y = if n < 2 then 9.3 - n * 0.4 else 8.5
		for _, s in { -1, 1 } do
			a.bloc(
				{ 0.42, haut, 0.62 },
				a.q(s * 0.42, y + haut * 0.36, z) * CFrame.Angles(0.55, 0, -s * 0.32),
				glace,
				if n % 2 == 0 then "Neon" else "Ice"
			)
		end
	end
	return corps
end

-- Veilleur de pierre : des menhirs qui tiennent debout, des runes vertes, de la mousse.
function R.veilleur(a)
	local c, rune, mousse = ROBES.veilleur, { 120, 255, 170 }, { 96, 132, 66 }
	local corps = a.bloc({ 5.6, 5.4, 3.6 }, a.q(0, 8.2, 0), c, "Slate")
	a.bloc({ 6.8, 1.8, 3.9 }, a.q(0, 11, 0) * CFrame.Angles(0, 0, 0.05), B.nuance(c, 0.88), "Slate")
	for _, s in { -1, 1 } do
		a.bloc({ 2, 5.8, 2.3 }, a.q(s * 1.6, 2.9, 0) * CFrame.Angles(0, s * 0.12, 0), B.nuance(c, 0.92), "Slate")
		a.bloc({ 2.5, 0.9, 3.2 }, a.q(s * 1.6, 0.45, -0.3), B.nuance(c, 0.8), "Slate")
		a.bloc({ 1.8, 4.2, 1.9 }, a.q(s * 4.3, 9.2, -0.2) * CFrame.Angles(0.15, 0, s * 0.14), c, "Slate")
		a.bloc({ 2.2, 4.6, 2.2 }, a.q(s * 4.8, 5.4, -1) * CFrame.Angles(0.3, 0, s * 0.04), B.nuance(c, 1.1), "Slate")
		a.boule(1.5, s * 4.9, 2.9, -1.7, B.nuance(c, 0.85), "Slate")
		a.bloc({ 2.4, 0.5, 2.8 }, a.q(s * 2.9, 12, 0) * CFrame.Angles(0, s * 0.4, 0), mousse, "Grass")
		a.boule(0.36, s * 0.66, 13.4, -1.75, rune, "Neon")
		for n = 0, 2 do
			a.bloc(
				{ 0.24, 1.1, 0.2 },
				a.q(s * (0.7 + n * 0.6), 8.8 - n * 0.7, -1.86) * CFrame.Angles(0, 0, s * (0.7 - n * 0.5)),
				rune,
				"Neon"
			)
		end
	end
	a.bloc({ 0.26, 3.2, 0.2 }, a.q(0, 8.4, -1.86), rune, "Neon")
	a.bloc({ 2.8, 2.9, 2.8 }, a.q(0, 13.2, -0.3) * CFrame.Angles(0, 0.08, 0), B.nuance(c, 1.06), "Slate")
	a.bloc({ 2.9, 0.5, 2.9 }, a.q(0.1, 14.8, -0.2) * CFrame.Angles(0, 0.3, 0), mousse, "Grass")
	return corps
end

-- Renarde aux neuf queues : blanche, une flamme rose au bout de chaque queue.
function R.renarde(a)
	local c, flamme = ROBES.renarde, { 255, 122, 190 }
	local corps = a.bloc({ 2.2, 2.4, 5.2 }, a.q(0, 6.7, 0.2), c, "Fabric")
	a.boule(1.55, 0, 6.9, -2.4, c, "Fabric")
	a.boule(1.4, 0, 6.7, 2.7, c, "Fabric")
	pattes(a, 0.85, { -2.3, 2.6 }, 0.5, c, { 70, 54, 72 })
	a.tube({ 0, 7.3, -2.5 }, { 0, 8.7, -4.5 }, 1.15, c, "Fabric")
	tete(a, 1.45, 9.2, -5.2, c, { 255, 196, 70 }, 1.7)
	for _, s in { -1, 1 } do
		a.bloc({ 1, 2.4, 0.4 }, a.q(s * 0.95, 11.2, -4.9) * CFrame.Angles(0.1, 0, -s * 0.26), c, "Fabric")
		a.bloc({ 0.54, 1.6, 0.2 }, a.q(s * 0.95, 11.1, -5.16) * CFrame.Angles(0.1, 0, -s * 0.26), flamme, "Neon")
		a.bloc(
			{ 0.8, 1.7, 0.8 },
			a.q(s * 0.75, 7.4, -3.9) * CFrame.Angles(0.45, 0, s * 0.3),
			B.nuance(c, 1.08),
			"Fabric"
		)
	end
	for n = -4, 4 do
		local t = n * 0.3
		local x, y, z = math.sin(t) * 5.6, 8.6 + math.cos(t) * 3.4, 6.6 - math.abs(n) * 0.16
		a.tube({ n * 0.1, 7, 3.5 }, { x * 0.6, 7 + (y - 7) * 0.5, 6 }, 0.46, B.nuance(c, 0.94), "Fabric")
		a.tube({ x * 0.6, 7 + (y - 7) * 0.48, 5.95 }, { x, y, z }, 0.62, c, "Fabric")
		a.boule(0.78, x * 1.08, y + 0.7 * math.cos(t), z + 0.1, flamme, "Neon")
	end
	return corps
end

-- Lion d'ombre : noir, une crinière de braises.
function R.lion(a)
	local c, braise = ROBES.lion, { 255, 116, 40 }
	local corps = a.bloc({ 3, 3, 5.6 }, a.q(0, 6.8, 0.3), c, "Fabric")
	a.boule(2, 0, 7, -2.4, c, "Fabric")
	a.boule(1.7, 0, 6.8, 3, c, "Fabric")
	pattes(a, 1.25, { -2.4, 2.8 }, 0.96, c, B.nuance(c, 0.6))
	a.tube({ 0, 7.7, -2.6 }, { 0, 8.9, -4.4 }, 1.5, c, "Fabric")
	tete(a, 1.75, 9.1, -5.2, B.nuance(c, 1.15), { 255, 226, 90 }, 1.2)
	for rang, m in { { 2.35, -4.1, 15 }, { 2.75, -3.1, 17 }, { 2.4, -2.1, 14 } } do
		for n = 0, m[3] - 1 do
			local t = n / m[3] * math.pi * 2 + rang * 0.2
			local vif = (n + rang) % 3 == 0
			a.bloc(
				{ 0.8, 2.1, 0.7 },
				a.q(math.sin(t) * m[1], 8.8 + math.cos(t) * m[1], m[2])
					* CFrame.Angles(0, 0, -t)
					* CFrame.Angles(0.5, 0, 0),
				if vif then braise else B.nuance({ 120, 44, 30 }, 0.7 + (n % 4) * 0.16),
				if vif then "Neon" else "Fabric"
			)
		end
	end
	for _, s in { -1, 1 } do
		a.boule(0.55, s * 1.25, 10.5, -5.1, c, "Fabric")
	end
	a.tube({ 0, 7.4, 4.4 }, { 0, 6.2, 7.2 }, 0.3, c, "Fabric")
	a.tube({ 0, 6.2, 7.1 }, { 0, 7.4, 9 }, 0.26, c, "Fabric")
	a.boule(0.75, 0, 7.8, 9.5, braise, "Neon")
	return corps
end

-- Cheval sellé, tête vers -Z ; le dos est à la hauteur où le jeu assoit le joueur (5,8 studs).
function C.cheval(o, robe, accent, parentModele)
	local ancien = B.courant()
	local m = Instance.new("Model")
	B.dans(m)
	local a = atelier(o, 1, "Fabric")
	local clair = robe[1] * 0.3 + robe[2] * 0.59 + robe[3] * 0.11 > 120
	-- la crinière tranche toujours sur la robe : on reconnaît un cheval à sa silhouette
	local crin = if clair then B.nuance(robe, 0.42) else { 236, 214, 170 }
	local sabot, cuir, blanc = { 58, 48, 42 }, { 118, 74, 46 }, { 246, 242, 234 }
	m.PrimaryPart = a.tube({ 0, 4.55, 2.2 }, { 0, 4.6, -2.3 }, 1.22, robe)
	a.boule(1.32, 0, 4.7, -2.3, robe)
	a.boule(1.42, 0, 4.75, 2.2, robe)
	for _, s in { -1, 1 } do
		a.boule(0.78, s * 0.62, 4.1, 2.3, robe)
		a.tube({ s * 0.72, 4.2, 2.4 }, { s * 0.78, 2.5, 2.9 }, 0.5, robe)
		a.tube({ s * 0.78, 2.6, 2.95 }, { s * 0.78, 0.7, 2.45 }, 0.32, robe)
		a.tube({ s * 0.7, 4, -2.3 }, { s * 0.74, 2.4, -2.45 }, 0.46, robe)
		a.tube({ s * 0.74, 2.5, -2.45 }, { s * 0.74, 0.7, -2.4 }, 0.31, robe)
		for _, z in { 2.45, -2.4 } do -- balzanes et sabots
			a.tube({ s * 0.76, 1.3, z }, { s * 0.76, 0.6, z }, 0.35, blanc)
			a.tube({ s * 0.76, 0.6, z }, { s * 0.76, 0, z - 0.08 }, 0.44, sabot, "SmoothPlastic")
		end
		a.bloc({ 0.42, 0.95, 0.24 }, a.q(s * 0.42, 9.05, -4.05) * CFrame.Angles(0.15, 0, -s * 0.22), robe)
		a.boule(0.13, s * 0.27, 6.9, -6.42, sabot, "SmoothPlastic")
		a.tube({ s * 0.55, 7.05, -5.7 }, { s * 0.7, 7.3, -1.5 }, 0.09, cuir, "Leather") -- rênes
	end
	-- encolure : large au poitrail, penchée vers l'avant
	a.tube({ 0, 4.9, -2.3 }, { 0, 6.6, -3.35 }, 1.02, robe)
	a.tube({ 0, 6.2, -3.1 }, { 0, 8, -4.05 }, 0.8, robe)
	a.boule(0.98, 0, 8, -4.2, robe)
	local museau = a.q(0, 7.45, -5.25) * CFrame.Angles(-0.42, 0, 0)
	a.bloc({ 1.32, 1.36, 1.9 }, museau * CFrame.new(0, 0.12, 0.35), robe)
	a.bloc({ 1.08, 1.06, 1.5 }, museau * CFrame.new(0, -0.05, -0.85), robe)
	a.bloc({ 1.14, 1, 0.62 }, museau * CFrame.new(0, -0.1, -1.4), B.nuance(robe, if clair then 0.72 else 1.5))
	a.bloc({ 0.46, 0.1, 2.3 }, museau * CFrame.new(0, 0.66, -0.35) * CFrame.Angles(-0.07, 0, 0), blanc) -- liste
	a.yeux(0.62, 8.1, -5.05, 0.34)
	for k = 0, 5 do -- crinière, du toupet au garrot
		local t = k / 5
		local q = a.q(if k % 2 == 0 then 0.1 else -0.1, 9 - t * 2.9, -3.55 + t * 1.55) * CFrame.Angles(0.55, 0, 0)
		a.bloc({ 0.62, 1.25, 0.95 }, q, B.nuance(crin, if k % 2 == 0 then 1 else 0.9))
	end
	a.bloc({ 0.6, 0.9, 0.42 }, a.q(0, 8.85, -4.9) * CFrame.Angles(-0.5, 0, 0), crin)
	a.boule(0.55, 0, 5.4, 3.35, crin)
	a.tube({ 0, 5.4, 3.3 }, { 0, 4.3, 4.4 }, 0.46, crin)
	a.tube({ 0, 4.4, 4.35 }, { 0, 2, 4.6 }, 0.58, crin)
	a.boule(0.56, 0, 1.9, 4.6, crin)
	vetir(m, o, {
		g = "quadrupede",
		long = 5.6,
		haut = 4.6,
		large = 2.3,
		cou = 2.2, -- encolure courte et épaisse, tête longue : un cheval, pas un cerf
		epais = 1.22,
		tete = 2,
		queue = 3.4,
		couleur = robe,
		sabots = 1,
		fin = 0.2,
		museau = 0.5,
		face = 0.78,
		naseaux = 1.35,
		grosses = 1.15,
		criniere = crin,
		oreilles = 0.5,
	})
	-- tapis de selle, étriers, selle, pommeau : posés par-dessus la peau
	a.bloc({ 2.75, 0.3, 2.9 }, a.q(0, 5.72, 0), accent)
	for _, s in { -1, 1 } do
		a.bloc({ 0.22, 1.5, 2.6 }, a.q(s * 1.32, 5.05, 0), accent)
		a.bloc({ 0.14, 1.9, 0.34 }, a.q(s * 1.42, 4.9, -0.1), cuir, "Leather")
		a.bloc({ 0.5, 0.2, 0.9 }, a.q(s * 1.5, 3.9, -0.1), { 176, 178, 186 }, "Metal")
	end
	a.bloc({ 1.7, 0.42, 2 }, a.q(0, 6, 0.1), cuir, "Leather")
	a.bloc({ 1.5, 0.6, 0.35 }, a.q(0, 6.3, 1.05), cuir, "Leather")
	a.boule(0.28, 0, 6.5, -0.9, cuir, "Leather")
	m.Parent = parentModele or ancien
	B.dans(ancien)
	return m
end

C.atelier = atelier -- les monstres marins s'en servent aussi (lib/monstres.luau)
C.RODEURS = {}
for nom in R do
	table.insert(C.RODEURS, nom)
end
table.sort(C.RODEURS)

function C.rodeur(nom: string, o, parentModele)
	local f = assert(R[nom], `bête inconnue : {nom}`)
	local ancien = B.courant()
	local m = Instance.new("Model")
	B.dans(m)
	local a = atelier(o, 1.18, "Fabric")
	a.k = 1.18
	m.PrimaryPart = f(a)
	vetir(m, o, { g = nom, k = 1.18, couleur = ROBES[nom] })
	m.Parent = parentModele
	B.dans(ancien)
	return m
end

return C
