--[[
	Garnit les places : chaque lieu habité reçoit des coins de vie (potager, bois coupé, filets qui
	sèchent, marmite…) dans les endroits les plus vides, sans gêner les sentiers ni les habitants.
	Les belles versions sont dans moteur/Places ; ici, les pièces simples et le choix des endroits.
]]

local roblox = require("@lune/roblox")
local B = require("./batir")
local Mondes = require("./monde")
local CFrame, Vector3, Instance = roblox.CFrame, roblox.Vector3, roblox.Instance

local P = {}

-- Pièces simples de chaque objet : { forme, taille, place, couleur, matière }.
-- forme : "b" boîte { x, y, z }, "c" colonne { rayon, hauteur } posée, "s" boule { rayon }.
local PAILLE, FER = { 214, 182, 104 }, { 84, 84, 92 }
local SIMPLES = {
	tasbois = function(s)
		return {
			{ "b", { 6.4, 1.7, 3.4 }, { 0, 0.85, 0 }, s.bois, "Wood" },
			{ "b", { 3.8, 1.7, 3.4 }, { 0, 2.5, 0 }, s.bois, "Wood" },
		}
	end,
	foin = function()
		return {
			{ "b", { 2.8, 3, 3 }, { -1.7, 1.5, 0.25 }, PAILLE, "Grass" },
			{ "b", { 2.8, 3, 3 }, { 1.9, 1.5, 0.6 }, PAILLE, "Grass" },
		}
	end,
	brouette = function(s)
		return {
			{ "b", { 2.4, 1.4, 3.6 }, { 0, 2, 0 }, s.bois, "WoodPlanks" },
			{ "b", { 1.6, 1.6, 6 }, { 0, 0.9, 0 }, B.nuance(s.bois, 0.7), "Wood" },
		}
	end,
	epouvantail = function(s)
		return {
			{ "b", { 0.4, 6.6, 0.4 }, { 0, 3.3, 0.2 }, s.bois, "Wood" },
			{ "b", { 5.2, 0.8, 0.8 }, { 0, 5, 0.2 }, s.accent, "Carpet", 1 },
			{ "s", { 0.75 }, { 0, 6.4, 0 }, PAILLE, "Carpet", 1 },
		}
	end,
	ruche = function(s)
		return {
			{ "b", { 4.2, 1.2, 1.8 }, { 0, 0.6, 0 }, s.bois, "Wood" },
			{ "b", { 3.6, 2.1, 1.7 }, { 0, 2.3, 0 }, PAILLE, "Carpet" },
		}
	end,
	potager = function(s)
		return {
			{ "b", { 8.2, 0.75, 6.2 }, { 0, 0.37, 0 }, s.bois, "Wood" },
			{ "b", { 7.4, 1, 5.4 }, { 0, 1.1, 0 }, { 92, 138, 72 }, "Grass", 1 },
		}
	end,
	linge = function(s)
		return {
			{ "b", { 0.4, 6.4, 0.4 }, { -4.5, 3.2, 0 }, s.bois, "Wood" },
			{ "b", { 0.4, 6.4, 0.4 }, { 4.5, 3.2, 0 }, s.bois, "Wood" },
			{ "b", { 7.6, 2.4, 0.2 }, { 0, 4.4, 0.1 }, { 240, 234, 224 }, "Carpet", 1 },
		}
	end,
	filets = function(s)
		return {
			{ "b", { 8.6, 0.4, 0.4 }, { 0, 4.6, 0 }, s.bois, "Wood" },
			{ "b", { 8, 4.2, 1.6 }, { 0, 2.4, 0 }, { 120, 150, 140 }, "Carpet" },
		}
	end,
	sechoir = function(s)
		return {
			{ "b", { 8.2, 0.4, 0.4 }, { 0, 5.9, 0 }, s.bois, "Wood" },
			{ "b", { 7, 5.4, 2.4 }, { 0, 3, 0 }, { 196, 172, 140 }, "Carpet", 1 },
		}
	end,
	ancre = function()
		return {
			{ "b", { 0.5, 5.4, 0.5 }, { 0, 2.7, 0.3 }, FER, "CorrodedMetal" },
			{ "b", { 4.4, 0.7, 0.6 }, { 0, 0.8, 0.1 }, FER, "CorrodedMetal" },
		}
	end,
	casiers = function(s)
		return {
			{ "b", { 4.4, 1.5, 3 }, { 0, 0.75, 0 }, s.bois, "WoodPlanks" },
			{ "b", { 2, 1.4, 2.9 }, { -0.1, 2.2, 0.1 }, s.bois, "WoodPlanks" },
		}
	end,
	outils = function(s)
		return {
			{ "b", { 5.4, 4.6, 0.6 }, { 0, 2.4, 0.2 }, s.bois, "WoodPlanks" },
			{ "b", { 5, 0.3, 2.2 }, { 0, 0.15, 0.3 }, s.bois, "Wood" },
		}
	end,
	marmite = function()
		return {
			{ "c", { 1.1, 1.5 }, { 0, 1.2, 0 }, FER, "Metal" },
			{ "c", { 1.7, 0.4 }, { 0, 0, 0 }, { 120, 114, 108 }, "Slate" },
			{ "b", { 0.25, 5.2, 0.25 }, { 0, 2.7, 0 }, FER, "Metal", 1 },
		}
	end,
	rondins = function(s)
		return {
			{ "c", { 0.85, 1.5 }, { -2.2, 0, 0.3 }, s.bois, "Wood" },
			{ "c", { 0.85, 1.5 }, { 2.2, 0, 0.5 }, s.bois, "Wood" },
			{ "b", { 4.8, 1.2, 1.2 }, { 0, 0.62, 2.75 }, s.bois, "Wood" },
		}
	end,
	billot = function(s)
		return {
			{ "c", { 1.15, 1.7 }, { 0, 0, 0 }, s.bois, "Wood" },
			{ "b", { 4, 0.4, 4 }, { 0, 0.2, 0 }, B.nuance(s.bois, 1.4), "Wood", 1 },
		}
	end,
	jarres = function(s)
		return {
			{ "c", { 1.1, 3.2 }, { -1.1, 0, 0 }, s.accent, "Sandstone" },
			{ "c", { 0.86, 2.5 }, { 0.9, 0, 0.5 }, s.accent, "Sandstone" },
		}
	end,
	piquenique = function(s)
		return {
			{ "b", { 6.4, 0.3, 2.8 }, { 0, 2.9, 0 }, s.bois, "WoodPlanks" },
			{ "b", { 6.4, 1.8, 1 }, { 0, 0.9, 2.5 }, s.bois, "WoodPlanks" },
			{ "b", { 6.4, 1.8, 1 }, { 0, 0.9, -2.5 }, s.bois, "WoodPlanks" },
		}
	end,
	citrouilles = function()
		return {
			{ "s", { 1.05 }, { -1.2, 0.85, 0.2 }, { 226, 120, 44 }, "SmoothPlastic" },
			{ "s", { 0.9 }, { 1.1, 0.7, 0.5 }, { 226, 120, 44 }, "SmoothPlastic" },
		}
	end,
	totem = function(s)
		return {
			{ "c", { 1.25, 10.2 }, { 0, 0, 0 }, s.bois, "Wood" },
			{ "b", { 7, 1.4, 0.4 }, { 0, 5.6, 0.2 }, s.accent, "Wood", 1 },
		}
	end,
	hamac = function(s)
		return {
			{ "b", { 0.5, 5.6, 0.5 }, { -4.4, 2.8, 0.2 }, s.bois, "Wood" },
			{ "b", { 0.5, 5.6, 0.5 }, { 4.4, 2.8, 0.2 }, s.bois, "Wood" },
			{ "b", { 5.6, 1, 2.2 }, { 0, 2.4, 0 }, s.accent, "Carpet" },
		}
	end,
	abreuvoir = function(s)
		return {
			{ "b", { 6, 1.8, 2.3 }, { 0, 0.9, 0 }, s.bois, "WoodPlanks" },
			{ "b", { 0.4, 3.7, 0.4 }, { 3.4, 1.85, 0 }, FER, "Metal" },
		}
	end,
	crane = function()
		return {
			{ "b", { 3.2, 3.4, 4.4 }, { 0, 1.7, 1.2 }, { 226, 216, 190 }, "Slate" },
			{ "b", { 2, 2, 3.6 }, { 0, 1.2, -2.7 }, { 226, 216, 190 }, "Slate" },
			{ "b", { 0.9, 0.9, 5 }, { 0.2, 0.6, 6 }, { 226, 216, 190 }, "Slate" },
		}
	end,
	panier = function()
		return {
			{ "c", { 0.95, 1.5 }, { -0.8, 0, 0 }, { 186, 134, 80 }, "Wood" },
			{ "c", { 0.78, 1.3 }, { 1, 0, 0.5 }, { 186, 134, 80 }, "Wood" },
		}
	end,
	cairn = function(s)
		return {
			{ "b", { 2.4, 1.6, 2.4 }, { 0, 0.8, 0 }, s.pierre, "Slate" },
			{ "b", { 1.2, 1.8, 1.2 }, { 0, 2.4, 0 }, s.pierre, "Slate" },
		}
	end,
	roue = function(s)
		return {
			{ "b", { 6.8, 3.2, 0.4 }, { 0, 1.7, 0.6 }, s.bois, "Wood" },
			{ "b", { 3.2, 3.4, 0.5 }, { 0.4, 1.75, 0.05 }, s.bois, "Wood" },
		}
	end,
	velo = function(s)
		return { { "b", { 0.8, 2.8, 5.6 }, { 0.1, 1.5, 0 }, s.accent, "Metal" } }
	end,
	jardiniere = function(s)
		return {
			{ "b", { 5, 1.7, 2.4 }, { 0, 0.85, 0 }, s.pierre, "Concrete" },
			{ "b", { 4.6, 1.1, 2 }, { 0, 2.1, 0 }, { 82, 134, 66 }, "Grass", 1 },
		}
	end,
	horloge = function()
		return {
			{ "c", { 0.5, 9.2 }, { 0, 0, 0 }, { 34, 66, 56 }, "Metal" },
			{ "b", { 2.8, 2.8, 1.1 }, { 0, 10.5, 0 }, { 244, 240, 226 }, "SmoothPlastic" },
		}
	end,
}
P.SIMPLES = SIMPLES

