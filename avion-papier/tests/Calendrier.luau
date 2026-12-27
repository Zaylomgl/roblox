local E = require("./Essais")
local P = require("../src/Partage/Profil")
local R = require("../src/Partage/Regles")
local test, egal, succes, refus = E.test, E.egal, E.succes, E.refus
local function zero()
	return 0
end
test("Série de sept jours UTC, retour au premier jour, rupture et refus du doublon", function()
	local p = P.nouveau(0)
	succes(R.reclamerQuotidien(p, 86399, E.hasard))
	refus(p, "deja_reclame", R.reclamerQuotidien, 86399, E.hasard)
	for i = 1, 6 do
		succes(R.reclamerQuotidien(p, i * 86400, E.hasard))
		egal(p.quotidien.serie, i + 1)
	end
	egal(p.volsChance, 15)
	egal(p.enclos[1].taille, "grand")
	egal(p.enclos[2].mutation, "doree")
	succes(R.reclamerQuotidien(p, 7 * 86400, E.hasard))
	egal(p.quotidien.serie, 1)
	succes(R.reclamerQuotidien(p, 8 * 86400, E.hasard))
	succes(R.reclamerQuotidien(p, 10 * 86400, E.hasard))
	egal(p.quotidien.serie, 1)
	refus(p, "heure_invalide", R.reclamerQuotidien, math.huge, E.hasard)
end)
test("Paliers exacts, géant de la meilleure zone et nouvelle session", function()
	local p = P.nouveau(0)
	p.meilleureDistance = 400
	refus(p, "id_inconnu", R.reclamerPalier, 5, 2000, E.hasard)
	refus(p, "nombre_invalide", R.reclamerPalier, 1, math.huge, E.hasard)
	refus(p, "hasard_invalide", R.reclamerPalier, 3, 1200, nil)
	for i, t in ipairs({ 300, 600, 1200, 1800 }) do
		refus(p, "trop_tot", R.reclamerPalier, i, t - 1, E.hasard)
		succes(R.reclamerPalier(p, i, t, E.hasard))
		refus(p, "deja_reclame", R.reclamerPalier, i, t, E.hasard)
	end
	egal(p.enclos[1].espece, "crabe")
	egal(p.enclos[1].taille, "geant")
	assert(p.index.crabe.geant and p.index.crabe.mutations.aucune, "Géant absent de l’index")
	egal(p.argent, 5500)
	egal(p.volsChance, 5)
	local retour = P.migrer(p, 2000)
	egal(next(retour.paliers), nil)
	refus(retour, "trop_tot", R.reclamerPalier, 1, 0, E.hasard)
end)
test("Trois quêtes distinctes et stables, distance cumulée, précision et réclamation unique", function()
	local p = P.nouveau(0)
	local liste = succes(R.quetesDuJour(p, 0, zero))
	egal(#liste, 3)
	egal(liste[1].id, "envol")
	egal(liste[2].id, "voyage")
	egal(liste[3].id, "precision")
	E.identique(liste, succes(R.quetesDuJour(p, 1, E.hasard)))
	refus(p, "id_inconnu", R.reclamerQuete, "intrus")
	refus(p, "quete_incomplete", R.reclamerQuete, "envol")
	for i = 1, 62 do
		local t = succes(R.preparerLancer(p, 1))
		succes(R.atterrir(p, t, 0, E.hasard, i))
	end
	for _, q in ipairs(liste) do
		succes(R.reclamerQuete(p, q.id))
		refus(p, "deja_reclame", R.reclamerQuete, q.id)
	end
	local retour = P.migrer(p, 100)
	E.identique(retour.quetes, p.quetes)
	refus(retour, "deja_reclame", R.reclamerQuete, "envol")
	succes(R.avancer(retour, 86400))
	refus(retour, "heure_invalide", R.reclamerQuete, "envol")
	succes(R.quetesDuJour(retour, 86400, zero))
	refus(retour, "quete_incomplete", R.reclamerQuete, "envol")
end)
test("Quêtes espèces distinctes du jour et argent même après une découverte passée", function()
	local p = P.nouveau(0)
	local function haut()
		return 0.99
	end
	succes(R.quetesDuJour(p, 0, haut))
	for i, n in ipairs({ 0.1, 0.1, 0.4, 0.7, 0.9 }) do
		local t = succes(R.preparerLancer(p, 1))
		succes(R.atterrir(p, t, 0, function()
			return n
		end, i))
		if i == 2 then
			egal(p.quetes.liste[3].progres, 1)
		end
	end
	succes(R.reclamerQuete(p, "collection"))
	p.tirelire = 10000
	succes(R.collecter(p))
	succes(R.reclamerQuete(p, "fortune"))
	refus(p, "quete_incomplete", R.reclamerQuete, "pilote")
	refus(p, "hasard_invalide", R.quetesDuJour, 86400, function()
		return 0 / 0
	end)
end)
test("Code limité à une utilisation, conservé par migration", function()
	local p = P.nouveau(0)
	refus(p, "code_inconnu", R.utiliserCode, "FAUX")
	refus(p, "code_inconnu", R.utiliserCode, {})
	egal(succes(R.utiliserCode(p, "PAPER")), 3)
	refus(p, "deja_reclame", R.utiliserCode, "PAPER")
	refus(P.migrer(p, 0), "deja_reclame", R.utiliserCode, "PAPER")
end)
return true
