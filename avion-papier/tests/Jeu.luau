local E = require("./Essais")
local C = require("../src/Partage/Catalogue")
local F = require("../src/Partage/Formules")
local P = require("../src/Partage/Profil")
local R = require("../src/Partage/Regles")
local test, egal, succes, refus = E.test, E.egal, E.succes, E.refus
local function voler(p, qualite, anneaux, instant, rng, contexte)
	local ticket = succes(R.preparerLancer(p, qualite, contexte))
	return succes(R.atterrir(p, ticket, anneaux, rng or E.hasard, instant, contexte))
end
test("Atterrissage, record, première découverte et collecte automatique sans rétroactivité", function()
	local p = P.nouveau(0)
	local v = voler(p, 1, 0, 25)
	egal(v.zone, "prairie")
	egal(v.destination, "enclos")
	egal(v.rarete, "commun")
	egal(v.creature.uid, 1)
	egal(v.encaisse, 0)
	assert(v.record and v.nouvelleEspece, "Première découverte manquante")
	v.creature.uid = 999
	egal(p.enclos[1].uid, 1)
	local second = voler(p, 0.95, 0, 50)
	assert(not second.record and not second.nouvelleEspece, "Découverte dupliquée")
	egal(p.perfects, 1)
	egal(p.lancers, 2)
	egal(second.encaisse, 250)
	egal(second.vente, 0)
	egal(p.argent, 250)
	egal(p.argentTotal, 250)
	egal(p.tirelire, 0)
end)
test("Qualité et anneaux bornés, y compris au-delà du maximum annoncé", function()
	local p = P.nouveau(0)
	local ticket = succes(R.preparerLancer(p, 50))
	egal(ticket.anneauxMax, F.anneauxMax(ticket.distanceBase))
	local vol = succes(R.atterrir(p, ticket, 1e15, E.hasard, 1))
	egal(vol.distance, F.distance(0, "fleche", 0, 1, ticket.anneauxMax))
	egal(voler(p, -1, -50, 2).distance, F.distance(0, "fleche", 0, 0, 0))
	egal(voler(p, 1, 1.9, 3).distance, F.distance(0, "fleche", 0, 1, 1))
end)
test("Vol unique, annulation et refus sans mutation des tickets étrangers, copiés ou réutilisés", function()
	local p = P.nouveau(0)
	local t = succes(R.preparerLancer(p, 1))
	refus(p, "vol_en_cours", R.preparerLancer, 1)
	refus(p, "vol_en_cours", R.renaitre)
	refus(p, "vol_en_cours", R.entrainer, 5)
	refus(p, "lancer_invalide", R.atterrir, table.clone(t), 1, E.hasard, 1)
	local autre = P.nouveau(0)
	refus(autre, "lancer_invalide", R.atterrir, t, 1, E.hasard, 1)
	succes(R.annulerLancer(p))
	refus(p, "lancer_invalide", R.annulerLancer)
	local suivant = succes(R.preparerLancer(p, 1))
	refus(p, "lancer_invalide", R.atterrir, t, 1, E.hasard, 1)
	refus(p, "hasard_invalide", R.atterrir, suivant, 1, function()
		return 1
	end, 1)
	succes(R.atterrir(p, suivant, 1, E.hasard, 1))
	refus(p, "lancer_invalide", R.atterrir, suivant, 1, E.hasard, 1)
end)
test("Événements et avion figés au départ, bonus de chance dépensé au retour", function()
	local p = P.nouveau(0)
	local t = succes(R.preparerLancer(p, 1, { evenement = "tailwind" }))
	p.argent = C.AVION_PAR_ID.cahier.prix
	succes(R.acheterAvion(p, "cahier"))
	egal(succes(R.atterrir(p, t, 0, E.hasard, 1)).distance, 123)
	local function valeur()
		return 0.82
	end
	egal(voler(p, 1, 0, 2, valeur, { evenement = "lucky_skies" }).rarete, "rare")
	succes(R.utiliserCode(p, "PAPER"))
	succes(R.preparerLancer(p, 1))
	succes(R.annulerLancer(p))
	egal(p.volsChance, 3)
	egal(voler(p, 1, 0, 3, valeur).rarete, "rare")
	egal(p.volsChance, 2)
end)
test("Sept événements, un appel au hasard et 100 % de chances", function()
	local ordre = C.EVENEMENTS.ordre
	local chances = { 0.30, 0.25, 0.18, 0.12, 0.08, 0.05, 0.02 }
	egal(#ordre, #chances)
	egal(C.EVENEMENTS.intervalle, 600)
	egal(C.EVENEMENTS.duree, 60)
	for id in pairs(C.EVENEMENTS.parId) do
		assert(table.find(ordre, id), id)
	end
	local cumul = 0
	for i, id in ipairs(ordre) do
		local chance = chances[i]
		egal(C.EVENEMENTS.parId[id].chance, chance)
		local appels = 0
		egal(
			R.tirerEvenement(function()
				appels += 1
				return cumul + chance / 2
			end),
			id
		)
		egal(appels, 1)
		cumul += chance
	end
	assert(math.abs(cumul - 1) < 1e-10, "La somme des chances des événements doit faire 100 %")
	egal(R.tirerEvenement(nil), nil)
	egal(
		R.tirerEvenement(function()
			return 1
		end),
		nil
	)
end)
test("Chance, tailles et finitions suivent le billet même si l'événement change en vol", function()
	local function eclore(depart, arrivee)
		local p = P.nouveau(0)
		local billet = succes(R.preparerLancer(p, 1, { evenement = depart }))
		local valeurs = { 0.82, 0.99, 0.60 }
		return succes(R.atterrir(p, billet, 0, function()
			return table.remove(valeurs, 1)
		end, 10, { evenement = arrivee })).creature
	end
	egal(eclore("pattern_parade", "giant_breeze").mutation, "a_pois")
	egal(eclore("pattern_parade", "giant_breeze").taille, "grand")
	egal(eclore("giant_breeze", "pattern_parade").taille, "geant")
	egal(eclore("giant_breeze", "pattern_parade").mutation, "aucune")
	egal(eclore("celestial_eclipse", nil).espece, "cochon")
	egal(eclore(nil, "celestial_eclipse").espece, "mouton")
	egal(
		F.tirerCreature("prairie", 1, function()
			return 0.94
		end, "golden_hour").mutation,
		"doree"
	)
end)
test("Lucky Skies et Celestial Eclipse laissent intactes les plages de tirage Secret", function()
	for _, chance in ipairs({ 1, 2.5 }) do
		local liste = C.especesDe("espace")
		local total = 0
		for _, espece in ipairs(liste) do
			total += F.poids(espece, chance)
		end
		local avant = 0
		for _, espece in ipairs(liste) do
			local poids = F.poids(espece, chance)
			if espece.rarete == "secret" then
				for _, poidsTire in ipairs({ avant - 0.01, avant + 0.01, avant + poids - 0.01 }) do
					local function rng()
						return poidsTire / total
					end
					local normal = F.tirerCreature("espace", chance, rng).espece
					egal(normal == espece.id, poidsTire >= avant)
					for _, evenement in ipairs({ "lucky_skies", "celestial_eclipse" }) do
						egal(F.tirerCreature("espace", chance, rng, evenement).espece, normal)
					end
				end
			end
			avant += poids
		end
	end
end)
test("Revenus en ligne bornés au début et à la fin de chaque événement, jamais hors ligne", function()
	for evenement, revenu in pairs({ coin_shower = 25, golden_hour = 35, celestial_eclipse = 60 }) do
		local p = P.nouveau(90)
		voler(p, 1, 0, 90)
		voler(p, 1, 0, 90)
		local contexte = { evenement = evenement, debutEvenement = 100, finEvenement = 160 }
		egal(F.revenuTotal(p, contexte), revenu)
		egal(succes(R.avancer(p, 100, contexte)), 10 * 20)
		egal(succes(R.avancer(p, 130, contexte)), 30 * revenu)
		egal(succes(R.avancer(p, 170, contexte)), 30 * revenu + 10 * 20)
		egal(succes(R.avancer(p, 180, contexte)), 10 * 20)
		egal(succes(R.avancer(p, 185, { evenement = evenement })), 5 * 20)
		refus(p, "contexte_invalide", R.avancer, 190, { evenement = evenement, debutEvenement = 185 })
		refus(
			p,
			"contexte_invalide",
			R.avancer,
			190,
			{ evenement = evenement, debutEvenement = 190, finEvenement = 190 }
		)
		contexte.debutEvenement, contexte.finEvenement = 190, 250
		contexte.horsLigne, contexte.amis = true, 5
		egal(succes(R.avancer(p, 260, contexte)), 75 * 20)
	end
end)
test("Refus atomiques des nombres non finis, des tables client et des heures invalides", function()
	local p = P.nouveau(5)
	for _, n in ipairs({ 0 / 0, math.huge, -math.huge, {}, false, "0" }) do
		refus(p, "nombre_invalide", R.preparerLancer, n)
		refus(p, "nombre_invalide", R.entrainer, n)
		refus(p, "heure_invalide", R.avancer, n)
		refus(p, "id_inconnu", R.acheterAvion, n)
		refus(p, "id_inconnu", R.vendre, n)
		local t = succes(R.preparerLancer(p, 0.9))
		refus(p, "nombre_invalide", R.atterrir, t, n, E.hasard, 6)
		refus(p, "heure_invalide", R.atterrir, t, 0, E.hasard, n)
		succes(R.annulerLancer(p))
	end
	refus(p, "contexte_invalide", R.preparerLancer, 1, { evenement = "inconnu" })
	refus(p, "contexte_invalide", R.avancer, 6, { amis = math.huge })
	refus(p, "heure_invalide", R.avancer, 4)
	refus(p, "nombre_invalide", R.entrainer, 3601)
	refus(p, "nombre_invalide", R.entrainer, -1)
	refus(p, "id_inconnu", R.acheterAvion, string.rep("x", 500))
	refus(p, "filtre_invalide", R.vendreTout, table.create(10000, "lapin"))
end)
test("Hors ligne limité à huit heures, sans amis, sans double paiement au même instant", function()
	local p = P.nouveau(0)
	voler(p, 1, 0, 0)
	egal(succes(R.avancer(p, 86400, { horsLigne = true, amis = 5 })), 288000)
	egal(p.dernierPassage, 86400)
	egal(succes(R.avancer(p, 86400, { horsLigne = true })), 0)
	egal(succes(R.avancer(p, 86401, { amis = 7 })), 15)
	egal(succes(R.collecter(p)), 288015)
	egal(succes(R.collecter(p)), 0)
	egal(succes(R.avancer(p, 172801)), 864000)
end)
test("Calcul exact à un quadrillion et saturation explicite", function()
	local p = P.nouveau(0)
	p.argent = 1e15
	p.argentTotal = 1e15
	p.tirelire = 1
	succes(R.collecter(p))
	egal(p.argent, 1000000000000001)
	egal(p.argentTotal, p.argent)
	p.argent = C.ARGENT_MAX - 1
	p.tirelire = 5
	egal(succes(R.collecter(p)), 1)
	egal(p.tirelire, 4)
end)
test("Achat, équipement, doublon, avion verrouillé et identifiant inconnu", function()
	local p = P.nouveau(0)
	refus(p, "argent_insuffisant", R.acheterAvion, "cahier")
	refus(p, "id_inconnu", R.acheterAvion, "inconnu")
	refus(p, "id_inconnu", R.equiperAvion, "inconnu")
	refus(p, "avion_non_possede", R.equiperAvion, "cahier")
	p.argent = 1e6
	refus(p, "renaissance_requise", R.acheterAvion, "legende")
	succes(R.acheterAvion(p, "cahier"))
	egal(p.argent, 1e6 - C.AVIONS[2].prix)
	egal(p.avion, "cahier")
	refus(p, "deja_possede", R.acheterAvion, "cahier")
	succes(R.equiperAvion(p, "fleche"))
	egal(p.avion, "fleche")
end)
test("Soufflerie, entraînement, place et maxima", function()
	local p = P.nouveau(0)
	refus(p, "argent_insuffisant", R.ameliorerSalle)
	refus(p, "argent_insuffisant", R.acheterEmplacement)
	egal(succes(R.entrainer(p, 5)), 5)
	p.argent = C.SALLE[2].prix + C.EMPLACEMENTS.prix(7)
	egal(succes(R.acheterEmplacement(p)), 7)
	egal(succes(R.ameliorerSalle(p)), 2)
	egal(p.argent, 0)
	egal(succes(R.entrainer(p, 5)), 10)
	egal(p.puissance, 15)
	p.niveauSalle = #C.SALLE
	p.emplacements = 30
	refus(p, "maximum_atteint", R.ameliorerSalle)
	refus(p, "maximum_atteint", R.acheterEmplacement)
	p.puissance = C.PUISSANCE_MAX - 1
	egal(succes(R.entrainer(p, 5)), 1)
end)
test("Ranger, placer et vendre par uid sans perte de l’index", function()
	local p = P.nouveau(0)
	for i = 1, 7 do
		voler(p, 1, 0, i)
	end
	egal(#p.sac, 1)
	refus(p, "enclos_plein", R.placer, 7)
	refus(p, "id_inconnu", R.placer, 1)
	refus(p, "id_inconnu", R.ranger, 7)
	succes(R.ranger(p, 1))
	succes(R.placer(p, 7))
	egal(p.enclos[6].uid, 7)
	local avant = p.argent
	egal(succes(R.vendre(p, 1)), 50)
	egal(succes(R.vendre(p, 7)), 50)
	egal(p.argent, avant + 100)
	assert(p.index.lapin, "Index perdu après vente")
	refus(p, "id_inconnu", R.vendre, 7)
end)
test("Enclos optimal stable et ventes filtrées limitées au sac", function()
	local p = P.nouveau(0)
	for i = 1, 7 do
		voler(p, 1, 0, i)
	end
	voler(p, 1, 0, 8, function()
		return 0.93
	end)
	succes(R.meilleurEnclos(p))
	egal(p.enclos[1].uid, 8)
	egal(p.enclos[2].uid, 1)
	egal(p.sac[1].uid, 6)
	refus(p, "filtre_invalide", R.vendreTout, "faux")
	egal(succes(R.vendreTout(p, "rare")), 0)
	egal(succes(R.vendreTout(p, "commun")), 100)
	egal(#p.enclos, 6)
	egal(#p.sac, 0)
end)
test("Sac plein, refus du rangement et du cadeau, vente du surplus puis nouvelle réclamation", function()
	local p = P.nouveau(0)
	for i = 1, 46 do
		voler(p, 1, 0, i)
	end
	egal(#p.sac, 40)
	refus(p, "sac_plein", R.ranger, 1)
	refus(p, "sac_plein", R.reclamerPalier, 3, 1200, E.hasard)
	local v = voler(p, 1, 0, 47)
	egal(v.destination, "vendue")
	egal(v.encaisse, 110)
	egal(v.vente, 50)
	egal(v.encaisse - v.vente, 60)
	egal(#p.sac, 40)
	succes(R.vendre(p, 7))
	succes(R.reclamerPalier(p, 3, 1200, E.hasard))
	egal(#p.sac, 40)
end)
test("Renaissance, conservation et obligation d’un nouveau record de cycle", function()
	local p = P.nouveau(0)
	voler(p, 1, 0, 0)
	refus(p, "distance_insuffisante", R.renaitre)
	p.distanceCycle = F.coutRenaissance(0).distance
	p.meilleureDistance = p.distanceCycle
	refus(p, "argent_insuffisant", R.renaitre)
	p.argent = 1e7
	p.tirelire = 30
	succes(R.acheterAvion(p, "cahier"))
	succes(R.acheterEmplacement(p))
	succes(R.ameliorerSalle(p))
	succes(R.entrainer(p, 1))
	egal(succes(R.renaitre(p)), 1)
	egal(p.argent, 0)
	egal(p.tirelire, 0)
	egal(p.puissance, 0)
	egal(p.avion, "fleche")
	egal(p.avions.cahier, nil)
	egal(p.emplacements, 7)
	egal(p.niveauSalle, 2)
	assert(p.index.lapin and p.enclos[1] and p.meilleureDistance > 0, "Collection ou record perdu après renaissance")
	egal(p.distanceCycle, 0)
	p.argent = 1e7
	refus(p, "distance_insuffisante", R.renaitre)
	succes(R.acheterAvion(p, "legende"))
end)
test("Résumé détaché sans ticket, achat conseillé et distance maximale", function()
	local p = P.nouveau(0)
	voler(p, 1, 0, 0)
	succes(R.preparerLancer(p, 1))
	local avant = E.copie(p)
	local s = succes(R.resume(p, {}))
	egal(s.vol, nil)
	egal(s.revenu, 10)
	egal(s.prochainAchat.type, "emplacement")
	egal(s.distanceMax, F.distance(0, p.avion, 0, 1, 999))
	s.enclos[1].uid = 300
	s.index.lapin.geant = true
	E.identique(p, avant)
	refus(p, "contexte_invalide", R.resume, { amis = -1 })
end)

test("Portefeuille plein, aucune vente ou récompense perdue sur refus", function()
	local p = P.nouveau(0)
	refus(p, "inventaire_vide", R.meilleurEnclos)
	for i = 1, 7 do
		voler(p, 1, 0, i)
	end
	p.argent = C.ARGENT_MAX
	p.tirelire = 1
	refus(p, "maximum_atteint", R.collecter)
	refus(p, "maximum_atteint", R.vendre, 7)
	refus(p, "maximum_atteint", R.vendreTout, "tout")
	refus(p, "maximum_atteint", R.reclamerQuotidien, 7, E.hasard)
	refus(p, "maximum_atteint", R.reclamerPalier, 1, 300, E.hasard)
	p.volsChance = 999
	refus(p, "maximum_atteint", R.utiliserCode, "PAPER")
end)
test("Contexte borné, pass inactifs, fiche falsifiée et identifiants invalides", function()
	local p = P.nouveau(0)
	refus(p, "contexte_invalide", R.avancer, 1, table.create(10000, true))
	refus(p, "contexte_invalide", R.preparerLancer, 1, { pass = table.create(10000, true) })
	refus(p, "contexte_invalide", R.entrainer, 5, { pass = { VIP = 1 } })
	refus(p, "id_inconnu", R.reclamerQuete, {})
	egal(F.distanceBase(0, { id = "fleche", portee = 1e15 }, 0), C.AVIONS[1].portee)
	egal(F.distanceBase(0, "intrus", 0), nil)
	egal(F.distance(1, "fleche", 0, 1, math.huge), nil)
	egal(C.zoneDe(0 / 0), nil)
end)
test("Les douze avions s’achètent et s’équipent au prix annoncé", function()
	local p = P.nouveau(0)
	p.renaissances = 1
	for _, avion in ipairs(C.AVIONS) do
		if avion.prix > 0 then
			p.argent = avion.prix
			succes(R.acheterAvion(p, avion.id))
			egal(p.argent, 0)
		end
		succes(R.equiperAvion(p, avion.id))
		egal(p.avion, avion.id)
	end
end)
return true
