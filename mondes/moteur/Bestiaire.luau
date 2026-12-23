--!native
--!optimize 2
--[[
	Bestiaire de la fabrique : la peau lisse de ses créatures (lib/creatures.luau) et de ses monstres
	marins (lib/monstres.luau). Module PUR : ajoute des genres à Chair, avec les mêmes outils.

	Tout est dessiné à l'échelle 1, comme le dinosaure : dos à 7,75 studs, tête vers -Z. Le plan porte
	l'échelle `k`. Ce qui brille la nuit (yeux, flammes, runes) est un membre à part, avec sa couleur
	dans `lueur` : il suit le membre qui le porte. De loin (`O.loin()`), même silhouette, dix fois
	moins de triangles : plumes plates, pas de paupières, gueule fermée.

	Rappel de `peau` : anneaux { x, y, z, demi-largeur, demi-hauteur }. Le « dessus » (u = 1) est le
	dos quand les anneaux vont de la queue vers la tête, l'avant quand ils descendent.
]]

return function(Chair)
	local O = Chair.outils
	local bruit, meler, nuance, lisse = O.bruit, O.meler, O.nuance, O.lisse
	local membre, sommet, triangle = O.membre, O.sommet, O.triangle
	local boule, pointe, robe, paupiere = O.boule, O.pointe, O.robe, O.paupiere
	local max, abs, sqrt = math.max, math.abs, math.sqrt
	local sin, cos, pi = math.sin, math.cos, math.pi

	local BLANC, NOIR, IVOIRE = { 250, 250, 246 }, { 20, 17, 17 }, { 238, 230, 208 }
	local OR, ORANGE, CORNE = { 240, 188, 78 }, { 240, 146, 48 }, { 58, 50, 44 }

	local function peau(m, couleur, cotes, pas, points)
		for _, q in points do
			q[5] = q[5] or q[4]
		end
		O.peau(m, points, { couleur = couleur, cotes = cotes, pas = pas })
	end

	-- Voile mince et fermé, tendu sur une grille de points : membrane d'aile, plume, nageoire.
	-- couleur(i, j) : avancement 0..1 dans chaque sens de la grille.
	local function voile(m, grille, e, couleur)
		local n, p = #grille, #grille[1]
		local faces = { {}, {} }
		for i = 1, n do
			for j = 1, p do
				local a, b = grille[max(1, i - 1)][j], grille[math.min(n, i + 1)][j]
				local c, d = grille[i][max(1, j - 1)], grille[i][math.min(p, j + 1)]
				local ux, uy, uz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
				local vx, vy, vz = d[1] - c[1], d[2] - c[2], d[3] - c[3]
				local x, y, z = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
				local l = max(1e-6, sqrt(x * x + y * y + z * z)) / e
				local q = grille[i][j]
				local t = couleur((i - 1) / (n - 1), (j - 1) / (p - 1))
				table.insert(faces[1], sommet(m, q[1] + x / l, q[2] + y / l, q[3] + z / l, t))
				table.insert(faces[2], sommet(m, q[1] - x / l, q[2] - y / l, q[3] - z / l, nuance(t, 0.82)))
			end
		end
		local function f(k, i, j)
			return faces[k][(i - 1) * p + j]
		end
		local function carre(a, b, c, d)
			triangle(m, a, b, c)
			triangle(m, c, b, d)
		end
		for i = 1, n - 1 do
			for j = 1, p - 1 do
				carre(f(1, i, j), f(1, i + 1, j), f(1, i, j + 1), f(1, i + 1, j + 1))
				carre(f(2, i, j), f(2, i, j + 1), f(2, i + 1, j), f(2, i + 1, j + 1))
			end
			if not O.loin() then -- la tranche
				carre(f(1, i, 1), f(2, i, 1), f(1, i + 1, 1), f(2, i + 1, 1))
				carre(f(1, i, p), f(1, i + 1, p), f(2, i, p), f(2, i + 1, p))
			end
		end
		for j = 1, if O.loin() then 0 else p - 1 do
			carre(f(1, 1, j), f(1, 1, j + 1), f(2, 1, j), f(2, 1, j + 1))
			carre(f(1, n, j), f(2, n, j), f(1, n, j + 1), f(2, n, j + 1))
		end
	end

	-- Plume : de `a` à `b`, demi-largeur `l`, posée à plat sur un plan de normale `n`. `simple` : pour
	-- celles qu'on pose par dizaines (colliers, fourrures).
	local PROFIL = { 0.42, 0.9, 1, 0.8, 0.14 }
	local function plume(m, a, b, l, n, c, bout, simple: boolean?)
		local dx, dy, dz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
		local sx, sy, sz = dy * n[3] - dz * n[2], dz * n[1] - dx * n[3], dx * n[2] - dy * n[1]
		local q = max(1e-6, sqrt(sx * sx + sy * sy + sz * sz))
		sx, sy, sz = sx / q, sy / q, sz / q
		local grille = {}
		for i = 1, 5, if simple or O.finesse() < 0.8 then 2 else 1 do -- moins d'anneaux sur téléphone
			local t = (i - 1) / 4
			local rang = {}
			table.insert(grille, rang)
			for j = -1, 1, if O.loin() then 2 else 1 do
				local w, h = j * l * PROFIL[i], l * (0.26 * (1 - abs(j)) + 0.3 * sin(t * pi))
				rang[#rang + 1] = {
					a[1] + dx * t + sx * w + n[1] * h,
					a[2] + dy * t + sy * w + n[2] * h,
					a[3] + dz * t + sz * w + n[3] * h,
				}
			end
		end
		voile(m, grille, 0.045, function(i, j)
			local t = meler(c, bout or nuance(c, 0.7), lisse(0.35, 1, i))
			return nuance(t, if j == 0.5 then 0.9 else 1.04)
		end)
	end

	-- Un membre qui en suit un autre : il vient juste après lui dans la liste.
	local function suivant(porteur, nom, pivot)
		local m = membre(nom, pivot, nil, porteur.nom)
		porteur.suite = porteur.suite or {}
		table.insert(porteur.suite, m)
		return m
	end

	-- Grands yeux ronds de dessin animé : blanc, iris, pupille, reflet, et une paupière qui cligne.
	local function yeux(m, x, y, z, r, iris, peauAutour)
		local paup = suivant(m, "paupieres", { 0, y, z })
		for _, s in { -1, 1 } do
			boule(m, s * x, y, z, r, r * 1.08, r * 0.8, BLANC, 14)
			if O.loin() then
				boule(m, s * (x + r * 0.16), y, z - r * 0.62, r * 0.6, r * 0.66, r * 0.4, NOIR, 10)
				continue
			end
			boule(m, s * (x + r * 0.12), y, z - r * 0.4, r * 0.68, r * 0.76, r * 0.52, iris, 12)
			boule(m, s * (x + r * 0.16), y, z - r * 0.62, r * 0.44, r * 0.5, r * 0.4, NOIR, 10)
			boule(m, s * x + r * 0.3, y + r * 0.34, z - r * 0.93, r * 0.19, r * 0.19, r * 0.14, BLANC, 8)
			paupiere(paup, s * x, y, z, r * 1.2, 0.95, 2.6, nuance(peauAutour, 0.86), nuance(peauAutour, 0.42))
		end
	end

	-- Mâchoire du bas, qui s'ouvre quand la créature crie ; de loin, elle reste avec la tête.
	local function gueule(tete, y, z)
		return if O.loin() then tete else suivant(tete, "machoire", { 0, y, z })
	end

	-- Un genre dessiné à l'échelle 1, puis agrandi de `plan.k`. Tout suit le corps, sauf ce qui suit déjà
	-- un autre membre. `allure` : longueur des jambes, et sa façon d'aller (voir Chair.ALLURES).
	local SEULS = { corp = true, oeuf = true, tent = true } -- un anneau de serpent sort de l'eau tout seul
	local TETE = { tete = true, mach = true, paup = true, orei = true }
	local function genre(nom, allure, dessiner)
		Chair.ALLURES[nom] = allure
		Chair.GENRES[nom] = function(plan)
			local k, un = plan.k or 1, table.clone(plan)
			un.k = 1
			local membres, tete = {}, nil
			for _, m in dessiner(un) do
				if m.nom == "tete" then
					tete = m
				end
				if not SEULS[string.sub(m.nom, 1, 4)] then
					m.parent = m.parent or "corps"
				end
				table.insert(membres, m)
				for _, s in m.suite or {} do
					table.insert(membres, s)
				end
			end
			-- un bébé a une grosse tête
			local grosse = if plan.petit and tete and tete.pivot[2] > 8 then table.clone(tete.pivot) else nil
			for _, m in membres do
				local deTete = TETE[string.sub(m.nom, 1, 4)] or m.parent == "tete"
				for _, liste in { m.p, m.pivot } do
					for i, v in liste do
						if grosse and deTete then
							local c = grosse[(i - 1) % 3 + 1]
							v = c + (v - c) * 1.3
						end
						liste[i] = v * k
					end
				end
			end
			return membres
		end
	end

	-- Pattes palmées : manchot, oie.
	local function palmes(x, haut, z, gros)
		local membres = {}
		for _, s in { -1, 1 } do
			local m = membre(if s < 0 then "patteG" else "patteD", { s * x, haut, z }, if s < 0 then 0 else pi)
			peau(m, ORANGE, 12, 3, {
				{ s * x * 0.94, haut + 0.5, z, gros * 1.3, gros * 1.4 },
				{ s * x, haut * 0.62, z - 0.1, gros * 0.72, gros * 0.76 },
				{ s * x, 0.6, z - 0.2, gros * 0.62, gros * 0.66 },
				{ s * x, 0.3, z - 0.35, gros * 0.7, gros * 0.7 },
			})
			local tour = s * 0.16
			local function place(dx, y, dz)
				return s * x + dx * cos(tour) + dz * sin(tour), y, z - 0.3 - dx * sin(tour) + dz * cos(tour)
			end
			local grille = {}
			local pas = if O.loin() then { 3, 2 } else { 1, 1 }
			for i = 0, 3, pas[1] do -- la palme, puis trois doigts dessus
				local rang = {}
				table.insert(grille, rang)
				for j = -2, 2, pas[2] do
					local a = j * 0.3
					local l = (0.2 + i / 3 * 2.1) * (if j % 2 == 0 then 1 else 0.9)
					table.insert(rang, { place(-sin(a) * l, 0.16 + 0.24 * (1 - i / 3), -cos(a) * l) })
				end
			end
			voile(m, grille, 0.09, function(i)
				return nuance(ORANGE, 0.98 - 0.12 * i)
			end)
			for j = -1, if O.loin() then -2 else 1 do
				local a = j * 0.6
				local x1, y1, z1 = place(0, 0.42, 0)
				local x2, y2, z2 = place(-sin(a) * 1.3, 0.3, -cos(a) * 1.3)
				local x3, y3, z3 = place(-sin(a) * 2.25, 0.16, -cos(a) * 2.25)
				peau(m, nuance(ORANGE, 0.94), 8, 2, {
					{ x1, y1, z1, 0.3, 0.26 },
					{ x2, y2, z2, 0.24, 0.19 },
					{ x3, y3, z3, 0.17, 0.12 },
				})
				local x4, y4, z4 = place(-sin(a) * 2.6, 0.06, -cos(a) * 2.6)
				pointe(m, x3, y3, z3, x4, y4, z4, 0.12, CORNE)
			end
			table.insert(membres, m)
		end
		return membres
	end

	----------------------------------------------------------------------------
	-- Créatures à œufs
	----------------------------------------------------------------------------

	-- Penché en avant, comme quand il court : la selle tient sur son dos.
	genre("manchot", { jambes = 1.7, dandine = 0.1 }, function(plan)
		local c, raie = plan.couleur, plan.raie
		local blanc = { 248, 246, 240 }
		local corps = membre("corps", { 0, 3, 1 })
		local pelage = robe(plan, c, function(_, u, x, y, z)
			local bord = -0.02 + 0.1 * (bruit(x * 1.4, y * 1.4, z) - 0.5)
			local t = meler(blanc, c, lisse(bord - 0.1, bord + 0.1, u))
			return nuance(t, 0.95 + 0.1 * bruit(x * 6, y * 3, z * 6))
		end)
		peau(corps, pelage, 24, 4, {
			{ 0, 1.35, 2.75, 0.9, 0.85 },
			{ 0, 2.2, 2.05, 2, 1.8 },
			{ 0, 3.6, 1.15, 2.6, 2.4 },
			{ 0, 5.2, 0.15, 2.5, 2.3 },
			{ 0, 6.6, -0.75, 2.06, 1.86 },
			{ 0, 7.7, -1.6, 1.6, 1.5 },
			{ 0, 8.5, -2.2, 1.3, 1.25 },
		})
		-- écharpe tricotée : la couleur de l'espèce, reconnaissable de loin
		peau(
			corps,
			function(_, _, x, _, z)
				return nuance(raie, 0.88 + 0.16 * sin(math.atan2(x, -z - 1.7) * 18))
			end,
			26,
			3,
			{
				{ 0, 6.85, -1.35, 1.75, 1.6 },
				{ 0, 7.05, -1.5, 2.12, 1.98 },
				{ 0, 7.5, -1.8, 2.12, 1.98 },
				{ 0, 7.9, -2.05, 1.9, 1.78 },
				{ 0, 8.02, -2.12, 1.4, 1.3 },
			}
		)
		peau(corps, nuance(raie, 0.94), 12, 3, {
			{ 0.9, 6.9, -3.2, 0.5, 0.2 },
			{ 1.2, 5.9, -3.35, 0.56, 0.17 },
			{ 1.3, 4.8, -2.95, 0.62, 0.15 },
			{ 1.3, 4.6, -2.85, 0.5, 0.1 },
		})
		local queue = membre("queue", { 0, 1.9, 2.8 })
		peau(queue, nuance(c, 0.82), 12, 3, {
			{ 0, 2.2, 2.5, 0.9, 0.5 },
			{ 0, 1.7, 3.5, 0.74, 0.26 },
			{ 0, 1.45, 4.4, 0.34, 0.08 },
		})
		local tete = membre("tete", { 0, 8.2, -2 })
		peau(
			tete,
			robe(plan, c, function(_, _, x, y, z)
				local d = sqrt((abs(x) - 0.62) ^ 2 + ((y - 9) * 0.86) ^ 2) -- masque blanc en cœur
				local t = meler(blanc, c, lisse(0.86, 1.02, d + (if z > -2.7 then 1 else 0)))
				return nuance(t, 0.95 + 0.1 * bruit(x * 6, y * 5, z * 6))
			end),
			24,
			4,
			{
				{ 0, 8.2, -0.95, 0.9, 0.85 },
				{ 0, 8.85, -1.4, 1.62, 1.5 },
				{ 0, 9.15, -2.3, 1.84, 1.74 },
				{ 0, 9.1, -3.2, 1.62, 1.54 },
				{ 0, 8.98, -3.85, 1.06, 1 },
				{ 0, 8.92, -4.12, 0.5, 0.48 },
			}
		)
		peau(tete, ORANGE, 12, 3, {
			{ 0, 8.72, -3.85, 0.56, 0.36 },
			{ 0, 8.68, -4.6, 0.44, 0.26 },
			{ 0, 8.5, -5.3, 0.12, 0.08 },
		})
		peau(gueule(tete, 8.5, -3.6), nuance(ORANGE, 0.82), 12, 3, {
			{ 0, 8.4, -3.8, 0.46, 0.2 },
			{ 0, 8.3, -4.5, 0.34, 0.13 },
			{ 0, 8.32, -4.95, 0.08, 0.05 },
		})
		yeux(tete, 0.72, 9.42, -3.5, 0.6, { 70, 48, 30 }, blanc)
		for _, s in { -1, 1 } do
			boule(tete, s * 1.24, 8.42, -3.15, 0.36, 0.26, 0.24, { 255, 158, 150 }, 10) -- joues
			for n = 0, 2 do -- aigrettes de gorfou
				peau(tete, meler(raie, BLANC, 0.12 * n), 7, 3, {
					{ s * (0.5 + n * 0.16), 10.45 - n * 0.1, -3.1 + n * 0.2, 0.13, 0.13 },
					{ s * (1.05 + n * 0.18), 11.1 - n * 0.24, -2.5 + n * 0.3, 0.15, 0.12 },
					{ s * (1.75 + n * 0.16), 11.25 - n * 0.42, -1.5 + n * 0.34, 0.02, 0.02 },
				})
			end
		end
		local membres = { corps, queue, tete }
		for _, s in { -1, 1 } do
			local aile = membre(if s < 0 then "aileG" else "aileD", { s * 1.9, 7, -0.8 })
			peau(
				aile,
				robe(plan, c, function(q, _, x, y, z)
					return nuance(meler(nuance(c, 0.9), nuance(c, 0.72), q), 0.94 + 0.12 * bruit(x * 5, y * 5, z * 5))
				end),
				14,
				3,
				{
					{ s * 1.7, 7.2, -0.85, 0.3, 0.6 },
					{ s * 2.35, 6.6, -0.5, 0.34, 0.92 },
					{ s * 3, 5.5, 0.15, 0.27, 0.94 },
					{ s * 3.5, 4.3, 0.95, 0.2, 0.72 },
					{ s * 3.75, 3.3, 1.7, 0.08, 0.22 },
				}
			)
			table.insert(membres, aile)
		end
		for _, p in palmes(1.1, 1.7, 0.7, 0.62) do
			table.insert(membres, p)
		end
		return membres
	end)

	-- Aile de plumes, levée ou repliée : épaule, coude, poignet, pointe ; `arriere` = où tombent les
	-- plumes ; { couleur du bras, des couvertures, des rémiges, du bout des rémiges }.
	local function aileDePlumes(m, os, arriere, longueur, tons)
		local function sur(t) -- point du bras, 0 = épaule, 1 = pointe
			local k = math.min(2, math.floor(t * 3))
			local a, b, f = os[k + 1], os[k + 2], t * 3 - k
			return { a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f }
		end
		local sx, sy, sz = os[4][1] - os[1][1], os[4][2] - os[1][2], os[4][3] - os[1][3]
		local n =
			{ sy * arriere[3] - sz * arriere[2], sz * arriere[1] - sx * arriere[3], sx * arriere[2] - sy * arriere[1] }
		local l = sqrt(n[1] ^ 2 + n[2] ^ 2 + n[3] ^ 2) * (if n[2] < 0 then -1 else 1)
		n = { n[1] / l, n[2] / l, n[3] / l }
		local bout = sqrt(sx * sx + sy * sy + sz * sz)
		for rang = 1, if O.loin() then 2 else 3 do -- rémiges, grandes puis petites couvertures
			local nombre, long = ({ 13, 9, 7 })[rang], ({ 1, 0.58, 0.32 })[rang] * longueur
			for k = 0, nombre - 1 do
				local s = k / (nombre - 1)
				local a = sur(0.04 + 0.96 * s)
				local ouvre = lisse(0.45, 1, s) * 0.95 -- vers la pointe, les plumes s'écartent
				local d = long * (0.78 + 0.34 * sin(s * 2.6))
				local h = (rang - 1) * 0.12
				local b = {}
				for i = 1, 3 do
					a[i] += n[i] * h
					b[i] = a[i] + (arriere[i] * (1 - ouvre) + ({ sx, sy, sz })[i] / bout * ouvre) * d
				end
				local ton = nuance(tons[rang == 1 and 3 or 2], (if k % 2 == 0 then 1 else 0.93) * (0.96 + 0.05 * rang))
				plume(
					m,
					a,
					b,
					longueur * ({ 0.17, 0.2, 0.2 })[rang],
					n,
					ton,
					if rang == 1 then tons[4] else nuance(ton, 0.82),
					rang > 1
				)
			end
		end
		peau(m, tons[1], 10, 3, {
			{ os[1][1], os[1][2], os[1][3], 0.5, 0.56 },
			{ os[2][1], os[2][2], os[2][3], 0.42, 0.42 },
			{ os[3][1], os[3][2], os[3][3], 0.32, 0.32 },
			{ os[4][1], os[4][2], os[4][3], 0.08, 0.08 },
		})
	end

	-- Oie de ferme, foulard au cou.
	genre("oie", { jambes = 3, dandine = 0.07 }, function(plan)
		local c, raie = plan.couleur, plan.raie
		local corps = membre("corps", { 0, 5, 0.5 })
		local plumage = robe(plan, c, function(_, u, x, y, z)
			local ecailles = sin(z * 5 + sin(x * 4) * 1.2) * sin(x * 4.5 + y * 2) * 0.05 * lisse(-0.3, 0.4, u)
			return nuance(meler({ 255, 252, 246 }, c, lisse(-0.7, 0.2, u)), 0.97 + ecailles)
		end)
		peau(corps, plumage, 24, 4, {
			{ 0, 7.05, 5.3, 0.5, 0.16 },
			{ 0, 6.65, 4.2, 1.1, 0.72 },
			{ 0, 5.95, 2.7, 1.95, 1.62 },
			{ 0, 5.35, 0.9, 2.5, 2.3 },
			{ 0, 5.35, -0.9, 2.36, 2.2 },
			{ 0, 5.95, -2.2, 1.7, 1.75 },
			{ 0, 7.05, -2.75, 1.05, 1.2 },
			{ 0, 8.4, -2.75, 0.78, 0.88 },
			{ 0, 9.7, -2.8, 0.7, 0.78 },
			{ 0, 10.4, -2.95, 0.7, 0.75 },
		})
		for n = -2, 2 do -- éventail de la queue
			plume(
				corps,
				{ n * 0.3, 6.9, 4 },
				{ n * 0.72, 7.5 - abs(n) * 0.2, 6.2 },
				0.42,
				{ 0, 0.94, -0.33 },
				raie,
				nuance(raie, 0.75)
			)
		end
		peau(
			corps,
			function(_, _, x, _, z)
				return nuance(raie, 0.9 + 0.12 * sin(math.atan2(x, -z - 2.7) * 14))
			end,
			22,
			3,
			{
				{ 0, 7.05, -2.76, 0.95, 1.02 },
				{ 0, 7.2, -2.76, 1.36, 1.44 },
				{ 0, 7.65, -2.76, 1.3, 1.38 },
				{ 0, 8, -2.76, 0.95, 1 },
				{ 0, 8.05, -2.76, 0.72, 0.78 },
			}
		)
		for n, q in { { 0.5, 0.95, 5.3 }, { -0.15, -0.1, 5.7 } } do -- les deux pans du foulard
			peau(corps, nuance(raie, 0.95 - n * 0.05), 10, 3, {
				{ 0.3, 7.3, -4.05, 0.26, 0.2 },
				{ (0.3 + q[1]) / 2 + 0.1, 6.4, -4.55, 0.42, 0.12 },
				{ q[2], q[3], -4.35, 0.62, 0.1 },
				{ q[2] * 1.05, q[3] - 0.25, -4.25, 0.3, 0.06 },
			})
		end
		local tete = membre("tete", { 0, 10, -2.9 })
		peau(
			tete,
			robe(plan, c, function(_, u)
				return meler({ 255, 252, 246 }, c, lisse(-0.6, 0.3, u))
			end),
			22,
			4,
			{
				{ 0, 9.7, -2.8, 0.6, 0.64 },
				{ 0, 10.35, -2.7, 0.84, 0.88 },
				{ 0, 10.92, -3, 1.14, 1.08 },
				{ 0, 10.98, -3.7, 1.08, 0.98 },
				{ 0, 10.8, -4.4, 0.62, 0.56 },
			}
		)
		peau(tete, ORANGE, 14, 3, {
			{ 0, 10.94, -4, 0.66, 0.6 },
			{ 0, 10.82, -4.7, 0.64, 0.46 },
			{ 0, 10.6, -5.4, 0.62, 0.28 },
			{ 0, 10.5, -5.95, 0.52, 0.17 },
			{ 0, 10.46, -6.2, 0.26, 0.09 },
		})
		peau(gueule(tete, 10.4, -4), nuance(ORANGE, 0.82), 12, 3, {
			{ 0, 10.32, -4.1, 0.5, 0.22 },
			{ 0, 10.24, -5.1, 0.46, 0.13 },
			{ 0, 10.26, -5.85, 0.22, 0.06 },
		})
		yeux(tete, 0.84, 11.34, -3.75, 0.44, { 74, 118, 168 }, c)
		for _, s in { -1, 1 } do
			boule(tete, s * 0.98, 10.62, -4, 0.22, 0.17, 0.2, { 255, 172, 160 }, 9)
		end
		local membres = { corps, tete }
		for _, s in { -1, 1 } do -- ailes repliées, bout à la couleur de l'espèce
			local aile = membre(if s < 0 then "aileG" else "aileD", { s * 2, 6.6, -1 })
			for n = 0, 6 do
				local r = n / 6
				plume(
					aile,
					{ s * (2.2 - r * 0.02), 6.7 - r * 1.25, -1.3 + r * 0.25 },
					{ s * (1.95 - r * 0.25), 6.75 - r * 0.9, 4.5 - r * 1.5 },
					0.6,
					{ s * 0.95, 0.3, 0 },
					nuance(c, 0.95 - n % 2 * 0.05),
					raie
				)
			end
			-- couvertures : une coquille bombée, plumes dessinées
			peau(
				aile,
				function(_, _, _, y, z)
					local ecaille = abs(sin(y * 3.1 + sin(z * 2.2) * 0.5)) * abs(sin(z * 1.9 + y * 0.6))
					return nuance(c, 0.88 + 0.14 * ecaille)
				end,
				16,
				4,
				{
					{ s * 1.85, 6.1, -2.1, 0.2, 0.5 },
					{ s * 2.32, 5.95, -1.2, 0.36, 1.22 },
					{ s * 2.45, 5.85, 0.4, 0.34, 1.42 },
					{ s * 2.2, 6, 1.9, 0.26, 1.02 },
					{ s * 1.9, 6.2, 3, 0.1, 0.4 },
				}
			)
			table.insert(membres, aile)
		end
		for _, p in palmes(1, 3, 0.5, 0.42) do
			table.insert(membres, p)
		end
		return membres
	end)

	-- Autruche : œuf de plumes, long cou nu, grands cils.
	genre("autruche", { jambes = 4.9, dandine = 0.03 }, function(plan)
		local c, raie, nue = plan.couleur, plan.raie, { 232, 182, 160 }
		local corps = membre("corps", { 0, 5.7, 0.4 })
		local plumage = robe(plan, c, function(_, u, x, y, z)
			return nuance(c, 0.82 + 0.16 * u + 0.28 * bruit(x * 2.6, y * 2.6, z * 1.2))
		end)
		peau(corps, plumage, 22, 4, {
			{ 0, 6.7, 3.6, 0.7, 0.6 },
			{ 0, 6.2, 2.6, 1.7, 1.55 },
			{ 0, 5.75, 1, 2.25, 2.05 },
			{ 0, 5.75, -0.7, 2.1, 1.95 },
			{ 0, 6.2, -1.9, 1.4, 1.4 },
			{ 0, 6.9, -2.5, 0.8, 0.85 },
		})
		for rang = 0, 4 do -- plumes en désordre sur le dos et les flancs
			for n = -3, 3 do
				local a, z = n * 0.42 + (rang % 2) * 0.2, 2.4 - rang * 0.95
				local r = 2.12 - abs(z - 0.6) * 0.16
				if abs(a) < 0.5 and z < 1.9 and z > -1.3 then
					continue -- la place de la selle
				end
				local nx, ny = sin(a), cos(a)
				plume(
					corps,
					{ nx * r * 1.02, 5.75 + ny * r * 0.94, z },
					{ nx * (r + 0.5), 5.75 + ny * (r + 0.42), z + 1.5 },
					0.42,
					{ nx, ny, 0 },
					nuance(c, 0.95 + (n + rang) % 3 * 0.12),
					nuance(c, 1.3)
				)
			end
		end
		for n = -3, 3 do -- panache
			local x = n * 0.42
			plume(
				corps,
				{ x * 0.4, 6.6, 3 },
				{ x * 1.9, 8.3 - abs(n) * 0.36, 5.2 },
				0.56,
				{ 0, 0.8, 0.6 },
				raie,
				meler(raie, BLANC, 0.35)
			)
		end
		local tete = membre("tete", { 0, 6.9, -2.3 })
		peau(
			tete,
			function(s, _, x, y, z)
				return nuance(nue, 0.93 + 0.1 * bruit(x * 6, y * 4, z * 6) + s * 0.02)
			end,
			16,
			4,
			{
				{ 0, 6.3, -1.8, 0.86, 0.9 },
				{ 0, 7.6, -2.6, 0.52, 0.56 },
				{ 0, 9.4, -2.75, 0.42, 0.44 },
				{ 0, 11.2, -2.7, 0.42, 0.42 },
				{ 0, 12.1, -2.75, 0.6, 0.55 },
				{ 0, 12.6, -3.2, 1.02, 0.84 },
				{ 0, 12.55, -3.9, 0.92, 0.72 },
				{ 0, 12.4, -4.4, 0.6, 0.45 },
			}
		)
		peau(
			tete,
			function(_, _, x, _, z)
				return nuance(raie, 0.92 + 0.12 * sin(math.atan2(x, -z - 2.6) * 11))
			end,
			18,
			2,
			{
				{ 0, 7.25, -2.45, 0.6, 0.64 },
				{ 0, 7.4, -2.5, 0.92, 0.96 },
				{ 0, 7.85, -2.6, 0.86, 0.9 },
				{ 0, 8, -2.62, 0.5, 0.52 },
			}
		)
		peau(tete, ORANGE, 14, 3, {
			{ 0, 12.42, -4.2, 0.66, 0.34 },
			{ 0, 12.3, -5, 0.6, 0.24 },
			{ 0, 12.16, -5.7, 0.4, 0.12 },
			{ 0, 12.12, -5.9, 0.12, 0.05 },
		})
		peau(gueule(tete, 12.1, -4), nuance(ORANGE, 0.8), 12, 2, {
			{ 0, 12.05, -4.1, 0.52, 0.16 },
			{ 0, 11.96, -5, 0.44, 0.1 },
			{ 0, 11.98, -5.6, 0.14, 0.05 },
		})
		yeux(tete, 0.72, 12.98, -3.7, 0.52, { 116, 70, 40 }, nue)
		for _, s in { -1, 1 } do
			for n = 0, 2 do -- cils
				pointe(
					tete,
					s * (0.62 + n * 0.24),
					13.46 - n * 0.08,
					-3.86 + n * 0.1,
					s * (0.72 + n * 0.42),
					13.86 - n * 0.16,
					-4.12 + n * 0.12,
					0.06,
					NOIR
				)
			end
		end
		for n = -2, 2 do
			peau(tete, raie, 6, 2, {
				{ n * 0.12, 13.2, -3, 0.09 },
				{ n * 0.3, 13.8, -2.8, 0.07 },
				{ n * 0.46, 14.1 - abs(n) * 0.14, -2.3, 0.1 },
			})
		end
		local membres = { corps, tete }
		for _, s in { -1, 1 } do
			local aile = membre(if s < 0 then "aileG" else "aileD", { s * 1.9, 6.5, -0.9 })
			for n = 0, 6 do
				local r = n / 6
				plume(
					aile,
					{ s * 2.05, 6.7 - r * 1.1, -1 + r * 0.5 },
					{ s * (2.75 - r * 0.2), 5.9 - r * 1, 2.4 - r * 0.6 },
					0.5,
					{ s * 0.95, 0.3, 0 },
					nuance(c, 1.1),
					if n % 2 == 0 then raie else BLANC
				)
			end
			table.insert(membres, aile)
			local patte = membre(if s < 0 then "patteG" else "patteD", { s * 0.95, 4.9, 0.4 }, if s < 0 then 0 else pi)
			peau(
				patte,
				function(q)
					return nuance(nue, 1 - 0.16 * q)
				end,
				14,
				3,
				{
					{ s * 0.85, 5, 0.4, 0.8, 1.05 },
					{ s * 1, 3.9, 0.05, 0.74, 0.92 },
					{ s * 1.05, 2.9, -0.3, 0.36, 0.42 },
					{ s * 1.05, 2.5, -0.35, 0.33, 0.36 },
					{ s * 1.05, 1.4, 0.1, 0.22, 0.24 },
					{ s * 1.05, 0.45, 0.45, 0.27, 0.27 },
				}
			)
			for _, d in { { 0.05, -1.6, 0.27 }, { 0.62, -0.75, 0.18 } } do -- deux doigts
				peau(patte, nuance(nue, 0.8), 9, 2, {
					{ s * 1.05, 0.42, 0.5, d[3], 0.24 },
					{ s * (1.05 + d[1] * 0.6), 0.26, d[2] * 0.4, d[3], 0.2 },
					{ s * (1.05 + d[1]), 0.2, d[2], d[3] * 0.8, 0.16 },
				})
				pointe(
					patte,
					s * (1.05 + d[1]),
					0.2,
					d[2],
					s * (1.05 + d[1] * 1.1),
					0.05,
					d[2] - 0.45,
					d[3] * 0.6,
					CORNE
				)
			end
			table.insert(membres, patte)
		end
		return membres
	end)

	-- Phénix : ailes levées, huppe et traîne de flammes.
	genre("phenix", { jambes = 4.6, dandine = 0.03 }, function(plan)
		local c, raie = plan.couleur, plan.raie
		local clair, braise = nuance(c, 1.25), meler(raie, { 255, 236, 120 }, 0.35)
		local corps = membre("corps", { 0, 5.8, 0 })
		peau(
			corps,
			robe(plan, c, function(_, u, x, y, z)
				local ecailles = 0.9 + 0.12 * sin(z * 6 + sin(x * 5)) * lisse(-0.4, 0.3, u)
				return nuance(meler(braise, c, lisse(-0.75, 0.1, u)), ecailles + 0.1 * bruit(x * 3, y * 3, z * 3))
			end),
			22,
			4,
			{
				{ 0, 6.35, 4, 0.5, 0.42 },
				{ 0, 6.15, 2.8, 1.25, 1.1 },
				{ 0, 5.8, 1.1, 1.95, 1.8 },
				{ 0, 5.8, -0.7, 2.05, 1.95 },
				{ 0, 6.35, -2, 1.55, 1.6 },
				{ 0, 7.5, -2.7, 0.95, 1.05 },
				{ 0, 8.7, -2.95, 0.76, 0.84 },
				{ 0, 9.6, -3.05, 0.72, 0.78 },
			}
		)
		local tete = membre("tete", { 0, 9.3, -3 })
		peau(
			tete,
			robe(plan, clair, function(_, u)
				return meler(braise, clair, lisse(-0.7, 0, u))
			end),
			20,
			4,
			{
				{ 0, 9.5, -2.3, 0.7, 0.7 },
				{ 0, 10.05, -2.6, 1.12, 1.08 },
				{ 0, 10.3, -3.3, 1.26, 1.18 },
				{ 0, 10.2, -4, 1, 0.92 },
				{ 0, 10.05, -4.5, 0.56, 0.52 },
			}
		)
		peau(tete, OR, 12, 3, {
			{ 0, 10.12, -4.2, 0.5, 0.46 },
			{ 0, 10.02, -4.9, 0.4, 0.34 },
			{ 0, 9.72, -5.5, 0.22, 0.2 },
			{ 0, 9.36, -5.7, 0.05, 0.06 },
		})
		peau(gueule(tete, 9.8, -4.1), nuance(OR, 0.8), 10, 2, {
			{ 0, 9.7, -4.2, 0.4, 0.18 },
			{ 0, 9.6, -4.9, 0.26, 0.11 },
			{ 0, 9.6, -5.2, 0.06, 0.04 },
		})
		yeux(tete, 0.86, 10.62, -3.8, 0.44, { 150, 40, 20 }, clair)
		local function flamme(m, pts, l) -- langue de feu : jaune au cœur, couleur de l'espèce au bout
			local r = {}
			for i, q in pts do
				local t = (i - 1) / (#pts - 1)
				local e = l * sin(0.35 + t * 2.75)
				r[i] = { q[1], q[2], q[3], max(0.02, e), max(0.02, e * 0.6) }
			end
			peau(m, function(s)
				return meler({ 255, 238, 130 }, if s > 0.5 then raie else clair, lisse(0, 0.85, s))
			end, 9, 3, r)
		end
		for n = -2, 2 do
			local h = 2.7 - abs(n) * 0.55
			flamme(tete, {
				{ n * 0.22, 11.1, -3.4 },
				{ n * 0.42, 11.2 + h * 0.45, -3.3 },
				{ n * 0.62, 11.1 + h * 0.8, -2.7 },
				{ n * 0.6, 11.2 + h, -1.9 },
			}, 0.32)
		end
		local queue = membre("queue", { 0, 6.3, 3.4 })
		for n = -3, 3 do -- traîne en éventail, un œil de braise au bout
			local x = n * 0.95
			flamme(queue, {
				{ n * 0.2, 6.3, 3 },
				{ x * 0.8, 6.9 - abs(n) * 0.1, 5.4 },
				{ x * 1.7, 6.7 - abs(n) * 0.25, 8 },
				{ x * 2.3, 5.6 - abs(n) * 0.2, 10.6 - abs(n) * 0.5 },
				{ x * 2.45, 5.9 - abs(n) * 0.2, 11.6 - abs(n) * 0.5 },
			}, 0.56)
			boule(queue, x * 2.2, 5.86 - abs(n) * 0.2, 10 - abs(n) * 0.5, 0.42, 0.22, 0.62, { 255, 244, 170 }, 10)
		end
		local membres = { corps, tete, queue }
		for _, s in { -1, 1 } do
			local aile = membre(if s < 0 then "aileG" else "aileD", { s * 1.4, 6.9, -0.9 })
			aileDePlumes(aile, {
				{ s * 1.3, 6.8, -0.9 },
				{ s * 3.4, 9.4, -1.3 },
				{ s * 5.6, 10.9, -0.9 },
				{ s * 8.2, 12.6, 0.6 },
			}, { s * 0.1, -0.42, 0.9 }, 4.3, { nuance(c, 0.9), c, clair, raie })
			table.insert(membres, aile)
			local patte = membre(if s < 0 then "patteG" else "patteD", { s * 0.9, 4.6, 0.3 }, if s < 0 then 0 else pi)
			peau(
				patte,
				function(q)
					return if q < 0.42 then nuance(c, 0.95) else OR
				end,
				12,
				3,
				{
					{ s * 0.9, 4.7, 0.3, 0.8, 0.95 },
					{ s * 1, 3.5, 0.4, 0.62, 0.72 },
					{ s * 1, 2.4, 0.8, 0.27, 0.3 },
					{ s * 1, 1.4, 0.6, 0.22, 0.23 },
					{ s * 1, 0.4, 0.3, 0.25, 0.25 },
				}
			)
			for d = -1, 1 do
				peau(patte, OR, 8, 2, {
					{ s * 1, 0.38, 0.3, 0.24, 0.22 },
					{ s * 1 + d * 0.4, 0.26, -0.5, 0.2, 0.18 },
					{ s * 1 + d * 0.66, 0.18, -1.15, 0.15, 0.13 },
				})
				pointe(patte, s * 1 + d * 0.66, 0.2, -1.1, s * 1 + d * 0.78, 0.03, -1.6, 0.12, CORNE)
			end
			table.insert(membres, patte)
		end
		return membres
	end)

	-- Quadrupède de Pelages aux mesures données ; rend ses membres rangés par nom. `tete` : pivot d'une
	-- tête à elle, qui prend la place de l'autre avec sa mâchoire, ses paupières et ses oreilles.
	local function quadrupede(plan, mesures, tete)
		mesures.robe, mesures.k = plan.robe, 1
		local membres, par = {}, {}
		local fin = O.finesse() -- plumes, crinière et tête à elle s'ajoutent : le corps peut être plus simple
		O.finesse(if fin > 0.6 then math.max(0.6, fin * 0.8) else fin)
		local base = Chair.GENRES.quadrupede(mesures)
		O.finesse(fin)
		for _, m in base do
			local debut = string.sub(m.nom, 1, 4)
			if debut == "paup" or tete and (debut == "mach" or debut == "orei") then
				continue
			end
			if tete and debut == "tete" then
				m = membre("tete", tete, nil, "cou")
			end
			par[m.nom] = m
			table.insert(membres, m)
		end
		return membres, par
	end

	-- Dragon : ventre à plaques, ailes de cuir, cornes d'ivoire, grands yeux.
	genre("dragon", { jambes = 5.3, galop = true }, function(plan)
		local c, raie = plan.couleur, plan.raie
		local ventre = meler(nuance(c, 1.5), { 250, 236, 200 }, 0.55)
		local corps = membre("corps", { 0, 6, 0 })
		local ecailles = robe(plan, c, function(s, u, x, y, z)
			local plaque = 0.86 + 0.14 * abs(sin(s * 62))
			local t = meler(nuance(ventre, plaque), c, lisse(-0.52, -0.36, u))
			t = meler(t, nuance(c, 0.66), lisse(0.4, 1, u) * 0.8)
			t = meler(t, raie, lisse(0.62, 0.74, bruit(x * 1.3, y * 1.3, z * 1.3)) * lisse(-0.3, 0.2, u) * 0.7)
			return nuance(t, 0.95 + 0.08 * sin(x * 9 + z * 5) * sin(y * 9 - z * 5))
		end)
		peau(corps, ecailles, 22, 4, {
			{ 0, 5.8, 4.7, 1, 1 },
			{ 0, 5.95, 3.1, 1.6, 1.62 },
			{ 0, 6, 1.2, 1.78, 1.8 },
			{ 0, 6, -0.8, 1.84, 1.86 },
			{ 0, 6.35, -2.3, 1.64, 1.76 },
			{ 0, 7.4, -3.35, 1.2, 1.36 },
			{ 0, 8.6, -4, 0.98, 1.08 },
			{ 0, 9.7, -4.5, 0.86, 0.92 },
			{ 0, 10.3, -4.8, 0.7, 0.74 },
		})
		local function crete(m, y, z, h, pente)
			peau(
				m,
				function(s)
					return meler(nuance(raie, 0.72), raie, s * 1.3)
				end,
				8,
				2,
				{
					{ 0, y - 0.5, z, 0.17, 0.6 },
					{ 0, y + h * 0.5, z + 0.22 * pente, 0.11, 0.4 },
					{ 0, y + h, z + 0.62 * pente, 0.02, 0.05 },
				}
			)
		end
		for n, q in
			{ { 9.7, -3.6, 0.95 }, { 8.75, -3.05, 1 }, { 8.05, -2.2, 0.95 }, { 7.65, 2.7, 0.95 }, { 7.35, 3.7, 0.9 } }
		do
			crete(corps, q[1], q[2], q[3], if n < 4 then 1.3 else 1)
		end
		local tete = membre("tete", { 0, 10.1, -4.8 })
		peau(tete, ecailles, 22, 4, {
			{ 0, 10.25, -4, 0.7, 0.7 },
			{ 0, 10.9, -4.5, 1.34, 1.2 },
			{ 0, 11.1, -5.5, 1.52, 1.34 },
			{ 0, 10.85, -6.6, 1.2, 0.98 },
			{ 0, 10.65, -7.6, 1.04, 0.78 },
			{ 0, 10.6, -8.4, 0.92, 0.68 },
			{ 0, 10.55, -8.85, 0.5, 0.36 },
		})
		peau(
			gueule(tete, 10.1, -5.2),
			function(_, u)
				return if u > 0.4 then { 150, 62, 62 } else nuance(ventre, 0.96)
			end,
			16,
			3,
			{
				{ 0, 10.1, -4.9, 0.95, 0.42 },
				{ 0, 9.78, -6.2, 1.02, 0.36 },
				{ 0, 9.66, -7.4, 0.88, 0.3 },
				{ 0, 9.72, -8.2, 0.52, 0.2 },
				{ 0, 9.76, -8.45, 0.2, 0.08 },
			}
		)
		yeux(tete, 1.04, 11.5, -6.05, 0.58, { 236, 176, 52 }, c)
		for _, s in { -1, 1 } do
			boule(tete, s * 0.46, 11.02, -8.5, 0.24, 0.2, 0.26, nuance(c, 1.05), 9) -- naseaux
			boule(tete, s * 0.5, 11.02, -8.72, 0.11, 0.1, 0.09, nuance(c, 0.35), 7)
			pointe(tete, s * 0.62, 10.2, -7.9, s * 0.64, 9.72, -7.95, 0.13, IVOIRE)
			peau(
				tete,
				function(q)
					return nuance(IVOIRE, 0.78 + 0.22 * q + 0.07 * sin(q * 46))
				end,
				11,
				4,
				{
					{ s * 0.72, 11.9, -4.9, 0.36, 0.36 },
					{ s * 1.12, 12.8, -4.3, 0.29, 0.29 },
					{ s * 1.42, 13.6, -3.4, 0.21, 0.21 },
					{ s * 1.46, 14, -2.3, 0.1, 0.1 },
					{ s * 1.4, 14.05, -1.8, 0.02, 0.02 },
				}
			)
			for n = 0, 2 do -- collerette de peau derrière les joues
				plume(
					tete,
					{ s * 1.2, 11 - n * 0.52, -4.9 },
					{ s * (2.35 - n * 0.22), 11.7 - n * 0.86, -3.7 + n * 0.1 },
					0.4,
					{ s * 0.35, 0.2, -0.9 },
					raie,
					nuance(raie, 0.7)
				)
			end
		end
		local queue = membre("queue", { 0, 5.8, 4.5 })
		peau(queue, ecailles, 16, 4, {
			{ 0, 7.05, 11.2, 0.12, 0.12 },
			{ 0, 6.35, 9.8, 0.36, 0.36 },
			{ 0, 5.7, 8, 0.58, 0.6 },
			{ 0, 5.5, 6.2, 0.82, 0.84 },
			{ 0, 5.75, 4.3, 1.06, 1.08 },
		})
		for _, q in { { 6.55, 5.6, 0.85 }, { 6.15, 6.9, 0.75 }, { 6.2, 8.2, 0.6 } } do
			crete(queue, q[1], q[2], q[3], 1)
		end
		for _, s in { -1, 1 } do -- fer de lance
			plume(queue, { 0, 6.9, 10.7 }, { s * 1.5, 7.55, 11.5 }, 0.5, { 0, 0.85, -0.5 }, raie, nuance(raie, 0.7))
		end
		plume(queue, { 0, 6.9, 10.6 }, { 0, 8.3, 13 }, 0.72, { 0, 0.86, -0.5 }, raie, nuance(raie, 0.7))
		local membres = { corps, tete, queue }
		for _, s in { -1, 1 } do
			for _, av in { true, false } do
				local z = if av then -1.9 else 2.6
				local g = if av then 0.94 else 1.08
				local patte = membre(
					`patte{if av then "A" else "P"}{if s < 0 then "G" else "D"}`,
					{ s * 1.3, 5.3, z },
					if (s < 0) == av then 0 else pi
				)
				peau(
					patte,
					function(q, _, x, y, zz)
						return nuance(meler(c, nuance(c, 0.72), q), 0.94 + 0.1 * bruit(x * 5, y * 5, zz * 5))
					end,
					14,
					3,
					{
						{ s * 0.95, 6.2, z, 0.7 * g, 1 * g },
						{ s * 1.45, 5.1, z - 0.05, 0.86 * g, 1.12 * g },
						{ s * 1.66, 3.7, z + 0.15, 0.7 * g, 0.82 * g },
						{ s * 1.7, 2.3, z + 0.32, 0.55 * g, 0.58 * g },
						{ s * 1.7, 1.1, z + 0.08, 0.56 * g, 0.58 * g },
						{ s * 1.7, 0.42, z - 0.12, 0.66 * g, 0.7 * g },
						{ s * 1.7, 0.1, z - 0.16, 0.6 * g, 0.64 * g },
					}
				)
				for d = -1, 1 do
					peau(patte, nuance(c, 0.86), 9, 2, {
						{ s * 1.7 + d * 0.34, 0.42, z - 0.4, 0.3, 0.32 },
						{ s * 1.7 + d * 0.42, 0.36, z - 0.95, 0.3, 0.3 },
						{ s * 1.7 + d * 0.44, 0.26, z - 1.3, 0.16, 0.18 },
					})
					pointe(patte, s * 1.7 + d * 0.44, 0.3, z - 1.2, s * 1.7 + d * 0.5, 0.05, z - 1.8, 0.17, IVOIRE)
				end
				table.insert(membres, patte)
			end
			-- aile de cuir : bras, trois doigts, membrane festonnée
			local aile = membre(if s < 0 then "aileG" else "aileD", { s * 1.3, 7.2, -1.2 })
			local bord = { { 1.2, 7.1, -1.3 }, { 3.4, 10, -1.9 }, { 6, 12.4, -1.2 }, { 9.6, 13, 1.4 } }
			local fuite = { { 1.3, 6.9, 2.4 }, { 3.6, 8.9, 4.2 }, { 6.6, 10.2, 4.7 }, { 9.8, 12.6, 1.9 } }
			local function long(q, k)
				local i = math.min(2, math.floor(k * 3))
				local a, b, f = q[i + 1], q[i + 2], k * 3 - i
				return a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f
			end
			local grille = {}
			local maille = if O.loin() then 5 else 1
			for i = 0, 18, if O.loin() then 3 else 1 do
				local k = i / 18
				local x1, y1, z1 = long(bord, k)
				local x2, y2, z2 = long(fuite, k)
				local r = 1 - 0.2 * abs(sin(k * 3 * pi)) * (1 - 0.35 * k)
				local rang = {}
				table.insert(grille, rang)
				for j = 0, 5, maille do
					local f = j / 5 * r
					table.insert(rang, {
						s * (x1 + (x2 - x1) * f),
						y1 + (y2 - y1) * f + 0.55 * sin(j / 5 * pi) * abs(sin(k * 3 * pi)),
						z1 + (z2 - z1) * f,
					})
				end
			end
			voile(aile, grille, 0.07, function(i, j)
				local t = meler(nuance(raie, 1.06), nuance(raie, 0.68), lisse(0.3, 1, j))
				return nuance(t, 0.82 + 0.2 * abs(sin(i * 3 * pi)))
			end)
			local function os(a, b, r1, r2, courbure)
				peau(aile, nuance(c, 0.9), 9, 3, {
					{ s * a[1], a[2], a[3], r1, r1 },
					{
						s * (a[1] + b[1]) / 2,
						(a[2] + b[2]) / 2 + courbure,
						(a[3] + b[3]) / 2,
						(r1 + r2) / 2,
						(r1 + r2) / 2,
					},
					{ s * b[1], b[2], b[3], r2, r2 },
				})
			end
			os(bord[1], bord[2], 0.46, 0.34, 0.16)
			os(bord[2], bord[3], 0.34, 0.26, 0.16)
			os(bord[3], bord[4], 0.25, 0.06, 0.3)
			os(bord[2], fuite[2], 0.2, 0.05, 0.1)
			os(bord[3], fuite[3], 0.2, 0.05, 0.1)
			pointe(aile, s * 6, 12.4, -1.2, s * 6.2, 13.3, -1.9, 0.24, IVOIRE)
			table.insert(membres, aile)
		end
		return membres
	end)

	-- Licorne : corne d'or torsadée, crinière en deux tons.
	genre("licorne", { jambes = 6.1, galop = true }, function(plan)
		local c, raie = plan.couleur, plan.raie
		local clair = meler(raie, BLANC, 0.45)
		local membres, par = quadrupede(plan, {
			long = 5.4,
			haut = 6.15,
			large = 2.75,
			cou = 3.1,
			tete = 2.5,
			queue = 3.6,
			couleur = c,
			ventre = meler(c, BLANC, 0.5),
			pattes = meler(c, BLANC, 0.35),
			nez = meler(c, { 236, 170, 170 }, 0.6),
			sabots = 1,
			oreilles = 1,
			fin = 0.24,
			face = 0.72,
		})
		local tete, cou, queue = par.tete, par.cou, par.queue
		yeux(tete, 0.8, 10.55, -5.75, 0.46, { 132, 84, 190 }, c)
		peau(
			tete,
			function(s)
				return meler(nuance(OR, 0.82 + 0.2 * abs(sin(s * 34))), { 255, 246, 200 }, s * 0.5)
			end,
			12,
			7,
			{
				{ 0, 11, -5.2, 0.36, 0.36 },
				{ 0, 12.2, -5.8, 0.27, 0.27 },
				{ 0, 13.5, -6.45, 0.15, 0.15 },
				{ 0, 14.6, -7, 0.02, 0.02 },
			}
		)
		for n = 0, 8, if O.loin() then 2 else 1 do -- crinière : de longues mèches qui ondulent d'un côté
			local s = n / 8
			local y, z = 7.6 + 3.6 * s, -1.9 - 2.5 * s
			local ton = if n % 2 == 0 then raie else clair
			for _, cote in { 1, -0.55 } do
				local l = if cote > 0 then 1 else 0.6
				peau(
					if s > 0.9 then tete else cou,
					function(q)
						return nuance(ton, 1.04 - 0.24 * q)
					end,
					8,
					3,
					{
						{ 0, y + 0.35, z + 0.1, 0.2, 0.42 },
						{ cote * 0.95, y + 0.2, z + 0.5, 0.3, 0.44 },
						{ cote * 1.45, y - 0.95 * l, z + 0.6, 0.27, 0.42 },
						{ cote * 1.4, y - 2.1 * l, z + 1.05, 0.22, 0.32 },
						{ cote * 1.7, y - 2.9 * l, z + 1.5, 0.03, 0.04 },
					}
				)
			end
		end
		for n = -1, 1 do -- toupet
			peau(tete, if n == 0 then clair else raie, 8, 3, {
				{ n * 0.2, 11.5, -4.7, 0.26, 0.26 },
				{ n * 0.55, 11.6, -5.4, 0.24, 0.22 },
				{ n * 0.8, 11.1, -6, 0.04, 0.04 },
			})
		end
		for n = -2, 2 do -- queue en cascade
			local ton = if n % 2 == 0 then raie else clair
			peau(
				queue,
				function(q)
					return nuance(ton, 1.05 - 0.25 * q)
				end,
				9,
				4,
				{
					{ n * 0.1, 6.75, 3.3, 0.24, 0.24 },
					{ n * 0.36, 6.9 - abs(n) * 0.1, 4.5, 0.42, 0.42 },
					{ n * 0.5, 5.2, 5.5, 0.44, 0.44 },
					{ n * 0.46, 3.2, 5.6, 0.34, 0.34 },
					{ n * 0.62, 1.7 + abs(n) * 0.3, 6.3, 0.04, 0.04 },
				}
			)
		end
		for _, q in { "AG", "AD", "PG", "PD" } do -- sabots d'or
			local m = par["canon" .. q] or par["patte" .. q]
			local x = (if string.sub(q, 2, 2) == "G" then -1 else 1) * 2.75 * 0.29 * 1.03
			local z = if string.sub(q, 1, 1) == "A" then -5.4 * 0.38 - 0.14 else 5.4 * 0.4 + 0.16
			peau(m, OR, 12, 1, {
				{ x, 0.7, z, 0.29, 0.34 },
				{ x, 0.35, z - 0.05, 0.37, 0.43 },
				{ x, 0.02, z - 0.08, 0.42, 0.5 },
			})
		end
		return membres
	end)

	-- Griffon : corps de lion, tête et ailes d'aigle.
	genre("griffon", { jambes = 6.1, galop = true }, function(plan)
		local c, raie = plan.couleur, plan.raie
		local plumage = meler(raie, { 250, 244, 230 }, 0.35)
		local membres, par = quadrupede(plan, {
			long = 5.4,
			haut = 6.1,
			large = 2.85,
			cou = 2.2,
			tete = 2.3,
			queue = 4.2,
			couleur = c,
			epais = 1.08, -- sous la collerette
			grosses = 1.25,
			griffes = 1,
			leve = 0.5,
			bout = raie,
		}, { 0, 8.9, -4 })
		local tete = par.tete
		for rang = 0, 4 do -- collerette de plumes, du poitrail à la nuque
			local nombre = if O.loin() then 7 else 13 - rang
			for n = 0, nombre - 1 do
				local a = (n + (rang % 2) * 0.5) / nombre * 2 * pi
				local r = 1.92 - rang * 0.12
				local y0, z0 = 6.9 + rang * 0.62, -2.6 - rang * 0.36
				local nx, ny = sin(a), cos(a)
				plume(
					par.cou,
					{ nx * r * 0.8, y0 + ny * r * 0.62 + 0.4, z0 - ny * r * 0.42 - 0.2 },
					{ nx * r * 1.22, y0 + ny * r * 0.8 - 0.75, z0 - ny * r * 0.55 + 0.75 },
					if O.loin() then 0.86 else 0.46,
					{ nx, ny * 0.7, -0.35 },
					nuance(plumage, 0.92 + (n + rang) % 3 * 0.06),
					nuance(raie, 0.9),
					true
				)
			end
		end
		peau(
			tete,
			robe(plan, plumage, function(_, u, x, y, z)
				return nuance(meler(BLANC, plumage, lisse(-0.8, 0.5, u)), 0.93 + 0.12 * bruit(x * 5, y * 5, z * 3))
			end),
			22,
			4,
			{
				{ 0, 8.4, -3.2, 1.3, 1.3 },
				{ 0, 9.4, -3.7, 1.3, 1.3 },
				{ 0, 10.35, -4, 1.46, 1.36 },
				{ 0, 10.75, -4.75, 1.4, 1.22 },
				{ 0, 10.55, -5.5, 0.98, 0.86 },
				{ 0, 10.4, -5.95, 0.6, 0.55 },
			}
		)
		peau(
			tete,
			function(s)
				return meler(OR, nuance(OR, 0.55), lisse(0.55, 1, s))
			end,
			14,
			4,
			{
				{ 0, 10.5, -5.5, 0.62, 0.62 },
				{ 0, 10.45, -6.3, 0.52, 0.56 },
				{ 0, 10.1, -7, 0.32, 0.38 },
				{ 0, 9.5, -7.3, 0.14, 0.18 },
				{ 0, 9.1, -7.25, 0.03, 0.03 },
			}
		)
		peau(gueule(tete, 10, -5.3), nuance(OR, 0.75), 12, 2, {
			{ 0, 9.92, -5.5, 0.5, 0.24 },
			{ 0, 9.74, -6.3, 0.34, 0.16 },
			{ 0, 9.72, -6.75, 0.08, 0.05 },
		})
		yeux(tete, 0.92, 11, -5.15, 0.44, { 226, 156, 40 }, plumage)
		for _, s in { -1, 1 } do
			peau(tete, nuance(raie, 0.72), 9, 3, { -- sourcil d'aigle
				{ s * 0.42, 11.28, -5.75, 0.1, 0.1 },
				{ s * 0.98, 11.6, -5.35, 0.2, 0.16 },
				{ s * 1.4, 11.72, -4.7, 0.06, 0.06 },
			})
			for n = 0, 2 do -- oreilles de plumes
				plume(
					tete,
					{ s * (0.8 + n * 0.16), 11.4, -4.4 + n * 0.12 },
					{ s * (1.25 + n * 0.32), 13.2 - n * 0.42, -3.6 + n * 0.35 },
					0.34,
					{ 0, 0.4, -0.9 },
					if n == 0 then raie else nuance(raie, 0.8),
					nuance(raie, 0.55)
				)
			end
			local aile = membre(if s < 0 then "aileG" else "aileD", { s * 1.4, 7.3, -1.2 })
			aileDePlumes(aile, {
				{ s * 1.2, 7.2, -1.2 },
				{ s * 3.2, 9.8, -1.7 },
				{ s * 5.6, 11.8, -1.1 },
				{ s * 8.4, 13.2, 0.8 },
			}, { s * 0.12, -0.36, 0.92 }, 4.6, { nuance(raie, 0.95), nuance(raie, 1.02), plumage, nuance(raie, 0.55) })
			table.insert(membres, aile)
		end
		local queue = par.queue
		for n = 0, 6 do -- pinceau de plumes au bout de la queue
			local a = n / 7 * 2 * pi
			plume(
				queue,
				{ 0, 8.6, 6.1 },
				{ sin(a) * 0.9, 9.9 + cos(a) * 0.6, 7.1 },
				0.36,
				{ sin(a), cos(a), 0.2 },
				raie,
				nuance(raie, 0.6)
			)
		end
		return membres
	end)

	----------------------------------------------------------------------------
	-- Bêtes de la nuit : leurs yeux et leurs braises sont des membres à part, en matière lumineuse
	-- (`lueur` = couleur).
	----------------------------------------------------------------------------

	local function lueur(porteur, couleur)
		local m = suivant(porteur, "lueur", { 0, 0, 0 })
		m.lueur = couleur
		return m
	end

	-- Fourrure en épis : couronnes de mèches autour de l'encolure. `couleur(n, rang)`.
	local function epis(m, rangs, couleur, etroit)
		local gros = if O.loin() then 1.9 else 1 -- de loin, moitié moins de mèches, deux fois plus larges
		for rang, q in rangs do
			local y, z, r, nombre, long, recul = q[1], q[2], q[3], math.floor(q[4] / gros), q[5], q[6]
			for n = 0, nombre - 1 do
				local a = (n + (rang % 2) * 0.5) / nombre * 2 * pi
				local nx, ny = sin(a), cos(a)
				local l = long * (0.86 + 0.28 * bruit(n * 3.7, rang * 5.1, 2))
				local ton, bout = couleur(n, rang)
				plume(
					m,
					{ nx * r * 0.72, y + ny * r * 0.72, z - 0.2 },
					{ nx * (r + l * 0.42), y + ny * (r + l * 0.42) - l * 0.18, z + l * recul },
					l * (etroit or 0.24) * gros,
					{ nx, ny, 0 },
					ton,
					bout,
					true
				)
			end
		end
	end

	-- Oreille dressée : cornet sombre dehors, clair dedans (l'avant est vers -Z).
	local function oreille(m, s, x, y, z, haut, large, dehors, dedans)
		peau(
			m,
			function(q, u)
				return if u < -0.35 and q < 0.86 then dedans else nuance(dehors, 1 - 0.2 * q)
			end,
			12,
			3,
			{
				{ s * x, y, z, large, large * 0.7 },
				{ s * (x + haut * 0.1), y + haut * 0.42, z + 0.04, large * 0.94, large * 0.5 },
				{ s * (x + haut * 0.2), y + haut * 0.8, z + 0.1, large * 0.42, large * 0.24 },
				{ s * (x + haut * 0.24), y + haut, z + 0.14, 0.03, 0.03 },
			}
		)
	end

	-- Loup de givre : pelage bleu nuit, échine de glace.
	genre("loup", { jambes = 6.7, galop = true }, function(plan)
		local c, glace = plan.couleur, { 178, 230, 255 }
		local clair = meler(c, { 236, 244, 255 }, 0.55)
		local membres, par = quadrupede(plan, {
			long = 6,
			haut = 6.7,
			large = 3,
			cou = 1.5,
			tete = 3.1,
			queue = 4.4,
			couleur = c,
			ventre = clair,
			pattes = nuance(c, 0.7),
			epais = 1.5,
			grosses = 1.12,
			griffes = 1,
			oreilles = 1.5,
			touffue = 1,
			bout = { 236, 244, 255 },
			leve = -0.45,
			fin = 0.15,
			museau = 0.34,
			face = 0.86,
			nez = { 26, 26, 34 },
		}, { 0, 9, -4.4 })
		epis(par.cou, {
			{ 7.5, -2.9, 2.1, 15, 2, 0.62 },
			{ 8, -3.6, 1.85, 14, 1.8, 0.62 },
			{ 8.5, -4.2, 1.55, 12, 1.5, 0.62 },
		}, function(n, rang)
			return if rang == 1 then nuance(c, 0.9 + n % 3 * 0.1) else meler(c, clair, 0.3 + n % 3 * 0.22), clair
		end)
		for n = 0, 6 do -- lames de glace, du garrot à la croupe
			local z, haut = -2.4 + n * 0.98, 2.5 - abs(n - 2) * 0.27
			for _, s in { -1, 1 } do
				local x = s * (0.36 + n % 2 * 0.16)
				pointe(
					par.corps,
					x,
					7.95,
					z,
					x * 2.4,
					8 + haut,
					z + haut * 0.42,
					0.34,
					meler(glace, BLANC, n % 2 * 0.4)
				)
			end
		end
		-- tête de loup : crâne large, stop marqué, museau carré, crocs
		local tete = par.tete
		peau(
			tete,
			robe(plan, c, function(_, u, x, y, z)
				local ton = meler(clair, c, lisse(-0.45, 0.2, u - lisse(-6, -7.6, z) * 0.25))
				ton = meler(ton, nuance(c, 0.6), lisse(0.55, 1, u) * lisse(-8, -5, z) * 0.7)
				return nuance(ton, 0.88 + 0.22 * bruit(x * 4, y * 4, z * 1.2))
			end),
			20,
			4,
			{
				{ 0, 8.7, -3.6, 1.2, 1.3 },
				{ 0, 9.35, -4.4, 1.55, 1.42 },
				{ 0, 9.45, -5.25, 1.5, 1.28 },
				{ 0, 9.15, -6, 1.08, 0.96 },
				{ 0, 8.86, -6.55, 0.78, 0.68 },
				{ 0, 8.76, -7.4, 0.68, 0.56 },
				{ 0, 8.7, -8.1, 0.6, 0.48 },
				{ 0, 8.66, -8.45, 0.36, 0.3 },
			}
		)
		local machoire = gueule(tete, 8.4, -5)
		peau(
			machoire,
			function(_, u)
				return if u > 0.4 then { 122, 48, 56 } else clair
			end,
			14,
			3,
			{
				{ 0, 8.12, -4.9, 0.95, 0.5 },
				{ 0, 7.94, -6.2, 0.68, 0.3 },
				{ 0, 7.82, -7.4, 0.52, 0.22 },
				{ 0, 7.88, -8, 0.28, 0.12 },
			}
		)
		boule(tete, 0, 8.94, -8.5, 0.32, 0.25, 0.24, { 24, 24, 32 }, 10)
		local yeuxM = lueur(tete, plan.yeux or { 150, 242, 255 })
		for _, s in { -1, 1 } do
			oreille(tete, s, 0.86, 10.2, -4.4, 2.1, 0.56, c, clair)
			boule(yeuxM, s * 0.82, 9.62, -6.06, 0.34, 0.25, 0.3, BLANC, 12)
			peau(tete, nuance(c, 0.55), 9, 3, { -- sourcil froncé
				{ s * 0.3, 9.76, -6.42, 0.1 },
				{ s * 0.84, 10.1, -6.05, 0.17 },
				{ s * 1.4, 10.42, -5.4, 0.07 },
			})
			pointe(tete, s * 0.42, 8.4, -8.05, s * 0.44, 7.72, -8.1, 0.13, IVOIRE)
			pointe(machoire, s * 0.34, 7.96, -7.75, s * 0.36, 8.5, -7.8, 0.1, IVOIRE)
			for n = 0, 3 do
				pointe(
					tete,
					s * (0.5 + n * 0.03),
					8.38,
					-7.6 + n * 0.36,
					s * (0.5 + n * 0.03),
					8.06,
					-7.62 + n * 0.36,
					0.08,
					IVOIRE
				)
				-- favoris
				local y, z = 9.1 - n * 0.46, -4.5 - n * 0.06
				plume(
					tete,
					{ s * 1.16, y, z - 0.5 },
					{ s * (2.2 - n * 0.2), y - 0.7, z + 0.9 },
					0.42,
					{ s * 0.8, 0.2, -0.5 },
					clair,
					c
				)
			end
		end
		local queue = membre("queue", { 0, 7.1, 3.6 })
		membres[table.find(membres, par.queue)] = queue
		peau(
			queue,
			function(s, _, x, y, z)
				return nuance(meler(c, clair, lisse(0.55, 0.8, s)), 0.84 + 0.3 * bruit(x * 4, y * 2, z * 2))
			end,
			14,
			4,
			{
				{ 0, 7.2, 3.3, 0.42, 0.42 },
				{ 0, 7.1, 4.6, 0.74, 0.76 },
				{ 0, 6.4, 6, 1.02, 1.04 },
				{ 0, 5.3, 7.2, 0.94, 0.94 },
				{ 0, 4.3, 8.1, 0.5, 0.5 },
				{ 0, 3.8, 8.7, 0.03, 0.03 },
			}
		)
		return membres
	end)

	-- Renarde aux neuf queues : blanche, une flamme au bout de chaque queue.
	genre("renarde", { jambes = 6.6, galop = true }, function(plan)
		local c, flamme = plan.couleur, plan.yeux or { 255, 122, 190 }
		local sombre = { 82, 62, 84 }
		local membres, par = quadrupede(plan, {
			long = 5.4,
			haut = 6.6,
			large = 2.3,
			cou = 2,
			tete = 2.9,
			couleur = c,
			ventre = BLANC,
			pattes = sombre,
			epais = 1.35,
			griffes = 1,
			oreilles = 2.3,
			fin = 0.12,
			museau = 0.36,
			face = 1,
			nez = { 40, 30, 40 },
		}, { 0, 8.7, -4 })
		epis(par.cou, {
			{ 7.4, -2.7, 1.5, 12, 1.5, 0.6 },
			{ 8, -3.3, 1.35, 11, 1.4, 0.6 },
		}, function(n)
			return if n % 2 == 0 then BLANC else nuance(c, 1.04), nuance(c, 0.9)
		end)
		-- tête de renarde : crâne rond, museau fin, joues en pointe, grandes oreilles
		local tete = par.tete
		peau(
			tete,
			robe(plan, c, function(_, u, x, y, z)
				local ton = meler(BLANC, c, lisse(-0.4, 0.15, u - lisse(-5.6, -7, z) * 0.2))
				return nuance(ton, 0.92 + 0.14 * bruit(x * 4, y * 4, z * 1.4))
			end),
			20,
			4,
			{
				{ 0, 8.3, -3.2, 0.9, 1 },
				{ 0, 9, -4, 1.32, 1.24 },
				{ 0, 9.1, -4.8, 1.26, 1.1 },
				{ 0, 8.86, -5.5, 0.84, 0.76 },
				{ 0, 8.62, -6.1, 0.52, 0.48 },
				{ 0, 8.5, -6.8, 0.38, 0.34 },
				{ 0, 8.46, -7.3, 0.2, 0.18 },
			}
		)
		peau(gueule(tete, 8.2, -4.8), BLANC, 12, 3, {
			{ 0, 8, -4.6, 0.7, 0.4 },
			{ 0, 8.02, -5.8, 0.4, 0.22 },
			{ 0, 8.12, -6.6, 0.24, 0.13 },
			{ 0, 8.2, -6.9, 0.08, 0.05 },
		})
		boule(tete, 0, 8.6, -7.32, 0.21, 0.17, 0.18, { 40, 30, 40 }, 9)
		local feu = lueur(tete, { 255, 196, 70 })
		for _, s in { -1, 1 } do
			oreille(tete, s, 0.7, 9.8, -4, 2.7, 0.62, c, { 250, 176, 206 })
			for n = 0, 2 do -- joues en pointe
				plume(
					tete,
					{ s * 0.95, 8.8 - n * 0.36, -4.5 },
					{ s * (2.05 - n * 0.26), 8.2 - n * 0.5, -3.7 },
					0.38,
					{ s * 0.8, 0.2, -0.5 },
					BLANC,
					c
				)
			end
			boule(feu, s * 0.72, 9.2, -5.42, 0.27, 0.19, 0.22, BLANC, 10)
			peau(tete, flamme, 7, 3, { -- trait de fard au coin de l'œil
				{ s * 0.5, 9.42, -5.7, 0.05 },
				{ s * 0.92, 9.46, -5.32, 0.09 },
				{ s * 1.3, 9.66, -4.7, 0.1 },
				{ s * 1.38, 9.98, -4.2, 0.02 },
			})
		end
		boule(tete, 0, 9.98, -5.02, 0.15, 0.2, 0.1, flamme, 8)
		for n = -4, 4 do
			local a = n * 0.3
			local x, y, z = sin(a) * 5.8, 8.8 + cos(a) * 3.6, 6.4 - abs(n) * 0.16
			local queue = membre(`queue{n + 5}`, { n * 0.1, 6.9, 3.1 }, n * 0.8)
			peau(
				queue,
				function(s, u, px, py, pz)
					local t = meler(nuance(c, 0.94), BLANC, lisse(0.2, 0.6, s))
					t = meler(t, flamme, lisse(0.72, 0.95, s))
					return nuance(t, 0.92 + 0.14 * bruit(px * 5, py * 2, pz * 5) + u * 0.02)
				end,
				13,
				4,
				{
					{ n * 0.1, 6.9, 2.9, 0.34, 0.34 },
					{ x * 0.24, 7 + (y - 7) * 0.12, 4.6, 0.46, 0.46 },
					{ x * 0.6, 7 + (y - 7) * 0.48, 6, 0.82, 0.8 },
					{ x * 0.9, 7 + (y - 7) * 0.86, z + 0.2, 0.92, 0.9 },
					{ x * 1.06, y + 0.7 * cos(a), z + 0.1, 0.5, 0.5 },
					{ x * 1.12, y + 1.4 * cos(a), z + 0.3, 0.04, 0.04 },
				}
			)
			table.insert(membres, queue)
			local bout = lueur(queue, flamme)
			local bx, by = x * 1.12, y + 1.4 * cos(a)
			peau(bout, BLANC, 9, 3, { -- langue de feu
				{ bx * 0.985, by - 0.75, z + 0.2, 0.2 },
				{ bx, by - 0.1, z + 0.25, 0.46 },
				{ bx * 1.02, by + 0.8, z + 0.3, 0.28 },
				{ bx * 1.06, by + 1.7, z + 0.42, 0.02 },
			})
		end
		return membres
	end)

	-- Lion d'ombre : noir, une crinière de braises.
	genre("lion", { jambes = 6.6, galop = true }, function(plan)
		local c, braise = plan.couleur, plan.yeux or { 255, 116, 40 }
		local rouille = { 128, 46, 26 }
		local membres, par = quadrupede(plan, {
			long = 6,
			haut = 6.6,
			large = 3,
			cou = 1.7,
			tete = 3.1,
			queue = 4.6,
			couleur = c,
			ventre = nuance(c, 1.35),
			pattes = nuance(c, 0.72),
			epais = 1.35,
			grosses = 1.3,
			griffes = 1,
			oreilles = 0.75,
			leve = 0.24,
			fin = 0.22,
			museau = 0.3,
			face = 0.66,
			nez = { 30, 20, 20 },
		}, { 0, 9, -4.4 })
		epis(par.cou, {
			{ 7.4, -2.5, 2.3, 17, 2.3, 0.56 },
			{ 8.1, -3.3, 2.35, 17, 2.4, 0.42 },
			{ 8.8, -4, 2.2, 16, 2.2, 0.26 },
			{ 9.2, -4.5, 1.8, 14, 1.7, 0.1 },
		}, function(n, rang)
			local ton = nuance(rouille, 0.55 + n % 4 * 0.12 + rang * 0.1)
			return ton, meler(ton, braise, 0.45)
		end, 0.2)
		local feu = lueur(par.cou, braise) -- une mèche sur trois est une braise
		epis(feu, { { 7.75, -2.9, 2.55, 11, 2.6, 0.5 }, { 8.5, -3.75, 2.45, 11, 2.5, 0.3 } }, function()
			return BLANC, BLANC
		end, 0.12)
		-- tête de lion : large, museau court, babines, menton
		local tete = par.tete
		peau(
			tete,
			robe(plan, c, function(_, u, x, y, z)
				local ton = meler(nuance(c, 1.5), c, lisse(-0.7, 0.1, u))
				return nuance(ton, 0.9 + 0.2 * bruit(x * 4, y * 4, z * 1.6))
			end),
			20,
			4,
			{
				{ 0, 8.8, -3.7, 1.3, 1.3 },
				{ 0, 9.4, -4.5, 1.64, 1.5 },
				{ 0, 9.5, -5.3, 1.6, 1.36 },
				{ 0, 9.25, -6, 1.22, 1.06 },
				{ 0, 9, -6.6, 0.92, 0.8 },
				{ 0, 8.9, -7.2, 0.8, 0.62 },
				{ 0, 8.86, -7.5, 0.46, 0.38 },
			}
		)
		boule(tete, 0, 9.16, -7.56, 0.42, 0.24, 0.22, { 34, 22, 22 }, 10)
		peau(gueule(tete, 8.4, -5), nuance(c, 1.25), 14, 3, {
			{ 0, 8.1, -4.9, 1.05, 0.56 },
			{ 0, 7.92, -6.1, 0.8, 0.4 },
			{ 0, 7.9, -6.9, 0.58, 0.32 },
			{ 0, 7.96, -7.25, 0.26, 0.16 },
		})
		local yeuxM = lueur(tete, { 255, 226, 90 })
		for _, s in { -1, 1 } do
			boule(tete, s * 0.36, 8.62, -7.16, 0.5, 0.42, 0.44, nuance(c, 1.6), 12) -- babines
			boule(tete, s * 1.24, 10.72, -4.6, 0.56, 0.6, 0.24, nuance(c, 0.85), 12)
			boule(tete, s * 1.24, 10.7, -4.76, 0.36, 0.4, 0.16, rouille, 10)
			boule(yeuxM, s * 0.86, 9.72, -6.1, 0.38, 0.27, 0.32, BLANC, 12)
			peau(tete, nuance(c, 0.6), 9, 3, {
				{ s * 0.3, 9.86, -6.46, 0.11 },
				{ s * 0.88, 10.24, -6.1, 0.18 },
				{ s * 1.5, 10.6, -5.4, 0.07 },
			})
			pointe(tete, s * 0.4, 8.4, -7.3, s * 0.42, 7.62, -7.36, 0.15, IVOIRE)
			for n = 0, 2 do -- moustaches
				pointe(tete, s * 0.7, 8.66 - n * 0.12, -7.1, s * 1.7, 8.8 - n * 0.3, -6.7, 0.03, IVOIRE)
			end
		end
		local bout = lueur(par.queue, braise)
		for n = 0, 6 do
			local a = n / 7 * 2 * pi
			plume(
				bout,
				{ 0, 8.3, 6.4 },
				{ sin(a) * 0.95, 8.7 + cos(a) * 0.7, 7.9 },
				0.34,
				{ sin(a), cos(a), 0.2 },
				BLANC,
				BLANC
			)
		end
		return membres
	end)

	-- Pierre taillée à la serpe : une boîte aux coins cassés, en facettes, moussue sur le dessus.
	local function pierre(m, x, y, z, sx, sy, sz, rx, rz, c, mousse, graine)
		local crx, srx, crz, srz = cos(rx), sin(rx), cos(rz), sin(rz)
		local N = if O.loin() then 1 elseif O.finesse() < 0.8 then 2 else 3
		local function point(a, b, d) -- point du cube [-1, 1]^3 → pierre
			local q = (abs(a) ^ 7 + abs(b) ^ 7 + abs(d) ^ 7) ^ (1 / 7)
			local bosse = 0.9 + 0.2 * bruit(a * 1.7 + graine, b * 1.7, d * 1.7 + graine)
			local px, py, pz = a / q * sx * bosse, b / q * sy * bosse, d / q * sz * bosse
			px, py = px * crz - py * srz, px * srz + py * crz
			py, pz = py * crx - pz * srx, py * srx + pz * crx
			return x + px, y + py, z + pz
		end
		for _, f in
			{ { 1, 2, 3, 1 }, { 1, 2, 3, -1 }, { 2, 3, 1, 1 }, { 2, 3, 1, -1 }, { 3, 1, 2, 1 }, { 3, 1, 2, -1 } }
		do
			local function sommetDe(i, j)
				local v = {}
				v[f[1]], v[f[2]], v[f[3]] = i / N * 2 - 1, j / N * 2 - 1, f[4]
				return { point(v[1], v[2], v[3]) }
			end
			for i = 0, N - 1 do
				for j = 0, N - 1 do
					local a, b, d, e = sommetDe(i, j), sommetDe(i + 1, j), sommetDe(i, j + 1), sommetDe(i + 1, j + 1)
					local dessus = f[1] == 3 and f[4] == 1 -- face vers le ciel (b = 1)
					local ton = nuance(c, 0.82 + 0.32 * bruit(a[1] * 1.1 + graine, a[2] * 1.1, a[3] * 1.1))
					if
						mousse and (dessus or (b[2] > y + sy * 0.55 and bruit(a[1] * 2, a[2], a[3] * 2 + graine) > 0.5))
					then
						ton = meler(ton, mousse, 0.55 + 0.45 * bruit(a[1] * 3, graine, a[3] * 3))
					end
					for _, tri in { { a, b, d }, { d, b, e } } do
						local i1, i2, i3 = tri[1], tri[2], tri[3]
						if f[4] < 0 then
							i2, i3 = i3, i2
						end
						triangle(
							m,
							sommet(m, i1[1], i1[2], i1[3], ton),
							sommet(m, i2[1], i2[2], i2[3], ton),
							sommet(m, i3[1], i3[2], i3[3], ton)
						)
					end
				end
			end
		end
	end

	-- Veilleur de pierre : des menhirs qui tiennent debout, des runes, de la mousse.
	genre("veilleur", { jambes = 5.4, dandine = 0.06 }, function(plan)
		local c, rune, mousse = plan.couleur, plan.yeux or { 120, 255, 170 }, { 92, 126, 58 }
		local corps = membre("corps", { 0, 6, 0 })
		pierre(corps, 0, 8.1, 0, 2.75, 2.7, 1.8, 0, 0, c, nil, 1)
		pierre(corps, 0, 5.9, 0, 2.2, 1, 1.55, 0, 0.04, nuance(c, 0.86), nil, 2)
		pierre(corps, 0.1, 10.9, 0.1, 3.5, 0.95, 2, 0, 0.05, nuance(c, 0.94), mousse, 3)
		pierre(corps, 1.2, 9, 1.9, 1.3, 1.5, 0.7, 0.25, 0.3, nuance(c, 0.9), mousse, 4)
		pierre(corps, -1.4, 8.2, 1.8, 1.1, 1.2, 0.7, 0.2, -0.3, nuance(c, 1.02), mousse, 5)
		local tete = membre("tete", { 0, 11.8, -0.2 })
		pierre(tete, 0, 13.1, -0.4, 1.45, 1.4, 1.4, 0.04, 0.03, nuance(c, 1.08), mousse, 6)
		pierre(tete, 0, 13.95, -1.5, 1.35, 0.36, 0.5, 0.2, 0, nuance(c, 0.9), nil, 7)
		pierre(tete, 0, 12.1, -1.45, 0.8, 0.5, 0.5, -0.1, 0, nuance(c, 0.98), nil, 8)
		local membres = { corps, tete }
		local runes = lueur(corps, rune)
		local regard = lueur(tete, rune)
		peau(runes, BLANC, 6, 1, { { 0, 10, -1.92, 0.13, 0.1 }, { 0, 6.8, -1.96, 0.13, 0.1 } })
		for _, s in { -1, 1 } do
			for n = 0, 2 do
				peau(runes, BLANC, 6, 1, {
					{ s * 0.18, 8.2 - n * 0.62, -1.96, 0.11, 0.1 },
					{ s * (1.05 + n * 0.12), 9.3 - n * 0.86, -1.9, 0.11, 0.1 },
				})
			end
			boule(regard, s * 0.62, 13.3, -1.72, 0.34, 0.24, 0.22, BLANC, 9)
			local bras = membre(if s < 0 then "brasG" else "brasD", { s * 3.5, 10.6, 0 }, if s < 0 then pi else 0)
			pierre(bras, s * 4.1, 9.2, -0.2, 1, 2.1, 1.05, 0.12, s * 0.12, c, nil, 10 + s)
			pierre(bras, s * 3.7, 11.1, 0, 1.35, 0.8, 1.45, 0, s * 0.2, nuance(c, 0.96), mousse, 13 + s)
			pierre(bras, s * 4.6, 5.6, -0.7, 1.2, 2.1, 1.2, 0.25, s * 0.05, nuance(c, 1.08), nil, 16 + s)
			pierre(bras, s * 4.7, 3.1, -1.3, 1.45, 1.05, 1.5, 0.2, 0, nuance(c, 0.86), nil, 19 + s)
			local marque = lueur(bras, rune)
			peau(marque, BLANC, 6, 1, { { s * 4.6, 6.8, -1.72, 0.1, 0.09 }, { s * 4.6, 4.9, -2.12, 0.1, 0.09 } })
			table.insert(membres, bras)
			local jambe = membre(if s < 0 then "jambeG" else "jambeD", { s * 1.5, 5.4, 0 }, if s < 0 then 0 else pi)
			pierre(jambe, s * 1.55, 3.9, 0, 1.1, 1.7, 1.2, 0, s * 0.03, nuance(c, 0.94), nil, 22 + s)
			pierre(jambe, s * 1.6, 1.7, -0.1, 1.2, 1.2, 1.3, 0, 0, nuance(c, 1.02), nil, 25 + s)
			pierre(jambe, s * 1.62, 0.52, -0.5, 1.35, 0.52, 1.75, 0, 0, nuance(c, 0.82), mousse, 28 + s)
			table.insert(membres, jambe)
		end
		return membres
	end)

	----------------------------------------------------------------------------
	-- Monstres marins : à moitié sortis de l'eau (y = 0), regard vers -Z, taille réelle
	----------------------------------------------------------------------------

	-- Un anneau du corps qui sort de l'eau et y replonge, avec sa crête.
	local function boucle(m, couleur, x, z, rayon, gros, crete)
		local pts = {}
		for k = 0, 8 do
			local a = k / 8 * pi
			table.insert(pts, { x - cos(a) * rayon, sin(a) * rayon * 1.15 - 1.8, z, gros * (0.72 + 0.28 * sin(a)) })
		end
		peau(m, function(s, _, px, py, pz)
			local loin = sqrt((px - x) ^ 2 + ((py + 1.8) / 1.15) ^ 2)
			return couleur(s, (loin - rayon) / gros * 1.4, px, py, pz) -- dos dehors, ventre dedans
		end, 18, 3, pts)
		for k = 1, 7 do
			local a = k / 8 * pi
			local cx, cy = x - cos(a) * (rayon + gros * 0.86), sin(a) * (rayon * 1.15 + gros * 0.86) - 1.8
			if cy > 0 then
				crete(cx, cy, z, -cos(a), sin(a))
			end
		end
	end

	-- La dame du loch : long cou, petite tête, trois bosses qui s'éloignent.
	genre("loch", { jambes = 6 }, function(plan)
		local c, v = plan.couleur, plan.ventre
		local ailette = nuance(c, 0.66)
		local corps = membre("corps", { 0, 0, 4 })
		local peauDe = function(s, u, x, y, z)
			local ton = meler(nuance(v, 0.88 + 0.12 * abs(sin(s * 48))), c, lisse(-0.5, -0.2, u))
			ton = meler(ton, nuance(c, 0.68), lisse(0.5, 0.75, bruit(x * 0.8, y * 0.8, z * 0.8)) * lisse(-0.3, 0.2, u))
			return nuance(ton, 0.93 + 0.12 * bruit(x * 3, y * 3, z * 3))
		end
		peau(corps, peauDe, 24, 4, {
			{ 0, -2.6, 13, 1.6, 1.3 },
			{ 0, -1, 10.4, 3.6, 3 },
			{ 0, 0.4, 7, 5.4, 4.6 },
			{ 0, 0.4, 3.4, 5.6, 4.8 },
			{ 0, -0.6, 0.4, 4.6, 4.2 },
			{ 0, -2, -2, 2.6, 2.6 },
		})
		local function crete(m)
			return function(x, y, z, nx, ny)
				peau(m, ailette, 8, 2, {
					{ x - nx * 0.5, y - ny * 0.5, z, 0.7, 0.34 },
					{ x + nx * 0.7, y + ny * 0.7, z, 0.5, 0.2 },
					{ x + nx * 1.5, y + ny * 1.5, z, 0.05, 0.05 },
				})
			end
		end
		for n = 0, 4 do
			crete(corps)(0, 4.4 - abs(n - 1.4) * 0.55, 2 + n * 2, 0, 1)
		end
		local tete = membre("tete", { 0, 1.6, -0.6 }) -- là où le cou sort du dos
		peau(tete, peauDe, 22, 4, {
			{ 0, -2.4, 2.4, 3.8, 3.8 },
			{ 0, 1.2, -0.4, 3.3, 3.5 },
			{ 0, 5, -2.6, 2.5, 2.7 },
			{ 0, 9, -3.6, 1.95, 2.1 },
			{ 0, 13, -3.6, 1.66, 1.8 },
			{ 0, 16.4, -3.8, 1.7, 1.75 },
			{ 0, 18.4, -4.8, 2.5, 2.2 },
			{ 0, 18.8, -6.6, 2.6, 2.2 },
			{ 0, 18.2, -8.6, 2.1, 1.6 },
			{ 0, 17.9, -10.2, 1.9, 1.35 },
			{ 0, 17.8, -11, 1.1, 0.8 },
		})
		peau(
			gueule(tete, 17, -6.2),
			function(_, u)
				return if u > 0.4 then { 170, 84, 88 } else v
			end,
			16,
			3,
			{
				{ 0, 16.7, -6, 1.7, 0.7 },
				{ 0, 16.2, -8.4, 1.75, 0.56 },
				{ 0, 16.3, -10.1, 1.3, 0.42 },
				{ 0, 16.5, -10.7, 0.4, 0.16 },
			}
		)
		yeux(tete, 1.9, 19.7, -7, 1, { 232, 190, 84 }, c)
		for n = 0, 6 do -- voilette le long du cou
			local y = 3.4 + n * 2.1
			local z = ({ 1.9, 0.4, -0.7, -1.3, -1.6, -1.8, -2.2 })[n + 1]
			plume(
				tete,
				{ 0, y, z - 0.3 },
				{ 0, y + 1.5, z + 1.9 - n * 0.12 },
				0.9,
				{ 1, 0, 0 },
				ailette,
				nuance(v, 0.8)
			)
		end
		for _, s in { -1, 1 } do
			boule(tete, s * 0.75, 19, -10.2, 0.36, 0.3, 0.4, nuance(c, 0.45), 8)
			peau(tete, c, 10, 3, {
				{ s * 1.1, 20.2, -5.2, 0.44 },
				{ s * 1.5, 21.4, -4.8, 0.34 },
				{ s * 1.7, 22.3, -4.7, 0.36 },
			})
			boule(tete, s * 1.72, 22.6, -4.7, 0.72, 0.72, 0.72, v, 12)
			for n = 0, 2 do
				plume(
					tete,
					{ s * 2.2, 18.6 - n * 0.8, -5.2 },
					{ s * (4.4 - n * 0.5), 19.4 - n * 1.5, -3.6 },
					0.7,
					{ s * 0.3, 0.2, -0.9 },
					ailette,
					nuance(v, 0.85)
				)
			end
		end
		local membres = { corps, tete }
		for _, s in { -1, 1 } do -- nageoires posées sur l'eau
			local aile = membre(if s < 0 then "aileG" else "aileD", { s * 4, 0.6, 0.6 })
			peau(
				aile,
				function(q)
					return nuance(c, 1.02 - 0.3 * q)
				end,
				14,
				4,
				{
					{ s * 3.4, 0.2, 0.6, 1.5, 0.9 },
					{ s * 6.4, 1.2, 0.2, 1.7, 0.62 },
					{ s * 9.4, 1.2, 1.4, 1.5, 0.42 },
					{ s * 11.8, 0.7, 3.2, 0.3, 0.1 },
				}
			)
			table.insert(membres, aile)
		end
		for n = 1, 3 do
			local bosse = membre(`tentacule{n}`, { 3.4 + n * 6.6, -2, 5 + n * 3.6 }, n * 1.4)
			boucle(bosse, function(s, u, x, y, z)
				return peauDe(s, u, x, y, z)
			end, 3.4 + n * 6.6, 5 + n * 3.6, 4.1 - n * 0.5, 2.5 - n * 0.42, crete(bosse))
			table.insert(membres, bosse)
		end
		return membres
	end)

	-- Dragon du lac : cou en S, bois dorés, moustaches, et un flotteur rouge en guise de chapeau.
	genre("serpent", { jambes = 6 }, function(plan)
		local c, v = plan.couleur, plan.ventre
		local crin, rouge = { 240, 112, 146 }, { 214, 58, 48 }
		local corps = membre("corps", { 0, 0, 2 })
		local function ecailles(s, u, x, y, z)
			local ton = meler(nuance(v, 0.86 + 0.14 * abs(sin(s * 60))), c, lisse(-0.45, -0.25, u))
			local ec = sin(x * 5 + y * 5) * sin(y * 5 - z * 5 + x * 2)
			ton = meler(ton, crin, lisse(0.55, 1, u) * 0.3)
			return nuance(ton, 0.94 + 0.07 * ec)
		end
		local function epi(m, grand)
			return function(x, y, z, nx, ny)
				for d = -1, 1 do
					plume(
						m,
						{ x - nx * 0.6, y - ny * 0.6, z + d * 0.3 },
						{ x + nx * 1.7 * grand + ny * 0.7, y + ny * 1.7 * grand - nx * 0.7, z + d * 1.1 },
						0.62 * grand,
						{ ny * 0.5, -nx * 0.5, if d == 0 then 0.8 else d * 0.8 },
						nuance(crin, 1 - abs(d) * 0.1),
						{ 255, 206, 150 }
					)
				end
			end
		end
		local tete = membre("tete", { 0, 0, 1 })
		local cou = {}
		for k = 0, 8 do
			local s = k / 8
			table.insert(cou, { sin(s * pi * 1.9) * 2.7 * (1 - s * 0.25), -3 + 20.4 * s, 2 - s * 6, 3.1 - s * 0.95 })
		end
		peau(tete, ecailles, 22, 4, cou)
		for k = 1, 7 do -- crinière le long du dos
			local q = cou[k + 1]
			for d = -1, 1 do
				plume(
					tete,
					{ q[1] + d * 0.5, q[2], q[3] + q[4] * 0.75 },
					{ q[1] + d * 1.5, q[2] - 0.7 + abs(d) * -0.5, q[3] + q[4] + 1.9 - abs(d) * 0.4 },
					0.8,
					{ d * 0.5, 0.9, 0.3 },
					nuance(crin, 1 - abs(d) * 0.1),
					{ 255, 206, 150 }
				)
			end
		end
		local x0 = cou[9][1]
		peau(tete, ecailles, 22, 4, {
			{ x0, 16.6, -3.4, 2, 1.9 },
			{ x0 * 0.6, 18, -4.2, 2.7, 2.4 },
			{ x0 * 0.3, 18.3, -6, 2.6, 2.2 },
			{ 0, 17.6, -7.8, 1.9, 1.5 },
			{ 0, 17.3, -9.8, 1.6, 1.15 },
			{ 0, 17.4, -11.4, 1.6, 1.1 },
			{ 0, 17.3, -12.2, 0.9, 0.6 },
		})
		peau(
			gueule(tete, 16.6, -6.4),
			function(_, u)
				return if u > 0.4 then { 190, 74, 84 } else v
			end,
			16,
			3,
			{
				{ 0, 16.3, -6, 1.8, 0.7 },
				{ 0, 15.5, -8.4, 1.5, 0.5 },
				{ 0, 15.3, -10.6, 1.3, 0.42 },
				{ 0, 15.6, -11.4, 0.5, 0.2 },
			}
		)
		yeux(tete, 1.8, 19, -7.3, 0.98, { 90, 190, 150 }, c)
		for n = -1, 1 do -- barbiche
			plume(
				tete,
				{ n * 0.4, 15.2, -10 },
				{ n * 0.9, 12.8 + abs(n) * 0.6, -10.2 },
				0.5,
				{ 0, 0.1, -1 },
				crin,
				{ 255, 206, 150 }
			)
		end
		for _, s in { -1, 1 } do
			boule(tete, s * 0.8, 18.3, -11.5, 0.56, 0.46, 0.5, nuance(c, 1.04), 10)
			boule(tete, s * 0.85, 18.3, -11.95, 0.24, 0.2, 0.16, nuance(c, 0.4), 7)
			pointe(tete, s * 1.15, 16.6, -11, s * 1.2, 15.4, -11.1, 0.24, IVOIRE)
			for n = 0, 3 do
				pointe(
					tete,
					s * (1.3 + n * 0.08),
					16.5,
					-10.2 + n * 0.8,
					s * (1.3 + n * 0.08),
					15.9,
					-10.2 + n * 0.8,
					0.15,
					IVOIRE
				)
			end
			peau(tete, crin, 9, 3, { -- sourcil touffu
				{ s * 0.7, 19.7, -8.1, 0.2 },
				{ s * 1.8, 20.4, -7.4, 0.42 },
				{ s * 3.2, 20.8, -6.2, 0.05 },
			})
			-- bois dorés
			peau(tete, OR, 10, 4, {
				{ s * 1.3, 19.6, -4, 0.5 },
				{ s * 2.3, 21.6, -3.3, 0.42 },
				{ s * 3.3, 23.6, -2.5, 0.32 },
				{ s * 3.6, 25.4, -2.7, 0.06 },
			})
			for _, q in { { 2.2, 21.4, -3.4, 3.9, 22.3, -4.4 }, { 3, 23, -2.7, 4.7, 24.2, -2 } } do
				peau(tete, OR, 8, 3, {
					{ s * q[1], q[2], q[3], 0.34 },
					{ s * (q[1] + q[4]) / 2, (q[2] + q[5]) / 2 - 0.1, (q[3] + q[6]) / 2, 0.26 },
					{ s * q[4], q[5], q[6], 0.04 },
				})
			end
			peau(tete, crin, 8, 5, { -- moustaches
				{ s * 1.4, 17.4, -11.4, 0.3 },
				{ s * 3.4, 18.4, -12.4, 0.25 },
				{ s * 5.6, 17.6, -12.2, 0.2 },
				{ s * 6.8, 15.2, -11.2, 0.15 },
				{ s * 6.2, 13, -11, 0.03 },
			})
			for n = 0, 3 do -- collerette
				plume(
					tete,
					{ s * 2.1, 18.8 - n * 0.9, -5 },
					{ s * (4.9 - n * 0.5), 19.6 - n * 1.6, -2.9 },
					0.72,
					{ s * 0.3, 0.2, -0.9 },
					crin,
					{ 255, 206, 150 }
				)
			end
		end
		local chapeau = { 252, 248, 240 } -- flotteur de pêche, blanc dessous, rouge dessus
		peau(
			tete,
			function(_, _, _, y)
				return if y < 21.7 then chapeau else rouge
			end,
			20,
			4,
			{
				{ 0, 20, -5.4, 1.4 },
				{ 0, 20.5, -5.35, 1.9 },
				{ 0, 21.5, -5.3, 2 },
				{ 0, 22.5, -5.25, 1.7 },
				{ 0, 23.2, -5.2, 0.8 },
			}
		)
		peau(
			tete,
			chapeau,
			10,
			2,
			{ { 0, 23, -5.2, 0.24 }, { 0, 24.2, -5.2, 0.24 }, { 0, 24.6, -5.2, 0.4 }, { 0, 25, -5.2, 0.1 } }
		)
		peau(
			corps,
			ecailles,
			20,
			3,
			{ { 0, -3.4, 7, 2.2 }, { 0, -1.6, 4.6, 3.1 }, { 0, -1.8, 2.4, 3.2 }, { 0, -3, 0.6, 2.6 } }
		)
		local membres = { corps, tete }
		for n = 1, 2 do -- le corps ressort de l'eau, sur le côté
			local x, z = 1.5 + n * 8.8, 3 + n * 3
			local anneau = membre(`tentacule{n}`, { x, -2, z }, n * 1.4)
			boucle(anneau, ecailles, x, z, 5 - n * 0.7, 2.4 - n * 0.42, epi(anneau, 1.1 - n * 0.15))
			table.insert(membres, anneau)
		end
		return membres
	end)

	-- Étoile à cinq branches, posée face à la normale : dos de la baleine, coquille d'un œuf.
	local function etoile(m, x, y, z, r, nx, ny, nz)
		local l = sqrt(nx * nx + ny * ny + nz * nz)
		nx, ny, nz = nx / l, ny / l, nz / l
		local ax, ay, az = -nz, 0, nx
		l = max(1e-6, sqrt(ax * ax + az * az))
		ax, az = ax / l, az / l
		local bx, by, bz = ny * az - nz * ay, nz * ax - nx * az, nx * ay - ny * ax
		for k = 0, 4 do
			local a = k / 5 * 2 * pi + pi / 2
			local px, py = cos(a) * r, sin(a) * r
			peau(m, BLANC, 6, 1, {
				{ x, y, z, r * 0.3 },
				{
					x + (ax * px + bx * py) * 0.5,
					y + (ay * px + by * py) * 0.5,
					z + (az * px + bz * py) * 0.5,
					r * 0.2,
				},
				{ x + ax * px + bx * py, y + ay * px + by * py, z + az * px + bz * py, 0.02 },
			})
		end
	end

	----------------------------------------------------------------------------
	-- L'œuf : l'objet que tout le monde veut voler. Rayon 1. Nature, il est moucheté ; avec un motif,
	-- des dessins luisent sur la coquille, selon la rareté : 1 pois, 2 zigzag, 3 étoiles.
	----------------------------------------------------------------------------

	genre("oeuf", nil, function(plan)
		local c, tache, motif = plan.couleur, plan.tache, plan.motif
		local oeuf = membre("oeuf", { 0, 0, 0 })
		oeuf.reflet = if plan.robe == "dore" then 0.2 else 0.06
		oeuf.matiere = "SmoothPlastic"
		local membres = { oeuf }
		-- `a` : 0 en bas, pi au sommet. Même hauteur que les pièces simples (B.oeuf), 2,34.
		local function profil(a)
			return sin(a) * (1 + 0.15 * cos(a)), 1.17 * (1 - cos(a))
		end
		local anneaux = {}
		for i = 0, 12 do
			local r, y = profil(0.02 + i / 12 * (pi - 0.04))
			anneaux[i + 1] = { 0, y, 0, r }
		end
		peau(
			oeuf,
			robe(plan, c, function(_, _, x, y, z)
				local ton = meler(nuance(c, 0.8), nuance(c, 1.16), lisse(0.1, 2.1, y))
				if motif then
					return nuance(ton, 0.97 + 0.06 * bruit(x * 6, y * 6, z * 6))
				end
				local gros, fin = bruit(x * 2.6, y * 2.6, z * 2.6), bruit(x * 8, y * 8, z * 8)
				ton = meler(ton, tache, lisse(0.5, 0.76, gros))
				return meler(ton, nuance(tache, 0.7), lisse(0.66, 0.9, fin) * 0.6)
			end),
			if motif then 28 else 64,
			if motif then 2 else 4,
			anneaux
		)
		if not motif then
			return membres
		end
		local dessin = lueur(oeuf, if plan.robe == "dore" then { 255, 246, 200 } else tache)
		-- point de la coquille à la hauteur `a`, au tour `b`, et sa normale
		local function place(a, b)
			local r, y = profil(a)
			local r2, y2 = profil(a + 0.02)
			local nr, ny = y2 - y, r - r2
			local l = sqrt(nr * nr + ny * ny)
			return cos(b) * r, y, sin(b) * r, cos(b) * nr / l, ny / l, sin(b) * nr / l
		end
		local function pois(a, b, r)
			local x, y, z, nx, ny, nz = place(a, b)
			local points = {}
			for i, q in { { -0.1, 0.55 }, { -r * r * 0.36, 1 }, { 0.022, 0.72 }, { 0.034, 0.12 } } do
				points[i] = { x + nx * q[1], y + ny * q[1], z + nz * q[1], r * q[2] }
			end
			peau(dessin, BLANC, 10, 1, points)
		end
		if motif == 1 then
			for n = 0, 13 do
				pois(math.acos(1 - 2 * (n + 0.7) / 14.4), n * 2.4 + 0.4, 0.15 + 0.15 * bruit(n * 3.1, 2, 5))
			end
		elseif motif == 2 then
			-- ruban en zigzag : bords rentrés dans la coquille, milieu en relief
			local avant
			for n = 0, 40 do
				local a = 1.45 + 0.19 * (if n % 4 < 2 then n % 4 - 1 else 3 - n % 4)
				local ici = {}
				for q = -1, 1 do
					local x, y, z, nx, ny, nz = place(a + q * 0.1, n / 40 * 2 * pi)
					local e = if q == 0 then 0.04 else -0.015
					ici[q + 2] = sommet(dessin, x + nx * e, y + ny * e, z + nz * e, BLANC)
				end
				for q = 1, if avant then 2 else 0 do
					triangle(dessin, avant[q], avant[q + 1], ici[q])
					triangle(dessin, ici[q], avant[q + 1], ici[q + 1])
				end
				avant = ici
			end
			for n = 0, 9 do
				pois(0.92, (n + 0.5) / 10 * 2 * pi, 0.09)
				pois(2.02, n / 10 * 2 * pi, 0.09)
			end
		else
			for n = 0, 10 do
				local x, y, z, nx, ny, nz = place(math.acos(1 - 2 * (n + 0.9) / 12), n * 2.4)
				etoile(dessin, x, y, z, 0.36 - 0.12 * bruit(n * 2.7, 4, 1), nx, ny, nz)
			end
		end
		return membres
	end)

	-- La baleine qui chante : ronde, des étoiles sur le dos, un jet d'étoiles.
	genre("baleine", nil, function(plan)
		local c, v = plan.couleur, plan.ventre
		local corps = membre("corps", { 0, 2, 2 })
		peau(
			corps,
			function(_, u, x, y, z)
				local sillon = if u < -0.2 and z < 0 then 0.9 + 0.1 * abs(sin(x * 2.6)) else 1
				local ton = meler(nuance(v, sillon), c, lisse(-0.32, -0.16, u))
				ton = meler(ton, nuance(c, 0.72), lisse(0.3, 1, u) * 0.5)
				return nuance(ton, 0.95 + 0.08 * bruit(x * 1.5, y * 1.5, z * 1.5))
			end,
			28,
			4,
			{
				{ 0, -1.5, 13.5, 2.2, 1.8 },
				{ 0, 0, 10, 5, 4.6 },
				{ 0, 1.6, 6, 7.8, 7.2 },
				{ 0, 2.6, 1.6, 8.9, 8.2 },
				{ 0, 3, -2.6, 8.8, 8 },
				{ 0, 2.9, -6.2, 7.2, 6.4 },
				{ 0, 2.7, -8.6, 4.4, 3.9 },
				{ 0, 2.6, -9.4, 1.6, 1.4 },
			}
		)
		yeux(corps, 5.1, 5.6, -7, 1.5, { 96, 74, 190 }, c)
		peau(corps, nuance(c, 0.42), 8, 4, { -- sourire
			{ -3.6, 3.7, -8.5, 0.14 },
			{ -2, 2.6, -9.3, 0.26 },
			{ 0, 2.2, -9.6, 0.28 },
			{ 2, 2.6, -9.3, 0.26 },
			{ 3.6, 3.7, -8.5, 0.14 },
		})
		for _, s in { -1, 1 } do
			boule(corps, s * 5.5, 3.4, -7.35, 1.15, 0.8, 0.7, { 255, 158, 190 }, 12)
		end
		local membres = { corps }
		local or_ = { 255, 236, 150 }
		local ciel = lueur(corps, or_)
		for n = 0, 13 do
			local a, h = n * 2.4, 0.3 + n % 5 * 0.13
			local r = sqrt(1 - h * h)
			local nx, nz = cos(a) * r, sin(a) * r
			etoile(ciel, nx * 8.9, 2.8 + h * 8.3, -0.6 + nz * 8.4, 0.6 + n % 3 * 0.26, nx, h, nz)
		end
		for n = 0, 9 do
			local s, cote = n / 9, if n % 2 == 0 then 1 else -1
			etoile(ciel, cote * s * s * 5, 11.8 + sin(s * 2.4) * 8.4, -2, 1 - s * 0.45, cote * 0.2, 0.25, -1)
		end
		for _, s in { -1, 1 } do
			local aile = membre(if s < 0 then "aileG" else "aileD", { s * 7.4, 1.6, -1 })
			peau(
				aile,
				function(q, u)
					return nuance(if u > 0 then v else c, 1 - 0.12 * q)
				end,
				16,
				4,
				{
					{ s * 6.6, 1.2, -1, 1.5, 1.7 },
					{ s * 9.6, 2.2, -0.6, 2, 0.8 },
					{ s * 12.4, 4.2, 0.6, 1.7, 0.5 },
					{ s * 14.4, 6.2, 2, 0.3, 0.14 },
				}
			)
			table.insert(membres, aile)
		end
		local queue = membre("queue", { 0, -1, 12 })
		peau(queue, nuance(c, 0.96), 18, 4, {
			{ 0, -1.5, 12, 2.4, 2 },
			{ 1.6, -0.6, 14.6, 1.9, 1.7 },
			{ 3, 2.6, 16.6, 1.4, 1.3 },
			{ 3.4, 6, 17, 1.1, 0.9 },
		})
		for _, s in { -1, 1 } do
			peau(
				queue,
				function(q)
					return nuance(c, 1.02 - 0.2 * q)
				end,
				14,
				4,
				{
					{ 3.4, 5.6, 17, 0.9, 1 },
					{ 3.4 + s * 2.2, 7.8, 17.2, 1.5, 0.72 },
					{ 3.4 + s * 4.6, 9.2, 17.8, 1.3, 0.44 },
					{ 3.4 + s * 6.4, 9.4, 18.8, 0.2, 0.1 },
				}
			)
		end
		table.insert(membres, queue)
		return membres
	end)

	-- « Un pilier a bougé » : un rocher coiffé de verdure, avec des yeux, des lianes et deux mains.
	genre("pilier", nil, function(plan)
		local c, v, mousse = plan.couleur, plan.ventre, { 88, 138, 66 }
		-- colonne de roche : anneaux bosselés, puis arêtes vives
		local function colonne(m, anneaux, cotes, ton)
			local grille = {}
			for i, q in anneaux do
				grille[i] = {}
				for k = 0, cotes - 1 do
					local a = k / cotes * 2 * pi
					local r = q[4] * (0.93 + 0.14 * bruit(cos(a) * 1.6 + 7, q[2] * 0.4, sin(a) * 1.6 + 3))
					grille[i][k + 1] = { q[1] + cos(a) * r, q[2], q[3] + sin(a) * r }
				end
			end
			local function face(p, q, r, t)
				t = t or ton((p[1] + q[1] + r[1]) / 3, (p[2] + q[2] + r[2]) / 3, (p[3] + q[3] + r[3]) / 3)
				triangle(
					m,
					sommet(m, p[1], p[2], p[3], t),
					sommet(m, q[1], q[2], q[3], t),
					sommet(m, r[1], r[2], r[3], t)
				)
			end
			for i = 1, #grille - 1 do
				for k = 1, cotes do
					local j = k % cotes + 1
					local a, b, c_, d = grille[i][k], grille[i + 1][k], grille[i][j], grille[i + 1][j]
					local t = ton((a[1] + d[1]) / 2, (a[2] + d[2]) / 2, (a[3] + d[3]) / 2)
					if (i + k) % 2 == 0 then
						face(a, b, c_, t)
						face(c_, b, d, t)
					else
						face(a, b, d, t)
						face(a, d, c_, t)
					end
				end
			end
			for _, q in { { 1, 1 }, { #grille, -1 } } do
				local a, g = anneaux[q[1]], grille[q[1]]
				local centre = { a[1], a[2], a[3] }
				for k = 1, cotes do
					local j = k % cotes + 1
					if q[2] > 0 then
						face(centre, g[k], g[j])
					else
						face(centre, g[j], g[k])
					end
				end
			end
		end
		local function roche(x, y, z)
			local couche = 0.92 + 0.1 * sin(y * 1.7 + bruit(x * 0.4, y * 0.3, z * 0.4) * 2)
			local ton = nuance(c, couche * (0.92 + 0.16 * bruit(x * 0.8, y * 0.8, z * 0.8)))
			return meler(ton, mousse, lisse(0.55, 0.95, bruit(x * 0.5 + 4, y * 0.22, z * 0.5)) * 0.6)
		end
		local corps = membre("corps", { 0, 0, 0 })
		colonne(corps, {
			{ 0, -5, 0, 5.4 },
			{ 0, -1.5, 0, 6 },
			{ 0.1, 2, 0, 5.6 },
			{ 0.3, 5.4, 0.2, 4.9 },
			{ 0.3, 8.6, 0.1, 5.1 },
			{ 0.2, 12, 0, 5.5 },
			{ 0.1, 15, 0, 6 },
			{ 0, 17.8, 0.2, 6.3 },
			{ 0, 19.2, 0.2, 5.6 },
		}, if O.loin() then 8 else 16, roche)
		local function touffe(m, x, y, z, r, k)
			boule(m, x, y, z, r, r * 0.8, r, function(_, u, px, py, pz)
				return nuance(mousse, k * (0.72 + 0.3 * u + 0.34 * bruit(px * 2.4, py * 2.4, pz * 2.4)))
			end, 11)
		end
		for n = 0, 10 do -- chevelure de verdure
			local a = n * 2.4
			local r = 1.2 + n * 0.42
			touffe(corps, cos(a) * r, 20.4 - n * 0.09, sin(a) * r + 0.2, 1.9 + n % 3 * 0.4, 0.9 + n % 4 * 0.1)
		end
		for n = 0, 8 do -- lianes
			local a = n * 0.7 + 0.2
			local x, z, l = cos(a) * 6.2, sin(a) * 6.2, 4 + n % 3 * 1.9
			peau(corps, nuance(mousse, 0.76), 7, 4, {
				{ x * 0.9, 19.4, z * 0.9, 0.34 },
				{ x * 1.05, 18, z * 1.05, 0.3 },
				{ x * 1.02, 18 - l * 0.6, z * 1.02, 0.24 },
				{ x * 0.98, 18 - l, z * 0.98, 0.05 },
			})
			for k = 1, 3 do
				boule(corps, x * 1.05, 18 - l * k / 3.6, z * 1.05, 0.5, 0.4, 0.5, nuance(mousse, 0.9 + k * 0.08), 7)
			end
		end
		peau(
			corps,
			{ 116, 84, 56 },
			9,
			4,
			{ { 1, 20, 0.6, 0.8 }, { 1.7, 22.4, 1, 0.55 }, { 2.4, 25, 1.4, 0.42 }, { 3.6, 26.6, 1.2, 0.2 } }
		)
		for _, q in
			{
				{ 3.6, 27, 1.2, 2.6, 1.1 },
				{ 1, 26, 2.2, 2, 0.95 },
				{ 5.4, 25.8, 0.4, 1.8, 1 },
				{ 2.4, 28, 0.6, 1.8, 1.16 },
			}
		do
			touffe(corps, q[1], q[2], q[3], q[4], q[5])
		end
		-- visage : arcades, yeux d'or, nez, bouche qui grommelle
		local membres = { corps }
		local regard = lueur(corps, { 255, 206, 84 })
		pierre(corps, 0, 9.4, -5.4, 1, 1.5, 1, 0.2, 0, nuance(c, 1.1), nil, 3)
		peau(corps, { 54, 44, 44 }, 12, 3, {
			{ -2.9, 5.9, -4.7, 0.2, 0.24 },
			{ -1.2, 6.3, -5.4, 0.5, 0.52 },
			{ 1.2, 6.3, -5.4, 0.5, 0.52 },
			{ 2.9, 5.9, -4.7, 0.2, 0.24 },
		})
		for _, s in { -1, 1 } do
			pierre(corps, s * 2.6, 13, -4.9, 2, 0.75, 1.1, 0, s * 0.24, nuance(c, 0.86), mousse, 5 + s)
			boule(regard, s * 2.5, 11.2, -4.9, 1.35, 1.25, 0.8, BLANC, 14)
			boule(corps, s * 2.4, 11.1, -5.75, 0.62, 0.7, 0.34, NOIR, 12)
			boule(corps, s * 2.4 + 0.3, 11.5, -6, 0.2, 0.2, 0.14, BLANC, 7)
			pierre(corps, s * 1.4, 6, -5.7, 0.34, 0.5, 0.3, 0, 0, IVOIRE, nil, 8 + s)
			for n = 0, 2 do -- moustaches de mousse
				peau(corps, nuance(mousse, 0.9 + n * 0.1), 8, 3, {
					{ s * (0.8 + n * 0.3), 8 - n * 0.2, -6, 0.42 },
					{ s * (3.2 + n * 0.5), 8.4 - n * 0.6, -6.6, 0.4 },
					{ s * (5 + n * 0.3), 6.6 - n * 0.9, -6.2, 0.05 },
				})
			end
			local bras = membre(if s < 0 then "brasG" else "brasD", { s * 5.6, -2, -1.4 }, if s < 0 then pi else 0)
			pierre(bras, s * 7.2, -0.6, -2.2, 2, 2.6, 2, 0.2, s * -0.5, nuance(c, 0.94), mousse, 11 + s)
			pierre(bras, s * 9, 2.8, -3.8, 2, 2.1, 1.9, 0.3, s * -0.2, v, mousse, 14 + s)
			for n = -1, 1 do
				pierre(bras, s * 9 + n * 1.35, 4.4, -5.4, 0.6, 1.2, 0.62, 0.7, 0, nuance(c, 1.06), nil, 17 + s + n)
			end
			table.insert(membres, bras)
		end
		return membres
	end)
end
