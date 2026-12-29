--[[
	Apparence des créatures : un modèle fait de pièces simples, construit à
	partir d'une recette par espèce. Les identifiants sont ceux de Catalogue.

	Bestiaire.creer(espece, taille, mutation, detail) → Model
	  - toutes les pièces sont soudées à « Racine » (ancrée, invisible, posée au sol) :
	    déplacer la Racine déplace toute la créature ;
	  - detail = false donne une version légère (corps, tête, yeux) pour les enclos lointains.
	Bestiaire.oeuf(couleur) → Model, Bestiaire.vignette(viewport, creature) → Model
]]

local Catalogue = require(script.Parent.Catalogue)

local Bestiaire = {}

local NOIR = Color3.fromRGB(35, 30, 40)
local BLANC = Color3.fromRGB(255, 255, 255)

local function couleur(hex: number): Color3
	return Color3.fromRGB(bit32.rshift(hex, 16), bit32.band(bit32.rshift(hex, 8), 255), bit32.band(hex, 255))
end

-- Recettes. f = plan du corps ; c = couleur principale, v = ventre, a = accent ;
-- o = oreilles, m = museau, q = queue, w = ailes, x = extras.
local R = {
	-- prairie
	lapin = { f = "quad", c = 0xF4EEE6, v = 0xFFFFFF, a = 0xF7A8B8, o = "longues", m = "truffe", q = "pompon" },
	poussin = { f = "bipede", c = 0xFFD94A, v = 0xFFE98A, a = 0xFF8A2A, m = "bec", w = "mini", x = { "houppe" } },
	mouton = { f = "quad", c = 0xFAF7F0, v = 0x4A4250, a = 0x4A4250, o = "tombantes", x = { "laine" } },
	cochon = { f = "quad", c = 0xF7A8B8, v = 0xFBC4CF, a = 0xE77C93, o = "pointues", m = "groin", q = "tire_bouchon" },
	renard = { f = "quad", c = 0xF08A3C, v = 0xFFF3E4, a = 0x3A2E2A, o = "pointues", m = "museau", q = "touffue" },
	-- Legendary : bois fleuris, crinière solaire, grande queue. Remplace le Pony (D95).
	kirin_fleuri = {
		f = "quad",
		c = 0xF6EBD0,
		v = 0xFFF6E0,
		a = 0xE9B93C,
		o = "pointues",
		m = "long",
		q = "panache",
		x = { "bois", "criniere", "feuilles", "haut", "lueur" },
	},
	-- forêt
	ecureuil = { f = "bipede", c = 0xB5653A, v = 0xF3DEC4, a = 0x7A3F22, o = "pointues", m = "truffe", q = "panache" },
	herisson = { f = "blob", c = 0xE8C9A0, v = 0xF6E6CE, a = 0x6B4A33, m = "truffe", x = { "piques" } },
	hibou = {
		f = "bipede",
		c = 0x8A6B4A,
		v = 0xE9D7B8,
		a = 0xF2B84B,
		o = "aigrettes",
		m = "bec",
		w = "plumes",
		x = { "grands_yeux" },
	},
	cerf = {
		f = "quad",
		c = 0xB98052,
		v = 0xF1DFC6,
		a = 0x7C5334,
		o = "pointues",
		m = "long",
		q = "pompon",
		x = { "bois", "haut" },
	},
	ours = { f = "bipede", c = 0x7A5236, v = 0xC9A27A, a = 0x4A3020, o = "rondes", m = "museau", x = { "gros" } },
	-- Legendary : gardien massif, une petite forêt sur le dos. Remplace le Forest Spirit (D95).
	gardien_mousse = {
		f = "quad",
		c = 0x5E8A4A,
		v = 0xA9D38A,
		a = 0x3E6B34,
		o = "rondes",
		m = "museau",
		x = { "gros", "bois", "feuilles", "bosses", "lueur" },
	},
	-- lagon
	crabe = { f = "blob", c = 0xF0523C, v = 0xF78A6B, a = 0xC2341F, x = { "pinces", "yeux_tiges" } },
	tortue = { f = "quad", c = 0x7CCB7A, v = 0xCDEBB0, a = 0x3F8F5A, x = { "carapace", "bas" } },
	pelican = { f = "bipede", c = 0xFAFAFA, v = 0xFFFFFF, a = 0xF7A83A, m = "grand_bec", w = "plumes" },
	dauphin = { f = "poisson", c = 0x6BB6E8, v = 0xDFF2FC, a = 0x3F86C2, m = "rostre", x = { "aileron" } },
	requin = { f = "poisson", c = 0x7C8A9C, v = 0xF0F4F8, a = 0x4E5A6B, x = { "aileron", "dents" } },
	-- Legendary : long serpent marin à couronne de corail. Remplace le Baby Kraken (D95).
	leviathan_corail = {
		f = "reptile",
		c = 0x2FA7A0,
		v = 0xBFF2E6,
		a = 0xFF7A5C,
		q = "longue",
		x = { "aileron", "cretes", "cornes", "haut", "lueur" },
	},
	-- canyon
	lezard = { f = "reptile", c = 0x9BCB4A, v = 0xE4F0A8, a = 0x5F8F2A, q = "longue" },
	suricate = {
		f = "bipede",
		c = 0xD9B580,
		v = 0xF3E2C0,
		a = 0x6B5136,
		o = "rondes",
		m = "museau",
		q = "longue",
		x = { "fin" },
	},
	chameau = {
		f = "quad",
		c = 0xD9A860,
		v = 0xECCB94,
		a = 0x9B7238,
		o = "rondes",
		m = "long",
		q = "crin",
		x = { "bosses", "haut" },
	},
	scorpion = { f = "blob", c = 0x8A5A2E, v = 0xB98250, a = 0x5A3618, x = { "pinces", "dard" } },
	condor = { f = "bipede", c = 0x3E3A44, v = 0xF2F0EC, a = 0xE8623C, m = "bec", w = "grandes" },
	sphinx = {
		f = "quad",
		c = 0xE8C56B,
		v = 0xF7E6A8,
		a = 0x3F6FC2,
		o = "pointues",
		m = "truffe",
		q = "crin",
		w = "plumes",
		x = { "coiffe" },
	},
	-- glacier
	pingouin = { f = "bipede", c = 0x2E3440, v = 0xFFFFFF, a = 0xF7A83A, m = "bec", w = "mini" },
	phoque = { f = "poisson", c = 0xC9D3DC, v = 0xF4F7FA, a = 0x8A98A8, m = "truffe", x = { "moustaches" } },
	renard_polaire = {
		f = "quad",
		c = 0xF4F8FC,
		v = 0xFFFFFF,
		a = 0xBBD4EA,
		o = "pointues",
		m = "museau",
		q = "touffue",
	},
	morse = {
		f = "poisson",
		c = 0xA8785A,
		v = 0xD9B59B,
		a = 0x6B4632,
		m = "truffe",
		x = { "defenses", "moustaches", "gros" },
	},
	yeti = {
		f = "bipede",
		c = 0xF0F6FA,
		v = 0x9BC4E0,
		a = 0x6BA4CB,
		o = "rondes",
		m = "museau",
		x = { "gros", "laine", "cornes" },
	},
	-- Legendary : défenses claires et manteau d'aurore. Remplace le Mammoth (D95).
	mammouth_aurore = {
		f = "quad",
		c = 0x5A7FB8,
		v = 0xBFE6F2,
		a = 0x7CF2C8,
		o = "grandes",
		m = "trompe",
		x = { "defenses", "laine", "gros", "etoiles" },
	},
	-- volcan
	salamandre = { f = "reptile", c = 0xF2622E, v = 0xFFD23C, a = 0x2E2A30, q = "longue", x = { "taches" } },
	chauve_souris = {
		f = "bipede",
		c = 0x4A3440,
		v = 0x8A4A52,
		a = 0xF2622E,
		o = "pointues",
		m = "truffe",
		w = "membrane",
		x = { "petit" },
	},
	tatou = {
		f = "quad",
		c = 0x5A4A48,
		v = 0xF27A2E,
		a = 0xFFB03C,
		o = "pointues",
		m = "long",
		q = "longue",
		x = { "carapace", "bas", "braises" },
	},
	-- Rare : petit félin roux, sobre. Prend la place du Phoenix, qui devient Mythic (D95).
	lynx_braise = {
		f = "quad",
		c = 0xD9652A,
		v = 0xF6D2A0,
		a = 0x5A2A1A,
		o = "aigrettes",
		m = "museau",
		q = "touffue",
		x = { "moustaches", "taches" },
	},
	-- Mythic : le grand oiseau solaire (D95).
	phenix_solaire = {
		f = "bipede",
		c = 0xF2622E,
		v = 0xFFD23C,
		a = 0xFFF0A0,
		m = "bec",
		w = "grandes",
		q = "plumes_feu",
		x = { "houppe", "flammes", "halo", "gros" },
	},
	golem = { f = "bipede", c = 0x4A4248, v = 0xF27A2E, a = 0xFFB03C, x = { "gros", "roches", "braises" } },
	dragon = {
		f = "reptile",
		c = 0xD93A2E,
		v = 0xFFC85A,
		a = 0x8A1F1A,
		q = "dragon",
		w = "membrane",
		x = { "cornes", "cretes", "haut", "flammes" },
	},
	-- nuages
	colombe = { f = "bipede", c = 0xFFFFFF, v = 0xF0F4FA, a = 0xF7B8C4, m = "bec", w = "plumes", x = { "petit" } },
	mouton_nuage = { f = "quad", c = 0xFFFFFF, v = 0xBFE0FA, a = 0xBFE0FA, o = "tombantes", x = { "laine", "nuage" } },
	pegase = {
		f = "quad",
		c = 0xFFFFFF,
		v = 0xF0E8FA,
		a = 0xF7D36B,
		o = "pointues",
		m = "long",
		q = "crin",
		w = "grandes",
		x = { "criniere", "haut" },
	},
	griffon = {
		f = "quad",
		c = 0xD9A14A,
		v = 0xFFFFFF,
		a = 0xF2B84B,
		o = "aigrettes",
		m = "bec",
		q = "crin",
		w = "grandes",
		x = { "haut" },
	},
	baleine_ciel = { f = "poisson", c = 0x8AB8F2, v = 0xF4F8FF, a = 0x5A86D9, x = { "gros", "nuage", "jet" } },
	dragon_foudre = {
		f = "reptile",
		c = 0x5A6BE8,
		v = 0xFFF06B,
		a = 0x2E3A9B,
		q = "dragon",
		w = "membrane",
		x = { "cornes", "cretes", "haut", "eclairs" },
	},
	-- espace
	lapin_lune = {
		f = "quad",
		c = 0xD9DCEA,
		v = 0xFFFFFF,
		a = 0x8AE8F2,
		o = "longues",
		m = "truffe",
		q = "pompon",
		x = { "casque" },
	},
	meduse = { f = "blob", c = 0xC46BF2, v = 0xF2B8FA, a = 0x6BE8F2, x = { "tentacules", "lueur" } },
	renard_comete = { f = "quad", c = 0x3A3F7A, v = 0x8AE8F2, a = 0xFFF06B, o = "pointues", m = "museau", q = "comete" },
	ours_etoile = {
		f = "bipede",
		c = 0x2E2E5A,
		v = 0x6B6BC4,
		a = 0xFFF06B,
		o = "rondes",
		m = "museau",
		x = { "gros", "etoiles" },
	},
	baleine_galaxie = { f = "poisson", c = 0x3A2E7A, v = 0xC46BF2, a = 0x8AE8F2, x = { "gros", "etoiles", "jet" } },
	dragon_celeste = {
		f = "reptile",
		c = 0x1F1F4A,
		v = 0xC46BF2,
		a = 0xFFF06B,
		q = "dragon",
		w = "membrane",
		x = { "cornes", "cretes", "haut", "etoiles", "halo" },
	},
	-- secrètes
	-- Legendary de la zone « nuages » : rapace monumental aux plumes de nuage (D95).
	roc_tempete = {
		f = "bipede",
		c = 0x6E7FA8,
		v = 0xE6ECF5,
		a = 0xF2C23C,
		m = "grand_bec",
		w = "grandes",
		q = "panache",
		x = { "gros", "nuage", "eclairs", "houppe" },
	},
	-- Secret de la zone « espace » : le paon à la roue étoilée (D95).
	paon_eclipse = {
		f = "bipede",
		c = 0x2B3FB8,
		v = 0x7A4FD6,
		a = 0xF2C23C,
		m = "bec",
		w = "plumes",
		q = "roue",
		x = { "houppe", "etoiles", "halo" },
	},
	grue_origami = {
		f = "bipede",
		c = 0xFFFFFF,
		v = 0xF2F2F2,
		a = 0xE8413C,
		m = "grand_bec",
		w = "grandes",
		x = { "fin" },
	},
	dragon_papier = {
		f = "reptile",
		c = 0xFFD23C,
		v = 0xFFF0A0,
		a = 0xE8413C,
		q = "dragon",
		w = "membrane",
		x = { "cornes", "cretes", "haut", "halo" },
	},
}
Bestiaire.RECETTES = R

