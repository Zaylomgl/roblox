--------------------------------------------------------------------------------
-- MAP DU FORMAT « +1 / ÉVOLUTION »
--
-- Une chaîne d'îles : on ramasse des orbes, on grandit, on paie en puissance le
-- passage vers l'île suivante. Chaque île a son monument, son dessin d'orbes et sa
-- teinte. Le script de jeu (evolution.server.lua) ne se sert que de positions : ni
-- physique ni contact, donc tout le jeu se teste hors de Roblox.
--------------------------------------------------------------------------------

local R = REGLES -- mêmes règles que dans le jeu : les prix affichés sur les portails en viennent

local Y_SOL = 40 -- altitude du sol des îles
local RAYON = 44 -- rayon d'une île
local LARGEUR_PONT = 14
local ECART = 104 -- distance entre deux centres d'île, le long de la chaîne
local NB = FABRIQUE.etapes

local D_PORTAILS = Instance.new("Folder")
D_PORTAILS.Name = "Portails" -- marqueurs invisibles : attributs Numero (zone quittée)
D_PORTAILS.Parent = map
local D_BARRIERES = Instance.new("Folder")
D_BARRIERES.Name = "Barrieres" -- rideaux visibles, effacés par l'interface de chaque joueur
D_BARRIERES.Parent = map

local centres = {}
for i = 1, NB do
	centres[i] = Vector3.new((i == 1) and 0 or 17 * math.sin(i * 1.35), Y_SOL, (i - 1) * ECART)
end

-- Repère du centre d'une île, tourné vers la suivante (la dernière garde la direction d'arrivée).
local function repereIle(i)
	local vers = (i < NB) and (centres[i + 1] - centres[i]) or (centres[i] - centres[i - 1])
	return K.repere(centres[i], vers.Unit)
end

--------------------------------------------------------------------------------
-- Île : sol, roche dessous, muret (ouvert devant les ponts), décor du pourtour
--------------------------------------------------------------------------------

