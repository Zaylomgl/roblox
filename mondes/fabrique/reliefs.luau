--[[
	Reliefs de la fabrique. Chaque recette reçoit un tirage au sort `T`, la moitié de la taille du
	monde, et rend :
	  entete   lignes placées avant la définition (rivières, oasis…), ou nil
	  forme    le code de la fonction forme(x, z, N), voir moteur/Relief.luau
	  ravines  sillons creusés par l'eau sur les hauteurs, ou nil
	  falaises vires qui cassent les parois en gradins irréguliers, ou nil

	Le code est écrit en toutes lettres dans la définition du monde : elle se suffit à elle-même,
	et se retouche ensuite à la main comme les mondes écrits un par un.
]]

local F = {}

-- Morceaux de code communs à plusieurs reliefs, à placer comme une valeur : {VIRES}.
local MORCEAUX = {
	-- `tour` : hauteur d'une tour de roche au-dessus du sol
	VIRES = [[
	-- vires : des paliers où la verdure s'accroche, puis les cannelures creusées par la pluie
	local decale = N.bruit(x, z, 230, 57) * 40 + N.bruit(x, z, 40, 58) * 8
	tour += (N.marches(tour + decale, 44, 0.68) - decale - tour) * 0.62 * N.lisse(8, 40, tour)
	tour += (N.cretes(tx, tz, 70, 3, 59) - 0.5) * 24 * N.lisse(20, 70, tour)]],
}

-- Remplace {NOM} par sa valeur dans un morceau de code.
local function remplir(code: string, valeurs: { [string]: any }): string
	return (
		string.gsub(code, "{(%u[%u%d]*)}", function(cle)
			return tostring(assert(valeurs[cle] or MORCEAUX[cle], `valeur manquante : {cle}`))
		end)
	)
end
F.remplir = remplir

local function ecrirePoints(liste): string
	local r = {}
	for _, p in liste do
		table.insert(r, `\{ {math.round(p[1])}, {math.round(p[2])} }`)
	end
	return `\{ {table.concat(r, ", ")} }`
end

