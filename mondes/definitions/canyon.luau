--[[ Canyon rouge au coucher du soleil : plateaux en gradins, arches géantes, oasis turquoise. ]]

local RIVIERE = {
	{ -2300, 700 },
	{ -1500, 420 },
	{ -900, 700 },
	{ -260, 260 },
	{ 240, 420 },
	{ 700, -120 },
	{ 1250, -260 },
	{ 1700, -820 },
	{ 2300, -900 },
}
local AFFLUENT = { { 240, 420 }, { 120, -300 }, { -300, -900 }, { -160, -1500 } }

return {
	nom = "canyon",
	titre = "Red Canyon Frontier",
	emoji = "🏜️",
	mode = "exploration",
	graine = 77,
	taille = 4096,
	mer = 0,
	tyroliennes = 3,
	thermiques = 8,
	grottes = 4,
	arches = 2,
	sousSol = "Sandstone",
	solChemin = "Sand",

	bloc = "Sandstone",
	ravines = { bas = 90, haut = 200, force = 26, taille = 110 },
	forme = function(x, z, N)
		local tx, tz = N.tordre(x, z, 420, 110)
		tx, tz = N.tordre(tx, tz, 130, 26, 4)
		local d1 = N.versLigne(tx, tz, RIVIERE)
		local d2 = N.versLigne(tx, tz, AFFLUENT) + 40
		local d = math.min(d1, d2)
		local ouverture = 170 + 90 * N.bruit(x, z, 700, 3)
		local plateau = 250 + N.collines(x, z, 900, 3, 1) * 90
		-- plaine de fond avec buttes isolées
		local buttes = N.lisse(0.12, 0.3, N.collines(tx, tz, 430, 3, 5))
		local fond = 16 + N.lisse(60, 520, d) * 46 + N.collines(x, z, 120, 3, 6) * 9
		local mur = N.lisse(ouverture + 330, ouverture + 760, d)
		local h = fond + (plateau - fond) * math.max(mur, buttes * N.lisse(150, 330, d) * 0.86)
		-- les bancs durs font corniche, les tendres s'éboulent en talus ; hauteurs jamais égales
		local decale = N.bruit(x, z, 520, 52) * 34
		h = (N.gradins(h + decale, 50) - decale) * 0.88 + h * 0.12 + N.collines(x, z, 60, 3, 8) * 5
		return h + (-16 - h) * (1 - N.lisse(26, 62, d))
	end,

	matiere = function(x, z, h, pente, N)
		local v = N.bruit(x, z, 34, 7) + 0.5 * N.bruit(x, z, 12, 8)
		local strate = math.sin(h * 0.21 + N.bruit(x, z, 160, 10) * 2)
		if h < 2 then
			return "Sand"
		elseif h < 11 + v * 5 and pente < 0.7 then
			return if v > -0.1 then "Grass" else "LeafyGrass"
		end
		if pente > 0.85 + v * 0.15 then
			-- vernis du désert : coulures sombres qui descendent des corniches
			if N.bruit(x, z, 11, 53) > 0.34 and N.bruit(x, z, 90, 54) > -0.1 then
				return "Rock"
			end
			return if strate > 0.35 then "Limestone" elseif strate < -0.55 then "Rock" else "Sandstone"
		elseif pente > 0.45 then
			return if v > 0.1 then "Ground" else "Sandstone"
		end
		return if v > 0.5 then "Ground" else "Sand"
	end,

	mailleArbres = 34,
	nature = {
		flore = {
			{ "agave", { Sand = 0.008, Grass = 0.012 } },
			{ "aloes", { Sand = 0.006, LeafyGrass = 0.014 } },
		},
		champignons = false,
		herbe = {
			couleurs = { { 148, 140, 82 }, { 124, 124, 70 }, { 176, 160, 102 } },
			fleurs = { { 226, 190, 80 }, { 206, 110, 70 }, { 236, 226, 206 } },
			epis = { 196, 168, 104 },
		},
		roche = { genre = "strates", couleur = { 176, 96, 66 }, lichen = { 208, 146, 108 }, relief = 1.7 },
		sols = {
			Grass = { { "touffe", 0.5 }, { "fleurs", 0.08 }, { "buisson", 0.02 }, { "rocher", 0.012 } },
			LeafyGrass = { { "touffe", 0.4 }, { "buisson", 0.04 }, { "souche", 0.004 }, { "rocher", 0.015 } },
			Sand = { { "touffe", 0.035 }, { "buisson", 0.006 }, { "rocher", 0.03 } },
			Sandstone = { { "rocher", 0.06, 1.2 }, { "touffe", 0.02 } },
			Ground = { { "touffe", 0.07 }, { "buisson", 0.01 }, { "rocher", 0.05, 0 } },
			Limestone = { { "rocher", 0.04 } },
			Rock = { { "rocher", 0.06, 1.3 } },
		},
	},
	especes = {
		mort = {
			essence = "mort",
			nature = { ecorce = { couleur = { 150, 124, 102 } } },
			port = "boule",
			hauteur = { 16, 28 },
			rayon = { 6, 10 },
			matiere = "Ground",
			couleurTronc = { 150, 124, 102 },
		},
		peuplier = {
			essence = "erable",
			nature = {
				feuillage = { forme = "dent", couleurs = { { 126, 138, 62 }, { 104, 120, 54 }, { 158, 158, 76 } } },
				ecorce = { couleur = { 148, 134, 118 } },
			},
			port = "boule",
			hauteur = { 24, 40 },
			rayon = { 9, 14 },
			matiere = "LeafyGrass",
			couleurTronc = { 122, 104, 84 },
		},
		cactus = { essence = "cactus", port = "pieces", modele = "cactus", hauteur = { 10, 20 }, rayon = { 3, 4 } },
		palmier = {
			essence = "palmier",
			port = "pieces",
			modele = "palmier",
			hauteur = { 22, 36 },
			rayon = { 9, 12 },
			couleurTronc = { 128, 100, 74 },
		},
	},
	foret = function(x, z, h, pente, N)
		if pente > 0.5 then
			return 0
		elseif h < 15 then
			return 0.62, if N.bruit(x, z, 90, 14) > 0.12 then "palmier" else "peuplier"
		end
		return if h < 90 then 0.13 else 0.05, if N.hasard(x, z, 9) < 0.14 then "mort" else "cactus"
	end,

	volumes = function(R)
		local function sol(x, z)
			return R.hauteur(x, z)
		end
		return {
			{
				genre = "arche",
				x = 300,
				y = sol(300, 60) - 6,
				z = 60,
				rx = 66,
				ry = 92,
				r2 = 17,
				cap = 0.5,
				rugueux = 7,
				grain = 26,
				matiere = "Sandstone",
			},
			{
				genre = "arche",
				x = -620,
				y = sol(-620, 330) - 6,
				z = 330,
				rx = 46,
				ry = 58,
				r2 = 13,
				cap = 1.4,
				rugueux = 6,
				grain = 22,
				matiere = "Sandstone",
			},
			{
				genre = "arche",
				x = 980,
				y = sol(980, -560) - 6,
				z = -560,
				rx = 84,
				ry = 76,
				r2 = 20,
				cap = 2.4,
				rugueux = 8,
				grain = 28,
				matiere = "Sandstone",
			},
			{
				genre = "cone",
				x = 560,
				y = sol(560, 560) - 8,
				z = 560,
				rx = 30,
				r2 = 15,
				ry = 168,
				courbe = 0.6,
				rugueux = 8,
				grain = 24,
				matiere = "Sandstone",
			},
			{
				genre = "cone",
				x = 690,
				y = sol(690, 640) - 8,
				z = 640,
				rx = 22,
				r2 = 9,
				ry = 120,
				courbe = 0.6,
				rugueux = 7,
				grain = 20,
				matiere = "Sandstone",
			},
			{
				genre = "cone",
				x = -1080,
				y = sol(-1080, 260) - 8,
				z = 260,
				rx = 34,
				r2 = 19,
				ry = 190,
				courbe = 0.5,
				rugueux = 9,
				grain = 26,
				matiere = "Sandstone",
			},
			{
				genre = "ellipsoide",
				x = -1080,
				y = sol(-1080, 260) + 186,
				z = 260,
				rx = 34,
				ry = 14,
				rugueux = 6,
				grain = 20,
				matiere = "Limestone",
			},
		}
	end,

	photos = { { photo = { -520, 7, 660, -590, 45, 900, 60 } }, { photo = { -480, 5, 930, -575, 56, 820, 60 } } },
	vues = { { de = { -300, 230, 900 }, vers = { 420, 60, -60 } } },
	cascades = 2,
	lieux = {
		{
			cle = "depart",
			nom = "Relais de Red Mesa",
			nomEn = "Red Mesa Outpost",
			x = -60,
			z = 60,
			r = 76,
			genre = "village",
			sol = "Ground",
		},
		{
			cle = "arche",
			fixe = true,
			nom = "La Grande Arche",
			nomEn = "The Great Arch",
			x = 400,
			z = 170,
			r = 30,
			genre = "belvedere",
		},
		{ cle = "oasis", nom = "Oasis des palmiers", nomEn = "Palm Oasis", x = -620, z = 640, r = 40, genre = "camp" },
		{
			cle = "aiguilles",
			nom = "Les Aiguilles",
			nomEn = "The Needles",
			x = 700,
			z = 470,
			r = 34,
			genre = "pierres",
		},
		{
			cle = "cite",
			nom = "Cité de la falaise",
			nomEn = "Cliff City",
			x = 1240,
			z = 120,
			r = 52,
			genre = "ruines",
		},
		{
			cle = "pont",
			fixe = true,
			nom = "Porte du désert",
			nomEn = "Desert Gate",
			x = 980,
			z = -560,
			r = 34,
			genre = "belvedere",
		},
		{ cle = "mine", nom = "Mine abandonnée", nomEn = "Ghost Mine", x = 420, z = -900, r = 42, genre = "camp" },
		{ cle = "epave", nom = "Avion tombé", nomEn = "Fallen Plane", x = -640, z = -420, r = 38, genre = "avion" },
		{
			cle = "sentinelle",
			nom = "La Sentinelle",
			nomEn = "The Sentinel",
			x = -1220,
			z = 340,
			r = 34,
			genre = "pierres",
		},
		{ cle = "tour", nom = "Tour de guet", nomEn = "Watchtower", x = -1420, z = 860, r = 32, genre = "phare" },
	},
	chemins = {
		{
			"depart",
			"arche",
			{ 560, 330 },
			"aiguilles",
			{ 960, 420 },
			"cite",
			{ 1330, -90 },
			{ 1240, -430 },
			"pont",
			{ 740, -780 },
			"mine",
		},
		{
			"mine",
			{ 60, -780 },
			{ -330, -620 },
			"epave",
			{ -430, -120 },
			"depart",
			{ -330, 420 },
			"oasis",
			{ -920, 480 },
			"sentinelle",
			{ -1320, 600 },
			"tour",
		},
	},

	reliques = 30,
	monture = "cheval",
	robe = { 142, 86, 56 },
	monnaie = { nom = "Éclats", nomEn = "Shards", icone = "💠" },
	style = {
		murs = { { 206, 154, 112 }, { 190, 132, 94 }, { 222, 178, 136 } },
		mur = { 206, 154, 112 },
		murM = "Plaster",
		bois = { 104, 74, 52 },
		toit = { 144, 92, 66 },
		toitM = "WoodPlanks",
		pierre = { 176, 108, 78 },
		pierreM = "Sandstone",
		accent = { 58, 128, 126 },
		lumiere = { 255, 190, 110 },
	},
	couleurs = {
		Cobblestone = { 168, 132, 108 },
		Sandstone = { 168, 88, 58 },
		Sand = { 198, 146, 104 },
		Limestone = { 206, 150, 116 },
		Rock = { 126, 72, 56 },
		Ground = { 152, 96, 68 },
		Grass = { 118, 128, 66 },
		LeafyGrass = { 104, 122, 60 },
		Mud = { 96, 70, 52 },
	},
	eau = { couleur = { 40, 132, 128 }, transparence = 0.55, reflet = 0.5, vague = 0.05, vitesse = 6 },
	lumiere = {
		heure = 17.1,
		belle = 17.1,
		latitude = 26,
		luminosite = 3,
		ambiance = { 74, 56, 52 },
		exterieur = { 138, 112, 104 },
		atmosphere = {
			densite = 0.28,
			decalage = 0.18,
			couleur = { 236, 190, 156 },
			declin = { 214, 124, 84 },
			eblouissement = 0.6,
			brume = 1.5,
		},
		nuages = { couverture = 0.4, densite = 0.4, couleur = { 255, 226, 206 } },
		etalonnage = { contraste = 0.1, saturation = 0.06, teinte = { 255, 246, 236 } },
	},
}
