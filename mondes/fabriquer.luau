--[[
	Fabrique un nouveau monde : lune run mondes/fabriquer [--mode=] [--paysage=] [--relief=]
	                                                      [--graine=] [--nom=] [--essais=20]
	Sans option, choisit le mode et le paysage les moins récents. Écrit mondes/definitions/<nom>.luau
	et affiche son nom sur la dernière ligne. La suite (vérifier, dessiner, relire) : nouveau-monde.sh.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")

local composer = require("./fabrique/composer")

local o = {}
for _, a in process.args do
	local cle, valeur = string.match(a, "^%-%-(%a+)=(.+)$")
	assert(cle, `option inconnue : {a}`)
	o[cle] = valeur
end

local paysage, mode = o.paysage, o.mode or "exploration"
local graine = tonumber(o.graine) or 1
local essais = if o.graine then 1 else tonumber(o.essais) or 20
local nom = o.nom or `{paysage}-{mode}`

for k = 0, essais - 1 do
	local debut = os.clock()
	local r, raison = composer.composer({
		nom = nom,
		paysage = paysage,
		mode = mode,
		relief = o.relief,
		graine = graine + k,
	})
	local duree = string.format("%.1f s", os.clock() - debut)
	if r then
		local m = r.mesures
		fs.writeFile(`mondes/definitions/{nom}.luau`, r.source)
		print(
			`✔ graine {graine + k} ({r.def.fabrique.relief}, {duree}) : {r.def.titre}, photo {string.format(
				"%.2f",
				m.photo
			)}, `
				.. `{m.arbres} arbres, {m.grottes} grottes, {m.arches} arches, {m.sommets} sommets, `
				.. `sentiers {math.round(m.sentiers)} studs dont {math.round(m.ponts * 100)} % de ponts`
		)
		print(`  photos : {table.concat(m.photos, ", ")}`)
		print(nom)
		return
	end
	print(`✖ graine {graine + k} ({duree}) : {raison}`)
end
process.exit(1)
