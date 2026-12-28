--[[
	Construit le monde au démarrage du serveur : le sol de chaque zone, les
	bornes de distance, les portes de zone, le décor et un repère par zone.
	Le hasard est fixé par une graine : le monde est le même sur tous les serveurs.

	Le décor n'a ni collision ni contact : rien ne peut bloquer un atterrissage.
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Catalogue = require(Partage.Catalogue)
local Ambiances = require(Partage.Ambiances)

local Monde = {}

local M = Ambiances.MONDE
local EPAISSEUR = 12

local function rgb(hex: number): Color3
	return Color3.fromRGB(bit32.rshift(hex, 16), bit32.band(bit32.rshift(hex, 8), 255), bit32.band(hex, 255))
end

type Props = {
	classe: string?,
	forme: Enum.PartType?,
	taille: Vector3,
	cf: CFrame,
	couleur: Color3,
	matiere: Enum.Material?,
	transparence: number?,
	collision: boolean?,
	ombre: boolean?,
	nom: string?,
}

local function piece(parent: Instance, o: Props): BasePart
	local p = Instance.new(o.classe or "Part") :: BasePart
	if o.forme and p:IsA("Part") then
		p.Shape = o.forme
	end
	p.Name = o.nom or "Decor"
	p.Size = o.taille
	p.CFrame = o.cf
	p.Color = o.couleur
	p.Material = o.matiere or Enum.Material.SmoothPlastic
	p.Transparency = o.transparence or 0
	p.Anchored = true
	p.CanCollide = o.collision == true
	p.CanQuery = o.collision == true
	p.CanTouch = false
	p.CastShadow = o.ombre == true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function boule(
	parent,
	taille: Vector3,
	cf: CFrame,
	couleur: Color3,
	matiere: Enum.Material?,
	transparence: number?
): BasePart
	local p =
		piece(parent, { taille = taille, cf = cf, couleur = couleur, matiere = matiere, transparence = transparence })
	local maille = Instance.new("SpecialMesh")
	maille.MeshType = Enum.MeshType.Sphere
	maille.Parent = p
	return p
end

local function cylindre(
	parent,
	rayon: number,
	hauteur: number,
	pos: Vector3,
	couleur: Color3,
	matiere: Enum.Material?,
	ombre: boolean?
): BasePart
	return piece(parent, {
		forme = Enum.PartType.Cylinder,
		taille = Vector3.new(hauteur, rayon * 2, rayon * 2),
		cf = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)),
		couleur = couleur,
		matiere = matiere,
		ombre = ombre,
	})
end

local function panneau(parent: BasePart, face: Enum.NormalId, texte: string, couleur: Color3, pixels: number?)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = pixels or 12
	gui.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = texte
	t.TextColor3 = couleur
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextStrokeTransparency = 0.4
	t.Parent = gui
	gui.Parent = parent
	return gui
end

-- Décors élémentaires -------------------------------------------------------

local D = {}

function D.arbre(parent, pos: Vector3, e: number, tronc: Color3, feuillage: Color3)
	cylindre(parent, 0.9 * e, 6 * e, pos + Vector3.new(0, 3 * e, 0), tronc, Enum.Material.Wood)
	boule(
		parent,
		Vector3.new(9, 8, 9) * e,
		CFrame.new(pos + Vector3.new(0, 8.5 * e, 0)),
		feuillage,
		Enum.Material.Grass
	)
	boule(
		parent,
		Vector3.new(6, 5.5, 6) * e,
		CFrame.new(pos + Vector3.new(2.2 * e, 11.5 * e, 1 * e)),
		feuillage:Lerp(Color3.new(1, 1, 1), 0.12),
		Enum.Material.Grass
	)
end

function D.sapin(parent, pos: Vector3, e: number, tronc: Color3, feuillage: Color3, neige: boolean?)
	cylindre(parent, 0.8 * e, 4 * e, pos + Vector3.new(0, 2 * e, 0), tronc, Enum.Material.Wood)
	for i = 0, 2 do
		local l = (9 - i * 2.4) * e
		piece(parent, {
			taille = Vector3.new(l, 3.4 * e, l),
			cf = CFrame.new(pos + Vector3.new(0, (5 + i * 3) * e, 0)) * CFrame.Angles(0, i * 0.8, 0),
			couleur = if neige and i == 2 then Color3.new(1, 1, 1) else feuillage,
			matiere = Enum.Material.Grass,
		})
	end
	boule(
		parent,
		Vector3.new(3, 4, 3) * e,
		CFrame.new(pos + Vector3.new(0, 13.5 * e, 0)),
		if neige then Color3.new(1, 1, 1) else feuillage,
		Enum.Material.Grass
	)
end

