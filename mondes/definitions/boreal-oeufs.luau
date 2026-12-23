--[[ Penguin Egg Heist : monde écrit par la fabrique (mondes/fabrique/), et libre d'être retouché.
	Le refaire : lune run mondes/fabriquer --paysage=boreal --mode=oeufs --relief=collines --graine=698260 --nom=boreal-oeufs --titre="Penguin Egg Heist"
]]

-- Milieu de la course : droit devant le camp, puis en S
local function AXE(z: number): number
	return 70 * math.sin(z / 260 + 0.2) * math.clamp((520 - z) / 240, 0, 1)
end

return {
	nom = "boreal-oeufs",
	titre = "Penguin Egg Heist",
	titres = { "#f2fbff", "#5fd0ff" },
	emoji = "🐧",
	mode = "oeufs",
	fabrique = { numero = 1, paysage = "boreal", relief = "collines", version = 2 },
	graine = 698260,
	taille = 2048,
	mer = 0,
	tyroliennes = 1,
	grottes = 1,
	arches = 0,
	aurore = true,
	sousSol = "Rock",
	solChemin = "Ground",
	herbeVillage = "Snow",
	ravines = { taille = 140, bas = 70, force = 28, haut = 170 },
	falaises = { force = 0.55, pas = 36 },
	forme = function(x, z, N)
		local tx, tz = N.tordre(x, z, 360, 56)
		local e = x - AXE(z) + 24 * N.bruit(x, z, 150, 2)
		local cote = N.lisse(84, 330, math.abs(e)) * N.lisse(590, 330, z)
		local h = 14 + N.lisse(420, -700, z) * 26 + N.collines(x, z, 210, 3, 1) * 9
		h += cote * (64 + 98 * N.collines(tx, tz, 240, 4, 3))
		h += (-40 - h) * N.lisse(118, 270, e * -1 + 60 * N.collines(x, z, 260, 3, 6)) * N.lisse(-820, -560, z)
		h = math.max(h, 130 - 0.56 * math.sqrt((x - 120) ^ 2 + (z - -230) ^ 2 + 500))
		local bord = math.max(math.abs(tx) * 1.2, math.abs(tz)) + 60 * N.collines(x, z, 330, 3, 7)
		h += (-38 - h) * N.lisse(720, 940, bord)
		local v = math.sqrt((x - 10) ^ 2 * 0.8 + (z + 905) ^ 2)
		h += 330 * 1.2 * math.max(0, 1 - v / 480) ^ 1.15 * (0.34 + 0.95 * N.cretes(tx, tz, 460, 4, 5))
		return h
	end,
	matiere = function(x, z, h, pente, N, px, pz)
		local v = N.bruit(x, z, 32, 7) + 0.5 * N.bruit(x, z, 12, 8)
		local zone = z + v * 24
		if pente < 0.72 and h > 6 + v * 2 and h < 150 then
			if zone > 236 then
				return if v > 0.34 then "Glacier" else "Snow"
			elseif zone > -10 then
				return if v > 0.34 then "Salt" else "Snow"
			elseif zone > -260 then
				return if v > 0.34 then "LeafyGrass" else "Salt"
			elseif zone > -520 then
				return if v > 0.34 then "Snow" else "Glacier"
			else
				return if v > 0.34 then "Glacier" else "Slate"
			end
		end
		if h < 3 + v * 2 then
			return if v > 0 then "Glacier" else "Snow"
		end
		if h > -15 and N.neige(x, z, h, pente, px, pz, 70) then
			return "Snow"
		end
		if pente > 1 + v * 0.2 then
			return N.roche(x, z, h, "Rock", "Slate", "Glacier")
		elseif pente > 0.72 + v * 0.12 then
			return if h > 130 then "Snow" else "Snow"
		elseif h > 270 + v * 40 then
			return "Snow"
		end
		return if v > 0.42 then "Salt" elseif v < -0.86 then "Ground" else "Snow"
	end,
	mailleArbres = 26,
	nature = {
		champignons = false,
		flore = {
			{
				"mousse",
				{ Salt = 0.01, Snow = 0.012 },
				{ H = 0.6, R = 1.9, couleur = { 240, 245, 252 }, relief = 0.1, seconde = { 226, 236, 250 } },
			},
		},
		fougere = { { 168, 148, 112 }, { 148, 130, 100 }, { 186, 166, 130 } },
		herbe = {
			couleurs = { { 198, 194, 170 }, { 176, 174, 154 }, { 216, 212, 192 } },
			epis = { 214, 206, 180 },
			fleurs = { { 236, 242, 250 }, { 150, 180, 226 }, { 214, 84, 84 } },
			hauteur = 1.5,
		},
		hiver = true,
		roche = { couleur = { 128, 136, 148 }, force = 0.6, lichen = { 206, 214, 226 } },
	},
	especes = {
		bouleau = {
			matiere = "LeafyGrass",
			nature = { feuillage = { couleurs = { { 214, 186, 96 }, { 196, 166, 80 }, { 230, 206, 124 } } } },
			couleurTronc = { 222, 218, 212 },
			essence = "bouleau",
			hauteur = { 28, 42 },
			port = "boule",
			rayon = { 7, 11 },
			tronc = "Limestone",
		},
		meleze = {
			matiere = "LeafyGrass",
			nature = { feuillage = { couleurs = { { 206, 158, 66 }, { 186, 138, 56 }, { 220, 178, 88 } } } },
			couleurTronc = { 98, 74, 58 },
			essence = "epicea",
			hauteur = { 32, 52 },
			port = "cone",
			rayon = { 7, 11 },
		},
		mort = {
			matiere = "Rock",
			nature = { ecorce = { couleur = { 128, 122, 122 } } },
			couleurTronc = { 128, 122, 122 },
			essence = "mort",
			hauteur = { 16, 28 },
			port = "boule",
			rayon = { 6, 10 },
		},
		sapinBlanc = {
			matiere = "Mud",
			couleurTronc = { 82, 64, 54 },
			essence = "epicea",
			hauteur = { 36, 66 },
			neige = true,
			port = "cone",
			rayon = { 8, 13 },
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
			return bois * 0.35, if autre then "sapinBlanc" else "bouleau"
		elseif zone > -10 then
			return bois * 1, if autre then "sapinBlanc" else "sapinBlanc"
		elseif zone > -260 then
			return bois * 0.9, if autre then "bouleau" else "meleze"
		elseif zone > -520 then
			return bois * 0.25, if autre then "meleze" else "sapinBlanc"
		end
		return bois * 0.2, if autre then "sapinBlanc" else "sapinBlanc"
	end,
	photos = {
		{ photo = { 60, 7, 180, 56, 15, 106, 56 } },
		{ photo = { -277, 95, -166, -80, 10, -400, 58 } },
		{ photo = { 103, 30, 461, 62, 10, 348, 58 } },
		{ photo = { -355, 95, 845, 0, 10, 640, 58 } },
	},
	affiche = {
		icone = {
			camera = { 60, 5, 180, 56, 15, 106, 50 },
			sujets = { { "selle5", 16, -3.4, 28 }, { "voleur", 10.5, 2.4, -18 }, { "oeuf3", 10.5, 2.4, 0, 5.8 } },
		},
		miniature = {
			camera = { 60, 6, 180, 56, 15, 106, 56 },
			sujets = {
				{ "selle5", 21, -7, 38 },
				{ "voleur", 12.5, 3, -20 },
				{ "oeuf4", 12.5, 3, 0, 5.8 },
				{ "selle2", 33, 14, -40 },
			},
		},
	},
	lieux = {
		{
			nom = "Station de la Banquise",
			cle = "depart",
			nomEn = "Ice Floe Station",
			x = 0,
			z = 640,
			r = 150,
			y = 16,
			fixe = true,
			genre = "enclos",
		},
		{
			nom = "Nid de la banquise",
			cle = "nid1",
			nomEn = "Ice Floe Nest",
			x = 62,
			z = 348,
			r = 40,
			fixe = true,
			genre = "nid",
			rang = 1,
		},
		{
			nom = "Nid des sapins blancs",
			cle = "nid2",
			nomEn = "White Pine Nest",
			x = 56,
			z = 106,
			r = 42,
			fixe = true,
			genre = "nid",
			rang = 2,
		},
		{
			nom = "Nid des mélèzes",
			cle = "nid3",
			nomEn = "Larch Nest",
			x = -32,
			z = -122,
			r = 44,
			fixe = true,
			genre = "nid",
			rang = 3,
		},
		{
			nom = "Nid du glacier bleu",
			cle = "nid4",
			nomEn = "Blue Glacier Nest",
			x = -80,
			z = -400,
			r = 46,
			fixe = true,
			genre = "nid",
			rang = 4,
		},
		{
			nom = "Nid de l'aurore",
			cle = "nid5",
			nomEn = "Aurora Nest",
			x = -48,
			z = -642,
			r = 48,
			fixe = true,
			genre = "nid",
			rang = 5,
		},
	},
	largeurChemin = 11,
	chemins = {
		{ "depart", "nid1", { 62, 230 }, "nid2", { 12, -10 }, "nid3", { -50, -260 }, "nid4", { -68, -520 }, "nid5" },
	},
	jeu = {
		bete = { fr = "manchot", en = "penguin", ens = "penguins", frs = "manchots", icone = "🐧" },
		creature = "manchot",
		dinos = { { 52, 60, 84 }, { 44, 92, 140 }, { 86, 62, 134 }, { 150, 86, 44 }, { 24, 30, 56 } },
		rangs = {
			{
				nom = "Commun",
				taille = 1,
				nomEn = "Common",
				couleur = { 62, 72, 98 },
				eclosion = 8,
				revenu = 1,
				tache = { 250, 190, 70 },
				vitesse = 17.5,
			},
			{
				nom = "Rare",
				taille = 1.15,
				nomEn = "Rare",
				couleur = { 70, 130, 200 },
				eclosion = 15,
				revenu = 3,
				tache = { 190, 230, 255 },
				vitesse = 26,
			},
			{
				nom = "Épique",
				taille = 1.3,
				nomEn = "Epic",
				couleur = { 120, 84, 190 },
				eclosion = 25,
				revenu = 8,
				tache = { 230, 170, 255 },
				vitesse = 35,
			},
			{
				nom = "Légendaire",
				taille = 1.5,
				nomEn = "Legendary",
				couleur = { 230, 150, 60 },
				eclosion = 40,
				revenu = 20,
				tache = { 255, 236, 170 },
				vitesse = 44,
			},
			{
				nom = "Mythique",
				taille = 1.8,
				nomEn = "Mythic",
				couleur = { 40, 200, 170 },
				eclosion = 60,
				revenu = 50,
				tache = { 190, 255, 120 },
				vitesse = 53,
			},
		},
	},
	monture = "dino",
	monnaie = { nom = "Pièces", nomEn = "Coins", icone = "💰" },
	climat = { brume = 1, clair = 5, neige = 4, nuageux = 2 },
	prenoms = { "Aila", "Nilla", "Joki", "Marja", "Ante", "Risten", "Elle", "Matti", "Sanna", "Áilu" },
	plantes = {
		{ "Airelle", "Lingonberry", { 206, 50, 60 } },
		{ "Mûre arctique", "Cloudberry", { 250, 170, 80 } },
		{ "Thé du Labrador", "Labrador Tea", { 190, 200, 150 } },
		{ "Fleur de givre", "Frost Flower", { 200, 232, 255 } },
	},
	faune = {
		{ nom = "renne", fr = "Renne", en = "Reindeer", bois = 2.4, couleur = { 142, 122, 106 }, haut = 3.6 },
		{
			nom = "lagopede",
			fr = "Lagopède",
			en = "Ptarmigan",
			oiseau = {
				bec = { 50, 50, 54 },
				corps = 0.95,
				cou = 0.3,
				couleur = { 244, 246, 250 },
				haut = 1.2,
				longBec = 0.3,
				pattes = { 230, 232, 238 },
			},
			rare = 1,
		},
		{
			nom = "loup",
			fr = "Loup gris",
			en = "Gray wolf",
			cou = 0.28,
			couleur = { 150, 152, 160 },
			haut = 2.5,
			queue = 1.7,
			rare = 2,
			tete = 0.44,
		},
	},
	plume = { 236, 238, 244 },
	recit = {
		{
			"La glace craque",
			"The Ice Is Cracking",
			"La banquise s'est ouverte sous la colonie. Il faut mettre les œufs au chaud, même si les mères ne comprennent pas.",
			"The floe split under the colony. The eggs need a warm place, even if the mothers don't understand.",
			"oeuf",
			3,
			"Rapporte %d œufs",
			"Bring back %d eggs",
		},
		{
			"Rien que du poisson ?",
			"Nothing But Fish?",
			"Joki leur a donné du hareng. Ils l'ont enterré dans la neige. Essayons autre chose.",
			"Joki gave them herring. They buried it in the snow. Let's try something else.",
			"plante",
			8,
			"Cueille %d plantes",
			"Pick %d plants",
		},
		{
			"Un plumage impossible",
			"Impossible Feathers",
			"Aila a noté la date, l'heure et la couleur. Puis elle a barré la couleur : il n'existe pas de mot.",
			"Aila wrote down the date, the time and the color. Then she crossed out the color: there is no word for it.",
			"mutation",
			1,
			"Obtiens un manchot mutant",
			"Hatch a mutant penguin",
		},
		{
			"Au-dessus du blizzard",
			"Above The Blizzard",
			"D'en haut, on voit où la glace tient encore. La colonie a besoin de cette carte.",
			"From up there you can see where the ice still holds. The colony needs that map.",
			"sommet",
			1,
			"Plante ton drapeau au sommet",
			"Plant your flag on the summit",
		},
		{
			"Sous l'aurore",
			"Under The Aurora",
			"La plus vieille mère attendait que le ciel devienne vert. Ce soir, elle regarde ailleurs exprès.",
			"The oldest mother was waiting for the sky to turn green. Tonight she looks away on purpose.",
			"dore",
			1,
			"Rapporte un œuf doré",
			"Bring back a golden egg",
		},
	},
	page = {
		fr = "Il se dandine. Il glisse. Et il court PLUS VITE que toi.\n\n🥚 Attrape des œufs dans {nids} nids gelés\n🐧 Élève une colonie de manchots qui gagne des pièces\n🌌 Certains naissent géants, arc-en-ciel ou cosmiques\n🔁 Trois pareils en font un doré\n🧊 Monte ton plus beau manchot sous les aurores",
		en = "It waddles. It slides. It is FASTER than you.\n\n🥚 Grab eggs from {nids} frozen nests\n🐧 Raise a penguin colony that earns coins\n🌌 Some eggs hatch giant, rainbow or cosmic penguins\n🔁 Three alike make one golden penguin\n🧊 Ride your favorite penguin under the northern lights",
		contenu = "Une créature imaginaire (manchot) poursuit le joueur ; s'il est touché, il perd l'œuf et repart. Pas de sang, pas d'arme.",
		genre = "Simulation",
		joueurs = 8,
		pourquoi = "le monde a huit enclos : un par joueur",
	},
	style = {
		lumiere = { 255, 196, 110 },
		accent = { 66, 140, 190 },
		bois = { 96, 72, 56 },
		mur = { 158, 62, 50 },
		murM = "WoodPlanks",
		murs = { { 158, 62, 50 }, { 178, 84, 58 }, { 74, 96, 120 } },
		neige = true,
		pierre = { 136, 142, 152 },
		pierreM = "Slate",
		toit = { 122, 88, 64 },
		toitM = "WoodPlanks",
		tour = "bois",
	},
	couleurs = {
		Cobblestone = { 156, 164, 178 },
		Glacier = { 158, 206, 236 },
		Ground = { 138, 118, 102 },
		LeafyGrass = { 206, 160, 72 },
		Limestone = { 214, 206, 196 },
		Mud = { 62, 84, 74 },
		Pavement = { 176, 184, 196 },
		Rock = { 112, 120, 132 },
		Salt = { 194, 208, 230 },
		Slate = { 88, 98, 114 },
		Snow = { 212, 222, 238 },
	},
	eau = { couleur = { 34, 78, 104 }, reflet = 0.85, transparence = 0.35, vague = 0.03, vitesse = 3 },
	lumiere = {
		ambiance = { 72, 78, 92 },
		atmosphere = {
			brume = 1.9,
			couleur = { 216, 228, 244 },
			decalage = 0.08,
			declin = { 220, 176, 170 },
			densite = 0.32,
			eblouissement = 0.4,
		},
		belle = 9.2,
		etalonnage = { contraste = 0.09, saturation = 0.04, teinte = { 248, 250, 255 } },
		exterieur = { 136, 144, 160 },
		heure = 9.2,
		latitude = 58,
		luminosite = 2.7,
		nuages = { couleur = { 255, 250, 244 }, couverture = 0.45, densite = 0.45 },
	},
}
