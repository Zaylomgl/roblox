--[[
	Animaux à quatre pattes : cheval, cerf, renard, loup, chat, ours, bison… selon les mesures ;
	et le lapin, qui a sa forme à lui.

	Module PUR, comme Chair : `require(Pelages)(Chair)` lui ajoute les genres « quadrupede » et « lapin ».

	Tout suit le corps : encolure, tête, oreilles, paupières, mâchoire, queue, et des pattes à
	plusieurs segments (épaule et canon devant ; cuisse, jambe et canon derrière).
]]

return function(Chair)
	local U = Chair.outils
	local bruit, meler, nuance, lisse = U.bruit, U.meler, U.nuance, U.lisse
	local membre, peau, boule, pointe, paupiere, robe = U.membre, U.peau, U.boule, U.pointe, U.paupiere, U.robe
	local segment = U.segment
	local NOIR, IVOIRE, CORNE, BLANC = U.NOIR, U.IVOIRE, U.CORNE, { 255, 255, 255 }
	local max, abs, sqrt, min, floor = math.max, math.abs, math.sqrt, math.min, math.floor
	local sin, cos, pi = math.sin, math.cos, math.pi

	-- Mèche de poils : une goutte aplatie, plantée en (x, y, z) et couchée vers (dx, dy, dz).
	local function meche(m, x, y, z, dx, dy, dz, r, c)
		if U.loin() then
			return
		end
		peau(m, {
			{ x, y, z, r, r * 0.6 },
			{ x + dx * 0.45, y + dy * 0.45, z + dz * 0.45, r * 0.85, r * 0.5 },
			{ x + dx, y + dy, z + dz, r * 0.08, r * 0.08 },
		}, { couleur = c, cotes = 6, pas = 1 })
	end

	Chair.GENRES.quadrupede = function(plan)
		if plan.sculpture then -- forme modelée dans Blender (Sculptures.luau), mêmes gestes
			return Chair.sculpture(plan)
		end
		local loin = U.loin()
		local L, H, W = plan.long, plan.haut, plan.large
		local cou, T = plan.cou, plan.tete
		local base = plan.couleur
		local ventre = plan.ventre or meler(nuance(base, 1.3), { 226, 214, 196 }, 0.25)
		local patte = plan.pattes or nuance(base, 0.62)
		local felin = plan.felin ~= nil
		local couleur = robe(plan, base, function(_, u, x, y, z)
			local c = meler(ventre, base, lisse(-0.85, -0.3, u))
			c = meler(c, nuance(base, 0.7), lisse(0.5, 1, u) * 0.7)
			if plan.taches then
				local t = bruit(x / W * 4.4, y / W * 4.4, z / W * 4.4)
				if felin then -- presque plus de taches sur la tête : elles cachaient les yeux
					t *= 1 - 0.4 * lisse(-L / 2 - W * 0.1 - cou * 0.4, -L / 2 - W * 0.35 - cou * 0.45, z)
				end
				if felin then -- rosettes : un anneau sombre autour d'un cœur plus chaud
					c = meler(c, plan.taches, lisse(0.52, 0.6, t) * (1 - 0.75 * lisse(0.7, 0.78, t)) * 0.92)
				else
					c = meler(c, plan.taches, lisse(0.66, 0.74, t) * 0.9)
				end
			end
			-- poils couchés le long du corps
			return meler(c, nuance(c, 0.8), bruit(x / W * 14, y / W * 14, z / W * 2.6) * 0.8)
		end)
		local epais = plan.epais or 1 -- encolure de l'ours ou du bison
		local hTete, zTete = H + W * 0.3 + cou, -L / 2 - W * 0.3 - cou * 0.45

		------------------------------------------------------------------------
		-- Corps : croupe, flanc creusé, cage, épaules
		------------------------------------------------------------------------
		local corps = membre("corps", { 0, H, L * 0.4 })
		local creux = if felin or plan.touffue or not plan.sabots then 0.08 else 0.05
		peau(corps, {
			{ 0, H + W * 0.06, L / 2 + W * 0.34, W * 0.14, W * 0.18 },
			{ 0, H + W * 0.03, L / 2 + W * 0.18, W * 0.36, W * 0.42 },
			{ 0, H + W * 0.02, L * 0.38, W * 0.5, W * 0.56 },
			{ 0, H + W * creux, L * 0.12, W * 0.45, W * (0.55 - creux) },
			{ 0, H - W * 0.03, -L * 0.14, W * 0.51, W * 0.56 },
			{ 0, H - W * 0.02, -L * 0.34, W * 0.49, W * 0.62 * (0.7 + 0.3 * epais) },
			{ 0, H + W * 0.02, -L * 0.48, W * 0.4, W * 0.52 },
			{ 0, H + W * 0.04, -L * 0.5 - W * 0.16, W * 0.22, W * 0.32 },
			{ 0, H + W * 0.04, -L * 0.5 - W * 0.24, W * 0.08, W * 0.12 },
		}, {
			couleur = couleur,
			cotes = 22,
			pas = 4,
			forme = function(x, y, z, _, r) -- échine creusée, hanches et épaules marquées
				local dy, dx = y - r[2], x - r[1]
				local f = 1
				local cote = abs(dx) / (abs(dx) + abs(dy) + 1e-6)
				f += 0.07 * cote * (math.exp(-((z - L * 0.4) / (W * 0.3)) ^ 2) + math.exp(
					-((z + L * 0.36) / (W * 0.3)) ^ 2
				))
				return r[1] + dx * f, r[2] + dy * (if dy > 0 then 1 - 0.05 * (1 - cote) else 1), z
			end,
		})

		------------------------------------------------------------------------
		-- Encolure : part du garrot, à l'intérieur des épaules, sans pli ni trou
		------------------------------------------------------------------------
		local pcou = { 0, H + W * 0.12, -L * 0.4 }
		local enc = membre("cou", pcou, nil, "corps")
		peau(enc, {
			{ 0, H + W * 0.06, -L * 0.3, W * 0.3, W * 0.36 * epais },
			{ 0, H + W * 0.16 + cou * 0.05, -L * 0.42, W * 0.37 * epais, W * 0.47 * epais },
			{ 0, H + W * 0.26 + cou * 0.3, -L * 0.48 - W * 0.06 - cou * 0.1, W * 0.29 * epais, W * 0.38 * epais },
			{
				0,
				H + W * 0.3 + cou * 0.68,
				-L * 0.5 - W * 0.14 - cou * 0.27,
				max(W * 0.2, T * 0.25) * epais,
				max(W * 0.26, T * 0.3) * epais,
			},
			{ 0, hTete - T * 0.02, zTete + T * 0.14, max(W * 0.17, T * 0.24) * epais, max(W * 0.2, T * 0.27) * epais },
			{ 0, hTete + T * 0.06, zTete - T * 0.06, T * 0.2, T * 0.22 },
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
		if plan.touffue then -- fourrure : plastron, garrot, culotte
			-- jabot bombé et lisse : les mèches posées dessus faisaient des écailles
			local function jabot(t) -- du haut de la gorge (0) au bas du poitrail (1)
				return H + W * (0.5 - 0.62 * t) + cou * 0.55 * (1 - t),
					-L * 0.5 - W * (0.3 - 0.12 * t * t) - cou * 0.34 * (1 - t),
					W * (0.17 + 0.17 * sin(pi * min(1, t * 0.8 + 0.12))) * (0.6 + 0.4 * epais)
			end
			local pts = {}
			for k = 0, 5 do
				local y, z, l = jabot(k / 5)
				pts[k + 1] = { 0, y, z, l, l * 0.62 }
			end
			local function poil(t)
				return meler(couleur(0.5, 0.2, 0, H, 0), ventre, lisse(-0.05, 0.3, t))
			end
			peau(enc, pts, { couleur = poil, cotes = 18, pas = 2 })
		end

		------------------------------------------------------------------------
		-- Tête : crâne, orbites, chanfrein, truffe ; mâchoire à part
		------------------------------------------------------------------------
		local tete = membre("tete", { 0, hTete - T * 0.05, zTete + T * 0.2 }, nil, "cou")
		local bas = plan.museau or 0.34 -- de combien le nez descend
		local fin = plan.fin or 0.2 -- largeur du museau
		local face = plan.face or 1 -- longueur du museau : 0,4 pour un chat, 1 pour un cerf
		local nase = plan.naseaux or 1 -- hauteur du bout du museau : 1 effilé, 1,5 carré comme un cheval
		local function avance(d)
			return zTete - T * (0.22 + (d - 0.22) * face)
		end
		local nez = plan.nez or nuance(base, 0.4)
		local ox, oy, oz = T * 0.29, hTete + T * 0.15, zTete - T * 0.3
		if felin then
			ox, oy, oz = T * 0.23, hTete + T * 0.11, zTete - T * 0.39
		end
		local profil = {
			{ 0, hTete + T * 0.02, zTete + T * 0.36, T * 0.18, T * 0.22 },
			{ 0, hTete + T * 0.1, zTete + T * 0.14, T * 0.34, T * 0.36 },
			{ 0, hTete + T * 0.09, zTete - T * 0.14, T * 0.37, T * 0.37 },
			{ 0, hTete + T * 0.05, zTete - T * 0.36, T * 0.32, T * 0.33 },
			{ 0, hTete - T * bas * 0.08, avance(0.62), T * (fin + 0.05), T * (0.23 + 0.05 * (1 - face)) },
			{ 0, hTete - T * bas * 0.5, avance(0.95), T * fin, T * 0.165 * nase },
			{ 0, hTete - T * bas * 0.7, avance(1.2), T * fin * 0.95, T * 0.14 * nase },
			{ 0, hTete - T * bas * 0.76, avance(1.3), T * fin * 0.6, T * 0.09 * nase },
			{ 0, hTete - T * bas * 0.76, avance(1.33), T * fin * 0.25, T * 0.04 * nase },
		}
		if felin then -- face ronde, museau court
			profil = {}
			for k, q in
				{
					{ 0.02, 0.36, 0.18, 0.22 },
					{ 0.1, 0.14, 0.36, 0.35 },
					{ 0.08, -0.12, 0.42, 0.38 },
					{ 0.03, -0.33, 0.37, 0.33 },
					{ -0.03, -0.5, 0.26, 0.24 },
					{ -0.06, -0.6, 0.14, 0.14 },
					{ -0.06, -0.63, 0.05, 0.05 },
				}
			do
				profil[k] = { 0, hTete + T * q[1], zTete + T * q[2], T * q[3], T * q[4] }
			end
		end
		peau(tete, profil, {
			couleur = function(s, u, x, y, z)
				local c = couleur(s, u * 0.8 + 0.12, x, y, z)
				if plan.masqueClair then -- joues et museau blancs du renard
					c = meler(c, ventre, lisse(0.05, -0.35, u) * 0.95)
				end
				local d = sqrt((abs(x) - ox) ^ 2 + (y - oy) ^ 2 + (z - oz) ^ 2) / T
				c = nuance(c, 1 - 0.4 * lisse(0.15, 0.08, d)) -- tour de l'œil
				return if felin then c else meler(c, nez, lisse(0.86, 0.94, s) * lisse(-0.3, 0.1, u) * 0.92)
			end,
			cotes = 20,
			pas = 3,
			forme = function(x, y, z)
				local d = ((abs(x) - ox * 1.1) / (T * 0.1)) ^ 2
					+ ((y - oy) / (T * 0.075)) ^ 2
					+ ((z - oz) / (T * 0.13)) ^ 2
				local f = math.exp(-d)
				return x * (1 - 0.13 * f), y, z
			end,
		})
		-- mâchoire du bas : s'ouvre et se ferme
		local mach = if loin then tete else membre("machoire", { 0, hTete - T * 0.12, zTete - T * 0.18 }, nil, "tete")
		local ep = if plan.sabots then 0.13 else 0.1 -- ganache des chevaux et des cerfs
		if felin then
			boule(
				mach,
				0,
				hTete - T * 0.24,
				zTete - T * 0.47,
				T * 0.11,
				T * 0.075,
				T * 0.12,
				meler(base, ventre, 0.5),
				12
			)
			for _, x in { -1, 1 } do -- babines
				boule(
					tete,
					x * T * 0.075,
					hTete - T * 0.145,
					zTete - T * 0.575,
					T * 0.1,
					T * 0.078,
					T * 0.085,
					meler(base, ventre, 0.6),
					12
				)
			end
			boule(
				tete,
				0,
				hTete - T * 0.075,
				zTete - T * 0.645,
				T * 0.045,
				T * 0.032,
				T * 0.03,
				plan.nez or { 150, 92, 88 },
				8
			)
		else
			local lg, mont = if plan.sabots then 0.84 else 1, if plan.sabots then T * 0.045 else 0 -- bouche petite, close
			peau(mach, {
				{ 0, hTete - T * 0.14, zTete - T * 0.12, T * 0.24, T * 0.13 },
				{ 0, hTete - T * (0.16 + bas * 0.22), avance(0.62), T * (fin + 0.01) * lg, T * ep },
				{ 0, hTete - T * (0.1 + bas * 0.6) + mont, avance(0.95), T * fin * 0.8 * lg, T * ep * 0.8 },
				{
					0,
					hTete - T * (0.1 + bas * 0.74) + mont,
					avance(1.12) + T * 0.05 * (1 - face) + mont,
					T * fin * 0.66 * lg,
					T * 0.05,
				},
				{
					0,
					hTete - T * (0.1 + bas * 0.75) + mont,
					avance(1.19) + T * 0.07 * (1 - face) + mont,
					T * fin * 0.3,
					T * 0.025,
				},
			}, {
				couleur = function(s, u, x, y, z)
					return if u > 0.8 and s < 0.8 then { 120, 58, 58 } else couleur(s, -0.5, x, y, z)
				end,
				cotes = 14,
				pas = 2,
			})
		end
		if plan.griffes and not loin then -- crocs, visibles quand la gueule s'ouvre
			for _, x in { -1, 1 } do
				local z = if felin then zTete - T * 0.6 else avance(1.14)
				pointe(
					tete,
					x * T * fin * 0.6,
					hTete - T * (bas * 0.7 + (if felin then 0.02 else 0.08)),
					z,
					x * T * fin * 0.58,
					hTete - T * (bas * 0.7 + 0.2),
					z - T * 0.01,
					T * 0.026,
					IVOIRE
				)
			end
		end
		local re = T * (if felin then 0.09 else 0.075) * (if plan.mignon then 1.42 else 1)
		local ex, ez = ox * 1, oz
		local paup = membre("paupieres", { 0, oy, ez }, nil, "tete")
		local membres = { corps, enc, tete }
		if mach ~= tete then
			table.insert(membres, mach)
		end
		local feu = plan.yeux and membre("lueur", { 0, 0, 0 }, nil, "tete") -- yeux qui brillent dans le noir
		if feu then
			feu.lueur = plan.yeux
			table.insert(membres, feu)
		end
		for _, x in { -1, 1 } do
			-- œil tourné vers le côté et l'avant
			local lx, lz = x * (if felin then 0.4 else 0.75), if felin then -0.91 else -0.66
			if feu then
				boule(feu, x * ex, oy, ez, re * 1.08, re * 1.08, re * 1.08, BLANC, 12)
			else
				boule(tete, x * ex, oy, ez, re, re, re, plan.iris or { 48, 32, 24 }, 12)
				boule(
					tete,
					x * ex + lx * re * 0.62,
					oy,
					ez + lz * re * 0.62,
					re * (if felin then 0.3 else 0.5),
					re * 0.56,
					re * 0.5,
					NOIR,
					8
				)
				local ix, iz = x * ex + lx * re * 0.86, ez + lz * re * 0.86
				boule(tete, ix, oy + re * 0.42, iz, re * 0.2, re * 0.2, re * 0.2, BLANC, 6)
			end
			-- la paupière coiffe tout l'œil, tournée comme lui : deux calottes, devant et de côté
			paupiere(
				paup,
				x * (ex + re * 0.1),
				oy,
				ez,
				re * 1.16,
				if plan.mignon then 0.9 else 0.62,
				2.3,
				nuance(base, 0.72),
				nuance(base, 0.3)
			)
			if not felin then
				boule(
					tete,
					x * T * fin * 0.42,
					hTete - T * (bas * 0.66),
					avance(1.29),
					T * 0.032,
					T * 0.026,
					T * 0.04,
					NOIR,
					7
				)
			end
			if not loin and T > 0.4 and not felin then -- commissure : un trait sombre sépare les deux mâchoires
				peau(tete, {
					{ x * T * (fin + 0.035), hTete - T * (0.1 + bas * 0.12), avance(0.6), T * 0.007, T * 0.009 },
					{ x * T * fin * 0.93, hTete - T * (0.07 + bas * 0.55), avance(0.95), T * 0.007, T * 0.009 },
					{ x * T * fin * 0.6, hTete - T * (0.06 + bas * 0.76), avance(1.22), T * 0.006, T * 0.008 },
				}, { couleur = nuance(nez, 0.6), cotes = 5, pas = 3 })
			end
			if not plan.sabots and not plan.grosses and not loin or felin and not loin then -- moustaches
				for n = 0, 2 do
					local y, z =
						hTete - T * (bas * 0.78 + 0.02 * n),
						(if felin then zTete - T * 0.6 else avance(1.08)) + n * T * 0.03
					peau(tete, {
						{ x * T * fin * 0.8, y, z, T * 0.007, T * 0.007 },
						{ x * T * (fin + 0.22), y + T * (0.03 - n * 0.05), z + T * 0.06, T * 0.005, T * 0.005 },
						{ x * T * (fin + 0.4), y - T * (0.02 + n * 0.07), z + T * 0.16, T * 0.002, T * 0.002 },
					}, { couleur = { 226, 222, 214 }, cotes = 5, pas = 2 })
				end
			end
			-- oreille en cornet, creusée devant ; elle bouge toute seule
			local e = plan.oreilles or T * 0.36
			local rond = if plan.rondes then 1 else 0
			local pied = { x * T * 0.22, hTete + T * 0.3, zTete + T * 0.12 }
			local or_ = if loin then tete else membre(if x < 0 then "oreilleG" else "oreilleD", pied, nil, "tete")
			-- loup, renard, chat : un triangle large, posé sur le crâne ; cerf et cheval : une feuille étroite
			local triangle = not plan.sabots and rond == 0
			local large = max(T * 0.12, e * (0.2 + 0.2 * rond))
			if triangle then
				large = max(T * 0.17, e * 0.36)
			end
			peau(or_, {
				{ pied[1], pied[2] - T * 0.04, pied[3], if triangle then large * 0.92 else T * 0.08, T * 0.075 },
				{ x * (T * 0.24 + e * 0.06), hTete + T * 0.32 + e * 0.2, zTete + T * 0.13, large * 0.95, T * 0.075 },
				{
					x * (T * 0.26 + e * 0.12),
					hTete + T * 0.33 + e * 0.5,
					zTete + T * 0.14,
					if triangle then large * 0.78 else large,
					T * 0.06,
				},
				{
					x * (T * 0.27 + e * 0.18),
					hTete + T * 0.34 + e * 0.8,
					zTete + T * 0.13,
					large * (if triangle then 0.4 else 0.5 + 0.38 * rond),
					T * 0.035,
				},
				{
					x * (T * 0.27 + e * 0.22),
					hTete + T * 0.34 + e,
					zTete + T * 0.12,
					T * (0.02 + 0.05 * rond),
					T * 0.02,
				},
			}, {
				couleur = function(s, u, px, py, pz)
					if u < -0.35 and s > 0.12 and s < 0.9 then
						return meler(ventre, { 206, 142, 130 }, 0.45)
					end
					local c = nuance(couleur(s, 0.6, px, py, pz), 0.88)
					return if plan.masqueClair then meler(c, { 34, 26, 24 }, lisse(0.35, 0.7, s)) else c
				end,
				cotes = 14,
				pas = 3,
				forme = function(px, py, pz, _, r)
					local dz = pz - r[3]
					if dz < 0 then -- le devant s'enfonce : un vrai creux
						local bord = lisse(0, 0.85, abs(px - r[1]) / r[4])
						dz = dz * bord + r[5] * 0.55 * (1 - bord)
					end
					return px, py, r[3] + dz
				end,
			})
			if or_ ~= tete then
				table.insert(membres, or_)
			end

			if plan.bois then -- ramure : une perche courbée et ses andouillers
				local B, os = plan.bois, { 150, 122, 90 }
				local bx, by, bz = x * T * 0.16, hTete + T * 0.36, zTete + T * 0.1
				local e1 = max(T * 0.075, B * 0.035)
				local function corne(s, _, px, py, pz) -- sombre et rugueuse en bas, pointes polies
					return nuance(meler(os, IVOIRE, s * s), 0.82 + 0.3 * bruit(px / e1 * 3, py / e1, pz / e1 * 3))
				end
				boule(tete, bx, by, bz, e1 * 1.7, e1 * 0.8, e1 * 1.7, nuance(os, 0.8), 9) -- meule
				peau(tete, {
					{ bx, by, bz, e1 * 1.2, e1 * 1.2 },
					{ bx + x * B * 0.2, by + B * 0.22, bz + B * 0.12, e1, e1 },
					{ bx + x * B * 0.4, by + B * 0.5, bz + B * 0.2, e1 * 0.85, e1 * 0.85 },
					{ bx + x * B * 0.5, by + B * 0.8, bz + B * 0.1, e1 * 0.6, e1 * 0.6 },
					{ bx + x * B * 0.44, by + B * 1.05, bz - B * 0.06, e1 * 0.15, e1 * 0.15 },
				}, { couleur = corne, cotes = 10, pas = 4 })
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
					}, { couleur = corne, cotes = 8, pas = 2 })
				end
			elseif plan.cornes then -- cornes recourbées et annelées (bouquetin, chèvre, bison)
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
					cotes = 10,
					pas = 8,
					forme = function(px, py, pz, _, r)
						local f = 1 + 0.1 * sin(pz / C * 40 + py / C * 40)
						return r[1] + (px - r[1]) * f, r[2] + (py - r[2]) * f, r[3] + (pz - r[3]) * f
					end,
				})
			end
		end
		if #paup.t > 0 then
			table.insert(membres, paup)
		end

		local crin = plan.criniere
		if crin then
			local nb = if loin then 6 else 13
			for n = 0, nb do -- mèches fines qui retombent le long de l'encolure
				local s = n / nb
				local y = H + W * 0.56 + (hTete + T * 0.36 - H - W * 0.56) * s
				local z = -L * 0.38 + (zTete + T * 0.16 + L * 0.38) * s
				local cote = 0.75 + 0.3 * bruit(n, 3, 3)
				local long = 0.75 + 0.45 * bruit(n, 7, 1)
				peau(enc, {
					{ -W * 0.02, y - W * 0.03, z + W * 0.04, W * 0.05, W * 0.1 },
					{ W * 0.09 * cote, y + W * 0.05, z + W * 0.08, W * 0.055, W * 0.11 },
					{ W * 0.26 * cote, y - W * 0.3 * long, z + W * 0.12, W * 0.035, W * 0.1 },
					{ W * 0.29 * cote, y - W * 0.68 * long, z + W * 0.17, W * 0.008, W * 0.02 },
				}, {
					couleur = function(sm)
						return nuance(crin, 0.74 + 0.2 * (n % 3) * 0.5 + 0.3 * sm)
					end,
					cotes = 8,
					pas = 2,
				})
			end
			for n = -1, 1 do -- toupet
				peau(tete, {
					{ n * T * 0.05, hTete + T * 0.44, zTete + T * 0.16, T * 0.06, T * 0.05 },
					{ n * T * 0.08, hTete + T * 0.45, zTete - T * 0.18, T * 0.06, T * 0.04 },
					{
						n * T * 0.1 + T * 0.02,
						hTete + T * (0.26 - abs(n) * 0.05),
						zTete - T * 0.5,
						T * 0.012,
						T * 0.012,
					},
				}, { couleur = nuance(crin, 0.9 + n * 0.12), cotes = 7, pas = 2 })
			end
		end

		------------------------------------------------------------------------
		-- Queue
		------------------------------------------------------------------------
		if plan.queue and plan.queue > 0 then
			local Q = plan.queue
			local y0, z0 = H + W * 0.22, L / 2 + W * 0.24
			local queue = membre("queue", { 0, y0, z0 }, nil, "corps")
			local leve = plan.leve or -0.75 -- pente de la queue
			local function teinte(s, u, x, y, z)
				local c = crin or couleur(s, u * 0.5 + 0.3, x, y, z)
				return if plan.bout
					then meler(c, plan.bout, lisse(0.66, 0.78, s))
					else nuance(c, 0.85 + 0.25 * bruit(x * 14 / W, y * 3 / W, z * 3 / W))
			end
			local function ou(s) -- point de la queue, de 0 à 1
				return y0 + Q * leve * s ^ 1.25 + W * 0.1 * sin(s * pi), z0 + Q * 0.68 * (1 - max(0, 1 - s) ^ 1.8)
			end
			if crin then -- crins : un faisceau de longues mèches
				for n = 0, (if loin then 2 else 6) do
					local a = n * 2.4
					local ec = if n == 0 then 0 else W * 0.1
					local pts = {}
					for k = 0, 4 do
						local s = k / 4
						local y, z = ou(s * (0.85 + 0.2 * bruit(n, 2, 8)))
						local r = W * (if loin then 0.15 else 0.1) * (0.6 + 1.1 * s) * (if k == 4 then 0.1 else 1)
						pts[k + 1] =
							{ cos(a) * ec * (0.3 + s), y + sin(a) * ec * 0.4, z + sin(a) * ec * (0.3 + s), r, r }
					end
					peau(queue, pts, {
						couleur = function(s)
							return nuance(crin, 0.72 + 0.12 * (n % 3) + 0.2 * s)
						end,
						cotes = 8,
						pas = 2,
					})
				end
			else
				local g = if plan.touffue then 0.3 else 0.095
				local places = {}
				local pts = {}
				for k, q in
					{ { 0, 0.42 }, { 0.22, 0.78 }, { 0.52, 1.12 }, { 0.78, 0.92 }, { 0.93, 0.48 }, { 1.03, 0.06 } }
				do
					local y, z = ou(q[1])
					local r = W * g * (if plan.touffue then q[2] else max(q[2], 0.35) * (if k > 4 then 0.6 else 1))
					places[k] = q[1]
					pts[k] = { 0, y, z, r, r }
				end
				peau(queue, pts, {
					couleur = function(s2, u, x, y, z) -- rang de l'anneau → distance réelle le long de la queue
						local k = min(4, floor(s2 * 5))
						local d, f = places[k + 1], places[k + 2]
						return teinte(d + (f - d) * (s2 * 5 - k), u, x, y, z)
					end,
					cotes = 14,
					pas = 3,
				})
				if plan.touffue then
					for n = 0, 20 do -- mèches couchées, qui débordent à peine
						local s, a = 0.24 + 0.027 * n, n * 2.4
						local y, z = ou(s)
						local y2, z2 = ou(s + 0.24)
						local r = W * g * (1.12 - 1.1 * abs(s - 0.52))
						meche(
							queue,
							cos(a) * r * 0.8,
							y + sin(a) * r * 0.8,
							z,
							-cos(a) * r * 0.1,
							y2 - y - sin(a) * r * 0.1,
							z2 - z,
							W * 0.06,
							teinte(s + 0.1, 0.2, cos(a) * r, y, z)
						)
					end
				end
			end
			table.insert(membres, queue)
		end

		------------------------------------------------------------------------
		-- Pattes
		------------------------------------------------------------------------
		local sabots = plan.sabots
		local g = plan.grosses or 1
		local teintePatte = function(s, _, x, y, z)
			local c = couleur(s, 0.1, x, y, z)
			return meler(c, patte, lisse(0.66, 0.3, y / H))
		end
		for _, z in { -1, 1 } do
			for _, x in { -1, 1 } do
				local nom = `{if z < 0 then "A" else "P"}{if x < 0 then "G" else "D"}`
				local phase = if x * z < 0 then 0 else pi
				local px = x * W * 0.29
				local pts, haut, milieu, basm
				if z < 0 then
					local zz = -L * 0.38
					pts = {
						{ px * 0.8, H + W * 0.16, zz + W * 0.04, W * 0.15, W * 0.27 },
						{ px, H * 0.84, zz - W * 0.03, W * 0.2 * g, W * 0.29 * g },
						{ px * 1.03, H * 0.62, zz, W * 0.145 * g, W * 0.18 * g },
						{ px * 1.03, H * 0.44, zz - W * 0.03, W * 0.11 * g, W * 0.125 * g },
						{ px * 1.03, H * 0.38, zz - W * 0.02, W * 0.1 * g, W * 0.112 * g },
						{ px * 1.03, H * 0.22, zz + W * 0.02, W * 0.072 * g, W * 0.082 * g },
						{ px * 1.03, H * 0.1, zz, W * 0.088 * g, W * 0.1 * g },
						{ px * 1.03, H * 0.045, zz - W * 0.05, W * 0.1 * g, W * 0.12 * g },
					}
					haut = membre("patte" .. nom, { px, H * 0.9, zz }, phase, "corps")
					basm = if loin
						then haut
						else membre("canon" .. nom, { px, H * 0.42, zz - W * 0.02 }, phase, "patte" .. nom)
					if loin then
						segment(haut, pts, 1, 8, teintePatte, 12)
					else
						segment(haut, pts, 1, 4, teintePatte, 14)
						segment(basm, pts, 4, 8, teintePatte, 12)
					end
				else
					local zz = L * 0.4
					pts = {
						{ px * 0.75, H + W * 0.18, zz + W * 0.02, W * 0.19, W * 0.33 },
						{ px, H * 0.86, zz - W * 0.02, W * 0.24 * g, W * 0.38 * g },
						{ px * 1.05, H * 0.64, zz - W * 0.08, W * 0.18 * g, W * 0.25 * g },
						{ px * 1.05, H * 0.47, zz + W * 0.08, W * 0.112 * g, W * 0.145 * g },
						{ px * 1.05, H * 0.37, zz + W * 0.22, W * 0.085 * g, W * 0.12 * g },
						{ px * 1.05, H * 0.22, zz + W * 0.17, W * 0.075 * g, W * 0.086 * g },
						{ px * 1.05, H * 0.1, zz + W * 0.12, W * 0.088 * g, W * 0.1 * g },
						{ px * 1.05, H * 0.045, zz + W * 0.06, W * 0.1 * g, W * 0.12 * g },
					}
					haut = membre("patte" .. nom, { px, H * 0.92, zz }, phase, "corps")
					if loin then
						segment(haut, pts, 1, 8, teintePatte, 12)
						basm = haut
					else
						milieu = membre("jarret" .. nom, { px * 1.05, H * 0.62, zz - W * 0.08 }, phase, "patte" .. nom)
						basm = membre("canon" .. nom, { px * 1.05, H * 0.37, zz + W * 0.2 }, phase, "jarret" .. nom)
						segment(haut, pts, 1, 3, teintePatte, 14)
						segment(milieu, pts, 3, 5, teintePatte, 13)
						segment(basm, pts, 5, 8, teintePatte, 12)
					end
				end
				local pied = pts[#pts]
				if sabots then
					peau(basm, {
						{ pied[1], H * 0.08, pied[3] + W * 0.01, W * 0.1 * g, W * 0.12 * g },
						{ pied[1], H * 0.06, pied[3], W * 0.118 * g, W * 0.138 * g },
						{ pied[1], 0.02, pied[3] - W * 0.03, W * 0.145 * g, W * 0.17 * g },
						{ pied[1], 0, pied[3] - W * 0.03, W * 0.14 * g, W * 0.165 * g },
					}, {
						couleur = function(_, _, _, y)
							return nuance(CORNE, 0.85 + 0.3 * lisse(0, H * 0.06, y))
						end,
						cotes = 12,
						pas = 1,
						bout = 0,
						forme = function(sx, sy, sz, _, r) -- pied fendu des cerfs, chèvres et bisons
							if not crin and sz < r[3] and abs(sx - r[1]) < r[4] * 0.3 then
								sz = r[3] + (sz - r[3]) * 0.7
							end
							return sx, sy, sz
						end,
					})
				else
					peau(basm, { -- paume
						{ pied[1], H * 0.05, pied[3] + W * 0.12, W * 0.08 * g, H * 0.035 },
						{ pied[1], H * 0.055, pied[3] - W * 0.02, W * 0.125 * g, H * 0.05 },
						{ pied[1], H * 0.045, pied[3] - W * 0.16, W * 0.12 * g, H * 0.04 },
						{ pied[1], H * 0.035, pied[3] - W * 0.22, W * 0.07 * g, H * 0.025 },
					}, { couleur = nuance(patte, 0.94), cotes = 12, pas = 2 })
					for e = 0, (if loin then -1 else 3) do -- quatre doigts
						local dx = (e - 1.5) * W * 0.062 * g
						local dz = pied[3] - W * (if e == 0 or e == 3 then 0.2 else 0.25) * (0.8 + 0.2 * g)
						boule(
							basm,
							pied[1] + dx,
							H * 0.038,
							dz,
							W * 0.042 * g,
							H * 0.036,
							W * 0.075 * g,
							nuance(patte, 0.88),
							8
						)
						if plan.griffes then
							pointe(
								basm,
								pied[1] + dx,
								H * 0.045,
								dz - W * 0.05,
								pied[1] + dx * 1.1,
								H * 0.006,
								dz - W * 0.16 * (0.7 + 0.3 * g),
								W * 0.024 * g,
								CORNE
							)
						end
					end
				end
				if plan.touffue and z > 0 then -- culotte
					for n = 0, 2 do
						meche(
							haut,
							px * 0.95,
							H * (0.88 - n * 0.09),
							L * 0.4 + W * (0.26 - n * 0.06),
							0,
							-H * 0.13,
							W * 0.12,
							W * 0.1,
							nuance(base, 0.95 + n * 0.08)
						)
					end
				end
				table.insert(membres, haut)
				if milieu then
					table.insert(membres, milieu)
				end
				if basm ~= haut then
					table.insert(membres, basm)
				end
			end
		end
		return membres
	end

	----------------------------------------------------------------------------
	-- Lapin : ramassé, grosses cuisses, longues oreilles, pompon
	----------------------------------------------------------------------------
	Chair.GENRES.lapin = function(plan)
		local loin = U.loin()
		local h, base = plan.haut, plan.couleur
		local ventre = plan.ventre or meler(nuance(base, 1.2), { 250, 246, 238 }, 0.6)
		local couleur = robe(plan, base, function(_, u, x, y, z)
			local c = meler(ventre, base, lisse(-0.8, -0.2, u))
			c = meler(c, nuance(base, 0.78), lisse(0.4, 1, u) * 0.7)
			return meler(c, nuance(c, 0.82), bruit(x / h * 26, y / h * 26, z / h * 6) * 0.8)
		end)
		local function P(liste)
			for _, q in liste do
				for k = 1, 5 do
					q[k] *= h
				end
			end
			return liste
		end
		local corps = membre("corps", { 0, 0.3 * h, 0.35 * h })
		peau(
			corps,
			P({
				{ 0, 0.36, 0.74, 0.16, 0.18 },
				{ 0, 0.44, 0.62, 0.32, 0.35 },
				{ 0, 0.53, 0.36, 0.4, 0.46 },
				{ 0, 0.54, 0.04, 0.38, 0.44 },
				{ 0, 0.5, -0.24, 0.31, 0.36 },
				{ 0, 0.54, -0.44, 0.25, 0.3 },
				{ 0, 0.64, -0.55, 0.19, 0.22 },
				{ 0, 0.74, -0.56, 0.1, 0.12 },
			}),
			{ couleur = couleur, cotes = 22, pas = 3 }
		)
		local tete = membre("tete", { 0, 0.76 * h, -0.5 * h }, nil, "corps")
		local ox, oy, oz = 0.165 * h, 1.0 * h, -0.68 * h
		peau(
			tete,
			P({
				{ 0, 0.86, -0.36, 0.12, 0.14 },
				{ 0, 0.93, -0.46, 0.2, 0.22 },
				{ 0, 0.95, -0.62, 0.215, 0.235 },
				{ 0, 0.92, -0.78, 0.17, 0.19 },
				{ 0, 0.87, -0.9, 0.125, 0.135 },
				{ 0, 0.86, -0.97, 0.08, 0.08 },
				{ 0, 0.865, -0.99, 0.03, 0.03 },
			}),
			{
				couleur = function(s, u, x, y, z)
					local c = couleur(s, u + 0.1, x, y, z)
					return meler(c, ventre, lisse(0.62, 0.85, s) * 0.55)
				end,
				cotes = 20,
				pas = 3,
				forme = function(x, y, z)
					local d = ((abs(x) - ox * 1.15) / (0.07 * h)) ^ 2
						+ ((y - oy) / (0.06 * h)) ^ 2
						+ ((z - oz) / (0.09 * h)) ^ 2
					return x * (1 - 0.14 * math.exp(-d)), y, z
				end,
			}
		)
		boule(tete, 0, 0.9 * h, -0.985 * h, 0.032 * h, 0.022 * h, 0.02 * h, { 206, 132, 128 }, 8) -- nez rose
		for _, x in { -1, 1 } do -- babines et moustaches
			boule(tete, x * 0.045 * h, 0.835 * h, -0.95 * h, 0.06 * h, 0.05 * h, 0.05 * h, ventre, 10)
			if not loin then
				for n = 0, 2 do
					peau(
						tete,
						P({
							{ x * 0.08, 0.84 - n * 0.015, -0.96, 0.004, 0.004 },
							{ x * 0.2, 0.86 - n * 0.04, -0.94, 0.003, 0.003 },
							{ x * 0.32, 0.84 - n * 0.06, -0.88, 0.0015, 0.0015 },
						}),
						{ couleur = { 236, 232, 226 }, cotes = 5, pas = 2 }
					)
				end
			end
		end
		local membres = { corps, tete }
		local paup = membre("paupieres", { 0, oy, oz }, nil, "tete")
		local e = (plan.oreilles or 0.9) * 0.9
		for _, x in { -1, 1 } do
			local r = 0.05 * h
			boule(tete, x * ox, oy, oz, r, r, r, plan.iris or { 44, 26, 22 }, 12)
			boule(
				tete,
				x * (ox + r * 0.7),
				oy + r * 0.4,
				oz - r * 0.5,
				r * 0.22,
				r * 0.22,
				r * 0.22,
				{ 255, 255, 255 },
				6
			)
			paupiere(paup, x * (ox + r * 0.1), oy, oz, r * 1.16, 0.75, 2.3, nuance(base, 0.85), nuance(base, 0.5))
			local pied = { x * 0.075 * h, 1.12 * h, -0.52 * h }
			local or_ = if loin then tete else membre(if x < 0 then "oreilleG" else "oreilleD", pied, nil, "tete")
			local function o(t, l, ep)
				return {
					pied[1] + x * 0.09 * e * t,
					pied[2] - 0.05 * h + e * t * 0.95,
					pied[3] + e * 0.34 * t * t,
					l * h,
					ep * h,
				}
			end
			peau(or_, {
				o(0, 0.045, 0.045),
				o(0.2, 0.075, 0.045),
				o(0.5, 0.1, 0.035),
				o(0.82, 0.075, 0.025),
				o(1, 0.015, 0.012),
			}, {
				couleur = function(s, u, px, py, pz)
					return if u < -0.3
							and s > 0.1
							and s < 0.92
						then meler(ventre, { 224, 158, 150 }, 0.6)
						else nuance(couleur(s, 0.5, px, py, pz), 0.95)
				end,
				cotes = 14,
				pas = 3,
				forme = function(px, py, pz, _, q)
					local dz = pz - q[3]
					if dz < 0 then
						local bord = lisse(0, 0.85, abs(px - q[1]) / q[4])
						dz = dz * bord + q[5] * 0.5 * (1 - bord)
					end
					return px, py, q[3] + dz
				end,
			})
			if or_ ~= tete then
				table.insert(membres, or_)
			end
		end
		if #paup.t > 0 then
			table.insert(membres, paup)
		end
		local queue = membre("queue", { 0, 0.42 * h, 0.72 * h }, nil, "corps")
		boule(queue, 0, 0.44 * h, 0.8 * h, 0.13 * h, 0.13 * h, 0.12 * h, { 250, 248, 244 }, 12)
		for n = 0, 11 do
			local a = n * 2.4
			meche(
				queue,
				cos(a) * 0.08 * h,
				0.45 * h + sin(a) * 0.08 * h,
				0.84 * h,
				cos(a) * 0.09 * h,
				sin(a) * 0.09 * h + 0.03 * h,
				0.07 * h,
				0.05 * h,
				{ 252, 250, 246 }
			)
		end
		table.insert(membres, queue)
		for _, x in { -1, 1 } do
			local nom = if x < 0 then "G" else "D"
			local av = membre("patteA" .. nom, { x * 0.13 * h, 0.4 * h, -0.36 * h }, if x < 0 then 0 else 0.5, "corps")
			peau(
				av,
				P({
					{ x * 0.13, 0.5, -0.34, 0.1, 0.13 },
					{ x * 0.14, 0.32, -0.38, 0.085, 0.1 },
					{ x * 0.135, 0.14, -0.42, 0.058, 0.066 },
					{ x * 0.135, 0.055, -0.46, 0.062, 0.055 },
					{ x * 0.135, 0.04, -0.54, 0.055, 0.04 },
				}),
				{
					couleur = function(s, _, px, py, pz)
						return meler(couleur(s, 0.2, px, py, pz), ventre, lisse(0.5, 1, s) * 0.6)
					end,
					cotes = 12,
					pas = 3,
				}
			)
			local ar = membre("patteP" .. nom, { x * 0.27 * h, 0.42 * h, 0.4 * h }, if x < 0 then 0.2 else 0.4, "corps")
			peau(
				ar,
				P({ -- grosse cuisse repliée
					{ x * 0.24, 0.36, 0.72, 0.09, 0.12 },
					{ x * 0.29, 0.38, 0.56, 0.17, 0.27 },
					{ x * 0.31, 0.36, 0.34, 0.17, 0.3 },
					{ x * 0.3, 0.27, 0.12, 0.13, 0.19 },
					{ x * 0.28, 0.2, 0, 0.06, 0.08 },
				}),
				{
					couleur = function(s, u, px, py, pz)
						return couleur(s, u * 0.5 + 0.25, px, py, pz)
					end,
					cotes = 16,
					pas = 3,
				}
			)
			local pied = if loin
				then ar
				else membre("canonP" .. nom, { x * 0.28 * h, 0.08 * h, 0.52 * h }, ar.phase, "patteP" .. nom)
			peau(
				pied,
				P({ -- long pied à plat
					{ x * 0.28, 0.09, 0.56, 0.06, 0.07 },
					{ x * 0.28, 0.07, 0.36, 0.075, 0.065 },
					{ x * 0.29, 0.06, 0.08, 0.082, 0.058 },
					{ x * 0.3, 0.05, -0.1, 0.075, 0.045 },
					{ x * 0.3, 0.045, -0.16, 0.03, 0.02 },
				}),
				{ couleur = meler(base, ventre, 0.6), cotes = 12, pas = 2 }
			)
			table.insert(membres, av)
			table.insert(membres, ar)
			if pied ~= ar then
				table.insert(membres, pied)
			end
		end
		return membres
	end
end
