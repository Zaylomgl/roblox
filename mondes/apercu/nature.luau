--[[
	Écrit la nature d'un monde pour l'aperçu : build/mondes/<nom>-nature.bin et .json.
	Arguments : <nom> x1,z1,x2,z2… (points autour desquels semer le sous-bois).
	Avec « tout », rochers et fougères du monde entier, sans l'herbe (visite sur téléphone).
	Avec PLANCHE="x,z", tous les modèles du monde rangés en lignes à cet endroit, et rien d'autre
	(PLANCHE_DE="flore,bambou" : seulement ceux dont le nom commence ainsi).
	Ce sont les mêmes textures, modèles et emplacements que dans le jeu.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local monde = require("../lib/monde")

local nom = process.args[1]
local Nature = monde.Nature
local R = monde.relief(nom)
local def = R.def
if process.env.PLANCHE then -- toute la flore, même celle que ce monde n'utilise pas
	def.nature = def.nature or {}
	def.nature.flore = {}
	for cle in Nature.FLORE do
		table.insert(def.nature.flore, { cle, {} })
	end
	for cle in Nature.ESSENCES do
		def.especes["type_" .. cle] = { essence = cle }
	end
end
local cat = Nature.catalogue(def)

local blocs, position = {}, 0
local function ranger(b: buffer)
	local debut = position
	table.insert(blocs, buffer.tostring(b))
	position += buffer.len(b)
	return debut
end
local function flottants(t, entiers: boolean?)
	local b = buffer.create(#t * 4)
	for i, v in t do
		if entiers then
			buffer.writeu32(b, (i - 1) * 4, v - 1)
		else
			buffer.writef32(b, (i - 1) * 4, v)
		end
	end
	return { debut = ranger(b), nb = #t }
end

local textures, modeles = {}, {}
for cle, t in cat.textures do
	local x = Nature.texture(t)
	textures[cle] = {
		cote = x.cote,
		couleur = ranger(x.couleur),
		normale = if x.normale then ranger(x.normale) else nil,
		decoupe = x.decoupe == true,
	}
end
for cle, m in cat.modeles do
	local niveaux = {}
	for detail = 1, 3 do
		local parties = {}
		for _, p in Nature.modele(m, detail) do
			table.insert(parties, {
				texture = p.texture,
				p = flottants(p.p),
				n = flottants(p.n),
				u = flottants(p.u),
				c = flottants(p.c),
				t = flottants(p.t, true),
			})
		end
		niveaux[detail] = parties
	end
	modeles[cle] = niveaux
end

local instances = {} -- { modele, x, y, z, tour, échelle horizontale, échelle verticale, nx, ny, nz }
local remplacees = monde.remplacees(def)
local arbresPoses = R.arbres(-R.demi, -R.demi, R.demi, R.demi)
if fs.isFile(`build/mondes/{nom}-rue.json`) then
	for _, a in serde.decode("json", fs.readFile(`build/mondes/{nom}-rue.json`)) do
		table.insert(arbresPoses, R.arbreDeRue(a[1], a[2], a[3], a[4]))
	end
end
for _, a in arbresPoses do
	if remplacees[a.espece] then
		local m, ex, ey = Nature.arbre(def, cat, a)
		table.insert(instances, { m, a.x, a.y, a.z, a.tour, ex, ey, 0, 1, 0 })
	end
end
local arbres = #instances
local faits = {}
-- Imitation de l'herbe animée que Roblox ajoute lui-même sur le matériau « Grass »
-- (Terrain.Decoration) : pas des objets du jeu, seulement un effet du moteur.
local function herbeRoblox(i, j)
	local h = Nature.suite(i * 4096 + j)
	for _ = 1, 230 do
		local x, z = (i + h()) * Nature.CARREAU, (j + h()) * Nature.CARREAU
		local y, nx, ny, nz, matiere = R.surface(x, z)
		if y and matiere == "Grass" then
			local e = h(0.42, 0.7)
			table.insert(instances, { "touffe", x, y, z, h(0, 6.28), e * 1.25, e * 0.8, nx, ny, nz })
		end
	end
end
if fs.isFile(`build/mondes/{nom}-emprises.txt`) then
	def.emprises = Nature.emprises(fs.readFile(`build/mondes/{nom}-emprises.txt`))
end
def.passages = R.passages()
-- Comme dans le jeu, rien ne pousse sous une construction : pièces écrites par construire --pieces.
local couvert = {}
if fs.isFile(`build/mondes/{nom}-pieces.json`) then
	for _, p in serde.decode("json", fs.readFile(`build/mondes/{nom}-pieces.json`)) do
		local s, c = p.s, p.c
		if s[1] > 2.5 and s[3] > 2.5 and c[8] > 0.9 then -- posée à plat
			for a = -s[1] / 2, s[1] / 2, 0.8 do
				for b = -s[3] / 2, s[3] / 2, 0.8 do
					local x, z = c[1] + c[4] * a + c[6] * b, c[3] + c[10] * a + c[12] * b
					couvert[math.floor(x) * 8192 + math.floor(z)] = true
				end
			end
		end
	end
end
local function surface(x, z)
	if couvert[math.floor(x) * 8192 + math.floor(z)] then
		return nil
	end
	return R.surface(x, z)
end
local tout = process.args[2] == "tout"
if tout then
	local n = R.demi // Nature.CARREAU
	for i = -n, n - 1 do
		for j = -n, n - 1 do
			for _, s in Nature.semis(def, cat, i, j, surface) do
				if s.modele ~= "touffe" and s.modele ~= "fleurs" then
					table.insert(instances, { s.modele, s.x, s.y, s.z, s.tour, s.echelle, s.echelle, s.nx, s.ny, s.nz })
				end
			end
		end
	end
end
local rayon = 5 -- carreaux de 32 studs autour de chaque point
for _, paire in string.split(if tout then "" else process.args[2] or "", ";") do
	local xz = string.split(paire, ",")
	local x, z = tonumber(xz[1]), tonumber(xz[2])
	if x and z then
		local ci, cj = math.floor(x / Nature.CARREAU), math.floor(z / Nature.CARREAU)
		for i = ci - rayon, ci + rayon do
			for j = cj - rayon, cj + rayon do
				local k = i * 4096 + j
				if not faits[k] then
					faits[k] = true
					if math.abs(i - ci) < 4 and math.abs(j - cj) < 4 then
						herbeRoblox(i, j)
					end
					for _, s in Nature.semis(def, cat, i, j, surface) do
						table.insert(
							instances,
							{ s.modele, s.x, s.y, s.z, s.tour, s.echelle, s.echelle, s.nx, s.ny, s.nz }
						)
					end
				end
			end
		end
	end
end
local planche = process.env.PLANCHE
if planche then
	local x0, z0 = string.match(planche, "^(.-),(.*)$")
	local filtres = string.split(process.env.PLANCHE_DE or "", ",")
	local noms = {}
	for cle in cat.modeles do
		for _, f in filtres do
			if string.sub(cle, 1, #f) == f and not table.find(noms, cle) then
				table.insert(noms, cle)
			end
		end
	end
	table.sort(noms)
	instances = {}
	local par = math.ceil(math.sqrt(#noms * 1.8))
	local pas = tonumber(process.env.PLANCHE_PAS or "9")
	for i, cle in noms do
		local x = tonumber(x0) + ((i - 1) % par - (par - 1) / 2) * pas
		local z = tonumber(z0) + (i - 1) // par * pas
		table.insert(instances, { cle, x, (R.surface(x, z)) or 0, z, 0.4, 1, 1, 0, 1, 0 })
	end
	arbres = 0
	print(table.concat(noms, " "))
end
local sortie = if tout then `build/visite/{nom}-nature` else `build/mondes/{nom}-nature`
fs.writeFile(`{sortie}.bin`, table.concat(blocs))
fs.writeFile(
	`{sortie}.json`,
	serde.encode(
		"json",
		{ textures = textures, modeles = modeles, instances = instances, distances = Nature.DISTANCES }
	)
)
print(`{nom} : {arbres} arbres, {#instances - arbres} plantes et rochers`)
