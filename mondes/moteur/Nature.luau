--!native
--!optimize 2
--[[
	Fabrique de nature : dessine des textures (aiguilles, feuilles, palmes, écorces, roche,
	herbes) et des modèles 3D (arbres, rochers, fougères) à partir d'une graine.

	Module PUR (aucun service Roblox), comme Relief : le jeu en fait des MeshPart
	(moteur/Foret.client.luau) et l'aperçu dessine exactement les mêmes modèles.

	Texture : { cote, couleur = buffer RVBA, normale = buffer RVBA ou nil }.
	Maillage : { p, n, u, c, t, texture } — tableaux plats : positions (3), normales (3),
	coordonnées de texture (2), clarté (1) par sommet, puis triangles (3 indices, base 1).

	Chaque arbre existe en trois niveaux de détail : 1 (tout près), 2 (moyen), 3 (au loin).
]]

local Nature = {}

local floor, min, max, abs, sqrt = math.floor, math.min, math.max, math.abs, math.sqrt
local sin, cos, pi, clamp = math.sin, math.cos, math.pi, math.clamp

-- Le jeu y met une fonction qui rend la main au moteur quand une image est trop longue.
Nature.souffler = function() end

--------------------------------------------------------------------------------
-- Hasard et bruit qui se répète (textures sans couture)
--------------------------------------------------------------------------------

local function suite(graine: number)
	local etat = (graine * 7919 + 101) % 2147483647
	return function(a: number?, b: number?)
		etat = (etat * 48271 + 11) % 2147483647
		local v = etat / 2147483647
		return if a then a + (b :: number - a) * v else v
	end
end
Nature.suite = suite

local function grain(i, j, g)
	local v = sin(i * 127.1 + j * 311.7 + g * 74.7) * 43758.5453
	return v - floor(v)
end

-- Bruit de valeurs 0..1, périodique : (x + px, y) et (x, y + py) donnent la même valeur.
local function bruitP(x, y, px, py, g)
	local i, j = floor(x), floor(y)
	local fx, fy = x - i, y - j
	fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
	local i1, j1 = (i + 1) % px, (j + 1) % py
	i, j = i % px, j % py
	local a, b = grain(i, j, g), grain(i1, j, g)
	local c, d = grain(i, j1, g), grain(i1, j1, g)
	return a + (b - a) * fx + (c - a) * fy + (a - b - c + d) * fx * fy
end

local function fractal(x, y, px, py, octaves, g)
	local total, ampleur, somme = 0, 1, 0
	for o = 1, octaves do
		total += bruitP(x, y, px, py, g + o * 7) * ampleur
		somme += ampleur
		x, y, px, py, ampleur = x * 2, y * 2, px * 2, py * 2, ampleur * 0.55
	end
	return total / somme
end

--------------------------------------------------------------------------------
-- Toile : dessin de traits et de feuilles avec transparence
--------------------------------------------------------------------------------

local function toile(cote: number, fond)
	local b = buffer.create(cote * cote * 4)
	local mot = fond[1] + fond[2] * 256 + fond[3] * 65536
	for k = 0, cote * cote - 1 do
		buffer.writeu32(b, k * 4, mot)
	end
	return { cote = cote, b = b }
end

local function poser(b, q, r, v, l, a)
	if a >= 0.995 then
		buffer.writeu8(b, q, clamp(r, 0, 255))
		buffer.writeu8(b, q + 1, clamp(v, 0, 255))
		buffer.writeu8(b, q + 2, clamp(l, 0, 255))
		buffer.writeu8(b, q + 3, 255)
	elseif a > 0.01 then
		buffer.writeu8(b, q, clamp(buffer.readu8(b, q) * (1 - a) + r * a, 0, 255))
		buffer.writeu8(b, q + 1, clamp(buffer.readu8(b, q + 1) * (1 - a) + v * a, 0, 255))
		buffer.writeu8(b, q + 2, clamp(buffer.readu8(b, q + 2) * (1 - a) + l * a, 0, 255))
		local avant = buffer.readu8(b, q + 3) / 255
		buffer.writeu8(b, q + 3, clamp((avant + a * (1 - avant)) * 255, 0, 255))
	end
end

-- Trait effilé ; `z` = { x1, y1, x2, y2 } limite le dessin à une zone de la toile.
local function trait(c, z, x1, y1, x2, y2, e1, e2, r, v, l)
	local e = max(e1, e2) + 1
	local ax, bx = max(z[1], floor(min(x1, x2) - e)), min(z[3] - 1, math.ceil(max(x1, x2) + e))
	local ay, by = max(z[2], floor(min(y1, y2) - e)), min(z[4] - 1, math.ceil(max(y1, y2) + e))
	local dx, dy = x2 - x1, y2 - y1
	local long2 = max(1e-6, dx * dx + dy * dy)
	for y = ay, by do
		for x = ax, bx do
			local t = clamp(((x - x1) * dx + (y - y1) * dy) / long2, 0, 1)
			local ex, ey = x - x1 - dx * t, y - y1 - dy * t
			local d = sqrt(ex * ex + ey * ey) - (e1 + (e2 - e1) * t)
			if d < 0.5 then
				local cote = (ex * dy - ey * dx) / sqrt(long2) / max(0.5, e1) -- un bord plus clair que l'autre
				local k = 1 + clamp(cote, -1, 1) * 0.18
				poser(c.b, (y * c.cote + x) * 4, r * k, v * k, l * k, clamp(0.5 - d, 0, 1))
			end
		end
	end
end

-- Contour des feuilles : demi-largeur (0..1) selon l'avancement t (0 = tige, 1 = pointe).
local FORMES = {
	ovale = function(t)
		return sin(pi * t ^ 0.8) ^ 0.9
	end,
	lance = function(t)
		return sin(pi * t ^ 0.6) ^ 1.1
	end,
	dent = function(t) -- bouleau : large près de la tige, bord dentelé
		return sin(pi * t ^ 0.62) * (0.86 + 0.14 * abs(((t * 9) % 1) * 2 - 1))
	end,
	lobe = function(t) -- érable, chêne : trois paires de lobes pointus
		local l = abs(((t * 2.9 + 0.12) % 1) * 2 - 1)
		return sin(pi * t ^ 0.72) ^ 0.7 * (0.38 + 0.72 * l ^ 0.8)
	end,
}

local function feuille(c, z, x0, y0, angle, long, large, forme, r, v, l)
	local f = FORMES[forme]
	local dx, dy = cos(angle), sin(angle)
	local xm, ym = x0 + dx * long / 2, y0 + dy * long / 2
	local e = sqrt(long * long / 4 + large * large) + 1
	local ax, bx = max(z[1], floor(xm - e)), min(z[3] - 1, math.ceil(xm + e))
	local ay, by = max(z[2], floor(ym - e)), min(z[4] - 1, math.ceil(ym + e))
	for y = ay, by do
		for x = ax, bx do
			local px, py = x - x0, y - y0
			local t = (px * dx + py * dy) / long
			if t > 0 and t < 1 then
				local w = -px * dy + py * dx
				local bord = f(t) * large - abs(w)
				if bord > -0.6 then
					local k = if w > 0 then 1.1 else 0.86 -- pli central
					local veine = ((t * 7 + abs(w) / large * 1.6) % 1)
					k *= 0.94 + 0.1 * (if veine < 0.2 then 1.6 else 0.8)
					if abs(w) < 0.045 * large + 0.35 then
						k = 1.3
					end
					k *= 0.84 + 0.24 * t + min(0, bord - 1.2) * 0.1
					poser(c.b, (y * c.cote + x) * 4, r * k, v * k, l * k, clamp(bord + 0.6, 0, 1))
				end
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Textures de feuillage. Deux rameaux côte à côte (zones 1 et 2), une bande d'écorce
-- en bas pour les branches des arbres lointains.
--------------------------------------------------------------------------------

local HAUT = 0.86 -- part de la hauteur occupée par les rameaux
Nature.ZONES = { { 0.004, 0.004, 0.496, HAUT }, { 0.504, 0.004, 0.996, HAUT } }
local ECORCE = { 0.02, 0.9, 0.98, 0.985 }

local function bandeEcorce(c, couleur, h)
	local n = c.cote
	for y = floor(n * 0.88), n - 1 do
		for x = 0, n - 1 do
			local k = 0.7 + 0.6 * bruitP(x / n * 64, y / 9, 64, 64, 3) * (0.8 + 0.2 * h())
			poser(c.b, (y * n + x) * 4, couleur[1] * k, couleur[2] * k, couleur[3] * k, 1)
		end
	end
end

