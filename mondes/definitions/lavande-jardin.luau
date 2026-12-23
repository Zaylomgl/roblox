--[[ My Lavender Garden : monde écrit par la fabrique (mondes/fabrique/), et libre d'être retouché.
	Le refaire : lune run mondes/fabriquer --paysage=lavande --mode=jardin --relief=clairiere --graine=277643 --nom=lavande-jardin --titre="My Lavender Garden"
]]

return {
	nom = "lavande-jardin",
	titre = "My Lavender Garden",
	titres = { "#fdf3ff", "#a874ff" },
	emoji = "🌻",
	mode = "jardin",
	fabrique = { numero = 7, paysage = "lavande", relief = "clairiere", version = 2 },
	graine = 277643,
	taille = 2048,
	mer = 0,
	tyroliennes = 1,
	moulin = true,
	grottes = 1,
	arches = 1,
	sousSol = "Limestone",
	solChemin = "Sandstone",
	bloc = "Limestone",
	ravines = { taille = 160, bas = 60, force = 46, haut = 160 },
	falaises = { force = 0.5, pas = 32 },
	forme = function(x, z, N)
		local tx, tz = N.tordre(x, z, 280, 80)
		local d = math.sqrt(x * x + z * z)
		local h = 26 + N.collines(tx, tz, 260, 5, 1) * 30
		h += N.cretes(tx, tz, 420, 4, 2) * 38 * N.lisse(160, 420, d)
		h += N.lisse(780, 1000, d) * (70 + 170 * N.cretes(x, z, 300, 4, 5))
		h = math.max(h, 7)
		local lac = math.sqrt((tx - -80) ^ 2 + ((tz - -440) * 0.95) ^ 2) + 40 * N.collines(x, z, 180, 2, 6)
		return h + (-18 - h) * (1 - N.lisse(100, 100 + 120, lac))
	end,
	matiere = function(x, z, h, pente, N)
		local v = N.bruit(x, z, 32, 7) + 0.5 * N.bruit(x, z, 12, 8)
		if h < 3 + v * 2 then
			return if v > 0 then "Limestone" else "Ground"
		end
		if h < 150 and pente < 0.34 then
			local champ = N.collines(x, z, 330, 2, 21)
			if champ > -0.04 then
				local cap = math.floor(N.bruit(x, z, 900, 22) * 4) * 0.7
				local rang = (x * math.cos(cap) + z * math.sin(cap)) % 16
				return if rang < 9 then "LeafyGrass" else "Ground"
			elseif champ < -0.4 then
				return "Salt"
			end
		end
		if pente > 1 + v * 0.2 then
			return N.roche(x, z, h, "Limestone", "Rock", "Slate")
		elseif pente > 0.72 + v * 0.12 then
			return if h > 130 then "Limestone" else "Grass"
		elseif h > 270 + v * 40 then
			return "Limestone"
		end
		return if v > 0.42 then "Ground" elseif v < -0.7 then "Sandstone" else "Grass"
	end,
	mailleArbres = 32,
	nature = {
		flore = {
			{ "coquelicot", { Grass = 0.05 } },
			{ "tournesol", { Grass = 0.03, Salt = 0.03 } },
			{ "ble", { Salt = 0.66 } },
		},
		herbe = {
			couleurs = { { 132, 146, 76 }, { 114, 130, 66 }, { 164, 162, 92 } },
			epis = { 222, 190, 110 },
			fleurs = { { 156, 120, 214 }, { 232, 84, 58 }, { 246, 224, 120 } },
		},
		massif = {
			couleurs = { { 122, 132, 92 }, { 104, 116, 82 }, { 140, 148, 108 } },
			fleurs = { { 150, 112, 214 }, { 128, 92, 196 }, { 176, 142, 230 } },
			hauteur = 2.5,
			sol = "LeafyGrass",
		},
		roche = { couleur = { 206, 196, 176 }, force = 0.35, lichen = { 178, 172, 128 } },
	},
	especes = {
		chene = {
			matiere = "Grass",
			nature = { feuillage = { couleurs = { { 104, 128, 60 }, { 88, 112, 52 }, { 126, 144, 72 } } } },
			couleurTronc = { 98, 80, 64 },
			essence = "erable",
			hauteur = { 24, 36 },
			port = "boule",
			rayon = { 12, 17 },
		},
		cypres = {
			matiere = "Mud",
			nature = { R = 4.6, feuillage = { couleurs = { { 62, 88, 56 }, { 52, 76, 50 }, { 78, 100, 64 } } } },
			couleurTronc = { 104, 82, 62 },
			essence = "epicea",
			hauteur = { 34, 54 },
			port = "cone",
			rayon = { 4, 5.6 },
		},
		olivier = {
			matiere = "Grass",
			nature = {
				feuillage = {
					forme = "lance",
					couleurs = { { 138, 152, 112 }, { 118, 134, 98 }, { 162, 172, 132 } },
					large = 0.24,
					long = 0.13,
					nombre = 260,
				},
			},
			couleurTronc = { 122, 106, 88 },
			essence = "erable",
			hauteur = { 16, 24 },
			port = "boule",
			rayon = { 8, 12 },
		},
		pin = {
			matiere = "Mud",
			couleurTronc = { 118, 86, 62 },
			essence = "epicea",
			hauteur = { 28, 46 },
			port = "cone",
			rayon = { 8, 12 },
		},
	},
	foret = function(x, z, h, pente, N)
		local lisiere = 262 + N.bruit(x, z, 210, 18) * 90
		if h < 7 or pente > 0.95 or h > lisiere then
			return 0
		end
		local champ = N.collines(x, z, 330, 2, 21)
		if h < 150 and pente < 0.34 and (champ > 0.1 or champ < -0.32) then
			return 0.03, "cypres"
		end
		local bois = N.lisse(-0.05, 0.42, N.collines(x, z, 300, 3, 13))
			* 0.7
			* (1 - N.lisse(lisiere - 95, lisiere, h) * 0.9)
		local melange = N.collines(x, z, 170, 2, 14)
		if h > 170 + 40 * melange then
			return bois, "pin"
		end
		if melange < -0.42 or N.bruit(x, z, 46, 17) > 0.36 then
			return bois, "chene"
		end
		return bois, if melange > 0.18 then "cypres" else "olivier"
	end,
	photos = {
		{ photo = { 420, 7, -61, 456, 15, -120, 56 } },
		{ photo = { 264, 95, -314, 0, 10, 0, 58 } },
		{ photo = { -319, 7, -149, -408, 15, -216, 56 } },
		{ photo = { 568, 17, -319, 520, 10, -376, 58 } },
	},
	affiche = {
		icone = {
			camera = { 420, 5, -61, 456, 15, -120, 50 },
			sujets = { { "heros", 10, -2.2, 14 }, { "culture4", 9, 1.9, -10 }, { "culture5", 14, -6.5, 0 } },
		},
		miniature = {
			camera = { 420, 6, -61, 456, 15, -120, 56 },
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
			nom = "Marché de Pierreblonde",
			cle = "depart",
			nomEn = "Pierreblonde Market",
			x = 0,
			z = 0,
			r = 150,
			fixe = true,
			genre = "potager",
		},
		{
			nom = "Serre des abeilles",
			cle = "serre1",
			nomEn = "Bee Greenhouse",
			x = -408,
			z = -216,
			r = 40,
			fixe = true,
			genre = "serre",
			rang = 3,
		},
		{
			nom = "Serre du mas",
			cle = "serre2",
			nomEn = "Farmhouse Greenhouse",
			x = 200,
			z = 264,
			r = 40,
			fixe = true,
			genre = "serre",
			rang = 2,
		},
		{
			nom = "Orangerie perdue",
			cle = "serre3",
			nomEn = "Lost Orangery",
			x = 456,
			z = -120,
			r = 40,
			fixe = true,
			genre = "serre",
			rang = 4,
		},
		{
			nom = "Serre du Mistral",
			cle = "serre4",
			nomEn = "Mistral Greenhouse",
			x = 520,
			z = -376,
			r = 40,
			fixe = true,
			genre = "serre",
			rang = 5,
		},
		{
			nom = "Table du géant",
			cle = "vue",
			nomEn = "Giant's Table",
			x = 232,
			z = -504,
			r = 30,
			fixe = true,
			genre = "belvedere",
		},
		{
			nom = "Bivouac des cigales",
			cle = "camp",
			nomEn = "Cicada Bivouac",
			x = 424,
			z = 424,
			r = 38,
			fixe = true,
			genre = "camp",
		},
	},
	largeurChemin = 9,
	chemins = {
		{ "depart", { 0, 144 }, "serre2", { 288, 352 }, "camp", { 416, 224 }, { 352, 96 }, "serre3" },
		{
			"serre3",
			"serre4",
			{ 352, -480 },
			"vue",
			{ 64, -256 },
			{ -32, -192 },
			{ -160, -224 },
			"serre1",
			{ -256, -128 },
			{ 0, -144 },
			"depart",
		},
	},
	jeu = {
		cultures = {
			{
				nom = "Radis rose",
				forme = "racine",
				nomEn = "Pink Radish",
				couleur = { 232, 72, 110 },
				duree = 15,
				feuille = { 112, 148, 74 },
				prix = 0,
				rang = 1,
				valeur = 4,
			},
			{
				nom = "Lavande",
				forme = "epi",
				nomEn = "Lavender",
				couleur = { 156, 112, 220 },
				duree = 45,
				feuille = { 138, 158, 116 },
				prix = 5,
				rang = 1,
				valeur = 16,
			},
			{
				nom = "Tomate",
				forme = "buisson",
				nomEn = "Tomato",
				couleur = { 226, 58, 44 },
				duree = 75,
				feuille = { 112, 148, 74 },
				prix = 20,
				rang = 2,
				valeur = 58,
			},
			{
				nom = "Tournesol",
				forme = "fleur",
				nomEn = "Sunflower",
				couleur = { 252, 200, 48 },
				duree = 150,
				feuille = { 112, 148, 74 },
				prix = 45,
				rang = 2,
				seconde = { 96, 62, 38 },
				valeur = 135,
			},
			{
				nom = "Melon",
				forme = "courge",
				nomEn = "Melon",
				couleur = { 206, 214, 132 },
				duree = 210,
				feuille = { 112, 148, 74 },
				prix = 120,
				rang = 3,
				seconde = { 122, 152, 84 },
				valeur = 330,
			},
			{
				nom = "Olive",
				forme = "arbuste",
				nomEn = "Olive",
				couleur = { 88, 96, 52 },
				duree = 420,
				feuille = { 146, 160, 120 },
				prix = 280,
				rang = 3,
				valeur = 800,
			},
			{
				nom = "Citron",
				forme = "arbuste",
				nomEn = "Lemon",
				couleur = { 250, 224, 74 },
				duree = 600,
				feuille = { 112, 148, 74 },
				prix = 600,
				rang = 4,
				valeur = 1700,
			},
			{
				nom = "Rose du soir",
				forme = "fleur",
				nomEn = "Evening Rose",
				couleur = { 214, 60, 98 },
				duree = 1800,
				feuille = { 112, 148, 74 },
				prix = 1200,
				rang = 4,
				seconde = { 250, 214, 120 },
				valeur = 3800,
			},
			{
				nom = "Blé d'or",
				forme = "epi",
				nomEn = "Golden Wheat",
				couleur = { 255, 206, 92 },
				duree = 900,
				feuille = { 206, 182, 96 },
				prix = 2000,
				rang = 5,
				valeur = 6200,
			},
			{
				nom = "Fleur de soleil",
				forme = "cristal",
				nomEn = "Sunstone Bloom",
				couleur = { 255, 168, 60 },
				duree = 14400,
				feuille = { 130, 150, 84 },
				prix = 6000,
				rang = 5,
				valeur = 26000,
			},
		},
	},
	reliques = 12,
	monture = "cheval",
	robe = { 240, 236, 226 },
	monnaie = { nom = "Pétales", nomEn = "Petals", icone = "🌼" },
	climat = { clair = 7, nuageux = 1, orage = 1, pluie = 2 },
	prenoms = {
		"Magali",
		"Aurèle",
		"Mireille",
		"Baptiste",
		"Margaux",
		"Fanny",
		"Marius",
		"Lison",
		"Honoré",
		"Apolline",
	},
	plantes = {
		{ "Thym", "Thyme", { 150, 160, 120 } },
		{ "Olive", "Olive", { 110, 130, 60 } },
		{ "Brin de lavande", "Lavender Sprig", { 156, 120, 214 } },
		{ "Miel de roche", "Rock Honey", { 255, 200, 80 } },
	},
	faune = {
		{ nom = "chevre", fr = "Chèvre", en = "Goat", bois = 0.8, couleur = { 214, 196, 170 }, haut = 2.6 },
		{
			nom = "huppe",
			fr = "Huppe fasciée",
			en = "Hoopoe",
			oiseau = {
				aile = { 40, 36, 38 },
				bec = { 60, 54, 52 },
				corps = 0.75,
				cou = 0.4,
				couleur = { 226, 158, 108 },
				haut = 1.3,
				longBec = 0.8,
				pattes = { 110, 100, 90 },
			},
			rare = 1,
		},
		{
			nom = "sanglier",
			fr = "Sanglier",
			en = "Wild boar",
			cou = 0.15,
			couleur = { 88, 74, 64 },
			haut = 2.1,
			large = 0.56,
			rare = 2,
			tete = 0.5,
		},
	},
	plume = { 90, 90, 100 },
	recit = {
		{
			"Un carré de terre",
			"A Patch Of Dirt",
			"Magali t'a donné les clés d'un potager. « Il ne pousse que des cailloux », dit-elle. Elle a tort.",
			"Magali handed you the keys to a garden. “Nothing grows there but rocks,” she said. She is wrong.",
			"recolte",
			5,
			"Récolte %d plantes",
			"Harvest %d plants",
		},
		{
			"La serre fermée",
			"The Locked Greenhouse",
			"Derrière une vitre cassée, une plante a survécu trente ans sans personne. Elle a sûrement des graines.",
			"Behind a broken window, one plant has survived thirty years on its own. It must have seeds.",
			"graine",
			1,
			"Trouve les graines d'une serre",
			"Find the seeds of a greenhouse",
		},
		{
			"Le temps qu'il fera",
			"Weather Report",
			"Marius regarde le ciel toute la journée. Il jure que la pluie rend les légumes plus beaux.",
			"Marius watches the sky all day. He swears that rain makes vegetables prettier.",
			"mutation",
			1,
			"Récolte une plante mutée",
			"Harvest a mutated plant",
		},
		{
			"L'arrosoir du voisin",
			"The Neighbor's Watering Can",
			"Au village, personne n'arrose seulement son propre jardin. C'est la règle la plus ancienne, et la plus jolie.",
			"In the village, nobody waters only their own garden. It is the oldest rule, and the nicest.",
			"service",
			2,
			"Rends %d services",
			"Do %d favors",
		},
		{
			"La fête des récoltes",
			"Harvest Day",
			"Les tables sont mises d'un bout à l'autre de l'allée. Il ne manque que ton panier.",
			"The tables are set from one end of the lane to the other. All that's missing is your basket.",
			"recolte",
			80,
			"Récolte %d plantes en tout",
			"Harvest %d plants in total",
		},
	},
	page = {
		fr = "Sème. Arrose. Reviens riche.\n\n🌻 Fais pousser {cultures} plantes, du radis rose à la fleur de soleil qui brille\n⏰ Tes plantes poussent même quand tu n'es pas là\n⚡ La pluie, l'orage et la lune peuvent faire muter tes plantes\n🏚️ Cherche des graines rares dans {serres} serres oubliées\n💧 Arrose chez tes amis et reçois un merci",
		en = "Plant it. Water it. Come back rich.\n\n🌻 Grow {cultures} crops, from pink radishes to glowing sunstone blooms\n⏰ Your plants keep growing while you are away\n⚡ Rain, storms and moonlight can mutate your plants\n🏚️ Search {serres} forgotten greenhouses for rare seeds\n💧 Water your friends' gardens and get a thank-you",
		contenu = "Jardinage. Aucun combat, aucun danger. La mutation d'une plante est tirée au sort.",
		genre = "Simulation",
		joueurs = 8,
		pourquoi = "le monde a huit potagers : un par joueur",
	},
	style = {
		lumiere = { 255, 204, 130 },
		accent = { 126, 96, 190 },
		bois = { 120, 92, 68 },
		mur = { 232, 208, 164 },
		murM = "Limestone",
		murs = { { 232, 208, 164 }, { 222, 190, 146 }, { 240, 222, 190 } },
		pierre = { 206, 192, 166 },
		pierreM = "Limestone",
		toit = { 196, 112, 74 },
		toitM = "ClayRoofTiles",
		tour = "pierre",
	},
	couleurs = {
		Cobblestone = { 196, 182, 156 },
		Grass = { 126, 144, 78 },
		Ground = { 158, 128, 94 },
		LeafyGrass = { 142, 112, 198 },
		Limestone = { 216, 206, 184 },
		Mud = { 74, 88, 56 },
		Rock = { 168, 160, 146 },
		Salt = { 224, 190, 106 },
		Sand = { 208, 118, 66 },
		Sandstone = { 208, 178, 132 },
		Slate = { 182, 170, 150 },
	},
	eau = { couleur = { 40, 118, 150 }, reflet = 0.6, transparence = 0.6, vague = 0.07, vitesse = 6 },
	lumiere = {
		ambiance = { 66, 66, 68 },
		atmosphere = {
			brume = 1.2,
			couleur = { 222, 228, 240 },
			decalage = 0.08,
			declin = { 186, 186, 214 },
			densite = 0.32,
			eblouissement = 0.4,
		},
		belle = 9.4,
		etalonnage = { contraste = 0.09, saturation = 0.08, teinte = { 255, 252, 246 } },
		exterieur = { 130, 130, 130 },
		heure = 9.4,
		latitude = 40,
		luminosite = 3,
		nuages = { couleur = { 255, 250, 244 }, couverture = 0.36, densite = 0.45 },
	},
}