-- Couleur du plan, quand l'objet en a une.
local TEINTES = {
	brouette = { 112, 82, 58 },
	filets = { 118, 152, 142 },
	casiers = { 70, 122, 150 },
	jarres = { 186, 102, 66 },
	citrouilles = { 232, 124, 44 },
	panier = { 206, 58, 46 },
	velo = { 62, 132, 168 },
	jardiniere = { 226, 92, 118 },
	linge = { 188, 86, 74 },
	sechoir = { 206, 184, 150 },
	piquenique = { 200, 62, 54 },
}

local function planter(o, s, espece)
	B.modele("Bac", function()
		B.arbreVille(o, { 104, 146, 70 }, espece)
		local bord
		for k = 0, 3 do
			bord = B.piece(
				{ 6.6, 1.5, 0.8 },
				o * CFrame.Angles(0, k * math.pi / 2, 0) * CFrame.new(0, 0.6, -2.9),
				B.nuance(s.pierre, 1.05),
				s.pierreM
			)
		end
		return bord
	end)
end

local function poser(genre, o, s, graine)
	local plan = { g = genre }
	if genre ~= "velo" and genre ~= "jardiniere" then
		plan.bois = s.bois
	else
		plan.pierre = s.pierre
	end
	plan.couleur = TEINTES[genre] or (if genre == "cairn" then s.pierre else s.accent)
	-- même graine d'un monde à l'autre : une sorte n'est fabriquée qu'une fois
	plan.graine = if genre == "cairn" then graine % 2 + 1 else 1
	B.objet("Place_" .. genre, o, plan, function()
		for _, q in SIMPLES[genre](s) do
			local options = { solide = q[6] == nil }
			local cf = o * CFrame.new(q[3][1], q[3][2], q[3][3])
			if q[1] == "b" then
				B.piece(q[2], cf, q[4], q[5], options)
			elseif q[1] == "c" then
				B.colonne(q[2][1], q[2][2], cf, q[4], q[5], options)
			else
				B.boule(q[2][1], cf, q[4], q[5], options)
			end
		end
	end)
