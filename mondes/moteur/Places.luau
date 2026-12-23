--!native
--!optimize 2
--[[
	Ce qui remplit les places : bois coupé, foin, potager, filets, totem… Suite d'Objets.luau, mêmes
	outils, mêmes règles (repère au sol, devant vers -Z). Module PUR : `require(Places)(Chair)`,
	après Objets.
]]

return function(Chair)
	local U, A = Chair.outils, Chair.atelier
	local bruit, meler, nuance, boule = U.bruit, U.meler, U.nuance, U.boule
	local chose, ajouter, hasard, peau, poutre, boite = A.chose, A.ajouter, A.hasard, A.peau, A.poutre, A.boite
	local tourner, tube, anneau, nappe, deplacer, bloc, veine =
		A.tourner, A.tube, A.anneau, A.nappe, A.deplacer, A.bloc, A.veine
	local FER, chaine, facette = A.FER, A.chaine, A.facette
	local sin, cos, pi, abs, sqrt, floor, max = math.sin, math.cos, math.pi, math.abs, math.sqrt, math.floor, math.max

	-- Rondin de a à b : écorce fendue, tranches claires à cernes. fin : autour de 10 côtés pour un tas, 18 pour
	-- un siège ; mousse : 0 à 1, sur le dessus.
	local function rondin(m, a, b, r, graine, fin: number?, mousse: number?)
		local loin = U.loin()
		local n = if loin then 6 else fin or 10
		local tx, ty, tz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
		local long = sqrt(tx * tx + ty * ty + tz * tz)
		tx, ty, tz = tx / long, ty / long, tz / long
		local sx, sy, sz = 0, tz, -ty -- s ⟂ t, puis w = t × s
		if abs(tx) > 0.9 then
			sx, sy, sz = -tz, 0, tx
		end
		local l = sqrt(sx * sx + sy * sy + sz * sz)
		sx, sy, sz = sx / l, sy / l, sz / l
		local wx, wy, wz = ty * sz - tz * sy, tz * sx - tx * sz, tx * sy - ty * sx
		local function rang(t, k, teinte) -- un anneau de n points à la distance t, au rayon k(angle)
			local premier = m.nb
			for q = 0, n - 1 do
				local q2 = q / n * 2 * pi
				local ca, sa = cos(q2), sin(q2)
				local d = k(ca, sa)
				local nx, ny, nz = sx * ca + wx * sa, sy * ca + wy * sa, sz * ca + wz * sa
				local x, y, z = a[1] + tx * t + nx * d, a[2] + ty * t + ny * d, a[3] + tz * t + nz * d
				U.sommet(m, x, y, z, teinte(ca, sa, ny, x, y, z))
			end
			return premier
		end
		local function coudre(p, q)
			for k = 0, n - 1 do
				local k2 = (k + 1) % n
				U.triangle(m, p + k + 1, p + k2 + 1, q + k2 + 1)
				U.triangle(m, p + k + 1, q + k2 + 1, q + k + 1)
			end
		end
		-- écorce : crêtes et fentes dans le sens du bois
		local function relief(ca, sa, t)
			return bruit(ca * 3.1 + graine, sa * 3.1, t * 0.7 + graine)
		end
		local rangs = if loin then 1 else max(2, floor(long / 0.9))
		local avant
		for k = 0, rangs do
			local t = long * k / rangs
			local ici = rang(t, function(ca, sa)
				return r * (if loin then 1 else 0.93 + 0.14 * relief(ca, sa, t))
			end, function(ca, sa, ny, x, y, z)
				local c = nuance({ 112, 82, 58 }, 0.62 + 0.72 * relief(ca, sa, t))
				local vert = (mousse or 0)
					* U.lisse(0.1, 0.8, ny)
					* U.lisse(0.35, 0.6, bruit(x * 1.3, y, z * 1.3 + graine))
				return meler(c, { 98, 124, 58 }, vert)
			end)
			if avant then
				coudre(avant, ici)
			end
			avant = ici
		end
		-- tranches : un liseré d'écorce, puis les cernes de croissance
		local clair, cerne = { 214, 176, 122 }, { 176, 132, 82 }
		local cercles = if loin
			then { 0.96 }
			elseif n > 12 then { 0.98, 0.88, 0.86, 0.68, 0.64, 0.46, 0.42, 0.2 }
			else { 0.98, 0.84, 0.5 }
		for _, cote in { -1, 1 } do
			local bord = if cote < 0 then 0 else long
			local dernier
			for k, f in cercles do
				local ici = rang(bord + cote * (if k == 1 then 0 else 0.03 * r), function(ca, sa)
					return r * f * (if loin then 1 else 0.96 + 0.07 * relief(ca, sa, bord))
				end, function(ca, sa)
					local c = if k == 1 and not loin then { 84, 60, 42 } elseif k % 2 == 0 then clair else cerne
					return nuance(c, 0.94 + 0.12 * bruit(ca * 2 + graine, sa * 2, k))
				end)
				if dernier then
					if cote > 0 then
						coudre(dernier, ici)
					else
						coudre(ici, dernier)
					end
				end
				dernier = ici
			end
			local x, y, z = a[1] + tx * bord, a[2] + ty * bord, a[3] + tz * bord
			local e = cote * 0.03 * r
			local coeur = U.sommet(m, x + tx * e, y + ty * e, z + tz * e, nuance(cerne, 0.8))
			for k = 0, n - 1 do
				local p, q = dernier + k + 1, dernier + (k + 1) % n + 1
				if cote > 0 then
					U.triangle(m, coeur, p, q)
				else
					U.triangle(m, coeur, q, p)
				end
			end
		end
	end

	-- Roue à rayons, axe X.
	local function roue(bois, fer, x, y, z, r, c)
		anneau(bois, x, y, z, r * 0.9, r * 0.09, c, "x", 24, 1.3)
		anneau(fer, x, y, z, r * 0.99, r * 0.035, { 74, 70, 68 }, "x", 24, 3)
		tube(bois, { { x - r * 0.2, y, z }, { x + r * 0.2, y, z } }, r * 0.17, nuance(c, 0.8), 12, 1)
		for k = 0, 9 do
			local q = k * pi / 5
			tube(bois, {
				{ x, y + cos(q) * r * 0.12, z + sin(q) * r * 0.12 },
				{ x, y + cos(q) * r * 0.88, z + sin(q) * r * 0.88 },
			}, r * 0.05, nuance(c, 1.08), 6, 1)
		end
	end

	local function osier(m, x, z, y, r, h, c) -- panier tressé
		tourner(m, x, z, {
			{ y, r * 0.78 },
			{ y + h * 0.5, r * 0.96 },
			{ y + h, r },
			{ y + h, r * 0.88 },
			{ y + h * 0.72, r * 0.84 },
			{ y + h * 0.7, 0.05 },
		}, function(_, _, px, py, pz)
			local t = sin(math.atan2(px - x, pz - z) * 12 + floor(py * 7) * pi)
			return nuance(c, 0.9 + 0.2 * t)
		end, 18, 2)
		anneau(m, x, y + h, z, r * 0.96, r * 0.08, nuance(c, 0.82), "y", 18)
	end

	ajouter("tasbois", function(plan)
		local m = chose("Wood")
		local alea = hasard(plan.graine or 2)
		for rang = 0, 4 do
			for k = 0, 6 - rang do
				local x, y = (k - (6 - rang) / 2) * 0.86, 0.42 + rang * 0.74
				local r = alea(0.36, 0.44)
				rondin(m, { x, y, -1.7 + alea(-0.15, 0.15) }, { x, y, 1.7 + alea(-0.15, 0.15) }, r, k + rang * 7)
			end
		end
		for _, d in { -1, 1 } do
			for _, z in { -1.2, 1.2 } do
				tube(m, { { d * 3.15, 0, z }, { d * 3.3, 3.6, z } }, 0.16, { 122, 90, 62 }, 7, 1)
			end
		end
		return { m }
	end)

	ajouter("foin", function() -- deux bottes rondes et une fourche
		local m, bois = chose("Carpet"), chose("Wood")
		for k, q in { { -1.7, 0, 0.25 }, { 1.9, 0.6, -0.5 } } do
			local debut = m.nb
			local spire = function(_, _, x, y, z)
				local a = math.atan2(y - 1.55, z)
				return nuance(
					{ 214, 182, 104 },
					0.78 + 0.16 * abs(sin(a * 16 + x * 2)) + 0.18 * bruit(x * 4, y * 5, z * 5)
				)
			end
			peau(m, {
				{ -1.35, 1.55, 0, 1.4, 1.4 },
				{ -1.2, 1.55, 0, 1.55, 1.55 },
				{ 1.2, 1.55, 0, 1.55, 1.55 },
				{ 1.35, 1.55, 0, 1.4, 1.4 },
			}, { couleur = spire, cotes = 26, pas = 2, bout = 0.02, selonX = true })
			for r = 1, 4 do -- enroulement visible sur la tranche
				anneau(m, 1.37, 1.55, 0, r * 0.32, 0.045, { 176, 142, 76 }, "x", 6 + r * 2)
				anneau(m, -1.37, 1.55, 0, r * 0.32, 0.045, { 176, 142, 76 }, "x", 6 + r * 2)
			end
			if not U.loin() then -- brins qui dépassent
				local alea = hasard(k + 3)
				for _ = 1, 64 do
					local a, x = alea(0, 2 * pi), alea(-1.3, 1.3)
					local e, d = alea(0.02, 0.12), alea(-1.6, 1.6)
					local y, z = 1.55 + sin(a) * 1.52, cos(a) * 1.52
					local y2, z2 = 1.55 + sin(a + d * 0.3) * (1.55 + e), cos(a + d * 0.3) * (1.55 + e)
					tube(
						m,
						{ { x, y, z, 0.03 }, { x + d * 0.4, y2, z2, 0.008 } },
						0.03,
						nuance({ 226, 196, 116 }, alea(0.8, 1.15)),
						3,
						1
					)
				end
			end
			for _, x in { -0.6, 0.6 } do
				anneau(m, x, 1.55, 0, 1.57, 0.04, { 150, 60, 48 }, "x", 20)
			end
			deplacer(m, debut, q[1], 0, q[2], q[3] + k)
		end
		tube(bois, { { 0.2, 0, -1.9 }, { 0.1, 5, -1 } }, 0.09, { 160, 120, 78 }, 7, 1)
		for _, x in { -0.35, 0, 0.35 } do
			tube(
				bois,
				{ { 0.1 + x * 0.3, 4.9, -1 }, { 0.1 + x, 5.4, -0.9 }, { 0.1 + x, 6.4, -0.75 } },
				0.05,
				{ 92, 92, 98 },
				5,
				2
			)
		end
		return { m, bois }
	end)

	ajouter("brouette", function(plan)
		local bois, fer, terre = chose("Wood"), chose("Metal", 0.05), chose("Sand")
		local b = plan.bois
		for _, d in { -1, 1 } do
			poutre(bois, { d * 0.55, 1, -2.4 }, { d * 1.1, 1.9, 3.2 }, 0.2, 0.26, veine(b, d))
			nappe(bois, 4, 3, 0.12, veine(nuance(b, 1.1), d + 3), function(u, v)
				local t = if d > 0 then u else 1 - u
				return d * (0.75 + v * 0.5), 1.35 + v * 1.25, -1.5 + t * 2.9
			end)
			tube(bois, { { d * 0.9, 1.5, 1.4 }, { d * 0.95, 0, 1.7 } }, 0.13, nuance(b, 0.8), 7, 1)
		end
		nappe(bois, 4, 3, 0.12, veine(nuance(b, 1.05), 8), function(u, v)
			return (0.5 - u) * 2 * (0.75 + v * 0.5), 1.35 + v * 1.25, -1.5 - v * 0.7
		end)
		boite(bois, 0, 1.36, 0, 1.6, 0.14, 3, nuance(b, 0.85))
		roue(bois, fer, 0, 0.85, -2.5, 0.85, nuance(b, 0.75))
		peau(terre, {
			{ 0, 1.7, -1.7, 0.5, 0.3 },
			{ 0, 2.3, -0.8, 1.05, 0.5 },
			{ 0, 2.35, 0.5, 1.05, 0.5 },
			{ 0, 1.8, 1.3, 0.5, 0.3 },
		}, {
			couleur = function(_, _, x, y, z)
				return nuance(plan.couleur, 0.75 + 0.5 * bruit(x * 4, y * 4, z * 4))
			end,
			cotes = 14,
			pas = 4,
		})
		return { bois, fer, terre }
	end)

	ajouter("epouvantail", function(plan)
		local bois, toile = chose("Wood"), chose("Carpet")
		tube(bois, { { 0, 0, 0.2 }, { 0.06, 6.6, 0.2 } }, 0.16, { 130, 96, 64 }, 8, 2)
		tube(bois, { { -2.6, 5, 0.2 }, { 2.6, 5.1, 0.2 } }, 0.13, { 130, 96, 64 }, 8, 1)
		local c = plan.couleur
		peau(
			toile,
			{ { 0, 2.3, 0, 1.15, 0.6 }, { 0, 3.4, 0, 0.95, 0.6 }, { 0, 4.6, 0, 0.95, 0.55 }, { 0, 5.3, 0, 0.5, 0.35 } },
			{
				couleur = function(_, _, x, y, z) -- chemise à carreaux
					local a = floor((math.atan2(x, z * 1.7) / (2 * pi) + 1) * 20) % 2
					local b = floor(y * 4) % 2
					return if a + b == 2
						then nuance(c, 0.5)
						elseif a + b == 1 then nuance(c, 0.78)
						else meler(c, { 255, 236, 214 }, 0.3)
				end,
				cotes = 20,
				pas = 4,
				net = 20,
			}
		)
		for _, d in { -1, 1 } do
			peau(toile, {
				{ d * 0.7, 5, 0.1, 0.45, 0.45 },
				{ d * 1.6, 4.95, 0.15, 0.42, 0.42 },
				{ d * 2.3, 4.9, 0.2, 0.5, 0.5 },
			}, {
				couleur = function(_, _, x, y, z)
					local a = floor((math.atan2(y - 4.94, z - 0.15) / (2 * pi) + 1) * 12) % 2 + floor(abs(x) * 4) % 2
					return if a == 2
						then nuance(c, 0.5)
						elseif a == 1 then nuance(c, 0.78)
						else meler(c, { 255, 236, 214 }, 0.3)
				end,
				cotes = 12,
				pas = 3,
				bout = 0,
				selonX = true,
				net = 12,
			})
			for k = 0, 6 do -- paille aux manches
				local a = k * 0.9
				tube(
					bois,
					{ { d * 2.2, 4.9, 0.2 }, { d * (2.75 + 0.1 * (k % 3)), 4.85 + cos(a) * 0.35, 0.2 + sin(a) * 0.35 } },
					0.04,
					{ 226, 194, 112 },
					5,
					1
				)
			end
		end
		peau(
			toile,
			{ { 0, 5.35, 0, 0.3, 0.3 }, { 0, 5.6, 0, 0.62, 0.6 }, { 0, 6.1, 0, 0.72, 0.68 }, { 0, 6.6, 0, 0.5, 0.48 } },
			{
				couleur = function(_, _, x, y, z)
					return nuance({ 214, 178, 120 }, 0.86 + 0.2 * bruit(x * 5, y * 5, z * 5))
				end,
				cotes = 16,
				pas = 3,
			}
		)
		for _, d in { -1, 1 } do
			boule(toile, d * 0.27, 6.2, -0.62, 0.11, 0.13, 0.07, { 36, 30, 28 }, 8)
		end
		tube(toile, { { -0.34, 5.86, -0.58 }, { 0, 5.72, -0.68 }, { 0.34, 5.86, -0.58 } }, 0.05, { 92, 48, 40 }, 5, 3)
		tourner(
			toile,
			0,
			0,
			{ { 6.45, 1.35 }, { 6.5, 1.35 }, { 6.6, 0.75 }, { 7.3, 0.4 }, { 7.9, 0.08 } },
			{ 108, 78, 54 },
			20,
			2
		)
		return { bois, toile }
	end)

	ajouter("ruche", function() -- deux ruches de paille sur leur banc
		local paille, bois = chose("Carpet"), chose("Wood")
		poutre(bois, { -2.1, 1.1, 0 }, { 2.1, 1.1, 0 }, 1.7, 0.22, veine({ 140, 104, 70 }, 1))
		for _, x in { -1.6, 1.6 } do
			for _, z in { -0.6, 0.6 } do
				tube(bois, { { x, 1, z }, { x * 1.08, 0, z * 1.1 } }, 0.14, { 120, 88, 58 }, 7, 1)
			end
			local cx = x * 0.62
			for k = 0, 8 do -- boudins de paille empilés
				local r = 0.92 * sqrt(max(0.04, 1 - (k / 9) ^ 2.6))
				anneau(
					paille,
					cx,
					1.35 + k * 0.24,
					0,
					r * 0.86,
					0.17,
					nuance({ 220, 180, 100 }, 0.86 + 0.16 * (k % 2)),
					"y",
					15
				)
			end
			tourner(
				paille,
				cx,
				0,
				{ { 1.25, 0.8 }, { 2.6, 0.7 }, { 3.35, 0.32 }, { 3.5, 0.05 } },
				{ 190, 150, 78 },
				16,
				1
			)
			boule(bois, cx, 1.5, -0.92, 0.2, 0.15, 0.1, { 40, 30, 24 }, 10)
		end
		return { paille, bois }
	end)

	ajouter("potager", function(plan) -- carré de légumes, 8 × 6
		local bois, terre, feuilles = chose("Wood"), chose("Sand"), chose()
		for _, d in { -1, 1 } do
			poutre(bois, { -4, 0.35, d * 3 }, { 4, 0.35, d * 3 }, 0.24, 0.8, veine(plan.bois, d))
			poutre(bois, { d * 4, 0.35, -3 }, { d * 4, 0.35, 3 }, 0.24, 0.8, veine(plan.bois, d + 4))
		end
		local alea = hasard(plan.graine or 1)
		for k = -1, 1 do -- trois billons
			peau(terre, {
				{ -3.8, 0.3, k * 1.85, 0.7, 0.2 },
				{ -3, 0.42, k * 1.85, 0.85, 0.34 },
				{ 3, 0.42, k * 1.85, 0.85, 0.34 },
				{ 3.8, 0.3, k * 1.85, 0.7, 0.2 },
			}, {
				couleur = function(_, _, x, y, z)
					return nuance({ 92, 66, 48 }, 0.75 + 0.5 * bruit(x * 4, y * 4, z * 4))
				end,
				cotes = 10,
				pas = 3,
				selonX = true,
			})
			for i = 0, 5 do
				local x, z = -3 + i * 1.2, k * 1.85
				if k == -1 then -- choux
					for f = 0, 5 do
						local a = f * 2.4
						local r = 0.52 - f * 0.05
						boule(
							feuilles,
							x + cos(a) * r * 0.7,
							0.82 + f * 0.05,
							z + sin(a) * r * 0.7,
							0.32,
							0.2,
							0.32,
							nuance({ 122, 176, 98 }, 0.8 + f * 0.06),
							7
						)
					end
					boule(feuilles, x, 1.05, z, 0.32, 0.3, 0.32, { 176, 212, 138 }, 7)
				elseif k == 0 then -- carottes : la racine dépasse
					boule(feuilles, x, 0.76, z, 0.17, 0.13, 0.17, { 238, 128, 48 }, 8)
					for f = 0, 5 do
						local a = f * 1.05 + i
						tube(feuilles, {
							{ x, 0.8, z },
							{ x + cos(a) * 0.2, 1.4, z + sin(a) * 0.2 },
							{ x + cos(a) * 0.5, 1.6 + alea(0, 0.2), z + sin(a) * 0.5, 0.02 },
						}, 0.05, { 92, 158, 72 }, 4, 1)
					end
				else -- tomates sur tuteur
					tube(bois, { { x, 0.4, z }, { x, 3.1, z } }, 0.05, { 176, 142, 92 }, 5, 1)
					for f = 0, 6 do
						local a, y = f * 2.4, 0.9 + f * 0.3
						boule(
							feuilles,
							x + cos(a) * 0.3,
							y,
							z + sin(a) * 0.3,
							0.3,
							0.13,
							0.22,
							nuance({ 78, 132, 62 }, alea(0.85, 1.15)),
							6
						)
						if f % 2 == 0 then
							boule(
								feuilles,
								x + cos(a + 1) * 0.3,
								y - 0.1,
								z + sin(a + 1) * 0.3,
								0.17,
								0.16,
								0.17,
								{ 222, 58, 44 },
								6
							)
						end
					end
				end
			end
		end
		return { bois, terre, feuilles }
	end)

	ajouter("linge", function(plan) -- corde à linge, 9 de long
		local bois, toile = chose("Wood"), chose("Carpet")
		for _, d in { -1, 1 } do
			tube(bois, { { d * 4.5, 0, 0 }, { d * 4.4, 6.4, 0 } }, 0.17, { 136, 100, 68 }, 8, 1)
			tube(bois, { { d * 4.4, 6, -0.9 }, { d * 4.4, 6, 0.9 } }, 0.12, { 136, 100, 68 }, 7, 1)
		end
		local corde = {}
		for k = 0, 8 do
			local x = -4.4 + k * 1.1
			table.insert(corde, { x, 6 - 0.45 * (1 - (x / 4.4) ^ 2), 0 })
		end
		tube(bois, corde, 0.05, { 214, 200, 170 }, 5, 2)
		local TONS = { plan.couleur, { 244, 240, 230 }, { 110, 150, 186 }, { 232, 190, 104 }, { 240, 234, 224 } }
		for k = 0, 4 do -- draps et chemises gonflés par l'air
			local x0, large, haut = -3.7 + k * 1.6, 1.35, if k % 2 == 0 then 2.6 else 1.8
			nappe(toile, 8, 8, 0.05, TONS[k + 1], function(u, v)
				local x = x0 + u * large
				local y = 6 - 0.45 * (1 - (x / 4.4) ^ 2)
				return x, y - v * haut, 0.32 * v * sin(u * 5 + k) + 0.35 * v * v
			end)
			for _, u in { 0.12, 0.88 } do
				local x = x0 + u * large
				boite(bois, x, 6.05 - 0.45 * (1 - (x / 4.4) ^ 2), 0, 0.1, 0.34, 0.14, { 206, 170, 120 }, 0.02)
			end
		end
		return { bois, toile }
	end)

	ajouter("filets", function(plan) -- filets de pêche qui sèchent sur un râtelier
		local bois, toile = chose("Wood"), chose("Carpet")
		for _, x in { -3.6, 0, 3.6 } do
			tube(bois, { { x, 0, -0.9 }, { x, 4.6, 0 } }, 0.16, { 132, 104, 78 }, 7, 1)
			tube(bois, { { x, 0, 0.9 }, { x, 4.6, 0 } }, 0.16, { 132, 104, 78 }, 7, 1)
		end
		tube(bois, { { -4.4, 4.6, 0 }, { 4.4, 4.65, 0 } }, 0.17, { 146, 116, 86 }, 8, 1)
		local loin = U.loin()
		for _, d in { -1, 1 } do -- un filet drapé de chaque côté : mailles en losange, plis, ralingue et flotteurs
			local function point(u, v)
				local pli = sin(u * 21 + d * 2) * (0.1 + 0.16 * v)
				return -4 + u * 8 + 0.12 * sin(v * 5 + u * 9),
					4.8 - v * (3.7 + 0.45 * sin(u * 8 + d)),
					d * (0.2 + v * 1.05 + pli)
			end
			local fils, pente, pas = if loin then 9 else 24, 0.34, if loin then 2 else 5
			for sens = -1, 1, 2 do
				for k = 0, fils do
					local fil = {}
					for q = 0, pas do
						local v = q / pas
						local u = (k / fils) * (1 + pente) - pente / 2 + sens * (v - 0.5) * pente
						if u > -0.07 and u < 1.07 then -- le dernier point suit le bord du filet
							local x, y, z = point(math.clamp(u, 0, 1), v)
							table.insert(fil, { x, y, z })
						end
					end
					if #fil > 1 then
						tube(
							toile,
							fil,
							if loin then 0.075 else 0.026,
							nuance(plan.couleur, if sens > 0 then 1.05 else 0.88),
							3,
							1
						)
					end
				end
			end
			for _, v in { 0.02, 1 } do -- ralingues
				local corde = {}
				for q = 0, 24 do
					local x, y, z = point(q / 24, v)
					table.insert(corde, { x, y, z })
				end
				tube(toile, corde, 0.075, { 214, 196, 156 }, 5, 1)
			end
			for k = 0, 8 do -- flotteurs de liège
				local x, y, z = point(k / 8, 1)
				tube(toile, {
					{ x - 0.26, y, z, 0.1 },
					{ x - 0.14, y, z, 0.19 },
					{ x + 0.14, y, z, 0.19 },
					{ x + 0.26, y, z, 0.1 },
				}, 0.19, if k % 2 == 0 then { 226, 92, 60 } else { 238, 220, 180 }, 10, 2)
			end
		end
		return { bois, toile }
	end)

	ajouter("sechoir", function(plan) -- poissons qui sèchent, comme dans le Nord
		local bois, chair = chose("Wood"), chose()
		for _, x in { -3.4, 3.4 } do
			for _, d in { -1, 1 } do
				tube(bois, { { x, 0, d * 1.6 }, { x, 6.4, -d * 0.35 } }, 0.17, { 142, 116, 92 }, 8, 1)
			end
		end
		for r = 0, 2 do
			local y, z = 5.9 - r * 1.5, if r == 0 then 0 else (if r == 1 then 0.65 else -0.75)
			tube(bois, { { -4.1, y, z }, { 4.1, y + 0.05, z } }, 0.12, { 156, 128, 100 }, 7, 1)
			for k = 0, 8 do
				local x = -3 + k * 0.75
				local c = nuance(plan.couleur or { 206, 184, 150 }, 0.82 + 0.3 * ((k * 5 + r) % 4) / 3)
				peau(chair, {
					{ x, y, z, 0.1, 0.08 },
					{ x, y - 0.18, z, 0.3, 0.03 },
					{ x, y - 0.35, z, 0.08, 0.07 },
					{ x, y - 0.75, z, 0.2, 0.13 },
					{ x, y - 1.1, z, 0.17, 0.12 },
					{ x, y - 1.32, z, 0.05, 0.05 },
				}, { couleur = c, cotes = 8, pas = 2 })
			end
		end
		return { bois, chair }
	end)

	ajouter("ancre", function()
		local fer = chose("Metal", 0.05)
		local function rouille(_, _, x, y, z)
			return meler({ 84, 84, 90 }, { 146, 84, 52 }, bruit(x * 2.2, y * 2.2, z * 2.2) * 1.2 - 0.2)
		end
		tube(fer, { { 0, 0.7, 0 }, { 0, 5, 0.5 } }, 0.24, rouille, 10, 3)
		anneau(fer, 0, 5.45, 0.55, 0.42, 0.11, { 96, 84, 80 }, "x", 16)
		tube(fer, { { -1.4, 4.4, 0.45 }, { 1.4, 4.4, 0.45 } }, 0.15, rouille, 9, 2)
		tube(
			fer,
			{ { -2.1, 2.2, 0.2, 0.1 }, { -1.5, 1, 0.1 }, { 0, 0.4, 0, 0.32 }, { 1.5, 1, 0.1 }, { 2.1, 2.2, 0.2, 0.1 } },
			0.24,
			rouille,
			10,
			4
		)
		for _, d in { -1, 1 } do -- pattes
			boule(fer, d * 1.98, 1.95, 0.15, 0.42, 0.5, 0.14, { 110, 78, 62 }, 10)
		end
		chaine(fer, function(t) -- de l'anneau au sol, puis enroulée
			if t < 0.3 then
				local q = t / 0.3
				return 0.35 + q * 1.5, 5.1 - 5 * q ^ 0.75, 0.6 + q * 0.5
			end
			local a, d = (t - 0.3) * 9.5, 1.95 - (t - 0.3) * 1.1
			return cos(a) * d * 0.95, 0.12 + (t - 0.3) * 0.18, 1.1 + sin(a) * d * 0.7
		end, 15, 0.075, { 112, 96, 88 })
		return { fer }
	end)

	ajouter("casiers", function(plan) -- pile de casiers à homards et un tas de cordage
		local bois, toile = chose("Wood"), chose("Carpet")
		for n, q in { { -1.2, 0, 0, 0 }, { 1.2, 0, 0.2, 0.12 }, { -0.1, 1.55, 0.1, -0.1 } } do
			local d1, d2 = bois.nb, toile.nb
			for k = 0, 2 do -- arceaux
				local arc = {}
				for i = 0, 6 do
					local a = i / 6 * pi
					table.insert(arc, { cos(a) * 0.95, 0.15 + sin(a) * 1.25, -1.3 + k * 1.3 })
				end
				tube(bois, arc, 0.07, { 150, 112, 74 }, 6, 2)
			end
			for i = 0, 8 do -- lattes
				local a = i / 8 * pi
				local x, y = cos(a) * 1.02, 0.15 + sin(a) * 1.32
				poutre(
					bois,
					{ x, y, -1.45 },
					{ x, y, 1.45 },
					0.2,
					0.07,
					veine({ 170, 134, 94 }, i + n),
					{ cos(a), sin(a), 0 },
					0.02
				)
			end
			boite(bois, 0, 0.12, 0, 2, 0.1, 2.9, { 132, 98, 66 })
			anneau(toile, 0, 0.75, -1.35, 0.42, 0.05, plan.couleur, "y", 12)
			deplacer(bois, d1, q[1], q[2], q[3], q[4])
			deplacer(toile, d2, q[1], q[2], q[3], q[4])
		end
		for k = 0, 5 do -- glène de cordage
			anneau(
				toile,
				2.7,
				0.14 + floor(k / 2) * 0.2,
				-1.6,
				0.85 - (k % 2) * 0.24,
				0.12,
				nuance({ 214, 188, 138 }, 0.88 + 0.12 * (k % 2)),
				"y",
				20
			)
		end
		return { bois, toile }
	end)

	ajouter("outils", function(plan) -- râtelier : pioche, pelle, masse, lanterne
		local bois, fer = chose("Wood"), chose("Metal", 0.12)
		for _, x in { -2.3, 2.3 } do
			poutre(bois, { x, 0, 0.3 }, { x, 4.8, 0.3 }, 0.36, 0.36, veine(plan.bois, x))
			poutre(bois, { x, 0.12, -0.9 }, { x, 0.12, 1.5 }, 0.36, 0.24, veine(plan.bois, x + 3))
		end
		for _, y in { 1.2, 4 } do
			poutre(bois, { -2.7, y, 0.2 }, { 2.7, y, 0.2 }, 0.3, 0.36, veine(nuance(plan.bois, 1.1), y))
		end
		local ACIER = { 142, 146, 156 }
		tube(bois, { { -1.5, 0.3, -0.5 }, { -1.5, 5, -0.05 } }, 0.1, { 172, 130, 84 }, 8, 1)
		tube(fer, {
			{ -2.6, 4.45, -0.1, 0.03 },
			{ -2, 4.86, -0.1, 0.13 },
			{ -1.5, 4.95, -0.1, 0.17 },
			{ -1, 4.86, -0.1, 0.13 },
			{ -0.4, 4.45, -0.1, 0.03 },
		}, 0.15, ACIER, 9, 4)
		tube(bois, { { 0, 1.4, -0.45 }, { 0, 5.4, 0 } }, 0.09, { 172, 130, 84 }, 8, 1)
		peau(fer, {
			{ 0, 0.15, -0.6, 0.1, 0.03 },
			{ 0, 0.45, -0.57, 0.42, 0.06 },
			{ 0, 1.2, -0.48, 0.46, 0.08 },
			{ 0, 1.55, -0.44, 0.14, 0.1 },
		}, { couleur = ACIER, cotes = 12, pas = 3 })
		tube(bois, { { 1.4, 0.3, -0.5 }, { 1.4, 4.9, -0.05 } }, 0.11, { 172, 130, 84 }, 8, 1)
		boite(fer, 1.4, 4.7, -0.1, 1.5, 0.66, 0.66, { 92, 94, 102 }, 0.1)
		return { bois, fer }
	end)

	ajouter("marmite", function() -- trépied et marmite au-dessus des braises
		local fer, pierre = chose("Metal", 0.06), chose("Slate")
		for k = 0, 2 do
			local a = k * 2 * pi / 3 + 0.4
			tube(
				fer,
				{ { cos(a) * 2, 0, sin(a) * 2 }, { cos(a) * -0.12, 5.2, sin(a) * -0.12 } },
				0.1,
				{ 70, 64, 62 },
				7,
				1
			)
		end
		tube(fer, { { 0, 5, 0 }, { 0, 3.2, 0 } }, 0.045, { 90, 86, 86 }, 5, 1)
		tourner(fer, 0, 0, {
			{ 1.2, 0.5 },
			{ 1.35, 0.85 },
			{ 1.9, 1.12 },
			{ 2.5, 0.98 },
			{ 2.62, 1.12 },
			{ 2.72, 1.1 },
			{ 2.7, 0.92 },
			{ 2.35, 0.88 },
			{ 2.3, 0.05 },
		}, function(_, _, x, y, z)
			if y < 2.42 and x * x + z * z < 0.72 then
				return { 196, 120, 58 } -- la soupe
			end
			return nuance(FER, 0.9 + 0.3 * bruit(x * 3, y * 3, z * 3))
		end, 26, 2)
		tube(
			fer,
			{ { -1.05, 2.6, 0 }, { -0.8, 3.15, 0 }, { 0, 3.35, 0 }, { 0.8, 3.15, 0 }, { 1.05, 2.6, 0 } },
			0.06,
			{ 90, 86, 86 },
			6,
			3
		)
		for k = 0, 8 do
			local a = k * 2 * pi / 9
			bloc(
				pierre,
				cos(a) * 1.35,
				0.14,
				sin(a) * 1.35,
				0.42,
				nuance({ 128, 122, 116 }, 0.8 + 0.1 * (k % 4)),
				k + 3,
				0.8,
				1
			)
		end
		for k = 0, 3 do
			local a = k * pi / 4
			tube(
				pierre,
				{ { cos(a) * -1, 0.28 + k * 0.06, sin(a) * -1 }, { cos(a), 0.28 + k * 0.06, sin(a) } },
				0.15,
				{ 58, 46, 42 },
				7,
				1
			)
		end
		return { fer, pierre }
	end)

	ajouter("rondins", function() -- trois sièges et une bûche couchée
		local m = chose("Wood")
		for k, q in { { -2.2, 0.3, 0.85, 1.5 }, { 0.2, -1.3, 0.75, 1.3 }, { 2.2, 0.5, 0.9, 1.7 } } do
			rondin(m, { q[1], 0, q[2] }, { q[1] + 0.04, q[4], q[2] }, q[3], k, 18, 0.7)
		end
		rondin(m, { -2.4, 0.62, 2.6 }, { 2.4, 0.62, 2.9 }, 0.66, 9, 18, 1)
		tube(m, { { 0.9, 1, 2.7 }, { 1.2, 1.6, 2.5 } }, 0.16, { 104, 76, 54 }, 8, 1) -- une branche coupée
		return { m }
	end)

	-- Quart de bûche fendue, couché au sol : deux faces de bois clair, un dos d'écorce. cap : direction du fil.
	local function quartier(m, x, z, cap, long, r, graine)
		local dx, dz = cos(cap), sin(cap)
		local debout = graine % 3 ~= 0 -- arête en l'air, ou posé sur une face
		local base = if debout then 1.25 * pi else 0
		local fond = if debout then r else 0
		local function ici(a, d, bout) -- angle et rayon dans la tranche ; bout : -1 ou 1
			local u, y = cos(a) * d, sin(a) * d + fond
			return { x + dx * bout * long / 2 - dz * u, y, z + dz * bout * long / 2 + dx * u }
		end
		local pas = if U.loin() then 1 else 5
		local coeur = { 216, 176, 120 }
		for _, cote in { 0, 1 } do -- faces fendues, en trois lames de teintes voisines
			local a = base + cote * pi / 2
			local n = a + (if cote == 0 then -pi / 2 else pi / 2)
			local lames = if U.loin() then 1 else 3
			for k = 0, lames - 1 do
				local d0, d1 = r * k / lames, r * (k + 1) / lames
				local c = nuance(coeur, 0.86 + 0.2 * bruit(graine + k * 1.7, cote * 3, 1))
				facette(
					m,
					c,
					-dz * cos(n),
					sin(n),
					dx * cos(n),
					ici(a, d0, -1),
					ici(a, d1, -1),
					ici(a, d1, 1),
					ici(a, d0, 1)
				)
			end
		end
		for k = 0, pas - 1 do
			local a0, a1 = base + k / pas * pi / 2, base + (k + 1) / pas * pi / 2
			local n = (a0 + a1) / 2
			local c = nuance({ 112, 82, 58 }, 0.65 + 0.6 * bruit(graine * 2 + k, 1, 2))
			facette(
				m,
				c,
				-dz * cos(n),
				sin(n),
				dx * cos(n),
				ici(a0, r, -1),
				ici(a1, r, -1),
				ici(a1, r, 1),
				ici(a0, r, 1)
			)
			for _, bout in { -1, 1 } do -- tranches : cœur clair, cernes, liseré d'écorce
				local avant = 0
				for q, d in if U.loin() then { 1 } else { 0.42, 0.5, 0.74, 0.8, 0.93, 1 } do
					local t = if q == 6
						then { 120, 86, 58 }
						elseif q % 2 == 0 then { 178, 134, 84 }
						else { 222, 184, 130 }
					if avant == 0 then
						facette(
							m,
							t,
							dx * bout,
							0,
							dz * bout,
							ici(0, 0, bout),
							ici(a0, r * d, bout),
							ici(a1, r * d, bout)
						)
					else
						facette(
							m,
							t,
							dx * bout,
							0,
							dz * bout,
							ici(a0, r * avant, bout),
							ici(a0, r * d, bout),
							ici(a1, r * d, bout),
							ici(a1, r * avant, bout)
						)
					end
					avant = d
				end
			end
		end
	end

	ajouter("billot", function() -- hache plantée, bûches fendues autour
		local m, fer = chose("Wood"), chose("Metal", 0.2)
		rondin(m, { 0, 0, 0 }, { 0, 1.7, 0 }, 1.15, 4, 18)
		tube(m, { { 0.05, 2.1, 0.1 }, { 1.1, 3.3, 0.2 }, { 2.1, 4.1, 0.25 } }, 0.11, { 184, 138, 88 }, 8, 3)
		peau(
			fer,
			{ { -0.3, 1.8, 0.05, 0.05, 0.6 }, { -0.05, 2.1, 0.1, 0.14, 0.42 }, { 0.3, 2.45, 0.12, 0.2, 0.3 } },
			{ couleur = { 158, 162, 172 }, cotes = 10, pas = 3 }
		)
		for k = 0, 6 do
			local a = 0.6 + k * 0.85
			local r = 2.1 + 0.35 * (k % 3)
			quartier(m, cos(a) * r, sin(a) * r, a * 2 + 0.4, 1.75, 0.62 - 0.05 * (k % 2), k)
		end
		if not U.loin() then -- éclats de bois
			local alea = hasard(3)
			for _ = 1, 16 do
				local a, r = alea(0, 6.28), alea(1.3, 3.1)
				boite(
					m,
					cos(a) * r,
					0.04,
					sin(a) * r,
					alea(0.12, 0.3),
					0.05,
					alea(0.06, 0.12),
					nuance({ 220, 180, 124 }, alea(0.85, 1.1)),
					0.01
				)
			end
		end
		return { m, fer }
	end)

	ajouter("jarres", function(plan)
		local m = chose(nil, 0.03)
		local damier = if U.loin() then 14 else 28
		for k, q in { { -1.1, 0, 1.15 }, { 0.9, 0.5, 0.9 }, { 0.5, -1.3, 0.66 } } do
			local e = q[3]
			local c = nuance(plan.couleur, 0.85 + 0.14 * k)
			tourner(m, q[1], q[2], {
				{ 0, 0.42 * e },
				{ 0.1 * e, 0.5 * e },
				{ 0.55 * e, 0.8 * e },
				{ 1 * e, 0.96 * e },
				{ 1.3 * e, 1 * e },
				{ 1.38 * e, 1 * e },
				{ 1.56 * e, 0.99 * e },
				{ 1.74 * e, 0.96 * e },
				{ 1.82 * e, 0.94 * e },
				{ 2.15 * e, 0.74 * e },
				{ 2.5 * e, 0.42 * e },
				{ 2.75 * e, 0.4 * e },
				{ 2.9 * e, 0.56 * e },
				{ 2.86 * e, 0.4 * e },
				{ 2.4 * e, 0.3 * e },
				{ 2.2 * e, 0.04 },
			}, function(_, _, x, y, z)
				local t = y / e
				if t > 1.3 and t < 1.9 then -- frise peinte : damier entre deux filets
					local pair = floor((math.atan2(x - q[1], z - q[2]) / (2 * pi) + 1) * damier) % 2 == 0
					return if t < 1.4 or t > 1.72 or pair then { 58, 44, 40 } else { 236, 216, 178 }
				end
				return nuance(c, if y < 0.3 * e then 0.8 else 1)
			end, 28, 1, { net = damier })
			if k < 3 then
				for _, d in { -1, 1 } do
					tube(m, {
						{ q[1] + d * 0.46 * e, 2.6 * e, q[2] },
						{ q[1] + d * 0.95 * e, 2.5 * e, q[2] },
						{ q[1] + d * 0.86 * e, 1.95 * e, q[2] },
					}, 0.1 * e, nuance(c, 0.9), 7, 4)
				end
			end
		end
		return { m }
	end)

	ajouter("piquenique", function(plan) -- table, bancs, nappe et goûter
		local bois, toile, mets = chose("Wood"), chose("Carpet"), chose(nil, 0.03)
		for k = -2, 2 do
			poutre(bois, { -3.2, 2.9, k * 0.56 }, { 3.2, 2.9, k * 0.56 }, 0.5, 0.2, veine(plan.bois, k + 3))
		end
		for _, d in { -1, 1 } do
			for k = 0, 1 do
				poutre(
					bois,
					{ -3.2, 1.7, d * (2.3 + k * 0.5) },
					{ 3.2, 1.7, d * (2.3 + k * 0.5) },
					0.45,
					0.18,
					veine(plan.bois, k + 8 * d)
				)
			end
			for _, x in { -2.3, 2.3 } do
				poutre(bois, { x, 0, d * 2.4 }, { x, 2.8, d * 0.75 }, 0.22, 0.34, nuance(plan.bois, 0.8))
				poutre(bois, { x, 1.52, -2.9 }, { x, 1.52, 2.9 }, 0.2, 0.26, nuance(plan.bois, 0.8))
			end
		end
		nappe(toile, 24, 22, 0.05, function(u, v)
			return if (floor(u * 11.99) + floor(v * 10.99)) % 2 == 0 then plan.couleur else { 246, 240, 230 }
		end, function(u, v)
			local x, z = (u - 0.5) * 4.2, (0.5 - v) * 4.4
			local bord = max(0, abs(z) - 1.45)
			return x, 3.06 - bord * 1.5, if bord > 0 then (if z > 0 then 1 else -1) * (1.45 + bord * 0.2) else z
		end, { 12, 11 })
		osier(mets, -1.1, 0.1, 3.08, 0.62, 0.7, { 190, 138, 82 })
		for k = 0, 4 do
			boule(
				mets,
				-1.1 + cos(k * 1.3) * 0.3,
				3.75,
				0.1 + sin(k * 1.3) * 0.3,
				0.2,
				0.19,
				0.2,
				({ { 208, 48, 42 }, { 238, 168, 58 }, { 128, 176, 70 } })[k % 3 + 1],
				9
			)
		end
		tourner(mets, 0.7, -0.5, { { 3.08, 0.5 }, { 3.14, 0.52 }, { 3.18, 0.4 } }, { 246, 246, 242 }, 20, 1)
		peau(mets, {
			{ 0.4, 3.32, -0.5, 0.14, 0.12 },
			{ 0.55, 3.34, -0.5, 0.24, 0.17 },
			{ 0.95, 3.34, -0.5, 0.24, 0.17 },
			{ 1.1, 3.32, -0.5, 0.14, 0.12 },
		}, { couleur = { 214, 150, 82 }, cotes = 12, pas = 3, selonX = true })
		tourner(
			mets,
			1.5,
			0.6,
			{ { 3.08, 0.2 }, { 3.6, 0.22 }, { 3.85, 0.1 }, { 4.1, 0.09 }, { 4.12, 0.02 } },
			{ 70, 120, 84 },
			14,
			2
		)
		return { bois, toile, mets }
	end)

	ajouter("citrouilles", function(plan)
		local m = chose(nil, 0.03)
		for k, q in { { -1.2, 0.2, 1.15 }, { 1.1, 0.5, 0.92 }, { 0.2, -1.2, 0.66 }, { -0.1, 1.5, 0.5 } } do
			local r = q[3]
			local c = nuance(plan.couleur, 0.88 + 0.08 * k)
			local pts = {}
			for i = 0, 10 do
				local a = i / 10 * pi
				table.insert(
					pts,
					{ q[1], r * (0.78 - cos(a) * 0.78), q[2], max(0.05, sin(a)) * r, max(0.05, sin(a)) * r }
				)
			end
			local debut = m.nb
			peau(m, pts, {
				couleur = function(_, _, x, _, z)
					return nuance(c, 0.72 + 0.34 * abs(cos(math.atan2(x - q[1], z - q[2]) * 5)))
				end,
				cotes = 40,
				pas = 1,
				bout = 0,
			})
			for s = debut * 3 + 1, m.nb * 3, 3 do -- côtes creusées
				local x, z = m.p[s] - q[1], m.p[s + 2] - q[2]
				local f = 0.86 + 0.14 * abs(cos(math.atan2(x, z) * 5)) ^ 0.6
				m.p[s], m.p[s + 2] = q[1] + x * f, q[2] + z * f
			end
			tube(
				m,
				{ { q[1], r * 1.48, q[2] }, { q[1] + 0.05, r * 1.75, q[2] }, { q[1] + r * 0.25, r * 1.95, q[2] } },
				r * 0.12,
				{ 106, 124, 62 },
				7,
				3
			)
		end
		return { m }
	end)

	ajouter("totem", function(plan) -- trois visages sculptés et peints
		local m = chose("Wood")
		local ROUGE, OCRE, VERT, BLANC, NOIR =
			{ 178, 58, 44 }, { 224, 168, 70 }, { 58, 130, 104 }, { 238, 230, 208 }, { 36, 30, 30 }
		local b = plan.bois
		tourner(m, 0, 0, {
			{ 0, 1.35 },
			{ 0.6, 1.2 },
			{ 3.4, 1.25 },
			{ 3.6, 1.05 },
			{ 3.8, 1.25 },
			{ 6.6, 1.2 },
			{ 6.8, 1 },
			{ 7, 1.2 },
			{ 9.8, 1.1 },
			{ 10.4, 0.7 },
		}, veine(b, 3), 22, 2)
		for k = 0, 2 do
			local y = 2 + k * 3.2
			local c = ({ ROUGE, VERT, OCRE })[k + 1]
			peau(m, {
				{ -0.85, y + 1, -0.85, 0.24, 0.2 },
				{ 0, y + 1.12, -1.12, 0.2, 0.24 },
				{ 0.85, y + 1, -0.85, 0.24, 0.2 },
			}, { couleur = c, cotes = 10, pas = 3, selonX = true }) -- arcade
			for _, d in { -1, 1 } do
				boule(m, d * 0.5, y + 0.62, -1.1, 0.33, 0.27, 0.18, BLANC, 12)
				boule(m, d * 0.5, y + 0.6, -1.26, 0.15, 0.16, 0.1, NOIR, 9)
				if k == 1 then -- ailes
					nappe(m, 8, 4, 0.2, function(u)
						return if floor(u * 4) % 2 == 0 then c else OCRE
					end, function(u, v)
						local t = if d > 0 then 1 - u else u
						local large = if d > 0 then 1 - u else u
						return d * (1 + large * 2.8), y + 0.9 + large * 0.9 - v * (1.5 - large * 0.6), 0.1 + t * 0.2
					end)
				end
			end
			if k == 2 then -- bec
				peau(m, {
					{ 0, y + 0.1, -1, 0.35, 0.4 },
					{ 0, y + 0.05, -1.7, 0.26, 0.28 },
					{ 0, y - 0.25, -2.3, 0.05, 0.06 },
				}, { couleur = OCRE, cotes = 12, pas = 3 })
			else
				boule(m, 0, y + 0.15, -1.25, 0.24, 0.36, 0.24, c, 10)
				peau(m, {
					{ -0.72, y - 0.5, -0.95, 0.14, 0.2 },
					{ 0, y - 0.6, -1.2, 0.16, 0.3 },
					{ 0.72, y - 0.5, -0.95, 0.14, 0.2 },
				}, { couleur = NOIR, cotes = 10, pas = 3, selonX = true })
				for i = -2, 2 do
					boite(m, i * 0.24, y - 0.52, -1.3 + abs(i) * 0.06, 0.18, 0.24, 0.12, BLANC, 0.03)
				end
			end
		end
		return { m }
	end)

	ajouter("hamac", function(plan)
		local bois, toile = chose("Wood"), chose("Carpet")
		for _, d in { -1, 1 } do
			tube(bois, { { d * 4.2, 0, 0.5 }, { d * 4.5, 5.2, 0 }, { d * 4.4, 5.8, 0 } }, 0.24, { 140, 104, 70 }, 9, 2)
			for k = -2, 2 do
				tube(
					toile,
					{ { d * 4.35, 4.9, 0 }, { d * 2.9, 3.6, k * 0.42 } },
					if U.loin() then 0.075 else 0.04,
					{ 226, 210, 176 },
					5,
					1
				)
			end
		end
		nappe(toile, 26, 10, 0.07, function(_, v)
			return ({ plan.couleur, { 246, 236, 214 }, { 236, 176, 70 } })[floor(v * 8.99) % 3 + 1]
		end, function(u, v)
			local x = (u - 0.5) * 5.8
			local w = (0.5 - v) * 2
			local large = 0.85 + 0.5 * cos(x / 2.9 * pi / 2)
			return x, 1.75 + (x / 2.9) ^ 2 * 1.85 + abs(w) ^ 2 * 0.55 * cos(x / 2.9 * pi / 2), w * large
		end, { 1, 9 })
		boule(toile, -1.7, 2.75, 0, 0.55, 0.26, 0.65, { 240, 236, 226 }, 12)
		return { bois, toile }
	end)

	ajouter("abreuvoir", function(plan)
		local bois, eau, fer = chose("Wood"), chose("Glass", 0.2, 0.3), chose("Metal")
		for _, d in { -1, 1 } do
			for k = 0, 1 do
				poutre(
					bois,
					{ -3, 0.85 + k * 0.62, d * (0.85 + k * 0.14) },
					{ 3, 0.85 + k * 0.62, d * (0.85 + k * 0.14) },
					0.2,
					0.58,
					veine(nuance(plan.bois, 1 + 0.1 * k), k * d + 4)
				)
				poutre(
					bois,
					{ d * 2.9, 0.85 + k * 0.62, -0.95 },
					{ d * 2.9, 0.85 + k * 0.62, 0.95 },
					0.2,
					0.58,
					veine(plan.bois, k + d * 6)
				)
			end
			poutre(bois, { d * 2, 0.3, -1.2 }, { d * 2, 0.3, 1.2 }, 0.5, 0.6, nuance(plan.bois, 0.75))
			for _, x in { -1.6, 1.6 } do
				tube(fer, { { x, 0.5, d * 0.98 }, { x, 1.8, d * 1.14 } }, 0.06, FER, 6, 1)
			end
		end
		boite(bois, 0, 0.62, 0, 5.8, 0.14, 1.8, nuance(plan.bois, 0.7))
		boite(eau, 0, 1.5, 0, 5.6, 0.08, 1.76, { 120, 180, 196 }, 0.02)
		tube(
			fer,
			{ { 3.4, 0, 0 }, { 3.4, 3.4, 0 }, { 3.2, 3.7, 0 }, { 2.7, 3.7, 0 }, { 2.55, 3.4, 0 } },
			0.15,
			{ 70, 96, 84 },
			9,
			3
		) -- pompe
		tube(fer, { { 3.4, 3.5, 0 }, { 4.3, 3.9, 0 }, { 4.8, 3.3, 0 } }, 0.08, { 70, 96, 84 }, 7, 3)
		return { bois, eau, fer }
	end)

	ajouter("crane", function() -- crâne de dinosaure à demi enfoui
		local m = chose("Slate")
		local OS, OMBRE = { 232, 222, 196 }, { 66, 54, 46 }
		local function os(_, _, x, y, z)
			return nuance(OS, 0.76 + 0.32 * bruit(x * 1.7, y * 1.7, z * 1.7))
		end
		peau(m, {
			{ 0, 1.7, 3, 0.9, 0.8 },
			{ 0, 2.2, 2.2, 1.7, 1.5 },
			{ 0, 2.3, 0.8, 1.75, 1.6 },
			{ 0, 1.95, -0.8, 1.35, 1.2 },
			{ 0, 1.65, -2.6, 1.05, 0.85 },
			{ 0, 1.5, -3.9, 0.85, 0.7 },
			{ 0, 1.4, -4.4, 0.5, 0.45 },
		}, { couleur = os, cotes = 24, pas = 4, carre = 1.3 })
		peau(m, {
			{ 0, 0.2, 2.4, 1.4, 0.4 },
			{ 0, 0.25, 0, 1.2, 0.36 },
			{ 0, 0.3, -2.6, 0.95, 0.32 },
			{ 0, 0.34, -4.1, 0.6, 0.26 },
		}, { couleur = os, cotes = 16, pas = 4 })
		for _, d in { -1, 1 } do
			boule(m, d * 1.5, 2.75, 1.3, 0.34, 0.55, 0.6, OMBRE, 14)
			boule(m, d * 1.16, 2.3, -0.7, 0.24, 0.4, 0.7, OMBRE, 12)
			boule(m, d * 0.62, 1.95, -3.95, 0.2, 0.22, 0.3, OMBRE, 10)
			tube(
				m,
				{ { d * 1.35, 3.3, 2, 0.2 }, { d * 1.6, 3.6, 1.1, 0.26 }, { d * 1.35, 3.2, 0.2, 0.14 } },
				0.2,
				os,
				9,
				4
			) -- arcade
			for k = 0, 7 do
				local z = -4 + k * 0.62
				local x = d * (0.62 + k * 0.075)
				tube(
					m,
					{ { x, 1.15, z, 0.15 }, { x, 0.85, z - 0.04, 0.12 }, { x, 0.5 - 0.12 * (k % 2), z + 0.08, 0.01 } },
					0.14,
					{ 246, 238, 214 },
					7,
					2
				)
			end
		end
		for k = 0, 5 do -- vertèbres
			boule(m, 0.1 * k, 0.9 - k * 0.12, 3.7 + k * 0.95, 0.55 - k * 0.05, 0.5 - k * 0.05, 0.38, OS, 11)
		end
		return { m }
	end)

	ajouter("panier", function(plan)
		local m = chose(nil, 0.03)
		for k, q in { { -0.8, 0, 0.95 }, { 1, 0.5, 0.78 } } do
			osier(m, q[1], q[2], 0, q[3], q[3] * 1.25, { 186, 134, 80 })
			local alea = hasard(k + 11)
			for i = 0, 11 do
				local a = i * 2.4
				local r = sqrt(i / 12) * q[3] * 0.72
				boule(
					m,
					q[1] + cos(a) * r,
					q[3] * 1.2 + 0.24 * (1 - i / 12),
					q[2] + sin(a) * r,
					0.25,
					0.24,
					0.25,
					nuance(if k == 1 then plan.couleur else { 236, 170, 62 }, alea(0.82, 1.15)),
					8
				)
			end
			local anse = {}
			for i = 0, 6 do
				local a = i / 6 * pi
				table.insert(anse, { q[1] + cos(a) * q[3] * 0.96, q[3] * 1.2 + sin(a) * q[3] * 1.1, q[2] })
			end
			tube(m, anse, 0.075, { 160, 112, 66 }, 7, 2)
		end
		return { m }
	end)

	ajouter("cairn", function(plan)
		local m = chose("Slate")
		local y = 0
		for k = 0, 5 do
			local r = 1.35 - k * 0.2
			bloc(
				m,
				0.12 * sin(k * 2.2),
				y + r * 0.34,
				0.12 * cos(k * 1.7),
				r,
				nuance(plan.couleur, 0.82 + 0.1 * ((k * 3) % 4)),
				k + (plan.graine or 1) * 7,
				0.46,
				1.4
			)
			y += r * 0.62
		end
		return { m }
	end)

	ajouter("roue", function(plan) -- roue de chariot appuyée contre une barrière
		local bois, fer = chose("Wood"), chose("Metal")
		for _, x in { -2.6, 2.6 } do
			tube(bois, { { x, 0, 0.6 }, { x, 3.4, 0.6 } }, 0.2, nuance(plan.bois, 0.85), 8, 1)
		end
		for _, y in { 1.2, 2.6 } do
			tube(bois, { { -3.4, y, 0.6 }, { 3.4, y + 0.15, 0.6 } }, 0.15, plan.bois, 8, 1)
		end
		local d1, d2 = bois.nb, fer.nb
		roue(bois, fer, 0, 1.75, 0, 1.75, nuance(plan.bois, 0.9))
		deplacer(bois, d1, 0.4, 0, 0.05, pi / 2)
		deplacer(fer, d2, 0.4, 0, 0.05, pi / 2)
		return { bois, fer }
	end)

	----------------------------------------------------------------------------
	-- En ville
	----------------------------------------------------------------------------

	ajouter("velo", function(plan) -- contre son arceau
		local fer, noir = chose("Metal", 0.15), chose(nil)
		local c = plan.couleur
		for _, z in { -1.75, 1.75 } do
			anneau(noir, 0, 1.2, z, 1.12, 0.09, { 30, 30, 34 }, "x", 28)
			anneau(fer, 0, 1.2, z, 1, 0.045, { 196, 200, 206 }, "x", 24)
			for k = 0, 9 do
				local a = k * pi / 5
				tube(fer, { { 0, 1.2, z }, { 0, 1.2 + cos(a), z + sin(a) } }, 0.016, { 190, 194, 200 }, 5, 1)
			end
		end
		local function barre(a, b)
			tube(fer, { a, b }, 0.085, c, 8, 1)
		end
		barre({ 0, 1.2, 1.75 }, { 0, 1.15, 0.35 })
		barre({ 0, 1.15, 0.35 }, { 0, 2.75, 0.75 })
		barre({ 0, 1.15, 0.35 }, { 0, 2.65, -1.2 })
		barre({ 0, 2.6, 0.72 }, { 0, 2.75, -1.15 })
		barre({ 0, 2.6, 0.72 }, { 0, 1.2, 1.75 })
		barre({ 0, 1.2, -1.75 }, { 0, 3.2, -1.05 })
		peau(
			noir,
			{ { 0, 2.95, 1.25, 0.3, 0.1 }, { 0, 2.95, 0.9, 0.28, 0.12 }, { 0, 2.94, 0.3, 0.08, 0.07 } },
			{ couleur = { 74, 48, 36 }, cotes = 10, pas = 3 }
		)
		tube(
			noir,
			{ { -0.75, 3.35, -0.6 }, { -0.6, 3.35, -1 }, { 0, 3.25, -1.05 }, { 0.6, 3.35, -1 }, { 0.75, 3.35, -0.6 } },
			0.06,
			{ 60, 60, 66 },
			7,
			3
		)
		anneau(fer, 0.12, 1.15, 0.35, 0.3, 0.05, { 150, 154, 162 }, "x", 14)
		for _, d in { -1, 1 } do
			boite(noir, d * 0.34, 1.15 + d * 0.42, 0.35, 0.34, 0.1, 0.24, { 40, 40, 44 }, 0.02)
		end
		osier(noir, 0, -1.65, 2.65, 0.48, 0.62, { 190, 140, 86 })
		tube(fer, {
			{ 0.55, 0, -0.9 },
			{ 0.55, 2.3, -0.9 },
			{ 0.55, 2.6, -0.6 },
			{ 0.55, 2.6, 0.6 },
			{ 0.55, 2.3, 0.9 },
			{ 0.55, 0, 0.9 },
		}, 0.1, { 120, 124, 132 }, 8, 3)
		return { fer, noir }
	end)

	ajouter("jardiniere", function(plan)
		local bac, vert, fleurs = chose("Concrete"), chose(nil, 0.02), chose()
		for _, d in { -1, 1 } do
			boite(bac, 0, 0.9, d * 1.05, 5, 1.6, 0.3, plan.pierre, 0.08)
			boite(bac, d * 2.35, 0.9, 0, 0.3, 1.6, 1.9, plan.pierre, 0.08)
		end
		boite(bac, 0, 0.16, 0, 5.2, 0.3, 2.6, nuance(plan.pierre, 0.8), 0.06)
		boite(vert, 0, 1.35, 0, 4.6, 0.3, 1.9, { 82, 60, 46 })
		local alea = hasard(plan.graine or 4)
		for k = 0, 4 do -- buis et fleurs en touffes
			local c = if k % 2 == 1 then { 250, 246, 240 } else plan.couleur
			local v = nuance({ 88, 140, 68 }, alea(0.82, 1.05))
			A.massif(vert, fleurs, -1.8 + k * 0.9, 1.6, alea(-0.25, 0.25), alea(0.68, 0.84), v, c, alea, k)
		end
		return { bac, vert, fleurs }
	end)

	ajouter("horloge", function() -- horloge de rue à deux cadrans
		local fer, blanc = chose("Metal", 0.1), chose(nil, 0.08)
		local V = { 34, 66, 56 }
		tourner(fer, 0, 0, {
			{ 0, 0.95 },
			{ 0.4, 0.9 },
			{ 0.7, 0.55 },
			{ 1.6, 0.42 },
			{ 1.8, 0.52 },
			{ 2, 0.3 },
			{ 8.6, 0.24 },
			{ 8.8, 0.42 },
			{ 9.1, 0.3 },
		}, V, 18, 2)
		for _, d in { -1, 1 } do
			tube(
				fer,
				{ { d * 0.2, 7.6, 0 }, { d * 1.1, 8, 0 }, { d * 1.2, 8.9, 0 }, { d * 0.7, 9.3, 0 } },
				0.1,
				V,
				7,
				4
			)
		end
		peau(fer, {
			{ 0, 10.5, -0.5, 1.35, 1.35 },
			{ 0, 10.5, -0.4, 1.5, 1.5 },
			{ 0, 10.5, 0.4, 1.5, 1.5 },
			{ 0, 10.5, 0.5, 1.35, 1.35 },
		}, { couleur = V, cotes = 32, pas = 1, bout = 0 })
		for _, d in { -1, 1 } do
			peau(
				blanc,
				{ { 0, 10.5, d * 0.5, 1.22, 1.22 }, { 0, 10.5, d * 0.56, 1.22, 1.22 } },
				{ couleur = { 250, 246, 232 }, cotes = 30, pas = 1, bout = 0 }
			)
			for h = 0, 11 do
				local a = h * pi / 6
				boule(fer, sin(a) * 1.02, 10.5 + cos(a) * 1.02, d * 0.58, 0.07, 0.07, 0.03, { 26, 26, 30 }, 6)
			end
			tube(fer, { { 0, 10.5, d * 0.6 }, { d * 0.5, 10.85, d * 0.6 } }, 0.055, { 26, 26, 30 }, 5, 1)
			tube(fer, { { 0, 10.5, d * 0.62 }, { -d * 0.16, 11.4, d * 0.62 } }, 0.04, { 26, 26, 30 }, 5, 1)
		end
		tourner(
			fer,
			0,
			0,
			{ { 11.9, 0.5 }, { 12.1, 0.3 }, { 12.5, 0.12 }, { 12.8, 0.16 }, { 13.1, 0.03 } },
			{ 206, 164, 88 },
			12,
			2
		)
		return { fer, blanc }
	end)

	return Chair
end
