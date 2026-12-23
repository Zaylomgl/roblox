--[[ « Vole un œuf de dinosaure » : cinq nids de plus en plus loin, gardés par leur mère. ]]

return {
	nom = "dinos",
	titre = "Steal A Dino Egg",
	emoji = "🦖",
	mode = "oeufs",
	monture = "dino",
	graine = 23,
	taille = 2048,
	mer = 0,
	tyroliennes = 1,
	moulin = true,
	grottes = 1,
	arches = 1,
	sousSol = "Rock",
	solChemin = "Ground",

	ravines = { bas = 70, haut = 170, force = 34, taille = 140 },
	falaises = { pas = 34, force = 0.55 },
	forme = function(x, z, N)
		local tx, tz = N.tordre(x, z, 380, 70)
		local bord = math.max(math.abs(tx) * 1.25, math.abs(tz))
		local h = -34 + (1 - N.lisse(720, 960, bord)) * 48 + N.collines(x, z, 220, 4, 1) * 9
		-- vallée centrale : les falaises bordent la course
		local cote = N.lisse(210, 470, math.abs(tx + 60 * N.bruit(0, z, 260, 2)))
		h += cote * (70 + 90 * N.collines(tx, tz, 240, 4, 3)) * (1 - N.lisse(560, 860, bord)) * N.lisse(620, 380, z)
		-- volcan au fond
		local v = math.sqrt(x * x * 0.8 + (z + 900) ^ 2)
		return h + 300 * math.max(0, 1 - v / 520) ^ 1.5
	end,

	matiere = function(x, z, h, pente, N)
		local v = N.bruit(x, z, 30, 7) + 0.5 * N.bruit(x, z, 11, 8)
		local flou = z + v * 26
		if h < 5 + v * 2 and pente < 0.8 then
			return "Sand"
		elseif pente > 1.1 + v * 0.2 then
			return if flou < -330 then "Basalt" elseif flou > 200 then "Limestone" else "Slate"
		elseif flou < -520 then
			return if v > 0.62 then "CrackedLava" elseif v > -0.1 then "Basalt" else "Slate"
		elseif flou < -260 then
			return if v > 0.1 then "Sandstone" else "Ground"
		elseif flou < 30 then
			return if v > 0.3 then "Mud" else "LeafyGrass"
		end
		return if v > 0.45 then "LeafyGrass" elseif v < -0.7 then "Ground" else "Grass"
	end,

	mailleArbres = 30,
	nature = {
		rivage = "Sand",
		flore = {
			{ "bananier", { Grass = 0.006, LeafyGrass = 0.012 } },
			{ "mousse", { Grass = 0.004, LeafyGrass = 0.008, Rock = 0.02 } },
		},
	},
	especes = {
		fougere = {
			essence = "palmier",
			port = "pieces",
			modele = "palmier",
			hauteur = { 18, 30 },
			rayon = { 9, 12 },
			couleurTronc = { 98, 78, 58 },
		},
		geant = {
			essence = "jungle",
			port = "boule",
			hauteur = { 36, 58 },
			rayon = { 13, 20 },
			matiere = "LeafyGrass",
			couleurTronc = { 92, 72, 54 },
		},
		conifere = {
			essence = "epicea",
			port = "cone",
			hauteur = { 34, 56 },
			rayon = { 9, 13 },
			matiere = "LeafyGrass",
			couleurTronc = { 84, 66, 52 },
		},
	},
	foret = function(x, z, h, pente, N)
		if pente > 0.9 or z < -300 or h < 7 then
			return 0
		end
		return 0.25 + 0.5 * N.lisse(-0.2, 0.3, N.collines(x, z, 170, 3, 13)),
			if N.hasard(x, z, 9) < 0.3 then "fougere" elseif z > 220 then "conifere" else "geant"
	end,

	vues = {
		{ de = { 150, 150, 900 }, vers = { 0, 20, 300 } },
		{ lieu = "depart", recul = 150, haut = 60, cap = 25 },
		{ lieu = "nid2" },
		{ lieu = "nid5" },
	},
	lieux = {
		{
			cle = "depart",
			nom = "Camp des éleveurs",
			nomEn = "Breeder Camp",
			x = 0,
			z = 640,
			r = 150,
			y = 16,
			fixe = true,
			genre = "enclos",
		},
		{
			cle = "nid1",
			nom = "Nid de la prairie",
			nomEn = "Meadow Nest",
			x = 30,
			z = 350,
			r = 40,
			fixe = true,
			genre = "nid",
			rang = 1,
		},
		{
			cle = "nid2",
			nom = "Nid de la jungle",
			nomEn = "Jungle Nest",
			x = -60,
			z = 110,
			r = 42,
			fixe = true,
			genre = "nid",
			rang = 2,
		},
		{
			cle = "nid3",
			nom = "Nid du marais",
			nomEn = "Swamp Nest",
			x = 50,
			z = -130,
			r = 44,
			fixe = true,
			genre = "nid",
			rang = 3,
		},
		{
			cle = "nid4",
			nom = "Nid du canyon",
			nomEn = "Canyon Nest",
			x = -40,
			z = -390,
			r = 46,
			fixe = true,
			genre = "nid",
			rang = 4,
		},
		{
			cle = "nid5",
			nom = "Nid du volcan",
			nomEn = "Volcano Nest",
			x = 20,
			z = -650,
			r = 50,
			fixe = true,
			genre = "nid",
			rang = 5,
		},
	},
	largeurChemin = 11,
	chemins = {
		{
			"depart",
			"nid1",
			{ 40, 230 },
			"nid2",
			{ -30, -20 },
			"nid3",
			{ 40, -260 },
			"nid4",
			{ -20, -520 },
			"nid5",
		},
	},

	-- Chaque rang : œufs plus rares, gardienne plus rapide. `revenu` en monnaie par seconde.
	jeu = {
		rangs = {
			{
				nom = "Commun",
				nomEn = "Common",
				couleur = { 168, 206, 132 },
				tache = { 92, 140, 70 },
				revenu = 1,
				eclosion = 8,
				vitesse = 17.5,
				taille = 1,
			},
			{
				nom = "Rare",
				nomEn = "Rare",
				couleur = { 96, 168, 236 },
				tache = { 40, 90, 190 },
				revenu = 3,
				eclosion = 15,
				vitesse = 26,
				taille = 1.15,
			},
			{
				nom = "Épique",
				nomEn = "Epic",
				couleur = { 182, 110, 236 },
				tache = { 110, 40, 190 },
				revenu = 8,
				eclosion = 25,
				vitesse = 35,
				taille = 1.3,
			},
			{
				nom = "Légendaire",
				nomEn = "Legendary",
				couleur = { 246, 184, 70 },
				tache = { 214, 110, 30 },
				revenu = 20,
				eclosion = 40,
				vitesse = 44,
				taille = 1.5,
			},
			{
				nom = "Mythique",
				nomEn = "Mythic",
				couleur = { 244, 84, 84 },
				tache = { 255, 220, 90 },
				revenu = 50,
				eclosion = 60,
				vitesse = 53,
				taille = 1.8,
			},
		},
		dinos = { { 122, 134, 84 }, { 84, 124, 106 }, { 104, 84, 120 }, { 166, 112, 66 }, { 88, 52, 50 } },
	},
	monnaie = { nom = "Pièces", nomEn = "Coins", icone = "💰" },
	style = {
		mur = { 214, 196, 160 },
		murM = "Wood",
		bois = { 118, 84, 58 },
		toit = { 150, 112, 66 },
		toitM = "WoodPlanks",
		pierre = { 138, 130, 120 },
		pierreM = "Slate",
		accent = { 214, 116, 56 },
		lumiere = { 255, 196, 110 },
	},
	couleurs = {
		Grass = { 105, 118, 76 },
		LeafyGrass = { 78, 91, 59 },
		Ground = { 132, 104, 74 },
		Slate = { 100, 104, 100 },
		Limestone = { 172, 160, 136 },
		Basalt = { 80, 75, 78 },
		Sandstone = { 172, 108, 72 },
		Sand = { 187, 170, 134 },
		Mud = { 82, 74, 48 },
		CrackedLava = { 255, 100, 26 },
	},
	eau = { couleur = { 34, 128, 140 }, transparence = 0.6, reflet = 0.4, vague = 0.12, vitesse = 9 },
	lumiere = {
		heure = 9.4,
		latitude = 20,
		luminosite = 3,
		ambiance = { 64, 68, 62 },
		exterieur = { 128, 134, 128 },
		atmosphere = {
			densite = 0.3,
			decalage = 0.12,
			couleur = { 214, 222, 214 },
			declin = { 170, 160, 130 },
			eblouissement = 0.35,
			brume = 1.4,
		},
		nuages = { couverture = 0.45, densite = 0.45, couleur = { 255, 252, 244 } },
		etalonnage = { contraste = 0.1, saturation = 0.1, teinte = { 255, 252, 244 } },
	},
}
