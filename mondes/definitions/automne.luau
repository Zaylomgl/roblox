--[[ Vallée d'automne : érables rouges, lac miroir, brume du matin, sanctuaires de bois. ]]

local RIVIERE = { { 0, 0 }, { 420, 420 }, { 380, 900 }, { 760, 1400 }, { 700, 2300 } }

return {
	nom = "automne",
	titre = "Maple Valley",
	emoji = "🍁",
	mode = "exploration",
	graine = 205,
	taille = 4096,
	mer = 0,
	tyroliennes = 3,
	thermiques = 8,
	moulin = true,
	grottes = 4,
	arches = 2,
	sousSol = "Rock",
	solChemin = "Ground",

	ravines = { bas = 80, haut = 230, force = 84, taille = 215 },
	falaises = { pas = 42, force = 0.65 },
	forme = function(x, z, N)
		local tx, tz = N.tordre(x, z, 560, 120)
		local lac = math.sqrt((tx + 60) ^ 2 + ((tz + 40) * 1.35) ^ 2)
		local d = N.versLigne(tx, tz, RIVIERE)
		local vallee = N.lisse(330, 1250, math.min(lac, d * 1.5 + 250))
		local mont = 80 + N.cretes(tx, tz, 1300, 5) * 470 + N.collines(x, z, 240, 4, 2) * 40
		local pied = 15 + N.collines(x, z, 230, 4, 1) * 17
		local h = pied + (mont - pied) * vallee ^ 1.4
		h += (-30 - h) * (1 - N.lisse(250, 345, lac + 40 * N.bruit(x, z, 170, 3)))
		return h + (-12 - h) * (1 - N.lisse(24, 58, d))
	end,

	matiere = function(x, z, h, pente, N, px, pz)
		local v = N.bruit(x, z, 32, 7) + 0.5 * N.bruit(x, z, 12, 8)
		if h < 3 + v * 2 then
			return if v > 0 then "Pavement" else "Mud"
		end
		if h > 240 and N.neige(x, z, h, pente, px, pz, 325) then
			return "Snow"
		elseif pente > 1 + v * 0.2 then
			return N.roche(x, z, h, "Rock", "Slate", "Limestone")
		elseif pente > 0.72 + v * 0.12 then
			return if h > 130 then "Slate" else "Ground"
		elseif h > 270 + v * 40 then
			return "Slate"
		end
		return if v > 0.42 then "LeafyGrass" elseif v < -0.7 then "Ground" else "Grass"
	end,

	mailleArbres = 27,
	nature = {
		flore = {
			{
				"tournesol",
				{ Grass = 0.025 },
				{ H = 2.8, corolle = 0.55, nb = 6, couleur = { 232, 126, 34 }, seconde = { 150, 50, 24 } },
			},
			{ "mousse", { Grass = 0.01, LeafyGrass = 0.03, Rock = 0.03 } },
		},
		nenuphars = true,
		herbe = {
			couleurs = { { 146, 132, 66 }, { 124, 114, 58 }, { 172, 150, 82 } },
			fleurs = { { 236, 228, 214 }, { 190, 90, 40 }, { 214, 160, 60 } },
			epis = { 196, 168, 104 },
		},
		fougere = { { 168, 104, 44 }, { 146, 86, 40 }, { 186, 132, 58 } },
		roche = { couleur = { 122, 118, 112 }, lichen = { 134, 138, 96 }, force = 0.5 },
	},
	especes = {
		erable = {
			essence = "erable",
			nature = { feuillage = { couleurs = { { 176, 58, 30 }, { 146, 40, 28 }, { 204, 88, 36 } } } },
			port = "boule",
			hauteur = { 26, 46 },
			rayon = { 10, 17 },
			matiere = "LeafyGrass",
			couleurTronc = { 82, 66, 56 },
		},
		erableOr = {
			essence = "erable",
			nature = { feuillage = { couleurs = { { 214, 122, 36 }, { 196, 98, 32 }, { 226, 156, 52 } } } },
			port = "boule",
			hauteur = { 24, 42 },
			rayon = { 10, 16 },
			matiere = "Sandstone",
			couleurTronc = { 82, 66, 56 },
		},
		bouleau = {
			essence = "bouleau",
			nature = { feuillage = { couleurs = { { 222, 176, 58 }, { 206, 154, 46 }, { 232, 198, 86 } } } },
			port = "boule",
			hauteur = { 30, 46 },
			rayon = { 8, 12 },
			matiere = "Sandstone",
			couleurTronc = { 214, 208, 198 },
			tronc = "Limestone",
		},
		sapin = {
			essence = "epicea",
			port = "cone",
			hauteur = { 34, 58 },
			rayon = { 8, 12 },
			matiere = "Mud",
			couleurTronc = { 70, 56, 46 },
		},
	},
	foret = function(x, z, h, pente, N)
		local lisiere = 262 + N.bruit(x, z, 210, 18) * 90
		if h < 7 or pente > 0.95 or h > lisiere then
			return 0
		end
		local bois = N.lisse(-0.35, 0.2, N.collines(x, z, 300, 3, 13)) * 0.9
		local melange = N.collines(x, z, 170, 2, 14)
		if h > 170 or melange < -0.42 then
			return bois * (1 - N.lisse(lisiere - 95, lisiere, h) * 0.9), "sapin"
		end
		return bois, if melange > 0.18 then "bouleau" elseif N.bruit(x, z, 46, 17) > 0.1 then "erableOr" else "erable"
	end,

	photos = {
		{ photo = { 381, 7, 936, 295, 15, 910, 56 } },
		{ photo = { 489, 6, 753, 296, 24, 983, 58 } },
	},
	vues = { { de = { 430, 170, 560 }, vers = { -180, 30, -220 } } },
	lieux = {
		{
			cle = "depart",
			nom = "Village de Momiji",
			nomEn = "Momiji Village",
			x = 330,
			z = 260,
			r = 74,
			genre = "village",
			sol = "Cobblestone",
		},
		{
			cle = "sanctuaire",
			nom = "Sanctuaire du lac",
			nomEn = "Lake Shrine",
			x = -120,
			z = 420,
			r = 44,
			genre = "sanctuaire",
		},
		{
			cle = "pont",
			nom = "Pont des lanternes",
			nomEn = "Lantern Bridge",
			x = 560,
			z = 760,
			r = 32,
			genre = "belvedere",
		},
		{ cle = "source", nom = "Source chaude", nomEn = "Hot Spring", x = -560, z = 260, r = 36, genre = "source" },
		{
			cle = "pagode",
			nom = "Pagode du matin",
			nomEn = "Morning Pagoda",
			x = -620,
			z = -280,
			r = 40,
			genre = "pagode",
		},
		{
			cle = "cimetiere",
			nom = "Pierres moussues",
			nomEn = "Mossy Stones",
			x = -260,
			z = -620,
			r = 38,
			genre = "pierres",
		},
		{ cle = "col", nom = "Col des nuages", nomEn = "Cloud Pass", x = 220, z = -860, r = 32, genre = "belvedere" },
		{
			cle = "camp",
			nom = "Clairière dorée",
			nomEn = "Golden Clearing",
			x = 640,
			z = -420,
			r = 40,
			genre = "camp",
		},
		{
			cle = "torii",
			nom = "Chemin des mille portes",
			nomEn = "Thousand Gates",
			x = 780,
			z = 60,
			r = 36,
			genre = "sanctuaire",
		},
		{ cle = "moulin", nom = "Vieux moulin", nomEn = "Old Mill", x = 160, z = 1000, r = 38, genre = "phare" },
	},
	chemins = {
		{
			"depart",
			{ 460, 480 },
			"pont",
			{ 360, 960 },
			"moulin",
			{ -60, 760 },
			"sanctuaire",
			{ -380, 380 },
			"source",
			{ -660, 20 },
			"pagode",
			{ -480, -500 },
			"cimetiere",
			{ 0, -780 },
			"col",
		},
		{ "col", { 460, -700 }, "camp", { 780, -180 }, "torii", { 580, 180 }, "depart" },
	},

	reliques = 30,
	monture = "cheval",
	robe = { 106, 66, 46 },
	monnaie = { nom = "Éclats", nomEn = "Shards", icone = "💠" },
	style = {
		murs = { { 232, 222, 202 }, { 222, 208, 184 } },
		mur = { 232, 222, 202 },
		murM = "Plaster",
		bois = { 74, 52, 42 },
		toit = { 92, 90, 96 },
		toitM = "ClayRoofTiles",
		pierre = { 128, 126, 120 },
		pierreM = "Cobblestone",
		accent = { 184, 46, 34 },
		lumiere = { 255, 186, 100 },
	},
	couleurs = {
		Cobblestone = { 132, 126, 116 },
		LeafyGrass = { 158, 84, 42 },
		Sandstone = { 218, 158, 52 },
		Mud = { 52, 72, 52 },
		Grass = { 134, 122, 62 },
		Ground = { 122, 86, 56 },
		Rock = { 112, 108, 104 },
		Slate = { 92, 92, 94 },
		Snow = { 238, 240, 244 },
		Pavement = { 132, 126, 116 },
		Limestone = { 148, 142, 134 },
	},
	eau = { couleur = { 36, 74, 82 }, transparence = 0.4, reflet = 0.85, vague = 0.04, vitesse = 4 },
	lumiere = {
		heure = 7.9,
		belle = 7.9,
		latitude = 30,
		luminosite = 2.7,
		ambiance = { 66, 58, 56 },
		exterieur = { 128, 118, 114 },
		atmosphere = {
			densite = 0.36,
			decalage = 0.08,
			couleur = { 232, 214, 196 },
			declin = { 196, 150, 122 },
			eblouissement = 0.5,
			brume = 2.1,
		},
		nuages = { couverture = 0.46, densite = 0.45, couleur = { 255, 240, 226 } },
		etalonnage = { contraste = 0.08, saturation = 0.06, teinte = { 255, 248, 238 } },
	},
}