local function ile(i)
	local centre = centres[i]
	-- Du sol du thème vers l'accent, île après île : on voit que l'on avance.
	local avance = (i - 1) / math.max(1, NB - 1)
	local base = (i % 2 == 1) and C.sol or C.solAlt
	local materiau = (i % 2 == 1) and MAT.sol or MAT.solAlt
	local teinte = K.melange(base, C.accent, 0.28 * avance)

	local sol = K.cylindre(centre + Vector3.new(0, -3, 0), 6, RAYON * 2, { Color = teinte, Material = materiau, Parent = D.Structure, Name = "Ile" .. i })
	sol:SetAttribute("Zone", i)
	K.cylindre(centre + Vector3.new(0, -3.2, 0), 5.6, RAYON * 2 + 1.6, { Color = C.structureAlt, Material = MAT.structureAlt, CanCollide = false, CanTouch = false, Name = "Bordure" })
	-- Dallage en cercles : le sol guide l'œil vers le monument, et les orbes s'y détachent.
	for n, cercle in ipairs({
		{ 74, K.melange(teinte, C.structure, 0.35) },
		{ 71, K.melange(teinte, C.solAlt, 0.5) },
		{ 48, K.melange(teinte, C.accent, 0.3) },
		{ 46.5, K.melange(teinte, C.blanc, 0.06) },
		{ 30, K.melange(teinte, C.structureAlt, 0.55) },
	}) do
		K.cylindre(centre + Vector3.new(0, 0.04 * n - 0.05, 0), 0.1, cercle[1], { Color = cercle[2], Material = (n % 2 == 0) and MAT.sol or MAT.solAlt, CanCollide = false, CanTouch = false, CastShadow = false, Name = "Dallage" })
	end
	local y = -6
	for n, part in ipairs({ { 9, 74 }, { 10, 52 }, { 12, 28 }, { 10, 11 } }) do
		K.cylindre(centre + Vector3.new(K.hasard(-1.5, 1.5), y - part[1] / 2, K.hasard(-1.5, 1.5)), part[1], part[2], {
			Color = K.nuance((n % 2 == 1) and C.structure or C.structureAlt, 0.03),
			Material = (n % 2 == 1) and MAT.structure or MAT.structureAlt,
			CanCollide = false,
			CanTouch = false,
			Name = "Roche",
		})
		y -= part[1] * 0.9
	end

	-- Directions des ponts, pour laisser le passage libre.
	local ouvertures = {}
	for _, voisin in ipairs({ i - 1, i + 1 }) do
		if centres[voisin] then
			local d = centres[voisin] - centre
			table.insert(ouvertures, math.atan2(d.Z, d.X))
		end
	end
	local versPonts = table.clone(ouvertures)
	local function libre(angle, marge)
		for _, ouverture in ipairs(ouvertures) do
			local ecart = math.abs((angle - ouverture + math.pi) % (2 * math.pi) - math.pi)
			if ecart < marge then
				return false
			end
		end
		return true
	end

	-- Muret du bord, avec un filet lumineux : on ne tombe pas en ramassant.
	local nbPans = 22
	local corde = 2 * (RAYON - 1) * math.tan(math.pi / nbPans)
	for n = 1, nbPans do
		local angle = n * 2 * math.pi / nbPans
		if libre(angle, math.rad(19)) then
			local cf = CFrame.new(centre) * CFrame.Angles(0, -angle, 0) * CFrame.new(RAYON - 1, 0, 0)
			K.piece({ Size = Vector3.new(1.4, 2.6, corde), CFrame = cf * CFrame.new(0, 1.3, 0), Color = K.nuance(C.structure, 0.03), Material = MAT.structure, Parent = D.Structure, Name = "Muret" })
			K.deco({ Size = Vector3.new(1.7, 0.3, corde), CFrame = cf * CFrame.new(0, 2.75, 0), Color = (n % 2 == 0) and C.accent or C.structureAlt, Material = (n % 2 == 0) and Enum.Material.Neon or MAT.structureAlt, CastShadow = false, Name = "Chaperon" })
		end
	end

	if i == 1 then -- rien non plus derrière le joueur qui arrive
		table.insert(ouvertures, ouvertures[1] + math.pi)
	end
	-- Décor contre le muret, jamais au milieu : la zone de jeu reste lisible.
	local nbDecors = 13
	for n = 1, nbDecors do
		local angle = n * 2 * math.pi / nbDecors + K.hasard(-0.12, 0.12)
		if libre(angle, math.rad(24)) then
			K.decorHasard(centre + Vector3.new(math.cos(angle) * 38.5, 0, math.sin(angle) * 38.5))
		end
	end
	-- Grands cristaux dressés derrière le muret : il y en a plus, et de plus hauts, à chaque île.
	local nbPics = 3 + math.floor(i / 2)
	for n = 1, nbPics do
		local angle = (n + 0.5) * 2 * math.pi / nbPics + i
		if libre(angle, math.rad(26)) then
			K.cristaux(centre + Vector3.new(math.cos(angle) * (RAYON + 1.5), -3, math.sin(angle) * (RAYON + 1.5)), 14 + 1.6 * i + K.hasard(0, 4), (n % 2 == 0) and C.accent or C.accent2)
		end
	end
	-- Allée lumineuse du monument vers chaque pont : on sait toujours où aller.
	for _, ouverture in ipairs(versPonts) do
		local cf = CFrame.new(centre) * CFrame.Angles(0, -ouverture, 0)
		for _, cote in ipairs({ -1, 1 }) do
			K.deco({ Size = Vector3.new(26, 0.12, 0.6), CFrame = cf * CFrame.new(29, 0.16, cote * 4.5), Color = C.accent, Material = Enum.Material.Neon, CastShadow = false, Name = "Allee" })
		end
		K.deco({ Size = Vector3.new(26, 0.1, 8.4), CFrame = cf * CFrame.new(29, 0.16, 0), Color = K.melange(teinte, C.structure, 0.45), Material = MAT.solAlt, CastShadow = false, Name = "Allee" })
	end
	-- Petits îlots au loin, de chaque côté
	for _, cote in ipairs({ -1, 1 }) do
		K.ilot(centre + Vector3.new(cote * K.hasard(78, 112), K.hasard(-16, 18), K.hasard(-34, 34)), K.hasard(7, 13))
	end

	local zone = K.deco({ -- marqueur de zone : centre de l'île, tourné vers la suite
		Size = Vector3.new(1, 1, 1),
		CFrame = repereIle(i),
		Transparency = 1,
		CastShadow = false,
		Parent = D.Etapes,
		Name = "Zone" .. i,
	})
	zone:SetAttribute("Numero", i)
	zone:SetAttribute("Rayon", RAYON)
