--[[ Fjord nordique au lever du jour : murailles de roche, sommets enneigés, eau noire. ]]

local FJORD =
	{ { 260, 2300 }, { 180, 1500 }, { -260, 900 }, { -120, 260 }, { 420, -260 }, { 300, -900 }, { -200, -1320 } }
local BRAS = { { -120, 260 }, { -700, 60 }, { -1250, 260 } }

return {
	nom = "fjord",
	titre = "Fjords Of The North",
	emoji = "🏔️",
	mode = "exploration",
	graine = 41,
	taille = 4096,
	mer = 0,
	tyroliennes = 3,
	bateaux = 5, -- barques de pêche au mouillage
	thermiques = 8,
	moulin = true,
	grottes = 4,
	arches = 2,
	sousSol = "Slate",
	solChemin = "Ground",

	ravines = { bas = 70, haut = 230, force = 96, taille = 230 },
	falaises = { pas = 46, force = 0.7 },
	forme = function(x, z, N)
		local tx, tz = N.tordre(x, z, 520, 90)
		local d1 = N.versLigne(tx, tz, FJORD)
		local d2 = N.versLigne(tx, tz, BRAS)
		local d = math.min(d1, d2 + 50)
		local rive = 190 + 60 * N.bruit(x, z, 300, 3)
		local vallee = N.lisse(rive + 90, rive + 620, d)
		local mont = 60 + N.cretes(tx, tz, 1250, 6) * 600 + N.collines(x, z, 260, 4, 2) * 46
		local pied = 14 + N.collines(x, z, 190, 4, 1) * 16 -- prairies de rive
		local h = pied + (mont - pied) * vallee ^ 1.6
		-- la cuvette du fjord
		return h + (-58 - h) * (1 - N.lisse(rive - 95, rive, d))
	end,

	matiere = function(x, z, h, pente, N, px, pz)
		local v = N.bruit(x, z, 38, 7) + 0.5 * N.bruit(x, z, 13, 8)
		if h < 3.5 + v * 2 then
			return if pente > 0.9 then "Slate" else "Ground"
		end
		if h > 200 and N.neige(x, z, h, pente, px, pz, 285) then
			return "Snow"
		end
		if pente > 0.98 + v * 0.22 then
			return N.roche(x, z, h, "Rock", "Slate", "Limestone")
		elseif pente > 0.7 + v * 0.15 then -- éboulis au pied des parois, terre plus bas
			return if h > 120 or v > 0.1 then "Slate" else "Ground"
		end
		return if h > 235 + v * 50 then "Slate" elseif v > 0.62 then "LeafyGrass" else "Grass"
	end,

	mailleArbres = 21,
	nature = {
		rivage = "Ground",
		hiver = true,
		flore = {
			{ "mousse", { Grass = 0.02, LeafyGrass = 0.03, Rock = 0.04, Slate = 0.03 } },
			{
				"tournesol",
				{ Grass = 0.021 },
				{
					H = 1.7,
					corolle = 0.4,
					nb = 7,
					tige = 0.04,
					feuilles = 1,
					couleur = { 244, 244, 238 },
					seconde = { 250, 226, 150 },
					coeur = { 232, 180, 50 },
				},
			},
		},
	},
	especes = {
		sapin = {
			essence = "epicea",
			port = "cone",
			hauteur = { 22, 68 },
			rayon = { 6, 14 },
			matiere = "LeafyGrass",
			tronc = "Mud",
			couleurTronc = { 74, 58, 46 },
		},
		sapinBlanc = {
			essence = "epicea",
			port = "cone",
			hauteur = { 16, 46 },
			rayon = { 5, 10 },
			matiere = "LeafyGrass",
			neige = true,
			tronc = "Mud",
			couleurTronc = { 70, 58, 50 },
		},
	},
	foret = function(x, z, h, pente, N)
		-- la lisière monte dans les creux abrités et s'arrête plus bas sur les arêtes
		local lisiere = 235 + N.bruit(x, z, 210, 18) * 90
		if h < 7 or h > lisiere or pente > 0.95 then
			return 0
		end
		local bois = N.collines(x, z, 340, 3, 13)
		return N.lisse(-0.15, 0.35, bois + 0.15) * 0.85 * (1 - N.lisse(lisiere - 95, lisiere, h) * 0.9),
			if h > 205 then "sapinBlanc" else "sapin"
	end,

	photos = { { photo = { -157, 6, -1486, 138, 24, -1434, 58 } } },
	vues = { { de = { 420, 210, 1650 }, vers = { -160, 40, 500 } } },
	lieux = {
		{
			cle = "depart",
			nom = "Port de Skarvik",
			nomEn = "Skarvik Harbour",
			x = 470,
			z = 1180,
			r = 78,
			y = 8,
			genre = "village",
			sol = "Cobblestone",
		},
		{
			cle = "eglise",
			nom = "Église en bois debout",
			nomEn = "Stave Church",
			x = 640,
			z = 560,
			r = 44,
			genre = "eglise",
		},
		{ cle = "belvedere", nom = "La Chaire", nomEn = "The Pulpit", x = 760, z = 40, r = 30, genre = "belvedere" },
		{ cle = "camp", nom = "Camp des bouleaux", nomEn = "Birch Camp", x = 800, z = -620, r = 36, genre = "camp" },
		{
			cle = "phare",
			nom = "Phare du bout du fjord",
			nomEn = "World's End Light",
			x = 60,
			z = -1560,
			r = 34,
			genre = "phare",
		},
		{
			cle = "ruines",
			nom = "Halle des anciens rois",
			nomEn = "Hall of the Old Kings",
			x = -620,
			z = -900,
			r = 46,
			genre = "ruines",
		},
		{
			cle = "pierres",
			nom = "Cercle de pierres",
			nomEn = "Standing Stones",
			x = -640,
			z = -330,
			r = 42,
			genre = "pierres",
		},
		{
			cle = "bateau",
			nom = "Épave du drakkar",
			nomEn = "Longship Wreck",
			x = -1330,
			z = 470,
			r = 36,
			genre = "epave",
		},
		{
			cle = "refuge",
			nom = "Refuge des neiges",
			nomEn = "Snow Refuge",
			x = -1060,
			z = 1020,
			r = 34,
			genre = "camp",
		},
		{
			cle = "cascade",
			nom = "Chute du Voile",
			nomEn = "Veil Falls",
			x = -540,
			z = 1290,
			r = 38,
			genre = "belvedere",
		},
	},
	chemins = {
		{
			"depart",
			{ 560, 860 },
			"eglise",
			{ 700, 300 },
			"belvedere",
			{ 830, -300 },
			"camp",
			{ 620, -1150 },
			{ 260, -1520 },
			"phare",
		},
		{
			"phare",
			{ -420, -1400 },
			"ruines",
			{ -720, -620 },
			"pierres",
			{ -760, -140 },
			{ -900, 80 },
			{ -1120, 520 },
			"bateau",
			"refuge",
			"cascade",
		},
	},

	reliques = 30,
	monture = "cheval",
	robe = { 206, 188, 160 },
	monnaie = { nom = "Éclats", nomEn = "Shards", icone = "💠" },
	style = {
		murs = { { 158, 52, 40 }, { 206, 160, 76 }, { 222, 218, 206 }, { 96, 58, 44 } },
		mur = { 158, 52, 40 },
		murM = "WoodPlanks",
		bois = { 86, 64, 50 },
		toit = { 92, 94, 96 },
		toitM = "Slate",
		pierre = { 122, 124, 126 },
		pierreM = "Slate",
		accent = { 172, 48, 40 },
		lumiere = { 255, 196, 116 },
	},
	couleurs = {
		Cobblestone = { 132, 126, 116 },
		Grass = { 92, 108, 62 },
		LeafyGrass = { 48, 70, 48 },
		Ground = { 104, 92, 76 },
		Rock = { 104, 106, 110 },
		Slate = { 82, 86, 94 },
		Limestone = { 146, 142, 136 },
		Snow = { 236, 242, 250 },
		Mud = { 66, 54, 46 },
		Sand = { 150, 144, 130 },
	},
	eau = { couleur = { 28, 62, 74 }, transparence = 0.35, reflet = 0.6, vague = 0.12, vitesse = 8 },
	lumiere = {
		heure = 14,
		belle = 14,
		latitude = 38,
		luminosite = 2.6,
		ambiance = { 52, 58, 72 },
		exterieur = { 112, 122, 142 },
		atmosphere = {
			densite = 0.29,
			decalage = 0.12,
			couleur = { 196, 210, 228 },
			declin = { 122, 142, 172 },
			eblouissement = 0.35,
			brume = 1.6,
		},
		nuages = { couverture = 0.45, densite = 0.55, couleur = { 236, 238, 246 } },
		etalonnage = { contraste = 0.1, saturation = -0.04, teinte = { 255, 250, 242 } },
	},
}
