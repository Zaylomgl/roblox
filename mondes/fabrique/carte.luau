--[[
	Lit un relief brut (sans lieu ni sentier) et y cherche, dans cet ordre :
	  C.lieux     où poser chaque lieu : sol doux, bonne altitude, bonne distance de l'eau
	  C.sentiers  une boucle qui les relie tous sans falaise ni long pont
	  C.regard    ce qu'on voit d'un point : ciel, eau, lointains (choix des photos)
	Tout est lu sur une grille de 32 studs : une carte entière s'analyse en une seconde environ.
]]

local C = {}

local PAS = 32
local floor, sqrt, abs, max, min = math.floor, math.sqrt, math.abs, math.max, math.min

function C.nouvelle(R)
	local demi, mer = R.demi, R.def.mer or -1000
	local n = floor(demi * 2 / PAS) + 1
	local c = { R = R, demi = demi, mer = mer, n = n, PAS = PAS }
	local H = table.create(n * n, 0)
	for i = 0, n - 1 do
		for j = 0, n - 1 do
			H[i * n + j + 1] = R.hauteur(i * PAS - demi, j * PAS - demi)
		end
	end
	c.H = H

	-- Hauteur lue entre les points de la grille.
	function c.h(x, z)
		local a, b = math.clamp((x + demi) / PAS, 0, n - 1.001), math.clamp((z + demi) / PAS, 0, n - 1.001)
		local i, j = floor(a), floor(b)
		local u, v = a - i, b - j
		local k = i * n + j + 1
		return (H[k] * (1 - v) + H[k + 1] * v) * (1 - u) + (H[k + n] * (1 - v) + H[k + n + 1] * v) * u
	end

	function c.pente(x, z)
		local a, b = c.h(x + 16, z) - c.h(x - 16, z), c.h(x, z + 16) - c.h(x, z - 16)
		return sqrt(a * a + b * b) / 32
	end

	-- Distance à l'eau la plus proche : deux balayages de la grille.
	local E = table.create(n * n, 1e6)
	local mouille = 0
	for k, h in H do
		if h < mer - 1 then
			E[k] = 0
			mouille += 1
		end
	end
	c.partEau = mouille / #H
	local function voir(k, voisin, d)
		if E[voisin] and E[voisin] + d < E[k] then
			E[k] = E[voisin] + d
		end
	end
	for passe = 1, 2 do
		for a = 0, n - 1 do
			for b = 0, n - 1 do
				local i, j = a, b
				if passe == 2 then
					i, j = n - 1 - a, n - 1 - b
				end
				local s = if passe == 1 then -1 else 1
				local k = i * n + j + 1
				if i + s >= 0 and i + s < n then
					voir(k, k + s * n, PAS)
					if j + s >= 0 and j + s < n then
						voir(k, k + s * n + s, PAS * 1.414)
					end
					if j - s >= 0 and j - s < n then
						voir(k, k + s * n - s, PAS * 1.414)
					end
				end
				if j + s >= 0 and j + s < n then
					voir(k, k + s, PAS)
				end
			end
		end
	end
	function c.versEau(x, z)
		local i, j =
			math.clamp(math.round((x + demi) / PAS), 0, n - 1), math.clamp(math.round((z + demi) / PAS), 0, n - 1)
		return E[i * n + j + 1]
	end

	-- Moyenne des hauteurs alentour (sommes cumulées), pour repérer les points dominants.
	local S = table.create((n + 1) * (n + 1), 0)
	for i = 1, n do
		local ligne = 0
		for j = 1, n do
			ligne += H[(i - 1) * n + j]
			S[i * (n + 1) + j + 1] = S[(i - 1) * (n + 1) + j + 1] + ligne
		end
	end
	function c.domine(x, z, rayon)
		local i, j, r = floor((x + demi) / PAS), floor((z + demi) / PAS), math.round(rayon / PAS)
		local i1, i2 = max(0, i - r), min(n, i + r + 1)
		local j1, j2 = max(0, j - r), min(n, j + r + 1)
		local somme = S[i2 * (n + 1) + j2 + 1]
			- S[i1 * (n + 1) + j2 + 1]
			- S[i2 * (n + 1) + j1 + 1]
			+ S[i1 * (n + 1) + j1 + 1]
		return c.h(x, z) - somme / ((i2 - i1) * (j2 - j1))
	end
	return c
