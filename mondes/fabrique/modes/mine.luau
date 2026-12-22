--[[
	Mine et forge : un bourg sur le plateau, une fosse en gradins aux roches rayées, cinq filons
	du bord jusqu'au fond (lave ou lac). Les minerais, les roches et l'histoire viennent de
	contenus/mine.luau, l'équilibrage de definitions/mine.luau.
]]

local E = {
	taille = 2048,
	contenus = require("../contenus/mine"),
	nom = "mine et forge",
	mots = { "mine", "mining", "miner", "forge", "dig", "digging", "ore" },
	note = 1.5, -- l'affiche regarde une fosse, que la note ne compte pas comme un sujet
	vedettes = { filons = 0.75, bourg = 1 }, -- la fosse vue d'en haut est l'image du jeu
}

-- { dureté, valeur } de chaque minerai, du bord au fond
local RANGS = { { 3, 4 }, { 9, 16 }, { 26, 60 }, { 80, 230 }, { 240, 900 } }
local QUALITES = {
	{ nom = "ordinaire", nomEn = "Common", chance = 55, fois = 1.6 },
	{ nom = "solide", nomEn = "Sturdy", chance = 27, fois = 2.4 },
	{ nom = "raffinée", nomEn = "Refined", chance = 12, fois = 4 },
	{ nom = "héroïque", nomEn = "Heroic", chance = 5, fois = 9 },
	{ nom = "LÉGENDAIRE", nomEn = "LEGENDARY", chance = 1, fois = 30 },
}

function E.titres(ctx)
	return ctx.contenu.titres
end

function E.reliefs(ctx)
	return ctx.contenu.styles
end

function E.relief(ctx)
	local c = ctx.contenu
	local r = ctx.reliefs.carriere(ctx.T, ctx.relief, c.couches, c.fond)
	ctx.carriere = r
	return r
end

local function solDeLaFosse(c): string
	local l = {
		"	local creux = math.sqrt((x - FX) ^ 2 + (z - FZ) ^ 2)",
		"	if creux < 455 + v * 16 then",
	}
	if c.fond == "lave" then
		table.insert(l, "		if creux < 128 + v * 26 and pente < 0.5 and v > -0.12 then")
		table.insert(l, `			return "CrackedLava"`)
		table.insert(l, "		end")
	end
	table.insert(l, "		if pente > 0.5 then")
	table.insert(l, "			return COUCHES[math.floor(h / 9 + v) % #COUCHES + 1]")
	table.insert(l, "		end")
	table.insert(l, `		return if v > 0.3 then "{c.sol[2]}" else "{c.sol[1]}"`)
	table.insert(l, "	end")
	if c.bosquet then
		table.insert(l, "	if h < 230 and pente < 0.5 and N.collines(x, z, 190, 3, 31) > 0.04 + v * 0.08 then")
		table.insert(l, `		return if v > 0.4 then "LeafyGrass" else "Grass"`)
		table.insert(l, "	end")
	end
	return table.concat(l, "\n")
end

local function arbres(c): string
	local s = "	if (x - FX) ^ 2 + (z - FZ) ^ 2 < 480 ^ 2 then\n		return 0\n	end"
	if c.bosquet then -- désert : des palmeraies sur le plateau
		s ..= "\n	if h < 230 and pente < 0.5 and N.collines(x, z, 190, 3, 31) > 0.06 then"
		s ..= `\n		return 0.6, "{c.bosquet}"\n	end`
	end
	return s
end

-- Toute la fosse, vue de son bord
function E.vues(ctx)
	local a, r = ctx.carriere, {}
	for k = 0, 23 do
		local angle = k * math.pi / 12
		for _, haut in { 26, 60 } do
			local x, z = a.filons[5][1] + math.cos(angle) * 520, a.filons[5][2] + math.sin(angle) * 520
			table.insert(r, { { x, haut, z, a.filons[5][1], 10, a.filons[5][2], 64 }, "fosse", 0.9 })
		end
	end
	return r
end

-- L'affiche : les mineurs au bord du premier gradin, sur du plat, la fosse rayée derrière eux.
function E.affiches(ctx, R)
	local c, r = ctx.carriere.filons[5], {}
	for k = 0, 59 do
		local ux, uz = math.cos(k * math.pi / 30), math.sin(k * math.pi / 30)
		for d = 540, 330, -6 do
			local cadre = { c[1] + ux * d, 9, c[2] + uz * d, c[1], 24, c[2], 60 }
			local h, plat = R.hauteur(cadre[1], cadre[3]), true
			for _, p in { { 13, 5 }, { 12, -4 }, { 9, 1 } } do
				local _, _, y = ctx.dehors(R, cadre, p[1], p[2])
				plat = plat and math.abs(y - h) < 1.8
			end
			local _, _, creux = ctx.dehors(R, cadre, 34, 0)
			if plat and h - creux > 14 then
				table.insert(r, { cadre, "bord" })
				break
			end
		end
	end
	return r
end

function E.composer(ctx)
	local B, c, a = ctx.B, ctx.contenu, ctx.carriere
	local lieux = {
		{
			cle = "depart",
			nom = c.bourg[1],
			nomEn = c.bourg[2],
			x = a.bourg[1],
			z = a.bourg[2],
			r = 84,
			y = math.floor(a.plateau / 4) * 4 + 2,
			fixe = true,
			genre = "bourg",
			sol = B.solLieu,
		},
	}
	local minerais, cles = {}, {}
	for k, p in a.filons do
		local m = c.minerais[k]
		table.insert(lieux, {
			cle = `filon{k}`,
			nom = c.lieux[k][1],
			nomEn = c.lieux[k][2],
			x = p[1],
			z = p[2],
			r = 34,
			y = if k == 5 and c.fond == "lac" then 10 else nil,
			fixe = true,
			genre = "filons",
			rang = k,
		})
		cles[p] = `filon{k}`
		minerais[k] = {
			nom = m[1],
			nomEn = m[2],
			icone = m[3],
			couleur = m[4],
			durete = RANGS[k][1],
			valeur = RANGS[k][2],
		}
	end
	local chemin: { any } = { "depart" }
	for _, p in a.chemin do
		table.insert(chemin, cles[p] or p)
	end
	local couleurs = table.clone(B.couleurs)
	for matiere, couleur in c.couleurs or {} do
		couleurs[matiere] = couleur
	end
	return {
		emoji = c.emoji,
		mer = 0,
		tyroliennes = 2,
		moulin = B.moulin,
		grottes = 2,
		arches = 1,
		couleurs = couleurs,
		matiere = ctx.sol.matiere(B, solDeLaFosse(c)),
		foret = ctx.sol.foret(B, arbres(c)),
		lieux = lieux,
		largeurChemin = 9,
		chemins = { chemin },
		jeu = { minerais = minerais, qualites = QUALITES, objets = c.objets },
		monnaie = { nom = "Or", nomEn = "Gold", icone = "🪙" },
		recit = c.recit,
		page = {
			genre = "Simulation",
			joueurs = 12,
			pourquoi = "assez de monde pour les filons à plusieurs, sans file d'attente à la forge",
			contenu = "Le joueur casse des rochers et forge des objets. Aucun combat. La qualité d'une pièce forgée est tirée au sort, avec les chances affichées dans le jeu.",
			en = c.page.en,
			fr = c.page.fr,
		},
	}, {}
end

function E.sujets()
	return {
		miniature = { { "apprenti", 13, 5, -24 }, { "heros", 12, -4, 22 } },
		icone = { { "apprenti", 9.5, 0.8, -20 } },
		hautIcone = 8.5,
	}
end

return E
