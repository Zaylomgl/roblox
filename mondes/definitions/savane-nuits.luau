--[[ Survive The Ember Lion : monde écrit par la fabrique (mondes/fabrique/), et libre d'être retouché.
	Le refaire : lune run mondes/fabriquer --paysage=savane --mode=nuits --relief=clairiere --graine=699806 --nom=savane-nuits --titre="Survive The Ember Lion"
]]

return {
	nom = "savane-nuits",
	titre = "Survive The Ember Lion",
	titres = { "#fff0c0", "#ff8f2e" },
	emoji = "🦁",
	mode = "nuits",
	fabrique = { numero = 6, paysage = "savane", relief = "clairiere", version = 2 },
	graine = 699806,
	taille = 2048,
	mer = 0,
	tyroliennes = 0,
	grottes = 2,
	arches = 1,
	sousSol = "Sandstone",
	solChemin = "Ground",
	bloc = "Sandstone",
	ravines = { taille = 180, bas = 60, force = 40, haut = 160 },
	falaises = { force = 0.55, pas = 32 },
	forme = function(x, z, N)
		local tx, tz = N.tordre(x, z, 300, 80)
		local d = math.sqrt(x * x + z * z)
		local h = 26 + N.collines(tx, tz, 320, 5, 1) * 26
		h += N.cretes(tx, tz, 420, 4, 2) * 38 * N.lisse(160, 420, d)
		h += N.lisse(780, 1000, d) * (70 + 150 * N.cretes(x, z, 300, 4, 5))
		h = math.max(h, 7)
		local lac = math.sqrt((tx - -280) ^ 2 + ((tz - -400) * 1.2) ^ 2) + 40 * N.collines(x, z, 180, 2, 6)
		return h + (-18 - h) * (1 - N.lisse(150, 150 + 120, lac))
	end,
	matiere = function(x, z, h, pente, N)
		local v = N.bruit(x, z, 32, 7) + 0.5 * N.bruit(x, z, 12, 8)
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
	mailleArbres = 28,
	nature = {
		champignons = false,
		flore = {
			{ "termitiere", { Grass = 0.0022, LeafyGrass = 0.0015 } },
			{ "aloes", { Grass = 0.006, LeafyGrass = 0.012 } },
		},
		fougere = { { 134, 117, 59 }, { 119, 105, 53 }, { 150, 131, 72 } },
		herbe = {
			couleurs = { { 156, 129, 66 }, { 139, 114, 56 }, { 172, 147, 83 } },
			epis = { 176, 151, 94 },
			fleurs = { { 190, 176, 133 }, { 176, 94, 47 }, { 187, 156, 70 } },
			hauteur = 2.6,
		},
		roche = { couleur = { 137, 87, 64 }, force = 0.25, lichen = { 129, 111, 67 } },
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
					couleurs = { { 100, 111, 48 }, { 86, 98, 42 }, { 117, 123, 59 } },
					large = 0.4,
					long = 0.12,
					nombre = 280,
				},
				fourche = 0.42,
				gros = 0.8,
				masses = 11,
			},
			couleurTronc = { 87, 67, 50 },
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
					couleurs = { { 139, 119, 50 }, { 125, 106, 44 }, { 154, 134, 64 } },
					large = 0.4,
					long = 0.12,
					nombre = 280,
				},
				fourche = 0.4,
				gros = 0.8,
				masses = 9,
			},
			couleurTronc = { 92, 70, 51 },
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
				feuillage = { couleurs = { { 97, 108, 51 }, { 83, 95, 45 }, { 114, 122, 62 } } },
				fourche = 0.6,
				gros = 2.6,
				masse = 0.34,
				masses = 9,
			},
			couleurTronc = { 122, 100, 84 },
			essence = "jungle",
			hauteur = { 30, 42 },
			port = "boule",
			rayon = { 11, 15 },
		},
		mort = {
			matiere = "Ground",
			nature = { ecorce = { couleur = { 111, 92, 76 } } },
			couleurTronc = { 111, 92, 76 },
			essence = "mort",
			hauteur = { 16, 28 },
			port = "boule",
			rayon = { 6, 10 },
		},
		palmier = {
			couleurTronc = { 105, 84, 62 },
			essence = "palmier",
			hauteur = { 20, 32 },
			modele = "palmier",
			port = "pieces",
			rayon = { 9, 12 },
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
		local bois = N.lisse(-0.55, 0, N.collines(x, z, 300, 3, 13))
			* 0.94
			* (1 - N.lisse(lisiere - 95, lisiere, h) * 0.9)
		if N.hasard(x, z, 9) < 0.06 then
			return bois, "mort"
		end
		local melange = N.collines(x, z, 170, 2, 14)
		if melange < -0.42 or N.bruit(x, z, 46, 17) > 0.36 then
			return bois, "baobab"
		end
		return bois, if melange > 0.18 then "acaciaDore" else "acacia"
	end,
	photos = {
		{ photo = { -109, 7, -161, 0, 15, 0, 56 } },
		{ photo = { -379, 17, 382, -320, 10, 416, 58 } },
		{ photo = { 83, 95, -589, 192, 10, -288, 58 } },
		{ photo = { 515, 7, 156, 576, 15, 128, 56 } },
	},
	affiche = {
		icone = {
			camera = { -109, 5, -161, 0, 15, 0, 50 },
			sujets = { { "bete", 25, -4, 20 }, { "torche", 12, 4, 0 } },
		},
		miniature = {
			camera = { -109, 6, -161, 0, 15, 0, 56 },
			sujets = {
				{ "bete", 27, -10, 0 },
				{ "torche", 12, 1, 0 },
				{ "campeur1", 14, 6, -150 },
				{ "heros", 12, -3, -165 },
			},
		},
	},
	lieux = {
		{
			nom = "Le Feu du safari",
			cle = "depart",
			nomEn = "The Safari Fire",
			x = 0,
			z = 0,
			r = 62,
			fixe = true,
			genre = "feu",
			sol = "Ground",
		},
		{
			nom = "Camp des pisteurs",
			cle = "camp",
			nomEn = "Trackers' Camp",
			x = -32,
			z = 352,
			r = 38,
			campeur = 2,
			fixe = true,
			genre = "camp",
		},
		{
			nom = "Cabane du garde",
			cle = "cabane",
			nomEn = "Ranger Hut",
			x = 224,
			z = 352,
			r = 32,
			campeur = 3,
			fixe = true,
			genre = "cabane",
		},
		{
			nom = "Avion de brousse",
			cle = "avion",
			nomEn = "Bush Plane",
			x = -384,
			z = -64,
			r = 38,
			butin = 2,
			fixe = true,
			genre = "avion",
		},
		{
			nom = "Affût du point d'eau",
			cle = "belvedere",
			nomEn = "Water Hole Lookout",
			x = -160,
			z = -192,
			r = 30,
			campeur = 1,
			fixe = true,
			genre = "belvedere",
		},
		{
			nom = "Village déserté",
			cle = "hameau",
			nomEn = "Deserted Village",
			x = 192,
			z = -288,
			r = 60,
			butin = 1,
			fixe = true,
			genre = "hameau",
		},
		{
			nom = "Pierres des ancêtres",
			cle = "pierres",
			nomEn = "Ancestor Stones",
			x = 224,
			z = -576,
			r = 36,
			butin = 4,
			fixe = true,
			genre = "pierres",
		},
		{
			nom = "Tour du garde",
			cle = "phare",
			nomEn = "Ranger Tower",
			x = -320,
			z = 416,
			r = 34,
			butin = 3,
			fixe = true,
			genre = "phare",
		},
		{
			nom = "Comptoir en ruine",
			cle = "ruines",
			nomEn = "Ruined Trading Post",
			x = 576,
			z = 128,
			r = 48,
			campeur = 4,
			fixe = true,
			genre = "ruines",
		},
	},
	largeurChemin = 5,
	chemins = {
		{ "depart", "belvedere", "avion", { -288, 192 }, "phare", "camp" },
		{
			"camp",
			"cabane",
			{ 384, 224 },
			"ruines",
			{ 544, 0 },
			{ 480, -96 },
			{ 352, -352 },
			"pierres",
			{ 192, -512 },
			"hameau",
			{ 128, -160 },
			"depart",
		},
	},
	jeu = { jour = 100, nuit = 80, rodeur = "lion" },
	reliques = 0,
	monnaie = { nom = "Lueurs", nomEn = "Embers", icone = "🕯️" },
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
			"La nuit tombe vite",
			"Night Falls Fast",
			"Ici, le soleil ne se couche pas : il tombe. Il te reste juste le temps de ramasser du bois.",
			"The sun does not set here, it drops. You have just enough time to gather wood.",
			"buche",
			12,
			"Ramasse %d bûches",
			"Collect %d logs",
		},
		{
			"Un feu de brousse qui marche",
			"A Walking Bushfire",
			"On l'a vu de loin. On aurait dit un incendie, sauf qu'il s'est arrêté pour nous regarder.",
			"We saw it from far away. It looked like a bushfire, except that it stopped to look at us.",
			"nuit",
			1,
			"Survis à une nuit",
			"Survive one night",
		},
		{
			"Les pisteurs",
			"The Trackers",
			"Quatre pisteurs suivaient ses traces. À la fin, c'est lui qui suivait les leurs.",
			"Four trackers were following his trail. By the end, he was following theirs.",
			"campeur",
			2,
			"Sauve %d campeurs",
			"Rescue %d campers",
		},
		{
			"La palissade de grand-mère",
			"Grandmother's Fence",
			"Nia connaît la palissade d'épines. Aucun lion ne l'a jamais passée. Enfin, aucun lion normal.",
			"Nia knows how to build the thorn fence. No lion has ever crossed it. Well, no normal lion.",
			"construction",
			1,
			"Bâtis une défense",
			"Build a defense",
		},
		{
			"La pluie sur les braises",
			"Rain On The Embers",
			"Il ne chassait pas : il cherchait de l'eau pour éteindre sa crinière. Les nuages arrivent. Encore quelques nuits.",
			"He was not hunting. He was looking for water to put out his mane. The clouds are coming. A few more nights.",
			"nuit",
			6,
			"Survis à %d nuits en tout",
			"Survive %d nights in total",
		},
	},
	page = {
		fr = "On dirait un feu de brousse. Puis il tourne la tête.\n\n🔥 Ramasse du bois avant que le soleil tombe\n🦁 Reste dans la lumière quand le Lion de braises passe\n🧭 Sauve {campeurs} pisteurs perdus dans les hautes herbes\n🛡️ Choisis un rôle : Bûcheron, Soigneur, Éclaireur ou Gardien\n🔨 Bâtis la palissade, plante des torches, tiens jusqu'au matin",
		en = "It looks like a bushfire. Then it turns its head.\n\n🔥 Gather wood before the sun drops\n🦁 Stay in the light when the Ember Lion walks by\n🧭 Rescue {campeurs} trackers lost in the tall grass\n🛡️ Pick a role: Lumberjack, Medic, Scout or Guard\n🔨 Build the fence, plant torches, make it to sunrise",
		contenu = "Ambiance sombre. Une créature imaginaire (un lion à la crinière de braises) poursuit les joueurs la nuit et peut les mettre à terre. Peur légère, pas de sang, pas d'arme à feu. À déclarer dans la partie « peur » du questionnaire.",
		genre = "Survival",
		joueurs = 8,
		pourquoi = "un petit groupe qui s'entraide ; au-delà, le feu devient trop facile à nourrir",
	},
	style = {
		lumiere = { 255, 190, 96 },
		abandon = true,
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
		Cobblestone = { 153, 119, 87 },
		Grass = { 148, 123, 64 },
		Ground = { 137, 84, 51 },
		LeafyGrass = { 108, 112, 55 },
		Mud = { 95, 72, 50 },
		Pavement = { 84, 95, 48 },
		Rock = { 123, 81, 61 },
		Sand = { 167, 139, 100 },
		Sandstone = { 142, 83, 55 },
	},
	eau = { couleur = { 59, 92, 81 }, reflet = 0.7, transparence = 0.4, vague = 0.04, vitesse = 4 },
	lumiere = {
		ambiance = { 68, 60, 72 },
		atmosphere = {
			brume = 2,
			couleur = { 196, 158, 156 },
			decalage = 0.08,
			declin = { 206, 104, 100 },
			densite = 0.4,
			eblouissement = 0.4,
		},
		belle = 16.6,
		etalonnage = { contraste = 0.12, saturation = 0.08, teinte = { 255, 238, 234 } },
		exterieur = { 126, 112, 124 },
		heure = 16.6,
		latitude = 26,
		luminosite = 2.2,
		nuages = { couleur = { 236, 200, 196 }, couverture = 0.45, densite = 0.45 },
	},
}
