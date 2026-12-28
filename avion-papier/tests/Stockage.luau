local E = require("./Essais")
local S = require("../src/Serveur/Noyau/Sauvegarde")
local P = require("../src/Partage/Profil")
local R = require("../src/Partage/Regles")
local test, egal = E.test, E.egal
local function memoire()
	local m = { valeurs = {}, appels = 0, pannes = 0, heure = 0, pertes = 0 }
	function m:UpdateAsync(cle, transformer)
		self.appels += 1
		if self.pannes > 0 then
			self.pannes -= 1
			error("panne simulée")
		end
		if self.concurrence then
			transformer(E.copie(self.valeurs[cle]))
			self.valeurs[cle] = self.concurrence
			self.concurrence = nil
		end
		if self.suspendre then
			self.suspendre = false
			coroutine.yield()
		end
		local nouveau = transformer(E.copie(self.valeurs[cle]))
		if nouveau ~= nil then
			self.valeurs[cle] = E.copie(nouveau)
			if self.reponsePerdue then
				self.reponsePerdue = false
				error("réponse perdue")
			end
		end
		return nouveau
	end
	return m
end
local function service(m, id, options)
	local o = options or {}
	o.jobId = id
	o.maintenant = function()
		return m.heure
	end
	o.attendre = o.attendre or function(n)
		m.heure += n
	end
	o.perteVerrou = function()
		m.pertes += 1
	end
	o.dureeVerrou = 120
	o.essaisChargement = o.essaisChargement or 1
	return S.nouveau(m, o)
end
test("Sauvegarde historique, verrou exclusif et libération au départ", function()
	local m = memoire()
	local a, b = service(m, "a"), service(m, "b")
	local d, raison = a:charger("x")
	egal(d, nil)
	egal(raison, nil)
	egal(select(2, b:charger("x")), "verrouille")
	egal(select(2, a:charger("x")), "verrouille")
	assert(not b:sauvegarder("x", { argent = 10 }, true), "Écriture indûment acceptée")
	assert(a:sauvegarder("x", { argent = 12 }, true))
	egal(m.valeurs.x.verrou, nil)
	egal(b:charger("x").argent, 12)
	assert(not a:sauvegarder("x", { argent = 0 }, true), "Écriture indûment acceptée")
end)
test("Pannes transitoires et définitives au chargement et à l’écriture", function()
	local m = memoire()
	local a = service(m, "a", { essaisChargement = 3 })
	m.pannes = 3
	egal(select(2, a:charger("x")), "erreur")
	egal(m.appels, 3)
	assert(not a:sauvegarder("x", {}, false), "Écriture indûment acceptée")
	m.pannes = 2
	local p = assert(a:charger("x", P.migrer))
	egal(m.appels, 6)
	p.argent = 432
	m.pannes = 3
	assert(not a:sauvegarder("x", p, false), "Écriture indûment acceptée")
	egal(m.valeurs.x.donnees, nil)
	m.pannes = 2
	assert(a:sauvegarder("x", p, false))
	egal(m.valeurs.x.donnees.argent, 432)
	p.argent = 0
	egal(m.valeurs.x.donnees.argent, 432)
end)
test("Renouvellement périodique, expiration, reprise et refus tardif après libération", function()
	local m = memoire()
	local a, b = service(m, "a"), service(m, "b")
	local p = assert(a:charger("x", P.migrer))
	p.argent = 15
	m.heure = 80
	assert(a:periodique())
	egal(m.valeurs.x.verrou.heure, 80)
	m.heure = 150
	egal(select(2, b:charger("x")), "verrouille")
	m.heure = 201
	local q = assert(b:charger("x", P.migrer))
	egal(q.argent, 15)
	q.argent = 99
	assert(b:sauvegarder("x", q, true))
	assert(not a:sauvegarder("x", p, false), "Écriture indûment acceptée")
	egal(m.pertes, 1)
	egal(m.valeurs.x.donnees.argent, 99)
end)
test("UpdateAsync rappelé sur une version concurrente à la lecture et à l’écriture", function()
	local m = memoire()
	local a = service(m, "a")
	m.concurrence = { verrou = { jobId = "b", heure = 0 }, donnees = { argent = 1 } }
	egal(select(2, a:charger("x")), "verrouille")
	m.heure = 121
	local p = assert(a:charger("x", P.migrer))
	m.concurrence = { verrou = { jobId = "b", heure = 121 }, donnees = { argent = 2 } }
	assert(not a:sauvegarder("x", p, true), "Écriture indûment acceptée")
	egal(m.valeurs.x.donnees.argent, 2)
	egal(m.pertes, 1)
end)
test("Horloge injectée, sauvegarde automatique, arrêt et exclusion du vol et des paliers", function()
	local m = memoire()
	local fermer, boucle
	local a = service(m, "a", {
		periode = 30,
		aLaFermeture = function(f)
			fermer = f
		end,
		attendre = function(n)
			m.heure += n
			coroutine.yield()
		end,
		lancer = function(f)
			local fil = coroutine.create(f)
			if not boucle then
				boucle = fil
			end
			assert(coroutine.resume(fil))
		end,
	})
	local p = assert(a:charger("x", P.migrer))
	local q = assert(a:charger("y", P.migrer))
	E.succes(R.preparerLancer(p, 1))
	E.succes(R.reclamerPalier(p, 1, 300, E.hasard))
	assert(coroutine.resume(boucle))
	egal(m.valeurs.x.donnees.argent, 500)
	egal(m.valeurs.x.donnees.vol, nil)
	egal(m.valeurs.x.donnees.paliers, nil)
	p.argent = 10
	q.argent = 20
	fermer()
	egal(m.valeurs.x.donnees.argent, 10)
	egal(m.valeurs.y.donnees.argent, 20)
	egal(m.valeurs.x.verrou, nil)
	egal(m.valeurs.y.verrou, nil)
	egal(select(2, a:charger("z")), "ferme")
	assert(coroutine.resume(boucle))
	egal(coroutine.status(boucle), "dead")
end)
test("Fermeture pendant une écriture, dernier instantané conservé", function()
	local m = memoire()
	local a = service(m, "a", {
		attendre = function()
			coroutine.yield()
		end,
	})
	local p = assert(a:charger("x", P.migrer))
	p.argent = 1
	m.suspendre = true
	local fil = coroutine.create(function()
		assert(a:periodique())
	end)
	assert(coroutine.resume(fil))
	p.argent = 2
	local fin = coroutine.create(function()
		assert(a:fermer())
	end)
	assert(coroutine.resume(fin))
	assert(coroutine.resume(fil))
	egal(m.valeurs.x.donnees.argent, 1)
	assert(coroutine.resume(fin))
	egal(m.valeurs.x.donnees.argent, 2)
	egal(m.valeurs.x.verrou, nil)
end)
test("Protection des versions futures et échec du migrateur sans perte de la sauvegarde", function()
	local m = memoire()
	local a = service(m, "a")
	m.valeurs.x = { donnees = { version = 2, argent = 8 } }
	egal(select(2, a:charger("x", P.migrer)), "version_inconnue")
	egal(m.valeurs.x.verrou, nil)
	m.valeurs.x.donnees.version = 1
	egal(
		select(
			2,
			a:charger("x", function()
				error("migration refusée")
			end)
		),
		"migration_impossible"
	)
	egal(m.valeurs.x.donnees.argent, 8)
	egal(m.valeurs.x.verrou, nil)
end)

