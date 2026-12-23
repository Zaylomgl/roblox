--[[ « La vie en ville » : une ville balnéaire où l'on choisit sa maison, son métier et sa voiture. ]]

-- Sol caché sous une rue, un trottoir ou un bâtiment (plan : D.ville dans lib/decor.luau). Il est
-- pavé : l'herbe que Roblox fait pousser sur le Terrain passerait à travers des pièces aussi fines.
local function pave(x, z)
	if math.max(math.abs(x), math.abs(z)) > 405 then
		return false
	end
	local i, j = math.floor((x + 390) / 156), math.floor((z + 390) / 156)
	local u, v = (x + 390) % 156 - 78, (z + 390) % 156 - 78 -- depuis le centre de l'îlot
	if math.max(math.abs(u), math.abs(v)) > 54 or math.max(math.abs(i - 2), math.abs(j - 2)) < 2 then
		return true -- rues, trottoirs, centre-ville
	end
	if (i + j) % 2 == 1 then
		u, v = -u, -v -- maisons tournées dans l'autre sens
	end
	for _, m in { -31, 31 } do
		local a, b = u - m, v + 14 -- depuis le centre de la maison
		if
			(math.abs(a) < 20 and math.abs(b) < 16) -- murs
			or (math.abs(a) < 5 and b < 0) -- allée
			or (math.abs(a + 14) < 11 and math.abs(b - 27) < 9) -- piscine
		then
			return true
		end
	end
	return false
end

return {
	nom = "ville",
	titre = "Sunny Bay City Life",
	emoji = "🏙️",
	mode = "ville",
	graine = 37,
	taille = 2048,
	mer = 0,
	sousSol = "Rock",
	solChemin = "Pavement",

	ravines = { bas = 60, haut = 190, force = 56, taille = 180 },
	falaises = { pas = 38, force = 0.6 },
	forme = function(x, z, N)
		local tx, tz = N.tordre(x, z, 420, 60)
		-- la ville : un plateau parfaitement plat (rues droites), bordé par la plage au sud
		local ville = math.max(math.abs(x) - 430, math.abs(z + 20) - 440, 0)
		local plage = N.lisse(430, 560, z + N.bruit(x, 0, 180, 3) * 26)
		local collines = N.lisse(20, 420, math.max(math.abs(x) - 430, -430 - z))
			* (
				70
				+ 90 * N.collines(tx, tz, 330, 4, 1)
				+ 260 * N.cretes(tx, tz, 560, 5, 2) * N.lisse(150, 500, math.max(math.abs(x) - 430, -430 - z))
			)
		local h = 14 + collines
		if ville <= 0 then
			return if z < 420 then 14 else 14 - 16 * plage
		end
		return h * (1 - plage) + (-6 - 26 * N.lisse(540, 760, z)) * plage
	end,

	matiere = function(x, z, h, pente, N)
		if pave(x, z) then
			return "Pavement"
		end
		local v = N.bruit(x, z, 28, 7) + 0.5 * N.bruit(x, z, 10, 8)
		if (z > 420 + v * 4 and h < 12.5) or h < 5 then
			return "Sand"
		elseif pente > 0.95 + v * 0.2 then
			return N.roche(x, z, h, "Rock", "Slate", "Ground")
		elseif h > 230 + v * 40 or pente > 0.7 then
			return "Slate"
		end
		return if v > 0.5 and math.abs(x) > 440 then "LeafyGrass" else "Grass"
	end,

	mailleArbres = 32,
	nature = { -- pas de rochers : on roule partout
		rivage = "Sand",
		flore = {
			{ "tulipe", { Grass = 0.034 }, { couleur = { 234, 60, 80 } } },
			{ "tulipe", { Grass = 0.03 }, { couleur = { 252, 200, 60 }, seconde = { 240, 120, 50 } } },
		},
		champignons = false,
		roseaux = false,
		sols = {
			Grass = { { "touffe", 0.4 }, { "fleurs", 0.08 } },
			LeafyGrass = { { "touffe", 0.35 }, { "fleurs", 0.06 }, { "buisson", 0.02 } },
		},
	},
	especes = {
		feuillu = {
			essence = "erable",
			port = "boule",
			hauteur = { 26, 42 },
			rayon = { 11, 16 },
			matiere = "LeafyGrass",
			couleurTronc = { 98, 78, 60 },
		},
		-- arbres de rue (voir B.arbreVille)
		tilleul = {
			essence = "erable",
			port = "boule",
			hauteur = { 17, 21 },
			rayon = { 6, 8 },
			matiere = "LeafyGrass",
			couleurTronc = { 98, 78, 60 },
		},
		cerisier = {
			essence = "erable",
			port = "boule",
			hauteur = { 15, 19 },
			rayon = { 6, 8 },
			matiere = "LeafyGrass",
			couleurTronc = { 92, 66, 60 },
			nature = { feuillage = { couleurs = { { 238, 168, 190 }, { 226, 146, 172 }, { 246, 196, 210 } } } },
		},
		palmier = {
			essence = "palmier",
			port = "pieces",
			modele = "palmier",
			hauteur = { 24, 36 },
			rayon = { 10, 12 },
			couleurTronc = { 134, 108, 80 },
		},
	},
	foret = function(x, z, h, pente, N)
		if math.abs(x) < 460 and z > -470 and z < 455 then
			return 0
		elseif z > 440 then
			return if h > 3 and h < 12 then 0.35 else 0, "palmier"
		end
		return if pente < 0.8 then 0.75 * N.lisse(-0.2, 0.25, N.collines(x, z, 200, 3, 13)) else 0, "feuillu"
	end,

	vues = {
		{ de = { 420, 190, 660 }, vers = { -40, 20, 40 } },
		{ de = { 66, 26, 66 }, vers = { -120, 24, -120 } },
		{ de = { 230, 26, 246 }, vers = { 330, 18, 160 } },
		{ de = { -260, 34, 560 }, vers = { 60, 14, 380 } },
	},
	bateaux = 4, -- barques de pêche au mouillage
	lieux = {
		{
			cle = "depart",
			nom = "Place du Soleil",
			nomEn = "Sunshine Square",
			x = 0,
			z = 0,
			r = 60,
			y = 12,
			fixe = true,
			genre = "ville",
		},
		{
			cle = "plage",
			nom = "Plage dorée",
			nomEn = "Golden Beach",
			x = 0,
			z = 470,
			r = 40,
			y = 8,
			fixe = true,
			genre = "plage",
		},
		{
			cle = "belvedere",
			nom = "Colline aux étoiles",
			nomEn = "Stargazer Hill",
			x = 700,
			z = -160,
			r = 34,
			genre = "belvedere",
		},
		{
			cle = "foret",
			nom = "Camping des pins",
			nomEn = "Pinewood Camp",
			x = -700,
			z = -120,
			r = 38,
			genre = "camp",
		},
		{
			cle = "phare",
			nom = "Phare de la baie",
			nomEn = "Bay Lighthouse",
			x = 660,
			z = 330,
			r = 32,
			genre = "phare",
		},
	},
	chemins = {
		{ { 440, -78 }, { 560, -120 }, "belvedere" },
		{ { -440, -78 }, { -560, -90 }, "foret" },
		{ { 440, 234 }, { 560, 280 }, "phare" },
	},

	jeu = {
		metiers = {
			{
				cle = "livreur",
				nom = "Livreur",
				nomEn = "Courier",
				icone = "📦",
				salaire = 20,
				couleur = { 214, 142, 66 },
			},
			{
				cle = "pompier",
				nom = "Pompier",
				nomEn = "Firefighter",
				icone = "🚒",
				salaire = 25,
				couleur = { 206, 62, 48 },
			},
			{
				cle = "police",
				nom = "Police",
				nomEn = "Police",
				icone = "🚓",
				salaire = 25,
				couleur = { 54, 90, 168 },
			},
			{
				cle = "medecin",
				nom = "Médecin",
				nomEn = "Doctor",
				icone = "🩺",
				salaire = 30,
				couleur = { 236, 240, 244 },
			},
			{
				cle = "boulanger",
				nom = "Boulanger",
				nomEn = "Baker",
				icone = "🥐",
				salaire = 20,
				couleur = { 232, 206, 160 },
			},
			{
				cle = "taxi",
				nom = "Taxi",
				nomEn = "Taxi Driver",
				icone = "🚕",
				salaire = 22,
				couleur = { 240, 196, 60 },
			},
			{
				cle = "facteur",
				nom = "Facteur",
				nomEn = "Mail Carrier",
				icone = "✉️",
				salaire = 22,
				couleur = { 90, 130, 206 },
			},
			{
				cle = "jardinier",
				nom = "Jardinier",
				nomEn = "Gardener",
				icone = "🌻",
				salaire = 20,
				couleur = { 96, 164, 88 },
			},
		},
	},
	-- circuits dans les rues (entraxes à -390, -234, -78, 78, 234 et 390)
	tours = {
		{
			nom = "Tour du centre",
			nomEn = "Downtown Loop",
			y = 14.4,
			points = { { -78, -78 }, { 78, -78 }, { 78, 78 }, { 234, 78 }, { 234, 234 }, { -78, 234 }, { -78, -40 } },
		},
		{
			nom = "Grand Prix de la baie",
			nomEn = "Bay Grand Prix",
			y = 14.4,
			points = { { -234, -234 }, { 390, -234 }, { 390, 390 }, { -390, 390 }, { -390, -234 }, { -260, -234 } },
		},
	},
	monture = "voiture",
	monnaie = { nom = "Billets", nomEn = "Cash", icone = "💵" },
	style = {
		murs = { { 240, 230, 212 }, { 206, 220, 226 }, { 240, 208, 186 }, { 222, 226, 200 } },
		mur = { 240, 230, 212 },
		murM = "Plaster",
		bois = { 236, 234, 228 },
		toit = { 168, 88, 66 },
		toitM = "ClayRoofTiles",
		pierre = { 170, 166, 158 },
		pierreM = "Concrete",
		accent = { 74, 124, 170 },
		lumiere = { 255, 214, 150 },
		verre = { 160, 200, 216 },
	},
	couleurs = {
		Grass = { 113, 131, 84 },
		LeafyGrass = { 87, 107, 68 },
		Sand = { 203, 186, 151 },
		Rock = { 134, 128, 118 },
		Slate = { 116, 118, 120 },
		Pavement = { 164, 160, 152 },
		Ground = { 126, 102, 76 },
	},
	eau = { couleur = { 26, 128, 158 }, transparence = 0.65, reflet = 0.45, vague = 0.14, vitesse = 10 },
	lumiere = {
		heure = 15.6,
		latitude = 24,
		luminosite = 3,
		ambiance = { 72, 72, 76 },
		exterieur = { 136, 138, 144 },
		atmosphere = {
			densite = 0.27,
			decalage = 0.12,
			couleur = { 214, 224, 236 },
			declin = { 180, 176, 180 },
			eblouissement = 0.35,
			brume = 1.2,
		},
		nuages = { couverture = 0.46, densite = 0.42, couleur = { 255, 252, 248 } },
		etalonnage = { contraste = 0.09, saturation = 0.1, teinte = { 255, 252, 246 } },
	},
}
