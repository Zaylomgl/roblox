--[[
	Les six terrains des joueurs : pas de tir, enclos de 30 emplacements,
	plot d'encaissement et soufflerie d'entraînement.

	Le serveur ne pose aucune créature : il écrit l'état du terrain dans des
	attributs (propriétaire, enclos en JSON, tirelire, avion) et chaque client
	dessine les créatures chez lui. Cela évite de répliquer des milliers de pièces.
]]

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Ambiances = require(Partage.Ambiances)
local Hangar = require(Partage.Hangar)
local Textes = require(Partage.Textes)

local Terrains = {}

local M = Ambiances.MONDE
local COLONNES, RANGEES = 6, 5
Terrains.EMPLACEMENTS_MAX = COLONNES * RANGEES

local dossier: Folder
local terrains = {} -- indice → { modele, proprietaire }
local parJoueur = {} -- Player → indice

local function rgb(hex: number): Color3
	return Color3.fromRGB(bit32.rshift(hex, 16), bit32.band(bit32.rshift(hex, 8), 255), bit32.band(hex, 255))
end

local function piece(
	parent: Instance,
	nom: string,
	taille: Vector3,
	cf: CFrame,
	couleur: Color3,
	matiere: Enum.Material?,
	collision: boolean?
): Part
	local p = Instance.new("Part")
	p.Name = nom
	p.Size = taille
	p.CFrame = cf
	p.Color = couleur
	p.Material = matiere or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = collision ~= false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function disque(
	parent: Instance,
	nom: string,
	rayon: number,
	hauteur: number,
	pos: Vector3,
	couleur: Color3,
	matiere: Enum.Material?
): Part
	local p = piece(
		parent,
		nom,
		Vector3.new(hauteur, rayon * 2, rayon * 2),
		CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)),
		couleur,
		matiere
	)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function etiquette(parent: BasePart, nom: string, hauteur: number, taille: UDim2, distance: number): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = nom
	gui.Size = taille
	gui.StudsOffsetWorldSpace = Vector3.new(0, hauteur, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = distance
	gui.LightInfluence = 0
	local texte = Instance.new("TextLabel")
	texte.Name = "Texte"
	texte.Size = UDim2.fromScale(1, 1)
	texte.BackgroundTransparency = 1
	texte.TextScaled = true
	texte.Font = Enum.Font.FredokaOne
	texte.TextColor3 = Color3.new(1, 1, 1)
	texte.TextStrokeTransparency = 0
	texte.TextStrokeColor3 = Color3.fromRGB(30, 30, 45)
	texte.Parent = gui
	gui.Parent = parent
	return texte
end

-- Position du centre de l'emplacement n (1..30), au niveau du sol du terrain.
function Terrains.positionEmplacement(indice: number, n: number): Vector3
	local colonne = (n - 1) % COLONNES
	local rangee = math.floor((n - 1) / COLONNES)
	return Vector3.new(Ambiances.xTerrain(indice) + (colonne - (COLONNES - 1) / 2) * 7.6, 0.5, -34 - rangee * 9)
end

function Terrains.positionDepart(indice: number): CFrame
	return CFrame.new(Ambiances.xTerrain(indice), 4, -24) * CFrame.Angles(0, math.rad(180), 0)
end

function Terrains.positionPasDeTir(indice: number): Vector3
	return Vector3.new(Ambiances.xTerrain(indice), M.hauteurPasDeTir, M.zPasDeTir)
end

local function construireTerrain(indice: number): Model
	local cx = Ambiances.xTerrain(indice)
	local modele = Instance.new("Model")
	modele.Name = "Terrain" .. indice
	local largeur, profondeur = M.largeurTerrain, M.profondeurTerrain

	local dalle = piece(
		modele,
		"Dalle",
		Vector3.new(largeur, 0.5, profondeur),
		CFrame.new(cx, 0.25, -profondeur / 2),
		rgb(0xE9DFC8),
		Enum.Material.Sand
	)
	modele.PrimaryPart = dalle
	-- Bordure
	for _, cote in { -1, 1 } do
		piece(
			modele,
			"Bordure",
			Vector3.new(1, 1.4, profondeur),
			CFrame.new(cx + cote * largeur / 2, 0.7, -profondeur / 2),
			rgb(0xFFFFFF)
		)
		for z = -profondeur + 4, -4, 12 do
			piece(
				modele,
				"Balise",
				Vector3.new(1.4, 0.4, 1.4),
				CFrame.new(cx + cote * largeur / 2, 1.6, z),
				rgb(0xFFC83C),
				Enum.Material.Neon,
				false
			)
		end
	end
	piece(modele, "Bordure", Vector3.new(largeur, 1.4, 1), CFrame.new(cx, 0.7, -profondeur), rgb(0xFFFFFF))

	-- Pas de tir : estrade avec rampe et chevrons
	local h = M.hauteurPasDeTir
	local pas = piece(modele, "PasDeTir", Vector3.new(18, h, 14), CFrame.new(cx, h / 2, M.zPasDeTir), rgb(0x3C8AF2))
	local rampe = Instance.new("WedgePart")
	rampe.Name = "Rampe"
	rampe.Size = Vector3.new(18, h, 9)
	rampe.CFrame = CFrame.new(cx, h / 2, M.zPasDeTir - 11.5)
	rampe.Color = rgb(0x2E6BC2)
	rampe.Material = Enum.Material.SmoothPlastic
	rampe.Anchored = true
	rampe.Parent = modele
	for i = 0, 2 do
		for _, cote in { -1, 1 } do
			piece(
				modele,
				"Chevron",
				Vector3.new(5, 0.1, 1),
				CFrame.new(cx + cote * 1.7, h + 0.06, M.zPasDeTir - 3 + i * 3.4)
					* CFrame.Angles(0, math.rad(cote * 35), 0),
				rgb(0xFFFFFF),
				Enum.Material.Neon,
				false
			)
		end
	end
	local titre = etiquette(pas, "Titre", 7.5, UDim2.fromOffset(220, 46), 140)
	titre.Text = Textes.t("pas_de_tir")
	titre.TextColor3 = rgb(0xFFE36B)

	-- Plot d'encaissement
	local encaissement =
		disque(modele, "Encaissement", 5.5, 0.5, Vector3.new(cx - 17, 0.7, -21), rgb(0x4FD46B), Enum.Material.Neon)
	encaissement.Transparency = 0.15
	local texteCaisse = etiquette(encaissement, "Montant", 5, UDim2.fromOffset(230, 70), 120)
	texteCaisse.Text = Textes.t("encaisser")
	texteCaisse.TextColor3 = rgb(0xB8FFC4)

	-- Soufflerie
	local soufflerie =
		disque(modele, "Soufflerie", 5.5, 0.5, Vector3.new(cx + 17, 0.7, -21), rgb(0x8AD4F2), Enum.Material.Neon)
	soufflerie.Transparency = 0.15
	for i = 0, 2 do
		local anneau = disque(
			modele,
			"Arceau",
			5.6 - i * 0.5,
			0.5,
			Vector3.new(cx + 17, 4 + i * 3.4, -21),
			rgb(0xFFFFFF),
			Enum.Material.SmoothPlastic
		)
		anneau.Transparency = 0.75
		anneau.CanCollide = false
	end
	local vent = Instance.new("ParticleEmitter")
	vent.Color = ColorSequence.new(Color3.new(1, 1, 1))
	vent.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0.1) })
	vent.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	vent.Lifetime = NumberRange.new(0.6, 0.9)
	vent.Rate = 30
	vent.Speed = NumberRange.new(18, 24)
	vent.EmissionDirection = Enum.NormalId.Right
	vent.Shape = Enum.ParticleEmitterShape.Disc
	vent.Parent = soufflerie
	local texteVent = etiquette(soufflerie, "Titre", 14, UDim2.fromOffset(230, 70), 120)
	texteVent.Text = Textes.t("soufflerie")
	texteVent.TextColor3 = rgb(0xD4F2FF)

	-- Emplacements de l'enclos
	local enclos = Instance.new("Folder")
	enclos.Name = "Enclos"
	for n = 1, Terrains.EMPLACEMENTS_MAX do
		local pos = Terrains.positionEmplacement(indice, n)
		local socle = disque(enclos, "Emplacement" .. n, 3.1, 0.3, pos + Vector3.new(0, 0.1, 0), rgb(0x9B9488))
		socle.CanCollide = false
	end
	enclos.Parent = modele

	-- Panneau du propriétaire
	local mat = piece(modele, "Mat", Vector3.new(0.8, 16, 0.8), CFrame.new(cx - largeur / 2 + 3, 8, -3), rgb(0xFFFFFF))
	local nom = etiquette(mat, "Proprietaire", 10, UDim2.fromOffset(320, 60), 260)
	nom.Text = Textes.t("terrain_libre")

	modele:SetAttribute("Indice", indice)
	modele:SetAttribute("Proprietaire", 0)
	modele:SetAttribute("Nom", "")
	modele:SetAttribute("Enclos", "[]")
	modele:SetAttribute("Emplacements", 0)
	modele:SetAttribute("Tirelire", 0)
	modele:SetAttribute("Revenu", 0)
	modele:SetAttribute("Avion", "")
	modele.Parent = dossier
	return modele
