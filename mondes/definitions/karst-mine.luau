--[[ Jade Dragon Forge : monde écrit par la fabrique (mondes/fabrique/), et libre d'être retouché.
	Le refaire : lune run mondes/fabriquer --paysage=karst --mode=mine --relief=piliers --graine=707345 --nom=karst-mine --titre="Jade Dragon Forge"
]]

-- Milieu de la fosse, et couches de roche de ses gradins, de bas en haut
local FX, FZ = -159, -85
local COUCHES = { "Slate", "Rock", "Salt", "Limestone", "Slate", "Rock" }

return {
	nom = "karst-mine",
	titre = "Jade Dragon Forge",
	titres = { "#f1ffe6", "#2fc78a" },
	emoji = "🐉",
	mode = "mine",
	fabrique = { numero = 3, paysage = "karst", relief = "piliers", version = 2 },
	graine = 707345,
	taille = 2048,
	mer = 0,
	tyroliennes = 2,
	grottes = 2,
	arches = 1,
	sousSol = "Limestone",
	solChemin = "Ground",
	bloc = "Limestone",
	forme = function(x, z, N)
		local tx, tz = N.tordre(x, z, 260, 46)
		local d = math.sqrt((tx - FX) ^ 2 + (tz - FZ) ^ 2)
		local h = 172 + N.collines(x, z, 260, 4, 1) * 14
		h -= N.marches((1 - N.lisse(70, 480, d)) * 160, 32, 0.72)
		h += (-24 - h) * (1 - N.lisse(88, 150, d))
		local loin = N.lisse(620, 900, math.sqrt((x + FX * 0.33) ^ 2 + (z + FZ * 0.33) ^ 2))
		h += loin * (30 + 44 * N.collines(tx, tz, 240, 4, 3))
		local px, pz = N.tordre(x, z, 90, 24, 5)
		local tour, ci, cj = 0, px // 170, pz // 170
		for i = ci - 1, ci + 1 do
			for j = cj - 1, cj + 1 do
				local ax, az = (i + 0.15 + 0.7 * N.hasard(i, j, 52)) * 170, (j + 0.15 + 0.7 * N.hasard(i, j, 53)) * 170
				local gros = 40 + 32 * N.hasard(i, j, 54)
				if ax * ax + az * az > 710 ^ 2 and N.hasard(i, j, 51) < 0.62 then
					local t = math.sqrt((px - ax) ^ 2 + (pz - az) ^ 2) / gros
					tour =
						math.max(tour, (90 + 180 * N.hasard(i, j, 55)) * (1 - 0.2 * t * t) * (1 - N.lisse(0.55, 1, t)))
				end
			end
		end
		-- vires : des paliers où la verdure s'accroche, puis les cannelures creusées par la pluie
		local decale = N.bruit(x, z, 230, 57) * 40 + N.bruit(x, z, 40, 58) * 8
		tour += (N.marches(tour + decale, 44, 0.68) - decale - tour) * 0.62 * N.lisse(8, 40, tour)
		tour += (N.cretes(tx, tz, 70, 3, 59) - 0.5) * 24 * N.lisse(20, 70, tour)
		h += tour
		return h
	end,
	matiere = function(x, z, h, pente, N)
		local v = N.bruit(x, z, 32, 7) + 0.5 * N.bruit(x, z, 12, 8)
		local creux = math.sqrt((x - FX) ^ 2 + (z - FZ) ^ 2)
		if creux < 455 + v * 16 then
			if pente > 0.5 then
				return COUCHES[math.floor(h / 9 + v) % #COUCHES + 1]
			end
			return if v > 0.3 then "Limestone" else "Grass"
		end
		if h < 3 + v * 2 then
			return if v > 0 then "Sand" else "Mud"
		end
		if pente > 1.8 + v * 0.36000000000000004 then
			return N.roche(x, z, h, "Limestone", "Slate", "Rock")
		elseif pente > 0.72 + v * 0.12 then
			return if h > 130 then "LeafyGrass" else "LeafyGrass"
		elseif h > 270 + v * 40 then
			return "LeafyGrass"
		end
		return if v > 0.42 then "LeafyGrass" elseif v < -0.7 then "Ground" else "Grass"
	end,
	mailleArbres = 25,
	nature = {
		flore = {
			{ "bananier", { Grass = 0.007, LeafyGrass = 0.022 } },
			{ "mousse", { LeafyGrass = 0.01, Limestone = 0.04 } },
		},
		fougere = { { 82, 126, 54 }, { 66, 108, 46 }, { 106, 146, 66 } },
		herbe = {
			couleurs = { { 106, 146, 66 }, { 88, 128, 56 }, { 134, 164, 82 } },
			fleurs = { { 250, 236, 240 }, { 238, 130, 150 }, { 250, 210, 90 } },
		},
		nenuphars = true,
		roche = { couleur = { 168, 168, 158 }, force = 0.7, lichen = { 118, 142, 88 } },
	},
	especes = {
		bambou = {
			matiere = "LeafyGrass",
			couleurTronc = { 138, 162, 82 },
			essence = "bambou",
			hauteur = { 26, 42 },
			port = "boule",
			rayon = { 6, 9 },
		},
		banian = {
			matiere = "Grass",
			nature = {
				H = 34,
				R = 20,
				bas = 0.4,
				feuillage = { couleurs = { { 86, 124, 58 }, { 70, 106, 50 }, { 108, 142, 70 } } },
				gros = 1.6,
			},
			couleurTronc = { 118, 102, 84 },
			essence = "jungle",
			hauteur = { 26, 38 },
			port = "boule",
			rayon = { 14, 21 },
		},
		feuillu = {
			matiere = "Sandstone",
			nature = { feuillage = { couleurs = { { 172, 186, 82 }, { 152, 168, 70 }, { 194, 202, 104 } } } },
			couleurTronc = { 102, 84, 66 },
			essence = "erable",
			hauteur = { 24, 38 },
			port = "boule",
			rayon = { 10, 15 },
		},
		geant = {
			matiere = "LeafyGrass",
			couleurTronc = { 104, 88, 70 },
			essence = "jungle",
			hauteur = { 32, 54 },
			port = "boule",
			rayon = { 12, 18 },
		},
		palmier = {
			couleurTronc = { 134, 112, 86 },
			essence = "palmier",
			hauteur = { 22, 36 },
			modele = "palmier",
			port = "pieces",
			rayon = { 10, 13 },
		},
	},
	foret = function(x, z, h, pente, N)
		if (x - FX) ^ 2 + (z - FZ) ^ 2 < 480 ^ 2 then
			return 0
		end
		local lisiere = 262 + N.bruit(x, z, 210, 18) * 90
		if h < 5 or pente > 0.95 or h > lisiere then
			return 0
		end
		if h < 15 + 5 * N.bruit(x, z, 60, 15) then
			return 0.42, "palmier"
		end
		if h < 150 and pente < 0.75 and N.bruit(x, z, 130, 31) > 0.26 then
			return 0.8, "bambou"
		end
		local bois = N.lisse(-0.45, 0.1, N.collines(x, z, 300, 3, 13))
			* 0.86
			* (1 - N.lisse(lisiere - 95, lisiere, h) * 0.9)
		local melange = N.collines(x, z, 170, 2, 14)
		if melange < -0.42 or N.bruit(x, z, 46, 17) > 0.36 then
			return bois, "feuillu"
		end
		return bois, if melange > 0.18 then "banian" else "geant"
	end,
	photos = {
		{ photo = { 72, 9, -485, -159, 24, -85, 60 } },
		{ photo = { 209, 60, 283, -159, 10, -85, 64 } },
		{ photo = { -309, 7, -355, -386, 15, -276, 56 } },
		{ photo = { -319, 17, 12, -319, 10, 80, 58 } },
	},
	affiche = {
		icone = { camera = { 72, 8.5, -485, -159, 24, -85, 50 }, sujets = { { "apprenti", 9.5, 0.8, -20 } } },
		miniature = {
			camera = { 72, 9, -485, -159, 24, -85, 60 },
			sujets = { { "apprenti", 13, 5, -24 }, { "heros", 12, -4, 22 } },
		},
	},
	lieux = {
		{
			nom = "Bourg des Mille Marches",
			cle = "depart",
			nomEn = "Thousand Steps Village",
			x = 458,
			z = 246,
			r = 84,
			y = 174,
			fixe = true,
			genre = "bourg",
			sol = "Pavement",
		},
		{
			nom = "Veine des bambous",
			cle = "filon1",
			nomEn = "Bamboo Vein",
			x = 330,
			z = -15,
			r = 34,
			fixe = true,
			genre = "filons",
			rang = 1,
		},
		{
			nom = "Gradin du tigre",
			cle = "filon2",
			nomEn = "Tiger Terrace",
			x = 20,
			z = -394,
			r = 34,
			fixe = true,
			genre = "filons",
			rang = 2,
		},
		{
			nom = "Jardin de jade",
			cle = "filon3",
			nomEn = "Jade Garden",
			x = -386,
			z = -276,
			r = 34,
			fixe = true,
			genre = "filons",
			rang = 3,
		},
		{
			nom = "Terrasse d'améthyste",
			cle = "filon4",
			nomEn = "Amethyst Terrace",
			x = -319,
			z = 80,
			r = 34,
			fixe = true,
			genre = "filons",
			rang = 4,
		},
		{
			nom = "Île de la perle",
			cle = "filon5",
			nomEn = "Pearl Isle",
			x = -159,
			z = -85,
			r = 34,
			y = 10,
			fixe = true,
			genre = "filons",
			rang = 5,
		},
	},
	largeurChemin = 9,
	chemins = {
		{
			"depart",
			{ 412, 82 },
			"filon1",
			{ 218, -252 },
			"filon2",
			{ -204, -408 },
			"filon3",
			{ -446, -65 },
			"filon4",
			{ -173, 107 },
			{ -71, 41 },
			"filon5",
		},
	},
	jeu = {
		minerais = {
			{ nom = "Étain", nomEn = "Tin", couleur = { 206, 212, 214 }, durete = 3, icone = "⚪", valeur = 4 },
			{
				nom = "Œil-de-tigre",
				nomEn = "Tiger's Eye",
				couleur = { 214, 140, 50 },
				durete = 9,
				icone = "🟠",
				valeur = 16,
			},
			{ nom = "Jade", nomEn = "Jade", couleur = { 70, 206, 136 }, durete = 26, icone = "🟢", valeur = 60 },
			{
				nom = "Améthyste",
				nomEn = "Amethyst",
				couleur = { 176, 92, 246 },
				durete = 80,
				icone = "🟣",
				valeur = 230,
			},
			{
				nom = "Perle de dragon",
				nomEn = "Dragon Pearl",
				couleur = { 255, 92, 96 },
				durete = 240,
				icone = "🐉",
				valeur = 900,
			},
		},
		objets = {
			{ "Dague", "Dagger" },
			{ "Épée droite", "Straight Sword" },
			{ "Hache de lune", "Moon Axe" },
			{ "Marteau", "Hammer" },
			{ "Bouclier de jade", "Jade Shield" },
		},
		qualites = {
			{ nom = "ordinaire", nomEn = "Common", chance = 55, fois = 1.6 },
			{ nom = "solide", nomEn = "Sturdy", chance = 27, fois = 2.4 },
			{ nom = "raffinée", nomEn = "Refined", chance = 12, fois = 4 },
			{ nom = "héroïque", nomEn = "Heroic", chance = 5, fois = 9 },
			{ nom = "LÉGENDAIRE", nomEn = "LEGENDARY", chance = 1, fois = 30 },
		},
	},
	monnaie = { nom = "Or", nomEn = "Gold", icone = "💰" },
	climat = { brume = 4, clair = 5, pluie = 3 },
	prenoms = { "Lan", "Minh", "Mai", "Bao", "Linh", "Quang", "Thuy", "Khoa", "Hoa", "Duc" },
	plantes = {
		{ "Citronnelle", "Lemongrass", { 186, 206, 110 } },
		{ "Fruit du dragon", "Dragon Fruit", { 236, 70, 130 } },
		{ "Racine de lotus", "Lotus Root", { 236, 222, 200 } },
		{ "Lotus de jade", "Jade Lotus", { 110, 230, 180 } },
	},
	faune = {
		{
			nom = "buffle",
			fr = "Buffle d'eau",
			en = "Water buffalo",
			bois = 1.2,
			couleur = { 84, 80, 80 },
			haut = 3.2,
			large = 0.6,
		},
		{
			nom = "cormoran",
			fr = "Cormoran",
			en = "Cormorant",
			oiseau = {
				bec = { 226, 176, 80 },
				corps = 1,
				cou = 1,
				couleur = { 34, 36, 40 },
				haut = 1.9,
				longBec = 0.7,
				pattes = { 40, 40, 42 },
				ventre = { 214, 210, 200 },
			},
			rare = 1,
		},
		{
			nom = "macaque",
			fr = "Macaque",
			en = "Macaque",
			cou = 0.16,
			couleur = { 166, 134, 100 },
			haut = 1.7,
			queue = 1.9,
			rare = 2,
			tete = 0.5,
		},
	},
	plume = { 240, 240, 236 },
	recit = {
		{
			"Mille marches, et une de plus",
			"A Thousand Steps, Plus One",
			"Duc compte les marches chaque jour en descendant. Ce matin, il y en avait mille une.",
			"Duc counts the steps every day on his way down. This morning there were one thousand and one.",
			"minerai",
			20,
			"Extrais %d minerais",
			"Mine %d ores",
		},
		{
			"Le bruit que fait le jade",
			"The Sound Jade Makes",
			"Le bon jade chante quand on le frappe. Le mauvais se tait. Hoa t'apprend à écouter.",
			"Good jade sings when you strike it. Bad jade stays quiet. Hoa teaches you to listen.",
			"forge",
			5,
			"Forge %d pièces",
			"Forge %d items",
		},
		{
			"Un souffle dans la grotte",
			"A Breath In The Cave",
			"L'air entre, puis il sort. Lentement. Khoa préfère que ce soit toi qui ailles voir.",
			"Air goes in, then it comes out. Slowly. Khoa would rather have you go and look.",
			"grotte",
			1,
			"Explore une grotte",
			"Explore a cave",
		},
		{
			"Un cadeau pour s'excuser",
			"A Gift To Say Sorry",
			"On a creusé dans son dos pendant cent ans. Le village prépare une commande un peu spéciale.",
			"We have been digging into its back for a hundred years. The village is preparing a rather special order.",
			"commande",
			1,
			"Livre une commande",
			"Deliver an order",
		},
		{
			"Rendre la perle",
			"Giving Back The Pearl",
			"Le dragon ne garde pas un trésor. Il en cherche un. Forge la monture, il apportera la lumière.",
			"The dragon is not guarding a treasure. It is looking for one. Forge the setting, it will bring the light.",
			"chef",
			1,
			"Forge une pièce héroïque ou mieux",
			"Forge a heroic item or better",
		},
	},
	page = {
		fr = "Mille marches vers le bas. Quelque chose respire au fond.\n\n🐉 Extrais {minerais} minerais, de l'étain à la Perle de dragon\n🔨 Forge boucliers de jade et haches de lune. La tienne sera-t-elle LÉGENDAIRE ?\n🌿 Descends des terrasses vertes jusqu'à une île sur un lac de jade\n👷 Engage des apprentis qui minent pour toi\n💥 Cassez ensemble des filons géants",
		en = "A thousand steps down. Something is breathing at the bottom.\n\n🐉 Mine {minerais} ores, from tin to the Dragon Pearl\n🔨 Forge jade shields and moon axes. Will yours be LEGENDARY?\n🌿 Walk green terraces down to an island on a jade lake\n👷 Hire apprentices who mine for you\n💥 Break giant veins together",
		contenu = "Le joueur casse des rochers et forge des objets. Aucun combat. La qualité d'une pièce forgée est tirée au sort, avec les chances affichées dans le jeu.",
		genre = "Simulation",
		joueurs = 12,
		pourquoi = "assez de monde pour les filons à plusieurs, sans file d'attente à la forge",
	},
	style = {
		lumiere = { 255, 188, 104 },
		accent = { 206, 62, 46 },
		bois = { 104, 74, 52 },
		mur = { 216, 202, 174 },
		murM = "WoodPlanks",
		murs = { { 216, 202, 174 }, { 188, 162, 126 } },
		pierre = { 166, 164, 154 },
		pierreM = "Limestone",
		toit = { 86, 112, 96 },
		toitM = "ClayRoofTiles",
		tour = "bois",
	},
	couleurs = {
		Cobblestone = { 154, 150, 136 },
		Grass = { 104, 142, 70 },
		Ground = { 134, 108, 80 },
		LeafyGrass = { 74, 112, 58 },
		Limestone = { 176, 176, 166 },
		Mud = { 92, 86, 64 },
		Pavement = { 158, 152, 138 },
		Rock = { 142, 142, 134 },
		Salt = { 58, 116, 86 },
		Sand = { 206, 192, 160 },
		Sandstone = { 172, 186, 92 },
		Slate = { 78, 92, 88 },
	},
	eau = { couleur = { 34, 128, 104 }, reflet = 0.6, transparence = 0.5, vague = 0.04, vitesse = 4 },
	lumiere = {
		ambiance = { 66, 66, 68 },
		atmosphere = {
			brume = 1.2,
			couleur = { 224, 232, 224 },
			decalage = 0.08,
			declin = { 206, 196, 160 },
			densite = 0.32,
			eblouissement = 0.4,
		},
		belle = 7.6,
		etalonnage = { contraste = 0.09, saturation = 0.08, teinte = { 250, 255, 246 } },
		exterieur = { 130, 130, 130 },
		heure = 7.6,
		latitude = 22,
		luminosite = 2.7,
		nuages = { couleur = { 255, 250, 244 }, couverture = 0.45, densite = 0.45 },
	},
}