test("Départ en panne, libération différée au prochain passage périodique", function()
	local m = memoire()
	local a = service(m, "a")
	local p = assert(a:charger("x", P.migrer))
	p.argent = 87
	m.pannes = 3
	egal(a:sauvegarder("x", p, true), false)
	assert(m.valeurs.x.verrou, "Le départ en panne doit garder le verrou")
	egal(a:periodique(), true)
	egal(m.valeurs.x.verrou, nil)
	egal(m.valeurs.x.donnees.argent, 87)
end)
test("Réponse perdue après validation du départ, sans fausse perte de verrou", function()
	local m = memoire()
	local a = service(m, "a")
	local p = assert(a:charger("x", P.migrer))
	p.argent = 321
	m.reponsePerdue = true
	egal(a:sauvegarder("x", p, true), true)
	egal(m.valeurs.x.verrou, nil)
	egal(m.valeurs.x.donnees.argent, 321)
	egal(m.pertes, 0)
end)
test("Fermeture concurrente avec le chargement, aucun profil actif ni verrou oublié", function()
	local m = memoire()
	local a = service(m, "a", {
		attendre = function()
			coroutine.yield()
		end,
	})
	m.suspendre = true
	local lecture = coroutine.create(function()
		local donnees, raison = a:charger("x", P.migrer)
		egal(donnees, nil)
		egal(raison, "ferme")
	end)
	local fin = coroutine.create(function()
		egal(a:fermer(), true)
	end)
	assert(coroutine.resume(lecture))
	assert(coroutine.resume(fin))
	assert(coroutine.resume(lecture))
	assert(coroutine.resume(fin))
	egal(coroutine.status(fin), "dead")
	egal(m.valeurs.x.verrou, nil)
end)
test("Sauvegarde complète puis migration, hors ligne et réclamations persistantes", function()
	local m = memoire()
	local a, b = service(m, "a"), service(m, "b")
	local p = assert(a:charger("x", P.migrer))
	E.succes(R.quetesDuJour(p, 0, E.hasard))
	E.succes(R.reclamerQuotidien(p, 0, E.hasard))
	E.succes(R.utiliserCode(p, "PAPER"))
	local t = E.succes(R.preparerLancer(p, 1))
	E.succes(R.atterrir(p, t, 1, E.hasard, 25))
	egal(a:sauvegarder("x", p, true), true)
	m.heure = 325
	local retour = assert(b:charger("x", P.migrer))
	E.identique(p, retour)
	egal(E.succes(R.avancer(retour, m.heure, { horsLigne = true })), 3000)
	E.refus(retour, "deja_reclame", R.reclamerQuotidien, m.heure, E.hasard)
	E.refus(retour, "deja_reclame", R.utiliserCode, "PAPER")
end)

test("Une sauvegarde nettoie les espèces retirées et les finitions inconnues au chargement", function()
	local m = memoire()
	local a, b = service(m, "a"), service(m, "b")
	local p = assert(a:charger("x", P.migrer))
	p.enclos = {
		{ uid = 1, espece = "poney", taille = "normal", mutation = "aucune" },
		{ uid = 2, espece = "paon_eclipse", taille = "geant", mutation = "gaufree" },
	}
	p.sac = { { uid = 3, espece = "lapin", taille = "normal", mutation = "inconnue" } }
	p.index = { poney = true, lapin = { mutations = { inconnue = true } } }
	egal(a:sauvegarder("x", p, true), true)
	local retour = assert(b:charger("x", P.migrer))
	egal(#retour.enclos, 1)
	egal(retour.enclos[1].espece, "paon_eclipse")
	egal(retour.enclos[1].mutation, "gaufree")
	egal(retour.sac[1].mutation, "aucune")
	egal(retour.index.poney, nil)
	egal(retour.index.lapin.mutations.inconnue, nil)
	egal(retour.index.lapin.mutations.aucune, true)
end)

return true