end

-- Coins de vie : rayon occupé, puis { objet, x, z, tour }.
local COINS = {
	ferme = { 8.6, { "potager", 0, 0.6 }, { "epouvantail", 5.6, 1.4, -0.3 }, { "brouette", -6.4, -0.6, 0.4 } },
	bois = { 6.6, { "tasbois", -1.8, 0.6 }, { "billot", 4, -0.6 } },
	camp = { 5.6, { "marmite", 0, -1 }, { "rondins", 0, 1.8 } },
	port = { 8.4, { "filets", 0, 1.6 }, { "casiers", 3.6, -2.6, 0.3 }, { "ancre", -4, -2.8, 0.5 } },
	casiers = { 4.4, { "casiers", 0, 0 } },
	nord = { 6.8, { "sechoir", 0, 1.2 }, { "casiers", 2.6, -3, 0.4 } },
	mine = { 6.4, { "outils", -1.8, 1.4 }, { "brouette", 3.8, -0.4, 0.5 } },
	desert = { 5.6, { "roue", 0, 1.6 }, { "jarres", -1.4, -2.4 } },
	etable = { 7.4, { "foin", -3.2, 1 }, { "abreuvoir", 3.2, -2 } },
	table = { 4.8, { "piquenique", 0, 0 } },
	miel = { 5, { "ruche", 0, 1 }, { "panier", 1.8, -2.4 } },
	marche = { 3, { "panier", 0, 0 } },
	linge = { 5.8, { "linge", 0, 0 } },
	sieste = { 6, { "hamac", 0, 0.8 }, { "jarres", 1.6, -3 } },
	totem = { 4.6, { "totem", 0, 0 } },
	jarres = { 3, { "jarres", 0, 0 } },
	recolte = { 7, { "foin", -2.4, 1.4 }, { "citrouilles", 3.4, -1.2 } },
	crane = { 7.6, { "crane", 0, -1 } },
	cairn = { 2.4, { "cairn", 0, 0 } },
	arbre = { 5 }, -- grand arbre dans son bac de pierre
	fleurs = { 3.2, { "jardiniere", 0, 0 } },
}
P.COINS = COINS