function D.rocher(parent, pos: Vector3, e: number, couleur: Color3, matiere: Enum.Material?)
	boule(
		parent,
		Vector3.new(7, 5, 6) * e,
		CFrame.new(pos + Vector3.new(0, 1.6 * e, 0)) * CFrame.Angles(0.2, e * 3, 0.1),
		couleur,
		matiere or Enum.Material.Slate
	)
	boule(
		parent,
		Vector3.new(4, 3.2, 4) * e,
		CFrame.new(pos + Vector3.new(3.4 * e, 0.9 * e, 1.2 * e)),
		couleur:Lerp(Color3.new(0, 0, 0), 0.12),
		matiere or Enum.Material.Slate
	)
end

function D.buisson(parent, pos: Vector3, e: number, couleur: Color3, fleur: Color3?)
	boule(
		parent,
		Vector3.new(5, 3.4, 5) * e,
		CFrame.new(pos + Vector3.new(0, 1.3 * e, 0)),
		couleur,
		Enum.Material.Grass
	)
	if fleur then
		for i = 1, 4 do
			boule(
				parent,
				Vector3.one * 0.9 * e,
				CFrame.new(pos + Vector3.new(math.cos(i * 1.7) * 1.8 * e, 2.6 * e, math.sin(i * 1.7) * 1.8 * e)),
				fleur
			)
		end
	end
end

function D.champignon(parent, pos: Vector3, e: number, chapeau: Color3)
	cylindre(parent, 1.1 * e, 5 * e, pos + Vector3.new(0, 2.5 * e, 0), rgb(0xF6EEDC))
	boule(parent, Vector3.new(9, 4.5, 9) * e, CFrame.new(pos + Vector3.new(0, 5.6 * e, 0)), chapeau)
	for i = 1, 5 do
		boule(
			parent,
			Vector3.new(1.4, 0.6, 1.4) * e,
			CFrame.new(pos + Vector3.new(math.cos(i * 1.26) * 2.6 * e, 7.2 * e, math.sin(i * 1.26) * 2.6 * e)),
			Color3.new(1, 1, 1)
		)
	end
end

function D.palmier(parent, pos: Vector3, e: number)
	for i = 0, 3 do
		cylindre(
			parent,
			0.7 * e,
			3.4 * e,
			pos + Vector3.new(i * 0.5 * e, (1.7 + i * 3.2) * e, 0),
			rgb(0xB58A5A),
			Enum.Material.Wood
		)
	end
	local haut = pos + Vector3.new(1.7 * e, 13.4 * e, 0)
	for i = 1, 6 do
		local angle = i / 6 * math.pi * 2
		boule(
			parent,
			Vector3.new(8, 0.8, 2.6) * e,
			CFrame.new(haut + Vector3.new(math.cos(angle) * 3.4 * e, -0.8 * e, math.sin(angle) * 3.4 * e))
				* CFrame.Angles(0, -angle, math.rad(-18)),
			rgb(0x4FBF5A),
			Enum.Material.Grass
		)
	end
	boule(parent, Vector3.one * 1.5 * e, CFrame.new(haut + Vector3.new(0, -1 * e, 0.8 * e)), rgb(0x7A4A2A))
end