end

--------------------------------------------------------------------------------
-- Orbes et cristaux
--------------------------------------------------------------------------------

local function orbe(i, position)
	local o = K.boule(position + Vector3.new(0, 2.2, 0), 1.7, {
		Color = (i % 2 == 1) and C.accent or C.accent2, -- pas de mélange : deux teintes vives donnent souvent un gris
		Material = Enum.Material.Neon,
		CanCollide = false,
		CanTouch = false,
		CastShadow = false,
		Parent = D.Collectibles,
		Name = "Orbe",
	})
	o:SetAttribute("Zone", i)
	o:SetAttribute("Valeur", 1)
	return o
end

-- Grosse orbe (×5) : un joyau taillé, posé en hauteur ou gardé par une barre.
local function grosseOrbe(i, position)
	local centre = position + Vector3.new(0, 3, 0)
	local coeur, dossier = K.bijou(centre, Vector3.new(3, 4, 3), { couleur = C.accent2, pitch = 1.5, Name = "GrosseOrbe" })
	coeur:SetAttribute("Zone", i)
	coeur:SetAttribute("Valeur", 5)
	K.joyau(centre, 1.7, C.accent2, dossier)
	K.lumiere(coeur, C.accent2, 12, 1.4)
end

local function cristal(i, position)
	local centre = position + Vector3.new(0, 2.4, 0)
	local coeur, dossier = K.bijou(centre, Vector3.new(2, 3, 2), { couleur = C.piece, pitch = 1.9, Name = "Cristal" })
	coeur:SetAttribute("Zone", i)
	coeur:SetAttribute("Cristal", true)
	K.joyau(centre, 1.1, C.piece, dossier)
end

-- Trois dessins d'orbes, entre le monument (rayon 13) et le décor (rayon 36).
local DESSINS = {
	function(phase) -- deux anneaux
		local points = {}
		for n = 1, 10 do
			table.insert(points, { phase + n * 2 * math.pi / 10, 18 })
		end
		for n = 1, 16 do
			table.insert(points, { phase + n * 2 * math.pi / 16, 29 })
		end
		return points
	end,
	function(phase) -- spirale à deux bras
		local points = {}
		for bras = 0, 1 do
			for n = 0, 12 do
				table.insert(points, { phase + bras * math.pi + n * 0.36, 16 + n * 1.35 })
			end
		end
		return points
	end,
	function(phase) -- étoile à six branches
		local points = {}
		for branche = 1, 6 do
			for n = 0, 3 do
				table.insert(points, { phase + branche * math.pi / 3 + (n % 2) * 0.12, 16 + n * 5.4 })
			end
		end
		table.insert(points, { phase + math.pi / 6, 26 })
		table.insert(points, { phase + math.pi * 7 / 6, 26 })
		return points
	end,
}

--------------------------------------------------------------------------------
-- Monuments (rayon 13 au plus)
--------------------------------------------------------------------------------

local MONUMENTS = {}

-- Pyramide à trois gradins : on saute dessus, une grosse orbe au sommet.
function MONUMENTS.pyramide(i, cf)
	local hauteur = 0
	for n, diametre in ipairs({ 23, 16, 9 }) do
		K.cylindre(cf.Position + Vector3.new(0, hauteur + 1.3, 0), 2.6, diametre, { Color = (n % 2 == 1) and C.structure or C.structureAlt, Material = (n % 2 == 1) and MAT.structure or MAT.structureAlt, Parent = D.Structure, Name = "Gradin" })
		K.cylindre(cf.Position + Vector3.new(0, hauteur + 2.45, 0), 0.25, diametre + 0.4, { Color = C.accent, Material = Enum.Material.Neon, CanCollide = false, CanTouch = false, CastShadow = false, Name = "Filet" })
		hauteur += 2.6
	end
	grosseOrbe(i, cf.Position + Vector3.new(0, hauteur, 0))
	for n = 1, 2 do
		grosseOrbe(i, (cf * CFrame.Angles(0, n * math.pi, 0) * CFrame.new(9.7, 2.6, 0)).Position)
	end
