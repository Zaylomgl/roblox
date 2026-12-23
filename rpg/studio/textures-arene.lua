--!strict
-- Textures de l'arène de Grimmulf, fabriquées par code (rien n'est téléchargé).
-- À exécuter dans Studio (mode édition). Crée 3 MaterialVariant et les pose sur l'arène.
-- Les 9 images sont déjà envoyées (IMAGES ci-dessous) : le script les réutilise.
-- Vider IMAGES pour les régénérer : ENVOYER = false (aperçu, non enregistré avec
-- la place ; les textures peuvent ne pas s'afficher) ou true (nouveaux assets).
-- Retrait : retirer-rendu-arene.lua

local AssetService = game:GetService("AssetService")
local MaterialService = game:GetService("MaterialService")

local ENVOYER = false
local T = 512

local IMAGES: { [string]: { [string]: number } } = {
	GivrePierre = {
		ColorMapContent = 118627500113830,
		NormalMapContent = 96866615511535,
		RoughnessMapContent = 116194437695096,
	},
	GivreDallage = {
		ColorMapContent = 136715164744600,
		NormalMapContent = 121910768098294,
		RoughnessMapContent = 134352212018557,
	},
	GivreBois = {
		ColorMapContent = 130292000034376,
		NormalMapContent = 94518639298896,
		RoughnessMapContent = 99943407360908,
	},
}

local function hachage(i: number, j: number, s: number): number
	local n = bit32.bxor(i * 374761393 + s * 1274126177, j * 668265263)
	n = bit32.bxor(n, bit32.rshift(n, 13))
	n = (n * 1103515245 + 12345) % 4294967296
	n = bit32.bxor(n, bit32.rshift(n, 16))
	return n / 4294967296
end

-- Bruit de valeur périodique (raccord invisible). u, v dans [0, 1[.
local function bruit(u: number, v: number, f: number, s: number, fv: number?): number
	local g = fv or f -- période verticale (motif étiré si différente de f)
	local x, y = u * f, v * g
	local i, j = math.floor(x), math.floor(y)
	local a, b = x - i, y - j
	a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
	local i0, i1, j0, j1 = i % f, (i + 1) % f, j % g, (j + 1) % g
	local haut = hachage(i0, j0, s) + (hachage(i1, j0, s) - hachage(i0, j0, s)) * a
	local bas = hachage(i0, j1, s) + (hachage(i1, j1, s) - hachage(i0, j1, s)) * a
	return haut + (bas - haut) * b
end

local function fractal(u: number, v: number, f: number, s: number): number
	local total, ampli, somme = 0, 1, 0
	for o = 0, 3 do
		total += bruit(u, v, f * 2 ^ o, s + o) * ampli
		somme += ampli
		ampli *= 0.55
	end
	return total / somme
end

local function lisse(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Chaque motif rend : hauteur 0..1, rouge, vert, bleu (0..1), rugosité 0..1.
type Motif = (u: number, v: number) -> (number, number, number, number, number)

-- Mur : blocs taillés en rangées décalées, joints creux, givre dans les creux.
local function murBlocs(u: number, v: number)
	local du = (fractal(u, v, 8, 11) - 0.5) * 0.025
	local dv = (fractal(u, v, 8, 17) - 0.5) * 0.025
	local y = ((v + dv) % 1) * 5
	local rang = math.floor(y)
	local x = ((u + du + hachage(rang, 3, 5) * 0.9) % 1) * 3
	local col = math.floor(x)
	local bx = math.min(x - col, 1 - (x - col)) / 3
	local by = math.min(y - rang, 1 - (y - rang)) / 5
	local bord = math.min(bx, by)
	local pierre = lisse(0.004, 0.022, bord)
	local grain = fractal(u, v, 32, 3)
	local bosse = fractal(u, v, 7, 29 + rang * 3 + col)
	local h = pierre * (0.55 + bosse * 0.35 + grain * 0.1)
	local teinte = 0.62 + hachage(rang, col, 9) * 0.22 + (grain - 0.5) * 0.3 + (bosse - 0.5) * 0.18
	local givre = lisse(0.52, 0.75, fractal(u, v, 6, 41)) * (1 - lisse(0.008, 0.05, bord))
	local l = 0.34 + (teinte - 0.34) * pierre
	l += (0.95 - l) * givre
	return h, l * 0.97, l * 0.99, l * 1.03, 0.92 - givre * 0.35
end

-- Sol : dalles irrégulières (cellules de Voronoï périodiques), neige tassée dans les fentes.
local function dallage(u: number, v: number)
	local N = 6
	local x = (u + (fractal(u, v, 12, 51) - 0.5) * 0.04) * N
	local y = (v + (fractal(u, v, 12, 57) - 0.5) * 0.04) * N
	local ci, cj = math.floor(x), math.floor(y)
	local d1, d2, id = 9, 9, 0
	for di = -1, 1 do
		for dj = -1, 1 do
			local i, j = ci + di, cj + dj
			local px = i + 0.15 + 0.7 * hachage(i % N, j % N, 61)
			local py = j + 0.15 + 0.7 * hachage(i % N, j % N, 67)
			local d = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
			if d < d1 then
				d1, d2, id = d, d1, (i % N) * 7 + j % N
			elseif d < d2 then
				d2 = d
			end
		end
	end
	local bord = d2 - d1
	local pierre = lisse(0.03, 0.2, bord)
	local grain = fractal(u, v, 32, 71)
	local usure = fractal(u, v, 5, 73)
	local h = pierre * (0.6 + usure * 0.3 + grain * 0.1)
	local l = 0.52 + hachage(id, 1, 77) * 0.22 + (grain - 0.5) * 0.3 + (usure - 0.5) * 0.2
	local neige = (1 - lisse(0.02, 0.14, bord)) * lisse(0.3, 0.55, fractal(u, v, 4, 79))
	l = 0.28 + (l - 0.28) * pierre
	l += (0.96 - l) * neige
	return h, l * 0.96, l * 0.99, l * 1.04, 0.85 - neige * 0.25
end

-- Bois : planches verticales, veines étirées, fissures sombres.
local function planches(u: number, v: number)
	local N = 6
	local x = u * N
	local p = math.floor(x)
	local bord = math.min(x - p, 1 - (x - p)) / N
	local ondule = fractal(u, v, 4, 83 + p) * 3
	local veine = 0.5 + 0.5 * math.sin((u * 46 + ondule) * math.pi * 2)
	local fibre = bruit(u, v, 64, 89, 8) * 0.5 + fractal(u, v, 16, 91) * 0.5
	local fente = 1 - lisse(0.01, 0.045, math.abs(bruit(u, v, 7, 97 + p) - 0.5))
	fente *= lisse(0.55, 0.8, bruit(u, v, 3, 101))
	local planche = lisse(0.002, 0.012, bord)
	local h = planche * (0.6 + veine * 0.2 + fibre * 0.2 - fente * 0.45)
	local l = 0.55 + hachage(p, 0, 103) * 0.2 + (veine - 0.5) * 0.18 + (fibre - 0.5) * 0.35 - fente * 0.3
	l = 0.2 + (l - 0.2) * planche
	return h, l * 1.04, l * 0.98, l * 0.9, 0.9
end

local function octet(x: number): number
	return math.floor(math.clamp(x, 0, 1) * 255 + 0.5)
end

local function image(tampon: buffer): EditableImage
	local img = AssetService:CreateEditableImage({ Size = Vector2.new(T, T) })
	img:WritePixelsBuffer(Vector2.zero, Vector2.new(T, T), tampon)
	return img
end

local function fabriquer(motif: Motif, relief: number)
	local hauteur = table.create(T * T, 0) :: { number }
	local couleur, rugosite, normale = buffer.create(T * T * 4), buffer.create(T * T * 4), buffer.create(T * T * 4)
	for y = 0, T - 1 do
		for x = 0, T - 1 do
			local h, r, g, b, rug = motif(x / T, y / T)
			local k = y * T + x
			hauteur[k + 1] = h
			buffer.writeu32(couleur, k * 4, octet(r) + octet(g) * 256 + octet(b) * 65536 + 0xFF000000)
			local c = octet(rug)
			buffer.writeu32(rugosite, k * 4, c + c * 256 + c * 65536 + 0xFF000000)
		end
		if y % 64 == 63 then
			task.wait()
		end
	end
	for y = 0, T - 1 do
		for x = 0, T - 1 do
			local dx = (hauteur[y * T + (x + 1) % T + 1] - hauteur[y * T + (x - 1) % T + 1]) * relief
			local dy = (hauteur[((y + 1) % T) * T + x + 1] - hauteur[((y - 1) % T) * T + x + 1]) * relief
			local n = Vector3.new(-dx, dy, 1).Unit -- convention OpenGL (celle de Roblox)
			buffer.writeu32(
				normale,
				(y * T + x) * 4,
				octet(n.X * 0.5 + 0.5) + octet(n.Y * 0.5 + 0.5) * 256 + octet(n.Z * 0.5 + 0.5) * 65536 + 0xFF000000
			)
		end
		if y % 64 == 63 then
			task.wait()
		end
	end
	return { ColorMapContent = image(couleur), NormalMapContent = image(normale), RoughnessMapContent = image(rugosite) }
end

local MATIERES = {
	{ nom = "GivrePierre", base = Enum.Material.Slate, motif = murBlocs, relief = 6, studs = 14 },
	{ nom = "GivreDallage", base = Enum.Material.Cobblestone, motif = dallage, relief = 5, studs = 16 },
	{ nom = "GivreBois", base = Enum.Material.Wood, motif = planches, relief = 4, studs = 9 },
}

local bilan = {}
for _, m in MATIERES do
	local ancienne = MaterialService:FindFirstChild(m.nom)
	if ancienne then
		assert(ancienne:GetAttribute("RenduArene"), m.nom .. " existe déjà et ne vient pas de ce script")
		ancienne:Destroy()
	end
	local variante = Instance.new("MaterialVariant")
	variante.Name = m.nom
	variante:SetAttribute("RenduArene", true)
	variante.BaseMaterial = m.base
	variante.StudsPerTile = m.studs
	variante.MaterialPattern = Enum.MaterialPattern.Regular
	local cible: any = variante
	if IMAGES[m.nom] then
		for propriete, id in IMAGES[m.nom] do
			cible[propriete] = Content.fromAssetId(id)
		end
	else
		for propriete, img in fabriquer(m.motif, m.relief) do
			if ENVOYER then
				local resultat, id = AssetService:CreateAssetAsync(img, Enum.AssetType.Image, {
					Name = m.nom .. " " .. propriete,
					Description = "Texture de l'arène de Givrecendre, générée par code",
				})
				assert(resultat == Enum.CreateAssetResult.Success, tostring(resultat) .. " " .. tostring(id))
				cible[propriete] = Content.fromAssetId(id)
				table.insert(bilan, m.nom .. " " .. propriete .. " = " .. tostring(id))
			else
				cible[propriete] = Content.fromObject(img)
			end
		end
	end
	variante.Parent = MaterialService
end

-- Pose sur l'arène (l'ancienne valeur est gardée en attribut pour le retrait).
local arene = workspace.Givrecendre.ArenaOgre
local parMateriau = {
	[Enum.Material.Cobblestone] = "GivrePierre",
	[Enum.Material.Slate] = "GivrePierre",
	[Enum.Material.Wood] = "GivreBois",
}
local posees = 0
for _, p in arene:GetDescendants() do
	if p:IsA("BasePart") and parMateriau[p.Material] then
		local nom = parMateriau[p.Material]
		if p:GetAttribute("MateriauAvant") == nil then
			p:SetAttribute("MateriauAvant", p.Material.Name)
			p:SetAttribute("VarianteAvant", p.MaterialVariant)
		end
		p.Material = if nom == "GivreBois" then Enum.Material.Wood else Enum.Material.Slate
		p.MaterialVariant = nom
		posees += 1
	end
end
-- Sol en terrain : seule la matière Cobblestone est remplacée (les murs ont leur propre variante).
local eclairage = game:GetService("Lighting")
if MaterialService:GetAttribute("DallageAvant") == nil then
	MaterialService:SetAttribute("DallageAvant", MaterialService:GetBaseMaterialOverride(Enum.Material.Cobblestone))
end
if eclairage:GetAttribute("StyleAvant") == nil then
	eclairage:SetAttribute("StyleAvant", eclairage.LightingStyle.Name)
end
MaterialService:SetBaseMaterialOverride(Enum.Material.Cobblestone, "GivreDallage")
eclairage.LightingStyle = Enum.LightingStyle.Realistic
table.insert(bilan, "pièces habillées : " .. posees)
return table.concat(bilan, "\n")
