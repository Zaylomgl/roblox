local E = require("./Essais")
local C = require("../src/Partage/Catalogue")
local F = require("../src/Partage/Formules")
local P = require("../src/Partage/Profil")
local test, egal = E.test, E.egal
test("Catalogue complet, prix croissants, mutations et tailles normalisées", function()
	egal(#C.RARETES, 7)
	egal(#C.ZONES, 8)
	egal(#C.AVIONS, 12)
	local n = 0
	for id, fiche in pairs(C.ESPECES) do
		egal(fiche.id, id)
		assert(fiche.revenu > 0 and fiche.poids > 0, "Revenu et poids strictement positifs")
		n += 1
	end
	egal(n, 53)
	for i, avion in ipairs(C.AVIONS) do
		egal(C.AVION_PAR_ID[avion.id], avion)
		if i > 1 then
			assert(
				avion.prix > C.AVIONS[i - 1].prix and avion.portee > C.AVIONS[i - 1].portee,
				"Progression des avions"
			)
		end
	end
	for _, liste in ipairs({ C.TAILLES, C.MUTATIONS }) do
		local total = 0
		for _, v in pairs(liste) do
			total += v.chance
		end
		assert(math.abs(total - 1) < 1e-10, "Somme des probabilités")
	end
	egal(C.ESPECES.dragon_celeste.rarete, "mythique")
	egal(C.ESPECES.dragon_foudre.rarete, "mythique")
	assert(table.isfrozen(C.ESPECES.lapin))
end)
test("Prix croissants des places et extensions avant le premier enclos plein", function()
	local places = C.EMPLACEMENTS
	egal(places.prix(places.depart), nil)
	egal(places.prix(places.max + 1), nil)
	local precedent = 0
	for n = places.depart + 1, places.max do
		local prix = places.prix(n)
		assert(prix > precedent and prix % 1 == 0, "Prix de la place " .. n)
		precedent = prix
	end
	assert(places.prix(places.depart + 1) <= C.QUOTIDIEN[1].montant, "Septième place inaccessible au départ")
	assert(
		places.prix(9) < C.AVIONS[2].prix and places.prix(10) > C.AVIONS[3].prix,
		"Ordre des extensions et des avions"
	)
end)
test("Bornes des huit zones et répartition des trois secrètes et des ajouts", function()
	for i, zone in ipairs(C.ZONES) do
		egal(C.zoneDe(zone.debut), zone)
		egal(C.zoneDe(zone.fin - 1), zone)
		local liste = C.especesDe(zone.id)
		egal(#liste, if i < 6 then 7 else 9)
		for j = 1, 6 do
			egal(liste[j].zone, zone.id)
		end
		if i < 6 then
			egal(liste[7].id, "grue_origami")
		elseif i == 6 or i == 7 then
			egal(liste[7].id, if i == 6 then "phenix_solaire" else "roc_tempete")
			egal(liste[8].id, "grue_origami")
			egal(liste[9].id, "dragon_papier")
		else
			egal(liste[7].id, "grue_origami")
			egal(liste[8].id, "dragon_papier")
			egal(liste[9].id, "paon_eclipse")
		end
	end
	egal(C.zoneDe(6400).id, "espace")
	egal(C.especesDe("ailleurs"), nil)
end)
test("Espèces remplacées et ajoutées, raretés, poids et revenus", function()
	local fiches = {
		{ "poney", "kirin_fleuri", "Sunbloom Kirin", 1, 6, "legendaire", 500, 30 },
		{ "esprit_bois", "gardien_mousse", "Ancient Moss Guardian", 2, 6, "legendaire", 500, 48 },
		{ "kraken", "leviathan_corail", "Coral Leviathan", 3, 6, "legendaire", 500, 72 },
		{ "mammouth", "mammouth_aurore", "Aurora Mammoth", 5, 6, "legendaire", 500, 162 },
		{ "phenix", "lynx_braise", "Cinder Lynx", 6, 4, "rare", 9000, 122 },
		{ "", "phenix_solaire", "Sunfire Phoenix", 6, 7, "mythique", 50, 405 },
		{ "", "roc_tempete", "Tempest Roc", 7, 7, "legendaire", 500, 300 },
		{ "", "paon_eclipse", "Eclipse Peacock", 8, 9, "secret", 2, 1500 },
	}
	for _, ligne in ipairs(fiches) do
		local ancien, id, nom, zone, place, rarete, poids, revenu = table.unpack(ligne)
		egal(C.ESPECES[ancien], nil)
		local fiche = C.ESPECES[id]
		egal(C.especesDe(C.ZONES[zone].id)[place], fiche)
		egal(fiche.nom, nom)
		egal(fiche.rarete, rarete)
		egal(fiche.poids, poids)
		egal(fiche.revenu, revenu)
	end
end)
test("Distance, précision, anneaux, vent et limites avant et après trois renaissances", function()
	local a = C.AVIONS[1]
	egal(F.distanceBase(0, a, 0), a.portee)
	egal(F.distance(0, a, 0, 1, 0), a.portee)
	egal(F.distance(0, a, 0, 1, 0, "tailwind"), math.floor(1.5 * a.portee))
	assert(F.distance(0, a, 0, 0, 0) < a.portee, "Bonus de précision absent")
	assert(F.distance(0, a, 0, 1, 1) > a.portee, "Bonus des anneaux absent")
	for r = 0, 3 do
		egal(F.distance(1e6, "legende", r, 1, 999, "tailwind"), if r < 3 then 4499 else 6400)
	end
end)
test("Notation K, M, B, T, Qa, Qi et arrondi à la frontière", function()
	for i, suffixe in ipairs({ "K", "M", "B", "T", "Qa", "Qi" }) do
		egal(F.abreger(1.2 * 1000 ^ i), "1.2" .. suffixe)
	end
	egal(F.abreger(999999), "1M")
	egal(F.abreger(-1200), "-1.2K")
	egal(F.abreger(0), "0")
	egal(F.abreger(math.huge), "?")
end)
test("Revenu unitaire, index de zone, renaissance et plafond de cinq amis", function()
	local p = P.nouveau(0)
	local c = { uid = 1, espece = "lapin", taille = "geant", mutation = "doree" }
	p.enclos = { c }
	egal(F.prixVente(c), 200)
	egal(F.revenuCreature(c, p), 40)
	egal(F.revenuTotal(p, { amis = 50 }), 60)
	egal(F.revenuTotal(p, { amis = 1, pass = { x2Cash = true } }), 44)
	for i = 1, 6 do
		p.index[C.especesDe("prairie")[i].id] = {}
	end
	egal(F.zonesCompletes(p), 1)
	egal(F.revenuTotal(p), 44)
	p.renaissances = 1
	egal(F.revenuTotal(p), 66)
end)
test("Tirages extrêmes, chance et entrées impossibles", function()
	local function haut()
		return 0.999999999
	end
	egal(F.tirerCreature("prairie", 1, haut).espece, "grue_origami")
	egal(F.tirerCreature("volcan", 1, haut).espece, "dragon_papier")
	egal(F.tirerCreature("absent", 1, haut), nil)
	egal(
		F.tirerCreature("foret", 1, function()
			return 1
		end),
		nil
	)
	egal(
		F.tirerCreature("foret", 1, function()
			return nil
		end),
		nil
	)
	local function valeur()
		return 0.82
	end
	egal(F.tirerCreature("prairie", 1, valeur).espece, "mouton")
	egal(F.tirerCreature("prairie", 2, valeur).espece, "cochon")
end)
test("100 000 éclosions, chaque fréquence à six écarts types + 1 observation", function()
	local graine = 8263
	local function hasard()
		graine = (graine * 48271) % 2147483647
		return graine / 2147483647
	end
	local essais = 100000
	local compte = {}
	for _ = 1, essais do
		local c = F.tirerCreature("volcan", 2, hasard)
		for _, id in ipairs({ c.espece, c.taille, c.mutation }) do
			compte[id] = (compte[id] or 0) + 1
		end
	end
	local function verifier(id, proba)
		local ecart = math.abs((compte[id] or 0) - essais * proba)
		assert(ecart <= 6 * math.sqrt(essais * proba * (1 - proba)) + 1, id)
	end
	-- Poids de base 100 065, dont 12 065 doublés par la chance de l'avion.
	for i, fiche in ipairs(C.especesDe("volcan")) do
		verifier(fiche.id, fiche.poids * (if i >= 4 then 2 else 1) / 112130)
	end
	for _, liste in ipairs({ C.TAILLES, C.MUTATIONS }) do
		for id, fiche in pairs(liste) do
			verifier(id, fiche.chance)
		end
	end
end)
test("Migration de données abîmées, doublons, limites, champs inconnus et index", function()
	local d = {
		argent = -1,
		argentTotal = 0 / 0,
		tirelire = math.huge,
		niveauSalle = -1,
		puissance = "fort",
		dernierPassage = 1000,
		emplacements = 500,
		avion = "legende",
		avions = { legende = true, faux = true },
		index = { inconnu = true },
		codes = { PAPER = true, inconnu = true },
		quotidien = 42,
		quetes = false,
		paliers = { ["1"] = true },
		vol = {},
		intrus = true,
		enclos = { { uid = 5, espece = "poussin", taille = "geant", mutation = "doree" }, { espece = "intrus" } },
		sac = {},
	}
	for i = 1, 200 do
		d.sac[i] = { uid = 5, espece = "lapin", mutation = "intrus" }
	end
	local p = P.migrer(d, 100)
	egal(p.argent, 0)
	egal(p.argentTotal, 0)
	egal(p.tirelire, 0)
	egal(p.niveauSalle, 1)
	egal(p.puissance, 0)
	egal(p.dernierPassage, 100)
	egal(p.emplacements, 30)
	egal(p.avion, "fleche")
	egal(p.avions.legende, nil)
	egal(p.index.inconnu, nil)
	egal(p.intrus, nil)
	egal(p.vol, nil)
	egal(p.codes.PAPER, true)
	egal(p.codes.inconnu, nil)
	egal(next(p.paliers), nil)
	egal(#p.sac, 40)
	egal(#p.enclos, 1)
	assert(p.index.poussin.mutations.doree and p.index.poussin.geant, "Index perdu")
	local vus = { [5] = true }
	for _, c in ipairs(p.sac) do
		assert(not vus[c.uid] and c.uid < p.prochainUid, "Uid invalide ou dupliqué")
		vus[c.uid] = true
		egal(c.mutation, "aucune")
		egal(c.taille, "normal")
	end
	E.identique(P.migrer(p, 100), p)
	E.identique(P.migrer("cassé", 100), P.nouveau(100))
end)

test("PERFECT gagne au moins 15 % à anneaux égaux et chaque anneau aide avant plafond", function()
	for _, avion in ipairs(C.AVIONS) do
		local r = avion.renaissancesRequises
		local base = F.distanceBase(0, avion, r)
		local precedent = 0
		for anneaux = 0, F.anneauxMax(base) do
			local moyen = F.distance(0, avion, r, 0.8, anneaux)
			local parfait = F.distance(0, avion, r, 0.950001, anneaux)
			if parfait < 4499 then
				assert(parfait >= moyen * 1.15, avion.id)
			end
			assert(parfait > precedent or parfait == 4499, avion.id)
			precedent = parfait
		end
	end
	egal(C.zoneDe(F.distance(1e6, "fleche", 1000, 0, 0)).id, "prairie")
end)
test("Chacune des 53 espèces, quatre tailles et sept finitions possède une plage de tirage", function()
	local vus = {}
	local function tirer(zone, a, b, c)
		local valeurs = { a, b, c }
		return F.tirerCreature(zone, 1, function()
			return table.remove(valeurs, 1)
		end)
	end
	for _, zone in ipairs(C.ZONES) do
		local liste = C.especesDe(zone.id)
		local somme = 0
		for _, fiche in ipairs(liste) do
			somme += fiche.poids
		end
		local avant = 0
		for _, fiche in ipairs(liste) do
			local c = tirer(zone.id, (avant + fiche.poids / 2) / somme, 0, 0)
			egal(c.espece, fiche.id)
			vus[c.espece] = true
			avant += fiche.poids
		end
	end
	for id in pairs(C.ESPECES) do
		assert(vus[id], id)
	end
	local function verifierVariantes(evenement)
		local fiche = C.EVENEMENTS.parId[evenement]
		for _, options in ipairs({
			{ "taille", C.ORDRE_TAILLES, C.TAILLES, fiche and fiche.tailles },
			{ "mutation", C.ORDRE_MUTATIONS, C.MUTATIONS, fiche and fiche.mutations },
		}) do
			local champ, ordre, dictionnaire, ajustements = table.unpack(options, 1, 4)
			local cumul = 0
			for _, id in ipairs(ordre) do
				local chance = (ajustements and ajustements[id]) or dictionnaire[id].chance
				local milieu = cumul + chance / 2
				local valeurs =
					{ 0, if champ == "taille" then milieu else 0, if champ == "mutation" then milieu else 0 }
				local c = F.tirerCreature("prairie", 1, function()
					return table.remove(valeurs, 1)
				end, evenement)
				egal(c[champ], id)
				egal(#valeurs, 0)
				cumul += chance
			end
			assert(math.abs(cumul - 1) < 1e-10, (evenement or "sans événement") .. " " .. champ)
		end
	end
	egal(#C.ORDRE_TAILLES, 4)
	egal(#C.ORDRE_MUTATIONS, 7)
	verifierVariantes(nil)
	for _, evenement in ipairs(C.EVENEMENTS.ordre) do
		verifierVariantes(evenement)
	end
end)
return true
