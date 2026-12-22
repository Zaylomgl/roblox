--[[
	Pêche : cinq îles en couronne autour d'un lagon, reliées par des ponts. L'île du port vend et
	accueille ; chaque autre île ouvre une eau plus riche, avec une meilleure canne. Les poissons,
	les îles et l'histoire viennent de contenus/peche.luau, l'équilibrage de definitions/peche.luau.
]]

local decor = require("../../lib/decor")

local E = {
	taille = 2560,
	contenus = require("../contenus/peche"),
	nom = "pêche",
	mots = { "fish", "fishing", "fisch", "fishes" },
	note = 2,
	pont = 460, -- les ponts d'île en île sont la promenade du jeu
	vedettes = { port = 1, ponton = 0.8 },
}

local VALEURS = { 5, 16, 48, 150, 480 } -- prix du poisson commun de chaque eau
local CANNES = { 0, 2, 4, 6, 8 } -- niveau de canne pour y pêcher
local RARETES = {
	{ nom = "Commun", nomEn = "Common", chance = 60, fois = 1, couleur = { 200, 214, 220 } },
	{ nom = "Peu commun", nomEn = "Uncommon", chance = 26, fois = 2.5, couleur = { 120, 220, 140 } },
	{ nom = "Rare", nomEn = "Rare", chance = 10, fois = 7, couleur = { 100, 170, 255 } },
	{ nom = "Épique", nomEn = "Epic", chance = 3.4, fois = 22, couleur = { 200, 130, 255 } },
	{ nom = "Légendaire", nomEn = "Legendary", chance = 0.6, fois = 120, couleur = { 255, 200, 80 } },
}

function E.titres(ctx)
	return ctx.contenu.titres
end

function E.reliefs(ctx)
	return ctx.contenu.styles
end

function E.relief(ctx)
	local r = ctx.reliefs.archipel(ctx.T, ctx.relief)
	ctx.archipel = r
	return r
end

-- Sol propre à chaque île, avant les règles du paysage.
local function solDesIles(iles): string
	local l = {
		"	local ile, bord = PROCHE(x, z)",
		"	if bord < 1.15 and pente < 0.72 and h > 7 + v * 2 and h < 160 then",
	}
	for k, i in iles do
		table.insert(l, `		{if k == 1 then "if" else "elseif"} ile == {k} then`)
		table.insert(l, `			return if v > 0.34 then "{i[4]}" else "{i[3]}"`)
	end
	table.insert(l, "		end")
	table.insert(l, "	end")
	return table.concat(l, "\n")
end

local function arbresDesIles(B, iles): string
	local l = {
		"	local ile, bord = PROCHE(x, z)",
		"	if bord < 1.15 then",
		"		if pente > 0.85 or h < 5 then",
		"			return 0",
		"		end",
		"		local bois = 0.2 + 0.6 * N.lisse(-0.2, 0.3, N.collines(x, z, 130, 3, 13))",
		"		local autre = N.hasard(x, z, 9) < 0.36",
	}
	if B.foret.rive then
		table.insert(l, "		if h < 13 then")
		table.insert(l, `			return 0.36, "{B.foret.rive}"`)
		table.insert(l, "		end")
	end
	for k, i in iles do
		table.insert(l, `		{if k == 1 then "if" else "elseif"} ile == {k} then`)
		table.insert(l, `			return bois * {i[6]}, if autre then "{i[5][2]}" else "{i[5][1]}"`)
	end
	table.insert(l, "		end")
	table.insert(l, "	end")
	return table.concat(l, "\n")
end

