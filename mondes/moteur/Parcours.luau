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

return P
