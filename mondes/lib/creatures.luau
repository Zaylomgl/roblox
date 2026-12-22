--[[
	Créatures du mode « Vole un œuf » : gardiennes des nids, petits dans l'enclos, montures sellées.
	Toutes ont la taille du dinosaure de batir.luau (échelle 1 : dos à 7,75 studs, tête vers -Z) :
	le jeu les pose, les selle et les fait courir sans savoir laquelle c'est.
	Une définition choisit la sienne avec jeu.creature = "dragon" ; sans rien, c'est le dinosaure.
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
	a.boule(2.25, 0, 3, 0.55, blanc, "Fabric")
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
		a.bloc({ 1.5, 0.45, 2.4 }, a.q(s * 1.15, 0.25, -0.2) * CFrame.Angles(0, -s * 0.2, 0), ORANGE, "SmoothPlastic")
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
function C.batir(nom: string?, o, k, couleur, raie, parentModele)
	if nom == nil or nom == "dinosaure" then
		return B.dinosaure(o, k, couleur, raie, parentModele)
	end
	local f = assert(K[nom], `créature inconnue : {nom}`)
	local ancien = B.courant()
	local m = Instance.new("Model")
	B.dans(m)
	local a = atelier(o, k, "Leather")
	a.k = k
	m.PrimaryPart = f(a, couleur, raie)
	m.Parent = parentModele or ancien
	B.dans(ancien)
	return m
end

return C
