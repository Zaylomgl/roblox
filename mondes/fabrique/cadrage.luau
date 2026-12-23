--[[
	Choisit les photos d'un monde (aperçu, miniature, icône). Une bonne image : un sujet (village,
	temple…), de l'eau, un horizon découpé, de la profondeur, et rien devant l'objectif.
	Tout se mesure sur le relief, avec les arbres, avant de dessiner quoi que ce soit.
]]

local decor = require("../lib/decor")

local K = {}

local sqrt, max, min, abs = math.sqrt, math.max, math.min, math.abs

-- Ce qu'un lieu apporte à une image : un beau bâtiment vaut mieux qu'un banc.
K.SUJETS = {
	village = 1,
	temple = 1,
	pagode = 1,
	eglise = 0.95,
	sanctuaire = 0.8,
	hameau = 0.7,
	ruines = 0.65,
	phare = 0.6,
	enclos = 0.8,
	refuge = 0.8,
	pature = 0.6,
	potager = 0.9,
	serre = 0.9,
	bourg = 1,
	port = 1,
	feu = 0.9,
	station = 0.25,
	avion = 0.5,
	epave = 0.5,
	pierres = 0.45,
	source = 0.45,
	ponton = 0.45,
	nid = 0.4,
	filons = 0.35,
	cabane = 0.35,
	camp = 0.3,
	belvedere = 0.25,
}

local HAUTS = { "pagode", "temple", "eglise", "phare" } -- monuments dont la pointe sort vite du cadre

-- Où regarder un lieu : { décalage à droite, en part de son rayon ; hauteur ; poids }. Le dernier
-- point est au sol : un nid dont une butte cache le pied paraît coupé.
local POINTS = { { -0.55, 13, 0.2 }, { 0, 13, 0.35 }, { 0.55, 13, 0.2 }, { 0, 3, 0.25 } }

-- Arbres rangés par cases de 32 studs : { x, z, r, haut = altitude de la cime }.
local function ranger(R)
	local cases = {}
	local nb = 0
	for _, a in R.arbres(-R.demi, -R.demi, R.demi, R.demi) do
		local r = a.rayon
		local o = { x = a.x, z = a.z, r = r * 0.85, haut = a.y + a.hauteur * 0.94 }
		for i = (a.x - r) // 32, (a.x + r) // 32 do
			for j = (a.z - r) // 32, (a.z + r) // 32 do
				local k = i * 1024 + j
				cases[k] = cases[k] or {}
				table.insert(cases[k], o)
			end
		end
		nb += 1
	end
	return cases, nb
end

