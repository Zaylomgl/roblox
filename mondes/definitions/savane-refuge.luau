--[[ Tame A Giant Griffin : monde écrit par la fabrique (mondes/fabrique/), et libre d'être retouché.
	Le refaire : lune run mondes/fabriquer --paysage=savane --mode=refuge --relief=marches --graine=633230 --nom=savane-refuge --titre="Tame A Giant Griffin"
]]

-- Milieu de la course : droit devant le camp, puis en S
local function AXE(z: number): number
	return -70 * math.sin(z / 230 + 0.9) * math.clamp((520 - z) / 240, 0, 1)
end

return {
	nom = "savane-refuge",
	titre = "Tame A Giant Griffin",
	titres = { "#fff0c0", "#ff8f2e" },
	emoji = "🍉",
	mode = "refuge",
	fabrique = { numero = 9, paysage = "savane", relief = "marches", version = 2 },
	graine = 633230,
	taille = 2048,
	mer = 0,
	tyroliennes = 1,
	grottes = 1,
	arches = 1,
	sousSol = "Sandstone",
	solChemin = "Ground",
	bloc = "Sandstone",
	forme = function(x, z, N)
		local tx, tz = N.tordre(x, z, 360, 56)
		local e = x - AXE(z) + 24 * N.bruit(x, z, 150, 2)
		local cote = N.lisse(84, 330, math.abs(e)) * N.lisse(590, 330, z)
		local h = 14 + N.lisse(420, -700, z) * 52 + N.collines(x, z, 210, 3, 1) * 9
		h += cote * (54 + 24 + 88 * N.collines(tx, tz, 260, 3, 3))
		local decale = N.bruit(x, z, 420, 57) * 24
		h += (N.gradins(h + decale, 38) - decale - h) * 0.87 * cote
		h += (-12 - h) * (1 - N.lisse(
			64,
			108,
			math.sqrt((x - 120) ^ 2 + ((z - -20) * 0.7) ^ 2) + 26 * N.bruit(x, z, 90, 6)
		))
		h = math.max(h, 130 - 0.56 * math.sqrt((x - -150) ^ 2 + (z - -240) ^ 2 + 500))
		local bord = math.max(math.abs(tx) * 1.1, math.abs(tz)) + 60 * N.collines(x, z, 330, 3, 7)
		h += (-38 - h) * N.lisse(720, 940, bord)
		local v = math.sqrt((x - 10) ^ 2 * 0.8 + (z + 905) ^ 2)
		h += 310 * 0.8 * (1 - N.lisse(150, 205, v + 50 * N.collines(x, z, 220, 3, 5)))
		return h
	end,
	matiere = function(x, z, h, pente, N)
		local v = N.bruit(x, z, 32, 7) + 0.5 * N.bruit(x, z, 12, 8)
		local zone = z + v * 24
		if pente < 0.72 and h > 6 + v * 2 and h < 150 then
			if zone > 236 then
				return if v > 0.34 then "LeafyGrass" else "Grass"
			elseif zone > -10 then
				return if v > 0.34 then "Mud" else "LeafyGrass"
			elseif zone > -260 then
				return if v > 0.34 then "Grass" else "Ground"
			elseif zone > -520 then
				return if v > 0.34 then "Ground" else "Sandstone"
			else
				return if v > 0.34 then "Sandstone" else "Rock"
			end
		end
		if h < 3 + v * 2 then
			return if v > 0 then "Mud" else "Sand"
		end
		if pente > 1 + v * 0.2 then
			return N.roche(x, z, h, "Sandstone", "Rock", "Ground")
		elseif pente > 0.72 + v * 0.12 then
			return if h > 130 then "Ground" else "Ground"
		elseif h > 270 + v * 40 then
			return "Ground"
		end
		return if v > 0.42 then "LeafyGrass" elseif v < -0.42 then "Ground" else "Grass"
	end,
	mailleArbres = 38,
	nature = {
		champignons = false,
		flore = {
			{ "termitiere", { Grass = 0.0022, LeafyGrass = 0.0015 } },
			{ "aloes", { Grass = 0.006, LeafyGrass = 0.012 } },
		},
		fougere = { { 172, 150, 76 }, { 152, 134, 68 }, { 192, 168, 92 } },
		herbe = {
			couleurs = { { 200, 166, 84 }, { 178, 146, 72 }, { 220, 188, 106 } },
			epis = { 226, 194, 120 },
			fleurs = { { 244, 226, 170 }, { 226, 120, 60 }, { 240, 200, 90 } },
			hauteur = 2.6,
		},
		roche = { couleur = { 176, 112, 82 }, force = 0.25, lichen = { 166, 142, 86 } },
	},
	especes = {
		acacia = {
			matiere = "Pavement",
			nature = {
				H = 26,
				R = 17,
				aplati = 0.3,
				bas = 0.72,
				contreforts = false,
				feuillage = {
					couleurs = { { 128, 142, 62 }, { 110, 126, 54 }, { 150, 158, 76 } },
					large = 0.4,
					long = 0.12,
					nombre = 280,
				},
				fourche = 0.42,
				gros = 0.8,
				masses = 11,
			},
			couleurTronc = { 112, 86, 64 },
			essence = "jungle",
			hauteur = { 18, 30 },
			port = "parasol",
			rayon = { 13, 20 },
		},
		acaciaDore = {
			matiere = "LeafyGrass",
			nature = {
				H = 24,
				R = 15,
				aplati = 0.34,
				bas = 0.7,
				contreforts = false,
				feuillage = {
					couleurs = { { 178, 152, 64 }, { 160, 136, 56 }, { 198, 172, 82 } },
					large = 0.4,
					long = 0.12,
					nombre = 280,
				},
				fourche = 0.4,
				gros = 0.8,
				masses = 9,
			},
			couleurTronc = { 118, 90, 66 },
			essence = "jungle",
			hauteur = { 16, 26 },
			port = "parasol",
			rayon = { 11, 17 },
		},
		baobab = {
			matiere = "Pavement",
			nature = {
				H = 34,
				R = 13,
				bas = 0.68,
				contreforts = false,
				feuillage = { couleurs = { { 124, 138, 66 }, { 106, 122, 58 }, { 146, 156, 80 } } },
				fourche = 0.6,
				gros = 2.6,
				masse = 0.34,
				masses = 9,
			},
			couleurTronc = { 156, 128, 108 },
			essence = "jungle",
			hauteur = { 30, 42 },
			port = "boule",
			rayon = { 11, 15 },
		},
		mort = {
			matiere = "Ground",
			nature = { ecorce = { couleur = { 142, 118, 98 } } },
			couleurTronc = { 142, 118, 98 },
			essence = "mort",
			hauteur = { 16, 28 },
			port = "boule",
			rayon = { 6, 10 },
		},
		palmier = {
			couleurTronc = { 134, 108, 80 },
			essence = "palmier",
			hauteur = { 20, 32 },
			modele = "palmier",
			port = "pieces",
			rayon = { 9, 12 },
		},
	},
	foret = function(x, z, h, pente, N)
		local e = math.abs(x - AXE(z))
		if h < 6 or pente > 0.9 or h > 300 or e < 22 + 26 * N.hasard(x, z, 4) then
			return 0
		end
		local bois = 0.16 + 0.62 * N.lisse(-0.22, 0.3, N.collines(x, z, 170, 3, 13)) * N.lisse(20, 120, e)
		local zone, autre = z + 50 * N.bruit(x, z, 90, 16), N.hasard(x, z, 9) < 0.36
		if zone > 236 then
			return bois * 0.7, if autre then "acaciaDore" else "acacia"
		elseif zone > -10 then
			return bois * 1, if autre then "acacia" else "palmier"
		elseif zone > -260 then
			return bois * 0.8, if autre then "acaciaDore" else "baobab"
		elseif zone > -520 then
			return bois * 0.5, if autre then "acacia" else "acaciaDore"
		end
		return bois * 0.15, if autre then "acacia" else "acacia"
	end,
	photos = {
		{ photo = { -66, 7, 215, -58, 15, 108, 56 } },
		{ photo = { -355, 95, 845, 0, 10, 640, 58 } },
		{ photo = { 26, 7, -293, 54, 15, -380, 56 } },
		{ photo = { -7, 7, 493, -44, 15, 338, 56 } },
	},
	affiche = {
		icone = {
			camera = { -66, 5, 215, -58, 15, 108, 50 },
			sujets = { { "selle5", 16, -3.4, 28 }, { "heros", 10.5, 2.8, -18 }, { "petit2", 9.5, -0.2, -24 } },
		},
		miniature = {
			camera = { -66, 6, 215, -58, 15, 108, 56 },
			sujets = {
				{ "selle5", 21, -7, 38 },
				{ "heros", 12.5, 3, -20 },
				{ "petit1", 11, -0.4, -30 },
				{ "selle3", 33, 14, -40 },
			},
		},
	},
	lieux = {
		{
			nom = "Refuge du Grand Baobab",
			cle = "depart",
			nomEn = "Big Baobab Shelter",
			x = 0,
			z = 640,
			r = 150,
			y = 16,
			fixe = true,
			genre = "refuge",
		},
		{
			nom = "Pré des hautes herbes",
			cle = "pre1",
			nomEn = "Tall Grass Meadow",
			x = -44,
			z = 338,
			r = 40,
			fixe = true,
			genre = "pature",
			rang = 1,
		},
		{
			nom = "Pré du point d'eau",
			cle = "pre2",
			nomEn = "Waterhole Meadow",
			x = -58,
			z = 108,
			r = 42,
			fixe = true,
			genre = "pature",
			rang = 2,
		},
		{
			nom = "Pré des baobabs",
			cle = "pre3",
			nomEn = "Baobab Meadow",
			x = -18,
			z = -126,
			r = 44,
			fixe = true,
			genre = "pature",
			rang = 3,
		},
		{
			nom = "Pré des termitières",
			cle = "pre4",
			nomEn = "Termite Mound Meadow",
			x = 54,
			z = -380,
			r = 46,
			fixe = true,
			genre = "pature",
			rang = 4,
		},
		{
			nom = "Pré du grand rocher",
			cle = "pre5",
			nomEn = "Great Rock Meadow",
			x = 76,
			z = -664,
			r = 48,
			fixe = true,
			genre = "pature",
			rang = 5,
		},
	},
	largeurChemin = 11,
	chemins = {
		{ "depart", "pre1", { -66, 230 }, "pre2", { -52, -10 }, "pre3", { 16, -260 }, "pre4", { 68, -520 }, "pre5" },
	},
	jeu = {
		bete = { fr = "animal", en = "animal", ens = "animals", frs = "animaux", icone = "🐾" },
		nourriture = {
			fr = "Tranches de pastèque",
			en = "Watermelon slices",
			couleur = { 236, 74, 84 },
			icone = "🍉",
		},
		rangs = {
			{
				nom = "Autruche",
				nomEn = "Ostrich",
				couleur = { 84, 72, 70 },
				creature = "autruche",
				faim = 4,
				revenu = 1,
				route = 6,
				tache = { 246, 238, 226 },
			},
			{
				nom = "Oie du Nil",
				nomEn = "Nile Goose",
				couleur = { 190, 142, 92 },
				creature = "oie",
				faim = 14,
				revenu = 3,
				route = 5,
				tache = { 110, 62, 40 },
			},
			{
				nom = "Lézard des roches",
				nomEn = "Rock Lizard",
				couleur = { 176, 128, 74 },
				creature = "dinosaure",
				faim = 45,
				revenu = 8,
				route = 4,
				tache = { 96, 60, 40 },
			},
			{
				nom = "Oiseau de braise",
				nomEn = "Ember Bird",
				couleur = { 236, 120, 44 },
				creature = "phenix",
				faim = 140,
				revenu = 20,
				route = 3,
				tache = { 255, 206, 90 },
			},
			{
				nom = "Griffon doré",
				nomEn = "Tawny Griffin",
				couleur = { 214, 160, 84 },
				creature = "griffon",
				faim = 420,
				revenu = 50,
				route = 2.5,
				tache = { 250, 236, 206 },
			},
		},
	},
	monture = "dino",
	monnaie = { nom = "Pièces", nomEn = "Coins", icone = "💰" },
	climat = { clair = 8, nuageux = 1, orage = 1, sable = 1 },
	prenoms = { "Amara", "Kofi", "Zuri", "Jabari", "Nia", "Sefu", "Imani", "Tendai", "Ayo", "Makena" },
	plantes = {
		{ "Fruit du baobab", "Baobab Fruit", { 206, 178, 120 } },
		{ "Hibiscus", "Hibiscus", { 214, 50, 80 } },
		{ "Mil doré", "Golden Millet", { 232, 190, 90 } },
		{ "Rose du désert", "Desert Rose", { 250, 120, 160 } },
	},
	faune = {
		{ nom = "gazelle", fr = "Gazelle", en = "Gazelle", bois = 1.3, couleur = { 200, 146, 92 }, haut = 3 },
		{
			nom = "grue_couronnee",
			fr = "Grue couronnée",
			en = "Crowned crane",
			oiseau = {
				aile = { 240, 240, 236 },
				bec = { 50, 48, 50 },
				corps = 1,
				cou = 1.9,
				couleur = { 128, 132, 142 },
				haut = 3.1,
				longBec = 0.6,
				pattes = { 50, 48, 50 },
				tete = { 250, 206, 90 },
			},
			rare = 1,
		},
		{
			nom = "lion",
			fr = "Lion",
			en = "Lion",
			cou = 0.2,
			couleur = { 210, 160, 96 },
			haut = 2.6,
			large = 0.5,
			long = 1.3,
			queue = 2.2,
			rare = 2,
			tete = 0.62,
		},
	},
	plume = { 60, 52, 50 },
	recit = {
		{
			"Une pastèque de trop",
			"One Watermelon Too Many",
			"Zuri en avait planté dix. Il en a poussé quatre cents. Quelqu'un doit bien les manger.",
			"Zuri planted ten. Four hundred grew. Somebody has to eat them.",
			"repas",
			15,
			"Lance %d repas",
			"Throw %d snacks",
		},
		{
			"Celui qui boitait",
			"The One Who Limped",
			"Il est resté près de la clôture toute la nuit, sans entrer. Au matin, tu as laissé le portail ouvert.",
			"It stayed by the fence all night without coming in. In the morning, you left the gate open.",
			"apprivoise",
			2,
			"Apprivoise %d animaux",
			"Tame %d animals",
		},
		{
			"Des herbes contre la fièvre",
			"Herbs For The Fever",
			"Kofi connaît une recette de sa grand-mère. Il a seulement oublié la moitié des plantes.",
			"Kofi knows his grandmother's recipe. He only forgot half of the plants.",
			"plante",
			8,
			"Cueille %d plantes",
			"Pick %d plants",
		},
		{
			"Compter les troupeaux",
			"Counting The Herds",
			"De là-haut, on voit toute la vallée. Imani veut savoir combien ils sont, et si l'un d'eux est seul.",
			"From up there you can see the whole valley. Imani wants to know how many there are, and if any is alone.",
			"sommet",
			1,
			"Plante ton drapeau au sommet",
			"Plant your flag on the summit",
		},
		{
			"Le plus grand de la savane",
			"The Biggest In The Savanna",
			"Il était si petit qu'il dormait dans un chapeau. Aujourd'hui, c'est le chapeau qui dort sur lui.",
			"It was so small it slept in a hat. Today the hat sleeps on it.",
			"grand",
			1,
			"Fais grandir un animal au maximum",
			"Raise an animal to full size",
		},
	},
	page = {
		fr = "Étape 1 : lance une pastèque. Étape 2 : te voilà avec un ami pour la vie.\n\n🍉 Nourris les animaux sauvages de {pres} prés jusqu'à gagner leur confiance\n🏡 Ramène-les chez toi, avec des provisions pour la route\n📈 Continue à les nourrir : ils grandissent, encore et encore\n🐾 Traverse la savane sur ton géant\n🌈 Repère avant tout le monde une robe dorée, arc-en-ciel ou cosmique",
		en = "Step 1: throw a watermelon. Step 2: make a friend for life.\n\n🍉 Feed the wild animals of {pres} meadows until they trust you\n🏡 Lead them home and save some snacks for the road\n📈 Keep feeding them: they grow, and grow, and grow\n🐾 Ride your giant across the savanna\n🌈 Spot a golden, rainbow or cosmic coat before anyone else",
		contenu = "On nourrit des animaux imaginaires pour les apprivoiser. Aucun combat, aucune poursuite, aucun vol entre joueurs.",
		genre = "Simulation",
		joueurs = 8,
		pourquoi = "le monde a huit refuges : un par joueur",
	},
	style = {
		lumiere = { 255, 190, 96 },
		accent = { 224, 92, 40 },
		bois = { 110, 78, 54 },
		mur = { 206, 142, 96 },
		murM = "Plaster",
		murs = { { 206, 142, 96 }, { 220, 168, 118 }, { 188, 120, 80 } },
		pierre = { 168, 112, 82 },
		pierreM = "Sandstone",
		toit = { 196, 160, 98 },
		toitM = "Grass",
		tour = "bois",
	},
	couleurs = {
		Cobblestone = { 196, 152, 112 },
		Grass = { 190, 158, 82 },
		Ground = { 176, 108, 66 },
		LeafyGrass = { 138, 144, 70 },
		Mud = { 122, 92, 64 },
		Pavement = { 108, 122, 62 },
		Rock = { 158, 104, 78 },
		Sand = { 214, 178, 128 },
		Sandstone = { 182, 106, 70 },
	},
	eau = { couleur = { 76, 118, 104 }, reflet = 0.7, transparence = 0.4, vague = 0.04, vitesse = 4 },
	lumiere = {
		ambiance = { 66, 66, 68 },
		atmosphere = {
			brume = 1.2,
			couleur = { 232, 216, 200 },
			decalage = 0.08,
			declin = { 230, 142, 92 },
			densite = 0.32,
			eblouissement = 0.5,
		},
		belle = 16.9,
		etalonnage = { contraste = 0.09, saturation = 0.08, teinte = { 255, 249, 240 } },
		exterieur = { 130, 130, 130 },
		heure = 16.9,
		latitude = 6,
		luminosite = 2.9,
		nuages = { couleur = { 255, 250, 244 }, couverture = 0.45, densite = 0.45 },
	},
}
