--[[
	Les gens : visage sculpté, cheveux, barbes, vêtements, mains à cinq doigts, coudes et genoux.

	Module PUR, comme Chair : `require(Gens)(Chair)` lui ajoute le genre « humain ».

	Plan : peau, haut, bas, cheveux (couleurs) et, au choix :
	  coiffure 1 court · 2 long · 3 chignon · 4 court et barbe · 5 queue de cheval · 6 bouclé
	           7 carré · 8 deux tresses · 9 crâne dégarni · 10 mèches relevées
	  barbe 1 (pleine) ou 2 (courte) ; silhouette 1 ou 2 ; enfant 1 ; age 1 ; lunettes 1 ; k (taille)
	  tenue pull · chemise · veste · robe · salopette ; manches courtes ; short 1 ; bottes 1 ; sac 1
	  chemise (couleur sous la veste), tablier, manteau, echarpe, chapeau, bonnet, casque, masque
	  yeux, chaussures (couleurs), carrure, poseBras (les mains tiennent quelque chose)
]]

return function(Chair)
	local U = Chair.outils
	local bruit, meler, nuance, lisse = U.bruit, U.meler, U.nuance, U.lisse
	local membre, peau, boule, paupiere = U.membre, U.peau, U.boule, U.paupiere
	local NOIR = U.NOIR
	local min, max, abs, sqrt = math.min, math.max, math.abs, math.sqrt
	local sin, cos, pi, exp = math.sin, math.cos, math.pi, math.exp

	-- Crâne et visage, menton en 0, sommet en 1 : hauteur, demi-largeur, avant, arrière.
	local CRANE = {
		{ 0, 0.06, -0.3, -0.17 },
		{ 0.03, 0.125, -0.35, -0.08 },
		{ 0.075, 0.175, -0.375, 0 },
		{ 0.13, 0.212, -0.38, 0.08 },
		{ 0.165, 0.232, -0.38, 0.125 },
		{ 0.19, 0.245, -0.38, 0.155 },
		{ 0.21, 0.254, -0.38, 0.175 },
		{ 0.232, 0.262, -0.382, 0.195 },
		{ 0.27, 0.276, -0.385, 0.23 },
		{ 0.31, 0.29, -0.388, 0.265 },
		{ 0.345, 0.3, -0.391, 0.295 },
		{ 0.39, 0.31, -0.394, 0.33 },
		{ 0.44, 0.317, -0.396, 0.355 },
		{ 0.485, 0.322, -0.398, 0.375 },
		{ 0.53, 0.326, -0.401, 0.39 },
		{ 0.58, 0.329, -0.404, 0.4 },
		{ 0.65, 0.33, -0.403, 0.405 },
		{ 0.74, 0.322, -0.388, 0.395 },
		{ 0.83, 0.29, -0.345, 0.355 },
		{ 0.91, 0.228, -0.262, 0.28 },
		{ 0.965, 0.14, -0.155, 0.18 },
		{ 1, 0.05, -0.05, 0.07 },
	}

	-- Reliefs du visage : { x, y, largeur, hauteur, saillie } ; x > 0 vaut pour les deux côtés.
	local RELIEFS = {
		{ 0.145, 0.495, 0.08, 0.052, -0.052 }, -- orbite
		{ 0.13, 0.598, 0.1, 0.04, 0.01 }, -- arcade
		{ 0.205, 0.375, 0.06, 0.05, 0.02 }, -- pommette
		{ 0.2, 0.2, 0.05, 0.06, -0.012 }, -- creux de la joue
		{ 0, 0.055, 0.06, 0.035, 0.022 }, -- menton
		{ 0.05, 0.335, 0.024, 0.024, 0.03 }, -- aile du nez
		{ 0, 0.206, 0.085, 0.04, 0.02 }, -- pourtour de la bouche
		{ 0, 0.135, 0.06, 0.018, -0.01 }, -- sous la lèvre
	}

	local function gauss(d, l)
		d /= l
		return exp(-d * d)
	end

	-- Avancée du visage en un point (positif = vers l'avant).
	local function relief(x, y, enfant)
		local ax, s = abs(x), 0
		for k, r in RELIEFS do
			local f = r[5]
			if enfant and (k == 2 or k == 4) then
				f *= 0.2 -- joues rondes, pas d'arcade
			end
			s += f * gauss(ax - r[1], r[3]) * gauss(y - r[2], r[4])
		end
		-- nez : l'arête descend et s'élargit, puis tombe net
		if y > 0.29 and y < 0.58 then
			local t = (0.56 - y) / 0.22
			local haut = if t < 1 then max(0, t) ^ 1.25 else 1 - lisse(1, 1.22, t)
			s += haut * (if enfant then 0.055 else 0.088) * gauss(x, 0.026 + 0.022 * min(1, max(0, t)))
		end
		return s
	end

	local function paliers(liste, x)
		for k = 1, #liste - 1 do
			local a, b = liste[k], liste[k + 1]
			if x <= b[1] then
				local t = max(0, (x - a[1]) / (b[1] - a[1]))
				return a[2] + (b[2] - a[2]) * t
			end
		end
		return liste[#liste][2]
	end

	-- Naissance des cheveux selon l'angle depuis le front (0) jusqu'à la nuque (pi).
	local COURT = {
		{ 0, 0.85 },
		{ 0.55, 0.85 },
		{ 0.85, 0.77 },
		{ 1.05, 0.5 },
		{ 1.3, 0.44 },
		{ 1.45, 0.6 },
		{ 1.9, 0.56 },
		{ 2.2, 0.16 },
		{ pi, 0.08 },
	}
	local TIRE =
		{ { 0, 0.87 }, { 0.6, 0.86 }, { 0.95, 0.74 }, { 1.2, 0.58 }, { 1.9, 0.56 }, { 2.2, 0.2 }, { pi, 0.12 } }
	local FRANGE = { { 0, 0.68 }, { 0.5, 0.7 }, { 0.8, 0.66 }, { 1, 0.4 }, { 1.4, 0.3 }, { 1.9, 0.1 }, { pi, 0.05 } }
	local DEGARNI =
		{ { 0, 1.2 }, { 0.9, 1.1 }, { 1.2, 0.72 }, { 1.45, 0.6 }, { 1.9, 0.56 }, { 2.2, 0.16 }, { pi, 0.1 } }

	local COIFFURES = {
		{ ligne = COURT, cote = 0.05, dessus = 0.075 },
		{ ligne = TIRE, cote = 0.055, dessus = 0.06 },
		{ ligne = TIRE, cote = 0.035, dessus = 0.04 },
		{ ligne = COURT, cote = 0.045, dessus = 0.06 },
		{ ligne = TIRE, cote = 0.035, dessus = 0.045 },
		{ ligne = COURT, cote = 0.15, dessus = 0.17, genre = "boucle" },
		{ ligne = FRANGE, cote = 0.075, dessus = 0.075 },
		{ ligne = TIRE, cote = 0.045, dessus = 0.045 },
		{ ligne = DEGARNI, cote = 0.03, dessus = 0.03 },
		{ ligne = COURT, cote = 0.045, dessus = 0.14, genre = "releve" },
	}

	Chair.GENRES.humain = function(plan)
		local loin = U.loin()
		local chair, haut, bas, poil = plan.peau, plan.haut, plan.bas, plan.cheveux
		local enfant, age = plan.enfant ~= nil, plan.age ~= nil
		local deux = plan.silhouette == 2
		local carrure = (plan.carrure or 1) * (if enfant then 0.86 else 1)
		local tenue = plan.tenue or (if plan.chemise then "veste" else "pull")
		if age then
			poil = meler(poil, { 216, 214, 210 }, 0.85)
		end
		local cuir = plan.chaussures or { 74, 52, 40 }

		local function tissu(c, plis, force: number?)
			return function(_, _, x, y, z)
				local f = sin(y * plis + sin(x * 5) * 1.4 + z * 3) * (force or 0.05)
				return nuance(c, 0.93 + f + 0.1 * (bruit(x * 9, y * 9, z * 9) - 0.5))
			end
		end
		-- plis en relief là où le tissu se plie : taille, coudes, genoux, chevilles
		local function plisser(ou, large, force)
			return function(x, y, z, a, r)
				local f = 1 + force * gauss(y - ou, large) * sin(y * 34 + sin(a * 2 + 1) * 2.2)
				return r[1] + (x - r[1]) * f, y, r[3] + (z - r[3]) * f
			end
		end

		------------------------------------------------------------------------
		-- Buste
		------------------------------------------------------------------------
		local corps = membre("corps", { 0, 2.45, 0 })
		local tronc -- hauteur, demi-largeur, demi-profondeur, avancée
		if deux then
			tronc = {
				{ 2.26, 0.47, 0.32, 0.01 },
				{ 2.5, 0.475, 0.315, 0.01 },
				{ 2.8, 0.41, 0.27, 0 },
				{ 3.05, 0.39, 0.26, -0.01 },
				{ 3.35, 0.44, 0.31, -0.02 },
				{ 3.6, 0.485, 0.335, -0.02 },
				{ 3.85, 0.52, 0.3, 0.01 },
				{ 4.02, 0.5, 0.26, 0.03 },
				{ 4.15, 0.36, 0.21, 0.04 },
				{ 4.24, 0.19, 0.175, 0.04 },
			}
		else
			tronc = {
				{ 2.26, 0.45, 0.31, 0 },
				{ 2.5, 0.46, 0.31, 0 },
				{ 2.8, 0.45, 0.3, -0.01 },
				{ 3.1, 0.47, 0.305, -0.01 },
				{ 3.4, 0.53, 0.34, -0.01 },
				{ 3.68, 0.59, 0.35, 0 },
				{ 3.9, 0.61, 0.32, 0.02 },
				{ 4.05, 0.54, 0.27, 0.04 },
				{ 4.17, 0.37, 0.22, 0.05 },
				{ 4.26, 0.2, 0.185, 0.05 },
			}
		end
		if enfant then
			for _, q in tronc do
				q[2] = 0.44 + (q[2] - 0.44) * 0.35
			end
		end
		local function buste(depuis, jusque, marge)
			local pts = {}
			for _, q in tronc do
				if q[1] >= depuis and q[1] <= jusque then
					table.insert(pts, { 0, q[1], q[4], q[2] * carrure + marge, q[3] + marge })
				end
			end
			return pts
		end
		-- profondeur du devant du buste, pour poser boutons et col
		local function devant(y, x)
			for k = 1, #tronc - 1 do
				local a, b = tronc[k], tronc[k + 1]
				if y <= b[1] then
					local t = max(0, (y - a[1]) / (b[1] - a[1]))
					local hw, hd = (a[2] + (b[2] - a[2]) * t) * carrure, a[3] + (b[3] - a[3]) * t
					return a[4] + (b[4] - a[4]) * t - hd * max(0, 1 - ((x or 0) / hw) ^ 2) ^ 0.42
				end
			end
			return -0.15
		end
		local laine = tissu(haut, 7)
		local dessous = if tenue == "veste" then plan.chemise or { 236, 230, 216 } else haut
		if tenue == "salopette" then
			dessous = plan.chemise or { 226, 220, 206 }
			laine = tissu(dessous, 7)
		end
		local rentre = tenue == "veste" or tenue == "salopette" or tenue == "chemise" and plan.manches ~= "courtes"
		local cotele = tenue == "pull"
		peau(corps, buste(2.2, 5, if rentre then 0 else 0.03), {
			couleur = function(s, u, x, y, z)
				if tenue == "veste" then
					return tissu(dessous, 8, 0.03)(s, u, x, y, z)
				elseif cotele and (y < 2.42 or y > 4.18) then -- bord côtelé
					return nuance(haut, 0.72 + 0.16 * sin(math.atan2(z, x) * 40))
				end
				return laine(s, u, x, y, z)
			end,
			carre = 1.18,
			cotes = 24,
			pas = 2,
			bout = 0.1,
			forme = plisser(2.75, 0.28, 0.022),
		})
		if tenue == "veste" then -- pans ouverts sur la chemise, ourlet par-dessus le pantalon
			local pts = buste(2.4, 4.2, 0.055)
			table.insert(pts, 1, { 0, 2.02, 0.01, 0.52 * carrure, 0.37 })
			table.insert(pts, 1, { 0, 1.98, 0.01, 0.5 * carrure, 0.355 })
			peau(corps, pts, {
				couleur = laine,
				carre = 1.18,
				cotes = 30,
				pas = 2,
				bout = 0,
				serre = 0.3,
				forme = function(x, y, z, _, r)
					local ouvert = 0.09 + max(0, y - 2.9) * 0.1 + max(0, 2.6 - y) * 0.12
					if z < 0 and abs(x) < ouvert then -- le bord rentre sous la chemise
						return (if x < 0 then -1 else 1) * min(abs(x) + 0.02, ouvert), y, r[3] + (z - r[3]) * 0.72
					end
					return x, y, z
				end,
			})
			for _, x in { -1, 1 } do -- revers
				peau(corps, {
					{ x * 0.19, 4.16, -0.16, 0.05, 0.03 },
					{ x * 0.24, 3.85, devant(3.85, 0.2) - 0.075, 0.1, 0.022 },
					{ x * 0.15, 3.3, devant(3.3, 0.15) - 0.075, 0.03, 0.015 },
				}, { couleur = nuance(haut, 0.8), cotes = 8, pas = 2 })
			end
		end
		local boutons = if tenue == "chemise" or tenue == "veste" then 6 else 0
		if boutons > 0 then
			peau(corps, { -- patte de boutonnage
				{ 0, 2.45, devant(2.45) - 0.02, 0.045, 0.02 },
				{ 0, 3, devant(3) - 0.024, 0.045, 0.02 },
				{ 0, 3.6, devant(3.6) - 0.028, 0.045, 0.02 },
				{ 0, 4.12, devant(4.12) - 0.02, 0.04, 0.02 },
			}, { couleur = nuance(dessous, 1.06), cotes = 6, pas = 2 })
			for k = 0, boutons - 1 do
				local y = 2.62 + k * 0.28
				boule(corps, 0, y, devant(y) - 0.052, 0.022, 0.022, 0.012, nuance(dessous, 0.55), 7)
			end
			for _, x in { -1, 1 } do -- col
				peau(corps, {
					{ x * 0.18, 4.36, 0.1, 0.03, 0.05 },
					{ x * 0.17, 4.33, -0.08, 0.05, 0.04 },
					{ x * 0.11, 4.22, -0.2, 0.075, 0.025 },
					{ x * 0.13, 4.07, -0.265, 0.02, 0.015 },
				}, { couleur = nuance(dessous, 1.04), cotes = 8, pas = 2 })
			end
		elseif tenue ~= "salopette" then -- encolure
			peau(corps, {
				{ 0, 4.2, 0.045, 0.245, 0.225 },
				{ 0, 4.27, 0.045, 0.235, 0.215 },
				{ 0, 4.31, 0.045, 0.205, 0.19 },
			}, { couleur = nuance(haut, 0.74), cotes = 18, pas = 1, bout = 0 })
		end
		if tenue == "salopette" then
			local toile = tissu(bas, 5)
			peau(corps, buste(2.2, 3.2, 0.035), { couleur = toile, carre = 1.18, cotes = 24, pas = 2, bout = 0 })
			peau(corps, { -- bavette
				{ 0, 3.02, devant(3.02) - 0.03, 0.36, 0.03 },
				{ 0, 3.4, devant(3.4) - 0.035, 0.32, 0.03 },
				{ 0, 3.78, devant(3.78) - 0.035, 0.27, 0.028 },
			}, { couleur = toile, cotes = 12, pas = 3, carre = 1.6 })
			peau(corps, { -- poche
				{ 0, 3.35, devant(3.35) - 0.066, 0.17, 0.014 },
				{ 0, 3.62, devant(3.62) - 0.066, 0.17, 0.014 },
			}, { couleur = nuance(bas, 0.84), cotes = 8, pas = 1, carre = 1.8 })
			for _, x in { -1, 1 } do -- bretelles et boucles
				peau(corps, {
					{ x * 0.24, 3.72, devant(3.72, 0.24) - 0.04, 0.05, 0.02 },
					{ x * 0.29, 4, devant(4, 0.29) - 0.035, 0.05, 0.025 },
					{ x * 0.3, 4.17, 0.03, 0.05, 0.03 },
					{ x * 0.24, 3.9, 0.33, 0.05, 0.02 },
					{ x * 0.12, 3.15, 0.33, 0.05, 0.02 },
				}, { couleur = nuance(bas, 0.9), cotes = 6, pas = 3 })
				boule(corps, x * 0.245, 3.76, devant(3.76, 0.24) - 0.075, 0.04, 0.04, 0.02, { 206, 178, 104 }, 8)
			end
		elseif tenue == "robe" then
			peau(corps, {
				{ 0, 2.98, -0.01, 0.41 * carrure, 0.285 },
				{ 0, 2.6, 0.01, 0.5 * carrure, 0.36 },
				{ 0, 2.1, 0.02, 0.6 * carrure, 0.45 },
				{ 0, 1.55, 0.03, 0.7 * carrure, 0.54 },
				{ 0, 1.08, 0.04, 0.78 * carrure, 0.62 },
			}, {
				couleur = function(s, u, x, y, z)
					return if y < 1.2 then nuance(haut, 0.72) else laine(s, u, x, y, z)
				end,
				cotes = 32,
				pas = 2,
				bout = 0,
				forme = function(x, y, z, a, r) -- godets de la jupe
					local f = 1 + 0.055 * lisse(2.8, 1.2, y) * sin(a * 9)
					return r[1] + (x - r[1]) * f, y, r[3] + (z - r[3]) * f
				end,
			})
		end
		if rentre and tenue ~= "salopette" or tenue == "robe" then -- ceinture
			local y = if tenue == "robe" then 2.98 else 2.44
			local c = if tenue == "robe" then nuance(haut, 0.6) else { 62, 44, 34 }
			local w = (if tenue == "robe" then 0.4 else 0.465) * carrure
			local d = if tenue == "robe" then 0.27 else 0.315
			peau(corps, {
				{ 0, y - 0.07, 0, w + 0.03, d + 0.03 },
				{ 0, y, 0, w + 0.036, d + 0.036 },
				{ 0, y + 0.07, 0, w + 0.03, d + 0.03 },
			}, { couleur = c, cotes = 26, pas = 1, bout = 0, carre = 1.18 })
			if tenue ~= "robe" then
				boule(corps, 0, y, -d - 0.045, 0.075, 0.06, 0.02, { 206, 178, 104 }, 8)
			end
		end
		if plan.echarpe then -- écharpe épaisse, un pan qui pend devant
			peau(corps, {
				{ 0, 4.42, 0.02, 0.24, 0.23 },
				{ 0, 4.34, 0.02, 0.35, 0.33 },
				{ 0, 4.18, 0.02, 0.41, 0.36 },
				{ 0, 4.04, 0.02, 0.38, 0.34 },
				{ 0, 3.96, 0.02, 0.26, 0.24 },
			}, {
				couleur = tissu(plan.echarpe, 5),
				cotes = 24,
				pas = 2,
				forme = function(x, y, z, a, r)
					local f = 1 + 0.05 * sin(y * 30 + a * 2)
					return r[1] + (x - r[1]) * f, y, r[3] + (z - r[3]) * f
				end,
			})
			peau(corps, {
				{ 0.18, 4.1, -0.34, 0.12, 0.05 },
				{ 0.22, 3.6, -0.42, 0.14, 0.04 },
				{ 0.21, 3.1, -0.38, 0.15, 0.035 },
				{ 0.21, 3.04, -0.38, 0.1, 0.02 },
			}, { couleur = tissu(plan.echarpe, 5), cotes = 10, pas = 2 })
		end
		if plan.manteau then -- long manteau fendu devant
			peau(corps, {
				{ 0, 2.75, 0, 0.5 * carrure, 0.36 },
				{ 0, 2.1, 0.02, 0.58 * carrure, 0.43 },
				{ 0, 1.4, 0.05, 0.66 * carrure, 0.5 },
				{ 0, 0.8, 0.08, 0.74 * carrure, 0.56 },
			}, {
				couleur = tissu(plan.manteau, 3),
				cotes = 30,
				pas = 2,
				bout = 0,
				forme = function(x, y, z, a, r)
					local f = 1 + 0.04 * lisse(2.7, 1.2, y) * sin(a * 7)
					if z < 0 and abs(x) < (2.6 - y) * 0.07 then
						f *= 0.75 -- la fente
					end
					return r[1] + (x - r[1]) * f, y, r[3] + (z - r[3]) * f
				end,
			})
		end
		if plan.tablier then
			local c = tissu(plan.tablier, 5)
			local dehors = if tenue == "robe" then 0.3 else 0
			peau(corps, {
				{ 0, 1.62, -0.36 - dehors, 0.4, 0.03 },
				{ 0, 2.1, -0.37 - dehors * 0.6, 0.41, 0.03 },
				{ 0, 2.6, -0.375 - dehors * 0.2, 0.39, 0.035 },
				{ 0, 3.2, devant(3.2) - 0.055, 0.31, 0.035 },
				{ 0, 3.78, devant(3.78) - 0.05, 0.21, 0.03 },
			}, {
				couleur = c,
				cotes = 16,
				pas = 3,
				carre = 1.5,
				forme = function(x, y, z) -- la toile épouse le ventre et ondule en bas
					return x * 1.12, y, z + x * x * 0.7 + 0.02 * sin(x * 16) * lisse(2.4, 1.7, y)
				end,
			})
			peau(corps, { -- cordons noués à la taille
				{ 0, 2.62, 0, 0.5 * carrure, 0.36 },
				{ 0, 2.7, 0, 0.5 * carrure, 0.36 },
			}, { couleur = nuance(plan.tablier, 0.85), cotes = 18, pas = 1, bout = 0 })
		end
		if plan.sac then -- sacoche en bandoulière
			local c = { 128, 88, 56 }
			peau(corps, {
				{ 0.34, 4.1, -0.05, 0.05, 0.02 },
				{ 0.2, 3.85, devant(3.85, 0.2) - 0.075, 0.05, 0.02 },
				{ -0.1, 3.2, devant(3.2, 0.1) - 0.075, 0.05, 0.02 },
				{ -0.42 * carrure, 2.62, -0.24, 0.05, 0.02 },
			}, { couleur = nuance(c, 0.8), cotes = 6, pas = 3 })
			peau(corps, {
				{ -0.6 * carrure, 2.02, -0.06, 0.1, 0.27 },
				{ -0.62 * carrure, 2.2, -0.06, 0.12, 0.29 },
				{ -0.6 * carrure, 2.52, -0.06, 0.09, 0.27 },
			}, { couleur = c, cotes = 14, pas = 2, carre = 1.7 })
			boule(corps, -0.73 * carrure, 2.28, -0.06, 0.02, 0.045, 0.045, { 206, 178, 104 }, 7)
		end

		------------------------------------------------------------------------
		-- Tête
		------------------------------------------------------------------------
		local T = if enfant then 1.28 else 1.06
		local Y0, Z0 = 4.4, 0.03
		local tete = membre("tete", { 0, 4.3, 0.05 }, nil, "corps")
		-- du repère du visage à celui du corps
		local function V(x, y, z, rx, ry)
			return { x * T, Y0 + y * T, Z0 + z * T, rx * T, ry * T }
		end
		local anneaux = {}
		for _, q in CRANE do
			local joue = if enfant then 1 + 0.12 * gauss(q[1] - 0.26, 0.16) else 1
			local fin = if deux then 1 - 0.07 * gauss(q[1] - 0.1, 0.16) else 1
			table.insert(anneaux, V(0, q[1], (q[3] + q[4]) / 2, q[2] * joue * fin, (q[4] - q[3]) / 2))
		end
		local levre = meler(chair, if deux then { 186, 66, 74 } else { 160, 74, 70 }, if deux then 0.42 else 0.36)
		peau(tete, anneaux, {
			couleur = function(_, _, x, y, z)
				x, y, z = x / T, (y - Y0) / T, (z - Z0) / T
				local ax, c = abs(x), chair
				if z < -0.1 then
					c = meler(c, { 220, 100, 88 }, 0.2 * gauss(ax - 0.19, 0.08) * gauss(y - 0.34, 0.07)) -- joues
					c = meler(c, { 206, 96, 84 }, 0.16 * gauss(x, 0.05) * gauss(y - 0.34, 0.03)) -- bout du nez
					c = nuance(c, 1 - 0.22 * gauss(ax - 0.145, 0.07) * gauss(y - 0.51, 0.045)) -- orbites
					c = nuance(c, 1 - 0.3 * gauss(ax - 0.027, 0.014) * gauss(y - 0.312, 0.012)) -- narines
					if plan.barbe == 2 or not (deux or enfant or plan.barbe or plan.coiffure == 4 or age) then
						-- ombre d'une barbe rasée
						c = meler(c, nuance(poil, 0.9), 0.13 * lisse(0.33, 0.2, y))
					end
					if age then -- rides du front et du sourire
						c = nuance(c, 1 - 0.09 * (0.5 + 0.5 * sin(y * 150)) * gauss(y - 0.7, 0.05))
						c = nuance(c, 1 - 0.14 * gauss(ax - 0.115 - (0.3 - y) * 0.25, 0.012) * gauss(y - 0.26, 0.06))
					end
				end
				return nuance(c, 0.97 + 0.05 * bruit(x * 9, y * 9, z * 9))
			end,
			forme = function(x, y, z)
				local lz = (z - Z0) / T
				if lz > -0.08 then
					return x, y, z
				end
				return x, y, z - relief(x / T, (y - Y0) / T, enfant) * T * lisse(-0.08, -0.24, lz)
			end,
			serre = 0.5,
			droit = true,
			cotes = 30,
			pas = 2,
		})
		peau(tete, { -- cou
			{ 0, 4.1, 0.07, 0.19, 0.18 },
			{ 0, 4.25, 0.065, if deux or enfant then 0.15 else 0.175, 0.17 },
			{ 0, Y0 + 0.08, 0.06, if deux or enfant then 0.15 else 0.172, 0.175 },
			{ 0, Y0 + 0.24 * T, 0.05, 0.17, 0.18 },
		}, { couleur = nuance(chair, 0.95), cotes = 16, pas = 2 })
		-- surface du visage en (x, y)
		local function visage(x, y)
			for k = 1, #CRANE - 1 do
				local a, b = CRANE[k], CRANE[k + 1]
				if y <= b[1] then
					local t = (y - a[1]) / (b[1] - a[1])
					local hw, av, ar = a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, a[4] + (b[4] - a[4]) * t
					local c = (av + ar) / 2
					return c - (ar - av) / 2 * sqrt(max(0, 1 - (x / hw) ^ 2)) - relief(x, y, enfant)
				end
			end
			return 0
		end
		-- lèvres : deux bourrelets, celui du haut en arc
		for _, q in
			{
				{ 0.222, 0.0125, 0.92, { 0, 0.004, 0.006, 0.001, -0.009 } },
				{ 0.19, 0.016, 1.06, { 0, 0.001, 0.003, 0.008, 0.018 } },
			}
		do
			local pts, sourire = {}, 0.006
			for k = -4, 4 do
				local t = abs(k) / 4
				local x = k / 4 * (if deux then 0.088 else 0.096)
				local y = q[1] + q[4][abs(k) + 1] + sourire * t * t
				local e = q[2] * (if deux then 1.2 else 1) * (1 - t ^ 3 * 0.8)
				pts[k + 5] = V(x, y, visage(x, y) + 0.004, 0.017 * (1 - t * t * 0.7), e)
			end
			peau(tete, pts, { couleur = nuance(levre, q[3]), cotes = 8, pas = 2, selonX = true, bout = 0.2 })
		end
		local r = if enfant then 0.068 else 0.06
		local zO = visage(0.145, 0.495) + r * 0.72
		local iris = plan.yeux or { 84, 58, 40 }
		local paup = membre("paupieres", { 0, Y0 + 0.495 * T, Z0 + zO * T }, nil, "tete")
		for _, x in { -1, 1 } do
			local ex, ey, ez = x * 0.145 * T, Y0 + 0.495 * T, Z0 + zO * T
			boule(tete, ex, ey, ez, r * T, r * T, r * T, { 244, 242, 238 }, 10)
			boule(tete, ex, ey, ez - r * T * 0.72, r * T * 0.5, r * T * 0.5, r * T * 0.34, iris, 12)
			boule(tete, ex, ey, ez - r * T * 0.86, r * T * 0.25, r * T * 0.25, r * T * 0.235, NOIR, 8)
			boule(
				tete,
				ex - r * T * 0.16,
				ey + r * T * 0.2,
				ez - r * T * 1.06,
				r * T * 0.09,
				r * T * 0.09,
				r * T * 0.05,
				{
					255,
					255,
					255,
				},
				5
			)
			local cils = if deux then NOIR else nuance(chair, 0.45)
			paupiere(paup, ex, ey, ez, r * T * 1.12, 0.36, 1.9, nuance(chair, 0.9), cils)
			paupiere(tete, ex, ey, ez, r * T * 1.1, -0.52, -1.7, nuance(chair, 0.92), nuance(chair, 0.62))
			-- sourcil posé sur l'arcade
			local pts = {}
			for k, q in
				{ { 0.068, 0.601, 0.012 }, { 0.115, 0.612, 0.016 }, { 0.17, 0.612, 0.014 }, { 0.225, 0.59, 0.006 } }
			do
				local e = if deux or enfant then 0.68 elseif age then 1.25 else 1
				pts[k] = V(x * q[1], q[2], visage(q[1], q[2]) - 0.002, q[3] * e, 0.013)
			end
			-- le long de X : la « largeur » est la profondeur
			for _, q in pts do
				q[4], q[5] = q[5], q[4]
			end
			peau(tete, pts, { couleur = meler(nuance(poil, 0.8), chair, 0.25), cotes = 6, pas = 3, selonX = true })
			-- oreille : pavillon et creux
			peau(tete, {
				V(x * 0.292, 0.325, 0.03, 0.02, 0.03),
				V(x * 0.312, 0.37, 0.035, 0.03, 0.052),
				V(x * 0.334, 0.45, 0.05, 0.03, 0.075),
				V(x * 0.342, 0.52, 0.06, 0.028, 0.078),
				V(x * 0.33, 0.565, 0.06, 0.015, 0.04),
			}, { couleur = nuance(chair, 0.94), cotes = 12, pas = 2 })
			boule(
				tete,
				x * 0.36 * T,
				Y0 + 0.455 * T,
				Z0 + 0.035 * T,
				0.012 * T,
				0.055 * T,
				0.036 * T,
				nuance(chair, 0.68),
				8
			)
			if plan.lunettes then
				local zl = visage(0.145, 0.5) - 0.075
				local monture = {}
				for k = 0, 12 do
					local a = k / 12 * 2 * pi
					monture[k + 1] =
						V(x * 0.15 + cos(a) * 0.088, 0.495 + sin(a) * 0.075, zl + abs(cos(a)) * 0.012, 0.009, 0.009)
				end
				for k = 1, 12 do
					peau(tete, { monture[k], monture[k + 1] }, { couleur = { 40, 34, 34 }, cotes = 5, pas = 1 })
				end
				peau(tete, { -- branche
					V(x * 0.238, 0.51, zl + 0.012, 0.009, 0.009),
					V(x * 0.325, 0.515, zl + 0.13, 0.009, 0.009),
					V(x * 0.352, 0.53, 0.02, 0.009, 0.009),
				}, { couleur = { 40, 34, 34 }, cotes = 5, pas = 2 })
			end
		end
		if plan.lunettes then
			local zl = visage(0, 0.51) - 0.03
			peau(tete, {
				V(-0.062, 0.51, zl, 0.009, 0.009),
				V(0, 0.522, zl - 0.006, 0.009, 0.009),
				V(0.062, 0.51, zl, 0.009, 0.009),
			}, {
				couleur = { 40, 34, 34 },
				cotes = 5,
				pas = 2,
				selonX = true,
			})
		end

		------------------------------------------------------------------------
		-- Cheveux et barbe : une coque qui épouse le crâne
		------------------------------------------------------------------------
		local coiffe = if plan.casque then 1 else plan.coiffure or 1
		if age and coiffe == 6 then
			coiffe = 9
		end
		local style = COIFFURES[coiffe] or COIFFURES[1]
		local couvre = plan.chapeau or plan.bonnet or plan.casque -- le volume tient sous le couvre-chef
		local meche = function(_, _, x, y, z)
			local a = math.atan2(z - Z0, x)
			return nuance(poil, 0.72 + 0.5 * bruit(a * 12, y * 2.2, 3))
		end
		local function coque(epais, couleur, o)
			local pts = {}
			for k, q in anneaux do
				if o.bas then
					if k <= o.bas then
						table.insert(pts, q)
					end
				elseif k > 13 or k % 3 == 1 then -- la nuque n'a pas besoin de tant d'anneaux
					table.insert(pts, q)
				end
			end
			peau(tete, pts, {
				couleur = couleur,
				serre = 0.5,
				droit = true,
				cotes = o.cotes or 32,
				pas = 1, -- le crâne donne déjà un anneau tous les deux ou trois doigts
				forme = function(x, y, z, a, an)
					local ly = (y - Y0) / T
					local front = abs((a - 1.5 * pi + pi) % (2 * pi) - pi) -- 0 devant, pi derrière
					local e = epais(front, ly, a, x / T) * T
					local dx, dz = x - an[1], z - an[3]
					local l = max(0.02, sqrt(dx * dx + dz * dz))
					local f = (l + e) / l
					return an[1] + dx * f, y + max(0, e) * lisse(0.72, 1, ly), an[3] + dz * f
				end,
			})
		end
		coque(function(front, ly, a)
			local lim = paliers(style.ligne, front)
			local m = lisse(lim - 0.02, lim + 0.035, ly)
			local v = style.cote + (style.dessus - style.cote) * lisse(0.6, 1, ly)
			if couvre then
				v = min(v, 0.035)
			elseif style.genre == "boucle" then
				v *= 0.8 + 0.45 * bruit(a * 5, ly * 9, 1)
			elseif style.genre == "releve" then
				v += 0.1 * lisse(1.3, 0, front) * lisse(0.78, 0.95, ly) + 0.03 * sin(a * 11) * lisse(0.8, 1, ly)
			else
				v += 0.02 * (bruit(a * 8, ly * 3, 5) - 0.4)
			end
			return -0.05 * (1 - m) + v * m
		end, meche, { cotes = if style.genre == "boucle" then 38 else 32 })
		if coiffe == 2 or coiffe == 7 then -- longueurs : dans le dos et devant les oreilles
			local fond = if coiffe == 2 then -0.62 else -0.06
			local pts = {}
			for k = 0, 6 do
				local t = k / 6
				local y = 0.72 + (fond - 0.72) * t
				local l = 0.36 + 0.03 * sin(t * pi) - (if coiffe == 2 then 0.12 * t * t else -0.03 * t)
				pts[k + 1] =
					V(0, y, 0.09 + 0.12 * lisse(0.4, 1, t) * (if coiffe == 2 then 1 else 0), l, 0.34 - 0.14 * t)
			end
			peau(tete, pts, {
				couleur = meche,
				cotes = 26,
				pas = 2,
				bout = 0.1,
				droit = true,
				forme = function(x, y, z, a, an)
					local f = 1 + 0.05 * sin(a * 13 + y * 4)
					local dz = (z - an[3]) * f
					if dz < 0 then -- ouvert devant : le visage reste dégagé
						dz *= 0.12
					end
					return x * f, y, an[3] + dz
				end,
			})
		elseif coiffe == 3 then
			boule(tete, 0, Y0 + 0.86 * T, Z0 + 0.4 * T, 0.17 * T, 0.16 * T, 0.15 * T, meche, 14)
			peau(
				tete,
				{ V(0, 0.8, 0.31, 0.12, 0.12), V(0, 0.82, 0.36, 0.12, 0.12) },
				{ couleur = haut, cotes = 12, pas = 1 }
			)
		elseif coiffe == 5 then
			boule(tete, 0, Y0 + 0.74 * T, Z0 + 0.42 * T, 0.065 * T, 0.065 * T, 0.05 * T, haut, 10)
			peau(tete, {
				V(0, 0.75, 0.42, 0.05, 0.05),
				V(0, 0.7, 0.54, 0.09, 0.09),
				V(0, 0.42, 0.61, 0.11, 0.1),
				V(0, 0.08, 0.57, 0.085, 0.08),
				V(0, -0.18, 0.54, 0.02, 0.02),
			}, { couleur = meche, cotes = 14, pas = 3 })
		elseif coiffe == 8 then
			for _, x in { -1, 1 } do
				local pts = {}
				for k = 0, 11 do -- brins croisés : la grosseur ondule
					local t = k / 11
					pts[k + 1] = V(
						x * (0.33 + 0.05 * sin(t * pi)),
						0.34 - t * 0.85,
						0.06 - 0.26 * lisse(0.25, 0.8, t),
						(if k % 2 == 0 then 0.068 else 0.045) * (1 - 0.25 * t),
						(if k % 2 == 0 then 0.062 else 0.045) * (1 - 0.25 * t)
					)
				end
				peau(tete, pts, { couleur = meche, cotes = 10, pas = 2 })
				boule(tete, x * 0.33 * T, Y0 - 0.5 * T, Z0 - 0.2 * T, 0.055 * T, 0.045 * T, 0.055 * T, haut, 8)
			end
		end
		local barbe = plan.barbe or (if plan.coiffure == 4 then 1 else nil)
		if barbe and not (deux or enfant) then
			local ep = if barbe == 1 then 0.055 else 0.02
			coque(function(front, ly, a, x)
				local lim = paliers({ { 0, 0.3 }, { 0.35, 0.27 }, { 0.75, 0.22 }, { 1.1, 0.33 }, { 1.35, 0.5 } }, front)
				local m = lisse(lim + 0.02, lim - 0.03, ly) * lisse(1.5, 1.36, front)
				m *= lisse(0.75, 1.15, sqrt((x / 0.1) ^ 2 + ((ly - 0.206) / 0.032) ^ 2)) -- la bouche reste libre
				local long = ep * (1 + 1.1 * lisse(0.16, 0, ly) * lisse(1, 0, front))
					+ 0.012 * (bruit(a * 14, ly * 12, 2) - 0.5)
				return -0.07 * (1 - m) + (long + max(0, relief(x, ly))) * m
			end, meche, { bas = 15, cotes = 34 })
		end

		------------------------------------------------------------------------
		-- Couvre-chefs
		------------------------------------------------------------------------
		local function coiffant(liste, o)
			local pts = {}
			for k, q in liste do
				pts[k] = V(0, q[1], q[4] or 0.01, q[2], q[3])
			end
			peau(tete, pts, o)
		end
		if plan.chapeau then
			local c = plan.chapeau
			coiffant({
				{ 0.79, 0.68, 0.72 },
				{ 0.815, 0.66, 0.7 },
				{ 0.825, 0.4, 0.45 },
				{ 0.98, 0.385, 0.43 },
				{ 1.14, 0.33, 0.37 },
				{ 1.19, 0.2, 0.24 },
				{ 1.17, 0.05, 0.06 },
			}, {
				couleur = function(s, _, x, y, z)
					y = (y - Y0) / T
					if y > 0.83 and y < 0.93 then
						return nuance(haut, 0.7)
					end
					return nuance(c, 0.85 + 0.25 * bruit(x * 16, y * 26, z * 16) + s * 0.05)
				end,
				forme = function(x, y, z, _, an) -- bord relevé sur les côtés, coiffe pincée devant
					local l = abs(x) / T
					if an[4] > 0.5 * T then
						return x, y + 0.12 * T * lisse(0.4, 0.68, l), z
					end
					return x * (1 - 0.16 * lisse(1, 1.15, (y - Y0) / T) * lisse(0, -0.3, z)), y, z
				end,
				cotes = 26,
				pas = 1,
			})
		elseif plan.bonnet then
			coiffant({
				{ 0.7, 0.375, 0.445 },
				{ 0.76, 0.39, 0.46 },
				{ 0.82, 0.38, 0.45 },
				{ 0.84, 0.355, 0.42 },
				{ 0.98, 0.31, 0.36 },
				{ 1.12, 0.19, 0.22 },
				{ 1.18, 0.06, 0.07 },
			}, {
				couleur = function(_, _, x, y, z)
					return nuance(
						plan.bonnet,
						0.82 + 0.16 * sin(math.atan2(z, x) * 26) + (if y < Y0 + 0.83 * T then 0.1 else 0)
					)
				end,
				cotes = 30,
				pas = 2,
			})
			if not plan.masque then
				boule(tete, 0, Y0 + 1.23 * T, Z0, 0.095 * T, 0.095 * T, 0.095 * T, nuance(plan.bonnet, 1.25), 10)
			end
		end
		if plan.casque then -- casque de mineur et sa lampe
			coiffant({
				{ 0.77, 0.42, 0.5, -0.03 },
				{ 0.79, 0.415, 0.495, -0.03 },
				{ 0.805, 0.375, 0.435 },
				{ 0.95, 0.36, 0.415 },
				{ 1.1, 0.24, 0.28 },
				{ 1.16, 0.07, 0.08 },
			}, { couleur = plan.casque, cotes = 24, pas = 2 })
			boule(tete, 0, Y0 + 0.93 * T, Z0 - 0.42 * T, 0.09 * T, 0.09 * T, 0.06 * T, { 120, 122, 128 }, 10)
			boule(tete, 0, Y0 + 0.93 * T, Z0 - 0.47 * T, 0.07 * T, 0.07 * T, 0.04 * T, { 255, 250, 220 }, 10)
		end
		if plan.masque then
			local pts = {}
			for k, q in { 11, 13, 14, 15, 16 } do
				pts[k] = table.clone(anneaux[q])
				pts[k][4] += 0.012
				pts[k][5] += 0.02
			end
			peau(tete, pts, {
				couleur = { 24, 24, 28 },
				cotes = 32,
				pas = 1,
				serre = 0.5,
				droit = true,
				bout = 0,
				forme = function(x, y, z)
					local lx, ly = x / T, (y - Y0) / T
					if z < -0.1 then
						z -= max(0, relief(lx, ly)) * T
						if ((abs(lx) - 0.145) / 0.085) ^ 2 + ((ly - 0.495) / 0.045) ^ 2 < 1 then
							z += 0.1 * T -- trous pour les yeux
						end
					end
					return x, y, z
				end,
			})
		end

		local membres = { corps, tete, paup }

		------------------------------------------------------------------------
		-- Bras, avant-bras, mains
		------------------------------------------------------------------------
		local court = plan.manches == "courtes"
		local mince = if deux or enfant then 0.86 else 1
		local manche = if tenue == "salopette" then tissu(dessous, 7) else laine
		for _, x in { -1, 1 } do
			local nom = if x < 0 then "G" else "D"
			local ep = x * (tronc[7][2] + (if enfant then 0.03 else 0.02)) * carrure
			local cx, mx = ep + x * 0.07, ep + x * 0.1 -- coude, poignet
			local bras = membre("bras" .. nom, { ep, 3.88, 0.03 }, if x < 0 then pi else 0, "corps")
			local e = mince
			local nu = nuance(chair, 0.98)
			peau(bras, {
				{ ep - x * 0.13, 3.97, 0.03, 0.1 * e, 0.13 * e },
				{ ep - x * 0.01, 3.88, 0.03, 0.165 * e, 0.175 * e },
				{ ep + x * 0.035, 3.62, 0.03, 0.158 * e, 0.17 * e },
				{ cx, 3.3, 0.03, 0.13 * e, 0.142 * e },
				{ cx, 3.12, 0.03, 0.118 * e, 0.128 * e },
				{ cx, 3, 0.03, 0.09 * e, 0.1 * e },
			}, { couleur = if court then nu else manche, cotes = 14, pas = 3 })
			if court then -- manche courte, ourlet net
				peau(bras, {
					{ ep - x * 0.16, 4, 0.03, 0.11 * e, 0.15 * e },
					{ ep - x * 0.01, 3.9, 0.03, 0.19 * e, 0.2 * e },
					{ ep + x * 0.035, 3.62, 0.03, 0.19 * e, 0.2 * e },
					{ ep + x * 0.05, 3.42, 0.03, 0.195 * e, 0.205 * e },
				}, {
					couleur = function(s, u, px, py, pz)
						return if py < 3.47 then nuance(haut, 0.78) else manche(s, u, px, py, pz)
					end,
					cotes = 16,
					pas = 2,
					bout = 0,
				})
			end
			local avant = if loin then bras else membre("avant" .. nom, { cx, 3.12, 0.03 }, nil, "bras" .. nom)
			peau(avant, {
				{ cx, 3.26, 0.03, 0.095 * e, 0.105 * e },
				{ cx, 3.12, 0.03, 0.12 * e, 0.13 * e },
				{ cx + x * 0.01, 2.88, 0.02, 0.12 * e, 0.13 * e },
				{ mx, 2.55, 0.01, 0.092 * e, 0.1 * e },
				{ mx, 2.38, 0, 0.076 * e, 0.09 * e },
			}, {
				couleur = if court then nu else manche,
				cotes = 13,
				pas = 2,
				forme = if court then nil else plisser(3, 0.2, 0.04),
			})
			if not court then -- poignet
				peau(avant, {
					{ mx, 2.5, 0.005, 0.105 * e, 0.115 * e },
					{ mx, 2.4, 0, 0.108 * e, 0.118 * e },
					{ mx, 2.36, 0, 0.1 * e, 0.11 * e },
				}, {
					couleur = nuance(if tenue == "veste" or tenue == "salopette" then dessous else haut, 0.82),
					cotes = 14,
					pas = 1,
					bout = 0,
				})
			end
			peau(avant, { -- paume
				{ mx, 2.42, 0, 0.06, 0.075 },
				{ mx + x * 0.005, 2.3, -0.01, 0.055, 0.1 },
				{ mx + x * 0.005, 2.18, -0.015, 0.05, 0.115 },
				{ mx, 2.1, -0.015, 0.04, 0.1 },
			}, { couleur = nu, cotes = 12, pas = 2 })
			for d = 0, 3 do -- quatre doigts, un peu repliés
				local z = -0.1 + d * 0.056
				local l = ({ 0.2, 0.225, 0.21, 0.165 })[d + 1]
				peau(avant, {
					{ mx + x * 0.004, 2.14, z, 0.026, 0.027 },
					{ mx + x * 0.002, 2.13 - l * 0.55, z - 0.004, 0.025, 0.026 },
					{ mx - x * 0.035, 2.13 - l, z - 0.004, 0.017, 0.018 },
				}, { couleur = nu, cotes = 6, pas = 1 })
			end
			peau(avant, { -- pouce
				{ mx - x * 0.01, 2.32, -0.08, 0.03, 0.032 },
				{ mx - x * 0.025, 2.22, -0.145, 0.03, 0.03 },
				{ mx - x * 0.035, 2.12, -0.155, 0.018, 0.018 },
			}, { couleur = nu, cotes = 6, pas = 1 })
			if loin then -- la main d'un seul bloc
				boule(bras, mx, 2.18, -0.02, 0.075, 0.2, 0.135, nu, 6)
			end
			table.insert(membres, bras)
			if avant ~= bras then
				table.insert(membres, avant)
			end
		end

		------------------------------------------------------------------------
		-- Jambes, genoux, chaussures
		------------------------------------------------------------------------
		local toile = tissu(bas, 5)
		local nues = plan.short or tenue == "robe"
		local jambeC = if nues then nuance(chair, 0.97) else toile
		for _, x in { -1, 1 } do
			local nom = if x < 0 then "G" else "D"
			local jx = x * (if deux then 0.235 else 0.23) * carrure
			local jambe = membre("jambe" .. nom, { jx, 2.32, 0 }, if x < 0 then 0 else pi)
			local e = if nues then 0.84 else 1
			peau(jambe, {
				{ jx * 0.93, 2.5, 0.01, 0.2 * carrure, 0.28 },
				{ jx, 2.22, 0.01, 0.235 * e, 0.285 * e },
				{ jx * 1.02, 1.8, 0, 0.21 * e, 0.245 * e },
				{ jx * 1.03, 1.42, -0.01, 0.17 * e, 0.19 * e },
				{ jx * 1.03, 1.24, -0.01, 0.16 * e, 0.177 * e },
				{ jx * 1.03, 1.1, 0, 0.125 * e, 0.14 * e },
			}, { couleur = jambeC, cotes = 16, pas = 2 })
			if plan.short then
				peau(jambe, {
					{ jx * 0.93, 2.5, 0.01, 0.21 * carrure, 0.29 },
					{ jx, 2.22, 0.01, 0.25, 0.295 },
					{ jx * 1.03, 1.7, 0, 0.25, 0.275 },
					{ jx * 1.03, 1.46, 0, 0.255, 0.28 },
				}, { couleur = toile, cotes = 18, pas = 2, bout = 0 })
			end
			local tibia = if loin
				then jambe
				else membre("mollet" .. nom, { jx * 1.03, 1.26, -0.01 }, nil, "jambe" .. nom)
			peau(tibia, {
				{ jx * 1.03, 1.42, -0.01, 0.13 * e, 0.145 * e },
				{ jx * 1.03, 1.26, -0.012, 0.162 * e, 0.18 * e },
				{ jx * 1.03, 0.95, 0.02, 0.158 * e, 0.185 * e },
				{ jx * 1.03, 0.55, 0.03, if nues then 0.1 else 0.145, if nues then 0.115 else 0.165 },
				{ jx * 1.03, 0.24, 0.03, if nues then 0.085 else 0.15, if nues then 0.1 else 0.175 },
			}, {
				couleur = jambeC,
				cotes = 14,
				pas = 2,
				bout = 0.1,
				forme = if nues then nil else plisser(0.38, 0.16, 0.05),
			})
			if nues and not plan.bottes then -- chaussette
				peau(tibia, {
					{ jx * 1.03, 0.62, 0.03, 0.118, 0.133 },
					{ jx * 1.03, 0.4, 0.03, 0.1, 0.115 },
					{ jx * 1.03, 0.2, 0.03, 0.1, 0.115 },
				}, { couleur = { 236, 232, 222 }, cotes = 12, pas = 2, bout = 0 })
			end
			if plan.bottes then
				peau(tibia, {
					{ jx * 1.03, 1.02, 0.02, 0.2, 0.225 },
					{ jx * 1.03, 0.97, 0.02, 0.195, 0.22 },
					{ jx * 1.03, 0.55, 0.03, 0.17, 0.195 },
					{ jx * 1.03, 0.26, 0.03, 0.155, 0.19 },
				}, {
					couleur = function(_, _, _, y)
						return if y > 0.94 then nuance(cuir, 0.75) else nuance(cuir, 0.95 + 0.12 * sin(y * 21))
					end,
					cotes = 14,
					pas = 2,
					bout = 0,
				})
			end
			local function plat(px, py, pz) -- semelle à plat
				return px, max(py, 0.035), pz
			end
			peau(tibia, { -- chaussure
				{ jx * 1.03, 0.17, 0.25, 0.07, 0.1 },
				{ jx * 1.03, 0.19, 0.17, 0.125, 0.165 },
				{ jx * 1.03, 0.2, 0.02, 0.138, 0.17 },
				{ jx * 1.05, 0.15, -0.16, 0.142, 0.13 },
				{ jx * 1.07, 0.115, -0.34, 0.15, 0.1 },
				{ jx * 1.08, 0.095, -0.46, 0.11, 0.075 },
			}, { couleur = cuir, cotes = 14, pas = 2, forme = plat })
			peau(tibia, { -- semelle
				{ jx * 1.03, 0.035, 0.29, 0.07, 0.035 },
				{ jx * 1.03, 0.035, 0.18, 0.14, 0.035 },
				{ jx * 1.05, 0.035, -0.16, 0.158, 0.035 },
				{ jx * 1.08, 0.035, -0.4, 0.15, 0.035 },
				{ jx * 1.09, 0.035, -0.52, 0.07, 0.035 },
			}, {
				couleur = if plan.baskets then { 240, 238, 232 } else nuance(cuir, 0.45),
				cotes = 10,
				pas = 2,
				carre = 1.8,
			})
			if not plan.bottes then
				for k = 0, 2 do -- lacets
					local z = -0.08 - k * 0.075
					peau(tibia, {
						{ jx * 1.05 - 0.06, 0.29 - k * 0.022, z, 0.012, 0.012 },
						{ jx * 1.05, 0.312 - k * 0.026, z, 0.012, 0.012 },
						{ jx * 1.05 + 0.06, 0.29 - k * 0.022, z, 0.012, 0.012 },
					}, { couleur = { 232, 226, 212 }, cotes = 5, pas = 1, selonX = true })
				end
			end
			table.insert(membres, jambe)
			if tibia ~= jambe then
				table.insert(membres, tibia)
			end
		end

		local k = (plan.k or 1) * (if enfant then 0.7 else 1)
		if k ~= 1 then
			for _, m in membres do
				for i, v in m.p do
					m.p[i] = v * k
				end
				for i = 1, 3 do
					m.pivot[i] *= k
				end
			end
		end
		return membres
	end
end
