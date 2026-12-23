--[[
	Nuits dans la forêt : un feu au milieu d'une clairière, huit lieux dans des bois sombres, une
	bête propre au paysage (lib/creatures.luau, C.RODEURS). Les campeurs et les coffres sont posés
	du plus proche au plus lointain, un sur deux. Contenus dans contenus/nuits.luau.
]]

local E = {
	taille = 2048,
	contenus = require("../contenus/nuits"),
	nom = "nuits à survivre",
	mots = { "nights", "survive", "survival", "campfire" },
	note = 1.75,
	ras = true, -- vue d'en haut, la forêt cache tout
	vedettes = { feu = 1.1, hameau = 0.8 },
}

-- Même paysage, à la tombée du jour : chaque couleur est assombrie, les longueurs ne bougent pas.
local function assombrir(t, f: number)
	if type(t) ~= "table" then
		return t
	end
	local couleur = #t == 3 and type(t[1]) == "number" and type(t[2]) == "number" and type(t[3]) == "number"
	local r = {}
	for k, v in t do
		r[k] = if couleur then math.round(v * f) else assombrir(v, f)
	end
	return r
end

-- Maisons vides : ni rideaux, ni fleurs, ni fumée.
local function deserte(style)
	local r = table.clone(style)
	r.abandon = true
	return r
end

function E.titres(ctx)
	return ctx.contenu.titres
end

function E.reliefs()
	return { "clairiere" }
end

function E.relief(ctx)
	return ctx.reliefs.recettes.clairiere(ctx.T)
end

function E.composer(ctx)
	local B, T, c = ctx.B, ctx.T, ctx.contenu
	local grille = ctx.carte.nouvelle(ctx.brut())
	local demandes, noms = {}, {}
	for _, l in T.melange(c.lieux) do
		table.insert(demandes, { cle = l[1], genre = l[1] })
		noms[l[1]] = l
	end
	local feu = { cle = "depart", genre = "feu", x = 0, z = 0, r = 62 }
	local poses, raison = ctx.carte.lieux(grille, demandes, { portee = 640, ecart = 150, deja = { feu } }, T)
	if not poses then
		return nil, raison
	end
	local chemins, ordre, peine, longueur = ctx.carte.sentiers(grille, poses)
	if not chemins then
		return nil, ordre
	elseif peine > 2.5 then
		return nil, `sentiers trop rudes ({string.format("%.2f", peine)})`
	end

	-- un campeur, un coffre, un campeur… en s'éloignant du feu
	local rangs = table.clone(poses)
	table.sort(rangs, function(a, b)
		return a.x * a.x + a.z * a.z < b.x * b.x + b.z * b.z
	end)
	local role = {}
	for k, p in rangs do
		if k > 1 then
			role[p.cle] = { campeur = k % 2 == 0, numero = math.floor(k / 2) }
		end
	end
	local lieux = {}
	for _, p in poses do
		local n, r = noms[p.cle] or { "feu", c.feu[1], c.feu[2] }, role[p.cle]
		table.insert(lieux, {
			cle = p.cle,
			nom = n[2],
			nomEn = n[3],
			x = p.x,
			z = p.z,
			r = p.r,
			genre = p.genre,
			fixe = true,
			sol = if p.genre == "feu" then "Ground" else nil,
			campeur = if r and r.campeur then r.numero else nil,
			butin = if r and not r.campeur then r.numero else nil,
		})
	end
	local dense = setmetatable({ densite = { creux = -0.55, plein = 0, max = 0.94 } }, { __index = B })
	return {
		emoji = c.emoji,
		mer = 0,
		tyroliennes = 0,
		grottes = 2,
		arches = 1,
		mailleArbres = c.maille or 23,
		matiere = ctx.sol.matiere(B),
		foret = ctx.sol.foret(dense),
		especes = assombrir(B.especes, c.ombre),
		nature = assombrir(B.nature, c.ombre),
		couleurs = assombrir(B.couleurs, c.ombre),
		eau = assombrir(B.eau, c.ombre),
		style = deserte(B.style),
		lumiere = T.choix(c.lumieres),
		lieux = lieux,
		largeurChemin = 5,
		chemins = chemins,
		jeu = { jour = 100, nuit = 80, rodeur = c.rodeur },
		reliques = 0,
		monnaie = { nom = "Lueurs", nomEn = "Embers", icone = "🕯️" },
		recit = c.recit,
		page = {
			genre = "Survival",
			joueurs = 8,
			pourquoi = "un petit groupe qui s'entraide ; au-delà, le feu devient trop facile à nourrir",
			contenu = `Ambiance sombre. Une créature imaginaire ({c.nomBete}) poursuit les joueurs la nuit et peut les mettre à terre. Peur légère, pas de sang, pas d'arme à feu. À déclarer dans la partie « peur » du questionnaire.`,
			en = c.page.en,
			fr = c.page.fr,
		},
	}, { longueur = longueur, peine = peine }
end

function E.sujets()
	return {
		miniature = {
			{ "bete", 27, 10, 0 },
			{ "torche", 12, -1, 0 },
			{ "campeur1", 14, -6, 150 },
			{ "heros", 12, 3, 165 },
		},
		icone = { { "bete", 25, 4, -20 }, { "torche", 12, -4, 0 } },
	}
end

return E