--[[
	`R` relief fini, `c` sa grille (carte.luau), `soleil` direction du soleil { x, y, z }, y = 0 à
	l'horizon. `portes` : { x, y, z, cap } des arches de course, à ne pas avoir devant l'objectif.
	`vedettes` : poids des lieux propres au mode, à la place de ceux de K.SUJETS.
	`fosse` : { x, z, r } d'un relief qui est le spectacle à lui seul (la mine à ciel ouvert) ; ce
	qu'on en voit embellit l'image, comme l'eau d'un lac.
	Rend K.voir(cadre) → mesures et note, pour un cadre { x, h, z, x, h, z, champ }.
]]
function K.nouveau(R, c, soleil, portes, vedettes, fosse)
	local arbres, nb = ranger(R)
	local o = { nbArbres = nb }
	local mer = c.mer
	-- `gene` : distance sous laquelle l'objet gêne ; `petit` : au-delà, il ne compte plus du tout
	local function gener(x, z, r, haut, gene: number?, petit: boolean?)
		for i = (x - r) // 32, (x + r) // 32 do
			for j = (z - r) // 32, (z + r) // 32 do
				local cle = i * 1024 + j
				arbres[cle] = arbres[cle] or {}
				table.insert(arbres[cle], { x = x, z = z, r = r, haut = haut, gene = gene, petit = petit })
			end
		end
	end
	for _, a in R.arches do -- voûtes de roche : on les évite aussi de loin, elles bouchent la vue
		for k = -36, 36, 12 do
			gener(a.x + math.cos(a.cap) * k, a.z + math.sin(a.cap) * k, 12, a.y + a.haut + 12, 200)
		end
	end
	for _, p in portes do
		for k = -12, 12, 6 do
			gener(p.x + math.cos(p.cap) * k, p.z - math.sin(p.cap) * k, 4, p.y + 14)
		end
	end
	for _, points in R.chemins do -- portiques des ponts suspendus, aux deux bouts de chaque travée
		for i = 2, #points do
			if points[i].pont ~= points[i - 1].pont then
				local p = points[if points[i].pont then i - 1 else i]
				gener(p.x, p.z, 9, p.y + 18)
			end
		end
	end

	for _, p in decor.panneaux(R) do
		gener(p.cf.X, p.cf.Z, 4, p.cf.Y + 9, 34, true)
	end

	-- Vers où regarde chaque lieu : de face, un bâtiment ou une gardienne vaut mieux que de dos.
	local face = {}
	for _, l in R.def.lieux do
		local cap = decor.capArrivee(R, l)
		face[l] = { -math.sin(cap), -math.cos(cap) }
		local x, z = decor.placeBalise(l, cap)
		gener(x, z, 3, l.y + 8, 34, true)
	end

	local cime = {}
	for _, l in R.def.lieux do
		if table.find(HAUTS, l.genre) then
			cime[l] = l.y + decor.hauteur(l.genre, R.def.style)
		end
	end

	local function sol(x, z)
		return if abs(x) < c.demi and abs(z) < c.demi then c.h(x, z) else mer - 20
	end

	-- Au soleil, ou à l'ombre d'une montagne ?
	local plan = max(1e-3, sqrt(soleil[1] ^ 2 + soleil[3] ^ 2))
	local function eclaire(x, z, y)
		local d = 16
		while d < 1400 do
			if sol(x + soleil[1] / plan * d, z + soleil[3] / plan * d) > y + d * soleil[2] / plan then
				return 0
			end
			d *= 1.12
		end
		return 1
	end

	-- Un personnage posé là est-il en plein soleil ? Ici, les arbres comptent aussi.
	function o.auSoleil(x, z)
		local y = max(sol(x, z), mer) + 4
		if eclaire(x, z, y) == 0 then
			return false
		end
		for d = 4, 240, 4 do
			local px, pz = x + soleil[1] / plan * d, z + soleil[3] / plan * d
			for _, t in arbres[(px // 32) * 1024 + pz // 32] or {} do
				if t.haut > y + d * soleil[2] / plan and (t.x - px) ^ 2 + (t.z - pz) ^ 2 < t.r * t.r then
					return false
				end
			end
		end
		return true
	end

	local AZ, EL = 13, 12
	function o.voir(cadre)
		local x, z, champ = cadre[1], cadre[3], cadre[7]
		local y = max(R.hauteur(x, z), mer) + cadre[2]
		local ax, az = cadre[4], cadre[6]
		local ay = max(R.hauteur(ax, az), mer) + cadre[5]
		local loin = max(1, sqrt((ax - x) ^ 2 + (az - z) ^ 2))
		local cap, incline = math.atan2(ax - x, az - z), math.atan2(ay - y, loin)
		local demiH = math.rad(champ) * 0.5
		local demiL = math.atan(math.tan(demiH) * 16 / 9)
		local v = { ciel = 0, eau = 0, fosse = 0, loin = 0, pres = 0, foret = 0, sol = 0, horizon = 0, sujet = 0 }
		local cretes = {}
		for a = 0, AZ - 1 do
			local dir = cap + (a / (AZ - 1) - 0.5) * 2 * demiL * 0.96
			local dx, dz = math.sin(dir), math.cos(dir)
			local e, d, crete = 0, 5, -9
			local bas, haut = incline - demiH, incline + demiH
			while d < 2600 and e < EL do
				local px, pz = x + dx * d, z + dz * d
				local h = sol(px, pz)
				local genre = if h < mer
					then "eau"
					elseif d < 26 then "sol"
					elseif fosse and (px - fosse[1]) ^ 2 + (pz - fosse[2]) ^ 2 < fosse[3] ^ 2 then "fosse"
					elseif d > 520 then "loin"
					else "sol"
				local sommet = max(h, mer)
				if d < 700 then
					for _, t in arbres[(px // 32) * 1024 + pz // 32] or {} do
						if
							t.haut > sommet
							and (t.x - px) ^ 2 + (t.z - pz) ^ 2 < t.r * t.r
							and not (t.petit and d > t.gene)
						then
							sommet, genre = t.haut, if d < (t.gene or 60) then "pres" else "foret"
						end
					end
				end
				local angle = math.atan2(sommet - y, d)
				if genre ~= "pres" and genre ~= "foret" then
					crete = max(crete, angle)
				end
				while e < EL and bas + (haut - bas) * (e + 0.5) / EL < angle do
					e += 1
					v[genre] += 1
				end
				d += max(4, d * 0.055)
			end
			v.ciel += EL - e
			table.insert(cretes, crete)
		end
		for _, cle in { "ciel", "eau", "fosse", "loin", "pres", "foret", "sol" } do
			v[cle] /= AZ * EL
		end
		local moyenne, ecart = 0, 0
		for _, k in cretes do
			moyenne += k / AZ
		end
		for _, k in cretes do
			ecart += (k - moyenne) ^ 2 / AZ
		end
		v.horizon = sqrt(ecart)
		v.y, v.bas = y, incline - demiH

		-- lieux visibles dans le cadre : ni trop près, ni cachés par une butte ou un bois
		for _, l in R.def.lieux do
			local lx, lz = l.x - x, l.z - z
			local d = sqrt(lx * lx + lz * lz)
			local ecartCap = abs((math.atan2(lx, lz) - cap + math.pi) % (2 * math.pi) - math.pi)
			if d > l.r + 6 and d < 620 and ecartCap < demiL * 0.8 then
				local vus = 0
				for _, point in POINTS do
					local cx, cz = l.x + lz / d * l.r * point[1], l.z - lx / d * l.r * point[1]
					local cy, libre = l.y + point[2], true
					for t = 0.06, 0.94, 0.04 do
						if d * (1 - t) > l.r then
							local px, pz = x + (cx - x) * t, z + (cz - z) * t
							local py = y + (cy - y) * t
							libre = libre and max(sol(px, pz), mer) < py
							for _, a in libre and arbres[(px // 32) * 1024 + pz // 32] or {} do
								libre = libre
									and (a.petit or a.haut < py or (a.x - px) ^ 2 + (a.z - pz) ^ 2 > a.r * a.r)
							end
						end
					end
					vus += if libre then point[3] else 0
				end
				local taille = min(1, l.r * 3.2 / d) -- un village au loin ne remplit pas l'image
				if cime[l] and math.atan2(cime[l] - y, d) > incline + demiH then
					vus *= 0.4 -- la pointe est coupée par le haut de l'image
				end
				if abs(math.atan2(l.y + 3 - y, d) - incline) > demiH * 0.86 then
					vus *= 0.2 -- le lieu est au bord du bas de l'image, ou en sort
				end
				local avant = 0.76 - 0.24 * (lx * face[l][1] + lz * face[l][2]) / d
				v.sujet += vus * (vedettes[l.genre] or K.SUJETS[l.genre] or 0.3) * taille * avant * (1 - ecartCap / demiL * 0.5)
			end
		end
		-- soleil de côté ou dans le dos : les façades sont éclairées
		local dos = ((x - ax) * soleil[1] + (z - az) * soleil[3]) / loin / plan
		v.dos = dos
		local devant = min(40, loin * 0.3)
		local dx, dz = (ax - x) / loin * devant, (az - z) / loin * devant
		v.clair = eclaire(ax, az, ay) * 0.6 + eclaire(x + dx, z + dz, max(sol(x + dx, z + dz), mer) + 4) * 0.4
		v.note = min(v.sujet, 1.15) * 1.5
			+ min(v.eau, 0.26) * 2.6
			+ min(v.fosse, 0.4) * 1.7
			+ min(v.loin, 0.26) * 2.2
			+ min(v.horizon, 0.08) * 7
			+ min(v.foret, 0.3) * 0.5
			- abs(v.ciel - 0.34) * 2
			- max(0, v.pres - 0.02) * 3.4
			- max(0, v.foret - 0.4) * 1.6
			- max(0, v.sol - 0.5) * 1.4
			- abs(dos - 0.3) * 0.22
			- max(0, -0.4 - dos) * 0.9 -- contre-jour : sujet noir, couleurs éteintes
			+ v.clair * 0.6
		return v
	end
	return o
end

-- Où se tient un personnage d'affiche, à `d` studs devant l'objectif et `cote` à droite : x, z, sol.
function K.dehors(R, cadre, d, cote)
	local dx, dz = cadre[4] - cadre[1], cadre[6] - cadre[3]
	local n = max(1, sqrt(dx * dx + dz * dz))
	dx, dz = dx / n, dz / n
	local x, z = cadre[1] + dx * d - dz * cote, cadre[3] + dz * d + dx * cote
	return x, z, R.hauteur(x, z)
end

--[[
	Quatre cadres différents, du meilleur au moins bon : le premier sert d'affiche (près du sol,
	avec de la place pour un cavalier), un autre au moins est pris de haut.
	`options.vues` : cadres propres au mode, { cadre, lieu, bonus }, essayés avec les autres.
	`options.ras` : pas de vue d'en haut (une forêt épaisse n'y montre rien).
	`options.affiches` : cadres où le mode sait que ses personnages tiennent, { cadre, lieu } ; s'il y
	en a de dégagés, l'affiche vient de là. `options.cables` : { a, b } des tyroliennes, à éviter.
	`options.cote` : 1, ou -1 quand l'affiche est composée en miroir. `options.places` : où se tiennent
	les personnages, { distance devant l'objectif, décalage à droite }. `options.fosse` : voir K.nouveau.
]]
function K.choisir(R, c, soleil, portes, options)
	local vedettes = options.vedettes or {}
	local o = K.nouveau(R, c, soleil, portes, vedettes, options.fosse)
	local candidats = {}
	local volumes = R.def.volumes or {}
	if type(volumes) == "function" then -- un monde écrit à la main peut les calculer
		volumes = volumes(R, R.N)
	end
	local function essayer(genre, cadre, lieu, bonus: number?)
		for k = 1, 6 do
			cadre[k] = math.round(cadre[k])
		end
		if max(abs(cadre[1]), abs(cadre[3])) > R.demi - 90 then
			return
		end
		for _, i in volumes do -- sous une île volante, l'objectif serait posé sur son toit
			if i.x and (cadre[1] - i.x) ^ 2 + (cadre[3] - i.z) ^ 2 < ((i.rx or i.r or 0) + 14) ^ 2 then
				return
			end
		end
		local v = o.voir(cadre)
		table.insert(
			candidats,
			{ cadre = cadre, genre = genre, lieu = lieu, mesures = v, note = v.note + (bonus or 0) }
		)
	end
	for _, v in options.vues or {} do
		essayer("haut", table.clone(v[1]), v[2], v[3])
	end
	for _, v in options.affiches or {} do
		essayer("affiche", v[1], v[2])
	end

	-- Un câble qui passe tout près barre l'image d'un trait noir.
	local function barre(cadre)
		local cap = math.atan2(cadre[4] - cadre[1], cadre[6] - cadre[3])
		for _, t in options.cables or {} do
			for k = 0, 40 do
				local x = t.a.X + (t.b.X - t.a.X) * k / 40 - cadre[1]
				local z = t.a.Z + (t.b.Z - t.a.Z) * k / 40 - cadre[3]
				local ecart = abs((math.atan2(x, z) - cap + math.pi) % (2 * math.pi) - math.pi)
				if x * x + z * z < 190 ^ 2 and ecart < 0.8 then
					return true
				end
			end
		end
		return false
	end

	for _, l in R.def.lieux do
		if (vedettes[l.genre] or K.SUJETS[l.genre] or 0) >= 0.3 then
			-- depuis les sentiers qui arrivent au lieu : le sol est dégagé, la vue aussi
			for _, points in R.chemins do
				for i = 1, #points, 2 do
					local p = points[i]
					local d = sqrt((p.x - l.x) ^ 2 + (p.z - l.z) ^ 2)
					if d > l.r + 14 and d < l.r + 230 and R.degagement(p.x, p.z) < 0 then
						for _, vise in { -0.6, 0, 0.6 } do
							local lx, lz = l.x - p.x, l.z - p.z
							local ax, az = l.x - lz * vise, l.z + lx * vise
							essayer("sol", { p.x, if p.pont then 14 else 7, p.z, ax, 15, az, 56 }, l.cle)
						end
					end
				end
			end
			-- en tournant autour, à hauteur de toit puis d'oiseau
			for k = 0, 17 do
				local a = k * math.pi / 9
				for _, e in { { 34, 17 }, { 80, 30 }, { 160, 60 }, { 260, 95 } } do
					local d = l.r + e[1]
					essayer(
						if e[2] > 40 then "haut" else "drone",
						{ l.x + math.sin(a) * d, e[2], l.z + math.cos(a) * d, l.x, 10, l.z, 58 },
						l.cle
					)
				end
			end
		end
	end
	table.sort(candidats, function(a, b)
		return if a.note == b.note then a.cadre[1] < b.cadre[1] else a.note > b.note
	end)

	local gardes = {}
	local function garder(filtre)
		for _, m in candidats do
			local libre = filtre(m)
			for _, g in gardes do
				local memeVue = (g.cadre[1] - m.cadre[1]) ^ 2 + (g.cadre[3] - m.cadre[3]) ^ 2 < 260 ^ 2
				libre = libre and g.lieu ~= m.lieu and not memeVue
			end
			if libre then
				table.insert(gardes, m)
				return true
			end
		end
		return false
	end
	-- Les personnages tiennent-ils debout, hors des arbres, entiers dans l'image, et au soleil si on
	-- y tient ?
	local places = options.places or {}
	local function posable(m, soleilla: boolean)
		if barre(m.cadre) or (soleilla and m.mesures.dos < -0.2) then
			return false
		end
		for k, p in places do
			local x, z, y = K.dehors(R, m.cadre, p[1], p[2] * options.cote)
			local plat = m.genre == "affiche"
				or (
					R.degagement(x, z) < 4
					and abs(y - R.hauteur(m.cadre[1], m.cadre[3])) < 3.5
					and math.atan2(y + 3 - m.mesures.y, p[1]) > m.mesures.bas -- une visée trop haute coupe les jambes
				)
			if not plat or (soleilla and k <= 2 and not o.auSoleil(x, z)) then
				return false
			end
		end
		return true
	end
	-- l'affiche : au soleil si possible, dans le cadre prévu par le mode, sinon au ras du sol
	for _, essai in
		{ { "affiche", 0.06, true }, { "affiche", 0.06, false }, { "sol", 0.12, true }, { "sol", 0.12, false } }
	do
		if
			garder(function(m)
				return m.genre == essai[1] and m.mesures.pres < essai[2] and posable(m, essai[3])
			end)
		then
			break
		end
	end
	if not options.ras then
		garder(function(m)
			return m.genre == "haut" and not barre(m.cadre)
		end)
	end
	garder(function(m)
		return m.genre ~= "haut" and not barre(m.cadre)
	end)
	for _ = #gardes + 1, 4 do
		local libre = garder(function(m)
			return not barre(m.cadre)
		end)
		if not libre then
			garder(function()
				return true
			end)
		end
	end
	return gardes, o
end

-- Direction du soleil à cette heure, comme dans apercu/rendre.mjs.
function K.soleil(l)
	local a = (l.heure - 6) / 12 * math.pi
	return { math.cos(a), max(0.16, math.sin(a)), 0.5 * (l.latitude or 20) / 40 + 0.15 }
end

return K