type Ctx = {
	modele: Model,
	racine: BasePart,
	extras: { [string]: boolean },
	c: Color3,
	v: Color3,
	a: Color3,
	detail: boolean,
}

local function piece(
	ctx: Ctx,
	classe: string,
	taille: Vector3,
	cf: CFrame,
	teinte: Color3,
	matiere: Enum.Material?
): BasePart
	local p = Instance.new(classe) :: BasePart
	p.Size = taille
	p.Color = teinte
	p.Material = matiere or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.Anchored = false
	p.CFrame = ctx.racine.CFrame * cf
	local soudure = Instance.new("WeldConstraint")
	soudure.Part0 = ctx.racine
	soudure.Part1 = p
	soudure.Parent = p
	p.Parent = ctx.modele
	return p
end

local function boule(ctx: Ctx, taille: Vector3, cf: CFrame, teinte: Color3, matiere: Enum.Material?): BasePart
	local p = piece(ctx, "Part", taille, cf, teinte, matiere)
	local maille = Instance.new("SpecialMesh")
	maille.MeshType = Enum.MeshType.Sphere
	maille.Parent = p
	return p
end

local function bloc(ctx: Ctx, taille: Vector3, cf: CFrame, teinte: Color3, matiere: Enum.Material?): BasePart
	return piece(ctx, "Part", taille, cf, teinte, matiere)
end

