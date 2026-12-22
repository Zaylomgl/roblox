--[[
	Fabrique un nouveau monde : lune run mondes/fabriquer [--mode=] [--paysage=] [--relief=]
	                                                      [--graine=] [--nom=] [--choix=12] [--liste]
	                                                      [--ailleurs=nom,nom]
	Sans option, prend un mode que les joueurs réclament (fabrique/demande.luau) dans un paysage peu vu
	(fabrique/choisir.luau), compose `choix` mondes à partir de graines qui se suivent et garde le plus
	beau. Avec --graine, refait exactement ce monde-là. --nom d'un monde déjà fabriqué : le refait avec
	d'autres graines, même idée, même paysage, même titre. --ailleurs : mondes à ne pas refaire bien
	qu'ils ne soient pas dans le dépôt (pull requests en attente). Écrit mondes/definitions/<nom>.luau
	et affiche son nom sur la dernière ligne. La suite (vérifier, dessiner, écrire la page) :
	mondes/nouveau-monde.sh.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")

local choisir = require("./fabrique/choisir")
local composer = require("./fabrique/composer")
local demande = require("./fabrique/demande")

local o = {}
for _, a in process.args do
	local cle, valeur = string.match(a, "^%-%-(%a+)=(.+)$")
	if a == "--liste" then
		cle, valeur = "liste", "oui"
	end
	assert(cle, `option inconnue : {a}`)
	o[cle] = valeur
end

local connus, ancien = choisir.connus(o.nom, string.split(o.ailleurs or "", ","))
local mots = {}
for _, m in composer.MODES do
	mots[m] = composer.mode(m).mots
end
local classements = demande.lire()
local mesures = demande.mesurer(classements.jeux, mots)
local parts = demande.parts(mesures)

if o.liste then
	if classements.releves > 0 then
		print(
			`Jeux « En pleine ascension », {classements.releves} relevés du {classements.debut} au {classements.fin} :`
		)
	end
	for _, m in composer.MODES do
		print(
			`  {composer.mode(m).nom} : {demande.compter(mesures[m].nombre)}, `
				.. `{math.round(parts[m] * 100)} % des prochains mondes ({table.concat(mesures[m].exemples, " · ")})`
		)
	end
	for _, p in composer.possibles() do
		print(`{p.mode} · {p.paysage}{if choisir.fait(connus, p.mode, p.paysage) then " (déjà fait)" else ""}`)
	end
	process.exit(0)
end

local prochain, raison = choisir.melange(connus, ancien, composer.possibles(), o.mode, o.paysage, parts)
if not prochain then
	print(raison)
	process.exit(1)
end
local titre = o.titre or (ancien and ancien.titre)
local mode, paysage = prochain.mode, prochain.paysage
local nom = o.nom or choisir.nom(connus, mode, paysage)
local graine = tonumber(o.graine) or os.time() * 61 % 1000000 -- une seconde plus tard, d'autres graines
local choix = if o.graine then 1 else tonumber(o.choix) or 12
local numero = if ancien then ancien.numero else choisir.numero(connus)
print(`{nom} : mode {mode}, paysage {paysage}, à partir de la graine {graine}`)
if classements.releves > 0 then
	local m = mesures[mode]
	print(
		`Pourquoi : idée « {composer.mode(mode).nom} », {demande.compter(m.nombre)} dans « En pleine ascension » `
			.. `({classements.releves} relevés des classements Roblox du {classements.debut} au {classements.fin})`
			.. (if m.exemples[1] then `, par exemple {table.concat(m.exemples, ", ")}.` else ".")
	)
end

local mieux, acceptes, debut = nil, 0, os.clock()
for k = 0, (if o.graine then 0 else choix * 5) do
	local r, refus = composer.composer({
		nom = nom,
		paysage = paysage,
		mode = mode,
		relief = o.relief,
		titre = titre or choisir.titre(connus, composer.titres(mode, paysage), graine + k),
		graine = graine + k,
		numero = numero,
	})
	if r then
		acceptes += 1
		print(`✔ graine {graine + k} ({r.def.fabrique.relief}) : beauté {string.format("%.2f", r.mesures.beaute)}`)
		if not mieux or r.mesures.beaute > mieux.mesures.beaute then
			mieux = r
		end
	else
		print(`✖ graine {graine + k} : {refus}`)
	end
	if acceptes >= choix then
		break
	end
end
if not mieux then
	print("Aucun monde acceptable : relancer, ou essayer un autre relief.")
	process.exit(1)
end

local m = mieux.mesures
fs.writeFile(`mondes/definitions/{nom}.luau`, mieux.source)
print(
	`→ {mieux.def.titre} : graine {mieux.def.graine}, relief {mieux.def.fabrique.relief}, {m.arbres} arbres, `
		.. `{m.grottes} grottes, {m.arches} arches, {m.sommets} sommets, {math.round(m.sentiers)} studs de sentiers `
		.. `dont {math.round(m.ponts * 100)} % de ponts ({string.format("%.0f s", os.clock() - debut)})`
)
print(`  photos : {table.concat(m.photos, ", ")}`)
print(nom)
