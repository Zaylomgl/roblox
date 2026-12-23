--[[ « Mine et forge » : une carrière géante en gradins, du cuivre au bord jusqu'au magma au fond. ]]

return {
	nom = "mine",
	titre = "Mine & Forge Legends",
	emoji = "⛏️",
	mode = "mine",
	graine = 64,
	taille = 2048,
	grottes = 2,
	tyroliennes = 2,
	arches = 1,
	sousSol = "Rock",
	solChemin = "Ground",

	ravines = { bas = 60, haut = 180, force = 66, taille = 185 },
	falaises = { pas = 38, force = 0.65 },
	forme = function(x, z, N)
		local tx, tz = N.tordre(x, z, 260, 46)
		local d = math.sqrt(tx * tx + (tz + 180) ^ 2)
		local plateau = 150 + N.collines(x, z, 260, 4, 1) * 14
		-- fosse à gradins
		local fosse = N.marches((1 - N.lisse(70, 480, d)) * 150, 30, 0.72)
		-- montagnes tout autour
		local anneau = math.sqrt(x * x + (z - 60) ^ 2)
		local mont = N.lisse(620, 900, anneau) * (60 + 330 * N.cretes(tx, tz, 480, 5, 4))
		return plateau - fosse + mont
	end,

	matiere = function(x, z, h, pente, N, px, pz)
		local v = N.bruit(x, z, 28, 7) + 0.5 * N.bruit(x, z, 10, 8)
		local d = math.sqrt(x * x + (z + 180) ^ 2)
		if h > 270 and N.neige(x, z, h, pente, px, pz, 330) then
			return "Snow"
		elseif d < 80 and v > 0.05 then
			return "CrackedLava"
		elseif d < 170 and h < 40 and math.abs(N.collines(x, z, 70, 2, 21)) < 0.035 * (1.9 - d / 100) then
			return "CrackedLava" -- veines de lave qui rayonnent du cœur
		elseif d < 430 then
			if pente > 0.45 then -- parois : une couche de roche par gradin, un filet clair entre deux
				local y = h + N.collines(x, z, 120, 2, 23) * 9 + v * 2
				if y < 52 then
					return "Basalt"
				elseif y > 96 and y < 100 then
					return "Limestone"
				elseif y < 82 then
					return "Slate"
				elseif y < 122 then
					return "Sandstone"
				end
				return "Rock"
			end
			return if h < 60 then "Basalt" elseif v > 0.2 then "Rock" else "Ground"
		elseif pente > 0.95 + v * 0.2 then
			return N.roche(x, z, h, "Rock", "Slate", "Ground")
		elseif pente > 0.7 or h > 290 + v * 40 then
			return "Slate"
		end
		return if v > 0.4 then "LeafyGrass" elseif v < -0.5 then "Ground" else "Grass"
	end,

	mailleArbres = 28,
	nature = {
		hiver = true,
		flore = {
			{ "mousse", { Grass = 0.015, LeafyGrass = 0.03, Rock = 0.03 } },
		},
	},
	especes = {
		mort = {
			essence = "mort",
			nature = { ecorce = { couleur = { 126, 116, 106 } } },
			port = "boule",
			hauteur = { 16, 28 },
			rayon = { 6, 10 },
			matiere = "Rock",
			couleurTronc = { 126, 116, 106 },
		},
		sapin = {
			essence = "epicea",
			port = "cone",
			hauteur = { 34, 60 },
			rayon = { 8, 13 },
			matiere = "Mud",
			couleurTronc = { 88, 66, 50 },
		},
	},
	foret = function(x, z, h, pente, N)
		if math.sqrt(x * x + (z + 180) ^ 2) < 470 or pente > 0.95 or h > 330 then
			return 0
		end
		return N.lisse(-0.3, 0.2, N.collines(x, z, 220, 3, 13)) * 0.85,
			if N.hasard(x, z, 9) < 0.05 then "mort" else "sapin"
	end,

	photos = { { photo = { -40, 27, -40, 24, 18, -150, 62 } } }, -- le cœur de magma
	vues = { { de = { 330, 330, 330 }, vers = { -40, 60, -200 } } },
	lieux = {
		{
			cle = "depart",
			nom = "Bourg de l'Enclume",
			nomEn = "Anvil Town",
			x = 0,
			z = 520,
			r = 84,
			y = 152,
			fixe = true,
			genre = "bourg",
			sol = "Cobblestone",
		},
		{
			cle = "cuivre",
			nom = "Veine de cuivre",
			nomEn = "Copper Vein",
			x = 200,
			z = 268,
			r = 36,
			fixe = true,
			genre = "filons",
			rang = 1,
		},
		{
			cle = "fer",
			nom = "Carrière de fer",
			nomEn = "Iron Quarry",
			x = 360,
			z = -190,
			r = 36,
			fixe = true,
			genre = "filons",
			rang = 2,
		},
		{
			cle = "argent",
			nom = "Galerie d'argent",
			nomEn = "Silver Gallery",
			x = 40,
			z = -468,
			r = 34,
			fixe = true,
			genre = "filons",
			rang = 3,
		},
		{
			cle = "cristal",
			nom = "Terrasse de cristal",
			nomEn = "Crystal Terrace",
			x = -226,
			z = -226,
			r = 32,
			fixe = true,
			genre = "filons",
			rang = 4,
		},
		{
			cle = "magma",
			nom = "Cœur de magma",
			nomEn = "Magma Core",
			x = 24,
			z = -150,
			r = 34,
			fixe = true,
			genre = "filons",
			rang = 5,
		},
	},
	largeurChemin = 9,
	chemins = {
		{
			"depart",
			{ 120, 400 },
			"cuivre",
			{ 330, 60 },
			"fer",
			{ 250, -390 },
			"argent",
			{ -200, -400 },
			{ -290, -300 },
			"cristal",
			{ -170, -90 },
			{ -60, -40 },
			"magma",
		},
	},

	jeu = {
		minerais = {
			{ nom = "Cuivre", nomEn = "Copper", icone = "🟠", couleur = { 214, 122, 66 }, durete = 3, valeur = 4 },
			{ nom = "Fer", nomEn = "Iron", icone = "⚪", couleur = { 196, 200, 210 }, durete = 9, valeur = 16 },
			{ nom = "Argent", nomEn = "Silver", icone = "🔘", couleur = { 214, 228, 244 }, durete = 26, valeur = 60 },
			{
				nom = "Cristal",
				nomEn = "Crystal",
				icone = "🔮",
				couleur = { 150, 96, 246 },
				durete = 80,
				valeur = 230,
			},
			{
				nom = "Magmite",
				nomEn = "Magmite",
				icone = "🔥",
				couleur = { 255, 110, 40 },
				durete = 240,
				valeur = 900,
			},
		},
		-- Forger 3 minerais identiques : qualité tirée au sort. `chance` en %, `fois` = valeur.
		qualites = {
			{ nom = "ordinaire", nomEn = "Common", chance = 55, fois = 1.6 },
			{ nom = "solide", nomEn = "Sturdy", chance = 27, fois = 2.4 },
			{ nom = "raffinée", nomEn = "Refined", chance = 12, fois = 4 },
			{ nom = "héroïque", nomEn = "Heroic", chance = 5, fois = 9 },
			{ nom = "LÉGENDAIRE", nomEn = "LEGENDARY", chance = 1, fois = 30 },
		},
		objets = {
			{ "Dague", "Dagger" },
			{ "Épée", "Sword" },
			{ "Hache", "Axe" },
			{ "Marteau", "Hammer" },
			{ "Bouclier", "Shield" },
		},
	},
	monnaie = { nom = "Or", nomEn = "Gold", icone = "💰" },
	style = {
		murs = { { 226, 212, 186 }, { 206, 186, 156 }, { 214, 200, 180 } },
		mur = { 226, 212, 186 },
		murM = "Plaster",
		bois = { 92, 64, 46 },
		toit = { 128, 62, 48 },
		toitM = "ClayRoofTiles",
		pierre = { 124, 122, 120 },
		pierreM = "Cobblestone",
		accent = { 172, 56, 46 },
		lumiere = { 255, 190, 104 },
	},
	couleurs = {
		Grass = { 98, 118, 66 },
		LeafyGrass = { 76, 96, 56 },
		Ground = { 122, 100, 78 },
		Rock = { 120, 112, 106 },
		Slate = { 88, 90, 104 },
		Sandstone = { 158, 92, 62 },
		Limestone = { 176, 140, 98 },
		Basalt = { 52, 48, 58 },
		Mud = { 48, 70, 52 },
		Snow = { 236, 242, 250 },
		CrackedLava = { 255, 104, 28 },
		Cobblestone = { 134, 126, 116 },
	},
	lumiere = {
		heure = 16.4,
		latitude = 28,
		luminosite = 2.8,
		ambiance = { 66, 60, 64 },
		exterieur = { 130, 120, 122 },
		atmosphere = {
			densite = 0.3,
			decalage = 0.14,
			couleur = { 226, 204, 184 },
			declin = { 186, 130, 104 },
			eblouissement = 0.5,
			brume = 1.5,
		},
		nuages = { couverture = 0.5, densite = 0.5, couleur = { 255, 236, 220 } },
		etalonnage = { contraste = 0.1, saturation = 0.08, teinte = { 255, 248, 240 } },
	},
}
