--[[
	« Vole un œuf » : un camp de huit enclos, puis cinq nids de plus en plus loin le long d'une
	vallée en S. La créature, les nids et l'histoire viennent de contenus/oeufs.luau ; les chiffres
	d'équilibrage se lisent dans definitions/dinos.luau.
]]

local monde = require("../../lib/monde")

local E = {
	taille = 2048,
	contenus = require("../contenus/oeufs"),
	nom = "œufs à voler",
	mots = { "egg", "eggs", "hatch", "pet", "pets" },
	note = 1.9,
	vedettes = { nid = 0.8, enclos = 0.6 }, -- la gardienne sur son nid fait l'image
}

local RANGS = monde.definition("dinos").jeu.rangs
local NIDS = { 350, 110, -130, -390, -650 } -- z de chaque nid : la distance fait la difficulté

function E.titres(ctx)
	return ctx.contenu.titres
end

function E.reliefs(ctx)
	return ctx.contenu.versants
end

function E.relief(ctx)
	local c, T = ctx.contenu, ctx.T
	local r = ctx.reliefs.course(T, ctx.relief, c.bout, T.hasard() < c.mer)
	ctx.axe = r.axe
	return r
end

-- Sol de chaque zone, avant les règles du paysage (plages, falaises et neige restent les siennes).
local function solDesZones(zones): string
	local l = { "	local zone = z + v * 24", "	if pente < 0.72 and h > 6 + v * 2 and h < 150 then" }
	local limites = { 236, -10, -260, -520 }
	for k, z in zones do
		local debut = if k == 1 then "if" elseif limites[k] then "elseif" else "else"
		table.insert(l, `		{debut} {if limites[k] then `zone > {limites[k]} then` else ""}`)
		table.insert(l, `			return if v > 0.34 then "{z[4]}" else "{z[3]}"`)
	end
	table.insert(l, "		end")
	table.insert(l, "	end")
	return table.concat(l, "\n")
end

-- Arbres de chaque zone ; la course elle-même reste dégagée.
local function foret(B, zones): string
	local l = {
		"function(x, z, h, pente, N)",
		"	local e = math.abs(x - AXE(z))",
		`	if h < 6 or pente > 0.9 or h > {B.foret.limite or 300} or e < 22 + 26 * N.hasard(x, z, 4) then`,
		"		return 0",
		"	end",
		"	local bois = 0.16 + 0.62 * N.lisse(-0.22, 0.3, N.collines(x, z, 170, 3, 13)) * N.lisse(20, 120, e)",
		"	local zone, autre = z + 50 * N.bruit(x, z, 90, 16), N.hasard(x, z, 9) < 0.36",
	}
	local limites = { 236, -10, -260, -520 }
	for k, z in zones do
		if limites[k] then
			table.insert(l, `	{if k == 1 then "if" else "elseif"} zone > {limites[k]} then`)
			table.insert(l, `		return bois * {z[6]}, if autre then "{z[5][2]}" else "{z[5][1]}"`)
		else
			table.insert(l, "	end")
			table.insert(l, `	return bois * {z[6]}, if autre then "{z[5][2]}" else "{z[5][1]}"`)
		end
	end
	table.insert(l, "end")
	return table.concat(l, "\n")
end

function E.composer(ctx)
	local B, T, c = ctx.B, ctx.T, ctx.contenu
	local axe = ctx.axe
	local function milieu(z)
		return math.round(axe(z) / 2) * 2
	end

	local lieux = {
		{
			cle = "depart",
			nom = c.camp[1],
			nomEn = c.camp[2],
			x = 0,
			z = 640,
			r = 150,
			y = 16,
			fixe = true,
			genre = "enclos",
		},
	}
	local chemin: { any } = { "depart" }
	for k, z in NIDS do
		local zz = z + T.entier(-14, 14, 2)
		if k > 1 then -- un point entre deux nids : le sentier suit le S
			local m = (NIDS[k - 1] + z) / 2
			table.insert(chemin, { milieu(m), m })
		end
		table.insert(lieux, {
			cle = `nid{k}`,
			nom = c.zones[k][1],
			nomEn = c.zones[k][2],
			x = milieu(zz) + T.entier(-18, 18, 2),
			z = zz,
			r = 38 + k * 2,
			fixe = true,
			genre = "nid",
			rang = k,
		})
		table.insert(chemin, `nid{k}`)
	end

	local rangs = {}
	for k, r in RANGS do
		rangs[k] = table.clone(r)
		rangs[k].couleur, rangs[k].tache = c.oeufs[k][1], c.oeufs[k][2]
	end
	return {
		emoji = c.bete.icone,
		mer = 0,
		monture = "dino",
		tyroliennes = 1,
		moulin = B.moulin,
		grottes = 1,
		arches = 1,
		matiere = ctx.sol.matiere(B, solDesZones(c.zones)),
		foret = foret(B, c.zones),
		lieux = lieux,
		largeurChemin = 11,
		chemins = { chemin },
		jeu = { creature = c.creature, bete = c.bete, rangs = rangs, dinos = c.gardiennes },
		monnaie = { nom = "Pièces", nomEn = "Coins", icone = "🪙" },
		recit = c.recit,
		page = {
			genre = "Simulation",
			joueurs = 8,
			pourquoi = "le monde a huit enclos : un par joueur",
			contenu = `Une créature imaginaire ({c.bete.fr}) poursuit le joueur ; s'il est touché, il perd l'œuf et repart. Pas de sang, pas d'arme.`,
			en = c.page.en,
			fr = c.page.fr,
		},
	}, {}
end

function E.sujets()
	return {
		miniature = {
			{ "selle5", 21, 7, -38 },
			{ "voleur", 12.5, -3, 20 },
			{ "oeuf4", 12.5, -3, 0, 5.8 }, -- au-dessus de sa tête
			{ "selle2", 33, -14, 40 },
		},
		icone = { { "selle5", 16, 3.4, -28 }, { "voleur", 10.5, -2.4, 18 }, { "oeuf3", 10.5, -2.4, 0, 5.8 } },
	}
end

return E
