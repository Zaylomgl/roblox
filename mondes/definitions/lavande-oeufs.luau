--[[ Steal A Goose Egg : monde écrit par la fabrique (mondes/fabrique/), et libre d'être retouché.
	Le refaire : lune run mondes/fabriquer --paysage=lavande --mode=oeufs --relief=collines --graine=698451 --nom=lavande-oeufs --titre="Steal A Goose Egg"
]]

-- Milieu de la course : droit devant le camp, puis en S
local function AXE(z: number): number
	return 120 * math.sin(z / 270 + 4.4) * math.clamp((520 - z) / 240, 0, 1)
end

return {
	nom = "lavande-oeufs",
	titre = "Steal A Goose Egg",
	titres = { "#fdf3ff", "#a874ff" },
	emoji = "🦢",
	mode = "oeufs",
	fabrique = { numero = 5, paysage = "lavande", relief = "collines", version = 2 },
	graine = 698451,
	taille = 2048,
	mer = 0,
	tyroliennes = 1,
	moulin = true,
	grottes = 1,
	arches = 1,
	sousSol = "Limestone",
	solChemin = "Sandstone",
	bloc = "Limestone",
	ravines = { taille = 160, bas = 70, force = 34, haut = 170 },
	falaises = { force = 0.55, pas = 30 },
	forme = function(x, z, N)
		local tx, tz = N.tordre(x, z, 360, 56)
		local e = x - AXE(z) + 24 * N.bruit(x, z, 150, 2)
		local cote = N.lisse(84, 330, math.abs(e)) * N.lisse(590, 330, z)
		local h = 14 + N.lisse(420, -700, z) * 44 + N.collines(x, z, 210, 3, 1) * 9
		h += cote * (58 + 94 * N.collines(tx, tz, 240, 4, 3))
		h += (-12 - h) * (1 - N.lisse(
			64,
			108,
			math.sqrt((x - -280) ^ 2 + ((z - -40) * 0.7) ^ 2) + 26 * N.bruit(x, z, 90, 6)
		))
		h = math.max(h, 126 - 0.56 * math.sqrt((x - 130) ^ 2 + (z - -250) ^ 2 + 500))
		local bord = math.max(math.abs(tx) * 1.18, math.abs(tz)) + 60 * N.collines(x, z, 330, 3, 7)
		h += (-38 - h) * N.lisse(720, 940, bord)
		local v = math.sqrt((x - 110) ^ 2 * 0.8 + (z + 905) ^ 2)
		h += 330 * math.max(0, 1 - v / 500) ^ 1.45
		return h
	end,
	matiere = function(x, z, h, pente, N)
		local v = N.bruit(x, z, 32, 7) + 0.5 * N.bruit(x, z, 12, 8)
		local zone = z + v * 24
		if pente < 0.72 and h > 6 + v * 2 and h < 150 then
			if zone > 236 then
				return if v > 0.34 then "Grass" else "LeafyGrass"
			elseif zone > -10 then
				return if v > 0.34 then "Ground" else "Grass"
			elseif zone > -260 then
				return if v > 0.34 then "Ground" else "Salt"
			elseif zone > -520 then
				return if v > 0.34 then "Limestone" else "Grass"
			else
				return if v > 0.34 then "Sandstone" else "Sand"
			end
		end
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
		local e = math.abs(x - AXE(z))
		if h < 6 or pente > 0.9 or h > 300 or e < 22 + 26 * N.hasard(x, z, 4) then
			return 0
		end
		local bois = 0.16 + 0.62 * N.lisse(-0.22, 0.3, N.collines(x, z, 170, 3, 13)) * N.lisse(20, 120, e)
		local zone, autre = z + 50 * N.bruit(x, z, 90, 16), N.hasard(x, z, 9) < 0.36
		if zone > 236 then
			return bois * 0.2, if autre then "olivier" else "cypres"
		elseif zone > -10 then
			return bois * 0.9, if autre then "olivier" else "olivier"
		elseif zone > -260 then
			return bois * 0.2, if autre then "olivier" else "cypres"
		elseif zone > -520 then
			return bois * 0.8, if autre then "pin" else "chene"
		end
		return bois * 0.3, if autre then "cypres" else "pin"
	end,
	photos = {
		{ photo = { -26, 7, 423, -42, 15, 338, 56 } },
		{ photo = { -355, 95, 845, 0, 10, 640, 58 } },
		{ photo = { -121, 17, -209, -94, 10, -136, 58 } },
		{ photo = { 119, 95, -88, 14, 10, -376, 58 } },
	},
	affiche = {
		icone = {
			camera = { -26, 5, 423, -42, 15, 338, 50 },
			sujets = { { "selle5", 16, 3.4, -28 }, { "voleur", 10.5, -2.4, 18 }, { "oeuf3", 10.5, -2.4, 0, 5.8 } },
		},
		miniature = {
			camera = { -26, 6, 423, -42, 15, 338, 56 },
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
			nom = "Mas des Oies",
			cle = "depart",
			nomEn = "Goose Farm",
			x = 0,
			z = 640,
			r = 150,
			y = 16,
			fixe = true,
			genre = "enclos",
		},
		{
			nom = "Nid du champ de lavande",
			cle = "nid1",
			nomEn = "Lavender Field Nest",
			x = -42,
			z = 338,
			r = 40,
			fixe = true,
			genre = "nid",
			rang = 1,
		},
		{
			nom = "Nid des oliviers",
			cle = "nid2",
			nomEn = "Olive Grove Nest",
			x = -138,
			z = 116,
			r = 42,
			fixe = true,
			genre = "nid",
			rang = 2,
		},
		{
			nom = "Nid des blés",
			cle = "nid3",
			nomEn = "Wheat Field Nest",
			x = -94,
			z = -136,
			r = 44,
			fixe = true,
			genre = "nid",
			rang = 3,
		},
		{
			nom = "Nid de la garrigue",
			cle = "nid4",
			nomEn = "Scrubland Nest",
			x = 14,
			z = -376,
			r = 46,
			fixe = true,
			genre = "nid",
			rang = 4,
		},
		{
			nom = "Nid des ocres",
			cle = "nid5",
			nomEn = "Ochre Cliff Nest",
			x = 102,
			z = -644,
			r = 48,
			fixe = true,
			genre = "nid",
			rang = 5,
		},
	},
	largeurChemin = 11,
	chemins = {
		{ "depart", "nid1", { -102, 230 }, "nid2", { -112, -10 }, "nid3", { -34, -260 }, "nid4", { 74, -520 }, "nid5" },
	},
	jeu = {
		bete = { fr = "oie", en = "goose", ens = "geese", frs = "oies", icone = "🦢" },
		creature = "oie",
		dinos = { { 238, 234, 224 }, { 176, 186, 198 }, { 178, 160, 206 }, { 226, 200, 140 }, { 90, 84, 96 } },
		rangs = {
			{
				nom = "Commun",
				taille = 1,
				nomEn = "Common",
				couleur = { 246, 242, 232 },
				eclosion = 8,
				revenu = 1,
				tache = { 150, 116, 206 },
				vitesse = 17.5,
			},
			{
				nom = "Rare",
				taille = 1.15,
				nomEn = "Rare",
				couleur = { 150, 190, 226 },
				eclosion = 15,
				revenu = 3,
				tache = { 250, 250, 244 },
				vitesse = 26,
			},
			{
				nom = "Épique",
				taille = 1.3,
				nomEn = "Epic",
				couleur = { 166, 124, 220 },
				eclosion = 25,
				revenu = 8,
				tache = { 240, 220, 255 },
				vitesse = 35,
			},
			{
				nom = "Légendaire",
				taille = 1.5,
				nomEn = "Legendary",
				couleur = { 250, 206, 70 },
				eclosion = 40,
				revenu = 20,
				tache = { 255, 246, 200 },
				vitesse = 44,
			},
			{
				nom = "Mythique",
				taille = 1.8,
				nomEn = "Mythic",
				couleur = { 244, 120, 100 },
				eclosion = 60,
				revenu = 50,
				tache = { 255, 224, 130 },
				vitesse = 53,
			},
		},
	},
	monture = "dino",
	monnaie = { nom = "Pièces", nomEn = "Coins", icone = "💰" },
	climat = { clair = 8, nuageux = 2, orage = 1, pluie = 1 },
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
			"Qui a peur d'une oie ?",
			"Who's Afraid Of A Goose?",
			"Marius a ri. Marius est maintenant dans l'olivier. Il demande si tu peux aller chercher les œufs à sa place.",
			"Marius laughed. Marius is now up the olive tree. He wonders if you could fetch the eggs instead.",
			"oeuf",
			3,
			"Rapporte %d œufs",
			"Bring back %d eggs",
		},
		{
			"Un menu de reine",
			"A Menu Fit For A Queen",
			"Le grain ne leur plaît pas. Elles veulent du thym, du miel et qu'on leur parle poliment.",
			"Grain won't do. They want thyme, honey and good manners.",
			"plante",
			8,
			"Cueille %d plantes",
			"Pick %d plants",
		},
		{
			"Une plume pas comme les autres",
			"An Odd Feather",
			"Mireille l'a mise dans son chapeau. Depuis, le chapeau change de couleur à midi.",
			"Mireille put it in her hat. Since then, the hat changes color at noon.",
			"mutation",
			1,
			"Obtiens une oie mutante",
			"Hatch a mutant goose",
		},
		{
			"La plus haute des collines",
			"The Highest Hill",
			"De là-haut, on entend cancaner tout le pays. Honoré dit qu'elles se passent le mot sur toi.",
			"From up there you can hear the whole country honk. Honoré says they are talking about you.",
			"sommet",
			1,
			"Plante ton drapeau au sommet",
			"Plant your flag on the summit",
		},
		{
			"La poule aux œufs d'or était une oie",
			"It Was Always A Goose",
			"L'histoire se trompait d'oiseau. Elle se dandine jusqu'à toi, pose l'œuf, et repart sans se retourner.",
			"The old tale got the bird right after all. She waddles up, sets the egg down and leaves without looking back.",
			"dore",
			1,
			"Rapporte un œuf doré",
			"Bring back a golden egg",
		},
	},
	page = {
		fr = "COIN. C'est le bruit de tes mauvaises décisions.\n\n🥚 Vole des œufs dans {nids} nids, au milieu de la lavande\n🦢 Fais éclore des oies qui gagnent des pièces et te jugent\n🌈 Oies géantes, arc-en-ciel, cosmiques. Oui, vraiment\n🔁 Réunis trois oies en une oie dorée\n🌾 Traverse les collines violettes à dos d'oie",
		en = "HONK. That is the sound of your bad decisions.\n\n🥚 Steal eggs from {nids} nests in the lavender fields\n🦢 Hatch geese that earn coins and judge you\n🌈 Giant geese, rainbow geese, cosmic geese. Yes, really\n🔁 Merge three geese into a golden goose\n🌾 Ride your goose through purple hills at sunset",
		contenu = "Une créature imaginaire (oie) poursuit le joueur ; s'il est touché, il perd l'œuf et repart. Pas de sang, pas d'arme.",
		genre = "Simulation",
		joueurs = 8,
		pourquoi = "le monde a huit enclos : un par joueur",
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
			couleur = { 236, 222, 212 },
			decalage = 0.08,
			declin = { 226, 164, 124 },
			densite = 0.32,
			eblouissement = 0.6,
		},
		belle = 17,
		etalonnage = { contraste = 0.09, saturation = 0.08, teinte = { 255, 248, 236 } },
		exterieur = { 130, 130, 130 },
		heure = 17,
		latitude = 40,
		luminosite = 2.8,
		nuages = { couleur = { 255, 250, 244 }, couverture = 0.45, densite = 0.45 },
	},
}
