--!native
--!optimize 2
--[[
	Fabrique de créatures : donne une peau lisse, d'un seul tenant, aux dinosaures, aux animaux et
	aux personnages, à partir de quelques mesures.

	Module PUR (aucun service Roblox), comme Nature : le jeu en fait des MeshPart
	(moteur/Betes.client.luau) et l'aperçu dessine exactement les mêmes.

	Plan : { g = genre, … mesures et couleurs … }, écrit en une ligne par `ecrire`, relu par `lire`.
	Créature : liste de membres { nom, pivot = {x,y,z}, phase, p, n, c, t, nb } — tableaux plats :
	positions et normales (3 par sommet), couleurs 0..1 (3 par sommet), triangles (3 indices, base 1).
	Repère : pieds à y = 0, regard vers -Z. Un membre tourne autour de son pivot.
]]

local Chair = {}

local min, max, abs, sqrt, floor = math.min, math.max, math.abs, math.sqrt, math.floor
local sin, cos, pi, clamp = math.sin, math.cos, math.pi, math.clamp

--------------------------------------------------------------------------------
-- Plans en une ligne (attribut posé sur les modèles)
--------------------------------------------------------------------------------

function Chair.ecrire(plan)
	local cles, morceaux = {}, {}
	for k in plan do
		table.insert(cles, k)
	end
	table.sort(cles)
	for _, k in cles do
		local v = plan[k]
		if type(v) == "table" then
			v = table.concat(v, ",")
		elseif type(v) == "number" then
			v = string.format("%.4g", v)
		end
		table.insert(morceaux, `{k}={v}`)
	end
	return table.concat(morceaux, ";")
end

function Chair.lire(texte: string)
	local plan = {}
	for k, v in string.gmatch(texte, "(%w+)=([^;]*)") do
		if string.find(v, ",") then
			local t = {}
			for x in string.gmatch(v, "[^,]+") do
				table.insert(t, tonumber(x) or 0)
			end
			plan[k] = t
		else
			plan[k] = tonumber(v) or v
		end
	end
	return plan
end

--------------------------------------------------------------------------------
-- Couleurs et bruit
--------------------------------------------------------------------------------

local function bruit(x, y, z)
	local function g(i, j, k)
		local v = sin(i * 127.1 + j * 311.7 + k * 74.7) * 43758.5453
		return v - floor(v)
	end
	local i, j, k = floor(x), floor(y), floor(z)
	local a, b, c = x - i, y - j, z - k
	a, b, c = a * a * (3 - 2 * a), b * b * (3 - 2 * b), c * c * (3 - 2 * c)
	local function m(p, q, t)
		return p + (q - p) * t
	end
	return m(
		m(m(g(i, j, k), g(i + 1, j, k), a), m(g(i, j + 1, k), g(i + 1, j + 1, k), a), b),
		m(m(g(i, j, k + 1), g(i + 1, j, k + 1), a), m(g(i, j + 1, k + 1), g(i + 1, j + 1, k + 1), a), b),
		c
	)
end

local function meler(a, b, t)
	t = clamp(t, 0, 1)
	return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t }
end

local function nuance(c, k)
	return { min(255, c[1] * k), min(255, c[2] * k), min(255, c[3] * k) }
end

local function lisse(a, b, x)
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

--------------------------------------------------------------------------------
-- Peau tendue sur des anneaux
--------------------------------------------------------------------------------

local function membre(nom, pivot, phase: number?)
	return { nom = nom, pivot = pivot, phase = phase, p = {}, n = {}, c = {}, t = {}, nb = 0 }
end

local function sommet(m, x, y, z, c)
	local k = m.nb * 3
	m.nb += 1
	m.p[k + 1], m.p[k + 2], m.p[k + 3] = x, y, z
	m.n[k + 1], m.n[k + 2], m.n[k + 3] = 0, 0, 0
	m.c[k + 1], m.c[k + 2], m.c[k + 3] = clamp(c[1] / 255, 0, 1), clamp(c[2] / 255, 0, 1), clamp(c[3] / 255, 0, 1)
	return m.nb
end

local function triangle(m, a, b, c)
	local p, n = m.p, m.n
	local i, j, k = a * 3, b * 3, c * 3
	local ux, uy, uz = p[j - 2] - p[i - 2], p[j - 1] - p[i - 1], p[j] - p[i]
	local vx, vy, vz = p[k - 2] - p[i - 2], p[k - 1] - p[i - 1], p[k] - p[i]
	local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
	if nx * nx + ny * ny + nz * nz < 1e-14 then
		return -- triangle écrasé
	end
	for _, q in { i, j, k } do -- lissage : somme des faces voisines, pondérée par leur surface
		n[q - 2] += nx
		n[q - 1] += ny
		n[q] += nz
	end
	local t = #m.t
	m.t[t + 1], m.t[t + 2], m.t[t + 3] = a, b, c
end

local function courbe(a, b, c, d, t) -- Catmull-Rom
	return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
end

