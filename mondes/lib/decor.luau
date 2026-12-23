--[[ Pose les constructions d'un monde : lieux, balises, ponts, arbres proches, objets des jeux. ]]

local roblox = require("@lune/roblox")
local B = require("./batir")
local K = require("./creatures")
local Monstres = require("./monstres")
local Mondes = require("./monde")
local V = require("./voyage")
local Places = require("./places")
local Potager = require("./potager")

local CFrame, Vector3, Instance = roblox.CFrame, roblox.Vector3, roblox.Instance

local D = { JEUNE = 0.42 } -- taille d'un animal du mode Refuge à son arrivée
local vie

local function dossier(nom, parent)
	local f = Instance.new("Folder")
	f.Name = nom
	f.Parent = parent
	return f
end

-- Distance à la ligne de fuite la plus proche : d'un nid tout droit vers les enclos, tant que la gardienne
-- poursuit (150 studs). Un rocher posé là ferait attraper un débutant à son premier œuf.
function D.horsFuite(R, x: number, z: number): number
	local d, pres = R.lieux.depart, math.huge
	for _, l in R.def.lieux do
		if l.genre == "nid" then
			local vers = Vector3.new(d.x - l.x, 0, d.z - l.z).Unit
			local dx, dz = x - l.x, z - l.z
			local le = math.clamp(dx * vers.X + dz * vers.Z, 0, 150)
			pres = math.min(pres, math.sqrt((dx - vers.X * le) ^ 2 + (dz - vers.Z * le) ^ 2))
		end
	end
	return pres
end

-- Direction d'arrivée du sentier : l'avant (-Z) d'une construction regarde le visiteur.
function D.capArrivee(R, lieu)
	return R.capArrivee(lieu)
end

--------------------------------------------------------------------------------
-- La ville
--------------------------------------------------------------------------------

local PAS, RUE, MOITIE = 156, 26, 390 -- entraxe des rues, largeur, demi-ville

local function ville(s, monde, def)
	local objets = dossier("Ville", monde)
	local rues, batiments, maisons = dossier("Rues", objets), dossier("Batiments", objets), dossier("Maisons", objets)
	local y = 14 -- niveau du sol de la ville
	local function pos(x, z, cap)
		return CFrame.new(x, y, z) * CFrame.Angles(0, cap or 0, 0)
	end
	B.dans(rues)
	-- chaussées, lignes, trottoirs
	for k = 0, 5 do
		local t = -MOITIE + k * PAS
		B.piece({ RUE, 0.5, MOITIE * 2 + RUE }, pos(t, 0) * CFrame.new(0, 0.05, 0), { 62, 64, 68 }, "Asphalt")
		B.piece({ MOITIE * 2 + RUE, 0.5, RUE }, pos(0, t) * CFrame.new(0, 0.03, 0), { 62, 64, 68 }, "Asphalt")
		for i = 0, 4 do
			local m = -MOITIE + (i + 0.5) * PAS
			for n = -3, 3 do
				B.piece(
					{ 0.6, 0.1, 8 },
					pos(t, m + n * 17) * CFrame.new(0, 0.33, 0),
					{ 240, 236, 220 },
					"SmoothPlastic",
					{ solide = false }
				)
				B.piece(
					{ 8, 0.1, 0.6 },
					pos(m + n * 17, t) * CFrame.new(0, 0.33, 0),
					{ 240, 236, 220 },
					"SmoothPlastic",
					{ solide = false }
				)
			end
			for n, u in { { -5, -48, 7, 20 }, { 6, 34, 5, 13 }, { -6, 12, 4, 9 } } do -- enrobé repris, regards
				for sens = 0, 1 do
					local q = (if sens == 0 then pos(t, m) else pos(m, t, math.pi / 2)) * CFrame.new(u[1], 0, u[2])
					if (n + i + k + sens) % 2 == 0 then
						local ton = 50 + (n * 7 + i * 3) % 9
						B.piece({ u[3], 0.06, u[4] }, q * CFrame.new(0, 0.3, 0), { ton, ton + 1, ton + 4 }, "Asphalt", {
							solide = false,
						})
					else
						B.colonne(
							1.3,
							0.05,
							q * CFrame.new(0, 0.3, 0),
							{ 84, 82, 80 },
							"DiamondPlate",
							{ solide = false }
						)
					end
				end
			end
			for _, cote in { -1, 1 } do -- passages piétons
				for n = -3, 3 do
					B.piece(
						{ 1.8, 0.1, 6 },
						pos(t + n * 3.4, m + cote * 60) * CFrame.new(0, 0.34, 0),
						{ 244, 242, 236 },
						"SmoothPlastic",
						{ solide = false }
					)
				end
			end
		end
	end
	for i = 0, 4 do
		for j = 0, 4 do
			local x, z = -MOITIE + (i + 0.5) * PAS, -MOITIE + (j + 0.5) * PAS
			local t = PAS - RUE
			for _, c in { 0, 1, 2, 3 } do -- trottoir sur le pourtour de l'îlot
				B.piece(
					{ t, 0.9, 9 },
					pos(x, z, c * math.pi / 2) * CFrame.new(0, 0.2, -t / 2 + 4.5),
					{ 186, 184, 178 },
					"Pavement"
				)
				-- bordure de granit et caniveau
				local bord = pos(x, z, c * math.pi / 2) * CFrame.new(0, 0, -t / 2)
				B.piece({ t + 0.5, 0.95, 0.9 }, bord * CFrame.new(0, 0.2, 0.2), { 150, 150, 152 }, "Granite")
				B.piece(
					{ t, 0.12, 1 },
					bord * CFrame.new(0, 0.28, -0.75),
					{ 48, 49, 52 },
					"Concrete",
					{ solide = false }
				)
			end
			for c = 0, 3 do
				B.lampadaire(pos(x, z, c * math.pi / 2) * CFrame.new(-t * 0.28, 0.6, -t / 2 + 2), s)
				B.arbreVille(
					pos(x, z, c * math.pi / 2) * CFrame.new(t * 0.3, 0.4, -t / 2 + 5),
					({ { 96, 142, 66 }, { 120, 156, 74 }, { 214, 140, 160 } })[(i + j + c) % 3 + 1]
				)
				-- mobilier : jamais deux trottoirs pareils
				local q = pos(x, z, c * math.pi / 2) * CFrame.new(0, 0.65, -t / 2 + 3)
				local genre = (i * 3 + j * 5 + c) % 5
				if genre == 0 then
					B.Rue.borneIncendie(q * CFrame.new(-8, 0, -0.8))
					B.banc(q * CFrame.new(10, 0, 3.4), s)
				elseif genre == 1 then
					B.Rue.boiteLettres(q * CFrame.new(-10, 0, 0) * CFrame.Angles(0, math.pi, 0))
					B.Rue.arceaux(q * CFrame.new(6, 0, 0.6))
					if (i + j) % 2 == 0 then
						Places.poser("velo", q * CFrame.new(11, 0, 1) * CFrame.Angles(0, math.pi / 2, 0), s, 0)
					end
				elseif genre == 2 then
					B.banc(q * CFrame.new(-6, 0, 3.4), s)
					B.Rue.poubelle(q * CFrame.new(-11, 0, 2.6))
				elseif genre == 3 and (i + j) % 2 == 0 then
					B.Rue.abribus(q * CFrame.new(4, 0, 1.6), s)
				elseif genre == 4 and (i + j) % 2 == 0 then
					Places.poser("jardiniere", q * CFrame.new(5, 0, 3), s, 0)
				end
				if i % 2 == 1 or j % 2 == 1 then
					B.Rue.feu(q * CFrame.new(-t / 2 + 2.4, 0, -0.9))
				end
			end
		end
	end
	-- centre : place du Soleil
	B.dans(batiments)
	local place = pos(0, 0)
	B.piece({ 110, 0.8, 110 }, place * CFrame.new(0, 0.1, 0), { 206, 196, 176 }, "Cobblestone")
	local bassin = place * CFrame.new(0, 0.4, 0)
	B.objet("Bassin", bassin, { g = "bassin", couleur = { 206, 200, 186 } }, function()
		B.colonne(16, 2, bassin, { 200, 194, 180 }, "Marble")
		B.colonne(3, 7, place * CFrame.new(0, 1, 0), { 214, 208, 196 }, "Marble")
		B.colonne(6, 0.8, place * CFrame.new(0, 7.4, 0), { 214, 208, 196 }, "Marble")
	end)
	B.colonne(
		14.6,
		0.5,
		place * CFrame.new(0, 2, 0),
		{ 90, 180, 200 },
		"Glass",
		{ transparence = 0.3, reflet = 0.25, solide = false }
	)
	local jet = B.boule(1, place * CFrame.new(0, 9.4, 0), { 255, 210, 110 }, "Neon", { solide = false })
	B.lumiere(jet, { 255, 224, 160 }, 40, 1.4)
	B.particules(jet, {
		couleur = { 220, 240, 250 },
		taille = { 0.8, 2.6 },
		vie = { 1.2, 1.8 },
		vitesse = { 14, 18 },
		debit = 40,
		transparence = 0.55,
		angle = 18,
		poussee = -30,
	})
	for c = 0, 7 do
		B.banc(place * CFrame.Angles(0, c * math.pi / 4, 0) * CFrame.new(0, 0.5, -28), s)
		B.arbreVille(place * CFrame.Angles(0, c * math.pi / 4 + 0.39, 0) * CFrame.new(0, 0.4, -40), { 96, 142, 66 })
	end
	B.ecriteau(place * CFrame.new(12, 0.5, 44), def.titre, s)
	Places.poser("horloge", place * CFrame.new(-14, 0.5, 44), s, 0)
	-- huit immeubles autour de la place, puis les quartiers de maisons
	local centre = {
		{ -1, -1, "MAIRIE · CITY HALL", { 222, 214, 200 }, 3, { 74, 104, 150 }, "mairie" },
		{ 0, -1, "HÔPITAL · HOSPITAL", { 236, 238, 240 }, 4, { 214, 62, 62 }, "medecin" },
		{ 1, -1, "POLICE", { 176, 186, 200 }, 2, { 48, 82, 160 }, "police" },
		{ -1, 0, "POMPIERS · FIRE DEPT", { 196, 90, 74 }, 1, { 206, 52, 40 }, "pompier" },
		{ 1, 0, "BOULANGERIE · BAKERY", { 232, 212, 176 }, 2, { 206, 132, 60 }, "boulanger" },
		{ -1, 1, "COLIS · DEPOT", { 186, 170, 148 }, 1, { 214, 142, 66 }, "livreur" },
		{ 0, 1, "MARCHÉ · MARKET", { 210, 200, 184 }, 2, { 92, 156, 84 }, "marche" },
		{ 1, 1, "CONCESSION · CARS", { 200, 206, 212 }, 1, { 58, 134, 160 }, "voitures" },
	}
	for _, b in centre do
		local x, z = b[1] * PAS, b[2] * PAS
		-- la façade regarde la place
		local cap = if b[2] == 0
			then (if b[1] < 0 then -math.pi / 2 else math.pi / 2)
			elseif b[2] < 0 then math.pi
			else 0
		local q = pos(x, z, cap)
		local porte = B.immeuble(q * CFrame.new(0, 0, -20), 64, 44, b[5], b[4], b[3], b[6])
		if b[7] == "boulanger" or b[7] == "marche" then
			B.Rue.cafe(q * CFrame.new(20, 0.8, -52), b[6])
		end
		B.immeuble(q * CFrame.new(-34, 0, 30), 34, 30, b[5] + 2, B.nuance(b[4], 0.9))
		B.immeuble(q * CFrame.new(28, 0, 32), 40, 28, b[5] + 1, B.nuance(b[4], 1.05))
		local borne = B.colonne(
			2.2,
			0.4,
			porte * CFrame.new(0, 0.6, -3),
			b[6],
			"Neon",
			{ nom = "Borne", solide = false, transparence = 0.3 }
		)
		borne:SetAttribute("Service", b[7])
		if b[7] == "voitures" then
			for k = -1, 1 do
				B.voiture(
					q * CFrame.new(k * 14, 0.8, -52),
					({ { 206, 62, 52 }, { 232, 190, 70 }, { 66, 120, 176 } })[k + 2],
					k == 0
				)
			end
		end
	end
	-- trois petits métiers en plein air, aux coins de la place
	for _, k in
		{
			{ -1, 1, "TAXI", { 240, 196, 60 }, "taxi" },
			{ 1, 1, "POSTE · MAIL", { 90, 130, 206 }, "facteur" },
			{ 1, -1, "JARDINS · GARDENS", { 96, 164, 88 }, "jardinier" },
		}
	do
		local q = CFrame.lookAt(
			(place * CFrame.new(k[1] * 45, 0.5, k[2] * 45)).Position,
			(place * CFrame.new(0, 0.5, 0)).Position
		)
		B.etal(q, s, k[4], k[5])
		B.ecriteau(q * CFrame.new(-7.6, 0, -1), k[3], s)
		local borne = B.colonne(
			2.2,
			0.4,
			q * CFrame.new(0, 0.1, -5),
			k[4],
			"Neon",
			{ nom = "Borne", solide = false, transparence = 0.3 }
		)
		borne:SetAttribute("Service", k[5])
	end
	local n = 0
	for i = 0, 4 do
		for j = 0, 4 do
			if math.max(math.abs(i - 2), math.abs(j - 2)) == 2 then
				for _, cote in { -1, 1 } do
					n += 1
					local x, z = -MOITIE + (i + 0.5) * PAS, -MOITIE + (j + 0.5) * PAS
					local m = dossier("Maison" .. n, maisons)
					B.dans(m)
					local q = pos(x, z, if (i + j) % 2 == 0 then 0 else math.pi) * CFrame.new(cote * 31, 0.4, -14)
					local style = table.clone(s)
					style.mur = s.murs[n % #s.murs + 1]
					style.toit = ({ s.toit, { 92, 98, 108 }, { 130, 86, 62 } })[n % 3 + 1]
					local porte = B.maison(
						q,
						34,
						26,
						style,
						{ fumee = n % 4 == 0, variante = n % 2, aile = false, jardin = false }
					)
					for _, p in m:GetDescendants() do -- murs repeints par leur propriétaire (Modes/ville)
						if p:IsA("BasePart") and p.Material.Name == s.murM then
							p.Name = "Mur"
						end
					end
					B.cloture((q * CFrame.new(-27, 0, 38)).Position, (q * CFrame.new(27, 0, 38)).Position, s)
					B.piece({ 6, 0.3, 14 }, q * CFrame.new(0, 0, -23), { 196, 188, 172 }, "Pavement")
					B.piece(
						{ 16, 0.4, 12 },
						q * CFrame.new(-14, 0.1, 27),
						{ 90, 184, 206 },
						"Glass",
						{ transparence = 0.25, reflet = 0.2 }
					)
					B.piece({ 18, 0.3, 14 }, q * CFrame.new(-14, 0, 27), { 226, 220, 206 }, "Limestone")
					B.arbreVille(q * CFrame.new(20, 0, 28), { 104, 150, 70 })
					if cote > 0 then -- haie entre deux voisins
						B.haie(q * CFrame.new(-29.5, 0, -8), q * CFrame.new(-29.5, 0, 36), 4.4, B.suite(q), 6)
					end
					local boite = B.piece(
						{ 1.2, 1.4, 2 },
						porte * CFrame.new(5, 3, -4),
						{ 200, 60, 50 },
						"Metal",
						{ nom = "Boite" }
					)
					B.colonne(0.25, 2.4, porte * CFrame.new(5, 0, -4), { 110, 110, 114 }, "Metal")
					m:SetAttribute("Porte", (porte * CFrame.new(0, 1.5, 0)).Position)
					m:SetAttribute("Numero", n)
					m:SetAttribute("Base", q.Position)
					m:SetAttribute("Cap", if (i + j) % 2 == 0 then 0 else math.pi)
					local toit = B.boule(
						0.5,
						q * CFrame.new(0, 14, 0),
						{ 255, 120, 40 },
						"Neon",
						{ nom = "Foyer", solide = false, transparence = 1 }
					)
					toit.CanQuery = false
					boite.CanCollide = false
				end
			end
		end
	end
	B.dans(batiments)
	for k = 0, 9 do -- voitures garées
		local cote = if k % 2 == 0 then 1 else -1
		B.voiture(
			pos(cote * (PAS / 2 + 9), -330 + k * 72, 0) * CFrame.new(0, 0.3, 0),
			({ { 206, 62, 52 }, { 236, 236, 238 }, { 66, 120, 176 }, { 42, 44, 50 }, { 98, 146, 90 } })[k % 5 + 1],
			k % 3 ~= 0
		)
	end
	-- promenade du front de mer
	for k = -9, 9 do
		B.piece(
			{ 40, 0.7, 12 },
			CFrame.new(k * 40, y, 412),
			if k % 2 == 0 then { 196, 160, 122 } else { 186, 150, 112 },
			"WoodPlanks"
		)
		if k % 3 == 0 then
			B.lampadaire(CFrame.new(k * 40, y + 0.4, 417), s)
			B.banc(CFrame.new(k * 40 + 14, y + 0.4, 410) * CFrame.Angles(0, math.pi, 0), s)
		end
	end
end

--------------------------------------------------------------------------------
-- Un constructeur par genre de lieu. (o = centre du lieu, au sol, face au sentier)
--------------------------------------------------------------------------------

local GENRES = {}

function GENRES.village(o, s, l)
	B.village(o, l.r, s, 6)
end
function GENRES.hameau(o, s, l)
	B.village(o, l.r, s, 5)
end
function GENRES.eglise(o, s)
	B.eglise(o, s)
	for _, x in { -14, 14 } do
		B.lanterne(o * CFrame.new(x, 0, -22), s)
	end
	for k = 0, 8 do
		local q = o
			* CFrame.new(-26 - (k % 3) * 5, -0.3, -8 + math.floor(k / 3) * 7)
			* CFrame.Angles(B.hasard(-0.12, 0.12), 0, B.hasard(-0.1, 0.1))
		B.objet("Tombe", q, { g = "tombe", couleur = s.pierre, graine = 1 + k % 4 }, function()
			B.piece({ 1.8, 3, 0.5 }, q * CFrame.new(0, 1.6, 0), s.pierre, s.pierreM)
		end)
	end
end
function GENRES.belvedere(o, s, l)
	B.belvedere(o * CFrame.Angles(0, math.pi, 0) * CFrame.new(0, 0, -l.r * 0.42), s)
	B.rocher(o * CFrame.new(-14, 0, -4), 4, s.pierre, s.pierreM)
end
function GENRES.camp(o, s)
	B.camp(o, s)
end
-- Loin de la mer, une tour de guet remplace le phare rayé : style.tour = "bois" ou "pierre".
function GENRES.phare(o, s)
	if s.tour then
		B.tourGuet(o * CFrame.new(0, 0, 6), s)
		for k = 0, 2 do
			B.caisse(o * CFrame.new(12 + k * 2.6, 0, -4 - k * 0.8) * CFrame.Angles(0, k * 0.5, 0), s, 2.6)
		end
		B.banc(o * CFrame.new(11, 0, 9) * CFrame.Angles(0, -0.8, 0), s)
	else
		B.phare(o * CFrame.new(0, 0, 6), s)
		B.barque(o * CFrame.new(15, 0, -8) * CFrame.Angles(0, 0.8, 0), s)
	end
	B.maison(o * CFrame.new(-19, 0, 8) * CFrame.Angles(0, 0.5, 0), 16, 13, s)
end
function GENRES.ruines(o, s)
	B.ruines(o, s)
end
function GENRES.pierres(o, s)
	B.pierresLevees(o, s)
end
function GENRES.epave(o, s)
	B.epave(o * CFrame.Angles(0, math.pi / 2, 0), s)
end
function GENRES.avion(o, s)
	B.avion(o * CFrame.Angles(0, 0.9, 0), s)
end
function GENRES.temple(o, s)
	B.temple(o, s)
	for _, x in { -12, 12 } do
		B.feu(o * CFrame.new(x, 0, -44), 0.8)
	end
end
function GENRES.sanctuaire(o, s)
	B.sanctuaire(o, s)
end
function GENRES.pagode(o, s)
	B.pagode(o, s)
end
function GENRES.source(o, s)
	B.sourceChaude(o, s)
end

-- Un lieu bâti seul, à l'origine : pour le mesurer ou le dessiner (apercu/monuments.luau).
function D.seul(genre: string, style, r: number?)
	local d = Instance.new("Folder")
	B.dans(d)
	B.graine(1)
	GENRES[genre](CFrame.new(), style, { r = r or 40 })
	return d
end

-- Hauteur d'un monument bâti seul, du sol à sa pointe : sert à le cadrer (fabrique/cadrage.luau).
function D.hauteur(genre: string, style): number
	local haut = 0
	for _, p in D.seul(genre, style):GetDescendants() do
		if p:IsA("BasePart") then
			local _, y, _, _, _, _, a, b, c = p.CFrame:GetComponents()
			local s = p.Size
			haut = math.max(haut, y + (math.abs(a) * s.X + math.abs(b) * s.Y + math.abs(c) * s.Z) / 2)
		end
	end
	return haut
end
function GENRES.station(o, s)
	B.station(o, s)
end
function GENRES.cabane(o, s)
	B.maison(o * CFrame.new(0, 0, 4), 20, 16, s)
	for k = 0, 9 do
		B.piece(
			{ 6, 1.5, 1.5 },
			o * CFrame.new(16, 0.7 + math.floor(k / 4) * 1.4, -4 + (k % 4) * 1.6),
			{ 110, 84, 62 },
			"Wood",
			{ forme = "Cylinder" }
		)
	end
	B.feu(o * CFrame.new(-8, 0, -14), 0.7)
end

function GENRES.plage(o)
	local toiles = { { 214, 84, 72 }, { 70, 138, 176 }, { 238, 190, 84 } }
	for k = 0, 8 do
		local q = o * CFrame.new(-120 + k * 30, 0, B.hasard(-8, 14)) * CFrame.Angles(0, B.hasard(0, 6), 0)
		B.colonne(0.2, 8, q, { 240, 236, 226 }, "Metal")
		for m = 0, 7 do
			B.piece(
				{ 3.4, 0.15, 5 },
				q
					* CFrame.new(0, 7.8, 0)
					* CFrame.Angles(0, m * math.pi / 4, 0)
					* CFrame.new(0, -0.6, -2.4)
					* CFrame.Angles(-0.3, 0, 0),
				if m % 2 == 0 then toiles[k % 3 + 1] else { 246, 242, 232 },
				"Carpet",
				{ solide = false }
			)
		end
		for _, x in { -3.4, 3.4 } do
			B.piece({ 2.6, 0.5, 6 }, q * CFrame.new(x, 0.8, 1), { 236, 226, 206 }, "WoodPlanks")
			B.piece(
				{ 2.6, 0.5, 3 },
				q * CFrame.new(x, 1.6, -2.9) * CFrame.Angles(-0.6, 0, 0),
				{ 236, 226, 206 },
				"WoodPlanks"
			)
		end
	end
end

function GENRES.ville(_, s, _, monde, def)
	ville(s, monde, def)
end

function GENRES.port(o, s, l, monde, _, R)
	B.village(o, l.r, s, 5)
	GENRES.ponton(o, s, l, monde, nil, R)
	-- aquarium du port : les plus belles prises des joueurs présents y nagent (voir Modes/peche)
	B.dans(monde.Jeu)
	local a = B.modele("Aquarium", function()
		local q = o * CFrame.Angles(0, 0.96, 0) * CFrame.new(0, 0, -44)
		local eau = B.piece(
			{ 20.4, 9, 8.4 },
			q * CFrame.new(0, 6.3, 0),
			{ 92, 178, 206 },
			"Glass",
			{ transparence = 0.72 }
		)
		B.objet("Bassin", q, { g = "aquarium", pierre = s.pierre, matiere = s.pierreM, bois = s.bois }, function()
			B.piece({ 23, 2.6, 11 }, q * CFrame.new(0, 0.5, 0), s.pierre, s.pierreM)
			B.piece({ 20.2, 0.7, 8.2 }, q * CFrame.new(0, 2.2, 0), { 226, 206, 160 }, "Sand")
			for _, x in { -10.6, 10.6 } do
				for _, z in { -4.6, 4.6 } do
					B.piece({ 0.8, 10, 0.8 }, q * CFrame.new(x, 6.6, z), B.nuance(s.bois, 0.8), "Wood")
				end
			end
			B.piece({ 23, 0.9, 10.6 }, q * CFrame.new(0, 11.6, 0), B.nuance(s.bois, 0.9), "WoodPlanks")
		end)
		B.piece({ 20, 0.2, 0.5 }, q * CFrame.new(0, 11, -4), { 200, 240, 250 }, "Neon")
		for n = 1, 7, 2 do -- coraux
			local x, z = -8.6 + n * 2.1, (n % 3 - 1) * 2.4
			local rose =
				{ g = "corail", couleur = ({ { 238, 110, 100 }, { 246, 166, 84 } })[n % 4 // 2 + 1], graine = n }
			B.objet("Corail", q * CFrame.new(x, 2.7, z), rose, function()
				B.boule(
					0.9,
					q * CFrame.new(x, 2.9, z),
					({ { 238, 120, 110 }, { 246, 176, 90 } })[n % 4 // 2 + 1],
					"Carpet"
				)
				B.boule(0.6, q * CFrame.new(x + 0.8, 2.9, z + 0.5), { 226, 120, 180 }, "Carpet")
			end)
		end
		return eau
	end)
	dossier("Poissons", a)
	B.dans(monde.Lieux[l.cle])
end

-- Ponton d'un lieu, orienté vers l'eau la plus proche : repère de son départ, longueur.
function D.jetee(R, l)
	local mieux, cap, bord = math.huge, 0, l.r
	for k = 0, 35 do
		local a = k * math.pi / 18
		for d = l.r * 0.6, l.r + 190, 8 do
			if R.hauteur(l.x - math.sin(a) * d, l.z - math.cos(a) * d) < R.def.mer - 1 then
				-- eau franche : il en faut encore 60 studs plus loin
				if
					d < mieux
					and R.hauteur(l.x - math.sin(a) * (d + 60), l.z - math.cos(a) * (d + 60)) < R.def.mer - 6
				then
					mieux, cap, bord = d, a, d
				end
				break
			end
		end
	end
	local debut = math.max(l.r * 0.7, bord - 30)
	local q = CFrame.new(l.x, 0, l.z) * CFrame.Angles(0, cap, 0) * CFrame.new(0, 0, -debut)
	local sol = R.hauteur(q.X, q.Z)
	return CFrame.new(q.X, math.max(sol + 0.4, R.def.mer + 4), q.Z) * CFrame.Angles(0, cap, 0), bord - debut + 64
end

-- Étal du marchand, et le ponton.
function GENRES.ponton(o, s, l, monde, _, R)
	local q, longueur = D.jetee(R, l)
	B.ponton(q, longueur, s)
	local e = o * CFrame.new(l.r * 0.45, 0, l.r * 0.2) * CFrame.Angles(0, 0.8, 0)
	B.etal(e, s, s.accent)
	local m = B.colonne(
		2,
		0.4,
		e * CFrame.new(0, 0.1, -5),
		s.accent,
		"Neon",
		{ nom = "Marchand", solide = false, transparence = 0.3 }
	)
	m.Parent = monde.Jeu
	if l.genre == "ponton" then
		B.maison(o * CFrame.new(-l.r * 0.35, 0, l.r * 0.35) * CFrame.Angles(0, 0.3, 0), 18, 15, s)
		B.barque(o * CFrame.new(-4, 0, -l.r * 0.45) * CFrame.Angles(0, 1, 0), s)
	end
	for k = 0, 3 do
		B.tonneau(e * CFrame.new(6 + k * 2.6, 0, 1), s)
	end
end

function GENRES.bourg(o, s, l, monde)
	B.village(o, l.r, s, 7)
	local forge = B.forge(o * CFrame.new(-l.r * 0.34, 0, l.r * 0.3) * CFrame.Angles(0, -0.8, 0), s)
	forge.Parent = monde.Jeu
	local e = o * CFrame.new(l.r * 0.36, 0, l.r * 0.34) * CFrame.Angles(0, 0.8, 0)
	B.etal(e, s, { 58, 106, 130 })
	local m = B.colonne(
		2,
		0.4,
		e * CFrame.new(0, 0.1, -5),
		{ 255, 205, 90 },
		"Neon",
		{ nom = "Marchand", solide = false, transparence = 0.3 }
	)
	m.Parent = monde.Jeu
end

function GENRES.filons(o, s, l, monde, def)
	local minerai = def.jeu.minerais[l.rang]
	local f = dossier("Filons" .. l.rang, monde.Jeu)
	for k = 0, 8 do
		local q = o * CFrame.Angles(0, k * 0.7 + 0.35, 0) * CFrame.new(0, 0, -l.r * (if k % 2 == 0 then 0.55 else 0.8))
		B.dans(f)
		local m = B.filon(q, minerai.couleur, B.nuance(s.pierre, 0.8))
		m:SetAttribute("Rang", l.rang)
	end
	B.dans(monde.Lieux[l.cle])
	for k = 0, 4 do
		B.cristaux(
			o * CFrame.Angles(0, k * 1.3 + 0.2, 0) * CFrame.new(0, 0, -l.r * 1.02),
			5 + (k % 3) * 2.4,
			minerai.couleur
		)
	end
	-- treuil et rails
	for _, x in { -3, 3 } do
		B.barre((o * CFrame.new(x, 0, 0)).Position, (o * CFrame.new(x * 0.4, 13, 0)).Position, 0.8, s.bois, "Wood")
	end
	B.tuyau((o * CFrame.new(-2, 12.6, 0)).Position, (o * CFrame.new(2, 12.6, 0)).Position, 0.8, s.bois, "Wood")
	B.piece({ 0.2, 10, 0.2 }, o * CFrame.new(0, 7.4, 0), { 150, 130, 100 }, "Carpet", { solide = false })
	for k = 0, 9 do
		B.piece({ 5, 0.3, 0.8 }, o * CFrame.new(0, 0.1, -8 - k * 2), B.nuance(s.bois, 0.8), "Wood")
	end
	for _, x in { -1.7, 1.7 } do
		B.piece({ 0.3, 0.4, 21 }, o * CFrame.new(x, 0.4, -17), { 122, 118, 116 }, "Metal")
	end
	local plan = { g = "wagonnet", couleur = minerai.couleur, graine = l.rang }
	B.objet("Wagonnet", o * CFrame.new(0, 0.42, -15), plan, function()
		B.piece({ 4.4, 2.6, 5.6 }, o * CFrame.new(0, 2.2, -15), { 96, 82, 74 }, "CorrodedMetal")
		for k = 0, 4 do
			B.piece(
				{ 1.7, 1.5, 1.7 },
				o * CFrame.new(-1 + (k % 2) * 2, 3.6, -17 + k) * CFrame.Angles(k, k, 0.4),
				minerai.couleur,
				"Slate",
				{ solide = false }
			)
		end
	end)
	B.lampadaire(o * CFrame.new(9, 0, 8), s)
	B.lampadaire(o * CFrame.new(-9, 0, -20) * CFrame.Angles(0, 2, 0), s)
end

-- Un animal du refuge, doré : statue de l'allée et de l'arche.
local function statue(def, rang: number, o, k: number)
	local r = def.jeu.rangs[rang]
	local m = K.batir(r.creature, o, k, { 236, 190, 84 }, { 255, 226, 140 }, nil, { motif = 1 })
	m.Name = "Statue"
	m:SetAttribute("Robe", "dore")
	return m
end

function GENRES.enclos(_, s, l, monde, def)
	local repas = def.jeu.nourriture -- mode Refuge : on nourrit, on ne vole pas d'œufs
	local bases = dossier("Enclos", monde.Jeu)
	local couleurs = {
		{ 226, 84, 74 },
		{ 240, 158, 62 },
		{ 244, 212, 84 },
		{ 120, 196, 96 },
		{ 78, 190, 196 },
		{ 84, 134, 226 },
		{ 156, 104, 220 },
		{ 230, 120, 178 },
	}
	for k = 0, 7 do -- quatre enclos de chaque côté de l'allée qui mène aux nids
		local cote = if k % 2 == 0 then -1 else 1
		local rang = math.floor(k / 2)
		B.dans(bases)
		local q = CFrame.new(l.x + cote * 62, l.y, l.z + 82 - rang * 56) * CFrame.Angles(0, cote * math.pi / 2, 0)
		B.enclos(q, s, couleurs[k + 1]).Name = "Enclos" .. (k + 1)
	end
	B.dans(monde.Lieux[l.cle])
	-- allée en fête : guirlandes d'un enclos à l'autre, bacs à fleurs, statue au milieu
	local fetes, feuille = {}, (def.nature and def.nature.herbe and def.nature.herbe.couleurs[1]) or { 96, 132, 70 }
	for k, r in def.jeu.rangs do
		fetes[k] = r.couleur
	end
	for rang = 0, 4 do
		local z = l.z + 110 - rang * 56
		local g, d = CFrame.new(l.x - 31, l.y, z), CFrame.new(l.x + 31, l.y, z)
		for _, c in { g, d } do
			B.colonne(0.5, 15, c * CFrame.new(0, -0.5, 0), s.bois, "Wood")
			B.boule(0.9, c * CFrame.new(0, 14.9, 0), fetes[rang + 1], "SmoothPlastic", { solide = false })
		end
		B.guirlande((g * CFrame.new(0, 14, 0)).Position, (d * CFrame.new(0, 14, 0)).Position, fetes, s)
	end
	for k = 0, 7 do
		local cote = if k % 2 == 0 then -1 else 1
		for _, dz in { -14, 14 } do
			B.bac(
				CFrame.new(l.x + cote * 38, l.y, l.z + 82 - math.floor(k / 2) * 56 + dz)
					* CFrame.Angles(0, math.pi / 2, 0),
				fetes,
				feuille,
				s
			)
		end
	end
	local milieu = CFrame.new(l.x, l.y, l.z + 54)
	if repas then -- la statue du plus rare, sur son socle
		B.colonne(6, 1.2, milieu, s.pierre, "Slate")
		B.colonne(4.4, 2.4, milieu, B.nuance(s.pierre, 1.1), "Slate")
		B.souder(statue(def, 5, milieu * CFrame.new(0, 2.4, 0), 0.6))
	else
		B.fontaineOeuf(milieu, def.jeu.rangs[4].couleur, def.jeu.rangs[4].tache, s)
	end
	-- arche d'entrée de la vallée
	local q = CFrame.new(l.x, l.y, l.z - 128)
	for _, x in { -17, 17 } do
		B.colonne(2.6, 26, q * CFrame.new(x, -1, 0), s.bois, "Wood")
		B.feu(q * CFrame.new(x, 0, 9), 1)
	end
	B.barre((q * CFrame.new(-21, 24, 0)).Position, (q * CFrame.new(21, 24, 0)).Position, 2.6, s.bois, "Wood")
	B.ecriteau(
		q * CFrame.new(24, 0, 6) * CFrame.Angles(0, math.pi, 0),
		`→ {if repas then repas.icone else "🥚"}`,
		s
	)
	if repas then
		B.souder(statue(def, 4, q * CFrame.new(0, 25.3, 0) * CFrame.Angles(0, math.pi, 0), 0.62))
	elseif def.jeu.creature then -- l'œuf le plus rare du monde, posé sur l'arche
		local r = def.jeu.rangs[5]
		B.oeuf(q * CFrame.new(0, 25, 0), 4.2, r.couleur, r.tache, 2)
	else
		local crane = q * CFrame.new(0, 27.5, 1) * CFrame.Angles(0, math.pi, 0)
		B.piece({ 6, 5, 7 }, crane, { 232, 222, 200 }, "Limestone")
		B.piece({ 4.6, 3, 7 }, crane * CFrame.new(0, -0.8, -6), { 232, 222, 200 }, "Limestone")
		for _, x in { -1.7, 1.7 } do
			B.boule(0.9, crane * CFrame.new(x, 0.9, -3.2), { 255, 150, 60 }, "Neon")
		end
	end
	B.puits(CFrame.new(l.x, l.y, l.z + 122), s)
end

-- Huit potagers de part et d'autre d'une allée, le marché au bout.
function GENRES.potager(_, s, l, monde, def)
	local dossierPotagers = dossier("Potagers", monde.Jeu)
	local teintes = {}
	for k = 0, 7 do
		local cote, rang = if k % 2 == 0 then -1 else 1, k // 2
		teintes[k + 1] = def.jeu.cultures[k + 1].couleur
		B.dans(dossierPotagers)
		local q = CFrame.new(l.x + cote * 62, l.y, l.z + 82 - rang * 56) * CFrame.Angles(0, cote * math.pi / 2, 0)
		Potager.potager(q, s, teintes[k + 1]).Name = "Potager" .. (k + 1)
	end
	B.dans(monde.Lieux[l.cle])
	local feuille = def.jeu.cultures[1].feuille
	for rang = 0, 4 do
		local z = l.z + 110 - rang * 56
		local g, d = CFrame.new(l.x - 31, l.y, z), CFrame.new(l.x + 31, l.y, z)
		for _, c in { g, d } do
			B.colonne(0.5, 15, c * CFrame.new(0, -0.5, 0), s.bois, "Wood")
			B.bac(c * CFrame.new(0, 0, 5) * CFrame.Angles(0, math.pi / 2, 0), teintes, feuille, s)
		end
		B.guirlande((g * CFrame.new(0, 14, 0)).Position, (d * CFrame.new(0, 14, 0)).Position, teintes, s)
	end
	B.puits(CFrame.new(l.x + 24, l.y, l.z + 122), s)
	-- le marché au milieu : un étal de chaque côté, et le tapis où l'on vend tout
	local m = CFrame.new(l.x, l.y, l.z - 2)
	for _, x in { -16, 16 } do
		local etal = m * CFrame.new(x, 0, 0) * CFrame.Angles(0, if x < 0 then -math.pi / 2 else math.pi / 2, 0)
		B.etal(etal, s, teintes[if x < 0 then 3 else 5])
	end
	local options = { nom = "Marchand", solide = false, transparence = 0.3 }
	local tapis = B.colonne(3, 0.3, m * CFrame.new(0, 0.1, 0), { 255, 205, 90 }, "Neon", options)
	tapis.Parent = monde.Jeu
end

function GENRES.serre(o, s, l, monde, def)
	for _, c in def.jeu.cultures do
		if c.rang == l.rang then
			local graine = Potager.serre(o, s, c)
			graine.Name = "Graine" .. l.rang
			graine.Parent = monde.Jeu
			return
		end
	end
end

function GENRES.nid(o, s, l, monde, def)
	local rang = def.jeu.rangs[l.rang]
	B.nid(o, rang.couleur, { 150, 116, 70 }, s.pierre)
	local f = dossier("Nid" .. l.rang, monde.Jeu)
	B.dans(f)
	for k = 0, 2 do
		local oeuf = B.oeuf(
			o * CFrame.Angles(0, k * 2.09, 0) * CFrame.new(0, 0.6, -3.6),
			1.7 + l.rang * 0.12,
			rang.couleur,
			rang.tache,
			(l.rang - 1) % 3 + 1
		)
		oeuf.Name = "Oeuf" .. (k + 1)
		B.souder(oeuf)
	end
	local g = K.batir(
		def.jeu.creature,
		o * CFrame.new(0, 0, 15),
		1.5 + l.rang * 0.28,
		def.jeu.dinos[l.rang],
		rang.couleur,
		nil,
		{ motif = (l.rang - 1) % 3 + 1 }
	)
	g.Name = "Gardienne"
	B.souder(g)
end

GENRES.refuge = GENRES.enclos

-- Un pré : quatre jeunes à nourrir, un grand au fond, le buisson où remplir son sac.
function GENRES.pature(o, s, l, monde, def)
	local r, repas = def.jeu.rangs[l.rang], def.jeu.nourriture
	local f = dossier("Pature" .. l.rang, monde.Jeu)
	local motif = (l.rang - 1) % 3 + 1
	for k = 0, 2 do -- clôture au fond : on entre par le sentier sans rien contourner
		local a, b = 0.9 + k * 0.45, 1.35 + k * 0.45
		local function bord(t)
			return (o * CFrame.new(math.cos(t) * l.r * 0.86, 0, math.sin(t) * l.r * 0.86)).Position
		end
		B.cloture(bord(a), bord(b), s)
	end
	local balise = B.boule(0.6, o * CFrame.new(0, 13, 0), r.couleur, "Neon", { solide = false, transparence = 0.2 })
	B.lumiere(balise, r.couleur, 40, 1.2)
	B.dans(f)
	local grande = K.batir(r.creature, o * CFrame.new(0, 0, l.r * 0.5), 1.1, r.couleur, r.tache, nil, { motif = motif })
	grande.Name = "Grande"
	B.souder(grande)
	for k = 1, 4 do
		local q = o * CFrame.Angles(0, k * 1.57 + 0.6, 0) * CFrame.new(0, 0, l.r * 0.38)
		local b = K.batir(r.creature, q, D.JEUNE, r.couleur, r.tache, nil, { motif = motif, petit = 1 })
		b.Name = "Bete" .. k
		B.souder(b)
	end
	local herbe = def.nature and def.nature.herbe
	Potager.plante("Buisson", o * CFrame.new(-l.r * 0.55, 0, -l.r * 0.2), {
		forme = "buisson",
		couleur = repas.couleur,
		feuille = herbe and herbe.couleurs[1] or { 96, 140, 70 },
	}, 2)
end

function GENRES.feu(o, s, l, monde)
	local flamme = B.feu(o, 1.7)
	flamme.Name = "Feu"
	flamme.Parent = monde.Jeu
	for k = 0, 3 do
		B.tente(
			o * CFrame.Angles(0, 0.8 + k * 1.5, 0) * CFrame.new(0, 0, -34),
			({ { 150, 96, 60 }, { 84, 100, 78 }, { 118, 66, 54 }, { 92, 90, 110 } })[k + 1],
			s
		)
	end
	for k = 0, 5 do
		B.piece(
			{ 6.4, 1.8, 1.8 },
			o * CFrame.Angles(0, k * 1.05, 0) * CFrame.new(0, 0.8, -12),
			{ 92, 70, 52 },
			"Wood",
			{ forme = "Cylinder" }
		)
	end
	-- palissade ouverte sur le sentier
	for k = 3, 57 do
		if k % 20 > 2 then
			local h = B.hasard(8, 10.5)
			local q = o * CFrame.Angles(0, k * math.pi / 30, 0) * CFrame.new(0, -0.8, -l.r * 0.86)
			B.colonne(1.15, h, q, B.nuance({ 96, 74, 56 }, B.hasard(0.85, 1.1)), "Wood")
			B.colonne(0.6, 1.2, q * CFrame.new(0, h, 0), { 130, 104, 80 }, "Wood")
		end
	end
	for k = 0, 4 do
		B.lampadaire(o * CFrame.Angles(0, k * 1.26 + 0.3, 0) * CFrame.new(0, 0, -44), s)
	end
	-- défenses à bâtir ensemble : cachées au départ, montrées quand les bûches sont données
	local chantiers = dossier("Chantiers", monde.Jeu)
	local noir = { solide = false }
	B.dans(dossier("Palissade", chantiers))
	for k = 3, 57 do
		if k % 20 > 2 then
			local q = o * CFrame.Angles(0, k * math.pi / 30, 0) * CFrame.new(0, 0, -l.r * 0.86 - 2.6)
			B.colonne(0.55, 9, q * CFrame.Angles(-0.6, 0, 0), { 132, 104, 76 }, "Wood", noir)
			if k % 4 == 0 then
				-- lanterne pendue à la pointe du pieu
				local fer = { 46, 44, 46 }
				local lampe = B.piece({ 0.7, 1, 0.7 }, q * CFrame.new(0, 6.1, 5.3), { 255, 176, 92 }, "Neon", noir)
				B.piece({ 1.1, 0.2, 1.1 }, q * CFrame.new(0, 6.7, 5.3), fer, "Metal", noir)
				B.piece({ 0.9, 0.16, 0.9 }, q * CFrame.new(0, 5.54, 5.3), fer, "Metal", noir)
				B.piece({ 0.1, 0.8, 0.1 }, q * CFrame.new(0, 7.15, 5.3), fer, "Metal", noir)
				B.lumiere(lampe, { 255, 170, 80 }, 22, 1.2)
			end
		end
	end
	B.dans(dossier("Abri", chantiers))
	local rondin, bardeau = { 104, 78, 56 }, { 122, 90, 62 }
	B.objet(
		"AbriDeRondins",
		o,
		{ g = "abri", demi = 9.6, bas = 14.4, haut = 20.4, bois = rondin, toit = bardeau },
		function()
			for k = 0, 3 do
				local q = o * CFrame.Angles(0, k * math.pi / 2, 0)
				B.colonne(0.62, 15, q * CFrame.new(7.78, 0, 7.78), rondin, "Wood")
				B.piece({ 18, 0.8, 0.8 }, q * CFrame.new(0, 14.7, 7.78), rondin, "Wood", noir)
			end
			B.pyramide(o * CFrame.new(0, 14.8, 0), 9.6, 6, bardeau, "WoodPlanks", noir)
		end
	)
	B.dans(dossier("Tour", chantiers))
	local tour = o * CFrame.new(l.r * 0.5, 0, l.r * 0.42)
	B.objet("TourDeGuet", tour, {
		g = "guet",
		haut = 21.35,
		pied = 4.6,
		tete = 3.9,
		plate = 5.5,
		bois = rondin,
		toit = bardeau,
	}, function()
		for _, x in { -4, 4 } do
			for _, z in { -4, 4 } do
				B.colonne(0.6, 30, tour * CFrame.new(x, -1, z), { 104, 78, 56 }, "Wood")
			end
		end
		B.piece({ 11, 0.7, 11 }, tour * CFrame.new(0, 21, 0), { 132, 100, 70 }, "WoodPlanks")
		for k = 0, 3 do
			local q = tour * CFrame.Angles(0, k * math.pi / 2, 0)
			B.piece({ 11, 0.5, 0.5 }, q * CFrame.new(0, 24.4, -5.2), { 104, 78, 56 }, "Wood")
			B.piece(
				{ 0.4, 12, 0.4 },
				q * CFrame.new(0, 10, -4) * CFrame.Angles(0, 0, 0.75),
				{ 104, 78, 56 },
				"Wood",
				noir
			)
		end
		B.piece({ 13, 0.5, 13 }, tour * CFrame.new(0, 29.4, 0), { 92, 70, 52 }, "WoodPlanks")
		B.pyramide(tour * CFrame.new(0, 29.6, 0), 7.2, 4.2, { 112, 82, 58 }, "WoodPlanks")
		B.piece({ 2, 24, 1 }, tour * CFrame.new(0, 11, -6), { 150, 116, 82 }, "Wood", { classe = "TrussPart" })
	end)
	B.lumiere(B.boule(0.8, tour * CFrame.new(0, 27.6, 0), { 255, 200, 120 }, "Neon", noir), { 255, 200, 120 }, 50, 1.6)
	B.dans(chantiers)
	for k, cle in { "Palissade", "Abri", "Tour" } do
		local q = o * CFrame.Angles(0, 2.4 + k * 0.5, 0) * CFrame.new(0, 0, -20)
		B.colonne(0.3, 5, q, { 104, 78, 56 }, "Wood")
		B.piece(
			{ 4.4, 2.8, 0.4 },
			q * CFrame.new(0, 4.6, -0.4),
			{ 178, 142, 100 },
			"WoodPlanks",
			{ nom = "Panneau" .. cle }
		)
		for n = 0, 4 do
			B.colonne(
				0.5,
				4,
				q
					* CFrame.new(-1 + (n % 3) + math.floor(n / 3) * 0.5, 0.5 + math.floor(n / 3) * 0.9, 3)
					* CFrame.Angles(-math.pi / 2, 0, 0),
				{ 128, 92, 62 },
				"Wood",
				noir
			)
		end
	end
	B.etal(o * CFrame.new(20, 0, 18) * CFrame.Angles(0, 0.8, 0), s, { 118, 66, 54 })
end

--------------------------------------------------------------------------------
-- Assemblage
--------------------------------------------------------------------------------

-- Pont de bois sur les points d'un sentier marqués « pont ».
-- Longue travée : deux portiques, deux câbles porteurs et leurs suspentes, sans pilier dans l'eau.
local function suspendre(R, s, points, i1, i2, w)
	local a, b = points[i1], points[i2]
	local pa, pb = Vector3.new(a.x, a.y, a.z), Vector3.new(b.x, b.y, b.z)
	for _, bout in { { pa, points[i1 + 1], a }, { pb, points[i2 - 1], b } } do
		local p, vers = bout[1], bout[2]
		local o = CFrame.lookAt(p, Vector3.new(vers.x, p.Y, vers.z))
		local fond = R.hauteur(p.X, p.Z) - 3
		for _, x in { -w / 2 - 0.9, w / 2 + 0.9 } do
			local q = (o * CFrame.new(x, 0, 0)).Position
			B.colonne(1.1, p.Y + 17 - fond, CFrame.new(q.X, fond, q.Z), B.nuance(s.bois, 0.8), "Wood")
		end
		B.piece({ w + 4.6, 1.2, 1.2 }, o * CFrame.new(0, 15.6, 0), s.bois, "Wood")
		B.piece({ w + 7, 0.6, 2.6 }, o * CFrame.new(0, 17.2, 0), s.toit, s.toitM or "Slate")
	end
	local long = 0
	local cumul = { [i1] = 0 }
	for i = i1 + 1, i2 do
		long += math.sqrt((points[i].x - points[i - 1].x) ^ 2 + (points[i].z - points[i - 1].z) ^ 2)
		cumul[i] = long
	end
	for _, x in { -w / 2 - 0.9, w / 2 + 0.9 } do
		local avant
		for i = i1, i2 do
			local p, q = points[i], points[math.min(i2, i + 1)]
			local r = points[math.max(i1, i - 1)]
			local o = CFrame.lookAt(Vector3.new(p.x, 0, p.z), Vector3.new(p.x + q.x - r.x, 0, p.z + q.z - r.z))
			local t = cumul[i] / long
			local haut = 15.4 - 11.2 * 4 * t * (1 - t) -- le câble plonge jusqu'à la main courante
			local c = (o * CFrame.new(x, 0, 0)).Position + Vector3.new(0, p.y + haut, 0)
			if avant then
				B.barre(avant, c, 0.4, { 92, 80, 66 }, "Carpet", { solide = false })
			end
			if i > i1 and i < i2 then
				B.piece({ 0.16, haut, 0.16 }, CFrame.new(c - Vector3.new(0, haut / 2, 0)), { 92, 80, 66 }, "Carpet", {
					solide = false,
				})
			end
			avant = c
		end
	end
end

local function ponts(R, s, parent)
	B.dans(dossier("Ponts", parent))
	for _, points in R.chemins do
		local w = points.largeur + 3
		-- travées de plus de 60 studs : ponts suspendus
		local suspendu = {}
		local i1 = nil
		for i = 1, #points do
			if points[i].pont and not i1 then
				i1 = math.max(1, i - 1)
			elseif i1 and (not points[i].pont or i == #points) then
				local p, q = points[i1], points[i]
				if (p.x - q.x) ^ 2 + (p.z - q.z) ^ 2 > 60 ^ 2 then
					suspendre(R, s, points, i1, i, w)
					for k = i1, i - 1 do
						suspendu[k] = true
					end
				end
				i1 = nil
			end
		end
		for i = 1, #points - 1 do
			local a, b = points[i], points[i + 1]
			if a.pont or b.pont then
				local pa, pb = Vector3.new(a.x, a.y, a.z), Vector3.new(b.x, b.y, b.z)
				local long = (pb - pa).Magnitude
				local q = CFrame.lookAt((pa + pb) / 2, pb)
				local nb = math.max(1, math.floor(long / 5.4))
				for k = 0, nb - 1 do
					B.piece(
						{ w, 0.6, long / nb + 0.05 },
						q * CFrame.new(0, 0.1, -long / 2 + (k + 0.5) * long / nb),
						B.nuance(s.bois, 1 + 0.08 * (k % 3)),
						"WoodPlanks"
					)
				end
				for _, x in { -w / 2, w / 2 } do
					B.piece({ 0.4, 0.4, long }, q * CFrame.new(x, 3.3, 0), B.nuance(s.bois, 1.1), "Wood")
					B.piece({ 0.8, 1, long }, q * CFrame.new(x * 0.8, -0.6, 0), B.nuance(s.bois, 0.75), "Wood")
					local p = (CFrame.lookAt(pa, pb) * CFrame.new(x, 0, 0)).Position
					if i % 2 == 0 and not suspendu[i] then
						local fond = R.hauteur(p.X, p.Z) - 3
						B.colonne(0.7, a.y + 4 - fond, CFrame.new(p.X, fond, p.Z), B.nuance(s.bois, 0.7), "Wood")
					else
						B.piece({ 0.5, 4, 0.5 }, CFrame.new(p + Vector3.new(0, 1.6, 0)), B.nuance(s.bois, 0.75), "Wood")
					end
				end
				if i % 6 == 0 then
					B.lampadaire(
						CFrame.lookAt(pa, pb) * CFrame.new(w / 2 - 0.4, 0.3, 0) * CFrame.Angles(0, math.pi / 2, 0),
						s
					)
				end
			end
		end
	end
end

function D.placeBalise(l, cap: number): (number, number, number) -- x, z, orientation
	local d = if l.genre == "ville" then 34 else l.r * 0.82
	local a = cap + 0.32
	return l.x - math.sin(a) * d, l.z - math.cos(a) * d, a
end

-- Balise d'un lieu : pierre gravée et cristal ; s'allume quand le joueur découvre le lieu.
local function poserBalise(R, l, cap, s)
	local x, z, a = D.placeBalise(l, cap)
	local o = CFrame.new(x, if l.genre == "ville" then 14.4 else R.hauteur(x, z), z) * CFrame.Angles(0, a, 0)
	return B.modele("Balise_" .. l.cle, function(m)
		B.objet("Stele", o, { g = "stele", couleur = B.nuance(s.pierre, 0.94) }, function()
			B.colonne(2.5, 0.8, o * CFrame.new(0, -0.4, 0), s.pierre, s.pierreM)
			B.piece({ 2.1, 4.4, 1.2 }, o * CFrame.new(0, 2.6, 0), s.pierre, s.pierreM)
		end)
		local c = B.piece(
			{ 0.62, 1.3, 0.62 },
			o * CFrame.new(0, 5.6, 0) * CFrame.Angles(0, 0.78, 0),
			s.lumiere,
			"Neon",
			{ nom = "Cristal", solide = false }
		)
		B.lumiere(c, s.lumiere, 18, 1)
		m:SetAttribute("Arrivee", (o * CFrame.new(0, 3.4, 6)).Position)
		return c
	end)
end

-- Place libre autour d'un lieu : aucune construction à moins de `marge`, près de l'arrivée.
local function placeLibre(R, l, cap, dossierLieu, marge, evites)
	local boites = {}
	for _, o in dossierLieu:GetDescendants() do
		if o:IsA("BasePart") and o.Transparency < 1 then
			local p, t = o.CFrame.Position, o.Size
			local h = R.hauteur(p.X, p.Z)
			local q = o.CFrame
			local ex = math.abs(q.RightVector.X) * t.X + math.abs(q.UpVector.X) * t.Y + math.abs(q.LookVector.X) * t.Z
			local ey = math.abs(q.RightVector.Y) * t.X + math.abs(q.UpVector.Y) * t.Y + math.abs(q.LookVector.Y) * t.Z
			local ez = math.abs(q.RightVector.Z) * t.X + math.abs(q.UpVector.Z) * t.Y + math.abs(q.LookVector.Z) * t.Z
			if p.Y + ey / 2 > h + 0.8 and p.Y - ey / 2 < h + 8 then
				table.insert(boites, { p.X, p.Z, ex / 2 + marge, ez / 2 + marge })
			end
		end
	end
	for _, o in dossierLieu.Parent.Parent.Jeu:GetDescendants() do -- le terrain d'un joueur n'est jamais libre
		if o.Name == "Dalle" then
			local cote = math.max(o.Size.X, o.Size.Z) / 2 + marge
			table.insert(boites, { o.CFrame.Position.X, o.CFrame.Position.Z, cote, cote })
		end
	end
	for _, e in evites do
		table.insert(boites, { e.X, e.Z, marge + 3, marge + 3 })
	end
	for _, part in { 0.7, 0.8, 0.6, 0.9, 0.5, 1, 1.1, 1.2 } do
		for k = 0, 23 do
			local a = cap + (if k % 2 == 0 then 1 else -1) * (0.18 + k * 0.13)
			local x, z = l.x - math.sin(a) * l.r * part, l.z - math.cos(a) * l.r * part
			local h, eau = R.hauteur(x, z), R.niveauEau(x, z)
			local libre = math.abs(h - l.y) < 7 and (not eau or h > eau + 1)
			for _, b in boites do
				libre = libre and not (math.abs(x - b[1]) < b[3] and math.abs(z - b[2]) < b[4])
			end
			if libre then
				table.insert(evites, Vector3.new(x, h, z))
				return CFrame.new(x, h, z) * CFrame.Angles(0, a, 0)
			end
		end
	end
	return nil
end

-- En ville, à côté de la balise de la place : `x` vers la droite de l'arrivant.
local function enVille(balise, x)
	local p, a = balise.PrimaryPart.CFrame.Position, balise:GetAttribute("Arrivee")
	return CFrame.lookAt(Vector3.new(p.X, 14.4, p.Z), Vector3.new(a.X, 14.4, a.Z)) * CFrame.new(x, 0, 1)
end

local PEAUX = { { 232, 190, 158 }, { 150, 104, 76 }, { 204, 154, 118 }, { 98, 66, 50 }, { 240, 206, 178 } }
local CHEVEUX = { { 58, 42, 34 }, { 176, 118, 58 }, { 214, 196, 150 }, { 34, 30, 32 }, { 150, 150, 154 } }

-- Garde-robe de chaque monde : ce qu'on y porte, pour que personne ne soit habillé comme son voisin.
local COULEURS = {
	{ 70, 112, 156 },
	{ 164, 72, 62 },
	{ 98, 124, 82 },
	{ 196, 156, 84 },
	{ 118, 84, 122 },
	{ 206, 196, 176 },
	{ 62, 78, 92 },
	{ 176, 112, 74 },
	{ 92, 142, 140 },
}
local PANTALONS = { { 58, 66, 88 }, { 88, 74, 58 }, { 62, 62, 66 }, { 112, 96, 72 }, { 74, 84, 70 } }
local GARDE_ROBES = {
	fjord = { tenues = { "pull", "pull", "veste", "salopette", "robe" }, tetes = { "bonnet", "echarpe" }, bottes = 2 },
	canyon = { tenues = { "chemise", "veste", "robe", "chemise" }, tetes = { "chapeau" }, bottes = 2 },
	jungle = { tenues = { "chemise", "pull", "robe" }, tetes = { "chapeau" }, legers = true },
	automne = { tenues = { "veste", "pull", "robe", "salopette" }, tetes = { "echarpe", "bonnet" }, bottes = 3 },
	volcan = { tenues = { "pull", "veste", "salopette", "robe" }, tetes = { "bonnet", "echarpe" }, bottes = 2 },
	peche = {
		tenues = { "salopette", "pull", "chemise", "robe" },
		tetes = { "chapeau", "bonnet" },
		bottes = 2,
		legers = true,
	},
	mine = { tenues = { "salopette", "chemise", "pull" }, tetes = { "bonnet" }, bottes = 1 },
	dinos = { tenues = { "chemise", "salopette", "pull", "robe" }, tetes = { "chapeau" }, bottes = 2, legers = true },
	ville = { tenues = { "veste", "chemise", "pull", "robe" }, tetes = { "echarpe" }, bottes = 5 },
	nuits = { tenues = { "pull", "chemise" }, tetes = { "bonnet" }, bottes = 1 },
	-- paysages de la fabrique (mondes/fabrique/biomes)
	boreal = { tenues = { "pull", "veste", "pull", "salopette", "robe" }, tetes = { "bonnet", "echarpe" }, bottes = 2 },
	cerisiers = { tenues = { "veste", "robe", "chemise", "pull" }, tetes = { "echarpe", "chapeau" }, bottes = 5 },
	karst = { tenues = { "chemise", "robe", "pull", "salopette" }, tetes = { "chapeau" }, legers = true },
	landes = { tenues = { "pull", "veste", "robe", "salopette" }, tetes = { "echarpe", "bonnet" }, bottes = 2 },
	lavande = { tenues = { "chemise", "robe", "salopette", "veste" }, tetes = { "chapeau" }, bottes = 4, legers = true },
	oasis = { tenues = { "robe", "chemise", "veste" }, tetes = { "chapeau", "echarpe" }, legers = true },
	pastel = { tenues = { "robe", "pull", "salopette", "chemise" }, tetes = { "chapeau" }, legers = true },
	savane = { tenues = { "chemise", "robe", "pull" }, tetes = { "chapeau" }, legers = true },
}

-- Une allure parmi d'autres : silhouette, âge, coiffure et tenue ; `plus` impose certains choix.
local function silhouette(def, k, plus)
	local g = GARDE_ROBES[def.nom] or GARDE_ROBES[Mondes.paysage(def)] or GARDE_ROBES.ville
	k += string.byte(def.nom, 1) * 2 + #def.nom * 6 -- les mêmes gens n'habitent pas partout
	local deux = k % 2 == 0
	local tenue = g.tenues[k * 3 % #g.tenues + 1]
	if tenue == "robe" and not deux then
		tenue = "chemise"
	end
	local c = COULEURS[k * 5 % #COULEURS + 1]
	local p = {
		peau = PEAUX[k % #PEAUX + 1],
		haut = c,
		bas = PANTALONS[k * 2 % #PANTALONS + 1],
		cheveux = CHEVEUX[k * 3 % #CHEVEUX + 1],
		coiffure = if deux then ({ 2, 5, 7, 3, 8 })[k // 2 % 5 + 1] else ({ 1, 4, 10, 6, 1 })[k // 2 % 5 + 1],
		silhouette = if deux then 2 else 1,
		tenue = tenue,
		k = 0.96 + (k * 7 % 6) * 0.014,
		carrure = 0.95 + (k * 5 % 4) * 0.035,
		chemise = if tenue == "veste" or tenue == "salopette"
			then ({ { 236, 230, 216 }, { 204, 214, 224 }, { 226, 206, 170 } })[k % 3 + 1]
			else nil,
		manches = if g.legers and tenue ~= "veste" and k % 3 ~= 0 then "courtes" else nil,
		short = if g.legers and tenue ~= "robe" and tenue ~= "salopette" and k % 4 == 1 then 1 else nil,
		bottes = if g.bottes and k % g.bottes == 0 then 1 else nil,
		chaussures = ({ { 74, 52, 40 }, { 50, 46, 48 }, { 116, 78, 50 } })[k % 3 + 1],
		sac = if k % 7 == 3 then 1 else nil,
		yeux = ({ { 84, 58, 40 }, { 74, 104, 124 }, { 92, 104, 62 }, { 58, 40, 32 } })[k * 3 % 4 + 1],
		barbe = if not deux and k % 5 == 0 then 2 else nil,
		age = if k % 6 == 5 then 1 else nil,
		lunettes = if k % 6 == 5 or k % 9 == 4 then 1 else nil,
	}
	if k % 3 == 2 then
		local quoi = g.tetes[k % #g.tetes + 1]
		p[quoi] = if quoi == "chapeau" then { 206, 178, 116 } else COULEURS[k * 2 % #COULEURS + 1]
	end
	if p.chapeau then -- avec une barbe ou des lunettes en plus, trop de détails sur une seule tête
		p.lunettes, p.barbe = nil, nil
	end
	for cle, v in plus or {} do
		p[cle] = if v == false then nil else v
	end
	if p.tenue == "salopette" then -- pas de tablier par-dessus la bavette
		p.tablier = nil
	end
	return p
end

-- La personne numéro k de ce monde. Si quelqu'un a déjà cette allure, la suivante : pas de jumeaux,
-- même dans un monde que la fabrique vient de composer.
local prises = {}
local function personne(def, k, plus)
	local p, cle
	for autre = k, k + 40 do
		p = silhouette(def, autre, plus)
		cle = `{p.coiffure}/{p.tenue}/{table.concat(p.haut, "-")}/{table.concat(p.peau, "-")}/{p.enfant}`
		if not prises[cle] then
			break
		end
	end
	prises[cle] = true
	return p
end

-- Ce qui fait vivre le monde : habitants, feu de repos, classement, départs de course.
function vie(R, s, monde, game)
	local def = R.def
	local habitants, courses = dossier("Habitants", monde), dossier("Courses", monde)
	local couleurs = { s.accent, { 70, 112, 156 }, { 104, 132, 84 }, { 196, 152, 74 }, { 132, 92, 132 } }
	local evites = {}
	for k, l in def.lieux do
		local balise = monde.Balises["Balise_" .. l.cle]
		table.insert(evites, balise.PrimaryPart.CFrame.Position)
		local cap = D.capArrivee(R, l)
		if Mondes.Paroles.GENRES[l.genre] and (def.mode ~= "nuits" or l.cle == "depart") then
			local zone = if l.genre == "ville" then nil else monde.Lieux[l.cle]
			local o = if zone then placeLibre(R, l, cap, zone, 2.4, evites) else enVille(balise, 7)
			if o then
				B.dans(habitants)
				local c = couleurs[(k - 1) % #couleurs + 1]
				local m = B.personnage(
					"Habitant_" .. l.cle,
					o,
					personne(def, k, { haut = c, tablier = if k % 4 == 1 then { 222, 206, 176 } else nil })
				)
				B.dans(m)
				-- point d'exclamation au-dessus de la tête : on repère de loin qui peut parler
				B.piece({ 0.34, 1.1, 0.34 }, o * CFrame.new(0, 7.6, 0), { 255, 206, 96 }, "Neon", { solide = false })
				B.boule(0.22, o * CFrame.new(0, 6.7, 0), { 255, 206, 96 }, "Neon", { solide = false })
				B.souder(m)
			end
		end
	end
	-- feu où se reposer et tableau du classement, près du départ
	local d = R.lieux.depart
	local cap = D.capArrivee(R, d)
	if d.genre ~= "ville" then
		local zone = monde.Lieux.depart
		if not zone:FindFirstChild("Flamme", true) and not monde.Jeu:FindFirstChild("Feu") then
			local o = placeLibre(R, d, cap, zone, 7, evites)
			if o then
				B.dans(zone)
				B.feu(o, 0.9)
				for k = 0, 2 do
					B.banc(o * CFrame.Angles(0, k * 2.1, 0) * CFrame.new(0, 0, -6.4), s)
				end
			end
		end
	end
	local o = if d.genre == "ville"
		then enVille(monde.Balises.Balise_depart, -11)
		else placeLibre(R, d, cap, monde.Lieux.depart, 6, evites)
	if o then
		B.dans(monde)
		B.modele("Classement", function()
			-- ardoise dans un cadre de bois, dos en planches : jamais un grand carré noir sur la place
			local face = B.piece({ 6.2, 7, 0.3 }, o * CFrame.new(0, 5.6, 0), { 48, 62, 60 }, "Slate")
			B.tableau(face, "🏆 TOP 10", 10)
			B.piece({ 6.6, 7.4, 0.3 }, o * CFrame.new(0, 5.6, 0.3), B.nuance(s.bois, 1.15), "WoodPlanks")
			for _, y in { 1.9, 9.3 } do
				B.piece({ 7, 0.5, 0.8 }, o * CFrame.new(0, y, 0.05), B.nuance(s.bois, 0.9), "Wood")
			end
			for _, x in { -3.4, 3.4 } do
				B.piece({ 0.6, 10.4, 0.8 }, o * CFrame.new(x, 5, 0.05), s.bois, "Wood")
			end
			for _, z in { -1, 1 } do -- petit toit à deux pentes
				B.piece(
					{ 8.4, 0.3, 1.5 },
					o * CFrame.new(0, 10.4, z * 0.6) * CFrame.Angles(z * 0.6, 0, 0),
					s.toit,
					s.toitM or "Slate"
				)
			end
			return face
		end)
	end
	-- décor de saison (sorti par le serveur selon la date), et moulin près du village
	local fete = if d.genre == "ville"
		then enVille(monde.Balises.Balise_depart, 22)
		else placeLibre(R, d, cap, monde.Lieux.depart, 8, evites)
	if fete then
		V.saisons(game, fete, s)
	end
	if def.moulin then
		local m = placeLibre(R, d, cap, monde.Lieux.depart, 9, evites)
		if m then
			local dehors = dossier("Moulin", monde)
			B.dans(dehors)
			V.moulin(m, s, B.tournants)
		end
	end
	-- arches de départ des courses
	B.dans(courses)
	for _, c in Mondes.Parcours.courses(R) do
		local p = c.portes[1]
		local q = CFrame.new(p.x, p.y, p.z) * CFrame.Angles(0, p.cap, 0)
		B.modele("Course" .. c.k, function()
			local large = (def.largeurChemin or 7) + 5
			local plan = { g = "banderole", large = large, bois = s.bois, couleur = s.accent, pierre = s.pierre }
			local banderole = B.objet("Depart", q, plan, function()
				for _, x in { -large, large } do
					B.piece({ 1.2, 14, 1.2 }, q * CFrame.new(x, 6, 0), s.bois, "Wood")
					B.piece({ 2, 1, 2 }, q * CFrame.new(x, 0.4, 0), s.pierre, s.pierreM)
				end
				local toile = B.piece(
					{ large * 2, 2.6, 0.3 },
					q * CFrame.new(0, 11.6, 0),
					s.accent,
					"Carpet",
					{ solide = false }
				)
				for k = 0, 11 do -- damier d'arrivée
					B.piece(
						{ large / 6, 0.7, 0.34 },
						q * CFrame.new(-large + (k + 0.5) * large / 6, 9.9 + 0.7 * (k % 2), 0),
						if k % 2 == 0 then { 240, 240, 240 } else { 30, 30, 34 },
						"Carpet",
						{ solide = false }
					)
				end
				return toile
			end)
			-- borne basse : c'est elle que le joueur touche
			local pied = q * CFrame.new(large - 2.4, 0, 2)
			local cloche = { g = "cloche", bois = s.bois, couleur = s.accent, pierre = s.pierre }
			B.objet("Cloche", pied, cloche, function()
				return B.piece({ 1.6, 3.4, 1.6 }, pied * CFrame.new(0, 1.7, 0), s.bois, "Wood", { solide = false })
			end)
			-- ce que le joueur touche : une pièce invisible autour de la cloche, toujours présente
			local borne = B.piece(
				{ 1.7, 3.6, 1.7 },
				pied * CFrame.new(0, 1.8, 0),
				s.accent,
				"SmoothPlastic",
				{ transparence = 1 }
			)
			banderole.Name = "Toile"
			return borne
		end)
	end
	return evites
end

-- Panneaux aux sorties des lieux : « où mène ce sentier ? » Rend { cf, but, metres }.
function D.panneaux(R)
	local r = {}
	for n, chemin in R.def.chemins or {} do
		local points = R.chemins[n]
		-- un sentier passe par des lieux et par de simples points : on ne garde que les lieux
		local suite = {}
		for _, p in ipairs(chemin) do
			if type(p) == "string" then
				table.insert(suite, R.lieux[p])
			end
		end
		for k, l in suite do
			for _, pas in { -1, 1 } do
				local but = suite[k + pas]
				if but and l.genre ~= "ville" then
					-- premier point du sentier hors du lieu, en allant vers le but
					local proche, mieux = nil, math.huge
					for i, p in ipairs(points) do
						local d = (p.x - l.x) ^ 2 + (p.z - l.z) ^ 2
						if d < mieux then
							proche, mieux = i, d
						end
					end
					local i = proche
					while points[i] and (points[i].x - l.x) ^ 2 + (points[i].z - l.z) ^ 2 < (l.r + 6) ^ 2 do
						i += pas
					end
					local p, avant = points[i], points[i and i - pas]
					if p and avant and not p.pont then
						local vers = Vector3.new(p.x - avant.x, 0, p.z - avant.z)
						if vers.Magnitude > 0.5 then
							-- lu en sortant du lieu : la face avant regarde vers le lieu
							local o = CFrame.lookAt(Vector3.new(p.x, 0, p.z), Vector3.new(p.x, 0, p.z) - vers)
								* CFrame.new((points.largeur or 7) + 3, 0, 0)
							if R.pente(o.X, o.Z) < 0.8 then
								table.insert(r, {
									cf = CFrame.new(o.X, R.hauteur(o.X, o.Z), o.Z) * o.Rotation,
									but = but,
									metres = math.floor(math.sqrt((but.x - l.x) ^ 2 + (but.z - l.z) ^ 2) / 10) * 10,
								})
							end
						end
					end
				end
			end
		end
	end
	return r
end

-- Cherche les plus belles chutes près des sentiers : grande dénivelée, courte distance.
function D.chutes(R)
	local trouvees = {}
	local def = R.def
	for _, chemin in R.chemins do
		for i = 1, #chemin, 4 do
			local p = chemin[i]
			for k = 0, 11 do
				for _, d in { 70, 120, 180 } do
					local a = k * math.pi / 6
					local x, z = p.x + math.cos(a) * d, p.z + math.sin(a) * d
					local h = R.hauteur(x, z)
					if h > p.y + 28 and math.abs(x) < R.demi - 120 and math.abs(z) < R.demi - 120 then
						-- descend la plus grande pente, comme l'eau
						local points = { { x = x, y = h, z = z } }
						local fini, sec = false, false
						for _ = 1, 60 do
							local q = points[#points]
							local gx = R.hauteur(q.x + 4, q.z) - R.hauteur(q.x - 4, q.z)
							local gz = R.hauteur(q.x, q.z + 4) - R.hauteur(q.x, q.z - 4)
							local g = math.sqrt(gx * gx + gz * gz)
							if g < 1.4 then -- replat : fin de la chute
								fini = true
								break
							end
							local nx, nz = q.x - gx / g * 7, q.z - gz / g * 7
							if R.degagement(nx, nz) < 14 then
								sec = true -- couperait un sentier ou un lieu
								break
							end
							local y = R.hauteur(nx, nz)
							local eau = R.niveauEau(nx, nz)
							if eau and y < eau then
								table.insert(points, { x = nx, y = eau, z = nz })
								fini = true
								break
							end
							table.insert(points, { x = nx, y = y, z = nz })
						end
						local chute = h - points[#points].y
						if fini and not sec and #points >= 5 and chute > 26 then
							table.insert(trouvees, { points = points, note = chute / #points + chute * 0.06 })
						end
					end
				end
			end
		end
	end
	table.sort(trouvees, function(a, b)
		return if a.note == b.note then a.points[1].x < b.points[1].x else a.note > b.note
	end)
	local gardees = {}
	for _, c in trouvees do
		local libre = #gardees < (def.cascades or 4)
		for _, g in gardees do
			libre = libre and (g.points[1].x - c.points[1].x) ^ 2 + (g.points[1].z - c.points[1].z) ^ 2 > 420 ^ 2
		end
		if libre then
			table.insert(gardees, c)
		end
	end
	return gardees
end

-- Bâtit tout ce qui n'est pas du Terrain. Renvoie le dossier Workspace.Monde.
function D.batir(game, R)
	local def = R.def
	local s = def.style
	B.graine(def.graine * 7 + 5)
	-- ce qui pousse sur les pierres du monde, d'après sa nature
	local nature = def.nature or {}
	B.lichen, B.mousse = nature.roche and nature.roche.lichen, nil
	for _, f in nature.flore or {} do
		if f[1] == "mousse" then
			B.mousse = f[3] and f[3].couleur or { 96, 110, 58 }
		end
	end
	B.nombre = 0
	table.clear(prises)
	local monde = dossier("Monde", game:GetService("Workspace"))
	local lieux, balises = dossier("Lieux", monde), dossier("Balises", monde)
	dossier("Jeu", monde)
	B.tournants = dossier("Tournants", monde) -- modèles que chaque écran fait tourner
	for _, l in def.lieux do
		local d = dossier(l.cle, lieux)
		local cap = D.capArrivee(R, l)
		B.dans(d)
		local construire = GENRES[l.genre]
		assert(construire, `genre de lieu inconnu : {l.genre}`)
		construire(CFrame.new(l.x, l.y, l.z) * CFrame.Angles(0, cap, 0), s, l, monde, def, R)
		B.dans(balises)
		poserBalise(R, l, cap, s)
	end
	ponts(R, s, monde)
	V.grottes(R, s, monde)
	V.tyroliennes(R, s, monde)
	V.pierres(R, s, monde)
	V.amarres(R, s, monde)
	V.reperes(R, monde)
	local evites = vie(R, s, monde, game)
	B.dans(dossier("Panneaux", monde))
	for _, p in D.panneaux(R) do
		B.direction(p.cf, { { `{p.but.nom} · {p.metres} m`, `{p.but.nomEn} · {p.metres} m`, 1 } }, s)
	end
	if def.mode == "exploration" and def.cascades ~= 0 then
		B.dans(dossier("Cascades", monde))
		for _, c in D.chutes(R) do
			B.cascade(c.points, 9)
		end
	end

	-- arbres vus de près (les autres sont du Terrain)
	local arbres = dossier("Arbres", monde)
	local especes = def.especes or {}
	for _, a in R.arbres(-R.demi, -R.demi, R.demi, R.demi) do
		local e = especes[a.espece]
		if a.proche or (e.port == "pieces" and R.degagement(a.x, a.z) < 260) then
			local m = Instance.new("Model")
			m.Name = a.espece
			B.dans(m)
			B.arbre(a, e, def.couleurs)
			if #m:GetChildren() > 0 then
				m.PrimaryPart = m:FindFirstChildWhichIsA("BasePart")
				m.Parent = arbres
			end
		end
	end
	-- rochers et panneaux le long des sentiers
	B.dans(dossier("Bords", monde))
	for _, points in R.chemins do
		for i = 4, #points - 3, 5 do
			local p, q = points[i], points[i + 1]
			if not p.pont and B.hasard() < 0.75 then
				local cote = if B.hasard() < 0.5 then -1 else 1
				local o = CFrame.lookAt(Vector3.new(p.x, 0, p.z), Vector3.new(q.x, 0, q.z))
					* CFrame.new(cote * (points.largeur + B.hasard(4, 11)), 0, 0)
				local h = R.hauteur(o.X, o.Z)
				if
					R.degagement(o.X, o.Z) > 2
					and (not def.mer or h > def.mer + 1)
					and D.horsFuite(R, o.X, o.Z) > 12
				then
					local _, _, _, _, sol = R.surface(o.X, o.Z)
					local vert = nature.herbe and (sol == "Grass" or sol == "LeafyGrass")
					B.rocher(
						CFrame.new(o.X, h, o.Z),
						B.hasard(1.6, 4.4),
						(def.couleurs.Rock or s.pierre),
						"Slate",
						if vert then nature.herbe.couleurs[1] else nil
					)
				end
			end
		end
	end
	Places.garnir(R, s, monde, evites)
	monde:SetAttribute("Emprises", table.concat(B.emprises, ";"))
	local passages = {}
	for k, p in R.passages() do
		passages[k] = string.format("%.0f,%.0f,%.0f,%.0f,%.1f", table.unpack(p))
	end
	monde:SetAttribute("Passages", table.concat(passages, ";"))
	return monde
end

-- Trois espèces par paysage : commune, peu commune, très rare (`rare` 0, 1, 2).
local FAUNE = {
	fjord = {
		{
			nom = "cerf",
			fr = "Cerf élaphe",
			en = "Red deer",
			couleur = { 122, 88, 62 },
			bois = 2.6,
			haut = 4,
			sabots = 1,
			cou = 0.5,
		},
		{
			nom = "macareux",
			fr = "Macareux moine",
			en = "Atlantic puffin",
			rare = 1,
			oiseau = {
				haut = 1.3,
				corps = 0.9,
				cou = 0.25,
				grosseTete = 1.3,
				crochu = 0.25,
				longBec = 0.5,
				couleur = { 34, 34, 40 },
				ventre = { 240, 240, 240 },
				tete = { 236, 236, 236 },
				bec = { 236, 112, 48 },
				pattes = { 236, 128, 60 },
			},
		},
		{
			nom = "renard_polaire",
			fr = "Renard polaire",
			en = "Arctic fox",
			face = 0.62,
			rondes = 1,
			touffue = 1,
			leve = -0.4,
			oreilles = 0.26,
			fin = 0.13,
			museau = 0.3,
			nez = { 40, 38, 42 },
			pattes = { 224, 226, 232 },
			rare = 2,
			couleur = { 236, 238, 244 },
			haut = 1.6,
			queue = 1.7,
			tete = 0.42,
			cou = 0.25,
		},
	},
	canyon = {
		{
			nom = "antilope",
			fr = "Antilope",
			en = "Pronghorn",
			couleur = { 186, 138, 92 },
			ventre = { 240, 232, 214 },
			cornes = 1,
			haut = 3.4,
			sabots = 1,
			cou = 0.48,
		},
		{
			nom = "geocoucou",
			fr = "Grand géocoucou",
			en = "Roadrunner",
			rare = 1,
			oiseau = {
				haut = 1.6,
				corps = 0.8,
				cou = 0.6,
				longBec = 0.7,
				couleur = { 128, 104, 80 },
				ventre = { 220, 204, 176 },
				queue = { 70, 58, 50 },
				bec = { 70, 62, 58 },
				pattes = { 120, 110, 100 },
			},
		},
		{
			nom = "coyote",
			fr = "Coyote",
			en = "Coyote",
			face = 0.7,
			touffue = 1,
			leve = -0.6,
			oreilles = 0.5,
			fin = 0.13,
			museau = 0.3,
			ventre = { 226, 208, 182 },
			bout = { 48, 40, 36 },
			rare = 2,
			couleur = { 160, 130, 98 },
			haut = 2.2,
			queue = 1.6,
			tete = 0.4,
			cou = 0.28,
		},
	},
	jungle = {
		{
			nom = "tapir",
			fr = "Tapir",
			en = "Tapir",
			face = 0.95,
			museau = 0.62,
			fin = 0.3,
			epais = 1.45,
			cou = 0.35,
			rondes = 1,
			grosses = 1.25,
			oreilles = 0.2,
			ventre = { 150, 142, 138 },
			couleur = { 72, 66, 66 },
			haut = 2.4,
			large = 0.52,
		},
		{
			nom = "flamant",
			fr = "Flamant rose",
			en = "Flamingo",
			rare = 1,
			oiseau = {
				haut = 3.4,
				corps = 1,
				cou = 2.2,
				longBec = 0.7,
				crochu = 0.5,
				couleur = { 246, 150, 160 },
				aile = { 236, 112, 132 },
				bec = { 40, 36, 38 },
				pattes = { 240, 130, 146 },
			},
		},
		{
			nom = "jaguar",
			fr = "Jaguar",
			en = "Jaguar",
			face = 0.4,
			felin = 1,
			rondes = 1,
			taches = { 44, 30, 24 },
			ventre = { 246, 232, 204 },
			griffes = 1,
			fin = 0.22,
			museau = 0.22,
			epais = 1.35,
			grosses = 1.2,
			oreilles = 0.2,
			iris = { 226, 190, 70 },
			leve = -0.5,
			rare = 2,
			couleur = { 206, 148, 70 },
			haut = 2.3,
			queue = 2.4,
			tete = 0.42,
			cou = 0.2,
			large = 0.46,
			long = 1.35,
		},
	},
	automne = {
		{
			nom = "biche",
			fr = "Biche sika",
			en = "Sika deer",
			taches = { 236, 214, 184 },
			ventre = { 238, 222, 200 },
			sabots = 1,
			cou = 0.5,
			couleur = { 164, 108, 68 },
			haut = 3.4,
		},
		{
			nom = "tanuki",
			fr = "Tanuki",
			en = "Raccoon dog",
			face = 0.5,
			rondes = 1,
			masqueClair = 1,
			touffue = 1,
			leve = -0.3,
			oreilles = 0.2,
			fin = 0.13,
			museau = 0.3,
			epais = 1.4,
			pattes = { 42, 34, 32 },
			nez = { 30, 26, 26 },
			rare = 1,
			couleur = { 112, 92, 74 },
			haut = 1.5,
			queue = 1.2,
			tete = 0.46,
			cou = 0.2,
			large = 0.6,
		},
		{
			nom = "grue",
			fr = "Grue du Japon",
			en = "Red-crowned crane",
			rare = 2,
			oiseau = {
				haut = 3.2,
				corps = 1.1,
				cou = 2,
				colCou = { 40, 38, 42 },
				longBec = 1,
				couleur = { 244, 244, 242 },
				queue = { 30, 30, 34 },
				tete = { 206, 50, 44 },
				bec = { 128, 122, 100 },
				pattes = { 60, 58, 60 },
			},
		},
	},
	volcan = {
		{
			nom = "mouton",
			fr = "Mouton islandais",
			en = "Icelandic sheep",
			face = 0.75,
			laine = 1,
			epais = 1.5,
			oreilles = 0.3,
			pattes = { 60, 52, 50 },
			sabots = 1,
			cornes = 0.5,
			couleur = { 226, 220, 206 },
			haut = 2.2,
			large = 0.56,
		},
		{
			nom = "poney",
			fr = "Poney sauvage",
			en = "Wild pony",
			criniere = { 226, 200, 150 },
			sabots = 1,
			epais = 1.15,
			rare = 1,
			couleur = { 150, 96, 56 },
			haut = 3.3,
			queue = 2.4,
			cou = 0.5,
		},
		{
			nom = "harfang",
			fr = "Harfang des neiges",
			en = "Snowy owl",
			rare = 2,
			oiseau = {
				haut = 1.3,
				corps = 1.1,
				cou = 0.1,
				grosseTete = 1.7,
				chouette = 1,
				crochu = 0.5,
				iris = { 250, 206, 60 },
				longBec = 0.3,
				couleur = { 246, 246, 250 },
				bec = { 50, 48, 50 },
				pattes = { 240, 240, 240 },
			},
		},
	},
}

local FLEURS_JARDIN = { { 222, 74, 80 }, { 244, 190, 74 }, { 216, 116, 186 }, { 246, 242, 238 }, { 142, 110, 206 } }

-- Ajouts à une maison de la ville, dessinés dans le repère de la maison (porte vers -Z).
function D.ajoutsMaison(s)
	local o = CFrame.new(0, 0, 0)
	local function objet(q, plan, f) -- belle version de tout l'ajout (moteur/Objets)
		return function()
			B.objet("Ajout", q, plan, f)
		end
	end
	local function ajout(cle, f)
		B.souder(B.modele("decor_" .. cle, function()
			local base = B.piece({ 1, 0.2, 1 }, o, { 120, 120, 120 }, "Ground", { transparence = 1 })
			f()
			return base
		end))
	end
	ajout("fleurs", function()
		for _, x in { -11, 11 } do
			B.objet("Massif", o * CFrame.new(x, 0, -15.4), { g = "parterre", pierre = s.pierre }, function()
				B.piece({ 9, 0.9, 2.6 }, o * CFrame.new(x, 0.5, -15.4), s.pierre, s.pierreM)
				B.piece({ 8.4, 0.3, 2 }, o * CFrame.new(x, 1, -15.4), { 88, 66, 48 }, "Ground")
				for n = 0, 13 do
					local q = o * CFrame.new(x - 3.8 + n * 0.58, 1.1, -15.4 + ((n * 7) % 5 - 2) * 0.35)
					B.colonne(0.06, 0.9, q, { 84, 130, 62 }, "Grass")
					B.boule(0.34, q * CFrame.new(0, 1, 0), FLEURS_JARDIN[n % 5 + 1], "Carpet")
				end
			end)
		end
	end)
	ajout("allee", function()
		for k = 0, 3 do
			for _, x in { -4.6, 4.6 } do
				local q = o * CFrame.new(x, 0, -18.5 - k * 3.6)
				B.colonne(0.16, 2.6, q, { 62, 58, 56 }, "Metal")
				local l = B.piece(
					{ 0.9, 1.1, 0.9 },
					q * CFrame.new(0, 3, 0),
					{ 255, 206, 128 },
					"Neon",
					{ nom = "Lampe" }
				)
				if k % 2 == 0 then
					B.lumiere(l, { 255, 206, 128 }, 13, 1)
				end
				B.piece({ 1.2, 0.2, 1.2 }, q * CFrame.new(0, 3.65, 0), { 62, 58, 56 }, "Metal")
			end
		end
	end)
	ajout("barbecue", function()
		local q = o * CFrame.new(6, 0, 21)
		B.piece({ 11, 0.2, 9 }, q * CFrame.new(2, 0.25, 0), { 186, 150, 112 }, "WoodPlanks")
		B.piece({ 3.2, 2.6, 1.8 }, q * CFrame.new(-1.6, 1.6, 2.6), { 58, 58, 62 }, "Metal")
		B.piece({ 2.8, 0.2, 1.4 }, q * CFrame.new(-1.6, 3, 2.6), { 255, 116, 48 }, "Neon")
		for n = 0, 3 do
			B.colonne(0.28, 0.2, q * CFrame.new(-2.6 + n * 0.66, 3.1, 2.5), { 128, 70, 44 }, "Wood")
		end
		B.colonne(2, 0.25, q * CFrame.new(4, 2.4, -0.4), { 236, 230, 218 }, "WoodPlanks")
		B.colonne(0.16, 8, q * CFrame.new(4, 0.2, -0.4), { 230, 226, 218 }, "Metal")
		for n = 0, 7 do -- parasol
			local a = q * CFrame.new(4, 7.6, -0.4) * CFrame.Angles(0, n * math.pi / 4, 0)
			B.piece(
				{ 3, 0.15, 3.9 },
				a * CFrame.new(0, -0.5, -1.8) * CFrame.Angles(-0.3, 0, 0),
				if n % 2 == 0 then s.accent else { 246, 242, 232 },
				"Carpet"
			)
		end
		for n = 0, 3 do
			local a = q * CFrame.new(4, 0, -0.4) * CFrame.Angles(0, n * math.pi / 2 + 0.6, 0) * CFrame.new(0, 0, -3)
			B.colonne(0.8, 1.6, a, s.bois, "Wood")
		end
	end)
	ajout(
		"trampoline",
		objet(o * CFrame.new(21, 0, -2), { g = "trampoline" }, function()
			local q = o * CFrame.new(21, 0, -2)
			B.colonne(4.3, 0.3, q * CFrame.new(0, 1.5, 0), { 60, 120, 190 }, "Carpet")
			B.colonne(3.6, 0.36, q * CFrame.new(0, 1.5, 0), { 34, 36, 42 }, "Carpet")
			for n = 0, 5 do
				B.colonne(
					0.16,
					1.7,
					q * CFrame.Angles(0, n * math.pi / 3, 0) * CFrame.new(0, 0, -4),
					{ 190, 194, 200 },
					"Metal"
				)
			end
		end)
	)
	ajout(
		"balancoire",
		objet(o * CFrame.new(21, 0, 13), { g = "balancoire", couleur = s.accent }, function()
			local q = o * CFrame.new(21, 0, 13)
			for _, z in { -4.4, 4.4 } do
				for _, x in { -1, 1 } do
					B.barre(
						(q * CFrame.new(x * 2, 0, z)).Position,
						(q * CFrame.new(0, 8, z)).Position,
						0.4,
						s.accent,
						"Metal"
					)
				end
			end
			B.barre(
				(q * CFrame.new(0, 8, -4.6)).Position,
				(q * CFrame.new(0, 8, 4.6)).Position,
				0.45,
				s.accent,
				"Metal"
			)
			for _, z in { -2, 2 } do
				B.piece({ 0.9, 0.2, 2 }, q * CFrame.new(0, 2, z), { 146, 106, 70 }, "WoodPlanks")
				for _, d in { -0.9, 0.9 } do
					B.piece({ 0.08, 6, 0.08 }, q * CFrame.new(0, 5, z + d), { 80, 80, 84 }, "Metal")
				end
			end
		end)
	)
	ajout(
		"toboggan",
		objet(o * CFrame.new(-24, 0, 27), { g = "toboggan" }, function()
			local q = o * CFrame.new(-24, 0, 27) -- glisse vers la piscine, en +X
			for k = 0, 5 do
				B.piece(
					{ 2.6, 0.4, 2.6 },
					q * CFrame.new(0.6 + k * 1.05, 6.6 - k * 1.15, 0) * CFrame.Angles(0, 0, -0.82),
					{ 250, 190, 60 },
					"SmoothPlastic"
				)
			end
			for _, z in { -1.3, 1.3 } do
				B.barre(
					(q * CFrame.new(0.2, 7.6, z)).Position,
					(q * CFrame.new(6.4, 1.2, z)).Position,
					0.35,
					{ 226, 90, 70 },
					"SmoothPlastic"
				)
			end
			for k = 0, 5 do
				B.piece(
					{ 0.4, 0.25, 2.2 },
					q * CFrame.new(-1.4 + k * 0.12, 0.9 + k * 1.1, 0),
					{ 200, 204, 210 },
					"Metal"
				)
			end
		end)
	)
	ajout("kiosque", function()
		local q = o * CFrame.new(-23.5, 0, 0)
		B.colonne(4.4, 0.6, q, { 226, 220, 206 }, "WoodPlanks")
		for n = 0, 5 do
			local a = q * CFrame.Angles(0, n * math.pi / 3, 0)
			B.colonne(0.24, 7, a * CFrame.new(0, 0.6, -3.9), { 244, 240, 232 }, "Wood")
			B.piece({ 4.6, 0.3, 4.8 }, a * CFrame.new(0, 8.5, -2.3) * CFrame.Angles(-0.42, 0, 0), s.toit, s.toitM)
			if n ~= 4 then
				B.piece(
					{ 3.8, 0.25, 0.25 },
					a * CFrame.Angles(0, math.pi / 6, 0) * CFrame.new(0, 2.7, -3.4),
					{ 244, 240, 232 },
					"Wood"
				)
			end
		end
		B.lumiere(B.boule(0.5, q * CFrame.new(0, 7.4, 0), s.lumiere, "Neon", { nom = "Lampe" }), s.lumiere, 16, 1)
	end)
	ajout(
		"fontaine",
		objet(o * CFrame.new(14, 0, -23), { g = "fontaine" }, function()
			local q, dor = o * CFrame.new(14, 0, -23), { 236, 190, 82 }
			B.colonne(3.6, 1.2, q, { 226, 220, 206 }, "Marble")
			B.colonne(3.1, 0.3, q * CFrame.new(0, 1, 0), { 96, 186, 206 }, "Glass", { transparence = 0.2 })
			B.colonne(0.5, 3.6, q, dor, "Metal", { reflet = 0.25 })
			B.colonne(1.7, 0.3, q * CFrame.new(0, 3.4, 0), dor, "Metal", { reflet = 0.25 })
			B.colonne(0.3, 1.6, q * CFrame.new(0, 3.6, 0), dor, "Metal", { reflet = 0.25 })
			B.boule(0.7, q * CFrame.new(0, 5.6, 0), dor, "Metal", { reflet = 0.35 })
			for n = 0, 5 do
				B.piece(
					{ 0.12, 2.4, 0.12 },
					q * CFrame.Angles(0, n * math.pi / 3, 0) * CFrame.new(0, 2.3, -1.8),
					{ 190, 230, 240 },
					"Glass",
					{ transparence = 0.4 }
				)
			end
		end)
	)
end

-- Modèles rangés pour le serveur et les joueurs : monture, planeur, animaux.
-- Chapeaux (repère : centre de la tête) et capes (repère : centre du buste).
function D.tenues(o)
	local OR = { 250, 204, 84 }
	local function chapeau(cle, f)
		local m = B.modele("chapeau_" .. cle, f)
		B.souder(B.habiller(m, o, { g = "chapeau", sorte = if cle == "haut_de_forme" then "haut" else cle }), false)
	end
	chapeau("paille", function()
		local p = B.colonne(1.15, 0.1, o * CFrame.new(0, 0.42, 0), { 226, 194, 120 }, "Carpet")
		B.colonne(0.66, 0.5, o * CFrame.new(0, 0.5, 0), { 232, 202, 132 }, "Carpet")
		B.colonne(0.69, 0.16, o * CFrame.new(0, 0.52, 0), { 176, 62, 52 }, "Carpet")
		return p
	end)
	chapeau("bonnet", function()
		local p = B.colonne(0.72, 0.36, o * CFrame.new(0, 0.26, 0), { 238, 238, 240 }, "Carpet")
		B.boule(0.68, o * CFrame.new(0, 0.52, 0), { 196, 58, 62 }, "Carpet")
		B.boule(0.26, o * CFrame.new(0, 1.28, 0), { 244, 244, 246 }, "Carpet")
		return p
	end)
	chapeau("haut_de_forme", function()
		local p = B.colonne(1, 0.1, o * CFrame.new(0, 0.46, 0), { 30, 30, 36 }, "Carpet")
		B.colonne(0.64, 1.1, o * CFrame.new(0, 0.52, 0), { 34, 34, 40 }, "Carpet")
		B.colonne(0.67, 0.2, o * CFrame.new(0, 0.56, 0), { 150, 40, 60 }, "Carpet")
		return p
	end)
	chapeau("casque", function()
		local p = B.boule(0.76, o * CFrame.new(0, 0.3, 0), { 128, 132, 140 }, "Metal")
		B.colonne(0.79, 0.18, o * CFrame.new(0, 0.2, 0), { 176, 138, 70 }, "Metal")
		for _, x in { -1, 1 } do
			local a, b, c = Vector3.new(x * 0.66, 0.45, 0), Vector3.new(x * 1.2, 0.62, 0), Vector3.new(x * 1.4, 1.2, 0)
			B.barre(a, b, 0.3, { 236, 226, 200 }, "SmoothPlastic")
			B.barre(b, c, 0.2, { 240, 232, 212 }, "SmoothPlastic")
		end
		return p
	end)
	chapeau("fleurs", function()
		local p = B.colonne(0.7, 0.12, o * CFrame.new(0, 0.36, 0), { 86, 132, 70 }, "Grass")
		for k = 0, 8 do
			local c = ({ { 246, 150, 180 }, { 255, 224, 120 }, { 250, 250, 252 } })[k % 3 + 1]
			local q = o * CFrame.Angles(0, k * 0.698, 0) * CFrame.new(0, 0.46, -0.7)
			B.boule(0.17, q, c, "Carpet")
			B.boule(0.07, q * CFrame.new(0, 0.05, -0.13), { 255, 206, 96 }, "SmoothPlastic")
		end
		return p
	end)
	chapeau("couronne", function()
		local p = B.colonne(0.68, 0.32, o * CFrame.new(0, 0.42, 0), OR, "Metal", { reflet = 0.2 })
		for k = 0, 7 do
			local q = o * CFrame.Angles(0, k * math.pi / 4, 0) * CFrame.new(0, 0.86, -0.62)
			B.piece({ 0.2, 0.34, 0.1 }, q, OR, "Metal", { reflet = 0.2 })
			B.boule(0.09, q * CFrame.new(0, 0.22, 0), if k % 2 == 0 then { 220, 50, 70 } else { 70, 130, 230 }, "Glass")
		end
		return p
	end)
	for cle, c in
		{
			rouge = { 176, 40, 44 },
			foret = { 58, 98, 62 },
			ocean = { 44, 98, 160 },
			royale = { 104, 52, 150 },
			etoilee = { 24, 30, 70 },
		}
	do
		local cape = B.modele("cape_" .. cle, function()
			local haut = B.piece({ 2, 0.24, 0.5 }, o * CFrame.new(0, 0.78, 0.42), OR, "Metal")
			for k = 0, 3 do -- quatre bandes de plus en plus évasées
				B.piece(
					{ 1.9 + k * 0.22, 0.96, 0.1 },
					o * CFrame.new(0, 0.3 - k * 0.88, 0.62 + k * 0.17) * CFrame.Angles(-0.19, 0, 0),
					B.nuance(c, 1 - k * 0.05),
					"Carpet"
				)
				for n = 1, if cle == "etoilee" then 3 else 0 do -- étoiles dorées sur la nuit
					B.piece(
						{ 0.13, 0.13, 0.06 },
						o
							* CFrame.new(
								(n - 2) * 0.58 + (k % 2) * 0.24 - 0.1,
								0.3 - k * 0.88 + n * 0.16 - 0.3,
								0.69 + k * 0.17
							)
							* CFrame.Angles(-0.19, 0, math.pi / 4),
						OR,
						"Neon"
					)
				end
			end
			return haut
		end)
		local plan = { g = "cape", couleur = c, etoiles = if cle == "etoilee" then 1 else nil }
		B.souder(B.habiller(cape, o, plan), false)
	end
end

function D.modeles(game, def)
	local reserve = dossier("Modeles", game:GetService("ServerStorage"))
	local prets = dossier("Montures", game:GetService("ServerStorage"))
	V.lointain(game, def)
	local animaux = dossier("Animaux", game:GetService("ReplicatedStorage"))
	reserve:SetAttribute(
		"Aide",
		"Déposer ici un modèle d'arbre nommé comme l'espèce : il remplace les arbres du jeu."
	)
	local o = CFrame.new(0, 0, 0)
	B.dans(prets)
	if def.monture == "voiture" then
		for k, c in { { 206, 62, 52 }, { 66, 120, 176 }, { 236, 190, 70 }, { 40, 42, 48 } } do
			local v = B.voiture(o, c)
			v.Name = "voiture" .. k
			B.souder(v, false)
		end
	elseif def.monture == "dino" then
		for k, r in def.jeu.rangs do -- un par espèce, sellé
			local e = 0.62 + k * 0.03
			local motif = (k - 1) % 3 + 1
			local creature = r.creature or def.jeu.creature
			local place = K.place(creature)
			local m = K.batir(creature, o, e, r.couleur, r.tache, prets, { motif = motif, selle = place })
			m.Name = "selle" .. k
			m:SetAttribute("Assise", place[1] * e - 1.7) -- le cavalier s'assoit sur la selle, pas dedans
			m:SetAttribute("Recul", place[2] * e)
			B.dans(prets)
			B.souder(m, false)
		end
	elseif def.monture then
		local m = K.cheval(o, def.robe, def.style.accent, prets)
		m.Name = "cheval"
		B.souder(m, false)
	end
	-- compagnons, animés chez chaque joueur (voir Systemes/Compagnons)
	local petits = dossier("Compagnons", game:GetService("ReplicatedStorage"))
	for nom, c in
		{
			lapin = {
				face = 0.42,
				haut = 1.1,
				genre = "lapin",
				couleur = { 206, 178, 146 },
				queue = 0.3,
				oreilles = 1,
				fin = 0.2,
				touffue = 1,
				leve = 0.2,
			},
			chat = {
				face = 0.4,
				haut = 1.2,
				couleur = { 74, 70, 76 },
				queue = 1.3,
				oreilles = 0.24,
				fin = 0.2,
				museau = 0.2,
				iris = { 170, 214, 90 },
				leve = 0.5,
				felin = 1,
			},
			renard = {
				face = 0.65,
				haut = 1.4,
				couleur = { 214, 112, 46 },
				ventre = { 246, 236, 222 },
				queue = 2.3,
				oreilles = 0.36,
				fin = 0.12,
				museau = 0.3,
				touffue = 1,
				bout = { 248, 244, 236 },
				leve = -0.35,
				pattes = { 50, 36, 32 },
				masqueClair = 1,
			},
			loup = {
				face = 0.7,
				haut = 2.1,
				couleur = { 132, 138, 150 },
				ventre = { 214, 216, 220 },
				queue = 2.4,
				oreilles = 0.5,
				fin = 0.15,
				museau = 0.3,
				touffue = 1,
				leve = -0.6,
				epais = 1.3,
				griffes = 1,
				iris = { 236, 190, 80 },
			},
		}
	do
		local m = B.quadrupede(o, {
			long = c.haut * 1.12,
			haut = c.haut,
			large = c.haut * 0.56,
			cou = c.haut * 0.26,
			tete = c.haut * 0.62, -- grosse tête, grands yeux : un petit compagnon
			mignon = 1,
			queue = c.queue,
			couleur = c.couleur,
			ventre = c.ventre,
			oreilles = c.oreilles,
			pattes = c.pattes,
			touffue = c.touffue,
			bout = c.bout,
			leve = c.leve,
			fin = c.fin,
			face = c.face,
			museau = c.museau,
			epais = c.epais,
			griffes = c.griffes,
			iris = c.iris,
			genre = c.genre,
			felin = c.felin,
			masqueClair = c.masqueClair,
		}, petits)
		m.Name = nom
		B.dans(m)
		for _, x in { -1, 1 } do -- oreilles
			local tete = CFrame.new(x * c.haut * 0.14, c.haut * 1.42 + c.oreilles * 0.3, -c.haut * 0.8)
			B.piece(
				{ 0.16, c.oreilles, 0.22 },
				o * tete,
				B.nuance(c.couleur, 0.85),
				"Carpet",
				{ solide = false, attributs = { Chair = true } }
			)
		end
		B.souder(m)
	end
	B.dans(petits)
	for nom, c in
		{
			hibou = {
				corps = { 142, 104, 72 },
				ventre = { 222, 190, 146 },
				aile = { 110, 78, 54 },
				bec = { 240, 180, 70 },
				taille = 0.9,
			},
			dragonnet = { corps = { 86, 168, 122 }, aile = { 236, 128, 72 }, bec = { 250, 226, 150 }, taille = 1.15 },
		}
	do
		local m = B.modele(nom, function()
			local t = c.taille
			local corps = B.boule(t * 0.75, o * CFrame.new(0, 1, 0), c.corps, "Carpet")
			B.boule(t * 0.55, o * CFrame.new(0, 1 + t * 0.95, -t * 0.25), c.corps, "Carpet")
			B.piece({ 0.22, 0.2, 0.36 }, o * CFrame.new(0, 1 + t * 0.85, -t * 0.85), c.bec, "SmoothPlastic")
			for _, x in { -1, 1 } do
				B.boule(0.13, o * CFrame.new(x * t * 0.24, 1 + t * 1.08, -t * 0.72), { 24, 22, 26 }, "SmoothPlastic")
				B.piece(
					{ t * 1.5, 0.12, t * 0.9 },
					o * CFrame.new(x * t * 1.25, 1.2, 0) * CFrame.Angles(0, x * 0.25, x * 0.35),
					c.aile,
					"Carpet"
				)
			end
			B.piece({ 0.24, 0.2, t * 1.1 }, o * CFrame.new(0, 0.8, t * 1), c.aile, "Carpet")
			return corps
		end)
		local t = c.taille
		B.chair(m, o, {
			g = "oiseau",
			corps = t * 0.75,
			haut = 1,
			cou = t * 0.1,
			grosseTete = 1.75,
			longBec = t * 0.35,
			crochu = if nom == "hibou" then 0.5 else 0.1,
			couleur = c.corps,
			ventre = c.ventre or B.nuance(c.corps, 1.4),
			aile = c.aile,
			bec = c.bec,
			ouvertes = 1,
			chouette = if nom == "hibou" then 1 else nil,
			dragon = if nom == "dragonnet" then 1 else nil,
			aigrettes = 1,
			iris = { 250, 200, 60 },
		})
		B.souder(m)
	end
	B.dans(prets)
	D.tenues(o)
	local aile = B.modele("planeur", function()
		local p = B.piece({ 0.3, 0.3, 7 }, o * CFrame.new(0, 5, 0), def.style.bois, "Wood")
		for _, x in { -1, 1 } do
			B.piece(
				{ 8, 0.16, 5.6 },
				o * CFrame.new(x * 3.9, 5.5, 0.6) * CFrame.Angles(0, x * 0.22, x * 0.13),
				def.style.accent,
				"Carpet"
			)
			B.barre(
				(o * CFrame.new(0, 5, -3)).Position,
				(o * CFrame.new(x * 7.6, 6, 1.6)).Position,
				0.22,
				def.style.bois,
				"Wood"
			)
			B.barre(
				(o * CFrame.new(x * 1.1, 2.6, -0.6)).Position,
				(o * CFrame.new(0, 5, 0)).Position,
				0.16,
				def.style.bois,
				"Wood"
			)
		end
		return p
	end)
	B.habiller(aile, o, { g = "planeur", couleur = def.style.accent })
	B.souder(aile, false)
	if def.mode == "exploration" then
		B.dans(animaux)
		for _, f in def.faune or FAUNE[def.nom] or {} do
			local m
			if f.oiseau then
				m = B.echassier(o, f.oiseau, animaux)
			else
				m = B.quadrupede(o, {
					long = f.haut * (f.long or 1.15),
					haut = f.haut,
					large = f.haut * (f.large or 0.42),
					cou = f.haut * (f.cou or 0.42),
					tete = f.haut * (f.tete or 0.32),
					queue = f.queue or 0.8,
					bois = f.bois,
					cornes = f.cornes,
					couleur = f.couleur,
					ventre = f.ventre,
					oreilles = f.oreilles,
					pattes = f.pattes,
					taches = f.taches,
					criniere = f.criniere,
					sabots = f.sabots,
					griffes = f.griffes,
					touffue = f.touffue,
					bout = f.bout,
					leve = f.leve,
					fin = f.fin,
					museau = f.museau,
					epais = f.epais,
					grosses = f.grosses,
					nez = f.nez,
					iris = f.iris,
					laine = f.laine,
					face = f.face,
					felin = f.felin,
					rondes = f.rondes,
					masqueClair = f.masqueClair,
				}, animaux)
			end
			m.Name = f.nom
			m:SetAttribute("Fr", f.fr)
			m:SetAttribute("En", f.en)
			m:SetAttribute("Rare", f.rare or 0)
			B.souder(m)
		end
	end
	-- passants : ils n'existent que chez les joueurs (voir Faune.client)
	local HABITES =
		{ village = true, hameau = true, bourg = true, port = true, ville = true, station = true, plage = true }
	local habite = false
	for _, l in def.lieux do
		habite = habite or HABITES[l.genre] == true
	end
	if habite and def.mode ~= "nuits" then
		local passants = dossier("Passants", game:GetService("ReplicatedStorage"))
		B.dans(passants)
		for k = 1, 8 do -- tous différents, dont deux enfants
			local enfant = k == 4 or k == 7
			B.souder(B.personnage(
				"passant" .. k,
				o,
				personne(def, k + 11, {
					enfant = if enfant then 1 else nil,
					age = if enfant then false else nil,
					lunettes = if enfant then false else nil,
				})
			))
		end
	end
	if def.mode == "nuits" then -- la Bête, et les campeurs à retrouver
		B.dans(prets)
		local torche = B.modele("torche", function()
			local manche = B.colonne(0.28, 5.4, o * CFrame.new(0, -0.4, 0), { 96, 68, 48 }, "Wood")
			B.colonne(0.55, 1, o * CFrame.new(0, 4.6, 0), { 60, 50, 46 }, "Carpet")
			for k = 0, 4 do
				local a = k * math.pi * 2 / 5
				B.rocherSimple(o * CFrame.new(math.cos(a) * 0.9, 0, math.sin(a) * 0.9), 0.55, def.style.pierre, "Slate")
			end
			local flamme = B.boule(0.55, o * CFrame.new(0, 5.9, 0), { 255, 170, 70 }, "Neon")
			B.lumiere(flamme, { 255, 176, 96 }, 34, 2)
			local feu = Instance.new("Fire")
			feu.Size, feu.Heat = 4, 6
			feu.Parent = flamme
			return manche
		end)
		B.souder(B.habiller(torche, o, { g = "torche", couleur = def.style.pierre }, nil, true))
		B.dans(prets)
		local m = if def.jeu.rodeur
			then K.rodeur(def.jeu.rodeur, o, prets)
			else B.quadrupede(o, {
				long = 7.4,
				haut = 8.4,
				large = 2.6,
				cou = 4,
				tete = 2.6,
				bois = 5,
				couleur = { 30, 26, 28 },
				yeux = { 255, 46, 30 },
				griffes = 1,
				fin = 0.16,
				face = 0.85,
				museau = 0.3,
				epais = 1.2,
				queue = 2.6,
				ventre = { 52, 44, 46 },
			}, prets)
		m.Name = "bete"
		B.souder(m)
		local hauts = { { 206, 84, 60 }, { 70, 120, 170 }, { 222, 176, 72 }, { 96, 148, 92 } }
		for k = 1, 4 do
			B.dans(prets)
			B.souder(B.personnage(
				"campeur" .. k,
				o,
				personne(def, k + 3, {
					peau = ({ { 232, 190, 158 }, { 150, 104, 76 }, { 204, 154, 118 }, { 98, 66, 50 } })[k],
					haut = hauts[k],
					sac = 1,
					age = false,
				})
			))
		end
	elseif def.mode == "peche" then
		B.dans(prets)
		local casier = B.modele("casier", function()
			local flotteur = B.boule(1.5, o * CFrame.new(0, 0.5, 0), { 232, 84, 60 }, "SmoothPlastic")
			B.colonne(1.52, 0.5, o * CFrame.new(0, 0.3, 0), { 246, 244, 236 }, "SmoothPlastic")
			B.colonne(0.14, 3.4, o * CFrame.new(0, 1.8, 0), { 240, 236, 220 }, "Wood")
			B.piece({ 0.1, 1, 1.6 }, o * CFrame.new(0, 4.6, 0.8), { 250, 206, 80 }, "Carpet")
			B.piece({ 4, 2.4, 4 }, o * CFrame.new(0, -3, 0), { 130, 96, 62 }, "WoodPlanks", { transparence = 0.25 })
			return flotteur
		end)
		B.souder(B.habiller(casier, o, { g = "casier" }))
		for k, c in { { 150, 170, 180 }, { 92, 190, 120 }, { 70, 140, 236 }, { 178, 96, 226 }, { 250, 184, 60 } } do
			B.dans(prets)
			local m = B.modele("poisson" .. k, function()
				local corps = B.piece({ 0.62, 1.15, 1.7 }, o, c, "SmoothPlastic", { reflet = 0.15 })
				local clair, rare = B.nuance(c, 1.25), k >= 4
				B.piece({ 0.5, 0.8, 0.7 }, o * CFrame.new(0, 0, -1.05), clair, "SmoothPlastic")
				B.piece({ 0.42, 0.6, 0.7 }, o * CFrame.new(0, 0, 1.05), c, "SmoothPlastic")
				B.piece(
					{ 0.12, 0.9, 0.7 },
					o * CFrame.new(0, 0.34, 1.6) * CFrame.Angles(0.6, 0, 0),
					clair,
					"SmoothPlastic"
				)
				B.piece(
					{ 0.12, 0.9, 0.7 },
					o * CFrame.new(0, -0.34, 1.6) * CFrame.Angles(-0.6, 0, 0),
					clair,
					"SmoothPlastic"
				)
				B.piece(
					{ 0.12, 0.6, 1.1 },
					o * CFrame.new(0, 0.75, 0.1),
					clair,
					if rare then "Neon" else "SmoothPlastic"
				)
				B.piece({ 0.66, 1.17, 0.2 }, o * CFrame.new(0, 0, -0.4), { 250, 246, 236 }, "SmoothPlastic")
				for _, x in { -1, 1 } do
					B.boule(0.13, o * CFrame.new(x * 0.26, 0.14, -1.15), { 20, 20, 24 }, "SmoothPlastic")
				end
				return corps
			end)
			B.chair(m, o, {
				g = "poisson",
				couleur = c,
				raie = if k >= 3 then ({ { 250, 226, 100 }, { 255, 170, 220 }, { 255, 96, 50 } })[k - 2] else nil,
				brille = if k >= 4 then B.nuance(c, 1.25) else nil,
			}, true)
			B.souder(m)
		end
		B.dans(prets)
		B.souder(Monstres.poser("monstre", o, def.jeu.monstre))
	elseif def.mode == "mine" then
		B.dans(prets)
		local acier, manche = { 190, 194, 204 }, { 104, 74, 50 }
		local apprenti = B.personnage("apprenti", o, {
			peau = PEAUX[2],
			haut = { 196, 142, 62 },
			bas = { 74, 66, 62 },
			cheveux = CHEVEUX[1],
			casque = { 236, 196, 70 },
			poseBras = 1.25,
			carrure = 1.12,
			tenue = "salopette",
			chemise = { 196, 142, 62 },
			bottes = 1,
		})
		B.dans(apprenti)
		B.colonne(0.86, 0.5, o * CFrame.new(0, 5.2, 0), { 236, 196, 70 }, "Metal", { attributs = { Chair = true } }) -- casque et lampe
		B.boule(0.12, o * CFrame.new(0, 5.36, -0.56), { 255, 244, 200 }, "Neon")
		local outilA = o * CFrame.new(1.15, 3.6, -1.75) * CFrame.Angles(-0.7, 0, 0)
		B.piece({ 0.26, 3.4, 0.26 }, outilA, manche, "Wood")
		B.piece({ 0.42, 0.52, 0.6 }, outilA * CFrame.new(0, 1.62, 0), B.nuance(acier, 0.6), "Metal")
		for _, s in { -1, 1 } do -- fer de pioche, courbé et effilé
			for _, m in
				{
					{ 0.28, 0.36, 0.95, 1.58, 0.7, 0.2 },
					{ 0.22, 0.26, 0.85, 1.34, 1.46, 0.45 },
					{ 0.13, 0.15, 0.6, 0.96, 2.04, 0.7 },
				}
			do
				local q = outilA * CFrame.new(0, m[4], s * m[5]) * CFrame.Angles(s * m[6], 0, 0)
				B.piece({ m[1], m[2], m[3] }, q, acier, "Metal")
			end
		end
		B.dans(prets)
		B.souder(apprenti)
		local function outil(k, long, f)
			B.souder(
				B.modele("piece_" .. k, function()
					local m = B.piece({ 0.24, long, 0.24 }, o, manche, "Wood")
					f(function(taille, cf, metal)
						return B.piece(taille, o * cf, metal, "Metal", { nom = "Metal" })
					end)
					return m
				end),
				false
			)
		end
		outil(1, 0.7, function(p)
			p({ 0.8, 0.14, 0.24 }, CFrame.new(0, 0.4, 0), acier)
			p({ 0.34, 1.5, 0.1 }, CFrame.new(0, 1.2, 0), acier)
		end)
		outil(2, 0.9, function(p)
			p({ 1.3, 0.2, 0.3 }, CFrame.new(0, 0.5, 0), acier)
			p({ 0.46, 3.2, 0.12 }, CFrame.new(0, 2.1, 0), acier)
			p({ 0.32, 0.32, 0.12 }, CFrame.new(0, 3.7, 0) * CFrame.Angles(0, 0, 0.78), acier)
		end)
		outil(3, 3.4, function(p)
			p({ 1.3, 1.2, 0.2 }, CFrame.new(0.7, 1.2, 0), acier)
			p({ 0.3, 1.7, 0.12 }, CFrame.new(1.4, 1.2, 0), acier)
		end)
		outil(4, 2.6, function(p)
			p({ 1.5, 0.8, 0.8 }, CFrame.new(0, 1.3, 0), acier)
		end)
		outil(5, 1.2, function(p)
			p({ 2.1, 2, 0.2 }, CFrame.new(0, 0.3, -0.25), acier)
			p({ 1.5, 1.5, 0.2 }, CFrame.new(0, -0.7, -0.25) * CFrame.Angles(0, 0, 0.785), acier)
			p({ 0.6, 0.6, 0.3 }, CFrame.new(0, 0.2, -0.4) * CFrame.Angles(0, 0, 0.785), { 240, 200, 90 })
		end)
	elseif def.mode == "ville" then
		B.dans(prets)
		D.ajoutsMaison(def.style)
		B.dans(prets)
		B.souder(B.personnage("passant", o, personne(def, 6, { peau = { 214, 168, 132 }, haut = { 122, 168, 190 } })))
		B.souder(B.personnage("voleur", o, {
			peau = { 206, 160, 128 },
			haut = { 40, 42, 48 },
			bas = { 40, 42, 48 },
			cheveux = { 24, 24, 28 },
			masque = 1,
			bonnet = { 40, 42, 48 },
		}))
	elseif def.mode == "jardin" then
		for k, c in def.jeu.cultures do
			B.dans(prets)
			B.souder(Potager.plante("culture" .. k, o, c))
		end
	elseif def.mode == "refuge" then
		for k, r in def.jeu.rangs do
			local options = { motif = (k - 1) % 3 + 1, petit = 1 }
			local m = K.batir(r.creature, o, D.JEUNE, r.couleur, r.tache, prets, options)
			m.Name = "petit" .. k
			B.souder(m)
		end
	elseif def.mode == "oeufs" then
		B.dans(prets)
		for k, r in def.jeu.rangs do
			local motif = (k - 1) % 3 + 1
			local m =
				K.batir(def.jeu.creature, o, 0.34 * r.taille, r.couleur, r.tache, prets, { motif = motif, petit = 1 })
			m.Name = "petit" .. k
			B.souder(m)
			local e = B.oeuf(o, 1.5, r.couleur, r.tache, motif)
			e.Name = "oeuf" .. k
			B.souder(e, false)
		end
	end
end

return D
