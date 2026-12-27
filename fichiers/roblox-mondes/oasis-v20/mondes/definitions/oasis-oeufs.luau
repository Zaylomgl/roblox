--[[ Steal A Phoenix Egg : monde écrit par la fabrique (mondes/fabrique/), et libre d'être retouché.
	Le refaire : lune run mondes/fabriquer --paysage=oasis --mode=oeufs --relief=collines --graine=612176 --nom=oasis-oeufs --titre="Steal A Phoenix Egg"
]]

-- Milieu de la course : droit devant le camp, puis en S
local function AXE(z: number): number
	return 65 * math.sin(z / 260 + 4.7) * math.clamp((520 - z) / 240, 0, 1)
end

return {
	nom = "oasis-oeufs",
	titre = "Steal A Phoenix Egg",
	titres = { "#fff3cf", "#ffae3b" },
	emoji = "🔥",
	mode = "oeufs",
	fabrique = { numero = 9, paysage = "oasis", relief = "collines", version = 2 },
	graine = 612176,
	taille = 2048,
	mer = 0,
	tyroliennes = 1,
	grottes = 1,
	arches = 1,
	sousSol = "Sandstone",
	solChemin = "Sandstone",
	herbeVillage = "Sand",
	bloc = "Sandstone",
	ravines = { taille = 140, bas = 70, force = 30, haut = 170 },
	falaises = { force = 0.55, pas = 36 },
	forme = function(x, z, N)
		local tx, tz = N.tordre(x, z, 360, 56)
		local e = x - AXE(z) + 24 * N.bruit(x, z, 150, 2)
		local cote = N.lisse(84, 330, math.abs(e)) * N.lisse(590, 330, z)
		local h = 14 + N.lisse(420, -700, z) * 38 + N.collines(x, z, 210, 3, 1) * 9
		h += cote * (66 + 86 * N.collines(tx, tz, 240, 4, 3))
		h += (-12 - h) * (1 - N.lisse(
			64,
			108,
			math.sqrt((x - 110) ^ 2 + ((z - 10) * 0.7) ^ 2) + 26 * N.bruit(x, z, 90, 6)
		))
		h = math.max(h, 120 - 0.56 * math.sqrt((x - -190) ^ 2 + (z - -260) ^ 2 + 500))
		local bord = math.max(math.abs(tx) * 1.2, math.abs(tz)) + 60 * N.collines(x, z, 330, 3, 7)
		h += (-38 - h) * N.lisse(720, 940, bord)
		local v = math.sqrt((x - 60) ^ 2 * 0.8 + (z + 905) ^ 2)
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
				return if v > 0.34 then "Salt" else "Sand"
			elseif zone > -260 then
				return if v > 0.34 then "Grass" else "Ground"
			elseif zone > -520 then
				return if v > 0.34 then "Ground" else "Sandstone"
			else
				return if v > 0.34 then "Sandstone" else "Rock"
			end
		end
		if h < 5 + v * 2 then
			return if v > 0 then "Grass" else "LeafyGrass"
		end
		if pente > 1 + v * 0.2 then
			return N.roche(x, z, h, "Sandstone", "Rock", "Ground")
		elseif pente > 0.72 + v * 0.12 then
			return if h > 130 then "Ground" else "Sand"
		elseif h > 270 + v * 40 then
			return "Ground"
		end
		return if v > 0.42 then "Salt" elseif v < -0.7 then "Sand" else "Sand"
	end,
	mailleArbres = 24,
	nature = {
		champignons = false,
		fougere = { { 118, 134, 62 }, { 100, 116, 54 }, { 140, 152, 76 } },
		herbe = {
			couleurs = { { 196, 178, 100 }, { 170, 158, 86 }, { 214, 194, 120 } },
			epis = { 230, 206, 140 },
			fleurs = { { 250, 236, 200 }, { 236, 120, 80 }, { 250, 200, 80 } },
		},
		nenuphars = true,
		roche = { couleur = { 206, 146, 98 }, force = 0.3, lichen = { 222, 180, 126 } },
	},
	especes = {
		acacia = {
			matiere = "LeafyGrass",
			nature = {
				H = 22,
				R = 14,
				aplati = 0.34,
				bas = 0.7,
				contreforts = false,
				feuillage = {
					couleurs = { { 134, 142, 74 }, { 116, 126, 64 }, { 156, 160, 90 } },
					large = 0.4,
					long = 0.12,
					nombre = 280,
				},
				fourche = 0.4,
				gros = 0.8,
				masses = 9,
			},
			couleurTronc = { 120, 94, 70 },
			essence = "jungle",
			hauteur = { 14, 24 },
			port = "parasol",
			rayon = { 10, 15 },
		},
		palmier = {
			couleurTronc = { 142, 114, 84 },
			essence = "palmier",
			hauteur = { 22, 38 },
			modele = "palmier",
			port = "pieces",
			rayon = { 10, 13 },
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
			return bois * 1, if autre then "acacia" else "palmier"
		elseif zone > -10 then
			return bois * 0.12, if autre then "palmier" else "acacia"
		elseif zone > -260 then
			return bois * 0.45, if autre then "acacia" else "palmier"
		elseif zone > -520 then
			return bois * 0.18, if autre then "acacia" else "acacia"
		end
		return bois * 0.08, if autre then "acacia" else "acacia"
	end,
	photos = {
		{ photo = { -64, 7, -50, -52, 15, -124, 56 } },
		{ photo = { 140, 95, 255, 0, 10, 640, 58 } },
		{ photo = { -7, 7, -346, 12, 15, -404, 56 } },
		{ photo = { -140, 30, 213, -62, 10, 120, 58 } },
	},
	affiche = {
		icone = {
			camera = { -64, 5, -50, -52, 15, -124, 50 },
			sujets = { { "selle5", 16, 3.4, -28 }, { "voleur", 10.5, -2.4, 18 }, { "oeuf3", 10.5, -2.4, 0, 5.8 } },
		},
		miniature = {
			camera = { -64, 6, -50, -52, 15, -124, 56 },
			sujets = {
				{ "selle5", 21, 7, -38 },
				{ "voleur", 12.5, -3, 20 },
				{ "oeuf4", 12.5, -3, 0, 5.8 },
				{ "selle2", 33, -14, 40 },
			},
		},
	},
	lieux = {
		{
			nom = "Caravansérail du Phénix",
			cle = "depart",
			nomEn = "Phoenix Caravanserai",
			x = 0,
			z = 640,
			r = 150,
			y = 16,
			fixe = true,
			genre = "enclos",
		},
		{
			nom = "Nid de la palmeraie",
			cle = "nid1",
			nomEn = "Palm Grove Nest",
			x = 2,
			z = 358,
			r = 40,
			fixe = true,
			genre = "nid",
			rang = 1,
		},
		{
			nom = "Nid des dunes",
			cle = "nid2",
			nomEn = "Dune Nest",
			x = -62,
			z = 120,
			r = 42,
			fixe = true,
			genre = "nid",
			rang = 2,
		},
		{
			nom = "Nid du puits perdu",
			cle = "nid3",
			nomEn = "Lost Well Nest",
			x = -52,
			z = -124,
			r = 44,
			fixe = true,
			genre = "nid",
			rang = 3,
		},
		{
			nom = "Nid des roches rouges",
			cle = "nid4",
			nomEn = "Red Rock Nest",
			x = 12,
			z = -404,
			r = 46,
			fixe = true,
			genre = "nid",
			rang = 4,
		},
		{
			nom = "Nid du soleil",
			cle = "nid5",
			nomEn = "Sun Nest",
			x = 38,
			z = -642,
			r = 48,
			fixe = true,
			genre = "nid",
			rang = 5,
		},
	},
	largeurChemin = 11,
	chemins = {
		{ "depart", "nid1", { -42, 230 }, "nid2", { -64, -10 }, "nid3", { -34, -260 }, "nid4", { 28, -520 }, "nid5" },
	},
	jeu = {
		bete = { fr = "phénix", en = "phoenix", ens = "phoenixes", frs = "phénix", icone = "🔥" },
		creature = "phenix",
		dinos = { { 196, 110, 58 }, { 46, 124, 138 }, { 120, 60, 134 }, { 206, 144, 44 }, { 176, 40, 34 } },
		rangs = {
			{
				nom = "Commun",
				taille = 1,
				nomEn = "Common",
				couleur = { 236, 176, 96 },
				eclosion = 8,
				revenu = 1,
				tache = { 206, 96, 50 },
				vitesse = 17.5,
			},
			{
				nom = "Rare",
				taille = 1.15,
				nomEn = "Rare",
				couleur = { 80, 190, 196 },
				eclosion = 15,
				revenu = 3,
				tache = { 250, 230, 150 },
				vitesse = 26,
			},
			{
				nom = "Épique",
				taille = 1.3,
				nomEn = "Epic",
				couleur = { 170, 80, 200 },
				eclosion = 25,
				revenu = 8,
				tache = { 255, 170, 90 },
				vitesse = 35,
			},
			{
				nom = "Légendaire",
				taille = 1.5,
				nomEn = "Legendary",
				couleur = { 250, 196, 60 },
				eclosion = 40,
				revenu = 20,
				tache = { 230, 80, 40 },
				vitesse = 44,
			},
			{
				nom = "Mythique",
				taille = 1.8,
				nomEn = "Mythic",
				couleur = { 236, 60, 40 },
				eclosion = 60,
				revenu = 50,
				tache = { 255, 226, 110 },
				vitesse = 53,
			},
		},
	},
	monture = "dino",
	monnaie = { nom = "Pièces", nomEn = "Coins", icone = "💰" },
	climat = { clair = 8, sable = 3 },
	prenoms = { "Yasmine", "Idir", "Samia", "Tarek", "Lalla", "Omar", "Nour", "Ziri", "Dalia", "Karim" },
	plantes = {
		{ "Datte", "Date", { 150, 86, 44 } },
		{ "Menthe", "Mint", { 90, 190, 110 } },
		{ "Safran", "Saffron", { 230, 110, 40 } },
		{ "Rose des sables", "Sand Rose", { 240, 200, 160 } },
	},
	faune = {
		{ nom = "oryx", fr = "Oryx", en = "Oryx", bois = 2.6, couleur = { 232, 222, 204 }, haut = 3.5 },
		{
			nom = "faucon",
			fr = "Faucon du désert",
			en = "Desert falcon",
			oiseau = {
				bec = { 70, 70, 76 },
				corps = 0.8,
				cou = 0.3,
				couleur = { 172, 132, 96 },
				haut = 1.5,
				longBec = 0.35,
				pattes = { 236, 196, 80 },
				ventre = { 236, 222, 200 },
			},
			rare = 1,
		},
		{
			nom = "fennec",
			fr = "Fennec",
			en = "Fennec fox",
			cou = 0.2,
			couleur = { 234, 200, 150 },
			haut = 1.2,
			queue = 1.4,
			rare = 2,
			tete = 0.5,
		},
	},
	plume = { 206, 176, 136 },
	recit = {
		{
			"Des braises dans le sable",
			"Embers In The Sand",
			"Le feu du camp s'est éteint tout seul, puis il s'est rallumé plus loin. Il avait des plumes.",
			"The campfire went out by itself, then lit up again farther away. It had feathers.",
			"oeuf",
			3,
			"Rapporte %d œufs",
			"Bring back %d eggs",
		},
		{
			"Ils ne boivent pas d'eau",
			"They Don't Drink Water",
			"Évidemment. Samia pense que les plantes du désert gardent assez de soleil pour les nourrir.",
			"Of course not. Samia thinks desert plants hold enough sunshine to feed them.",
			"plante",
			8,
			"Cueille %d plantes",
			"Pick %d plants",
		},
		{
			"Une flamme bleue",
			"A Blue Flame",
			"Idir a posé la main dessus sans se brûler. Il a crié quand même, au cas où.",
			"Idir put his hand on it without getting burned. He screamed anyway, just in case.",
			"mutation",
			1,
			"Obtiens un phénix mutant",
			"Hatch a mutant phoenix",
		},
		{
			"L'endroit où ils renaissent",
			"Where They Are Reborn",
			"Tous les cent ans, ils volent vers la même table de pierre. C'est cette année.",
			"Every hundred years they fly to the same table of stone. This is the year.",
			"sommet",
			1,
			"Plante ton drapeau au sommet",
			"Plant your flag on the summit",
		},
		{
			"Un matin de plus",
			"One More Morning",
			"Elle est vieille, et elle le sait. Son dernier œuf est encore chaud quand elle s'envole.",
			"She is old, and she knows it. Her last egg is still warm when she flies away.",
			"dore",
			1,
			"Rapporte un œuf doré",
			"Bring back a golden egg",
		},
	},
	page = {
		fr = "Un œuf brûlant. Un oiseau furieux. Un très long désert. Bonne chance !\n\n🥚 Attrape des œufs dans {nids} nids, entre dunes et falaises rouges\n🔥 Fais éclore des phénix qui gagnent des pièces jour et nuit\n🌌 Traque le cosmique : c'est le plus rare de tous\n🔁 Trois pareils deviennent dorés\n🏜️ En selle : traverse les sables sur un oiseau de feu",
		en = "Hot egg. Angry bird. Very long desert. Good luck!\n\n🥚 Snatch eggs from {nids} nests between dunes and red cliffs\n🔥 Hatch phoenixes that earn coins day and night\n🌌 Chase the cosmic one: it is the rarest of all\n🔁 Three of the same become golden\n🏜️ Saddle up and cross the sands on a bird of fire",
		contenu = "Une créature imaginaire (phénix) poursuit le joueur ; s'il est touché, il perd l'œuf et repart. Pas de sang, pas d'arme.",
		genre = "Simulation",
		joueurs = 8,
		pourquoi = "le monde a huit enclos : un par joueur",
	},
	style = {
		lumiere = { 255, 190, 100 },
		accent = { 36, 126, 146 },
		bois = { 122, 86, 58 },
		mur = { 224, 178, 122 },
		murM = "Sandstone",
		murs = { { 224, 178, 122 }, { 236, 200, 150 }, { 206, 156, 104 } },
		pierre = { 214, 164, 112 },
		pierreM = "Sandstone",
		toit = { 214, 164, 108 },
		toitM = "Sandstone",
		tour = "pierre",
	},
	couleurs = {
		Cobblestone = { 214, 174, 126 },
		Grass = { 126, 142, 70 },
		Ground = { 190, 144, 98 },
		LeafyGrass = { 98, 122, 58 },
		Mud = { 146, 116, 80 },
		Rock = { 178, 122, 84 },
		Salt = { 240, 204, 148 },
		Sand = { 232, 188, 126 },
		Sandstone = { 206, 138, 88 },
	},
	eau = { couleur = { 26, 146, 146 }, reflet = 0.6, transparence = 0.65, vague = 0.04, vitesse = 4 },
	lumiere = {
		ambiance = { 66, 66, 68 },
		atmosphere = {
			brume = 1.7,
			couleur = { 244, 216, 200 },
			decalage = 0.08,
			declin = { 230, 150, 122 },
			densite = 0.32,
			eblouissement = 0.6,
		},
		belle = 7.4,
		etalonnage = { contraste = 0.09, saturation = 0.08, teinte = { 255, 245, 236 } },
		exterieur = { 130, 130, 130 },
		heure = 7.4,
		latitude = 24,
		luminosite = 2.8,
		nuages = { couleur = { 255, 250, 244 }, couverture = 0.3, densite = 0.45 },
	},
}
