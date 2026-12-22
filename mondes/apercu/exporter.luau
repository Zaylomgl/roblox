--[[ Écrit le relief d'un monde pour l'aperçu : build/mondes/<nom>.bin et .json. ]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local monde = require("../lib/monde")

local nom = process.args[1]
local debut = os.clock()
local R = monde.relief(nom)
local def = R.def
fs.writeDir("build/mondes")

local morceaux, total = {}, 0
local remplacees = monde.remplacees(def)
for _, o in R.ordre(0, 0) do
	local b = R.bloc(o.i, o.j, monde.PALETTE, remplacees)
	local tampon = buffer.create(16 + b.nx * b.ny * b.nz * 2)
	buffer.writei32(tampon, 0, o.i)
	buffer.writei32(tampon, 4, o.j)
	buffer.writei32(tampon, 8, b.y / 4)
	buffer.writei32(tampon, 12, b.ny)
	local p = 16
	for a = 1, b.nx do
		local occX, matX = b.occupations[a], b.matieres[a]
		for k = 1, b.ny do
			local occ, mat = occX[k], matX[k]
			for c = 1, b.nz do
				buffer.writeu8(tampon, p, math.round(occ[c] * 255))
				buffer.writeu8(tampon, p + 1, mat[c])
				p += 2
			end
		end
	end
	total += b.nx * b.ny * b.nz
	table.insert(morceaux, buffer.tostring(tampon))
end
fs.writeFile(`build/mondes/{nom}.bin`, table.concat(morceaux))
local lieux = {}
for _, l in def.lieux do
	table.insert(lieux, { cle = l.cle, x = l.x, y = l.y, z = l.z, r = l.r })
end
fs.writeFile(
	`build/mondes/{nom}.json`,
	serde.encode("json", {
		matieres = monde.MATIERES,
		couleurs = def.couleurs,
		eau = def.eau,
		lumiere = def.lumiere,
		mer = def.mer,
		taille = def.taille,
		lieux = lieux,
		vues = def.vues,
		photos = def.photos,
		graine = def.graine,
	})
)
print(`{nom} : {string.format("%.1f", total / 1e6)} M voxels en {string.format("%.1f", os.clock() - debut)} s`)
