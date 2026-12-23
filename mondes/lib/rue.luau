--[[
	La rue : immeubles, voitures et mobilier de ville. Complète batir.luau.
	Comme dans details.luau, le hasard vient de la position : rien d'autre ne bouge dans le monde.
]]

local roblox = require("@lune/roblox")
local CFrame, Enum, Instance = roblox.CFrame, roblox.Enum, roblox.Instance

return function(B, Details)
	local piece = B.piece
	local M = {}
	local LIBRE = { solide = false }
	local FIN = { solide = false, ombre = false }
	local PIERRE = { 206, 198, 184 }
	local METAL = { 58, 60, 64 }

	--------------------------------------------------------------------------------
	-- Immeubles
	--------------------------------------------------------------------------------

	-- Fenêtre d'étage : encadrement de pierre, vitre, croisillon et appui.
	local function fenetre(q, alea, clair, balcon, devant)
		local allume = alea(0, 1) < 0.35
		if devant ~= nil then
			piece({ 5.2, 6.7, 0.3 }, q * CFrame.new(0, 0, -0.02), clair, "Limestone", LIBRE)
		end
		piece(
			{ 4, 5.5, 0.4 },
			q * CFrame.new(0, 0, -0.06),
			if allume then { 255, 220, 160 } else { 104, 130, 148 },
			"Glass",
			{ reflet = 0.18, nom = if allume then "Vitre" else nil, ombre = false }
		)
		if not devant then -- côtés et arrière, vus de loin : l'encadrement suffit
			return
		end
		piece({ 0.22, 5.5, 0.5 }, q * CFrame.new(0, 0, -0.08), { 236, 232, 224 }, "Wood", FIN)
		piece({ 4, 0.2, 0.5 }, q * CFrame.new(0, 1.1, -0.08), { 236, 232, 224 }, "Wood", FIN)
		if not balcon then
			piece({ 5.8, 0.45, 1 }, q * CFrame.new(0, -3.5, -0.25), clair, "Limestone", LIBRE)
			return
		end
		piece({ 7, 0.5, 2.8 }, q * CFrame.new(0, -3.5, -1.3), clair, "Limestone", LIBRE)
		piece({ 7, 0.2, 0.24 }, q * CFrame.new(0, -0.6, -2.55), METAL, "Metal", FIN)
		for k = 0, 4 do
			piece({ 0.14, 2.7, 0.14 }, q * CFrame.new(-3.3 + k * 1.65, -1.9, -2.55), METAL, "Metal", FIN)
		end
		if alea(0, 1) < 0.5 then -- jardinière
			local plan = { g = "facade", large = 4, haut = 1, volets = 0, bois = { 150, 92, 66 }, accent = METAL }
			plan.fleur, plan.fleur2 = { 226, 74, 84 }, { 246, 176, 196 }
			B.objet("Jardiniere", q * CFrame.new(0, -1.9, -1.2), plan, function()
				piece({ 4.4, 0.7, 0.7 }, q * CFrame.new(0, -2.9, -2.1), { 150, 92, 66 }, "Brick", FIN)
				piece({ 4.2, 0.9, 0.8 }, q * CFrame.new(0, -2.2, -2.1), { 82, 118, 58 }, "LeafyGrass", FIN)
			end)
		end
	end

	-- Rez-de-chaussée : vitrines encadrées, allège, porte vitrée au milieu et objets exposés.
	local function boutique(o, l, p, couleur, accent, alea)
		local z = -p / 2
		local menuiserie = if accent then B.nuance(accent, 0.55) else B.nuance(couleur, 0.42)
		local travees = math.max(3, math.floor(l / 9))
		if travees % 2 == 0 then
			travees -= 1
		end
		local pas = (l - 2) / travees
		for k = 0, travees - 1 do
			local q = o * CFrame.new(-l / 2 + 1 + (k + 0.5) * pas, 0, z)
			local porte = k == (travees - 1) / 2
			local verre = { transparence = 0.4, reflet = 0.2, ombre = false }
			if porte then
				piece({ pas - 1.2, 9.6, 0.3 }, q * CFrame.new(0, 5.6, 0.1), { 170, 196, 208 }, "Glass", verre)
				for _, x in { -1, 0, 1 } do
					piece({ 0.35, 9.6, 0.5 }, q * CFrame.new(x * (pas - 1.2) / 2, 5.6, 0), menuiserie, "Wood", FIN)
				end
				piece({ pas - 1.2, 0.35, 0.5 }, q * CFrame.new(0, 8.4, 0), menuiserie, "Wood", FIN)
				for _, x in { -0.5, 0.5 } do
					piece({ 0.16, 1.8, 0.2 }, q * CFrame.new(x, 4.8, -0.4), { 206, 178, 110 }, "Metal", FIN)
				end
				piece({ pas, 0.5, 2 }, q * CFrame.new(0, 0.75, -1), PIERRE, "Limestone")
			else
				piece({ pas - 0.8, 2, 0.8 }, q * CFrame.new(0, 1.8, 0.1), menuiserie, "WoodPlanks")
				piece({ pas - 1.2, 7.2, 0.3 }, q * CFrame.new(0, 6.4, 0.1), { 176, 206, 220 }, "Glass", verre)
				piece({ pas - 1.2, 0.3, 0.5 }, q * CFrame.new(0, 8.4, 0), menuiserie, "Wood", FIN)
				for n = -1, if accent then 1 else -1, 2 do -- ce qui est exposé
					local h = alea(0.9, 2.2)
					piece(
						{ alea(0.9, 1.6), h, 0.8 },
						q * CFrame.new(n * pas * 0.26, 2.9 + h / 2, 0.62) * CFrame.Angles(0, alea(-0.5, 0.5), 0),
						({ { 196, 92, 70 }, { 222, 184, 96 }, { 96, 138, 150 }, { 120, 150, 92 } })[1 + math.floor(
							alea(0, 3.99)
						)],
						"Carpet",
						FIN
					)
				end
			end
		end
		for k = 0, travees do -- pilastres entre les travées
			piece({ 1, 11.6, 1 }, o * CFrame.new(-l / 2 + 1 + k * pas, 6.4, z - 0.15), menuiserie, "Wood")
		end
	end

	-- Toiture-terrasse : gravier, acrotère, édicule d'escalier, ventilation, réservoir ou antenne.
	local function terrasse(o, l, p, h, clair, alea)
		piece({ l - 1, 0.3, p - 1 }, o * CFrame.new(0, h + 0.2, 0), { 118, 114, 108 }, "Pebble")
		for _, x in { -1, 1 } do
			piece({ 0.8, 2.2, p }, o * CFrame.new(x * (l / 2 - 0.4), h + 1, 0), clair, "Limestone")
			piece({ l, 2.2, 0.8 }, o * CFrame.new(0, h + 1, x * (p / 2 - 0.4)), clair, "Limestone")
		end
		local e = o * CFrame.new(l * 0.2, h + 0.3, p * 0.14)
		piece({ 8, 6.4, 7 }, e * CFrame.new(0, 3.2, 0), B.nuance(clair, 0.86), "Brick")
		piece({ 9, 0.5, 8 }, e * CFrame.new(0, 6.6, 0), METAL, "Metal")
		piece({ 2.8, 5, 0.3 }, e * CFrame.new(-1.4, 2.6, -3.6), { 92, 104, 108 }, "Metal", LIBRE)
		for k = 0, 1 do -- climatiseurs
			local q = o * CFrame.new(-l * 0.24 + k * 6, h + 0.3, p * (0.2 - k * 0.12))
			piece({ 4, 2.6, 3 }, q * CFrame.new(0, 1.6, 0), { 176, 178, 176 }, "Metal")
			B.colonne(1.1, 0.2, q * CFrame.new(0, 2.9, 0), METAL, "DiamondPlate", FIN)
		end
		for k = 0, 2 do -- conduits
			B.colonne(0.45, alea(2, 3.6), o * CFrame.new(-l * 0.34, h + 0.3, -p * 0.2 + k * 2), METAL, "Metal")
		end
		if alea(0, 1) < 0.55 then -- réservoir d'eau en bois sur pieds
			local q = o * CFrame.new(-l * 0.26, h + 0.3, -p * 0.24)
			for _, x in { -1.8, 1.8 } do
				for _, z in { -1.8, 1.8 } do
					piece({ 0.4, 4, 0.4 }, q * CFrame.new(x, 2, z), METAL, "Metal")
				end
			end
			B.colonne(3, 6, q * CFrame.new(0, 4, 0), { 132, 96, 68 }, "WoodPlanks")
			B.cone(q * CFrame.new(0, 10, 0), 3.4, 2.4, { 74, 70, 68 }, "Metal")
		else
			local q = o * CFrame.new(l * 0.36, h, -p * 0.3)
			B.colonne(0.16, 12, q, METAL, "Metal", FIN)
			for k = 0, 2 do
				piece({ 3.4 - k * 0.8, 0.14, 0.14 }, q * CFrame.new(0, 8 + k * 1.6, 0), METAL, "Metal", FIN)
			end
		end
	end

	function M.immeuble(o, l, p, etages, couleur, enseigne: string?, accent)
		local alea = Details.suite(o)
		local h = 13 + etages * 11
		local clair = B.nuance(PIERRE, alea(0.94, 1.08))
		local mur = if l > 40 then "Limestone" else "Brick"
		-- un petit immeuble sur deux finit par un toit d'ardoise au lieu d'une terrasse
		local pente = not enseigne and etages < 5 and alea(0, 1) < 0.6
		piece({ l + 2, 1, p + 2 }, o * CFrame.new(0, 0.3, 0), { 150, 150, 152 }, "Concrete")
		piece({ l, 12, p - 2 }, o * CFrame.new(0, 6.6, 1), B.nuance(couleur, 0.7), mur)
		boutique(o, l, p, couleur, accent, alea)
		piece({ l + 1.2, 1.4, p + 1.2 }, o * CFrame.new(0, 12.8, 0), clair, "Limestone")
		piece({ l + 1.9, 0.5, p + 1.9 }, o * CFrame.new(0, 13.6, 0), clair, "Limestone")
		if etages > 0 then
			piece({ l - 0.6, h - 13, p - 0.6 }, o * CFrame.new(0, 13 + (h - 13) / 2, 0), couleur, mur)
			for _, x in { -1, 1 } do -- chaînes d'angle
				for _, z in { -1 } do -- sur la façade seulement
					for e = 0, etages * 2 - 1 do
						local grand = if e % 2 == 0 then 2.4 else 1.6
						piece(
							{ grand, 5.2, 4 - grand },
							o
								* CFrame.new(
									x * (l / 2 - grand / 2 + 0.1),
									13.9 + (e + 0.5) * (h - 13) / (etages * 2),
									z * (p / 2 - (4 - grand) / 2 + 0.1)
								),
							B.nuance(clair, alea(0.93, 1.03)),
							"Limestone",
							LIBRE
						)
					end
				end
			end
		end
		for e = 0, etages - 1 do
			local y = 13.4 + e * 11 + 5.4
			if e > 0 then -- bandeau entre deux étages
				piece({ l + 0.3, 0.5, p + 0.3 }, o * CFrame.new(0, y - 5.6, 0), clair, "Limestone")
			end
			for cote = 0, 3 do
				local large, prof = if cote % 2 == 0 then l else p, if cote % 2 == 0 then p else l
				local nb = math.max(1, math.floor((large - 4) / 8.5))
				for k = 0, nb - 1 do
					fenetre(
						o
							* CFrame.Angles(0, cote * math.pi / 2, 0)
							* CFrame.new((k - (nb - 1) / 2) * ((large - 4) / nb), y, -prof / 2 + 0.2),
						alea,
						clair,
						cote == 0 and e > 0 and (k + e) % 2 == 0,
						if cote == 2 then nil else cote == 0
					)
				end
			end
		end
		for k = 0, 2 do -- corniche en trois ressauts
			piece(
				{ l + 0.6 + k * 0.9, 0.6, p + 0.6 + k * 0.9 },
				o * CFrame.new(0, h - 0.5 + k * 0.6, 0),
				clair,
				"Limestone"
			)
		end
		if pente then
			local s = { toit = { 84, 88, 98 }, toitM = "Slate", bois = { 96, 92, 88 }, mur = couleur, murM = mur }
			local q, ht = o * CFrame.new(0, h + 1, 0), p * 0.34
			B.pignonsPleins(q, l, p, ht, couleur, mur)
			Details.toit(q, l, p, ht, s, 0.9)
			for _, x in { -l * 0.28, l * 0.28 } do
				Details.lucarne(q, x, p, ht, s)
			end
			piece({ 3, ht + 3, 2.2 }, q * CFrame.new(l * 0.42, ht * 0.5 + 1, p * 0.16), couleur, "Brick")
		else
			terrasse(o, l, p, h + 0.9, clair, alea)
		end
		if enseigne then
			local a = accent or { 200, 70, 60 }
			local large = math.min(l - 2, 26)
			piece({ large + 0.8, 4.2, 0.5 }, o * CFrame.new(0, 14.4, -p / 2 - 1), B.nuance(a, 0.5), "Wood")
			local panneau = piece({ large, 3.4, 0.7 }, o * CFrame.new(0, 14.4, -p / 2 - 1.1), a, "SmoothPlastic")
			local g = Instance.new("SurfaceGui")
			g.Face, g.CanvasSize, g.LightInfluence = Enum.NormalId.Front, roblox.Vector2.new(780, 104), 0.2
			local t = Instance.new("TextLabel")
			t.Size, t.BackgroundTransparency, t.TextScaled = roblox.UDim2.fromScale(1, 1), 1, true
			t.Font, t.TextColor3, t.Text = Enum.Font.FredokaOne, B.encre(a), enseigne
			t.Parent = g
			g.Parent = panneau
			local n = math.floor((l - 3) / 3.2)
			for k = 0, n - 1 do -- store rayé et son lambrequin
				local q = o * CFrame.new(-l / 2 + 1.5 + (k + 0.5) * (l - 3) / n, 11.2, -p / 2 - 2.2)
				local c = if k % 2 == 0 then a else { 244, 240, 232 }
				piece({ (l - 3) / n, 0.2, 4.4 }, q * CFrame.Angles(-0.35, 0, 0), c, "Carpet", LIBRE)
				piece({ (l - 3) / n, 0.9, 0.15 }, q * CFrame.new(0, -1.15, -2.05), c, "Carpet", FIN)
			end
		end
		return o * CFrame.new(0, 0, -p / 2 - 5)
	end

	--------------------------------------------------------------------------------
	-- Voiture décapotable : 6,2 × 13 studs, avant vers -Z
	--------------------------------------------------------------------------------

	function M.voiture(o, couleur)
		return B.modele("Voiture", function()
			local peinture = { reflet = 0.14, nom = "Caisse" }
			local chrome = { 190, 192, 198 }
			local caisse = piece({ 6, 1.3, 11.6 }, o * CFrame.new(0, 2, 0), couleur, "SmoothPlastic", peinture)
			piece({ 5.6, 0.8, 12 }, o * CFrame.new(0, 1.1, 0), { 30, 30, 34 }, "SmoothPlastic")
			-- capot bombé, coffre, ailes arrondies au-dessus des roues
			piece(
				{ 5.4, 0.7, 4 },
				o * CFrame.new(0, 2.85, -4.1) * CFrame.Angles(-0.07, 0, 0),
				couleur,
				"SmoothPlastic",
				peinture
			)
			piece(
				{ 3, 0.3, 3.4 },
				o * CFrame.new(0, 3.22, -4) * CFrame.Angles(-0.07, 0, 0),
				couleur,
				"SmoothPlastic",
				peinture
			)
			piece(
				{ 5.4, 0.8, 3 },
				o * CFrame.new(0, 2.9, 4.8) * CFrame.Angles(0.06, 0, 0),
				couleur,
				"SmoothPlastic",
				peinture
			)
			for _, x in { -2.75, 2.75 } do
				for _, z in { -4.2, 4.2 } do
					B.tuyau(
						(o * CFrame.new(x - 0.35, 1.7, z)).Position,
						(o * CFrame.new(x + 0.35, 1.7, z)).Position,
						1.75,
						couleur,
						"SmoothPlastic",
						peinture
					)
				end
				-- portière : joint, poignée, bas de caisse, rétroviseur
				local d = math.sign(x)
				piece({ 0.7, 1, 4.6 }, o * CFrame.new(x, 2.9, 0), couleur, "SmoothPlastic", peinture)
				for _, z in { -2.2, 2.2 } do
					piece(
						{ 0.06, 1.9, 0.08 },
						o * CFrame.new(x + d * 0.36, 2.4, z),
						{ 24, 24, 26 },
						"SmoothPlastic",
						FIN
					)
				end
				piece({ 0.12, 0.16, 0.8 }, o * CFrame.new(x + d * 0.4, 2.8, 1.5), chrome, "Metal", FIN)
				piece({ 0.3, 0.35, 5.4 }, o * CFrame.new(x + d * 0.3, 1.2, 0), chrome, "Metal", FIN)
				piece({ 0.8, 0.5, 0.4 }, o * CFrame.new(x + d * 0.6, 3.7, -2), couleur, "SmoothPlastic", peinture)
			end
			-- pare-brise et son cadre
			local v = o * CFrame.new(0, 4.1, -2.4) * CFrame.Angles(0.6, 0, 0)
			piece({ 5, 1.9, 0.16 }, v, { 150, 190, 210 }, "Glass", { transparence = 0.5, reflet = 0.2 })
			piece({ 5.4, 0.18, 0.26 }, v * CFrame.new(0, 1, 0), chrome, "Metal", FIN)
			for _, x in { -2.6, 2.6 } do
				piece({ 0.18, 2.1, 0.26 }, v * CFrame.new(x, 0, 0), chrome, "Metal", FIN)
			end
			-- habitacle : plancher sombre, tableau de bord, volant, sièges
			piece({ 4.8, 0.2, 5 }, o * CFrame.new(0, 2.7, 0.5), { 38, 32, 30 }, "Carpet", LIBRE)
			piece({ 4.8, 0.8, 0.9 }, o * CFrame.new(0, 3.3, -1.7), { 44, 38, 36 }, "Leather", LIBRE)
			local r = o * CFrame.new(-1.4, 3.7, -1.05) * CFrame.Angles(-0.45, 0, 0)
			for k = 0, 5 do
				local a, b = k * math.pi / 3, (k + 1) * math.pi / 3
				B.tuyau(
					(r * CFrame.new(math.cos(a) * 0.62, math.sin(a) * 0.62, 0)).Position,
					(r * CFrame.new(math.cos(b) * 0.62, math.sin(b) * 0.62, 0)).Position,
					0.08,
					{ 30, 28, 28 },
					"SmoothPlastic",
					FIN
				)
			end
			for _, x in { -1.4, 1.4 } do
				piece({ 2, 0.8, 1.9 }, o * CFrame.new(x, 3.1, 0.5), { 112, 74, 52 }, "Leather")
				piece(
					{ 2, 2, 0.55 },
					o * CFrame.new(x, 4.2, 1.6) * CFrame.Angles(0.15, 0, 0),
					{ 112, 74, 52 },
					"Leather"
				)
				piece({ 1.1, 0.6, 0.4 }, o * CFrame.new(x, 5.4, 1.8), { 112, 74, 52 }, "Leather", LIBRE)
				-- phares ronds dans leur anneau, feux arrière
				for k, f in { { 0.52, chrome, "Metal" }, { 0.4, { 255, 246, 214 }, "Neon" } } do
					B.tuyau(
						(o * CFrame.new(x * 1.5, 2.35, -5.6)).Position,
						(o * CFrame.new(x * 1.5, 2.35, -5.98 - k * 0.05)).Position,
						f[1],
						f[2],
						f[3],
						FIN
					)
				end
				piece({ 1.3, 0.45, 0.2 }, o * CFrame.new(x * 1.45, 2.5, 6.22), { 214, 36, 36 }, "Neon", FIN)
			end
			for k = 0, 3 do -- calandre
				piece({ 2.8, 0.12, 0.2 }, o * CFrame.new(0, 1.9 + k * 0.26, -5.86), chrome, "Metal", FIN)
			end
			for _, z in { -6.15, 6.25 } do -- pare-chocs et plaque
				piece({ 6.1, 0.55, 0.5 }, o * CFrame.new(0, 1.4, z), chrome, "Metal")
				piece({ 1.7, 0.5, 0.1 }, o * CFrame.new(0, 1.42, z * 1.045), { 240, 238, 226 }, "SmoothPlastic", FIN)
			end
			for _, x in { -3, 3 } do
				for _, z in { -4.2, 4.2 } do
					local q = o * CFrame.new(x, 1.35, z)
					for _, a in
						{
							{ 0.5, 1.35, { 26, 26, 28 }, "Rubber" },
							{ 0.56, 0.8, chrome, "Metal" },
							{ 0.6, 0.26, METAL, "Metal" },
						}
					do
						B.tuyau(
							(q * CFrame.new(-a[1], 0, 0)).Position,
							(q * CFrame.new(a[1], 0, 0)).Position,
							a[2],
							a[3],
							a[4]
						)
					end
				end
			end
			return caisse
		end)
	end

	--------------------------------------------------------------------------------
	-- Mobilier : posé au sol, devant vers -Z
	--------------------------------------------------------------------------------

	function M.borneIncendie(o)
		B.colonne(0.55, 0.3, o, { 172, 42, 36 }, "Metal")
		B.colonne(0.4, 2.2, o, { 196, 50, 42 }, "Metal")
		B.boule(0.44, o * CFrame.new(0, 2.25, 0), { 196, 50, 42 }, "Metal")
		B.tuyau(
			(o * CFrame.new(-0.7, 1.5, 0)).Position,
			(o * CFrame.new(0.7, 1.5, 0)).Position,
			0.24,
			{ 214, 206, 190 },
			"Metal",
			FIN
		)
	end

	function M.poubelle(o)
		B.colonne(0.85, 2.8, o, { 52, 72, 60 }, "Metal")
		B.colonne(0.95, 0.3, o * CFrame.new(0, 2.8, 0), { 40, 54, 46 }, "Metal", LIBRE)
		B.colonne(0.45, 0.06, o * CFrame.new(0, 3.1, 0), { 18, 18, 20 }, "SmoothPlastic", FIN)
	end

	function M.boiteLettres(o)
		B.colonne(0.18, 2, o, METAL, "Metal")
		piece({ 1.7, 2.2, 1.3 }, o * CFrame.new(0, 3, 0), { 196, 48, 40 }, "Metal")
		piece({ 1.1, 0.14, 0.1 }, o * CFrame.new(0, 3.6, -0.66), { 20, 20, 22 }, "SmoothPlastic", FIN)
	end

	function M.arceaux(o) -- pour les vélos
		for k = 0, 3 do
			local q = o * CFrame.new(k * 2, 0, 0)
			for _, z in { -0.9, 0.9 } do
				B.colonne(0.12, 2.3, q * CFrame.new(0, 0, z), { 150, 154, 158 }, "Metal")
			end
			piece({ 0.24, 0.24, 2 }, q * CFrame.new(0, 2.35, 0), { 150, 154, 158 }, "Metal", LIBRE)
		end
	end

	function M.feu(o)
		B.colonne(0.45, 0.8, o, METAL, "Metal")
		B.colonne(0.2, 10, o, METAL, "Metal")
		piece({ 1.3, 3.4, 1 }, o * CFrame.new(0, 10.4, -0.3), { 34, 36, 38 }, "Metal")
		for k, c in { { 226, 58, 44 }, { 92, 74, 30 }, { 34, 78, 48 } } do
			B.boule(0.36, o * CFrame.new(0, 12.5 - k * 1.02, -0.72), c, if k == 1 then "Neon" else "Glass", FIN)
		end
	end

	function M.abribus(o, s)
		piece({ 11, 0.35, 4.6 }, o * CFrame.new(0, 8.4, 0), METAL, "Metal")
		for _, x in { -5.2, 5.2 } do
			for _, z in { -1.8, 1.8 } do
				piece({ 0.28, 8.3, 0.28 }, o * CFrame.new(x, 4.1, z), METAL, "Metal")
			end
			piece(
				{ 0.12, 6.6, 3.3 },
				o * CFrame.new(x, 4.3, 0),
				{ 180, 206, 214 },
				"Glass",
				{ transparence = 0.55, reflet = 0.15 }
			)
		end
		piece(
			{ 10.2, 6.6, 0.12 },
			o * CFrame.new(0, 4.3, 1.8),
			{ 180, 206, 214 },
			"Glass",
			{ transparence = 0.55, reflet = 0.15 }
		)
		piece({ 6.4, 0.25, 1.3 }, o * CFrame.new(-1, 1.9, 1), B.nuance(s.bois, 1.1), "WoodPlanks")
		for _, x in { -3.6, 1.6 } do
			piece({ 0.25, 1.8, 1 }, o * CFrame.new(x, 0.9, 1), METAL, "Metal")
		end
		piece({ 2.6, 3.8, 0.1 }, o * CFrame.new(3.4, 4.6, 1.68), { 240, 236, 226 }, "SmoothPlastic", FIN)
		piece({ 2.2, 1.6, 0.12 }, o * CFrame.new(3.4, 5.4, 1.62), { 74, 128, 164 }, "SmoothPlastic", FIN)
	end

	-- Terrasse de café : tables rondes, chaises et parasol.
	function M.cafe(o, couleur)
		for k = -1, 1 do
			local q = o * CFrame.new(k * 9, 0, 0)
			local plan = { g = "terrasse", couleur = couleur, parasol = if k ~= 0 then 1 else nil }
			B.objet("Terrasse", q, plan, function()
				B.colonne(0.14, 2.6, q, METAL, "Metal")
				B.colonne(1.5, 0.16, q * CFrame.new(0, 2.6, 0), { 236, 232, 222 }, "Marble")
				for c = 0, 1 do
					local a = q * CFrame.Angles(0, c * math.pi + 0.3, 0) * CFrame.new(0, 0, -2.4)
					piece({ 1.4, 0.16, 1.4 }, a * CFrame.new(0, 1.7, 0), { 168, 124, 84 }, "WoodPlanks", LIBRE)
					piece({ 1.4, 1.6, 0.14 }, a * CFrame.new(0, 2.7, -0.7), { 168, 124, 84 }, "WoodPlanks", LIBRE)
					for _, x in { -0.55, 0.55 } do
						piece({ 0.12, 1.7, 1.2 }, a * CFrame.new(x, 0.85, 0), METAL, "Metal", FIN)
					end
				end
				if k ~= 0 then
					B.colonne(0.12, 8.6, q * CFrame.new(0, 0, 0), { 232, 228, 220 }, "Metal", FIN)
					B.cone(q * CFrame.new(0, 7.2, 0), 4.4, 1.7, couleur, "Carpet", LIBRE)
				end
			end)
		end
	end

	return M
end
