--[[ Survive The Misty Moor : monde écrit par la fabrique (mondes/fabrique/), et libre d'être retouché.
	Le refaire : lune run mondes/fabriquer --paysage=landes --mode=nuits --relief=clairiere --graine=575526 --nom=landes-nuits --titre="Survive The Misty Moor"
]]

return {
	nom = "landes-nuits",
	titre = "Survive The Misty Moor",
	titres = { "#f4f0ff", "#8f7bea" },
	emoji = "🗿",
	mode = "nuits",
	fabrique = { numero = 4, paysage = "landes", relief = "clairiere", version = 1 },
	graine = 575526,
	taille = 2048,
	mer = 0,
	tyroliennes = 0,
	grottes = 1,
	arches = 1,
	sousSol = "Rock",
	solChemin = "Ground",
	ravines = { taille = 150, bas = 60, force = 30, haut = 160 },
	forme = function(x, z, N)
		local tx, tz = N.tordre(x, z, 320, 80)
		local d = math.sqrt(x * x + z * z)
		local h = 26 + N.collines(tx, tz, 340, 5, 1) * 28
		h += N.cretes(tx, tz, 420, 4, 2) * 42 * N.lisse(160, 420, d)
		h += N.lisse(780, 1000, d) * (70 + 160 * N.cretes(x, z, 300, 4, 5))
		h = math.max(h, 7)
		local lac = math.sqrt((tx - 180) ^ 2 + ((tz - -440) * 1.15) ^ 2) + 40 * N.collines(x, z, 180, 2, 6)
		return h + (-18 - h) * (1 - N.lisse(120, 120 + 120, lac))
	end,
	matiere = function(x, z, h, pente, N)
		local v = N.bruit(x, z, 32, 7) + 0.5 * N.bruit(x, z, 12, 8)
		if h < 3 + v * 2 then
			return if v > 0 then "Pavement" else "Mud"
		end
		if N.collines(x, z, 210, 3, 21) > 0.02 + v * 0.25 and pente < 0.7 then
			return "LeafyGrass"
		end
		if pente > 1.05 + v * 0.2 then
			return if v > 0.2 then "Rock" else "Slate"
		elseif pente > 0.75 then
			return "Slate"
		end
		return if v > 0.42 then "LeafyGrass" elseif v < -0.7 then "Mud" else "Grass"
	end,
	mailleArbres = 23,
	nature = {
		fougere = { { 95, 83, 41 }, { 78, 73, 37 }, { 111, 96, 50 } },
		herbe = {
			couleurs = { { 105, 102, 58 }, { 89, 90, 50 }, { 121, 115, 71 } },
			epis = { 138, 118, 81 },
			fleurs = { { 127, 81, 130 }, { 145, 104, 151 }, { 175, 167, 175 } },
			hauteur = 2.2,
		},
		massif = {
			couleurs = { { 68, 71, 46 }, { 59, 62, 41 }, { 80, 78, 53 } },
			fleurs = { { 130, 77, 124 }, { 112, 62, 108 }, { 148, 99, 141 } },
			hauteur = 1.7,
			sol = "LeafyGrass",
		},
		roche = { couleur = { 92, 92, 89 }, force = 0.8, lichen = { 132, 130, 92 } },
	},
	especes = {
		bouleau = {
			matiere = "Grass",
			nature = { feuillage = { couleurs = { { 108, 117, 55 }, { 93, 104, 46 }, { 126, 130, 68 } } } },
			couleurTronc = { 160, 157, 151 },
			essence = "bouleau",
			hauteur = { 24, 38 },
			port = "boule",
			rayon = { 7, 11 },
			tronc = "Limestone",
		},
		pin = {
			matiere = "Sandstone",
			nature = { feuillage = { couleurs = { { 56, 74, 49 }, { 47, 65, 44 }, { 71, 86, 55 } } } },
			couleurTronc = { 95, 62, 46 },
			essence = "epicea",
			hauteur = { 30, 54 },
			port = "cone",
			rayon = { 8, 12 },
		},
		sorbier = {
			matiere = "Ground",
			nature = { feuillage = { couleurs = { { 148, 71, 38 }, { 132, 58, 34 }, { 160, 93, 49 } } } },
			couleurTronc = { 77, 67, 58 },
			essence = "erable",
			hauteur = { 18, 28 },
			port = "boule",
			rayon = { 8, 12 },
		},
	},
	foret = function(x, z, h, pente, N)
		if h < 7 or pente > 0.95 or h > 330 then
			return 0
		end
		local bois = N.lisse(-0.55, 0, N.collines(x, z, 300, 3, 13)) * 0.94 * (1 - N.lisse(250, 330, h))
		local melange = N.collines(x, z, 170, 2, 14)
		if melange < -0.42 or N.bruit(x, z, 46, 17) > 0.36 then
			return bois, "sorbier"
		end
		return bois, if melange > 0.18 then "bouleau" else "pin"
	end,
	photos = {
		{ photo = { 40, 7, 74, 0, 15, 0, 56 } },
		{ photo = { -128, 17, 334, -128, 10, 256, 58 } },
		{ photo = { -545, 7, -56, -576, 15, -128, 56 } },
		{ photo = { -91, 17, -290, -32, 10, -256, 58 } },
	},
	affiche = {
		icone = { camera = { 40, 5, 74, 0, 15, 0, 50 }, sujets = { { "bete", 25, 4, -20 }, { "torche", 12, -4, 0 } } },
		miniature = {
			camera = { 40, 6, 74, 0, 15, 0, 56 },
			sujets = {
				{ "bete", 27, 10, 0 },
				{ "torche", 12, -1, 0 },
				{ "campeur1", 14, -6, 150 },
				{ "heros", 12, 3, 165 },
			},
		},
	},
	lieux = {
		{
			nom = "Le Feu de la lande",
			cle = "depart",
			nomEn = "The Moor Fire",
			x = 0,
			z = 0,
			r = 62,
			fixe = true,
			genre = "feu",
			sol = "Ground",
		},
		{
			nom = "Ponton du loch",
			cle = "belvedere",
			nomEn = "Loch Pier",
			x = -352,
			z = 64,
			r = 30,
			butin = 2,
			fixe = true,
			genre = "belvedere",
		},
		{
			nom = "Château sans toit",
			cle = "ruines",
			nomEn = "Roofless Castle",
			x = -416,
			z = 288,
			r = 48,
			butin = 3,
			fixe = true,
			genre = "ruines",
		},
		{
			nom = "Chapelle grise",
			cle = "eglise",
			nomEn = "Gray Chapel",
			x = -128,
			z = 256,
			r = 44,
			campeur = 2,
			fixe = true,
			genre = "eglise",
		},
		{
			nom = "Les Dormeurs",
			cle = "pierres",
			nomEn = "The Sleepers",
			x = 224,
			z = 416,
			r = 36,
			campeur = 3,
			fixe = true,
			genre = "pierres",
		},
		{
			nom = "Camp des randonneurs",
			cle = "camp",
			nomEn = "Hikers' Camp",
			x = -64,
			z = 608,
			r = 38,
			butin = 4,
			fixe = true,
			genre = "camp",
		},
		{
			nom = "Village vide",
			cle = "hameau",
			nomEn = "Empty Village",
			x = -576,
			z = -128,
			r = 60,
			campeur = 4,
			fixe = true,
			genre = "hameau",
		},
		{
			nom = "Phare éteint",
			cle = "phare",
			nomEn = "Dark Lighthouse",
			x = -32,
			z = -256,
			r = 34,
			campeur = 1,
			fixe = true,
			genre = "phare",
		},
		{
			nom = "Hutte du berger",
			cle = "cabane",
			nomEn = "Shepherd's Hut",
			x = 128,
			z = 224,
			r = 32,
			butin = 1,
			fixe = true,
			genre = "cabane",
		},
	},
	largeurChemin = 5,
	chemins = {
		{ "depart", "cabane", "pierres", { 192, 480 }, "camp", { -128, 448 }, "eglise" },
		{ "eglise", "ruines", "belvedere", { -512, -32 }, "hameau", { -320, -256 }, "phare", "depart" },
	},
	jeu = { jour = 100, nuit = 80, rodeur = "veilleur" },
	reliques = 0,
	monnaie = { nom = "Lueurs", nomEn = "Embers", icone = "🕯️" },
	climat = { brume = 3, clair = 5, nuageux = 2, pluie = 3 },
	prenoms = { "Isla", "Callum", "Morag", "Ewan", "Aileen", "Rory", "Skye", "Fergus", "Mairi", "Angus" },
	plantes = {
		{ "Bruyère", "Heather", { 172, 110, 176 } },
		{ "Chardon", "Thistle", { 150, 90, 190 } },
		{ "Mûre", "Blackberry", { 70, 40, 90 } },
		{ "Trèfle blanc de lune", "Moon Clover", { 226, 244, 226 } },
	},
	faune = {
		{ nom = "cerf_rouge", fr = "Cerf élaphe", en = "Red deer", bois = 2.8, couleur = { 148, 92, 60 }, haut = 4 },
		{
			nom = "lagopede_ecosse",
			fr = "Lagopède d'Écosse",
			en = "Red grouse",
			oiseau = {
				bec = { 60, 52, 50 },
				corps = 0.95,
				cou = 0.3,
				couleur = { 122, 66, 46 },
				haut = 1.2,
				longBec = 0.3,
				pattes = { 200, 194, 184 },
			},
			rare = 1,
		},
		{
			nom = "vache_highland",
			fr = "Vache des Highlands",
			en = "Highland cow",
			bois = 1.4,
			cou = 0.2,
			couleur = { 186, 104, 52 },
			haut = 3,
			large = 0.62,
			rare = 2,
			tete = 0.55,
		},
	},
	plume = { 70, 62, 56 },
	recit = {
		{
			"La route a disparu",
			"The Road Is Gone",
			"La brume est montée d'un coup. Derrière nous, plus de route. Devant, un feu que personne n'a allumé.",
			"The mist rolled in all at once. Behind us, no more road. Ahead, a fire that nobody lit.",
			"buche",
			12,
			"Ramasse %d bûches",
			"Collect %d logs",
		},
		{
			"Neuf pierres hier",
			"Nine Stones Yesterday",
			"Morag les a comptées deux fois. Hier, neuf pierres debout. Ce soir, huit.",
			"Morag counted them twice. Yesterday, nine standing stones. Tonight, eight.",
			"nuit",
			1,
			"Survis à une nuit",
			"Survive one night",
		},
		{
			"Un mur contre un mur",
			"A Wall Against A Wall",
			"Fergus dit qu'un bon mur arrête tout. Rory fait remarquer que ce qui marche là-bas est un mur.",
			"Fergus says a good wall stops anything. Rory points out that the thing walking over there is a wall.",
			"construction",
			1,
			"Bâtis une défense",
			"Build a defense",
		},
		{
			"Quatre sacs au sec",
			"Four Dry Backpacks",
			"Quatre sacs à dos, bien rangés sous un rocher. Quelqu'un les a mis à l'abri de la pluie.",
			"Four backpacks, neatly lined up under a rock. Someone moved them out of the rain.",
			"campeur",
			2,
			"Sauve %d campeurs",
			"Rescue %d campers",
		},
		{
			"Le Veilleur",
			"The Watcher",
			"Il ne chassait personne. Il ramenait les égarés vers la lumière, mais ses mains sont trop lourdes.",
			"It was never hunting. It was walking lost people back to the light, but its hands are far too heavy.",
			"nuit",
			6,
			"Survis à %d nuits en tout",
			"Survive %d nights in total",
		},
	},
	page = {
		fr = "Hier, il y avait neuf pierres debout. Ce soir, il y en a huit.\n\n🔥 Nourris le feu avant que la brume se referme\n🗿 Quelque chose en pierre marche sur la lande. Reste dans la lumière\n🎒 Sauve {campeurs} randonneurs perdus\n🛡️ Choisis un rôle : Bûcheron, Soigneur, Éclaireur ou Gardien\n🔨 Construisez des défenses ensemble et survivez à la nuit",
		en = "Yesterday there were nine standing stones. Tonight there are eight.\n\n🔥 Feed the fire before the mist closes in\n🗿 Something made of stone is walking on the moor. Stay in the light\n🎒 Rescue {campeurs} lost hikers\n🛡️ Pick a role: Lumberjack, Medic, Scout or Guard\n🔨 Build defenses together and survive the night",
		contenu = "Ambiance sombre. Une créature imaginaire (un géant de pierre) poursuit les joueurs la nuit et peut les mettre à terre. Peur légère, pas de sang, pas d'arme à feu. À déclarer dans la partie « peur » du questionnaire.",
		genre = "Survival",
		joueurs = 8,
		pourquoi = "un petit groupe qui s'entraide ; au-delà, le feu devient trop facile à nourrir",
	},
	style = {
		lumiere = { 255, 192, 112 },
		accent = { 44, 92, 142 },
		bois = { 84, 64, 50 },
		mur = { 226, 222, 210 },
		murM = "Cobblestone",
		murs = { { 226, 222, 210 }, { 196, 190, 176 } },
		pierre = { 130, 130, 126 },
		pierreM = "Cobblestone",
		toit = { 92, 88, 84 },
		toitM = "RoofShingles",
	},
	couleurs = {
		Cobblestone = { 96, 95, 90 },
		Grass = { 87, 96, 55 },
		Ground = { 83, 68, 53 },
		LeafyGrass = { 110, 77, 105 },
		Limestone = { 152, 149, 144 },
		Mud = { 68, 62, 44 },
		Pavement = { 104, 101, 93 },
		Rock = { 86, 86, 84 },
		Sandstone = { 53, 70, 46 },
		Slate = { 68, 71, 73 },
	},
	eau = { couleur = { 19, 40, 52 }, reflet = 0.85, transparence = 0.25, vague = 0.07, vitesse = 6 },
	lumiere = {
		ambiance = { 64, 62, 74 },
		atmosphere = {
			brume = 2.1,
			couleur = { 196, 168, 164 },
			decalage = 0.08,
			declin = { 214, 126, 92 },
			densite = 0.42,
			eblouissement = 0.4,
		},
		belle = 17,
		etalonnage = { contraste = 0.12, saturation = 0.08, teinte = { 255, 242, 236 } },
		exterieur = { 124, 116, 130 },
		heure = 17,
		latitude = 42,
		luminosite = 2.2,
		nuages = { couleur = { 232, 200, 190 }, couverture = 0.55, densite = 0.45 },
	},
}
