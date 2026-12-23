--[[
	Ce qui fait vrai de près : toits en vraies tuiles, gouttières, lucarnes, cheminées, portes,
	pierres du soubassement, lierre, jardins. Complète batir.luau, qui l'appelle avec sa boîte à outils.

	Ces détails tirent leur hasard de leur position : en ajouter ne déplace rien d'autre dans le monde.
]]

local CFrame = require("@lune/roblox").CFrame

return function(B)
	local piece = B.piece
	local M = {}
	local LIBRE = { solide = false }
	local FIN = { solide = false, ombre = false }

	-- Suite de nombres propre à un endroit.
	function M.suite(o, k: number?)
		local etat = math.floor(math.abs(o.X * 13.7 + o.Z * 71.3) * 10 + (k or 0) * 977) % 2147483646 + 1
		return function(a: number, b: number)
			etat = (etat * 48271 + 11) % 2147483647
			return a + (b - a) * etat / 2147483647
		end
	end

	--------------------------------------------------------------------------------
	-- Toits
	--------------------------------------------------------------------------------

	local EPAIS = { Grass = 1.1, WoodPlanks = 0.35, ClayRoofTiles = 0.5 }
	-- Couverture posée pièce par pièce chez le joueur ; un matériau absent d'ici garde le toit plat.
	local COUVERTURE = {
		ClayRoofTiles = { "tuile", "Limestone" },
		Slate = { "ardoise", "Slate" },
		RoofShingles = { "ardoise", "Slate" },
		WoodPlanks = { "planche", "Wood" },
		Grass = { "chaume", "Wood" },
	}
	local GOUTTIERE = { ClayRoofTiles = true, Slate = true, RoofShingles = true }

	-- Toit à deux pans posé à la hauteur de `o`, faîte le long de X. `l` × `p` au sol, `h` de haut.
	-- Chaque pan est d'un seul tenant : le motif des tuiles vient du matériau de Roblox.
	function M.toit(o, l, p, h, s, debord: number?, options)
		local op = options or {}
		local style = COUVERTURE[s.toitM or "Slate"]
		if style and not op.simple then
			B.objet("Toiture", o, {
				g = "couverture",
				style = style[1],
				matiere = style[2],
				long = l,
				prof = p,
				haut = h,
				debord = debord or 1.6,
				couleur = s.toit,
				bois = B.nuance(s.bois, 0.9),
				vieux = s.abandon,
				neige = s.neige,
				epais = op.epais,
				graine = math.floor(M.suite(o)(1, 90)),
			}, function()
				M.toitPlat(o, l, p, h, s, debord, { simple = op.epais ~= nil })
			end)
			if GOUTTIERE[s.toitM or "Slate"] and l > 9 and not s.abandon then
				M.gouttieres(o, l, p, h, debord or 1.6)
			end
		else
			M.toitPlat(o, l, p, h, s, debord, op)
		end
	end

	-- Un seul pan (auvent, appentis) : `o` au milieu du bord haut, le pan descend vers -Z.
	function M.pan(o, l, p, h, s)
		local m = s.toitM or "Slate"
		local style = COUVERTURE[m]
		local function plat()
			local e, long = EPAIS[m] or 0.4, math.sqrt(p * p + h * h)
			piece(
				{ l, e, long },
				o * CFrame.Angles(-math.atan2(h, p), 0, 0) * CFrame.new(0, e / 2, -long / 2),
				s.toit,
				m
			)
		end
		if not style then
			return plat()
		end
		B.objet("Auvent", o, {
			g = "couverture",
			style = style[1],
			matiere = style[2],
			pans = 1,
			long = l,
			prof = p,
			haut = h,
			couleur = s.toit,
			bois = B.nuance(s.bois, 0.9),
			graine = math.floor(M.suite(o)(1, 90)),
		}, plat)
	end

	function M.gouttieres(o, l, p, h, d)
		local long = math.sqrt(h * h + (p / 2) ^ 2) + d
		for _, cote in { 0, math.pi } do
			local q = o
				* CFrame.new(0, h, 0)
				* CFrame.Angles(0, cote, 0)
				* CFrame.Angles(-math.atan2(h, p / 2), 0, 0)
				* CFrame.new(0, -0.12, -long - 0.22)
			local x = l / 2 + d
			B.tuyau(
				(q * CFrame.new(-x, 0, 0)).Position,
				(q * CFrame.new(x, 0, 0)).Position,
				0.26,
				{ 92, 88, 84 },
				"Metal",
				LIBRE
			)
		end
	end

	function M.toitPlat(o, l, p, h, s, debord: number?, options)
		local op = options or {}
		local d, m = debord or 1.6, s.toitM or "Slate"
		local e = EPAIS[m] or 0.4
		local rampe = math.atan2(h, p / 2)
		local long = math.sqrt(h * h + (p / 2) ^ 2) + d
		local large = l + d * 2
		for _, cote in { 0, math.pi } do
			local q = o * CFrame.new(0, h, 0) * CFrame.Angles(0, cote, 0) * CFrame.Angles(-rampe, 0, 0)
			local teinte = B.nuance(s.toit, if cote == 0 then 1 else 0.95)
			piece({ large, e, long + 0.15 }, q * CFrame.new(0, e / 2, -long / 2), teinte, m)
			if not op.simple then
				-- bord plus épais, planches de rive, gouttière
				piece(
					{ large + 0.1, e + 0.2, 1.1 },
					q * CFrame.new(0, e / 2, -long + 0.5),
					B.nuance(teinte, 0.82),
					m,
					LIBRE
				)
				for _, x in { -1, 1 } do
					piece(
						{ 0.3, 0.85, long + 0.1 },
						q * CFrame.new(x * (large / 2 - 0.05), -0.2, -long / 2),
						B.nuance(s.bois, 0.9),
						"Wood",
						LIBRE
					)
				end
			end
		end
		local r = if op.simple then 0.22 else 0.42
		B.tuyau(
			(o * CFrame.new(-large / 2, h + e * 0.7, 0)).Position,
			(o * CFrame.new(large / 2, h + e * 0.7, 0)).Position,
			r,
			B.nuance(s.toit, 0.78),
			m,
			LIBRE
		)
	end

	-- Pyramide à base carrée, pans bien lisses. Le sommet d'une CornerWedgePart est au coin
	-- (+X, +Y, -Z) de sa boîte : orientation vérifiée dans le vrai moteur (maps/evasion-jungle.lua).
	function M.pyramide(o, demi, h, couleur, materiau, options)
		local op = table.clone(options or {})
		op.classe = "CornerWedgePart"
		for k = 0, 3 do
			piece(
				{ demi, h, demi },
				o * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, k * math.pi / 2, 0) * CFrame.new(-demi / 2, 0, demi / 2),
				B.nuance(couleur, 1 - (k % 2) * 0.05),
				materiau,
				op
			)
		end
	end

	-- Cône à huit pans : deux pyramides croisées.
	function M.cone(o, r, h, couleur, materiau, options)
		for k = 0, 1 do
			M.pyramide(o * CFrame.Angles(0, k * math.pi / 4, 0), r * 0.92, h, couleur, materiau, options)
		end
	end

	-- Toit japonais : quatre pans, arêtes marquées, coins qui se relèvent.
	function M.toitJaponais(o, t, s)
		B.objet("ToitJaponais", o * CFrame.new(0, 0.35, 0), {
			g = "toitjaponais",
			long = t,
			prof = t,
			haut = t * 0.32,
			pas = t / 16,
			couleur = s.toit,
			bois = s.bois,
		}, function()
			M.toitJaponaisSimple(o, t, s)
		end)
	end
	function M.toitJaponaisSimple(o, t, s)
		local m, h = s.toitM or "Slate", t * 0.3
		piece({ t * 0.94, 0.5, t * 0.94 }, o * CFrame.new(0, 0.05, 0), B.nuance(s.bois, 0.85), "Wood")
		piece({ t, 0.4, t }, o * CFrame.new(0, 0.5, 0), B.nuance(s.toit, 0.85), m)
		M.pyramide(o * CFrame.new(0, 0.7, 0), t / 2, h, s.toit, m)
		for k = 0, 3 do
			local q = o * CFrame.Angles(0, k * math.pi / 2 + math.pi / 4, 0)
			local bord = t * 0.707
			B.barre(
				(q * CFrame.new(0, 0.8, -bord)).Position,
				(q * CFrame.new(0, 0.8 + h, 0)).Position,
				0.55,
				B.nuance(s.toit, 0.72),
				m,
				LIBRE
			)
			piece(
				{ 0.7, 0.5, t * 0.16 },
				q * CFrame.new(0, 1.15, -bord - t * 0.04) * CFrame.Angles(0.55, 0, 0),
				B.nuance(s.toit, 0.72),
				m,
				LIBRE
			)
		end
	end

	--------------------------------------------------------------------------------
	-- Morceaux de maison
	--------------------------------------------------------------------------------

	-- Fenêtre pleine posée sur un mur ; `q` au centre, dehors vers -Z.
	function M.fenetre(q, l, h, s)
		piece({ l + 0.6, h + 0.6, 0.24 }, q, s.bois, "Wood", LIBRE)
		piece(
			{ l, h, 0.3 },
			q * CFrame.new(0, 0, -0.03),
			s.verre or { 255, 214, 150 },
			"Glass",
			{ solide = false, reflet = 0.1, nom = "Vitre" }
		)
		piece({ 0.16, h, 0.38 }, q * CFrame.new(0, 0, -0.03), s.bois, "Wood", FIN)
		piece({ l + 1, 0.25, 0.7 }, q * CFrame.new(0, -h / 2 - 0.35, -0.2), B.nuance(s.bois, 0.9), "Wood", FIN)
	end

	-- Charpente apparente et fenêtre de grenier des deux pignons.
	function M.pignons(o, l, p, h, s)
		for _, cote in { -1, 1 } do
			local q = o * CFrame.new(cote * (l / 2 + 0.06), 0, 0) * CFrame.Angles(0, -cote * math.pi / 2, 0)
			local function poutre(x1, y1, x2, y2, e)
				B.barre(
					(q * CFrame.new(x1, y1, 0)).Position,
					(q * CFrame.new(x2, y2, 0)).Position,
					e,
					s.bois,
					"Wood",
					FIN
				)
			end
			poutre(-p / 2, 0.1, p / 2, 0.1, 0.5)
			if s.murM == "Plaster" then
				poutre(-p * 0.22, 0.1, -p * 0.12, h * 0.74, 0.36)
				poutre(p * 0.22, 0.1, p * 0.12, h * 0.74, 0.36)
				poutre(-p * 0.14, h * 0.7, p * 0.14, h * 0.7, 0.36)
			else -- bardage : lattes verticales
				for n = -3, 3 do
					local x = n * p / 8
					local haut = h * (1 - math.abs(x) / (p / 2)) - 0.3
					if haut > 1 and n ~= 0 then
						poutre(x, 0.1, x, haut, 0.2)
					end
				end
			end
			if h > 5 then
				M.fenetre(q * CFrame.new(0, h * 0.36, -0.1), 1.8, 2, s)
			end
		end
	end

	-- Couronnement et conduits, au sommet d'une souche de 2 × 2.
	function M.chemine(o, s)
		piece({ 2.5, 0.35, 2.5 }, o * CFrame.new(0, 0.1, 0), B.nuance(s.pierre, 1.08), s.pierreM)
		piece({ 2.2, 0.3, 2.2 }, o * CFrame.new(0, 0.42, 0), B.nuance(s.pierre, 0.9), s.pierreM, LIBRE)
		for _, x in { -0.5, 0.5 } do
			B.colonne(0.36, 1.1, o * CFrame.new(x, 0.55, 0), { 150, 88, 64 }, "Brick", LIBRE)
		end
		return o * CFrame.new(-0.5, 1.7, 0)
	end

	-- Petite fenêtre sortant du toit, tournée vers -Z. `o` au pied du toit, au milieu de la maison.
	function M.lucarne(o, x, p, h, s)
		local avant, haut = -p * 0.33, h * 0.34
		local pente = h / (p / 2)
		local fond = math.min(0, avant + 3 / pente) -- là où son plafond rejoint le grand toit
		local prof = fond - avant + 0.6
		local q = o * CFrame.new(x, haut, avant)
		piece({ 3.4, 3.2, prof }, q * CFrame.new(0, 1.4, prof / 2), s.mur, s.murM, LIBRE)
		M.fenetre(q * CFrame.new(0, 1.6, -0.1), 1.9, 1.8, s)
		local t = q * CFrame.new(0, 3, prof / 2) * CFrame.Angles(0, math.pi / 2, 0)
		for _, cote in { 0, math.pi } do
			local g = t * CFrame.Angles(0, cote, 0)
			piece( -- petit pignon
				{ 0.3, 1.3, 1.7 },
				g * CFrame.new(prof / 2 - 0.15, 0.65, -0.85),
				s.mur,
				s.murM,
				{ classe = "WedgePart", solide = false }
			)
		end
		M.toit(t, prof, 3.4, 1.4, s, 0.5, { epais = 0.5 })
	end

	-- Porte ouverte vers l'intérieur. `q` au seuil, dehors vers -Z.
	function M.porte(q, s)
		local g = q * CFrame.new(-1.85, 3.6, 0.35) * CFrame.Angles(0, -1.85, 0)
		piece({ 3.6, 7.1, 0.26 }, g * CFrame.new(1.8, 0, 0), B.nuance(s.accent, 0.85), "WoodPlanks", LIBRE)
		for _, y in { -1.8, 1.7 } do
			piece({ 2.5, 2.6, 0.38 }, g * CFrame.new(1.8, y, 0), B.nuance(s.accent, 1.02), "Wood", FIN)
			piece({ 1.6, 0.26, 0.42 }, g * CFrame.new(0.8, y + 1.6, 0), { 52, 50, 52 }, "Metal", FIN)
		end
		piece({ 0.24, 0.5, 0.9 }, g * CFrame.new(3.2, -0.2, 0), { 196, 160, 84 }, "Metal", FIN)
		piece({ 4.2, 0.22, 1.7 }, q * CFrame.new(0, 0.08, -0.2), B.nuance(s.pierre, 0.85), s.pierreM, LIBRE)
	end

	-- Pierres inégales qui dépassent du soubassement, sur la façade et les côtés.
	function M.soubassement(o, l, p, s, alea)
		for _, c in { { 0, l, p }, { math.pi / 2, p, l }, { -math.pi / 2, p, l } } do
			local q = o * CFrame.Angles(0, c[1], 0) * CFrame.new(0, 0, -c[3] / 2 - 0.8)
			local x = -c[2] / 2 - 0.7
			while x < c[2] / 2 - 0.4 do
				local w = math.min(alea(2.2, 4.4), c[2] / 2 + 0.7 - x)
				if c[1] ~= 0 or math.abs(x + w / 2) > 2.6 then
					piece(
						{ w - 0.14, alea(0.9, 1.35), alea(0.3, 0.6) },
						q * CFrame.new(x + w / 2, alea(0.2, 0.42), 0),
						B.nuance(s.pierre, alea(0.8, 1.14)),
						s.pierreM,
						FIN
					)
				end
				x += w
			end
		end
	end

	-- Lierre : feuillage plaqué contre un mur, plus large en bas. `q` au pied, dehors vers -Z.
	function M.lierre(q, large, haut, alea)
		local plan = {
			g = "lierre",
			large = math.round(large * 4) / 4,
			haut = math.round(haut * 2) / 2,
			couleur = { 74, 98, 50 },
			graine = math.floor(alea(1, 3.99)),
		}
		B.objet("Lierre", q, plan, function()
			for n = 0, 7 do
				local t = n / 7
				local r = alea(0.5, 0.95) * (1.2 - 0.45 * t)
				local x, y = alea(-1, 1) * large * (1 - 0.35 * t), 0.4 + t * haut
				B.tuyau(
					(q * CFrame.new(x, y, 0.05)).Position,
					(q * CFrame.new(x, y, -0.06 - alea(0.02, 0.14))).Position,
					r,
					B.nuance({ 74, 98, 50 }, alea(0.7, 1.25)),
					"LeafyGrass",
					FIN
				)
			end
		end)
	end

	-- Haie taillée entre deux points posés au sol, dessus et bords irréguliers.
	function M.haie(a, b, haut, alea, pas: number?)
		local v = b.Position - a.Position
		local n = math.max(1, math.ceil(v.Magnitude / 46)) -- un objet par morceau de 46 studs au plus
		local long = v.Magnitude / n
		local cap = CFrame.lookAt(a.Position, b.Position)
		for i = 0, n - 1 do
			local o = cap * CFrame.new(0, 0, -(i + 0.5) * long)
			local plan = {
				g = "haie",
				long = math.round(long * 2) / 2,
				haut = haut,
				couleur = { 72, 100, 52 },
				graine = math.floor(alea(1, 3.99)),
			}
			B.objet("Haie", o, plan, function()
				local k = math.max(1, math.floor(long / (pas or 3.2)))
				for q = 0, k - 1 do
					piece(
						{ alea(1.5, 1.9), haut * alea(0.9, 1.08) + 0.5, long / k + 0.35 },
						o * CFrame.new(alea(-0.12, 0.12), haut / 2 - 0.25, long / 2 - (q + 0.5) * long / k),
						B.nuance({ 72, 100, 52 }, alea(0.86, 1.14)),
						"LeafyGrass"
					)
				end
			end)
		end
	end

	-- Derrière la maison : potager, corde à linge ou haie. `q` au sol, au milieu.
	function M.jardin(q, genre, s, alea)
		if genre == 0 then
			piece({ 9, 0.4, 5 }, q * CFrame.new(0, 0.05, 0), { 92, 70, 50 }, "Ground", LIBRE)
			for n = 0, 2 do
				piece({ 8.2, 0.35, 0.8 }, q * CFrame.new(0, 0.3, -1.6 + n * 1.6), { 78, 58, 42 }, "Mud", FIN)
				for k = 0, 4 do
					B.boule(
						alea(0.3, 0.55),
						q * CFrame.new(-3.4 + k * 1.7, 0.6, -1.6 + n * 1.6),
						B.nuance({ 96, 138, 66 }, alea(0.8, 1.2)),
						"LeafyGrass",
						FIN
					)
				end
			end
		elseif genre == 1 then
			for _, x in { -4.2, 4.2 } do
				B.colonne(0.18, 6, q * CFrame.new(x, 0, 0), s.bois, "Wood")
			end
			B.barre(
				(q * CFrame.new(-4.2, 5.7, 0)).Position,
				(q * CFrame.new(4.2, 5.7, 0)).Position,
				0.07,
				{ 220, 214, 200 },
				"Carpet",
				FIN
			)
			for k, c in { { 236, 232, 222 }, s.accent, { 120, 146, 170 }, { 236, 232, 222 } } do
				local h = alea(1.8, 3.2)
				piece(
					{ alea(1.2, 1.8), h, 0.08 },
					q * CFrame.new(-5 + k * 2, 5.6 - h / 2, 0) * CFrame.Angles(alea(-0.08, 0.08), 0, 0),
					c,
					"Carpet",
					LIBRE
				)
			end
		else
			M.haie(q * CFrame.new(-6, 0, 0), q * CFrame.new(6, 0, 0), 2.6, alea)
		end
	end

	return M
end
