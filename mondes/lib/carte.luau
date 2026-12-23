--[[
	Carte d'un monde, calculée à la construction : le jeu n'a plus qu'à l'afficher.
	Chaque ligne est une suite de couleurs « rrvvbb » ; l'écran en fait des bandes dégradées
	(aucune image à téléverser, aucun réglage Roblox à activer).
]]

local C = { LIGNES = 72, COLONNES = 69 }

-- Teintes moyennes des matériaux de Terrain quand la définition ne les change pas.
local TEINTES = {
	Grass = { 106, 127, 63 },
	LeafyGrass = { 96, 118, 58 },
	Slate = { 100, 108, 112 },
	Rock = { 112, 112, 112 },
	Sand = { 196, 178, 130 },
	Sandstone = { 168, 106, 78 },
	Snow = { 226, 230, 240 },
	Glacier = { 150, 200, 232 },
	Ice = { 160, 206, 230 },
	Mud = { 74, 60, 48 },
	Basalt = { 52, 52, 58 },
	Ground = { 116, 100, 70 },
	CrackedLava = { 232, 120, 60 },
	Asphalt = { 96, 98, 100 },
	Cobblestone = { 150, 142, 118 },
	Salt = { 206, 200, 190 },
	Limestone = { 206, 190, 164 },
	Pavement = { 160, 160, 154 },
	Concrete = { 150, 148, 142 },
	WoodPlanks = { 146, 116, 84 },
}

local function hexa(c, k)
	local function v(n)
		return math.clamp(math.floor(c[n] * k + 0.5), 0, 255)
	end
	return string.format("%02x%02x%02x", v(1), v(2), v(3))
end

-- Couleur vue du ciel en (x, z), éclairée du nord-ouest comme sur une vraie carte.
local function couleur(R, x, z)
	local def = R.def
	local h, nx, ny, nz, matiere = R.surface(x, z)
	if not h then
		local fond = (R.niveauEau(x, z) or 0) - R.hauteur(x, z)
		local eau = def.eau and def.eau.couleur or { 40, 92, 120 }
		return eau, 1.25 - 0.55 * math.clamp(fond / 50, 0, 1)
	end
	local c = def.couleurs and def.couleurs[matiere] or TEINTES[matiere] or { 128, 128, 128 }
	local lumiere = (-0.55 * nx - 0.55 * nz) + 0.75 * ny
	-- forêts : plus sombres
	local densite = if def.foret then (def.foret(x, z, h, math.sqrt(math.max(0, 1 / ny ^ 2 - 1)), R.N)) or 0 else 0
	return c, (0.42 + 0.8 * math.clamp(lumiere, 0, 1)) * (1 - 0.3 * densite)
end

-- Source d'un ModuleScript : { taille, lignes = {…}, lieux = { cle = { x, y, z, r } } }.
function C.source(R): string
	local cote = R.def.taille
	local lignes = {}
	for i = 1, C.LIGNES do
		local z = ((i - 0.5) / C.LIGNES - 0.5) * cote
		local ligne = table.create(C.COLONNES)
		for j = 1, C.COLONNES do
			local x = ((j - 1) / (C.COLONNES - 1) - 0.5) * (cote - 8)
			ligne[j] = hexa(couleur(R, x, z))
		end
		lignes[i] = `\t\t"{table.concat(ligne)}",`
	end
	local lieux = {}
	for _, l in R.def.lieux do
		table.insert(
			lieux,
			string.format("\t\t%s = { x = %.1f, y = %.1f, z = %.1f, r = %d },", l.cle, l.x, l.y, l.z, l.r)
		)
	end
	return `-- Fabriqué par mondes/lib/carte.luau : ne pas modifier à la main.\nreturn \{\n\ttaille = {cote},\n\tlignes = \{\n{table.concat(
		lignes,
		"\n"
	)}\n\t},\n\tlieux = \{\n{table.concat(lieux, "\n")}\n\t},\n}\n`
end

return C
