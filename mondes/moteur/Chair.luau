--!native
--!optimize 2
--[[
	Fabrique de créatures : donne une peau lisse, d'un seul tenant, aux dinosaures, aux animaux et
	aux personnages, à partir de quelques mesures.

	Module PUR (aucun service Roblox), comme Nature : le jeu en fait des MeshPart
	(moteur/Betes.client.luau) et l'aperçu dessine exactement les mêmes.

	Plan : { g = genre, … mesures et couleurs … }, écrit en une ligne par `ecrire`, relu par `lire`.
	Créature : liste de membres { nom, pivot = {x,y,z}, phase, parent, p, n, c, t, nb } — tableaux plats :
	positions et normales (3 par sommet), couleurs 0..1 (3 par sommet), triangles (3 indices, base 1).
	Repère : pieds à y = 0, regard vers -Z. Un membre tourne autour de son pivot et suit son parent
	(l'avant-bras suit le bras) ; un parent vient toujours avant ses enfants dans la liste.

	Un membre qui porte `lueur` (couleur) brille la nuit : yeux, flammes, runes.

	Les personnages sont dans Gens.luau, les animaux à quatre pattes dans Pelages.luau, les créatures
	de la fabrique dans Bestiaire.luau.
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

local function membre(nom, pivot, phase: number?, parent: string?)
	return { nom = nom, pivot = pivot, phase = phase, parent = parent, p = {}, n = {}, c = {}, t = {}, nb = 0 }
end

local function sommet(m, x, y, z, c)
	local k = m.nb * 3
	m.nb += 1
	m.p[k + 1], m.p[k + 2], m.p[k + 3] = x, y, z
	m.n[k + 1], m.n[k + 2], m.n[k + 3] = 0, 0, 0
	m.c[k + 1], m.c[k + 2], m.c[k + 3] = clamp(c[1] / 255, 0, 1), clamp(c[2] / 255, 0, 1), clamp(c[3] / 255, 0, 1)
	return m.nb
end

-- Même point, autre couleur : un motif net (damier, rayures) sans arête dans la lumière. Le double pousse
-- sa part de lissage vers l'original, qui la lui rend à la fin (`finir`).
local function teindre(m, i, c)
	m.freres, m.doubles = m.freres or {}, m.doubles or {}
	local liste = m.doubles[i]
	if not liste then
		liste = {}
		m.doubles[i] = liste
	end
	for _, d in liste do
		if d[1] == c[1] and d[2] == c[2] and d[3] == c[3] then
			return d[4]
		end
	end
	local k = i * 3
	local j = sommet(m, m.p[k - 2], m.p[k - 1], m.p[k], c)
	m.freres[j] = i
	table.insert(liste, { c[1], c[2], c[3], j })
	return j
end

local function triangle(m, a, b, c)
	local p, n, freres = m.p, m.n, m.freres
	local i, j, k = a * 3, b * 3, c * 3
	local ux, uy, uz = p[j - 2] - p[i - 2], p[j - 1] - p[i - 1], p[j] - p[i]
	local vx, vy, vz = p[k - 2] - p[i - 2], p[k - 1] - p[i - 1], p[k] - p[i]
	local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
	if nx * nx + ny * ny + nz * nz < 1e-14 then
		return -- triangle écrasé
	end
	if freres then
		i, j, k = (freres[a] or a) * 3, (freres[b] or b) * 3, (freres[c] or c) * 3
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
	o.forme : fonction (x, y, z, a, anneau) → x, y, z, pour sculpter la surface (creuser une orbite…).
	o.droit : anneaux toujours horizontaux, pour une forme verticale au profil très découpé.
	o.serre : resserre les côtés vers l'avant (0 = réguliers), là où un visage a ses détails.
	o.carre : section de plus en plus carrée (1 = ronde) ; o.bout : longueur des bouts arrondis (0 = plats).
]]
local finesse = 1
local loin = false -- vu de loin (finesse sous 0,5) : ni bille ni fil trop fin pour un pixel
local function peau(m, points, o)
	if loin then
		local gros = 0
		for _, q in points do
			gros = max(gros, q[4], q[5])
		end
		if gros < 0.07 then
			return
		end
	end
	local cotes = max(if loin then 4 else 5, floor((o.cotes or 16) * finesse + 0.5))
	local net = o.net -- motif net : chaque carreau garde sa couleur ; un nombre force autant de tranches égales
	if type(net) == "number" then
		cotes = max(1, floor(cotes / net + 0.5)) * net
	end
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
	local forme, serre = o.forme, o.serre or 0
	local premiers = {}
	local bouts = {}
	-- Vase, margelle : un profil vertical qui monte puis redescend. Tous ses anneaux tournent dans le même sens
	-- (celui qui donne un volume positif) ; sinon la peau traverserait l'objet au changement de sens.
	local sens, monte, descend, volume = nil, false, false, 0
	for k = 2, #anneaux do
		local a, b = anneaux[k - 1], anneaux[k]
		if abs(b[1] - a[1]) + abs(b[3] - a[3]) > 1e-6 then
			monte = false
			break
		end
		monte, descend = monte or b[2] > a[2] + 1e-6, descend or b[2] < a[2] - 1e-6
		volume += (b[2] - a[2]) * (a[4] * a[5] + b[4] * b[5])
	end
	if monte and descend then
		sens = if volume < 0 then -1 else 1
	end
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
		if o.droit then -- anneaux gardés à l'horizontale : ils ne peuvent pas se croiser
			cx, cy, cz, tx, ty, tz = 1, 0, 0, 0, if ty < 0 then -1 else 1, 0
		end
		local hx, hy, hz = cy * tz - cz * ty, cz * tx - cx * tz, cx * ty - cy * tx
		if sens then
			cx, cy, cz, hx, hy, hz = 1, 0, 0, 0, 0, sens
		end
		premiers[k] = m.nb + 1
		for i = 0, cotes - 1 do
			local a = i / cotes * 2 * pi
			a -= serre * cos(a)
			local ca, sa = cos(a), sin(a)
			if carre then
				ca = (if ca < 0 then -1 else 1) * abs(ca) ^ carre
				sa = (if sa < 0 then -1 else 1) * abs(sa) ^ carre
			end
			local x = r[1] + cx * r[4] * ca + hx * r[5] * sa
			local y = r[2] + cy * r[4] * ca + hy * r[5] * sa
			local z = r[3] + cz * r[4] * ca + hz * r[5] * sa
			if forme then
				x, y, z = forme(x, y, z, a, r)
			end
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
			local p, q, r, s = a + i, b + i, a + j, b + j
			if net then
				local x, y, z = 0, 0, 0
				for _, v in { p, q, r, s } do
					x, y, z = x + m.p[v * 3 - 2] / 4, y + m.p[v * 3 - 1] / 4, z + m.p[v * 3] / 4
				end
				local c = couleur((anneaux[k].s + anneaux[k + 1].s) / 2, sin((i + 0.5) / cotes * 2 * pi), x, y, z)
				p, q, r, s = teindre(m, p, c), teindre(m, q, c), teindre(m, r, c), teindre(m, s, c)
			end
			triangle(m, p, q, r)
			triangle(m, r, q, s)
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
	if loin and max(rx, ry, rz) < 0.13 then
		return
	end
	local pts = {}
	-- un petit fruit ou un bouton n'a pas besoin d'autant de rangs qu'une tête
	local rangs = if loin then 2 elseif (cotes or 10) <= 7 and max(rx, ry, rz) < 0.35 then 3 else 4
	for k = 0, rangs do
		local a = -pi / 2 + (0.12 + k / rangs * 0.76) * pi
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

-- Morceau d'une patte : les anneaux i à j, bouts arrondis pour que l'articulation reste pleine.
local function segment(m, pts, i, j, couleur, cotes)
	local bout = {}
	local function dedans(a, b) -- s'enfonce dans le segment voisin en s'amincissant : pas de couture
		return {
			a[1] + (b[1] - a[1]) * 0.4,
			a[2] + (b[2] - a[2]) * 0.4,
			a[3] + (b[3] - a[3]) * 0.4,
			(a[4] + (b[4] - a[4]) * 0.4) * 0.78,
			(a[5] + (b[5] - a[5]) * 0.4) * 0.78,
		}
	end
	if i > 1 then
		table.insert(bout, dedans(pts[i], pts[i - 1]))
	end
	for k = i, j do
		table.insert(bout, pts[k])
	end
	if j < #pts then
		table.insert(bout, dedans(pts[j], pts[j + 1]))
	end
	peau(m, bout, { couleur = couleur, cotes = cotes, pas = 3 })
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
		if m.freres then
			for j, i in m.freres do
				m.n[j * 3 - 2], m.n[j * 3 - 1], m.n[j * 3] = m.n[i * 3 - 2], m.n[i * 3 - 1], m.n[i * 3]
			end
			-- les originaux que plus aucun triangle ne touche s'en vont
			local p, n, c, place, nb = {}, {}, {}, {}, 0
			for k, i in m.t do
				if not place[i] then
					nb += 1
					place[i] = nb
					for q = -2, 0 do
						p[nb * 3 + q], n[nb * 3 + q], c[nb * 3 + q] = m.p[i * 3 + q], m.n[i * 3 + q], m.c[i * 3 + q]
					end
				end
				m.t[k] = place[i]
			end
			m.p, m.n, m.c, m.nb, m.freres, m.doubles = p, n, c, nb, nil, nil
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

--[[
	Paupière : calotte qui coiffe l'œil, du bord (`bas`, en radians, 0 = droit devant) à `haut`.
	Le bord est sombre : ce sont les cils. Rien de loin.
]]
local function paupiere(m, x, y, z, r, bas, haut, c, cils)
	if loin then
		return
	end
	local L, R = max(4, floor(7 * finesse)), 4
	local premier = m.nb
	for i = 0, R do
		local f = bas + (haut - bas) * i / R
		for k = 0, L do
			local a = (k / L - 0.5) * 2.7
			sommet(m, x + r * sin(a), y + r * cos(a) * sin(f), z - r * cos(a) * cos(f), if i == 0 then cils or c else c)
		end
	end
	local sens = if haut > bas then 1 else -1
	for i = 0, R - 1 do
		for k = 0, L - 1 do
			local a = premier + i * (L + 1) + k + 1
			local b, d, e = a + 1, a + L + 1, a + L + 2
			if sens > 0 then
				triangle(m, a, d, b)
				triangle(m, b, d, e)
			else
				triangle(m, a, b, d)
				triangle(m, b, e, d)
			end
		end
	end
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
	local tete = membre("tete", { 0, 9.35 * k, -4.6 * k }, nil, "corps")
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
	local mach = if loin then tete else membre("machoire", { 0, 9 * k, -4.9 * k }, nil, "tete")
	peau(
		mach,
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
				mach,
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
	if not loin then -- langue
		peau(
			mach,
			P({
				{ 0, 8.95, -5.3, 0.3, 0.1 },
				{ 0, 8.78, -6.3, 0.27, 0.09 },
				{ 0, 8.52, -7.2, 0.13, 0.05 },
			}),
			{ couleur = { 196, 96, 104 }, cotes = 8, pas = 2 }
		)
	end
	local paup = membre("paupieres", { 0, 9.95 * k, -5.65 * k }, nil, "tete")
	for _, x in { -1, 1 } do
		oeil(tete, x * 0.84 * k, 9.95 * k, -5.65 * k, 0.2 * k, { 250, 186, 60 })
		paupiere(paup, x * 0.86 * k, 9.95 * k, -5.65 * k, 0.235 * k, 0.75, 2.4, nuance(base, 0.8), nuance(base, 0.4))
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
	local queue = membre("queue", { 0, 5.85 * k, 7.4 * k }, nil, "corps")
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
	if not loin then
		table.insert(membres, mach)
		table.insert(membres, paup)
	end
	for _, x in { -1, 1 } do
		local nom, phase = if x < 0 then "PG" else "PD", if x < 0 then 0 else pi
		local m = membre("patte" .. nom, { x * 1.3 * k, 5.6 * k, 1 * k }, phase, "corps")
		local tibia = if loin
			then m
			else membre("jarret" .. nom, { x * 1.66 * k, 3.4 * k, -0.1 * k }, phase, "patte" .. nom)
		local pied = if loin
			then m
			else membre("canon" .. nom, { x * 1.72 * k, 1.35 * k, 0.98 * k }, phase, "jarret" .. nom)
		local pts = P({
			{ x * 0.95, 6.5, 1.2, 0.6, 0.8 },
			{ x * 1.32, 5.5, 0.95, 0.86, 1.3 },
			{ x * 1.55, 4.3, 0.35, 0.72, 1 },
			{ x * 1.66, 3.3, -0.15, 0.52, 0.66 },
			{ x * 1.7, 2.5, 0.3, 0.42, 0.52 },
			{ x * 1.72, 1.55, 0.95, 0.27, 0.3 },
			{ x * 1.72, 1, 1, 0.27, 0.3 },
			{ x * 1.72, 0.45, 0.35, 0.36, 0.34 },
			{ x * 1.72, 0.3, -0.1, 0.34, 0.26 },
		})
		local function cuir(s, _, px, py, pz)
			local c = couleur(s, 0.15, px, py, pz)
			return meler(c, nuance(c, 0.6), lisse(3.2, 0.8, py / k))
		end
		if loin then
			segment(m, pts, 1, 9, cuir, 14)
		else
			segment(m, pts, 1, 4, cuir, 16)
			segment(tibia, pts, 4, 6, cuir, 14)
			segment(pied, pts, 6, 9, cuir, 14)
		end
		for e = -1, 1 do
			local dx = e * 0.42
			peau(
				pied,
				P({
					{ x * 1.72 + dx * 0.4, 0.3, 0.05, 0.22, 0.22 },
					{ x * 1.72 + dx * 0.85, 0.26, -0.65, 0.2, 0.2 },
					{ x * 1.72 + dx * 1.2, 0.18, -1.3 + abs(e) * 0.2, 0.15, 0.15 },
				}),
				{ couleur = nuance(base, 0.55), cotes = 9, pas = 2 }
			)
			pointe(
				pied,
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
		if not loin then
			table.insert(membres, tibia)
			table.insert(membres, pied)
		end
	end
	return membres
end

--------------------------------------------------------------------------------
-- Voile (nageoire, aile de dragon) et dragonnet
--------------------------------------------------------------------------------

-- Voile mince à deux faces, tendu entre base(u) et bord(u), u de 0 à 1. teinte(u, v) : v = 1 au bord.
local function voile(m, base, bord, nu, nv, teinte, e)
	if loin then
		nu, nv = max(2, floor(nu / 2)), 1
	end
	local function point(u, v)
		local a, b = base(u), bord(u)
		return a[1] + (b[1] - a[1]) * v, a[2] + (b[2] - a[2]) * v, a[3] + (b[3] - a[3]) * v
	end
	local debut = m.nb
	for _, face in { 1, -1 } do
		local premier = m.nb
		for i = 0, nu do
			for j = 0, nv do
				local u, v = i / nu, j / nv
				local x, y, z = point(u, v)
				-- la normale du voile, prise un peu à l'intérieur pour ne jamais être nulle
				local ui, vi = clamp(u, 0.04, 0.96), clamp(v, 0.1, 0.96)
				local ax, ay, az = point(ui + 0.02, vi)
				local bx, by, bz = point(ui - 0.02, vi)
				local cx, cy, cz = point(ui, vi + 0.02)
				local dx, dy, dz = point(ui, vi - 0.02)
				ax, ay, az, cx, cy, cz = ax - bx, ay - by, az - bz, cx - dx, cy - dy, cz - dz
				local nx, ny, nz = ay * cz - az * cy, az * cx - ax * cz, ax * cy - ay * cx
				local l = max(1e-9, sqrt(nx * nx + ny * ny + nz * nz)) / (e * face)
				sommet(m, x + nx / l, y + ny / l, z + nz / l, teinte(u, v))
			end
		end
		for i = 0, nu - 1 do
			for j = 0, nv - 1 do
				local a = premier + i * (nv + 1) + j + 1
				local b, c, d = a + nv + 1, a + nv + 2, a + 1
				if face > 0 then
					triangle(m, a, b, c)
					triangle(m, a, c, d)
				else
					triangle(m, a, c, b)
					triangle(m, a, d, c)
				end
			end
		end
	end
	-- la tranche, qui ferme les deux faces l'une sur l'autre
	local n = (nu + 1) * (nv + 1)
	local function tranche(i1, j1, i2, j2)
		local a, b = debut + i1 * (nv + 1) + j1 + 1, debut + i2 * (nv + 1) + j2 + 1
		triangle(m, a, a + n, b)
		triangle(m, b, a + n, b + n)
	end
	for i = 0, nu - 1 do
		tranche(i, 0, i + 1, 0)
		tranche(i + 1, nv, i, nv)
	end
	for j = 0, nv - 1 do
		tranche(0, j + 1, 0, j)
		tranche(nu, j, nu, j + 1)
	end
end

local function dragonnet(plan)
	local r, h = plan.corps, plan.haut
	local dos, ventre, aile = plan.couleur, plan.ventre, plan.aile
	local corne = { 246, 232, 200 }
	local function pt(x, y, z, rx, ry)
		return { x * r, h + y * r, z * r, rx and rx * r, ry and ry * r }
	end
	local function ecailles(raies) -- dos écaillé, ventre en plaques claires
		return robe(plan, dos, function(_, u, x, y, z)
			local c = nuance(dos, 0.92 + 0.2 * sin(z / r * 15) * sin((x + y) / r * 15) + 0.1 * u)
			local plaque = nuance(ventre, 0.98 + 0.12 * sin(z / r * raies))
			return meler(plaque, c, lisse(-0.5, -0.32, u))
		end)
	end
	local corps = membre("corps", { 0, h, 0 })
	peau(corps, {
		pt(0, 0.06, 1, 0.26, 0.3),
		pt(0, -0.04, 0.55, 0.58, 0.62),
		pt(0, -0.08, 0.02, 0.7, 0.76),
		pt(0, 0.08, -0.5, 0.54, 0.62),
		pt(0, 0.3, -0.82, 0.3, 0.38),
	}, { couleur = ecailles(18), cotes = 22, pas = 4 })
	local tete = membre("tete", pt(0, 0.4, -0.75))
	peau(tete, {
		pt(0, 0.12, -0.55, 0.36, 0.4),
		pt(0, 0.55, -0.86, 0.29, 0.3),
		pt(0, 0.95, -0.98, 0.27, 0.27),
		pt(0, 1.2, -1.02, 0.25, 0.24),
	}, { couleur = ecailles(18), cotes = 16, pas = 3 })
	peau(tete, {
		pt(0, 1.2, -0.52, 0.18, 0.18),
		pt(0, 1.26, -0.76, 0.43, 0.41),
		pt(0, 1.25, -1.1, 0.5, 0.46),
		pt(0, 1.12, -1.48, 0.36, 0.3),
		pt(0, 1.06, -1.82, 0.28, 0.21),
		pt(0, 1.05, -2, 0.14, 0.11),
	}, {
		couleur = robe(plan, dos, function(_, u, _, _, z)
			local c = meler(ventre, nuance(dos, 1 + 0.12 * u), lisse(-0.42, -0.3, u))
			return if z < -1.42 * r and u > -0.36 and u < -0.16 then nuance(dos, 0.4) else c -- la bouche
		end),
		cotes = 26,
		pas = 4,
	})
	local paup = membre("paupieres", pt(0, 1.34, -1.3), nil, "tete")
	local queue = membre("queue", pt(0, 0.06, 0.85))
	peau(queue, {
		pt(0, 0.06, 0.8, 0.36, 0.38),
		pt(0, -0.06, 1.25, 0.26, 0.27),
		pt(0.04, -0.02, 1.75, 0.17, 0.17),
		pt(0.16, 0.22, 2.2, 0.1, 0.1),
		pt(0.26, 0.6, 2.42, 0.05, 0.05),
	}, { couleur = ecailles(16), cotes = 14, pas = 4 })
	peau(queue, { -- fer de lance
		pt(0.24, 0.55, 2.4, 0.05, 0.05),
		pt(0.28, 0.72, 2.48, 0.26, 0.05),
		pt(0.32, 0.95, 2.56, 0.14, 0.04),
		pt(0.35, 1.16, 2.62, 0.01, 0.01),
	}, { couleur = aile, cotes = 8, pas = 2 })
	-- crête : une plaque triangulaire tous les tiers de stud, de la nuque au bout de la queue
	for _, q in
		{
			{ tete, 0, 1.66, -0.72, 0.24 },
			{ tete, 0, 1.36, -0.5, 0.26 },
			{ tete, 0, 0.98, -0.62, 0.24 },
			{ corps, 0, 0.72, -0.5, 0.28 },
			{ corps, 0, 0.7, -0.1, 0.32 },
			{ corps, 0, 0.62, 0.32, 0.3 },
			{ corps, 0, 0.44, 0.7, 0.26 },
			{ queue, 0, 0.24, 1.1, 0.22 },
			{ queue, 0.02, 0.16, 1.5, 0.18 },
			{ queue, 0.08, 0.24, 1.9, 0.14 },
		}
	do
		local t = q[5]
		peau(q[1], {
			pt(q[2], q[3] - 0.06, q[4] - 0.02, 0.06, t * 0.62),
			pt(q[2], q[3] + t * 0.5, q[4] + t * 0.3, 0.04, t * 0.36),
			pt(q[2], q[3] + t, q[4] + t * 0.8, 0.008, 0.02),
		}, { couleur = aile, cotes = 6, pas = 1 })
	end
	local membres = { corps, tete, queue }
	for _, x in { -1, 1 } do
		oeil(tete, x * 0.4 * r, h + 1.36 * r, -1.3 * r, 0.15 * r, plan.iris)
		paupiere(paup, x * 0.405 * r, h + 1.36 * r, -1.3 * r, 0.175 * r, 0.75, 2.4, nuance(dos, 0.85), nuance(dos, 0.4))
		boule(tete, x * 0.1 * r, h + 1.17 * r, -1.96 * r, 0.035 * r, 0.03 * r, 0.03 * r, nuance(dos, 0.3), 6)
		peau(tete, { -- corne
			pt(x * 0.24, 1.56, -0.86, 0.1, 0.1),
			pt(x * 0.34, 1.86, -0.7, 0.075, 0.075),
			pt(x * 0.38, 2.1, -0.4, 0.045, 0.045),
			pt(x * 0.36, 2.22, -0.14, 0.01, 0.01),
		}, {
			couleur = function(t)
				return nuance(corne, 0.78 + 0.26 * t + 0.07 * sin(t * 40))
			end,
			cotes = 9,
			pas = 3,
		})
		voile(
			tete,
			function(u) -- oreille en éventail
				return pt(x * 0.42, 1.42 - 0.36 * u, -0.78 + 0.06 * u)
			end,
			function(u)
				local d = 0.52 + 0.2 * abs(sin(u * 3 * pi))
				return pt(x * (0.42 + d * (0.62 + 0.25 * u)), 1.42 - 0.36 * u + d * (0.7 - 1.15 * u), -0.72 + d * 0.62)
			end,
			12,
			2,
			function(_, v)
				return nuance(aile, 0.72 + 0.4 * v)
			end,
			0.015 * r
		)
		for _, z in { -0.42, 0.5 } do -- pattes potelées
			local avant = z < 0
			local p = membre(
				(if avant then "patteA" else "patteP") .. (if x < 0 then "G" else "D"),
				pt(x * 0.4, -0.35, z),
				if avant == (x < 0) then 0 else pi
			)
			peau(p, {
				pt(x * 0.38, -0.2, z, 0.2, 0.26),
				pt(x * 0.46, -0.6, z + 0.04, 0.18, 0.2),
				pt(x * 0.47, -0.92, z - 0.02, 0.14, 0.15),
				pt(x * 0.47, -1.06, z - 0.06, 0.16, 0.2),
			}, { couleur = nuance(dos, 0.92), cotes = 12, pas = 2 })
			for n = -1, 1 do
				local g = pt(x * 0.47 + n * 0.09, -1.03, z - 0.2)
				pointe(p, g[1], g[2], g[3], g[1], g[2] - 0.05 * r, g[3] - 0.17 * r, 0.05 * r, corne)
			end
			table.insert(membres, p)
		end
		-- aile de chauve-souris : bras, trois doigts, voile échancré entre les doigts
		local m = membre(if x < 0 then "aileG" else "aileD", pt(x * 0.35, 0.45, -0.2))
		local poignet = pt(x * 1.3, 1.24, -0.42)
		local doigts = {
			pt(x * 2.75, 1.62, -0.05),
			pt(x * 2.5, 1.08, 0.85),
			pt(x * 1.7, 0.72, 1.25),
			pt(x * 0.42, 0.36, 0.8),
		}
		peau(m, {
			pt(x * 0.3, 0.4, -0.2, 0.13, 0.15),
			pt(x * 0.75, 0.85, -0.1, 0.1, 0.11),
			pt(x * 1.3, 1.24, -0.42, 0.075, 0.08),
		}, { couleur = nuance(dos, 0.9), cotes = 10, pas = 3 })
		pointe(
			m,
			poignet[1],
			poignet[2],
			poignet[3],
			poignet[1],
			poignet[2] + 0.18 * r,
			poignet[3] - 0.2 * r,
			0.05 * r,
			corne
		)
		for k = 1, 3 do
			local d = doigts[k]
			peau(m, {
				{ poignet[1], poignet[2], poignet[3], 0.055 * r, 0.055 * r },
				{
					(poignet[1] + d[1]) / 2,
					(poignet[2] + d[2]) / 2 + 0.07 * r,
					(poignet[3] + d[3]) / 2,
					0.042 * r,
					0.042 * r,
				},
				{ d[1], d[2], d[3], 0.012 * r, 0.012 * r },
			}, { couleur = nuance(dos, 0.82), cotes = 7, pas = 3 })
			local e = doigts[k + 1]
			voile(
				m,
				function(u)
					if k < 3 then
						return poignet
					end -- le dernier pan rejoint le corps le long du bras
					local v = u * u
					return {
						poignet[1] + (x * 0.4 * r - poignet[1]) * v,
						poignet[2] + (h + 0.45 * r - poignet[2]) * v,
						poignet[3] + (-0.1 * r - poignet[3]) * v,
					}
				end,
				function(u)
					local creux = 0.22 * sin(u * pi)
					local q = {}
					for i = 1, 3 do
						local a = d[i] + (e[i] - d[i]) * u
						q[i] = a + (poignet[i] - a) * creux
					end
					return q
				end,
				10,
				5,
				function(u, v)
					return nuance(aile, 1.14 - 0.34 * v - 0.16 * abs(sin(u * pi)))
				end,
				0.014 * r
			)
		end
		table.insert(membres, m)
	end
	if #paup.t > 0 then
		table.insert(membres, paup)
	end
	return membres
end

--------------------------------------------------------------------------------
-- Oiseau : échassier, canard, pingouin, hibou… et dragonnet
--------------------------------------------------------------------------------

-- Tête de chouette ou de hibou : ronde, visage plat à deux disques de plumes, petit bec crochu entre les yeux.
local function teteChouette(tete, plan, h, r)
	local dos, ventre = plan.tete or plan.couleur, plan.ventre or plan.couleur
	local R = r * 0.62 * (0.75 + 0.25 * (plan.grosseTete or 1))
	local y, z = h + r * 0.62 + (plan.cou or 0) * 0.6, -r * 0.98
	peau(tete, {
		{ 0, h + r * 0.1, -r * 0.6, R * 0.8, R * 0.7 },
		{ 0, y - R * 0.1, z + R * 0.5, R * 0.9, R * 0.86 },
		{ 0, y, z, R * 1.08, R },
		{ 0, y, z - R * 0.45, R * 1.02, R * 0.94 },
		{ 0, y - R * 0.02, z - R * 0.78, R * 0.74, R * 0.72 },
		{ 0, y - R * 0.04, z - R * 0.88, R * 0.3, R * 0.3 },
	}, {
		couleur = function(_, _, x, py, pz)
			return nuance(dos, 0.86 + 0.24 * bruit(x / R * 5, py / R * 5, pz / R * 5))
		end,
		cotes = 22,
		pas = 3,
	})
	local function disque(x, dy, dz, a, b, e, c, n)
		boule(tete, x, y + R * dy, z - R * dz, R * a, R * b, R * e, c, n)
	end
	for _, x in { -1, 1 } do
		local cx = x * R * 0.42
		disque(cx, 0.04, 0.66, 0.53, 0.6, 0.2, nuance(dos, 0.62), 18) -- liseré sombre
		disque(cx, 0.04, 0.7, 0.47, 0.54, 0.2, meler(ventre, { 250, 240, 222 }, 0.45), 18)
		disque(cx, 0.08, 0.8, 0.27, 0.27, 0.16, nuance(dos, 0.4), 16)
		disque(cx, 0.08, 0.83, 0.24, 0.24, 0.16, plan.iris, 16)
		disque(cx, 0.08, 0.94, 0.125, 0.135, 0.07, NOIR, 14)
		disque(cx + R * 0.07, 0.16, 0.995, 0.045, 0.045, 0.025, { 255, 255, 255 }, 8)
		for n = 0, 3 do -- sourcils clairs, en V, du bec vers la tempe
			local a = n / 3
			peau(tete, {
				{ x * R * (0.06 + 0.12 * a), y + R * (0.1 + 0.2 * a), z - R * 0.9, R * 0.07, R * 0.06 },
				{ x * R * (0.24 + 0.2 * a), y + R * (0.42 + 0.12 * a), z - R * 0.84, R * 0.07, R * 0.05 },
				{ x * R * (0.5 + 0.2 * a), y + R * (0.66 + 0.08 * a), z - R * 0.6, R * 0.015, R * 0.015 },
			}, { couleur = nuance(meler(dos, ventre, 0.7), 0.95 + 0.06 * n), cotes = 6, pas = 2 })
		end
		if plan.aigrettes then
			for n = 0, 3 do
				local bx, bz = x * R * (0.42 + n * 0.1), z - R * (0.3 - n * 0.14)
				peau(tete, {
					{ bx, y + R * 0.7, bz, R * 0.15, R * 0.09 },
					{ bx + x * R * 0.1, y + R * (1.12 - n * 0.05), bz + R * 0.05, R * 0.12, R * 0.06 },
					{ bx + x * R * (0.26 + n * 0.05), y + R * (1.52 - n * 0.13), bz + R * 0.16, R * 0.015, R * 0.015 },
				}, { couleur = nuance(dos, 0.62 + n * 0.13), cotes = 7, pas = 2 })
			end
		end
	end
	peau(tete, { -- bec
		{ 0, y - R * 0.06, z - R * 0.82, R * 0.13, R * 0.13 },
		{ 0, y - R * 0.16, z - R * 1.06, R * 0.105, R * 0.12 },
		{ 0, y - R * 0.34, z - R * 1.12, R * 0.05, R * 0.07 },
		{ 0, y - R * 0.44, z - R * 1.08, R * 0.012, R * 0.012 },
	}, { couleur = plan.bec, cotes = 9, pas = 3 })
end

-- Ailes et pattes, communes à tous les oiseaux.
local function finirOiseau(plan, membres, h, r)
	local aile, ventre = plan.aile or plan.couleur, plan.ventre or plan.couleur
	for _, x in { -1, 1 } do
		local m = membre(if x < 0 then "aileG" else "aileD", { x * r * 0.45, h + r * 0.3, -r * 0.4 })
		if plan.ouvertes then -- ailes déployées : trois rangs de rémiges
			-- une plume : de la base vers (sin a, cos a), de plus en plus dehors en allant vers le bout de l'aile
			local function plume(bx, by, bz, a, long, large, c, sombre)
				local dx, dz = x * sin(a), cos(a)
				peau(m, {
					{ bx, by, bz, large * 0.5, r * 0.02 },
					{ bx + dx * long * 0.45, by + r * 0.03, bz + dz * long * 0.45, large, r * 0.022 },
					{ bx + dx * long * 0.85, by, bz + dz * long * 0.85, large * 0.8, r * 0.016 },
					{ bx + dx * long, by - r * 0.03, bz + dz * long, large * 0.12, r * 0.008 },
				}, {
					couleur = function(q)
						return nuance(c, if q > 0.78 then sombre elseif floor(q * 9) % 2 == 0 then 1.06 else 0.86)
					end,
					cotes = 6,
					pas = 3,
				})
			end
			local function bras(t) -- de l'épaule au bout de la main
				return x * r * (0.4 + 1.25 * t),
					h + r * (0.32 + 0.5 * t - 0.14 * t * t),
					-r * (0.42 + 0.3 * sin(t * 2.4))
			end
			for n = 0, 10 do -- rémiges
				local t = n / 10
				local bx, by, bz = bras(t)
				plume(
					bx,
					by - r * 0.02 * (n % 2),
					bz + r * 0.05,
					0.05 + 1.3 * t * t,
					r * (1.25 + 0.2 * t - (if n == 10 then 0.2 else 0)),
					r * 0.15,
					aile,
					0.6
				)
			end
			for n = 0, 7 do -- couvertures, plus claires
				local t = n / 7
				local bx, by, bz = bras(t * 0.96)
				plume(bx, by + r * 0.05, bz, 0.05 + 1.15 * t * t, r * 0.7, r * 0.15, nuance(aile, 1.22), 1.02)
			end
			local a1, a2, a3 = bras(0)
			local b1, b2, b3 = bras(0.5)
			local c1, c2, c3 = bras(1)
			peau(m, {
				{ a1, a2, a3, r * 0.14, r * 0.17 },
				{ b1, b2 + r * 0.02, b3, r * 0.1, r * 0.11 },
				{ c1, c2 + r * 0.02, c3, r * 0.05, r * 0.05 },
			}, { couleur = nuance(aile, 1.08), cotes = 9, pas = 3, selonX = true })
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

function GENRES.oiseau(plan)
	if plan.dragon then
		return dragonnet(plan)
	end
	local r, h, cou = plan.corps, plan.haut, plan.cou
	local dos, ventre = plan.couleur, plan.ventre or plan.couleur
	local corps = membre("corps", { 0, h, 0 })
	local plumes = robe(plan, dos, function(_, u, x, _, z)
		local c = meler(ventre, dos, lisse(-0.35, 0.25, u))
		if plan.chouette and u < 0.3 then -- poitrail moucheté, en quinconce
			local rang = floor(z / r * 5)
			local tache = sin(x / r * 15 + (rang % 2) * pi) * sin(z / r * 5 * pi)
			c = meler(c, nuance(dos, 0.7), 0.75 * lisse(0.25, 0.6, abs(tache)) * (1 - lisse(-0.1, 0.3, u)))
		end
		return nuance(c, 0.86 + 0.22 * sin((z + abs(x) * 0.6) / r * 16) * lisse(0, 0.5, u)) -- rangs de plumes
	end)
	local rond = if plan.chouette then 1.2 else 1
	peau(corps, {
		{ 0, h + r * 0.22, r * 2, r * 0.12, r * 0.06 },
		{ 0, h + r * 0.14, r * 1.35, r * 0.32, r * 0.26 },
		{ 0, h, r * 0.6, r * 0.56 * rond, r * 0.55 * rond },
		{ 0, h - r * 0.04, -r * 0.2, r * 0.64 * rond, r * 0.68 * rond },
		{ 0, h + r * 0.06, -r * 0.85, r * 0.5 * rond, r * 0.56 * rond },
		{ 0, h + r * 0.28, -r * 1.2, r * 0.28, r * 0.34 },
		{ 0, h + r * 0.42, -r * 1.3, r * 0.16, r * 0.2 },
	}, { couleur = plumes, cotes = 22, pas = 3 })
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
	local paup = membre("paupieres", { 0, yT + r * 0.12, zT - r * 0.14 * g }, nil, "tete")
	local cCou = plan.colCou or meler(ventre, cTete, 0.4)
	if plan.chouette then
		teteChouette(tete, plan, h, r)
		return finirOiseau(plan, { corps, tete }, h, r)
	end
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
		cotes = 20,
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
		oeil(tete, x * r * 0.27 * g, yT + r * 0.12, zT - r * 0.14 * g, r * 0.058 * g, plan.iris)
		paupiere(
			paup,
			x * r * 0.275 * g,
			yT + r * 0.12,
			zT - r * 0.14 * g,
			r * 0.068 * g,
			0.7,
			2.4,
			nuance(cTete, 0.8),
			nuance(cTete, 0.4)
		)
	end
	local membres = { corps, tete }
	if #paup.t > 0 then
		table.insert(membres, paup)
	end
	return finirOiseau(plan, membres, h, r)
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
		a = meler(a, nuance(c, 0.68), lisse(0.4, 1, u))
		if plan.raie then
			a = meler(a, plan.raie, lisse(0.5, 0.8, sin(z / k * 7)) * 0.8)
		end
		return nuance(a, 0.96 + 0.2 * (sin(z / k * 17 + s) * sin(y / k * 17) * 0.5 + 0.5))
	end)
	peau(corps, {
		{ 0, 0.02 * k, 1.35 * k, 0.05 * k, 0.16 * k },
		{ 0, 0.02 * k, 0.95 * k, 0.13 * k, 0.26 * k },
		{ 0, 0.02 * k, 0.3 * k, 0.28 * k, 0.52 * k },
		{ 0, 0, -0.4 * k, 0.33 * k, 0.58 * k },
		{ 0, -0.02 * k, -1 * k, 0.26 * k, 0.4 * k },
		{ 0, -0.05 * k, -1.35 * k, 0.12 * k, 0.17 * k },
		{ 0, -0.06 * k, -1.45 * k, 0.05 * k, 0.07 * k },
	}, { couleur = ecailles, cotes = 18, pas = 4 })
	local nageoire = nuance(c, 1.2)
	local dorsale = corps
	if plan.brille then -- poisson rare : sa dorsale luit dans l'eau
		dorsale = membre("lueur", { 0, 0, 0 }, nil, "corps")
		dorsale.lueur = plan.brille
	end
	local function p(x, y, z)
		return { x * k, y * k, z * k }
	end
	local function rayons(u, v) -- rayons clairs, bord sombre
		if plan.brille then
			return { 255, 255, 255 }
		end
		return nuance(nageoire, (if v > 0.8 then 0.68 else 1) * (0.84 + 0.24 * abs(cos(u * 7 * pi))))
	end
	local function franges(u, v)
		return nuance(nageoire, (if v > 0.8 then 0.68 else 1) * (0.84 + 0.24 * abs(cos(u * 7 * pi))))
	end
	voile(dorsale, function(u)
		return p(0, 0.5 - 0.3 * u * u, -0.62 + 1.55 * u)
	end, function(u)
		local haut = 0.62 * sin(min(1, u * 2.6) * pi / 2) * (1 - 0.62 * u) + 0.05 * abs(cos(u * 7 * pi))
		return p(0, 0.5 - 0.3 * u * u + haut, -0.5 + 1.75 * u)
	end, 14, 3, rayons, 0.018 * k)
	voile(corps, function(u) -- nageoire du ventre
		return p(0, -0.4 + 0.16 * u, 0.3 + 0.6 * u)
	end, function(u)
		return p(0, -0.78 + 0.42 * u, 0.62 + 0.55 * u)
	end, 7, 2, franges, 0.018 * k)
	for _, x in { -1, 1 } do
		voile(corps, function(u)
			return p(x * 0.29, -0.06 - 0.16 * u, -0.6 + 0.05 * u)
		end, function(u)
			return p(x * (0.62 - 0.1 * u), 0.02 - 0.5 * u, -0.12 + 0.1 * sin(u * pi))
		end, 7, 2, franges, 0.016 * k)
		oeil(corps, x * 0.235 * k, 0.1 * k, -1.02 * k, 0.095 * k, { 240, 210, 90 })
		peau(corps, { -- ouïe
			{ x * 0.2 * k, 0.3 * k, -0.76 * k, 0.03 * k, 0.03 * k },
			{ x * 0.315 * k, 0.05 * k, -0.66 * k, 0.03 * k, 0.035 * k },
			{ x * 0.24 * k, -0.26 * k, -0.76 * k, 0.03 * k, 0.03 * k },
		}, { couleur = nuance(c, 0.5), cotes = 6, pas = 3 })
	end
	peau(corps, { -- lèvres
		{ -0.09 * k, -0.08 * k, -1.36 * k, 0.03 * k, 0.03 * k },
		{ 0, -0.06 * k, -1.47 * k, 0.04 * k, 0.04 * k },
		{ 0.09 * k, -0.08 * k, -1.36 * k, 0.03 * k, 0.03 * k },
	}, { couleur = nuance(c, 0.62), cotes = 6, pas = 2, selonX = true })
	local queue = membre("queue", { 0, 0, 1.2 * k })
	voile(queue, function(u)
		return p(0, 0.02 + 0.13 * cos(u * pi), 1.2)
	end, function(u)
		local a = cos(u * pi) -- fourchue : les deux pointes loin, le milieu en retrait
		return p(0, 0.02 + 0.74 * a, 1.62 + 0.48 * abs(a) ^ 1.6 + 0.03 * abs(cos(u * 9 * pi)))
	end, 18, 3, franges, 0.02 * k)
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

-- Tous les membres d'une créature. `fin` : 1 = de près, 0,6 = téléphone, 0,35 = vu de loin.
--[[
	Selle d'une créature qu'on monte : un tapis brodé, puis un siège de cuir, tendus sur son dos quelle
	que soit sa forme. Des rayons partent de l'intérieur du corps et le tissu se pose là où ils sortent.
	plan.selle : { hauteur, recul, pente } à l'échelle 1 (voir C.SELLES dans mondes/lib/creatures.luau).
]]
local function seller(corps, plan)
	local k = plan.k or 1
	local y0, z0, pente = plan.selle[1] * k, plan.selle[2] * k, plan.selle[3] or 0
	local hautY, hautZ = cos(pente), sin(pente) -- « dessus » de la selle ; « arrière » lui est perpendiculaire
	local p, t, faces = corps.p, table.clone(corps.t), #corps.t
	local creux = 1.5 * k -- d'où partent les rayons, sous le siège

	-- distance de la peau, de (0, oy, oz) vers (dx, dy, dz) : la plus lointaine traversée
	local function peauVers(oy, oz, dx, dy, dz)
		local loinDe = 0
		for f = 1, faces, 3 do
			local a, b, c = t[f] * 3, t[f + 1] * 3, t[f + 2] * 3
			local ax, ay, az = p[a - 2], p[a - 1], p[a]
			local ux, uy, uz = p[b - 2] - ax, p[b - 1] - ay, p[b] - az
			local vx, vy, vz = p[c - 2] - ax, p[c - 1] - ay, p[c] - az
			local qx, qy, qz = dy * vz - dz * vy, dz * vx - dx * vz, dx * vy - dy * vx
			local det = ux * qx + uy * qy + uz * qz
			if abs(det) > 1e-9 then
				local sx, sy, sz = -ax, oy - ay, oz - az
				local u = (sx * qx + sy * qy + sz * qz) / det
				if u >= 0 and u <= 1 then
					local wx, wy, wz = sy * uz - sz * uy, sz * ux - sx * uz, sx * uy - sy * ux
					local v = (dx * wx + dy * wy + dz * wz) / det
					if v >= 0 and u + v <= 1 then
						loinDe = max(loinDe, (vx * wx + vy * wy + vz * wz) / det)
					end
				end
			end
		end
		return loinDe
	end

	local function nappe(long, ouverture, A, L, epaisseur, couleur)
		local r = {}
		for i = 0, L do
			r[i] = {}
			for j = 0, A do
				local v, a = (i / L * 2 - 1) * long * k, (j / A * 2 - 1) * ouverture
				local oy, oz = y0 - hautY * creux - hautZ * v, z0 - hautZ * creux + hautY * v
				r[i][j] = min(3.2 * k, peauVers(oy, oz, sin(a), cos(a) * hautY, cos(a) * hautZ))
			end
		end
		local ids = {}
		for i = 0, L do
			ids[i] = {}
			for j = 0, A do
				-- le tissu ne suit pas chaque pli : jamais sous la peau, un peu tendu entre deux bosses
				local n, somme = 0, 0
				for x = max(0, i - 1), min(L, i + 1) do
					for y = max(0, j - 1), min(A, j + 1) do
						n, somme = n + 1, somme + r[x][y]
					end
				end
				local s, u = i / L * 2 - 1, j / A * 2 - 1
				local bord = max(abs(s), abs(u)) > 0.999
				local d = if bord then r[i][j] - 0.04 * k else max(r[i][j], somme / n) + epaisseur(s, u) * k
				local v, a = s * long * k, u * ouverture
				local ca = cos(a) * d - creux
				ids[i][j] =
					sommet(corps, sin(a) * d, y0 + hautY * ca - hautZ * v, z0 + hautZ * ca + hautY * v, couleur(s, u))
			end
		end
		for i = 0, L - 1 do
			for j = 0, A - 1 do
				local a, b, c, d = ids[i][j], ids[i][j + 1], ids[i + 1][j], ids[i + 1][j + 1]
				triangle(corps, a, c, b)
				triangle(corps, b, c, d)
			end
		end
	end

	local tissu, galon = plan.tapis or { 178, 48, 62 }, { 244, 200, 92 }
	local cuir = { 126, 76, 44 }
	nappe(1.5, 1.2, if loin then 8 else 20, if loin then 5 else 14, function()
		return 0.1
	end, function(s, u)
		local b = max(abs(s), abs(u))
		return if b > 0.8 and b < 0.97 then galon else nuance(tissu, if b > 0.97 then 0.7 else 1)
	end)
	if loin then
		return
	end
	nappe(1.15, 0.62, 12, 12, function(s, u)
		-- creux au milieu, pommeau devant, troussequin derrière
		local releve = 0.5 * lisse(0.45, 0.95, s) + 0.34 * lisse(-0.55, -0.95, s)
		return 0.2 + releve * (1 - 0.55 * u * u)
	end, function(s, u)
		return nuance(cuir, 0.82 + 0.3 * lisse(0.9, 0.2, max(abs(s), abs(u))))
	end)
end

function Chair.creature(plan, fin: number?)
	local f = GENRES[plan.g]
	assert(f, `créature inconnue : {plan.g}`)
	finesse = fin or 1
	loin = finesse < 0.5
	local membres, faces = {}, 0
	for _, m in f(plan) do
		if type(plan.selle) == "table" and m.nom == "corps" then
			seller(m, plan)
		end
		-- de loin, un membre trop fin n'a plus rien à montrer
		if m.nb > 0 then
			table.insert(membres, m)
			faces += #m.t / 3
		end
	end
	if loin and faces < 90 then -- petit objet tout en détails : il disparaîtrait
		return Chair.creature(plan, 0.6)
	end
	return finir(membres)
end

--[[
	Pose d'un membre : angles (x, y, z) autour de son pivot, puis de combien il monte (en studs).
	t = secondes ; pas = distance parcourue, en longueurs de patte ; allure = 0 arrêté … 1 course ;
	regard = angle de la tête vers le joueur, déjà limité.
	gestes (facultatif), chacun de 0 à 1 : salut, parle, broute, assis, cri, picore, leve (tête levée, -1 … 1).
]]
local RIEN = {}

-- Tenues d'une affiche (plan.pose) : un bras levé pour saluer, les deux pour porter un œuf au-dessus
-- de la tête, ou assis à cheval, rênes en main.
local TENUES = {
	salut = { brasD = { 0.12, 0, 2.5 }, avantD = { 0, 0, 0.2 }, brasG = { 0, 0, -0.12 }, avantG = { 0.25, 0, 0 } },
	porte = { brasD = { 0, 0, 2.85 }, brasG = { 0, 0, -2.85 }, avantD = { 0, 0, 0 }, avantG = { 0, 0, 0 } },
	cheval = {
		brasG = { 0.6, 0, 0.1 },
		brasD = { 0.6, 0, -0.1 },
		avantG = { 0.75, 0, 0 },
		avantD = { 0.75, 0, 0 },
		jambeG = { 0.79, 0, -0.96 }, -- de part et d'autre de la selle, pieds dans les étriers
		jambeD = { 0.79, 0, 0.96 },
		molletG = { -1.03, 0, 0.42 },
		molletD = { -1.03, 0, -0.42 },
	},
}

-- Allure des créatures du bestiaire, à l'échelle 1 : longueur de leurs jambes ; `galop` si elles courent
-- sur quatre pattes, `dandine` (radians) si elles se balancent d'un pied sur l'autre.
Chair.ALLURES = {}

local function ferme(t) -- clin d'œil : bref, irrégulier, parfois double
	local a, b = t % 4.3, (t * 1.31 + 1.9) % 7.1
	local c = math.min(a, b)
	return if c < 0.17 then sin(c / 0.17 * pi) else 0
end

-- De combien l'encolure descend pour que le museau touche l'herbe.
local function pencher(plan)
	local W, cou, T = plan.large, plan.cou, plan.tete
	local dy, dz = W * 0.18 + cou, W * 0.3 + cou * 0.45 + plan.long * 0.1
	local long = sqrt(dy * dy + dz * dz) + T * 0.55
	return -(math.atan2(dy, dz) + math.asin(clamp((plan.haut + W * 0.1 - T * 0.25) / long, 0, 0.93)))
end

function Chair.pose(nom: string, phase: number?, t: number, pas: number, allure: number, regard: number, plan, gestes)
	gestes = gestes or RIEN
	local prefixe = string.sub(nom, 1, 4)
	local g = plan and plan.g
	local arriere = string.sub(nom, -2, -2) == "P" -- patte de derrière
	local marche = min(1, allure * 6)
	local cycle = pas + (phase or 0)
	local assis = gestes.assis or 0
	local tenue = plan and TENUES[plan.pose]
	if tenue and tenue[nom] then
		return tenue[nom][1], tenue[nom][2], tenue[nom][3], 0
	elseif prefixe == "lueu" then -- ce qui brille suit simplement son porteur
		return 0, 0, 0, 0
	elseif prefixe == "roue" then
		return (pi - pas) % (2 * pi) - pi, 0, 0, 0
	elseif prefixe == "paup" then
		return -ferme(t) * 0.95, 0, 0, 0
	elseif prefixe == "mach" then
		return -0.025 * (1 + sin(t * 1.4)) - (gestes.cri or 0) * 0.5 - (gestes.broute or 0) * (0.1 + 0.1 * sin(t * 7)),
			0,
			0,
			0
	elseif prefixe == "orei" then -- tressaille de temps en temps, chaque oreille à son heure
		local d = (t * 0.83 + (if nom == "oreilleG" then 0 else 1.7)) % 3.6
		local vif = if d < 0.35 then sin(d / 0.35 * pi * 3) * 0.22 else 0
		return allure * 0.45, vif + regard * 0.3, vif * 0.5, 0
	elseif g == "lapin" then -- bonds : l'arrière pousse, l'avant reçoit
		if prefixe == "corp" then
			return sin(cycle) * 0.3 * marche + sin(t * 3) * 0.012 + assis * 0.5,
				0,
				0,
				max(0, sin(cycle)) * 0.32 * plan.haut * marche
		elseif prefixe == "tete" then
			return -sin(cycle) * 0.2 * marche - assis * 0.4 + sin(t * 0.9) * 0.05, regard, 0, 0
		elseif prefixe == "cano" then
			return -max(0, sin(cycle)) * 0.7 * marche, 0, 0, 0
		elseif prefixe == "patt" then
			return if arriere
				then (-0.15 - 0.5 * sin(cycle)) * marche - assis * 0.5
				else sin(cycle) * 0.75 * marche - assis * 0.35,
				0,
				0,
				0
		end
		return sin(t * 2) * 0.05, sin(t * 5) * 0.08, 0, 0
	elseif g == "humain" then
		local salut, parle = gestes.salut or 0, gestes.parle or 0
		local prises = plan.poseBras -- les mains tiennent quelque chose
		if prefixe == "jamb" then
			return sin(cycle) * (0.3 + 0.4 * allure) * marche, 0, 0, 0
		elseif prefixe == "moll" then -- le genou plie quand la jambe revient devant
			return -(0.05 + max(0, cos(cycle + 0.35)) * (0.35 + 0.75 * allure)) * marche, 0, 0, 0
		elseif prefixe == "bras" then
			local droit = nom == "brasD"
			local z = (if droit then 1 else -1) * (0.05 + sin(t * 1.3) * 0.012)
			if prises then
				return prises + sin(t * 2.2) * 0.04, 0, 0, 0
			end
			local x = sin(cycle) * (0.12 + 0.45 * allure) * marche + 0.03
			if droit then
				return x * (1 - salut), 0, z + salut * 1.95, 0
			end
			return x + parle * (0.25 + 0.12 * sin(t * 2.3)), 0, z, 0
		elseif prefixe == "avan" then
			local droit = nom == "avantD"
			if prises then
				return 0.25, 0, 0, 0
			end
			local x = 0.16 + (0.2 + 0.85 * allure) * marche + max(0, sin(cycle)) * 0.2 * marche
			if droit then
				return x * (1 - salut), 0, salut * (0.55 + 0.38 * sin(t * 9)), 0
			end
			return x + parle * (0.95 + 0.3 * sin(t * 3.1 + 1)), parle * 0.3 * sin(t * 1.7), 0, 0
		elseif prefixe == "tete" then
			return (gestes.leve or 0) * 0.45 + sin(t * 0.9) * 0.03 + parle * sin(t * 3.4) * 0.05,
				regard + sin(t * 0.37) * 0.12 * (1 - allure),
				sin(t * 0.53) * 0.03,
				0
		end
		-- buste : respiration, appui d'une jambe sur l'autre, penché en courant
		return -0.1 * allure + sin(t * 1.4) * 0.008,
			sin(cycle) * 0.07 * marche,
			sin(t * 0.45) * 0.018 * (1 - marche),
			abs(sin(pas)) * 0.05 * marche
	elseif prefixe == "patt" or prefixe == "jamb" then
		local a = sin(cycle) * (0.24 + 0.4 * allure) * marche
		if assis > 0 then
			return a * (1 - assis) + assis * (if arriere then 0.58 else -0.67), 0, 0, 0
		end
		return a, 0, 0, 0
	elseif prefixe == "jarr" then -- jambe de derrière : se replie quand la patte avance
		return -max(0, cos(cycle)) * (0.2 + 0.55 * allure) * marche * (1 - assis) - assis * 1.5, 0, 0, 0
	elseif prefixe == "cano" then
		local plie = max(0, cos(cycle)) * (0.3 + 0.75 * allure) * marche * (1 - assis)
		return if arriere then plie * 0.9 + assis * 1.5 else -plie, 0, 0, 0
	elseif prefixe == "bras" then
		return sin(cycle) * (0.1 + 0.45 * allure) * marche, 0, sin(t * 1.3) * 0.015, 0
	elseif prefixe == "cou" then
		local broute = gestes.broute or 0
		local x = sin(pas * 2) * 0.05 * allure + sin(t * 0.8) * 0.02 - assis * 0.45 - allure * 0.12
		return if broute > 0 then x + broute * (pencher(plan) + 0.05 * sin(t * 2.1)) else x, regard * 0.4, 0, 0
	elseif prefixe == "tete" then
		local x = sin(t * 0.9) * 0.04 + sin(pas * 2) * 0.05 * allure - (gestes.picore or 0) * (0.75 + 0.35 * sin(t * 9))
		if (gestes.broute or 0) > 0 then -- le chanfrein reste incliné vers l'avant, le nez dans l'herbe
			x -= gestes.broute * (pencher(plan) + 0.85)
		end
		x += (gestes.cri or 0) * 0.3 - assis * 0.12
		return x, regard + sin(t * 0.37) * 0.1 * (1 - allure), 0, 0
	elseif prefixe == "queu" then
		local vif = if plan and plan.griffes == nil and plan.touffue and assis > 0 then 1 else 0 -- content de s'asseoir
		return sin(t * 0.7) * 0.05 + allure * 0.25,
			sin(t * (1.6 + vif * 5) + cycle) * (0.12 + 0.12 * allure + 0.15 * vif),
			0,
			0
	elseif prefixe == "aile" then
		local cote = if nom == "aileG" then -1 else 1
		if plan and plan.ouvertes then
			return 0, 0, cote * (sin(t * 11) * 0.45 + 0.1), 0
		elseif plan and plan.battement then -- grandes ailes : lentes au repos, amples en courant
			return 0, 0, cote * sin(t * 2.4 + pas * 0.8) * (0.06 + 0.2 * allure) * plan.battement, 0
		end
		local d = t % 13 -- s'ébroue de temps en temps
		local ebat = if d < 0.9 then sin(d / 0.9 * pi) * (0.5 + 0.3 * sin(t * 26)) else 0
		return 0, 0, cote * ebat, 0
	elseif prefixe == "oeuf" then -- immobile, puis il frémit : quelque chose bouge dedans
		local v = max(0, sin(t * 0.7) - 0.9) * 10
		return sin(t * 17) * 0.05 * v, 0, sin(t * 23) * 0.07 * v, 0
	elseif prefixe == "tent" then
		return sin(t * 0.8 + (phase or 0)) * 0.14, sin(t * 0.55 + (phase or 0) * 2) * 0.16, 0, 0
	end
	local allures = Chair.ALLURES[g] or RIEN
	local haut = if g == "quadrupede" then plan.haut elseif allures.galop then allures.jambes * (plan.k or 1) else nil
	if haut then -- échine : galop, trot, assise sur l'arrière-train
		return sin(pas * 2 + 0.6) * 0.09 * allure * marche + sin(t * 1.4) * 0.006 + assis * 0.67,
			0,
			0,
			abs(sin(pas)) * 0.05 * haut * marche - assis * 0.6 * haut
	end
	if g == "dino" then -- balancement lourd d'un pied sur l'autre
		return sin(t * 1.4) * 0.008 - 0.06 * allure,
			0,
			sin(cycle) * 0.05 * marche,
			abs(cos(pas)) * 0.16 * (plan.k or 1) * marche
	end
	local dandine = (allures.dandine or 0) * marche
	return sin(t * 1.4) * 0.006, 0, sin(cycle) * dandine, abs(cos(pas)) * dandine * 2 * (plan and plan.k or 1)
end

-- Distances d'affichage, partagées par le jeu (Betes.client) et par les tests.
Chair.LOIN = { -- visibles de loin, en studs
	ballon = 1500,
	voilier = 1500,
	pointu = 700,
	chevalement = 1500,
	molette = 900,
	phare = 1500,
	moulin = 1500,
	gradin = 1500,
	degres = 1500,
	naos = 1500,
	guet = 1500,
	serre = 700,
	avion = 700,
	epave = 700,
	torii = 500,
	toitjaponais = 1500,
	abri = 500,
	kiosque = 450,
	ecailles = 900,
	couverture = 450,
	fleche = 1500,
	rosace = 350,
	statue = 900,
	menhir = 700,
	voiture = 420,
	baleine = 900,
	loch = 900,
	pilier = 900,
	serpent = 900,
}
Chair.GRANDS = { -- détaillés de plus loin (× 90 studs)
	humain = 0.55,
	ballon = 3,
	voilier = 3,
	pointu = 0.9,
	chevalement = 1.2,
	molette = 1.2,
	avion = 2,
	epave = 2,
	torii = 1.5,
	toitjaponais = 1.5,
	abri = 1.3,
	ecailles = 1.4,
	couverture = 0.8,
	fleche = 1.5,
	statue = 1.6,
	menhir = 1.3,
	baleine = 2,
	loch = 2,
	pilier = 2,
	serpent = 2,
	-- petits objets et gens : la version légère suffit plus tôt
	tonneau = 0.65,
	rocher = 0.6,
	caisse = 0.65,
	panier = 0.6,
	jarres = 0.6,
	citrouilles = 0.6,
	corbeille = 0.6,
	ruche = 0.6,
	filets = 0.6,
	casiers = 0.7,
	banc = 0.6,
	jardiniere = 0.7,
	bac = 0.4,
	facade = 0.35,
	nidpaille = 0.35,
	corail = 0.5,
	potager = 0.7,
	velo = 0.7,
	etal = 0.6,
	puits = 0.7,
	foin = 0.6,
	billot = 0.6,
	tasbois = 0.6,
	epouvantail = 0.7,
	lampadaire = 0.6,
	piquenique = 0.8,
	sechoir = 0.8,
	brouette = 0.7,
	terrasse = 0.7,
	borne = 0.7,
	signal = 0.6,
	haie = 0.7,
	voiture = 0.9,
}

-- Pour dessiner d'autres créatures et des objets avec la même peau (Gens, Pelages, Objets, Places, Bestiaire).
Chair.outils = {
	bruit = bruit,
	meler = meler,
	nuance = nuance,
	lisse = lisse,
	membre = membre,
	sommet = sommet,
	triangle = triangle,
	teindre = teindre,
	peau = peau,
	boule = boule,
	pointe = pointe,
	oeil = oeil,
	paupiere = paupiere,
	segment = segment,
	robe = robe,
	NOIR = NOIR,
	IVOIRE = IVOIRE,
	CORNE = CORNE,
	loin = function()
		return loin
	end,
	finesse = function(autre: number?) -- `autre` : la change, le temps d'un membre moins détaillé
		finesse = autre or finesse
		return finesse
	end,
}

return Chair
