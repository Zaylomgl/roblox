--[[
	Apparence des avions. Les identifiants sont ceux de Catalogue.AVIONS.

	Hangar.creer(id, echelle) → Model dont la pièce « Racine » est au centre ;
	l'avion regarde vers -Z (LookVector de la Racine). Toutes les pièces sont
	soudées à la Racine, sans collision et sans masse.
]]

local Hangar = {}

local function rgb(hex: number): Color3
	return Color3.fromRGB(bit32.rshift(hex, 16), bit32.band(bit32.rshift(hex, 8), 255), bit32.band(hex, 255))
end

-- e = envergure d'une aile, l = longueur, c = couleur, a = accent, m = matière, x = extras
local AVIONS = {
	fleche = { e = 3.2, l = 7, c = 0xFFFFFF, a = 0xD9E4F0, m = Enum.Material.SmoothPlastic },
	cahier = { e = 3.8, l = 7.5, c = 0xFDFBF2, a = 0x6BA4E8, m = Enum.Material.SmoothPlastic, x = { "lignes" } },
	journal = {
		e = 4.4,
		l = 7.5,
		c = 0xD9D6CC,
		a = 0x4A4A4A,
		m = Enum.Material.SmoothPlastic,
		x = { "lignes", "double" },
	},
	carton = { e = 4.2, l = 8.5, c = 0xC49A6B, a = 0x8A6238, m = Enum.Material.Cardboard, x = { "derive" } },
	origami = {
		e = 4.6,
		l = 8,
		c = 0xF2553C,
		a = 0xFFE9A8,
		m = Enum.Material.SmoothPlastic,
		x = { "double", "ailettes" },
	},
	balsa = { e = 5.2, l = 8.5, c = 0xE9CF9B, a = 0xB5894A, m = Enum.Material.Wood, x = { "derive", "ailettes" } },
	cerf_volant = { e = 5.6, l = 7, c = 0x3CC4F2, a = 0xFF5C8A, m = Enum.Material.Fabric, x = { "rubans", "double" } },
	alu = { e = 5.0, l = 9.5, c = 0xD4DCE6, a = 0x8A98A8, m = Enum.Material.Foil, x = { "derive", "ailettes" } },
	carbone = {
		e = 4.6,
		l = 10.5,
		c = 0x2A2E38,
		a = 0xF2553C,
		m = Enum.Material.DiamondPlate,
		x = { "derive", "ailettes", "double" },
	},
	reacteur = {
		e = 5.4,
		l = 10.5,
		c = 0xF4F6FA,
		a = 0x3C8AF2,
		m = Enum.Material.SmoothPlastic,
		x = { "derive", "ailettes", "reacteurs" },
	},
	stellaire = {
		e = 6.0,
		l = 11,
		c = 0x2E2A6B,
		a = 0xFFE36B,
		m = Enum.Material.Glass,
		x = { "derive", "ailettes", "double", "etoiles" },
	},
	legende = {
		e = 6.4,
		l = 12,
		c = 0xFFC83C,
		a = 0xFFF2B0,
		m = Enum.Material.Metal,
		x = { "derive", "ailettes", "double", "reacteurs", "etoiles" },
	},
}
Hangar.AVIONS = AVIONS

local function piece(
	modele: Model,
	racine: BasePart,
	classe: string,
	taille: Vector3,
	cf: CFrame,
	teinte: Color3,
	matiere: Enum.Material
): BasePart
	local p = Instance.new(classe) :: BasePart
	p.Size = taille
	p.Color = teinte
	p.Material = matiere
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CFrame = racine.CFrame * cf
	local soudure = Instance.new("WeldConstraint")
	soudure.Part0 = racine
	soudure.Part1 = p
	soudure.Parent = p
	p.Parent = modele
	return p
end

-- Aile triangulaire à plat : pointe vers -Z, bord large vers +Z. cote = 1 (droite) ou -1 (gauche).
local function aile(
	modele,
	racine,
	cote: number,
	envergure: number,
	longueur: number,
	diedre: number,
	y: number,
	teinte,
	matiere
)
	local angle = math.rad(-cote * 90 + cote * diedre)
	local cf = CFrame.new(
		cote * envergure / 2 * math.cos(math.rad(diedre)),
		y + envergure / 2 * math.sin(math.rad(diedre)),
		0
	) * CFrame.Angles(0, 0, angle)
	return piece(modele, racine, "WedgePart", Vector3.new(0.18, envergure, longueur), cf, teinte, matiere)
end

