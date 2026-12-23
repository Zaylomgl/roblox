--[[ Tame A Sand Dragon : monde écrit par la fabrique (mondes/fabrique/), et libre d'être retouché.
	Le refaire : lune run mondes/fabriquer --paysage=oasis --mode=refuge --relief=collines --graine=633668 --nom=oasis-refuge --titre="Tame A Sand Dragon"
]]

-- Milieu de la course : droit devant le camp, puis en S
local function AXE(z: number): number
	return 100 * math.sin(z / 290 + 1.9) * math.clamp((520 - z) / 240, 0, 1)
end

return {
	nom = "oasis-refuge",
	titre = "Tame A Sand Dragon",
	titres = { "#fff3cf", "#ffae3b" },
	emoji = "🍇",
	mode = "refuge",
	fabrique = { numero = 10, paysage = "oasis", relief = "collines", version = 2 },
	graine = 633668,
	taille = 2048,
	mer = 0,
	tyroliennes = 1,
	grottes = 1,
	arches = 1,
	sousSol = "Sandstone",
	solChemin = "Sandstone",
	herbeVillage = "Sand",
	bloc = "Sandstone",
	ravines = { taille = 150, bas = 70, force = 33, haut = 170 },
	falaises = { force = 0.55, pas = 36 },
	forme = function(x, z, N)
		local tx, tz = N.tordre(x, z, 360, 56)
		local e = x - AXE(z) + 24 * N.bruit(x, z, 150, 2)
		local cote = N.lisse(84, 330, math.abs(e)) * N.lisse(590, 330, z)
		local h = 14 + N.lisse(420, -700, z) * 32 + N.collines(x, z, 210, 3, 1) * 9
		h += cote * (60 + 106 * N.collines(tx, tz, 240, 4, 3))
		h += (-12 - h) * (1 - N.lisse(
			64,
			108,
			math.sqrt((x - -70) ^ 2 + ((z - -30) * 0.7) ^ 2) + 26 * N.bruit(x, z, 90, 6)
		))
		h = math.max(h, 120 - 0.56 * math.sqrt((x - 270) ^ 2 + (z - -240) ^ 2 + 500))
		local bord = math.max(math.abs(tx) * 1.12, math.abs(tz)) + 60 * N.collines(x, z, 330, 3, 7)
		h += (-38 - h) * N.lisse(720, 940, bord)
		local v = math.sqrt((x - -90) ^ 2 * 0.8 + (z + 905) ^ 2)
		h += 300 * 0.8 * (1 - N.lisse(150, 205, v + 50 * N.collines(x, z, 220, 3, 5)))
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
		flore = {
			{ "agave", { Ground = 0.006, Sand = 0.004 } },
			{ "aloes", { LeafyGrass = 0.02, Sand = 0.003 } },
			{ "bananier", { Grass = 0.012, LeafyGrass = 0.025 } },
		},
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
		{ photo = { 84, 7, -244, 64, 15, -402, 56 } },
		{ photo = { -106, 60, 931, 0, 10, 640, 58 } },
		{ photo = { -6, 7, 453, 6, 15, 340, 56 } },
		{ photo = { 59, 7, 193, 74, 15, 122, 56 } },
	},
	affiche = {
		icone = {
			camera = { 84, 5, -244, 64, 15, -402, 50 },
			sujets = { { "selle5", 16, 3.4, -28 }, { "heros", 10.5, -2.8, 18 }, { "petit2", 9.5, 0.2, 24 } },
		},
		miniature = {
			camera = { 84, 6, -244, 64, 15, -402, 56 },
			sujets = {
				{ "selle5", 21, 7, -38 },
				{ "heros", 12.5, -3, 20 },
				{ "petit1", 11, 0.4, 30 },
				{ "selle3", 33, -14, 40 },
			},
		},
	},
	lieux = {
		{
			nom = "Refuge des Palmes",
			cle = "depart",
			nomEn = "Palm Shelter",
			x = 0,
			z = 640,
			r = 150,
			y = 16,
			fixe = true,
			genre = "refuge",
		},
		{
			nom = "Pré de la palmeraie",
			cle = "pre1",
			nomEn = "Palm Grove Meadow",
			x = 6,
			z = 340,
			r = 40,
			fixe = true,
			genre = "pature",
			rang = 1,
		},
		{
			nom = "Pré des dunes",
			cle = "pre2",
			nomEn = "Dune Meadow",
			x = 74,
			z = 122,
			r = 42,
			fixe = true,
			genre = "pature",
			rang = 2,
		},
		{
			nom = "Pré du puits perdu",
			cle = "pre3",
			nomEn = "Lost Well Meadow",
			x = 88,
			z = -140,
			r = 44,
			fixe = true,
			genre = "pature",
			rang = 3,
		},
		{
			nom = "Pré des roches rouges",
			cle = "pre4",
			nomEn = "Red Rock Meadow",
			x = 64,
			z = -402,
			r = 46,
			fixe = true,
			genre = "pature",
			rang = 4,
		},
		{
			nom = "Pré du soleil",
			cle = "pre5",
			nomEn = "Sun Meadow",
			x = -48,
			z = -640,
			r = 48,
			fixe = true,
			genre = "pature",
			rang = 5,
		},
	},
	largeurChemin = 11,
	chemins = {
		{ "depart", "pre1", { 44, 230 }, "pre2", { 96, -10 }, "pre3", { 84, -260 }, "pre4", { 10, -520 }, "pre5" },
	},
	jeu = {
		bete = { fr = "animal", en = "animal", ens = "animals", frs = "animaux", icone = "🐾" },
		nourriture = { fr = "Grappes de raisin", en = "Bunches of grapes", couleur = { 132, 74, 168 }, icone = "🍇" },
		rangs = {
			{
				nom = "Oie des palmes",
				nomEn = "Palm Goose",
				couleur = { 236, 218, 178 },
				creature = "oie",
				faim = 4,
				revenu = 1,
				route = 6,
				tache = { 196, 120, 60 },
			},
			{
				nom = "Autruche des sables",
				nomEn = "Sand Ostrich",
				couleur = { 150, 104, 74 },
				creature = "autruche",
				faim = 14,
				revenu = 3,
				route = 5,
				tache = { 250, 232, 200 },
			},
			{
				nom = "Licorne du désert",
				nomEn = "Desert Unicorn",
				couleur = { 246, 232, 204 },
				creature = "licorne",
				faim = 45,
				revenu = 8,
				route = 4,
				tache = { 226, 150, 70 },
			},
			{
				nom = "Phénix bleu",
				nomEn = "Blue Phoenix",
				couleur = { 60, 150, 176 },
				creature = "phenix",
				faim = 140,
				revenu = 20,
				route = 3,
				tache = { 250, 214, 120 },
			},
			{
				nom = "Dragon des dunes",
				nomEn = "Dune Dragon",
				couleur = { 214, 150, 78 },
				creature = "dragon",
				faim = 420,
				revenu = 50,
				route = 2.5,
				tache = { 140, 64, 44 },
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
			"Le puits et la vigne",
			"The Well And The Vine",
			"Samia a retrouvé le vieux puits. Trois jours plus tard, la vigne montait jusqu'au toit.",
			"Samia found the old well. Three days later the vine had climbed to the roof.",
			"repas",
			15,
			"Lance %d repas",
			"Throw %d snacks",
		},
		{
			"Des traces autour du camp",
			"Tracks Around The Camp",
			"Chaque matin elles sont un peu plus près de ta tente. Ce ne sont pas des voleurs : il ne manque que le raisin.",
			"Every morning they come a little closer to your tent. Not thieves: only the grapes are missing.",
			"apprivoise",
			2,
			"Apprivoise %d animaux",
			"Tame %d animals",
		},
		{
			"Le thé du vétérinaire",
			"The Vet's Tea",
			"Idir soigne tout avec de la menthe : les pattes, le rhume et la mauvaise humeur.",
			"Idir treats everything with mint: paws, colds and bad moods.",
			"plante",
			8,
			"Cueille %d plantes",
			"Pick %d plants",
		},
		{
			"La table de pierre",
			"The Stone Table",
			"Les caravanes d'autrefois y déposaient du sel pour les bêtes sauvages. Il y a encore une place pour le tien.",
			"Caravans used to leave salt up there for the wild animals. There is still room for yours.",
			"sommet",
			1,
			"Plante ton drapeau au sommet",
			"Plant your flag on the summit",
		},
		{
			"L'ombre au-dessus des tentes",
			"The Shadow Over The Tents",
			"Tout le monde a cru qu'un nuage passait. Un nuage, dans ce désert ! C'était lui, qui rentrait dîner.",
			"Everybody thought it was a cloud. A cloud, in this desert! It was him, coming home for dinner.",
			"grand",
			1,
			"Fais grandir un animal au maximum",
			"Raise an animal to full size",
		},
	},
	page = {
		fr = "Il y a un dragon affamé dans les dunes. Tu as du raisin. Parfait.\n\n🍇 Lance du raisin aux animaux sauvages de {pres} prés du désert\n🏡 Gagne leur confiance et ramène-les dans ton oasis\n📈 Nourris-les et regarde-les devenir énormes\n🐾 Selle le plus grand et file sur les dunes\n🌌 Cherche la robe cosmique : tout le monde la voit, un seul l'aura",
		en = "There is a hungry dragon in the dunes. You have grapes. Perfect.\n\n🍇 Toss grapes to wild animals in {pres} desert meadows\n🏡 Win their trust and lead them back to your oasis\n📈 Feed them every day and watch them become huge\n🐾 Saddle a grown one and ride over the dunes\n🌌 Look for the cosmic coat: everyone can see it, only one gets it",
		contenu = "On nourrit des animaux imaginaires pour les apprivoiser. Aucun combat, aucune poursuite, aucun vol entre joueurs.",
		genre = "Simulation",
		joueurs = 8,
		pourquoi = "le monde a huit refuges : un par joueur",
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
			brume = 1.5,
			couleur = { 250, 220, 180 },
			decalage = 0.08,
			declin = { 240, 150, 92 },
			densite = 0.32,
			eblouissement = 0.6,
		},
		belle = 16.6,
		etalonnage = { contraste = 0.09, saturation = 0.08, teinte = { 255, 247, 232 } },
		exterieur = { 130, 130, 130 },
		heure = 16.6,
		latitude = 24,
		luminosite = 2.9,
		nuages = { couleur = { 255, 250, 244 }, couverture = 0.28, densite = 0.45 },
	},
}
