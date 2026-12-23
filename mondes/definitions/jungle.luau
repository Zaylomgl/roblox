--[[ Baie tropicale : pitons couverts de jungle, lagon turquoise, temples oubliés. ]]

return {
	nom = "jungle",
	titre = "Lost Jungle Lagoon",
	emoji = "🌴",
	mode = "exploration",
	graine = 118,
	taille = 4096,
	mer = 0,
	tyroliennes = 3,
	thermiques = 8,
	grottes = 4,
	arches = 1,
	sousSol = "Limestone",
	solChemin = "Ground",

	bloc = "Limestone",
	forme = function(x, z, N)
		local tx, tz = N.tordre(x, z, 600, 160)
		local r = math.sqrt(tx * tx + tz * tz)
		local ile = 1 - N.lisse(900, 1750, r)
		local terre = N.collines(tx, tz, 900, 4, 1) + ile * 1.15 - 0.62
		local lagon = math.sqrt((x + 120) ^ 2 + (z - 420) ^ 2)
		terre -= 0.85 * (1 - N.lisse(180, 430, lagon + 60 * N.bruit(x, z, 160, 2)))
		local h = -34 + N.lisse(-0.5, 0.12, terre) * 42 + N.lisse(0.1, 0.9, terre) * 60
		-- pitons karstiques : flancs presque verticaux, sommets ronds
		local k = N.collines(tx, tz, 270, 3, 5)
		local piton = N.lisse(0.3, 0.46, k) * (0.55 + 0.45 * N.lisse(0.4, 0.9, k))
		local haut = 210 + 120 * N.bruit(x, z, 500, 6)
		-- vires : la paroi recule par paliers, où la forêt s'accroche
		local mont = piton * haut
		local decale = N.bruit(x, z, 230, 52) * 40 + N.bruit(x, z, 40, 53) * 8
		mont += (N.marches(mont + decale, 44, 0.68) - decale - mont) * 0.62 * N.lisse(8, 40, mont)
		mont += (N.cretes(tx, tz, 70, 3, 54) - 0.5) * 24 * N.lisse(20, 70, mont) -- cannelures du calcaire
		return h + mont + N.collines(x, z, 80, 3, 7) * 5 * N.lisse(-4, 12, h)
	end,

	matiere = function(x, z, h, pente, N)
		local v = N.bruit(x, z, 30, 7) + 0.5 * N.bruit(x, z, 11, 8)
		if h < 8 + v * 2.5 and pente < 0.7 then
			return "Sand"
		end
		if pente > 2.1 + v * 0.9 then
			return N.roche(x, z, h, "Limestone", "Slate", "Rock")
		elseif pente > 1 then
			return if v > 0.2 then "Limestone" else "LeafyGrass"
		end
		return if v > 0.35 then "LeafyGrass" elseif v < -0.62 then "Mud" else "Grass"
	end,

	mailleArbres = 28,
	nature = {
		flore = {
			{ "bananier", { LeafyGrass = 0.03, Grass = 0.009 } },
			{ "mousse", { Limestone = 0.04, Slate = 0.05, LeafyGrass = 0.015 } },
		},
		nenuphars = true, -- dans les étangs seulement
		rivage = "Sand",
		champignons = { 230, 150, 60 },
		herbe = {
			couleurs = { { 82, 112, 46 }, { 66, 96, 40 }, { 106, 128, 56 } },
			fleurs = { { 226, 80, 90 }, { 240, 190, 70 }, { 236, 226, 236 } },
			hauteur = 2.2,
		},
		fougere = { { 72, 116, 44 }, { 58, 98, 40 }, { 98, 134, 54 } },
		roche = { couleur = { 104, 106, 98 }, lichen = { 78, 104, 54 }, force = 1 },
		sols = {
			Grass = {
				{ "touffe", 0.45 },
				{ "fougere", 0.14 },
				{ "fleurs", 0.09 },
				{ "buisson", 0.02 },
				{ "rocher", 0.012 },
			},
			LeafyGrass = {
				{ "fougere", 0.36 },
				{ "buisson", 0.07 },
				{ "touffe", 0.16 },
				{ "souche", 0.006 },
				{ "rocher", 0.02 },
			},
			Mud = { { "fougere", 0.25 }, { "touffe", 0.1 }, { "rocher", 0.03 } },
			Ground = { { "touffe", 0.12 }, { "fougere", 0.06 }, { "rocher", 0.03, 0 } },
			Limestone = { { "rocher", 0.03 }, { "fougere", 0.05 } },
			Slate = { { "rocher", 0.05 }, { "fougere", 0.06 } },
			Rock = { { "rocher", 0.06 }, { "fougere", 0.05 } },
		},
	},
	especes = {
		bambou = {
			essence = "bambou",
			port = "boule",
			hauteur = { 26, 42 },
			rayon = { 6, 9 },
			matiere = "LeafyGrass",
			couleurTronc = { 138, 162, 82 },
		},
		geant = {
			essence = "jungle",
			port = "boule",
			hauteur = { 38, 66 },
			rayon = { 14, 23 },
			matiere = "LeafyGrass",
			couleurTronc = { 104, 84, 66 },
		},
		palmier = {
			essence = "palmier",
			port = "pieces",
			modele = "palmier",
			hauteur = { 24, 40 },
			rayon = { 10, 13 },
			couleurTronc = { 126, 104, 80 },
		},
	},
	foret = function(x, z, h, pente, N)
		if h < 13 then
			return if h > 4 and pente < 0.5 then 0.42 else 0, "palmier"
		elseif pente > 1.4 then
			return 0.25, "geant"
		end
		if h < 150 and pente < 0.75 and N.bruit(x, z, 130, 31) > 0.3 then
			return 0.75, "bambou"
		end
		return 0.35 + 0.6 * N.lisse(-0.4, 0.2, N.collines(x, z, 260, 3, 13)), "geant"
	end,

	volumes = function(R)
		local sol = R.hauteur
		return {
			{
				genre = "arche",
				x = -470,
				y = -14,
				z = 640,
				rx = 44,
				ry = 62,
				r2 = 19,
				cap = 0.7,
				rugueux = 7,
				grain = 20,
				matiere = "Limestone",
			},
			{
				genre = "ellipsoide",
				x = -470 + 34,
				y = 52,
				z = 640 + 28,
				rx = 26,
				ry = 13,
				rugueux = 6,
				matiere = "LeafyGrass",
			},
			{
				genre = "cone",
				x = 60,
				y = -40,
				z = 560,
				rx = 40,
				r2 = 26,
				ry = 132,
				courbe = 0.5,
				rugueux = 8,
				grain = 22,
				matiere = "Limestone",
			},
			{ genre = "ellipsoide", x = 60, y = 92, z = 560, rx = 34, ry = 17, rugueux = 7, matiere = "LeafyGrass" },
			{
				genre = "cone",
				x = -210,
				y = -40,
				z = 260,
				rx = 27,
				r2 = 19,
				ry = 104,
				courbe = 0.5,
				rugueux = 7,
				grain = 18,
				matiere = "Limestone",
			},
			{ genre = "ellipsoide", x = -210, y = 64, z = 260, rx = 26, ry = 14, rugueux = 6, matiere = "LeafyGrass" },
			{
				genre = "cone",
				x = -30,
				y = -40,
				z = 330,
				rx = 18,
				r2 = 12,
				ry = 80,
				courbe = 0.5,
				rugueux = 6,
				grain = 16,
				matiere = "Limestone",
			},
			{ genre = "ellipsoide", x = -30, y = 40, z = 330, rx = 18, ry = 10, rugueux = 5, matiere = "LeafyGrass" },
			{
				genre = "arche",
				x = 620,
				y = sol(620, 40) - 8,
				z = 40,
				rx = 40,
				ry = 60,
				r2 = 15,
				cap = 2.2,
				rugueux = 7,
				grain = 20,
				matiere = "Limestone",
			},
		}
	end,

	photos = {
		{ photo = { 1076, 60, -410, 950, 10, -560, 58 } },
		{ photo = { 638, 17, -295, 605, 10, -205, 58 } },
		{ photo = { -307, 7, 872, -421, 15, 938, 56 } },
		{ photo = { -1019, 95, -103, -820, 10, -340, 58 } },
	},
	vues = {
		{ de = { -560, 170, 1010 }, vers = { 60, 40, 200 } },
		{ lieu = "depart", recul = 84, haut = 34, cap = 150 },
	},
	cascades = 6,
	bateaux = 3, -- barques de pêche au mouillage
	lieux = {
		{
			cle = "depart",
			nom = "Village de la plage",
			nomEn = "Beach Village",
			x = 330,
			z = 620,
			r = 74,
			y = 8,
			genre = "village",
			sol = "Sand",
		},
		{
			cle = "temple",
			nom = "Temple du jaguar",
			nomEn = "Jaguar Temple",
			x = 560,
			z = -160,
			r = 62,
			genre = "temple",
		},
		{
			cle = "arche",
			fixe = true,
			nom = "Arche des singes",
			nomEn = "Monkey Arch",
			x = 700,
			z = 180,
			r = 28,
			genre = "belvedere",
		},
		{
			cle = "camp",
			nom = "Camp des explorateurs",
			nomEn = "Explorers' Camp",
			x = 260,
			z = -620,
			r = 38,
			genre = "camp",
		},
		{
			cle = "autel",
			nom = "Autel de la pluie",
			nomEn = "Rain Altar",
			x = -260,
			z = -700,
			r = 40,
			genre = "pierres",
		},
		{ cle = "cite", nom = "Cité engloutie", nomEn = "Sunken City", x = -640, z = -340, r = 50, genre = "ruines" },
		{ cle = "nid", nom = "Nid d'aigle", nomEn = "Eagle's Nest", x = -760, z = 90, r = 30, genre = "belvedere" },
		{ cle = "crique", nom = "Crique du pirate", nomEn = "Pirate Cove", x = -640, z = 470, r = 36, genre = "epave" },
		{ cle = "phare", nom = "Vieux phare", nomEn = "Old Lighthouse", x = -330, z = 960, r = 34, genre = "phare" },
		{
			cle = "jardin",
			nom = "Jardin des orchidées",
			nomEn = "Orchid Garden",
			x = 860,
			z = -560,
			r = 36,
			genre = "camp",
		},
	},
	chemins = {
		{
			"depart",
			{ 560, 420 },
			"arche",
			{ 720, 0 },
			"temple",
			{ 800, -330 },
			"jardin",
			{ 560, -680 },
			"camp",
			{ 0, -720 },
			"autel",
		},
		{
			"autel",
			{ -480, -560 },
			"cite",
			{ -760, -140 },
			"nid",
			{ -790, 300 },
			"crique",
			{ -560, 780 },
			"phare",
			{ 40, 860 },
			"depart",
		},
	},

	reliques = 30,
	monture = "cheval",
	robe = { 74, 60, 50 },
	monnaie = { nom = "Éclats", nomEn = "Shards", icone = "💠" },
	style = {
		murs = { { 196, 168, 122 }, { 176, 146, 104 } },
		mur = { 196, 168, 122 },
		murM = "WoodPlanks",
		bois = { 112, 84, 58 },
		toit = { 158, 130, 80 },
		toitM = "Grass",
		pierre = { 146, 146, 128 },
		pierreM = "Cobblestone",
		accent = { 206, 98, 50 },
		lumiere = { 255, 206, 120 },
	},
	couleurs = {
		Cobblestone = { 150, 140, 120 },
		Grass = { 83, 101, 61 },
		LeafyGrass = { 61, 80, 48 },
		Limestone = { 170, 164, 148 },
		Slate = { 112, 116, 108 },
		Sand = { 166, 148, 114 },
		Mud = { 88, 68, 50 },
		Ground = { 122, 98, 70 },
		Rock = { 128, 126, 116 },
	},
	eau = { couleur = { 24, 146, 150 }, transparence = 0.75, reflet = 0.35, vague = 0.1, vitesse = 9 },
	lumiere = {
		heure = 9.8,
		belle = 9.8,
		latitude = 12,
		luminosite = 3,
		ambiance = { 58, 70, 66 },
		exterieur = { 124, 140, 138 },
		atmosphere = {
			densite = 0.34,
			decalage = 0.1,
			couleur = { 206, 226, 226 },
			declin = { 132, 176, 186 },
			eblouissement = 0.3,
			brume = 1.7,
		},
		nuages = { couverture = 0.52, densite = 0.5, couleur = { 255, 255, 255 } },
		etalonnage = { contraste = 0.08, saturation = 0.08, teinte = { 255, 252, 244 } },
	},
}