end

function Terrains.construire()
	dossier = Instance.new("Folder")
	dossier.Name = "Terrains"
	dossier.Parent = workspace
	for indice = 1, M.terrains do
		terrains[indice] = { modele = construireTerrain(indice), proprietaire = nil }
	end
end

function Terrains.attribuer(joueur: Player): number?
	if parJoueur[joueur] then
		return parJoueur[joueur]
	end
	for indice, terrain in terrains do
		if not terrain.proprietaire then
			terrain.proprietaire = joueur
			parJoueur[joueur] = indice
			terrain.modele:SetAttribute("Proprietaire", joueur.UserId)
			terrain.modele:SetAttribute("Nom", joueur.DisplayName)
			local texte = terrain.modele.Mat.Proprietaire.Texte :: TextLabel
			texte.Text = Textes.t("terrain_de", joueur.DisplayName)
			return indice
		end
	end
	return nil
end

function Terrains.indiceDe(joueur: Player): number?
	return parJoueur[joueur]
end

function Terrains.liberer(joueur: Player)
	local indice = parJoueur[joueur]
	if not indice then
		return
	end
	parJoueur[joueur] = nil
	local terrain = terrains[indice]
	terrain.proprietaire = nil
	local modele = terrain.modele
	modele:SetAttribute("Proprietaire", 0)
	modele:SetAttribute("Nom", "")
	modele:SetAttribute("Enclos", "[]")
	modele:SetAttribute("Emplacements", 0)
	modele:SetAttribute("Tirelire", 0)
	modele:SetAttribute("Revenu", 0)
	modele:SetAttribute("Avion", "")
	local expose = modele:FindFirstChild("AvionExpose")
	if expose then
		expose:Destroy()
	end
	(modele.Mat.Proprietaire.Texte :: TextLabel).Text = Textes.t("terrain_libre")
