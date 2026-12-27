--[[
	Palette et ambiance de chaque zone (identifiants de Catalogue.ZONES).
	Le serveur s'en sert pour bâtir le monde, le client pour changer la lumière
	selon la zone survolée et pour colorer l'interface.
]]

local function rgb(hex: number): Color3
	return Color3.fromRGB(bit32.rshift(hex, 16), bit32.band(bit32.rshift(hex, 8), 255), bit32.band(hex, 255))
end

local Ambiances = {}

Ambiances.ZONES = {
	prairie = {
		sol = rgb(0x8FD46B),
		matiere = Enum.Material.Grass,
		accent = rgb(0xFFD94A),
		bord = rgb(0x6FBF5A),
		ciel = rgb(0xBFE4FF),
		brume = rgb(0xE8F6FF),
		heure = 13.5,
		teinte = rgb(0xFFFFFF),
		densite = 0.28,
	},
	foret = {
		sol = rgb(0x4F9B4A),
		matiere = Enum.Material.LeafyGrass,
		accent = rgb(0x7BD88F),
		bord = rgb(0x2F6B3A),
		ciel = rgb(0xA8DDB8),
		brume = rgb(0xD4F2DC),
		heure = 15,
		teinte = rgb(0xF0FFEC),
		densite = 0.36,
	},
	lagon = {
		sol = rgb(0xF2DFA8),
		matiere = Enum.Material.Sand,
		accent = rgb(0x3CC4E8),
		bord = rgb(0x3CC4E8),
		ciel = rgb(0x9BE4F7),
		brume = rgb(0xDFF8FF),
		heure = 12.5,
		teinte = rgb(0xF2FFFF),
		densite = 0.24,
	},
	canyon = {
		sol = rgb(0xE09A5A),
		matiere = Enum.Material.Sandstone,
		accent = rgb(0xF2622E),
		bord = rgb(0xC2703C),
		ciel = rgb(0xFFD9A8),
		brume = rgb(0xFFE9CC),
		heure = 16.5,
		teinte = rgb(0xFFF2E0),
		densite = 0.34,
	},
	glacier = {
		sol = rgb(0xF2F8FC),
		matiere = Enum.Material.Snow,
		accent = rgb(0x8AD4F2),
		bord = rgb(0xBFE0F2),
		ciel = rgb(0xD4ECFF),
		brume = rgb(0xF4FAFF),
		heure = 11,
		teinte = rgb(0xECF6FF),
		densite = 0.4,
	},
	volcan = {
		sol = rgb(0x3A3238),
		matiere = Enum.Material.Basalt,
		accent = rgb(0xFF7A2E),
		bord = rgb(0x2A2428),
		ciel = rgb(0xF2946B),
		brume = rgb(0x8A5A4A),
		heure = 17.8,
		teinte = rgb(0xFFE4D0),
		densite = 0.46,
	},
	nuages = {
		sol = rgb(0xFFF6FA),
		matiere = Enum.Material.SmoothPlastic,
		accent = rgb(0xF7B8D8),
		bord = rgb(0xFFFFFF),
		ciel = rgb(0xF7C8E8),
		brume = rgb(0xFFF0F8),
		heure = 6.4,
		teinte = rgb(0xFFF4FA),
		densite = 0.3,
	},
	espace = {
		sol = rgb(0x4A3F6B),
		matiere = Enum.Material.Slate,
		accent = rgb(0x8AE8F2),
		bord = rgb(0x2E2850),
		ciel = rgb(0x1F1A3A),
		brume = rgb(0x2E2850),
		heure = 0.5,
		teinte = rgb(0xE4E0FF),
		densite = 0.2,
	},
}

Ambiances.RARETES_SECOURS = Color3.fromRGB(200, 200, 200)

-- Couleur {r,g,b} du catalogue → Color3
function Ambiances.couleur(c): Color3
	if typeof(c) == "Color3" then
		return c
	end
	if type(c) == "table" then
		return Color3.fromRGB(c[1] or 255, c[2] or 255, c[3] or 255)
	end
	return Ambiances.RARETES_SECOURS
end

function Ambiances.de(zoneId: string)
	return Ambiances.ZONES[zoneId] or Ambiances.ZONES.prairie
end

-- Géométrie commune du monde (le serveur bâtit, le client vole).
Ambiances.MONDE = {
	demiLargeur = 260, -- le parcours va de X = -260 à X = +260
	terrains = 6,
	pasTerrain = 60, -- écart entre deux terrains le long de X
	largeurTerrain = 50,
	profondeurTerrain = 78, -- le terrain va de Z = -78 à Z = 0
	zPasDeTir = -9,
	hauteurPasDeTir = 3,
	longueurMax = 6600,
}

-- Durée d'un vol selon la distance atteinte : 3,6 s à 90 studs, 11,6 s à 1 400, 14 s au plus.
function Ambiances.dureeVol(distance: number): number
	return 2.5 + 11.5 * (1 - math.exp(-math.max(0, distance) / 900))
end

function Ambiances.xTerrain(indice: number): number
	local m = Ambiances.MONDE
	return (indice - (m.terrains + 1) / 2) * m.pasTerrain
end

return Ambiances
