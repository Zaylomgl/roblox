--[[ « Pêche dans l'archipel » : cinq îles, cinq eaux, vingt-cinq poissons à découvrir. ]]

-- { x, z, rayon, hauteur }
local ILES = {
	{ 0, 520, 330, 26 },
	{ 640, 120, 250, 34 },
	{ 420, -640, 260, 60 },
	{ -420, -520, 270, 90 },
	{ -680, 160, 240, 120 },
}

return {
	nom = "peche",
	titre = "Lagoon Fishing Tales",
	emoji = "🎣",
	mode = "peche",
	graine = 91,
	taille = 2560,
	mer = 0,
	tyroliennes = 0,
	moulin = true,
	grottes = 1,
	arches = 0,
	sousSol = "Limestone",
	solChemin = "Sand",

	ravines = { bas = 46, haut = 110, force = 24, taille = 110 },
	falaises = { pas = 26, force = 0.55 },
	bloc = "Limestone",
	forme = function(x, z, N)
		local tx, tz = N.tordre(x, z, 260, 80)
		tx, tz = N.tordre(tx, tz, 90, 16, 4)
		local h = -46 + N.collines(x, z, 300, 3, 1) * 12
		for k, i in ILES do
			local d = math.sqrt((tx - i[1]) ^ 2 + (tz - i[2]) ^ 2) / i[3]
			local ile = 1 - N.lisse(0.35, 1.15, d)
			local haut = i[4] * (0.35 + 0.65 * N.lisse(-0.2, 0.5, N.collines(x, z, 150, 4, 5 + k)))
			h = math.max(h, -46 + ile * 58 + N.lisse(0.72, 0.1, d) * haut * 1.1)
		end
		return h
	end,

	matiere = function(x, z, h, pente, N)
		local v = N.bruit(x, z, 28, 7) + 0.5 * N.bruit(x, z, 10, 8)
		if h < 9 + v * 3 and pente < 0.8 then
			return if z < -300 and x < 0 then "Asphalt" else "Sand"
		end
		if x < 0 and z < -100 then -- île noire
			return if pente > 0.9 then "Basalt" elseif v > 0.2 then "Ground" else "Grass"
		elseif x < -350 and z >= -100 then -- île blanche
			return if pente > 1.1 then "Slate" elseif v > 0.55 then "Glacier" else "Snow"
		end
		if pente > 1 + v * 0.2 then
			return "Limestone"
		end
		return if v > 0.35 then "LeafyGrass" else "Grass"
	end,

	mailleArbres = 27,
	nature = {
		rivage = "Sand",
		hiver = true, -- île de neige
		flore = {
			{ "bananier", { Sand = 0.006 } },
			{ "tulipe", { Grass = 0.045 }, { couleur = { 250, 120, 84 } } },
		},
	},
	especes = {
		palmier = {
			essence = "palmier",
			port = "pieces",
			modele = "palmier",
			hauteur = { 22, 38 },
			rayon = { 10, 13 },
			couleurTronc = { 134, 108, 80 },
		},
		feuillu = {
			essence = "erable",
			port = "boule",
			hauteur = { 26, 44 },
			rayon = { 11, 16 },
			matiere = "LeafyGrass",
			couleurTronc = { 98, 78, 60 },
		},
		sapin = {
			essence = "epicea",
			port = "cone",
			hauteur = { 28, 46 },
			rayon = { 8, 11 },
			matiere = "Mud",
			neige = true,
			couleurTronc = { 82, 64, 52 },
		},
	},
	foret = function(x, z, h, pente, N)
		if pente > 0.8 or h < 4 then
			return 0
		elseif x < -350 and z > -100 then
			return if h > 12 then 0.5 else 0, "sapin"
		elseif h < 13 then
			return 0.4, "palmier"
		end
		return 0.2 + 0.6 * N.lisse(-0.2, 0.3, N.collines(x, z, 130, 3, 13)), "feuillu"
	end,

	photos = {
		{ photo = { -62, 60, 786, 20, 10, 560, 58 } },
		{ photo = { 484, 7, -565, 430, 15, -610, 56 } },
		{ photo = { 614, 17, 69, 640, 10, 140, 58 } },
	},
	vues = { { de = { 330, 170, 960 }, vers = { 20, 10, 330 } } },
	lieux = {
		{
			cle = "depart",
			nom = "Port Corail",
			nomEn = "Coral Port",
			x = 20,
			z = 560,
			r = 80,
			y = 10,
			genre = "port",
			rang = 1,
			sol = "Sand",
		},
		{
			cle = "recif",
			nom = "Récif turquoise",
			nomEn = "Turquoise Reef",
			x = 640,
			z = 140,
			r = 42,
			y = 10,
			genre = "ponton",
			rang = 2,
		},
		{
			cle = "mangrove",
			nom = "Anse aux tortues",
			nomEn = "Turtle Cove",
			x = 430,
			z = -610,
			r = 42,
			y = 10,
			genre = "ponton",
			rang = 3,
		},
		{
			cle = "abysse",
			nom = "Fosse noire",
			nomEn = "Black Abyss",
			x = -400,
			z = -500,
			r = 42,
			y = 10,
			genre = "ponton",
			rang = 5,
		},
		{
			cle = "glace",
			nom = "Baie gelée",
			nomEn = "Frozen Bay",
			x = -660,
			z = 170,
			r = 42,
			y = 10,
			genre = "ponton",
			rang = 4,
		},
	},
	largeurChemin = 8,
	chemins = {
		{
			"depart",
			{ 340, 420 },
			"recif",
			{ 640, -220 },
			"mangrove",
			{ 20, -620 },
			"abysse",
			{ -620, -180 },
			"glace",
			{ -380, 440 },
			"depart",
		},
	},

	jeu = {
		raretes = {
			{ nom = "Commun", nomEn = "Common", chance = 60, fois = 1, couleur = { 200, 214, 220 } },
			{ nom = "Peu commun", nomEn = "Uncommon", chance = 26, fois = 2.5, couleur = { 120, 220, 140 } },
			{ nom = "Rare", nomEn = "Rare", chance = 10, fois = 7, couleur = { 100, 170, 255 } },
			{ nom = "Épique", nomEn = "Epic", chance = 3.4, fois = 22, couleur = { 200, 130, 255 } },
			{ nom = "Légendaire", nomEn = "Legendary", chance = 0.6, fois = 120, couleur = { 255, 200, 80 } },
		},
		-- Une ligne par eau, du commun au légendaire ; `valeur` = prix du poisson commun.
		eaux = {
			{
				valeur = 5,
				poissons = {
					{ "Sardine", "Sardine" },
					{ "Poisson-clown", "Clownfish" },
					{ "Rouget", "Red Mullet" },
					{ "Espadon bleu", "Blue Swordfish" },
					{ "Roi Corail", "Coral King" },
				},
			},
			{
				valeur = 16,
				poissons = {
					{ "Demoiselle", "Damselfish" },
					{ "Poisson-ange", "Angelfish" },
					{ "Raie", "Stingray" },
					{ "Mérou géant", "Giant Grouper" },
					{ "Dragon des mers", "Sea Dragon" },
				},
			},
			{
				valeur = 48,
				poissons = {
					{ "Mulet", "Mullet" },
					{ "Crabe de palétuvier", "Mangrove Crab" },
					{ "Barracuda", "Barracuda" },
					{ "Tortue de jade", "Jade Turtle" },
					{ "Serpent d'émeraude", "Emerald Serpent" },
				},
			},
			{
				valeur = 150,
				poissons = {
					{ "Capelan", "Capelin" },
					{ "Morue polaire", "Polar Cod" },
					{ "Flétan", "Halibut" },
					{ "Narval", "Narwhal" },
					{ "Baleine de cristal", "Crystal Whale" },
				},
			},
			{
				valeur = 480,
				poissons = {
					{ "Poisson-lanterne", "Lanternfish" },
					{ "Baudroie", "Anglerfish" },
					{ "Requin lutin", "Goblin Shark" },
					{ "Calmar géant", "Giant Squid" },
					{ "Léviathan", "Leviathan" },
				},
			},
		},
		-- Canne nécessaire (niveau) pour pêcher dans chaque eau.
		canne = { 0, 2, 4, 6, 8 },
	},
	monnaie = { nom = "Perles", nomEn = "Pearls", icone = "🐚" },
	style = {
		murs = { { 236, 226, 206 }, { 196, 220, 222 }, { 244, 206, 180 } },
		mur = { 236, 226, 206 },
		murM = "WoodPlanks",
		bois = { 142, 112, 84 },
		toit = { 176, 142, 92 },
		toitM = "Grass",
		pierre = { 186, 178, 160 },
		pierreM = "Limestone",
		accent = { 226, 104, 78 },
		lumiere = { 255, 206, 130 },
	},
	couleurs = {
		Cobblestone = { 168, 156, 138 },
		Grass = { 107, 128, 81 },
		LeafyGrass = { 80, 103, 64 },
		Sand = { 176, 158, 122 },
		Limestone = { 188, 178, 156 },
		Asphalt = { 62, 58, 62 },
		Basalt = { 60, 56, 62 },
		Snow = { 238, 244, 252 },
		Glacier = { 146, 202, 232 },
		Slate = { 112, 118, 130 },
		Mud = { 58, 86, 74 },
		Ground = { 96, 82, 66 },
	},
	eau = { couleur = { 18, 150, 168 }, transparence = 0.78, reflet = 0.4, vague = 0.12, vitesse = 9 },
	lumiere = {
		heure = 10.2,
		latitude = 16,
		luminosite = 3.1,
		ambiance = { 68, 76, 80 },
		exterieur = { 134, 146, 150 },
		atmosphere = {
			densite = 0.27,
			decalage = 0.1,
			couleur = { 210, 230, 240 },
			declin = { 140, 186, 206 },
			eblouissement = 0.3,
			brume = 1.2,
		},
		nuages = { couverture = 0.44, densite = 0.42, couleur = { 255, 255, 255 } },
		etalonnage = { contraste = 0.09, saturation = 0.12, teinte = { 255, 253, 246 } },
	},
}