end

-- Cercle de colonnes : une grosse orbe sur trois d'entre elles.
function MONUMENTS.colonnes(i, cf)
	for n = 1, 6 do
		local pied = (cf * CFrame.Angles(0, n * math.pi / 3, 0) * CFrame.new(9, 0, 0)).Position
		local h = (n % 2 == 0) and 4 or 2.4
		K.cylindre(pied + Vector3.new(0, h / 2, 0), h, 5, { Color = K.nuance(C.structure, 0.03), Material = MAT.structure, Parent = D.Structure, Name = "Colonne" })
		K.cylindre(pied + Vector3.new(0, h - 0.2, 0), 0.5, 5.5, { Color = C.structureAlt, Material = MAT.structureAlt, CanCollide = false, CanTouch = false, Name = "Chapiteau" })
		if n % 2 == 0 then
			grosseOrbe(i, pied + Vector3.new(0, h, 0))
		end
	end
	K.special(cf.Position)
end

-- Bassin gardé par une barre tournante : trois grosses orbes à portée de la barre.
function MONUMENTS.bassin(i, cf)
	K.cylindre(cf.Position + Vector3.new(0, 0.2, 0), 0.4, 14, { Color = K.rvb(THEME.vide.couleur), Material = Enum.Material[THEME.vide.materiau], Transparency = THEME.vide.transparence, CanCollide = false, CanTouch = false, CastShadow = false, Name = "Bassin" })
	for n = 1, 9 do
		local a = n * 2 * math.pi / 9
		K.rocher(cf.Position + Vector3.new(math.cos(a) * 7.4, -0.5, math.sin(a) * 7.4), 1.7)
	end
	local mat = K.cylindre(cf.Position + Vector3.new(0, 4, 0), 8, 1.6, { Color = C.structureAlt, Material = Enum.Material.Metal, CanCollide = false, CanTouch = false, Name = "Mat" })
	K.lumiere(mat, C.danger, 20, 1.4)
	K.cristaux(cf.Position + Vector3.new(0, 8, 0), 5, C.accent)
	local barre = K.piece({
		Size = Vector3.new(26, 0.9, 0.9),
		CFrame = cf * CFrame.new(0, 1.2, 0),
		Color = C.danger,
		Material = Enum.Material.Neon,
		CanCollide = false,
		CastShadow = false,
		Parent = D.Dangers,
		Name = "Barre",
	})
	barre:SetAttribute("VitesseRotation", 1.1)
	for n = 1, 3 do
		grosseOrbe(i, (cf * CFrame.Angles(0, n * 2 * math.pi / 3, 0) * CFrame.new(11, 0, 0)).Position)
	end
end

-- Dernière île : le trophée, sur un grand socle visible de loin.
function MONUMENTS.trophee(i, cf)
	for n, disque in ipairs({ { 1.4, 24 }, { 1.4, 18 }, { 1.4, 12 } }) do
		K.cylindre(cf.Position + Vector3.new(0, (n - 1) * 1.4 + 0.7, 0), disque[1], disque[2], { Color = (n == 2) and C.structureAlt or C.structure, Material = (n == 2) and MAT.structureAlt or MAT.structure, Parent = D.Structure, Name = "Marche" })
	end
	local haut = cf.Position + Vector3.new(0, 4.2, 0)
	K.cylindre(haut + Vector3.new(0, 1.6, 0), 3.2, 4, { Color = C.structureAlt, Material = MAT.structureAlt, Parent = D.Structure, Name = "Socle" })
	K.coupe(haut + Vector3.new(0, 5.4, 0), C.piece, D.Decor)
	for n = 1, 6 do
		local pied = (cf * CFrame.Angles(0, n * math.pi / 3, 0) * CFrame.new(10.4, 1.4, 0)).Position
		K.cristaux(pied, 7 + (n % 2) * 4, (n % 2 == 0) and C.accent or C.accent2)
	end
	local zone = K.deco({ Size = Vector3.new(20, 14, 20), Position = haut + Vector3.new(0, 4, 0), Transparency = 1, CastShadow = false, Parent = map, Name = "Arrivee" })
	K.etiquette(zone, "🏆 " .. R.abreger(R.coutPassage(i)) .. " ⚡", 9, C.accent2)
	K.emetteur(zone, {
		Color = ColorSequence.new(C.accent, C.accent2),
		Size = NumberSequence.new(1, 0.2),
		Lifetime = NumberRange.new(1, 2),
		Rate = 0,
		Speed = NumberRange.new(10, 18),
		SpreadAngle = Vector2.new(180, 180),
		LightEmission = 1,
		Enabled = false,
	})
