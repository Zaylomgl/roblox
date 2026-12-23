--[[ Blossom Lake Fishing : monde écrit par la fabrique (mondes/fabrique/), et libre d'être retouché.
	Le refaire : lune run mondes/fabriquer --paysage=cerisiers --mode=peche --relief=lac --graine=699180 --nom=cerisiers-peche --titre="Blossom Lake Fishing"
]]

-- { x, z, rayon, hauteur }, dans l'ordre des eaux de pêche
local ILES = {
	{ -237, 474, 325, 44 },
	{ -529, -54, 250, 84 },
	{ 334, 401, 265, 96 },
	{ -128, -533, 270, 108 },
	{ 466, -279, 285, 80 },
}
-- L'île la plus proche, et la distance à son rivage (1 = au bord)
local function PROCHE(x: number, z: number): (number, number)
	local mieux, ile = math.huge, 1
	for k, i in ILES do
		local d = math.sqrt((x - i[1]) ^ 2 + (z - i[2]) ^ 2) / i[3]
		if d < mieux then
			mieux, ile = d, k
		end
	end
	return ile, mieux
end

return {
	nom = "cerisiers-peche",
	titre = "Blossom Lake Fishing",
	titres = { "#fff4f8", "#ff7fb0" },
	emoji = "🎏",
	mode = "peche",
	fabrique = { numero = 2, paysage = "cerisiers", relief = "lac", version = 2 },
	graine = 699180,
	taille = 2560,
	mer = 0,
	tyroliennes = 0,
	moulin = true,
	grottes = 1,
	arches = 0,
	sousSol = "Rock",
	solChemin = "Ground",
	forme = function(x, z, N)
		local tx, tz = N.tordre(x, z, 260, 80)
		tx, tz = N.tordre(tx, tz, 90, 16, 4)
		local h = -46 + N.collines(x, z, 300, 3, 1) * 12
		for k, i in ILES do
			local d = math.sqrt((tx - i[1]) ^ 2 + (tz - i[2]) ^ 2) / i[3]
			local ile = 1 - N.lisse(0.35, 1.15, d)
			-- la colline se dresse côté large : le village regarde le lagon
			local c = math.sqrt((tx - i[1] * 1.2) ^ 2 + (tz - i[2] * 1.2) ^ 2) / i[3]
			local haut = i[4] * (0.5 + 0.7 * N.lisse(-0.2, 0.5, N.collines(x, z, 150, 4, 5 + k)))
			h = math.max(h, -46 + ile * 58 + N.lisse(0.72, 0.06, c) * ile * haut * 1.2)
		end
		local loin = math.sqrt(x * x + z * z) + 90 * N.collines(x, z, 420, 3, 8)
		h = math.max(h, -46 + N.lisse(900, 1200, loin) * (70 + 400 * N.cretes(tx, tz, 520, 5, 4)))
		return h
	end,
	matiere = function(x, z, h, pente, N, px, pz)
		local v = N.bruit(x, z, 32, 7) + 0.5 * N.bruit(x, z, 12, 8)
		local ile, bord = PROCHE(x, z)
		if bord < 1.15 and pente < 0.72 and h > 7 + v * 2 and h < 160 then
			if ile == 1 then
				return if v > 0.34 then "LeafyGrass" else "Grass"
			elseif ile == 2 then
				return if v > 0.34 then "Mud" else "Grass"
			elseif ile == 3 then
				return if v > 0.34 then "Grass" else "LeafyGrass"
			elseif ile == 4 then
				return if v > 0.34 then "Cobblestone" else "Grass"
			elseif ile == 5 then
				return if v > 0.34 then "LeafyGrass" else "Ground"
			end
		end
		if h < 3 + v * 2 then
			return if v > 0 then "Pavement" else "Mud"
		end
		if h > 260 and N.neige(x, z, h, pente, px, pz, 345) then
			return "Snow"
		end
		if pente > 1 + v * 0.2 then
			return N.roche(x, z, h, "Rock", "Slate", "Pavement")
		elseif pente > 0.72 + v * 0.12 then
			return if h > 130 then "Slate" else "Ground"
		elseif h > 270 + v * 40 then
			return "Slate"
		end
		return if v > 0.42 then "LeafyGrass" elseif v < -0.7 then "Sandstone" else "Grass"
	end,
	mailleArbres = 23,
	nature = {
		flore = {
			{ "tulipe", { Grass = 0.05 }, { couleur = { 146, 106, 214 }, seconde = { 250, 226, 120 } } },
			{ "mousse", { Grass = 0.01, LeafyGrass = 0.03, Rock = 0.03 } },
		},
		fougere = { { 104, 136, 62 }, { 90, 120, 56 }, { 128, 152, 74 } },
		herbe = {
			couleurs = { { 122, 144, 72 }, { 104, 128, 62 }, { 146, 162, 88 } },
			fleurs = { { 244, 186, 204 }, { 250, 240, 240 }, { 190, 150, 214 } },
		},
		nenuphars = true,
		roche = { couleur = { 126, 124, 122 }, force = 0.5, lichen = { 140, 152, 104 } },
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
		cerisier = {
			matiere = "LeafyGrass",
			nature = {
				R = 15,
				feuillage = {
					forme = "dent",
					couleurs = { { 238, 160, 186 }, { 228, 138, 168 }, { 246, 190, 208 } },
					large = 0.5,
					long = 0.12,
					nombre = 300,
					tige = { 92, 64, 60 },
				},
			},
			couleurTronc = { 86, 64, 60 },
			essence = "erable",
			hauteur = { 24, 38 },
			port = "boule",
			rayon = { 11, 17 },
		},
		cerisierBlanc = {
			matiere = "Limestone",
			nature = {
				feuillage = {
					forme = "dent",
					couleurs = { { 246, 220, 226 }, { 238, 204, 214 }, { 250, 236, 238 } },
					large = 0.5,
					long = 0.12,
					nombre = 300,
					tige = { 92, 64, 60 },
				},
			},
			couleurTronc = { 92, 72, 66 },
			essence = "erable",
			hauteur = { 22, 34 },
			port = "boule",
			rayon = { 10, 15 },
		},
		erableVert = {
			matiere = "Grass",
			nature = { feuillage = { couleurs = { { 128, 156, 70 }, { 108, 138, 62 }, { 150, 172, 84 } } } },
			couleurTronc = { 96, 78, 64 },
			essence = "erable",
			hauteur = { 26, 42 },
			port = "boule",
			rayon = { 11, 16 },
		},
		pin = {
			matiere = "Mud",
			couleurTronc = { 92, 70, 54 },
			essence = "epicea",
			hauteur = { 34, 58 },
			port = "cone",
			rayon = { 8, 12 },
		},
	},
	foret = function(x, z, h, pente, N)
		local ile, bord = PROCHE(x, z)
		if bord < 1.15 then
			if pente > 0.85 or h < 5 then
				return 0
			end
			local bois = 0.2 + 0.6 * N.lisse(-0.2, 0.3, N.collines(x, z, 130, 3, 13))
			local autre = N.hasard(x, z, 9) < 0.36
			if ile == 1 then
				return bois * 1, if autre then "cerisierBlanc" else "cerisier"
			elseif ile == 2 then
				return bois * 0.8, if autre then "cerisierBlanc" else "erableVert"
			elseif ile == 3 then
				return bois * 1, if autre then "cerisier" else "cerisierBlanc"
			elseif ile == 4 then
				return bois * 1, if autre then "erableVert" else "pin"
			elseif ile == 5 then
				return bois * 0.7, if autre then "cerisier" else "pin"
			end
		end
		local lisiere = 262 + N.bruit(x, z, 210, 18) * 90
		if h < 7 or pente > 0.95 or h > lisiere then
			return 0
		end
		if h < 150 and pente < 0.75 and N.bruit(x, z, 130, 31) > 0.26 then
			return 0.8, "bambou"
		end
		local bois = N.lisse(-0.35, 0.2, N.collines(x, z, 300, 3, 13))
			* 0.88
			* (1 - N.lisse(lisiere - 95, lisiere, h) * 0.9)
		local melange = N.collines(x, z, 170, 2, 14)
		if h > 170 + 40 * melange then
			return bois, "pin"
		end
		if melange < -0.42 or N.bruit(x, z, 46, 17) > 0.36 then
			return bois, "erableVert"
		end
		return bois, if melange > 0.18 then "cerisierBlanc" else "cerisier"
	end,
	photos = {
		{ photo = { -17, 9, 176, -191, 12, 383, 58 } },
		{ photo = { 144, 95, 442, -191, 10, 383, 58 } },
		{ photo = { -453, 7, 17, -449, 15, -46, 56 } },
		{ photo = { -37, 60, -250, -106, 10, -440, 58 } },
	},
	affiche = {
		icone = {
			camera = { -17, 7, 176, -191, 12, 383, 50 },
			sujets = { { "monstre", 40, 5, 0 }, { "poisson5", 11, -3, 58, 4.6 } },
		},
		miniature = {
			camera = { -17, 9, 176, -191, 12, 383, 58 },
			sujets = { { "monstre", 60, 14, 0 }, { "poisson4", 12, -4.5, 60, 5 }, { "poisson5", 15, -8, 70, 7 } },
		},
	},
	lieux = {
		{
			nom = "Port des Pétales",
			cle = "depart",
			nomEn = "Petal Harbor",
			x = -191,
			z = 383,
			r = 80,
			y = 10,
			genre = "port",
			rang = 1,
			sol = "Cobblestone",
		},
		{
			nom = "Anse des roseaux",
			cle = "eau2",
			nomEn = "Reed Cove",
			x = -449,
			z = -46,
			r = 42,
			y = 10,
			genre = "ponton",
			rang = 2,
		},
		{
			nom = "Ponton de la lune",
			cle = "eau3",
			nomEn = "Moon Pier",
			x = 284,
			z = 341,
			r = 42,
			y = 10,
			genre = "ponton",
			rang = 3,
		},
		{
			nom = "Ponton des brumes",
			cle = "eau4",
			nomEn = "Misty Pier",
			x = -106,
			z = -440,
			r = 42,
			y = 10,
			genre = "ponton",
			rang = 4,
		},
		{
			nom = "Fosse du dragon",
			cle = "eau5",
			nomEn = "Dragon's Deep",
			x = 399,
			z = -239,
			r = 42,
			y = 10,
			genre = "ponton",
			rang = 5,
		},
	},
	largeurChemin = 8,
	chemins = {
		{
			"depart",
			{ -414, 227 },
			"eau2",
			{ -355, -317 },
			"eau4",
			{ 183, -438 },
			"eau5",
			{ 432, 66 },
			"eau3",
			{ 52, 473 },
			"depart",
		},
	},
	jeu = {
		canne = { 0, 2, 4, 6, 8 },
		eaux = {
			{
				poissons = {
					{ "Ayu", "Sweetfish" },
					{ "Carpe commune", "Common Carp" },
					{ "Poisson rouge", "Goldfish" },
					{ "Koï tricolore", "Tricolor Koi" },
					{ "Esprit du lac", "Lake Spirit" },
				},
				valeur = 5,
			},
			{
				poissons = {
					{ "Loche", "Loach" },
					{ "Écrevisse", "Crayfish" },
					{ "Anguille", "Eel" },
					{ "Poisson-chat géant", "Giant Catfish" },
					{ "Koï d'argent", "Silver Koi" },
				},
				valeur = 16,
			},
			{
				poissons = {
					{ "Éperlan", "Smelt" },
					{ "Truite arc-en-ciel", "Rainbow Trout" },
					{ "Omble tacheté", "Spotted Char" },
					{ "Saumon cerisier", "Cherry Salmon" },
					{ "Carpe de lune", "Moon Carp" },
				},
				valeur = 48,
			},
			{
				poissons = {
					{ "Gobie", "Goby" },
					{ "Perche soleil", "Sunfish" },
					{ "Brochet", "Pike" },
					{ "Esturgeon", "Sturgeon" },
					{ "Tortue millénaire", "Thousand-Year Turtle" },
				},
				valeur = 150,
			},
			{
				poissons = {
					{ "Poisson de verre", "Glassfish" },
					{ "Lotte", "Burbot" },
					{ "Silure noir", "Black Catfish" },
					{ "Salamandre géante", "Giant Salamander" },
					{ "Dragon d'eau", "Water Dragon" },
				},
				valeur = 480,
			},
		},
		monstre = { nom = "Dragon au chapeau rouge", emoji = "🐉", nomEn = "Red Hat Dragon", genre = "dragon" },
		raretes = {
			{ nom = "Commun", nomEn = "Common", chance = 60, couleur = { 200, 214, 220 }, fois = 1 },
			{ nom = "Peu commun", nomEn = "Uncommon", chance = 26, couleur = { 120, 220, 140 }, fois = 2.5 },
			{ nom = "Rare", nomEn = "Rare", chance = 10, couleur = { 100, 170, 255 }, fois = 7 },
			{ nom = "Épique", nomEn = "Epic", chance = 3.4, couleur = { 200, 130, 255 }, fois = 22 },
			{ nom = "Légendaire", nomEn = "Legendary", chance = 0.6, couleur = { 255, 200, 80 }, fois = 120 },
		},
	},
	monnaie = { nom = "Perles", nomEn = "Pearls", icone = "🐚" },
	climat = { brume = 2, clair = 6, nuageux = 2, pluie = 2 },
	prenoms = { "Sakura", "Haruto", "Momo", "Kaito", "Yuna", "Daichi", "Rin", "Asahi", "Nanami", "Shun" },
	plantes = {
		{ "Pousse de bambou", "Bamboo Shoot", { 186, 206, 120 } },
		{ "Feuille de shiso", "Shiso Leaf", { 120, 70, 120 } },
		{ "Prune ume", "Ume Plum", { 226, 130, 120 } },
		{ "Fleur d'argent", "Silver Blossom", { 240, 236, 255 } },
	},
	faune = {
		{ nom = "sika", fr = "Cerf sika", en = "Sika deer", bois = 1.8, couleur = { 176, 122, 80 }, haut = 3.6 },
		{
			nom = "aigrette",
			fr = "Grande aigrette",
			en = "Great egret",
			oiseau = {
				bec = { 236, 186, 60 },
				corps = 0.9,
				cou = 1.8,
				couleur = { 248, 248, 248 },
				haut = 2.8,
				longBec = 0.9,
				pattes = { 40, 40, 44 },
			},
			rare = 1,
		},
		{
			nom = "renard_roux",
			fr = "Renard roux",
			en = "Red fox",
			cou = 0.25,
			couleur = { 214, 112, 52 },
			haut = 1.7,
			queue = 1.8,
			rare = 2,
			tete = 0.42,
		},
	},
	plume = { 240, 236, 236 },
	recit = {
		{
			"Le bouchon de grand-père",
			"Grandpa's Float",
			"Haruto a perdu le flotteur rouge de son grand-père. Un poisson s'en sert comme chapeau, dit-il.",
			"Haruto lost his grandpa's red float. A fish is wearing it as a hat, or so he says.",
			"poisson",
			10,
			"Pêche %d poissons",
			"Catch %d fish",
		},
		{
			"Le pique-nique des fleurs",
			"The Blossom Picnic",
			"Quand les pétales tombent, tout le port mange sous les arbres. Il ne manque que le plat chaud.",
			"When the petals fall, the whole harbor eats under the trees. Only the hot dish is missing.",
			"plat",
			1,
			"Cuisine un plat près d'un feu",
			"Cook a dish by a fire",
		},
		{
			"Des larmes au fond",
			"Tears At The Bottom",
			"Rin raconte que le dragon du lac pleurait des perles. Elle voudrait savoir pourquoi il s'est arrêté.",
			"Rin says the lake dragon used to cry pearls. She would like to know why he stopped.",
			"perle",
			3,
			"Plonge et ramasse %d perles",
			"Dive and collect %d pearls",
		},
		{
			"Un reflet qui ne bouge pas",
			"A Reflection That Stays Still",
			"L'eau tremble, la lune tremble, mais une ombre reste immobile. Et elle porte un chapeau rouge.",
			"The water ripples, the moon ripples, but one shadow stays still. And it is wearing a red hat.",
			"rare",
			1,
			"Pêche un poisson épique ou mieux",
			"Catch an epic fish or better",
		},
		{
			"Le lac te connaît",
			"The Lake Knows You",
			"Le flotteur est revenu tout seul, posé sur le ponton. Avec un pétale dedans, bien plié.",
			"The float came back on its own, sitting on the pier. With a petal inside, neatly folded.",
			"poisson",
			60,
			"Pêche %d poissons en tout",
			"Catch %d fish in total",
		},
	},
	page = {
		fr = "Des pétales roses sur l'eau. Quelque chose de gros dessous.\n\n🎏 Attrape {especes} espèces dans {eaux} eaux autour du lac en fleurs\n🐉 Croise l'Esprit du lac, la Carpe de lune et le Dragon d'eau\n🌸 Suis les longs ponts d'île en île\n🍲 Cueille des plantes et cuisine-les au coin du feu avec tes amis\n🏆 Gagne les concours de pêche du Port des Pétales",
		en = "Pink petals on the water. Something big underneath.\n\n🎏 Catch {especes} species in {eaux} waters around the blossom lake\n🐉 Meet the Lake Spirit, the Moon Carp and the Water Dragon\n🌸 Walk the long bridges from island to island\n🍲 Pick wild plants and cook them by the fire with friends\n🏆 Win fishing contests at Petal Harbor",
		contenu = "Pêche et navigation. Un monstre marin de dessin animé se combat à plusieurs, sans sang.",
		genre = "Simulation",
		joueurs = 12,
		pourquoi = "les pontons et le monstre marin se partagent bien à une dizaine",
	},
	style = {
		lumiere = { 255, 190, 120 },
		accent = { 196, 52, 44 },
		bois = { 92, 58, 46 },
		mur = { 238, 230, 214 },
		murM = "Plaster",
		murs = { { 238, 230, 214 }, { 226, 214, 194 } },
		pierre = { 140, 136, 130 },
		pierreM = "Cobblestone",
		toit = { 92, 94, 108 },
		toitM = "ClayRoofTiles",
		tour = "bois",
	},
	couleurs = {
		Cobblestone = { 142, 136, 130 },
		Grass = { 122, 142, 76 },
		Ground = { 128, 102, 80 },
		LeafyGrass = { 232, 168, 188 },
		Limestone = { 206, 198, 190 },
		Mud = { 82, 92, 66 },
		Pavement = { 148, 144, 138 },
		Rock = { 122, 120, 120 },
		Sandstone = { 216, 188, 176 },
		Slate = { 98, 100, 108 },
		Snow = { 242, 242, 248 },
	},
	eau = { couleur = { 62, 118, 126 }, reflet = 0.7, transparence = 0.55, vague = 0.05, vitesse = 5 },
	lumiere = {
		ambiance = { 66, 66, 68 },
		atmosphere = {
			brume = 1.9,
			couleur = { 244, 222, 226 },
			decalage = 0.08,
			declin = { 220, 164, 160 },
			densite = 0.32,
			eblouissement = 0.4,
		},
		belle = 8.2,
		etalonnage = { contraste = 0.09, saturation = 0.08, teinte = { 255, 247, 246 } },
		exterieur = { 130, 130, 130 },
		heure = 8.2,
		latitude = 30,
		luminosite = 2.8,
		nuages = { couleur = { 255, 250, 244 }, couverture = 0.45, densite = 0.45 },
	},
}