--[[
	points : { x, y, z, rx, ry } — centre de l'anneau, demi-largeur (axe X) et demi-hauteur.
	o.couleur : fonction (s, u, x, y, z) → couleur ; s = avancement 0..1, u = -1 dessous … 1 dessus.
	o.pas : anneaux entre deux points ; o.cotes : côtés.
	o.selonX : à donner aux formes couchées le long de X.
	o.carre : section de plus en plus carrée (1 = ronde) ; o.bout : longueur des bouts arrondis (0 = plats).
]]
local finesse = 1
local function peau(m, points, o)
	local cotes = max(5, floor((o.cotes or 16) * finesse + 0.5))
	local pas = max(1, floor((o.pas or 3) * finesse + 0.5))
	local anneaux = {}
	local nb = #points
	for k = 1, nb - 1 do
		local a, b, c, d = points[max(1, k - 1)], points[k], points[k + 1], points[min(nb, k + 2)]
		for i = 0, if k == nb - 1 then pas else pas - 1 do
			local t, r = i / pas, {}
			for j = 1, 5 do
				r[j] = courbe(a[j], b[j], c[j], d[j], t)
			end
			local petit = min(b[4], c[4]) * 0.6
			r[4], r[5] = max(r[4], petit, 0.004), max(r[5], min(b[5], c[5]) * 0.6, 0.004)
			r.s = (k - 1 + t) / (nb - 1)
			table.insert(anneaux, r)
		end
	end
	local couleur = o.couleur
	local carre = o.carre and 1 / o.carre
	local premiers = {}
	local bouts = {}
	for k, r in anneaux do
		local av, ap = anneaux[max(1, k - 1)], anneaux[min(#anneaux, k + 1)]
		local tx, ty, tz = ap[1] - av[1], ap[2] - av[2], ap[3] - av[3]
		local l = max(1e-6, sqrt(tx * tx + ty * ty + tz * tz))
		tx, ty, tz = tx / l, ty / l, tz / l
		-- côté : l'axe X redressé ; dessus : perpendiculaire aux deux
		local cx, cy, cz = 1 - tx * tx, -tx * ty, -tx * tz
		if o.selonX then -- forme couchée le long de X : la « largeur » est sa profondeur
			cx, cy, cz = -tz * tx, -tz * ty, 1 - tz * tz
		end
		l = max(1e-6, sqrt(cx * cx + cy * cy + cz * cz))
		cx, cy, cz = cx / l, cy / l, cz / l
		local hx, hy, hz = cy * tz - cz * ty, cz * tx - cx * tz, cx * ty - cy * tx
		premiers[k] = m.nb + 1
		for i = 0, cotes - 1 do
			local a = i / cotes * 2 * pi
			local ca, sa = cos(a), sin(a)
			if carre then
				ca = (if ca < 0 then -1 else 1) * abs(ca) ^ carre
				sa = (if sa < 0 then -1 else 1) * abs(sa) ^ carre
			end
			local x = r[1] + cx * r[4] * ca + hx * r[5] * sa
			local y = r[2] + cy * r[4] * ca + hy * r[5] * sa
			local z = r[3] + cz * r[4] * ca + hz * r[5] * sa
			sommet(m, x, y, z, if type(couleur) == "function" then couleur(r.s, sa, x, y, z) else couleur)
		end
		if k == 1 or k == #anneaux then
			local c = if type(couleur) == "function" then couleur(r.s, 0, r[1], r[2], r[3]) else couleur
			local e = (if k == 1 then -1 else 1) * min(r[4], r[5]) * (o.bout or 0.45)
			table.insert(bouts, sommet(m, r[1] + tx * e, r[2] + ty * e, r[3] + tz * e, c))
		end
	end
	for k = 1, #anneaux - 1 do
		local a, b = premiers[k], premiers[k + 1]
		for i = 0, cotes - 1 do
			local j = (i + 1) % cotes
			triangle(m, a + i, b + i, a + j)
			triangle(m, a + j, b + i, b + j)
		end
	end
	local a, b = premiers[1], premiers[#anneaux]
	for i = 0, cotes - 1 do
		local j = (i + 1) % cotes
		triangle(m, bouts[1], a + i, a + j)
		triangle(m, bouts[2], b + j, b + i)
	end
end

local function boule(m, x, y, z, rx, ry, rz, c, cotes: number?)
	local pts = {}
	for k = 0, 4 do
		local a = -pi / 2 + (0.12 + k / 4 * 0.76) * pi
		table.insert(pts, { x, y, z + sin(a) * rz, cos(a) * rx, cos(a) * ry })
	end
	peau(m, pts, { couleur = c, cotes = cotes or 10, pas = 1 })
end

-- Pointe : griffe, dent, corne.
local function pointe(m, x1, y1, z1, x2, y2, z2, r, c)
	peau(m, {
		{ x1, y1, z1, r, r },
		{ (x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2, r * 0.7, r * 0.7 },
		{ x2, y2, z2, 0.01, 0.01 },
	}, { couleur = c, cotes = 6, pas = 1 })
end

local function finir(membres)
	for _, m in membres do
		for k = 1, m.nb * 3, 3 do
			local x, y, z = m.n[k], m.n[k + 1], m.n[k + 2]
			local l = sqrt(x * x + y * y + z * z)
			if l < 1e-9 then
				m.n[k], m.n[k + 1], m.n[k + 2] = 0, 1, 0
			else
				m.n[k], m.n[k + 1], m.n[k + 2] = x / l, y / l, z / l
			end
		end
	end
	return membres
end

local NOIR, IVOIRE, CORNE = { 20, 17, 17 }, { 238, 230, 208 }, { 58, 50, 44 }

local function oeil(m, x, y, z, r, iris)
	boule(m, x, y, z, r, r, r, iris or NOIR, 8)
	if iris then -- pupille, puis reflet : c'est lui qui donne l'air vivant
		boule(m, x + (if x > 0 then 1 else -1) * r * 0.55, y, z - r * 0.35, r * 0.5, r * 0.62, r * 0.5, NOIR, 6)
	end
	boule(m, x + (if x > 0 then 1 else -1) * r * 0.7, y + r * 0.45, z - r * 0.5, r * 0.22, r * 0.22, r * 0.22, {
		255,
		255,
		255,
	}, 5)
end

--------------------------------------------------------------------------------
-- Robes : couleur de la peau selon l'endroit
--------------------------------------------------------------------------------

local function robe(plan, base, motif)
	local speciale = plan.robe
	return function(s, u, x, y, z)
		local c
		if speciale == "arc" then
			local h = (z * 0.09 / (plan.k or 1) + y * 0.03) % 1 * 6
			local function f(n)
				local k = (n + h) % 6
				return 255 * (1 - 0.6 * clamp(min(k, 4 - k), 0, 1))
			end
			c = { f(5), f(3), f(1) }
		elseif speciale == "cosmique" then
			local e = bruit(x * 3.1, y * 3.1, z * 3.1)
			c = if e > 0.8
				then { 170, 240, 255 }
				else meler({ 44, 22, 92 }, { 126, 54, 160 }, bruit(x * 0.7, y * 0.7, z * 0.7))
		elseif speciale == "dore" then
			c = meler({ 214, 150, 40 }, { 255, 226, 120 }, 0.5 + u * 0.4 + (bruit(x * 2, y * 2, z * 2) - 0.5) * 0.4)
		else
			c = motif(s, u, x, y, z)
		end
		return nuance(c, 0.9 + 0.2 * bruit(x * 5 + 9, y * 5, z * 5))
	end,
		base
end

--------------------------------------------------------------------------------
-- Dinosaure bipède
--------------------------------------------------------------------------------

local GENRES = {}
Chair.GENRES = GENRES

function GENRES.dino(plan)
	local k, base, raie = plan.k or 1, plan.couleur, plan.raie
	local ventre = meler(nuance(base, 1.45), { 236, 222, 190 }, 0.35)
	local motif = plan.motif or 1
	local couleur = robe(plan, base, function(_, u, x, y, z)
		local X, Y, Z = x / k, y / k, z / k
		local c = meler(ventre, base, lisse(-0.75, -0.1, u))
		c = meler(c, nuance(base, 0.62), lisse(0.35, 1, u) * 0.8)
		local t
		if motif == 1 then -- rayures en travers du dos
			t = lisse(0.35, 0.7, sin(Z * 2.6 + bruit(X, Y, Z) * 2.4)) * lisse(-0.25, 0.3, u)
		elseif motif == 2 then -- taches
			t = lisse(0.6, 0.72, bruit(X * 1.5, Y * 1.5, Z * 1.5)) * lisse(-0.4, 0.1, u)
		else -- selle colorée sur l'échine
			t = lisse(0.45, 0.85, u + (bruit(X * 1.3, Y, Z * 1.3) - 0.5) * 0.7)
		end
		return meler(c, raie, t * 0.85)
	end)
	local function P(liste)
		local r = {}
		for _, q in liste do
			table.insert(r, { q[1] * k, q[2] * k, q[3] * k, q[4] * k, (q[5] or q[4]) * k })
		end
		return r
	end
	local corps = membre("corps", { 0, 6 * k, 0 })
	peau(
		corps,
		P({
			{ 0, 5.95, 8.3, 0.5, 0.52 },
			{ 0, 5.72, 6.4, 0.78, 0.84 },
			{ 0, 5.72, 4.5, 1.12, 1.24 },
			{ 0, 5.85, 2.6, 1.5, 1.72 },
			{ 0, 5.85, 0.8, 1.62, 1.86 },
			{ 0, 6, -0.9, 1.56, 1.78 },
			{ 0, 6.4, -2.3, 1.34, 1.5 },
			{ 0, 7.2, -3.2, 1.02, 1.16 },
			{ 0, 8.1, -3.85, 0.82, 0.92 },
			{ 0, 9, -4.4, 0.72, 0.78 },
			{ 0, 9.5, -4.85, 0.5, 0.55 },
		}),
		{ couleur = couleur, cotes = 20, pas = 4 }
	)
	local epines = robe(plan, raie, function(s)
		return meler(nuance(raie, 0.6), raie, s * 1.4)
	end)
	for n = 0, 9 do -- crête : écailles dressées, de la nuque à la queue
		local z = -3.9 + n * 1.22
		local y = if z < -2.4 then 8.15 + (-2.4 - z) * 0.95 else 7.75 - max(0, z - 0.4) * 0.16
		local h = (1.05 - abs(n - 4) * 0.11)
		if plan.selle and z > -2 and z < 2.2 then
			continue
		end
		peau(
			corps,
			P({
				{ 0, y - 0.55, z, 0.17, 0.62 },
				{ 0, y + h * 0.45, z + 0.22, 0.1, 0.42 },
				{ 0, y + h, z + 0.62, 0.02, 0.05 },
			}),
			{ couleur = epines, cotes = 8, pas = 2 }
		)
	end
	for _, x in { -1, 1 } do -- petits bras
		peau(
			corps,
			P({
				{ x * 1.05, 6.35, -2.35, 0.42, 0.45 },
				{ x * 1.42, 5.7, -2.75, 0.32, 0.34 },
				{ x * 1.45, 5.15, -3.1, 0.22, 0.24 },
				{ x * 1.35, 5.1, -3.75, 0.17, 0.17 },
				{ x * 1.32, 5, -3.95, 0.12, 0.12 },
			}),
			{ couleur = couleur, cotes = 10, pas = 2 }
		)
		for e = -1, 1, 2 do
			pointe(
				corps,
				(x * 1.32 + e * 0.1) * k,
				5 * k,
				-3.9 * k,
				(x * 1.3 + e * 0.16) * k,
				4.72 * k,
				-4.3 * k,
				0.08 * k,
				CORNE
			)
		end
	end
	local tete = membre("tete", { 0, 9.35 * k, -4.6 * k })
	peau(
		tete,
		P({
			{ 0, 9.3, -4.05, 0.42, 0.45 },
			{ 0, 9.62, -4.7, 0.86, 0.8 },
			{ 0, 9.72, -5.4, 0.98, 0.88 },
			{ 0, 9.6, -6.2, 0.8, 0.68 },
			{ 0, 9.42, -7, 0.66, 0.54 },
			{ 0, 9.32, -7.8, 0.56, 0.46 },
			{ 0, 9.18, -8.4, 0.3, 0.26 },
		}),
		{ couleur = couleur, cotes = 18, pas = 3 }
	)
	local gueule = { 134, 52, 52 }
	peau(
		tete,
		P({
			{ 0, 8.98, -4.75, 0.6, 0.34 },
			{ 0, 8.6, -5.6, 0.7, 0.3 },
			{ 0, 8.3, -6.7, 0.56, 0.24 },
			{ 0, 8.12, -7.6, 0.42, 0.2 },
			{ 0, 8.1, -8.05, 0.2, 0.12 },
		}),
		{
			couleur = function(s, u, x, y, z)
				return if u > 0.35 then gueule else couleur(s, u - 0.6, x, y, z)
			end,
			cotes = 14,
			pas = 2,
		}
	)
	for n = 0, 5 do
		for _, x in { -1, 1 } do
			local z, l = -5.9 - n * 0.42, 0.56 - n * 0.035
			pointe(
				tete,
				x * l * k,
				9.05 * k,
				z * k,
				x * l * 0.96 * k,
				(8.68 + n % 2 * 0.08) * k,
				(z - 0.05) * k,
				0.085 * k,
				IVOIRE
			)
			pointe(
				tete,
				x * (l - 0.1) * k,
				(8.42 - n * 0.05) * k,
				z * k,
				x * (l - 0.1) * k,
				(8.72 - n * 0.05) * k,
				z * k,
				0.07 * k,
				IVOIRE
			)
		end
	end
	for _, x in { -1, 1 } do
		oeil(tete, x * 0.84 * k, 9.95 * k, -5.65 * k, 0.2 * k, { 250, 186, 60 })
		peau( -- arcade
			tete,
			P({
				{ x * 0.7, 10.2, -5.05, 0.12, 0.12 },
				{ x * 0.86, 10.26, -5.6, 0.17, 0.17 },
				{ x * 0.74, 10.02, -6.25, 0.08, 0.08 },
			}),
			{ couleur = epines, cotes = 8, pas = 2 }
		)
		boule(tete, x * 0.26 * k, 9.58 * k, -8.15 * k, 0.07 * k, 0.07 * k, 0.1 * k, NOIR, 6)
	end
	local queue = membre("queue", { 0, 5.85 * k, 7.4 * k })
	peau(
		queue,
		P({
			{ 0, 5.86, 7.3, 0.6, 0.62 },
			{ 0, 6, 8.6, 0.49, 0.5 },
			{ 0, 6.3, 10.2, 0.33, 0.33 },
			{ 0, 6.75, 11.8, 0.18, 0.18 },
			{ 0, 7.2, 13.2, 0.04, 0.04 },
		}),
		{ couleur = couleur, cotes = 14, pas = 3 }
	)
	local membres = { corps, tete, queue }
	for _, x in { -1, 1 } do
		local m = membre(if x < 0 then "patteG" else "patteD", { x * 1.3 * k, 5.6 * k, 1 * k }, if x < 0 then 0 else pi)
		peau(
			m,
			P({
				{ x * 0.95, 6.5, 1.2, 0.6, 0.8 },
				{ x * 1.32, 5.5, 0.95, 0.86, 1.3 },
				{ x * 1.55, 4.3, 0.35, 0.72, 1 },
				{ x * 1.66, 3.3, -0.15, 0.52, 0.66 },
				{ x * 1.7, 2.5, 0.3, 0.42, 0.52 },
				{ x * 1.72, 1.55, 0.95, 0.27, 0.3 },
				{ x * 1.72, 1, 1, 0.27, 0.3 },
				{ x * 1.72, 0.45, 0.35, 0.36, 0.34 },
				{ x * 1.72, 0.3, -0.1, 0.34, 0.26 },
			}),
			{
				couleur = function(s, _, px, py, pz)
					local c = couleur(s, 0.15, px, py, pz)
					return meler(c, nuance(c, 0.6), lisse(0.55, 0.95, s))
				end,
				cotes = 14,
				pas = 3,
			}
		)
		for e = -1, 1 do
			local dx = e * 0.42
			peau(
				m,
				P({
					{ x * 1.72 + dx * 0.4, 0.3, 0.05, 0.22, 0.22 },
					{ x * 1.72 + dx * 0.85, 0.26, -0.65, 0.2, 0.2 },
					{ x * 1.72 + dx * 1.2, 0.18, -1.3 + abs(e) * 0.2, 0.15, 0.15 },
				}),
				{ couleur = nuance(base, 0.55), cotes = 9, pas = 2 }
			)
			pointe(
				m,
				(x * 1.72 + dx * 1.2) * k,
				0.2 * k,
				(-1.3 + abs(e) * 0.2) * k,
				(x * 1.72 + dx * 1.35) * k,
				0.03 * k,
				(-1.85 + abs(e) * 0.2) * k,
				0.12 * k,
				CORNE
			)
		end
		table.insert(membres, m)
	end
	return membres
end

--------------------------------------------------------------------------------
-- Quadrupède : cheval, cerf, renard, lapin, ours… selon les mesures
--------------------------------------------------------------------------------

function GENRES.quadrupede(plan)
	local L, H, W = plan.long, plan.haut, plan.large
	local cou, T = plan.cou, plan.tete
	local base = plan.couleur
	local ventre = plan.ventre or meler(nuance(base, 1.3), { 226, 214, 196 }, 0.25)
	local patte = plan.pattes or nuance(base, 0.62)
	local couleur = robe(plan, base, function(_, u, x, y, z)
		local c = meler(ventre, base, lisse(-0.8, -0.25, u))
		c = meler(c, nuance(base, 0.68), lisse(0.45, 1, u) * 0.75)
		if plan.taches then
			c = meler(c, plan.taches, lisse(0.66, 0.74, bruit(x / W * 4.4, y / W * 4.4, z / W * 4.4)) * 0.9)
		end
		return meler(c, nuance(c, 0.82), bruit(x / W * 1.6, y / W * 1.6, z / W * 9)) -- mèches du pelage
	end)
	local hTete, zTete = H + W * 0.3 + cou, -L / 2 - W * 0.3 - cou * 0.45
	local corps = membre("corps", { 0, H, 0 })
	local epais = plan.epais or 1 -- encolure de l'ours ou du bison
	peau(corps, {
		{ 0, H + W * 0.06, L / 2 + W * 0.42, W * 0.2, W * 0.22 },
		{ 0, H + W * 0.02, L / 2 + W * 0.16, W * 0.42, W * 0.46 },
		{ 0, H, L * 0.32, W * 0.52, W * 0.57 },
		{ 0, H - W * 0.02, L * 0.06, W * 0.5, W * 0.52 },
		{ 0, H - W * 0.03, -L * 0.2, W * 0.52, W * 0.6 },
		{ 0, H + W * 0.04, -L * 0.42, W * 0.46, W * 0.62 },
		{ 0, H + W * 0.26 + cou * 0.12, -L / 2 - W * 0.02, W * 0.33 * epais, W * 0.48 * epais },
		{ 0, H + W * 0.3 + cou * 0.5, -L / 2 - W * 0.14 - cou * 0.2, W * 0.23 * epais, W * 0.33 * epais },
		{ 0, hTete - T * 0.02, zTete + T * 0.12, max(W * 0.17, T * 0.24) * epais, max(W * 0.21, T * 0.28) * epais },
		{ 0, hTete + T * 0.06, zTete - T * 0.1, T * 0.2, T * 0.22 },
	}, { couleur = couleur, cotes = 18, pas = 4 })

	if plan.laine then -- toison : grosses mèches serrées
		for n = 0, 63 do
			local s, a = (n + 0.5) / 64, n * 2.39996
			local z = L * 0.5 + W * 0.2 - s * (L + W * 0.35)
			local r = W * 0.5 * sqrt(max(0.25, 1 - (abs(s - 0.5) * 1.75) ^ 4))
			if sin(a) > -0.75 then
				local k = W * (0.17 + 0.05 * bruit(n, 1, 2))
				boule(
					corps,
					cos(a) * r,
					H + W * 0.03 + sin(a) * r * 1.05,
					z,
					k,
					k,
					k,
					nuance(base, 0.9 + 0.12 * bruit(n, 5, 5)),
					8
				)
			end
		end
	end

	-- tête : crâne, chanfrein, museau
	local tete = membre("tete", { 0, hTete - T * 0.05, zTete + T * 0.2 })
	local bas = plan.museau or 0.34 -- de combien le nez descend
	local fin = plan.fin or 0.2 -- largeur du museau
	local face = plan.face or 1 -- longueur du museau : 0,4 pour un chat, 1 pour un cheval
	local function avance(d)
		return zTete - T * (0.22 + (d - 0.22) * face)
	end
	peau(tete, {
		{ 0, hTete + T * 0.02, zTete + T * 0.4, T * 0.2, T * 0.24 },
		{ 0, hTete + T * 0.1, zTete + T * 0.12, T * 0.34, T * 0.37 },
		{ 0, hTete + T * 0.08, zTete - T * 0.22, T * 0.35, T * 0.38 },
		{ 0, hTete - T * 0.04, avance(0.6), T * (fin + 0.06), T * (0.27 + 0.06 * (1 - face)) },
		{ 0, hTete - T * bas * 0.6, avance(0.95), T * fin, T * 0.2 },
		{ 0, hTete - T * bas * 0.85, avance(1.2), T * fin * 0.92, T * 0.16 },
		{ 0, hTete - T * bas * 0.92, avance(1.3), T * fin * 0.5, T * 0.09 },
	}, {
		couleur = function(s, u, x, y, z)
			local c = couleur(s, u * 0.8 + 0.1, x, y, z)
			return meler(c, plan.nez or nuance(base, 0.4), lisse(0.8, 0.95, s) * 0.8)
		end,
		cotes = 16,
		pas = 3,
	})
	for _, x in { -1, 1 } do
		oeil(tete, x * T * 0.31, hTete + T * 0.16, zTete - T * 0.32, T * 0.075, plan.iris)
		boule(tete, x * T * fin * 0.42, hTete - T * bas * 0.78, avance(1.27), T * 0.035, T * 0.035, T * 0.05, NOIR, 5)
		local e = plan.oreilles or T * 0.36
		peau(tete, { -- oreille en cornet
			{ x * T * 0.22, hTete + T * 0.3, zTete + T * 0.12, T * 0.09, T * 0.07 },
			{
				x * (T * 0.27 + e * 0.12),
				hTete + T * 0.34 + e * 0.4,
				zTete + T * 0.14,
				max(T * 0.12, e * 0.16),
				T * 0.06,
			},
			{ x * (T * 0.27 + e * 0.24), hTete + T * 0.34 + e, zTete + T * 0.12, T * 0.02, T * 0.02 },
		}, {
			couleur = function(s, u, px, py, pz)
				return if u > 0.3 and s < 0.85
					then meler(ventre, { 220, 160, 150 }, 0.35)
					else nuance(couleur(s, 0.6, px, py, pz), 0.85)
			end,
			cotes = 9,
			pas = 3,
		})
		if plan.bois then -- ramure : une perche courbée et ses andouillers
			local B, os = plan.bois, { 176, 154, 122 }
			local bx, by, bz = x * T * 0.16, hTete + T * 0.36, zTete + T * 0.1
			local e1 = max(T * 0.075, B * 0.035)
			local perche = {
				{ bx, by, bz, e1 * 1.2, e1 * 1.2 },
				{ bx + x * B * 0.2, by + B * 0.22, bz + B * 0.12, e1, e1 },
				{ bx + x * B * 0.4, by + B * 0.5, bz + B * 0.2, e1 * 0.85, e1 * 0.85 },
				{ bx + x * B * 0.5, by + B * 0.8, bz + B * 0.1, e1 * 0.6, e1 * 0.6 },
				{ bx + x * B * 0.44, by + B * 1.05, bz - B * 0.06, e1 * 0.15, e1 * 0.15 },
			}
			peau(tete, perche, { couleur = os, cotes = 8, pas = 3 })
			for _, a in
				{
					{ 0.08, 0.1, 0.05, 0.16, 0.3, -0.24 },
					{ 0.26, 0.3, 0.15, 0.34, 0.52, -0.16 },
					{ 0.42, 0.55, 0.19, 0.7, 0.8, 0.16 },
					{ 0.49, 0.78, 0.1, 0.68, 1, 0.22 },
				}
			do
				peau(tete, {
					{ bx + x * B * a[1], by + B * a[2], bz + B * a[3], e1 * 0.75, e1 * 0.75 },
					{
						bx + x * B * (a[1] + a[4]) / 2,
						by + B * ((a[2] + a[5]) / 2 - 0.03),
						bz + B * (a[3] + a[6]) / 2,
						e1 * 0.55,
						e1 * 0.55,
					},
					{ bx + x * B * a[4], by + B * a[5], bz + B * a[6], e1 * 0.1, e1 * 0.1 },
				}, {
					couleur = function(s)
						return meler(os, IVOIRE, s)
					end,
					cotes = 7,
					pas = 2,
				})
			end
		elseif plan.cornes then -- cornes recourbées (bouquetin, chèvre, bison)
			local C = plan.cornes
			peau(tete, {
				{ x * T * 0.18, hTete + T * 0.34, zTete - T * 0.02, T * 0.1, T * 0.11 },
				{ x * T * 0.26, hTete + T * 0.4 + C * 0.5, zTete + C * 0.08, T * 0.09, T * 0.1 },
				{ x * T * 0.32, hTete + T * 0.38 + C * 0.75, zTete + C * 0.45, T * 0.07, T * 0.075 },
				{ x * T * 0.34, hTete + T * 0.3 + C * 0.65, zTete + C * 0.8, T * 0.02, T * 0.02 },
			}, {
				couleur = function(s)
					return nuance({ 120, 104, 84 }, 0.8 + 0.3 * sin(s * 70))
				end,
				cotes = 9,
				pas = 6,
			})
		end
	end
	local crin = plan.criniere
	if crin then
		for n = 0, 6 do -- mèches qui retombent le long de l'encolure
			local s = n / 6
			local y = H + W * 0.62 + (hTete + T * 0.34 - H - W * 0.62) * s
			local z = -L * 0.36 + (zTete + T * 0.12 + L * 0.36) * s
			local cote = if n % 2 == 0 then 1 else 0.6
			peau(corps, {
				{ 0, y + W * 0.05, z + W * 0.03, W * 0.05, W * 0.15 },
				{ W * 0.13 * cote, y - W * 0.02, z + W * 0.1, W * 0.05, W * 0.15 },
				{ W * 0.27 * cote, y - W * 0.36, z + W * 0.13, W * 0.035, W * 0.13 },
				{ W * 0.28 * cote, y - W * 0.6, z + W * 0.17, W * 0.01, W * 0.03 },
			}, {
				couleur = function(sm)
					return nuance(crin, 0.8 + 0.35 * sm)
				end,
				cotes = 7,
				pas = 2,
			})
		end
		peau(tete, { -- toupet
			{ 0, hTete + T * 0.46, zTete + T * 0.16, T * 0.1, T * 0.06 },
			{ 0, hTete + T * 0.44, zTete - T * 0.24, T * 0.1, T * 0.05 },
			{ T * 0.03, hTete + T * 0.26, zTete - T * 0.52, T * 0.02, T * 0.02 },
		}, { couleur = crin, cotes = 8, pas = 2 })
	end

	local membres = { corps, tete }
	if plan.yeux then -- yeux qui brillent dans le noir : un membre lumineux, qui tourne avec la tête
		local feu = membre("teteLueur", tete.pivot)
		feu.lueur = plan.yeux
		for _, x in { -1, 1 } do
			boule(
				feu,
				x * T * 0.33,
				hTete + T * 0.16,
				zTete - T * 0.33,
				T * 0.085,
				T * 0.085,
				T * 0.085,
				{ 255, 255, 255 },
				10
			)
		end
		table.insert(membres, feu)
	end
	if plan.queue and plan.queue > 0 then
		local Q = plan.queue
		local y0, z0 = H + W * 0.22, L / 2 + W * 0.3
		local queue = membre("queue", { 0, y0, z0 })
		local g = if crin then 0.17 elseif plan.touffue then 0.3 else 0.1
		local leve = plan.leve or -0.75 -- pente de la queue
		peau(queue, {
			{ 0, y0, z0 - W * 0.1, W * 0.1, W * 0.1 },
			{ 0, y0 + Q * 0.25 * leve + W * 0.06, z0 + Q * 0.28, W * g * 0.8, W * g * 0.8 },
			{ 0, y0 + Q * 0.66 * leve, z0 + Q * 0.5, W * g, W * g },
			{ 0, y0 + Q * leve, z0 + Q * 0.62, W * g * 0.7, W * g * 0.7 },
			{ 0, y0 + Q * 1.16 * leve, z0 + Q * 0.66, W * 0.02, W * 0.02 },
		}, {
			couleur = function(s, u, x, y, z)
				local c = crin or couleur(s, u * 0.5 + 0.3, x, y, z)
				return if plan.bout
					then meler(c, plan.bout, lisse(0.68, 0.78, s))
					else nuance(c, 0.85 + 0.25 * bruit(x * 14 / W, y / W, z / W))
			end,
			cotes = 12,
			pas = 3,
		})
		table.insert(membres, queue)
	end
	-- pattes : droites devant, coudées derrière ; allure diagonale
	local sabots = plan.sabots
	local gros = plan.grosses or 1
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local m = membre(
				`patte{if z < 0 then "A" else "P"}{if x < 0 then "G" else "D"}`,
				{ x * W * 0.3, H * 0.92, z * L * 0.4 },
				if x * z < 0 then 0 else pi
			)
			local px = x * W * 0.29
			local g = gros
			local pts
			if z < 0 then
				local zz = -L * 0.38
				pts = {
					{ px * 0.8, H + W * 0.14, zz, W * 0.16, W * 0.26 },
					{ px, H * 0.84, zz - W * 0.03, W * 0.2 * g, W * 0.29 * g },
					{ px * 1.03, H * 0.62, zz, W * 0.145 * g, W * 0.18 * g },
					{ px * 1.03, H * 0.44, zz - W * 0.03, W * 0.105 * g, W * 0.12 * g },
					{ px * 1.03, H * 0.38, zz - W * 0.02, W * 0.1 * g, W * 0.11 * g },
					{ px * 1.03, H * 0.22, zz + W * 0.02, W * 0.072 * g, W * 0.08 * g },
					{ px * 1.03, H * 0.1, zz, W * 0.085 * g, W * 0.095 * g },
					{ px * 1.03, H * 0.045, zz - W * 0.05, W * 0.1 * g, W * 0.12 * g },
				}
			else
				local zz = L * 0.4
				pts = {
					{ px * 0.75, H + W * 0.16, zz, W * 0.2, W * 0.34 },
					{ px, H * 0.86, zz - W * 0.02, W * 0.24 * g, W * 0.38 * g },
					{ px * 1.05, H * 0.64, zz - W * 0.08, W * 0.18 * g, W * 0.25 * g },
					{ px * 1.05, H * 0.47, zz + W * 0.08, W * 0.11 * g, W * 0.14 * g },
					{ px * 1.05, H * 0.37, zz + W * 0.22, W * 0.085 * g, W * 0.12 * g },
					{ px * 1.05, H * 0.22, zz + W * 0.17, W * 0.075 * g, W * 0.085 * g },
					{ px * 1.05, H * 0.1, zz + W * 0.12, W * 0.085 * g, W * 0.095 * g },
					{ px * 1.05, H * 0.045, zz + W * 0.06, W * 0.1 * g, W * 0.12 * g },
				}
			end
			peau(m, pts, {
				couleur = function(s, _, sx, sy, sz)
					local c = couleur(s, 0.1, sx, sy, sz)
					return meler(c, patte, lisse(0.3, 0.75, s))
				end,
				cotes = 12,
				pas = 3,
			})
			local pied = pts[#pts]
			if sabots then
				peau(m, {
					{ pied[1], H * 0.075, pied[3], W * 0.1 * g, W * 0.12 * g },
					{ pied[1], H * 0.03, pied[3] - W * 0.02, W * 0.13 * g, W * 0.15 * g },
					{ pied[1], 0.01, pied[3] - W * 0.03, W * 0.14 * g, W * 0.165 * g },
				}, { couleur = CORNE, cotes = 10, pas = 1 })
			else
				peau(m, { -- coussinets et doigts
					{ pied[1], H * 0.05, pied[3] + W * 0.12, W * 0.08 * g, H * 0.035 },
					{ pied[1], H * 0.055, pied[3] - W * 0.04, W * 0.13 * g, H * 0.05 },
					{ pied[1], H * 0.045, pied[3] - W * 0.2, W * 0.125 * g, H * 0.042 },
					{ pied[1], H * 0.03, pied[3] - W * 0.27, W * 0.07 * g, H * 0.02 },
				}, { couleur = nuance(patte, 0.9), cotes = 10, pas = 2 })
				if plan.griffes then
					for e = -1, 1 do
						pointe(
							m,
							pied[1] + e * W * 0.08,
							H * 0.045,
							pied[3] - W * 0.22,
							pied[1] + e * W * 0.1,
							H * 0.004,
							pied[3] - W * 0.42,
							W * 0.035,
							CORNE
						)
					end
				end
			end
			table.insert(membres, m)
		end
	end
	return membres
end

--------------------------------------------------------------------------------
-- Oiseau : échassier, canard, pingouin, hibou… et dragonnet
--------------------------------------------------------------------------------

function GENRES.oiseau(plan)
	local r, h, cou = plan.corps, plan.haut, plan.cou
	local dos, ventre = plan.couleur, plan.ventre or plan.couleur
	local corps = membre("corps", { 0, h, 0 })
	local plumes = robe(plan, dos, function(_, u, x, _, z)
		local c = meler(ventre, dos, lisse(-0.35, 0.25, u))
		return nuance(c, 0.86 + 0.22 * sin((z + abs(x) * 0.6) / r * 16) * lisse(0, 0.5, u)) -- rangs de plumes
	end)
	peau(corps, {
		{ 0, h + r * 0.22, r * 2, r * 0.12, r * 0.06 },
		{ 0, h + r * 0.14, r * 1.35, r * 0.32, r * 0.26 },
		{ 0, h, r * 0.6, r * 0.56, r * 0.55 },
		{ 0, h - r * 0.04, -r * 0.2, r * 0.64, r * 0.68 },
		{ 0, h + r * 0.06, -r * 0.85, r * 0.5, r * 0.56 },
		{ 0, h + r * 0.28, -r * 1.2, r * 0.28, r * 0.34 },
		{ 0, h + r * 0.42, -r * 1.3, r * 0.16, r * 0.2 },
	}, { couleur = plumes, cotes = 16, pas = 3 })
	for n = -2, 2 do -- éventail de la queue
		peau(corps, {
			{ n * r * 0.07, h + r * 0.2, r * 1.25, r * 0.1, r * 0.04 },
			{ n * r * 0.17, h + r * 0.24, r * 1.85, r * 0.13, r * 0.03 },
			{ n * r * 0.26, h + r * 0.22, r * 2.35, r * 0.04, r * 0.015 },
		}, { couleur = nuance(plan.queue or dos, 0.8 + (n % 2) * 0.18), cotes = 7, pas = 2 })
	end
	local yT, zT = h + r * 0.5 + cou, -r * 1.3 - cou * 0.3
	local g = plan.grosseTete or 1
	local tete = membre("tete", { 0, h + r * 0.4, -r * 1.15 })
	local cTete = plan.tete or dos
	local cCou = plan.colCou or meler(ventre, cTete, 0.4)
	peau(tete, { -- cou en S, puis crâne
		{ 0, h + r * 0.2, -r * 0.95, r * 0.36, r * 0.4 },
		{ 0, h + r * 0.45 + cou * 0.15, -r * 1.25 - cou * 0.1, r * 0.25, r * 0.28 },
		{ 0, h + r * 0.45 + cou * 0.5, -r * 1.2 + cou * 0.02, r * 0.17 * g, r * 0.19 * g },
		{ 0, yT - r * 0.14, zT + r * 0.2, r * 0.2 * g, r * 0.22 * g },
		{ 0, yT + r * 0.08, zT + r * 0.06, r * 0.34 * g, r * 0.35 * g },
		{ 0, yT + r * 0.06, zT - r * 0.2, r * 0.3 * g, r * 0.29 * g },
		{ 0, yT - r * 0.02, zT - r * 0.42, r * 0.12 * g, r * 0.12 * g },
	}, {
		couleur = function(s)
			return meler(cCou, cTete, lisse(0.45, 0.7, s))
		end,
		cotes = 14,
		pas = 3,
	})
	local b = plan.longBec
	peau(tete, {
		{ 0, yT - r * 0.02, zT - r * 0.3, r * 0.13 * g, r * 0.12 * g },
		{ 0, yT - r * 0.04, zT - r * 0.36 - b * 0.4, r * 0.1 * g, r * 0.075 * g },
		{ 0, yT - r * 0.08 - b * (plan.crochu or 0.04), zT - r * 0.36 - b, r * 0.02, r * 0.02 },
	}, {
		couleur = function(s)
			return meler(plan.bec, nuance(plan.bec, 0.45), lisse(0.6, 1, s))
		end,
		cotes = 9,
		pas = 3,
	})
	for _, x in { -1, 1 } do
		if plan.chouette then -- grands yeux de face, dans leur disque de plumes
			boule(
				tete,
				x * r * 0.15 * g,
				yT + r * 0.12,
				zT - r * 0.24 * g,
				r * 0.15 * g,
				r * 0.16 * g,
				r * 0.08 * g,
				nuance(ventre, 1.1),
				12
			)
			boule(
				tete,
				x * r * 0.15 * g,
				yT + r * 0.13,
				zT - r * 0.31 * g,
				r * 0.085 * g,
				r * 0.085 * g,
				r * 0.04 * g,
				plan.iris,
				12
			)
			boule(
				tete,
				x * r * 0.15 * g,
				yT + r * 0.13,
				zT - r * 0.345 * g,
				r * 0.045 * g,
				r * 0.045 * g,
				r * 0.02 * g,
				NOIR,
				8
			)
		else
			oeil(tete, x * r * 0.27 * g, yT + r * 0.12, zT - r * 0.18 * g, r * 0.07 * g, plan.iris)
		end
		if plan.aigrettes then
			pointe(
				tete,
				x * r * 0.2 * g,
				yT + r * 0.3 * g,
				zT,
				x * r * 0.34 * g,
				yT + r * 0.72 * g,
				zT + r * 0.08,
				r * 0.09,
				nuance(dos, 0.7)
			)
		end
	end
	local membres = { corps, tete }
	local aile = plan.aile or dos
	for _, x in { -1, 1 } do
		local m = membre(if x < 0 then "aileG" else "aileD", { x * r * 0.45, h + r * 0.3, -r * 0.4 })
		if plan.ouvertes then -- ailes déployées : trois rangs de rémiges
			for n = 0, 5 do
				local s = n / 5
				local bx = x * r * (0.4 + s * 1.5)
				peau(m, {
					{ bx, h + r * (0.32 + s * 0.35), -r * (0.35 - s * 0.1), r * 0.2, r * 0.07 },
					{ bx + x * r * 0.1, h + r * (0.28 + s * 0.35), r * 0.25, r * 0.2, r * 0.04 },
					{
						bx + x * r * (0.16 + s * 0.2),
						h + r * (0.2 + s * 0.35),
						r * (0.95 - s * 0.35),
						r * 0.04,
						r * 0.015,
					},
				}, {
					couleur = function(q)
						return nuance(aile, 1.05 - 0.4 * q + (n % 2) * 0.08)
					end,
					cotes = 8,
					pas = 2,
				})
			end
			peau(m, {
				{ x * r * 0.35, h + r * 0.3, -r * 0.4, r * 0.1, r * 0.13 },
				{ x * r * 1.1, h + r * 0.55, -r * 0.52, r * 0.1, r * 0.1 },
				{ x * r * 2, h + r * 0.72, -r * 0.3, r * 0.03, r * 0.03 },
			}, { couleur = nuance(aile, 0.9), cotes = 8, pas = 3 })
		else -- repliées contre le flanc, plumes en écailles puis longues rémiges
			for n = 0, 3 do
				local s = n / 3
				peau(m, {
					{ x * r * (0.5 + 0.03 * s), h + r * (0.34 - s * 0.2), -r * 0.62, r * 0.09, r * 0.16 },
					{ x * r * (0.64 - 0.02 * n), h + r * (0.26 - s * 0.2), r * 0.1, r * 0.08, r * 0.24 },
					{ x * r * (0.5 - 0.05 * n), h + r * (0.22 - s * 0.1), r * (1.1 + 0.18 * n), r * 0.05, r * 0.13 },
					{ x * r * (0.34 - 0.04 * n), h + r * 0.2, r * (1.6 + 0.18 * n), r * 0.015, r * 0.03 },
				}, {
					couleur = function(q)
						return nuance(aile, 1.08 - 0.22 * s - 0.3 * q)
					end,
					cotes = 8,
					pas = 3,
				})
			end
		end
		table.insert(membres, m)
		if plan.pattes then
			local p = membre(
				if x < 0 then "patteG" else "patteD",
				{ x * r * 0.26, h - r * 0.4, r * 0.05 },
				if x < 0 then 0 else pi
			)
			local e = 0.055 * r + 0.03
			peau(p, {
				{ x * r * 0.26, h - r * 0.3, r * 0.05, r * 0.2, r * 0.24 },
				{ x * r * 0.27, h - r * 0.72, r * 0.06, r * 0.1, r * 0.11 },
				{ x * r * 0.27, (h - r * 0.7) * 0.55, r * 0.16, e * 1.3, e * 1.3 },
				{ x * r * 0.27, (h - r * 0.7) * 0.5, r * 0.15, e * 1.3, e * 1.3 },
				{ x * r * 0.27, h * 0.06, 0, e, e },
			}, {
				couleur = function(s)
					return if s < 0.3 then ventre else plan.pattes
				end,
				cotes = 8,
				pas = 2,
			})
			for d = -1, 1 do
				peau(p, {
					{ x * r * 0.27, h * 0.05, 0, e, e },
					{ x * r * 0.27 + d * r * 0.14, e * 0.8, -r * 0.24, e * 0.9, e * 0.7 },
					{ x * r * 0.27 + d * r * 0.22, e * 0.4, -r * 0.46, e * 0.2, e * 0.2 },
				}, { couleur = plan.pattes, cotes = 6, pas = 2 })
			end
			table.insert(membres, p)
		end
	end
	return membres
end

--------------------------------------------------------------------------------
-- Poisson et monstre marin
--------------------------------------------------------------------------------

function GENRES.poisson(plan)
	local c = plan.couleur
	local k = plan.k or 1
	local corps = membre("corps", { 0, 0, 0 })
	local ecailles = robe(plan, c, function(s, u, _, y, z)
		local a = meler({ 236, 238, 232 }, c, lisse(-0.6, 0.1, u))
		a = meler(a, nuance(c, 0.5), lisse(0.4, 1, u))
		if plan.raie then
			a = meler(a, plan.raie, lisse(0.5, 0.8, sin(z / k * 7)) * 0.8)
		end
		return nuance(a, 0.88 + 0.24 * (sin(z / k * 24 + s) * sin(y / k * 24) * 0.5 + 0.5))
	end)
	peau(corps, {
		{ 0, 0.02 * k, 1.35 * k, 0.05 * k, 0.16 * k },
		{ 0, 0.02 * k, 0.95 * k, 0.13 * k, 0.26 * k },
		{ 0, 0.02 * k, 0.3 * k, 0.28 * k, 0.52 * k },
		{ 0, 0, -0.4 * k, 0.33 * k, 0.58 * k },
		{ 0, -0.02 * k, -1 * k, 0.26 * k, 0.4 * k },
		{ 0, -0.05 * k, -1.35 * k, 0.12 * k, 0.17 * k },
		{ 0, -0.06 * k, -1.45 * k, 0.05 * k, 0.07 * k },
	}, { couleur = ecailles, cotes = 14, pas = 3 })
	local nageoire = nuance(c, 1.2)
	local dorsale = corps
	if plan.brille then -- poisson rare : sa dorsale luit dans l'eau
		dorsale = membre("corpsLueur", { 0, 0, 0 })
		dorsale.lueur = plan.brille
	end
	for n = 0, 4 do -- dorsale en rayons
		local z = (-0.45 + n * 0.3) * k
		peau(dorsale, {
			{ 0, 0.42 * k, z, 0.03 * k, 0.2 * k },
			{ 0, (0.8 - n * 0.05) * k, z + 0.16 * k, 0.02 * k, 0.17 * k },
			{ 0, (1 - n * 0.09) * k, z + 0.32 * k, 0.01 * k, 0.04 * k },
		}, { couleur = if plan.brille then { 255, 255, 255 } else nageoire, cotes = 6, pas = 1 })
	end
	for _, x in { -1, 1 } do
		peau(corps, {
			{ x * 0.28 * k, -0.12 * k, -0.6 * k, 0.05 * k, 0.1 * k },
			{ x * 0.5 * k, -0.26 * k, -0.3 * k, 0.03 * k, 0.16 * k },
			{ x * 0.62 * k, -0.36 * k, 0.05 * k, 0.01 * k, 0.03 * k },
		}, { couleur = nageoire, cotes = 6, pas = 2 })
		oeil(corps, x * 0.24 * k, 0.12 * k, -1.05 * k, 0.085 * k, { 240, 210, 90 })
	end
	local queue = membre("queue", { 0, 0, 1.2 * k })
	for _, y in { -1, 1 } do
		peau(queue, {
			{ 0, y * 0.05 * k, 1.15 * k, 0.05 * k, 0.12 * k },
			{ 0, y * 0.34 * k, 1.6 * k, 0.03 * k, 0.17 * k },
			{ 0, y * 0.72 * k, 2 * k, 0.01 * k, 0.04 * k },
		}, { couleur = nageoire, cotes = 7, pas = 2 })
	end
	return if dorsale == corps then { corps, queue } else { corps, queue, dorsale }
end

function GENRES.pieuvre(plan)
	local c = plan.couleur
	local corps = membre("corps", { 0, 0, 0 })
	local peauDe = robe(plan, c, function(_, u, x, y, z)
		local a = meler(nuance(c, 1.35), c, lisse(-0.8, 0.1, u))
		a = meler(a, nuance(c, 0.55), lisse(0.55, 0.75, bruit(x * 0.55, y * 0.55, z * 0.55)))
		return meler(a, { 226, 168, 190 }, lisse(0.72, 0.8, bruit(x * 1.7 + 5, y * 1.7, z * 1.7)) * 0.6)
	end)
	peau(corps, {
		{ 0, -3, 0.4, 5.4, 5.2 },
		{ 0, 0, 0, 5.9, 5.8 },
		{ 0, 3.6, 0, 5.5, 5.6 },
		{ 0, 7, 0.8, 4.9, 5.1 },
		{ 0, 10.4, 2, 5.1, 5.2 },
		{ 0, 13.6, 3.4, 4.2, 4.3 },
		{ 0, 16, 4.6, 2.2, 2.3 },
		{ 0, 16.8, 5, 0.6, 0.6 },
	}, { couleur = peauDe, cotes = 20, pas = 3 })
	for _, x in { -1, 1 } do
		peau(corps, { -- paupière lourde, œil d'or à pupille fendue
			{ x * 1.3, 6.6, -4.1, 0.5, 0.5 },
			{ x * 2.7, 7, -4.6, 0.75, 0.85 },
			{ x * 4.1, 6.5, -3.7, 0.4, 0.5 },
		}, { couleur = nuance(c, 0.6), cotes = 10, pas = 3 })
		boule(corps, x * 2.7, 5.5, -4.5, 1.25, 1.25, 1.1, { 255, 208, 80 }, 14)
		boule(corps, x * 2.75, 5.5, -5.35, 0.85, 0.24, 0.35, NOIR, 10)
		boule(corps, x * 2.75 - 0.35, 6, -5.45, 0.2, 0.2, 0.15, { 255, 255, 255 }, 6)
	end
	local membres = { corps }
	for n = 0, 6 do
		local a = -1.9 + n * 0.63
		local ca, sa = cos(-a), sin(-a)
		local function place(x, y, z)
			return x * ca + z * sa, y, -x * sa + z * ca
		end
		local bx, by, bz = place(0, -1.5, -4)
		local m = membre("tentacule" .. n, { bx, by, bz }, n * 1.3)
		local haut, pts = 7 + (n % 3) * 3.4, {}
		for k = 0, 7 do
			local t = k / 7
			local x, y, z = place(sin(t * 3 + n) * 1.8 * t, -1.5 + haut * sin(t * 2.5), -4 - t * (10 + n % 2 * 3))
			local r = 1.55 * (1 - t) ^ 0.8 + 0.12
			table.insert(pts, { x, y, z, r, r })
		end
		peau(m, pts, { couleur = peauDe, cotes = 10, pas = 2 })
		for k = 1, 12 do -- ventouses, deux rangs sous le bras
			local t = 0.12 + k / 12 * 0.78
			local i = floor(t * 7) + 1
			local f = t * 7 - (i - 1)
			local p, q = pts[i], pts[min(8, i + 1)]
			local r = p[4] + (q[4] - p[4]) * f
			for _, x in { -0.42, 0.42 } do
				local vx, _, vz = place(x * r, 0, 0)
				boule(
					m,
					p[1] + (q[1] - p[1]) * f + vx,
					p[2] + (q[2] - p[2]) * f - r * 0.86,
					p[3] + (q[3] - p[3]) * f + vz,
					r * 0.26,
					r * 0.2,
					r * 0.26,
					{ 238, 190, 200 },
					7
				)
			end
		end
		table.insert(membres, m)
	end
	return membres
end

--------------------------------------------------------------------------------
-- Humain : taille d'un personnage Roblox (5,5 studs), proportions plus naturelles
--------------------------------------------------------------------------------

function GENRES.humain(plan)
	local chair, haut, bas, poil = plan.peau, plan.haut, plan.bas, plan.cheveux
	local carrure = plan.carrure or 1
	local tissu = function(c, plis)
		return function(_, _, x, y, z)
			local f = sin(y * plis + sin(x * 5) * 1.4 + z * 3) * 0.07 -- plis du tissu
			return nuance(c, 0.93 + f + 0.1 * (bruit(x * 9, y * 9, z * 9) - 0.5))
		end
	end
	local corps = membre("corps", { 0, 3, 0 })
	local laine = tissu(haut, 7)
	local ouvert = plan.chemise
	peau(corps, {
		{ 0, 2.34, 0, 0.5 * carrure, 0.33 },
		{ 0, 2.6, 0, 0.52 * carrure, 0.345 },
		{ 0, 3, 0.01, 0.51 * carrure, 0.34 },
		{ 0, 3.5, 0, 0.6 * carrure, 0.38 },
		{ 0, 3.92, 0.02, 0.68 * carrure, 0.37 },
		{ 0, 4.14, 0.03, 0.56 * carrure, 0.31 },
		{ 0, 4.27, 0.03, 0.27, 0.24 },
		{ 0, 4.34, 0.03, 0.2, 0.2 },
	}, {
		couleur = function(s, u, x, y, z)
			if ouvert and z < 0 and abs(x) < 0.05 + (y - 2.2) * 0.09 then
				return nuance(ouvert, 0.95)
			end
			return laine(s, u, x, y, z)
		end,
		cotes = 22,
		pas = 4,
	})
	peau(corps, { -- ceinture
		{ 0, 2.36, 0, 0.545 * carrure, 0.365 },
		{ 0, 2.44, 0, 0.55 * carrure, 0.37 },
		{ 0, 2.52, 0, 0.545 * carrure, 0.365 },
	}, { couleur = { 62, 44, 34 }, cotes = 18, pas = 1 })
	boule(corps, 0, 2.44, -0.375, 0.09, 0.07, 0.03, { 206, 178, 104 }, 8)
	peau(corps, { -- col
		{ 0, 4.2, 0.03, 0.32, 0.29 },
		{ 0, 4.32, 0.03, 0.245, 0.245 },
		{ 0, 4.4, 0.04, 0.235, 0.235 },
	}, { couleur = nuance(haut, 0.72), cotes = 14, pas = 1 })
	if plan.echarpe then -- écharpe épaisse, un pan qui pend devant
		peau(corps, {
			{ 0, 4.4, 0, 0.27, 0.27 },
			{ 0, 4.32, 0, 0.42, 0.4 },
			{ 0, 4.12, 0, 0.5, 0.46 },
			{ 0, 3.92, 0, 0.46, 0.43 },
			{ 0, 3.84, 0, 0.3, 0.3 },
		}, { couleur = tissu(plan.echarpe, 5), cotes = 22, pas = 3 })
		peau(corps, {
			{ 0.22, 4, -0.4, 0.15, 0.06 },
			{ 0.25, 3.5, -0.46, 0.17, 0.05 },
			{ 0.24, 3, -0.44, 0.19, 0.05 },
			{ 0.24, 2.92, -0.44, 0.12, 0.03 },
		}, { couleur = tissu(plan.echarpe, 5), cotes = 12, pas = 3 })
	end
	if plan.manteau then -- long manteau fendu devant
		peau(corps, {
			{ 0, 2.6, 0, 0.55 * carrure, 0.38 },
			{ 0, 2.1, 0.02, 0.62 * carrure, 0.44 },
			{ 0, 1.4, 0.05, 0.7 * carrure, 0.5 },
			{ 0, 0.75, 0.08, 0.78 * carrure, 0.56 },
		}, { couleur = tissu(plan.manteau, 3), cotes = 20, pas = 3 })
	end
	if plan.tablier then
		peau(corps, {
			{ 0, 1.75, -0.33, 0.46, 0.05 },
			{ 0, 2.5, -0.37, 0.44, 0.05 },
			{ 0, 3.2, -0.36, 0.36, 0.05 },
			{ 0, 3.75, -0.38, 0.26, 0.04 },
		}, { couleur = tissu(plan.tablier, 5), cotes = 10, pas = 3 })
	end

	local tete = membre("tete", { 0, 4.35, 0.02 })
	peau(tete, {
		{ 0, 4.2, 0.04, 0.17, 0.17 },
		{ 0, 4.42, 0.03, 0.165, 0.17 },
		{ 0, 4.54, -0.05, 0.22, 0.26 },
		{ 0, 4.68, -0.05, 0.31, 0.36 },
		{ 0, 4.86, -0.02, 0.37, 0.42 },
		{ 0, 5.04, 0, 0.395, 0.45 },
		{ 0, 5.22, 0.02, 0.375, 0.43 },
		{ 0, 5.37, 0.03, 0.27, 0.31 },
		{ 0, 5.43, 0.03, 0.12, 0.14 },
	}, {
		couleur = function(_, _, x, y, z)
			local c = chair
			if z < -0.2 then -- joues et lèvres
				c = meler(c, { 214, 104, 92 }, (1 - lisse(0, 0.13, sqrt((abs(x) - 0.2) ^ 2 + (y - 4.8) ^ 2))) * 0.22)
			end
			return nuance(c, 0.97 + 0.05 * bruit(x * 8, y * 8, z * 8))
		end,
		cotes = 20,
		pas = 3,
	})
	peau(tete, { -- nez
		{ 0, 5.0, -0.41, 0.04, 0.05 },
		{ 0, 4.9, -0.45, 0.055, 0.06 },
		{ 0, 4.83, -0.45, 0.07, 0.06 },
		{ 0, 4.79, -0.42, 0.04, 0.03 },
	}, { couleur = nuance(chair, 0.96), cotes = 8, pas = 2 })
	peau(tete, { -- bouche
		{ -0.12, 4.67, -0.375, 0.012, 0.016 },
		{ 0, 4.655, -0.405, 0.012, 0.022 },
		{ 0.12, 4.67, -0.375, 0.012, 0.016 },
	}, { couleur = meler(chair, { 150, 54, 54 }, 0.65), cotes = 6, pas = 3 })
	for _, x in { -1, 1 } do
		boule(tete, x * 0.155, 4.97, -0.365, 0.072, 0.05, 0.05, { 246, 244, 240 }, 10)
		boule(tete, x * 0.15, 4.97, -0.405, 0.034, 0.038, 0.022, plan.yeux or { 70, 50, 38 }, 8)
		boule(tete, x * 0.15, 4.972, -0.42, 0.016, 0.018, 0.012, NOIR, 6)
		peau(tete, { -- sourcil
			{ x * 0.07, 5.06, -0.42, 0.018, 0.018 },
			{ x * 0.155, 5.085, -0.415, 0.02, 0.02 },
			{ x * 0.24, 5.05, -0.36, 0.012, 0.012 },
		}, { couleur = nuance(poil, 0.8), cotes = 6, pas = 2 })
		peau(tete, { -- oreille
			{ x * 0.375, 4.8, 0.03, 0.03, 0.04 },
			{ x * 0.42, 4.92, 0.05, 0.035, 0.075 },
			{ x * 0.4, 5.03, 0.05, 0.02, 0.05 },
		}, { couleur = nuance(chair, 0.93), cotes = 8, pas = 2 })
	end
	local coiffe = plan.coiffure or 1
	local meche = function(_, _, x, y, z)
		return nuance(poil, 0.75 + 0.5 * bruit(x * 22, y * 3, z * 22))
	end
	peau(tete, { -- calotte : dégage le visage, descend sur la nuque
		{ 0, if coiffe == 2 then 4.3 else 4.72, 0.24, 0.31, 0.2 },
		{ 0, 4.92, 0.17, 0.4, 0.33 },
		{ 0, 5.1, 0.1, 0.43, 0.41 },
		{ 0, 5.26, 0.03, 0.425, 0.475 },
		{ 0, 5.42, 0.02, 0.33, 0.37 },
		{ 0, 5.52, 0.03, 0.13, 0.15 },
	}, { couleur = meche, cotes = 18, pas = 3 })
	if coiffe == 2 then -- cheveux longs, sur les épaules
		for _, x in { -1, 1 } do
			peau(tete, {
				{ x * 0.3, 5.2, 0.02, 0.13, 0.22 },
				{ x * 0.41, 4.8, 0.08, 0.09, 0.2 },
				{ x * 0.4, 4.4, 0.1, 0.1, 0.18 },
				{ x * 0.34, 4.08, 0.12, 0.03, 0.06 },
			}, { couleur = meche, cotes = 10, pas = 3 })
		end
	elseif coiffe == 3 then -- chignon
		boule(tete, 0, 5.4, 0.4, 0.19, 0.19, 0.19, meche, 12)
	elseif coiffe == 4 then -- barbe
		peau(tete, {
			{ 0, 4.86, -0.08, 0.375, 0.4 },
			{ 0, 4.68, -0.09, 0.335, 0.385 },
			{ 0, 4.5, -0.13, 0.23, 0.28 },
			{ 0, 4.36, -0.17, 0.07, 0.09 },
		}, { couleur = meche, cotes = 16, pas = 3 })
	end
	if plan.chapeau then
		local c = plan.chapeau
		peau(tete, {
			{ 0, 5.24, 0.03, 0.8, 0.84 },
			{ 0, 5.29, 0.03, 0.78, 0.82 },
			{ 0, 5.31, 0.03, 0.46, 0.51 },
			{ 0, 5.5, 0.03, 0.43, 0.47 },
			{ 0, 5.72, 0.03, 0.34, 0.38 },
			{ 0, 5.76, 0.03, 0.1, 0.1 },
		}, {
			couleur = function(s, _, x, y, z)
				if y > 5.3 and y < 5.42 then
					return nuance(haut, 0.7)
				end
				return nuance(c, 0.85 + 0.25 * bruit(x * 16, y * 26, z * 16) + s * 0.05)
			end,
			cotes = 22,
			pas = 2,
		})
	elseif plan.bonnet then
		peau(tete, {
			{ 0, 5.1, 0.03, 0.455, 0.5 },
			{ 0, 5.22, 0.03, 0.46, 0.505 },
			{ 0, 5.42, 0.04, 0.38, 0.42 },
			{ 0, 5.62, 0.06, 0.2, 0.22 },
			{ 0, 5.68, 0.06, 0.08, 0.08 },
		}, {
			couleur = function(_, u, x, y)
				return nuance(plan.bonnet, 0.85 + 0.2 * sin(math.atan2(u, x) * 14) * (if y < 5.24 then 0.3 else 1))
			end,
			cotes = 24,
			pas = 3,
		})
	end
	if plan.casque then -- casque de mineur et sa lampe
		peau(tete, {
			{ 0, 5.14, 0, 0.56, 0.64 },
			{ 0, 5.18, 0, 0.55, 0.63 },
			{ 0, 5.2, 0.02, 0.455, 0.51 },
			{ 0, 5.42, 0.03, 0.42, 0.47 },
			{ 0, 5.62, 0.03, 0.26, 0.29 },
			{ 0, 5.68, 0.03, 0.08, 0.09 },
		}, { couleur = plan.casque, cotes = 20, pas = 2 })
		boule(tete, 0, 5.36, -0.48, 0.1, 0.1, 0.07, { 120, 122, 128 }, 10)
		boule(tete, 0, 5.36, -0.53, 0.075, 0.075, 0.05, { 255, 250, 220 }, 10)
	end
	if plan.masque then
		peau(tete, {
			{ 0, 4.9, 0, 0.395, 0.445 },
			{ 0, 4.98, 0, 0.405, 0.455 },
			{ 0, 5.06, 0, 0.402, 0.455 },
		}, { couleur = { 24, 24, 28 }, cotes = 20, pas = 1 })
		for _, x in { -1, 1 } do
			boule(tete, x * 0.155, 4.98, -0.425, 0.06, 0.036, 0.03, { 246, 244, 240 }, 8)
			boule(tete, x * 0.15, 4.98, -0.45, 0.02, 0.022, 0.012, NOIR, 6)
		end
	end

	local membres = { corps, tete }
	for _, x in { -1, 1 } do
		local ep = x * 0.7 * carrure
		local bras = membre(if x < 0 then "brasG" else "brasD", { ep, 3.95, 0.02 }, if x < 0 then pi else 0)
		local court = plan.manches == "courtes"
		peau(bras, {
			{ ep * 0.78, 4.02, 0.02, 0.12, 0.15 },
			{ ep * 1.02, 3.84, 0.02, 0.175, 0.2 },
			{ ep * 1.12, 3.45, 0.03, 0.165, 0.185 },
			{ ep * 1.18, 3.1, 0.03, 0.155, 0.175 },
			{ ep * 1.2, 2.7, -0.03, 0.13, 0.15 },
			{ ep * 1.2, 2.45, -0.07, 0.12, 0.135 },
		}, {
			couleur = function(s, u, px, py, pz)
				return if court and py < 3.35 then nuance(chair, 0.96) else laine(s, u, px, py, pz)
			end,
			cotes = 14,
			pas = 3,
		})
		peau(bras, { -- main
			{ ep * 1.2, 2.5, -0.06, 0.085, 0.095 },
			{ ep * 1.21, 2.34, -0.09, 0.085, 0.13 },
			{ ep * 1.2, 2.16, -0.11, 0.075, 0.125 },
			{ ep * 1.17, 2.02, -0.12, 0.05, 0.08 },
		}, { couleur = chair, cotes = 10, pas = 3 })
		peau(bras, { -- pouce
			{ ep * 1.17, 2.36, -0.17, 0.045, 0.045 },
			{ ep * 1.13, 2.24, -0.24, 0.04, 0.04 },
			{ ep * 1.12, 2.14, -0.25, 0.025, 0.025 },
		}, { couleur = nuance(chair, 0.96), cotes = 7, pas = 2 })
		table.insert(membres, bras)
	end
	local toile = tissu(bas, 5)
	for _, x in { -1, 1 } do
		local jx = x * 0.27 * carrure
		local jambe = membre(if x < 0 then "jambeG" else "jambeD", { jx, 2.35, 0 }, if x < 0 then 0 else pi)
		peau(jambe, {
			{ jx * 0.9, 2.5, 0, 0.25 * carrure, 0.31 },
			{ jx, 2.15, 0, 0.275, 0.32 },
			{ jx * 1.02, 1.7, -0.01, 0.24, 0.275 },
			{ jx * 1.02, 1.25, -0.03, 0.195, 0.225 },
			{ jx * 1.02, 0.8, 0.02, 0.18, 0.21 },
			{ jx * 1.02, 0.32, 0.03, 0.17, 0.195 },
			{ jx * 1.02, 0.24, 0.03, 0.165, 0.19 },
		}, { couleur = toile, cotes = 14, pas = 3 })
		local cuir = plan.chaussures or { 74, 52, 40 }
		peau(jambe, { -- chaussure et semelle
			{ jx * 1.02, 0.17, 0.24, 0.1, 0.13 },
			{ jx * 1.02, 0.19, 0.12, 0.165, 0.19 },
			{ jx * 1.03, 0.15, -0.12, 0.17, 0.15 },
			{ jx * 1.05, 0.12, -0.36, 0.165, 0.115 },
			{ jx * 1.05, 0.09, -0.5, 0.09, 0.07 },
		}, {
			couleur = function(_, u)
				return if u < -0.55 then nuance(cuir, 0.45) else cuir
			end,
			cotes = 12,
			pas = 3,
		})
		table.insert(membres, jambe)
	end
	return membres
end

--------------------------------------------------------------------------------

-- Pour dessiner d'autres créatures et des objets avec la même peau (Bestiaire.luau, Objets.luau).
Chair.outils = {
	bruit = bruit,
	meler = meler,
	nuance = nuance,
	lisse = lisse,
	membre = membre,
	sommet = sommet,
	triangle = triangle,
	peau = peau,
	boule = boule,
	pointe = pointe,
	robe = robe,
	finesse = function()
		return finesse
	end,
}

-- Tous les membres d'une créature. `fin` : 1 = de près, 0,6 = téléphone.
function Chair.creature(plan, fin: number?)
	local f = GENRES[plan.g]
	assert(f, `créature inconnue : {plan.g}`)
	finesse = fin or 1
	return finir(f(plan))
end

-- Tenues d'une affiche (plan.pose) : un bras levé pour saluer, les deux pour porter un œuf au-dessus
-- de la tête, ou assis à cheval, rênes en main.
local TENUES = {
	salut = { brasD = { 0.12, 0, 2.5 }, brasG = { 0, 0, -0.12 } },
	porte = { brasD = { 0, 0, 2.85 }, brasG = { 0, 0, -2.85 } },
	cheval = {
		brasG = { 0.95, 0, 0.12 },
		brasD = { 0.95, 0, -0.12 },
		jambeG = { 0.6, 0, -0.5 },
		jambeD = { 0.6, 0, 0.5 },
	},
}

-- Angles d'un membre au repos : tenue d'affiche, ou bras qui portent quelque chose.
function Chair.repos(nom: string, plan): (number, number, number)
	local tenue = TENUES[plan.pose] and TENUES[plan.pose][nom]
	if tenue then
		return tenue[1], tenue[2], tenue[3]
	end
	return if plan.poseBras and string.sub(nom, 1, 4) == "bras" then plan.poseBras else 0, 0, 0
end

--[[
	Pose d'un membre : angles (x, y, z) autour de son pivot.
	t = secondes ; pas = distance parcourue, en longueurs de patte ; allure = 0 arrêté … 1 course ;
	regard = angle de la tête vers le joueur, déjà limité.
]]
function Chair.pose(nom: string, phase: number?, t: number, pas: number, allure: number, regard: number, plan)
	local prefixe = string.sub(nom, 1, 4)
	if prefixe == "roue" then
		return (pi - pas) % (2 * pi) - pi, 0, 0
	elseif prefixe == "patt" or prefixe == "jamb" then
		return sin(pas + (phase or 0)) * (0.12 + 0.5 * allure) * min(1, allure * 6), 0, 0
	elseif prefixe == "bras" then
		if plan and plan.poseBras then -- les mains tiennent quelque chose
			return plan.poseBras + sin(t * 2.2) * 0.04, 0, 0
		end
		return sin(pas + (phase or 0)) * (0.1 + 0.45 * allure) * min(1, allure * 6), 0, sin(t * 1.3) * 0.015
	elseif prefixe == "tete" then
		return sin(t * 0.9) * 0.04 + sin(pas * 2) * 0.05 * allure, regard + sin(t * 0.37) * 0.1 * (1 - allure), 0
	elseif prefixe == "queu" then
		return sin(t * 0.7) * 0.05, sin(t * 1.6 + pas + (phase or 0)) * (0.12 + 0.12 * allure), 0
	elseif prefixe == "aile" then
		local cote = if nom == "aileG" then -1 else 1
		if plan and plan.ouvertes then
			return 0, 0, cote * (sin(t * 11) * 0.45 + 0.1)
		elseif plan and plan.battement then -- grandes ailes : lentes au repos, amples en courant
			return 0, 0, cote * sin(t * 2.4 + pas * 0.8) * (0.06 + 0.2 * allure) * plan.battement
		end
		return 0, 0, 0
	elseif prefixe == "oeuf" then -- immobile, puis il frémit : quelque chose bouge dedans
		local v = max(0, sin(t * 0.7) - 0.9) * 10
		return sin(t * 17) * 0.05 * v, 0, sin(t * 23) * 0.07 * v
	elseif prefixe == "tent" then
		return sin(t * 0.8 + (phase or 0)) * 0.14, sin(t * 0.55 + (phase or 0) * 2) * 0.16, 0
	end
	return sin(t * 1.4) * 0.006, 0, 0 -- respiration
end

return Chair