function D.eau(parent, pos: Vector3, rayon: number)
	local p = piece(parent, {
		forme = Enum.PartType.Cylinder,
		taille = Vector3.new(0.4, rayon * 2, rayon * 2),
		cf = CFrame.new(pos + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		couleur = rgb(0x3CC4E8),
		matiere = Enum.Material.Glass,
		transparence = 0.25,
	})
	p.Reflectance = 0.2
end

function D.cactus(parent, pos: Vector3, e: number)
	local vert = rgb(0x5FA85A)
	cylindre(parent, 1.2 * e, 9 * e, pos + Vector3.new(0, 4.5 * e, 0), vert)
	boule(parent, Vector3.one * 2.4 * e, CFrame.new(pos + Vector3.new(0, 9 * e, 0)), vert)
	for _, cote in { -1, 1 } do
		cylindre(parent, 0.8 * e, 3.4 * e, pos + Vector3.new(cote * 2.6 * e, (5.4 + cote) * e, 0), vert)
		piece(parent, {
			forme = Enum.PartType.Cylinder,
			taille = Vector3.new(2.6, 1.5, 1.5) * e,
			cf = CFrame.new(pos + Vector3.new(cote * 1.5 * e, (3.9 + cote) * e, 0)),
			couleur = vert,
		})
	end
end

function D.mesa(parent, pos: Vector3, e: number, couleur: Color3)
	piece(parent, {
		taille = Vector3.new(22, 16, 18) * e,
		cf = CFrame.new(pos + Vector3.new(0, 8 * e, 0)) * CFrame.Angles(0, e * 2, 0),
		couleur = couleur,
		matiere = Enum.Material.Sandstone,
		ombre = true,
	})
	piece(parent, {
		taille = Vector3.new(24, 2.5, 20) * e,
		cf = CFrame.new(pos + Vector3.new(0, 11 * e, 0)) * CFrame.Angles(0, e * 2, 0),
		couleur = couleur:Lerp(Color3.new(1, 1, 1), 0.25),
		matiere = Enum.Material.Sandstone,
	})
	piece(parent, {
		taille = Vector3.new(15, 7, 12) * e,
		cf = CFrame.new(pos + Vector3.new(2 * e, 19 * e, -1 * e)) * CFrame.Angles(0, e * 2 + 0.4, 0),
		couleur = couleur:Lerp(Color3.new(0, 0, 0), 0.1),
		matiere = Enum.Material.Sandstone,
	})
end

function D.pic(parent, pos: Vector3, e: number, couleur: Color3, matiere: Enum.Material?)
	for i = 0, 2 do
		local angle = i * 2.1
		piece(parent, {
			classe = "WedgePart",
			taille = Vector3.new(5, (16 - i * 4), 6) * e,
			cf = CFrame.new(pos + Vector3.new(math.cos(angle) * 2.5 * e, (8 - i * 2) * e, math.sin(angle) * 2.5 * e))
				* CFrame.Angles(0, angle, 0),
			couleur = couleur,
			matiere = matiere or Enum.Material.Ice,
			transparence = if matiere == Enum.Material.Neon then 0.1 else 0.15,
		})
	end
end

function D.igloo(parent, pos: Vector3, e: number)
	boule(
		parent,
		Vector3.new(12, 9, 12) * e,
		CFrame.new(pos + Vector3.new(0, 1 * e, 0)),
		rgb(0xFAFDFF),
		Enum.Material.Snow
	)
	boule(parent, Vector3.new(4, 4.4, 5) * e, CFrame.new(pos + Vector3.new(0, 1 * e, 5.6 * e)), rgb(0x3A4A5A))
end

function D.lave(parent, pos: Vector3, rayon: number)
	local p = piece(parent, {
		forme = Enum.PartType.Cylinder,
		taille = Vector3.new(0.4, rayon * 2, rayon * 2),
		cf = CFrame.new(pos + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		couleur = rgb(0xFF7A2E),
		matiere = Enum.Material.Neon,
	})
	local lampe = Instance.new("PointLight")
	lampe.Color = rgb(0xFF8A3C)
	lampe.Range = rayon * 2.2
	lampe.Brightness = 1.5
	lampe.Parent = p
end

function D.cheminee(parent, pos: Vector3, e: number)
	cylindre(parent, 3 * e, 7 * e, pos + Vector3.new(0, 3.5 * e, 0), rgb(0x2E282C), Enum.Material.Basalt)
	local haut = cylindre(parent, 2.2 * e, 0.6 * e, pos + Vector3.new(0, 7 * e, 0), rgb(0xFF7A2E), Enum.Material.Neon)
	local fumee = Instance.new("ParticleEmitter")
	fumee.Color = ColorSequence.new(rgb(0x5A5055))
	fumee.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2 * e), NumberSequenceKeypoint.new(1, 7 * e) })
	fumee.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
	fumee.Lifetime = NumberRange.new(3, 5)
	fumee.Rate = 3
	fumee.Speed = NumberRange.new(5, 8)
	fumee.EmissionDirection = Enum.NormalId.Right
	fumee.Parent = haut
end

function D.nuage(parent, pos: Vector3, e: number, couleur: Color3)
	for i = 0, 3 do
		boule(
			parent,
			Vector3.new(11 - i, 7 - i * 0.6, 9 - i) * e,
			CFrame.new(pos + Vector3.new((i - 1.5) * 5 * e, (2.5 + (i % 2) * 1.6) * e, (i % 2) * 2 * e)),
			couleur,
			Enum.Material.SmoothPlastic,
			0.05
		)
	end
end

function D.arc_en_ciel(parent, pos: Vector3, e: number)
	local teintes = { 0xFF6B6B, 0xFFB86B, 0xFFE96B, 0x7BE88A, 0x6BC4FF, 0xB58AFF }
	for i, hex in teintes do
		local rayon = (26 - i * 1.6) * e
		for j = 0, 11 do
			local angle = j / 11 * math.pi
			piece(parent, {
				taille = Vector3.new(rayon * 0.3, 1.4 * e, 1.6 * e),
				cf = CFrame.new(pos + Vector3.new(math.cos(angle) * rayon, math.sin(angle) * rayon, 0))
					* CFrame.Angles(0, 0, angle + math.pi / 2),
				couleur = rgb(hex),
				matiere = Enum.Material.Neon,
				transparence = 0.25,
			})
		end
	end
end

function D.colonne(parent, pos: Vector3, e: number)
	cylindre(parent, 1.6 * e, 16 * e, pos + Vector3.new(0, 8 * e, 0), rgb(0xFFFFFF), Enum.Material.Marble)
	piece(parent, {
		taille = Vector3.new(5, 1.4, 5) * e,
		cf = CFrame.new(pos + Vector3.new(0, 16.7 * e, 0)),
		couleur = rgb(0xF7D36B),
		matiere = Enum.Material.Metal,
	})
