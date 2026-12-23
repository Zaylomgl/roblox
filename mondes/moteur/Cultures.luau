--!native
--!optimize 2
--[[
	Plantes du mode Jardin en peau lisse : sept silhouettes, colorées par chaque culture. Suite de
	Places.luau, mêmes outils, mêmes règles (repère au sol). Module PUR : `require(Cultures)(Chair)`.

	Plan : { g = "culture", forme, couleur, feuille, seconde?, jeune? }. `jeune` : pas encore de fruit.
	`robe` : la mutation, qui change la couleur et la matière des fruits.
]]

return function(Chair)
	local U, A = Chair.outils, Chair.atelier
	local bruit, meler, nuance, boule = U.bruit, U.meler, U.nuance, U.boule
	local chose, ajouter, hasard, peau, tube = A.chose, A.ajouter, A.hasard, A.peau, A.tube
	local sin, cos, pi, abs, sqrt, floor = math.sin, math.cos, math.pi, math.abs, math.sqrt, math.floor

	-- { couleur, part de cette couleur, matière, transparence, lueur }
	local ROBES = {
		perlee = { { 150, 220, 255 }, 0.6, "Glass", 0.15 },
		lunaire = { { 190, 190, 255 }, 0.8, nil, 0, true },
		brumeuse = { { 214, 220, 226 }, 0.75, "Glass", 0.35 },
		givree = { { 206, 240, 255 }, 0.75, "Ice", 0.1 },
		doree = { { 255, 205, 70 }, 0.95, "Metal", 0 },
		foudre = { { 255, 240, 90 }, 0.9, nil, 0, true },
	}

	-- Feuille : une nervure pliée de (x, y, z) vers l'angle `a`, longue de `l`.
	local function feuille(m, x, y, z, a, l, large, c)
		local dx, dz = cos(a), sin(a)
		peau(m, {
			{ x, y, z, 0.03, 0.03 },
			{ x + dx * l * 0.4, y + l * 0.28, z + dz * l * 0.4, large, 0.05 },
			{ x + dx * l * 0.8, y + l * 0.2, z + dz * l * 0.8, large * 0.7, 0.04 },
			{ x + dx * l, y + l * 0.02, z + dz * l, 0.02, 0.02 },
		}, { couleur = c, cotes = 6, pas = 1, selonX = abs(dx) > abs(dz) })
	end

	-- Boule de feuillage : un cœur sombre couvert de feuilles qui se chevauchent, pointe vers le bas et le dehors.
	local function touffe(m, x, y, z, r, c, nombre, alea)
		local loin = U.loin()
		boule(m, x, y, z, r * 0.86, r * 0.74, r * 0.86, function(_, _, px, py, pz)
			return nuance(c, (if loin then 0.7 else 0.4) + 0.5 * bruit(px * 3.4, py * 3.4, pz * 3.4))
		end, 8)
		if loin then
			return
		end
		nombre = floor(nombre * (if U.finesse() >= 1 then 1 else 0.55))
		for k = 1, nombre do
			local h = 1 - 1.86 * (k - 0.5) / nombre -- réparties sur la boule, en spirale ; peu dessous
			local a, w = k * 2.4 + x, sqrt(1 - h * h)
			local nx, ny, nz = cos(a) * w, h, sin(a) * w
			-- le long de la boule : vers le bas, un peu de travers
			local q = alea(-0.9, 0.9)
			local bx, bz = -sin(a), cos(a)
			local tx, ty, tz = cos(a) * h * cos(q) + bx * sin(q), -w * cos(q), sin(a) * h * cos(q) + bz * sin(q)
			local l, large = r * alea(0.5, 0.72), r * alea(0.17, 0.24)
			local ux, uy, uz = ny * tz - nz * ty, nz * tx - nx * tz, nx * ty - ny * tx -- travers de la feuille
			local px, py, pz = x + nx * r * 0.86, y + ny * r * 0.76, z + nz * r * 0.86
			local teinte = nuance(c, (0.84 + 0.24 * h) * alea(0.8, 1.22))
			local function point(le, lar, haut, clair)
				return U.sommet(
					m,
					px + tx * le + ux * lar + nx * haut,
					py + ty * le + uy * lar + ny * haut,
					pz + tz * le + uz * lar + nz * haut,
					nuance(teinte, clair)
				)
			end
			for _, d in { -1, 1 } do -- deux moitiés pliées sur la nervure
				local i, j, bout =
					point(-l * 0.4, 0, r * 0.05, 0.75),
					point(0, large * d, r * 0.2, 1),
					point(l * 0.6, 0, r * 0.24, 1.15)
				if d < 0 then
					U.triangle(m, i, j, bout)
				else
					U.triangle(m, i, bout, j)
				end
			end
		end
	end

	-- Fruit côtelé posé au sol : courge, melon.
	local function cotele(m, x, y, z, r, haut, c, seconde)
		local pts = {}
		for i = 0, 8 do
			local a = i / 8 * pi
			local e = math.max(0.05, sin(a)) * r
			table.insert(pts, { x, y + haut * (1 - cos(a)), z, e, e })
		end
		peau(m, pts, {
			couleur = function(_, _, px, _, pz)
				return meler(seconde, c, abs(cos(math.atan2(px - x, pz - z) * 5)) * 1.3)
			end,
			cotes = 20,
			pas = 1,
			bout = 0,
		})
	end

	-- Chaque forme dessine tiges et feuilles dans `v`, bois dans `b`, fruits dans `f`.
	local FORMES = {}

	function FORMES.fleur(v, _, f, plan, c, alea)
		tube(v, { { 0, 0, 0 }, { 0.12, 2, 0.05 }, { 0, 4.1, 0 } }, 0.13, plan.feuille, 7, 2)
		for k = 0, 4 do
			local teinte = nuance(plan.feuille, alea(0.85, 1.15))
			feuille(v, 0.06, 0.5 + k * 0.62, 0, k * 2.4, 1.7 - k * 0.12, 0.42, teinte)
		end
		for k = 0, 15 do -- pétales pointus sur deux rangs, la fleur un peu penchée vers le visiteur
			local a, long = k * pi / 8 + 0.1, if k % 2 == 0 then 1.62 else 1.4
			local dx, dy = cos(a), sin(a)
			local couche = abs(dx) > abs(dy)
			local pts = {}
			for i, q in { { 0.5, 0.12 }, { 0.95, 0.31 }, { 1.25, 0.26 }, { long, 0.02 } } do
				local x, y = dx * q[1], dy * q[1]
				local large, mince = q[2], if k % 2 == 0 then 0.05 else 0.04
				pts[i] = {
					x,
					4.4 + y * 0.94,
					-0.3 + y * 0.3,
					if couche then mince else large,
					if couche then large else mince,
				}
			end
			peau(f, pts, {
				couleur = nuance(c, if k % 2 == 0 then 1.05 else 0.86),
				cotes = 6,
				pas = 1,
				bout = 0,
				selonX = couche,
			})
		end
		boule(f, 0, 4.4, -0.42, 0.72, 0.68, 0.22, plan.seconde or { 104, 66, 40 }, 12)
	end

	function FORMES.racine(v, _, f, plan, c, alea)
		for k = 0, 6 do
			local a = k * 0.9 + alea(-0.2, 0.2)
			local dx, dz, h = cos(a), sin(a), alea(1.9, 2.6)
			local teinte = nuance(plan.feuille, alea(0.85, 1.15))
			tube(v, { { 0, 0.7, 0 }, { dx * 0.35, h * 0.7, dz * 0.35 } }, 0.07, teinte, 5, 1)
			feuille(v, dx * 0.35, h * 0.7, dz * 0.35, a, 1.2, 0.32, teinte)
		end
		peau(f, {
			{ 0, 0, 0, 0.62, 0.62 },
			{ 0, 0.45, 0, 0.82, 0.82 },
			{ 0, 0.8, 0, 0.66, 0.66 },
			{ 0, 0.98, 0, 0.2, 0.2 },
		}, {
			couleur = function(_, _, _, y)
				return nuance(c, 0.86 + 0.2 * sin(y * 26))
			end,
			cotes = 16,
			pas = 2,
			bout = 0.1,
		})
	end

	function FORMES.buisson(v, _, f, plan, c, alea)
		for k = 0, 4 do
			local a = k * 1.257
			local teinte = nuance(plan.feuille, alea(0.86, 1.12))
			touffe(v, cos(a) * 0.8, 0.75 + (k % 2) * 0.35, sin(a) * 0.8, 0.8, teinte, 46, alea)
		end
		touffe(v, 0, 1.6, 0, 0.95, plan.feuille, 60, alea)
		for k = 0, 6 do
			local a, h = k * 2.4 + 0.7, 0.7 + (k % 3) * 0.6
			local r = 1.72 - h * 0.3
			boule(f, cos(a) * r, h, sin(a) * r, 0.3, 0.33, 0.3, nuance(c, alea(0.9, 1.1)), 7)
			boule(v, cos(a) * r, h + 0.3, sin(a) * r, 0.17, 0.07, 0.17, plan.feuille, 5)
		end
	end

	function FORMES.courge(v, _, f, plan, c, alea)
		for k = 0, 5 do
			local a = k * 1.05 + alea(-0.2, 0.2)
			local dx, dz = cos(a), sin(a)
			local teinte = nuance(plan.feuille, alea(0.82, 1.14))
			tube(
				v,
				{ { dx * 0.4, 0.2, dz * 0.4 }, { dx * 1.6, 0.35, dz * 1.6 }, { dx * 2.5, 0.12, dz * 2.5 } },
				0.09,
				teinte,
				5,
				2
			)
			boule(v, dx * 2.1, 0.7, dz * 2.1, 0.75, 0.12, 0.75, teinte, 8)
		end
		cotele(f, 0, 0, 0, 1.55, 1.15, c, plan.seconde or nuance(c, 0.7))
		tube(v, { { 0, 2.2, 0 }, { 0.06, 2.6, 0 }, { 0.4, 2.85, 0 } }, 0.16, nuance(plan.feuille, 0.8), 6, 2)
	end

	function FORMES.epi(v, _, f, plan, c, alea)
		for k = 0, 4 do
			local a = k * 1.26
			local x, z, h = cos(a) * 0.8, sin(a) * 0.8, alea(3.6, 4.6)
			local teinte = nuance(plan.feuille, alea(0.85, 1.12))
			tube(v, { { x, 0, z }, { x * 1.08, h * 0.6, z * 1.08 }, { x * 1.2, h, z * 1.2 } }, 0.1, teinte, 6, 2)
			feuille(v, x, h * 0.32, z, a + 0.6, 1.7, 0.24, teinte)
			feuille(v, x, h * 0.55, z, a - 1.4, 1.5, 0.22, teinte)
			peau(f, {
				{ x * 1.16, h * 0.72, z * 1.16, 0.12, 0.12 },
				{ x * 1.18, h * 0.82, z * 1.18, 0.3, 0.3 },
				{ x * 1.2, h * 0.98, z * 1.2, 0.27, 0.27 },
				{ x * 1.22, h * 1.12, z * 1.22, 0.05, 0.05 },
			}, {
				couleur = function(_, _, px, y, pz)
					return nuance(c, 0.82 + 0.3 * bruit(px * 9, y * 9, pz * 9))
				end,
				cotes = 9,
				pas = 2,
				bout = 0,
			})
		end
	end

	function FORMES.arbuste(v, b, f, plan, c, alea)
		local loin = U.loin()
		local ecorce = { 112, 82, 58 }
		tube(b, { { 0, 0, 0, 0.36 }, { 0.12, 1.2, 0, 0.24 }, { -0.05, 2.6, 0.05, 0.2 } }, 0.3, ecorce, 8, 2)
		for _, q in { { 0, 3.9, 0, 1.45 }, { 0.95, 3.2, 0.3, 1 }, { -0.9, 3.3, -0.3, 1.05 }, { 0.1, 3.1, -0.95, 0.9 } } do
			local x, y, z, r = q[1], q[2], q[3], q[4]
			local teinte = nuance(plan.feuille, alea(0.84, 1.14))
			if not loin then
				tube(
					b,
					{ { 0, 1.9, 0, 0.15 }, { x * 0.6, y - r * 0.8, z * 0.6, 0.11 }, { x, y, z, 0.05 } },
					0.1,
					ecorce,
					5,
					1
				)
			end
			touffe(v, x, y, z, r, teinte, floor(70 * r), alea)
		end
		for k = 0, 9 do
			local a, h = k * 2.4, 2.7 + (k % 5) * 0.45
			local r = 1.85 - abs(h - 3.3) * 0.6
			local x, z = cos(a) * r, sin(a) * r
			boule(f, x, h, z, 0.31, 0.34, 0.31, nuance(c, alea(0.9, 1.1)), 9)
			if not loin then
				tube(b, { { x * 0.9, h + 0.55, z * 0.9 }, { x, h + 0.3, z } }, 0.03, ecorce, 4, 1)
			end
		end
	end

	function FORMES.cristal(v, _, f, plan, c, alea)
		for k = 0, 5 do
			local a = k * 1.05
			local x, z = cos(a) * 0.9, sin(a) * 0.9
			local h = alea(1.4, 2.4)
			tube(v, { { x * 0.3, 0, z * 0.3 }, { x, h * 0.55, z }, { x * 1.25, h, z * 1.25 } }, 0.1, plan.feuille, 6, 2)
			feuille(v, x * 0.4, 0.2, z * 0.4, a + 0.5, 1.5, 0.36, nuance(plan.feuille, alea(0.8, 1.2)))
			peau(f, {
				{ x * 1.25, h * 0.92, z * 1.25, 0.08, 0.08 },
				{ x * 1.3, h + 0.35, z * 1.3, 0.36, 0.36 },
				{ x * 1.36, h + 1.25, z * 1.36, 0.02, 0.02 },
			}, { couleur = nuance(c, alea(0.85, 1.15)), cotes = 5, pas = 1, bout = 0 })
		end
		peau(f, { { 0, 0.3, 0, 0.3, 0.3 }, { 0, 1.8, 0, 0.6, 0.6 }, { 0, 4, 0, 0.02, 0.02 } }, {
			couleur = c,
			cotes = 6,
			pas = 1,
			bout = 0,
		})
	end

	Chair.CULTURES = {} -- noms des formes, pour les tests
	for nom in FORMES do
		table.insert(Chair.CULTURES, nom)
	end
	table.sort(Chair.CULTURES)

	ajouter("culture", function(plan)
		local r = ROBES[plan.robe]
		local v, b = chose(nil, 0.02), chose("Wood") -- en « Grass », Roblox tachette les feuilles de noir
		local f = chose(r and r[3] or nil, 0.04, r and r[4], "fruit")
		local c = if r then meler(plan.couleur, r[1], r[2]) else plan.couleur
		f.lueur = r and r[5] and c or nil
		FORMES[plan.forme](v, b, f, plan, c, hasard(#plan.forme + plan.couleur[1]))
		return if plan.jeune then { v, b } else { v, b, f }
	end)
end