end

--------------------------------------------------------------------------------
-- Lieux
--------------------------------------------------------------------------------

--[[
	Ce que cherche chaque genre de lieu.
	  r      rayon du replat
	  haut   altitudes au-dessus de l'eau
	  eau    distances à l'eau
	  cime   aime les points dominants (belvédères, tours)
]]
C.GENRES = {
	village = { r = 74, haut = { 8, 80 }, eau = { 110, 420 } },
	eglise = { r = 44, haut = { 8, 130 }, eau = { 60, 700 } },
	sanctuaire = { r = 42, haut = { 8, 150 } },
	pagode = { r = 40, haut = { 10, 170 } },
	temple = { r = 62, haut = { 8, 140 } },
	ruines = { r = 48, haut = { 8, 180 } },
	pierres = { r = 36, haut = { 12, 180 } },
	camp = { r = 38, haut = { 6, 130 } },
	cabane = { r = 32, haut = { 6, 150 } },
	source = { r = 40, haut = { 10, 160 } },
	station = { r = 40, haut = { 10, 200 } },
	avion = { r = 38, haut = { 8, 170 } },
	phare = { r = 34, haut = { 14, 160 }, cime = 0.6 },
	belvedere = { r = 30, haut = { 24, 260 }, cime = 1 },
	epave = { r = 36, haut = { 3, 14 }, eau = { 0, 64 } },
	hameau = { r = 60, haut = { 8, 90 } },
}

local function bosses(c, x, z, r)
	local centre, total = c.h(x, z), 0
	for k = 0, 11 do
		local a = k * math.pi / 6
		local cx, cz = math.cos(a), math.sin(a)
		total += abs(c.h(x + cx * r, z + cz * r) - centre) / 6
		total += abs(c.h(x + cx * (r + 55), z + cz * (r + 55)) - centre) / 12
	end
	return total
end

local function dehors(v, bornes, unite)
	return if not bornes then 0 else max(0, bornes[1] - v, v - bornes[2]) / unite
end

--[[
	`demandes` : liste de { cle, genre, r? } dans l'ordre d'importance ; la première est le départ.
	`o` : { portee = distance maximale au centre, ecart = distance minimale entre deux lieux,
	deja = lieux déjà posés }.
	Rend la liste des lieux { cle, genre, x, z, r }, ou nil et la raison.
]]
function C.lieux(c, demandes, o, T)
	local poses = o.deja or {}
	for _, d in demandes do
		local g = assert(C.GENRES[d.genre], d.genre)
		local r = d.r or g.r
		local mieux, bx, bz = -1e9, nil, nil
		for x = -o.portee, o.portee, 32 do
			for z = -o.portee, o.portee, 32 do
				local h = c.h(x, z)
				local loin = sqrt(x * x + z * z)
				if h > c.mer + 2 and loin < o.portee then
					local note = -bosses(c, x, z, r) * (if g.cime then 0.45 else 0.8)
					note -= dehors(h - c.mer, g.haut, 7) + dehors(c.versEau(x, z), g.eau, 26)
					if g.cime then
						note += min(9, c.domine(x, z, 260) * 0.16) * g.cime + min(5, (h - c.mer) * 0.022)
					end
					local pres = math.huge
					for _, p in poses do
						pres = min(pres, sqrt((p.x - x) ^ 2 + (p.z - z) ^ 2) - p.r - r)
					end
					if #poses == 0 then
						note -= loin / (o.portee * 0.16)
					else
						note -= max(0, o.ecart - pres) / 14 + max(0, pres - o.ecart * 2.1) / 60
					end
					note += T.hasard() * 1.6
					if note > mieux then
						mieux, bx, bz = note, x, z
					end
				end
			end
		end
		if mieux < -9 then
			return nil, `pas de bon endroit pour {d.cle} ({string.format("%.1f", mieux)})`
		end
		table.insert(poses, { cle = d.cle, genre = d.genre, x = bx, z = bz, r = r, note = mieux })
	end
	return poses