-- Ce que chaque monde met dans chaque genre de lieu.
local CHOIX = {
	dinos = { enclos = { "crane", "etable", "ferme", "table", "bois", "camp", "marche" }, nid = { "crane" } },
	mine = {
		bourg = { "arbre", "mine", "bois", "fleurs", "ferme", "arbre", "etable", "marche", "table", "linge", "fleurs" },
		filons = { "mine" },
	},
	peche = {
		port = { "arbre", "port", "sieste", "fleurs", "linge", "arbre", "table", "marche", "casiers", "jarres", "camp" },
		ponton = { "casiers", "camp" },
	},
	nuits = { feu = { "bois" }, hameau = { "ferme" } },
	fjord = {
		village = { "arbre", "nord", "bois", "fleurs", "port", "linge", "ferme", "arbre", "marche", "table", "fleurs" },
		camp = { "camp", "bois" },
		eglise = { "table" },
	},
	canyon = {
		village = { "arbre", "desert", "etable", "jarres", "mine", "arbre", "sieste", "marche", "table", "fleurs" },
		camp = { "camp", "desert" },
	},
	jungle = {
		village = { "totem", "arbre", "sieste", "fleurs", "ferme", "linge", "arbre", "marche", "table", "jarres" },
		camp = { "camp", "sieste" },
		temple = { "totem", "jarres" },
	},
	automne = {
		village = { "arbre", "recolte", "miel", "fleurs", "bois", "ferme", "arbre", "marche", "table", "jarres" },
		camp = { "camp", "bois" },
		sanctuaire = { "jarres" },
		pagode = { "jarres", "table" },
	},
	volcan = {
		village = { "arbre", "nord", "bois", "fleurs", "etable", "linge", "arbre", "table", "marche", "ferme" },
		camp = { "camp" },
		station = { "bois", "table" },
	},
}
local ARBRES = {
	mine = "sapin",
	peche = "feuillu",
	fjord = "sapin",
	canyon = "peuplier",
	jungle = "palmier",
	automne = "erableOr",
	volcan = "bouleau",
	dinos = "fougere",
	-- paysages de la fabrique : une espèce à eux
	boreal = "bouleau",
	cerisiers = "cerisier",
	karst = "feuillu",
	landes = "sorbier",
	lavande = "olivier",
	oasis = "palmier",
	pastel = "barbapapa",
	savane = "acaciaDore",
}
local PARTOUT = { belvedere = { "cairn", "table" }, pierres = { "cairn" }, phare = { "table" } }

