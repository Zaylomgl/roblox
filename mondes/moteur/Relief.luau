--!native
--!optimize 2
--[[
	Moteur de relief : transforme la définition d'un monde en vrai Terrain Roblox.

	Module PUR (aucun service Roblox) : le même code sert
	- à la construction hors de Roblox (poser maisons et arbres au bon niveau, vérifier
	  les chemins, dessiner l'aperçu) ;
	- dans le jeu, au démarrage du serveur, où il remplit le Terrain (R.ecrire).
	Les deux donnent exactement le même paysage : tout dépend de math.noise et de la graine.

	Une définition fournit surtout trois fonctions :
	  forme(x, z, N)                     hauteur brute du sol
	  matiere(x, z, h, pente, N, px, pz) matériau de Terrain (px, pz : sens de la montée)
	  foret(x, z, h, pente, N)           densité d'arbres (0 à 1) et espèce
	Le moteur ajoute par-dessus : replats des lieux, sentiers à pente douce, lacs, volumes
	(arches, grottes, pitons) et arbres.
]]

local Relief = {}

local VOXEL = 4 -- taille d'un voxel de Terrain, imposée par Roblox
local COTE = 32 -- colonnes par bloc écrit
local BLOC = VOXEL * COTE
local CASE = 128 -- côté des cases de l'index des chemins et des lieux
local PAS_CHEMIN = 16
local PENTE_CHEMIN = 0.5 -- montée maximale d'un sentier (environ 27°)
local MARGE = 110 -- largeur maximale du raccord entre un sentier et la pente

Relief.VOXEL, Relief.BLOC, Relief.PENTE_CHEMIN = VOXEL, BLOC, PENTE_CHEMIN

local bruit, floor, min, max, abs, sqrt = math.noise, math.floor, math.min, math.max, math.abs, math.sqrt
local clamp = math.clamp

--------------------------------------------------------------------------------
-- Boîte à outils de bruit, passée aux définitions
--------------------------------------------------------------------------------

local function outils(graine: number)
	local N = {}
	local dx, dz = (graine * 137.31) % 911, (graine * 71.77) % 877

	function N.bruit(x, z, taille, canal)
		return bruit(x / taille + dx, z / taille + dz, (canal or 0) * 17.3 + 0.5)
	end

	-- Bruit à plusieurs échelles : collines naturelles. Environ -1 à 1.
	function N.collines(x, z, taille, octaves, canal)
		local total, ampleur, c = 0, 0.55, (canal or 0) * 17.3 + 0.5
		local px, pz = x / taille + dx, z / taille + dz
		for _ = 1, octaves do
			total += bruit(px, pz, c) * ampleur
			px, pz, ampleur, c = px * 2.03 + 5.1, pz * 2.03 + 3.7, ampleur * 0.48, c + 3.1
		end
		return total * 1.7
	end

	-- Crêtes de montagne : arêtes vives, vallées douces. De 0 à 1.
	function N.cretes(x, z, taille, octaves, canal)
		local total, ampleur, poids, c = 0, 0.5, 1, (canal or 0) * 17.3 + 0.5
		local px, pz = x / taille + dx, z / taille + dz
		local rond = 0.13 -- les grandes arêtes sont usées, les petites restent vives : sinon, des aiguilles
		for _ = 1, octaves do
			local n = bruit(px, pz, c)
			local v = 1 - (sqrt(n * n + rond * rond) - rond) * 1.9
			rond *= 0.45
			v = max(0, v)
			v = v * v * poids
			poids = clamp(v * 1.7, 0, 1) -- les détails se concentrent sur les hauteurs, comme l'érosion
			total += v * ampleur
			px, pz, ampleur, c = px * 2.07 + 1.9, pz * 2.07 + 7.3, ampleur * 0.5, c + 3.1
		end
		return total
	end

	-- Déforme les coordonnées : casse les formes trop régulières.
	function N.tordre(x, z, taille, force, canal)
		local c = canal or 0
		return x + N.bruit(x, z, taille, c + 11) * force, z + N.bruit(x, z, taille, c + 12) * force
	end

	-- Passage doux de 0 à 1 entre a et b.
	function N.lisse(a, b, v)
		local t = clamp((v - a) / (b - a), 0, 1)
		return t * t * (3 - 2 * t)
	end

	-- Marches de falaise (canyons, mesas) : `raideur` 0 = pente, 1 = marches nettes.
	function N.marches(h, hauteur, raideur)
		local k = h / hauteur
		local base = floor(k)
		local f = k - base
		local m = clamp((f - 0.5) / max(0.02, 1 - raideur) + 0.5, 0, 1)
		return (base + f * (1 - raideur) + m * raideur) * hauteur
	end

	-- Gradins naturels : talus d'éboulis, paroi, puis corniche plate.
	function N.gradins(h, hauteur)
		local k = h / hauteur
		local base = floor(k)
		local f = k - base
		local m = if f < 0.45
			then f / 0.45 * 0.34
			elseif f < 0.6 then 0.34 + (f - 0.45) / 0.15 * 0.62
			else 0.96 + (f - 0.6) * 0.1
		return (base + m) * hauteur
	end

	function N.hasard(i, j, canal)
		local v = math.sin(i * 127.1 + j * 311.7 + graine * 0.713 + (canal or 0) * 74.7) * 43758.5453
		return v - floor(v)
	end

	-- Distance d'un point à une ligne brisée { {x, z}, … }, et avancement 0..1 le long de celle-ci.
	function N.versLigne(x, z, points)
		local mieux, avance = math.huge, 0
		local nb = #points - 1
		for i = 1, nb do
			local a, b = points[i], points[i + 1]
			local vx, vz = b[1] - a[1], b[2] - a[2]
			local t = clamp(((x - a[1]) * vx + (z - a[2]) * vz) / (vx * vx + vz * vz), 0, 1)
			local ex, ez = x - a[1] - vx * t, z - a[2] - vz * t
			local d = ex * ex + ez * ez
			if d < mieux then
				mieux, avance = d, (i - 1 + t) / nb
			end
		end
		return sqrt(mieux), avance
	end

	return N
end
Relief.outils = outils
Relief.MAISONS = { village = 6, hameau = 5, port = 5, bourg = 7 } -- maisons en cercle autour de la place

--------------------------------------------------------------------------------
-- Volumes : distance signée (négative à l'intérieur) d'un point à une forme
--------------------------------------------------------------------------------

local DISTANCES = {
	-- Boule aplatie ou étirée.
	ellipsoide = function(f, x, y, z)
		local ex, ey, ez = (x - f.x) / f.rx, (y - f.y) / f.ry, (z - f.z) / (f.rz or f.rx)
		return (sqrt(ex * ex + ey * ey + ez * ez) - 1) * min(f.rx, f.ry, f.rz or f.rx)
	end,
	-- Cône pointe en haut (sapin, piton) : rayon rx au pied, r2 au sommet, hauteur ry.
	cone = function(f, x, y, z)
		local t = clamp((y - f.y) / f.ry, 0, 1)
		local d = sqrt((x - f.x) ^ 2 + (z - f.z) ^ 2)
		local r = f.rx + (f.r2 - f.rx) * t ^ (f.courbe or 1)
		if f.etages then -- étages de branches d'un conifère
			r *= 0.72 + 0.42 * (1 - (t * f.etages) % 1)
		end
		return max(d - r, f.y - y, y - f.y - f.ry)
	end,
	-- Tube entre deux points (grotte, tronc) de rayon rx à r2.
	tube = function(f, x, y, z)
		local vx, vy, vz = f.x2 - f.x, f.y2 - f.y, f.z2 - f.z
		local px, py, pz = x - f.x, y - f.y, z - f.z
		local t = clamp((px * vx + py * vy + pz * vz) / (vx * vx + vy * vy + vz * vz), 0, 1)
		return sqrt((px - vx * t) ^ 2 + (py - vy * t) ^ 2 + (pz - vz * t) ^ 2) - (f.rx + (f.r2 - f.rx) * t)
	end,
	-- Arche : demi-anneau debout, tourné de `cap`, d'ouverture rx, de hauteur ry, d'épaisseur r2.
	arche = function(f, x, y, z)
		local c, s = math.cos(f.cap), math.sin(f.cap)
		local px, pz = (x - f.x) * c + (z - f.z) * s, -(x - f.x) * s + (z - f.z) * c
		local py = (y - f.y) * f.rx / f.ry
		if py < 0 then
			return sqrt((abs(px) - f.rx) ^ 2 + pz * pz) - f.r2 * (1 - py / f.rx * 0.5)
		end
		local anneau = sqrt(px * px + py * py) - f.rx
		return sqrt(anneau * anneau + pz * pz) - f.r2 * (1.15 - 0.3 * clamp(py / f.rx, 0, 1))
	end,
}

local function boite(f)
	local m = 6 + (f.rugueux or 0)
	if f.genre == "ellipsoide" then
		local rz = f.rz or f.rx
		return f.x - f.rx - m, f.y - f.ry - m, f.z - rz - m, f.x + f.rx + m, f.y + f.ry + m, f.z + rz + m
	elseif f.genre == "cone" then
		local r = max(f.rx, f.r2) * (if f.etages then 1.15 else 1) + m
		return f.x - r, f.y - m, f.z - r, f.x + r, f.y + f.ry + m, f.z + r
	elseif f.genre == "tube" then
		local r = max(f.rx, f.r2) + m
		return min(f.x, f.x2) - r,
			min(f.y, f.y2) - r,
			min(f.z, f.z2) - r,
			max(f.x, f.x2) + r,
			max(f.y, f.y2) + r,
			max(f.z, f.z2) + r
	end
	local r = f.rx + f.r2 * 1.6 + m
	return f.x - r, f.y - (f.pied or 40), f.z - r, f.x + r, f.y + f.ry + f.r2 * 1.6 + m, f.z + r
end

--------------------------------------------------------------------------------
-- Monde
--------------------------------------------------------------------------------

function Relief.nouveau(def)
	local N = outils(def.graine)
	local R = { def = def, N = N, MAISONS = Relief.MAISONS, demi = def.taille / 2 }
	local mer = def.mer
	local forme, matiere, foret = def.forme, def.matiere, def.foret
	local lieux, lacs = def.lieux or {}, def.lacs or {}

	-- 1. Hauteur brute, puis replats des lieux et cuvettes des lacs -----------------------

	-- Ravines : l'eau creuse les hautes pentes en sillons ramifiés. `bas` et `haut` : altitudes
	-- entre lesquelles l'effet apparaît ; `force` : profondeur ; `taille` : écart des sillons.
	-- Vires : `falaises` = { pas, force, taille } casse les parois en gradins irréguliers,
	-- par endroits seulement (une paroi partout striée ferait gâteau).
	local ravines, falaises = def.ravines, def.falaises
	function N.ravine(x, z) -- 0 au fond d'un couloir, vers 1 sur une arête
		local tx, tz = N.tordre(x, z, ravines.taille * 1.4, ravines.taille * 0.35, 40)
		return N.cretes(tx, tz, ravines.taille, 4, 41)
	end
	-- La neige tient au-dessus de `limite`, plus bas à l'ombre et dans les couloirs ; le vent et
	-- la pente en dégagent les arêtes et les parois.
	function N.neige(x, z, h, pente, _px, pz, limite)
		local ombre = if pente > 0.05 then pz / pente else 0 -- versant opposé au soleil
		local l = limite + N.bruit(x, z, 400, 9) * 60 + N.bruit(x, z, 38, 7) * 34 - ombre * 38
		if h < l then
			return false
		end
		local creux = if ravines then 0.5 - N.ravine(x, z) else 0
		return pente < 0.95 + (h - l) / 340 + creux * 1.7 + N.bruit(x, z, 17, 46) * 0.3
	end
	-- Roche d'une paroi : masse principale, bancs sombres qui suivent les couches, veines claires.
	function N.roche(x, z, h, masse, banc, veine)
		local couche = math.sin((h + N.bruit(x, z, 190, 47) * 60) * 0.085) + N.bruit(x, z, 30, 48) * 0.7
		if couche > 0.72 then
			return banc
		end
		return if abs(N.bruit(x + h * 0.8, z - h * 0.5, 90, 49)) < 0.012 then veine else masse
	end
	local function brute(x, z)
		local h = forme(x, z, N)
		if ravines and h > ravines.bas then
			local k = N.lisse(ravines.bas, ravines.haut, h)
			h += (N.ravine(x, z) - 0.5) * ravines.force * k
			if falaises then
				local ou = N.lisse(-0.15, 0.35, N.bruit(x, z, falaises.taille or 420, 43)) * k
				if ou > 0 then
					local decale = N.bruit(x, z, 260, 44) * falaises.pas * 1.6 + N.bruit(x, z, 46, 45) * 7
					h += (N.marches(h + decale, falaises.pas, 0.7) - decale - h) * ou * falaises.force
				end
			end
		end
		return h
	end

	-- Un lieu glisse (180 studs au plus) vers l'endroit le plus doux des environs : pas de
	-- village écrasé contre une falaise. `fixe = true` le laisse exactement où il est écrit.
	local function agrement(lieu, x, z)
		if abs(x) > def.taille / 2 - 160 or abs(z) > def.taille / 2 - 160 then
			return math.huge
		end
		local centre = max(brute(x, z), (mer or -1000) + 6)
		local note = sqrt((x - lieu.x) ^ 2 + (z - lieu.z) ^ 2) * 0.05
		for k = 0, 11 do
			local angle = k * math.pi / 6
			local c, s = math.cos(angle), math.sin(angle)
			for rang, r in { lieu.r, lieu.r + 55 } do
				local h = brute(x + c * r, z + s * r)
				note += abs(h - centre) / (6 * rang)
				if mer and rang == 1 then
					note += max(0, mer + 4 - h) / 5
				end
			end
		end
		for _, autre in lieux do
			if autre ~= lieu then
				note += max(0, lieu.r + autre.r + 60 - sqrt((x - autre.x) ^ 2 + (z - autre.z) ^ 2))
			end
		end
		return note
	end
	for _, lieu in lieux do
		if not lieu.fixe and not lieu.y then
			local mieux, bx, bz = math.huge, lieu.x, lieu.z
			for i = -4, 4 do
				for j = -4, 4 do
					local note = agrement(lieu, lieu.x + i * 45, lieu.z + j * 45)
					if note < mieux then
						mieux, bx, bz = note, lieu.x + i * 45, lieu.z + j * 45
					end
				end
			end
			lieu.x, lieu.z = bx, bz
		end
	end
	for _, lieu in lieux do
		local y = lieu.y or brute(lieu.x, lieu.z)
		if mer and not lieu.sousMarin then
			y = max(y, mer + 6)
		end
		lieu.y = floor(y / VOXEL) * VOXEL + 2 -- au milieu d'un voxel : le replat est bien plat
		lieu.raccord = lieu.raccord or max(60, lieu.r * 1.1)
	end

	-- Deux lieux reliés par un sentier trop court pour leur dénivelé se rapprochent en hauteur :
	-- sinon le sentier finirait par une marche infranchissable.
	local parCle = {}
	for _, lieu in lieux do
		parCle[lieu.cle] = lieu
	end
	for _ = 1, 40 do
		local bouge = false
		for _, chemin in def.chemins or {} do
			local avant, longueur, px, pz = nil, 0, nil, nil
			for _, p in ipairs(chemin) do
				local lieu = if type(p) == "string" then parCle[p] else nil
				assert(lieu or type(p) == "table", `chemin vers un lieu inconnu : {p}`)
				local x, z = lieu and lieu.x or p[1], lieu and lieu.z or p[2]
				longueur += if px then sqrt((x - px) ^ 2 + (z - pz) ^ 2) else 0
				px, pz = x, z
				if lieu then
					if avant then
						local permis = max(4, (longueur - avant.r - lieu.r - 2 * PAS_CHEMIN) * PENTE_CHEMIN * 0.85)
						local trop = abs(avant.y - lieu.y) - permis
						if trop > 0 then
							local pas = math.ceil(trop / 2 / VOXEL) * VOXEL
							local haut, bas =
								if avant.y > lieu.y then avant else lieu, if avant.y > lieu.y then lieu else avant
							haut.y, bas.y = haut.y - pas, bas.y + pas
							bouge = true
						end
					end
					avant, longueur = lieu, 0
				end
			end
		end
		if not bouge then
			break
		end
	end

	local cases = {} -- [case] = { lieux = {…}, tronçons = {…}, lacs = {…} }
	local function cle(i, j)
		return i * 4096 + j
	end
	local function indexer(genre, objet, x1, z1, x2, z2)
		for i = floor(x1 / CASE), floor(x2 / CASE) do
			for j = floor(z1 / CASE), floor(z2 / CASE) do
				local k = cle(i, j)
				local case = cases[k]
				if not case then
					case = { lieux = {}, troncons = {}, lacs = {} }
					cases[k] = case
				end
				table.insert(case[genre], objet)
			end
		end
	end
	for _, lieu in lieux do
		local r = lieu.r + lieu.raccord
		indexer("lieux", lieu, lieu.x - r, lieu.z - r, lieu.x + r, lieu.z + r)
	end
	for _, lac in lacs do
		local r = lac.r * 1.7
		indexer("lacs", lac, lac.x - r, lac.z - r, lac.x + r, lac.z + r)
	end

	local function amenagee(x, z, case)
		local h = brute(x, z)
		if not case then
			return h
		end
		for _, lac in case.lacs do
			local d = sqrt((x - lac.x) ^ 2 + (z - lac.z) ^ 2) / lac.r * (1 + 0.22 * N.bruit(x, z, lac.r * 0.7, 21))
			if d < 1.6 then
				-- cuvette sous le niveau du lac, berge juste au-dessus, puis raccord au relief
				local fond = lac.y - lac.profondeur * (1 - clamp(d, 0, 1) ^ 2)
				local berge = if d < 1 then fond else lac.y + 3 * N.lisse(1, 1.15, d)
				h = berge + (h - berge) * N.lisse(1.12, 1.6, d)
			end
		end
		-- Moyenne pondérée : le poids devient immense sur le replat d'un lieu, si bien qu'un
		-- lieu voisin ne peut plus le déformer.
		local poids, somme = 1, h
		for _, lieu in case.lieux do
			local d = sqrt((x - lieu.x) ^ 2 + (z - lieu.z) ^ 2)
			if d < lieu.r + lieu.raccord then
				if d > lieu.r * 0.8 then
					d += 6 * N.bruit(x, z, 40, 22)
				end
				local loin = N.lisse(lieu.r, lieu.r + lieu.raccord, d)
				local w = (1 - loin) / max(1e-6, loin)
				poids, somme = poids + w, somme + w * lieu.y
			end
		end
		return somme / poids
	end

	-- 2. Sentiers -------------------------------------------------------------------------

	R.lieux = parCle
	R.chemins = {}

	for _, chemin in def.chemins or {} do
		-- Points de passage : clés de lieux ou { x, z }.
		local passages = {}
		for _, p in ipairs(chemin) do
			local lieu = if type(p) == "string" then parCle[p] else nil
			table.insert(passages, { x = lieu and lieu.x or p[1], z = lieu and lieu.z or p[2], y = lieu and lieu.y })
		end
		local points = {}
		for i = 1, #passages - 1 do
			local p0, p1, p2, p3 =
				passages[max(1, i - 1)], passages[i], passages[i + 1], passages[min(#passages, i + 2)]
			local longueur = sqrt((p2.x - p1.x) ^ 2 + (p2.z - p1.z) ^ 2)
			local nb = max(2, math.ceil(longueur / PAS_CHEMIN))
			for k = (if i == 1 then 0 else 1), nb do
				local t = k / nb
				local t2, t3 = t * t, t * t * t
				local function courbe(a, b, c, d) -- Catmull-Rom : passe par les points, sans angle
					return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (3 * b - a - 3 * c + d) * t3)
				end
				local x, z = courbe(p0.x, p1.x, p2.x, p3.x), courbe(p0.z, p1.z, p2.z, p3.z)
				local ecart = math.sin(t * math.pi) * min(26, longueur * 0.1) -- petits détours naturels
				x += N.bruit(x, z, 150, 31) * ecart
				z += N.bruit(x, z, 150, 32) * ecart
				local fixe = if k == 0 then p1.y elseif k == nb then p2.y else nil
				for _, lieu in lieux do -- traverser un lieu à sa hauteur, sans entailler la place
					if not fixe and (x - lieu.x) ^ 2 + (z - lieu.z) ^ 2 < lieu.r * lieu.r then
						fixe = lieu.y
					end
				end
				local h = fixe or amenagee(x, z, cases[cle(floor(x / CASE), floor(z / CASE))])
				local pont = not fixe and mer ~= nil and h < mer + 1
				table.insert(
					points,
					{ x = x, z = z, sol = h, y = if pont then mer + 9 else h, fixe = fixe ~= nil, pont = pont }
				)
			end
		end
		for _ = 1, 24 do -- adoucir
			for i = 2, #points - 1 do
				if not points[i].fixe then
					points[i].y = points[i].y * 0.4 + (points[i - 1].y + points[i + 1].y) * 0.3
				end
			end
		end
		for tour = 1, 90 do -- limiter la pente, les lieux restant à leur hauteur
			for passe = 1, 2 do
				local debut, fin, pas = 2, #points, 1
				if passe == 2 then
					debut, fin, pas = #points - 1, 1, -1
				end
				for i = debut, fin, pas do
					local p, q = points[i], points[i - pas]
					if not p.fixe then
						if not p.pont and tour <= 45 then
							-- entailler la pente plutôt que bâtir un talus ; les derniers tours
							-- l'autorisent, sinon il resterait une marche au pied des lieux perchés
							p.y = min(p.y, p.sol + 1.5)
						end
						local d = sqrt((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2) * PENTE_CHEMIN * 0.92
						p.y = clamp(p.y, q.y - d, q.y + d)
						if mer then
							p.y = max(p.y, mer + (if p.pont then 7 else 4))
						end
					end
				end
			end
		end
		points.largeur, points.sol = def.largeurChemin or 7, def.solChemin or "Ground"
		table.insert(R.chemins, points)
		for i = 1, #points - 1 do
			local a, b = points[i], points[i + 1]
			if not (a.pont and b.pont) then
				local t = { a = a, b = b, largeur = points.largeur, sol = points.sol }
				t.vx, t.vz = b.x - a.x, b.z - a.z
				t.long2 = max(1e-6, t.vx * t.vx + t.vz * t.vz)
				indexer(
					"troncons",
					t,
					min(a.x, b.x) - MARGE,
					min(a.z, b.z) - MARGE,
					max(a.x, b.x) + MARGE,
					max(a.z, b.z) + MARGE
				)
			end
		end
	end

	-- Sentier le plus proche : distance, hauteur du sentier à cet endroit, tronçon.
	local function versSentier(x, z, case)
		local mieux, y, troncon = math.huge, 0, nil
		if case then
			for _, t in case.troncons do
				local px, pz = x - t.a.x, z - t.a.z
				local k = clamp((px * t.vx + pz * t.vz) / t.long2, 0, 1)
				local ex, ez = px - t.vx * k, pz - t.vz * k
				local d = ex * ex + ez * ez
				if d < mieux then
					mieux, y, troncon = d, t.a.y + (t.b.y - t.a.y) * k, t
				end
			end
		end
		return sqrt(mieux), y, troncon
	end

	-- Hauteur finale, distance au sentier et son matériau.
	local function complete(x, z)
		local case = cases[cle(floor(x / CASE), floor(z / CASE))]
		local h = amenagee(x, z, case)
		local d, y, troncon = versSentier(x, z, case)
		if troncon then
			local w = troncon.largeur
			local raccord = min(MARGE - 6, w + 10 + abs(h - y) * 1.5)
			if d < raccord then
				h = y + (h - y) * N.lisse(w * 0.8, raccord, d)
			end
		end
		return h, d, troncon
	end

	function R.hauteur(x, z)
		return (complete(x, z))
	end

	function R.pente(x, z)
		local h = R.hauteur(x, z)
		local a, b = R.hauteur(x + VOXEL, z) - h, R.hauteur(x, z + VOXEL) - h
		return sqrt(a * a + b * b) / VOXEL
	end

	-- Distance au sentier ou au bord du lieu le plus proche (négative dans un lieu).
	function R.degagement(x, z)
		local case = cases[cle(floor(x / CASE), floor(z / CASE))]
		local d, _, troncon = versSentier(x, z, case)
		d = if troncon then d - troncon.largeur else math.huge
		for _, lieu in case and case.lieux or {} do
			d = min(d, sqrt((x - lieu.x) ^ 2 + (z - lieu.z) ^ 2) - lieu.r)
		end
		return d
	end

	-- Sentiers et places au ras de la mer : { x1, z1, x2, z2, demi-largeur }. La marée n'y dépose rien (Nature.semis).
	function R.passages()
		local liste = {}
		if not (mer and def.nature and def.nature.rivage) then
			return liste
		end
		for _, points in R.chemins do
			for k = 1, #points - 1 do
				local p, q = points[k], points[k + 1]
				if min(R.hauteur(p.x, p.z), R.hauteur(q.x, q.z)) < mer + 8 then
					table.insert(liste, { p.x, p.z, q.x, q.z, points.largeur * 1.15 })
				end
			end
		end
		for _, lieu in lieux do
			if lieu.y < mer + 8 then
				table.insert(liste, { lieu.x, lieu.z, lieu.x, lieu.z, lieu.r })
			end
		end
		return liste
	end

	function R.niveauEau(x, z)
		local case = cases[cle(floor(x / CASE), floor(z / CASE))]
		for _, lac in case and case.lacs or {} do
			if (x - lac.x) ^ 2 + (z - lac.z) ^ 2 < (lac.r * 1.25) ^ 2 then
				return lac.y
			end
		end
		return mer
	end

	-- Volume d'une arche, et ce qu'il en reste au-dessus du sentier. La roche est rugueuse : une
	-- voûte basse peut descendre sur la tête des joueurs, on demande 16 studs libres.
	local function voute(a)
		return {
			genre = "arche",
			x = a.x,
			y = a.y - 5,
			z = a.z,
			rx = 30,
			ry = a.haut + 5,
			r2 = 9,
			cap = a.cap,
			rugueux = 5,
			grain = 17,
			matiere = def.rocheArche or def.sousSol or "Rock",
		}
	end
	local function onPasse(a)
		local f = voute(a)
		local x, z = (floor(a.x / VOXEL) + 0.5) * VOXEL, (floor(a.z / VOXEL) + 0.5) * VOXEL
		for k = 1, 4 do
			local y = (floor(a.y / VOXEL + k) + 0.5) * VOXEL
			if DISTANCES.arche(f, x, y, z) + bruit(x / f.grain, y / f.grain, z / f.grain) * f.rugueux * 1.6 <= 0 then
				return false
			end
		end
		return true
	end

	-- Grottes : un couloir dans une pente raide, puis une salle ronde. Cherchées toujours aux
	-- mêmes endroits : { x, y, z } entrée, { cx, cz } centre de la salle, y sol des deux.
	R.grottes, R.arches = {}, {}
	do
		local voulu = def.grottes or 0
		local essai = 0
		while #R.grottes < voulu and essai < 14000 do
			essai += 1
			local x = (N.hasard(essai, 11, 91) - 0.5) * def.taille * 0.84
			local z = (N.hasard(essai, 12, 92) - 0.5) * def.taille * 0.84
			local loin = R.degagement(x, z)
			if loin > 26 and loin < 190 then
				local h = R.hauteur(x, z)
				local gx = (R.hauteur(x + 6, z) - R.hauteur(x - 6, z)) / 12
				local gz = (R.hauteur(x, z + 6) - R.hauteur(x, z - 6)) / 12
				local g = sqrt(gx * gx + gz * gz)
				local eau = R.niveauEau(x, z)
				local libre = g > 0.62 and g < 2.4 and (not eau or h > eau + 8)
				for _, c in libre and R.grottes or {} do
					libre = libre and (c.x - x) ^ 2 + (c.z - z) ^ 2 > 420 ^ 2
				end
				if libre then
					gx, gz = gx / g, gz / g
					local cx, cz = x + gx * 50, z + gz * 50
					local toit = R.hauteur(cx, cz) - h
					for k = 0, 11 do -- assez de roche au-dessus de toute la salle
						local a = k * math.pi / 6
						local t = R.hauteur(cx + math.cos(a) * 25, cz + math.sin(a) * 25) - h
						toit = min(toit, t + (if math.cos(a) * gx + math.sin(a) * gz < -0.4 then 14 else 0))
						libre = libre and R.degagement(cx + math.cos(a) * 30, cz + math.sin(a) * 30) > 12
					end
					if libre and toit > 31 then
						table.insert(R.grottes, { x = x, y = h, z = z, cx = cx, cz = cz, gx = gx, gz = gz })
					end
				end
			end
		end
		-- Arches naturelles : une voûte de roche au-dessus d'un sentier, là où le sol est égal.
		for _, points in R.chemins do
			for i = 6, #points - 6, 3 do
				local p, q, o = points[i], points[i + 2], points[i - 2]
				local vx, vz = q.x - o.x, q.z - o.z
				local l = sqrt(vx * vx + vz * vz)
				local libre = #R.arches < (def.arches or 0) and l > 1 and not p.pont
				if libre then
					local nx, nz = -vz / l, vx / l
					for _, e in { -38, -30, -20, 20, 30, 38 } do
						local h, eau = R.hauteur(p.x + nx * e, p.z + nz * e), R.niveauEau(p.x, p.z)
						libre = libre and abs(h - p.y) < 13 and (not eau or h > eau + 2)
					end
					for _, lieu in lieux do
						libre = libre and (p.x - lieu.x) ^ 2 + (p.z - lieu.z) ^ 2 > (lieu.r + 75) ^ 2
					end
					for _, a in R.arches do
						libre = libre and (p.x - a.x) ^ 2 + (p.z - a.z) ^ 2 > 700 ^ 2
					end
					for _, c in R.grottes do
						libre = libre and (p.x - c.x) ^ 2 + (p.z - c.z) ^ 2 > 120 ^ 2
					end
					if libre then
						local haut = 28 + 11 * N.hasard(i, #R.arches, 93)
						local a = { x = p.x, y = p.y, z = p.z, haut = haut, cap = math.atan2(nz, nx) }
						while not onPasse(a) and a.haut < haut + 16 do
							a.haut += 1
						end
						table.insert(R.arches, a)
					end
				end
			end
		end
	end

	-- Aucun arbre dans l'entrée d'une grotte ni dans le pied d'une arche.
	R.libres = {} -- { x, z, r } : rien n'y pousse (cercle de pierres, amarres), voir Parcours.merveilles
	local function degage(x, z)
		for _, l in R.libres do
			if (x - l.x) ^ 2 + (z - l.z) ^ 2 < l.r ^ 2 then
				return false
			end
		end
		for _, c in R.grottes do
			local k = clamp((x - c.x) * c.gx + (z - c.z) * c.gz, -22, 16)
			if (x - c.x - c.gx * k) ^ 2 + (z - c.z - c.gz * k) ^ 2 < 15 ^ 2 then
				return false
			end
		end
		for _, a in R.arches do
			if (x - a.x) ^ 2 + (z - a.z) ^ 2 < 52 ^ 2 then
				return false
			end
		end
		return true
	end

	-- 3. Arbres : une grille irrégulière, toujours la même pour un monde donné --------------

	local especes = def.especes or {}
	local maille = def.mailleArbres or 30

	function R.arbres(x1, z1, x2, z2)
		local liste = {}
		if not foret then
			return liste
		end
		for i = floor(x1 / maille), floor(x2 / maille) do
			for j = floor(z1 / maille), floor(z2 / maille) do
				local x = (i + 0.12 + 0.76 * N.hasard(i, j, 1)) * maille
				local z = (j + 0.12 + 0.76 * N.hasard(i, j, 2)) * maille
				if x >= x1 and x < x2 and z >= z1 and z < z2 and abs(x) < R.demi - 40 and abs(z) < R.demi - 40 then
					local degagement = R.degagement(x, z)
					if degagement > 5 then
						local h = R.hauteur(x, z)
						local eau = R.niveauEau(x, z)
						local densite, nom = foret(x, z, h, R.pente(x, z), N)
						local e = nom and especes[nom]
						if e and N.hasard(i, j, 3) < densite and (not eau or h > eau + 2) and degage(x, z) then
							local k = N.hasard(i, j, 4)
							local grand = e.hauteur[1] + (e.hauteur[2] - e.hauteur[1]) * k
							local large = e.rayon[1] + (e.rayon[2] - e.rayon[1]) * (0.7 * k + 0.3 * N.hasard(i, j, 5))
							if degagement > large * 0.45 then
								table.insert(liste, {
									x = x,
									y = h,
									z = z,
									espece = nom,
									hauteur = grand,
									rayon = large,
									tour = N.hasard(i, j, 6) * math.pi * 2,
									proche = degagement < 46, -- vu de près : tronc (et branches du sapin) en vraies pièces
								})
							end
						end
					end
				end
			end
		end
		return liste
	end

	-- Volumes de Terrain d'un arbre : houppier irrégulier, et tronc s'il est loin des sentiers.
	local function volumesArbre(a, liste)
		local e = especes[a.espece]
		local h, r = a.hauteur, a.rayon
		if e.port == "pieces" then
			return -- bâti en pièces (voir lib/batir.luau)
		end
		if e.port == "cone" and a.proche then -- cœur du sapin ; ses branches sont des pièces
			table.insert(liste, {
				genre = "cone",
				x = a.x,
				y = a.y + h * 0.2,
				z = a.z,
				rx = r * 0.66,
				r2 = 0.6,
				ry = h * 0.78,
				etages = max(4, floor(h / 9)),
				rugueux = 2,
				grain = 6,
				matiere = e.matiere,
			})
		elseif e.port == "cone" then
			table.insert(liste, {
				genre = "cone",
				x = a.x,
				y = a.y + h * 0.16,
				z = a.z,
				rx = r,
				r2 = 0.8,
				ry = h * 0.84,
				etages = max(3, floor(h / 11)),
				rugueux = 1.4,
				grain = 7,
				matiere = e.matiere,
			})
			if e.neige then
				table.insert(liste, {
					genre = "cone",
					x = a.x,
					y = a.y + h * 0.55,
					z = a.z,
					rx = r * 0.52,
					r2 = 0.8,
					ry = h * 0.47,
					etages = max(2, floor(h / 26)),
					rugueux = 2,
					matiere = "Snow",
				})
			end
		elseif e.port == "boule" then
			for k = 0, 3 do
				local angle = a.tour + k * 2.1
				local ecart = if k == 0 then 0 else r * 0.55
				local taille = if k == 0 then 1 else 0.62
				table.insert(liste, {
					genre = "ellipsoide",
					x = a.x + math.cos(angle) * ecart,
					y = a.y + h - r * (if k == 0 then 0.62 else 0.95 + 0.12 * k),
					z = a.z + math.sin(angle) * ecart,
					rx = r * taille,
					ry = r * taille * 0.72,
					rugueux = 4,
					matiere = e.matiere,
				})
			end
		elseif e.port == "parasol" then
			for k = 0, 2 do
				local angle = a.tour + k * 2.4
				local ecart = if k == 0 then 0 else r * 0.55
				table.insert(liste, {
					genre = "ellipsoide",
					x = a.x + math.cos(angle) * ecart,
					y = a.y + h - 3 - k * 3,
					z = a.z + math.sin(angle) * ecart,
					rx = r * (if k == 0 then 1 else 0.6),
					ry = 4.5,
					rugueux = 3,
					matiere = e.matiere,
				})
			end
		end
		if not a.proche then
			table.insert(liste, {
				genre = "tube",
				x = a.x,
				y = a.y - 4,
				z = a.z,
				x2 = a.x,
				y2 = a.y + h * 0.7,
				z2 = a.z,
				rx = 2.6,
				r2 = 1.8,
				matiere = e.tronc or "Mud",
			})
		end
	end

	-- Arbre de rue planté à la main : `nom` au point (x, y, z).
	function R.arbreDeRue(nom, x, y, z)
		local e = especes[nom]
		local k = N.hasard(floor(x), floor(z), 4)
		return {
			x = x,
			y = y,
			z = z,
			espece = nom,
			hauteur = e.hauteur[1] + (e.hauteur[2] - e.hauteur[1]) * k,
			rayon = e.rayon[1] + (e.rayon[2] - e.rayon[1]) * k,
			tour = k * 40 % (math.pi * 2),
		}
	end

	-- 4. Volumes de la définition (arches, grottes, pitons), rangés par bloc -----------------

	local volumesParBloc = {}
	local function rangerVolume(f)
		local x1, _, z1, x2, _, z2 = boite(f)
		for i = floor(x1 / BLOC), floor(x2 / BLOC) do
			for j = floor(z1 / BLOC), floor(z2 / BLOC) do
				local k = cle(i, j)
				volumesParBloc[k] = volumesParBloc[k] or {}
				table.insert(volumesParBloc[k], f)
			end
		end
	end
	for _, f in (if type(def.volumes) == "function" then def.volumes(R, N) else def.volumes) or {} do
		assert(DISTANCES[f.genre], `volume inconnu : {f.genre}`)
		rangerVolume(f)
	end

	-- Blocs tombés au pied des parois, et rochers qui affleurent près des rives. Loin des sentiers
	-- et des lieux ; `def.blocs` : combien de chaque.
	-- Semés au premier bloc écrit : amarres et cercle de pierres (R.libres) sont alors connus.
	R.blocs = nil
	function R.semerBlocs()
		R.blocs = {}
		local voulus, essai = def.blocs or { 70, 40 }, 0
		local pose = { 0, 0 }
		while (pose[1] < voulus[1] or pose[2] < voulus[2]) and essai < 9000 do
			essai += 1
			local x = (N.hasard(essai, 21, 101) - 0.5) * def.taille * 0.94
			local z = (N.hasard(essai, 22, 102) - 0.5) * def.taille * 0.94
			local h, eau = R.hauteur(x, z), R.niveauEau(x, z)
			local mouille = eau ~= nil and h < eau
			local genre = if mouille then 2 else 1
			local bon = pose[genre] < voulus[genre] and R.degagement(x, z) > 24
			if bon and mouille then
				bon = h > eau - 6 -- au bord seulement : les barques passent plus loin
			elseif bon then
				local a = N.hasard(essai, 23, 103) * math.pi * 2
				local c, s = math.cos(a), math.sin(a)
				bon = R.pente(x, z) < 0.5
					and max(R.hauteur(x + c * 60, z + s * 60), R.hauteur(x - c * 60, z - s * 60)) > h + 44
			end
			for _, c in bon and R.grottes or {} do
				bon = bon and (c.x - x) ^ 2 + (c.z - z) ^ 2 > 60 ^ 2
			end
			for _, l in bon and R.libres or {} do
				bon = bon and (l.x - x) ^ 2 + (l.z - z) ^ 2 > (l.r + 16) ^ 2
			end
			if bon then
				pose[genre] += 1
				local r = if mouille then 4 + 6 * N.hasard(essai, 24, 104) else 5 + 9 * N.hasard(essai, 24, 104) ^ 2
				local f = {
					genre = "ellipsoide",
					x = x,
					y = if mouille then eau - r * 0.25 else h + r * 0.2,
					z = z,
					rx = r * (0.8 + 0.5 * N.hasard(essai, 25, 105)),
					ry = r * (0.6 + 0.4 * N.hasard(essai, 26, 106)),
					rz = r * (0.8 + 0.5 * N.hasard(essai, 27, 107)),
					rugueux = 1.6,
					grain = 7,
					matiere = def.bloc or "Rock",
				}
				table.insert(R.blocs, f)
				rangerVolume(f)
			end
		end
	end

	for _, c in R.grottes do
		local couloir = {
			genre = "tube",
			x = c.x - c.gx * 12,
			y = c.y + 6,
			z = c.z - c.gz * 12,
			x2 = c.cx,
			y2 = c.y + 7,
			z2 = c.cz,
			rx = 8.5,
			r2 = 8,
			rugueux = 1.6,
			grain = 9,
			creuse = true,
		}
		local salle = {
			genre = "ellipsoide",
			x = c.cx,
			y = c.y + 9,
			z = c.cz,
			rx = 24,
			ry = 13,
			rugueux = 2.6,
			grain = 11,
			creuse = true,
		}
		rangerVolume(couloir)
		rangerVolume(salle)
	end
	for _, a in R.arches do
		rangerVolume(voute(a))
	end

	-- Direction d'arrivée du sentier : l'avant (-Z) d'une construction regarde le visiteur.
	function R.capArrivee(lieu)
		local mieux, dx, dz = math.huge, 0, -1
		for _, points in R.chemins do
			for _, p in ipairs(points) do
				local d = sqrt((p.x - lieu.x) ^ 2 + (p.z - lieu.z) ^ 2)
				if d > lieu.r * 0.7 and d < mieux then
					mieux, dx, dz = d, (p.x - lieu.x) / d, (p.z - lieu.z) / d
				end
			end
		end
		return math.atan2(-dx, -dz)
	end

	-- Terre battue sous les maisons et leur porche : l'herbe de Roblox passerait à travers le plancher.
	-- bâtiments seuls : { décalage x, z, rayon } dans le repère du lieu (maison du gardien, pour le phare)
	local PIEDS = { cabane = { 0, 0, 15 }, phare = { -19, 8, 14 }, sanctuaire = { 0, 0, 18 }, pagode = { 0, 0, 16 } }
	local caps = {}
	local function sousUneMaison(lieu, x, z, d)
		local pied = PIEDS[lieu.genre]
		if pied then
			if d > 40 then
				return false
			end
			caps[lieu] = caps[lieu] or R.capArrivee(lieu)
			local c, q = math.cos(caps[lieu]), math.sin(caps[lieu])
			local dx = x - lieu.x - (pied[1] * c + pied[2] * q)
			local dz = z - lieu.z - (pied[2] * c - pied[1] * q)
			return sqrt(dx * dx + dz * dz) < pied[3] + 2 * N.bruit(x, z, 7, 28)
		end
		local n = Relief.MAISONS[lieu.genre]
		if not n or d < lieu.r - 34 or d > lieu.r then
			return false
		end
		caps[lieu] = caps[lieu] or R.capArrivee(lieu)
		-- la maison k est à l'angle (k + 0,5) × 2π / n, à r - 14 du centre (B.village)
		local a = math.atan2(-(x - lieu.x), -(z - lieu.z)) - caps[lieu]
		local part = 2 * math.pi / n
		local ecart = (a % part) - part / 2
		return abs(math.sin(ecart)) * d < 14 and abs(math.cos(ecart) * d - (lieu.r - 17)) < 15
	end

	-- Sol d'un village : place pavée au centre, puis terre battue et herbe (ou neige, sable) entre les maisons.
	local VILLAGES = { village = true, hameau = true, bourg = true, port = true }
	local function solDeVillage(lieu, x, z, d, surSentier)
		if d < lieu.r * (0.36 + 0.07 * N.bruit(x, z, 9, 26)) then
			return "Cobblestone"
		elseif not surSentier and d > lieu.r * 0.42 and N.bruit(x, z, 19, 27) > 0.02 then
			return def.herbeVillage or "Grass"
		end
		return if lieu.sol == "Cobblestone" then "Ground" else lieu.sol
	end

	-- Sous les dalles des enclos et des potagers : de la terre, car l'herbe de Roblox traverse les pièces.
	local terrains = nil
	for _, l in R.lieux do
		if l.genre == "enclos" or l.genre == "potager" or l.genre == "refuge" then
			terrains = l
		end
	end
	local function sousUneDalle(x, z)
		local rang = floor((terrains.z + 82 + 28 - z) / 56)
		return rang >= 0
			and rang < 4
			and abs(abs(x - terrains.x) - 62) < 23
			and abs(z - (terrains.z + 82 - rang * 56)) < 25
	end

	-- Bord de mer : la matière de sa grève remplace la vase des étangs (def.nature.rivage).
	local rivage = def.nature and def.nature.rivage
	local function salee(eau)
		return eau == mer and rivage or nil
	end

	-- Matériau visible au sol : sentier, place d'un lieu, sinon celui de la définition.
	local function matiereDuSol(x, z, h, pente, distance, troncon, case, px, pz)
		if terrains and sousUneDalle(x, z) then
			return "Ground"
		end
		local surface
		if troncon and distance < troncon.largeur * (0.85 + 0.3 * N.bruit(x, z, 14, 23)) then
			surface = troncon.sol
			if surface == "Ground" then -- sentier de terre : l'herbe revient par plaques, la boue près de l'eau
				local eau = R.niveauEau(x, z)
				local usure = N.bruit(x, z, 21, 60)
				if eau and h < eau + 3.5 and not salee(eau) then
					surface = "Mud"
				elseif pente > 0.5 and usure > 0 then
					surface = "Slate" -- marches de pierre dans les raidillons
				elseif usure > 0.3 then
					surface = matiere(x, z, h, pente, N, px, pz)
				end
			end
		else
			surface = matiere(x, z, h, pente, N, px, pz) -- px, pz : sens de la montée
			if surface == "Grass" or surface == "LeafyGrass" then -- berge : galets et vase, pas de gazon dans l'eau
				local eau = R.niveauEau(x, z)
				local limon = N.bruit(x, z, 26, 61)
				if eau and h < eau + 1.6 + limon * 1.8 then
					surface = if limon > 0.05 then "Slate" else salee(eau) or "Mud"
				end
			end
		end
		for _, lieu in case and case.lieux or {} do -- place de village, terre battue du camp…
			local dl = sqrt((x - lieu.x) ^ 2 + (z - lieu.z) ^ 2)
			if lieu.sol and dl < lieu.r * (0.72 + 0.3 * N.bruit(x, z, 24, 24)) then
				surface = if VILLAGES[lieu.genre]
					then solDeVillage(lieu, x, z, dl, troncon and distance < troncon.largeur)
					else lieu.sol
			end
			if (surface == "Grass" or surface == "LeafyGrass") and sousUneMaison(lieu, x, z, dl) then
				surface = "Ground"
			end
		end
		if surface == "Cobblestone" then -- la place s'arrête avant l'eau : galets et vase, pas de pavés noyés
			local eau = R.niveauEau(x, z)
			local limon = N.bruit(x, z, 26, 61)
			if eau and h < eau + 1.8 + limon * 1.6 then
				surface = if limon > 0.05 then "Slate" else salee(eau) or "Mud"
			end
		end
		return surface
	end

	-- Sol en un point : hauteur, normale et matériau (ce qu'un rayon trouverait dans le jeu).
	function R.surface(x, z)
		local h, d, troncon = complete(x, z)
		local px = (R.hauteur(x + VOXEL, z) - R.hauteur(x - VOXEL, z)) / (2 * VOXEL)
		local pz = (R.hauteur(x, z + VOXEL) - R.hauteur(x, z - VOXEL)) / (2 * VOXEL)
		local l = 1 / sqrt(px * px + pz * pz + 1)
		local eau = R.niveauEau(x, z)
		if eau and h < eau + 0.5 then
			return nil
		end
		local case = cases[cle(floor(x / CASE), floor(z / CASE))]
		return h, -px * l, l, -pz * l, matiereDuSol(x, z, h, sqrt(px * px + pz * pz), d, troncon, case, px, pz)
	end

	-- 5. Un bloc de 32 × 32 colonnes ---------------------------------------------------------

	--[[
		Renvoie { x, y, z, nx, ny, nz, occupations, matieres } : coin bas du bloc (en studs) et
		tableaux [x][y][z] au format de Terrain:WriteVoxels. `palette` traduit un nom de
		matériau en ce que veut l'appelant (Enum.Material dans le jeu, un numéro pour l'aperçu).
		`sansHouppier[espece]` : espèce remplacée par un modèle 3D, donc pas dessinée en Terrain.
		`corriger(plein)` : remplissage à écrire pour que Roblox dessine le sol à cette hauteur (Sol.luau).
	]]
	function R.bloc(i, j, palette, sansHouppier, corriger)
		if not R.blocs then
			R.semerBlocs()
		end
		local ox, oz = i * BLOC, j * BLOC
		local hauteurs, distances, sols = {}, {}, {}
		local bas, haut = math.huge, -math.huge
		for a = 0, COTE + 1 do
			local ligneH, ligneD, ligneS = table.create(COTE + 2), table.create(COTE + 2), {}
			for b = 0, COTE + 1 do
				local h, d, troncon = complete(ox + (a - 0.5) * VOXEL, oz + (b - 0.5) * VOXEL)
				ligneH[b + 1], ligneD[b + 1], ligneS[b + 1] = h, d, troncon
				bas, haut = min(bas, h), max(haut, h)
			end
			hauteurs[a + 1], distances[a + 1], sols[a + 1] = ligneH, ligneD, ligneS
		end

		local volumes = table.clone(volumesParBloc[cle(i, j)] or {})
		for _, a in R.arbres(ox - 40, oz - 40, ox + BLOC + 40, oz + BLOC + 40) do
			if not (sansHouppier and sansHouppier[a.espece]) then
				volumesArbre(a, volumes)
			end
		end
		local boites = {}
		for n, f in volumes do
			local x1, y1, z1, x2, y2, z2 = boite(f)
			if x2 > ox and x1 < ox + BLOC and z2 > oz and z1 < oz + BLOC then
				boites[n] = { x1, y1, z1, x2, y2, z2 }
				haut = max(haut, y2)
				if f.creuse then
					bas = min(bas, y1)
				end
			end
		end

		local eauHaute = mer
		for _, lac in lacs do
			if
				abs(lac.x - ox - BLOC / 2) < lac.r * 1.3 + BLOC / 2
				and abs(lac.z - oz - BLOC / 2) < lac.r * 1.3 + BLOC / 2
			then
				eauHaute = max(eauHaute or -math.huge, lac.y)
			end
		end
		local y0 = floor((bas - 14) / VOXEL)
		local y1 = math.ceil((max(haut, eauHaute or -math.huge) + 6) / VOXEL)
		local ny = y1 - y0
		local occupations, matieres = table.create(COTE), table.create(COTE)
		local case = cases[cle(floor((ox + 1) / CASE), floor((oz + 1) / CASE))]
		local AIR, EAU = palette.Air, palette.Water
		local sousSol = palette[def.sousSol or "Rock"]

		for a = 1, COTE do
			local occX, matX = table.create(ny), table.create(ny)
			for k = 1, ny do
				occX[k], matX[k] = table.create(COTE, 0), table.create(COTE, AIR)
			end
			local x = ox + (a - 0.5) * VOXEL
			for b = 1, COTE do
				local z = oz + (b - 0.5) * VOXEL
				local h = hauteurs[a + 1][b + 1]
				local px = (hauteurs[a + 2][b + 1] - hauteurs[a][b + 1]) / (2 * VOXEL)
				local pz = (hauteurs[a + 1][b + 2] - hauteurs[a + 1][b]) / (2 * VOXEL)
				local pente = sqrt(px * px + pz * pz)
				local surface = matiereDuSol(x, z, h, pente, distances[a + 1][b + 1], sols[a + 1][b + 1], case, px, pz)
				local dessus = palette[surface]
				local eau = if #lacs > 0 then R.niveauEau(x, z) else mer
				local plein = (h / VOXEL) - y0 -- hauteur du sol en voxels depuis le bas du bloc
				if corriger then
					plein = corriger(plein)
				end
				-- Remplissage selon la distance à la surface, pas seulement selon la hauteur : dans
				-- une pente raide il s'étale sur plusieurs voxels, sinon la paroi se couvre de marches.
				local raideur = 1 / sqrt(1 + min(pente, 3) ^ 2)
				local etale = 0.5 / raideur
				local surs = floor(plein + 0.5 - etale) -- voxels entièrement pleins
				for k = 1, min(ny, surs) do
					occX[k][b] = 1
					matX[k][b] = if k >= surs - 1 then dessus else sousSol
				end
				for k = max(1, surs + 1), min(ny, math.ceil(plein + 0.5 + etale)) do
					local v = 0.5 + (plein - k + 0.5) * raideur
					if v > 0.02 then
						occX[k][b], matX[k][b] = min(1, v), dessus
					end
				end
				if eau and h < eau then
					local niveau = eau / VOXEL - y0
					for k = max(1, floor(plein)), min(ny, math.ceil(niveau)) do
						if occX[k][b] <= 0.5 then
							occX[k][b], matX[k][b] = clamp(niveau - (k - 1), 0.05, 1), EAU
						end
					end
				end
			end
			occupations[a], matieres[a] = occX, matX
		end

		for n, f in volumes do
			local bb = boites[n]
			if bb then
				local distance, rugueux, creuse = DISTANCES[f.genre], f.rugueux or 0, f.creuse
				local m = palette[f.matiere or "Rock"]
				local a1, a2 = max(1, floor((bb[1] - ox) / VOXEL) + 1), min(COTE, math.ceil((bb[4] - ox) / VOXEL))
				local b1, b2 = max(1, floor((bb[3] - oz) / VOXEL) + 1), min(COTE, math.ceil((bb[6] - oz) / VOXEL))
				local k1, k2 = max(1, floor(bb[2] / VOXEL) - y0 + 1), min(ny, math.ceil(bb[5] / VOXEL) - y0)
				local grain = f.grain or 11
				for a = a1, a2 do
					local x = ox + (a - 0.5) * VOXEL
					local occX, matX = occupations[a], matieres[a]
					for k = k1, k2 do
						local y = (y0 + k - 0.5) * VOXEL
						local occY, matY = occX[k], matX[k]
						for b = b1, b2 do
							local z = oz + (b - 0.5) * VOXEL
							local d = distance(f, x, y, z)
							if d < rugueux + 2 then
								if rugueux > 0 then
									d += bruit(x / grain, y / grain, z / grain) * rugueux * 1.6
								end
								local v = clamp(0.5 - d / VOXEL, 0, 1)
								if creuse then
									if v > 0 and matY[b] ~= EAU then
										local reste = min(occY[b], 1 - v)
										occY[b] = reste
										if reste <= 0.02 then
											occY[b], matY[b] = 0, AIR
										end
									end
								elseif v > 0.02 and (matY[b] == AIR or matY[b] == EAU or v > occY[b]) then
									occY[b], matY[b] = v, m
								end
							end
						end
					end
				end
			end
		end

		return {
			x = ox,
			y = y0 * VOXEL,
			z = oz,
			nx = COTE,
			ny = ny,
			nz = COTE,
			occupations = occupations,
			matieres = matieres,
		}
	end

	-- Résumé du relief : le serveur le compare à celui de la construction. S'ils diffèrent,
	-- les maisons ne seraient plus au bon niveau : mieux vaut le dire tout de suite.
	function R.empreinte(): number
		local total = 0
		for k = 1, 40 do
			local x, z = (N.hasard(k, 1, 40) - 0.5) * def.taille * 0.9, (N.hasard(k, 2, 40) - 0.5) * def.taille * 0.9
			total += R.hauteur(x, z)
		end
		return floor(total * 10 + 0.5) / 10
	end

	-- Blocs du monde, du plus proche du point (x, z) au plus lointain.
	function R.ordre(x, z)
		local liste = {}
		local n = math.ceil(R.demi / BLOC)
		for i = -n, n - 1 do
			for j = -n, n - 1 do
				table.insert(liste, { i = i, j = j, d = ((i + 0.5) * BLOC - x) ^ 2 + ((j + 0.5) * BLOC - z) ^ 2 })
			end
		end
		table.sort(liste, function(a, b)
			return a.d < b.d
		end)
		return liste
	end

	return R
end

return Relief