end

function D.cratere(parent, pos: Vector3, rayon: number)
	piece(parent, {
		forme = Enum.PartType.Cylinder,
		taille = Vector3.new(0.5, rayon * 2, rayon * 2),
		cf = CFrame.new(pos + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		couleur = rgb(0x2E2850),
		matiere = Enum.Material.Slate,
	})
	piece(parent, {
		forme = Enum.PartType.Cylinder,
		taille = Vector3.new(0.3, rayon * 1.5, rayon * 1.5),
		cf = CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		couleur = rgb(0x1F1A3A),
		matiere = Enum.Material.Slate,
	})
end

function D.cristal(parent, pos: Vector3, e: number, couleur: Color3)
	D.pic(parent, pos, e * 0.6, couleur, Enum.Material.Neon)
	local lampe = Instance.new("PointLight")
	lampe.Color = couleur
	lampe.Range = 26 * e
	lampe.Brightness = 1.4
	lampe.Parent = piece(
		parent,
		{ taille = Vector3.one, cf = CFrame.new(pos + Vector3.new(0, 4, 0)), couleur = couleur, transparence = 1 }
	)
end

function D.planete(parent, pos: Vector3, e: number, couleur: Color3, anneau: boolean?)
	boule(parent, Vector3.one * 60 * e, CFrame.new(pos), couleur, Enum.Material.SmoothPlastic)
	if anneau then
		piece(parent, {
			forme = Enum.PartType.Cylinder,
			taille = Vector3.new(1.5 * e, 110 * e, 110 * e),
			cf = CFrame.new(pos) * CFrame.Angles(0.4, 0, math.rad(78)),
			couleur = rgb(0xFFE36B),
			matiere = Enum.Material.Neon,
			transparence = 0.45,
		})
	end
end

-- Décor de chaque zone : liste pondérée de fabriques (parent, position, hasard) et un repère.
local ZONES = {
	prairie = {
		nombre = 70,
		decors = {
			{
				5,
				function(parent, pos, h)
					D.arbre(parent, pos, h:NextNumber(0.9, 1.5), rgb(0x8A5A3A), rgb(0x5FBF5A))
				end,
			},
			{
				5,
				function(parent, pos, h)
					D.buisson(
						parent,
						pos,
						h:NextNumber(0.8, 1.4),
						rgb(0x6FCB5A),
						({ rgb(0xFFFFFF), rgb(0xFFD94A), rgb(0xFF8AB8) })[h:NextInteger(1, 3)]
					)
				end,
			},
			{
				1,
				function(parent, pos, h)
					D.rocher(parent, pos, h:NextNumber(0.6, 1), rgb(0xA8A8B0))
				end,
			},
		},
		repere = function(parent, z)
			-- Moulin à vent
			local pos = Vector3.new(-228, 0, z)
			cylindre(parent, 9, 40, pos + Vector3.new(0, 20, 0), rgb(0xF6EEDC), Enum.Material.Brick, true)
			piece(parent, {
				classe = "WedgePart",
				taille = Vector3.new(20, 12, 20),
				cf = CFrame.new(pos + Vector3.new(0, 46, 0)),
				couleur = rgb(0xD9534A),
				ombre = true,
			})
			for i = 0, 3 do
				piece(parent, {
					taille = Vector3.new(4, 34, 0.6),
					cf = CFrame.new(pos + Vector3.new(0, 38, 10.5))
						* CFrame.Angles(0, 0, i * math.pi / 2 + 0.4)
						* CFrame.new(0, 17, 0),
					couleur = rgb(0xFFFFFF),
					matiere = Enum.Material.Fabric,
				})
			end
		end,
	},
	foret = {
		nombre = 110,
		decors = {
			{
				6,
				function(parent, pos, h)
					D.sapin(parent, pos, h:NextNumber(1.2, 2.2), rgb(0x6B4A33), rgb(0x2F7B4A))
				end,
			},
			{
				2,
				function(parent, pos, h)
					D.champignon(
						parent,
						pos,
						h:NextNumber(0.7, 1.4),
						({ rgb(0xE8413C), rgb(0xF2A23C), rgb(0xB58AFF) })[h:NextInteger(1, 3)]
					)
				end,
			},
			{
				2,
				function(parent, pos, h)
					D.rocher(parent, pos, h:NextNumber(0.8, 1.5), rgb(0x6B8A6B))
				end,
			},
			{
				2,
				function(parent, pos, h)
					D.buisson(parent, pos, h:NextNumber(1, 1.6), rgb(0x3F8F4A))
				end,
			},
		},
		repere = function(parent, z)
			-- Arbre géant
			local pos = Vector3.new(228, 0, z)
			cylindre(parent, 12, 70, pos + Vector3.new(0, 35, 0), rgb(0x6B4A33), Enum.Material.Wood, true)
			for i = 0, 4 do
				boule(
					parent,
					Vector3.new(70 - i * 8, 34, 70 - i * 8),
					CFrame.new(pos + Vector3.new(math.cos(i * 1.9) * 14, 74 + i * 10, math.sin(i * 1.9) * 14)),
					rgb(0x2F8F4A):Lerp(rgb(0x7BD88F), i / 6),
					Enum.Material.Grass
				)
			end
		end,
	},
	lagon = {
		nombre = 110,
		decors = {
			{
				5,
				function(parent, pos, h)
					D.palmier(parent, pos, h:NextNumber(1, 1.7))
				end,
			},
			{
				4,
				function(parent, pos, h)
					D.eau(parent, pos, h:NextNumber(14, 34))
				end,
			},
			{
				2,
				function(parent, pos, h)
					D.rocher(parent, pos, h:NextNumber(0.7, 1.3), rgb(0xC9B89B), Enum.Material.Sandstone)
				end,
			},
			{
				1,
				function(parent, pos, h)
					boule(
						parent,
						Vector3.new(3, 1.4, 3) * h:NextNumber(0.8, 1.6),
						CFrame.new(pos + Vector3.new(0, 0.5, 0)),
						({ rgb(0xFF8AB8), rgb(0xFFE96B), rgb(0xFFFFFF) })[h:NextInteger(1, 3)]
					)
				end,
			},
		},
		repere = function(parent, z)
			-- Phare
			local pos = Vector3.new(-228, 0, z)
			for i = 0, 5 do
				cylindre(
					parent,
					9 - i * 0.9,
					12,
					pos + Vector3.new(0, 6 + i * 12, 0),
					if i % 2 == 0 then rgb(0xFFFFFF) else rgb(0xE8413C),
					nil,
					true
				)
			end
			local lampe = cylindre(parent, 5, 7, pos + Vector3.new(0, 76, 0), rgb(0xFFF2A8), Enum.Material.Neon)
			local feu = Instance.new("PointLight")
			feu.Range = 60
			feu.Brightness = 3
			feu.Color = rgb(0xFFF2A8)
			feu.Parent = lampe
			piece(parent, {
				classe = "WedgePart",
				taille = Vector3.new(12, 8, 12),
				cf = CFrame.new(pos + Vector3.new(0, 84, 0)),
				couleur = rgb(0xE8413C),
			})
		end,
	},
	canyon = {
		nombre = 120,
		decors = {
			{
				4,
				function(parent, pos, h)
					D.mesa(
						parent,
						pos,
						h:NextNumber(0.7, 1.6),
						({ rgb(0xD9783C), rgb(0xC2603C), rgb(0xE89A5A) })[h:NextInteger(1, 3)]
					)
				end,
			},
			{
				4,
				function(parent, pos, h)
					D.cactus(parent, pos, h:NextNumber(0.8, 1.5))
				end,
			},
			{
				3,
				function(parent, pos, h)
					D.rocher(parent, pos, h:NextNumber(0.8, 1.8), rgb(0xC9783C), Enum.Material.Sandstone)
				end,
			},
		},
		repere = function(parent, z)
			-- Grande arche de pierre
			local c = rgb(0xD9783C)
			for _, cote in { -1, 1 } do
				piece(parent, {
					taille = Vector3.new(34, 110, 40),
					cf = CFrame.new(cote * 120, 55, z),
					couleur = c,
					matiere = Enum.Material.Sandstone,
					ombre = true,
				})
			end
			piece(parent, {
				taille = Vector3.new(280, 26, 44),
				cf = CFrame.new(0, 122, z),
				couleur = c:Lerp(Color3.new(1, 1, 1), 0.15),
				matiere = Enum.Material.Sandstone,
				ombre = true,
			})
		end,
	},
	glacier = {
		nombre = 130,
		decors = {
			{
				5,
				function(parent, pos, h)
					D.sapin(parent, pos, h:NextNumber(1.1, 2), rgb(0x5A4A3A), rgb(0x3F7B6B), true)
				end,
			},
			{
				4,
				function(parent, pos, h)
					D.pic(parent, pos, h:NextNumber(0.9, 2.4), rgb(0xA8E0F7))
				end,
			},
			{
				1,
				function(parent, pos, h)
					D.igloo(parent, pos, h:NextNumber(0.9, 1.3))
				end,
			},
			{
				2,
				function(parent, pos, h)
					D.rocher(parent, pos, h:NextNumber(0.9, 1.6), rgb(0xF4FAFF), Enum.Material.Snow)
				end,
			},
		},
		repere = function(parent, z)
			-- Montagne de glace
			local pos = Vector3.new(228, 0, z)
			for i = 0, 3 do
				piece(parent, {
					classe = "WedgePart",
					taille = Vector3.new(70 - i * 10, 150 - i * 26, 80 - i * 12),
					cf = CFrame.new(
						pos + Vector3.new(math.cos(i * 1.6) * 22, (150 - i * 26) / 2, math.sin(i * 1.6) * 22)
					) * CFrame.Angles(0, i * 1.6, 0),
					couleur = if i == 0 then rgb(0xFFFFFF) else rgb(0xBFE4F7),
					matiere = Enum.Material.Ice,
					ombre = true,
				})
			end
		end,
	},
	volcan = {
		nombre = 140,
		decors = {
			{
				4,
				function(parent, pos, h)
					D.lave(parent, pos, h:NextNumber(10, 26))
				end,
			},
			{
				4,
				function(parent, pos, h)
					D.rocher(parent, pos, h:NextNumber(1, 2.4), rgb(0x2E282C), Enum.Material.Basalt)
				end,
			},
			{
				2,
				function(parent, pos, h)
					D.cheminee(parent, pos, h:NextNumber(0.9, 1.6))
				end,
			},
			{
				2,
				function(parent, pos, h)
					D.pic(parent, pos, h:NextNumber(0.8, 1.6), rgb(0x3A3238), Enum.Material.Basalt)
				end,
			},
		},
		repere = function(parent, z)
			-- Volcan
			local pos = Vector3.new(-228, 0, z)
			for i = 0, 6 do
				cylindre(
					parent,
					84 - i * 10,
					24,
					pos + Vector3.new(0, 12 + i * 24, 0),
					rgb(0x3A3238):Lerp(rgb(0x6B3A2E), i / 8),
					Enum.Material.Basalt,
					i == 0
				)
			end
			local bouche = cylindre(parent, 20, 3, pos + Vector3.new(0, 168, 0), rgb(0xFF7A2E), Enum.Material.Neon)
			local lueur = Instance.new("PointLight")
			lueur.Range = 60
			lueur.Brightness = 4
			lueur.Color = rgb(0xFF7A2E)
			lueur.Parent = bouche
			local fumee = Instance.new("ParticleEmitter")
			fumee.Color = ColorSequence.new(rgb(0x4A4045))
			fumee.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 18), NumberSequenceKeypoint.new(1, 60) })
			fumee.Transparency =
				NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
			fumee.Lifetime = NumberRange.new(8, 12)
			fumee.Rate = 2
			fumee.Speed = NumberRange.new(12, 18)
			fumee.EmissionDirection = Enum.NormalId.Right
			fumee.Parent = bouche
		end,
	},
	nuages = {
		nombre = 150,
		decors = {
			{
				7,
				function(parent, pos, h)
					D.nuage(
						parent,
						pos,
						h:NextNumber(1, 2.6),
						({ rgb(0xFFFFFF), rgb(0xFFE4F2), rgb(0xE4F0FF) })[h:NextInteger(1, 3)]
					)
				end,
			},
			{
				2,
				function(parent, pos, h)
					D.colonne(parent, pos, h:NextNumber(0.9, 1.8))
				end,
			},
			{
				1,
				function(parent, pos, h)
					D.arc_en_ciel(parent, pos, h:NextNumber(0.8, 1.4))
				end,
			},
		},
		repere = function(parent, z)
			-- Château des nuages
			local pos = Vector3.new(228, 0, z)
			D.nuage(parent, pos, 7, rgb(0xFFFFFF))
			for i = -1, 1 do
				cylindre(
					parent,
					9,
					60 + (1 - math.abs(i)) * 26,
					pos + Vector3.new(i * 24, 50 + (1 - math.abs(i)) * 13, 0),
					rgb(0xFFF6FA),
					Enum.Material.Marble,
					true
				)
				piece(parent, {
					classe = "WedgePart",
					taille = Vector3.new(20, 22, 20),
					cf = CFrame.new(pos + Vector3.new(i * 24, 91 + (1 - math.abs(i)) * 26, 0)),
					couleur = rgb(0xF7B8D8),
				})
			end
		end,
	},
	espace = {
		nombre = 150,
		decors = {
			{
				5,
				function(parent, pos, h)
					D.cratere(parent, pos, h:NextNumber(8, 24))
				end,
			},
			{
				4,
				function(parent, pos, h)
					D.cristal(
						parent,
						pos,
						h:NextNumber(0.9, 2),
						({ rgb(0x8AE8F2), rgb(0xC46BF2), rgb(0xFFE36B) })[h:NextInteger(1, 3)]
					)
				end,
			},
			{
				3,
				function(parent, pos, h)
					D.rocher(parent, pos, h:NextNumber(0.8, 2), rgb(0x5A4F7A), Enum.Material.Slate)
				end,
			},
		},
		repere = function(parent, z)
			D.planete(parent, Vector3.new(-230, 190, z), 1.4, rgb(0xF2946B), true)
			D.planete(parent, Vector3.new(240, 260, z + 500), 0.9, rgb(0x6BC4FF))
			D.planete(parent, Vector3.new(-200, 300, z + 1100), 0.6, rgb(0xC46BF2), true)
		end,
	},
}