end

-- Recopie dans les attributs ce que les clients doivent dessiner.
function Terrains.maj(joueur: Player, profil, revenu: number)
	local indice = parJoueur[joueur]
	if not indice then
		return
	end
	local modele = terrains[indice].modele
	local liste = table.create(#profil.enclos)
	for i, creature in profil.enclos do
		liste[i] = { e = creature.espece, t = creature.taille, m = creature.mutation }
	end
	local json = HttpService:JSONEncode(liste)
	if modele:GetAttribute("Enclos") ~= json then
		modele:SetAttribute("Enclos", json)
	end
	modele:SetAttribute("Emplacements", profil.emplacements)
	modele:SetAttribute("Tirelire", math.floor(profil.tirelire))
	modele:SetAttribute("Revenu", revenu)
	if modele:GetAttribute("Avion") ~= profil.avion then
		modele:SetAttribute("Avion", profil.avion)
		local ancien = modele:FindFirstChild("AvionExpose")
		if ancien then
			ancien:Destroy()
		end
		local expose = Hangar.creer(profil.avion, 1.5)
		expose.Name = "AvionExpose"
		for _, d in expose:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
			elseif d:IsA("Trail") or d:IsA("ParticleEmitter") then
				-- miniature d'exposition : ni traînée ni particules (D86, important 9)
				d.Enabled = false
			end
		end
		expose:PivotTo(
			CFrame.new(Terrains.positionPasDeTir(indice) + Vector3.new(0, 2.6, 4.5))
				* CFrame.Angles(math.rad(8), math.rad(180), 0)
		)
		expose.Parent = modele
	end
end

local function distanceAuSol(joueur: Player, cible: Vector3): number
	local personnage = joueur.Character
	local racine = personnage and personnage:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not racine then
		return math.huge
	end
	local ecart = racine.Position - cible
	return Vector3.new(ecart.X, 0, ecart.Z).Magnitude
end

function Terrains.surSoufflerie(joueur: Player): boolean
	local indice = parJoueur[joueur]
	return indice ~= nil and distanceAuSol(joueur, Vector3.new(Ambiances.xTerrain(indice) + 17, 0, -21)) < 6.5
end

function Terrains.surEncaissement(joueur: Player): boolean
	local indice = parJoueur[joueur]
	return indice ~= nil and distanceAuSol(joueur, Vector3.new(Ambiances.xTerrain(indice) - 17, 0, -21)) < 6.5
end

function Terrains.surPasDeTir(joueur: Player): boolean
	local indice = parJoueur[joueur]
	if not indice then
		return false
	end
	local personnage = joueur.Character
	local racine = personnage and personnage:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not racine then
		return false
	end
	local ecart = racine.Position - Terrains.positionPasDeTir(indice)
	return math.abs(ecart.X) < 11 and math.abs(ecart.Z) < 9
end

return Terrains