end

--------------------------------------------------------------------------------
-- Pont et portail entre deux îles
--------------------------------------------------------------------------------

local function pont(i)
	local vers = centres[i + 1] - centres[i]
	local milieu = K.repere((centres[i] + centres[i + 1]) / 2, vers.Unit)
	local longueur = vers.Magnitude - 2 * RAYON + 6
	K.piece({ Size = Vector3.new(LARGEUR_PONT, 1.2, longueur), CFrame = milieu * CFrame.new(0, -0.62, 0), Color = C.solAlt, Material = MAT.solAlt, Parent = D.Structure, Name = "Pont" })
	for _, cote in ipairs({ -1, 1 }) do
		K.piece({ Size = Vector3.new(0.9, 3, longueur - 3), CFrame = milieu * CFrame.new(cote * (LARGEUR_PONT / 2 - 0.4), 1.4, 0), Color = C.structureAlt, Material = MAT.structureAlt, Parent = D.Structure, Name = "Parapet" })
		-- Pilier du portail, assez haut pour les plus grandes formes
		K.deco({ Size = Vector3.new(3, 22, 3), CFrame = milieu * CFrame.new(cote * (LARGEUR_PONT / 2 + 0.8), 9, 0), Color = C.structure, Material = MAT.structure, Name = "Pilier" })
		K.deco({ Size = Vector3.new(3.8, 1.2, 3.8), CFrame = milieu * CFrame.new(cote * (LARGEUR_PONT / 2 + 0.8), 20.4, 0), Color = C.structureAlt, Material = MAT.structureAlt, Name = "Chapeau" })
		K.deco({ Size = Vector3.new(0.4, 16, 0.5), CFrame = milieu * CFrame.new(cote * (LARGEUR_PONT / 2 - 0.8), 10, 1.2), Color = C.accent, Material = Enum.Material.Neon, CastShadow = false, Name = "Filet" })
		K.cristaux((milieu * CFrame.new(cote * (LARGEUR_PONT / 2 + 0.8), 21, 0)).Position, 5, C.accent2)
	end
	local linteau = K.deco({ Size = Vector3.new(LARGEUR_PONT + 6, 4, 2.2), CFrame = milieu * CFrame.new(0, 18, 0), Color = C.structureAlt, Material = MAT.structureAlt, Name = "Linteau" })
	-- On arrive par l'arrière du repère (+Z local) : c'est la face Back que l'on voit.
	K.texte(linteau, Enum.NormalId.Back, R.abreger(R.coutPassage(i)) .. " ⚡", C.accent2)
	K.texte(linteau, Enum.NormalId.Front, "◀ " .. i, C.blanc)

	local rideau = K.deco({
		Size = Vector3.new(LARGEUR_PONT - 1.6, 16, 0.4),
		CFrame = milieu * CFrame.new(0, 8, 0),
		Color = C.accent,
		Material = Enum.Material.Neon,
		Transparency = 0.55,
		CastShadow = false,
		Parent = D_BARRIERES,
		Name = "Rideau" .. i,
	})
	rideau:SetAttribute("Numero", i)
	local marqueur = K.deco({ Size = Vector3.new(1, 1, 1), CFrame = milieu, Transparency = 1, CastShadow = false, Parent = D_PORTAILS, Name = "Portail" .. i })
	marqueur:SetAttribute("Numero", i)
