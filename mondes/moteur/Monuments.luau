--!native
--!optimize 2
--[[
	Pierre taillée et grands ouvrages : colonnes, blocs usés, phare, moulin, dragon de faîtage,
	longue-vue, panneaux solaires, stèle funéraire. Suite de Places.luau, mêmes outils, mêmes règles
	(repère au sol, devant vers -Z). Module PUR : `require(Monuments)(Chair)`, après Objets.
]]

return function(Chair)
	local U, A = Chair.outils, Chair.atelier
	local bruit, meler, nuance, lisse, boule = U.bruit, U.meler, U.nuance, U.lisse, U.boule
	local chose, ajouter, peau, poutre, boite = A.chose, A.ajouter, A.peau, A.poutre, A.boite
	local tourner, tube, anneau, veine = A.tourner, A.tube, A.anneau, A.veine
	local sin, cos, pi, abs, floor = math.sin, math.cos, math.pi, math.abs, math.floor

	-- Pierre claire salie par la pluie : coulures sombres, lichen ocre.
	local function calcaire(c, g)
		return function(_, _, x, y, z)
			local t = 0.8 + 0.26 * bruit(x * 1.3 + g, y * 1.1, z * 1.3) + 0.12 * bruit(x * 4, y * 4 + g, z * 4)
			local pluie = lisse(0.55, 0.8, bruit(x * 2.6 + g, y * 0.25, z * 2.6))
			local lichen = lisse(0.68, 0.84, bruit(x * 1.9, y * 1.9 + g, z * 1.9))
			return meler(nuance(c, t * (1 - 0.2 * pluie)), { 168, 158, 96 }, lichen * 0.4)
		end
	end

	-- Colonne cannelée. haut = hauteur totale ; casse = 1 : brisée, sans chapiteau.
	ajouter("colonne", function(plan)
		local m, h, r = chose("Limestone"), plan.haut, plan.rayon or 1.4
		local g = plan.graine or 1
		local c = calcaire(plan.couleur, g)
		local clair = plan.couleur
		boite(m, 0, 0.3, 0, r * 2.7, 0.9, r * 2.7, clair, 0.1)
		tourner(m, 0, 0, {
			{ 0.7, r * 1.3 },
			{ 0.95, r * 1.36 },
			{ 1.2, r * 1.28 },
			{ 1.3, r * 1.08 },
			{ 1.5, r * 1.14 },
			{ 1.65, r * 1.02 },
		}, c, 20)
		local fin = if plan.casse then h else h - r * 1.05
		local pts = {}
		for k = 0, 5 do
			local t = k / 5
			local renfle = r * (1 - 0.16 * t + 0.05 * sin(t * pi)) -- léger ventre, comme en Grèce
			table.insert(pts, { 0, 1.55 + (fin - 1.55) * t, 0, renfle, renfle })
		end
		peau(m, pts, {
			cotes = 40,
			pas = 1,
			bout = if plan.casse then 0.25 else 0,
			couleur = function(s, sa, x, y, z)
				local q = c(s, sa, x, y, z)
				local d = math.sqrt(x * x + z * z) / r
				local joint = if abs((y / 3.9) % 1 - 0.5) > 0.47 then 0.8 else 1
				return nuance(q, (0.62 + 0.4 * lisse(0.74, 0.98, d + 0.14 * s)) * joint)
			end,
			forme = function(x, y, z, a, anneau_)
				local creux = 1 - 0.1 * abs(sin(a * 10))
				-- arêtes ébréchées ; cassure de travers
				local usure = 1 - 0.09 * lisse(0.6, 0.85, bruit(x * 1.4 + g, y * 0.8, z * 1.4))
				local k = creux * usure
				if plan.casse and anneau_.s > 0.99 then
					y += (bruit(x * 0.9 + g * 3, 1, z * 0.9) - 0.5) * r * 1.9 + x * 0.35
				end
				return x * k, y, z * k
			end,
		})
		if not plan.casse then
			tourner(m, 0, 0, {
				{ fin - 0.3, r * 0.92 },
				{ fin - 0.12, r * 1 },
				{ fin, r * 0.9 },
				{ fin + r * 0.3, r * 1.08 },
				{ fin + r * 0.55, r * 1.3 },
			}, c, 20)
			boite(m, 0, h - r * 0.24, 0, r * 2.7, r * 0.5, r * 2.7, clair, 0.08)
		end
		return { m }
	end)

	-- Bloc taillé puis usé, posé sur sa base : long × haut × prof.
	ajouter("pierre", function(plan)
		local m, g = chose("Limestone"), plan.graine or 1
		local l, h, p = plan.long / 2, plan.haut, plan.prof / 2
		local use = (plan.usure or 1) * math.min(h, p) * 0.16
		local pts = {}
		for k = 0, 7 do
			local t = k / 7 * 2 - 1
			local bord = 1 - 0.12 * abs(t) ^ 6
			table.insert(pts, { t * l, h / 2, 0, p * bord * 1.02, h / 2 * bord * 1.02 })
		end
		peau(m, pts, {
			couleur = calcaire(plan.couleur, g),
			cotes = 24,
			pas = 2,
			carre = 5,
			bout = 0.06,
			selonX = true,
			forme = function(x, y, z)
				local n = bruit(x * 0.8 + g, y * 0.9, z * 0.9) - 0.5
				local n2 = bruit(x * 0.8, y * 0.9 + g, z * 0.9 + 7) - 0.5
				-- éclats aux arêtes
				local arete = (abs(y - h / 2) / (h / 2)) ^ 4 * (abs(z) / p) ^ 4
				local e = arete * lisse(0.45, 0.8, bruit(x * 0.7 + g * 2, 3, z)) * use * 2.4
				local s1, s2 = if y > h / 2 then 1 else -1, if z > 0 then 1 else -1
				return x + n2 * use * 0.6, y + n * use - s1 * e, z + n2 * use - s2 * e
			end,
		})
		return { m }
	end)

	-- Stèle funéraire : dalle au sommet arrondi, croix ou disque gravé.
	ajouter("tombe", function(plan)
		local m, g = chose("Slate"), plan.graine or 1
		local c = calcaire(plan.couleur, g)
		boite(m, 0, 0.1, 0, 2.5, 0.7, 1.3, nuance(plan.couleur, 0.86), 0.1)
		local pts = {}
		for _, q in { { 0.3, 0.92 }, { 1.4, 0.95 }, { 2.3, 0.95 }, { 2.75, 0.82 }, { 3.05, 0.56 }, { 3.2, 0.2 } } do
			table.insert(pts, { 0, q[1], 0, q[2], 0.24 })
		end
		peau(m, pts, { couleur = c, cotes = 16, pas = 2, carre = 3, bout = 0.02, droit = true })
		for _, z in { -0.24, 0.24 } do
			if g % 2 == 0 then
				anneau(m, 0, 2.3, z, 0.42, 0.06, nuance(plan.couleur, 0.7), "z", 12)
			end
			boite(m, 0, 2, z, 0.16, 1.3, 0.1, nuance(plan.couleur, 0.7), 0.02)
			boite(m, 0, 2.3, z, 0.8, 0.16, 0.1, nuance(plan.couleur, 0.7), 0.02)
		end
		return { m }
	end)

	-- Fenêtre ou porte posée sur une tour ronde : cap, hauteur du milieu, rayon, largeur, hauteur.
	local function baie(m, cap, y, r, l, h, c)
		local ca, sa = cos(cap), sin(cap)
		local function p(x, dy, d)
			return { x * ca - (r + d) * sa, y + dy, -x * sa - (r + d) * ca }
		end
		local dehors = { -sa, 0, -ca }
		for _, x in { -1, 1 } do
			poutre(m, p(x * l / 2, -h / 2, 0.1), p(x * l / 2, h / 2, 0.1), 0.34, 0.55, c, dehors)
		end
		poutre(m, p(-l / 2 - 0.4, h / 2, 0.12), p(l / 2 + 0.4, h / 2, 0.12), 0.4, 0.75, c, dehors)
		poutre(m, p(-l / 2 - 0.4, -h / 2, 0.2), p(l / 2 + 0.4, -h / 2, 0.2), 0.3, 0.95, c, dehors)
		return p, dehors
	end
	local function porte(bois, fer, cap, y, r, l, h, c)
		local p, dehors = baie(bois, cap, y, r, l, h, nuance(c, 0.72))
		if U.loin() then
			poutre(bois, p(0, -h / 2, 0), p(0, h / 2, 0), l, 0.3, c, dehors)
			return
		end
		for k = 0, 4 do
			local x = (k - 2) * l / 5
			poutre(bois, p(x, -h / 2, 0), p(x, h / 2, 0), l / 5 - 0.05, 0.3, nuance(c, 0.92 + 0.08 * (k % 3)), dehors)
		end
		for _, dy in { -0.3, 0.3 } do -- pentures et poignée
			poutre(fer, p(-l * 0.46, dy * h, 0.2), p(l * 0.3, dy * h, 0.2), 0.24, 0.08, { 52, 50, 52 }, dehors, 0.02)
		end
		local q = p(l * 0.34, 0, 0.3)
		boule(fer, q[1], q[2], q[3], 0.17, 0.17, 0.17, { 196, 160, 84 }, 8)
	end

	-- Phare : fût rayé, porte, fenêtres, galerie sur consoles, lanterne. La vitre et le feu restent à part.
	ajouter("phare", function(plan)
		local mur, fer, bois = chose("Plaster"), chose("Metal", 0.1), chose("Wood")
		local accent, blanc = plan.accent, { 236, 232, 224 }
		local n, haut = 8, 48
		tourner(mur, 0, 0, { { -0.9, 9 }, { 1.2, 8.8 }, { 1.5, 8.5 }, { 1.52, 7 } }, calcaire(plan.pierre, 3), 24)
		local function rayon(y)
			local t = (y - 1.5) / haut
			return 6.9 - 3.9 * t + 1.1 * t * t
		end
		local pts = {}
		for k = 0, n - 1 do
			for _, y in { 1.5 + k * 6, 1.5 + k * 6 + 5.98 } do
				local r = rayon(y)
				table.insert(pts, { 0, y, 0, r, r })
			end
		end
		peau(mur, pts, {
			cotes = 32,
			pas = 1,
			bout = 0,
			couleur = function(_, _, x, y, z)
				local bande = floor((y - 1.49) / 6)
				local c = if bande % 2 == 0 then blanc else accent
				local coulure = lisse(0.5, 0.8, bruit(x * 1.5, y * 0.1, z * 1.5)) -- pluie et sel
				return nuance(c, 0.95 + 0.1 * bruit(x * 0.6, y * 0.4, z * 0.6) - 0.16 * coulure)
			end,
		})
		porte(bois, fer, 0, 5, rayon(5) - 0.15, 4, 7, plan.bois)
		for k = 0, 2 do
			baie(bois, 0, 12 + k * 12, rayon(12 + k * 12) - 0.1, 1.9, 2.8, nuance(blanc, 0.9))
		end
		-- galerie
		local h, noir = 49.5, { 58, 56, 60 }
		tourner(fer, 0, 0, {
			{ h - 0.6, 4.6 },
			{ h, 6 },
			{ h + 0.75, 6 },
			{ h + 0.8, 3 },
		}, noir, 24)
		local loin = U.loin()
		for k = 0, 11 do
			local a = k * pi / 6
			local x, z = sin(a), cos(a)
			if loin and k % 2 == 1 then
				continue
			end
			if k % 2 == 0 then
				poutre(fer, { x * 4, h - 2.6, z * 4 }, { x * 5.7, h - 0.1, z * 5.7 }, 0.4, 0.4, noir, { 0, 1, 0 })
			end
			tube(fer, { { x * 5.75, h + 0.7, z * 5.75 }, { x * 5.75, h + 3.4, z * 5.75 } }, 0.09, noir, 5, 1)
		end
		for _, y in { 2.1, 3.3 } do
			anneau(fer, 0, h + y, 0, 5.75, if y > 3 then 0.12 else 0.07, noir, "y", 24)
		end
		-- lanterne : soubassement, montants, coupole et girouette
		tourner(fer, 0, 0, { { h + 0.7, 3.3 }, { h + 1.7, 3.25 }, { h + 1.9, 3.4 }, { h + 2, 3 } }, accent, 20)
		for k = 0, 7 do
			local a = k * pi / 4
			local x, z = sin(a) * 3.1, cos(a) * 3.1
			tube(fer, { { x, h + 1.8, z }, { x, h + 5.9, z } }, 0.13, noir, 5, 1)
		end
		tourner(fer, 0, 0, {
			{ h + 5.7, 3.2 },
			{ h + 5.8, 3.9 },
			{ h + 6.15, 3.9 },
			{ h + 7.6, 2.5 },
			{ h + 8.9, 0.6 },
		}, accent, 20)
		boule(fer, 0, h + 9.3, 0, 0.6, 0.6, 0.6, noir, 8)
		tube(fer, { { 0, h + 9.4, 0 }, { 0, h + 12.4, 0 } }, 0.09, noir, 6, 1)
		poutre(fer, { -1.3, h + 11.4, 0 }, { 1.3, h + 11.4, 0 }, 0.12, 0.12, noir)
		boite(fer, 1.2, h + 11.4, 0, 0.7, 0.8, 0.08, accent, 0.02)
		return { mur, fer, bois }
	end)

	-- Corps de moulin : tour enduite, colombes de bois, porte, galerie. Les ailes et les vitres restent à part.
	ajouter("moulin", function(plan)
		local mur, bois, toit, fer = chose("Plaster"), chose("Wood"), chose("Slate"), chose("Metal")
		local c, b = plan.mur, plan.bois
		tourner(mur, 0, 0, { { -0.6, 8 }, { 1, 8 }, { 1.35, 7.8 }, { 1.4, 7 } }, calcaire(plan.pierre, 5), 24)
		local function rayon(y)
			return 7.3 - (y - 1.2) * 0.118
		end
		local pts = {}
		for k = 0, 9 do
			local y = 1.2 + k * 3.05
			table.insert(pts, { 0, y, 0, rayon(y), rayon(y) })
		end
		peau(mur, pts, {
			cotes = 32,
			pas = 1,
			bout = 0,
			couleur = function(_, _, x, y, z)
				local pluie = lisse(0.5, 0.8, bruit(x * 1.4, y * 0.12, z * 1.4))
				local pied = lisse(5, 1, y)
				return nuance(c, 0.92 + 0.14 * bruit(x * 0.7, y * 0.5, z * 0.7) - 0.13 * pluie - 0.16 * pied)
			end,
		})
		porte(bois, fer, 0, 4.2, rayon(4.2) - 0.15, 3.4, 6, b)
		for k = 0, 2 do
			local y = 9 + k * 7
			baie(bois, k * 2.2 + 0.5, y, rayon(y) - 0.1, 2, 2.7, b)
		end
		local loin = U.loin()
		for k = 0, 23 do -- galerie : planches rayonnantes
			local a = k * pi / 12
			local x, z = sin(a), cos(a)
			local r = rayon(11)
			if loin and k % 2 == 1 then
				continue
			end
			poutre(
				bois,
				{ x * (r - 0.2), 11, z * (r - 0.2) },
				{ x * 8.6, 11, z * 8.6 },
				if loin then 4.2 else 2.1,
				0.28,
				nuance(b, 1.02 + 0.1 * (k % 3))
			)
			if k % 2 == 0 then
				tube(bois, { { x * 8.35, 11, z * 8.35 }, { x * 8.35, 13.5, z * 8.35 } }, 0.13, b, 6, 1)
				poutre(
					bois,
					{ x * (rayon(8.6) - 0.1), 8.6, z * (rayon(8.6) - 0.1) },
					{ x * 8, 10.9, z * 8 },
					0.3,
					0.3,
					nuance(b, 0.8),
					{ 0, 1, 0 }
				)
			end
		end
		anneau(bois, 0, 13.5, 0, 8.35, 0.15, b, "y", 32)
		anneau(bois, 0, 12.4, 0, 8.35, 0.1, b, "y", 32)
		-- calotte de bardeaux et arbre des ailes
		tourner(bois, 0, 0, { { 28.2, 4.6 }, { 28.4, 5.2 }, { 29, 5.2 }, { 29.1, 4.4 } }, nuance(b, 0.85), 24)
		local rangs = {}
		for k = 0, 6 do
			local t = k / 6
			local r = 5.5 * (1 - t) ^ 0.8 + 0.12
			table.insert(rangs, { 0, 28.9 + 7.4 * t, 0, r, r })
			if k < 6 then
				table.insert(rangs, { 0, 28.98 + 7.4 * (t + 0.15), 0, r * 0.9, r * 0.9 })
			end
		end
		peau(toit, rangs, {
			cotes = 26,
			pas = 1,
			bout = 0,
			couleur = function(_, _, x, y, z)
				return nuance(plan.toit, 0.75 + 0.4 * bruit(x * 2.4, floor(y * 1.7), z * 2.4))
			end,
		})
		tube(bois, { { 0, 26, -3 }, { 0, 26, -8.2 } }, 0.62, veine(nuance(b, 0.8), 2), 12, 1)
		return { mur, bois, toit, fer }
	end)

	-- Tête de dragon des faîtages nordiques : long cou courbé vers +X.
	ajouter("faitage", function(plan)
		local m = chose("Wood")
		local c = veine(plan.couleur, 4)
		peau(m, {
			{ 0, 0, 0, 0.42, 0.5 },
			{ 0.7, 1.3, 0, 0.36, 0.44 },
			{ 1.7, 2.6, 0, 0.32, 0.38 },
			{ 2.9, 3.5, 0, 0.3, 0.36 },
			{ 3.8, 3.6, 0, 0.42, 0.46 },
			{ 4.6, 3.2, 0, 0.3, 0.3 },
			{ 5.2, 2.9, 0, 0.2, 0.18 },
		}, { couleur = c, cotes = 12, pas = 2, carre = 2.6 })
		tube(m, { { 3.9, 3.2, 0, 0.24 }, { 4.6, 2.6, 0, 0.18 }, { 5, 2.4, 0, 0.1 } }, 0.2, c, 8, 2)
		tube(m, { { 5, 2.65, 0, 0.09 }, { 5.6, 2.7, 0, 0.07 }, { 5.9, 3, 0, 0.03 } }, 0.08, { 156, 44, 36 }, 6, 2)
		for _, z in { -0.3, 0.3 } do
			tube(m, { { 3.6, 3.9, z, 0.14 }, { 3.1, 4.6, z * 1.6, 0.1 }, { 2.4, 4.9, z * 1.8, 0.03 } }, 0.1, c, 6, 2)
			boule(m, 4.05, 3.75, z * 1.15, 0.13, 0.13, 0.1, { 228, 190, 92 }, 8)
		end
		for k = 0, 4 do -- crête
			local x, y = 0.2 + k * 0.62, 0.9 + k * 0.72
			tube(m, { { x, y, 0, 0.16 }, { x - 0.55, y + 0.5, 0, 0.03 } }, 0.1, nuance(plan.couleur, 0.8), 5, 1)
		end
		return { m }
	end)

	-- Longue-vue de belvédère : pied de fonte, tube de laiton pointé vers -Z.
	ajouter("longuevue", function()
		local fonte, laiton, verre = chose("Metal"), chose("Metal", 0.25), chose("Glass", 0.3)
		local n, l = { 54, 62, 66 }, { 186, 146, 74 }
		tourner(fonte, 0, 0, {
			{ 0, 0.95 },
			{ 0.18, 0.95 },
			{ 0.3, 0.6 },
			{ 0.6, 0.32 },
			{ 2.7, 0.2 },
			{ 2.9, 0.34 },
			{ 3.1, 0.34 },
			{ 3.2, 0.2 },
			{ 3.6, 0.18 },
		}, n, 10)
		for _, x in { -0.62, 0.62 } do -- fourche
			tube(fonte, { { 0, 3.5, 0 }, { x, 3.7, 0 }, { x, 4.5, 0 } }, 0.12, n, 7, 2)
			boule(fonte, x, 4.5, 0, 0.2, 0.2, 0.2, n, 8)
		end
		local function au(t, r) -- point de l'axe, incliné vers le bas à l'avant
			return { 0, 4.55 - t * 0.12, -t, r }
		end
		tube(laiton, { au(-1.5, 0.3), au(0.4, 0.34), au(1.3, 0.38) }, 0.36, l, 12, 1)
		tube(laiton, { au(1.1, 0.46), au(1.9, 0.5) }, 0.48, nuance(l, 0.9), 12, 1)
		tube(laiton, { au(-1.9, 0.2), au(-1.4, 0.22) }, 0.2, { 44, 42, 44 }, 8, 1)
		for _, t in { -1.4, 0.2, 1.05 } do
			tube(laiton, { au(t, 0.42), au(t + 0.14, 0.42) }, 0.42, nuance(l, 1.2), 12, 1)
		end
		boule(verre, 0, 4.55 - 0.23, -1.92, 0.4, 0.4, 0.1, { 90, 130, 160 }, 8)
		return { fonte, laiton, verre }
	end)

	-- Panneau solaire : cadre d'aluminium, cellules, pieds.
	ajouter("solaire", function()
		local cadre, verre = chose("Metal", 0.1), chose("Glass", 0.35)
		local alu, nuit = { 186, 190, 194 }, { 28, 44, 86 }
		local function p(x, v, d) -- plan incliné : v de bas en haut
			return { x, 1 + v * 3.1 + d * 0.8, 1.9 - v * 3.8 + d * 0.6 }
		end
		local n = { 0, 0.8, 0.6 }
		for i = 0, 5 do
			for j = 0, 3 do
				local x, v = -2.5 + i, (j + 0.5) / 4
				poutre(
					verre,
					p(x, v - 0.115, 0.06),
					p(x, v + 0.115, 0.06),
					0.92,
					0.06,
					nuance(nuit, 0.94 + 0.05 * ((i + j) % 3)),
					n,
					0.03
				)
			end
		end
		poutre(cadre, p(0, 0, -0.03), p(0, 1, -0.03), 6.1, 0.1, { 214, 218, 222 }, n)
		for _, x in { -3.05, 3.05 } do
			poutre(cadre, p(x, -0.01, 0), p(x, 1.01, 0), 0.16, 0.34, alu, n)
		end
		for _, v in { 0, 1 } do
			poutre(cadre, p(-3.1, v, 0), p(3.1, v, 0), 0.16, 0.34, alu, n)
		end
		for _, x in { -2.2, 2.2 } do
			tube(cadre, { { x, 0, 1.5 }, { x, 1.2, 1.6 } }, 0.12, alu, 6, 1)
			tube(cadre, { { x, 0, -1.6 }, { x, 3.8, -1.6 } }, 0.12, alu, 6, 1)
			poutre(cadre, { x, 0.35, 1.5 }, { x, 2.6, -1.6 }, 0.12, 0.12, alu)
			boite(cadre, x, 0.05, 1.5, 0.8, 0.3, 0.8, { 150, 150, 146 })
			boite(cadre, x, 0.05, -1.6, 0.8, 0.3, 0.8, { 150, 150, 146 })
		end
		return { cadre, verre }
	end)

	return Chair
end