local function coin(ctx: Ctx, taille: Vector3, cf: CFrame, teinte: Color3, matiere: Enum.Material?): BasePart
	return piece(ctx, "WedgePart", taille, cf, teinte, matiere)
end

local function yeux(ctx: Ctx, centre: Vector3, ecart: number, rayon: number)
	for _, cote in { -1, 1 } do
		local pos = centre + Vector3.new(cote * ecart, 0, 0)
		boule(ctx, Vector3.one * rayon, CFrame.new(pos), NOIR)
		boule(
			ctx,
			Vector3.one * rayon * 0.38,
			CFrame.new(pos + Vector3.new(cote * -0.08 * rayon, rayon * 0.2, rayon * 0.34)),
			BLANC
		)
	end
end

local function oreilles(ctx: Ctx, genre: string?, tete: Vector3, r: number)
	if not genre or not ctx.detail then
		return
	end
	for _, cote in { -1, 1 } do
		local base = tete + Vector3.new(cote * r * 0.55, r * 0.75, 0)
		if genre == "longues" then
			boule(
				ctx,
				Vector3.new(r * 0.38, r * 1.5, r * 0.3),
				CFrame.new(base + Vector3.new(0, r * 0.55, 0)) * CFrame.Angles(0, 0, math.rad(-cote * 10)),
				ctx.c
			)
			boule(
				ctx,
				Vector3.new(r * 0.2, r * 1.1, r * 0.12),
				CFrame.new(base + Vector3.new(0, r * 0.55, r * 0.12)) * CFrame.Angles(0, 0, math.rad(-cote * 10)),
				ctx.a
			)
		elseif genre == "pointues" then
			coin(
				ctx,
				Vector3.new(r * 0.22, r * 0.7, r * 0.55),
				CFrame.new(base + Vector3.new(0, r * 0.15, 0)) * CFrame.Angles(0, math.rad(90), 0),
				ctx.c
			)
		elseif genre == "rondes" then
			boule(
				ctx,
				Vector3.new(r * 0.6, r * 0.6, r * 0.3),
				CFrame.new(base + Vector3.new(cote * r * 0.1, 0, 0)),
				ctx.c
			)
		elseif genre == "tombantes" then
			boule(
				ctx,
				Vector3.new(r * 0.3, r * 0.75, r * 0.45),
				CFrame.new(tete + Vector3.new(cote * r * 0.95, r * 0.1, 0)) * CFrame.Angles(0, 0, math.rad(cote * 20)),
				ctx.a
			)
		elseif genre == "grandes" then
			boule(
				ctx,
				Vector3.new(r * 0.25, r * 1.5, r * 1.3),
				CFrame.new(tete + Vector3.new(cote * r * 1.05, 0, -r * 0.1)) * CFrame.Angles(0, math.rad(cote * 25), 0),
				ctx.c
			)
		elseif genre == "aigrettes" then
			coin(
				ctx,
				Vector3.new(r * 0.18, r * 0.6, r * 0.4),
				CFrame.new(base + Vector3.new(cote * r * 0.15, r * 0.1, 0))
					* CFrame.Angles(0, math.rad(90), math.rad(-cote * 20)),
				ctx.a
			)
		end
	end
end

local function museau(ctx: Ctx, genre: string?, tete: Vector3, r: number)
	local avant = tete + Vector3.new(0, -r * 0.18, r * 0.88)
	if genre == "bec" then
		coin(
			ctx,
			Vector3.new(r * 0.45, r * 0.3, r * 0.55),
			CFrame.new(avant + Vector3.new(0, 0, r * 0.15)) * CFrame.Angles(0, math.rad(180), 0),
			ctx.a
		)
	elseif genre == "grand_bec" then
		coin(
			ctx,
			Vector3.new(r * 0.5, r * 0.4, r * 1.3),
			CFrame.new(avant + Vector3.new(0, 0, r * 0.5)) * CFrame.Angles(0, math.rad(180), 0),
			ctx.a
		)
	elseif genre == "groin" then
		local g = piece(
			ctx,
			"Part",
			Vector3.new(r * 0.3, r * 0.6, r * 0.6),
			CFrame.new(avant + Vector3.new(0, 0, r * 0.1)) * CFrame.Angles(0, math.rad(90), 0),
			ctx.a
		)
		g.Shape = Enum.PartType.Cylinder
	elseif genre == "truffe" then
		boule(
			ctx,
			Vector3.new(r * 0.3, r * 0.22, r * 0.2),
			CFrame.new(avant + Vector3.new(0, r * 0.05, r * 0.05)),
			if ctx.extras.papier then ctx.a else NOIR
		)
	elseif genre == "museau" then
		boule(ctx, Vector3.new(r * 0.75, r * 0.55, r * 0.7), CFrame.new(avant), ctx.v)
		boule(
			ctx,
			Vector3.new(r * 0.28, r * 0.2, r * 0.2),
			CFrame.new(avant + Vector3.new(0, r * 0.12, r * 0.34)),
			NOIR
		)
	elseif genre == "long" then
		boule(
			ctx,
			Vector3.new(r * 0.85, r * 0.8, r * 1.3),
			CFrame.new(avant + Vector3.new(0, -r * 0.1, r * 0.2)) * CFrame.Angles(math.rad(20), 0, 0),
			ctx.v
		)
	elseif genre == "rostre" then
		boule(
			ctx,
			Vector3.new(r * 0.5, r * 0.4, r * 1.1),
			CFrame.new(avant + Vector3.new(0, -r * 0.1, r * 0.35)),
			ctx.c
		)
	elseif genre == "trompe" then
		for i = 0, 3 do
			boule(
				ctx,
				Vector3.one * r * (0.55 - i * 0.07),
				CFrame.new(avant + Vector3.new(0, -i * r * 0.38, r * (0.15 + i * 0.06))),
				ctx.c
			)
		end
	end
end

