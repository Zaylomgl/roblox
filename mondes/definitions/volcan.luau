--[[ Île volcanique du Nord : sable noir, coulées de lave, glacier, mousse vert vif. ]]

return {
	nom = "volcan",
	titre = "Ash & Ice Island",
	emoji = "🌋",
	mode = "exploration",
	graine = 312,
	taille = 4096,
	mer = 0,
	tyroliennes = 3,
	thermiques = 8,
	grottes = 4,
	arches = 1,
	sousSol = "Basalt",
	solChemin = "Asphalt",

	ravines = { bas = 60, haut = 190, force = 58, taille = 165 },
	falaises = { pas = 38, force = 0.6 },
	bloc = "Basalt",
	forme = function(x, z, N)
		local tx, tz = N.tordre(x, z, 700, 170)
		local r = math.sqrt(tx * tx + tz * tz)
		local cote = 1 - N.lisse(1050, 1720, r + 180 * N.bruit(x, z, 520, 3))
		local h = -44 + cote * 60 + N.collines(tx, tz, 420, 4, 1) * 26 * cote
		-- grand volcan et son cratère
		local v = math.sqrt((tx - 260) ^ 2 + (tz + 380) ^ 2)
		local cone = math.max(0, 1 - v / 900)
		h += 560 * cone ^ 1.75 + N.cretes(x, z, 300, 4, 5) * 46 * N.lisse(0, 0.35, cone) * N.lisse(120, 260, v)
		h -= 150 * (1 - N.lisse(70, 150, v))
		-- barrancos : la pluie creuse des ravins en étoile, qui s'élargissent vers le bas
		local angle = math.atan2(tz + 380, tx - 260) + 0.22 * N.bruit(x, z, 190, 50)
		local sillon = math.abs(math.sin(angle * 8 + N.bruit(x, z, 420, 51) * 2.4))
		h -= (1 - sillon) ^ 2 * 46 * N.lisse(0.12, 0.4, cone) * N.lisse(150, 330, v)
		-- montagnes glacées à l'ouest
		local g = math.max(0, 1 - math.sqrt((tx + 880) ^ 2 + (tz + 160) ^ 2) / 780)
		h += N.cretes(tx, tz, 620, 5, 6) * 470 * N.lisse(0, 0.6, g)
		return h
	end,

	matiere = function(x, z, h, pente, N, px, pz)
		local v = N.bruit(x, z, 34, 7) + 0.5 * N.bruit(x, z, 12, 8)
		local volcan = math.sqrt((x - 260) ^ 2 + (z + 380) ^ 2) + 60 * N.bruit(x, z, 170, 9)
		-- coulées : rubans qui descendent du cratère
		if volcan < 105 then
			return "CrackedLava"
		elseif volcan < 860 then
			local angle = math.atan2(z + 380, x - 260) + 0.16 * N.bruit(x, z, 150, 15)
			local ruban = math.abs(math.sin(angle * 1.5 + 0.7)) * volcan
			if ruban < 13 + volcan * 0.012 and h > 6 and N.bruit(x, z, 70, 16) > -0.55 then
				return "CrackedLava"
			elseif ruban < 40 then
				return "Basalt"
			end
		end
		if h < 9 + v * 3 and pente < 0.8 then
			return "Asphalt" -- sable noir (couleur changée plus bas)
		end
		if x < -330 and h > 110 and N.neige(x, z, h, pente, px, pz, 150) then
			return if v > 0.5 and pente < 0.8 then "Glacier" else "Snow"
		end
		if h > 260 + v * 40 or pente > 0.95 + v * 0.2 then
			return N.roche(x, z, h, "Basalt", "Slate", "Rock")
		elseif pente > 0.66 + v * 0.12 or h > 170 + v * 40 then
			return if v > 0.1 then "Ground" else "Slate" -- cendre et scories
		end
		return if v > 0.1 then "LeafyGrass" elseif v > -0.5 then "Grass" else "Ground"
	end,

	mailleArbres = 40,
	nature = {
		rivage = "Asphalt",
		flore = {
			{ "mousse", { Basalt = 0.035, Grass = 0.012 }, { couleur = { 122, 134, 58 } } },
		},
		herbe = {
			couleurs = { { 134, 144, 66 }, { 112, 126, 56 }, { 162, 162, 86 } },
			fleurs = { { 132, 96, 178 }, { 156, 116, 196 }, { 236, 232, 236 } }, -- lupins
			epis = { 196, 168, 104 },
		},
		roche = { couleur = { 66, 64, 68 }, lichen = { 118, 128, 78 }, force = 0.7, relief = 1.9 },
		sols = {
			Grass = { { "touffe", 0.52 }, { "fleurs", 0.16 }, { "rocher", 0.03 } },
			LeafyGrass = { { "touffe", 0.42 }, { "fleurs", 0.1 }, { "buisson", 0.03 }, { "rocher", 0.03 } },
			Ground = { { "touffe", 0.12 }, { "rocher", 0.06, 0 } },
			Basalt = { { "rocher", 0.09, 1.2 }, { "touffe", 0.02 } },
			Asphalt = { { "rocher", 0.05 } },
			Slate = { { "rocher", 0.07, 1.2 }, { "touffe", 0.04 } },
			Rock = { { "rocher", 0.07 } },
		},
	},
	especes = {
		mort = {
			essence = "mort",
			nature = { ecorce = { couleur = { 66, 60, 58 } } },
			port = "boule",
			hauteur = { 16, 28 },
			rayon = { 6, 10 },
			matiere = "Basalt",
			couleurTronc = { 66, 60, 58 },
		},
		bouleau = {
			essence = "bouleau",
			port = "boule",
			hauteur = { 18, 28 },
			rayon = { 7, 10 },
			matiere = "LeafyGrass",
			couleurTronc = { 200, 196, 188 },
			tronc = "Limestone",
		},
	},
	foret = function(x, z, h, pente, N)
		if h < 14 or h > 110 or pente > 0.5 then
			return 0
		end
		return N.lisse(0.1, 0.5, N.collines(x, z, 260, 3, 13)) * 0.7,
			if N.hasard(x, z, 9) < 0.12 then "mort" else "bouleau"
	end,

	volumes = function(R)
		local liste = {
			{
				genre = "arche",
				x = 1130,
				y = -16,
				z = 760,
				rx = 60,
				ry = 70,
				r2 = 22,
				cap = 0.4,
				rugueux = 8,
				grain = 22,
				matiere = "Basalt",
			},
		}
		for k, p in { { 980, 1130, 26, 96 }, { 1060, 1210, 17, 66 }, { 900, 1230, 12, 46 }, { 1240, 980, 20, 78 } } do -- aiguilles en mer
			table.insert(liste, {
				genre = "cone",
				x = p[1],
				y = -44,
				z = p[2],
				rx = p[3] * 1.3,
				r2 = 3,
				ry = p[4] + 44,
				courbe = 0.8,
				rugueux = 7,
				grain = 14 + k,
				matiere = "Basalt",
			})
		end
		-- orgues basaltiques derrière la plage
		for k = 0, 40 do
			local x, z = 520 + (k % 14) * 9.5, 1010 + math.floor(k / 14) * 9 + (k % 2) * 4
			table.insert(liste, {
				genre = "cone",
				x = x,
				y = R.hauteur(x, z) - 8,
				z = z,
				rx = 5.2,
				r2 = 5,
				ry = 26 + 26 * R.N.hasard(k, 3, 2),
				rugueux = 0,
				matiere = "Basalt",
			})
		end
		return liste
	end,

	photos = { { photo = { 380, 14, 1010, 440, 40, 600, 55 } }, { photo = { 505, 4, 945, 420, 60, 700, 62 } } },
	vues = { { de = { 1180, 190, 1240 }, vers = { 260, 160, -300 } } },
	lieux = {
		{
			cle = "depart",
			nom = "Hameau de Vik",
			nomEn = "Vik Hamlet",
			x = 430,
			z = 860,
			r = 72,
			genre = "village",
			sol = "Ground",
		},
		{
			cle = "plage",
			nom = "Plage de sable noir",
			nomEn = "Black Sand Beach",
			x = 880,
			z = 830,
			r = 40,
			y = 6,
			genre = "epave",
		},
		{
			cle = "geysers",
			nom = "Champ de geysers",
			nomEn = "Geyser Field",
			x = 900,
			z = 260,
			r = 46,
			genre = "source",
		},
		{
			cle = "cratere",
			fixe = true,
			nom = "Bord du cratère",
			nomEn = "Crater Rim",
			x = 430,
			z = -240,
			r = 26,
			genre = "belvedere",
		},
		{
			cle = "station",
			nom = "Station scientifique",
			nomEn = "Science Station",
			x = 760,
			z = -780,
			r = 40,
			genre = "station",
		},
		{
			cle = "coulee",
			nom = "Coulée de feu",
			nomEn = "River of Fire",
			x = 120,
			z = -1020,
			r = 34,
			genre = "pierres",
		},
		{
			cle = "avion",
			nom = "Avion oublié",
			nomEn = "Forgotten Plane",
			x = -430,
			z = -960,
			r = 38,
			genre = "avion",
		},
		{ cle = "glacier", nom = "Grotte de glace", nomEn = "Ice Cave", x = -700, z = -420, r = 36, genre = "camp" },
		{ cle = "col", nom = "Col du vent", nomEn = "Windy Pass", x = -620, z = 180, r = 30, genre = "belvedere" },
		{
			cle = "phare",
			nom = "Phare des brumes",
			nomEn = "Mist Lighthouse",
			x = -430,
			z = 860,
			r = 34,
			genre = "phare",
		},
	},
	chemins = {
		{
			"depart",
			{ 640, 800 },
			"plage",
			{ 980, 560 },
			"geysers",
			{ 960, -120 },
			{ 960, -480 },
			"station",
			{ 460, -1000 },
			"coulee",
			{ -160, -1060 },
			"avion",
			{ -640, -720 },
			"glacier",
			{ -480, -140 },
			"col",
			{ -560, 520 },
			"phare",
			{ 0, 900 },
			"depart",
		},
		{ "geysers", { 760, 60 }, { 640, -60 }, "cratere" },
	},

	reliques = 30,
	monture = "cheval",
	robe = { 196, 182, 166 },
	monnaie = { nom = "Éclats", nomEn = "Shards", icone = "💠" },
	style = {
		murs = { { 214, 210, 202 }, { 62, 64, 70 }, { 168, 58, 44 } },
		mur = { 214, 210, 202 },
		murM = "WoodPlanks",
		bois = { 66, 56, 50 },
		toit = { 92, 112, 58 },
		toitM = "Grass",
		pierre = { 76, 74, 78 },
		pierreM = "Basalt",
		accent = { 198, 66, 44 },
		lumiere = { 255, 190, 110 },
	},
	couleurs = {
		Cobblestone = { 92, 90, 94 },
		Asphalt = { 76, 72, 76 },
		Basalt = { 82, 78, 82 },
		Slate = { 84, 84, 88 },
		Grass = { 126, 142, 62 },
		LeafyGrass = { 104, 136, 52 },
		Ground = { 96, 82, 66 },
		Snow = { 232, 240, 248 },
		Glacier = { 140, 196, 226 },
		CrackedLava = { 255, 96, 24 },
		Limestone = { 196, 192, 186 },
	},
	eau = { couleur = { 30, 60, 74 }, transparence = 0.3, reflet = 0.6, vague = 0.3, vitesse = 14 },
	lumiere = {
		heure = 16.4,
		belle = 16.4,
		latitude = 40,
		luminosite = 2.4,
		ambiance = { 58, 56, 66 },
		exterieur = { 112, 110, 126 },
		atmosphere = {
			densite = 0.32,
			decalage = 0.14,
			couleur = { 206, 190, 192 },
			declin = { 184, 116, 100 },
			eblouissement = 0.6,
			brume = 1.8,
		},
		nuages = { couverture = 0.62, densite = 0.6, couleur = { 226, 206, 206 } },
		etalonnage = { contraste = 0.12, saturation = 0, teinte = { 255, 246, 242 } },
	},
}
