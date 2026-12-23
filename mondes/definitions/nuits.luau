--[[ « Nuits dans la forêt » : un feu à nourrir, une bête qui rôde, des campeurs à retrouver. ]]

return {
	nom = "nuits",
	titre = "Survive The Dark Forest",
	emoji = "🔥",
	mode = "nuits",
	graine = 13,
	taille = 2048,
	mer = 0,
	tyroliennes = 0,
	grottes = 2,
	arches = 1,
	sousSol = "Rock",
	solChemin = "Ground",

	ravines = { bas = 60, haut = 160, force = 44, taille = 170 },
	falaises = { pas = 30, force = 0.55 },
	forme = function(x, z, N)
		local tx, tz = N.tordre(x, z, 320, 80)
		local d = math.sqrt(x * x + z * z)
		local h = 26 + N.collines(tx, tz, 300, 5, 1) * 26 + N.cretes(tx, tz, 420, 4, 2) * 34 * N.lisse(160, 420, d)
		h += N.lisse(780, 1000, d) * (70 + 150 * N.cretes(x, z, 300, 4, 5))
		local lac = math.sqrt((tx - 380) ^ 2 + (tz + 240) ^ 2)
		return h + (-18 - h) * (1 - N.lisse(110, 230, lac))
	end,

	matiere = function(x, z, h, pente, N)
		local v = N.bruit(x, z, 26, 7) + 0.5 * N.bruit(x, z, 10, 8)
		if h < 4 + v * 2 then
			return "Mud"
		elseif pente > 0.9 + v * 0.2 then
			return N.roche(x, z, h, "Rock", "Slate", "Slate")
		end
		return if v > 0.4 then "LeafyGrass" elseif v < -0.35 then "Ground" else "Grass"
	end,

	mailleArbres = 23,
	nature = {
		flore = {
			{ "mousse", { Grass = 0.015, LeafyGrass = 0.03, Rock = 0.03 } },
		},
	},
	especes = {
		mort = {
			essence = "mort",
			nature = { ecorce = { couleur = { 120, 112, 106 } } },
			port = "boule",
			hauteur = { 16, 28 },
			rayon = { 6, 10 },
			matiere = "Rock",
			couleurTronc = { 120, 112, 106 },
		},
		sapin = {
			essence = "epicea",
			port = "cone",
			hauteur = { 44, 78 },
			rayon = { 9, 14 },
			matiere = "Pavement",
			couleurTronc = { 62, 48, 40 },
		},
		chene = {
			essence = "erable",
			port = "boule",
			hauteur = { 34, 52 },
			rayon = { 12, 17 },
			matiere = "Pavement",
			couleurTronc = { 62, 50, 42 },
		},
	},
	foret = function(x, z, h, pente, N)
		if pente > 0.95 or h < 5 then
			return 0
		end
		-- un peu plus clairsemée autour du village abandonné, l'endroit le plus chargé de la carte
		local clair = if (x - 160) ^ 2 + (z + 640) ^ 2 < 150 ^ 2 then 0.88 else 1
		return clair * (0.5 + 0.42 * N.lisse(-0.3, 0.2, N.collines(x, z, 160, 3, 13))),
			if N.hasard(x, z, 9) < 0.05 then "mort" elseif N.collines(x, z, 120, 2, 14) > 0.3 then "chene" else "sapin"
	end,

	photos = { { photo = { 191, 6, -596, 384, -76, -826, 58 } }, { photo = { 22, 5, 26, -40, 14, -60, 60 } } },
	vues = {
		{ lieu = "depart", recul = 70, haut = 22, cap = 200 },
		{ de = { 430, 190, 560 }, vers = { 60, 40, -60 } },
		{ lieu = "cabane" },
		{ lieu = "lac" },
	},
	lieux = {
		{
			cle = "depart",
			nom = "Le Feu de camp",
			nomEn = "The Campfire",
			x = 0,
			z = 0,
			r = 62,
			genre = "feu",
			sol = "Ground",
			fixe = true,
		},
		{
			cle = "cabane",
			nom = "Cabane du bûcheron",
			nomEn = "Lumberjack Cabin",
			x = 330,
			z = 230,
			r = 32,
			genre = "cabane",
			butin = 1,
		},
		{
			cle = "lac",
			nom = "Ponton du lac noir",
			nomEn = "Black Lake Pier",
			x = 250,
			z = -160,
			r = 28,
			genre = "belvedere",
			campeur = 1,
		},
		{
			cle = "tour",
			nom = "Tour de guet",
			nomEn = "Watchtower",
			x = 600,
			z = 20,
			r = 28,
			genre = "phare",
			butin = 2,
		},
		{
			cle = "chapelle",
			nom = "Chapelle en ruine",
			nomEn = "Ruined Chapel",
			x = -330,
			z = 300,
			r = 38,
			genre = "ruines",
			campeur = 2,
		},
		{
			cle = "avion",
			nom = "Avion écrasé",
			nomEn = "Crashed Plane",
			x = -540,
			z = -80,
			r = 36,
			genre = "avion",
			butin = 3,
		},
		{
			cle = "pierres",
			nom = "Cercle de la Bête",
			nomEn = "Circle Of The Beast",
			x = -260,
			z = -420,
			r = 34,
			genre = "pierres",
			campeur = 3,
		},
		{
			cle = "village",
			nom = "Village abandonné",
			nomEn = "Abandoned Village",
			x = 160,
			z = -640,
			r = 60,
			genre = "hameau",
			butin = 4,
		},
		{
			cle = "camp",
			nom = "Vieux campement",
			nomEn = "Old Campsite",
			x = 60,
			z = 600,
			r = 34,
			genre = "camp",
			campeur = 4,
		},
	},
	largeurChemin = 5,
	chemins = {
		{
			"depart",
			{ 170, 160 },
			"cabane",
			{ 500, 180 },
			"tour",
			{ 580, -260 },
			{ 420, -560 },
			"village",
			{ -80, -560 },
			"pierres",
			{ -440, -280 },
			"avion",
			{ -460, 120 },
			"chapelle",
			{ -160, 480 },
			"camp",
			{ 100, 320 },
			"depart",
		},
		{ "depart", { 120, -60 }, "lac" },
	},

	jeu = { jour = 100, nuit = 80 },
	reliques = 0,
	monnaie = { nom = "Lueurs", nomEn = "Embers", icone = "🕯️" },
	style = {
		abandon = true, -- maisons vides : ni rideaux, ni fleurs, ni fumée
		murs = { { 104, 84, 66 }, { 92, 76, 62 } },
		mur = { 104, 84, 66 },
		murM = "WoodPlanks",
		bois = { 72, 54, 42 },
		toit = { 62, 60, 62 },
		toitM = "RoofShingles",
		pierre = { 104, 104, 104 },
		pierreM = "Slate",
		accent = { 142, 52, 42 },
		lumiere = { 255, 170, 84 },
	},
	couleurs = {
		Grass = { 74, 90, 54 },
		LeafyGrass = { 62, 78, 46 },
		Ground = { 84, 68, 52 },
		Pavement = { 42, 62, 48 },
		Rock = { 96, 96, 96 },
		Slate = { 76, 80, 84 },
		Mud = { 62, 52, 42 },
	},
	eau = { couleur = { 18, 36, 42 }, transparence = 0.2, reflet = 0.8, vague = 0.04, vitesse = 4 },
	lumiere = {
		heure = 15.5,
		latitude = 40,
		luminosite = 2.2,
		ambiance = { 58, 62, 74 },
		exterieur = { 122, 124, 136 },
		atmosphere = {
			densite = 0.42,
			decalage = 0.05,
			couleur = { 176, 172, 176 },
			declin = { 152, 104, 78 },
			eblouissement = 0.5,
			brume = 2.2,
		},
		nuages = { couverture = 0.55, densite = 0.6, couleur = { 214, 200, 200 } },
		etalonnage = { contraste = 0.12, saturation = -0.06, teinte = { 255, 244, 232 } },
	},
}