function Hangar.creer(id: string, echelle: number?): Model
	local r = AVIONS[id] or AVIONS.fleche
	local c, a = rgb(r.c), rgb(r.a)
	local x = {}
	for _, nom in r.x or {} do
		x[nom] = true
	end
	local modele = Instance.new("Model")
	modele.Name = "Avion_" .. id
	local racine = Instance.new("Part")
	racine.Name = "Racine"
	racine.Size = Vector3.new(1, 0.4, 1)
	racine.Transparency = 1
	racine.CanCollide = false
	racine.CanQuery = false
	racine.CanTouch = false
	racine.CFrame = CFrame.new()
	racine.Parent = modele
	modele.PrimaryPart = racine

	for _, cote in { -1, 1 } do
		aile(modele, racine, cote, r.e, r.l, 10, 0, c, r.m)
		if x.double then
			aile(modele, racine, cote, r.e * 0.55, r.l * 0.7, 24, 0.12, a, r.m)
		end
		if x.ailettes then
			piece(
				modele,
				racine,
				"WedgePart",
				Vector3.new(0.16, 1.1, 1.6),
				CFrame.new(cote * r.e * 0.97, r.e * 0.2 + 0.5, r.l / 2 - 0.8),
				a,
				r.m
			)
		end
		if x.reacteurs then
			local tuyere = piece(
				modele,
				racine,
				"Part",
				Vector3.new(2.2, 0.8, 0.8),
				CFrame.new(cote * r.e * 0.4, -0.25, r.l / 2 - 1.3) * CFrame.Angles(0, math.rad(90), 0),
				rgb(0x4A5260),
				Enum.Material.Metal
			)
			tuyere.Shape = Enum.PartType.Cylinder
			local feu = Instance.new("ParticleEmitter")
			feu.Color = ColorSequence.new(Color3.fromRGB(120, 200, 255), Color3.fromRGB(255, 255, 255))
			feu.LightEmission = 1
			feu.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
			feu.Lifetime = NumberRange.new(0.25, 0.4)
			feu.Rate = 40
			feu.Speed = NumberRange.new(10, 14)
			feu.EmissionDirection = Enum.NormalId.Right
			feu.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			feu.Parent = tuyere
		end
		if x.rubans then
			for i = 1, 3 do
				piece(
					modele,
					racine,
					"Part",
					Vector3.new(0.3, 0.06, 1.4),
					CFrame.new(cote * 0.5, -0.3 - i * 0.25, r.l / 2 + i * 1.2) * CFrame.Angles(math.rad(12 * i), 0, 0),
					if i % 2 == 0 then c else a,
					Enum.Material.Fabric
				)
			end
		end
		-- Traînée de bout d'aile
		local bout = Instance.new("Attachment")
		bout.Name = "Bout" .. (if cote == 1 then "D" else "G")
		bout.Position = Vector3.new(cote * r.e * 0.95, r.e * 0.17, r.l / 2 - 0.3)
		bout.Parent = racine
		local bout2 = Instance.new("Attachment")
		bout2.Position = bout.Position + Vector3.new(cote * 0.35, 0, 0)
		bout2.Parent = racine
		local trainee = Instance.new("Trail")
		trainee.Attachment0 = bout
		trainee.Attachment1 = bout2
		trainee.Lifetime = 0.6
		trainee.Color = ColorSequence.new(if x.etoiles then a else Color3.new(1, 1, 1))
		trainee.Transparency =
			NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
		trainee.LightEmission = 0.6
		trainee.Parent = racine
	end
	-- Pli central (quille), plus profond vers l'arrière
	piece(
		modele,
		racine,
		"WedgePart",
		Vector3.new(0.2, 1.3, r.l),
		CFrame.new(0, -0.65, 0) * CFrame.Angles(0, 0, math.rad(180)),
		a,
		r.m
	)
	if x.derive then
		piece(modele, racine, "WedgePart", Vector3.new(0.18, 1.6, 2.2), CFrame.new(0, 0.85, r.l / 2 - 1.1), a, r.m)
	end
	if x.lignes then
		for i = 1, 4 do
			for _, cote in { -1, 1 } do
				piece(
					modele,
					racine,
					"Part",
					Vector3.new(r.e * (0.2 + i * 0.16), 0.03, 0.08),
					CFrame.new(cote * r.e * (0.1 + i * 0.08), 0.12 + i * 0.03, -r.l / 2 + i * r.l / 5 + 0.6)
						* CFrame.Angles(0, 0, math.rad(cote * 10)),
					a,
					Enum.Material.SmoothPlastic
				)
			end
		end
	end
	if x.etoiles then
		local e = Instance.new("ParticleEmitter")
		e.Color = ColorSequence.new(a)
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime = NumberRange.new(0.6, 1.1)
		e.Rate = 18
		e.Speed = NumberRange.new(1, 3)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Parent = racine
	end
	if echelle and echelle ~= 1 then
		modele:ScaleTo(echelle)
	end
	return modele
end

-- Montre un avion dans un ViewportFrame.
function Hangar.vignette(viewport: ViewportFrame, id: string): Model
	viewport:ClearAllChildren()
	local modele = Hangar.creer(id)
	for _, d in modele:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("Trail") then
			d:Destroy()
		end
	end
	modele:PivotTo(CFrame.Angles(math.rad(-18), math.rad(140), 0))
	modele.Parent = viewport
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 4, 17), Vector3.new(0, 0, 0))
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	viewport.LightDirection = Vector3.new(-1, -2, -1)
	viewport.Ambient = Color3.fromRGB(200, 200, 210)
	return modele
end

return Hangar
