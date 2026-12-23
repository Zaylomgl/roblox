--!native
--!optimize 2
--[[
	Fabrique d'objets : voitures, bateaux, mobilier, nids, rochers, tentes… en formes lisses, à la
	place des pièces simples. Même principe que Chair (créatures) : un plan d'une ligne, des membres.

	Module PUR. `require(Objets)(Chair)` ajoute ces genres à Chair ; Betes.client et les aperçus s'en
	servent sans savoir s'il s'agit d'un animal ou d'une chose.
	Un membre peut porter : matiere (nom du matériau Roblox), reflet, transparence.
	Repère : posé au sol à y = 0, devant vers -Z.
]]

return function(Chair)
	local U = Chair.outils
	local bruit, meler, nuance, lisse, membre, sommet, triangle, peau, boule =
		U.bruit, U.meler, U.nuance, U.lisse, U.membre, U.sommet, U.triangle, U.peau, U.boule
	local min, max, abs, sqrt, floor = math.min, math.max, math.abs, math.sqrt, math.floor
	local sin, cos, pi = math.sin, math.cos, math.pi
	local G = Chair.GENRES
	local tendre = peau
	-- Une forme couchée le long de X a besoin d'un autre repère latéral (voir Chair).
	function peau(m, points, o)
		if o.selonX == nil then
			local a, b = points[1], points[#points]
			o.selonX = abs(b[1] - a[1]) > 1.5 * max(abs(b[2] - a[2]), abs(b[3] - a[3]))
		end
		tendre(m, points, o)
	end
	local CHOSES = {} -- genres de cette fabrique : posés, sans respiration
	Chair.CHOSES = CHOSES

	local function chose(matiere: string?, reflet: number?, transparence: number?, nom: string?, pivot)
		local m = membre(nom or "objet", pivot or { 0, 0, 0 })
		m.matiere, m.reflet, m.transparence = matiere, reflet, transparence
		return m
	end

	local function ajouter(nom, f)
		CHOSES[nom] = true
		G[nom] = function(plan)
			local membres = {}
			for _, m in f(plan) do
				if m.nb > 0 then
					table.insert(membres, m)
				end
			end
			return membres
		end
	end

	-- Hasard répétable : le même objet a la même forme chez tous les joueurs.
	local function hasard(graine)
		local e = (floor(graine * 7919) + 17) % 2147483647
		return function(a: number?, b: number?)
			e = (e * 48271 + 11) % 2147483647
			local v = e / 2147483647
			return if a then a + (b :: number - a) * v else v
		end
	end

	local function vec(a, b)
		local x, y, z = b[1] - a[1], b[2] - a[2], b[3] - a[3]
		local l = max(1e-6, sqrt(x * x + y * y + z * z))
		return x / l, y / l, z / l, l
	end

	--[[
		Planche ou poutre de a vers b : largeur l (sur le côté), épaisseur e (vers `haut`), arêtes
		abattues de k. Les sommets sont partagés : la grande face domine et l'arête accroche la lumière.
	]]
	local function poutre(m, a, b, l, e, c, haut, k: number?)
		local tx, ty, tz, long = vec(a, b)
		local h = haut or (if abs(ty) > 0.95 then { 0, 0, 1 } else { 0, 1, 0 })
		-- côté = haut × direction, puis dessus redressé
		local cx, cy, cz = h[2] * tz - h[3] * ty, h[3] * tx - h[1] * tz, h[1] * ty - h[2] * tx
		local n = max(1e-6, sqrt(cx * cx + cy * cy + cz * cz))
		cx, cy, cz = cx / n, cy / n, cz / n
		local ux, uy, uz = ty * cz - tz * cy, tz * cx - tx * cz, tx * cy - ty * cx
		local ox, oy, oz = (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, (a[3] + b[3]) / 2
		local D = { l / 2, e / 2, long / 2 }
		if U.loin() then -- simple boîte à six faces
			if max(l, e) < 0.12 then
				return
			end
			for axe = 0, 2 do
				for _, g in { -1, 1 } do
					local v = {}
					for q = 0, 3 do
						local s = { 0, 0, 0 }
						s[axe + 1] = g
						s[(axe + 1) % 3 + 1] = if q == 0 or q == 3 then -1 else 1
						s[(axe + 2) % 3 + 1] = (if q < 2 then -1 else 1) * g
						local p, k2, w = s[1] * D[1], s[2] * D[2], s[3] * D[3]
						local x, y, z =
							ox + cx * p + ux * k2 + tx * w,
							oy + cy * p + uy * k2 + ty * w,
							oz + cz * p + uz * k2 + tz * w
						v[q] = sommet(m, x, y, z, if type(c) == "function" then c(w / long + 0.5, k2, x, y, z) else c)
					end
					triangle(m, v[0], v[1], v[2])
					triangle(m, v[0], v[2], v[3])
				end
			end
			return
		end
		local r = min(k or 0.06, D[1] * 0.6, D[2] * 0.6, D[3] * 0.6)
		local idx = {}
		for s = 0, 7 do
			local sx, sy, sz =
				if s % 2 == 0 then -1 else 1, if floor(s / 2) % 2 == 0 then -1 else 1, if s < 4 then -1 else 1
			idx[s] = {}
			for axe = 1, 3 do -- sur la face de cet axe
				local p = sx * (D[1] - (if axe == 1 then 0 else r))
				local q = sy * (D[2] - (if axe == 2 then 0 else r))
				local w = sz * (D[3] - (if axe == 3 then 0 else r))
				local x, y, z =
					ox + cx * p + ux * q + tx * w, oy + cy * p + uy * q + ty * w, oz + cz * p + uz * q + tz * w
				idx[s][axe] = sommet(m, x, y, z, if type(c) == "function" then c(w / long + 0.5, q, x, y, z) else c)
			end
		end
		local function face(A, B, C, Dd, nx, ny, nz) -- tourne la face vers l'extérieur
			local p = m.p
			local i, j, q = A * 3, B * 3, C * 3
			local x1, y1, z1 = p[j - 2] - p[i - 2], p[j - 1] - p[i - 1], p[j] - p[i]
			local x2, y2, z2 = p[q - 2] - p[i - 2], p[q - 1] - p[i - 1], p[q] - p[i]
			local dehors = (y1 * z2 - z1 * y2) * nx + (z1 * x2 - x1 * z2) * ny + (x1 * y2 - y1 * x2) * nz
			if dehors < 0 then
				B, C, Dd = if Dd then Dd else C, if Dd then C else B, if Dd then B else nil
			end
			triangle(m, A, B, C)
			if Dd then
				triangle(m, A, C, Dd)
			end
		end
		local function dir(x, y, z)
			return cx * x + ux * y + tx * z, cy * x + uy * y + ty * z, cz * x + uz * y + tz * z
		end
		for _, g in { -1, 1 } do
			local s = if g < 0 then 0 else 1
			-- grandes faces
			face(idx[s][1], idx[s + 2][1], idx[s + 6][1], idx[s + 4][1], dir(g, 0, 0))
			face(idx[s * 2][2], idx[s * 2 + 1][2], idx[s * 2 + 5][2], idx[s * 2 + 4][2], dir(0, g, 0))
			face(idx[s * 4][3], idx[s * 4 + 1][3], idx[s * 4 + 3][3], idx[s * 4 + 2][3], dir(0, 0, g))
			for _, g2 in { -1, 1 } do
				local s2 = if g2 < 0 then 0 else 1
				-- arêtes : le long de z, de y, de x
				local q = s + s2 * 2
				face(idx[q][1], idx[q][2], idx[q + 4][2], idx[q + 4][1], dir(g, g2, 0))
				q = s + s2 * 4
				face(idx[q][1], idx[q][3], idx[q + 2][3], idx[q + 2][1], dir(g, 0, g2))
				q = s * 2 + s2 * 4
				face(idx[q][2], idx[q][3], idx[q + 1][3], idx[q + 1][2], dir(0, g, g2))
				for _, g3 in { -1, 1 } do
					q = s + s2 * 2 + (if g3 < 0 then 0 else 4)
					face(idx[q][1], idx[q][2], idx[q][3], nil, dir(g, g2, g3))
				end
			end
		end
	end

	-- Boîte droite aux arêtes douces.
	local function boite(m, x, y, z, lx, ly, lz, c, k: number?)
		poutre(m, { x, y, z - lz / 2 }, { x, y, z + lz / 2 }, lx, ly, c, nil, k)
	end

	-- Forme tournée autour d'un axe vertical : profil { { y, rayon }… }.
	local function tourner(m, x, z, profil, c, cotes: number?, pas: number?, options)
		local pts = {}
		for _, q in profil do
			table.insert(pts, { x, q[1], z, q[2], q[2] })
		end
		local o = options or {}
		peau(
			m,
			pts,
			{ couleur = c, cotes = cotes or 16, pas = pas or 1, bout = o.bout or 0, carre = o.carre, net = o.net }
		)
	end

	-- Tube suivant des points { x, y, z, rayon? }.
	local function tube(m, points, r, c, cotes: number?, pas: number?)
		local pts = {}
		for _, q in points do
			table.insert(pts, { q[1], q[2], q[3], q[4] or r, q[4] or r })
		end
		local a, b = points[1], points[#points]
		peau(m, pts, {
			couleur = c,
			cotes = cotes or 8,
			pas = pas or 2,
			bout = 0.3,
			selonX = abs(b[1] - a[1]) > max(abs(b[2] - a[2]), abs(b[3] - a[3])),
		})
	end

	-- Anneau autour d'un axe horizontal X (roue) ou vertical Y : grand rayon R, petit rayon r.
	local function anneau(m, x, y, z, R, r, c, axe, n: number?, plat: number?)
		local N, K = n or 20, if r < 0.08 then 5 else 8 -- un fil de quelques centimètres : cinq côtés suffisent
		if U.loin() then
			if r < 0.05 then
				return
			end
			N, K = max(6, floor(N / 2)), 4
		end
		local debut = m.nb + 1
		for i = 0, N - 1 do
			local a = i / N * 2 * pi
			for j = 0, K - 1 do
				local b = j / K * 2 * pi
				local d, w = R + cos(b) * r, sin(b) * r * (plat or 1)
				local p1, p2 = cos(a) * d, sin(a) * d
				if axe == "x" then
					sommet(m, x + w, y + p1, z + p2, c)
				elseif axe == "z" then
					sommet(m, x + p1, y + p2, z + w, c)
				else
					sommet(m, x + p2, y + w, z + p1, c)
				end
			end
		end
		for i = 0, N - 1 do
			for j = 0, K - 1 do
				local i2, j2 = (i + 1) % N, (j + 1) % K
				local A, B = debut + i * K + j, debut + i2 * K + j
				local C, D = debut + i2 * K + j2, debut + i * K + j2
				triangle(m, A, B, C)
				triangle(m, A, C, D)
			end
		end
	end

	-- Chaîne le long de ou(t), t de 0 à 1 : maillons allongés, un sur deux tourné d'un quart de tour. De loin, un fil.
	local function chaine(m, ou, long, r, c)
		if U.loin() then
			local fil = {}
			for k = 0, 8 do
				local x, y, z = ou(k / 8)
				table.insert(fil, { x, y, z })
			end
			tube(m, fil, max(0.075, r), c, 4, 1)
			return
		end
		local pas = r * 5.4
		local nb = max(2, floor(long / pas + 0.5))
		for k = 0, nb - 1 do
			local x1, y1, z1 = ou(k / nb)
			local x2, y2, z2 = ou((k + 1) / nb)
			local tx, ty, tz = x2 - x1, y2 - y1, z2 - z1
			local l = max(1e-6, sqrt(tx * tx + ty * ty + tz * tz))
			tx, ty, tz = tx / l, ty / l, tz / l
			local ax, ay, az = 0, tz, -ty
			if abs(tx) > 0.8 then
				ax, ay, az = -tz, 0, tx
			end
			local n = sqrt(ax * ax + ay * ay + az * az)
			ax, ay, az = ax / n, ay / n, az / n
			local bx, by, bz = ty * az - tz * ay, tz * ax - tx * az, tx * ay - ty * ax
			if k % 2 == 1 then
				ax, ay, az, bx, by, bz = bx, by, bz, -ax, -ay, -az
			end
			local demi, cote = l / 2 + r * 1.1, r * 2.2
			local debut, N, K = m.nb + 1, 10, 5
			for i = 0, N - 1 do
				local a = i / N * 2 * pi
				local ca, sa = cos(a), sin(a)
				for j = 0, K - 1 do
					local b = j / K * 2 * pi
					local d, w = cos(b) * r, sin(b) * r
					local p, q = ca * (demi + d), sa * (cote + d)
					sommet(
						m,
						(x1 + x2) / 2 + tx * p + ax * q + bx * w,
						(y1 + y2) / 2 + ty * p + ay * q + by * w,
						(z1 + z2) / 2 + tz * p + az * q + bz * w,
						nuance(c, 0.92 + 0.14 * (k % 2))
					)
				end
			end
			for i = 0, N - 1 do
				for j = 0, K - 1 do
					local i2, j2 = (i + 1) % N, (j + 1) % K
					local p, q = debut + i * K + j, debut + i2 * K + j
					local p2, q2 = debut + i * K + j2, debut + i2 * K + j2
					triangle(m, p, q, q2)
					triangle(m, p, q2, p2)
				end
			end
		end
	end

	-- Toile : f(u, v) → x, y, z ; deux faces écartées de `ep`, bords fermés.
	-- net = { a, b } : motif net de a × b carreaux, la couleur est prise au milieu de chaque maille
	local function nappe(m, nu, nv, ep, c, f, net)
		if U.loin() then
			nu, nv = max(2, math.ceil(nu / 2)), max(2, math.ceil(nv / 2))
		end
		if net then
			nu, nv = max(1, floor(nu / net[1] + 0.5)) * net[1], max(1, floor(nv / net[2] + 0.5)) * net[2]
		end
		local P = {}
		for i = 0, nu do
			P[i] = {}
			for j = 0, nv do
				P[i][j] = { f(i / nu, j / nv) }
			end
		end
		local function normale(i, j)
			local a, b = P[min(nu, i + 1)][j], P[max(0, i - 1)][j]
			local d, e = P[i][min(nv, j + 1)], P[i][max(0, j - 1)]
			local x1, y1, z1 = a[1] - b[1], a[2] - b[2], a[3] - b[3]
			local x2, y2, z2 = d[1] - e[1], d[2] - e[2], d[3] - e[3]
			local x, y, z = y1 * z2 - z1 * y2, z1 * x2 - x1 * z2, x1 * y2 - y1 * x2
			local l = max(1e-6, sqrt(x * x + y * y + z * z))
			return x / l, y / l, z / l
		end
		local faces = {}
		for cote = 1, 2 do
			local S = {}
			for i = 0, nu do
				S[i] = {}
				for j = 0, nv do
					local q = P[i][j]
					local x, y, z = normale(i, j)
					local e = (if cote == 1 then 0.5 else -0.5) * ep
					local teinte = if type(c) == "function" then c(i / nu, j / nv, q[1], q[2], q[3]) else c
					S[i][j] = sommet(
						m,
						q[1] + x * e,
						q[2] + y * e,
						q[3] + z * e,
						if cote == 2 then nuance(teinte, 0.82) else teinte
					)
				end
			end
			faces[cote] = S
			for i = 0, nu - 1 do
				for j = 0, nv - 1 do
					local A, B, C, D = S[i][j], S[i + 1][j], S[i + 1][j + 1], S[i][j + 1]
					if net then
						local t = c((i + 0.5) / nu, (j + 0.5) / nv)
						t = if cote == 2 then nuance(t, 0.82) else t
						A, B, C, D = U.teindre(m, A, t), U.teindre(m, B, t), U.teindre(m, C, t), U.teindre(m, D, t)
					end
					if cote == 1 then
						triangle(m, A, B, C)
						triangle(m, A, C, D)
					else
						triangle(m, A, C, B)
						triangle(m, A, D, C)
					end
				end
			end
		end
		local function bord(a1, b1, a2, b2)
			triangle(m, a1, a2, b2)
			triangle(m, a1, b2, b1)
		end
		local E, V = faces[1], faces[2]
		for i = 0, nu - 1 do
			bord(E[i][0], E[i + 1][0], V[i][0], V[i + 1][0])
			bord(E[i + 1][nv], E[i][nv], V[i + 1][nv], V[i][nv])
		end
		for j = 0, nv - 1 do
			bord(E[0][j + 1], E[0][j], V[0][j + 1], V[0][j])
			bord(E[nu][j], E[nu][j + 1], V[nu][j], V[nu][j + 1])
		end
	end

	-- Arêtes vives : chaque triangle reçoit ses propres sommets (cristaux, roche taillée).
	local function vif(m, teinter)
		local r = membre(m.nom, m.pivot)
		r.matiere, r.reflet, r.transparence = m.matiere, m.reflet, m.transparence
		for k = 1, #m.t, 3 do
			local ids = {}
			local g = if teinter then teinter(k) else 1
			for q = 0, 2 do
				local i = m.t[k + q] * 3
				ids[q] = sommet(r, m.p[i - 2], m.p[i - 1], m.p[i], {
					m.c[i - 2] * 255 * g,
					m.c[i - 1] * 255 * g,
					m.c[i] * 255 * g,
				})
			end
			triangle(r, ids[0], ids[1], ids[2])
		end
		return r
	end

	-- Déplace les sommets ajoutés depuis `debut` : tourne autour de Y puis avance.
	local function deplacer(m, debut, x, y, z, cap)
		local c, s = cos(cap or 0), sin(cap or 0)
		for k = debut * 3 + 1, m.nb * 3, 3 do
			local a, b = m.p[k], m.p[k + 2]
			m.p[k], m.p[k + 1], m.p[k + 2] = a * c + b * s + x, m.p[k + 1] + y, b * c - a * s + z
			a, b = m.n[k], m.n[k + 2]
			m.n[k], m.n[k + 2] = a * c + b * s, b * c - a * s
		end
	end

	local function veine(c, g: number?) -- bois : fil allongé, nœuds légers
		local e = g or 0
		return function(s, _, x, y, z)
			return nuance(c, 0.86 + 0.22 * bruit(x * 2.3 + e, y * 2.3, z * 0.5 + e) + 0.06 * sin(s * 31 + e))
		end
	end

	local FER, CHROME, NOIR, LAITON = { 46, 47, 52 }, { 196, 199, 206 }, { 24, 24, 27 }, { 206, 164, 88 }

	----------------------------------------------------------------------------
	-- Voiture : cabriolet du joueur, ou berline de la circulation (toit = 1)
	----------------------------------------------------------------------------

	ajouter("voiture", function(plan)
		local c = plan.couleur
		local caisse, metal = chose(nil, 0.16), chose("Metal", 0.25)
		local sombre, verre = chose(nil), chose("Glass", 0.25, 0.35)
		local cuir, lampes = chose("Leather"), chose("Neon")
		-- { z, bas, haut, demi-largeur } : le nez plonge, l'habitacle est creusé, la malle retombe
		local coupe = if plan.toit
			then {
				{ -6, 1.35, 2.05, 2.1 },
				{ -5.8, 1.1, 2.5, 2.5 },
				{ -5, 0.98, 2.86, 2.82 },
				{ -3.4, 0.92, 3.08, 2.95 },
				{ -1.8, 0.92, 3.26, 3 },
				{ 0.4, 0.92, 3.36, 3.02 },
				{ 2.6, 0.92, 3.34, 3 },
				{ 4.4, 0.98, 3.2, 2.9 },
				{ 5.7, 1.1, 2.95, 2.66 },
				{ 6.05, 1.35, 2.5, 2.3 },
			}
			else {
				{ -6, 1.35, 2.05, 2.05 },
				{ -5.8, 1.1, 2.5, 2.45 },
				{ -5, 0.98, 2.9, 2.8 },
				{ -3.6, 0.92, 3.16, 2.95 },
				{ -2.25, 0.92, 3.3, 3 },
				{ -2.05, 0.92, 2.72, 2.98 },
				{ 0.2, 0.92, 2.66, 2.98 },
				{ 2.3, 0.92, 2.72, 2.98 },
				{ 2.6, 0.92, 3.34, 3 },
				{ 4.2, 0.98, 3.24, 2.9 },
				{ 5.6, 1.1, 2.9, 2.66 },
				{ 6, 1.35, 2.4, 2.25 },
			}
		local pts = {}
		for _, q in coupe do
			table.insert(pts, { 0, (q[2] + q[3]) / 2, q[1], q[4], (q[3] - q[2]) / 2 })
		end
		peau(caisse, pts, {
			couleur = function(_, u, _, y)
				return if y < 1.12 then NOIR else nuance(c, 0.94 + 0.1 * u)
			end,
			cotes = 32,
			pas = 2,
			carre = 2.4,
			bout = 0.12,
		})
		for _, d in { -1, 1 } do
			if not plan.toit then -- portières : elles relient le capot à la malle
				peau(caisse, {
					{ d * 2.78, 2.7, -2.5, 0.2, 0.55 },
					{ d * 2.84, 2.76, -1.4, 0.2, 0.6 },
					{ d * 2.86, 2.74, 0.4, 0.2, 0.56 },
					{ d * 2.84, 2.78, 2, 0.2, 0.6 },
					{ d * 2.78, 2.8, 2.9, 0.2, 0.55 },
				}, { couleur = c, cotes = 14, pas = 3, carre = 1.6 })
			end
			for _, z in { -3.95, 3.95 } do -- ailes galbées : un arc au-dessus de chaque roue
				local arc = {}
				for k = 0, 8 do
					local a = -0.35 + k / 8 * (pi + 0.7)
					table.insert(arc, { d * 2.86, 1.36 + sin(a) * 1.52, z - cos(a) * 1.52, 0.32, 0.17 })
				end
				peau(caisse, arc, { couleur = nuance(c, 1.03), cotes = 9, pas = 1 })
				boule(sombre, d * 2.72, 1.4, z, 0.34, 1.5, 1.5, { 12, 12, 13 }, 11) -- passage de roue
			end
			-- lignes de caisse : joints de portière, poignée, bas de caisse, rétroviseur
			for _, z in { -2.05, 2.1 } do
				boite(sombre, d * 3.03, 2.1, z, 0.05, 1.7, 0.06, NOIR, 0.01)
			end
			tube(metal, { { d * 3.07, 2.62, 1.2 }, { d * 3.17, 2.64, 1.5 }, { d * 3.07, 2.62, 1.8 } }, 0.055, CHROME, 6)
			tube(metal, { { d * 2.96, 1.02, -2.3 }, { d * 3.02, 1, 0 }, { d * 2.96, 1.02, 2.3 } }, 0.12, CHROME, 8)
			tube(metal, { { d * 2.8, 3.25, -1.9 }, { d * 3.15, 3.5, -1.95 } }, 0.06, CHROME, 6)
			boule(caisse, d * 3.32, 3.58, -1.95, 0.3, 0.2, 0.2, c, 12)
			-- phares ronds sertis, feux arrière
			boule(metal, d * 1.86, 2.2, -5.78, 0.52, 0.5, 0.34, CHROME, 13)
			boule(lampes, d * 1.86, 2.2, -5.94, 0.42, 0.4, 0.3, { 255, 246, 218 }, 11)
			boule(metal, d * 1.7, 2.25, 6.12, 0.6, 0.36, 0.3, CHROME, 11)
			boule(lampes, d * 1.7, 2.25, 6.26, 0.52, 0.29, 0.28, { 226, 30, 30 }, 11)
			boule(lampes, d * 2.35, 1.78, -5.42, 0.2, 0.11, 0.24, { 255, 168, 60 }, 10)
			-- échappement
			tube(metal, { { d * 1.4, 0.95, 5.4 }, { d * 1.4, 0.94, 6.2 } }, 0.15, CHROME, 10, 1)
		end
		-- calandre bordée de chrome, pare-chocs cintrés, plaques
		boule(sombre, 0, 1.95, -5.84, 1.05, 0.4, 0.26, { 14, 14, 16 }, 14)
		for k = -3, 3 do
			tube(
				metal,
				{ { k * 0.27, 1.66, -6.04 }, { k * 0.27, 1.96, -6.12 }, { k * 0.27, 2.24, -6.04 } },
				0.035,
				CHROME,
				5
			)
		end
		for _, e in { -1, 1 } do
			local z = if e < 0 then -6.06 else 6.1
			peau(metal, {
				{ -2.75, 1.36, z - e * 0.75, 0.16, 0.2 },
				{ -2.3, 1.36, z - e * 0.2, 0.18, 0.22 },
				{ 0, 1.36, z + e * 0.14, 0.18, 0.22 },
				{ 2.3, 1.36, z - e * 0.2, 0.18, 0.22 },
				{ 2.75, 1.36, z - e * 0.75, 0.16, 0.2 },
			}, { couleur = CHROME, cotes = 10, pas = 3, selonX = true })
			boite(sombre, 0, 1.4, z + e * 0.34, 1.5, 0.4, 0.05, { 238, 236, 226 }, 0.02)
		end
		if plan.toit then
			-- vitres d'un seul tenant, puis pavillon et montants
			local function serre(m, k, bas, haut, couleur, larg)
				peau(m, {
					{ 0, bas + 0.1, -2.5 * k, larg * 0.95, 0.1 },
					{ 0, (bas + haut) / 2 - 0.25, -1.75 * k, larg, (haut - bas) / 2 - 0.2 },
					{ 0, (bas + haut) / 2, -0.7 * k, larg * 0.97, (haut - bas) / 2 },
					{ 0, (bas + haut) / 2, 1.8 * k, larg * 0.97, (haut - bas) / 2 },
					{ 0, (bas + haut) / 2 - 0.2, 3.1 * k, larg, (haut - bas) / 2 - 0.2 },
					{ 0, bas + 0.1, 4.1 * k, larg * 0.95, 0.1 },
				}, { couleur = couleur, cotes = 24, pas = 3, carre = 1.7, bout = 0 })
			end
			serre(verre, 1, 3, 5.05, { 52, 66, 76 }, 2.52)
			peau(caisse, {
				{ 0, 4.93, -1.15, 1.95, 0.08 },
				{ 0, 5.05, -0.5, 2.1, 0.12 },
				{ 0, 5.1, 0.7, 2.14, 0.12 },
				{ 0, 5.04, 2, 2.08, 0.12 },
				{ 0, 4.9, 2.7, 1.9, 0.08 },
			}, { couleur = c, cotes = 20, pas = 3, carre = 1.8 })
			for _, d in { -1, 1 } do
				tube(
					caisse,
					{ { d * 2.36, 3.25, -2.2 }, { d * 2.28, 4.2, -1.55 }, { d * 1.98, 4.96, -0.95 } },
					0.11,
					c,
					8,
					3
				)
				tube(caisse, { { d * 2.5, 3.3, 0.75 }, { d * 2.44, 4.2, 0.75 }, { d * 2.05, 5, 0.75 } }, 0.12, c, 8, 3)
				tube(
					caisse,
					{ { d * 2.38, 3.3, 3.55 }, { d * 2.3, 4.2, 2.95 }, { d * 1.95, 4.94, 2.4 } },
					0.16,
					c,
					8,
					3
				)
			end
		else
			-- pare-brise incliné et son cadre
			nappe(verre, 8, 3, 0.07, { 172, 204, 216 }, function(u, v)
				local x = (u - 0.5) * 2
				return x * (2.42 - v * 0.22), 3.2 + v * 1.5, -2.2 + v * 0.85 + x * x * 0.28
			end)
			local cadre = {}
			for k = 0, 10 do
				local x = (k / 10 - 0.5) * 2
				table.insert(cadre, { x * 2.2, 4.72 - x * x * 0.03, -1.34 + x * x * 0.28 })
			end
			tube(metal, cadre, 0.07, CHROME, 8, 1)
			for _, d in { -1, 1 } do
				tube(metal, { { d * 2.45, 3.1, -1.98 }, { d * 2.2, 4.72, -1.06 } }, 0.08, CHROME, 8, 1)
			end
			-- habitacle : planche de bord, volant, sièges capitonnés
			peau(cuir, {
				{ -2.5, 3.08, -1.75, 0.42, 0.3 },
				{ 0, 3.16, -1.72, 0.46, 0.34 },
				{ 2.5, 3.08, -1.75, 0.42, 0.3 },
			}, { couleur = { 40, 34, 32 }, cotes = 12, pas = 3, selonX = true })
			local debut = sombre.nb
			anneau(sombre, 0, 0, 0, 0.62, 0.075, { 34, 30, 28 }, "y", 20)
			for k = 0, 2 do
				local a = k * 2 * pi / 3
				tube(sombre, { { 0, 0, 0 }, { sin(a) * 0.6, 0, cos(a) * 0.6 } }, 0.05, CHROME, 5, 1)
			end
			for k = debut * 3 + 1, sombre.nb * 3, 3 do -- incliné vers le conducteur
				local y, z = sombre.p[k + 1], sombre.p[k + 2]
				sombre.p[k], sombre.p[k + 1], sombre.p[k + 2] =
					sombre.p[k] - 1.35, y * 0.5 - z * 0.87 + 3.72, y * 0.87 + z * 0.5 - 1.05
				y, z = sombre.n[k + 1], sombre.n[k + 2]
				sombre.n[k + 1], sombre.n[k + 2] = y * 0.5 - z * 0.87, y * 0.87 + z * 0.5
			end
			local peauSiege = plan.siege or { 128, 82, 56 }
			local function couture(_, _, x)
				return nuance(peauSiege, 0.78 + 0.3 * abs(sin(x * 7)))
			end
			for _, x in { -1.35, 1.35 } do
				peau(cuir, {
					{ x, 3.02, -0.55, 0.85, 0.24 },
					{ x, 3.1, 0.3, 0.95, 0.32 },
					{ x, 3.05, 1.3, 0.9, 0.3 },
				}, { couleur = couture, cotes = 16, pas = 2, carre = 1.7 })
				peau(cuir, {
					{ x, 3.1, 1.35, 0.85, 0.28 },
					{ x, 4, 1.55, 0.95, 0.28 },
					{ x, 4.8, 1.82, 0.82, 0.24 },
					{ x, 5.05, 1.9, 0.5, 0.2 },
				}, { couleur = couture, cotes = 16, pas = 2, carre = 1.7 })
				boule(cuir, x, 5.38, 1.94, 0.45, 0.27, 0.2, peauSiege, 10)
			end
		end
		local membres = { caisse, metal, sombre, verre, cuir, lampes }
		for _, d in { -1, 1 } do
			for _, z in { -3.95, 3.95 } do
				local roue = chose(nil, 0, 0, "roue", { d * 2.85, 1.35, z })
				local x = d * 2.85
				peau(roue, { -- pneu, avec ses flancs
					{ x - 0.36, 1.35, z, 1.18, 1.18 },
					{ x - 0.3, 1.35, z, 1.32, 1.32 },
					{ x + 0.3, 1.35, z, 1.32, 1.32 },
					{ x + 0.36, 1.35, z, 1.18, 1.18 },
				}, { couleur = { 30, 30, 32 }, cotes = 26, pas = 1, bout = 0 })
				table.insert(membres, roue)
				local e = x + d * 0.37
				if U.loin() then -- de loin : un disque clair suffit
					peau(roue, {
						{ e - 0.03, 1.35, z, 0.8, 0.8 },
						{ e + 0.03 * d, 1.35, z, 0.8, 0.8 },
					}, { couleur = { 126, 128, 134 }, cotes = 20, pas = 1, bout = 0 })
					continue
				end
				anneau(roue, e, 1.35, z, 0.8, 0.09, CHROME, "x", 24)
				peau(roue, {
					{ e - 0.03, 1.35, z, 0.78, 0.78 },
					{ e + 0.03 * d, 1.35, z, 0.78, 0.78 },
				}, { couleur = { 70, 72, 78 }, cotes = 20, pas = 1, bout = 0 })
				for k = 0, 9 do
					local a = k * pi / 5
					tube(roue, {
						{ e + d * 0.1, 1.35 + cos(a) * 0.2, z + sin(a) * 0.2 },
						{ e + d * 0.05, 1.35 + cos(a) * 0.76, z + sin(a) * 0.76 },
					}, 0.06, CHROME, 5, 1)
				end
				boule(roue, e + d * 0.08, 1.35, z, 0.14, 0.24, 0.24, CHROME, 12)
			end
		end
		return membres
	end)

	----------------------------------------------------------------------------
	-- Sur l'eau et dans les airs
	----------------------------------------------------------------------------

	-- Coque à clins : des bordés qui se chevauchent, de la quille au plat-bord.
	local function coque(m, L, l, h, c, options)
		local o = options or {}
		local rangs, nb = o.rangs or 6, o.nb or 14
		local alea = o.alea
		local function forme(t, g) -- t : 0 proue … 1 poupe ; g : 0 quille … 1 bord
			local large = l * (if t < 0.45 then sin((t / 0.45) * pi / 2) ^ 0.75 else 1 - 0.28 * ((t - 0.45) / 0.55) ^ 2)
			local tonture = h * (1 + 0.32 * (1 - t / 0.45) ^ 2 * (if t < 0.45 then 1 else 0) + 0.1 * max(0, t - 0.6))
			local x = large * sin(g * pi / 2) ^ 0.7
			local releve = if t < 0.3 then (1 - t / 0.3) ^ 2 * h * 0.35 else 0
			return x, releve + (tonture - releve) * g ^ 1.5, -L / 2 + L * t
		end
		for _, d in { -1, 1 } do
			for r = 0, rangs - 1 do
				local teinte = nuance(c, 0.9 + 0.2 * ((r * 5 + (if d > 0 then 2 else 0)) % 4) / 3)
				local a, b = 0, 1
				local morceaux = if alea then {} else { { 0, 1 } }
				if alea then -- épave : bordés arrachés par endroits
					while a < 1 do
						b = min(1, a + alea(0.12, 0.3))
						if alea() > 0.2 + 0.4 * (r / rangs) then
							table.insert(morceaux, { a, b })
						end
						a = b
					end
				end
				for _, q in morceaux do
					local n = max(2, floor(nb * (q[2] - q[1]) + 0.5))
					nappe(m, n, 1, 0.1 * (o.ep or 1), function(u)
						return nuance(teinte, 0.88 + 0.24 * bruit(u * 9, r * 3.7, d))
					end, function(u, v)
						local t = q[1] + (q[2] - q[1]) * u
						local x, y, z = forme(t, (r + (if d > 0 then 1 - v else v) * 1.14) / rangs)
						local f = (if d > 0 then 1 - v else v)
						return d * (x + (1 - f) * 0.07 * (o.ep or 1)), y, z
					end)
				end
			end
		end
		return forme
	end

	ajouter("barque", function(plan)
		local c = plan.couleur
		local m = chose("Wood")
		local L, l, h = 11, 1.95, 2.1
		local forme = coque(m, L, l, h, c, { nb = 16 })
		local function largeur(z, haut) -- demi-largeur intérieure à cette hauteur
			local t = (z + L / 2) / L
			local bas, sommet_ = 0, 1
			for _ = 1, 12 do
				local g = (bas + sommet_) / 2
				local _, y = forme(t, g)
				if y < haut then
					bas = g
				else
					sommet_ = g
				end
			end
			return (forme(t, bas))
		end
		for _, d in { -1, 1 } do -- plat-bord
			local bord = {}
			for k = 0, 10 do
				local x, y, z = forme(k / 10, 1)
				table.insert(bord, { d * max(0.05, x), y + 0.05, z })
			end
			tube(m, bord, 0.11, nuance(c, 0.62), 7, 2)
		end
		tube(m, {
			{ 0, 0.12, 5.4 },
			{ 0, 0.05, 0 },
			{ 0, 0.12, -3.4 },
			{ 0, 0.62, -5.15 },
			{ 0, 1.5, -5.55 },
			{ 0, 3, -5.8 },
		}, 0.15, nuance(c, 0.6), 8, 4)
		nappe(m, 6, 4, 0.12, c, function(u, v) -- tableau arrière
			local x = forme(1, max(0.02, 1 - v))
			local _, y = forme(1, 1 - v)
			return (u - 0.5) * 2 * x, y, L / 2
		end)
		-- plancher d'un bord à l'autre, au-dessus de la flottaison : l'eau du dehors ne se voit pas dedans
		nappe(m, 12, 9, 0.08, function(_, v)
			return nuance(c, 0.8 + 0.09 * (floor(v * 9) % 3))
		end, function(u, v)
			local z = -L / 2 + 0.25 + (L - 0.3) * u
			return (0.5 - v) * 2 * largeur(z, 0.88), 0.88, z
		end)
		for k = 1, 7 do
			local t = 0.16 + k * 0.105
			local couple = {}
			for q = -5, 5 do
				local x, y, z = forme(t, abs(q) / 5)
				table.insert(couple, { (if q < 0 then -1 else 1) * x * 0.95, y + 0.06, z })
			end
			tube(m, couple, 0.07, nuance(c, 0.7), 5, 1)
		end
		for _, z in { -2.3, 0.9, 3.6 } do -- bancs de nage
			boite(m, 0, 1.62, z, largeur(z, 1.62) * 2, 0.14, 0.95, nuance(c, 1.12))
		end
		if plan.rames then
			for _, d in { -1, 1 } do
				tube(
					m,
					{ { d * 0.9, 2.5, -0.3 }, { d * 1.95, 2.2, 0.1 }, { d * 5, 0.5, 1.3 } },
					0.09,
					nuance(c, 1.2),
					7,
					2
				)
				peau(m, {
					{ d * 4.8, 0.6, 1.24, 0.12, 0.09 },
					{ d * 5.5, 0.22, 1.5, 0.05, 0.36 },
					{ d * 6.3, -0.22, 1.8, 0.04, 0.34 },
				}, { couleur = nuance(c, 1.25), cotes = 10, pas = 3 })
			end
		end
		return { m }
	end)

	ajouter("voilier", function(plan)
		local c = plan.couleur
		local bois, toile = chose("Wood"), chose("Carpet")
		local forme = coque(bois, 26, 3.4, 3.4, c, { rangs = 7, nb = 20, ep = 1.6 })
		nappe(bois, 16, 6, 0.2, function(_, v) -- pont : lames claires
			return nuance({ 206, 172, 128 }, 0.88 + 0.2 * ((v * 13) % 1))
		end, function(u, v)
			local x, y, z = forme(0.04 + u * 0.96, 0.82)
			return (0.5 - v) * 2 * x, y, z
		end)
		nappe(bois, 6, 4, 0.2, nuance(c, 1.1), function(u, v)
			local x, y = forme(1, max(0.02, 1 - v))
			return (u - 0.5) * 2 * x, y, 13
		end)
		for _, d in { -1, 1 } do
			local bord = {}
			for k = 0, 12 do
				local x, y, z = forme(k / 12, 1)
				table.insert(bord, { d * max(0.05, x), y + 0.1, z })
			end
			tube(bois, bord, 0.17, { 236, 228, 210 }, 8, 2)
		end
		peau(bois, { -- roof
			{ 0, 3.3, 0.5, 1.5, 0.6 },
			{ 0, 3.5, 3, 1.7, 0.95 },
			{ 0, 3.4, 6, 1.6, 0.85 },
		}, { couleur = { 238, 232, 218 }, cotes = 18, pas = 3, carre = 2 })
		tube(bois, { { 0, 2.6, -2 }, { 0, 16, -2 }, { 0, 29, -1.8, 0.14 } }, 0.28, { 178, 134, 88 }, 10, 3)
		tube(bois, { { 0, 5.2, -1.8 }, { 0.5, 5.1, 9.4, 0.12 } }, 0.18, { 178, 134, 88 }, 8, 2)
		tube(bois, { { 0, 3.6, -12 }, { 0, 4.8, -17, 0.1 } }, 0.2, { 178, 134, 88 }, 8, 2)
		local bande = plan.accent or { 200, 80, 60 }
		nappe(toile, 10, 16, 0.08, function(_, v) -- grand-voile gonflée, ses lés et ses deux bandes
			local k = v * 16
			return if k > 3 and k < 5 then bande else nuance({ 246, 242, 230 }, 0.94 + 0.06 * ((k * 0.5) % 1))
		end, function(u, v)
			local large = (1 - v) ^ 0.85 * 10.6 + 0.25
			return 0.1 + sin(u * pi) * 2.1 * (1 - v * 0.7), 5.5 + v * 22.4, -1.6 + u * large
		end, { 1, 16 })
		nappe(toile, 8, 12, 0.08, { 240, 236, 224 }, function(u, v) -- foc
			local z1, y1 = -16.6 + v * 14.4, 4.9 + v * 20
			local large = (1 - v) * 12 + 0.2
			return sin(u * pi) * 1.9 * (1 - v * 0.6), y1 - u * (1 - v) * 0.4, z1 + u * large * (1 - v * 0.35)
		end)
		for _, d in { -1, 1 } do
			tube(bois, { { d * 3.1, 3.4, -0.6 }, { 0, 27, -1.8 } }, 0.05, { 60, 58, 60 }, 5, 1)
		end
		return { bois, toile }
	end)

	-- Barque de pêche à cabine, au mouillage : coque peinte, filets, bouées, mât de charge et lanterne.
	ajouter("pointu", function(plan)
		local c, bande, alea = plan.couleur, plan.accent, hasard(plan.graine or 1)
		local bois, peinture = chose("Wood"), chose("WoodPlanks")
		local verre, mailles, lampe = chose("Glass", 0.2), chose("Fabric"), chose("Neon")
		local blanc, mat = { 244, 240, 228 }, { 168, 126, 84 }
		local L, loin = 17, U.loin()
		local forme =
			coque(peinture, L, 2.9, 3, c, { rangs = if loin then 2 else 5, nb = if loin then 8 else 14, ep = 1.4 })
		nappe(bois, 14, 7, 0.16, function(_, v) -- pont : lames claires, en retrait du bord
			return nuance({ 198, 160, 114 }, 0.86 + 0.2 * ((v * 11) % 1))
		end, function(u, v)
			local x, y, z = forme(0.05 + u * 0.95, 0.72)
			return (0.5 - v) * 2 * x, min(y, 2.2), z
		end)
		nappe(peinture, 6, 4, 0.16, nuance(c, 1.06), function(u, v) -- tableau arrière
			local x, y = forme(1, max(0.02, 1 - v))
			return (u - 0.5) * 2 * x, y, L / 2
		end)
		local n = if loin then 4 else 8
		for _, d in { -1, 1 } do -- plat-bord, puis liston de couleur au-dessous
			local bord, liston = {}, {}
			for k = 0, n do
				local x, y, z = forme(k / n, 1)
				table.insert(bord, { d * max(0.05, x), y + 0.08, z })
				x, y, z = forme(k / n, 0.84)
				table.insert(liston, { d * (max(0.05, x) + 0.1), y, z })
			end
			tube(bois, bord, 0.17, blanc, 6, 2)
			tube(bois, liston, 0.15, bande, 6, 2)
		end
		tube(
			bois,
			{ { 0, 0.3, 4 }, { 0, 0.3, -5 }, { 0, 1.3, -8.2 }, { 0, 3.4, -8.7 }, { 0, 5.1, -8.9 } },
			0.22,
			mat,
			8,
			3
		)
		-- cabine : murs blancs, hublots sur trois côtés, toit débordant
		boite(peinture, 0, 3.7, 0.6, 3, 3.2, 3.8, blanc, 0.08)
		boite(peinture, 0, 5.42, 0.4, 3.8, 0.28, 5, bande, 0.1)
		for _, d in { -1, 1 } do
			boite(verre, d * 1.5, 4.2, -0.3, 0.1, 1.05, 1.1, { 92, 140, 164 })
			boite(verre, d * 1.5, 4.2, 1.3, 0.1, 1.05, 1.1, { 92, 140, 164 })
			boite(verre, d * 0.7, 4.2, -1.32, 1.05, 1.05, 0.1, { 92, 140, 164 })
		end
		boite(bois, 0, 3.4, 2.54, 1.3, 2.5, 0.1, bande, 0.04) -- porte
		-- mât de charge, sa corne et ses haubans
		tube(bois, { { 0, 2, 3.4 }, { 0, 8, 3.4 }, { 0, 12.4, 3.5, 0.1 } }, 0.2, mat, 8, 3)
		tube(bois, { { 0, 5.9, 3.5 }, { 0.3, 8.6, 8.2, 0.08 } }, 0.13, mat, 7, 2)
		for _, q in { { -2.3, 3, 4.6 }, { 2.3, 3, 4.6 }, { 0, 4.6, -8.8 }, { 0.3, 8.6, 8.2 } } do
			tube(bois, { { 0, 11.8, 3.5 }, q }, 0.04, { 70, 66, 62 }, 5, 1)
		end
		nappe(mailles, 8, 4, 0.04, bande, function(u, v) -- flamme en tête de mât
			return 0.16 * sin(u * 6) * u, 12.2 - v * 0.9 * (1 - u * 0.7), 3.6 + u * 2.1
		end)
		if loin then -- à cette distance, le reste ne se voit plus
			return { bois, peinture, verre, mailles }
		end
		-- filet en tas sur le pont arrière, avec ses flotteurs de liège
		local filet = if plan.filet then plan.filet else { 62, 132, 126 }
		for k = 0, 4 do
			local a = k * 1.35
			boule(
				mailles,
				cos(a) * 0.75,
				2.45 + (k % 2) * 0.22,
				6.2 + sin(a) * 0.8,
				1.05,
				0.55,
				0.95,
				nuance(filet, alea(0.8, 1.15)),
				12
			)
		end
		for k = 0, 6 do
			local a = k * 0.95
			boule(
				bois,
				cos(a) * 1.35,
				2.72 + sin(k * 2) * 0.12,
				6.2 + sin(a) * 1.25,
				0.24,
				0.2,
				0.24,
				{ 226, 142, 66 },
				9
			)
		end
		-- pare-battages, bouée de sauvetage et lanterne
		for _, q in { { -1, 0.36 }, { -1, 0.7 }, { 1, 0.36 }, { 1, 0.7 } } do
			local x, y, z = forme(q[2], 0.8)
			boule(peinture, q[1] * (x + 0.34), y - 0.35, z, 0.34, 0.62, 0.34, { 236, 132, 58 }, 10)
		end
		anneau(peinture, 0, 6.05, -1.7, 0.52, 0.16, { 232, 84, 62 }, "z", 18)
		boule(lampe, 0, 7.2, 3.05, 0.26, 0.32, 0.26, { 255, 214, 130 }, 10)
		-- caisses de poisson à l'avant
		for k, q in { { -0.7, -4 }, { 0.75, -4.3 } } do
			boite(bois, q[1], 2.6, q[2], 1.25, 0.8, 1.05, if k == 1 then bande else { 92, 150, 196 }, 0.05)
		end
		return { bois, peinture, verre, mailles, lampe }
	end)

	ajouter("ballon", function(plan)
		local toile, reste = chose("Carpet"), chose("Wood")
		local a, b = plan.couleur, plan.autre
		local profil = {}
		for k = 0, 18 do
			local t = k / 18 -- du col au sommet
			local r = if t < 0.55
				then 2.2 + 10.6 * sin(t / 0.55 * pi / 2) ^ 1.15
				else 12.8 * cos((t - 0.55) / 0.45 * pi / 2) ^ 0.62
			table.insert(profil, { 0, 10 + t * 29, 0, max(0.2, r), max(0.2, r) })
		end
		peau(toile, profil, {
			couleur = function(s, _, x, _, z)
				local q = (math.atan2(x, z) / (2 * pi) + 0.5) * 16
				local pan = floor(q) % 2 == 0
				return if s > 0.44 and s < 0.56 then (if pan then b else a) else if pan then a else b
			end,
			cotes = 64,
			net = 16,
			pas = 1,
			bout = 0.05,
		})
		-- nacelle tressée, bourrelet de cuir, brûleur, suspentes
		tourner(reste, 0, 0, { { 0, 1.75 }, { 0.2, 1.9 }, { 1.5, 1.98 }, { 2.9, 2.05 } }, function(_, _, x, y, z)
			local q = math.atan2(x, z) * 9
			return nuance({ 176, 128, 78 }, 0.75 + 0.35 * abs(sin(q + floor(y * 5) * pi / 2)))
		end, 40, 5, { carre = 2.2 })
		anneau(reste, 0, 2.95, 0, 1.98, 0.2, { 96, 58, 40 }, "y", 28)
		for k = 0, 7 do
			local q = k * pi / 4 + 0.2
			tube(
				reste,
				{ { sin(q) * 1.9, 3, cos(q) * 1.9 }, { sin(q) * 2.15, 10.2, cos(q) * 2.15 } },
				if U.loin() then 0.08 else 0.05,
				{ 70, 62, 56 },
				5,
				1
			)
		end
		tourner(reste, 0, 0, { { 5.8, 0.35 }, { 6.3, 0.42 }, { 6.9, 0.3 } }, FER, 12)
		tube(reste, { { -1.9, 6, 0 }, { 1.9, 6, 0 } }, 0.07, FER, 6, 1)
		return { toile, reste }
	end)

	ajouter("planeur", function(plan)
		local toile, tubes = chose("Carpet"), chose("Metal")
		local a = plan.couleur
		for _, d in { -1, 1 } do -- chaque aile : bord d'attaque raide, toile en creux entre les lattes
			nappe(toile, 14, 6, 0.07, function(u, v)
				local t = if v < 0.18 then nuance(a, 0.6) elseif u > 0.62 and u < 0.74 then { 248, 244, 234 } else a
				return nuance(t, 0.93 + 0.1 * abs(sin(u * pi * 5)))
			end, function(u, v)
				local x = u * 8.6
				local recul = u * 3.6
				local corde = 5.6 - u * 3.9
				local y = 5.15 + u * 1.15 + sin(v * pi) * 0.5 * (1 - u * 0.6) + 0.1 * abs(sin(u * pi * 5)) * v
				return d * x, y, -3.4 + recul + v * corde
			end)
			tube(
				tubes,
				{ { 0, 5.1, -3.4 }, { d * 4.3, 5.7, -1.6 }, { d * 8.6, 6.3, 0.2 } },
				0.11,
				{ 210, 214, 220 },
				8,
				2
			)
			tube(tubes, { { 0, 5.1, -0.6 }, { d * 1.25, 2.5, -0.9 } }, 0.07, { 60, 62, 68 }, 7, 1)
			tube(tubes, { { d * 1.25, 2.5, -0.9 }, { d * 5, 5.7, 0 } }, 0.025, FER, 4, 1)
		end
		tube(tubes, { { 0, 5.1, -3.5 }, { 0, 5.15, 0 }, { 0, 5.05, 3.2 } }, 0.12, { 210, 214, 220 }, 8, 2)
		tube(tubes, { { -1.3, 2.5, -0.9 }, { 1.3, 2.5, -0.9 } }, 0.09, { 40, 42, 46 }, 8, 1)
		tube(tubes, { { 0, 5.1, -0.6 }, { 0, 7.1, -0.6 } }, 0.07, { 210, 214, 220 }, 7, 1)
		return { toile, tubes }
	end)

	ajouter("avion", function(plan)
		local tole, sombre = chose("Metal", 0.1), chose(nil)
		local accent = plan.accent
		local function rouille(c, g)
			return function(_, u, x, y, z)
				local joint = lisse(0.42, 0.5, abs(z / 2.6 % 1 - 0.5)) -- tôles rivetées
				local grain = bruit(x * 1.7, y * 1.7 + g, z * 1.7)
				-- la rouille part des joints et du ventre, en taches fines ; la mousse gagne le bas
				local r = 0.6 * bruit(x * 0.8 + g, y * 0.8, z * 0.8) + 0.5 * grain + 0.14 * joint
				local bas = 1 - lisse(-4, 0.5, y)
				local t = meler(c, { 134, 82, 52 }, lisse(0.72, 0.86, r + 0.12 * bas) * 0.75)
				t = meler(t, { 92, 98, 72 }, bas * (0.25 + 0.5 * grain))
				return nuance(t, (0.9 + 0.1 * u + 0.06 * grain) * (1 - 0.24 * joint))
			end
		end
		local c = { 204, 207, 210 }
		peau(tole, {
			{ 0, 0.1, -20.4, 0.7, 0.6 },
			{ 0, 0.05, -19.6, 1.9, 1.7 },
			{ 0, 0, -17.6, 3.2, 3.1 },
			{ 0, 0, -14.5, 3.9, 3.9 },
			{ 0, 0, -6, 4, 4 },
			{ 0, 0, 4, 4, 4 },
			{ 0, 0.5, 11, 3.3, 3.3 },
			{ 0, 1.3, 17, 1.9, 2 },
			{ 0, 1.9, 21, 0.6, 0.8 },
		}, {
			couleur = function(s, u, x, y, z)
				local f = rouille(c, 3)(s, u, x, y, z)
				return if abs(y - 0.1) < 0.55 and z > -17 then meler(f, accent, 0.75) else f
			end,
			cotes = 36,
			pas = if U.finesse() >= 1 then 10 else 6,
		})
		-- point du nez : angle depuis le haut, recul z, écart à la tôle
		local NEZ =
			{ { -20.4, 0.7, 0.6 }, { -19.6, 1.9, 1.7 }, { -18.6, 2.7, 2.55 }, { -17.6, 3.2, 3.1 }, { -14.5, 3.9, 3.9 } }
		local function nez(a, z, e)
			for k = 1, #NEZ - 1 do
				local p, q = NEZ[k], NEZ[k + 1]
				if z <= q[1] or k == #NEZ - 1 then
					local t = (z - p[1]) / (q[1] - p[1])
					return {
						sin(a) * (p[2] + (q[2] - p[2]) * t + e),
						0.02 + cos(a) * (p[3] + (q[3] - p[3]) * t + e),
						z - e * 0.5,
					}
				end
			end
			return { 0, 0, z }
		end
		local function vitre(d, a0, a1, z0, z1)
			nappe(sombre, 4, 4, 0.1, function(u, v)
				return nuance({ 58, 84, 104 }, 0.7 + 0.7 * v * (1 - 0.4 * u)) -- le ciel s'y reflète en haut
			end, function(u, v)
				local a = a0 + (a1 - a0) * (if d > 0 then u else 1 - u)
				local q = nez(d * a, z1 + (z0 - z1) * v, 0.16)
				return q[1], q[2], q[3]
			end)
			local tour = {}
			for _, q in
				{ { 0, 0 }, { 0.5, 0 }, { 1, 0 }, { 1, 0.5 }, { 1, 1 }, { 0.5, 1 }, { 0, 1 }, { 0, 0.5 }, { 0, 0 } }
			do
				table.insert(tour, nez(d * (a0 + (a1 - a0) * q[1]), z1 + (z0 - z1) * q[2], 0.18))
			end
			tube(tole, tour, 0.09, { 122, 126, 132 }, 6, 1)
		end
		-- porte de cabine, ouverte sur le noir, et son escalier qui pend
		boite(sombre, -3.86, 0.35, -15, 0.3, 3.4, 1.9, { 16, 18, 22 }, 0.1)
		for _, z in { -16.02, -13.98 } do
			boite(tole, -3.88, 0.35, z, 0.36, 3.7, 0.2, { 150, 152, 156 }, 0.05)
		end
		boite(tole, -3.88, 2.15, -15, 0.36, 0.2, 2.2, { 150, 152, 156 }, 0.05)
		for _, d in { -1, 1 } do
			for k = 0, 10 do -- hublots
				local z = -12.4 + k * 2.1
				local x = 3.8 - max(0, z - 4) * 0.075
				boule(sombre, d * x, 1.35, z, 0.2, 0.5, 0.4, { 44, 62, 78 }, 12)
				if U.finesse() >= 1 then
					anneau(tole, d * (x + 0.06), 1.35, z, 0.5, 0.07, { 236, 238, 240 }, "x", 8)
				end
			end
			for k = 0, 1 do -- vitres du poste : panneaux plats qui suivent le nez, cernés de métal
				vitre(d, 0.05 + k * 0.56, 0.53 + k * 0.5, -17.15 + k * 0.5, -18.75 + k * 0.35)
			end
			-- aile : profil épais au bord d'attaque ; celle de droite est cassée
			local long = if d < 0 then 28 else 13
			local pts = {}
			for k = 0, 5 do
				local t = k / 5
				local x = d * (3 + t * (long - 3))
				table.insert(pts, {
					x,
					-1.3 + t * (if d < 0 then 1.4 else -2.2),
					-2 + t * long * 0.22,
					3.9 - t * long * 0.075,
					0.46 - t * 0.2,
				})
			end
			-- dessinée le long de Z, puis tournée d'un quart de tour
			local couchee = {}
			for _, q in pts do
				table.insert(couchee, { q[3], q[2], -q[1], q[4], q[5] })
			end
			local debut = tole.nb
			peau(tole, couchee, { couleur = rouille(c, 7 + d), cotes = 22, pas = 3 })
			deplacer(tole, debut, 0, 0, 0, -pi / 2)
			-- empennage horizontal
			debut = tole.nb
			peau(tole, {
				{ 17.5, 1.9, 0, 1.9, 0.26 },
				{ 18.6, 2.1, -d * 4, 1.5, 0.2 },
				{ 19.6, 2.3, -d * 8, 0.9, 0.12 },
			}, { couleur = rouille(c, 12), cotes = 16, pas = 3 })
			deplacer(tole, debut, 0, 0, 0, -pi / 2)
		end
		-- dérive
		peau(tole, {
			{ 0, 2.6, 16.2, 0.24, 2.6 },
			{ 0, 6, 17.6, 0.2, 2.1 },
			{ 0, 9.4, 19.2, 0.14, 1.5 },
			{ 0, 11, 20, 0.08, 0.9 },
		}, { couleur = rouille(accent, 5), cotes = 18, pas = 4 })
		-- moteur et hélice tordue
		peau(tole, {
			{ -13, -1.2, -7.4, 1.35, 1.35 },
			{ -13, -1.2, -6.4, 1.6, 1.6 },
			{ -13, -1.2, -3, 1.5, 1.5 },
			{ -13, -1, 1, 0.7, 0.7 },
		}, { couleur = rouille({ 120, 122, 128 }, 9), cotes = 22, pas = 3 })
		boule(sombre, -13, -1.2, -7.4, 1.2, 1.2, 0.3, { 20, 20, 22 }, 18)
		boule(tole, -13, -1.2, -7.9, 0.4, 0.4, 0.6, CHROME, 12)
		for k = 0, 2 do
			local a = k * 2 * pi / 3 + 0.4
			tube(tole, {
				{ -13, -1.2, -7.9, 0.2 },
				{ -13 + sin(a) * 1.8, -1.2 + cos(a) * 1.8, -7.9, 0.24 },
				{ -13 + sin(a) * 3.2, -1.2 + cos(a) * 3.2, -7.9 + (k % 2) * 1.3, 0.1 },
			}, 0.2, { 70, 70, 76 }, 8, 3)
		end
		return { tole, sombre }
	end)

	ajouter("epave", function(plan)
		local alea = hasard(plan.graine or 3)
		local c = plan.couleur
		local m, toile = chose("Wood"), chose("Carpet")
		local L = 46
		local forme = coque(m, L, 7.4, 9.4, c, { rangs = 9, nb = 26, ep = 3, alea = alea })
		tube(
			m,
			{ { 0, 0, 22.5 }, { 0, -0.2, 0 }, { 0, 1.4, -15 }, { 0, 6.5, -21 }, { 0, 13.5, -24.5 }, { 0, 16, -23.6 } },
			0.75,
			nuance(c, 0.62),
			10,
			5
		)
		local volute = {} -- la proue finit en crosse sculptée, cerclée de couleur
		for k = 0, 16 do
			local a, q = k / 16 * 3.6 * pi, 2 * (1 - k / 19)
			table.insert(volute, { 0, 17.6 - cos(a) * q, -23.4 - sin(a) * q, 0.62 - k * 0.022 })
		end
		tube(m, volute, 0.6, nuance(plan.couleur or { 112, 80, 56 }, 0.9), 9, 2)
		boule(m, 0, 17.6, -23.4, 0.7, 0.5, 0.5, plan.accent, 12)
		for k = 1, 12 do -- membrures courbes, certaines brisées
			local t = 0.1 + k * 0.066
			for _, d in { -1, 1 } do
				local fin = if alea() > 0.7 then alea(0.55, 0.8) else 1.12
				local pts = {}
				for q = 0, 7 do
					local g = q / 7 * fin
					local x, y, z = forme(t, min(1, g))
					table.insert(pts, { d * x * 0.93, y + max(0, g - 1) * 9, z, 0.36 - 0.12 * q / 7 })
				end
				tube(m, pts, 0.3, nuance(c, alea(0.62, 0.86)), 8, 2)
			end
		end
		for k = 0, 9 do -- ce qui reste du pont
			local z = 3 + k * 1.7
			if alea() > 0.22 then
				local x = forme(0.5 + z / L, 0.6)
				poutre(
					m,
					{ -x * 0.95, 4.9 + alea(-0.15, 0.15), z },
					{ x * alea(0.5, 0.95), 4.9 + alea(-0.3, 0.1), z },
					1.5,
					0.3,
					veine(nuance(c, 1.15), k)
				)
			end
		end
		tube(m, { { 0, 1, 0 }, { 0.8, 14, -1 }, { 1.7, 26, -2.4, 0.3 } }, 0.6, nuance(c, 0.85), 12, 4)
		tube(m, { { -9, 18.6, -1.8, 0.2 }, { 1, 19.6, -1.9 }, { 10.5, 18.2, -1.6, 0.2 } }, 0.36, nuance(c, 0.8), 9, 3)
		nappe(toile, 14, 12, 0.1, function(u, v) -- voile en lambeaux
			return nuance({ 208, 198, 178 }, 0.78 + 0.3 * bruit(u * 5, v * 6, 2))
		end, function(u, v)
			local trou = (0.5 + 0.5 * bruit(u * 6, 3, 1)) * 11.5
			return -7.6 + u * 16.4, 19.2 - v * trou - abs(u - 0.5), -2.3 - sin(u * pi) * sin(v * pi * 0.8) * 2.4
		end)
		return { m, toile }
	end)

	----------------------------------------------------------------------------
	-- Pierre et cristal
	----------------------------------------------------------------------------

	-- Bloc de roche : sphère cabossée puis taillée par quelques plans de cassure.
	local function bloc(m, x, y, z, r, c, graine, aplati: number?, fin: number?)
		local alea = hasard(graine)
		local plans = {}
		for _ = 1, 11 do
			local a, b = alea(0, 2 * pi), alea(-0.9, 1)
			local k = sqrt(max(0, 1 - b * b))
			table.insert(plans, { cos(a) * k, b, sin(a) * k, alea(0.62, 0.92) })
		end
		local f = if U.loin() then 0.6 else fin or 1
		local N, K = max(3, floor(7 * f)), max(5, floor(14 * f))
		local S = {}
		for i = 0, N do
			S[i] = {}
			for j = 0, K - 1 do
				if (i == 0 or i == N) and j > 0 then
					S[i][j] = S[i][0]
				else
					local a, b = j / K * 2 * pi, -pi / 2 + i / N * pi
					local dx, dy, dz = cos(b) * cos(a), sin(b), cos(b) * sin(a)
					local d = 1 + 0.25 * (bruit(dx * 1.7 + graine, dy * 1.7, dz * 1.7) - 0.5)
					for _, p in plans do
						local v = dx * p[1] + dy * p[2] + dz * p[3]
						if v > 0.05 then
							d = min(d, p[4] / v)
						end
					end
					d *= 1 + 0.05 * (bruit(dx * 6, dy * 6 + graine, dz * 6) - 0.5)
					local teinte =
						nuance(c, 0.72 + 0.26 * (dy * 0.5 + 0.5) + 0.26 * bruit(dx * 4, dy * 9, dz * 4 + graine))
					S[i][j] = sommet(m, x + dx * d * r, y + dy * d * r * (aplati or 0.8), z + dz * d * r, teinte)
				end
			end
		end
		for i = 0, N - 1 do
			for j = 0, K - 1 do
				local j2 = (j + 1) % K
				local A, B, C, D = S[i][j], S[i + 1][j], S[i + 1][j2], S[i][j2]
				if i < N - 1 then
					triangle(m, A, B, C)
				end
				if i > 0 then
					triangle(m, A, C, D)
				end
			end
		end
	end

	-- Mousse sur le dessus, selon la pente.
	local function mousse(m, c, force)
		for k = 1, m.nb * 3, 3 do
			local l = max(1e-6, sqrt(m.n[k] ^ 2 + m.n[k + 1] ^ 2 + m.n[k + 2] ^ 2))
			local t = lisse(
				0.62,
				0.92,
				m.n[k + 1] / l + 0.35 * (bruit(m.p[k] * 1.3, m.p[k + 1], m.p[k + 2] * 1.3) - 0.5)
			) * force
			for q = 0, 2 do
				m.c[k + q] += (c[q + 1] / 255 - m.c[k + q]) * t
			end
		end
	end

	--[[
		Forme sculptée dans Blender (Pierres.luau, Statues.luau). `couleur` : teinte, ou fonction
		(x, y, z) → teinte ; `ech` : agrandissement { x, y, z }. Rend le membre de pierre et, s'il
		y a une gravure, le membre qui brille au fond.
	]]
	local function sculpture(forme, matiere: string, couleur, ech)
		local niveau = if U.loin() then #forme.niveaux else 1
		while niveau > 1 and #forme.niveaux[niveau].t < 90 * 6 do -- trop léger : `creature` reprendrait la version de près
			niveau -= 1
		end
		local f = Chair.pierres.lire(forme, niveau)
		local m, creux = chose(matiere), nil
		local ex, ey, ez = ech[1], ech[2], ech[3]
		local numeros = {}
		for i, sorte in f.m do
			local x, y, z = f.p[i * 3 - 2] * ex, f.p[i * 3 - 1] * ey, f.p[i * 3] * ez
			local q = m
			if sorte == 1 then
				creux = creux or chose(nil, nil, nil, "gravure")
				q = creux
			end
			local teinte = if sorte == 1
				then { 255, 255, 255 }
				else nuance(if type(couleur) == "function" then couleur(x, y, z) else couleur, 0.5 + 0.54 * f.o[i])
			numeros[i] = sommet(q, x, y, z, teinte)
			local nx, ny, nz = f.n[i * 3 - 2] / ex, f.n[i * 3 - 1] / ey, f.n[i * 3] / ez
			local l = sqrt(nx * nx + ny * ny + nz * nz)
			local k = q.nb * 3
			q.n[k - 2], q.n[k - 1], q.n[k] = nx / l, ny / l, nz / l
		end
		for k = 1, #f.t, 3 do
			local a, b, c = f.t[k], f.t[k + 1], f.t[k + 2]
			local q = if f.m[a] == 1 then creux else m
			table.insert(q.t, numeros[a])
			table.insert(q.t, numeros[b])
			table.insert(q.t, numeros[c])
		end
		return m, creux
	end

	-- Coupe en deux les arêtes plus longues que `long` : assez de points pour une teinte nette, sans trou.
	local function affiner(m, long)
		local milieux, t = {}, {}
		local function milieu(a, b)
			local cle = if a < b then a * 65536 + b else b * 65536 + a
			if milieux[cle] == nil then
				local i, j = a * 3 - 2, b * 3 - 2
				local d = (m.p[i] - m.p[j]) ^ 2 + (m.p[i + 1] - m.p[j + 1]) ^ 2 + (m.p[i + 2] - m.p[j + 2]) ^ 2
				milieux[cle] = false
				if d > long * long then
					local k = sommet(m, 0, 0, 0, { 0, 0, 0 }) * 3 - 2
					for q = 0, 2 do
						m.p[k + q] = (m.p[i + q] + m.p[j + q]) / 2
						m.n[k + q] = (m.n[i + q] + m.n[j + q]) / 2
						m.c[k + q] = (m.c[i + q] + m.c[j + q]) / 2
					end
					milieux[cle] = (k + 2) / 3
				end
			end
			return milieux[cle]
		end
		local function garder(...)
			for _, v in { ... } do
				table.insert(t, v)
			end
		end
		for k = 1, #m.t, 3 do
			local a, b, c = m.t[k], m.t[k + 1], m.t[k + 2]
			local ab, bc, ca = milieu(a, b), milieu(b, c), milieu(c, a)
			for _ = 1, 2 do -- on tourne le triangle jusqu'à ce que la première arête soit coupée
				if not ab or (ca and not bc) then
					a, b, c, ab, bc, ca = b, c, a, bc, ca, ab
				end
			end
			if ab and bc and ca then
				garder(a, ab, ca, ab, b, bc, ca, bc, c, ab, bc, ca)
			elseif ab and bc then
				garder(a, ab, c, ab, b, bc, ab, bc, c)
			elseif ab then
				garder(a, ab, c, ab, b, c)
			else
				garder(a, b, c)
			end
		end
		m.t = t
	end

	ajouter("rocher", function(plan) -- rayon 1 : l'échelle est posée sur le modèle
		local g = plan.graine or 1
		local penche = 0.35 * sin(g * 2.3)
		-- sculptée en blanc : m.c ne porte que l'ombre des creux, la teinte vient après
		local m = sculpture(
			Chair.pierres.FORMES["rocher" .. ((g - 1) % 4 + 1)],
			"Slate",
			{ 255, 255, 255 },
			{ 1.05, 0.95, 1.05 }
		)
		if not U.loin() then
			affiner(m, 0.2)
		end
		for k = 1, m.nb * 3, 3 do
			local x, y, z = m.p[k], m.p[k + 1], m.p[k + 2]
			-- couches de roche penchées, veine claire, lichen, pied assombri par la terre
			local lit = (y + penche * x + 0.22 * z) * 5 + 1.4 * bruit(x * 1.5 + g, y, z * 1.5)
			local c = nuance(plan.couleur, 0.84 + 0.2 * bruit(x * 3 + g, y * 4, z * 3) + 0.14 * sin(lit * 1.9))
			c = meler(c, nuance(plan.couleur, 1.34), 0.65 * lisse(0.88, 0.99, sin(lit * 0.8 + g)))
			if plan.lichen then
				c = meler(c, plan.lichen, 0.8 * lisse(0.66, 0.76, bruit(x * 5 + g, y * 5, z * 5)))
			end
			c = meler(c, { 86, 72, 56 }, 0.45 * (1 - lisse(-0.4, 0.05, y)))
			if plan.mousse then
				local nx, ny, nz = m.n[k], m.n[k + 1], m.n[k + 2]
				local haut = ny / max(1e-6, sqrt(nx * nx + ny * ny + nz * nz))
				local t = lisse(0.52, 0.66, haut + 0.5 * (bruit(x * 4, y * 4 + g, z * 4) - 0.5) + 0.12 * y)
				c = meler(c, nuance(plan.mousse, 0.72 + 0.6 * bruit(x * 9, y * 9, z * 9 + g)), 0.95 * t)
			end
			for q = 0, 2 do
				m.c[k + q] *= c[q + 1] / 255
			end
			m.p[k + 1] = y + 0.34
		end
		if U.loin() then
			return { m }
		end
		local alea = hasard(g * 13 + 1)
		local pierre = m.nb
		if plan.herbe then -- touffes au pied : la pierre sort de l'herbe au lieu d'être posée dessus
			for k = 0, 8 do
				local a = k * 0.7 + alea(-0.25, 0.25)
				local bord = 0 -- le point de la pierre le plus loin dans cette direction, près du sol
				for i = 1, pierre * 3, 3 do
					if m.p[i + 1] < 0.3 and m.p[i + 1] > -0.2 then
						local d = m.p[i] * cos(a) + m.p[i + 2] * sin(a)
						if d > bord and abs(m.p[i + 2] * cos(a) - m.p[i] * sin(a)) < 0.22 then
							bord = d
						end
					end
				end
				for q = 0, if bord > 0.3 then 6 else -1 do
					local b, h = q * 0.9 + a, alea(0.16, 0.38)
					local dx, dz = cos(b), sin(b)
					local px, pz = cos(a) * (bord + 0.03) + dx * 0.04, sin(a) * (bord + 0.03) + dz * 0.04
					local c = nuance(plan.herbe, alea(0.75, 1.2))
					local function point(large, d, y, teinte)
						return sommet(m, px + dx * d - dz * large, y, pz + dz * d + dx * large, nuance(c, teinte))
					end
					for _, dos in { false, true } do -- un brin plié, vu des deux côtés
						local bas1, bas2 = point(0.022, 0, -0.05, 0.6), point(-0.022, 0, -0.05, 0.6)
						local mi1, mi2 = point(0.016, h * 0.2, h * 0.6, 1), point(-0.016, h * 0.2, h * 0.6, 1)
						local haut = point(0, h * 0.55, h, 1.25)
						for _, t in { { bas1, bas2, mi2 }, { bas1, mi2, mi1 }, { mi1, mi2, haut } } do
							if dos then
								triangle(m, t[1], t[3], t[2])
							else
								triangle(m, t[1], t[2], t[3])
							end
						end
					end
				end
			end
		end
		return { m }
	end)

	-- Aiguille de quartz : prisme à six pans et sa pointe décentrée.
	local function aiguille(m, x, y, z, dx, dy, dz, h, r, c)
		local l = sqrt(dx * dx + dy * dy + dz * dz)
		dx, dy, dz = dx / l, dy / l, dz / l
		local function p(t, k)
			return { x + dx * h * t, y + dy * h * t, z + dz * h * t, r * k, r * k }
		end
		peau(m, { p(0, 0.8), p(0.06, 0.96), p(0.7, 1), p(0.74, 0.96), p(1, 0.06) }, {
			couleur = function(s)
				return meler(nuance(c, 0.55), nuance(c, 1.35), s)
			end,
			cotes = 6,
			pas = 1,
			bout = 0.1,
		})
	end

	ajouter("cristaux", function(plan)
		local m = chose("Glass", 0.18, 0.08)
		local alea = hasard(plan.graine or 1)
		for k = 0, (plan.nb or 5) * 2 do
			local a = k * 2.4 + alea(0, 0.5)
			local petit = k > (plan.nb or 5)
			local ecart = if k == 0 then 0 else alea(0.25, 0.6)
			local h = if petit then alea(0.45, 0.9) else alea(1.2, 2.3)
			aiguille(
				m,
				sin(a) * ecart * 0.8,
				-0.2,
				cos(a) * ecart * 0.8,
				sin(a) * ecart,
				1,
				cos(a) * ecart,
				h,
				if petit then alea(0.08, 0.14) else alea(0.17, 0.28),
				nuance(plan.couleur, alea(0.85, 1.1))
			)
		end
		local pied = chose("Slate")
		bloc(pied, 0, -0.05, 0, 0.75, plan.roche or { 92, 88, 94 }, (plan.graine or 1) + 5, 0.4, 1)
		return { vif(m, function(k)
			return 0.85 + 0.3 * ((k * 37) % 11) / 10
		end), pied }
	end)

	ajouter("filon", function(plan)
		local roche, gemmes = chose("Slate"), chose("Glass", 0.2)
		local g = plan.graine or 1
		local alea = hasard(g)
		bloc(roche, 0, 1.7, 0, 3.3, plan.roche, g, 0.86, 2)
		bloc(roche, 2.2, 0.9, 0.9, 2, nuance(plan.roche, 0.9), g + 3, 0.86, 1.5)
		bloc(roche, -2.1, 0.6, -0.7, 1.5, nuance(plan.roche, 1.06), g + 6, 0.8, 1.5)
		for k = 0, 9 do -- grappes de cristaux qui percent la roche
			local a = k * 2.4 + alea(-0.3, 0.3)
			local b = alea(0.05, 1.1)
			local dx, dy, dz = cos(b) * sin(a), sin(b), cos(b) * cos(a)
			for q = 0, 2 do
				local e = 0.35 * q
				aiguille(
					gemmes,
					dx * 2.5 + alea(-e, e),
					1.7 + dy * 2.1 + alea(-e, e),
					dz * 2.5 + alea(-e, e),
					dx + alea(-0.3, 0.3),
					dy + alea(-0.1, 0.4),
					dz + alea(-0.3, 0.3),
					alea(1.5, 2.5) - q * 0.4,
					alea(0.3, 0.46) - q * 0.06,
					plan.couleur
				)
			end
		end
		return { roche, vif(gemmes, function(k)
			return 0.85 + 0.35 * ((k * 37) % 11) / 10
		end) }
	end)

	-- Pierre levée, gravée devant (+Z) d'un signe qui brille : spirale, soleil, vagues ou lune.
	ajouter("menhir", function(plan)
		local g = plan.graine or 1
		local m, creux = sculpture(Chair.pierres.FORMES["menhir" .. ((g - 1) % 4 + 1)], "Slate", function(x, y, z)
			local c = nuance(plan.couleur, 0.88 + 0.3 * bruit(x * 0.9 + g, y * 0.6, z * 0.9))
			return meler(c, { 176, 170, 104 }, lisse(0.66, 0.82, bruit(x * 1.6, y * 1.6 + g, z * 1.6)) * 0.4)
		end, { (plan.large or 2.2) / 2.2, plan.haut / 10.6, (plan.epais or 1.3) / 1.3 })
		mousse(m, { 92, 116, 62 }, 0.8)
		if creux then
			creux.lueur = plan.lueur or { 255, 206, 120 }
		end
		return { m, creux }
	end)

	ajouter("lanterne", function(plan) -- lanterne de pierre japonaise ; la lumière reste une pièce à part
		local m = chose("Slate")
		local c = plan.couleur
		local function pierre(_, _, x, y, z)
			return nuance(c, 0.8 + 0.34 * bruit(x * 2.4, y * 2.4, z * 2.4))
		end
		tourner(m, 0, 0, { { 0, 1.25 }, { 0.28, 1.22 }, { 0.5, 0.85 }, { 0.62, 0.5 } }, pierre, 6)
		tourner(m, 0, 0, { { 0.55, 0.42 }, { 1.7, 0.36 }, { 1.8, 0.46 }, { 1.92, 0.36 }, { 2.9, 0.44 } }, pierre, 16)
		tourner(m, 0, 0, { { 2.8, 0.5 }, { 3.05, 1.05 }, { 3.3, 1.12 }, { 3.34, 0.9 } }, pierre, 6)
		for k = 0, 5 do
			local a = (k + 0.5) * pi / 3
			tube(
				m,
				{ { cos(a) * 0.78, 3.3, sin(a) * 0.78 }, { cos(a) * 0.78, 4.55, sin(a) * 0.78 } },
				0.13,
				pierre,
				6,
				1
			)
		end
		tourner(m, 0, 0, { { 4.45, 1.7 }, { 4.6, 1.72 }, { 4.85, 1.2 }, { 5.15, 0.6 }, { 5.35, 0.28 } }, pierre, 6)
		tourner(m, 0, 0, { { 5.3, 0.2 }, { 5.5, 0.34 }, { 5.8, 0.3 }, { 6.1, 0.03 } }, pierre, 12, 2)
		return { m }
	end)

	----------------------------------------------------------------------------
	-- Le nid (l'œuf, qui frémit, est dans Bestiaire)
	----------------------------------------------------------------------------

	ajouter("nid", function(plan)
		local m, fond = chose("Wood"), chose("Carpet")
		local alea = hasard(plan.graine or 5)
		local p = plan.couleur
		for k = 0, 129 do -- branches entrelacées, couchées autour du creux
			local rang = floor(k / 26)
			local a = k * 2.39996
			local R = 10.6 - rang * 0.28 + alea(-0.7, 0.7)
			local y = 0.35 + rang * 0.62 + alea(-0.25, 0.25)
			local ouvre = alea(0.3, 0.52)
			local pts = {}
			for q = -2, 2 do
				local b = a + q / 2 * ouvre
				local ecart = R + q * alea(0.1, 0.42) * (if k % 2 == 0 then 1 else -1)
				table.insert(
					pts,
					{ cos(b) * ecart, max(0.15, y + q * alea(-0.22, 0.24)), sin(b) * ecart, 0.27 - abs(q) * 0.055 }
				)
			end
			if U.loin() then -- une branche sur deux, plus épaisse
				for _, q in pts do
					q[4] *= 1.6
				end
			end
			if not U.loin() or k % 2 == 0 then
				tube(m, pts, 0.24, nuance(p, alea(0.6, 1.15)), 5, 2)
			end
		end
		peau(fond, { -- coussin d'herbes sèches
			{ 0, 0.1, -9.8, 0.4, 0.2 },
			{ 0, 0.2, -8, 5.6, 0.45 },
			{ 0, 0.1, -4, 9, 0.5 },
			{ 0, 0.02, 0, 9.9, 0.52 },
			{ 0, 0.1, 4, 9, 0.5 },
			{ 0, 0.2, 8, 5.6, 0.45 },
			{ 0, 0.1, 9.8, 0.4, 0.2 },
		}, {
			couleur = function(_, _, x, _, z)
				return nuance({ 176, 150, 92 }, 0.72 + 0.45 * bruit(x * 1.1, 1, z * 1.1))
			end,
			cotes = 24,
			pas = 3,
		})
		if not U.loin() then -- brins de paille en désordre
			for _ = 1, 48 do
				local a, d, cap = alea(0, 6.28), 8.6 * alea(0, 1) ^ 0.6, alea(0, 6.28)
				local x, z, l = cos(a) * d, sin(a) * d, alea(0.5, 1.1)
				local y = 0.62 - 0.0022 * d * d
				poutre(
					fond,
					{ x - cos(cap) * l, y, z - sin(cap) * l },
					{ x + cos(cap) * l, y + alea(0, 0.3), z + sin(cap) * l },
					0.09,
					0.06,
					nuance({ 206, 178, 112 }, alea(0.75, 1.15))
				)
			end
		end
		return { m, fond }
	end)

	----------------------------------------------------------------------------
	-- Mobilier
	----------------------------------------------------------------------------

	ajouter("banc", function(plan)
		local bois, fer = chose("Wood"), chose("Metal", 0.05)
		local c = nuance(plan.couleur, 1.12)
		local pas = if U.loin() then 1 else 2
		for k = 0, 4 do -- assise bombée, puis dossier incliné
			local z = -0.85 + k * 0.42
			local y = 1.72 - 0.06 * sin(k / 4 * pi) + (if k == 0 then -0.05 else 0)
			poutre(bois, { -2.75, y, z }, { 2.75, y, z }, 0.36, 0.17, veine(nuance(c, 0.92 + 0.05 * (k % 3)), k))
		end
		for k = 0, 3 do
			local y, z = 2.25 + k * 0.42, 1.04 + k * 0.1
			poutre(
				bois,
				{ -2.75, y, z },
				{ 2.75, y, z },
				0.34,
				0.15,
				veine(nuance(c, 0.94 + 0.05 * (k % 2)), k + 7),
				{ 0, -0.24, 1 }
			)
		end
		for _, x in { -2.2, 2.2 } do -- piètements en fonte, d'une seule courbe
			tube(fer, {
				{ x, 0.05, -1.05 },
				{ x, 0.7, -0.85 },
				{ x, 1.55, -0.95 },
				{ x, 1.6, -0.2 },
				{ x, 1.58, 0.8 },
				{ x, 2.2, 1.18 },
				{ x, 3.75, 1.55 },
			}, 0.11, FER, 7, pas)
			tube(fer, { { x, 0.05, 1.5 }, { x, 0.8, 1.1 }, { x, 1.6, 0.75 } }, 0.11, FER, 7, pas)
			tube(
				fer,
				{ { x, 1.6, -0.9 }, { x, 2.45, -0.95 }, { x, 2.62, -0.5 }, { x, 2.56, 0.5 }, { x, 2.7, 1.2 } },
				0.09,
				FER,
				7,
				pas
			)
			for _, z in if U.loin() then {} else { -1.05, 1.5 } do
				boule(fer, x, 0.07, z, 0.18, 0.09, 0.22, FER, 8)
			end
		end
		return { bois, fer }
	end)

	ajouter("tonneau", function(plan)
		local bois, fer = chose("Wood"), chose("Metal", 0.05)
		local c = plan.couleur
		local function r(y)
			return 1.02 + 0.24 * sin(y / 2.9 * pi)
		end
		local profil = {}
		local loin = U.loin()
		local rangs = if loin then 4 else 8
		for k = 0, rangs do
			local y = k / rangs * 2.9
			table.insert(profil, { y, r(y) })
		end
		tourner(bois, 0, 0, profil, function(_, _, x, y, z) -- douves
			local q = (math.atan2(x, z) / (2 * pi) + 0.5) * 18
			local d = floor(q)
			return nuance(
				c,
				(0.84 + 0.28 * ((d * 7) % 5) / 4)
					* (1 - 0.3 * lisse(0.38, 0.5, abs(q % 1 - 0.5)))
					* (0.94 + 0.12 * bruit(x * 3, y, z * 3))
			)
		end, if loin then 22 else 54, 1)
		tourner(bois, 0, 0, { { 2.72, 0.92 }, { 2.8, 0.92 } }, nuance(c, 0.8), 24)
		for _, y in if loin then { 0.6, 2.3 } else { 0.28, 0.85, 2.05, 2.62 } do
			tourner(
				fer,
				0,
				0,
				{ { y - 0.11, r(y - 0.11) + 0.035 }, { y + 0.11, r(y + 0.11) + 0.035 } },
				{ 74, 70, 68 },
				28
			)
		end
		boule(bois, 0, 1.45, -1.26, 0.13, 0.13, 0.08, nuance(c, 0.5), 8)
		return { bois, fer }
	end)

	ajouter("caisse", function(plan) -- côté 1
		local m = chose("Wood")
		local c = plan.couleur
		for face = 0, 3 do -- quatre côtés de planches, puis cadre et traverse
			local a = face * pi / 2
			local debut = m.nb
			for k = 0, 3 do
				poutre(
					m,
					{ -0.46, 0.14 + k * 0.24, -0.455 },
					{ 0.46, 0.14 + k * 0.24, -0.455 },
					0.05,
					0.225,
					veine(nuance(c, 0.9 + 0.08 * ((k + face) % 3)), k + face * 5),
					nil,
					0.012
				)
			end
			poutre(m, { -0.4, 0.12, -0.49 }, { 0.4, 0.88, -0.49 }, 0.04, 0.12, veine(nuance(c, 0.78), face), nil, 0.012)
			for _, y in { 0.06, 0.94 } do
				poutre(
					m,
					{ -0.5, y, -0.485 },
					{ 0.5, y, -0.485 },
					0.06,
					0.12,
					veine(nuance(c, 0.74), face + y),
					nil,
					0.015
				)
			end
			poutre(m, { -0.47, 0.02, -0.47 }, { -0.47, 0.98, -0.47 }, 0.11, 0.11, nuance(c, 0.7), nil, 0.015)
			deplacer(m, debut, 0, 0, 0, a)
		end
		for k = 0, 3 do
			boite(m, -0.345 + k * 0.23, 0.955, 0, 0.215, 0.05, 0.9, veine(nuance(c, 0.92 + 0.08 * (k % 3)), k), 0.012)
		end
		return { m }
	end)

	ajouter("lampadaire", function(plan) -- la lampe reste une pièce lumineuse du jeu
		local m = chose("Metal", 0.06)
		local c = plan.couleur or FER
		tourner(
			m,
			0,
			0,
			{ { 0, 0.72 }, { 0.22, 0.7 }, { 0.36, 0.46 }, { 0.9, 0.4 }, { 1.15, 0.28 }, { 1.35, 0.33 }, { 1.5, 0.2 } },
			c,
			12,
			2
		)
		tourner(
			m,
			0,
			0,
			{ { 1.4, 0.2 }, { 4.5, 0.15 }, { 4.6, 0.22 }, { 4.75, 0.15 }, { 8.2, 0.12 }, { 8.4, 0.2 }, { 8.55, 0.12 } },
			c,
			12
		)
		tube(
			m,
			{ { 0, 8.3, 0 }, { 0, 9.3, -0.1 }, { 0, 9.72, -0.75 }, { 0, 9.5, -1.5 }, { 0, 9, -1.8 } },
			0.085,
			c,
			8,
			5
		)
		tube(m, { { 0, 7.4, -0.1 }, { 0, 8, -0.75 }, { 0, 8.5, -0.55 }, { 0, 8.55, -0.2 } }, 0.055, c, 6, 4) -- volute
		boule(m, 0, 9.5, 0, 0.14, 0.2, 0.14, LAITON, 8)
		-- chapeau de la lanterne, montants, culot
		local debut = m.nb
		tourner(m, 0, 0, { { 8.42, 0.86 }, { 8.5, 0.84 }, { 8.72, 0.5 }, { 8.95, 0.18 }, { 9.05, 0.08 } }, c, 6)
		tourner(m, 0, 0, { { 6.72, 0.2 }, { 6.86, 0.5 }, { 7, 0.56 } }, c, 6)
		for k = 0, 5 do
			local a = k * pi / 3
			tube(m, { { cos(a) * 0.55, 6.95, sin(a) * 0.55 }, { cos(a) * 0.76, 8.46, sin(a) * 0.76 } }, 0.045, c, 5, 1)
		end
		deplacer(m, debut, 0, 0, -1.8)
		return { m }
	end)

	ajouter("feu", function() -- foyer : pierres rondes, bûches croisées, cendres
		local pierres, bois = chose("Slate"), chose("Wood")
		for k = 0, 10 do
			local a = k * 2 * pi / 11
			bloc(
				pierres,
				cos(a) * 2.45,
				0.3,
				sin(a) * 2.45,
				0.72 + 0.14 * sin(k * 5),
				nuance({ 118, 114, 110 }, 0.85 + 0.25 * ((k * 3) % 4) / 3),
				k + 1,
				0.8,
				1
			)
		end
		peau(pierres, {
			{ 0, 0.02, -2.1, 0.3, 0.1 },
			{ 0, 0.05, -1, 1.8, 0.16 },
			{ 0, 0.05, 1, 1.8, 0.16 },
			{ 0, 0.02, 2.1, 0.3, 0.1 },
		}, { couleur = { 62, 58, 56 }, cotes = 16, pas = 3 })
		for k = 0, 6 do
			local a = k * 2 * pi / 7 + 0.3
			tube(
				bois,
				{
					{ cos(a) * 1.75, 0.22, sin(a) * 1.75 },
					{ cos(a) * 0.8, 1, sin(a) * 0.8 },
					{ -cos(a) * 0.12, 1.95, -sin(a) * 0.12, 0.17 },
				},
				0.25,
				function(s, _, x, y, z)
					return nuance(
						meler({ 112, 80, 56 }, { 28, 24, 24 }, lisse(0.25, 0.8, s)),
						0.8 + 0.4 * bruit(x * 5, y * 5, z * 5)
					)
				end,
				9,
				3
			)
		end
		return { pierres, bois }
	end)

	ajouter("tente", function(plan)
		local toile, bois, tapis = chose("Carpet"), chose("Wood"), chose("Carpet")
		local c = plan.couleur
		local h, l, p = 5.6, 4.1, 5
		for _, d in { -1, 1 } do -- pan de toile : tendu au faîte, creusé entre les piquets
			nappe(toile, 20, 12, 0.09, function(u, v)
				local pli = 0.93 + 0.1 * abs(sin(u * pi * 3)) + 0.06 * bruit(u * 9, v * 9, d)
				local ourlet = v > 0.9 or u < 0.05 or u > 0.95 -- bordure claire cousue
				if ourlet then
					return nuance({ 236, 222, 190 }, pli)
				end
				local couture = abs((u * 4) % 1 - 0.5) > 0.46 -- lés de toile
				return nuance(c, pli * (if v < 0.05 or couture then 0.7 else 1.06))
			end, function(u, v)
				local w = v
				local z = (if d > 0 then -1 else 1) * (u - 0.5) * 2 * p * (1 + 0.06 * w)
				local creux = sin(w * pi) * (0.42 + 0.2 * cos(u * pi * 6)) + 0.18 * sin(u * pi)
				return d * (w * l - creux * 0.62 * w ^ 0.2),
					h * (1 - w) - creux * 0.45 - (1 - w) * 0.3 * sin(u * pi) + 0.05,
					z
			end)
			for _, z in { -p, 0, p } do -- piquets et cordes
				tube(
					bois,
					{ { d * (l + 1.7), 0.02, z * 1.12 }, { d * (l + 1.55), 0.55, z * 1.1 } },
					0.07,
					plan.bois,
					6,
					1
				)
				tube(
					bois,
					{ { d * l * 0.94, 0.42, z }, { d * (l + 1.57), 0.42, z * 1.1 } },
					0.028,
					{ 214, 200, 170 },
					4,
					1
				)
			end
			-- rabat d'entrée roulé et noué
			tube(
				toile,
				{ { d * 0.35, h - 0.55, -p - 0.05 }, { d * 1.7, h * 0.52, -p - 0.2 }, { d * 3.3, 0.7, -p - 0.05 } },
				0.24,
				nuance(c, 0.86),
				9,
				4
			)
			boule(bois, d * 1.7, h * 0.52, -p - 0.2, 0.3, 0.12, 0.3, { 214, 200, 170 }, 8)
		end
		nappe(toile, 10, 8, 0.08, nuance(c, 0.8), function(u, v) -- fond fermé
			local x = (0.5 - u) * 2 * l * 0.97 * (1 - v)
			return x, v * (h - 0.35) + 0.05, p - 0.12 - 0.1 * sin(u * pi)
		end)
		for _, z in { -1, 1 } do -- haubans du faîte
			tube(bois, { { 0, h + 0.5, z * p }, { 0, 0.4, z * (p + 3) } }, 0.03, { 214, 200, 170 }, 4, 1)
			tube(bois, { { 0, 0.02, z * (p + 3.15) }, { 0, 0.55, z * (p + 2.95) } }, 0.07, plan.bois, 6, 1)
		end
		-- lanterne pendue au mât d'entrée
		tube(bois, { { 0, h * 0.7, -p - 0.1 }, { 0, h * 0.72, -p - 0.75 } }, 0.05, plan.bois, 6, 1)
		tourner(bois, 0, -p - 0.75, {
			{ h * 0.72 - 1, 0.1 },
			{ h * 0.72 - 0.96, 0.26 },
			{ h * 0.72 - 0.88, 0.2 },
			{ h * 0.72 - 0.32, 0.2 },
			{ h * 0.72 - 0.26, 0.28 },
			{ h * 0.72 - 0.06, 0.05 },
		}, function(_, _, _, y)
			return if y > h * 0.72 - 0.9 and y < h * 0.72 - 0.3 then { 255, 214, 128 } else { 62, 56, 52 }
		end, 10, 1)
		for _, z in { -p, p } do
			tube(bois, { { 0, 0, z }, { 0, h + 0.7, z } }, 0.13, plan.bois, 8, 1)
			boule(bois, 0, h + 0.75, z, 0.18, 0.18, 0.18, plan.bois, 8)
		end
		peau(
			tapis,
			{ { -1.7, 0.22, -3.4, 1.25, 0.16 }, { -1.7, 0.3, 0, 1.35, 0.24 }, { -1.7, 0.26, 3.2, 1.25, 0.2 } },
			{
				couleur = function(_, _, _, _, z)
					return if floor(z * 0.8) % 2 == 0 then plan.accent else nuance(plan.accent, 1.5)
				end,
				cotes = 14,
				pas = 6,
				carre = 1.8,
			}
		)
		boule(tapis, -1.7, 0.6, 3, 1, 0.26, 0.5, { 238, 230, 214 }, 14)
		return { toile, bois, tapis }
	end)

	ajouter("puits", function(plan)
		local pierre, bois, toit = chose("Slate"), chose("Wood"), chose("Wood")
		local alea = hasard(4)
		for rang = 0, 3 do -- pierres appareillées
			for k = 0, 12 do
				local a = (k + (rang % 2) * 0.5) * 2 * pi / 13
				local ouvre = pi / 13 * 0.93
				local pts = {}
				for q = -1, 1 do
					local b = a + q * ouvre
					table.insert(pts, { cos(b) * 2.85, 0.34 + rang * 0.64, sin(b) * 2.85, 0.44, 0.31 })
				end
				-- la section d'un tube horizontal : largeur au sol, hauteur debout
				peau(
					pierre,
					pts,
					{ couleur = nuance(plan.pierre, alea(0.72, 1.12)), cotes = 6, pas = 1, carre = 1.9, bout = 0.15 }
				)
			end
		end
		anneau(pierre, 0, 2.72, 0, 2.85, 0.5, nuance(plan.pierre, 1.05), "y", 26, 0.36)
		peau(
			pierre,
			{ { 0, 0.4, 0, 2.5, 2.5 }, { 0, 0.5, 0, 2.5, 2.5 } },
			{ couleur = { 26, 40, 48 }, cotes = 20, pas = 1, bout = 0 }
		)
		for _, d in { -1, 1 } do
			tube(bois, { { d * 2.9, 0.2, 0 }, { d * 2.85, 7.4, 0 } }, 0.22, veine(plan.bois, d), 8, 4)
			for _, e in { -1, 1 } do
				tube(bois, { { d * 2.85, 5.2, 0 }, { d * 2.85, 6.6, e * 1.5 } }, 0.12, plan.bois, 6, 1)
			end
		end
		tube(bois, { { -3.3, 4.6, 0 }, { 3.3, 4.6, 0 } }, 0.2, veine(plan.bois, 3), 10, 3)
		tube(bois, { { 3.2, 4.6, 0 }, { 3.6, 4.6, 0 }, { 3.7, 3.7, 0.3 }, { 4.2, 3.65, 0.3 } }, 0.09, FER, 6, 2)
		for k = 0, 7 do -- corde enroulée, puis seau
			anneau(bois, -0.42 + k * 0.12, 4.6, 0, 0.24, 0.06, { 206, 184, 140 }, "x", 12)
		end
		tube(bois, { { 0, 4.4, 0.24 }, { 0, 3.5, 0.2 } }, 0.05, { 206, 184, 140 }, 5, 1)
		tourner(
			bois,
			0,
			0.2,
			{ { 2.55, 0.42 }, { 2.6, 0.46 }, { 3.3, 0.58 }, { 3.34, 0.5 } },
			nuance(plan.bois, 1.15),
			14
		)
		for _, e in { -1, 1 } do -- toit : rangs de bardeaux
			for rang = 0, 5 do
				for k = 0, 6 do
					local t = rang / 5
					local x = -3.45 + k * 1.13 + (rang % 2) * 0.2
					local y, z = 6.55 + t * 2.1, e * (2.55 - t * 2.35)
					poutre(
						toit,
						{ x, y - 0.3, z + e * 0.34 },
						{ x, y + 0.3, z - e * 0.3 },
						1.05,
						0.1,
						nuance(plan.toit, alea(0.72, 1.12)),
						{ 0, 0.75, e * 0.66 },
						0.03
					)
				end
			end
		end
		tube(toit, { { -3.95, 8.85, 0 }, { 3.95, 8.85, 0 } }, 0.2, nuance(plan.toit, 0.8), 8, 1)
		return { pierre, bois, toit }
	end)

	ajouter("torii", function(plan)
		local m, noir = chose("Wood"), chose("Slate")
		local c = plan.couleur
		local laque = function(_, u, x, y, z)
			return nuance(c, 0.86 + 0.08 * u + 0.16 * bruit(x * 1.2, y * 0.7, z * 1.2))
		end
		for _, d in { -1, 1 } do -- poteaux qui penchent l'un vers l'autre
			tube(
				m,
				{ { d * 5.3, -0.6, 0, 0.82 }, { d * 5.1, 6, 0, 0.74 }, { d * 4.85, 12.4, 0, 0.66 } },
				0.7,
				laque,
				18,
				4
			)
			tourner(noir, d * 5.3, 0, { { -0.6, 1.2 }, { 0.6, 1.12 }, { 1, 0.96 } }, { 42, 38, 38 }, 16)
		end
		poutre(m, { -6.9, 9.7, 0 }, { 6.9, 9.7, 0 }, 0.85, 1, laque, nil, 0.1)
		local function linteau(q, y, l, h, e, teinte, releve)
			local pts = {}
			for k = -6, 6 do
				local t = k / 6
				table.insert(pts, { t * l, y + releve * abs(t) ^ 2.6, 0, e, h })
			end
			peau(q, pts, { couleur = teinte, cotes = 16, pas = 2, carre = 3, bout = 0.02, selonX = true })
		end
		-- la direction suit X : « largeur » = profondeur, « hauteur » = debout
		linteau(m, 12.5, 8, 0.5, 0.62, laque, 0.75)
		linteau(noir, 13.3, 8.9, 0.3, 1, { 48, 42, 42 }, 0.9)
		poutre(m, { 0, 10.1, 0 }, { 0, 12.1, 0 }, 1.1, 0.4, { 52, 40, 36 }, nil, 0.06)
		for _, d in { -1, 1 } do
			poutre(m, { d * 5.9, 10.3, 0 }, { d * 5.2, 9.1, 0 }, 1, 0.22, { 48, 42, 42 }, nil, 0.04)
		end
		-- corde sacrée, ses papiers pliés
		local corde = {}
		for k = -8, 8 do
			table.insert(
				corde,
				{ k / 8 * 4.6, 9.1 - 1.1 * cos(k / 8 * pi / 2), -0.55, 0.13 + 0.12 * cos(k / 8 * pi / 2) }
			)
		end
		tube(noir, corde, 0.2, function(s)
			return nuance({ 214, 190, 134 }, 0.72 + 0.35 * abs(sin(s * 90)))
		end, 8, 3)
		for _, x in { -2.6, -0.9, 0.9, 2.6 } do
			local y = 8.95 - 1.1 * cos(x / 4.6 * pi / 2)
			for q = 0, 2 do
				boite(noir, x + (q % 2) * 0.22, y - 0.35 - q * 0.42, -0.55, 0.34, 0.46, 0.04, { 248, 246, 240 }, 0.01)
			end
		end
		return { m, noir }
	end)

	-- Ce que montre l'étal d'un petit métier, posé sur le comptoir (y = 3,1).
	local METIERS = {}
	function METIERS.taxi(m, noir, alea)
		local jaune = { 246, 196, 52 }
		boite(m, -1.7, 3.62, 0, 3.1, 0.5, 1.4, jaune, 0.12) -- maquette de taxi
		boite(m, -1.55, 4.06, 0, 1.6, 0.46, 1.2, jaune, 0.14)
		boite(noir, -1.55, 4.06, 0, 1.36, 0.3, 1.24, { 44, 60, 72 }, 0.06)
		boite(noir, -1.55, 4.06, 0, 1.64, 0.3, 0.96, { 44, 60, 72 }, 0.06)
		boite(m, -1.55, 4.42, 0, 0.62, 0.24, 0.34, { 250, 246, 232 }, 0.04)
		for k = 0, 9 do -- damier des deux côtés
			for _, d in { -1, 1 } do
				local c = if k % 2 == 0 then { 30, 30, 32 } else { 246, 244, 236 }
				boite(noir, -3.02 + k * 0.29, 3.66, d * 0.71, 0.29, 0.14, 0.04, c, 0)
			end
		end
		for _, x in { -2.7, -0.75 } do
			for _, z in { -0.62, 0.62 } do
				anneau(noir, x, 3.38, z, 0.2, 0.11, { 34, 34, 36 }, "z", 12)
				boule(m, x, 3.38, z, 0.13, 0.13, 0.1, { 206, 208, 212 }, 6)
			end
		end
		for k = 0, 2 do -- pneus empilés
			anneau(noir, 1.2, 3.32 + k * 0.4, 0.3, 0.5, 0.21, nuance({ 46, 46, 50 }, alea(0.85, 1.2)), "y", 18)
		end
		for k, z in { -0.75, 0.75 } do -- plots
			local x = 2.95 - k * 0.1
			boite(noir, x, 3.16, z, 0.85, 0.1, 0.85, { 40, 40, 44 }, 0.03)
			tourner(m, x, z, { { 3.2, 0.33 }, { 3.55, 0.25 } }, { 236, 104, 40 }, 12)
			tourner(m, x, z, { { 3.55, 0.25 }, { 3.8, 0.18 } }, { 246, 244, 238 }, 12)
			tourner(m, x, z, { { 3.8, 0.18 }, { 4.2, 0.07 } }, { 236, 104, 40 }, 12)
		end
	end
	function METIERS.facteur(m, papier, alea)
		local carton = { 190, 146, 96 }
		for _, q in
			{
				{ -2.9, 3.65, 0.3, 1.5, 1.1, 1.3 },
				{ -2.75, 4.5, 0.25, 1, 0.6, 0.9 },
				{ -1.2, 3.45, 0.5, 1.2, 0.7, 1.1 },
			}
		do -- colis ficelés
			boite(m, q[1], q[2], q[3], q[4], q[5], q[6], nuance(carton, alea(0.86, 1.1)), 0.05)
			boite(papier, q[1], q[2], q[3], q[4] + 0.03, q[5] + 0.03, 0.1, { 236, 226, 200 }, 0)
			boite(papier, q[1], q[2], q[3], 0.1, q[5] + 0.03, q[6] + 0.03, { 236, 226, 200 }, 0)
		end
		for pile = 0, 1 do -- lettres
			for k = 0, 8 do
				local x, z = 0.3 + pile * 1.25 + alea(-0.07, 0.07), -0.2 + alea(-0.07, 0.07)
				local c = ({ { 250, 246, 236 }, { 214, 228, 244 }, { 248, 226, 190 } })[(k + pile) % 3 + 1]
				boite(papier, x, 3.16 + k * 0.085, z, 1.05, 0.07, 0.7, c, 0)
			end
			boite(m, 0.55 + pile * 1.25, 3.96, -0.35, 0.18, 0.03, 0.2, { 206, 62, 56 }, 0)
		end
		tourner(
			m,
			3,
			0.2,
			{ { 3.1, 0.62 }, { 3.5, 0.78 }, { 4.1, 0.6 }, { 4.35, 0.42 }, { 4.6, 0.6 } },
			{ 96, 126, 170 },
			14
		)
		anneau(papier, 3, 4.34, 0.2, 0.44, 0.06, { 236, 226, 200 }, "y", 14)
	end
	function METIERS.jardinier(m, vert, alea)
		local terre = { 196, 104, 66 }
		for k = 0, 3 do -- plantes en pot
			local x, z = -3.1 + k * 1.25, if k % 2 == 0 then 0.45 else -0.35
			tourner(
				m,
				x,
				z,
				{ { 3.1, 0.3 }, { 3.62, 0.44 }, { 3.64, 0.52 }, { 3.82, 0.52 } },
				nuance(terre, alea(0.88, 1.1)),
				14
			)
			local fleur = ({ { 236, 92, 110 }, { 250, 206, 84 }, { 160, 120, 214 }, { 250, 240, 236 } })[k + 1]
			for q = 0, 10 do
				local a, l = q * 2.39996 + k, alea(0.5, 0.85)
				local px, pz = cos(a), sin(a)
				local h = 3.8 + l * (0.7 + 0.5 * ((q * 0.37) % 1))
				tube(vert, {
					{ x, 3.78, z, 0.05 },
					{ x + px * l * 0.35, (3.78 + h) / 2 + 0.12, z + pz * l * 0.35, 0.1 },
					{ x + px * l * 0.62, h, z + pz * l * 0.62, 0.02 },
				}, 0.08, nuance({ 92, 150, 66 }, alea(0.75, 1.2)), 5, 2)
				if q % 3 == 0 then
					boule(m, x + px * l * 0.62, h, z + pz * l * 0.62, 0.17, 0.12, 0.17, fleur, 6)
				end
			end
		end
		local acier = { 92, 150, 170 } -- arrosoir
		tourner(m, 2.3, 0, { { 3.1, 0.5 }, { 3.2, 0.54 }, { 3.95, 0.5 }, { 4.02, 0.4 } }, acier, 16)
		tube(m, { { 2.72, 3.4, 0, 0.12 }, { 3.2, 3.85, 0, 0.1 }, { 3.5, 4.2, 0, 0.08 } }, 0.1, acier, 8, 2)
		boule(m, 3.56, 4.25, 0, 0.2, 0.16, 0.2, nuance(acier, 0.8), 8)
		tube(
			m,
			{ { 1.85, 3.4, 0 }, { 1.5, 3.75, 0 }, { 1.62, 4.25, 0 }, { 2.05, 4.35, 0 }, { 2.3, 4, 0 } },
			0.06,
			acier,
			7,
			3
		)
	end

	ajouter("etal", function(plan)
		local bois, toile, fruits = chose("Wood"), chose("Carpet"), chose(nil, 0.03)
		local alea = hasard(plan.graine or 2)
		local b, a, loin = plan.bois, plan.couleur, U.loin()
		for k = 0, 3 do
			poutre(
				bois,
				{ -4, 3, -1.35 + k * 0.9 },
				{ 4, 3, -1.35 + k * 0.9 },
				0.86,
				0.2,
				veine(nuance(b, 0.95 + 0.06 * (k % 3)), k)
			)
		end
		for k = 0, 9 do
			poutre(
				bois,
				{ -3.62 + k * 0.805, 0.15, -1.66 },
				{ -3.62 + k * 0.805, 2.9, -1.66 },
				0.76,
				0.12,
				veine(nuance(b, 0.82 + 0.07 * (k % 3)), k * 3)
			)
		end
		for _, x in { -3.8, 3.8 } do
			for _, z in { -1.6, 2.6 } do
				tube(
					bois,
					{ { x, 0, z }, { x, if z < 0 then 7.02 else 8.12, z } },
					0.17,
					veine(nuance(b, 0.78), x + z),
					8,
					3
				)
			end
		end
		nappe(toile, 30, 8, 0.07, function(u, v) -- toile rayée, creusée, bord festonné
			local raie = floor(u * 9.999) % 2 == 0
			return nuance(if raie then a else { 240, 234, 220 }, 1 - 0.1 * v)
		end, function(u, v)
			local x = (u - 0.5) * 9
			if v > 0.87 then -- volant qui tombe devant
				local q = (v - 0.75) / 0.25
				return x, 6.98 - q * (0.55 + 0.34 * abs(sin(u * pi * 10))), -3.05 - 0.08 * q
			end
			local q = v / 0.75
			return x, 8.35 - q * 1.35 - 0.26 * sin(q * pi) * (0.6 + 0.4 * abs(sin(u * pi * 2))), 3.3 - q * 6.35
		end, { 10, 8 })
		if METIERS[plan.contenu] then
			local details = chose(nil, 0.05)
			METIERS[plan.contenu](fruits, details, alea)
			return { bois, toile, fruits, details }
		end
		local SORTES = { { 204, 56, 44 }, { 236, 152, 44 }, { 124, 168, 66 }, { 240, 206, 84 } }
		for k = 0, 3 do -- cageots inclinés, garnis
			local x = -3 + k * 2
			for _, z in { -1.15, 1.05 } do
				poutre(bois, { x - 0.88, 3.3, z }, { x + 0.88, 3.3, z }, 0.09, 0.42, nuance(b, 1.25), nil, 0.02)
			end
			for _, q in { -0.88, 0.88 } do
				poutre(bois, { x + q, 3.3, -1.15 }, { x + q, 3.3, 1.05 }, 0.09, 0.42, nuance(b, 1.2), nil, 0.02)
			end
			-- de loin, quatre gros fruits par cageot valent seize petits
			local cote, gros = if loin then 1 else 3, if loin then 1.75 else 1
			for i = 0, cote do
				for j = 0, cote do
					local r = alea(0.23, 0.28) * gros
					local y = 3.36 + alea(0, 0.14) + 0.12 * sin((i + 0.5) / (cote + 1) * pi)
					boule(
						fruits,
						x - 0.62 + (i + 0.5) * 1.64 / (cote + 1) - 0.205 + alea(-0.05, 0.05),
						y,
						-0.84 + (j + 0.5) * 2.12 / (cote + 1) - 0.265,
						r,
						r * 0.93,
						r,
						nuance(SORTES[k + 1], alea(0.82, 1.14)),
						6
					)
				end
			end
		end
		return { bois, toile, fruits }
	end)

	----------------------------------------------------------------------------
	-- Ce que l'on voit de près en se promenant : borne des lieux, haies, lianes, cabines
	----------------------------------------------------------------------------

	-- Borne d'un lieu : pierre dressée sur un socle à degrés, monture de bronze autour du cristal.
	ajouter("stele", function(plan)
		local m, metal = chose("Slate"), chose("Metal", 0.12)
		local c, bronze = plan.couleur, { 146, 104, 54 }
		local function pierre(_, _, x, y, z)
			return nuance(c, 0.78 + 0.3 * bruit(x * 1.9, y * 1.5, z * 1.9) + 0.14 * bruit(x * 7, y * 7, z * 7))
		end
		tourner(m, 0, 0, { { -0.5, 2.5 }, { 0.22, 2.46 }, { 0.32, 2.34 }, { 0.36, 1.8 } }, pierre, 12)
		tourner(m, 0, 0, { { 0.3, 1.86 }, { 0.62, 1.82 }, { 0.72, 1.7 }, { 0.76, 1 } }, pierre, 10)
		local pts = {}
		for k = 0, 6 do
			local t = k / 6
			local l = 1.12 - 0.3 * t + 0.05 * sin(k * 2.3)
			table.insert(pts, { 0.04 * sin(k * 1.7), 0.7 + 4 * t, 0.03 * cos(k * 2.1), l, l * 0.6 })
		end
		peau(m, pts, { couleur = pierre, cotes = 16, pas = 1, bout = 0.12, carre = 2.2 })
		-- rose des vents et cartouche de bronze, du côté où l'on arrive (+Z)
		do
			local z = 0.72
			anneau(metal, 0, 3.3, z, 0.42, 0.045, bronze, "z", 10)
			for k = 0, 3 do
				local a = k * pi / 2
				poutre(
					metal,
					{ 0, 3.3, z + 0.02 },
					{ sin(a) * 0.6, 3.3 + cos(a) * 0.6, z + 0.02 },
					0.13,
					0.05,
					nuance(bronze, 1.2),
					{ 0, 0, 1 },
					0.02
				)
			end
			poutre(metal, { -0.62, 2.1, 0.74 }, { 0.62, 2.1, 0.74 }, 0.5, 0.06, bronze, { 0, 0, 1 }, 0.02)
		end
		tourner(metal, 0, 0, { { 4.6, 0.62 }, { 4.75, 0.66 }, { 4.86, 0.5 }, { 4.95, 0.3 } }, bronze, 10)
		for k = 0, 3 do
			local a = k * pi / 2 + pi / 4
			local x, z = cos(a), sin(a)
			tube(metal, {
				{ x * 0.42, 4.8, z * 0.42 },
				{ x * 0.72, 5.2, z * 0.72 },
				{ x * 0.74, 5.8, z * 0.74 },
				{ x * 0.4, 6.4, z * 0.4, 0.03 },
			}, 0.065, nuance(bronze, 1.1), 5, 1)
		end
		return { m, metal }
	end)

	-- Feuille plaquée, tournée vers -Z : six petites faces, cœur en avant.
	local function feuille(m, x, y, z, r, c)
		local milieu = sommet(m, x, y, z - r * 0.45, nuance(c, 1.12))
		local bord = {}
		for k = 0, 5 do
			local a = k * pi / 3
			local l = r * (if k % 2 == 0 then 1.12 else 0.84)
			bord[k] = sommet(m, x + cos(a) * l, y + sin(a) * l, z, nuance(c, 0.8))
		end
		for k = 0, 5 do
			triangle(m, milieu, bord[(k + 1) % 6], bord[k])
		end
	end

	-- Haie de `long` studs selon Z, `haut` studs : un cœur sombre et des touffes serrées.
	ajouter("haie", function(plan) -- un cœur sombre taillé au carré, couvert de vraies feuilles
		local coeur, m = chose(), chose(nil, 0.03)
		local L, H, c = plan.long, plan.haut, plan.couleur
		local g = plan.graine or 1
		local alea = hasard(g + L)
		local loin = U.loin()
		local pts = {}
		local n = max(8, floor(L / (if loin then 6 else 2.5))) -- sous 90 faces, un objet lointain serait refait en entier
		local function demi(z) -- demi-largeur
			return 0.78 + 0.07 * sin(z * 1.3 + g) + 0.04 * sin(z * 2.9)
		end
		for k = 0, n do
			local z = -L / 2 + L * k / n
			local r = demi(z) - (if loin then 0 else 0.08)
			table.insert(pts, { 0, H * 0.47, z, r, H * (0.5 + 0.02 * sin(k * 2.3 + g)) - (if loin then 0 else 0.08) })
		end
		peau(coeur, pts, {
			couleur = function(_, _, x, y, z)
				local t = bruit(x * 3 + g, y * 3, z * 3)
				return nuance(c, if loin then 0.72 + 0.5 * t + 0.2 * lisse(H * 0.4, H, y) else 0.74 + 0.24 * t)
			end,
			cotes = if loin then 15 else 10,
			pas = 1,
			bout = 0.3,
			carre = 3.4,
		})
		if loin then
			return { coeur }
		end
		-- feuilles pliées, posées comme des tuiles sur les deux flancs et le dessus ; jeunes pousses claires en haut
		local facette = Chair.atelier.facette
		local tour = H * 2 + 1.5
		for k = 0, floor(L * tour * 6 * max(0.4, U.finesse())) do
			local z = -L / 2 + L * ((k * 0.618034) % 1)
			local s = alea(0, tour)
			local x, y, nx, ny
			local w = demi(z)
			local nz, bout = 0, if k % 14 == 0 then -1 elseif k % 14 == 7 then 1 else 0
			if bout ~= 0 then -- les deux bouts de la haie
				x, y, z, nx, ny, nz = alea(-w, w), alea(0.1, 0.95) * H, bout * (L / 2 + 0.1), 0, 0.25, bout
			elseif s < H * 2 then
				nx, ny = if s < H then -1 else 1, 0.25
				x, y = nx * w, s % H
			else
				nx, ny = alea(-0.4, 0.4), 1
				x, y = (s - H * 2 - 0.75) / 0.75 * w, H * 0.97
			end
			local a, l = alea(-0.9, 0.9), alea(0.5, 0.78)
			local sort = alea(0.02, 0.16)
			-- `t` : vers la pointe de la feuille, `b` : en travers
			local tx, ty, tz
			if bout ~= 0 then
				tx, ty, tz = sin(a), cos(a), bout * 0.1
			elseif s < H * 2 then
				tx, ty, tz = nx * 0.1, cos(a), sin(a)
			else
				tx, ty, tz = cos(a * 3.4), 0.2, sin(a * 3.4)
			end
			local q = sqrt(tx * tx + ty * ty + tz * tz)
			tx, ty, tz = tx / q, ty / q, tz / q
			local bx, by, bz = ny * tz - nz * ty, nz * tx - nx * tz, nx * ty - ny * tx
			local teinte = nuance(
				meler(c, { 150, 176, 82 }, 0.35 * lisse(H * 0.55, H, y)),
				alea(0.86, 1.34) + 0.25 * lisse(0, H, y)
			)
			local function point(u, v, e)
				return {
					x + tx * u * l + bx * v * l + nx * e,
					y + ty * u * l + by * v * l + ny * e,
					z + tz * u * l + bz * v * l + nz * e,
				}
			end
			for _, d in { -1, 1 } do
				facette(
					m,
					if d < 0 then teinte else nuance(teinte, 0.86),
					nx,
					ny,
					nz,
					point(-0.4, 0, sort * 0.3),
					point(0.2, d * 0.36, sort + 0.07),
					point(0.8, 0, sort + 0.02)
				)
			end
		end
		return { coeur, m }
	end)

	-- Lierre plaqué contre un mur (dehors vers -Z) : tiges qui montent, feuilles en écailles.
	ajouter("lierre", function(plan)
		local m = chose("Carpet")
		local alea = hasard(plan.graine or 1)
		local c, large, haut = plan.couleur, plan.large, plan.haut
		for k = 0, 4 do
			local x, f = (k - 2) / 2 * large * 0.8, alea(0, 6)
			local h = haut * alea(0.7, 1.05)
			local function tige(t)
				return x * (1 - 0.3 * t) + 0.35 * sin(f + t * 5), 0.1 + h * t
			end
			local pts = {}
			for q = 0, 4 do
				local a, b = tige(q / 4)
				table.insert(pts, { a, b, -0.08, (if U.loin() then 0.05 else 0.08) * (1.1 - 0.7 * q / 4) })
			end
			tube(m, pts, 0.08, { 84, 66, 46 }, 5, 1)
			local nb = floor(h * (if U.loin() then 0.9 else 4))
			for q = 0, nb do
				local t = q / nb
				local a, b = tige(t)
				feuille(
					m,
					a + alea(-0.6, 0.6) * (1.15 - 0.6 * t),
					b + alea(-0.2, 0.2),
					-0.08 - alea(0, 0.2),
					alea(0.3, 0.55) * (1.1 - 0.4 * t),
					nuance(c, alea(0.66, 1.24))
				)
			end
		end
		return { m }
	end)

	-- Rideau de lianes accroché à `haut` studs, qui tombe jusqu'à y = 0.
	ajouter("lianes", function(plan)
		local m = chose("Carpet")
		local alea = hasard(plan.graine or 1)
		local c = plan.couleur
		for n = 1, 7 do
			local x, h, f = alea(-1.5, 1.5), plan.haut * (if n == 1 then 0.98 else alea(0.45, 0.95)), alea(0, 6)
			local pts = {}
			for k = 0, 6 do
				local t = k / 6
				table.insert(
					pts,
					{ x + 0.22 * sin(f + t * 5), plan.haut + 0.2 - h * t, 0.1 * cos(f + t * 4), 0.07 * (1 - 0.6 * t) }
				)
			end
			tube(m, pts, 0.07, nuance(c, 0.6), 5, 1)
			for k = 0, floor(h * (if U.loin() then 0.7 else 1.7)) do
				local t = k / max(1, floor(h * (if U.loin() then 0.7 else 1.7)))
				feuille(
					m,
					x + 0.22 * sin(f + t * 5) + alea(-0.22, 0.22),
					plan.haut + 0.1 - h * t,
					0.1 * cos(f + t * 4) - alea(0, 0.2),
					alea(0.2, 0.4) * (1 - 0.35 * t),
					nuance(c, alea(0.75, 1.25))
				)
			end
		end
		return { m }
	end)

	-- Cloche de départ d'une course : deux poteaux, un petit toit de couleur, la cloche de bronze dessous.
	ajouter("cloche", function(plan)
		local bois, metal, socle = chose("Wood"), chose("Metal", 0.15), chose("Slate")
		local b, bronze = plan.bois, { 196, 146, 66 }
		tourner(socle, 0, 0, { { -0.4, 1.25 }, { 0.16, 1.22 }, { 0.26, 1.1 }, { 0.28, 0.2 } }, function(_, _, x, y, z)
			return nuance(plan.pierre, 0.82 + 0.3 * bruit(x * 3, y * 3, z * 3))
		end, 10, 1)
		for _, d in { -1, 1 } do
			boite(bois, d * 0.72, 1.85, 0, 0.24, 3.3, 0.24, nuance(b, 0.92))
			poutre(bois, { d * 0.72, 2.75, 0 }, { d * 0.3, 3.3, 0 }, 0.14, 0.14, nuance(b, 0.8), { 0, 0, 1 }, 0.02)
			-- un pan du toit
			poutre(
				bois,
				{ 0, 3.98, 0 },
				{ d * 1.15, 3.42, 0 },
				1.5,
				0.12,
				nuance(plan.couleur, 1 - 0.06 * d),
				{ 0, 1, 0 },
				0.03
			)
		end
		boite(bois, 0, 3.36, 0, 1.9, 0.24, 0.26, nuance(b, 0.84))
		tourner(metal, 0, 0, {
			{ 2.02, 0.5 },
			{ 2.08, 0.56 },
			{ 2.2, 0.48 },
			{ 2.55, 0.34 },
			{ 2.88, 0.28 },
			{ 3.04, 0.16 },
			{ 3.2, 0.05 },
		}, bronze, 14, 1)
		boule(metal, 0, 1.98, 0, 0.13, 0.13, 0.13, nuance(bronze, 0.7), 6)
		tube(bois, { { 0, 1.9, 0 }, { 0.03, 1.6, 0.04 }, { 0, 1.25, 0 } }, 0.045, { 226, 206, 160 }, 5, 1) -- la corde
		return { bois, metal, socle }
	end)

	-- Départ de course : deux mâts tournés, une banderole qui pend et son damier, des fanions.
	ajouter("banderole", function(plan)
		local bois, toile, socle = chose("Wood"), chose("Carpet"), chose("Slate")
		local L, b, c = plan.large, plan.bois, plan.couleur
		local function creux(u) -- la toile pend entre les deux mâts
			return -0.9 * (1 - (2 * u - 1) ^ 2)
		end
		for _, d in { -1, 1 } do
			local x = d * L
			tourner(bois, x, 0, { { -0.2, 0.55 }, { 1.2, 0.52 }, { 12.8, 0.38 } }, function(_, _, a, y, e)
				return nuance(b, 0.8 + 0.4 * bruit(a * 5, y * 0.7, e * 5))
			end, 9, 1)
			tourner(bois, x, 0, { { 12.7, 0.3 }, { 13, 0.68 }, { 13.5, 0.66 }, { 13.9, 0.08 } }, c, 9)
			for k = 0, 0 do -- cordage
				anneau(bois, x, 1.5 + k * 0.2, 0, 0.55, 0.16, { 196, 172, 128 }, "y", 9)
			end
			for k = 0, (if U.loin() then 0 else 4) do -- pierres qui calent le mât
				local a = k * pi / 2.5
				boule(
					socle,
					x + (if U.loin() then 0 else cos(a) * 0.95),
					0.12,
					if U.loin() then 0 else sin(a) * 0.95,
					if U.loin() then 1.3 else 0.5,
					0.42,
					if U.loin() then 1.35 else 0.46,
					nuance(plan.pierre, 0.84 + 0.08 * (k % 4)),
					5
				)
			end
		end
		-- la bande de couleur, puis deux rangs de damier cousus dessous
		nappe(toile, 14, 2, 0.06, function(u, v)
			return nuance(c, 0.86 + 0.16 * bruit(u * 9, v * 3, 1))
		end, function(u, v)
			return -L + 0.4 + u * (2 * L - 0.8), 12.4 + creux(u) - v * 2.4, 0.22 * sin(u * 11) * (0.3 + v)
		end)
		local n = if U.loin() then 6 else 12
		for k = 0, n - 1 do
			for r = 0, 1 do
				local u0, u1 = k / n, (k + 1) / n
				nappe(toile, 2, 1, 0.05, if (k + r) % 2 == 0 then { 240, 238, 232 } else { 34, 34, 38 }, function(u, v)
					local w = u0 + (u1 - u0) * u
					return -L + 0.4 + w * (2 * L - 0.8),
						10 + creux(w) - (r + v) * 0.62,
						0.22 * sin(w * 11) * (1.3 + 0.26 * (r + v))
				end)
			end
		end
		return { bois, toile, socle }
	end)

	-- Grand bassin de la place : margelle moulurée, vasques et bouton de pierre. L'eau reste une pièce.
	ajouter("bassin", function(plan)
		local m, fer = chose("Marble", 0.08), chose("Metal", 0.15)
		local c = plan.couleur
		local function marbre(_, _, x, y, z)
			local v = abs(bruit(x * 0.5, y * 0.9, z * 0.5) - 0.5) * 2
			return nuance(c, 0.82 + 0.2 * lisse(0.02, 0.22, v) + 0.06 * bruit(x * 3, y * 3, z * 3))
		end
		tourner(m, 0, 0, {
			{ 0, 16.8 },
			{ 0.5, 16.8 },
			{ 0.6, 16.3 },
			{ 1, 15.9 },
			{ 1.9, 15.9 },
			{ 2.05, 16.5 },
			{ 2.4, 16.6 },
			{ 2.5, 16.3 },
			{ 2.5, 14.8 },
			{ 2.2, 14.5 },
			{ 0.9, 14.4 },
		}, function(q, w, x, y, z) -- au fond, une mosaïque bleue
			if y < 0.95 and x * x + z * z < 215 then
				return { 74, 150, 172 }
			end
			return marbre(q, w, x, y, z)
		end, if U.loin() then 40 else 36)
		-- fût au milieu des trois dauphins (sculptés dans Blender), qui portent la vasque sur leur queue
		tourner(m, 0, 0, { { 0.8, 2.6 }, { 1.3, 2.4 }, { 1.7, 1 }, { 4.4, 0.8 }, { 5.6, 1.5 }, { 6.2, 3 } }, marbre, 12)
		for k = 0, 2 do
			local d = sculpture(Chair.statues.dauphin, "Marble", function(x, y, z)
				return marbre(0, 0, x + k * 7, y, z)
			end, { 1.12, 1.06, 1.12 })
			local ca, sa = cos(k * 2 * pi / 3), sin(k * 2 * pi / 3)
			local base = m.nb
			for i = 1, d.nb do
				local j = i * 3
				local x, z = d.p[j - 2], d.p[j]
				U.sommet(m, x * ca + z * sa, d.p[j - 1] + 0.75, z * ca - x * sa, { 0, 0, 0 })
				local n, nz = d.n[j - 2], d.n[j]
				local q = (base + i) * 3
				m.n[q - 2], m.n[q - 1], m.n[q] = n * ca + nz * sa, d.n[j - 1], nz * ca - n * sa
				m.c[q - 2], m.c[q - 1], m.c[q] = d.c[j - 2], d.c[j - 1], d.c[j]
			end
			for _, i in d.t do
				table.insert(m.t, base + i)
			end
		end
		-- vasque godronnée comme un coquillage, puis la petite, et une pomme de pin d'où sort le jet
		local COTES = if U.loin() then 16 else 48
		local function vasque(profil, godrons, creux)
			for j = 1, #profil do
				for i = 0, COTES - 1 do
					local a = i / COTES * 2 * pi
					local r = profil[j][2] * (1 + creux * (profil[j][3] or 0) * (abs(cos(a * godrons / 2)) - 0.5))
					local x, y, z = cos(a) * r, profil[j][1], sin(a) * r
					U.sommet(m, x, y, z, nuance(marbre(0, 0, x, y, z), 0.9 + 0.1 * abs(cos(a * godrons / 2))))
				end
			end
			local debut = m.nb - #profil * COTES
			for j = 0, #profil - 2 do
				for i = 0, COTES - 1 do
					local a, b = debut + j * COTES + i + 1, debut + j * COTES + (i + 1) % COTES + 1
					U.triangle(m, a, a + COTES, b + COTES)
					U.triangle(m, a, b + COTES, b)
				end
			end
		end
		vasque({
			{ 5.9, 1.2 },
			{ 6.1, 3.2, 1 },
			{ 6.6, 5.4, 1 },
			{ 7.3, 6.7, 1 },
			{ 7.65, 7, 0.4 },
			{ 7.75, 6.7 },
			{ 7.3, 6.2 },
			{ 7, 0.6 },
		}, 12, if U.loin() then 0 else 0.14)
		tourner(m, 0, 0, { { 6.8, 1.1 }, { 7.3, 0.7 }, { 8.2, 0.55 }, { 8.6, 0.8 } }, marbre, 10)
		-- l'eau : un filet à chaque creux du coquillage, un jet dans le bec de chaque dauphin
		local eau = chose("Glass", 0, 0.45)
		if not U.loin() then
			for k = 0, 11 do
				local a = (k + 0.5) * pi / 6
				local x, z = cos(a), sin(a)
				tube(eau, {
					{ x * 6.5, 7.7, z * 6.5, 0.16 },
					{ x * 7.1, 7.5, z * 7.1, 0.16 },
					{ x * 7.6, 5.4, z * 7.6, 0.13 },
					{ x * 7.9, 1.7, z * 7.9, 0.2 },
				}, 0.15, { 206, 234, 244 }, 5, 1)
			end
			for k = 0, 2 do
				local a = k * 2 * pi / 3
				local x, z = -sin(a), -cos(a)
				tube(eau, {
					{ x * 4.7, 2.1, z * 4.7, 0.12 },
					{ x * 6.4, 3.3, z * 6.4, 0.13 },
					{ x * 8.4, 3.3, z * 8.4, 0.14 },
					{ x * 10.2, 1.7, z * 10.2, 0.2 },
				}, 0.14, { 206, 234, 244 }, 5, 2)
			end
		end
		return { m, fer, eau }
	end)

	-- Mât d'antenne en treillis, trois montants et leurs croisillons, bandes rouges et blanches.
	ajouter("mat", function(plan)
		local m = chose("Metal", 0.08)
		local H = plan.haut
		local function coin(k, y)
			local r = 1.05 * (1 - 0.62 * y / H)
			local a = k * 2 * pi / 3
			return { cos(a) * r, y, sin(a) * r }
		end
		local etages = 12
		for e = 0, etages - 1 do
			local y0, y1 = e * H / etages, (e + 1) * H / etages
			local c = if floor(e / 2) % 2 == 0 then { 190, 58, 46 } else { 232, 232, 228 }
			for k = 0, 2 do
				tube(m, { coin(k, y0), coin(k, y1) }, 0.1, c, 6, 1)
				tube(m, { coin(k, y0), coin(k + 1, y1) }, 0.05, nuance(c, 0.9), 5, 1)
				tube(m, { coin(k, y1), coin(k + 1, y1) }, 0.05, nuance(c, 0.9), 5, 1)
			end
		end
		for k = 0, 2 do -- anémomètre et antennes
			local a = k * 2.1
			local y = H * (0.6 + 0.12 * k)
			tube(m, { { 0, y, 0 }, { cos(a) * 1.9, y, sin(a) * 1.9 } }, 0.05, { 210, 212, 212 }, 5, 1)
			boule(m, cos(a) * 1.9, y, sin(a) * 1.9, 0.26, 0.3, 0.26, { 236, 236, 234 }, 8)
		end
		poutre(m, { 0, -0.6, 0 }, { 0, 0.3, 0 }, 3, 3, { 150, 150, 148 }, nil, 0.1)
		return { m }
	end)

	-- Coupole blanche à facettes, sur son tambour : elle abrite une antenne.
	ajouter("coupole", function()
		local m, fer = chose("SmoothPlastic", 0.03), chose("Metal", 0.08)
		local function blanc(_, _, x, y, z)
			local a = math.atan2(z, x) / pi * 8
			local joint = min(abs(a - floor(a + 0.5)) * 5, abs(y / 2.2 - floor(y / 2.2 + 0.5)) * 9)
			return nuance({ 226, 229, 232 }, 0.8 + 0.2 * lisse(0, 0.35, joint) + 0.05 * bruit(x, y, z))
		end
		local pts = { { -0.6, 4.6 }, { 1, 4.62 }, { 2.4, 4.62 }, { 3.8, 4.62 }, { 5, 4.6 } }
		for k = 1, 9 do
			local a = k / 9.3 * pi / 2
			table.insert(pts, { 5 + 4.6 * sin(a), 4.6 * cos(a) })
		end
		tourner(m, 0, 0, pts, blanc, 32, 1)
		tourner(fer, 0, 0, { { 4.8, 4.66 }, { 4.84, 4.8 }, { 5.12, 4.8 }, { 5.16, 4.62 } }, { 86, 90, 94 }, 32)
		poutre(fer, { 0, 0, -4.66 }, { 0, 4, -4.66 }, 2.3, 0.3, { 92, 98, 104 }, { 0, 0, 1 }, 0.05)
		tube(fer, { { 0.8, 1.8, -4.88 }, { 0.8, 2.6, -4.88 } }, 0.06, { 210, 210, 208 }, 6, 1)
		return { m, fer }
	end)

	-- Cabine de chantier ou de recherche : tôle nervurée, porte, fenêtres des deux côtés, perron.
	ajouter("cabine", function(plan)
		local tole, fer, verre = chose("Metal", 0.04), chose("Metal", 0.1), chose("Glass", 0.25, 0.1)
		local c, sombre = plan.couleur, { 74, 78, 82 }
		local X, Z, B0, H = 7.3, 5.3, 1.4, 9.2
		local function peinte(_, _, x, y, z) -- coulures vers le bas, tôle un peu passée
			return nuance(c, 0.86 + 0.16 * lisse(B0, B0 + 3, y) + 0.12 * (bruit(x * 1.4, y * 0.3, z * 1.4) - 0.5))
		end
		poutre(tole, { -X, (B0 + H) / 2, 0 }, { X, (B0 + H) / 2, 0 }, Z * 2, H - B0, peinte, nil, 0.05)
		local function nervure(x, z, haut0, haut1)
			poutre(tole, { x, haut0, z }, { x, haut1, z }, 0.3, 0.3, peinte, nil, 0.08)
		end
		local FEN = { { -4.4, 1.5 }, { 0, 1.5 }, { 4.4, 1.5 } } -- centre, demi-largeur
		for _, d in { -1, 1 } do
			for k = 0, 19 do
				local x = -X + 0.4 + k * (2 * X - 0.8) / 19
				local dans = nil
				for n, f in FEN do
					if abs(x - f[1]) < f[2] + 0.1 then
						dans = n
					end
				end
				if dans == 2 and d == -1 then
					nervure(x, d * Z, 8.4, H - 0.2) -- au-dessus de la porte
				elseif dans then
					nervure(x, d * Z, B0 + 0.2, 4.6)
					nervure(x, d * Z, 7.8, H - 0.2)
				else
					nervure(x, d * Z, B0 + 0.2, H - 0.2)
				end
			end
			for k = 0, 13 do
				nervure(d * X, -Z + 0.4 + k * (2 * Z - 0.8) / 13, B0 + 0.2, H - 0.2)
			end
			for n, f in FEN do
				if n ~= 2 or d == 1 then
					local z = d * (Z + 0.12)
					for _, y in { 4.7, 7.7 } do
						poutre(fer, { f[1] - f[2], y, z }, { f[1] + f[2], y, z }, 0.4, 0.22, sombre, nil, 0.04)
					end
					for _, q in { -f[2], 0, f[2] } do
						poutre(fer, { f[1] + q, 4.7, z }, { f[1] + q, 7.7, z }, 0.18, 0.36, sombre, nil, 0.03)
					end
					poutre(
						verre,
						{ f[1] - f[2], 6.2, d * (Z + 0.06) },
						{ f[1] + f[2], 6.2, d * (Z + 0.06) },
						0.1,
						3,
						{ 120, 150, 164 },
						nil,
						0.01
					)
				end
			end
		end
		-- porte, poignée, hublot et perron de caillebotis
		local z = -Z - 0.12
		poutre(fer, { 0, 1.5, z }, { 0, 8.2, z }, 3.3, 0.24, nuance(c, 0.62), { 0, 0, 1 }, 0.05)
		poutre(verre, { 0, 5.6, z - 0.14 }, { 0, 7.2, z - 0.14 }, 1.5, 0.06, { 120, 150, 164 }, { 0, 0, 1 }, 0.01)
		tube(fer, { { 1.15, 4.2, z - 0.2 }, { 1.15, 5, z - 0.2 } }, 0.07, { 206, 206, 204 }, 7, 1)
		for k = 0, 2 do
			poutre(
				fer,
				{ -1.8, 1.3 - k * 0.5, z - 1 - k * 0.9 },
				{ 1.8, 1.3 - k * 0.5, z - 1 - k * 0.9 },
				1,
				0.14,
				sombre
			)
		end
		for _, x in { -1.8, 1.8 } do
			tube(fer, { { x, 0, z - 2.9 }, { x, 3.2, z - 2.8 }, { x, 4.4, z - 0.4 } }, 0.08, { 206, 168, 60 }, 7, 3)
		end
		-- pignons : climatiseur et son ventilateur d'un côté, échelle et coffret de l'autre
		do
			local x = X + 0.62
			boite(fer, x, 5.4, 1.6, 0.95, 2.5, 3, { 214, 216, 214 }, 0.08)
			anneau(fer, x + 0.5, 5.4, 1.6, 0.92, 0.07, sombre, "x", 20)
			for k = -2, 2 do
				boite(fer, x + 0.52, 5.4 + k * 0.32, 1.6, 0.06, 0.08, 1.7, sombre, 0.01)
			end
			boite(fer, x - 0.1, 4, 1.6, 0.9, 0.16, 3.2, sombre, 0.03)
			tube(fer, { { x, 4.2, 0.3 }, { x - 0.2, 2.6, 0 }, { x - 0.35, 1.7, -0.3 } }, 0.1, sombre, 6, 2)
			for _, zb in { -2.6, -1.4 } do
				tube(fer, { { -x, 0.6, zb }, { -x, H + 1.3, zb } }, 0.08, { 206, 168, 60 }, 6, 1)
			end
			for k = 0, 8 do
				tube(fer, { { -x, 1.1 + k, -2.6 }, { -x, 1.1 + k, -1.4 } }, 0.06, { 206, 168, 60 }, 5, 1)
			end
			boite(fer, -X - 0.3, 4.6, 2.2, 0.5, 2, 1.5, { 176, 180, 180 }, 0.05)
			boite(fer, -X - 0.57, 4.9, 2.2, 0.05, 0.5, 0.5, { 236, 190, 50 }, 0.01)
		end
		-- toit débordant, poteaux d'angle, pieds, aérateurs et câble
		poutre(fer, { -X - 0.4, H + 0.15, 0 }, { X + 0.4, H + 0.15, 0 }, Z * 2 + 0.9, 0.4, sombre, nil, 0.1)
		for _, a in { -1, 1 } do
			for _, b in { -1, 1 } do
				poutre(fer, { a * X, B0 - 0.1, b * Z }, { a * X, H, b * Z }, 0.5, 0.5, nuance(c, 0.7), nil, 0.08)
				tourner(
					fer,
					a * 6,
					b * 4,
					{ { -0.5, 0.7 }, { 0.2, 0.7 }, { 0.3, 0.32 }, { B0 + 0.1, 0.3 } },
					sombre,
					10
				)
			end
			tourner(
				fer,
				a * 3.4,
				1.6,
				{ { H + 0.2, 0.36 }, { H + 1.1, 0.36 }, { H + 1.15, 0.68 }, { H + 1.4, 0.6 }, { H + 1.6, 0.1 } },
				{ 176, 180, 182 },
				12
			)
		end
		return { tole, fer, verre }
	end)

	----------------------------------------------------------------------------
	-- La rue
	----------------------------------------------------------------------------

	ajouter("borne", function()
		local m = chose("Metal", 0.08)
		local r = { 196, 44, 36 }
		tourner(m, 0, 0, {
			{ 0, 0.58 },
			{ 0.16, 0.58 },
			{ 0.26, 0.44 },
			{ 0.4, 0.36 },
			{ 1.7, 0.35 },
			{ 1.78, 0.46 },
			{ 1.95, 0.46 },
			{ 2.05, 0.38 },
			{ 2.4, 0.3 },
			{ 2.6, 0.12 },
		}, r, 18, 2)
		local laiton, rougeVif = { 196, 170, 104 }, nuance(r, 1.12)
		tourner(m, 0, 0, { { 2.56, 0.13 }, { 2.62, 0.15 }, { 2.78, 0.13 }, { 2.82, 0.06 } }, laiton, 5, 1) -- écrou
		for k = 0, 7 do -- boulons de la bride
			local a = k * pi / 4
			boule(m, sin(a) * 0.49, 0.2, cos(a) * 0.49, 0.05, 0.05, 0.05, laiton, 6)
			boule(m, sin(a) * 0.41, 1.99, cos(a) * 0.41, 0.045, 0.045, 0.045, laiton, 6)
		end
		-- prises d'eau : collier rouge, bouchon de laiton à écrou, petite chaîne
		local function prise(dx, dz, y, e, long)
			local function p(d, f)
				return { dx * d, y, dz * d, e * f, e * f }
			end
			local o = { cotes = 14, pas = 1, bout = 0, selonX = dx ~= 0 }
			local function anneaux(c, ...)
				peau(m, { ... }, { couleur = c, cotes = o.cotes, pas = 1, bout = 0.02, selonX = o.selonX })
			end
			anneaux(r, p(0.2, 0.86), p(long * 0.72, 0.86))
			anneaux(rougeVif, p(long * 0.72, 1.08), p(long * 0.86, 1.08))
			anneaux(laiton, p(long * 0.86, 0.94), p(long * 1.02, 0.94))
			anneaux(nuance(laiton, 0.85), p(long * 1.02, 0.34), p(long * 1.16, 0.34))
		end
		prise(-1, 0, 1.38, 0.19, 0.56)
		prise(1, 0, 1.38, 0.19, 0.56)
		prise(0, -1, 1.2, 0.26, 0.6)
		return { m }
	end)

	ajouter("corbeille", function()
		local m = chose("Metal", 0.05)
		local c = { 44, 70, 56 }
		tourner(m, 0, 0, { { 0.1, 0.62 }, { 0.2, 0.68 }, { 2.7, 0.76 } }, { 20, 24, 22 }, 20)
		for k = 0, 19 do
			local a = k * pi / 10
			tube(m, {
				{ cos(a) * 0.72, 0.05, sin(a) * 0.72 },
				{ cos(a) * 0.8, 1.6, sin(a) * 0.8 },
				{ cos(a) * 0.86, 2.85, sin(a) * 0.86 },
			}, 0.05, c, 5, 2)
		end
		for _, q in { { 0.2, 0.76 }, { 1.5, 0.84 }, { 2.8, 0.9 } } do
			anneau(m, 0, q[1], 0, q[2], 0.07, c, "y", 24)
		end
		tourner(m, 0, 0, { { 2.85, 0.92 }, { 3, 0.9 }, { 3.22, 0.55 }, { 3.26, 0.36 } }, nuance(c, 1.1), 24, 2)
		boule(m, 0, 3.2, 0, 0.36, 0.08, 0.36, NOIR, 14)
		return { m }
	end)

	ajouter("lettres", function()
		local m = chose("Metal", 0.06)
		local r = { 200, 44, 38 }
		tourner(m, 0, 0, { { 0, 0.42 }, { 0.14, 0.4 }, { 0.24, 0.17 }, { 2, 0.15 } }, FER, 12)
		peau(m, {
			{ 0, 3.04, -0.68, 0.82, 1.06 },
			{ 0, 3.04, -0.6, 0.88, 1.12 },
			{ 0, 3.04, 0.55, 0.88, 1.12 },
			{ 0, 3.04, 0.65, 0.82, 1.06 },
		}, { couleur = r, cotes = 28, pas = 1, carre = 2.6, bout = 0.03 })
		boite(m, 0, 3.5, -0.74, 1.1, 0.16, 0.1, NOIR, 0.02)
		boite(m, 0, 3.72, -0.76, 1.3, 0.1, 0.14, nuance(r, 0.8), 0.03)
		boite(m, 0, 2.7, -0.73, 0.7, 0.5, 0.05, { 246, 242, 232 }, 0.02)
		return { m }
	end)

	ajouter("terrasse", function(plan) -- table de café, deux chaises, parasol
		local fer, bois, toile = chose("Metal", 0.05), chose("Wood"), chose("Carpet")
		tourner(fer, 0, 0, { { 0, 0.75 }, { 0.1, 0.72 }, { 0.2, 0.16 }, { 2.5, 0.1 } }, FER, 14)
		tourner(bois, 0, 0, { { 2.52, 1.42 }, { 2.56, 1.5 }, { 2.66, 1.5 }, { 2.7, 1.44 } }, { 238, 234, 226 }, 28)
		for k = 0, 1 do
			local debutF, debutB = fer.nb, bois.nb
			for j = 0, 4 do
				boite(bois, 0, 1.75, -0.56 + j * 0.28, 1.3, 0.09, 0.24, veine({ 176, 128, 82 }, j), 0.03)
			end
			for j = 0, 2 do
				poutre(
					bois,
					{ -0.6, 2.5 + j * 0.42, 0.78 + j * 0.05 },
					{ 0.6, 2.5 + j * 0.42, 0.78 + j * 0.05 },
					0.3,
					0.08,
					veine({ 176, 128, 82 }, j + 5),
					{ 0, -0.1, 1 },
					0.03
				)
			end
			local epais = if U.loin() then 0.075 else 0.05 -- plus fins, les pieds disparaîtraient de loin
			for _, x in { -0.62, 0.62 } do
				tube(fer, { { x, 0, -0.75 }, { x, 1.68, -0.5 } }, epais, FER, 6, 1)
				tube(fer, { { x, 0, 0.85 }, { x, 1.68, 0.62 }, { x, 3.45, 0.88 } }, epais, FER, 6, 2)
				tube(fer, { { x, 1.68, -0.6 }, { x, 1.68, 0.66 } }, 0.05, FER, 6, 1)
			end
			local cap = k * pi + 0.3
			-- dossier à l'opposé de la table
			deplacer(fer, debutF, sin(cap) * 2.5, 0, cos(cap) * 2.5, cap)
			deplacer(bois, debutB, sin(cap) * 2.5, 0, cos(cap) * 2.5, cap)
		end
		if plan.parasol then
			tube(bois, { { 0, 0, 0 }, { 0, 9.1, 0 } }, 0.09, { 232, 226, 212 }, 8, 1)
			local pts = {}
			for k = 0, 7 do
				local t = k / 7
				table.insert(pts, { 0, 7.25 + t * 1.7, 0, 4.4 * (1 - t) ^ 0.9 + 0.1, 4.4 * (1 - t) ^ 0.9 + 0.1 })
			end
			table.insert(pts, 1, { 0, 6.85, 0, 4.36, 4.36 }) -- volant
			peau(toile, pts, {
				couleur = function(_, _, x, y, z)
					local q = floor((math.atan2(x, z) / (2 * pi) + 0.5) * 8 + 0.001)
					local c = if q % 2 == 0 then plan.couleur else { 246, 242, 230 }
					return nuance(c, if y < 7.05 then 0.86 else 1)
				end,
				cotes = 48,
				pas = 1,
				bout = 0,
				net = 8,
			})
			boule(bois, 0, 9.15, 0, 0.16, 0.2, 0.16, LAITON, 8)
		end
		if not U.loin() then
			if plan.parasol then -- baleines sous la toile, bague qui les porte
				tourner(bois, 0, 0, { { 6, 0.1 }, { 6.02, 0.2 }, { 6.3, 0.2 }, { 6.32, 0.1 } }, LAITON, 10)
				for k = 0, 7 do
					local a = (k + 0.5) / 8 * 2 * pi
					tube(
						bois,
						{ { sin(a) * 0.15, 6.2, cos(a) * 0.15 }, { sin(a) * 2.6, 7.75, cos(a) * 2.6 } },
						0.035,
						{ 214, 206, 190 },
						5,
						1
					)
				end
			end
			for k = 0, 1 do -- deux tasses sur leur soucoupe, une carafe
				local a = k * pi + 0.65
				local x, z = sin(a) * 0.95, cos(a) * 0.95
				tourner(bois, x, z, { { 2.7, 0.2 }, { 2.75, 0.3 }, { 2.72, 0.12 } }, { 250, 248, 242 }, 12)
				tourner(bois, x, z, {
					{ 2.74, 0.08 },
					{ 2.82, 0.14 },
					{ 2.98, 0.18 },
					{ 2.98, 0.15 },
					{ 2.93, 0.14 },
					{ 2.93, 0 },
				}, function(_, _, qx, y, qz)
					local d = (qx - x) ^ 2 + (qz - z) ^ 2
					return if y > 2.92 and y < 2.96 and d < 0.0225 then { 92, 58, 38 } else plan.couleur
				end, 12)
			end
			tourner(bois, 0.75, -0.55, {
				{ 2.7, 0.16 },
				{ 2.74, 0.2 },
				{ 2.98, 0.2 },
				{ 3.16, 0.09 },
				{ 3.28, 0.13 },
				{ 3.26, 0.06 },
			}, { 150, 190, 200 }, 12)
		end
		return { fer, bois, toile }
	end)

	ajouter("signal", function() -- feu tricolore ; les lampes restent des pièces du jeu
		local m = chose("Metal", 0.05)
		tourner(
			m,
			0,
			0,
			{ { 0, 0.55 }, { 0.2, 0.52 }, { 0.5, 0.34 }, { 0.8, 0.26 }, { 1, 0.17 }, { 10.6, 0.14 } },
			FER,
			12
		)
		peau(m, {
			{ 0, 10.5, -0.72, 0.62, 1.7 },
			{ 0, 10.5, -0.6, 0.7, 1.8 },
			{ 0, 10.5, 0.1, 0.7, 1.8 },
			{ 0, 10.5, 0.2, 0.6, 1.7 },
		}, { couleur = { 32, 34, 36 }, cotes = 24, pas = 1, carre = 2.6, bout = 0.02 })
		for k = 1, 3 do -- visières
			local y = 12.5 - k * 1.02
			local pts = {}
			for q = 0, 8 do
				local a = q / 8 * pi
				table.insert(pts, { cos(a) * 0.46, y + sin(a) * 0.46, -0.95, 0.05, 0.3 })
			end
			if U.loin() then
				break
			end
			peau(m, pts, { couleur = { 24, 26, 28 }, cotes = 8, pas = 1 })
		end
		return { m }
	end)

	----------------------------------------------------------------------------
	-- Trésors, commerce, forge et mine
	----------------------------------------------------------------------------

	ajouter("coffre", function() -- 4,6 × 3,5 × 3 ; serrure vers -Z
		local bois, metal = chose("Wood"), chose("Metal", 0.2)
		local c, OR = { 132, 86, 50 }, { 206, 160, 74 }
		for k = 0, 3 do
			for _, d in { -1, 1 } do
				poutre(
					bois,
					{ -2.2, 0.32 + k * 0.5, d * 1.4 },
					{ 2.2, 0.32 + k * 0.5, d * 1.4 },
					0.16,
					0.48,
					veine(nuance(c, 0.86 + 0.09 * ((k + d) % 3)), k + d),
					nil,
					0.03
				)
				poutre(
					bois,
					{ d * 2.2, 0.32 + k * 0.5, -1.4 },
					{ d * 2.2, 0.32 + k * 0.5, 1.4 },
					0.16,
					0.48,
					veine(nuance(c, 0.9 + 0.07 * (k % 3)), k * 3 + d),
					nil,
					0.03
				)
			end
		end
		boite(bois, 0, 0.12, 0, 4.4, 0.16, 2.8, nuance(c, 0.7))
		for k = 0, 8 do -- couvercle bombé, lame par lame
			local a = pi * (0.04 + 0.92 * (k + 0.5) / 9)
			local y, z = 2.1 + sin(a) * 1.28, cos(a) * 1.44
			poutre(
				bois,
				{ -2.26, y, z },
				{ 2.26, y, z },
				0.52,
				0.17,
				veine(nuance(c, 0.88 + 0.1 * (k % 3)), k + 20),
				{ 0, sin(a), cos(a) },
				0.03
			)
		end
		for _, x in { -1.75, 0, 1.75 } do -- ferrures cloutées
			local arc = { { x, 0.1, 1.52, 0.26, 0.05 }, { x, 1.9, 1.52, 0.26, 0.05 } }
			for k = 0, 8 do
				local a = pi * k / 8
				table.insert(arc, { x, 2.14 + sin(a) * 1.4, cos(a) * 1.55, 0.26, 0.05 })
			end
			table.insert(arc, { x, 1.9, -1.52, 0.26, 0.05 })
			table.insert(arc, { x, 0.1, -1.52, 0.26, 0.05 })
			peau(metal, arc, { couleur = OR, cotes = 10, pas = 1, carre = 3, bout = 0 })
			for k = 0, 4 do
				boule(metal, x, 0.4 + k * 0.38, -1.58, 0.08, 0.08, 0.06, nuance(OR, 1.25), 6)
			end
		end
		boite(metal, 0, 1.95, -1.66, 0.95, 0.95, 0.16, nuance(OR, 1.1), 0.05)
		boule(metal, 0, 2.02, -1.75, 0.13, 0.13, 0.06, NOIR, 10)
		boite(metal, 0, 1.82, -1.76, 0.1, 0.3, 0.04, NOIR, 0.01)
		for _, d in { -1, 1 } do
			tube(
				metal,
				{ { d * 2.34, 1.4, -0.5 }, { d * 2.6, 1.1, -0.35 }, { d * 2.6, 1.1, 0.35 }, { d * 2.34, 1.4, 0.5 } },
				0.07,
				OR,
				7,
				3
			)
		end
		return { bois, metal }
	end)

	ajouter("autel", function(plan)
		local m = chose("Slate")
		local c = plan.couleur
		local function pierre(_, _, x, y, z)
			return nuance(c, 0.76 + 0.4 * bruit(x * 1.3, y * 1.3, z * 1.3))
		end
		for k = 0, 15 do -- dallage en couronne
			local a = k * pi / 8
			local debut = m.nb
			boite(m, 0, 0.18, -5.6, 1.98, 0.66, 2.6, nuance(c, 0.8 + 0.12 * ((k * 5) % 4) / 3), 0.12)
			deplacer(m, debut, 0, -0.1 + 0.05 * sin(k * 3), 0, a)
		end
		tourner(m, 0, 0, { { -0.4, 4.5 }, { 0.42, 4.4 }, { 0.5, 4.1 } }, pierre, 28, 2)
		tourner(m, 0, 0, {
			{ 0.4, 2.7 },
			{ 0.8, 2.5 },
			{ 1.1, 2 },
			{ 2, 1.95 },
			{ 2.3, 2.5 },
			{ 2.5, 3.5 },
			{ 2.94, 3.6 },
			{ 3, 3.4 },
		}, pierre, 32, 2)
		for k = 0, 11 do -- cannelures sculptées
			local a = k * pi / 6
			tube(
				m,
				{ { cos(a) * 2.02, 1, sin(a) * 2.02 }, { cos(a) * 2, 2.1, sin(a) * 2 } },
				0.16,
				nuance(c, 0.92),
				7,
				1
			)
		end
		return { m }
	end)

	ajouter("charrette", function(plan)
		local bois, toile, fer = chose("Wood"), chose("Carpet"), chose("Metal", 0.05)
		local b, a = plan.bois, plan.couleur
		for k = 0, 5 do
			poutre(
				bois,
				{ -5.4, 2.7, -0.7 + k * 0.92 },
				{ 5.4, 2.7, -0.7 + k * 0.92 },
				0.86,
				0.24,
				veine(nuance(b, 0.9 + 0.08 * (k % 3)), k)
			)
		end
		for _, z in { -0.95, 4.15 } do -- ridelles
			for k = 0, 2 do
				poutre(
					bois,
					{ -5.5, 3.05 + k * 0.42, z },
					{ 5.5, 3.05 + k * 0.42, z },
					0.14,
					0.36,
					veine(nuance(b, 1.02 + 0.08 * (k % 2)), k * 7 + z)
				)
			end
			for k = -2, 2 do
				poutre(bois, { k * 2.6, 2.6, z * 1.03 }, { k * 2.6, 4.2, z * 1.03 }, 0.28, 0.14, nuance(b, 0.7))
			end
		end
		tube(bois, { { -5.9, 1.9, 1.6 }, { 5.9, 1.9, 1.6 } }, 0.24, nuance(b, 0.6), 10, 1)
		for _, z in { 0.3, 2.9 } do -- brancards
			tube(
				bois,
				{ { -5, 2.5, z }, { -8, 2.3, z }, { -10.6, 1.5, z * 0.8 + 0.3, 0.12 } },
				0.18,
				nuance(b, 0.8),
				8,
				3
			)
		end
		for _, d in { -1, 1 } do -- grandes roues : jante, bandage, moyeu, rais tournés
			local x = d * 5.75
			anneau(bois, x, 1.9, 1.6, 1.72, 0.17, nuance(b, 0.72), "x", 28, 1.2)
			anneau(fer, x, 1.9, 1.6, 1.88, 0.06, { 70, 66, 64 }, "x", 28, 3)
			peau(bois, {
				{ x - 0.42, 1.9, 1.6, 0.2, 0.2 },
				{ x - 0.3, 1.9, 1.6, 0.36, 0.36 },
				{ x + 0.3, 1.9, 1.6, 0.36, 0.36 },
				{ x + 0.42, 1.9, 1.6, 0.2, 0.2 },
			}, { couleur = nuance(b, 0.62), cotes = 14, pas = 2, selonX = true })
			for k = 0, 11 do
				local q = k * pi / 6
				tube(bois, {
					{ x, 1.9 + cos(q) * 0.3, 1.6 + sin(q) * 0.3, 0.1 },
					{ x, 1.9 + cos(q) * 0.9, 1.6 + sin(q) * 0.9, 0.075 },
					{ x, 1.9 + cos(q) * 1.65, 1.6 + sin(q) * 1.65, 0.1 },
				}, 0.09, b, 7, 2)
			end
		end
		for k = -2, 2 do -- arceaux
			local arc = {}
			for q = 0, 8 do
				local t = q / 8 * pi
				table.insert(arc, { k * 2.5, 4.2 + sin(t) * 5, 1.6 + cos(t) * 2.6 })
			end
			tube(bois, arc, 0.1, nuance(b, 0.8), 7, 2)
		end
		nappe(toile, 44, 14, 0.08, function(u, _) -- bâche rayée tendue sur les arceaux
			local raie = floor(u * 10.999) % 2 == 0
			return if raie then a else { 246, 238, 220 }
		end, function(u, v)
			local x = (u - 0.5) * 10.9
			local t = (0.1 + 0.8 * v) * pi
			local creux = 1 - 0.045 * abs(sin(u * pi * 4.36))
			return x, 4.2 + sin(t) * 5.12 * creux, 1.6 + cos(t) * 2.95 * creux
		end, { 11, 1 })
		local alea = hasard(8)
		for k = 0, 4 do -- ballots ficelés, jarres
			local x = -4 + k * 2
			if k % 2 == 0 then
				peau(toile, {
					{ x - 0.9, 3.5, 2.2, 0.6, 0.5 },
					{ x - 0.5, 3.55, 2.2, 0.95, 0.75 },
					{ x + 0.5, 3.55, 2.2, 0.95, 0.75 },
					{ x + 0.9, 3.5, 2.2, 0.6, 0.5 },
				}, {
					couleur = nuance({ 196, 150, 104 }, alea(0.8, 1.15)),
					cotes = 14,
					pas = 3,
					carre = 1.6,
					selonX = true,
				})
				anneau(toile, x, 3.55, 2.2, 0.86, 0.07, { 110, 78, 52 }, "x", 16)
			else
				tourner(
					bois,
					x,
					2.3,
					{ { 2.8, 0.45 }, { 3, 0.55 }, { 3.6, 0.8 }, { 4.2, 0.6 }, { 4.45, 0.34 }, { 4.6, 0.42 } },
					({ { 172, 92, 62 }, { 70, 112, 128 } })[(k - 1) / 2 + 1],
					18,
					3
				)
			end
		end
		return { bois, toile, fer }
	end)

	ajouter("enclume", function()
		local fer, bois = chose("Metal", 0.12), chose("Wood")
		local c = { 76, 78, 86 }
		tourner(
			bois,
			0,
			0,
			{ { 0, 1.15 }, { 0.3, 1.05 }, { 1.5, 1 }, { 1.56, 0.96 } },
			veine({ 122, 88, 58 }, 2),
			16,
			2
		)
		for _, y in { 0.35, 1.2 } do
			anneau(fer, 0, y, 0, 1.04, 0.07, FER, "y", 20)
		end
		peau(fer, {
			{ 0, 1.56, 0, 1.15, 0.72 },
			{ 0, 1.8, 0, 1.05, 0.66 },
			{ 0, 2.1, 0, 0.6, 0.42 },
			{ 0, 2.4, 0, 0.62, 0.42 },
			{ 0, 2.65, 0, 1.2, 0.62 },
			{ 0, 3.05, 0, 1.6, 0.68 },
		}, { couleur = c, cotes = 20, pas = 3, carre = 2.6, bout = 0 })
		boite(fer, -0.2, 3.2, 0, 3.3, 0.4, 1.36, nuance(c, 1.2), 0.05)
		peau(fer, {
			{ 1.4, 3.1, 0, 0.62, 0.28 },
			{ 2, 3.14, 0, 0.5, 0.24 },
			{ 2.7, 3.24, 0, 0.26, 0.15 },
			{ 3.2, 3.36, 0, 0.05, 0.04 },
		}, { couleur = nuance(c, 1.15), cotes = 14, pas = 4, selonX = true })
		tube(bois, { { -1.5, 3.55, 0.3 }, { 0.6, 3.62, -0.35 } }, 0.09, { 150, 108, 70 }, 7, 1) -- marteau posé
		boite(fer, 0.75, 3.66, -0.4, 0.5, 0.46, 1.05, { 104, 106, 114 }, 0.06)
		return { fer, bois }
	end)

	ajouter("wagonnet", function(plan) -- posé sur ses rails, long de 5,6
		local fer, tas = chose("Metal", 0.06), chose("Slate")
		local function rouille(_, u, x, y, z)
			local r = bruit(x * 1.3, y * 1.6, z * 1.1) + 0.35 * bruit(x * 4, y * 4, z * 4)
			return nuance(meler({ 104, 98, 98 }, { 140, 78, 46 }, lisse(0.5, 0.95, r)), 0.9 + 0.12 * u)
		end
		for _, d in { -1, 1 } do -- caisse évasée en tôle, bord roulé
			nappe(fer, 10, 5, 0.14, function(u, v)
				return rouille(0, 0, u * 6, v * 3, d)
			end, function(u, v)
				local t = if d > 0 then u else 1 - u
				return d * (1.35 + v * 0.95), 1.2 + v * 2.2, (t - 0.5) * (4 + v * 1.7)
			end)
			nappe(fer, 8, 5, 0.14, function(u, v)
				return rouille(0, 0, u * 5, v * 3, d + 7)
			end, function(u, v)
				local t = if d > 0 then 1 - u else u
				return (t - 0.5) * 2 * (1.35 + v * 0.95), 1.2 + v * 2.2, d * (2 + v * 0.85)
			end)
			tube(fer, { { d * 2.32, 3.42, -2.85 }, { d * 2.32, 3.42, 2.85 } }, 0.12, { 96, 84, 78 }, 8, 1)
			tube(fer, { { -2.32, 3.42, d * 2.86 }, { 2.32, 3.42, d * 2.86 } }, 0.12, { 96, 84, 78 }, 8, 1)
			for _, z in { -1.4, 1.4 } do
				local x = d * 1.7
				peau(fer, {
					{ x - 0.16, 0.95, z, 0.72, 0.72 },
					{ x + 0.04, 0.95, z, 0.72, 0.72 },
					{ x + 0.05, 0.95, z, 0.62, 0.62 },
					{ x + 0.18, 0.95, z, 0.6, 0.6 },
				}, { couleur = { 74, 70, 70 }, cotes = 20, pas = 1, bout = 0 })
				boule(fer, x + d * 0.2, 0.95, z, 0.12, 0.2, 0.2, { 120, 112, 106 }, 10)
			end
			boite(fer, d * 1.2, 1.12, 0, 0.3, 0.34, 5, { 66, 60, 58 })
			tube(fer, { { 0, 1.1, d * 2.4 }, { 0, 1.1, d * 3 }, { 0, 0.9, d * 3.2 } }, 0.13, { 60, 58, 58 }, 7, 2)
		end
		boite(fer, 0, 1.2, 0, 2.7, 0.14, 4, { 84, 74, 68 })
		local alea = hasard(plan.graine or 6)
		for k = 0, 15 do -- minerai en tas
			local x, z = ((k % 4) - 1.5) * 0.95, (floor(k / 4) - 1.5) * 1.15
			local haut = 3.3 + 0.7 * (1 - (x * x + z * z) / 6)
			bloc(
				tas,
				x + alea(-0.2, 0.2),
				haut,
				z + alea(-0.2, 0.2),
				alea(0.6, 0.85),
				if k % 3 == 0 then plan.couleur else { 104, 98, 96 },
				k + 1,
				0.85,
				1
			)
		end
		return { fer, tas }
	end)

	----------------------------------------------------------------------------
	-- Tenues (repère : centre de la tête pour un chapeau, du buste pour une cape)
	----------------------------------------------------------------------------

	local CHAPEAUX = {}

	function CHAPEAUX.paille(m)
		local function tresse(_, _, x, y, z)
			local r = sqrt(x * x + z * z)
			return nuance({ 230, 198, 126 }, 0.8 + 0.26 * abs(sin(r * 26 + y * 22)))
		end
		tourner(m, 0, 0, {
			{ 0.3, 1.25 },
			{ 0.33, 1.27 },
			{ 0.44, 0.95 },
			{ 0.46, 0.7 },
			{ 0.62, 0.66 },
			{ 0.9, 0.6 },
			{ 1.06, 0.4 },
			{ 1.08, 0.1 },
		}, tresse, 32, 3)
		anneau(m, 0, 0.55, 0, 0.67, 0.05, { 176, 58, 50 }, "y", 28, 1.9)
	end

	function CHAPEAUX.bonnet(m)
		local function maille(c)
			return function(_, _, x, y, z)
				return nuance(c, 0.78 + 0.3 * abs(sin(math.atan2(x, z) * 13)) + 0.06 * sin(y * 40))
			end
		end
		tourner(
			m,
			0,
			0,
			{ { 0.16, 0.7 }, { 0.2, 0.75 }, { 0.42, 0.76 }, { 0.48, 0.72 } },
			maille({ 240, 240, 242 }),
			36,
			2
		)
		tourner(
			m,
			0,
			0,
			{ { 0.46, 0.7 }, { 0.72, 0.66 }, { 0.98, 0.5 }, { 1.14, 0.24 }, { 1.17, 0.06 } },
			maille({ 198, 54, 60 }),
			36,
			3
		)
		for k = 0, 17 do -- pompon
			local a, b = k * 2.4, -1 + 2 * (k + 0.5) / 18
			local r = sqrt(1 - b * b) * 0.17
			boule(
				m,
				cos(a) * r,
				1.32 + b * 0.17,
				sin(a) * r,
				0.11,
				0.11,
				0.11,
				nuance({ 244, 244, 246 }, 0.88 + 0.12 * (k % 2)),
				6
			)
		end
	end

	CHAPEAUX["haut"] = function(m)
		local c = { 34, 34, 41 }
		tourner(m, 0, 0, {
			{ 0.42, 1.02 },
			{ 0.44, 1.05 },
			{ 0.5, 1 },
			{ 0.5, 0.68 },
			{ 0.6, 0.62 },
			{ 1.1, 0.6 },
			{ 1.62, 0.68 },
			{ 1.68, 0.64 },
		}, function(_, _, x, y, z)
			return nuance(c, 1 + 0.5 * max(0, sin(math.atan2(x, z) * 2 + 1)) ^ 6 + 0.02 * y)
		end, 32, 3)
		anneau(m, 0, 0.66, 0, 0.63, 0.05, { 158, 38, 60 }, "y", 28, 2.4)
	end

	function CHAPEAUX.casque(m)
		local fer = { 138, 142, 152 }
		tourner(
			m,
			0,
			0,
			{ { 0.14, 0.76 }, { 0.34, 0.77 }, { 0.62, 0.7 }, { 0.9, 0.48 }, { 1.06, 0.2 }, { 1.12, 0.05 } },
			function(_, _, x, y, z)
				return nuance(fer, 0.88 + 0.2 * bruit(x * 7, y * 7, z * 7))
			end,
			30,
			3
		)
		anneau(m, 0, 0.2, 0, 0.78, 0.07, { 190, 146, 74 }, "y", 30, 1.5)
		local arete = {}
		for k = 0, 8 do
			local a = k / 8 * pi
			table.insert(arete, { 0, 0.24 + sin(a) * 0.88, -cos(a) * 0.79 })
		end
		tube(m, arete, 0.065, { 190, 146, 74 }, 7, 2)
		tube(m, { { 0, 0.3, -0.8 }, { 0, -0.02, -0.84 }, { 0, -0.24, -0.82, 0.05 } }, 0.08, { 190, 146, 74 }, 7, 2)
		for _, d in { -1, 1 } do
			tube(
				m,
				{
					{ d * 0.68, 0.42, 0, 0.17 },
					{ d * 1.06, 0.5, 0, 0.16 },
					{ d * 1.36, 0.78, -0.03, 0.12 },
					{ d * 1.44, 1.16, -0.1, 0.07 },
					{ d * 1.36, 1.46, -0.16, 0.02 },
				},
				0.15,
				function(s)
					return meler({ 240, 232, 212 }, { 92, 74, 58 }, s ^ 2)
				end,
				11,
				4
			)
			for k = 0, 5 do
				local a = d * (0.4 + k * 0.42)
				boule(m, sin(a) * 0.84, 0.2, -cos(a) * 0.84, 0.045, 0.045, 0.045, { 226, 190, 110 }, 6)
			end
		end
	end

	function CHAPEAUX.fleurs(m)
		for q = 0, 1 do -- tiges tressées
			local tour = {}
			for k = 0, 24 do
				local a = k / 24 * 2 * pi
				table.insert(tour, {
					cos(a) * (0.71 + 0.04 * sin(a * 9 + q * pi)),
					0.42 + 0.05 * cos(a * 9 + q * pi),
					sin(a) * (0.71 + 0.04 * sin(a * 9 + q * pi)),
				})
			end
			tube(m, tour, 0.05, { 84, 124, 60 }, 6, 1)
		end
		for k = 0, 10 do
			local a = k * 2 * pi / 11
			local ox, oy, oz = sin(a) * 0.78, 0.46 + 0.03 * sin(k * 2.6), -cos(a) * 0.78
			local c = ({ { 246, 150, 184 }, { 255, 226, 130 }, { 252, 250, 252 }, { 176, 140, 232 } })[k % 4 + 1]
			local r = if k % 2 == 0 then 0.13 else 0.1
			for p = 0, 4 do -- cinq pétales autour du cœur
				local b = p * 2 * pi / 5
				boule(
					m,
					ox + cos(a) * cos(b) * r,
					oy + sin(b) * r,
					oz + sin(a) * cos(b) * r,
					r * 0.72,
					r * 0.72,
					r * 0.72,
					nuance(c, 0.92 + 0.08 * (p % 2)),
					6
				)
			end
			boule(m, ox * 1.08, oy, oz * 1.08, 0.06, 0.06, 0.06, { 250, 196, 70 }, 6)
			boule(m, sin(a + 0.28) * 0.76, 0.42, -cos(a + 0.28) * 0.76, 0.1, 0.05, 0.1, { 98, 146, 70 }, 6)
		end
	end

	function CHAPEAUX.couronne(m, joyaux)
		local OR = { 250, 204, 84 }
		nappe(m, 80, 5, 0.07, function(u, v)
			return nuance(OR, 0.86 + 0.2 * v + 0.05 * sin(u * 200))
		end, function(u, v)
			local a = -u * 2 * pi
			local pic = 0.42 + 0.42 * abs(cos(u * pi * 8)) ^ 1.6
			return cos(a) * (0.69 + v * 0.08), 0.32 + v * pic, sin(a) * (0.69 + v * 0.08)
		end)
		anneau(m, 0, 0.34, 0, 0.71, 0.06, nuance(OR, 1.08), "y", 32)
		for k = 0, 7 do
			local a = k * pi / 4
			boule(m, cos(a) * 0.79, 1.2, sin(a) * 0.79, 0.08, 0.08, 0.08, { 252, 244, 226 }, 8)
			local c = if k % 2 == 0 then { 224, 44, 66 } else { 62, 122, 232 }
			boule(joyaux, sin(a + pi / 8) * 0.76, 0.52, cos(a + pi / 8) * 0.76, 0.1, 0.1, 0.1, c, 8)
		end
	end

	ajouter("chapeau", function(plan)
		local matiere = ({ casque = "Metal", couronne = "Metal" })[plan.sorte] or "Carpet"
		local m, joyaux = chose(matiere, if matiere == "Metal" then 0.18 else 0), chose("Glass", 0.2)
		CHAPEAUX[plan.sorte](m, joyaux)
		return { m, joyaux }
	end)

	ajouter("cape", function(plan)
		local toile, metal, ciel = chose("Carpet"), chose("Metal", 0.2), chose("Neon")
		local c = plan.couleur
		local function forme(u, v)
			local x = (0.5 - u) * (1.95 + v * 1.05)
			local plis = 0.13 * v * cos(u * pi * 10)
			return x,
				0.84 - v * 3.7 - 0.1 * (1 - v) * (2 * u - 1) ^ 2,
				0.56 + v ^ 1.4 * 0.75 + plis - 0.16 * (2 * u - 1) ^ 2
		end
		for n = 0, if plan.etoiles then 12 else -1 do -- étoiles cousues, à cinq branches
			local x, y, z = forme(0.12 + 0.76 * ((n * 0.618) % 1), 0.14 + 0.72 * n / 12)
			local r, tour = 0.1 + 0.06 * bruit(n * 3.1, 1, 2), n * 0.7
			local bosse = sommet(ciel, x, y, z + 0.1, { 255, 232, 150 })
			local dos = sommet(ciel, x, y, z, { 255, 232, 150 })
			local bord = {}
			for k = 0, 9 do
				local a, q = tour + k * pi / 5, if k % 2 == 0 then r else r * 0.42
				bord[k] = sommet(ciel, x + cos(a) * q, y + sin(a) * q, z + 0.04, { 250, 204, 84 })
			end
			for k = 0, 9 do
				triangle(ciel, bosse, bord[k], bord[(k + 1) % 10])
				triangle(ciel, dos, bord[(k + 1) % 10], bord[k])
			end
		end
		nappe(toile, 26, 16, 0.05, function(u, v)
			if v > 0.93 or u < 0.03 or u > 0.97 then
				return { 232, 190, 92 } -- galon
			end
			return nuance(c, 0.86 + 0.2 * (0.5 + 0.5 * cos(u * pi * 10)) * v + 0.06 * bruit(u * 9, v * 9, 1))
		end, forme)
		peau(toile, {
			{ -1.02, 0.86, 0.3, 0.26, 0.14 },
			{ -0.5, 0.98, 0.5, 0.2, 0.17 },
			{ 0, 1, 0.55, 0.2, 0.18 },
			{ 0.5, 0.98, 0.5, 0.2, 0.17 },
			{ 1.02, 0.86, 0.3, 0.26, 0.14 },
		}, { couleur = nuance(c, 1.12), cotes = 12, pas = 4, selonX = true })
		for _, d in { -1, 1 } do
			boule(metal, d * 0.92, 0.84, 0.1, 0.17, 0.17, 0.12, { 246, 200, 90 }, 12)
		end
		return { toile, metal, ciel }
	end)

	----------------------------------------------------------------------------
	-- Autour de la maison
	----------------------------------------------------------------------------

	ajouter("trampoline", function()
		local fer, toile = chose("Metal", 0.15), chose("Carpet")
		tourner(toile, 0, 0, { { 1.66, 3.5 }, { 1.72, 3.5 } }, { 30, 32, 38 }, 40)
		anneau(toile, 0, 1.76, 0, 3.92, 0.36, { 54, 118, 196 }, "y", 44, 0.4)
		anneau(fer, 0, 1.6, 0, 4.2, 0.11, { 196, 200, 206 }, "y", 44)
		for k = 0, 5 do
			local a = k * pi / 3
			local x, z = cos(a) * 4.2, sin(a) * 4.2
			tube(fer, {
				{ x, 1.6, z },
				{ x * 1.02, 0.1, z * 1.02 },
				{ x * 1.02 - sin(a) * 0.6, 0.09, z * 1.02 + cos(a) * 0.6 },
			}, 0.1, { 196, 200, 206 }, 8, 3)
			tube(fer, { { x * 1.03, 1.5, z * 1.03 }, { x * 1.06, 7, z * 1.06 } }, 0.07, { 70, 74, 80 }, 7, 1) -- filet
		end
		for k = 1, 8 do
			anneau(fer, 0, 1.8 + k * 0.62, 0, 4.4, 0.022, { 60, 64, 72 }, "y", 36)
		end
		return { fer, toile }
	end)

	ajouter("balancoire", function(plan)
		local fer, bois = chose("Metal", 0.08), chose("Wood")
		local c = plan.couleur
		tube(fer, { { 0, 8, -4.8 }, { 0, 8, 4.8 } }, 0.2, c, 12, 1)
		for _, z in { -4.4, 4.4 } do
			for _, x in { -1, 1 } do
				tube(fer, { { x * 2.2, 0, z * 1.06 }, { 0, 8, z } }, 0.17, c, 10, 1)
			end
			tube(fer, { { -1.3, 3.2, z * 1.04 }, { 1.3, 3.2, z * 1.04 } }, 0.1, c, 8, 1)
			boule(fer, 0, 8, z, 0.3, 0.3, 0.3, nuance(c, 0.8), 12)
		end
		for _, z in { -2, 2 } do
			peau(
				bois,
				{ { 0, 2.02, z - 1.05, 0.48, 0.07 }, { 0, 1.94, z, 0.5, 0.08 }, { 0, 2.02, z + 1.05, 0.48, 0.07 } },
				{ couleur = veine({ 152, 108, 68 }, z), cotes = 12, pas = 4, carre = 2 }
			)
			for _, d in { -0.95, 0.95 } do
				chaine(fer, function(t)
					return 0, 1.98 + 5.9 * t, z + d
				end, 5.9, 0.036, { 168, 172, 180 })
				boule(fer, 0, 7.88, z + d, 0.12, 0.16, 0.12, nuance(c, 0.7), 8)
			end
		end
		return { fer, bois }
	end)

	ajouter("toboggan", function() -- glisse vers +X
		local fer, plastique = chose("Metal", 0.15), chose(nil, 0.08)
		local J, R = { 252, 190, 54 }, { 230, 84, 64 }
		local function piste(u)
			return 0.2 + u * 7.2, 7 - 6.1 * (u - 0.13 * sin(u * 2 * pi)) - 0.1
		end
		nappe(plastique, 30, 10, 0.12, J, function(u, v)
			local x, y = piste(u)
			local w = (0.5 - v) * 2
			return x, y + 0.75 * abs(w) ^ 5, w * 1.35
		end)
		for _, d in { -1, 1 } do
			local bord = {}
			for k = 0, 14 do
				local x, y = piste(k / 14)
				table.insert(bord, { x, y + 0.82, d * 1.36 })
			end
			tube(plastique, bord, 0.15, R, 10, 2)
			tube(fer, {
				{ -1.9, 0, d * 1.2 },
				{ 0, 6.9, d * 1.2 },
				{ 0.1, 8.7, d * 1.2 },
				{ 1.2, 8.3, d * 1.3 },
				{ 1.6, 6.4, d * 1.36 },
			}, 0.11, { 200, 204, 210 }, 9, 4)
			tube(fer, { { 3.6, 0, d * 1.2 }, { 3.4, 4, d * 1.2 } }, 0.1, { 200, 204, 210 }, 8, 1)
		end
		for k = 0, 6 do
			local t = k / 7
			tube(
				fer,
				{ { -1.75 + t * 1.75, 0.7 + t * 6.2, -1.2 }, { -1.75 + t * 1.75, 0.7 + t * 6.2, 1.2 } },
				0.1,
				{ 200, 204, 210 },
				8,
				1
			)
		end
		return { fer, plastique }
	end)

	ajouter("fontaine", function()
		local marbre, dor, eau = chose("Marble", 0.05), chose("Metal", 0.25), chose("Glass", 0.15, 0.35)
		local M, OR = { 234, 229, 218 }, { 240, 194, 86 }
		local function veines(_, _, x, y, z)
			return nuance(M, 0.86 + 0.18 * abs(sin(x * 1.3 + bruit(x, y, z) * 6 + z)))
		end
		tourner(marbre, 0, 0, {
			{ 0, 3.9 },
			{ 0.2, 3.9 },
			{ 0.32, 3.5 },
			{ 0.9, 3.4 },
			{ 1.1, 3.8 },
			{ 1.34, 3.86 },
			{ 1.4, 3.7 },
			{ 1.38, 3.3 },
			{ 0.7, 3.1 },
			{ 0.6, 0.6 },
			{ 0.7, 0.5 },
			{ 1.6, 0.42 },
			{ 2.4, 0.6 },
			{ 2.7, 0.4 },
		}, veines, 36, 2)
		tourner(dor, 0, 0, {
			{ 2.6, 0.4 },
			{ 3.1, 0.7 },
			{ 3.5, 1.8 },
			{ 3.7, 2 },
			{ 3.74, 1.9 },
			{ 3.5, 0.5 },
			{ 3.7, 0.26 },
			{ 4.8, 0.2 },
			{ 5, 0.4 },
			{ 5.2, 0.24 },
			{ 5.5, 0.5 },
			{ 5.95, 0.52 },
			{ 6.4, 0.2 },
			{ 6.6, 0.03 },
		}, OR, 32, 2)
		tourner(eau, 0, 0, { { 1.08, 3.3 }, { 1.14, 3.3 } }, { 120, 200, 216 }, 32)
		tourner(eau, 0, 0, { { 3.62, 1.84 }, { 3.66, 1.84 } }, { 150, 214, 226 }, 24)
		for k = 0, 9 do -- filets d'eau en arc
			local a = k * pi / 5
			local pts = {}
			for q = 0, 5 do
				local t = q / 5
				local r = 1.9 + t * 0.85
				table.insert(pts, { cos(a) * r, 3.72 + 0.35 * sin(t * pi) - t * t * 2.6, sin(a) * r, 0.09 + 0.04 * t })
			end
			tube(eau, pts, 0.1, { 214, 240, 248 }, 7, 2)
		end
		return { marbre, dor, eau }
	end)

	ajouter("parterre", function(plan) -- massif fleuri de 9 × 2,6
		local pierre, terre, fleurs = chose("Slate"), chose("Sand"), chose()
		local alea = hasard(plan.graine or 3)
		for _, d in { -1, 1 } do
			for k = 0, 7 do
				bloc(
					pierre,
					-3.95 + k * 1.13,
					0.3,
					d * 1.15,
					0.56,
					nuance(plan.pierre, alea(0.78, 1.12)),
					k + 3 + d,
					0.8,
					1
				)
			end
			for k = -1, 0 do
				bloc(
					pierre,
					d * 4.25,
					0.3,
					0.55 + k * 1.1,
					0.54,
					nuance(plan.pierre, alea(0.78, 1.12)),
					k + 30 + d,
					0.8,
					1
				)
			end
		end
		peau(terre, {
			{ -4.1, 0.35, 0, 0.8, 0.2 },
			{ -2, 0.45, 0, 1.05, 0.36 },
			{ 2, 0.45, 0, 1.05, 0.36 },
			{ 4.1, 0.35, 0, 0.8, 0.2 },
		}, { couleur = { 84, 62, 46 }, cotes = 12, pas = 3, selonX = true })
		local TONS = { { 224, 66, 78 }, { 248, 192, 70 }, { 220, 116, 190 }, { 250, 246, 242 }, { 146, 112, 212 } }
		local vert = chose(nil, 0.03)
		for k = 0, 8 do -- touffes serrées sur deux rangs
			local x, z = -3.5 + k * 0.875, (if k % 2 == 0 then -0.32 else 0.34) + alea(-0.08, 0.08)
			local v = nuance({ 92, 144, 66 }, alea(0.8, 1.05))
			Chair.atelier.massif(vert, fleurs, x, 0.72, z, alea(0.66, 0.84), v, TONS[k * 3 % 5 + 1], alea, k, 24, 6)
		end
		return { pierre, terre, vert, fleurs }
	end)

	----------------------------------------------------------------------------
	-- Nuit et mer
	----------------------------------------------------------------------------

	ajouter("torche", function(plan) -- la flamme reste une pièce lumineuse
		local bois, pierre, fer = chose("Wood"), chose("Slate"), chose("Metal")
		tube(
			bois,
			{ { 0.06, -0.4, 0, 0.24 }, { -0.05, 2, 0.05, 0.2 }, { 0.03, 4.7, 0, 0.23 } },
			0.22,
			veine({ 112, 80, 54 }, 1),
			9,
			4
		)
		for k = 0, 5 do -- étoupe enroulée
			anneau(
				bois,
				0.02,
				4.5 + k * 0.2,
				0,
				0.33 + 0.03 * (k % 2),
				0.13,
				nuance({ 74, 60, 52 }, 0.8 + 0.15 * (k % 3)),
				"y",
				14
			)
		end
		for k = 0, 4 do
			local a = k * 2 * pi / 5
			tube(fer, {
				{ cos(a) * 0.3, 4.2, sin(a) * 0.3 },
				{ cos(a) * 0.62, 5, sin(a) * 0.62 },
				{ cos(a) * 0.55, 5.85, sin(a) * 0.55, 0.03 },
			}, 0.05, FER, 6, 2)
			bloc(pierre, cos(a) * 0.85, 0.12, sin(a) * 0.85, 0.56, plan.couleur, k + 2, 0.8, 1)
		end
		return { bois, pierre, fer }
	end)

	ajouter("casier", function() -- bouée, fanion et casier sous l'eau
		local bouee, bois, toile = chose(nil, 0.06), chose("Wood"), chose("Carpet")
		local pts = {}
		for k = 0, 12 do
			local a = (0.04 + 0.92 * k / 12) * pi
			table.insert(pts, { 0, 0.5 - cos(a) * 1.5, 0, sin(a) * 1.5, sin(a) * 1.5 })
		end
		peau(bouee, pts, {
			couleur = function(_, _, _, y)
				return if y > 0.1 and y < 0.95 then { 248, 246, 238 } else { 234, 78, 54 }
			end,
			cotes = 28,
			pas = 2,
			bout = 0.1,
		})
		anneau(bouee, 0, 2.08, 0, 0.22, 0.07, { 60, 62, 66 }, "x", 14)
		tube(bois, { { 0, 1.8, 0 }, { 0, 5.4, 0, 0.07 } }, 0.1, { 236, 228, 206 }, 8, 1)
		nappe(toile, 10, 5, 0.04, { 252, 206, 74 }, function(u, v)
			return 0.18 * sin(u * 6) * u, 5.3 - v * 1.1 - u * 0.12, 0.05 + u * 1.7
		end)
		for i = -2, 2 do -- lattes du casier, dessous et dessus
			for _, y in { -4.1, -1.9 } do
				poutre(bois, { i * 0.92, y, -2 }, { i * 0.92, y, 2 }, 0.3, 0.12, veine({ 138, 100, 64 }, i + y))
			end
		end
		for _, d in { -1, 1 } do
			for k = 0, 3 do
				local y = -3.85 + k * 0.6
				poutre(bois, { d * 1.95, y, -2 }, { d * 1.95, y, 2 }, 0.1, 0.24, veine({ 138, 100, 64 }, k + d))
				poutre(
					bois,
					{ -1.95, y, d * 1.95 },
					{ 1.95, y, d * 1.95 },
					0.1,
					0.24,
					veine({ 138, 100, 64 }, k + d * 5)
				)
			end
		end
		tube(bois, { { 0, -1, 0 }, { 0.15, -1.5, 0.1 }, { 0, -1.9, 0 } }, 0.07, { 206, 184, 140 }, 6, 2)
		return { bouee, bois, toile }
	end)

	ajouter("corail", function(plan) -- branches courbes qui se divisent, bouts ronds et pâles, sur leur caillou
		local m, pied = chose(nil, 0.02), chose("Slate")
		local alea = hasard(plan.graine or 1)
		local c = plan.couleur
		local loin = U.loin()
		local function branche(x, y, z, dx, dy, dz, r, reste)
			r = if loin then max(r, 0.075) else r
			local long = alea(0.3, 0.46) * (0.8 + reste * 0.1)
			local x2, y2, z2 = x + dx * long, y + dy * long, z + dz * long
			local teinte = meler(c, { 255, 240, 226 }, max(0, 0.42 - reste * 0.14))
			tube(m, {
				{ x, y, z, r },
				{
					x + dx * long * 0.5 + alea(-0.05, 0.05),
					y + dy * long * 0.45,
					z + dz * long * 0.5 + alea(-0.05, 0.05),
					r * 0.84,
				},
				{ x2, y2, z2, r * 0.8 },
			}, r, teinte, if loin then 4 elseif reste > 1 then 7 else 5, if loin or reste < 3 then 1 else 2)
			if reste == 0 then
				boule(m, x2, y2, z2, r * 0.84, r * 0.9, r * 0.84, meler(c, { 255, 244, 232 }, 0.6), 6)
				return
			end
			local depart = alea(0, 6.28)
			local nb = if reste == 4 then 5 else 2
			for k = 1, nb do -- les rameaux s'écartent en éventail, puis remontent vers la lumière
				local e = depart + k * 2 * pi / nb
				local w = if reste == 4 then 0.95 else 0.5
				local a, b, d = dx * 0.7 + cos(e) * w, dy * 0.7 + 0.45, dz * 0.7 + sin(e) * w
				local l = sqrt(a * a + b * b + d * d)
				branche(x2, y2 - 0.02, z2, a / l, b / l, d / l, r * 0.82, reste - 1)
			end
		end
		bloc(pied, 0, -0.12, 0, 0.42, { 146, 132, 120 }, (plan.graine or 1) + 2, 0.5, 1)
		branche(0, 0, 0, 0, 1, 0, 0.12, 4)
		return { m, pied }
	end)

	-- outils prêtés à Places.luau
	-- Facette à plat : les points dans n'importe quel sens, tournée vers (nx, ny, nz).
	local function facette(m, c, nx, ny, nz, ...)
		local p = { ... }
		local a, b, d = p[1], p[2], p[3]
		local ux, uy, uz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
		local vx, vy, vz = d[1] - a[1], d[2] - a[2], d[3] - a[3]
		local sens = (uy * vz - uz * vy) * nx + (uz * vx - ux * vz) * ny + (ux * vy - uy * vx) * nz
		local s = {}
		for k, q in p do
			s[k] = U.sommet(m, q[1], q[2], q[3], c)
		end
		for k = 2, #p - 1 do
			if sens > 0 then
				U.triangle(m, s[1], s[k], s[k + 1])
			else
				U.triangle(m, s[1], s[k + 1], s[k])
			end
		end
	end

	Chair.atelier = {
		facette = facette,
		sculpture = sculpture,
		mousse = mousse,
		chose = chose,
		ajouter = ajouter,
		hasard = hasard,
		peau = peau,
		poutre = poutre,
		boite = boite,
		tourner = tourner,
		tube = tube,
		anneau = anneau,
		chaine = chaine,
		nappe = nappe,
		deplacer = deplacer,
		bloc = bloc,
		veine = veine,
		FER = FER,
	}

	return Chair
end