-- Mondes de la fabrique : les lieux habités prennent les coins de vie de leur paysage.
local PAYSAGES = {
	boreal = { "arbre", "nord", "bois", "linge", "etable", "arbre", "camp", "marche", "table" },
	cerisiers = { "arbre", "jarres", "bois", "fleurs", "linge", "arbre", "miel", "table", "marche" },
	karst = { "arbre", "jarres", "ferme", "fleurs", "sieste", "arbre", "linge", "marche", "table" },
	landes = { "arbre", "bois", "etable", "linge", "miel", "arbre", "ferme", "marche", "table" },
	lavande = { "arbre", "miel", "jarres", "fleurs", "linge", "arbre", "ferme", "marche", "table" },
	oasis = { "arbre", "jarres", "desert", "sieste", "etable", "arbre", "camp", "marche", "table" },
	pastel = { "arbre", "fleurs", "miel", "linge", "sieste", "arbre", "recolte", "marche", "table" },
	savane = { "arbre", "jarres", "totem", "etable", "sieste", "arbre", "camp", "marche", "table" },
}
local HABITES = {
	village = {},
	enclos = {},
	refuge = { "etable" },
	potager = { "ferme", "recolte" },
	bourg = { "mine" },
	port = { "port", "casiers" },
} -- et leur métier
local HALTES = {
	nid = { "cairn" },
	pature = { "etable", "recolte" },
	serre = { "jarres", "marche" },
	ponton = { "casiers", "camp" },
	filons = { "mine" },
	camp = { "camp", "bois" },
	eglise = { "table" },
	temple = { "jarres" },
	sanctuaire = { "jarres" },
	pagode = { "jarres", "table" },
	station = { "bois", "table" },
}