local function varier(h, couleurs, k)
	local a = couleurs[floor(h() * #couleurs) + 1]
	local e = k * h(0.86, 1.14)
	return a[1] * e * h(0.95, 1.05), a[2] * e, a[3] * e * h(0.92, 1.08)
end

local RAMEAUX = {}

-- Rameau de sapin vu de dessus : rameaux secondaires couverts d'aiguilles.
function RAMEAUX.aiguilles(c, z, h, o)
	local L, H = z[3] - z[1], z[4] - z[2]
	local xm = z[1] + L / 2
	local function garnir(x1, y1, x2, y2, taille, clarte)
		local dx, dy = x2 - x1, y2 - y1
		local long = sqrt(dx * dx + dy * dy)
		local a = math.atan2(dy, dx)
		trait(c, z, x1, y1, x2, y2, taille * 0.12, taille * 0.05, o.tige[1], o.tige[2], o.tige[3])
		for passe = 1, 2 do
			for s = 0, long, 1.45 do
				local t = s / long
				local px, py = x1 + dx * t, y1 + dy * t
				for cote = -1, 1, 2 do
					local b = a + cote * (h(0.5, 1.15) - 0.35 * t)
					local n = taille * h(0.7, 1.1) * (1 - 0.4 * t * t) * (if passe == 1 then 1 else 0.7)
					local r, v, l = varier(h, o.couleurs, clarte * (if passe == 1 then 0.72 else 0.98) + 0.12 * t)
					if o.neige and passe == 2 and h() < o.neige then
						r, v, l = 226, 234, 246
					end
					trait(c, z, px, py, px + cos(b) * n, py + sin(b) * n, L * 0.0042, L * 0.0018, r, v, l)
				end
			end
		end
	end
	local nb = 15
	for k = 0, nb - 1 do
		local t = (k + 0.4) / nb
		local y = z[4] - 4 - (t + h(-0.02, 0.02)) * H * 0.9
		local long = L * 0.52 * (1 - t) ^ 0.62 * h(0.62, 1.08) * min(1, 0.5 + t * 4)
		for cote = -1, 1, 2 do
			local a = -pi / 2 + cote * h(0.85, 1.08)
			garnir(xm, y, xm + cos(a) * long, y + sin(a) * long, L * 0.062, h(0.75, 1))
		end
	end
	garnir(xm, z[4] - 2, xm, z[2] + H * 0.05, L * 0.066, 1)
end

-- Rameau feuillu : petites branches, feuilles du fond (sombres) vers l'avant (claires).
function RAMEAUX.feuilles(c, z, h, o)
	local L, H = z[3] - z[1], z[4] - z[2]
	local xm = z[1] + L / 2
	local attaches = {}
	local function branche(x, y, a, long, e, niveau)
		local px, py, b = x, y, a
		for k = 1, 5 do
			b += h(-0.16, 0.16)
			local qx, qy = px + cos(b) * long / 5, py + sin(b) * long / 5
			trait(c, z, px, py, qx, qy, e * (1 - k * 0.14), e * (0.86 - k * 0.14), o.tige[1], o.tige[2], o.tige[3])
			table.insert(attaches, { qx, qy, b, niveau })
			px, py = qx, qy
		end
	end
	branche(xm, z[4] - 2, -pi / 2, H * 0.86, L * 0.014, 1)
	for k = 0, 9 do
		local t = 0.1 + 0.8 * k / 9
		local cote = if k % 2 == 0 then 1 else -1
		branche(
			xm + h(-3, 3),
			z[4] - t * H * 0.86,
			-pi / 2 + cote * h(0.6, 1.1),
			L * h(0.34, 0.46) * (1.1 - 0.5 * t),
			L * 0.008,
			2
		)
	end
	local nb = o.nombre or 150
	for k = 1, nb do
		local f = k / nb
		local p = attaches[floor(h() * #attaches) + 1]
		local a = p[3] + h(-1.5, 1.5)
		local long = L * (o.long or 0.17) * h(0.7, 1.15)
		local r, v, l = varier(h, o.couleurs, 0.52 + 0.55 * f)
		local marge = long * 0.75 -- une feuille coupée par le bord se verrait
		local x = clamp(p[1] + h(-7, 7), z[1] + marge, z[3] - marge)
		local y = clamp(p[2] + h(-7, 7), z[2] + marge, z[4])
		feuille(c, z, x, y, a, long, long * (o.large or 0.3), o.forme or "ovale", r, v, l)
	end
end

-- Palme : une nervure, de longues folioles serrées.
function RAMEAUX.palme(c, z, h, o)
	local L, H = z[3] - z[1], z[4] - z[2]
	local xm = z[1] + L / 2
	for passe = 1, 2 do
		for k = 0, 54 do
			local t = k / 54
			local y = z[4] - 4 - t * H * 0.93
			local long = L * 0.56 * sin(pi * (0.1 + 0.82 * t) ^ 0.7) ^ 0.6 * h(0.86, 1.04)
			for cote = -1, 1, 2 do
				local a = -pi / 2 + cote * (1.05 - 0.55 * t + h(-0.07, 0.07))
				local r, v, l = varier(h, o.couleurs, if passe == 1 then 0.62 else 1)
				feuille(c, z, xm, y + h(-3, 3), a, long, L * (o.large or 0.021), "lance", r, v, l)
			end
		end
	end
	trait(c, z, xm, z[4] - 1, xm, z[2] + H * 0.05, L * 0.016, L * 0.005, o.tige[1], o.tige[2], o.tige[3])
end

-- Fougère : comme une palme, mais chaque foliole est elle-même découpée.
function RAMEAUX.fougere(c, z, h, o)
	local L, H = z[3] - z[1], z[4] - z[2]
	local xm = z[1] + L / 2
	for k = 0, 25 do
		local t = k / 25
		local y = z[4] - 6 - t * H * 0.92
		local long = L * 0.48 * (1 - t) ^ 0.75 * min(1, 0.55 + 3 * t)
		for cote = -1, 1, 2 do
			local a = -pi / 2 + cote * (1.18 - 0.4 * t)
			local dx, dy = cos(a), sin(a)
			for s = 1, 13 do
				local u = s / 13
				local px, py = xm + dx * long * u, y + dy * long * u
				for bord = -1, 1, 2 do
					local r, v, l = varier(h, o.couleurs, 0.72 + 0.35 * u)
					local n = max(2, long * 0.17 * (1.1 - u * 0.75))
					feuille(c, z, px, py, a + bord * 1.05, n, n * 0.34, "ovale", r, v, l)
				end
			end
			trait(c, z, xm, y, xm + dx * long, y + dy * long, 1, 0.5, o.tige[1], o.tige[2], o.tige[3])
		end
	end
	trait(c, z, xm, z[4] - 1, xm, z[2] + 8, 2.4, 0.8, o.tige[1], o.tige[2], o.tige[3])
end

-- Touffe d'herbe (zone 1) et herbe fleurie (zone 2).
function RAMEAUX.herbe(c, z, h, o, zone)
	local L, H = z[3] - z[1], z[4] - z[2]
	local fleurs = zone == 2 and o.fleurs
	for k = 1, 90 do
		local x = z[1] + L * h(0.12, 0.88)
		local y, a = z[4] - 1, -pi / 2 + h(-0.28, 0.28)
		local courbe = h(-0.13, 0.13)
		local long, e = H * h(0.35, 0.95) * (if fleurs then 0.7 else 1), L * h(0.008, 0.014)
		local r, v, l = varier(h, o.couleurs, 0.5 + 0.6 * k / 90)
		for s = 1, 7 do
			local qx, qy = x + cos(a) * long / 7, y + sin(a) * long / 7
			local clair = 0.55 + 0.09 * s -- pied sombre, pointe claire
			trait(c, z, x, y, qx, qy, e * (1.05 - s * 0.13), e * (0.92 - s * 0.13), r * clair, v * clair, l * clair)
			x, y = qx, qy
			a += courbe
		end
		if o.floraison and k % 2 == 0 then -- lavande, bruyère : un épi serré au bout de presque chaque tige
			local r1, v1, l1 = varier(h, o.floraison, 0.8 + 0.35 * k / 90)
			for s = 0, 3 do
				local t = 1 - s * 0.24
				local ox, oy = x - cos(a) * H * 0.07 * s, y - sin(a) * H * 0.07 * s
				feuille(c, z, ox, oy + 6, a + h(-0.5, 0.5), H * 0.12, L * 0.022, "ovale", r1 * t, v1 * t, l1 * t)
			end
		elseif o.epis and k % 5 == 0 then
			feuille(c, z, x, y + 6, a, H * 0.13, L * 0.014, "lance", o.epis[1], o.epis[2], o.epis[3])
		end
	end
	for _ = 1, if fleurs then 13 else 0 do
		local x, y = z[1] + L * h(0.15, 0.85), z[2] + H * h(0.12, 0.5)
		-- vues de haut, les fines tiges disparaissaient et les fleurs semblaient flotter (vu dans Studio)
		local pied = x + h(-12, 12)
		trait(c, z, pied, z[4] - 1, x, y, L * 0.009, L * 0.006, 104, 138, 62)
		for cote = -1, 1, 2 do
			local t = h(0.3, 0.6)
			feuille(
				c,
				z,
				pied + (x - pied) * t,
				z[4] - 1 + (y - z[4] + 1) * t,
				-pi / 2 + cote * 0.8,
				L * 0.06,
				L * 0.016,
				"lance",
				96,
				132,
				58
			)
		end
		local t = fleurs[floor(h() * #fleurs) + 1]
		for p = 0, 5 do
			local k = h(0.85, 1.1)
			local a = p * pi / 3 + h(-0.2, 0.2)
			-- étirée en hauteur : la touffe est surtout vue de haut
			feuille(c, z, x, y, a, L * (0.052 + 0.022 * abs(sin(a))), L * 0.026, "ovale", t[1] * k, t[2] * k, t[3] * k)
		end
		trait(c, z, x, y, x + 0.5, y, L * 0.014, L * 0.014, 222, 176, 60)
	end
end

--[[ o = { genre, graine, couleurs = { rvb… }, tige = rvb, … } (voir RAMEAUX). ]]
function Nature.feuillage(o, cote: number?)
	local n = cote or 512
	local h = suite(o.graine or 1)
	local m = o.couleurs[1]
	local c = toile(n, { floor(m[1] * 0.7), floor(m[2] * 0.7), floor(m[3] * 0.7) })
	for k, z in Nature.ZONES do
		RAMEAUX[o.genre](c, { floor(z[1] * n), floor(z[2] * n), floor(z[3] * n), floor(z[4] * n) }, h, o, k)
		Nature.souffler()
	end
	bandeEcorce(c, o.ecorce or o.tige, h)
	return { cote = n, couleur = c.b, decoupe = true }
end

--------------------------------------------------------------------------------
-- Textures qui se répètent : écorces et roche. Hauteur → couleur et relief (normales).
--------------------------------------------------------------------------------

local SURFACES = {}

function SURFACES.sillons(u, v) -- écorce crevassée
	local d = fractal(u * 4, v * 3, 4, 3, 3, 1) * 1.1
	local a = abs(((u * 9 + d) % 1) * 2 - 1)
	local coupe = abs(((v * 5 + fractal(u * 6, v * 4, 6, 4, 2, 9) * 2.4) % 1) * 2 - 1)
	local ht = clamp(a * 1.5, 0, 1) * (0.65 + 0.35 * clamp(coupe * 4, 0, 1))
	ht = ht * 0.8 + 0.2 * fractal(u * 32, v * 16, 32, 16, 2, 4)
	return ht, 0.42 + 0.75 * ht, 0
end

function SURFACES.ecailles(u, v) -- pin, épicéa : plaques
	local mieux, second = 9, 9
	local x, y = u * 9 + fractal(u * 6, v * 6, 6, 6, 2, 3) * 0.7, v * 7
	local i, j = floor(x), floor(y)
	local qui = 0
	for a = -1, 1 do
		for b = -1, 1 do
			local ci, cj = (i + a) % 9, (j + b) % 7
			local ex = i + a + grain(ci, cj, 1) - x
			local ey = (j + b + grain(ci, cj, 2) - y) * 0.75
			local d = ex * ex + ey * ey
			if d < mieux then
				mieux, second, qui = d, mieux, grain(ci, cj, 5)
			elseif d < second then
				second = d
			end
		end
	end
	local bord = clamp((sqrt(second) - sqrt(mieux)) * 4, 0, 1)
	local ht = bord * 0.75 + 0.25 * fractal(u * 24, v * 24, 24, 24, 2, 8)
	return ht, 0.45 + 0.6 * ht + 0.22 * (qui - 0.5), 0
end

function SURFACES.bouleau(u, v) -- blanche, traits sombres horizontaux
	local fin = fractal(u * 6, v * 40, 6, 40, 3, 2)
	local trace = bruitP(u * 5, v * 26, 5, 26, 6) * (0.6 + 0.4 * bruitP(u * 14, v * 60, 14, 60, 3))
	local noir = clamp((trace - 0.62) * 9, 0, 1)
	local plaque = clamp((fractal(u * 3, v * 3, 3, 3, 3, 12) - 0.66) * 10, 0, 1)
	noir = max(noir, plaque)
	return 0.7 - 0.5 * noir + 0.15 * fin, 0.84 + 0.26 * fin, noir
end

function SURFACES.anneaux(u, v) -- stipe de palmier
	local w = v * 8 + 0.14 * sin(u * 2 * pi * 3) + 0.2 * bruitP(u * 8, v * 8, 8, 8, 2)
	local f = w - floor(w)
	local ht = clamp(f * 1.2, 0, 1) * 0.7 + 0.3 * fractal(u * 30, v * 8, 30, 8, 2, 5)
	return ht, 0.5 + 0.62 * ht, 0
end

function SURFACES.cactus(u, v) -- côtes et épines (12 côtes)
	local f = abs(((u * 12) % 1) * 2 - 1)
	local ep = abs(((v * 14) % 1) * 2 - 1)
	local epine = if f > 0.8 and ep > 0.72 then 1 else 0
	return f * 0.7 + epine * 0.3, 0.55 + 0.5 * f + 0.1 * fractal(u * 16, v * 16, 16, 16, 2, 4), epine
end

function SURFACES.feuille(u, v) -- nervure centrale claire, nervures latérales qui montent
	local bord = abs(u - 0.5) * 2
	local cotes = abs(((v * 11 - bord * 1.6) % 1) * 2 - 1)
	local fin = fractal(u * 12, v * 12, 12, 12, 2, 6)
	local nervure = clamp(1 - bord * 14, 0, 1)
	return 0.5 + 0.3 * cotes * bord + 0.5 * nervure, 0.66 + 0.16 * cotes + 0.2 * fin - 0.12 * bord, nervure * 0.8
end

function SURFACES.petale(u, v) -- velours strié, cœur (v = 0) dans la seconde couleur
	local raies = bruitP(u * 26, v * 3, 26, 3, 9)
	local douceur = clamp(1 - v * 5, 0, 1)
	return 0.5 + 0.3 * raies, 0.86 + 0.16 * raies + 0.06 * sin(v * pi), douceur
end

function SURFACES.mousse(u, v) -- petites têtes serrées
	local a = fractal(u * 26, v * 26, 26, 26, 2, 3)
	local b = fractal(u * 5, v * 5, 5, 5, 3, 14)
	return a, 0.42 + 0.55 * a + 0.28 * b, clamp((b - 0.55) * 5, 0, 1) * 0.6
end

function SURFACES.roche(u, v, o)
	local tx, ty = fractal(u * 4, v * 4, 4, 4, 3, 21) * 1.4, fractal(u * 4, v * 4, 4, 4, 3, 33) * 1.4
	local a = 1 - abs(fractal(u * 3 + tx, v * 3 + ty, 3, 3, 4, 5) * 2 - 1) -- fissures
	local gros = fractal(u * 5, v * 5, 5, 5, 5, 11)
	local fin = fractal(u * 40, v * 40, 40, 40, 2, 17)
	local fente = clamp((a - 0.9) * 9, 0, 1)
	local ht = gros * 0.75 + fin * 0.22 - fente * 0.32
	local lichen = clamp((fractal(u * 6, v * 6, 6, 6, 4, 44) - 0.56) * 7, 0, 1) * (o.lichen or 0.5)
	return ht, 0.5 + 0.75 * gros + 0.22 * (fin - 0.5) - 0.32 * fente, lichen
end

function SURFACES.strates(u, v) -- grès en couches
	local d = fractal(u * 3, v * 3, 3, 3, 4, 2)
	local y = v * 9 + d * 1.3
	local couche = bruitP(0.5, y, 9, 9, 7)
	local bord = abs((y % 1) * 2 - 1)
	local fin = fractal(u * 24, v * 24, 24, 24, 3, 8)
	return 0.4 * couche + 0.35 * clamp(bord * 3, 0, 1) + 0.25 * fin,
		0.62 + 0.42 * couche + 0.28 * (fin - 0.5),
		clamp((couche - 0.55) * 3, 0, 1) * 0.6
end

--[[ o = { genre, couleur = rvb, seconde = rvb (taches, lichen), relief } ]]
function Nature.matiere(o, cote: number?)
	local n = cote or 256
	local f = SURFACES[o.genre]
	local a, b = o.couleur, o.seconde or { 40, 34, 30 }
	local couleur, normale = buffer.create(n * n * 4), buffer.create(n * n * 4)
	local hauteurs = table.create(n * n, 0)
	for y = 0, n - 1 do
		for x = 0, n - 1 do
			local ht, clair, tache = f(x / n, y / n, o)
			hauteurs[y * n + x + 1] = ht
			local q = (y * n + x) * 4
			for k = 1, 3 do
				buffer.writeu8(
					couleur,
					q + k - 1,
					clamp(a[k] * clair * (1 - tache) + b[k] * tache * (0.6 + 0.4 * clair), 0, 255)
				)
			end
			buffer.writeu8(couleur, q + 3, 255)
		end
		if y % 32 == 0 then
			Nature.souffler()
		end
	end
	local force = (o.relief or 1) * n / 60
	for y = 0, n - 1 do
		for x = 0, n - 1 do
			local gx = hauteurs[y * n + (x + 1) % n + 1] - hauteurs[y * n + (x - 1) % n + 1]
			local gy = hauteurs[((y + 1) % n) * n + x + 1] - hauteurs[((y - 1) % n) * n + x + 1]
			local nx, ny = -gx * force, gy * force -- vert vers le haut (convention OpenGL)
			local l = 1 / sqrt(nx * nx + ny * ny + 1)
			local q = (y * n + x) * 4
			buffer.writeu8(normale, q, clamp((nx * l * 0.5 + 0.5) * 255, 0, 255))
			buffer.writeu8(normale, q + 1, clamp((ny * l * 0.5 + 0.5) * 255, 0, 255))
			buffer.writeu8(normale, q + 2, clamp((l * 0.5 + 0.5) * 255, 0, 255))
			buffer.writeu8(normale, q + 3, 255)
		end
	end
	Nature.souffler()
	return { cote = n, couleur = couleur, normale = normale }
end

--------------------------------------------------------------------------------
-- Maillages
--------------------------------------------------------------------------------

local function maillage(texture)
	return { p = {}, n = {}, u = {}, c = {}, t = {}, nb = 0, texture = texture }
end

local function sommet(m, x, y, z, nx, ny, nz, u, v, c)
	local l = sqrt(nx * nx + ny * ny + nz * nz)
	l = if l > 1e-6 then 1 / l else 0
	local k = m.nb
	local a, b = k * 3, k * 2
	m.p[a + 1], m.p[a + 2], m.p[a + 3] = x, y, z
	m.n[a + 1], m.n[a + 2], m.n[a + 3] = nx * l, ny * l, nz * l
	m.u[b + 1], m.u[b + 2] = u, v
	m.c[k + 1] = clamp(c, 0, 1)
	m.nb = k + 1
	return k + 1
end

local function triangle(m, a, b, c)
	local t = m.t
	t[#t + 1] = a
	t[#t + 1] = b
	t[#t + 1] = c
end

local function croix(ax, ay, az, bx, by, bz)
	return ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
end
local function unite(x, y, z)
	local l = 1 / max(1e-9, sqrt(x * x + y * y + z * z))
	return x * l, y * l, z * l
end

-- Tube le long de points { x, y, z, rayon }. `zone` : bande d'écorce (sinon texture répétée).
local function tube(m, points, cotes, o)
	local op = o or {}
	local zone, clair = op.zone, op.clair or 1
	local avant, longueur = nil, 0
	local rx, ry, rz = 1, 0, 0
	for i, p in points do
		local a, b = points[max(1, i - 1)], points[min(#points, i + 1)]
		local dx, dy, dz = unite(b[1] - a[1], b[2] - a[2], b[3] - a[3])
		-- repère transporté le long du tube : pas de vrille
		local d = rx * dx + ry * dy + rz * dz
		if abs(d) > 0.95 then
			rx, ry, rz = 0, 0, 1
			d = dz
		end
		rx, ry, rz = unite(rx - dx * d, ry - dy * d, rz - dz * d)
		local sx, sy, sz = croix(dx, dy, dz, rx, ry, rz)
		if i > 1 then
			local q = points[i - 1]
			longueur += sqrt((p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2 + (p[3] - q[3]) ^ 2)
		end
		local anneau = {}
		for k = 0, cotes do
			local t = k / cotes
			local ang = t * 2 * pi
			local r = p[4] * (if op.profil then op.profil(ang, i) else 1)
			local ex, ey, ez =
				rx * cos(ang) + sx * sin(ang), ry * cos(ang) + sy * sin(ang), rz * cos(ang) + sz * sin(ang)
			local u, v
			if zone then
				u, v = zone[1] + (zone[3] - zone[1]) * ((longueur * 0.02) % 1), zone[2] + (zone[4] - zone[2]) * t
			else
				u, v = t * (op.tours or 1), -longueur / (op.pas or 8)
			end
			anneau[k] = sommet(m, p[1] + ex * r, p[2] + ey * r, p[3] + ez * r, ex, ey, ez, u, v, clair * (p[5] or 1))
		end
		if avant then
			for k = 0, cotes - 1 do
				triangle(m, avant[k], avant[k + 1], anneau[k + 1])
				triangle(m, avant[k], anneau[k + 1], anneau[k])
			end
		end
		avant = anneau
	end
end

--[[
	Rameau : panneau portant une image découpée, posé de `x,y,z` vers la direction d, incliné
	autour d'elle. Les deux faces sont dessinées. Les normales partent du cœur de l'arbre
	(`o.cx…`) : la lumière glisse sur le houppier comme sur un volume, pas sur des cartes.
]]
local function rameau(m, x, y, z, dx, dy, dz, long, large, roulis, o)
	dx, dy, dz = unite(dx, dy, dz)
	local lx, ly, lz = croix(dx, dy, dz, 0, 1, 0)
	if lx * lx + ly * ly + lz * lz < 1e-4 then
		lx, ly, lz = 1, 0, 0
	end
	lx, ly, lz = unite(lx, ly, lz)
	local hx, hy, hz = croix(lx, ly, lz, dx, dy, dz)
	local c, s = cos(roulis), sin(roulis)
	local ax, ay, az = lx * c + hx * s, ly * c + hy * s, lz * c + hz * s
	local fx, fy, fz = croix(ax, ay, az, dx, dy, dz)
	local zone = Nature.ZONES[o.zone or 1]
	local pas = o.pas or 1
	local tombe = (o.tombe or 0) * long
	local volume = o.volume or 0.75
	local rangees = {}
	for face = 1, if o.simple then 1 else 2 do
		local r = {}
		for k = 0, pas do
			local t = k / pas
			local px, py, pz = x + dx * long * t, y + dy * long * t - tombe * t * t, z + dz * long * t
			local v = zone[4] + (zone[2] - zone[4]) * t
			local clair = o.c1 + (o.c2 - o.c1) * t
			local w = large / 2
			local paire = {}
			for q = -1, 1, 2 do
				local ex, ey, ez = px + ax * w * q, py + ay * w * q, pz + az * w * q
				local vx, vy, vz = unite(ex - o.cx, (ey - o.cy) * (o.aplati or 1), ez - o.cz)
				local sens = if fx * vx + fy * vy + fz * vz < 0 then -1 else 1
				paire[q] = sommet(
					m,
					ex,
					ey,
					ez,
					vx * volume + fx * sens * (1 - volume),
					vy * volume + fy * sens * (1 - volume) + (o.leve or 0.15),
					vz * volume + fz * sens * (1 - volume),
					if q < 0 then zone[1] else zone[3],
					v,
					clair
				)
			end
			r[k] = paire
		end
		rangees[face] = r
	end
	for face, r in rangees do
		for k = 1, pas do
			local a, b, c1, d = r[k - 1][-1], r[k - 1][1], r[k][1], r[k][-1]
			if face == 1 then
				triangle(m, a, b, c1)
				triangle(m, a, c1, d)
			else
				triangle(m, a, c1, b)
				triangle(m, a, d, c1)
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Arbres. Tous sont bâtis à la taille { H, R } de l'essence, puis agrandis au placement.
--------------------------------------------------------------------------------

local PORTS = {}

-- Conifère : verticilles de branches qui retombent en bas et se redressent en haut.
function PORTS.conifere(e, detail, h)
	local H, R = e.H, e.R
	local bois = if detail == 1 then maillage("ecorce") else nil
	local vert = maillage("feuillage")
	local gros = H * 0.0125 + 0.22
	local px, pz = h(-0.012, 0.012) * H, h(-0.012, 0.012) * H
	local function axe(t)
		return px * sin(t * 2.6), pz * sin(t * 2.1 + 0.4) - pz * sin(0.4)
	end
	local tronc = {}
	local nt = if detail == 1 then 12 elseif detail == 2 then 5 else 2
	for k = 0, nt do
		local t = k / nt
		local x, z = axe(t)
		local pied = if detail == 1 then 0.75 * max(0, 1 - t * 14) else 0
		tronc[k + 1] = { x, t * H * 0.985 - (if k == 0 then 1.4 else 0), z, gros * (1 - t * 0.94) * (1 + pied) }
	end
	tube(bois or vert, tronc, if detail == 1 then 12 elseif detail == 2 then 5 else 3, {
		zone = if bois then nil else ECORCE,
		tours = 2,
		pas = 5,
		clair = if bois then 1 else 0.7,
	})
	local niveaux = if detail == 1 then 27 elseif detail == 2 then 16 else 10
	local nus = e.nus or 0.1
	for n = 0, niveaux - 1 do
		local t = nus + (0.985 - nus) * (n / (niveaux - 1)) ^ 0.92
		local s = (t - nus) / (1 - nus)
		local x0, z0 = axe(t)
		local nb = if detail == 1 then 7 elseif detail == 2 then 6 else 5
		if s > 0.8 then
			nb -= 2
		end
		local depart = h() * 6.3
		for k = 0, nb - 1 do
			local a = depart + (k + h(-0.25, 0.25)) * 2 * pi / nb
			local long = R * ((1 - s) ^ 0.78 * 1.12 + 0.05) * h(0.72, 1.12) * min(1, 0.55 + s * 5)
			local pente = -0.34 + 0.95 * s ^ 1.3 + h(-0.09, 0.09)
			if detail == 3 then -- de loin : des pans inclinés, pleins vus de côté comme de dessus
				pente = -0.95 + 0.25 * s
				long *= 1.62 - 0.4 * s
			end
			local dx, dy, dz = cos(a) * cos(pente), sin(pente), sin(a) * cos(pente)
			local y = t * H + h(-0.008, 0.008) * H
			local o = {
				cx = x0,
				cy = y - R * 0.7,
				cz = z0,
				c1 = if detail == 3 then 0.6 else 0.34,
				c2 = 0.82 + 0.18 * s,
				zone = 1 + (n + k) % 2,
				tombe = 0.16 * (1 - s),
				pas = if detail == 1 then 2 else 1,
				volume = 0.62,
				leve = 0.2,
			}
			local large = long * (if detail == 3 then 1.15 else 0.78) + (if detail == 3 then 1.4 else 0.7)
			rameau(vert, x0, y, z0, dx, dy, dz, long, large, h(-0.35, 0.35), o)
			if detail == 1 then
				-- la branche elle-même, puis des rameaux latéraux et pendants
				tube(bois, {
					{ x0, y, z0, gros * 0.22 * (1 - s * 0.6), 0.6 },
					{ x0 + dx * long * 0.6, y + dy * long * 0.6 - 0.06 * long, z0 + dz * long * 0.6, 0.03, 0.6 },
				}, 3)
				for cote = -1, 1, 2 do
					local b = a + cote * h(0.4, 0.62)
					local f = h(0.28, 0.42)
					o.c1, o.zone = 0.45, 3 - o.zone
					rameau(
						vert,
						x0 + dx * long * f,
						y + dy * long * f,
						z0 + dz * long * f,
						cos(b),
						sin(pente) - h(0, 0.24),
						sin(b),
						long * h(0.52, 0.66),
						long * 0.44 + 0.4,
						h(-0.6, 0.6),
						o
					)
				end
				rameau(
					vert,
					x0 + dx * long * 0.2,
					y + dy * long * 0.2 + 0.1,
					z0 + dz * long * 0.2,
					dx,
					dy - 0.12,
					dz,
					long * 0.78,
					long * 0.4 + 0.4,
					pi / 2 + h(-0.3, 0.3),
					o
				)
			elseif detail == 2 then
				o.c1 = 0.42
				rameau(vert, x0, y, z0, dx, dy - 0.1, dz, long * 0.95, long * 0.85 + 0.8, pi / 2, o)
			end
		end
	end
	local xh, zh = axe(1)
	for k = 0, 1 do -- flèche
		rameau(vert, xh, H * 0.93, zh, 0.02, 1, 0.02, H * 0.085, H * 0.05, k * pi / 2, {
			cx = xh,
			cy = H * 0.85,
			cz = zh,
			c1 = 0.8,
			c2 = 1,
		})
	end
	return { bois, vert }
end

-- Feuillu : tronc, branches maîtresses, puis des bouquets de rameaux groupés en masses.
function PORTS.feuillu(e, detail, h)
	local H, R = e.H, e.R
	local bois = if detail == 1 then maillage("ecorce") else nil
	local vert = maillage("feuillage")
	local gros = (H * 0.017 + 0.28) * (e.gros or 1)
	local fourche = H * (e.fourche or 0.36)
	local cotes = if detail == 1 then 12 elseif detail == 2 then 5 else 3
	local optBois = { zone = if bois then nil else ECORCE, tours = 2, pas = 6, clair = if bois then 1 else 0.75 }
	local support = bois or vert
	local ix, iz = h(-0.05, 0.05) * H, h(-0.05, 0.05) * H
	local tronc = {}
	local nt = if detail == 1 then 9 elseif detail == 2 then 3 else 1
	for k = 0, nt do
		local t = k / nt
		tronc[k + 1] = {
			ix * t * t,
			t * fourche - (if k == 0 then 1.6 else 0),
			iz * t * t,
			gros * (1 - 0.32 * t) * (1 + (if detail == 1 then (e.empattement or 0.7) * max(0, 1 - t * 4) ^ 2 else 0)),
		}
	end
	optBois.profil = if detail == 1 and e.contreforts
		then function(a, i) -- grandes racines des arbres de jungle
			return 1 + max(0, 1 - (i - 1) / 4) * 1.5 * max(0, cos(a * 5)) ^ 3
		end
		else nil
	tube(support, tronc, if e.contreforts and detail == 1 then 30 else cotes, optBois)
	optBois.profil = nil

	-- masses du houppier
	local masses = {}
	local nm = e.masses or 11
	local bas, haut = H * (e.bas or 0.4), H * 0.99
	local cy, ry = (bas + haut) / 2, (haut - bas) / 2
	for k = 0, nm - 1 do
		local f = (k + 0.5) / nm
		local ang = k * 2.39996 + h(-0.35, 0.35)
		local v = 1 - 2 * f -- du haut vers le bas
		local rr = sqrt(max(0.05, 1 - v * v)) ^ (e.carre or 0.8)
		local ecart = 0.62 * h(0.82, 1.12)
		masses[k + 1] = {
			ix + cos(ang) * rr * R * ecart,
			cy + v * ry * 0.72,
			iz + sin(ang) * rr * R * ecart,
			R * (e.masse or 0.46) * h(0.82, 1.18),
		}
	end
	masses[nm + 1] = { ix, cy + ry * 0.45, iz, R * 0.4 }

	local tete = tronc[#tronc]
	local aplati = e.aplati or 0.74
	for rang, b in masses do
		-- branche maîtresse, en courbe du tronc vers le cœur de la masse
		local f = if detail == 1 then h(0.72, 1) else 0.95
		local x0, y0, z0 = tete[1] * f, fourche * f, tete[3] * f
		local mx, my, mz = x0 + (b[1] - x0) * 0.42, y0 + (b[2] - y0) * 0.62, z0 + (b[3] - z0) * 0.42
		local r0 = gros * (if rang <= 4 then 0.46 else 0.32)
		local coude = h(-0.05, 0.05) * R
		local n = if detail == 1 then 6 elseif detail == 2 then 2 else 0
		local points = {}
		for k = 0, n do
			local t = k / max(1, n)
			local u = 1 - t
			points[k + 1] = {
				u * u * x0 + 2 * u * t * mx + t * t * b[1] + coude * sin(t * 6),
				u * u * y0 + 2 * u * t * my + t * t * b[2],
				u * u * z0 + 2 * u * t * mz + t * t * b[3] + coude * cos(t * 5),
				r0 * (1 - 0.82 * t),
				1 - 0.35 * t,
			}
		end
		if n > 0 then
			tube(support, points, if detail == 1 then 7 else 3, optBois)
		end
		local nb = if detail == 1 then (e.bouquets or 30) elseif detail == 2 then 11 else 5
		local taille = b[4] * (if detail == 1 then 0.78 elseif detail == 2 then 1.12 else 1.6) * (e.rameau or 1)
		for k = 0, nb - 1 do
			local v = 1 - 2 * (k + 0.5) / nb
			local ang = k * 2.39996 + rang
			local w = sqrt(1 - v * v)
			local ex, ey, ez = cos(ang) * w, v, sin(ang) * w
			local loin = b[4] * h(0.42, 0.86)
			local x, y, z = b[1] + ex * loin * 0.62, b[2] + ey * loin * aplati * 0.62, b[3] + ez * loin * 0.62
			if detail == 1 and k % 3 == 0 then
				tube(support, {
					{
						b[1] * 0.8 + points[n][1] * 0.2,
						b[2] * 0.8 + points[n][2] * 0.2,
						b[3] * 0.8 + points[n][3] * 0.2,
						r0 * 0.17,
						0.6,
					},
					{ x, y, z, r0 * 0.06, 0.6 },
				}, 3, optBois)
			end
			-- ombre au cœur et sous le houppier, lumière en haut et au bord
			local dehors = clamp(sqrt((x - ix) ^ 2 + ((y - cy) * R / ry) ^ 2 + (z - iz) ^ 2) / R, 0, 1)
			local clair = 0.42 + 0.34 * dehors + 0.24 * clamp((y - bas) / (haut - bas), 0, 1)
			local o = {
				cx = b[1] * 0.75 + ix * 0.25,
				cy = b[2] * 0.75 + cy * 0.25 - b[4] * 0.3,
				cz = b[3] * 0.75 + iz * 0.25,
				c1 = clair * 0.72,
				c2 = min(1, clair * 1.06),
				pas = if detail == 1 then 2 else 1,
				tombe = e.pleure or 0.16,
				volume = 0.8,
			}
			for q = 1, if detail == 1 then 2 elseif detail == 2 then 2 else 1 do
				o.zone = 1 + (k + q) % 2
				rameau(
					vert,
					x - ex * taille * 0.3,
					y - ey * taille * 0.2,
					z - ez * taille * 0.3,
					ex + h(-0.55, 0.55),
					ey * 0.75 + h(-0.3, 0.45) - (e.pleure or 0) * 0.8,
					ez + h(-0.55, 0.55),
					taille * h(0.85, 1.15),
					taille * 0.62,
					h(-1.5, 1.5),
					o
				)
			end
		end
	end
	return { bois, vert }
end

function PORTS.palmier(e, detail, h)
	local H, R = e.H, e.R
	local bois = if detail == 1 then maillage("ecorce") else nil
	local vert = maillage("feuillage")
	local gros = H * 0.012 + 0.42
	local pl, tourne = H * h(0.1, 0.24), h(0, 6.28)
	local function axe(t)
		local d = pl * t ^ 1.7
		return cos(tourne) * d, t * H * 0.9, sin(tourne) * d
	end
	local tronc = {}
	local nt = if detail == 1 then 16 elseif detail == 2 then 6 else 3
	for k = 0, nt do
		local t = k / nt
		local x, y, z = axe(t)
		local bourrelet = if detail == 1 and k % 2 == 1 then 1.06 else 1
		tronc[k + 1] = {
			x,
			y - (if k == 0 then 1.4 else 0),
			z,
			gros * (1 - 0.38 * t) * bourrelet * (1 + 0.6 * max(0, 1 - t * 9)),
		}
	end
	tube(bois or vert, tronc, if detail == 1 then 12 else 4, {
		zone = if bois then nil else ECORCE,
		pas = 7,
		clair = if bois then 1 else 0.8,
	})
	local x0, y0, z0 = axe(1)
	local nb = if detail == 1 then 24 elseif detail == 2 then 15 else 9
	for k = 0, nb - 1 do
		local f = k / (nb - 1) -- 0 : jeune palme dressée ; 1 : vieille palme pendante
		local a = k * 2.39996 + h(-0.2, 0.2)
		local pente = 1.05 - 1.5 * f + h(-0.1, 0.1)
		local long = R * 1.12 * h(0.88, 1.08) * (0.72 + 0.28 * sin(pi * min(1, f + 0.25)))
		local o = {
			cx = x0,
			cy = y0 - R * 0.5,
			cz = z0,
			c1 = 0.55,
			c2 = 1 - 0.22 * f,
			zone = 1 + k % 2,
			tombe = 0.34 + 0.2 * f,
			pas = if detail == 1 then 5 elseif detail == 2 then 3 else 2,
			volume = 0.45,
			leve = 0.3,
		}
		local dx, dy, dz = cos(a) * cos(pente), sin(pente), sin(a) * cos(pente)
		if detail == 1 then -- deux demi-palmes en V
			rameau(vert, x0, y0, z0, dx, dy, dz, long, long * 0.42, 0.42, o)
			rameau(vert, x0, y0, z0, dx, dy, dz, long, long * 0.42, -0.42, o)
		else
			rameau(vert, x0, y0, z0, dx, dy, dz, long, long * 0.5, h(-0.4, 0.4), o)
		end
	end
	return { bois, vert }
end

function PORTS.cactus(e, detail, h)
	local H = e.H
	local m = maillage("ecorce")
	local cotes = if detail == 1 then 48 elseif detail == 2 then 12 else 6
	local cote = if detail == 1
		then function(a)
			return 0.9 + 0.14 * abs(cos(a * 6))
		end
		else nil
	local function colonne(points, r)
		local n = #points
		local liste = {}
		for k, p in points do
			liste[k] = { p[1], p[2], p[3], r * (if k == n then 0.35 elseif k == n - 1 then 0.8 else 1) }
		end
		local b = points[n]
		table.insert(liste, { b[1], b[2] + r * 0.22, b[3], 0.02 })
		tube(m, liste, cotes, { profil = cote, pas = 10 })
	end
	local r = H * 0.055 + 0.35
	colonne({ { 0, -1, 0 }, { 0, H * 0.3, 0 }, { 0.1, H * 0.65, 0 }, { 0.1, H * 0.95, 0 }, { 0.1, H, 0 } }, r)
	local depart = h(0, 6)
	for k = 0, e.bras or 2 do
		local a = depart + k * 2.2
		local dx, dz = cos(a), sin(a)
		local y, m1 = H * h(0.3, 0.52), H * h(0.2, 0.36)
		local d = r * 2.5
		colonne({
			{ dx * r * 0.5, y, dz * r * 0.5 },
			{ dx * d * 0.7, y + 0.1, dz * d * 0.7 },
			{ dx * d, y + r * 0.9, dz * d },
			{ dx * d, y + m1 * 0.6, dz * d },
			{ dx * d, y + m1, dz * d },
			{ dx * d, y + m1 + r * 0.4, dz * d },
		}, r * 0.66)
	end
	return { m }
end

--------------------------------------------------------------------------------
-- Rochers et sous-bois
--------------------------------------------------------------------------------

-- Rocher sculpté dans Blender (Pierres.luau). La texture est projetée face par face : un sommet
-- partagé par deux faces tournées autrement est dédoublé, sinon la roche s'étirerait.
local function rocherSculpte(forme, detail)
	local f = Nature.pierres.lire(forme, detail)
	local m, vus = maillage("roche"), {}
	local p, n = f.p, f.n
	for k = 1, #f.t, 3 do
		local a, b, c = f.t[k] * 3, f.t[k + 1] * 3, f.t[k + 2] * 3
		local nx, ny, nz = croix(
			p[b - 2] - p[a - 2],
			p[b - 1] - p[a - 1],
			p[b] - p[a],
			p[c - 2] - p[a - 2],
			p[c - 1] - p[a - 1],
			p[c] - p[a]
		)
		nx, ny, nz = abs(nx), abs(ny), abs(nz)
		local axe = if ny > nx and ny > nz then 1 elseif nx > nz then 2 else 3
		local coins = {}
		for q, i in { a, b, c } do
			local cle = i * 3 + axe
			if not vus[cle] then
				local x, y, z = p[i - 2], p[i - 1], p[i]
				local u = (if axe == 2 then z else x) * 0.31 + axe * 0.37
				local v = (if axe == 1 then z else y) * 0.31 + axe * 0.21
				vus[cle] = sommet(m, x, y, z, n[i - 2], n[i - 1], n[i], u, v, 0.4 + 0.6 * f.o[i / 3])
			end
			coins[q] = vus[cle]
		end
		triangle(m, coins[1], coins[2], coins[3])
	end
	return { m }
end

-- Rocher de rayon 1 : boule subdivisée, taillée par des plans puis érodée.
function PORTS.rocher(e, detail, h)
	local sculpte = Nature.pierres and Nature.pierres.FORMES["rocher" .. (e.forme or "")]
	if sculpte then
		return rocherSculpte(sculpte, detail)
	end
	local n = if detail == 1 then 11 elseif detail == 2 then 5 else 3
	local plans = {}
	for k = 1, e.plans or 13 do
		local x, y, z = unite(h(-1, 1), h(-0.8, 1), h(-1, 1))
		plans[k] = { x, y, z, h(0.62, 0.95) }
	end
	local g = h(0, 90)
	local sx, sy, sz = h(0.9, 1.25), h(0.6, 0.86) * (e.haut or 1), h(0.8, 1.1)
	local function forme(x, y, z)
		x, y, z = unite(x, y, z)
		local r = 1.05
		for _, p in plans do
			local d = x * p[1] + y * p[2] + z * p[3]
			if d > 0.15 then
				r = min(r, p[4] / d)
			end
		end
		r += math.noise(x * 1.7 + g, y * 1.7, z * 1.7) * 0.14 + math.noise(x * 5 + g, y * 5, z * 5) * 0.05
		return x * r * sx, y * r * sy, z * r * sz
	end
	local m = maillage("roche")
	local FACES = {
		{ 1, 0, 0, 0, 1, 0, 0, 0, 1 },
		{ -1, 0, 0, 0, 0, 1, 0, 1, 0 },
		{ 0, 1, 0, 0, 0, 1, 1, 0, 0 },
		{ 0, -1, 0, 1, 0, 0, 0, 0, 1 },
		{ 0, 0, 1, 1, 0, 0, 0, 1, 0 },
		{ 0, 0, -1, 0, 1, 0, 1, 0, 0 },
	}
	local e1 = 0.6 / n
	for _, f in FACES do
		local grille = {}
		for i = 0, n do
			grille[i] = {}
			for j = 0, n do
				local a, b = math.tan((i / n * 2 - 1) * pi / 4), math.tan((j / n * 2 - 1) * pi / 4)
				local x, y, z = f[1] + f[4] * a + f[7] * b, f[2] + f[5] * a + f[8] * b, f[3] + f[6] * a + f[9] * b
				local px, py, pz = forme(x, y, z)
				local ax, ay, az = forme(x + f[4] * e1, y + f[5] * e1, z + f[6] * e1)
				local bx, by, bz = forme(x + f[7] * e1, y + f[8] * e1, z + f[9] * e1)
				local nx, ny, nz = croix(ax - px, ay - py, az - pz, bx - px, by - py, bz - pz)
				grille[i][j] = sommet(
					m,
					px,
					py,
					pz,
					nx,
					ny,
					nz,
					i / n * 0.62 + f[1] * 0.31 + f[2] * 0.17,
					j / n * 0.62 + f[3] * 0.23,
					0.62 + 0.38 * clamp(py + 0.8, 0, 1)
				)
			end
		end
		for i = 1, n do
			for j = 1, n do
				local a, b, c, d = grille[i - 1][j - 1], grille[i][j - 1], grille[i][j], grille[i - 1][j]
				triangle(m, a, b, c)
				triangle(m, a, c, d)
			end
		end
	end
	return { m }
end

-- Touffe d'herbe : panneaux courbés en étoile, sur 3 studs environ.
function PORTS.touffe(e, detail, h)
	local m = maillage("herbe")
	local nb = if detail == 1 then 7 else 3
	for k = 0, nb - 1 do
		local a = k * 2.39996
		local d = if k == 0 then 0 else e.R * h(0.3, 0.8)
		rameau(
			m,
			cos(a) * d,
			-0.15,
			sin(a) * d,
			h(-0.3, 0.3),
			1,
			h(-0.3, 0.3),
			e.H * h(0.75, 1.1),
			e.H * 1.15,
			h(0, 3.1),
			{
				cx = 0,
				cy = -3,
				cz = 0,
				c1 = 0.5,
				c2 = 1,
				zone = if e.fleuri and k % 2 == 0 then 2 else 1,
				volume = 0.9,
				leve = 1.2,
				tombe = 0.08,
			}
		)
	end
	return { m }
end

function PORTS.fougere(e, detail, h)
	local m = maillage("fougere")
	local nb = if detail == 1 then 11 else 6
	for k = 0, nb - 1 do
		local a, pente = k * 2.39996, h(0.5, 1.05)
		rameau(
			m,
			0,
			-0.1,
			0,
			cos(a) * cos(pente),
			sin(pente),
			sin(a) * cos(pente),
			e.R * h(0.85, 1.15),
			e.R * 0.46,
			h(-0.2, 0.2),
			{
				cx = 0,
				cy = -1.6,
				cz = 0,
				c1 = 0.5,
				c2 = 1,
				zone = 1 + k % 2,
				tombe = 0.55,
				pas = if detail == 1 then 4 else 2,
				volume = 0.5,
				leve = 0.6,
			}
		)
	end
	return { m }
end

function PORTS.buisson(e, detail, h)
	local m = maillage("feuillage")
	local nb = if detail == 1 then 34 else 12
	for k = 0, nb - 1 do
		local v = 1 - (k + 0.5) / nb
		local w, a = sqrt(1 - v * v), k * 2.39996
		local x, y, z = cos(a) * w, v, sin(a) * w
		rameau(
			m,
			x * e.R * 0.25,
			y * e.H * 0.2,
			z * e.R * 0.25,
			x + h(-0.3, 0.3),
			y + 0.3,
			z + h(-0.3, 0.3),
			e.R * h(0.7, 1),
			e.R * 0.6,
			h(-1.5, 1.5),
			{
				cx = 0,
				cy = -e.H * 0.2,
				cz = 0,
				c1 = 0.42,
				c2 = 0.7 + 0.3 * v,
				zone = 1 + k % 2,
				tombe = 0.2,
				pas = if detail == 1 then 2 else 1,
			}
		)
	end
	return { m }
end

function PORTS.souche(e, detail) -- tronc couché
	local m = maillage("ecorce")
	local L = e.H
	local points = {}
	for k = 0, 6 do
		local t = k / 6
		points[k + 1] =
			{ (t - 0.5) * L, e.R * 0.7 + sin(t * 3) * 0.2, sin(t * 2.3) * 0.7, e.R * (1.12 - 0.4 * t), 0.85 }
	end
	table.insert(points, 1, { points[1][1] - 0.02, points[1][2], points[1][3], 0.05, 0.6 })
	table.insert(points, { points[8][1] + 0.4, points[8][2], points[8][3], 0.05, 0.6 })
	tube(m, points, if detail == 1 then 14 else 6, { tours = 2, pas = 6 })
	return { m }
end

function PORTS.chicot(e, detail, h) -- arbre coupé : souche debout, racines qui s'étalent
	local m = maillage("ecorce")
	local R, H = e.R, e.H
	tube(
		m,
		{
			{ 0, -0.6, 0, R * 1.7, 0.6 },
			{ 0, 0.1, 0, R * 1.35, 0.75 },
			{ 0, H * 0.35, 0, R, 0.9 },
			{ 0.05, H * 0.9, 0, R * 0.95, 1 },
			{ 0.05, H, 0.03, R * 0.86, 1.2 },
			{ 0.05, H - 0.04, 0.03, 0.05, 1.35 }, -- coupe claire
		},
		if detail == 1 then 14 else 7,
		{
			tours = 2,
			pas = 5,
			profil = function(a)
				return 1 + 0.12 * sin(a * 5 + 1)
			end,
		}
	)
	for k = 0, if detail == 1 then 4 else 2 do
		local a = k * 1.35 + h(-0.3, 0.3)
		local d = R * h(2, 3)
		tube(m, {
			{ cos(a) * R * 0.6, 0.6, sin(a) * R * 0.6, R * 0.34, 0.8 },
			{ cos(a) * d * 0.6, 0.2, sin(a) * d * 0.6, R * 0.24, 0.8 },
			{ cos(a) * d, -0.4, sin(a) * d, R * 0.1, 0.7 },
		}, 6, { pas = 5 })
	end
	return { m }
end

function PORTS.champignons(e, detail, h) -- petit groupe : pieds clairs, chapeaux bombés
	local pieds, chapeaux = maillage("pied"), maillage("chapeau")
	local cotes = if detail == 1 then 12 else 6
	for k = 0, if detail == 1 then 4 else 2 do
		local a, d = k * 2.39996, if k == 0 then 0 else h(0.4, 1)
		local x, z, t = cos(a) * d, sin(a) * d, if k == 0 then 1 else h(0.4, 0.75)
		local H, R = e.H * t, e.R * t
		tube(pieds, { { x, -0.1, z, R * 0.3 }, { x, H * 0.5, z, R * 0.2 }, { x, H, z, R * 0.22 } }, cotes, { pas = 1 })
		tube(chapeaux, {
			{ x, H * 0.86, z, 0.02, 0.5 },
			{ x, H * 0.84, z, R * 0.96, 0.6 },
			{ x, H * 0.95, z, R, 0.95 },
			{ x, H * 1.14, z, R * 0.82, 1 },
			{ x, H * 1.28, z, R * 0.45, 1.05 },
			{ x, H * 1.33, z, 0.02, 1.05 },
		}, cotes, { tours = 1, pas = 2 })
	end
	return { pieds, chapeaux }
end

function PORTS.nenuphar(e, detail, h) -- feuilles rondes fendues, posées sur l'eau
	local m = maillage("feuille")
	local cotes = if detail == 1 then 14 else 7
	for k = 0, 5 do
		local a, d = k * 2.39996, if k == 0 then 0 else e.R * h(0.35, 1)
		local x, z, r, tour = cos(a) * d, sin(a) * d, h(0.7, 1.25), h(0, 6)
		local y = 0.1 + k * 0.012
		local centre = sommet(m, x, y, z, 0, 1, 0, 0.5, 0.5, 0.8)
		local avant = nil
		for n = 0, cotes do
			local b = tour + 0.2 + (2 * pi - 0.4) * n / cotes -- la fente
			local s = sommet(
				m,
				x + cos(b) * r,
				y + 0.03,
				z + sin(b) * r,
				cos(b) * 0.2,
				1,
				sin(b) * 0.2,
				0.5 + cos(b) * 0.5,
				0.5 + sin(b) * 0.5,
				1
			)
			if avant then
				triangle(m, centre, s, avant)
			end
			avant = s
		end
	end
	return { m }
end

--------------------------------------------------------------------------------
-- Flore : plantes en volume, propres à chaque paysage (def.nature.flore)
--------------------------------------------------------------------------------

-- Feuille ou pétale en volume : trois points de large, pliée le long de la nervure, qui retombe.
-- o = { large, plie, tombe, pas, profil = fonction (t) → largeur 0..1, c1, c2 }
local function lame(m, x, y, z, a, pente, long, o)
	local pas = o.pas or 4
	local ca, sa = cos(a), sin(a)
	local px, py, d = 0, 0, pente
	local rangs = { {}, {} }
	for k = 0, pas do
		local t = k / pas
		local w = o.large * 0.5 * o.profil(t)
		local cd, sd = cos(d), sin(d)
		local creux = w * (o.plie or 0.35)
		for face = 1, 2 do
			local sens = if face == 1 then 1 else -1
			local r = {}
			for q = -1, 1 do
				-- bords relevés : la feuille fait gouttière
				local l, h = q * w, if q == 0 then 0 else creux
				local bx, by = px - sd * h, py + cd * h
				local n = q * (o.plie or 0.35) * 0.8
				r[q] = sommet(
					m,
					x + ca * bx - sa * l,
					y + by,
					z + sa * bx + ca * l,
					(-ca * sd + sa * n) * sens * 0.7, -- le jour traverse une feuille : aucune face n'est noire
					cd * sens * 0.7 + 0.75,
					(-sa * sd - ca * n) * sens * 0.7,
					0.5 + q * 0.48,
					t * 0.98,
					(o.c1 or 0.55) + ((o.c2 or 1) - (o.c1 or 0.55)) * t
				)
			end
			rangs[face][k] = r
		end
		px += cos(d) * long / pas
		py += sin(d) * long / pas
		d -= (o.tombe or 0.5) / pas
	end
	for face, r in rangs do
		for k = 1, pas do
			for q = -1, 0 do
				local a1, b1, c1, d1 = r[k - 1][q], r[k - 1][q + 1], r[k][q + 1], r[k][q]
				if face == 1 then
					triangle(m, a1, b1, c1)
					triangle(m, a1, c1, d1)
				else
					triangle(m, a1, c1, b1)
					triangle(m, a1, d1, c1)
				end
			end
		end
	end
end

local PROFILS = {
	large = function(t) -- bananier : pétiole, puis grande palette
		return if t < 0.16 then 0.12 else 0.12 + 0.88 * sin(pi * min(1, (t - 0.16) / 0.84 * 0.94 + 0.06)) ^ 0.6
	end,
	pointe = function(t) -- agave : large au pied, pointe piquante
		return max(0.03, (0.72 + 0.6 * t) * (1 - t) ^ 0.75)
	end,
	rayon = function(t) -- pétale de tournesol : large sous le cœur, pointu au bout
		return 1 - 0.94 * t
	end,
	petale = function(t)
		return 0.25 + 0.75 * sin(pi * min(1, 0.12 + 0.8 * t)) ^ 0.7
	end,
}

-- Rosette de feuilles en volume : bananier, agave, aloès.
function PORTS.rosette(e, detail, h)
	local m = maillage("feuille")
	local nb = if detail == 1 then e.nb elseif detail == 2 then math.ceil(e.nb * 0.6) else math.ceil(e.nb * 0.4)
	for k = 0, nb - 1 do
		local f = k / max(1, nb - 1) -- 0 au cœur, dressée ; 1 au bord, couchée
		lame(
			m,
			0,
			-0.1,
			0,
			k * 2.39996 + h(-0.2, 0.2),
			e.dresse + (e.couche - e.dresse) * f + h(-0.08, 0.08),
			e.H * h(0.85, 1.1) * (e.coeur + (1 - e.coeur) * f ^ 0.6),
			{
				large = e.R,
				plie = e.plie,
				tombe = e.tombe * (0.6 + 0.6 * f),
				pas = if detail == 1 then e.pas or 4 elseif detail == 2 then 3 else 2,
				profil = PROFILS[e.profil],
				c1 = 0.5,
				c2 = 1,
			}
		)
	end
	return { m }
end

-- Grandes fleurs : tige, deux ou trois feuilles, une vraie corolle. e.forme : tulipe, soleil, pavot.
function PORTS.corolles(e, detail, h)
	local vert, petale, coeur = maillage("tige"), maillage("petale"), maillage("coeur")
	local nb = if detail == 1 then e.nb else math.ceil(e.nb * 0.6)
	local loin = detail > 1
	for k = 0, nb - 1 do
		local a, d = k * 2.39996 + h(-0.4, 0.4), if k == 0 then 0 else e.R * h(0.45, 1)
		local x0, z0, H = cos(a) * d, sin(a) * d, e.H * h(0.75, 1.1)
		local px, pz = x0 + h(-0.12, 0.12) * H, z0 + h(-0.12, 0.12) * H
		tube(vert, {
			{ x0, -0.1, z0, e.tige, 0.6 },
			{ x0 * 0.6 + px * 0.4, H * 0.55, z0 * 0.6 + pz * 0.4, e.tige * 0.85, 0.85 },
			{ px, H, pz, e.tige * 0.7, 1 },
		}, if loin then 3 else 4, { pas = 3 })
		for q = 0, if loin then 0 else e.feuilles - 1 do
			local t = if e.forme == "soleil" then 0.25 + 0.2 * q else 0
			lame(vert, x0 + (px - x0) * t, H * t, z0 + (pz - z0) * t, a + q * 2.3, e.dresse, H * e.feuille, {
				large = H * e.feuille * e.largeur,
				plie = 0.3,
				tombe = 0.9,
				pas = 2,
				profil = PROFILS.petale,
				c1 = 0.55,
			})
		end
		local r = e.corolle * h(0.88, 1.12)
		if e.forme == "tulipe" then
			for q = 0, 5 do
				lame(petale, px, H - 0.03, pz, a + q * pi / 3, if q % 2 == 0 then 1.0 else 1.12, r * 1.5, {
					large = r * 1.05,
					plie = 0.5,
					tombe = -0.95,
					pas = if loin then 1 else 2,
					profil = PROFILS.petale,
					c1 = 0.72,
				})
			end
		elseif e.forme == "pavot" then
			for q = 0, 4 do
				lame(petale, px, H - 0.02, pz, a + q * 2 * pi / 5, 0.55 + 0.12 * (q % 2), r, {
					large = r * 1.35,
					plie = 0.28,
					tombe = -0.35,
					pas = if loin then 1 else 2,
					profil = PROFILS.petale,
					c1 = 0.6,
				})
			end
			tube(
				coeur,
				{ { px, H, pz, r * 0.2 }, { px, H + r * 0.3, pz, r * 0.17 }, { px, H + r * 0.34, pz, 0.01 } },
				6
			)
		else -- soleil : la tête penche vers le jour
			local ca, sa = cos(e.tourne), sin(e.tourne)
			local np = if loin then 9 else 18 -- deux rangs
			local debut, fin, dos = petale.nb * 3 + 1, coeur.nb * 3 + 1, vert.nb * 3 + 1
			for q = 0, np - 1 do
				local dessus = q % 2 == 1 and not loin
				lame(
					petale,
					0,
					0,
					0,
					q * 2 * pi / np + h(-0.05, 0.05),
					if dessus then 0.34 else 0.12,
					r * (if dessus then 0.86 else 1),
					{
						large = r * (if loin then 0.8 else 0.62),
						plie = 0.25,
						tombe = 0.4,
						pas = 1, -- une pointe de deux facettes : il y en a des centaines autour du joueur
						profil = PROFILS.rayon,
						c1 = 0.7,
					}
				)
			end
			tube(coeur, {
				{ 0, -0.12 * r, 0, 0.02, 0.7 },
				{ 0, -0.1 * r, 0, r * 0.45, 0.7 },
				{ 0, 0.1 * r, 0, r * 0.47, 1 },
				{ 0, 0.2 * r, 0, r * 0.3, 0.8 },
				{ 0, 0.21 * r, 0, 0.02, 0.7 },
			}, if loin then 6 else 8, { tours = 2, pas = 1 })
			-- calice : de dos, la fleur est verte et tient à sa tige
			tube(vert, {
				{ 0, -0.4 * r, 0, r * 0.12, 0.7 },
				{ 0, -0.13 * r, 0, r * 0.52, 0.95 },
				{ 0, -0.02 * r, 0, r * 0.54, 1.1 },
			}, if loin then 4 else 6, { tours = 1, pas = 1 })
			-- bascule de la tête : 55° vers `tourne`
			local cb, sb = 0.57, 0.82
			for _, lot in { { petale, debut }, { coeur, fin }, { vert, dos } } do
				for i = lot[2], #lot[1].p, 3 do
					for _, t in { lot[1].p, lot[1].n } do
						local x, y, z = t[i], t[i + 1], t[i + 2]
						t[i], t[i + 1], t[i + 2] = x * cb + y * sb, y * cb - x * sb, z
						x, z = t[i], t[i + 2]
						t[i], t[i + 2] = x * ca - z * sa, x * sa + z * ca
					end
					lot[1].p[i] += px
					lot[1].p[i + 1] += H
					lot[1].p[i + 2] += pz
				end
			end
		end
	end
	return { vert, petale, coeur }
end

-- Roseaux et massettes : longues feuilles, tiges droites, épis bruns en velours.
function PORTS.massette(e, detail, h)
	local lames, epis = PORTS.touffe(e, detail, h)[1], maillage("epi")
	for k = 0, if detail == 1 then 4 else 2 do
		local a, d = k * 2.39996, e.R * h(0.1, 0.7)
		local x, z, H, r = cos(a) * d, sin(a) * d, e.H * h(0.72, 1.02), 0.13
		local px, pz = x + h(-0.3, 0.3), z + h(-0.3, 0.3)
		tube(epis, {
			{ x, -0.2, z, 0.045, 1 },
			{ px, H * 0.74, pz, 0.04, 1 },
			{ px, H * 0.745, pz, r, 0.75 },
			{ px, H * 0.9, pz, r, 1 },
			{ px, H * 0.91, pz, 0.03, 1 },
			{ px, H, pz, 0.012, 1 },
		}, if detail == 1 then 7 else 4, { pas = 2 })
	end
	return { lames, epis }
end

-- Laisse de mer : ce que la marée dépose sur la grève (def.nature.rivage).
-- Varech : lanières brunes emmêlées, couchées sur le sable.
function PORTS.varech(e, detail, h)
	local m = maillage("varech")
	local pas = if detail == 1 then 9 elseif detail == 2 then 5 else 3
	for k = 0, if detail == 1 then 17 elseif detail == 2 then 10 else 5 do
		local a, d = k * 2.39996, e.R * h(0, 0.75)
		local x, z, cap, large = cos(a) * d, sin(a) * d, h(0, 6.28), h(0.1, 0.2)
		local long, vire = e.R * h(0.9, 1.7) / pas, h(-0.45, 0.45)
		local teinte, avant = h(0.6, 1), nil
		for q = 0, pas do
			local t = q / pas
			local l = large * min(1, (1 - t) * 4 + 0.15) * (0.8 + 0.3 * sin(q * 2.1 + k))
			local y = 0.13 + k * 0.009 + 0.08 * sin(q * 1.7 + k) ^ 2
			local ici = {}
			for cote = 1, 2 do
				local c = if cote == 1 then -1 else 1
				ici[cote] = sommet(
					m,
					x - sin(cap) * l * c,
					y + 0.04 * c * sin(q * 2.6 + k),
					z + cos(cap) * l * c,
					cos(cap) * 0.3 * cos(q * 1.7),
					1,
					sin(cap) * 0.3 * cos(q * 1.7),
					0.5 + 0.45 * c,
					t,
					teinte * (0.85 + 0.15 * sin(q * 3.3))
				)
			end
			if avant then
				triangle(m, avant[1], avant[2], ici[2])
				triangle(m, avant[1], ici[2], ici[1])
			end
			avant = ici
			cap += vire + 0.35 * sin(q * 1.9 + k * 1.3)
			x += cos(cap) * long
			z += sin(cap) * long
		end
	end
	return { m }
end

-- Coquillages : deux coquilles Saint-Jacques côtelées et un bulot en spirale.
function PORTS.coquillages(e, detail, h)
	local clair, rose = maillage("nacre"), maillage("coquille")
	for k = 0, if detail == 1 then 2 else 1 do
		local a = k * 2.2 + h(-0.4, 0.4)
		local x, z, r, tour = cos(a) * e.R, sin(a) * e.R, h(0.34, 0.52), h(0, 6)
		if k == 1 then
			local points, rangs = {}, if detail == 1 then 12 else 5
			for q = 0, rangs do
				local t = q / rangs
				points[q + 1] = {
					x + cos(tour) * r * 2.4 * (t - 0.4),
					r * 0.62 * (1 - 0.55 * t),
					z + sin(tour) * r * 2.4 * (t - 0.4),
					if q == 0 then 0.03 else r * (1 - t) * (0.72 + 0.12 * (q % 2)) + 0.02, -- tours de spire
					0.75 + 0.25 * (q % 2),
				}
			end
			tube(clair, points, if detail == 1 then 9 else 5, { pas = 1 })
		else
			local m = if k == 0 then rose else clair
			local cotes = if detail == 1 then 18 else 8
			local avant = nil
			for q = 0, 3 do -- éventail bombé : charnière au bout, côtes qui rayonnent
				local t, rang = q / 3, {}
				for n = 0, cotes do
					local b = tour + (n / cotes - 0.5) * 2.5
					local cote = if n % 2 == 0 then 1 else 0.95
					local d = r * 2 * t * (0.86 + 0.14 * cos((n / cotes - 0.5) * 2.5)) * cote
					local y = r * (if q == 3 then 0 else 0.2 + 0.6 * sin(pi * (0.1 + 0.82 * t))) * cote
					rang[n] = sommet(
						m,
						x + cos(b) * d,
						y,
						z + sin(b) * d,
						cos(b) * (t - 0.4),
						1,
						sin(b) * (t - 0.4),
						n / cotes,
						t,
						(if n % 2 == 0 then 0.92 else 0.5) - 0.12 * (q % 2)
					)
				end
				if avant then
					for n = 0, cotes - 1 do
						triangle(m, avant[n], rang[n + 1], rang[n])
						triangle(m, avant[n], avant[n + 1], rang[n + 1])
					end
				end
				avant = rang
			end
		end
	end
	return { clair, rose }
end

-- Étoile de mer : cinq bras bombés qui s'effilent.
function PORTS.etoile(e, detail)
	local m = maillage("etoile")
	local cotes = if detail == 1 then 40 else 10
	local avant = nil
	for q, t in { 1, 0.85, 0.65, 0.4, 0.2, 0 } do
		local ici, haut = {}, q / 6
		for k = 0, cotes do
			local b = k / cotes * 2 * pi
			local bras = 0.36 + 0.64 * ((1 + cos(b * 5)) / 2) ^ 1.3
			local d = e.R * t * (bras + (1 - bras) * (1 - t))
			local y = e.H * (1 - t ^ 2.4) + if q == 1 then -0.12 else 0.06
			ici[k] = sommet(
				m,
				cos(b) * d,
				y,
				sin(b) * d,
				cos(b) * t * 0.7,
				1,
				sin(b) * t * 0.7,
				k / cotes * 3,
				t * 1.5,
				0.72 + 0.28 * haut
			)
		end
		if avant then
			for k = 0, cotes - 1 do
				triangle(m, avant[k], ici[k + 1], avant[k + 1])
				triangle(m, avant[k], ici[k], ici[k + 1])
			end
		end
		avant = ici
	end
	return { m }
end

-- Bois flotté : tronc blanchi par le sel, tordu, avec ses moignons de branches.
function PORTS.boisflotte(e, detail, h)
	local m = maillage("ecorce")
	local L, r, cotes = e.H, e.R, if detail == 1 then 10 else 5
	local points = { { -L / 2 - 0.05, r * 0.7, 0, 0.03, 0.7 } }
	for k = 0, 8 do
		local t = k / 8
		points[k + 2] = {
			(t - 0.5) * L,
			r * (0.7 + 0.5 * t * t),
			sin(t * 3.4) * r * 1.6,
			r * (1.05 - 0.72 * t) * (1 + 0.1 * sin(k * 2.7)),
			0.8 + 0.2 * (k % 2),
		}
	end
	table.insert(points, { L / 2 + 0.2, r * 1.25, points[10][3], 0.02, 0.9 })
	tube(m, points, cotes, {
		tours = 2,
		pas = 3,
		profil = function(b, i)
			return 1 + 0.12 * sin(b * 3 + i * 0.5)
		end,
	})
	for k = 0, if detail == 3 then 0 else 2 do
		local p = points[4 + k * 2]
		local cote = if k % 2 == 0 then 1 else -1
		tube(m, {
			{ p[1], p[2], p[3], p[4] * 0.62, 0.85 },
			{ p[1] + 0.5, p[2] + r * 1.1, p[3] + cote * r * 1.7, p[4] * 0.42, 0.95 },
			{ p[1] + 1.1, p[2] + r * h(1.2, 2.2), p[3] + cote * r * 3.2, 0.015, 1 },
		}, if detail == 1 then 7 else 4, { pas = 3 })
	end
	return { m }
end

-- Neige (def.nature.hiver) : ce que le vent et le froid laissent sur les étendues blanches.

-- Congère : longue vague de neige, dos doux au vent, crête nette, creux du côté abrité.
function PORTS.congere(e, detail, h)
	local m = maillage("neige")
	local nu, nv = if detail == 1 then 18 elseif detail == 2 then 9 else 5, if detail == 1 then 10 else 5
	local onde, courbe = h(0, 6), h(0.5, 0.9)
	local function point(a, b) -- a le long de la crête (-1 à 1), b du vent (-1) vers l'abri (1)
		local bout = max(0, 1 - a * a)
		local haut = e.H * bout ^ 0.8 * (0.86 + 0.14 * sin(a * 5 + onde))
		local crete = 0.28 + 0.1 * sin(a * 3 + onde)
		local y = if b < crete
			then haut * sin(pi / 2 * max(0, (b + 1) / (crete + 1))) ^ 1.5
			else haut * (1 - (b - crete) / (1 - crete)) ^ 1.9
		local x = a * e.R * 2
		return x, y - 0.12, b * e.R * (0.35 + 0.65 * bout) - a * a * e.R * courbe
	end
	local rangs = {}
	for i = 0, nu do
		rangs[i] = {}
		for j = 0, nv do
			local a, b = i / nu * 2 - 1, j / nv * 2 - 1
			local x, y, z = point(a, b)
			local x1, y1, z1 = point(a + 0.02, b)
			local x2, y2, z2 = point(a, b + 0.02)
			local nx, ny, nz = croix(x2 - x, y2 - y, z2 - z, x1 - x, y1 - y, z1 - z)
			if ny < 0 then
				nx, ny, nz = -nx, -ny, -nz
			end
			rangs[i][j] = sommet(m, x, y, z, nx, ny + 1e-4, nz, x / 5, z / 5, if b > 0.35 then 0.9 else 1)
		end
	end
	for i = 0, nu - 1 do
		for j = 0, nv - 1 do
			triangle(m, rangs[i][j], rangs[i][j + 1], rangs[i + 1][j + 1])
			triangle(m, rangs[i][j], rangs[i + 1][j + 1], rangs[i + 1][j])
		end
	end
	return { m }
end

-- Cornouiller : tiges rouges qui percent la neige, un bourrelet blanc au pied.
function PORTS.cornouiller(e, detail, h)
	local bois, blanc = maillage("ecorce"), maillage("neige")
	local cotes = if detail == 1 then 5 else 3
	for k = 0, if detail == 1 then e.nb - 1 elseif detail == 2 then 6 else 4 do
		local a = k * 2.39996
		local ouvre, long = h(0.25, 0.75), e.H * h(0.7, 1.05)
		local dx, dz = cos(a) * ouvre, sin(a) * ouvre
		local gros = if detail == 3 then 0.1 else 0.065
		local function tige(t)
			return dx * long * t * (0.4 + 0.45 * t), long * t * (1 - 0.12 * t) - 0.2, dz * long * t * (0.4 + 0.45 * t)
		end
		local points = {}
		for q = 0, 4 do
			local x, y, z = tige(q / 4)
			points[q + 1] = { x, y, z, gros * (1.1 - 0.9 * q / 4), 0.7 + 0.3 * q / 4 }
		end
		tube(bois, points, cotes, { pas = 2 })
		for q = 1, if detail == 1 then 3 elseif detail == 2 then 1 else 0 do -- rameaux
			local x, y, z = tige(0.3 + 0.18 * q)
			local b, l = a + (if q % 2 == 0 then 1 else -1) * h(0.6, 1.3), long * h(0.24, 0.38)
			tube(bois, {
				{ x, y, z, gros * 0.55, 0.85 },
				{ x + cos(b) * l * 0.4, y + l * 0.55, z + sin(b) * l * 0.4, gros * 0.4, 0.95 },
				{ x + cos(b) * l * 0.55, y + l, z + sin(b) * l * 0.55, 0.012, 1 },
			}, 3, { pas = 2 })
		end
	end
	if detail < 3 then
		local n = if detail == 1 then 12 else 6
		tube(
			blanc,
			{
				{ 0, -0.3, 0, e.R * 0.62, 0.9 },
				{ 0, 0.05, 0, e.R * 0.52, 0.96 },
				{ 0.05, 0.22, 0, e.R * 0.28, 1 },
				{ 0.05, 0.28, 0, 0.02, 1 },
			},
			n,
			{
				tours = 2,
				pas = 3,
				profil = function(b)
					return 1 + 0.14 * sin(b * 3 + 1)
				end,
			}
		)
	end
	return { bois, if detail < 3 then blanc else nil }
end

-- Jeune sapin : assez léger pour le sous-bois, avec le feuillage de son espèce.
function PORTS.pousse(e, detail, h)
	local m = maillage("feuillage")
	local H, R = e.H, e.R
	tube(
		m,
		{ { 0, -0.6, 0, 0.16 }, { 0, H * 0.5, 0, 0.1 }, { 0, H * 0.95, 0, 0.03 } },
		if detail == 1 then 6 else 3,
		{ zone = ECORCE, clair = 0.7 }
	)
	local etages = if detail == 1 then 11 elseif detail == 2 then 7 else 5
	for n = 0, etages - 1 do
		local s = n / (etages - 1)
		local y, nb = H * (0.06 + 0.86 * s ^ 0.92), if s > 0.75 then 4 else 6
		local depart = h(0, 6.28)
		for k = 0, nb - 1 do
			local a = depart + (k + h(-0.2, 0.2)) * 2 * pi / nb
			local long = R * ((1 - s) ^ 0.85 * 1.05 + 0.16) * h(0.82, 1.1)
			local pente = -0.12 + 0.75 * s
			rameau(
				m,
				0,
				y,
				0,
				cos(a) * cos(pente),
				sin(pente),
				sin(a) * cos(pente),
				long,
				long * 0.85 + 0.25,
				h(-0.3, 0.3),
				{
					cx = 0,
					cy = y - R * 0.8,
					cz = 0,
					c1 = 0.42,
					c2 = 0.85 + 0.15 * s,
					zone = 1 + (n + k) % 2,
					tombe = 0.18 * (1 - s),
					pas = if detail == 1 then 2 else 1,
					volume = 0.62,
					leve = 0.2,
				}
			)
		end
	end
	for k = 0, 1 do -- flèche
		rameau(m, 0, H * 0.86, 0, 0.02, 1, 0.02, H * 0.2, H * 0.1, k * pi / 2, {
			cx = 0,
			cy = H * 0.7,
			cz = 0,
			c1 = 0.8,
			c2 = 1,
		})
	end
	return { m }
end

-- Coussin de mousse, ou petit dôme de bruyère : bas, bosselé, posé au ras du sol.
function PORTS.coussin(e, detail, h)
	local m = maillage("mousse")
	local cotes = if detail == 1 then 14 else 8
	for k = 0, if detail == 1 then e.nb - 1 else 1 do
		local a, d = k * 2.39996, if k == 0 then 0 else e.R * h(0.8, 1.25)
		local r, g = e.R * (if k == 0 then 1 else h(0.35, 0.7)), h(0, 40)
		local x, z, H = cos(a) * d, sin(a) * d, e.H * (r / e.R) ^ 0.7
		tube(
			m,
			{
				{ x, -0.3, z, r * 1.02, 0.5 },
				{ x, H * 0.3, z, r, 0.7 },
				{ x, H * 0.72, z, r * 0.78, 0.9 },
				{ x, H * 0.95, z, r * 0.4, 1 },
				{ x, H, z, 0.02, 1 },
			},
			cotes,
			{
				tours = 2,
				pas = 2,
				profil = function(b, i)
					return 1 + 0.13 * sin(b * 3 + g) + 0.07 * sin(b * 7 + g * 2 + i)
				end,
			}
		)
	end
	return { m }
end

-- Termitière : cheminées de terre cuite soudées, cannelées par la pluie.
function PORTS.termitiere(e, detail, h)
	local m = maillage("terre")
	for k = 0, if detail == 1 then 6 elseif detail == 2 then 4 else 2 do
		local a, d = k * 2.39996, if k == 0 then 0 else e.R * h(0.5, 0.95)
		local x, z, H, g = cos(a) * d, sin(a) * d, e.H * (if k == 0 then 1 else h(0.3, 0.78)), h(0, 30)
		local gros = e.R * (if k == 0 then 0.8 else h(0.42, 0.6))
		local points, rangs = {}, if detail == 1 then 9 else 5
		for q = 0, rangs do
			local t = q / rangs
			points[q + 1] = {
				x * (1 - 0.3 * t) + sin(t * 5 + g) * 0.2 * t,
				t * H - 0.4,
				z * (1 - 0.3 * t) + cos(t * 6 + g) * 0.2 * t,
				if q == rangs then 0.03 else gros * (1.15 - 0.72 * t ^ 0.7 + 0.12 * sin(t * 13 + g)),
				0.55 + 0.45 * t,
			}
		end
		table.insert(points, #points, { points[rangs][1], H - 0.52, points[rangs][3], gros * 0.26, 1 }) -- bout arrondi
		tube(m, points, if detail == 1 then 14 else 7, {
			tours = 2,
			pas = 4,
			profil = function(b, i)
				return 1 + 0.13 * sin(b * 5 + g + i * 0.3) + 0.1 * sin(b * 3 - i * 0.8 + g)
			end,
		})
	end
	return { m }
end

-- Bouquet de bambous : cannes à nœuds qui s'écartent en gerbe, feuillage léger vers le haut.
function PORTS.bambou(e, detail, h)
	local H, R = e.H, e.R
	local bois = if detail == 1 then maillage("ecorce") else nil
	local vert = maillage("feuillage")
	local nb = if detail == 1 then 13 elseif detail == 2 then 9 else 6
	for k = 0, nb - 1 do
		local a, d = k * 2.39996 + h(-0.3, 0.3), R * 0.34 * sqrt((k + 0.3) / nb)
		local x0, z0, haut = cos(a) * d, sin(a) * d, H * h(0.72, 1)
		local ecart, r = R * h(0.2, 0.85), 0.34 * h(0.75, 1.15)
		local function axe(t)
			return x0 + cos(a) * ecart * t ^ 2.4, haut * t * (1 - 0.05 * t * t), z0 + sin(a) * ecart * t ^ 2.4
		end
		local points = {}
		local noeuds = if detail == 1 then 11 elseif detail == 2 then 4 else 2
		for n = 0, noeuds do
			local t = n / noeuds
			local x, y, z = axe(t)
			local q = r * (1 - 0.72 * t)
			if n == 0 then
				y = -0.8
			end
			if bois and n > 0 and n < noeuds then -- bourrelet clair de chaque nœud
				table.insert(points, { x, y - 0.1, z, q, 0.72 })
				table.insert(points, { x, y, z, q * 1.24, 1 })
				table.insert(points, { x, y + 0.1, z, q, 0.8 })
			else
				table.insert(points, { x, y, z, q, 0.9 })
			end
		end
		tube(bois or vert, points, if detail == 1 then 7 else 3, {
			zone = if bois then nil else ECORCE,
			pas = 5,
			clair = if bois then 1 else 0.85,
		})
		local rameaux = if detail == 1 then 9 elseif detail == 2 then 6 else 4
		for n = 0, rameaux - 1 do
			local t = 0.42 + 0.58 * (n + 0.5) / rameaux
			local x, y, z = axe(t)
			local b = n * 2.39996 + k
			local long = R * (if detail == 1 then 0.62 elseif detail == 2 then 0.85 else 1.15) * h(0.75, 1.1)
			for q = 0, if detail == 1 then 1 else 0 do
				rameau(
					vert,
					x,
					y,
					z,
					cos(b + q * 2.6),
					h(0.1, 0.55),
					sin(b + q * 2.6),
					long,
					long * 0.62,
					h(-0.9, 0.9),
					{
						cx = x0 * 0.4,
						cy = y - R * 0.5,
						cz = z0 * 0.4,
						c1 = 0.5 + 0.2 * t,
						c2 = 0.72 + 0.28 * t,
						zone = 1 + (n + q) % 2,
						pas = if detail == 1 then 2 else 1,
						tombe = 0.45,
						volume = 0.7,
					}
				)
			end
		end
	end
	return { bois, vert }
end

-- Arbre mort : tronc tordu, branches nues qui se divisent.
function PORTS.mort(e, detail, h)
	local H = e.H
	local m = maillage("ecorce")
	local function branche(x, y, z, dx, dy, dz, long, r, niveau)
		local n = if detail == 1 then 4 else 2
		local points = { { x, y, z, r, 0.9 } }
		for k = 1, n do
			dx, dy, dz = unite(dx + h(-0.32, 0.32), dy + h(-0.14, 0.2), dz + h(-0.32, 0.32))
			x, y, z = x + dx * long / n, y + dy * long / n, z + dz * long / n
			local t = k / n
			table.insert(points, { x, y, z, r * (1 - (if niveau == 0 then 0.5 else 0.72) * t), 1 })
			if niveau < (if detail == 3 then 1 else 3 - math.min(detail, 2) + 1) and (niveau > 0 or t > 0.45) then
				for _ = 1, if niveau == 0 then 2 else 1 do
					local a = h(0, 6.28)
					branche(
						x,
						y,
						z,
						dx + cos(a) * 1.1,
						dy * 0.5 + h(0, 0.5),
						dz + sin(a) * 1.1,
						long * h(0.42, 0.62),
						r * (1 - 0.6 * t) * 0.62,
						niveau + 1
					)
				end
			end
		end
		local b = points[#points]
		table.insert(points, { b[1] + dx * 0.05, b[2] + dy * 0.05, b[3] + dz * 0.05, 0.02, 0.9 }) -- bout fermé
		tube(m, points, if detail > 1 then 4 elseif niveau == 0 then 12 elseif niveau == 1 then 7 else 4, {
			tours = if niveau == 0 then 2 else 1,
			pas = 5,
			profil = if niveau == 0 and detail == 1
				then function(a, i)
					return 1 + max(0, 1 - (i - 1) / 1.5) * (0.5 + 0.4 * max(0, cos(a * 4))) + 0.06 * sin(a * 3 + i)
				end
				else nil,
		})
	end
	branche(0, -1, 0, h(-0.12, 0.12), 1, h(-0.12, 0.12), H * 0.72, H * 0.026 + 0.35, 0)
	return { m }
end

--------------------------------------------------------------------------------
-- Essences : formes et couleurs de départ. Une définition de monde peut tout changer.
--------------------------------------------------------------------------------

Nature.ESSENCES = {
	epicea = {
		port = "conifere",
		H = 50,
		R = 10.5,
		feuillage = {
			genre = "aiguilles",
			couleurs = { { 80, 100, 66 }, { 68, 90, 62 }, { 98, 114, 72 } },
			tige = { 78, 58, 42 },
		},
		ecorce = { genre = "ecailles", couleur = { 122, 100, 84 }, relief = 1.3 },
	},
	erable = {
		port = "feuillu",
		H = 38,
		R = 14,
		feuillage = {
			genre = "feuilles",
			forme = "lobe",
			long = 0.2,
			large = 0.46,
			couleurs = { { 92, 122, 48 }, { 74, 104, 42 }, { 116, 138, 56 } },
			tige = { 84, 66, 50 },
		},
		ecorce = { genre = "sillons", couleur = { 118, 102, 88 }, relief = 1.4 },
	},
	bouleau = {
		port = "feuillu",
		H = 40,
		R = 9.5,
		fourche = 0.5,
		bas = 0.3,
		masses = 12,
		masse = 0.5,
		gros = 0.62,
		pleure = 0.42,
		carre = 0.7,
		empattement = 0.35,
		feuillage = {
			genre = "feuilles",
			forme = "dent",
			long = 0.115,
			large = 0.42,
			nombre = 300,
			couleurs = { { 118, 140, 60 }, { 98, 124, 50 }, { 140, 154, 72 } },
			tige = { 92, 74, 62 },
		},
		ecorce = { genre = "bouleau", couleur = { 224, 220, 212 }, seconde = { 46, 42, 40 }, relief = 0.7 },
	},
	jungle = {
		port = "feuillu",
		H = 56,
		R = 19,
		fourche = 0.52,
		bas = 0.5,
		masses = 13,
		masse = 0.42,
		aplati = 0.62,
		gros = 1.2,
		contreforts = true,
		feuillage = {
			genre = "feuilles",
			forme = "lance",
			long = 0.24,
			large = 0.24,
			nombre = 170,
			couleurs = { { 62, 96, 42 }, { 48, 82, 40 }, { 88, 116, 48 } },
			tige = { 88, 74, 56 },
		},
		ecorce = { genre = "sillons", couleur = { 132, 118, 100 }, relief = 0.9 },
	},
	palmier = {
		port = "palmier",
		H = 31,
		R = 11.5,
		feuillage = {
			genre = "palme",
			couleurs = { { 88, 118, 50 }, { 72, 102, 44 }, { 116, 136, 62 } },
			tige = { 146, 142, 84 },
		},
		ecorce = { genre = "anneaux", couleur = { 150, 132, 108 }, relief = 1.1 },
	},
	bambou = {
		port = "bambou",
		H = 36,
		R = 9,
		feuillage = {
			genre = "feuilles",
			forme = "lance",
			long = 0.2,
			large = 0.15,
			nombre = 150,
			couleurs = { { 122, 152, 62 }, { 98, 132, 52 }, { 152, 172, 82 } },
			tige = { 142, 150, 84 },
		},
		ecorce = {
			genre = "roche",
			couleur = { 138, 162, 82 },
			seconde = { 176, 174, 104 },
			lichen = 0.4,
			relief = 0.2,
		},
	},
	mort = {
		port = "mort",
		H = 26,
		R = 9,
		ecorce = { genre = "sillons", couleur = { 134, 124, 114 }, relief = 1.4 },
	},
	cactus = {
		port = "cactus",
		H = 15,
		R = 3.5,
		ecorce = { genre = "cactus", couleur = { 104, 128, 82 }, seconde = { 226, 214, 176 }, relief = 0.8 },
	},
}

--[[
	Flore : plantes en volume, choisies par paysage dans def.nature.flore :
	  { { "tulipe", { Grass = 0.02 }, { couleur = … } }, … }  — densité par matériau, puis changements.
	`couleur` : la partie qui se voit (feuille, pétale, mousse, terre) ; `seconde` : nervure, cœur.
	`iles` : 1 = pousse par taches serrées ; 0 = un peu partout. `solide` : on ne la traverse pas.
]]
Nature.FLORE = {
	bananier = {
		port = "rosette",
		nb = 14,
		H = 7.8,
		R = 2.3,
		dresse = 1.42,
		couche = 0.72,
		coeur = 0.75,
		tombe = 1.05,
		plie = 0.3,
		profil = "large",
		pas = 6,
		couleur = { 74, 122, 44 },
		seconde = { 176, 190, 96 },
		large = 2.6,
	},
	agave = {
		port = "rosette",
		nb = 26,
		H = 2.7,
		R = 0.62,
		dresse = 1.45,
		couche = 0.22,
		coeur = 0.62,
		tombe = -0.25,
		plie = 0.55,
		profil = "pointe",
		couleur = { 116, 146, 118 },
		seconde = { 196, 206, 160 },
		large = 2,
	},
	aloes = {
		port = "rosette",
		nb = 20,
		H = 1.9,
		R = 0.4,
		dresse = 1.5,
		couche = 0.6,
		coeur = 0.7,
		tombe = -0.5,
		plie = 0.6,
		profil = "pointe",
		couleur = { 104, 132, 78 },
		seconde = { 214, 120, 70 },
		large = 1.4,
	},
	tulipe = {
		port = "corolles",
		forme = "tulipe",
		nb = 6,
		H = 2,
		R = 1.3,
		tige = 0.045,
		feuilles = 2,
		feuille = 0.78,
		largeur = 0.2,
		dresse = 1.25,
		corolle = 0.36,
		couleur = { 232, 66, 92 },
		seconde = { 250, 214, 120 },
		iles = 1,
		large = 0.6,
	},
	coquelicot = {
		port = "corolles",
		forme = "pavot",
		nb = 7,
		H = 1.8,
		R = 1.5,
		tige = 0.03,
		feuilles = 1,
		feuille = 0.45,
		largeur = 0.28,
		dresse = 0.9,
		corolle = 0.4,
		couleur = { 226, 52, 34 },
		seconde = { 44, 24, 26 },
		coeur = { 46, 54, 36 },
		iles = 1,
		large = 0.6,
	},
	tournesol = {
		port = "corolles",
		forme = "soleil",
		nb = 4,
		H = 5,
		R = 1.5,
		tige = 0.1,
		feuilles = 3,
		feuille = 0.26,
		largeur = 0.62,
		dresse = 0.5,
		tourne = 0.6,
		corolle = 1.05,
		couleur = { 246, 186, 34 },
		seconde = { 206, 116, 24 },
		coeur = { 82, 52, 30 },
		iles = 1,
		large = 1,
	},
	ble = {
		port = "touffe",
		H = 2.7,
		R = 1.8,
		couleurs = { { 214, 176, 88 }, { 190, 150, 70 }, { 234, 200, 116 } },
		epis = { 240, 206, 124 },
	},
	mousse = {
		port = "coussin",
		nb = 4,
		H = 0.85,
		R = 1.35,
		couleur = { 96, 126, 52 },
		seconde = { 146, 160, 74 },
		large = 1.2,
	},
	termitiere = {
		port = "termitiere",
		H = 6.4,
		R = 1.5,
		couleur = { 178, 112, 74 },
		seconde = { 120, 74, 50 },
		solide = true,
		large = 1.6,
	},
}
-- surface et finesse de chaque partie d'une plante de la flore
local PARTIES = {
	feuille = { "feuille", 0.6 },
	petale = { "petale", 0.3 },
	mousse = { "mousse", 0.9 },
	terre = { "roche", 1.4 },
}

-- Essence d'une espèce du monde : préréglage + changements écrits dans la définition.
function Nature.essence(e)
	local base = Nature.ESSENCES[e.essence]
	if not base then
		return nil
	end
	local r = table.clone(base)
	for cle, v in e.nature or {} do
		if type(v) == "table" and type(r[cle]) == "table" then
			local melange = table.clone(r[cle])
			for k, w in v do
				melange[k] = w
			end
			r[cle] = melange
		else
			r[cle] = v
		end
	end
	return r
end

--[[
	Tout ce qu'un monde doit fabriquer :
	  textures[nom] = { genre = "feuillage" | "matiere", o = réglages, cote }
	  modeles[nom]  = { essence, variante, textures = { feuillage = nom, ecorce = nom… } }
	Le sous-bois est décrit par def.nature.sols : { [matériau] = { { modele, densite }, … } }.
]]
function Nature.catalogue(def)
	local textures, modeles = {}, {}
	local nat = def.nature or {}
	for nom, e in def.especes or {} do
		local ess = Nature.essence(e)
		if ess then
			local lien = {}
			if ess.feuillage then
				local f = table.clone(ess.feuillage)
				f.graine, f.ecorce, f.neige = 7, ess.ecorce.couleur, if e.neige then 0.6 else f.neige
				textures["f_" .. nom] = { genre = "feuillage", o = f }
				lien.feuillage = "f_" .. nom
			end
			textures["e_" .. nom] = { genre = "matiere", o = ess.ecorce }
			lien.ecorce = "e_" .. nom
			for v = 1, 3 do
				modeles[`{nom}_{v}`] = { essence = ess, graine = v * 31 + #nom, textures = lien }
			end
			if ess.feuillage and ess.port ~= "palmier" and ess.port ~= "conifere" and ess.port ~= "bambou" then
				modeles["buisson_" .. nom] = {
					essence = { port = "buisson", H = 3.4, R = 3.2 },
					graine = 5,
					textures = lien,
				}
			end
			if ess.port ~= "palmier" and ess.port ~= "cactus" and ess.port ~= "bambou" then
				modeles["chicot_" .. nom] =
					{ essence = { port = "chicot", H = 2, R = 1.3 }, graine = 12, textures = lien }
			end
			if ess.port ~= "bambou" then
				modeles["souche_" .. nom] =
					{ essence = { port = "souche", H = 17, R = 1.15 }, graine = 9, textures = lien }
			end
		end
	end
	local roche = nat.roche or {}
	textures.roche = {
		genre = "matiere",
		o = {
			genre = roche.genre or "roche",
			couleur = roche.couleur or { 128, 126, 122 },
			seconde = roche.lichen or { 146, 148, 112 },
			lichen = roche.force,
			relief = roche.relief or 1.5,
		},
		cote = 512,
	}
	for v = 1, 4 do
		modeles["rocher_" .. v] = {
			essence = { port = "rocher", forme = v, plans = 10 + v * 2, haut = if v == 4 then 1.5 else 1 },
			graine = v * 13,
			textures = { roche = "roche" },
		}
	end
	local h = nat.herbe or {}
	textures.herbe = {
		genre = "feuillage",
		o = {
			genre = "herbe",
			graine = 3,
			couleurs = h.couleurs or { { 104, 124, 58 }, { 88, 108, 50 }, { 128, 138, 72 } },
			tige = { 90, 90, 50 },
			epis = h.epis,
			fleurs = h.fleurs or { { 236, 234, 226 }, { 214, 178, 70 }, { 150, 110, 176 } },
		},
	}
	textures.fougere = {
		genre = "feuillage",
		o = {
			genre = "fougere",
			graine = 4,
			couleurs = nat.fougere or { { 84, 116, 46 }, { 70, 100, 42 }, { 106, 130, 56 } },
			tige = { 96, 84, 48 },
		},
	}
	local taille = h.hauteur or 1.9
	modeles.touffe = { essence = { port = "touffe", H = taille, R = 1.7 }, graine = 2, textures = { herbe = "herbe" } }
	modeles.fleurs = {
		essence = { port = "touffe", H = taille * 0.95, R = 1.8, fleuri = true },
		graine = 6,
		textures = { herbe = "herbe" },
	}
	-- tapis fleuri (lavande, bruyère…) sur le matériau `nat.massif.sol`
	if nat.massif then
		local f = nat.massif
		textures.massif = {
			genre = "feuillage",
			o = {
				genre = "herbe",
				graine = 21,
				couleurs = f.couleurs,
				tige = { 90, 90, 50 },
				floraison = f.fleurs,
				fleurs = f.fleurs,
			},
		}
		modeles.massif = {
			essence = { port = "touffe", H = f.hauteur or 2.2, R = 1.9 },
			graine = 22,
			textures = { herbe = "massif" },
		}
	end
	-- bords d'eau : roseaux, et nénuphars là où la définition les demande
	textures.epi = { genre = "matiere", o = { genre = "mousse", couleur = { 112, 74, 46 }, relief = 0.5 }, cote = 64 }
	modeles.roseau = {
		essence = { port = "massette", H = 5.4, R = 1.5 },
		graine = 11,
		textures = { herbe = "herbe", epi = "epi" },
	}
	if nat.nenuphars then
		textures.nenuphar = {
			genre = "matiere",
			o = { genre = "roche", couleur = { 62, 88, 54 }, seconde = { 88, 110, 64 }, relief = 0.3 },
		}
		modeles.nenuphar =
			{ essence = { port = "nenuphar", H = 0.2, R = 3.4 }, graine = 14, textures = { feuille = "nenuphar" } }
	end
	if nat.rivage then -- bord de mer : laisse de marée et oyats
		local function matiere(genre, couleur, seconde, relief)
			return {
				genre = "matiere",
				o = { genre = genre, couleur = couleur, seconde = seconde, relief = relief },
				cote = 64,
			}
		end
		textures.varech = matiere("feuille", { 96, 84, 40 }, { 70, 58, 30 }, 0.5)
		textures.nacre = matiere("petale", { 214, 198, 176 }, { 186, 158, 132 }, 0.3)
		textures.coquille = matiere("petale", { 206, 128, 104 }, { 222, 176, 150 }, 0.3)
		textures.etoile = matiere("mousse", { 226, 112, 62 }, nil, 0.9)
		textures.flotte = matiere("sillons", { 168, 154, 136 }, nil, 0.4)
		textures.oyat = {
			genre = "feuillage",
			o = {
				genre = "herbe",
				graine = 27,
				couleurs = { { 156, 164, 104 }, { 176, 174, 116 }, { 132, 146, 94 } },
				tige = { 170, 156, 104 },
				epis = { 208, 188, 134 },
			},
		}
		modeles.varech = { essence = { port = "varech", R = 1.7 }, graine = 24, textures = { varech = "varech" } }
		modeles.coquillages = {
			essence = { port = "coquillages", R = 0.95 },
			graine = 25,
			textures = { nacre = "nacre", coquille = "coquille" },
		}
		modeles.etoile =
			{ essence = { port = "etoile", R = 0.95, H = 0.34 }, graine = 26, textures = { etoile = "etoile" } }
		modeles.boisflotte =
			{ essence = { port = "boisflotte", R = 0.42, H = 8 }, graine = 28, textures = { ecorce = "flotte" } }
		modeles.oyat = { essence = { port = "touffe", H = 2.8, R = 1.3 }, graine = 29, textures = { herbe = "oyat" } }
	end
	if nat.hiver then -- étendues de neige : congères, tiges rouges, jeunes sapins
		textures.congere = {
			genre = "matiere",
			o = { genre = "mousse", couleur = { 246, 249, 254 }, seconde = { 236, 242, 252 }, relief = 0.06 },
			cote = 64,
		}
		textures.cornouiller =
			{ genre = "matiere", o = { genre = "sillons", couleur = { 138, 42, 40 }, relief = 0.3 }, cote = 64 }
		modeles.congere = {
			essence = { port = "congere", H = 1.15, R = 2.6, hiver = true },
			graine = 31,
			textures = { neige = "congere" },
		}
		modeles.cornouiller = {
			essence = { port = "cornouiller", H = 3.4, R = 1.5, nb = 13, hiver = true },
			graine = 32,
			textures = { ecorce = "cornouiller", neige = "congere" },
		}
		local especes = {}
		for nom, e in def.especes or {} do
			local ess = Nature.essence(e)
			if ess and ess.port == "conifere" then
				table.insert(especes, (if e.neige then "0" else "1") .. nom) -- une espèce enneigée d'abord
			end
		end
		table.sort(especes)
		if especes[1] then
			modeles.pousse = {
				essence = { port = "pousse", H = 7, R = 2.3, hiver = true },
				graine = 33,
				textures = { feuillage = "f_" .. string.sub(especes[1], 2) },
			}
		end
	end
	if nat.champignons ~= false then
		textures.pied =
			{ genre = "matiere", o = { genre = "roche", couleur = { 226, 214, 190 }, relief = 0.3 }, cote = 128 }
		textures.chapeau = {
			genre = "matiere",
			o = {
				genre = "roche",
				couleur = nat.champignons or { 176, 70, 44 },
				seconde = { 214, 150, 104 },
				relief = 0.3,
			},
			cote = 128,
		}
		modeles.champignons = {
			essence = { port = "champignons", H = 1, R = 0.62 },
			graine = 15,
			textures = { pied = "pied", chapeau = "chapeau" },
		}
	end
	modeles.fougere = { essence = { port = "fougere", H = 2.4, R = 3 }, graine = 8, textures = { fougere = "fougere" } }
	local flore = {} -- [matériau] = { { modèle, densité, îles }, … }
	for rang, f in nat.flore or {} do
		local ess = table.clone(Nature.FLORE[f[1]])
		for cle, v in f[3] or {} do
			ess[cle] = v
		end
		local nom, lien = `flore{rang}_{f[1]}`, {}
		if ess.port == "corolles" then
			textures.tige = {
				genre = "matiere",
				o = {
					genre = "feuille",
					couleur = nat.tige or { 92, 128, 56 },
					seconde = { 150, 176, 96 },
					relief = 0.4,
				},
				cote = 64,
			}
			textures["c_" .. nom] = {
				genre = "matiere",
				o = { genre = "mousse", couleur = ess.coeur or { 230, 190, 80 }, relief = 0.8 },
				cote = 64,
			}
			lien.tige, lien.coeur, lien.petale = "tige", "c_" .. nom, "p_" .. nom
		end
		local partie = ({ rosette = "feuille", corolles = "petale", coussin = "mousse", termitiere = "terre" })[ess.port]
		lien[partie or "herbe"] = "p_" .. nom
		textures["p_" .. nom] = if not partie
			then {
				genre = "feuillage",
				o = { genre = "herbe", graine = 23, couleurs = ess.couleurs, tige = { 150, 126, 70 }, epis = ess.epis },
			}
			else {
				genre = "matiere",
				o = {
					genre = PARTIES[partie][1],
					couleur = ess.couleur,
					seconde = ess.seconde,
					relief = ess.relief or PARTIES[partie][2],
				},
				cote = 128,
			}
		modeles[nom] = { essence = ess, graine = 40 + rang, textures = lien }
		ess.hiver = ess.hiver or f[2].Snow ~= nil -- la seule qui ait le droit de toucher la neige
		for sol, densite in f[2] do
			flore[sol] = flore[sol] or {}
			table.insert(flore[sol], { nom, densite, ess.iles or 0 })
		end
	end
	-- monde à neiges : rien de vert contre la neige, sauf les plantes faites pour elle (essence.hiver)
	local neige = (def.couleurs or {}).Snow ~= nil
	return { textures = textures, modeles = modeles, flore = flore, neige = neige, froid = {}, froids = 0 }
end

function Nature.texture(t)
	return if t.genre == "feuillage" then Nature.feuillage(t.o, t.cote) else Nature.matiere(t.o, t.cote)
end

-- Maillages d'un modèle à un niveau de détail (1 à 3) ; `texture` devient le nom du catalogue.
function Nature.modele(m, detail: number)
	local parties = {}
	for _, p in PORTS[m.essence.port](m.essence, detail, suite(m.graine)) do
		if p and #p.t > 0 then
			p.texture = m.textures[p.texture]
			table.insert(parties, p)
		end
	end
	return parties
end

--[[
	Couleur à donner au terrain pour voir celle qu'on a choisie. Le vrai Roblox assombrit l'herbe et le
	grès de moitié et rend les terres plus vives (nuancier et captures dans Studio, 23/12/2026) :
	`clair` éclaircit, `gris` retire de la couleur.
]]
local SOLS_REELS = {
	Grass = { clair = 1.24, gris = 0.08 },
	LeafyGrass = { clair = 1.2, gris = 0.12 },
	Sandstone = { clair = 1.18, gris = 0.15 },
	Cobblestone = { clair = 1.1, gris = 0.1 },
	Ground = { clair = 1.06, gris = 0.25 },
}
function Nature.teinteSol(nom: string, c)
	local r = SOLS_REELS[nom]
	if not r then
		return c
	end
	-- un tapis qui n'est pas vert (lavande) vire au bleu vif : on retire davantage de couleur
	local gris = if nom == "LeafyGrass" and c[2] < max(c[1], c[3]) then 0.45 else r.gris
	local moyen = (c[1] + c[2] + c[3]) / 3
	local v = {}
	for k = 1, 3 do
		v[k] = floor(clamp((c[k] + (moyen - c[k]) * gris) * r.clair, 0, 255) + 0.5)
	end
	return v
end

-- Modèle d'un arbre de Relief (R.arbres) et son agrandissement horizontal et vertical.
function Nature.arbre(def, _cat, a)
	local ess = Nature.essence(def.especes[a.espece])
	local variante = 1 + floor(grain(floor(a.x), floor(a.z), def.graine) * 3)
	local ey = a.hauteur / ess.H
	-- la largeur suit la hauteur, sans déformer l'arbre de plus d'un quart
	return `{a.espece}_{variante}`, clamp(a.rayon / ess.R, ey * 0.78, ey * 1.25), ey
end

--------------------------------------------------------------------------------
-- Semis du sous-bois : toujours le même pour un monde, sans rien garder en mémoire
--------------------------------------------------------------------------------

Nature.CARREAU = 32
Nature.DISTANCES = { 130, 420 } -- niveaux de détail 1 → 2 → 3, en studs

local SOLS = {
	Grass = {
		{ "touffe", 0.62 },
		{ "fleurs", 0.1 },
		{ "rocher", 0.012 },
		{ "champignons", 0.003 },
		{ "chicot", 0.001 },
	},
	LeafyGrass = {
		{ "touffe", 0.3 },
		{ "fougere", 0.2 },
		{ "buisson", 0.03 },
		{ "souche", 0.005 },
		{ "chicot", 0.005 },
		{ "champignons", 0.014 },
		{ "rocher", 0.02 },
	},
	Ground = { { "touffe", 0.1 }, { "rocher", 0.05, 0 } }, -- sentiers : des cailloux, jamais d'obstacle
	Mud = { { "fougere", 0.1 }, { "rocher", 0.03 } },
	Slate = { { "rocher", 0.05 }, { "touffe", 0.05 } },
	Rock = { { "rocher", 0.05 } },
}

-- Tapis fleuri : serré, avec quelques pierres.
local MASSIF = { { "massif", 0.74 }, { "rocher", 0.008 } }

-- Coupées court autour du départ.
local TONDUES = { massif = true, touffe = true, fleurs = true }

-- Berge : roseaux par bouquets et galets, à la place de l'herbe ordinaire.
local BERGE = { { "roseau", 0.46 }, { "rocher", 0.07, 0 }, { "touffe", 0.12 } }

--[[
	Bord de mer (def.nature.rivage = matière de la grève) : pas de plantes d'étang dans l'eau salée. Au ras de l'eau,
	ce que la marée dépose ; plus haut sur le sable, des oyats par bouquets et du bois flotté.
]]
local LAISSE = { { "varech", 0.1 }, { "coquillages", 0.05 }, { "etoile", 0.014 }, { "rocher", 0.05, 0 } }
local DUNE = { { "oyat", 0.2 }, { "boisflotte", 0.008 }, { "coquillages", 0.02 }, { "rocher", 0.02, 0 } }
local ESTRAN = { { "varech", 0.1 }, { "rocher", 0.09 } } -- rochers de la côte
local COTE = { Slate = ESTRAN, Rock = ESTRAN, Basalt = ESTRAN, Limestone = ESTRAN }
local SEMIS_EGAL = { [BERGE] = true, [MASSIF] = true, [LAISSE] = true, [DUNE] = true, [ESTRAN] = true }

-- Étendue de neige (def.nature.hiver) : `cornouiller` et `pousse` poussent par bouquets.
local HIVER = { { "congere", 0.016 }, { "cornouiller", 0.03 }, { "pousse", 0.012 }, { "rocher", 0.01, 0.6 } }
local BOUQUETS = { oyat = true, cornouiller = true, pousse = true }

-- Niveau de l'eau la plus proche d'un point (lac ou mer), ou nil.
local function niveauEau(def, x, z)
	for _, lac in def.lacs or {} do
		if (x - lac.x) ^ 2 + (z - lac.z) ^ 2 < (lac.r * 1.4) ^ 2 then
			return lac.y
		end
	end
	return def.mer
end

-- Maisons du monde (attribut « Emprises ») et sentiers à garder nets (« Sentiers ») :
-- { x, z, cos, sin, demi-longueur, avant, arrière }.
function Nature.emprises(texte: string?, sentiers: string?)
	local liste = {}
	for _, e in string.split(`{texte or ""};{sentiers or ""}`, ";") do
		local v = {}
		for _, n in string.split(e, ",") do
			table.insert(v, tonumber(n))
		end
		if #v == 6 then
			table.insert(liste, { v[1], v[2], math.cos(v[3]), math.sin(v[3]), v[4], v[5], v[6] })
		end
	end
	return liste
end

-- Sentiers du bord de mer et de la neige, au format des emprises : leur sol y ressemble à la grève,
-- donc algues, oyats et congères y pousseraient en plein passage. Même texte que l'attribut « Sentiers ».
function Nature.sentiers(R): string
	local def, liste = R.def, {}
	local nat = def.nature or {}
	if not nat.rivage and not nat.hiver then
		return ""
	end
	local function enneige(a, vx, vz, cote) -- de la neige sur le sentier ou contre ses bords
		for bout = 0, 1, 0.25 do
			for bord = -1, 1 do
				local x, z = a.x + vx * bout + vz * cote * bord, a.z + vz * bout - vx * cote * bord
				local _, _, _, _, matiere = R.surface(x, z)
				if matiere == "Snow" then
					return true
				end
			end
		end
		return false
	end
	for _, points in R.chemins do
		for k = 1, #points - 1 do
			local a, b = points[k], points[k + 1]
			local vx, vz = b.x - a.x, b.z - a.z
			local long = sqrt(vx * vx + vz * vz)
			if long > 0.1 and not (a.pont and b.pont) then
				local x, z = (a.x + b.x) / 2, (a.z + b.z) / 2
				local cote = points.largeur * 1.4 / long
				local plage = nat.rivage and def.mer and math.min(a.y, b.y) - def.mer < 9
				if plage or nat.hiver and enneige(a, vx, vz, cote) then
					local demi, bout = points.largeur * 0.9, long / 2 + 1
					table.insert(
						liste,
						string.format("%.1f,%.1f,%.3f,%.1f,%.1f,%.1f", x, z, math.atan2(vx, vz), demi, bout, bout)
					)
				end
			end
		end
	end
	return table.concat(liste, ";")
end

-- Un objet de rayon r posé en (x, z) mordrait-il sur une maison ou un sentier gardé net ?
function Nature.occupe(emprises, x, z, r): boolean
	for _, e in emprises or {} do
		local dx, dz = x - e[1], z - e[2]
		if dx * dx + dz * dz < 900 then
			local a, b = dx * e[3] - dz * e[4], dx * e[4] + dz * e[3] -- repère de la maison, avant vers -Z
			if math.abs(a) < e[5] + r and b > -e[6] - r and b < e[7] + r then
				return true
			end
		end
	end
	return false
end

local FROID = { Snow = true, Glacier = true, Ice = true }
-- Feuillage le plus large de chaque sorte, à l'échelle 1 (les autres tiennent dans 2,7 studs).
local ETALE = { buisson = 4, souche = 9, roseau = 4.7, bananier = 7 }
--[[
	Dit si une plante toucherait la neige. Le sol est lu aux nœuds d'une grille, une seule fois par
	nœud : `cat.froid` les garde d'un carreau à l'autre (chaque lecture est un rayon sur l'écran du
	joueur). Un sol pas encore arrivé n'y est jamais noté : il sera relu au carreau suivant.
]]
local MEMOIRE_FROID = 30000 -- nœuds gardés, puis on repart de zéro
local function guetteurDeNeige(cat, sol, maille)
	local absents = {}
	if cat.maille ~= maille then -- une autre grille : ses nœuds ne sont pas au même endroit
		cat.froid, cat.froids, cat.maille = {}, 0, maille
	end
	return function(x, z, nom, echelle)
		local large = ETALE[string.match(nom, "^flore%d+_(%a+)") or string.match(nom, "^%a+")] or 2.7
		local r = max(3.5, large * echelle + 3) -- jusqu'aux nœuds qui entourent le feuillage
		for a = math.ceil((x - r) / maille), floor((x + r) / maille) do
			for b = math.ceil((z - r) / maille), floor((z + r) / maille) do
				local px, pz = a * maille, b * maille
				if (px - x) ^ 2 + (pz - z) ^ 2 <= r * r then
					local cle = a * 65536 + b
					local froid = cat.froid[cle]
					if froid == nil and not absents[cle] then
						local _, _, _, _, matiere = sol(px, pz)
						if matiere then
							if cat.froids >= MEMOIRE_FROID then
								table.clear(cat.froid)
								cat.froids = 0
							end
							froid = FROID[matiere] or false
							cat.froid[cle] = froid
							cat.froids += 1
						else
							absents[cle] = true
						end
					end
					if froid then
						return true
					end
				end
			end
		end
		return false
	end
end

local LARGEUR = {
	congere = 5,
	pousse = 2.2,
	cornouiller = 1.5,
	boisflotte = 4,
	rocher = 1.5,
	buisson = 2.4,
	souche = 1.4,
	chicot = 1.2,
	fougere = 1.2,
} -- pour échelle 1

--[[
	Plantes et rochers d'un carreau de 32 × 32 studs. `sol(x, z)` renvoie hauteur, normale
	(nx, ny, nz) et matériau, ou nil. `def.emprises` : maisons à contourner. `part` (0 à 1) éclaircit le semis sur un petit appareil.
	Renvoie { modele, x, y, z, tour, echelle, nx, ny, nz }.
]]
function Nature.semis(def, cat, i, j, sol, part: number?)
	local nat = def.nature or {}
	local sols = nat.sols or SOLS
	local tapis = nat.massif and nat.massif.sol
	local depart = nil
	for _, l in def.lieux or {} do
		depart = if l.cle == "depart" then l else depart
	end
	local g = def.graine
	local pas = nat.pas or 3.4
	local nb = floor(Nature.CARREAU / pas)
	pas = Nature.CARREAU / nb
	local contreLaNeige = guetteurDeNeige(cat, sol, if part and part < 1 then 4 else 2.5) -- téléphone : grille large
	local liste = {}
	for a = 0, nb - 1 do
		for b = 0, nb - 1 do
			local ci, cj = i * nb + a, j * nb + b
			local tirage = grain(ci, cj, g + 1)
			if tirage < 0.9 and (not part or grain(ci, cj, g + 2) < part) then
				local x = (ci + grain(ci, cj, g + 3)) * pas
				local z = (cj + grain(ci, cj, g + 4)) * pas
				local y, nx, ny, nz, matiere = sol(x, z)
				local choix = y and (if matiere == tapis then MASSIF else sols[matiere])
				local eau = niveauEau(def, x, z)
				local dense = 1
				local salee = nat.rivage and eau == def.mer
				if salee then
					if y and matiere == nat.rivage and y - eau < 6 then
						choix = if y - eau < 1.7 then LAISSE else DUNE
						dense = clamp(math.noise(x / 24, z / 24, g + 0.5) * 6, 0.1, 1.8) -- les oyats, par bouquets
					elseif y and y - eau < 2.8 and COTE[matiere] then
						choix = COTE[matiere]
					end
				elseif y and eau and y - eau < 2.8 and choix and nat.roseaux ~= false then
					choix = BERGE
					dense = if math.noise(x / 34, z / 34, g + 0.5) > 0.02 then 1.3 else 0.12
				elseif not y and eau and cat.modeles.nenuphar and tirage < 0.05 then
					-- eau calme, à quelques pas du bord seulement
					if sol(x + 14, z) or sol(x - 14, z) or sol(x, z + 14) or sol(x, z - 14) then
						table.insert(liste, {
							modele = "nenuphar",
							x = x,
							y = eau,
							z = z,
							tour = grain(ci, cj, g + 8) * 2 * pi,
							echelle = 0.8 + 0.5 * grain(ci, cj, g + 5),
							nx = 0,
							ny = 1,
							nz = 0,
						})
					end
				end
				if matiere == "Snow" and nat.hiver and not choix then
					choix = HIVER
					dense = clamp((math.noise(x / 30, z / 30, g + 0.5) + 0.1) * 5, 0, 2)
				end
				if y and matiere and not (SEMIS_EGAL[choix] and choix ~= MASSIF) then -- plante propre au paysage : elle prend la place de l'herbe
					local de = grain(ci, cj, g + 9)
					for rang, f in cat.flore[matiere] or {} do
						local dens = f[2]
						if f[3] > 0 then -- par taches : rien entre elles, serrées dedans
							dens *= clamp((math.noise(x / 21 + rang * 7.3, z / 21, g * 0.1 + rang) - 0.12) * 10, 0, 3)
						end
						if de < dens then
							choix = { { f[1], 1 } }
							tirage = 0
							break
						end
						de -= dens
					end
				end
				if choix then
					-- l'herbe pousse par plaques : dense ici, rase là
					local plaque = clamp(0.75 + math.noise(x / 26 + g, z / 26, 0.5) * 1.5, 0.12, 1.25)
					local cumul = 0
					for _, q in choix do
						local nom, dens = q[1], q[2] * (if choix == BERGE or BOUQUETS[nom] then dense else 1)
						local regulier = nom == "rocher" or nom == "souche" or choix == HIVER or SEMIS_EGAL[choix]
						cumul += if regulier then dens else dens * plaque
						if tirage < cumul then
							local r = grain(ci, cj, g + 5)
							local echelle = 0.7 + 0.65 * r
							if TONDUES[nom] and depart then -- ras au village : on voit ses pieds et le chemin
								local loin = sqrt((x - depart.x) ^ 2 + (z - depart.z) ^ 2) / depart.r
								echelle *= clamp(0.5 + (loin - 0.8) * 1.25, 0.5, 1)
							end
							if nom == "rocher" then
								echelle = 0.35 + 3.4 * r ^ 5 * (q[3] or 1) + 0.5 * r
								nom = "rocher_" .. (1 + floor(grain(ci, cj, g + 6) * 4))
							elseif nom == "buisson" or nom == "souche" or nom == "chicot" then
								local especes = {}
								for cle in cat.modeles do
									if string.sub(cle, 1, #nom + 1) == nom .. "_" then
										table.insert(especes, cle)
									end
								end
								table.sort(especes)
								nom = especes[1 + floor(grain(ci, cj, g + 7) * #especes)]
							end
							if
								nom
								and cat.modeles[nom]
								and ny > (if string.sub(nom, 1, 6) == "rocher" then 0.6 else 0.62)
								and not Nature.occupe(
									def.emprises,
									x,
									z,
									(cat.modeles[nom].essence.large or LARGEUR[string.match(nom, "^%a+")] or 0.3)
										* echelle
								)
								and (
									string.sub(nom, 1, 6) == "rocher"
									or not cat.neige
									or cat.modeles[nom].essence.hiver
									or not contreLaNeige(x, z, nom, echelle)
								)
							then
								table.insert(liste, {
									modele = nom,
									x = x,
									-- en pente, un rocher s'enfonce : son bord bas ne reste jamais en l'air
									y = if string.sub(nom, 1, 6) == "rocher" then y - 1.1 * (1 - ny) * echelle else y,
									z = z,
									tour = grain(ci, cj, g + 8) * 2 * pi,
									echelle = echelle,
									nx = nx,
									ny = ny,
									nz = nz,
								})
							end
							break
						end
					end
				end
			end
		end
	end
	return liste
end

return Nature
