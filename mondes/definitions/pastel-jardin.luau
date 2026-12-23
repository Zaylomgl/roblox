--[[ Pastel Garden Dreams : monde écrit par la fabrique (mondes/fabrique/), et libre d'être retouché.
	Le refaire : lune run mondes/fabriquer --paysage=pastel --mode=jardin --relief=clairiere --graine=318031 --nom=pastel-jardin --titre="Pastel Garden Dreams"
]]

return {
	nom = "pastel-jardin",
	titre = "Pastel Garden Dreams",
	titres = { "#ffffff", "#ff8fd0" },
	emoji = "🍭",
	mode = "jardin",
	fabrique = { numero = 8, paysage = "pastel", relief = "clairiere", version = 2 },
	graine = 318031,
	taille = 2048,
	mer = 0,
	tyroliennes = 1,
	grottes = 0,
	arches = 1,
	aurore = true,
	sousSol = "Rock",
	solChemin = "Sandstone",
	ravines = { taille = 180, bas = 60, force = 38, haut = 160 },
	falaises = { force = 0.55, pas = 32 },
	forme = function(x, z, N)
		local tx, tz = N.tordre(x, z, 360, 80)
		local d = math.sqrt(x * x + z * z)
		local h = 26 + N.collines(tx, tz, 260, 5, 1) * 28
		h += N.cretes(tx, tz, 420, 4, 2) * 38 * N.lisse(160, 420, d)
		h += N.lisse(780, 1000, d) * (70 + 140 * N.cretes(x, z, 300, 4, 5))
		h = math.max(h, 7)
		local lac = math.sqrt((tx - -480) ^ 2 + ((tz - -140) * 1.15) ^ 2) + 40 * N.collines(x, z, 180, 2, 6)
		return h + (-18 - h) * (1 - N.lisse(120, 120 + 120, lac))
	end,
	matiere = function(x, z, h, pente, N, px, pz)
		local v = N.bruit(x, z, 32, 7) + 0.5 * N.bruit(x, z, 12, 8)
		if h < 5 + v * 2 then
			return "Sand"
		end
		if h > 215 and N.neige(x, z, h, pente, px, pz, 300) then
			return "Snow"
		end
		if pente > 1 + v * 0.2 then
			return N.roche(x, z, h, "Rock", "Slate", "Limestone")
		elseif pente > 0.72 + v * 0.12 then
			return if h > 130 then "Slate" else "Slate"
		elseif h > 270 + v * 40 then
			return "Slate"
		end
		return if v > 0.42 then "LeafyGrass" elseif v < -0.7 then "Mud" else "Grass"
	end,
	mailleArbres = 27,
	nature = {
		champignons = { 236, 110, 170 },
		flore = {
			{ "tulipe", { Grass = 0.04 }, { couleur = { 255, 128, 186 } } },
			{
				"tulipe",
				{ Grass = 0.034, LeafyGrass = 0.034 },
				{ couleur = { 255, 206, 96 }, seconde = { 255, 150, 110 } },
			},
			{
				"tournesol",
				{ LeafyGrass = 0.03 },
				{ coeur = { 255, 220, 120 }, couleur = { 178, 150, 250 }, seconde = { 250, 180, 230 } },
			},
		},
		fougere = { { 176, 150, 232 }, { 154, 130, 216 }, { 200, 178, 244 } },
		herbe = {
			couleurs = { { 112, 188, 150 }, { 94, 170, 138 }, { 146, 208, 168 } },
			fleurs = { { 255, 176, 216 }, { 255, 236, 160 }, { 178, 156, 246 } },
		},
		nenuphars = true,
		roche = { couleur = { 184, 168, 214 }, force = 0.5, lichen = { 214, 226, 216 } },
	},
	especes = {
		barbapapa = {
			matiere = "Ground",
			nature = {
				ecorce = { couleur = { 206, 176, 196 } },
				feuillage = {
					forme = "dent",
					couleurs = { { 246, 164, 206 }, { 236, 142, 194 }, { 252, 194, 222 } },
					large = 0.5,
					long = 0.13,
					nombre = 280,
					tige = { 176, 136, 160 },
				},
			},
			couleurTronc = { 200, 168, 190 },
			essence = "erable",
			hauteur = { 24, 40 },
			port = "boule",
			rayon = { 11, 17 },
		},
		lilas = {
			matiere = "Mud",
			nature = { feuillage = { couleurs = { { 182, 152, 236 }, { 162, 132, 220 }, { 204, 180, 246 } } } },
			couleurTronc = { 236, 226, 240 },
			essence = "bouleau",
			hauteur = { 26, 42 },
			port = "boule",
			rayon = { 8, 12 },
			tronc = "Limestone",
		},
		palmier = {
			nature = { feuillage = { couleurs = { { 120, 214, 180 }, { 98, 196, 166 }, { 156, 230, 200 } } } },
			couleurTronc = { 226, 190, 200 },
			essence = "palmier",
			hauteur = { 22, 36 },
			modele = "palmier",
			port = "pieces",
			rayon = { 10, 13 },
		},
		sapinMenthe = {
			matiere = "Grass",
			nature = { feuillage = { couleurs = { { 136, 206, 176 }, { 116, 188, 162 }, { 164, 222, 196 } } } },
			couleurTronc = { 186, 160, 180 },
			essence = "epicea",
			hauteur = { 32, 56 },
			port = "cone",
			rayon = { 8, 12 },
		},
		turquoise = {
			matiere = "Grass",
			nature = {
				ecorce = { couleur = { 206, 190, 206 } },
				feuillage = { couleurs = { { 98, 206, 198 }, { 78, 186, 186 }, { 134, 224, 212 } } },
			},
			couleurTronc = { 196, 178, 198 },
			essence = "erable",
			hauteur = { 26, 44 },
			port = "boule",
			rayon = { 11, 17 },
		},
	},
	foret = function(x, z, h, pente, N)
		local lisiere = 262 + N.bruit(x, z, 210, 18) * 90
		if h < 5 or pente > 0.95 or h > lisiere then
			return 0
		end
		if h < 15 + 5 * N.bruit(x, z, 60, 15) then
			return 0.42, "palmier"
		end
		local bois = N.lisse(-0.25, 0.3, N.collines(x, z, 300, 3, 13))
			* 0.8
			* (1 - N.lisse(lisiere - 95, lisiere, h) * 0.9)
		local melange = N.collines(x, z, 170, 2, 14)
		if h > 170 + 40 * melange then
			return bois, "sapinMenthe"
		end
		if melange < -0.42 or N.bruit(x, z, 46, 17) > 0.36 then
			return bois, "lilas"
		end
		return bois, if melange > 0.18 then "turquoise" else "barbapapa"
	end,
	photos = {
		{ photo = { 373, 7, 129, 392, 15, 8, 56 } },
		{ photo = { 140, 95, 385, 0, 10, 0, 58 } },
		{ photo = { 511, 30, -329, 552, 10, -216, 58 } },
		{ photo = { -248, 60, -544, -248, 10, -344, 58 } },
	},
	affiche = {
		icone = {
			camera = { 373, 5, 129, 392, 15, 8, 50 },
			sujets = { { "heros", 10, -2.2, 14 }, { "culture4", 9, 1.9, -10 }, { "culture5", 14, -6.5, 0 } },
		},
		miniature = {
			camera = { 373, 6, 129, 392, 15, 8, 56 },
			sujets = {
				{ "heros", 12, -1.2, 10 },
				{ "culture4", 11, 3.6, -14 },
				{ "culture5", 13, -7, 0 },
				{ "culture3", 17, -11, 0 },
				{ "culture7", 19, 11, 0 },
			},
		},
	},
	lieux = {
		{
			nom = "Marché des Rêves",
			cle = "depart",
			nomEn = "Dream Market",
			x = 0,
			z = 0,
			r = 150,
			fixe = true,
			genre = "potager",
		},
		{
			nom = "Serre des bulles",
			cle = "serre1",
			nomEn = "Bubble Greenhouse",
			x = -248,
			z = -344,
			r = 40,
			fixe = true,
			genre = "serre",
			rang = 3,
		},
		{
			nom = "Serre des étoiles",
			cle = "serre2",
			nomEn = "Star Greenhouse",
			x = 360,
			z = 232,
			r = 40,
			fixe = true,
			genre = "serre",
			rang = 4,
		},
		{
			nom = "Serre de guimauve",
			cle = "serre3",
			nomEn = "Marshmallow Greenhouse",
			x = 392,
			z = 8,
			r = 40,
			fixe = true,
			genre = "serre",
			rang = 2,
		},
		{
			nom = "Serre de l'arc-en-ciel",
			cle = "serre4",
			nomEn = "Rainbow Greenhouse",
			x = 552,
			z = -216,
			r = 40,
			fixe = true,
			genre = "serre",
			rang = 5,
		},
		{
			nom = "Balcon des rêves",
			cle = "vue",
			nomEn = "Dream Balcony",
			x = -280,
			z = 328,
			r = 30,
			fixe = true,
			genre = "belvedere",
		},
		{
			nom = "Camp des guimauves",
			cle = "camp",
			nomEn = "Marshmallow Camp",
			x = 296,
			z = -216,
			r = 38,
			fixe = true,
			genre = "camp",
		},
	},
	largeurChemin = 9,
	chemins = {
		{
			"depart",
			{ 0, 144 },
			{ -160, 160 },
			{ -256, 224 },
			"vue",
			{ -384, 192 },
			{ -224, -128 },
			"serre1",
			{ 64, -384 },
			{ 192, -320 },
			"camp",
		},
		{ "camp", { 384, -192 }, "serre4", { 480, -96 }, "serre3", "serre2", { 192, 160 }, { 0, 144 }, "depart" },
	},
	jeu = {
		cultures = {
			{
				nom = "Radis bonbon",
				forme = "racine",
				nomEn = "Candy Radish",
				couleur = { 255, 130, 180 },
				duree = 15,
				feuille = { 116, 214, 178 },
				prix = 0,
				rang = 1,
				valeur = 4,
			},
			{
				nom = "Baie sucrée",
				forme = "buisson",
				nomEn = "Sugar Berry",
				couleur = { 160, 110, 240 },
				duree = 45,
				feuille = { 116, 214, 178 },
				prix = 5,
				rang = 1,
				valeur = 16,
			},
			{
				nom = "Épi de caramel",
				forme = "epi",
				nomEn = "Caramel Corn",
				couleur = { 236, 160, 78 },
				duree = 75,
				feuille = { 116, 214, 178 },
				prix = 20,
				rang = 2,
				valeur = 58,
			},
			{
				nom = "Fleur guimauve",
				forme = "fleur",
				nomEn = "Marshmallow Flower",
				couleur = { 255, 214, 232 },
				duree = 150,
				feuille = { 116, 214, 178 },
				prix = 45,
				rang = 2,
				seconde = { 255, 170, 90 },
				valeur = 135,
			},
			{
				nom = "Citrouille rose",
				forme = "courge",
				nomEn = "Pink Pumpkin",
				couleur = { 250, 150, 190 },
				duree = 210,
				feuille = { 116, 214, 178 },
				prix = 120,
				rang = 3,
				seconde = { 206, 84, 150 },
				valeur = 330,
			},
			{
				nom = "Pomme nuage",
				forme = "arbuste",
				nomEn = "Cloud Apple",
				couleur = { 214, 236, 255 },
				duree = 420,
				feuille = { 116, 214, 178 },
				prix = 280,
				rang = 3,
				valeur = 800,
			},
			{
				nom = "Fruit néon",
				forme = "arbuste",
				nomEn = "Neon Fruit",
				couleur = { 70, 236, 220 },
				duree = 600,
				feuille = { 190, 150, 240 },
				prix = 600,
				rang = 4,
				valeur = 1700,
			},
			{
				nom = "Tournelune",
				forme = "fleur",
				nomEn = "Moonflower",
				couleur = { 150, 170, 255 },
				duree = 1800,
				feuille = { 116, 214, 178 },
				prix = 1200,
				rang = 4,
				seconde = { 250, 240, 170 },
				valeur = 3800,
			},
			{
				nom = "Melon d'étoiles",
				forme = "courge",
				nomEn = "Star Melon",
				couleur = { 120, 100, 230 },
				duree = 900,
				feuille = { 116, 214, 178 },
				prix = 2000,
				rang = 5,
				seconde = { 250, 220, 130 },
				valeur = 6200,
			},
			{
				nom = "Cristal arc-en-ciel",
				forme = "cristal",
				nomEn = "Rainbow Crystal",
				couleur = { 255, 110, 220 },
				duree = 14400,
				feuille = { 110, 220, 210 },
				prix = 6000,
				rang = 5,
				valeur = 26000,
			},
		},
	},
	reliques = 12,
	monture = "cheval",
	robe = { 250, 236, 246 },
	monnaie = { nom = "Pétales", nomEn = "Petals", icone = "🌼" },
	climat = { brume = 1, clair = 7, nuageux = 1, orage = 1, pluie = 2 },
	prenoms = { "Lumi", "Nuage", "Berlingot", "Luna", "Pistache", "Céleste", "Bulle", "Aurore", "Praline", "Étoile" },
	plantes = {
		{ "Baie sucrée", "Sugar Berry", { 255, 120, 170 } },
		{ "Clochette de menthe", "Mint Bell", { 130, 230, 190 } },
		{ "Lys nuage", "Cloud Lily", { 236, 240, 255 } },
		{ "Fleur arc-en-ciel", "Rainbow Flower", { 190, 140, 255 } },
	},
	faune = {
		{
			nom = "faon_reve",
			fr = "Faon des rêves",
			en = "Dream fawn",
			bois = 1.2,
			couleur = { 252, 206, 222 },
			haut = 3,
		},
		{
			nom = "ibis_rose",
			fr = "Ibis rose",
			en = "Pink ibis",
			oiseau = {
				aile = { 255, 214, 230 },
				bec = { 150, 130, 200 },
				corps = 0.9,
				cou = 1.5,
				couleur = { 255, 170, 204 },
				haut = 2.6,
				longBec = 1,
				pattes = { 150, 130, 200 },
			},
			rare = 1,
		},
		{
			nom = "renard_nuage",
			fr = "Renard nuage",
			en = "Cloud fox",
			cou = 0.25,
			couleur = { 206, 196, 250 },
			haut = 1.7,
			queue = 2.1,
			rare = 2,
			tete = 0.44,
		},
	},
	plume = { 255, 176, 214 },
	recit = {
		{
			"Un rêve à arroser",
			"A Dream To Water",
			"Lumi a rêvé d'un jardin où poussent des bonbons. Ce matin, il était devant sa porte.",
			"Lumi dreamed of a garden where candy grows. This morning, it was outside the front door.",
			"recolte",
			5,
			"Récolte %d plantes",
			"Harvest %d plants",
		},
		{
			"La maison transparente",
			"The See-Through House",
			"Une maison sans murs, ou presque. Dedans, une plante chante faux, mais avec beaucoup de cœur.",
			"A house with no walls, or almost. Inside, a plant is singing off-key, but with a lot of heart.",
			"graine",
			1,
			"Trouve les graines d'une serre",
			"Find the seeds of a greenhouse",
		},
		{
			"Attraper un éclair",
			"Catching Lightning",
			"Pistache dit qu'un éclair a le goût de citron. Il attend l'orage avec une paille.",
			"Pistache says lightning tastes like lemon. He is waiting for the storm with a straw.",
			"mutation",
			1,
			"Récolte une plante mutée",
			"Harvest a mutated plant",
		},
		{
			"Le plus haut nuage",
			"The Highest Cloud",
			"D'en haut, les potagers dessinent un visage. Il manque juste le sourire.",
			"From above, the gardens draw a face. Only the smile is missing.",
			"sommet",
			1,
			"Plante ton drapeau au sommet",
			"Plant your flag on the summit",
		},
		{
			"Ne pas se réveiller",
			"Don't Wake Up",
			"Lumi s'est pincée très fort. Le jardin est toujours là, et il sent toujours la fraise.",
			"Lumi pinched herself really hard. The garden is still here, and it still smells of strawberries.",
			"recolte",
			80,
			"Récolte %d plantes en tout",
			"Harvest %d plants in total",
		},
	},
	page = {
		fr = "Et si des bonbons poussaient dans ton jardin ?\n\n🍭 Fais pousser {cultures} plantes de rêve, du radis bonbon au cristal arc-en-ciel\n⏰ Tes plantes poussent même quand tu n'es pas là\n⚡ La pluie, l'orage et la lune peuvent faire muter tes plantes\n🏚️ Cherche des graines rares dans {serres} serres oubliées\n💧 Arrose chez tes amis et reçois un merci",
		en = "What if candy grew in your garden?\n\n🍭 Grow {cultures} dreamy crops, from candy radishes to rainbow crystals\n⏰ Your plants keep growing while you are away\n⚡ Rain, storms and moonlight can mutate your plants\n🏚️ Search {serres} forgotten greenhouses for rare seeds\n💧 Water your friends' gardens and get a thank-you",
		contenu = "Jardinage. Aucun combat, aucun danger. La mutation d'une plante est tirée au sort.",
		genre = "Simulation",
		joueurs = 8,
		pourquoi = "le monde a huit potagers : un par joueur",
	},
	style = {
		lumiere = { 255, 214, 170 },
		accent = { 255, 128, 186 },
		bois = { 214, 170, 190 },
		mur = { 250, 216, 228 },
		murM = "Plaster",
		murs = { { 250, 216, 228 }, { 206, 226, 246 }, { 250, 232, 196 } },
		pierre = { 206, 190, 222 },
		pierreM = "Cobblestone",
		toit = { 142, 200, 236 },
		toitM = "ClayRoofTiles",
	},
	couleurs = {
		Cobblestone = { 214, 198, 222 },
		Grass = { 118, 190, 158 },
		Ground = { 214, 180, 190 },
		LeafyGrass = { 168, 204, 132 },
		Limestone = { 226, 206, 222 },
		Mud = { 182, 152, 226 },
		Pavement = { 222, 210, 234 },
		Rock = { 172, 154, 206 },
		Sand = { 238, 184, 198 },
		Sandstone = { 238, 206, 168 },
		Slate = { 150, 140, 196 },
		Snow = { 224, 208, 238 },
	},
	eau = { couleur = { 90, 196, 220 }, reflet = 0.5, transparence = 0.7, vague = 0.07, vitesse = 5 },
	lumiere = {
		ambiance = { 76, 70, 82 },
		atmosphere = {
			brume = 1.6,
			couleur = { 252, 216, 226 },
			decalage = 0.08,
			declin = { 250, 160, 176 },
			densite = 0.32,
			eblouissement = 0.6,
		},
		belle = 17.2,
		etalonnage = { contraste = 0.09, saturation = 0.12, teinte = { 255, 246, 250 } },
		exterieur = { 134, 126, 142 },
		heure = 17.2,
		latitude = 20,
		luminosite = 2.5,
		nuages = { couleur = { 255, 226, 236 }, couverture = 0.45, densite = 0.45 },
	},
}