-- Ajoute un point entre deux autres, sur une courbe : une rivière n'a pas de coudes.
local function adoucir(liste)
	local r = {}
	for i = 1, #liste - 1 do
		local a, b, c, d = liste[math.max(1, i - 1)], liste[i], liste[i + 1], liste[math.min(#liste, i + 2)]
		table.insert(r, b)
		local m = {}
		for k = 1, 2 do
			m[k] = (9 * (b[k] + c[k]) - a[k] - d[k]) / 16
		end
		table.insert(r, m)
	end
	table.insert(r, liste[#liste])
	return r
end

-- Rivière qui traverse la carte en passant près du centre, dans une direction tirée au sort.
local function riviere(T, demi, ecart, meandre)
	local cap = T.entre(0, math.pi)
	local dx, dz = math.cos(cap), math.sin(cap)
	local liste, avant = {}, 0
	local n = 6
	for k = 0, n do
		local t = (k / n * 2 - 1) * demi * 1.15
		avant = avant * -0.3 + T.entre(-1, 1) * meandre
		table.insert(liste, { dx * t - dz * (ecart + avant), dz * t + dx * (ecart + avant) })
	end
	return `local RIVIERE = {ecrirePoints(adoucir(liste))}`
end

-- Centre du cirque de montagnes, décalé : d'un côté elles sont proches, de l'autre la vue porte loin.
local function centre(T, valeurs)
	local a, d = T.entre(0, math.pi * 2), T.entre(220, 480)
	valeurs.OX, valeurs.OZ = math.round(math.cos(a) * d / 10) * 10, math.round(math.sin(a) * d / 10) * 10
	return valeurs
end

local BORD = [[
	local bord = math.sqrt((x - {OX}) ^ 2 + (z - {OZ}) ^ 2) + 460 * N.collines(x, z, 900, 2, 3)]]

local R = {}

-- Un grand lac au pied de hautes montagnes, et la rivière qui s'en échappe.
function R.vallee(T, demi)
	local lx, lz = T.entier(-240, 240, 10), T.entier(-240, 240, 10)
	local cap = T.entre(0, math.pi * 2)
	local bras = { { lx, lz } }
	local x, z = lx, lz
	while math.max(math.abs(x), math.abs(z)) < demi * 1.1 do
		cap += T.entre(-0.7, 0.7)
		local pas = T.entre(430, 620)
		x, z = x + math.cos(cap) * pas, z + math.sin(cap) * pas
		table.insert(bras, { x, z })
	end
	return {
		entete = `local RIVIERE = {ecrirePoints(adoucir(bras))}`,
		ravines = { bas = 80, haut = 230, force = T.entier(70, 96), taille = T.entier(190, 240, 10) },
		falaises = { pas = T.entier(40, 48, 2), force = T.entier(60, 70, 5) / 100 },
		forme = remplir(
			[[
function(x, z, N)
	local tx, tz = N.tordre(x, z, {ONDE}, {TORD})
	local lac = math.sqrt((tx - {LX}) ^ 2 + ((tz - {LZ}) * {APLATI}) ^ 2) + 90 * N.collines(x, z, 380, 3, 3)
	local rx, rz = N.tordre(tx, tz, 230, 60, 6)
	local d = N.versLigne(rx, rz, RIVIERE)
	local vallee = N.lisse({RAYON} + 90, {RAYON} + {LARGE}, math.min(lac, d * 1.5 + {RAYON}))
	local mont = 80 + N.cretes(tx, tz, {CRETE}, 5) * {HAUT} + N.collines(x, z, 240, 4, 2) * 40
	local pied = 15 + N.collines(x, z, 230, 4, 1) * 17
	local h = pied + (mont - pied) * vallee ^ 1.4
	h += (-30 - h) * (1 - N.lisse({RAYON}, {RAYON} + 95, lac))
	return h + (-12 - h) * (1 - N.lisse(24, 58, d + 12 * N.bruit(x, z, 240, 6)))
end]],
			{
				ONDE = T.entier(480, 640, 20),
				TORD = T.entier(100, 150, 10),
				LX = lx,
				LZ = lz,
				APLATI = T.entier(80, 150, 5) / 100,
				RAYON = T.entier(250, 370, 10),
				LARGE = T.entier(860, 1080, 20),
				CRETE = T.entier(1100, 1450, 50),
				HAUT = T.entier(400, 520, 10),
			}
		),
	}
end

-- Collines douces, étangs et rivière lente ; les montagnes restent à l'horizon.
function R.collines(T, demi)
	return {
		entete = riviere(T, demi, T.entier(-240, 240, 10), 300),
		ravines = { bas = 150, haut = 280, force = T.entier(56, 76), taille = T.entier(180, 230, 10) },
		falaises = { pas = T.entier(36, 44, 2), force = T.entier(50, 60, 5) / 100 },
		forme = remplir(
			`function(x, z, N)\n{BORD}\n`
				.. [[
	local tx, tz = N.tordre(x, z, {ONDE}, 90)
	local rx, rz = N.tordre(tx, tz, 230, 60, 6)
	local d = N.versLigne(rx, rz, RIVIERE) + 14 * N.bruit(x, z, 260, 9)
	local h = 40 + N.collines(tx, tz, {TAILLE}, 4, 1) * {HAUT} + N.collines(x, z, 170, 3, 2) * 8
	h += N.lisse(0.12, 0.62, N.collines(tx, tz, 760, 2, 7)) * {BUTTE} -- hautes collines isolées
	h = 12 + (math.max(h, 10) - 12) * N.lisse(40, {BERGE}, d)
	h += N.lisse(1150, 1980, bord) * (30 + {MONT} * N.cretes(tx, tz, {CRETE}, 5, 4))
	h += (-14 - h) * N.lisse(0.4, 0.56, N.collines(x, z, {ETANG}, 2, 6)) -- étangs
	return h + (-12 - h) * (1 - N.lisse({LIT}, {LIT} + 34, d))
end]],
			centre(T, {
				ONDE = T.entier(420, 560, 20),
				TAILLE = T.entier(480, 640, 20),
				HAUT = T.entier(60, 80, 2),
				BUTTE = T.entier(80, 120, 10),
				BERGE = T.entier(320, 460, 20),
				MONT = T.entier(340, 460, 10),
				CRETE = T.entier(860, 1100, 20),
				ETANG = T.entier(480, 620, 20),
				LIT = T.entier(28, 50, 2),
			})
		),
	}
end

-- Versants en gradins, comme des rizières, de part et d'autre d'une rivière.
function R.terrasses(T, demi)
	return {
		entete = riviere(T, demi, T.entier(-200, 200, 10), 320),
		ravines = { bas = 210, haut = 330, force = T.entier(60, 80), taille = T.entier(190, 240, 10) },
		falaises = { pas = T.entier(38, 46, 2), force = T.entier(55, 65, 5) / 100 },
		forme = remplir(
			`function(x, z, N)\n{BORD}\n`
				.. [[
	local tx, tz = N.tordre(x, z, {ONDE}, 130)
	local rx, rz = N.tordre(tx, tz, 230, 60, 6)
	local d = N.versLigne(rx, rz, RIVIERE) + 16 * N.bruit(x, z, 260, 9)
	local loin = N.lisse(50, {LARGE}, d)
	local h = 11 + loin ^ 1.2 * ({HAUT} + 80 * N.collines(tx, tz, 700, 3, 1))
	h += N.collines(x, z, 260, 3, 2) * (4 + 18 * loin)
	local net = N.lisse(-0.35, 0.1, N.collines(x, z, 560, 2, 5)) * (1 - N.lisse(190, 250, h))
	h += (N.marches(h, {MARCHE}, 0.68) - h) * net
	h += N.lisse(1100, 1950, bord) * (20 + {MONT} * N.cretes(tx, tz, {CRETE}, 5, 4))
	return h + (-12 - h) * (1 - N.lisse({LIT}, {LIT} + 34, d))
end]],
			centre(T, {
				ONDE = T.entier(480, 600, 20),
				LARGE = T.entier(820, 1060, 20),
				HAUT = T.entier(150, 200, 10),
				MARCHE = T.entier(11, 15),
				MONT = T.entier(300, 400, 10),
				CRETE = T.entier(860, 1100, 20),
				LIT = T.entier(32, 56, 2),
			})
		),
	}
end

-- Plaine semée de grandes tables de roche en gradins.
function R.mesas(T, demi)
	return {
		entete = riviere(T, demi, T.entier(-240, 240, 10), 300),
		ravines = { bas = 90, haut = 200, force = T.entier(20, 28), taille = T.entier(110, 150, 10) },
		forme = remplir(
			`function(x, z, N)\n{BORD}\n`
				.. [[
	local tx, tz = N.tordre(x, z, {ONDE}, 110)
	tx, tz = N.tordre(tx, tz, 130, 24, 4)
	local rx, rz = N.tordre(tx, tz, 230, 60, 6)
	local d = N.versLigne(rx, rz, RIVIERE) + 14 * N.bruit(x, z, 260, 9)
	local tables = N.lisse({SEUIL}, {SEUIL} + 0.13, N.collines(tx, tz, {TAILLE}, 3, 5)) * N.lisse(150, 330, d)
	local loin = N.lisse(1200, 1900, bord)
	local fond = 18 + N.lisse(60, 560, d) * 34 + N.collines(x, z, 170, 3, 6) * 9
	local plateau = {HAUT} + N.collines(x, z, 900, 3, 1) * 90 + loin * 120
	local h = fond + (plateau - fond) * math.max(tables, loin * (0.35 + 0.5 * tables))
	local decale = N.bruit(x, z, 520, 57) * 34 -- corniches et talus d'éboulis, jamais à la même hauteur
	h = (N.gradins(h + decale, {MARCHE}) - decale) * 0.87 + h * 0.13 + N.collines(x, z, 60, 3, 8) * 5
	return h + (-14 - h) * (1 - N.lisse({LIT}, {LIT} + 36, d))
end]],
			centre(T, {
				ONDE = T.entier(400, 500, 20),
				TAILLE = T.entier(480, 620, 20),
				SEUIL = T.entier(12, 20) / 100,
				HAUT = T.entier(190, 240, 10),
				MARCHE = T.entier(42, 54, 2),
				LIT = T.entier(30, 50, 2),
			})
		),
	}
end

-- Mer de dunes : versant doux au vent, versant raide derrière la crête ; des oasis au creux.
function R.dunes(T)
	local cap = T.entre(0, math.pi)
	local oasis, tour = {}, T.entre(0, math.pi * 2)
	for k = 0, 2 do
		local a, d = tour + k * 2.09 + T.entre(-0.4, 0.4), T.entre(260, 760)
		table.insert(oasis, { math.cos(a) * d, math.sin(a) * d })
	end
	return {
		entete = `local OASIS = {ecrirePoints(oasis)}`,
		forme = remplir(
			`function(x, z, N)\n{BORD}\n`
				.. [[
	local tx, tz = N.tordre(x, z, 700, 190)
	local u, w = tx * {COS} + tz * {SIN}, tz * {COS} - tx * {SIN}
	local k = u / {LONG} + N.bruit(u, w, 620, 5) * 0.9
	local f = k - math.floor(k)
	local dune = if f < 0.64 then N.lisse(0, 0.64, f) else 1 - ((f - 0.64) / 0.36) ^ 0.85
	local ampleur = {HAUT} * (0.62 + 0.5 * N.collines(x, z, 760, 2, 1))
	local h = 24 + math.max(0, dune) * ampleur + N.collines(x, z, 300, 3, 2) * 8
	local roche = N.lisse(1200, 1900, bord)
	local decale = N.bruit(x, z, 520, 57) * 30
	h += roche * (N.gradins({MONT} * N.cretes(tx, tz, 900, 4, 4) + 30 + decale, 44) - decale - h * 0.4)
	local eau = math.huge
	for _, o in OASIS do
		eau = math.min(eau, math.sqrt((tx - o[1]) ^ 2 + (tz - o[2]) ^ 2))
	end
	eau += 70 * N.collines(x, z, 260, 2, 6)
	h = 13 + (h - 13) * N.lisse({CUVE}, {CUVE} + 330, eau)
	return h + (-16 - h) * (1 - N.lisse({CUVE} - 90, {CUVE} - 20, eau))
end]],
			centre(T, {
				COS = string.format("%.3f", math.cos(cap)),
				SIN = string.format("%.3f", math.sin(cap)),
				LONG = T.entier(400, 480, 10),
				HAUT = T.entier(92, 122, 2),
				MONT = T.entier(300, 400, 10),
				CUVE = T.entier(180, 230, 10),
			})
		),
	}
end

-- Tours de calcaire groupées en massifs, dans une plaine arrosée par une rivière.
function R.pitons(T, demi)
	return {
		entete = riviere(T, demi, T.entier(-200, 200, 10), 300),
		forme = remplir(
			`function(x, z, N)\n{BORD}\n`
				.. [[
	local tx, tz = N.tordre(x, z, 340, 60)
	local rx, rz = N.tordre(tx, tz, 230, 60, 6)
	local d = N.versLigne(rx, rz, RIVIERE) + 16 * N.bruit(x, z, 260, 9)
	local h = 14 + N.lisse(50, 760, d) * 34 + N.collines(x, z, 260, 4, 1) * 14
	-- une tour au plus par case ; elles se serrent par endroits et laissent des clairières
	local px, pz = N.tordre(tx, tz, 95, 30, 5)
	local tour, ci, cj = 0, px // {CASE}, pz // {CASE}
	for i = ci - 1, ci + 1 do
		for j = cj - 1, cj + 1 do
			local ax, az = (i + 0.1 + 0.8 * N.hasard(i, j, 52)) * {CASE}, (j + 0.1 + 0.8 * N.hasard(i, j, 53)) * {CASE}
			local massif = N.collines(ax, az, 700, 2, 6)
			if N.hasard(i, j, 51) < 0.24 + 1.5 * massif then
				local gros = {GROS} + 74 * N.hasard(i, j, 54) * N.lisse(-0.1, 0.35, massif)
				local cap = N.hasard(i, j, 56) * 3.14
				local u = (px - ax) * math.cos(cap) + (pz - az) * math.sin(cap)
				local w = (pz - az) * math.cos(cap) - (px - ax) * math.sin(cap)
				local e = math.sqrt(u * u + w * w * 2) / gros
				if e < 1.5 then
					local haut = ({HAUT} + 170 * N.hasard(i, j, 55)) * (1 - 0.2 * e * e)
					tour = math.max(tour, haut * (1 - N.lisse(0.5, 1, e)) + 22 * (1 - N.lisse(0.85, 1.5, e)))
				end
			end
		end
	end
{VIRES}
	h += tour * N.lisse(60, 130, d)
	h += N.lisse(1300, 2000, bord) * (20 + {MONT} * N.cretes(tx, tz, 900, 5, 4))
	return h + (-13 - h) * (1 - N.lisse({LIT}, {LIT} + 34, d))
end]],
			centre(T, {
				CASE = T.entier(170, 210, 10),
				GROS = T.entier(48, 60, 2),
				HAUT = T.entier(110, 150, 10),
				MONT = T.entier(240, 330, 10),
				LIT = T.entier(40, 66, 2),
			})
		),
	}
end

-- Une grande île découpée et ses sommets, une baie abritée, des îlots au large.
function R.ile(T)
	local a = T.entre(0, math.pi * 2)
	local pics = {}
	for k = 0, 2 do
		local b, d = a + k * T.entre(1.7, 2.4), T.entre(320, 720)
		table.insert(pics, {
			math.round(math.cos(b) * d / 10) * 10,
			math.round(math.sin(b) * d / 10) * 10,
			T.entier(430, 640, 10),
			if k == 0 then T.entier(340, 420, 10) else T.entier(180, 280, 10),
		})
	end
	local lignes = {}
	for _, p in pics do
		table.insert(lignes, `\t\{ {table.concat(p, ", ")} },`)
	end
	local b = a + math.pi + T.entre(-0.4, 0.4)
	local rayon = T.entier(940, 1080, 20)
	return {
		entete = `-- \{ x, z, rayon, hauteur }\nlocal PICS = \{\n{table.concat(lignes, "\n")}\n}`,
		ravines = { bas = 90, haut = 220, force = T.entier(56, 76), taille = T.entier(170, 220, 10) },
		falaises = { pas = T.entier(34, 42, 2), force = T.entier(55, 65, 5) / 100 },
		forme = remplir(
			[[
function(x, z, N)
	local tx, tz = N.tordre(x, z, {ONDE}, 170)
	local d = math.sqrt(tx * tx + (tz * {APLATI}) ^ 2) + 420 * N.collines(x, z, 720, 4, 3)
	local ile = 1 - N.lisse({RAYON}, {RAYON} + 460, d)
	local h = -50 + ile * 74 + N.collines(x, z, 270, 4, 1) * 14 * ile
	for _, p in PICS do
		local e = math.sqrt((tx - p[1]) ^ 2 + (tz - p[2]) ^ 2) / p[3]
		if e < 1 then
			h += p[4] * ile * (1 - e) ^ 1.5 * (0.62 + 0.75 * N.cretes(tx, tz, 620, 4, 4))
		end
	end
	h += math.max(0, N.collines(x, z, 380, 3, 6) - 0.34) * 210 * (1 - ile) -- îlots
	local baie = math.sqrt((tx - {BX}) ^ 2 + (tz - {BZ}) ^ 2) + 80 * N.collines(x, z, 300, 3, 7)
	return h + (-24 - h) * (1 - N.lisse({BAIE}, {BAIE} + 170, baie))
end]],
			{
				ONDE = T.entier(480, 620, 20),
				APLATI = T.entier(80, 125, 5) / 100,
				RAYON = rayon,
				BX = math.round(math.cos(b) * rayon * 0.082) * 10,
				BZ = math.round(math.sin(b) * rayon * 0.082) * 10,
				BAIE = T.entier(240, 340, 10),
			}
		),
	}
end

-- La mer d'un côté, plages et falaises, puis des hauteurs de plus en plus fortes.
function R.cote(T)
	local cap = T.entre(0, math.pi * 2)
	local retrait = T.entier(320, 460, 20)
	return {
		ravines = { bas = 110, haut = 250, force = T.entier(60, 84), taille = T.entier(180, 230, 10) },
		falaises = { pas = T.entier(38, 46, 2), force = T.entier(60, 70, 5) / 100 },
		forme = remplir(
			[[
function(x, z, N)
	local tx, tz = N.tordre(x, z, {ONDE}, 170)
	local s = tx * {COS} + tz * {SIN} + {RETRAIT} + 420 * N.collines(x, z, 820, 4, 3) -- distance au rivage
	local h = -44 + 56 * N.lisse(-300, 70, s) + N.collines(x, z, 250, 4, 1) * (5 + 13 * N.lisse(60, 600, s))
	h += N.lisse(12, 60, s) * {FALAISE} * N.lisse(-0.05, 0.22, N.collines(x, z, 640, 2, 5)) -- falaises
	h += N.lisse(120, 1250, s) * (34 + 40 * N.collines(tx, tz, 520, 3, 2))
	h += N.lisse(700, 2100, s) * (30 + {MONT} * N.cretes(tx, tz, {CRETE}, 5, 4))
	h += math.max(0, N.collines(x, z, 420, 3, 6) - 0.32) * 220 * (1 - N.lisse(-420, -160, s)) -- îlots
	local crique = math.sqrt((tx - {BX}) ^ 2 + (tz - {BZ}) ^ 2) + 60 * N.collines(x, z, 260, 3, 7)
	return h + (-18 - h) * (1 - N.lisse({CRIQUE}, {CRIQUE} + 130, crique))
end]],
			{
				ONDE = T.entier(560, 700, 20),
				COS = string.format("%.3f", math.cos(cap)),
				SIN = string.format("%.3f", math.sin(cap)),
				RETRAIT = retrait,
				FALAISE = T.entier(34, 52, 2),
				MONT = T.entier(440, 560, 10),
				CRETE = T.entier(1000, 1300, 20),
				BX = math.round(-math.cos(cap) * retrait / 10) * 10,
				BZ = math.round(-math.sin(cap) * retrait / 10) * 10,
				CRIQUE = T.entier(150, 230, 10),
			}
		),
	}
end

-- Petite forêt fermée par des hauteurs, avec un lac : pour survivre autour d'un feu.
function R.clairiere(T)
	local a, d = T.entre(0, math.pi * 2), T.entre(380, 520)
	return {
		ravines = { bas = 60, haut = 160, force = T.entier(38, 50), taille = T.entier(150, 190, 10) },
		falaises = { pas = T.entier(28, 34, 2), force = T.entier(50, 60, 5) / 100 },
		forme = remplir(
			[[
function(x, z, N)
	local tx, tz = N.tordre(x, z, {ONDE}, 80)
	local d = math.sqrt(x * x + z * z)
	local h = 26 + N.collines(tx, tz, {TAILLE}, 5, 1) * {HAUT}
	h += N.cretes(tx, tz, 420, 4, 2) * {DOS} * N.lisse(160, 420, d)
	h += N.lisse(780, 1000, d) * (70 + {MONT} * N.cretes(x, z, 300, 4, 5))
	h = math.max(h, 7)
	local lac = math.sqrt((tx - {LX}) ^ 2 + ((tz - {LZ}) * {APLATI}) ^ 2) + 40 * N.collines(x, z, 180, 2, 6)
	return h + (-18 - h) * (1 - N.lisse({RAYON}, {RAYON} + 120, lac))
end]],
			{
				ONDE = T.entier(280, 380, 20),
				TAILLE = T.entier(260, 340, 20),
				HAUT = T.entier(20, 30, 2),
				DOS = T.entier(28, 46, 2),
				MONT = T.entier(130, 190, 10),
				LX = math.round(math.cos(a) * d / 10) * 10,
				LZ = math.round(math.sin(a) * d / 10) * 10,
				APLATI = T.entier(80, 130, 5) / 100,
				RAYON = T.entier(100, 160, 10),
			}
		),
	}
end

F.recettes = R

--------------------------------------------------------------------------------
-- Course aux œufs (2048 studs)
--------------------------------------------------------------------------------

local VERSANTS = {
	collines = [[
	h += cote * ({MUR} + {MUR2} * N.collines(tx, tz, 240, 4, 3))]],
	marches = [[
	h += cote * ({MUR} + 24 + {MUR2} * N.collines(tx, tz, 260, 3, 3))
	local decale = N.bruit(x, z, 420, 57) * 24
	h += (N.gradins(h + decale, {MARCHE}) - decale - h) * 0.87 * cote]],
	-- des tours de roche de chaque côté, jamais sur la course
	piliers = [[
	h += cote * (14 + 44 * N.collines(tx, tz, 240, 4, 3))
	local px, pz = N.tordre(x, z, 90, 24, 5)
	local tour, ci, cj = 0, px // {CASE}, pz // {CASE}
	for i = ci - 1, ci + 1 do
		for j = cj - 1, cj + 1 do
			local ax, az = (i + 0.15 + 0.7 * N.hasard(i, j, 52)) * {CASE}, (j + 0.15 + 0.7 * N.hasard(i, j, 53)) * {CASE}
			local gros = 38 + 30 * N.hasard(i, j, 54)
			if math.abs(ax - AXE(az)) > gros + 74 and az < 470 and N.hasard(i, j, 51) < {PLEIN} then
				local d = math.sqrt((px - ax) ^ 2 + (pz - az) ^ 2) / gros
				local haut = (70 + {TOUR} * N.hasard(i, j, 55)) * (1 - 0.2 * d * d)
				tour = math.max(tour, haut * (1 - N.lisse(0.55, 1, d)) + 18 * (1 - N.lisse(0.9, 1.5, d)))
			end
		end
	end
{VIRES}]],
}
local BOUTS = {
	cone = "{HAUT} * math.max(0, 1 - v / {LARGE}) ^ 1.45",
	pic = "{HAUT} * 1.2 * math.max(0, 1 - v / {LARGE}) ^ 1.15 * (0.34 + 0.95 * N.cretes(tx, tz, 460, 4, 5))",
	["table"] = "{HAUT} * 0.8 * (1 - N.lisse(150, 205, v + 50 * N.collines(x, z, 220, 3, 5)))",
	aiguilles = nil, -- écrites une par une, voir plus bas
}

--[[
	Un couloir en S, du camp au bord de l'eau jusqu'à un grand relief qu'on voit dès le départ.
	  versants  collines, marches ou piliers
	  bout      cone, pic, table ou aiguilles
	  mer       vrai : la mer borde la course d'un côté ; sinon, un étang en chemin
	Rend aussi axe(z), le milieu de la course, pour y poser les nids.
]]
function F.course(T, versants: string, bout: string, mer: boolean)
	local a, p, f = T.signe() * T.entier(60, 125, 5), T.entier(200, 290, 10), T.entier(0, 62) / 10
	local function axe(z: number): number
		return a * math.sin(z / p + f) * math.clamp((520 - z) / 240, 0, 1)
	end
	local fond = math.round(axe(-900) / 10) * 10
	local cote = T.signe()
	local bz = T.entier(-290, -230, 10)
	local entete = `-- Milieu de la course : droit devant le camp, puis en S\n`
		.. `local function AXE(z: number): number\n`
		.. `\treturn {a} * math.sin(z / {p} + {f}) * math.clamp((520 - z) / 240, 0, 1)\nend`
	local dernier = `	h += {BOUTS[bout] or "0"}`
	if bout == "aiguilles" then
		local lignes = {}
		for k = 0, 6 do
			local b = math.pi * (1.02 + k * 0.327) + T.entre(-0.08, 0.08)
			local d = T.entre(150, 230)
			table.insert(
				lignes,
				`\t\{ {math.round(fond + math.cos(b) * d)}, {math.round(-850 + math.sin(b) * d * 0.6)}, {T.entier(
					46,
					74,
					2
				)}, {T.entier(170, 330, 10)} },`
			)
		end
		entete ..= `\n-- \{ x, z, rayon, hauteur }\nlocal AIGUILLES = \{\n{table.concat(lignes, "\n")}\n}`
		dernier = [[
	local ax, az = N.tordre(x, z, 80, 20, 5)
	local aiguille = 0
	for _, p in AIGUILLES do
		local d = math.sqrt((ax - p[1]) ^ 2 + (az - p[2]) ^ 2) / p[3]
		aiguille = math.max(aiguille, p[4] * (1 - 0.16 * d * d) * (1 - N.lisse(0.6, 1.02, d)))
	end
	h += aiguille]]
	end
	return {
		axe = axe,
		entete = entete,
		ravines = if versants == "collines"
			then { bas = 70, haut = 170, force = T.entier(28, 40), taille = T.entier(130, 170, 10) }
			else nil,
		falaises = if versants == "collines" then { pas = T.entier(30, 38, 2), force = 0.55 } else nil,
		forme = remplir(
			[[
function(x, z, N)
	local tx, tz = N.tordre(x, z, 360, 56)
	local e = x - AXE(z) + 24 * N.bruit(x, z, 150, 2)
	local cote = N.lisse(84, 330, math.abs(e)) * N.lisse(590, 330, z)
	local h = 14 + N.lisse(420, -700, z) * {MONTE} + N.collines(x, z, 210, 3, 1) * 9
]]
				.. VERSANTS[versants]
				.. "\n"
				.. (if mer
					then "	h += (-40 - h) * N.lisse(118, 270, e * {COTE} + 60 * N.collines(x, z, 260, 3, 6)) * N.lisse(-820, -560, z)\n"
					else "	h += (-12 - h) * (1 - N.lisse(64, 108, math.sqrt((x - {EX}) ^ 2 + ((z - {EZ}) * 0.7) ^ 2) + 26 * N.bruit(x, z, 90, 6)))\n")
				-- une butte à gravir près du quatrième nid : le sommet du monde, avec vue sur toute la course
				.. "	h = math.max(h, {BH} - 0.56 * math.sqrt((x - {BX}) ^ 2 + (z - {BZ}) ^ 2 + 500))\n"
				.. "	local bord = math.max(math.abs(tx) * {ETROIT}, math.abs(tz)) + 60 * N.collines(x, z, 330, 3, 7)\n"
				.. "	h += (-38 - h) * N.lisse(720, 940, bord)\n"
				.. (if versants == "piliers" then "	h += tour * (1 - N.lisse(880, 960, bord))\n" else "")
				.. (if BOUTS[bout] then "	local v = math.sqrt((x - {FX}) ^ 2 * 0.8 + (z + 905) ^ 2)\n" else "")
				.. dernier
				.. "\n	return h\nend",
			{
				MONTE = T.entier(26, 54, 2),
				MUR = T.entier(44, 74, 2),
				MUR2 = T.entier(76, 112, 2),
				MARCHE = T.entier(28, 38, 2),
				CASE = T.entier(150, 180, 10),
				PLEIN = T.entier(66, 86, 2) / 100,
				TOUR = T.entier(110, 170, 10),
				COTE = cote,
				EX = math.round(axe(-10) / 10) * 10 + cote * 170,
				EZ = T.entier(-40, 20, 10),
				ETROIT = T.entier(108, 126, 2) / 100,
				BX = math.round(axe(bz) / 10) * 10 - cote * T.entier(150, 180, 10),
				BZ = bz,
				BH = T.entier(116, 134, 2),
				FX = fond,
				HAUT = T.entier(270, 340, 10),
				LARGE = T.entier(430, 500, 10),
			}
		),
	}
end

--------------------------------------------------------------------------------
-- Archipel de pêche (2560 studs)
--------------------------------------------------------------------------------

--[[
	Cinq îles en couronne autour d'un lagon ; l'île 1 est celle du port.
	  style  large (la mer partout), lac (des montagnes tout autour) ou piliers (tours de roche dans l'eau)
	Rend aussi iles[k] = { x, z, rayon, hauteur }, dans l'ordre des eaux, et tour, l'ordre du circuit.
]]
function F.archipel(T, style: string)
	local ordre = { 1, 2, 4, 5, 3 } -- les eaux difficiles sont les plus loin du port
	local a0, sens = T.entre(0, math.pi * 2), T.signe()
	local iles = {}
	for n, k in ordre do
		local a = a0 + sens * ((n - 1) * math.pi * 0.4 + T.entre(-0.1, 0.1))
		local d = T.entre(490, 590)
		iles[k] = {
			math.round(math.cos(a) * d),
			math.round(math.sin(a) * d),
			if k == 1 then T.entier(305, 335, 5) else T.entier(238, 285, 5),
			if k == 1 then T.entier(26, 44, 2) else T.entier(44, 120, 4),
		}
	end
	local circuit, lignes = {}, {}
	for n, k in ordre do
		local i, j = iles[k], iles[ordre[n % 5 + 1]]
		table.insert(circuit, k)
		table.insert(circuit, { math.round((i[1] + j[1]) / 2 * 1.08), math.round((i[2] + j[2]) / 2 * 1.08) })
	end
	for k, i in iles do
		lignes[k] = `\t\{ {table.concat(i, ", ")} },`
	end
	local entete = `-- \{ x, z, rayon, hauteur }, dans l'ordre des eaux de pêche\nlocal ILES = \{\n{table.concat(
		lignes,
		"\n"
	)}\n}\n` .. "-- L'île la plus proche, et la distance à son rivage (1 = au bord)\n" .. "local function PROCHE(x: number, z: number): (number, number)\n" .. "\tlocal mieux, ile = math.huge, 1\n" .. "\tfor k, i in ILES do\n" .. "\t\tlocal d = math.sqrt((x - i[1]) ^ 2 + (z - i[2]) ^ 2) / i[3]\n" .. "\t\tif d < mieux then\n\t\t\tmieux, ile = d, k\n\t\tend\n\tend\n" .. "\treturn ile, mieux\nend"
	if style == "piliers" then
		local points = {}
		for _, p in circuit do
			table.insert(points, if type(p) == "number" then { iles[p][1], iles[p][2] } else p)
		end
		table.insert(points, points[1])
		entete ..= `\n-- Le circuit des ponts : aucune tour de roche ne pousse dessus\nlocal CIRCUIT = {ecrirePoints(
			points
		)}`
	end
	return {
		iles = iles,
		circuit = circuit,
		entete = entete,
		forme = remplir([[
function(x, z, N)
	local tx, tz = N.tordre(x, z, 260, 80)
	tx, tz = N.tordre(tx, tz, 90, 16, 4)
	local h = -46 + N.collines(x, z, 300, 3, 1) * 12
	for k, i in ILES do
		local d = math.sqrt((tx - i[1]) ^ 2 + (tz - i[2]) ^ 2) / i[3]
		local ile = 1 - N.lisse(0.35, 1.15, d)
		-- la colline se dresse côté large : le village regarde le lagon
		local c = math.sqrt((tx - i[1] * 1.2) ^ 2 + (tz - i[2] * 1.2) ^ 2) / i[3]
		local haut = i[4] * (0.5 + 0.7 * N.lisse(-0.2, 0.5, N.collines(x, z, 150, 4, 5 + k)))
		h = math.max(h, -46 + ile * 58 + N.lisse(0.72, 0.06, c) * ile * haut * 1.2)
	end
]] .. (if style == "lac"
			then [[
	local loin = math.sqrt(x * x + z * z) + 90 * N.collines(x, z, 420, 3, 8)
	h = math.max(h, -46 + N.lisse(900, 1200, loin) * (70 + {MONT} * N.cretes(tx, tz, 520, 5, 4)))
]]
			elseif style == "piliers" then [[
	local px, pz = N.tordre(x, z, 90, 24, 6)
	local tour, ci, cj = 0, px // {CASE}, pz // {CASE}
	for i = ci - 1, ci + 1 do
		for j = cj - 1, cj + 1 do
			local ax, az = (i + 0.15 + 0.7 * N.hasard(i, j, 52)) * {CASE}, (j + 0.15 + 0.7 * N.hasard(i, j, 53)) * {CASE}
			local gros = 30 + 38 * N.hasard(i, j, 54)
			if N.hasard(i, j, 51) < {PLEIN} and N.versLigne(ax, az, CIRCUIT) > gros + 66 then
				local d = math.sqrt((px - ax) ^ 2 + (pz - az) ^ 2) / gros
				tour = math.max(tour, (70 + {TOUR} * N.hasard(i, j, 55)) * (1 - 0.2 * d * d) * (1 - N.lisse(0.62, 1, d)))
			end
		end
	end
{VIRES}
	h = if tour > 1 then math.max(h, -8) + tour else h
]]
			else "") .. [[
	return h
end]], {
			MONT = T.entier(320, 430, 10),
			CASE = T.entier(170, 200, 10),
			PLEIN = T.entier(40, 56, 2) / 100,
			TOUR = T.entier(90, 150, 10),
		}),
	}
end

--------------------------------------------------------------------------------
-- Carrière (2048 studs)
--------------------------------------------------------------------------------

local COURONNES = {
	pics = "	h += loin * (60 + {MONT} * N.cretes(tx, tz, 480, 5, 4))",
	tables = [[
	local decale = N.bruit(x, z, 420, 57) * 30
	h += loin * (N.gradins(math.max(24, {MONT} * (0.52 + 0.9 * N.collines(tx, tz, 380, 3, 4))) + decale, 58) - decale)]],
	dunes = "	h += loin * (30 + {MONT} * 0.5 * N.cretes(tx, tz, 460, 2, 4))",
	piliers = [[
	h += loin * (30 + 44 * N.collines(tx, tz, 240, 4, 3))
	local px, pz = N.tordre(x, z, 90, 24, 5)
	local tour, ci, cj = 0, px // {CASE}, pz // {CASE}
	for i = ci - 1, ci + 1 do
		for j = cj - 1, cj + 1 do
			local ax, az = (i + 0.15 + 0.7 * N.hasard(i, j, 52)) * {CASE}, (j + 0.15 + 0.7 * N.hasard(i, j, 53)) * {CASE}
			local gros = 40 + 32 * N.hasard(i, j, 54)
			if ax * ax + az * az > 710 ^ 2 and N.hasard(i, j, 51) < {PLEIN} then
				local t = math.sqrt((px - ax) ^ 2 + (pz - az) ^ 2) / gros
				tour = math.max(tour, (90 + {TOUR} * N.hasard(i, j, 55)) * (1 - 0.2 * t * t) * (1 - N.lisse(0.55, 1, t)))
			end
		end
	end
{VIRES}
	h += tour]],
}

--[[
	Une fosse en gradins, le bourg sur le plateau, des montagnes autour.
	  style    ce qui entoure la fosse (COURONNES)
	  couches  matériaux des gradins, du fond vers le haut : la roche a des rayures de couleur
	  fond     lave ou lac ; dans un lac, le dernier filon est sur une île
	Rend aussi filons (cinq { x, z }, du bord au fond), bourg et chemin (la descente en spirale).
]]
function F.carriere(T, style: string, couches, fond: string)
	local a0, sens = T.entre(0, math.pi * 2), T.signe()
	local ux, uz = math.cos(a0), math.sin(a0)
	local cx, cz = math.round(-180 * ux), math.round(-180 * uz)
	local rayon, marche = T.entier(450, 500, 10), T.entier(26, 34, 2)
	-- `deg` compté depuis la direction du bourg, `k` en part du rayon de la fosse
	local function point(deg, k)
		local a = a0 + sens * math.rad(deg)
		return { math.round(cx + math.cos(a) * k * rayon), math.round(cz + math.sin(a) * k * rayon) }
	end
	local d = T.entre(-6, 6)
	local filons = {
		point(24 + d, 1.03),
		point(92 + d, 0.75 + T.entre(-0.02, 0.02)),
		point(172 + d, 0.61 + T.entre(-0.02, 0.02)),
		point(258 + d, 0.48),
		{ cx, cz },
	}
	local noms = {}
	for k, c in couches do
		noms[k] = `"{c}"`
	end
	return {
		filons = filons,
		bourg = { math.round(520 * ux), math.round(520 * uz) },
		plateau = marche * 5 + 12,
		chemin = {
			point(12, 1.24),
			filons[1],
			point(56 + d, 0.86),
			filons[2],
			point(130 + d, 0.68),
			filons[3],
			point(216 + d, 0.6),
			filons[4],
			point(298 + d, 0.4),
			point(337 + d, 0.32),
			filons[5],
		},
		entete = `-- Milieu de la fosse, et couches de roche de ses gradins, de bas en haut\n`
			.. `local FX, FZ = {cx}, {cz}\nlocal COUCHES = \{ {table.concat(noms, ", ")} }`,
		ravines = if style == "pics"
			then { bas = 60, haut = 180, force = T.entier(52, 72, 2), taille = T.entier(170, 210, 10) }
			else nil,
		falaises = if style == "pics" then { pas = T.entier(34, 42, 2), force = 0.65 } else nil,
		forme = remplir([[
function(x, z, N)
	local tx, tz = N.tordre(x, z, 260, 46)
	local d = math.sqrt((tx - FX) ^ 2 + (tz - FZ) ^ 2)
	local h = {PLATEAU} + N.collines(x, z, 260, 4, 1) * 14
	h -= N.marches((1 - N.lisse(70, {RAYON}, d)) * {CREUX}, {MARCHE}, 0.72)
	h += ({FOND} - h) * (1 - N.lisse(88, 150, d))
	local loin = N.lisse(620, 900, math.sqrt((x + FX * 0.33) ^ 2 + (z + FZ * 0.33) ^ 2))
]] .. COURONNES[style] .. "\n	return h\nend", {
			PLATEAU = marche * 5 + 12,
			RAYON = rayon,
			CREUX = marche * 5,
			MARCHE = marche,
			FOND = if fond == "lac" then -24 else 9,
			MONT = T.entier(280, 370, 10),
			CASE = T.entier(150, 180, 10),
			PLEIN = T.entier(60, 80, 2) / 100,
			TOUR = T.entier(130, 200, 10),
		}),
	}
end

--------------------------------------------------------------------------------
-- Îles volantes
--------------------------------------------------------------------------------

--[[
	Rochers suspendus dans le ciel, coiffés d'herbe et d'un arbre : des volumes posés sur le relief.
	`n` îles entre r1 et r2 studs du centre, à plus de `ecart` des lieux donnés.
]]
function F.volantes(T, n: number, r1: number, r2: number, matieres, lieux)
	local liste, poses = {}, {}
	for _ = 1, n * 8 do
		if #poses >= n then
			break
		end
		local a, d = T.entre(0, math.pi * 2), T.entre(r1, r2)
		local x, z = math.round(math.cos(a) * d), math.round(math.sin(a) * d)
		local r, y = T.entier(30, 58, 2), T.entier(180, 270, 5)
		local libre = true
		for _, l in lieux do
			libre = libre and (l.x - x) ^ 2 + (l.z - z) ^ 2 > (l.r + r + 40) ^ 2
		end
		for _, p in poses do
			libre = libre and (p[1] - x) ^ 2 + (p[2] - z) ^ 2 > 240 ^ 2
		end
		if libre then
			table.insert(poses, { x, z })
			local fond = math.round(r * T.entre(1.1, 1.6))
			local function poser(v)
				table.insert(liste, v)
			end
			poser({
				genre = "cone",
				x = x,
				y = y - fond,
				z = z,
				rx = 5,
				r2 = r,
				ry = fond,
				courbe = 0.62,
				rugueux = 6,
				grain = 19,
				matiere = matieres.roche,
			})
			poser({
				genre = "ellipsoide",
				x = x,
				y = y,
				z = z,
				rx = r + 3,
				ry = 9,
				rugueux = 2,
				grain = 15,
				matiere = matieres.herbe,
			})
			for k = 1, 2 do -- arbres ronds, taillés dans le Terrain
				local b, e = T.entre(0, math.pi * 2), T.entre(0.15, 0.55) * r
				local ax, az = math.round(x + math.cos(b) * e), math.round(z + math.sin(b) * e)
				local haut = T.entier(16, 26)
				poser({
					genre = "tube",
					x = ax,
					y = y + 4,
					z = az,
					x2 = ax + 1,
					y2 = y + haut,
					z2 = az,
					rx = 2.6,
					r2 = 2,
					matiere = matieres.tronc,
				})
				poser({
					genre = "ellipsoide",
					x = ax,
					y = y + haut + 5,
					z = az,
					rx = T.entier(9, 13),
					ry = 9,
					rugueux = 3,
					grain = 8,
					matiere = if k == 1 then matieres.feuille else matieres.feuille2 or matieres.feuille,
				})
			end
		end
	end
	return liste
end

return F
