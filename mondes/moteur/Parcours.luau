--[[
	Où passent les courses et où sont enterrés les trésors, d'après le relief. Module PUR : la
	construction (arches de départ) et le serveur du jeu calculent exactement la même chose.
]]

local P = {}

local ECART = 80 -- distance entre deux portes d'une course

-- Vitesse habituelle du joueur dans ce monde, pour des temps de médaille réalistes.
local function vitesse(def)
	return if def.monture == "voiture" then 62 elseif def.monture then 40 else 25
end

-- Courses : tronçons de sentier entre deux lieux. Chacune = { portes, longueur, de, vers, or, argent, bronze }.
function P.courses(R)
	local def = R.def
	local liste = {}
	for _, points in R.chemins do
		local depart, portes, longueur, reste = nil, {}, 0, 0
		local function fermer(arrivee)
			if depart and arrivee ~= depart and longueur > 180 and #portes >= 3 and #liste < 6 then
				local v = vitesse(def)
				table.insert(liste, {
					k = #liste + 1,
					portes = portes,
					longueur = longueur,
					de = depart,
					vers = arrivee,
					tempsOr = math.ceil(longueur / (v * 0.84)),
					tempsArgent = math.ceil(longueur / (v * 0.64)),
					tempsBronze = math.ceil(longueur / (v * 0.4)),
				})
			end
			depart, portes, longueur, reste = arrivee, {}, 0, 0
		end
		for i, p in ipairs(points) do
			local dans = nil
			for _, l in def.lieux do
				if (p.x - l.x) ^ 2 + (p.z - l.z) ^ 2 < (l.r * 0.9) ^ 2 then
					dans = l
				end
			end
			if dans then
				if dans ~= depart then
					fermer(dans)
				else
					portes, longueur, reste = {}, 0, 0
				end
			elseif depart and i > 1 then
				local q = points[i - 1]
				local d = math.sqrt((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2)
				longueur, reste = longueur + d, reste - d
				if reste <= 0 then
					local suite = points[i + 1] or p
					table.insert(portes, {
						x = p.x,
						y = if p.pont then p.y else R.hauteur(p.x, p.z),
						z = p.z,
						cap = math.atan2(q.x - suite.x, q.z - suite.z),
					})
					reste = ECART
				end
			end
		end
	end
	for _, tour in def.tours or {} do -- boucles dessinées à la main, là où il n'y a pas de sentier
		local portes, longueur, reste = {}, 0, 0
		for i = 2, #tour.points do
			local a, b = tour.points[i - 1], tour.points[i]
			local d = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
			while reste < d do
				local t = reste / d
				local x, z = a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
				table.insert(portes, { x = x, y = tour.y, z = z, cap = math.atan2(a[1] - b[1], a[2] - b[2]) })
				reste += ECART
			end
			longueur, reste = longueur + d, reste - d
		end
		local v = vitesse(def)
		table.insert(liste, {
			k = #liste + 1,
			portes = portes,
			longueur = longueur,
			de = R.lieux.depart,
			vers = tour,
			tempsOr = math.ceil(longueur / (v * 0.7)), -- des virages à angle droit
			tempsArgent = math.ceil(longueur / (v * 0.5)),
			tempsBronze = math.ceil(longueur / (v * 0.3)),
		})
	end
	return liste
end

local VENTS = {
	{ "à l'est", "east" },
	{ "au sud-est", "southeast" },
	{ "au sud", "south" },
	{ "au sud-ouest", "southwest" },
	{ "à l'ouest", "west" },
	{ "au nord-ouest", "northwest" },
	{ "au nord", "north" },
	{ "au nord-est", "northeast" },
}

-- Le nord est vers -Z, comme sur la carte et la boussole du jeu.
function P.direction(dx, dz)
	local k = math.floor(math.atan2(dz, dx) / (math.pi / 4) + 0.5) % 8 + 1
	return VENTS[k][1], VENTS[k][2]
end

-- Trésors : à l'écart des sentiers, sur un sol praticable, avec un indice donné depuis un lieu.
function P.tresors(R, voulu: number?)
	local def, N = R.def, R.N
	local liste = {}
	local essai = 0
	while #liste < (voulu or 24) and essai < 9000 do
		essai += 1
		local l = def.lieux[math.floor(N.hasard(essai, 3, 81) * #def.lieux) + 1]
		local angle, d = N.hasard(essai, 7, 82) * math.pi * 2, l.r + 40 + N.hasard(essai, 8, 83) * 260
		local x, z = l.x + math.cos(angle) * d, l.z + math.sin(angle) * d
		local loin = R.degagement(x, z)
		if math.abs(x) < R.demi - 60 and math.abs(z) < R.demi - 60 and loin > 14 and R.pente(x, z) < 0.5 then
			local h, eau = R.hauteur(x, z), R.niveauEau(x, z)
			local libre = not eau or h > eau + 2.5
			for _, t in liste do
				libre = libre and (t.x - x) ^ 2 + (t.z - z) ^ 2 > 60 ^ 2
			end
			if libre then
				local fr, en = P.direction(x - l.x, z - l.z)
				local loinDe = math.floor(math.sqrt((x - l.x) ^ 2 + (z - l.z) ^ 2) / 10 + 0.5) * 10
				table.insert(liste, {
					x = x,
					y = h,
					z = z,
					fr = `{loinDe} m {fr} de : {l.nom}`,
					en = `{loinDe} m {en} of: {l.nomEn}`,
				})
			end
		end
	end
	return liste
end

--------------------------------------------------------------------------------
-- Merveilles : sommets, perles, plantes, esprits, pierres chantantes, barques
--------------------------------------------------------------------------------

local function plat(a, x, z)
	return math.sqrt((a.x - x) ^ 2 + (a.z - z) ^ 2)
end

local function loinDe(liste, x, z, d)
	for _, a in liste do
		if plat(a, x, z) < d then
			return false
		end
	end
	return true
end

-- Sommets : depuis les sentiers, on monte tant que la pente se marche. Donc toujours accessibles.
function P.sommets(R, voulu: number)
	local cimes = {}
	for _, points in R.chemins do
		for i = 3, #points - 2, 5 do
			local x, z = points[i].x, points[i].z
			local h = if points[i].pont then -1e6 else R.hauteur(x, z)
			local base = h
			for _ = 1, 90 do
				local mx, mz, mh = nil, nil, h + 0.4
				for k = 0, 7 do
					local a = k * math.pi / 4
					local nx, nz = x + math.cos(a) * 12, z + math.sin(a) * 12
					local mi = R.hauteur(x + math.cos(a) * 6, z + math.sin(a) * 6)
					local nh = R.hauteur(nx, nz)
					local bord = math.max(math.abs(nx), math.abs(nz)) > R.demi - 120
					if nh > mh and not bord and mi - h < 5.4 and nh - mi < 5.4 then
						mx, mz, mh = nx, nz, nh
					end
				end
				if not mx then
					break
				end
				x, z, h = mx, mz, mh
			end
			if h - base > 12 and R.degagement(x, z) > 16 and R.pente(x, z) < 1 then
				table.insert(cimes, { x = x, y = h, z = z, monte = h - base })
			end
		end
	end
	table.sort(cimes, function(a, b)
		return if a.y == b.y then a.x < b.x else a.y > b.y
	end)
	local gardes = {}
	for _, ecart in { 420, 240 } do
		for _, c in cimes do
			if #gardes < voulu and loinDe(gardes, c.x, c.z, ecart) then
				table.insert(gardes, c)
			end
		end
	end
	return gardes
end

-- Essaie des points autour des sentiers, toujours dans le même ordre ; `f(x, z)` rend l'objet ou nil.
local function semer(R, voulu, canal, portee, ecart, f)
	local liste, essai = {}, 0
	while #liste < voulu and essai < 2600 do
		essai += 1
		local N = R.N
		local points = R.chemins[math.floor(N.hasard(essai, 1, canal) * #R.chemins) + 1]
		local p = points and points[math.floor(N.hasard(essai, 2, canal) * #points) + 1]
		if not p then
			break
		end
		local a, d = N.hasard(essai, 3, canal) * math.pi * 2, 14 + N.hasard(essai, 4, canal) * portee
		local x, z = p.x + math.cos(a) * d, p.z + math.sin(a) * d
		if math.max(math.abs(x), math.abs(z)) < R.demi - 80 and loinDe(liste, x, z, ecart) then
			local o = f(x, z, #liste + 1)
			if o then
				table.insert(liste, o)
			end
		end
	end
	return liste
end

local function sec(R, x, z)
	local h, eau = R.hauteur(x, z), R.niveauEau(x, z)
	return if not eau or h > eau + 1.5 then h else nil
end

function P.perles(R, voulu: number)
	return semer(R, voulu, 61, 420, 90, function(x, z)
		local h, eau = R.hauteur(x, z), R.niveauEau(x, z)
		if eau and eau - h > 9 and eau - h < 46 and R.pente(x, z) < 1.2 then
			return { x = x, y = h + 1.4, z = z, fond = eau - h }
		end
		return nil
	end)
end

-- Quatre espèces par monde, la quatrième est plus rare.
function P.plantes(R, voulu: number)
	return semer(R, voulu, 62, 130, 46, function(x, z, n)
		local h = sec(R, x, z)
		if h and R.degagement(x, z) > 7 and R.pente(x, z) < 0.6 then
			return { x = x, y = h, z = z, espece = ({ 1, 2, 3, 1, 2, 3, 4 })[n % 7 + 1] }
		end
		return nil
	end)
end

function P.esprits(R, voulu: number)
	return semer(R, voulu, 63, 150, 260, function(x, z)
		local h = sec(R, x, z)
		return if h and R.degagement(x, z) > 24 and R.pente(x, z) < 0.6 then { x = x, y = h + 4.5, z = z } else nil
	end)
end

-- Cercle de pierres : un endroit presque plat, à l'écart du sentier.
function P.cercle(R)
	return semer(R, 1, 64, 120, 0, function(x, z)
		local bas, haut = math.huge, -math.huge
		for k = 0, 7 do
			local h = sec(R, x + math.cos(k * math.pi / 4) * 17, z + math.sin(k * math.pi / 4) * 17)
			if not h then
				return nil
			end
			bas, haut = math.min(bas, h), math.max(haut, h)
		end
		if haut - bas > 7 or R.degagement(x, z) < 24 then
			return nil
		end
		return { x = x, y = R.hauteur(x, z), z = z }
	end)[1]
end

-- Amarres : un bord d'eau près d'un sentier, avec assez d'eau libre devant pour naviguer.
function P.amarres(R, voulu: number)
	return semer(R, voulu, 65, 260, 500, function(x, z)
		local h, eau = R.hauteur(x, z), R.niveauEau(x, z)
		if not eau or h < eau + 1 or h > eau + 7 or R.degagement(x, z) < 8 then
			return nil
		end
		for k = 0, 15 do
			local a = k * math.pi / 8
			local cx, cz = math.cos(a), math.sin(a)
			local libre = R.hauteur(x + cx * 24, z + cz * 24) < eau - 3.5
			for d = 32, 240, 16 do
				libre = libre
					and R.hauteur(x + cx * d, z + cz * d) < eau - 4
					and R.niveauEau(x + cx * d, z + cz * d) == eau
			end
			if libre then
				return { x = x, y = h, z = z, eau = eau, dx = cx, dz = cz }
			end
		end
		return nil
	end)
end

-- Tout ce qui précède pour ce monde, calculé une fois ; les arbres laissent la place.
function P.merveilles(R)
	if not R.merveilles then
		R.merveilles = {
			sommets = P.sommets(R, 4),
			perles = P.perles(R, 12),
			plantes = P.plantes(R, 42),
			esprits = if R.def.mode == "nuits" then {} else P.esprits(R, 8), -- là-bas, la nuit appartient à la Bête
			amarres = P.amarres(R, 3),
			cercle = P.cercle(R),
		}
		if R.merveilles.cercle then
			table.insert(R.libres, { x = R.merveilles.cercle.x, z = R.merveilles.cercle.z, r = 26 })
		end
		for _, a in R.merveilles.amarres do
			table.insert(R.libres, { x = a.x, z = a.z, r = 16 })
		end
	end
	return R.merveilles
end

--------------------------------------------------------------------------------
-- Itinéraire : le réseau des sentiers, pour guider pas à pas vers un lieu
--------------------------------------------------------------------------------

function P.reseau(R)
	local noeuds, cases = {}, {}
	local function relier(a, b)
		local d = math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
		a.voisins[b], b.voisins[a] = d, d
	end
	for _, points in R.chemins do
		local avant = nil
		for i, p in ipairs(points) do
			if i % 2 == 1 or i == #points then
				local n = { x = p.x, y = if p.pont then p.y else R.hauteur(p.x, p.z), z = p.z, voisins = {} }
				if avant then
					relier(avant, n)
				end
				avant = n
				table.insert(noeuds, n)
				-- croisements : deux sentiers qui passent au même endroit se rejoignent
				local i0, j0 = math.floor(n.x / 40), math.floor(n.z / 40)
				for di = -1, 1 do
					for dj = -1, 1 do
						for _, m in cases[`{i0 + di},{j0 + dj}`] or {} do
							if (m.x - n.x) ^ 2 + (m.z - n.z) ^ 2 < 26 ^ 2 then
								relier(m, n)
							end
						end
					end
				end
				local cle = `{i0},{j0}`
				cases[cle] = cases[cle] or {}
				table.insert(cases[cle], n)
			end
		end
	end
	for _, l in R.def.lieux do -- dans un lieu, tout communique
		local centre = { x = l.x, y = l.y, z = l.z, voisins = {} }
		for _, n in noeuds do
			if (n.x - l.x) ^ 2 + (n.z - l.z) ^ 2 < (l.r + 20) ^ 2 then
				relier(centre, n)
			end
		end
		table.insert(noeuds, centre)
	end
	return noeuds
end

function P.proche(noeuds, x, z)
	local mieux, d = nil, math.huge
	for _, n in noeuds do
		local e = (n.x - x) ^ 2 + (n.z - z) ^ 2
		if e < d then
			mieux, d = n, e
		end
	end
	return mieux, math.sqrt(d)
end

-- [nœud] = nœud suivant en allant vers `but` (Dijkstra, file triée par paquets de 32 studs).
function P.vers(but)
	local suite, cout, paquets, fini = { [but] = but }, { [but] = 0 }, { [0] = { but } }, {}
	local k, dernier = 0, 0
	while k <= dernier do
		local n = paquets[k] and table.remove(paquets[k])
		if not n then
			k += 1
		elseif not fini[n] or fini[n] > cout[n] then
			fini[n] = cout[n]
			for v, d in n.voisins do
				local c = cout[n] + d
				if c < (cout[v] or math.huge) then
					cout[v], suite[v] = c, n
					local q = math.max(k, c // 32)
					paquets[q] = paquets[q] or {}
					table.insert(paquets[q], v)
					dernier = math.max(dernier, q)
				end
			end
		end
	end
	return suite, cout
end

return P