local function queue(ctx: Ctx, genre: string?, arriere: Vector3, e: number)
	if not genre or not ctx.detail then
		return
	end
	if genre == "pompon" then
		boule(ctx, Vector3.one * e * 0.8, CFrame.new(arriere + Vector3.new(0, e * 0.2, -e * 0.2)), ctx.v)
	elseif genre == "touffue" or genre == "panache" then
		local haut = if genre == "panache" then 1.6 else 0.5
		boule(
			ctx,
			Vector3.new(e * 0.9, e * 0.9, e * 1.8),
			CFrame.new(arriere + Vector3.new(0, e * haut, -e * 0.8))
				* CFrame.Angles(math.rad(if genre == "panache" then -70 else -25), 0, 0),
			ctx.c
		)
		boule(
			ctx,
			Vector3.one * e * 0.7,
			CFrame.new(
				arriere
					+ Vector3.new(
						0,
						e * (haut + (if genre == "panache" then 0.9 else 0.35)),
						-e * (if genre == "panache" then 1.0 else 1.6)
					)
			),
			ctx.v
		)
	elseif genre == "tire_bouchon" then
		boule(ctx, Vector3.one * e * 0.45, CFrame.new(arriere + Vector3.new(0, e * 0.4, -e * 0.25)), ctx.a)
	elseif genre == "crin" then
		boule(
			ctx,
			Vector3.new(e * 0.4, e * 1.6, e * 0.5),
			CFrame.new(arriere + Vector3.new(0, -e * 0.3, -e * 0.3)) * CFrame.Angles(math.rad(25), 0, 0),
			ctx.a
		)
	elseif genre == "longue" or genre == "dragon" or genre == "comete" then
		for i = 1, 4 do
			local t = e * (0.85 - i * 0.15)
			local teinte = if genre == "comete" and i > 2 then ctx.a else ctx.c
			boule(
				ctx,
				Vector3.new(t, t, e * 0.9),
				CFrame.new(
					arriere
						+ Vector3.new(0, -e * 0.1 * i + (if genre == "comete" then e * 0.25 * i else 0), -e * 0.6 * i)
				),
				teinte,
				if genre == "comete" and i > 2 then Enum.Material.Neon else nil
			)
		end
		if genre == "dragon" then
			coin(
				ctx,
				Vector3.new(e * 0.2, e * 0.7, e * 0.8),
				CFrame.new(arriere + Vector3.new(0, -e * 0.3, -e * 3.1)),
				ctx.a
			)
		end
	elseif genre == "roue" then
		-- Roue du paon : neuf grandes plumes dressées en éventail derrière le corps, bien plus
		-- hautes que lui, un ocelle lumineux près de chaque pointe.
		for i = -4, 4 do
			local pivot = CFrame.new(arriere + Vector3.new(0, -e * 0.6, -e * 0.7))
				* CFrame.Angles(math.rad(-16), 0, math.rad(i * 20))
			boule(
				ctx,
				Vector3.new(e * 1.25, e * 7.6, e * 0.22),
				pivot * CFrame.new(0, e * 3.9, 0),
				if i % 2 == 0 then ctx.c else ctx.v
			)
			boule(ctx, Vector3.one * e * 0.62, pivot * CFrame.new(0, e * 6.6, e * 0.12), ctx.a, Enum.Material.Neon)
		end
	elseif genre == "plumes_feu" then
		for i = -1, 1 do
			boule(
				ctx,
				Vector3.new(e * 0.35, e * 0.3, e * 2),
				CFrame.new(arriere + Vector3.new(i * e * 0.4, e * 0.4, -e * 1.1))
					* CFrame.Angles(math.rad(-20), math.rad(i * 18), 0),
				if i == 0 then ctx.v else ctx.c,
				Enum.Material.Neon
			)
		end
	end
end

local function ailes(ctx: Ctx, genre: string?, dos: Vector3, e: number)
	if not genre then
		return
	end
	for _, cote in { -1, 1 } do
		local base = dos + Vector3.new(cote * e * 0.9, 0, 0)
		if genre == "mini" then
			boule(
				ctx,
				Vector3.new(e * 0.3, e * 1.1, e * 0.8),
				CFrame.new(base + Vector3.new(cote * e * 0.15, -e * 0.3, 0)) * CFrame.Angles(0, 0, math.rad(cote * 15)),
				ctx.c
			)
		elseif genre == "plumes" or genre == "grandes" then
			local longueur = if genre == "grandes" then 2.6 else 1.7
			boule(
				ctx,
				Vector3.new(e * longueur, e * 0.25, e * 1.1),
				CFrame.new(base + Vector3.new(cote * e * longueur * 0.45, e * 0.35, -e * 0.1))
					* CFrame.Angles(0, 0, math.rad(cote * 22)),
				ctx.c
			)
			if ctx.detail then
				boule(
					ctx,
					Vector3.new(e * longueur * 0.8, e * 0.2, e * 0.8),
					CFrame.new(base + Vector3.new(cote * e * longueur * 0.6, e * 0.45, -e * 0.45))
						* CFrame.Angles(0, math.rad(-cote * 12), math.rad(cote * 26)),
					ctx.a
				)
			end
		elseif genre == "membrane" then
			coin(
				ctx,
				Vector3.new(e * 0.12, e * 1.4, e * 2.2),
				CFrame.new(base + Vector3.new(cote * e * 1.0, e * 0.5, -e * 0.2))
					* CFrame.Angles(math.rad(10), math.rad(cote * 90), math.rad(cote * -8)),
				ctx.a
			)
			bloc(
				ctx,
				Vector3.new(e * 2.0, e * 0.16, e * 0.16),
				CFrame.new(base + Vector3.new(cote * e * 0.9, e * 1.15, -e * 0.2))
					* CFrame.Angles(0, 0, math.rad(cote * 10)),
				ctx.c
			)
		end
	end
end

local function effet(parent: Instance, teinte: Color3, debit: number, taille: number, vitesse: number)
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(teinte)
	e.LightEmission = 0.8
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, taille), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.8, 1.4)
	e.Rate = debit
	e.Speed = NumberRange.new(vitesse * 0.5, vitesse)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Parent = parent
	return e
end