-- L'affiche : au large du port, là où sautent les poissons et où sort le monstre, sans ponton ni
-- pont suspendu devant l'objectif ou dans les tentacules.
function E.affiches(ctx, R)
	local port, r, obstacles = R.lieux.depart, {}, {}
	local jetee, longueur = decor.jetee(R, port)
	for t = 0, longueur + 16, 4 do
		table.insert(obstacles, jetee.Position + jetee.LookVector * t)
	end
	for _, points in R.chemins do
		for i = 1, #points do
			if points[i].pont then
				table.insert(obstacles, { X = points[i].x, Z = points[i].z })
			end
		end
	end
	local function genant(cadre)
		local n = math.sqrt((cadre[4] - cadre[1]) ^ 2 + (cadre[6] - cadre[3]) ^ 2)
		local dx, dz = (cadre[4] - cadre[1]) / n, (cadre[6] - cadre[3]) / n
		for _, p in obstacles do
			local px, pz = p.X - cadre[1], p.Z - cadre[3]
			local devant, cote = px * dx + pz * dz, (pz * dx - px * dz) * ctx.cote
			if
				(devant > -14 and devant < 44 and math.abs(cote) < 22) or (devant - 60) ^ 2 + (cote - 14) ^ 2 < 21 ^ 2
			then
				return true
			end
		end
		return false
	end
	for k = 0, 35 do
		local ux, uz = math.sin(k * math.pi / 18), math.cos(k * math.pi / 18)
		for d = port.r + 50, port.r + 190, 20 do
			local cadre, eau = { port.x + ux * d, 9, port.z + uz * d, port.x, 12, port.z, 58 }, true
			for _, p in { { 0, 0 }, { 12, -4.5 }, { 15, -8 }, { 40, 0 }, { 60, 14 } } do
				local _, _, y = ctx.dehors(R, cadre, p[1], p[2])
				eau = eau and y < R.def.mer - 2
			end
			if eau and not genant(cadre) then
				table.insert(r, { cadre, "large" })
			end
		end
	end
	return r
end

function E.composer(ctx)
	local B, T, c, a = ctx.B, ctx.T, ctx.contenu, ctx.archipel
	local lieux, cles = {}, { "depart", "eau2", "eau3", "eau4", "eau5" }
	for k, i in a.iles do
		-- au bord du lagon, la colline dans le dos
		local d = math.sqrt(i[1] ^ 2 + i[2] ^ 2)
		local recul = i[3] * T.entre(0.26, 0.36)
		lieux[k] = {
			cle = cles[k],
			nom = c.iles[k][1],
			nomEn = c.iles[k][2],
			x = math.round(i[1] * (1 - recul / d)),
			z = math.round(i[2] * (1 - recul / d)),
			r = if k == 1 then 80 else 42,
			y = 10,
			genre = if k == 1 then "port" else "ponton",
			rang = k,
			sol = if k == 1 then B.solLieu else nil,
		}
	end
	local chemin = {}
	for _, p in a.circuit do
		table.insert(chemin, if type(p) == "number" then cles[p] else p)
	end
	table.insert(chemin, "depart")

	local eaux = {}
	for k, poissons in c.poissons do
		eaux[k] = { valeur = VALEURS[k], poissons = poissons }
	end
	return {
		emoji = c.emoji,
		mer = 0,
		tyroliennes = 0,
		moulin = B.moulin,
		grottes = 1,
		arches = 0,
		volumes = if c.volantes then ctx.reliefs.volantes(T, c.volantes, 120, 900, c.matieres, lieux) else nil,
		matiere = ctx.sol.matiere(B, solDesIles(c.iles)),
		foret = ctx.sol.foret(B, arbresDesIles(B, c.iles)),
		lieux = lieux,
		largeurChemin = 8,
		chemins = { chemin },
		jeu = { raretes = RARETES, eaux = eaux, canne = CANNES, monstre = c.monstre },
		monnaie = { nom = "Perles", nomEn = "Pearls", icone = "🐚" },
		recit = c.recit,
		page = {
			genre = "Simulation",
			joueurs = 12,
			pourquoi = "les pontons et le monstre marin se partagent bien à une dizaine",
			contenu = "Pêche et navigation. Un monstre marin de dessin animé se combat à plusieurs, sans sang.",
			en = c.page.en,
			fr = c.page.fr,
		},
	}, {}
end

function E.sujets(ctx)
	local p = ctx.T.melange({ "poisson5", "poisson4", "poisson3" })
	return {
		miniature = { { "monstre", 60, 14, 0 }, { p[1], 12, -4.5, 60, 5 }, { p[2], 15, -8, 70, 7 } },
		icone = { { "monstre", 40, 5, 0 }, { "poisson5", 11, -3, 58, 4.6 } },
		hautIcone = 7,
	}
end

return E