end

--------------------------------------------------------------------------------
-- Construction
--------------------------------------------------------------------------------

K.ambiance()
local ORDRE_MONUMENTS = { "pyramide", "colonnes", "bassin" }
for i = 1, NB do
	ile(i)
	local cf = repereIle(i)
	local genre = (i == NB) and "trophee" or ORDRE_MONUMENTS[(i - 1) % #ORDRE_MONUMENTS + 1]
	MONUMENTS[genre](i, cf)
	local phase = K.hasard(0, 6.28)
	for _, point in ipairs(DESSINS[(i + FABRIQUE.graine) % #DESSINS + 1](phase)) do
		orbe(i, centres[i] + Vector3.new(math.cos(point[1]) * point[2], 0, math.sin(point[1]) * point[2]))
	end
	for n = 1, 3 do
		local angle = phase + 0.5 + n * 2 * math.pi / 3
		cristal(i, centres[i] + Vector3.new(math.cos(angle) * 34.5, 0, math.sin(angle) * 34.5))
	end
	if i < NB then
		pont(i)
	end
end

-- Départ : au bord de la première île, face à la suite ; enseigne du jeu derrière.
local depart = repereIle(1) * CFrame.new(0, 0, 33)
K.spawn(depart)
local enseigne = K.deco({ Size = Vector3.new(24, 5, 0.8), CFrame = depart * CFrame.new(0, 13, 8.6), Color = C.structureAlt, Material = MAT.structureAlt, Name = "Enseigne" })
K.texte(enseigne, Enum.NormalId.Front, FABRIQUE.titre, C.accent2)
for _, cote in ipairs({ -10, 10 }) do
	K.deco({ Size = Vector3.new(1, 13, 1), CFrame = depart * CFrame.new(cote, 6, 8.6), Color = C.bois, Material = MAT.bois, Name = "Poteau" })
end

local longueurMap = (NB - 1) * ECART
K.vide(Vector3.new(0, Y_SOL - 60, longueurMap / 2), Vector3.new(1400, 2, longueurMap + 1000))
for i = 1, NB, 2 do
	K.brume(Vector3.new(60, Y_SOL - 57, centres[i].Z), K.rvb(THEME.vide.couleur))
end

map:SetAttribute("NombreEtapes", NB)
map:SetAttribute("CouleurAura", C.accent)
map:SetAttribute("CouleurAura2", C.accent2)
map.Parent = workspace

local function installer(classe, nom, source, parent)
	local s = Instance.new(classe)
	s.Name = nom
	s.Source = source
	s.Parent = parent
end
installer("ModuleScript", "Parcours_Regles", SOURCE_REGLES, game:GetService("ReplicatedStorage"))
installer("Script", "Parcours_Jeu", SOURCE_JEU, ServerScriptService)
do
	local starter = game:GetService("StarterPlayer")
	local scripts = starter:FindFirstChildOfClass("StarterPlayerScripts")
	if not scripts then -- toujours présent dans Studio ; à créer hors de Roblox
		scripts = Instance.new("StarterPlayerScripts")
		scripts.Parent = starter
	end
	installer("LocalScript", "Parcours_Interface", SOURCE_INTERFACE, scripts)
end

local nbPieces = 0
for _, objet in ipairs(map:GetDescendants()) do
	if objet:IsA("BasePart") then
		nbPieces += 1
	end
end
print("=====================================================")
print("✦ " .. FABRIQUE.titre .. " — construit par la Fabrique ✦")
print("• Format : " .. FABRIQUE.format .. " · thème : " .. THEME.nom .. " · graine : " .. FABRIQUE.graine)
print("• Zones : " .. NB .. " · pièces : " .. nbPieces .. " · orbes et cristaux : " .. #D.Collectibles:GetChildren())
print("• Scripts installés : Parcours_Jeu (serveur), Parcours_Interface (joueur), Parcours_Regles")
print("=====================================================")