-- Extras posés après le corps. `rep` = repères du plan du corps.
local function extras(ctx: Ctx, rep)
	local x, e = ctx.extras, rep.e
	local corps, tete, r = rep.corps, rep.tete, rep.r
	if not ctx.detail then
		return
	end
	if x.laine then
		for i = 1, 7 do
			local angle = i / 7 * math.pi * 2
			boule(
				ctx,
				Vector3.one * e * 1.15,
				CFrame.new(
					corps
						+ Vector3.new(
							math.cos(angle) * rep.l * 0.42,
							e * 0.35 + math.sin(i * 2.1) * e * 0.2,
							math.sin(angle) * rep.p * 0.42
						)
				),
				ctx.c
			)
		end
		boule(ctx, Vector3.one * r * 0.9, CFrame.new(tete + Vector3.new(0, r * 0.55, -r * 0.1)), ctx.c)
	end
	if x.houppe then
		for i = -1, 1 do
			boule(
				ctx,
				Vector3.new(r * 0.18, r * 0.6, r * 0.18),
				CFrame.new(tete + Vector3.new(i * r * 0.15, r * 1.05, 0)) * CFrame.Angles(0, 0, math.rad(-i * 22)),
				ctx.a
			)
		end
	end
	if x.criniere then
		for i = 0, 3 do
			boule(
				ctx,
				Vector3.new(r * 0.35, r * 0.7, r * 0.6),
				CFrame.new(tete + Vector3.new(0, r * (0.8 - i * 0.35), -r * (0.5 + i * 0.25))),
				ctx.a
			)
		end
	end
	if x.bois or x.cornes then
		for _, cote in { -1, 1 } do
			local base = tete + Vector3.new(cote * r * 0.4, r * 0.85, -r * 0.1)
			local teinte = if x.bois then ctx.a else BLANC
			boule(
				ctx,
				Vector3.new(r * 0.2, r * 0.95, r * 0.2),
				CFrame.new(base + Vector3.new(cote * r * 0.12, r * 0.35, 0)) * CFrame.Angles(0, 0, math.rad(-cote * 18)),
				teinte
			)
			if x.bois then
				boule(
					ctx,
					Vector3.new(r * 0.16, r * 0.55, r * 0.16),
					CFrame.new(base + Vector3.new(cote * r * 0.45, r * 0.6, 0))
						* CFrame.Angles(0, 0, math.rad(-cote * 60)),
					teinte
				)
			end
		end
	end
	if x.piques then
		for i = 1, 14 do
			local a1, a2 = i * 2.4, 0.5 + (i % 4) * 0.22
			local dir = Vector3.new(
				math.cos(a1) * math.sin(a2),
				math.cos(a2),
				-math.abs(math.sin(a1) * math.sin(a2)) - 0.1
			).Unit
			coin(
				ctx,
				Vector3.new(e * 0.22, e * 0.8, e * 0.3),
				CFrame.lookAt(corps + dir * rep.h * 0.5, corps + dir * 5) * CFrame.Angles(math.rad(-90), 0, 0),
				ctx.a
			)
		end
	end
	if x.carapace then
		boule(
			ctx,
			Vector3.new(rep.l * 1.08, rep.h * 0.95, rep.p * 0.95),
			CFrame.new(corps + Vector3.new(0, rep.h * 0.22, -rep.p * 0.05)),
			ctx.a
		)
		for i = -1, 1 do
			boule(
				ctx,
				Vector3.new(rep.l * 0.3, rep.h * 0.2, rep.p * 0.28),
				CFrame.new(corps + Vector3.new(i * rep.l * 0.26, rep.h * 0.66, -rep.p * 0.05)),
				ctx.c
			)
		end
	end
	if x.pinces then
		for _, cote in { -1, 1 } do
			local p = corps + Vector3.new(cote * rep.l * 0.7, 0, rep.p * 0.45)
			boule(ctx, Vector3.new(e * 1.0, e * 0.7, e * 1.2), CFrame.new(p), ctx.c)
			coin(
				ctx,
				Vector3.new(e * 0.3, e * 0.4, e * 0.7),
				CFrame.new(p + Vector3.new(0, e * 0.25, e * 0.7)) * CFrame.Angles(0, math.rad(180), 0),
				ctx.a
			)
		end
	end
	if x.yeux_tiges then
		for _, cote in { -1, 1 } do
			bloc(
				ctx,
				Vector3.new(e * 0.14, e * 0.8, e * 0.14),
				CFrame.new(corps + Vector3.new(cote * rep.l * 0.2, rep.h * 0.55, rep.p * 0.35)),
				ctx.a
			)
		end
	end
	if x.tentacules then
		for i = 1, 6 do
			local angle = i / 6 * math.pi * 2
			for j = 1, 3 do
				boule(
					ctx,
					Vector3.one * e * (0.75 - j * 0.15),
					CFrame.new(
						corps
							+ Vector3.new(
								math.cos(angle) * rep.l * (0.3 + j * 0.12),
								-rep.h * 0.3 - j * e * 0.4,
								math.sin(angle) * rep.p * (0.3 + j * 0.12)
							)
					),
					if j == 3 then ctx.a else ctx.v
				)
			end
		end
	end
	if x.aileron then
		coin(
			ctx,
			Vector3.new(e * 0.25, e * 1.3, e * 1.4),
			CFrame.new(corps + Vector3.new(0, rep.h * 0.62, -rep.p * 0.05)),
			ctx.a
		)
	end
	if x.dents then
		for i = -2, 2 do
			coin(
				ctx,
				Vector3.new(e * 0.18, e * 0.3, e * 0.2),
				CFrame.new(corps + Vector3.new(i * e * 0.32, -rep.h * 0.18, rep.p * 0.46))
					* CFrame.Angles(math.rad(180), 0, 0),
				BLANC
			)
		end
	end
	if x.defenses then
		for _, cote in { -1, 1 } do
			boule(
				ctx,
				Vector3.new(r * 0.2, r * 0.9, r * 0.2),
				CFrame.new(tete + Vector3.new(cote * r * 0.4, -r * 0.75, r * 0.75))
					* CFrame.Angles(math.rad(-20), 0, math.rad(cote * 8)),
				BLANC
			)
		end
	end
	if x.moustaches then
		for _, cote in { -1, 1 } do
			boule(
				ctx,
				Vector3.new(r * 0.45, r * 0.3, r * 0.3),
				CFrame.new(tete + Vector3.new(cote * r * 0.28, -r * 0.3, r * 0.85)),
				ctx.v
			)
		end
	end
	if x.bosses then
		for i = 0, 1 do
			boule(
				ctx,
				Vector3.new(rep.l * 0.6, rep.h * 0.8, rep.p * 0.38),
				CFrame.new(corps + Vector3.new(0, rep.h * 0.5, rep.p * (0.2 - i * 0.42))),
				ctx.c
			)
		end
	end
	if x.dard then
		for i = 1, 4 do
			boule(
				ctx,
				Vector3.one * e * 0.6,
				CFrame.new(
					corps + Vector3.new(0, rep.h * 0.2 + i * e * 0.5, -rep.p * 0.5 - math.sin(i * 0.8) * e * 0.6)
				),
				ctx.c
			)
		end
		coin(
			ctx,
			Vector3.new(e * 0.25, e * 0.5, e * 0.6),
			CFrame.new(corps + Vector3.new(0, rep.h * 0.2 + e * 2.3, -rep.p * 0.2)) * CFrame.Angles(0, math.rad(180), 0),
			ctx.a
		)
	end
	if x.coiffe then
		for _, cote in { -1, 1 } do
			bloc(
				ctx,
				Vector3.new(r * 0.3, r * 1.5, r * 1.0),
				CFrame.new(tete + Vector3.new(cote * r * 0.95, -r * 0.2, -r * 0.1)),
				ctx.a
			)
		end
		bloc(ctx, Vector3.new(r * 1.9, r * 0.35, r * 1.1), CFrame.new(tete + Vector3.new(0, r * 0.9, -r * 0.1)), ctx.a)
	end
	if x.cretes then
		for i = 0, 4 do
			coin(
				ctx,
				Vector3.new(e * 0.2, e * 0.6, e * 0.6),
				CFrame.new(corps + Vector3.new(0, rep.h * 0.6, rep.p * (0.35 - i * 0.2))),
				ctx.a
			)
		end
	end
	if x.roches then
		for i = 1, 5 do
			bloc(
				ctx,
				Vector3.one * e * (0.9 + (i % 3) * 0.3),
				CFrame.new(
					corps
						+ Vector3.new(
							math.cos(i * 1.9) * rep.l * 0.5,
							rep.h * (0.1 + (i % 2) * 0.35),
							math.sin(i * 1.9) * rep.p * 0.45
						)
				) * CFrame.Angles(i, i * 2, i * 3),
				ctx.c,
				Enum.Material.Slate
			)
		end
	end
	if x.taches then
		for i = 1, 5 do
			boule(
				ctx,
				Vector3.new(e * 0.5, e * 0.2, e * 0.5),
				CFrame.new(
					corps + Vector3.new(math.sin(i * 2.3) * rep.l * 0.25, rep.h * 0.47, rep.p * (0.4 - i * 0.18))
				),
				ctx.v
			)
		end
	end
	if x.feuilles then
		for i = 1, 4 do
			coin(
				ctx,
				Vector3.new(e * 0.12, e * 0.7, e * 0.9),
				CFrame.new(tete + Vector3.new(math.cos(i * 1.6) * r * 0.5, r * 1.3, math.sin(i * 1.6) * r * 0.5))
					* CFrame.Angles(0, i * 1.6, math.rad(30)),
				ctx.a
			)
		end
	end
	if x.nuage then
		for i = 1, 5 do
			boule(
				ctx,
				Vector3.one * e * (1.3 + (i % 2) * 0.5),
				CFrame.new(
					corps + Vector3.new(math.cos(i * 1.3) * rep.l * 0.6, -rep.h * 0.55, math.sin(i * 1.3) * rep.p * 0.5)
				),
				BLANC
			).Transparency =
				0.15
		end
	end
	if x.casque then
		local bulle = boule(ctx, Vector3.one * r * 2.5, CFrame.new(tete), ctx.a, Enum.Material.Glass)
		bulle.Transparency = 0.72
	end
	if x.halo then
		local anneau = piece(
			ctx,
			"Part",
			Vector3.new(r * 0.12, r * 1.6, r * 1.6),
			CFrame.new(tete + Vector3.new(0, r * 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			ctx.a,
			Enum.Material.Neon
		)
		anneau.Shape = Enum.PartType.Cylinder
		anneau.Transparency = 0.25
	end
	if x.jet then
		boule(
			ctx,
			Vector3.new(e * 0.35, e * 1.4, e * 0.35),
			CFrame.new(corps + Vector3.new(0, rep.h * 0.85, rep.p * 0.1)),
			BLANC,
			Enum.Material.Neon
		).Transparency =
			0.4
	end
	if x.lueur or x.eclairs or x.etoiles or x.flammes or x.braises then
		local teinte = if x.flammes or x.braises then Color3.fromRGB(255, 150, 40) else ctx.a
		effet(ctx.racine, teinte, if x.etoiles then 10 else 6, e * 0.9, 2.5)
		local lampe = Instance.new("PointLight")
		lampe.Color = teinte
		lampe.Range = 10
		lampe.Brightness = 1.2
		lampe.Parent = ctx.racine
	end
end

local PLANS = {}

function PLANS.quad(ctx: Ctx)
	local x = ctx.extras
	local bas = if x.bas then 0.7 else if x.haut then 1.35 else 1
	local gros = if x.gros then 1.25 else 1
	local l, h, p = 2.9 * gros, 2.4 * gros, 3.6 * gros
	local yc = 0.9 * bas + h / 2
	local corps = Vector3.new(0, yc, -0.3)
	boule(ctx, Vector3.new(l, h, p), CFrame.new(corps), ctx.c).CastShadow = true
	boule(ctx, Vector3.new(l * 0.75, h * 0.6, p * 0.8), CFrame.new(corps + Vector3.new(0, -h * 0.2, 0.1)), ctx.v)
	local r = 1.25 * gros
	local tete = Vector3.new(0, yc + h * 0.38 + (if x.haut then 0.9 else 0), p * 0.42)
	if x.haut and ctx.detail then
		boule(
			ctx,
			Vector3.new(l * 0.5, 1.9, l * 0.55),
			CFrame.new((corps + tete) / 2 + Vector3.new(0, 0, 0.3)) * CFrame.Angles(math.rad(35), 0, 0),
			ctx.c
		)
	end
	boule(ctx, Vector3.one * r * 2, CFrame.new(tete), ctx.c)
	yeux(ctx, tete + Vector3.new(0, r * 0.15, r * 0.82), r * 0.42, r * 0.3)
	if ctx.detail then
		for _, cx in { -1, 1 } do
			for _, cz in { -1, 1 } do
				boule(
					ctx,
					Vector3.new(0.75 * gros, 0.9 * bas + 0.5, 0.75 * gros),
					CFrame.new(cx * l * 0.3, (0.9 * bas + 0.5) / 2, corps.Z + cz * p * 0.3),
					ctx.a
				)
			end
		end
	end
	return {
		corps = corps,
		tete = tete,
		r = r,
		l = l,
		h = h,
		p = p,
		e = 0.6 * gros,
		arriere = corps + Vector3.new(0, 0, -p * 0.45),
		dos = corps + Vector3.new(0, h * 0.3, 0),
	}
end

function PLANS.bipede(ctx: Ctx)
	local x = ctx.extras
	local gros = if x.gros then 1.3 else if x.petit then 0.8 else 1
	local fin = if x.fin then 0.75 else 1
	local l, h, p = 2.5 * gros * fin, 2.8 * gros, 2.3 * gros * fin
	local corps = Vector3.new(0, 0.45 + h / 2, 0)
	boule(ctx, Vector3.new(l, h, p), CFrame.new(corps), ctx.c).CastShadow = true
	boule(ctx, Vector3.new(l * 0.72, h * 0.75, p * 0.6), CFrame.new(corps + Vector3.new(0, -h * 0.05, p * 0.24)), ctx.v)
	local r = 1.15 * gros * (if x.fin then 0.85 else 1)
	local tete = Vector3.new(0, corps.Y + h * 0.5 + r * 0.55, 0.15)
	boule(ctx, Vector3.one * r * 2, CFrame.new(tete), ctx.c)
	local ry = if x.grands_yeux then 0.48 else 0.3
	if x.grands_yeux then
		for _, cote in { -1, 1 } do
			boule(
				ctx,
				Vector3.new(r * 0.85, r * 0.85, r * 0.3),
				CFrame.new(tete + Vector3.new(cote * r * 0.42, r * 0.12, r * 0.74)),
				ctx.v
			)
		end
	end
	yeux(ctx, tete + Vector3.new(0, r * 0.12, r * 0.84), r * 0.42, r * ry)
	if ctx.detail then
		for _, cx in { -1, 1 } do
			boule(ctx, Vector3.new(0.8 * gros, 0.5, 1.1 * gros), CFrame.new(cx * l * 0.25, 0.25, 0.3), ctx.a)
			if not ctx.recette.w then
				boule(
					ctx,
					Vector3.new(0.6 * gros, h * 0.55, 0.7 * gros),
					CFrame.new(corps + Vector3.new(cx * l * 0.52, 0, 0.1)) * CFrame.Angles(0, 0, math.rad(cx * 14)),
					ctx.c
				)
			end
		end
	end
	return {
		corps = corps,
		tete = tete,
		r = r,
		l = l,
		h = h,
		p = p,
		e = 0.6 * gros,
		arriere = corps + Vector3.new(0, -h * 0.25, -p * 0.45),
		dos = corps + Vector3.new(0, h * 0.12, -p * 0.1),
	}
end

function PLANS.poisson(ctx: Ctx)
	local x = ctx.extras
	local gros = if x.gros then 1.35 else 1
	local l, h, p = 2.5 * gros, 2.3 * gros, 4.4 * gros
	local corps = Vector3.new(0, 0.9 + h / 2, 0)
	boule(ctx, Vector3.new(l, h, p), CFrame.new(corps), ctx.c).CastShadow = true
	boule(ctx, Vector3.new(l * 0.85, h * 0.6, p * 0.85), CFrame.new(corps + Vector3.new(0, -h * 0.22, 0.15)), ctx.v)
	local r = h * 0.5
	local tete = corps + Vector3.new(0, h * 0.05, p * 0.3)
	yeux(ctx, tete + Vector3.new(0, r * 0.2, r * 0.55), l * 0.4, r * 0.3)
	if ctx.detail then
		local arriere = corps + Vector3.new(0, 0, -p * 0.5)
		boule(ctx, Vector3.new(l * 0.5, h * 0.5, p * 0.3), CFrame.new(arriere), ctx.c)
		for _, cote in { -1, 1 } do
			boule(
				ctx,
				Vector3.new(l * 0.7, 0.2 * gros, p * 0.26),
				CFrame.new(arriere + Vector3.new(cote * l * 0.3, 0, -p * 0.14))
					* CFrame.Angles(0, math.rad(cote * 35), 0),
				ctx.a
			)
			boule(
				ctx,
				Vector3.new(l * 0.5, 0.2 * gros, p * 0.2),
				CFrame.new(corps + Vector3.new(cote * l * 0.55, -h * 0.25, p * 0.1))
					* CFrame.Angles(0, math.rad(-cote * 30), math.rad(cote * 25)),
				ctx.a
			)
		end
	end
	return {
		corps = corps,
		tete = tete,
		r = r,
		l = l,
		h = h,
		p = p,
		e = 0.6 * gros,
		arriere = corps + Vector3.new(0, 0, -p * 0.45),
		dos = corps + Vector3.new(0, h * 0.3, 0),
	}
end

function PLANS.reptile(ctx: Ctx)
	local x = ctx.extras
	local haut = if x.haut then 1.5 else 1
	local l, h, p = 2.2 * haut, 1.7 * haut, 3.8 * haut
	local corps = Vector3.new(0, 0.6 * haut + h / 2, -0.2)
	boule(ctx, Vector3.new(l, h, p), CFrame.new(corps), ctx.c).CastShadow = true
	boule(ctx, Vector3.new(l * 0.75, h * 0.6, p * 0.85), CFrame.new(corps + Vector3.new(0, -h * 0.2, 0.1)), ctx.v)
	local r = 0.95 * haut
	local tete = Vector3.new(0, corps.Y + h * 0.35 + (if x.haut then 1.2 else 0.1), p * 0.48)
	if x.haut and ctx.detail then
		boule(
			ctx,
			Vector3.new(l * 0.5, 2.1, l * 0.5),
			CFrame.new((corps + tete) / 2 + Vector3.new(0, 0.1, 0.4)) * CFrame.Angles(math.rad(30), 0, 0),
			ctx.c
		)
	end
	boule(ctx, Vector3.new(r * 1.9, r * 1.6, r * 2.3), CFrame.new(tete), ctx.c)
	boule(ctx, Vector3.new(r * 1.3, r * 0.8, r * 1.2), CFrame.new(tete + Vector3.new(0, -r * 0.25, r * 0.75)), ctx.v)
	yeux(ctx, tete + Vector3.new(0, r * 0.3, r * 0.75), r * 0.55, r * 0.3)
	if ctx.detail then
		for _, cx in { -1, 1 } do
			for _, cz in { -1, 1 } do
				boule(
					ctx,
					Vector3.new(0.7 * haut, 0.6 * haut + 0.3, 0.8 * haut),
					CFrame.new(cx * l * 0.45, (0.6 * haut + 0.3) / 2, corps.Z + cz * p * 0.28),
					ctx.c
				)
			end
		end
	end
	return {
		corps = corps,
		tete = tete,
		r = r,
		l = l,
		h = h,
		p = p,
		e = 0.55 * haut,
		arriere = corps + Vector3.new(0, 0, -p * 0.42),
		dos = corps + Vector3.new(0, h * 0.3, 0.2),
	}
end

function PLANS.blob(ctx: Ctx)
	local x = ctx.extras
	local flotte = if x.flotte or x.tentacules then 1.6 else 0
	local l, h, p = 3.2, 2.6, 3.0
	local corps = Vector3.new(0, 0.3 + h / 2 + flotte, 0)
	boule(ctx, Vector3.new(l, h, p), CFrame.new(corps), ctx.c).CastShadow = true
	boule(ctx, Vector3.new(l * 0.7, h * 0.6, p * 0.6), CFrame.new(corps + Vector3.new(0, -h * 0.12, p * 0.25)), ctx.v)
	local r = 1.2
	local tete = corps + Vector3.new(0, h * 0.05, p * 0.2)
	local ry = if x.grands_yeux then 0.46 else 0.3
	if not x.yeux_tiges then
		yeux(ctx, corps + Vector3.new(0, h * 0.12, p * 0.44), l * 0.2, r * ry)
	else
		yeux(ctx, corps + Vector3.new(0, h * 0.75, p * 0.38), l * 0.2, r * 0.32)
	end
	return {
		corps = corps,
		tete = tete,
		r = r,
		l = l,
		h = h,
		p = p,
		e = 0.6,
		arriere = corps + Vector3.new(0, 0, -p * 0.45),
		dos = corps + Vector3.new(0, h * 0.3, 0),
	}
end

-- Mélange de deux couleurs, composante par composante.
local function melanger(a: Color3, b: Color3, part: number): Color3
	return Color3.new(a.R + (b.R - a.R) * part, a.G + (b.G - a.G) * part, a.B + (b.B - a.B) * part)
end

-- Finitions légères (D95) : elles ne changent que l'habillage d'une partie des pièces, jamais la
-- silhouette, et n'ont ni lueur ni particules : une créature commune ne doit pas paraître plus
-- impressionnante qu'une plus rare.
local LEGERES =
	{ a_pois = { pas = 4, part = 0.55 }, vichy = { pas = 3, part = 0.5 }, gaufree = { pas = 1, part = 0.22 } }

local function teinter(modele: Model, mutation: string)
	if mutation == "aucune" or mutation == nil then
		return
	end
	local info = Catalogue.MUTATIONS and Catalogue.MUTATIONS[mutation]
	local legere = LEGERES[mutation]
	local i = 0
	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "Racine" and d.Color ~= NOIR then
			if legere and (d.Material == Enum.Material.Neon or d.Material == Enum.Material.ForceField) then
				-- Halo, flammes, étoiles : ce qui brille appartient à l'espèce, une finition
				-- légère n'y touche pas (relecture D101).
				continue
			end
			i += 1
			if legere then
				if info and info.couleur and i % legere.pas == 0 then
					local motif = Color3.fromRGB(info.couleur[1], info.couleur[2], info.couleur[3])
					d.Color = melanger(d.Color, motif, legere.part)
				end
				if mutation == "gaufree" then
					d.Material = Enum.Material.Fabric
				end
			elseif mutation == "doree" then
				d.Color = if i % 3 == 0 then Color3.fromRGB(255, 236, 150) else Color3.fromRGB(255, 200, 40)
				d.Material = Enum.Material.Metal
				d.Reflectance = 0.25
			elseif mutation == "arc_en_ciel" then
				d.Color = Color3.fromHSV((i * 0.11) % 1, 0.75, 1)
				d.Material = Enum.Material.SmoothPlastic
			elseif mutation == "origami" then
				d.Color = if i % 2 == 0 then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(232, 232, 238)
				d.Material = Enum.Material.Cardboard
			elseif info and info.couleur then
				d.Color = Color3.fromRGB(info.couleur[1], info.couleur[2], info.couleur[3])
			end
		end
	end
	local racine = modele.PrimaryPart
	if racine and not legere then
		local teinte = if mutation == "doree"
			then Color3.fromRGB(255, 220, 90)
			elseif mutation == "origami" then Color3.fromRGB(255, 255, 255)
			else Color3.fromRGB(255, 120, 220)
		effet(racine, teinte, 8, 0.6, 3)
	end
end

function Bestiaire.creer(espece: string, taille: string?, mutation: string?, detail: boolean?): Model
	local recette = R[espece] or R.lapin
	local modele = Instance.new("Model")
	modele.Name = espece
	local racine = Instance.new("Part")
	racine.Name = "Racine"
	racine.Size = Vector3.new(2, 0.2, 2)
	racine.Transparency = 1
	racine.Anchored = true
	racine.CanCollide = false
	racine.CanQuery = false
	racine.CanTouch = false
	racine.CFrame = CFrame.new()
	racine.Parent = modele
	modele.PrimaryPart = racine

	local liste = {}
	for _, nom in recette.x or {} do
		liste[nom] = true
	end
	local ctx = {
		modele = modele,
		racine = racine,
		extras = liste,
		recette = recette,
		c = couleur(recette.c),
		v = couleur(recette.v),
		a = couleur(recette.a),
		detail = detail ~= false,
	}
	local rep = PLANS[recette.f](ctx :: any)
	if recette.f ~= "poisson" and recette.f ~= "blob" then
		oreilles(ctx :: any, recette.o, rep.tete, rep.r)
	end
	if ctx.detail then
		museau(ctx :: any, recette.m, rep.tete, rep.r)
	end
	queue(ctx :: any, recette.q, rep.arriere, rep.e)
	ailes(ctx :: any, recette.w, rep.dos, rep.e * 1.6)
	extras(ctx :: any, rep)
	-- Enclos visité : quatre plis pour reconnaître ces deux espèces de loin.
	if not ctx.detail and espece == "renard" then
		for _, cote in { -1, 1 } do
			local base = rep.tete + Vector3.new(cote * 0.72, 1.08, 0)
			coin(ctx, Vector3.new(0.4, 1.15, 0.8), CFrame.new(base) * CFrame.Angles(0, cote * math.pi / 2, 0), ctx.c)
		end
		local pli = CFrame.new(rep.corps + Vector3.new(0, 0.42, -2.08)) * CFrame.Angles(0.52, 0, 0)
		coin(ctx, Vector3.new(0.85, 1.18, 2.1), pli * CFrame.Angles(0, math.pi, 0), ctx.c)
		coin(ctx, Vector3.new(0.82, 1.16, 1.15), pli * CFrame.new(0, 0, -1.57), ctx.v)
	elseif not ctx.detail and espece == "kirin_fleuri" then
		for _, cote in { -1, 1 } do
			local bois = CFrame.new(rep.tete + Vector3.new(cote * 0.95, 1.4, 0))
				* CFrame.Angles(0, 0, -cote * 0.45)
			coin(ctx, Vector3.new(0.28, 2, 0.46), bois, ctx.a)
			coin(ctx, Vector3.new(0.23, 1.04, 0.35), bois * CFrame.new(-cote * 0.25, 0.36, 0)
				* CFrame.Angles(0, 0, cote * 0.76), ctx.a)
		end
	end
	teinter(modele, mutation or "aucune")

	local info = Catalogue.TAILLES and Catalogue.TAILLES[taille or "normal"]
	local echelle = (info and info.echelle) or 1
	if echelle ~= 1 then
		modele:ScaleTo(echelle)
	end
	return modele
end

-- Œuf d'éclosion, teinté par la rareté.
-- Lignes de l'index : pour chaque zone, les six espèces qui la complètent (les mêmes que
-- Formules.zonesCompletes) ; puis tout le reste sur une ligne à part (créatures en plus et
-- secrètes), de la moins rare à la plus rare, puis par revenu. Chaque espèce y figure une fois.
function Bestiaire.lignesIndex(): { zones: { { zone: any, especes: { any } } }, aPart: { any } }
	local zones, enSerie = {}, {}
	for _, zone in Catalogue.ZONES do
		local liste = Catalogue.especesDe(zone.id)
		local six = {}
		for i = 1, math.min(6, #liste) do
			table.insert(six, liste[i])
			enSerie[liste[i].id] = true
		end
		table.insert(zones, { zone = zone, especes = six })
	end
	local rang = {}
	for _, rarete in Catalogue.RARETES do
		rang[rarete.id] = rarete.rang
	end
	local reste = {}
	for id, espece in Catalogue.ESPECES do
		if not enSerie[id] then
			table.insert(reste, espece)
		end
	end
	table.sort(reste, function(a, b)
		if rang[a.rarete] ~= rang[b.rarete] then
			return rang[a.rarete] < rang[b.rarete]
		elseif a.revenu ~= b.revenu then
			return a.revenu < b.revenu
		end
		return a.id < b.id
	end)
	return { zones = zones, aPart = reste }
end

function Bestiaire.oeuf(teinte: Color3): Model
	local modele = Instance.new("Model")
	modele.Name = "Oeuf"
	local coque = Instance.new("Part")
	coque.Name = "Racine"
	coque.Size = Vector3.new(3.2, 4.2, 3.2)
	coque.Color = Color3.fromRGB(255, 250, 240)
	coque.Material = Enum.Material.SmoothPlastic
	coque.Anchored = true
	coque.CanCollide = false
	coque.CanQuery = false
	coque.CanTouch = false
	local maille = Instance.new("SpecialMesh")
	maille.MeshType = Enum.MeshType.Sphere
	maille.Parent = coque
	coque.Parent = modele
	modele.PrimaryPart = coque
	for i = 1, 6 do
		local tache = Instance.new("Part")
		tache.Size = Vector3.new(0.9, 0.9, 0.3)
		tache.Color = teinte
		tache.Material = Enum.Material.Neon
		tache.Anchored = true
		tache.CanCollide = false
		tache.CanQuery = false
		tache.CanTouch = false
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = tache
		local angle = i / 6 * math.pi * 2
		local y = ((i % 3) - 1) * 1.1
		local rayon = 1.55 * math.sqrt(1 - (y / 2.1) ^ 2)
		tache.CFrame =
			CFrame.lookAt(Vector3.new(math.cos(angle) * rayon, y, math.sin(angle) * rayon), Vector3.new(0, y, 0))
		tache.Parent = modele
	end
	return modele
end

-- Montre une créature dans un ViewportFrame (cartes de l'interface).
function Bestiaire.vignette(
	viewport: ViewportFrame,
	espece: string,
	_taille: string?,
	mutation: string?,
	silhouette: boolean?
): Model
	viewport:ClearAllChildren()
	local modele = Bestiaire.creer(espece, "normal", mutation, true)
	for _, d in modele:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("PointLight") then
			d:Destroy()
		elseif silhouette and d:IsA("BasePart") then
			d.Color = Color3.fromRGB(40, 44, 60)
			d.Material = Enum.Material.SmoothPlastic
		end
	end
	-- 25° : la caméra de la vignette est du côté +Z, là où regardent les yeux (D86, important 8)
	modele:PivotTo(CFrame.Angles(0, math.rad(25), 0))
	modele.Parent = viewport
	local camera = Instance.new("Camera")
	local _, etendue = modele:GetBoundingBox()
	local recul = math.max(etendue.X, etendue.Y, etendue.Z) * 1.25 + 2
	camera.FieldOfView = 40
	camera.CFrame = CFrame.lookAt(Vector3.new(0, etendue.Y * 0.62, recul), Vector3.new(0, etendue.Y * 0.45, 0))
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	viewport.LightDirection = Vector3.new(-1, -1.5, -1)
	viewport.Ambient = Color3.fromRGB(190, 190, 200)
	viewport.LightColor = Color3.fromRGB(255, 255, 255)
	return modele
end

return Bestiaire