end

--------------------------------------------------------------------------------
-- Sentiers
--------------------------------------------------------------------------------

local VOISINS = {}
for i = -2, 2 do
	for j = -2, 2 do
		if (i ~= 0 or j ~= 0) and (abs(i) + abs(j)) % 2 == 1 or abs(i) == 1 and abs(j) == 1 then
			if not (abs(i) == 2 and j == 0 or abs(j) == 2 and i == 0) then
				table.insert(VOISINS, { i, j, sqrt(i * i + j * j) * PAS })
			end
		end
	end
end

-- Peine à marcher d'un point à l'autre de la grille : la pente, le dévers et l'eau coûtent cher.
local function peines(c)
	local n, H = c.n, c.H
	local devers = table.create(n * n, 0)
	for i = 1, n - 2 do
		for j = 1, n - 2 do
			local k = i * n + j + 1
			local a, b = H[k + n] - H[k - n], H[k + 1] - H[k - 1]
			local p = sqrt(a * a + b * b) / (2 * PAS)
			devers[k] = max(0, p - 0.4) * 6 + (if H[k] < c.mer + 2 then 3.2 else 0)
		end
	end
	return devers
end

-- Coût du départ vers chaque point (Dijkstra, tas binaire), et d'où l'on vient.
local function parcourir(c, devers, depart, encombre)
	local n, H = c.n, c.H
	local cout, de = table.create(n * n, math.huge), {}
	local tasK, tasC, taille = { depart }, { 0 }, 1
	cout[depart] = 0
	while taille > 0 do
		local k, cc = tasK[1], tasC[1]
		local dk, dc = tasK[taille], tasC[taille]
		taille -= 1
		if taille > 0 then
			local p = 1
			while true do
				local f = p * 2
				if f > taille then
					break
				end
				if f < taille and tasC[f + 1] < tasC[f] then
					f += 1
				end
				if tasC[f] >= dc then
					break
				end
				tasK[p], tasC[p] = tasK[f], tasC[f]
				p = f
			end
			tasK[p], tasC[p] = dk, dc
		end
		if cc <= cout[k] then
			local i, j = (k - 1) // n, (k - 1) % n
			for _, v in VOISINS do
				local a, b = i + v[1], j + v[2]
				if a >= 6 and b >= 6 and a < n - 6 and b < n - 6 then
					local q = a * n + b + 1
					local pente = abs(max(H[q], c.mer + 5) - max(H[k], c.mer + 5)) / v[3]
					local f = 1 + (pente / 0.4) ^ 2 + max(0, pente - 0.46) * 16 + devers[q]
					if encombre then
						f += encombre[q] or 0
					end
					local nouveau = cc + v[3] * f
					if nouveau < cout[q] then
						cout[q], de[q] = nouveau, k
						taille += 1
						local p = taille
						while p > 1 and tasC[p // 2] > nouveau do
							tasK[p], tasC[p] = tasK[p // 2], tasC[p // 2]
							p //= 2
						end
						tasK[p], tasC[p] = q, nouveau
					end
				end
			end
		end
	end
	return cout, de
end

-- Garde les points utiles d'un tracé (Douglas-Peucker).
local function simplifier(points, a, b, ecart, garde)
	local A, B = points[a], points[b]
	local vx, vz = B[1] - A[1], B[2] - A[2]
	local l2 = max(1e-6, vx * vx + vz * vz)
	local pire, ou = 0, nil
	for i = a + 1, b - 1 do
		local p = points[i]
		local t = math.clamp(((p[1] - A[1]) * vx + (p[2] - A[2]) * vz) / l2, 0, 1)
		local d = sqrt((p[1] - A[1] - vx * t) ^ 2 + (p[2] - A[2] - vz * t) ^ 2)
		if d > pire then
			pire, ou = d, i
		end
	end
	if ou and (pire > ecart or l2 > 340 * 340) then
		simplifier(points, a, ou, ecart, garde)
		garde[ou] = true
		simplifier(points, ou, b, ecart, garde)
	end
end

--[[
	Boucle passant par tous les lieux, en partant du premier : le plus court tour d'après la peine
	réelle, puis chaque étape est tracée en évitant les précédentes. Rend la liste des chemins au
	format d'une définition, l'ordre des lieux, et la peine moyenne (1 = plaine, 2 = rude).
]]
function C.sentiers(c, lieux)
	local n = c.n
	local function noeud(l)
		return math.round((l.x + c.demi) / PAS) * n + math.round((l.z + c.demi) / PAS) + 1
	end
	local devers = peines(c)
	local nb = #lieux
	local couts = {}
	for a, l in lieux do
		local tout = parcourir(c, devers, noeud(l))
		couts[a] = {}
		for b, m in lieux do
			couts[a][b] = tout[noeud(m)]
		end
	end

	-- plus court tour : tous les sous-ensembles (dix lieux : 512 × 9 × 9 cas)
	local mieux, avant = {}, {}
	local plein = bit32.lshift(1, nb - 1) - 1
	for masque = 1, plein do
		mieux[masque], avant[masque] = {}, {}
		for f = 2, nb do
			local bit = bit32.lshift(1, f - 2)
			if bit32.band(masque, bit) ~= 0 then
				local reste = masque - bit
				if reste == 0 then
					mieux[masque][f] = couts[1][f]
				else
					local m, ou = math.huge, nil
					for p, cp in mieux[reste] do
						if cp + couts[p][f] < m then
							m, ou = cp + couts[p][f], p
						end
					end
					mieux[masque][f], avant[masque][f] = m, ou
				end
			end
		end
	end
	local total, fin = math.huge, nil
	for f, cf in mieux[plein] do
		if cf + couts[f][1] < total then
			total, fin = cf + couts[f][1], f
		end
	end
	if not fin or total == math.huge then
		return nil, "lieux impossibles à relier"
	end
	local ordre, masque = {}, plein
	while fin do
		table.insert(ordre, 1, fin)
		local p = avant[masque][fin]
		masque -= bit32.lshift(1, fin - 2)
		fin = p
	end
	table.insert(ordre, 1, 1)

	-- tracé de chaque étape
	local encombre, etapes, longueur, peine = {}, {}, 0, 0
	for e = 1, nb do
		local A, B = lieux[ordre[e]], lieux[ordre[e % nb + 1]]
		local cout, de = parcourir(c, devers, noeud(A), encombre)
		local k, trace = noeud(B), {}
		peine += cout[k]
		while k do
			table.insert(trace, 1, { ((k - 1) // n) * PAS - c.demi, ((k - 1) % n) * PAS - c.demi })
			k = de[k]
		end
		for i = 2, #trace do
			longueur += sqrt((trace[i][1] - trace[i - 1][1]) ^ 2 + (trace[i][2] - trace[i - 1][2]) ^ 2)
		end
		for _, p in trace do -- les étapes suivantes s'écartent de celle-ci, sauf près des lieux
			local da = sqrt((p[1] - A.x) ^ 2 + (p[2] - A.z) ^ 2) - A.r
			local db = sqrt((p[1] - B.x) ^ 2 + (p[2] - B.z) ^ 2) - B.r
			if min(da, db) > 60 then
				local i0, j0 = (p[1] + c.demi) // PAS, (p[2] + c.demi) // PAS
				for i = i0 - 2, i0 + 2 do
					for j = j0 - 2, j0 + 2 do
						encombre[i * n + j + 1] = 2.5
					end
				end
			end
		end
		local garde = { [1] = true, [#trace] = true }
		simplifier(trace, 1, #trace, 22, garde)
		local utiles = {}
		for i, p in trace do
			local libre = garde[i] and i > 1 and i < #trace
			for _, l in { A, B } do
				libre = libre and sqrt((p[1] - l.x) ^ 2 + (p[2] - l.z) ^ 2) > l.r + 34
			end
			if libre then
				table.insert(utiles, { math.round(p[1]), math.round(p[2]) })
			end
		end
		etapes[e] = utiles
	end

	-- deux sentiers : l'aller et le retour de la boucle
	local moitie = nb // 2 + 1
	local chemins = { {}, {} }
	for e = 1, nb do
		local chemin = chemins[if e < moitie then 1 else 2]
		if #chemin == 0 then
			table.insert(chemin, lieux[ordre[e]].cle)
		end
		for _, p in etapes[e] do
			table.insert(chemin, p)
		end
		table.insert(chemin, lieux[ordre[e % nb + 1]].cle)
	end
	return chemins, ordre, peine / longueur, longueur
end

--------------------------------------------------------------------------------
-- Points de vue
--------------------------------------------------------------------------------

--[[
	Ce que voit un appareil photo posé en (x, y, z) tourné vers `cap` (radians) : parts de ciel,
	d'eau, de lointain, d'obstacles proches, et relief de la ligne d'horizon. `note` les résume :
	un peu d'eau, un horizon découpé, de la profondeur, rien devant l'objectif.
]]
function C.regard(c, x, y, z, cap, champ, incline)
	local ouverture = math.rad(champ or 60) * 16 / 9 * 0.5
	local v = { ciel = 0, eau = 0, loin = 0, pres = 0, horizon = 0 }
	local cretes = {}
	local AZ, EL = 9, 8
	for a = 0, AZ - 1 do
		local dir = cap + (a / (AZ - 1) - 0.5) * 2 * ouverture * 0.95
		local dx, dz = math.sin(dir), math.cos(dir)
		-- on avance une seule fois par azimut : chaque hauteur de l'image est couverte par ce qui monte
		local e = 0
		local bas = (incline or -0.03) - math.rad(champ or 60) * 0.5
		local haut = (incline or -0.03) + math.rad(champ or 60) * 0.5
		local d, crete = 14, -9
		while d < 2200 and e < EL do
			local px, pz = x + dx * d, z + dz * d
			local dedans = abs(px) < c.demi and abs(pz) < c.demi
			local h = if dedans then c.h(px, pz) else c.mer - 20
			local eau = h < c.mer
			local angle = math.atan2((if eau then c.mer else h) - y, d)
			crete = max(crete, angle)
			while e < EL and bas + (haut - bas) * (e + 0.5) / EL < angle do
				e += 1
				if eau then
					v.eau += 1
				elseif d < 55 then
					v.pres += 1
				elseif d > 480 then
					v.loin += 1
				end
			end
			d *= 1.1
		end
		v.ciel += EL - e
		table.insert(cretes, crete)
	end
	for cle, k in v do
		v[cle] = k / (AZ * EL)
	end
	local moyenne, ecart = 0, 0
	for _, k in cretes do
		moyenne += k / AZ
	end
	for _, k in cretes do
		ecart += (k - moyenne) ^ 2 / AZ
	end
	v.horizon = sqrt(ecart)
	v.note = min(v.eau, 0.3) * 2.6
		+ min(v.loin, 0.35) * 2.2
		+ min(v.horizon, 0.09) * 9
		- abs(v.ciel - 0.36) * 1.8
		- max(0, v.pres - 0.12) * 2.4
	return v
end

return C