local function tirer(decors, hasard: Random)
	local total = 0
	for _, d in decors do
		total += d[1]
	end
	local tirage = hasard:NextNumber() * total
	for _, d in decors do
		tirage -= d[1]
		if tirage <= 0 then
			return d[2]
		end
	end
	return decors[#decors][2]
end

local function construireZone(dossier: Folder, zone, suivante, hasard: Random)
	local ambiance = Ambiances.de(zone.id)
	local debut = zone.debut
	local fin = if suivante then zone.fin else M.longueurMax
	local longueur = fin - debut
	local z0 = if zone.rang == 1 then -M.profondeurTerrain - 120 else debut
	-- Une pièce ne dépasse pas 2 048 studs : le sol est posé par dalles de 1 000 au plus.
	local z = z0
	while z < fin do
		local bout = math.min(z + 1000, fin)
		local sol = piece(dossier, {
			nom = "Sol",
			taille = Vector3.new(M.demiLargeur * 2 + 240, EPAISSEUR, bout - z),
			cf = CFrame.new(0, -EPAISSEUR / 2, (z + bout) / 2),
			couleur = ambiance.sol,
			matiere = ambiance.matiere,
			collision = true,
		})
		sol:SetAttribute("Zone", zone.id)
		z = bout
	end

	-- Porte de zone : deux pylônes et le nom
	if zone.rang > 1 then
		for _, cote in { -1, 1 } do
			local pylone = piece(dossier, {
				nom = "Pylone",
				taille = Vector3.new(8, 70, 8),
				cf = CFrame.new(cote * (M.demiLargeur - 20), 35, debut),
				couleur = ambiance.accent,
				matiere = Enum.Material.Neon,
				transparence = 0.2,
			})
			local pancarte = piece(dossier, {
				nom = "Pancarte",
				taille = Vector3.new(90, 16, 1),
				cf = CFrame.new(cote * (M.demiLargeur - 70), 62, debut),
				couleur = Color3.fromRGB(30, 30, 40),
				transparence = 0.25,
			})
			-- seuls les noms des zones proches s'affichent : de loin ils s'empilaient à l'écran
			panneau(pancarte, Enum.NormalId.Front, zone.nom, ambiance.accent, 10).MaxDistance = 1400
			panneau(pancarte, Enum.NormalId.Back, zone.nom, ambiance.accent, 10).MaxDistance = 1400
			pylone.CastShadow = false
		end
		piece(dossier, {
			nom = "Ligne",
			taille = Vector3.new(M.demiLargeur * 2, 0.3, 5),
			cf = CFrame.new(0, 0.2, debut),
			couleur = ambiance.accent,
			matiere = Enum.Material.Neon,
			transparence = 0.3,
		})
	end

	-- Bornes de distance : une ligne fine au sol tous les 100 studs, et des panneaux dressés
	-- au bord de chaque couloir (tous les 100 studs jusqu'à 1 000, puis tous les 500).
	-- Avant, le nombre était peint à plat sur le sol, au centre de la carte : à hauteur de
	-- joueur, à 60 studs, il occupait environ 22 pixels de haut, écrasé, et il était hors de
	-- vue depuis les terrains éloignés du centre. Théo, le 27/12/2026 : « les titres sont
	-- dans le sol ». Rendu des nouveaux panneaux non vérifié dans le moteur.
	local premiere = math.ceil(math.max(debut, 100) / 100) * 100
	for zBorne = premiere, fin - 1, 100 do
		piece(dossier, {
			nom = "LigneBorne",
			taille = Vector3.new(M.demiLargeur * 2 - 40, 0.2, 1.2),
			cf = CFrame.new(0, 0.15, zBorne),
			couleur = ambiance.sol:Lerp(Color3.new(1, 1, 1), 0.35),
			matiere = Enum.Material.SmoothPlastic,
		})
		if zBorne <= 1000 or zBorne % 500 == 0 then
			for indice = 1, M.terrains do
				local x = Ambiances.xTerrain(indice) + 14
				piece(dossier, {
					nom = "Poteau",
					taille = Vector3.new(0.6, 6.4, 0.6),
					cf = CFrame.new(x, 3.2, zBorne),
					couleur = Color3.fromRGB(120, 86, 58),
					matiere = Enum.Material.Wood,
				})
				local plaque = piece(dossier, {
					nom = "Borne",
					taille = Vector3.new(9, 3.6, 0.4),
					cf = CFrame.new(x, 8, zBorne),
					couleur = Color3.fromRGB(30, 30, 40),
					matiere = Enum.Material.SmoothPlastic,
				})
				for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
					-- lisible de face comme de dos ; invisible au loin pour ne pas charger l'écran
					panneau(plaque, face, tostring(zBorne), Color3.new(1, 1, 1), 20).MaxDistance = 450
				end
			end
		end
	end

	-- Décor semé
	local recette = ZONES[zone.id]
	if recette then
		local nombre = recette.nombre
		for _ = 1, nombre do
			local x = hasard:NextNumber(-M.demiLargeur + 10, M.demiLargeur - 10)
			local zDecor = hasard:NextNumber(debut + 8, fin - 8)
			-- L'axe de chaque terrain reste dégagé : c'est là que passent les avions et
			-- qu'apparaissent les œufs (relecture D86, important 7).
			local libre = true
			for indice = 1, M.terrains do
				if math.abs(x - Ambiances.xTerrain(indice)) < 8 then
					libre = false
				end
			end
			if libre then
				tirer(recette.decors, hasard)(dossier, Vector3.new(x, 0, zDecor), hasard)
			end
		end
		recette.repere(dossier, debut + math.min(longueur * 0.5, 320))
	end

	-- Collines de bordure
	for zBord = debut + 60, fin, 130 do
		for _, cote in { -1, 1 } do
			local h = hasard:NextNumber(50, 110)
			boule(
				dossier,
				Vector3.new(190, h * 2, 200),
				CFrame.new(
					cote * (M.demiLargeur + 110 + hasard:NextNumber(0, 40)),
					-8,
					zBord + hasard:NextNumber(-30, 30)
				),
				ambiance.bord,
				ambiance.matiere
			)
		end
	end
end

local function lumiere()
	Lighting:ClearAllChildren()
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.28
	atmosphere.Offset = 0.2
	atmosphere.Color = Ambiances.ZONES.prairie.ciel
	atmosphere.Decay = Ambiances.ZONES.prairie.brume
	atmosphere.Glare = 0.2
	atmosphere.Haze = 1.2
	atmosphere.Parent = Lighting
	local eclat = Instance.new("BloomEffect")
	eclat.Intensity = 0.5
	eclat.Size = 28
	eclat.Threshold = 1.1
	eclat.Parent = Lighting
	local couleurs = Instance.new("ColorCorrectionEffect")
	couleurs.Saturation = 0.18
	couleurs.Contrast = 0.06
	couleurs.Parent = Lighting
	local rayons = Instance.new("SunRaysEffect")
	rayons.Intensity = 0.06
	rayons.Parent = Lighting
	local ciel = Instance.new("Sky")
	ciel.StarCount = 3000
	ciel.SunAngularSize = 14
	ciel.Parent = Lighting
	local nuages = Instance.new("Clouds")
	nuages.Cover = 0.55
	nuages.Density = 0.5
	nuages.Color = Color3.new(1, 1, 1)
	nuages.Parent = workspace.Terrain
end

function Monde.construire(): Folder
	local ancien = workspace:FindFirstChild("Monde")
	if ancien then
		ancien:Destroy()
	end
	lumiere()
	local racine = Instance.new("Folder")
	racine.Name = "Monde"
	racine.Parent = workspace

	-- Mer autour
	for zMer = -1000, M.longueurMax + 1000, 2000 do
		for xMer = -2000, 2000, 2000 do
			piece(racine, {
				nom = "Mer",
				taille = Vector3.new(2000, 2, 2000),
				cf = CFrame.new(xMer, -9, zMer),
				couleur = rgb(0x3CA4E8),
				matiere = Enum.Material.SmoothPlastic,
			})
		end
	end

	local hasard = Random.new(20261227)
	for i, zone in Catalogue.ZONES do
		local dossier = Instance.new("Folder")
		dossier.Name = zone.id
		construireZone(dossier, zone, Catalogue.ZONES[i + 1], hasard)
		dossier.Parent = racine
		task.wait()
	end

	-- Arrière des terrains : tour de contrôle et collines
	local fond = Instance.new("Folder")
	fond.Name = "Aerodrome"
	local zFond = -M.profondeurTerrain - 60
	cylindre(fond, 7, 60, Vector3.new(0, 30, zFond), rgb(0xF4F6FA), nil, true)
	cylindre(fond, 12, 10, Vector3.new(0, 64, zFond), rgb(0x3C8AF2), Enum.Material.Glass, true)
	cylindre(fond, 13, 2, Vector3.new(0, 70, zFond), rgb(0xE8413C))
	for i = -3, 3 do
		boule(
			fond,
			Vector3.new(200, 150 + (i % 2) * 50, 160),
			CFrame.new(i * 150, -14, zFond - 90),
			rgb(0x6FBF5A),
			Enum.Material.Grass
		)
	end
	fond.Parent = racine
	return racine
end

return Monde
