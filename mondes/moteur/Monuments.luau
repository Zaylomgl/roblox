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
	local sculpture, mousse, facette = A.sculpture, A.mousse, A.facette
	local tourner, tube, anneau, veine = A.tourner, A.tube, A.anneau, A.veine
	local sin, cos, pi, abs, floor, sqrt, max = math.sin, math.cos, math.pi, math.abs, math.floor, math.sqrt, math.max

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

	-- Bloc taillé puis usé, posé sur sa base : long × haut × prof. Sculpté dans Blender : une poutre
	-- s'il est allongé, un bloc sinon ; étiré à la taille demandée.
	ajouter("pierre", function(plan)
		local g = plan.graine or 1
		local l, h, p = plan.long, plan.haut, plan.prof
		local c = calcaire(plan.couleur, g)
		local function couleur(x, y, z)
			return c(0, 0, x, y, z)
		end
		local F = Chair.pierres.FORMES
		if l > 2.6 * p then
			return { (sculpture(F["poutre" .. (g % 2 + 1)], "Limestone", couleur, { l / 12.5, h / 2, p / 2.6 })) }
		end
		local n = (g - 1) % 3 + 1
		local t = ({ { 2, 1.6, 2 }, { 2, 1.5, 1.8 }, { 2.2, 1.7, 1.9 } })[n]
		return { (sculpture(F["bloc" .. n], "Limestone", couleur, { l / t[1], h / t[2], p / t[3] })) }
	end)

	-- Statues sculptées dans Blender, regard vers -Z : « lion » gardien (6,4 de haut), tête de
	-- « serpent » à plumes (4,6), visage « geant » (13). `mousse` : couleur de ce qui pousse dessus.
	ajouter("statue", function(plan)
		local g = plan.graine or 1
		local c = calcaire(plan.couleur, g)
		local m = sculpture(Chair.statues[plan.sorte], "Limestone", function(x, y, z)
			return c(0, 0, x, y, z)
		end, { if plan.miroir then -1 else 1, 1, 1 })
		if plan.miroir then -- dans un miroir, les faces tournent à l'envers
			for k = 2, #m.t, 3 do
				m.t[k], m.t[k + 1] = m.t[k + 1], m.t[k]
			end
		end
		if plan.mousse then
			mousse(m, plan.mousse, 0.75)
		end
		return { m }
	end)

	--[[
		Toit japonais à quatre pans : pans creusés, coins relevés, rangs de tuiles rondes, arêtes et
		leurs tuiles de bout, chevrons sous le bord. long (X) × prof (Z) au bord, `haut` au faîte ;
		y = 0 sous le bord. Un toit carré finit en pointe, un toit long garde un faîte droit.
	]]
	ajouter("toitjaponais", function(plan)
		local tuiles, bois = chose("Slate"), chose("Wood")
		local loin = U.loin()
		local c, sombre = plan.couleur, nuance(plan.couleur, 0.7)
		local bord = plan.prof / 2
		local plat = plan.long / 2 - bord -- demi-longueur du faîte
		-- point d'un pan : u de -1 à 1 le long du bord, v de 0 (bord) à 1 (faîte), e : épaisseur
		local function point(cote, u, v, e)
			local grand = cote % 2 == 0 -- pans avant et arrière, le long de X
			local r = bord * (1 - v)
			local le_long = u * (if grand then plat + r else r)
			local leve = plan.haut * 0.3 * abs(u) ^ 4 * (1 - v) ^ 3
			local y = plan.haut * (0.62 * v + 0.38 * v * v) + leve + (e or 0)
			local devant = if grand then r else plat + r
			local s = if cote < 2 then -1 else 1
			if grand then
				return -s * le_long, y, s * devant
			end
			return s * devant, y, s * le_long
		end
		local N, K = if loin then 6 else 12, if loin then 3 else 7
		for cote = 0, 3 do
			for dessous = 0, 2 do -- les tuiles, puis le dessous du débord et le dos de ses planches
				local m = if dessous == 0 then tuiles else bois
				local monte = if dessous == 0 then 0.45 elseif dessous == 1 then 0 else 0.3
				local S = {}
				for i = 0, N do
					S[i] = {}
					for k = 0, K do
						local v = k / K * (if dessous == 0 then 1 else 0.45)
						local x, y, z = point(cote, i / N * 2 - 1, v, monte)
						local teinte = if dessous == 0
							then nuance(c, 0.66 + 0.3 * bruit(x * 0.8, y * 2, z * 0.8) + 0.14 * v)
							else nuance(plan.bois, 0.72)
						S[i][k] = U.sommet(m, x, y, z, teinte)
					end
				end
				for i = 1, N do
					for k = 1, K do
						local a, b, d, e = S[i - 1][k - 1], S[i][k - 1], S[i][k], S[i - 1][k]
						if dessous ~= 1 then
							b, e = e, b
						end
						U.triangle(m, a, b, d)
						U.triangle(m, a, d, e)
					end
				end
			end
			-- bord épais
			local rive = {}
			for i = 0, N do
				local x, y, z = point(cote, i / N * 2 - 1, 0, 0.22)
				table.insert(rive, { x, y, z })
			end
			tube(tuiles, rive, 0.27, sombre, 6, 1)
			if not loin then
				local demi = if cote % 2 == 0 then plat + bord else bord
				local rangs = floor(demi / plan.pas)
				for k = -rangs, rangs do -- rangs de tuiles rondes, du bord jusqu'à l'arête ou au faîte
					local x0 = k * plan.pas
					local libre = if cote % 2 == 0 then plat else 0
					local fin = math.min(0.985, (demi - abs(x0)) / math.max(0.01, demi - libre))
					if fin > 0.06 then
						local teinte = nuance(c, 0.86 + 0.2 * bruit(k * 0.7, cote * 3, 1))
						local avant
						for q = 0, 3 do -- un dos d'âne : bien moins de facettes qu'un tube, même effet
							local v = fin * q / 3
							local demi_ici = libre + bord * (1 - v)
							local rang = {}
							for n = 0, 2 do
								local u = math.clamp((x0 + (n - 1) * 0.2) / demi_ici, -1, 1)
								local x, y, z = point(cote, u, v, if n == 1 then 0.74 else 0.42)
								rang[n] = U.sommet(tuiles, x, y, z, if n == 1 then teinte else sombre)
							end
							for n = 0, if avant then 1 else -1 do
								U.triangle(tuiles, avant[n], rang[n + 1], avant[n + 1])
								U.triangle(tuiles, avant[n], rang[n], rang[n + 1])
							end
							avant = rang
						end
						-- disque au bout du rang
						local x, y, z = point(cote, x0 / (libre + bord), 0, 0.42)
						if U.finesse() >= 1 then
							boule(tuiles, x, y, z, 0.24, 0.24, 0.24, sombre, 5)
						end
					end
				end
			end
			if not loin then -- chevrons : ce qu'on voit en levant la tête sous le débord
				local nb = floor((if cote % 2 == 0 then plat + bord else bord) / (plan.pas * 1.6))
				for k = -nb, nb do
					local u = k / (nb + 0.6)
					local x1, y1, z1 = point(cote, u, 0.03, -0.1)
					local x2, y2, z2 = point(cote, u, 0.4, -0.1)
					poutre(bois, { x1, y1, z1 }, { x2, y2, z2 }, 0.34, 0.34, plan.bois)
				end
			end
			-- arête, qui se redresse au coin ; sa tuile de bout
			local arete = {}
			for q = 0, 5 do
				local x, y, z = point(cote, 1, q / 5, 0.66)
				table.insert(arete, { x, y, z, if q == 0 then 0.42 else 0.34 })
			end
			tube(tuiles, arete, 0.34, sombre, 7, 1)
			local p, q = arete[1], arete[2]
			local dx, dz = p[1] - q[1], p[3] - q[3]
			local l = math.sqrt(dx * dx + dz * dz)
			dx, dz = dx / l, dz / l
			tube(tuiles, {
				{ p[1], p[2], p[3], 0.42 },
				{ p[1] + dx * 0.9, p[2] + 0.55, p[3] + dz * 0.9, 0.3 },
				{ p[1] + dx * 1.45, p[2] + 1.35, p[3] + dz * 1.45, 0.1 },
			}, 0.3, sombre, 7, 1)
		end
		boite(bois, 0, 0, 0, plan.long * 0.76, 0.9, plan.prof * 0.76, nuance(plan.bois, 0.85), 0.05) -- plafond
		local h = plan.haut + 0.75
		if plat > 0.5 then -- faîte et ses deux tuiles cornues
			tube(tuiles, { { -plat - 0.4, h, 0 }, { 0, h - 0.1, 0 }, { plat + 0.4, h, 0 } }, 0.55, sombre, 8, 1)
			for _, x in { -1, 1 } do
				tube(tuiles, {
					{ x * (plat + 0.2), h, 0, 0.6 },
					{ x * (plat + 0.7), h + 0.9, 0, 0.42 },
					{ x * (plat + 0.3), h + 1.7, 0, 0.12 },
				}, 0.4, sombre, 7, 1)
			end
		end
		return { tuiles, bois }
	end)

	--[[
		Toit à quatre pans en longs bardeaux, pointe au milieu. demi : du centre au bord ; bas, haut : hauteurs
		du bord et de la pointe. `chaque(cote, ici)` dessine ce qui va avec chaque côté.
	]]
	local function pavillon(bois, toit, plan, demi, bas, chaque)
		local monte, loin = plan.haut - bas, U.loin()
		local alea = A.hasard(5)
		local long = math.sqrt(demi * demi + monte * monte)
		local ny, nz = demi / long, monte / long -- normale d'un pan
		for cote = 0, 3 do
			local ca, sa = ({ 1, 0, -1, 0 })[cote + 1], ({ 0, 1, 0, -1 })[cote + 1]
			local function ici(x, y, z) -- repère du pan : x le long du bord, z vers le dehors
				return { x * ca + z * sa, y, -x * sa + z * ca }
			end
			if chaque then
				chaque(cote, ici)
			end
			-- arêtier et chevrons
			tube(
				bois,
				{ ici(demi, bas + 0.55, demi), ici(0, plan.haut + 0.45, 0) },
				0.32,
				nuance(plan.bois, 0.85),
				8,
				2
			)
			local rangs = if loin then 3 else 6
			for k = -1, 1 do
				local z = demi * (1 - abs(k) * 0.34)
				local x = k * demi * 0.34
				poutre(bois, ici(x, bas, demi), ici(x, bas + monte * z / demi - 0.3, demi - z), 0.36, 0.36, plan.bois)
			end
			for rang = 0, rangs - 1 do
				local t0, t1 = rang / rangs - 0.03, (rang + 1) / rangs + 0.05
				local large = demi * (1 - t0) -- demi-largeur au bas du rang
				local nb = math.max(1, floor(large * 2 / (if loin then 3.2 else plan.planche or 1.5) + 0.5))
				local pas = large * 2 / nb
				for k = 0, nb - 1 do
					local x = -large + (k + 0.5) * pas
					local bout = math.min(t1, 1 - (abs(x) - pas * 0.5) / demi) -- s'arrête à l'arêtier
					local saut = if loin then 0 else alea(-0.02, 0.02)
					local a, b = t0 + saut, bout
					if b - a > 0.03 then
						local e = 0.1 + 0.05 * (k % 2)
						poutre(
							toit,
							ici(x, bas + 0.35 + monte * a + 0.2 * ny, demi * (1 - a) + 0.2 * nz),
							ici(x, bas + 0.3 + monte * b, demi * (1 - b)),
							pas * 1.04,
							0.2 + e,
							nuance(plan.toit, alea(0.74, 1.12)),
							{ nz * sa, ny, nz * ca },
							0.04
						)
					end
				end
			end
		end
	end

	-- Abri de rondins : quatre poteaux à jambes de force, toit à quatre pans en longs bardeaux de bois.
	-- demi : du centre au bord du toit ; bas, haut : hauteurs du bord et de la pointe.
	ajouter("abri", function(plan)
		local bois, toit = chose("Wood"), chose("Wood")
		local demi, bas = plan.demi, plan.bas
		local p, loin = demi * 0.81, U.loin()
		pavillon(bois, toit, plan, demi, bas, function(cote, ici)
			tube(
				bois,
				{ ici(p, -0.6, p), ici(p, bas * 0.5, p), ici(p, bas + 0.5, p) },
				0.62,
				veine(plan.bois, cote),
				11,
				4
			)
			local tasse = ici(p, 0.1, p)
			if not loin then -- pierre au pied du poteau
				A.bloc(chose("Slate"), tasse[1], 0.1, tasse[3], 1.1, { 118, 114, 108 }, cote + 3, 0.6, 1)
			end
			-- sablière, qui dépasse aux coins comme deux rondins croisés
			local h = bas + 0.35 + (cote % 2) * 0.35
			tube(bois, { ici(-p - 1.2, h, p), ici(p + 1.2, h, p) }, 0.42, veine(plan.bois, cote + 4), 9, 3)
			for _, d in { -1, 1 } do
				tube(bois, { ici(d * p, bas - 3.2, p), ici(d * (p - 3), h, p) }, 0.26, plan.bois, 7, 1)
			end
		end)
		tube(
			bois,
			{ { 0, plan.haut - 1.4, 0, 0.4 }, { 0, plan.haut + 1, 0, 0.46 }, { 0, plan.haut + 2.2, 0, 0.12 } },
			0.42,
			nuance(plan.bois, 0.85),
			9,
			2
		)
		return { bois, toit }
	end)

	-- Kiosque du belvédère : charpente ouverte de 12 × 8, dessus des sablières à 8. Le toit vient de `couverture`.
	ajouter("kiosque", function(plan)
		local bois, dur, loin = chose("Wood"), chose("Slate"), U.loin()
		local c = plan.bois
		for _, x in { -6, 6 } do
			for _, z in { -4, 4 } do
				local dx, dz = if x < 0 then 1 else -1, if z < 0 then 1 else -1
				boite(dur, x, 0.35, z, 1.3, 0.7, 1.3, nuance(plan.pierre, 0.96), 0.12) -- dé de pierre
				boite(dur, x, 0.76, z, 1.05, 0.14, 1.05, nuance(plan.pierre, 1.1), 0.05)
				poutre(bois, { x, 0.8, z }, { x, 7.6, z }, 0.62, 0.62, veine(c, x + z), nil, 0.1)
				if not loin then -- chapiteau
					boite(bois, x, 7, z, 0.95, 0.24, 0.95, nuance(c, 1.12), 0.06)
				end
				-- aisseliers courbes, vers l'intérieur des deux côtés
				tube(
					bois,
					{ { x, 5, z }, { x + dx * 0.5, 6.3, z }, { x + dx * 2.1, 7.3, z } },
					0.2,
					nuance(c, 0.92),
					7,
					3
				)
				tube(
					bois,
					{ { x, 5, z }, { x, 6.3, z + dz * 0.5 }, { x, 7.3, z + dz * 2 } },
					0.2,
					nuance(c, 0.92),
					7,
					3
				)
			end
			poutre(bois, { x, 7.75, -4.7 }, { x, 7.75, 4.7 }, 0.5, 0.6, veine(nuance(c, 1.05), x), nil, 0.08)
			-- pignon : poinçon, deux arbalétriers et des rayons en éventail
			poutre(bois, { x, 8, 0 }, { x, 11.1, 0 }, 0.34, 0.34, c, nil, 0.05)
			for _, d in { -1, 1 } do
				poutre(bois, { x, 8.05, d * 4.2 }, { x, 11.2, 0 }, 0.34, 0.36, c, nil, 0.05)
				for k = 1, 3 do
					local a = k * 0.4
					local l = 1 / (cos(a) / 4.1 + sin(a) / 3.1) - 0.1 -- jusqu'à l'arbalétrier
					poutre(
						bois,
						{ x, 8.05, 0 },
						{ x, 8.05 + sin(a) * l, d * cos(a) * l },
						0.16,
						0.16,
						nuance(c, 1.15),
						nil,
						0.03
					)
				end
			end
		end
		for _, z in { -4, 4 } do
			poutre(bois, { -6.7, 7.35, z }, { 6.7, 7.35, z }, 0.5, 0.6, veine(nuance(c, 1.05), z), nil, 0.08)
			if not loin then -- frise ajourée sous la sablière
				poutre(bois, { -5.6, 6.35, z }, { 5.6, 6.35, z }, 0.14, 0.16, nuance(c, 1.12), nil, 0.03)
				for k = -10, 10 do
					poutre(bois, { k * 0.52, 6.35, z }, { k * 0.52, 7.1, z }, 0.1, 0.1, nuance(c, 1.18), nil, 0.02)
				end
			end
		end
		-- la lanterne pendue au milieu
		poutre(bois, { -6, 8, 0 }, { 6, 8, 0 }, 0.36, 0.4, nuance(c, 0.95), nil, 0.06)
		A.chaine(bois, function(t)
			return 0, 7.9 - 1.1 * t, 0
		end, 1.1, 0.035, { 60, 58, 60 })
		A.tourner(bois, 0, 0, {
			{ 5.7, 0.08 },
			{ 5.78, 0.42 },
			{ 5.9, 0.34 },
			{ 6.6, 0.38 },
			{ 6.68, 0.5 },
			{ 6.95, 0.08 },
		}, function(_, _, _, y)
			return if y > 5.85 and y < 6.65 then { 255, 218, 140 } else { 58, 54, 54 }
		end, 8, 1)
		return { bois, dur }
	end)

	-- Écaille de bois ou d'ardoise : haut (deux points), bas arrondi, tranche épaisse. ici(x, t, e) place
	-- un point : x le long du rang, t vers le bas, e au-dessus du toit.
	local function ecaille(m, c, ici, x, large, t0, t1, n, e)
		local d, creux = large / 2, (t1 - t0) * 0.28
		local a, b = ici(x - d, t0, 0.03), ici(x + d, t0, 0.03)
		local g, h = ici(x - d, t1 - creux, e), ici(x + d, t1 - creux, e)
		local g2, h2 = ici(x - d * 0.45, t1, e), ici(x + d * 0.45, t1, e)
		facette(m, c, n[1], n[2], n[3], a, b, h, h2, g2, g)
		if not U.loin() and U.finesse() >= 1 then -- tranche du bas : c'est elle qui prend l'ombre
			local bas = ici(x, t1 + 1, 0)
			local haut = ici(x, t1, 0)
			local vx, vy, vz = bas[1] - haut[1], bas[2] - haut[2], bas[3] - haut[3]
			local sombre = nuance(c, 0.62)
			facette(m, sombre, vx, vy, vz, g2, h2, ici(x + d * 0.45, t1, 0), ici(x - d * 0.45, t1, 0))
		end
	end

	--[[
		Toit à deux pans couvert d'écailles, mêmes mesures que `Details.toit` : faîte le long de X,
		long × prof au sol, `haut` au faîte, `debord` autour. Rives, faîtière et chevrons de bois.
	]]
	ajouter("ecailles", function(plan)
		local tuiles, bois = chose(plan.matiere or "Slate"), chose("Wood")
		local h, demi, d = plan.haut, plan.prof / 2, plan.debord
		local pente = math.sqrt(h * h + demi * demi)
		local cy, cz = h / pente, demi / pente -- le long d'un pan, vers le bas : (0, -cy, cz)
		local long, large = pente + d, plan.long + d * 2
		local loin, fin = U.loin(), U.finesse()
		local c, alea = plan.couleur, A.hasard(7)
		for _, s in { -1, 1 } do
			local n = { 0, cz, s * cy }
			local function ici(x, t, e)
				local q = e + 0.34 -- la planche pose sur le haut des murs
				return { x, h - t * cy + q * cz, s * (t * cz + q * cy) }
			end
			poutre(tuiles, ici(0, 0, -0.16), ici(0, long, -0.16), large, 0.32, nuance(c, 0.6), n, 0.02)
			local rangs = math.max(2, floor(long / (if loin then 2.6 elseif fin >= 1 then 0.95 else 1.5) + 0.5))
			local nb = math.max(2, floor(large / (if loin then 60 elseif fin >= 1 then 1.05 else 1.9) + 0.5))
			local pas, haut = large / nb, long / rangs
			for r = rangs - 1, 0, -1 do
				local decale = if r % 2 == 1 and nb > 2 then 0.5 else 0
				for k = 0, nb - (if decale > 0 then 0 else 1) do
					local g = math.max(-large / 2, -large / 2 + (k - decale) * pas)
					local f = math.min(large / 2, -large / 2 + (k + 1 - decale) * pas)
					ecaille(
						tuiles,
						nuance(c, alea(0.74, 1.14)),
						ici,
						(g + f) / 2,
						(f - g) * 0.97,
						r * haut,
						math.min(long + 0.12, (r + 1) * haut + 0.12),
						n,
						0.3
					)
				end
			end
			for _, x in { -1, 1 } do -- planches de rive
				poutre(bois, ici(x * large / 2, 0, -0.1), ici(x * large / 2, long, -0.1), 0.34, 0.95, plan.bois, n)
			end
			if not loin then
				local nc = floor(plan.long / 3)
				for k = 0, nc do -- chevrons, vus d'en dessous
					local x = (k / nc - 0.5) * (plan.long - 0.6)
					poutre(bois, ici(x, 0.3, -0.5), ici(x, long - 0.3, -0.5), 0.34, 0.36, nuance(plan.bois, 0.9), n)
				end
			end
		end
		tube(tuiles, { { -large / 2, h + 0.62, 0 }, { large / 2, h + 0.62, 0 } }, 0.38, nuance(c, 0.72), 8, 2)
		return { tuiles, bois }
	end)

	-- Nappe lisse de (nt + 1) × (nx + 1) points ; f(i, j) renvoie un point et sa couleur.
	-- Elle regarde du côté de `n`.
	local function nappe(m, nt, nx, n, f)
		local pts, s = {}, {}
		for j = 0, nt do
			for i = 0, nx do
				local p, c = f(i, j)
				table.insert(pts, p)
				table.insert(s, U.sommet(m, p[1], p[2], p[3], c))
			end
		end
		local function sens(a, b, c)
			local p, q, r = pts[a], pts[b], pts[c]
			local ux, uy, uz = q[1] - p[1], q[2] - p[2], q[3] - p[3]
			local vx, vy, vz = r[1] - p[1], r[2] - p[2], r[3] - p[3]
			return (uy * vz - uz * vy) * n[1] + (uz * vx - ux * vz) * n[2] + (ux * vy - uy * vx) * n[3]
		end
		local milieu = floor(nt / 2) * (nx + 1) + floor(nx / 2) + 1
		local droit = sens(milieu, milieu + 1, milieu + nx + 2) > 0
		for j = 0, nt - 1 do
			for i = 1, nx do
				local a, b = j * (nx + 1) + i, (j + 1) * (nx + 1) + i
				if droit then
					U.triangle(m, s[a], s[a + 1], s[b + 1])
					U.triangle(m, s[a], s[b + 1], s[b])
				else
					U.triangle(m, s[a], s[b + 1], s[a + 1])
					U.triangle(m, s[a], s[b], s[b + 1])
				end
			end
		end
	end

	local COUVERTURE = {}

	-- Tuiles creuses en terre cuite : une bosse, une gouttière, chaque rang coiffe le suivant.
	function COUVERTURE.tuile(m, plan, ici, n, large, long, alea)
		local loin, fin = U.loin(), if plan.pans == 1 then 1 else U.finesse()
		local seul = if plan.pans == 1 then 2.4 else 1 -- petit pan : ses rangs se voient encore de loin
		local rangs = math.max(2, floor(long / (if loin then 3 / seul ^ 1.5 elseif fin >= 1 then 1.7 else 2.3) + 0.5))
		local nb = math.max(
			2,
			floor(large / (if loin then 5 / seul ^ 2.3 elseif fin >= 1 then 1.8 / seul ^ 0.3 else 2.6) + 0.5)
		)
		local pas, haut = large / nb, long / rangs
		local PROFIL = if loin
			then { { 0, 0.1 }, { 1, 0.1 } }
			elseif fin >= 1 then { { 0, 0 }, { 0.18, 0.21 }, { 0.48, 0.34 }, { 0.78, 0.21 }, { 1, 0 } }
			else { { 0, 0 }, { 0.47, 0.34 }, { 1, 0 } }
		for r = 0, rangs - 1 do
			for k = 0, nb - 1 do
				local teinte = nuance(plan.couleur, alea(0.8, 1.16))
				if not plan.vieux or loin or alea() > 0.08 then
					local x0, t0, t1 = -large / 2 + k * pas, r * haut, (r + 1) * haut + 0.1
					local glisse = if plan.vieux then alea(-0.1, 0.16) else 0
					-- sommets partagés : l'arrondi se lit dans la lumière, sans facette de plus
					local pts, tranche = {}, {}
					for q, v in PROFIL do
						local x, c = x0 + v[1] * pas, nuance(teinte, 0.72 + 0.9 * v[2])
						local h, b = ici(x, t0, 0.02 + v[2]), ici(x, t1 + glisse, 0.16 + v[2])
						pts[q] = { U.sommet(m, h[1], h[2], h[3], c), U.sommet(m, b[1], b[2], b[3], c), h, b }
						if q < #PROFIL then
							table.insert(tranche, if v[2] > 0 then b else ici(x, t1 + glisse, 0.05))
						end
					end
					local h1, h2, b1 = pts[1][3], pts[2][3], pts[1][4]
					local ux, uy, uz = h2[1] - h1[1], h2[2] - h1[2], h2[3] - h1[3]
					local vx, vy, vz = b1[1] - h1[1], b1[2] - h1[2], b1[3] - h1[3]
					local droit = (uy * vz - uz * vy) * n[1] + (uz * vx - ux * vz) * n[2] + (ux * vy - uy * vx) * n[3]
						> 0
					for q = 1, #PROFIL - 1 do
						local a, b = pts[q], pts[q + 1]
						if droit then
							U.triangle(m, a[1], b[1], b[2])
							U.triangle(m, a[1], b[2], a[2])
						else
							U.triangle(m, a[1], b[2], b[1])
							U.triangle(m, a[1], a[2], b[2])
						end
					end
					if not loin and fin >= 1 then -- bout de la tuile, en croissant : l'ombre sous chaque rang
						local o, d = ici(0, 0, 0), ici(0, 1, 0)
						facette(
							m,
							nuance(plan.couleur, 0.5),
							d[1] - o[1],
							d[2] - o[2],
							d[3] - o[3],
							table.unpack(tranche)
						)
					end
				end
			end
		end
		return 0.34
	end

	-- Planches dans le sens de la pente, bouts inégaux, une sur deux posée par-dessus.
	function COUVERTURE.planche(m, plan, ici, n, large, long, alea)
		local loin, fin = U.loin(), if plan.pans == 1 then 1 else U.finesse()
		local seul = if plan.pans == 1 then 2.4 else 1 -- petit pan : ses rangs se voient encore de loin
		local nb = math.max(3, floor(large / (if loin then 4 / seul ^ 1.6 elseif fin >= 1 then 1.35 else 2.1) + 0.5))
		local pas = large / nb
		for k = 0, nb - 1 do
			local x = -large / 2 + (k + 0.5) * pas
			local e = if k % 2 == 0 then 0.1 else 0.24
			local fin_ = long + alea(-0.3, 0.22)
			if not plan.vieux or loin or alea() > 0.1 then
				poutre(
					m,
					ici(x, 0, e),
					ici(x + (if plan.vieux then alea(-0.2, 0.2) else 0), fin_, e),
					pas * (if k % 2 == 0 then 1.02 else 1.16),
					0.2,
					nuance(plan.couleur, alea(0.74, 1.14)),
					n,
					0.04
				)
			end
		end
		if not loin then -- deux lattes clouées en travers
			for _, t in { 0.3, 0.74 } do
				poutre(m, ici(-large / 2, long * t, 0.4), ici(large / 2, long * t, 0.4), 0.34, 0.14, plan.bois, n, 0.03)
			end
		end
		return 0.36
	end

	-- Chaume : épais, arrondi au bord, strié de paille ; faîtage festonné tenu par des baguettes.
	function COUVERTURE.chaume(m, plan, ici, n, large, long, alea, bois)
		local loin = U.loin()
		local paille, g, ep = plan.couleur, alea(0, 50), plan.epais or 1
		local seul = plan.pans == 1
		-- au faîte, les deux pans se rejoignent sans laisser de fente
		local function haut(e)
			local o, d = ici(0, 0, e), ici(0, 1, e)
			return if seul then 0 else -abs(o[3]) / abs(d[3] - o[3])
		end
		local function bord(x) -- côtés arrondis
			return 1 - 0.5 * lisse(large / 2 - 0.8, large / 2, abs(x)) ^ 2
		end
		local nx = if loin then (if seul then 24 else 14) else math.clamp(floor(large * 1.5 * U.finesse()), 10, 44)
		local PROFIL = if loin
			then { { 0, 1.15 }, { long - 0.2, 1 }, { long, 0 } }
			else {
				{ 0, 1.2 },
				{ long * 0.25, 1.14 },
				{ long * 0.5, 1.1 },
				{ long * 0.75, 1.08 },
				{ long - 0.5, 1.04 },
				{ long - 0.08, 0.86 },
				{ long + 0.1, 0.5 },
				{ long + 0.02, 0.18 },
				{ long - 0.25, 0 },
			}
		nappe(m, #PROFIL - 1, nx, n, function(i, j)
			local u = i / nx * 2 - 1
			local p = PROFIL[j + 1]
			local x = u * large / 2
			local meche = bruit(x * 2.3 + g, p[1] * 0.35, g)
			local e = p[2] * ep * bord(x) * (0.94 + 0.12 * meche)
			local t = (if j == 0 then haut(e) else p[1])
				+ (if j > #PROFIL - 5 then (bruit(x * 1.7, g, 3) - 0.5) * 0.35 else 0)
			local ombre = if p[2] < 0.6 then 0.55 else 0.84
			return ici(x, t, e),
				nuance(paille, ombre + 0.3 * bruit(x * 5 + g, p[1] * 0.6, 1) + 0.08 * sin(p[1] * 4.2 + meche * 3))
		end)
		-- les deux bouts, sous l'arrondi
		for _, x in { -1, 1 } do
			local face = {}
			for _, p in PROFIL do
				local e = p[2] * ep * 0.5
				table.insert(face, ici(x * large / 2, if p[1] == 0 then haut(e) else p[1], e))
			end
			for k = 1, #face - 1 do
				local a, b = face[k], face[k + 1]
				facette(m, nuance(paille, 0.6), x, 0, 0, a, b, ici(x * large / 2, PROFIL[k][1], -0.1))
				facette(
					m,
					nuance(paille, 0.6),
					x,
					0,
					0,
					b,
					ici(x * large / 2, PROFIL[k][1], -0.1),
					ici(x * large / 2, PROFIL[k + 1][1], -0.1)
				)
			end
		end
		if not loin then
			local festons = math.max(3, floor(large / 2.4))
			nappe(m, 2, festons * 4, n, function(i, j)
				local u = i / (festons * 4)
				local bas = (1.5 + 0.5 * abs(sin(u * festons * pi))) * ep
				local x = (u - 0.5) * (large + 0.16)
				local e = (if j == 2 then 0.9 else 1.42 - j * 0.04) * ep * bord(x)
				return ici(x, if j == 0 then haut(e) else bas, e),
					nuance(paille, (if j == 2 then 0.5 else 0.98) + 0.2 * bruit(u * 60, j, g))
			end)
			for _, t in { 0.5 * ep, 1.25 * ep } do
				tube(
					bois,
					{ ici(0.5 - large / 2, t, 1.4 * ep), ici(large / 2 - 0.5, t, 1.4 * ep) },
					0.07,
					nuance(plan.bois, 1.1),
					5,
					4
				)
			end
		end
		return 1.3
	end

	-- Bardeaux : les écailles, plus larges et droites.
	function COUVERTURE.ardoise(m, plan, ici, n, large, long, alea)
		local loin, fin = U.loin(), if plan.pans == 1 then 1 else U.finesse()
		local seul = if plan.pans == 1 then 2.4 else 1 -- petit pan : ses rangs se voient encore de loin
		local rangs = math.max(2, floor(long / (if loin then 2.6 / seul elseif fin >= 1 then 1.35 else 2) + 0.5))
		local nb = math.max(
			2,
			floor(
				large
						/ (if loin
							then (if plan.pans == 1 then 1.7 else 60)
							elseif fin >= 1 then 1.55 / seul ^ 0.75
							else 2.5)
					+ 0.5
			)
		)
		local pas, haut = large / nb, long / rangs
		for r = rangs - 1, 0, -1 do
			local decale = if r % 2 == 1 and nb > 2 then 0.5 else 0
			for k = 0, nb - (if decale > 0 then 0 else 1) do
				local g = math.max(-large / 2, -large / 2 + (k - decale) * pas)
				local f = math.min(large / 2, -large / 2 + (k + 1 - decale) * pas)
				if not plan.vieux or loin or alea() > 0.08 then
					ecaille(
						m,
						nuance(plan.couleur, alea(0.76, 1.14)),
						ici,
						(g + f) / 2,
						(f - g) * 0.97,
						r * haut,
						math.min(long + 0.12, (r + 1) * haut + 0.12),
						n,
						0.28
					)
				end
			end
		end
		return 0.3
	end

	--[[
		Couverture d'une maison : tuile, ardoise, planche ou chaume (`style`). Faîte le long de X, long × prof au sol,
		`haut` au faîte, `debord` autour. pans = 1 : un seul pan, qui descend vers -Z depuis l'origine (auvent, appentis).
		vieux : tuiles tombées ; neige : couche de neige arrondie sur le haut du toit.
	]]
	ajouter("couverture", function(plan)
		local pose = COUVERTURE[plan.style] or COUVERTURE.ardoise
		local dessus = chose(plan.matiere or "Slate")
		local bois, blanc = chose("Wood"), chose("Limestone")
		local seul = plan.pans == 1
		local h, demi, d = plan.haut, if seul then plan.prof else plan.prof / 2, plan.debord or 0
		local pente = math.sqrt(h * h + demi * demi)
		local cy, cz = h / pente, demi / pente
		local long, large = pente + d, plan.long + d * 2
		local loin = U.loin()
		local alea = A.hasard(plan.graine or 5)
		local sommet = 0.3
		for _, s in if seul then { -1 } else { -1, 1 } do
			local n = { 0, cz, s * cy }
			local base = if seul then 0 else h
			local function ici(x, t, e)
				local q = e + 0.2
				return { x, base - t * cy + q * cz, s * (t * cz + q * cy) }
			end
			poutre(dessus, ici(0, 0, -0.1), ici(0, long - 0.1, -0.1), large - 0.1, 0.2, nuance(plan.bois, 0.7), n, 0.02)
			sommet = pose(dessus, plan, ici, n, large, long, alea, bois)
			if plan.style ~= "chaume" then
				for _, x in { -1, 1 } do -- planches de rive
					poutre(bois, ici(x * large / 2, 0, 0), ici(x * large / 2, long, 0), 0.3, 0.8, plan.bois, n)
				end
			end
			if not loin and not seul then
				local nc = math.max(2, floor(plan.long / 3.4))
				for k = 0, nc do -- bouts de chevrons, sous le débord
					local x = (k / nc - 0.5) * (plan.long - 0.6)
					tube(
						bois,
						{ ici(x, long - d - 0.6, -0.36), ici(x, long - 0.35, -0.36) },
						0.22,
						nuance(plan.bois, 0.9),
						4,
						1
					)
				end
			end
			if plan.neige then
				local nx, nt = if loin then 4 else math.clamp(floor(large * 0.9), 8, 26), if loin then 2 else 6
				local g = alea(0, 90)
				nappe(blanc, nt, nx, n, function(i, j)
					local x = (i / nx - 0.5) * (large - 0.1)
					local bas = long * (0.62 + 0.42 * bruit(x * 0.42 + g, g, 2))
					local v = j / nt
					local e = (sommet + 0.42) * (1 - v ^ 9) + 0.08 * bruit(x, v * 5, g)
					e *= 1 - 0.6 * lisse(0.93, 1, abs(i / nx * 2 - 1))
					return ici(x, bas * v, e), nuance({ 236, 241, 250 }, 0.94 + 0.06 * v)
				end)
			end
		end
		if not seul and plan.style ~= "chaume" then -- faîtière
			local pts, nb = {}, if loin then 1 else math.max(2, floor(large / 1.9))
			local y = h + sommet + 0.18
			for k = 0, nb - 1 do
				local a, b = -large / 2 + k * large / nb, -large / 2 + (k + 1) * large / nb
				pts = { { a, y, 0, 0.42 }, { b + 0.06, y, 0, 0.36 } }
				tube(dessus, pts, 0.42, nuance(plan.couleur, alea(0.7, 0.9)), if loin then 5 else 8, 1)
			end
		end
		return { dessus, bois, blanc }
	end)

	-- Flèche de clocher : jupe carrée qui se resserre en huit pans, rangs d'écailles, boule et croix dorées.
	-- `rond` : toit d'abside, rond du bas en haut, avec un simple épi au sommet.
	ajouter("fleche", function(plan)
		local tuiles, dore = chose(plan.matiere or "Slate"), chose("Metal", 0.2)
		local H, R = plan.haut, plan.rayon
		local loin, fin = U.loin(), U.finesse()
		local c, alea = plan.couleur, A.hasard(11)
		local function rayon(t) -- jupe évasée, puis flèche presque droite
			return if t < 0.26
				then R * (0.42 + 0.58 * (1 - t / 0.26) ^ 1.8)
				else R * 0.42 * (1 - (t - 0.26) / 0.74) + 0.05
		end
		local function bord(a, t) -- du carré au rond
			local carre = if plan.rond then 1 else 1 / math.max(abs(cos(a)), abs(sin(a)))
			local rond = 1 / cos((a + pi / 8) % (pi / 4) - pi / 8)
			return rayon(t) * (rond + (carre - rond) * (1 - lisse(0, 0.3, t)))
		end
		local coeur = {}
		for k = 0, 8 do
			table.insert(coeur, { 0, k / 8 * H, 0, rayon(k / 8) * 0.96, rayon(k / 8) * 0.96 })
		end
		peau(tuiles, coeur, { couleur = nuance(c, 0.6), cotes = 8, pas = 1, bout = 0.02, droit = true })
		local rangs = if loin then 8 elseif fin >= 1 then 24 else 14
		local cotes = if loin then 8 elseif fin >= 1 then 24 else 16
		for r = 0, rangs - 1 do
			local bas, haut = r / rangs, (r + 1.12) / rangs
			local nb = if bas > 0.6 and not loin then 8 elseif bas > 0.3 and not loin then 16 else cotes
			nb = math.min(nb, cotes)
			for k = 0, nb - 1 do
				local a0, a1 = (k + (r % 2) * 0.5) * 2 * pi / nb, (k + 1 + (r % 2) * 0.5) * 2 * pi / nb
				local function ici(a, t, e)
					local q = bord(a, math.min(t, 1)) + e
					return { cos(a) * q, math.min(t, 1) * H, sin(a) * q }
				end
				local am = (a0 + a1) / 2
				facette(
					tuiles,
					nuance(c, alea(0.74, 1.14)),
					cos(am),
					0.3,
					sin(am),
					ici(a0, haut, 0.02),
					ici(a1, haut, 0.02),
					ici(a1, bas + 0.2 / rangs, 0.16),
					ici(am, bas, 0.18),
					ici(a0, bas + 0.2 / rangs, 0.16)
				)
			end
		end
		if plan.rond then
			peau(
				tuiles,
				{ { 0, -0.3, 0, R, R }, { 0, 0.05, 0, R, R } },
				{ couleur = nuance(c, 0.6), cotes = 24, pas = 1, bout = 0.02, droit = true }
			)
			tube(dore, { { 0, H - 0.2, 0 }, { 0, H + 1.1, 0 } }, 0.12, plan.dore, 8, 0.4)
			boule(dore, 0, H + 0.25, 0, 0.32, 0.32, 0.32, plan.dore, 10)
			return { tuiles, dore }
		end
		boite(tuiles, 0, -0.15, 0, R * 2.04, 0.3, R * 2.04, nuance(c, 0.6), 0.03)
		boule(dore, 0, H + 0.3, 0, 0.5, 0.5, 0.5, plan.dore, 14)
		tube(dore, { { 0, H, 0 }, { 0, H + 3.9, 0 } }, 0.14, plan.dore, 8, 1)
		tube(dore, { { 0, H + 2.8, -0.95 }, { 0, H + 2.8, 0.95 } }, 0.14, plan.dore, 8, 1)
		for _, q in { { 3.95, 0 }, { 2.8, -1 }, { 2.8, 1 } } do
			boule(dore, 0, H + q[1], q[2], 0.24, 0.24, 0.24, plan.dore, 8)
		end
		return { tuiles, dore }
	end)

	-- Rosace : pétales de verre coloré autour d'un cœur, dans un cercle sculpté. Face vers -Z.
	ajouter("rosace", function(plan)
		local cadre, verre = chose(plan.matiere or "Wood"), chose("Neon")
		local r, c, bois = plan.rayon, nil, plan.couleur
		anneau(cadre, 0, 0, 0, r, 0.24, bois, "z", 24)
		anneau(cadre, 0, 0, -0.05, r * 0.36, 0.13, bois, "z", 14)
		boule(verre, 0, 0, 0, r * 0.32, r * 0.32, 0.1, { 250, 206, 104 }, 14)
		local teintes = { { 206, 70, 66 }, { 70, 122, 196 }, { 236, 172, 70 }, { 84, 156, 104 } }
		for k = 0, 7 do
			local a = k * pi / 4
			c = nuance(teintes[k % 4 + 1], 0.95)
			-- pétale de vitrail : étroit au cœur, arrondi au bord, plus clair vers le milieu
			local tour = {}
			for _, q in
				{
					{ 0.4, -0.12 },
					{ 0.62, -0.27 },
					{ 0.8, -0.3 },
					{ 0.91, -0.17 },
					{ 0.95, 0 },
					{ 0.91, 0.17 },
					{ 0.8, 0.3 },
					{ 0.62, 0.27 },
					{ 0.4, 0.12 },
				}
			do
				table.insert(tour, { cos(a + q[2]) * r * q[1], sin(a + q[2]) * r * q[1] })
			end
			local mx, my = cos(a) * r * 0.7, sin(a) * r * 0.7
			for _, z in { -0.06, 0.06 } do
				for q = 1, #tour do
					local p1, p2 = tour[q], tour[q % #tour + 1]
					facette(
						verre,
						nuance(c, 0.82 + 0.3 * ((q * 3) % 4) / 3),
						0,
						0,
						z,
						{ mx, my, z },
						{ p1[1], p1[2], z },
						{ p2[1], p2[2], z }
					)
				end
			end
			if not U.loin() then
				local plomb = {}
				for q = 1, #tour + 1 do
					local p1 = tour[(q - 1) % #tour + 1]
					table.insert(plomb, { p1[1], p1[2], -0.06 })
				end
				tube(cadre, plomb, 0.06, bois, 5, 1)
			end
			local b = a + pi / 8
			tube(
				cadre,
				{ { cos(b) * r * 0.36, sin(b) * r * 0.36, 0 }, { cos(b) * r * 0.98, sin(b) * r * 0.98, 0 } },
				0.08,
				bois,
				6,
				1
			)
		end
		boite(cadre, 0, 0, 0.14, r * 1.3, r * 1.3, 0.12, nuance(bois, 0.35), 0.02)
		return { cadre, verre }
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

	--[[
		Tour de guet. haut : dessus du plancher ; pied, tete : demi-écart des poteaux en bas et sous le plancher ;
		plate : demi-plancher ; `pierre` : un fût de pierres taillées au lieu des quatre rondins.
	]]
	ajouter("guet", function(plan)
		local bois, toit, fer, etoffe = chose("Wood"), chose("Wood"), chose("Metal"), chose("Fabric")
		local mur, feu = chose("Limestone"), chose("Neon")
		local H, P, T, D = plan.haut, plan.pied, plan.tete, plan.plate
		local loin, alea = U.loin(), A.hasard(9)
		local sombre = nuance(plan.bois, 0.8)
		local function coin(x, z, y) -- un poteau penche vers l'intérieur
			local e = P + (T - P) * y / H
			return { x * e, y, z * e }
		end
		local function croix(p, q, r, c) -- deux bois chevillés
			tube(bois, { p[1], p[2] }, r, c, 7, 1)
			tube(bois, { q[1], q[2] }, r, nuance(c, 0.92), 7, 1)
		end
		if plan.pierre then
			local function rayon(y)
				return (P + 0.9 * (1 - lisse(-0.8, 2.4, y))) * (1 - 0.2 * y / H) + 1.1 * lisse(H - 5, H - 0.6, y)
			end
			tourner(
				mur,
				0,
				0,
				{ { -0.7, P }, { H * 0.5, P * 0.86 }, { H - 0.9, P * 0.86 } },
				nuance(plan.pierre, 0.42),
				14
			)
			local rangs = floor(H / (if loin then 2.9 else 1.45))
			local pas = (H + 0.2) / rangs
			for r = 0, rangs - 1 do -- assises de pierres, les joints décalés
				local y0, y1 = -0.6 + r * pas, -0.6 + (r + 1) * pas - (if loin then 0 else 0.1)
				local nb = if loin then 10 else 15
				for k = 0, nb - 1 do
					local a0 = (k + (r % 2) * 0.5) * 2 * pi / nb
					local a1 = a0 + 2 * pi / nb - (if loin then 0 else 0.025)
					local sort = if loin then 0 else alea(0, 0.24)
					local r0, r1 = rayon(y0) + sort, rayon(y1) + sort
					local c = nuance(plan.pierre, alea(0.8, 1.12))
					local n = { sin((a0 + a1) / 2), 0, cos((a0 + a1) / 2) }
					local a, b = { sin(a0) * r0, y0, cos(a0) * r0 }, { sin(a1) * r0, y0, cos(a1) * r0 }
					local d, e = { sin(a1) * r1, y1, cos(a1) * r1 }, { sin(a0) * r1, y1, cos(a0) * r1 }
					facette(mur, c, n[1], 0, n[3], a, b, d, e)
					if not loin then -- dessus et côtés : c'est l'épaisseur qui accroche la lumière
						local k1 = (r1 - 0.45) / r1
						local d2, e2 = { d[1] * k1, y1, d[3] * k1 }, { e[1] * k1, y1, e[3] * k1 }
						facette(mur, nuance(c, 1.08), 0, 1, 0, e, d, d2, e2)
						local b2 = { b[1] * k1, y0, b[3] * k1 }
						facette(mur, nuance(c, 0.8), n[3], 0, -n[1], b, d, d2, b2)
						facette(mur, nuance(c, 0.6), 0, -1, 0, a, b, b2, { a[1] * k1, y0, a[3] * k1 })
					end
				end
			end
			porte(bois, fer, 0, 4.4, rayon(1.4) + 0.2, 3.8, 6.6, plan.bois)
			for k = 0, 2 do
				local y = 13 + k * 6
				local ici, n = baie(bois, k * 1.9, y, rayon(y) + 0.26, 1.3, 2.6, nuance(plan.bois, 0.85))
				facette(
					feu,
					{ 255, 206, 130 },
					n[1],
					n[2],
					n[3],
					ici(-0.6, -1.3, 0),
					ici(0.6, -1.3, 0),
					ici(0.6, 1.3, 0),
					ici(-0.6, 1.3, 0)
				)
			end
			for k = 0, 11 do -- corbeaux de pierre sous le plancher
				local a = (k + 0.5) * pi / 6
				local x, z = sin(a), cos(a)
				poutre(
					mur,
					{ x * (P * 0.7), H - 3.4, z * (P * 0.7) },
					{ x * (D - 0.6), H - 1.1, z * (D - 0.6) },
					0.9,
					0.9,
					nuance(plan.pierre, 0.9)
				)
			end
		else
			for _, x in { -1, 1 } do
				for _, z in { -1, 1 } do
					local a, b = coin(x, z, -0.5), coin(x, z, H - 0.9)
					a[4], b[4] = 0.78, 0.6
					tube(bois, { a, coin(x, z, H * 0.5), b }, 0.68, veine(plan.bois, x + z * 3), 11, 4)
					if not loin then
						local q = coin(x, z, 0)
						A.bloc(mur, q[1], 0.1, q[3], 1.5, { 122, 118, 110 }, 5 + x + z * 2, 0.6, 1)
					end
				end
			end
			local etages = 3
			local pas = (H - 3.4) / etages
			for cote = 0, 3 do
				local ca, sa = ({ 1, 0, -1, 0 })[cote + 1], ({ 0, 1, 0, -1 })[cote + 1]
				local function ici(x, y, dehors)
					local q = coin(x, -1, y)
					local z = q[3] - dehors
					return { q[1] * ca + z * sa, y, -q[1] * sa + z * ca }
				end
				for e = 0, etages - 1 do
					local y0, y1 = 1.8 + e * pas, 1.8 + (e + 1) * pas
					croix(
						{ ici(-1, y0 + 0.7, 0.5), ici(1, y1 - 0.7, 0.5) },
						{ ici(1, y0 + 0.7, 0.2), ici(-1, y1 - 0.7, 0.2) },
						0.24,
						nuance(sombre, alea(0.92, 1.1))
					)
					tube(
						bois,
						{ ici(-1.13, y1, 0.25), ici(1.13, y1, 0.25) },
						0.36,
						veine(plan.bois, e + cote * 3),
						8,
						2
					)
					if not loin then -- cordes nouées autour des poteaux
						local q = coin(1, 1, y1)
						tourner(etoffe, q[1] * ca + q[3] * sa, q[3] * ca - q[1] * sa, {
							{ y1 - 0.4, 0.6 },
							{ y1 - 0.26, 0.86 },
							{ y1 - 0.13, 0.76 },
							{ y1, 0.88 },
							{ y1 + 0.13, 0.76 },
							{ y1 + 0.26, 0.86 },
							{ y1 + 0.4, 0.6 },
						}, { 196, 168, 118 }, 10)
					end
				end
			end
			-- échelle, le long du plancher
			local z = -D - 0.5
			for _, x in { -1, 1 } do
				tube(bois, { { x * 1.05, -0.4, z }, { x * 1.05, H + 3.2, z } }, 0.2, veine(plan.bois, 9), 7, 3)
			end
			for k = 0, floor((H + 2.4) / (if loin then 2.4 else 1.2)) do
				local y = 0.8 + k * (if loin then 2.4 else 1.2)
				tube(bois, { { -1.1, y, z }, { 1.1, y, z } }, 0.13, nuance(plan.bois, 1.1), 6, 1)
			end
		end
		-- plancher sur ses solives
		for _, x in { -0.62, 0, 0.62 } do
			poutre(bois, { x * D, H - 0.75, -D }, { x * D, H - 0.75, D }, 0.6, 0.7, sombre)
		end
		local nb = if loin then 4 else 13
		for k = 0, nb - 1 do
			local x = -D + (k + 0.5) * 2 * D / nb
			local bout = D + (if loin then 0 else alea(-0.12, 0.2))
			poutre(
				bois,
				{ x, H - 0.22, -bout },
				{ x, H - 0.22, bout },
				2 * D / nb - 0.05,
				0.4,
				nuance(plan.bois, alea(0.92, 1.2))
			)
		end
		-- toit porté par quatre poteaux, garde-corps croisillonné, étendards
		local bas = H + 8.4
		local e = D - 0.7
		local pans = { planche = 1.9, haut = bas + D * 0.72, bois = plan.bois, toit = plan.toit }
		pavillon(bois, toit, pans, D + 1.7, bas, function(cote, ici)
			local entree = cote == 2 and not plan.pierre
			tube(bois, { ici(e, H - 0.3, e), ici(e, bas + 0.4, e) }, 0.42, veine(plan.bois, cote), 9, 3)
			tube(bois, { ici(-e - 0.9, bas + 0.2, e), ici(e + 0.9, bas + 0.2, e) }, 0.34, sombre, 8, 2)
			for _, d in { -1, 1 } do
				tube(bois, { ici(d * e, bas - 2.4, e), ici(d * (e - 2.2), bas + 0.1, e) }, 0.2, sombre, 6, 1)
			end
			local travees = if entree then { { -e, -1.6 }, { 1.6, e } } else { { -e, 0 }, { 0, e } }
			for _, t in travees do
				for _, y in { 0.7, 3.3 } do
					tube(
						bois,
						{ ici(t[1], H + y, e), ici(t[2], H + y, e) },
						if y > 3 then 0.24 else 0.18,
						plan.bois,
						7,
						1
					)
				end
				croix(
					{ ici(t[1], H + 0.7, e), ici(t[2], H + 3.3, e) },
					{ ici(t[1], H + 3.3, e), ici(t[2], H + 0.7, e) },
					0.13,
					sombre
				)
				local pied = if abs(t[1]) < abs(t[2]) then t[1] else t[2]
				tube(bois, { ici(pied, H - 0.1, e), ici(pied, H + 3.6, e) }, 0.24, plan.bois, 7, 1)
			end
			if plan.accent then -- étendard à deux pointes, un peu gonflé
				local n = ici(0, 0, 1)
				for face = -1, 1, 2 do
					nappe(etoffe, 4, 4, { n[1] * face, 0, n[3] * face }, function(i, j)
						local x, v = (i / 4 - 0.5) * 2.2, j / 4
						local bout = 3 - (if j == 4 then 0.7 * (1 - abs(i / 2 - 1)) else 0)
						local q = ici(x, bas - 0.2 - v * bout, e + 0.5 + 0.22 * sin(v * 3 + i * 0.6) + face * 0.02)
						local lisere = i == 0 or i == 4 or j == 0
						return q,
							if lisere then nuance(plan.accent, 1.35) else nuance(plan.accent, 0.95 + 0.1 * sin(i * 1.7))
					end)
				end
			end
		end)
		-- pointe et girouette
		local y = pans.haut
		tube(bois, { { 0, y - 1, 0, 0.5 }, { 0, y + 0.9, 0, 0.42 }, { 0, y + 1.5, 0, 0.16 } }, 0.42, sombre, 9, 2)
		tube(fer, { { 0, y + 1, 0 }, { 0, y + 4.4, 0 } }, 0.09, { 60, 58, 60 }, 6, 1)
		boule(fer, 0, y + 4.5, 0, 0.24, 0.24, 0.24, { 206, 164, 88 }, 8)
		poutre(fer, { -1.1, y + 3.2, 0 }, { 1.2, y + 3.2, 0 }, 0.12, 0.12, { 60, 58, 60 })
		if plan.accent then
			for _, x in { -1.1, 1 } do
				boite(
					fer,
					x,
					y + 3.25,
					0,
					if x < 0 then 0.7 else 0.3,
					if x < 0 then 0.75 else 0.5,
					0.08,
					plan.accent,
					0.02
				)
			end
		end
		return { mur, bois, toit, fer, etoffe, feu }
	end)

	--[[
		Serre ancienne, oubliée : murets de brique, arches de fonte en plein cintre, vitres dont plusieurs sont
		tombées, faîtage ouvragé, lierre. demi (X) × prof (Z, d'un bout à l'autre), `mur` : hauteur des montants
		droits, `haut` : sommet de la voûte. L'allée passe le long de Z, portes ouvertes aux deux bouts.
	]]
	ajouter("serre", function(plan)
		local fer, brique, vert = chose("Metal", 0.05), chose("Brick"), chose(nil, 0.03)
		local verre = chose("Glass", 0.15, 0.62)
		local X, Z, M, H = plan.demi, plan.prof / 2, plan.mur, plan.haut
		local loin, alea = U.loin(), A.hasard(17)
		local c = plan.fer
		local ARCS, TRAVEES = 8, 4 -- facettes de la voûte, travées le long de Z
		-- point de l'arche : k de 0 (pied gauche) à ARCS + 2 (pied droit) ; e : vers le dehors
		local function arche(k, z, e)
			if k <= 0 or k >= ARCS + 2 then
				return { if k <= 0 then -X - e else X + e, 1.5, z }, { if k <= 0 then -1 else 1, 0, 0 }
			end
			local a = pi * (1 - (k - 1) / ARCS)
			return { cos(a) * (X + e), M + sin(a) * (H - M + e), z }, { cos(a), sin(a), 0 }
		end
		-- vitre à quatre coins, vue des deux côtés ; cassée : il en reste un éclat
		local function vitre(p, q, r, s, n)
			local sort = alea()
			if sort < 0.3 then
				return
			end
			local teinte = nuance({ 186, 222, 214 }, alea(0.86, 1.1))
			local function dehors(a) -- deux faces à peine écartées : une vraie épaisseur de verre
				return { a[1] + n[1] * 0.06, a[2] + n[2] * 0.06, a[3] + n[3] * 0.06 }
			end
			for _, d in { 1, -1 } do
				if d > 0 then
					p, q, r, s = dehors(p), dehors(q), dehors(r), dehors(s)
				else
					local e = -0.06
					local function dedans(a)
						return { a[1] + n[1] * e, a[2] + n[2] * e, a[3] + n[3] * e }
					end
					p, q, r, s = dedans(p), dedans(q), dedans(r), dedans(s)
				end
				if sort < 0.42 then
					local t = 0.35 + 0.8 * (sort - 0.3)
					facette(verre, teinte, n[1] * d, n[2] * d, n[3] * d, p, q, {
						q[1] + (r[1] - q[1]) * t,
						q[2] + (r[2] - q[2]) * t,
						q[3] + (r[3] - q[3]) * t,
					})
				else
					facette(verre, teinte, n[1] * d, n[2] * d, n[3] * d, p, q, r, s)
				end
			end
		end
		for t = 0, TRAVEES do
			local z = -Z + t * 2 * Z / TRAVEES
			local pts = {}
			for k = 0, ARCS + 2 do
				local p = arche(k, z, 0)
				p[4] = if k <= 1 or k >= ARCS + 1 then 0.34 else 0.27
				table.insert(pts, p)
			end
			tube(fer, pts, 0.3, veine(c, t), 7, if loin then 1 else 2)
			if t < TRAVEES then
				local z2 = z + 2 * Z / TRAVEES
				for k = 0, ARCS + 1 do
					local p, n = arche(k, z, 0.02)
					local q, n2 = arche(k + 1, z, 0.02)
					vitre(p, q, { q[1], q[2], z2 }, { p[1], p[2], z2 }, { n[1] + n2[1], n[2] + n2[2], 0 })
				end
				if not loin then -- petit bois au milieu de la travée
					local fins = {}
					for k = 0, ARCS + 2 do
						table.insert(fins, (arche(k, z + Z / TRAVEES, 0.04)))
					end
					tube(fer, fins, 0.09, nuance(c, 0.9), 5, 1)
				end
			end
		end
		for k = 1, ARCS + 1 do -- pannes
			local p, q = arche(k, -Z, 0.06), arche(k, Z, 0.06)
			local gros = k == 1 or k == ARCS + 1
			if gros or not loin then
				tube(fer, { p, q }, if gros then 0.26 else 0.12, c, 6, 1)
			end
		end
		-- faîtage ouvragé
		tube(fer, { { 0, H + 0.2, -Z - 0.2 }, { 0, H + 0.2, Z + 0.2 } }, 0.3, c, 7, 1)
		if not loin then
			for k = 0, 12 do
				local z = -Z + k * Z / 6
				anneau(fer, 0, H + 0.95, z, 0.4, 0.07, c, "x", 10)
				if k % 6 == 0 then
					tube(fer, { { 0, H, z, 0.2 }, { 0, H + 1.7, z, 0.14 }, { 0, H + 2.7, z, 0.03 } }, 0.15, c, 6, 1)
					boule(fer, 0, H + 1.7, z, 0.3, 0.3, 0.3, { 206, 164, 88 }, 8)
				end
			end
		end
		-- pignons : éventail de fonte au-dessus de la porte ouverte
		for _, d in { -1, 1 } do
			local z = d * Z
			local dehors = { 0, 0, d }
			local R = 4.4
			local function rayon(a, r) -- r : 0 sur l'arc de la porte, 1 sous la voûte
				local x0, y0 = cos(a) * R, M - 0.4 + sin(a) * R
				local x1, y1 = cos(a) * X, M + sin(a) * (H - M)
				return { x0 + (x1 - x0) * r, y0 + (y1 - y0) * r, z }
			end
			local arc = {}
			for k = 0, 8 do
				table.insert(arc, rayon(pi * k / 8, 0))
			end
			tube(fer, arc, 0.24, c, 6, 1)
			for k = 0, 8 do
				local a = pi * k / 8
				tube(fer, { rayon(a, 0), rayon(a, 1) }, 0.13, c, 5, 1)
				if k < 8 then
					local b = pi * (k + 1) / 8
					vitre(rayon(a, 0), rayon(b, 0), rayon(b, 1), rayon(a, 1), dehors)
				end
			end
			for _, x in { -1, 1 } do
				tube(fer, { { x * R, 0.4, z }, { x * R, M - 0.4, z } }, 0.3, c, 7, 1)
				local milieu = x * (R + X) / 2
				tube(fer, { { milieu, 1.5, z }, { milieu, M + 0.2, z } }, 0.12, c, 5, 1)
				tube(fer, { { x * R, M - 0.2, z }, { x * X, M, z } }, 0.2, c, 6, 1)
				vitre({ x * R, 1.5, z }, { milieu, 1.5, z }, { milieu, M - 0.1, z }, { x * R, M - 0.3, z }, dehors)
				vitre({ milieu, 1.5, z }, { x * X, 1.5, z }, { x * X, M, z }, { milieu, M - 0.1, z }, dehors)
			end
		end
		-- muret de brique, couronné de pierre
		local function muret(x0, z0, x1, z1)
			local long = math.max(abs(x1 - x0), abs(z1 - z0))
			local lx, lz = math.max(abs(x1 - x0), 0.9), math.max(abs(z1 - z0), 0.9)
			local mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
			boite(brique, mx, 0.75, mz, lx, 1.5, lz, { 150, 88, 70 }, 0.02)
			if loin then
				return
			end
			local nb = floor(long / 2.4 + 0.5)
			for k = 0, nb - 1 do -- dalles de couronnement
				local t = (k + 0.5) / nb
				local l = long / nb - 0.06
				boite(
					fer,
					x0 + (x1 - x0) * t,
					1.6,
					z0 + (z1 - z0) * t,
					if lx > lz then l else 1.2,
					0.24,
					if lx > lz then 1.2 else l,
					nuance({ 176, 170, 156 }, alea(0.88, 1.08)),
					0.05
				)
			end
		end
		for _, d in { -1, 1 } do
			muret(d * X, -Z - 0.45, d * X, Z + 0.45)
			muret(-X + 0.5, d * Z, -4.6, d * Z)
			muret(4.6, d * Z, X - 0.5, d * Z)
		end
		-- lierre qui grimpe sur deux arches et retombe de la voûte
		if not loin then
			for _, g in { { 0, 0, 4 }, { 3, 10, -4.4 }, { 4, 0, 5.6 } } do
				local z, debut, long = -Z + g[1] * 2 * Z / TRAVEES, g[2], g[3]
				for k = 0, 44 do
					local v = k / 44
					local z1 = z + 0.6 * sin(k * 1.5)
					local p, n = arche(debut + v * long, z1, 0.3)
					if k % 4 == 0 and k < 44 then
						tube(
							vert,
							{ p, (arche(debut + (v + 0.09) * long, z + 0.6 * sin((k + 4) * 1.5), 0.3)) },
							0.07,
							{ 92, 78, 52 },
							4,
							1
						)
					end
					local l = alea(0.9, 1.4) * (1 - 0.35 * v)
					for f = -1, 1 do
						local zz = z1 + f * alea(0.35, 0.8) * (1 - 0.4 * v)
						-- sous la feuille : le long de l'arche côté pied, le bas quand elle est droite
						local s1 = if n[1] < 0 then -1 else 1
						local tx, ty = n[2] * s1, -abs(n[1])
						local teinte = nuance(plan.feuille or { 74, 118, 56 }, alea(0.75, 1.25))
						local x, y = p[1] + n[1] * 0.1, p[2] + n[2] * 0.1
						local function point(t, dz, e)
							return { x + tx * t * l + n[1] * e, y + ty * t * l + n[2] * e, zz + dz * l }
						end
						for _, d in { 1, -1 } do
							facette(
								vert,
								if d > 0 then teinte else nuance(teinte, 0.7),
								n[1] * d,
								n[2] * d,
								0,
								point(-0.15, 0, d * 0.02),
								point(0.35, -0.42, 0.12 + d * 0.02),
								point(1, 0, 0.2 + d * 0.02),
								point(0.35, 0.42, 0.12 + d * 0.02)
							)
						end
					end
				end
			end
		end
		return { fer, brique, verre, vert }
	end)

	-- Corolle à six pétales, au bout du rayon { a, h } d'un dôme ; elle se tourne vers le ciel : son dessous
	-- sombre ne se voit presque pas.
	local function corolle(fleurs, x, y, z, a, h, R, c, tour)
		local w = sqrt(math.max(0, 1 - h * h))
		local l = sqrt(w * w + (h + 0.9) ^ 2)
		w, h = w / l, (h + 0.9) / l
		local n, b, t = { cos(a) * w, h, sin(a) * w }, { cos(a) * h, -w, sin(a) * h }, { -sin(a), 0, cos(a) }
		local function point(u, v, haut)
			return {
				x + b[1] * u + t[1] * v + n[1] * haut,
				y + b[2] * u + t[2] * v + n[2] * haut,
				z + b[3] * u + t[3] * v + n[3] * haut,
			}
		end
		for p = 0, 5 do
			local e = p * pi / 3 + tour
			local ce, se = cos(e), sin(e)
			local cote = 0.46
			for _, d in { 1, -1 } do -- dessus et dessous
				facette(
					fleurs,
					nuance(c, (0.86 + 0.14 * (p % 2)) * (if d > 0 then 1 else 0.7)),
					n[1] * d,
					n[2] * d,
					n[3] * d,
					point(0, 0, 0),
					point((ce + se * cote) * R * 0.7, (se - ce * cote) * R * 0.7, R * 0.19),
					point(ce * R, se * R, R * 0.14),
					point((ce - se * cote) * R * 0.7, (se + ce * cote) * R * 0.7, R * 0.19)
				)
			end
		end
		local o = point(0, 0, R * 0.11)
		boule(fleurs, o[1], o[2], o[3], R * 0.2, R * 0.2, R * 0.2, { 250, 206, 84 }, 5)
	end

	-- Touffe fleurie : dôme de feuilles pliées, `nb` corolles au plus. r = rayon.
	local function massif(vert, fleurs, x, cy, z, r, v, c, alea, k, nf: number?, nb: number?)
		local loin, e0 = U.loin(), r / 0.8
		nf, nb = nf or 34, nb or 7
		boule(vert, x, cy, z, r * 0.8, r * 0.95, r * 0.8, nuance(v, 0.6), if loin then 7 else 8)
		if loin then
			boule(vert, x, cy + 0.1, z, r * 1.05, r * 0.9, r * 1.05, v, 7)
			for q = 0, 4 do -- quelques taches de couleur sur le dôme
				local e, w = q * 2.39996 + k, if q == 0 then 0 else r * 0.72
				boule(
					fleurs,
					x + cos(e) * w,
					cy + (if q == 0 then 1.12 else 0.82) * r,
					z + sin(e) * w,
					0.3 * e0,
					0.14 * e0,
					0.3 * e0,
					c,
					5
				)
			end
			return
		end
		local fleurit = 0
		for q = 0, nf - 1 do -- en spirale sur le dôme : une feuille, parfois une fleur
			local h = 1 - 0.95 * (q + 0.5) / nf
			local a, w = q * 2.39996 + k, sqrt(1 - h * h)
			local n = { cos(a) * w, h, sin(a) * w }
			local px, py, pz = x + n[1] * r * 0.86, cy + n[2] * r * 1.08, z + n[3] * r * 0.86
			-- repère couché sur le dôme : `b` descend, `t` traverse
			local b = { cos(a) * h, -w, sin(a) * h }
			local t = { -sin(a), 0, cos(a) }
			local function point(l, lar, haut)
				return {
					px + b[1] * l + t[1] * lar + n[1] * haut,
					py + b[2] * l + t[2] * lar + n[2] * haut,
					pz + b[3] * l + t[3] * lar + n[3] * haut,
				}
			end
			local l = alea(0.34, 0.5) * e0
			local teinte = nuance(v, (0.8 + 0.3 * h) * alea(0.85, 1.2))
			for _, d in { -1, 1 } do -- deux moitiés pliées
				facette(
					vert,
					if d < 0 then teinte else nuance(teinte, 0.88),
					n[1],
					n[2],
					n[3],
					point(-l * 0.3, 0, 0.02),
					point(l * 0.3, d * l * 0.36, 0.12),
					point(l, 0, 0.14)
				)
			end
			if h > 0.25 and q % 3 == 0 and fleurit < nb then
				fleurit += 1
				local R, haut = alea(0.32, 0.42) * e0, alea(0.2, 0.3) * e0
				px, py, pz = px + n[1] * haut, py + n[2] * haut, pz + n[3] * haut
				corolle(fleurs, px, py, pz, a, h, R, c, q)
			end
		end
	end
	A.massif, A.corolle, A.facette = massif, corolle, facette

	-- Fenêtre habillée : volets à lamelles et jardinière fleurie. Repère au centre de la fenêtre, dehors vers -Z.
	-- volets : 2, 1 (l'autre est tombé) ou 0 ; vide = 1 : plus de fleurs.
	ajouter("facade", function(plan)
		local volet, bois, vert, fleurs = chose("Wood"), chose("Wood"), chose(nil, 0.03), chose(nil, 0.02)
		local loin, alea = U.loin(), A.hasard(plan.graine or 1)
		local L, H, c = plan.large, plan.haut, plan.accent
		for k = 1, plan.volets or 2 do
			local x = (if k == 1 then 1 else -1) * (L / 2 + 0.95)
			if loin then
				boite(volet, x, 0, -0.45, 1.3, H, 0.2, c)
				for _, y in { -H * 0.25, H * 0.25 } do
					boite(volet, x, y, -0.5, 0.94, H * 0.4, 0.16, nuance(c, 1.12))
				end
				continue
			end
			for _, d in { -1, 1 } do
				boite(volet, x + d * 0.55, 0, -0.45, 0.2, H, 0.2, nuance(c, 0.92), 0.03)
			end
			for _, y in { -H / 2 + 0.12, 0, H / 2 - 0.12 } do
				boite(volet, x, y, -0.45, 1, 0.24, 0.18, nuance(c, 0.92), 0.02)
			end
			local n = floor(H / 0.34)
			for i = 0, n - 1 do
				local y = -H / 2 + 0.3 + (i + 0.5) * (H - 0.6) / n
				poutre(
					volet,
					{ x - 0.47, y, -0.45 },
					{ x + 0.47, y, -0.45 },
					0.05,
					0.3,
					nuance(c, alea(0.96, 1.14)),
					{ 0, 0.78, 0.62 },
					0
				)
			end
		end
		if plan.volets == 1 then -- les gonds de celui qui est tombé
			for _, y in { -H * 0.36, H * 0.36 } do
				boite(volet, -L / 2 - 0.42, y, -0.3, 0.3, 0.14, 0.3, { 70, 60, 54 })
			end
		end
		if plan.croisee then -- étage : croisillons et appui, sans jardinière
			boite(bois, 0, 0, -0.2, 0.18, H, 0.12, plan.bois, 0.02)
			boite(bois, 0, 0, -0.2, L, 0.18, 0.12, plan.bois, 0.02)
			boite(bois, 0, -H / 2 - 0.35, -0.3, L + 0.9, 0.26, 0.6, nuance(plan.bois, 1.1), 0.04)
			return { volet, bois }
		end
		local y, z, large = -H / 2 - 0.5, -0.9, L + 0.4
		local b = nuance(plan.bois, 0.95)
		if loin then -- un bac, une haie basse et des taches de couleur
			boite(bois, 0, y, z, large, 0.7, 0.9, b)
			if plan.vide then
				boite(bois, 0, y + 0.3, z, large - 0.2, 0.14, 0.7, { 82, 60, 46 })
				for k = -1, 1 do
					boite(bois, k * large * 0.27, y + 0.6, z, 0.08, 0.6, 0.08, { 122, 100, 70 })
				end
				return { volet, bois }
			end
			boule(vert, 0, y + 0.3, z, large / 2, 0.42, 0.46, nuance({ 96, 146, 70 }, 0.9), 8)
			for k = 0, 4 do
				local x = (k - 2) * large * 0.19
				local teinte = if k % 2 == 0 then plan.fleur else plan.fleur2 or { 250, 244, 236 }
				boite(fleurs, x, y + 0.7 - abs(k - 2) * 0.07, z - 0.1 + 0.2 * (k % 2), 0.36, 0.14, 0.36, teinte)
			end
			return { volet, bois, vert, fleurs }
		end
		boite(bois, 0, y, z - 0.42, large, 0.7, 0.1, b, 0.03)
		boite(bois, 0, y - 0.3, z, large - 0.06, 0.1, 0.8, nuance(b, 0.8), 0.02)
		for _, d in { -1, 1 } do
			boite(bois, d * (large / 2 - 0.05), y, z, 0.1, 0.7, 0.86, b, 0.03)
			if not loin then -- consoles
				poutre(
					bois,
					{ d * L * 0.3, y - 0.42, z - 0.3 },
					{ d * L * 0.3, y - 0.42, z + 0.5 },
					0.12,
					0.14,
					nuance(b, 0.7)
				)
				poutre(
					bois,
					{ d * L * 0.3, y - 0.42, z - 0.1 },
					{ d * L * 0.3, y - 0.95, z + 0.46 },
					0.1,
					0.12,
					nuance(b, 0.7)
				)
			end
		end
		boite(bois, 0, y + 0.16, z, large - 0.2, 0.2, 0.74, { 82, 60, 46 })
		local nb = if plan.vide then 0 else math.max(3, floor(large / 0.82 + 0.5))
		for k = 0, nb - 1 do
			local x = (k + 0.5) / nb * (large - 0.3) - (large - 0.3) / 2
			local teinte = if k % 2 == 0 then plan.fleur else plan.fleur2 or { 250, 244, 236 }
			massif(
				vert,
				fleurs,
				x,
				y + 0.26,
				z - 0.04,
				alea(0.42, 0.5),
				nuance({ 96, 146, 70 }, alea(0.8, 1.05)),
				teinte,
				alea,
				k,
				14,
				4
			)
		end
		return { volet, bois, vert, fleurs }
	end)

	-- Lanterne de façade : platine, bras courbé, cage de fer et chapeau. La lampe reste une pièce lumineuse.
	-- Repère au centre de la lampe, mur vers +Z à 0,7.
	ajouter("applique", function()
		local fer = chose("Metal", 0.1)
		local loin, F = U.loin(), { 58, 52, 50 }
		boite(fer, 0, 0.42, 0.66, 0.42, 0.95, 0.1, F, 0.05)
		tube(
			fer,
			{ { 0, 0.2, 0.62 }, { 0, 0.78, 0.5 }, { 0, 0.94, 0.2 }, { 0, 0.86, 0 } },
			0.06,
			F,
			if loin then 4 else 7,
			2
		)
		tourner(
			fer,
			0,
			0,
			{ { 0.36, 0.42 }, { 0.42, 0.42 }, { 0.6, 0.2 }, { 0.72, 0.13 }, { 0.8, 0.05 }, { 0.9, 0 } },
			F,
			if loin then 6 else 12
		)
		tourner(
			fer,
			0,
			0,
			{ { -0.62, 0 }, { -0.54, 0.08 }, { -0.46, 0.14 }, { -0.42, 0.33 }, { -0.36, 0.33 }, { -0.35, 0 } },
			F,
			if loin then 6 else 12
		)
		for k = 0, 3 do
			local a = k * pi / 2 + pi / 4
			tube(fer, { { cos(a) * 0.29, -0.4, sin(a) * 0.29 }, { cos(a) * 0.35, 0.4, sin(a) * 0.35 } }, 0.03, F, 4, 1)
		end
		if not loin then
			anneau(fer, 0, 0, 0, 0.33, 0.025, F, "y", 12)
		end
		return { fer }
	end)

	-- Bac à fleurs : planches, montants, touffes de vraies feuilles, corolles à six pétales. fleur1…fleur5 : teintes.
	ajouter("bac", function(plan)
		local bois, vert, fleurs = chose("Wood"), chose(nil, 0.03), chose(nil, 0.02)
		local loin, alea = U.loin(), A.hasard(plan.graine or 1)
		for _, d in { -1, 1 } do
			for k = 0, if loin then 0 else 2 do
				local h, y = if loin then 1.5 else 0.48, if loin then 0.8 else 0.3 + k * 0.52
				boite(bois, 0, y, d * 1.2, 5.9, h, 0.2, nuance(plan.bois, alea(0.82, 1.12)), 0.04)
				boite(bois, d * 2.88, y, 0, 0.2, h, 2.3, nuance(plan.bois, alea(0.82, 1.12)), 0.04)
			end
			for _, z in { -1, 1 } do
				boite(bois, d * 2.86, 0.82, z * 1.18, 0.42, 1.8, 0.42, nuance(plan.bois, 0.72), 0.06)
			end
		end
		boite(vert, 0, 1.3, 0, 5.7, 0.3, 2.3, { 82, 60, 46 })
		for k = 0, 4 do
			local x, z, r = -2.1 + k * 1.05, alea(-0.35, 0.35), alea(0.72, 0.9)
			local c = plan["fleur" .. (k % 5 + 1)] or plan.fleur1
			massif(vert, fleurs, x, 1.55, z, r, nuance(plan.feuille, alea(0.8, 1.05)), c, alea, k)
		end
		return { bois, vert, fleurs }
	end)

	-- Aquarium du port : socle mouluré, montants, fond de sable ondulé, galets, algues en rubans et arche de roche.
	-- L'eau et les poissons sont posés par le jeu.
	ajouter("aquarium", function(plan)
		local roche, bois, fond, vert = chose(plan.matiere or "Slate"), chose("Wood"), chose("Sand"), chose(nil, 0.05)
		local loin, alea = U.loin(), A.hasard(plan.graine or 1)
		local C = { calcaire(plan.pierre, 2), plan.bois }
		boite(roche, 0, 0, 0, 24, 1.7, 12, C[1], 0.12)
		boite(roche, 0, 1.15, 0, 23, 0.9, 11, C[1], 0.1)
		boite(roche, 0, 1.75, 0, 23.6, 0.42, 11.6, C[1], 0.1)
		for _, x in { -10.6, 10.6 } do
			for _, z in { -4.6, 4.6 } do
				boite(bois, x, 6.6, z, 0.8, 9.6, 0.8, C[2], 0.12)
				if not loin then
					boite(bois, x, 2.3, z, 1.15, 0.8, 1.15, nuance(C[2], 0.85), 0.1)
					boite(bois, x, 10.9, z, 1.15, 0.6, 1.15, nuance(C[2], 0.85), 0.1)
				end
			end
		end
		boite(bois, 0, 11.45, 0, 22.6, 0.6, 10.4, nuance(C[2], 1.08), 0.1)
		boite(bois, 0, 11.95, 0, 24, 0.5, 11.8, nuance(C[2], 1.2), 0.12)

		local nx, nz = if loin then 6 else 30, if loin then 3 else 12
		local function sable(x, z)
			return 2.5
				+ 0.5 * bruit(x * 0.3 + 4, 1, z * 0.3)
				+ 0.05 * sin(x * 2.6 + z * 1.1 + 2 * bruit(x * 0.5, 3, z * 0.5))
		end
		nappe(fond, nz, nx, { 0, 1, 0 }, function(i, j)
			local x, z = (i / nx - 0.5) * 20.2, (j / nz - 0.5) * 8.2
			local y = sable(x, z)
			return { x, y, z }, nuance({ 232, 212, 166 }, 0.62 + 0.24 * (y - 1.5))
		end)

		-- arche de roche où passent les poissons, au fond
		local arche = {}
		for k = 0, 8 do
			local t = k / 8 * pi
			table.insert(
				arche,
				{ 1.6 + cos(t) * 2.7, 2.4 + sin(t) * 3.9, 1.7, 0.45 + 1.1 * bruit(k * 1.7, 2, 0) + 0.35 * abs(cos(t)) }
			)
		end
		tube(roche, arche, 0.8, calcaire(nuance(plan.pierre, 0.8), 7), if loin then 5 else 9, 1)
		for _ = 1, if loin then 4 else 16 do -- galets
			local x, z, r = alea(-9.4, 9.4), alea(-3.5, 3.5), alea(0.16, 0.42)
			boule(fond, x, sable(x, z), z, r, r * 0.62, r * 0.8, nuance({ 176, 168, 160 }, alea(0.6, 1.15)), 6)
		end

		for k, x in { -8.8, -5.6, -2.2, 5.2, 8.7 } do -- bouquets d'algues, chacun son espèce
			local z0 = if k % 2 == 0 then 1.9 else -1.6
			local teinte = ({ { 96, 172, 84 }, { 172, 82, 96 }, { 142, 168, 66 } })[k % 3 + 1]
			for q = 1, if loin then 2 else 7 do
				local a, phase = q * 2.39996, alea(0, 6)
				local bx, bz = x + cos(a) * 0.45, z0 + sin(a) * 0.45
				local haut = alea(3.2, 6.6)
				local large = if loin then 0.34 else 0.2
				local pts = {}
				for i = 0, if loin then 3 else 9 do
					local t = i / (if loin then 3 else 9)
					local ecart = t * 0.9 + 0.5 * sin(t * 8 + phase) * (0.3 + 0.7 * t)
					table.insert(pts, {
						math.clamp(bx + cos(a) * ecart, -9.9, 9.9),
						sable(bx, bz) - 0.15 + haut * t,
						math.clamp(bz + sin(a) * ecart * 0.7, -3.9, 3.9),
						large * 1.5 * sin(pi * (0.18 + 0.82 * t)) ^ 0.7 + 0.015,
						0.03,
					})
				end
				peau(vert, pts, {
					couleur = nuance(teinte, alea(0.75, 1.2)),
					cotes = if loin then 4 else 6,
					pas = 1,
				})
			end
		end
		return { roche, bois, fond, vert }
	end)

	-- Source chaude : eau bleue au cœur, turquoise, puis or et rouille au bord ; margelle et gradins de calcaire.
	ajouter("vasque", function(plan)
		local R, g = plan.rayon, plan.graine or 1
		local eau, roche = chose("Glass", 0.18, 0.12), chose("Limestone")
		local loin = U.loin()
		local tours = if loin then 18 else 48
		local fond = plan.couleur
		local TONS = {
			{ 0, nuance(fond, 0.5) },
			{ 0.4, nuance(fond, 0.8) },
			{ 0.66, nuance(fond, 1.12) },
			{ 0.8, { 150, 206, 150 } },
			{ 0.9, { 236, 196, 92 } },
			{ 1, { 206, 112, 54 } },
		}
		local function teinte(t)
			for k = 1, #TONS - 1 do
				local p, q = TONS[k], TONS[k + 1]
				if t <= q[1] then
					return U.meler(p[2], q[2], (t - p[1]) / (q[1] - p[1]))
				end
			end
			return TONS[#TONS][2]
		end
		-- contour irrégulier, qui se referme sans couture
		local function bord(a, e)
			return R * (1 + 0.07 * sin(a * 2 + g) + 0.045 * sin(a * 3 + g * 2.3 + e) + 0.02 * sin(a * 7 + g + e * 3))
		end
		local anneaux = if loin then 4 else 9
		nappe(eau, anneaux, tours, { 0, 1, 0 }, function(j, i)
			local t, a = i / anneaux, j / tours * 2 * pi
			local r = bord(a, 0) * 0.86 * t
			local x, z = cos(a) * r, sin(a) * r
			local v = math.clamp(t + 0.16 * (bruit(x * 0.5 + g, 1, z * 0.5) - 0.5) * t, 0, 1)
			return { x, 0.4, z }, teinte(v)
		end)
		-- { rayon, hauteur, vague propre à la marche }
		local MARCHES = {
			{ 0.85, 0.3, 0 },
			{ 0.88, 0.62, 0 },
			{ 0.95, 0.66, 0.2 },
			{ 0.98, 0.42, 0.3 },
			{ 1.08, 0.4, 1 },
			{ 1.105, 0.18, 1.1 },
			{ 1.21, 0.16, 2 },
			{ 1.25, -0.3, 2.1 },
		}
		nappe(roche, #MARCHES - 1, tours, { 0, 1, 0 }, function(j, i)
			local q, a = MARCHES[i + 1], j / tours * 2 * pi
			local r = bord(a, q[3]) * q[1]
			local x, z = cos(a) * r, sin(a) * r
			local b = bruit(x * 0.9 + g, q[1] * 9, z * 0.9)
			-- blanc sur l'arête, ocre dans les coulures
			local c = U.meler(
				{ 240, 230, 206 },
				{ 206, 150, 92 },
				lisse(0.35, 0.8, b) * (if i % 2 == 1 then 0.45 else 0.8)
			)
			return { x, q[2] + 0.06 * (b - 0.5), z }, c
		end)
		return { eau, roche }
	end)

	-- Nid de paille d'un enclos : brins tressés en couronne autour d'un coussin. Rayon 3, posé sur son socle.
	ajouter("nidpaille", function(plan)
		local paille, alea = chose("Wood"), A.hasard(plan.graine or 2)
		local c, loin = plan.couleur, U.loin()
		local coussin = {}
		for _, q in { { 0, 0.02 }, { 2.3, 0.02 }, { 2.2, 0.3 }, { 1.2, 0.14 }, { 0, 0.1 } } do
			table.insert(coussin, { q[2], q[1] })
		end
		tourner(paille, 0, 0, coussin, nuance(c, 0.92), if loin then 10 else 20, 1)
		if loin then
			anneau(paille, 0, 0.42, 0, 2.55, 0.42, nuance(c, 0.86), "y", 18)
			return { paille }
		end
		for k = 0, 35 do
			local a, rang = k * 2.39996, k % 4
			local R, y = 2.72 - rang * 0.13 + alea(-0.16, 0.16), 0.16 + rang * 0.2 + alea(-0.06, 0.06)
			local ouvre, sens = alea(0.42, 0.7), if k % 2 == 0 then 1 else -1
			local pts = {}
			for q = -2, 2 do
				local b = a + q / 2 * ouvre
				local ecart = R + sens * q * alea(0.05, 0.13)
				table.insert(
					pts,
					{ cos(b) * ecart, math.max(0.1, y + q * sens * 0.05), sin(b) * ecart, 0.13 - abs(q) * 0.025 }
				)
			end
			tube(paille, pts, 0.12, nuance(c, alea(0.66, 1.16)), 4, 1)
		end
		for k = 0, 21 do -- brins qui dépassent
			local a, r = k * 2.39996, alea(2.2, 2.8)
			local b = a + alea(-0.5, 0.5)
			local l = alea(0.5, 0.9)
			tube(paille, {
				{ cos(a) * r, 0.55, sin(a) * r, 0.05 },
				{ cos(a) * r + cos(b) * l, 0.7 + alea(0, 0.35), sin(a) * r + sin(b) * l, 0.02 },
			}, 0.05, nuance(c, alea(0.9, 1.25)), 3, 1)
		end
		return { paille }
	end)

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
		porte(bois, fer, 0, 4.2, rayon(1.2) - 0.02, 3.4, 6, b)
		for _, x in { -2.2, 2.2 } do -- encadrement de pierre, qui rattrape la pente du mur
			for q = 0, 3 do
				local y = 1.2 + q * 1.62
				boite(
					mur,
					x,
					y + 0.8,
					-6.9,
					if q % 2 == 0 then 1 else 0.75,
					1.56,
					1.5,
					nuance(plan.pierre, 0.9 + 0.08 * q),
					0.1
				)
			end
		end
		boite(mur, 0, 8.05, -6.7, 6, 0.95, 2, nuance(plan.pierre, 1.06), 0.14)
		boite(mur, 0, 0.75, -8.1, 4.6, 0.7, 1.8, nuance(plan.pierre, 0.96), 0.12)
		for k = 0, 2 do
			local y = ({ 5.4, 15.4, 21.6 })[k + 1]
			local p, dehors = baie(bois, ({ 2.3, 0.7, 2.9 })[k + 1], y, rayon(y) + 0.12, 2, 2.7, b)
			poutre(toit, p(0, -1.3, 0.02), p(0, 1.3, 0.02), 2, 0.24, { 58, 74, 92 }, dehors, 0.02) -- carreaux
			poutre(bois, p(0, -1.3, 0.2), p(0, 1.3, 0.2), 0.16, 0.16, nuance(b, 1.2), dehors, 0.02)
			poutre(bois, p(-1, 0.2, 0.2), p(1, 0.2, 0.2), 0.16, 0.16, nuance(b, 1.2), dehors, 0.02)
			for _, x in { -1.75, 1.75 } do -- volets ouverts
				poutre(bois, p(x, -1.3, 0), p(x, 1.3, 0), 1.1, 0.24, { 74, 112, 128 }, dehors, 0.05)
				for _, dy in { -0.8, 0.8 } do
					poutre(
						bois,
						p(x - 0.45, dy, 0.16),
						p(x + 0.45, dy, 0.16),
						0.22,
						0.12,
						{ 56, 88, 102 },
						dehors,
						0.02
					)
				end
			end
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
		local function calotte(t) -- rayon et hauteur du toit, t : 0 au bord, 1 à la pointe
			return 5.55 * (1 - t) ^ 0.72 + 0.1, 28.9 + 7.4 * t
		end
		local rangs, alea = {}, A.hasard(4)
		for k = 0, 6 do
			local r, y = calotte(k / 6)
			table.insert(rangs, { 0, y, 0, r, r })
		end
		peau(toit, rangs, { cotes = 24, pas = 1, bout = 0, couleur = nuance(plan.toit, if loin then 0.9 else 0.5) })
		if not loin then
			for k = 0, 8 do -- bardeaux un par un, les joints décalés
				local r0, y0 = calotte(k / 9 - 0.012)
				local r1, y1 = calotte(math.min(0.995, (k + 1.12) / 9))
				local nb = max(6, floor(r0 * 5))
				for q = 0, nb - 1 do
					local a0 = (q + k % 2 / 2) * 2 * pi / nb
					local a1 = a0 + 2 * pi / nb - 0.03 / max(0.4, r0)
					local e, bas = 0.16 + alea(0, 0.1), y0 - alea(0, 0.12)
					local function coin(angle, r, y)
						return { sin(angle) * r, y, cos(angle) * r }
					end
					local g, d = coin(a0, r0 + e, bas), coin(a1, r0 + e, bas)
					local g2, d2 = coin(a0, r1 + 0.05, y1), coin(a1, r1 + 0.05, y1)
					local gris, m = nuance(plan.toit, alea(0.82, 1.36)), (a0 + a1) / 2
					facette(toit, gris, sin(m), 0.7, cos(m), g, d, d2, g2)
					facette(toit, nuance(gris, 0.6), 0, -1, 0, g, d, coin(a1, r0 - 0.1, y0), coin(a0, r0 - 0.1, y0))
				end
			end
			tourner(fer, 0, 0, { { 36, 0.5 }, { 36.5, 0.42 }, { 36.7, 0.14 }, { 37.6, 0.1 } }, { 62, 60, 64 }, 10)
		end
		tube(bois, { { 0, 26, -3 }, { 0, 26, -8.2 } }, 0.62, veine(nuance(b, 0.8), 2), 12, 1)
		return { mur, bois, toit, fer }
	end)

	-- Chevalement de mine : tour de bois au-dessus du puits, jambes de force, benne, treuil et fanion.
	-- Sa grande roue (« molette ») est un objet à part : elle tourne. Haut de 40, l'axe à y = 36.
	ajouter("chevalement", function(plan)
		local bois, fer, pierre = chose("Wood"), chose("CorrodedMetal"), chose("Cobblestone")
		local toile, minerai, lampe = chose("Fabric"), chose("Slate", 0.15), chose("Neon")
		local b, gris, loin = plan.bois, { 74, 72, 76 }, U.loin()
		local function pied(y) -- demi-écart des quatre montants à cette hauteur
			return 5 - 2.6 * y / 33
		end
		for _, dx in { -1, 1 } do
			for _, dz in { -1, 1 } do
				poutre(
					bois,
					{ dx * pied(-0.6), -0.6, dz * pied(-0.6) },
					{ dx * pied(33), 33, dz * pied(33) },
					1,
					1,
					veine(b, dx + dz * 3),
					nil,
					0.12
				)
				boite(pierre, dx * pied(0), 0.1, dz * pied(0), 2, 1.6, 2, nuance(plan.pierre, 0.95), 0.15)
			end
			-- jambe de force, vers l'arrière, et ses entretoises
			poutre(bois, { dx * 4.4, -0.6, 13.5 }, { dx * 2.3, 34, 2.4 }, 1, 1, veine(nuance(b, 1.06), dx), nil, 0.12)
			boite(pierre, dx * 4.4, 0.1, 13.4, 2, 1.6, 2, nuance(plan.pierre, 0.9), 0.15)
		end
		for _, y in { 11, 22 } do -- entretoises entre les deux jambes de force
			local t = (y + 0.6) / 34.6
			local x, z = 4.4 - 2.1 * t, 13.5 - 11.1 * t
			poutre(bois, { -x - 0.5, y, z }, { x + 0.5, y, z }, 0.6, 0.6, veine(nuance(b, 0.92), y))
			for _, dx in { -1, 1 } do
				poutre(bois, { dx * x, y, z }, { dx * pied(y), y, pied(y) }, 0.5, 0.5, veine(nuance(b, 0.96), y + dx))
			end
		end
		local etages = { 9, 17, 25, 33 }
		for rang, y in etages do
			local e, bas = pied(y), etages[rang - 1]
			for _, d in { -1, 1 } do
				poutre(bois, { -e - 0.6, y, d * e }, { e + 0.6, y, d * e }, 0.7, 0.8, veine(nuance(b, 0.9), y + d))
				poutre(bois, { d * e, y, -e - 0.6 }, { d * e, y, e + 0.6 }, 0.7, 0.8, veine(nuance(b, 0.94), y - d))
				if bas then -- croix de Saint-André
					local f = pied(bas)
					for _, s in { -1, 1 } do
						local teinte = veine(nuance(b, 1.08), y + s + d)
						poutre(bois, { -s * f, bas, d * f }, { s * e, y, d * e }, 0.36, 0.5, teinte)
						poutre(bois, { d * f, bas, -s * f }, { d * e, y, s * e }, 0.36, 0.5, teinte)
					end
				end
			end
		end
		-- plate-forme de la molette, garde-corps, paliers
		for k = -3, 3 do
			if k ~= 0 then
				boite(bois, k * 0.98, 33.7, 0, 0.9, 0.3, 7.4, veine(nuance(b, 1.15), k), 0.04)
			end
		end
		for _, d in { -1, 1 } do
			poutre(bois, { d * 1.15, 33.8, -2.6 }, { d * 1.15, 36.2, 0 }, 0.6, 0.6, veine(b, d))
			poutre(bois, { d * 1.15, 33.8, 2.6 }, { d * 1.15, 36.2, 0 }, 0.6, 0.6, veine(b, d + 2))
			boite(fer, d * 1.15, 36.1, 0, 0.8, 0.9, 1.3, gris, 0.12)
			for _, z in { -3.5, 0, 3.5 } do
				poutre(bois, { d * 3.3, 33.7, z }, { d * 3.3, 36.4, z }, 0.26, 0.26, b)
			end
			poutre(bois, { d * 3.3, 36.3, -3.7 }, { d * 3.3, 36.3, 3.7 }, 0.28, 0.24, nuance(b, 1.1))
			poutre(bois, { d * 3.3, 35.1, -3.7 }, { d * 3.3, 35.1, 3.7 }, 0.2, 0.2, nuance(b, 1.05))
		end
		-- margelle du puits et trou noir
		anneau(pierre, 0, 0.6, 0, 3, 0.75, nuance(plan.pierre, 1.05), "y", 20)
		tourner(pierre, 0, 0, { { 0.12, 2.9 }, { 0.2, 2.8 }, { 0.22, 0.05 } }, { 16, 14, 16 }, 16)
		-- câble : de la benne à la roue, puis de la roue au treuil
		tube(fer, { { 0, 8.4, -3.2 }, { 0, 36.2, -3.2 } }, 0.1, { 40, 38, 40 }, 5, 1)
		tube(fer, { { 0, 37.6, 2.8 }, { 0, 2.6, 11.6 } }, 0.1, { 40, 38, 40 }, 5, 1)
		-- benne pleine de minerai
		tourner(
			fer,
			0,
			-3.2,
			{ { 3.4, 0.2 }, { 3.5, 1 }, { 5.6, 1.35 }, { 5.8, 1.45 }, { 5.85, 1.2 }, { 5.4, 1.1 } },
			{ 122, 84, 62 },
			16
		)
		for _, d in { -1, 1 } do
			tube(fer, { { d * 1.35, 5.7, -3.2 }, { d * 0.9, 7.4, -3.2 }, { 0, 8.4, -3.2 } }, 0.1, gris, 6, 2)
		end
		for k = 0, 4 do
			local a = k * 1.26
			boule(minerai, cos(a) * 0.6, 5.8 + (k % 2) * 0.25, -3.2 + sin(a) * 0.6, 0.6, 0.5, 0.55, plan.couleur, 7)
		end
		-- treuil à l'arrière : tambour, flasques, manivelle
		tube(bois, { { -1.5, 2.4, 11.8 }, { 1.5, 2.4, 11.8 } }, 0.95, veine(nuance(b, 1.12), 7), 14, 1)
		for _, d in { -1, 1 } do
			tube(fer, { { d * 1.5, 2.4, 11.8 }, { d * 1.7, 2.4, 11.8 } }, 1.5, gris, 16, 1)
			boite(bois, d * 2, 1.2, 11.8, 0.5, 2.8, 1.4, veine(b, d), 0.06)
		end
		if not loin then
			tube(
				fer,
				{ { 2, 2.4, 11.8 }, { 2.8, 2.4, 11.8 }, { 2.8, 3.9, 11.8 }, { 3.6, 3.9, 11.8 } },
				0.13,
				gris,
				6,
				1
			)
			for k = 0, 26 do -- échelle sur le côté droit
				local y = 1 + k * 1.2
				local x = pied(y) + 0.75
				poutre(bois, { x, y, -0.7 }, { x, y, 0.7 }, 0.16, 0.16, nuance(b, 1.2))
			end
			for _, z in { -0.7, 0.7 } do
				poutre(bois, { pied(0) + 0.75, 0, z }, { pied(33) + 0.75, 33.6, z }, 0.2, 0.2, nuance(b, 1.1))
			end
		end
		-- lanternes, et le fanion couleur du minerai : on sait de loin quelle veine c'est
		for _, d in { -1, 1 } do
			boule(lampe, d * (pied(9) + 0.2), 8, -pied(9) - 0.7, 0.34, 0.46, 0.34, { 255, 206, 120 }, 8)
		end
		tube(bois, { { -3.3, 36.2, -3.5 }, { -3.3, 43.4, -3.5, 0.08 } }, 0.15, nuance(b, 1.2), 7, 1)
		A.nappe(toile, 10, 5, 0.06, plan.couleur, function(u, v)
			return -3.3 - u * 4.6, 43 - v * 2.6 * (1 - u * 0.45) - u * 0.5, -3.5 + 0.35 * sin(u * 7) * u
		end)
		return { bois, fer, pierre, toile, minerai, lampe }
	end)

	-- Roue du chevalement, debout, centrée sur l'origine : elle tourne autour de X.
	ajouter("molette", function(plan)
		local fer, gris = chose("Metal"), { 86, 84, 90 }
		anneau(fer, 0, 0, 0, 3.2, 0.26, gris, "x", 28)
		for _, d in { -1, 1 } do -- les deux joues de la gorge où passe le câble
			anneau(fer, d * 0.24, 0, 0, 3.42, 0.13, plan.couleur, "x", 28)
		end
		tube(fer, { { -0.95, 0, 0 }, { 0.95, 0, 0 } }, 0.5, nuance(gris, 0.8), 12, 1)
		for k = 0, 7 do
			local a = k * pi / 4
			tube(fer, { { 0, sin(a) * 0.4, cos(a) * 0.4 }, { 0, sin(a) * 3.1, cos(a) * 3.1 } }, 0.14, gris, 6, 1)
		end
		return { fer }
	end)

	-- Tête de dragon des faîtages nordiques : long cou courbé vers +X.
	ajouter("figure", function(plan)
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
		}, n, 20, 2)
		for _, x in { -0.62, 0.62 } do -- fourche
			tube(fonte, { { 0, 3.5, 0 }, { x, 3.7, 0 }, { x, 4.5, 0 } }, 0.12, n, 10, 4)
			boule(fonte, x, 4.5, 0, 0.2, 0.2, 0.2, n, 12)
		end
		local function au(t, r) -- point de l'axe, incliné vers le bas à l'avant
			return { 0, 4.55 - t * 0.12, -t, r }
		end
		local nb = 22
		tube(laiton, { au(-1.5, 0.3), au(1.3, 0.38) }, 0.36, l, nb, 1)
		tube(laiton, { au(1.2, 0.46), au(1.86, 0.5) }, 0.48, { 74, 52, 40 }, nb, 1) -- gaine de cuir
		tube(laiton, { au(-1.95, 0.24), au(-1.8, 0.2), au(-1.45, 0.22) }, 0.2, { 44, 42, 44 }, nb, 1)
		for _, q in { { -1.42, 0.37 }, { 0.2, 0.42 }, { 1.12, 0.5 } } do
			tube(laiton, { au(q[1], q[2]), au(q[1] + 0.13, q[2]) }, q[2], nuance(l, 1.18), nb, 1)
		end
		-- la bague avant, plate, et la lentille bombée posée devant (un tube fermerait la bague par un dôme)
		local devant = au(1.97)
		peau(laiton, {
			{ 0, devant[2] + 0.016, devant[3] + 0.13, 0.56, 0.56 },
			{ 0, devant[2], devant[3], 0.56, 0.56 },
		}, { couleur = nuance(l, 1.18), cotes = nb, pas = 1, bout = 0.02 })
		boule(verre, 0, devant[2], devant[3] - 0.02, 0.45, 0.45, 0.1, { 96, 142, 178 }, nb)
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

	--[[
		Pyramide à degrés, posée étage par étage (lib/batir, B.temple). Une assise = une rangée de pierres
		autour d'un rectangle ; chaque pierre a sa teinte et avance un peu plus ou un peu moins que sa voisine.
	]]
	local function versCote(cote, x, y, z) -- z : vers l'extérieur du côté (0 = devant, -Z)
		local ca, sa = cos(cote * pi / 2), sin(cote * pi / 2)
		return { x * ca - z * sa, y, -x * sa - z * ca }
	end
	local function joints(long, pas, alea) -- coupe une longueur en pierres inégales
		local n = math.max(1, floor(long / pas + 0.5))
		local t = { -long / 2 }
		for k = 1, n - 1 do
			table.insert(t, -long / 2 + long * (k + alea(-0.22, 0.22)) / n)
		end
		table.insert(t, long / 2)
		return t
	end
	-- Assise de pierres chanfreinées (corniche, linteau) : lx × lz hors tout, `prof` d'épaisseur.
	local function assise(m, lx, lz, y0, y1, prof, pas, teinte, alea)
		local loin = U.loin()
		for cote = 0, 3 do
			local long, bord = if cote % 2 == 0 then lx else lz, (if cote % 2 == 0 then lz else lx) / 2
			local t = joints(long - (if cote % 2 == 0 then 0 else prof * 2), if loin then 1000 else pas, alea)
			for k = 1, #t - 1 do
				local d = bord - prof / 2 + (if loin then 0 else alea(0, 0.12))
				local j = if loin then 0 else 0.04
				local y = (y0 + y1) / 2
				poutre(
					m,
					versCote(cote, t[k] + j, y, d),
					versCote(cote, t[k + 1] - j, y, d),
					prof,
					y1 - y0,
					teinte(),
					nil,
					0.12
				)
			end
		end
	end
	-- Masque de pierre, face vers l'extérieur du côté, 5 de large.
	local function masque(m, cote, y, z, c)
		local function bloc(x, dy, l, h, d, e, teinte)
			poutre(
				m,
				versCote(cote, x * 1.3, y + dy * 1.12, z - 0.3),
				versCote(cote, x * 1.3, y + dy * 1.12, z + d * 1.4),
				l * 1.3,
				h * 1.12,
				nuance(c, teinte),
				nil,
				e
			)
		end
		bloc(0, 0, 5.4, 3.9, 0.12, 0.08, 0.72) -- fond
		bloc(0, 1.55, 4.6, 0.55, 0.62, 0.12, 1.05) -- coiffe
		for k = -2, 2 do
			bloc(k * 0.9, 1.98, 0.62, 0.7, 0.46, 0.12, 0.98 + 0.06 * (k % 2))
		end
		bloc(0, 0.35, 0.95, 1.9, 0.95, 0.24, 1.08) -- nez
		bloc(0, -0.45, 1.6, 0.6, 1.05, 0.22, 1.02)
		for _, d in { -1, 1 } do
			bloc(d * 1.25, 0.55, 1.3, 1.1, 0.5, 0.2, 1.1) -- œil
			bloc(d * 1.15, 0.45, 0.55, 0.62, 0.66, 0.2, 0.55)
			bloc(d * 1.3, 1.12, 1.6, 0.34, 0.75, 0.1, 0.95) -- sourcil
			bloc(d * 2.4, 0.2, 0.75, 1.5, 0.42, 0.2, 1.04) -- boucle d'oreille
			bloc(d * 2.4, 0.2, 0.32, 0.6, 0.56, 0.1, 0.6)
			bloc(d * 1, -1.45, 0.4, 0.8, 0.72, 0.12, 1.16) -- crocs
		end
		bloc(0, -1.25, 3.3, 0.95, 0.4, 0.12, 0.6) -- gueule
		bloc(0, -1.78, 3.5, 0.34, 0.66, 0.12, 1)
	end
	-- Un étage. taille : côté du bloc ; décor 1 : niches et masque, 0 : frise de grecques ; pied : touche le sol.
	ajouter("gradin", function(plan)
		local m = chose("Limestone")
		local c, T, loin, alea = plan.couleur, plan.taille, U.loin(), A.hasard(plan.graine or 1)
		local R = T / 2
		local function teinte()
			local ici = nuance(c, alea(0.8, 1.1))
			return if plan.mousse and alea() < 0.3 then meler(ici, { 104, 126, 66 }, alea(0.2, 0.62)) else ici
		end
		boite(m, 0, 3.05, 0, T - 0.7, 6.1, T - 0.7, nuance(c, 0.42)) -- le noyau, vu au fond des joints
		boite(m, 0, 6.4, 0, T - 2, 1.14, T - 2, nuance(c, 0.6))
		local rangs = if plan.pied then { 0.6, 2.4, 4.2, 6.15 } else { 0.9, 2.6, 4.3, 6.15 }
		if loin then
			rangs = { 0.6, 6.15 }
		end
		for cote = 0, 3 do
			local n, u = versCote(cote, 0, 0, 1), versCote(cote, 1, 0, 0)
			for r = 1, #rangs - 1 do
				local y0, y1 = rangs[r], rangs[r + 1] - (if loin then 0 else 0.06)
				local frise = r == 2 and not loin
				local t = joints(T, if loin then math.min(12, T / 5) else 3.6, alea)
				for k = 1, #t - 1 do
					local x0, x1 = t[k], t[k + 1] - (if loin then 0 else 0.06)
					if cote == 0 and x0 > -7 and x1 < 7 then
						continue -- derrière l'escalier
					end
					local e = if loin then 0 else alea(0, 0.24)
					local e0, e1 = e + 0.34 * (1 - y0 / 6), e + 0.34 * (1 - y1 / 6)
					local ici = teinte()
					local a, b = versCote(cote, x0, y0, R + e0), versCote(cote, x1, y0, R + e0)
					local d, g = versCote(cote, x1, y1, R + e1), versCote(cote, x0, y1, R + e1)
					facette(m, ici, n[1], 0, n[3], a, b, d, g)
					if not loin then
						local d2, g2 = versCote(cote, x1, y1, R - 0.4), versCote(cote, x0, y1, R - 0.4)
						facette(m, nuance(ici, 1.06), 0, 1, 0, g, d, d2, g2)
						facette(m, nuance(ici, 0.8), u[1], 0, u[3], b, d, d2, versCote(cote, x1, y0, R - 0.4))
						facette(m, nuance(ici, 0.8), -u[1], 0, -u[3], a, g, g2, versCote(cote, x0, y0, R - 0.4))
					end
				end
				-- pierres d'angle, une longue et une courte
				if not loin then
					local l = if r % 2 == 0 then 2 else 2.9
					local q = versCote(cote, R - l / 2 + 0.42, (y0 + y1) / 2, R - 1)
					poutre(
						m,
						versCote(cote, R - l + 0.42, q[2], R - 0.6),
						versCote(cote, R + 0.42, q[2], R - 0.6),
						2,
						y1 - y0,
						teinte(),
						nil,
						0.14
					)
				end
				if frise and cote > 0 then
					local y = (y0 + y1) / 2
					if plan.decor == 1 then
						for k = -1, 1 do
							if k == 0 and T > 24 then
								masque(m, cote, 3.6, R + 0.3, c)
								continue
							end
							local x = k * T / 3.3 -- niche : fond sombre, montants, linteau, seuil
							local function pave(dx, dy, l, h, d, v)
								poutre(
									m,
									versCote(cote, x + dx, 3.5 + dy, R - 0.2),
									versCote(cote, x + dx, 3.5 + dy, R + d),
									l,
									h,
									nuance(c, v),
									nil,
									0.08
								)
							end
							pave(0, 0, 2.5, 3.6, 0.36, 0.2)
							pave(-1.5, 0, 0.7, 3.7, 0.72, 1.02)
							pave(1.5, 0, 0.7, 3.7, 0.72, 1.06)
							pave(0, 2.1, 4.4, 0.65, 0.95, 1.1)
							pave(0, -2, 4, 0.45, 0.9, 1)
							pave(0, 1.45, 1.4, 0.5, 0.6, 0.9)
						end
					else -- grecques à degrés entre deux filets
						local nb = floor((T - 5) / 3.4)
						for _, dy in { -1.08, 1.08 } do
							poutre(
								m,
								versCote(cote, -nb * 1.7, y + dy, R + 0.36),
								versCote(cote, nb * 1.7, y + dy, R + 0.36),
								0.4,
								0.26,
								nuance(c, 1.08),
								nil,
								0.08
							)
						end
						for k = 0, nb - 1 do
							local x = (k - (nb - 1) / 2) * 3.4
							for _, q in
								{
									{ -1.05, -0.5, 1, 0.5 },
									{ -0.55, 0, 1, 0.5 },
									{ 0.3, 0.55, 1.9, 0.42 },
									{ 1.08, 0, 0.42, 0.7 },
								}
							do
								poutre(
									m,
									versCote(cote, x + q[1], y + q[2], R),
									versCote(cote, x + q[1], y + q[2], R + 0.5),
									q[3],
									q[4],
									nuance(c, 1.12),
									nil,
									0.08
								)
							end
						end
					end
				end
			end
			-- dallage de la terrasse
			if not loin then
				for r = 0, (if plan.sommet then 3 else 1) do
					local d1 = R - 1.15 - r * 1.75
					local t = joints(d1 * 2, 2.9, alea)
					for k = 1, #t - 1 do
						local x0, x1 = t[k] + 0.05, t[k + 1] - 0.05
						local d0 = d1 - 1.67
						local y = 7 + alea(0, 0.05)
						local g0, g1 = math.max(x0, -d0), math.min(x1, d0)
						facette(
							m,
							teinte(),
							0,
							1,
							0,
							versCote(cote, x0, y, d1),
							versCote(cote, x1, y, d1),
							versCote(cote, math.max(g1, g0 + 0.05), y, d0),
							versCote(cote, g0, y, d0)
						)
					end
				end
			end
		end
		assise(m, T + 1.2, T + 1.2, 6.15, 7.05, 1.75, 3.4, function()
			return nuance(teinte(), 1.12)
		end, alea)
		if plan.mousse and not loin then -- touffes d'herbe dans les joints de la terrasse
			for _ = 1, floor(T / 5) do
				local cote, x = floor(alea(0, 3.99)), alea(-R + 1, R - 1)
				local q = versCote(cote, x, 6.98, R - alea(3.4, 4.1))
				for k = 0, 5 do
					local a, h = k * 1.05 + x, alea(0.5, 1.1)
					local dx, dz = sin(a), cos(a)
					local a1 = { q[1] - dz * 0.09, q[2], q[3] + dx * 0.09 }
					local a2 = { q[1] + dz * 0.09, q[2], q[3] - dx * 0.09 }
					local haut = { q[1] + dx * h * 0.5, q[2] + h, q[3] + dz * h * 0.5 }
					local brin = nuance({ 104, 132, 62 }, alea(0.8, 1.25))
					facette(m, brin, dx, 0.4, dz, a1, a2, haut)
					facette(m, brin, -dx, -0.4, -dz, a1, a2, haut)
				end
			end
		end
		return { m }
	end)

	-- Le grand escalier de la pyramide : marches usées, joues maçonnées, rampes en corps de serpent.
	ajouter("degres", function(plan)
		local m, loin, alea = chose("Limestone"), U.loin(), A.hasard(5)
		local c = plan.couleur
		local function teinte()
			local ici = nuance(c, alea(0.86, 1.14))
			return if plan.mousse and alea() < 0.2 then meler(ici, { 104, 126, 66 }, alea(0.15, 0.5)) else ici
		end
		for k = 0, 35 do
			local y, z = 0.5 + k, -36.5 + k * 0.66
			local t = joints(12.2, if loin then 100 else 4, alea)
			for i = 1, #t - 1 do
				local j = if loin then 0 else 0.03
				poutre(m, { t[i] + j, y - alea(0, 0.05), z }, { t[i + 1] - j, y, z }, 2.4, 1.05, teinte(), nil, 0.1)
			end
		end
		for etage = 0, 5 do -- joues : du rampant jusqu'au mur de la pyramide
			local fond = -(29.8 - 4.3 * etage)
			local nb = if loin then 1 else 3
			for r = 0, nb - 1 do
				local y0, y1 = max(-0.8, -1 + 6 * etage + r * 6 / nb), -1 + 6 * etage + (r + 1) * 6 / nb
				local z0 = -37.2 + (y0 + y1) / 2 * 0.664
				for _, x in { -7.2, 7.2 } do
					poutre(
						m,
						{ x, (y0 + y1) / 2, z0 },
						{ x, (y0 + y1) / 2, fond },
						2,
						y1 - y0 - 0.05,
						teinte(),
						nil,
						0.1
					)
				end
			end
		end
		boite(m, 0, 34.5, -10.9, 12.2, 1, 5, nuance(c, 1.04)) -- palier du haut
		local nb = if loin then 6 else 15
		for _, x in { -7.2, 7.2 } do
			local function rampe(t, e)
				return { x, 0.8 + 35.8 * t + e * 0.555, -37.5 + 23.9 * t - e * 0.832 }
			end
			for k = 0, nb - 1 do
				local a, b = k / nb, (k + 1) / nb - (if loin then 0 else 0.0015)
				poutre(m, rampe(a, 0), rampe(b, 0), 2.2, 2.2, teinte(), { 0, 0.555, -0.832 }, 0.16)
				if not loin then -- écailles en relief
					for i = 0, 1 do
						local u = a + (0.27 + 0.48 * i) / nb
						for _, dx in { -0.5, 0.5 } do
							local p, q = rampe(u - 0.012, 1.1), rampe(u + 0.012, 1.1)
							p[1] += dx
							q[1] += dx
							poutre(m, p, q, 0.72, 0.36, nuance(c, alea(1, 1.2)), { 0, 0.555, -0.832 }, 0.16)
						end
					end
				end
			end
		end
		return { m }
	end)

	-- Le petit temple du sommet : piliers sculptés, linteau, toit en gradins, crête ajourée, autel.
	ajouter("naos", function(plan)
		local m, loin, alea = chose("Limestone"), U.loin(), A.hasard(3)
		local c = plan.couleur
		local function teinte()
			local ici = nuance(c, alea(0.88, 1.12))
			return if plan.mousse and alea() < 0.2 then meler(ici, { 104, 126, 66 }, alea(0.15, 0.5)) else ici
		end
		boite(m, 0, 0.2, 0, 15.6, 0.4, 13.6, nuance(c, 0.94))
		for _, x in { -6, 6 } do
			for _, z in { -5, 5 } do
				local n = if loin then 1 else 4
				for k = 0, n - 1 do
					local e = if loin then 2.4 else 2.36 + alea(0, 0.16)
					boite(m, x, 0.4 + (k + 0.5) * 9 / n, z, e, 9 / n - 0.05, e, teinte(), 0.14)
				end
				boite(m, x, 0.75, z, 3, 0.7, 3, nuance(c, 1.04), 0.14)
				boite(m, x, 9.1, z, 3, 0.7, 3, nuance(c, 1.08), 0.14)
				if not loin then -- glyphes : un cadre, un disque, deux barres
					for cote = 0, 3 do
						local function relief(dx, y, l, h, d, v)
							local a, b = versCote(cote, dx, y, 1), versCote(cote, dx, y, 1.2 + d)
							poutre(
								m,
								{ a[1] + x, a[2], a[3] + z },
								{ b[1] + x, b[2], b[3] + z },
								l,
								h,
								nuance(c, v),
								nil,
								0.07
							)
						end
						relief(0, 5.6, 1.9, 2.6, 0.1, 0.7)
						relief(0, 6, 1.1, 1.1, 0.26, 1.12)
						relief(0, 6, 0.44, 0.44, 0.38, 0.55)
						relief(-0.5, 4.8, 0.7, 0.3, 0.26, 1.1)
						relief(0.5, 4.8, 0.7, 0.3, 0.26, 1.1)
						relief(0, 3, 1.5, 0.3, 0.2, 1.08)
						relief(0, 2.5, 1.1, 0.3, 0.2, 1.08)
						relief(0, 2, 0.7, 0.3, 0.2, 1.08)
					end
				end
			end
		end
		-- linteau, frise de disques, corniche, puis le toit qui se resserre
		boite(m, 0, 10.4, 0, 16, 1.9, 14, nuance(c, 0.62))
		assise(m, 17, 15, 9.45, 10.35, 1.4, 3.2, teinte, alea)
		assise(m, 16.6, 14.6, 10.35, 11.35, 1, 2.6, teinte, alea)
		assise(m, 17.8, 15.8, 11.35, 11.95, 1.6, 3.4, function()
			return nuance(teinte(), 1.08)
		end, alea)
		if not loin then
			for cote = 0, 3 do
				local long, bord = if cote % 2 == 0 then 16 else 14, if cote % 2 == 0 then 7.3 else 8.3
				local nb = floor(long / 1.9)
				for k = 0, nb - 1 do
					local x = (k - (nb - 1) / 2) * 1.9
					local p, q = versCote(cote, x, 10.85, bord - 0.2), versCote(cote, x, 10.85, bord + 0.34)
					tube(m, { p, q }, 0.36, nuance(c, 1.14), 8, 1)
				end
			end
		end
		for k = 0, 2 do
			local lx, lz = 15.4 - k * 2.3, 13 - k * 2.6
			boite(m, 0, 12.35 + k * 0.85, 0, lx - 1, 0.86, lz - 1, nuance(c, 0.7))
			assise(m, lx, lz, 11.95 + k * 0.85, 12.78 + k * 0.85, 1.7, 2.8, teinte, alea)
		end
		-- crête ajourée
		for rang = 0, 3 do
			local nb = 7 - rang
			local y = 14.5 + rang * 1.25
			boite(m, 0, y + 1.1, 0, nb * 1.55 + 0.5, 0.36, 1.5 - rang * 0.12, teinte(), 0.1)
			for k = 0, nb - 1 do
				local x = (k - (nb - 1) / 2) * 1.55
				boite(m, x, y + 0.42, 0, 0.72, 1.02, 1.2 - rang * 0.12, teinte(), 0.1)
			end
		end
		for k = -1, 1 do
			boite(m, k * 2.1, 19.9, 0, 0.9, 0.9 + (if k == 0 then 0.7 else 0), 0.8, nuance(c, 1.1), 0.14)
		end
		-- autel et sa coupe de feu
		boite(m, 0, 0.7, 3, 5.6, 0.6, 3.6, nuance(c, 0.92), 0.12)
		boite(m, 0, 1.75, 3, 4.4, 1.6, 2.5, nuance(c, 1.04), 0.14)
		boite(m, 0, 2.95, 3, 5.4, 0.8, 3.4, nuance(c, 1.12), 0.16)
		tourner(
			m,
			0,
			3,
			{ { 3.3, 0.6 }, { 3.6, 0.9 }, { 4.1, 1.5 }, { 4.3, 1.55 }, { 4.3, 1.3 }, { 4, 0.9 } },
			nuance(c, 0.66),
			if loin then 8 else 16
		)
		return { m }
	end)

	return Chair
end