-- Coins de vie d'un lieu : ceux de son monde, sinon ceux de son paysage.
local function coinsDe(def, genre)
	local nuits = def.mode == "nuits" -- déjà chargé : peu de choses, et rien aux points de vue
	local choix = (CHOIX[if nuits then "nuits" else def.nom] or {})[genre]
	if choix or nuits or def.nom == "ville" then
		return choix or {}
	end
	local paysage = PAYSAGES[Mondes.paysage(def)]
	if paysage and HABITES[genre] then
		local liste = { paysage[1] }
		table.move(HABITES[genre], 1, #HABITES[genre], 2, liste)
		return table.move(paysage, 2, #paysage, #liste + 1, liste)
	end
	return paysage and HALTES[genre] or PARTOUT[genre] or {}
end

-- Emprises au sol de tout ce qui dépasse, une fois pour tout le monde.
local function emprises(R, monde)
	local liste = {}
	for _, o in monde:GetDescendants() do
		if o:IsA("BasePart") and o.Transparency < 1 then
			local p, t, q = o.CFrame.Position, o.Size, o.CFrame
			local r, u, l = q.RightVector, q.UpVector, q.LookVector
			local ex = math.abs(r.X) * t.X + math.abs(u.X) * t.Y + math.abs(l.X) * t.Z
			local ey = math.abs(r.Y) * t.X + math.abs(u.Y) * t.Y + math.abs(l.Y) * t.Z
			local ez = math.abs(r.Z) * t.X + math.abs(u.Z) * t.Y + math.abs(l.Z) * t.Z
			local h = R.hauteur(p.X, p.Z)
			if p.Y + ey / 2 > h + 0.5 and p.Y - ey / 2 < h + 13 then
				table.insert(liste, { p.X, p.Z, ex / 2, ez / 2 })
			end
		end
	end
	return liste
end

function P.garnir(R, s, monde, evites)
	local def = R.def
	local boites
	do -- là où l'on apparaît
		local d, a = R.lieux.depart, def.apparition or { 0, R.lieux.depart.r * 0.5 }
		table.insert(evites, Vector3.new(d.x + a[1], 0, d.z + a[2]))
	end
	local dossier = Instance.new("Folder")
	dossier.Name = "Places"
	local n = 0
	for rang, l in def.lieux do
		for _, nom in coinsDe(def, l.genre) do
			boites = boites or emprises(R, monde)
			local coin = COINS[nom]
			local r = coin[1]
			local mieux, bon = -math.huge, nil
			for k = 6, 160 do -- spirale : l'endroit le plus dégagé de la place
				local d, a = math.sqrt(k / 160) * l.r * 0.96, k * 2.39996 + rang
				local x, z = l.x + math.cos(a) * d, l.z + math.sin(a) * d
				local h, eau = R.hauteur(x, z), R.niveauEau(x, z)
				if math.abs(h - l.y) < 3 and (not eau or h > eau + 1) and R.pente(x, z) < 0.12 then
					local vide = r + 9 -- au-delà, un endroit n'est pas meilleur
					for _, b in boites do
						local dx, dz = math.max(0, math.abs(x - b[1]) - b[3]), math.max(0, math.abs(z - b[2]) - b[4])
						if dx < vide and dz < vide then
							vide = math.min(vide, math.sqrt(dx * dx + dz * dz))
						end
					end
					for _, e in evites do
						vide = math.min(vide, math.sqrt((x - e.X) ^ 2 + (z - e.Z) ^ 2) - 5)
					end
					for _, points in R.chemins do
						for _, p in points do
							if type(p) == "table" and math.abs(p.x - x) < 40 and math.abs(p.z - z) < 40 then
								vide = math.min(vide, math.sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2) - (points.largeur or 7))
							end
						end
					end
					-- bien plat sous toute l'emprise
					for q = 0, 3 do
						local c, e = math.cos(q * math.pi / 2) * r * 0.8, math.sin(q * math.pi / 2) * r * 0.8
						if math.abs(R.hauteur(x + c, z + e) - h) > 0.9 then
							vide = -1
						end
					end
					-- à place égale, plutôt vers le milieu du lieu : c'est là qu'on passe
					local note = vide - 12 * d / l.r
					if vide > r + 1.5 and note > mieux + 0.4 then
						mieux, bon = note, Vector3.new(x, h, z)
					end
				end
			end
			if bon then
				B.dans(dossier)
				local o = CFrame.lookAt(bon, Vector3.new(l.x, bon.Y, l.z))
				if nom == "arbre" then
					planter(o, s, ARBRES[def.nom] or ARBRES[Mondes.paysage(def)])
				end
				for k = 2, #coin do
					local q = coin[k]
					local p = o * CFrame.new(q[2], 0, q[3])
					local h = R.hauteur(p.X, p.Z)
					poser(q[1], CFrame.new(p.X, h, p.Z) * o.Rotation * CFrame.Angles(0, q[4] or 0, 0), s, n)
				end
				table.insert(boites, { bon.X, bon.Z, r * 0.8, r * 0.8 })
				n += 1
			end
		end
	end
	dossier.Parent = monde
	return n
end

P.poser = poser

return P
